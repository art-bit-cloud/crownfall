# 01. Combate e sensação de controle

**Recomendação:** combate de horda em que o jogador aponta e segura um botão. O jogo escolhe o alvo, aproxima o personagem e acerta vários inimigos em arco. A esquiva cancela quase tudo. Sem stamina, sem trava de mira e sem poise.

Legenda: **[Fato]** tem fonte no fim. **[Opinião]** é decisão nossa. **[Medido]** é teste local. **[Teste]** é ponto de partida para calibrar jogando. 1 tick = 1/60 s.

## O que as referências ensinam

- [Fato] Em Diablo 4, a evasão não gasta recurso, só tempo de recarga [1]. O jogador começa com uma carga, e itens podem dar mais [2].
- [Fato] Hades permite ligar e desligar a ajuda de mira no menu [3].
- [Fato] A trava suave vira o personagem para o inimigo próximo ao atacar e deixa o movimento livre, mas não mostra quem será atingido. A trava dura numa horda deixa inimigos fora da tela [4].
- [Fato] Pontuar ângulo e distância, com vantagem para o alvo atual, evita que a mira fique pulando [5].
- [Fato] O buffer guarda o comando até a janela de cancelamento abrir, e um comando novo pode substituí-lo [6].
- [Fato] Sakurai descreve hit stop igual para atacante e alvo, com teto. Ele observa que Dynasty Warriors usa pouco, porque ali se acertam grupos grandes [7].
- [Fato] No "círculo de batalha", o inimigo pede permissão para atacar. O exemplo do artigo libera 2 por vez [8].

## Abordagens comparadas

| | A. Duelo travado | B. Horda com mira assistida (escolhida) |
|---|---|---|
| Alvo | Trava manual, um por vez | Automático, golpe em arco |
| Câmera | Próxima, presa ao alvo | Alta e livre, mostra o grupo |
| Limite de ação | Stamina e compromisso | Só recarga curta |
| A favor | Tensão no um contra um | Fácil, rápido, bom para farmar |
| Contra | Exige estudo e gestão | Pode virar apertar botão sem graça |

[Opinião] B atende à visão do projeto. O risco dela se combate com impacto, habilidades e variação de arma, não com mais regras.

**Avaliação dos cortes:**

| Sistema | Veredito | O que entra no lugar |
|---|---|---|
| Stamina | Cortar | Esquiva com recarga; ataque e corrida livres |
| Trava de mira | Cortar | Mira assistida e anel no chão sob o alvo |
| Poise | Cortar | Uma regra fixa de reação por tipo de inimigo |
| Ataque pesado | Cortar | O botão vira habilidade |

## Controles

| Ação | Teclado e mouse | Controle |
|---|---|---|
| Atacar (segurar repete) | Botão esquerdo | X |
| Habilidade 1 / 2 | Botão direito / Q | RT / RB |
| Esquiva | Espaço | A |
| Câmera | Mouse | Analógico direito |

O personagem já anda em velocidade de corrida. Sem pulo e sem botão de correr.

## Números iniciais [Teste]

| Ação | Início | Ativo | Recuperação | Dano | Forma |
|---|---:|---:|---:|---:|---|
| Golpe 1 | 6 | 3 | 12 | 1,0x | Arco 120°, 2,5 m |
| Golpe 2 | 6 | 3 | 12 | 1,0x | Arco 120°, 2,5 m |
| Golpe 3 | 10 | 4 | 18 | 1,6x | Arco 180°, 3,0 m, empurra |
| Giro (habilidade 1) | 8 | 4 | 14 | 2,0x | Círculo de 3,5 m |
| Investida (habilidade 2) | 6 | 12 | 10 | 2,5x | Corredor de 6 x 2 m |

- **Combo:** após 4 ticks de recuperação sai o próximo golpe; após 8 já dá para andar. O combo zera 30 ticks depois do último golpe.
- **Habilidades:** só recarga, sem mana. Giro 4 s, Investida 7 s. O Giro limpa quem cercou; a Investida entra ou foge. Cancelam o ataque básico na recuperação.
- **Esquiva:** 18 ticks, 4,5 m, invencível nos ticks 1 a 14, recarga de 45 ticks contada do início. Cancela ataque e habilidade a qualquer momento; o golpe ainda não ativo se perde. Atravessa inimigos comuns. Vai para a direção do comando; sem comando, para a frente.
- **Buffer:** uma vaga, 10 ticks, o último comando vence. O prazo congela no hit stop. Segurar ataque é um pedido contínuo, que só vale com a vaga vazia. Limpar ao morrer ou abrir menu.
- **Movimento:** 6 m/s, aceleração de 60 m/s², giro quase imediato.
- **Meta de ritmo:** inimigo comum cai em 2 a 3 golpes e o resistente em 6 a 8, com arma do nível da área.

**Variação de loot:** `attack_speed` (0,85 a 1,25) divide os ticks do ataque, com mínimo de 2 por fase; `reach_mult` (0,9 a 1,3) muda alcance e efeito visual. O combate só lê esses dois valores e o dano final.

## Mira assistida

Calcular ao iniciar cada golpe:

1. Com comando de movimento: candidatos vivos a até 4,5 m e 60° dessa direção, relativa à câmera.
2. Sem comando: o inimigo mais próximo a até 4,5 m, em qualquer direção.
3. Descartar quem está atrás de parede (raio só na camada do mundo).
4. Menor nota vence: `0.7 * angulo/60 + 0.3 * distancia/4.5`, menos 0,15 para o alvo atual. Sem comando, usar só a distância.
5. Girar para o alvo e avançar durante o início, no máximo 2 m, parando a 1,5 m dele. Usar `move_and_slide()`.
6. Sem alvo: golpear na direção do comando ou da frente, com avanço de 0,4 m.

Repetir a busca a cada 6 ticks para o anel no chão. Opção no menu: ajuda ligada (padrão) ou desligada.

## Acerto, reação e impacto

O arco é calculado no espaço, não pela malha da espada. É mais generoso, independe do clipe e o efeito visual mostra a área real.

[Fato] `intersect_shape` devolve no máximo 32 resultados por padrão [9], e o espaço físico só deve ser acessado em `_physics_process()` [10]. [Medido] No Godot 4.8 com Jolt e 40 `Area3D` em volta, o padrão achou 32 e `max_results = 64` achou 40. Áreas movidas só saíram do resultado no tick seguinte; esse atraso de 1 tick é aceitável.

```gdscript
class_name PlayerAttackData extends Resource
@export var clip: StringName
@export var startup: int
@export var active: int
@export var recovery: int
@export var chain_from: int      # ticks de recuperação
@export var move_from: int
@export var damage_mult := 1.0
@export var radius := 2.5
@export var arc_deg := 120.0     # 360 = círculo
@export var knockback := 0.0     # metros
@export var hit_stop := 2
@export var next: PlayerAttackData
```

```gdscript
# a cada tick ativo; already_hit zera ao iniciar o golpe
# query: collide_with_areas = true, collide_with_bodies = false
for hit in space.intersect_shape(query, 64):
    var target := (hit.collider as Hurtbox).actor
    var to := target.global_position - global_position
    to.y = 0.0
    if target in already_hit: continue
    if to.length() > 0.5 and forward.angle_to(to) > deg_to_rad(arc_deg * 0.5): continue
    if wall_between(target): continue
    already_hit.append(target)
    target.receive_hit(attack, self)
```

A Investida usa caixa em vez de cilindro e ignora o teste de ângulo. Camadas: 1 mundo, 2 jogador, 3 inimigos, 4 hurtbox do jogador, 5 hurtbox inimiga.

**Reação [Teste]:**

| Alvo | Ataque básico | Habilidade |
|---|---|---|
| Comum | Interrompe | Interrompe e arremessa |
| Resistente | Só pisca | Interrompe |
| Chefe | Só pisca | Só pisca |
| Jogador | Golpe comum não interrompe | Golpe forte derruba por 20 ticks |

Todo dano deixa o jogador invencível por 20 ticks. Na queda, a invencibilidade dura até 20 ticks após levantar.

**Hit stop:** 2 ticks nos golpes 1 e 2; 4 no golpe 3, nas habilidades e no crítico; teto de 5. Vale uma vez por ataque, não por inimigo. Congela o jogador e os atingidos com contador próprio, nunca `Engine.time_scale`. A vibração é só do modelo.

**Morte do comum:** a colisão some no mesmo tick, o corpo é lançado e o loot salta na hora, sem esperar a animação. Clarão, som e número de dano completam o retorno. Agrupar sons iguais no mesmo tick.

## Luta contra grupos

- Grupos de 5 a 8, com até 12 inimigos ativos [Teste].
- O `CombatDirector` libera 2 ataques corpo a corpo por vez, com inícios separados por pelo menos 20 ticks. A permissão volta ao terminar, morrer, ser interrompido ou perder alcance.
- Inimigo fora da tela não inicia ataque.
- Aviso mínimo: 36 ticks no comum, 48 no resistente e no chefe. Ataque em área mostra no chão a forma exata do dano.
- Quem espera continua se mexendo ao redor, para a horda parecer viva.

## Câmera

Pivô a 1,4 m, `SpringArm3D` de 7 m (9 m no chefe), inclinação inicial de -35°, limites de -60° a -15° [Teste]. O braço colide só com o mundo. Atualizar a rotação do mouse em `_process()`. Tremor só no golpe 3, habilidades e golpes do chefe, com opção de 0 a 100%.

## Escopo

- **Primeira entrega:** combo de 3, duas habilidades, esquiva, mira assistida, regra de reação, hit stop, permissões de ataque e tela de depuração com arcos, ticks e alvo.
- **Depois:** segundo tipo de arma, mais habilidades, segunda carga de esquiva como loot, câmera que ajuda a enquadrar o chefe no controle.
- **Cortar:** stamina, trava de mira, poise, bloqueio, aparo, ataque carregado, pulo, combate aéreo, dano por parte do corpo, mana, custo por errar.

## Ordem e aceite

1. Cápsula: movimento, câmera, esquiva e buffer.
2. Combo e mira contra 8 bonecos parados.
3. Inimigo comum em grupo, hit stop e loot saltando.
4. Habilidades, resistente e chefe. Só então os modelos finais.

**Testes automáticos:** um golpe fere cada alvo uma vez; 40 alvos em volta são todos atingidos pelo Giro; a parede bloqueia; a invencibilidade cobre exatamente os ticks 1 a 14; o buffer expira; hit stop não soma; permissão sempre volta quando o inimigo morre; 12 inimigos ativos a 60 FPS.

**Teste humano:** cinco pessoas jogam sem explicação. Aceitar se todas limparem o primeiro grupo, ninguém reclamar de golpe no vazio e a maioria quiser enfrentar outro grupo. Se não, ajustar mira e impacto antes de criar conteúdo.

## Fontes

1. https://diablo4.wiki.fextralife.com/Evade (wiki de fãs)
2. https://www.gamepressure.com/diablo-iv/how-to-increase-evade/z2109ec
3. https://outsidergaming.com/?p=17521
4. https://critpoints.net/2015/05/24/what-is-your-ideal-form-of-lock-on-in-action-games/ (opinião de crítico)
5. https://ravenwhisp.github.io/Ravenwhisp/blog/implementing-directional-target-selection-for-player-combat
6. https://www.gamedeveloper.com/game-platforms/combat-canceled-i-god-of-war-i-action-game-design
7. https://sourcegaming.info/2015/11/11/thoughts-on-hitstop-sakurais-famitsu-column-vol-490-1/
8. https://code.tutsplus.com/battle-circle-ai-let-your-player-feel-like-theyre-fighting-lots-of-enemies--gamedev-13535t
9. https://docs.godotengine.org/en/stable/classes/class_physicsdirectspacestate3d.html
10. https://docs.godotengine.org/en/stable/tutorials/physics/ray-casting.html
