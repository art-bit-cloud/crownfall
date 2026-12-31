// Makes the sounds of the animals that eat from the recordings that are already in the game, and writes scripts/animal_sounds.gd.
// Usage: node tools/make_animal_sounds.js      It never touches the other sounds.
// Grass is made of many tiny snaps over a recorded step on grass; the grunt is a train of pulses through a throat.
const fs = require('fs');
const SR = 44100, FROM = 'assets/audio/sfx/', TO = 'assets/audio/animals/';
let seed = 11;
const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
const secs = s => Math.round(s * SR);

function read(name) {
  const b = fs.readFileSync(FROM + name + '.wav');
  let at = 12;
  while (b.toString('latin1', at, at + 4) !== 'data') at += 8 + b.readUInt32LE(at + 4);
  const x = new Float64Array(b.readUInt32LE(at + 4) >> 1);
  for (let i = 0; i < x.length; i++) x[i] = b.readInt16LE(at + 8 + i * 2) / 32768;
  let a = 0;
  while (a < x.length && Math.abs(x[a]) < 0.012) a++;
  return x.slice(Math.max(a - 20, 0));
}
function speed(x, rate) {
  const y = new Float64Array(Math.floor((x.length - 1) / rate));
  for (let i = 0; i < y.length; i++) { const p = i * rate, k = Math.floor(p); y[i] = x[k] + ((x[k + 1] ?? 0) - x[k]) * (p - k); }
  return y;
}
/// Cut at a length, with a fade over the last part.
function cut(x, s, fade = 0.5) {
  const n = Math.min(x.length, secs(s)), y = x.slice(0, n), f = Math.floor(n * fade);
  for (let i = 0; i < f; i++) y[n - 1 - i] *= Math.pow(i / f, 1.4);
  return y;
}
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
  const y = new Float64Array(Math.max(...layers.map(([x, , t = 0]) => x.length + secs(t))));
  for (const [x, gain, t = 0] of layers) {
    let top = 1e-9;
    for (const v of x) top = Math.max(top, Math.abs(v));
    for (let i = 0; i < x.length; i++) y[secs(t) + i] += x[i] / top * gain;
  }
  return y;
}
/// Fibres that give in one after the other. shape: how many of them at each share of the time.
function snaps(count, s, low, high, shape) {
  const y = new Float64Array(secs(s + 0.03));
  for (let k = 0; k < count; k++) {
    let t = rnd();
    while (rnd() > shape(t)) t = rnd();
    const start = secs(t * s), gone = 0.0008 + rnd() * 0.0035, loud = 0.25 + 0.75 * rnd() * rnd(), hz = low * Math.pow(high / low, rnd()), turn = rnd() * 6.28;
    for (let i = start; i < Math.min(y.length, start + secs(gone * 6)); i++) {
      const at = (i - start) / SR;
      y[i] += (Math.sin(2 * Math.PI * hz * at + turn) * 0.6 + (rnd() * 2 - 1) * 0.7) * Math.exp(-at / gone) * loud;
    }
  }
  return y;
}
/// A voice of the throat: rough pulses that fall in pitch, through two hollows, with breath over it.
function grunt(from, to, s, first, second, breath) {
  const y = new Float64Array(secs(s));
  let phase = 0, hz = from, loud = 1;
  for (let i = 0; i < y.length; i++) {
    const share = i / y.length;
    phase += hz / SR;
    if (phase >= 1) { phase -= 1; hz = (from + (to - from) * share) * (0.90 + rnd() * 0.20); loud = 0.65 + rnd() * 0.35; }
    const open = Math.min(share / 0.12, 1) * Math.pow(1 - share, 0.7);
    y[i] = (Math.exp(-phase * 7) * loud + (rnd() * 2 - 1) * breath * (0.4 + 0.6 * Math.exp(-phase * 4))) * open;
  }
  return mix([filter(filter(y, 'band', first, 2.2), 'high', 90), 1], [filter(y, 'band', second, 3.0), 0.45], [filter(y, 'low', 260), 0.5]);
}
function finish(x, drive) {
  let y = filter(x, 'high', 70), top = 1e-9;
  for (const v of y) top = Math.max(top, Math.abs(v));
  y = y.map(v => Math.tanh(v / top * drive));
  for (let i = 0; i < 90 && i < y.length; i++) y[i] *= i / 90;
  for (let i = 0; i < 900 && i < y.length; i++) y[y.length - 1 - i] *= i / 900;
  top = 1e-9;
  for (const v of y) top = Math.max(top, Math.abs(v));
  return y.map(v => v / top * Math.pow(10, -3 / 20));
}
function write(name, x) {
  const b = Buffer.alloc(44 + x.length * 2);
  b.write('RIFF', 0); b.writeUInt32LE(36 + x.length * 2, 4); b.write('WAVEfmt ', 8); b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22);
  b.writeUInt32LE(SR, 24); b.writeUInt32LE(SR * 2, 28); b.writeUInt16LE(2, 32); b.writeUInt16LE(16, 34); b.write('data', 36); b.writeUInt32LE(x.length * 2, 40);
  x.forEach((v, i) => b.writeInt16LE(Math.round(Math.max(-1, Math.min(1, v)) * 32767), 44 + i * 2));
  fs.writeFileSync(TO + name + '.wav', b);
}

const S = {};   // name: [volume in dB, samples]
const grass = (v, rate, s) => cut(speed(read('footstep_grass_' + v), rate), s, 0.6);
// It pulls, the blades hold, and then they all give in at once.
[1, 2, 3].forEach(v => S['graze_tear_' + v] = [-7, finish(mix(
  [filter(snaps(90 + v * 12, 0.24, 1400, 5200, t => 0.12 + 0.88 * Math.pow(t, 2.2)), 'high', 700), 0.85],
  [filter(grass(v, 1.25 + v * 0.06, 0.34), 'high', 450), 0.60, 0.05], [filter(grass(v % 4 + 1, 0.85, 0.30), 'band', 1500, 0.6), 0.45, 0.20]), 1.3)]);
// Teeth that grind: two soft crunches, the second one weaker.
[1, 2, 3, 4].forEach(v => {
  const crunch = () => filter(filter(snaps(34, 0.09, 700, 2600, t => Math.sin(Math.PI * t)), 'low', 3000), 'high', 260);
  S['graze_chew_' + v] = [-14, finish(mix([crunch(), 0.9], [crunch(), 0.5, 0.13 + v * 0.008], [filter(grass(v, 1.7, 0.16), 'band', 900, 0.7), 0.5]), 1.2)];
});
// The snout goes under the roots: earth that breaks, roots that snap and a low push.
[1, 2, 3].forEach(v => S['root_dig_' + v] = [-6, finish(mix(
  [filter(cut(speed(read('footstep_dirt_' + v), 0.62), 0.42), 'low', 2200), 1], [filter(cut(speed(read('footstep_dirt_' + (v % 4 + 1)), 0.85), 0.3), 'low', 3200), 0.6, 0.11],
  [filter(snaps(46, 0.22, 900, 3400, t => 0.3 + 0.7 * t), 'high', 500), 0.42, 0.06], [grass(v, 1.1, 0.3), 0.35, 0.08]), 1.5)]);
[[78, 52, 0.30, 330, 980], [92, 60, 0.22, 380, 1150], [70, 48, 0.40, 300, 860]].forEach(([from, to, s, one, two], i) =>
  S['boar_grunt_' + (i + 1)] = [-9, finish(mix([grunt(from, to, s, one, two, 0.35), 1], [grunt(to * 1.1, to * 0.9, 0.16, one, two, 0.5), 0.45, s + 0.05]), 1.7)]);
// Tough fibres, a crack of bone and the grass that moves around.
[1, 2, 3].forEach(v => S['flesh_tear_' + v] = [-7, finish(mix(
  [filter(snaps(120, 0.26, 420, 1900, t => 0.2 + 0.8 * Math.sin(Math.PI * Math.pow(t, 1.6))), 'low', 2400), 1], [filter(cut(speed(read('skeleton_hurt_' + v), 0.78), 0.16), 'low', 1700), 0.42, 0.17],
  [filter(grass(v, 1.1, 0.3), 'high', 600), 0.28, 0.04]), 1.5)]);
[1, 2, 3].forEach(v => S['flesh_chew_' + v] = [-12, finish(mix(
  [filter(cut(speed(read('skeleton_hurt_' + v), 0.9), 0.10), 'low', 1500), 0.6], [filter(snaps(26, 0.08, 380, 1500, t => Math.sin(Math.PI * t)), 'low', 1900), 0.9],
  [filter(snaps(20, 0.07, 380, 1300, t => Math.sin(Math.PI * t)), 'low', 1700), 0.6, 0.15]), 1.3)]);
[[96, 74, 0.70, 420, 1250], [108, 80, 0.55, 460, 1350]].forEach(([from, to, s, one, two], i) => S['wolf_growl_' + (i + 1)] = [-13, finish(grunt(from, to, s, one, two, 0.55), 1.6)]);

fs.mkdirSync(TO, { recursive: true });
const bank = {};
console.log('name            s     peak dB  rms dB  loudest at  middle Hz');
for (const name in S) {
  const [volume, x] = S[name];
  write(name, x);
  (bank[name.replace(/_\d$/, '')] ??= []).push(`[preload("res://${TO}${name}.wav"), ${volume.toFixed(1)}]`);
  let top = 0, at = 0, sum = 0, turns = 0;
  x.forEach((v, i) => { sum += v * v; if (i && v * x[i - 1] < 0) turns++; if (Math.abs(v) > top) { top = Math.abs(v); at = i; } });
  console.log(name.padEnd(14), (x.length / SR).toFixed(2), (20 * Math.log10(top)).toFixed(1).padStart(8), (10 * Math.log10(sum / x.length)).toFixed(1).padStart(8), (at / SR).toFixed(3).padStart(9), Math.round(turns / 2 / x.length * SR).toString().padStart(9));
}
const out = ['class_name AnimalSounds', '## Written by tools/make_animal_sounds.js. Do not edit by hand.', '', '## The same shape as SoundBank.EFFECTS: the variations of each sound, with the volume in dB.',
  'const EFFECTS: Dictionary[StringName, Array] = {'];
for (const name in bank) out.push(`\t&"${name}": [`, ...bank[name].map(e => `\t\t${e},`), '\t],');
fs.writeFileSync('scripts/animal_sounds.gd', out.join('\n') + '\n}\n');
