# Menu na lâmina: onde parou (01/01/2027)

O dono aprovou o **esboço** com entusiasmo ("impressionante, nunca vi nada assim"). A montagem no Godot está pela metade e **nada dela foi aberto nem testado ainda**.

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

## Já escrito, em `ui/title/` (nunca aberto no Godot)

| Arquivo | O que é |
|---|---|
| `title_hero.gd` | O herói em cena própria, com a roupa da partida (`CharacterVisual.show_sheet`), sem a arma; câmera presa à cabeça; luzes iguais às do esboço |
| `title_blade.gd` | A espada em cena própria, a brasa, o giro e as palavras (`cut()` troca as palavras, `set_kings()` acende o sulco) |
| `blade_word.gd` | Uma palavra da lâmina; com valor, cima e baixo mudam (sinal `turned`) |
| `blade_heat.gdshader` | A brasa e o sulco, por cima do aço |
| `title_smoke.gdshader`, `title_letters.gdshader` | Fumaça do fundo e metal do título |

## Falta

1. Reescrever `ui/screens/main_menu.gd` (ainda é o antigo) para montar as camadas: fumaça, título, herói, sombra de baixo, espada, brasas no ar, texto da opção e teclas embaixo à direita. Páginas e textos: copiar de `lamina.html`. Manter os sinais que `main.gd` usa: `continued`, `new_game`, `class_wanted`, `body_wanted`, `quit_wanted`. Textos novos em `ui/text.csv`.
2. Novo jogo segue como hoje: classe, aparência e só então a pergunta de apagar.
3. Opções usam `Settings`, como `ui/menus/pause_menu.gd`.
4. `ui/screens/screen_stack.gd`, `_step`: com uma `BladeWord` que tem valor, cima e baixo do analógico chamam `turn()`.
5. Ao voltar de outra tela, as palavras são refeitas: zerar `last_focus` em `returned()`, para a pilha não usar um nó apagado.
6. `_begin` em `main.gd` esconde o menu antes de escurecer: manter o menu à vista, sem cliques, até o escuro, para não piscar o campo.
7. Ideia para poupar a placa: `get_tree().root.disable_3d` ligado só enquanto este menu está à vista (o campo fica escondido atrás).
8. `tests/test_volume.gd` procura um `VolumeOption` no menu principal: trocar por um teste do Som na lâmina, sem tirar a cobertura. `tools/title_look.gd` e `tools/polish_look.gd` usam `main_menu._new`.
9. Ver as oito classes, com elmo, chapéu e asas; só Guerreiro, Ninja e Mago dos Corvos foram vistos, e só no esboço.
10. Testar teclado, mouse e controle, medir o FPS e mostrar ao dono em imagem ou vídeo.

A pasta `rpg-acao-menu` já tem o projeto inteiro. Falta importar duas vezes antes de abrir; se houver uma `.godot` nela, é uma cópia cortada no meio: apague só essa pasta antes de importar.
