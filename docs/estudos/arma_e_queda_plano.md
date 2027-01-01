# Sacar a arma correndo, queda e pouso: plano

Escrito em 01/01/2027, só lendo o código da `feature/advanced-locomotion` (aa7dcf19). **Nada foi programado nem visto rodando.** Começar só depois que o Mago dos Corvos estiver pronto: mexe nos mesmos arquivos (`player.gd`, `character_visual.gd`).

Pedido do dono (01/01): movimentação como no vídeo "Advanced Locomotion". Decidido: **só queda e pouso, sem tecla de pulo.** Não mudar velocidade, dano, esquiva nem área de acerto.

## 1. Sacar e guardar correndo

**Hoje:** `_toggle_stance` toca `draw` (22 ticks; a arma troca de lugar no 9) ou `sheathe` (26; no 15) no corpo inteiro. Em movimento, `_play_steps` pede andar ou correr já no tick seguinte e corta o gesto. A arma troca de lugar sem a mão ir buscá-la.

**Fazer:** uma camada só do tronco para cima, no molde de `drink_pose.gd`, que já bebe correndo. Componente novo `scenes/components/stance_pose.gd` (`SkeletonModifier3D`):
- Lê `draw` ou `sheathe` da própria classe e aplica em `spine`, `head`, `arm_*`, `fore_*`, `hand_*`. Quadril e pernas seguem com os passos.
- Gira em relação ao tronco da corrida, senão o balanço do quadril entorta o braço.
- Entra em uns 5 ticks e sai em 8. Golpe, esquiva, dano ou queda cortam em 5, como `DrinkPose.stop()`.
- Fica depois da ponte (`PoseBridge`) e antes da capa e dos braços em repouso.
- Parado continua o gesto de hoje. Se ele começar a andar no meio, a camada assume do mesmo ponto; se parar, ela termina o gesto.
- A arma troca de lugar nos mesmos ticks (`DRAW_GRAB`, `SHEATHE_DROP`). **O ataque continua sem esperar a arma** (`_arm_now`).

**Cuidados:** frasco e saque usam a mesma mão em Ninja e nas adagas (arma nas duas mãos): o segundo pedido espera ou corta o primeiro. O passo de mira travada também tem de aceitar a camada. Lutador e Algoz não têm som de saque: manter.

## 2. Queda e pouso

**Hoje:** fora do chão, ele segue no estado `MOVE`, com a corrida tocando no ar, e pousa sem reação. Os pés já se soltam do terreno (`stands_on_ground`). Um degrau de até 0,3 m não conta: o corpo cola no chão (`floor_snap_length`).

**Fazer:** componente novo `scenes/components/fall_pose.gd`, só imagem, sem estado novo no herói. Assim nenhum comando espera a queda.
- **Entrar:** só depois de uns 6 ticks no ar, para emenda de ladeira não disparar.
- **No ar:** braços abrem um pouco, joelhos meio dobrados, tronco acompanha a descida.
- **Pousar:** quadril desce e volta por mola, pela velocidade de queda do tick anterior ao chão. Correndo, ele segue no passo; parado, os pés assentam.
- **Queda alta:** mola mais funda, poeira (`effects.dust`) e som de passo mais pesado. Nunca trava, nunca tira vida.
- Passar por `BodyWeight` e `FootPlant`, que já dobram o joelho pelo quadril.

**Conferir antes, parece erro antigo:** no estado `DODGE` a velocidade é refeita todo tick com altura zero. Pelo código, quem esquiva para fora de uma beirada quase flutua até a esquiva acabar. Corrigir mantendo `velocity.y` muda só isso, mas precisa de teste próprio.

## 3. Onde a queda apareceria

Conta feita sobre `assets/map/world/height.res`, a 6 m/s, em oito direções. Não inclui árvores, pedras, muros nem outros mapas, e não foi andada no jogo.

- No vale (até 104 m do meio), só **0,5%** do chão alcançável fica a 1,5 m de uma queda: 363 de 75.717 pontos. Só 57 deles têm queda de até 3 m.
- No mundo todo, 0,8%, quase tudo nos paredões de fora.
- Exemplos (x, z, queda): (-22, 738) 1,9 m; (-98, 582) 3,1 m; (22, 572) 3,8 m; (-72, 890) 6,6 m.

**Consequência:** do jeito que os mapas estão, o jogador quase nunca veria a queda. **Decisão do dono, ainda aberta:** manter assim, ou pôr alguns degraus e barrancos baixos (1 a 2 m) perto da estrada. O relevo está aprovado, então só com o ok dele. Ao pôr: sempre com volta a pé, e sem cortar o caminho dos inimigos.

## 4. Ordem e testes

1. Saque no Guerreiro: vídeo antes e depois, normal e lento. Ok do dono.
2. Queda e pouso no Guerreiro, numa pista de teste com degraus de 0,5, 1, 2 e 4 m. Ok do dono.
3. Outras classes, uma por vez; conferir saia (Sineira), capa e asas no ar.

Testes novos:
- pernas seguem no ritmo durante o saque, e a arma troca no tick certo;
- ataque e esquiva saem no mesmo tick com e sem saque ou queda;
- ladeira e degrau de 0,3 m não disparam a queda;
- correndo, a velocidade depois do pouso é a mesma;
- esquiva para fora da beirada cai normalmente.

Créditos: nenhum previsto. Um Godot por vez, em prioridade baixa; bateria completa só com o ok do dono.
