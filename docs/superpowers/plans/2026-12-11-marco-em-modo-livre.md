# Dentro do marco, pedir e executar; aprovação só na release — plano de implementação (#261)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** dentro do marco, o Arthur e o John pedem e o agente executa numa linha única com link fixo; a ferramenta reconhece o PR do marco, para de exigir autorização e de invalidar o que o John faz, e a aprovação fica só na release.

**Architecture:** o PR do marco é reconhecido pela branch (`versao-em-teste/`). As regras (`regras.py`, `homologacao.py`) tratam esse PR à parte: homologação dos dois vale e as duas são exigidas para o merge. O painel e o `testar` mostram a versão em teste lendo os campos novos de "Marco atual" no roadmap. Os textos e uma skill nova (`ajustar`) ensinam o caminho ao agente.

**Tech Stack:** Python 3 só com a biblioteca padrão (`tools/esteira/`), `unittest` em `tests/`, skills em Markdown.

**Spec:** `docs/superpowers/specs/2026-12-11-marco-em-modo-livre-design.md`

**Levantamento (com arquivo:linha de cada ponto; leia a seção indicada em cada tarefa):** `docs/superpowers/specs/2026-12-11-marco-em-modo-livre-levantamento.md`

## Restrições globais
- Tudo em português. A palavra que nomeia ciclos com prazo, proibida pelo teste de guarda (`tests/esteira/test_sem_sprint.py`), não aparece em nenhum arquivo vivo.
- TDD: cada teste novo ou alterado é visto falhando antes do código. Suíte: `python -m unittest discover -s tests -t .`, inteira e verde ao fim de cada tarefa.
- Só biblioteca padrão; nenhuma dependência nova.
- Prefixo da branch do marco: `versao-em-teste/` (uma constante só, em `regras.py`). Valores de hoje, que entram só no roadmap: branch `versao-em-teste/marco-1`, PR `#265`, link `https://arthurfjadecastro.github.io/towerdefense/teste/`, issue da release `#264`.
- Etiquetas restritas depois da mudança: `aprovado-arthur` e `refazer`. `pronto-para-agente` deixa de ser restrita.
- Para PR que NÃO é o do marco, as regras de homologação e de merge ficam exatamente como estão hoje.
- Não mudam: `aprovar` só do Arthur e só no PC, as travas `TD_AGENTE`, pedidos de resposta, `configurar`, o fluxo de publicação (`.github/`), o hook de briefing.
- Consultas ao GitHub que a nuvem pode recusar (páginas de teste, execuções) continuam opcionais: falha delas vira aviso curto, nunca derruba o painel (como no conserto do #228).
- Nenhuma skill usa `gh issue|pr list|view|create|edit|close|merge|comment|status` nem `gh repo view` (há teste de guarda); skills usam `gh api`.
- O tutorial mantém os títulos que o teste de âncoras exige, inclusive "Regra de ouro".
- A fotografia `tests/esteira/saida_cenario_coleta.txt` é atualizada quando uma linha do painel muda, conferindo a diferença linha a linha.
- Commits citam `(#261)` e terminam com `Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>`.

## Foco da revisão
- Um PR comum aberto pelo John (por exemplo uma mudança na esteira) continua precisando da homologação do Arthur, e a homologação do John nele continua sem valer: a exceção é só o PR do marco.
- O merge do PR do marco é recusado com a homologação de um só, com homologação de versão antiga (qualquer push novo invalida as duas) e com veredito "não homologo" de qualquer um dos dois.
- Uma conta que não é da equipe não consegue homologar o PR do marco; a conta conhecida continua mandando no nome declarado.
- PR com mais de 100 commits: a versão em teste, a origem e a validade da aprovação saem certas.
- Com o roadmap sem os campos novos, ou com a consulta da checagem recusada, o painel e o `testar` continuam funcionando e dizem o que faltou.
- Nenhum texto vivo (CLAUDE.md, tutorial, roadmap, skills) ainda manda esperar autorização para executar dentro do marco, e nenhum promete algo que a ferramenta não faz.

---

### Task 1: regras do PR do marco, homologação dos dois e paginação dos commits

**Levantamento:** seções B(1), B(2), B(4) e "Outros pontos do código".

**Files:**
- Modify: `tools/esteira/regras.py`, `tools/esteira/homologacao.py`, `tools/esteira/acoes.py`, `tools/esteira/cli.py`, `tools/esteira/painel.py` (só a leitura paginada dos commits), `tools/esteira/github.py` se a paginação morar lá
- Test: `tests/esteira/test_regras.py`, `test_homologacao.py`, `test_acoes.py`, `test_cli.py`, `test_painel.py` (paginação)

**Interfaces:**
- Produces (em `regras.py`): `PREFIXO_DA_VERSAO_EM_TESTE = 'versao-em-teste/'`; `e_pr_do_marco(pr: dict) -> bool` (verdadeiro quando a branch de origem do PR, `pr['head']['ref']`, começa com o prefixo; falso se o campo faltar); `LABELS_RESTRITOS` sem `pronto-para-agente`; `pode_fazer_merge(...)` com um parâmetro a mais dizendo se é o PR do marco (nome a seu critério, com valor padrão que preserva todas as chamadas de hoje).
- Produces: uma função única para ler TODOS os commits de um PR, paginando de 100 em 100, usada por `cli._linha_versao`, `acoes.aprovar` e `painel` (onde hoje há `pulls/N/commits?per_page=100`).

- [ ] **Step 1: testes de regra que falham.** `e_pr_do_marco` (branch do marco; outra branch; branch `versao-em-teste` sem a barra; campo faltando). `label_valido('pronto-para-agente', <conta do John>)` passa a ser verdadeiro; `aprovado-arthur` e `refazer` continuam só do Arthur.
- [ ] **Step 2: testes de homologação que falham.** No PR do marco com commits `Feito-por: John`: a homologação do John vale (ganha `homologado` como a do Arthur ganharia) e a do Arthur também. Num PR comum de origem John: tudo como hoje (a do John "não vale").
- [ ] **Step 3: testes de merge que falham.** PR do marco: só a do Arthur → recusado, com motivo dizendo que falta a do John; só a do John → falta a do Arthur; as duas positivas na versão atual → pode; uma delas de versão antiga → recusado; uma "não homologo" → recusado; "homologo com ressalvas" conta como positiva (como hoje). PR comum: os testes existentes continuam passando sem mudança.
- [ ] **Step 4: testes de paginação que falham.** PR com 150 commits (duas páginas): a versão em teste é o commit mais novo de todos; a origem enxerga um `Feito-por: John` que está na segunda página; o `aprovar` usa o último commit real para validar a aprovação.
- [ ] **Step 5: implemente** até a suíte inteira ficar verde. Ajuste os testes antigos que afirmavam `pronto-para-agente` como restrita (lista no levantamento, B(1)) para a regra nova, sem apagar o que ainda vale para `aprovado-arthur` e `refazer`.
- [ ] **Step 6: commit** `Esteira: no PR do marco a homologação dos dois vale e é exigida; autorização deixa de ser restrita (#261)`.

### Task 2: painel, pendências e `testar` mostram a versão em teste e param de cobrar autorização

**Levantamento:** seções B(3), B(6), "Outros pontos do código", D (o conserto do #228) e E (a fotografia).

**Files:**
- Modify: `tools/esteira/painel.py`, `tools/esteira/cli.py`
- Test: `tests/esteira/test_painel.py`, `test_cli.py`, `tests/esteira/saida_cenario_coleta.txt`

**Interfaces:**
- Consumes: `regras.e_pr_do_marco`, a leitura paginada dos commits, `ler_marco` (que já lê qualquer `- Campo: valor` da seção "Marco atual" do roadmap).
- Produces: o painel com a linha `VERSÃO EM TESTE     <link> · <estado>` logo depois de `NOVO PARA TESTAR`, onde `<link>` é o campo `Link` de "Marco atual" e `<estado>` vem da última execução do fluxo do jogo na branch do campo `Branch` ("testes passando", "testes falhando: o link está na versão anterior", "publicando", ou "estado não pôde ser buscado"). Sem os campos no roadmap, a linha não aparece. O `testar` mostra a mesma informação antes das outras.

- [ ] **Step 1: testes que falham, autorização.** O alerta "Label pronto-para-agente no #N foi colocado por … e será ignorado" não existe mais (para `aprovado-arthur` e `refazer` continua). `pronto-para-agente` posta pelo John conta na "próxima da fila". Nenhuma história `refinando` gera item "Autorizar" em "esperando você".
- [ ] **Step 2: testes que falham, PR do marco.** O PR do marco com commits do John NÃO gera "Revisar o PR do John" para o Arthur nem "Ver o que espera o Arthur" para o John. Com a etiqueta `homologacao` no PR do marco, os DOIS recebem "Homologar" enquanto cada um não tiver homologado a versão atual. Um PR comum do John continua gerando "Revisar o PR do John".
- [ ] **Step 3: testes que falham, versão em teste.** As quatro situações do estado; roadmap sem `Link`; consulta de execuções recusada (HTTP 403) vira "estado não pôde ser buscado" sem derrubar nada; o `testar` mostra o link do marco em primeiro lugar, para o Arthur e para o John.
- [ ] **Step 4: implemente**; atualize a fotografia conferindo cada linha que mudou e diga no relatório quais mudaram.
- [ ] **Step 5: suíte inteira; commit** `Esteira: o painel mostra a versão em teste do marco e para de cobrar autorização (#261)`.

### Task 3: link de teste fixo e genérico (`teste/`)

**Pedido do Arthur (11/12/2026):** o link do marco não deve levar o número do PR. O PR do marco passa a publicar na pasta `teste/` do site, e o endereço fica o mesmo em qualquer marco.

**Files:**
- Modify: `.github/workflows/jogo.yml`, `.github/scripts/publicar-pages.sh`, `.github/scripts/testar-publicar-pages.sh`
- Modify: `tools/esteira/` só se algum texto ou teste da tarefa 2 supuser `pr-N` no link do marco (o painel lê o link do roadmap; não monta o endereço)

**Interfaces:**
- Produces: `publicar-pages.sh` aceita três destinos: `raiz`, `pr-<N>` e `teste`. A publicação da raiz preserva `teste/` além de `pr-*/`. `--remover teste` apaga só a pasta `teste/`. No fluxo, para PR cuja branch de origem começa com `versao-em-teste/`, `DESTINO` é `teste` e `ROTULO` é `teste` (no job de publicar e no de limpar, e nos grupos de concorrência); para os outros PRs e para a versão principal, tudo como hoje.

- [ ] **Step 1: testes do script que falham** (`testar-publicar-pages.sh`, no estilo dos casos que já existem): publicar em `teste` cria e troca só `teste/`; publicar a raiz depois preserva `teste/` e as `pr-*/`; publicar `pr-7` não toca em `teste/`; `--remover teste` apaga só `teste/`; destino inválido (`testes`, `teste/x`, `pr-`, vazio) continua recusado com a mensagem de destino inválido, agora citando os três destinos.
- [ ] **Step 2: implemente** no script e rode os testes do script.
- [ ] **Step 3: fluxo.** Em `jogo.yml`, as expressões de `DESTINO`, `ROTULO` e dos grupos de concorrência usam `startsWith(github.head_ref, 'versao-em-teste/')` para escolher `teste`; no job `limpar`, o mesmo. Não mude gatilhos, permissões nem a ordem `publicar` depois de `testes`. Confira a sintaxe do YAML (por exemplo carregando o arquivo com um leitor de YAML, se houver um disponível sem instalar nada; senão, releia com cuidado e diga no relatório que não foi validado por máquina).
- [ ] **Step 4: o rodapé do jogo.** O texto do rodapé vem do terceiro argumento do script (`"$ROTULO ${COMMIT::7}"`) ou de outro lugar? Descubra e diga no relatório o que o rodapé vai mostrar na pasta `teste/` (o esperado é a versão e o código curto do commit, como hoje).
- [ ] **Step 5: suíte da esteira inteira e os testes dos scripts; commit** `Publicação: o PR do marco publica no link fixo teste/ (#261)`.

### Task 4: textos, roadmap e a skill `ajustar`

**Levantamento:** seções A (inteira), E e F(i), F(iii).

**Files:**
- Create: `.claude/skills/ajustar/SKILL.md`
- Modify: `CLAUDE.md`, `docs/TUTORIAL.md`, `docs/ROADMAP.md`, `.claude/skills/{novo,scrum-master,homologar,aprovar,testar,menu,pendencias,briefing,progresso,fechar-marco,ajuda}/SKILL.md` (só onde a frase contradiz a regra nova)
- Test: `tests/esteira/test_cli.py` (classe das skills e do tutorial), `tests/esteira/test_sem_sprint.py` se precisar de caso novo

**Interfaces:**
- Consumes: a linha `VERSÃO EM TESTE` do painel e o comportamento das tarefas 1 e 2 (os textos descrevem o que a ferramenta faz de verdade).
- Produces: em `docs/ROADMAP.md`, seção "Marco atual", os campos `- Branch: versao-em-teste/marco-1`, `- PR: #265`, `- Link: https://arthurfjadecastro.github.io/towerdefense/teste/`, `- Release: #264`.

- [ ] **Step 1: testes que falham.** A skill `ajustar` existe, com `name: ajustar`, descrição entre aspas simples com os gatilhos ("ajustar", "ajuste", "aumente", "diminua", "mude", "troque", "deixe mais", "pode mudar"), sem `disable-model-invocation`, e o corpo cita a seção "Marco atual" do roadmap e `git pull --rebase`. O roadmap tem os quatro campos novos em "Marco atual". O `CLAUDE.md` tem `ajustar` na tabela de comandos. Nenhum arquivo vivo contém mais "Só o Arthur autoriza" nem manda pôr ou esperar `pronto-para-agente` para executar dentro do marco (teste de guarda novo, com a lista de frases proibidas).
- [ ] **Step 2: `ajustar/SKILL.md`.** Passos, nesta ordem: (1) quem está pedindo (Arthur ou John); (2) ler Branch, PR, Link e Release em "Marco atual"; (3) trazer a branch do marco (`git fetch`, ir para ela, `git pull --rebase`); (4) classificar o pedido: ajuste de número, dado ou texto; mecânica nova; ou fora do marco (aí é a skill `novo`, como futuro); na dúvida entre as duas primeiras, mecânica nova; (5) caminho curto: mudar o teste, ver falhar, mudar o dado, rodar a suíte (onde houver Godot; na nuvem a prova é a checagem do GitHub); mecânica nova: desenho de poucas linhas no chat, confirmado por quem pediu, testes primeiro, uma revisão; (6) commit em palavras de jogador, com `Pedido de: <pessoa>`, citando a issue da release, e `Feito-por:` na nuvem; (7) `git pull --rebase` e push, sem push forçado; conflito que não souber resolver: parar e avisar; se o push direto for recusado na nuvem, enviar para a branch da sessão, abrir pela API um PR para a branch do marco e fazer o merge dele quando a checagem passar; (8) esperar a checagem do commit (`gh api repos/<repo>/commits/<sha>/check-runs`) e dizer: passou e o link está atualizado (com o código da versão que aparece no rodapé), ou falhou e o link continua na versão anterior (e consertar ou desfazer); (9) dizer o que foi testado e como, e o que não foi. Número e regra de jogo pedidos pelo Arthur que mudem decisão do John: executar e avisar o John no commit (a voz final das regras é dele).
- [ ] **Step 3: `CLAUDE.md`.** Regra de ouro nova (dentro do marco os dois pedem e o agente executa na branch do marco; merge na versão principal só do Arthur, na release, depois da homologação dos dois; mudança na esteira passa pelo Arthur). Tabela de comandos com `ajustar`. Processo: as linhas do caminho curto e da mecânica nova; o resto da tabela vale para mecânica nova, para a esteira e para o que não é do marco. Regras: o commit de ajuste cita a issue da release; o push na branch do marco faz parte do ajuste; depois de cada merge de esteira na versão principal, trazê-la para a branch do marco.
- [ ] **Step 4: `docs/ROADMAP.md` e `docs/TUTORIAL.md`.** Roadmap: os campos de "Marco atual"; a fila (não é mais porta de entrada: é o que alguém marcou como próximo); o fechamento do marco com a release (etiqueta `homologacao` no PR do marco, homologação dos dois, `aprovar` do Arthur, fechar as histórias contidas). Tutorial: as seções da tabela A do levantamento, mantendo os títulos exigidos; o que o John pode fazer agora; como o trabalho dele chega ao link.
- [ ] **Step 5: as outras skills**, só nas frases que contradizem a regra nova (lista no levantamento, A): `novo` (ideia do marco atual vai para `ajustar`; o resto continua virando issue), `scrum-master` e `menu` (o daily não cobra mais autorização; mostra a versão em teste), `homologar` e `aprovar` (valem para a release do marco e para PRs da esteira), `testar`, `pendencias`, `briefing`, `progresso`, `fechar-marco` (os passos da release), `ajuda`.
- [ ] **Step 6: suíte inteira; commit** `Esteira: regra nova nos textos e a skill ajustar (#261)`.
