# Menu na lâmina (01/01/2027)

O dono aprovou o **esboço** com entusiasmo ("impressionante, nunca vi nada assim"). Está **montado no jogo, nesta branch**, e espera o dono ver rodando. Abrir: `tools/jogar_menu.ps1` (`-Novo` para ver sem partida salva).

## Decisões do dono

- Reprovados: os três primeiros esboços (`esbocos.html`). O céu rachado não entra no fundo do menu.
- Aprovado: `lamina.html`. Abra no navegador, com o projeto completo baixado. Fotos: `lamina_1` a `lamina_4`.
- Em 01/01/2027 ele mandou `referencia_dono.webp` e pediu "algo meio que assim, de fundo o modelo bem bonito". A composição foi refeita por ela: nome inteiro com a coroa rachada à esquerda, herói grande à direita, ruínas na névoa, espada reta, sete coroas, estrela e traço de brasa. A versão anterior, igual ao esboço, está no commit a54de71b.
- Entra no `main` só depois de ele ver rodando no jogo.

## A ideia

- As opções ficam gravadas na espada larga do Guerreiro (`assets/gear/ruin.glb`), a mesma para todas as classes. A escolhida acende em brasa.
- Sobre o sulco da lâmina, sete coroas: uma acende por Rei derrotado.
- A espada dá uma volta para mostrar outra página: Personagem, Opções, Sair.
- Atrás, à direita, o herói da partida salva, do peito para cima, com fogo de um lado e luz fria do outro. No fundo, ruínas e o castelo na névoa.
- As imagens do esboço saem de `cena.py`, no Blender, sem créditos.

## Onde está

| Arquivo | O que é |
|---|---|
| `ui/screens/main_menu.gd` | A tela: camadas, páginas (principal, Personagem, Opções, Sair), textos e teclas |
| `ui/title/title_hero.gd` | O herói da partida, sem a arma; câmera presa à cabeça; luzes |
| `ui/title/title_blade.gd` | A espada, a brasa, o giro e as palavras (`cut()` troca, `set_kings()` acende as coroas) |
| `ui/title/blade_word.gd` | Uma palavra; com valor, cima e baixo mudam |
| `ui/title/title_crown.gd`, `king_crowns.gd` | O nome com a coroa rachada; as sete coroas |
| `assets/ui/title/ruins.png` | O fundo, fotografado dos modelos do jogo por `tools/title_ruins.gd` |
| `ui/title/arrow_pair.gd` | As setas das teclas, desenhadas, porque a letra do jogo não as tem |
| `ui/title/*.gdshader` | Brasa, fundo com fumaça, metal do título |
| `tests/test_title.gd` | Teclado, controle e mouse nas páginas |
| `tools/menu_look.gd` | Fotos: `BIG=1 tools/small.sh -s res://tools/play.gd -- menu_look <nome> pages classes` |

## Como funciona

- Enquanto o menu está à vista, o campo atrás dele não é desenhado (`root.disable_3d`), menos atrás da cortina, para já ficar preparado.
- Ao continuar, a tela escurece inteira antes de sair (`_begin`, em `main.gd`), e nada pode ser apertado nesse meio tempo.
- Novo jogo segue como antes: classe, aparência e só então a pergunta de apagar.
- Só o mouse que se move escolhe palavra: o que está parado não rouba a escolha de quem usa teclado ou controle.

## Falta

1. O dono ver rodando e aprovar.
   A capa esvoaçando da referência não foi feita: o Guerreiro do `main` não tem capa (as mantas estão na branch `pecas-visiveis`).
2. Experimentar com um controle de verdade e medir em PC mais fraco (aqui, numa RTX 5070, 200 quadros por segundo em 1080p).
3. Antes de juntar: trazer o `main`, rodar a bateria completa (com o ok do dono) e gerar o `.exe`.
