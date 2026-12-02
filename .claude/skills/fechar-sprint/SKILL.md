---
name: fechar-sprint
description: Fecha a sprint atual do Tower Defense Tactics, registra o que se aprendeu, adapta o roadmap e abre a próxima sprint. Só quando Arthur ou John pedirem.
disable-model-invocation: true
---

# Fechar sprint

Siga `docs/ROADMAP.md`, seção "Como o roadmap se adapta", item 3. Passos:

1. **Levantar.** Rode `python .claude/hooks/briefing.py --texto` e `gh issue list --milestone "<Sprint N>" --state all`. Liste fechados, abertos e bloqueados.
2. **Perguntar** (uma vez, tudo junto): o que se aprendeu nesta sprint? Algum teste mudou o que achávamos (hipóteses H-xx)? Alguma ideia nova entrou?
3. **Propor** (não executar ainda) em uma tabela:
   - o destino de cada item aberto (próxima sprint ou backlog), com motivo;
   - mudanças no horizonte do ROADMAP, se a evidência pedir;
   - objetivo, datas (1 semana, terça a segunda) e itens da próxima sprint.
   Respeite a regra: se um teste derrubou H-01, H-02 ou H-03, a próxima sprint volta ao núcleo.
4. **Com o "ok" de Arthur ou John:**
   - feche o milestone atual e crie o próximo no GitHub (`gh api`), movendo as issues aprovadas;
   - atualize em `docs/ROADMAP.md`: "Sprint atual", "Itens da Sprint", horizonte e uma linha no "Histórico de ajustes";
   - se uma decisão do escopo mudou, atualize `docs/MVP_ESCOPO.md`.
5. **Mostrar** o diff dos arquivos e perguntar se pode fazer commit. Commit com a mensagem `Fecha sprint N e abre sprint N+1` e trailer `Feito-por: <nome>`.

Nunca feche a sprint sem o "ok" explícito de um dos dois.
