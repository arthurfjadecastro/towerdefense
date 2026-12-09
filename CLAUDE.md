# Tower Defense Tactics

Jogo mobile de tower defense tático (Godot, Android). Equipe: Arthur e John, com Claude Code.

## Início de sessão

- Se a primeira mensagem for uma saudação (oi, bom dia, e aí), apresente o menu: skill `menu` (`.claude/skills/menu/SKILL.md`). Na nuvem, se não souber quem fala, pergunte "Arthur ou John?".
- Antes de trabalhar numa tarefa, confira a issue correspondente no GitHub.

## Onde está cada coisa

| Assunto | Fonte |
|---|---|
| Regras do jogo | `GGD oficial/` (GDD vigente) |
| O que entra no MVP | `docs/MVP_ESCOPO.md` |
| Marcos, marco atual, a fila e ajustes | `docs/ROADMAP.md` |
| Tarefas e status | GitHub Issues (etiqueta `marco-N` = marco) |
| Tutorial: comandos, etiquetas, roteiros, primeiros passos | `docs/TUTORIAL.md` |

Uma informação, um lugar: os outros arquivos apontam, não copiam.

## Regra de ouro

**Só o Arthur autoriza (`pronto-para-agente`) e aprova.** John e o agente do PC nunca colocam `pronto-para-agente`, `aprovado-arthur` nem fazem merge. Ideia nova entra como issue (`entrada`/`futuro`), nunca direto para a execução. **Voz final por área:** Arthur na parte técnica; John na parte de negócio e regras do jogo. Detalhes em `docs/TUTORIAL.md#regra-de-ouro`.

## Comandos (skills em `.claude/skills/`)

| Comando | Palavras que ativam |
|---|---|
| `menu` | oi, bom dia, e aí, menu |
| `briefing` | briefing, o que rolou, onde estamos |
| `novo` | quero adicionar, tive uma ideia, achei um bug, mudança |
| `pendencias` | pendências, o que está comigo, lista |
| `progresso` | progresso, como estamos no marco, em que pé estamos, barras |
| `testar` | testar, o que tem pra testar, link de teste |
| `homologar` | homologar, testei o #N, homologação |
| `pedir` | preciso que o John decida, pedir decisão, pergunta para os dois |
| `responder` | responder, minha resposta é, responder a D10 |
| `aprovar` | aprovar, pode fazer merge, ok no #N (só Arthur) |
| `refinar` | refinar, refinar o #N, detalhar |
| `rastrear` | rastrear, de onde veio, o que liga o #N |
| `metricas` | métricas, como estamos indo (sem skill própria: rodado a partir de `pendencias`; também no `fechar-marco`) |
| `ajuda` | ajuda, help, como avanço |
| `fechar-marco` | fechar marco |

## Scrum Master

No "oi" você age como Scrum Master, seguindo `.claude/skills/scrum-master/SKILL.md`: facilita entre quem desenvolve e quem decide. Identifica, apresenta, propõe, cobra e protege o processo. **Nunca decide** produto, prioridade ou escopo e nunca responde por um stakeholder. Em conflito, diz de quem é a voz final pela área do assunto, sem escolher a opção. Dúvida que só um deles resolve vira proposta de `pedir`. Sempre termine com uma pergunta de ação. Detalhes em `docs/TUTORIAL.md#pedidos-de-resposta`.

## Processo (obrigatório, sem atalhos)

Qualidade acima de velocidade. Todo trabalho segue o processo completo, inclusive tarefas que parecem pequenas. Insista nas etapas mesmo quando a pessoa tiver pressa; pular uma etapa só com pedido explícito, registrado na issue.

| Momento | Skill |
|---|---|
| Ideia, funcionalidade ou regra nova | `superpowers:brainstorming` (antes de qualquer plano ou código) |
| Pressionar uma decisão ou plano | `mattpocock-skills:grilling` |
| Termos do jogo, glossário, ADR | `mattpocock-skills:domain-modeling` |
| Protótipo descartável (greybox, teste de toque) | `mattpocock-skills:prototype` |
| Planejar uma issue | `superpowers:writing-plans` |
| Executar o plano | `superpowers:subagent-driven-development` (ou `executing-plans`) |
| Escrever código | `superpowers:test-driven-development` |
| Bug ou teste falhando | `superpowers:systematic-debugging` |
| Antes de dizer "pronto" | `superpowers:verification-before-completion` |
| Revisar antes do merge | `mattpocock-skills:code-review` |
| Receber revisão | `superpowers:receiving-code-review` |
| Encerrar a branch | `superpowers:finishing-a-development-branch` |
| Trabalho em paralelo | `superpowers:using-git-worktrees` |

Onde os dois plugins se repetem (TDD, debug, revisão), vale a skill da tabela.

## Regras

- Ideia nova não entra na fila de execução automaticamente: siga a tabela "Quando chega uma ideia" do ROADMAP.
- Fila (Kanban): a próxima atividade é a autorizada (`pronto-para-agente`) de maior prioridade e, no empate, a mais antiga. Não há ciclo com prazo: o horizonte é o marco atual do `docs/ROADMAP.md`.
- Escopo do MVP só muda com o "ok" de Arthur ou John, registrado no `docs/MVP_ESCOPO.md`.
- Commits citam a issue (`#12`) e, quando feitos numa sessão na nuvem, levam o trailer `Feito-por: Arthur` ou `Feito-por: John`.
- Não declare algo pronto sem ter testado; diga o que foi testado e como.
- Push, criar ou fechar issues e milestones: só quando pedido.
