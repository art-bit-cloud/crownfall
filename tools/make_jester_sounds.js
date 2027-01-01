// The sounds of the fight with the king of the circus and of the dolls that wake up, made from nothing: node tools/make_jester_sounds.js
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

// the dolls: straw and old cloth that move with a small creak, a dull blow on a stuffed thing, and one that falls empty
let c1 = 0, c2 = 0, cr = 0; const straw = k => { c1 += (rnd() - c1) * k; c2 += (c1 - c2) * .06; return c1 - c2; };
save('doll_stir.wav', .75, .75, s => { cr += 6.2832 * (320 + 190 * s + 60 * Math.sin(40 * s)) / R; const grain = Math.max(0, Math.sin(6.2832 * 17 * s + 3 * Math.sin(9 * s))) ** 3; return straw(.45) * (.35 + grain) * Math.sin(Math.PI * Math.min(1, s / .7)) * 1.5 + Math.sign(Math.sin(cr)) * .07 * grain * Math.exp(-((s - .32) ** 2) * 40); });
save('doll_thud.wav', .4, .8, s => Math.sin(6.2832 * (85 * s + 2.4 * (1 - Math.exp(-s * 45)))) * Math.exp(-s * 20) + straw(.3) * 1.6 * Math.exp(-s * 14));
save('doll_fall.wav', 1.0, .8, s => { const b = Math.max(0, s - .34); return straw(.35) * 1.3 * Math.exp(-s * 4) * (.5 + .5 * Math.sin(6.2832 * 11 * s) ** 2) + (s > .34 ? Math.sin(6.2832 * (62 * b + 2 * (1 - Math.exp(-b * 40)))) * Math.exp(-b * 15) * 1.2 : 0); });

// the cannon: the drum before it, and the blow. And a dagger that leaves the hand
let dr = 0; save('drum.wav', 1.35, .75, s => { const beat = (s * (16 + 7 * s)) % 1, age = beat / (16 + 14 * s); dr += (rnd() - dr) * .5; return (Math.sin(6.2832 * 118 * age * (1 + .35 * Math.exp(-age * 60))) * Math.exp(-age * 38) + dr * .7 * Math.exp(-age * 60)) * (.35 + .65 * s / 1.35); });
let bl = 0, bh = 0; save('boom.wav', 1.5, .92, s => { const r = rnd(); bl += (r - bl) * (.03 + .5 * Math.exp(-s * 22)); bh += (r - bh) * .5; return Math.sin(6.2832 * (44 * s + 4.5 * (1 - Math.exp(-s * 26)))) * Math.exp(-s * 4.5) * 1.2 + bl * 3 * Math.exp(-s * 5) + bh * .8 * Math.exp(-s * 45); });
let kn = 0; save('knife.wav', .42, .6, s => { kn += (rnd() - kn) * (.25 + .5 * Math.exp(-s * 9)); return kn * Math.sin(Math.PI * Math.min(1, s / .22)) ** 2 * (.6 + .4 * Math.sin(6.2832 * 30 * s)) + Math.sin(6.2832 * 2350 * s) * .09 * Math.exp(-s * 16); });
