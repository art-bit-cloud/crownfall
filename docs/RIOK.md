# Riok

Situação em 31/12/2026: **esboço aprovado pelo dono; modelo 3D montado e parado, à espera do ok dele.** Sem esqueleto nem movimento, já visto parado dentro do jogo. **Decidido pelo dono em 31/12: classe jogável, suporte agressivo.**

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

## Jeito de jogar (proposta de 31/12/2026, sem decisão)

O Lutador já é "suporte agressivo" (quebra o chão, dá Força) e a Sineira cura. O Riok precisa ser outra coisa: **ele empresta os próprios braços.** Os quatro braços escuros saem das costas dele e lutam junto com os aliados; sozinho, lutam ao lado dele. As duas mãos em oração só se abrem na suprema.

- **Q, Mão Emprestada:** um braço escuro vai para as costas do aliado (sozinho, fica com o Riok) e repete parte de cada golpe dele por alguns segundos. O braço some do corpo do Riok enquanto está fora.
- **E, Arrancar:** os braços agarram um inimigo de longe, puxam e arrancam a guarda dele. Abre Brecha, e o que foi arrancado vira Escudo para o grupo.
- **F, Dízimo:** marca um inimigo. Enquanto a marca dura, quem bate nele recupera um pouco de vida, no teto de Cura que já existe.
- **R, Oito Mãos:** ele para de rezar, o aro acende e oito mãos gigantes esmagam a área. Fecha a Brecha de todos os atingidos. Por alguns segundos, uma mão segura o aliado que ia cair, uma vez cada (sozinho, vale para ele).

Números só depois do ok. Cada braço extra já é peça separada no modelo, o que permite soltá-lo do corpo.

## Parado dentro do jogo (feito em 31/12/2026, sem crédito; à espera do dono)

- Modelo no jogo: `assets/models/riok.glb`, cópia de `art/meshy/riok_v1.glb`. É só uma figura: sem ossos, movimentos nem classe, e nenhuma cena do jogo o usa.
- Andar em volta dele no Sky Lobby: `tools/jogar_riok.ps1`. Fotos: `tools/film.sh -- riok_look`. Resultado: `docs/estudos/esbocos/riok_jogo_*.jpg`.
- A ponta dos chifres fica na altura do elmo do Guerreiro (1,90 m), então o rosto fica mais baixo que o dele. Aumentar é só escala.
- O aro aparece amarelo liso, sem cara de ouro: falta um material melhor. O corpo ainda usa o material simples do modelo; falta a linha dele em `character_paint.gd`.
- A pasta `rpg-acao-riok` está completa, importada e com o `main` de 31/12.
