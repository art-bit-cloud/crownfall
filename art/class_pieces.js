// Cuts the finished body of a class into Helm, Chest and Arms (and the Hands of the fighter), so that the pieces of its two
// bodies can be mixed (scripts/gear/body_kits.gd). The body itself is not touched: each piece has the same points, normals, paint
// and bones, and the images are the files that Godot already took out of the body, so nothing is stored twice.
// Usage, from the root of the project:  node art/class_pieces.js [ninja_v2 ...]       Without names, all of them. Then import.
const fs = require("fs");
const path = require("path");
const zlib = require("zlib");

const MODELS = "assets/models/";
// Places in meters in the rest pose: x to the left, y up, z forward (the front of a hero).
// head: where the head begins, in front and behind; how wide it is; and how far behind it goes. Without it, the weights of the bones say it.
// bones: what the other body of the class does not have, and who takes its place.
// round: behind, the head is inside this circle around the neck, instead of a square, so that what stands beside it stays with the chest. No face of the nape that is half outside comes.
// hem: the head has nothing under this height. What hangs lower would come out through another back.
// hair: locks that fall over the chest go with the head. They are found by their color: above this height, at least this light,
// at most this colorful, never redder than blue (that is skin) and not farther to the side than this.
// glued: in front, below this height, the locks have no cloth behind them. There they stay on the chest too and take the paint of the cloth beside it, or there would be a hole.
const BODIES = {
	ninja: { bones: { hair_3: "hair_2" }, hair: { above: 1.15, light: 0.42, color: 0.16, wide: 0.14, glued: 1.53 } },
	ninja_v2: { hair: { above: 1.15, light: 0.42, color: 0.16, wide: 0.14 } },
	fighter: {},
	fighter_v2: { head: { front: 1.56, back: 1.68, wide: 0.13, behind: -0.12, round: 0.125 } },
	// without the pelt (art/fighter_bare.py), for when another mantle takes its place. It has the paint of the body it comes from.
	fighter_v2_bare: { head: { front: 1.56, back: 1.68, wide: 0.13, behind: -0.12, round: 0.125 }, file: "art/skins/fighter_v2_bare.glb", paint: "fighter_v2" },
	reaper: {},
	reaper_v3: { head: { front: 1.56, back: 1.66, wide: 0.13, behind: -0.3 } },
	necromancer: { head: { front: 1.60, back: 1.58, wide: 0.17, behind: -0.3 } },
	necromancer_v2: { head: { front: 1.58, back: 1.69, wide: 0.115, behind: -0.12 } },
	algoz: {},
	algoz_v3: { head: { front: 1.62, back: 1.745, wide: 0.112, behind: -0.12 } },
	bellringer: { hem: 1.50 },
	bellringer_v2: { head: { front: 1.50, back: 1.56, wide: 0.16, behind: -0.3 }, bones: { hair_2: "hair_1" } },
	crow_mage: { head: { front: 1.66, back: 1.64, wide: 0.16, behind: -0.3 }, whole_scraps: true },
	crow_mage_v2: { head: { front: 1.60, back: 1.64, wide: 0.16, behind: -0.3 }, whole_scraps: true },
};
// A face stays in every piece that has at least this much of one of its corners: both sides of a cut keep the faces next to it.
const SHARE = 0.12;
// The chest keeps less of the throat, or the chin of its own mask would come out under another head.
const THROAT = 0.5;
// Fewer faces together than this, with the color of the hair, are only a shine on the armor.
const LOCK = 60;
// What the cut leaves apart from the rest, with fewer faces than this, would float.
const SCRAP = 400;
const SIZES = { 5121: 1, 5123: 2, 5125: 4, 5126: 4 };
const PARTS = { SCALAR: 1, VEC2: 2, VEC3: 3, VEC4: 4, MAT4: 16 };
const IS_HEAD = /^(head|hair)/;
const IS_ARM = /^(fore_|hand_|grip_)/;
const IS_HANGING = /^(skirt|cloth|cape|tabard)/;

function read(file) {
	const data = fs.readFileSync(file);
	const size = data.readUInt32LE(12);
	return { doc: JSON.parse(data.subarray(20, 20 + size).toString("utf8")), blob: data.subarray(20 + size + 8) };
}

// The raw bytes of an accessor, one element after the other.
function raw(glb, index) {
	const a = glb.doc.accessors[index];
	const view = glb.doc.bufferViews[a.bufferView];
	const one = SIZES[a.componentType] * PARTS[a.type];
	const step = view.byteStride || one;
	const start = (view.byteOffset || 0) + (a.byteOffset || 0);
	const out = Buffer.alloc(a.count * one);
	for (let i = 0; i < a.count; i++) glb.blob.copy(out, i * one, start + i * step, start + i * step + one);
	return { bytes: out, one, count: a.count, a };
}

function numbers(data) {
	const { bytes, a } = data;
	const size = SIZES[a.componentType];
	const out = new Float64Array(bytes.length / size);
	const full = a.normalized ? 2 ** (8 * size) - 1 : 1;
	for (let i = 0; i < out.length; i++) {
		const at = i * size;
		out[i] = a.componentType === 5126 ? bytes.readFloatLE(at) : bytes.readUIntLE(at, size) / full;
	}
	return out;
}

// For each face, the number of its island. Points at the same place are one.
function islands(spots, faces) {
	const up = Array.from({ length: spots.count }, (_, i) => i);
	const root = (i) => { while (up[i] !== i) { up[i] = up[up[i]]; i = up[i]; } return i; };
	for (const f of faces) { up[root(spots.of[f[1]])] = root(spots.of[f[0]]); up[root(spots.of[f[2]])] = root(spots.of[f[0]]); }
	const sizes = new Map();
	const of = faces.map((f) => { const r = root(spots.of[f[0]]); sizes.set(r, (sizes.get(r) || 0) + 1); return r; });
	return { of, sizes };
}

function places(pos) {
	const names = new Map();
	const of = new Int32Array(pos.length / 3);
	for (let i = 0; i < of.length; i++) {
		const key = `${Math.round(pos[3 * i] * 1e5)},${Math.round(pos[3 * i + 1] * 1e5)},${Math.round(pos[3 * i + 2] * 1e5)}`;
		if (!names.has(key)) names.set(key, names.size);
		of[i] = names.get(key);
	}
	return { of, count: names.size };
}

function cut(name) {
	const rule = BODIES[name];
	const glb = read(rule.file || `${MODELS}${name}.glb`);
	const { doc } = glb;
	const skin = doc.skins[0];
	const joints = skin.joints.map((n) => doc.nodes[n].name);
	const binds = raw(glb, skin.inverseBindMatrices);
	const out = {
		asset: { version: "2.0", generator: "art/class_pieces.js" }, scene: 0,
		extensionsUsed: doc.extensionsUsed, extensionsRequired: doc.extensionsRequired,
		scenes: doc.scenes, nodes: doc.nodes.map((n) => ({ ...n })), materials: doc.materials.map((m) => ({ ...m })),
		textures: doc.textures, samplers: doc.samplers, images: doc.images.map((i) => image(rule.paint || name, i)),
		skins: [], meshes: [], accessors: [], bufferViews: [], buffers: [],
	};
	const chunks = [];
	let length = 0;
	const store = (bytes, accessor, target) => {
		out.bufferViews.push({ buffer: 0, byteOffset: length, byteLength: bytes.length, ...(target ? { target } : {}) });
		const pad = (4 - (bytes.length % 4)) % 4;
		chunks.push(bytes, Buffer.alloc(pad));
		length += bytes.length + pad;
		return out.accessors.push({ bufferView: out.bufferViews.length - 1, ...accessor }) - 1;
	};
	const report = [];
	const found = {};
	for (const node of doc.nodes) {
		if (node.mesh === undefined || node.skin === undefined) continue;
		const hands = node.name === "Hands";
		for (const prim of doc.meshes[node.mesh].primitives) {
			const data = Object.fromEntries(Object.entries(prim.attributes).map(([k, i]) => [k, raw(glb, i)]));
			const pos = numbers(data.POSITION);
			const bone = numbers(data.JOINTS_0);
			const weight = numbers(data.WEIGHTS_0);
			const corners = numbers(raw(glb, prim.indices));
			const faces = [];
			for (let i = 0; i < corners.length; i += 3) faces.push([corners[i], corners[i + 1], corners[i + 2]]);
			const count = pos.length / 3;
			const share = { Helm: new Float64Array(count), Arms: new Float64Array(count), Chest: new Float64Array(count) };
			for (let v = 0; v < count; v++) {
				let head = 0, arm = 0;
				for (let k = 0; k < 4; k++) {
					const w = weight[4 * v + k];
					if (w > 0 && IS_HEAD.test(joints[bone[4 * v + k]])) head += w;
					else if (w > 0 && IS_ARM.test(joints[bone[4 * v + k]])) arm += w;
				}
				if (rule.head) {
					const [x, y, z] = [pos[3 * v], pos[3 * v + 1], -pos[3 * v + 2]];
					head = y > (z > 0.03 ? rule.head.front : rule.head.back) && Math.abs(x) < rule.head.wide && z > rule.head.behind && (z > 0 || Math.hypot(x, z) < (rule.head.round || Infinity)) ? 1 : 0;
				}
				share.Helm[v] = head;
				share.Arms[v] = arm;
				share.Chest[v] = 1 - Math.max(head, arm);
			}
			const spots = places(pos);
			const before = islands(spots, faces);
			const locks = rule.hair && !hands ? hair(rule.hair, glb, name, prim, faces, pos, share.Arms, spots) : new Set();
			const patch = new Set(faces.map((f, i) => i).filter((i) => rule.hair?.glued && !hands
				&& faces[i].every((v) => pos[3 * v + 1] < rule.hair.glued && pos[3 * v + 2] < 0 && share.Arms[v] < SHARE)
				&& (locks.has(i) || Math.max(...faces[i].map((v) => share.Chest[v])) < 0.9)));
			for (const piece of hands ? ["Hands"] : ["Helm", "Chest", "Arms"]) {
				const mine = [];
				faces.forEach((f, i) => { 
					const least = piece === "Chest" && !rule.head ? THROAT : SHARE;
					const nape = piece === "Helm" && rule.head?.round && f.every((v) => pos[3 * v + 1] < 1.8 && pos[3 * v + 2] > 0.06);
					if (piece === "Helm" && rule.hem && f.some((v) => pos[3 * v + 1] < rule.hem)) return;
					const most = hands ? 1 : (nape ? Math.min : Math.max)(...f.map((v) => share[piece][v]));
					if (hands || (piece === "Chest" && patch.has(i) ? true : locks.has(i) ? piece === "Helm" : most >= least)) mine.push(i);
				});
				const after = islands(spots, mine.map((i) => faces[i]));
				const kept = mine.filter((i, n) => {
					const size = after.sizes.get(after.of[n]);
					return hands || size >= SCRAP || rule.whole_scraps || size === before.sizes.get(before.of[i]);
				});
				report.push(`${piece} ${kept.length} (-${mine.length - kept.length})`);
				if (kept.length) (found[piece] ||= []).push({ data, bone, weight, material: prim.material, faces: kept.map((i) => faces[i]), paint: piece === "Chest" && patch.size ? beside(kept, patch, faces, pos) : new Map() });
			}
		}
	}
	// the bodies of the source go, and each piece comes with the bones that it uses
	// Without another name, Godot would call the new Hands "Hands2".
	for (const n of out.nodes) if (n.mesh !== undefined) { delete n.mesh; delete n.skin; n.name += "_source"; }
	const root = out.nodes.findIndex((n, i) => doc.nodes[i].mesh !== undefined && doc.nodes[i].skin !== undefined);
	const parent = out.nodes.find((n) => n.children && n.children.includes(root));
	const siblings = parent ? parent.children : out.scenes[0].nodes;
	doc.nodes.forEach((n, i) => { if (n.mesh !== undefined && siblings.includes(i)) siblings.splice(siblings.indexOf(i), 1); });
	for (const [piece, prims] of Object.entries(found)) {
		const used = [];
		const place = (j) => {
			let wanted = joints[j];
			if (piece !== "Chest") wanted = rule.bones?.[wanted] || (IS_HANGING.test(wanted) ? "hips" : wanted);
			const to = joints.indexOf(wanted);
			if (!used.includes(to)) used.push(to);
			return used.indexOf(to);
		};
		const primitives = prims.map((p) => {
			const fresh = new Map();
			const index = Buffer.alloc(p.faces.length * 12);
			p.faces.flat().forEach((v, i) => { if (!fresh.has(v)) fresh.set(v, fresh.size); index.writeUInt32LE(fresh.get(v), 4 * i); });
			const points = [...fresh.keys()];
			const attributes = {};
			for (const [key, d] of Object.entries(p.data)) {
				if (key === "JOINTS_0") {
					const bytes = Buffer.alloc(points.length * 4);
					points.forEach((v, i) => { for (let k = 0; k < 4; k++) bytes[4 * i + k] = p.weight[4 * v + k] > 0 ? place(p.bone[4 * v + k]) : 0; });
					attributes[key] = store(bytes, { componentType: 5121, count: points.length, type: "VEC4" }, 34962);
					continue;
				}
				const from = key.startsWith("TEXCOORD") ? points.map((v) => p.paint.get(v) ?? v) : points;
				const bytes = Buffer.concat(from.map((v) => d.bytes.subarray(v * d.one, (v + 1) * d.one)));
				const extra = {};
				if (key === "POSITION") {
					const all = points.map((v) => [0, 1, 2].map((k) => d.bytes.readFloatLE(v * 12 + 4 * k)));
					extra.min = [0, 1, 2].map((k) => all.reduce((m, q) => Math.min(m, q[k]), Infinity));
					extra.max = [0, 1, 2].map((k) => all.reduce((m, q) => Math.max(m, q[k]), -Infinity));
				}
				if (d.a.normalized) extra.normalized = true;
				attributes[key] = store(bytes, { componentType: d.a.componentType, count: points.length, type: d.a.type, ...extra }, 34962);
			}
			return { attributes, material: p.material, indices: store(index, { componentType: 5125, count: p.faces.length * 3, type: "SCALAR" }, 34963) };
		});
		out.meshes.push({ name: piece, primitives });
		out.skins.push({
			joints: used.map((j) => skin.joints[j]), ...(skin.skeleton !== undefined ? { skeleton: skin.skeleton } : {}),
			inverseBindMatrices: store(Buffer.concat(used.map((j) => binds.bytes.subarray(64 * j, 64 * (j + 1)))), { componentType: 5126, count: used.length, type: "MAT4" }),
		});
		siblings.push(out.nodes.push({ name: piece, mesh: out.meshes.length - 1, skin: out.skins.length - 1 }) - 1);
	}
	out.buffers.push({ byteLength: length });
	write(`${MODELS}${name}_pieces.glb`, out, Buffer.concat(chunks));
	console.log(name.padEnd(16), report.join("  "), ` ${(length / 1e6).toFixed(1)} MB`);
}

// The faces of the locks of hair.
function hair(rule, glb, name, prim, faces, pos, arms, spots) {
	const paint = glb.doc.materials[prim.material].pbrMetallicRoughness.baseColorTexture;
	const picture = pixels(path.join(MODELS, decodeURIComponent(image(name, glb.doc.images[glb.doc.textures[paint.index].source]).uri)));
	const uv = numbers(raw(glb, prim.attributes[`TEXCOORD_${paint.texCoord || 0}`]));
	const wrap = (x) => x - Math.floor(x);
	const is = (f) => {
		if (f.some((v) => pos[3 * v + 1] < rule.above || Math.abs(pos[3 * v]) > rule.wide || arms[v] > SHARE)) return false;
		const [u, v] = [0, 1].map((k) => wrap((uv[2 * f[0] + k] + uv[2 * f[1] + k] + uv[2 * f[2] + k]) / 3));
		const at = (Math.floor(v * picture.height) * picture.width + Math.floor(u * picture.width)) * picture.size;
		const color = [...picture.data.subarray(at, at + 3)];
		const top = Math.max(...color);
		return color[2] >= color[0] && top >= 255 * rule.light && top - Math.min(...color) <= top * rule.color;
	};
	const found = faces.map((f, i) => i).filter((i) => is(faces[i]));
	const groups = islands(spots, found.map((i) => faces[i]));
	return new Set(found.filter((i, n) => groups.sizes.get(groups.of[n]) >= LOCK));
}

// For each point of a patch, the nearest one of the cloth.
function beside(kept, patch, faces, pos) {
	const cloth = new Set(kept.filter((i) => !patch.has(i)).flatMap((i) => faces[i]));
	const inside = new Set(kept.filter((i) => patch.has(i)).flatMap((i) => faces[i]));
	const edge = new Set([...inside].filter((v) => cloth.has(v)));
	// not the edge itself: its paint is already half hair
	const spots = [...cloth].filter((v) => !edge.has(v));
	return new Map([...inside].map((v) => {
		let best = v, far = Infinity;
		for (const c of spots) {
			const d = (pos[3 * v] - pos[3 * c]) ** 2 + (pos[3 * v + 1] - pos[3 * c + 1]) ** 2 + (pos[3 * v + 2] - pos[3 * c + 2]) ** 2;
			if (d < far && d > 1e-4) { far = d; best = c; }
		}
		return [v, best];
	}));
}

// The pixels of a PNG of 8 bits.
function pixels(file) {
	const data = fs.readFileSync(file);
	const [width, height, size] = [data.readUInt32BE(16), data.readUInt32BE(20), { 2: 3, 6: 4 }[data[25]]];
	if (data[24] !== 8 || !size || data[28]) throw new Error(`${file}: not a plain PNG`);
	const parts = [];
	for (let at = 8; at < data.length; at += 12 + data.readUInt32BE(at)) if (data.toString("latin1", at + 4, at + 8) === "IDAT") parts.push(data.subarray(at + 8, at + 8 + data.readUInt32BE(at)));
	const packed = zlib.inflateSync(Buffer.concat(parts));
	const line = width * size;
	const out = Buffer.alloc(line * height);
	for (let y = 0; y < height; y++) {
		const kind = packed[y * (line + 1)];
		for (let x = 0; x < line; x++) {
			const a = x >= size ? out[y * line + x - size] : 0;
			const b = y ? out[(y - 1) * line + x] : 0;
			const c = y && x >= size ? out[(y - 1) * line + x - size] : 0;
			let guess = [0, a, b, (a + b) >> 1, 0][kind];
			if (kind === 4) { const [p, q, t] = [Math.abs(b - c), Math.abs(a - c), Math.abs(a + b - 2 * c)]; guess = p <= q && p <= t ? a : q <= t ? b : c; }
			out[y * line + x] = packed[y * (line + 1) + 1 + x] + guess;
		}
	}
	return { width, height, size, data: out };
}

// The file that Godot took out of the body when it imported it.
function image(body, source) {
	const end = source.mimeType === "image/jpeg" ? ".jpg" : ".png";
	const file = `${body}_${source.name}${end}`;
	if (!fs.existsSync(path.join(MODELS, file))) throw new Error(`missing ${file}: import the body first`);
	return { name: source.name, uri: encodeURIComponent(file) };
}

function write(file, doc, blob) {
	let text = Buffer.from(JSON.stringify(doc));
	text = Buffer.concat([text, Buffer.alloc((4 - (text.length % 4)) % 4, " ")]);
	const head = Buffer.alloc(20);
	head.write("glTF");
	head.writeUInt32LE(2, 4);
	head.writeUInt32LE(28 + text.length + blob.length, 8);
	head.writeUInt32LE(text.length, 12);
	head.write("JSON", 16);
	const mid = Buffer.alloc(8);
	mid.writeUInt32LE(blob.length, 0);
	mid.write("BIN\0", 4);
	fs.writeFileSync(file, Buffer.concat([head, text, mid, blob]));
}

const asked = process.argv.slice(2);
for (const name of asked.length ? asked : Object.keys(BODIES)) cut(name);
