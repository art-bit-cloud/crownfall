// Makes the sounds of the Mago dos Corvos from the recordings that are already in the game, with the helpers of tools/make_group_sounds.js,
// and writes scripts/crow_sounds.gd.      Usage: node tools/make_crow_sounds.js
const fs = require('fs'), path = require('path');
const kit = fs.readFileSync(path.join(__dirname, 'make_group_sounds.js'), 'utf8').split('const S = {};')[0].replace(/^const fs.*$/m, '').replace("TO = 'assets/audio/group/'", "TO = 'assets/audio/crow/'").replace('let seed = 7', 'let seed = 41');
const { read, speed, cut, back, filter, mix, body, glass, bells, horn, room, finish, write, secs, rnd, SR, TO } =
  new Function('fs', 'require', kit + '\nreturn { read, speed, cut, back, filter, mix, body, glass, bells, horn, room, finish, write, secs, rnd, SR, TO };')(fs, require);
const S = {};
/// A tone that slides, with a shake in it: the voice of the dark things. from and to in Hz.
function slide(from, to, s, shake = 0, rough = 5) {
  const y = new Float64Array(secs(s));
  let phase = 0;
  for (let i = 0; i < y.length; i++) {
    const t = i / SR, p = t / s, hz = from * Math.pow(to / from, p) * (1 + shake * Math.sin(2 * Math.PI * 17 * t));
    phase += 2 * Math.PI * hz / SR;
    for (let k = 1; k <= rough; k++) y[i] += Math.sin(phase * k + k) / (k * 1.4);
    y[i] *= Math.min(p / 0.08, 1) * Math.pow(1 - p, 0.7);
  }
  return y;
}
/// A blade that turns: air cut many times in a second.
function whirl(name, rate, s, times) {
  const x = cut(speed(read(name), rate), s, 0.6);
  return x.map((v, i) => v * (0.35 + 0.65 * Math.pow(Math.abs(Math.sin(Math.PI * times * i / SR)), 0.7)));
}
/// Air that is pulled and then let go, louder and louder.
const gather = (name, rate, s) => back(cut(speed(read(name), rate), s, 0.9));
[1, 2, 3].forEach(v => S['crow_bolt_' + v] = [-7, finish(mix([whirl('swing_' + v, 1.05, 0.30, 26), 0.9], [slide(620 + v * 30, 190, 0.26, 0.03), 0.34], [cut(speed(read('ember_throw_' + v), 0.8), 0.3), 0.4]), { drive: 1.5, middle: 0.2, s: 0.4 })]);
[1, 2, 3].forEach(v => S['crow_bolt_hit_' + v] = [-7, finish(room(mix([cut(speed(read('ember_burst_' + (v % 2 + 1)), 1.25), 0.35), 0.7], [body(210, 70, 0.03, 0.07, 0.25), 0.8], [glass(7, 0.35, 1500, 5200, 0.05), 0.22]), 0.25), { drive: 1.6, s: 0.5 })]);
[1, 2].forEach(v => S['dark_ring_' + v] = [-4, finish(room(mix([gather('swing_heavy_' + v, 0.7, 0.10), 0.4], [body(150, 40, 0.06, 0.22, 0.8), 1.0, 0.03], [cut(speed(read('brute_slam_' + v), 0.85), 0.5), 0.7, 0.03], [slide(260, 62, 0.5, 0.05), 0.40, 0.03], [horn([55, 82.4], 0.8, 0.04), 0.35, 0.04]), 0.45), { drive: 1.9, s: 1.0 })]);
[1, 2].forEach(v => S['disc_throw_' + v] = [-3.5, finish(room(mix([whirl('swing_heavy_' + v, 0.62, 0.75, 19), 1], [whirl('sword_draw', 1.25, 0.5, 19), 0.35, 0.02], [slide(170, 420, 0.55, 0.04), 0.35], [body(120, 46, 0.05, 0.14, 0.5), 0.7]), 0.35), { drive: 1.7, middle: 0.3, s: 0.95 })]);
[1, 2].forEach(v => S['disc_break_' + v] = [-1.5, finish(room(mix([cut(speed(read('hit_heavy_' + v), 0.85), 0.4), 0.9], [cut(speed(read('hit_wall_' + v), 0.9), 0.4), 0.7, 0.005], [glass(40, 0.9, 1200, 6800, 0.30), 0.45, 0.01], [body(170, 44, 0.05, 0.18, 0.7), 1.0], [slide(520, 90, 0.5, 0.06), 0.30],
  ...[0.06, 0.11, 0.17, 0.22].map((t, i) => [cut(speed(read('swing_' + (i % 4 + 1)), 1.5 + i * 0.1), 0.18), 0.30, t])), 0.4), { drive: 2.0, middle: 0.35, s: 1.2 })]);
[1, 2, 3].forEach(v => S['disc_shard_' + v] = [-7, finish(mix([cut(speed(read('hit_' + v), 1.35), 0.22), 0.8], [cut(speed(read('hit_armor_' + v), 1.5), 0.2), 0.35], [glass(9, 0.4, 2200, 7600, 0.06), 0.40], [body(240, 90, 0.02, 0.05, 0.2), 0.6]), { drive: 1.7, s: 0.45 })]);
// The light goes out: everything is pulled in, a low bell without an attack, and a chord that does not agree.
S.eclipse_open = [-1.5, finish(room(mix([gather('swing_heavy_2', 0.5, 0.35), 0.5], [body(96, 31, 0.12, 0.45, 1.5), 1.0, 0.30], [cut(speed(read('king_slam_1'), 0.62), 0.9), 0.55, 0.30], [horn([49, 73.4, 77.8, 103.8], 2.1, 0.5), 0.75, 0.24], [bells([155.6, 164.8, 233.1], 1.8, 0.6), 0.28, 0.34], [slide(330, 55, 1.0, 0.03), 0.22, 0.28]), 0.8), { drive: 1.7, middle: 0.1, s: 2.4 })];
[1, 2].forEach(v => S['eclipse_hum_' + v] = [-12, finish(room(mix([horn(v === 1 ? [49, 73.4, 77.8] : [46.2, 69.3, 77.8], 1.7, 0.6), 1], [gather('ember_charge', 0.5, 0.9), 0.18]), 0.7), { drive: 1.2, middle: 0.05, s: 1.8 })]);
S.eclipse_end = [-9, finish(room(mix([gather('swing_heavy_1', 0.55, 0.5), 0.6], [slide(60, 240, 0.5, 0.02), 0.4], [bells([233.1, 164.8], 1.0, 0.3, 0.06), 0.4, 0.45]), 0.6), { drive: 1.2, middle: 0.1, s: 1.3 })];
// A thread that is stretched, then the sky that comes down: the loudest moment is the next sound.
S.star_pull = [-5, finish(room(mix([bells([587.3, 880, 1174.7], 0.9, 0.35, 0.03), 0.45], [slide(1400, 230, 0.72, 0.015, 3), 0.40, 0.02], [gather('swing_heavy_3', 0.45, 0.66), 0.9, 0.0], [gather('ember_burst_1', 0.5, 0.64), 0.7], [horn([98, 146.8], 0.75, 0.6), 0.35]), 0.4), { drive: 1.5, middle: 0.2, s: 0.95 })];
[1, 2].forEach(v => S['star_hit_' + v] = [1, finish(room(mix([cut(speed(read('king_slam_' + v), 0.72), 1.0), 1], [cut(speed(read('ember_burst_' + v), 0.55), 0.9), 0.75], [body(130, 30, 0.10, 0.40, 1.4), 1.0], [cut(speed(read('hit_wall_' + v), 0.6), 0.7), 0.5, 0.02], [glass(60, 1.3, 1400, 7600, 0.6), 0.30, 0.03], [bells([293.7, 440, 587.3], 1.6, 0.5), 0.22, 0.05]), 0.7), { drive: 2.1, middle: 0.3, s: 2.2 })]);
S.planets_rise = [-2, finish(room(mix([horn([41.2, 61.7, 82.4, 98], 2.0, 1.1), 1.0], [slide(38, 92, 1.4, 0.02), 0.45], ...[0, 0.12, 0.25, 0.38, 0.52, 0.66, 0.80].map((t, i) => [bells([[196], [233.1], [261.6], [311.1], [349.2], [392], [98, 196]][i], 1.2, 0.45), 0.24, t]), [gather('king_windup_1', 0.6, 1.1), 0.35]), 0.8), { drive: 1.6, middle: 0.1, s: 2.3 })];
[1, 2].forEach(v => S['planet_fall_' + v] = [-6, finish(mix([gather('swing_heavy_' + v, 0.6, 0.30), 0.9], [slide(420 - v * 30, 110, 0.34, 0.03), 0.5], [gather('ember_burst_' + v, 0.7, 0.28), 0.5]), { drive: 1.6, middle: 0.2, s: 0.42 })]);
[1, 2, 3].forEach(v => S['planet_hit_' + v] = [-2, finish(room(mix([cut(speed(read('brute_slam_' + v), 0.75), 0.6), 1], [cut(speed(read('hit_wall_' + v), 0.7), 0.5), 0.6, 0.004], [body(140, 38, 0.07, 0.24, 0.9), 1.0], [cut(speed(read('ember_burst_' + (v % 2 + 1)), 0.7), 0.5), 0.45]), 0.5), { drive: 2.0, middle: 0.3, s: 1.1 })]);
S.planet_last = [2, finish(room(mix([cut(speed(read('king_slam_1'), 0.55), 1.4), 1], [cut(speed(read('king_slam_2'), 0.8), 0.9), 0.6, 0.03], [body(110, 26, 0.14, 0.6, 2.0), 1.1], [cut(speed(read('gate_open'), 0.6), 1.2), 0.35, 0.05], [cut(speed(read('hit_wall_1'), 0.5), 0.9), 0.5, 0.02], [horn([41.2, 61.7, 65.4], 2.2, 0.08), 0.45, 0.06], [glass(50, 1.6, 900, 5200, 0.9), 0.20, 0.08]), 0.8), { drive: 2.2, middle: 0.25, s: 3.0 })];

fs.mkdirSync(TO, { recursive: true });
const bank = {};
console.log('name              s     peak dB  rms dB  loudest at');
for (const name in S) {
  const [volume, x] = S[name];
  write(name, x);
  (bank[name.replace(/_\d$/, '')] ??= []).push(`[preload("res://${TO}${name}.wav"), ${volume.toFixed(1)}]`);
  let top = 0, at = 0, sum = 0;
  x.forEach((v, i) => { sum += v * v; if (Math.abs(v) > top) { top = Math.abs(v); at = i; } });
  console.log(name.padEnd(16), (x.length / SR).toFixed(2), (20 * Math.log10(top)).toFixed(1).padStart(8), (10 * Math.log10(sum / x.length)).toFixed(1).padStart(8), (at / SR).toFixed(3).padStart(9));
}
const out = ['class_name CrowSounds', '## Written by tools/make_crow_sounds.js. Do not edit by hand.', '', '## The same shape as SoundBank.EFFECTS: the variations of each sound, with the volume in dB.', 'const EFFECTS: Dictionary[StringName, Array] = {'];
for (const name in bank) out.push(`\t&"${name}": [`, ...bank[name].map(e => `\t\t${e},`), '\t],');
fs.writeFileSync('scripts/crow_sounds.gd', out.join('\n') + '\n}\n');
