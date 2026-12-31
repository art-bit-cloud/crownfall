# Riok

Situação em 31/12/2026: **esboço aprovado pelo dono; modelo 3D montado e parado, à espera do ok dele.** Sem esqueleto nem movimento, e ainda não entrou no Godot. Falta decidir: chefe ou classe jogável (recomendado: chefe).

- **Pedido do dono:** personagem exatamente igual à imagem de referência dele. Ele declarou em 31/12/2026 que tem autorização para usar a arte. A referência não está no repositório; guardar a autorização por escrito antes de publicar.
- **Esboço:** `docs/estudos/esbocos/riok.png`, Meshy, Nano Banana 3, feito a partir da referência, 4 créditos. As pernas e o fim da saia não aparecem na referência e foram completados.
- **Visual:** pele cinza clara, rosto de caveira com presas, olhos vermelhos, chifres, cabelo cinza comprido, aro dourado, cinto com crânio de dragão, saia preta de placas. Oito braços: dois caídos, dois em oração, quatro escuros erguidos atrás, com linhas douradas e azuis.

## Custo do 3D (falta autorizar: esqueleto e movimentos, 18)

O esqueleto pronto do Meshy tem dois braços. Gerar o corpo com os dois braços caídos e, à parte, os braços extras; prender e animar os seis no Blender. O aro é peça separada, feita no Blender, sem crédito.

| Item | Créditos |
|---|---:|
| Imagem do corpo só com dois braços | 4 |
| Imagem dos braços extras | 4 |
| Modelo do corpo | 30 |
| Modelo dos braços extras | 30 |
| Conferência e esqueleto | 6 |
| Quatro movimentos | 12 |
| **Total, sem refazer nada** | **86** |

## Modelo parado (feito, 68 créditos)

- `art/meshy/riok_body_v1.glb` e `riok_arms_v1.glb`: como vieram do Meshy (7.5, textura 2K), 30 mil triângulos cada. Imagens usadas: `riok_corpo.png` e `riok_bracos.png`.
- `art/meshy/riok_v1.glb`: montado, cerca de 62 mil triângulos. Refazer: `blender -b --factory-startup --python art/riok.py -- art/meshy/riok_v1.glb`.
- `art/riok.py` dobra cada braço por ombro, cotovelo, pulso e ponta (tabela `ARMS`). Também cria os grupos de peso `<braço>_upper`, `_fore` e `_hand`, prontos para os ossos; eles só existem ao rodar o script, porque o `.glb` parado não os guarda.
- O aro é peça à parte e não custou crédito. A cor dos braços em oração é ajustada no script (`Riok_ArmsPale`).
- Fotos: `docs/estudos/esbocos/riok_3d.jpg` e `riok_3d_perto.jpg`.
- Próximo: conferir se o esqueleto do Meshy aceita `riok_body_v1.glb` (a saia comprida cobre as pernas), somar os 18 ossos dos braços e animar no Blender.
