# Esteira · Plano 1.1: correções antes de publicar — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Fechar três pontos deixados pela revisão final do Plano 1 que afetam o uso desde o primeiro dia: homologação presa à versão testada, remoção segura da aprovação no "não homologo" e "oi" que não trava com rede lenta no PC.

**Architecture:** Mudanças pontuais na biblioteca `tools/esteira/`, no CLI, na skill `homologar` e no gancho `.claude/hooks/briefing.py`. Sem módulos novos.

**Tech Stack:** Python 3.10+ (biblioteca padrão), `unittest`, `gh api` REST.

**Spec:** `docs/superpowers/specs/2026-12-01-esteira-design.md` (seções 5.1, 9 e 17). Origem dos achados: revisão final do Plano 1 (registro de progresso, linhas "Final: parked").

## Global Constraints

- Tudo do Plano 1 continua valendo (`docs/superpowers/plans/2026-12-01-esteira-plano-1-pessoas.md`, seção Global Constraints).
- Suíte: `python -W error::SyntaxWarning -m unittest discover -s tests -t . -v` (147 testes passam hoje).
- Nenhuma escrita no GitHub real; nenhum push.

## Review Focus

1. **PR muda entre o teste e a homologação:** a homologação é recusada sem escrever nada e a pessoa recebe "o PR mudou depois do seu teste". Teste na Task 1.
2. **Falha não-404 ao remover `aprovado-arthur` no "não homologo":** nada fica com aparência de aprovado e a mensagem diz exatamente o que foi feito. Teste na Task 2.
3. **Rede travada no `git fetch` do gancho no Windows:** o gancho não passa do prazo por causa de processo filho segurando a saída. Teste na Task 3.
4. **Skill `homologar` sem o sha:** o CLI recusa `homologar` sem `--sha`. Teste na Task 1.
5. Nenhum outro.

---

### Task 1: Homologação presa à versão testada

**Files:**
- Modify: `tools/esteira/homologacao.py` (`registrar`), `tools/esteira/cli.py` (`questionario`, `homologar`), `.claude/skills/homologar/SKILL.md`
- Test: `tests/esteira/test_homologacao.py`, `tests/esteira/test_cli.py`

**Interfaces:**
- Produces: `registrar(gh, pr, h, origem, ambiente=None, sha_testado: str | None = None) -> list[str]`: se `sha_testado` for dado e diferente do `head.sha` atual do PR, recusa sem escrever nada e devolve `["O PR mudou depois do seu teste (testado: <7>, atual: <7>). Teste a versão nova e homologue de novo."]`. Igual → carimba esse sha (comportamento atual).
- `questionario --pr N` passa a imprimir, antes das perguntas, a linha `Versão em teste: <sha7> (último commit em <data e hora local>)`.
- `homologar` exige `--sha <sha>` (7 a 40 caracteres hexadecimais; compara por prefixo com o head). Sem `--sha` → mensagem "Informe a versão testada (--sha); rode o questionário para ver qual é" e código 1, sem chamadas ao GitHub.

- [ ] **Step 1: Testes**: `test_sha_diferente_recusa_sem_escrever`, `test_sha_igual_registra`, `test_sha_prefixo_aceito`; no CLI: `test_homologar_sem_sha_recusa`, `test_questionario_mostra_versao`.
- [ ] **Step 2: Rodar e ver falhar.**
- [ ] **Step 3: Implementar.** A skill `homologar` mostra a linha "Versão em teste" e pergunta "Você testou essa versão (<sha7>, de <hora>)?" antes do questionário; se a resposta for não, orienta a testar de novo e para. Passa `--sha` ao CLI.
- [ ] **Step 4: Rodar a suíte** → PASS.
- [ ] **Step 5: Commit** `"Homologação presa à versão testada"`.

---

### Task 2: "Não homologo" remove a aprovação primeiro

**Files:**
- Modify: `tools/esteira/homologacao.py` (`registrar`, ramo `nao`), `tools/esteira/cli.py` (mensagem de erro do `homologar`)
- Test: `tests/esteira/test_homologacao.py`, `tests/esteira/test_cli.py`

**Interfaces:**
- Ordem no veredito `nao`: 1) remover `aprovado-arthur`; 2) remover `homologado`; 3) remover `homologacao`; 4) postar o comentário; 5) aplicar `refazer`. Remoção com 404 continua tolerada.
- Erro em qualquer passo: a exceção carrega a lista de ações já feitas; o CLI imprime "Parei no meio. Já foi feito: <ações>. Falhou: <erro>." em vez de "Nada mais foi feito" quando alguma ação já aconteceu.

- [ ] **Step 1: Testes**: `test_nao_remove_aprovacao_antes_de_comentar` (ordem das chamadas em `FakeGitHub.chamadas`), `test_falha_ao_remover_aprovacao_nao_posta_comentario` (DELETE de `aprovado-arthur` com erro não-404 → nenhum POST), `test_cli_mensagem_de_escrita_parcial`.
- [ ] **Step 2: Rodar e ver falhar. Step 3: Implementar. Step 4: Rodar a suíte** → PASS.
- [ ] **Step 5: Commit** `"Não homologo remove a aprovação antes de tudo"`.

---

### Task 3: "Oi" não trava com rede lenta no PC

**Files:**
- Modify: `.claude/hooks/briefing.py` (chamadas de `git fetch`)
- Test: `tests/esteira/test_briefing_fetch.py` (novo)

**Interfaces:**
- `argumentos_fetch(unshallow: bool) -> list[str]` em `briefing.py`: inclui `-c http.lowSpeedLimit=1000 -c http.lowSpeedTime=10` antes de `fetch`.
- O `git fetch` roda com `stdout` e `stderr` = `subprocess.DEVNULL` (a saída nunca é usada), para que o processo filho `git-remote-https` não segure um pipe depois do timeout no Windows.

- [ ] **Step 1: Testes**: `test_fetch_tem_limite_de_velocidade`; `test_fetch_descarta_saida` (com executor injetado ou `unittest.mock.patch` de `subprocess.run`, conferir `stdout=DEVNULL` e `stderr=DEVNULL`).
- [ ] **Step 2: Rodar e ver falhar. Step 3: Implementar. Step 4: Rodar a suíte** e o gancho (`--texto` e `--hook`) → PASS e saída sem erro.
- [ ] **Step 5: Commit** `"Fetch do gancho não trava com rede lenta"`.
