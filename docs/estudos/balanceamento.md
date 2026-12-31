# Plano de balanceamento: dano, vida, itens e nível

**Aprovado pelo dono em 31/12/2026, com a Resistência por set.** Os números finos fecham depois que ele jogar. São contas, não medidas de jogo: supõem 45% do tempo batendo no líder ou chefe, 10% de crítico e build equilibrada, sem perks, Brecha nem poções. Refazer: `node tools/balance_sum.js`. Base: `main` (595fca95) com as regras já aprovadas da `fogueira` (f53ac992).

## A ideia

- Inimigo do mesmo nível dá sempre o mesmo aperto, do nível 1 ao 30. Quem fica mais forte é quem se equipa bem.
- Item bom se sente em um golpe. Build e set mudam o jeito de jogar, não só o número.
- Ir para lugar perigoso compensa. Ficar no fácil não.

## O que está errado hoje

| # | Problema | Número |
|---|---|---|
| 1 | **Não há inimigo para subir depois do nível 17.** O mundo tem uma área, de nível 3, e os contratos levam a no máximo 15 | Bandos para subir um nível: 55 no 15, 143 no 18, 556 no 20 |
| 2 | **Sets quase não caem.** Só chefe dá peça, e o mundo tem dois (o Rei e o Bispo, uma vez cada). O líder de bando, aprovado com 25% de chance de arma ou amuleto, não dá nada: `Arena._reward_wild` não sorteia item | Um set pede 3 peças; o Épico garantido, 9 |
| 3 | **Armadura não se sente.** Raridade máxima muda pouco a Vida, e não existe resistência | Épica contra Comum: +6% de Vida no nível 10, +4% no 30 |
| 4 | **O item não depende do lugar.** Ele sai no nível do herói, no fácil ou no difícil | - |
| 5 | **A forja fica impossível.** Cada reforço custa 30% a mais | Até o 10: 4.258 de ouro. Até o 20: 63 mil. Até o 30: 873 mil |
| 6 | **A diferença de nível conta duas vezes:** o inimigo já tem mais vida e dano, e ainda há 7% por nível em cima | 4 níveis acima: 1,71x os golpes e 1,56x o dano |
| 7 | **Chefes, contratos, segredos e batalhas ignoram essa diferença,** porque nascem sem nível (`spawn_enemy`) | - |
| 8 | **Uma arma Rara vale mais que a Épica.** Luto das Pontes soma uns 17% ao dano do combo; Juramento de Cinzamar, uns 5% | - |
| 9 | **Classes desiguais, e em algumas usar habilidade num alvo só bate menos que o combo** | Tabela das classes |

## Os números novos

**Regra central:** Arma dá Ataque; armadura dá Vida; o set dá Resistência. Nada mais.

| Conta | Hoje | Proposta |
|---|---|---|
| Vida do inimigo por nível | `(1 + 0,05n) x 1,02^n` | `(1 + 0,115n) x 1,012^n` |
| Dano do inimigo por nível | `(1 + 0,07n) x 1,01^n` | `(1 + 0,095n) x 1,005^n` |
| Diferença de nível | 7%, de 0,3 a 1,8 | 4%, de 0,4 a 1,6, também em chefes, contratos e segredos |
| Vida do herói | 400 de base + Poder da armadura | 300 de base + **2x** o Poder da armadura (no nível 1, os mesmos 500) |
| Reforço da forja | +3%; custo sobe 30% por vez | +2%; custo `60 + 22f + 2,2f²`: 2.660 até o 10, 12.150 até o 20, 32.860 até o 30 |

`n` é o nível menos 1; `f`, o número do reforço. Poder do item (4% por nível) e raridades (1,00 / 1,12 / 1,25 / 1,40) não mudam.

**Resultado, contra inimigo do mesmo nível:**

| Nível | Golpes na Ossada: mal equipado / normal / caprichado | Líder (4.200 de vida): os mesmos três | Golpes de comum para cair, normal | Golpes de líder para cair: normal / Aço e Ouro Épico |
|---:|---|---|---:|---|
| 1 | 3,5 / 3,4 / 3,1 | 24 / 24 / 21 s | 5,7 | 2,3 / 3,1 |
| 10 | 4,4 / 3,7 / 2,9 | 30 / 26 / 20 s | 6,1 | 2,4 / 3,3 |
| 20 | 5,1 / 3,9 / 3,2 | 36 / 27 / 22 s | 6,2 | 2,5 / 3,3 |
| 30 | 5,9 / 4,0 / 3,4 | 41 / 28 / 24 s | 6,3 | 2,5 / 3,4 |

Mal equipado: Comum, sem forja. Normal: raridade sobe com o nível, metade da forja. Caprichado: Épico (Incomum no nível 1) e forja toda.

## Resistência: uma escolha, não mais um número para somar

Porcentagem fixa por peça. Não cresce com o nível, então nunca quebra a conta. Teto de 30%, já com o perk de Vida 30.

| Set | Por peça | Completo | Para quem |
|---|---|---:|---|
| **Águia** | 0% | 0% | Quem esquiva: mantém +25% no golpe depois da esquiva |
| **Dragão** | 2% | 6% | Quem vive de habilidade: +10% nelas |
| **Aço e Ouro** | 4% Incomum, 5% Raro, 6% Épico | 12 a 18% | Quem aguenta e responde: mantém +10% de Vida |

A ficha do GDD cortou "Defesa" em favor da Vida. O dono reabriu essa decisão em 31/12/2026 e aprovou a Resistência.

## Itens

| Item | Hoje | Proposta | Por quê |
|---|---|---|---|
| Luto das Pontes (Raro) | fenda 0,8x | 0,4x | Continua a melhor contra fila de inimigos, sem vencer a Épica |
| Rosa do Cadafalso (Raro) | espinho 0,6x | 1,0x | Pede golpe e habilidade; tem de valer a pena |
| Juramento de Cinzamar (Épico) | cortes 0,7x | 1,2x | Pede Q, E e F em 12 s; é a recompensa máxima |
| O Silêncio dos Herdeiros (Épico) | cura 1% por golpe | 0,7% | Com vida baixa, cura quase o mesmo que uma poção sem fim |

Os outros amuletos ficam como estão até jogar.

**De onde cai:** líder de bando passa a dar os 25% já aprovados, e também 15% de chance de uma peça de set. O item sai no nível do inimigo, no máximo 2 acima do herói. Nada disso muda o inimigo comum: só XP e moedas.

**Reviver um item (novo):** no ferreiro, pagar 40 de ouro por nível do herói para trazer uma peça querida ao nível dele. O ouro ganha uso no fim, e ninguém larga a arma de que gosta.

## Nível 17 em diante

**Caçada Sombria:** vencido o Bispo, o portal deixa escolher a força do mundo, de 4 em 4 níveis, até o 30. Usa o mesmo mapa e a regra que já soma níveis pelos contratos. Cada degrau dá +15% de ouro, um pouco mais de chance de Raro e Épico, e o Bispo pode ser enfrentado de novo. Quando houver áreas novas, elas entram com nível base 8, 14, 20 e 26.

## Chefes

Meta: 90 a 150 s de luta; a pancada forte tira 32% da vida, a comum 18%. Ninguém cai com um golpe só.

| Nível | Vida do chefe | Pancada forte | Golpe comum |
|---:|---:|---:|---:|
| 4 | 27.500 | 215 | 120 |
| 12 | 49.000 | 370 | 210 |
| 18 | 69.000 | 500 | 280 |
| 24 | 93.000 | 640 | 360 |
| 30 | 112.000 | 765 | 430 |

- Vida para 120 s sem perks. Com perks e Brecha o herói bate mais: no nível 30, usar **150 mil**, e não os 200 mil sugeridos antes, que dariam quase 3 minutos à build equilibrada.
- O Rei da abertura fica como está (12 mil): é o primeiro chefe, e a luta curta é de propósito.

## Classes

Dano por segundo em um alvo só, em vezes o Ataque, batendo sempre, sem crítico, com as regras da `fogueira`. Não conta o golpe pelas costas da Ninja (+30%), a cura da Sineira, os buffs nem o dano em vários alvos. Meta: 3,4 a 3,9; a Sineira, que cura, 3,2.

| Classe | Só combo | Tudo | Primeiro ajuste |
|---|---:|---:|---|
| Guerreiro | 3,13 | 3,62 | nenhum |
| Lutador | 3,34 | 3,13 | Pedrada 2,4 para 3,0; Investida 2,0 para 2,8 |
| Algoz | 3,44 | 3,52 | nenhum |
| Ninja | 3,64 | 3,67 | nenhum |
| Ceifador | 3,55 | 3,76 | nenhum |
| Necromante | 3,40 | 3,57 | nenhum |
| Sineira | 2,53 | 2,88 | Onda do sino 2,6 para 3,2 |
| Mago dos Corvos | 3,59 | 4,35 | pedaços do disco 0,45 para 0,30; último planeta 5,0 para 4,0 |

**Mana:** com 100 de mana, as classes mágicas usam poucas habilidades. Golpe comum devolve 3% em vez de 2%. Conferir jogando.

## Ordem para fazer

Cada etapa numa entrega que dá para jogar, em branch própria (`balanceamento`), a partir da `fogueira`: ela muda as mesmas contas e tem de ser testada antes.

1. **Contas:** vida e dano por nível, diferença de nível, Vida da armadura, forja. Inimigos e chefes com nível.
2. **Itens:** Resistência, armas, de onde cai, nível do item pelo lugar, reviver no ferreiro.
3. **Classes e mana.** Números aplicados; falta sentir jogando.
4. **Chefes e Caçada Sombria.**
5. **Medir:** o robô de `tests/sim_fight.gd` nos níveis 1, 10, 20 e 30, e o dono jogando. Só então acertar os números finos.

O save não perde nada: o Poder dos itens não muda, e o ouro gasto a mais na forja antiga volta.
