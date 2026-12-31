# Missão secundária dos magos da fumaça (branch `missao-dos-magos`)

Ver: `godot --path . --windowed --resolution 960x540 -- --mundo --magos` (a primeira batalha já é a dos magos).

1. **Oferta:** ajude os magos numa batalha. Um fica para trás e oferece; G aceita. Quem vai embora recebe a oferta de novo na próxima luta vencida com eles.
2. **A erva:** três maços, cada um com guardas. G pega, depois de vencer os guardas.
3. **A brasa roubada:** o Ciclope luta contra os magos; vencido, solta a brasa.
4. **A última tragada:** G começa a roda; ondas de inimigos. Dentro da fumaça não enxergam o herói. Se os magos caem, a roda recomeça depois que os inimigos forem vencidos.
5. **Prêmios, só de aparência:** chapéu (sete classes, põe e tira) e arma-baseado (uma por classe), no inventário.

## Onde está

- Regra e progresso salvo: `scripts/mage_errand.gd`. No mundo: `scenes/areas/world/mage_errands.gd` (lugares no começo do arquivo).
- **Desligar o tema da arma:** `MageErrand.GIVES_JOINT = false`. A missão continua e dá só o chapéu.
- Testes: `tests/test_mage_errand.gd`. Fotos: `sh tools/film.sh -- errand_film <nome> offer herb coal circle bag --mundo --film` (uma ou duas partes por vez).

- **Aparência:** a arma-baseado é uma skin por classe (`<classe>_joint` em `scripts/gear/gear_skin.gd`). Fica fora da lista do inventário até ser ganha. O chapéu aparece no fim da fila das asas, também só depois de ganho.
- **Chapéu (pedido do dono, 31/12):** o capacete fica embaixo dele. O que atravessaria a aba (chifres, cabelo) não é desenhado: `scenes/components/hat_cut.gd`. A altura sobre cada capacete fica em `rooms`, em `data/gear/mage_hat.tres`; capacete novo entra lá. Fotos: `sh tools/film.sh -- hat_look <nome>`.
- **Preparação da placa de vídeo:** magos, Ciclope, pedra, fumaça, brasa e erva passam por `scenes/areas/rehearsal.gd` antes de o jogo aparecer. Efeito novo da missão entra em `_show_smoke`.
- **Versão para amigos:** modelo de exportação `Missao dos magos` (recurso `mages_test`): abre direto na missão, não salva nada e usa pasta própria. Gerar com janela, sem `--headless`. O zip fica só no PC do dono.

## Ao juntar com outras branches

- `ouro-e-missoes` e `niveis`: conflito em `expedition.gd` e `main.gd`. Os maços já evitam os bandos e as fogueiras delas; a batalha e a roda ainda precisam ser conferidas.

## Travadas (31/12)

Um amigo do dono jogou a primeira versão e ela parou no começo. Causa medida, com o programa antigo rodando como num PC que nunca o abriu: a placa preparava cada imagem nova no meio da partida.

Medido com a missão inteira jogada por um robô, 4 núcleos, sem nada guardado pela placa, um programa por vez. Paradas acima de 50 ms, soma e a pior:

| Parte | Antes | Depois |
|---|---|---|
| Chegada | 2,7 s (2,1 s) | nenhuma |
| Batalha dos magos | 4,2 s (1,7 s) | 0,14 s |
| A erva | 2,3 s (1,8 s) | 0,11 s |
| A brasa | 2,3 s (2,0 s) | 0,15 s |
| A roda | 1,6 s (1,5 s) | 0,11 s |
| Abrir o inventário | 0,49 s | 0,48 s |

A primeira abertura passou de 37 para 59 s, com o aviso na tela. Medido de novo com o dragão e os animais: nenhuma parada na chegada, 0,58 s nas outras quatro partes juntas, 0,17 s no inventário, 58 s para abrir. Zip: `build/Crownfall_Magos_teste2.zip`, só no PC do dono. Falta um PC fraco de verdade.
