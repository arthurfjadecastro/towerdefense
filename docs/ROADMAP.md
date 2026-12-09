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
| 1 · Núcleo | Combate, economia, torre e produção de tropas jogáveis | Ajustes do núcleo esgotados e teste do Marco 1 com veredito | **Em andamento**: jogável na main desde 2026-12-09, em ajustes |
| 2 · Eras | Eras e evoluções; Ouro vira disputa | Teste do Marco 2 feito | Planejado |
| 3 · MVP completo | Herói, Favor, tutorial | Teste completo do GDD §2.5 com veredito | Planejado |

### Pontos de ouro

As cenas que mostram que o marco chegou lá.

**Marco 1 · Núcleo**

- (a) Abrir o link no celular e jogar a praia de Troia inteira, da primeira tropa até a tela de resultado (atingido).
- (b) Arthur e John jogam a mesma versão, seguem o roteiro e dão o veredito do Marco 1: produzir tropas é escolha ou tarefa?

**Marco 2 · Eras**

- (a) O jogador junta Ouro, sobe o castelo de era e sente que isso custou uma torre.
- (b) O jogador evolui infantaria, arqueiro e cavalaria, e o Ouro vira disputa entre torre, era e evolução.

**Marco 3 · MVP completo**

- (a) O herói entra em campo, segura dois inimigos, morre, e o jogador decide se gasta Favor para trazê-lo de volta.
- (b) Uma pessoa que nunca viu o jogo joga só com as dicas da fase, e o teste completo dá o veredito do MVP.

---

## Marco atual

<!-- A esteira lê esta seção. Mantenha o formato "- Campo: valor". -->

- Marco: 1 · Núcleo
- Etiqueta: marco-1
- Objetivo: combate, economia, torre e produção de tropas jogáveis, ajustados até o núcleo ficar bom de jogar
- Sai quando: o Arthur e o John disserem que os ajustes do núcleo se esgotaram e o teste do Marco 1 tiver veredito

---

## A fila

A esteira é um Kanban: uma fila de atividades, com ordem conhecida. Não há prazo por ciclo; o horizonte é o marco atual.

Cada issue anda por estas etapas, nesta ordem: `entrada`, `refinando`, `pronto-para-agente`, `em-andamento`, `testes-automaticos`, `homologacao`, `homologado`. A etiqueta `refazer` faz a issue voltar para o trabalho; `futuro` guarda a issue para depois.

**A próxima atividade** é a issue aberta com `pronto-para-agente`, sem `bloqueado` e sem depender de issue ainda aberta ("bloqueada por #n"), de maior prioridade (P0 antes de P1, P1 antes de P2, e assim por diante; sem prioridade, vem depois da P3). No empate, vem a de menor número, a mais antiga. Vale para toda issue autorizada, do marco atual ou sem marco. Épico (`epico`) e pedido de resposta (`decisao`) não entram na fila.

Só o Arthur põe `pronto-para-agente`. O painel do "oi" mostra a fila por etapa e a próxima atividade.

---

## Como o roadmap se adapta

O roadmap muda por evidência, não por calendário. Três momentos mexem nele:

### 1. Todo dia, no briefing (só aponta, não muda)

O briefing avisa quando:

- um item está `bloqueado` há mais de 2 dias;
- uma decisão pendente trava um item autorizado;
- o link de teste está quebrado (último build falhou).

Quem decide o ajuste são vocês.

### 2. Quando chega uma ideia ou mudança

| Situação | Para onde vai |
|---|---|
| É ajuste ou correção do marco atual | Entra na fila como `entrada`, é refinada e só é executada com `pronto-para-agente` |
| Não é do marco atual | Issue com a etiqueta `futuro`. Não entra na fila de execução |
| Muda o objetivo do marco | Para tudo e decide junto: replanejar ou adiar |
| Tem dúvida real se funciona | Vira hipótese a testar (etiqueta `hipotese`) |

### 3. No fechamento do marco (`/fechar-marco`)

Fechar um marco é raro e só acontece com o "ok" do Arthur e do John.

1. Confere o "Sai quando" do marco atual e o que ficou aberto: cada issue aberta fica (e o marco não fecha), passa para o marco seguinte ou vai para `futuro`, com o motivo.
2. Registra o que se aprendeu (testes, surpresas) e o que atrapalhou, que vira issue `processo`.
3. Atualiza a seção "Marco atual" com o marco seguinte e o status na tabela "Marcos do MVP".
4. Acrescenta uma linha no histórico abaixo.

**Regra dos testes de marco:** se um teste derruba uma hipótese principal (H-01 a H-03), o próximo marco **não começa**. O trabalho volta ao núcleo.

---

## Histórico de ajustes

| Data | Marco | O que mudou | Por quê |
|---|---|---|---|
| 2026-12-09 | 1 | Saem as sprints; a esteira vira Kanban por marcos; o Marco 1 entrou na main e segue em ajustes | Decisão do Arthur (#211) |
| 2026-12-03 | 1 | Esteira publicada; Sprint 1 criada no GitHub; a história "decisões D1–D11" virou 11 pedidos de resposta; "Revisão crítica de gameplay" no backlog futuro (#34) | Publicação da esteira (#1) |
| 2026-12-01 | 1 | Roadmap criado; MVP em 3 marcos + preparação | Propostas P0 e escopo v1.0 |
