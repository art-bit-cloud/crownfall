# 06. Narrativa, missões e diálogo

**Recomendação:** premissa "O Rei Migalha", de tom leve: um rei avarento morreu e seus esqueletos roubam a vila para encher a cripta. O jogador quebra esqueletos e pega tudo de volta. A tela mostra um objetivo e uma tarefa curta automática com prêmio. NPC fala em balão de uma frase; nada interrompe a luta.

Convenção: **[Fato]** tem fonte; **[Opinião]** é proposta deste estudo; **[Teste]** é número de ponto de partida. Tema e nomes são provisórios até o usuário confirmar.

## 1. O que a pesquisa mostra

- **[Fato]** Na apresentação do Adventure Mode de Diablo 3, a equipe disse que ali a história sai do caminho. O modo usa tarefas sorteadas de quatro tipos: chefe, evento, inimigo único e masmorra. Elas dão experiência e itens e servem de guia do mundo [1].
- **[Fato]** Jeff Kaplan, de World of Warcraft, disse que é erro escrever um livro dentro do jogo, contou que o texto de missão tinha limite de 511 caracteres e criticou missões de coleta que pedem itens demais [2].
- **[Fato]** Em Hades, o jogo olha a situação atual e escolhe entre eventos já escritos, para que repetir não pareça tempo perdido [3].
- **[Fato]** Narrativa ambiental faz o jogador responder "o que aconteceu aqui?" pelo cenário [4].
- **[Fato]** Diretrizes de acessibilidade pedem linguagem simples, texto no ritmo do jogador, fonte legível e lembrete do objetivo [5].

**[Opinião]** Conclusão: a história explica por que bater e por que há tesouro. Depois disso, sai da frente.

## 2. Abordagens comparadas

| Critério | A. Campanha com diálogos | B. Só tarefas | C. História mínima + tarefas (escolhida) |
|---|---|---|---|
| Como funciona | Conversas e cenas entre lutas | Lista de caçadas, sem enredo | 2 etapas de história e tarefas automáticas em rodízio |
| Ritmo | Para a ação | Contínuo | Contínuo |
| Repetir a área | Cansa: texto repetido | Bom | Bom, com falas que mudam |
| Custo para 2 pessoas | Alto | Baixo | Baixo |
| Risco | Jogador pula tudo | Mundo sem graça | Manter os textos curtos |

## 3. Três premissas

**1. O Rei Migalha (recomendada).** O rei mais pão-duro do mundo morreu e não aceitou deixar o tesouro. Agora seus esqueletos saem para roubar a vila. Você é o Cobrador: vai buscar tudo de volta, com juros.

**2. A Feira dos Monstros.** Monstros assaltaram a feira anual e saíram usando as mercadorias. Você retoma a feira barraca por barraca. *Contra:* pede muitos adereços e monstros variados.

**3. A Estrela Quebrada.** Uma estrela caiu e cada criatura engoliu um caco, que a deixou forte e agressiva. Você junta os cacos. *Contra:* explica bem o poder, mas não por que inimigos soltam espadas e armaduras.

**[Opinião] Por que a 1:**

- Explica o loot: os esqueletos carregam o que roubaram.
- Explica os grupos: são equipes de saque.
- Explica o farm: o rei sempre se remonta e manda roubar mais. Ele volta sem apagar a vitória do jogador.
- Cabe em uma frase e aceita humor.
- **[Fato]** Tem base de arte CC0: quatro esqueletos com rig no KayKit Skeletons [6], baús e adereços no KayKit Dungeon Remastered [7] e 80 modelos no Graveyard Kit da Kenney [8]. A combinação visual entre eles não foi testada.

## 4. História da primeira entrega

**Protagonista:** o Cobrador. Não fala, não tem passado narrado nem escolha de origem. A motivação é a do jogador: pegar o tesouro.

**Conflito:** o rei quer guardar tudo; a vila quer suas coisas de volta. Não há mistério nem reviravolta a decifrar.

**NPC único:** Dona Quitéria, dona do armazém saqueado, impaciente e engraçada. Fica na entrada da área. Se houver venda de itens, é com ela.

| Trecho | Tempo **[Teste]** | Ação | História |
|---|---|---|---|
| Entrada | até 1 min | Arma na mão, primeiro grupo à vista | 1 frase na tela; balão de Quitéria |
| Cemitério | 6-9 min | Grupos e 3 cofres guardados | Carroças de saque, objetos da vila |
| Sala do trono | 2-4 min | Chefe | 1 frase na entrada, 1 na queda |
| Fecho | 1 min | Explosão de loot, volta à vila | Quitéria comemora; convite para repetir |

O primeiro combate deve ocorrer em até 60 s **[Teste]**. Falar com Quitéria é opcional.

**Textos de exemplo:**

- Abertura: "O Rei Migalha morreu. O tesouro, ele não larga."
- Quitéria, início: "Levaram até minha panela! Traz tudo de volta."
- Rei, entrada: "Meu! Tudo meu!"
- Rei, queda: "Eu volto... pelo troco!"
- Quitéria, depois: "Ele já se remontou. E encheu os cofres de novo!"

## 5. Narrativa ambiental

Uma ideia por cena, sem texto e no caminho principal:

1. **Carroça de saque:** panelas, cadeira e placa do armazém. Lê-se: roubaram a vila.
2. **Cofres:** cada um tem um baú grande com objetos comuns acorrentados. Lê-se: o rei guarda até o que não vale nada.
3. **Trono:** montanha de moedas e uma cadeira remendada. Lê-se: rico e pão-duro.

O brilho do loot tem prioridade: adereço de história não pode parecer item coletável. **Aceite [Teste]:** 4 de 5 jogadores respondem "o rei roubou a vila" sem ajuda.

## 6. Missões

**História, 2 etapas:**

| # | Objetivo na tela | Conclui com | Resultado |
|---|---|---|---|
| 1 | Quebre os 3 cofres do rei | `cofre_1`, `cofre_2`, `cofre_3` | Abre a porta do trono, para sempre |
| 2 | Derrote o Rei Migalha | `chefe` | Item garantido; libera repetição |

Depois disso o objetivo passa a ser "Limpe a cripta de novo". Ao reentrar na área, inimigos, cofres e chefe voltam.

**Tarefas, uma por vez, em rodízio fixo [Teste]:**

| Tarefa | Evento | Alvo |
|---|---|---|
| Quebre 25 esqueletos | `inimigo` | 25 |
| Abra 2 cofres | `cofre` | 2 |
| Derrote 2 capatazes | `inimigo_forte` | 2 |

Regras:

- A tarefa já vem ativa. Não há mural, escolha nem volta ao NPC.
- Ao concluir, o prêmio cai na hora perto do jogador, com som e brilho, e a próxima começa. O estudo de itens define o conteúdo.
- O progresso continua entre visitas e após a morte.
- Sem falha, prazo, tarefa diária ou sequência de dias. Parar de jogar não custa nada.
- Só entram objetivos que o jogador cumpriria lutando. Nada de catar dez objetos no chão.
- HUD: uma linha para o objetivo e uma barra para a tarefa. O objetivo também aparece na pausa.

## 7. Texto e balões

Limites **[Teste]**: 60 caracteres por balão, 1 balão por vez, 250 palavras no jogo todo fora da interface. O balão surge por proximidade e não bloqueia o controle. Fica enquanto o jogador está perto, o que respeita o ritmo de leitura. As frases do chefe não trazem informação necessária. Item não recebe texto de história: o espaço é da comparação melhor/pior.

**[Fato]** Label e Button traduzem sozinhos quando o texto é uma chave [9]. Todo texto usa chaves em CSV, como `QUITERIA_INICIO`.

## 8. Implementação em Godot

**[Opinião]** Sistema próprio, sem addon: não há ramificação que justifique um. `Etapa`, `Tarefa` e `Fala` são `Resource` só de leitura; o progresso fica no autoload `Missoes`.

```gdscript
# etapa.gd
class_name Etapa extends Resource
@export var texto: String  # chave de tradução
@export var eventos: Array[StringName]  # conclui quando todos já ocorreram
```

```gdscript
# tarefa.gd
class_name Tarefa extends Resource
@export var id: StringName
@export var texto: String
@export var evento: StringName
@export var alvo: int = 1
```

```gdscript
# fala.gd
class_name Fala extends Resource
@export var texto: String
@export var exige: StringName  # vazio = sempre disponível
@export var minimo: int = 1

## Lista ordenada da fala mais avançada para a mais antiga.
static func escolher(lista: Array[Fala]) -> Fala:
	for f in lista:
		if f.exige == &"" or Missoes.total(f.exige) >= f.minimo:
			return f
	return null
```

```gdscript
# autoload "Missoes"
extends Node
signal objetivo_mudou
signal etapa_concluida(etapa: Etapa)
signal tarefa_concluida(tarefa: Tarefa)  # o loot entrega o prêmio

var etapas: Array[Etapa] = []
var tarefas: Array[Tarefa] = []
var progresso := 0
var _totais: Dictionary[StringName, int] = {}
var _atual := 0

func total(evento: StringName) -> int:
	return _totais.get(evento, 0)

func etapa_atual() -> Etapa:
	for e in etapas:
		if not _completa(e):
			return e
	return null  # história concluída

func tarefa_atual() -> Tarefa:
	return null if tarefas.is_empty() else tarefas[_atual % tarefas.size()]

func registrar(evento: StringName) -> void:
	var etapa := etapa_atual()
	_totais[evento] = total(evento) + 1
	if etapa and _completa(etapa):
		etapa_concluida.emit(etapa)
	var tarefa := tarefa_atual()
	if tarefa and tarefa.evento == evento:
		progresso += 1
		if progresso >= tarefa.alvo:
			progresso = 0
			_atual += 1
			tarefa_concluida.emit(tarefa)
	objetivo_mudou.emit()

func _completa(e: Etapa) -> bool:
	return e.eventos.all(func(ev): return total(ev) > 0)

func exportar() -> Dictionary:
	var t := {}
	for ev in _totais:
		t[String(ev)] = _totais[ev]
	return {"totais": t, "tarefa": _atual, "progresso": progresso}

func importar(d: Dictionary) -> void:
	_totais.clear()
	for ev in d.get("totais", {}):
		_totais[StringName(ev)] = int(d["totais"][ev])
	_atual = int(d.get("tarefa", 0))
	progresso = int(d.get("progresso", 0))
	objetivo_mudou.emit()
```

**[Fato]** Rodei esses scripts no Godot 4.8 em projeto temporário. Passaram: etapa fora de ordem, mesmo cofre repetido, tarefa paga uma vez, rodízio, fala por progresso e save em JSON. HUD, balões e entrega de prêmio não foram feitos nem testados.

**Ligações:**

- Quem morre ou abre chama `Missoes.registrar()`. Um cofre registra dois eventos: o próprio (`cofre_1`) e o geral (`cofre`).
- O capataz registra `inimigo` e `inimigo_forte`. Cada morte registra uma única vez.
- Porta do trono: aberta se os três cofres têm total maior que 0. Consulta ao carregar a cena e em `objetivo_mudou`.
- O sistema de loot ouve `tarefa_concluida` e entrega o prêmio. O save ocorre depois da entrega, com `Missoes.exportar()` e o inventário no mesmo arquivo, para não perder nem duplicar prêmio.
- Quitéria usa `Fala.escolher()` com a lista da mais avançada para a inicial: 3 vitórias, 1 vitória, porta aberta, início. A porta registra `porta_trono` ao abrir, só na primeira vez.

**Aceite:** terminar sem falar com Quitéria; terminar sem ler nada; quebrar cofres em qualquer ordem; salvar e carregar em cada etapa; repetir a área três vezes sem travar.

## 9. Escopo

- **Primeira entrega:** premissa 1, 2 etapas, 3 tarefas, Quitéria com 4 falas, 2 frases do chefe, 3 cenas ambientais.
- **Se atrasar, cortar nesta ordem:** cena do trono, falas extras de Quitéria, terceira tarefa.
- **Depois:** segunda área com outro parente do rei, mais tarefas, inimigo raro que foge com o saco de tesouro, falas novas por número de vitórias, tradução.
- **Cortar de vez:** árvore de diálogo, escolhas morais, reputação, cutscenes, diário de textos, mural de missões, tarefas diárias.

## Fontes

1. Blizzplanet, transcrição do painel da BlizzCon 2013: https://blizzplanet.substack.com/p/blizzcon-2013-diablo-iii-reaper-of-souls-preview-panel-transcript (fala de pré-lançamento, não mede resultado)
2. Game Developer, palestra de Jeff Kaplan na GDC: https://www.gamedeveloper.com/game-platforms/gdc-learning-from-i-world-of-warcraft-i-s-quest-design-mistakes
3. Game Developer, Hades: https://gamedeveloper.com/design/how-supergiant-weaves-narrative-rewards-into-i-hades-i-cycle-of-perpetual-death
4. Nieman Storyboard, sobre a palestra de Smith e Worch: https://niemanstoryboard.org/2011/01/14/harvey-smith-on-environmental-storytelling-and-embedding-narrative/ (fonte secundária, aproveitada da versão anterior deste estudo)
5. Game Accessibility Guidelines: https://gameaccessibilityguidelines.com/full-list/
6. KayKit Skeletons: https://kaylousberg.itch.io/kaykit-skeletons
7. KayKit Dungeon Remastered: https://kaylousberg.itch.io/kaykit-dungeon-remastered (lido pelo resultado de busca; conferir a licença ao baixar)
8. Kenney Graveyard Kit: https://kenney-assets.itch.io/graveyard-kit
9. Godot, internacionalização: https://docs.godotengine.org/en/stable/tutorials/i18n/internationalizing_games.html (aproveitada da versão anterior)
