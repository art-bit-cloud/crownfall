# Reforma visual do mundo aberto: diagnóstico e plano

Branch `feature/world-visual-overhaul`. Pedido do dono em 31/12/2026: fantasia medieval sombria e realista, com a direção de arte de Elden Ring, Dark Souls e The Witcher 3 como inspiração, sem perder a identidade do Crownfall. Por etapas, uma aprovada antes da outra.

**Situação em 31/12: relevo e vegetação feitos na branch, à espera do ok do dono.** Ele mudou a ordem do plano: primeiro o relevo, depois a vegetação. De luz, só o encontro do sol com a montanha foi mexido. O que foi feito está na seção 9; as seções 1 a 4 descrevem o mundo de antes. Fotos do "antes" em `docs/visual_mundo/antes/`.

## 1. Resumo para decidir

O relevo, os caminhos e o sistema do mundo são bons. O que derruba a imagem são cinco coisas:

1. **Pinheiros pretos.** A cor das agulhas é mais escura que carvão, então nenhuma luz as salva. O modelo tem poucas pranchas largas, e o tronco aparece aos pedaços.
2. **Névoa marrom chapada.** Ela pinta tudo de uma cor só, apaga a distância e briga com o céu azul.
3. **Tudo amarelo.** De 72% a 93% de cada foto na altura do herói é amarelo ou marrom. Nada se destaca, nem o herói nem o caminho.
4. **Plantas e riacho com cara de desenho.** Samambaias lisas e verde vivo, leito que parece calçamento, espuma em manchas brancas.
5. **Mata vazia de história.** Faltam árvore morta, toco, tronco caído, raiz e pedra grande.

Com névoa, chuva ou tempestade, o mundo já chega bem mais perto da referência do que com tempo limpo. A Etapa 1 parte daí.

Desempenho: sobra folga na RTX 5070 (114 a 138 quadros por segundo nos seis lugares de jogo, nível Alto, 1080p). Em placa mais fraca, a folga é pequena. **O capim sozinho gasta de 62% a 76% do tempo da placa**; é dele que sai o orçamento para o resto.

## 2. Arquitetura atual

### Terreno
- `scenes/areas/world/world.gd` (`OpenWorld`, que estende `field.gd`). Faixa de 512 x 512 m ao sul do campo da abertura, em 16 pedaços de 128 m (`assets/map/world/piece_x_z.scn`). Entram a 150 m e saem a 215 m, carregados em segundo plano e montados aos poucos (8 partes ou 1,5 ms por quadro).
- Longe: `far.scn` sempre presente, com relevo de 8 m, morros e pinheiros em imagem.
- Gerado por `tools/build_world.gd` (estende `build_field.gd`), com semente fixa 41: ruído em camadas, degraus de rocha, erosão com 52 mil gotas e riacho. Relevo de −2,9 a 40,9 m, malha de 2 m.
- Mapas de dados: `height.res` (altura), `mask.res` (chão gasto, beira da estrada, altura do capim, flores), `life.res` (úmido, sob árvores, cascalho).

### Vegetação
- **Capim:** cinco tipos em volta da câmera, até 190 m, criados ao abrir (`KINDS` em `field.gd`). Sem sombra. O nível de gráfico corta a quantidade (35%, 60%, 90%, 100%).
- **Árvores:** 2.730, de só 3 modelos (1.220 a 1.772 triângulos), feitos por `art/map/nature.py`. Viram imagem a 105 m, de uma vez, sem transição.
- **Plantas baixas:** 7.017, de 4 modelos. **Pedras:** 224, com um material só.

### Shaders e materiais
- Em `scenes/areas/shaders/`: `field.gdshaderinc` (cores do capim, vento, sombra de nuvem), `field_grass`, `field_leaf` (pinheiro e samambaia), `field_thing` (pedra e casca), `field_castle` (ruína e forte), `field_mist`, `field_sky`, `world_ground` (5 texturas mais rocha), `world_far_tree`, `world_water`, `world_rain`, `world_splash`, `world_bolt`.
- **São compartilhados com o campo da tela inicial e do tutorial** (materiais em `assets/map/field/*.tres`). Mudar direto muda os dois lugares.

### WorldEnvironment e iluminação
- `assets/map/field/field_air.tres`: céu em imagem, ambiente 0,85, tonemap Filmic com exposição 1,05, SSAO, brilho, névoa por distância e altura, névoa volumétrica até 90 m, saturação 1,1.
- Um sol: energia 3,7, cor quente, sombra até 170 m em 4 faixas.
- `_breathe()` em `world.gd` troca aos poucos o ar do campo pelo da mata (z de 545 a 690) e depois chama o clima.
- Não há hora do dia, luz rebatida, reflexo na água, sondas, decalques nem névoa localizada. `project.godot` não tem seção de renderização: tudo no padrão.

### Clima
- Já está no `main` (bf3f24cb), então a branch nasceu com ele. `scenes/areas/world/weather.gd`: limpo, névoa, chuva e tempestade, com passagem de 28 s, chão que molha em 22 s e seca em 70 s, chuva em volta da câmera, respingos, raio e trovão. Fala com os shaders pelos valores globais `field_cover`, `field_wind` e `field_wet`.
- **Não reagem à chuva:** água do riacho, ruína, forte e pinheiros de longe.

### Otimizações que já existem
- Pedaços por distância, preparo das imagens atrás da cortina (`rehearsal.gd`), capim só perto da câmera e com menos peças de longe, quantidade por nível, instâncias em grupo, versões de longe da ruína e do forte, sombra e antisserrilhado por nível.

### Assets
- **Já no projeto e sem uso no mundo aberto:** árvore morta (4 formas), 2 troncos caídos, 2 tocos, 2 paredões de rocha, um penhasco, pedras com musgo (9), mais samambaias, arbustos e galhos, lápides, estátua gótica, colosso partido, ponte, cerca, muro e entulho. Texturas de casca, madeira e pedra.
- **Grátis e livres para vender (Poly Haven, CC0), nada baixado:** abeto e pinheiro de verdade, raízes, musgo, urtiga, pedras grandes, encosta, chão de mata, seixos de rio e rocha com musgo. Os abetos têm milhões de triângulos: servem de base para fotografar galhos no Blender, não para usar direto.

### Limitações técnicas
- Malha do relevo de 2 m e uma textura de rocha: a encosta fica lisa. Refinar mexeria em colisão e navegação. A saída é pôr paredões de rocha por cima.
- As trocas por distância não têm transição, e por isso "pulam".
- Ruína (10 mil triângulos) e muros do forte (100 mil) não têm versões intermediárias; os morros (128 mil) são sempre desenhados.
- `field.tscn` guarda 573 peças de capim escondidas, sobra da gravação da cena. Não são desenhadas, mas ocupam lugar ao abrir. Limpar é seguro, com teste.
- Uma faixa branca aparece no horizonte, vinda das folhas de `field_mist`, que ignoram a névoa.
- O orçamento antigo do GDD (500 mil triângulos, 1.000 desenhos) já não vale: hoje são de 4 a 5,5 milhões, e o PC de referência nunca foi definido (seção 17, item 5).

## 3. Desempenho de hoje

RTX 5070, 1920x1080, nível Alto, sem inimigos, rodando no projeto (não no `.exe`), base be6e8e83. A tabela, as fotos dos lugares e a memória são dessa base; as outras medidas e as fotos do clima são da anterior (45a9d857), e a repetição da tabela deu diferença de até 3%. Repetir com `tools/world_baseline.sh <nome> <modo>`.

| Lugar | Placa (ms) | Triângulos (milhões) | Desenhos |
|---|---|---|---|
| Entrada do vale | 8,55 | 5,30 | 386 |
| Estrada na mata | 7,84 | 5,27 | 441 |
| Fogueira | 7,52 | 5,04 | 473 |
| Vau do riacho | 7,15 | 4,84 | 432 |
| Mata fechada | 8,56 | 5,53 | 442 |
| Casa da Vigília | 8,09 | 4,94 | 396 |
| Leito do riacho | 6,39 | 4,02 | 398 |
| Encosta | 6,64 | 4,57 | 369 |
| Vale visto de cima | 2,31 | 0,96 | 218 |
| Horizonte | 4,34 | 3,17 | 663 |


Processador, na parte de desenho: 0,4 a 1,0 ms. Quem limita é a placa.

**Por nível** (entrada, vau, mata, em ms): Baixo 3,0 / 3,1 / 3,6. Médio 6,1 / 5,7 / 6,6. Alto 8,4 / 7,2 / 8,7. Ultra 13,8 / 11,4 / 13,7.

**Por clima:** os quatro custam o mesmo, com menos de 6% de diferença entre eles em cada lugar.

**Andando 45 s pela estrada:** meio 7,8 ms; 99% dos quadros até 11,9 ms; pior 16,2 ms. Nenhuma travada na entrada dos pedaços.

**O que pesa** (entrada / mata, em ms):

| Parte | Entrada | Mata |
|---|---|---|
| Capim | 6,45 | 5,27 |
| Sombra do sol | 1,56 | 2,23 |
| Antisserrilhado 4x | 0,74 | 1,42 |
| Sombra de contato (SSAO) | 0,94 | 0,76 |
| Chão | 1,31 | 0,71 |
| Pinheiros | 0,31 | 0,83 |
| Brilho | 0,35 | 0,13 |
| Névoa volumétrica | 0,31 | 0,23 |
| Névoa | 0,24 | 0,12 |

As partes se sobrepõem, então a soma passa do total. Preço de ligar o que hoje está desligado: luz rebatida de perto (SSIL) 0,03 / 0,20; reflexo de tela (SSR) 0,18 / 0,38; luz rebatida do cenário (SDFGI) 0,64 / 0,89.

**Memória da placa: 3,7 GB, com 3,4 GB só de texturas.** Quase tudo é inimigo, chefe e objeto: 422 arquivos de textura de modelos, objetos e efeitos estão sem compressão de placa de vídeo (`compress/mode=0`), e 2,6 GB do que está na memória são deles. Causa provável: o projeto sempre é importado sem abrir o editor, que é quem faz essa troca sozinho. O vale inteiro usa perto de 250 MB, e o céu, sem compressão, é 75 MB disso. Comprimir deve levar o total de 3,7 para perto de 1,6 GB (estimativa pelo tamanho dos formatos). Mexe nos personagens, então fica fora desta reforma, como trabalho à parte.

**Estimativa, não medida:** uma RTX 3060 é perto de 2 vezes mais lenta. No Alto, ela já fica perto do limite dos 60 quadros por segundo hoje.

## 4. Clareza e cor (medidas nas fotos)

- Agulhas do pinheiro refletem 1% a 2% da luz. Uma folhagem escura real reflete de 4% a 8% (referência geral).
- Na fogueira, 18% da foto é quase preto; com um pinheiro perto da câmera, chegou a 45%.
- Saturação média perto de 50%.

## 5. O que não pode mudar

- `height.res` igual até o último bit **no campo e em volta de tudo que tem lugar fixo** (o relevo novo muda só o resto), posição dos bandos, segredos, fogueiras e forte. `tests/test_world.gd` confere boa parte.
- `mask.res` também serve aos sons dos passos e ao minimapa.
- HUD, personagens, combate, missões e save: nenhum arquivo deles entra nesta branch.
- O campo da tela inicial e do tutorial: o mundo ganha cópias próprias dos materiais.
- `tests/test_weather.gd` trava o ar do tempo limpo aprovado antes. Na Etapa 1 ele muda junto, de propósito, depois do ok.
- Gosto do dono: nada de filtro de desenho ou pintura na tela, sem contorno preto, chega de pilares e colunas.

## 6. Plano por etapas

Cada etapa termina com as mesmas fotos e medidas, lado a lado com o "antes", os testes do mundo e do clima, e o ok do dono. Teto da reforma inteira: **não ficar mais pesada do que hoje** em nenhum nível.

| Etapa | O que muda | Placa | Precisa de |
|---|---|---|---|
| 1. Luz, céu, névoa e cor | Céu fechado com luz rompendo as nuvens, névoa fria que dá distância, ouro só onde o sol bate, agulhas com cor de verdade, os 4 tempos ajustados, fim da faixa branca | até +0,5 ms | Nada novo |
| 2. Árvores e mata | Pinheiros novos com galhos, árvores mortas, tocos, troncos caídos, raízes, troca suave para a imagem de longe | até +1,0 ms | Baixar galhos grátis (peço o ok antes) |
| 3. Chão e capim | Capim menos dourado e mais leve, chão de mata com agulha e musgo, samambaias refeitas, beira de estrada | −1,5 a −2,5 ms | Texturas grátis (peço o ok antes) |
| 4. Rocha e riacho | Paredões sobre as encostas, seixos no leito, água com marola e reflexo, chuva molhando ruína, forte e água | até +0,7 ms | Quase tudo já no projeto |
| 5. História no cenário | Lápides, colosso partido, ponte caída, restos de batalha, sem pilares e fora do caminho | até +0,3 ms | O que já existe |
| 6. Acerto final | Níveis de gráfico, versões de longe, medida no `.exe` e em PC mais fraco | volta ao teto | Um PC mais fraco |

Os custos por etapa são metas, não medidas.

## 7. Riscos

- **Materiais compartilhados com a abertura:** resolvido com cópias próprias na Etapa 1.
- **Outras branches:** `teste-dupla` e `cutscene-abertura`, as duas de base antiga, mexem no campo e nos seus materiais; `vharog` toca em dois arquivos. As demais não tocam no mundo. Trazer o `main` no começo de cada etapa.
- **Leitura do combate:** cena mais escura não pode esconder inimigo. Toda etapa leva uma foto com inimigos.
- **Peças novas com colisão** perto de bando ou estrada podem prender inimigo. Até a Etapa 5, peça nova só fora da navegação ou sem corpo.
- **PC novo:** todo shader novo entra em `rehearsal.gd`, para não travar na primeira vez.

## 8. Perguntas para o dono

1. A abertura e o tutorial também ganham o visual novo? Recomendo primeiro só o mundo aberto, e levar para lá depois de aprovado.
2. Qual o PC mais fraco que o jogo tem de atender? Sem resposta, uso a RTX 3060 a 60 quadros por segundo em 1080p como meta.

## 9. O que já foi feito

### Relevo
- `tools/world_relief.gd`: colinas, depressões, degraus de rocha, paredes do vale, serra do meio e cordilheira ao longe. Protege estrada, riacho, acessos e todos os lugares fixos (`places()`).
- Lugares em que o herói cairia sem conseguir sair: 345 antes, 37 depois.
- **Sem pontas (02/01/2027):** a erosão deixava terra em pontos isolados da malha, e cada um virava uma pirâmide (497 acima de 1,5 m). `_blunt`, em `build_world.gd`, arredonda os topos; sobrou 1, e nenhum lugar prende mais o herói. Medir com `tools/relief_spikes.gd`.
- Cinco fogueiras altas não têm caminho para os inimigos. **Já era assim no mapa aprovado**; o herói sobe andando.

### Vegetação
- `tools/world_flora.gd` tem as formas e a regra de onde cada planta nasce (`Climate`). `tools/build_world.gd` distribui. Tudo é gerado, com semente fixa, e nada foi baixado. A imagem das folhas é `flora.png`, de `tools/make_flora_texture.js`.
- **Árvores, 2.630 de nove tipos** (eram 2.730 de três): abeto, abeto velho, abeto fino, pinheiro alto, pinheiro torto, muda, pinheiro de rocha, árvore morta e árvore quebrada. Altura, largura, giro, inclinação e tom próprios.
- **Bosques:** cada trecho tem sua espécie principal; mudas e arbustos na borda; clareiras; focos de mata morrendo.
- **Chão da mata:** samambaias (5.044), arbustos (1.069), zimbro nas rochas (344), juncos na água (323), galhos secos (1.179), tocos (87), raízes expostas (926) e troncos caídos (183), com musgo.
- **Capim:** altura, tom e falhas conforme umidade, sombra, rocha e altitude. Só no mundo aberto: a tela inicial não muda.
- **Combate:** nenhum tronco no meio dos lugares de luta, na estrada ou nos acessos; ali o capim fica baixo e não nasce arbusto. O que fica entre a câmera e o herói abre.
- **Peso:** plantas em grupos por área (64 m as árvores, 32 m as baixas). Cada planta feita aqui tem uma forma simples que entra a uns 30 m; a árvore vira imagem a 105 m; as baixas somem entre 46 e 90 m.

Para gerar de novo: `tools/build_world.gd` em janela, depois `tools/play.gd -- build_fort --mundo`.

### Peças do Meshy
- Aprovadas pelo dono em 31/12, 116 créditos: tronco caído (91 no mundo), toco com raízes (87), tronco partido (40) e pedra com musgo (329, nas pedras de mais de 1,5 m). Fotos em `docs/visual_mundo/vegetacao/pecas_meshy.jpg`.
- Modelos e imagens de referência em `art/meshy/world/`. `tools/world_props.gd` tira as imagens e o relevo da casca; depois é preciso `--import` e gerar o mundo. Material: `world_prop.gdshader`. Para trocar uma peça, troque o `.glb` e repita.
- Junto foi corrigido: pedras grandes que ficavam no ar na encosta, e pedras bege que destoavam do paredão.

### Sol atrás da montanha
Pedido do dono em 31/12. A névoa iluminada pelo sol cobria a montanha e não o céu, então o morro ficava mais claro que o fundo, com recorte duro. Agora há menos névoa dourada (`_breathe` em `world.gd`) e o céu ganhou um brilho baixo em volta do sol (`to_sun` e `glow` em `field_sky.gdshader`, zero fora do mundo aberto). Some com tempo fechado. Antes e depois: `docs/visual_mundo/sol/antes_depois.jpg`.

### Chão e estradas
Pedido do dono em 31/12. Fotos em `docs/visual_mundo/chao/`.
- `world_ground.gdshader`: terra batida, lama, areia com pedrinhas, restos de calçamento com musgo nas juntas, folhas e capim se misturam pela altura de cada textura. Cada imagem é posta em trechos deslocados, e três tamanhos de variação por cima, para não se ver a repetição.
- Estrada: borda comida pela grama, duas idades de trilha de roda, capim entre as trilhas, folhas onde há árvore. A margem do riacho, que parecia piso de pedra, virou areia e cascalho.
- Texturas `mud` e `grit` desenhadas por `tools/make_ground_textures.js`; nada foi baixado.
- `way.res` (de `build_world.gd`) guarda distância até o meio da estrada, onde a água para e onde é lama ou areia. As poças ficam nas depressões de verdade do relevo.
- Chuva: `field_wet` escurece, amolece e enche as poças aos poucos; `field_rain` faz os anéis das gotas. Folhagem e pedra molhadas brilham menos que antes.
- Pedrinhas, pedras, folhas e galhos: `tools/world_litter.gd`, sem colisão, 5.349 grupos.
- O campo do tutorial não mudou; a passagem é suave entre os dois.

### Iluminação
Pedido do dono em 31/12. Fotos em `docs/visual_mundo/luz/`. Comparação: `tools/world_baseline.sh <nome> light`.

| Solução | Custo na placa | O que se viu |
|---|---|---|
| SDFGI (luz indireta completa) | +1,0 ms | Quase não muda o vale |
| SSIL (luz indireta da tela) | +0,2 a 0,6 ms | Clareia de leve o que está ao lado do chão claro. **Escolhida, do Alto para cima** |
| SSR (reflexo da tela) | +0,2 a 0,6 ms | Só aparece em água. **Só no Ultra** |
| ACES | 0 | Esmaga as sombras |
| AgX | 0 | Segura o claro e não satura. **Escolhida** |

- `_grade` em `world.gd`: AgX, exposição fixa, oclusão mais forte com sombra de contato, brilho menor e uma tabela de cor que contém amarelo e azul fortes. Exposição automática ficou de fora: mudaria a claridade no meio da luta.
- A luz da sombra é cinza-terrosa, com 35% vindo do céu; antes era toda do céu, e azulava. Sol mais forte e menos laranja, com menos névoa dourada.
- O chão da mata era quase preto e sumia na sombra: ficou mais claro.
- Vale só no mundo aberto, nos quatro climas. Título, lobby e lutas de chefe não mudam. O HUD é desenhado depois e não recebe nada disso.

### Clima
Pedido do dono em 31/12. Tudo dentro do `Weather` que já existia (`scenes/areas/world/weather.gd`); não há segundo sistema. Fotos em `docs/visual_mundo/clima/`. Para rever: `tools/world_baseline.sh <nome> air view=stream` ou jogar com `-- --mundo --tempo=tempestade`.
- **Névoa baixa:** `world_low_mist.gdshader`, em volume, só em baixadas, na água e sob árvores. Afina perto do herói, para a luta. De longe, folhas de névoa (`world_mist_sheet.gdshader`).
- **Montanhas:** a névoa se junta no pé das serras e os picos entram nela com o tempo fechado (`bank`, em `world_range.gdshader`).
- **Nuvens:** `world_clouds.gdshader`, uma folha atrás de tudo, sem pintar o céu de novo. A mesma conta (`field_cloud`) faz a sombra no chão, então as duas andam juntas; o vento as empurra.
- **Raios de luz:** onde o sol passa por um buraco das nuvens (Alto e Ultra), além dos que atravessam as copas.
- **Relâmpago distante:** `glimmer()`, atrás da serra, com trovão grave e atrasado. O raio de perto continua só na tempestade.
- **Chuva:** a força sobe e desce, cai em cortinas levadas pelo vento; um respingo em cada três joga gotas para cima; anéis na água parada e no riacho.
- **Molhado e seco:** o chão molha em manchas; as poças (`field_pool`) enchem depois e duram uns 3 minutos, com o chão já seco (70 s). Depois da chuva sobe um vapor. Forte, ruína, bandeiras e pinheiros de longe agora também molham. Personagens não mudam.
- **Passagens, 36 s:** o céu fecha antes da primeira gota, e a chuva para antes de o céu abrir.
- **Mais leve:** Baixo não tem névoa em volume nem respingos e usa nuvem simples; Médio tem névoa baixa sem os raios entre nuvens. No menu de pausa, "Névoa" em 100%, 50% ou 0%.
- **Peso:** no nível Alto, limpo, névoa, chuva e tempestade ficam entre 7,7 e 8,7 ms, igual a antes. Baixo, 3,4 ms. Caminhada: meio 8,3, 99% até 10,4, pior 18.
- **Com a Fratura da Coroa:** a serra distante se abre num vale largo na direção do coração da rachadura (`OPENS_TO_THE_CROWN`, em `world_mountain.gdshaderinc`), para ela não ficar atrás dos picos. Com rachadura no céu, as nuvens de tempo ruim ficam mais finas (`cracked`). Se o coração mudar de lugar (`fracture_heart`), mude também ali.

### Mundo vivo e reativo
Pedido do dono em 31/12, branch `mundo-vivo`. Quase tudo em `scenes/areas/world/world_life.gd` (`WorldLife`, filho do mundo). É só imagem e som: nenhuma regra de luta o conhece. Fotos em `docs/visual_mundo/vida/folha.jpg`. Para rever: `tools/world_baseline.sh vivo life` (fotos) e `EXTRA="--fixed-fps 30" tools/world_baseline.sh vivo lifefilm` (quadros de vídeo).
- **Vento:** um só, no `Weather`: `field_wind` (força, respira o tempo todo) e `field_run` (metros que a rajada andou, somados, para a mudança não dar salto). Névoa calma, limpo com brisa, chuva mais forte, tempestade forte. Grama, árvores, arbustos, panos, folhas, chuva e fumaça leem os mesmos valores. Fora do mundo os dois são 0, e a tela inicial fica como era.
- **Trilha:** `field_trod_a/b` guardam os 8 últimos lugares do herói e `field_trod_c` os 4 inimigos mais próximos. A placa dobra grama, arbusto e samambaia, só perto do herói; a planta volta em uns 4 segundos.
- **Pegadas:** até 60, só em barro ou estrada molhada; somem em 55 s, antes na chuva. Dentro delas junta água.
- **Respingos:** gotas, anéis e som próprio (`tools/make_splash_sounds.js`) em poça e no riacho. `puddle_at` repete a conta de `world_ground.gdshader`: se mudar uma, mude a outra.
- **Corvos:** seis lugares da estrada, 3 a 6 em cada; existem só entre 30 e 80 m do herói, fogem a 7,5 m (11,5 correndo) e voltam depois de 100 s.
- **Panos:** seis estandartes rasgados na beira da estrada, sem colisão; as bandeiras do forte usam o mesmo vento.
- **Fumaça distante:** três colunas claras atrás da serra. A fumaça escura e perto continua sendo sinal de segredo.
- **Folhas e poeira:** mais folhas com vento; a poeira some na chuva e não existe no Baixo.
- **Animais pequenos:** não há modelo de coelho, rato ou raposa no projeto. Continuam só veados, javalis e lobos.
- **Peso (Alto):** ligado e desligado, alternando: a placa muda no máximo 0,07 ms. Caminhada: meio 8,63 antes e 8,67 agora, 99% até 10,9.

### Desempenho
RTX 5070, 1920x1080, nível Alto, rodando no projeto, medido antes das peças do Meshy (com elas a diferença foi de até 0,3 ms). "Antes" é a tabela da seção 3.

| Lugar | Placa antes | Placa agora | Triângulos agora (milhões) | Desenhos antes e agora |
|---|---|---|---|---|
| Entrada do vale | 8,55 | 8,91 a 9,07 | 5,6 | 386 e 515 |
| Estrada na mata | 7,84 | 7,77 | 5,5 | 441 e 688 |
| Fogueira | 7,52 | 7,95 | 5,4 | 473 e 685 |
| Vau do riacho | 7,15 | 7,20 | 5,4 | 432 e 781 |
| Mata fechada | 8,56 | 7,46 | 5,5 | 442 e 659 |
| Casa da Vigília | 8,09 | 8,08 | 5,9 | 396 e 626 |
| Leito do riacho | 6,39 | 6,46 | 5,3 | 398 e 810 |
| Horizonte | 4,34 | 4,49 | 3,7 | 663 e 919 |

Tabela medida com a vegetação. **Com chão e luz novos** (31/12, placa em ms): entrada do vale 9,55; estrada na mata 8,40; fogueira 8,80; vau 7,95; mata 8,06; Casa da Vigília 8,74; leito 7,47; horizonte 4,78. O chão custou perto de 0,25 ms e a luz perto de 0,3 ms por quadro. Memória da placa: 3,8 GB.

**Por nível, agora** (entrada, vau, mata): Baixo 6,3 / 4,3 / 3,6. Médio 7,6 / 11,4 / 5,7 (o vau saiu alto numa medida só). Alto 9,1 / 7,7 / 7,9. Ultra 14,9 / 11,3 / 11,9.

**Andando 45 s pela estrada:** meio 8,4 ms, 99% até 11,4, pior quadro 19 (jogo antigo: 7,8, 11,9 e 16,2). Com as peças do Meshy tinha subido para 99% até 15,2 e pior de 28. Causa: a suavização de movimento do Godot, ligada nas plantas paradas, fazia o processador esperar a placa a cada grupo que entrava. Desligada em `_made`, em `world.gd`.

**Não medido:** o `.exe` e um PC mais fraco. O número de desenhos subiu, o que pesa mais em processador antigo.

## 10. Cor de cinema: Ferro e Musgo (escolhida pelo dono em 01/01/2027)

Fria, prateada, de pouca cor: prata gasta, verde-musgo e azul acinzentado, com o vinho da capa e o fogo como destaques. Vale para o jogo todo. Ver: `tools/jogar_cor.ps1` (`-Tempo tempestade`, `-Chefes`). Folhas em `docs/visual_mundo/cor/`: `ferro_e_musgo.jpg` é a cor de agora; as outras são as três propostas de onde o dono escolheu.

- `scripts/color_profile.gd`: os números. `BASE` é a cor do jogo; `CHANGES`, o que cada um dos sete perfis muda nela (dia, noite, interior, masmorra, tempestade, terra amaldiçoada, chefe). Cada perfil vira uma tabela de cor de 17 passos.
- `scripts/grade.gd` (`Grade`, sempre carregado): cada lugar assina o seu ar com `Grade.mark`; o que acontece ali inclina a imagem com `Grade.lean` (tempestade, maldição, masmorra, noite) e `Grade.watch` (chefe com barra de vida). A passagem leva 2,8 s, e a tabela é misturada aos poucos, para não travar. Lugar sem assinatura fica com a própria cor.
- Nada é desenhado sobre a tela, a não ser o escurecido dos cantos, que fica atrás da interface.
- O contraste antigo do mundo aberto (1,14, em volta do cinza médio) cortava as sombras para preto. O novo fica na tabela e deixa as duas pontas abertas; `tests/test_grade.gd` confere.
- Terra amaldiçoada: perto dos túmulos e dos sinos dos segredos (de 26 a 9 m) e, aos poucos, com os últimos estágios da Fratura. Some quando o segredo é vencido.
- O mundo aberto não tem noite: o perfil aparece no pátio do trono e na caçada em anel; no mundo, só pela noite simulada do painel da Fratura.
- Ficaram de fora, com a própria cor já aprovada: o Sky Lobby e o circo.
- Custo medido em 1920x1080, RTX 5070, ainda com as três propostas: até 0,16 ms, dentro da variação da medida.
- Fotos iguais: `tools/world_baseline.sh <nome> grades` e `tools/small.sh -s res://tools/play.gd -- grade_look <nome> <hall|throne|bishop|duelist>`. Filme da passagem: `EXTRA="--fixed-fps 30" tools/world_baseline.sh <nome> gradefilm`.
