# Marco 1 sem bandeira nas regras — plano de implementação (#252)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** a regra da bandeira sai do núcleo, a tropa comprada espera na frente do castelo em fileiras que crescem para a frente, e o castelo não cobre mais ninguém.

**Architecture:** três passos que mantêm a suíte verde: (1) os testes param de usar `mover_bandeira` como atalho, com a regra ainda viva; (2) a regra sai de `Tropas`, `Partida`, do comando e do registro; (3) `Formacao` passa a dar fileiras para a frente quando o ponto é no castelo. Um quarto passo cuida dos textos.

**Tech Stack:** Godot 4.7.2, GDScript, testes GUT em `jogo/testes/`.

**Spec:** `docs/superpowers/specs/2026-12-11-sem-bandeira-nas-regras-design.md`

**Levantamento (leia a seção B antes de cada tarefa):** `docs/superpowers/specs/2026-12-11-sem-bandeira-nas-regras-levantamento.md`, com arquivo:linha de cada ocorrência (linhas do topo do pacote, antes do #250).

## Restrições globais
- Tudo em português. A palavra que nomeia ciclos com prazo, proibida pelo teste de guarda da esteira, não aparece em texto novo.
- TDD: teste visto falhando antes do código. Suíte inteira verde ao fim de cada tarefa, sem `SCRIPT ERROR` nem aviso novo.
- `jogo/nucleo/` é código puro; nenhum número novo em código: medidas das vagas vêm da ficha da fase (`vagas_por_fileira`, `largura_da_vaga`, `profundidade_da_vaga`).
- Nenhum número de balanceamento muda. Compra, custos, toque, seleção e ordem de mover não mudam.
- Nas rotas, as vagas continuam como hoje (fileiras para trás ao longo da rota).
- O GDD (`GGD oficial/`) e `docs/MVP_ESCOPO.md` NÃO são editados neste plano (esperam o pedido #260).
- `docs/superpowers/` antigo não é editado.
- Toda âncora regravada leva `Mudou no #252: <causa>, antes <valor>, depois <valor>`.
- As sete metas de tempo pendentes continuam pendentes.
- Commits citam `(#252)` e terminam com `Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>`.

## Foco da revisão
- Depois da tarefa 1, os números de combate das âncoras são idênticos aos de antes: a migração dos testes não pode mudar o que eles provam.
- Nenhum teste foi apagado para "passar": cada teste que usava a bandeira como atalho continua existindo e afirmando o mesmo; só os testes DA regra da bandeira saem.
- Com 1, 3, 4, 10, 15 e 20 tropas esperando, nenhuma unidade fica atrás do portão, fora do chão do castelo ou fora da faixa de uma rota, nem fora da tela em 1920, 2340 e 3000 de altura, e todas respondem ao toque.
- Uma tropa que sai da espera libera a vaga, e a próxima comprada ocupa a menor vaga livre (como hoje).
- Tropa mandada de volta ao portão entra na mesma arrumação de quem foi comprado.
- O registro da partida e os textos da tela não têm a palavra em lugar nenhum; um comando desconhecido continua sendo recusado sem erro de script.

---

### Task 1: os testes param de usar a bandeira como atalho

**Files:**
- Create: `jogo/testes/apoio/` (um ajudante de teste, por exemplo `tropa_no_ponto.gd`, com `.uid`)
- Modify: os cerca de 22 arquivos de teste que chamam `mover_bandeira` como atalho (lista na seção B.1 do levantamento, linha "Usam `mover_bandeira` como atalho")
- Não mexer: `test_partida_bandeira.gd`, as partes de `test_tropas.gd` e `test_registro.gd` que testam a regra, e os testes de guarda da tela (ficam para a tarefa 2)

**Interfaces:**
- Produces: `TropaNoPonto.comprar_e_mandar(partida: Partida, unidades, ponto: Vector2) -> ...` (nome e retorno a seu critério, coerentes com os ajudantes vizinhos): compra a tropa e, no mesmo passo, dá a ordem de mover para o ponto. A tarefa 2 conta com nenhum teste fora dos listados em "Não mexer" chamar `mover_bandeira`.

- [ ] **Step 1:** rode a suíte e guarde os números das cinco âncoras da fase real e o total de testes.
- [ ] **Step 2:** escreva o ajudante com um teste próprio: comprar e mandar leva a tropa ao mesmo lugar, no mesmo passo de chegada, que "mover a bandeira e comprar" levava (compare os dois caminhos lado a lado nesse teste, enquanto a regra existe).
- [ ] **Step 3:** migre os usos, arquivo por arquivo, rodando o arquivo a cada um. Onde o teste afirmava algo do registro que muda por causa da troca (uma ordem de movimento a mais, um movimento de bandeira a menos), ajuste o número e diga por quê no comentário. Onde o atalho não tem equivalente exato (mais de uma tropa esperando muda a vaga), pare e relate o caso em vez de aproximar.
- [ ] **Step 4:** suíte inteira. Os números de combate das cinco âncoras (vidas, abates, passo de fim, dano) são os mesmos do passo 1; mudam só as linhas de ordens e de movimentos no texto do registro. Relate a comparação.
- [ ] **Step 5:** commit `Testes: comprar e mandar no lugar do atalho da bandeira (#252)`.

### Task 2: a regra da bandeira sai do núcleo

**Files:**
- Modify: `jogo/nucleo/sistemas/tropas.gd`, `jogo/nucleo/partida/partida.gd`, `jogo/nucleo/sistemas/registro.gd`, `jogo/nucleo/mapa/mapa.gd` (comentários), `jogo/testes/apoio/roteiro.gd` (o caso do comando)
- Modify (comentários "sem bandeira no Marco 1 (#233)"): `jogo/telas/partida/tela_partida.gd`, `roteador_do_toque.gd`, `painel_do_castelo.gd`, `ligacao_do_castelo.gd`
- Delete: `jogo/testes/nucleo/partida/test_partida_bandeira.gd`, `jogo/testes/apoio/bandeira_do_nucleo.gd` (com os `.uid`)
- Test: `jogo/testes/nucleo/sistemas/test_tropas.gd`, `test_registro.gd`, `jogo/testes/telas/partida/test_castelo_no_mapa.gd`, `test_painel_do_castelo_na_tela.gd`, `test_painel_do_castelo.gd`, `test_toque_no_mapa.gd`, `test_tropas_no_fim_das_rotas.gd`, as âncoras

**Interfaces:**
- Consumes: o ajudante da tarefa 1.
- Produces: `Tropas` e `Partida` sem `bandeira` nem `mover_bandeira`; a compra define o ponto de defesa no portão (`mapa.portao`); `Registro` sem `movimentos_da_bandeira` e sem a linha no texto.

- [ ] **Step 1: testes que falham.** `test_tropas.gd`: "a tropa comprada tem o ponto de defesa no portão e fica parada". `test_registro.gd`: o texto do registro não tem a linha de movimentos da bandeira (ajuste todos os textos esperados). Um teste de guarda novo em `jogo/testes/nucleo/partida/`: `Partida` não tem propriedade nem método com "bandeira" no nome (use `get_property_list`/`has_method`), e o roteiro recusa um comando com esse nome como comando desconhecido, sem erro de script.
- [ ] **Step 2: tire a regra** do núcleo e o caso do roteiro. Apague o arquivo de teste da regra e o ajudante.
- [ ] **Step 3: testes de guarda da tela.** Os que moviam a bandeira no núcleo para provar que a tela não a mostra (`test_a_tela_reproduz_bandeira_movida_no_nucleo_sem_erro` e parecidos) perdem o sentido: saem. Fica UM guarda genérico: nenhum nó e nenhum texto da tela da partida, do painel do castelo e do registro tem a palavra. Só esse teste (e o guarda do núcleo) pode conter a palavra.
- [ ] **Step 4: âncoras e textos de registro** regravados com "Mudou no #252".
- [ ] **Step 5: busca final.** `grep -ri bandeira jogo/` só acha os dois guardas e o que for do porta-estandarte ou das bandeirinhas do castelo (liste o que sobrou no relatório).
- [ ] **Step 6: suíte inteira; commit** `Núcleo: a regra da bandeira sai do Marco 1 (#252)`.

### Task 3: quem espera no castelo forma fileiras para a frente

**Files:**
- Modify: `jogo/nucleo/sistemas/formacao.gd` (e `tropas.gd` onde a âncora da vaga é calculada)
- Test: `jogo/testes/nucleo/sistemas/test_formacao.gd`, `test_vagas.gd`, `jogo/testes/nucleo/partida/test_partida_vagas.gd`, `jogo/testes/telas/partida/test_castelo_no_mapa.gd` (o pendente passa a valer), testes de toque e de limites da tela, âncoras com mais de uma tropa no portão

**Interfaces:**
- Consumes: `Formacao.deslocamento_da_vaga(vaga)` e os eixos da formação (no castelo, "trás" é (0, +1)).
- Produces: no castelo, a vaga `v` com `v < 5 × vagas_por_fileira` fica em `(lado da coluna, −fileira × profundidade_da_vaga)` a partir do portão (fileira 0 no portão, as seguintes mais perto das rotas); com `v` maior, coluna do meio, uma por fileira, seguindo para a frente. Nas rotas, igual a hoje. O número 5 de fileiras não entra em código: vem de quantas fileiras cabem entre o portão e o arco do castelo, calculado do mapa.

- [ ] **Step 1: testes de regra que falham** (`test_formacao.gd`/`test_vagas.gd`, com fichas de fábrica): vagas 0, 1, 2 na linha do portão; vagas 3 a 5 uma fileira à frente (y menor); nenhuma vaga com y maior que o do portão; numa rota, o deslocamento das vagas não mudou; quem sai libera a vaga e a próxima comprada pega a menor livre; tropa mandada de volta ao portão entra na arrumação.
- [ ] **Step 2: teste de limites na fase real** (`jogo/testes/dados/`): com 1, 3, 4, 10, 15 e 20 tropas de 10 unidades esperando, toda unidade está dentro do chão do castelo ou dentro da faixa de uma rota, e dentro dos limites do mapa. Se com 16 a 20 a coluna do meio em linha reta sair da faixa da rota, NÃO invente outra regra: pare e relate até que número cabe.
- [ ] **Step 3: implemente.**
- [ ] **Step 4: tela.** O teste pendente do castelo cobrindo unidades passa a ser uma afirmação (ele mesmo vira `assert_eq` quando não há falhas; tire o ramo pendente). Confira o toque e a seleção das tropas das fileiras da frente em 1920, 2340 e 3000 de altura, com 10 e com 15 tropas, pelos ajudantes de toque que já existem.
- [ ] **Step 5: âncoras** em que mais de uma tropa espera no portão, regravadas com "Mudou no #252". Relate quem passou a encontrar o inimigo mais cedo.
- [ ] **Step 6: suíte inteira** (pendentes: só as sete metas de tempo); **commit** `Núcleo: quem espera no castelo forma fileiras para a frente (#252)`.

### Task 4: textos vigentes

**Files:**
- Modify: `docs/GUIA_TESTE_MARCO_1.md`, `docs/MARCO_1_CONFERENCIA.md`, `docs/ROTEIRO_TESTE_MARCO_1.md` se citar, `docs/STATUS_V0.md` se citar
- Test: nenhum novo (os guardas da tarefa 2 cobrem tela e registro)

- [ ] **Step 1:** os guias dizem: a tropa comprada espera na frente do castelo, em fileiras de três que crescem para a frente; não há bandeira nem regra de bandeira no Marco 1 (#252); o registro da partida não tem mais a linha de movimentos. Tire as citações a `test_partida_bandeira.gd` e a "a regra continua no núcleo".
- [ ] **Step 2:** tire dos guias o aviso do defeito "com cinco ou mais tropas esperando, o castelo cobre as de trás".
- [ ] **Step 3:** não edite o GDD nem o `MVP_ESCOPO.md`; no relatório, liste as linhas deles que citam a bandeira de ponto de encontro, para o conserto que virá com a resposta do pedido #260.
- [ ] **Step 4: commit** `Guias: Marco 1 sem bandeira e tropas esperando na frente do castelo (#252)`.
