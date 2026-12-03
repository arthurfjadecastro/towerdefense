---
name: fechar-sprint
description: 'Fecha a sprint atual do Tower Defense Tactics, registra o que se aprendeu, adapta o roadmap e abre a próxima sprint. Use quando Arthur ou John disserem "fechar sprint", "fechar a sprint" ou "fim da sprint", ou escolherem "Fechar a sprint" no menu. Nada é alterado sem o "ok" explícito.'
---

# Fechar sprint

Siga `docs/ROADMAP.md`, seção "Como o roadmap se adapta", item 3. Use o GitHub só por `gh api` (REST): os subcomandos `gh issue`, `gh pr` e `gh repo` usam GraphQL, que é bloqueado na nuvem. O repositório é o do remoto `origin` (hoje `arthurfjadecastro/towerdefense`). Passos:

1. **Levantar.** Rode `python .claude/hooks/briefing.py --texto`. Ache o número do milestone da sprint com `gh api "repos/<dono>/<repo>/milestones?state=all&per_page=100"` (campo `number` do título "Sprint N") e liste os itens com `gh api "repos/<dono>/<repo>/issues?milestone=<n>&state=all&per_page=100"`. Liste fechados, abertos e bloqueados (itens com `pull_request` são PRs).
2. **Métricas.** Rode `python tools/esteira.py metricas --sprint "Sprint N" --anterior "Sprint N-1"` (sem `--anterior` na primeira sprint) e mostre o resultado: velocidade, tempo de fluxo, homologação de primeira, bugs escapados e build verde, com a comparação. "Sem dados" é normal; não invente número.
3. **Retrospectiva** (uma vez, tudo junto): o que atrapalhou o processo? O que se aprendeu nesta sprint? Algum teste mudou o que achávamos (hipóteses H-xx)? Alguma ideia nova entrou?
4. **Propor** (não executar ainda) em uma tabela. Regra: nada é escrito que não tenha sido mostrado nesta proposta e aprovado. A tabela lista TODA escrita do passo seguinte:
   - o milestone novo ("Sprint <N+1>", com a data de vencimento) e o milestone atual que será fechado;
   - cada resposta de "o que atrapalhou" que vai virar issue `processo` (com o título de cada uma);
   - a melhoria `processo` escolhida e que ela entra no novo milestone com prioridade P1 (ou "nenhuma", com o motivo, que vai para o Histórico de ajustes);
   - cada issue aberta que será movida, para onde (próxima sprint ou backlog) e o motivo;
   - as mudanças no ROADMAP (Sprint atual, itens, horizonte, Histórico de ajustes) e o objetivo, as datas (1 semana, terça a segunda) e os itens da próxima sprint.
   Respeite a regra: se um teste derrubou H-01, H-02 ou H-03, a próxima sprint volta ao núcleo.
5. **Com o "ok" de Arthur ou John sobre a proposta acima, faça só o que ela mostrou, nesta ordem:**
   - crie o milestone da próxima sprint: `gh api -X POST repos/<dono>/<repo>/milestones -f title="Sprint <N+1>" -f due_on="<AAAA-MM-DD>T23:59:59Z"`;
   - registre cada resposta de "o que atrapalhou" como issue de processo: `python tools/esteira.py novo --tipo processo --titulo "..." --descricao "..." --autor <arthur|john>`;
   - atribua a melhoria escolhida ao novo milestone com prioridade P1: `gh api -X PATCH repos/<dono>/<repo>/issues/<i> -F milestone=<número do novo milestone>` e `python tools/esteira.py refinar --issue <i> --nivel historia --prioridade P1 --tamanho P`. Se a escolhida não couber como história, ajuste o nível com o time;
   - se o time não quiser nenhuma melhoria: não é bloqueio. Registre no "Histórico de ajustes" do ROADMAP "nenhuma melhoria escolhida: <motivo>" e siga;
   - mova cada issue aprovada para o novo milestone (`gh api -X PATCH repos/<dono>/<repo>/issues/<i> -F milestone=<número>`);
   - feche o milestone atual: `gh api -X PATCH repos/<dono>/<repo>/milestones/<n> -f state=closed`;
   - por último, atualize `docs/ROADMAP.md`: "Sprint atual", "Itens da Sprint", horizonte e uma linha no "Histórico de ajustes" (incluindo qual melhoria de processo entrou); se uma decisão do escopo mudou, atualize `docs/MVP_ESCOPO.md`.
6. **Mostrar** o diff dos arquivos e perguntar se pode fazer commit. Commit com a mensagem `Fecha sprint N e abre sprint N+1` e trailer `Feito-por: <nome>`.

Nunca feche a sprint sem o "ok" explícito de um dos dois.
