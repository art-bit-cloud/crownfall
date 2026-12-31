# Movimentos do Meshy: teste do 219 (31/12/2026)

Primeiro movimento do Meshy no Guerreiro. É só um teste em vídeo: nada daqui entrou no jogo.

1. `send_hero.py`: o Guerreiro numa peça só, com os braços abertos, para enviar.
2. No Meshy: `resize_model` (1 crédito, só para o modelo entrar na conta), `rig_model` (5) e `animate_model` com a ação 219 (3). O esqueleto pago serve para outros movimentos do Guerreiro: tarefa `01a2cb32-5b53-72ea-81e7-834310c9bc1a`, 3 créditos cada.
3. `hero_219_moves.glb`: o que voltou, no esqueleto do Mixamo. 90 quadros a 60 por segundo; o golpe passa pela frente no 36.
4. `slash_219.py`: passa para o nosso esqueleto, com a Lâmina Leve na mão direita. O giro da mão do Meshy é bom e guia a lâmina: o fio entra na direção do corte.
5. `film_219.py`: o vídeo.

**Mão:** no jogo o cabo passa uns 3 cm ao lado do centro da mão direita. Com as duas mãos quase não se vê; com uma, a espada parece solta. Aqui o lugar segue `hand_r` (`FIST`) e só o giro segue `grip_r`. Para ir ao jogo, isso tem de ser resolvido no encaixe da arma ou no clipe.

**Falta para ir ao jogo:** aprovação do dono, os outros dois golpes do combo, a passagem da guarda de duas mãos para este golpe, e o jogo escolher os golpes pela lâmina (hoje o combo é o mesmo para as três).
