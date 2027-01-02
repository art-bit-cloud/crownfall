# Campanha em sete capítulos

Pedido do dono em 02/01/2027. **Plano aprovado por ele no mesmo dia; etapa 1 em andamento na branch `campanha`.** A história continua valendo por `docs/HISTORIA.md`, e os números por `docs/GDD.md`.

"Decidido" é o que o dono pediu. "Sugestão" é ideia do Claude para fechar um buraco: só vale com o sim dele.

## 1. Os capítulos

| # | Capítulo | Rei | Mecânica própria | O que já existe | Situação |
|---|---|---|---|---|---|
| I | O Trono Abandonado | Primeiro Rei | Tutorial, invasão, descoberta | Tudo | Pronto |
| II | A Fé Corrompida | Bispo de Cera | Contratos e investigação | Quatro contratos e a luta | Trocar a espera por acontecimentos |
| III | O Circo dos Condenados | Bobo Coroado | Ilusões, armadilhas, desafios | Rua, bonecos, tenda e luta | Jornada em andamento na branch `circo-jornada` |
| IV | A Última Honra | Duelista de Espelhos | Duelos e provas de habilidade | Luta e mapa, só na arena de teste | Proposta do dono, já detalhada |
| V | O Reino Apodrecido | Senhor do Pântano | Exploração e sobrevivência | Arena e luta, na branch `vharog` | Vharog é Rei (decidido em 02/01); jornada a detalhar |
| VI | A Guerra Eterna | A definir | Guerra territorial e invasões | Batalhas do mundo aberto e a Fortaleza servem de base | Proposta |
| VII | A Queda da Coroa | Rei final | Consequências das escolhas | Nada: o jogo ainda não tem escolhas | Proposta |

**Regra para todo capítulo (sugestão):** um sinal no mundo, alguém que explica, uma prova com mecânica própria, o Rei, e uma mudança que fica no mundo. Se um capítulo só tem contrato e chefe, não está pronto.

## 2. Capítulo II: acontecimentos no lugar da espera

Sai a espera de 5 minutos (`QuestLine.REST`), pedida em 31/12 e cancelada pelo dono em 02/01.

| Contrato cumprido | Acontece (decidido) | Com o que fazer |
|---|---|---|
| 1. Sinos na mata | Uma igreja é invadida | Lugar novo no vale; ainda não há igreja no mapa. Inimigos atuais |
| 2. As velas acesas | Um inquisidor persegue o herói | Inimigo que aparece na estrada, foge ferido e volta. Corpo provisório de um inimigo atual |
| 3. Terceiro contrato | Uma dungeon é revelada | A parte mais cara. Primeira versão com as peças dos salões do castelo |
| 4. O guarda da procissão | Os sinos anunciam o Bispo | O guarda já abre a passagem; falta a cena dos sinos |

O acontecimento começa na hora e fica marcado na lista. O jogador segue no ritmo dele.

## 3. Capítulo IV: a jornada da Duelista

1. Depois do Bobo Coroado, o herói encontra uma espada quebrada.
2. Dornak reconhece a arma e conta a origem dela. Premissa: Dornak passa a ser o nome do ferreiro do Sky Lobby, que hoje não tem nome. O Dornak original é da abertura pausada.
3. Uma região nova se abre no mundo aberto.
4. Três discípulos, um estilo cada. Sugestão: um que apara e responde, um rápido que nunca fica parado, um que luta de longe. O duelo do túmulo, nos segredos, serve de base.
5. Vencidos os três, chega o convite.
6. A Duelista luta na arena que já existe.
7. A derrota dela abre uma evolução nova de equipamento. Qual é: a decidir, porque mexe no `balanceamento`.

## 4. O mundo reage

| Reis caídos | Consequência (decidido) | Base que já existe |
|---|---|---|
| 1 | Sky Lobby e mundo aberto | Pronto |
| 2 | Caçada Sombria | Pronta na branch `balanceamento`, fora do `main`. Não refazer |
| 3 | Caçadores enviados pelos Reis | O mesmo sistema do inquisidor |
| 4 | Invasões de territórios | Batalhas e Fortaleza |
| 5 | Eventos sobrenaturais frequentes | Segredos, clima e Fratura da Coroa |
| 6 | O último Rei mobiliza o exército | Batalhas |
| 7 | Desfecho e pós-jogo | Nada |

Cada degrau traz pelo menos um inimigo, golpe ou comportamento novo. Só aumentar vida e dano não conta.

O número de Reis caídos é calculado do save, nunca guardado à parte, como a Fratura já faz.

## 5. Sala dos Sete Tronos

| Situação do Rei | Trono |
|---|---|
| Desconhecido | Coberto por sombras |
| Descoberto | Aparição fantasmagórica |
| Disponível | Iluminado; interagir leva à jornada |
| Derrotado | A coroa dele sobre o assento; interagir abre a revanche |

- **Centro:** a Coroa flutuante se reconstrói. Hoje as sete partes já acendem no centro do Sky Lobby (`crown_parts.gd`).
- **Lugar (sugestão):** sala própria, ligada ao Sky Lobby por uma passagem. O visual do lobby é aprovado e fica como está. Sem colunas nem pilares.
- **Antes de construir:** esboço para o dono aprovar.
- **Reconstruir e derrubar (sugestão):** pela história, é o jogador quem derruba a Coroa. Ela pode ficar inteira no sétimo Rei e cair no capítulo VII.

### Esboço de 02/01/2027 (aprovado pelo dono: "Monta tudo mas não mexe nos reis indefinidos ainda")

Fotos em `docs/estudos/tronos/`: `sala.jpg` (agora e com os sete caídos), `situacoes.jpg` (os quatro estados) e `tronos.jpg` (os sete).

- **Ideia:** a sala é o lado de dentro da Coroa. No Sky Lobby, o herói toca a Coroa do centro e entra nela. O lobby não muda e não precisa de porta nova.
- **Paredes:** sete pedaços da Coroa, um atrás de cada trono. O do Rei vivo fica frio, torto e solto; o do Rei caído volta ao lugar e acende.
- **Chão:** uma rachadura de ouro vai de cada trono ao centro e só corre quando o Rei cai. No alto do centro, a Coroa pequena se junta pedaço por pedaço.
- **Tronos:** I ouro e caveiras; II igreja coberta de cera; III circo; IV leque de espelhos; V raízes e lama; VI espadas e escudos; VII o maior, de frente para quem entra.
- **Limites do esboço:** o VII usa o modelo do I, maior, e precisa de forma própria quando o último Rei for definido; o VI depende do Rei VI.

### A sala no jogo (no `main` desde 02/01)

Jogar: `tools/jogar_tronos.ps1 -Novo`. Fotografar e medir: `tools/small.sh -s res://tools/play.gd -- thrones_look` (com `room`, `king_1`, `king_2` ou `king_3`, só aquela parte). Testes: `tests/test_thrones.gd`.

- **Entrar e sair:** tocar a Coroa do centro do Sky Lobby, de qualquer lado (também com o clique da visão de cima). Para voltar, tocar o centro da sala. O lobby não mudou de visual.
- **Cada trono** lê `Campaign.standing`. Rei aberto: interagir leva à jornada dele. Rei seguinte ao atual: fantasma, com o nome e sem caminho. Sem nome ainda (VI e VII): só sombra, e a regra `Campaign.NAMED` os mantém assim.
- **Pântano (V):** tem nome, mas o corpo do Vharog só existe na branch `vharog`. Até ela entrar, o trono dele fica na sombra (`ThroneRoom.GHOSTS`).
- **Revanche:** Primeiro Rei, Bispo e Bobo (este direto na tenda). A força sobe com o nível do mundo; o Primeiro Rei recebe mais vida e dano que na primeira vez, que é de quem está começando. Paga ouro e XP. Não dá item, presente, parte da Coroa nem missão, e não mexe na campanha (`Main.rematch`, `Arena.pays_items`).
- **Sair da revanche:** pelo portal da luta ou, a qualquer hora, pela pausa. Volta na frente do trono daquele Rei. Quem cai recomeça a luta.
- **Peso:** placa 2,6 ms por quadro, contra 3,1 ms no Sky Lobby, no mesmo PC e tamanho de janela.
- **Falta sentir jogando:** dificuldade e pagamento da revanche.

## 6. Continuidade

| Pedido | Hoje | Falta |
|---|---|---|
| Voltar ao último ponto seguro | Continuar leva sempre ao Sky Lobby depois do primeiro Rei | Guardar a última fogueira e voltar nela |
| Missões em andamento | Contratos do Bispo, quadro e missão dos magos já ficam salvos | Guardar o acontecimento aberto |
| Mudanças do mundo | Fortaleza livre fica salva | Igreja, região, discípulos, invasões |
| Histórico dos Reis | Quem caiu e quais partes acenderam | Tentativas e melhor tempo (sugestão) |
| Revanche | Luta pela memória do Rei, na Sala dos Sete Tronos (seção 5): paga ouro e XP, nunca o prêmio único, nem conta na campanha | Pronto |

Save antigo continua abrindo. Quem já passou de um trecho não é mandado de volta.

## 7. Ordem do trabalho

Cada etapa sai em branch própria, com testes e imagem, e só entra no `main` com o ok do dono.

| # | Etapa | Pronto quando |
|---|---|---|
| 1 | **Base:** capítulos e situação de cada Rei, objetivo atual sempre na tela, fim da espera de 5 minutos, Continuar no último ponto seguro | Fechar em cada trecho e voltar nele; save antigo abre |
| 2 | **Capítulo II:** igreja, inquisidor, dungeon e sinos | Do primeiro contrato ao Bispo sem espera e sem buraco |
| 3 | **Sala dos Sete Tronos e revanche** | Esboço aprovado; os quatro estados vistos; revanche não repete prêmio |
| 4 | **Capítulo IV:** a jornada da Duelista | Da espada quebrada à quarta parte da Coroa |
| 5 | **Reação do mundo:** Caçada Sombria, caçadores e invasões | Cada degrau muda algo que se vê jogando |
| 6 | **Capítulo III:** jornada até o circo. Começou antes da 4 e da 5, por pedido do dono: plano no fim de `docs/REI_DO_CIRCO.md`, branch `circo-jornada` | O circo deixa de surgir só no portal. Quando ele depender da filha, o trono III da Sala dos Sete Tronos tem de seguir a mesma regra: hoje `Main._use_throne` leva direto ao circo |
| 7 | **Capítulos V, VI e VII** | Depois das decisões abaixo |

**Cuidado com outras branches:** `balanceamento` (que sai da `fogueira`) muda `quest_line.gd`, `session.gd`, `main.gd` e `expedition.gd`, os mesmos arquivos da etapa 1, e está bem atrás do `main`. A `online` também mexe em `main.gd`, `session.gd` e `save_store.gd`. A etapa 1 mexe o mínimo neles e deixa o resto em arquivo novo. A Caçada Sombria só entra quando a `balanceamento` for aprovada.

**Créditos:** as etapas 1 e 2 não gastam nada, com corpos provisórios. Gasto só com lista e ok do dono.

## 8. Etapa 1: como ficou (no `main` desde 02/01)

Ver com `tools/small.sh -s res://tools/play.gd -- campaign_look --film` (fotos em `build/captures`). Farm nível a nível: `tests/sim_levels.gd`.

**O mundo sobe com o herói** (`scripts/world_level.gd`)
- Nível do mundo = o maior entre o nível do herói e o piso da história (4, mais 2 por contrato do Bispo). Vai até 30.
- Bandos nascem de 1 abaixo a 1 acima do herói. Quem já estava de pé não muda: logo depois de subir, o herói fica mais forte que eles.
- Contratos, segredos, batalhas, Bispo, Bobo Coroado e baús também seguem esse nível, em força, ouro e XP.
- Ao subir, a tela diz o que o nível deu e o novo nível do mundo.

**O ouro pesa**
- Forja: `60 + 20n + 7n²`, no lugar de 30% a mais por vez, que ficava impossível. Um reforço por nível. Quem pagou o preço antigo recebe a diferença, uma vez.
- Ferreiro traz uma peça antiga ao nível do herói por 40 de ouro por nível (ideia aprovada no plano da `balanceamento`).
- Mercador: Relíquia lacrada, uma arma, amuleto ou peça do nível do herói, sem dizer qual. Preços do mercador crescem com o nível, menos o da câmera.
- Líder de bando solta arma ou amuleto (25%) e peça de armadura (15%), como já aprovado no plano da `balanceamento`.

**Contas, não medidas de jogo:** do nível 4 ao 30, cerca de 14 horas só matando bandos. Quem gasta o ouro sobe uns 30% mais rápido no fim do que quem não gasta.

**Campanha**
- Saiu a espera de 5 minutos entre os contratos.
- `Campaign.standing` diz a situação de cada Rei: desconhecido, conhecido, disponível ou derrotado. O save guarda o nível do herói em cada vitória.
- Capítulo e objetivo ficam na tela, no Sky Lobby e no mundo aberto (`scripts/story_goal.gd`).
- Continuar volta à última fogueira, ou à Fortaleza livre. Quem está no lobby, ou ainda não viu a parte da Coroa acender, volta ao lobby.

**Ao juntar com a `balanceamento`:** as funções `spoil_level`, `revive`, `roll_drops` e `piece_chance` são as mesmas dela. O preço da forja é o daqui. A Caçada Sombria soma ao piso da história em `QuestLine.enemy_level`.

## 9. Etapa 2, capítulo II: como ficou (aprovado pelo dono em 02/01)

Jogar: `tools/jogar_capitulo2.ps1 -Parte igreja` (ou `comeco`, `inquisidor`, `catacumbas`, `sinos`; `-Novo` recomeça a parte). Fotos: `tools/small.sh -s res://tools/play.gd -- chapter_two --film`.

**Ritmo:** contrato cumprido é pago ali mesmo, no vale, e o acontecimento começa na hora. O prêmio do acontecimento sai no quadro do Sky Lobby, junto com o próximo contrato. Save antigo continua no mesmo contrato. Acontecimento não soma nível ao piso da história; só contrato soma.

| Parte | O que acontece | Código |
|---|---|---|
| Igreja invadida | A igreja fica sempre no fundo do vale, a 340 m da entrada, perto da ruína. Três ondas; o fogo come a igreja, e o herói apaga as chamas ficando junto delas. Se queimar, dá para tentar de novo. Salva, ganha fiéis na porta. Quanto mais sobra dela, mais ouro | `quest/church.gd`, `church_site.gd` |
| Inquisidor | Acha o herói em qualquer lugar do vale, três vezes, e foge ferido nas duas primeiras. A vida perdida não volta. 1: com dois ladrões; 2: velas que o curam; 3: mãos de cera. Não aparece a menos de 170 m da entrada (o mapa leva o herói ao vau), nem junto de fogueira, igreja, fortaleza, portal nem no meio de outra luta | `hunter_site.gd` |
| Catacumbas | O chão se abre onde o peregrino estava preso. Três salas (mortos, sino, Guardião), porta que só sobe com a sala vencida, baú raro e volta ao lobby. Quem cai levanta antes da sala que falta | `scenes/areas/catacomb/`, montadas por `tools/build_catacomb.gd` |
| Sinos | Cai o guarda, tocam três sinos, um por vez, e no terceiro a passagem do Bispo se abre | `quest/bells_scene.gd` |

**Distância (pedido do dono, 02/01):** os três sinos ficam a 117, 219 e 294 m da entrada, um mais fundo que o outro; igreja, catacumbas e guarda passam de 290 m.

**Provisório, sem gastar crédito:** o Inquisidor usa o corpo do Capataz e o Guardião usa o do Minotauro, os dois cobertos de cera escorrida. A igreja é a catedral de cera do cenário do Bispo.

## 10. A decidir

1. **Senhor do Pântano:** decidido em 02/01: o Vharog é Rei, o do capítulo V.
2. **Escolhas do capítulo VII:** para haver consequência no fim, as escolhas têm de ser plantadas antes. Sugestão: uma por capítulo, a partir do II, salva desde já.
3. Quem é o Rei do capítulo VI e quem é o Rei final.
4. Qual evolução de equipamento a Duelista libera.
