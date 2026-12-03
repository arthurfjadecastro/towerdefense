# Esteira · Plano 1.3: pedidos de resposta e Scrum Master — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Pedidos de resposta reutilizáveis (quem precisa responder, mensagem pronta, registro, destrave do roadmap) e o papel de Scrum Master na conversa diária.

**Architecture:** Módulo novo `tools/esteira/pedidos.py` (regras puras de pedido, resposta e estado, no mesmo padrão de `homologacao.py`); escritas em `acoes.py`; painel lê pedidos e dependências; skills `pedir`, `responder`, `scrum-master`; documentação.

**Tech Stack:** Python 3.10+ (biblioteca padrão), `unittest`, `gh api` REST.

**Spec:** `docs/superpowers/specs/2026-12-02-pedidos-e-scrum-master-design.md` (respostas ao revisor na §10).

## Global Constraints

- Tudo dos Planos 1, 1.1 e 1.2 continua valendo (REST; leitura nunca quebra; escrita com mensagem legível e código 1; português simples; sem escrita no GitHub real; sem push).
- Label do pedido: `decisao` (existente). Labels novos: `decidido`.
- Marcadores: `<!-- esteira:resposta:v1 -->` e `<!-- esteira:decisao:v1 -->` (JSON numa linha `<!--json:...-->`, com `<` e `>` escapados como em `homologacao.formatar_comentario`).
- Seções do corpo, exatamente: `## Pergunta`, `## Opções` (itens `- A: texto`), `## Recomendação`, `## Quem responde` (itens `- Arthur` / `- John`), `## Regra` (`todos` ou `qualquer um`), `## Destrava` (opcional, `#n, #m`).
- Linha de dependência nas histórias: `Depende de: #n` (vírgula para várias).
- `TD_AGENTE=1` recusa `pedir`? **Não** (o agente pode pedir); recusa `responder` e `registrar-decisao`.
- TDD obrigatório: teste escrito e visto falhando **antes** do código, com a saída no relatório.
- Suíte: `python -W error::SyntaxWarning -m unittest discover -s tests -t . -v` (265 testes passam hoje).

## Review Focus

1. **Resposta registrada pela conta de outra pessoa** (Arthur no PC tenta responder como John): recusa sem escrever. Teste na Task 2.
2. **Pedido editado depois das respostas** (opção removida, lista de quem responde alterada): estado recalculado; resposta com letra inexistente ignorada com aviso. Teste na Task 1.
3. **Registro repetido** (dois `registrar-decisao`): o segundo recusa sem escrever. Teste na Task 2.
4. **História que depende de pedido aberto autorizada mesmo assim:** alerta no menu. Teste na Task 3.
5. **Issue `decisao` antiga, sem as seções:** continua com o comportamento antigo do painel, sem aparecer duas vezes. Teste na Task 3.

---

### Task 1: Pedidos — regras puras

**Files:** Create `tools/esteira/pedidos.py`, `tests/esteira/test_pedidos.py`

**Interfaces — Produces:**
- `@dataclass(frozen=True) Pedido(numero: int, titulo: str, pergunta: str, opcoes: dict[str, str], recomendacao: str, quem: tuple[str, ...], regra: str, destrava: tuple[int, ...], codigo: str | None)`; `ler_pedido(issue: dict) -> Pedido | None` (None se faltar Pergunta, Opções ou Quem responde; `codigo` por `\bD(\d+)\b` no título → `"D10"`).
- `@dataclass(frozen=True) Resposta(pessoa: str, autor_login: str, opcao: str, comentario: str, quando: str)`; `formatar_resposta(r) -> str`; `ler_respostas(comentarios) -> list[Resposta]` (identidade como `ler_homologacoes`: login conhecido prevalece; desconhecido → declarado).
- `ESTADOS = ('aguardando', 'em conflito', 'pronto para registrar', 'decidido')`; `estado(pedido: Pedido, respostas: list[Resposta], fechado: bool, registrado: bool) -> tuple[str, str | None, list[str]]` → (estado, opção escolhida ou None, avisos). Regras da spec §5 e §10 (linhas 4, 6, 10): última resposta por pessoa (`regras.ultimas_por_pessoa` ou equivalente local se o tipo não servir — sem duplicar lógica), só pessoas listadas contam, letra inexistente ignorada com aviso, "qualquer um" → resposta mais recente entre listados.
- `dependencias(corpo: str) -> list[int]` (linhas `Depende de:`).
- `formatar_registro(pedido, opcao, respostas, quem_registrou: str, quando: str) -> str` (marcador de decisão + JSON + texto legível).

- [ ] Testes (RED primeiro): parsing completo e incompleto; código D10; identidade; última resposta vale; pessoa fora da lista não conta; letra inexistente; todos iguais → pronto; diferentes → conflito; qualquer um → mais recente; fechado+registrado → decidido; reaberto → calculado; `dependencias` com várias.
- [ ] Implementar; suíte verde; commit `"Regras de pedidos de resposta"`.

### Task 2: Pedir, responder e registrar

**Files:** Modify `tools/esteira/acoes.py`, `tools/esteira/cli.py`; Create `.claude/skills/pedir/SKILL.md`, `.claude/skills/responder/SKILL.md`; Test `tests/esteira/test_acoes.py`, `tests/esteira/test_cli.py`

**Interfaces:**
- `pedir(gh, titulo, pergunta, opcoes: dict, recomendacao, quem: list[str], regra, destrava: list[int], prioridade: str, autor: str) -> dict` — cria a issue (`decisao` + prioridade) com o corpo da spec §3; em cada história de `destrava`, acrescenta `Depende de: #n` ao corpo se ainda não houver. Falha no meio → `RegistroParcial`.
- `responder(gh, numero, pessoa, opcao, comentario, ambiente=None) -> list[str]` — recusa: `TD_AGENTE`; issue não é pedido; pessoa fora de "Quem responde"; letra inexistente; pedido fechado; conta atual conhecida ≠ pessoa. Escreve o comentário de resposta.
- `registrar_decisao(gh, numero, pessoa, ambiente=None) -> list[str]` — recusa: `TD_AGENTE`; estado ≠ "pronto para registrar"; já registrada; pessoa fora da lista. Passos da spec §6 1–3, retomável (não repete comentário "Decisão #n registrada" já existente).
- CLI: `pedir --titulo --pergunta --opcao A="..." (repetível) --recomendacao --quem Arthur --quem John --regra todos --destrava 12 --prioridade P0 --autor X`; `responder --pedido N --pessoa X --opcao A [--comentario ...]`; `registrar-decisao --pedido N --pessoa X`; `pedidos --pessoa X` (leitura: pedidos desta pessoa com a mensagem completa).
- Skills: `pedir` (gatilhos "preciso que o John decida", "pedir decisão", "pergunta para os dois"); `responder` (gatilhos "responder", "minha resposta é", "responder a D10") — mostra a mensagem completa, pergunta a opção, confirma, roda o CLI; se o pedido ficar pronto, propõe registrar.

- [ ] Testes (RED primeiro), incluindo Review Focus 1 e 3 e o destrave idempotente.
- [ ] Implementar; suíte verde; commit `"Pedir, responder e registrar decisões"`.

### Task 3: Painel com pedidos e dependências

**Files:** Modify `tools/esteira/painel.py`, `tools/esteira/cli.py` (`pendencias`); Modify `.claude/skills/menu/SKILL.md`, `.claude/skills/pendencias/SKILL.md`; Test `tests/esteira/test_painel.py`

**Interfaces:** `coletar` faz uma chamada `issues?labels=decisao&state=open&per_page=100` e, para os pedidos (issues com as seções), lê os comentários; `Painel` ganha `pedidos: list[tuple[Pedido, str, str | None]]` (pedido, estado, opção). `esperando(p)`: para a pessoa, uma linha por pedido que ela ainda precisa responder ("D10 · 2D, 2,5D ou 3D? · recomendação: …"), e "Pronto para registrar: #n" para quem está na lista; "em conflito" para os dois. Issues `decisao` sem seções seguem a heurística antiga, sem duplicar. Dependências: histórias abertas com `Depende de: #n` cujo #n está na lista de abertas → "bloqueada por #n" e não oferecidas para autorização; com `pronto-para-agente` → alerta. Pedido aberto sem resposta nova há mais de 2 dias → alerta "parado".

- [ ] Testes (RED primeiro), incluindo Review Focus 4 e 5; limite do menu respeitado com vários pedidos.
- [ ] Implementar; suíte verde; smoke do gancho (`--texto`, `--hook`); commit `"Painel com pedidos de resposta e dependências"`.

### Task 4: Scrum Master e documentação

**Files:** Modify `CLAUDE.md`, `docs/TUTORIAL.md`, `docs/ROADMAP.md`, `tools/esteira/cli.py` (âncora nova na `ajuda`), `tools/esteira/configurar.py` (label `decidido`); Create `.claude/skills/scrum-master/SKILL.md`; Modify `.claude/skills/menu/SKILL.md`; Test `tests/esteira/test_cli.py`, `tests/esteira/test_configurar.py`

- `CLAUDE.md`: seção curta "Scrum Master" (papel e limites da spec §8) e os comandos novos.
- Skill `scrum-master`: roteiro do daily (spec §8), facilitação de pedidos (propor `pedir` quando surge dúvida de stakeholder; propor registro quando pronto; mostrar conflito sem escolher), tom, sempre termina com pergunta de ação. A skill `menu` passa a seguir esse roteiro.
- Tutorial: seção "Pedidos de resposta" (âncora `#pedidos-de-resposta`) e roteiro "Uma decisão a dois"; comandos novos na tabela.
- ROADMAP, "Backlog a criar na publicação": as linhas de D10 e D11 passam a dizer que serão criadas como **pedidos** (`pedir`, quem responde Arthur e John, regra todos, destrava a história da tela inicial); a história "decisões D1–D11" vira um pedido por decisão (D1–D9 com John e Arthur conforme o escopo). Não alterar o texto original dos pedidos do Arthur.
- `configurar` cria `decidido`.

- [ ] Testes (RED primeiro): âncora nova; label `decidido`.
- [ ] Implementar; suíte verde; commit `"Scrum Master e documentação dos pedidos"`.
