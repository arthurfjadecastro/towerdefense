# Esteira · Plano 1: esteira para pessoas — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Arthur e John operam a esteira pelo chat (menu, novo, pendências, testar, homologar, aprovar, ajuda), com o estado no GitHub, regras de autorização verificadas por código e testes automáticos rodando em cada PR.

**Architecture:** Uma biblioteca Python (`tools/esteira/`, só biblioteca padrão) concentra as regras e o acesso ao GitHub via `gh api` REST. Um CLI (`tools/esteira.py`) expõe os comandos que as skills do Claude chamam. As skills (`.claude/skills/*`) cuidam só da conversa; nenhuma regra mora no texto de uma skill. O gancho de início de sessão existente passa a usar a biblioteca.

**Tech Stack:** Python 3.10+ (biblioteca padrão), `unittest`, GitHub CLI (`gh api`, REST), GitHub Actions, skills do Claude Code.

**Spec:** `docs/superpowers/specs/2026-12-01-esteira-design.md`

**Fora deste plano:** vigia do PC, `executar-issue`, gancho de trava do agente e Agendador do Windows (Plano 2); Pages e links por PR (Plano 3, junto da issue do projeto Godot).

## Global Constraints

- Só biblioteca padrão do Python; compatível com 3.10+.
- GitHub só por `gh api` REST. Proibido `gh issue`, `gh pr`, `gh repo view` (GraphQL é bloqueado na nuvem, spec R1).
- Repositório: `arthurfjadecastro/towerdefense`; login do Arthur: `arthurfjadecastro`; John: `Johnmaycon15`.
- Labels de etapa, exatamente: `entrada`, `futuro`, `refinando`, `pronto-para-agente`, `em-andamento`, `testes-automaticos`, `homologacao`, `homologado`, `refazer`. De tipo: `ideia`, `bug`, `mudanca`, `definicao`, `hipotese`. De marco: `marco-1`, `marco-2`, `marco-3`. Sinais: `decisao`, `bloqueado`, `aprovado-arthur`.
- Labels restritos ao Arthur (actor conferido no evento): `pronto-para-agente`, `aprovado-arthur`, `refazer` (exceto `refazer` aplicado por um veredito "não homologo").
- Vereditos de homologação, exatamente: `homologo`, `ressalvas`, `nao`.
- Comandos de leitura (`menu`, `pendencias`, `testar`, `ajuda`, `painel`) nunca escrevem no GitHub.
- Todo texto mostrado às pessoas é em português, sem jargão.
- Nenhum comando quebra a sessão: falha de rede ou API vira mensagem legível e código de saída 0 nos comandos de leitura.
- Sessão na nuvem: `CLAUDE_CODE_REMOTE=true`. Nela, `aprovar` nunca faz merge; só aplica `aprovado-arthur`.

## Review Focus

1. **Label restrito aplicado por quem não é o Arthur** (John coloca `aprovado-arthur`): deve ser ignorado e aparecer como alerta no menu do Arthur. Teste na Task 1 (`label_valido`) e na Task 4 (alerta no painel).
2. **GitHub fora do ar ou sem login:** `painel`/`menu` mostram "GitHub indisponível" e o resto; nada lança exceção. Teste na Task 4.
3. **Check runs pendentes ou inexistentes:** contam como suíte **não** verde; nunca liberam homologação nem merge. Teste na Task 1 (`suite_verde`).
4. **Issue sem seção "Critérios de aceite":** o questionário recusa gerar e a skill pede os critérios. Teste na Task 3.
5. **Homologação do "Arthur" registrada por outra conta** (por exemplo, feita na nuvem com identidade incerta): vale como homologação, mas **não** como "ok" de merge. Teste na Task 1 (`pode_fazer_merge`).

---

## Estrutura de arquivos

| Arquivo | Responsabilidade |
|---|---|
| `tools/.gdignore` | Faz o Godot ignorar a pasta |
| `tools/esteira.py` | Lançador: põe `tools/` no `sys.path` e chama `esteira.cli.main()` |
| `tools/esteira/__init__.py` | Pacote |
| `tools/esteira/github.py` | Cliente REST sobre `gh api`, com executor injetável |
| `tools/esteira/regras.py` | Labels, autorização, origem do PR, suíte verde, regra de merge |
| `tools/esteira/homologacao.py` | Questionário, registro e leitura de homologações |
| `tools/esteira/painel.py` | Coleta do estado, "esperando você", menu dinâmico, renderização |
| `tools/esteira/acoes.py` | Escritas: criar issue, aprovar |
| `tools/esteira/configurar.py` | Configuração idempotente do GitHub |
| `tools/esteira/cli.py` | Subcomandos |
| `tests/__init__.py` | Põe `tools/` no `sys.path` |
| `tests/esteira/__init__.py` | Pacote de testes |
| `tests/esteira/fake_github.py` | `FakeGitHub` com respostas prontas e registro de chamadas |
| `tests/esteira/test_*.py` | Um arquivo por módulo |
| `.github/workflows/testes.yml` | Roda a suíte em PR e push no `main` |
| `.claude/skills/{menu,novo,pendencias,testar,homologar,aprovar,ajuda}/SKILL.md` | Conversa |
| `.claude/hooks/briefing.py` | Modificado: seção do GitHub vem de `painel` |
| `CODEOWNERS` | `* @arthurfjadecastro` |
| `docs/TUTORIAL.md` | Tutorial (absorve `docs/PLAYBOOK_DIARIO.md`, que é removido) |
| `CLAUDE.md` | Modificado: comandos, regra de ouro, link do tutorial |

Comando único de testes (usado em todas as tasks): `python -m unittest discover -s tests -t . -v`

---

### Task 1: Núcleo — cliente GitHub e regras

**Files:**
- Create: `tools/.gdignore`, `tools/esteira.py`, `tools/esteira/__init__.py`, `tools/esteira/github.py`, `tools/esteira/regras.py`
- Create: `tests/__init__.py`, `tests/esteira/__init__.py`, `tests/esteira/fake_github.py`, `tests/esteira/test_regras.py`, `tests/esteira/test_github.py`

**Interfaces:**
- Produces:
  - `class GitHubIndisponivel(Exception)`
  - `class GitHub(repo: str, executar: Callable[[list[str], str | None], tuple[int, str]] = executar_gh)` com `get(caminho: str) -> Any`, `post(caminho, dados: dict) -> Any`, `put(caminho, dados: dict) -> Any`, `patch(caminho, dados: dict) -> Any`, `delete(caminho) -> None`; erro de execução ou JSON inválido → `GitHubIndisponivel`; HTTP 404 em `get` → retorna `None`.
  - `repo_do_remoto(url: str) -> str | None` (aceita https, ssh e URL de proxy; devolve `owner/repo`)
  - `regras.ARTHUR = 'arthurfjadecastro'`, `regras.JOHN = 'Johnmaycon15'`, conjuntos `LABELS_ETAPA`, `LABELS_TIPO`, `LABELS_MARCO`, `LABELS_SINAL`, `LABELS_RESTRITOS` (Global Constraints)
  - `label_valido(label: str, actor: str, via_veredito_nao: bool = False) -> bool`
  - `origem_do_pr(commits: list[dict]) -> Literal['john', 'agente', 'arthur']` (commits no formato da API `pulls/{n}/commits`)
  - `suite_verde(check_runs: list[dict]) -> bool`
  - `@dataclass(frozen=True) Homologacao(pessoa: str, autor_login: str, veredito: str, criterios: dict[str, str], comentario: str, quando: str)`
  - `pode_fazer_merge(origem: str, homologacoes: list[Homologacao], aprovado_por: str | None, verde: bool) -> tuple[bool, str]`
  - `FakeGitHub(respostas: dict[tuple[str, str], Any])`, mesma interface de `GitHub`; `.chamadas: list[tuple[str, str, dict | None]]`

- [ ] **Step 1: Escrever os testes de `regras`**

```python
def test_label_restrito_so_vale_do_arthur(self):
    self.assertTrue(label_valido('aprovado-arthur', 'arthurfjadecastro'))
    self.assertFalse(label_valido('aprovado-arthur', 'Johnmaycon15'))
    self.assertFalse(label_valido('pronto-para-agente', 'Johnmaycon15'))
    self.assertTrue(label_valido('ideia', 'Johnmaycon15'))
def test_refazer_aceito_por_veredito_nao(self):
    self.assertTrue(label_valido('refazer', 'Johnmaycon15', via_veredito_nao=True))
    self.assertFalse(label_valido('refazer', 'Johnmaycon15'))
def test_origem_do_pr(self):
    john = {'commit': {'author': {'name': 'Claude'}, 'message': 'x\n\nFeito-por: John'}}
    agente = {'commit': {'author': {'name': 'Agente PC'}, 'message': 'x'}}
    arthur = {'commit': {'author': {'name': 'ravin'}, 'message': 'x'}}
    self.assertEqual(origem_do_pr([agente, john]), 'john')
    self.assertEqual(origem_do_pr([agente, agente]), 'agente')
    self.assertEqual(origem_do_pr([arthur]), 'arthur')
def test_suite_verde(self):
    ok = {'status': 'completed', 'conclusion': 'success'}
    self.assertTrue(suite_verde([ok, {'status': 'completed', 'conclusion': 'skipped'}]))
    self.assertFalse(suite_verde([]))
    self.assertFalse(suite_verde([ok, {'status': 'in_progress', 'conclusion': None}]))
    self.assertFalse(suite_verde([{'status': 'completed', 'conclusion': 'failure'}]))
def test_merge(self):
    a = Homologacao('Arthur', 'arthurfjadecastro', 'homologo', {}, '', '')
    a_nuvem = Homologacao('Arthur', 'claude-proxy', 'homologo', {}, '', '')
    j = Homologacao('John', 'Johnmaycon15', 'homologo', {}, '', '')
    self.assertEqual(pode_fazer_merge('agente', [a], None, True)[0], True)
    self.assertEqual(pode_fazer_merge('agente', [a], None, False)[0], False)
    self.assertEqual(pode_fazer_merge('agente', [j], None, True)[0], False)
    self.assertEqual(pode_fazer_merge('agente', [j], 'arthurfjadecastro', True)[0], True)
    self.assertEqual(pode_fazer_merge('john', [j], 'arthurfjadecastro', True)[0], False)
    self.assertEqual(pode_fazer_merge('john', [a], None, True)[0], True)
    self.assertEqual(pode_fazer_merge('agente', [a_nuvem], None, True)[0], False)
    self.assertEqual(pode_fazer_merge('agente', [a_nuvem], 'arthurfjadecastro', True)[0], True)
    nao = Homologacao('Arthur', 'arthurfjadecastro', 'nao', {}, '', '')
    self.assertEqual(pode_fazer_merge('agente', [nao], 'arthurfjadecastro', True)[0], False)
```

O segundo elemento de `pode_fazer_merge` é o motivo, em português, de uma linha (ex.: "falta a homologação do Arthur"). Um veredito `nao` posterior a qualquer `homologo` bloqueia; vale o veredito mais recente de cada pessoa.

- [ ] **Step 2: Testes de `github`**: `repo_do_remoto` com `https://github.com/a/b.git`, `git@github.com:a/b.git` e `http://127.0.0.1:9999/git/a/b` → `'a/b'`; `GitHub.get` chama `['gh', 'api', '-X', 'GET', caminho]`; `post` passa o JSON pelo stdin com `--input -`; executor devolvendo código ≠ 0 com "HTTP 404" em `get` → `None`; outro erro → `GitHubIndisponivel`.

- [ ] **Step 3: Rodar e ver falhar.** Run: `python -m unittest discover -s tests -t . -v` → Expected: erros de import.

- [ ] **Step 4: Implementar** `github.py`, `regras.py`, `fake_github.py`, `tests/__init__.py` (insere `<raiz>/tools` no `sys.path`), `tools/esteira.py` (lançador) e `tools/.gdignore` (vazio). Em `origem_do_pr`: `john` se algum commit tem autor `John` ou trailer `Feito-por: John`; `agente` se todos têm autor `Agente PC`; senão `arthur`.

- [ ] **Step 5: Rodar e ver passar.** Mesmo comando → todos PASS.

- [ ] **Step 6: Commit** `git commit -m "Cria núcleo da esteira: cliente GitHub e regras" -m "Feito-por: <nome>"`

---

### Task 2: Testes automáticos no GitHub (CI)

**Files:**
- Create: `.github/workflows/testes.yml`

**Interfaces:**
- Produces: check run chamado `testes` em todo PR e push no `main`, consumido por `suite_verde` (Task 1) e pelo `aprovar` (Task 6).

- [ ] **Step 1: Escrever o workflow**: gatilhos `pull_request` e `push` em `main`; `permissions: contents: read`; job `testes` em `ubuntu-latest`, `actions/setup-python` com `3.12`, comando `python -m unittest discover -s tests -t . -v`. O Plano 3 acrescenta o build do Godot a este mesmo workflow.
- [ ] **Step 2: Rodar localmente o mesmo comando do workflow** → PASS. (A biblioteca padrão não valida YAML; a validação real é o primeiro run no GitHub, na Task 7, Step 6.2.)
- [ ] **Step 3: Commit** `"Roda os testes automáticos em cada PR"`.

---

### Task 3: Homologação

**Files:**
- Create: `tools/esteira/homologacao.py`, `tests/esteira/test_homologacao.py`

**Interfaces:**
- Consumes: `Homologacao`, `regras.*`, `GitHub` (Task 1).
- Produces:
  - `MARCADOR = '<!-- esteira:homologacao:v1 -->'`
  - `criterios_da_issue(corpo: str) -> list[str]` (itens `- [ ]`/`- [x]` sob o título `## Critérios de aceite`); sem a seção ou vazia → `ValueError("A issue não tem critérios de aceite")`
  - `questionario(corpo_issue: str) -> list[str]` (um item por critério + as 4 perguntas fixas do spec §5.1: experiência, celular, comentário livre, veredito)
  - `formatar_comentario(h: Homologacao) -> str` (MARCADOR + JSON de `h` numa linha dentro de comentário HTML + tabela legível)
  - `ler_homologacoes(comentarios: list[dict]) -> list[Homologacao]` (só comentários com MARCADOR; `autor_login` vem de `comment['user']['login']`, nunca do JSON)
  - `registrar(gh: GitHub, pr: int, h: Homologacao, origem: str) -> list[str]`: posta o comentário; veredito `nao` → aplica `refazer` e remove `homologacao`; `homologo`/`ressalvas` → aplica `homologado` se a homologação é aceita para a origem (`origem == 'john'` exige pessoa Arthur); `ressalvas` também cria uma issue `entrada` + `mudanca` com o comentário. Devolve as ações feitas, em português.

- [ ] **Step 1: Testes**:
  - `test_sem_criterios_recusa` (Review Focus 4)
  - `test_questionario_tem_criterios_mais_quatro_perguntas`
  - `test_ida_e_volta`: `ler_homologacoes([{'user': {'login': 'Johnmaycon15'}, 'body': formatar_comentario(h)}])[0].autor_login == 'Johnmaycon15'`, mesmo que o JSON diga outra coisa
  - `test_veredito_nao_aplica_refazer`
  - `test_john_nao_homologa_pr_do_john` (`homologado` não é aplicado)
  - `test_ressalvas_cria_issue`
- [ ] **Step 2: Rodar e ver falhar.**
- [ ] **Step 3: Implementar.**
- [ ] **Step 4: Rodar a suíte** → PASS.
- [ ] **Step 5: Commit** `"Regras e registro da homologação"`.

---

### Task 4: Painel — estado, "esperando você" e menu dinâmico

**Files:**
- Create: `tools/esteira/painel.py`, `tests/esteira/test_painel.py`

**Interfaces:**
- Consumes: `GitHub`, `GitHubIndisponivel`, `regras.*`, `Homologacao` (Task 1); `ler_homologacoes` (Task 3).
- Produces:
  - `@dataclass Painel(pessoa: str, local: bool, sprint: dict, issues_sprint: list[dict], prs: list[dict], homologacoes: dict[int, list[Homologacao]], alertas: list[str], link_dia: str | None, ultimo_build: dict | None, erro: str | None)`
  - `coletar(gh: GitHub, pessoa: str, local: bool, sprint: dict) -> Painel` (nunca lança; em `GitHubIndisponivel` preenche `erro`)
  - `@dataclass Item(texto: str, link: str)`
  - `esperando(p: Painel) -> list[Item]`
  - `montar_menu(p: Painel) -> list[str]`
  - `renderizar(p: Painel) -> str`

Regras de `esperando` (spec §8): **Arthur**: PRs de origem `john` sem homologação do Arthur; PRs com label `homologacao`; issues `decisao` cujo último comentário com "@arthurfjadecastro" ou "Arthur" está aberto; issues `refinando` com seção de critérios preenchida; alertas de label inválido. **John**: issues atribuídas a `Johnmaycon15` abertas; issues `decisao` que citam John; PRs de origem `john` com label `refazer`. Alerta de label inválido: para cada issue/PR aberto com label em `LABELS_RESTRITOS`, consultar `issues/{n}/events` e, se o último `labeled` daquele label não for do Arthur, gerar "Label <x> no #<n> foi colocado por <login> e será ignorado".

Regras de `montar_menu` (spec §8), opções-base na ordem: `Testar`, `O que está comigo`, `Andamento completo`, `Adicionar algo novo`, `Gestão (riscos, decisões, roadmap, sprint)`, `Ajuda`.

- [ ] **Step 1: Testes** (com `FakeGitHub`):
  - `test_build_quebrado_vem_primeiro`: último run com `conclusion: failure` → `montar_menu(p)[0] == 'Ver o que quebrou'`.
  - `test_pr_do_john_no_topo_para_arthur`: PR de origem `john` sem homologação → para `pessoa='Arthur'`, `'Revisar PR do John'` aparece antes de `Testar`; para `'John'`, não aparece.
  - `test_testar_some_sem_nada`: nenhum PR `homologacao` e `link_dia=None` → `'Testar'` não está no menu.
  - `test_fechar_sprint`: `sprint={'Etapa': 'revisão'}` ou `_restam < 0` → contém `'Fechar a sprint'`.
  - `test_john_nunca_ve_aprovar`: nenhum texto do menu do John contém "Aprovar"; contém `'Ver o que espera o Arthur'` quando há PR dele aguardando.
  - `test_arthur_local_ve_pc`: `local=True`, pessoa Arthur → contém `'Ver o que o PC está fazendo'`; `local=False` → não contém.
  - `test_label_invalido_vira_alerta` (Review Focus 1).
  - `test_github_fora_do_ar`: executor sempre falha → `coletar` devolve `erro` preenchido e `renderizar` contém "GitHub indisponível" sem exceção (Review Focus 2).
- [ ] **Step 2: Rodar e ver falhar.**
- [ ] **Step 3: Implementar** usando só os endpoints: `milestones`, `issues?milestone=<n>&state=all`, `pulls?state=open`, `pulls/{n}/commits`, `issues/{n}/comments`, `issues/{n}/events`, `actions/runs?per_page=1&branch=main`, `pages`. `renderizar` segue o cabeçalho do spec §8 (linhas que somem quando vazias) e lista as opções numeradas.
- [ ] **Step 4: Rodar e ver passar.**
- [ ] **Step 5: Commit** `"Painel com menu dinâmico e pendências por pessoa"`.

---

### Task 5: CLI, gancho de início e skills de leitura

**Files:**
- Create: `tools/esteira/cli.py`, `tests/esteira/test_cli.py`
- Create: `.claude/skills/menu/SKILL.md`, `.claude/skills/pendencias/SKILL.md`, `.claude/skills/testar/SKILL.md`, `.claude/skills/ajuda/SKILL.md`, `.claude/skills/homologar/SKILL.md`
- Modify: `.claude/hooks/briefing.py` (a função `github()` e a seção do GitHub em `montar()` passam a usar `painel.coletar` + `painel.renderizar`; manter commits, janela e sprint como estão), `.claude/skills/briefing/SKILL.md` (aponta para `menu` como entrada principal)

**Interfaces:**
- Consumes: `painel.*` (Task 4), `homologacao.*` (Task 3), `GitHub`, `repo_do_remoto` (Task 1).
- Produces: subcomandos `python tools/esteira.py painel --pessoa {Arthur|John}`, `pendencias --pessoa X`, `testar --pessoa X`, `ajuda --pessoa X` (leitura: imprimem texto e saem com 0); `questionario --pr N` (acha a issue por `Closes #n` no corpo do PR); `homologar --pr N --pessoa X --respostas <arquivo.json>` (chama `homologacao.registrar` com a origem de `origem_do_pr`). `--pessoa` ausente → imprime "Pessoa não informada: pergunte Arthur ou John" e sai com 0.

- [ ] **Step 1: Testes do CLI**: cada subcomando com `FakeGitHub` injetado via `cli.main(argv, gh=fake)` devolve 0 e imprime o título esperado ("O que está com você", "Para testar", "Próximo passo"); sem `--pessoa` → mensagem e 0.
- [ ] **Step 2: Rodar e ver falhar.**
- [ ] **Step 3: Implementar `cli.py`**. `ajuda` usa `esperando` + etapa das issues da pessoa para responder em até 5 linhas: onde está, próximo passo, palavra ou comando, e o link `docs/TUTORIAL.md#<seção>`.
- [ ] **Step 4: Escrever as 4 skills.** Cada uma: frontmatter com `name` e `description` contendo as palavras-gatilho do spec §7; corpo = 1) se a pessoa é desconhecida, perguntar "Arthur ou John?"; 2) rodar o subcomando; 3) apresentar a saída sem inventar dados; 4) terminar perguntando o próximo passo. `menu` aceita resposta por número ou palavras e chama a skill da opção.
- [ ] **Step 4b: Skill `homologar`**: gatilhos do spec §7; pergunta "Arthur ou John?" se desconhecido; roda `questionario`; faz **uma pergunta por vez** na conversa; ao final, mostra o resumo e pede confirmação; grava as respostas num arquivo temporário e roda `homologar`; mostra as ações devolvidas.
- [ ] **Step 5: Ajustar `briefing.py`** e rodar `python .claude/hooks/briefing.py --texto` e `--hook` (com `CLAUDE_PROJECT_DIR` definido) → saída sem erro, com o cabeçalho do menu; repetir com `CLAUDE_CODE_REMOTE=true` → pede "Arthur ou John?".
- [ ] **Step 6: Rodar a suíte** → PASS.
- [ ] **Step 7: Commit** `"Menu, pendências, testar, ajuda e homologar pelo chat"`.

---

### Task 6: Novo e Aprovar

**Files:**
- Create: `tools/esteira/acoes.py`, `tests/esteira/test_acoes.py`, `.claude/skills/novo/SKILL.md`, `.claude/skills/aprovar/SKILL.md`
- Modify: `tools/esteira/cli.py` (subcomandos `novo` e `aprovar`)

**Interfaces:**
- Consumes: `GitHub`, `regras.*`, `suite_verde`, `pode_fazer_merge`, `origem_do_pr` (Task 1); `ler_homologacoes` (Task 3).
- Produces:
  - `criar_issue(gh: GitHub, tipo: str, titulo: str, descricao: str, criterios: list[str], futuro: bool, autor: str) -> dict` (`tipo` ∈ `LABELS_TIPO`; labels = `[tipo, 'futuro' if futuro else 'entrada']`; sem milestone; corpo com `## Descrição`, `## Critérios de aceite` (itens `- [ ]`, ou "a definir no refinamento") e `Registrado por: <autor>`). Devolve `{'numero', 'url'}`.
  - `aprovar(gh: GitHub, pr: int, pessoa: str, local: bool) -> str`: pessoa ≠ Arthur → recusa; lê check runs do head (`commits/{sha}/check-runs`), commits, comentários, eventos (`aprovado-arthur` + actor); se `local=False` → só aplica `aprovado-arthur` e devolve "Marcado; o PC fará o merge quando tudo estiver ok"; se `local=True` e `pode_fazer_merge` → `PUT pulls/{n}/merge` com `merge_method: squash` e devolve o link; se não pode → devolve o motivo sem escrever nada.
  - CLI: `novo --tipo T --titulo ... --descricao ... [--criterio ...]* [--futuro] --autor X`; `aprovar --pr N --pessoa X` (local = `CLAUDE_CODE_REMOTE != 'true'`)

- [ ] **Step 1: Testes**: `test_novo_nunca_entra_na_sprint` (sem campo `milestone` no POST); `test_novo_tipo_invalido`; `test_aprovar_recusa_john`; `test_aprovar_nuvem_so_label` (nenhum PUT de merge); `test_aprovar_bloqueia_suite_vermelha` (nenhuma escrita); `test_aprovar_local_faz_merge`.
- [ ] **Step 2: Rodar e ver falhar.**
- [ ] **Step 3: Implementar.**
- [ ] **Step 4: Skills.** `novo`: entrevista curta (o que é, por que importa, como saber que ficou pronto); classifica o tipo e mostra antes de criar; pergunta se é para agora ou futuro (padrão: entrada); confirma e roda o CLI. `aprovar`: só para o Arthur; mostra o que será conferido; roda o CLI; mostra o resultado.
- [ ] **Step 5: Rodar a suíte** → PASS.
- [ ] **Step 6: Commit** `"Adicionar algo novo e aprovar pelo chat"`.

---

### Task 7: Configuração do GitHub

**Files:**
- Create: `tools/esteira/configurar.py`, `tests/esteira/test_configurar.py`, `CODEOWNERS`
- Modify: `tools/esteira/cli.py` (subcomando `configurar`)

**Interfaces:**
- Consumes: `GitHub`, conjuntos de labels (Task 1).
- Produces: `configurar(gh: GitHub, sprint: str, vencimento: str, aplicar: bool) -> list[str]`: lista o que faria; com `aplicar=True`, executa. Idempotente: não recria label nem milestone existentes. Ações: criar labels faltantes; criar milestone `sprint` com `due_on`; proteção de `main` (`PUT branches/main/protection`: `required_pull_request_reviews` com `required_approving_review_count: 1` e `require_code_owner_reviews: true`, `enforce_admins: false`, `allow_force_pushes: false`, `required_status_checks: {strict: false, contexts: ['testes']}`, `restrictions: null`).

- [ ] **Step 1: Testes**: `test_idempotente` (labels existentes não geram POST); `test_simulacao_nao_escreve` (`aplicar=False` → nenhuma chamada que não seja GET); `test_protecao_permite_admin` (`enforce_admins` é `False`).
- [ ] **Step 2: Rodar e ver falhar. Step 3: Implementar. Step 4: Rodar e ver passar.**
- [ ] **Step 5: Commit** `"Configuração idempotente do GitHub"`.
- [ ] **Step 6: Execução real, só com o "ok" explícito do Arthur nesta conversa** (ação pública):
  1. `git push origin HEAD:main`, depois `gh api -X PATCH repos/arthurfjadecastro/towerdefense -f default_branch=main`.
  2. Push do branch de trabalho e PR para o `main`; merge após a suíte passar no GitHub.
  3. `python tools/esteira.py configurar --sprint "Sprint 1" --vencimento 2026-12-07` (simulação) → mostrar ao Arthur → `--aplicar`.
  4. Conferir: `gh api repos/arthurfjadecastro/towerdefense/branches/main/protection` mostra 1 aprovação e `enforce_admins.enabled == false`.
  5. Criar as 7 issues da Sprint 1 do `docs/ROADMAP.md` com `novo` (tipo `definicao` ou `mudanca`), atribuídas como na tabela, e ligá-las ao milestone.

---

### Task 8: Tutorial e instruções

**Files:**
- Create: `docs/TUTORIAL.md`
- Delete: `docs/PLAYBOOK_DIARIO.md` (conteúdo absorvido)
- Modify: `CLAUDE.md`, `docs/ROADMAP.md` (link do tutorial no lugar do playbook), `.claude/hooks/briefing.py` (mensagem que cita o playbook passa a citar o tutorial)

**Interfaces:**
- Consumes: nomes de comandos e labels das Tasks 1–6; âncoras usadas pela `ajuda` (Task 5): `#a-esteira`, `#regra-de-ouro`, `#primeiros-passos-arthur`, `#primeiros-passos-john`, `#comandos`, `#etiquetas`, `#roteiros`, `#o-pc-24h`, `#problemas-comuns`.

- [ ] **Step 1: Escrever o tutorial** com as seções e âncoras acima, seguindo o spec §12, incluindo os 6 roteiros: "tive uma ideia", "achei um bug", "quero que o PC desenvolva X", "chegou algo para testar" (com homologação), "o PC travou", "fim da sprint". A seção do PC diz claramente que a vigia chega no Plano 2.
- [ ] **Step 2: Teste `test_ancoras_existem`** em `tests/esteira/test_cli.py`: toda âncora `TUTORIAL.md#...` citada em `tools/esteira/cli.py` existe como título no `docs/TUTORIAL.md` (comparando com o slug do título). Rodar → PASS.
- [ ] **Step 3: Atualizar `CLAUDE.md`**: tabela de comandos e palavras, regra de ouro, link do tutorial; manter a tabela de processo existente.
- [ ] **Step 4: Remover o playbook** e procurar referências restantes: `grep -rn "PLAYBOOK" --include=*.md --include=*.py .` → nenhuma.
- [ ] **Step 5: Rodar a suíte** → PASS.
- [ ] **Step 6: Commit** `"Tutorial da esteira e instruções atualizadas"`.

---

## Verificação final do plano

1. `python -m unittest discover -s tests -t . -v` → tudo PASS.
2. Simulação ponta a ponta na conversa, com o repositório real configurado (Task 7): "oi" → menu; "tive uma ideia" → issue criada; mover para `refinando` com critérios; abrir um PR de teste com `Closes #n`; suíte verde no GitHub; "homologar" como John → registro sem `homologado` se o PR for de origem `john`; "homologar" como Arthur → `homologado`; "aprovar" → merge.
3. Critérios do spec §18 cobertos por este plano: 1, 2, 5, 5b, 5c, 6, 8, 9. Os critérios 3, 4 e 7 (vigia e agente) ficam para o Plano 2.
