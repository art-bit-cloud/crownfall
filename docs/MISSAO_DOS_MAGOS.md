# Missão secundária dos magos da fumaça (branch `missao-dos-magos`)

Ver: `godot --path . --windowed --resolution 960x540 -- --mundo --magos` (a primeira batalha já é a dos magos).

1. **Oferta:** ajude os magos numa batalha. Um fica para trás e oferece; G aceita. Quem vai embora recebe a oferta de novo na próxima luta vencida com eles.
2. **A erva:** três maços, cada um com guardas. G pega, depois de vencer os guardas.
3. **A brasa roubada:** o Ciclope luta contra os magos; vencido, solta a brasa.
4. **A última tragada:** G começa a roda; ondas de inimigos. Dentro da fumaça não enxergam o herói. Se os magos caem, a roda recomeça depois que os inimigos forem vencidos.
5. **Prêmios, só de aparência:** chapéu (sete classes, põe e tira) e arma-baseado (uma por classe), no inventário.

## Onde está

- Regra e progresso salvo: `scripts/mage_errand.gd`. No mundo: `scenes/areas/world/mage_errands.gd` (lugares no começo do arquivo).
- **Desligar o tema da arma:** `MageErrand.GIVES_JOINT = false`. A missão continua e dá só o chapéu.
- Testes: `tests/test_mage_errand.gd`. Fotos: `sh tools/film.sh -- errand_film <nome> offer herb coal circle bag --mundo --film` (uma ou duas partes por vez).

## Ao juntar com outras branches

- `skins`: a aparência passa a ser escolhida lá; chapéu e arma dos magos entram por ela. Conflito em `session.gd`, `hero_sheet.gd`, `character_visual.gd` e `inventory_screen.gd`.
- `ouro-e-missoes` e `niveis`: conflito em `expedition.gd` e `main.gd`. Os maços já evitam os bandos e as fogueiras delas; a batalha e a roda ainda precisam ser conferidas.
- `dragao-na-caca`: as duas corrigiram o mesmo choque de nomes de jeitos diferentes. Aqui, `Enemy.fight(who, turns)` virou `turn_to` e o rei manteve `fight()`; lá, o inimigo manteve `fight` e o rei virou `begin_fight()`. Ao juntar, escolher um só e trocar todas as chamadas.

## Onde parou (30/12, 22h25)

Os 8 testes da missão passaram antes dos últimos ajustes (lugares dos maços, tamanho e luz da erva, aviso do prêmio); as fotos das três partes e do inventário foram vistas, menos o aviso do prêmio já encurtado. Repetir, um por vez para não pesar no PC: `test_mage_errand`, `test_inventory_screen`, `test_animals` (corrigido, não repetido), `test_wits`, `test_volume`, `test_main_scene`, `test_square_sketches` (estes, menos o de animais, falharam ou caíram quando o PC ficou sem memória), `test_battles`, `test_giants`, `test_world`, `test_project_files`, `test_save`. Rodar também a importação, porque `assets/LICENCAS.csv` mudou.
