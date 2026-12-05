# Marco 1 · N9b · Arqueiros dos dois lados (#114) · Plano

> História do núcleo da pilha do Marco 1 (épico #57). Segunda parte da etapa completa do combate. Decisões marcadas [C] são do construtor; as três regras de bloqueio foram confirmadas no #105, e o #128 (opção A) confirmou que o arqueiro inimigo mede em linha reta, igual ao do jogador. **Decisões do John que valem aqui (2026-12-05):** #65, opção A: quem atira mede em linha reta, e só o corpo a corpo mede a pé; #64, opção B: o inimigo corpo a corpo sem bloqueador para e ataca qualquer unidade do jogador no raio dele (já feito na história N9a, com o desvio do inimigo para fora da rota).

> **Convenções do núcleo depois da reorganização (N8c), que valem sobre qualquer detalhe deste plano escrito antes dela:** cada sistema recebe no construtor o que é fixo pela partida inteira (fase, mapa, economia, registro, eventos) e por parâmetro só o que muda a cada chamada; os eventos saem pela classe `Eventos` que o sistema recebe; o `Registro` só é alterado por funções `registrar_*` dele e é lido nos testes por `valor_de("título")` (há um único teste de texto completo, o "texto de ouro", que ganha as linhas novas); a fonte de dano é `Fonte.Tipo` (a torre é `Fonte.Tipo.TORRE`), nunca um número solto; as medidas de formação e de contato vêm da ficha da fase; os comandos da `Partida` passam pela função única de comando dela (conferir o momento, repassar ao sistema dono, registrar se aceito). Onde este plano disser "a `Partida` faz X" para uma regra, leia "o sistema dono faz X e a `Partida` só repassa". Leia o código atual antes de escrever.

**Goal:** os arqueiros passam a lutar (GDD §11.4). Os do jogador atiram de longe sem sair do lugar; quando um inimigo corpo a corpo os alcança, eles o seguram e continuam atirando. O inimigo corpo a corpo já sai da rota para atacar quem entra no raio dele (N9a); aqui o arqueiro atacado passa a responder. O arqueiro inimigo para e atira nas unidades ao alcance, e nunca na torre nem no castelo.

**Architecture:** tudo no sistema `Combate`, usando os `Projeteis` que a história da torre criou (a flecha voa, acompanha o alvo e some se ele morrer). O `Projetil` hoje só mira inimigos; passa a poder mirar uma unidade do jogador. O desvio do inimigo para fora da rota (`fora_da_rota`, `pos`, `presa` e `Mapa.ponto_do`) já existe desde a N9a: use-o, não crie outro. Leia o `Combate`, os `Projeteis`, as `Torres` e a etapa de mortes inteiros antes de escrever, e encaixe as regras nas etapas que já existem.

**Spec:** `docs/superpowers/specs/2026-12-04-marco-1-nucleo-design.md`, seções 6 e 7; GDD §5.5, §5.6, §11.1, §11.4 e §11.7.

## Global Constraints

- TDD: teste visto falhando antes do código. Suíte: `bash .github/scripts/rodar-testes-do-jogo.sh`, código 0, sem `SCRIPT ERROR`.
- `jogo/nucleo/` é código puro. A regra fica no `Combate` e nos `Projeteis`; `Partida` só coordena. Dependência fixa no construtor; o que muda por chamada, por parâmetro.
- Dano por `Dano.por_golpe`, somado no passo e aplicado depois, junto com os golpes corpo a corpo e as flechas da torre. Um caminho só de dano e de morte.
- Nenhum número de balanceamento no código: raio, ataque e intervalo vêm da ficha da unidade; a velocidade do projétil vem de um campo novo da ficha.
- **Quem atira mede em linha reta; corpo a corpo mede a pé** (decisão do John no #65).
- Tempo em passos. Listas em ordem fixa. Passos exatos dos testes calculados à mão, com a conta no comentário.
- Os testes das histórias anteriores continuam passando. Os que mudam de valor porque agora os arqueiros lutam (partidas com arqueiros na composição ou com inimigos arqueiros) são atualizados dizendo por quê.
- O custo por passo não pode crescer mal: o teste de carga do combate continua dentro do limite, agora com arqueiros nas tropas.
- Commits citam `#114`.

## Review Focus

- O arqueiro do jogador nunca sai do lugar para lutar.
- O arqueiro em contato com um inimigo atira nele e não em outro mais avançado; solto, volta à regra do mais avançado.
- O arqueiro inimigo nunca escolhe torre nem castelo como alvo. (Não atirar em quem recua é da história da retirada; aqui ele atira em qualquer unidade ao alcance.)
- Flecha no ar quando o alvo morre some; não busca outro; não dá dano nem abate em dobro.
- Unidade morta por flecha de arqueiro inimigo conta em "unidades perdidas por linha do inimigo" na linha arqueiro (é o dado da H-06).
- Arqueiro em contato com inimigo: mantém ataque e intervalo, sem bônus nem penalidade.

---

## Task 1 · Projétil que mira qualquer lado, e a velocidade da flecha na ficha

**Arquivos:** `jogo/nucleo/combate/projetil.gd`, `projeteis.gd`, `jogo/nucleo/fichas/ficha_unidade.gd`, os `.tres` dos arqueiros (jogador e os três inimigos arqueiros), `jogo/testes/apoio/fabrica.gd`; testes em `jogo/testes/nucleo/combate/test_projeteis.gd` e `jogo/testes/dados/test_catalogo.gd`

- `FichaUnidade` ganha `velocidade_do_projetil: float` (unidades de mapa por segundo). Nos quatro arqueiros dos dados: `20.0`, a mesma da flecha da torre [C]. Nas outras fichas fica 0.
- O `Projetil` passa a dizer **de que lado é o alvo** (um inimigo ou uma unidade do jogador) e, quando o atirador é um inimigo, a linha dele (para o registro de perdas por linha do inimigo).
- `Projeteis.avancar` passa a achar o ponto atual do alvo dos dois tipos; some se o alvo não existe mais; devolve os que chegaram.

**Testes:** flecha contra unidade parada chega no passo certo (distância ÷ 1 u por passo); contra unidade que anda é alcançada; alvo unidade morta no meio do voo → some; flechas contra inimigo continuam como antes (os testes da torre não mudam); dados: os quatro arqueiros têm velocidade do projétil 20 e as outras fichas 0.

## Task 2 · Arqueiros do jogador

**Arquivos:** `jogo/nucleo/combate/combate.gd`; teste em `jogo/testes/nucleo/combate/test_arqueiros_do_jogador.gd`

**Regras** (GDD §11.4 e §5.5):

- **Não avança para bloquear** e não vira ajudante corpo a corpo (já é assim).
- **Atira:** unidade à distância (`ficha.a_distancia`), de tropa parada no ponto de defesa, sem inimigo em contato com ela, escolhe um alvo entre os inimigos cuja distância **em linha reta** até o **ponto de defesa da tropa** é ≤ `ficha.raio`. Com `espera == 0`, lança uma flecha da posição dela (`unidade.pos`) e a espera volta a `passos_de(intervalo)`.
- **Qual inimigo** [C]: o mais avançado na rota dele (menor distância até o fim; empate, menor id). Com inimigos de rotas diferentes ao alcance, o que está mais perto do fim da própria rota.
- O alvo é escolhido de novo a cada disparo (não há trava como a da torre).
- **Tropa andando não atira** nesta história [C] (a regra de lutar no caminho é da N9c).
- O dano da flecha entra na chegada, com a fonte arqueiro.

**Testes** (tropa de 2 arqueiros parada em rota 0, s = 10; arqueiro da `Fabrica`: ataque 10, intervalo 1 s, raio 7, bloqueio 0; inimigo da `Fabrica`):

- Inimigo fora do raio: nenhuma flecha. No passo em que ele entra (linha reta do ponto de defesa ≤ 7: calcule o `s`), os dois arqueiros lançam, e de novo a cada 20 passos.
- Os arqueiros não saem do lugar em nenhum momento.
- O inimigo perde 10 por flecha na chegada; morre com a 10ª; `abates_por_fonte` conta 1 em arqueiro; `dano_por_fonte` do arqueiro soma 100.
- Dois inimigos ao alcance: as flechas vão no mais avançado; quando ele morre, o disparo seguinte vai no outro.
- Tiro entre rotas: tropa de arqueiros no castelo, perto do fim da rota 0, com um inimigo na rota 1 a menos de 7 u em linha reta do ponto de defesa → atiram (a distância a pé é maior, mas quem atira mede em linha reta).
- Tropa mista (2 infantarias e 2 arqueiros): as infantarias bloqueiam e os arqueiros atiram no mesmo inimigo; ele morre mais cedo que só com as infantarias (escreva a conta).
- Tropa de arqueiros andando: não atira.
- Flecha no ar quando o alvo morre (por outra causa): some.

## Task 3 · O arqueiro atacado segura e continua atirando

**Arquivos:** `jogo/nucleo/combate/combate.gd`; teste em `jogo/testes/nucleo/combate/test_arqueiro_atacado.gd`

O inimigo corpo a corpo que chega ao arqueiro já existe (N9a: a presa). Falta o lado do arqueiro.

**Regras** (GDD §5.6 e §11.4):

- **O arqueiro alcançado "bloqueia mantendo ataque e intervalo"** (GDD §5.6): o arqueiro que tem um inimigo em contato com ele (um inimigo cuja presa é ele, ao alcance do contato corpo a corpo da fase) passa a atirar **nesse** inimigo, em vez de escolher o mais avançado, sem sair do lugar. Com vários em contato, o de menor id [C].
- A flecha sai e chega como as outras (distância curta: chega no passo seguinte ao do lançamento, pela velocidade do projétil); o ataque e o intervalo são os mesmos, sem bônus nem penalidade.
- O arqueiro **não vira bloqueador** no sentido do `inimigo.bloqueador` (bloqueio 0): o inimigo continua "sem bloqueador" e pode ser bloqueado por uma unidade corpo a corpo que fique livre. [C]
- Vários inimigos podem atacar o mesmo arqueiro.
- Quando o inimigo em contato morre ou é bloqueado por outra unidade, o arqueiro volta a escolher o mais avançado ao alcance.

**Testes:**

- Tropa só de arqueiros ao lado da rota: o inimigo corpo a corpo sai da rota e encosta no arqueiro mais próximo; a partir do contato, esse arqueiro atira nele; o outro arqueiro continua escolhendo o mais avançado ao alcance (que pode ser o mesmo inimigo: monte o teste com um segundo inimigo mais avançado, para separar os dois casos).
- Os arqueiros não saem do lugar.
- O arqueiro morre (use a ficha de teste): o inimigo passa ao outro arqueiro no raio; mortos os dois, volta ao ponto da rota de onde saiu e segue.
- Dois inimigos atacando o mesmo arqueiro: os dois batem nele; ele atira no de menor id.
- Tropa mista: a infantaria livre bloqueia o inimigo antes de ele chegar ao arqueiro; o arqueiro volta a escolher o mais avançado.
- A tropa de arqueiros é mandada para longe com o inimigo a caminho: o inimigo desiste e volta à rota (unidade de tropa andando não é presa).
- As flechas dos outros arqueiros e da torre acertam o inimigo fora da rota na posição real dele.

## Task 4 · Arqueiro inimigo

**Arquivos:** `jogo/nucleo/combate/combate.gd`, `jogo/nucleo/sistemas/inimigos.gd`; teste em `jogo/testes/nucleo/combate/test_arqueiro_inimigo.gd`; acrescentar às partidas roteirizadas e à partida na praia

**Regras** (GDD §11.4):

- O inimigo à distância, livre, com alguma **unidade do jogador** a até `ficha.raio` dele em linha reta (da posição dele até `unidade.pos`), **para de andar** e atira nela pelo intervalo dele. Alvo: a unidade mais próxima (empate, menor id), escolhida a cada disparo.
- Quando não há mais unidade ao alcance (morreram ou saíram), **volta a seguir a rota**.
- **Só ataca unidades**: nunca a torre nem o castelo. Ao chegar ao fim da rota tira a vida do castelo como qualquer inimigo.
- Pode ser bloqueado como qualquer inimigo; bloqueado, bate no bloqueador em contato (como já faz desde o combate mínimo).
- **Não há perseguição automática** ao arqueiro inimigo que atira de fora do raio da tropa: a tropa não sai do ponto atrás dele (GDD §11.4). Os arqueiros do jogador respondem se ele estiver no raio deles.
- Unidade morta por flecha: conta em `unidades_perdidas_por_linha_do_inimigo` na linha arqueiro, e o retorno de 15% entra como em qualquer morte.

**Testes:**

- Arqueiro inimigo (ficha de teste: raio 7, ataque 10, intervalo 1,2 s) descendo a rota com uma tropa de infantaria parada adiante: para a 7 u da unidade mais próxima (calcule o `s`), e atira; a tropa não sai do ponto atrás dele (o raio dela é 3).
- A unidade alvo perde 10 por flecha na chegada; morre; o registro conta a perda na linha arqueiro do inimigo; o inimigo passa à próxima unidade ao alcance; sem mais ninguém, volta a andar.
- Com uma torre ao alcance dele e nenhuma unidade: não para e não atira.
- Duelo de arqueiros: tropa de arqueiros do jogador (raio 7) contra arqueiro inimigo (raio 7): os dois lados atiram.
- Arqueiro inimigo bloqueado por infantaria (a tropa estava a menos de 3 u a pé quando ele parou): luta em contato com o bloqueador.
- Partida roteirizada com as três linhas dos dois lados (com a `Fabrica`): duas execuções idênticas; atualize as âncoras que mudarem, com um comentário dizendo que mudaram na N9b porque os arqueiros passaram a lutar.
- Partida na praia com uma tropa montada de 3 infantarias e 3 arqueiros (os presets da praia começam vazios desde a N13): sem erro, `abates_por_fonte` do arqueiro maior que zero, e duas execuções idênticas.
- Teste de carga do combate com arqueiros nas tropas e inimigos arqueiros: dentro do limite.
