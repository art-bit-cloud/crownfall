# Animais para farmar (branch `animais`, saiu de `mundo-aberto` 4384379)

**Pedido do dono (30/12/2026):** usar o Tripo para criar animais espalhados pelo mundo aberto, para farmar.

**Leitura usada:** farmar = caçar para ganhar experiência e loot. Primeira leva, um modelo de cada, com imagens antes de fazer mais:

| Animal | Comportamento | Prêmio sugerido |
|---|---|---|
| Lobo | ataca em grupo | experiência e ouro |
| Cervo | foge | pouca experiência, chance alta de orbe de cura |
| Javali | investe quando provocado | mais experiência e ouro |

Equipamento continua caindo só de chefe.

**Feito:** branch criada; movimentos pesquisados. O Tripo monta esqueleto de quatro patas, mas a lista pronta dele para quadrúpede só tem `preset:quadruped:walk`.

**Proposta, esperando o sim do dono:** corpos, esqueleto e andar no Tripo; correr, atacar e morrer do pacote gratuito "Ultimate Animated Animal Pack", da Quaternius (CC0, 12 animais, mais de 12 movimentos cada), passados para os nossos corpos. Falta baixar e conferir se servem.

**Créditos gastos:** 0. Estimativa da leva: 200 a 300 (a ferramenta não mostra preço nem saldo).

**Falta:** resposta do dono; gerar e mostrar os três; movimentos; grupos que reaparecem; loot; teste; vídeo.

## Atualização de 30/12/2026

- O dono autorizou os créditos e o pacote da Quaternius. Os três animais têm corpo, movimentos, comportamento, loot e bandos (`scenes/areas/world/herds.gd`).
- Bandos mudados para clareiras: os pinheiros tampavam os animais.
- Cabeça corrigida a pedido do dono: ao pastar, o pescoço girava demais e a cabeça entrava no peito. O limite é `NECK_FLOOR`, em `art/animals.py`; vale para pastar e para a presada do javali.
- Refazer os modelos: `blender -b --factory-startup --python art/animals.py -- wolf stag boar`, depois importar.
- Filmar: `tools/animals_film.gd`, com `act=stag`, `act=boar` ou `act=wolf`.
- Falta: o dono ver e aprovar. Os 2 testes que falham em `test_world.gd` são do `mundo-aberto` (emendas e caminho dos inimigos).

## Comendo: efeito e som (30/12/2026)

- Cervo arranca capim, javali fuça a terra e grunhe, lobo rasga carne e rosna. Cada mordida tem puxada da cabeça, efeito e som no mesmo instante.
- Momentos das mordidas: `tears` e `chews` em `data/enemies/*.tres`. O `art/animals.py` imprime os do cervo e do javali (linha BITES); se mudar o movimento, copie os números.
- Sons: `node tools/make_animal_sounds.js` refaz `assets/audio/animals` e `scripts/animal_sounds.gd`. Têm vozes próprias (`Sounds.murmur`), para não calar os golpes.
- Partículas: `Vfx.feed`. Crescem com a distância, porque lobo e cervo só comem a uns 20 m da câmera.
- Filmar: `animals_film ... meal` (de perto) ou `meal far` (distância do jogo).
- Lugar novo de bando: longe da água (há teste) e a mais de 72 m dos grupos de inimigos.
- Os lobos comem uma carcaça: o nosso cervo caído, com ferida e costelas de `art/carcass.py` (sem créditos). Refazer: `art/animals.py -- stag`, depois `art/carcass.py`, no Blender.
- `scenes/enemies/carcass.gd` guarda o lugar de cada lobo (`SEATS`, até quatro), o desvio em volta do corpo e o capim deitado (`laid_place` em `field_grass.gdshader`, só a carcaça mais perto).
- A carcaça chega com o bando e some com ele. Se o bando for morto, ela fica e serve ao próximo.
