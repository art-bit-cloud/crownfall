# Prompt para o próximo Claude

Escrito em 31/12/2026, de manhã. Substitui o da madrugada (o antigo está no histórico do Git). Copie tudo abaixo da linha e cole na conversa nova.

---

Você vai continuar o **Crownfall**, meu RPG de ação 3D em Godot 4.8. Outra conta do Claude trabalhou nele, em várias conversas ao mesmo tempo. Você não vê aquelas conversas: tudo o que precisa está aqui, no `CLAUDE.md` e no `PASSAGEM.md`.

- **Projeto:** https://github.com/art-bit-cloud/crownfall
- **Neste computador:** a pasta principal é `A:\Jogos\rpg-acao-github` (`main`). Cada trabalho tem pasta e branch próprias; veja com `git worktree list`. Em outro computador, siga "Primeira vez num computador novo" do `CLAUDE.md`.

## Antes de qualquer coisa

1. Leia o `CLAUDE.md` e o `PASSAGEM.md` do `main`: primeiro "Agora", depois só a linha do pedido que for retomar. Se algo divergir deste texto, vale o mais recente entre o `PASSAGEM.md` e o Git.
2. Rode `git fetch`, `git worktree list`, `git log origin/main -15 --oneline` e `git status` nas pastas dos três trabalhos abertos, abaixo.
3. Veja se há Godot aberto. Pode ser teste de outra conversa ou eu jogando: não feche nada que você não abriu.
4. Me diga em poucas linhas o que entendeu e pergunte qual trabalho retomar. **Não comece nada sozinho.**

## Regras que eu dei

- Português do Brasil, curto, sem termo técnico, resultado primeiro. Eu não programo: mostre em imagem ou vídeo do jogo rodando.
- Nada entra no `main` sem eu aprovar. Uma branch por vez, com uma tag `antes-de-...` antes.
- Um Godot por vez, em prioridade baixa, e bateria completa de testes só com o meu ok.
- Nada de gastar créditos do Meshy ou do Tripo sem o meu ok, com a lista e o custo antes.
- Jogo sempre em janela pequena. Com `-s`, o Godot ignora `--windowed`: use `tools/small.sh` ou o `override.cfg`, como o `CLAUDE.md` explica.
- Todo pedido, decisão e avanço vai para o `PASSAGEM.md` na hora, com commit e envio. Nunca use `--force`.
- O repositório é público: nada de senha, email, endereço do servidor ou assunto pessoal.
- Não refaça o que já aprovei.

## Os três trabalhos abertos

### 1. Animações do Guerreiro: aprovadas, falta testar de novo e juntar
- **Branch** `animacoes-heroi`, pasta `rpg-acao-animacoes`.
- **Pronto:** pés que se ajustam à ladeira, passo de lado e para trás com a mira travada, apanhar de frente e de costas, queda ao morrer e golpes que não mudam de ritmo de repente.
- **Já mandei juntar ao `main` se a bateria completa passar.** Ela rodou em cima de um `main` antigo, sem os itens, os níveis e as fogueiras, então não vale mais.
- **Falta, em ordem:** trazer o `main`, resolver o conflito já anotado no `player.gd`, importar duas vezes, repetir a bateria, rever os vídeos com as armaduras em peças, criar a tag `antes-de-animacoes-heroi` e juntar. Espere eu mandar seguir.
- **Falta eu dizer:** o que achei dos dois últimos vídeos, o de apanhar e o dos golpes.
- **Créditos do Meshy:** 21 dos 60 autorizados já foram. O movimento 189 já está comprado: não compre de novo.

### 2. Fogueira nova: regras aprovadas, código escrito e nunca testado
- **Branch** `fogueira` (f53ac992, WIP), pasta `rpg-acao-fogueira`.
- **Pronto, só escrito:** quatro atributos (Vida, Força, Magia, Status) com perks, mana, nível que só sobe na fogueira, tela nova, barra de mana e uma fogueira no castelo.
- **Falta:** abrir o jogo, corrigir o que aparecer, rodar os testes do assunto e me mostrar em imagem. Os números estão na linha do pedido, no `PASSAGEM.md`. O visual da tela já está aprovado.

### 3. Visual novo do mundo aberto: diagnóstico pronto, nada mudado
- **Branch** `feature/world-visual-overhaul` (c4dfedd2), pasta `rpg-acao-visual`. Diagnóstico, medidas e fotos de antes em `docs/VISUAL_MUNDO.md`.
- **Pronto:** o que derruba a imagem hoje e um plano de seis etapas, cada uma só com o meu ok.
- **Falta eu responder:** se a Etapa 1 (luz, céu, névoa e cor) pode começar; se a abertura e o tutorial também mudam (recomendado: só o mundo aberto primeiro); e qual o PC mais fraco que o jogo tem de atender.

## O que entrou no `main` desde a madrugada

Tudo com os testes passando. Cada um tem a marca de volta indicada.

| O quê | Voltar atrás (tag) |
|---|---|
| Dragão no ar | `antes-de-dragao-no-ar` |
| Segredos do mundo aberto | `antes-de-segredos` |
| Seis armaduras novas das classes, com a Ninja nova como padrão | `antes-de-armaduras-novas`, `antes-de-ninja-nova` |
| Fortaleza do vale | `antes-de-fortaleza` |
| Controle, HUD e frascos no estilo Elden Ring | `antes-de-controle-elden-2` |
| Mago dos Corvos, a oitava classe | `antes-de-juntar-mago` |
| Loja, forja, quadro e quests do Bispo | `antes-de-ouro-e-missoes` |
| Minimapa novo, mapa grande e clima | `antes-de-minimapa` |
| Itens do Guerreiro, 30 níveis, pontos e oito fogueiras | `antes-de-itens` |

**Falta nisso:**
- **O `.exe` novo.** O `build/Crownfall.exe` é das 4h16 e não tem o Mago, a loja, o minimapa, o clima nem os itens.
- **Eu jogar**, para sentir a dificuldade, a força do Bispo, o dano do mago e os sons da chuva. Atalho com progresso separado: `tools/jogar_bispo.ps1`.
- **O meu progresso será convertido** quando eu abrir a versão nova; o arquivo antigo fica ao lado, como `hero.v2.json`. O `.exe` antigo não abre o progresso convertido.
- **Um controle de verdade** ainda não foi testado com os comandos novos.

## Esperando eu decidir

- **Preço da forja:** começa em 100 de ouro e sobe 30% por vez, caro demais com 30 níveis. Trazer proposta com números.
- **Ritmo de nível e farm:** proposta pronta na tabela do `PASSAGEM.md` (três faixas no mapa, Caçada com bônus). Não começar sem o meu ok.
- **Força dos chefes no nível 30:** a conta está pronta na mesma tabela.
- **Riok** (branch `riok`): modelo 3D pronto e parado; decidi que é classe jogável, um suporte agressivo. Habilidades em conversa; nenhum crédito a mais autorizado.
- **Ideias de missões e do mundo aberto:** listas no `PASSAGEM.md`, sem escolha minha.

## Pausados: não retomar sem eu mandar

- **`online`**: combate em grupo, partes 1 a 3. A parte 4 eu disse "ainda não". Servidor e launcher só se atualizam juntos, com o meu ok.
- **`golpe-lamina-leve`**: eu disse "esqueça".
- **`vharog`**, **`teste-dupla`** e **`cutscene-abertura`**: a situação está no `CLAUDE.md`.
- **Tela de homem ou mulher e cabelos:** parei esse caminho. Sobrou um cabelo sem uso só neste computador, na pasta `rpg-acao-personalizacao`.

## Só neste computador, de propósito

Vídeos, fotos e `.exe` das pastas `build/`, as imagens de referência em `art/refs/` da `rpg-acao-ferreiros` e os zips de teste para amigos. Nada disso faz falta para continuar o jogo.

Comece lendo, me diga o que entendeu e pergunte por onde seguir.
