---
name: fechar-marco
description: 'Fecha o marco atual do Tower Defense Tactics, registra o que se aprendeu, adapta o roadmap e abre o marco seguinte. Use quando Arthur ou John disserem "fechar marco", "fechar o marco" ou "fim do marco", ou escolherem "Fechar o marco" no menu. Nada é alterado sem o "ok" dos dois.'
---

# Fechar marco

Fechar um marco é raro. Siga `docs/ROADMAP.md`, seção "Como o roadmap se adapta", item 3. Use o GitHub só por `gh api` (REST): os subcomandos `gh issue`, `gh pr` e `gh repo` usam GraphQL, que é bloqueado na nuvem. O repositório é o do remoto `origin` (hoje `arthurfjadecastro/towerdefense`). A etiqueta do marco é o campo `Etiqueta` da seção "Marco atual" do `docs/ROADMAP.md` (por exemplo `marco-1`). Passos:

0. **A release vem primeiro.** Nada do marco está na versão principal antes dela. O PR do marco é o campo `PR` da seção "Marco atual" (branch no campo `Branch`, issue da release no campo `Release`). Se ele ainda está aberto:
   - o PR do marco recebe a etiqueta `homologacao` (com os testes verdes): `gh api -X POST repos/<dono>/<repo>/issues/<PR>/labels -f "labels[]=homologacao"`, com o "sim" de quem está na sessão;
   - o Arthur e o John jogam a última versão no link (campo `Link`) e cada um faz a homologação no PR do marco (skill `homologar`). O merge exige as duas positivas, na versão atual, de contas diferentes do GitHub; qualquer envio novo pede as duas de novo;
   - com as duas, o Arthur diz `aprovar` no PC (skill `aprovar`): o PR do marco entra na versão principal e fecha a issue da release;
   - as histórias contidas no marco são fechadas à mão, cada uma com o "sim" de quem está na sessão: `gh api -X PATCH repos/<dono>/<repo>/issues/<i> -f state=closed`.
   Sem o merge da release, pare aqui: o marco não fecha.
1. **Levantar.** Rode `python .claude/hooks/briefing.py --texto`. Liste as issues do marco com `gh api "repos/<dono>/<repo>/issues?labels=<etiqueta>&state=all&per_page=100"` (itens com `pull_request` são PRs, não issues). A resposta vem em páginas de 100: se vierem 100 itens, peça a página seguinte (`&page=2`, depois `&page=3`, e assim por diante) até vir menos de 100. Separe fechadas, abertas e bloqueadas.
2. **Conferir a saída.** O marco só fecha se o "Sai quando" da seção "Marco atual" estiver cumprido. Diga à pessoa se está, e por quê. Se há issue aberta do marco, diga quais são e pare, a menos que a proposta do passo 5 diga para onde vai cada uma. Issue aberta com `futuro` não conta como aberta do marco.
3. **Métricas.** Rode `python tools/esteira.py metricas --marco <etiqueta> --anterior <etiqueta do marco anterior>` (sem `--anterior` no Marco 1) e mostre o resultado: velocidade, tempo de fluxo, homologação de primeira, bugs escapados e build verde, com a comparação. "Sem dados" é normal; não invente número.
4. **Retrospectiva** (uma vez, tudo junto): o que atrapalhou o processo? O que se aprendeu neste marco? Algum teste mudou o que achávamos (hipóteses H-xx)?
5. **Propor** (não executar ainda) em uma tabela. Regra: nada é escrito que não tenha sido mostrado nesta proposta e aprovado. A tabela lista TODA escrita do passo seguinte:
   - o marco seguinte, que vira o "Marco atual" no roadmap, com os campos novos (`Marco`, `Etiqueta`, `Objetivo`, `Sai quando`). Os campos `Branch`, `PR`, `Link` e `Release` do marco seguinte só entram quando a linha do marco seguinte estiver preparada; até lá, ficam de fora. Preparar a linha é passo do Arthur (ou do agente, a pedido dele), feito depois do merge da release: criar a branch `versao-em-teste/<etiqueta>` a partir da versão principal, a issue da release (nível história, com "Critérios de aceite"), o PR da branch para a versão principal com `Closes #<release>`, e escrever `Branch`, `PR`, `Link` e `Release` em "Marco atual", para a skill `ajustar` ter os campos;
   - o status de cada marco na tabela "Marcos do MVP";
   - cada issue aberta do marco e o seu destino: fica (e aí o marco não fecha), troca a etiqueta para o marco seguinte, ou vai para `futuro`; com o motivo;
   - cada resposta de "o que atrapalhou" que vai virar issue `processo` (com o título de cada uma);
   - a linha nova do "Histórico de ajustes".
   Respeite a regra: se um teste derrubou H-01, H-02 ou H-03, o marco seguinte não começa e o trabalho volta ao núcleo.
6. **O "ok" é dos dois.** Quem está na sessão dá o seu. O do outro vem de um pedido de resposta para os dois, "Fechar o Marco N?", criado pela skill `pedir` (`--quem Arthur --quem John --regra todos`). Sem esse pedido decidido a favor de fechar, não execute nada.
7. **Com os dois "ok", faça só o que a proposta mostrou, nesta ordem:**
   - registre cada resposta de "o que atrapalhou" como issue de processo: `python tools/esteira.py novo --tipo processo --titulo "..." --descricao "..." --autor <Arthur|John>`;
   - mude o destino de cada issue aberta aprovado na proposta:
     - para o marco seguinte: `gh api -X POST repos/<dono>/<repo>/issues/<i>/labels -f "labels[]=<etiqueta do marco seguinte>"` e depois `gh api -X DELETE repos/<dono>/<repo>/issues/<i>/labels/<etiqueta>`;
     - para o futuro: `gh api -X POST repos/<dono>/<repo>/issues/<i>/labels -f "labels[]=futuro"` e depois `gh api -X DELETE repos/<dono>/<repo>/issues/<i>/labels/<etiqueta>`;
   - por último, atualize `docs/ROADMAP.md`: a seção "Marco atual" com os campos do marco seguinte, o status na tabela "Marcos do MVP" e uma linha no "Histórico de ajustes"; se uma decisão do escopo mudou, atualize `docs/MVP_ESCOPO.md`.
   - No fechamento do último marco, a seção "Marco atual" fica com `- Marco: nenhum (MVP concluído)` e sem o campo `Etiqueta`.
8. **Mostrar** o diff dos arquivos e perguntar se pode fazer commit. Commit com a mensagem `Fecha o Marco N e abre o Marco N+1` e, na nuvem, o trailer `Feito-por: <nome>`.

Nunca feche o marco sem o "ok" do Arthur e do John.
