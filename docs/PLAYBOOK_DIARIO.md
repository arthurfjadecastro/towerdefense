# Playbook diário · Arthur e John

Como funciona o dia a dia do projeto com o Claude: o briefing ao dizer "oi", a rotina de trabalho e o fechamento de cada sprint.

---

## Como funciona

```mermaid
flowchart LR
  A[Abre o Claude Code<br/>no projeto] --> B[Gancho de início<br/>coleta os dados]
  B --> C[(Git · Issues · PRs<br/>builds · ROADMAP)]
  A --> D[Você diz 'oi']
  D --> E[Claude apresenta<br/>o briefing]
  E --> F[Escolhe a tarefa<br/>e trabalha]
  F --> G[Commit com #issue,<br/>push, fecha a issue]
  G -.->|próximo 'oi'| B
```

Ao abrir uma sessão nova, um script (`.claude/hooks/briefing.py`) roda sozinho, em cerca de 5 segundos. Ele coleta:

- a sprint atual e o dia dela (`docs/ROADMAP.md`);
- as issues da sprint no GitHub: abertas, fechadas, bloqueadas, aguardando decisão;
- commits de cada um desde a **sua** última visita, em todas as branches;
- pull requests, o último build e os links para testar no celular;
- alertas: sprint atrasada, bloqueio há mais de 2 dias, build quebrado, commit sem autor.

Quando você diz "oi" (ou "bom dia", "e aí"), o Claude transforma isso num resumo de até ~25 linhas. A qualquer momento, `/briefing` refaz o resumo.

**O que o briefing mostra:** onde estamos na sprint · o que Arthur fez e o que John fez · links para testar no celular · o que falta fazer, de cada um · pendências e quem destrava · sugestão para hoje.

---

## Passo a passo

### Parte A · Uma vez, cada um na sua máquina

| # | Passo | Como | Pronto quando |
|---|---|---|---|
| A1 | Ter o projeto | `git clone https://github.com/arthurfjadecastro/towerdefense.git` (ou `git pull` se já tem) | A pasta tem `CLAUDE.md` e `docs/` |
| A2 | **Identidade dos commits** | Dentro da pasta: `git config user.name "Arthur"` (ou `"John"`) | `git config user.name` mostra seu nome |
| A3 | GitHub CLI | Instalar `gh` e rodar `gh auth login` com a sua conta | `gh auth status` mostra sua conta |
| A4 | Python | Python 3.10 ou mais novo | `python --version` (ou `python3`) |
| A5 | Abrir no Claude Code | Abrir a pasta no VS Code, no app desktop ou no terminal (`claude`). Se o Claude Code pedir para confiar no projeto, aceite: é isso que liga o gancho | — |
| A6 | Testar | Sessão nova, digite `oi` | O briefing aparece com seu nome |

**Por que o passo A2 importa:** hoje os commits do repositório estão em nome de "Claude", e o briefing não consegue dizer quem fez o quê. Em sessões do Claude na nuvem (claude.ai/code), o autor continua sendo "Claude". Nesse caso, a mensagem do commit leva uma linha `Feito-por: Arthur` ou `Feito-por: John`; o `CLAUDE.md` já pede isso ao Claude.

### Parte B · Uma vez, no repositório (Arthur, com o Claude)

| # | Passo | Por quê |
|---|---|---|
| B1 | Criar o branch `main` a partir do atual e torná-lo padrão no GitHub | Hoje o padrão é `claude/ggd-official-folder-vyw4ji`; o link de teste e o briefing usam o branch principal |
| B2 | Criar as labels: `em-andamento`, `bloqueado`, `revisao`, `decisao`, `hipotese`, `futuro`, `marco-1`, `marco-2`, `marco-3` | O briefing usa `bloqueado` e `decisao` nos alertas |
| B3 | Criar o milestone `Sprint 1` (fim 2026-12-07) e as 7 issues da Sprint 1 do ROADMAP, com responsável | Vira a lista de tarefas que o briefing mostra |
| B4 | Quando existir o projeto Godot: workflow que exporta para web e publica no GitHub Pages a cada push no `main` | Gera o link de teste no celular. O repositório é público, então o Pages é gratuito |
| B5 | Commit e push destes arquivos (`CLAUDE.md`, `docs/`, `.claude/`) | Para o John receber tudo no `git pull` |

O Claude faz B1 a B3 e B5 quando você pedir. B4 é o item 4 da Sprint 1.

### Parte C · Todo dia

1. Abra uma sessão nova do Claude Code na pasta do projeto e diga **oi**.
2. Leia o briefing. Escolha uma tarefa (o Claude sugere até 3).
3. Ao começar uma issue, coloque nela a label `em-andamento`. Pode pedir ao Claude: "comecei a #5".
4. Trabalhe com o Claude. Ideia nova no meio do caminho: "registra como ideia". Vira uma issue com a label `futuro` e não entra na sprint (regra no ROADMAP).
5. Travou? "A #6 está bloqueada porque…": label `bloqueado` + comentário. Precisa do outro decidir? Label `decisao`.
6. Ao terminar: commit citando a issue (`Monta o greybox da praia (#6)`), push, e fecha a issue com um comentário dizendo como testou.

### Parte D · Toda semana (sprint de terça a segunda)

1. Na segunda, um dos dois roda **`/fechar-sprint`**.
2. O Claude levanta o que fechou e o que ficou aberto, e faz três perguntas: o que aprendemos, se algum teste mudou o que achávamos, e se entrou ideia nova.
3. Ele propõe o destino de cada item aberto, os ajustes no roadmap e a próxima sprint.
4. Com o "ok" de um de vocês, ele fecha o milestone, abre o próximo e atualiza o `docs/ROADMAP.md`, incluindo uma linha no histórico de ajustes.

É assim que o roadmap se adapta: por evidência, uma vez por semana, com registro do porquê.

---

## Limites (para não esperar o que não existe)

| Limite | Consequência |
|---|---|
| O gancho roda no Claude Code (terminal, VS Code, app desktop) com o projeto aberto | No chat comum do claude.ai não há gancho. Lá, peça "rode o briefing" num projeto com o repositório conectado |
| "Desde a sua última visita" fica guardado **na sua máquina** | Em outra máquina, a primeira vez mostra as últimas 24 horas |
| O briefing só vê o que está no Git e no GitHub | Conversa de WhatsApp ou decisão falada só aparece se virar issue ou commit |
| A janela máxima é de 7 dias | Depois de uma semana fora, use o `/fechar-sprint` ou a página do milestone |
| Sem GitHub autenticado | O briefing mostra só a sprint e os commits, e avisa |

## Problemas comuns

| Sintoma | Causa provável | Solução |
|---|---|---|
| "oi" não traz briefing | Sessão retomada, não nova, ou projeto não confiado | Abra sessão nova; aceite confiar no projeto; ou use `/briefing` |
| Commits como "não identificado" | Passo A2 não feito, ou sessão na nuvem sem `Feito-por:` | Faça o A2 |
| "GitHub indisponível" | `gh` sem login | `gh auth login` |
| Sem link de teste | Workflow do Pages ainda não existe | Item 4 da Sprint 1 |

## Arquivos envolvidos

| Arquivo | Papel |
|---|---|
| `CLAUDE.md` | Diz ao Claude para apresentar o briefing ao ouvir uma saudação |
| `.claude/settings.json` | Liga o gancho de início de sessão e bloqueia comandos destrutivos |
| `.claude/hooks/briefing.py` | Coleta os dados (só leitura, sem dependências) |
| `.claude/briefing.json` | Quem é quem: nomes no Git e contas no GitHub |
| `.claude/skills/briefing/` | Formato do briefing e comando `/briefing` |
| `.claude/skills/fechar-sprint/` | Comando `/fechar-sprint` |
| `.claude/briefing-state.local.json` | Sua última visita (local, fora do Git) |
