# 07. Arquitetura técnica

**Recomendação:** cenas pequenas montadas por composição, conteúdo em arquivos `.tres`, item sorteado como objeto próprio, **2 autoloads**, máquina de estados por `enum`, save em JSON com backup e testes headless com um executor próprio. O critério é adicionar uma espada, um inimigo ou uma tabela de loot sem mexer em código.

**[Fato]** tem fonte no fim; **[Verificado]** foi executado na Godot 4.8 estável deste PC, em projeto descartável; **[Opinião]** é escolha deste estudo; **[Teste]** é ponto de partida a calibrar.

## 1. Abordagens comparadas

| Tema | A | B | Escolha |
|---|---|---|---|
| Entidades | Herança (`Entidade > Inimigo > Chefe`) | Cena com componentes | **B**: jogador, inimigos e chefe usam a mesma vida e o mesmo dano |
| Comunicação | Barramento global de eventos | Sinais locais, ligados pelo nó pai | **B**: dá para seguir quem chamou quem |
| Estados | Um nó por estado | `enum` + `match` | **B** com poucos estados; migrar só o ator que crescer demais |
| Save | `Resource` em `user://` | JSON validado | **B**: ver seção 6 |
| Testes | Framework (GUT, gdUnit4) | Executor próprio | **B agora**: ver seção 7 |

**Base factual:**

- **[Fato]** A Godot recomenda cenas sem dependências externas, com o pai fornecendo o que o filho precisa e sinais para o filho avisar o que aconteceu [1].
- **[Fato]** Autoload é indicado para sistemas amplos que cuidam só dos próprios dados. Estado global dificulta rastrear erros [2].
- **[Fato]** Uma FSM por `enum` impede combinações impossíveis de flags. Misturar comportamentos independentes na mesma máquina multiplica os estados [3].

## 2. Pastas

**[Fato]** A documentação sugere guardar script e assets perto da cena que os usa e nomear arquivos em `snake_case`, pois o pacote exportado diferencia maiúsculas [4]. Aproveitamos as pastas já criadas:

```text
assets/      modelos, texturas e sons de terceiros, com a licença
data/        .tres: items/ loot/ enemies/ attacks/ e item_catalog.tres
scenes/      cena e script juntos: main/ player/ enemies/ areas/ components/ pickups/
scripts/     lógica sem cena: loot_roller.gd, save_store.gd, inventory.gd
ui/          hud/ inventory/ menus/
tests/       run.gd e test_*.gd
```

Código e nomes de arquivo em inglês; texto do jogador em português. IDs como `sword_iron` nunca mudam depois de entrarem em um save.

## 3. Árvore e autoloads

```text
Main (Node)              troca de área, pausa, ligações entre sistemas
├─ World (Node3D)        área atual
│  └─ Area01
│     ├─ Player          instanciado no ponto de entrada
│     ├─ EncounterSpawner (vários)
│     └─ Drops           itens no chão
└─ GUI (CanvasLayer)     HUD, inventário, menus
```

- **`Session`**: progresso do jogador (nível, XP, ouro, inventário, equipado, chefe derrotado). Emite sinais e decide quando salvar.
- **`Settings`**: volume, vídeo e controles, em `user://settings.cfg`. Separado do progresso: apagar um não afeta o outro.

Dano, loot, inimigos e interface **não** são autoloads. A pausa de impacto fica em um nó `HitStop` de `Main`; ninguém mais altera `Engine.time_scale`.

Repetir a área é o centro do jogo: `Main` libera `Area01`, instancia de novo e reposiciona o jogador. Recriar a cena evita o erro clássico de esquecer de zerar algo. Morte usa o mesmo caminho e não retira itens, ouro nem XP.

## 4. Componentes e estados

```text
Enemy (CharacterBody3D)      enemy.gd: enum + EnemyData
├─ Visual                    modelo e AnimationPlayer
├─ HealthComponent           damaged(amount), died
├─ Hurtbox (Area3D)          recebe HitInfo e repassa à vida
├─ Hitbox (Area3D)           ligada só na janela do golpe
├─ NavigationAgent3D
└─ LootDropper               aponta para um LootTable
```

**Fluxo de uma morte:** `died` → o inimigo entra em `DEAD` e desliga colisões → `LootDropper` sorteia → instancia os `ItemPickup` em `Drops` → a coleta chama `Session.add_item()` → `Session` emite `item_added` → a HUD mostra o aviso. `died` sai **uma única vez**, mesmo com dois golpes no mesmo quadro; sem isso, o loot duplica.

**Estados:**

- Jogador: `MOVE, ATTACK, DODGE, HURT, DEAD`.
- Inimigo: `IDLE, CHASE, ATTACK, HURT, DEAD`.
- Chefe: os do inimigo mais `INTRO` e `PHASE_CHANGE`.

```gdscript
func _change_state(next: State) -> void:
	if state == State.DEAD or next == state:
		return
	_exit_state(state)      # desliga a hitbox, limpa temporizadores
	state = next
	_enter_state(next)      # animação e velocidade inicial
```

Toda troca passa por essa função. Interface aberta e buffs ficam fora da máquina. Combo é um índice dentro de `ATTACK`, não vários estados. **[Opinião]** Separar em nós quando um ator passar de uns 8 estados ou 300 linhas **[Teste]**.

Regra de sinais: **chamada desce, sinal sobe**. Quem instancia conecta.

## 5. Dados e itens

**[Fato]** Um recurso carregado pelo mesmo caminho é a mesma instância para todos [5]. **[Verificado]** Alterar um valor em uma referência muda a outra. Portanto, `.tres` é **somente leitura durante o jogo**: vida atual e atributos sorteados nunca são gravados nele.

| Definição (`.tres`) | Campos |
|---|---|
| `ItemData` | `id`, `display_name`, `icon`, `slot`, `base_power`, `scene` |
| `LootTable` | `drop_chance`, `entries: Array[LootEntry]` (item, peso), `rarity_weights` |
| `EnemyData` | `max_health`, `speed`, `xp`, `attacks: Array[AttackData]`, `loot` |
| `AttackData` | `animation`, `damage`, `active_from`, `active_to` |
| `ItemCatalog` | `items: Array[ItemData]`, lista explícita |

O item que cai é uma instância, porque duas espadas iguais podem ter poderes diferentes:

```gdscript
class_name ItemInstance
extends RefCounted

var data: ItemData
var rarity: int          # índice da raridade
var power: int           # número único usado na comparação
var bonus_id: StringName # vazio ou um único bônus
var bonus_value: int
```

- **Comparação num relance:** `power` do item menos `power` do equipado no mesmo espaço. Positivo, seta verde para cima; negativo, seta vermelha para baixo. A interface só mostra; a regra fica em `Inventory.compare()`. O bônus aparece em uma linha e não entra na conta.
- **Sorteio testável:** `LootRoller.roll(table, rng, level)` recebe o `RandomNumberGenerator`. Com semente fixa, o teste é repetível.
- **Contra azar:** `Session` guarda `kills_without_drop`; ao atingir o limite da tabela, o próximo drop é garantido.
- O catálogo é uma lista preenchida à mão. **[Fato]** Em projeto exportado, `DirAccess` não enxerga as pastas como no editor [6].

Limite de itens no chão: 40 **[Teste]**. Ao exceder, os mais antigos de raridade comum vão direto para o inventário ou viram ouro. Nada valioso some.

## 6. Save

**[Fato]** Um `Resource` pode conter script embutido, e carregar arquivo não confiável pode executar código [7]. JSON lê todo número como decimal [8]; **[Verificado]** o ouro volta como `float`, então use `int()`. Em sentido contrário, **[Fato]** a GDQuest vê pouca vantagem no JSON para saves comuns [7]. **[Opinião]** Aqui ele vence por ser legível, fácil de migrar e não executar nada.

```json
{
  "version": 1,
  "level": 3, "xp": 120, "gold": 85,
  "kills_without_drop": 2,
  "equipped": {"weapon": 0},
  "items": [
    {"id": "sword_iron", "rarity": 1, "power": 14, "bonus_id": "speed", "bonus_value": 5}
  ],
  "flags": {"boss_defeated": false}
}
```

`equipped` guarda a posição na lista `items`. Vida e dano totais são recalculados, nunca salvos.

**Gravação segura [Verificado]:**

```gdscript
static func save(data: Dictionary, path: String) -> Error:
	data["version"] = VERSION
	var tmp := path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(data, "\t"))
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK or _read(tmp).is_empty():
		return ERR_FILE_CORRUPT
	# Só um arquivo principal válido pode virar backup.
	if not _read(path).is_empty():
		var backup_error := DirAccess.rename_absolute(path, path + ".bak")
		if backup_error != OK:
			return backup_error
	return DirAccess.rename_absolute(tmp, path)
```

`_read()` devolve dicionário vazio se o arquivo não existir, não for JSON ou não tiver `version` numérica. **[Fato]** `rename` sobrescreve o destino [6].

**Leitura:** principal → `.bak` → novo jogo. Regras:

1. Versão antiga passa por migrações em sequência (1→2, 2→3).
2. Versão mais nova que o jogo: avisar e **não gravar por cima**.
3. Os dois arquivos ruins: avisar e renomear para `.corrupt`, sem apagar.
4. ID desconhecido: ignorar o item e registrar aviso. Valores fora da faixa são limitados.

**Quando salvar:** 2 s após a última mudança **[Teste]**, com gravação forçada se passarem 10 s **[Teste]**; e na hora ao equipar, subir de nível, vencer o chefe, morrer, sair ao menu ou fechar a janela (`NOTIFICATION_WM_CLOSE_REQUEST`). Sem isso, um farm contínuo adiaria o save para sempre.

Antes do primeiro save, ativar `use_custom_user_dir`. **[Fato]** O padrão usa o nome do projeto na pasta [9]; renomear o jogo depois faria os saves "sumirem".

## 7. Testes headless

**[Fato]** Em 25/12/2026, o README do GUT vai até a Godot 4.7.x [10]; o do gdUnit4 cita só `4.8.dev7`, na v7 em desenvolvimento [11]. Nenhum lista a 4.8 estável. Um script que estende `SceneTree` basta por ora; reavaliar quando houver suporte declarado.

```bash
godot --headless --path . --import
godot --headless --path . -s res://tests/run.gd
```

**[Verificado]** Três armadilhas:

- Sem `--import` antes, em projeto limpo, as classes com `class_name` não são encontradas.
- Um erro de execução no teste **não** muda o código de saída: o script seguiu e saiu com 0. A verificação deve falhar também se a saída contiver `SCRIPT ERROR`.
- Erro de sintaxe no script principal sai com 1.

**Testes obrigatórios:**

1. Save: ida e volta, principal corrompido, ambos corrompidos, versão futura, ID desconhecido.
2. Loot: mesma semente dá o mesmo resultado; 10.000 sorteios ficam perto dos pesos; a garantia dispara no limite.
3. Comparação: melhor, igual, pior e espaço vazio.
4. Dano: vida nunca negativa; `died` uma vez.
5. Catálogo: IDs únicos, ícone e cena preenchidos, toda tabela aponta para item existente.
6. Fumaça: carregar a área, avançar 300 quadros de física **[Teste]**, recriar 10 vezes, sem erros.

Sensação de golpe, câmera e FPS **não** são cobertos por headless: exigem jogar o `.exe`.

## 8. Desempenho

Medir antes de otimizar, no `.exe` e com o maior grupo na tela. Desde o início: caminhos de navegação recalculados a cada 0,25 s **[Teste]**, em quadros alternados entre inimigos; limite de inimigos ativos por `EncounterSpawner`. Reaproveitar objetos (pool) só para números de dano e efeitos, e só se o perfilador apontar travadas.

## 9. Escopo

**Primeira entrega, nesta ordem:**

1. Pastas, `Main`, `run.gd`.
2. Componentes de vida e dano; jogador e um inimigo.
3. `ItemData`, `LootRoller`, coleta e comparação.
4. `Session` e save.
5. Grupos, recriação da área, segundo inimigo e chefe.
6. Exportação para `.exe`, testada já no passo 2 e não só no fim. **Pendência:** os modelos de exportação da 4.8 não estão na pasta padrão deste PC, e a Godot os exige [12].

**Depois:** vários saves, framework de testes, mais áreas com carregamento em segundo plano, estados em nós, verificação automática a cada commit.

**Cortar:** ECS, barramento global, injeção de dependência por framework, árvore de comportamento, banco de dados, criptografia de save, editor de itens próprio.

**Pronto quando:** uma nova espada entra só com `.tres` e catálogo; encerrar o jogo à força durante o farm perde no máximo 10 s; os testes passam sem `SCRIPT ERROR`; o `.exe` carrega todo o catálogo.

## Fontes

Consultadas em 25/12/2026; as páginas `stable` da Godot correspondiam à 4.8.

1. https://docs.godotengine.org/en/stable/tutorials/best_practices/scene_organization.html
2. https://docs.godotengine.org/en/stable/tutorials/best_practices/autoloads_versus_regular_nodes.html
3. https://gameprogrammingpatterns.com/state.html
4. https://docs.godotengine.org/en/stable/tutorials/best_practices/project_organization.html
5. https://docs.godotengine.org/en/stable/classes/class_resource.html
6. https://docs.godotengine.org/en/stable/classes/class_diraccess.html
7. https://www.gdquest.com/library/cheatsheet_save_systems/
8. https://docs.godotengine.org/en/stable/classes/class_json.html
9. https://docs.godotengine.org/en/stable/tutorials/io/data_paths.html
10. https://raw.githubusercontent.com/bitwes/Gut/main/README.md
11. https://raw.githubusercontent.com/godot-gdunit-labs/gdUnit4/master/README.md
12. https://docs.godotengine.org/en/stable/tutorials/editor/command_line_tutorial.html
