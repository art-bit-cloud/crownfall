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

- **Versão para amigos:** modelo de exportação `Missao dos magos` (recurso `mages_test`): abre direto na missão, não salva nada e usa pasta própria. Gerar com janela, sem `--headless`, para os shaders irem prontos. Zip de 31/12: `build/Crownfall_Magos_teste.zip`, só no PC do dono. Não tem as correções de código da `sem-travadas`.

## Ao juntar com outras branches

- `skins`: a aparência passa a ser escolhida lá; chapéu e arma dos magos entram por ela. Conflito em `session.gd`, `hero_sheet.gd`, `character_visual.gd` e `inventory_screen.gd`.
- `ouro-e-missoes` e `niveis`: conflito em `expedition.gd` e `main.gd`. Os maços já evitam os bandos e as fogueiras delas; a batalha e a roda ainda precisam ser conferidas.
- `dragao-na-caca`: as duas corrigiram o mesmo choque de nomes de jeitos diferentes. Aqui, `Enemy.fight(who, turns)` virou `turn_to` e o rei manteve `fight()`; lá, o inimigo manteve `fight` e o rei virou `begin_fight()`. Ao juntar, escolher um só e trocar todas as chamadas.

## Onde parou (30/12, 23h)

Verificação terminada: importação sem erro do jogo e 92 testes sem falha nem `SCRIPT ERROR` (`mage_errand`, `inventory_screen`, `animals`, `wits`, `volume`, `main_scene`, `square_sketches`, `battles`, `giants`, `world`, `project_files`, `save`). O `wits` passou de primeira; ele falha por sorteio em cerca de 1 a cada 10 vezes. Fotos das três partes, do inventário e do aviso do prêmio conferidas. A bateria completa não foi rodada. Falta o dono jogar e aprovar, e combinar com as outras branches.
