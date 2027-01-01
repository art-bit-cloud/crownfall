// Draws two grounds of the open world that repeat without a seam: the mud of the road, trodden and full of clods, and sand with small stones.
// Nothing is downloaded. mud_a, grit_a: colour, and the height in alpha. mud_b, grit_b: slope x and y, roughness, and how open to the light.
// Usage: node tools/make_ground_textures.js     Then import the project.
const fs = require('fs'), zlib = require('zlib'), path = require('path');
const N = 1024;
const hash = (x, y, s) => { let h = Math.imul(x, 374761393) ^ Math.imul(y, 668265263) ^ Math.imul(s, 1274126177); h = Math.imul(h ^ (h >>> 13), 1274126177); h ^= h >>> 16; h = Math.imul(h, 2246822519); return ((h ^ (h >>> 13)) >>> 0) / 4294967296; };
const mod = (a, n) => ((a % n) + n) % n, mix = (a, b, t) => a + (b - a) * t, step = (a, b, x) => { x = Math.min(Math.max((x - a) / (b - a), 0), 1); return x * x * (3 - 2 * x); };
function noise(u, v, px, py, s) {
	const x = u * px, y = v * py, i = Math.floor(x), j = Math.floor(y), f = step(0, 1, x - i), g = step(0, 1, y - j);
	const at = (a, b) => hash(mod(i + a, px), mod(j + b, py), s);
	return mix(mix(at(0, 0), at(1, 0), f), mix(at(0, 1), at(1, 1), f), g);
}
function fbm(u, v, px, py, s, many) { let sum = 0, share = 0.5, all = 0; for (let k = 0; k < many; k++) { sum += noise(u, v, px << k, py << k, s + k) * share; all += share; share *= 0.5; } return sum / all; }
// round stones of one size: how high they stand here, and which one it is
function stones(u, v, px, s, share, least, most) {
	const x = u * px, y = v * px, i = Math.floor(x), j = Math.floor(y); let best = 0, name = 0;
	for (let b = -1; b <= 1; b++) for (let a = -1; a <= 1; a++) {
		const cx = mod(i + a, px), cy = mod(j + b, px); if (hash(cx, cy, s + 9) > share) continue;
		const dx = i + a + mix(0.2, 0.8, hash(cx, cy, s)) - x, dy = j + b + mix(0.2, 0.8, hash(cx, cy, s + 1)) - y, t = hash(cx, cy, s + 2) * Math.PI, c = Math.cos(t), n = Math.sin(t);
		const r = mix(least, most, hash(cx, cy, s + 3)), g = mix(0.62, 1, hash(cx, cy, s + 4)), way = Math.atan2(dy, dx);
		const d = Math.hypot(dx * c + dy * n, (dy * c - dx * n) / g) / (r * (1 + 0.10 * Math.sin(way * 3 + t * 7) + 0.06 * Math.sin(way * 5 + t * 3)));
		const h = d < 1 ? Math.pow(1 - d * d, 0.42) * r : 0; if (h > best) { best = h; name = hash(cx, cy, s + 5); }
	}
	return [best, name];
}
const clamp = x => Math.min(Math.max(x, 0), 1), byte = x => Math.round(clamp(x) * 255), blend = (p, q, t) => p.map((c, k) => mix(c, q[k], t));
// how: gives [height in shares of the width of the image, colour, roughness]
function ground(name, how) {
	const high = new Float32Array(N * N), look = new Array(N * N); let low = Infinity, top = -Infinity;
	for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) { const i = y * N + x, one = how(x / N, y / N); high[i] = one[0]; look[i] = one; low = Math.min(low, one[0]); top = Math.max(top, one[0]); }
	const a = Buffer.alloc(N * N * 4), b = Buffer.alloc(N * N * 4), at = (x, y) => high[mod(y, N) * N + mod(x, N)];
	for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
		const i = y * N + x, dx = (at(x + 1, y) - at(x - 1, y)) * N / 2, dy = (at(x, y + 1) - at(x, y - 1)) * N / 2, l = Math.hypot(dx, dy, 1);
		let around = 0; for (const r of [3, 9, 20]) for (const [p, q] of [[r, 0], [-r, 0], [0, r], [0, -r]]) around += Math.max(at(x + p, y + q) - high[i], 0) * N / r;
		const open = Math.min(Math.max(1 - around * 0.085, 0.3), 1);
		for (let k = 0; k < 3; k++) a[i * 4 + k] = byte(look[i][1][k] * mix(0.55, 1, open));
		a[i * 4 + 3] = byte((high[i] - low) / (top - low)); b[i * 4] = byte(-dx / l * 0.5 + 0.5); b[i * 4 + 1] = byte(dy / l * 0.5 + 0.5); b[i * 4 + 2] = byte(look[i][2]); b[i * 4 + 3] = byte(open);
	}
	const to = path.join(__dirname, '../assets/textures/map/'); png(to + name + '_a.png', a); png(to + name + '_b.png', b); console.log(name);
}
const table = Array.from({ length: 256 }, (_, n) => { for (let k = 0; k < 8; k++) n = n & 1 ? 0xedb88320 ^ (n >>> 1) : n >>> 1; return n >>> 0; });
const crc = d => { let c = 0xffffffff; for (const x of d) c = table[(c ^ x) & 255] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; };
const part = (name, data) => { const d = Buffer.concat([Buffer.from(name), data]), o = Buffer.alloc(d.length + 8); o.writeUInt32BE(data.length, 0); d.copy(o, 4); o.writeUInt32BE(crc(d), d.length + 4); return o; };
function png(file, data) {
	const rows = Buffer.alloc((N * 4 + 1) * N); for (let y = 0; y < N; y++) data.copy(rows, y * (N * 4 + 1) + 1, y * N * 4, (y + 1) * N * 4);
	const head = Buffer.alloc(13); head.writeUInt32BE(N, 0); head.writeUInt32BE(N, 4); head[8] = 8; head[9] = 6;
	fs.writeFileSync(file, Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), part('IHDR', head), part('IDAT', zlib.deflateSync(rows, { level: 9 })), part('IEND', Buffer.alloc(0))]));
}
ground('mud', (u, v) => {
	const wu = u + (fbm(u, v, 6, 6, 11, 4) - 0.5) * 0.08, wv = v + (fbm(u, v, 6, 6, 31, 4) - 0.5) * 0.08;
	const wide = fbm(wu, wv, 4, 4, 51, 4), lump = 1 - Math.abs(fbm(wu, wv, 13, 13, 71, 4) * 2 - 1), grain = fbm(u, v, 64, 64, 91, 4), clods = stones(wu, wv, 34, 111, 0.40, 0.14, 0.42), crumbs = stones(u, v, 90, 131, 0.45, 0.15, 0.42);
	// where feet and hooves went in
	const dent = Math.max(stones(wu, wv, 7, 151, 0.55, 0.16, 0.30)[0] / 0.30, stones(wu, wv, 11, 171, 0.4, 0.14, 0.26)[0] / 0.30);
	const dry = step(0.44, 0.66, wide + (grain - 0.5) * 0.4);
	const h = wide * 0.030 + lump * 0.018 + clods[0] / 34 * 0.55 * mix(0.35, 1, dry) + crumbs[0] / 90 * 0.6 + grain * 0.004 - dent * 0.020;
	let rgb = blend([0.215, 0.165, 0.118], [0.375, 0.305, 0.225], dry * 0.75 + (grain - 0.5) * 0.35);
	rgb = blend(rgb, [0.165, 0.125, 0.09], dent * 0.55); rgb = blend(rgb, [0.42, 0.35, 0.265], clods[0] > 0.02 ? 0.22 + clods[1] * 0.25 : 0);
	return [h, rgb.map(c => c * mix(0.86, 1.14, grain)), mix(0.70, 0.93, dry) - dent * 0.06];
});
ground('grit', (u, v) => {
	const wide = fbm(u, v, 5, 5, 211, 4), grain = fbm(u, v, 128, 128, 231, 3), wave = fbm(u, v, 18, 18, 251, 4), thick = step(0.36, 0.62, wide);
	let h = wave * 0.012 + wide * 0.012 + grain * 0.003, rgb = blend([0.44, 0.375, 0.285], [0.33, 0.275, 0.205], wave * 0.8 + (grain - 0.5) * 0.9), rough = 0.92;
	for (const [px, s, share, sink] of [[96, 301, 0.55, 0.5], [44, 331, 0.42, 0.42], [19, 361, 0.34, 0.45]]) {
		const one = stones(u, v, px, s, share * mix(0.45, 1, thick), 0.14, 0.44), up = one[0] / px * (1 - sink); if (one[0] <= 0.03) continue;
		const body = wide * 0.012 + 0.006 + up; if (body <= h) continue; h = body;
		const vein = fbm(u, v, 40, 40, s + 50, 3), pale = mix(0.24, 0.52, one[1]) * mix(0.82, 1.15, vein), warm = hash(Math.floor(one[1] * 9999), 3, s); rgb = [pale * mix(0.98, 1.10, warm), pale * mix(0.98, 0.97, warm), pale * mix(1.0, 0.80, warm)]; rough = 0.80;
	}
	return [h, rgb, rough];
});
