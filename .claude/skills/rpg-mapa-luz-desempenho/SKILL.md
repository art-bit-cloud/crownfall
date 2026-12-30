---
name: "rpg-mapa-luz-desempenho"
description: "Use ao montar ou embelezar mapa, luz, névoa, câmera, navegação de inimigos, importação glTF, testes automáticos, exportação ou FPS do RPG em Godot 4.8."
---

# Mapa, luz, câmera e desempenho (Godot 4.8)

Direção: fantasia sombria que continua legível na luta, em um anel fixo: acampamento, bosque, cemitério, pátio real, acampamento, trono.

**Quem manda:** pedido da pessoa, depois `docs/GDD.md` (o mapa com medidas está lá), depois `PROMPT.md`, depois esta skill. Números marcados (início) são ponto de partida. Os valores visuais ainda não foram vistos em GPU: ajuste por captura de tela.

## Se o mapa está feio, nesta ordem
1. **Luz antes de modelo.** Uma lua com sombra, ambiente frio, névoa ao fundo.
2. **Valores.** Captura em cinza (início): chão 18 a 32%, paredes 10 a 25, inimigos 35 a 55, herói 50 a 70, aviso e loot 75 ou mais.
3. **Silhueta.** Um marco alto por área, visível da anterior: árvore morta gigante, torre da capela, arco do palácio, trono no alto.
4. **Borda.** Pedras, árvores e muros quebram a grade e escondem o fim do mapa. Chão liso até o horizonte é o que mais parece protótipo.
5. **Chão.** Duas ou três texturas misturadas, trilha gasta, pedrinhas e grama nas bordas, menos contraste que os avisos.
6. **Detalhe por último**, perto dos caminhos e fora do centro da luta.

Compare antes e depois com a mesma câmera. Repita até a diferença ser óbvia.

## Luz e cor (início)

```gdscript
class_name DarkFantasyLook
extends RefCounted

static func environment() -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.035, 0.045, 0.07)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.42, 0.50, 0.68)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.ssao_enabled = true
	e.ssao_radius = 1.0
	e.ssao_intensity = 1.5
	e.glow_enabled = true
	e.glow_hdr_threshold = 1.0
	e.glow_bloom = 0.0
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_light_color = Color(0.10, 0.13, 0.19)
	e.fog_density = 0.75
	e.fog_depth_begin = 22.0
	e.fog_depth_end = 70.0
	return e

static func moon() -> DirectionalLight3D:
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-52.0, 35.0, 0.0)
	l.light_color = Color(0.72, 0.80, 1.0)
	l.light_energy = 1.1
	l.shadow_enabled = true
	l.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	l.directional_shadow_max_distance = 45.0
	return l
```

- Escuro vem de cor fria e pouca saturação, não de pouca luz. Tire saturação dos **materiais do cenário** (25% ou menos), nunca da tela toda, porque isso apaga perigo e raridade.
- Laranja avermelhado é só perigo. Tochas e janelas são ouro pálido.
- Matiz por área: acampamento cinza quente, bosque verde-azulado, cemitério azul-violeta, pátio pedra fria e ouro velho, trono quase preto com ouro.
- A névoa começa depois da luta. Aviso e feixe de loot usam `disable_fog = true`.
- SDFGI e névoa volumétrica desligados. Névoa baixa: planos com textura. LightmapGI só no M8, se ainda parecer chapado.
- Tochas: `OmniLight3D` de 6 a 8 m, sem sombra, com `distance_fade_enabled`, até 8 na tela. Evite `AreaLight3D`.
- SSAO em meia resolução, MSAA 2x, sem TAA (deixa fantasma). Ponha controle de brilho nas opções.

## Medidas (início, o GDD vence)

| Lugar | Medida |
|---|---|
| Clareira | 24 a 28 m de diâmetro |
| Arena do chefe | 30 a 34 m |
| Caminho sem luta | 6 m de largura, 12 a 18 m de comprimento |
| Caminho com luta | 9 m ou mais |
| Centro sem objeto sólido | 70% do raio |
| Objetos sólidos | 3 a 5 por clareira, perto da borda, vão de 3 m ou mais |
| Degrau na luta | até 0,25 m |

- Uma volta de 4 min comporta uns 260 m andados no total, contando a ida ao trono.
- Curve cada caminho de 30 a 60 graus para a próxima área ser revelada.
- O portão do trono fica no acampamento, com três selos de frente para o jogador.
- O portão fecha com o herói 4 m para dentro. Se 20 s passarem sem dano, traga os inimigos perdidos de volta, senão a volta trava.
- Inimigos surgem a 5 m ou mais do herói, com aparição visível.

## Navegação: armadilha séria
Em teste headless no Linux com 4.8, refazer a área e assar o navmesh em thread deixou inimigos **sem caminho em 67 de 75 voltas**, sem erro nenhum: eles só ficam parados. Causa desconhecida e não testado no Windows.

1. Asse no editor e salve o `NavigationMesh` em arquivo.
2. Em `project.godot`: `navigation/world/map_use_async_iterations=false` e `region_use_async_iterations=false`.
3. Espere a área antiga sair (`tree_exited`) antes de pôr a nova.
4. Espere a região responder antes de criar inimigos (25 voltas, 0 falhas):

```gdscript
class_name NavReady
extends RefCounted

static func wait_until_queryable(region: NavigationRegion3D) -> bool:
	var probe: Vector3 = region.global_transform * region.navigation_mesh.get_vertices()[0]
	var map: RID = region.get_navigation_map()
	for _i: int in 120:
		await region.get_tree().physics_frame
		if NavigationServer3D.map_get_iteration_id(map) == 0:
			continue
		if NavigationServer3D.map_get_closest_point_owner(map, probe) == region.get_rid():
			return true
	push_error("Navigation region never became queryable")
	return false
```

- Asse a partir de colisores, com `agent_radius` 0,75.
- Desvio automático não forma cerco: o diretor dá um lugar a cada inimigo.

## Câmera
- Consulte a física em `_physics_process` e mova em `_process` com `get_global_transform_interpolated()`.
- `SpringArm3D` move os filhos no tick de física e briga com essa regra: use `cast_motion` com esfera de 0,25 m.
- Aproxima na hora, afasta devagar (4 m/s). Só muro grande empurra a câmera.
- Vista de cima: sem colisão; muros do lado da câmera com até 1,2 m ou esmaecidos.
- Quem espera a 5 ou 6 m atrás do herói está fora da tela. Confira antes de deixar atacar.
- Teleporte: mude a posição e **depois** chame `reset_physics_interpolation()`.

## Importar do Blender (glTF)
- 1 unidade = 1 m, transformações aplicadas, sem escala negativa. A frente do modelo é +Z no Godot.
- Um material por família, com o mesmo nome em todos os arquivos. Material repetido é o que deixa o Forward+ agrupar desenhos.
- Colisão pelo nome: `-convcolonly` para objetos, `-colonly` para colisão simples feita à mão. `_col` também conta, então cuidado com `wall_col`.
- Modelo externo só com licença comercial conferida e registrada em `assets/LICENCAS.csv`.

## Desempenho
- Defina o PC de referência no GDD (placa e processador). Sem isso, "60 FPS" não tem como passar nem falhar.
- Meça só no `.exe`, por uma opção `-- --bench` dentro do jogo: `-s`, `--path` e `--scene` não funcionam no exportado oficial.
- Cena de medida: 12 inimigos vivos, Giro ativo, 10 feixes, no pátio. Meta: p95 até 16,6 ms em 1080p (início).
- Para achar o gargalo: `scaling_3d_scale = 0.5`. Ficou rápido, é GPU; igual, é CPU ou geometria. Depois desligue um recurso por vez.
- `MultiMesh` só para grama e pedrinhas, um por bloco de 10 a 12 m. Esconda áreas que não são a atual nem a próxima.
- Escreva `physics/3d/physics_engine="Jolt Physics"`. `DEFAULT` ainda é o GodotPhysics3D.

## Testes e exportação
- `run.gd` não pode citar autoload nem classe que use um: dá erro ou trava. Carregue as suítes com `load()`.
- Passou só com código 0, linha `TESTS_DONE`, nenhum `SCRIPT ERROR` e limite de tempo externo. `--quit-after` termina em 0 e não prova nada.
- O preparador de shaders não funciona com `--headless`: exporte a versão final com janela.
- Só o preparador não basta: a placa ainda monta cada imagem na primeira vez que ela aparece. `Rehearsal` mostra tudo atrás da cortina; coloque lá todo inimigo, golpe e efeito novo.
- Peça de mapa grande e bando de inimigos entram aos poucos (`OpenWorld._enter_parts`, `Arena.raise_pack`), nunca num quadro só.
- `.json` e `.csv` ficam fora do pacote se não entrarem no filtro. Nomes de arquivo em minúsculas.
- Defina a pasta de save antes do primeiro save.

## Pronto quando
1. Dez voltas seguidas: todo ponto de inimigo tem caminho até o centro e o portão sempre abre.
2. Nós, objetos e órfãos voltam ao mesmo número a cada volta.
3. Capturas de cada área, coloridas e em cinza, comparadas com as referências da pessoa.
4. FPS medido no `.exe`, com a placa anotada.
5. Beleza quem aprova é a pessoa: mande as capturas e peça a opinião.