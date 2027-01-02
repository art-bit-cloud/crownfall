# História e ordem dos acontecimentos

Decidido pelo dono em 30/12/2026. Para a história e a ordem das cenas, **vale este arquivo** quando outro texto disser algo diferente. Números, vida e dano continuam no `docs/GDD.md`.

O que não foi decidido está em "Em aberto". Não invente: pergunte.

## A base

- Sete Reis mantinham a ordem em Midland. O poder da Coroa está dividido entre eles, e cada um governa o seu território.
- Midland está entrando em colapso.
- O jogador é um simples aventureiro. Ao longo do jogo, ele toma o poder dos sete.
- A Coroa ainda não caiu. É o jogador quem a derruba, e daí vem o nome Crownfall.
- O **Sky Lobby** é a sala secreta embaixo do castelo, com o selo da Coroa no chão. Antes se chamava Céu Cativo. O visual aprovado não muda.

## A ordem do jogo

"Situação" é a de 30/12/2026. A branch `caca-aos-reis` ainda espera o dono jogar e aprovar.

| # | Momento | O que acontece | Situação |
|---|---|---|---|
| 1 | Escolha do personagem | O jogador escolhe uma das sete classes | Pronto no `main` |
| 2 | Introdução de Midland | Cena curta que apresenta o reino. Pode pular | Feita na `caca-aos-reis` (15 s) |
| 3 | Campo aberto | Tutorial: o caminho até o castelo ensina os controles | Feito na `caca-aos-reis` |
| 4 | Capataz no portão | Luta com o Capataz das Correntes, que guarda a entrada | Feita na `caca-aos-reis` |
| 5 | Entrada no castelo | O portão se abre e o herói entra. Pode ter um trecho curto, só de passagem, que parece grande, com inimigos fracos | Feito na `caca-aos-reis`, aprovado pelo dono em 30/12 |
| 6 | Sala do trono | O Rei espera sentado e se levanta quando o herói chega | Feita na `caca-aos-reis`, no pátio em ruínas |
| 7 | Primeiro dos sete Reis | Luta de chefe. O Rei ainda não tem nome | Feita com o corpo provisório do Rei Migalha, sem nome e sem falas |
| 8 | Derrota do Rei | O primeiro Rei cai | Feita na `caca-aos-reis` |
| 9 | Passagem liberada | A porta atrás do trono se abre e uma escada desce | Feita na `caca-aos-reis` |
| 10 | Descoberta do Sky Lobby | O herói encontra a sala secreta | Feita na `caca-aos-reis`. Falta trocar o nome na tela |
| 11 | Ativação parcial da Coroa | **Cutscene:** a primeira das sete partes se ilumina | Feita na `caca-aos-reis`, aprovada pelo dono em 30/12 |
| 12 | Corvos | Uma revoada sai do castelo e espalha que um Rei caiu | Feito na `caca-aos-reis`, na mesma cena da Coroa. Aprovado pelo dono em 30/12 |
| 13 | Começa a Caça aos Reis | Os outros seis Reis recebem a notícia e reforçam seus territórios. O jogador passa a ver onde eles estão | Falta |
| 14 | Jogo livre | O jogador explora o Sky Lobby e vai ao mundo aberto, onde ficam as dungeons com os Reis e os chefes | Ida ao mundo aberto em andamento na `caca-aos-reis`. Faltam as dungeons |

Os momentos 1 a 13 acontecem uma vez por partida. Do 14 em diante o jogador repete: Sky Lobby, mundo aberto, dungeon, Sky Lobby.

## A Coroa e a Caça

1. A Coroa no centro do Sky Lobby tem sete partes, uma por Rei.
2. Quando um Rei cai, a parte dele se ilumina.
3. A primeira vitória muda o mundo: os Reis que restam sabem do jogador e se preparam.
4. Com os sete derrotados, vem o final, nas palavras do dono: "Derrotar os reis acaba com a maldição, porém você fica com o destino do mundo em suas mãos."

## Quem é Rei e quem é chefe

| Personagem | Papel |
|---|---|
| Primeiro Rei | Um dos sete, no castelo. Sem nome. O Rei Migalha só empresta o corpo e vai sair do jogo |
| Bispo de Cera | Um dos sete Reis |
| Duelista de Espelhos | Um dos sete Reis |
| Bobo Coroado, o Rei do circo | Um dos sete Reis; o terceiro, depois do Bispo de Cera. Chega-se ao reino dele pelo portal do Sky Lobby |
| Os demais Reis | Não definidos |
| Vharog, Senhor do Pântano | Um dos sete Reis, o do capítulo V (decidido em 02/01/2027; antes era chefe comum) |
| Capataz das Correntes | Guarda do portão, não é Rei |

## Em aberto

**Muda o que se constrói primeiro**
- Como se entra nas dungeons: por nível, em ordem ou livre.

**Pode esperar**
- Nome e história do primeiro Rei; quem são os Reis que faltam; território e ordem de cada um.
- O que muda, na prática, num território reforçado.
- O que é a maldição e se o jogador escolhe algo no final.
- Lugar e prêmio do Vharog, agora Rei.
- Função do mercador, da forja e do quadro no Sky Lobby.

## O que deixou de valer

- A coroa que já tinha caído do céu.
- O Cobrador, os cofres e a Dona Quitéria, do começo da seção 10 do GDD.
- O nome Céu Cativo. Nos arquivos do código (`lobby_heaven.gd`, `PLACE_HEAVEN`) o nome interno pode ficar; muda só o que o jogador lê.
