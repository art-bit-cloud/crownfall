# GDD: Crownfall

Fonte única de verdade do projeto. Se um estudo em `docs/estudos/` disser outra coisa, vale este arquivo.

**Como ler os números:** todos são **ponto de partida para teste**. Nenhuma pessoa testou os números ainda; o que foi medido por robô está na seção 12. As marcas são:

- **[Fato]**: tem fonte no fim.
- **[Conta]**: calculado ou simulado nesta revisão, sobre premissas declaradas.
- Sem marca: decisão de projeto.

---

## 1. Conceito

Você corre atrás de um rei avarento morto-vivo e seus esqueletos ladrões, quebra bandos inteiros a golpes de espada e pega tudo o que eles roubaram. Cada volta pela área dura poucos minutos, enche a tela de itens e deixa você visivelmente mais forte para a próxima.

**Três regras que decidem qualquer dúvida:**

1. Se o jogador precisa parar para pensar, simplifique ou corte.
2. Se passou um minuto sem recompensa visível, há um problema.
3. Morrer custa tempo, nunca itens, ouro ou nível.

## 2. Ciclo de jogo

```text
Segundos: mirar no bando -> segurar ataque -> inimigos voam -> ouro e itens saltam
Minutos:  item melhor -> seta verde -> F -> dano maior -> próxima clareira
Volta:    3 clareiras -> chefe -> chuva de loot -> Perigo +1 -> nova volta
```

**Duração [Conta]:** a primeira volta fica perto de 6 min (com aprendizado e mortes, mais) e as seguintes, perto de 4 min. Os 10 a 15 minutos da primeira entrega são, portanto, **2 a 3 voltas na mesma área**, não uma passada longa.

## 3. Decisões do juiz

Onde os estudos discordavam ou não fechavam:

| Problema encontrado | Decisão |
|---|---|
| **Vida dos inimigos não fechava com o ritmo dos golpes.** Pelos tempos do estudo 01 saem cerca de 4 golpes por segundo. O chefe do 02 (34 golpes) cairia em uns 8 s e o do 04 (1.800 de vida, golpe de 20) em uns 18 s de ataque contínuo, não em 90 a 120 s [Conta] | Golpes um pouco mais lentos e toda a vida recalculada (seções 4 e 9) |
| **O lendário do estudo 03 matava o farm.** Ele acompanhava o nível do jogador e nada o superava. Na simulação, com os 3 lendários as melhorias caem para 0 ou 1 por volta [Conta] | O item lendário envelhece como os outros; o **poder** dele fica com o jogador para sempre (seção 6) |
| Quantidade por volta: 60 (03), 72 (02), cerca de 48 (04) ou 36 inimigos (05) | 59 na primeira volta e 56 nas seguintes, mais o chefe; o mapa do 05 fica, com bandos maiores |
| Três fórmulas de poder incompatíveis (02, 03 e 07) | Uma fórmula, um número: Poder |
| Defesa (02) além de Vida e Ataque | Defesa cortada; armadura dá Vida |
| Forte, elite, inimigo dourado e capataz eram quatro nomes para a mesma ideia | Um só: **Capataz** |
| Cofres, selos, baús de clareira e tarefas | Um só: **cofre**. Tarefas em rodízio ficam para depois |
| Força 2, Perigo 2 e "depois" para dificuldade | **Perigo** entra na primeira entrega: é só uma fórmula, e sem ele o farm acaba na segunda volta |
| Laranja era raridade (03) e também sinal de perigo (08) | Vermelho-alaranjado é só perigo; lendário é dourado |
| Segundos (04) contra ticks (01) | Ticks de 1/60 s em todos os dados |
| Recriar a cena (07) contra reiniciar nó a nó (05) | Nova volta recria a cena; morte reinicia só a clareira não concluída |
| `Missoes` e `Dispositivo` como autoloads extras | Só 2 autoloads: `Session` e `Settings` |
| Código em inglês (07) contra português (02, 06, 09) | Código e arquivos em inglês; texto do jogador em português |
| Vigor, trava de mira, postura e perda ao morrer | Não existem neste jogo |

## 4. Combate

Horda com mira assistida: aponte, segure o botão, o jogo acerta vários em arco.

### Classes (pedido do usuário em 25/12/2026)

Novo jogo abre a escolha de classe; "Trocar de classe" no menu muda só o corpo e os golpes, e mantém nível, ouro e itens. Cada classe é um `HeroClass` em `data/classes/`. A classe fica salva no campo `class`; partida antiga ou classe desconhecida vira Guerreiro.

| Classe | Combo (preparo/ativo/volta, dano) | Habilidade | Estado |
|---|---|---|---|
| Guerreiro | 3 golpes largos de espada (tabela abaixo) | Giro | Jogável |
| Lutador | Jab 5/3/10 (0,65), direto 6/3/13 (0,8), gancho 7/3/14 (0,95), chute 11/4/20 (1,55); alcance 2,1 a 2,6 m | Abalo: soco no chão, 2,2 de dano em 3,6 m, recarga de 4,5 s | Jogável |
| Ninja | Direita 5/2/9 (0,62), esquerda 5/2/10 (0,62), cruzado 7/3/12 (0,85), abertura 9/3/14 (1,25) | Dança das Lâminas (7 s), Véu da Noite (25 s), Meia-Lua (9 s) e Cortina da Noite (60 s); ver abaixo | Jogável |
| Ceifador | Direita 9/3/13 (1,2), esquerda 10/3/14 (1,2), colheita 14/5/19 (1,7) | Rasga-Véu: atravessa como sombra, corta por trás e marca a alma, 23/3/26 (2,3) | Jogável |
| Necromante | Orbe 15/4/23 (1,3), alma 14/4/18 (1,5), selo 18/5/20 (2,1), espiral 16/4/18 (1,9); ataca de longe, as almas saem da ponta do cajado | Círculo dos Mortos: 26/6/28 (2,8) e três almas que buscam alvos | Jogável |
| Algoz | Cruzado 7/3/14 (0,85), gancho 8/3/15 (0,95), chute 11/3/19 (1,3), direto pesado 16/4/26 (2,0); alcance 2,2 a 2,8 m | Passo Ausente: some e bate por trás, 26/3/29 (2,4), recarga de 5 s | Jogável, à espera da aprovação do usuário |
| Mago dos Corvos | Disco 15/4/23 (1,3), dois discos que se cruzam 14/4/18 (0,8 cada), sol negro sob o alvo 18/5/20 (2,0); ataca de longe, da pedra do cajado | Disco Partido, Eclipse, Estrela Arrancada e Órbita Final; ver abaixo | Jogável, aprovado pelo usuário em 31/12/2026 |

**Algoz (pedido do usuário em 27/12/2026):** classe de luta sem arma, de armadura escura e casaco longo. O vídeo enviado serviu de referência de pose, tempo e peso; golpes, habilidades, dano, morte e esquiva foram animados à mão em `art/heroes.py`, sem captura de movimento. Parado, relaxado, andar e correr vêm da biblioteca do Tripo (`art/library.py`; receita para as outras classes em `docs/BIBLIOTECA_TRIPO.md`). O corpo é o modelo que o usuário trouxe (`art/tripo/algoz_v2.glb`). O casaco tem ossos próprios e se abre quando a perna sobe (`split` em `art/monsters.py`). Teclas: 1 Passo Ausente; 2 Portões Abertos, um punho para cada lado, 2,0 em 3,6 m, recarga de 8 s; 3 Ida e Volta, joga o inimigo leve para cima e o espera do outro lado (1,2 + 2,8), recarga de 10 s, e contra os pesados bate pela frente e por trás; 4 Sentença, some e cai do alto, 7,0 em 5,6 m, recarga de 45 s, e termina de braços cruzados. Enquanto some, ninguém o acerta; parede ou buraco do outro lado o faz sair do lado de cá. A esquiva (`melts`) é uma sombra: ele afunda no chão, corre como fumaça preta e se levanta no ponto final, com a mesma distância, recarga e proteção das outras classes; volta a ser visto antes de poder ser atingido. Os efeitos são fumaça preta com borda de cinza (`fx_shadow.gdshader`), desenhados antes dos avisos do chão, que ficam sempre por cima. Para trocar o modelo, basta pôr o GLB novo em `art/tripo/`, apontar `source` e acertar `BODIES["algoz"]` em `art/heroes.py` e rodar `art/make_models.py -- algoz`: esqueleto e golpes são refeitos. Filme: `tools/skill_film.gd -- "Algoz" class=5 combo dodge`.

**Espadona do Guerreiro (pedido do usuário em 26/12/2026):** andando e correndo, a lâmina fica deitada no ombro direito, presa ao tronco (`carry` em `art/motion.py`), e a mão direita segura o cabo na frente. Ao frear, ela passa por cima da cabeça e cai na guarda. Os golpes são um corte de cima para baixo, um de baixo para cima e um esmagamento, com os braços esticados no tick do acerto e o corpo levado pelo peso depois. O rastro de luz sai da própria lâmina; o arco fixo dos dois primeiros golpes foi desligado (`trail = 6`). Dano, alcance e tempos não mudaram. Filme de comparação: `tools/greatsword_film.gd`.

**Kit do Ceifador (pedido do usuário em 29/12/2026, espera a opinião dele):** a foice fica apoiada no ombro e a esquiva é fumaça com vultos. As habilidades giram em torno da **alma marcada** (9 s, foice pequena em cima da cabeça): Rasga-Véu e Gancho dos Mortos marcam, Colheita gasta as marcas (3,6 em cada marcado até 24 m, cura 5% por alma, no máximo 5 almas), Possessão explode em 5,6 m (6,6) e marca quem está perto: sete foices rasgam uma estrela no chão, com cortes finos branco-lilás e névoa baixa (`SoulBurst`, em `scenes/effects/burst/`). O Gancho só arrasta quem é leve. Código em `scenes/player/reaper/`; todo acerto das quatro passa por `ReaperRite.reap()`. O cabelo é uma malha à parte (`loosen()` em `art/heroes.py`).

**Ceifador e Ninja (pedido do usuário em 28/12/2026):** o Ceifador tem corpo novo (`art/tripo/reaper_v2.glb`) e uma foice só, maior que ele (`art/greatscythe.py`), segura com as duas mãos e com o fio para a frente. Os golpes das duas classes usam o movimento inteiro do Tripo (quadril, tronco, passos e mãos) por `strike()` em `art/library.py`; receita em `docs/BIBLIOTECA_TRIPO.md`. O primeiro golpe refeito assim (a colheita) foi aprovado pelo usuário.

**Habilidades da Ninja (pedido do usuário em 28 e 29/12/2026):**
- **Passiva:** golpe nas costas dá 30% a mais (`back_mult`).
- **Dança das Lâminas:** o corpo se teleporta a até 5 inimigos, corta cada um, volta ao ponto de partida e o corte final joga todos para longe.
- **Véu da Noite:** 10 s sem ser vista por inimigo ou chefe; eles procuram no último lugar em que a viram. O golpe que sai do véu dá o triplo e acaba com ele.
- **Meia-Lua:** a lâmina vai e volta e marca o primeiro atingido por 4,5 s; a mesma tecla leva a Ninja às costas dele.
- **Cortina da Noite (suprema):** nuvem parada de 5,5 m por 8 s. Quem entra nela ganha Força e Pressa (combate em grupo), e de novo quando acabam; os inimigos perdem todos de vista, o chefe só por 1,5 s a cada 4 s.

**Necromante, as 4 habilidades (pedido do usuário em 29/12/2026, à espera da aprovação dele):** 1 Círculo dos Mortos; 2 Cortejo, três esqueletos saem do chão, lutam por 12 s (0,3 por golpe) e, com a tecla de novo, correm e explodem (1,5 em 2,7 m cada), recarga de 14 s depois da explosão ou 7 s se o tempo deles acabar; 3 Espinhaço, uma coluna de ossos rasga o chão em linha até 9,5 m (2,0) e as costelas fecham no último da fila (2,6 em 1,9 m), recarga de 11 s; 4 O Rei Enterrado, um esqueleto colossal sai do chão até a cintura e esmaga com as duas mãos (7,5 em 5,6 m), recarga de 45 s, e a lente da câmera abre enquanto ele está de pé. As habilidades continuam sozinhas depois do gesto: cada uma é um `Rite` em `scenes/player/necro/`, chamado pelo campo `rite` do ataque, e todo acerto passa por `Rite.strike` e `Player.strike_from`. O corpo vem de um movimento do Tripo (`art/tripo/rites_moves.glb`); os ossos e o Rei saem de `art/necro_dead.py`. Testes: `tests/test_necromancer.gd`. Filme: `tools/rites_film.gd`. Tremor do cajado: `tools/staff_shake.gd`.

**Mago dos Corvos (pedido e aprovação do dono em 31/12/2026):** a oitava classe (`crow_mage`), de magia negra e do céu. Corpo e cajado feitos no Meshy a partir da referência dele e montados em `art/crow_mage.py` e `art/crow_mage_class.py`; penas e trapos têm movimento próprio (`HangingCloth`). Dano e recargas são o primeiro chute, para acertar jogando.

- **Q, Disco Partido:** 1,7 no primeiro atingido; quebra em seis pedaços de 0,45, um para cada inimigo a até 9 m, ou todos no mesmo se ele estiver sozinho. Recarga de 6 s.
- **E, Eclipse:** círculo de 4,4 m por 7 s. Quem está dentro anda pela metade e recebe 25% a mais de dano (`Enemy.curse`); não acumula. Recarga de 14 s.
- **F, Estrela Arrancada:** 4,4 em 4 m, no momento em que o cajado bate no chão. Recarga de 15 s.
- **R, Órbita Final (suprema):** seis planetas de 1,5 em 2,7 m e o último, com anéis, de 5,0 em 5,4 m. A câmera olha um pouco para cima enquanto eles se formam. Recarga de 45 s.
- **Aparências:** Cinza, Tempestade e Brasa. Não tem um segundo corpo, como as outras classes.
- **Código:** `scenes/player/crow_mage/` (cada habilidade é um `Rite`), `data/attacks/crow_*.tres`, sons por `tools/make_crow_sounds.js`, ícones por `art/crow_icons.py`, testes em `tests/test_crow_mage.gd`. Ver com `tools/film.sh -- crow_film`. História das ideias e dos créditos em `docs/QUEBRA_COROAS.md`.

**Lutador, suporte agressivo:** ele ajuda o grupo batendo. O chão que ele quebra fica no mapa por até dois minutos (`GroundScars`; no máximo 8 buracos, e um golpe bem maior engole o buraco pequeno).

- **Abalo:** fecha a Brecha. O chão fica em brasa por 8 s, e cada aliado que pisa nele recebe Força uma vez.
- **Pedrada:** arranca um pedaço do chão e joga até 13 m. Quem é atingido fica com Brecha. Tirada de terreno já quebrado, a pedra é 35% maior e mais forte.
- **Investida:** corre 7,5 m de ombro levando os leves junto e termina num impacto que fecha a Brecha e dá Escudo ao grupo. Recarga de 11 s.
- **Grito de Guerra:** (efeito novo aprovado pelo dono em 01/01/2027, só visual: `GroundBurst`, em `scenes/effects/burst/`; filmar com `tools/cry_film.gd`) quebra o chão em volta, atordoa e abre Brecha em todos; o grupo recebe Força de 30% por 10 s e Pressa, mesmo sem inimigo por perto. Recarga de 45 s.

As esquivas têm a mesma distância, os mesmos 28 ticks e a mesma proteção em todas as classes; só o movimento muda: rolamento (Guerreiro), passo baixo com a guarda alta (Lutador), arranque reto com vento (Ninja), dobra com a foice aberta (Ceifador) e almas (Necromante): o corpo dele fica para trás, morto, e se despedaça, enquanto ele corre invisível e se junta de novo no ponto final (`step` em `HeroClass`). O campo `contact` do ataque diz em que ponto do clipe a arma chega ao alvo, e o clipe é acelerado ou freado para isso cair no tick do dano.

### Equipamento visual (pedido do usuário em 25/12/2026)

Cada peça é um `GearData` em `data/gear/`, com cena própria e um encaixe por classe (`GearFit`). Peça nova entra pelo `catalog.tres`, sem mexer no código. O visual da arma não muda atributos; as asas, sim. Três pares de asas: Anjo Caído, Esqueléticas e Cristal; podem ser ocultadas, e o bônus continua. Tudo fica salvo.

**Poder das asas (pedido do dono em 01/01/2027, branch `asas`):** cada par dá um bônus. Anjo Caído: +8% de dano. Esqueléticas: -8% de dano recebido. Cristal: habilidades, menos a suprema, recarregam 10% mais rápido. Cada golpe que acerta vale 1 de carga, e cada morte mais 1; com 24 as asas **despertam** por 8 s: abrem, ganham um espectro maior de luz e o bônus dobra. Sem acertar por 10 s, a carga cai 1 por segundo. O quadro das asas fica antes dos buffs na tela. Números em `data/gear/wings_*.tres` e em `scenes/player/gear/wing_powers.gd`; luz em `scenes/gear/wing_power.gdshader`. Fotos: `tools/film.sh -- wings_look <nome> [classe]`.

**Asas nas costas (pedido do dono em 27/12/2026):** a raiz fica presa ao tronco, entre as escápulas, e inclina com ele. `GearFit.rooms` diz a altura e a distância para cada armadura: a peça central afunda até 3 cm na placa (6 cm no Anjo Caído, que só encosta pela ponta). Com a espada guardada, as asas deslizam para trás e encostam na espada (`rest_room`). Na corrida com a espada no ombro, a asa direita se recolhe para a lâmina passar. `tools/wing_fit.gd` fotografa; `art/wing_fit.py` e `art/wing_seat.py` medem. `tools/wings_square.gd` fotografa as seis classes na praça. Toda classe nova precisa de um encaixe (`GearFit`) em cada par de asas; sem ele as asas caem nos pés, e um teste acusa. Na esquiva em sombra do Algoz, as asas escurecem, somem e voltam com ele.

### Impacto (pedido do usuário em 26/12/2026)

`Impact` calcula pausa, tremor, empurrão e inclinação do corpo no mesmo lugar, pelo golpe, pela massa do inimigo e pelo crítico. Inimigo comum morto vira ragdoll, até 6 ao mesmo tempo; os colossais caem com animação própria. O tremor vai de 0 a 100% na pausa.

**Recuo dos golpes comuns (aprovado pelo dono em 30/12/2026):** cada ponto de `knockback` de um golpe do combo leva um corpo comum 0,22 m para trás (Golpe 1 do Guerreiro 0,2 m para 0,7 m; final do combo 1,5 m para 2 m). Quem é pesado recua menos. Quem já está atacando recua metade e não para, e o aviso no chão vai junto; salto e investida não mudam de lugar. Habilidades continuam com o empurrão próprio.

### Efeitos das classes (pedido do usuário em 26/12/2026)

70 folhas animadas, 14 por classe, em `assets/fx/`. São lidas quando a classe é escolhida, nunca no meio da luta. Até 8, 16, 32 ou 48 ao mesmo tempo, conforme a qualidade (Baixa, Média, Alta, Ultra). As folhas laranja do Guerreiro foram puxadas para aço, porque laranja no chão é aviso de perigo. As que não têm golpe próprio esperam as próximas habilidades e podem ser vistas na sala de testes.

### Controles

| Ação | Teclado e mouse | Controle |
|---|---|---|
| Mover / câmera | WASD / mouse | Analógicos |
| Andar devagar | Segurar Shift | Analógico até 55% |
| Atacar (segurar repete) | Botão esquerdo | RB ou RT (R1 ou R2) |
| Habilidades 1 a 4 | Q (ou botão direito), E, F, R | Segurar LT (L2) e apertar X, Y, B ou A (□, △, ○, ✕). A é a suprema |
| Trocar de arma | Seta para a direita | Direcional para a direita |
| Trocar de amuleto | Seta para a esquerda | Direcional para a esquerda |
| Esquivar | Espaço | B (○) |
| Beber o frasco escolhido | 1 | X (□) |
| Escolher o frasco | Seta para baixo | Direcional para baixo (segurar volta à vida) |
| Zoom | Roda do mouse | Segurar LB (L1) e direcional para os lados |
| Travar a mira | C ou botão do meio | R3 |
| Trocar o alvo travado | Roda do mouse | Toque lateral no analógico direito |
| Guardar ou sacar a espada | X | L3 |
| Interagir | G | Y (△) |
| Equipar o item do cartão | V | A (✕) |
| Escolher melhoria | T | Direcional para baixo |
| Inventário / pausa | Tab / Esc | View / Menu |

**Controle no estilo Elden Ring (pedido do dono em 31/12/2026, junto ao `main` por ordem dele):** com LT seguro, cada botão da frente é uma habilidade, e nada do que ele faz sozinho. No mesmo dia, a escolha pela seta para cima saiu, a pedido do dono, porque obrigava a largar o analógico na luta; essa seta fica livre. As setas dos lados trocam a arma e o amuleto, no meio da luta; durante um golpe, a troca espera ele acabar. O teclado continua com uma tecla para cada habilidade.

**Cinto:** equipar uma arma ou um amuleto não transforma mais o antigo em ouro: ele vai para o cinto. São até três de cada, contando o que está em uso; com o quarto, o mais fraco vai para a mochila, e só vira ouro se não servir para nada. As peças de armadura trocadas vão para a mochila. A seta troca o primeiro amuleto; o segundo se muda no inventário. Um achado só conta como melhor se passar o mais forte do cinto. O cinto é salvo.

**Frascos (aprovados pelo dono em 31/12/2026; números escolhidos pelo Claude, falta ele jogar):** cada um tem a sua espera, contada mesmo quando outro está escolhido.

| Frasco | O que faz | Espera |
|---|---|---|
| Vida | Recupera metade da vida (como antes) | 20 s |
| Recarga | Deixa as quatro habilidades prontas na hora; não gasta se todas já estiverem prontas | 90 s |
| Força | Golpes 25% mais fortes por 12 s, só em quem bebe | 45 s |

**Nomes dos botões:** a tela mostra os nomes do Xbox ou do PlayStation conforme o controle que foi apertado por último; um controle desconhecido, ou um que se apresenta como Xbox por programa, mostra os do Xbox.

**Modo combate e modo relaxado:** o jogo começa em combate, com a espada na mão direita, baixa e na diagonal à frente das pernas (foto de referência de 25/12). A tecla alterna para o modo relaxado, com a espada nas costas (guardar leva 26 ticks, sacar 22). É só visual: velocidade, dano e defesa não mudam. Atacar ou usar o Giro no modo relaxado saca na hora, sem atrasar o golpe, e volta ao modo combate. Esquivar e apanhar não mudam o modo.

Correr é o movimento normal; andar é opcional. Sem pulo, disparada, bloqueio, mana, ou vigor.

### Ações do jogador (em ticks)

| Ação | Início | Ativo | Recuperação | Próximo golpe após | Dano | Forma |
|---|---:|---:|---:|---:|---:|---|
| Golpe 1 | 8 | 3 | 14 | 8 | 1,0x | Arco 120°, 2,5 m |
| Golpe 2 | 8 | 3 | 14 | 8 | 1,0x | Arco 120°, 2,5 m |
| Golpe 3 | 12 | 4 | 20 | 14 | 1,6x | Arco 180°, 3,0 m, empurra |
| Giro | 8 | 4 | 14 | - | 2,0x | Círculo de 3,5 m, recarga 4 s |
| Investida | 6 | 12 | 10 | - | 2,5x | Corredor 6 x 2 m, recarga 7 s |

**Quatro habilidades por classe, teclas Q, E, F e R (pedido do usuário em 29/12/2026, como no LoL; o W continua andando).** Os números ficam para itens de uso: hoje só a poção, no 1. A do R é a mais forte. O Guerreiro é o primeiro; as outras classes ainda têm só a 1.

| Guerreiro | Preparo | Volta | Dano | Recarga | O que faz |
|---|---:|---:|---:|---:|---|
| 1 Redemoinho | 8 | 14 | 2,0x | 4 s | Círculo de 3,5 m |
| 2 Golpe Atordoante | 28 | 27 | 2,2x | 8 s | Giro no ar e pancada no chão à frente (2,9 m). Atordoa por 2,2 s; líderes 1,3 s; Rei 0,8 s |
| 3 Empalar | 16 | 72 ou 43 | 1,2x + 3,2x | 10 s | Avança até 3,6 m e atravessa um inimigo. Leve (massa até 1,5): é erguido e arremessado, e só o arremesso mata. Pesado: a lâmina torce dentro dele |
| 4 Queda da Coroa | 63 | 46 | 7,0x | 45 s | Salto de até 7 m que esmaga 5,6 m em volta. Nada o fere nem o interrompe |

Os números são ponto de partida e faltam ser julgados por alguém jogando. Se o herói leva um golpe enquanto ergue alguém, o inimigo cai no chão sem dano. Medição das animações: `art/check_motion.py`. Filme: `tools/skill_film.gd`.

**[Conta]** Um combo leva 76 ticks com a pausa de impacto: 2,8x o Ataque por segundo contra um alvo, sem habilidades nem crítico.

- **Esquiva (rolamento):** 28 ticks (0,47 s), 4,8 m, invencível nos ticks 1 a 18, recarga de 54 ticks contada do início (50 foi testada e recusada pelo dono em 30/12/2026). Sai rápido e termina no passo da corrida; ataque pode sair a partir do tick 24. Cancela tudo e atravessa inimigos comuns. Com a mira travada e sem direção, rola para longe do alvo. Eram 18 ticks e 4,5 m; ficou mais lento a pedido do usuário em 25/12/2026.
- **Saída do rolamento (pedido do dono em 30/12/2026, aprovado por ele jogando):** do tick 20 em diante o Guerreiro já sai do agachamento correndo ou, sem direção apertada, freando com um passo. Só a imagem mudou: distância, proteção e recarga são as mesmas.
- **Virada com peso (mesmo pedido):** nas seis classes pesadas a meia-volta correndo leva cerca de 0,55 s, com começo e fim suaves. A cabeça olha primeiro, o peito vai atrás e o quadril chega por último (`turn_lead.gd`). O corpo só inclina pelo empurrão real (arrancar, frear, curva), não por girar.
- **Buffer:** uma vaga, 10 ticks, o último comando vence. Giro ou esquiva com mais de 10 ticks de recarga não ocupam a vaga, para apertar à toa não travar o ataque.
- **Movimento:** 6 m/s, giro quase imediato. Andando: 35% disso (2,1 m/s). O ritmo dos passos segue a velocidade no chão.
- **Crítico:** 10% de base, dano x2, teto de 50%.
- **Pausa de impacto:** 2 ticks nos golpes 1 e 2; 4 no golpe 3, nas habilidades e no crítico. Uma vez por ataque, com contador próprio.
- **Câmera lenta:** só na morte do chefe (0,5 s). É o único uso de `Engine.time_scale`.
- **Dano recebido:** o jogador fica invencível por 20 ticks. Só golpe pesado derruba.
- **Poção:** infinita, cura 50%, recarga de 20 s, não trava o movimento. O herói leva um frasco à boca e joga o vidro fora; é só a pose, a vida vem na hora do botão, e golpe ou esquiva a interrompe.

### Mira assistida

0. A direção é a do movimento, no teclado e no controle. Com a mira travada, o golpe vai no alvo travado se ele estiver a até 4,5 m; sem direção, vai para o lado dele.
1. Com direção apertada: inimigos a até 4,5 m e 60° dessa direção. Sem direção: o mais próximo, dando preferência aos que estão na tela.
2. Descartar quem está atrás de parede.
3. Menor nota vence: `0.7 * angulo/60 + 0.3 * distancia/4.5`, com 0,15 de vantagem para o alvo atual. Sem direção, só a distância conta.
4. Girar e avançar até 2 m, parando a 1,5 m do alvo. Sem alvo, avançar 0,4 m.
5. Anel no chão sob o alvo. Pode ser desligada nas opções.

### Trava de mira (pedido do usuário em 25/12/2026)

- Apertar trava e apertar de novo solta. Escolhe entre quem está na tela, a até 16 m e sem parede no meio: primeiro o forte (chefe ou Capataz) a até 14 m; sem forte por perto, o mais próximo.
- A câmera gira sozinha para manter o alvo à frente e o herói parado olha para ele. O jogador ainda inclina a câmera.
- Alvo que cai passa a trava para o próximo. Solta sozinha a mais de 21 m ou depois de 90 ticks com parede no meio.
- Marca branca no peito do alvo, sempre do mesmo tamanho na tela.
- Alvo que voa: a câmera olha para cima, afasta e gira com folga; golpes de longe sobem até ele (detalhes em `docs/DRAGOES.md`; à espera da aprovação do dono).

### Acerto

Jogador e inimigos usam a mesma consulta por forma, filtrada por ângulo e parede. O dano nunca depende da malha da espada nem da animação.

**[Fato]** `intersect_shape` devolve no máximo 32 resultados se nada for dito [1], e `collide_with_areas` vem desligado (conferido no Godot 4.8 instalado). Portanto: `max_results = 64`, `collide_with_areas = true`, `collide_with_bodies = false`.

### Câmera

- Distância de 7 m (9 m no chefe), encurtada por consulta de forma própria em `_process` (o `SpringArm3D` só atualiza a 60 Hz e tremia perto de parede em monitor mais rápido), inclinação inicial de -35°, limites de -60° a -15°. Folhagem e bordas decorativas ficam fora da máscara de colisão dela.
- Ligar a interpolação de física 3D. **[Fato]** A documentação orienta mover a câmera em `_process`, seguindo `get_global_transform_interpolated()` do alvo, com a interpolação desligada no nó que gira [2]. Ao teleportar o jogador, chamar `reset_physics_interpolation()`.
- Aproxima na hora quando há parede e volta a 4 m/s. Campo de visão de 60°.
- **Combate mais solto, aprovado pelo dono em 30/12/2026:** zoom do jogador de 4,5 a 9 m, em passos de 0,5, padrão de 6,5 m, salvo nas opções. Roda do mouse, ou direcional para os lados no controle; com a mira travada, a roda continua trocando de alvo. O tremor virou uma onda com 60% da força, em vez de um lugar sorteado por quadro. Pausa pesada de no máximo 67 ms (antes 85); no crítico, segue em 85.
- **Comandos (mesma aprovação):** habilidade apertada durante um golpe do combo espera o golpe terminar; durante outra habilidade, espera 24 ticks. Um clique de ataque não toma o lugar dela. A esquiva encerra a pausa do impacto.
- **Emenda (mesma aprovação):** a esquiva não apaga mais uma habilidade. Pedida no preparo, espera a habilidade sair e então corta o resto. Outra habilidade corta a recuperação 2 ticks depois de a anterior, ou o golpe do combo, terminar o que veio fazer (`_done_at`). Preparo, dano e recarga não mudaram. Nos golpes do combo a esquiva continua cortando na hora. Quem cai ou é agarrado perde o comando guardado.
- **Peso (mesma aprovação):** o Algoz passou a ter peso no corpo, e a Ninja troca de golpe com passagem de pose. Sem alvo perto, 75% da corrida entra no golpe e se apaga em 12 ticks. O corpo inclina de leve ao arrancar e parar também durante o golpe.
- **Avanço e giro do golpe (mesma aprovação):** nos golpes comuns de Guerreiro, Lutador, Algoz e Sineira, com alvo, o avanço ganha velocidade e freia no contato, partindo da velocidade de quem chega. A distância e o tick do golpe não mudam. No preparo, o golpe gira atrás do alvo a 4 rad/s, até 20° para cada lado, e trava 3 ticks antes do contato.
- **Engasgos (mesma aprovação):** o save é escrito em segundo plano (`Session.finish_saving` espera terminar ao sair e antes de ler); o bando nasce um inimigo por tick; na primeira caçada, `Rehearsal` mostra inimigos e efeitos uma vez atrás da cortina.
- **É a única câmera do combate.** A vista de cima e a tecla de troca saíram em 25/12/2026, por escolha do usuário. A exceção, aprovada em 30/12/2026, existe só no lobby: ver "Visão de cima do lobby", na seção do Céu Cativo.

## 5. Progressão

**Dois atributos:** Ataque e Vida. **Nível 1 a 30**, automático: +5 Ataque, +40 Vida e vida cheia, sem pausar.

```gdscript
class_name Formulas
extends RefCounted

const RARITY_MULT: Array[float] = [1.0, 1.12, 1.25, 1.4]

static func item_level(hero_level: int, danger: int) -> int:
	return hero_level + 2 * (danger - 1)

static func item_power(level: int, rarity: int, quality: float) -> int:
	return roundi(100.0 * pow(1.10, level - 1) * RARITY_MULT[rarity] * quality)

static func attack(level: int, weapon: int, amulet: int, forge: int, bonus := 0.0) -> float:
	return (5.0 * (level - 1) + (weapon + 0.5 * amulet) * (1.0 + 0.03 * forge)) * (1.0 + bonus)

static func max_health(level: int, armor: int, amulet: int, forge: int, bonus := 0.0) -> int:
	return roundi((400.0 + 40.0 * (level - 1) + (armor + 0.5 * amulet) * (1.0 + 0.03 * forge)) * (1.0 + bonus))

static func danger_health(danger: int) -> float:
	return 1.0 if danger <= 1 else 2.2 * pow(1.22, danger - 2)

static func danger_damage(danger: int) -> float:
	return 1.0 if danger <= 1 else 1.5 * pow(1.17, danger - 2)

static func xp_to_next(level: int) -> int:
	var step := mini(level, 30) - 1
	return roundi((40.0 + 30.0 * step + 40.0 * step * step + 1.3 * step * step * step) / 10.0) * 10

static func forge_cost(forge: int) -> int:
	return roundi((60.0 + 20.0 * (forge + 1) + 7.0 * (forge + 1) * (forge + 1)) / 10.0) * 10  # preço de 02/01/2027; as tabelas abaixo são do preço antigo
```

Este código foi executado no Godot 4.8 e gerou as tabelas abaixo.

- `dano causado = Ataque x golpe x lâmina x crítico`. Inimigo não tem defesa.
- `dano recebido = golpe x clareira x Perigo x modo Tranquilo`.
- Bônus percentuais do mesmo atributo somam entre si.

| Nível | XP acumulada | Item comum | Raro | Épico | Lendário |
|---:|---:|---:|---:|---:|---:|
| 1 | 0 | 100 | 112 | 125 | 140 |
| 3 | 110 | 121 | 136 | 151 | 169 |
| 5 | 340 | 146 | 164 | 183 | 205 |
| 8 | 910 | 195 | 218 | 244 | 273 |
| 10 | 1.440 | 236 | 264 | 295 | 330 |

(Valores no Perigo 1, com qualidade 1,0.)

**XP:** comum 10, Capataz 30, chefe 250. A primeira volta dá 940: nível 7 antes do chefe, **8 depois dele** e 10 durante a segunda volta. Do 10 em diante, cada 250 XP solta um item. Capangas chamados pelo chefe não dão XP nem item, para não virarem farm.

### Mundo aberto: níveis, raridade dos inimigos e farm (30/12/2026, pedido do dono)

Vale sobre o que esta seção diz de XP. Regras em `Formulas`, `MobRank` e `WorldAreas`; testes em `tests/test_levels.gd`; tempos em `tests/sim_levels.gd`.

- **Combate normal não solta item:** só XP e moedas. Os itens novos vêm depois, com outra regra.
- **Áreas:** cada parte do mundo tem um nível base (`scripts/world_areas.gd`), e os inimigos dela têm esse nível ou até 2 a mais. Hoje há uma só, de nível base 3, porque o herói sai do castelo perto do nível 4.
- **Raridade do inimigo:**

| Raridade | Cor | Chance | Vida | Dano | XP | Moedas |
|---|---|---:|---:|---:|---:|---:|
| Comum | verde | 86,5% | 1,0 | 1,0 | 1,0 | 1 |
| Incomum | azul | 11% | 1,6 | 1,15 | 2,5 | 2 |
| Raro | dourado | 2% | 2,8 | 1,3 | 6,0 | 5 |
| Épico | vermelho | 0,5% | 5,0 | 1,5 | 15,0 | 12 |

- **Diferença de nível:** cada nível a mais dá 7% a mais de dano em quem está abaixo. Inimigo mais de 2 níveis abaixo do herói perde 20% da XP por nível, até sobrar 5%; acima do herói, dá 5% a mais por nível, até 25%.
- **Os bandos voltam** 5 minutos depois de cair, e só com o herói longe. A força não sobe a cada bando vencido: só os contratos do Bispo somam níveis ao nível da área.
- **Cair:** o herói levanta na última fogueira em que chegou, qualquer uma delas. Sem ter chegado a nenhuma, volta ao Sky Lobby.
- **Preço da forja:** revisto em 02/01/2027; ver "Ouro: forja e mercador".
- **Tempo de farm [Conta, com suposições escritas na simulação]:** até o nível 10, cerca de 45 min; ao 20, 5,6 h; ao 30, 18 h. Supõe uma área nova a cada 4 níveis, que ainda não existem, e só a arma inicial.
- **Barra de XP (esboço, à espera do dono):** dez elos de ferro que se enchem de ouro velho, com a ponta em brasa; no fim, o selo do próximo nível; embaixo, quanto falta. O XP ganho entra mais claro, e subir de nível corre como luz pelos elos. `ui/hud/xp_bar.gd`; fotos: `tools/xp_look.gd`.

### Builds: pontos gastos na fogueira (30/12/2026, pedido do dono; caminhos e números aprovados por ele)

O nível sobe sozinho na luta e dá 1 ponto (29 no nível 30). Os pontos só se gastam numa fogueira do mundo aberto. Quatro caminhos, até 10 pontos em cada: dá para fechar dois e sobrar 9. Regras em `scripts/build.gd`, tela em `ui/screens/build_screen.gd`, testes em `tests/test_build.gd`.

| Caminho | A cada ponto | Com 5 pontos | Com 10 pontos |
|---|---|---|---|
| Carrasco | +1,5% de chance de crítico | +25% de dano em quem tem menos de 30% da vida | Matar com crítico corta pela metade a espera das três primeiras habilidades |
| Ruptura | As três primeiras habilidades voltam 2,5% mais rápido | Fechar uma Brecha bate 25% mais forte | Fechar uma Brecha explode em 3,5 m (100% do Ataque) |
| Sangue | +2% de dano com menos da metade da vida | Matar cura 3% da vida | O golpe que mataria cura 25% da vida, a cada 90 s |
| Muralha | +3% de vida máxima | Recebe 12% menos dano | Ser atingido dá um Escudo; se ele quebra, explode em 3,5 m |

- **Pegar os pontos de volta:** na fogueira, todos de uma vez, por 40 de ouro vezes o nível.
- **Fogueiras:** oito, em lugares fixos (`scripts/world_fires.gd`). Descansar enche a vida, devolve a poção, salva e abre os caminhos. Quem cai volta na última fogueira em que chegou. O jogo continua salvando sozinho.

### Melhorias: 1 de 3 cartas

Nos níveis 3, 5, 7 e 9. Seis cartas, cada uma escolhida no máximo uma vez; sempre restam ao menos três. Um aviso aparece e o jogador abre quando quiser; a tela pausa. Nenhuma carta é ruim, então não há como errar.

| Carta | Efeito |
|---|---|
| Mão Pesada | +15% de Ataque |
| Casca Grossa | +20% de Vida |
| Golpe de Sorte | +10 pontos na chance de crítico |
| Sede | Matar cura 2% da vida |
| Estouro | Inimigos mortos explodem: 50% do Ataque em 2,5 m, sem reação em cadeia |
| Pé Leve | +10% de velocidade de movimento |

## 6. Itens, loot e ouro

### Regra central

**Itens novos (lista do Guerreiro aprovada pelo dono em 31/12/2026).** Nomes, efeitos e sorteio completos: `docs/ITENS.md`. Os efeitos de armas, sets e amuletos ainda não estão no jogo.

Arma e armadura mostram **um número: Poder**.

- **Arma:** Poder vira Ataque.
- **Armadura:** elmo (25%), peitoral (50%) e manoplas (25%); a soma vira Vida. Cada peça aparece sozinha no herói, e dá para misturar sets.
- **Amuleto:** dois espaços, sem Poder; nunca dois iguais.

O jogador começa com a espada Ferro da Ronda de Poder 100 e o set da Águia Comum. O Poder cresce 4% do valor inicial por nível. A qualidade sorteada vai de 0,95 a 1,05.

| Raridade | Multiplicador | Sinal no chão |
|---|---:|---|
| Comum | 1,00 | Verde, círculo, sem feixe, som curto |
| Incomum | 1,12 | Azul, losango, feixe baixo, 2 notas |
| Raro | 1,25 | Dourado, estrela, feixe alto, acorde |
| Épico | 1,40 | Vermelho, coroa, feixe até o céu, som único, música abaixa |

O item cai, sobe a 0,95 m e gira acima dos corpos. O símbolo fica gravado em luz no chão, com o feixe atrás do item, e se apaga no lugar quando o item voa até o jogador. Fotos: `tools/loot_shots.gd`.

### Variações da arma

Mesmo tipo (espada), três lâminas. O dano por golpe compensa a velocidade, para o Poder nunca mentir. A diferença é só sensação.

| Lâmina | Velocidade | Alcance | Dano por golpe |
|---|---:|---:|---:|
| Equilibrada | 1,00 | 1,00 | 1,00 |
| Leve | 1,20 | 0,95 | 0,83 |
| Larga | 0,85 | 1,20 | 1,18 |

Vale só para o combo; Giro e Investida ignoram a lâmina.

### De onde cai

Inimigo comum solta ouro, experiência e orbe, nunca item.

| Origem | Item | Comum / Incomum / Raro / Épico | Ouro | Orbe (cura 15%) |
|---|---|---|---:|---:|
| Comum | - | - | 5 | 10% |
| Líder de bando | 25% | 55 / 33 / 10 / 2 | 15 | 30% |
| Baú | 1 | 40 / 42 / 15 / 3 | 40 | - |
| Chefe | 1 peça de set, e 35% de arma ou amuleto | 0 / 60 / 32 / 8 | 150 | - |

**Contra azar (salvo no arquivo):** o chefe dá primeiro as peças que faltam, então três vitórias fecham um set. Depois de 8 peças de chefe sem Épico, a nona é Épica. Medir com `tests/sim_loot.gd`.

**Save antigo:** arma e armadura viram os itens novos, com o Poder do nível delas; amuleto antigo vira ouro. O arquivo de antes fica guardado ao lado (`.v2.json`).

### Coleta e inventário

- Ouro e orbes voam até o jogador a 4 m. Itens saltam, ficam 0,6 s no chão (lendário, 1,2 s) e também voam.
- **Luz da coleta (aprovada pelo dono em 30/12/2026, sem som novo):** a XP é paga na morte, e fios de luz dourada saem do corpo e entram no herói em 0,75 s; a barra enche quando chegam, com "+N XP" somando ao lado. Ouro, cura e item deixam rastro. Item gira em volta do herói na cor da raridade: raro tem anel no chão, épico tem clarão, lendário tem o círculo dourado. No máximo 12 mortes com fios ao mesmo tempo. Filmar: `tools/collect_film.gd`.
- **Melhor:** cartão lateral por 6 s com seta verde "▲ +18 Poder". Uma tecla equipa. Ignorado, vai ao inventário.
- **Sem uso:** arma simples mais fraca e repetido mais fraco viram ouro na hora, com aviso discreto. Peça de outro set, arma com efeito e amuleto ficam na mochila, e o que sai do corpo volta para ela se ainda servir.
- Reciclagem: 5, 12, 30 e 100 de ouro por raridade.
- Inventário: 6 espaços (arma, elmo, peitoral, manoplas e dois amuletos) e 20 vagas, uma tela, botão "Equipar melhores". Cheio, o mais fraco vira ouro.
- **Tela nova (aprovada pelo dono em 30/12/2026; desenho do pacote que ele trouxe do GPT):** equipados e aparência à esquerda, o herói de verdade no meio, mochila e comparação de Poder à direita. O herói gira arrastando o mouse ou no analógico direito e aproxima na roda. O cartão de item ficou menor, embaixo à direita, sem a história. Item sem desenho próprio usa o ícone do tipo; arma usa o da classe.
- Opção "equipar sozinho", desligada por padrão.
- **Skins (aprovadas pelo dono em 30/12/2026):** a peça equipada muda o herói, e uma skin pode ficar por cima dela. A skin só muda o visual: Poder, Vida e Ataque continuam os da peça.
  - Abre no inventário, clicando na arma ou na armadura, ou em "Aparência". As skins ocupam o lugar da mochila. Passar por uma mostra no herói na hora, até bloqueada; clicar veste. "Sem skin" volta a mostrar a peça.
  - Ganha-se a skin ao achar a peça uma vez, mesmo que ela vire ouro. Livres desde o início: a primeira armadura de cada classe, a Ruína dos Reis e as mãos livres do Lutador. Prêmio de missão entra por `Session.learn_skin`.
  - Armadura: três visuais por classe (Comum e Rara, Épica, Lendária). No Guerreiro mudam as placas; nas outras, a cor de pano, couro e metal, sem tocar na pele. O brilho da gema segue a raridade da peça. O Veredito do Algoz separa as partes: placas de aço escuro, filete de ouro e casaco vermelho.
  - Arma: o Guerreiro mostra a espada equipada (a Ruína dos Reis deixou de cobrir todas e virou skin). As outras classes ainda têm um modelo de arma só.
  - Cada classe guarda a sua escolha no save. Lista e cores em `scripts/gear/gear_skin.gd`; figuras: `tools/skin_icons.gd`; fotos: `tools/film.sh -- skin_look`.
  - **Vulto (Algoz, aprovado pelo dono em 01/01/2027):** aparência a mais, com o corpo atual do Algoz todo feito de sombra viva, mancha escura no chão, fumaça negra e olhos acesos. Só visual, sem bônus. Livre desde o começo. O Juiz Negro continua.
  - **Armaduras novas das classes (aprovadas pelo dono em 31/12/2026):** Urso de Ferro (Lutador), Sombra sem Nome (Ninja), Rei sem Rosto (Ceifador), Rei Enterrado (Necromante), Juiz Negro (Algoz) e Auréola Quebrada (Sineira). Cada uma troca o corpo inteiro (`GearSkin.BODIES`), com os ossos e os movimentos da classe; os visuais de antes continuam. Vêm liberadas desde o começo. O Guerreiro não ganhou. **A Ninja nova é o visual padrão da classe (decisão do dono em 31/12/2026)**, também nas cores Lua Azul e Lua de Sangue; a antiga ficou como a aparência "Noite". Detalhes em `docs/ESBOCOS.md`.

### Ouro: forja e mercador (aprovado pelo dono em 30/12/2026)

- **Forja, no Sky Lobby:** "Reforçar equipamento" dá +3% no Poder dos três espaços e continua valendo ao trocar de item. **Preço de 02/01/2027:** `60 + 20n + 7n²`: 90, 130, 180, 250, 340... (antes, 30% a mais por vez). **Limite: um reforço por nível do herói** (`Formulas.forge_limit`). Até o 10 são cerca de 4.400 de ouro; até o 30, 77 mil. O ferreiro também traz uma peça antiga ao nível do herói por 40 de ouro por nível.
- **Mercador** (`scripts/market.gd`): poção de reserva por 30, no máximo três, usada com a mesma tecla enquanto a poção própria recarrega (1,5 s entre uma e outra), e fica até ser usada. Tônicos que valem uma saída, até voltar ao lobby: força (+12% de ataque, 60), vigor (+15% de vida, 60) e sabedoria (+20% de XP, 50). **Desde 02/01/2027** os preços crescem com o nível e há a Relíquia lacrada (120 no nível 1): item do nível do herói, sem dizer qual.

### Missões do quadro (aprovado pelo dono em 30/12/2026)

- Três por vez (`scripts/missions.gd`), guardadas no save. Cumpre-se no mundo aberto, e o prêmio em ouro e XP se recebe no quadro; outra entra no lugar. Cada nível do herói paga 20% a mais.
- Vencer 3 bandos (60 de ouro, 40 XP), derrotar um líder (80, 60), derrotar 15 inimigos (60, 50), bando da Casa da Vigília (50, 40), baú (40, 30), bando do fundo da mata (100, 80). "Ajude numa batalha" (70, 50) está escrita e desligada: as batalhas ainda estão na branch `batalhas`.

### Telas da forja, do mercador e do quadro (30/12/2026, à espera do dono)

- `ui/square/`, com as letras, linhas e quadros do inventário. A câmera vai até o ferreiro ou o mercador, que continua vivo, e a página fica à esquerda. O quadro são três contratos de pergaminho; o cumprido leva o selo de cera da Coroa.
- Fotos: `tools/market_look.gd` com `--shops`. Tônicos coloridos: `tools/market_art.gd`.

### Bandos do mundo aberto (aprovado pelo dono em 30/12/2026)

- Dez bandos (`Expedition.PACKS`), três com líder (fundo da mata, encosta oeste e sul): Capataz, Guardião da Ruína e Capataz das Correntes. Um bando vencido volta depois de 5 minutos, só com o herói a mais de 90 m. Quem volta não deixa o mundo mais difícil de novo. O bando dos três ladrões fica em (27, 529), perto da entrada: o lugar antigo dele é o da Fortaleza.
- Os lugares saíram de `tools/pack_places.gd`: planos, secos, sem troncos a menos de 10 m, com caminho até a estrada e longe das clareiras das batalhas. O fundo do vale, depois de z = 945, não tem caminho para os inimigos.
- XP, moedas e força por área ficam com a branch `niveis`.

### Morte

Volta em até 3 s ao último ponto seguro, com vida e poção cheias. Itens no chão são coletados antes. Clareira concluída continua concluída; a não concluída recomeça. O chefe recomeça com vida cheia e o retorno é na porta dele.

## 7. Perigo: o motor do farm

Vencer o chefe libera o Perigo seguinte. O totem oferece "Nova volta (Perigo N+1)", já selecionado, e "Repetir Perigo N".

| Perigo | Vida inimiga | Dano inimigo | Nível do item no nível 10 | Item comum |
|---:|---:|---:|---:|---:|
| 1 | 1,00 | 1,00 | 10 | 236 |
| 2 | 2,20 | 1,50 | 12 | 285 |
| 3 | 2,68 | 1,76 | 14 | 345 |
| 4 | 3,27 | 2,05 | 16 | 418 |
| 5 | 3,99 | 2,40 | 18 | 505 |

A fórmula não tem teto, mas a primeira entrega só é balanceada até o Perigo 5. Se alguém ficar preso, **Tranquilo** (opções) reduz o dano recebido em 40% sem mexer no loot.

### Simulação do ciclo [Conta]

4.000 jogadores simulados no Godot com as regras acima. Premissas: melhoria equipada na hora, carta de Ataque primeiro, 2 inimigos atingidos por golpe, 60% do tempo batendo, 1,8x o Ataque por segundo no chefe, sem crítico, habilidades, poderes lendários nem mortes. Os tempos de luta são **estimados**.

| Volta (Perigo) | Itens | Melhorias | Maior espera por melhoria (mediana / pior 10%) | Golpes no comum | Chefe | Duração |
|---|---:|---:|---:|---:|---:|---:|
| 1 (1) | 21 | 17 | 92 / 97 s | 3, depois 2 | 62 s | 6,2 min |
| 2 (2) | 21 | 11 | 109 / 117 s | 2 | 78 s | 4,4 min |
| 3 (3) | 24 | 8 | 110 / 127 s | 2 | 70 s | 4,2 min |
| 5 (5) | 24 | 7 | 114 / 134 s | 1 a 2 | 69 s | 4,1 min |
| 8 (8) | 24 | 8 | 114 / 136 s | 1 a 2 | 66 s | 4,0 min |

**Leitura:** o farm segue rendendo sem secar, e a maior espera é a luta do chefe, que termina em chuva de loot. O ouro paga cerca de 4 reforços na primeira volta e 1 a 2 por volta depois. Falta medir os tempos reais. Refazer a simulação em `tests/sim_loot.gd` no marco M4.

## 8. Mapa da área

Área fixa em anel, a céu aberto: bosque com cemitério e ruínas do reino. Nada é sorteado no cenário. 1 unidade = 1 m; norte é -Z.

```text
                     NORTE (-Z)
  [TORRE]    [L3 PÁTIO REAL]==[C3]==[L2 CEMITÉRIO]
                    |                    |
                  [C4]                  [C2]
                portão P                 |
 [K TRONO]=[J]=[A ACAMPAMENTO]==[C1]==[L1 BOSQUE][S1]
       portão B      |
                 [T TRILHA] início
```

| Bloco | Centro (X, Z) | Tamanho | Piso Y | Conteúdo |
|---|---|---|---|---|
| T Trilha | (0, 27) | 12 x 30 | 0 | Início em (0, 38); 3 comuns, só na primeira volta |
| A Acampamento | (0, 0) | 24 x 24 | 0 | Seguro: fogueira e Dona Quitéria |
| C1 | (18, 0) | 12 x 8 | 0 | Vazio |
| L1 Bosque | (38, 0) | 28 x 28 | 0 | Onda de 7 comuns; onda de 6 + Capataz |
| C2 | (38, -22) | 8 x 16 | 0 a 3 | 4 comuns + Capataz |
| L2 Cemitério | (38, -44) | 32 x 28 | 3 | 7 comuns; 7 + Capataz |
| C3 Ponte | (15, -44) | 14 x 8 | 3 | 4 comuns + Capataz; vista da torre |
| L3 Pátio Real | (-6, -44) | 28 x 28 | 3 | 8 comuns; 8 + Capataz |
| C4 | (0, -21) | 8 x 18 | 3 a 0 | Portão P em (0, -13) |
| J Entrada | (-17, 0) | 10 x 8 | 0 | Portão B em (-13, 0) |
| K Trono | (-40, 0) | 36 x 36 | 0 | Chefe; centro sem obstáculos |
| Torre | (-50, -26) | 10 x 10 | topo em 35 | Marco visual, não acessível |
| S1 Gruta | (55, 8) | 6 x 6 | 0 | Baú atrás de barricada quebrável |

**Total:** 54 comuns e 5 Capatazes na primeira volta (51 e 5 nas seguintes), mais o chefe. **[Conta]** Os blocos se encaixam, o anel tem cerca de 170 m e as rampas ficam em 9,5° e 10,6°.

**Como está no jogo (25/12/2026, `scenes/areas/kingdom.tscn`):** pedido do usuário por um mapa maior e mais detalhado. O anel acima está inteiro, com o abismo no meio, o castelo ao fundo e o céu que o usuário enviou. Até M5 a M7 trazerem cofres, selos e duas ondas por clareira, cada volta tem 8 bandos:

| Bando | Lugar | Quem lidera |
|---|---|---|
| 1 | Trilha (só na primeira volta) | não |
| 2 e 3 | Bosque | Capataz, no 3 |
| 4 | Subida (C2) | não |
| 5 | Cemitério | Capataz das Correntes |
| 6 | Ponte (C3) | Guardião da Ruína |
| 7 | Pátio Real | Capataz |
| 8 | Sala do Trono | Rei Migalha |

- O bando acorda quando o herói entra no lugar, e uma névoa fria fecha as passagens até ele cair. A mesma névoa segura o caminho adiante enquanto falta um bando.
- Vencer o Pátio abre os dois portões do acampamento. Eles voltam a fechar quando o herói recomeça a volta.
- Quem cai volta para a entrada do lugar e enfrenta o mesmo bando.
- O baú da gruta dá ouro uma vez por volta (30 x Perigo). A barricada fica para depois.
- Inimigo que fica atrás da névoa ou longe demais volta para a luta; o herói também, se sair do mapa.
- Cada lugar tem sua luz, névoa, som de fundo e som de passo. A lua manda na pedra e o fogo só perto da chama: `MOODS` e `fire`, em `kingdom.gd`, dizem quanto de cada um o lugar tem.
- A câmera só é empurrada por muros, portões, pilares e pelo relevo. As peças soltas se abrem em pontinhos quando ficam na frente dela.
- Ordem para refazer: `art/map/make_ground.py`, `nature.py`, `pieces.py`, `place.py` (Blender) e `tools/build_map.gd`.
- `tests/test_kingdom.gd` percorre três voltas sozinho e confere caminhos, portões e quedas.

**Regras:**

- Vida e dano dos inimigos por trecho: T e L1 x1,0 / x1,0; C2 e L2 x1,4 / x1,2; C3 e L3 x1,8 / x1,4.
- A segunda onda entra quando restam 2 da primeira. Teto de **12 ativos**.
- Concluir L1, L2 ou L3 abre a saída, solta o cofre e acende um selo no portão B. O terceiro selo abre P e B.
- C2 e C3 também são encontros com saída fechada, mas sem cofre nem selo.
- Inimigos só voltam em nova volta, pelo totem ou pela fogueira. Nunca por tempo.
- Cada lugar tem três bandos prontos, com Ossadas, Zumbis, Minotauros, Lança-Brasas e Devoradores (`PACKS` em `scenes/areas/arena.gd`). O bando nunca é o mesmo da volta anterior e continua igual depois de uma queda. A trilha só tem Ossadas e Zumbis.
- Quem tem vários golpes não repete o último e evita o que o bando usou há menos de 150 ticks.
- Três composições prontas por clareira, sem repetir a anterior.
- Após 6 s com até 2 inimigos vivos, uma seta aponta para eles.
- Corredor de luta com pelo menos 8 m; clareira com 20 x 20 m livres; sem queda e sem pulo.

**Tutorial jogando:** mover, bater em barricada, 1 inimigo, 2 inimigos, espada melhor com o cartão. O primeiro Capataz ensina a esquiva. Avisos de até 4 palavras, sem pausar.

## 9. Fichas

### Arma inicial: Espada do Cobrador

Equilibrada, Poder 100, comum. Combo de 3 golpes, Giro e Investida como na seção 4.

### Ossada Ladra (comum, corpo a corpo)

| Campo | Valor |
|---|---|
| Vida / velocidade | 460 / 4,0 m/s |
| Ataques | Machadada 88, varrida 68, estocada 72, giro 80, salto com pancada 100; aviso de 34 a 52 ticks |
| Defesa | Depois de 2 golpes comuns, 45% de chance de erguer a guarda por 48 ticks; quem bate nela leva o contra-ataque (76). 40% de chance de rolar para fora de habilidade. Pune golpe errado |
| Reação | Interrompida por golpe comum só nos primeiros 40% do aviso; depois, só por habilidade; arremessada na morte |

### Zumbi (comum, corpo a corpo)

Pedido do usuário em 29/12/2026. Vida 760, 2,1 m/s, lento e não rola. Garra 96, pancada 136, bote com mordida 104, vômito 88 e agarrão. **Mordida em dupla:** um agarra e chama o parceiro, que morde pela frente (260); sozinho, morde ele mesmo (130). Preso, o jogador não faz nada: a defesa é manter distância. Depois da mordida os dois descansam 110 ticks, e o bando espera 480 para agarrar de novo. Regras em `scenes/enemies/grapple.gd`.

### Minotauro (comum pesado)

Pedido do usuário em 29/12/2026. Vida 980, 4,4 m/s, rola (30%). Soco 72, revés 90, chifrada 115, pisão 100 em volta de 2,9 m, investida com os chifres 125 em linha de 7 m.

Os números de reação ficam em `data/tempers/*.tres` (`scripts/temper.gd`) e quem decide é `scenes/enemies/enemy_wits.gd`. Filme: `tools/beast_film.gd`.

### Lança-Brasa (comum, à distância)

| Campo | Valor |
|---|---|
| Vida / velocidade | 300 / 3,0 m/s |
| Brasa | 3 a 12 m; aviso 48, recuperação 90 ticks; 9 m/s; dano 90 |
| Reação | Como a Ossada; **não foge** |

### Capataz (elite; Ossada com modificador)

| Campo | Valor |
|---|---|
| Vida / velocidade | 2.200 / 4,0 m/s; escala 1,35, contorno dourado, barra de vida |
| Pancada | Como a da Ossada, com alcance de 2,4 m (1,8 x 1,35), dano 140 |
| Salto | 2 a 5 m, marca no chão de 1,5 m; aviso 54, ativo 9, recuperação 72 ticks; dano 210, derruba |
| Reação | Só pisca com golpe comum; habilidade interrompe |

### Devorador (comum, corpo a corpo; de 25/12/2026)

| Campo | Valor |
|---|---|
| Vida / velocidade | 620 / 4,4 m/s |
| Garras | Alcance 2,1 m; aviso 28, ativo 6, recuperação 36 ticks; dano 100 |
| Bote | 2,4 a 5,2 m, marca no chão de 1,3 m; aviso 40, ativo 7, recuperação 41 ticks; dano 130, derruba |
| Reação | Como a Ossada |

### Guardião da Ruína (elite)

| Campo | Valor |
|---|---|
| Vida / velocidade | 3.000 / 2,4 m/s; 2,65 m de altura, barra de vida |
| Costas da mão | Arco de 150° até 2,7 m; aviso 36, ativo 8, recuperação 46 ticks; dano 150 |
| Punhos no chão | Círculo de 4 m; aviso 52, ativo 6, recuperação 60 ticks; dano 200, derruba |
| Investida | Faixa de 6,5 x 2,4 m; aviso 54, ativo 26, recuperação 52 ticks; dano 180, derruba |
| Reação | Só habilidade interrompe; ao morrer, cai de joelhos onde está |

### Capataz das Correntes (minichefe)

| Campo | Valor |
|---|---|
| Vida / velocidade | 4.200 / 2,7 m/s; 2,85 m de altura, barra de vida |
| Açoite, Revés e Pancada | Sequência de um a três golpes. Aviso / ativo / recuperação: 38 / 8 / 44, 28 / 8 / 46 e 40 / 5 / 56 ticks; dano 160, 150 e 220 |
| Fisgada | Aviso 44, ativo 6, recuperação 60 ticks; dano 120, puxa o herói. Se acertar, vem a batida no chão: aviso 42, ativo 5, recuperação 52, dano 200 |
| Redemoinho | Só com metade da vida ou menos; anda atrás do herói e só fere onde a corrente está; aviso 54, ativo 60, recuperação 58 ticks; dano 190 |
| Guarda | Responde ao começo de um golpe do herói: a corrente esticada deixa passar 15% do dano e ele devolve um chute (aviso 26, dano 140). Habilidade quebra a guarda |
| Passo de lado | A outra resposta ao golpe do herói, 42 ticks |
| Fúria | Na metade da vida: urro e pisada (raio 4,4 m, dano 140). Depois, 25% mais rápido, avisos 16% mais curtos, descansa menos e emenda mais golpes |
| Tonteio | Cada um dura menos: 100%, 60%, 30%, e então nenhum, até passar 540 ticks |
| Chegada | `Chainer.arrive()`, 468 ticks: começa 5,8 m atrás no ritmo do andar (2,22 m/s), freia do tick 130 ao 192, puxa as correntes e urra; serve para a cutscene |

Os números da luta ficam no topo de `scenes/enemies/chainer.gd` e em `data/attacks/chainer_*.tres`. Os movimentos vêm da biblioteca e do texto para movimento do Tripo (`art/capataz.py`, fontes em `art/tripo/chainer_*`).

Os dois grandes não têm contorno dourado: o tamanho e a barra já os distinguem, e o contorno escondia a armadura.

### Chefe: Rei Migalha

| Campo | Valor |
|---|---|
| Vida / velocidade | 40.000 / 3,0 m/s; nunca interrompido (eram 45.000; com um jogador simulado que esquiva de 70% dos avisos, a luta fica entre 59 e 83 s, mediana de 70 s) |
| Meta | 60 a 80 s; vencível na primeira ou segunda tentativa |

| Ataque | Fase | Área | Aviso / ativo / recuperação | Dano |
|---|---|---|---|---:|
| Varredura | 1 | Arco frontal de 3,5 m | 48 / 9 / 72 | 150 |
| Investida | 1 | Faixa de 8 x 3 m | 60 / 30 / 96 | 195 |
| Pancada | 2 | Círculo de 5 m | 78 / 12 / 120 | 250 |

- **Fase 1:** um ataque por vez, 60 ticks de intervalo; o mesmo ataque não sai três vezes seguidas.
- **50% de vida, uma vez:** ruge por 90 ticks, invulnerável, e chama 4 Ossadas. Elas soltam orbes, mas não XP, ouro ou item.
- **Fase 2:** soma a Pancada, intervalo de 42 ticks. Os avisos não encurtam.
- **Morte:** câmera lenta curta, chuva de loot, capangas caem junto.

A vida do chefe não sofre o multiplicador de trecho, só o de Perigo.

**Na arena de teste:** o primeiro bando só tem Ossadas; do segundo em diante, 1 em cada 3 é Lança-Brasa (no máximo 3). Outro 1 em cada 3 é Devorador (no máximo 3). O Capataz lidera os bandos 3 e 7 de cada Perigo, o Capataz das Correntes o 5 e o Guardião da Ruína o 6; o oitavo é o Rei Migalha.

### IA e grupos

- Estados: `IDLE, CHASE, WAIT, ATTACK, HURT, RETURN, DEAD`. Chefe soma `INTRO` e `PHASE_CHANGE`.
- `EncounterDirector`: capacidade 4; golpe comum custa 1, pesado custa 2; 12 ticks entre inícios. A vaga sempre volta ao terminar, ser interrompido ou morrer.
- Percepção só por distância; quando um percebe, o bando todo vem.
- O bando nasce em três grupos, em lados diferentes, e cada inimigo tem um lugar no círculo em volta do jogador. Vindo todo junto, um golpe pegava o bando inteiro.
- **Sem marca vermelha no chão (pedido do dono em 30/12/2026):** o corpo e o som do inimigo avisam o golpe. As áreas e os tempos das tabelas não mudaram; as marcas só ficaram invisíveis (`Effects.SHOWS_WARNINGS`). O Bispo de Cera também fica assim. Sem fintas. Quem está fora da tela não inicia ataque.
- **Barra de vida "Brasa" (escolhida pelo dono em 30/12/2026, entre sete):** risco rasgado vermelho que queima onde a vida acaba; chama e faíscas crescem conforme ela cai, com um clarão a cada golpe. Comum: 0,9 m, aparece ao levar dano e some após 4 s. Elite: 1,6 m, sempre visível, com dois fios dourados. Chefe: barra na tela.
- Malha de navegação estática; novo caminho a cada 15 ticks no máximo, escalonado; inimigos se repelem por código simples, sem avoidance.

## 10. História e texto

- O Rei Migalha morreu e não largou o tesouro; manda esqueletos roubarem a vila. O herói é o **Cobrador**. O rei sempre se remonta, o que explica repetir.
- Objetivo na tela, uma linha: "Quebre os 3 cofres", "Derrote o Rei Migalha", "Cobre de novo".
- Dona Quitéria, no acampamento, fala em balões de até 60 caracteres. Opcional, nunca trava o controle.
- Duas frases do chefe e quatro da Quitéria. Itens não têm texto de história.
- Textos por chave em CSV desde o começo.

### A história: os sete Reis (decidida pelo dono em 30/12/2026)

Para a história e a ordem das cenas vale `docs/HISTORIA.md` (no `main`). O lobby se chama **Sky Lobby**, no lugar de Céu Cativo.

Sete Reis mantinham a ordem em Midland. O poder da Coroa está dividido entre eles, e cada um ainda governa o seu território, mas o reino está entrando em colapso. O jogador começa como um simples aventureiro e, ao longo da jornada, toma o poder dos sete.

- **O nome do jogo:** a Coroa ainda não caiu. Quem a derruba é o jogador.
- **O final, nas palavras do dono:** "Derrotar os reis acaba com a maldição, porém você fica com o destino do mundo em suas mãos."
- **Sky Lobby:** sala secreta embaixo do castelo, com o selo da Coroa sob o chão. Serve para achar os outros Reis e chegar aos territórios deles. O visual não muda.
- **A Coroa do centro:** sete partes, uma por Rei. Cada parte acende quando o Rei dela é derrotado.
- **Corvos (decidido; falta fazer):** depois da primeira parte, saem do castelo e espalham a notícia da morte.
- **Reação dos Reis (decidida; falta fazer):** os outros seis passam a ver o jogador como ameaça e reforçam defesas, exércitos e territórios. A progressão deve deixar espaço para isso.
- **Dois dos sete já existem (decidido pelo dono):** o Bispo de Cera e a Duelista de Espelhos. Hoje só na arena de teste (`--chefes`); os nomes atuais ficam até o dono dizer outra coisa. O **Vharog, Senhor do Pântano, também é um dos sete** (decidido em 02/01/2027; antes era chefe comum).
- **O terceiro Rei (decidido pelo dono em 31/12/2026):** o Bobo Coroado, Rei do circo. O portal do Sky Lobby mostra "O circo na névoa" depois do Bispo de Cera, até ele cair (`Campaign.hears_circus`). Os bonecos da rua são do nível da área (14) e só andam quando o herói dá as costas. Rei: 32 mil de vida × força da área × 0,75; dano × 0,85 (`CircusTrip`). Prêmio: máscara (todas as classes), adagas (Ninja), 420 de ouro, 500 de XP mais 20% por nível, e itens de chefe. Ficha: `docs/REI_DO_CIRCO.md`.
- **Sem definição:** o que é a maldição e se o jogador escolhe algo no final; nomes, histórias, territórios e ordem dos outros Reis, e o lugar, a ordem e o prêmio do Bispo e da Duelista; funções do mercador, da forja e do quadro.
- **Substitui** a história da coroa que caiu do céu. O começo desta seção (Cobrador, cofres, Quitéria) também é texto antigo.

**A primeira chegada (decidida pelo dono em 30/12/2026; feita na branch `caca-aos-reis`, à espera de aprovação):**

1. **Midland:** 15 s no campo aberto, feitos no próprio jogo, antes de o jogador assumir. Pode pular.
2. **Estrada e Capataz:** o campo ensina os controles e o Capataz guarda o portão.
3. **Salões do Castelo** (decisão do dono de 30/12/2026: só um trecho de passagem que finge ser grande, com inimigos fracos; feito na branch `entrada-castelo`, à espera de aprovação): do portão ao trono por um salão alto e uma galeria, com três bandos fracos. A porta do trono abre depois do último. O que parece grande é só para olhar: corredores atrás de grades, portas fechadas e a nave escura debaixo da galeria. Sem colunas. Quem cai volta ao último bando vencido. Capítulo `hall` no save. Números: `PACKS`, `HEALTH` e `HARM` (0,55 da caçada) em `scenes/areas/hall_walk.gd`. O lugar é gerado por `tools/build_hall.gd`.
4. **O primeiro Rei:** no antigo Pátio da Coroa, sem portal, com o fundo fechado e em ruínas: arcos e colunas quebrados, estátuas e braseiros no chão, muralha do fundo sem o topo, entulho nas bordas. O meio e a escada ficam livres para a luta (`_ruin` em `tools/build_throne.gd`). Provisório: usa o corpo do Rei Migalha, sem nome e sem falas. Espera sentado, levanta quando o herói chega e luta como chefe. Quem cai volta à entrada do pátio e não revê a cena.
5. **Calabouço:** com o Rei morto, a porta atrás do trono sobe e a escada desce até a luz roxa.
6. **Sky Lobby e a cena da Coroa** (`scenes/areas/crown_scene.gd`, 27 s, segurar a tecla pula): o lobby aparece pela primeira vez com o nome, a primeira das sete partes da coroa acende na frente do herói e a câmera corta para o castelo, numa hora escura. Os corvos saem dos telhados, giram na torre e se dividem em seis revoadas, uma por Rei que resta (`scenes/areas/crow_flock.gd`). Título: "A Caça aos Reis. Um Rei caiu. Restam seis." O herói fica de frente para a parte acesa. Quem fecha o jogo no meio revê a cena ao voltar. Daí em diante o jogador só vê o lobby; o pátio não volta.

**Do lobby para o mundo aberto (30/12/2026; na mesma branch, à espera de aprovação):**

- O portal do Sky Lobby leva ao mundo aberto (Vale da Vigília). A caçada em anel e o Rei Migalha saíram do caminho do jogo, mas nada foi apagado: `-- --anel` faz o portal levar a ela.
- **Volta:** um portal atrás de onde o herói chega. Cair também leva ao lobby. Nível, ouro e itens ficam salvos, e o que estava no chão vem junto. A cada saída os bandos voltam.
- **Força dos inimigos no mundo aberto (pedido do dono em 31/12/2026):** **sobem sozinhos com o nível do herói (02/01/2027, `scripts/world_level.gd`; ver `docs/CAMPANHA.md`, seção 8)**. O mínimo é 4, mais 2 níveis a cada quest do Bispo cumprida (6, 8, 10 e 12; depois do Bispo, 14). Vale para os bandos, as quests, o Bispo, a Fortaleza e os segredos. Vida e dano seguem `Formulas.wild_health` e `wild_harm`, as mesmas contas da branch `niveis`, contadas a partir do nível 4 (nível 12: 58% a mais). Vencer bandos não fortalece mais os próximos. Números em `scripts/quest_line.gd`.
- **Tempo entre as quests do Bispo:** nenhum. A espera de 5 minutos, de 31/12/2026, saiu por ordem do dono em 02/01/2027.
- **Missões:** losango dourado com "!" no minimapa, que espera na borda quando está longe. Embaixo dele, até três missões abertas, com o andamento e a distância; a do Bispo vem primeiro, em âmbar (`ui/map/mission_list.gd`). **Provisórias**, só com o que o vale já tem: bando da estrada, bando da Casa da Vigília, baú, voltar. O dono ainda vai definir as de verdade (`missions` em `scenes/areas/world/expedition.gd`).
- `-- --mundo` continua abrindo o vale direto, sem salvar e sem portal de volta.

Os Reis sem nome ficam assim até o dono decidir. Números do primeiro Rei: `HEALTH` e `HARM` em `scenes/areas/throne_fight.gd`, sobre a ficha do Rei da caçada.

## 11. Interface e acessibilidade

- **Letra (pedido do dono em 30/12/2026, aprovado por ele jogando):** Cinzel em títulos, menus e números de dano; Alegreya nos textos. O tema sai de `tools/make_theme.gd`.
- **Contorno preto (pedido do dono em 30/12/2026):** fora de todos os personagens. Para comparar, `-- --ink=1` mostra o fino e `--ink=2` o forte. O contorno dourado do Capataz continua: marca o elite.
- **Luz de recorte (aprovada pelo dono em 30/12/2026):** acende a borda de cima dos personagens, vista de qualquer lado da câmera; o cenário não recebe. Fica em `rim.gdshaderinc`, força e cor em `rim_light` (`project.godot`; zero desliga). O Ceifador não recebe, porque usa o material simples. Custo medido na RTX 5070, 1080p, 12 inimigos: abaixo da variação da medida (`--bench --compare-rim`). Fotos lado a lado: `tools/film.sh -- polish_look <nome> rim`.
- **HUD no estilo Elden Ring (pedido do dono em 31/12/2026, junto ao `main` por ordem dele; substitui o HUD sóbrio):** em cima à esquerda, retrato da classe com nível e XP, e três barras: vermelha (vida), azul (volta da habilidade escolhida) e verde (fôlego da próxima esquiva); buffs embaixo delas. Embaixo à esquerda, a cruz: habilidade em cima, com as próximas pequenas ao lado, amuleto, arma e poção. No teclado, as quatro habilidades ficam em fila, cada uma com sua tecla. Chefe embaixo ao centro, ouro embaixo à direita. Capturas: `tools/film.sh -- hud_shots --film only=cross`.
- **HUD anterior (HUD sóbrio, aprovado em 30/12/2026):** um painel só, baixo e escuro, embaixo ao centro. Da esquerda para a direita: retrato redondo da classe com o nível; Q, E, F, R, poção e esquiva, com vida e XP em barras finas embaixo; arma, armadura e amuleto equipados, com o ouro. Os buffs ficam logo acima do painel. Aliado em cima à esquerda; chefe e aviso de Brecha em cima ao centro; objetivo em cima à direita; cartão de item à direita; números de dano no mundo. O nome da habilidade aparece só quando ela é usada. Na praça as habilidades ficam apagadas. Sem placas douradas nem brilho: o dono achou o HUD B, guardado na branch `hud-b`, com cara de jogo de celular. Arte em `assets/ui/crownfall_b`; retrato e desenhos trocam em `ui/hud/hud_art.gd`; capturas com `tools/hud_shots.gd`.
- **Menu na lâmina (tela inicial, aprovado pelo dono em 01/01/2027):** CROWNFALL com a coroa rachada à esquerda, o herói da partida salva à direita, ruínas na névoa, e as opções gravadas na espada larga, com sete coroas (uma acesa por Rei derrotado). A espada gira para mostrar Personagem (classe e aparência), Opções (som, gráficos, efeitos, névoa e tremor) e Sair. Lados escolhem; cima e baixo, ou a roda do mouse, mudam o valor. Vale sobre o que as linhas mais antigas dizem do menu. Arquivos e cuidados: `docs/estudos/menu/LEIA.md`.
- **Telas:** título, pausa, inventário, melhorias, opções, resumo da volta. Todas navegáveis por controle.
- **Sempre forma + cor + som**, nunca só cor. Texto padrão de 28 px em 1080p.
- **Primeira entrega:** remapear botões, sensibilidade e inversão, escala de texto, volumes, tremor e clarões de 0 a 100%, nada piscando mais de 3 vezes por segundo, mira assistida e Tranquilo.

**Interface nova, etapa 1 (pedido do usuário em 25/12/2026, `Prompt_Opus_5.6_V2.md`):** o jogo abre em um menu na sala do trono, com o herói e a espada guardada: Continuar (só com partida salva), Novo jogo (pergunta antes de apagar) e Sair. A pausa tem Continuar, Inventário e Sair para o menu. Telas em `ui/screens/`, empilhadas por `ScreenStack`: Esc ou B fecha a de cima e o foco volta para onde estava. Tema em `ui/theme.tres`, gerado por `tools/make_theme.gd`; títulos em Gelasio. A partida é salva em `user://saves/hero.json` (pasta `rpg-acao` do usuário), com cópia anterior em `.bak`; arquivo estragado é guardado à parte e arquivo de versão mais nova não é tocado. Faltam classe, mundo, HUD, inventário novo, habilidades, configurações, vitória, baú e derrota.

**Som (pedido do usuário em 27/12/2026):** um controle só, de 0 a 100, no menu principal e na pausa, começando em 40. Muda o volume geral (canal Master) e guarda em `options.cfg`; o equilíbrio entre música e efeitos não muda. 0 é silêncio, 100 é a mistura original e cada metade soa como metade (10 dB). Setas, direcional ou analógico mudam de 5 em 5; o mouse arrasta a barra.

## 12. Arquitetura

```text
assets/    pacotes de terceiros + LICENCAS.csv
data/      items/ loot/ enemies/ attacks/ encounters/ item_catalog.tres
scenes/    main/ player/ enemies/ areas/ components/ pickups/   (cena + script juntos)
scripts/   formulas.gd loot_roller.gd inventory.gd save_store.gd  (sem cena)
ui/        hud/ inventory/ menus/
tests/     run.gd test_*.gd sim_loot.gd
```

```text
Main
├─ World -> Area01 (Player, Encounters, Drops)
├─ HitStop
└─ GUI (CanvasLayer)
```

- **Autoloads:** `Session` (progresso, volta atual, save) e `Settings` (opções, controles, último aparelho usado).
- **Composição:** `HealthComponent`, `Hurtbox`, `LootDropper`. Chamada desce, sinal sobe. `died` sai uma única vez.
- **Estados por `enum`** com uma única função de troca.
- **`.tres` é somente leitura no jogo.** O sorteio vive em `ItemInstance`.

| Recurso | Campos |
|---|---|
| `ItemData` | `id`, `slot`, `blade`, `icon`, `scene`, `legendary_power` (o nome vem do sorteio, ver Textos) |
| `ItemInstance` (não é `.tres`) | `data`, `rarity`, `power` |
| `AttackData` (jogador e inimigos) | `animation`, `startup_ticks`, `active_ticks`, `recovery_ticks`, `chain_from`, `move_from`, `damage`, `shape`, `radius`, `arc_deg`, `knockback`, `hit_stop`, `cooldown_ticks`, `cost`, `min_range`, `max_range`, `min_phase` |
| `EnemyData` | `max_health`, `speed`, `aggro_range`, `preferred_range`, `xp`, `gold`, `attacks`, `drop_table` |
| `DropTable` | `item_chance`, `item_count`, `min_rarity`, `orb_chance`, `legendary_points` |
| `EncounterData` | ondas (tipo e quantidade), `health_mult`, `damage_mult` |

No jogador, `damage` multiplica o Ataque; no inimigo, é o dano direto.

São 8 itens base: 3 espadas, 1 armadura, 1 amuleto e 3 versões lendárias, uma por espaço.

**Save** em JSON: `version`, nível, XP, cartas, ouro, reforço, itens, equipados, poderes e estrelas, contadores de azar, maior Perigo, Perigo atual, clareiras concluídas, baús abertos e chefe derrotado na volta.

- Gravar em `.tmp`, validar, mover o principal válido para `.bak`, trocar. **[Fato]** `rename` sobrescreve o destino [3].
- Versão futura nunca é sobrescrita; arquivo corrompido é renomeado, não apagado.
- Salvar 2 s após mudança, no máximo a cada 10 s no farm, e na hora em cofre, chefe, nível, equipar e sair.
- Prêmio e marca de "já entregue" vão na mesma gravação. Item ainda no chão entra no inventário antes de salvar.
- Ao reabrir: acampamento, com as clareiras concluídas mantidas.

**Testes:** `godot --headless --path . --import` e depois `-s res://tests/run.gd`. Falhar também se a saída tiver `SCRIPT ERROR`.

**Orçamento:** 60 FPS em 1080p, 12 inimigos ativos, até 30 itens no chão, 1.000 draw calls, 500 mil triângulos. Medir no `.exe`.

### Sala de testes das classes

`Crownfall.exe -- --lab` abre `scenes/lab/class_lab.tscn`: troca de classe e de asas, cada golpe e movimento, os 14 efeitos da classe, velocidade de 100 a 10%, câmera livre, bonecos e FPS. Não salva nada.

### Sala de teste do M2 ao M4

Fica em `scenes/areas/arena.tscn`, usada pelos testes. O jogo abre no mapa da seção 8, com os mesmos bandos e os mesmos números.

- Bandos sem fim. A cada 8 bandos, o Perigo sobe 1 e o bando ganha 1 inimigo: de 7 até 10.
- Dentro dos 8, vida x1 / x1,4 / x1,8 e dano x1 / x1,2 / x1,4, como os trechos do mapa.
- Item da mochila que deixa de ser melhor depois de uma troca vira ouro na hora.

**Medido em 25/12/2026, sem gente jogando:**

- `tests/sim_fight.gd`, robô que esquiva de metade dos avisos, 42 bandos sem o chefe. Antes: perdia em média 9% da vida por bando (pior 41%), bando em 7,8 s. Depois: 38% (pior 109%), bando em 9,3 s. Rei Migalha: 62 a 77 s; o robô que esquiva de 3 em cada 4 avisos vence em 3 de 6 lutas sem cair. **Falta medir com gente.**
- `tests/sim_loot.gd`, 4.000 jogadores, comuns, 3 Capatazes e o chefe por volta. Antes: 1,3 a 2,1 épicos por volta e 1,15 lendário já na volta 1. Depois: 1,3 épico na volta 1 (um é o prêmio da primeira vitória), 0,3 nas seguintes e 0,05 lendário por volta. Continuam 16 a 18 itens e 8 a 13 melhorias por volta; maior espera por melhoria de 11 a 19 s de luta (mediana).
- `Crownfall.exe --disable-vsync -- --bench`, 1080p, RTX 5070, 12 inimigos e 10 feixes: na arena, mediana 1,4 ms e p95 2,0 ms; no Pátio Real do mapa novo, mediana 2,2 ms, p95 2,5 ms, 434 draw calls e 2,2 milhões de triângulos contando sombras (acima do orçamento de 500 mil; reduzir no M8 se o PC de referência sofrer). Falta medir em um PC mais fraco.
- 26/12/2026, mesma medição com golpes e efeitos ligados: Guerreiro 2,2 ms, Lutador 2,3, Ninja 2,3, Ceifador 2,3, Necromante 2,3 (medianas); p95 de 2,6 a 3,1 ms; 430 a 550 draw calls; 1.310 a 1.370 MB de vídeo. A versão anterior, com o Guerreiro, dava 2,3 ms e p95 de 2,5 ms.

## 13. Arte, som e assets a baixar

**Direção de arte (pedido do usuário em 25/12/2026):** fantasia sombria e séria. Armaduras negras gravadas, frisos dourados, chifres, veios de luz e capa vermelha, na linha das imagens que ele enviou, sem copiar nomes, personagens ou arte de outros jogos. Isto troca o low poly bem-humorado.

- **Personagens gerados no Tripo AI** (decisão do dono do jogo em 25/12/2026): os corpos do herói, da Ossada Ladra, do Lança-Brasa, do Capataz e do Rei Migalha vêm de `art/tripo/`; `art/generated_model.py` ajusta pesos, pose e textura para o nosso esqueleto e as nossas animações. A raridade da armadura aparece na cor dos olhos e da gema. O mesmo vale para as quatro espadas, a armadura, o amuleto e as peças da arena (muro, portão, castelo, pilar, estátua e braseiro). Nos itens, a raridade aparece na cor da gema. **Confirmar o uso comercial do plano antes de publicar.**
- **Modelos próprios** (o resto), feitos por código no Blender: `art/forge.py` (ferramentas e texturas), `art/*_model.py` (formas) e `art/make_models.py` (esqueleto, animações e exportação). Os pacotes de modelos da tabela abaixo viraram **reserva**. 
- **Armadura visível (pedido do usuário em 25/12/2026):** a armadura troca o formato do corpo, não só a cor. Cada conjunto é um corpo inteiro gerado no Tripo, posto no esqueleto do herói por `armor_set` em `art/make_models.py` e cortado em cinco partes (`Helm`, `Chest`, `Arms`, `Belt`, `Legs`), que podem ser misturadas com as de outro conjunto. O herói foi cortado do mesmo jeito. `CharacterVisual.dress` veste. Primeiro conjunto: **dragão de lava**, por enquanto na armadura lendária, sem capa. Os conjuntos seguem o estilo das referências do usuário com desenho próprio; as capturas não são enviadas ao Tripo.
- **Cavaleiro da águia (pedido do usuário em 26/12/2026):** o Guerreiro ganhou o corpo do desenho que o usuário enviou (elmo com asas, cachecol vinho, águia no ombro esquerdo, sino, coroa partida, saia rasgada). `hero()` ainda lê as juntas do primeiro corpo, porque os movimentos e os conjuntos foram feitos nelas, e veste o corpo novo com `suited`. A capa saiu; a saia tem oito correntes de ossos que seguem as pernas (`eagle_cloth`). O corpo antigo está na etiqueta `antes-cavaleiro-aguia`.
- **HUD antigo, trocado pelo HUD sóbrio em 30/12/2026 (pedido do usuário em 26/12/2026):** segue o desenho que o usuário enviou. Em cima à esquerda ficam coroa, nível, vida e experiência; em cima à direita, a onda e quantos restam, ou para onde ir; embaixo à esquerda, três quadros com desenho (esquiva, poção, habilidade da classe); embaixo à direita, o ouro. A lista de teclas foi para a pausa. A tecla Q também solta a habilidade. "Bando" virou "Onda" nos textos.
- **Portão (pedido do usuário em 26/12/2026):** os muros do corredor entram nas torres, e pedras cortadas cobrem a borda da abertura (`lining` em `art/map/pieces.py`). A câmera bate na pedra de verdade do portão.
- **Cotovelos (pedido do usuário em 26/12/2026):** Ninja, Ceifador e Necromante procuram o lugar do cotovelo que uma pessoa conseguiria (`Mover.comfort`), e as duas primeiras classes correm com os braços indo com as pernas (`motion.paced`). O cabelo da Ninja é uma corda com peso que desliza sobre o corpo (`HairChain`).
- **Quem modela (regra do usuário em 25/12/2026):** enquanto houver créditos no Tripo, toda a modelagem é feita lá. O Blender separa, limpa, ajusta ao esqueleto e anima. Peça ruim se gera de novo.
- **Andar e correr** recriados quadro a quadro a partir dos dois vídeos do usuário. O osso do pé existe para o calcanhar tocar primeiro e a ponta empurrar.
- **Movimento do herói (etapa 1 da revisão, 25/12/2026):** `art/motion.py` faz as duas posturas, a troca entre elas, o andar e o correr. O pé é decidido primeiro e a perna é calculada a partir dele. O clipe de andar vale 1,6 m/s e o de correr 6 m/s; mudar um deles pede mudar `WALK_CLIP_SPEED` ou `RUN_CLIP_SPEED` em `player.gd`. `tools/film_moves.gd` filma sempre os mesmos movimentos nos mesmos ângulos, para comparar antes e depois. 
- **Ações do herói (etapa 2, 25/12/2026):** o mesmo arquivo faz os três golpes, o giro, o dano forte, a morte e a freada no fim da corrida. A lâmina continua cruzando a frente nos mesmos ticks e alcance, dano e tempos não mudaram. Andar e correr trocam sem perder o passo, e o corpo inclina nas curvas. A freada é só imagem: qualquer comando a interrompe. Faltam os inimigos (etapa 3).
- **Cenário:** portão, castelo ao longe, estátuas, pilares, muros com estandartes, árvores secas, escombros e velas. O símbolo do chão é de latão e não brilha.
- **Som** (pedidos do usuário em 25/12/2026: trilha épica medieval, efeitos pesados, dano no estilo MMORPG e bola de fogo). `tools/import_sounds.js` copia o pacote e escreve `scripts/sound_bank.gd`; `scripts/sounds.gd` toca os efeitos, os dos inimigos vindos do lugar deles; `scripts/music.gd` troca as músicas: calma, bandos (continua por 9 s depois do bando), chefe, vitória e derrota. Canais: Music > MusicDuck, SFX > LootHero e Ambience, UI, com limitador no fim. O lendário baixa a música em 12 dB. Depois do chefe há 9 s antes do próximo bando.
- **Crownfall (25/12/2026):** o dono do jogo deu o nome e enviou seis modelos feitos por ele com ChatGPT e Tripo (três inimigos e três personagens jogáveis), guardados em `art/tripo/`. `art/monsters.py` dá esqueleto, saia com ossos próprios e movimentos aos três inimigos; a corrente é desenhada pelo jogo (`scenes/enemies/chain.gd`). A pasta das partidas salvas continua `rpg-acao`, para nenhuma se perder.
- **Textos (25/12/2026):** nomes e descrições dos 60 itens e as 32 falas são do usuário (`art/text/textos_rpg.csv`) e ficam em `ui/text.csv`. Cada item sorteia um dos 5 nomes do seu tipo e raridade; atributos e chances não mudam. O tipo de lâmina (Leve, Pesada) aparece ao lado da raridade. As falas aparecem só na tela, sem voz: o Capataz fala ao surgir e ao morrer; o Rei fala também com metade da vida, ao vencer e, com 7 s de silêncio entre elas, em provocações e golpes fortes. A mesma fala nunca sai duas vezes seguidas.
- **Efeitos dos golpes** com imagens que o usuário gerou no ChatGPT (25/12/2026), preparadas por `art/vfx.py` e animadas em `scenes/effects/vfx.gd`: rastro no tamanho exato do acerto, estrela e faíscas no impacto, anel no Giro, labareda e fumaça na brasa, rachadura e poeira nas pancadas do Capataz e do Rei, chão que se rasga com luz fria quando um inimigo surge (`grave.gdshader`, 30/12/2026) e círculo de runas quando o herói sobe de nível (ouro). Branco e ciano são do herói; vermelho-alaranjado continua só para perigo.
- **Fogo de tocha e vela é ouro pálido**, porque vermelho-alaranjado é só perigo.

Luz em tempo real simples: um sol com sombra, ambiente, glow leve, tochas sem sombra. Névoa volumétrica leve no mapa (custa pouco na placa medida; desligar nas opções em PCs fracos). Sem SDFGI e sem root motion. Cenário apagado; cor forte só no que importa. Vermelho-alaranjado é só perigo.

**Nada foi baixado.** Usar só a versão gratuita. Cada pacote entra em `assets/LICENCAS.csv` antes de ir ao projeto.

| Uso | Pacote | Licença | Conferência em 25/12/2026 |
|---|---|---|---|
| Jogador (Knight) | [KayKit Adventurers](https://kaylousberg.itch.io/kaykit-adventurers) | CC0 | Página lida |
| Inimigos e chefe | [KayKit Skeletons](https://kaylousberg.itch.io/kaykit-skeletons) | CC0 | Página lida; 4 esqueletos grátis |
| Animações | [KayKit Character Animations](https://kaylousberg.itch.io/kaykit-character-animations) | CC0 | Página lida; inclui golpes, magia e esquiva |
| Espadas | [KayKit Fantasy Weapons Bits](https://kaylousberg.itch.io/fantasy-weapons-bits) | CC0 | Página lida |
| Ruínas e baús | [KayKit Dungeon Remastered](https://kaylousberg.itch.io/kaykit-dungeon-remastered) | CC0 | Página lida |
| Bosque | [KayKit Forest](https://kaylousberg.itch.io/kaykit-forest) | CC0 | Página lida |
| Cemitério | [Kenney Graveyard Kit](https://kenney-assets.itch.io/graveyard-kit) | CC0 | Página lida; formato dos modelos não informado |
| Música | [Rune Halls](https://sheetwise.itch.io/rune-halls-bgm-loops) | CC0 | Página lida; feita por código escrito com ajuda de IA |
| Efeitos | [Kenney RPG Audio](https://kenney.nl/assets/rpg-audio) | CC0 | **Só pela busca**; a página recusou a leitura |
| Impactos | [Kenney Impact Sounds](https://kenney.nl/assets/impact-sounds) | CC0 | **Só por terceiros**; confirmar antes de baixar |
| Reserva de animação | [Quaternius Universal Animation Library](https://quaternius.itch.io/universal-animation-library) | CC0 | Pelo estudo 08; só se faltar clipe |

O chefe é um esqueleto ampliado, com coroa, material próprio e arma grande: o golem da KayKit é pago. Sons de loot raro podem precisar ser feitos à parte.

## 14. Fora do jogo

**Fora da primeira entrega, pode voltar:**

- tarefas em rodízio e criatura do tesouro que foge
- mais afixos de Capataz e inimigo com escudo
- segunda área e segundo chefe
- segundo tipo de arma
- mais cartas, vários saves, tradução e lightmap

**Cortado de vez:**

- multiplayer, crafting e dublagem (o mundo aberto voltou em 30/12/2026, a pedido do dono: ver a última seção)
- vigor, mana, postura, trava de mira, bloqueio e aparo
- pontos de atributo, árvore, classes, resistências, atributos secundários, conjuntos, encaixes e durabilidade
- perda ao morrer
- mapa sorteado e quebra-cabeça (o minimapa voltou com o mundo aberto)
- diálogo com escolhas
- compra com dinheiro real, espera artificial, tarefa ou prêmio diário
- telemetria pela internet

**Se atrasar, cortar nesta ordem:** S1, composições alternativas, cartas (viram bônus automático), Investida, balões da Quitéria. **Nunca cortar:** cartão de item, sinal de loot, Perigo, save, remapeamento e playtest.

## 15. Marcos

Um de cada vez; só avançar com o anterior pronto. Todo marco termina em `.exe` jogável.

| Marco | Entrega | Pronto quando |
|---|---|---|
| **M0 Base** | Pastas, `Main`, ações de entrada, executor de testes, cápsula andando com as duas câmeras trocáveis por tecla, exportação | O `.exe` abre em um PC sem Godot; anda com teclado e controle; o teste automático roda e falha quando deve |
| **M1 Golpe** | Combo, mira, esquiva, buffer, 8 bonecos parados, números de dano | Cada golpe fere cada alvo uma vez; 40 alvos em volta são todos atingidos; parede bloqueia; invencibilidade cobre só os ticks 1 a 14 |
| **M2 Bando** | Ossada, diretor, bando de 7, impacto, morte, Giro, vida do jogador, poção, morte leve | 12 ativos a 60 FPS; nenhuma vaga presa em 100 mortes durante ataque; bando cai em 8 a 15 s; 3 de 5 pessoas querem outro bando |
| **M3 Prova de arte** | Knight, 1 esqueleto, 4 clipes, 1 espada, em paralelo ao M4 | Golpe, corrida, dano e morte tocam nos tempos definidos, sem retarget; se falhar, decidir a troca aqui |
| **M4 Loot (portão principal)** | Poder, raridades, feixes, coleta, cartão, inventário, nível, XP, garantias, simulação, bandos infinitos em sala cinza | Em 2 s, 4 de 5 pessoas dizem se o item é melhor; 3 de 5 repetem por vontade própria; tabela de XP e garantias passam nos testes |
| **M5 Progresso salvo** | Save, ouro e reforço, cartas, Investida | Fechar à força perde no máximo 10 s; arquivo corrompido recupera o backup; nenhum prêmio duplica ou some |
| **M6 Área cinza** | Mapa em blocos, encontros, portões, cofres, Lança-Brasa, Capataz, nova volta | 10 voltas seguidas sem inimigo preso, portão travado ou cofre duplicado |
| **M7 Chefe e Perigo** | Rei Migalha, lendários, Perigo, resumo da volta | Luta em 60 a 80 s; 4 de 5 vencem em até 2 tentativas; volta 2 em 3 a 6 min; Perigo muda vida, dano e loot conforme a tabela |
| **M8 Arte e som** | Modelos, cenário, luz, efeitos, áudio, falas | 60 FPS em 1080p no PC de referência em L3 e no chefe; todos os assets em `LICENCAS.csv` |
| **M9 Entrega** | Opções, remapeamento, Tranquilo, ajustes | 5 pessoas jogam de 10 a 15 min sem ajuda nem travamento; a maioria começa a volta 2 sozinha |

**Regra do M4:** se repetir a sala cinza por loot não tiver graça, ajustar ritmo e impacto antes de construir área ou arte.

**M0:** implementado em 25/12/2026. Falta a dupla testar o `.exe` com um controle de verdade, abrir em um PC sem Godot e escolher a câmera.

**M1 a M4:** implementados em 25/12/2026 e cobertos por testes automáticos. O M3 virou arte própria no Blender em vez do Knight da KayKit. **Falta testar com gente:** se a pessoa quer outro bando, se entende o cartão em 2 s, se repete por vontade própria e quanto tempo leva para derrubar um bando. Provisório: um só tipo de inimigo, sons sintetizados e interface simples.

**Exportação:** **[Fato]** exige os modelos de exportação [4]. Em cada PC, rodar uma vez `tools/install_export_templates.ps1`; depois, `tools/build.ps1` testa e gera `build/Crownfall.exe`.

## 16. Riscos

| Risco | Como saber | Resposta |
|---|---|---|
| Segurar o botão ficar monótono | M2: a pessoa para de se mover | Mais impacto e recargas menores antes de novos sistemas |
| Repetir a mesma área cansar | M7: ninguém passa da volta 3 | Mais composições, depois a criatura do tesouro |
| Tempos reais fugirem da simulação | M4: comparar com `sim_loot.gd` | Ajustar vida e queda, uma variável por vez |
| Golpe inimigo sumir no meio dos efeitos, já sem marca no chão | M8: golpe tomado sem ser visto | Limitar efeitos; pose e som do golpe bem legíveis |
| Clipes não baterem com os tempos | M3 | Acelerar o clipe; os ticks mandam |
| Escopo crescer | Algo fora deste arquivo | Entra um, sai outro de custo igual |

## 17. Decisões que dependem do usuário

Enquanto não houver resposta, vale a recomendação.

1. **Tema e tom:** o visual já é fantasia sombria (seção 13). Falta decidir se a história e o nome "O Rei Migalha" continuam bem-humorados. Responder antes do M8.
2. **Câmera:** decidido em 25/12/2026: só a terceira pessoa. Em 30/12/2026 o dono aprovou uma exceção, só no lobby: a visão de cima.
3. **Baixar músicas e efeitos da seção 13:** todos gratuitos. Os modelos não são mais necessários.
4. **Modelos de exportação do Godot 4.8:** instalados neste PC em 25/12/2026.
5. **PC de referência:** qual máquina mais fraca que a sua (RTX 5070, segundo o estudo 08) vai validar os 60 FPS? Responder antes do M8.
6. **Nome do jogo:** pode esperar, mas a pasta de save precisa de um nome fixo antes do M5.

## Fontes

Consultadas em 25/12/2026, documentação da versão 4.8. Licenças: links da seção 13. As referências de design estão em cada estudo; várias são wikis, fóruns ou resumos de busca e aqui serviram só de inspiração.

1. https://docs.godotengine.org/en/4.8/classes/class_physicsdirectspacestate3d.html
2. https://docs.godotengine.org/en/4.8/tutorials/physics/interpolation/advanced_physics_interpolation.html
3. https://docs.godotengine.org/en/4.8/classes/class_diraccess.html
4. https://docs.godotengine.org/en/4.8/tutorials/export/exporting_projects.html

## Acabamento da imagem: gótico com grama musgo (26/12/2026)

Pedido da pessoa: "Gótico sombrio só que quero a grama um verde musgo e o céu continua aql mesmo".

- Só muda a imagem, sem tocar no mapa, nos personagens nem no céu. Fica em `scenes/areas/night_finish.gd` e nos shaders `gothic*` da pasta `scenes/areas/shaders`.
- Saturação de 18% na pedra, tom levemente frio, contraste de 1,65, cantos escurecidos e grão leve. Ao longe a cor volta aos poucos, para a névoa combinar com o céu.
- Grama marcada por stencil e pintada de verde musgo. Além de 36 m ela encolhe até sumir, em vez de ficar transparente.
- Capa, brasa, fogo, cristal e runas guardam a cor. Feixes de raridade, golpes e interface são desenhados depois do acabamento e não mudam.
- Vale no mapa. A sala de testes continua com a luz neutra. `-- --plain` desliga, para comparar; `tools/look_shots.gd` fotografa sete pontos com e sem ele.

## Ragdoll híbrido e impacto (26/12/2026, pedido do dono)

- **Corpo físico:** 13 partes (quadril, tronco, cabeça, braços, antebraços, coxas, pernas e pés), criadas a partir do esqueleto de cada modelo. Joelho e cotovelo são dobradiças; o resto abre em cone com torção limitada. Os GLBs não mudam.
- **Morte:** conta uma vez, paga XP, ouro e item na hora, libera a onda e não bloqueia ninguém. O corpo sai da pose do golpe, com impulso na parte atingida. Guardião e Acorrentador ajoelham antes de tombar; o Rei tomba em câmera lenta.
- **Postura:** cada golpe tira `poise` do inimigo (`data/attacks`). Zerou, ele cai (comuns e Capataz) ou para por mais tempo (Guardião, Acorrentador). O Rei não para nem cai. Depois de levantar, fica 2,5 s sem poder cair de novo (Capataz, 5 s).
- **Esqueletos comuns (27/12/2026, pedido do usuário):** Ossada e Lança-Brasa têm três jeitos cada (`art/pack.py`), sorteados em rodízio para o bando sair sempre misturado: na Ossada, agachado, facão no ombro e manco; no Lança-Brasa, guardião da brasa, cansado e altivo. Cada jeito tem parado, andar, passo para os lados, duas reações de dano e quatro golpes ou arremessos, nunca o mesmo duas vezes seguidas. As pernas seguem a velocidade real. Tempo, dano, alcance e aviso são os mesmos para todos os golpes. Filme: `tools/skeleton_film.gd`.
- **Levantar:** de costas ou de bruços, conforme o lado em que parou, com 22 ticks de passagem da pose da física para a animação.
- **Força por classe:** grupo Force de cada ataque (lançar, erguer, lado, torção, tombo, postura, altura, radial).
- **Peso por inimigo:** `data/impact/*.tres`. **Sensação geral:** `data/game_feel.tres` (pausas de 33 ms e de 50 a 83 ms, tremor, poeira, câmera lenta, limites).
- **Limites:** 10 corpos com física ao mesmo tempo, os mais próximos da câmera primeiro; os outros usam uma queda animada. No máximo 30 cadáveres, 7 s no chão e 1,3 s para se desfazer.
- **Golpe leve no herói (02/01/2027, à espera do ok do dono):** o tronco cede para o lado do golpe, em todas as classes, sem tirar o comando (`LIGHT_BEND` e `LIGHT_FLINCH` em `player.gd`).
- **Parede (idem):** inimigo empurrado por um golpe do herói contra a pedra, a 3 m/s ou mais, bate, levanta poeira e fica aberto por 48 ticks (30 nos de elite), sem aparar nem rolar. Sem dano a mais; a parede só vale de novo depois de 4 s. Reis, chefes grandes e animais ficam de fora.
- **Vibração do controle (idem):** `scripts/rumble.gd`, com força própria para golpe dado, recebido, queda, morte, parede e golpe aparado. Opção de 0, 50 ou 100% na pausa e na tela inicial. Ver com `tools/jogar_resposta.ps1`.
- **Sala de testes:** `Crownfall.exe -- --impact`. **Medição:** `Crownfall.exe --disable-vsync --max-fps 0 -- --bench --horde=50`.
- O projeto usa `AnimationPlayer` com modificadores de esqueleto; não há `AnimationTree`.

## Personalização do Guerreiro (26/12/2026, pedido do dono)

- **Escolhas:** homem ou mulher, 5 cabelos (trança, rabo de cavalo, curto, longo solto, raspado dos lados), 4 opções de máscara (nenhuma, meia máscara de osso, ferro rachado com brasa, lenço escuro) e elmo à mostra ou não. Não há controle de altura nem de proporção: os modelos vêm prontos.
- **Tela:** aparece no jogo novo, depois da classe, com o herói em pose relaxada; "Mudar aparência", no menu, abre a mesma tela para o jogo salvo. Dá para provar as três armaduras ali, só na imagem.
- **Elmo e máscara:** com o elmo à mostra, cabelo e máscara somem.
- **Salvamento:** a escolha vai no campo "body". Um jogo antigo, ou um valor que não existe mais, abre com o homem, a trança e o elmo.
- **Armaduras:** cada uma tem um arquivo para cada corpo (`set_<conjunto>_<sexo>.glb`). A Lendária usa o conjunto do dragão, a Épica usa o de aço e as outras o da águia.
- **Cabelo comprido:** a trança e o longo solto caem por cima da gola, com as pontas presas ao tronco. Na gola alta do dragão entra um arquivo mais curto do mesmo cabelo.
- **Rosto:** do maxilar para cima, tudo segue só o osso da cabeça e tem a forma do modelo de origem; `art/check_face.py` confere.
- **Guarda (aprovada pelo dono em 26/12/2026):** as mãos e a espada ficam 11 cm à frente e acima, com o cotovelo esquerdo aberto, para o braço não entrar na barriga. Cada golpe sai da guarda nova antes do impacto e volta depois dele; tempo, alcance e quadros de impacto não mudam. `art/guard_ahead.py` aplica por cima do `hero.glb`: se o modelo for gerado de novo, rodar de novo. A versão anterior está na marca `guarda-original` do git.
- **Braços em repouso (pedido do dono em 27/12/2026):** parado, andando e parando sem a espada na mão, os braços descem para perto do corpo, com um valor para cada corpo e armadura (`RestingArms.SETS`), até onde as placas deixam. É um ajuste por cima das animações, que não mudaram; na luta ele se desfaz em 0,2 s. `art/resting_arms.py` mede.
- **Pose parada com a espada na mão (aprovada pelo dono em 27/12/2026, a partir de fotos dele):** duas mãos no cabo na altura da barriga, esquerda em cima, perto da guarda; lâmina para cima, 25° à frente, ao lado do rosto; respiração lenta. `art/sword_stance.py` grava a pose no `idle` e no começo e no fim dos golpes: na saída a mão esquerda escorrega para baixo, onde os golpes a têm. Entre as duas pontas os movimentos não mudaram, então tempo, alcance e impacto são os mesmos. O cotovelo abre um valor por armadura (`RestingArms.GUARD`, medido por `art/guard_elbows.py`). Para voltar à guarda anterior: etiqueta `guarda-a-frente`, com `git checkout guarda-a-frente -- assets/models/hero.glb` e `RestingArms.GUARD` zerado.
- **Descanso no ombro (pedido do dono em 29/12/2026: "uma hora ele ia cansar"):** parado, o Guerreiro apoia a lâmina no ombro direito, com o pé esquerdo na frente e as duas mãos penduradas no cabo, como numa guarda de tratado antigo de espada de duas mãos. Clipes novos no `hero.glb`: `shoulder` (respira, troca o peso de pé e ajeita a espada uma vez a cada 8 s), `hoist` (da guarda de 27/12 para o ombro), `stop_shoulder` (freada da corrida) e `attack_1_shoulder` (primeiro golpe saindo do ombro). Depois de um golpe ele fica 34 ticks na guarda erguida e sobe a espada. É só visual: tempos, alcance e esquiva não mudam. Lógica em `player.gd` (`_stand_still`, `_leave_shoulder`); poses em `rested()` de `art/heroes.py`.
- **Como refazer:** `art/bodies.py` (corpos e armaduras), `art/hairs.py` e `art/masks.py`; `art/check_fit.py` e `art/check_hair.py` medem o que atravessa. Só o Guerreiro tem peças separadas; as outras classes ficam para depois.

## Lobby novo: duas maquetes em avaliação (28/12/2026, pedido do dono)

O dono pediu para refazer o lobby. A Praça da Coroa abaixo continua sendo a do jogo até ele escolher; a etiqueta `lobby-praca-da-coroa` guarda o ponto de partida.

- **Como abrir:** `-- --square=cathedral` (catedral sem teto) ou `-- --square=courtyard` (pátio em degraus). Sem isso, abre a praça de sempre.
- **Regras iguais às da praça:** nascer, espelho, portal, caçada e volta (`LobbySketch`, `tests/test_square_sketches.gd`). A câmera começa mais baixa, para mostrar menos chão.
- **Provisório:** paredes, pilares, arcos, escadas, torres e lajes são formas simples de `tools/build_sketches.gd`. Coroa, portal, banca, forja, quadro, espelho, estátuas, braseiros e castelo são peças que já existiam.
- **Tapete (pedido do dono em 28/12/2026):** malha própria que segue as lajes e os degraus, com 2,5 cm de espessura; desenho em `art/carpet.py`, desgaste e queimado em `carpet.gdshader`.
- **Fotos:** `tools/square_look.gd`, aberto por `tools/play.gd`.

## O Céu Cativo: o lobby do jogo (30/12/2026, aprovado pelo dono)

O dono mandou uma captura de um esconderijo celestial de outro jogo e pediu "mais ou menos assim, com vfx, sfx". Ele viu e aprovou a troca no mesmo dia. O Pátio da Coroa continua no projeto, sem mudança.

- **História:** a sala escondida embaixo do castelo. Ver "A história: os sete Reis" na seção 10.
- **Como abrir:** é o que abre sempre. O pátio de antes abre com `-- --square=court`; a etiqueta `antes-do-ceu-cativo` guarda o ponto de volta. Mesmas funções do pátio: portal, espelho, mercador, forja, quadro, cinco lugares para nascer.
- **Chão:** `captive_sky.gdshader`, quatro camadas de estrelas e nebulosa vistas através de um vidro. Os passos deixam anéis fracos; de vez em quando cai uma estrela. Raio de 20,6 m, com lajes quebradas na borda.
- **Peças:** três aros que giram, constelação de cada uma das sete classes, gaiola com a estrela sobre a coroa, portal em roda de ferro que acelera quando alguém chega. Sem créditos do Tripo.
- **Refazer:** `tools/build_heaven.gd` (mapa) e `tools/make_heaven_sounds.js` (sons). O que se mexe fica em `lobby_heaven.gd`.
- **Sons:** ambiente, portal, aros, estrela, travessia e passos no vidro (`HeavenSounds`).
- **Fotos, medição e filme:** `tools/heaven_look.gd` e `tools/heaven_film.gd`, abertos por `tools/play.gd`. **Testes:** `tests/test_square_heaven.gd`.
- **Medido no projeto (não no .exe), RTX 5070, 1920x1080, mediana da placa de vídeo, duas rodadas:** ultra 3,7 e 4,0 ms (pátio: 6,2 e 6,0); alta 2,4 e 2,6 ms (pátio: 4,0 e 3,7).


### Visão de cima do lobby e ponteiro do mouse (30/12/2026, aprovados pelo dono)

- **Só no lobby.** Três voltas da roda além do zoom máximo e a câmera sobe para uma vista inclinada do salão inteiro; rolar de volta, na distância mais perto, desce para a terceira pessoa.
- **Andar:** clique no chão, ou segure o botão para o herói seguir o ponteiro. WASD continua valendo e cancela o clique.
- **Usar:** passar o ponteiro acende o lugar e mostra o nome; clicar leva o herói até lá. O espelho e o portal abrem sozinhos na chegada.
- **Ver melhor:** o herói ganha uma luz e um anel fino; paredes, árvores e rochas da frente somem e deixam só a sombra. Encostar o ponteiro na borda desliza a vista.
- **Ponteiro:** ferro escuro com borda dourada, todo dourado sobre o que dá para clicar. Vale para o jogo inteiro (`assets/ui/cursor/`).
- **Onde está:** `scenes/main/overhead_view.gd` e `camera_rig.gd`. Teste: `tests/test_overhead.gd`. Filme: `tools/film.sh -- overhead_film <nome> --film`. O FPS nesta vista ainda não foi medido.

### Ferreiro e mercador (30/12/2026, visual aprovado pelo dono)

- Dois homens-dragão pequenos e secundários. O ferreiro (1,75 m até a ponta do chifre) trabalha na forja; o mercador (1,60 m) fica na banca, olhando uma moeda.
- **Quando o herói chega perto**, cada um para o que faz e o cumprimenta; quando ele sai, voltam ao trabalho. Ainda não há fala, nome, loja nem conserto: a tecla continua mostrando "em breve".
- **Trabalho do ferreiro:** volta de 7 s com três marretadas (1,0, 2,5 e 4,0 s), com faísca, clarão e som de bigorna no instante do golpe.
- **Forja nova:** boca com presas, olhos em brasa, coroa partida e chifres, um deles quebrado, como o do dono dela. A forja antiga ficou só no Pátio da Coroa.
- **Onde está:** `scenes/areas/lobby_folk.gd` (os dois), `scenes/areas/lobby_heaven.gd` (lugares), `art/folk.py`, `art/folk_moves.py` e `art/smithy.py` (modelos). Fotos e filme: `tools/folk_look.gd`. Teste: `tests/test_lobby_folk.gd`.

## Pátio da Coroa: o lobby novo (28/12/2026, escolhido pelo dono)

O dono escolheu o pátio em degraus ao pé do castelo, com o tapete e arcos quebrados da catedral. Construído por `tools/build_court.gd` em `scenes/areas/lobby_court.tscn`; abre com `-- --square=court`.

- **Coroa:** uns 13 m, aro rompido, uma ponta caída, uma sem a parte de cima e duas tortas; cravada numa cratera em brasa.
- **Fogo:** línguas em pé a distâncias diferentes (`blaze.gdshader`), fagulhas e fumaça (`LobbyCourt`).
- **Créditos do Tripo (uma geração por peça; teto de 280, estimativa de 40 cada, o Tripo não mostra o saldo):**

| Peça | Data | Estimativa |
|---|---|---|
| Coroa partida (`court_crown_v1`) | 28/12/2026 | 40 |
| Parede com janela gótica (`court_wall_v1`) | 28/12/2026 | 40 |
| Pilar com capitel | 28/12/2026 | recusado: saldo esgotado, nada gasto |

Como ficou: nasce-se num patamar três metros acima do pátio, e o tapete desce a escada, passa queimado junto da cratera e sobe até o portal, no terraço ao pé do castelo. À esquerda ficam a forja, o espelho e uma arcada desabada; à direita, o mercador, o quadro e um memorial ao rei que caiu. Cada loja tem luz própria. As arcadas têm um degrau com rampa: o herói não sobe 40 cm sozinho. Fora dos muros só há silhuetas, sem luz nem névoa, para que o fundo nunca fique mais claro que a noite.

Medido no ultra, 1920x1076, RTX 5070: mediana de 5,5 a 6,5 ms por quadro (155 a 180 FPS), pior quadro 9,2 ms. Foi o lobby do jogo de 28 a 30/12/2026. A praça redonda de antes continua no projeto e abre com `-- --square=old`.

O saldo acabou na terceira peça. O resto foi feito sem o Tripo: pilares e arcos montados pedra por pedra por `tools/build_court.gd`, fachada e pontas de torre recortadas do castelo que já existia.

## Praça da Coroa: o lobby (27/12/2026, pedido do dono)

- **Caminho:** menu → classe → aparência (só o Guerreiro) → nasce na praça → portal → caçada → praça. "Continuar" também entra pela praça. O save não mudou de formato: os antigos abrem.
- **Na praça:** o herói anda e corre com a câmera do jogo e a espada nas costas. Não há inimigos, dano, golpes nem poção. O HUD mostra só vida, nível, ouro e o que está perto. Toca a música do acampamento, com o som do pátio.
- **Pontos** (`Lobby.SPOTS`), com a tecla de interagir: o portal leva à caçada, e o espelho abre a tela de aparência. A banca, a forja e o quadro só dizem o nome e "em breve", até o dono definir itens e história.
- **Câmera na praça:** ela chega mais perto antes que um pilar cubra o herói (`CameraRig.soft_radius`, só na praça), e as pedras sólidas não ficam pontilhadas perto da lente. Os pilares caídos têm colisão; à forja se chega pelo lado da coroa.
- **Câmera sem espaço (praça e caçada):** com menos de 2,6 m livres atrás do herói, a câmera sobe por cima dele em vez de entrar nele (`CameraRig.ROOM`), para a espada e as asas não taparem a tela. Ao sair do espelho ela nasce virada para o lado com espaço (`look_to_open`). `tools/camera_squeeze.gd` fotografa os casos.
- **Volta para a praça:** ao cair, ou 9 segundos depois da morte do chefe. O que estava no chão é recolhido e nada se perde. O portal leva à onda em que o herói parou. Esta regra vale no jogo; nos testes do mapa, a onda recomeça ali mesmo (`Arena.ends_in_square`).
- **Limites:** uma parede invisível a 22 m do centro. Ela e as peças grandes também seguram a câmera.
- **Uma cena só:** a praça é carregada enquanto o menu está aberto e fica a 1 km do mapa. Quem não está em uso é escondido e para (`Arena.set_away`, `Lobby.sleep`). Só há um ar no mundo, emprestado por quem está em uso.
- **Pronto para o online, ainda sem rede:** `HeroSheet` é a ficha do herói (classe, aparência, nível, equipamento) em dados simples, sem cena nem comandos; `HeroInput` é de onde vêm os comandos, e o herói de outra pessoa receberá outro; `Lobby.SPAWNS` tem cinco lugares para nascer.
- **Testes:** `tests/test_square.gd`. **Filme do caminho:** `tools/square_film.gd`, aberto por `tools/play.gd`.

## Combate em grupo: Brecha e buffs (29/12/2026, escolhido pelo dono)

**Brecha:** uma habilidade abre, outra fecha. Dura 5 s e reabrir só renova o tempo. Fechar a própria dá +25% de dano no golpe; fechar a de um aliado dá +50% e adianta 15% das recargas que faltam aos dois. Depois de fechada, o inimigo fica 4 s sem aceitar outra. Golpe comum não abre nem fecha, e uma habilidade nunca fecha a que acabou de abrir. Vale no chefe.

| Classe | Abre | Fecha | Escudo |
|---|---|---|---|
| Guerreiro | Golpe Atordoante, Empalar | Redemoinho, Queda da Coroa | Empalar |
| Algoz | Passo Ausente, Portões Abertos | Ida e Volta, Sentença | Portões Abertos |

**Buffs** (`data/buffs/`, `StatusComponent`): chegam a quem usou e aos aliados em 12 m, só se o golpe acertar. O mesmo buff não soma: fica o mais forte e o tempo renova.

| Buff | Efeito | Tempo |
|---|---|---|
| Escudo | absorve 15% da vida máxima | 5 s, depois 10 s sem aceitar outro |
| Força | +15% de dano | 8 s |
| Pressa | habilidades 1 a 3 recarregam 20% mais rápido, andar +10% | 6 s |
| Cura | até 12% da vida, teto de 30% a cada 20 s | na hora |

**Números que mudaram para caber a Brecha:** Portões Abertos empurra cerca de 1,8 m (`launch` 9,0 para 2,4; `lift` 2,6 para 2,0) e Passo Ausente cerca de 2 m (`launch` 10,0 para 2,4; `lift` 2,6 para 2,0), para o inimigo ficar ao alcance de quem fecha.

**Teste sozinho:** `godot --path . -- --group`. F1 classe, F2 inimigos, F3 o aliado abre agora, F4 aliado, F5 Escudo nos dois, F6 inimigos atacam, F7 zera recargas, F9 Força, F10 Pressa e F11 Cura nos dois, F8 esconde a lista. Sem rede por enquanto: cada Brecha já guarda quem a abriu.

## Peças de cenário para repetir (29/12/2026, pedido do dono)

O braseiro antigo foi reprovado. Sete pedidos ao Tripo, nenhum repetido, deram 13 peças. Custo estimado de 210 a 340 créditos (o Tripo não mostra o saldo); as três colunas saíram de um pedido só. **O dono reclamou de pilares demais: não gerar mais nenhum, e perguntar antes de qualquer geração nova.**

- **Prontas para arrastar:** `scenes/props/*.tscn`, com malha, colisão, chama e luz. Pivô no chão; na tocha de parede, a parte de trás fica em z = 0. A tocha não tem colisão.
- **Peças:** brazier, wall_torch, candelabrum, lantern_post, broken_knight, column_tall, column_broken, column_fallen, gothic_chest (não abre), banner_stand, old_barrel, old_crates, broken_crate. De 4.500 a 16.000 triângulos.
- **Refazer:** `art/props/make.py` (Blender) e depois `tools/build_props.gd` (Godot).
- **Materiais:** `forged.gdshader` usa o metal e a rugosidade da própria imagem. `flame.gdshader` desenha línguas, fumaça e fagulhas em uma malha só.
- **Onde estão:** `tools/place_props.gd` espalha as peças e grava `scenes/areas/props_court.tscn` (lobby, 28) e `props_kingdom.tscn` (caçada, 49). Na caçada cada peça procura sozinha a borda mais próxima, fora do chão onde os inimigos andam, então a navegação não muda.
- **Personagens (aprovado pelo dono em 30/12/2026):** `scenes/components/character_paint.gd` diz do que cada um é feito. `armour.gdshaderinc` cuida de aço, ouro, pano, couro e pele (classes, Rei, Capataz de armadura, Guardião, Bispo e Duelista); `carrion.gdshaderinc`, de osso, carne e ferro velho (esqueleto, zumbi, Minotauro, Capataz das Correntes, Devorador e o esqueleto coroado). O shader descobre a matéria pela cor da imagem. O Ceifador e as armas ficam com o material simples, menos a Ruína dos Reis. Muros e chão ganham relevo em `prop.gdshader` e `ground.gdshader`.
- **Fogo de verdade:** braseiro, tocha, fogueira do acampamento e a coroa do lobby usam a mesma folha de 64 quadros (`assets/map/textures/fire_sheet.png`), simulada no Blender por `art/props/fire.py` e juntada por `fire_sheet.py`. A cor nasce em `fire.gdshaderinc`. A vela é uma gota desenhada em `flame.gdshader`.
- **O braseiro novo tomou o lugar do antigo** no lobby e na caçada, porque usa os mesmos arquivos de malha.
- **Fotos:** `tools/brazier_look.gd` e `tools/props_look.gd`, abertos por `tools/play.gd`.
- **Medido no projeto (não no .exe), qualidade 2, 1920x1080:** lobby 4,7 ms por quadro; com 60 peças a mais, 5,8 ms (95% dos quadros até 10,1 ms).

## Campo aberto: a tela inicial e o começo do jogo (29/12/2026, pedido do dono)

O dono mandou a foto de como a tela inicial deve ser e o céu 360 dela, e pediu que o mesmo campo seja o primeiro mapa: aberto, vivo, com o castelo ao fundo e os mini tutoriais no caminho. O Novo jogo começa nele: a estrada ensina os comandos e termina na luta com o Capataz, no portão do castelo. Vencer abre o portão, que leva ao pátio. Quem continua uma partida vai direto ao pátio.

- **Cena:** `scenes/areas/field.tscn`, com 1.024 m de lado que dá para pisar e montanhas até 4 km. A estrada tem uns 500 m, do herói ao portão. O ponto (0, 0) é onde o herói da tela inicial está.
- **Refazer:** `art/sky/field_sky.py` (Blender) e depois `tools/build_field.gd` (Godot, com janela: sem ela os pinheiros são salvos vazios).
- **Céu:** a imagem do dono tem 1.774 pixels para 360 graus. O script amplia para 8.192, recorta as nuvens com ruído, fecha a emenda e usa só a parte acima do horizonte. A luz acompanha o sol dela, com 14 graus de diferença.
- **Capim:** `scenes/areas/field.gd` põe quadrados de capim em volta da câmera, em três distâncias, mais espigas e flores. A altura do chão, o vento e as pegadas do herói são calculados no shader.
- **Castelo:** pedras, ameias, janelas, grade e portas feitas por `tools/castle_mason.gd`, para ser visto de perto, com uma versão leve para longe. A grade e as portas se movem.
- **Caminho:** `scenes/areas/journey.gd` mostra as lições (as teclas vêm dos comandos configurados) e chama a cena da chegada.
- **Chegada ao castelo:** `scenes/areas/arrival.gd`, uns 29 segundos num relógio só. O herói sobe o morro, os corvos fogem, o céu fecha, a grade sobe, o Capataz sai arrastando as correntes e urra, o herói saca a arma, aparece CROWNFALL e a luta começa sem corte. Segurar Espaço (A no controle) pula. Cair na luta não repete a cena. O Capataz daqui tem 42% da vida e 60% do dano do das caçadas.
- **Classes na cena:** a última tomada baixa a mira conforme a altura da cabeça de cada classe, para o título não cobrir o rosto. O Algoz e o Lutador lutam com manoplas, então não sacam nada.
- **Sons da cena:** as correntes são geradas por `art/arrival_sounds.py` (Blender); passos, grade e urro são os que o jogo já tinha.
- **Teste e filme da cena:** `tests/test_arrival.gd` e `tools/arrival_look.gd <nome> <classe> film`.
- **Fotos e medida:** `tools/title_look.gd` e `tools/field_look.gd`, abertos por `tools/play.gd`. Medido no projeto, qualidade 2, 1920x1080, com outros testes usando a placa: 12 a 13 ms por quadro.

## Mundo aberto: Vale da Vigília (30/12/2026, pedido do dono)

O dono pediu um mundo aberto feito com ruído procedural, bonito e com lugar para história e farm, e um minimapa translúcido. Viu as imagens e aprovou ("ficou bom"). O portal do Sky Lobby leva até ele, com volta.

- **Ver:** `godot --path . -- --mundo` (com `--classe=` escolhe o herói; aberto assim, não grava progresso).
- **Tamanho:** uma faixa de 512 x 512 m emendada no fim do campo aberto, que não mudou. Estrada, riacho com vau, bosque, dois grupos de inimigos, fogueira e a ruína da Casa da Vigília, sem pilares.
- **Terreno:** feito uma vez, com semente fixa, por `tools/build_world.gd`: camadas de ruído, degraus de pedra, erosão por 52 mil gotas e o leito do riacho. Todo mundo joga o mesmo mapa.
- **Pedaços:** 16 de 128 m, em `assets/map/world/`. Só os próximos ficam carregados, cada um com seu mapa de caminhos para os inimigos. Longe, entram um relevo simples e pinheiros em imagem.
- **Caminho dos inimigos:** `scripts/ways.gd` olha só os pedaços em volta e faz no máximo duas buscas por tick.
- **Minimapa:** `ui/map/mini_map.gd`, no alto à direita, 372 x 250. O terreno em relevo, visto por trás do herói, a 135 m, e girando com a câmera: pinheiros, pedras, ruína, estrada clara, riacho e, em dourado, o caminho até a missão principal. O "N" corre pela borda. O que ainda não foi visitado fica escuro. Ícones: fogueira, lugar, portal, baú e inimigo (vermelho).
- **Mapa grande:** tecla M (direcional para baixo no controle), `ui/map/map_screen.gd`. O vale inteiro com o norte para cima, nomes e legenda. O jogo para enquanto está aberto. Lugar novo entra nos dois mapas com `MiniMap.add_mark`.
- **Capim mais leve (30/12/2026):** quadrado onde nada nasce não é desenhado, e cada planta tem uma versão com menos pontas para longe (`fine_until` em `field.gd`, só no mundo aberto). O visual aprovado foi comparado em fotos do mesmo lugar.
- **Gráfico Baixo e Médio:** a sombra do sol vai menos longe (70 e 115 m, contra 170), e o Baixo não tem os raios de luz na névoa. Alto e Ultra não mudaram.
- **Medido** no projeto (não no `.exe`), RTX 5070, 1920x1080, qualidade 2, sem inimigos, média de quatro lugares, com outros programas usando a placa: de 9,2 para 5,5 milhões de triângulos e de 12,7 para 10,0 ms de placa por quadro. No gráfico Baixo, de 5,4 para 3,2 ms.
- **Travessias:** o herói automático cruza a faixa da estrada até dentro da ruína, ida e volta, por dez linhas diferentes, duas vezes cada: 20 de 20, sem cair nem prender. A porta da ruína fica do lado oposto ao da estrada.
- **Falta:** jogar e medir num PC fraco e no `.exe`.
- **Clima (30/12/2026, pedido do dono; branch `clima`):** `scenes/areas/world/weather.gd`. Limpo (o visual aprovado), névoa, chuva e tempestade com raio e trovão, um virando o outro em 28 s. Só visual e som: não muda a luta. A primeira ida é sempre no tempo limpo. Durações e valores de cada tempo ficam em `LASTS` e `LOOKS`. Ver um só: `-- --mundo --tempo=limpo`, `nevoa`, `chuva` ou `tempestade`. Fotos e medida: `tools/weather_look.gd`. Sons feitos por `tools/make_weather_sounds.js`. Medido em 960x540, qualidade 2: a chuva não custou mais que o tempo limpo.
- **Teste e fotos:** `tests/test_world.gd`; `tools/world_look.gd`, `tools/world_walk.gd` (travessias) e `tools/world_weight.gd` (o que pesa), abertos por `tools/play.gd`.

### Segredos do mundo aberto (31/12/2026, pedido do dono; branch `segredos`, à espera de aprovação)

Cinco lugares por saída, sorteados entre 14 clareiras. Nada aparece no mapa: um sinal leva até eles. `-- --mundo --segredos` (ou `tools/jogar_segredos.ps1`) põe os cinco perto do início.

| Lugar | Sinal | O que acontece | Prêmio |
|---|---|---|---|
| Túmulo | corvos em círculo | Tocar a arma levanta o Herói Caído (Guerreiro, Ninja ou Ceifador), que duela sozinho: emenda golpes, avança, apara, rola e, ferido, usa a habilidade da classe. 2600 de vida | 60 de ouro e um item Épico ou melhor |
| Sino amaldiçoado | fumaça | Até 5 badaladas, cada uma com uma onda 12% mais forte. Dá para parar quando quiser; quem cai ou vai embora perde o que juntou | 30, 70, 130, 210 ou 320 de ouro; item Incomum a partir da 3ª, Raro na 5ª |
| Carniceiro | sangue no chão | Rouba 15% do ouro (de 8 a 80) e foge; rolar evita o roubo. Escapa em 26 s ou a 46 m. Sem ouro no bolso, ele luta | o dobro do que levou |
| Baú | qualquer um | Abre na hora | 45 de ouro e um item |
| Emboscada | qualquer um | Igual ao baú, mas chama inimigos; abre depois da luta | 90 de ouro e item Incomum ou melhor |

- O Carniceiro também pode aparecer depois de uma luta (chance de 40%, no máximo uma vez a cada 4 minutos).
- Cair ou sair no meio da perseguição devolve o ouro roubado. O que já foi descoberto continua descoberto naquela saída.
- Código em `scenes/areas/world/secrets/`, inimigos em `scenes/enemies/fallen/` e `scenes/enemies/scavenger/`, testes em `tests/test_secrets.gd`, fotos com `tools/secrets_look.sh`. Nenhum modelo novo.

### Fortaleza do vale (31/12/2026, pedido e aprovação do dono)

Um forte pequeno a uns 110 m da entrada do vale, tomado pelos inimigos. Aparece na lista de missões ("Liberte a fortaleza"), mas é opcional. `-- --mundo --fortaleza` (ou `tools/jogar_fortaleza.ps1`) começa perto dele, sempre tomado, sem gravar.

- **Entradas:** o portão, com a grade meio erguida, e um trecho caído do muro da direita.
- **Guarnição, em três partes:** guarda do portão (2 ladrões, 1 zumbi, 1 brasa); pátio (2 ladrões, 2 zumbis, 2 brasas); Capitão da Fortaleza (o Capataz com 35% mais vida e 10% mais dano) com 2 ladrões. Cada parte vem quando sobra um da anterior. Quem se afasta mais de 58 m ou cai encontra a guarnição inteira de novo.
- **Libertar:** 160 de ouro e um item Raro ou melhor (o Épico das raridades antigas). Os panos negros viram vermelhos com a coroa, a fogueira do pátio acende e o forte entra no mapa. Fica livre para sempre naquela partida (`Session.forts`).
- **Descanso:** chegar à fogueira cura tudo, devolve a poção e salva. Quem cai depois disso, na mesma saída, levanta no forte, em vez de voltar ao Sky Lobby.
- **Viagem:** na fogueira, a tecla de interagir abre a lista: Entrada do vale, Fogueira da mata (se já descansou nela nesta saída) e Sky Lobby. No portal do Sky Lobby, com o forte livre, dá para escolher a Fortaleza. Com inimigo a menos de 26 m não se viaja.
- **Como foi feito:** pedras por `tools/build_fort.gd`, com o pedreiro do castelo (`castle_mason.gd`), versão leve para longe e caminhos dos inimigos refeitos só naquele pedaço (`assets/map/world/fort/`). Os arquivos do mapa aprovado não mudaram: o chão de terra do pátio é pintado ao abrir. Nenhum modelo novo, nenhum crédito.
- **Código:** `scenes/areas/world/fort/`, `ui/screens/travel_screen.gd`. Os objetos do pátio são sólidos e estão em `fort_plan.gd`; ao mudar um deles, rode `tools/build_fort.gd` de novo, para os inimigos saberem o caminho. A fogueira (`scenes/props/bonfire.gd`) é a mesma das fogueiras do mundo. Testes em `tests/test_fort.gd`, fotos com `tools/fort_look.sh`.
- **Junto:** corrigido um clarão branco que podia aparecer na ponta do feixe de luz dos itens (`beam.gdshader`).

## Corpo do Guerreiro na luta (31/12/2026, pedido do dono; aprovado pelo dono no mesmo dia)

Só o Guerreiro por enquanto; levar às outras classes depende de pedido do dono. Andar, correr e guarda são os mesmos de antes: `hero.glb` não mudou. Os movimentos novos ficam em arquivos à parte, que o jogo ensina ao corpo.

- **Pés no terreno** (`scenes/components/foot_plant.gd`, ligado por `plants_feet` na ficha da classe): cada pé procura o chão, o quadril desce até o pé mais baixo e a sola acompanha a ladeira. Solta no ar, na esquiva e na queda.
- **Passo de lado e para trás:** com a mira travada e a arma na mão, ele não tira os olhos do inimigo. Velocidade: 6 m/s para a frente, 5,1 de lado e 4,2 para trás. Sem mira travada nada muda. Sete direções, correndo e andando (`art/meshy/strafe.py`, `assets/models/strafe.glb`).
- **Apanhar:** golpe forte de frente dobra o corpo e recua; golpe forte pelas costas arqueia e joga para a frente. Os dois duram os mesmos 36 ticks de antes. Golpe leve não o para, mas o corpo sente.
- **Morte:** atingido de frente, cai de costas; atingido por trás, cai como antes (`art/meshy/hurt.py`, `assets/models/hurt.glb`).
- **Golpe:** a espada atravessa o acerto e perde velocidade aos poucos, em 8 ticks, em vez de mudar de uma vez (`carries_blows`). Dano, alcance e duração são os mesmos.
- **Origem:** sete movimentos da biblioteca do Meshy, 21 créditos de um teto de 60. O 528 não serviu.
- **Ver:** `tools/slope_film.gd` (ladeira) e `tools/lock_film.gd` (mira travada), com `tools/film.sh`; `tools/before_after.py` põe o antes e o depois lado a lado.
