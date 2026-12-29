// Makes the sounds of the group (guard and breach) from the recordings that are already in the game, and writes scripts/group/group_sounds.gd.
// Usage: node tools/make_group_sounds.js      It never touches assets/audio/sfx nor scripts/sound_bank.gd.
// Recipe: a recorded blow, a low drum, a short whistle and metal, a low sine that falls, then middle, soft clipping and a peak of -3 dB.
const fs = require('fs'), path = require('path');
const SR = 44100, FROM = 'assets/audio/sfx/', TO = 'assets/audio/group/';
let seed = 7;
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
/// Pieces of glass that ring and fall: each one a few partials that do not agree.
function glass(count, s, low, high, spread) {
  const y = new Float64Array(secs(s));
  for (let k = 0; k < count; k++) {
    const start = secs(Math.pow(rnd(), 1.8) * spread), hz = low * Math.pow(high / low, rnd()), loud = 0.3 + rnd() * 0.7, gone = 0.03 + rnd() * 0.11;
    for (const [ratio, part] of [[1, 1], [2.32, 0.55], [3.85, 0.28]]) {
      const turn = rnd() * 6.28;
      if (hz * ratio > 15000) continue;
      for (let i = start; i < y.length; i++) {
        const t = (i - start) / SR;
        if (t > gone * 7) break;
        y[i] += Math.sin(2 * Math.PI * hz * ratio * t + turn) * Math.exp(-t / (gone / ratio)) * Math.min(t / 0.0008, 1) * loud * part;
      }
    }
  }
  return y;
}
/// Struck bowls: the musical part. notes in Hz.
function bells(notes, s, gone, step = 0.0) {
  const y = new Float64Array(secs(s));
  notes.forEach((hz, k) => {
    const start = secs(k * step);
    for (const [ratio, part, life] of [[1, 1, 1], [1.004, 0.7, 1], [2.01, 0.4, 0.6], [2.76, 0.22, 0.35], [5.4, 0.08, 0.15]])
      for (let i = start; i < y.length; i++) {
        const t = (i - start) / SR;
        y[i] += Math.sin(2 * Math.PI * hz * ratio * t) * Math.exp(-t / (gone * life)) * Math.min(t / 0.006, 1) * part;
      }
  });
  return y;
}
/// War horns, low and rough: many partials that open and close again. notes in Hz.
function horn(notes, s, rise) {
  const y = new Float64Array(secs(s));
  for (const hz of notes) for (const off of [0.996, 1.004]) for (let k = 1; k <= 14; k++) {
    const turn = rnd() * 6.28;
    for (let i = 0; i < y.length; i++) {
      const t = i / SR, open = Math.min(t / rise, 1) * Math.pow(Math.max(1 - t / s, 0), 1.3);
      // The high partials come later and go first.
      y[i] += Math.sin(2 * Math.PI * hz * off * k * t + turn) / k * open * Math.exp(-(k - 1) * 0.55 * (1.15 - open));
    }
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
function finish(x, { drive = 1.6, middle = 0.35, s = 1.2 } = {}) {
  let y = cut(trim(x), s, 0.45);
  const m = filter(filter(y, 'high', 900), 'low', 2600);
  let top = 1e-9;
  for (let i = 0; i < y.length; i++) { y[i] += m[i] * middle; top = Math.max(top, Math.abs(y[i])); }
  for (let i = 0; i < y.length; i++) y[i] = Math.tanh(y[i] / top * drive);
  // A soft compressor: the tail comes a little closer to the blow.
  let level = 0;
  for (let i = 0; i < y.length; i++) {
    const a = Math.abs(y[i]);
    level += (a - level) * (a > level ? 0.02 : 0.0004);
    if (level > 0.35) y[i] *= Math.pow(0.35 / level, 0.35);
  }
  y = filter(y, 'high', 32);
  for (let i = 0; i < 60 && i < y.length; i++) y[i] *= i / 60;
  for (let i = 0; i < 1300 && i < y.length; i++) y[y.length - 1 - i] *= i / 1300;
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
/// The blow that was approved for the game.
function blow(hit, drum, swing, metal, low = 1) {
  return mix([cut(speed(read(hit), 1.25), 0.3), 1], [cut(speed(read(drum), 1.5), 0.2), 0.55], [cut(speed(read(swing), 1.2), 0.18), 0.45], [cut(speed(read(metal), 0.8), 0.35), 0.4], [body(), 0.75 * low, 0.007]);
}

const S = {};   // name: [volume in dB, samples]
// The plates come one after the other and lock; under them, a low chord that opens.
[1, 2].forEach(v => {
  const clank = [0, 0.055, 0.105, 0.15, 0.19].map((t, i) => [cut(speed(read('hit_armor_' + ((i + v) % 4 + 1)), 0.62 + i * 0.045), 0.34, 0.6), 0.34 + i * 0.05, 0.10 + t]);
  S['guard_rise_' + v] = [-4.5, finish(room(mix(
    [cut(speed(read('swing_heavy_' + v), 0.62), 0.45), 0.42], [cut(speed(read('sword_draw'), v === 1 ? 0.70 : 0.76), 0.7), 0.40, 0.02], ...clank,
    [body(150, 55, 0.05, 0.16, 0.7), 0.85, 0.30], [cut(speed(read('hit_heavy_' + v), 0.8), 0.4), 0.5, 0.29],
    [bells([146.8, 220, 293.7, 440], 1.3, 0.42, 0.012), 0.50, 0.30]), 0.5), { drive: 1.5, middle: 0.25, s: 1.5 })];
});
[1, 2, 3].forEach(v => S['guard_land_' + v] = [-8, finish(room(mix(
  [cut(speed(read('hit_armor_' + v), 0.72), 0.3), 0.7], [cut(speed(read('hit_armor_' + (v + 1)), 0.66), 0.3), 0.6, 0.05],
  [body(140, 58, 0.04, 0.10, 0.4), 0.6, 0.05], [bells([220, 293.7, 440], 0.8, 0.28, 0.01), 0.42, 0.05]), 0.4), { drive: 1.4, middle: 0.2, s: 0.85 })]);
[1, 2, 3].forEach(v => S['guard_hit_' + v] = [-4, finish(mix(
  [blow('hit_armor_' + v, 'hit_heavy_' + v, 'swing_' + v, 'hit_armor_' + (v + 1)), 1],
  [cut(speed(read('hit_armor_4'), 0.55 + v * 0.03), 0.4), 0.35, 0.01], [glass(5, 0.35, 1900, 5200, 0.06), 0.16, 0.012]), { drive: 1.8, s: 0.5 })]);
[1, 2].forEach(v => S['guard_break_' + v] = [-1.5, finish(room(mix(
  [blow('hit_heavy_' + v, 'brute_slam_' + v, 'swing_heavy_' + v, 'hit_armor_' + v, 1.2), 1], [cut(speed(read('hit_wall_' + v), 0.8), 0.5), 0.55, 0.01],
  [cut(speed(read('sword_sheathe'), 0.6), 0.6), 0.25, 0.05], [glass(46, 0.95, 1300, 6500, 0.42), 0.42, 0.015],
  [cut(speed(read('hit_armor_3'), 0.5), 0.5), 0.35, 0.12]), 0.45), { drive: 2.0, middle: 0.4, s: 1.25 })]);
S.guard_fade = [-11, finish(room(mix([back(cut(speed(read('sword_draw'), 0.8), 0.45)), 0.5], [bells([293.7, 220, 146.8], 0.9, 0.24, 0.09), 0.7, 0.08],
  [glass(9, 0.8, 1500, 4200, 0.5), 0.12, 0.1]), 0.6), { drive: 1.2, middle: 0.1, s: 1.0 })];
// Stone and glass that give in, with a low push under it.
[1, 2, 3].forEach(v => S['breach_open_' + v] = [-4.5, finish(room(mix(
  [cut(speed(read('hit_wall_' + v), 1.25), 0.3), 0.9], [cut(speed(read('skeleton_hurt_' + v), 0.72), 0.28), 0.4, 0.012], [body(170, 70, 0.03, 0.07, 0.3), 0.6, 0.007],
  [glass(14, 0.5, 1800, 6800, 0.11), 0.34, 0.01], [bells([174.6 + v * 6, 261.6 + v * 9], 0.6, 0.16), 0.22, 0.02]), 0.35), { drive: 1.8, s: 0.65 })]);
[1, 2, 3].forEach(v => S['breach_close_' + v] = [-2, finish(room(mix(
  [blow('hit_heavy_' + v, 'brute_slam_' + v, 'swing_heavy_' + v, 'hit_armor_' + v), 1], [cut(speed(read('hit_wall_' + v), 0.95), 0.35), 0.5, 0.008],
  [glass(34, 0.7, 1500, 7200, 0.24), 0.46, 0.012]), 0.35), { drive: 2.0, middle: 0.4, s: 0.9 })]);
[1, 2].forEach(v => S['breach_duo_' + v] = [0, finish(room(mix(
  [blow('hit_heavy_' + v, 'king_slam_' + v, 'swing_heavy_' + v, 'hit_armor_' + v, 1.4), 1], [blow('hit_heavy_3', 'brute_slam_3', 'swing_heavy_3', 'hit_armor_4', 0.8), 0.6, 0.07],
  [cut(speed(read('hit_wall_' + v), 0.7), 0.6), 0.55, 0.01], [body(120, 41, 0.09, 0.26, 1.0), 0.8, 0.02], [glass(70, 1.2, 1100, 7200, 0.5), 0.46, 0.015],
  [bells([146.8, 220, 293.7, 370], 1.4, 0.40), 0.32, 0.05]), 0.55), { drive: 2.1, middle: 0.4, s: 1.6 })]);
// What comes later goes at the end: the chance of the ones above stays the same.
// Strength: the blade is drawn and the air is pulled in, then two beats of a big drum and a low horn under a hot ring of steel.
[1, 2].forEach(v => {
  const drum = mix([cut(speed(read('brute_slam_' + v), 0.72), 0.55), 0.9], [body(165, 48, 0.05, 0.19, 0.8), 1.0, 0.004], [cut(speed(read('hit_heavy_' + v), 0.72), 0.4), 0.6]);
  S['might_rise_' + v] = [-3.5, finish(room(mix(
    [back(cut(speed(read('swing_heavy_' + v), 0.55), 0.32, 0.8)), 0.55], [cut(speed(read('sword_draw'), v === 1 ? 0.92 : 1.0), 0.5), 0.34, 0.03],
    [drum, 0.62, 0.17], [drum, 1.0, 0.33], [cut(speed(read('hit_armor_' + (v + 1)), 0.55), 0.5), 0.36, 0.33],
    [horn([73.4, 110, 146.8], 1.15, 0.10), 0.62, 0.30], [bells([440, 587.3], 0.9, 0.30), 0.16, 0.34]), 0.45), { drive: 1.9, middle: 0.3, s: 1.45 })];
});
[1, 2, 3].forEach(v => S['might_land_' + v] = [-7, finish(room(mix(
  [cut(speed(read('swing_heavy_' + v), 0.95), 0.22), 0.40], [cut(speed(read('hit_heavy_' + v), 0.75), 0.4), 0.8, 0.03], [body(160, 52, 0.045, 0.15, 0.6), 0.95, 0.035],
  [cut(speed(read('hit_armor_' + v), 0.6), 0.4), 0.34, 0.03], [horn([110, 146.8], 0.6, 0.05), 0.42, 0.03]), 0.4), { drive: 1.7, middle: 0.3, s: 0.85 })]);
S.might_fade = [-12, finish(room(mix([back(cut(speed(read('swing_heavy_2'), 0.6), 0.5)), 0.4], [horn([110, 73.4], 0.7, 0.12), 0.6, 0.05],
  [cut(speed(read('sword_sheathe'), 0.7), 0.5), 0.35, 0.15], [body(90, 45, 0.10, 0.18, 0.6), 0.6, 0.22]), 0.5), { drive: 1.2, middle: 0.1, s: 1.0 })];
// Haste: gusts that climb one over the other, a light low push and a glassy edge at the end.
const gust = (v, from, s) => { const x = cut(speed(read('swing_heavy_' + v), from), s, 0.6); return filter(x, 'high', 260); };
[1, 2].forEach(v => S['haste_rise_' + v] = [-5, finish(room(mix(
  [back(cut(speed(read('dodge_' + v), 0.6), 0.35, 0.7)), 0.35], [gust(v, 0.55, 0.5), 0.6, 0.02], [gust(v + 1, 0.78, 0.45), 0.7, 0.14], [gust(v, 1.1, 0.4), 0.75, 0.25],
  [body(150, 58, 0.045, 0.13, 0.5), 0.75, 0.24], [cut(speed(read('hit_heavy_' + v), 0.95), 0.3), 0.35, 0.24], [bells([587.3, 880, 1174.7], 0.8, 0.22, 0.03), 0.22, 0.24],
  [cut(speed(read('sword_draw'), 1.35), 0.4), 0.22, 0.10]), 0.4), { drive: 1.6, middle: 0.25, s: 1.1 })]);
[1, 2, 3].forEach(v => S['haste_land_' + v] = [-9, finish(room(mix(
  [gust(v, 0.8, 0.4), 0.7], [gust(v % 3 + 1, 1.15, 0.35), 0.7, 0.07], [body(150, 62, 0.04, 0.10, 0.4), 0.6, 0.05], [bells([587.3, 880], 0.5, 0.16, 0.03), 0.20, 0.06]), 0.35), { drive: 1.5, middle: 0.2, s: 0.7 })]);
S.haste_fade = [-13, finish(room(mix([gust(2, 0.5, 0.7), 0.7], [bells([880, 587.3], 0.7, 0.2, 0.1), 0.25, 0.05], [body(100, 50, 0.08, 0.12, 0.4), 0.3, 0.1]), 0.5), { drive: 1.1, middle: 0.1, s: 0.9 })];
// Healing: breath drawn in, two beats of a heart and a chord of bowls that opens over a low choir.
const beat = body(92, 46, 0.05, 0.12, 0.5);
const choir = (notes, s, rise) => filter(filter(horn(notes, s, rise), 'low', 900), 'low', 1400);
[1, 2].forEach(v => S['mend_rise_' + v] = [-4.5, finish(room(mix(
  [filter(back(cut(speed(read('swing_heavy_' + v), 0.5), 0.4, 0.9)), 'low', 1800), 0.40], [beat, 0.95, 0.34], [beat, 0.75, 0.62], [cut(speed(read('hit_heavy_' + v), 0.6), 0.35), 0.22, 0.34],
  [choir([146.8, 220, 293.7], 1.5, 0.35), 0.50, 0.12], [bells(v === 1 ? [293.7, 370, 440, 587.3] : [293.7, 440, 554.4, 587.3], 1.5, 0.5, 0.07), 0.62, 0.34], [glass(8, 0.9, 1800, 4400, 0.6), 0.07, 0.4]), 0.7),
  { drive: 1.4, middle: 0.15, s: 1.8 })]);
[1, 2, 3].forEach(v => S['mend_land_' + v] = [-8, finish(room(mix(
  [beat, 0.9, 0.0], [beat, 0.6, 0.27], [choir([146.8, 220], 1.0, 0.12), 0.40], [bells([[293.7, 440], [370, 440], [293.7, 587.3]][v - 1], 1.0, 0.36, 0.05), 0.6, 0.02]), 0.6), { drive: 1.3, middle: 0.15, s: 1.2 })]);
// The Sineira: a church bell of bronze. The partials of a real one, that do not agree, and a hum that stays.
function tower(hz, s, gone, hard = 1) {
  const y = new Float64Array(secs(s));
  for (const [ratio, part, life] of [[0.5, 0.75, 1.6], [0.502, 0.4, 1.5], [1, 1, 1], [1.003, 0.6, 1], [1.19, 0.75, 0.75], [1.5, 0.45, 0.55], [2, 0.8, 0.5], [2.006, 0.4, 0.5], [2.52, 0.28 * hard, 0.3], [2.66, 0.26 * hard, 0.28], [3.01, 0.30 * hard, 0.25], [4.17, 0.22 * hard, 0.15], [5.43, 0.16 * hard, 0.10], [6.8, 0.10 * hard, 0.07]]) {
    const turn = rnd() * 6.28;
    for (let i = 0; i < y.length; i++) { const t = i / SR; y[i] += Math.sin(2 * Math.PI * hz * ratio * t + turn) * Math.exp(-t / (gone * life)) * Math.min(t / 0.002, 1) * part; }
  }
  return y;
}
[1, 2].forEach(v => S['toll_' + v] = [-2.5, finish(room(mix(
  [tower(v === 1 ? 196 : 185, 2.0, 0.55), 1], [cut(speed(read('hit_armor_' + v), 0.5), 0.3), 0.35], [body(150, 50, 0.05, 0.16, 0.7), 0.7, 0.004], [cut(speed(read('swing_heavy_' + v), 0.6), 0.5), 0.30, 0.02]), 0.6), { drive: 1.6, middle: 0.2, s: 2.0 })]);
S.toll_soft = [-9, finish(room(mix([tower(147, 1.9, 0.6, 0.4), 1]), 0.7), { drive: 1.2, middle: 0.1, s: 1.9 })];
[1, 2].forEach(v => S['bronze_rise_' + v] = [-3.5, finish(room(mix(
  [back(cut(speed(read('swing_heavy_' + v), 0.6), 0.3, 0.8)), 0.4], [tower(110, 1.8, 0.45), 1, 0.30], [body(130, 45, 0.06, 0.2, 0.8), 0.9, 0.30], [cut(speed(read('brute_slam_' + v), 0.8), 0.5), 0.5, 0.30], [cut(speed(read('hit_armor_' + (v + 1)), 0.45), 0.5), 0.35, 0.30]), 0.5), { drive: 1.6, middle: 0.2, s: 1.8 })]);
[1, 2].forEach(v => S['bronze_land_' + v] = [-9, finish(room(mix([tower(147, 1.2, 0.3), 1, 0.28], [body(140, 52, 0.05, 0.14, 0.5), 0.6, 0.28], [cut(speed(read('hit_armor_' + v), 0.5), 0.4), 0.4, 0.28]), 0.4), { drive: 1.4, middle: 0.2, s: 1.2 })]);
[1, 2, 3].forEach(v => S['bronze_hit_' + v] = [-3.5, finish(room(mix([blow('hit_armor_' + v, 'hit_heavy_' + v, 'swing_' + v, 'hit_armor_' + (v + 1)), 0.8], [tower([220, 233, 208][v - 1], 0.9, 0.2), 0.9, 0.004]), 0.3), { drive: 1.7, s: 0.9 })]);
[1, 2].forEach(v => S['bronze_break_' + v] = [-1, finish(room(mix(
  [blow('hit_heavy_' + v, 'brute_slam_' + v, 'swing_heavy_' + v, 'hit_armor_' + v, 1.3), 1], [tower(98, 1.4, 0.28), 0.75, 0.004], [cut(speed(read('hit_wall_' + v), 0.7), 0.5), 0.5, 0.01],
  ...[0.09, 0.19, 0.27, 0.40, 0.52].map((t, i) => [cut(speed(read('hit_armor_' + (i % 4 + 1)), 0.8 + i * 0.12), 0.3), 0.32 - i * 0.04, t])), 0.45), { drive: 2.0, middle: 0.35, s: 1.4 })]);
S.vigil_rise = [-6, finish(room(mix(...Array.from({ length: 12 }, (_, i) => [filter(cut(speed(read('ember_throw_' + (i % 3 + 1)), 1.3), 0.16), 'high', 700), 0.16, i * 0.034]),
  [choir([146.8, 220, 293.7], 1.8, 0.5), 0.5, 0.1], [tower(293.7, 1.6, 0.5, 0.3), 0.55, 0.40]), 0.7), { drive: 1.3, middle: 0.1, s: 2.0 })];
[1, 2].forEach(v => S['vigil_pulse_' + v] = [-13, finish(room(mix([bells(v === 1 ? [293.7, 440] : [370, 440], 1.0, 0.36, 0.05), 0.7], [beat, 0.5]), 0.6), { drive: 1.2, middle: 0.1, s: 1.1 })]);
S.vigil_out = [-11, finish(room(mix([filter(back(cut(speed(read('swing_heavy_2'), 0.7), 0.4)), 'low', 2400), 0.5], [bells([440, 293.7, 220], 1.0, 0.3, 0.09), 0.6, 0.05]), 0.6), { drive: 1.1, middle: 0.1, s: 1.2 })];
S.last_rise = [-7, finish(room(mix([back(tower(98, 0.75, 0.3, 0.4)), 0.7], [choir([98, 146.8, 196], 1.1, 0.7), 0.7]), 0.5), { drive: 1.4, middle: 0.1, s: 1.2 })];
S.last_toll = [0, finish(room(mix([tower(73.4, 3.4, 1.1), 1], [tower(146.8, 2.4, 0.6, 0.6), 0.35, 0.006], [body(110, 36, 0.10, 0.35, 1.2), 0.9, 0.004], [cut(speed(read('king_slam_1'), 0.7), 0.8), 0.55], [choir([146.8, 220, 293.7, 440], 2.6, 0.25), 0.35, 0.1]), 0.8), { drive: 1.9, middle: 0.2, s: 3.6 })];
[1, 2].forEach(v => S['ward_hold_' + v] = [-3, finish(room(mix([tower(v === 1 ? 294 : 330, 1.2, 0.3), 1], [body(150, 55, 0.05, 0.14, 0.5), 0.8], [glass(10, 0.7, 1800, 5000, 0.2), 0.14]), 0.5), { drive: 1.7, middle: 0.2, s: 1.2 })]);
S.ward_fade = [-12, finish(room(mix([bells([587.3, 440, 293.7], 1.0, 0.26, 0.1), 0.7], [back(cut(speed(read('swing_heavy_2'), 0.6), 0.45)), 0.3]), 0.6), { drive: 1.1, middle: 0.1, s: 1.1 })];

fs.mkdirSync(TO, { recursive: true });
const bank = {};
console.log('name              s     peak dB  rms dB  loudest at  start  end');
for (const name in S) {
  const [volume, x] = S[name];
  write(name, x);
  (bank[name.replace(/_\d$/, '')] ??= []).push(`[preload("res://${TO}${name}.wav"), ${volume.toFixed(1)}]`);
  let top = 0, at = 0, sum = 0;
  x.forEach((v, i) => { sum += v * v; if (Math.abs(v) > top) { top = Math.abs(v); at = i; } });
  console.log(name.padEnd(16), (x.length / SR).toFixed(2), (20 * Math.log10(top)).toFixed(1).padStart(8), (10 * Math.log10(sum / x.length)).toFixed(1).padStart(8), (at / SR).toFixed(3).padStart(9), Math.abs(x[0]).toFixed(4).padStart(9), Math.abs(x[x.length - 1]).toFixed(4));
}
const out = ['class_name GroupSounds', '## Written by tools/make_group_sounds.js. Do not edit by hand.', '', '## The same shape as SoundBank.EFFECTS: the variations of each sound, with the volume in dB.',
  'const EFFECTS: Dictionary[StringName, Array] = {'];
for (const name in bank) out.push(`\t&"${name}": [`, ...bank[name].map(e => `\t\t${e},`), '\t],');
fs.writeFileSync('scripts/group/group_sounds.gd', out.join('\n') + '\n}\n');
