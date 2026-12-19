# Roadmap · Tower Defense Tactics

Este arquivo diz **para onde vamos e em que ordem**. O dia a dia (quem faz o quê, o que está aberto) fica nas issues do GitHub. O briefing diário junta os dois.

| Fonte | Responde | Onde |
|---|---|---|
| Este arquivo | Marcos, marco atual, a fila, ajustes feitos | `docs/ROADMAP.md` |
| Escopo do MVP | O que entra e o que fica fora | [`docs/MVP_ESCOPO.md`](MVP_ESCOPO.md) |
| Issues + etiquetas | Tarefas, responsável, status, links | GitHub → Issues (etiqueta `marco-N` = marco) |
| GDD | Regras do jogo | `GGD oficial/` |
| Tutorial da esteira | Como trabalhar: comandos, etiquetas, roteiros, primeiros passos | [`docs/TUTORIAL.md`](TUTORIAL.md) |

---

## Marcos do MVP

O trabalho avança por marcos. Só se sai de um marco quando o "Sai quando" dele está cumprido. Não existe "Marco 0": a preparação (decisões, projeto Godot, link de teste no celular) foi feita dentro do Marco 1.

| Marco | Objetivo | Sai quando | Status |
|---|---|---|---|
| 1 · Núcleo | Combate, economia, torre e produção de tropas jogáveis | Ajustes do núcleo esgotados e teste do Marco 1 com veredito | **Concluído** em 2026-12-15: release na main (PR #265) e veredito do teste dado: produzir tropas é escolha (#283) |
| 2 · Eras | Eras do castelo, evoluções de tropa e de torre, catapulta, herói com Favor e chefe na última onda; Ouro vira disputa | Histórias do marco entregues e teste do Marco 2 feito | **Em andamento** desde 2026-12-15 |
| 3 · MVP completo | Tutorial e venda de torre | Teste completo do GDD §2.5 com veredito | Planejado |

### Pontos de ouro

As cenas que mostram que o marco chegou lá.

**Marco 1 · Núcleo**

- (a) Abrir o link no celular e jogar a praia de Troia inteira, da primeira tropa até a tela de resultado (atingido).
- (b) Arthur e John jogam a mesma versão, seguem o roteiro e dão o veredito do Marco 1: produzir tropas é escolha ou tarefa? (atingido: escolha, decidido pelo John em 2026-12-15, no pedido #283)

**Marco 2 · Eras**

- (a) O jogador junta Ouro, sobe o castelo de era e sente que isso custou uma torre.
- (b) O jogador evolui infantaria, arqueiro e cavalaria, e o Ouro vira disputa entre torre, era e evolução.
- (c) O herói entra em campo, segura dois inimigos, morre, e o jogador decide se gasta Favor para trazê-lo de volta.

**Marco 3 · MVP completo**

- (a) Uma pessoa que nunca viu o jogo joga só com as dicas da fase, e o teste completo dá o veredito do MVP.

---

## Marco atual

<!-- A esteira lê esta seção. Mantenha o formato "- Campo: valor". -->

- Marco: 2 · Eras
- Etiqueta: marco-2
- Objetivo: eras do castelo, evoluções de tropa e de torre, catapulta, herói Heitor com Favor e o chefe Aquiles na última onda; o Ouro vira disputa entre torre, era e evolução
- Sai quando: as histórias do Marco 2 estiverem entregues e homologadas na release do marco e o teste do Marco 2 estiver feito (o Ouro vira disputa entre torre, era e evolução?)
- Branch: versao-em-teste/marco-2
- PR: #285
- Link: https://arthurfjadecastro.github.io/towerdefense/teste/
- Release: #284

`Branch` é a linha única do marco: todo pedido do marco vai para ela (skill `ajustar`). `PR` é o único PR do marco para a versão principal; cada envio para a branch atualiza o `Link`, se os testes passarem. O `Link` é fixo (pasta `teste/`, sem o número do PR): é o mesmo em todo marco e continua no ar depois da release, até o marco seguinte publicar por cima. O painel e o comando `testar` mostram o link e o estado da última checagem. `Release` é a issue que o PR do marco fecha: os commits de ajuste citam ela.

---

## A fila

A esteira é um Kanban: uma fila de atividades, com ordem conhecida. Não há prazo por ciclo; o horizonte é o marco atual.

**A fila não é porta de entrada.** Dentro do marco atual, o Arthur e o John pedem no chat e o agente executa na hora, na branch do marco (veja "Quando chega uma ideia ou mudança"). A fila é o que alguém marcou como próximo.

Cada issue anda por estas etapas, nesta ordem: `entrada`, `refinando`, `pronto-para-agente`, `em-andamento`, `testes-automaticos`, `homologacao`, `homologado`. A etiqueta `refazer` faz a issue voltar para o trabalho; `futuro` guarda a issue para depois.

**A próxima da fila** é a issue aberta com `pronto-para-agente`, sem `bloqueado` e sem depender de issue ainda aberta ("bloqueada por #n"), de maior prioridade (P0 antes de P1, P1 antes de P2, e assim por diante; sem prioridade, vem depois da P3). No empate, vem a de menor número, a mais antiga. Vale para toda issue marcada assim, do marco atual ou sem marco. Épico (`epico`) e pedido de resposta (`decisao`) não entram na fila.

O Arthur ou o John põem `pronto-para-agente` para dizer "isto é o próximo". Ninguém precisa esperar essa etiqueta para executar um pedido do marco. O painel do "oi" mostra a fila por etapa e a próxima da fila.

---

## Como o roadmap se adapta

O roadmap muda por evidência, não por calendário. Três momentos mexem nele:

### 1. Todo dia, no briefing (só aponta, não muda)

O briefing avisa quando:

- um item está `bloqueado` há mais de 2 dias;
- uma decisão pendente trava um item da fila;
- o link de teste está quebrado (último build falhou).

Quem decide o ajuste são vocês.

### 2. Quando chega uma ideia ou mudança

| Situação | Para onde vai |
|---|---|
| É ajuste, correção ou mudança no que está em teste no marco atual | O agente executa na hora, na branch do marco (skill `ajustar`). Não vira issue: o registro é o commit no PR do marco |
| É mecânica nova do marco atual | Desenho curto confirmado no chat por quem pediu, testes primeiro, uma revisão; depois como o ajuste (skill `ajustar`) |
| É arte nova (imagem ou animação que entra no jogo como arquivo) | Quem gera é a sessão com o PixelLab. Na sessão sem ele, vira issue `Arte:` (skill `novo`), mesmo sendo do marco atual: `docs/TUTORIAL.md#arte-nova-quem-pede-e-quem-gera` |
| Não é do marco atual (outro marco, para depois, fora do MVP) | Issue com a etiqueta `futuro` (skill `novo`). Não entra na fila de execução |
| Muda o objetivo do marco | Para tudo e decide junto: replanejar ou adiar |
| Tem dúvida real se funciona | Vira hipótese a testar (etiqueta `hipotese`) |

### 3. No fechamento do marco (`/fechar-marco`)

Fechar um marco é raro e só acontece com o "ok" do Arthur e do John. O fechamento começa pela release.

1. **Release.** O PR do marco recebe a etiqueta `homologacao`. O Arthur e o John jogam a última versão no link e cada um faz a homologação (`homologar`) no PR do marco. O merge exige as duas positivas, na versão atual, de contas diferentes do GitHub; qualquer envio novo pede homologar de novo. Com as duas, o Arthur diz `aprovar` no PC e o PR do marco entra na versão principal. Ele fecha a issue da release (campo `Release`); as histórias contidas no marco são fechadas à mão, uma a uma.
2. Confere o "Sai quando" do marco atual e o que ficou aberto: cada issue aberta fica (e o marco não fecha), passa para o marco seguinte ou vai para `futuro`, com o motivo.
3. Registra o que se aprendeu (testes, surpresas) e o que atrapalhou, que vira issue `processo`.
4. Atualiza a seção "Marco atual" com o marco seguinte (inclusive a branch, o PR e a issue da release novos; o link é fixo e continua o mesmo) e o status na tabela "Marcos do MVP".
5. Acrescenta uma linha no histórico abaixo.

**Regra dos testes de marco:** se um teste derruba uma hipótese principal (H-01 a H-03), o próximo marco **não começa**. O trabalho volta ao núcleo.

---

## Histórico de ajustes

| Data | Marco | O que mudou | Por quê |
|---|---|---|---|
| 2026-12-15 | 1 | Veredito do teste do Marco 1: produzir tropas é escolha, não tarefa (H-01 confirmou). O Marco 1 fica sem pendência | Decisão do John no pedido #283, depois da virada do roadmap |
| 2026-12-15 | 1 e 2 | Marco 1 fechado: release na main (PR #265, #264); 14 issues abertas foram fechadas (11 histórias entregues, o épico #57 e duas superadas, #204 e #205) e a dos duelos (#167) foi para `futuro`. Marco 2 · Eras aberto, com a linha `versao-em-teste/marco-2` (PR #285, release #284). Herói e Favor passam do Marco 3 para o Marco 2 | Decisão dos dois no pedido #270 e "pode virar" do Arthur (#286); planejamento do Marco 2 pelo John (#271, GDD v0.11 §3.7). O veredito do teste do Marco 1 segue pendente com o John (#283) |
| 2026-12-11 | 1 | Dentro do marco, o Arthur e o John pedem e o agente executa na hora, numa linha única do marco (`versao-em-teste/marco-1`, PR #265); a aprovação fica só na release (#264) | Decisão do Arthur, a pedido do John (#261) |
| 2026-12-09 | 1 | Saem as sprints; a esteira vira Kanban por marcos; o Marco 1 entrou na main e segue em ajustes | Decisão do Arthur (#211) |
| 2026-12-03 | 1 | Esteira publicada; Sprint 1 criada no GitHub; a história "decisões D1–D11" virou 11 pedidos de resposta; "Revisão crítica de gameplay" no backlog futuro (#34) | Publicação da esteira (#1) |
| 2026-12-01 | 1 | Roadmap criado; MVP em 3 marcos + preparação | Propostas P0 e escopo v1.0 |
