# Marco 1 · Núcleo de combate e produção · desenho

Épico: #57 (etiqueta `marco-1`).
Base: `docs/MVP_ESCOPO.md` seção 3 (Marco 1), GDD v0.10 §3, §4, §5, §9, §10, §11, §12, §17, decisões D1 a D11.
Data: 2026-12-04 · Pedido do Arthur: "vai desenvolvendo até que o Marco 1 esteja pronto para teste de release; o que depender do John fica pendente como pedido; enquanto isso, desenvolver o que não está travado".

O Arthur pediu para avançar sem perguntas. Tudo aqui que não vem do GDD, do escopo ou de uma decisão registrada é **decisão do construtor**, marcada com [C]. O que é regra ou número de jogo e eu precisei escolher é **proposta**, marcada com [P]: tem pedido de resposta aberto para o John, fica em dado ou num ponto único do código e é fácil de trocar.

O desenho passou por uma revisão de arquitetura independente antes do plano; as correções dela já estão no texto.

## Intenção

Ter a fase "praia de Troia" jogável do começo ao fim no link de teste: 3 rotas, 10 ondas, inimigos fracos em 3 níveis, castelo com 20 vidas, Comida e Ouro, tropas montadas no castelo, bandeira, combate do GDD §11, uma torre com evoluções, sinalizador, pausas e 2x, e o registro da partida que o roteiro de teste pede. Com isso o Arthur e o John fazem o teste do Marco 1 (H-01 a H-03).

## Objetivos

- Regras do jogo em código puro (`jogo/nucleo/`), testadas sem abrir tela, em passos fixos e reproduzíveis (GDD §17).
- Todo número do jogo em dados (`jogo/dados/`), nunca dentro de regra ou de tela.
- A tela só desenha o estado e manda comandos.
- Ver o jogo na tela cedo: a primeira tela vem logo depois dos inimigos andarem.
- Ao final, um link único para o teste de release do Marco 1.

## Fora do escopo

Eras e evoluções de tropa (Marco 2); herói, Favor e tutorial (Marco 3); arte final, som e música; salvar progresso; APK. Tudo do `docs/MVP_ESCOPO.md` seção 5.

## Anti-objetivos (falharia mesmo funcionando)

- Regra de jogo dentro de script de cena ou de nó.
- Número de balanceamento escrito no código.
- Partida que dá resultado diferente com os mesmos comandos.
- Proposta minha apresentada como decisão do John.
- Tela que esconde por que o jogador perdeu (H-02).

## Restrições

- Godot 4.7.2, Compatibility, web sem threads, em pé, 1080 × 1920 de base (D10, D11, #18).
- Só a biblioteca do Godot e o GUT.
- Regra de ouro: o agente não aprova nem faz merge. Uma história = um PR.
- A homologação fica para o fim do marco (pedido do Arthur). Então os PRs do marco formam uma **pilha**: cada PR parte da branch da história anterior e aponta para ela. O link do PR do topo da pilha é o jogo inteiro até ali. Correções entram sempre no topo. Na hora de aprovar, o merge é de baixo para cima. [C]
- `docs/STATUS_V0.md` (#21, PR #55) e `docs/ROTEIRO_TESTE_MARCO_1.md` (#22, PR #56) ainda não estão no `main`; este desenho os cita pelos PRs.

## Abordagens consideradas

| | Abordagem | Troca | Escolha |
|---|---|---|---|
| A | Simulação em código puro com passos fixos; a tela lê o estado e manda comandos | Testável sem tela, reproduzível, pronta para online (GDD §17). Exige disciplina e uma camada de desenho separada | **Escolhida** (é o que o GDD §17 e o desenho da #18 já pedem) |
| B | Cada unidade como nó do Godot com a sua lógica (`_physics_process`, `Area3D` para os raios) | Rápido de ver na tela; regra presa ao motor, difícil de testar, resultado depende do quadro | Descartada |
| C | Biblioteca pronta de tower defense ou de ECS | Código de terceiros, contra o desenho da #18 | Descartada |

## O que foi decidido

### 1. Camadas e pastas

```
jogo/
  nucleo/                regras puras (RefCounted), sem nós nem cenas
    combate/             dano, raios, bloqueio, alvo, projéteis
    mapa/                rotas, posições, distâncias, castelo, pontos de torre
    partida/             relógio, partida (estado raiz), comandos, fim de fase
    sistemas/            economia, ondas, tropas, torres, registro, castelo, inimigos
    fichas/              scripts dos Resources (contratos de dados)
  dados/                 números do jogo (.tres) e o catálogo que os carrega
  telas/partida/         desenha o estado, recebe toques, manda comandos
  testes/                espelha as pastas acima (GUT)
```

Regras:

- `nucleo/` não usa `Node`, `SceneTree`, entrada, relógio de parede nem sorteio sem semente.
- `telas/` não muda estado por conta própria: chama comandos da partida.
  Duas exceções, as duas da tela: o modo de carga cria inimigos direto (`criar_inimigo`), porque existe só para medir desempenho e não é partida de verdade; e a tela recolhe os eventos a cada quadro para a lista não crescer.
- Guardar e ler o que é do jogador (os presets, em `user://`) é da camada da tela (`telas/guarda_de_presets.gd` e `telas/partida/presets_do_jogador.gd`), nunca do núcleo: ele não lê nem grava arquivo. A tela monta uma cópia da ficha da fase com o que está guardado e a entrega à partida; a ficha do catálogo nunca muda (história N14, #138).
- As regras recebem fichas prontas. Só quem monta a partida (ou um teste) chama o catálogo.
- **Teste de regra usa ficha criada no próprio teste**, para não quebrar quando o John ajustar um número. Só os testes de dados leem os arquivos de `jogo/dados/`.
- Cada sistema novo (economia, tropas, combate, torres) entra como classe própria em `nucleo/sistemas/` ou `nucleo/combate/`. `Partida` só coordena: guarda a ordem do passo e repassa os comandos.
- Dependências dos sistemas: o que é fixo pela partida inteira (a ficha da fase, o mapa, a economia, o registro, os eventos) vai no construtor; o que muda a cada chamada (o passo, o ponto tocado, a composição) vai por parâmetro.

### 2. Medidas [C]

- **Unidade de mapa (u):** 1 u = 1 diâmetro de uma infantaria. É a medida relativa da tabela de status (raio corpo a corpo = 3 u).
- **Tamanho desenhado** é coisa da tela e fica separado de 1 u, porque a H-04 (#59) ainda decide câmera e tamanho.
- **Passo fixo:** 20 passos por segundo (0,05 s). A tela pode desenhar mais vezes, suavizando entre dois passos.
- **Tempo de partida** conta em passos. Intervalos e esperas viram números inteiros de passos.
- **Comida e Ouro são inteiros.** A renda por tempo entra de 1 em 1 a cada 20 passos. O retorno de 15% arredonda para o inteiro mais próximo, meio para cima (70 → 11).
- Dano e vida em ponto flutuante, arredondados só na exibição, dano mínimo 1 (GDD §11.6).

### 3. Dados

Cada ficha é um `Resource` com contrato fixo (GDD §17), carregada por um índice explícito (`Catalogo`), nunca listando pastas (listar `res://` pode falhar só no export). Cada arquivo de dados tem teste de contrato, porque num `.tres` escrito à mão um campo errado vira zero em silêncio.

| Ficha | Campos |
|---|---|
| `FichaUnidade` | id, nome, lado, linha, nível, vida, ataque, defesa, intervalo, raio, velocidade, bloqueio, à distância, custo de Comida, pontos de onda, Comida e Ouro por abate |
| `FichaTorre` e `FichaNivelTorre` | preço de construir, velocidade da flecha e pausa entre as flechas de um disparo [C]; por nível: custo, ataque por flecha, flechas por disparo, intervalo, raio, era exigida |
| `FichaFase` | mapa (rotas, portão, raio do castelo, pontos de torre), a torre da fase, velocidade base, saldo inicial, vidas, espera entre ondas, renda por tempo, retorno por unidade morta, extra da antecipação, presets, lista de ondas |
| `FichaOnda` | grupos: qual inimigo, quantos, em qual rota, atraso e espaçamento |

Os números de status vêm da proposta do PR #55 (#21, aguardando o John). Com os dados em `jogo/dados/`, eles passam a ser a fonte; o documento do PR #55 vira a explicação e aponta para eles.

### 4. Mapa lógico

- **Rota:** uma linha quebrada do ponto de entrada até a borda do círculo do castelo. O inimigo anda por ela pela distância percorrida `s`.
- **Caminho do inimigo:** a rota mais a travessia do castelo, do fim da rota até o portão, em linha reta. O `s` do inimigo continua crescendo além do comprimento da rota [C]; quem converte `s` em ponto, em `Posicao` e em "quanto falta" é o `Mapa` (`ponto_do`, `posicao_do`, `falta_para_o_portao`, `comprimento_ate_o_portao`), num lugar só.
- **Castelo:** portão (um ponto) e raio do castelo (um círculo onde tropas podem ficar). As três rotas terminam na borda desse círculo, espaçadas (GDD §10).
- **O inimigo tira a vida e some ao chegar ao portão**, depois de cruzar o círculo do castelo. Enquanto cruza, pode ser bloqueado, atingido pela torre e morto como em qualquer outro lugar, e a tropa no portão é a última defesa das três rotas. Decidido pelo John no #83 (opção B). (Antes valia a proposta provisória: a vida era tirada no fim da rota, na borda do círculo.)
- **Posição** é um de dois tipos: `(rota, s)` ou `(castelo, x, y)`. Não há busca em grafo: as rotas só se ligam pelo castelo.
- **Distância a pé** é conta fechada: na mesma rota, a diferença de `s`; entre rotas, o que falta de cada uma até o castelo mais a travessia do círculo em linha reta.
- **Destino da tropa:** qualquer ponto das rotas ou do círculo (GDD §5.3). Um toque fora disso vai para o ponto válido mais próximo.
- **Ponto de torre:** posição fixa. A base não é caminhável (GDD §10); no Marco 1 isso só aparece na distância a pé, que nunca corta caminho entre rotas.
- **Largura da rota:** só para espalhar unidades na tela e para as fileiras; a regra usa a linha central.

### 5. Estado da partida e comandos

`Partida` é a raiz: economia, castelo, ondas, inimigos, tropas, torres, projéteis, bandeira, registro e o relógio. Avança um passo por vez (`avancar_passo`).

O **relógio** converte tempo real em passos: recebe o tempo do quadro, respeita pausa e velocidade e tem teto de passos por chamada (quando a aba volta do fundo o quadro vem enorme). A tela pausa a partida ao perder o foco. Pausa e 2x não mudam nenhuma regra: só quantos passos rodam.

Comandos: `chamar_primeira_onda`, `antecipar_onda(origem)`, `comprar_tropa(composição)`, `repetir_ultima_tropa`, `comprar_preset(faixa)`, `mover_bandeira(ponto)`, `mover_tropa(tropa, ponto)`, `construir_torre(ponto)`, `evoluir_torre(ponto)`, `desistir`, `pausar_menu`, `pausar_tatica`, `retomar`, `definir_velocidade(1 ou 2)`.

- Cada comando devolve se foi aceito e, se não, o motivo (saldo, pausa, fora do mapa).
- **Torre (GDD §9):** `construir_torre` recusa, nesta ordem, partida encerrada, pausa, ponto inválido (fora da lista, ou fase sem torre), ponto ocupado e sem Ouro; `evoluir_torre` recusa partida encerrada, pausa, sem torre no ponto, nível máximo, era insuficiente (o próximo nível exige era maior que a do castelo, que é 1 até o Marco 2) e sem Ouro. Aceito, paga o Ouro e avisa (`TORRE_CONSTRUIDA` ou `TORRE_EVOLUIDA`, com o ponto). A torre não é destruída nem vendida no Marco 1: inimigos comuns não destroem torres. [C]
- A D6 vale: todo comando de jogo funciona em tempo de partida, com ou sem onda. Em pausa só funcionam `retomar`, as próprias pausas, `definir_velocidade` e `desistir` (que sai do menu de pausa). Montar a tropa e salvar preset também não valem em pausa.
- Na pausa tática o jogador **olha e seleciona** (isso é da tela), mas nenhum comando de jogo é aceito (GDD §3.2 e D6).
- `desistir` encerra com derrota (GDD §3.4).
- Os comandos de jogo aceitos ficam numa lista de `Comando` (passo, nome, dados): é o que permite repetir uma partida igual. Pausa e velocidade não entram na lista, porque não mudam o resultado, só quando os passos rodam.

O que a tela precisa saber que aconteceu (morte, flecha, vida perdida, onda nova) sai numa lista de **eventos do passo**.

### 6. Ordem de um passo [C]

1. Ondas: contagem da espera, entrada de inimigos.
2. Economia: renda por tempo.
3. Bloqueio: quem luta com quem (bloqueios, ajuda, a presa do excedente e a mira dos arqueiros dos dois lados) e qual tropa em marcha para para lutar no caminho.
4. Alvos das torres: a trava de cada torre, com os inimigos onde estão antes de andar.
5. Movimento: inimigos na rota (o arqueiro inimigo com mira não anda), inimigos fora dela (até a presa ou de volta ao caminho), tropas para o destino (a que parou para lutar no caminho não anda), unidades para o alvo ou para o seu lugar.
6. Disparos: as torres, contra o alvo escolhido no item 4; depois os arqueiros, contra a mira do item 3 (primeiro os do jogador, depois os inimigos). [C]
7. Voo das flechas: cada uma anda; a que chega soma o dano no acúmulo do passo: no inimigo, com a fonte de quem atirou; na unidade, com a linha do inimigo que atirou.
8. Revide e golpes corpo a corpo, somados no mesmo acúmulo depois das flechas, e a aplicação do dano somado. O dano do passo é **somado primeiro e aplicado depois**; só então as mortes. Assim dois que se matam no mesmo passo morrem os dois, e ninguém leva vantagem por ter sido criado antes.
9. Mortes: inimigos (recompensa e abate pela fonte do último dano), depois unidades (retorno e herança do bloqueio) e tropas vazias.
10. Castelo: inimigo que chegou ao portão tira as vidas dele e some.
11. Fim de fase.

Listas percorridas sempre na ordem de criação (ids crescentes): é isso que deixa a partida reproduzível.

**Fim de fase:** vitória quando a última onda já entrou e não sobra inimigo vivo, tenha o último morrido ou chegado ao portão com vidas sobrando (decidido no #84, opção A). Derrota quando as vidas chegam a zero ou o jogador desiste.

### 7. Combate (GDD §11)

O GDD §2.6 pede duas etapas: primeiro o mínimo (um bloqueador por inimigo), depois o completo.

**Classes do combate** (`nucleo/combate/`, arrumadas na N15, #151). O `Combate` decide os vínculos do passo (bloqueio, ajuda, revide e herança, com o vínculo de bloqueio escrito num lugar só), troca os golpes e resolve as mortes; para o resto usa `Presas` (o excedente que para e ataca), `Arqueiros` (mira e disparo), `Retirada` (a ordem, a poda da lista e a luta no caminho) e `Passagens` (o registro do bloqueio). `MedidasDoPasso` guarda o que o passo mede uma vez: um `Grupo` por tropa em campo (onde ela está, o maior raio de quem atira e do corpo a corpo, quem dela pode ser alvo em linha reta) e a distância de alcance de cada par (tropa, livre); o alcance a pé e o contato do corpo a corpo têm uma implementação só, que vale também fora do passo (a ordem do jogador). O acúmulo do dano é o `DanoDoPasso` e os índices por id são o `IndicesDoPasso`: a `Partida` cria um `DanoDoPasso` e o entrega ao `Combate` e aos `Projeteis`, e monta os índices no começo das etapas de combate de cada passo e os passa a quem precisa. Nenhuma dessas classes depende de outra em círculo. O passo das unidades até o alvo ou o lugar no bloco é das `Tropas`, junto com a formação.

Leituras do GDD que este desenho adota. As que viraram pedido para o John dizem o pedido; as ainda em aberto estão em "O que depende do John":

- **Quando o inimigo corpo a corpo para.** Decidido pelo John no #64 (opção B): "Para e ataca qualquer unidade do jogador que esteja no raio dele, mesmo sem ser bloqueado. O excedente ataca a tropa do jogador; só avança quando não tiver mais ninguém vivo no raio dele." Entrou na N9a; as regras estão em "O excedente que para e ataca", abaixo. Qualquer unidade pode ser atacada por qualquer número de inimigos.
- **De onde o raio é medido.** O da tropa parte do **ponto de defesa**, não de onde a unidade está no momento; senão a tropa seria arrastada rota acima. Andando (N9c), parte da posição atual da tropa, o centro do bloco em marcha, que não muda enquanto ela luta [C]. O do inimigo e o da torre partem de onde eles estão. Decidido no #105 (opção A).
- **Corpo a corpo mede a pé; quem atira mede em linha reta.** Então arqueiros e torre alcançam outra rota; infantaria e cavalaria não correm para ela (GDD §11.1). Decidido no #65.
- **Contato:** corpo a corpo bate a até 1 u do alvo. [C]
- **Primeiro golpe:** imediato se o intervalo já acabou; o intervalo é estado da unidade e conta sempre (GDD §11.5).
- **Quem bloqueia quem:** o inimigo mais avançado na rota é bloqueado primeiro, pela unidade livre mais próxima. Decidido no #105 (opção A).
- **O inimigo bloqueado para na hora**, mesmo que a unidade ainda precise andar até ele; nesse tempo nenhum dos dois bate. Decidido no #105 (opção A).
- **O raio do inimigo corpo a corpo** decide quando o inimigo sem bloqueador para para atacar (decisão #64). Quem decide o bloqueio continua sendo o raio da tropa, medido do ponto de defesa (andando, da posição atual): a pé para quem está no caminho; para quem saiu dele, como em "O excedente que para e ataca", abaixo. [C]
- **Retirada (N9c, GDD §11.5; decisões #66 e #129, opção A):** a ordem de mover encerra o combate da tropa na hora (GDD §11.2) e solta os inimigos que tinham vínculo com ela, que entram em `Tropa.recuando_de`: os que uma unidade dela bloqueava ou ajudava a bater, os que tinham unidade dela como presa, os inimigos (arqueiros ou corpo a corpo) com unidade viva dela no raio deles e **todos os inimigos ao alcance de alguma unidade viva dela** naquele momento, com a medida de cada unidade (linha reta para quem atira, a pé para o corpo a corpo), de onde a tropa está (o ponto de defesa, parada; a posição atual, andando). [C] (Decisão do controlador depois da 1ª entrega da N9c: com só o alvo do último disparo, a tropa de arqueiros parava logo depois da ordem para atirar nos outros inimigos ao alcance e a retirada não funcionava. Há um pedido de confirmação ao dono do jogo.) Ela e eles se ignoram: ela não os bloqueia, não os ajuda, não revida e os arqueiros dela não atiram neles; eles não a tomam como presa e, se arqueiros, não atiram nela. Flechas já lançadas seguem o voo (GDD §11.7). Outra tropa pode bloqueá-los normalmente. A lista cresce a cada ordem, sem perder os de antes, e perde quem morre ou chega ao castelo. **Chegar não apaga a lista** [C] (decisão do controlador depois da revisão da N9c, com pedido de confirmação ao dono do jogo): andando, ninguém sai dela por distância; parada no ponto de defesa, cada um continua ignorado enquanto continua ao alcance dela (a mesma medida da ordem: alguma unidade viva dela o alcança, ou ele tem unidade dela no raio dele) e sai quando sai do alcance; voltando ao alcance depois disso (por outra ordem, por exemplo), é alvo de novo. Parada no ponto, ela também tira da lista quem **outra tropa pegou** [C] (segunda rodada da revisão): bloqueado por unidade de outra tropa, com presa nela, ou arqueiro inimigo livre com unidade viva de outra tropa no raio dele (que não recua dele); daí em diante ela atira nele e ajuda quem o bloqueia. A poda olha as posições do começo do passo: o arqueiro inimigo sai da lista no passo em que outra tropa entra no raio dele e, se a unidade mais próxima for dela, é nela que atira. Andando, ninguém sai da lista por isso. É o GDD §11.5 ao pé da letra: o inimigo solto "segue para o castelo, a não ser que outra unidade entre no raio dele", e quem pode pegá-lo é outra tropa. A ordem para onde a tropa já está também encerra o combate: os que estavam ao alcance passam. Isso fecha dois abusos de ordens repetidas (com a lista apagada na chegada, arqueiros recuando aos poucos davam uma rajada por ciclo sem risco, e ordens alternadas seguravam o inimigo sem lutar). Sem lentidão, ataque de oportunidade, custo ou recarga.
- **Luta no caminho (N9c, GDD §5.3):** "encontrar um inimigo no trajeto" é encontrar um que não estava ao alcance dela na hora da ordem [C]. A tropa andando bloqueia, ajuda e atira como a parada, com o raio medido da posição atual, menos contra os de `recuando_de`. Em combate ela não anda (controle coletivo): para inteira enquanto alguma unidade dela tem alvo (bloqueia, ajuda, revida), algum arqueiro vivo dela tem inimigo ao alcance ou uma unidade dela é presa de um inimigo encostado nela (ela não abandona quem apanha) [C]; sem nada disso, volta a andar e as unidades se reagrupam no bloco. Só chega (`TROPA_CHEGOU`) no ponto de defesa. Regra em `Retirada`, que o `Combate` usa. Consequência das regras decididas (quem atira mede em linha reta, #65 e #128): a tropa com arqueiros que anda perto do castelo, onde as rotas se juntam, para por inimigos de outra rota que entram no raio dos arqueiros.
- **Arqueiro inimigo não atira em quem está recuando.** Decidido no #66: não atira em unidade da tropa que recua dele e segue a rota; enquanto ela estiver no raio dele, mesmo parada no destino, continua sem atirar nela (regra da chegada acima, [C]).
- **Projéteis:** têm velocidade, seguem o alvo, somem se ele morrer antes e continuam depois de uma nova ordem (GDD §11.7). A flecha nasce no ponto de quem atirou (a torre, o arqueiro) e, a cada passo, anda em linha reta rumo ao ponto atual do alvo: o do inimigo (`Mapa.ponto_do`, a posição real de quem saiu do caminho) ou a posição da unidade (N9b: o projétil diz de que lado é o alvo); chega quando falta no máximo o que ela anda num passo, e a lançada num passo já anda nele (a do arqueiro encostado no alvo chega no passo em que sai). O alvo é achado pelos índices do passo (`IndicesDoPasso`), e o ponto para onde a flecha voa fica guardado nela, para a tela desenhar. O dano `Dano.por_golpe(ataque, defesa do alvo)` entra no mesmo acúmulo do passo que os golpes (`DanoDoPasso`): no inimigo (`somar_dano`), com a fonte de quem atirou; na unidade (`somar_dano_na_unidade`), com a linha do inimigo que atirou, que é por onde a perda é contada. Não há outro caminho de dano, de morte nem de contagem de abate ou de perda. Alvo que morreu ou chegou ao castelo: a flecha some, sem buscar outro. A flecha leva o ataque do nível da torre no momento do lançamento e continua depois de a torre trocar de alvo ou ser evoluída. [C]
- **Disparo da torre (GDD §9):** com alvo e a espera zerada, a primeira flecha sai no passo e as outras do disparo a cada pausa da ficha (0,15 s); a espera volta ao intervalo do nível e diminui 1 por passo, com ou sem alvo. Cada flecha restante vai contra o alvo que a torre tiver no momento dela; sem alvo, é perdida. Com pausa 0, sai uma flecha por passo (o passo é a menor unidade de tempo). Um disparo novo descarta as flechas que faltavam do anterior (com os dados de hoje isso não acontece: a sequência acaba antes do intervalo). O disparo usa o alvo escolhido antes do movimento, mesmo que ele tenha acabado de sair do raio. [C]
- **Abate (GDD §11.7 e registro):** é de quem deu o último golpe do passo na ordem do acúmulo (flechas primeiro, golpes corpo a corpo depois), mesmo que esse golpe tenha descontado 0 porque outro dano do mesmo passo já tinha zerado a vida. O dano fica com cada fonte, só o que de fato saiu da vida; o abate, com a última. [C]
- **Trava da torre (GDD §9), ao pé da letra:** fica no primeiro inimigo que entrou no raio até ele morrer, mesmo bloqueado e mesmo com outro mais perto ou mais avançado; morto (ou chegado ao castelo), passa ao que entrou depois; se o alvo sai vivo do raio, passa ao mais próximo dentro dele (empate, menor id). Com inimigos de rotas diferentes vale a mesma regra. Dois que entram no mesmo passo entram na ordem dos ids. O raio é o do nível atual, medido em linha reta do ponto da torre (decidido no #65).
- **Ajuda (N9a, GDD §11.3, "concentrar vários no mesmo alvo"):** depois dos bloqueios do passo, cada unidade corpo a corpo livre (de tropa parada ou andando, desde a N9c), com um inimigo já bloqueado ao alcance da tropa, passa a bater nele sem virar a bloqueadora: é ajudante. Ajuda o bloqueado mais avançado ao alcance (menor falta até o portão; empate, menor id) [C], para as ajudantes de uma tropa concentrarem. Sem limite de ajudantes. O inimigo bloqueado bate só no bloqueador. Morto o alvo, a ajudante fica livre. Arqueiros (bloqueio 0) não ajudam corpo a corpo.
- **Herança (N9a, GDD §11.3):** morto o bloqueador, a ajudante desse inimigo mais próxima dele em linha reta (empate, menor id) vira a bloqueadora no mesmo passo, na etapa de mortes: o inimigo não fica um passo livre. Sem ajudante, ele fica livre. A espera de quem herda continua: sem golpe grátis. [C]
- **Bloqueio garantido e troca do excedente (N9a, GDD §11.3):** na decisão de bloqueios a ajudante vale como unidade livre: ela larga o inimigo que ajudava para bloquear um livre ao alcance. Bloquear todo inimigo livre vem antes de concentrar. Quem bloqueia um livre: a mais próxima em linha reta; empate de distância, a livre antes da ajudante; depois, menor id. [C]
- **O excedente que para e ataca (N9a, decisão #64):** vale para o inimigo corpo a corpo sem bloqueador; o arqueiro inimigo tem a regra dele (em "Arqueiros", abaixo).
  - Depois da decisão de bloqueios do passo, o inimigo que tem uma unidade viva do jogador a até o raio dele, em linha reta do ponto dele até a unidade, e com o caminho a pé cabendo no raio, sai do caminho e a toma como presa: a mais próxima (empate, menor id). Qualquer linha serve de presa, ocupada ou não. Para o caminho a pé vale um limite por baixo: a pé, pelo `s` dele, até o ponto de defesa da tropa da unidade, menos a linha reta da unidade a esse ponto. É generoso na mesma rota e no castelo e barra a rota vizinha, onde o caminho dá a volta pelo castelo (decisão #65: o corpo a corpo não luta entre rotas). [C]
  - Fica nela enquanto ela está viva e dentro do raio dele [C]; senão escolhe de novo no passo seguinte.
  - Anda em linha reta, na velocidade dele, até o contato e bate pelo intervalo dele; o dano entra no acúmulo do passo. O `s` dele não muda fora do caminho; o `Mapa.ponto_do` devolve a posição real, e é por ele que combate, torres, flechas e tela chegam ao inimigo.
  - Sem ninguém vivo no raio, volta em linha reta ao ponto do caminho em `s`, de onde saiu, e, chegando, volta a seguir o caminho no passo seguinte; se alguém entrar no raio enquanto volta, toma presa de novo. Não corta caminho nem chega ao portão por fora (a vida só é tirada pelo `s`).
  - Bloqueio vale mais que presa: na decisão de bloqueios o inimigo com presa é livre, e quem o alcança (unidade livre ou ajudante, pela troca) o bloqueia; aí ele para onde está, esquece a presa e luta ali. **O alcance da tropa até um inimigo fora do caminho é a distância em linha reta do ponto de defesa até a posição real dele**, o círculo que o jogador vê ao selecionar a tropa, **e também a pé, pelo `s` dele, menos o desvio** (a linha reta da posição real ao ponto do caminho), para a tropa de uma rota vizinha não alcançá-lo; no caminho continua a pé, pelo `s`. [C] (A primeira versão media pelo `s` de onde ele saiu: como as unidades andam até o alvo, o excedente entrava no raio delas antes do alcance da tropa e nunca mais era bloqueado.) Com todas as unidades ocupadas bloqueando, ele segue atacando a presa.
  - O bloqueado fora do caminho luta onde está; morto o bloqueador sem herdeira, fica livre de novo e a regra da presa vale outra vez.
  - Revide: a unidade corpo a corpo sem alvo que é presa de um inimigo em contato com ela passa a bloqueá-lo no passo do contato, mesmo fora do alcance da tropa (a unidade que ficou longe do ponto de defesa). Se mais de um encosta nela no mesmo passo, ela fica com o mais avançado (menor falta até o portão; empate, menor id), como no bloqueio (#105). [C]
  - A unidade de tropa andando também serve de presa, menos para os inimigos que a tropa soltou e de quem recua (#129, opção A: "a tropa que recua não é atacada pelos inimigos que ela soltou"). Na conta a pé, o ponto da tropa andando é a posição atual dela.
- **Arqueiros (N9b, GDD §11.4, §5.5 e §5.6; decisões #65 e #128: quem atira mede em linha reta, dos dois lados).** Regra em `Arqueiros`, que o `Combate` usa. A mira é decidida na etapa de bloqueios, com as posições do começo do passo, e vale só até o disparo, depois do movimento, junto com o das torres. [C] Não há trava: o alvo é escolhido de novo a cada disparo.
  - Arqueiro do jogador: não avança para bloquear, não ajuda e nunca sai do lugar para lutar (só se reagrupa no bloco, como qualquer unidade). Pronto (vivo, espera zerada), mira o inimigo mais avançado (menor falta até o portão; empate, menor id) entre os que estão a até o raio dele em linha reta **do ponto de defesa da tropa** (andando, da posição atual dela, N9c), de qualquer rota, menos os de `recuando_de`. [C] A flecha sai da posição dele, com o ataque da ficha e a velocidade de projétil da ficha (20 u/s nos quatro arqueiros dos dados, a mesma da flecha da torre [C]), e a espera volta ao intervalo.
  - Arqueiro alcançado (GDD §5.6, "bloqueia mantendo ataque e intervalo"): com um inimigo em contato (a até o contato corpo a corpo) que o tem como presa, mira esse inimigo, e não o mais avançado; com vários, o de menor id [C]. Mesmo ataque e intervalo, sem bônus nem penalidade. Não vira bloqueador: o inimigo continua sem bloqueador e a unidade corpo a corpo que fica livre o bloqueia; aí ele esquece a presa e o arqueiro volta ao mais avançado. Vários inimigos podem atacar o mesmo arqueiro.
  - Arqueiro inimigo: livre, com alguma unidade viva do jogador a até o raio dele em linha reta, da posição dele até a unidade, mira a mais próxima (empate, menor id), de tropa parada ou andando [C], menos a da tropa que recua dele (decidido no #66), e não anda nesse passo; atira pelo intervalo dele. Sem ninguém ao alcance, volta a seguir a rota. Só ataca unidades, nunca a torre nem o castelo; ao chegar ao portão tira as vidas como qualquer inimigo. Não toma presa nem sai do caminho. Pode ser bloqueado como qualquer inimigo; bloqueado, não atira e bate no bloqueador em contato [C]. Não há perseguição automática: a tropa só o bloqueia se ele estiver no alcance dela (a pé, do ponto de defesa).
  - A unidade morta pela flecha do arqueiro inimigo conta em "unidades perdidas por linha do inimigo" na linha arqueiro e paga o retorno, como qualquer morte.
  - Custo [C]: a busca do arqueiro do jogador ordena os inimigos uma vez por passo, e só se algum arqueiro vai atirar; a do inimigo pula as tropas longe pelo círculo das unidades (`MedidasDoPasso`, que tem uma lista só de grupos, parados no ponto ou em marcha, cada um medido de onde a tropa está). `recuando_de` é uma lista pequena por tropa, consultada por pertinência. [C]
- **Registro do bloqueio (N9a, H-05):** por onda do inimigo, "atacaram sem bloqueio" (uma vez por inimigo, quando ele toma a primeira presa) e "passaram sem bloqueio" (uma vez por par inimigo e tropa, quando o inimigo livre sai do alcance de uma tropa parada pelo lado do castelo sem ter sido bloqueado por ela, ou quando chega ao portão ainda no alcance dela; tropa eliminada ou andando não conta). [C]
- **2ª evolução da torre:** o GDD §9 exige a 2ª era, que é do Marco 2, mas a D2 pôs a evolução no Marco 1. No Marco 1 ela fica liberada sem era (decidido no #68; a exigência de era volta no Marco 2).

### 8. Tropas

- Montagem de 2 a 10 unidades, custo acumulado, compra instantânea, Repetir última tropa e presets (GDD §5.1). A tropa nasce no portão e vai para a bandeira.
- Bandeira única, começa no portão, só é movida (D5).
- Movimento em bloco único, controle coletivo, ponto de defesa (GDD §5.3). No caminho, a tropa que encontra um inimigo para inteira, luta e depois segue (N9c; regras em "Luta no caminho", na seção 7).
- **Reagrupar:** a unidade sem alvo e fora do lugar volta para o bloco mais rápido (velocidade × fator de reagrupamento da fase, 1,5 na praia), para a tropa andar como bloco único. [C]
- **Fileiras (GDD §5.4, "ao lado, acima ou abaixo, em fileiras"):** se o ponto já tem tropa, a nova fica ao lado (atravessada na rota) e, cheia a fileira, na fileira de trás, na direção do castelo. Cada tropa tem a sua vaga e a sua área de toque. [C]

### 9. Espera e antecipação (GDD §3.1, §4.3, D4)

Decidido pelo John no #67 (opção C, 2026-12-05): "A 1ª onda só começa quando o jogador aciona o sinalizador. A partir da 2ª, as ondas são automáticas: cada onda dura 75 s, contados do início dela. O sinalizador da próxima onda aparece nos últimos 15 s, e só então o jogador pode antecipar. Não há antecipação em cadeia. Com inimigos vivos, as ondas se somam. Renda do tempo pulado e extra de até 10% como no GDD §4.3, contados dentro da janela de 15 s."

- A primeira onda só começa pelo sinalizador. A renda por tempo começa aí.
- Cada onda seguinte começa sozinha 75 s depois do **início** da anterior (antecipada ou não), haja ou não inimigos vivos; as ondas se somam.
- O sinalizador da próxima onda só aparece antes da primeira onda e nos últimos 15 s da espera (a janela é dado da fase: `janela_de_antecipacao`). Só nessa janela se pode antecipar; fora dela o comando é recusado (`fora_da_janela`) e não paga nada.
- Não há cadeia: como a onda antecipada começa agora e a seguinte só abre a janela 60 s depois, não há como antecipar duas seguidas. Não existe código próprio para isso.
- Ao antecipar, o jogador recebe a renda do tempo pulado (no máximo 15 s) mais o extra: até 10% do que a onda rende em abates, em Comida e em Ouro, máximo quando a janela abre e zero no fim dela. A renda do tempo pulado conta só os segundos inteiros, porque Comida e Ouro são inteiros. [C]
- Com janela maior ou igual à espera, a janela fica sempre aberta e vale a espera inteira; com janela 0, nunca se antecipa. [C]
- Duração da fase [C]: sem antecipar, a onda 10 começa aos 11 min 15 s (9 × 75 s) e a fase termina por volta de 12 a 13 minutos, mais a preparação antes da primeira onda (dentro da estimativa de 12 a 16 da H-13). Antecipando todas no começo da janela, a onda 10 começa aos 9 min (9 × 60 s).
- O texto da barra do topo (`Onda x de y · próxima em N s`) aparece o tempo todo, só como informação. [C]
- O comando guarda a origem (botão ou toque duplo), para a H-14.

### 10. Tela da partida

- Câmera 2,5D inclinada, a variante B do greybox (#20), até a H-04 ter resposta (#59). Câmera e enquadramento ficam isolados para trocar sem mexer no resto. [C]
- Formas simples no lugar da arte, com as cores do GDD §5.4 e um número ou emblema por tropa.
- Cada unidade é uma peça simples reaproveitada entre quadros, e as barras de vida saem num desenho só: o celular precisa aguentar a onda 10 (H-12). A primeira tela já vem com um teste de carga. O desenho em lote (`MultiMesh`) foi tentado e descartado: no export web as instâncias alteradas depois do primeiro quadro saíam erradas.
- HUD: recursos e onda no topo, vidas, sinalizador na base da rota, ações na lateral, painel do castelo embaixo (GDD §13). O painel do castelo fica fechado na pausa tática (decidido no #69).
- A travessia do castelo aparece como uma faixa da largura da rota, na cor dela, do fim da rota ao portão, e o portão tem um marco (disco de 1,5 u de raio, dourado): é onde a vida é tirada (N12). O destaque da próxima onda inclui a travessia da rota destacada. [C]
- O botão Jogar da tela inicial abre a fase.

### 11. Registro da partida (P0-08)

- Grava o que o roteiro de teste pede (PR #56, seção 8), **por contadores**, sem guardar cada golpe.
- Nasce junto com os inimigos e cresce a cada história; não é uma história à parte no fim.
- Data, versão do build e tempo em pausa são relógio de parede: quem anota é a tela, não o núcleo.
- No fim da partida o texto aparece selecionável e é gravado em `user://`, porque copiar pode falhar no iPhone e a aba pode recarregar.

### 12. Partida roteirizada

Um teste joga uma partida por uma lista de comandos com passo marcado, sem tela. Ele nasce com os inimigos e cresce a cada história, até cobrir as 10 ondas. Serve para três coisas: provar que a partida é reproduzível, conferir a conta de tempo (H-13) e pegar regressão entre histórias.

## Histórias, na ordem da pilha

Base da pilha: PR #61 (#60, os testes do jogo falham quando um arquivo de teste não carrega).

| # | História | Depende de |
|---|---|---|
| N1 | Fórmula de dano e fichas de dados, com as metas de tempo para matar conferidas | proposta do PR #55 |
| N2 | Relógio em passos fixos, pausas e 2x | — |
| N3 | Fase da praia como dado: rotas, castelo, pontos de torre, posições e distâncias | N1 |
| N4 | Inimigos percorrem as rotas, castelo perde vidas, vitória, derrota e estrelas; começam o registro e a partida roteirizada | N2, N3 |
| T1 | Tela da partida: mapa, inimigos, castelo e vidas, com teste de carga | N4 |
| N5 | As 10 ondas, espera, primeira onda pelo sinalizador e antecipação | N4 |
| N6 | Economia: saldo, renda por tempo, abate, retorno e extra da antecipação | N5 |
| T2 | HUD e sinalizador: recursos, onda, antecipar | T1, N6 |
| N7a | Montar e comprar tropas, Repetir e presets | N6 |
| N7b | Tropa no mapa: bandeira, movimento em bloco e ponto de defesa | N7a, N3 |
| N7c | Fileiras: tropas no mesmo ponto sem sobrepor | N7b |
| T3 | Painel do castelo: treinar, Repetir, presets e bandeira | T2, N7b |
| T4 | Selecionar e mover tropas com o dedo | T3, N7c |
| N8 | Combate mínimo: raios, bloqueio, ataque e morte | N7c |
| N10 | Torre: construir, flechas, trava de alvo e evoluções | N4, N6 |
| T5 | Torres na tela: construir e evoluir | T4, N10 |
| N11 | Ondas como o John decidiu (#67): sinalizador e antecipação só nos últimos 15 s da espera | N5, N6, T2 |
| N12 | O inimigo tira a vida no portão (#83): cruza o círculo do castelo, e a travessia e o marco do portão aparecem na tela (#130) | N8, N10, T5 |
| N13 | Presets vazios: a partida começa sem preset (#92) | N7a |
| N14 | Os presets que o jogador salva ficam guardados no aparelho (#135, #138) | N13, T3 |
| N9a | Bloqueio completo: garantido, herança e troca do excedente, e o excedente que para e ataca (#64) | N8 |
| N9b | Arqueiros dos dois lados | N9a, N10 |
| N9c | Retirada e movimento durante o combate | N9b |
| T6 | Pausas, 2x, desistir e tela de resultado | T5 |
| T7 | Leituras do combate: vida, alvo, flechada de longe e registro na tela | T6, N9c |
| R1 | Pronto para teste: conferência da lista do `docs/MVP_ESCOPO.md` seção 6, partida roteirizada das 10 ondas e link de release | tudo |

## O que depende do John

Nos que ainda esperam, o desenvolvimento segue com a proposta; a resposta do John troca um dado ou um ponto do código. As linhas marcadas como decididas já valem e estão no jogo.

| Assunto | Proposta ou decisão | Pedido |
|---|---|---|
| Metas e tabela de status v0 | `docs/STATUS_V0.md` do PR #55 | Homologação do PR #55 |
| Efeito da 2ª evolução da torre | **Decidido no #58 (opção A):** terceira flecha por disparo | #58 |
| 2ª evolução da torre sem era no Marco 1 | **Decidido no #68 (opção A):** liberada; a exigência de era volta no Marco 2 | #68 |
| Quando o inimigo corpo a corpo para | **Decidido no #64 (opção B):** para e ataca qualquer unidade do jogador no raio dele; só avança sem ninguém vivo no raio. Entrou na história N9a | #64 |
| Arqueiros e torre atiram entre rotas | **Decidido no #65 (opção A):** sim, quem atira mede em linha reta | #65 |
| Arqueiro inimigo atira em quem recua | **Decidido no #66 (opção A):** não | #66 |
| Espera, antecipação em cadeia e extra | **Decidido no #67 (opção C):** seção 9 | #67 |
| Painel do castelo na pausa tática | **Decidido no #69 (opção A):** fechado; na pausa tática só se olha o mapa e se toca em tropas e torres para ver as informações | #69 |
| Onde o inimigo tira a vida | **Decidido no #83 (opção B):** no portão; o inimigo cruza o círculo do castelo, e a tropa no portão é a última defesa das três rotas. Entra na história N12 | #83 |
| Vitória com o último inimigo chegando ao castelo | **Decidido no #84 (opção A):** vale, se sobram vidas; chefe que chega ao castelo é derrota (não há chefe no Marco 1) | #84 |
| Lista das 10 ondas | **Decidido no #80 (opção A):** ponto de partida, a ajustar depois do teste do Marco 1. Orçamento do GDD §12 com os pontos da D3, quantidade crescendo de 10 a 23 | #80 |
| Medidas do mapa: comprimento das rotas, velocidade, pontos de torre | **Decidido no #74 (opção A):** ponto de partida, a ajustar depois do teste. Rotas de cerca de 60 u, infantaria a 1,2 u/s, 4 pontos | #74 |
| Recompensa por abate em cada nível | **Decidido no #81 (opção A):** ponto de partida. 15, 18 e 20 de Comida; 8, 9 e 10 de Ouro; sem crescer por onda | #81 |
| Presets: o que cada faixa compra | **Decidido no #92 (opção C) e no #135 (opção B):** a partida começa sem preset; o que o jogador salva fica guardado no aparelho e a próxima partida já começa com isso. Entram nas histórias N13 e N14 | #92, #135 |
| Regras de bloqueio: raio do ponto de defesa, inimigo para na hora, o mais avançado primeiro | **Decidido no #105 (opção A):** mantidas como estão no combate mínimo | #105 |
| Retirada: quem a ordem faz a tropa ignorar | **Em aberto; o jogo segue a A:** todos os inimigos que estavam ao alcance dela na hora da ordem; ela só para por um inimigo novo no caminho | #142 |
| Retirada: depois de chegar ao destino | **Em aberto; o jogo segue a A:** quem ela soltou continua ignorado enquanto estiver ao alcance dela; outra tropa pode pegá-lo | #143 |
| Tropa com arqueiros andando e inimigo de outra rota | **Em aberto; o jogo segue a A:** andando, os arqueiros param e atiram em qualquer inimigo no raio, de qualquer rota | #145 |
| Arqueiro alcançado conta como bloqueador | **Em aberto; o jogo segue a A:** não; ele só revida, e quem bloqueia é a infantaria ou a cavalaria | #146 |
| Duração da fase | **Em aberto; o jogo segue a A:** 12 a 13 minutos, com as ondas de 75 s | #147 |
| Torre mais rápida que o arqueiro | **Em aberto; o jogo segue a A:** o mesmo intervalo; a vantagem são as flechas por disparo | #148 |
| Raio da tropa mista selecionada | **Em aberto; o jogo segue a A:** os dois círculos, o de quem atira e o do corpo a corpo (entra na T7; até lá, só o maior) | #149 |

Depende dos dois: qual variante do greybox vira a câmera do jogo (#59).

## O que fica para o construtor

- Nomes e assinaturas finais das classes do núcleo, dentro das camadas acima.
- Como a tela suaviza o movimento entre dois passos.
- Formato do texto do registro.
- A quebra de cada história em tarefas (plano de cada uma).
