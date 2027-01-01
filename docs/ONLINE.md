# Jogar online com os amigos

Pedido do dono em 30/12/2026. Branch `online`. Até cinco pessoas, só amigos. A partida roda em um servidor (a VPS do dono); ninguém fala direto com o computador do outro.

## Etapas

| Etapa | O que é | Situação |
|---|---|---|
| 1 | Entrar com nick, ver e ouvir os outros andando, esquivando e sacando a arma no lobby | Pronta no mesmo PC; falta o dono experimentar |
| 2 | O mesmo pela VPS | **No ar desde 30/12/2026**, com o ok do dono: dois jogadores automáticos se viram pela internet, a partir do PC dele. Falta testar com um amigo, em outra casa: ele precisa do `.exe` desta branch |
| 3 | Launcher: confere a versão, baixa a nova e abre o jogo | **Pronto; versão 0.1 publicada em 30/12/2026 com o ok do dono e instalada do GitHub neste PC. Testada com um amigo em outro PC em 30/12/2026: os dois se viram no lobby pela VPS.** **Versão 0.2 (launcher 1.0.1, mesmo jogo) publicada em 30/12/2026 com o ok do dono. Não tem `.dat`: usa os blocos da 0.1.** Baixa do GitHub, decisão do dono em 30/12/2026, pela página de versões (até 2 GB por arquivo). Pedir o ok dele antes de publicar lá. O endereço da VPS não vai nos arquivos públicos |
| 4.1 | Combate em grupo: entrar juntos pelo portal, ver golpes, habilidades e poção um do outro ("Treino em grupo", ainda sem inimigos) | Feito e testado com dois jogadores automáticos no mesmo PC. Falta o dono jogar. Ainda não está na VPS nem no launcher |
| 4.2 | Os mesmos inimigos para todos, com vida e dano iguais, decididos no servidor | Feito e testado com dois bots no mesmo PC. Ainda não está na VPS nem no launcher. Ainda sem loot, XP e chefe |
| 4.3 | Um levanta o outro; derrota só com todos no chão | Feito e testado com dois bots no mesmo PC. Ainda não está na VPS nem no launcher |
| 4.4 | Loot e XP de cada um; depois, os chefes | A fazer |

## Como funciona

- `scripts/net.gd` (autoload `Net`): os dois lados. O servidor confere versão, nick, ficha e posição antes de repassar. Mudou o que é enviado? Suba `Net.VERSION`: versões diferentes não entram juntas.
- `scenes/net/server.tscn`: o servidor, sem imagem nem som. `scenes/net/company.gd`: mostra os outros e conta onde este herói está, 20 vezes por segundo. `scenes/net/guest_hero.gd`: o herói de outra pessoa, desenhado 0,12 s atrás para andar liso.
- `ui/screens/online_screen.gd`: nick (3 a 16 letras ou números, sem repetir na partida) e endereço. Os dois ficam guardados nas opções. Textos em `ui/net_text.csv`.
- Quem não tem partida salva escolhe a classe ao entrar. O herói e o progresso são os do próprio computador.
- Na partida, a pausa para só o seu herói, e o portal leva ao "Treino em grupo". A pausa de lá tem "Voltar ao lobby". Se o servidor cair, a pessoa volta ao lobby e continua sozinha. A caçada guardada de cada um não muda.

**Combate em grupo, a regra que vale para todas as partes:**

- Cada computador manda no próprio herói. O golpe de um amigo é refeito aqui só como imagem e som: não fere ninguém. Os buffs dele para o grupo chegam de verdade.
- Os inimigos são do servidor. `scenes/net/hunt_host.gd` tem o chão da caçada sem imagem, os bandos e um herói para cada pessoa que está lá; `ruled_enemy.gd` é o inimigo de sempre, que pensa e anda lá e conta o que faz.
- No computador de cada um, `horde.gd` recebe as notícias e `guest_enemy.gd` mostra o inimigo. **O golpe dele vale na tela de quem o recebe**, para a esquiva a tempo sempre contar. O golpe do jogador aparece na hora e o servidor tira a vida. As mensagens estão em `foe_news.gd`.
- Cada pessoa a mais deixa os inimigos 60% mais resistentes (`TOUGHNESS`) e permite mais um golpe leve ao mesmo tempo. Eles vão atrás de quem está mais perto e deixam em paz quem caiu.
- Quem cai fica no chão enquanto alguém estiver de pé na caçada. Um amigo a menos de 2,8 m por 2,5 s o levanta com metade da vida; se ele se afasta, o anel volta para trás. São os mesmos números do teste em dupla. Sem inimigos por perto, quem caiu levanta sozinho. O Último Toque da Sineira também levanta. Com todos no chão, ou sem ninguém para ajudar, todos voltam ao lobby e o bando recomeça.
- Não há mensagem nova na rede: `scenes/net/rescue.gd` conta em cada computador o que ele vê, e cada um só levanta o próprio herói. O anel é `fallen_mark.gd`; o aviso de quem caiu, `ui/hud/fallen_panel.gd`. Para ver o movimento de levantar: `tools/rise_look.gd`.
- Se todos saem, o bando some e espera.
- Medido no PC do dono, com o pacote que vai para a VPS e dois bots lutando: 215 MB de memória (pico 262) e cerca de 10% de um núcleo. Antes eram 130 a 157 MB. Falta medir na VPS.
- Partida de 2,5 minutos com dois bots (Guerreiro e Sineira) no mesmo PC: três bandos vencidos e o quarto em luta, quatro quedas cada um; vida igual nas duas telas em 45 de 45 comparações; inimigos a no máximo 0,64 m de diferença; 86 quadros por segundo no pior momento, 130 no comum.
- Para ver dois bots lutando em duas janelas: `tools/online_local.ps1 -Bots 120` (`-One` e `-Two` escolhem as classes, de 0 a 6). Sem `-Bots`, são duas janelas para jogar.
- Limites da 4.2: sem agarrão do zumbi; o Empalar do Guerreiro não ergue ninguém; o Rei Migalha é pulado; sem loot nem XP.
- Um golpe viaja como "feito": hora, código, direção e alcance (`Net.tell_deed`). Código: 0 em diante é o combo, 10 em diante as habilidades, mais 20 a segunda parte, 30 a poção. O servidor confere e aceita até 12 por segundo de cada um.
- Quem está a mais de 90 m, ou ainda no lobby, não aparece (`SIGHT`, em `company.gd`).
- A sincronia não pode depender do mapa: a caçada em anel deve dar lugar ao mundo da branch `caca-aos-reis`.
- `Net.VERSION` agora é 3: a VPS e o jogo publicado (0.2) ainda usam a 1. Atualize os dois juntos, com o ok do dono.
- A melhorar: alguns sons e o tremor da tela das habilidades de um amigo chegam com força total, mesmo de longe.

**Limites de agora:** não há senha: quem souber o endereço entra. O servidor não confere se o nível e os itens são verdadeiros. As duas coisas precisam ser resolvidas antes de abrir para desconhecidos.

## Experimentar no mesmo PC

- Jogando: `powershell -ExecutionPolicy Bypass -File tools/online_local.ps1`. Abre o servidor e duas janelas pequenas, com progresso separado do jogo de verdade. O endereço é `127.0.0.1`.
- Sozinho, com fotos: `tools/net_try.sh`. No treino, com todas as habilidades: `HUNT=1 ONE=2 TWO=6 tools/net_try.sh 9` (`ONE` e `TWO` são as classes, de 0 a 6). Testes: `test_net`, `test_hunt` e `test_rescue`.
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

## Contas (pedido do dono em 01/01/2027)

Nick de 1 a 16 letras, senha, foto de perfil e progresso guardados na conta. **Só neste PC por enquanto: nada na VPS nem publicado.**

- Feito: `server/accounts.py` (Python puro, sem instalar nada; SQLite; as portas e respostas estão no começo do arquivo) e o launcher 1.1.0: `Accounts.cs` (conversa com o servidor), `AccountPanel.cs` (telas), `PhotoPicker.cs` (foto), `FriendsPanel.cs` (amigos), `Window.xaml` (visual).
- A senha só fica no servidor embaralhada (scrypt). O launcher guarda uma ficha, cifrada pelo Windows, e nunca a senha. Sem certificado, o servidor só atende este computador.
- Não há email: quem perde a senha usa o código mostrado ao criar a conta. Perdeu os dois? No servidor: `accounts.py --folder=... --new-code=NICK`.
- Progresso: cada gravação diz de qual revisão partiu. Se outro PC gravou antes, o servidor recusa (409) e devolve a mais nova. Guarda as 10 anteriores. `GET /conta` traz um resumo do herói (`hero_of`: classe, nível, XP, ouro e Reis), que o launcher mostra no estandarte. A conta do XP está repetida em `Accounts.cs` (`Hero`): mudou `Formulas.xp_to_next`, `MAX_LEVEL` ou uma classe, mude lá também.
- O launcher abre o jogo com `CROWNFALL_CONTAS`, `CROWNFALL_CERT`, `CROWNFALL_FICHA` e `CROWNFALL_FOTO` no ambiente. O jogo lê em `scripts/account.gd`: testado por partes, falta ver com o jogo aberto (`tests/test_account.gd`, `tools/account_try.sh`).
- Endereço e SHA-256 do certificado: `launcher/contas.txt` (fora do Git), embutido ao compilar. Sem ele, o launcher só pede o nick, como antes. Atenção: quem baixar o `.exe` consegue achar o endereço nele.
- As novidades das versões anteriores vão em `past`, no `manifesto.json`; o empacotador leva sozinho.
- Testes: `python server/test_accounts.py 1/3` (e 2/3, 3/3, ao mesmo tempo), `launcher/build.ps1` e depois `launcher/test_accounts.ps1 -Python ...`. Fotos de cada tela: `--tela=Create --foto=x.png`.
- Fundo: `art/launcher/coroa_acorrentada.png`, encaixado por `launcher/make_background.ps1`. Esboços de layout em `docs/estudos/launcher/`; o escolhido foi o do estandarte.
- Amigos: aba "Amigos" no pergaminho do launcher (`FriendsPanel.cs`): chama pelo nick, a pessoa aceita ou recusa, e a lista mostra foto, nível, classe e Jogando, No launcher ou Fora. Até 50 por conta. O launcher pergunta a cada 30 segundos, e isso conta como "no launcher"; o jogo avisa `POST /presenca` a cada 45 (`account.gd`); quem fica 100 segundos calado aparece fora. Só amigo, ou quem recebeu o pedido, vê a foto. O ouro não aparece para os outros.
- **Testes do jogo em 01/01, um Godot por vez:** passaram `account` (11, com o aviso de "jogando"), `rescue` (5) e `hunt` (7). **`net`: 5 de 9 falham, a corrigir primeiro:** (a) `test_only_good_sheets`: a ficha de toda classe volta de `Net.clean_sheet` diferente do que entrou, desde a junção com o `main`; causa ainda não achada; (b) `test_the_launcher_hands_over_the_nick`: o teste ainda diz que o nick "a" não serve, mas uma letra agora vale: provavelmente é só mudar o teste; (c) `test_who_does_not_fit_hears_why`: recebe `NET_NICK_TAKEN`; (d) `test_two_people_meet_and_part` e `test_the_game_in_a_match`: os dois não se veem; talvez seja a mesma causa de (a). `main_scene` foi interrompido pela pausa: repetir. Depois: `square`, `market`, `classes`, `tools/account_try.sh` (conta com o jogo aberto) e `HUNT=1 tools/net_try.sh` com bots. Use `--fixed-fps 60`.
- **Falta:** o que está acima; entrar na partida do amigo pelo launcher; a partida conferir a ficha, para ninguém usar o nick de outro; instalar na VPS, com certificado e cópia de segurança do `contas.db`, só com o ok do dono.

## Jogo para os amigos testarem

- `build/Crownfall_teste_online.zip` (1,3 GB, só no computador do dono): `Crownfall.exe` e um `LEIA-ME.txt` com o endereço. Por causa do endereço, **não ponha esse ZIP no GitHub**.
- Refazer: `godot_console --headless --path . --export-release Windows build/amigo/Crownfall.exe`, com os modelos de exportação instalados, e compactar a pasta `build/amigo`.
- O `.exe` abre em tela cheia. Para testar em janela pequena, ponha um `override.cfg` ao lado dele, com o mesmo conteúdo de `tools/net_try.sh`, e apague antes de compactar.
- Conferido em 30/12/2026: dois jogadores com o conteúdo do `.exe` se viram pela VPS, e o próprio arquivo abre no menu com "Jogar online".

## Launcher e versões

- `launcher/`: programa pequeno do Windows (1,3 MB, C# com o compilador que já vem no Windows; nada para o amigo instalar). `launcher/build.ps1` compila em `build/launcher/` e roda 33 conferências.
- O jogo é cortado em blocos de cerca de 1 MB conforme o conteúdo. Cada versão publicada leva `manifesto.json` (lista dos blocos, com SHA-256), `crownfall-<versão>.dat` (só os blocos novos) e `CrownfallLauncher.exe`. Medido entre duas versões de verdade: 1,2 GB na primeira vez, 9 MB na atualização.
- O jogo fica em `%LOCALAPPDATA%\Crownfall`, ou onde a pessoa escolher (1.0.1): "Escolher a pasta" antes de instalar, "Mudar de pasta" depois. A mudança copia, confere e só então apaga o antigo, sem baixar nada. O lugar escolhido fica em `pasta.txt`, na pasta padrão; se o disco sumir, o launcher avisa e volta à padrão. Download interrompido continua de onde parou; o arquivo novo só entra no lugar do antigo depois de conferido; sem internet, abre a versão instalada; "Reparar o jogo" confere tudo; se a atualização falha, "Jogar sem atualizar" abre a versão instalada; o launcher também se atualiza.
- O nick vai para o jogo por `-- "--nick=Nome"` e fica em `user://options.cfg`. O endereço da partida continua sendo digitado no jogo: não está em nenhum arquivo público.
- Preparar uma versão: `tools/build_version.ps1 -Version 0.2 -Notes notas.txt -Last build\versoes\0.1\manifesto.json`. Não publica nada. As notas (até quatro linhas) aparecem na janela.
- **Guardar o `manifesto.json` de cada versão publicada** (ou baixar o último da página de versões): sem ele, a seguinte obriga a baixar tudo. Nunca apagar uma versão antiga do GitHub: as novas usam blocos dela.
- Publicar, só com o ok do dono: criar a versão `v<versão>` no GitHub com os três arquivos, marcada como a mais recente (não como pré-lançamento). A etiqueta tem de ser `v` mais o número.
- Mudou o launcher: suba os três lugares de `1.0.1.0` (`Launcher.cs`, duas vezes, e `app.manifest`), senão os amigos não recebem o novo. Mudou a conversa de rede: suba `Net.VERSION` e atualize a VPS junto (com ok).
- Testar sem publicar: `launcher/try_server.ps1 -Latest 0.1` e abrir o launcher com `--fonte=http://localhost:24598 --pasta=<pasta de teste>`. `--foto=x.png` fotografa sem mostrar a janela.
- Sem assinatura digital (é paga), o Windows pode mostrar "O Windows protegeu o computador" na primeira vez: "Mais informações", "Executar assim mesmo".
