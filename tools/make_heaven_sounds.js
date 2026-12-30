// Makes the sounds of the Captive Sky (scenes/areas/lobby_heaven.tscn) and writes scripts/heaven_sounds.gd.
// Usage: node tools/make_heaven_sounds.js      It only reads assets/audio/sfx: steps, iron and the gate start from recordings that are already in the game.
// The loops have no seam: what passes the end comes back at the start, and every steady tone fits a whole number of times.
const fs = require('fs'), path = require('path');
const SR = 44100, LOW = 22050, FROM = 'assets/audio/sfx/', TO = 'assets/audio/heaven/';
let seed = 11;
const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;

function read(name) {
  const b = fs.readFileSync(FROM + name + '.wav');
  let at = 12;
  while (b.toString('latin1', at, at + 4) !== 'data') at += 8 + b.readUInt32LE(at + 4);
  const n = b.readUInt32LE(at + 4) >> 1, x = new Float64Array(n);
  for (let i = 0; i < n; i++) x[i] = b.readInt16LE(at + 8 + i * 2) / 32768;
  return trim(x);
}
function trim(x, level = 0.012) {
  let a = 0;
  while (a < x.length && Math.abs(x[a]) < level) a++;
  return x.slice(Math.max(a - 20, 0));
}
const secs = s => Math.round(s * SR);
function speed(x, rate) {
  const y = new Float64Array(Math.floor((x.length - 1) / rate));
  for (let i = 0; i < y.length; i++) { const p = i * rate, k = Math.floor(p); y[i] = x[k] + ((x[k + 1] ?? 0) - x[k]) * (p - k); }
  return y;
}
/// Cut at a length, with a fade over the last part.
function cut(x, s, fade = 0.4) {
  const n = Math.min(x.length, secs(s)), y = x.slice(0, n), f = Math.floor(n * fade);
  for (let i = 0; i < f; i++) y[n - 1 - i] *= Math.pow(i / f, 1.4);
  return y;
}
const back = x => Float64Array.from(x).reverse();
/// kind: 'low', 'high' or 'band' (biquad).
function filter(x, kind, hz, q = 0.7) {
  const w = 2 * Math.PI * hz / SR, a = Math.sin(w) / (2 * q), c = Math.cos(w);
  const b = kind === 'low' ? [(1 - c) / 2, 1 - c, (1 - c) / 2] : kind === 'high' ? [(1 + c) / 2, -1 - c, (1 + c) / 2] : [a, 0, -a];
  const y = new Float64Array(x.length);
  let x1 = 0, x2 = 0, y1 = 0, y2 = 0;
  for (let i = 0; i < x.length; i++) {
    y[i] = (b[0] * x[i] + b[1] * x1 + b[2] * x2 + 2 * c * y1 - (1 - a) * y2) / (1 + a);
    x2 = x1; x1 = x[i]; y2 = y1; y1 = y[i];
  }
  return y;
}
/// layers: [samples, gain, second in which it starts]
function mix(...layers) {
  const n = Math.max(...layers.map(([x, , t = 0]) => x.length + secs(t))), y = new Float64Array(n);
  for (const [x, gain, t = 0] of layers) {
    let top = 1e-9;
    for (const v of x) top = Math.max(top, Math.abs(v));
    const at = secs(t);
    for (let i = 0; i < x.length; i++) y[at + i] += x[i] / top * gain;
  }
  return y;
}
function body(from = 185, to = 62, fall = 0.045, gone = 0.085, s = 0.5) {
  const y = new Float64Array(secs(s));
  let phase = 0;
  for (let i = 0; i < y.length; i++) {
    const t = i / SR;
    phase += 2 * Math.PI * (to + (from - to) * Math.exp(-t / fall)) / SR;
    y[i] = Math.sin(phase) * Math.exp(-t / gone) * Math.min(t / 0.002, 1);
  }
  return y;
}
/// A small stone hall.
function room(x, wet, s = 0.5) {
  const y = new Float64Array(x.length + secs(s));
  y.set(x);
  for (const [delay, keep] of [[0.0297, 0.70], [0.0371, 0.68], [0.0411, 0.66], [0.0437, 0.64]]) {
    const d = secs(delay), line = new Float64Array(y.length);
    let soft = 0;
    for (let i = 0; i < y.length; i++) {
      const old = i >= d ? line[i - d] : 0;
      soft += (old - soft) * 0.45;
      line[i] = (i < x.length ? x[i] : 0) + soft * keep;
      if (i >= d) y[i] += line[i - d] * wet * 0.25;
    }
  }
  return y;
}

/// Adds x to a loop, and what does not fit goes on from its beginning.
function lay(loop, x, gain, at) {
  const from = Math.round(at);
  for (let i = 0; i < x.length; i++) loop[(from + i) % loop.length] += x[i] * gain;
}
/// Wind without a seam: more than needed, with its end melted into its beginning.
function wind(n, kind, hz, q, rate) {
  const extra = Math.min(n, rate), x = new Float64Array(n + extra + 4000);
  for (let i = 0; i < x.length; i++) x[i] = rnd() * 2 - 1;
  const y = filter(x, kind, hz * SR / rate, q).slice(4000), out = y.slice(0, n);
  for (let i = 0; i < extra; i++) { const t = i / extra; out[i] = y[i] * Math.sqrt(t) + y[n + i] * Math.sqrt(1 - t); }
  return level(out);
}
function level(x, to = 1) {
  let top = 1e-9;
  for (const v of x) top = Math.max(top, Math.abs(v));
  return x.map(v => v / top * to);
}
/// A steady tone that fits the loop. slow: how many times it swells in the whole loop.
function tone(n, rate, hz, slow = 0, deep = 0, turn = 0) {
  const times = Math.round(hz * n / rate), y = new Float64Array(n);
  for (let i = 0; i < n; i++) y[i] = Math.sin(2 * Math.PI * times * i / n + turn) * (1 - deep * (0.5 + 0.5 * Math.sin(2 * Math.PI * slow * i / n + turn * 3)));
  return y;
}
/// A far bowl of glass.
function chime(hz, s, rate) {
  const y = new Float64Array(Math.round(s * rate));
  for (const [ratio, part, life] of [[1, 1, 1], [1.003, 0.7, 1], [2.71, 0.30, 0.45], [5.15, 0.10, 0.2]]) {
    if (hz * ratio > rate * 0.45) continue;
    for (let i = 0; i < y.length; i++) { const t = i / rate; y[i] += Math.sin(2 * Math.PI * hz * ratio * t) * Math.exp(-t / (s * 0.22 * life)) * Math.min(t / 0.03, 1) * part * Math.min((s - t) * 4, 1); }
  }
  return y;
}
const thin = x => { const soft = filter(x, 'low', 9000); return Float64Array.from({ length: x.length >> 1 }, (_, i) => soft[i * 2]); };
function write(name, channels, rate) {
  const n = channels[0].length, c = channels.length, b = Buffer.alloc(44 + n * 2 * c);
  b.write('RIFF', 0); b.writeUInt32LE(36 + n * 2 * c, 4); b.write('WAVEfmt ', 8); b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(c, 22);
  b.writeUInt32LE(rate, 24); b.writeUInt32LE(rate * 2 * c, 28); b.writeUInt16LE(2 * c, 32); b.writeUInt16LE(16, 34); b.write('data', 36); b.writeUInt32LE(n * 2 * c, 40);
  for (let i = 0; i < n; i++) for (let k = 0; k < c; k++) b.writeInt16LE(Math.round(Math.max(-1, Math.min(1, channels[k][i])) * 32767), 44 + (i * c + k) * 2);
  fs.writeFileSync(TO + name + '.wav', b);
}

fs.mkdirSync(TO, { recursive: true });
const effects = {}, songs = {};
const once = (name, volume, x) => { const y = level(x, 0.72); for (let i = 0; i < 900; i++) y[y.length - 1 - i] *= i / 900; write(name, [y], SR); (effects[name.replace(/_\d$/, '')] ??= []).push([name, volume]); };
const loop = (name, volume, channels) => { let top = 1e-9; for (const x of channels) for (const v of x) top = Math.max(top, Math.abs(v)); write(name, channels.map(x => x.map(v => v / top * 0.72)), LOW); songs[name] = volume; };

// A step on the glass over the sky: the boot, a round low drop and a small note that stays a moment.
[587.3, 659.3, 880, 440].forEach((hz, i) => once('footstep_sky_' + (i + 1), -11.5, cut(room(mix(
  [filter(cut(speed(read('footstep_stone_' + (i + 1)), 1.12), 0.22), 'low', 5200), 0.80], [body(330, 120, 0.02, 0.05, 0.22), 0.42, 0.004],
  [chime(hz, 0.75, SR), 0.20, 0.012], [chime(hz * 2.01, 0.4, SR), 0.05, 0.016]), 0.5, 0.35), 0.95, 0.5)));

// Through the gate: air pulled in, the wheel locks, and a deep blow that opens.
{
  const air = n => { const x = new Float64Array(secs(1.5)); for (let i = 0; i < x.length; i++) x[i] = (rnd() * 2 - 1) * Math.pow(i / x.length, 2.2); return filter(x, 'band', n, 1.4); };
  once('heaven_gate', -3.0, cut(room(mix([air(500), 0.45], [air(1500), 0.32, 0.1], [cut(speed(read('hit_armor_2'), 0.42), 0.6), 0.5, 1.10], [cut(speed(read('hit_armor_3'), 0.36), 0.7), 0.5, 1.32],
    [body(120, 34, 0.12, 0.45, 1.8), 1.0, 1.48], [cut(speed(read('king_slam_1'), 0.6), 1.0), 0.45, 1.48], [chime(293.7, 2.2, SR), 0.30, 1.5], [chime(440, 2.0, SR), 0.24, 1.56], [chime(587.3, 1.8, SR), 0.18, 1.62]), 0.8, 0.9), 3.8, 0.4));
}

// The hollow: a low chord that breathes, air high in the vault, bowls far away and at times iron that gives way.
{
  const n = 32 * LOW, left = new Float64Array(n), right = new Float64Array(n);
  [[36.7, 0.50, 2], [55, 0.42, 3], [73.4, 0.40, 1], [110, 0.22, 4], [146.8, 0.13, 5], [174.6, 0.085, 3], [220, 0.06, 7]].forEach(([hz, gain, slow], k) => {
    lay(left, tone(n, LOW, hz, slow, 0.7, k), gain, 0);
    lay(right, tone(n, LOW, hz * 1.0035, slow, 0.7, k + 1.3), gain, 0);
  });
  for (const side of [left, right]) {
    const high = wind(n, 'band', 2300, 2.5, LOW), low = wind(n, 'band', 260, 1.2, LOW), a = rnd() * 6, b = rnd() * 6;
    for (let i = 0; i < n; i++) { const t = 2 * Math.PI * i / n; side[i] += high[i] * 0.10 * (0.55 + 0.45 * Math.sin(3 * t + a)) + low[i] * 0.30 * (0.6 + 0.4 * Math.sin(2 * t + b)); }
  }
  const notes = [587.3, 698.5, 880, 1046.5, 1174.7, 440, 1396.9];
  for (let k = 0; k < 15; k++) {
    const x = chime(notes[Math.floor(rnd() * notes.length)], 5.5, LOW), at = (k + rnd() * 0.7) / 15 * n, pan = 0.2 + rnd() * 0.6, loud = 0.05 + rnd() * 0.08;
    lay(left, x, loud * (1 - pan), at); lay(right, x, loud * pan, at + 300);
    lay(left, x, loud * pan * 0.4, at + LOW * 0.41); lay(right, x, loud * (1 - pan) * 0.4, at + LOW * 0.53);
  }
  for (const [at, rate, pan] of [[5, 0.24, 0.25], [16.5, 0.19, 0.7], [26, 0.27, 0.5]]) {
    const groan = level(thin(room(filter(cut(speed(read('sword_sheathe'), rate), 2.6, 0.6), 'low', 900), 0.9, 1.0)));
    lay(left, groan, 0.16 * (1 - pan), at * LOW); lay(right, groan, 0.16 * pan, at * LOW);
  }
  loop('amb_heaven', -7.0, [left, right]);
}
// The gate: air that goes around, over a low hum.
{
  const n = 8 * LOW, y = new Float64Array(n), high = wind(n, 'band', 1100, 1.6, LOW), low = wind(n, 'band', 320, 1.8, LOW);
  for (let i = 0; i < n; i++) { const t = 2 * Math.PI * i / n; y[i] = high[i] * 0.42 * Math.pow(0.5 + 0.5 * Math.sin(5 * t), 1.6) + low[i] * 0.6 * (0.55 + 0.45 * Math.sin(5 * t + 1.9)); }
  [[73.4, 0.34], [110, 0.24], [293.7, 0.05], [440, 0.035]].forEach(([hz, gain], k) => lay(y, tone(n, LOW, hz, 5, 0.5, k), gain, 0));
  loop('heaven_gate_loop', -5.0, [y]);
}
// The wheels: heavy iron that rubs under the glass, with teeth that fall in place one by one.
{
  const n = 12 * LOW, y = new Float64Array(n), rub = wind(n, 'band', 180, 1.0, LOW), scrape = wind(n, 'band', 760, 3.0, LOW);
  for (let i = 0; i < n; i++) { const t = 2 * Math.PI * i / n; y[i] = rub[i] * 0.75 * (0.7 + 0.3 * Math.sin(4 * t)) + scrape[i] * 0.16 * Math.pow(0.5 + 0.5 * Math.sin(7 * t + 1), 3); }
  for (let k = 0; k < 12; k++) {
    const x = level(thin(room(filter(cut(speed(read('hit_armor_' + (k % 4 + 1)), 0.40 + rnd() * 0.10), 0.5, 0.7), 'low', 1500), 0.6, 0.5)));
    lay(y, x, k % 3 === 0 ? 0.42 : 0.20, (k + rnd() * 0.12) * LOW);
  }
  loop('heaven_wheels_loop', -9.0, [y]);
}
// The star: a voice without breath.
{
  const n = 10 * LOW, y = new Float64Array(n);
  [[146.8, 0.5], [220, 0.4], [293.7, 0.34], [370, 0.10], [440, 0.2], [587.3, 0.12], [880, 0.05]].forEach(([hz, gain], k) => { lay(y, tone(n, LOW, hz, 2 + k % 3, 0.6, k), gain, 0); lay(y, tone(n, LOW, hz * 1.005, 3, 0.6, k + 2), gain * 0.8, 0); });
  lay(y, wind(n, 'band', 3200, 3, LOW), 0.10, 0);
  loop('heaven_star_loop', -10.0, [y]);
}

// The anvil of the smith: a hard click, a short low knock of the stump and the steel that rings, each time a little different.
[[1870, 0.0], [1790, 0.6], [1945, 1.3]].forEach(([hz, turn], i) => {
  const ring = new Float64Array(secs(1.3)), click = new Float64Array(secs(0.03));
  for (const [ratio, part, life] of [[1, 0.8, 0.30], [1.007, 0.5, 0.26], [1.52, 0.5, 0.20], [2.34, 0.55, 0.13], [3.61, 0.35, 0.07], [4.83, 0.25, 0.04], [0.41, 0.45, 0.10]])
    for (let k = 0; k < ring.length; k++) { const t = k / SR; ring[k] += Math.sin(2 * Math.PI * hz * ratio * t + turn * ratio) * Math.exp(-t / life) * Math.min(t / 0.0006, 1) * part; }
  for (let k = 0; k < click.length; k++) click[k] = (rnd() * 2 - 1) * Math.exp(-k / SR / 0.004);
  once('anvil_' + (i + 1), -11.0, cut(room(mix([ring, 0.62], [filter(click, 'high', 1800), 0.55], [body(230, 95, 0.015, 0.05, 0.25), 0.6], [cut(speed(read('hit_armor_' + (i + 1)), 0.9), 0.16), 0.30]), 0.45, 0.5), 1.5, 0.6));
});

const out = ['class_name HeavenSounds', '## Written by tools/make_heaven_sounds.js. Do not edit by hand.', '', '## The same shapes as in SoundBank.', 'const EFFECTS: Dictionary[StringName, Array] = {'];
for (const name in effects) out.push(`\t&"${name}": [`, ...effects[name].map(([file, volume]) => `\t\t[preload("res://${TO}${file}.wav"), ${volume.toFixed(1)}],`), '\t],');
out.push('}', '', 'const SONGS: Dictionary[StringName, Array] = {');
for (const name in songs) out.push(`\t&"${name}": [preload("res://${TO}${name}.wav"), ${songs[name].toFixed(1)}, 0.0],`);
fs.writeFileSync('scripts/heaven_sounds.gd', out.join('\n') + '\n}\n');
for (const f of fs.readdirSync(TO).filter(f => f.endsWith('.wav'))) {
  const b = fs.readFileSync(TO + f); let sum = 0, step = 0, c = b.readUInt16LE(22), n = (b.length - 44) / 2;
  for (let i = 0; i < n; i++) sum += (b.readInt16LE(44 + i * 2) / 32768) ** 2;
  console.log(f.padEnd(26), (n / c / b.readUInt32LE(24)).toFixed(2) + ' s', (10 * Math.log10(sum / n)).toFixed(1) + ' dB rms', 'seam', Math.abs(b.readInt16LE(44) - b.readInt16LE(b.length - 2 * c)));
}
