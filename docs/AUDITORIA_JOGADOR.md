# Auditoria da experiência do jogador

02/01/2027, sobre o `main` (`5bb22be3`), do menu ao circo, como quem joga pela primeira vez. Só leitura: nada do jogo mudou.

**Como foi feita:** leitura do código e dos textos, mais cinco fotos do jogo tiradas por outras conversas entre 31/12 e 02/01. **Ninguém jogou nesta auditoria**: o Godot estava ocupado com os testes de outra conversa. Por isso ela não julga dificuldade, sensação do golpe, som nem FPS.

## Resumo

A base é boa: cair não custa nada, a partida é salva com cópia e Continuar volta à última fogueira. O que mais atrapalha quem chega agora é informação: o tutorial ensina duas coisas erradas, quase nada é explicado depois dele, e faltam opções básicas de PC.

## Prioridade 1: corrigir antes de mostrar a mais gente

| # | O que o jogador vive | Prova | Correção sugerida | Tamanho |
|---|---|---|---|---|
| 1 | O tutorial ensina as cores erradas: diz "branco comum, azul raro, roxo épico, laranja lendário". No jogo é verde, azul, dourado e vermelho, e lendário não existe | `ABOUT_RARITY` em `ui/text.csv`; cores em `scripts/mob_rank.gd` | Trocar o texto | Pequeno |
| 2 | O tutorial manda esquivar "quando o chão ficar marcado", mas as marcas foram escondidas por decisão do dono em 30/12 | `ABOUT_DODGE` em `ui/text.csv`; `Effects.SHOWS_WARNINGS` | "Use quando o inimigo levantar a arma" | Pequeno |
| 3 | A ajuda da pausa, no teclado, não diz qual tecla esquiva. No controle diz | `HINT_KEYS` e `HINT_PAD` em `ui/text.csv` | Pôr a esquiva na lista | Pequeno |
| 4 | Quem abre um `.exe` antigo com uma partida de versão mais nova não vê Continuar, não recebe aviso, e nada do que jogar é salvo. A partida nova fica intacta. Risco real com os `.exe` mandados a amigos. Visto no código, não reproduzido | `scripts/save_store.gd`: `read` devolve vazio e `write` recusa; só um teste consulta `is_from_the_future` | Aviso no menu: "Esta partida é de uma versão mais nova do jogo" | Pequeno |
| 5 | Faltam opções básicas: sensibilidade do mouse e do controle, inverter a câmera, janela ou tela cheia, volumes separados, trocar teclas. Sensibilidade ruim faz a pessoa desistir nos primeiros minutos | Sensibilidade fixa em `scenes/main/camera_rig.gd`; a seção 11 do GDD promete várias dessas opções | Primeiro sensibilidade, inverter, janela e volumes. Trocar teclas depois | Médio |

## Prioridade 2: o que cansa ou confunde

| # | O que o jogador vive | Prova | Correção sugerida | Tamanho |
|---|---|---|---|---|
| 6 | Depois do tutorial, nada explica fogueira e pontos, forja, mercador, quadro, mapa, postura, os outros frascos e a Brecha | `show_lesson` só é usado na jornada, nos salões e no trono | Uma dica curta na primeira vez de cada coisa, com a mesma placa do tutorial | Médio |
| 7 | Muito vaivém no capítulo II: o prêmio de cada acontecimento só sai no quadro do Sky Lobby. A igreja fica a 336 m da entrada, perto de 1 minuto correndo em linha reta, por viagem. As oito fogueiras não levam a lugar nenhum; só a Fortaleza libertada leva | `Expedition.ways()`; posições em `scenes/areas/world/` | Deixar qualquer fogueira acesa levar ao Sky Lobby e de volta | Médio |
| 8 | Avisos se apagam: se o pagamento do contrato faz subir de nível, a mensagem do contrato cobre a do nível e a de que o mundo subiu | `_call_event()` em `main.gd`; o HUD guarda uma mensagem por vez | Fila: cada aviso espera o anterior | Pequeno |
| 9 | Letra pequena demais. Nas fotos em 960x540, o XP que falta é ilegível. Ele usa letra 14 e a lista de missões, 16; o GDD pede 28 em 1080p. Falta conferir em tela cheia | `ui/hud/hud.gd`, `ui/map/mission_list.gd` | Subir para perto de 20 e oferecer tamanho de texto nas opções | Pequeno |
| 10 | O nome do capítulo, embaixo do minimapa, some contra o céu ou a grama clara (corrigido: antes dizia que encostava no mapa; a foto em 1920x1080 mostrou que não) | Foto de 02/01 em 1920x1080 | Letra um pouco maior, com contorno escuro | Pequeno |
| 11 | Depois do Bobo Coroado, o objetivo diz só que o próximo Rei ainda se esconde. Parece missão perdida, não fim do conteúdo | `GOAL_WAIT` em `ui/text.csv` | Dizer que a história continua na próxima versão e o que ainda dá para fazer | Pequeno |
| 17 | Achado depois, com o jogo rodando: ao chegar ao vale pelo portal, a câmera fica dentro do redemoinho, e riscos brancos cobrem a tela até o herói andar | Foto de 02/01; o herói nasce de costas para o portal, em `Expedition.GATE` | Nascer alguns metros à frente, ou apagar o redemoinho quando a câmera está dentro | Pequeno |

## Prioridade 3: polimento e decisões

| # | O que o jogador vive | Correção sugerida |
|---|---|---|
| 12 | Os bônus de conjunto e os poderes das três espadas especiais só valem para o Guerreiro. A tela não mente, mas o item vale menos para as outras sete classes | Decisão do dono: começar pelas classes mais jogadas |
| 13 | Ao sair, o jogo avisa que "a onda atual recomeça". O jogo normal não tem ondas | Trocar `LEAVE_BODY` |
| 14 | Apertar habilidade em recarga não dá som nem sinal. A poção recusada dá | Som curto e piscada no ícone |
| 15 | A escolha de classe não diz qual é mais fácil para começar | Uma linha por classe |
| 16 | Só existe uma partida: Novo jogo apaga a anterior, com confirmação | Três espaços de partida, mais adiante |

## O que já funciona bem: não mexer

- Cair refaz só o trecho, sem perder nada, e a luta de chefe recomeça rápido.
- Sair da janela pausa. As cenas podem ser puladas.
- Raridade tem cor, forma e som, então não depende só da cor.
- A tela mostra os botões certos do Xbox e do PlayStation.
- O menu na lâmina é legível e mostra o progresso (classe, nível e Reis).

## Ordem sugerida

1. **Grupo rápido:** itens 1, 2, 3, 4, 8, 10, 11 e 13. Quase tudo é texto ou aviso.
2. **Opções básicas:** item 5, junto com a letra (9).
3. **Dicas de primeira vez:** item 6.
4. **Viagem pelas fogueiras:** item 7. Muda o ritmo do mundo aberto, então pede o sim do dono.

Cuidado: nível, mana, itens e chefes estão nas branches `balanceamento` e `fogueira`, e o combate na `combate-resposta`. Não refazer aqui. Na `fogueira`, os textos dos itens 1 e 2 continuam errados.

## Falta verificar

- Uma partida completa, do menu ao circo, com alguém que nunca jogou: onde para, onde se perde e quanto tempo leva.
- Tamanho da letra em 1920x1080, na distância normal.
- Item 4 reproduzido com um `.exe` antigo.
- Dificuldade, som e um PC mais fraco.
