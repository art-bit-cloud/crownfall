# Esboços de personagens

Situação em 31/12/2026: **seis esboços aprovados pelo dono e seis modelos 3D também aprovados por ele em 31/12.** As seis armaduras estão no jogo, **aprovadas pelo dono em 31/12 pelas fotos** e juntadas ao `main` no mesmo dia. Um visual por classe. Os esboços saíram de graça, pela cota de imagens da conta.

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

Gerados no Tripo em 31/12/2026, pelo conector (H3.5, textura e materiais padrão), a partir dos esboços aprovados. **Custo real: 45 créditos cada, 270 no total**; o saldo foi de 820 para 550. **Aprovados pelo dono em 31/12.**

| Classe | Arquivo em `art/tripo/` | Triângulos |
|---|---|---:|
| Ninja | `ninja_v2.glb` | 497.534 |
| Lutador | `fighter_v2.glb` | 809.232 |
| Ceifador | `reaper_v3.glb` | 558.362 |
| Necromante | `necromancer_v2.glb` | 602.164 |
| Algoz | `algoz_v3.glb` | 433.070 |
| Sineira | `bellringer_v2.glb` | 341.228 |

Fotos dos quatro lados: `docs/estudos/esbocos/<classe>_3d.png`, feitas com `art/turnaround.py`.

## No jogo

São aparências a mais no inventário (as atuais continuam), menos a Ninja: por decisão do dono em 31/12, a nova é o visual padrão e a antiga virou a aparência "Noite". **Premissa:** já vêm liberadas, sem precisar achar; o dono decide se devem ser prêmio.

| Classe | Aparência (`GearSkin.BODIES`) | Arquivo em `art/skins/` e `assets/models/` | Fotos no jogo |
|---|---|---|---|
| Ninja | corpo da classe (`data/classes/ninja.tres`); a antiga é `ninja_first` | `ninja_v2.glb` | `docs/estudos/esbocos/ninja_no_jogo.jpg` |
| Lutador | `fighter_bear` | `fighter_v2.glb` | `docs/estudos/esbocos/lutador_no_jogo.jpg` |
| Ceifador | `reaper_faceless` | `reaper_v3.glb` | `docs/estudos/esbocos/ceifador_no_jogo.jpg` |
| Necromante | `necromancer_buried` | `necromancer_v2.glb` | `docs/estudos/esbocos/necromante_no_jogo.jpg` |
| Algoz | `algoz_judge` | `algoz_v3.glb` | `docs/estudos/esbocos/algoz_no_jogo.jpg` |
| Sineira | `bellringer_halo` | `bellringer_v2.glb` | `docs/estudos/esbocos/sineira_no_jogo.jpg` |

- Cada uma tem de 52 a 58 mil triângulos, os ossos e os movimentos da classe, com a mesma duração, e segura a arma da classe. Cabelo, véu, capa e saia têm movimento próprio.
- **Refazer:** `blender -b --factory-startup --python art/class_skins.py -- <ninja|fighter|reaper|necromancer|algoz|bellringer>` (1 a 2 minutos), copiar de `art/skins/` para `assets/models/` e importar. O gerador regrava `art/textures`: descarte essa mudança. Só o corpo, sem movimentos (Ninja): defina `FIT=<pasta>`.
- **Manchas claras do metal, corrigidas:** a imagem do Tripo misturava aço com pano. A função `woven()` marca o que é pano e o que é placa (Algoz, Ceifador e Ninja), e as linhas de `character_paint.gd` tratam cada um.
- **Roxo do Ceifador, corrigido:** as rachaduras e o cabelo têm luz própria (`lit()`). O mesmo para o verde do Necromante.
- **Fotografar:** `tools/film.sh -- new_bodies <classe>`. Ícone: `tools/film.sh -- skin_icons <aparência>`.

**Ainda dá para melhorar:** o véu da Sineira sobe alto no golpe; o rosto dela saiu mais escuro que no esboço; a perna fica alguns centímetros curta em poucos quadros da corrida e da queda; "Rei Enterrado" também é o nome da suprema do Necromante no jogo, então um dos dois deve mudar.

## Vulto (Algoz)

Aprovado pelo dono em 01/01/2027, porque o Juiz Negro ficou "nada a ver" com o Algoz; o Juiz Negro continua no jogo. Aparência `algoz_wraith`, no corpo atual da classe (`algoz.glb`), sem modelo novo: a sombra é feita por `scenes/components/living_shadow.gd` e três shaders. Fotos em `docs/estudos/esbocos/algoz_2_vulto_no_jogo.jpg`. Filme: `tools/film.sh --write-movie build/vulto.avi -- shade_film algoz_wraith`. Peso: `shade_cost`; no mundo aberto: `shade_world`. O outro esboço, o Carrasco (`algoz_2_carrasco.png`), não virou modelo.

## Falta para separar em elmo, peitoral e manoplas

Não foi feito: precisa ser combinado com a branch `itens`.

1. Decidir com a `itens` como uma peça avulsa se prende ao corpo de cada classe. Hoje só o Guerreiro usa peças.
2. Trocar a regra que reconhece peças pelo nome da malha: uma malha chamada `Helm` faz o jogo tratar a classe como o Guerreiro. Por isso nenhuma se chama assim.
3. Cortar cada corpo no pescoço e nos punhos e fechar os buracos: o Tripo entregou uma pele só, sem cabeça nem mãos por baixo.
4. Fazer o que aparece quando a peça sai: rosto e cabelo do Lutador, do Algoz, do Ceifador e do Necromante, e as mãos nuas de todos. Isso pode pedir modelo novo e créditos do Tripo, só com o ok do dono.
5. Um ícone por peça.

**Conferir o plano antes de vender o jogo.** A conta mostra opções só para assinantes, e a tabela oficial diz que no plano grátis os modelos são públicos e sem uso comercial: https://www.tripo3d.ai/product-doc/studio/getting-started/pricing-credits
