# Passagem: estado atual

Leia isto primeiro. É o resumo que passa de um Claude para o outro. Regras no `CLAUDE.md`, em "Passagem entre contas". Este arquivo vale na versão do `main`.

Atualizado em 30/12/2026, 06h55.

## Agora

- **Tudo pausado pelo dono em 30/12, 06h50 (limite de uso no fim).** Nada rodando; tudo no GitHub. Só retomar quando ele mandar. Onde cada trabalho parou:
  - `ferreiros`: o dono **já disse "pode juntar"**. O `main` já foi trazido para a branch. Falta: rodar todos os testes, tag `antes-de-ferreiros`, juntar ao `main` e enviar. As imagens dele em `art/refs/` ficam só no computador, fora do Git.
  - `hud-sobrio`: aprovado, já com a barra Brasa. Todos os grupos de teste passaram, menos `test_square_sketches`, sem resultado confirmado. Falta: rodar esse, trazer o `main` de novo, tag e juntar.
  - `caca-aos-reis`: `mundo-aberto` juntado em commit WIP, **sem testar**. Falta: importar duas vezes (`ui/text.pt_BR.translation` ficou na versão antiga), trazer do commit 5906be4 só `scripts/ways.gd`, o uso dele em `enemy.gd` e `tests/test_world.gd`, e testar. Depois, ainda não começados: pátio em ruínas, textos dos itens, portal para o mundo aberto sem o Rei Migalha, missões no minimapa. Último ponto testado: ba5762c.
  - `batalhas`: Ciclope e magos amigos prontos. Falta: medir as forças novas (Ciclope contra 3 magos; 2 magos contra Minotauro e zumbis), rodar `test_square`, medir o desempenho, rever em imagem a fumaça e a pele do Ciclope e mostrar ao dono.
- **Retomado em 30/12:** `caca-aos-reis` (pasta `rpg-acao-reis`), por ordem do dono, nesta ordem: pátio do trono em ruínas; portal do lobby para o mundo aberto, com volta; missões no minimapa; GDD, todos os testes e mostrar a ele. Os 11 grupos de testes refeitos depois da junção passaram. As outras branches seguem paradas.
- **Base:** `main` desta pasta e deste repositório. A pasta antiga `rpg-acao` parou em 8cb71b5: não use para trabalho novo.
- **Retomado em 30/12:** `mundo-aberto`, por ordem do dono: deixar o mapa mais leve sem mudar o visual aprovado, 20 travessias automáticas e GDD. Os 2 testes que falhavam estavam errados, não o mapa; a correção está em `batalhas` e `caca-aos-reis`. Quem cuida dessas branches traz a versão leve depois.
- **Sendo feito agora:** animais para caçar, na branch `animais`, que saiu de `mundo-aberto`.

## Pedidos do dono

Um por linha, do mais novo para o mais antigo. Não apague: troque a situação.

| Data | Pedido | Situação |
|---|---|---|
| 30/12 | Final da história dos sete Reis, nas palavras do dono: "Derrotar os reis acaba com a maldição, porém você fica com o destino do mundo em suas mãos" | Falta na seção 10 do GDD da branch `caca-aos-reis`: quem estiver nela acrescenta, junto com a linha "História" da seção "O Céu Cativo", que ainda aponta para o título antigo. Sem definição: o que é a maldição e se o jogador escolhe no final. Não inventar |
| 30/12 | Os magos (o Mago da Fumaça das batalhas) são amigos do herói: agradecem a ele, mandam XP e depois se juntam e desaparecem na fumaça. Não dá para bater neles, nem com golpe nem com habilidade | Feito na branch `batalhas`, em teste; falta o dono ver. O XP só vem para quem ajudou na luta (quem só assistiu não ganha, igual às outras). Detalhes em `docs/BATALHAS.md` da branch |
| 30/12 | O mago das batalhas é bem branco, de chapéu, fuma muito e luta com habilidades de fumaça | Feito na branch `batalhas`, junto com o Ciclope; em teste. Tem cachimbo sempre aceso, baforada que cega, anel de fumaça que prende e sumir numa nuvem para aparecer em outro lugar |
| 30/12 | Esboçar um HUD com menos cara de jogo de celular, a partir do HUD B ("gostei, mas nem tanto") | Esboço pronto na branch `hud-sobrio` (sai de `hud-b`), **aprovado pelo dono em 30/12**; rodando todos os testes para juntar ao `main`. Referência que ele mandou: painel único embaixo no centro, no estilo do LoL (só a organização). Capturas: `tools/hud_shots.gd`. Premissa: menor, fino, sem placas, brilho nem dourado por toda parte; retrato por classe e animações de dano, cura e escudo continuam. Só vai ao `main` depois de o dono aprovar |
| 30/12 | Pôr no jogo o HUD B, já aprovado pelo dono: vida, experiência, nível, moldura dourada, retrato que muda com a classe (sete) e o resto do desenho (barra de habilidades, chefe, cartão de item). Usar a arte pronta, manter as animações de dano, cura e escudo, juntar ao `main` e mostrar uma captura real do jogo antes de dar por concluído | Montado e rodando na branch `hud-b`, mas **não juntar ao `main`**: o dono viu e achou com cara de jogo de celular |
| 30/12 | Tirar as marcações vermelhas de ataque dos inimigos (podem ficar só invisíveis, sem apagar o código) e esboçar a barra de vida deles | Feito, no `main` (tag de volta `antes-de-barra-dos-inimigos`). Marcações já invisíveis (`Effects.SHOWS_WARNINGS`). O primeiro esboço da barra (ferro com pontas, vermelho por dentro) foi reprovado: "feio". Seis esboços novos mostrados em 30/12 (1 Fio, 2 Espada, 3 Relíquia, 4 Estilhaços, 5 Coroa, 6 Brasa). O dono escolheu a **6, Brasa**, em `enemy_bar.gdshader`, e pediu um efeito bonito no laranja que acende conforme a vida desce, nada exagerado: pronto (chama, faíscas e clarão a cada golpe). Aprovado pelo dono em 30/12. Filmar de novo: `tools/enemy_bars.gd`. O Bispo de Cera fica como está, por decisão do dono (mãos e poças saem do chão quase sem aviso) |
| 30/12 | Segurar a cutscene de abertura para depois; o Dornak e as peças dela ficam guardados | Pausada na branch `cutscene-abertura`; não mexer sem pedido |
| 30/12 | Modelar dois ferreiros "transmorfos" (homens-dragão), secundários e pequenos, para o lobby: (1) o corpulento, escamas pretas e barriga clara, chifre quebrado com cinta de ferro, perna de pau, avental de couro, marreta; (2) o esguio, escamas claras, quatro chifres vermelhos, capa vinho, braço esquerdo mecânico de latão, ferramentas finas. O dono descreveu o lugar como "o lobby inspirado em PoE" | **Visual aprovado pelo dono em 30/12** (os dois e a forja), na branch `ferreiros`, só local. Prontos no Céu Cativo: trabalham, soltam faísca e som, e cumprimentam o herói que chega perto. Os dois modelos autorizados no Tripo já foram gastos. Todos os testes da branch passam. Falta: o dono mandar juntar ao `main` (só `docs/GDD.md` mudou dos dois lados); loja, conserto, nomes e falas ele ainda não definiu. As imagens dele (`art/refs/`) ficaram fora do Git |
| 30/12 | Carcaça simples para o lobo comer, feita no Blender, sem crédito do Tripo | **Aprovado pelo dono em 30/12**, na branch `animais` (ac5a517). Não juntar ao `main` ainda: esperar o dono mandar. Detalhes em `docs/ANIMAIS.md` da branch |
| 30/12 | Montar o começo da Caça aos Reis: (1) intro de Midland de uns 15 s no campo aberto, simples, feita no próprio jogo; (2) o Rei Migalha é o primeiro Rei provisório, sem nome nem falas, tratado como chefe; (3) sem mapa novo: o lobby antigo da escadaria (Pátio da Coroa) vira o lugar da luta, depois do Capataz, com o Rei sentado num trono no centro, sem o portal e com o fundo fechado; dali um calabouço leva ao Céu Cativo, que está "perfeito" e não muda | Feito na branch `caca-aos-reis` (já com `campo-aberto`, o Capataz novo e o `main`): do Novo jogo até a primeira parte da coroa acesa. Os 34 grupos de testes passaram. Falta o dono jogar e aprovar; só então entra no `main`. Perguntado a ele: pôr a Escadaria entre o portão e o trono |
| 30/12 | Regra para todas as conversas: quando o dono avisar que vai pausar, conferir o que dá para interromper sem corromper nada, esperar o obrigatório e salvar assim que terminar | Feito, no `CLAUDE.md` |
| 30/12 | Caça aos Reis, próximos passos: (1) sem trecho novo entre o portão e o trono; o pátio do Rei fica em ruínas e todo desordenado; (2) tirar o Rei Migalha da caçada: do lobby, o portal leva o herói ao mundo aberto, e as missões aparecem no minimapa; (3) trocar os textos de itens lendários que falam da Coroa como se já tivesse acabado | Em andamento, branch `caca-aos-reis` (7d878fa). **Feito:** `mundo-aberto` já junto na branch; item (3), textos trocados; caminhos leves dos inimigos (`scripts/ways.gd`, veio de `batalhas`). O teste do cerco (`test_wits`) falhava às vezes com a versão de `batalhas` do `_walk_to`; em `caca-aos-reis` está corrigido, e a `batalhas` pode ter o mesmo problema. **Falta, nesta ordem:** repetir os testes de inimigos, mundo e chefes nesta versão; (1) ruínas em `tools/build_throne.gd`, sem mais colunas; (2) `_go_hunting` em `scenes/main/main.gd` levar ao mundo aberto (base: `start_world`, que hoje não salva), voltar ao lobby, atualizar `tests/test_square.gd`; missões no `ui/map/mini_map.gd` (o conteúdo delas não foi definido: não inventar nomes de Reis); GDD |
| 30/12 | **LEMBRAR O DONO:** corvos saem do castelo espalhando a notícia da morte do Rei, depois que a primeira parte da Coroa acende. Ele pediu para anotar e ser lembrado. O corvo já existe em `scenes/opening/crow.gd` | Guardado para depois |
| 30/12 | **História oficial, no lugar da "coroa que caiu do céu":** sete Reis mantinham a ordem em Midland e dividem o poder da Coroa, cada um no seu território; Midland está em colapso. O jogador é um simples aventureiro que toma o poder deles. A Coroa ainda NÃO caiu: é ele quem a derruba, e daí vem o nome Crownfall. O Céu Cativo é a sala secreta sob o castelo, com o selo da Coroa no chão. Corvos levam a notícia da morte do Rei, e os outros seis podem reforçar defesas, exércitos e territórios: em discussão, mas a progressão deve prever isso | Escrita na seção 10 do GDD, na branch `caca-aos-reis`. Corvos e reação ainda não feitos |
| 30/12 | O pátio do primeiro Rei só aparece nessa luta; depois dela o jogador só vê o lobby (Céu Cativo). E não gastar trabalho protegendo save antigo: o jogo ainda não tem 20 minutos | Anotado; o pátio já funciona assim na branch `caca-aos-reis` |
| 30/12 | Reformular a história e o fluxo principal. Midland entra em colapso; o poder da Coroa está dividido entre sete Reis vivos, que governam territórios. O jogador começa como simples aventureiro e toma o poder deles: a Coroa ainda não caiu, é ele quem a derruba. Fluxo: classe, introdução de Midland, campo aberto com tutorial, Capataz das Correntes no portão, interior do castelo, sala do trono, primeiro Rei, passagem secreta, Céu Cativo (lobby), uma das sete partes da Coroa se ativa, começa a Caça aos Reis. O lobby mantém portal, espelho, mercador, forja e quadro. Morrer ou vencer volta ao lobby sem perder progresso | Análise e plano prontos em `docs/PLANO_CACA_AOS_REIS.md`, esperando a aprovação do dono; nenhum código antes dela. Não inventar nomes nem histórias dos Reis, não definir a ordem dos seis restantes nem a função de mercador, forja e quadro, não descartar mapas, chefes e sistemas, manter as sete classes, os saves e o cooperativo; não é temporada com tempo real. Em discussão: corvos espalhando a notícia e os Reis reagindo com mais defesas. Substitui, onde divergir, a "História do Céu Cativo" do GDD (a coroa que já tinha caído do céu) |
| 30/12 | Efeito visual e som dos animais se alimentando | **Aprovado pelo dono em 30/12**, na branch `animais` (5838807). Não juntar ao `main` ainda: esperar o dono mandar |
| 30/12 | Efeitos visuais ao receber XP, item que entra sozinho, ouro e cura | Feito e aprovado, sem som novo: no `main`, todos os testes passaram. Volta: tag `antes-de-brilho-da-coleta`. Filmar de novo: `tools/collect_film.gd` |
| 30/12 | Batalhas espontâneas pelo mundo aberto: dragões, magos, Ciclopes e outros lutando entre si. O dragão voa, mergulha e pousa, e não precisa ser acertável com espada: no ar, fica para os magos e ataques de longe | Primeira versão pronta na branch `batalhas` (saiu de `animais`), falta o dono ver: Minotauros, zumbis e esqueletos lutam entre si em oito clareiras. Abrir com `-- --mundo --batalha`. Medidas, estudos e o que falta em `docs/BATALHAS.md` da branch. Os 2 testes do `mundo-aberto` que falhavam foram corrigidos lá. Depois: magos, Ciclope e dragão (este combinado com o pedido dos dragões); em 30/12 o dono autorizou de 140 a 200 créditos do Tripo só para o mago e o Ciclope (em andamento nesta branch); o dragão fica para depois. Cuidado ao juntar: `barra-dos-inimigos` também mexe em `enemy.gd` |
| 30/12 | Criar dragões no mundo aberto | O dono vai abrir a conversa ele mesmo. Sair de `animais`, em branch própria; primeiro o plano com ideias; nenhum crédito sem o sim dele |
| 30/12 | Ajeitar a cabeça de todos os animais: ao pastar, o cervo dobra a cabeça para dentro do peito | Corrigido nos três, na branch `animais` (f7b5719); falta o dono ver |
| 30/12 | Mostrar o jogo com os animais | Em andamento, branch `animais`: bandos mudados para clareiras, porque os pinheiros os tampavam |
| 30/12 | Antes de mexer, analisar o que outro Claude já fez; não refazer nem misturar | Regra fixa, no `CLAUDE.md` |
| 30/12 | Rever os trabalhos abertos e finalizar o que ficou pela metade | Em andamento |
| 30/12 | Tudo o que for pedido, decidido e feito entra neste contexto e no Git, sempre. Quem receber só o link tem de conseguir continuar | Regra fixa |
| 30/12 | Avaliar o que as contas já fizeram e finalizar o que falta, sem misturar nem refazer o trabalho de outro Claude | Em andamento. Ordem: Capataz (branch `capataz-novo`, já com o `main`, em testes), cutscene da chegada (`chegada-nova`), Vharog. Nada entra no `main` antes de terminar o envio ao GitHub |
| 30/12 | Animais feitos no Tripo, espalhados pelo mundo aberto, para farmar | Em andamento, branch `animais`: lobo, cervo e javali primeiro, com imagens antes de fazer mais. O dono autorizou em 30/12 gastar cerca de 200 a 300 créditos nesses três e usar o pacote grátis da Quaternius (CC0) para correr, atacar e morrer (plano em `docs/ANIMAIS.md` da branch) |
| 30/12 | Deixar o mundo aberto mais leve (9,5 milhões de triângulos sem ninguém), sem mudar o visual aprovado | Em andamento, branch `mundo-aberto` |
| 30/12 | Mundo aberto com minimapa | Aprovado pelas imagens ("ficou bom"); continua protótipo na branch `mundo-aberto` |
| 30/12 | Projeto público e de código aberto, para jogar com os amigos | Feito: https://github.com/art-bit-cloud/crownfall |
| 30/12 | Várias contas do Claude continuarem o mesmo projeto | Feito: rotina de passagem |
| 30/12 | Trazer o Vharog e o modo de dois jogadores para esta pasta | Feito, nas branches `vharog` e `teste-dupla`, sem juntar ao `main` |
| 30/12 | Gastar pouco limite: buscar direto, sem abrir tudo e sem vários agentes | Vale sempre |

Os pedidos anteriores estão em "Gosto e decisões do dono", no `CLAUDE.md`, e no `docs/GDD.md`.

## Esperando a opinião do dono

`campo-aberto` (cutscene da chegada), `capataz-correntes`, `lobby-visao-de-cima`, `teste-dupla` jogando, e a dificuldade dos inimigos novos. A tabela do `CLAUDE.md` diz o que falta em cada um.

## Histórico

As dez etapas mais recentes, a mais nova em cima.

- **30/12, 06h55:** pausa geral a pedido do dono; tudo salvo e enviado, com três skills novas do projeto em `.claude/skills/`.
- **30/12, 06h32:** barra de vida "Brasa" nos inimigos e golpes sem marca vermelha no chão, no `main`. Todos os testes passam; o `test_ink` falhou uma vez ao abrir uma imagem com quatro testes juntos e passou três vezes sozinho.
- **30/12, 05h50:** luz da coleta (XP em fios dourados, rastro e luz por raridade, ouro, cura), aprovada e juntada ao `main`.
- **30/12, 05h:** rotina de passagem, licença MIT do código, branches `vharog` e `teste-dupla` atualizadas.
- **30/12, madrugada:** lobby Céu Cativo, luz e cor novas, materiais dos personagens, inventário novo, golpes que empurram, mapas do Bispo e da Duelista no `main`; protótipos `mundo-aberto` e `lobby-visao-de-cima`.
- **29/12:** Lutador, poção, buffs, Sineira e inimigos novos no `main`.

## Endereço no GitHub

https://github.com/art-bit-cloud/crownfall

Tudo está lá: `main`, todas as branches e as tags de volta.
