---
name: "rpg-loot-progressao-interface"
description: "Use ao criar ou ajustar loot, raridade, Poder, nível, ouro, cartão de item, inventário, HUD, som de recompensa ou teste com jogadores do RPG em Godot 4.8."
---

# Loot, progressão, interface e testes com gente (Godot 4.8)

Ciclo: matar, coletar, equipar, ficar mais forte, repetir. O jogador nunca para para pensar.

**Quem manda:** pedido da pessoa, depois `docs/GDD.md`, depois `PROMPT.md`, depois esta skill. Números marcados (início) são ponto de partida.

## Regras que mais mudam o resultado

1. **Uma única função de Poder** para queda, seta, cartão, inventário e equipar. Compare o inteiro mostrado, nunca o decimal. `▲ +0` não existe.
2. **O item é do jogador no instante da queda.** O que voa é só imagem. Assim troca de volta, morte e save não perdem nem duplicam nada.
3. **Recompensa durante o chefe.** Ver abaixo.
4. **O Poder base sobe claramente a cada Perigo**, senão a segunda volta fica vazia.
5. **Salve todos os contadores de azar.** Fechar o jogo não pode zerar a proteção.
6. **Raridade é cor + forma + som + altura do feixe.** Tem de funcionar em cinza e sem som.

## O que a simulação mostrou
4.000 sessões por cenário, em Python, com suposições: 9 bandos por volta, 10% de queda mais a garantia do 8º, 3 voltas, sem mortes. O GDD não foi consultado, então refaça com os números dele.

| Mudança | Efeito |
|---|---|
| Regra original | Toda sessão passa mais de 60 s sem recompensa, por causa do chefe (mediana do maior intervalo: 95 s) |
| Um item com 50% da vida do chefe | Cai para cerca de 1% das sessões (57 s) |
| Mais ouro em 33% e 66% | Maior intervalo típico de 45 s |
| 6 bandos em vez de 9 | Fora do chefe, 36% das sessões passam de 60 s |
| Poder x1,10 por volta | Só umas 2 melhoras por volta nas voltas 2 e 3 |
| Poder x1,35 por volta | 4,7 e 6,2 melhoras |

- O item no meio do chefe é proposta, não está no PROMPT.md: confirme com a pessoa.
- Melhora a cada minuto não acontece em nenhum cenário. O limite de 60 s vale para qualquer recompensa visível. Meça melhoras à parte.

**No projeto:** simule com o mesmo script de loot do jogo, sem cena, recebendo um `RandomNumberGenerator`.

```gdscript
class_name DropRules
extends RefCounted

const WEIGHTS: PackedFloat32Array = [62.0, 28.0, 9.0, 1.0]
const GUARANTEE: int = 8

## O contador já inclui a morte atual.
static func should_drop(kills_since_item: int, chance: float, rng: RandomNumberGenerator) -> bool:
	return kills_since_item >= GUARANTEE or rng.randf() < chance

static func roll_rarity(rng: RandomNumberGenerator) -> int:
	return rng.rand_weighted(WEIGHTS)
```

Falhe o teste se (início, 5.000 sessões): mais de 8 mortes sem item; intervalo sem recompensa acima de 60 s em mais de 2% das sessões; mediana abaixo de 4 melhoras em alguma volta; item com seta verde que reduz o Poder; vitória no chefe sem lendário na primeira vez.

Quando várias garantias disparam (início): lendário da primeira vitória, lendário por pontos, recuperação após 5 itens, normal. "Tentar melhorar" parte do Poder equipado + 1, ou falha em silêncio.

## Sinal de cada raridade (início)

| Raridade | Feixe | Espera antes de voar | Som | Cartão |
|---|---:|---:|---|---:|
| Comum, círculo branco | nenhum | 0,25 s | 1 camada, 0,15 s | 1,5 s |
| Raro, losango azul | 1,5 m | 0,35 s | 2 camadas | 2,0 s |
| Épico, estrela roxa | 4 m | 0,5 s | 3 camadas | 2,5 s |
| Lendário, coroa dourada | até o céu | 0,9 s | único, 1,5 a 2 s, música abaixa | até equipar ou 6 s |

- O item salta no quadro da morte. Só o voo espera, senão ninguém vê o feixe.
- Ímã acelera de 6 a 24 m/s e termina em até 1,2 s.
- Visto de cima, o feixe vira um toco: o símbolo no chão precisa bastar.
- Assinatura sonora: um instante de silêncio e um toque metálico único, reconhecível antes de olhar.
- Som de raridade não varia de tom. Som de pancada varia.

## Cartão de item
Em 2 segundos a pessoa sabe se é melhor. Ordem: `▲ +18 Poder` bem grande, forma da raridade, espaço, nome, tecla.

- Um cartão por vez, fila de até 3. Cerca de 1 em cada 4 itens cai a menos de 2 s do anterior.
- Recalcule a diferença ao mostrar e ao equipar: o item anterior pode ter mudado tudo.
- Item pior não abre cartão, só `+N ouro`.
- A tecla de equipar funciona na luta e não divide botão com ataque.

## Progressão (início)
Nível 2 em até 60 s, nível 3 em 2 min, nível 5 ou 6 no fim da volta 1, nível 10 no meio da volta 3. O jogador sente "caía em 3 golpes, agora cai em 2" mais do que porcentagem: teste em que Poder cada quebra acontece. Cada volta começa com um bando que cai mais rápido que antes. A volta seguinte é escolha, sem contagem regressiva.

## HUD e inventário no Godot 4.8
- Um tema do projeto, com `theme_type_variation` em vez de ajuste por nó.
- Base 1920x1080, `canvas_items`, `expand`. Texto 24 px, Poder 40 px, nunca menos de 18 (início).
- Escala: `get_tree().root.content_scale_factor`. Teste em 100, 125 e 150% com os textos em português.
- **Foco:** defina o foco inicial por código e conserte quando o item focado some, senão o controle morre.
- `gui/common/auto_focus_strategy`: projeto escrito à mão fica no modo antigo. Defina Balloon.
- Segurar o direcional não repete sozinho: temporizador de 0,35 s e depois 0,1 s.
- Dentro de contêiner, anime com `offset_transform_*`, não com `position` ou `scale`.
- Números de dano: 32 `Label` reaproveitados em `CanvasLayer`, com `unproject_position()`; esconda se `is_position_behind()`.
- Centro da tela livre em 60%. Metal escuro e luz fria combinam com fantasia sombria. Sem barra de 12 atalhos nem minimapa.

```gdscript
class_name UiPop
extends RefCounted

static func pop(c: Control) -> void:
	c.offset_transform_enabled = true
	var tw: Tween = c.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, ^"offset_transform_scale", Vector2.ONE, 0.12).from(Vector2(1.6, 1.6))
```

## Áudio
- Barramentos: `Master > Music > MusicDuck`, `SFX`, `LootHero`, `UI`. O loot tem tocador próprio para as pancadas não o engolirem.
- `AudioStreamPlaybackPolyphonic.play_stream()` usa `Master` se você não passar `bus`. Passe sempre.
- Baixe a música do lendário com Tween em `MusicDuck`: -12 dB em 0,08 s, 1,4 s, volta em 0,8 s (início). Mate o Tween anterior, ou dois lendários deixam a música baixa.

## Teste com 5 pessoas
1. "Estamos testando o jogo, não você." Entregue o `.exe` e fique calado.
2. No fim da volta 1, não diga nada. Anote se a pessoa começa outra e em quantos segundos.
3. Mostre 6 cartões e pergunte "melhor ou pior?".
4. Pergunte: o que você fez? Quando ficou chato? O que significa o feixe dourado? Evite "gostou?".
5. Pessoas novas a cada rodada, um valor mudado por rodada.

Cinco pessoas acham problemas, não medem taxa: se só metade dos jogadores repetisse de verdade, "3 de 5" ainda passaria metade das vezes. Leia os motivos.

## Limites
Sem dinheiro real, energia, espera, prêmio diário, sequência de dias, "quase lendário" falso ou queda escondida que muda conforme o jogador. A volta termina em uma pausa natural e sair nunca custa nada. O modo Tranquilo não reduz loot.

## Pronto quando
1. A simulação do projeto passa nos limites acima.
2. 10.000 itens aleatórios: seta verde sempre deixa o Poder maior.
3. Lendário cai, a volta muda no quadro seguinte, o jogo recarrega: o item está lá uma vez.
4. Depois de cada mudança no inventário, algum controle tem foco.
5. Capturas a 100 e 150% sem texto cortado.
6. Diversão e vontade de repetir só com gente jogando. Entregue como "falta testar".