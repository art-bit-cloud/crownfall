# Jogar online com os amigos

Pedido do dono em 30/12/2026. Branch `online`. Até cinco pessoas, só amigos. A partida roda em um servidor (a VPS do dono); ninguém fala direto com o computador do outro.

## Etapas

| Etapa | O que é | Situação |
|---|---|---|
| 1 | Entrar com nick, ver e ouvir os outros andando, esquivando e sacando a arma no lobby | Pronta no mesmo PC; falta o dono experimentar |
| 2 | O mesmo pela VPS | **No ar desde 30/12/2026**, com o ok do dono: dois jogadores automáticos se viram pela internet, a partir do PC dele. Falta testar com um amigo, em outra casa: ele precisa do `.exe` desta branch |
| 3 | Launcher: confere a versão, baixa a nova e abre o jogo | Não começado. **Baixa do GitHub**, decisão do dono em 30/12/2026, pela página de versões (até 2 GB por arquivo). Pedir o ok dele antes de publicar lá. O endereço da VPS não vai nos arquivos públicos |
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

## Servidor na VPS

Ubuntu 24.04, x86_64. **Nunca escreva aqui o endereço da VPS nem senha: o repositório é público.** Instalar, atualizar ou remover exige o ok do dono.

1. `powershell -ExecutionPolicy Bypass -File tools/build_server.ps1` cria `build/servidor` com `crownfall_servidor.pck` (uns 38 MB, sem imagens nem sons) e `install.sh`. Leva de 2 a 6 minutos e não precisa de modelos de exportação: na VPS, quem abre o pacote é o Godot oficial para Linux.
2. Copie: `scp -r build/servidor root@ENDERECO:/root/crownfall`
3. Instale ou atualize: `ssh root@ENDERECO "bash /root/crownfall/install.sh"`. Ele baixa o Godot oficial, confere a assinatura, cria o serviço `crownfall` (volta sozinho se cair ou se a VPS reiniciar) e guarda o pacote anterior.
4. Se a hospedagem tiver firewall no painel, libere 24565 **UDP** lá.
5. Teste daqui: `ADDRESS=ENDERECO tools/net_try.sh 12`

- Ver o que ele diz: `journalctl -u crownfall -n 50`. Parar: `systemctl stop crownfall`. Tirar tudo: `bash install.sh remove`.
- Voltar à versão anterior: copie `/opt/crownfall/anterior.pck` por cima de `crownfall_servidor.pck` e rode `systemctl restart crownfall`.
- O serviço roda em usuário próprio, sem acesso ao resto da VPS, com limite de 1 GB e de um núcleo. Medido no Windows, sem ninguém na partida: 157 MB e uns 5% de um núcleo.
- Medido na VPS com dois jogadores no lobby: 130 MB e uns 2% de um núcleo; atraso de 7 ms do PC do dono.
- **A VPS tem outros serviços importantes do dono, em uso.** Não atualize pacotes, não reinicie a máquina e não toque em nada fora de `/opt/crownfall`. O instalador só chama o `apt` se faltar algo.
- Mudou `Net.VERSION`? Atualize a VPS e o jogo dos amigos juntos.

## Jogo para os amigos testarem

- `build/Crownfall_teste_online.zip` (1,3 GB, só no computador do dono): `Crownfall.exe` e um `LEIA-ME.txt` com o endereço. Por causa do endereço, **não ponha esse ZIP no GitHub**.
- Refazer: `godot_console --headless --path . --export-release Windows build/amigo/Crownfall.exe`, com os modelos de exportação instalados, e compactar a pasta `build/amigo`.
- O `.exe` abre em tela cheia. Para testar em janela pequena, ponha um `override.cfg` ao lado dele, com o mesmo conteúdo de `tools/net_try.sh`, e apague antes de compactar.
- Conferido em 30/12/2026: dois jogadores com o conteúdo do `.exe` se viram pela VPS, e o próprio arquivo abre no menu com "Jogar online".
