# Crownfall: guia para o Claude

RPG de ação 3D para PC (Windows), em Godot 4.8 com GDScript. Terceira pessoa, fantasia sombria. O ciclo é: matar, coletar, equipar, ficar mais forte, repetir.

Quem pede pode não saber programar nem usar Git. Fale português do Brasil, em frases curtas e sem termo técnico. Faça você a instalação, os comandos e o Git, e mostre o resultado em imagem ou vídeo do jogo rodando.

## Passagem entre contas: faça sempre, sem ninguém pedir

Este projeto é continuado por contas diferentes do Claude, que não enxergam a conversa nem a memória uma da outra. O recado passa por esta pasta e pelo GitHub. O limite de uso pode acabar no meio, então salve por etapa, não só no fim.

**Ao começar:**
1. Leia `PASSAGEM.md` e veja `git status`, `git branch -vv` e `git worktree list`.
2. Se houver `origin`, rode `git fetch` e traga o que falta só por avanço direto (`git merge --ff-only`). Se houver mudança dos dois lados, não force: junte com cuidado.
3. Se houver mudança sem commit que não é sua, outro Claude pode estar trabalhando. Não mexa nela: pergunte.
4. Diga em poucas linhas onde o projeto parou.

**Obrigatório, por ordem do dono:** todo pedido e toda decisão dele sobre o jogo entram em `PASSAGEM.md` na mesma hora, com commit, antes de começar o trabalho. Todo avanço também. Quem recebe só o link do projeto tem de conseguir continuar. Escreva o pedido com clareza, sem copiar conversa.

**Obrigatório, por ordem do dono: analise antes de mexer.** Veja o que outro Claude já fez no assunto: `PASSAGEM.md`, os commits (`git log --all --oneline -- <pasta>`) e as branches. Não refaça o que está pronto, não misture dois trabalhos e não sobrescreva o do outro. Se já existe uma branch do assunto, continue nela; assunto novo, branch nova a partir do `main`, em pasta própria (`git worktree add`). Na dúvida sobre qual versão vale, pergunte.

**A cada etapa pronta, e antes de um trabalho longo:**
1. Faça commit na branch do trabalho, mesmo incompleto (comece a mensagem com `WIP`).
2. Atualize `PASSAGEM.md`: "Agora", a situação do pedido e uma linha no histórico. Sempre no `main`, em commit próprio, mudando só as suas linhas.
3. Envie com `git push origin <branch>` e `git push origin main`. Nunca use `--force`.

**Obrigatório, por ordem do dono: quando ele avisar que vai pausar, ou apressar por isso.** Vale para toda conversa sobre o Crownfall. Responda primeiro: "Preciso conferir tudo que é possível interromper sem corromper nada." Depois:
1. Veja o que está rodando ou pela metade e separe em dois grupos: o que dá para parar já e o que tem de terminar (importação do Godot, geração do `.exe`, gravação de arquivo, commit, envio ao GitHub, junção de branches).
2. Pare só o que você mesmo começou e que não estraga nada. Não comece nada novo.
3. Diga ao dono, em poucas linhas, o que parou, o que ele precisa esperar e por quê.
4. Assim que o obrigatório terminar, salve: commit (`WIP` se estiver incompleto), `PASSAGEM.md` e envio ao GitHub. Só então diga que pode pausar.

Só um Claude mexe em cada branch por vez. Não ponha no projeto senhas, chaves, email, caminhos com nome de usuário nem assuntos pessoais: o repositório é público. Decisão sobre o gosto do dono vai em "Gosto e decisões do dono", aqui embaixo.

## Primeira vez num computador novo

1. Instale Git, Git LFS e Godot **4.8 estável, versão padrão (sem .NET)**. No Windows, tente `winget install Git.Git GitHub.GitLFS GodotEngine.GodotEngine`. Confira a versão com `godot --version`.
2. Clone com Git, nunca pelo botão "Download ZIP": modelos, imagens e sons ficam no Git LFS. Rode `git lfs install` antes e `git lfs pull` depois. São cerca de 3 GB só no `main`, e o dobro disso em disco. Se um `.glb` ou `.png` abrir como texto começando com `version https://git-lfs`, falta o `git lfs pull`.
3. Importe **duas vezes**: `godot --headless --path . --import`. Na primeira aparecem alguns erros (tema e fonte ainda não importados), e isso é normal; na segunda não pode aparecer nenhum. A primeira demora vários minutos. Se só o `.import` do `mausoleum_Color` mudar sozinho no Git, descarte essa mudança.
4. Jogue: `godot --path . --windowed --resolution 960x540`

## Onde está cada coisa

- `docs/GDD.md`: a ficha completa, com números, mapa, classes e decisões. Leia só a seção da tarefa. Se outro texto divergir em um número, vale o GDD.
- `docs/HISTORIA.md`: história e ordem dos acontecimentos. Na história, vale ele. O lobby se chama **Sky Lobby** (antes, Céu Cativo).
- `docs/PROMPT.md`: visão e regras do projeto. `docs/CLASSES.md`: classes. `docs/BIBLIOTECA_TRIPO.md`: como trazer movimentos do Tripo. `docs/estudos/`: pesquisa de apoio.
- `scenes/` (cena e script juntos), `scripts/` (regras sem cena), `data/` (ataques, itens, inimigos), `ui/`, `tests/`, `tools/` (filmar, medir, montar mapas), `art/` (scripts do Blender e modelos de origem).
- `.claude/skills/`: comece por `rpg-combate-impacto-vfx`, `rpg-loot-progressao-interface` e `rpg-mapa-luz-desempenho`. As outras são guias gerais de Godot e de jogos.
- `assets/LICENCAS.csv`: origem de cada arquivo. `docs/ANTES_DE_PUBLICAR.md`: o que conferir antes de abrir ou vender.

## Testar e gerar o .exe

**Obrigatório, por ordem do dono: abra o jogo em janela pequena.** Tela cheia só se for necessário, quando o teste não dá para fazer em janela (por exemplo, testar a própria tela cheia). Vale para toda conversa e todo teste, foto, vídeo, sala de teste, ferramenta e `.exe`. O projeto abre em tela cheia sozinho, então passe sempre `--windowed --resolution 960x540`, antes do ` -- `. Se precisar de imagem maior (vídeo final, medição), ponha a janela fora da tela: `--windowed --position 6000,200 --resolution 1920x1080`. Esta regra vence o "Usage" escrito nas ferramentas e qualquer outro comando de exemplo. Sem imagem, use `--headless`. **Atenção, medido em 30/12:** com `-s`, o Godot ignorou `--windowed`, `--resolution` e `--position` e abriu 1920x1080 em tela cheia. O que funciona é um `override.cfg` na raiz do projeto, criado antes de abrir e apagado depois, com `[display]`, `window/size/mode=0`, `window/size/window_width_override=960`, `window/size/window_height_override=540` e `window/size/no_focus=true`. Exemplo pronto: `tools/net_try.sh`, na branch `online`.

- Um grupo de testes: `godot --headless --fixed-fps 60 --path . -s res://tests/run.gd -- skills` (`skills` escolhe os arquivos com essa palavra no nome).
- Todos: o mesmo comando sem `-- skills`. Leva 10 minutos ou mais; rode em segundo plano. Sem `--fixed-fps 60`, os testes do pátio parecem travados.
- Aponte `APPDATA` para uma pasta temporária antes de testar ou filmar, para não mexer no progresso de quem joga.
- Só passou se terminar com `0 failed` e sem `SCRIPT ERROR`.
- Gerar: `tools/build.ps1` testa e cria `build/Crownfall.exe`. Precisa dos modelos de exportação do Godot 4.8 (`tools/install_export_templates.ps1`).
- **Gere o `.exe` sempre com janela, nunca com `--headless`** (o `build.ps1` já faz isso): sem janela, os shaders não vão prontos e o jogo trava por segundos em PC que nunca o abriu.
- Travadas: abra o `.exe` com `-- --medir`. Cada quadro lento vai para `travadas.txt`, na pasta de progresso do jogo. Inimigo, golpe ou efeito novo entra em `scenes/areas/rehearsal.gd`, para a placa preparar a imagem atrás da cortina. Para medir como PC novo, use um `.exe` com outro nome: a placa guarda o que preparou pelo nome do programa.
- Salas de teste do `.exe`, depois de ` -- `: `--lab` (classes), `--chefes` (Bispo F5, Duelista F6, classe F7, segunda fase F2, recomeçar F4), `--group` (buffs em grupo), `--bench` (desempenho).

## Controles

WASD anda, mouse olha, botão esquerdo ataca, Q/E/F/R habilidades (R é a suprema), Espaço esquiva, 1 poção, G interage, V equipa, C trava a mira, Tab inventário, M mapa grande, P câmera de fotos (comprada no mercador; seta para cima no controle), Esc pausa. As setas trocam arma (direita), amuleto (esquerda) e frasco (baixo). No controle, como no Elden Ring: LT seguro com X, Y, B ou A solta as habilidades (A é a suprema), as setas fazem o mesmo que no teclado, RB ataca, B esquiva, X bebe, Y interage, A equipa, LB com as setas dos lados é o zoom, e LB com a seta para baixo abre o mapa grande. A tela mostra os nomes do Xbox ou do PlayStation. Texto novo que cita tecla usa `Settings.prompt` ou `Settings.with_prompts`, nunca letra fixa.

## O que já está no `main`

Tela inicial e o começo da Caça aos Reis: Midland, campo aberto com tutorial, Capataz das Correntes no portão, salões do castelo, sala do trono e primeiro Rei, cena da Coroa e dos corvos. Sky Lobby (antes O Céu Cativo; o Pátio da Coroa ficou guardado e abre com `-- --square=court`), com ferreiro e mercador. O portal leva ao mundo aberto: minimapa, dois bandos, baú, animais e batalhas espontâneas com magos, Ciclope e o Dragão das Cinzas (`-- --mundo --dragao` ou `tools/jogar_dragao.ps1`), que a câmera acompanha no ar e as habilidades de longe acertam. A caçada em anel com o Rei Migalha ficou guardada e abre com `-- --anel`. Skins, loot, inventário, nível, save. Oito classes: Guerreiro, Lutador, Ninja, Ceifador, Necromante, Algoz, Sineira (curandeira) e Mago dos Corvos (magia negra e do céu; ver com `tools/film.sh -- crow_film`). Combate em grupo (Brecha e buffs), poção animada, habilidades que emendam, golpes com peso, zoom do jogador, inventário com o herói girando, zumbis, Minotauros e esqueletos que aparam e variam golpes. A Duelista, com o mapa aberto já aprovado, existe só na arena de teste (`--chefes`): falta escolher o lugar dela na caçada e o prêmio.

Menu na lâmina, a tela inicial (`docs/estudos/menu/LEIA.md`; ver com `tools/jogar_menu.ps1`): as opções gravadas na espada, o herói da partida atrás, ruínas na névoa e uma coroa acesa por Rei derrotado.

Segredos do mundo aberto (ver com `tools/jogar_segredos.ps1`): cinco por saída, sem marca no mapa, com corvos, fumaça ou sangue como sinal; levam a túmulo com duelo, sino amaldiçoado, Carniceiro que rouba ouro, baú ou emboscada.

Fortaleza do vale (ver com `tools/jogar_fortaleza.ps1`): um forte tomado que o herói liberta em três lutas, a última contra o Capitão; livre, vira lugar de descanso e de viagem, também pelo portal do Sky Lobby.

Itens do Guerreiro (`docs/ITENS.md`): elmo, peitoral e manoplas separados, que aparecem no herói, dois amuletos, quatro raridades e efeitos próprios. Trinta níveis, barra de XP e oito fogueiras no mundo aberto: descansar nelas abre os pontos, e quem cai levanta na última. O progresso antigo é convertido, com cópia em `hero.v2.json`.

Seis armaduras novas, uma por classe (menos o Guerreiro), como aparência a mais no inventário; a da Ninja é o visual padrão dela e a antiga virou opção (`docs/ESBOCOS.md`; ver com `tools/film.sh -- new_bodies <classe>`).

Cavaleiro de Prata, aparência a mais do Guerreiro, livre desde o começo (`art/silver_knight.py`; ver com `BIG=1 tools/small.sh -s res://tools/play.gd -- new_bodies warrior_silver`): penacho, casaca e ombreiras com movimento próprio. A mão esquerda do Guerreiro fica presa ao cabo (`scenes/components/hilt_hand.gd`): espada nova com cabo comprido diz até onde ele vai em `GearMount.hilt`.

Vulto, aparência a mais do Algoz, livre desde o começo (`scenes/components/living_shadow.gd`; ver com `tools/film.sh -- new_bodies algoz_wraith`): o corpo inteiro é sombra viva, com fumaça negra e olhos acesos. Outra aparência de sombra entra em `GearSkin.SHADOWS`.

Asas com poder: cada par dá um bônus (Anjo Caído, dano; Esqueléticas, defesa; Cristal, habilidades mais rápidas) e, acertando golpes, desperta por 8 segundos, com plumas de luz e bônus em dobro (ver com `tools/film.sh -- wings_look <nome>` e, na luta, `tools/film.sh -- wings_fight warrior --mundo --film`).

Visual novo do mundo aberto (`docs/VISUAL_MUNDO.md`, seção 9): relevo, vegetação, chão, luz, clima com névoa e nuvens, e mundo vivo: um vento só, trilha na grama, pegadas, respingos, corvos que fogem, panos e fumaça distante (`scenes/areas/world/world_life.gd`). Fotos e medidas sempre iguais com `tools/world_baseline.sh`.

Cor do jogo, "Ferro e Musgo" (`docs/VISUAL_MUNDO.md`, seção 10; ver com `tools/jogar_cor.ps1`): fria e prateada, com sete perfis (dia, noite, interior, masmorra, tempestade, terra amaldiçoada, chefe) que trocam devagar. Lugar novo escolhe o seu com `Grade.mark`. Sky Lobby e circo têm cor própria.

Minimapa em relevo que gira com a câmera, com a rota dourada até a missão, e mapa grande. Clima do mundo aberto: limpo, névoa, chuva e tempestade, só visual e som (ver com `-- --mundo --tempo=chuva`).

Campanha continuada (`docs/CAMPANHA.md`; ver com `tools/small.sh -s res://tools/play.gd -- campaign_look --film`): o nível do mundo sobe com o do herói até o 30 (`scripts/world_level.gd`), o ouro tem uso até o fim (forja, ferreiro que atualiza peça antiga, Relíquia lacrada no mercador), capítulo e objetivo ficam na tela, e Continuar volta à última fogueira.

Capítulo II da campanha (`docs/CAMPANHA.md`, seção 9; ver com `tools/jogar_capitulo2.ps1 -Parte igreja`, `inquisidor`, `catacumbas` ou `sinos`): igreja invadida, Inquisidor que persegue, catacumbas e sinos entre os contratos do Bispo.

Inimigos do vale (`docs/INIMIGOS.md`; lutar com `tools/jogar_inimigos.ps1`): Zumbi soldado, Inquisidor, Penitente (cera quente; habilidade apaga as velas), Cepo (raiz em linha) e Besteira (atira e recua), cada área com a sua gente. Corpo novo entra em `art/valley.py`.

A Fratura da Coroa (`docs/FRATURA.md`; ver com `tools/jogar_fratura.ps1 -Estagio 5`, F8 abre o painel): o céu do mundo aberto racha em ouro a cada Rei derrotado, em oito estágios, com um evento de 11 segundos por Rei. Faltam os quatro sons próprios; hoje tocam substitutos.

Ouro e missões (ver com `tools/jogar_bispo.ps1`): forja, mercador e quadro no Sky Lobby; onze bandos que voltam depois de 5 minutos; quatro contratos, sem espera entre eles, que levam à luta contra o Bispo de Cera.

Missão dos magos da fumaça no mundo aberto (`docs/MISSAO_DOS_MAGOS.md`; ver com `-- --mundo --magos`), com chapéu e arma como prêmio de aparência, e a preparação das imagens atrás da cortina, que tirou as travadas em PC novo.

Corpo do Guerreiro na luta (fim do `docs/GDD.md`): pés que pisam na ladeira, passo de lado e para trás com a mira travada, apanhar de frente e de costas, queda para trás e golpe que perde velocidade aos poucos. Só ele tem; ligado na ficha da classe (`plants_feet`, `strafe_path`, `hurt_path`, `carries_blows`). Os movimentos vêm do Meshy, por `art/meshy/`.
Câmera de fotos (ver com `tools/small.sh -s res://tools/play.gd -- photo_look --turma`): comprada no mercador por 150 de ouro, em primeira pessoa; chama a turma das outras classes, 32 poses, selfie, e a foto vai para Imagens/Crownfall.

Bobo Coroado, o Rei do circo (`docs/REI_DO_CIRCO.md`; ver com `tools/jogar_circo_no_jogo.ps1 -Novo`, ou só a luta com `tools/jogar_circo.ps1 -Luta`): depois do Bispo de Cera, o portal do Sky Lobby leva ao circo, com rua, bonecos que acordam quando o herói vira as costas, tenda e luta em duas partes com o terceiro Rei. Dá a máscara, as adagas e a terceira parte da Coroa.

## O que está em andamento

Cada item fica numa branch e **só entra no `main` depois que quem decide pelo jogo vir e aprovar**.

| Branch | O que tem | O que falta |
|---|---|---|
| `teste-dupla` | Dois jogadores no mesmo PC, uma tela só, um no controle e outro no teclado | Jogar. É só teste: não juntar ao `main` sem pedido |
| `vharog` | Chefe Vharog, Senhor do Pântano, em arena própria; pântano aprovado | Trazer o `main` (base antiga); escolher lugar, prêmio, vida e dano |
| `cutscene-abertura` | Primeira versão da abertura do jogo | Pausada. Falta opinião e voz. Base antiga |

Uma por vez: traga o `main` para a branch, resolva, rode todos os testes e só então junte. Crie antes uma tag `antes-de-...`.

Ao juntar: `project.godot` das branches pode trocar a pasta de save ou a cena inicial, e as antigas têm teclas antigas. Mantenha o do `main` nesses pontos.

Também falta: jogar para sentir a dificuldade, principalmente dos inimigos novos; medir em um PC mais fraco; seção 17 do GDD.

## Gosto e decisões do dono

- Visual primeiro: fantasia sombria no estilo Cabal, armadura negra com dourado, capa vermelha. Pegue a sensação, nunca nomes ou arte de outros jogos.
- Sem contorno preto nos personagens: era aprovado, e em 30/12 o dono mandou tirar.
- Nada de filtro de desenho ou de pintura por cima da tela: foi reprovado com força. O visual melhora no material de cada coisa (aço, ouro, couro, pano, pele, osso, pedra).
- Personagem novo ganha material em `scenes/components/character_paint.gd`: uma linha com o começo do nome da imagem de cor. Sem a linha, fica com o material simples do modelo, como o Ceifador, de propósito.
- Golpe com peso e transição suave: quadril primeiro, depois tronco e mãos, arma por último, volta lenta. Nada duro ou travado. Braços caídos perto do corpo, não abertos.
- Habilidade tem de ter ideia própria, "nada de giradinha e stunadinha".
- Só câmera em terceira pessoa. Duas exceções: aprovada em 30/12, no lobby, rolar a roda além do zoom máximo abre a visão de cima, com clique para andar. Aprovada em 31/12, a câmera de fotos do mercador, em primeira pessoa. Habilidades em Q, E, F e R, como no LoL.
- Inimigos espertos, que aparam e variam golpes. O combate fácil demais foi reprovado.
- Já aprovado, não mexer sem pedido: andar, correr e guarda do Guerreiro; Ceifador; kit do Necromante; Dança das Lâminas da Ninja; Escudo, Força e Escudo de sombras; luz e cor da caçada; luz de recorte dos personagens; material das classes, dos inimigos e dos chefes; luz da coleta (XP, itens, ouro e cura); brilho do item no chão (símbolo, feixe e item flutuando); chão que se rasga na chegada dos inimigos; lobby; relevo do campo aberto; mundo aberto (visual e mapa); relevo, vegetação, chão, estradas, iluminação, clima e mundo vivo novos do mundo aberto; a cor Ferro e Musgo (escolhida entre três em 01/01/2027); as seis armaduras novas das classes; a Fratura da Coroa (os oito estágios e o evento); fotos em grupo, selfie e poses da câmera; o circo e a luta com o Bobo Coroado, o Rei do circo; as três asas, com o brilho e o despertar (plumas de luz lisa, sem riscos finos, que ele achou feios); o visual da tela da fogueira (`docs/estudos/fogueira_proposta.png`); o menu na lâmina (tela inicial); o Cavaleiro de Prata; o Vulto do Algoz; Zumbi soldado, Inquisidor, Penitente, Cepo e Besteira; o capítulo II.
- Nível, aprovado em 31/12: sobe só na fogueira, com 3 melhorias por nível em Vida, Força, Magia e Status (perks em 10, 20, 30 e 40). Mana só em Ninja, Ceifador, Necromante, Sineira e Mago dos Corvos; Guerreiro, Lutador e Algoz não usam, e a barra deles fica preta. Números na linha da fogueira, em `PASSAGEM.md`. Ainda não está no jogo.
- Interface de jogo de PC, não de celular: painel baixo e escuro, fino, sem placas douradas, brilho nem botões grandes. Em 31/12/2026 o dono pediu controle e HUD "2000%" inspirados no Elden Ring e mandou juntar: barras em cima à esquerda, cruz embaixo à esquerda. Substituiu o HUD sóbrio de 30/12.
- Asas encostadas nas costas: asa afastada do corpo o irrita. Mão sempre fechada no cabo da arma.
- Nenhum item atravessa outro: manta, capa, pele, ombreira, cabelo, elmo, arma e asas. Peça que troca entra no lugar da antiga, nunca por cima. Olhe de frente, de costas e de lado, parado e em movimento, antes de mostrar; se atravessa, não está pronto.
- Cenário: chega de pilares e colunas.
- Nada de reescrever do zero quando o pedido é um ajuste. Não mostre como pronto o que não foi visto rodando.

## Modelos e movimentos

Os modelos vieram do Tripo AI (pago por créditos) e o Blender só limpa, ajusta ao esqueleto e monta. Antes de gastar créditos ou qualquer dinheiro, diga a lista exata e espere o sim. Sem Tripo, dá para continuar todo o código, os mapas e os ajustes. O `main` tem tudo o que é preciso para jogar.
