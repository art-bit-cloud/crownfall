// Sounds of the circus, made from nothing: node tools/make_circus_sounds.js. The long ones loop. The tune is ours.
const fs = require('fs'), path = require('path'); const R = 32000, OUT = path.join(__dirname, '..', 'assets', 'audio', 'circus');
let seed = 11; const rnd = () => { seed = (seed * 1103515245 + 12345) & 0x7fffffff; return seed / 0x7fffffff; };
function save(name, d, peak) {
  let top = 0; for (const v of d) top = Math.max(top, Math.abs(v));
  const b = Buffer.alloc(44 + d.length * 2 + 68); b.write('RIFF', 0); b.writeUInt32LE(b.length - 8, 4); b.write('WAVEfmt ', 8); b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22);
  b.writeUInt32LE(R, 24); b.writeUInt32LE(R * 2, 28); b.writeUInt16LE(2, 32); b.writeUInt16LE(16, 34); b.write('data', 36); b.writeUInt32LE(d.length * 2, 40);
  for (let i = 0; i < d.length; i++) b.writeInt16LE(Math.round(d[i] / top * peak * 32767), 44 + i * 2);
  // the loop is written inside the file, and Godot reads it when it imports
  const at = 44 + d.length * 2; b.write('smpl', at); b.writeUInt32LE(60, at + 4); b.writeUInt32LE(1, at + 36); b.writeUInt32LE(d.length - 1, at + 56);
  fs.mkdirSync(OUT, { recursive: true }); fs.writeFileSync(path.join(OUT, name), b); console.log(name, (d.length / R).toFixed(1) + ' s');
}
// The same file without its loop.
function once(name, d, peak) { save(name, d, peak); const f = path.join(OUT, name), b = fs.readFileSync(f).subarray(0, 44 + d.length * 2); b.writeUInt32LE(b.length - 8, 4); fs.writeFileSync(f, b); }
// Noise that ends where it begins.
function noise(n, low) { const x = new Float64Array(n), over = R; const raw = []; let v = 0; for (let i = 0; i < n + over; i++) { v += (rnd() * 2 - 1 - v) * low; raw.push(v); } for (let i = 0; i < n; i++) { const k = Math.min(1, i / over); x[i] = i < over ? raw[i] * Math.sqrt(k) + raw[n + i] * Math.sqrt(1 - k) : raw[i]; } return x; }
{ // music box: a slow waltz in a minor key, some teeth of the comb bent and one missing
  const beat = 0.56, bars = 16, n = Math.round(beat * 3 * bars * R), d = new Float64Array(n);
  const bass = [45, 45, 41, 40, 45, 38, 40, 45, 45, 43, 41, 40, 38, 41, 40, 45];
  const tune = [[76, 0, 72], [71, 72, 69], [77, 0, 74], [76, 0, 0], [81, 80, 76], [77, 76, 74], [71, 74, 68], [69, 0, 0], [76, 0, 72], [74, 71, 67], [72, 69, 65], [68, 0, 71], [74, 77, 81], [80, 77, 0], [76, 71, 68], [69, 0, 0]];
  const pluck = (m, t, g) => { const bent = [71, 80].includes(m) ? -0.42 : [74].includes(m) ? 0.22 : (rnd() - .5) * .12, f = 440 * 2 ** ((m + bent - 69) / 12), from = Math.round(t * R);
    for (let i = 0; i < R * 2.4; i++) { const s = i / R; d[(from + i) % n] += g * Math.min(1, i / 40) * (Math.sin(6.2832 * f * s) * Math.exp(-s * 2.0) + .42 * Math.sin(6.2832 * f * 2.76 * s) * Math.exp(-s * 5.5) + .16 * Math.sin(6.2832 * f * 5.4 * s) * Math.exp(-s * 14)); } };
  for (let b = 0; b < bars; b++) { pluck(bass[b] + 12, b * 3 * beat, .5); pluck(bass[b] + 24 + (b % 3 ? 3 : 0), (b * 3 + 1) * beat + .02, .2); pluck(bass[b] + 31, (b * 3 + 2) * beat, .2);
    tune[b].forEach((m, k) => { if (m && !(b === 10 && k === 1)) pluck(m, (b * 3 + k) * beat + rnd() * .05 + (b % 8 === 7 ? .12 : 0), .62); }); }
  save('music_box.wav', d, .7);
  // the same waltz on the pipes of an old organ, for the great tent
  const o = new Float64Array(n);
  const pipe = (m, t, L, g) => { const f = 440 * 2 ** ((m + (rnd() - .5) * .3 - 69) / 12), from = Math.round(t * R), len = L * R; for (let i = 0; i < len + R * .12; i++) { const s = i / R, e = Math.min(1, i / (R * .035)) * (i > len ? Math.exp(-(i - len) / (R * .03)) : 1), w = 6.2832 * f * s + .35 * Math.sin(6.2832 * 5.3 * s); o[(from + i) % n] += g * e * (Math.sin(w) + .5 * Math.sin(2 * w + .4) + .33 * Math.sin(3 * w) + .2 * Math.sin(5 * w) + .3 * Math.sin(w * 1.006)); } };
  for (let b = 0; b < bars; b++) { pipe(bass[b], b * 3 * beat, .5, .9); for (const k of [1, 2]) for (const u of [12, b % 3 ? 15 : 16, 19]) pipe(bass[b] + u, (b * 3 + k) * beat, .16, .22); tune[b].forEach((m, k) => { if (m) { pipe(m - 12, (b * 3 + k) * beat, .46, .5); if (b > 7) pipe(m, (b * 3 + k) * beat, .4, .2); } }); }
  save('organ.wav', o, .6);
}
{ // wind: two bands that swell at their own pace
  const n = 24 * R, a = noise(n, .02), b = noise(n, .12), d = new Float64Array(n); let lo = 0, bp = 0;
  for (let i = 0; i < n; i++) { const t = i / n * 6.2832, f = 260 + 120 * Math.sin(t * 2) + 90 * Math.sin(t * 5 + 1), k = 2 * Math.sin(Math.PI * f / R); lo += k * bp; bp += k * (b[i] - lo - .12 * bp); d[i] = a[i] * (.8 + .4 * Math.sin(t * 3)) + bp * .22 * (.5 + .5 * Math.sin(t * 2 + 2)) ** 2; }
  save('wind.wav', d, .6);
}
{ // creak of the wheel: wood that catches and lets go
  const n = 9 * R, d = new Float64Array(n);
  for (const [t0, L, f0] of [[.4, 1.3, 210], [3.2, .9, 260], [5.0, 1.8, 180], [7.6, .7, 300]]) { let ph = 0, y1 = 0, y2 = 0; for (let i = 0; i < L * R; i++) { const s = i / (L * R), rate = 22 + 46 * Math.sin(Math.PI * s) + 6 * Math.sin(s * 37); ph += rate / R; let hit = 0; if (ph >= 1) { ph -= 1; hit = .6 + rnd() * .4; } const w = 6.2832 * f0 * (1 + .5 * s) * 3 / R, r = .994, y = hit + 2 * r * Math.cos(w) * y1 - r * r * y2; y2 = y1; y1 = y; d[Math.round(t0 * R) + i] += y * Math.sin(Math.PI * s) ** .7; } }
  save('creak.wav', d, .5);
}
{ // canvas that beats in the wind
  const n = 12 * R, soft = noise(n, .05), d = new Float64Array(n), hits = [[.6, 1], [.95, .5], [3.1, .7], [5.6, 1], [5.9, .6], [6.25, .35], [9.0, .8], [10.2, .5]];
  for (let i = 0; i < n; i++) { let e = .06; for (const [t, g] of hits) { const s = i / R - t; if (s > 0) e += g * Math.min(1, s * 60) * Math.exp(-s * 11); } d[i] = soft[i] * e; }
  save('canvas.wav', d, .6);
}
// Voices without words: buzz of a throat through the shapes of a mouth.
function mouth(buzz, shapes) { const out = new Float64Array(buzz.length); for (const [f, q, g] of shapes) { const w = 6.2832 * f / R, r = 1 - Math.PI * f / q / R; let a = 0, b = 0; for (let i = 0; i < buzz.length; i++) { const y = buzz[i] * (1 - r) + 2 * r * Math.cos(w) * a - r * r * b; b = a; a = y; out[i] += y * g; } } return out; }
{ // the king laughs behind his mask: short, falling, a little too slow at the end
  const n = Math.round(3.4 * R), buzz = new Float64Array(n); let t = .05, step = .19;
  for (let k = 0; k < 10; k++) { const f0 = 285 * .945 ** k * (k % 2 ? .94 : 1.05), L = .13 + k * .006; let ph = 0; for (let i = 0; i < L * R; i++) { const s = i / (L * R), at = Math.round(t * R) + i; if (at >= n) break; ph = (ph + f0 * (1.12 - .24 * s) * (1 + .012 * Math.sin(i / R * 190)) / R) % 1; const e = Math.sin(Math.PI * Math.min(1, s * 1.15)) ** 1.3 * .95 ** k; buzz[at] += ((ph < .45 ? Math.sin(Math.PI * ph / .45) : 0) - .28 + (rnd() - .5) * .55) * e; } t += step; step *= 1.075; }
  const v = mouth(buzz, [[620, 9, 1], [1180, 11, .7], [2650, 12, .35]]), d = new Float64Array(n);
  for (let i = 0; i < n; i++) { d[i] = v[i]; for (const [lag, g] of [[.083, .35], [.171, .26], [.293, .18], [.47, .12]]) { const q = i - Math.round(lag * R); if (q >= 0) d[i] += v[q] * g; } d[i] *= Math.min(1, (n - i) / (R * .3)); }
  once('giggle.wav', d, .8);
}
{ // whispers of the guests: breath cut into words that are not words
  const n = 14 * R, air = noise(n, .7), gate = new Float64Array(n); for (let t = .3; t < 13.4;) { const L = .07 + rnd() * .16, g = .3 + rnd() * .7; for (let i = 0; i < L * R; i++) gate[Math.round(t * R) + i] = Math.sin(Math.PI * i / (L * R)) * g; t += L + (rnd() < .2 ? .7 + rnd() : .03 + rnd() * .07); }
  const cut = air.map((v, i) => v * gate[i]), a = mouth(cut, [[520, 5, .5], [1700, 7, 1], [3300, 7, .8]]), b = mouth(cut, [[760, 5, .5], [1250, 7, 1], [2800, 7, .8]]), d = new Float64Array(n);
  for (let i = 0; i < n; i++) { const k = .5 + .5 * Math.sin(i / R * 6.2832 * 2.5); d[i] = a[i] * k + b[(i + 3 * R) % n] * (1 - k) * .7; }
  save('whispers.wav', d, .5);
}
{ // the lamps go out: air drawn in, silence, and one low blow when they come back
  const n = Math.round(5.6 * R), a = noise(n, .09), d = new Float64Array(n);
  for (let i = 0; i < n; i++) { const s = i / R; if (s < 1.1) d[i] = a[i] * 3 * (s / 1.1) ** 3; const h = s - 3.6; if (h > 0) d[i] += Math.sin(6.2832 * (44 * h + 9 * (1 - Math.exp(-h * 9)))) * Math.exp(-h * 2.4) * 1.1 + a[i] * 2.2 * Math.exp(-h * 16); }
  once('hush.wav', d, .9);
}
{ // a lamp dies
  const n = Math.round(.7 * R), d = new Float64Array(n); for (let i = 0; i < n; i++) { const s = i / R; d[i] = (rnd() * 2 - 1) * Math.exp(-s * 160) + .3 * Math.sin(6.2832 * 3150 * s) * Math.exp(-s * 26) + .22 * Math.sin(6.2832 * 4420 * s) * Math.exp(-s * 34) + (rnd() * 2 - 1) * .07 * Math.exp(-s * 7); }
  once('pop.wav', d, .5);
}
{ // the guests clap: many soft hands, slow, almost together
  const n = Math.round(5.2 * R), d = new Float64Array(n);
  for (let k = 0; k < 9; k++) for (let h = 0; h < 26; h++) { const at = Math.round((.1 + k * .52 + Math.abs(rnd() + rnd() - 1) * .07) * R), g = (.4 + rnd() * .6) * (1 - k * .03); let lo = 0, bp = 0; const c = 2 * Math.sin(Math.PI * (420 + rnd() * 700) / R); for (let i = 0; i < .09 * R && at + i < n; i++) { lo += c * bp; bp += c * ((rnd() * 2 - 1) * Math.exp(-i / R * 75) - lo - .5 * bp); d[at + i] += bp * g; } }
  once('applause.wav', d, .8);
}
{ // the switch of a great lamp
  const n = Math.round(1.6 * R), a = noise(R * 2, .3), d = new Float64Array(n); for (let i = 0; i < n; i++) { const s = i / R; d[i] = a[i] * 3 * Math.exp(-s * 60) + Math.sin(6.2832 * 62 * s) * Math.exp(-s * 7) + .35 * Math.sin(6.2832 * 412 * s) * Math.exp(-s * 13) + .2 * Math.sin(6.2832 * 1130 * s) * Math.exp(-s * 20) + .05 * Math.sin(6.2832 * 120 * s) * Math.exp(-s * 2); }
  once('clunk.wav', d, .85);
}
