# 02. Atributos e progressão

**Decisão:** o nível sobe vida e ataque sozinho, várias vezes por partida. A cada 2 níveis o jogador escolhe 1 entre 3 melhorias de uma frase. Não há pontos para distribuir, árvore nem requisito de equipamento.

Todo número do nosso jogo é **ponto de partida para teste**. Fatos externos têm fonte [n]; o resto é opinião de projeto.

## 1. O que outros jogos fazem

- **Vampire Survivors:** segundo a wiki da comunidade, cada nível pausa o jogo e oferece 3 ou 4 opções sem repetição. O primeiro nível pede 5 XP e, até o 20, o custo sobe 10 por nível [1].
- **Minecraft Dungeons:** subir de nível dá um ponto de encantamento e restaura a vida [2]. Reciclar um item devolve os pontos gastos nele [3].
- **Diablo 3:** David Sirlin considera os pontos de atributo de Diablo 2 um trabalho sem personalização real e elogia a remoção deles e a troca livre de habilidades [4]. É opinião de um designer, não medição.
- **Curva de XP:** Davide Aversa recomenda modelar a curva pelo tempo que cada nível leva e lembra que ela não precisa ser exponencial [5].

**O que aproveitamos:** níveis baratos no começo, escolha curta, vida cheia ao subir e nenhuma decisão irreversível.

## 2. Abordagens comparadas

| Critério | A. Nível automático + 1 de 3 | B. Pontos e árvore | C. Só equipamento, sem nível |
|---|---|---|---|
| Pensar durante o jogo | Pouco: segundos por escolha | Muito | Quase nada |
| Recompensa sem sorte no loot | Sim, a barra sempre anda | Sim | Não |
| Risco de build ruim | Baixo | Alto | Nenhum |
| Variedade entre partidas | Média | Alta | Depende do loot |
| Custo para duas pessoas | 6 efeitos e 1 tela | Tela grande e muito balanceamento | Menor |

**Escolha: A.** O loot dá o pico de sorte; o nível garante progresso mesmo quando nada bom cai. B contraria a visão do jogo. C é o plano de corte, se faltar tempo.

## 3. Atributos

| Atributo | Vem de | Na tela |
|---|---|---|
| Vida | Nível + melhoria | Número e barra |
| Ataque | Nível + arma + melhoria | Um número |
| Defesa | Só armadura | Um número |

A chance de crítico (base 10%) existe, mas não é atributo de ficha: aparece apenas no texto da melhoria ou do item. Ficam fora força, destreza, inteligência, sorte, peso, resistências e tipos de dano.

**Regra do item:** cada peça tem um número principal, ataque na arma e defesa na armadura. A seta verde ou vermelha compara esse número. Bônus extra de item raro aparece à parte, em uma linha.

## 4. Fórmulas

```gdscript
class_name Formulas
extends RefCounted

const NIVEL_MAX := 10
const K_DEFESA := 100.0
const CRITICO_MULT := 2.0
const CRITICO_MAX := 0.5

static func xp_para_proximo(nivel: int) -> int:
	return 40 + 30 * (nivel - 1)

static func vida_max(nivel: int, bonus := 0.0) -> int:
	return roundi((100 + 12 * (nivel - 1)) * (1.0 + bonus))

static func ataque(nivel: int, poder_arma: int, bonus := 0.0) -> float:
	return (10 + 2 * (nivel - 1) + poder_arma) * (1.0 + bonus)

static func dano_causado(atq: float, mult_golpe: float, critico: bool) -> int:
	return maxi(1, roundi(atq * mult_golpe * (CRITICO_MULT if critico else 1.0)))

static func dano_recebido(dano_inimigo: float, defesa: float) -> int:
	return maxi(1, roundi(dano_inimigo * K_DEFESA / (K_DEFESA + maxf(defesa, 0.0))))
```

- `mult_golpe` vem do estudo de combate; o golpe básico é 1,0.
- Bônus percentuais **somam** entre si, nunca se multiplicam. O crítico para em 50%.
- Inimigos não têm defesa, só vida: o número na tela é o ataque do jogador, fácil de entender.
- A defesa nunca chega à invulnerabilidade; 50 de defesa cortam um terço do dano.
- Poder de arma de referência: `10 + 2 × (nível do item − 1)`. Raridade e variação ficam com o estudo de itens.

**Exemplo:** nível 5, arma 18, uma melhoria de +15%: `(10 + 8 + 18) × 1,15 = 41,4`, ou **41**; crítico, **83**.

## 5. Tabela calculada

Gerada com o código acima no Godot 4.8. Premissas: equipamento do mesmo nível do jogador (defesa 5 × nível), sem melhorias nem críticos, golpe 1,0. Comum: 50 de vida, golpe de 8. Forte: 160 e 18. Chefe: 1.600 e 25.

| Nível | XP total | XP p/ próximo | Vida | Arma | Ataque | Golpes: comum / forte / chefe | Aguenta golpes de: comum / forte / chefe |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 0 | 40 | 100 | 10 | 20 | 3 / 8 / 80 | 13 / 6 / 5 |
| 2 | 40 | 70 | 112 | 12 | 24 | 3 / 7 / 67 | 16 / 7 / 5 |
| 3 | 110 | 100 | 124 | 14 | 28 | 2 / 6 / 58 | 18 / 8 / 6 |
| 4 | 210 | 130 | 136 | 16 | 32 | 2 / 5 / 50 | 20 / 10 / 7 |
| 5 | 340 | 160 | 148 | 18 | 36 | 2 / 5 / 45 | 25 / 11 / 8 |
| 6 | 500 | 190 | 160 | 20 | 40 | 2 / 4 / 40 | 27 / 12 / 9 |
| 7 | 690 | 220 | 172 | 22 | 44 | 2 / 4 / 37 | 29 / 14 / 10 |
| 8 | 910 | 250 | 184 | 24 | 48 | 2 / 4 / 34 | 31 / 15 / 11 |
| 9 | 1.160 | 280 | 196 | 26 | 52 | 1 / 4 / 31 | 33 / 17 / 12 |
| 10 | 1.440 | – | 208 | 28 | 56 | 1 / 3 / 29 | 42 / 18 / 13 |

**Leitura:** o comum cai em 3 golpes, depois 2, depois 1. Essa é a sensação de poder que queremos, e por isso os inimigos **não acompanham o nível do jogador**. Mudou uma base? Confira primeiro se esses degraus continuam existindo.

## 6. Ritmo de XP

- Comum dá 10; forte, 30; chefe, 250. A XP entra na morte do inimigo, sem precisar coletar.
- Orçamento de uma passada: 12 grupos de 5 comuns e 1 forte = 960 XP, mais o chefe = **1.210**.
- Resultado: nível 2 já no primeiro grupo, **nível 8 antes do chefe** e nível 9 depois dele. São 8 subidas em 10 a 15 minutos, em média uma a cada 75 a 113 segundos.
- O nível 10 chega cedo na segunda passada.
- **Depois do 10, a barra continua:** cada 250 XP solta um item garantido no chão. O farm segue rendendo sem inflar atributos.
- Morrer não tira XP, nível nem melhoria.

**Repetir a área:** vencer o chefe libera a Força 2, opcional: vida dos inimigos ×2, dano ×1,5, XP ×1,5 e itens de nível maior. No nível 10 com arma 28, o comum volta a pedir 2 golpes e o forte, 6; armas melhores reduzem isso outra vez.

**Ao subir de nível:** vida cheia, clarão, som, empurrão leve nos inimigos próximos e "+12 Vida, +2 Ataque" na tela. Sem pausa.

## 7. Melhorias: escolha 1 de 3

Uma escolha nos níveis 2, 4, 6, 8 e 10. São 6 melhorias com até 2 graus cada; os graus somam.

| Id | Texto na carta | Regra |
|---|---|---|
| `forca` | +15% de ataque | `bonus_ataque` |
| `vigor` | +20% de vida | `bonus_vida`; preserva a porcentagem de vida |
| `golpe_sorte` | +10% de chance de crítico | Soma pontos à chance |
| `sede` | Matar recupera 3% da vida | Por inimigo morto |
| `estouro` | Inimigos mortos explodem | 50% do ataque em 2,5 m; não causa crítico nem outra explosão |
| `passo_leve` | +10% de velocidade de movimento | Não altera animação de ataque |

- Sorteie 3 diferentes entre as que não chegaram ao grau 2. Com 5 escolhas e 12 graus, sempre há 3 opções.
- A escolha **não abre no meio da luta**: aparece o aviso "Melhoria disponível" e o jogador abre com uma tecla. A tela pausa o jogo.
- Carta com ícone, uma frase e, se for numérica, "36 → 41". Todas são boas; nenhuma tem desvantagem.
- Refazer tudo é grátis no acampamento.

## 8. Implementação

- `scripts/progressao/formulas.gd`: funções puras. Todo dano passa por aqui.
- `Melhoria` (`Resource`): `id: StringName`, `texto`, `icone`, `grau_max`, `efeito` (enum), `valor`.
- `Progressao` (nó do jogador): `ganhar_xp(valor)`, `escolher(id)`, `refazer()`, `bonus(efeito) -> float`; sinais `xp_mudou`, `nivel_subiu(nivel)`, `melhoria_mudou`, `premio_de_xp`.
- `ganhar_xp` usa `while`: uma recompensa pode subir vários níveis. O mesmo laço trata os prêmios após o nível 10.
- Escolhas pendentes são calculadas, não salvas: `nivel / 2 − soma_dos_graus` (divisão inteira).
- O Godot devolve a mesma instância ao recarregar um recurso em memória [6]. Guarde XP e graus no nó, nunca no `Resource`.
- O save guarda `nivel`, `xp_no_nivel` e `graus` (id → grau). Vida máxima e ataque são recalculados.

**Testes mínimos:**
1. As linhas da tabela batem com o código.
2. 110 XP de uma vez levam do nível 1 ao 3, com sobra 0 e 1 escolha pendente.
3. No nível 10, 500 XP emitem exatamente 2 prêmios.
4. Um inimigo morto pela explosão dá XP uma vez e não explode.
5. A oferta nunca repete carta nem inclui uma no grau máximo.
6. Refazer remove todos os bônus; salvar e carregar mantém tudo.

## 9. Escopo

- **Entra:** níveis 1 a 10, fórmulas, 6 melhorias, refazer grátis, prêmio de XP após o teto e save.
- **Entra se sobrar tempo:** Força 2 da área.
- **Depois:** nível 20, mais melhorias, habilidade nova por marco de nível, mais Forças.
- **Cortar:** pontos de atributo, árvore, classes, requisito de nível em item, tipos de dano, inimigos que escalam com o jogador, perda de XP e bônus diário.

**Validação:** com cinco testadores, cada escolha deve levar menos de 10 segundos, e todos devem perceber sozinhos que ficaram mais fortes. Se uma carta for quase sempre escolhida, ajuste seu valor antes de criar outra.

## Fontes

1. Vampire Survivors Wiki, Level up (comunidade; lida pelo resumo da busca, a página não abriu): https://vampire-survivors.fandom.com/wiki/Level_up
2. Minecraft Wiki, Dungeons: Level (comunidade): https://minecraft.wiki/w/Dungeons:Level
3. Shacknews, recuperar pontos de encantamento (lida pelo resumo da busca): https://shacknews.com/article/118265/how-to-reclaim-enchantment-points-minecraft-dungeons
4. David Sirlin, Game Developer, habilidades de Diablo 3: https://gamedeveloper.com/design/diablo-3-s-ability-system
5. Davide Aversa, matemática de progressão por nível: https://davideaversa.it/blog/gamedesign-math-rpg-level-based-progression/
6. Documentação do Godot, Resources: https://docs.godotengine.org/en/stable/tutorials/scripting/resources.html
