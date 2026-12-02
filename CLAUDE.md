# Tower Defense Tactics

Jogo mobile de tower defense tático (Godot, Android). Equipe: Arthur e John, com Claude Code.

## Início de sessão

- Se a primeira mensagem for uma saudação (oi, bom dia, e aí), apresente o briefing: skill `briefing` (`.claude/skills/briefing/SKILL.md`). Os dados chegam pelo gancho de início de sessão.
- Antes de trabalhar numa tarefa, confira a issue correspondente no GitHub.

## Onde está cada coisa

| Assunto | Fonte |
|---|---|
| Regras do jogo | `GGD oficial/` (GDD vigente) |
| O que entra no MVP | `docs/MVP_ESCOPO.md` |
| Marcos, sprint atual e ajustes | `docs/ROADMAP.md` |
| Tarefas e status | GitHub Issues (milestone = sprint) |
| Rotina e passo a passo | `docs/PLAYBOOK_DIARIO.md` |

Uma informação, um lugar: os outros arquivos apontam, não copiam.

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

- Ideia nova não vira tarefa da sprint automaticamente: siga a tabela "Quando chega uma ideia" do ROADMAP.
- Escopo do MVP só muda com o "ok" de Arthur ou John, registrado no `docs/MVP_ESCOPO.md`.
- Commits citam a issue (`#12`) e, quando feitos numa sessão na nuvem, levam o trailer `Feito-por: Arthur` ou `Feito-por: John`.
- Não declare algo pronto sem ter testado; diga o que foi testado e como.
- Push, criar ou fechar issues e milestones: só quando pedido.
