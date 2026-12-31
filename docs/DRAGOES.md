# Dragões do mundo aberto (branch `claude/dragoes-64c15e`, com toda a `batalhas` 6c3ddad dentro)

**Pedidos do dono (30/12/2026):** criar dragões no mundo aberto; nas batalhas espontâneas, o dragão voa, mergulha e pousa, e no ar não precisa ser acertável com espada. À noite: começar o projeto e unir os dois.

**Um dragão só, para os dois pedidos.** As ideias abaixo são propostas do Claude, não decisões do dono. Nomes provisórios.

## O que está pronto (30/12/2026): Dragão das Cinzas com corpo do Tripo
- **Corpo:** um único pedido ao Tripo (`art/tripo/ash_dragon_v1.glb`, tarefa 01a2c97e, modelo v3.1, com textura). Veio em pé e com a cauda torta; `art/dragon.py` põe na pose de voo, aumenta as asas em 45% e prende ao nosso esqueleto. A segunda tentativa autorizada não foi usada.
- **Movimentos:** 18, escritos em `art/dragon.py` (`sheet` desenha as poses em `build/dragon`). Recuo antes de saltar, morder, soprar e bater as asas; pescoço, cauda e pontas das asas atrasam em cadeia (`LATE`).
- **Corpo vivo no jogo:** `scenes/enemies/dragon/dragon_body.gd`. Cauda, pescoço e asas balançam depois de curva, freada e pancada. As patas ficam presas onde pisam, na altura do terreno, e o quadril baixa para elas alcançarem. Cada passo tem som, poeira e tremor leve; o pouso tem tremor e som no toque.
- **Luta:** `scenes/enemies/dragon/dragon.gd` (ronda, rasante, pouso, chão, decolagem, queda) e `dragon_fire.gd` (jato, chão que queima, uma luz). O fogo segue uma linha escolhida no começo do rasante: quem sai dela não se queima. O aviso é o peito aceso.
- **Queda:** 10% da vida perdida no ar, ou um golpe pesado, derruba. A pedra do Ciclope acerta em voo.
- **Nas batalhas:** contra 3 magos (força 3,1) e contra 1 Ciclope (1,85), no fim de `SIDES`, em `battles.gd`.
- **Equilíbrio, lutas simuladas:** contra magos, com 2,8 os magos ganham 4 de 6 e com 3,4 o dragão ganha 4 de 6. Contra o Ciclope, que agora antecipa o voo e o derruba de 4 a 5 vezes por luta: com 1,6 o Ciclope ganha 8 de 8, com 2,0 o dragão ganha 5 de 8, com 2,5 ganha 8 de 8. Os valores escolhidos ficam entre esses e não foram simulados.
- **Ver:** `tools/play.gd -- battles_film --mundo kind=6` (magos) ou `kind=7` (Ciclope); `watch=900` filma só a luta; `near` leva a câmera junto do dragão. Arena de teste: letra `a`. Testes: `test_dragon`.

## Junção na branch `dragao-na-caca` (conferida em 30/12/2026)
Caça aos Reis, batalhas, animais ligados e dragão juntos. Importação limpa; `dragon`, `battles`, `animals`, `world`, `throne` e `hall` sem falha.
- **Consertado:** `FirstKing.fight()` batia com `Enemy.fight()` e o jogo não abria; agora é `begin_fight()`.
- **Consertado:** duas clareiras de batalha ficavam em cima ou a 20 m de bandos. Bando nenhum fica a menos de 34 m de uma batalha (`Herds.NOISY`); volta quando ela acaba.

**Desempenho** (RTX 5070, 1080p, sem outro programa na placa, tempo de cada quadro):

| | Meio | 95% dos quadros | Pior |
|---|---|---|---|
| Sem ninguém | 8,0 ms | 8,5 ms | 9,3 ms |
| 8 animais | 8,2 ms | 9,2 ms | 10,1 ms |
| 8 animais, dragão contra 3 magos | 8,2 ms | 9,9 ms | 13,1 ms |
| 8 animais, dragão contra Ciclope | 8,4 ms | 9,7 ms | 14,6 ms |
| Ciclope contra 3 magos, sem animais | 8,2 ms | 9,2 ms | 37,2 ms |

- Antes, em `docs/BATALHAS.md`, Ciclope contra 3 magos dava 7,8 ms, e sem ninguém 7,2 ms. A mesma luta subiu 0,4 ms, e o mapa vazio 0,8 ms: a diferença já existe sem dragão nem animais. Causa não procurada.
- Tudo junto custa até 0,4 ms a mais que o mapa vazio. São cerca de 120 quadros por segundo.
- Os 37,2 ms são um tranco só, na primeira luta do primeiro teste. Não medido em PC fraco.
- Jogar em janela pequena: `tools/jogar_dragao.ps1` (abre com `-- --mundo --dragao`: toda batalha tem o dragão, a primeira logo; siga o X vermelho).
- Medir de novo: `battles_film --mundo kind=6 herds measure` (dragão e magos) ou `kind=7` (Ciclope), com as opções escritas no começo de `tools/battles_film.gd`.

**Falta:** sons próprios (hoje são emprestados); equilíbrio com o corpo final; o dono jogar.

## Câmera e habilidades contra ele no ar (31/12/2026, branch `dragao-no-ar`)
- **Câmera, com a mira travada em quem voa** (`camera_rig.gd`, constantes `SKY_`): desce, afasta até 7,5 m, a lente sobe só o necessário e abre até 21 graus quando ele passa por cima. Só gira quando ele sai 14 graus do meio, para não rodar junto com a ronda. Volta sozinha quando ele pousa ou cai.
- **Sem trava:** com ele por perto, dá para olhar até 30 graus mais para cima.
- **Quem voa** é `Enemy.is_over(de_onde)`; hoje só o dragão, com os pés a mais de 2,4 m. Golpe com `reaches_sky` procura quem voa; os outros o ignoram. Quem voa conta como 3 m mais perto (`SKY_GIVES`), porque ronda sem parar.
- **Sobem até ele:** almas e golpes do Necromante e o Rei Enterrado; Pedrada (Lutador); Meia-Lua e a segunda parte dela (Ninja, que corta de longe e fica no chão); Gancho, Colheita e Possessão (Ceifador); Badalada (Sineira).
- **Não sobem:** Guerreiro e Algoz não têm golpe de longe; esperam o rasante passar e o pouso.
- Testes: `test_sky`. Fotos: `tools/film.sh -- sky_look --mundo class=4 skill=3`.

## As ideias

### 1. Dragão das Cinzas (recomendado, para começar)
- **Aparência:** negro como carvão apagado, chifres dourados gastos, asas rasgadas. O peito e a garganta acendem por dentro antes do fogo: esse é o aviso, sem marca no chão.
- **Onde vive:** no céu das clareiras. Chega quando há batalha.
- **Luta:** ronda no alto, passa rasante deixando uma linha de fogo, pousa, morde, abre as asas para empurrar, sopra fogo e levanta voo.
- **Ideia própria:** quem o fere bastante no ar o derruba. Ele cai, treme o chão e fica alguns segundos aberto para a espada.
- **Prêmio:** experiência, ouro e orbes, pela parte que o jogador tirou, como nas outras batalhas. Item continua só de chefe.

### 2. Vigia da Ruína
- **Aparência:** pálido, cego, magro, com correntes velhas presas no corpo e asas atrofiadas.
- **Onde vive:** enrolado na ruína.
- **Luta:** não voa: escala, salta e plana. Caça pelo som: correr e bater o atraem; andar devagar passa despercebido.
- **Prêmio:** guarda o baú da ruína.

### 3. Serpente do Vau
- **Aparência:** longa, sem asas, escama molhada verde-escura e barbatanas.
- **Onde vive:** no riacho, perto do vau.
- **Luta:** só o dorso aparece na água; sobe, cospe névoa que esconde tudo e puxa para a água.
- **Vantagem:** sem asas nem voo, é a mais simples de animar. **Porém** o riacho é raso: precisa de um trecho fundo.

## O que é difícil e como resolver

| Dificuldade | Solução |
|---|---|
| Não existe voo pronto no Tripo | Movimentos feitos por nós em `art/dragon.py`, com esqueleto próprio. Custo zero |
| Asas que dobram | Duas pernas, e as asas no lugar dos braços: menos ossos e mais natural no chão |
| Tamanho entre os pinheiros | Voa num círculo curto dentro da clareira e acima dela; pousa só no meio |
| Câmera olha para baixo | Falta: abrir a visão com alvo voador. Só depois de ver o dragão na luta |
| Caminho dos inimigos | Voo por curvas, sem busca de caminho. No chão quase não anda: vira o corpo |
| Quem luta de perto não alcança | Só magos e o Ciclope o enfrentam no ar; os outros esperam ele descer |

## O que seria pedido ao Tripo (nada gasto ainda)

Só para o Dragão das Cinzas. O conector não mostra preço nem saldo; os valores são de tabelas públicas que não batem entre si.

| Pedido | Créditos, estimativa |
|---|---:|
| Corpo do dragão, com asas abertas e boca entreaberta, com textura | 30 a 55 |
| Segunda tentativa, se a primeira sair ruim | 30 a 55 |
| Ajuste de textura, só se precisar | 10 a 20 |
| **Total** | **30 a 130** |

- **Não pedir:** esqueleto nem movimentos. O Tripo não tem voo pronto (lista de aves vazia; quatro patas só tem o andar).
- **Sem crédito nenhum:** o corpo provisório de `art/dragon.py` já luta no jogo. O visual fica simples.
