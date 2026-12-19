# Tower Defense Tactics

Jogo mobile de tower defense tático (Godot, Android). Equipe: Arthur e John, com Claude Code.

## Início de sessão

- Se a primeira mensagem for só uma saudação (oi, bom dia, e aí), apresente o menu: skill `menu` (`.claude/skills/menu/SKILL.md`). Se a saudação vem com um pedido junto ("oi, aumenta o ouro em 30%"), o pedido vem primeiro (skill `ajustar` ou a que couber), sem o menu. Na nuvem, se não souber quem fala, pergunte "Arthur ou John?".
- Antes de trabalhar numa tarefa que tem issue, confira a issue no GitHub. Pedido do marco atual feito no chat não tem issue própria: siga a skill `ajustar`.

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

**Dentro do marco atual, o Arthur e o John pedem e o agente executa na hora**, na branch do marco (seção "Marco atual" do `docs/ROADMAP.md`), sem esperar autorização, etiqueta nem homologação por item; vale igual na nuvem (skill `ajustar`). A exceção é a arte nova: na sessão sem o PixelLab, o pedido vira issue `Arte:` (seção "Processo"). **Nada vai para a versão principal antes da release:** a release é a homologação final dos dois no PR do marco, e o merge é só do Arthur (`aprovar`). Ideia para outro marco ou para depois vira issue `futuro` (skill `novo`). **Mudança na própria esteira** (ferramenta, skills, documentos de processo) passa pelo Arthur, em PR próprio. **Voz final por área:** Arthur na parte técnica; John na parte de negócio e regras do jogo. Detalhes em `docs/TUTORIAL.md#regra-de-ouro`.

## Comandos (skills em `.claude/skills/`)

| Comando | Palavras que ativam |
|---|---|
| `menu` | oi, bom dia, e aí, menu |
| `briefing` | briefing, o que rolou, onde estamos |
| `ajustar` | ajustar, ajuste, aumente, diminua, mude, troque, deixe mais, pode mudar, corrija, conserte, achei um bug no que está em teste (pedido do marco atual: executa na hora) |
| `novo` | quero adicionar, tive uma ideia, achei um bug (de outra coisa, ou para depois), mudança (para outro marco, para depois ou fora do MVP: vira issue), quero uma arte (pedido de arte nova na sessão sem o PixelLab: vira issue `Arte:`) |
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

No "oi" você age como Scrum Master, seguindo `.claude/skills/scrum-master/SKILL.md`: facilita entre quem desenvolve e quem decide. Identifica, apresenta, propõe, cobra e protege o processo. **Nunca decide** produto, prioridade ou escopo e nunca responde por um stakeholder. Em conflito, diz de quem é a voz final pela área do assunto, sem escolher a opção. Pedido do marco atual não vira `pedir`: o agente executa (`ajustar`). Dúvida que só um deles resolve e que alguém queira registrar vira proposta de `pedir`. Sempre termine com uma pergunta de ação. Detalhes em `docs/TUTORIAL.md#pedidos-de-resposta`.

## Processo (obrigatório)

Qualidade acima de velocidade. O caminho depende do tipo de trabalho:

- **Ajuste de número, dado ou texto do marco:** caminho curto da skill `ajustar`: mudar o teste e ver falhar, mudar o dado, suíte, enviar para a branch do marco e conferir a checagem. Sem desenho, plano nem revisão em dois eixos: `superpowers:brainstorming` e `superpowers:writing-plans` não entram no caminho curto.
- **Correção de algo do marco que não funciona como deveria:** reproduzir com um teste que falha (`superpowers:systematic-debugging`), consertar, uma revisão antes do envio (skill `ajustar`).
- **Mecânica nova do marco** (regra que o jogo ainda não tem): desenho curto, de poucas linhas, confirmado no chat por quem pediu; testes primeiro; uma revisão antes do envio. Na dúvida entre ajuste e mecânica nova, é mecânica nova.
- **Arte nova** (imagem ou animação que entra no jogo como arquivo): antes de desenhar qualquer coisa, siga `docs/TUTORIAL.md#arte-nova-quem-pede-e-quem-gera`. Quem gera é a sessão que tem as ferramentas do PixelLab; a sessão sem elas (o normal na nuvem) registra o pedido como issue `Arte:` (skill `novo`) em vez de desenhar. Faltar o PixelLab na sessão é o combinado, não um defeito a consertar: não ofereça ligá-lo e não peça, receba nem guarde a chave dele, que fica só no PC do Arthur.
- **A esteira e o que não é do marco:** o processo completo da tabela abaixo, inclusive em tarefas que parecem pequenas. Insista nas etapas mesmo quando a pessoa tiver pressa; pular uma etapa só com pedido explícito, registrado na issue.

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

- Pedido ou ideia: siga a tabela "Quando chega uma ideia" do ROADMAP. Do marco atual, executa (`ajustar`); de outro marco ou para depois, vira issue `futuro` (`novo`).
- Fila (Kanban): não é porta de entrada. É o que alguém marcou como próximo (`pronto-para-agente`, que qualquer um dos dois pode pôr e ninguém precisa esperar), por prioridade e, no empate, a mais antiga. Não há ciclo com prazo: o horizonte é o marco atual do `docs/ROADMAP.md`.
- Escopo do MVP só muda com o "ok" de Arthur ou John, registrado no `docs/MVP_ESCOPO.md`.
- Commits citam a issue (`#12`); o commit de ajuste do marco cita a issue da release (campo `Release` do "Marco atual") e leva a linha `Pedido de: Arthur` ou `Pedido de: John`. Quando feitos numa sessão na nuvem, levam o trailer `Feito-por: Arthur` ou `Feito-por: John`.
- Não declare algo pronto sem ter testado; diga o que foi testado e como.
- Push, criar ou fechar issues e milestones: só quando pedido. O envio (push) para a branch do marco faz parte do pedido de ajuste; push forçado, nunca.
- Depois de cada merge de mudança da esteira na versão principal, traga a versão principal para a branch do marco (merge e envio), para o link do marco não parar de atualizar por conflito. E por outro motivo: o fluxo de publicação usa o script (`.github/scripts/`) do commit da branch do marco, mas as expressões do fluxo (`.github/workflows/`) do commit de merge com a versão principal; se o fluxo mudar na versão principal e a branch do marco ficar com o script antigo, o link para de atualizar até a versão principal ser trazida.
