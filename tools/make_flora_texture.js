// Draws what the plants of the open world are made of, six pictures in one of 1536 x 1024: a bough of spruce, tufts of pine,
// the frond of a fern, a dead twig with lichen, reeds, and a sprig of a bush. Each one grows from the middle of its lower edge. Nothing is downloaded.
// Usage: node tools/make_flora_texture.js     Then import the project.
const fs = require('fs'), zlib = require('zlib'), path = require('path');
const OUT = 1536, TALL = 1024, FINE = 2, N = OUT * FINE, H = N / 3;
const col = new Float32Array(N * H * 2 * 3), alpha = new Float32Array(N * H * 2);
let seed = 7; const rnd = () => { seed = (seed + 0x6D2B79F5) | 0; let t = Math.imul(seed ^ (seed >>> 15), 1 | seed); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
const between = (a, b) => a + (b - a) * rnd(), mix = (a, b, t) => a + (b - a) * t;
let ox = 0, oy = 0;
// places inside a picture: x -0.5..0.5, y 0 (foot) .. 1 (tip)
function line(x0, y0, x1, y1, w0, w1, a, b) {
	const ax = ox + (x0 + 0.5) * H, ay = oy + (1 - y0) * H, bx = ox + (x1 + 0.5) * H, by = oy + (1 - y1) * H, wa = w0 * H, wb = w1 * H, r = Math.max(wa, wb) + 1;
	const dx = bx - ax, dy = by - ay, l2 = dx * dx + dy * dy || 1;
	for (let y = Math.max(Math.floor(Math.min(ay, by) - r), oy + 6); y <= Math.min(Math.ceil(Math.max(ay, by) + r), oy + H - 1); y++)
		for (let x = Math.max(Math.floor(Math.min(ax, bx) - r), ox + 6); x <= Math.min(Math.ceil(Math.max(ax, bx) + r), ox + H - 7); x++) {
			const t = Math.min(Math.max(((x - ax) * dx + (y - ay) * dy) / l2, 0), 1), d = Math.hypot(x - ax - dx * t, y - ay - dy * t), w = mix(wa, wb, t);
			if (d > w) continue;
			// round: the side to the upper left is paler
			const side = ((x - ax) * dy - (y - ay) * dx) / Math.sqrt(l2) / Math.max(w, 0.5), k = 1 + side * 0.16, i = y * N + x;
			for (let c = 0; c < 3; c++) col[i * 3 + c] = mix(a[c], b[c], t) * k;
			alpha[i] = 1;
		}
}
const shade = (c, k) => c.map(v => v * k);
const WOOD = [74, 58, 42];
// a twig with needles on both sides. way: angle from straight up
function sprig(x, y, way, long, needle, thick, tones, light) {
	const steps = Math.round(long / 0.0052), bend = between(-0.25, 0.25);
	let px = x, py = y, a = way;
	for (let k = 0; k < steps; k++) {
		const t = k / steps, qx = px + Math.sin(a) * long / steps, qy = py + Math.cos(a) * long / steps;
		line(px, py, qx, qy, thick * (1 - t * 0.7), thick * (1 - t * 0.7), shade(WOOD, light), shade(WOOD, light));
		for (const s of [-1, 1]) {
			const go = a + s * between(0.55, 1.05) * (1 - t * 0.35), n = needle * between(0.75, 1.15) * (1 - t * 0.35), tone = tones[Math.floor(rnd() * tones.length)], k2 = light * between(0.8, 1.2);
			line(qx, qy, qx + Math.sin(go) * n, qy + Math.cos(go) * n, 0.0024, 0.0011, shade(tone, k2 * 0.72), shade(tone, k2 * 1.15));
		}
		px = qx; py = qy; a += bend / steps;
	}
	line(px, py, px + Math.sin(a) * needle, py + Math.cos(a) * needle, 0.0024, 0.001, shade(tones[0], light), shade(tones[0], light * 1.3));
}
// 1. spruce: a bough with twigs that hang to both sides
ox = 0; oy = 0;
const spruce = [[70, 92, 58], [84, 104, 60], [60, 86, 62], [96, 112, 64]];
for (const light of [0.62, 1.0]) {
	for (let k = 0; k < 30; k++) {
		const t = 0.02 + 0.93 * k / 30, s = k % 2 ? 1 : -1, reach = 0.44 * Math.pow(Math.sin(Math.PI * Math.min(0.16 + t * 0.86, 1)), 0.75) * between(0.72, 1.08) + 0.03;
		const x = Math.sin(t * 3) * 0.012, way = s * between(0.75, 1.0) * (1.12 - t * 0.45);
		sprig(x, t * 0.80, way + (light < 1 ? between(-0.3, 0.3) : 0), reach, 0.034, 0.0042, spruce, light * between(0.85, 1.1));
		for (let j = 0; j < 3; j++) { const u = between(0.3, 0.75); sprig(x + Math.sin(way) * reach * u, t * 0.80 + Math.cos(way) * reach * u, way + between(-0.7, 0.7), reach * between(0.25, 0.42), 0.030, 0.003, spruce, light * between(0.8, 1.15)); }
	}
	sprig(0, 0, 0, 0.88, 0.034, 0.008, spruce, light);
}
// 2. pine: a branch that forks, with a round tuft of long needles at each end
ox = H; oy = 0;
const pine = [[88, 108, 62], [104, 120, 66], [76, 100, 68], [118, 126, 70]];
const ends = [];
(function fork(x, y, a, long, thick, level) {
	const qx = x + Math.sin(a) * long, qy = y + Math.cos(a) * long; line(x, y, qx, qy, thick, thick * 0.7, WOOD, WOOD); ends.push([qx, qy, a, level]);
	if (level < 3) for (const s of [-1, 0, 1]) if (s || rnd() < 0.7) fork(qx, qy, a * 0.8 + s * between(0.45, 0.85), long * between(0.62, 0.85), thick * 0.65, level + 1);
})(0, 0, 0, 0.27, 0.011, 0);
for (const light of [0.55, 0.8, 1.08]) for (const [x, y, a, level] of ends) {
	if (level === 0 || Math.abs(x) > 0.40 || y > 0.90) continue;
	for (let k = 0; k < 60; k++) { const go = a + between(-1.9, 1.9), n = between(0.055, 0.115) * (1 - Math.abs(go - a) * 0.13), t = pine[Math.floor(rnd() * 4)], l = light * between(0.82, 1.18); const sx = x + between(-0.012, 0.012), sy = y + between(-0.03, 0.012);
		line(sx, sy, sx + Math.sin(go) * n, sy + Math.cos(go) * n, 0.0026, 0.0010, shade(t, l * 0.66), shade(t, l * 1.14)); }
}
// 3. a dead twig, with pale lichen that hangs
ox = 0; oy = H;
const grey = [104, 96, 84], lichen = [[126, 134, 104], [142, 146, 118], [110, 120, 92]];
(function twig(x, y, a, long, thick, level) {
	let px = x, py = y; for (let k = 0; k < 6; k++) { const qx = px + Math.sin(a) * long / 6, qy = py + Math.cos(a) * long / 6; if (Math.abs(qx) > 0.47 || qy > 0.98) return; const w = thick * (1 - k * 0.1), l = between(0.75, 1.1); line(px, py, qx, qy, w, w, shade(grey, l), shade(grey, l));
		if (level > 0) for (let j = 0; j < 5; j++) { const c = lichen[Math.floor(rnd() * 3)], n = between(0.010, 0.034); line(qx, qy, qx + between(-0.014, 0.014), qy - n, 0.0024, 0.0012, shade(c, 0.8), c); }
		if (level < 3 && k > 0) twig(qx, qy, a + (k % 2 ? 1 : -1) * between(0.5, 0.95), long * between(0.42, 0.6), thick * 0.55, level + 1);
		a += between(-0.16, 0.16); px = qx; py = qy; }
})(0, 0, 0, 0.92, 0.010, 0);
// 4. reeds: long blades that bend, and brown heads
ox = H; oy = H;
const reed = [[92, 112, 58], [112, 124, 62], [130, 128, 72], [78, 102, 56]];
for (let k = 0; k < 74; k++) {
	const x = between(-0.24, 0.24), lean = x * between(0.5, 1.3) + between(-0.10, 0.10), tall = between(0.45, 0.96), c = reed[Math.floor(rnd() * 4)], l = mix(0.6, 1.12, k / 74), head = k > 50 && k % 4 === 0;
	let px = x, py = 0; for (let j = 1; j <= 14; j++) { const t = j / 14, qx = Math.max(Math.min(x + lean * t * t, 0.47), -0.47), qy = tall * (t - Math.abs(lean) * 0.35 * t * t), w = (head ? 0.0035 : 0.0085 * Math.sqrt(1 - t * 0.97)); line(px, py, qx, qy, w, w, shade(c, l * mix(0.55, 1.1, t)), shade(c, l * mix(0.6, 1.15, t)));
		if (head && j > 10 && j < 14) line(px, py, qx, qy, 0.012, 0.012, [86, 58, 36], [96, 66, 40]); px = qx; py = qy; }
}
// 5. a fern: a stem that bends, with leaflets that get shorter to the tip and are cut in smaller ones
ox = 2 * H; oy = 0;
const fern = [[80, 104, 46], [92, 114, 52], [70, 94, 44], [106, 118, 56]];
for (const light of [0.7, 1.05]) for (let k = 0; k < 34; k++) for (const s of [-1, 1]) {
	const t = 0.07 + 0.90 * k / 34, reach = 0.44 * Math.pow(1 - t, 0.72) * Math.min(1, 0.55 + t * 2.2) * between(0.88, 1.08) + 0.012, x = Math.sin(t * 2.4) * 0.025, y = t * 0.93, way = s * (1.38 - t * 0.55 + (light < 1 ? between(-0.16, 0.16) : 0)), c = fern[Math.floor(rnd() * 4)], l = light * between(0.86, 1.12), many = Math.max(Math.round(reach / 0.011), 3);
	line(x, y, x + Math.sin(way) * reach, y + Math.cos(way) * reach, 0.0022, 0.0010, shade([104, 96, 50], l), shade(c, l));
	for (let j = 1; j < many; j++) { const u = j / many, n = 0.024 * (1 - u * 0.8) * Math.min(1, reach / 0.16); for (const q of [-1, 1]) { const go = way + q * s * 1.15, px = x + Math.sin(way) * reach * u, py = y + Math.cos(way) * reach * u; line(px, py, px + Math.sin(go) * n, py + Math.cos(go) * n, 0.0050 * (1 - u * 0.5), 0.0016, shade(c, l * 0.85), shade(c, l * 1.12)); } }
}
for (let k = 0; k < 20; k++) line(Math.sin(k * 0.12) * 0.025, k * 0.0465, Math.sin((k + 1) * 0.12) * 0.025, (k + 1) * 0.0465, 0.0065 * (1 - k / 22), 0.0065 * (1 - (k + 1) / 22), [112, 92, 52], [112, 92, 52]);
// 6. a bush: thin stems with small leaves, a few of them already red
ox = 2 * H; oy = H;
const leafy = [[84, 98, 48], [98, 110, 54], [72, 88, 46], [112, 116, 58], [128, 84, 46]];
for (const light of [0.62, 0.85, 1.08]) for (let k = 0; k < 15; k++) {
	let a = between(-0.75, 0.75), x = a * 0.05, y = 0, long = between(0.55, 0.88) * (1 - Math.abs(a) * 0.25), steps = 24;
	for (let j = 0; j < steps; j++) { const t = j / steps, qx = x + Math.sin(a) * long / steps, qy = y + Math.cos(a) * long / steps; if (Math.abs(qx) > 0.44) break; line(x, y, qx, qy, 0.0055 * (1 - t * 0.7), 0.0055 * (1 - t * 0.7), shade([92, 70, 52], light), shade([92, 70, 52], light));
		if (t > 0.16) for (const s of [-1, 1]) { const go = a + s * between(0.5, 1.3), n = between(0.024, 0.044), c = leafy[Math.floor(Math.pow(rnd(), 1.35) * 5)], l = light * between(0.82, 1.16), mx = qx + Math.sin(go) * n * 0.55, my = qy + Math.cos(go) * n * 0.55; line(qx, qy, mx, my, 0.002, 0.0105, shade(c, l * 0.8), shade(c, l)); line(mx, my, qx + Math.sin(go) * n, qy + Math.cos(go) * n, 0.0105, 0.001, shade(c, l), shade(c, l * 1.12)); }
		x = qx; y = qy; a += between(-0.11, 0.11); }
}
// smaller, and the colour of the plants goes on under the holes, or the distance would draw dark edges
const a = Buffer.alloc(OUT * TALL * 4), big = new Float32Array(OUT * TALL * 4), P = TALL / 2;
for (let y = 0; y < TALL; y++) for (let x = 0; x < OUT; x++) { const o = (y * OUT + x) * 4; for (let j = 0; j < FINE; j++) for (let i = 0; i < FINE; i++) { const p = (y * FINE + j) * N + x * FINE + i; if (alpha[p]) { for (let c = 0; c < 3; c++) big[o + c] += col[p * 3 + c]; big[o + 3]++; } } if (big[o + 3]) for (let c = 0; c < 3; c++) big[o + c] /= big[o + 3]; }
const mean = [0, 1, 2, 3, 4, 5].map(q => { const s = [0, 0, 0, 0]; for (let y = 0; y < P; y++) for (let x = 0; x < P; x++) { const o = ((y + Math.floor(q / 3) * P) * OUT + x + (q % 3) * P) * 4; if (big[o + 3]) { for (let c = 0; c < 3; c++) s[c] += big[o + c]; s[3]++; } } console.log('covered', (s[3] / P / P).toFixed(2)); return s.map(v => v / s[3]); });
for (let y = 0; y < TALL; y++) for (let x = 0; x < OUT; x++) { const o = (y * OUT + x) * 4, m = mean[(y >= P ? 3 : 0) + Math.floor(x / P)]; for (let c = 0; c < 3; c++) a[o + c] = Math.min(big[o + 3] ? big[o + c] : m[c], 255); a[o + 3] = Math.round(big[o + 3] / FINE / FINE * 255); }
const table = Array.from({ length: 256 }, (_, n) => { for (let k = 0; k < 8; k++) n = n & 1 ? 0xedb88320 ^ (n >>> 1) : n >>> 1; return n >>> 0; });
const crc = d => { let c = 0xffffffff; for (const x of d) c = table[(c ^ x) & 255] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; };
const part = (name, data) => { const d = Buffer.concat([Buffer.from(name), data]), o = Buffer.alloc(d.length + 8); o.writeUInt32BE(data.length, 0); d.copy(o, 4); o.writeUInt32BE(crc(d), d.length + 4); return o; };
const rows = Buffer.alloc((OUT * 4 + 1) * TALL); for (let y = 0; y < TALL; y++) a.copy(rows, y * (OUT * 4 + 1) + 1, y * OUT * 4, (y + 1) * OUT * 4);
const head = Buffer.alloc(13); head.writeUInt32BE(OUT, 0); head.writeUInt32BE(TALL, 4); head[8] = 8; head[9] = 6;
fs.writeFileSync(path.join(__dirname, '../assets/textures/map/flora.png'), Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), part('IHDR', head), part('IDAT', zlib.deflateSync(rows, { level: 9 })), part('IEND', Buffer.alloc(0))]));
