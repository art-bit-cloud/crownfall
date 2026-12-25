// Copies the audio package into assets/audio and writes scripts/sound_bank.gd from its sons.json.
// Usage: node tools/import_sounds.js <unpacked package>. Run it again when the package changes.
const fs = require('fs'), path = require('path');
const from = process.argv[2], list = JSON.parse(fs.readFileSync(path.join(from, 'sons.json'), 'utf8'));
const FOLDERS = { musica: 'music', efeitos: 'sfx', ambiente: 'ambience' };
const bank = {}, peaks = {}, songs = {};
for (const kind of Object.keys(FOLDERS)) {
  const folder = 'assets/audio/' + FOLDERS[kind];
  fs.mkdirSync(folder, { recursive: true });
  const wanted = new Set(list[kind].map(s => path.basename(s.arquivo)));
  for (const old of fs.readdirSync(folder)) if (!wanted.has(old.replace(/\.import$/, ''))) fs.unlinkSync(path.join(folder, old));
  for (const sound of list[kind]) {
    const file = path.basename(sound.arquivo);
    if (!/^[a-z0-9_]+\.(wav|ogg)$/.test(file)) throw new Error('Unexpected name: ' + file);
    const target = `assets/audio/${FOLDERS[kind]}/${file}`;
    fs.copyFileSync(path.join(from, kind, file), target);
    const name = file.replace(/(_\d)?\.\w+$/, '');
    const entry = `preload("res://${target}")`;
    if (kind === 'efeitos') {
      (bank[name] ??= []).push(`[${entry}, ${Number(sound.volume_db).toFixed(1)}]`);
      peaks[name] ??= Number(sound.pico_em || 0);
    } else {
      songs[name] = `[${entry}, ${Number(sound.volume_db).toFixed(1)}, ${sound.loop ? Number(sound.loop_offset || 0).toFixed(6) : '-1.0'}]`;
    }
  }
}
const out = ['class_name SoundBank', '## Written by tools/import_sounds.js. Do not edit by hand.', '',
  '## Each sound and its variations: the stream and its volume in dB.', 'const EFFECTS: Dictionary[StringName, Array] = {'];
for (const name in bank) out.push(`\t&"${name}": [`, ...bank[name].map(e => `\t\t${e},`), '\t],');
out.push('}', '', '## Second of the loudest moment, to match it with the blow.', 'const PEAKS: Dictionary[StringName, float] = {');
for (const name in peaks) if (peaks[name] >= 0.05) out.push(`\t&"${name}": ${peaks[name].toFixed(2)},`);
out.push('}', '', '## Songs and ambiences: the stream, its volume in dB and where the loop returns (-1 plays once).', 'const SONGS: Dictionary[StringName, Array] = {');
for (const name in songs) out.push(`\t&"${name}": ${songs[name]},`);
out.push('}', '');
fs.writeFileSync('scripts/sound_bank.gd', out.join('\n'));
console.log(Object.keys(bank).length + ' effects, ' + Object.keys(songs).length + ' songs and ambiences');
