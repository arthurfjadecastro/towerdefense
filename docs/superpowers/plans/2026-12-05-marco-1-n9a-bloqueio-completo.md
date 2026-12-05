# Marco 1 · N9a · Bloqueio completo: ajuda, herança, troca e o excedente que para e ataca (#111) · Plano

> História do núcleo da pilha do Marco 1 (épico #57). É a primeira parte da **etapa completa** do combate (GDD §2.6). Decisões marcadas [C] são do construtor; regras marcadas [P] são proposta aguardando o John (#105). **A regra do excedente é a decisão do John no pedido #64 (opção B, 2026-12-05):** o inimigo corpo a corpo sem bloqueador para e ataca qualquer unidade do jogador que esteja no raio dele, e só avança quando não há mais ninguém vivo no raio. Ela troca a regra provisória "o excedente segue a rota".

> **Convenções do núcleo depois da reorganização (N8c), que valem sobre qualquer detalhe deste plano escrito antes dela:** cada sistema recebe no construtor o que é fixo pela partida inteira (fase, mapa, economia, registro, eventos) e por parâmetro só o que muda a cada chamada; os eventos saem pela classe `Eventos` que o sistema recebe; o `Registro` só é alterado por funções `registrar_*` dele e é lido nos testes por `valor_de("título")` (há um único teste de texto completo, o "texto de ouro", que ganha as linhas novas); a fonte de dano é `Fonte.Tipo` (a torre é `Fonte.Tipo.TORRE`), nunca um número solto; as medidas de formação e de contato vêm da ficha da fase; os comandos da `Partida` passam pela função única de comando dela (conferir o momento, repassar ao sistema dono, registrar se aceito). Onde este plano disser "a `Partida` faz X" para uma regra, leia "o sistema dono faz X e a `Partida` só repassa". Leia o código atual antes de escrever.

**Goal:** as unidades corpo a corpo que sobram ajudam a bater num inimigo já bloqueado; quando o bloqueador morre, quem ajudava assume o bloqueio na hora; quem ajudava larga o alvo para bloquear um inimigo livre; o inimigo que sobra sem bloqueador para e ataca a unidade do jogador que estiver no raio dele (decisão #64); e o registro passa a contar quantos inimigos atacaram sem estar bloqueados e quantos passaram por uma tropa sem ser bloqueados (GDD §11.3; hipótese H-05).

**Architecture:** tudo no sistema `Combate`, que já decide bloqueios, move unidades e troca golpes. Hoje uma unidade com alvo é sempre a bloqueadora dele; passa a existir a unidade que tem alvo mas **não** é a bloqueadora (a ajudante). Quem é o bloqueador de um inimigo continua dito pelo próprio inimigo (`inimigo.bloqueador`). O inimigo, que hoje só existe em cima da rota, ganha um desvio: uma posição fora da rota enquanto vai até a unidade que ataca e volta. Leia o `Combate` inteiro, o `Inimigos` (quem move o inimigo livre), o `Mapa.ponto_do` e a etapa de mortes antes de escrever, e encaixe as regras novas nas etapas que já existem, sem criar etapa paralela.

> **Depois da N12 (decisão #83):** o caminho do inimigo é a rota mais a travessia do castelo até o portão, e o `Mapa` é quem sabe onde ele está (`ponto_do`, `posicao_do`, `falta_para_o_portao`). Onde este plano diz "o ponto da rota de onde saiu" ou "mais avançado na rota", leia "o ponto do caminho dele em `s`" e "menor falta para o portão", e use essas funções. A regra do excedente vale também dentro do círculo do castelo.

**Spec:** `docs/superpowers/specs/2026-12-04-marco-1-nucleo-design.md`, seções 6 e 7; GDD §5.6, §11 (abertura) e §11.3 (inteiro); decisão do pedido #64.

## Global Constraints

- TDD: teste visto falhando antes do código. Suíte: `bash .github/scripts/rodar-testes-do-jogo.sh`, código 0, sem `SCRIPT ERROR`.
- `jogo/nucleo/` é código puro. A regra fica no `Combate`; `Partida` só coordena.
- Dano por `Dano.por_golpe`, somado no passo e aplicado depois. Tempo em passos. Listas em ordem fixa; nada depende da ordem de um dicionário.
- Nenhum número de balanceamento no código.
- Testes de regra usam a `Fabrica`. Passos exatos calculados à mão, com a conta no comentário.
- Os testes do combate mínimo continuam passando. Os que mudam de valor porque agora há ajuda (por exemplo, um inimigo que morre mais cedo porque a segunda unidade passou a bater nele) são atualizados com a conta nova no comentário, e o relatório diz quais e por quê.
- O custo por passo não pode voltar a crescer mal: o teste de carga do combate continua dentro do limite.
- Commits citam `#111`.

## Review Focus

- O inimigo nunca fica um passo livre quando o bloqueador morre e havia ajudante: a herança é no mesmo passo da morte.
- Prioridade: primeiro bloquear todo inimigo livre ao alcance; só o que sobra de unidade ajuda.
- A ajudante que vira bloqueadora não ganha golpe grátis: a espera dela continua.
- O inimigo **bloqueado** só bate no bloqueador dele, nunca nas ajudantes. O inimigo sem bloqueador bate na presa dele (Task 3).
- O inimigo que saiu da rota para atacar volta ao mesmo ponto da rota de onde saiu; não corta caminho nem chega ao castelo por fora.
- Nenhum inimigo corpo a corpo passa andando por uma unidade viva que está no raio dele.
- Bloqueio vale mais que presa: o inimigo que ia até uma unidade e é bloqueado para onde está e luta com o bloqueador.
- Arqueiros (bloqueio 0) não ajudam corpo a corpo (a história dos arqueiros dá o ataque deles).
- Dois golpes matando no mesmo passo: o abate conta uma vez, para a fonte do último golpe na ordem fixa.

---

## Task 1 · Ajuda: quem sobra bate no inimigo bloqueado

**Arquivos:** `jogo/nucleo/combate/combate.gd`; teste em `jogo/testes/nucleo/combate/test_ajuda.gd`

**Regras** (GDD §11.3: "concentrar vários no mesmo alvo"):

- Depois de decidir os bloqueios do passo, cada unidade corpo a corpo (bloqueio ≥ 1) **livre**, de tropa parada no ponto de defesa, que tenha ao alcance algum inimigo **já bloqueado**, passa a ter esse inimigo como alvo, sem virar bloqueadora: é ajudante.
- **Qual inimigo ajudar** [C]: entre os bloqueados ao alcance da tropa, o mais avançado na rota (menor distância até o fim; empate, menor id). Assim as ajudantes de uma tropa concentram no mesmo alvo.
- A ajudante anda até o contato e bate pelo intervalo dela, como a bloqueadora.
- O inimigo bloqueado bate **só no bloqueador**.
- Sem limite de ajudantes por inimigo (GDD §11.3: "sem limite de unidades por área").
- Quando o alvo morre, a ajudante fica livre e volta ao lugar (ou ajuda outro, ou bloqueia, no passo seguinte).

**Testes** (tropa parada em rota 0, s = 10; infantaria e inimigo da `Fabrica`, 100 de vida, ataque 10, intervalo 1 s):

- Tropa de 3 infantarias e 1 inimigo: uma bloqueia e as outras duas têm o mesmo inimigo como alvo e `inimigo.bloqueador` é só a primeira.
- O inimigo perde 30 por segundo quando as três estão em contato (calcule os passos de contato de cada uma pela distância do lugar dela), e morre mais cedo que no um contra um; escreva a conta do passo da morte.
- Só o bloqueador perde vida; as ajudantes ficam com 100.
- (Os casos com mais inimigos que unidades ficam na Task 3: lá o excedente para e ataca.)
- Dois inimigos e 4 infantarias: dois bloqueios (um por inimigo) e as duas que sobram ajudam o inimigo mais avançado.
- Tropa de 2 infantarias e 2 arqueiros: os arqueiros não viram ajudantes corpo a corpo.
- Tropa andando não ajuda.
- Depois que o inimigo morre, as três voltam aos lugares.
- O abate conta uma vez em `abates` e em `abates_por_fonte`; `dano_por_fonte` da infantaria soma só o que saiu da vida (100).

## Task 2 · Herança e troca do excedente

**Arquivos:** `jogo/nucleo/combate/combate.gd`; teste em `jogo/testes/nucleo/combate/test_heranca_e_troca.gd`

**Regras** (GDD §11.3):

- **Herança:** quando o bloqueador de um inimigo morre e há ajudantes com esse inimigo como alvo, a ajudante mais próxima dele em linha reta (empate, menor id) vira a bloqueadora **no mesmo passo da morte**. O inimigo não fica livre nem anda. Sem ajudante, o inimigo fica livre (e vale para ele a regra da Task 3).
- **Bloqueio garantido e troca do excedente:** na decisão de bloqueios do passo, uma **ajudante** vale como unidade livre para bloquear um inimigo livre ao alcance: ela larga o alvo que ajudava e passa a bloquear o livre. A prioridade é bloquear todo inimigo livre possível; só depois concentrar.
- **Quem bloqueia um inimigo livre** [C]: entre as unidades livres e as ajudantes que o têm ao alcance, a mais próxima em linha reta; em empate de distância, a livre antes da ajudante; depois, menor id.
- A espera da unidade que herda ou troca continua contando: sem golpe grátis.

**Testes:**

- Herança: inimigo forte (ataque 100, vida 1000) contra tropa de 3 infantarias: a bloqueadora morre no 1º golpe do inimigo; **no mesmo passo** outra unidade é a bloqueadora e o `s` do inimigo não mudou nesse passo nem no seguinte.
- Sem ajudante e sem mais ninguém vivo no raio dele (tropa de uma unidade só: use uma tropa de 2 em que a outra unidade já morreu, ou tire-a à mão): o inimigo fica livre e anda no passo seguinte.
- Troca: tropa de 3 infantarias com um inimigo bloqueado e duas ajudando; chega um segundo inimigo ao alcance → no passo em que ele entra no alcance, uma das ajudantes passa a bloqueá-lo (a mais próxima dele), e a outra continua ajudando o primeiro.
- Com uma unidade livre e uma ajudante à mesma distância do inimigo livre: quem bloqueia é a livre.
- Três inimigos e 3 infantarias: três bloqueios, nenhuma ajudante.
- Espera na herança: a ajudante bateu há 5 passos; herda o bloqueio; o próximo golpe dela sai 15 passos depois, não na hora.
- O inimigo passa a bater na nova bloqueadora (e não bate em mais ninguém).
- Mutação: o teste da herança no mesmo passo falha se a herança for adiada para a etapa de bloqueio do passo seguinte (confirme adiando de propósito, e desfaça).

## Task 3 · O excedente para e ataca (decisão #64)

**Arquivos:** `jogo/nucleo/partida/inimigo.gd`, `jogo/nucleo/mapa/mapa.gd` (`ponto_do`), `jogo/nucleo/combate/combate.gd`, `jogo/nucleo/sistemas/inimigos.gd` (quem move o inimigo livre); teste em `jogo/testes/nucleo/combate/test_excedente_ataca.gd`

```gdscript
# Inimigo ganha:
var fora_da_rota: bool          # verdadeiro enquanto está fora da rota: indo até a presa, lutando ou voltando
var pos: Vector2                # onde ele está quando fora da rota
var presa: int                  # id da unidade do jogador que ele ataca sem estar bloqueado; 0 = nenhuma
```

`Mapa.ponto_do(inimigo)` passa a devolver `inimigo.pos` quando ele está fora da rota, e o ponto da rota em `s` quando não. Confira que combate, projéteis, torres e a tela (`jogo/telas/partida/`) só chegam ao ponto do inimigo por essa função; onde alguém ainda calcular pela rota, troque.

**Regras** (decisão do John no #64, opção B: "Para e ataca qualquer unidade do jogador que esteja no raio dele, mesmo sem ser bloqueado. O excedente ataca a tropa do jogador; só avança quando não tiver mais ninguém vivo no raio dele."):

- Vale para o inimigo **corpo a corpo** (`not ficha.a_distancia`) **sem bloqueador**. O arqueiro inimigo tem a regra dele na história dos arqueiros.
- **Presa:** depois da decisão de bloqueios do passo, o inimigo corpo a corpo livre que tem alguma unidade viva do jogador a até `ficha.raio` dele, **em linha reta** do ponto dele até `unidade.pos` [C], para de seguir a rota e toma como presa a mais próxima (empate, menor id). Qualquer linha serve de presa: infantaria, arqueiro ou cavalaria, ocupada ou não.
- **Fica na presa** enquanto ela está viva e dentro do raio dele [C]; se ela morre ou sai do raio, escolhe de novo no passo seguinte.
- **Vai até ela:** anda em linha reta, na velocidade dele, até o contato corpo a corpo da fase, e bate pelo intervalo dele. O `s` dele não muda enquanto isso. A espera continua contando: sem golpe grátis.
- **Só avança quando não há mais ninguém vivo no raio dele:** sem presa possível, volta em linha reta ao ponto da rota de onde saiu (o mesmo `s`) e, chegando, volta a seguir a rota.
- **Bloqueio vale mais que presa:** na decisão de bloqueios, um inimigo com presa continua sendo "livre": uma unidade corpo a corpo livre (ou ajudante) que o tenha ao alcance o bloqueia; aí ele para onde está, esquece a presa e luta só com o bloqueador. O alcance das tropas para bloquear um inimigo fora da rota é medido pela posição dele **na rota** (o `s` de onde saiu) [C].
- **Revide** [C]: a unidade corpo a corpo livre (sem alvo, com capacidade de bloqueio) que é presa de um inimigo em contato com ela passa a bloqueá-lo, mesmo que ele esteja fora do alcance do ponto de defesa. Ninguém apanha parado sem responder.
- **Tropa andando** (regra provisória até a história da retirada) [C]: as unidades de uma tropa que está andando por ordem do jogador não servem de presa. É o que mantém a retirada funcionando até a regra completa do GDD §11.5 entrar.
- O dano do golpe do inimigo na presa entra no acúmulo do passo, como o golpe no bloqueador. Unidade morta assim conta em "unidades perdidas por linha do inimigo" na linha dele.
- A ajuda (Task 1) não muda: unidade livre só ajuda contra inimigo **bloqueado**.

**Testes** (infantaria e inimigo da `Fabrica`: raio 3; calcule os passos à mão):

- 3 inimigos seguidos e tropa de 2 infantarias parada na rota: dois são bloqueados; o terceiro **não passa**: para quando a unidade mais próxima entra no raio dele (3 u em linha reta), sai da rota, anda até ela e bate. O `s` dele fica parado.
- A presa é a unidade mais próxima dele; com duas à mesma distância, a de menor id.
- A unidade que é presa e já bloqueia outro inimigo leva golpes dos dois (o dano por segundo dobra: escreva a conta) e continua batendo só no bloqueado dela.
- A presa morre: no passo seguinte ele escolhe a outra unidade no raio; mortas as duas, volta ao ponto da rota de onde saiu (mesmo `s`), e só então segue; chega ao castelo e tira a vida.
- Um dos bloqueados morre e a bloqueadora fica livre: no passo de decisão seguinte ela bloqueia o excedente (que estava ao alcance pelo `s` dele); ele esquece a presa e bate só nela.
- Revide: unidade livre fora do alcance do ponto (posta à mão a 2 u de um inimigo que passa a mais de 3 u a pé do ponto de defesa): o inimigo a toma como presa, encosta, e no passo do contato ela vira a bloqueadora dele.
- Tropa só de arqueiros (bloqueio 0) ao lado da rota: o inimigo sai da rota, vai até o arqueiro mais próximo e bate nele; os arqueiros não bloqueiam (o que eles fazem em troca é da história dos arqueiros).
- Unidade fora do raio dele (a 3,5 u): ele segue a rota sem parar.
- Tropa andando com o inimigo passando a menos de 3 u das unidades: ele não para.
- Arqueiro inimigo (ficha à distância) com unidade no raio: esta regra não se aplica a ele (segue a rota, como hoje).
- A torre mira o inimigo fora da rota na posição real dele: `mapa.ponto_do` devolve `pos`.
- Unidade morta pela presa: `unidades perdidas por linha do inimigo` conta na linha do inimigo; o retorno de 15% entra.
- Custo: o teste de carga do combate ganha um caso com 60 inimigos livres e 20 tropas de 10 já todas ocupadas (o pior caso desta regra) e continua dentro do limite; diga o tempo no relatório.

## Task 4 · Registro do bloqueio (H-05)

**Arquivos:** `jogo/nucleo/combate/combate.gd`, `jogo/nucleo/partida/inimigo.gd`, `jogo/nucleo/sistemas/registro.gd`; teste em `jogo/testes/nucleo/combate/test_registro_do_bloqueio.gd` e em `test_registro.gd`

Com a decisão #64 o excedente não passa mais andando; o dado que interessa à H-05 vira "quantos atacaram sem estar bloqueados". Passar ainda acontece (ninguém vivo no raio), e também é contado.

```gdscript
# Registro ganha:
var atacaram_sem_bloqueio_por_onda: Array[int]    # índice = número da onda (0 = fora de onda)
var passaram_sem_bloqueio_por_onda: Array[int]
# e as linhas, no fim do texto:
#   atacaram sem bloqueio por onda: 0, 3, 1
#   passaram sem bloqueio por onda: 0, 0, 2
```

**Regras** [C]:

- **Atacou sem bloqueio:** conta uma vez por inimigo, no passo em que ele toma a primeira presa da vida dele.
- **Passou por uma tropa:** o inimigo esteve ao alcance dela (livre, com a tropa parada no ponto) e saiu do alcance pelo lado do castelo sem nunca ter sido bloqueado por ela. Conta uma vez por par (inimigo, tropa), no passo em que ele sai do alcance. O inimigo guarda por quais tropas já contou (uma lista pequena de ids de tropa).
- Os dois somam na onda do inimigo.

**Testes:**

- 3 inimigos seguidos e tropa de 2 infantarias: `atacaram` conta 1 (o terceiro), na onda dele, no passo em que toma a presa; `passaram` fica 0 enquanto as unidades vivem.
- O mesmo inimigo trocando de presa não conta de novo.
- Inimigo bloqueado desde o começo: não conta em nenhum dos dois.
- Passou: uma tropa viva, parada no ponto, cujas unidades estão todas fora do raio do inimigo (postas à mão a mais de 3 u dele) enquanto ele cruza o alcance do ponto de defesa: `passaram` conta 1 no passo em que ele sai do alcance (calcule: o alcance acaba 3 u depois do ponto).
- Tropa eliminada (ficou vazia e saiu de campo) antes de o inimigo sair do alcance: não conta passagem por ela.
- Inimigo bloqueado por uma tropa, que mata o bloqueador e depois segue: não conta como "passou" por essa tropa.
- Tropa andando: não conta passagem.
- O mesmo inimigo passando por duas tropas sem ser bloqueado por nenhuma: conta 2; nunca duas vezes para o mesmo par.
- Inimigo que nunca entrou no alcance de tropa nenhuma: não conta.
- As duas linhas novas no texto do registro (o "texto de ouro") e por `valor_de`.

## Task 5 · Partidas inteiras e o desenho

Acrescente à partida roteirizada com combate (a da `Fabrica`) e à partida na praia com defesa: os valores de âncora mudam por causa da ajuda (os inimigos morrem mais cedo) e do excedente que para e ataca (menos inimigos chegam ao castelo; mais unidades morrem). Rode, confira que a mudança é coerente (com a mesma defesa, nunca mais vidas perdidas que antes), atualize as âncoras com um comentário dizendo que mudaram na N9a e por quê, e confirme que duas execuções continuam idênticas.

No desenho (`docs/superpowers/specs/2026-12-04-marco-1-nucleo-design.md`), num commit próprio: na seção 7, descreva a ajuda, a herança, a troca e a regra do excedente como ficaram, com as marcas [C] desta história; onde disser que o excedente segue a rota, troque pela decisão do #64; na tabela "O que depende do John", a linha "Quando o inimigo corpo a corpo para" passa a dizer **Decidido no #64 (opção B): para e ataca qualquer unidade no raio dele**.
