---
name: "rpg-combate-impacto-vfx"
description: "Use ao criar ou ajustar golpes, impacto, animação de personagem, IA de ataque, aura, rastro de espada ou efeitos visuais do RPG de ação em Godot 4.8."
---

# Combate, impacto e efeitos do RPG de ação (Godot 4.8)

Objetivo: a energia do Cabal Online (golpes encadeados, rastros enormes, aura, arma que brilha) em um jogo que não exige pensar. Pegue a sensação, nunca nomes, arte ou personagens.

**Quem manda:** pedido da pessoa, depois `docs/GDD.md`, depois `PROMPT.md`, depois esta skill. Números marcados (início) são ponto de partida: mude um por vez e registre no GDD.

## Do Cabal para este jogo

| No Cabal | Aqui | Não fazer |
|---|---|---|
| Barra de combo com tempo certo | Segurar o botão encadeia 3 golpes. Acertos seguidos deixam o rastro mais claro e o som mais agudo, e somem sem punir | Barra com erro, SP, mana |
| Habilidades espalhafatosas | Arcos grandes e frios, do tamanho real do acerto | Tela cheia de clarão |
| Aura e modo de batalha | Aura fraca parada, pico no Giro, na Investida e ao subir de nível | Transformação, medidor |
| Brilho do +15 | Matiz mostra raridade, intensidade mostra reforço | Falha ou quebra de item |

Aura, brilho por reforço e sequência de acertos são ideias novas: pela seção 9 do PROMPT.md, confirme com a pessoa o que sai em troca antes de implementar.

## Regras que mais mudam o resultado

1. **O contador de ticks manda no acerto.** O clipe se ajusta a ele. Nunca cause dano por trilha de animação ou malha da espada.
2. **Pausa de impacto é contador**, no herói e em quem foi atingido, uma vez por ataque. O resto do bando continua.
3. **Esquiva zera a pausa na hora.** O comando guardado não envelhece durante a pausa.
4. **Consulte em todos os ticks ativos** e guarde quem já foi atingido. Um tick só perde quem entra andando.
5. **O arco conta o raio do alvo.** Testar só o centro erra inimigo encostado no herói.
6. **Tremor uma vez por ataque**, não por inimigo.
7. **Sem root motion.** O código manda na distância.
8. **`Engine.time_scale` não desacelera contador de tick.** Na morte do chefe, congele o combate antes da câmera lenta.

## Tempos (início)

| Ataque | Preparo | Ativo | Volta | Encadeia em | Pausa | Empurrão |
|---|---:|---:|---:|---:|---:|---:|
| Combo 1 e 2 | 6 | 3 | 13 | 12 | 3 | 0,6 m |
| Combo 3 | 10 | 4 | 20 | 28 | 6 | 1,5 m |
| Giro | 8 | 6 | 16 | 22 | 5 | 1,5 m |
| Investida | 6 | 14 | 14 | 26 | 5 | 1,2 m |

- Golpe que mata: +2 ticks de pausa, teto de 8.
- Se parecer atrasado, corte o preparo antes de mexer em efeito.
- Morte: `died` uma vez, solta a vaga de ataque, desliga hurtbox, solta o loot e só então arremessa (9 m/s para longe, 5 m/s para cima, gravidade 22).

```gdscript
class_name MeleeMath
extends RefCounted

static func in_arc(origin: Vector3, facing: Vector3, target: Vector3, radius: float, reach: float, arc_deg: float) -> bool:
	var to: Vector3 = target - origin
	to.y = 0.0
	var dist: float = to.length()
	if dist - radius > reach:
		return false
	if dist <= radius:
		return true
	var slack: float = asin(clampf(radius / dist, 0.0, 1.0))
	return facing.angle_to(to) <= deg_to_rad(arc_deg) * 0.5 + slack

## Menor é melhor. INF = não serve. Escolha só quando um ataque começa.
static func aim_score(origin: Vector3, aim: Vector3, target: Vector3, is_current: bool) -> float:
	const MAX_DIST: float = 4.5
	const MAX_ANGLE: float = deg_to_rad(60.0)
	var to: Vector3 = target - origin
	to.y = 0.0
	var dist: float = to.length()
	if dist > MAX_DIST:
		return INF
	var angle: float = 0.0 if dist < 0.01 else aim.angle_to(to)
	if angle > MAX_ANGLE:
		return INF
	return 0.65 * angle / MAX_ANGLE + 0.35 * dist / MAX_DIST - (0.15 if is_current else 0.0)
```

Consulta: esfera com `intersect_shape(query, 64)`, `collide_with_areas = true`, máscara só da hurtbox inimiga. Depois `in_arc`, depois um raio contra o cenário para a parede bloquear.

## Bando e avisos

- Diretor: 2 corpo a corpo + 1 à distância, 20 ticks entre inícios (início). Os outros cercam e andam; anel parado parece defeito.
- Só dê a vaga a quem está na tela. Soltar a vaga duas vezes tem de ser seguro: fim do ataque, tonteio, morte e `tree_exiting`. Ponha um prazo máximo que avise no log.
- Aviso no chão: Ossada 36 ticks, Lança-Brasa 45, Capataz 48, chefe 54 a 72 (início). A forma desenhada vem do mesmo dado do dano, com o dano 0,15 m menor.
- O enchimento chega à borda no tick do dano. Não pisca. Se o ataque foi cancelado, a marca some em 4 ticks.

## Animação

- Use `AnimationMixer` em `ANIMATION_CALLBACK_MODE_PROCESS_MANUAL` e chame `advance()`. Não chamar é a pausa.
- `play()` no clipe que já toca não reinicia. Use `stop()` e `play()`: é o defeito clássico do "segundo golpe sem animação".
- Ajuste cada clipe em dois pedaços, antes e depois da pose de impacto. Acima de 3x, comece mais tarde no clipe.
- Pé deslizando: `velocidade do clipe = velocidade real / velocidade natural`. O `Running_A` do KayKit 1.0 acompanha cerca de 3,6 m/s, então 6 m/s pede uns 1,67x. Meça também os clipes feitos a partir de vídeo.
- `Idle` e corrida podem importar sem loop. Confira.
- Inimigos usam `AnimationPlayer`. O herói só precisa de `AnimationTree` para beber poção correndo.
- Misturas: para ataque 0,03 a 0,05 s; ataque para corrida 0,12 a 0,15 s (início).
- Capa com `SpringBoneSimulator3D` precisa de uma corrente de ossos. Sem ossos, use balanço no shader.
- Mixamo não permite repassar os arquivos crus. Prefira CC0 e registre em `assets/LICENCAS.csv`.

## Efeitos

**Dono de cada cor**

| Dono | Cor | Energia máxima |
|---|---|---:|
| Perigo | (1.0, 0.27, 0.04) | 1,5 |
| Herói | branco com borda ciano (0.10, 0.80, 0.90) | 3 |
| Raro, Épico | azul, roxo | 2 |
| Lendário | ouro (1.0, 0.78, 0.2) | 1,3; núcleo branco 3 |
| Morte de inimigo | verde-azulado | 2 a 3 |

- Laranja muito forte vira dourado na tela e se confunde com lendário. Faísca, tocha e brasa não são laranja.
- O contorno dourado do Capataz é fosco, sem brilho.
- O golpe do herói é igual em toda raridade. A raridade aparece só na lâmina.

**Receitas (início)**
- **Golpe:** malha de arco com o mesmo raio e ângulo do acerto, 10 ticks. `Trail3D` (novo no 4.8) na lâmina é só enfeite; o X local segue a lâmina.
- **Giro:** dois arcos opostos de 200 graus em 3,5 m e um anel fino. Nunca encha o círculo, porque parece aviso.
- **Acerto:** clarão de 3 a 4 ticks, 12 faíscas brancas, lascas de osso opacas. Faísca completa só nos 4 mais próximos.
- **Morte:** voa até o tick 25, dissolve até o 55. Use o shader de dissolver desde o nascimento do inimigo.
- **Armadura preta:** dê luz de recorte fria antes de pôr partícula, ou ela some no escuro.

**Armadilhas do motor**
- Repita partícula com `restart()`, nunca `emitting = true`, que cancela o sinal `finished`.
- Ponha cada efeito escondido na cena ao carregar. Só `preload()` ainda pode travar na primeira vez.
- O custo é transparência empilhada, não número de partículas. `amount_ratio` menor não alivia a GPU; reduza `amount`.
- `glow_bloom` em 0. Tutoriais anteriores ao 4.6 têm valores de brilho antigos.
- Defina o parâmetro de instância do shader uma vez antes de animá-lo com Tween.
- Decal não aceita shader próprio: aviso no chão é malha plana.
- Luz de efeito sem sombra, no máximo 4 vivas.
- Nada de clarão de tela cheia. A opção de reduzir clarões nunca apaga aviso de perigo nem símbolo de raridade.

## Som do golpe
Assobio 2 a 3 ticks antes, pancada com 4 ou mais variações e no máximo 3 vozes por ataque. Trilha pesada instrumental no bando e no chefe, calma no acampamento.

## Pronto quando
1. Teste: cada golpe fere cada alvo uma vez, com 1, 8 e 40 alvos; parede bloqueia.
2. Teste: esquiva durante a pausa sai no mesmo tick.
3. Teste: 12 inimigos pedem vaga, 2 atacam; matar o dono da vaga a devolve.
4. Captura em cinza: loot e aviso ainda se destacam do chão.
5. Captura quadro a quadro: a pose de impacto cai no primeiro tick ativo.
6. "Bater é gostoso" só uma pessoa jogando confirma. Entregue como "falta testar".