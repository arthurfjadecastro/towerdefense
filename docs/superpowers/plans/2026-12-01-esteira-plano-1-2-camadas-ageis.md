# Esteira · Plano 1.2: camadas ágeis — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Níveis (épico → história → tarefa), prioridade (P0–P3), tamanho (P/M/G), validação contínua, rastreabilidade e métricas com melhoria contínua, operáveis pelo chat no PC e no celular.

**Architecture:** Regras puras novas em `tools/esteira/regras.py`; escrita em `acoes.py` (`refinar`); dois módulos novos de leitura (`rastreio.py`, `metricas.py`); painel e homologação ajustados; CLI e skills novos; configuração e documentos atualizados.

**Tech Stack:** Python 3.10+ (biblioteca padrão), `unittest`, `gh api` REST (inclui sub-issues), skills do Claude Code.

**Spec:** `docs/superpowers/specs/2026-12-01-camadas-ageis-design.md` (estende `docs/superpowers/specs/2026-12-01-esteira-design.md`).

## Global Constraints

- Tudo do Plano 1 continua valendo (REST apenas; leitura nunca quebra; escrita com mensagem legível e código 1; textos em português simples; nada escrito no GitHub real; sem push).
- Labels exatos: nível `epico`, `historia`, `tarefa`; prioridade `P0`, `P1`, `P2`, `P3`; tamanho `tam-P`, `tam-M`, `tam-G`; natureza nova `processo`.
- Peso de tamanho para velocidade: `tam-P`=1, `tam-M`=2, `tam-G`=3.
- Ordem de prioridade: P0, P1, P2, P3, sem prioridade; empate pelo número da issue.
- Sub-issues: `POST repos/{repo}/issues/{pai}/sub_issues` com `{"sub_issue_id": <id numérico da issue>, "replace_parent": true}`; listar com `GET repos/{repo}/issues/{n}/sub_issues?per_page=100`.
- Ligação de hipótese no corpo: linha `Hipótese: #<n>`. Bug relacionado: linha `Relacionada: #<n>`.
- `TD_AGENTE=1` recusa `refinar` (além de `aprovar` e `homologar`).
- Suíte: `python -W error::SyntaxWarning -m unittest discover -s tests -t . -v` (161 testes passam hoje).

## Review Focus

1. **PR que cita duas histórias:** `questionario` e `homologar` recusam com "um PR, uma história", sem escrever. Teste na Task 3.
2. **Varredura de pais estoura o prazo de leitura:** o painel mostra "validação incompleta (GitHub lento)" e o resto do menu, sem exceção. Teste na Task 4.
3. **`refinar` com pai de nível errado ou não refinado:** recusa sem escrever nada. Teste na Task 2.
4. **Métricas sem dados** (sprint vazia, primeira sprint, sem bugs relacionados): cada métrica mostra "sem dados" em vez de dividir por zero. Teste na Task 6.
5. **Hipótese inexistente** em `--hipotese`: recusa sem escrever. Teste na Task 2.

---

## Estrutura de arquivos

| Arquivo | Mudança |
|---|---|
| `tools/esteira/regras.py` | Conjuntos novos, leitura de nível/prioridade/tamanho, ordenação, validações estruturais |
| `tools/esteira/acoes.py` | `refinar`; `criar_issue` com `processo` e `relacionada` |
| `tools/esteira/homologacao.py` / `cli.py` | Escolha da história entre os `Closes` |
| `tools/esteira/painel.py` | Escopo de issues abertas, mapa de pais, alertas, ordenação, linha P0 |
| `tools/esteira/rastreio.py` (novo) | `rastrear` |
| `tools/esteira/metricas.py` (novo) | `calcular`, `formatar` |
| `tools/esteira/configurar.py` | Labels novos |
| `.claude/skills/{refinar,rastrear}/SKILL.md` (novos); `novo`, `fechar-sprint`, `menu`, `pendencias`, `ajuda` | Ajustes |
| `docs/TUTORIAL.md`, `CLAUDE.md`, `docs/ROADMAP.md` | Documentação e estrutura da Sprint 1 |

---

### Task 1: Regras das camadas

**Files:** Modify `tools/esteira/regras.py`; Test `tests/esteira/test_regras.py`

**Interfaces — Produces:**
- `LABELS_NIVEL`, `LABELS_PRIORIDADE`, `LABELS_TAMANHO` (frozensets) e `'processo'` em `LABELS_TIPO`; `label_valido` aceita todos (nenhum novo é restrito).
- `nivel_de(issue: dict) -> str | None`, `prioridade_de(issue) -> str | None`, `tamanho_de(issue) -> str | None` (None se ausente; se houver mais de um, devolve None e o problema aparece em `problemas_estruturais`).
- `chave_prioridade(issue) -> tuple[int, int]` (P0=0 … P3=3, sem prioridade=4; depois o número).
- `refinada(issue) -> bool`: aberta e sem `entrada`/`futuro`.
- `@dataclass(frozen=True) Problema(numero: int, texto: str, leve: bool)`.
- `problemas_estruturais(issues: list[dict], pais: dict[int, int | None]) -> list[Problema]`: regras da seção 7 do spec ("História sem épico" é `leve=True`; as demais `leve=False`; P0 sem responsável vale só para refinadas).
- `validar_refino(nivel, prioridade, tamanho, nivel_do_pai: str | None, tem_pai: bool) -> str | None` (mensagem de recusa ou None): tarefa sem pai; pai de nível errado (tarefa→história, história→épico, épico sem pai); pai sem nível ("Refine o #<pai> primeiro (ele ainda não tem nível)" — o número entra no CLI); tamanho fora de história; história sem tamanho.

- [ ] **Step 1: Testes** de cada função, incluindo: dois níveis → `problemas_estruturais` acusa; tarefa sem pai; história sem épico é leve; P0 sem responsável; ordem P0<P1<P3<sem prioridade.
- [ ] **Step 2: Rodar e ver falhar. Step 3: Implementar. Step 4: Rodar a suíte** → PASS.
- [ ] **Step 5: Commit** `"Regras de nível, prioridade e tamanho"`.

---

### Task 2: Refinar

**Files:** Modify `tools/esteira/acoes.py`, `tools/esteira/cli.py`; Create `.claude/skills/refinar/SKILL.md`; Modify `.claude/skills/novo/SKILL.md`; Test `tests/esteira/test_acoes.py`, `tests/esteira/test_cli.py`

**Interfaces:**
- Consumes: Task 1.
- Produces: `refinar(gh, numero: int, nivel: str, prioridade: str, tamanho: str | None, pai: int | None, hipotese: str | None, ambiente=None) -> list[str]`:
  - `TD_AGENTE=1` → recusa sem chamadas.
  - Lê a issue e, se houver, o pai (`GET repos/{repo}/issues/{pai}`); com `hipotese` (`H-xx`), procura issue com label `hipotese` e título começando por `H-xx` (`GET repos/{repo}/issues?labels=hipotese&state=all&per_page=100`); inexistente → recusa.
  - `validar_refino` → recusa com a mensagem, sem escrever.
  - Escreve: remove `entrada`/`futuro` (404 tolerado) e níveis, prioridades e tamanhos conflitantes; aplica `refinando`, nível, prioridade e tamanho; liga ao pai (`POST .../issues/{pai}/sub_issues` com `sub_issue_id` = `id` da issue, `replace_parent: true`); com hipótese, acrescenta `Hipótese: #<n>` ao corpo (`PATCH repos/{repo}/issues/{n}` com `body`) se ainda não houver.
  - Devolve as ações em português; falha no meio → `RegistroParcial` (mesmo padrão da homologação).
- `criar_issue(..., relacionada: int | None = None)`: acrescenta `Relacionada: #<n>` ao corpo; `tipo` aceita `processo`.
- CLI: `refinar --issue N --nivel X --prioridade X [--tamanho P|M|G] [--pai M] [--hipotese H-xx]`; `novo` ganha `--relacionada N`.
- Skill `refinar` (gatilhos "refinar", "refinar o #N", "detalhar"): pergunta nível, prioridade (explicando P0–P3 em uma linha), tamanho (se história), pai e hipótese; para história, a frase "Como jogador, quero… para…" e os critérios de aceite (grava no corpo antes, via `gh api -X PATCH`, só com confirmação); mostra o resumo, confirma, roda o CLI. Skill `novo`: para bug, pergunta "Afeta alguma história já entregue? (#n)" → `--relacionada`.

- [ ] **Step 1: Testes**: `test_refinar_aplica_labels_e_pai`, `test_refinar_tarefa_sem_pai_recusa`, `test_refinar_pai_nivel_errado_recusa`, `test_refinar_pai_sem_nivel_recusa`, `test_refinar_hipotese_inexistente_recusa`, `test_refinar_hipotese_grava_linha`, `test_refinar_agente_recusa`, `test_refinar_troca_prioridade_remove_antiga`, `test_novo_relacionada`, e CLI equivalentes (recusas sem escrita).
- [ ] **Step 2–4:** falhar, implementar, passar a suíte.
- [ ] **Step 5: Commit** `"Refinar: nível, prioridade, tamanho e pai"`.

---

### Task 3: Homologação escolhe a história do PR

**Files:** Modify `tools/esteira/cli.py` (`_issue_do_pr` e chamadores); Test `tests/esteira/test_cli.py`

**Interfaces:** `issues_citadas(corpo: str) -> list[int]` (todas as `Closes/Fixes/Resolve #n`, sem repetição, na ordem); `historia_do_pr(gh, pr) -> int | None`: entre as citadas, a de label `historia`; nenhuma → a primeira citada; duas ou mais → `ValueError("Um PR, uma história: este PR cita as histórias #a e #b.")`. `questionario` e `homologar` mostram essa mensagem e saem com 1, sem escrever.

- [ ] **Step 1: Testes**: história fora da primeira posição é a escolhida; sem história → primeira; duas histórias → recusa sem escrita.
- [ ] **Step 2–4. Step 5: Commit** `"Homologação usa a história do PR"`.

---

### Task 4: Painel com prioridade e validação

**Files:** Modify `tools/esteira/painel.py`, `tools/esteira/cli.py` (`pendencias`); Modify `.claude/skills/{menu,pendencias}/SKILL.md`; Test `tests/esteira/test_painel.py`, `tests/esteira/test_cli.py`

**Interfaces:**
- Consumes: Task 1; `issues_citadas` (Task 3).
- `Painel` ganha `abertas: list[dict]`, `pais: dict[int, int | None]`, `problemas: list[Problema]`, `validacao_completa: bool`.
- `coletar`: lê `issues?state=open&per_page=100` (uma chamada; filtra PRs); monta `pais` de cima para baixo (`sub_issues` de cada épico e história abertos) respeitando o prazo — se acabar, `validacao_completa=False`; calcula `problemas`.
- Alertas por pessoa (spec §13.5): Arthur vê todos; John vê os de issues criadas por ele (`user.login`) ou atribuídas a ele; P0 sem responsável para os dois. Problemas `leve` só no `pendencias`.
- `esperando`: ordenado por `chave_prioridade` (itens de PR herdam a prioridade da história citada); alertas primeiro.
- `renderizar`: linha `P0 ABERTOS  <n>: <títulos curtos>` quando houver; linha "Validação incompleta (GitHub lento)" quando `validacao_completa` for falso.

- [ ] **Step 1: Testes**: ordem por prioridade; alerta de tarefa sem pai; alerta para o John só nos itens dele; linha P0; prazo esgotado na varredura de pais → aviso e menu sem exceção; issues sem milestone entram na validação.
- [ ] **Step 2–4. Step 5: Commit** `"Painel ordenado por prioridade e com validação estrutural"`.

---

### Task 5: Rastrear

**Files:** Create `tools/esteira/rastreio.py`, `.claude/skills/rastrear/SKILL.md`; Modify `tools/esteira/cli.py`; Test `tests/esteira/test_rastreio.py`

**Interfaces:** `rastrear(gh, numero: int) -> str` (nunca lança; em erro do GitHub devolve texto com o aviso): sobe até o épico (procurando o item nas `sub_issues` dos épicos e histórias abertos e fechados do repositório, com `per_page=100`), desce mostrando histórias e tarefas com estado, prioridade e tamanho; para cada história, os PRs que a citam (`pulls?state=all&per_page=100`, `issues_citadas`), com estado dos testes (`suite_verde` do head) e a última homologação por pessoa (versão `sha7`); no topo, a hipótese do corpo (`Hipótese: #n` → `Hipótese H-xx · #n <título>`). Formato de árvore da seção 9 do spec. CLI `rastrear --issue N`; skill com gatilhos "rastrear", "de onde veio", "o que liga o #N".

- [ ] **Step 1: Testes** com FakeGitHub: a partir de uma tarefa, de uma história e de um épico, a saída contém hipótese, épico, história, tarefas, PR, testes e homologação; item solto (sem pai) mostra só ele.
- [ ] **Step 2–4. Step 5: Commit** `"Rastrear do porquê até a prova"`.

---

### Task 6: Métricas e melhoria contínua

**Files:** Create `tools/esteira/metricas.py`; Modify `tools/esteira/cli.py`, `.claude/skills/fechar-sprint/SKILL.md`; Test `tests/esteira/test_metricas.py`

**Interfaces:**
- `@dataclass Metricas(sprint: str, historias_fechadas: int | None, pontos: int | None, fluxo_mediano_horas: float | None, homologacao_primeira: float | None, bugs_escapados: int | None, build_verde: float | None)` (None = sem dados).
- `calcular(gh, sprint: str) -> Metricas` com as definições do spec §10 e §13.6.
- `formatar(atual: Metricas, anterior: Metricas | None) -> str`: uma linha por métrica, com a comparação ("↑", "↓", "=") ou "primeira sprint, sem comparação"; "sem dados" quando None.
- CLI `metricas --sprint "Sprint N" [--anterior "Sprint N-1"]`.
- Skill `fechar-sprint`: nova ordem (spec §13.8): métricas → retrospectiva ("o que atrapalhou o processo?") → cria o próximo milestone → registra cada resposta como `novo --tipo processo` → atribui a escolhida ao novo milestone com P1 → ROADMAP; sem melhoria escolhida → registra o motivo e segue.

- [ ] **Step 1: Testes**: cada métrica com dados de exemplo; sprint vazia → todas "sem dados"; primeira sprint; bug com `Relacionada:` para história fechada conta, para aberta não; PR com `refazer` não conta na homologação de primeira; PR com algum `testes` falho não conta em build verde.
- [ ] **Step 2–4. Step 5: Commit** `"Métricas da sprint e retrospectiva com melhoria de processo"`.

---

### Task 7: Configuração, tutorial e estrutura da Sprint 1

**Files:** Modify `tools/esteira/configurar.py`, `docs/TUTORIAL.md`, `CLAUDE.md`, `docs/ROADMAP.md`, `.claude/skills/ajuda/SKILL.md`, `tools/esteira/cli.py` (âncora nova na `ajuda`); Test `tests/esteira/test_configurar.py`, `tests/esteira/test_cli.py`

**Interfaces:** `configurar` cria os labels novos; teste de âncoras inclui `#niveis-e-prioridades`.

Conteúdo fixo da Sprint 1 a gravar no `docs/ROADMAP.md` (seção "Itens da Sprint 1", substituindo a tabela atual) e a criar **só na publicação, com o "ok" do Arthur**:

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

As tarefas de cada história são criadas no refinamento, quando a história for trabalhada.

- [ ] **Step 1: Testes** (configurar com labels novos; âncora nova) → falhar.
- [ ] **Step 2: Implementar** e escrever: seção "Níveis e prioridades" no tutorial (o que é cada nível, P0–P3, tamanhos, "uma história = um PR", como refinar, rastrear e ver métricas); roteiros "tive uma ideia" e "fim da sprint" atualizados; `CLAUDE.md` com `refinar`, `rastrear`, `metricas`; ROADMAP com a tabela acima.
- [ ] **Step 3: Rodar a suíte** → PASS.
- [ ] **Step 4: Commit** `"Configuração, tutorial e Sprint 1 com camadas ágeis"`.
