# Esteira · Coleta do painel mais rápida e que não perde o que importa (#194) · Plano

> **Para quem executa:** use superpowers:subagent-driven-development ou superpowers:executing-plans, tarefa por tarefa, com TDD.

**Goal:** com 50 PRs abertos, `painel` e `pendencias` respondem em poucos segundos, sem o aviso de "GitHub lento", e os pedidos de resposta, os alertas e as issues abertas nunca ficam de fora por causa dos PRs.

**O problema, medido em 07/12:** 49 PRs abertos. `_coletar` (em `tools/esteira/painel.py`) faz, para cada PR, duas chamadas em série (`pulls/N/commits` e `issues/N/comments`), cerca de 0,4 s cada, **antes** de buscar pedidos, alertas e issues abertas. São quase 100 chamadas e uns 40 s: o prazo total (`PRAZO_LEITURA`) acaba no meio, o comando responde "GitHub indisponível (GitHub lento; tente de novo)" e `p.pedidos`, `p.alertas` e `p.abertas` ficam vazios. `_validar` (uma chamada de `sub_issues` por épico ou história aberta) e `_alertas_de_labels` (uma de `events` por item com etiqueta restrita) têm o mesmo desenho.

**Restrição que decide o desenho:** o cliente é só REST sobre a CLI `gh`, porque **GraphQL é bloqueado nas sessões na nuvem** (cabeçalho de `tools/esteira/github.py`), e o John usa a nuvem. Por isso não dá para trocar tudo por uma consulta só. Os commits de cada PR continuam necessários (é por eles que se sabe se o trabalho é do John: login, nome ou a marca `Feito-por: John`).

**Architecture:** três mudanças, todas dentro de `tools/esteira` [C]:
1. **Ordem:** primeiro as chamadas únicas e baratas (listas), depois os lotes, do mais importante para o menos.
2. **Menos chamadas:** comentários de PR só onde a homologação importa; commits só quando o autor do PR não é o John.
3. **Lotes em paralelo, com poucas chamadas ao mesmo tempo:** um método novo do cliente busca vários caminhos de uma vez, com no máximo 6 em paralelo, mantendo a ordem das respostas.

O que cada pessoa vê não muda, salvo: some o "GitHub lento" no caso normal, e o aviso de coleta incompleta passa a dizer o que ficou de fora.

**Tech Stack:** Python 3, só biblioteca padrão (`concurrent.futures`), `unittest`. Suíte: `python -m unittest discover -s tests -t .` (hoje: 515 testes, OK).

**Spec:** issue #194 e este plano.

## Global Constraints

- Tudo em português. Commits citam `#194`; cada commit deixa a suíte inteira verde.
- TDD: teste falhando antes do código.
- Só REST pela CLI `gh`. Nada de GraphQL. Nenhuma dependência nova.
- Comandos de leitura continuam sem escrever no GitHub.
- Nada de cache em arquivo (não serve para a nuvem).
- No máximo 6 chamadas ao mesmo tempo (constante com nome, num lugar só).
- Os testes não usam threads de verdade nem relógio de verdade: o `FakeGitHub` responde em série, e o prazo é testado com relógio falso, como os testes de hoje.
- Não mexer em `jogo/`, `GGD oficial/`, `docs/ROADMAP.md`, `docs/MVP_ESCOPO.md`. Não encerrar processos da máquina pelo nome.

## O desenho [C]

### Cliente: buscar vários de uma vez

`GitHub.get_varios(caminhos: list[str]) -> list[Any]` em `tools/esteira/github.py`:
- devolve as respostas na mesma ordem dos caminhos (404 vira `None`, como no `get`);
- roda no máximo `CHAMADAS_EM_PARALELO = 6` ao mesmo tempo;
- lista vazia não chama nada; com 1 caminho, chama direto, sem pool;
- se alguma chamada levanta `GitHubLento` ou `GitHubIndisponivel`, as que já começaram terminam, as que não começaram não são feitas, e a primeira exceção (na ordem dos caminhos) é levantada;
- respeita o prazo total: com o prazo acabado, levanta `GitHubLento` sem chamar o `gh`.

`FakeGitHub.get_varios` (em `tests/esteira/fake_github.py`): em série, na ordem, registrando cada chamada como o `get` faz.

### A coleta em duas etapas

**Etapa 1, chamadas únicas, num lote só de `get_varios`** (ordem): último build e link do dia; milestones; PRs abertos; issues `decisao` abertas; **todas as issues abertas** (`p.abertas` fica preenchido aqui, não mais no fim); as listas por etiqueta restrita. Só fica em série o que depende de resposta anterior: as issues da sprint, que dependem do milestone, vêm logo depois do lote. Se o lote falhar por lentidão, vale o comportamento de hoje: falha no build, no link, nos milestones ou nos PRs vira `p.erro` (aparece o que já veio: build, link e andamento da sprint); falha só nas issues `decisao`, nas issues abertas ou nas listas por etiqueta deixa de fora a parte delas (`pedidos de resposta`, `estrutura das issues`, `alertas de etiquetas`), como hoje acontece com os pedidos e a validação (as listas por etiqueta, antes, viravam `p.erro`).

**Paginação:** toda lista com `per_page=100` (issues abertas, PRs abertos, issues da sprint, issues `decisao`, listas por etiqueta) segue para a página seguinte (`&page=N`) enquanto a última vier cheia; a primeira página vai no lote da Etapa 1 e as seguintes depois, num lote por rodada. Página seguinte lenta, ou issues da sprint lentas: fica o que já veio e o aviso diz o que faltou (`issues abertas`, `PRs abertos`, `issues da sprint`, `pedidos de resposta`, `alertas de etiquetas`). No máximo `TETO_DE_PAGINAS = 20` páginas por lista (passando disso, fica o que veio e o aviso diz). As chamadas de lista (Etapa 1 e páginas seguintes) usam `LIMITE_DE_LISTA = 25` s por chamada, sempre dentro do que resta do prazo; as por item continuam com o limite do cliente.

**Etapa 2, lotes** (ordem de importância):
1. comentários dos pedidos de resposta e das issues `decisao` da sprint;
2. commits dos PRs cujo autor (`user.login`) **não** é o John (para esses a origem já é `john` sem chamada);
3. comentários dos PRs **que precisam**: os que têm etiqueta `homologacao`, `homologado`, `aprovado-arthur` ou `refazer`, e os de origem `john`. Os outros ficam com lista de homologações vazia;
4. `sub_issues` dos épicos e histórias abertos (validação de estrutura), só dos que têm `sub_issues_summary.total` maior que zero na lista de issues abertas (sem o campo, busca como antes);
5. `events` dos itens com etiqueta restrita (e os comentários que `_alertas_de_labels` ainda precise).

### Quando o prazo acaba mesmo assim

Cada lote que não termina por `GitHubLento` deixa de fora só a parte dele; o que já foi coletado aparece. O painel guarda o que faltou (`p.faltou: list[str]`, com nomes para gente: `pedidos de resposta`, `origem dos PRs`, `homologações dos PRs`, `estrutura das issues`, `alertas de etiquetas`), e o aviso passa a dizer, por exemplo: `Coleta incompleta (GitHub lento): ficou de fora homologações dos PRs, estrutura das issues`. O aviso antigo `Validação incompleta (GitHub lento)` é trocado por esse nos dois comandos. `GitHubIndisponivel` que não é lentidão (sem login, fora do ar) continua como hoje (`p.erro`).

## Review Focus

- 50 PRs abertos, 2 em homologação, nenhum do John: os comentários são pedidos só para os 2, e a ordem das chamadas põe pedidos e issues abertas antes de qualquer chamada por PR.
- Prazo que acaba no meio do lote de commits: `p.pedidos`, `p.abertas` e os alertas de pedidos continuam preenchidos; o aviso diz o que faltou; nada quebra na hora de desenhar.
- PR aberto pela conta do John: nenhuma chamada de commits para ele, origem `john`, e os comentários dele são buscados.
- PR do John detectado só pela marca `Feito-por: John` num commit: continua detectado.
- `get_varios`: ordem das respostas, 404 no meio, exceção no meio, lista vazia, prazo acabado antes de começar.
- A saída dos dois comandos, com o mesmo `FakeGitHub` de um teste de hoje, é igual à de antes (fora o aviso novo).

---

## Task 1 · `get_varios` no cliente

**Arquivos:** `tools/esteira/github.py`, `tests/esteira/fake_github.py`; testes em `tests/esteira/test_github.py`.

**Testes** (com o executor falso que os testes de hoje usam): ordem preservada; 404 vira `None`; lista vazia não chama o executor; um caminho só não cria pool; exceção de uma chamada é levantada (a primeira na ordem); prazo acabado levanta `GitHubLento` sem chamar; nunca mais de `CHAMADAS_EM_PARALELO` ao mesmo tempo (teste com um executor falso que conta as chamadas em curso usando uma barreira ou trava, sem `sleep`).

## Task 2 · Coleta em duas etapas, com menos chamadas

**Arquivos:** `tools/esteira/painel.py`; testes em `tests/esteira/test_painel.py`.

**Testes:** os do Review Focus sobre ordem e quantidade de chamadas (o `FakeGitHub` já guarda a lista das chamadas); PR do John pelo autor sem chamada de commits; PR do John pela marca no commit; PR sem etiqueta de homologação fica sem chamada de comentários e com homologações vazias; `p.abertas` preenchido mesmo quando o lote de `sub_issues` falha; os testes de hoje que fixam a ordem antiga das chamadas são atualizados (liste cada um, com o que media antes e o que mede agora).

## Task 3 · O aviso que diz o que faltou

**Arquivos:** `tools/esteira/painel.py`, `tools/esteira/cli.py`; testes em `tests/esteira/test_painel.py` e `tests/esteira/test_cli.py`.

**Testes:** prazo acabando em cada um dos cinco lotes → `p.faltou` com o nome certo e os anteriores preenchidos; o texto do aviso no `painel` e no `pendencias`; sem falta, nenhum aviso; `GitHubIndisponivel` que não é lentidão continua em `p.erro` com o texto de hoje.

## Task 4 · Medir de verdade e documentar

- Rodar, a partir desta pasta, `python tools/esteira.py painel --pessoa Arthur` e `python tools/esteira.py pendencias --pessoa Arthur`, três vezes cada, medindo o tempo (`time`), e colar no relatório a saída inteira da última e os três tempos. Antes da mudança (na `main`): cerca de 40 s e "GitHub lento". Se ainda aparecer aviso de coleta incompleta, diga qual lote faltou e quantas chamadas a coleta fez (conte com um contador temporário, que não fica no código).
- Rodar também com `--pessoa John`.
- Cabeçalho de `tools/esteira/github.py`: dizer que há busca em lote, com o limite de chamadas em paralelo e o porquê (REST, sem GraphQL).
- `docs/TUTORIAL.md`: se houver texto sobre "GitHub lento" ou "Validação incompleta", atualizar para o aviso novo.
