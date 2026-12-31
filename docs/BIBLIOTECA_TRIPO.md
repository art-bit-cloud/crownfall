# Movimentos da biblioteca do Tripo: como repetir em outra classe

Feito primeiro no Algoz (27/12/2026). Parado, relaxado, andar e correr vêm da biblioteca; golpes, habilidades, dano, morte e esquiva continuam em `art/heroes.py`.

1. **Modelo no Tripo.** Mandar o GLB da classe (sem esqueleto, de pé, braços um pouco abertos) com `tripo_import_model`. Se o modelo já nasceu no Tripo, usar o que está lá.
2. **Esqueleto.** `tripo_rig_model`, bípede. Uma cobrança por modelo.
3. **Movimentos.** `tripo_list_motion_presets` mostra os 102 de bípede. Usar `tripo_retarget_model` com `idle`, `standing_relax`, `walk` e `run`, um por vez. Uma cobrança por movimento.
4. **Baixar.** `tripo_export_model` em GLB, com as animações, para `art/tripo/<classe>_moves.glb`.
5. **Passar para o esqueleto do jogo.** `library.read("<classe>_moves", altura)` em `art/library.py` lê cada movimento. Seguir a função `algoz()` de `art/heroes.py`:
   - `library.stride`: andar e correr no lugar, na velocidade do jogo (1,6 e 6,0 m/s). O pé fica preso no chão durante o apoio. O pé esquerdo tem de pousar em 0,38 do ciclo (andar) e 0,6 (correr), por causa do som dos passos em `STEPS`.
   - `library.still`: parado e relaxado, com os pés plantados e a volta sem emenda. O parado usa os pés da postura de ataque, para a passagem aos golpes não arrastar o pé.
   - `library.between`: sacar e guardar. `library.settle`: o fim da parada chega na primeira pose do parado.
6. **Gerar.** `blender -b --factory-startup --python art/make_models.py -- <classe>`, depois `godot --headless --path . --import`.
7. **Conferir.** `tools/moves_film.gd` filma o antes e o depois lado a lado, sobre um piso quadriculado. `art/pose_sheet.py` mostra quadro a quadro.

## Golpes com arma (28/12/2026)

A lista pronta não tem corte de duas mãos nem de duas espadas. Os golpes vêm de `tripo_text_to_motion` (descrever uma pessoa e o caminho dos braços, sem citar a arma), depois `tripo_retarget_model` com `motion_source` `user_generated` e exportar como acima. Arquivos: `scythe_moves.glb`, `reap_moves.glb` e `cuts_moves.glb` em `art/tripo/`.

`library.strike()` passa o trecho escolhido para o golpe: `beats` liga os quadros nossos aos de lá, e o quadro do acerto tem de cair em `contact` do ataque. Com uma arma de duas mãos, `shaft` diz para onde o cabo aponta e `within` põe a arma onde os braços alcançam, sem o cabo passar pelo tronco. Com `pair`, cada lâmina segue o próprio braço e o fio vira para onde ela vai. `library.mirrored()` faz o mesmo corte para o outro lado.

## O que deu trabalho

- O Tripo entende mal a mão fechada e torce o pulso: `library.wrist` faz a mão seguir o antebraço.
- Perna curta para a passada: baixar um pouco o corpo (`sink`) ou encurtar o ciclo (andar 55 quadros, correr 31).
- Se o corpo mudar de largura, refazer o encaixe das asas em `data/gear/wings_*.tres`. Medir com `tools/wing_fit.gd` e `art/wing_fit.py`.
- Classe com arma: a mão que segura precisa ser conferida em cada movimento, porque a biblioteca anima de mãos vazias.

## Custo

A ferramenta não mostra a cobrança. Pelos preços públicos, 1 esqueleto e 4 movimentos dão cerca de 60 a 65 créditos, talvez até 105. Conferir no painel do Tripo.

## Guerreiro (29/12/2026)

`sledge_moves.glb` (156-224 corte do ombro direito ao quadril esquerdo, 252-326 marretada no chão), `thrust_moves.glb` (0-96 estocada com o corpo todo, virada 55 graus para a esquerda) e `leap_moves.glb` (22-130 giro inteiro). O pedido que funciona fala em marreta ou lança pesada; citar cavaleiro e espada de duas mãos devolve alguém quase parado. O arremesso no fim do Empalar (`skill_3`) ainda é feito à mão: a biblioteca não devolveu nada que servisse.

Refazer: `make_models.py hero`, `guard_ahead.py`, `sword_stance.py` e `graft.py` com `attack_1,attack_2,attack_3,spin,skill_2,skill_3_heavy,skill_4` por cima do `hero.glb` anterior. A guarda aprovada não muda.

Peso: `is_heavy` em `data/classes/*.tres` liga a virada com freio (`player.gd`, constantes HEAVY_*) e a ligação entre poses (`scenes/components/pose_bridge.gd`).

## Zumbi, Minotauro e esqueletos (29/12/2026)

Modelos: `zombie_v1.glb` e `beastman_v1.glb` em `art/tripo/`. Movimentos: `gore_moves.glb` (0-215 chifrada, 228-345 revés, 360-460 dois punhos, sem uso), `minotaur_moves.glb` (tomada 1, 365-460 pisão) e `bones_moves.glb` (tomada 0, 258-356 rolamento). A corrida do Minotauro é a do Algoz e o soco é `box_01`, os dois já pagos. Golpes montados em `art/pack.py`; depois de refazer o modelo, rodar `art/paths.py`, que grava nos `.tres` o quanto cada golpe anda.

## Lutador (29/12/2026)

`boxing_moves.glb` (combo), `quake_moves.glb` (esquiva e Abalo) e `support_moves.glb`: na primeira gravação, 24-135 agachar e arrancar a pedra e 318-508 corrida de guarda alta (virada 180 graus); na segunda, 32-90 levar as mãos acima da cabeça e jogar. `library.join()` emenda duas gravações: a Pedrada usa três (arrancar, erguer, e a marretada do Guerreiro para o arremesso), e o Grito usa duas.

## Poção (29/12/2026, aprovada pelo usuário)

`potion_moves.glb` (238 quadros: frasco à boca, cabeça para trás). Não vira clipe de cada classe: `art/drink.py` grava só os giros do braço esquerdo, da cabeça e do tronco em relação ao peito (`data/drink_take.tres`), e `scenes/components/drink_pose.gd` os aplica por cima do clipe que estiver tocando. Por isso vale para todo corpo com os nossos ossos, parado ou correndo, e uma classe nova não precisa de nada. A cura continua na hora do botão; golpe, esquiva ou dano cortam só a pose. Arma na mão esquerda espera no lugar de descanso. Filme: `tools/skill_film.gd -- "Guerreiro" class=0 drink`.

## Mago da Fumaça e Ciclope (30/12/2026)

Só os modelos foram pagos: `mage_v1.glb` e `cyclops_v1.glb`. Nenhum esqueleto nem movimento novo. O mago usa os do Lança-Brasa (baforada e anel saem de `lunge`); o Ciclope, os do Minotauro, mais 360-460 de `gore_moves.glb` (dois punhos) e a Pedrada do Lutador. Tudo em `art/pack.py` (`mage`, `cyclops`). O Ciclope é montado com 2,25 m e cresce 1,45 vez no fim.
