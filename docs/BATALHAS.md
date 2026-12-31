# Batalhas espontâneas no mundo aberto (branch `batalhas`, saiu de `animais` f7b5719)

**Pedido do dono (30/12/2026):** batalhas acontecendo sozinhas pelo mundo, com dragões, magos, Ciclopes e outros. O dragão voa, mergulha e pousa; no ar não precisa ser acertável com espada, fica para magos e ataques de longe.

**Ver:** `godot --path . -- --mundo --batalha` (a primeira batalha começa logo; siga o X vermelho do minimapa). Sem `--batalha`, a primeira vem entre 40 e 70 s.

## O que está pronto
- `scenes/areas/world/battles.gd`: uma batalha por vez, em oito clareiras. Longe (mais de 92 m) é só conta (`scripts/battle_sum.gd`); perto, ganha corpos, um por tick. Além de 122 m volta a ser conta, com a mesma vida.
- `enemy.gd`: `side` (lado), `rival` (alvo) e `fight()`. Com `side` 0 tudo é como na caçada. `Hit.source` diz quem bateu; vazio é o jogador.
- Bater em alguém faz ele virar contra você por 5 s; no máximo dois ao mesmo tempo. Quem vence fica parado e só ataca se você chegar perto.
- Prêmio: só a parte da vida que o jogador tirou. Assistir não paga nada. Nunca item.
- `scripts/ways.gd`: a busca de caminho olha só os pedaços próximos e faz no máximo duas buscas por tick.
- Seis lutas: 2 Minotauros contra 3 esqueletos e 2 zumbis; 1 Minotauro contra 3 esqueletos; 3 zumbis contra 3 esqueletos; Ciclope contra 3 magos; 3 magos contra 2 Minotauros e 1 zumbi; Ciclope contra 2 Minotauros. O equilíbrio está em `SIDES` e `HARM`.

## Mago da Fumaça (`scenes/enemies/mage/`)
Bem branco, de chapéu, cachimbo sempre aceso. Bola de fumaça com brasa, anel que prende os pés, baforada que cega quem está contra ele, e some numa nuvem quando alguém chega perto.
- **É amigo do herói** (pedido do dono, 30/12): `befriend()` tira o mago do grupo `enemies` e põe o corpo na camada `friend_hurtbox`. Golpe, habilidade e mira do herói nunca o encontram, e ele nunca fere o herói. Quem luta contra ele acerta normalmente.
- Fim da luta (`mage_farewell.gd`): um agradece, cada um manda uma brasa de XP, e depois eles se juntam e somem na mesma fumaça. O XP é metade do que valem os inimigos daquela luta, e **só para quem ajudou** (acertou algum inimigo). Quem só assistiu não ganha nada, como nas outras lutas.
- Com `side` 0 (arena de teste, letra `f`) ele ainda é inimigo, só para teste.

## Ciclope (`scenes/enemies/cyclops/`)
3,26 m, raio 0,7. Soco, tapa de costas, dois punhos no chão, pisão, e arranca uma pedra e joga onde marcou. Um golpe forte quebra a pedra na mão dele. Arena de teste: letra `c`.

## Medido (RTX 5070, 1080p, 30/12/2026)
Com o mapa leve do `mundo-aberto`, já junto nesta branch:

| | Sem batalha | Ciclope contra 3 magos |
|---|---|---|
| Quadro do meio | 7,2 ms | 7,8 ms |
| 95% dos quadros | 8,7 ms | 9,6 ms |

- Antes do mapa leve: 11,0 ms sem batalha e 11,1 ms com 7 lutadores.
- Pior quadro da primeira luta com magos e Ciclope: 50 ms na primeira vez que o jogo abriu com ela, 23 ms na segunda. Luta seguinte: 14 ms.
- Quem ganha, medido: Ciclope 3 x 3 magos (força 2,0); 3 magos 6 x 4 Minotauros e zumbi (1,2); Ciclope 3 x 3 dois Minotauros (0,68). Três magos prendem tanto com os anéis que a força quase não muda o resultado: para equilibrar, mude quem está do outro lado.
- As oito clareiras conferidas no mapa leve: tronco mais próximo entre 9,8 e 18,5 m.
- Primeira batalha travava 431 ms; com o ensaio no começo (`_rehearse`), pior quadro de 22 a 35 ms.
- Busca de caminho: de 2,4 ms para 0,2 a 0,4 ms.
- **O pesado é o próprio mundo aberto:** 5,7 milhões de triângulos sem ninguém. Num PC fraco isso vem antes das batalhas. Não medido em PC fraco.

## Os dois testes que falhavam no mundo aberto
Os testes é que estavam errados, não o mapa: um pedia caminho em pedaços já descarregados e atravessava a porta da ruína achando que era muro; o outro comparava triângulos com altura suave. O caminho dos inimigos já funcionava.

## O que os cinco estudos recomendam para o que falta
**Gigantes:** se o raio do corpo passar de 0,75 m, precisa de um segundo mapa de caminhos.

**Dragão** (combinar com o pedido dos dragões, para não fazer dois):
- Voa por curvas, sem física nem navegação. Rondar a 7 m de altura, rasante com fogo a 2,5 m, pousar por 8 a 10 s.
- Espada só acerta no pouso. No ar: Necromante (alcance precisa crescer), Pedrada do Lutador e Colheita do Ceifador.
- A câmera hoje só vê 15° acima do horizonte: precisa abrir com alvo voador.
- O Tripo não tem nenhum movimento pronto de voo: as asas são feitas à mão no Blender. É o maior risco. Sugestão: duas pernas e asas no lugar dos braços.
- Fogo: faixa no chão conferida 10 vezes por segundo, um emissor, uma luz sem sombra.

**Teto dos modelos:** mago 15 a 18 mil triângulos, Ciclope 20 a 25 mil, dragão 35 a 45 mil. Um material cada, mais um de brilho.

**Ainda por fazer em desempenho:** contorno e animação mais simples além de 28 m; animais, grupo e batalha juntos podem somar 19 corpos, acima dos 12 do GDD.
