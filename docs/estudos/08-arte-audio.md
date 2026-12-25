# 08. Arte, animação e áudio

**Recomendação:** personagens, animações, armas e cenário da família KayKit (CC0), sem root motion, com luz em tempo real simples. O capricho vai para três momentos: o acerto, a morte do inimigo e o item raro caindo.

Legenda: **[Fato]** tem fonte no fim. **[Opinião]** é proposta nossa. **[Teste]** é número inicial, a ajustar jogando. Nada foi baixado nem testado no Godot. Tema (fantasia low poly) ainda provisório.

## O que a pesquisa mostra

- [Fato] No primeiro Diablo, anéis eram raros e tinham um som especial ao cair, para o jogador olhar. O código de cores de itens foi adotado depois por outros jogos [1].
- [Fato] A equipe de Torchlight declarou ter buscado um estilo de arte adequado a pouca tecnologia, para rodar em quase qualquer máquina [2, lido só no resumo da busca].
- [Opinião] Lição para nós: estilo simples e coeso, e som e cor avisando "caiu algo bom" antes de qualquer leitura.

## Direção visual

[Opinião]
- **Hierarquia de contraste:** loot raro > aviso de ataque > jogador > inimigos > cenário. Cenário dessaturado; cores fortes ficam reservadas para jogo.
- **Vermelho-alaranjado só para perigo.** Nenhum item ou enfeite usa essa cor.
- **Silhueta:** cada tipo de inimigo se distingue por porte e arma, não só por cor.
- **Raridade (3 níveis)**, sempre cor + forma + som, para não depender só de cor:

| Nível | Cor | No chão | Som |
|---|---|---|---|
| Comum | Branco | Brilho pequeno | Toque curto |
| Raro | Azul | Anel e feixe de 2 m [Teste] | Sino de 2 notas |
| Épico | Dourado | Anel duplo, feixe de 5 m e faíscas [Teste] | Acorde próprio, música abaixa |

Nomes e quantidade de níveis seguem o estudo 03; aqui importa que cada nível tenha os três sinais.

## Assets e licenças

Licenças lidas na página da fonte em 25/12/2026:

| Uso | Pacote grátis | Licença | Observação |
|---|---|---|---|
| Jogador | KayKit Adventurers [3] | CC0 | 5 personagens; usar o Knight |
| Inimigos | KayKit Skeletons [4] | CC0 | 4 esqueletos |
| Animação | KayKit Character Animations [5] | CC0 | 150+ clipes; `Rig_Medium` e `Rig_Large` |
| Armas | KayKit Fantasy Weapons Bits [6] | CC0 | 25+ modelos |
| Masmorra | KayKit Dungeon Remastered [7] | CC0 | 200+ peças, inclui baús |
| Exterior | KayKit Forest [8] | CC0 | 100+ árvores, pedras e arbustos |
| Reserva de animação | Quaternius Universal Animation Library [9] | CC0 | 45 grátis de 120+; versões com e sem root motion |
| Música | Rune Halls [10] | CC0 | 8 loops em OGG de 19 a 32 s; feita por código escrito com ajuda de IA |

[Fato] Cada pacote KayKit de personagens, armas e masmorra usa um atlas de 1024x1024 [3][4][6][7]. O autor pede para não revender cópias sem modificação.

**Chefe:** o golem dos Skeletons é da versão paga; a página mostra dois preços, US$ 3,97 e US$ 7,95 [4]. [Opinião] Alternativa grátis, que recomendo: um esqueleto em escala 1,7 [Teste], outra cor de material, arma grande e olhos emissivos.

**Efeitos sonoros: licença ainda não confirmada na fonte.** Candidatos, todos indicados como CC0 pela busca:
- "50 RPG sound effects", da Kenney, no OpenGameArt [11] (site recusou a leitura automática).
- "Level up, power up, Coin get", também no OpenGameArt [12].
- "Combat & Impact Pack", de gyoyangcat: espadas e impactos [13] (página não lida).

Abrir cada página e guardar a licença **antes** de baixar.

**Registro obrigatório:** `assets/LICENCAS.csv` com pacote, autor, URL, licença, data, versão e pasta. Sem linha no arquivo, o asset não entra no projeto. "Grátis" ou "royalty-free" não equivale a CC0.

## Animação

### Abordagens comparadas

| | A. Tudo KayKit, no lugar (escolhida) | B. Vários pacotes com retarget e root motion |
|---|---|---|
| Início | Rápido: personagens preparados para o pacote de animações [3][4] | Mapear e corrigir cada esqueleto |
| Resposta | Código controla a velocidade | Clipe controla a velocidade |
| A favor | Trocar clipe não muda a regra | Pés mais firmes, mais variedade |
| Contra | Pode haver leve deslize dos pés | Ajuste a cada clipe novo |

[Opinião] Num jogo de grupos e resposta imediata, A vence. O avanço do golpe vem dos dados do ataque (estudo 01). A página da KayKit não informa se há root motion [5]: se algum clipe deslocar o personagem, definir `root_motion_track` no osso raiz. [Fato] Isso cancela o deslocamento visual [14]; basta não aplicar o valor.

### Importação e retarget

1. Importar `.gltf`. Conferir se personagem e clipes têm os mesmos nomes de ossos. Se tiverem, **não fazer retarget**; salvar os clipes como uma `AnimationLibrary` única.
2. Se não baterem, ou ao usar a Quaternius: em Advanced Import, selecionar o `Skeleton3D`, criar `BoneMap` com `SkeletonProfileHumanoid` e conferir os avisos de mapeamento.
3. [Fato] `Overwrite Axis` é a opção mais importante para compartilhar animações; `Fix Silhouette` serve sobretudo a modelos em pose A; `Normalize Position Tracks` reduz deslize entre alturas diferentes [15].
4. Aplicar a mesma configuração ao modelo e aos clipes.
5. Prender a arma com `BoneAttachment3D` na mão direita. Trocar de item troca só a malha.

### Reprodução

- **Jogador:** `AnimationTree` com `AnimationNodeBlendTree`: `Locomotion` (BlendSpace1D: parado, andar, correr) → `Action` (OneShot, com `ActionClip` e `ActionSpeed`/TimeScale) → saída.
- **Inimigos comuns:** só `AnimationPlayer.play(clipe, 0.1)`. Têm poucos estados e isso evita uma árvore por inimigo.
- **Chefe:** igual aos comuns.

```gdscript
# player_visual.gd: a lógica pede, o visual obedece.
@onready var tree: AnimationTree = $AnimationTree

func set_speed(ratio: float) -> void:
    tree.set("parameters/Locomotion/blend_position", ratio)

func play_action(clip: StringName, speed := 1.0) -> void:
    var root := tree.tree_root as AnimationNodeBlendTree
    (root.get_node("ActionClip") as AnimationNodeAnimation).animation = clip
    tree.set("parameters/ActionSpeed/scale", speed)
    tree.set("parameters/Action/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
```

Dano nunca sai do visual: o combate decide e emite sinal. O modo de processamento da árvore (física ou `advance()` manual) segue o estudo 01.

**Clipes mínimos:** jogador com parado, correr, 3 golpes, habilidade, esquiva, dano, morte e comemoração de nível; inimigos com surgir, parado, andar, 1 ou 2 golpes, dano e morte.

## Efeitos visuais

Receita do acerto [Teste], tudo no mesmo quadro:
1. Clarão branco no inimigo por 0,08 s, via `instance uniform` no shader compartilhado.
2. 8 a 12 faíscas em `GPUParticles3D`.
3. Rastro da espada: malha em arco com textura que some em 0,15 s.
4. Número de dano; crítico maior e amarelo.
5. Som de impacto.

- **Morte:** clipe curto, dissolução em 0,6 s e item saltando em arco por 0,4 s [Teste]. O corpo some logo, deixando o loot visível.
- **Subir de nível:** coluna de luz, som próprio e texto curto, sem pausar.
- **Aviso de ataque:** decalque vermelho-alaranjado no chão para golpes de área.
- **Pool:** 16 impactos, 8 rastros, 24 números e 12 feixes [Teste]. Cheio, reaproveita o mais antigo; loot raro ou épico nunca perde o sinal para um comum.
- [Fato] Um objeto 3D pode engasgar no primeiro quadro em que aparece; a documentação sugere instanciá-lo antes, mesmo escondido [16]. Exibir cada efeito uma vez atrás da tela de carregamento.
- Opções para reduzir tremor e clarões.

## Iluminação

| | A. Tempo real simples (escolhida) | B. `LightmapGI` |
|---|---|---|
| Iteração | Imediata | Novo bake a cada mudança |
| Visual | Bom em low poly | Melhor luz indireta |
| Custo em jogo | Sombra do sol | Baixo para luz indireta |

[Fato] SDFGI é a técnica de iluminação global mais lenta entre as comparadas pela documentação; o lightmap é rápido e atende GPU integrada, mas não muda após o bake [17][18].

[Opinião] A área vai mudar muito na fase de farm, então B só entra com o mapa congelado. Configuração inicial [Teste]:
- Um `DirectionalLight3D` com sombra, `Max Distance` 40 m e 2 divisões. [Fato] Reduzir essa distância melhora qualidade e desempenho [19].
- Luz ambiente colorida, tonemap, glow leve e névoa simples. Sem SDFGI, VoxelGI, SSR ou névoa volumétrica.
- Até 8 tochas visíveis, sem sombra.
- Feixe de loot é malha emissiva, não luz.

## Som

**Buses:** `Master` (com `HardLimiter`), `Music`, `SFX`, `Loot`, `UI`.

- [Fato] O compressor aceita sidechain, e o limitador rígido é recomendado como último efeito do Master [20]. Colocar o compressor em `Music`, com sidechain em `Loot`: a música abaixa sozinha quando cai algo bom.
- **Variação:** `AudioStreamRandomizer` com 3 a 5 amostras e `random_pitch` 1,08 [Teste]. [Fato] O modo padrão evita repetir a mesma amostra em seguida [21].
- **Vozes:** `max_polyphony` 4 por fonte e no máximo 3 impactos iguais em 50 ms [Teste], para grupos não virarem ruído.
- **Ouro em sequência:** o tom sobe a cada coleta em até 1 s, com teto de 8 passos [Teste].
- **Loot épico e subir de nível:** som não posicional, sempre audível.
- **Música:** `Goblin Tunnels` na área e `Gate of Ash` no chefe, com transição de 1 s. [Opinião] Loops de 20 s cansam em sessão de farm; alternar 2 ou 3 e avaliar jogando.

## Orçamento de desempenho

Meta: 16,6 ms por quadro em 1080p. Tudo abaixo é [Teste]:

| Item | Teto |
|---|---:|
| Inimigos animados visíveis | 12 |
| Triângulos visíveis | 500 mil |
| Draw calls | 1.000 |
| Partículas vivas | 1.500 |
| Itens no chão | 30 |
| Tempo de GPU / CPU | 11 / 8 ms |

- [Fato] No Forward+, malhas iguais com o mesmo material opaco são agrupadas automaticamente; transparentes não [22]. Compartilhar material por pacote e limitar feixes.
- [Fato] Animar esqueletos pode ser caro; dá para pausar os que estão fora da tela [22]. Usar `VisibleOnScreenNotifier3D` só no visual, nunca na lógica.
- **Atenção:** a máquina de desenvolvimento tem uma RTX 5070, acima de um PC mediano. 60 FPS nela não prova a meta. Testar o `.exe` em uma máquina mais fraca, a definir.

**Cena de estresse** (`tests/stress_visual.tscn`): 12 inimigos, 30 itens, 5 feixes e efeitos contínuos por 60 s. Aprova com 99% dos quadros abaixo de 16,6 ms no PC de referência.

## Escopo

**Primeira entrega, nesta ordem:**
1. Um personagem, um esqueleto e quatro clipes no Godot. É a prova do pipeline; se falhar, reavaliar aqui.
2. Acerto, morte e queda de item com efeito e som.
3. Segundo inimigo, chefe e 4 a 6 malhas de arma.
4. Cenário, luz, música e cena de estresse.

**Depois:** lightmap, armadura visível, passos por superfície, música em camadas, segundo bioma.

**Cortar:** root motion, IK de pés, tecido simulado, captura de movimento, dublagem, texturas PBR realistas, mistura de estilos e modelo próprio para cada item.

## Incertezas

- Nomes dos ossos, root motion e contagem de triângulos dos KayKit só se confirmam no arquivo.
- As páginas da documentação são da versão "stable"; não confirmei que correspondem à 4.8.
- Nenhum clipe foi visto em movimento: falta avaliar se os golpes têm peso.

## Fontes

1. Criadores de Diablo sobre loot: https://mein-mmo.de/en/fathers-of-diablo-explain-how-they-invented-loot-in-video-games-that-makes-us-addicted,670631
2. Entrevistas Torchlight (só resumo da busca): https://www.engadget.com/2009-12-09-runic-games-interview-part-3.html e https://gamingnexus.com/Article/2452/Torchlight-Interview
3. https://kaylousberg.itch.io/kaykit-adventurers
4. https://kaylousberg.itch.io/kaykit-skeletons
5. https://kaylousberg.itch.io/kaykit-character-animations
6. https://kaylousberg.itch.io/fantasy-weapons-bits
7. https://kaylousberg.itch.io/kaykit-dungeon-remastered
8. https://kaylousberg.itch.io/kaykit-forest
9. https://quaternius.itch.io/universal-animation-library
10. https://sheetwise.itch.io/rune-halls-bgm-loops
11. Não lida na fonte: https://opengameart.org/content/50-rpg-sound-effects
12. Não lida na fonte: https://opengameart.org/content/level-up-power-up-coin-get-13-sounds
13. Não lida na fonte: https://gyoyangcat.itch.io/combat-impact
14. https://docs.godotengine.org/en/stable/classes/class_animationmixer.html
15. https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/retargeting_3d_skeletons.html
16. https://docs.godotengine.org/en/stable/tutorials/performance/pipeline_compilations.html
17. https://docs.godotengine.org/en/stable/tutorials/3d/global_illumination/introduction_to_global_illumination.html
18. https://docs.godotengine.org/en/stable/tutorials/3d/global_illumination/using_lightmap_gi.html
19. https://docs.godotengine.org/en/stable/tutorials/3d/lights_and_shadows.html
20. https://docs.godotengine.org/en/stable/tutorials/audio/audio_effects.html
21. https://docs.godotengine.org/en/stable/classes/class_audiostreamrandomizer.html
22. https://docs.godotengine.org/en/stable/tutorials/performance/optimizing_3d_performance.html
