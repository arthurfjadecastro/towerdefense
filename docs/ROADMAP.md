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

## Sprint atual

<!-- O briefing lê esta seção. Mantenha o formato "- Campo: valor". -->

- Sprint: 1
- Datas: 2026-12-01 a 2026-12-07
- Marco: 0 · Preparação
- Objetivo: decisões do escopo confirmadas e um link de teste abrindo no celular
- Milestone no GitHub: Sprint 1
- Etapa: execução
- Bloqueios conhecidos: decisões D1–D8 aguardam o John (D9, D10 e D11 decididas em 2026-12-04: 5 a 7 s para matar no caso base, 2,5D e Godot 4.7.2 + Compatibility; a tela inicial e a tabela de status estão destravadas)

### Itens da Sprint 1

Estrutura documentada aqui; as issues só são criadas na publicação, com o "ok" do Arthur. As tarefas de cada história são criadas no refinamento, quando a história for trabalhada.

| Nível | Título | Prioridade | Tamanho | Responsável |
|---|---|---|---|---|
| Épico | Preparação do Marco 1 | P0 | — | Arthur |
| História | Como jogador, quero abrir o jogo pelo link no celular para testar cada versão (projeto Godot, tela inicial com versão, export web, GitHub Pages). **Depende das decisões D10 e D11** | P0 | M | Arthur |
| História | Como gestores, queremos as decisões D1–D11 do escopo confirmadas para começar o Marco 1 sem retrabalho (D10: 2D, 2,5D ou 3D; D11: versão do Godot e renderizador, decididas por Arthur e John juntos) | P0 | M | John e Arthur |
| História | Como gestores, queremos saber quem fez cada commit para o briefing ser confiável | P1 | P | Arthur e John |
| História | Como jogador, quero ver as 3 rotas da praia sem rolar a tela e tocar nas tropas com o dedo (greybox) | P1 | M | Arthur |
| História | Como gestores, queremos as metas de tempo para matar e a tabela de status v0 | P1 | M | John |
| História | Como gestores, queremos o roteiro do teste do núcleo | P2 | P | John |
| Hipóteses | H-01 a H-15 das Propostas P0, uma issue `hipotese` cada | — | — | — |

Etapas de uma sprint, nesta ordem: **planejamento → execução → revisão → fechada**.

---

## Próximas sprints (horizonte, não compromisso)

| Horizonte | O que | Gatilho para começar |
|---|---|---|
| Próxima | Simulação do combate com testes (P0-07); as 10 ondas (P0-03) | Tabela de status v0 pronta |
| Depois | Interface mínima (P0-06); Marco 1 jogável | Simulação passando nos testes |
| Depois | Teste do Marco 1 | Marco 1 jogável no link |
| Mais adiante | Marcos 2 e 3 | Veredito do teste do Marco 1 |

Datas só existem para a sprint atual. As demais ganham data quando entram como sprint.

### Backlog a criar na publicação

Itens pedidos antes de a esteira estar no GitHub. Na publicação, cada um vira uma issue `futuro` com o texto original no corpo; depois disso, esta lista é apagada (o GitHub passa a ser a fonte).

| Data | Quem pediu | Texto original | Natureza | Observação |
|---|---|---|---|---|
| 2026-12-01 | Arthur | "deixar em backlog para discutir com john sobre: Revisão crítica de gameplay" | `definicao` | Discutir com o John; escopo a definir na conversa |
| 2026-12-02 | Arthur | "deixar pendente de definição arthur e john definirem se vai ser 2d, 2,5D ou 3d para termos a resposta em como avançar aqui no godot" | `definicao` + `decisao`, P0 | Decisão D10 do escopo; bloqueia a história da tela inicial. Entra na Sprint 1 (não em `futuro`); será criada como **pedido** (`pedir`): quem responde Arthur e John, regra `todos`, destrava a história da tela inicial |
| 2026-12-02 | Arthur | "antes vamos precisar decidir qual godot usar né, então fica pendente de arthur e john para avançarmos" | `definicao` + `decisao`, P0 | Decisão D11 do escopo (versão do Godot e renderizador); bloqueia a história da tela inicial. Entra na Sprint 1; será criada como **pedido** (`pedir`): quem responde Arthur e John, regra `todos`, destrava a história da tela inicial |

Na publicação, a história "decisões D1–D11" vira **um pedido por decisão** (`pedir`): D10 e D11 com Arthur e John; D1–D9 com John e Arthur, conforme o escopo de cada uma.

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
| 2026-12-01 | 1 | Roadmap criado; MVP em 3 marcos + preparação | Propostas P0 e escopo v1.0 |
