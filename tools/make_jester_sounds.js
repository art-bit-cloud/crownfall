// Two sounds of the fight with the king of the circus, made from nothing: node tools/make_jester_sounds.js
const fs = require('fs'), path = require('path'); const R = 32000, OUT = path.join(__dirname, '..', 'assets', 'audio', 'circus');
let seed = 5; const rnd = () => { seed = (seed * 1103515245 + 12345) & 0x7fffffff; return seed / 0x7fffffff * 2 - 1; };
function save(name, seconds, peak, wave) {
  const n = Math.round(seconds * R), d = new Float64Array(n); let top = 0; for (let i = 0; i < n; i++) { d[i] = wave(i / R) * Math.min(1, (n - i) / (R * .03)); top = Math.max(top, Math.abs(d[i])); }
  const b = Buffer.alloc(44 + n * 2); b.write('RIFF', 0); b.writeUInt32LE(b.length - 8, 4); b.write('WAVEfmt ', 8); b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22); b.writeUInt32LE(R, 24); b.writeUInt32LE(R * 2, 28); b.writeUInt16LE(2, 32); b.writeUInt16LE(16, 34); b.write('data', 36); b.writeUInt32LE(n * 2, 40);
  for (let i = 0; i < n; i++) b.writeInt16LE(Math.round(d[i] / top * peak * 32767), 44 + i * 2); fs.writeFileSync(path.join(OUT, name), b);
}
let lo = 0, air = 0;
// smoke: a soft blow, and cloth that is pulled away
save('poof.wav', .9, .8, s => { lo += (rnd() - lo) * (.02 + .30 * Math.exp(-s * 9)); air += (rnd() - air) * .5; return lo * 2.4 * Math.exp(-s * 7) + Math.sin(6.2832 * (70 * s + 5 * (1 - Math.exp(-s * 24)))) * Math.exp(-s * 15) + air * .16 * Math.sin(Math.PI * Math.min(1, s / .5)) ** 2; });
// the lid and the spring behind it
let ph = 0; save('spring.wav', 1.7, .85, s => { const wob = 1 + .16 * Math.sin(6.2832 * 13 * s) * Math.exp(-s * 1.6); ph += 6.2832 * (150 + 60 * Math.exp(-s * 5)) * wob / R; return rnd() * Math.exp(-s * 55) * 1.6 + (Math.sin(ph) + .55 * Math.sin(2.76 * ph) + .32 * Math.sin(5.4 * ph) + .2 * Math.sin(8.9 * ph)) * .5 * Math.exp(-s * 3.2) + .5 * Math.sin(6.2832 * 58 * s) * Math.exp(-s * 9); });
