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

## O que deu trabalho

- O Tripo entende mal a mão fechada e torce o pulso: `library.wrist` faz a mão seguir o antebraço.
- Perna curta para a passada: baixar um pouco o corpo (`sink`) ou encurtar o ciclo (andar 55 quadros, correr 31).
- Se o corpo mudar de largura, refazer o encaixe das asas em `data/gear/wings_*.tres`. Medir com `tools/wing_fit.gd` e `art/wing_fit.py`.
- Classe com arma: a mão que segura precisa ser conferida em cada movimento, porque a biblioteca anima de mãos vazias.

## Custo

A ferramenta não mostra a cobrança. Pelos preços públicos, 1 esqueleto e 4 movimentos dão cerca de 60 a 65 créditos, talvez até 105. Conferir no painel do Tripo.
