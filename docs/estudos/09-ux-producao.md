# 09. Interface, acessibilidade, balanceamento e produção

**Recomendação:** um único número por item ("Poder"), seta de melhor ou pior e troca com um botão, sem abrir menu. Produção em marcos com .exe jogável. O primeiro teste decisivo é o ciclo matar, coletar, equipar e sentir a diferença, ainda em sala cinza.

Legenda: **[F]** fato com fonte. **[O]** opinião nossa. **[PT]** ponto de partida para teste. Nomes são provisórios.

## 1. O que as referências mostram

- **[F]** Diablo 4 reduziu os atributos por item (3 nos lendários, 2 nos raros) e descreveu os itens caídos como mais simples de avaliar [1].
- **[F]** Diablo 3 resumiu a comparação em três valores: vida, dano e proteção [2].
- **[F]** Em Minecraft Dungeons, o nível de ameaça sobe a dificuldade e o poder do que cai. O jogo já sugere um nível conforme o poder do herói [3].
- **[F]** Em Diablo 3, inimigos soltam esferas de vida de efeito imediato, para reduzir pausas [4].

**[O]** O padrão útil é tirar conta da cabeça do jogador e deixar a recompensa no ritmo da luta.

## 2. Comparação e troca de item

| Abordagem | A favor | Contra |
|---|---|---|
| A. Lista de atributos com ganhos e perdas | Precisa | Exige ler e pensar |
| **B. Poder único + seta + troca rápida (escolhida)** | Decisão num relance | Esconde detalhes |
| C. Equipar o melhor sozinho | Zero esforço | Tira o prazer de equipar |

**Regras de B [O]:**

- Itens e ouro são coletados ao passar perto.
- Item melhor abre um cartão lateral por 5 s **[PT]**: ícone, nome, "▲ +12 Poder" e o botão de equipar. Um toque troca, com som, brilho e o número de Poder subindo.
- Vários itens melhores juntos: mostrar só o maior por espaço. Item pior ou igual: linha discreta, sem cartão.
- ▲ verde, ▼ vermelho, = cinza. Forma e sinal sempre acompanham a cor.
- Poder resume só atributos. Efeito especial aparece à parte, em uma frase ("Golpes soltam faíscas"), e não entra na seta.
- Raridade tem cor, formato de moldura, altura do feixe e som próprios.

**Implementação:** `ItemInstance.poder()` é a única fonte. O loot emite `item_coletado(item, diferenca)`; a interface escuta e só pede `Equipamento.equipar(item)`. Se um item de Poder maior deixar o jogador mais fraco, é bug na fórmula: criar teste automático.

## 3. HUD

Fixo e pequeno. O contextual, que some fora da luta, foi descartado: em combate constante, piscaria o tempo todo.

- **Inferior esquerdo:** vida, cura e habilidades com recarga.
- **Inferior central:** barra de experiência fina.
- **Superior direito:** ouro e objetivo em uma linha.
- **Lateral direita:** cartão de item e até 4 linhas de coleta **[PT]**.
- **Topo central:** nome e vida do chefe, só na luta.
- **No mundo:** vida sobre inimigo ferido, números de dano, feixe no loot.
- **Subiu de nível:** faixa de 1,5 s **[PT]**, sem pausar.

Números de dano usam um conjunto reaproveitado de 40 `Label3D` **[PT]**; no limite, o mais antigo é reciclado. Opção para desligar. `ui/hud.tscn` fica em `CanvasLayer`, só escuta sinais e nunca altera o jogo.

## 4. Menus

Título (Continuar, Novo jogo, Opções, Sair), pausa, inventário, opções e resumo da área. Ao morrer, só uma transição curta para o último ponto de retorno, **mantendo itens, ouro e experiência**.

**Inventário:** uma tela, que pausa o jogo. À esquerda, personagem, Poder, Vida e Ataque; à direita, grade de 30 espaços **[PT]**, com seta em cada ícone.

- **Equipar melhores:** maior Poder em cada espaço. Não substitui sozinho um item com efeito especial.
- **Reciclar fracos:** vira ouro, após mostrar quantidade e valor. Ignora equipados e itens com efeito especial.
- **Mochila cheia:** o comum mais fraco vira ouro, com aviso. Se não houver comum, o item fica no chão.

**Resumo da área:** inimigos, ouro, melhor item, Poder antes e depois. Botões: "Jogar de novo" (foco inicial) e "Sair".

**[F]** Navegação por controle exige `grab_focus()` inicial, e nó oculto perde o foco [5]. **Regra:** toda tela tem `abrir()`, que foca o primeiro item, e `fechar()`, que devolve o foco.

## 5. Teclado e controle

| Ação | Teclado e mouse | Controle (padrão Xbox) |
|---|---|---|
| `mover_*` / `camera_*` | WASD / mouse | Analógicos |
| `atacar` (segurar repete) | Botão esquerdo | X |
| `habilidade_1` | Botão direito | RT |
| `habilidade_2` (depois) | Q | RB |
| `esquivar` | Espaço | B |
| `curar` | R | LB |
| `interagir` | E | A |
| `equipar_rapido` | F | Direcional para cima |
| `inventario` / `pausar` | Tab / Esc | View / Menu |

- Sem trava de alvo: o golpe se ajusta ao inimigo mais próximo na direção apontada. **[F]** Assistência de mira e alternativas a segurar botão são recomendações conhecidas [6].
- Remapear com `InputMap`; gravar por dispositivo em `user://opcoes.cfg`, separado do save. Avisar conflito e oferecer "Restaurar padrão".
- Um autoload `Dispositivo` detecta o último aparelho usado e troca os ícones. **[F]** `Input.get_vector()` aplica zona morta circular [7].

## 6. Acessibilidade

**Primeira entrega:**

- Remapear tudo, inverter eixos, sensibilidade; ataque por segurar ou alternar.
- **[F]** Mínimo de 18 px no PC em 1080p [8]. **[O]** Padrão de 28 px, com escalas de 100, 125 e 150%.
- **[F]** Contraste mínimo de 4,5:1 em texto comum [9]. Nada depende só de cor [6].
- **[F]** Nada pisca mais de 3 vezes por segundo [10]. Vale para brilho de loot e acertos em grupo.
- Tremor, vibração e intensidade de efeitos de 0 a 100%; volumes de música, efeitos e interface.

**Depois:** alto contraste, legendas de som, leitor de tela.

## 7. Dificuldade

| Abordagem | A favor | Contra |
|---|---|---|
| A. Fácil/Normal/Difícil no início | Conhecida | Escolha às cegas |
| B. Perigo por partida, com loot melhor | Dá motivo para repetir | Sozinha, não ajuda quem trava |
| **C. B + modo Tranquilo (escolhida)** | Cobre os dois casos | Mais combinações para testar |

- Começa em Perigo 1, sem perguntar. Vencer o chefe libera o Perigo 2, escolhido na entrada, com sugestão automática pelo Poder.
- **Tranquilo**, nas opções, muda a qualquer momento e **não reduz o loot**.

| Multiplicador [PT] | Perigo 1 | Perigo 2 |
|---|---|---|
| Vida do inimigo | 1,0 | 1,5 |
| Dano do inimigo | 1,0 | 1,25 |
| Poder dos itens | 1,0 | 1,3 |

Tranquilo multiplica o dano recebido por 0,6 **[PT]**. Tudo em um `Resource` `PerfilDificuldade`, lido em um só ponto do cálculo.

## 8. Balanceamento

Balancear por tempo e golpes. Alvos com Poder adequado, em Perigo 1 **[PT]**:

| Situação | Alvo |
|---|---|
| Inimigo comum | 2 a 3 golpes |
| Inimigo resistente | 5 a 7 golpes |
| Grupo de 4 a 6 | 8 a 15 s |
| Chefe | 60 a 120 s |
| Golpes comuns que o jogador aguenta | 8 a 10 |
| Primeiro item melhor | Até 60 s de jogo |
| Item melhor depois disso | A cada 1 a 2 min |
| Repetição da área | 5 a 8 min |

- Se o jogador evolui e continua precisando do mesmo número de golpes, a melhora não é sentida. Um item bom deve, às vezes, eliminar um golpe.
- Valores em `.tres`; mudar uma variável por rodada.
- Script de simulação: 1.000 partidas de loot, registrando o maior intervalo sem melhora. Se passar de 4 min **[PT]**, garantir um item melhor.
- `user://playtest.csv` local: tempo, item, diferença de Poder, troca, morte, repetição. Nada vai para a internet.

## 9. Ensino

Ensinar jogando, com avisos de até 6 palavras que somem quando a ação é feita:

1. Andar até um baú: primeira arma, já com o cartão de equipar.
2. Atacar 2 inimigos fracos.
3. Enfrentar um grupo, que solta um item melhor garantido.
4. Esquivar de um golpe lento e marcado no chão.
5. Curar, só quando a vida baixar.

Sem tela de texto nem tutorial de inventário obrigatório.

## 10. Playtest

- **[F]** Nielsen defende rodadas pequenas, com cerca de 5 pessoas, e correções entre elas [11]. Isso acha confusão; não prova equilíbrio.
- **[F]** A Valve valoriza o que a pessoa faz acima do que diz [12].
- **Roteiro [O]:** 5 pessoas novas, 2 pouco habituadas a jogos de ação. Entregar o .exe, ficar em silêncio e intervir só após 2 min de bloqueio.
- **Teste do relance:** mostrar 6 cartões de item por 2 s cada e perguntar "melhor ou pior?".

**Metas [PT]:** 4 de 5 acertam todos os cartões; 4 de 5 equipam o primeiro item sem ajuda; 3 de 5 repetem a área por vontade própria; ninguém fica mais de 20 s seguidos no inventário na primeira partida.

## 11. Marcos

Sem datas até medir o ritmo da dupla em M0 e M1.

| Marco | Entrega | Pronto quando |
|---|---|---|
| **M0 Base** | Cena, entradas, exportação | .exe abre em PC sem Godot; anda com teclado e controle |
| **M1 Luta cinza** | Jogador, 1 inimigo, grupos, números de dano | 6 inimigos na tela a 60 FPS; 3 de 5 querem continuar |
| **M2 Ciclo cinza** | Loot, Poder, cartão, troca rápida, nível, inventário, save | Metas de cartão e de repetição atingidas; reabrir preserva tudo |
| **M3 Área cinza** | Percurso, segundo inimigo, chefe, resumo, Perigo 2 | Primeira partida em 10 a 15 min; repetição funciona |
| **M4 Arte e som** | Modelos, animações, luz, áudio | 60 FPS em 1080p no PC de referência; licenças registradas |
| **M5 Entrega** | Opções, remapeamento, Tranquilo, correções | Metas do playtest; zero travamento em 5 partidas completas |

**Portão principal: M2.** Se repetir a sala cinza por loot não tiver graça, ajustar ritmo e retorno visual antes de fazer área ou arte.

**[F]** `export_presets.cfg` pode ser versionado; o arquivo de credenciais, não [13].

## 12. Riscos para duas pessoas

| Risco | Sinal | Resposta |
|---|---|---|
| Sistema de itens cresce | Item precisa de mais de uma frase | Poder + no máximo 1 efeito |
| Muitos efeitos derrubam FPS ou leitura | Não se vê o ataque inimigo | Limite de efeitos; aviso inimigo sempre por cima |
| IA gera código que ninguém entende | Ninguém explica o sistema | Uma tarefa por vez; o outro joga e revisa |
| "Só mais um sistema" | Item fora do estudo | Entra um, sai outro de custo igual |

**Ordem de corte:** (1) Perigo 2; (2) efeitos especiais; (3) variações de cenário. **Nunca cortar:** cartão de item, save, remapeamento, playtest.

## 13. Escopo

- **Primeira entrega:** seções 2 a 11, com um inventário e dois níveis de Perigo.
- **Depois:** mais níveis de Perigo, segunda habilidade, filtro de loot.
- **Cortar:** pontos de atributo, árvore de talentos, minimapa, diário de missões, loja com dinheiro real, energia, recompensa diária, telemetria pela internet.

## 14. Incertezas

- O Poder pode esconder o valor de um efeito especial; medir quantos testadores recusam um item ▲ por isso.
- "PC mediano" precisa virar uma máquina concreta antes de M4.
- O custo de 40 `Label3D` com grupos precisa ser medido em M1.

## Fontes

Abertas nesta revisão: [1], [3], [6] e [10]. Só pelo resumo da busca: [2] e [4] nesta revisão, [9] e [11] na versão anterior. As demais foram abertas na versão anterior e não foram reabertas.

1. https://news.blizzard.com/en-us/article/24077223
2. https://us.diablo3.com/blog/20120910 (o endereço hoje redireciona para a página inicial)
3. https://minecraft.wiki/w/Dungeons:Difficulty (wiki de fãs)
4. https://www.engadget.com/2008/06/30/wwi08-diablo-3-design-fundamentals/ (prévia de 2008)
5. https://docs.godotengine.org/en/stable/tutorials/ui/gui_navigation.html
6. https://gameaccessibilityguidelines.com/full-list/
7. https://docs.godotengine.org/en/stable/tutorials/inputs/controllers_gamepads_joysticks.html
8. https://docs.xbox.com/build/game-principles/accessibility/xag-deep-dives/xag-101-text-display
9. https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/102
10. https://www.w3.org/WAI/WCAG22/Understanding/three-flashes-or-below-threshold.html (norma para web, usada como referência)
11. https://www.nngroup.com/articles/why-you-only-need-to-test-with-5-users/
12. https://cdn.fastly.steamstatic.com/apps/valve/2009/GDC2009_ValvesApproachToPlaytesting.pdf
13. https://docs.godotengine.org/en/4.8/tutorials/export/exporting_projects.html
