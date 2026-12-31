// Draws the masks of the Fracture of the Crown: assets/map/fracture/fracture_0.png to fracture_7.png, one for each stage, each a picture of the
// whole sky (360 x 90 degrees). A stage keeps every line of the ones before it. The lines are drawn by hand below, as directions in the sky; the
// seed only breaks them and adds the small twigs. The same plan always gives the same pictures.
// Red: how far the nearest crack is (square root, from 0.6 degrees inside to 5 outside).
// Green: outside, the plate of the sky that the cracks close on all sides (0: none, the sky in its place). Inside a wide hole, how deep (4 degrees at most).
// Usage: node tools/bake_fracture.js [stage ...] [look]     look: small pictures in build/captures, only to see the lines
const fs = require("fs"), path = require("path"), zlib = require("zlib");

const SEED = 7;
const WIDE = 8192, HIGH = 2048, INSIDE = 0.6, OUTSIDE = 5.0, STAGES = 7, ROUND = 0.05, DEEP = 4.0;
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
	// what was there before any king fell
	{ stage: 0, half: 0.024, ends: [1, 1], line: [[176.6, 8.6], [179.4, 8.9], [182.6, 10.0]] },
];

// Straight splinters, as in glass: from where, to which side (degrees from the right, up) and how long. This, and not the bends, says that something hard broke.
const SPLINTERS = [
	[HEART, 138, 5.0], [[177, 14.9], 66, 2.8], [[168.5, 16.1], -70, 3.0], [[198.6, 12.7], -58, 2.6],
	[[206.5, 14.6], 24, 3.4], [[212, 13.9], -50, 2.4], [[147.5, 16.6], -112, 3.2], [[153, 17.4], 78, 2.4], [[222, 18.4], 122, 3.2],
];
for (const [from, way, long] of SPLINTERS) CRACKS.push({ stage: 1, half: -0.030, ends: [0, 1], straight: true, line: [[from[0], from[1]], [from[0] + Math.cos(way * Math.PI / 180) * long, from[1] + Math.sin(way * Math.PI / 180) * long]] });

// What each king adds. The points where a new crack leaves an old one are wide: there the light gathers.
CRACKS.push(
	// 2, the spreading: new branches around the first crack
	{ stage: 2, half: 0.026, ends: [0, 1], line: [[147.5, 16.6, 0.15], [150.2, 13.8], [154.6, 12.7], [157.0, 9.6]] },
	{ stage: 2, half: 0.024, ends: [0, 1], line: [[177, 14.9, 0.22], [175.8, 18.0], [178.6, 20.6], [176.6, 25.0]] },
	{ stage: 2, half: 0.026, ends: [0, 1], line: [[206.5, 14.6, 0.22], [209.6, 11.8], [208.4, 9.4], [212.8, 7.2]] },
	{ stage: 2, half: 0.026, ends: [0, 1], line: [[222, 18.4, 0.17], [226.5, 15.6], [231, 15.2, 0.08], [235.5, 11.9], [243, 11.2]] },
	{ stage: 2, half: 0.024, ends: [0, 1], line: [[127, 22.4, 0.15], [124.6, 18.4], [127.8, 15.0], [125.0, 11.0]] },
	{ stage: 2, half: 0.024, ends: [0, 1], line: [[229, 17.9, 0.12], [232.6, 21.8], [230.8, 26.2], [236, 30.5]] },
	{ stage: 2, half: 0.026, ends: [0, 0], line: [[117, 23.6], [106, 24.6], [98, 21.4, 0.10], [90, 22.8]] },
	{ stage: 2, half: 0.026, ends: [0, 0], line: [[235, 21.3], [243, 22.2], [251, 19.6, 0.10], [259, 21.4]] },
	{ stage: 2, half: 0.026, ends: [0, 1], line: [[...HEART, 0.34], [199.4, 9.5], [203.6, 9.8], [206.4, 7.4]] },
	{ stage: 2, half: 0.020, ends: [0, 1], line: [[182.5, 13.2, 0.13], [181.4, 16.6], [184.4, 19.4], [183.0, 23.0]] },
	// 3, the waking: other sides of the sky, and the first splinters that let go
	{ stage: 3, half: 0.030, ends: [0, 0], line: [[98, 21.4], [86, 17.2, 0.12], [74, 19.5], [63, 14.8, 0.12], [52, 16.9], [42, 12.5]] },
	{ stage: 3, half: 0.030, ends: [0, 0], line: [[251, 19.6], [258, 14.8, 0.12], [268, 16.4], [277, 11.8], [288, 14.4, 0.12], [299, 10.6]] },
	{ stage: 3, half: 0.028, ends: [0, 0], line: [[178.6, 20.6, 0.12], [183.5, 27], [178, 33.5], [186, 41], [180, 50]] },
	{ stage: 3, half: 0.030, ends: [1, 0], line: [[338, 22], [347, 17.5], [356, 18.6, 0.16], [364, 14.2], [373, 15.5], [384, 11]] },
	{ stage: 3, half: 0.024, ends: [0, 0], line: [[356, 18.6], [353, 24], [359, 29]] },
	{ stage: 3, half: 0.022, ends: [0, 1], line: [[63, 14.8], [66.5, 10.5], [61, 6.8]] },
	{ stage: 3, half: 0.034, ends: [0, 0], line: [[198.6, 12.7, 0.10], [201.4, 16.6], [206.5, 14.6]] },
	{ stage: 3, half: 0.034, ends: [0, 0], line: [[168.5, 16.1, 0.12], [167.2, 19.4], [171.2, 18.4]] },
	{ stage: 3, half: 0.034, ends: [0, 0], line: [[158.5, 15.4], [161.5, 16.6]] },
	{ stage: 3, half: 0.032, ends: [0, 0], line: [[188.8, 8.9], [190.2, 7.4], [193.4, 8.2]] },
	{ stage: 3, half: 0.032, ends: [0, 0], line: [[217, 15.6], [219.4, 19.4], [222, 18.4]] },
	{ stage: 3, half: 0.034, ends: [0, 0], line: [[231, 15.2, 0.10], [234.4, 18.2], [229, 17.9]] },
	// 4, the breaking: whole pieces of the sky are closed by cracks and stand apart. Two points of the crown rise
	{ stage: 4, half: 0.038, ends: [0, 0], line: [[177, 14.9, 0.16], [178.9, 21.0], [181.0, 27.6, 0.10], [184.0, 20.0], [187, 12.9, 0.16]] },
	{ stage: 4, half: 0.038, ends: [0, 0], line: [[203, 12.5, 0.16], [206.6, 19.8], [209.8, 26.6, 0.10], [210.6, 20.4], [212, 13.9, 0.14]] },
	{ stage: 4, half: 0.034, ends: [0, 0], line: [[153, 17.4, 0.12], [156, 22.4], [162.6, 24.0], [167.2, 19.4]] },
	{ stage: 4, half: 0.034, ends: [0, 0], line: [[86, 17.2], [88.4, 12.0], [96.5, 10.0], [104, 13.4], [106, 24.6]] },
	{ stage: 4, half: 0.034, ends: [0, 0], line: [[384, 11, 0.10], [393, 14.6], [402, 12.5]] },
	{ stage: 4, half: 0.034, ends: [0, 0], line: [[258, 14.8], [262, 23.4], [272, 24.6], [277, 11.8]] },
	{ stage: 4, half: 0.034, ends: [0, 0], line: [[208.4, 9.4], [203.6, 9.8]] },
	{ stage: 4, half: 0.030, ends: [0, 0], line: [[154.6, 12.7], [159.4, 11.6], [163.0, 13.4], [161.5, 16.6]] },
	{ stage: 4, half: 0.030, ends: [0, 0], line: [[222.2, 12.6], [226.5, 15.6]] },
	{ stage: 4, half: 0.030, ends: [0, 0], line: [[347, 17.5], [343, 10.6], [352, 9.4], [364, 14.2]] },
	// 5, the collapse: the cracks meet all around, and two more points of the crown
	{ stage: 5, half: 0.040, ends: [0, 0], line: [[168.5, 16.1, 0.14], [166.0, 21.4], [164.4, 26.2, 0.10], [170.4, 21.6], [177, 14.9]] },
	{ stage: 5, half: 0.040, ends: [0, 0], line: [[212, 13.9], [218.6, 19.6], [225.6, 24.8, 0.10], [224.0, 20.6], [222, 18.4]] },
	{ stage: 5, half: 0.036, ends: [0, 0], line: [[299, 10.6, 0.14], [310, 14.8], [322, 12.2, 0.12], [331, 18.0], [340, 20.8]] },
	{ stage: 5, half: 0.034, ends: [0, 0], line: [[186, 41, 0.12], [205, 37.6], [226, 43], [250, 36.6], [268, 41]] },
	{ stage: 5, half: 0.034, ends: [0, 0], line: [[90, 22.8, 0.12], [95, 33], [110, 38, 0.10], [130, 34.6], [152, 40], [178, 33.5]] },
	{ stage: 5, half: 0.032, ends: [0, 0], line: [[234.6, 28.8], [231, 36], [226, 43]] },
	{ stage: 5, half: 0.032, ends: [0, 0], line: [[162.6, 24.0], [157, 31], [152, 40]] },
	{ stage: 5, half: 0.032, ends: [0, 0], line: [[72, 19.2], [69, 27.4], [79, 31], [95, 33]] },
	{ stage: 5, half: 0.030, ends: [0, 0], line: [[127.8, 15.0], [135.0, 12.6], [142, 18.9]] },
	{ stage: 5, half: 0.030, ends: [0, 0], line: [[235.5, 11.9], [244, 14.6], [251, 19.6]] },
	// 6, the dusk: a great part of the sky is in pieces. The highest point of the crown begins
	{ stage: 6, half: 0.044, ends: [0, 0], line: [[187, 12.9], [190.6, 21.6], [194.4, 31.4, 0.10]] },
	{ stage: 6, half: 0.036, ends: [0, 0], line: [[268, 41], [290, 35, 0.12], [312, 41], [335, 35.4], [359, 29]] },
	{ stage: 6, half: 0.036, ends: [0, 0], line: [[359, 29, 0.12], [380, 36], [405, 31, 0.10], [423, 38], [455, 33]] },
	{ stage: 6, half: 0.034, ends: [0, 0], line: [[180, 50], [169, 59], [200, 66], [240, 63], [226, 43]] },
	{ stage: 6, half: 0.034, ends: [0, 0], line: [[288, 14.4], [284, 24.6], [290, 35]] },
	{ stage: 6, half: 0.034, ends: [0, 0], line: [[322, 12.2], [317.6, 26], [312, 41]] },
	{ stage: 6, half: 0.034, ends: [0, 0], line: [[402, 12.5], [398, 21.6], [405, 31]] },
	{ stage: 6, half: 0.034, ends: [0, 0], line: [[130, 34.6], [131.6, 28.0], [127, 22.4]] },
	{ stage: 6, half: 0.034, ends: [0, 0], line: [[272, 24.6], [284, 24.6]] },
	{ stage: 6, half: 0.032, ends: [0, 0], line: [[110, 38], [116, 53], [140, 60], [169, 59]] },
	// 7, the fall: over the head too, and the last point of the crown, that does not reach the other one
	{ stage: 7, half: 0.046, ends: [1, 0], line: [[197.8, 29.4], [199.8, 21.2], [203, 12.5]] },
	{ stage: 7, half: 0.038, ends: [0, 0], line: [[405, 31], [412, 50], [388, 63], [440, 64], [476, 53]] },
	{ stage: 7, half: 0.038, ends: [0, 0], line: [[268, 41], [262, 55], [240, 63], [290, 66], [320, 56], [312, 41]] },
	{ stage: 7, half: 0.036, ends: [0, 0], line: [[290, 66], [330, 72], [388, 63]] },
	{ stage: 7, half: 0.036, ends: [0, 0], line: [[200, 66], [190, 74], [120, 74], [80, 64]] },
	{ stage: 7, half: 0.034, ends: [0, 0], line: [[335, 35.4], [338, 22]] },
	{ stage: 7, half: 0.034, ends: [0, 0], line: [[61.0, 7.0], [50, 6.2], [42, 12.5]] },
);
// How much each king widens the first crack, and the later ones, in degrees.
const GROWS = [0, 0, 0.004, 0.014, 0.022, 0.030, 0.040, 0.050], LATER = 0.007;
// Twigs of each stage for every 10 degrees of its cracks.
const TWIGS = [0, 0, 0.9, 0.8, 0.7, 0.7, 0.6, 0.6];

// Where the sky is not there any more. [turn, height] around the heart. A long wound with narrow points; the crown is told by the cracks that rise from it, and not by the hole.
const HOLES = {
	4: [[191.6, 12.1], [193.6, 12.5], [195.4, 12.6], [197.6, 12.6], [196.6, 11.7], [195.2, 11.0], [193.4, 11.2]],
	5: [[188.6, 12.7], [191.5, 12.7], [193.4, 13.6], [194.6, 12.6], [197.5, 13.0], [201.0, 12.7], [198.0, 12.0], [195.8, 10.8], [194.6, 11.3], [191.8, 11.9]],
	6: [[185.4, 13.4], [188.4, 13.8], [190.0, 13.1], [191.2, 14.6], [192.2, 13.3], [195.0, 13.2], [196.6, 15.4], [197.6, 13.3], [201.2, 13.8], [208.0, 14.2], [203.4, 12.4], [199.6, 12.3], [198.4, 10.2], [196.6, 11.0], [195.2, 9.4], [193.6, 10.9], [189.6, 11.9]],
	7: [[170.6, 15.6], [174.4, 15.3], [177.2, 15.9], [179.8, 14.9], [181.2, 20.4], [182.8, 15.2], [186.2, 14.4], [189.6, 15.6], [192.2, 15.0], [193.9, 24.6], [195.6, 16.2], [199.2, 14.6], [202.8, 15.2], [206.0, 14.6], [208.0, 20.2], [209.0, 15.2], [213.4, 15.0], [219.4, 16.9], [214.6, 14.0], [210.0, 12.3], [206.6, 12.6], [203.4, 10.8], [199.6, 10.4], [197.2, 8.0], [195.4, 9.0], [191.6, 7.6], [189.2, 9.9], [185.0, 11.0], [181.6, 11.3], [178.4, 13.2], [174.6, 14.0]],
};
// Pieces of the sky that still hang in the hole.
const ISLANDS = {
	6: [[[196.4, 12.7], [198.8, 12.7], [197.6, 12.0]]],
	7: [[[184.6, 13.6], [188.4, 13.9], [187.4, 11.7]], [[192.3, 13.6], [193.6, 17.0], [194.1, 12.7]], [[199.0, 13.5], [203.6, 14.1], [204.8, 12.9], [200.6, 11.6]], [[206.8, 14.0], [208.4, 13.6], [207.0, 13.2]], [[196.0, 9.7], [197.2, 10.4], [197.0, 9.0]], [[190.6, 10.0], [191.6, 10.7], [191.8, 9.3]]],
};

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

// every line is broken once, so that it is the same in each stage
function trace(crack) {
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
	// the later ones also swell and thin along their way, or they would be wires
	crack.uneven = line.map((p, i) => (0.25 + chance() * 1.5) * (crack.stage > 1 ? 0.35 + 1.25 * Math.sin(i * 0.31 + line[0][0]) ** 2 : 1));
	crack.path = line;
}
CRACKS.forEach(trace);
for (const crack of CRACKS.filter(one => one.stage > 1)) {
	const path = crack.path;
	let left = chance() * 8;
	for (let i = 1; i + 1 < path.length; i++) {
		left -= Math.hypot((path[i][0] - path[i - 1][0]) * Math.cos(path[i][1] * RAD), path[i][1] - path[i - 1][1]) * TWIGS[crack.stage] * (0.6 + chance() * 0.8);
		if (left > 0) continue;
		left += 10;
		const flat = Math.cos(path[i][1] * RAD), along = Math.atan2(path[i + 1][1] - path[i][1], (path[i + 1][0] - path[i][0]) * flat);
		const way = along + (chance() < 0.5 ? -1 : 1) * (0.6 + chance() * 0.7), long = 1.4 + chance() * 2.8;
		if (path[i][1] + Math.sin(way) * long < 5) continue;
		const twig = { stage: crack.stage, half: chance() < 0.4 ? 0.016 : -0.026, ends: [0, 1], straight: true, line: [[path[i][0], path[i][1]], [path[i][0] + Math.cos(way) * long / flat, path[i][1] + Math.sin(way) * long]] };
		trace(twig);
		CRACKS.push(twig);
	}
}

const red = Buffer.alloc(WIDE * HIGH), green = Buffer.alloc(WIDE * HIGH), near = new Float32Array(WIDE * HIGH), depth = new Float32Array(WIDE * HIGH);

function halves_of(crack, stage) {
	const line = crack.path;
	let whole = 0;
	const gone = line.map((p, i) => (i ? whole += Math.hypot((p[0] - line[i - 1][0]) * Math.cos(p[1] * RAD), p[1] - line[i - 1][1]) : 0));
	const grown = crack.half < 0 ? 0 : crack.stage < 2 ? GROWS[stage] : LATER * (stage - crack.stage);
	return line.map((p, i) => {
		const tip = Math.min(crack.ends[0] ? gone[i] / Math.min(5, whole * 0.6) : 1, crack.ends[1] ? (whole - gone[i]) / Math.min(5, whole * 0.6) : 1, 1);
		return ((p[2] > 0 ? (p[2] + grown) * crack.uneven[i] : p[2]) + 0.035) * Math.pow(tip, 0.7) - 0.035 - 0.6 * Math.max(1 - tip * 3.5, 0) ** 2;
	});
}

function draw(stage) {
	near.fill(OUTSIDE);
	depth.fill(0);
	for (const crack of CRACKS.filter(one => one.stage <= stage)) {
		const line = crack.path, halves = halves_of(crack, stage);
		for (let i = 0; i + 1 < line.length; i++) {
			const a = direction(line[i]), b = direction(line[i + 1]), ab = [b[0] - a[0], b[1] - a[1], b[2] - a[2]], long2 = ab[0] ** 2 + ab[1] ** 2 + ab[2] ** 2;
			const reach = OUTSIDE + 0.6, low = Math.max(Math.min(line[i][1], line[i + 1][1]) - reach, 0), high = Math.min(Math.max(line[i][1], line[i + 1][1]) + reach, 90);
			const side = high > 84 ? 180 : reach / Math.cos(high * RAD);
			const left = Math.floor((Math.min(line[i][0], line[i + 1][0]) - side) / 360 * WIDE), right = Math.min(Math.ceil((Math.max(line[i][0], line[i + 1][0]) + side) / 360 * WIDE), left + WIDE);
			for (let y = Math.max(Math.floor((1 - high / 90) * HIGH), 0); y < Math.min(Math.ceil((1 - low / 90) * HIGH), HIGH); y++) {
				const up = (1 - (y + 0.5) / HIGH) * 90 * RAD, cos = Math.cos(up), sin = Math.sin(up);
				for (let x = left; x < right; x++) {
					const turn = (x + 0.5) / WIDE * 2 * Math.PI, px = Math.sin(turn) * cos, pz = -Math.cos(turn) * cos;
					let t = ((px - a[0]) * ab[0] + (sin - a[1]) * ab[1] + (pz - a[2]) * ab[2]) / long2;
					t = t < 0 ? 0 : t > 1 ? 1 : t;
					// with a round bottom: a sharp one falls between two pixels, and a thin line comes out dotted
					const dx = px - a[0] - ab[0] * t, dy = sin - a[1] - ab[1] * t, dz = pz - a[2] - ab[2] * t, far = Math.sqrt(dx * dx + dy * dy + dz * dz) / RAD;
					const away = Math.sqrt(far * far + ROUND * ROUND) - ROUND - halves[i] - (halves[i + 1] - halves[i]) * t;
					const at = y * WIDE + ((x % WIDE) + WIDE) % WIDE;
					if (away < near[at]) near[at] = away;
				}
			}
		}
	}
	if (HOLES[stage]) dig(jagged(HOLES[stage]), (ISLANDS[stage] || []).map(jagged));
	const plates = part();
	for (let at = 0; at < WIDE * HIGH; at++) {
		red[at] = Math.round(255 * Math.sqrt(Math.max(near[at] + INSIDE, 0) / (OUTSIDE + INSIDE)));
		green[at] = near[at] < -0.1 ? Math.round(255 * Math.min(depth[at] / DEEP, 1)) : plates[at];
	}
	return plates.count;
}

function jagged(corners) {
	const kept = state;
	state = SEED + Math.round(corners[0][0] * 10);
	const line = corners.flatMap((p, i) => broken([...p, 0], [...corners[(i + 1) % corners.length], 0], 1));
	state = kept;
	return line;
}

// Below 0 inside.
function edge(shape, turn, up) {
	let best = 1e9, inside = false;
	const flat = Math.cos(up * RAD);
	for (let i = 0; i < shape.length; i++) {
		const a = shape[i], b = shape[(i + 1) % shape.length];
		if ((a[1] > up) !== (b[1] > up) && turn < (b[0] - a[0]) * (up - a[1]) / (b[1] - a[1]) + a[0]) inside = !inside;
		const bx = (b[0] - a[0]) * flat, by = b[1] - a[1], px = (turn - a[0]) * flat, py = up - a[1];
		let t = (px * bx + py * by) / (bx * bx + by * by);
		t = t < 0 ? 0 : t > 1 ? 1 : t;
		best = Math.min(best, (px - bx * t) ** 2 + (py - by * t) ** 2);
	}
	return Math.sqrt(best) * (inside ? -1 : 1);
}

function dig(hole, islands) {
	const turns = hole.map(p => p[0]), ups = hole.map(p => p[1]);
	const left = Math.floor((Math.min(...turns) - 6) / 360 * WIDE), right = Math.ceil((Math.max(...turns) + 6) / 360 * WIDE);
	const top = Math.floor((1 - (Math.max(...ups) + 5.5) / 90) * HIGH), foot = Math.ceil((1 - Math.max(Math.min(...ups) - 5.5, 0) / 90) * HIGH);
	for (let y = top; y < foot; y++) for (let x = left; x < right; x++) {
		const turn = (x + 0.5) / WIDE * 360, up = (1 - (y + 0.5) / HIGH) * 90, at = y * WIDE + x;
		let away = edge(hole, turn, up);
		if (away < 0) {
			// the cracks end where the hole begins, and only the pieces that hang in it are sky
			for (const one of islands) away = Math.max(away, -edge(one, turn, up));
			near[at] = away;
			depth[at] = Math.max(-away, 0);
		} else near[at] = Math.min(near[at], away);
	}
}

// The pieces that cracks close on all sides. Each one takes a number of its own; the great open sky has 0.
function part() {
	const OPEN = 0.045, SMALL = 0.12, GREAT = 900, mine = new Int32Array(WIDE * HIGH).fill(-1), out = Buffer.alloc(WIDE * HIGH), queue = new Int32Array(WIDE * HIGH);
	out.count = 0;
	for (let from = 0; from < WIDE * HIGH; from++) {
		if (mine[from] !== -1 || near[from] < OPEN) continue;
		let head = 0, tail = 0, area = 0;
		queue[tail++] = from; mine[from] = from;
		while (head < tail) {
			const at = queue[head++], x = at % WIDE, y = (at - x) / WIDE;
			area += Math.cos((1 - (y + 0.5) / HIGH) * Math.PI / 2) * (360 / WIDE) * (90 / HIGH);
			for (const to of [y * WIDE + (x + 1) % WIDE, y * WIDE + (x + WIDE - 1) % WIDE, y > 0 ? at - WIDE : -1, y + 1 < HIGH ? at + WIDE : -1])
				if (to >= 0 && mine[to] === -1 && near[to] >= OPEN) { mine[to] = from; queue[tail++] = to; }
		}
		if (area < SMALL || area > GREAT) continue;
		out.count++;
		const hash = Math.sin(from * 12.9898) * 43758.5453, tone = 60 + Math.round((hash - Math.floor(hash)) * 195);
		for (let i = 0; i < tail; i++) out[queue[i]] = tone;
	}
	// under the cracks each plate goes on to the middle of the line
	for (let turn = 0; turn < 14; turn++) {
		const before = Buffer.from(out);
		for (let at = WIDE; at < WIDE * (HIGH - 1); at++) if (!before[at] && near[at] < OPEN) out[at] = Math.max(before[at - 1], before[at + 1], before[at - WIDE], before[at + WIDE]);
	}
	return out;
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
const root = path.join(__dirname, ".."), asked = process.argv.slice(2).filter(word => /^[0-7]$/.test(word)).map(Number);
for (const stage of asked.length ? asked : [0, 1, 2, 3, 4, 5, 6, 7]) {
	console.log("stage", stage, "plates", draw(stage));
	png(path.join(root, `assets/map/fracture/fracture_${stage}.png`), WIDE, HIGH, (x, y) => [red[y * WIDE + x], green[y * WIDE + x], 0]);
	if (process.argv.includes("look")) png(path.join(root, `build/captures/fracture_mask_${stage}.png`), 2048, 512, (x, y) => {
		const at = y * 4 * WIDE + x * 4;
		let s = 9;
		for (let i = 0; i < 4; i++) for (let j = 0; j < 4; j++) s = Math.min(s, near[at + i * WIDE + j]);
		const line = s < 0 ? 255 : Math.round(110 * Math.exp(-s / 0.5)), hole = depth[at] > 0.3;
		return hole ? [160, 90, 20] : [line, line, Math.max(line, green[at] >> 1)];
	});
}
