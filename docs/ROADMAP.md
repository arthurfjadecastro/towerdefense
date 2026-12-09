# Roadmap · Tower Defense Tactics

Este arquivo diz **para onde vamos e em que ordem**. O dia a dia (quem faz o quê, o que está aberto) fica nas issues do GitHub. O briefing diário junta os dois.

| Fonte | Responde | Onde |
|---|---|---|
| Este arquivo | Marcos, sprint atual, objetivo, o que vem depois, ajustes feitos | `docs/ROADMAP.md` |
| Escopo do MVP | O que entra e o que fica fora | [`docs/MVP_ESCOPO.md`](MVP_ESCOPO.md) |
| Issues + milestone | Tarefas, responsável, status, links | GitHub → Issues (milestone = sprint) |
| GDD | Regras do jogo | `GGD oficial/` |
| Tutorial da esteira | Como trabalhar: comandos, etiquetas, roteiros, primeiros passos | [`docs/TUTORIAL.md`](TUTORIAL.md) |

---

## Marcos do MVP

| Marco | Objetivo | Sai quando | Status |
|---|---|---|---|
| 0 · Preparação | Decisões confirmadas, projeto Godot, link de teste no celular | Link abre no celular de vocês dois | **Em andamento** |
| 1 · Núcleo | Combate, economia, torre e produção de tropas jogáveis | Teste do Marco 1 feito e registrado | Planejado |
| 2 · Eras | Eras e evoluções; Ouro vira disputa | Teste do Marco 2 feito | Planejado |
| 3 · MVP completo | Herói, Favor, tutorial | Teste completo do GDD §2.5 com veredito | Planejado |

---

## Marco atual

<!-- A esteira lê esta seção. Mantenha o formato "- Campo: valor". -->

- Marco: 1 · Núcleo
- Etiqueta: marco-1
- Objetivo: combate, economia, torre e produção de tropas jogáveis, ajustados até o núcleo ficar bom de jogar
- Sai quando: o Arthur e o John disserem que os ajustes do núcleo se esgotaram e o teste do Marco 1 tiver veredito

---

## Próximas sprints (horizonte, não compromisso)

| Horizonte | O que | Gatilho para começar |
|---|---|---|
| Próxima | Simulação do combate com testes (P0-07); as 10 ondas (P0-03) | Tabela de status v0 pronta |
| Depois | Interface mínima (P0-06); Marco 1 jogável | Simulação passando nos testes |
| Depois | Teste do Marco 1 | Marco 1 jogável no link |
| Mais adiante | Marcos 2 e 3 | Veredito do teste do Marco 1 |

Datas só existem para a sprint atual. As demais ganham data quando entram como sprint.

---

## Como o roadmap se adapta

O roadmap muda por evidência, não por calendário. Três momentos mexem nele:

### 1. Todo dia, no briefing (só aponta, não muda)

O briefing compara o andamento com o tempo e avisa quando:

- passou da metade da sprint e menos de um terço dos itens fechou;
- um item está `bloqueado` há mais de 2 dias;
- uma decisão pendente trava um item da sprint;
- o link de teste está quebrado (último build falhou).

Quem decide o ajuste são vocês.

### 2. Quando chega uma ideia ou mudança no meio da sprint

| Situação | Para onde vai |
|---|---|
| Não tem a ver com o marco atual | Issue com label `futuro`, sem milestone. Não entra na sprint |
| Corrige algo que está sendo feito agora e é pequeno | Entra na sprint, registrado no item afetado |
| Muda o objetivo do marco | Para tudo e decide junto: replanejar ou adiar |
| Tem dúvida real se funciona | Vira hipótese a testar (label `hipotese`) |

### 3. No fechamento da sprint (`/fechar-sprint`)

1. Fecha o milestone; o que ficou aberto volta para o backlog ou vai para a próxima sprint, com o motivo.
2. Registra o que se aprendeu (testes, surpresas).
3. Revê o horizonte acima: muda a ordem se a evidência pedir.
4. Abre a próxima sprint: objetivo, itens e milestone.
5. Acrescenta uma linha no histórico abaixo.

**Regra dos testes de marco:** se um teste derruba uma hipótese principal (H-01 a H-03), o próximo marco **não começa**. A próxima sprint volta ao núcleo.

---

## Histórico de ajustes

| Data | Sprint | O que mudou | Por quê |
|---|---|---|---|
| 2026-12-03 | 1 | Esteira publicada; Sprint 1 criada no GitHub; a história "decisões D1–D11" virou 11 pedidos de resposta; "Revisão crítica de gameplay" no backlog futuro (#34) | Publicação da esteira (#1) |
| 2026-12-01 | 1 | Roadmap criado; MVP em 3 marcos + preparação | Propostas P0 e escopo v1.0 |
