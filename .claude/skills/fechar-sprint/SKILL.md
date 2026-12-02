---
name: fechar-sprint
description: 'Fecha a sprint atual do Tower Defense Tactics, registra o que se aprendeu, adapta o roadmap e abre a próxima sprint. Use quando Arthur ou John disserem "fechar sprint", "fechar a sprint" ou "fim da sprint", ou escolherem "Fechar a sprint" no menu. Nada é alterado sem o "ok" explícito.'
---

# Fechar sprint

Siga `docs/ROADMAP.md`, seção "Como o roadmap se adapta", item 3. Use o GitHub só por `gh api` (REST): os subcomandos `gh issue`, `gh pr` e `gh repo` usam GraphQL, que é bloqueado na nuvem. O repositório é o do remoto `origin` (hoje `arthurfjadecastro/towerdefense`). Passos:

1. **Levantar.** Rode `python .claude/hooks/briefing.py --texto`. Ache o número do milestone da sprint com `gh api "repos/<dono>/<repo>/milestones?state=all&per_page=100"` (campo `number` do título "Sprint N") e liste os itens com `gh api "repos/<dono>/<repo>/issues?milestone=<n>&state=all&per_page=100"`. Liste fechados, abertos e bloqueados (itens com `pull_request` são PRs).
2. **Perguntar** (uma vez, tudo junto): o que se aprendeu nesta sprint? Algum teste mudou o que achávamos (hipóteses H-xx)? Alguma ideia nova entrou?
3. **Propor** (não executar ainda) em uma tabela:
   - o destino de cada item aberto (próxima sprint ou backlog), com motivo;
   - mudanças no horizonte do ROADMAP, se a evidência pedir;
   - objetivo, datas (1 semana, terça a segunda) e itens da próxima sprint.
   Respeite a regra: se um teste derrubou H-01, H-02 ou H-03, a próxima sprint volta ao núcleo.
4. **Com o "ok" de Arthur ou John:**
   - crie o próximo milestone: `gh api -X POST repos/<dono>/<repo>/milestones -f title="Sprint <N+1>" -f due_on="<AAAA-MM-DD>T23:59:59Z"`;
   - mova cada issue aprovada: `gh api -X PATCH repos/<dono>/<repo>/issues/<i> -F milestone=<número do novo milestone>`;
   - feche o milestone atual: `gh api -X PATCH repos/<dono>/<repo>/milestones/<n> -f state=closed`;
   - atualize em `docs/ROADMAP.md`: "Sprint atual", "Itens da Sprint", horizonte e uma linha no "Histórico de ajustes";
   - se uma decisão do escopo mudou, atualize `docs/MVP_ESCOPO.md`.
5. **Mostrar** o diff dos arquivos e perguntar se pode fazer commit. Commit com a mensagem `Fecha sprint N e abre sprint N+1` e trailer `Feito-por: <nome>`.

Nunca feche a sprint sem o "ok" explícito de um dos dois.
