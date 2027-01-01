# Menu na lâmina (01/01/2027)

O dono aprovou o **esboço** com entusiasmo ("impressionante, nunca vi nada assim"). Está **montado no jogo, nesta branch**, e espera o dono ver rodando. Abrir: `tools/jogar_menu.ps1` (`-Novo` para ver sem partida salva).

## Decisões do dono

- Reprovados: os três primeiros esboços (`esbocos.html`). O céu rachado não entra no fundo do menu.
- Aprovado: `lamina.html`. Abra no navegador, com o projeto completo baixado. Fotos: `lamina_1` a `lamina_4`.
- Entra no `main` só depois de ele ver rodando no jogo.

## A ideia

- As opções ficam gravadas na espada larga do Guerreiro (`assets/gear/ruin.glb`), a mesma para todas as classes. A escolhida acende em brasa.
- O sulco da lâmina acende um sétimo por Rei derrotado.
- A espada dá uma volta para mostrar outra página: Personagem, Opções, Sair.
- Atrás, o herói da partida salva, do peito para cima, no escuro: fogo à esquerda, luz fria à direita. CROWN de um lado da cabeça e FALL do outro.
- As imagens do esboço saem de `cena.py`, no Blender, sem créditos.

## Onde está

| Arquivo | O que é |
|---|---|
| `ui/screens/main_menu.gd` | A tela: camadas, páginas (principal, Personagem, Opções, Sair), textos e teclas |
| `ui/title/title_hero.gd` | O herói da partida, sem a arma; câmera presa à cabeça; luzes |
| `ui/title/title_blade.gd` | A espada, a brasa, o giro e as palavras (`cut()` troca, `set_kings()` acende o sulco) |
| `ui/title/blade_word.gd` | Uma palavra; com valor, cima e baixo mudam |
| `ui/title/arrow_pair.gd` | As setas das teclas, desenhadas, porque a letra do jogo não as tem |
| `ui/title/*.gdshader` | Brasa e sulco, fumaça do fundo, metal do título |
| `tests/test_title.gd` | Teclado, controle e mouse nas páginas |
| `tools/menu_look.gd` | Fotos: `BIG=1 tools/small.sh -s res://tools/play.gd -- menu_look <nome> pages classes` |

## Como funciona

- Enquanto o menu está à vista, o campo atrás dele não é desenhado (`root.disable_3d`), menos atrás da cortina, para já ficar preparado.
- Ao continuar, a tela escurece inteira antes de sair (`_begin`, em `main.gd`), e nada pode ser apertado nesse meio tempo.
- Novo jogo segue como antes: classe, aparência e só então a pergunta de apagar.
- Só o mouse que se move escolhe palavra: o que está parado não rouba a escolha de quem usa teclado ou controle.

## Falta

1. O dono ver rodando e aprovar.
2. Experimentar com um controle de verdade e medir em PC mais fraco (aqui, numa RTX 5070, 5 ms por quadro em 1080p).
3. Antes de juntar: trazer o `main`, rodar a bateria completa (com o ok do dono) e gerar o `.exe`.
