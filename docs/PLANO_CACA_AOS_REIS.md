# Plano: a Caça aos Reis

> **Atualização de 30/12/2026:** o castelo do plano virou o antigo Pátio da Coroa (trono) com um calabouço embaixo, e não o Pátio Real nem a Escadaria da caçada. Save antigo deixou de ser prioridade. Onde este texto divergir, vale a seção 10 do GDD.

Análise de 30/12/2026, feita lendo o código do `main` e das branches. **É proposta: nada foi implementado, e nada começa antes da aprovação do dono.** Não foi jogado nem medido nada para este plano.

## Decidido pelo dono

- Midland está em colapso. O poder da Coroa está dividido entre sete Reis vivos, cada um no seu território. O jogador começa como simples aventureiro e toma o poder deles. A Coroa ainda não caiu: é ele quem a derruba.
- Fluxo: classe, introdução de Midland, campo aberto com tutorial, Capataz das Correntes no portão, interior do castelo, sala do trono, primeiro Rei, passagem secreta, Céu Cativo, primeira parte da Coroa ativada, Caça aos Reis.
- O Céu Cativo é uma sala secreta embaixo do castelo, com o selo da Coroa sob o chão. A Coroa central tem sete partes visuais, uma por Rei. O lobby mantém portal, espelho, mercador, forja e quadro.
- Morrer ou vencer uma caçada volta ao lobby sem perder progresso.
- Não é temporada com tempo real.
- Em aberto, de propósito: nomes, histórias e ordem dos Reis; função de mercador, forja e quadro; corvos e reação dos Reis.
- Preservar mapas, chefes, sistemas, as sete classes, os saves e o cooperativo.

## 1. Como funciona hoje

`scenes/main/main.gd` cuida de tudo. Os lugares não trocam de cena: ficam no mesmo mundo, longe um do outro, e quem não está em uso é escondido e para.

- **`main`:** menu (no campo aberto) → classe → aparência (Guerreiro) → Céu Cativo → portal → caçada em anel → Céu Cativo.
- **Branch `campo-aberto`:** o Novo jogo passa pelo campo, com as lições, e pela luta com o Capataz no portão. Vencer leva direto ao lobby.
- **Caçada:** oito bandos por volta; o oitavo é o Rei Migalha. Cada volta sobe o Perigo. Cair volta ao lobby e ao mesmo bando.
- **Save:** um arquivo só, versão 1, com classe, nível, ouro, itens, `wave`, `danger`, `boss_wins` e aparência. Não sabe nada de história nem de lugar.

## 2. O que dá para reaproveitar

| Passo novo | O que já existe | Onde |
|---|---|---|
| Classe | Telas de classe e aparência | `main` |
| Introdução | Relógio de cenas, legendas e pular; faixas de cinema | `cutscene-abertura`, `campo-aberto` |
| Campo e tutorial | Pronto, com lições por fazer e não por tempo | `campo-aberto` (`journey.gd`) |
| Capataz no portão | Cena de 29 s, luta, portão que abre | `campo-aberto` (`arrival.gd`) |
| Interior do castelo | **Não existe.** Pátio Real, Escadaria e Sala do Trono servem de primeira versão | `kingdom.tscn` |
| Primeiro Rei | Luta completa do Rei Migalha, para usar como corpo provisório | `king.gd` |
| Passagem secreta | Portas que abrem | `kingdom.gd` |
| Céu Cativo | Pronto e aprovado | `lobby_heaven.gd` |
| Corvos | Corvo que voa | `campo-aberto` (`scenes/opening/crow.gd`) |
| Outros territórios | Mapas do Bispo e da Duelista; pântano do Vharog; mundo aberto | `main`, `vharog`, `mundo-aberto` |

O anel de caçada, os inimigos, o loot, o Perigo e as classes continuam como estão.

## 3. O que precisa mudar

1. **Save:** guardar a campanha (parte 5).
2. **`main.gd`:** uma função única de viagem entre lugares, no lugar de um caminho escrito à mão para cada par. Campo, lobby e reino já têm quase os mesmos comandos (`settle`, `wake`, `sleep`, `air`, `set_away`).
3. **Chefe genérico:** hoje só o Rei Migalha pode ser chefe. `boss_came`, `_spawn_king`, `_reward`, o HUD e a música pedem a classe `King`. Bispo, Duelista e Vharog não são `King`, e quebrariam.
4. **Vitória:** hoje o herói volta sozinho 9 s depois do chefe. Na primeira vez, deve abrir a passagem e esperar.
5. **Coroa do lobby:** hoje é uma peça só. Ver a parte 4.
6. **Portal:** escolher o destino quando houver mais de um. Com um só, continua direto.
7. **Textos:** ver a parte 7.

## 4. Como ligar os cenários

- **Portão → castelo:** o fim de `Journey` (`arrived`) hoje chama o lobby. Passa a chamar o castelo.
- **Castelo, primeira versão:** a caçada já sabe começar em qualquer bando. Começar no 7 dá Pátio Real → Escadaria → Trono sem mapa novo. Limite: o caminho passa pelo Acampamento, a céu aberto. O interior de verdade entra depois, no mesmo encaixe.
- **Trono → Céu Cativo:** o Rei cai, uma passagem se abre no salão, o herói entra, a tela escurece e ele chega ao lobby.
- **Sete partes da Coroa:** manter o modelo aprovado e dividi-lo em sete fatias pelo material, cada uma com seu brilho. Não gasta créditos. Se as fatias não forem lidas de longe, fazer sete peças em volta, com `tools/build_heaven.gd`.
- **Céu Cativo → territórios:** cada território é um destino do portal, carregado só quando é escolhido.
- **Anel atual:** continua como a caçada que se repete.

## 5. Progressão dos sete Reis

Um objeto `Campaign`, dentro da `Session`, do mesmo jeito que já são o inventário e a sorte. O herói (nível, itens) fica separado do mundo (Reis, regiões).

**Vai para o save, só fatos:**

```json
"campaign": {
  "chapter": "road | castle | passage | hunt",
  "kings": {"king_1": "fallen"},
  "crown": ["king_1"],
  "regions": ["ring"],
  "seen": ["intro", "gate", "first_crown", "crows"]
}
```

- `kings` e `crown` são separados: o Rei cai no trono, mas a parte só acende quando o herói chega ao lobby. Quem fechar o jogo entre os dois não perde a cena.
- Rei que não está na lista está vivo. Cena que não está em `seen` ainda não aconteceu.

**Não vai para o save, é calculado:** evolução visual do lobby, mudanças nos territórios e caçadas liberadas. Assim nada fica desencontrado, e dá para mudar a regra sem mexer nos saves.

**Cada Rei é uma ficha** em `data/kings/`, sem código: identificação (`king_1` a `king_7`), nome (vazio por enquanto), fatia da Coroa, chefe, território e o que libera. O número é só identificação, **não é a ordem**. A ordem fica no campo "precisa de", vazio até o dono decidir.

**Reação dos Reis, se for aprovada:** um número calculado, "quantos Reis já caíram", que cada território lê para escolher a versão reforçada de seus bandos. Custa uma lista a mais por território, sem simulação de mundo.

**Regra para repetir:** vencer um Rei de novo dá loot e conta em `boss_wins`, mas não muda a campanha.

## 6. Saves existentes

1. Versão do save passa de 1 para 2. Isso é proteção: todas as branches e `.exe` usam a mesma pasta de save, e uma versão antiga gravaria por cima apagando a campanha. Com o 2, a versão antiga se recusa a gravar (regra que já existe em `save_store.gd`). Efeito colateral: nelas, um save novo aparece como se não existisse.
2. Antes da primeira gravação nova, copiar o arquivo antigo para `hero.v1.json`.
3. Save antigo entra direto no Céu Cativo, com o primeiro Rei derrotado, a primeira parte acesa e a introdução já vista. Nível, itens, ouro, onda e Perigo não mudam. Ele já estava no lobby: mandá-lo de volta seria tirar progresso.
4. Quem quiser ver o começo usa Novo jogo, que hoje apaga a partida anterior.
5. Testes: save antigo de verdade, save quebrado, save do futuro, campanha com Rei desconhecido.

## 7. Conflitos encontrados

**Técnicos**

| Conflito | Saída |
|---|---|
| Em `campo-aberto`, sair no meio do tutorial e clicar em Continuar cai no lobby. No fluxo novo, isso pularia o castelo e o Rei | O `chapter` do save diz onde continuar |
| O bando 7 tem 1,8x de vida e o Rei tem 40.000: foram feitos para quem já deu quase uma volta, não para quem saiu do tutorial | Usar a redução por luta que `campo-aberto` já criou para o Capataz e medir com o simulador |
| Chefe preso à classe `King` | Parte 3, item 3 |
| `main.gd` dá conflito com todas as branches testadas, menos `capataz-novo` | Juntar `campo-aberto` antes de mexer nele |
| `mundo-aberto`, `animais`, `batalhas` e `teste-dupla` carregam cópias do campo e do Capataz | Juntar `campo-aberto` primeiro e só depois atualizar as outras |
| Bispo, Duelista e Vharog vivem em salas de teste, com câmera e luz próprias | Trazer um por vez para o formato de território |
| Menu, reino e lobby já dividem a memória | Carregar castelo e territórios só na hora, e medir |

**Cooperativo:** ainda não há rede. O `main` tem a ficha e os comandos do herói separados e cinco lugares para nascer; `teste-dupla` tem dois jogadores no mesmo PC e continua fora do `main`. Cuidados: a campanha é do mundo (de quem abre a partida), e não do herói; gatilhos e cenas valem para todos os heróis; `journey.gd` e `arrival.gd` hoje só conhecem um; a queda só vale quando todos caíram.

**De história**

- O GDD (seção 10) e os comentários do lobby dizem que a coroa já caiu do céu. A frase "A coroa caiu. O céu veio junto." contradiz o novo rumo e deve sair. Fica sem explicação por que o céu é cativo.
- As sete constelações do lobby são as sete **classes**, não os sete Reis. As partes da Coroa precisam ser visualmente diferentes delas.
- A abertura pausada fala de um condenado que volta da morte; agora ele é um simples aventureiro. O sistema serve, o texto e o despertar não.
- O Capataz morre no portão, mas também lidera o bando 5 da caçada.
- O dono já disse que o Rei Migalha vai sair, e ele é o único chefe que já funciona no trono.
- O GDD lista mundo aberto e multijogador como "fora do jogo". Precisa ser atualizado.

## 8. Mapa das transições

```mermaid
flowchart TD
    M[Menu] -->|Novo jogo| C[Classe e aparência]
    C --> I[Introdução de Midland]
    I --> F[Campo aberto e tutorial]
    F --> P[Portão: Capataz das Correntes]
    P -->|vence| K[Interior do castelo]
    K --> T[Sala do trono: primeiro Rei]
    T -->|vence| S[Passagem secreta]
    S --> H((Céu Cativo))
    H -->|primeira vez| A[1ª parte da Coroa e corvos]
    A --> H
    H -->|portal| R[Caçada em anel]
    H -->|portal| X[Territórios dos outros seis Reis]
    R -->|vence ou cai| H
    X -->|vence: acende outra parte| H
    X -->|cai| H
    M -->|Continuar| Q{Onde parou?}
    Q -->|antes do primeiro Rei| F
    Q -->|no castelo| K
    Q -->|Rei caído, sem chegar ao lobby| S
    Q -->|já na Caça| H
```

Antes de descobrir o lobby, cair devolve ao começo do trecho: última pedra do campo, portão, entrada do castelo. Isso é proposta, porque a regra decidida fala só das caçadas.

## 9. Ordem de implementação

Branch nova `caca-aos-reis`, a partir do `main`, com a etiqueta `antes-da-caca-aos-reis`. Cada etapa termina com testes passando e imagem ou vídeo.

| # | Etapa | Pronto quando |
|---|---|---|
| 1 | Campanha no save, versão 2 e conversão dos antigos. Nada muda na tela | Save antigo abre com tudo igual |
| 2 | Aprovar e juntar `campo-aberto`; conferir o que sobra em `capataz-novo` | Novo jogo passa pelo campo e pelo portão |
| 3 | Viagem única entre lugares e Continuar no ponto certo | Fechar em cada trecho e voltar nele |
| 4 | Chefe genérico | Rei Migalha igual a antes; Bispo aparece com barra e loot num teste |
| 5 | Castelo, primeira versão, com dificuldade de começo | Do portão ao trono; o simulador vence com herói de começo |
| 6 | Queda do Rei, passagem e primeira chegada ao Céu Cativo | Percurso inteiro sem corte errado, também ao fechar no meio |
| 7 | Sete partes da Coroa | Imagens com 0, 1, 4 e 7 acesas, para o dono aprovar |
| 8 | Portal com destinos e caçada repetível | Vencer e cair voltam ao lobby com tudo salvo |
| 9 | Introdução de Midland e corvos, com imagens do próprio jogo | Assistir e pular deixam o mesmo estado |
| 10 | Primeiro território, com um chefe pronto que o dono escolher | Vencer acende a segunda parte |
| 11 | Interior de castelo definitivo | O dono aprova o visual |
| 12 | Reação dos Reis, se aprovada | O território muda depois de uma vitória |

Da 1 à 8 o jogo já tem começo, meio e retorno, sem gastar créditos. As etapas 11 e 12 podem esperar.

## 10. Sugestões (nada disto está decidido)

- **Trocar o nome Midland.** É o nome do reino de Berserk, também fantasia sombria. Num jogo público, pode gerar comparação e problema. A regra do projeto é não usar nomes de outras obras.
- **Primeiro Rei provisório:** usar a luta do Rei Migalha sem o nome nem as falas, até existir o definitivo.
- **Bispo, Duelista e Vharog como Reis:** já são três das seis lutas que faltam. O dono decide se são Reis ou servos deles.
- **Título na hora certa:** mostrar CROWNFALL quando o primeiro Rei cai, e não no Capataz.
- **Capataz só no portão:** pôr outro líder no bando 5.
- **Corvos curtos:** uns 15 segundos, com pular.
- **Reação simples:** reforço nos bandos e uma mudança visível por território, sem exército simulado.
- **Um território completo antes dos outros:** ele mostra o custo real dos demais.
