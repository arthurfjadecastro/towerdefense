# Esteira de trabalho · Design

| Campo | Valor |
|---|---|
| Data | 2026-12-01 |
| Status | **Aprovado pelo Arthur em 2026-12-01** ("próximo") |
| Origem | Brainstorming com Arthur em 2026-12-01 |
| Caminho escolhido | A — tudo no chat, com o GitHub como memória |

---

## 1. Intenção

Arthur e John criam um jogo (Tower Defense Tactics, Godot) com o Claude Code. Eles querem **uma esteira única** em que cada comando tenha um lugar claro (adicionar algo novo, ver pendências, testar, aprovar) e um **menu dinâmico** que muda conforme o momento do projeto e quem está falando. Os dois querem aprender a usar a esteira por um **tutorial** e por um **comando de ajuda** que diz como avançar.

Onde cada um trabalha:

| Quem | Onde | Observação |
|---|---|---|
| Arthur | PC com Windows, ligado 24h, rodando o desenvolvimento | Também usa o celular |
| Arthur | Celular | Sessões na nuvem ou Remote Control do PC |
| John | **Só o celular** | Sessões na nuvem na conta dele. Não comanda o PC diretamente |

**Por que agora:** o projeto está começando o código (Sprint 1). Sem esteira, cada sessão trabalha de um jeito, o John não tem como pôr o PC para trabalhar, e o Arthur não sabe o que chegou para testar.

**O que é sucesso:** ao abrir o chat de manhã, em 5 minutos, cada um vê o andamento do jogo, se há algo novo para testar e o que está pendente com ele, e consegue agir (testar, aprovar, adicionar, decidir) sem decorar comandos.

## 2. Objetivos, não objetivos e anti-objetivos

**Objetivos**
1. Menu dinâmico acionado por palavras ("oi", "menu") e por comando (`/menu`), no PC e no celular.
2. Esteira com etapas e estados visíveis no GitHub.
3. O John comanda o desenvolvimento pelo GitHub, e o PC do Arthur executa automaticamente o que foi autorizado.
4. **Regra de ouro:** nada é desenvolvido nem entra no `main` sem o "ok" do Arthur.
5. Tutorial (`docs/TUTORIAL.md`) e comando de ajuda contextual (`/ajuda`).
6. Processo completo (superpowers + Matt Pocock) em todo desenvolvimento feito pelo PC.

**Não objetivos (agora)**
- Painel visual com botões (caminho B): fica como item futuro, só de leitura.
- Fluxo detalhado de feedback de teste: fica no backlog futuro (seção 13).
- APK Android: o link de teste é a versão web.
- Notificações push.

**Anti-objetivos (seria fracasso mesmo funcionando)**
- O agente do PC desenvolver ou fazer merge sem o "ok" do Arthur.
- Duas fontes de verdade (por exemplo, status no arquivo e no GitHub divergindo).
- O John ficar sem saber o que aconteceu com o que ele pediu.
- O link de teste ficar quebrado sem ninguém ser avisado.
- O agente do PC gastar o limite de uso do Arthur rodando sem trabalho.

## 3. Restrições verificadas

| # | Restrição | Fonte |
|---|---|---|
| R1 | Nas sessões na nuvem (celular), GraphQL do GitHub é bloqueado: `gh issue`, `gh pr` e `gh repo view` falham. Só `gh api` (REST) funciona | Doc oficial, cloud-environments |
| R2 | Na nuvem, hooks, skills e `settings.json` **do repositório** carregam; o `~/.claude` pessoal não | Doc oficial |
| R3 | Plugins pessoais não chegam na nuvem; marketplaces declarados no repo não são adicionados. O John precisa ativar superpowers e Matt Pocock em claude.ai/customize/plugins | Doc oficial |
| R4 | Não se sabe se comandos `/` aparecem no app do celular → o menu precisa funcionar por **palavras** | Doc oficial é omissa |
| R5 | A nuvem não guarda arquivos entre sessões e não sabe quem é a pessoa → perguntar "Arthur ou John?" | Doc oficial é omissa; testado em simulação |
| R6 | `CLAUDE_CODE_REMOTE=true` identifica sessão na nuvem | Doc oficial |
| R7 | Repositório **público** → não usar runner self-hosted do GitHub Actions no PC (código de terceiros poderia rodar na máquina) | Recomendação do GitHub |
| R8 | GitHub não deixa aprovar o próprio PR; o Arthur, dono do repo, pode fazer merge passando por cima da proteção (`gh pr merge --admin`) | GitHub |
| R9 | PC: Windows 11, Python 3.14, Git Bash, `gh` autenticado como `arthurfjadecastro` | Verificado |
| R10 | Ainda não há projeto Godot nem build | Verificado |
| R12 | John é colaborador com acesso `write` (cria branches, coloca labels; também conseguiria fazer push em `agente/*`) | Verificado na API |
| R13 | Godot não está no PATH do PC (existe só `AppData/Local/Godot`, pasta de dados) | Verificado |
| R11 | Já existem: `.claude/hooks/briefing.py` (REST, testado local e em nuvem simulada), skills `briefing` e `fechar-sprint`, `docs/ROADMAP.md`, `docs/MVP_ESCOPO.md`, `docs/PLAYBOOK_DIARIO.md` | Repositório |

## 4. Caminhos considerados

| | Caminho | Por que sim / por que não |
|---|---|---|
| **A (escolhido)** | Tudo no chat: menu e comandos como skills; estado no GitHub (issues, labels, PRs); vigia no PC acorda o Claude só quando há trabalho | Funciona igual nos 3 lugares, uma fonte de verdade, nada novo para manter |
| B | Painel visual com botões + chat | Segunda fonte de verdade, login do GitHub na página, ações ainda precisam do chat. Fica como vitrine futura só de leitura |
| C | GitHub Projects como menu | Projects é só GraphQL, bloqueado na nuvem (R1); não conversa com a IA |

Para o PC perceber o trabalho, foram considerados: **vigia a cada 5 min (escolhido)**; runner self-hosted (descartado por R7); Remote Control (só conecta a conta do Arthur); tarefas agendadas na nuvem (não rodam no PC).

## 5. A esteira

```
 1 ENTRADA    2 REFINAR      3 AUTORIZAR     4 EXECUTAR       5 TESTES AUTOMÁTICOS   6 HOMOLOGAR          7 ENTRAR
 "novo"   →   especificação → Arthur coloca → PC: plano, TDD, → toda a suíte passa  → gestores testam  → merge no main
 (issue)      + critérios     pronto-para-    verificação,      (novos + regressão)   no link e respondem  → link do dia
              de aceite       agente          revisão → PR      + build web           o questionário
```

Um PR **só pede homologação depois que todos os testes automáticos passam**. Homologação reprovada volta para a etapa 4.

### Estados (labels no GitHub)

Cada issue tem **um** label de etapa por vez. O agente e as skills trocam o label ao mudar de etapa.

| Etapa | Label | Quem coloca | Significado |
|---|---|---|---|
| 1 | `entrada` | Skill `novo` | Registrada, ainda não refinada |
| 1 | `futuro` | Skill `novo` ou Arthur/John | Fora da sprint, com gatilho para voltar |
| 2 | `refinando` | Quem está refinando | Especificação em construção |
| 3 | `pronto-para-agente` | **Só o Arthur** | Autoriza o PC a desenvolver |
| 4 | `em-andamento` | Agente do PC | PC trabalhando |
| 5 | `testes-automaticos` | Agente do PC | PR aberto; suíte completa e build rodando |
| 6 | `homologacao` | Agente do PC, só com a suíte verde | Questionário publicado; aguarda os gestores |
| 6 | `homologado` | Skill `homologar` | Homologação concluída conforme a regra da seção 5.1 |
| 4 | `refazer` | Arthur (conferido pelo evento), ou a homologação reprovada | PC retoma a tarefa com o motivo registrado |
| — | `decisao` | Qualquer um, ou o agente | Precisa de decisão humana; diz de quem no comentário |
| — | `bloqueado` | Qualquer um, ou o agente | Não pode seguir; motivo no comentário |

Labels de tipo, independentes da etapa: `ideia`, `bug`, `mudanca`, `definicao`, `hipotese`. Labels de marco: `marco-1`, `marco-2`, `marco-3`.

No PR: `aprovado-arthur` (só vale se colocado pelo Arthur).

### 5.1 Testes automáticos e homologação

**Testes automáticos (etapa 5), obrigatórios antes de qualquer homologação:**
- Toda regra implementada tem teste automático (TDD).
- A cada PR roda a **suíte completa**, não só os testes novos: é o teste de regressão. Inclui a simulação da partida sem tela (P0-07), que repete partidas gravadas e compara o resultado.
- O build web precisa gerar sem erro.
- Qualquer falha devolve o PR à etapa 4. O PC corrige; humanos não são chamados.

**Questionário de homologação (etapa 6).** O agente gera e publica no PR, a partir da issue:
1. **Critérios de aceite:** um item por critério: "atendido? sim / não / parcial".
2. **Experiência:** perguntas sobre a mecânica entregue ("a produção de tropas ficou boa de usar?", "algo pareceu injusto ou confuso?"), ligadas às hipóteses H-xx quando houver.
3. **Funcionou no seu celular?** Aparelho e navegador.
4. **Comentário livre.**
5. **Veredito:** homologo / homologo com ressalvas (vira nova issue) / não homologo (vira `refazer`).

A skill `homologar` conduz o questionário **na conversa**, uma pergunta por vez, e registra as respostas como comentário estruturado no PR, com nome e data.

**Quem precisa homologar (D-A, decidida):** **basta um gestor**, com uma exceção que segue a regra de ouro:

| PR com trabalho de | Quem pode homologar | Depois |
|---|---|---|
| Arthur ou agente do PC | Arthur **ou** John | Homologado pelo Arthur → o próprio veredito vale como "ok" de merge (um passo só). Homologado pelo John → falta só o "ok" do Arthur (palavra ou `aprovado-arthur`) |
| John | **Só o Arthur** | O veredito do Arthur já vale como "ok" de merge |

O outro gestor pode sempre responder o questionário também; a opinião fica registrada, mas não trava o avanço.

### Regras de autorização (verificadas por máquina)

| Ação | Quem pode | Como a máquina confere |
|---|---|---|
| Autorizar desenvolvimento | Arthur | A vigia lê o evento do label na API (`issues/{n}/events`) e só aceita `pronto-para-agente` se o `actor` for `arthurfjadecastro` |
| Aprovar PR do John | Arthur | Proteção do `main` com 1 aprovação + `CODEOWNERS` com Arthur dono de tudo |
| Merge de PR do Arthur ou do PC | Arthur, ou o Claude a pedido do Arthur | Conversa explícita ("pode fazer o merge do #12") **ou** `aprovado-arthur` colocado pelo Arthur (conferido pelo evento) |
| Push direto no `main` | Ninguém (o Arthur pode como dono, por exceção) | Proteção do `main` |

Label colocado por outra pessoa é ignorado e aparece como alerta no menu do Arthur.

## 6. Papéis

| | Arthur | John | Agente do PC |
|---|---|---|---|
| Adicionar algo novo | Sim | Sim | Só sub-issues de uma tarefa |
| Refinar | Sim | Sim | Não |
| Subir definição (GDD, escopo, specs) | PR (merge como dono) | PR, aprovado pelo Arthur | Não |
| Autorizar desenvolvimento | **Sim** | Não; pede ao Arthur | Não |
| Desenvolver | Sim, em sessão própria | Sim, em sessão na nuvem, via PR | Sim, só o autorizado |
| Aprovar e fazer merge | **Sim** | Não | Só com o "ok" do Arthur |
| Fechar sprint | Sim | Sim (propõe; Arthur confirma) | Não |

## 7. Comandos (skills) e gatilhos

Toda skill pode ser chamada por `/nome` ou pelas palavras listadas (R4).

| Skill | Gatilhos em palavras | Quem | O que faz | Escreve? |
|---|---|---|---|---|
| `menu` | oi, bom dia, menu, e aí, o que tem pra hoje | Todos | Cabeçalho do dia + opções numeradas, dinâmicas (seção 8) | Não |
| `briefing` (já existe) | briefing, o que rolou, detalhes | Todos | Relatório completo; o menu usa a mesma coleta | Não |
| `novo` | quero adicionar, tive uma ideia, achei um bug, mudança | Todos | Entrevista curta, classifica o tipo, cria issue via REST com `entrada` (ou `futuro`). Nunca entra na sprint sozinho | Issue |
| `pendencias` | pendências, o que está comigo, lista | Todos | Lista por etapa e por pessoa, com links | Não |
| `testar` | testar, o que tem pra testar | Todos | Links de teste (link do dia + PRs em `homologacao`) e o que olhar | Não |
| `homologar` | homologar, testei o #N, homologação | Gestores (seção 16, D-A) | Conduz o questionário da seção 5.1 e registra no PR. Comentário solto nunca vale como homologação | Comentário + label |
| `aprovar` | aprovar, pode fazer merge, ok no #N | **Só Arthur** | Exige suíte verde + `homologado`; faz o merge (`--admin` quando necessário), fecha a issue, atualiza o link. **Na nuvem só coloca `aprovado-arthur`; o merge é feito pela vigia no PC** | Label ou merge |
| `ajuda` | ajuda, como avanço, não sei o que fazer, help | Todos | Ajuda **contextual**: onde a pessoa está, o próximo passo possível, e o link para o trecho do tutorial | Não |
| `fechar-sprint` (já existe) | fechar sprint | Todos | Já descrito | Após "ok" |
| `executar-issue` | — (não é para humanos) | Agente do PC | Executa uma issue autorizada com o processo completo (seção 9) | Branch, PR |

Em sessão na nuvem com pessoa desconhecida, toda skill pergunta "Arthur ou John?" uma vez por sessão.

## 8. O menu

### Cabeçalho (sempre)

```
Bom dia, <nome> · Sprint <n>, dia <x> de <y> · Marco <m>
NOVO PARA TESTAR   <item> → <link>                   (some se não houver)
ESPERANDO VOCÊ     <n> itens: <resumo>               (some se zero)
ANDAMENTO          <fechados> de <total> · <no ritmo | atrasado>
ALERTA             <build quebrado | bloqueio | label inválido>   (só se houver)
```

### Opções (ordem dinâmica)

Base: 1 Testar · 2 O que está comigo · 3 Andamento completo · 4 Adicionar algo novo · 5 Gestão (riscos, decisões, roadmap, sprint) · 6 Ajuda.

Regras de ordem e visibilidade:
1. Alerta de build quebrado → primeira opção "Ver o que quebrou".
2. Há PR do John esperando o Arthur → para o Arthur, "Revisar PR do John" no topo.
3. "Testar" só aparece se houver algo para testar.
4. Etapa da sprint "revisão" ou sprint vencida → "Fechar a sprint" aparece.
5. Para o John: nunca "Aprovar"; em vez disso, "Ver o que espera o Arthur".
6. Para o Arthur no PC: opção "Ver o que o PC está fazendo" (estado da vigia).

"Esperando você", por pessoa:
- **Arthur:** PRs do John sem revisão; PRs `para-testar`; issues `decisao` endereçadas a ele; issues `refinando` prontas pedindo autorização; labels inválidos.
- **John:** issues atribuídas a ele; issues `decisao` endereçadas a ele; os PRs dele com pedido de mudança.

A pessoa responde com o número ou com palavras. Cada opção chama a skill correspondente.

## 9. A vigia do PC

**O que é:** um script Python (biblioteca padrão) que roda no PC do Arthur, verifica o GitHub a cada 5 minutos **sem usar a IA** e só inicia o Claude quando há trabalho.

**Onde roda (decisão do construtor, registrada):** num **clone dedicado** em `c:\sistemas\towerdefense-agente\`, com worktrees dentro de `c:\sistemas\towerdefense-agente-wt\`. A pasta onde o Arthur trabalha (`c:\sistemas\towerdefense`) **nunca é tocada** pela vigia.

**A cada ciclo:**
1. `git fetch`; se o `main` mudou, atualiza o clone dedicado (`git pull --ff-only`). Nunca força nada.
2. Procura PRs com suíte verde e liberados para merge pela regra da seção 5.1 (homologado pelo Arthur; ou homologado pelo John + `aprovado-arthur` com actor = Arthur) → roda `aprovar` em modo automático (merge).
3. Procura PRs do agente com `refazer` válido (actor = Arthur, ou aplicado pela skill `homologar` num veredito "não homologo") → retoma a tarefa com o motivo. **Comentários soltos nunca disparam retrabalho.**
4. Procura PRs do agente com testes automáticos falhando → corrige (etapa 4) sem chamar humanos, até 2 tentativas.
5. Procura issues `pronto-para-agente` válidas (actor = Arthur) → pega **uma** por vez, a mais antiga da sprint atual.
6. Para a tarefa: cria worktree na branch `agente/issue-<n>`, troca o label para `em-andamento`, comenta na issue "comecei", e inicia `claude -p` com a skill `executar-issue <n>`.

Branches `agente/*` com commits de outra pessoa (o John tem acesso `write`, R12) são ignoradas pela vigia e geram alerta.

**`executar-issue`, sempre o processo completo:** ler a issue e as specs → `writing-plans` → `test-driven-development` + `subagent-driven-development` → `verification-before-completion` → `mattpocock-skills:code-review` → PR com `Closes #n`, resumo e como testar → label `testes-automaticos` → quando a suíte completa e o build passarem: publica o questionário (seção 5.1), troca para `homologacao` e comenta na issue.

**Quando algo sai do trilho:**
- Dúvida que só humano responde → comentário na issue com a pergunta e a quem se dirige + label `decisao`; segue para a próxima issue.
- Falhou 2 vezes → `bloqueado` + comentário com o erro; segue para a próxima.
- Mudança chegou no `main` no meio da tarefa → rebase da branch antes de abrir o PR.

**Limites de segurança (determinísticos):**
- Concorrência: 1 tarefa por vez.
- Teto de tarefas por dia, configurável (padrão 6), para proteger o limite de uso.
- Permissões da sessão headless: pode editar dentro do worktree, rodar testes e `git push` **só** para branches `agente/*`. Bloqueados: push no `main`, push forçado, `reset --hard`, `rm -rf`, merge sem `aprovar`, leitura de `.env`.
- Registro de cada ciclo e tarefa em `logs/vigia/` (fora do Git); o resumo vai como comentário na issue, para o John ver pelo celular.
- Estado da vigia (rodando, tarefa atual, última verificação) num arquivo local lido pelo menu do Arthur no PC.

**Como fica ligada:** inicia com o Windows (Agendador de Tarefas, no logon) e se reinicia se cair.

## 10. Links de teste

- **Link do dia:** cada merge no `main` gera o export web do Godot e publica na raiz do GitHub Pages.
- **Link do PR:** cada PR de branch do próprio repositório publica em `/pr-<n>/`; removido quando o PR fecha.
- **Origem do Pages (decisão do construtor, registrada):** branch `gh-pages` com subpastas, porque o modo "GitHub Actions" substitui o site inteiro a cada deploy e não permite previews independentes.
- **Projeto Godot e CI (decisão do construtor, registrada):** não fazem parte desta entrega. Serão a **primeira issue executada pela própria esteira** (item 4 da Sprint 1), servindo de teste real dela. Até lá, `aprovar` exige que passem os testes dos próprios scripts da esteira.
- O export web usa o modo **sem threads**, porque o GitHub Pages não envia os cabeçalhos que o modo com threads exige.
- Enquanto não existir projeto Godot (R10), menu e briefing mostram "ainda sem build", e tudo o mais funciona.

## 11. Configuração do GitHub

1. Criar `main` a partir de `claude/ggd-official-folder-vyw4ji` e torná-lo o branch padrão.
2. Proteção do `main`: exigir PR, 1 aprovação, aprovação de `CODEOWNERS`, sem push forçado; administradores podem passar por cima (Arthur).
3. `CODEOWNERS`: `* @arthurfjadecastro`.
4. Criar todos os labels da seção 5.
5. Milestone `Sprint 1` com as issues do `docs/ROADMAP.md`.
6. Pages: origem pela branch `gh-pages` (seção 10).

## 12. Tutorial e ajuda

**`docs/TUTORIAL.md`**, escrito para Arthur e John, sem jargão:
1. A esteira em uma figura (as 6 etapas).
2. A regra de ouro: só o Arthur autoriza e aprova.
3. Primeiros passos: Arthur (PC e celular) e John (celular: ativar plugins na conta, abrir sessão no repositório, dizer quem é).
4. Tabela de comandos e palavras-gatilho (seção 7).
5. Os labels e o que cada um significa.
6. Roteiros prontos: "tive uma ideia", "achei um bug", "quero que o PC desenvolva X", "chegou algo para testar", "o PC travou", "fim da sprint".
7. O que a vigia do PC faz e o que ela nunca faz.
8. Problemas comuns.

O `docs/PLAYBOOK_DIARIO.md` existente é incorporado ao tutorial e deixa de existir: um documento só.

**`ajuda`** é contextual: lê os mesmos dados do menu, identifica a etapa em que a pessoa está e responde com no máximo 5 linhas: onde ela está, o próximo passo, o comando ou a palavra, e o link da seção do tutorial.

## 13. Backlog futuro (registrado, não perdido)

| Item | Origem |
|---|---|
| Fluxo detalhado de feedback de teste: o que acontece quando um teste revela algo errado ou sem graça (bug vs. "não ficou divertido") | Pergunta adiada pelo Arthur em 2026-12-01. Por enquanto: comentário no PR e o PC refaz |
| Painel visual só de leitura (caminho B) | Brainstorming |
| APK Android para teste quando a versão web não bastar | MVP_ESCOPO |
| Notificações quando chega algo para testar ou aprovar | Brainstorming |

## 14. Deixado para quem construir

- Estrutura interna dos scripts e skills, nomes de funções, formato dos arquivos de estado.
- Comandos exatos do Agendador de Tarefas e flags do `claude -p`, desde que respeitem os limites da seção 9.
- Texto final do tutorial, seguindo o roteiro da seção 12.
- Como testar a vigia sem gastar uso real (simulação com repositório de teste ou modo "a seco").

## 15. Decisões do construtor (registradas para conferência)

| # | Decisão | Por quê |
|---|---|---|
| C1 | Vigia num clone dedicado, nunca na pasta do Arthur | Evita misturar o trabalho do Arthur com o do agente |
| C2 | Retrabalho só por `refazer` válido ou homologação reprovada; comentário solto nunca | Evita loop e gasto de uso |
| C3 | Na nuvem, `aprovar` só coloca o label; o merge é feito pela vigia no PC | Na nuvem não se sabe com certeza quem é a pessoa nem se o token tem poder de admin (`gh pr merge` usa GraphQL, bloqueado). Precisa ser confirmado num teste real: se o label colocado pela nuvem não aparecer como "arthurfjadecastro", o Arthur usa o app do GitHub |
| C4 | Pages pela branch `gh-pages` com subpastas | Permite link por PR |
| C5 | Godot e CI viram a primeira issue da esteira | Mantém esta entrega focada e testa a esteira com trabalho real |

## 16. Decisões do Arthur

Em 2026-12-01 o Arthur pediu "o mais fácil e menos burocrático, que não dê problema no processo" para as duas decisões abaixo. As escolhas são do construtor, dentro desse critério.

- **D-A · Quem homologa:** basta um gestor, exceto no trabalho do John, que só o Arthur homologa (seção 5.1).
- **D-B · Conta do agente:** a conta do Arthur, com as travas da seção 17. Nenhuma conta nova a criar.

## 17. Identidade do agente (D-B)

O agente do PC usa o `gh` do Arthur (`arthurfjadecastro`). Para isso não abrir furo:

| Risco | Trava |
|---|---|
| O agente colocar um label de autorização que pareça do Arthur | Nas sessões do agente, a vigia define `TD_AGENTE=1`. Um gancho `PreToolUse` do projeto **bloqueia**, quando `TD_AGENTE=1`, qualquer comando que mencione `pronto-para-agente`, `aprovado-arthur`, `refazer`, `homologado`, `esteira:homologacao`, `esteira:resposta`, `esteira:decisao`, `esteira.py homologar`, `esteira.py responder`, `esteira.py registrar-decisao` ou que faça merge. O próprio `esteira.py homologar` também recusa com `TD_AGENTE=1` (assim como `responder` e `registrar-decisao`). Determinístico, não depende da IA obedecer |
| Não distinguir PR do agente de PR do Arthur | PR do agente = branch `agente/*`, aberto pela vigia; o corpo começa com "Feito pelo agente do PC" |
| Não distinguir commits | O clone dedicado tem `git config user.name "Agente PC"`; o briefing já mapeia esse nome |
| Arthur não poder "pedir mudanças" no próprio PR (R8) | Não é necessário: o retrabalho usa o label `refazer` (C2) |
| Comentários do agente parecerem do Arthur | A vigia ignora comentários (C2); os do agente começam com "[agente]" |

Se um dia a separação precisar ser total (por exemplo, mais pessoas no projeto), a troca por uma conta bot muda só a autenticação do clone dedicado.

## 18. Critérios de aceite

1. "oi" no PC e numa sessão na nuvem mostra o menu correto para Arthur e para John (pessoa perguntada na nuvem).
2. `novo` cria issue com o tipo certo e `entrada`, sem milestone.
3. `pronto-para-agente` colocado pelo John é **ignorado** pela vigia e vira alerta para o Arthur; colocado pelo Arthur, a tarefa começa em até 5 minutos.
4. O agente do PC entrega PR com testes passando, revisão feita, label `para-testar` e comentário na issue.
5. `aprovado-arthur` colocado pelo John não faz merge; colocado pelo Arthur, só faz o merge com a suíte verde **e** `homologado`.
5b. Um PR com teste falhando nunca chega à homologação.
5c. `homologar` conduz o questionário na conversa e registra no PR as respostas por critério, a experiência e o veredito.
6. PR do John não entra no `main` sem a aprovação do Arthur (proteção do GitHub).
7. Sem trabalho, a vigia não inicia o Claude (zero uso de IA ocioso).
8. `ajuda` responde o próximo passo correto em 3 situações diferentes.
9. Tutorial cobre os 6 roteiros da seção 12.
