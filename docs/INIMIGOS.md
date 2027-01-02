# Inimigos: modelos melhores e variedade por área

Pedido do dono em 02/01/2027. **Os cinco desenhos foram gerados no Meshy (45 créditos, autorizados pelo dono) e aprovados por ele em 02/01: `docs/estudos/inimigos/prancha.jpg`. Modelos: começa pelo Zumbi.** Os nomes novos são sugestão.

## 1. Como está hoje

Os dez bandos do mundo aberto repetem os mesmos três corpos (Ossada Ladra, Zumbi e Lança-Brasa), do portão até o fundo do vale. O Zumbi é o modelo mais fraco. O Inquisidor ainda usa o corpo do Capataz. `scripts/world_areas.gd` só conhece uma área.

## 2. As cinco áreas do vale

Cada área tem um tema, um inimigo que só existe nela e um bando com a cara dela.

| Área | Onde | Quem vive nela | Novo |
|---|---|---|---|
| Campo dos Caídos | Da entrada até z 620 | Soldados mortos na tomada do castelo: Ossada, Zumbi | Zumbi refeito; Porta-Estandarte |
| Mata Fechada | z 620 a 780 | Gente que a mata engoliu, lobos e javalis | Cepo |
| Terras da Cera | Igreja, ruína e passagem do Bispo, z 780 a 880 | Devotos do Bispo, Lança-Brasa | Penitente; Inquisidor com corpo próprio |
| Encostas | Dos dois lados, a mais de 180 m do meio | Ciclope, Minotauro | Besteira |
| Fundo do Vale | Depois de z 880 | Guardião, Devorador, Correntes | Misturas mais duras |

Circo, pântano (capítulo V) e guerra (capítulo VI) ganham os seus quando a vez deles chegar.

## 3. Corpos novos, com crédito

| # | Inimigo | Desenho | O que faz de diferente |
|---|---|---|---|
| 1 | Zumbi refeito | Soldado de Midland morto há semanas: cota rasgada, elmo amassado, uma flecha no peito | Os golpes de hoje; só o corpo muda |
| 2 | Inquisidor | Alto e magro, batina negra com ferro, máscara lisa de cera, gaiola de velas nas costas | A luta de hoje, com corpo próprio |
| 3 | Cepo | Lenhador tomado por raiz: um braço virou tronco, e o machado ficou preso nele | Lento. O braço bate no chão e a raiz sai adiante, em linha |
| 4 | Penitente | Devoto curvado, capuz de cera, velas acesas crescendo nas costas | Ao cair, derrete numa poça quente. Apagar as velas antes evita a poça |
| 5 | Besteira | Caçadora de máscara de corvo, capa de penas, besta pesada | Atira de longe e recua. Perto, luta mal |

Custo no Meshy, pela tabela de 02/01: esboço 9, modelo com textura 20, conferência 1, esqueleto 5. **São 35 por inimigo, 175 pelos cinco; saldo de 225.** Sobram 50 para refazer o que não agradar. Os movimentos saem da nossa biblioteca, sem crédito. O braço do Cepo pode recusar o esqueleto pronto; aí ele é feito no Blender.

## 4. Variedade sem crédito

- **Porta-Estandarte:** a Ossada com estandarte nas costas e lança. Com ele de pé, o bando bate mais forte: é para derrubar primeiro.
- **Peças e tamanho:** Ossada e Zumbi com três conjuntos cada (elmo, escudo, ombreira, capuz) e altura um pouco diferente, sorteados, para não haver dois iguais lado a lado.
- **Marca da área:** musgo e raiz na mata, cera nas Terras da Cera, cinza no fundo.

## 5. Ordem

1. Esboços dos cinco (45 créditos). O dono aprova, troca ou reprova cada um.
2. Variedade sem crédito e as cinco áreas no código.
3. Um modelo por vez: gerar, montar, ver no jogo e só então o próximo. O Zumbi primeiro, porque é quem mais aparece.
4. Cada inimigo entra no ensaio (`rehearsal.gd`), para não travar, e o peso é medido com o bando cheio.

Cuidado: nada de peça atravessando outra. Material e luz dos inimigos atuais já foram aprovados: não mudar.

## 6. Desenhos no Meshy (servem de entrada para o modelo)

| Inimigo | Tarefa |
|---|---|
| Zumbi | 01a2d6e2-4c25-7776-9688-8a18970c4042 |
| Inquisidor | 01a2d6e2-53f0-7070-a13c-dca1ff09515d |
| Cepo | 01a2d6e2-5b63-73e4-aa0a-8a094cfd0250 |
| Penitente | 01a2d6e2-64a6-7133-a6db-4f7483915142 |
| Besteira | 01a2d6e2-6d67-760e-a4a7-7f46f0c7ff48 |

## 7. Zumbi soldado: como ficou (02/01, branch `inimigos`, aprovado pelo dono)

- Modelo do Meshy (20 créditos; tarefa 01a2d6ea-09e5-70b4-98c2-cc59f275d643), em `art/meshy/zombie_v2.glb`. **Não precisou de esqueleto nem conferência pagos:** `art/make_models.py -- zombie_v2` põe o corpo no nosso esqueleto, com os movimentos que o Zumbi já tinha. Os outros quatro devem custar os mesmos 20.
- Vida, dano, golpes e alcance não mudaram. Ao refazer, devolva `art/tripo/zombie_paths.json` com o Git: os números do jogo saíram do corpo antigo, e a diferença é de até 2,5 cm.
- `"skirt"` e `"stiff"`, nas medidas do corpo, prendem a saia de malha e as flechas; servem aos próximos.
- Material: `zombie_v2_` em `character_paint.gd`, o das armaduras.
- O corpo antigo (`zombie.glb`) ficou guardado, sem uso no jogo.
- Fotos de qualquer inimigo, com o corpo antigo ao lado: `tools/small.sh -s res://tools/play.gd -- foe_look zombie zombie.glb`.

## 8. Inquisidor, Penitente, Cepo e Besteira: como ficaram (02/01, branch `inimigos`, à espera do dono)

| Inimigo | Tarefa do modelo no Meshy | Vida | Luta |
|---|---|---|---|
| Inquisidor | 01a2d6fe-6c88-7612-9df3-2884d47bcec1 | 2200 | Os mesmos números de antes, com corpo e golpes próprios: dois de mão e a queda de punhos no lugar marcado |
| Penitente | 01a2d6fe-7806-7298-907d-dc45c0a15841 | 680 | Garra, pancada e cera quente cuspida, que deixa uma poça pequena. Ao cair, derrete numa poça grande. Habilidade ou golpe pesado apaga as velas: sem cera e sem poça |
| Cepo | 01a2d6fe-86cb-7065-8418-ea3152d19ef4 | 1250 | Lento. O tronco bate no chão e a raiz corre 8 m em linha: passo para o lado evita. De perto, varrida e pisão |
| Besteira | 01a2d6fe-8087-73f4-8531-05bf76d9b811 | 330 | Atira de até 15 m, arma a corda de novo por 1,5 s (a hora de correr até ela), anda para trás e rola para longe. De perto, só uma coronhada fraca |

- Custaram 20 créditos cada, 80 no total. Esqueleto e movimentos são nossos: `art/valley.py` (medidas, poses e golpes), e `art/paths.py` grava o deslocamento nos golpes. Sem Python no PC, rode `blender -b --python art/paths.py`.
- `art/generated_model.py` ganhou: medidas separadas para o lado esquerdo (`left`), corpo curvado que se ergue (`lift`) e corte do que veio colado entre o braço e o corpo (`parted`).
- Códigos: `scenes/enemies/penitent`, `stump`, `crossbow`. O Inquisidor usa o `enemy.gd` comum.
- Onde vivem: um bando novo na Mata Fechada, 11 no total, e os quatro dentro dos bandos que já existiam. Nenhum perto da entrada. As Encostas do leste ficaram sem bando: são platôs aonde não se chega a pé, ou têm árvores no meio (o teste `test_world` confere). Os Penitentes também estão na igreja, nas velas e com o Inquisidor.
- Jogar contra eles: `tools/jogar_inimigos.ps1`. Fotos e peso: `tools/small.sh -s res://tools/play.gd -- foe_fight --film`. Testes: `valley_foes`.
- Falta do plano: Porta-Estandarte, variações de tamanho e peça da Ossada e do Zumbi, marcas de cada área no cenário.
