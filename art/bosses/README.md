# Dois chefes novos (29/12/2026, pedido do dono)

Bispo de cera e duelista de espelhos, a partir dos esboços dele (`ref/*_sketch.png`). Sem nome, golpes, lugar nem prêmio: falta ele decidir. Sem esqueleto e sem animação ainda; ele aprova os modelos antes.

- Tripo HD v3.5, 4K, PBR, `delight`, 200 mil faces (armas 100 mil): `wax_bishop_v1`, `mirror_duelist_v1`, `boss_weapons_v1` (cajado e florete num pedido só) em `art/tripo/`. Uma geração cada, mais um pedido de vistas do bispo.
- Modelos no Tripo: bispo 01a2c061-f15a-7f23-8d35-e074f98303e3, duelista 01a2c05c-b0f0-77f4-9e7b-9c617b52736c, armas 01a2c05c-4243-7e87-ab30-d3ecc57d69f4.
- `ref/`: imagens enviadas. As chamas foram apagadas do desenho: são efeito no Godot.
- `bishop_surface.py` e `duelist_surface.py` refazem metal e rugosidade (o Tripo devolveu manchado) e gravam `*_surfaced.glb`. O da duelista já separa saia, gola e metal, o que serve para os ossos da saia.
- Frente do modelo: +X no arquivo. O bispo foi desenhado meio virado: a cabeça sai para o lado esquerdo dele.
- Falta: reduzir faces, soltar o sino do cajado, endireitar a vela torta da direita da mitra, esqueleto, ossos de pano, animação, Godot.
