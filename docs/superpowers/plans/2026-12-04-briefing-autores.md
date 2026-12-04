# Briefing identifica o autor de cada commit (#19) · Plano

> Escopo reduzido pelo Arthur na issue (2026-12-04). O Arthur pediu para avançar sem perguntas ("pode avançar sem me perguntar"): as escolhas abaixo marcadas com [decisão do construtor] são minhas e ficam abertas à correção na homologação.

**Goal:** o briefing mostra "John" nos commits feitos pelo Claude na nuvem com `Feito-por: John` em qualquer lugar da mensagem, e "Arthur" nos merges feitos pelo site do GitHub ("Arthur de Castro").

**Spec:** comentário do Arthur na issue #19 e a regra do painel em `tools/esteira/regras.py` (`_TRAILER_JOHN`: linha que começa com `Feito-por:`, em qualquer posição, sem diferenciar maiúsculas).

## Global Constraints

- TDD: teste visto falhando antes do código. Suíte: `python -W error::SyntaxWarning -m unittest discover -s tests -t .`
- Biblioteca padrão; português simples nas mensagens.
- O briefing nunca quebra a sessão: função nova não levanta exceção com entrada estranha.
- Uma história = um PR.

## Review Focus

- `Feito-por: Maria` (nome fora da equipe) → vale o autor do git, não "não identificado" à toa.
- Duas linhas `Feito-por` → vale a primeira que casa com alguém da equipe.
- "feito-por" no meio de uma frase (não no começo da linha) → ignorado.
- Mensagem com quebras de linha do Windows (`\r\n`) e espaços sobrando → reconhece do mesmo jeito.
- Commits do `github-actions[bot]` continuam "não identificado": fora do escopo desta história (vira proposta de issue).

---

## Task 1 · Autor pelo `Feito-por` em qualquer posição

**Arquivos:** `.claude/hooks/briefing.py`; teste novo `tests/esteira/test_briefing_autores.py` (carrega o gancho como `tests/esteira/test_briefing_fetch.py` faz).

**Interface:** `autor_do_commit(nome: str, email: str, mensagem: str) -> str | None` em `briefing.py`. Procura na mensagem inteira as linhas `^\s*feito-por:\s*<nome>` (sem diferenciar maiúsculas, multilinha); devolve a primeira pessoa da equipe que casar por `pessoa_por(nome=...)`; sem nenhuma, devolve `pessoa_por(nome=nome, email=email)`.

`commits_desde` passa a pedir `%B` (mensagem inteira) no lugar de `%(trailers:key=Feito-por,...)` e usa `autor_do_commit`. O `%B` fica por último no formato, porque tem quebras de linha [decisão do construtor].

**Testes** (equipe fixa por `mock.patch.object(modulo, 'equipe')`, sem ler o arquivo real):

- mensagem do commit 55554c7 (`Feito-por: John`, linha em branco, `Co-Authored-By: ...`), autor git `Claude` → `John`
- `Feito-por: John` como última linha, autor git `Claude` → `John`
- sem `Feito-por`, autor git `ravin` → `Arthur`
- `Feito-por: Maria`, autor git `ravin` → `Arthur`
- `Feito-por: Maria` e depois `Feito-por: John`, autor git `Claude` → `John`
- "isto foi feito-por: John" no meio da linha, autor git `Claude` → `None`
- `feito-por:   john  \r\n` → `John`
- sem `Feito-por`, autor git `Claude` → `None`

## Task 2 · "Arthur de Castro" é o Arthur

**Arquivos:** `.claude/briefing.json` (acrescenta `"Arthur de Castro"` em `nomes_git` do Arthur); teste no mesmo arquivo da Task 1.

**Teste:** com a equipe **real** do `.claude/briefing.json`, `pessoa_por(nome='Arthur de Castro')` → `Arthur`; e `pessoa_por(nome='github-actions[bot]')` → `None`.

## Task 3 · Conferir no repositório real

`python .claude/hooks/briefing.py --texto --desde 2026-12-01`: nenhum grupo "não identificado (Claude)" para commits com `Feito-por`, nenhum "não identificado (Arthur de Castro)". Registrar a saída no PR.
