// Marks the images of the map as compressed for the video card, with mipmaps. Run after the first import, then import again.
// Usage: node tools/compress_map_textures.js
const fs = require('fs'), path = require('path');
let changed = 0;
for (const folder of ['assets/textures/map', 'assets/models/map']) {
  for (const file of fs.readdirSync(folder)) {
    if (!/\.(png|jpg)\.import$/.test(file)) continue;
    const full = path.join(folder, file), before = fs.readFileSync(full, 'utf8');
    const isNormal = /NormalGL|nor_gl/.test(file);
    const set = (text, key, value) => text.replace(new RegExp('^' + key.replace('/', '\\/') + '=.*$', 'm'), key + '=' + value);
    let text = set(before, 'compress/mode', 2);
    text = set(text, 'compress/high_quality', /^(sky|moon|ground_masks|.*_b)\.png/.test(file) ? 'true' : 'false');
    text = set(text, 'compress/normal_map', isNormal ? 1 : 2);
    text = set(text, 'mipmaps/generate', 'true');
    text = set(text, 'detect_3d/compress_to', 0);
    text = set(text, 'process/fix_alpha_border', /needles|banner|diff/.test(file) ? 'true' : 'false');
    if (text !== before) { fs.writeFileSync(full, text); changed++; }
  }
}
console.log('changed', changed);
