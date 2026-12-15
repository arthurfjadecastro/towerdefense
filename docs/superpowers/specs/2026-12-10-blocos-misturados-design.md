# Ondas em blocos misturados, na velocidade do mais lento — desenho (#207, decisão #240)

**Decisão do John no pedido #240 (10/12/2026), opção C:** "Blocos misturados, como a tropa do jogador. Cada bloco pode juntar infantaria, arqueiro e cavalaria e anda na velocidade do mais lento." No comentário dele: "Os inimigos da onda são distribuídos por igual durante o tempo da onda, com blocos misturados de infantaria, arqueiro e cavalaria. Cada onda deve ter mais inimigos e ser mais difícil que a anterior."

Substitui a opção A, construída antes (`2026-12-10-ondas-em-blocos-design.md`): lá cada bloco tinha inimigos de um tipo só.

## Como é hoje (opção A)
- Em cada rota, cada grupo da onda vira blocos de até 5 inimigos iguais; os blocos da rota saem em intervalos iguais ao longo dos 75 s, o primeiro no instante 0.
- Cada inimigo anda na velocidade do próprio tipo (a cavalaria é 50% mais rápida).

## Como fica
1. **Blocos por rota, misturados.** Em cada rota, juntam-se todos os inimigos da onda naquela rota. São `n = ceil(total / 5)` blocos de tamanhos parecidos (os primeiros `total mod n` com um a mais).
2. **Mistura proporcional.** Os inimigos da rota entram numa fila misturada, em que cada grupo aparece espalhado por igual do começo ao fim (um grupo que é um terço da rota ocupa um terço de cada trecho da fila). Os blocos cortam essa fila na ordem. Assim, numa rota com infantaria e arqueiros, todo bloco leva dos dois, na proporção da rota; o inimigo mais forte, que vem em pouca quantidade, aparece espalhado pelos blocos em vez de vir todo no fim.
3. **Intervalos iguais,** como antes: o bloco de índice `j` da rota entra em `j × 75 / n` segundos; os inimigos do bloco entram no mesmo passo, lado a lado.
4. **O bloco anda junto, na velocidade do mais lento.** Cada inimigo marcha na velocidade do inimigo mais lento do bloco em que entrou, do começo ao fim da vida dele (mesmo que os lentos do bloco morram antes). Num bloco só de cavalaria, todos andam na velocidade da cavalaria.
5. **Cada onda continua com mais inimigos e mais difícil que a anterior:** as quantidades da praia não mudam (30 a 69 por onda), e os testes de dados que já afirmam isso continuam valendo.

## O que não muda
- As quantidades, os tipos, os níveis e as rotas de cada onda; o triplo de inimigos; os 75 s; antecipar; combate, bloqueio e prêmios; o painel da onda.
- Rota com um tipo só (como a onda 1) continua com blocos de um tipo só: não há o que misturar.

## Consequências que o John vê no teste (vão no PR)
- A cavalaria inimiga deixa de chegar na frente quando vem no mesmo bloco de infantaria ou arqueiros.
- O arqueiro inimigo para para atirar quando alcança alguém; a infantaria do mesmo bloco segue até o contato. O bloco se abre no combate, como já acontecia entre tipos diferentes.

## Como é construído
- `BlocosDaOnda.calcular` passa a montar a fila misturada por rota e a devolver blocos com várias partes (uma por grupo presente no bloco).
- `Ondas.iniciar_proxima` cria as entradas do bloco inteiro no mesmo passo e grava em cada entrada a velocidade de marcha do bloco; o inimigo nasce com ela e o movimento usa esse valor.
- As âncoras de partida inteira e os testes das ondas são regravados com a nota "Mudou no #207 (decisão #240, opção C)".

## Abordagens
- **A (escolhida): velocidade do bloco gravada no inimigo ao entrar.** Uma regra simples e determinística; não cria formação nem fila no núcleo.
- B: formação de inimigos de verdade (lugar lateral e o bloco recalculando a velocidade quando alguém morre). É mais fiel a "como a tropa do jogador", mas é regra de movimento, do pacote seguinte.

## Critérios de aceite
- Numa rota com mais de um tipo de inimigo, os blocos misturam os tipos na proporção da rota.
- Os inimigos de um bloco andam juntos, na velocidade do mais lento do bloco.
- Os blocos saem em intervalos iguais ao longo dos 75 s da onda.
- Cada onda tem mais inimigos e é mais difícil que a anterior.
