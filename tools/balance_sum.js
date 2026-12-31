// The sums of docs/estudos/balanceamento.md: today's numbers beside the proposed ones. Usage: node tools/balance_sum.js
// Copied by hand from scripts/formulas.gd and, on the branch fogueira, scripts/build.gd. Estimates, not measures of play.
// Hero: balanced build, a common blow of 1.2, 10% of critical (x1.1); on a leader or a boss, 3.5 x Attack each second, striking 45% of the time.
const RARITY = [1, 1.12, 1.25, 1.4];
const LEVELS = [1, 5, 10, 15, 20, 25, 30];
const power = (l, r) => 100 * (1 + 0.04 * (l - 1)) * RARITY[r];
const NOW = {
	health: l => (1 + 0.05 * (l - 1)) * 1.02 ** (l - 1), harm: l => (1 + 0.07 * (l - 1)) * 1.01 ** (l - 1),
	edge: d => Math.min(1.8, Math.max(0.3, 1 + 0.07 * d)), forge: 0.03, born: 400, armor: 1, cost: f => Math.floor(100 * 1.3 ** (f - 1)),
};
const NEW = {
	health: l => (1 + 0.115 * (l - 1)) * 1.012 ** (l - 1), harm: l => (1 + 0.095 * (l - 1)) * 1.005 ** (l - 1),
	edge: d => Math.min(1.6, Math.max(0.4, 1 + 0.04 * d)), forge: 0.02, born: 300, armor: 2, cost: f => Math.round((60 + 22 * f + 2.2 * f * f) / 10) * 10,
};
const HEROES = {
	"behind (common, no forge)": [() => 0, () => 0],
	"usual (rarity goes up, half of the forge)": [l => l < 6 ? 0 : l < 14 ? 1 : l < 24 ? 2 : 3, l => Math.round(l / 2)],
	"best (epic, whole forge)": [l => l < 5 ? 1 : 3, l => l],
};
const hero = (rule, l, r, f) => {
	const each = l - 1, made = power(l, r) * (1 + rule.forge * f);
	return { attack: 2 * each + 3 * each + made, life: rule.born + 20 * each + 25 * each + made * rule.armor };
};
for (const [title, rule] of Object.entries({ NOW, NEW })) {
	console.log(`\n=== ${title}`);
	for (const [name, [rarity, forge]] of Object.entries(HEROES)) {
		console.log(`-- ${name}\nlevel attack life | blows: thief minotaur | leader s | falls after: common, leader | leader with 18% resistance and +10% life`);
		for (const l of LEVELS) {
			const h = hero(rule, l, rarity(l), forge(l)), blow = h.attack * 1.2 * 1.1, hit = h.life / rule.harm(l);
			console.log([l, h.attack, h.life].map(x => x.toFixed(0).padStart(5)).join(" "), "|", (460 * rule.health(l) / blow).toFixed(1), (980 * rule.health(l) / blow).toFixed(1),
				"|", (4200 * rule.health(l) / (h.attack * 3.5 * 1.1 * 0.45)).toFixed(0), "|", (hit / 88).toFixed(1), (hit / 220).toFixed(1), "|", (hit * 1.1 / 0.82 / 220).toFixed(1));
		}
	}
	console.log("enemy above the hero (level 10): blows x, harm x");
	for (const d of [-4, -2, 2, 4, 6]) console.log(d, (rule.health(10 + d) / rule.health(10) / rule.edge(-d)).toFixed(2), (rule.harm(10 + d) / rule.harm(10) * rule.edge(d)).toFixed(2));
	console.log("armor, epic over common, life at level 10 and 30:", [10, 30].map(l => (hero(rule, l, 3, 0).life / hero(rule, l, 0, 0).life).toFixed(2)).join(" "));
	let sum = 0; const marks = [];
	for (let f = 1; f <= 30; f++) { sum += rule.cost(f); if (f % 5 === 0) marks.push(`${f}: ${sum}`); }
	console.log("gold of the forge, in all:", marks.join("  "));
	const usual = HEROES["usual (rarity goes up, half of the forge)"];
	console.log("boss for 120 s, heavy 32% and common 18% of the life:");
	for (const l of [4, 12, 18, 24, 30]) { const h = hero(rule, l, usual[0](l), usual[1](l)); console.log(l, Math.round(h.attack * 3.5 * 1.1 * 0.45 * 120 / 500) * 500, Math.round(h.life * 0.32 / 5) * 5, Math.round(h.life * 0.18 / 5) * 5); }
}
