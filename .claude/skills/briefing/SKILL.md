---
name: briefing
description: Briefing diário do Tower Defense Tactics. Relatório completo; a entrada principal é a skill menu. Use quando Arthur ou John pedirem "briefing", "o que rolou", "onde estamos", "status do marco".
---

# Briefing diário

A entrada principal do dia é a skill `menu` (saudações como "oi" e "bom dia" vão para ela). Esta skill é o relatório completo: use quando pedirem "briefing", "o que rolou", "detalhes" ou "andamento completo". O cabeçalho e o menu do dia vêm do bloco "Painel e menu" dos dados.

## 1. Dados

- Se o contexto da sessão já tem um bloco "# Dados do briefing" (injetado pelo gancho de início de sessão, com o "Painel e menu" do dia), use-o.
- Senão, ou se a pessoa pedir para atualizar, rode: `python .claude/hooks/briefing.py --texto` (em Mac/Linux, `python3`).
- Para detalhe de uma issue específica, use `gh api repos/<dono>/<repo>/issues/<n>` (nunca `gh issue`: o GraphQL é bloqueado na nuvem). Não invente nada que não esteja nos dados.

## 2. Formato da resposta

Se os dados dizem "Pessoa: desconhecido" (comum nas sessões na nuvem, pelo celular), pergunte primeiro "Arthur ou John?" e use a resposta no briefing e no trailer `Feito-por:` dos commits da sessão. Se a pessoa pedir "desde segunda" (ou outra data), rode o script com `--desde AAAA-MM-DD`.

Comece cumprimentando a pessoa pelo nome. Depois, nesta ordem, só com as seções que têm conteúdo:

1. **Onde estamos** — uma linha: o marco atual, o objetivo e o "sai quando" (seção "Marco" dos dados), mais a próxima da fila do painel. A fila não é porta de entrada: dentro do marco, os dois pedem no chat e o agente executa (skill `ajustar`).
2. **Desde a sua última visita** — o que avançou, agrupado por pessoa: *Arthur fez…*, *John fez…* (commits, issues fechadas, PRs). Traduza mensagens técnicas para linguagem simples. Se nada mudou, diga isso em uma linha.
3. **Para testar no celular** — o link do marco (fixo, `https://arthurfjadecastro.github.io/towerdefense/teste/`, campo `Link` da seção "Marco atual" do `docs/ROADMAP.md`; o painel e o `testar` mostram também o estado da última checagem), os outros links dos dados (versão web, APK) e se o último build passou. Se não há link, diga o que falta para ter.
4. **O que precisa fazer** — os itens abertos de quem está falando primeiro, depois os do outro, cada um com o link da issue.
5. **Pendências e alertas** — decisões aguardando, bloqueios, alertas calculados. Diga quem destrava cada um.
6. **Sugestão para hoje** — no máximo 3 itens, priorizando o que destrava o outro.

## 3. Regras

- Máximo de ~25 linhas. Links sempre clicáveis.
- Não execute nenhuma tarefa nem altere arquivos no briefing; ele só informa. Pergunte no fim: "Por onde quer começar?".
- Se o GitHub estiver indisponível, diga isso e mostre o resto.
- Commits "não identificados" devem aparecer com um lembrete do passo 2 de `docs/TUTORIAL.md#primeiros-passos-arthur`.
- Se o menu do painel trouxer a opção "Fechar o marco" (o marco atual não tem issue aberta), sugira rodar `/fechar-marco`.
