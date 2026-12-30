# Jogar online com os amigos

Pedido do dono em 30/12/2026. Branch `online`. Até cinco pessoas, só amigos. A partida roda em um servidor (a VPS do dono); ninguém fala direto com o computador do outro.

## Etapas

| Etapa | O que é | Situação |
|---|---|---|
| 1 | Entrar com nick, ver e ouvir os outros andando, esquivando e sacando a arma no lobby | Pronta no mesmo PC; falta o dono experimentar |
| 2 | O mesmo pela VPS | **Pedir o ok do dono antes de instalar.** Falta gerar a versão de servidor para Linux e abrir a porta 24565 UDP |
| 3 | Launcher: confere a versão, baixa a nova e abre o jogo | Falta escolher de onde baixar (GitHub ou VPS) |
| 4 | Caçada em grupo: golpes, habilidades, inimigos, chefes e dano decididos no servidor; loot e XP de cada um | Aproveitar as regras de `teste-dupla` (alvo, levantar o outro, derrota só com todos caídos) |

## Como funciona

- `scripts/net.gd` (autoload `Net`): os dois lados. O servidor confere versão, nick, ficha e posição antes de repassar. Mudou o que é enviado? Suba `Net.VERSION`: versões diferentes não entram juntas.
- `scenes/net/server.tscn`: o servidor, sem imagem nem som. `scenes/net/company.gd`: mostra os outros e conta onde este herói está, 20 vezes por segundo. `scenes/net/guest_hero.gd`: o herói de outra pessoa, desenhado 0,12 s atrás para andar liso.
- `ui/screens/online_screen.gd`: nick (3 a 16 letras ou números, sem repetir na partida) e endereço. Os dois ficam guardados nas opções. Textos em `ui/net_text.csv`.
- Quem não tem partida salva escolhe a classe ao entrar. O herói e o progresso são os do próprio computador.
- Na partida, a pausa para só o seu herói, e o portal avisa que a caçada em grupo ainda está sendo feita. Se o servidor cair, a pessoa continua sozinha no lobby.

**Limites de agora:** não há senha: quem souber o endereço entra. O servidor não confere se o nível e os itens são verdadeiros. As duas coisas precisam ser resolvidas antes de abrir para desconhecidos.

## Experimentar no mesmo PC

- Jogando: `powershell -ExecutionPolicy Bypass -File tools/online_local.ps1`. Abre o servidor e duas janelas pequenas, com progresso separado do jogo de verdade. O endereço é `127.0.0.1`.
- Sozinho, com fotos: `tools/net_try.sh`. Testes: `test_net`.
- O projeto abre em tela cheia e **ignora `--windowed`**. Janela pequena só com `override.cfg`, que os dois scripts criam e apagam. O dono pediu janela pequena em todo teste.
