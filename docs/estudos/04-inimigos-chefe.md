# 04. Inimigos e chefe

**Decisão:** bandos de 6 a 10 inimigos fracos, que caem em 1 a 3 golpes, com um elite ocasional que sempre solta item. A IA é uma máquina de estados (FSM) curta em GDScript, com um `EncounterDirector` que limita quantos atacam ao mesmo tempo. O chefe usa a mesma base, com duas fases e três ataques.

**[Fato]** tem fonte no fim. **[Opinião]** é recomendação deste estudo. **[Teste]** é ponto de partida para ajustar jogando. Nada foi implementado nem medido ainda.

## 1. O que a pesquisa mostra

- **[Fato]** No patch 1.0.4 de Diablo III, a Blizzard anunciou que reduziria a distância entre monstros comuns e elites: comuns com quatro vezes mais chance de soltar item mágico ou raro, elites com menos vida, fim da cura total e do afixo de capangas invulneráveis [1].
- **[Fato]** O diretor do jogo disse aceitar que o jogador atropele os monstros [2].
- **[Fato]** Um jogador de Path of Exile 2 critica bandos em que quase todos são perigosos e sugere uma ou duas ameaças reais com 5 a 12 inimigos que morrem num golpe [3]. É opinião de fórum, não dado do estúdio.
- **[Fato]** Em Kingdoms of Amalur: Reckoning, um gerente central dava peso a cada criatura e a cada ataque, limitados por uma capacidade do jogador. Subir a dificuldade aumentava a capacidade, sem refazer os pesos [4].
- **[Fato]** Um artigo sobre telegraph lembra que o jogador não evita dano que não vê chegar; em projéteis, sugere somar partículas, som e clarão [5].

**[Opinião]** Para nós: comum também precisa pagar bem, elite não pode virar esponja de dano, e o perigo vem de poucos ataques claros, não da soma de todos.

## 2. Abordagens comparadas

| Critério | A. FSM própria + diretor | B. Behavior tree (LimboAI) |
|---|---|---|
| Custo inicial | Baixo | Médio: plugin e editor novos |
| Inimigos de 1 ou 2 ataques | Natural | Mais estrutura que o necessário |
| Muitos comportamentos | Transições se multiplicam | Forte: subárvores reutilizáveis [6] |
| Dependência | Nenhuma | Plugin; a versão 1.9.0 suporta Godot 4.8 [7] |

**[Opinião]** Vence A. Reavaliar B se passarmos de cinco comportamentos realmente diferentes.

## 3. Arquitetura

```text
Enemy (CharacterBody3D)
├─ Visual (modelo + AnimationPlayer)
├─ NavigationAgent3D
├─ StateMachine
├─ Hurtbox (Area3D)
└─ AttackOrigin (Marker3D)
EncounterDirector (um por área): vagas de ataque, vivos, reciclagem
```

```gdscript
class_name EnemyData extends Resource
@export var max_hp := 30
@export var move_speed := 4.0
@export var aggro_range := 14.0
@export var preferred_range := Vector2(0.0, 1.6)  # mín., máx. em metros
@export var flinches := true
@export var attacks: Array[EnemyAttack]
@export var loot_rank: StringName = &"common"     # common, elite, boss

class_name EnemyAttack extends Resource           # em arquivo próprio
@export var animation: StringName
@export var use_range := Vector2(0.0, 1.8)
@export var windup := 0.5
@export var active := 0.12
@export var recovery := 0.8
@export var cooldown := 2.0
@export var damage := 6
@export var cost := 1
@export var min_phase := 1
```

O formato de `EnemyAttack` deve ser unificado com o `AttackData` do estudo de combate. Os tempos mandam; a animação se ajusta a eles.

| Estado | O que faz | Sai para |
|---|---|---|
| Idle | Parado no posto | Chase, com o bando inteiro |
| Chase | Vai até a faixa preferida | Wait |
| Wait | Encara o jogador, anda de lado, pede vaga | Attack, se houver vaga; Chase, se ele se afastar |
| Attack | Windup, ativo, recovery | Wait |
| Hurt | Interrompe tudo por 0,25 s **[Teste]** | Chase |
| Return | Volta ao posto se o jogador passar de 30 m **[Teste]** | Idle |
| Dead | Emite `died`, animação curta, reciclagem | — |

- Prioridade: `Dead > Hurt > demais`.
- O `exit()` de Attack sempre desliga o golpe e devolve a vaga, inclusive em morte.
- `died(data, position)` sai **uma vez**; o sistema de loot decide o que cai. A IA não conhece tabela de itens.

**Percepção:** só distância, a cada 0,2 s com atraso aleatório **[Teste]**. Um viu ou levou dano, o bando todo ataca. Sem cone de visão, sem furtividade. Paredes são resolvidas pelo desenho: bandos ficam em salas próprias.

## 4. Grupos gostosos de derrotar

- **Composição por bando [Teste]:** 5 a 7 corpo a corpo e 1 a 3 à distância. Teto de 12 ativos, ou 16 se o perfilador permitir.
- **Vagas:** capacidade 3; golpe comum custa 1, pesado custa 2; 0,25 s entre inícios de ataque **[Teste]**. Os demais cercam e se mexem, para o bando parecer vivo.
- **Aglomerar é bom:** o golpe do jogador atinge todos no arco, então quem espera fica a 2–3 m, dentro do alcance de um avanço.
- **Todo comum reage a todo golpe:** clarão, recuo e som. Na morte, é arremessado na direção do golpe e some em até 1,5 s **[Teste]**. O loot salta na hora, sem esperar a animação.
- **Ritmo:** o próximo bando fica a menos de 8 s de corrida **[Teste]**.
- Inimigo fora da tela não inicia ataque à distância.

## 5. Elites

Elite não é um terceiro modelo: é um dos dois inimigos com `EliteModifier`.

- Escala 1,35, contorno dourado e barra de vida. **[Teste]** Vida x5, dano x1,5; meta de 5 a 8 s para matar.
- Não é interrompido por golpe comum, mas pisca e faz som, para o ataque nunca parecer inútil.
- **Um afixo por vez.** Primeira entrega: *Veloz* (movimento +25%) e *Explosivo* (ao morrer, círculo no chão e explosão após 1,2 s) **[Teste]**. A explosão não destrói loot.
- Sempre acompanha um bando. Um a cada dois ou três bandos **[Teste]**.
- **Solta 1 item garantido**, com chance maior de raridade alta. Sugestão ao estudo de itens **[Teste]**: comum 10%, elite 100%, chefe 2 itens, um deles de raridade alta.
- Proibidos: invulnerável, cura total, reflexo de dano, controle que tira o comando do jogador.

Conta de uma volta **[Teste]**: 6 bandos de 8, sendo 2 elites, dão 46 comuns. Média de 4,6 + 2 + 2 = **cerca de 9 itens**.

## 6. Telegraph

- Comum: braço erguido e som, 0,5 s. Pesado: também marca o chão com a área exata, 0,9 s ou mais **[Teste]**.
- Uma linguagem só: **marca no chão = saia daí**. Forma e som acompanham a cor.
- O giro trava 0,15 s antes do golpe **[Teste]**.
- Sem fintas, sem atrasos enganosos, sem leitura do botão do jogador.

## 7. Navegação no Godot

**[Fato]** Documentação oficial [8][9]:

- Chamar `get_next_path_position()` uma vez por tick de física e parar após `is_navigation_finished()`.
- Não consultar caminho em `_ready()`; o mapa pode não ter sincronizado.
- Só mudar `target_position` quando o alvo andar o bastante, e não atualizar todos no mesmo quadro.
- Gerar a malha a partir de colisões simples, não das malhas visuais.
- Avoidance não altera o caminho e ignora a malha e a física.

**[Opinião]** Malha estática gerada no editor. Novo alvo se o jogador andar mais de 1 m, no máximo a cada 0,3 s, escalonado **[Teste]**. Avoidance desligado: inimigos não colidem entre si e uma repulsão simples em código os separa. Com 12, comparar todos os pares é barato. Reciclar corpos e efeitos evita engasgo ao criar o bando. Se o perfilador acusar `move_and_slide()`, reduzir primeiro a frequência dos inimigos distantes.

## 8. Fichas **[Teste]**

Referência: jogador com 100 de vida e golpe de 20, sem melhorias. Nomes provisórios.

### Ossada Errante (corpo a corpo, a massa)

Vida 30 (2 golpes; 1 quando o equipamento melhora). Velocidade 4,0 m/s.

| Ataque | Alcance | Windup / ativo / recovery | Dano | Custo |
|---|---|---|---|---|
| Pancada | 0–1,8 m | 0,50 / 0,12 / 0,80 s | 6 | 1 |
| Salto (só elite) | 2–5 m, marca de 1,5 m | 0,90 / 0,15 / 1,20 s | 12 | 2 |

### Lança-Brasa (à distância, o alvo prioritário)

Vida 20 (1 golpe). Velocidade 3,0 m/s, faixa preferida de 6 a 10 m. **Não foge**: alcançá-lo é a recompensa.

| Ataque | Alcance | Windup / recovery | Dano | Custo |
|---|---|---|---|---|
| Brasa reta, 9 m/s | 3–12 m | 0,80 / 1,50 s | 8 | 1 |
| Leque de três (só elite) | 3–10 m | 1,00 / 1,80 s | 8 cada, máx. 1 acerto | 2 |

Os danos dos ataques de elite são a base, antes do x1,5.

### Chefe: O Coveiro-Mor

Meta: 90 a 120 s, vencível na primeira ou segunda tentativa. Vida 1.800, supondo cerca de 18 de dano por segundo efetivo; recalcular com o dano real. Velocidade 3,0 m/s. Não é interrompido.

| Ataque | Fase | Área | Windup / ativo / recovery | Dano |
|---|---|---|---|---|
| Varredura | 1 | Arco frontal, 3,5 m | 0,80 / 0,15 / 1,20 s | 15 |
| Investida | 1 | Faixa de 8 m | 1,00 / 0,50 / 1,60 s | 20 |
| Pancada no chão | 2 | Círculo de 5 m | 1,30 / 0,20 / 2,00 s | 25 |

- **Fase 1 (100 a 50%):** um ataque por vez, 1,0 s de intervalo.
- **Transição, uma vez:** termina o golpe, ruge por 1,5 s invulnerável e chama 5 Ossadas. Elas têm chance normal de soltar cura, se o estudo de itens adotar isso.
- **Fase 2 (50 a 0%):** soma a pancada; intervalo de 0,7 s. Os windups não encurtam. Com capangas vivos, a capacidade deles é 1.
- **Escolha:** filtrar por fase, alcance e recarga; sortear; não repetir o mesmo ataque três vezes.
- **Morte:** 0,5 s de câmera lenta e chuva de loot. Capangas morrem junto.
- **Derrota do jogador:** a luta reinicia, com retorno junto à porta e sem perder item.
- **Farm:** o chefe volta a cada nova volta pela área.

## 9. Escopo

**Entra:** FSM, dois inimigos, elite com dois afixos, diretor, reciclagem, chefe de duas fases, malha estática, overlay de depuração (estado, vagas, vivos).

**Depois, nesta ordem:** criatura do tesouro, que foge e solta loot (**[Fato]** Diablo tem uma que foge e escapa por portal [10]; criar versão própria); mais afixos; inimigo com escudo; segundo chefe; LimboAI.

**Cortar:** furtividade, cone de visão, barra de postura, cobertura tática, facções, IA que aprende, chefe com quebra-cabeça.

**Arte:** **[Fato]** KayKit Skeletons é CC0 e tem quatro esqueletos gratuitos; o Golem é da versão paga [11]. O pacote gratuito de animações, também CC0, inclui golpes, magia e versões para esqueletos [12]. **[Opinião]** Usar o esqueleto simples, o mago e, para o chefe, o guerreiro ampliado com arma refeita no Blender.

## 10. Ordem e aceite

1. Ossada em sala cinza. 2. Bando de 8 com diretor. 3. Lança-Brasa. 4. Elite e sinal de loot. 5. Chefe. 6. Ajuste.

- Matar um inimigo em qualquer ponto do ataque não deixa golpe ativo nem vaga presa.
- `died` sai uma vez, mesmo com dois acertos no mesmo tick.
- O custo ativo nunca passa da capacidade.
- A transição do chefe ocorre uma vez; dano que cruza 50% não a pula, e dano letal mata direto.
- 12 ativos com efeitos e loot a 60 FPS em 1080p, medidos no .exe em PC mediano.
- Teste com pessoas: identificam o elite sem explicação e querem dar outra volta.

## Fontes

Abertas nesta revisão, salvo indicação.

1. https://www.engadget.com/2012-08-10-blizzard-releases-details-for-diablo-iiis-big-1-0-4-patch.html
2. https://www.pcgamer.com/au/diablo-3-patch-1-04-interview-with-jay-wilson-and-andrew-chambers (só o início estava legível)
3. https://pathofexile.com/forum/view-thread/3746934
4. https://www.gameaipro.com/GameAIPro/GameAIPro_Chapter28_Beyond_the_Kung-Fu_Circle_A_Flexible_System_for_Managing_NPC_Attacks.pdf
5. https://www.gamedeveloper.com/design/enemy-attacks-and-telegraphing
6. https://www.gamedeveloper.com/programming/behavior-trees-for-ai-how-they-work (herdada da versão anterior, não reaberta)
7. https://github.com/limbonaut/limboai/releases
8. https://docs.godotengine.org/en/stable/tutorials/navigation/navigation_using_navigationagents.html
9. https://docs.godotengine.org/en/4.8/tutorials/navigation/navigation_optimizing_performance.html
10. https://purediablo.com/diablo4/Treasure_Goblin
11. https://kaylousberg.itch.io/kaykit-skeletons
12. https://kaylousberg.itch.io/kaykit-character-animations
