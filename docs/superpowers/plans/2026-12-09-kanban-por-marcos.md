# Esteira por Kanban e marcos, sem sprints: plano de implementação

> **Para quem executa:** SUB-SKILL OBRIGATÓRIA: use superpowers:subagent-driven-development (recomendado) ou superpowers:executing-plans para implementar este plano tarefa a tarefa. Os passos usam caixas (`- [ ]`).

**Objetivo:** tirar a sprint da esteira (ferramenta, skills, documentos) e pôr no lugar um Kanban por marcos, com fila visível e ordem determinística (issue #211).

**Arquitetura:** o marco de uma issue passa a ser só a etiqueta `marco-N`, que a ferramenta já conhece (`LABELS_MARCO`). O marco atual fica escrito em `docs/ROADMAP.md`, seção `## Marco atual`, e é lido por `ler_marco`. O painel troca a coleta por milestone por uma consulta por etiqueta e ganha as linhas `FILA` e `PRÓXIMA DA FILA`. Milestones deixam de ser usados.

**Tecnologia:** Python 3 só com biblioteca padrão, `unittest`; skills e documentos em Markdown.

**Desenho:** `docs/superpowers/specs/2026-12-09-kanban-por-marcos-design.md` (leia antes; em conflito com este plano, vale o desenho).

## Restrições globais

- Tudo em português: identificadores, comentários, textos, testes, commits. Frases curtas e simples nos textos que a pessoa lê.
- Suíte: `python -m unittest discover -s tests -t .` (na raiz do repositório). Verde em todo commit. Hoje: 603 testes, OK.
- Teste antes do código (vermelho, verde, refatorar). Todo comportamento novo tem teste que falhou antes.
- Commits citam `#211` e terminam com a linha `Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>`.
- Não mexer em `.github/`, `jogo/`, `GGD oficial/`, `docs/superpowers/specs/` nem `docs/superpowers/plans/` (fora deste plano).
- Nenhum acesso de escrita ao GitHub: nada de `gh issue`, `gh pr`, `gh api -X`, `git push`.
- A ferramenta nunca levanta exceção para a pessoa por falta de dado: sem a seção `## Marco atual`, sem etiqueta, sem issue ou com o GitHub lento, ela mostra o que tem.
- A palavra "sprint" (qualquer caixa) não pode sobrar em `tools/`, `.claude/skills/`, `.claude/hooks/`, `CLAUDE.md`, `docs/TUTORIAL.md`, nem em `docs/ROADMAP.md` fora da seção "Histórico de ajustes".
- A regra de ouro não muda: só o Arthur põe `pronto-para-agente` e `aprovado-arthur`.

## Foco da revisão

1. Roadmap sem a seção `## Marco atual`, ou com a seção sem o campo `Etiqueta`: o painel, o `pendencias`, o `progresso` e o briefing rodam sem erro; o cabeçalho sai só com `Olá, <pessoa>`; não há linha `ANDAMENTO` nem bloco da fila do marco. (Tarefa 1)
2. GitHub lento só na lista das issues do marco: o painel mostra o resto e anota "issues do marco" no que faltou. (Tarefa 1)
3. Issue autorizada com `bloqueado`, ou que depende de issue aberta: não é a próxima da fila. Duas autorizadas com a mesma prioridade: ganha o menor número. Autorizada sem etiqueta de prioridade: depois da P3. (Tarefa 2)
4. A consulta por etiqueta devolve PRs junto (itens com `pull_request`): não contam no andamento nem na fila. (Tarefas 1 e 2)
5. Etiqueta de marco sem nenhuma issue: `metricas` devolve "sem dados" com aviso, sem erro. (Tarefa 3)

---

### Tarefa 1: o painel lê o marco no lugar da sprint

**Arquivos:**
- Modificar: `tools/esteira/painel.py`, `tools/esteira/cli.py` (só o que chama o painel: `_painel`/`coletar`, bloco final do `pendencias`, `_ajuda`, `progresso` na linha que chama `ler_sprint`), `.claude/hooks/briefing.py`
- Testes: `tests/esteira/test_painel.py`, `tests/esteira/test_cli.py`, `tests/esteira/cenario_coleta.py`, e o teste do gancho do briefing se existir (procure por `briefing` em `tests/`)
- Modificar: `docs/ROADMAP.md` só para trocar a seção `## Sprint atual` (e "Itens da Sprint 1") pela seção `## Marco atual` abaixo; o resto do roadmap é da Tarefa 4

**Interfaces:**
- Produz: `ler_marco(caminho: str) -> dict` (campos de `## Marco atual` no formato `- Campo: valor`; `{}` se o arquivo ou a seção faltar). Sai `ler_sprint`.
- Produz: `Painel.marco: dict` e `Painel.issues_marco: list[dict]` no lugar de `sprint` e `issues_sprint`. `coletar(gh, pessoa, local, marco: dict) -> Painel`.
- Produz: constantes `AGORA, SEM_MARCO, FUTURO` e `ISSUES_DO_MARCO = 'issues do marco'`.
- Produz: `etiqueta_do_marco(p: Painel) -> str | None` (o campo `Etiqueta` do marco, se for uma de `LABELS_MARCO`) e `nome_do_marco(p: Painel) -> str | None` (por exemplo `Marco 1`, tirado do campo `Marco: 1 · Núcleo`).
- A Tarefa 2 usa `Painel.abertas`, `bloqueios(p, issue)`, `chave_prioridade` e `renderizar`. A Tarefa 3 usa `ler_marco`.

Seção nova do roadmap (texto exato):

```markdown
## Marco atual

<!-- A esteira lê esta seção. Mantenha o formato "- Campo: valor". -->

- Marco: 1 · Núcleo
- Etiqueta: marco-1
- Objetivo: combate, economia, torre e produção de tropas jogáveis, ajustados até o núcleo ficar bom de jogar
- Sai quando: o Arthur e o John disserem que os ajustes do núcleo se esgotaram e o teste do Marco 1 tiver veredito
```

- [ ] **Passo 1: testes de `ler_marco`** em `tests/esteira/test_painel.py` (troque os testes de `ler_sprint`):

```python
def test_ler_marco_le_os_campos_da_secao(self):
    # arquivo temporário com a seção acima
    m = ler_marco(caminho)
    self.assertEqual(m['Marco'], '1 · Núcleo')
    self.assertEqual(m['Etiqueta'], 'marco-1')
    self.assertNotIn('_dia', m)

def test_ler_marco_sem_a_secao_devolve_vazio(self): ...   # {} para roadmap sem "## Marco atual"
def test_ler_marco_sem_o_arquivo_devolve_vazio(self): ... # {} para caminho inexistente
```

- [ ] **Passo 2: rode e veja falhar** (`ImportError: ler_marco`).
- [ ] **Passo 3: implemente `ler_marco`** e apague `ler_sprint` e as contas de data.
- [ ] **Passo 4: testes da coleta e do painel** (adapte os existentes e acrescente):
  - a coleta pede `issues?labels=marco-1&state=all&per_page=100` no mesmo lote das outras listas e **não** pede `milestones`; `p.issues_marco` vem sem PRs; com mais de uma página, pagina como as outras listas;
  - marco sem `Etiqueta` (ou etiqueta fora de `LABELS_MARCO`): não faz a consulta e `issues_marco == []`;
  - GitHub lento só nessa lista: `ISSUES_DO_MARCO` em `p.faltou` e o resto do painel presente; essa lista não entra em `_ESSENCIAIS`;
  - cabeçalho: `Olá, Arthur · Marco 1 · Núcleo`; sem marco: `Olá, Arthur`;
  - `ANDAMENTO          2 de 5 histórias do Marco 1` (conta só as issues de nível `historia` de `issues_marco`: duas fechadas de cinco; épico, tarefa e pedido não contam); sem história no marco, a linha não aparece; nunca aparece "ritmo" nem "atrasado";
  - o que espera a pessoa (`_esperando`: "Autorizar", "Decidir" e os outros verbos) olha todas as issues abertas, as do marco e as sem marco, sem repetir: uma história refinada sem etiqueta de marco aparece em "Autorizar" para o Arthur;
  - coleta que cai por erro que não é lentidão: o que já veio continua no painel, inclusive `issues_marco` se a lista veio;
  - `onde_fica`: issue com a etiqueta do marco atual → começa com `Agora` e grupo `AGORA` (o resto como `_onde` monta hoje, por exemplo `Agora · Marco 1 · refinando`); issue sem ela → começa com `Sem marco` e grupo `SEM_MARCO`; `futuro` → como hoje. O campo `milestone` da issue é ignorado;
  - menu: tem "Como estamos no marco (barras de progresso)" e "Gestão (riscos, decisões, roadmap)"; "Fechar o marco" só quando `issues_marco` não é vazia e nenhuma está aberta (aberta com `futuro` não conta); nunca "Fechar a sprint";
  - `pendencias`: o bloco final tem o título `Fila do Marco 1, por etapa:` e lista as issues abertas de `issues_marco`; sem marco, o bloco não aparece;
  - briefing: a seção `## Marco (docs/ROADMAP.md)` traz marco, objetivo e "sai quando"; sem a seção no roadmap, diz `Seção "Marco atual" não encontrada no ROADMAP.`
- [ ] **Passo 5: rode e veja falhar.**
- [ ] **Passo 6: implemente** em `painel.py`, `cli.py` e `briefing.py`. A consulta por etiqueta entra no primeiro lote de `_etapa_1`; `marcos` sai de `_ESSENCIAIS`. Refaça `tests/esteira/cenario_coleta.py` e a saída guardada do cenário (procure `saida_cenario_coleta`), conferindo a diferença linha a linha antes de aceitar. Onde o código usava `p.issues_sprint + p.abertas` para achar issues por número ou pedidos, use `p.issues_marco + p.abertas`.
- [ ] **Passo 7: troque a seção do roadmap** pelo texto exato acima.
- [ ] **Passo 8: suíte inteira verde.**
- [ ] **Passo 9: commit** `Esteira: o painel lê o marco atual no lugar da sprint (#211)`.

---

### Tarefa 2: as linhas FILA e PRÓXIMA DA FILA

**Arquivos:**
- Modificar: `tools/esteira/painel.py`
- Testes: `tests/esteira/test_painel.py`

**Interfaces:**
- Consome: `Painel.abertas`, `bloqueios(p, issue) -> list[int]`, `chave_prioridade`, `ETAPAS`.
- Produz: `fila_por_etapa(p: Painel) -> list[tuple[str, int]]` (etapa e quantidade, na ordem de `ETAPAS`, só as que têm issue; `('sem etapa', n)` no fim) e `proxima_da_fila(p: Painel) -> dict | None`.

- [ ] **Passo 1: testes**

```python
def test_fila_conta_as_abertas_por_etapa_na_ordem_das_etapas(self):
    # abertas: 2 em entrada, 1 em refinando, 1 em homologacao, 1 com futuro, 1 sem etapa
    self.assertEqual(fila_por_etapa(p), [('entrada', 2), ('refinando', 1), ('homologacao', 1),
                                         ('futuro', 1), ('sem etapa', 1)])

def test_proxima_da_fila_e_a_autorizada_de_maior_prioridade(self): ...   # P1 #30 e P0 #40 → #40
def test_proxima_da_fila_no_empate_e_a_de_menor_numero(self): ...        # P1 #30 e P1 #12 → #12
def test_proxima_da_fila_pula_a_bloqueada_e_a_que_depende_de_aberta(self): ...
def test_proxima_da_fila_sem_prioridade_vem_depois_da_p3(self): ...
def test_proxima_da_fila_sem_autorizada_e_none(self): ...
def test_proxima_da_fila_nao_e_epico_nem_pedido_de_resposta(self): ...   # autorizadas com `epico` ou `decisao` ficam fora
def test_painel_mostra_a_fila_e_a_proxima(self):
    self.assertIn('FILA               entrada 2 · refinando 1', texto)
    self.assertIn('PRÓXIMA DA FILA    #40 ', texto)
def test_painel_sem_autorizada_diz_nenhuma_atividade_autorizada(self):
    self.assertIn('PRÓXIMA DA FILA    nenhuma atividade autorizada', texto)
```

- [ ] **Passo 2: rode e veja falhar.**
- [ ] **Passo 3: implemente** `fila_por_etapa` e `proxima_da_fila` e as duas linhas em `renderizar`, logo depois de `ESPERANDO VOCÊ` e antes de `ANDAMENTO`. Uma issue conta na primeira etapa de `ETAPAS` que ela tiver. A próxima é a issue aberta com `pronto-para-agente`, sem `epico`, sem `decisao`, sem `bloqueado`, com `bloqueios(p, issue) == []`, ordenada por `chave_prioridade` e depois pelo número. O título na linha é cortado como os outros do painel (`_curto`). Sem issues abertas conhecidas (coleta falhou), as duas linhas não aparecem.
- [ ] **Passo 4: suíte inteira verde.**
- [ ] **Passo 5: commit** `Esteira: o painel mostra a fila por etapa e a próxima atividade (#211)`.

---

### Tarefa 3: progresso, métricas e configuração por marco

**Arquivos:**
- Modificar: `tools/esteira/progresso.py`, `tools/esteira/metricas.py`, `tools/esteira/configurar.py`, `tools/esteira/cli.py`
- Testes: `tests/esteira/test_progresso.py`, `tests/esteira/test_metricas.py`, `tests/esteira/test_configurar.py`, `tests/esteira/test_cli.py`

**Interfaces:**
- Consome: `ler_marco` (Tarefa 1).
- Produz: `calcular(gh, marco: str) -> Metricas` com `Metricas.marco`; `configurar(gh, aplicar: bool) -> list[str]`; CLI `metricas --marco <etiqueta> [--anterior <etiqueta>]` e `configurar [--aplicar]`.

- [ ] **Passo 1: testes**
  - progresso: a saída não tem linha de sprint nem "Sprint atual"; `Dados` não tem campos `sprint_*`; nenhuma chamada a `milestones`; as barras por marco continuam;
  - métricas: `calcular(gh, 'marco-1')` busca `issues?labels=marco-1&state=all&per_page=100`; a janela começa no `created_at` mais antigo dessas issues e não tem fim; etiqueta sem issue → todas as métricas `None` e o aviso `Não achei issue com a etiqueta "marco-1".`; os PRs que entram nas contas são os mesclados na janela que citam alguma issue do marco (`issues_citadas`): um PR mesclado na janela que só cita issue de fora do marco não conta; o texto sai como `Métricas do Marco 1` e, sem anterior, `(primeiro marco, sem comparação)`;
  - configurar: não cria nem consulta milestone; `--sprint` e `--vencimento` deixam de existir (o `argparse` recusa);
  - cli: `metricas --marco marco-1` funciona; `metricas --sprint "Sprint 1"` é recusado pelo `argparse`.
- [ ] **Passo 2: rode e veja falhar.**
- [ ] **Passo 3: implemente.** Em `progresso.py` saem `_sprint`, os campos `sprint_*` e a linha da sprint. Em `metricas.py`, `_janela` passa a receber a lista de issues do marco. O nome para a pessoa (`Marco 1`) sai da etiqueta (`marco-1`).
- [ ] **Passo 4: suíte inteira verde.**
- [ ] **Passo 5: commit** `Esteira: progresso, métricas e configuração por marco (#211)`.

---

### Tarefa 4: skills, documentos e o teste de guarda

**Arquivos:**
- Apagar: `.claude/skills/fechar-sprint/`
- Criar: `.claude/skills/fechar-marco/SKILL.md`
- Modificar: `.claude/skills/{menu,briefing,progresso,novo,refinar,pendencias,scrum-master}/SKILL.md`, `CLAUDE.md`, `docs/ROADMAP.md`, `docs/TUTORIAL.md`; `docs/MVP_ESCOPO.md` e `docs/STATUS_V0.md` só em frase que orienta o que fazer daqui para a frente
- Criar: `tests/esteira/test_sem_sprint.py`
- Modificar: o que mais o teste de guarda apontar em `tools/` e `.claude/hooks/` (comentários, docstrings, nomes)

- [ ] **Passo 1: teste de guarda** em `tests/esteira/test_sem_sprint.py`:

```python
class SemSprint(unittest.TestCase):
    def test_nenhum_arquivo_vivo_fala_em_sprint(self):
        # percorre tools/, .claude/skills/, .claude/hooks/ (arquivos de texto) e CLAUDE.md, docs/TUTORIAL.md
        # falha listando "arquivo:linha" de cada ocorrência de "sprint", sem diferenciar maiúsculas
    def test_o_roadmap_so_fala_em_sprint_no_historico(self):
        # em docs/ROADMAP.md, ocorrências só depois do título "## Histórico de ajustes"
    def test_a_skill_fechar_sprint_nao_existe_e_a_fechar_marco_existe(self): ...
    def test_o_roadmap_tem_a_secao_marco_atual_com_etiqueta_valida(self):
        # ler_marco('docs/ROADMAP.md')['Etiqueta'] in LABELS_MARCO
```

- [ ] **Passo 2: rode e veja falhar** (lista as ocorrências que faltam tirar).
- [ ] **Passo 3: `fechar-marco/SKILL.md`**, com frontmatter `name: fechar-marco` e descrição com as palavras que ativam ("fechar marco", "fechar o marco", "fim do marco", opção "Fechar o marco" do menu). Passos, nesta ordem:
  1. Levantar: `python .claude/hooks/briefing.py --texto`; issues do marco por `gh api "repos/<dono>/<repo>/issues?labels=<etiqueta>&state=all&per_page=100"` (itens com `pull_request` são PRs); listar fechadas, abertas e bloqueadas. Usar só `gh api` (REST), como a skill antiga explicava.
  2. Conferir a saída: o marco só fecha se o "Sai quando" do roadmap estiver cumprido. Se houver issue aberta do marco, dizer quais são e parar, a menos que a proposta diga para onde cada uma vai.
  3. Métricas: `python tools/esteira.py metricas --marco <etiqueta> [--anterior <etiqueta anterior>]`.
  4. Retrospectiva (uma vez, tudo junto): o que atrapalhou, o que se aprendeu, algum teste mudou o que se achava (H-xx).
  5. Propor em uma tabela toda escrita do passo seguinte: o marco seguinte que vira "Marco atual" no roadmap (campos novos), o status de cada marco na tabela "Marcos do MVP", cada issue aberta e seu destino (fica e o marco não fecha; troca a etiqueta para o marco seguinte; `futuro`), cada "o que atrapalhou" que vira issue `processo`, a linha do "Histórico de ajustes". Regra: se um teste derrubou H-01, H-02 ou H-03, o marco seguinte não começa.
  6. O "ok" é dos dois. Quem está na sessão dá o seu; o do outro vem de um pedido de resposta para os dois ("Fechar o Marco N?"), criado pela skill `pedir`. Sem o pedido decidido a favor, não executar.
  7. No fechamento do último marco, a seção "Marco atual" fica com `- Marco: nenhum (MVP concluído)` e sem o campo `Etiqueta`.
  8. Executar só o que a proposta mostrou; por último atualizar `docs/ROADMAP.md`; mostrar o diff e perguntar se pode fazer commit (`Fecha o Marco N e abre o Marco N+1`, com trailer `Feito-por: <nome>` na nuvem).
- [ ] **Passo 4: `docs/ROADMAP.md`** como o desenho descreve: tabela "Marcos do MVP" com três marcos e a frase de que não existe Marco 0; os pontos de ouro de cada marco (texto abaixo); `## Marco atual` (já está); `## A fila`; "Como o roadmap se adapta" nos três momentos; "Histórico de ajustes" com a coluna "Marco" e a linha `| 2026-12-09 | 1 | Saem as sprints; a esteira vira Kanban por marcos; o Marco 1 entrou na main e segue em ajustes | Decisão do Arthur (#211) |`. Linhas antigas do histórico ficam como estão (a coluna antiga "Sprint" tinha o valor 1; mantenha o valor).

  Pontos de ouro (texto exato das cenas):
  - Marco 1 · Núcleo: (a) abrir o link no celular e jogar a praia de Troia inteira, da primeira tropa até a tela de resultado (atingido); (b) Arthur e John jogam a mesma versão, seguem o roteiro e dão o veredito do Marco 1: produzir tropas é escolha ou tarefa?
  - Marco 2 · Eras: (a) o jogador junta Ouro, sobe o castelo de era e sente que isso custou uma torre; (b) o jogador evolui infantaria, arqueiro e cavalaria, e o Ouro vira disputa entre torre, era e evolução.
  - Marco 3 · MVP completo: (a) o herói entra em campo, segura dois inimigos, morre, e o jogador decide se gasta Favor para trazê-lo de volta; (b) uma pessoa que nunca viu o jogo joga só com as dicas da fase, e o teste completo dá o veredito do MVP.

  Tabela "Marcos do MVP" (status): Marco 1 `**Em andamento**: jogável na main desde 2026-12-09, em ajustes`; Marcos 2 e 3 `Planejado`.

  Seção `## A fila`: as etapas na ordem (`entrada`, `refinando`, `pronto-para-agente`, `em-andamento`, `testes-automaticos`, `homologacao`, `homologado`; `refazer` volta; `futuro` espera); a regra da próxima atividade do desenho; só o Arthur põe `pronto-para-agente`.
- [ ] **Passo 5: demais skills, `CLAUDE.md` e `docs/TUTORIAL.md`.** Trocas obrigatórias: `fechar-sprint` → `fechar-marco` (comando, palavras que ativam "fechar marco"); "milestone = sprint" → "etiqueta `marco-N` = marco"; "nunca direto na sprint" → "nunca direto para a execução"; "Ideia nova não vira tarefa da sprint automaticamente" → "Ideia nova não entra na fila de execução automaticamente"; `metricas --sprint "<Sprint atual…>"` → `metricas --marco <Etiqueta do "Marco atual" do docs/ROADMAP.md>`; na skill `progresso`, título "Progresso do marco" e sai a linha que explica "Sprint"; na `refinar`, a prioridade é "revista no fechamento do marco"; na `scrum-master`, "Fim do marco: skill `fechar-marco`". No `CLAUDE.md`, acrescente à seção "Regras" a linha: `- Fila (Kanban): a próxima atividade é a autorizada (\`pronto-para-agente\`) de maior prioridade e, no empate, a mais antiga. Não há sprint: o horizonte é o marco atual do \`docs/ROADMAP.md\`.` No tutorial, reescreva cada trecho que explica sprint para explicar o marco e a fila, sem inventar comando que não existe. Todo texto que ensina o agente a escolher a próxima atividade (por exemplo "a mais antiga da sprint", procure por "mais antiga" no repositório) passa a dizer a regra da fila: a autorizada de maior prioridade e, no empate, a mais antiga; épico e pedido de resposta não entram.
- [ ] **Passo 6: tire o que o teste de guarda ainda apontar** em `tools/` e `.claude/hooks/`.
- [ ] **Passo 7: suíte inteira verde; `python tools/esteira.py --help` e `python tools/esteira.py metricas --help` rodam.**
- [ ] **Passo 8: commit** `Esteira: skills e documentos por Kanban e marcos; fechar-marco no lugar de fechar-sprint (#211)`.
