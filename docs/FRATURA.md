# A Fratura da Coroa

Rachaduras douradas no céu do mundo aberto, uma etapa para cada Rei derrotado. Só o **Estágio 1** está desenhado; os outros esperam o ok do dono.

- **Ver:** `tools/jogar_fratura.ps1`. F8 abre o painel de teste (estágio, abrir de novo, qualidade, noite simulada, clima, brilho). Nada dele vai para o save.
- **Fotos e medidas:** `tools/film.sh -- fracture_look <nome> photos --mundo --film --tempo=limpo --classe=warrior` (ou `cost`, `open`, `panel`). As fotos com ângulo acima de 0 usam uma câmera da ferramenta; `vale_jogo` e `vale_mouse` usam a do jogo.

## Como funciona

| Peça | O que faz |
|---|---|
| `tools/bake_fracture.js` | As linhas, desenhadas à mão em direções do céu, com ramos e semente. Gera `assets/map/fracture/fracture.png` (vermelho: distância; verde: estágio e ordem em que abre). Depois, importar o projeto |
| `scenes/areas/shaders/field_sky.gdshader` | Desenha no próprio céu: nuvens e clima passam na frente, árvores e montanhas escondem |
| `scenes/areas/world/crown_fracture.gd` | O estágio. Lê `Session.campaign.fallen`, nunca escreve. Só Reis contam. `hold(n)` recebe o estágio de fora (painel e, um dia, o servidor) |
| `data/fracture/fracture_look.tres` (`scripts/fracture_look.gd`) | Cor, brilho, espessura, pulsação, fragmentos, noite e tempo de abertura |

- `READY` em `crown_fracture.gd` é o último estágio desenhado. Mais Reis do que isso mostram esse último.
- O que muda a cada quadro vai no global `fracture_beat`. `TIME` ou uniform novo no céu faz o Godot recalcular a luz do mundo inteiro: não usar.
- A rachadura não entra na luz do mundo, de propósito: nada de amarelo em todo o cenário.
- A câmera do jogo mostra só 15 a 21 graus acima do horizonte. O que importa em cada estágio tem de ficar abaixo disso.
- Ainda não existe dia e noite. Quem fizer põe `CrownFracture.night` de 0 a 1 e chama `paint()`.

## Medido em 31/12/2026 (RTX 5070, 1080p, dentro do projeto, não no `.exe`)

Diferença entre ligada e desligada de até 0,07 ms por quadro, em quatro cenas e nas quatro qualidades. Textura de 16 MB. Falta medir em PC fraco.

## Falta, depois do ok do dono

Estágios 0 e 2 a 7; o evento de 8 a 12 segundos. Sons que ele vai pedir: tremor grave distante, ruptura monumental no céu e fragmentos de vidro e metal caindo.
