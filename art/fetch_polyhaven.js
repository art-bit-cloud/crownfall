// Downloads the free (CC0) Poly Haven models and textures listed below into art/polyhaven.
// Usage: node art/fetch_polyhaven.js
const fs = require('fs'), path = require('path');
const HOME = path.join(__dirname, 'polyhaven');
const AGENT = { headers: { 'User-Agent': 'asset-fetch/1.0' } };
const MODELS = {
  '1k': ['boulder_01', 'namaqualand_boulder_02', 'namaqualand_boulder_05', 'namaqualand_cliff_01', 'namaqualand_cliff_02',
    'rock_07', 'rock_09', 'rock_moss_set_01', 'rock_moss_set_02', 'rock_face_01', 'rock_face_02', 'mountainside',
    'dead_tree_trunk', 'dead_tree_trunk_02', 'tree_stump_01', 'tree_stump_02', 'root_cluster_01', 'pine_roots',
    'dry_branches_medium_01', 'bark_debris_01', 'dead_quiver_trunk',
    'fern_02', 'grass_medium_01', 'grass_medium_02', 'grass_bermuda_01', 'shrub_02', 'nettle_plant', 'weed_plant_02',
    'stone_fire_pit', 'wine_barrel_01', 'wooden_barrels_01', 'wooden_crate_01', 'wooden_crate_02', 'treasure_chest',
    'wooden_lantern_01', 'rusted_spade_01', 'kite_shield', 'wooden_bucket_01', 'wicker_basket_01', 'brass_pot_01',
    'wooden_stool_01', 'ornate_war_hammer', 'antique_estoc', 'wooden_axe', 'large_iron_gate', 'large_castle_door',
    'modular_fort_01', 'modular_wooden_pier', 'gothic_statue'],
};
const TEXTURES = {
  '2k': ['forest_leaves_03', 'mud_forest', 'brown_mud_02', 'grey_stone_path', 'dark_rock', 'cobblestone_floor_07'],
  '1k': ['bark_willow_02', 'jolcham_oak_bark_01', 'medieval_wood', 'castle_wall_slates', 'rock_wall_08'],
};
const MAPS = { Diffuse: 'color', nor_gl: 'normal', arm: 'arm', Displacement: 'height' };

async function get(url) {
  for (let attempt = 0; attempt < 4; attempt++) {
    try {
      const answer = await fetch(url, AGENT);
      if (answer.ok) return Buffer.from(await answer.arrayBuffer());
    } catch (error) { /* tries again */ }
    await new Promise(done => setTimeout(done, 1000 * (attempt + 1)));
  }
  throw new Error('no answer: ' + url);
}

async function save(url, file, size) {
  if (fs.existsSync(file) && (!size || fs.statSync(file).size === size)) return 0;
  const data = await get(url);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, data);
  return data.length;
}

async function model(id, size) {
  const files = JSON.parse(await get('https://api.polyhaven.com/files/' + id));
  const main = files.gltf[size].gltf;
  let total = await save(main.url, path.join(HOME, 'models', id, id + '.gltf'), main.size);
  for (const [name, part] of Object.entries(main.include)) total += await save(part.url, path.join(HOME, 'models', id, name), part.size);
  return total;
}

async function texture(id, size) {
  const files = JSON.parse(await get('https://api.polyhaven.com/files/' + id));
  let total = 0;
  for (const [map, name] of Object.entries(MAPS)) {
    const entry = files[map] && files[map][size];
    if (!entry) { console.log('missing', id, map); continue; }
    const kind = entry.jpg ? 'jpg' : 'png';
    total += await save(entry[kind].url, path.join(HOME, 'textures', `${id}_${name}.${kind}`), entry[kind].size);
  }
  return total;
}

(async () => {
  const jobs = [];
  for (const [size, ids] of Object.entries(MODELS)) for (const id of ids) jobs.push([model, id, size]);
  for (const [size, ids] of Object.entries(TEXTURES)) for (const id of ids) jobs.push([texture, id, size]);
  let total = 0;
  await Promise.all(Array.from({ length: 8 }, async () => {
    while (jobs.length) {
      const [run, id, size] = jobs.shift();
      try { total += await run(id, size); } catch (error) { console.log('FAILED', id, error.message); }
    }
  }));
  console.log('downloaded', Math.round(total / 1048576), 'MB');
})();
