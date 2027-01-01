# Movimentação dos personagens: auditoria (Etapa 0)

31/12/2026, branch `feature/advanced-locomotion`, sobre o `main` de c52202b2. Nada do jogo foi mudado. Guerreiro como referência.

## Resumo

1. **O problema principal é a programação das passagens, não os ciclos de andar e correr.** O pé dos ciclos acompanha o chão. O que quebra é tudo que fica entre eles: arrancar, parar, virar e girar parado.
2. **Não existe AnimationTree, BlendSpace, máquina de estados de animação nem root motion no jogo.** Um `AnimationPlayer` toca um movimento por vez, com passagem de 0,12 a 0,18 s.
3. **A virada não tem movimento de pernas próprio.** O corpo gira até 413 graus por segundo em volta do próprio eixo com o ciclo de correr ou andar por baixo.
4. **O peso atual atrasa a resposta.** Parado e de costas para onde se quer ir, o Guerreiro leva 0,30 s para começar a ir naquela direção. A correção tem de melhorar os dois lados: mais natural e mais rápido.
5. **Parte do pedido já está pronta e aprovada na `animacoes-heroi`, fora do `main`:** pés no terreno e passo de lado com a mira travada. Refazer seria desperdício.
6. **Motion Matching: não.** Há cerca de 4 segundos de movimento de locomoção por classe; a técnica vive de minutos de captura.

## Como funciona hoje

| Parte | Situação |
|---|---|
| Corpo físico | `CharacterBody3D`, cápsula de 0,4 x 1,8 m, `floor_snap_length` 0,3. Não gira: quem gira é o nó `Visual`. Boa base, a apresentação pode mudar sem mexer na física |
| Velocidade | 6 m/s; andar é 35% (2,1 m/s). **Sprint não existe.** Sete classes "pesadas" ganham 26 e perdem 38 m/s²; a Ninja, 80 e 80 |
| Direção | Relativa à câmera, diagonal já normalizada, analógico com zona morta de 0,2 (`hero_input.gd`) |
| Giro | Pesadas: `_move_heavy`, com começo e fim suaves, e o corpo anda para onde olha. Ninja: `_move`, até 1.260 graus/s, anda para a tecla na hora |
| Animação | `CharacterVisual.play`. Andar e correr continuam da mesma fase do passo (`_play_loop`); golpes passam pela `PoseBridge` |
| Ajustes por cima | Já existem, e bem feitos: `PoseBridge` (é uma inertialization), `TurnLead` (cabeça e peito antes do quadril), `RestingArms`, `DrinkPose`, capa, cabelo e saia |
| Câmera | Solta do corpo e por quadro; não força o herói a girar. Nada a corrigir |
| Mira travada | No `main`, vira de frente para onde anda; parado, gira a até 504 graus/s com a pose de parado. A `animacoes-heroi` resolve o andar, não o giro parado |
| Combate | Alcance e direção vêm das regras (`_direction`), não da pose. Ajuste visual não desalinha o acerto, se `Visual.rotation.y` não mudar de sentido |
| Esqueleto | Os mesmos 11 ossos principais, com os mesmos nomes, nas oito classes. **Sem osso de dedo do pé, de pescoço, de ombro e com um só osso de tronco** |
| Retargeting | Feito no Blender (`art/library.py`), não no Godot. Sadio, serve para qualquer classe |
| Rede (branch `online`) | Só estado e posição, 20 vezes por segundo. A apresentação pode ser calculada em cada computador |

## Problemas e causas

Tipo: **P** programação, **A** animação que falta, **E** esqueleto.

| # | O que se vê | Causa | Tipo | Onde |
|---|---|---|---|---|
| 1 | Gira como objeto rígido | Rotação do nó inteiro sobre o ciclo de correr ou andar; nenhum pé fica plantado, nenhum movimento de virada | P + A | `player.gd`, `_move_heavy` |
| 2 | Demora para sair para trás ou para o lado | `goal` é multiplicado por `smoothstep(-0.25, 0.85, cos(left))`: zero até o corpo girar o bastante | P | `player.gd`, `_move_heavy` |
| 3 | Freada troca os pés de lugar | Um só `stop`, sempre com o mesmo pé, tocado do começo sem olhar a fase. A distância até a pose da corrida é de 45 a 73 cm por pé, vencida em 0,13 s | P + A | `_play_steps` |
| 4 | Para seco | A física para em 0,16 s (0,47 m) e o `stop` dura 0,37 s: mais da metade da freada acontece com o corpo já imóvel | P | `HEAVY_BRAKE`, `STOP_TICKS` |
| 5 | Parar de andar desliza | Não há parada para o andar: vai do passo ao parado em 0,18 s, com os pés até 39 cm fora do lugar | P + A | `_stand_still` |
| 6 | Arranca sem empurrar o chão | Não há movimento de saída. Do parado, o andar entra em ritmo mínimo e logo vira correr: duas passagens empilhadas em cerca de 0,13 s | P + A | `_play_steps`, `_steps_of` |
| 7 | Corrida em câmera lenta no analógico | Andar e correr trocam de uma vez em 3,3 m/s: ali o andar toca a 2,06x e o correr a 0,55x. Não há mistura entre os dois | P | `WALK_LIMIT` |
| 8 | Passos se desencontram na troca | `speed_scale` vale para o movimento que sai e o que entra. Os ciclos duram 0,92 e 0,52 s, então a fase só bate no primeiro instante | P | `_play_loop` |
| 9 | Corpo inclina como tábua | `Visual.rotation.x/z` gira tudo a partir do chão, pés juntos. Falta dividir entre quadril, tronco e pés | P | `_lean` |
| 10 | Ombros e quadril sem contra-giro nas curvas | A `TurnLead` gira peito e cabeça, mas quadril e pés viram em um bloco | P | `turn_lead.gd` |
| 11 | Girar parado arrasta os pés | Com a mira travada, roda a pose de parado; sem passo de ajuste | P + A | `_physics_process` |
| 12 | Estátua na guarda | O parado de luta do Lutador, da Ninja e do Algoz mexe cerca de 1 grau. O do Guerreiro também (0,5 grau), mas ele fica nele meio segundo e logo apoia a espada no ombro, pose que já é viva. Necromante, Sineira e Mago dos Corvos têm o contrário: vivos armados, estátuas relaxados | P + A | `idle`, `relax` |
| 12b | Virada troca correr, andar e correr | A velocidade cai na curva e cruza o limite entre os dois ciclos duas vezes em 10 quadros | P | `_steps_of`, `_play_steps` |
| 12c | Pé entra no chão | A inclinação e a freada baixam os pés: 3 a 5 cm nas curvas, 10 cm ao parar de correr | P | `_lean`, `PoseBridge` |
| 13 | Pés na ladeira | Sem ajuste no `main`; pronto na `animacoes-heroi`, mas **sem travar o pé no apoio** | P | `foot_plant.gd` |
| 14 | Ninja sai correndo parada | O ritmo segue a tecla, não a velocidade: em 0 m/s já toca a corrida inteira | P | `_steps_of` |
| 15 | Classes andam parecido | Relaxadas, as oito usam o mesmo andar, e só a Ninja corre diferente | A | `classes_moves.glb` |
| 16 | Emenda do ciclo no Mago dos Corvos | Ao andar, o pé esquerdo pula 15 graus a cada volta, o dobro do quadro vizinho. Correr está normal. Nas outras classes a emenda é zero | A | `crow_mage.glb` |
| 17 | Sem cansaço depois de correr | Não existe | P | |

**Descartado:** passagem por T-pose ou A-pose não foi encontrada. O pé dos ciclos não é a causa do deslize: no meio do apoio ele anda a 1,60 e 5,95 m/s, o combinado de 1,6 e 6,0. O esqueleto não impede a reforma; sem osso de dedos, a ponta do pé não dobra, e o resto dá para fazer.

## Resposta aos comandos, hoje

Conta exata das regras de movimento, quadro a quadro (6 m/s, antes de qualquer animação).

| Manobra | Pesadas: começa a ir / 90% da velocidade | Corpo de frente | Ninja: começa / 90% |
|---|---|---|---|
| Sair em frente | 0,02 / 0,22 s | na hora | 0,02 / 0,08 s |
| **Sair para trás, parado** | **0,30 / 0,52 s** | 0,55 s | 0,02 / 0,08 s |
| Correndo, 45 graus | 0,02 / 0,08 s | 0,22 s | 0,02 / 0,05 s |
| Correndo, 90 graus | 0,07 / 0,28 s | 0,33 s | 0,02 / 0,10 s |
| Correndo, 135 graus | 0,20 / 0,42 s | 0,43 s | 0,07 / 0,13 s |
| Correndo, 180 graus | 0,30 / 0,52 s | 0,55 s | 0,08 / 0,15 s |

A meia-volta de 0,55 s foi aprovada pelo dono em 30/12. A proposta é **não piorar nenhum destes números** e baixar o de sair parado.

## Medido no jogo

Jogo real, sem janela, 60 quadros por segundo, chão plano, `tools/loco_probe.gd`. "Escorrega" é quanto o pé anda no chão enquanto está encostado. Correr reto já marca 77 cm/s, por causa do instante de pousar e soltar o pé: **compare com esse valor, não com zero.**

| Cenário, Guerreiro | Escorrega (média) | Pior instante | O que aparece |
|---|---|---|---|
| Correr reto | 77 cm/s | 3,2 m/s | referência, bom |
| Andar reto | 56 cm/s | 5,1 m/s | referência, bom |
| Começar a correr | 171 cm/s | 8,7 m/s | andar por 8 quadros, depois correr |
| **Parar de correr** | 109 cm/s | **12,5 m/s** | 160 cm de pé arrastado e **pé até 10 cm dentro do chão** |
| **Virar 90 graus** | **248 cm/s** | 10,7 m/s | **correr, andar e correr de novo em 10 quadros**; perna salta 30 graus num quadro |
| Virar 135 graus | 166 cm/s | 9,9 m/s | mesma troca dupla |
| Meia-volta | 217 cm/s | 9,9 m/s | mesma troca dupla; 152 cm arrastados |
| W apertado e solto | 184 cm/s | 6,1 m/s | andar, correr, freada, sem fim, a cada 8 quadros |
| W e S, ou A e D, rápido | cerca de 215 cm/s | 10,6 m/s | gira e quase não sai do lugar |
| Círculo com WASD | 107 cm/s | 4,7 m/s | razoável |
| Girar parado, mira travada | 85 cm/s | 2,3 m/s | 139 cm arrastados, com a pose parada |
| Esquiva mudando de lado | 454 cm/s | 15,8 m/s | corpo vira 167 graus em um quadro (o começo do rolamento; é regra de resposta, manter o tempo) |

Os tempos de resposta medidos bateram com a conta da tabela anterior, com um quadro de diferença.

Ninja: parar e voltar a correr é o pior caso (393 cm/s em média). A corrida reta dela já escorrega mais que a do Guerreiro (130 contra 77). Um golpe saindo da corrida dá um salto de 170 graus no antebraço em um quadro; é do combate, fica anotado para a vez dela.

**Não medido nesta etapa:** ladeira, degraus e pedras (o chão da sala é plano), a branch `animacoes-heroi` com a mesma régua e o custo por quadro. Não há vídeo de antes e depois porque nada mudou; o filme padrão é o primeiro item da etapa 1.

## O que dá para corrigir só com programação

- Ritmo e fase dos passos: um relógio de passada único, que manda no andar e no correr, com mistura por velocidade (itens 7, 8, 14).
- Pé plantado no apoio durante curva, freada e giro (1, 3, 5, 11, 13), com o ajuste de pernas que já existe.
- Freada que escolhe o pé pela fase e dura o mesmo que a física (3, 4).
- Inclinação dividida entre quadril, tronco e cabeça, com os pés no chão (9, 10).
- Saída imediata também para trás (2).
- Respiração, troca de peso, mão na arma e cansaço, por cima da pose (12, 17).

## Animações que faltam, por prioridade

Nada comprado nem gerado. Primeiro tentar **sem custo**: `art/motion.py` já monta passos com o pé plantado (foi assim que o `stop` nasceu). Candidatos do Meshy foram vistos só pelo nome; falta ver as prévias. O preço observado é 3 créditos por movimento (7 custaram 21).

| Prioridade | Movimento | Sem custo | Candidato no Meshy |
|---|---|---|---|
| 1 | Meia-volta correndo, um lado (o outro é espelho) | tentar | 581 Run Sharp Turn Right |
| 1 | Parar de correr com o outro pé | espelhar as pernas do `stop` | 531 Sprint and Sudden Stop |
| 2 | Virada de 90 graus correndo | tentar | 571, 582 Run Turn |
| 2 | Girar parado, na guarda e relaxado | passos por programação | 575 Combat Idle Turn Left; 576, 586 Idle Turn |
| 3 | Sair do lugar, andando e correndo | tentar | nenhum pelo nome |
| 3 | Parar de andar | tentar | nenhum pelo nome |
| 4 | Parado vivo nas classes que são estátuas | por cima da pose | não precisa |
| 5 | Andar e correr próprios por classe | ajustar os braços e o quadril | escolher depois do piloto |

Se tudo da prioridade 1 e 2 fosse comprado: até 7 movimentos, 21 créditos. **Só com o ok do dono.**

## Arquitetura recomendada

Manter o que funciona e pôr uma camada nova entre as regras e o corpo. As regras (`player.gd`) decidem onde o herói está; a camada decide como ele chega lá.

1. **`Locomotion`** (novo, só visual): recebe velocidade, direção pedida, chão e modo (exploração, luta, mira travada). Guarda o relógio da passada e escolhe entre parado, saída, ciclo, virada e freada. Qualquer golpe ou esquiva a interrompe no mesmo tique.
2. **`AnimationTree` só para a locomoção do herói.** Mistura andar e correr por velocidade, e as direções com a mira travada, pela mesma fase. Golpes, esquiva, dano e morte **continuam no `AnimationPlayer`**, com a `PoseBridge` na fronteira. Trocar tudo seria refazer o combate aprovado. Antes, um teste curto: se a `AnimationTree` atrapalhar o congelamento do golpe ou a ponte de poses, a mesma mistura vai num `SkeletonModifier3D`.
3. **`PoseBridge`** também nas passagens da locomoção: já guarda posição e velocidade de cada osso.
4. **Ajustes por cima, nesta ordem:** ponte, direção das pernas (orientation warping), tronco e inclinação, vida parado, pés no chão com trava, braços e capa. O tamanho da passada (stride warping) só na faixa entre andar e correr.
5. **`LocomotionStyle`**, um arquivo de números por classe: inclinação, balanço, cadência, dureza e respiração. Velocidades e equilíbrio ficam fora dele.

Sem root motion no deslocamento: tiraria a resposta e complicaria o online. O movimento de virada segue a física, não o contrário. O `TwoBoneIK3D` do Godot existe, mas o `FootPlant` do projeto já resolve joelho e sola, foi aprovado e basta ganhar a trava.

## Motion Matching

| Critério | Situação no Crownfall |
|---|---|
| Quantidade de movimento | Cerca de 4 s por classe entre andar, correr e parar; a técnica pede minutos, com viradas, saídas e paradas de todo tipo |
| Captura nova | Obrigatória, com arma na mão e por estilo de classe |
| Esqueletos | Compatíveis entre si; não é o obstáculo |
| Root motion | O complemento principal exige; nossos movimentos são todos no lugar |
| Complementos | [godot-motion-matching](https://github.com/GuilhermeGSousa/godot-motion-matching): MIT, [versão 0.2.1](https://godotengine.org/asset-library/asset/3822) para Godot 4.4 ou mais novo, "em desenvolvimento". [Remi123/MotionMatching](https://github.com/Remi123/MotionMatching): MIT, Godot 4.2, com partes inacabadas. Nenhum declara 4.8 |
| Custo | Um herói não preocupa; não foi medido |
| Online | Possível, se for só visual em cada computador |
| Manutenção | Biblioteca em C++ de terceiros e ajuste difícil de explicar e corrigir |

**Decisão: não usar.** Com tão pouco material, escolheria sempre entre as mesmas poses. A camada proposta entrega mais, com o que já existe, e não impede a troca no futuro.

## Plano

Cada etapa termina com testes, medida e vídeo antes e depois, normal e lento. O dono vê antes da próxima.

| Etapa | O que entra | Pronto quando |
|---|---|---|
| 1. Base | Trazer a `animacoes-heroi` para esta branch, filme padrão com os 16 cenários, relógio da passada, mistura andar e correr | Sem troca brusca em nenhuma velocidade do analógico |
| 2. Virada | 45, 90, 135 e 180 graus com pé plantado, quadril, tronco e ombros em sequência; saída imediata para trás | Nenhum tempo da tabela piora; o pé de apoio não escorrega à vista |
| 3. Sair e parar | Saída, freada pelos dois pés, parar de andar | Repetir W sem salto; golpe e esquiva cortam no mesmo tique |
| 4. Pés | Trava no apoio, ladeira, degrau, desligar no ar e na esquiva | Ladeira e escada do mundo sem pé enterrado ou flutuando |
| 5. Girar parado | Cabeça, ombros, tronco e passo; exploração, luta e mira travada separados | Câmera livre não mexe os pés |
| 6. Peso e vida | Inclinação por partes, respiração, troca de peso, cansaço | Sem repetição à vista em um minuto parado |
| 7. Fechamento | 16 cenários, controle, chefes, desempenho, bateria completa (com o ok do dono) | Dono joga e aprova o Guerreiro |
| 8. Classes | Uma por vez, com o arquivo de estilo e o movimento próprio que faltar | Cada classe aprovada |

**Sprint:** não existe, e criar um mexe na velocidade e no equilíbrio. Até o dono decidir, "sprint" nos testes quer dizer a corrida de 6 m/s.

**Riscos:** outras branches (`fogueira`, `balanceamento`, `controle-elden`, `online`) mudam o `player.gd`; por isso a camada nova fica em arquivo próprio. O andar, o correr e a guarda do Guerreiro são aprovados: os ciclos continuam os mesmos e só mudam as passagens.

## Como repetir as medidas

`godot --headless --fixed-fps 60 --path . -s res://tools/play.gd -- loco_probe warrior ninja`, com `APPDATA` numa pasta temporária. Um Godot por vez.

`loco_probe before warrior` mede sem a mistura dos passos. Vídeo: `tools/film.sh --write-movie build/stride.avi -- stride_film --film`, depois `tools/before_after.py` com os quadros que ele mostra. A pista lisa dos dois é `tools/long_floor.gd`.

## Etapa 1, medida em 31/12 (Guerreiro)

Andar, correr e passo de lado viraram uma mistura só, lida sempre no mesmo momento do passo (`scenes/components/stride_blend.gd`). Entre 2,2 e 5,0 m/s ele anda e corre em partes; fora disso é o andar ou o correr aprovado, sem mudança.

| Maior giro de um osso num quadro | Antes | Depois |
|---|---|---|
| Correr reto (referência) | 16,7° | 16,7° |
| Curva de 90° | 30,2° | 16,7° |
| Meia-volta | 28,3° | 16,7° |
| W e S seguidos | 23,6° | 13,5° |
| A e D seguidos | 23,5° | 14,6° |
| Correr para andar | 21,0° | 9,2° |

- O tempo de resposta às teclas é o mesmo em todas as medidas.
- **Não resolvido, fica para as etapas da virada e dos pés:** no total, o pé ainda escorrega quase o mesmo. A média de "correr reto" varia de 76 a 119 cm/s só pelo instante em que cada quadro cai, então diferenças desse tamanho não dizem nada.
- **Achado:** no começo do golpe correndo, um pé chega a pular 38 cm num quadro. Já era assim antes.

## Etapa 2, medida em 31/12 (Guerreiro): a virada

`scenes/components/turn_steps.gd` (`TurnSteps`), ligado por `turns_on_foot` na classe. Vem logo depois da mistura dos passos. Os pés vão para onde o corpo realmente vai, e não para onde ele olha; o pé no chão fica no lugar enquanto o quadril gira por cima; ao soltar o chão, volta ao ciclo aos poucos. Em linha reta não faz nada: o correr aprovado não muda. A cabeça e o peito continuam indo na frente (`TurnLead`, já aprovada).

| Pé encostado no chão, média | Antes | Depois |
|---|---|---|
| Correr reto (referência) | 119 cm/s | 119 cm/s |
| Curva de 90° | 197 cm/s | 118 cm/s |
| Curva de 135° | 193 cm/s | 111 cm/s |
| Meia-volta | 226 cm/s | 135 cm/s |
| Parado, sair para trás | 199 cm/s | 97 cm/s |
| W e S seguidos | 198 cm/s | 109 cm/s |
| Círculo com WASD | 125 cm/s | 47 cm/s |

| Resposta, em quadros de 1/60 s (começa a ir / 90% da velocidade) | Antes | Depois |
|---|---|---|
| Parado, sair para trás | 18 / 33 | 0 / 28 |
| Curva de 90° | 3 / 18 | 1 / 16 |
| Curva de 135° | 12 / 26 | 9 / 23 |
| Meia-volta | 18 / 33 | 10 / 28 |

- **Mexe na regra de andar, só no Guerreiro:** enquanto o corpo ainda vira, ele já vai a até 35% da velocidade para o lado pedido (`BACK_STEP`). O corpo fica de frente no mesmo tempo de antes; a velocidade máxima é a mesma.
- O maior giro de um osso num quadro subiu de cerca de 17° para 21° nas viradas, e chega a 31° no vaivém rápido de A e D.
- **Não resolvido:** a coxa atravessa um pouco o saiote na saída para trás; o pior instante isolado do pé continua alto no vaivém rápido. Com a mira travada nada muda (o giro parado é a etapa 5).
- Repetir: `loco_probe only=curva,volta,tras warrior`; com `flat`, mede sem o pé plantado. Vídeo: `tools/turn_film.gd`.

## Etapa 3, medida em 31/12 (Guerreiro): sair e parar

`scenes/components/footwork.gd` (`Footwork`), ligado por `starts_on_foot` na classe. Fica depois da ponte de poses e antes do ajuste ao terreno. Na largada, o pé que está no chão fica ali e empurra até o ciclo o levantar. Na parada, cada pé dá um passo até o lugar dele, um de cada vez, já contando os metros que o corpo ainda vai andar. Golpe, esquiva ou pancada soltam os pés no mesmo tique. Só imagem: velocidade, freio e tempos de resposta são os mesmos.

| | Antes | Depois |
|---|---|---|
| Começar a correr, pé no chão | 191 cm/s | 77 cm/s |
| Começar a andar | 129 cm/s | 54 cm/s |
| Parar de correr, pé arrastado por parada | 152 cm | 19 cm |
| Parar de andar, idem | 64 cm | 12 cm |
| W apertado e solto, quatro toques | 363 cm | 12 cm |
| Parado, sair para trás | 97 cm/s | 55 cm/s |
| Pé dentro do chão ao parar | 4 a 5 cm | 0 |

- "Antes" é o fim da etapa 2. Ela tinha piorado a largada (de 135 para 191 cm/s ao correr, de 96 para 129 ao andar); esta etapa resolveu.
- Maior giro de um osso num quadro ao parar de correr: 22,6° antes, 21,8° depois.
- **Não mudou:** correr reto, meia-volta e curvas; parar depois de um golpe ou do rolamento, que são do combate aprovado.
- **Não testado:** ladeira e degrau (etapa 4).
- Repetir: `loco_probe only=comecar,parar,solto warrior`; com `loose`, mede sem isto. Vídeo: `tools/start_film.gd`.

## Etapa 4, medida em 31/12 (Guerreiro): ladeira e degrau

O `FootPlant` procurava o chão e seguia atrasado: a 6 m/s numa rampa, o atraso virava pé enterrado ou no ar. Agora ele guarda o plano achado e lê a altura dele onde o pé está no quadro; só a quina de um ressalto passa aos poucos. O `Footwork` sobe e desce com o corpo. Só imagem.

| Pé mais fundo no chão | Antes | Depois |
|---|---|---|
| Rampa de 25°, subir correndo | 7 cm | 0 |
| Descer correndo | 13 cm | 0 |
| Andar subindo | 7 cm | 0 |
| Meia-volta na rampa | 12 cm | 2 cm |
| Parar subindo | 13 cm | 0 |
| Ressaltos de 9 cm, subir correndo | 2 cm | 0 |
| Ressaltos, descer | 13 cm | 7 cm |
| Ressaltos, andar subindo ou parar | 5 e 9 cm | 8 e 8 cm |

- Subindo a rampa de 25° correndo, o pé encostado escorregava 595 cm/s e agora 117, o mesmo do plano (119).
- **Não resolvido:** em ressalto baixo o pé ainda atravessa a quina, e andando devagar ficou um pouco pior (5 para 8 cm). Nas escadas do jogo a colisão é uma rampa: o pé pisa na rampa, não em cada degrau desenhado. Pisar no degrau pede colisão só para os pés em cada escada.
- No ar e na esquiva o ajuste já desligava, e continua assim.
- Repetir: `hill_probe`. Vídeo: `tools/hill_film.gd`, uma vez com cada versão do código.

## Etapa 5, medida em 31/12 (Guerreiro): girar parado

| Modo | O que ele faz |
|---|---|
| Exploração | A cabeça, e um pouco o tronco, olham para onde a câmera olha. Os pés não se mexem. O que está atrás dele, ele não segue |
| Luta, sem travar a mira | O mesmo, olhando para o inimigo próximo |
| Mira travada | Cabeça e tronco vão na frente, e os pés dão passos (`Footwork`). Vira no mesmo tempo de antes |

- Girar meia-volta parado, com a mira travada: o pé arrastava 139 cm e agora 8. Maior giro de um osso num quadro: 0,6° antes, porque ele era uma estátua, e 8,8° agora.
- Só imagem. Código: `look` em `turn_lead.gd`, `to_turn` em `footwork.gd`, `_turn_standing` e `_look_from_here` em `player.gd`.
- **Visto no filme:** com a cabeça bem virada aparece uma pequena ponta clara na gola.
- Repetir: `loco_probe only=mira warrior`. Vídeo: `tools/spin_film.gd`.

## Etapa 6, medida em 31/12 (Guerreiro): peso e vida

`BodyWeight` (`scenes/components/body_weight.gd`), ligado por `leans_in_parts`. O empurrão é calculado como antes; muda quem se inclina: quadril, costas e cabeça por partes, com os pés no lugar. Parado, ele respira e troca o peso de perna. Depois de correr, fica curvado e ofegante por até 6 s. Só imagem.

| Movimento | Pé arrastado antes | Agora |
|---|---|---|
| Começar a correr | 39 cm | 36 cm |
| Curva de 90° | 54 cm | 49 cm |
| Meia-volta | 92 cm | 78 cm |
| Parar de correr | 19 cm | 20 cm |
| Golpe correndo | 62 cm (178 cm/s) | 53 cm (188 cm/s) |
| Parado, 4 s, os dois pés somados | 4,4 cm | 5,2 cm |

- Correr reto: a inclinação vai a zero, e a corrida aprovada fica igual.
- Repetir: `loco_probe stiff` (como era) e sem `stiff`. Vídeo: `tools/body_weight_film.gd`.

## Etapa 7, medida em 01/01/2027 (Guerreiro): fechamento

Com o `main` do dia dentro da branch (visual novo do mundo e câmera de fotos).

| Cenário | No começo da reforma | Agora |
|---|---|---|
| Começar a correr | 171 cm/s | 67 |
| Parar de correr | 160 cm arrastados | 19 cm |
| Curva de 90° | 248 cm/s | 113 |
| Curva de 135° | 166 cm/s | 110 |
| Meia-volta | 217 cm/s, 152 cm | 112 cm/s, 78 cm |
| W apertado e solto | 184 cm/s | 25 |
| W e S, A e D | cerca de 215 cm/s | 89 |
| Círculo com WASD | 107 cm/s | 48 |
| Girar parado, mira travada | 139 cm | 6 cm |
| Esquiva na virada | 454 cm/s | 419 |

- **Correr reto não mudou:** deu 77 cm/s no começo e 110 agora, dentro da variação da própria medida (76 a 119, conforme o instante em que o quadro cai; ver a etapa 1). Andar reto: 56 e 55. As outras linhas têm a mesma incerteza, então só as diferenças grandes contam.
- **Resposta (em quadros de 1/60 s):** de frente na curva de 90° em 21, na de 135° em 27, na meia-volta em 34. Os tempos da tabela de antes, com até um quadro de diferença.
- **Controle:** 30%, 50%, 60% e 80% do analógico, soltar aos poucos, meia-volta e círculo: sem troca brusca de passo. Maior giro num quadro: 24°.
- **Custo do processador por quadro (`tools/loco_cost.gd`):** 24 µs parado, 17 correndo e 81 virando. Um quadro a 60 por segundo tem 16.700.
- **Chefes:** os 11 testes de `bosses` passaram.
- **Poses da câmera de fotos:** nada da camada nova mexe nelas (`test_body_weight.gd`).
- **Ficam como estão:** tranco de 30° no vaivém rápido de A e D; salto do antebraço no golpe que sai da corrida (98° num quadro), que é do combate e já existia.
- **Bateria completa em 01/01 (`02a2cdcf`):** 490 testes, 489 passaram, sem `SCRIPT ERROR`. Falhou só `test_the_pack_closes_around_the_player`, falha por acaso já anotada no `main` em 30/12 (cerca de 1 vez em 6); repetido três vezes sozinho, passou nas três. A branch ainda não tinha o Rei do circo nem a luva nova do Lutador.

## Etapa 8, Lutador, 01/01

As cinco camadas do Guerreiro foram ligadas no Lutador (`data/classes/fighter.tres`), sem movimento novo, sem créditos e sem mexer em velocidade, dano ou alcance. O que muda de classe para classe no corpo parado fica em `scripts/body_style.gd`; o dele é `data/classes/fighter_body.tres`: na guarda passa o peso de uma perna para a outra e flexiona os joelhos. Sem arquivo, a classe usa os números do Guerreiro, que não mudaram.

| Lutador, pé arrastado | Antes | Depois |
|---|---|---|
| Começar a correr | 116 cm | 45 |
| Parar de correr | 151 cm | 27 |
| Curva de 90° | 109 cm | 57 |
| Meia-volta | 159 cm | 76 |
| Sair parado para trás | 175 cm | 27 |
| A e D | 198 cm | 81 |
| Girar parado, mira travada | 192 cm | 7 |

- **Resposta:** na curva de 90° chega a 90% da velocidade no quadro 16 (era 18); na meia-volta, 28 (era 33). Como no Guerreiro, ele já vai a até 35% da velocidade para o lado pedido enquanto vira.
- **Correr e andar reto:** os ciclos são os mesmos. Andar reto deu 192 cm nas duas medidas.
- **Ficou pior:** golpe saindo da corrida, 76 para 97 cm.
- **Fica de fora:** com a mira travada ele ainda vira o corpo para onde anda. O passo de lado do Guerreiro anda mais devagar (70% a 85%), então ligá-lo muda o equilíbrio: só com o sim do dono.
- **Testes:** `test_fighter_steps.gd` e outros 20 grupos que tocam no herói, 221 testes, 0 falhas. A bateria completa não rodou depois desta mudança.
- **Filmar outra classe:** `tools/film.sh --write-movie build/x.avi -- class_steps_film who=fighter --film`, e o mesmo com `class_spin_film`.

## Etapa 8, Ninja, 01/01

As mesmas camadas, em `data/classes/ninja.tres`, com estilo próprio em `ninja_body.tres`: respira baixo, balança pouco e cansa mais tarde. Ela é leve, então a regra de andar dela não mudou em nada: aceleração, giro e tempos de resposta deram iguais. Sem movimento novo e sem créditos.

| Ninja, pé arrastado | Antes | Depois |
|---|---|---|
| Parar de correr | 56 cm | 5 |
| Curva de 90° | 71 cm | 62 |
| Meia-volta | 92 cm | 60 |
| Sair parada para trás | 140 cm | 109 |
| A e D | 193 cm | 26 |
| Esquiva na virada | 263 cm | 180 |
| Girar parada, mira travada | 150 cm | 8 |

- **Não melhorou:** começar a correr, 52 para 66 cm (ela chega à velocidade toda em 5 quadros), e golpe saindo da corrida, 134 para 152. O salto de 170° do antebraço nesse golpe é antigo e do combate.
- **A e D:** a perna gira até 45° num quadro em relação ao quadril, porque o corpo gira 21° por quadro com o pé no chão. Nos quadros do filme não se vê salto.
- **Correção para todos (`footwork.gd`, `CARRIES`):** o pé que já estava no ar na parada voltava raspando o chão. Parar de correr: Guerreiro 19 para 9 cm, Lutador 27 para 14.
- **Testes:** `test_ninja_steps.gd` e outros 21 grupos que tocam no herói, 231 testes, 0 falhas. A bateria completa não rodou depois desta mudança.

## Etapa 8, Ceifador, 01/01

As mesmas camadas, em `data/classes/reaper.tres`, com `reaper_body.tres`: respira fundo e devagar, balança como pêndulo e quase não cansa. Os ciclos de andar e correr e a foice no ombro são os mesmos. Sem movimento novo, sem créditos e sem mexer em velocidade ou dano.

| Ceifador, pé arrastado | Antes | Depois |
|---|---|---|
| Começar a correr | 95 cm | 45 |
| Parar de correr | 139 cm | 9 |
| Parar de andar | 61 cm | 11 |
| Curva de 90° | 112 cm | 55 |
| Meia-volta | 159 cm | 79 |
| Sair parado para trás | 170 cm | 44 |
| A e D | 197 cm | 93 |
| Girar parado, mira travada | 117 cm | 3 |

- **Resposta:** na curva de 90° chega a 90% da velocidade no quadro 16 (era 18); na meia-volta, 28 (era 33).
- **Não melhorou:** golpe saindo da corrida, 64 para 86 cm, e esquiva na virada, 556 para 667 (nela ele é fumaça em boa parte do caminho). O salto de 98° do antebraço nesse golpe é antigo.
- **Testes:** `test_reaper_steps.gd` e outros 23 grupos, 253 testes, 0 falhas. A bateria completa não rodou depois desta mudança.

## Etapa 8, Necromante, 01/01

As mesmas camadas, em `data/classes/necromancer.tres`, com `necromancer_body.tres`: cansa logo e se curva mais, e a pose relaxada, que era parada, agora respira e troca o peso. Sem movimento novo, sem créditos e sem mexer em velocidade ou dano.

| Necromante, pé arrastado | Antes | Depois |
|---|---|---|
| Começar a correr | 101 cm | 46 |
| Parar de correr | 112 cm | 7 |
| Curva de 90° | 139 cm | 60 |
| Meia-volta | 181 cm | 81 |
| Sair parado para trás | 161 cm | 39 |
| A e D | 217 cm | 88 |
| Girar parado, mira travada | 111 cm | 5 |

**Golpe saindo da corrida, correção para todos (`CharacterVisual.stride`):** ao voltar do golpe para os passos, o pé de apoio empurra o chão, como na saída de quem está parado. Antes da etapa 8, antes da correção e agora: Ceifador 64, 80 e 48 cm; Ninja 134, 144 e 134; Necromante 114, 194 e 157; Lutador 76, 96 e 97 (não mudou). Guerreiro 48 e 41 com a correção (62 no começo da reforma, 53 na etapa 7). Falta: Lutador e Necromante ainda arrastam mais do que antes nesse golpe.

- **Testes:** 26 grupos, 268 testes, 0 falhas, já com a correção. A bateria completa não rodou depois desta mudança.

## Etapa 8, Algoz, 01/01

As mesmas camadas, em `data/classes/algoz.tres`, com `algoz_body.tres`: respira devagar e fundo e, na guarda, que era uma estátua, passa o peso de uma perna para a outra. Sem movimento novo, sem créditos e sem mexer em velocidade ou dano.

| Algoz, pé arrastado | Antes | Depois |
|---|---|---|
| Começar a correr | 117 cm | 46 |
| Parar de correr | 125 cm | 12 |
| Curva de 90° | 137 cm | 72 |
| Meia-volta | 186 cm | 81 |
| Sair parado para trás | 177 cm | 54 |
| A e D | 220 cm | 84 |
| Girar parado, mira travada | 127 cm | 5 |

- **Ficou pior:** golpe saindo da corrida, 64 para 96 cm, como no Lutador e no Necromante.
- **Testes:** 27 grupos, 278 testes, 0 falhas. A bateria completa não rodou depois desta mudança.

## Etapa 8, Sineira, 01/01

As mesmas camadas, em `data/classes/bellringer.tres`, com `bellringer_body.tres`: respira curto, balança de leve e, relaxada, se mexe um pouco mais. Sem movimento novo, sem créditos e sem mexer em velocidade ou dano.

| Sineira, pé arrastado | Antes | Depois |
|---|---|---|
| Começar a correr | 100 cm | 45 |
| Parar de correr | 110 cm | 7 |
| Curva de 90° | 132 cm | 74 |
| Meia-volta | 187 cm | 86 |
| Sair parado para trás | 160 cm | 48 |
| A e D | 223 cm | 90 |
| Girar parado, mira travada | 89 cm | 5 |
| Golpe saindo da corrida | 162 cm | 144 |

- **Saia (`SkirtRoom`, novo):** com os pés presos no chão, a perna saía até 24 cm pelo lado da saia ao partir para trás. Agora cada gomo abre só o quanto a perna passa dele; sobra no máximo 5 cm, o mesmo da corrida já aprovada. Liga com `skirt_room` no `BodyStyle`; só a Sineira usa. Serve para Necromante, Algoz e outras de saia comprida, se o dono quiser.
- **Continua:** salto do antebraço no golpe saindo da corrida (110°, igual a antes).
- **Testes:** 29 grupos, 295 testes, 0 falhas. A bateria completa não rodou depois desta mudança.

## Etapa 8, Mago dos Corvos, 01/01

As mesmas camadas, em `data/classes/crow_mage.tres`, com `crow_mage_body.tres`. Sem movimento comprado, sem créditos e sem mexer em velocidade ou dano.

O modelo foi refeito por `art/crow_mage_class.py`, para corrigir o movimento na origem: pés descidos até o chão (flutuavam 3 a 4 cm ao andar e correr), emenda do andar e do correr sem pulo, parada que termina na guarda dele e pés presos na guarda. Comparado com o modelo antigo: malha, imagens, golpes, habilidades, esquiva, dor e morte iguais; mudaram só `idle`, `walk`, `run` e `stop`.

| Mago dos Corvos, pé arrastado | Antes | Depois |
|---|---|---|
| Começar a correr | 78 cm | 34 |
| Parar de correr | 83 cm | 15 |
| Curva de 90° | 30 cm | 20 |
| Meia-volta | 50 cm | 30 |
| Sair parado para trás | 74 cm | 15 |
| A e D | 67 cm | 55 |
| Girar parado, mira travada | 162 cm | 3 |
| Golpe saindo da corrida | 142 cm | 115 |

- **A medida só conta pé no chão.** Como os pés flutuavam, o "antes" está contado para menos.
- **Ficou maior:** andar reto 0 para 37 cm e correr reto 11 para 23 (agora os pés tocam o chão); esquiva no meio da virada 221 para 277; mira travada para o lado e para trás 5 para 10.
- **Resposta:** curva de 90° em 16 quadros (eram 18) e meia-volta em 28 (eram 33).
- **A conferir:** ao parar de andar, a canela esquerda gira até 31,5° num quadro (eram 9,6°). Não apareceu como defeito nas folhas de imagens, mas esse instante não foi olhado de perto.
- **Vídeo:** o lado "antes" usa o modelo já corrigido com as camadas desligadas; não mostra os pés flutuando nem o pulo antigo.
- **Testes:** 30 grupos, 312 testes, 0 falhas. A bateria completa não rodou depois desta mudança.

## Golpe saindo da corrida, Lutador, Necromante e Algoz, 01/01

O arrasto vinha dos primeiros 8 quadros: o corpo ainda desliza com o embalo da corrida e os pés iam junto. Agora cada pé dá um passo até o lugar dele no golpe e pousa junto com o impacto (`Footwork.Mode.BLOW`, ligado por `steps_into_blows` na classe). Só vale para golpe comum que sai da corrida.

| Pé arrastado | Antes da reforma | Antes desta correção | Agora |
|---|---|---|---|
| Lutador | 76 cm | 97 | 61 |
| Necromante | 114 cm | 161 | 73 |
| Algoz | 64 cm | 96 | 49 |

- **Nada muda na luta:** em `test_blow_steps.gd`, posição, estado e andamento do golpe são iguais em todos os quadros, com e sem o passo.
- **Mudou um teste:** em `test_footwork.gd`, o pé dessas três classes agora entra no modo `BLOW` ao atacar na largada; o golpe continua tendo de sair na hora.
- **Tentativa descartada:** um pé de cada vez, mais devagar. Arrastava um pouco menos, mas o soco acertava com o pé da frente ainda embaixo do corpo.
- **Para ver onde o pé arrasta:** `loco_probe where only=golpe <classe>`. Filme: `tools/blow_steps_film.gd`.
