# Peças do Tripo para o pântano do Vharog

Situação: **geradas e colocadas no pântano em 29/12/2026**, com o sim do dono, uma tentativa cada. Texto para modelo HD v3.1, com textura padrão (2K), sem esqueleto, limite de 24 mil faces. A ferramenta não mostra o preço nem o saldo: conferir no painel do Tripo. Refazer uma peça precisa de outro sim.

Final de todos os pedidos: `stylized dark fantasy game prop, hand painted look, muted olive and brown colors, wet old materials, single object, no ground, no base`

| Arquivo em `art/tripo/` | Para que serve | Pedido |
|---|---|---|
| `swamp_hut_v1.glb` | Cabanas ao longe, com janela acesa: tem gente vivendo ali | `crooked wooden hut on tall stilts, sagging thatched roof with moss, small round window, short ladder, hanging fishing nets` |
| `swamp_willow_v1.glb` | Árvore com copa, para as árvores não serem todas iguais | `ancient weeping swamp willow, twisted trunk with exposed roots, drooping canopy of long hanging leaves in thick clumps` |
| `swamp_tower_v1.glb` | Segundo marco no horizonte, atrás do jogador | `sunken leaning gothic bell tower, half collapsed, broken roof with an exposed bronze bell, vines and moss` |
| `swamp_shrine_v1.glb` | Santuário na borda da arena | `small stone shrine with a carved toad face, open mouth used as an altar, melted candles, moss and roots` |
| `swamp_fungus_v1.glb` | Cogumelos altos, cor e escala | `cluster of tall swamp mushrooms of different heights, wide drooping caps with gills, pale stems` |
| `swamp_arch_v1.glb` | Arco de raízes, dá vontade de passar para o outro lado | `natural archway made of two huge intertwined tree roots, hanging moss, a few small lanterns tied to it` |

Onde estão: cabanas (`HUTS`, com janela acesa), torre (`TOWER`), arco (`ARCH_AT`, sobre a passarela da frente) e salgueiros (um terço das árvores de `_make_woods`) em `scenes/lab/vharog_marsh.gd`; santuário e cogumelos em `PIECES` de `scenes/lab/vharog_swamp.gd`. Medidas e faces em `art/vharog/swamp.py`.
