# 03. Loot, farm e economia

**Recomendação:** muita recompensa pequena, pouco item inútil na mão. Três espaços de equipamento, **um único número por item (Poder)**, quatro cores, sorteio com proteção contra azar e reciclagem automática do que for pior. Morrer não tira nada.

Legenda: **[Fato]** tem fonte no fim; **[Opinião]** é decisão nossa; **[Teste]** é número inicial para calibrar jogando.

## 1. O que as referências mostram

- **[Fato]** Segundo wiki de fãs, Diablo 3 tem um contador oculto que evita passar cerca de duas horas jogadas sem um lendário; ele só anda com eventos que poderiam dar um, como matar e abrir baús [1].
- **[Fato]** A revisão de loot do mesmo jogo, conforme a imprensa, trocou volume por itens mais raros e adequados à classe [2]. A wiki cita lendário garantido na primeira morte de certos chefes [3].
- **[Fato]** Em Minecraft Dungeons há três raridades [4], e equipamento velho vira esmeraldas, com valor conforme raridade e nível [5].
- **[Fato]** Os orbes de vida de Diablo 3 caem de inimigos e foram criados para reduzir o peso das poções [6]. O jogo depois adotou uma poção que não acaba [7].
- **[Fato]** Em mods e jogos com feixes de loot, a intensidade costuma subir com a raridade [8][9].

**[Opinião]** Aproveitamos quatro ideias: chance com garantia, lixo que vira progresso, cura que mantém o jogador avançando e festa proporcional à raridade.

## 2. Abordagens comparadas

| | A. Sorteio puro, vários atributos | B. Poder único com proteção (escolhida) | C. Itens fixos |
|---|---|---|---|
| Emoção | Alta, com secas longas | Alta, com seca limitada | Só na primeira vez |
| Comparar | Exige pensar | Seta verde ou nada | Fácil |
| Repetir a área | Sim | Sim | Não há motivo |
| Custo | Alto balanceamento | Médio | Baixo |

## 3. Regras

### Equipamento

Arma dá Ataque, Armadura dá Vida, Amuleto dá metade de cada. O jogador só vê **Poder**:

`Poder = arredonda(100 × 1,12^(nível − 1) × raridade × qualidade)` **[Teste]**

| Raridade | Cor e forma | Multiplicador | Peso no sorteio |
|---|---|---|---|
| Comum | Branco, círculo | 1,00 | 62 |
| Raro | Azul, losango | 1,12 | 28 |
| Épico | Roxo, estrela | 1,25 | 9 |
| Lendário | Laranja, coroa | 1,40 | 1 |

- O item nasce no nível do jogador, limitado pelo teto da área (7 no início). Qualidade varia de 0,95 a 1,05; no lendário é sempre 1.
- **O lendário acompanha o nível do jogador** e traz um efeito automático. O melhor épico chega a 1,3125, abaixo de 1,40. Logo, a seta nunca manda trocar um lendário por algo sem efeito.
- Primeira entrega: um lendário por espaço. Arma: todo 4º golpe explode em área. Armadura: ser atingido solta uma onda que empurra, com recarga de 8 s. Amuleto: pegar orbe de vida acelera o ataque por 4 s.
- Lendário repetido vira **estrela**: +5% de Poder, até 5. Depois disso, vira ouro.

### Quedas

| Origem | Item | Ouro | Orbe de vida | Pontos de lendário |
|---|---|---|---|---|
| Inimigo comum | 18% | 5 | 10% | 1 |
| Inimigo forte | 45% | 12 | 30% | 2 |
| Baú | 1, Raro ou melhor | 40 | não | 5 |
| Chefe | 3, Raro ou melhor | 150 | não | 25 |

Todos os valores são **[Teste]**. Ouro cai sempre, então nenhuma morte de inimigo fica vazia.

### Proteção contra azar

1. **Item:** no 7º inimigo seguido sem item, cai um. Com grupos de 5, nunca há dois grupos seguidos sem item.
2. **Espaço fraco:** metade dos itens é dirigida ao espaço de menor Poder.
3. **Melhoria:** após 5 itens sem melhora, o seguinte é gerado para superar o espaço mais fraco, subindo no máximo até Épico. Não vale se esse espaço já tiver lendário; aí o progresso vem de nível, estrelas e ouro.
4. **Lendário:** ao somar 250 pontos, o próximo item é lendário e o contador zera. O chefe garante um na **primeira** vitória.

Os contadores ficam no save. Não mostrar temporizador nem usar prazo real.

### Queda, coleta e comparação

- **Comum:** brilho curto, som seco. **Raro:** feixe baixo, nota dupla. **Épico:** feixe alto, acorde. **Lendário:** feixe até o céu, som exclusivo, clarão e 0,25 s de câmera lenta. Oferecer opção de reduzir clarões.
- O feixe explode uma vez e depois fica calmo. A forma do ícone repete a informação da cor.
- Ouro e orbes voam ao jogador a 4 m. Itens ficam 0,6 s no chão (lendário, 1,2 s) e também voam. O que sobrar a mais de 25 m é coletado sozinho; orbes somem após 15 s.
- **Melhor:** cartão "Espada rara, +18% de Poder", seta verde e um botão para equipar, por 6 s, sem pausar. Se ignorado, vai ao inventário. Opção "equipar melhores automaticamente", desligada por padrão.
- **Igual ou pior:** vira ouro na hora, com um "+12" discreto. O item substituído também.
- Valor de reciclagem: 5, 12, 30 e 100 por raridade.
- Inventário: 3 espaços e 20 vagas, com botões "Equipar melhores" e "Reciclar piores". Cheio, recicla o de menor Poder; lendário nunca é reciclado sem passar pelas estrelas.

### Ouro

Uso único: melhorar o **espaço**, no acampamento, com +4% por nível, até 5. O bônus permanece ao trocar de item, então nunca se gasta no item errado. Custos: 100, 130, 169, 220 e 286, ou 905 por espaço e 2.715 no total.

### Cura e morte leve

- Orbe cura 15%. Abaixo de 35% de vida, a chance de orbe dobra.
- Poção infinita em um botão: cura 50%, recarga de 20 s, sem travar o movimento.
- Morte: volta em até 3 s ao último ponto seguro, com vida cheia. **Não perde ouro, item nem nível.** Inimigos mortos continuam mortos; o chefe recomeça com vida cheia.
- Loot no chão é coletado antes do retorno. Inimigos só reaparecem ao escolher "Repetir área".

## 4. Taxa de recompensa

**Limite deste estudo:** a simulação aleatória com 10 mil jogadores foi interrompida antes de dar resultado. Os números abaixo são **conta de valor esperado**, não simulação nem teste.

Cenário: 12 grupos de 5 (48 comuns, 12 fortes), 4 baús e chefe; 12 min na primeira vez e 8 min ao repetir.

| Medida por passada | Sem proteção | Com proteção |
|---|---|---|
| Itens de inimigos | 48×0,18 + 12×0,45 = 14,0 | cerca de 16 a 17 |
| Baús e chefe | 7 | 7 |
| **Total** | **21** | **cerca de 23 a 24** |
| Itens/min em 12 min | 1,75 | cerca de 2,0 |
| Itens/min em 8 min | 2,6 | cerca de 2,9 |

- Eventos de ouro: 65 por passada, ou 5,4 por minuto na primeira vez.
- Raridades na primeira passada: perto de 10 comuns, 9 raros, 3 épicos e 1 a 2 lendários.
- Um grupo isolado sem item ocorre em cerca de 25% dos casos (0,82⁴ × 0,55), por isso a regra 1.
- Pontos de lendário: 48 + 24 + 20 + 25 = **117 por passada**. Partindo de zero, a garantia chega no início da terceira passada.
- Ouro direto: 240 + 144 + 160 + 150 = 694. Com reciclagem, perto de 900: umas 7 melhorias de espaço, e todas em cerca de 3 passadas.

**Meta [Teste]:** um item a cada 30 s e uma melhoria a cada 90 s na primeira passada. A frequência de melhorias **ainda não foi verificada** e deve ser a primeira medida na simulação. Se faltar melhoria, reduzir a regra 3 de 5 para 3 itens antes de aumentar as quedas.

## 5. Dados

Definição (`Resource`, somente leitura) separada da instância sorteada. **[Fato]** Recursos carregados são compartilhados [10]; nunca grave o sorteio no `.tres`.

```gdscript
class_name ItemData extends Resource
enum Slot { WEAPON, ARMOR, AMULET }
enum Rarity { COMMON, RARE, EPIC, LEGENDARY }
@export var id: StringName        # não muda depois de entrar em um save
@export var display_name: String
@export var slot: Slot
@export var rarity: Rarity
@export var icon: Texture2D
@export var mesh: PackedScene     # vazio no amuleto
@export var effect_id: StringName # só lendário
```

```gdscript
class_name ItemInstance extends RefCounted
var data: ItemData
var level: int = 1
var quality: float = 1.0
var stars: int = 0

func power(player_level: int, cfg: LootConfig) -> int:
	var legendary := data.rarity == ItemData.Rarity.LEGENDARY
	var lv := player_level if legendary else level
	var q := 1.0 + 0.05 * stars if legendary else quality
	return roundi(100.0 * pow(1.12, lv - 1) * cfg.rarity_mult[data.rarity] * q)
```

- `LootConfig` (`.tres`): pesos, multiplicadores, limites, ouro e custos. Nada fixo no código.
- `DropTable` (`.tres`, uma por origem): `item_chance`, `item_count`, `min_rarity`, `gold`, `orb_chance`, `legendary_points`.
- `LootRoller`: classe sem cena, recebe `RandomNumberGenerator` e `LootState` (`kills_without_item`, `items_without_upgrade`, `legendary_points`, `boss_first_kill`). Usa `rand_weighted()`, que sorteia um índice conforme os pesos [11].
- Ordem: decidir se cai, aplicar garantias, escolher raridade e espaço, sortear qualidade, atualizar contadores **uma vez**.
- `Inventory.receive(item)` devolve `UPGRADE`, `RECYCLED` ou `STAR`; a interface reage por sinal. O bônus do espaço multiplica os dois lados, portanto não entra na comparação.
- Save em JSON: `id`, `level`, `quality`, `stars`, ouro, níveis dos espaços e `LootState`. **[Fato]** JSON não distingue inteiro de decimal [12]: converter com `int()` e validar limites. Salvar após chefe, baú, compra e a cada grupo derrotado.

Os trechos são propostas; ainda não foram executados.

## 6. Escopo

**Primeira entrega:** tudo da seção 3, com 4 modelos de espada (um por raridade), armaduras por troca de cor e amuletos só com ícone. São 12 definições: 3 espaços × 4 raridades.

**Depois:** mais efeitos lendários, repetição mais difícil com teto de nível +2, inimigo-tesouro raro, coleção de lendários e outros tipos de arma.

**Cortar:** atributos secundários, conjuntos, encaixes, identificação, durabilidade, peso, comércio, crafting, várias moedas, perda ao morrer, recompensa diária e qualquer compra real.

## 7. Testes de aceite

1. Sete inimigos sem item: o sétimo sempre solta um, inclusive após salvar e reabrir.
2. A 250 pontos, o próximo item é lendário e o contador zera uma só vez.
3. Nenhum épico supera um lendário no nível atual do jogador.
4. Morrer não altera ouro, itens, nível nem contadores.
5. Item pior vira ouro uma única vez; inventário cheio nunca apaga lendário.
6. Com jogadores: em 2 segundos, a pessoa sabe se o item é melhor? Ela escolhe repetir a área sem ser convidada?

## Fontes

Consultadas em 25/12/2026. As fontes 1 a 9 foram lidas pelos trechos exibidos na busca, exceto a 4; várias são wikis, fóruns ou guias, portanto secundárias. A 10 vem da versão anterior deste estudo e não foi reaberta.

1. https://diablowiki.net/Pity_timer
2. https://escapistmagazine.com/?p=97946
3. https://diablo.fandom.com/wiki/Loot_2.0
4. https://minecraft.wiki/w/Dungeons:Item
5. https://www.windowscentral.com/minecraft-dungeons-guide-how-salvage-old-equipment-emeralds
6. https://diablo.fandom.com/wiki/Health_globes
7. https://pcgamer.com/diablo-3s-220-patch-adds-bottomless-health-new-treasure-goblins
8. https://forums.crateentertainment.com/t/ressource-grimloot-collection-of-loot-vfx-and-sfx/93757
9. https://runescape.wiki/w/Lootbeams
10. https://docs.godotengine.org/en/stable/tutorials/scripting/resources.html
11. https://docs.godotengine.org/en/stable/classes/class_randomnumbergenerator.html
12. https://docs.godotengine.org/en/stable/classes/class_json.html
