// Draws the rock of the cliffs and of the mountains: broken faces, cracks and grain, that repeat without a seam. Nothing is downloaded.
// cliff_a: colour, and the height in alpha. cliff_b: slope x and y, roughness, and how open to the light. As the other grounds of the map.
// Usage: node tools/make_cliff_texture.js     Then import the project.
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
// flat faces that lean each to its side, and the crack between them
function faces(u, v, px, py, s) {
	const x = u * px, y = v * py, i = Math.floor(x), j = Math.floor(y); let one = 9, two = 9, face = 0, name = 0;
	for (let b = -1; b <= 1; b++) for (let a = -1; a <= 1; a++) {
		const cx = mod(i + a, px), cy = mod(j + b, py), dx = i + a + hash(cx, cy, s) - x, dy = j + b + hash(cx, cy, s + 1) - y, d = Math.hypot(dx, dy);
		if (d < one) { two = one; one = d; name = hash(cx, cy, s + 4); face = name + (hash(cx, cy, s + 2) - 0.5) * dx * 1.5 + (hash(cx, cy, s + 3) - 0.35) * dy * 1.5; } else if (d < two) two = d;
	}
	return [face, two - one, name];
}
const high = new Float32Array(N * N), tone = new Float32Array(N * N), crack = new Float32Array(N * N);
for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
	const u = x / N, v = y / N, i = y * N + x;
	const wu = u + (fbm(u, v, 5, 5, 11, 4) - 0.5) * 0.16, wv = v + (fbm(u, v, 5, 5, 31, 4) - 0.5) * 0.16;
	const big = faces(wu, wv + wu * 0, 4, 6, 51), mid = faces(wu, wv, 9, 15, 71), small = faces(wu, wv, 26, 38, 91);
	const grain = fbm(u, v, 32, 32, 111, 5), fine = fbm(u, v, 128, 128, 211, 3), wide = fbm(u, v, 3, 4, 131, 5), layer = fbm(wu, wv, 2, 24, 151, 3);
	crack[i] = Math.max(1 - step(0, 0.028, big[1]), (1 - step(0, 0.03, mid[1])) * 0.5 * step(0.4, 0.6, wide));
	high[i] = big[0] * 0.42 + mid[0] * 0.22 + small[0] * 0.07 + layer * 0.16 + grain * 0.16 + fine * 0.035 + wide * 0.16 - crack[i] * 0.10;
	tone[i] = big[2] * 0.25 + mid[2] * 0.25 + wide * 0.3 + grain * 0.55 + (fine - 0.5) * 0.55 + layer * 0.2;
}
let low = Infinity, top = -Infinity; for (const h of high) { low = Math.min(low, h); top = Math.max(top, h); }
const a = Buffer.alloc(N * N * 4), b = Buffer.alloc(N * N * 4), at = (x, y) => high[mod(y, N) * N + mod(x, N)], byte = x => Math.round(Math.min(Math.max(x, 0), 1) * 255);
for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
	const i = y * N + x, h = (high[i] - low) / (top - low);
	const dx = (at(x + 1, y) - at(x - 1, y)) * 34, dy = (at(x, y + 1) - at(x, y - 1)) * 34, l = Math.hypot(dx, dy, 1);
	let around = 0; for (const r of [6, 16]) for (const [p, q] of [[r, 0], [-r, 0], [0, r], [0, -r]]) around += Math.max(at(x + p, y + q) - high[i], 0);
	const open = Math.min(Math.max(1 - around * 0.9 - crack[i] * 0.25, 0.25), 1);
	const pale = step(0.60, 0.74, fbm(x / N, y / N, 7, 7, 171, 5)) * 0.35, rust = step(0.52, 0.75, fbm(x / N, y / N, 4, 9, 191, 4)) * 0.45;
	const t = mix(0.20, 0.50, tone[i] / 1.2) * mix(0.55, 1, open);
	const rgb = [t * mix(1, 1.14, rust), t * mix(0.965, 0.93, rust), t * mix(0.92, 0.74, rust)].map(c => mix(c, 0.52 * (0.75 + 0.25 * open), pale * 0.6));
	for (let k = 0; k < 3; k++) a[i * 4 + k] = byte(rgb[k]);
	a[i * 4 + 3] = byte(h); b[i * 4] = byte(-dx / l * 0.5 + 0.5); b[i * 4 + 1] = byte(dy / l * 0.5 + 0.5); b[i * 4 + 2] = byte(0.80 + (0.5 - h) * 0.2); b[i * 4 + 3] = byte(open);
}
const table = Array.from({ length: 256 }, (_, n) => { for (let k = 0; k < 8; k++) n = n & 1 ? 0xedb88320 ^ (n >>> 1) : n >>> 1; return n >>> 0; });
const crc = d => { let c = 0xffffffff; for (const x of d) c = table[(c ^ x) & 255] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; };
const part = (name, data) => { const d = Buffer.concat([Buffer.from(name), data]), o = Buffer.alloc(d.length + 8); o.writeUInt32BE(data.length, 0); d.copy(o, 4); o.writeUInt32BE(crc(d), d.length + 4); return o; };
function png(file, data) {
	const rows = Buffer.alloc((N * 4 + 1) * N); for (let y = 0; y < N; y++) data.copy(rows, y * (N * 4 + 1) + 1, y * N * 4, (y + 1) * N * 4);
	const head = Buffer.alloc(13); head.writeUInt32BE(N, 0); head.writeUInt32BE(N, 4); head[8] = 8; head[9] = 6;
	fs.writeFileSync(file, Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), part('IHDR', head), part('IDAT', zlib.deflateSync(rows, { level: 9 })), part('IEND', Buffer.alloc(0))]));
}
const to = path.join(__dirname, '../assets/textures/map/');
png(to + 'cliff_a.png', a); png(to + 'cliff_b.png', b); console.log('cliff_a, cliff_b');
