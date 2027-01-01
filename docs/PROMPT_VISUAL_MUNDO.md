# Prompt para o próximo Claude: visual do mundo aberto do Crownfall

Você continua o trabalho da branch `feature/world-visual-overhaul`. Este texto traz só o que foi analisado e medido até 31/12/2026. Leia antes `CLAUDE.md` e `PASSAGEM.md`, no `main`.

## O que o dono pediu

Reformular o visual do mundo aberto, por etapas, com estética de fantasia medieval sombria e realista, inspirada na direção de arte de Elden Ring, Dark Souls e The Witcher 3, mantendo a identidade do Crownfall. Preservar HUD, personagens, combate, missões, navegação, colisões, saves e sistemas. Não fazer todas as melhorias de uma vez. Antes de começar: analisar a arquitetura do mundo e do clima, registrar o desempenho, tirar fotos de referência e apresentar um diagnóstico.

## Situação

- O diagnóstico foi entregue. **O visual do jogo não mudou em nada.** A branch só tem documentos, fotos e ferramentas de medida.
- **O dono ainda não mandou começar nenhuma mudança visual.**
- As seções 6 (plano) e 8 (perguntas) de `docs/VISUAL_MUNDO.md` são sugestões do Claude anterior. O dono não aprovou nenhuma, nem a RTX 3060 como PC de referência, nem deixar a abertura e o tutorial de fora. Ele pediu este prompt sem ideias.
- A branch sai do `main` em be6e8e83, já com o clima, o minimapa, os itens e as oito fogueiras.
- A importação sem janela foi feita duas vezes nessa base, sem erro. Nenhum teste automático foi rodado, porque nada do jogo mudou.

## Onde está cada coisa (na branch)

- `docs/VISUAL_MUNDO.md`: o diagnóstico completo.
- `docs/visual_mundo/antes/`: 23 fotos e duas folhas (`folha_lugares.jpg`, `folha_clima.jpg`). `medidas.txt` tem os números brutos.
- `tools/world_baseline.sh <nome> <modo>`: repete fotos e medidas nos mesmos lugares e câmeras. Modos: `photos`, `weather`, `cost`, `levels`, `parts`, `walk`, `memory`. As fotos saem em `build/captures/mundo_<nome>_<lugar>.jpg`. O script cria e apaga o `override.cfg` sozinho e usa uma pasta de progresso temporária.
- `tools/world_sheet.ps1` monta as folhas de fotos. `tools/world_stats.ps1` mede clareza e cor das fotos.

## Análise da arquitetura

**Terreno.** `scenes/areas/world/world.gd` (`OpenWorld`, estende `field.gd`). Área de 512 x 512 m em 16 pedaços de 128 m, que entram a 150 m e saem a 215 m, em segundo plano. `far.scn` fica sempre presente. Tudo é gerado por `tools/build_world.gd` (estende `build_field.gd`), com semente fixa 41. Relevo de −2,9 a 40,9 m, malha de 2 m. Dados em `height.res`, `mask.res` e `life.res`. O `mask.res` também serve ao som dos passos e ao minimapa.

**Vegetação.** Capim em cinco tipos em volta da câmera, até 190 m, sem sombra, criado ao abrir por `field.gd`. O nível de gráfico usa 35%, 60%, 90% ou 100% dele. São 2.730 árvores de 3 modelos (1.220 a 1.772 triângulos), que viram imagem a 105 m sem transição. São 7.017 plantas baixas de 4 modelos e 224 pedras com um material.

**Shaders e materiais.** Em `scenes/areas/shaders/` e `assets/map/field/*.tres`. Os do campo são compartilhados com a tela inicial e o tutorial.

**Luz e ambiente.** `assets/map/field/field_air.tres`: céu em imagem, ambiente 0,85, Filmic com exposição 1,05, SSAO, brilho, névoa por distância e altura, névoa volumétrica até 90 m, saturação 1,1. Um sol de energia 3,7, com sombra até 170 m em 4 faixas. `_breathe()`, em `world.gd`, passa do ar do campo para o da mata entre z 545 e 690 e depois chama o clima. Estão desligados ou não existem: SSIL, SSR, SDFGI, sondas, decalques, névoa localizada e hora do dia. `project.godot` não tem seção de renderização.

**Clima.** `scenes/areas/world/weather.gd`, já no `main` (bf3f24cb): limpo, névoa, chuva e tempestade, com passagem de 28 s. Usa os valores globais `field_cover`, `field_wind` e `field_wet`. Não reagem à chuva: água, ruína, forte e pinheiros de longe. `tests/test_weather.gd` trava os valores do tempo limpo.

**Otimizações que existem.** Pedaços por distância, preparo das imagens atrás da cortina (`rehearsal.gd`), instâncias em grupo, versão de longe da ruína e do forte, e capim, sombra e antisserrilhado por nível.

**Assets no projeto e sem uso no mundo aberto.** Árvore morta (4), troncos caídos (2), tocos (2), paredões de rocha (2), penhasco (1), pedras com musgo (9), outras samambaias, arbustos e galhos, lápides, estátua gótica, colosso partido, ponte, cerca, muro, entulho. Do Poly Haven (grátis, CC0) só a lista foi consultada: nada foi baixado e nenhum crédito foi gasto.

**Limitações encontradas.**
- Morros de 128 mil triângulos sempre desenhados. Muros do forte (100 mil) e ruína (10 mil) sem níveis intermediários.
- `field.tscn` guarda 573 peças de capim, todas invisíveis, sobra da gravação da cena.
- Faixa branca no horizonte, vinda de `field_mist`, que ignora a névoa.
- O GDD fala em 500 mil triângulos e 1.000 desenhos; o medido está abaixo. O PC de referência não está definido (seção 17, item 5).
- `teste-dupla` e `cutscene-abertura` mexem no campo e nos seus materiais; `vharog`, em dois arquivos.

## O que as fotos mostram

- Pinheiros quase pretos, com pranchas largas e o tronco aparecendo aos pedaços. As agulhas refletem 0,014 / 0,019 / 0,011 (vermelho, verde, azul).
- Névoa marrom no tempo limpo, contra céu azul.
- De 72% a 93% dos pixels em amarelo ou marrom nos lugares de jogo. Saturação média perto de 50%.
- 18% de quase preto na fogueira; 45% com um pinheiro perto da câmera.
- Samambaias lisas e verde vivo; leito do riacho com textura de caminho de pedra (`grey_stone_path`); espuma em manchas brancas.
- Pinheiro muito perto da câmera vira pontilhado preto.

## Medidas

RTX 5070, 1920x1080, nível Alto, tempo limpo, sem inimigos, no projeto e não no `.exe`. Tabela, fotos dos lugares e memória: base be6e8e83. Níveis, clima, partes, caminhada, cor e fotos do clima: base anterior, 45a9d857. A tabela repetida nas duas deu diferença de até 3%.

| Lugar | Placa (ms) | Triângulos (milhões) | Desenhos |
|---|---|---|---|
TABELA_CUSTO

Processador, na parte de desenho: 0,4 a 1,0 ms. Nos seis lugares de jogo, de 114 a 138 quadros por segundo.

| Nível | Entrada (ms) | Vau (ms) | Mata (ms) | Memória da placa |
|---|---|---|---|---|
| Baixo | 3,04 | 3,06 | 3,55 | 3.445 MB |
| Médio | 6,09 | 5,69 | 6,59 | 3.560 MB |
| Alto | 8,42 | 7,21 | 8,69 | 3.713 MB |
| Ultra | 13,82 | 11,43 | 13,67 | 3.906 MB |

| Clima (ms) | Limpo | Névoa | Chuva | Tempestade |
|---|---|---|---|---|
| Fogueira | 7,38 | 7,39 | 7,42 | 7,37 |
| Vau | 7,16 | 7,00 | 7,00 | 7,02 |
| Casa da Vigília | 8,47 | 8,07 | 8,06 | 8,02 |

**Andando 45 s pela estrada** (6.089 quadros): média 7,79 ms; 95% até 9,96; 99% até 11,93; pior 16,16.

**Peso de cada parte**, medido desligando uma por vez (as partes se sobrepõem, a soma passa do total):

| Parte | Entrada (ms) | Mata (ms) |
|---|---|---|
| Capim | 6,45 | 5,27 |
| Sombra do sol | 1,56 | 2,23 |
| Antisserrilhado 4x | 0,74 | 1,42 |
| SSAO | 0,94 | 0,76 |
| Chão | 1,31 | 0,71 |
| Pinheiros | 0,31 | 0,83 |
| Brilho | 0,35 | 0,13 |
| Névoa volumétrica | 0,31 | 0,23 |
| Névoa | 0,24 | 0,12 |

Custo de ligar o que está desligado: SSIL 0,03 / 0,20; SSR 0,18 / 0,38; SDFGI 0,64 / 0,89 ms.

**Memória da placa:** 3.713 a 3.749 MB, sendo 3.347 a 3.384 MB de texturas e 175 MB de malhas. Os arquivos de textura carregados somam 2.838 MB, dos quais 2.643 MB sem compressão de placa, quase todos de inimigos, chefes, objetos e equipamento. O vale usa perto de 250 MB; o céu, 75 MB.

## O que não foi medido

- O `.exe`, com inimigos, em outra placa ou em outra resolução.
- Os números sobre a RTX 3060 e sobre a memória com texturas comprimidas, no diagnóstico, são estimativas. A causa da falta de compressão (importação sempre sem o editor) é provável, não confirmada.
