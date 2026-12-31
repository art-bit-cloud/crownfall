// Draws the mask of the Fracture of the Crown: assets/map/fracture/fracture.png, a picture of the whole sky (360 x 90 degrees).
// The lines are drawn by hand below, as directions in the sky; the seed only breaks them. The same plan always gives the same picture.
// Red: how far the nearest crack is (square root, from 0.6 degrees inside to 5 outside). Green: when it opens, (stage - 1 + 0..1) / 7.
// Usage: node tools/bake_fracture.js
const fs = require("fs"), path = require("path"), zlib = require("zlib");

const SEED = 7;
const WIDE = 8192, HIGH = 2048, INSIDE = 0.6, OUTSIDE = 5.0, STAGES = 7, ROUND = 0.05;
// Where the first king broke the sky: over the south of the valley, in front of who arrives. [turn from the north, height], in degrees.
// The camera of the game sees no more than 15 to 21 degrees over the horizon, so the heart and most of the trunk are lower than that.
const HEART = [195, 11.6];
// Each crack: the stage it belongs to, half of its width in degrees, how each end closes, and its points. A third number in a point opens it there.
const CRACKS = [
	{ stage: 1, half: 0.022, ends: [1, 1], line: [[112, 26], [120, 22.0], [127, 22.4], [134, 19.2], [142, 18.9], [147.5, 16.6, 0.07], [153, 17.4], [158.5, 15.4]] },
	{ stage: 1, half: 0.028, ends: [1, 0], line: [[161.5, 16.6], [168.5, 16.1, 0.08], [173, 14.7], [177, 14.9, 0.11], [182.5, 13.2], [187, 12.9], [190.6, 12.0, 0.12], [...HEART, 0.40]] },
	{ stage: 1, half: 0.026, ends: [0, 1], line: [[...HEART, 0.40], [198.6, 12.7, 0.12], [203, 12.5], [206.5, 14.6, 0.10], [212, 13.9], [217, 15.6, 0.08], [222, 18.4], [229, 17.9], [237, 22.4]] },
	{ stage: 1, half: 0.026, ends: [1, 0], line: [[143.5, 22.6], [146.2, 19.6], [147.5, 16.6]] },
	{ stage: 1, half: 0.018, ends: [0, 1], line: [[168.5, 16.1, 0.07], [171.2, 18.4], [174, 18.9], [179.5, 21.6]] },
	{ stage: 1, half: 0.022, ends: [0, 1], line: [[177, 14.9], [178.4, 12.9], [177.6, 11.6]] },
	{ stage: 1, half: 0.024, ends: [1, 0], line: [[184.6, 15.6], [188.2, 14.0], [190.6, 12.0]] },
	{ stage: 1, half: 0.022, ends: [0, 1], line: [[...HEART, 0.24], [192.4, 9.7], [188.8, 8.9], [186.4, 7.3]] },
	{ stage: 1, half: 0.020, ends: [0, 1], line: [[192.4, 9.7], [193.4, 8.2], [192.6, 7.0]] },
	{ stage: 1, half: 0.026, ends: [0, 1], line: [[206.5, 14.6], [205.4, 17.0], [207.4, 19.4]] },
	{ stage: 1, half: 0.024, ends: [0, 1], line: [[217, 15.6], [220.6, 14.4], [222.2, 12.4]] },
	// a splinter of the sky, closed on both sides
	{ stage: 1, half: 0.022, ends: [0, 0], line: [[187, 12.9], [189.0, 11.3], [192.4, 10.9], [...HEART]] },
	// far from the others
	{ stage: 1, half: 0.026, ends: [1, 1], line: [[163.0, 11.6], [166.6, 11.3], [169.0, 9.0]] },
	{ stage: 1, half: 0.020, ends: [0, 1], line: [[166.6, 11.3], [167.4, 13.0]] },
	{ stage: 1, half: 0.024, ends: [1, 1], line: [[176.6, 8.6], [179.4, 8.9], [182.6, 10.0]] },
];

// Straight splinters, as in glass: from where, to which side (degrees from the right, up) and how long. This, and not the bends, says that something hard broke.
const SPLINTERS = [
	[HEART, 138, 5.0], [[177, 14.9], 66, 2.8], [[168.5, 16.1], -70, 3.0], [[198.6, 12.7], -58, 2.6],
	[[206.5, 14.6], 24, 3.4], [[212, 13.9], -50, 2.4], [[147.5, 16.6], -112, 3.2], [[153, 17.4], 78, 2.4], [[222, 18.4], 122, 3.2],
];
for (const [from, way, long] of SPLINTERS) CRACKS.push({ stage: 1, half: -0.030, ends: [0, 1], straight: true, line: [[from[0], from[1]], [from[0] + Math.cos(way * Math.PI / 180) * long, from[1] + Math.sin(way * Math.PI / 180) * long]] });

let state = SEED;
const chance = () => { state = (state + 0x6D2B79F5) | 0; let t = Math.imul(state ^ (state >>> 15), 1 | state); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
const RAD = Math.PI / 180;
const direction = ([turn, up]) => [Math.sin(turn * RAD) * Math.cos(up * RAD), Math.sin(up * RAD), -Math.cos(turn * RAD) * Math.cos(up * RAD)];

// Glass breaks in straight pieces with hard corners: few bends, and the small ones much smaller than the big ones.
function broken(a, b, depth) {
	const flat = Math.cos((a[1] + b[1]) / 2 * RAD), dx = (b[0] - a[0]) * flat, dy = b[1] - a[1], long = Math.hypot(dx, dy);
	if (long < 0.7 || depth > 3) return [a];
	const at = 0.3 + chance() * 0.4, off = (chance() - 0.5) * long * (depth === 0 ? 0.16 : 0.22);
	const middle = [a[0] + (dx * at - dy / long * off) / flat, a[1] + dy * at + dx / long * off, a[2] + (b[2] - a[2]) * at];
	return [...broken(a, middle, depth + 1), ...broken(middle, b, depth + 1)];
}

const heart = direction(HEART);
const red = Buffer.alloc(WIDE * HIGH, 255), green = Buffer.alloc(WIDE * HIGH, 255);
const near = new Float32Array(WIDE * HIGH).fill(OUTSIDE);
for (const crack of CRACKS) {
	// a corner that opens closes again a short way from it, and does not make the whole piece fat
	const points = [];
	crack.line.forEach((p, i) => {
		const next = crack.line[i + 1], big = p[2] || crack.half;
		points.push([p[0], p[1], big]);
		if (!next) return;
		const long = Math.hypot((next[0] - p[0]) * Math.cos(p[1] * RAD), next[1] - p[1]);
		const mark = (deg, half) => { const t = deg / long; points.push([p[0] + (next[0] - p[0]) * t, p[1] + (next[1] - p[1]) * t, half]); };
		const reach = Math.min(long * 0.45, 2.4);
		if (p[2]) { mark(reach * 0.35, crack.half + (big - crack.half) * 0.42); mark(reach, crack.half); }
		if (next[2]) { mark(long - reach, crack.half); mark(long - reach * 0.35, crack.half + (next[2] - crack.half) * 0.42); }
	});
	const line = [];
	for (let i = 0; i + 1 < points.length; i++) line.push(...(crack.straight ? [0, 0.25, 0.5, 0.75].map(t => points[i].map((v, c) => v + (points[i + 1][c] - v) * t)) : broken(points[i], points[i + 1], 0)));
	line.push(points[points.length - 1]);
	let whole = 0;
	const gone = line.map((p, i) => (i ? whole += Math.hypot((p[0] - line[i - 1][0]) * Math.cos(p[1] * RAD), p[1] - line[i - 1][1]) : 0));
	const halves = line.map((p, i) => {
		const tip = Math.min(crack.ends[0] ? gone[i] / Math.min(5, whole * 0.6) : 1, crack.ends[1] ? (whole - gone[i]) / Math.min(5, whole * 0.6) : 1, 1);
		const uneven = 0.25 + chance() * 1.5;
		return ((p[2] > 0 ? p[2] * uneven : p[2]) + 0.035) * Math.pow(tip, 0.7) - 0.035 - 0.6 * Math.max(1 - tip * 3.5, 0) ** 2;
	});
	for (let i = 0; i + 1 < line.length; i++) {
		const a = direction(line[i]), b = direction(line[i + 1]), ab = [b[0] - a[0], b[1] - a[1], b[2] - a[2]], long2 = ab[0] ** 2 + ab[1] ** 2 + ab[2] ** 2;
		const reach = OUTSIDE + 0.6, low = Math.max(Math.min(line[i][1], line[i + 1][1]) - reach, 0), high = Math.min(Math.max(line[i][1], line[i + 1][1]) + reach, 90);
		const side = high > 84 ? 180 : reach / Math.cos(high * RAD);
		const left = Math.floor((Math.min(line[i][0], line[i + 1][0]) - side) / 360 * WIDE), right = Math.ceil((Math.max(line[i][0], line[i + 1][0]) + side) / 360 * WIDE);
		for (let y = Math.max(Math.floor((1 - high / 90) * HIGH), 0); y < Math.min(Math.ceil((1 - low / 90) * HIGH), HIGH); y++) {
			const up = (1 - (y + 0.5) / HIGH) * 90 * RAD, cos = Math.cos(up), sin = Math.sin(up);
			for (let x = left; x < right; x++) {
				const turn = (x + 0.5) / WIDE * 2 * Math.PI, px = Math.sin(turn) * cos, pz = -Math.cos(turn) * cos;
				let t = ((px - a[0]) * ab[0] + (sin - a[1]) * ab[1] + (pz - a[2]) * ab[2]) / long2;
				t = t < 0 ? 0 : t > 1 ? 1 : t;
				// with a round bottom: a sharp one falls between two pixels, and a thin line comes out dotted
				const away = Math.hypot(Math.hypot(px - a[0] - ab[0] * t, sin - a[1] - ab[1] * t, pz - a[2] - ab[2] * t) / RAD, ROUND) - ROUND - halves[i] - (halves[i + 1] - halves[i]) * t;
				const at = y * WIDE + ((x % WIDE) + WIDE) % WIDE;
				if (away < near[at]) {
					near[at] = away;
					red[at] = Math.round(255 * Math.sqrt(Math.max(away + INSIDE, 0) / (OUTSIDE + INSIDE)));
					const from = Math.acos(Math.min(px * heart[0] + sin * heart[1] + pz * heart[2], 1)) / RAD;
					green[at] = Math.round(255 * (crack.stage - 1 + Math.min(from / 90, 0.98)) / STAGES);
				}
			}
		}
	}
}

function png(file, wide, high, pixel) {
	const rows = Buffer.alloc(high * (wide * 3 + 1));
	for (let y = 0; y < high; y++) {
		rows[y * (wide * 3 + 1)] = 1;
		let last = [0, 0, 0];
		for (let x = 0; x < wide; x++) {
			const now = pixel(x, y), at = y * (wide * 3 + 1) + 1 + x * 3;
			for (let c = 0; c < 3; c++) rows[at + c] = (now[c] - last[c]) & 255;
			last = now;
		}
	}
	const chunk = (name, data) => { const body = Buffer.concat([Buffer.from(name), data]), out = Buffer.alloc(body.length + 8); out.writeUInt32BE(data.length); body.copy(out, 4); out.writeUInt32BE(zlib.crc32(body), body.length + 4); return out; };
	const head = Buffer.alloc(13); head.writeUInt32BE(wide); head.writeUInt32BE(high, 4); head[8] = 8; head[9] = 2;
	fs.mkdirSync(path.dirname(file), { recursive: true });
	fs.writeFileSync(file, Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk("IHDR", head), chunk("IDAT", zlib.deflateSync(rows, { level: 6 })), chunk("IEND", Buffer.alloc(0))]));
	console.log(file, fs.statSync(file).size);
}
const root = path.join(__dirname, "..");
png(path.join(root, "assets/map/fracture/fracture.png"), WIDE, HIGH, (x, y) => [red[y * WIDE + x], green[y * WIDE + x], 0]);
// only to look at: the part with cracks
if (process.argv[2] === "look") png(path.join(root, "build/captures/fracture_mask.png"), 1700, 520, (x, y) => { const s = near[(960 + y * 2 | 0) * WIDE + 2450 + Math.floor(x * 1.9)], v = s < 0 ? 255 : Math.round(120 * Math.exp(-s / 0.5)); return [v, v, v]; });
