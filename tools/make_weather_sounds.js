// The sounds of the weather, made from noise: no recording of anybody. Usage: node tools/make_weather_sounds.js
const fs = require('fs'), RATE = 32000, OUT = __dirname + '/../assets/audio/weather/';
let seed = 7;
const rnd = () => (seed = (seed * 48271) % 2147483647) / 2147483647, noise = () => rnd() * 2 - 1;
function save(name, sides, peak) {
	let top = 0;
	for (const s of sides) for (const v of s) top = Math.max(top, Math.abs(v));
	const n = sides[0].length, c = sides.length, b = Buffer.alloc(44 + n * c * 2);
	b.write('RIFF', 0); b.writeUInt32LE(36 + n * c * 2, 4); b.write('WAVEfmt ', 8); b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(c, 22);
	b.writeUInt32LE(RATE, 24); b.writeUInt32LE(RATE * c * 2, 28); b.writeUInt16LE(c * 2, 32); b.writeUInt16LE(16, 34); b.write('data', 36); b.writeUInt32LE(n * c * 2, 40);
	for (let i = 0; i < n; i++) for (let k = 0; k < c; k++) b.writeInt16LE(Math.round(sides[k][i] / top * peak * 32767), 44 + (i * c + k) * 2);
	fs.writeFileSync(OUT + name + '.wav', b);
}
// The end is laid over the beginning, so that the loop has no seam.
function loop(s, seconds) {
	const n = seconds * RATE, more = s.length - n;
	for (let i = 0; i < more; i++) { const t = i / more; s[i] = s[i] * Math.sin(t * Math.PI / 2) + s[n + i] * Math.cos(t * Math.PI / 2); }
	return s.subarray(0, n);
}
const low = hz => { const a = 1 - Math.exp(-2 * Math.PI * hz / RATE); let y = 0; return x => y += a * (x - y); };
function band(q) { let l = 0, b = 0; return (x, hz) => { const f = 2 * Math.sin(Math.PI * hz / RATE); l += f * b; const h = x - l - q * b; b += f * h; return b; }; }

function rain(seconds) {
	const n = (seconds + 1.5) * RATE, s = new Float32Array(n), hiss = low(5200), cut = low(500), deep = low(260);
	for (let i = 0; i < n; i++) { const w = hiss(noise()); s[i] = (w - cut(w)) * 0.55 + deep(noise()) * 0.55; }
	for (let k = 0; k < seconds * 420; k++) {
		const at = Math.floor(rnd() * (n - 1500)), hz = 900 + rnd() ** 2 * 5200, loud = rnd() ** 4 * 0.55, long = 60 + rnd() * 420, turn = rnd() * 6;
		for (let i = 0; i < long * 3; i++) s[at + i] += loud * Math.exp(-i / long) * (Math.sin(turn + 2 * Math.PI * hz * i / RATE) * 0.6 + noise() * 0.5);
	}
	return loop(s, seconds);
}
function wind(seconds, turn) {
	const n = (seconds + 2) * RATE, s = new Float32Array(n), a = band(0.35), b = band(0.12), c = low(180);
	for (let i = 0; i < n; i++) {
		const t = i / RATE / seconds * 2 * Math.PI, blow = 0.55 + 0.30 * Math.sin(t * 2 + turn) + 0.15 * Math.sin(t * 5 + 1 + turn);
		s[i] = (a(noise(), 260 + 170 * blow) * 0.6 + b(noise(), 480 + 380 * blow) * 0.10 * blow + c(noise()) * 1.4) * (0.25 + blow);
	}
	return loop(s, seconds);
}
function thunder(seconds, near) {
	const n = seconds * RATE, sides = [new Float32Array(n), new Float32Array(n)], lumps = [];
	for (let k = 0; k < 9; k++) lumps.push([0.05 + rnd() * seconds * 0.55, 0.12 + rnd() * 0.45, 0.4 + rnd() * 0.6]);
	for (const s of sides) {
		const deep = low(95), more = low(70), mid = low(420), sharp = low(3200);
		for (let i = 0; i < n; i++) {
			const t = i / RATE; let roll = Math.exp(-t * 1.1) * 0.8;
			for (const [at, wide, loud] of lumps) roll += loud * Math.exp(-(((t - at) / wide) ** 2)) * Math.exp(-t * 0.45);
			const crack = near * Math.exp(-t * 7) * (rnd() < 0.35 ? 1 : 0.3);
			s[i] = (more(deep(noise())) * 9 * roll + mid(noise()) * 0.9 * roll * Math.exp(-t * 1.5) + sharp(noise()) * crack * 1.2) * Math.min(1, t * 80) * Math.min(1, (seconds - t) / 0.8);
		}
	}
	return sides;
}
fs.mkdirSync(OUT, { recursive: true });
save('rain_loop', [rain(9), rain(9)], 0.55);
save('wind_loop', [wind(12, 0), wind(12, 0.7)], 0.6);
save('thunder_1', thunder(6, 0.9), 0.85);
save('thunder_2', thunder(7, 0.35), 0.8);
save('thunder_3', thunder(6.5, 0.05), 0.75);
