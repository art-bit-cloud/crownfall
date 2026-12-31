# Riok

Situação em 31/12/2026: **visual, movimentos e as quatro habilidades aprovados pelo dono (não mexer no tamanho nem no aro). Classe jogável, suporte agressivo, já na escolha de classe, só na branch `riok`; não juntar ao `main` sem pedido.**

- **Pedido do dono:** personagem exatamente igual à imagem de referência dele. Ele declarou em 31/12/2026 que tem autorização para usar a arte. A referência não está no repositório; guardar a autorização por escrito antes de publicar.
- **Esboço:** `docs/estudos/esbocos/riok.png`, Meshy, Nano Banana 3, feito a partir da referência, 4 créditos. As pernas e o fim da saia não aparecem na referência e foram completados.
- **Visual:** pele cinza clara, rosto de caveira com presas, olhos vermelhos, chifres, cabelo cinza comprido, aro dourado, cinto com crânio de dragão, saia preta de placas. Oito braços: dois caídos, dois em oração, quatro escuros erguidos atrás, com linhas douradas e azuis.

## Custo do 3D (esqueleto e movimentos do Meshy não foram precisos: 72 créditos no total)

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

## Jeito de jogar (o dono mandou fazer em 31/12/2026)

O Lutador já é "suporte agressivo" (quebra o chão, dá Força) e a Sineira cura. O Riok precisa ser outra coisa: **ele empresta os próprios braços.** Os quatro braços escuros saem das costas dele e lutam junto com os aliados; sozinho, lutam ao lado dele. As duas mãos em oração só se abrem na suprema.

- **Q, Mão Emprestada:** um braço escuro vai para as costas do aliado (sozinho, fica com o Riok) e repete parte de cada golpe dele por alguns segundos. O braço some do corpo do Riok enquanto está fora.
- **E, Arrancar:** os braços agarram um inimigo de longe, puxam e arrancam a guarda dele. Abre Brecha, e o que foi arrancado vira Escudo para o grupo.
- **F, Dízimo:** marca um inimigo. Enquanto a marca dura, quem bate nele recupera um pouco de vida, no teto de Cura que já existe.
- **R, Oito Mãos:** ele para de rezar, o aro acende e oito mãos gigantes esmagam a área. Fecha a Brecha de todos os atingidos. Por alguns segundos, uma mão segura o aliado que ia cair, uma vez cada (sozinho, vale para ele).

Cada braço extra já é peça separada no modelo, o que permite soltá-lo do corpo.

## Parado dentro do jogo (feito em 31/12/2026, sem crédito; à espera do dono)

- Modelo no jogo: `assets/models/riok.glb`. Ainda não é classe: só as ferramentas de teste o usam.
- Fotos parado: `tools/film.sh -- riok_look`. Resultado: `docs/estudos/esbocos/riok_jogo_*.jpg`.
- A ponta dos chifres fica na altura do elmo do Guerreiro (1,90 m), então o rosto fica mais baixo que o dele. Aumentar é só escala.
- O aro aparece amarelo liso, sem cara de ouro: falta um material melhor. O corpo ainda usa o material simples do modelo; falta a linha dele em `character_paint.gd`.
- A pasta `rpg-acao-riok` está completa, importada e com o `main` de 31/12.

## Movimentos

- O dono reprovou a primeira versão, que usava os golpes do Lutador com os braços por cima. **Só andar, correr e ficar parado podem ter base emprestada.** Golpes, esquiva e habilidades são dele, em `art/riok_own.py` (tabela `OWN`): o corpo dá o peso e os braços escuros batem.
- Golpes: Lança (um braço de cima estica), Foice (um de baixo varre), Palmas (os dois de cima se fecham) e Martelo (os quatro no chão). Esquiva: os braços escuros se apoiam no chão e jogam o corpo.
- O corpo ao levar dano, ao cair e ao sacar ainda é emprestado; os braços extras não.
- `art/riok_moves.py` monta `assets/models/riok.glb` inteiro: `blender -b --factory-startup --python art/riok_moves.py -- <pasta das fotos> [movimento ...]`. Com nomes de movimentos, só tira as fotos e não salva.
- Ossos: os das classes, mais três em cada um dos seis braços extras (`high_r_upper`, `_fore`, `_hand`...), `halo` e 12 tiras de saia. Cada braço extra é malha separada, para poder sair do corpo.

## Classe e habilidades (feitas em 31/12/2026, sem crédito)

| | Alcance | Espera | O que faz, em números de partida |
|---|---|---|---|
| Q Mão Emprestada | 14 m | 16 s | A mão repete 35% de cada golpe do aliado |
| E Arrancar | 11 m | 11 s | 170% de dano, abre Brecha, dá o Escudo padrão ao grupo |
| F Dízimo | 13 m | 15 s | Dura 8 s; 2% da vida por golpe no marcado, com teto de 30% a cada 20 s |
| R Oito Mãos | 6 m de raio | 60 s | 420% de dano, fecha Brecha, segura cada aliado uma vez e devolve 10% da vida |

- Dados: `data/classes/riok.tres` e `data/attacks/riok_*.tres`. Habilidades: `scenes/player/riok/`. `RiokArm` é um braço solto; `RiokRite` tira o braço do corpo e o devolve no fim.
- Sons: `tools/make_riok_sounds.py`, com o motor de som do claude-motion (MIT), que fica fora deste projeto: `python tools/make_riok_sounds.py <pasta do claude-motion>`.
- Ícones e retrato: `tools/film.sh -- riok_pictures`.
- Jogar: `tools/jogar_riok.ps1` (sala de teste) ou `tools/jogar_riok.ps1 -jogo` (jogo inteiro, progresso à parte). Filmar: `tools/film.sh --write-movie build/riok.avi -- riok_play`. Testes: `tests/test_riok.gd`.
- Na escolha de classe (`Session.CLASSES`, a última). Aparências: Penitente (como ele é), Abismo (azul) e Brasa Santa (vermelha), que tingem só a saia e os braços escuros. Veste o chapéu, as asas e os punhos do prêmio dos magos. Ver tudo: `tools/film.sh -- riok_wear`.
- Bateria completa em 31/12: 433 de 434; a única falha (o Dízimo não estava marcado para acertar quem voa) foi corrigida e os grupos ligados a ela passaram.
- **Falta:** ver em jogo longo o equilíbrio e o peso no desempenho, e juntar ao `main`, quando ele pedir.
