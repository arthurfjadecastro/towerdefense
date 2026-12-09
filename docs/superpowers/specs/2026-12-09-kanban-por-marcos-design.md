# Esteira por Kanban e marcos, sem sprints (issue #211)

Data: 2026-12-09. Decisão do Arthur, na conversa: "esse lance de sprint não tá fazendo muito sentido pra gente [...] trabalhar por Kanbanzão mesmo. Pega a atividade e vai executando [...] a gente pode sim definir os marcos. Marco 1 é o núcleo, a gente só sai dele depois que exaurir todos os ajustes possíveis. E aí avançar por marcos."

## Intenção

Arthur e John são stakeholders: decidem e testam; quem executa são agentes. Uma sprint semanal com datas, contagem de dias, "ritmo" e um fechamento a cada ciclo não combina com isso: o trabalho flui o tempo todo e o que organiza a sequência é o marco. A esteira passa a ser um Kanban: uma fila de atividades, com ordem conhecida, dentro do marco atual.

## Objetivos

1. Nenhuma pessoa nem agente vê a palavra ou a ideia de sprint no que está em uso: painel, menu, skills, comandos, documentos vivos. Registros históricos (o "Histórico de ajustes" do roadmap, o milestone fechado) ficam.
2. O marco é o único horizonte. O marco atual está escrito num lugar só (`docs/ROADMAP.md`).
3. A fila é visível e a ordem é determinística: dá para saber qual é a próxima atividade sem perguntar a ninguém.
4. Fechar um marco é raro e só acontece com o "ok" do Arthur e do John.

## Fora do objetivo

- Mudar as etapas das issues, a homologação, a aprovação, os pedidos de resposta ou a regra de ouro (só o Arthur autoriza e aprova).
- Limite de atividades em andamento (WIP), colunas novas, quadro visual.
- O fluxo de publicação do site (`.github/`, issue #210).
- Reescrever registros históricos: `docs/superpowers/` (desenhos e planos antigos), linhas antigas do "Histórico de ajustes" do roadmap, textos datados de `docs/STATUS_V0.md` e `docs/MVP_ESCOPO.md` que só contam o que aconteceu.
- Apagar o milestone "Sprint 1" do GitHub: ele é fechado e fica como histórico.

## O que seria um fracasso, mesmo funcionando

- Sobrar um resto de sprint que a pessoa vê (por exemplo "Sem sprint" na coluna "Onde fica").
- A ferramenta quebrar ou mostrar lixo porque o roadmap não tem mais datas.
- A mudança afrouxar quem autoriza ou quem aprova.

## Abordagens

| | Como | Troca |
|---|---|---|
| **A. Marco pela etiqueta `marco-N`** (escolhida) | O marco de uma issue é a etiqueta que a ferramenta já conhece (`LABELS_MARCO`, usada pelo `progresso`). O GitHub deixa de usar milestone. O roadmap diz qual etiqueta é o marco atual | Uma informação num lugar só. As 41 histórias entregues e as #167 e #177 já têm a etiqueta. Custa trocar as consultas por milestone por consultas por etiqueta |
| B. Um milestone por marco | Renomear o mecanismo: milestone = marco | Mexe menos no código, mas duplica a etiqueta e obriga a pôr cerca de 55 issues num milestone novo |
| C. Esconder a sprint | Manter o código e tirar só o que aparece | Código morto e documentos que mentem |

Escolhida a A (decisão técnica minha; o Arthur aprovou o comportamento, não o mecanismo).

## Desenho

### Roadmap (`docs/ROADMAP.md`)

- "Marcos do MVP": três marcos (1 Núcleo, 2 Eras, 3 MVP completo). Não existe "Marco 0": a preparação foi feita dentro do Marco 1 (texto que já estava proposto no PR #184). Status do Marco 1: em andamento, jogável na `main` desde 2026-12-09, em ajustes.
- Cada marco ganha a lista dos seus **pontos de ouro** (as cenas que mostram que o marco chegou lá), aproveitada do PR #184, sem numeração de sprint.
- Seção nova `## Marco atual`, lida pela ferramenta, no formato "- Campo: valor":
  - `Marco: 1 · Núcleo`
  - `Etiqueta: marco-1`
  - `Objetivo: ...`
  - `Sai quando: o Arthur e o John disserem que os ajustes do núcleo se esgotaram e o teste do Marco 1 tiver veredito`
- Seção `## A fila` (Kanban): as etapas na ordem; a regra da próxima atividade; quem autoriza.
- "Como o roadmap se adapta": (1) todo dia, o briefing avisa de item bloqueado há mais de 2 dias, decisão pendente que trava item autorizado e link de teste quebrado (sai a regra de ritmo); (2) "Quando chega uma ideia ou mudança": não é do marco atual → `futuro`; é do marco atual → entra na fila como `entrada`, é refinada e só é executada com `pronto-para-agente`; muda o objetivo do marco → para e decide junto; dúvida real → hipótese; (3) "No fechamento do marco" (`fechar-marco`). A regra dos testes de marco continua: se um teste derruba H-01 a H-03, o próximo marco não começa e o trabalho volta ao núcleo.
- "Histórico de ajustes": a coluna "Sprint" vira "Marco"; as linhas antigas ficam como estão; entra uma linha desta mudança.
- Saem: "Sprint atual", "Itens da Sprint 1", "Próximas sprints".

### A regra da fila

A próxima atividade é a issue aberta com `pronto-para-agente`, sem `bloqueado` e sem dependência aberta ("bloqueada por #n", como o painel já calcula), de maior prioridade (P0 antes de P1, e assim por diante, pela `chave_prioridade` que já existe); no empate, a de menor número (a mais antiga). Vale para qualquer issue autorizada, do marco atual ou sem marco (uma correção da esteira autorizada entra na mesma fila). Não entram na fila: épico (`epico`) e pedido de resposta (`decisao`). Todo texto que hoje ensina o agente a pegar "a mais antiga da sprint" (por exemplo no tutorial) passa a ensinar esta regra.

### Painel (`tools/esteira/painel.py`)

- `ler_marco(caminho) -> dict` no lugar de `ler_sprint`: lê os campos de `## Marco atual`; sem contas de data. Seção ausente ou arquivo ilegível: `{}`.
- `Painel.marco: dict` e `Painel.issues_marco: list[dict]` (todas as issues, abertas e fechadas, com a etiqueta do marco atual; sem etiqueta no roadmap, lista vazia) no lugar de `sprint` e `issues_sprint`. A coleta deixa de ler milestones: a consulta por etiqueta entra no primeiro lote, junto das outras listas, e não é essencial (se só ela falhar por lentidão, o painel mostra o resto e anota "issues do marco" no que faltou; se a coleta cair por outro motivo, o que já veio continua aparecendo, como hoje). O cenário de coleta dos testes (`tests/esteira/cenario_coleta.py` e a saída guardada) é refeito.
- O que espera a pessoa ("Autorizar", "Decidir" e os outros verbos de `_esperando`) passa a olhar **todas** as issues abertas (as do marco e as sem marco, sem repetir), e não só as do marco: no Kanban o quadro é o repositório inteiro.
- Cabeçalho: `Olá, Arthur · Marco 1 · Núcleo` (sem marco no roadmap: só `Olá, Arthur`).
- Linha `FILA`: a contagem das issues abertas por etapa, na ordem de `ETAPAS`, só as etapas com pelo menos uma issue, por exemplo `FILA               entrada 3 · refinando 13 · homologacao 5 · futuro 3`. Issue aberta sem etiqueta de etapa conta como `sem etapa`, no fim.
- Linha `PRÓXIMA DA FILA`: `#N título` da regra acima, ou `nenhuma atividade autorizada` quando não há.
- Linha `ANDAMENTO`: `{fechadas} de {total} histórias do Marco 1`, contando só as issues de nível `historia` de `issues_marco` (a mesma conta do `progresso`); some quando o total é zero. Sem "no ritmo" nem "atrasado".
- "Onde fica": começa com `Agora` para issue com a etiqueta do marco atual e com `Sem marco` para as outras; `Futuro` como hoje. O resto do texto continua montado por `_onde` como hoje (por exemplo `Agora · Marco 1 · refinando`). O campo `milestone` da issue é ignorado. Os grupos de ordem passam a ser `AGORA, SEM_MARCO, FUTURO`.
- Menu: "Como estamos no marco (barras de progresso)"; "Gestão (riscos, decisões, roadmap)"; "Fechar o marco" só aparece quando o marco atual tem issues e nenhuma está aberta (issue aberta com `futuro` não conta como aberta do marco). A skill também pode ser chamada pela palavra, com issues abertas: aí ela mostra as abertas e só segue se a proposta disser o destino de cada uma.
- O nome do que pode faltar na coleta passa de "issues da sprint" para "issues do marco".

### Comandos (`tools/esteira/cli.py`)

- `pendencias`: o bloco final vira `Fila do Marco 1, por etapa:` com as issues abertas do marco atual.
- `metricas --marco <etiqueta> [--anterior <etiqueta>]` no lugar de `--sprint`.
- `configurar --aplicar` sem `--sprint` nem `--vencimento`: não cria milestone; o resto (etiquetas, proteção do main, limite de interação) fica igual.
- `progresso` e `ajuda` passam a usar o marco.

### Progresso, métricas e configuração

- `progresso.py`: sai a barra da sprint (função `_sprint`, campos `sprint_*`); as barras por marco já existem e ficam.
- `metricas.py`: `calcular(gh, marco)` usa as issues com a etiqueta; a janela começa no `created_at` mais antigo dessas issues e não tem fim. Os PRs que entram nas contas são os mesclados na janela **que citam alguma issue do marco** (pelo `issues_citadas` que já existe), para o marco não herdar PRs de outro assunto. Os bugs escapados continuam sendo os que apontam ("Relacionada: #n") para uma história do marco. O build verde continua pela data. Sem issue com a etiqueta: aviso e métricas "sem dados". Textos: "Métricas do Marco 1", "(primeiro marco, sem comparação)". `Metricas.marco` no lugar de `Metricas.sprint`.
- `configurar.py`: `configurar(gh, aplicar)`; sai a criação de milestone.

### Briefing (`.claude/hooks/briefing.py`)

Seção `## Marco (docs/ROADMAP.md)` com marco, objetivo e "sai quando", no lugar da seção da sprint.

### Skills e documentos

- Sai `.claude/skills/fechar-sprint/`. Entra `.claude/skills/fechar-marco/SKILL.md`: levantar (issues do marco pela etiqueta), métricas do marco, retrospectiva, proposta em tabela (o próximo marco vira "Marco atual" no roadmap; cada issue aberta fica, muda de etiqueta para o marco seguinte ou vai para `futuro`; o que atrapalhou vira issue `processo`) e execução só com o "ok" dos dois. Como a sessão fala com uma pessoa só, o "ok" do outro vem por um pedido de resposta para os dois ("Fechar o Marco N?"), criado pela skill `pedir` e já decidido. No fechamento do último marco, a seção "Marco atual" fica com `- Marco: nenhum (MVP concluído)` e sem `Etiqueta`; a ferramenta mostra o painel sem marco.
- `menu`, `briefing`, `progresso`, `novo`, `refinar`, `pendencias`, `scrum-master`: trocar as menções a sprint pelo marco ou pela fila.
- `CLAUDE.md` e `docs/TUTORIAL.md`: descrever o Kanban e os marcos; `fechar-sprint` vira `fechar-marco`; "milestone = sprint" vira "etiqueta `marco-N` = marco".
- `docs/MVP_ESCOPO.md` e `docs/STATUS_V0.md`: só muda frase que orienta o que fazer daqui para a frente; registro datado fica.

### Testes

- Atualizar os testes que hoje montam sprint (`tests/esteira/`): painel, cli, métricas, progresso, configurar, cenário de coleta.
- Testes novos: `ler_marco`; cabeçalho; linha `FILA`; `PRÓXIMA DA FILA` (prioridade, empate pelo número, pula bloqueada e dependente, fila vazia); `ANDAMENTO`; "Onde fica"; "Fechar o marco" no menu; métricas por etiqueta (inclusive etiqueta sem issue); roadmap sem a seção "Marco atual".
- Teste de guarda: nenhuma ocorrência de "sprint" (sem diferenciar maiúsculas) em `tools/`, `.claude/skills/`, `.claude/hooks/`, `CLAUDE.md`, `docs/TUTORIAL.md` nem em `docs/ROADMAP.md` fora da seção "Histórico de ajustes".

### No GitHub, depois do merge (feito pelo agente, registrado na #211)

1. Fechar o milestone "Sprint 1" (sem tirar as issues dele).
2. Pôr a etiqueta `marco-1` nas issues #199 a #209 (ajustes do John).
3. Fechar o PR #184 sem merge, com comentário: o roadmap por marcos entrou por este trabalho.
4. Comentar na #186 do John: a sprint saiu; a condição dele (GDD novo e refinamento dos dois antes de começar os ajustes) continua valendo até ele dizer o contrário.

## O que fica com quem constrói

Nomes de funções internas, a forma de consultar as issues por etiqueta dentro dos lotes da coleta, a redação dos textos das skills e do tutorial (em português simples, frases curtas).
