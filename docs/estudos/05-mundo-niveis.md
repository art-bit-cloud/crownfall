# 05. Mundo e níveis

**Recomendação:** uma área fixa em anel. O acampamento fica no centro da rota: o jogador limpa três clareiras, volta ao ponto de partida e entra na arena do chefe ao lado. Depois do chefe, um botão começa outra rodada, com todos os inimigos e baús de volta.

Convenções: **[F]** é fato com fonte; o resto é opinião de design. Toda medida, tempo e quantidade do nosso jogo é **ponto de partida para teste**. O tema (floresta com ruínas) é provisório.

## 1. O que as referências mostram

- **[F]** Em 2016, a equipe de Diablo III descreveu fendas maiores planejadas a partir da densidade: mede-se o espaço jogável e ele é preenchido de acordo, para acabar com grandes trechos sem monstros [1].
- **[F]** Torchlight II monta áreas com blocos, mantém marcos sempre presentes, põe recompensa no fim das masmorras e oferece um portal opcional para evitar a volta a pé [2].
- **[F]** Minecraft Dungeons mistura salas sorteadas com salas fixas que servem de marco [3].
- **[F]** Um artigo sobre circuitos defende que voltar por um laço parece progresso, enquanto o beco sem saída diz "pare" [4].
- **[F]** Espaços de luta corpo a corpo costumam ser abertos, planos e com poucos obstáculos; é comum bloquear a saída até a luta acabar [5].
- **[F]** Marcos visíveis desde o início ajudam a ordenar o caminho; desvios guardam prêmios menores [6].

## 2. Abordagens comparadas

| Abordagem | A favor | Contra |
|---|---|---|
| A. Blocos sorteados a cada partida | Mais variedade | Encaixe, navegação e testes caros para duas pessoas |
| **B. Mapa fixo em anel, encontros variados** | Barato, sem tela de carga, ninguém se perde | O cenário fica familiar |
| C. Mapa aberto com inimigos que voltam por tempo | Farm contínuo | Sem começo e fim; premia ficar parado esperando |

**Escolha: B.** A variedade vem do loot e da composição dos grupos, não do mapa.

## 3. Mapa em blocos

1 unidade = 1 m. X cresce para leste; norte é -Z. "Centro" é (X, Z); tamanho é X × Z. Y é a altura do piso.

```
                     NORTE (-Z)
                                         [S2]
  [TORRE]      [L3 SANTUÁRIO]==[C3]==[L2 RUÍNAS]
                     |                   |
                   [C4]                 [C2]
                 portão P                |
 [K ARENA]=[J]=[A ACAMPAMENTO]==[C1]==[L1 BOSQUE][S1]
        portão B       |
                  [T TRILHA] início
```

| Bloco | Centro | Tamanho | Y | Conteúdo |
|---|---|---|---|---|
| T Trilha | (0, 27) | 12×30 | 0 | Início em (0, 38); só na primeira rodada |
| A Acampamento | (0, 0) | 24×24 | 0 | Área segura, fogueira em (0, 0) |
| C1 | (18, 0) | 12×8 | 0 | Sem inimigos |
| L1 Bosque | (38, 0) | 28×28 | 0 | 2 grupos de 4 |
| C2 | (38, -22) | 8×16 | 0→3 | Rampa de 11°; grupo de 3 |
| L2 Ruínas | (38, -44) | 32×28 | 3 | 2 grupos de 5 |
| C3 Ponte | (15, -44) | 14×8 | 3 | Grupo de 3; vista da torre |
| L3 Santuário | (-6, -44) | 28×28 | 3 | 2 ondas de 6 |
| C4 | (0, -21) | 8×18 | 3→0 | Rampa de 9°; portão P em (0, -13) |
| J Entrada | (-17, 0) | 10×8 | 0 | Portão B em (-13, 0) |
| K Arena | (-40, 0) | 36×36 | 0 | Chefe; sem obstáculos no centro |
| Torre (marco) | (-50, -26) | 10×10 | topo em 35 | Não acessível |
| S1 Gruta | (55, 8) | 6×6 | 0 | Baú atrás de barricada quebrável |
| S2 Capela | (38, -61) | 8×6 | 3 | Baú atrás de cortina de plantas |

**Contagem:** 36 inimigos por rodada, mais 3 na trilha e o chefe. No máximo **8 ativos em combate**; o resto fica parado até o jogador chegar.

**Percurso:** o anel tem cerca de 170 m, uns 30 s a 6 m/s. Do acampamento ao centro da arena são 40 m, uns 7 s. O tempo da rodada vem das lutas. Se ficar curto, mexa nos grupos antes de aumentar o mapa.

### Métricas de construção

- Personagem de referência: cápsula de 1,8 m de altura e 0,4 m de raio.
- Corredor com luta: 8 m de largura. Passagem mínima: 4 m. Clareira: 20×20 m livres no centro.
- Área a céu aberto, sem teto, para não apertar a câmera.
- Rampas de até 15°. Nada entre 0,3 e 1,5 m de altura no espaço de luta.
- Bordas com rocha ou árvores densas e colisão simples. Sem queda, sem pulo.

## 4. Regra da rodada

1. Cada clareira tem uma barreira na saída. Ela abre quando o último inimigo cai, com som e luz, e **um selo acende no portão B**. O mesmo momento libera um baú pequeno.
2. Limpar L3 completa os três selos: abre P e B juntos. O jogador desce direto ao acampamento e vê o portão do chefe aberto.
3. O chefe solta o baú grande. Ao lado surge um totem: **"Nova rodada"**, um botão. A tela escurece por cerca de 1 s e o jogador volta ao acampamento.
4. Tudo volta: inimigos, baús, barreiras, portões e chefe. Itens, nível e dinheiro ficam. A fogueira também inicia nova rodada, segurando o botão, sem limite nem espera.

**Reaparecimento:** só na nova rodada, nunca por tempo ou nas costas do jogador. Em L1 e L2, o segundo grupo entra quando restam 2 inimigos do primeiro. Em L3, a segunda onda segue a mesma regra. Após 6 s sem dano com até 2 vivos, uma seta aponta para eles.

**Variedade barata:** cada clareira sorteia 1 de 3 composições prontas, sem repetir a anterior. A cada rodada, uma clareira sorteada recebe um **inimigo dourado**: um tipo comum com cor e brilho próprios e item bom garantido.

**Baús por rodada:** 3 de clareira, 2 de segredo e 1 do chefe. S1 e S2 dão um item bom garantido na primeira abertura e loot comum nas seguintes.

**Checkpoint e morte:** o jogo registra o ponto ao limpar uma clareira e ao cruzar B. Morrer devolve o jogador ao último ponto, com vida e cura cheias, em até 3 s. Inimigos mortos continuam mortos; os vivos e o chefe recuperam a vida. Nada é perdido.

## 5. Ritmo da primeira partida

| Minuto | Trecho | Recompensa |
|---|---|---|
| 0 a 1 | T: controles e 3 inimigos | Primeira arma melhor |
| 1 a 1,5 | A: vê portão B, selos e torre | Cura |
| 1,5 a 3 | L1, S1 opcional | Baú, selo 1 |
| 3 a 5,5 | C2 e L2, S2 opcional | Baú, selo 2 |
| 5,5 a 8 | C3 e L3 | Baú, selo 3, portões abrem |
| 8 a 9 | A: equipar | Pausa |
| 9 a 11,5 | Chefe | Baú grande |
| 11,5 em diante | Segunda rodada | Sentir a força nova |

**Meta das rodadas seguintes:** 4 a 6 minutos. Nenhum trecho deve passar de 10 s sem inimigo, baú ou marco.

## 6. Marcos, segredos e tutorial

- **Torre com luz no topo:** aponta para o chefe. Do início fica cerca de 38° à esquerda; confirme na câmera real.
- **Uma silhueta por clareira:** árvore gigante em L1, arcos quebrados em L2, estátua em L3. Tochas marcam a rota e luz azul marca segredo.
- Sem minimapa. Como só há uma saída aberta por vez, a barreira que se abre já indica o caminho.

| Lição | Como o nível ensina | Aviso, se travar |
|---|---|---|
| Mover | Trilha com saída iluminada | Ícone após 4 s parado |
| Atacar | Barricada em (0, 30) | Ícone a 2 m |
| Lutar com grupo | 1 inimigo, depois 2 juntos | Nenhum |
| Esquivar | O segundo inimigo tem golpe lento | Ícone após 2 golpes recebidos |
| Equipar | O terceiro inimigo solta arma melhor | "Melhor! Equipar" com o botão |
| Curar | Cura entregue no acampamento | Ícone abaixo de 40% de vida |

Avisos têm até 4 palavras, somem com a ação e não pausam o jogo.

## 7. Implementação no Godot

```
AreaBosque (Node3D)
├─ Blockout / Arte / Marcos
├─ Navegacao (NavigationRegion3D)
├─ Clareiras (L1, L2, L3: Clareira.gd)
│   ├─ Gatilho (Area3D)  ├─ Pontos (Marker3D)
│   ├─ Barreira          └─ Bau
├─ Grupos de corredor (C2, C3)
├─ Portoes (P, B)  ├─ Chefe  └─ Totem
└─ ControleRodada.gd
```

- **`Clareira`:** estados `ESPERA → LUTA → LIMPA`; sinal `limpa(id)`. Recebe um `Resource` com as ondas: tipo, quantidade e pontos.
- **`ControleRodada`:** guarda `rodada`, `selos`, `composicoes`, `clareira_dourada`, `baus_abertos` e `ponto_retorno`. `nova_rodada()` chama `reiniciar()` em cada nó, sem recarregar a cena.
- **Save:** ao limpar clareira, abrir baú, vencer o chefe e iniciar rodada. Reabrir o jogo volta ao acampamento com selos mantidos; clareira incompleta recomeça. Baús saqueados continuam vazios na mesma rodada.
- **Se o jogador recuar:** inimigos param na borda da clareira e voltam ao lugar.
- **Loot:** todo item cai em ponto alcançável, dentro da clareira. O que ficar no chão vai ao inventário ou vira dinheiro na nova rodada.
- **Navegação:** **[F]** padrões de raio 0,5, altura 1,5 e subida 0,25 [7]. Use altura 2,0; o chefe precisa de malha própria se for mais largo.
- **Vegetação:** **[F]** `MultiMeshInstance3D` serve para desenhar muitas cópias da mesma malha [8]. Use em árvores e grama.
- **Blockout:** **[F]** CSG é indicado para protótipo e pode ser convertido em malha [9]. Converta antes da arte.

**Ordem de trabalho:** blocos sem arte; percurso com cápsula; uma clareira completa (L1); rodada e save; L2, L3 e chefe; arte por último.

**Aceite:** 10 rodadas seguidas sem inimigo preso, portão travado ou baú duplicado; primeira partida com mediana de 10 a 15 min; 4 de 5 testadores chegam ao chefe sem ajuda e começam a segunda rodada por vontade própria; 60 FPS em 1080p em L3 com 8 inimigos.

## 8. Escopo

- **Entra:** todos os blocos, três clareiras, rodada, composições prontas, inimigo dourado, S1, S2 e avisos.
- **Fica para depois:** nível de perigo escolhido na fogueira (inimigo mais forte, loot melhor), segunda área, eventos de clareira, viagem rápida.
- **Cortar:** mapa sorteado, minimapa, quebra-cabeças, chaves, plataforma, armadilhas, missão diária e reaparecimento por relógio.
- **Se faltar tempo:** corte S2, depois os grupos de C2 e C3. Não corte o anel nem a nova rodada.

## 9. Incertezas

- Velocidade de 6 m/s, vida dos inimigos e alcance do chefe dependem dos outros estudos. Se mudarem, o tempo e a arena mudam.
- Os tempos são estimativa sem teste, assim como o limite de 8 inimigos ativos.
- Não se sabe quantas rodadas o mesmo mapa aguenta antes de cansar. Meça isso antes de fazer a segunda área.

## Fontes

1. Blizzplanet, transcrição do painel de Diablo III na BlizzCon 2016: https://diablo.blizzplanet.com/blog/comments/blizzcon-2016-diablo-iii-dev-talk-panel-transcript/5
2. Runic Games, o mundo de Torchlight II: https://www.runicgames.com/blog/2011/05/20/making-the-world-of-torchlight-ii/
3. Minecraft.net, The Road to Dungeons (a página não abriu; lido só no resumo da busca): https://www.minecraft.net/en-us/article/the-road-dungeons
4. Game Developer, design em circuito: https://gamedeveloper.com/design/loopy-design-encourages-longer-play-sessions
5. Game Developer, níveis para combate corpo a corpo: https://www.gamedeveloper.com/design/level-design-for-melee-combat-systems
6. Game Developer, marcos em Mario Odyssey (aproveitado da versão anterior deste estudo): https://gamedeveloper.com/design/what-mario-learned-from-mickey-mouse---part-3-decision-making-and-weenies
7. Godot, NavigationMesh: https://docs.godotengine.org/en/stable/classes/class_navigationmesh.html
8. Godot, MultiMeshInstance3D: https://docs.godotengine.org/en/stable/classes/class_multimeshinstance3d.html
9. Godot, CSG (aproveitado da versão anterior): https://docs.godotengine.org/en/stable/tutorials/3d/csg_tools.html

As páginas foram lidas por extração resumida, não na íntegra. A documentação do Godot é a versão "stable"; confira os padrões no editor 4.8.
