---
name: crownfall-modelos-e-movimentos
description: "Use ao criar, trocar ou corrigir modelo, armadura, arma, peça de cenário, esqueleto ou movimento do Crownfall com Tripo AI e Blender: do pedido ao Tripo até o .glb dentro do Godot, sem gastar crédito à toa."
---

# Modelos e movimentos do Crownfall

O Tripo modela e gera movimento; o Blender separa, limpa, ajusta ao nosso esqueleto e monta; o Godot usa o `.glb`. A receita detalhada, com os trechos já pagos, está em `docs/BIBLIOTECA_TRIPO.md`: leia antes de pedir movimento novo.

## Antes de gastar crédito

1. Procure em `art/tripo/` e em `docs/BIBLIOTECA_TRIPO.md` se já existe. Muitos movimentos servem a outro corpo.
2. Diga ao dono a lista exata do que vai em cada pedido e a estimativa, e espere o sim. O conector não mostra o saldo: ele confere no painel do Tripo.
3. Desenho próprio sempre. Nunca envie captura de outro jogo.
4. Sem conector do Tripo ou sem crédito, siga com código, mapa e ajuste no Blender. Não troque de método sem avisar.

## Personagem ou inimigo

1. Gere o modelo de pé, braços um pouco abertos. Para desenho meio virado, gere antes as vistas de lado. Guarde o bruto em `art/tripo/<nome>_v1.glb`.
2. Esqueleto: `tripo_rig_model`. Se recusar o corpo, não insista: use o nosso esqueleto e leia o movimento gerado no corpo do Algoz (veja `art/bosses/README.md`). Exporte o movimento **com a malha**; o clipe só de esqueleto não serve para `library.read`.
3. Movimento de arma vem de `tripo_text_to_motion`. Peça uma pessoa com marreta ou lança pesada e descreva o caminho dos braços. "Cavaleiro com espada" devolve alguém quase parado.
4. Monte em `art/heroes.py` (classes), `art/pack.py` (inimigos) ou `art/bosses/`. `library.strike()` faz o golpe: o quadro do acerto cai em `contact` do ataque.
5. Gere: `blender -b --factory-startup --python art/make_models.py -- <nome>`.
6. Importe: `godot --headless --path . --import`, e registre a origem em `assets/LICENCAS.csv`.
7. Material: uma linha em `scenes/components/character_paint.gd`.

O Guerreiro passa também por `guard_ahead.py`, `sword_stance.py` e `graft.py`: nunca use a saída direta do `make_models.py`, que perde a guarda aprovada.

## O que o dono aprova e o que reprova

- Golpe usa o movimento **inteiro**: quadril, tronco, mãos, arma por último, volta lenta. Só o quadril fica "torto"; arma na frente das mãos fica "duro".
- Fio da lâmina entra primeiro. Mãos caídas perto do corpo.
- Antebraço gira até uns 72 graus. Olhe a pele do braço de frente, lado e costas antes de mostrar.
- Mão que guia cajado fica 0,35 a 0,42 m à frente do ombro, senão o cotovelo pula.
- Metal do Tripo sai manchado: refaça no Blender ou no material.
- Cabelo e pano são malha à parte, para não esticar as costas.
- Fogo é simulação do Blender (`art/props/fire.py`), não ruído em shader.
- Cenário: sem pilares e colunas novos.

Para animar à mão ou revisar um clipe, use a skill `keyframe-coach`. As respostas das duas perguntas dela já são: destino **Godot**, estilo **realista com peso de action RPG**, no lugar (sem root motion).

## Conferir

`tools/moves_film.gd` (antes e depois), `art/pose_sheet.py` (quadro a quadro) e a skill `crownfall-testar-e-mostrar`.
