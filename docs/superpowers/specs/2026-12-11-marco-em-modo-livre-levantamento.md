# Levantamento para a #261: pedir no chat, um link do marco, aprovação só na release

Só leitura. Worktree `C:/sistemas/towerdefense-194`, em `origin/main` = `7af0139` (destacado). Nada foi editado: `git status` está limpo. A suíte da esteira roda verde agora: `python -m unittest discover -s tests -t .`, **698 testes OK**. Também li o GitHub só com GET (PRs abertos, proteção do `main`, Pages, gh-pages).

Fatos do GitHub que pesam no plano:
- **A pilha de hoje tem 14 PRs**, do #215 (`marco-1/a1-…` → `main`) até o #263 (`marco-1/a14-sem-bandeira-nas-regras` → `a13`). Todos foram abertos pela conta do Arthur. Do `main` ao topo da pilha há **97 commits**, todos com autor `ravin`, nenhum com `Feito-por: John`.
- **O `main` tem 2 commits que a pilha não tem**: `936ac11` (#228) e `7af0139` (GDD #134). Um `git merge-tree` do `main` com o topo da pilha dá **sem conflito**.
- **Proteção atual do `main`**: check `testes` obrigatório (só para quem não é admin), 1 aprovação de dono do código (`CODEOWNERS`: `* @arthurfjadecastro`), `enforce_admins=false`, sem push forçado.
- **Squash com mensagens**: o squash usa `COMMIT_MESSAGES`, então a lista dos commits fica no corpo do commit do merge.
- **O site hoje**: a gh-pages tem a raiz (`main 7af0139`) e só a `pr-263`, cerca de 42 MB cada. O endereço do Pages é `https://arthurfjadecastro.github.io/towerdefense/`.

---

## A. Onde a regra antiga está escrita (texto)

### `CLAUDE.md`
| Linha | Frase | O que manda o agente fazer hoje |
|---|---|---|
| 22-24 | "**Só o Arthur autoriza (`pronto-para-agente`) e aprova.** John e o agente do PC nunca colocam `pronto-para-agente`, `aprovado-arthur` nem fazem merge. Ideia nova entra como issue (`entrada`/`futuro`), nunca direto para a execução." | Recusar executar o que não tem a etiqueta do Arthur; mandar todo pedido para issue |
| 32 | `novo` ativa com "quero adicionar… mudança" | "aumente o ouro em 30%" cai no `novo`, que vira issue `entrada` |
| 39 | `aprovar` "(só Arthur)" | Continua valendo (regra 6) |
| 48 | Scrum Master: "Dúvida que só um deles resolve vira proposta de `pedir`" | Pode transformar o pedido direto em pedido de resposta |
| 50-52 | "Todo trabalho segue o processo completo, inclusive tarefas que parecem pequenas… pular uma etapa só com pedido explícito, registrado na issue." | Brainstorming, plano e revisão em dois eixos até para mudar um número. Contradiz o caminho curto (regra 3) |
| 54-68 | Tabela do processo (brainstorming → writing-plans → subagent-driven → code-review → finishing-branch) | Idem |
| 74 | "Ideia nova não entra na fila de execução automaticamente: siga a tabela 'Quando chega uma ideia' do ROADMAP." | Manda para `entrada` e não executa |
| 75 | "a próxima atividade é a autorizada (`pronto-para-agente`)…" | A fila só anda com a etiqueta |
| 77 | "Commits citam a issue (`#12`)…" | Um ajuste pedido no chat não tem issue: o agente cria uma ou trava (ver dúvidas) |
| 79 | "Push, criar ou fechar issues e milestones: só quando pedido." | O push na branch do marco precisa entrar como parte do pedido de ajuste |

### `docs/TUTORIAL.md`
| Linha | Trecho | Efeito hoje |
|---|---|---|
| 18-30 | Esteira de 7 etapas: "3 Autorizar · O Arthur diz 'pode fazer'"; "6 Homologar… 7 O Arthur aprova… (merge)"; "Um PR só pede homologação depois…" | Homologação por PR |
| 43-51 | "1. Só entra issue aberta e autorizada pelo Arthur (`pronto-para-agente`)." | Fila |
| 55-65 | Seção **Regra de ouro**: tabela "John… Não pode: Autorizar, aprovar, fazer merge. Trabalho do John só o Arthur homologa"; "Se o John colocar uma etiqueta que é só do Arthur… ela é ignorada e aparece como alerta… conferido por máquina" | Toda a seção contradiz a regra nova. O **título "Regra de ouro" tem de ficar** (teste, ver E) |
| 76 | "Ela não muda quem autoriza e aprova (sempre o Arthur)." | — |
| 140 | "`PRÓXIMA DA FILA` … Só conta a autorização do Arthur: `pronto-para-agente` posto por outra conta é ignorado." | — |
| 163 | `tive uma ideia` "Não vai sozinha para a execução" | — |
| 167 | `homologar` "Conduz o teste do trabalho do Arthur" | — |
| 171 | "O que você **não** pode fazer: `aprovar` e colocar a etiqueta `pronto-para-agente`… Se a etiqueta for colocada por você, ela é ignorada." | — |
| 173-180 | Seção 6, "Como o seu trabalho chega ao GitHub": "Vai para uma branch… e vira um **PR**… o Arthur aprova antes de entrar no jogo" | Um PR por trabalho; muda para "uma branch e um PR do marco" |
| 206-207, 217-223 | Comandos `homologar` "(regra de ouro)", `aprovar` "Só o Arthur" e a tabela "Como o `aprovar` funciona" | O `aprovar` continua; o texto passa a falar da release |
| 227 | "Regra de ouro das ideias: o `novo` **nunca** manda nada direto para a execução… só é executada depois de refinada e autorizada pelo Arthur." | — |
| 243, 247 | Verbos da tabela: "Homologar, Revisar o PR do John… Autorizar" | Descrevem o que o painel mostra (ver B6) |
| 260, 263, 265, 278 | Etiquetas: `pronto-para-agente` "**Só o Arthur**"; `homologacao`; `refazer` "Arthur, ou uma homologação 'não'"; `aprovado-arthur` | — |
| 321-323 | "Uma história = um PR… Um PR que cita duas histórias é recusado" | Choca com o PR único do marco (ver B e G) |
| 397-404, 415-426 | Roteiros 1 e 3: "3. O Arthur autoriza com `pronto-para-agente`"; "3 · **Arthur** · Colocar `pronto-para-agente`. O John pede ao Arthur" | — |
| 428-453 | Roteiro 4: "Arthur ou John (trabalho do John: só o Arthur homologa)" e a tabela "Depois da homologação" | Homologação por item |
| 489-517 | PC 24h: "Desenvolver só o que o Arthur autorizou"; "uma trava bloqueia, nas sessões dele, qualquer comando que use as etiquetas de autorização ou faça merge" | **Essa trava não existe no repositório** (não achei hook nenhum que faça isso) |
| 525-527 | Rotina: "Ela entra na fila como `entrada`, não vai direto…"; "Terminou? Abra o PR citando a issue… depois peça `homologar`" | — |
| 549-554 | Problemas comuns: "Homologação 'não vale' para o PR · Só o Arthur homologa trabalho do John"; "Etiqueta ignorada, com alerta no menu"; "Nada acontece com `pronto-para-agente`" | — |

### `docs/ROADMAP.md`
| Linha | Trecho |
|---|---|
| 46-53 | "Marco atual" com Marco, Etiqueta, Objetivo e Sai quando. **Não tem campo de branch, de PR nem de link do marco** |
| 59-65 | A fila: "A próxima atividade é a issue aberta com `pronto-para-agente`…"; "Só o Arthur põe `pronto-para-agente`." |
| 87 | "É ajuste ou correção do marco atual · Entra na fila como `entrada`, é refinada e só é executada com `pronto-para-agente`" (é a linha que mais contradiz a regra nova) |
| 92-101 | Fechamento do marco: **não fala da homologação final da release nem do merge** |

### `docs/MVP_ESCOPO.md`
- 96: "Ideia nova que é ajuste ou correção do marco atual entra na fila como `entrada`, é refinada e só é executada com `pronto-para-agente`". Pela regra do CLAUDE.md:76, mudar este arquivo pede o "ok" registrado.
- 29: "cada PR tem o seu link em `/pr-<n>/`". Continua verdade.

### Skills (`.claude/skills/*/SKILL.md`)
| Skill:linha | Frase | Efeito hoje |
|---|---|---|
| `novo`:12 | "Nada vai direto para a execução: a issue entra na fila e só é executada depois de refinada e autorizada pelo Arthur (`pronto-para-agente`)." | O pedido direto vira issue e para |
| `novo`:3 | gatilhos "quero adicionar", "mudança" | Captura os pedidos de ajuste |
| `refinar`:8 | "Se `TD_AGENTE=1`, não refine" | Só vale para o agente do PC; não conflita |
| `aprovar`:8-12 | "Só o Arthur aprova… homologação válida… se chegar commit novo, é preciso homologar e aprovar de novo" | Compatível com a regra 6, se for usado só na release |
| `homologar`:16 | "Se disser que a homologação não vale para o PR, explique: só o Arthur homologa trabalho do John." | — |
| `homologar`:9 | questionário exige "Critérios de aceite" de **uma** issue citada pelo PR | O PR do marco não tem uma história só |
| `scrum-master`:17 | "Lembre a regra de ouro quando fizer diferença." | Cobra a regra antiga |
| `scrum-master`:22 | "Surgiu dúvida que só um stakeholder resolve? … proponha criar um pedido (skill `pedir`)" | Pode virar trava no ajuste direto |
| `scrum-master`:33-34 | "Não escreve nada sem o 'sim'… não autoriza (`pronto-para-agente`), não aprova." | O "não aprova" continua; o resto muda |
| `menu`:14 | opções "Ver o que espera o Arthur, Revisar PR do John" | Vêm do painel (B6) |
| `pendencias`:10 | "história autorizada que depende de algo aberto" | Vem do painel |
| `testar`:11 | "Depois posso conduzir a homologação (diga 'homologar')" | Homologação por item |
| `briefing`:22 | "a próxima da fila do painel" | Vem do painel |
| `progresso`:13 | "Homologação do Marco N: quantas dessas histórias já foram testadas e aprovadas por gente" | Passa a ficar em 0 até a release |
| `fechar-marco`:8-31 | Não tem passo de homologação final nem de merge da release | Falta o passo novo |
| `pedir`:8, `responder`:8 | `TD_AGENTE=1` não responde nem registra | Não conflita |
| `ajuda` | Sem frase da regra antiga; a saída vem de `cli._ajuda` | — |

### Hooks e settings
- `.claude/hooks/briefing.py`: **não tem texto da regra antiga**. Ele faz o fetch de todas as branches (55-59), identifica a pessoa por `gh api user` (276-277) e lê o `Feito-por` (107-131). Monta o painel (154-164), que traz os alertas de B.
- `.claude/settings.json`: um só hook, `SessionStart` → `briefing.py --hook`. `deny`: `git push --force`/`-f`, `reset --hard`, `clean -f`, `branch -D`, `rm -rf`, `.env`. **Não bloqueia push comum.**

---

## B. Onde a regra antiga é imposta por código (`tools/esteira/`)

**(1) `pronto-para-agente` de outra conta ignorado e virando alerta**
- `regras.py:19`: `LABELS_RESTRITOS = {'pronto-para-agente','aprovado-arthur','refazer'}`. Em `regras.py:29-37`, `label_valido` devolve `actor == ARTHUR` para as restritas; o `refazer` só passa via "não homologo".
- `painel.py:229-239` busca as issues abertas de cada etiqueta restrita.
- `painel.py:458-497` (`_alertas_de_labels`) lê os eventos `labeled`. Quando a última conta não é válida, gera "Label X no #N foi colocado por Y e será ignorado"; se a etiqueta é `pronto-para-agente`, faz `p.autorizacoes_ignoradas.add(n)` (495-496). O campo é declarado em `painel.py:52`.
- **Onde aparece**: `renderizar` mostra `p.alertas` **para as duas pessoas** (`painel.py:915`). `esperando` só põe `p.alertas` na lista do Arthur (`painel.py:748-749`). Logo, o painel e o menu do John mostram o alerta e as pendências dele não. A fotografia `tests/esteira/saida_cenario_coleta.txt` confirma: "ALERTA Label aprovado-arthur no #24 … será ignorado" aparece em `painel John`.
- Testes:
  - `test_regras.py`: `TestRegras.test_label_restrito_so_vale_do_arthur` (18), `test_refazer_aceito_por_veredito_nao` (24); `TestOrigemELabels.test_label_desconhecido` (140) e `test_arthur_aplicando_refazer` (143); `TestCamadas.test_labels_novos_validos_e_nao_restritos` (188-196).
  - `test_painel.py`, `TestEsperando`: `test_label_invalido_vira_alerta` (150), `test_label_do_arthur_nao_alerta`, `test_refazer_do_nao_homologo_do_john_nao_alerta`, `test_refazer_do_john_sem_nao_homologo_alerta` (175), `test_ideia_nova_fora_do_marco_tambem_alerta` (185), `test_uma_busca_por_label_restrito`.
  - `test_painel.py`, outras classes: `TestColetaEmDuasEtapas.test_refazer_busca_os_comentarios_que_o_lote_de_homologacoes_nao_trouxe` (1546), `TestPaginacao.test_todas_as_listas_de_100_sao_paginadas` (1763-1775) e `TestFotografiaDaSaida` (1435) com `saida_cenario_coleta.txt`.

**(2) "Só o Arthur homologa trabalho do John"**
- `homologacao.py:219-226` (`_veredito_positivo`) faz `aceita = h.pessoa == 'Arthur' if origem == 'john' else …`. Sem isso, a resposta é "Esta homologação não vale para este PR: só o Arthur homologa trabalho do John." O comentário é gravado mesmo assim; só a etiqueta `homologado` não entra.
- A origem vem de `regras.py:40-62`, `origem_do_pr`: é `'john'` se o PR foi aberto pelo John, se algum commit tem login ou nome "John…", ou se algum commit traz `Feito-por: John`. Com o PR único do marco, **basta um commit do John para o PR inteiro virar "do John"**.
- Quem chama: `cli.py:229-235` (`_cmd_homologar`).
- Testes:
  - `test_homologacao.py`, `TestHomologacao`: `test_john_nao_homologa_pr_do_john` (113), `test_john_homologa_pr_do_agente`, `test_arthur_homologa_pr_do_john` (124).
  - `test_cli.py`: `TestCli.test_homologar_pr_aberto_pelo_john_e_do_john` (571-585).
  - A origem: `test_regras.py` `test_origem_do_pr` (28) e `TestOrigemELabels` (114-134); `test_painel.py` 1493-1513 e 1615.

**(3) A próxima da fila só conta a autorização do Arthur**
- `painel.py:842-849` (`_autorizadas_da_fila`) exclui `p.autorizacoes_ignoradas`. Em `painel.py:852-856` fica `proxima_da_fila`; em `859-865`, `_proxima_confiavel` esconde a linha se faltaram os alertas de etiquetas. A linha "PRÓXIMA DA FILA … nenhuma atividade autorizada" sai de `painel.py:898-906`.
- Testes em `test_painel.py`, `TestFilaPorEtapa` (793-948): `test_proxima_da_fila_*` (810-851), `test_painel_sem_autorizada_diz_nenhuma_atividade_autorizada` (866), `test_autorizacao_do_john_nao_conta_na_proxima` (909), `test_so_a_autorizacao_do_john_e_nenhuma_atividade_autorizada` (917), `test_sem_os_alertas_de_etiquetas_a_proxima_some_e_a_fila_fica` (921), `test_proxima_some_se_a_dependencia_nao_deu_para_conferir` (929) e `test_coleta_incompleta_esconde_as_duas_linhas` (942).

**(4) O `aprovar` exige homologação válida e o Arthur**
- `acoes.py:69-106`:
  - `pessoa != 'Arthur'` → "Só o Arthur pode aprovar."
  - `TD_AGENTE` recusa.
  - Na nuvem (`local=False`) só põe `aprovado-arthur`.
  - No PC confere: suíte verde, aprovação depois do último commit (`quem_aprovou`, 36-59) ou conta confirmada (`_login_confirmado`, 62-66), e `pode_fazer_merge`. Depois faz o merge **squash** com o `sha` travado.
- `regras.py:115-142` (`pode_fazer_merge`): só contam homologações do `head_sha`. Com origem `john`, é preciso a homologação do Arthur. **Não exige a homologação dos dois**: a regra 6 ("homologação final pelos dois") não é imposta.
- Testes:
  - `test_acoes.py`: `TestAprovar` (216-303, inclusive `test_agente_do_pc_nao_aprova` em 298), `TestOrigemNoAprovar.test_pr_aberto_pelo_john_exige_o_arthur` (306) e `TestVersaoDoAprovar` (318-422).
  - `test_regras.py`: `TestRegras.test_merge` (52), `test_r4_origem_john_aceita_arthur_da_nuvem_com_label` (75), `test_r5_origem_john_so_arthur_desbloqueia` (97) e `TestVersao` (147-168).
- **Compatível com a regra 6: não precisa mudar.**

**(5) `TD_AGENTE`**
- Onde está: `acoes.py:72` (aprovar), `125` (refinar), `190-191` e `301` (responder), `352` (registrar-decisão); `homologacao.py:181`; `cli.py:209`. O `pedir` não checa (`acoes.py:206`).
- É a trava do "agente do PC" (PC 24h, que ainda não existe). Uma sessão na nuvem ou no chat não define `TD_AGENTE`, então isso **não trava a regra nova**.
- Testes: `test_acoes.py` 190, 298, 474, 550 e 608; `test_cli.py` 94, 587, 600, 714 e 747; `test_homologacao.py` 224.

**(6) Linhas do painel, das pendências e do briefing que cobram "Autorizar" e "Homologar" por item**
- `painel.py:764-791` (`_esperando`):
  - Arthur: "Revisar o PR do John" para cada PR de origem john sem homologação do Arthur **na versão atual** (`_prs_do_john_esperando`, 537-546); "Homologar" para PR com `homologacao`; "Autorizar" para história `refinando` com critérios e sem bloqueio (778-780).
  - John: "Ajustar o seu PR" quando há `refazer`.
- `painel.py:808-827` (`montar_menu`): "Revisar PR do John" (Arthur) e "Ver o que espera o Arthur" (John).
- `painel.py:616-624`: alerta "autorizada, mas depende de #n". Em `painel.py:679-680`, `_ETAPAS_DO_AGENTE`.
- **Com um PR do marco que leva commits do John, o Arthur vai ter sempre "Revisar o PR do John" e o John sempre "Ver o que espera o Arthur"**: cada push zera a homologação da versão.
- Testes em `test_painel.py`:
  - `TestMenu.test_pr_do_john_no_topo_para_arthur` (70) e `test_john_nunca_ve_aprovar` (125).
  - `TestEsperando` 200, 223, 229 e 236 (`test_so_historia_e_oferecida_para_autorizar`).
  - `TestDependencias` 576-582; `TestConfiancaR3NoPainel.test_homologacao_forjada_nao_tira_pr_do_john_da_revisao` (689); `TestDependenciaFalhaFechado` 705; `TestFilaPorEtapa` 874.
  - `TestItensComCamposDaTabela` 1134, 1139 e 1151; `TestAtribuidas` 1236; `TestColetaEmDuasEtapas` 1504-1513; `TestEsperandoOlhaTodasAsAbertas` 1896 e 1903; e a fotografia.

**(7) Métricas que dependem de `pronto-para-agente`**
- `metricas.py:84-99` (`_fluxo`): o tempo de fluxo vai do último `pronto-para-agente` **posto pelo ARTHUR** até o merge. Sem a etiqueta, vira "sem dados", sem quebrar nada.
- `metricas.py:102-111` (homologação de primeira, pelos eventos `refazer` por PR) e `69-72` (PRs mesclados que citam issues do marco): com um PR só, a amostra é 1.
- `progresso.py:14-15` e `62-63`: "entregues" são as histórias com `testes-automaticos`, `homologacao`, `homologado` ou `aprovado-arthur`; "homologadas", as com `homologado`, `aprovado-arthur` ou fechadas. O ANDAMENTO do painel (`painel.py:907-910`) só conta as **fechadas**, que fecham no merge da release.
- Testes: `test_metricas.py` `TestCalcular.test_fluxo_usa_ultimo_pronto_valido_antes_do_merge` (125), `test_homologacao_primeira_conta_refazer_removido` e `TestSemDados.test_janela_nao_tem_fim` (243-255); `test_progresso.py` `TestHistorias` (66-122).

**Outros pontos do código que pesam no PR único**
- `cli.py:151-164` (`historia_do_pr`): o questionário e o `homologar` **recusam um PR que cita duas ou mais histórias** ("Um PR, uma história"), e também um PR sem `Closes #n` (`cli.py:181-183`, `229`). Testes: `UmaHistoriaPorPR` em `test_cli.py`; `issues_citadas` em `test_regras.py` (295).
- `cli.py:170-175`, `acoes.py:83` e `painel.py:408` leem `pulls/N/commits?per_page=100` **sem paginar**. O topo da pilha já tem 97 commits. Passando de 100, a "Versão em teste" e o "aprovado depois do último commit" podem sair errados, porque pegam o mais novo entre os 100 primeiros.
- `cli.py:101-120` (`_testar`) mostra a "Versão do dia" (raiz do Pages, isto é, o `main`) e, para PRs com `homologacao`, o **link da página do PR no GitHub**. **Nenhum código monta o link `…/pr-N/`.**
- `painel.py:234`: o "último build" é só `runs?…&branch=main`. Uma falha do build na branch do marco **não aparece** no painel nem em "Ver o que quebrou".

---

## C. Publicação (`.github/workflows/jogo.yml` e `.github/scripts/publicar-pages.sh`)

- **O link só publica com os testes verdes?** Sim. Em `jogo.yml:64-65`, `publicar` tem `needs: testes`. O `if:` (66-69) não usa função de status, então o GitHub aplica `success()` sozinho: se o `testes` (GUT e testes dos scripts, 24-62) falha ou é cancelado, o `publicar` não roda. Ressalva: **a suíte Python da esteira (`testes.yml`) não segura a publicação**, porque é outro workflow. Os dois jobs se chamam `testes`, e `regras.suite_verde` exige os dois verdes.
- **Push novo na mesma branch republica a mesma `pr-N`?** Sim. O gatilho é `pull_request` com `synchronize` (`jogo.yml:7-8`), `DESTINO: pr-{número do PR}` (80), e o script troca só a pasta `pr-N/` (`publicar-pages.sh:119-123`). Commit e push sem PR aberto não disparam nada: o `push` só vale para o `main` (4-6).
- **O que acontece quando o PR fecha?** O job `limpar` (`jogo.yml:154-178`) roda no `closed`, inclusive no merge, e apaga `pr-N` com `publicar-pages.sh --remover`. No merge, o push no `main` republica a raiz (`raiz` preserva as pastas `pr-*`: `publicar-pages.sh:115-117`).
- **Limite de tamanho e a limpeza da decisão #210:** **não há limpeza automática** das outras `pr-*`. Elas só somem quando o próprio PR fecha. A limpeza tem sido manual: commits do `ravin` na gh-pages, "Limpeza: só o link do último PR (pr-263) fica no site (#210)" (`74776f0`), e o mesmo com a pr-249 (`309ab5b`) e a pr-248 (`bfd1077`). Cada build tem cerca de 42 MB. Com um PR só do marco, existe uma pasta só, e a limpeza manual deixa de ser necessária quando os 14 PRs da pilha fecharem (o `limpar` de cada um roda e não acha pasta: "Nada mudou… sem commit").
- **Roda para PR cuja base não é o `main`?** Sim: `pull_request` não tem filtro de `branches` (`jogo.yml:7`, `testes.yml:4`). A pilha prova: "Testes marco-1/a14 … success". Ressalva do GitHub: **PR com conflito de merge contra a base não dispara os workflows de `pull_request`**.
- **Dois pushes seguidos cancelam um ao outro ou enfileiram?** O workflow tem `concurrency: jogo-${{ github.ref }}` com `cancel-in-progress` verdadeiro para PR aberto (`jogo.yml:15-17`). No PR, o `ref` é `refs/pull/N/merge`, então **o run antigo é cancelado e vale o mais novo**. O job `publicar` também tem o grupo `pages-pr-N` sem cancelar (73-77), o que enfileira publicações do mesmo destino. O `limpar` usa o mesmo grupo e nunca cancela. Se dois destinos disputam a gh-pages, o script tenta de novo até 5 vezes, sem forçar (`publicar-pages.sh:127-158`).

---

## D. Sessão na nuvem (John)

- **Trailer `Feito-por:`**: está no `CLAUDE.md:77`. O `briefing.py:107-131` usa para dizer quem fez cada commit, e o `regras.py:40,58` usa para dizer que o PR é do John.
- **Detecção da nuvem (`CLAUDE_CODE_REMOTE`)**:
  - `briefing.py:29`: na nuvem faz `--unshallow` (273-274) e a janela vira as últimas 24 h (289).
  - `cli.py:61`: `local` decide se aparece "Ver o que o PC está fazendo".
  - `cli.py:294`: o `aprovar` na nuvem só põe a marca (`acoes.py:75-77`).
- **Hook de início**: `settings.json` → `briefing.py --hook`. Faz o fetch de **todas** as branches (`+refs/heads/*`, 55-59), então a branch do marco chega na nuvem. Identifica a pessoa por `gh api user`; se não reconhece, pergunta "Arthur ou John?".
- **`configurar`** (`configurar.py`): não é da nuvem. Cria as etiquetas, a proteção do `main` (`PROTECAO`, 8-17: check `testes`, 1 aprovação de dono do código, admin pode passar por cima, sem push forçado) e o limite de interação.
- **Checagem de conta**:
  - `homologacao.py:172-193`: recusa se a conta conhecida contradiz a pessoa declarada. Conta desconhecida, como a da nuvem, vale o declarado (R4).
  - `acoes.py:276-283` (`_conferir_conta`) faz o mesmo nos pedidos.
  - `acoes.py:62-66`: `_login_confirmado` do `aprovar`.
  - `homologacao.py:66-80`: só valem comentários da equipe (OWNER, MEMBER ou COLLABORATOR).
- **Conserto do #228** (commit `936ac11`): em `painel.py:44-46`, `169-172` e `234-256`, as consultas `pages` e `runs` viraram opcionais, porque o proxy da nuvem recusa com HTTP 403. O painel mostra "Link de teste não pôde ser buscado"; `cli._testar` está em 103-117. Consequência: **na nuvem a ferramenta pode não saber nem a URL do Pages**. O link do marco precisa estar escrito, por exemplo num campo do ROADMAP, ou ser montado a partir do repositório.
- **Algo impede a sessão na nuvem de dar push numa branch que não criou?** **No repositório, não achei**: o `deny` só cobre push forçado e afins. Na plataforma, **não verifiquei**. Lembro, sem conferir, que o proxy git do Claude Code na web restringe o push à "branch de trabalho" da sessão. Precisa de um teste real numa sessão do John antes de contar com isso.
- **O Godot na nuvem**: **não achei** nada que o instale numa sessão (nenhum hook, nenhum script). Só o CI instala (`jogo.yml:39-56`). Na sessão do John, o "ver o teste falhar" da suíte GUT não roda localmente: **só o check do GitHub prova**. A suíte Python da esteira roda em qualquer lugar, porque só usa a biblioteca padrão.

---

## E. Testes de guarda de documentos

**`tests/esteira/test_sem_sprint.py`**
1. Nenhuma ocorrência de `sprint` (sem diferenciar maiúsculas) em `CLAUDE.md`, `docs/TUTORIAL.md` e **qualquer arquivo** de `tools/`, `.claude/skills/` e `.claude/hooks/`. Vale para a skill nova.
2. `docs/ROADMAP.md`: a seção `## Histórico de ajustes` tem de existir, e `sprint` só pode aparecer depois dela.
3. A pasta `.claude/skills/fechar-sprint` não pode existir. `fechar-marco/SKILL.md` existe com `name: fechar-marco`.
4. A seção "Marco atual" do ROADMAP precisa de `Etiqueta` em `marco-1`, `marco-2` ou `marco-3`. Campos novos (`- Branch: …`, `- PR: …`) não atrapalham: `ler_marco`, em `painel.py:22-31`, lê qualquer `- Campo: valor`.

**`tests/esteira/test_cli.py`**
- `TestSkills.test_skills_so_usam_gh_api`: nenhuma SKILL.md pode ter `gh issue|pr list|view|create|edit|close|merge|comment|status` nem `gh repo view`. **Uma skill `ajustar` não pode mandar `gh pr create`**: tem de usar `gh api -X POST repos/…/pulls`.
- `test_fechar_marco_atende_por_palavras`: sem `disable-model-invocation`, com os gatilhos "fechar marco", "fechar o marco" e "fim do marco".
- `test_skills_pedir_e_responder`: a descrição vai entre aspas simples, com os gatilhos, e o corpo cita `tools/esteira.py`.
- `TestTutorial.test_ancoras_existem`: o TUTORIAL tem de manter os títulos `a-esteira`, **`regra-de-ouro`**, `primeiros-passos-arthur`, `primeiros-passos-john`, `comandos`, `etiquetas`, `roteiros`, `o-pc-24h`, `problemas-comuns` e `niveis-e-prioridades`, além de toda âncora citada em `cli.py` (por exemplo `pedidos-de-resposta`). O `CLAUDE.md:24` aponta para `#regra-de-ouro`.

**`tests/esteira/test_progresso.py`**
- `TestSemSprint` (175-195): a saída não tem "sprint" e não consulta milestone.

**Fotografia**
- `test_painel.py` `TestFotografiaDaSaida` compara com `saida_cenario_coleta.txt`. Qualquer mudança em linha do painel exige atualizar a fotografia.

---

## F. Proposta de mudança mínima (sem implementar)

### (i) Só texto, em ordem
1. **`CLAUDE.md`**:
   - Reescrever a "Regra de ouro" (22-24): dentro do marco, Arthur e John pedem e o agente executa na branch do marco; o merge da release é só do Arthur; mudança na esteira passa pelo Arthur.
   - "Processo" (50-68): criar a linha "Ajuste de número, dado ou texto do marco: caminho curto" e a linha "Mecânica nova: desenho curto confirmado no chat, testes primeiro, uma revisão".
   - "Regras" 74-75 (fila), 77 (o que o commit cita) e 79 (o push na branch do marco faz parte do ajuste).
   - Tabela de comandos: incluir `ajustar`.
2. **`docs/ROADMAP.md`**:
   - Em "Marco atual" (50-53), acrescentar `- Branch: versao-em-teste/marco-1`, `- PR: #N` e `- Link: https://arthurfjadecastro.github.io/towerdefense/pr-N/`.
   - Reescrever "A fila" (59-65) e a linha 87.
   - No fechamento (92-101), incluir o passo "homologação final da release pelos dois e o merge do Arthur".
3. **`docs/TUTORIAL.md`**: as seções da tabela A, mantendo o título `## Regra de ouro` e as âncoras do item E.
4. **`docs/MVP_ESCOPO.md:96`**: com o "ok" registrado.
5. **Skills**:
   - `novo` (12 e gatilhos), `scrum-master` (17, 22 e 34), `homologar` (16 e o caso do PR do marco), `aprovar` (texto da release), `testar` (11), `menu` (14), `pendencias` (10), `briefing` (22), `progresso` (13) e `fechar-marco` (o passo da release).
   - `refinar`, `pedir` e `responder` não precisam mudar.

### (ii) Código, com TDD, e os testes que mudam
1. **`regras.py`**: tirar `pronto-para-agente` das restritas (ou aceitar o John). Testes: `test_regras` 18-22 e 188-196.
2. **`painel.py`, alerta e fila**: tirar `autorizacoes_ignoradas` e o alerta de `pronto-para-agente` (458-497 e 842-865). Ou trocar a linha "PRÓXIMA DA FILA" pelo PR do marco. Testes: `test_painel` 185, 909-948 e a fotografia.
3. **`homologacao.py:219-226`**: a homologação do John conta (pelo menos no PR do marco). Testes: `test_homologacao` 113 e 124; `test_cli` 571.
4. **`painel.py` `_esperando` e `montar_menu`**: durante o marco, sem "Autorizar" nem "Revisar o PR do John" por item. No lugar, uma linha "Testar a versão do marco" com o link `pr-N`. Testes: a lista do item B6 e a fotografia.
5. **`cli._testar` e `painel.renderizar`**: mostrar o link `…/pr-N/` do marco (do ROADMAP) e o build da branch do marco (`runs?branch=<branch>`), além do `main`. Testes novos, mais `TestPaginasDeTesteRecusadas` (2093) e `TestUltimoBuildNaoBuscado` (2216).
6. **`cli.historia_do_pr` e o questionário**: definir como se homologa a release. Por exemplo, uma issue "Release do Marco 1" com os critérios, que o PR cita como única história, enquanto as outras entram como `Closes` de tarefa (hoje quem não tem `historia` não conta como história). Testes do `UmaHistoriaPorPR`.
7. **Paginação** de `pulls/N/commits` (`cli._linha_versao`, `acoes.aprovar`, `painel._origens`), porque o PR do marco passa de 100 commits. Testes novos.
8. **`metricas._fluxo`**: opcional (cai em "sem dados" sozinho).

### (iii) Skill nova `ajustar`
Gatilhos possíveis: "ajustar", "ajuste", "aumente", "diminua", "mude", "troque", "deixe … mais", "pode mudar". **Conflitam com o `novo`** ("mudança", "quero adicionar"). A regra precisa ser: dentro do marco atual, `ajustar`; fora do marco ou ideia para depois, `novo` com `futuro`.

Passos:
1. Quem é.
2. Ler Branch, PR e Link no ROADMAP.
3. `git fetch` e checkout da branch, `pull --rebase`.
4. Classificar: ajuste de número, dado ou texto; mecânica nova; ou fora do marco.
5. Caminho curto ou desenho curto.
6. Commit em palavras de jogador, com "pedido por" e `Feito-por:`.
7. Push.
8. Esperar o check (`gh api …/commits/<sha>/check-runs`) e entregar o link.

Não pode usar `gh pr create` (teste E).

### (iv) O que não precisa mudar
- `pode_fazer_merge` e `acoes.aprovar` (a regra 6 mantém o merge só do Arthur e só depois da homologação da versão atual).
- As travas `TD_AGENTE` (PC 24h).
- `pedidos` e `pedir`/`responder`/`registrar-decisao`.
- `configurar` e a proteção do `main`.
- `jogo.yml` e `publicar-pages.sh`: já servem a um PR único com link fixo, já esperam os testes, e o mais novo vence.
- O hook `briefing.py`, `rastreio.py` e `test_sem_sprint`.

### Se só o texto mudar e o código ficar como está
- O painel do John **continua mostrando** "ALERTA Label pronto-para-agente no #N foi colocado por Johnmaycon15 e será ignorado" se alguém usar a etiqueta (`painel.py:915`, confirmado na fotografia). Ninguém mais precisando pôr a etiqueta, o alerta some sozinho.
- O Arthur passa a ter sempre "Revisar o PR do John" (o PR do marco com commits `Feito-por: John`), e o John sempre "Ver o que espera o Arthur". Além disso, há "Autorizar: #n" para cada história `refinando` com critérios.
- "PRÓXIMA DA FILA nenhuma atividade autorizada" fica fixo.
- `testar` não mostra o link `pr-N`: mostra a raiz, que é o `main` antigo, e só PRs com a etiqueta `homologacao`.
- `homologar` no PR do marco recusa por "Um PR, uma história" (ou por falta de `Closes`). A homologação do John num PR com commits dele responde "não vale".
- O "último build" ignora as falhas da branch do marco.
- O critério da #261 "a ferramenta deixa de tratar como inválido o que o John autoriza ou homologa" **não fica cumprido**.

---

## G. Riscos que enxerguei no código

1. **Duas sessões na mesma branch.** O segundo push é recusado (fast-forward) e a sessão precisa de `pull --rebase`. O push forçado está bloqueado (`settings.json`), o que é bom. Com conflito, por exemplo dois ajustes no mesmo arquivo de números, quem resolve é o agente da sessão que chegou depois (existe a skill `mattpocock-skills:resolving-merge-conflicts`). Hoje nada no repositório orienta isso.
2. **Conflito com o `main` para o CI.** Mudanças da esteira continuam indo ao `main` por PR próprio (regra 6). Se uma delas conflitar com a branch do marco (`CLAUDE.md`, `docs/ROADMAP.md`), **o GitHub para de rodar o `pull_request`** e o link para de atualizar sem aviso. Precisa de uma regra de "trazer o `main` para a branch do marco" depois de cada merge na esteira. Hoje o `main` está 2 commits à frente da pilha, sem conflito.
3. **O que protege o `main`**: a proteção do GitHub (check `testes`, 1 aprovação do dono do código, admin passa por cima) e o `aprovar` (só o Arthur, só no PC, homologação da versão atual, `sha` travado no merge). O John tem acesso de escrita, mas sem a aprovação do dono do código não faz merge. Nada no código exige a homologação **dos dois** na release.
4. **Como o agente sabe o marco atual e a branch:** hoje só pela seção "Marco atual" do ROADMAP, que **não tem branch, PR nem link**. Sem esses campos, cada sessão adivinha. Na nuvem, o Pages pode vir recusado (#228), então o link precisa estar escrito.
5. **A sessão do John na nuvem não roda os testes do jogo**, porque não tem o Godot. O "ver falhar" do caminho curto só acontece no CI, e o link só atualiza se o CI passar. A sessão precisa esperar o check e dizer o resultado.
6. **PR com mais de 100 commits**: a "versão em teste" e a validade do `aprovado-arthur` dependem do commit mais novo entre os 100 primeiros. O topo da pilha já tem 97.
7. **O push na nuvem numa branch que não é a da sessão** não foi verificado (D).
8. **Transição da pilha**: a nova branch nasce do topo (`marco-1/a14…`, `a376456`), traz o `main` (sem conflito) e abre um PR para o `main`. Os 14 PRs da pilha fecham, e o `limpar` de cada um roda. As histórias dessa pilha estão em `testes-automaticos` e fecham pelo `Closes` dos PRs antigos. No PR único, citar todas quebra o questionário (B).
9. **A regra nova contra a memória "Documentar tudo"** (todo problema ou ideia vira issue pelo `novo`): o registro passa a ser a lista de commits. É preciso dizer se ajuste no chat ainda cria issue.

## Dúvidas para o Arthur
1. O commit de ajuste cita o quê? A #261, o número do PR do marco ou nada? (`CLAUDE.md:77` hoje exige a issue.)
2. Ajuste pedido no chat ainda vira issue (memória "Documentar tudo") ou só commit?
3. Como se homologa a release: uma issue "Release do Marco 1" com critérios (o roteiro do teste do Marco 1?) ou outro questionário sem história?
4. O que fazer com os 14 PRs da pilha e com as histórias em `testes-automaticos`: fechar com o merge da release (citando-as como?) ou fechar à mão?
5. O código deve exigir a homologação dos **dois** no merge da release, ou basta o texto?
6. Quem decide se um pedido é ajuste, mecânica nova ou fora do marco, quando não for óbvio: quem pediu ou o agente propõe e quem pediu confirma?
7. Uma sessão na nuvem consegue dar push na `versao-em-teste/marco-1`? Precisa de um teste numa sessão do John antes de publicar a regra.
