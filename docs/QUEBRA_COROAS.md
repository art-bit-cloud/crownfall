# Quebra-Coroas (classe nova, experiência com o Meshy)

Situação em 31/12/2026: **nome e ideia aprovados; os três primeiros esboços (Renegado, Penitente e martelo, 12 créditos) foram reprovados pelo dono: "muito genérico".** Não usar nem gerar modelo deles. Nenhum modelo ou movimento gerado.

## Ideia

Classe jogável com martelo de guerra. Cada martelada arranca lascas da armadura do inimigo; as lascas grudam nele e viram proteção. Na suprema, ele solta todas de uma vez. Habilidades, números e nomes ainda não foram definidos.

## Os dois visuais

Os dois têm o mesmo corpo (alto, largo, ombros pesados), para usar os mesmos movimentos. Silhueta diferente da do Guerreiro: mais largo, placas desiguais e um ombro muito maior que o outro.

1. **Renegado:** armadura negra com dourado gasto, capa vermelha rasgada, elmo fechado e amassado, coroas quebradas presas no cinto, um ombro de bigorna.
2. **Penitente:** capuz rasgado sobre máscara de ferro, ferro velho, osso, faixas de pano e correntes. Sem capa vermelha.

**Martelo**, imagem e modelo à parte: cabo longo de ferro e couro, cabeça de bigorna com uma coroa partida cravada. Os dois visuais usam o mesmo.

## Descrições para gerar (proporção 3:4, 1 imagem cada)

Base, no fim das duas primeiras: `Full body, front view, single character, standing in a relaxed A-pose, arms slightly away from the body, empty open hands, legs apart, whole figure in frame, plain light gray background, even studio light, realistic dark fantasy game character, detailed steel, leather and cloth, helmet, chest and gauntlets as clearly separate pieces. No weapon, no text, no outline, no cartoon style.`

- **Renegado:** `A huge broad-shouldered renegade knight who hunts kings. Heavy blackened steel armor with worn gold trim, dented closed helm, one oversized anvil-shaped left pauldron, smaller right pauldron, torn dark red cape hanging behind, broken royal crowns chained to his belt.`
- **Penitente:** `A huge broad-shouldered penitent executioner of kings. Ragged dark hood over a plain rusted iron mask, mismatched old iron plates, bone fragments tied to the armor, wrapped cloth strips, heavy chains around the torso, one oversized iron left pauldron, short torn cloth at the waist, no cape.`
- **Martelo:** `A massive two-handed war hammer, long dark iron shaft wrapped in worn leather, anvil-shaped steel head with a broken golden crown embedded in it, full weapon in frame, side view, plain light gray background, realistic dark fantasy, no hands, no text.`

## Custo

- **Esboços pelo site do Tripo Studio:** as seis imagens anteriores saíram com custo 0 pela cota da conta (`docs/ESBOCOS.md`). Conferir o 0 ao lado do botão; se não for 0, parar e avisar.
- **Esboços pela API do Meshy:** de 3 a 9 créditos por imagem, conforme o gerador. Três imagens: de 9 a 27.
- **Depois, só com novo ok:** 2 modelos (60), martelo (30), 2 esqueletos (10), uns 12 movimentos (36): cerca de 136, sem refazer nada.

## Cuidados com o Meshy

- Esqueleto: modelo com textura, GLB, até 380 mil triângulos, rosto virado para +Z. Aceita bípede e quadrúpede.
- Movimentos candidatos: Combat_Stance (89), Heavy_Hammer_Swing (128), Charged_Ground_Slam (127), Weapon_Combo (199), Two_Handed_Parry (149), Roll_Dodge (158), Hit_Reaction (178), Knock_Down (187).
- A versão 1 da API para em 15/03/2027: usar a 2.
- Conexão: `claude mcp login meshy`, com a conta do dono, sem chave. Se um dia houver chave, ela nunca entra no repositório.

## Próximos passos

1. Feito: esboços no Meshy. 2. Esperar o ok do dono. 3. Um modelo só, com parado, correr e três marteladas, na sala de teste. 4. Se agradar, o segundo visual e as habilidades.

## Segunda leva de ideias (31/12/2026, sem decisão)

Regra: a silhueta tem de ser reconhecida só pela sombra, e o corpo tem de contar a história. Nada de "cavaleiro com enfeite".

1. **Coroa Derretida (recomendada):** as coroas dos vencidos foram fundidas em cima dele. Ouro escorrido cobre metade do rosto e do corpo negro; pontas de coroa saem dos ombros e das costas como espinhos. Martelo: um bolo de coroas fundidas. As lascas da habilidade viram parte dessa casca.
2. **Ladrão do Trono:** gigante curvado que carrega nas costas, preso por correntes, o trono partido de um rei. Martelo: a cabeça de pedra da estátua desse rei.
3. **Estátua sem Rosto:** a estátua de um rei que arrancou o próprio rosto e desceu do pedestal. Mármore negro rachado, ouro nas rachaduras, um braço maior que o outro. Martelo: um pedaço do pedestal.

## Terceira leva de ideias (31/12/2026, a pedido do dono, sem decisão)

4. **Gaiola:** o peito é uma gaiola de ferro aberta, com a alma de um rei presa dentro, em brasa. Cada golpe a alimenta; na suprema, ele abre a gaiola. Martelo: um cadeado gigante.
5. **Viúva dos Sete Reis:** mulher muito alta e magra, luto negro, véu longo, sete alianças enormes girando atrás dela como auréola. Martelo: uma lápide presa numa haste. A cada Rei vencido, uma aliança se quebra.
6. **Rei nas Costas:** um rei velho e minúsculo, deposto, amarrado às costas do guarda gigante e cego, que luta por ele. O rei aponta, o guarda bate.
7. **Homem-Forja:** a barriga é uma fornalha acesa. Ele enfia o martelo nela para esquentar, e o ferro muda de cor conforme o calor.
8. **Bobo da Corte:** o bobo que matou o próprio rei. Magro, torto, máscara sorridente de porcelana rachada, guizos feitos de coroas. Martelo enorme demais para o corpo, que o arrasta junto.

Recomendadas: 5 e 8, por fugirem do gigante de armadura; 4 pela habilidade.

## Mudança de rumo (31/12/2026)

O dono lembrou que o jogo ainda não tem um mago jogável (só o Necromante e a Sineira usam magia; os magos da fumaça são do mundo aberto). Nenhuma das ideias acima foi escolhida. Ideias de mago propostas, sem decisão:

1. **Astrônomo Cego:** olhos vendados com ouro, anéis de um astrolábio enorme girando em volta do corpo. Puxa pedaços do céu; cada feitiço alinha um anel, e com todos alinhados cai uma estrela. Sem cajado.
2. **Escriba Proibido:** magia escrita. Tiras de pergaminho saem do corpo e das mangas; ele escreve no chão e no inimigo, e a palavra acontece depois. Ficar parado completa a frase.
3. **Mago de Vidro:** corpo de vidro rachado com uma tempestade dentro. Quanto mais magia usa, mais racha e mais forte fica; ao esfriar, se recompõe.

### Esboço do Astrônomo Cego

`docs/estudos/esbocos/astronomo_cego.png`, gerado no Meshy em 31/12/2026 (Nano Banana 3, 4 créditos), **reprovado pelo dono em 31/12 ("horrível")**. Tinha: venda de ouro, estrela no peito, braços queimados com constelações, anéis quebrados. A melhorar: o casaco de lapela e as botas parecem modernos; trocar por manto antigo. No modelo 3D, gerar o corpo **sem os anéis** e fazer os três anéis como peças separadas, girando pelo jogo. Nenhum modelo gerado.

### Mago no clima da referência do dono (31/12/2026)

O dono mandou uma imagem de referência (não está no repositório, é arte de outra pessoa) e pediu para se inspirar nela. **O que ele gosta:** capuz fundo com o rosto no escuro, manto pesado de penas pretas nos ombros, muitas camadas de pano rasgado até o chão, cintos cheios de frascos, ossos e talismãs, cajado alto com pedra vermelha acesa soltando faíscas, cor escura com um só ponto de luz. Pegar a sensação, não copiar.

**Nossa versão, Mago dos Corvos (nome provisório):** penas dos corvos que anunciam a queda dos Reis; no cajado, uma coroa quebrada segura a brasa vermelha; no cinto, anéis e selos de reis mortos e crânios de corvo.

**Esboço gerado em 31/12/2026** (Nano Banana 3, 4 créditos), à espera do dono: `docs/estudos/esbocos/mago_dos_corvos_fundo.png` (para ver) e `mago_dos_corvos.png` (recorte original do Meshy). Para o 3D falta, só com o ok dele: imagem do corpo de frente, braços abertos, mãos vazias e capa menos esvoaçante; e imagem do cajado sozinho. Capa, penas e trapos precisam de movimento próprio.

**Mago dos Corvos aprovado pelo dono em 31/12/2026, até 86 créditos no teste.** Gastos até aqui: 8 (duas imagens). Imagens para o 3D: `mago_corvos_corpo.png` e `mago_corvos_cajado.png` (recorte do Meshy; as de final `_fundo` são só para ver). Próximo, depois de ele ver as imagens: modelo do mago (30), do cajado (30), conferência e esqueleto (6), parado e três magias (12). Tarefas do Meshy: corpo `01a2cad7-7952-70c3-9d66-64b59ef74dce`, cajado `01a2cad7-8694-7160-918a-ba4338348404`.

## Habilidades do Mago dos Corvos (proposta de 31/12/2026)

O dono pediu para decidir as habilidades. Proposta, **sem resposta dele ainda**:

- **Q:** um corvo marca o inimigo e volta trazendo uma brasa.
- **E:** um bando carrega o mago e deixa penas em chamas no caminho.
- **F:** a coroa cai em volta de um grupo e queima quem tentar sair.
- **R:** a revoada ataca todos os marcados de uma vez, mais forte a cada brasa guardada.

Imagens aprovadas para o 3D em 31/12 ("pode seguir", até 78 créditos). Tarefas do Meshy: modelo do mago `01a2cad8-d041-734d-85d7-1f8489b82bb4`, do cajado `01a2cad8-d665-7543-bda7-40778995b590`.

## Habilidades decididas pelo dono (31/12/2026)

Substituem a proposta dos corvos. O mago é de **magia negra e do céu**. Pedido dele: efeito visual e som em tudo.

1. **(Q)** Dispara um disco de magia negra. Ao atingir o alvo, ele se dissipa e se separa em mais discos, que atingem os inimigos próximos. Se não houver outros, todos atacam o mesmo alvo.
2. **(E)** Dispara um disco mágico que gera um círculo; o círculo põe uma penalidade (debuff) nos inimigos.
3. **(F)** Puxa uma estrela do céu, com dano em área.
4. **(R)** Puxa uma série de planetas, que atacam os alvos em área.

Premissas até ele dizer outra coisa: Q, E, F e R nesta ordem; qual é a penalidade do círculo, os números e os nomes são escolha nossa.

### Como ficou no jogo (aprovado pelo dono em 31/12/2026)

Classe `crow_mage`, a oitava da lista. Golpe comum: disco pequeno; dois discos que abrem e fecham no alvo; sol negro sob o alvo.

| Tecla | Nome provisório | O que faz | Recarga |
|---|---|---|---|
| Q | Disco Partido | 1,7 de dano; quebra em 6 pedaços de 0,45, um para cada inimigo a até 9 m, ou todos no mesmo | 6 s |
| E | Eclipse | Círculo de 4,4 m por 7 s: quem está dentro anda pela metade e recebe 25% a mais de dano | 14 s |
| F | Estrela Arrancada | 4,4 de dano em 4 m, no momento em que o cajado bate no chão | 15 s |
| R | Órbita Final | Seis planetas de 1,5 de dano em 2,7 m e o último, com anéis, de 5,0 em 5,4 m | 45 s |

- Regras e efeitos: `scenes/player/crow_mage/`. Números: `data/attacks/crow_*.tres`. Penalidade: `curse()` em `scenes/enemies/enemy.gd`.
- Sons: `node tools/make_crow_sounds.js`. Ícones: `art/crow_icons.py`. Teste: `tests/test_crow_mage.gd`.
- Ver: `tools/film.sh -- crow_film`.
