# Esboços de personagens

Situação em 31/12/2026: **seis esboços aprovados pelo dono e seis modelos 3D também aprovados por ele em 31/12.** Em preparo no Blender, a Ninja primeiro. Um visual por classe. Os esboços saíram de graça, pela cota de imagens da conta.

| Classe | Nome provisório | Imagem | Situação |
|---|---|---|---|
| Ninja (refeita) | Sombra sem Nome | `docs/estudos/esbocos/ninja.jpg` | aprovado em 31/12 |
| Lutador | Urso de Ferro | `docs/estudos/esbocos/lutador.jpg` | aprovado em 31/12 |
| Ceifador | Rei sem Rosto | `docs/estudos/esbocos/ceifador.jpg` | aprovado em 31/12 |
| Necromante | Rei Enterrado | `docs/estudos/esbocos/necromante.jpg` | aprovado em 31/12 |
| Algoz | Juiz Negro | `docs/estudos/esbocos/algoz.jpg` | aprovado em 31/12 |
| Sineira | Auréola Quebrada | `docs/estudos/esbocos/sineira.jpg` | aprovado em 31/12 |

O Ceifador e o Necromante atuais continuam no jogo; estes são opção a mais. O Guerreiro ficou de fora (premissa: já tem três sets).

**Reprovado pelo dono ("horrível"):** desenho feito por código. Não repetir.

## Como gerar

O conector do Tripo não cria imagem a partir de texto. Usar o site do Tripo Studio, em `/workspace/generate-image`, com o dono logado: Nano Banana 3, proporção 3:4, 1 imagem. Conferir se o preço ao lado do botão mostra 0. Descrição em inglês: corpo inteiro de frente, braços um pouco abertos, mãos vazias, fundo cinza liso, armadura separada em cabeça, tronco e manoplas.

## Modelos 3D

Gerados no Tripo em 31/12/2026, pelo conector (H3.5, textura e materiais padrão), a partir dos esboços aprovados. **Custo real: 45 créditos cada, 270 no total**; o saldo foi de 820 para 550. **Aprovados pelo dono em 31/12.** Nada entrou no jogo ainda.

| Classe | Arquivo em `art/tripo/` | Triângulos |
|---|---|---:|
| Ninja | `ninja_v2.glb` | 497.534 |
| Lutador | `fighter_v2.glb` | 809.232 |
| Ceifador | `reaper_v3.glb` | 558.362 |
| Necromante | `necromancer_v2.glb` | 602.164 |
| Algoz | `algoz_v3.glb` | 433.070 |
| Sineira | `bellringer_v2.glb` | 341.228 |

Fotos dos quatro lados: `docs/estudos/esbocos/<classe>_3d.png`, feitas com `art/turnaround.py`.

**Ninja preparada (31/12), falta o dono ver:** `art/skins/ninja_v2.glb`, feita por `art/class_skins.py` sem créditos. Tem 51.991 triângulos, os ossos da Ninja atual e os 22 movimentos dela, com a mesma duração. Rabo de cavalo e cachecol saíram do vento e caem nas costas; o cabelo tem ossos `hair_0` a `hair_2`; o cachecol acompanha o tronco, sem osso próprio; o vermelho desbotado foi refeito. Fotos: `docs/estudos/esbocos/ninja_preparada.png` e `ninja_movimentos.png`. Vista só no Blender, sem as lâminas: falta ver no Godot.

Refazer: `blender -b --factory-startup --python art/class_skins.py -- ninja` (cerca de 1 minuto). O gerador regrava `art/textures`: descarte essa mudança. Para ver só o corpo, sem movimentos, defina `FIT=<pasta>`.

**Falta:** o mesmo para as outras cinco; material em `character_paint.gd`; pôr no jogo. A separação em elmo, peitoral e manoplas ficou de fora: hoje só o Guerreiro usa peças, e uma malha chamada `Helm` faria o jogo tratar a classe como ele. Combinar com a `itens` antes.

**Para corrigir no material:** o brilho roxo do Ceifador quase sumiu; o metal tem manchas claras.

**Conferir o plano antes de vender o jogo.** A conta mostra opções só para assinantes, e a tabela oficial diz que no plano grátis os modelos são públicos e sem uso comercial: https://www.tripo3d.ai/product-doc/studio/getting-started/pricing-credits
