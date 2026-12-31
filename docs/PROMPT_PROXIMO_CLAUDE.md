# Prompt para o próximo Claude

Escrito em 31/12/2026, 02h10; dragão e ouro atualizados às 02h15. Copie tudo abaixo da linha e cole na conversa nova.

---

Você vai continuar o **Crownfall**, meu RPG de ação 3D em Godot 4.8. Outra conta do Claude trabalhou nele esta madrugada, em várias conversas ao mesmo tempo, e o limite dela está acabando. Você não vê aquelas conversas: tudo o que precisa está aqui, no `CLAUDE.md` e no `PASSAGEM.md`.

- **Projeto:** https://github.com/art-bit-cloud/crownfall
- **Neste computador:** a pasta principal é `A:\Jogos\rpg-acao-github` (`main`). Cada trabalho tem pasta e branch próprias; veja com `git worktree list`. Em outro computador, siga "Primeira vez num computador novo" do `CLAUDE.md`.

## Antes de qualquer coisa

1. Leia o `CLAUDE.md` e o `PASSAGEM.md` do `main`. Se algo divergir deste texto, vale o mais recente entre o `PASSAGEM.md` e o Git.
2. Rode `git fetch`, `git worktree list`, `git log origin/main -15 --oneline` e `git status` nas pastas `rpg-acao-dragao` e `rpg-acao-ouro`. **As duas já receberam o `main`, estão no GitHub e ainda não entraram nele** (trabalhos 1 e 2).
3. Veja se há Godot aberto. Pode ser teste de outra conversa ou eu jogando: não feche nada que você não abriu.
4. Me diga em poucas linhas o que entendeu e o que mudou desde este texto, e pergunte qual trabalho retomar. **Não comece nada sozinho.**

## Regras que eu dei

- Português do Brasil, curto, sem termo técnico, resultado primeiro. Eu não programo: mostre em imagem ou vídeo do jogo rodando.
- Nada entra no `main` sem eu aprovar. Junte uma branch por vez, com uma tag `antes-de-...` antes.
- Nada de gastar créditos do Tripo sem o meu ok. Restam cerca de 550.
- Bateria completa de testes só com o meu ok. Pode haver mais de um Godot aberto, mas sempre pela fila: `sh /a/Jogos/godot-fila.sh <branch> <comando>`. Ela aceita até 3 juntos, só 1 com janela, em prioridade baixa. O arquivo existe só neste computador; em outro, use um Godot por vez.
- Jogo sempre em janela pequena. Com `-s`, o Godot ignora `--windowed`: use `tools/small.sh` ou o `override.cfg`, como o `CLAUDE.md` explica.
- Todo pedido, decisão e avanço vai para o `PASSAGEM.md` na hora, com commit e envio. Nunca use `--force`.
- O repositório é público: nada de senha, email, endereço do servidor ou assunto pessoal.
- Não refaça o que já aprovei.

## O que entrou no `main` esta madrugada

| O quê | Voltar atrás (tag) |
|---|---|
| Skins do inventário | `antes-de-skins` |
| Caça aos Reis, com começo novo em Midland, campo aberto, Capataz, castelo e primeiro Rei; mundo aberto, batalhas, animais e Dragão das Cinzas | `antes-de-caca-e-dragao` |
| Missão dos magos da fumaça, com a correção das travadas (335 testes, 0 falhas) | `antes-de-missao-dos-magos` |

**Falta nisso:** gerar o `Crownfall.exe` novo (o atual é antigo), medir num PC fraco e alguém jogar as lutas do Capataz e do primeiro Rei, que desde a junção só passaram por testes automáticos.

## Os trabalhos, um por um

### 1. Dragão no ar: aprovado, falta testar e juntar
- **Branch** `dragao-no-ar`, pasta `rpg-acao-dragao`.
- **Pronto:** a câmera acompanha o dragão voando, e as habilidades de longe acertam ele no ar. Aprovei e mandei juntar ao `main`.
- **Onde parou:** já trouxe o `main` sem conflito (59539c7). A bateria completa, que autorizei para esta junção, foi interrompida no começo: 4 arquivos passaram, nenhum falhou e 43 não rodaram.
- **Falta:** trazer o `main` de novo, rodar a bateria completa, corrigir o que falhar, criar a tag `antes-de-dragao-no-ar` e juntar.
- **Depois, sem pressa:** sons próprios e equilíbrio da luta. Guerreiro e Algoz não têm golpe de longe, de propósito. Ficha: `docs/DRAGOES.md`.

### 2. Ouro e quests do Bispo: aprovado, falta testar e juntar
- **Branch** `ouro-e-missoes`, pasta `rpg-acao-ouro`.
- **Pronto:** forja, mercador, quadro de missões, quatro quests e a luta do Bispo de Cera. Aprovei com dois ajustes, já feitos: 5 minutos entre contratos, e inimigos que começam no nível 4 e sobem 2 por quest.
- **Onde parou:** a junção do `main` na branch está salva e enviada (c401628 e 9f937bc, WIP), com batalhas, animais e magos seguindo o nível das quests. A última versão antes dela é 9477b14.
- **Testes:** passaram `animals`, `battles`, `bishop_quest`, `campaign`, `dragon`, `hall`, `hud`, `mage_errand`, `main_scene`, `overhead`, `project_files`, `save` e `world`. `square` ainda falha numa conferência só (`tests/test_square.gd`, linha 115: missões no mapa pequeno), causa não investigada. `market` foi corrigido e falta repetir; repita também `animals`.
- **Falta:** resolver a `square`; repetir os dois; abrir a luta do Bispo com janela pequena e fotografar (a preparação das imagens dela é nova e só rodou sem janela, onde é pulada); trazer o `main` novo; pedir o meu ok para a bateria completa; juntar depois do dragão. Os animais já esperam o bando cair para usar a clareira dele.
- **Falta eu dizer:** se os 5 minutos e a força do Bispo estão bons. Para jogar: `tools/jogar_bispo.ps1` dessa pasta.

### 3. Itens do Guerreiro: efeitos aprovados pelo vídeo, falta eu jogar
- **Branch** `itens` (5b76865), pasta `rpg-acao-itens`. Já contém a `niveis` e as skins. Lista completa em `docs/ITENS.md`.
- **Pronto:** 23 itens, quatro raridades, sets de 3 peças que aparecem no herói, dois amuletos, efeitos e conversão do save.
- **Próximo passo recomendado:** trazer o `main` com cuidado (conflita em `arena.gd`, `expedition.gd`, `enemy.gd`, `main.gd`, `body_look.gd`, `session.gd`, `hud.gd`, `inventory_screen.gd` e `text.csv`), testar e preparar um atalho para eu jogar **com save separado**, porque a branch converte o save.
- **Depois:** com o meu ok, a bateria completa e o `main`. As outras seis classes seguem a mesma linha, com a lista de itens de cada uma vindo antes para eu aprovar.
- **Atenção:** `niveis` e `ouro-e-missoes` têm regras diferentes para o nível dos inimigos. Combine as duas; o lugar indicado é `WorldAreas.roll_level`.

### 4. Visual novo das classes: esperando o meu ok
- **Branch** `claude/esbocos-57a61f` (298f5fe), pasta `rpg-acao-github\.claude\worktrees\esbocos-57a61f`. Situação em `docs/ESBOCOS.md`.
- **Pronto:** seis esboços e seis modelos 3D aprovados (Ninja, Lutador, Ceifador, Necromante, Algoz e Sineira), por 270 créditos. A Ninja nova já tem esqueleto, os 22 movimentos e cabelo preparado para balançar.
- **Falta eu decidir:** se a Ninja preparada está boa e se as outras cinco podem ser feitas do mesmo jeito, sem créditos.
- **Depois:** pôr no jogo, com material em `character_paint.gd`. A Ninja só foi vista no Blender, sem as lâminas. A separação em elmo, peitoral e manoplas precisa ser combinada com a `itens`.
- **Antes de vender o jogo:** conferir se o plano do Tripo permite uso comercial.

### 5. Magos da fumaça: no `main`, falta o teste do amigo
- Meu amigo precisa jogar o zip novo, `A:\Jogos\rpg-acao-magos\build\Crownfall_Magos_teste2.zip`. No PC dele, o anterior travava no começo; aqui a travada sumiu.
- A primeira abertura demora 1 minuto ou mais. Se travar, ele abre por "Medir travadas.bat" e manda o `travadas.txt`.
- Falta a minha opinião sobre o chapéu por cima do capacete. A missão já aprovei: não mudar sem pedido.

### 6. Skins: no `main`, terminado
- Só uma sugestão em aberto, sem resposta minha: melhorar a cor "Cadafalso" do Algoz, que ficou menos bonita que a "Veredito".

### 7. Ideias de missões: esperando eu escolher
Nada começou: (1) carga roubada do mercador; (2) ferro para o ferreiro; (3) estandartes dos Reis; (4) o mensageiro; (5) líder ferido que foge; (6) vencer sem poção. O Claude recomendou a 1 e a 3.

### 8. Ideias inspiradas em Path of Exile: só análise
Conversa antiga, retomada só de passagem. Nada foi construído: era "só para analisar". As ideias foram decretos que mudam a luta e aumentam o prêmio, forja, chefes ligados ao portal, relíquias, sino e juramentos. A proposta de "Marcas" nos itens é anterior à `itens`, que é a direção aprovada: não misture as duas sem eu pedir. O `docs/PROMPT.md` diz "Não é Path of Exile"; só eu mudo isso. O Rei Migalha vai sair da história, então nada novo pode depender dele.

## Pausados: não retomar sem eu mandar

- **`niveis`** (d34eb2e): níveis, builds e fogueira nova. A fogueira foi escrita e nunca aberta no jogo. A branch já está dentro da `itens`.
- **`minimapa`** (52dc02a): minimapa, mapa grande e clima, prontos para eu ver. Repetir `test_throne` e `test_square_sketches`. Conflita com o `main` em `mini_map.gd` e `LICENCAS.csv`.
- **`online`** (e29ad31): combate em grupo, partes 1 a 3. Não começar a parte 4. Servidor e launcher só se atualizam juntos, com o meu ok.
- **`vharog`**, **`teste-dupla`** e **`cutscene-abertura`**: a situação está no `CLAUDE.md` e no `PASSAGEM.md`. A tabela "O que está em andamento" do `CLAUDE.md` está atrasada: `campo-aberto`, `capataz-correntes`, `mundo-aberto` e `animais` já estão no `main`.

## Ordem sugerida

1. Testar e juntar o dragão.
2. Testar e juntar o ouro e das quests do Bispo.
3. Trazer o `main` para a `itens` e me dar um atalho para jogar com save separado.
4. Preparar as outras cinco classes, se eu aprovar a Ninja.
5. Gerar o `.exe` novo.

Comece lendo, me diga o que entendeu e pergunte por onde seguir.
