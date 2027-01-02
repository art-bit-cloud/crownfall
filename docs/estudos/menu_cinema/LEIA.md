# Menu de cinema

A tela inicial como uma cena do reino: a ruína no alto da montanha, o herói do progresso salvo e a fortaleza do outro lado do vale. Branch `feature/cinematic-main-menu`.

- Jogar: `tools/jogar_menu.ps1` (com `-Novo`, como quem nunca jogou).
- Fotos: `BIG=1 tools/small.sh -s res://tools/play.gd -- menu_look <nome> pages classes screens bench`. Só a cena: `title_look <nome> kings=0,3,6 hero=ninja near`.
- Outro tamanho: `SIZE=2560x1080 tools/small.sh ...`
- O menu anterior, na lâmina, está na tag `menu-na-lamina`, e os arquivos dele continuam em `ui/title/` (`title_blade.gd`, `blade_word.gd`, `title_hero.gd`, `title_crown.gd`).

## Como é feito

| Parte | Onde |
|---|---|
| Reino distante: imagens em camadas, feitas no Blender | `art/title/far.py` (desenha), `art/title/haze.py` (névoa e recorte), `assets/title/*.png` e `far.json` |
| Ruína em 3D | `art/title/ruin.py`, `assets/title/ruin.glb` |
| Cena: luz, fogo, névoa, corvos, câmera e mudança por Rei | `scenes/title/title_world.gd` e os shaders da pasta |
| Pose de cada classe e mão que apoia a arma | `scenes/title/title_pose.gd`, `title_stance.gd` |
| Logo, lista, sons | `ui/title/title_logo.gd`, `title_list.gd`, `title_word.gd`, `title_sounds.gd` |
| Páginas e opções | `ui/screens/main_menu.gd` |

O menu não carrega mais mapa nenhum. O campo só entra quando a partida começa. A escolha de classe e a aparência usam a mesma cena, de perto.

## O que muda com os Reis

Tabelas no começo de `title_world.gd`, de 0 a 7: castelo inteiro, com torres caídas (3) e meio destruído (5), céu mais escuro, cinza, fumaça, pedaços de terra no ar, raios e a Fratura, com as mesmas imagens do mundo aberto. O 7 é provisório, porque o final da história ainda não está fechado.

## Medido em 02/01/2027, a 1920x1080, sem limite de quadros, no PC do dono

| Qualidade | Quadro | Placa de vídeo |
|---|---|---|
| Baixa | 1,4 ms | 0,5 ms |
| Média | 2,1 ms | 1,7 ms |
| Alta | 3,1 ms | 2,7 ms |
| Ultra | 4,6 ms | 4,2 ms |

Em 3840x2160: Baixa 1,7 ms, Média 5,5, Alta 8,2, Ultra 12,2 ms por quadro. A cena é desenhada no tamanho real da tela (`title_view.gd`, `_fit`).

O menu abre em 4,7 s (com o campo carregado junto eram 6,3 s). O limite de quadros do menu é separado do jogo: 30, 60, 120 ou livre, em Opções.

## Faltam

- Música própria do tema: hoje toca `music_menu.ogg`, que já era do projeto.
- Sons próprios de corrente e metal ao vento: hoje são os do circo, baixinhos.
- Um trovão distante gravado longe: hoje são os do clima, mais baixos.
- Teste em PC fraco e com controle de PlayStation na mão.
