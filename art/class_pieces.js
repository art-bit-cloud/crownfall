// Cuts the finished body of a class into Helm, Chest and Arms (and the Hands of the fighter), so that the pieces of its two
// bodies can be mixed (scripts/gear/body_kits.gd). The body itself is not touched: each piece has the same points, normals, paint
// and bones, and the images are the files that Godot already took out of the body, so nothing is stored twice.
// Usage, from the root of the project:  node art/class_pieces.js [ninja_v2 ...]       Without names, all of them. Then import.
const fs = require("fs");
const path = require("path");

const MODELS = "assets/models/";
// Places in meters in the rest pose: x to the left, y up, z forward (the front of a hero).
// head: where the head begins, in front and behind; how wide it is; and how far behind it goes. Without it, the weights of the bones say it.
// bones: what the other body of the class does not have, and who takes its place.
// neck: the dark cloth under the cut, from and to this height, and its radius. Not needed where the collar closes the throat.
const BODIES = {
	ninja: { bones: { hair_3: "hair_2" } },
	ninja_v2: {},
	fighter: {},
	fighter_v2: { head: { front: 1.56, back: 1.68, wide: 0.13, behind: -0.12 } },
	reaper: {},
	reaper_v3: { head: { front: 1.56, back: 1.66, wide: 0.13, behind: -0.3 } },
	necromancer: { head: { front: 1.60, back: 1.58, wide: 0.17, behind: -0.3 } },
	necromancer_v2: { head: { front: 1.58, back: 1.69, wide: 0.115, behind: -0.12 } },
	algoz: {},
	algoz_v3: { head: { front: 1.60, back: 1.70, wide: 0.112, behind: -0.12 } },
	bellringer: {},
	bellringer_v2: { head: { front: 1.50, back: 1.56, wide: 0.16, behind: -0.3 }, bones: { hair_2: "hair_1" } },
	crow_mage: { head: { front: 1.66, back: 1.64, wide: 0.16, behind: -0.3 }, whole_scraps: true },
};
// A face stays in every piece that has at least this much of one of its corners: both sides of a cut keep the faces next to it.
const SHARE = 0.12;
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
	const glb = read(`${MODELS}${name}.glb`);
	const { doc } = glb;
	const skin = doc.skins[0];
	const joints = skin.joints.map((n) => doc.nodes[n].name);
	const binds = raw(glb, skin.inverseBindMatrices);
	const out = {
		asset: { version: "2.0", generator: "art/class_pieces.js" }, scene: 0,
		extensionsUsed: doc.extensionsUsed, extensionsRequired: doc.extensionsRequired,
		scenes: doc.scenes, nodes: doc.nodes.map((n) => ({ ...n })), materials: doc.materials.map((m) => ({ ...m })),
		textures: doc.textures, samplers: doc.samplers, images: doc.images.map((i) => image(name, i)),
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
					head = y > (z > 0.03 ? rule.head.front : rule.head.back) && Math.abs(x) < rule.head.wide && z > rule.head.behind ? 1 : 0;
				}
				share.Helm[v] = head;
				share.Arms[v] = arm;
				share.Chest[v] = 1 - Math.max(head, arm);
			}
			const spots = places(pos);
			const before = islands(spots, faces);
			for (const piece of hands ? ["Hands"] : ["Helm", "Chest", "Arms"]) {
				const mine = [];
				faces.forEach((f, i) => { if (hands || Math.max(...f.map((v) => share[piece][v])) >= SHARE) mine.push(i); });
				const after = islands(spots, mine.map((i) => faces[i]));
				const kept = mine.filter((i, n) => {
					const size = after.sizes.get(after.of[n]);
					return hands || size >= SCRAP || rule.whole_scraps || size === before.sizes.get(before.of[i]);
				});
				report.push(`${piece} ${kept.length} (-${mine.length - kept.length})`);
				if (kept.length) (found[piece] ||= []).push({ data, bone, weight, material: prim.material, faces: kept.map((i) => faces[i]) });
			}
		}
	}
	// the bodies of the source go, and each piece comes with the bones that it uses
	for (const n of out.nodes) { delete n.mesh; delete n.skin; }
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
				const bytes = Buffer.concat(points.map((v) => d.bytes.subarray(v * d.one, (v + 1) * d.one)));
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
