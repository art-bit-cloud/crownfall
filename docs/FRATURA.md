# A Fratura da Coroa

Rachaduras douradas no céu do mundo aberto. Oito estágios, de 0 a 7 Reis derrotados, e um evento de 11 segundos quando um Rei cai. O Estágio 1 foi aprovado pelo dono em 31/12/2026; os outros e o evento esperam o ok dele.

- **Ver:** `tools/jogar_fratura.ps1`, ou `tools/jogar_fratura.ps1 -Estagio 5`. F8 abre o painel de teste (estágio, "Cai um Rei", abrir de novo, chuva de fragmentos, qualidade, noite simulada, clima, brilho). Nada dele vai para o save.
- **Fotos e medidas:** `tools/film.sh -- fracture_look <nome> photos --mundo --film --tempo=limpo --classe=warrior` (ou `cost`, `event`, `open to=7`, `panel`). As fotos `vale_` usam uma câmera da ferramenta; as `jogo_` usam a do jogo. Finais em `docs/estudos/fratura/`.

## Os estágios

| Estágio | O que entra |
|---|---|
| 0 | Uma fissura quase apagada, baixa, no horizonte sul. É a mesma que continua em todos os outros |
| 1 | A grande rachadura fina |
| 2 | Ramos novos e pontos de luz onde eles nascem |
| 3 | Outras direções do céu, primeiros pedaços fechados, pulsação mais forte |
| 4 | Pedaços do céu fora do lugar, primeiro buraco, chuva de fragmentos de vez em quando, duas pontas da coroa |
| 5 | Fissuras ligadas nos 360 graus, buraco maior, feixes de luz que vão e vêm |
| 6 | Grande parte do céu em placas; céu e mundo mais escuros |
| 7 | Também por cima da cabeça; a abertura monumental, e as rachaduras formam uma coroa com uma ponta partida |

## Como funciona

| Peça | O que faz |
|---|---|
| `tools/bake_fracture.js` | As linhas, desenhadas à mão em direções do céu, com semente, ramos (`TWIGS`), quanto cada Rei engrossa (`GROWS`) e os buracos (`HOLES`). Gera `assets/map/fracture/fracture_0.png` a `fracture_7.png`: vermelho, distância; verde, número do pedaço fechado, ou fundo do buraco. Depois, importar o projeto |
| `scenes/areas/shaders/field_sky.gdshader` | Desenha no próprio céu: nuvens e clima passam na frente, árvores e montanhas escondem |
| `scenes/areas/shaders/fracture_shards.gdshader` | Os fragmentos que caem em volta da câmera, sem memória, como a chuva |
| `scenes/areas/world/crown_fracture.gd` | O estágio e o evento. Só lê os Reis de `Session.campaign.fallen` |
| `data/fracture/fracture_look.tres` (`scripts/fracture_look.gd`) | Cor, brilho, espessura, pulsação, fragmentos, placas, feixes, duração do evento. Listas com um número por estágio: o visual do final é o último de cada uma, e o desenho dele é a última linha de `HOLES` |

- **O evento** toca uma vez por Rei. Rei que cai num lugar fechado racha o céu quando o herói sai para o mundo aberto, 4 segundos depois de ter o controle. Se vários caíram antes, só o último toca. A marca `fracture_N` fica em `Campaign.seen`, lista que já existia no save: save antigo continua valendo, e quem já tinha derrotado um Rei vê o evento uma vez.
- **Multiplayer:** quem tem a campanha manda o estágio, e os outros chamam `hold(n, true)` (com evento) ou `hold(n)` (na hora). Sinais `broke` e `rested` para quem quiser reagir.
- O que muda a cada quadro vai no global `fracture_beat`. `TIME` ou uniform novo no céu faz o Godot recalcular a luz do mundo inteiro: não usar. No evento, os números mudam em 14 passos por isso.
- A rachadura não entra na luz do mundo, de propósito: nada de amarelo no cenário. Nos estágios 4 a 7 o mundo só perde um pouco de luz e de cor.
- A câmera do jogo mostra só 15 a 21 graus acima do horizonte. O que importa em cada estágio tem de ficar abaixo disso.
- Ainda não existe dia e noite. Quem fizer põe `CrownFracture.night` de 0 a 1 e chama `paint()`.

## Sons

Hoje tocam substitutos do próprio jogo, com outro tom. Para trocar, basta pôr o arquivo em `assets/audio/fracture/`, sem mexer no código:

| Arquivo | Quando | O que é |
|---|---|---|
| `tremor.wav` | 0,2 s | Tremor grave e distante, uns 4 s |
| `rupture.wav` | 2,0 s | Ruptura monumental no céu, com eco longo, uns 6 s |
| `rupture_glass.wav` | 2,1 s | Vidro enorme trincando, uns 3 s |
| `shards.wav` | 5,2 s | Fragmentos finos de vidro e metal caindo, uns 4 s |

## Medido em 31/12/2026 (RTX 5070, 1080p, dentro do projeto, não no `.exe`)

- Placa, desligada contra ligada, nas quatro qualidades: até 0,13 ms por quadro no Estágio 7, dentro da variação da medida (o Baixo chegou a dar mais que o Ultra).
- Durante o evento, quadro do meio de 13,8 para 14,0 ms e pior quadro de 15,9 para 17,1 ms: sem travada.
- Memória: 16 MB, e 32 durante o evento. As oito imagens somam uns 128 MB no `.exe`.

## Falta

Ok do dono; os quatro sons; medir no `.exe` e em PC fraco; bateria completa de testes antes de juntar ao `main`. O céu fechado de chuva e tempestade tem riscos horizontais fracos que aparecem também com a Fratura desligada: são do clima.
