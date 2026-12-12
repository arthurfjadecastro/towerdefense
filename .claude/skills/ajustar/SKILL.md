---
name: ajustar
description: 'Executa na hora um pedido do Arthur ou do John dentro do marco atual, na branch do marco, e atualiza o link de teste. Use quando disserem "ajustar", "ajuste", "aumente", "diminua", "mude", "troque", "deixe mais", "pode mudar", "corrija", "conserte" ou "achei um bug no que está em teste" sobre o jogo do marco atual (o que está em teste). Ideia para outro marco, para depois ou fora do MVP vai para a skill novo.'
---

# Ajustar

Dentro do marco atual, o Arthur e o John pedem e você executa na hora. Não espere etiqueta de autorização, pedido de resposta nem homologação por item: a aprovação fica só na release do marco. Todo o trabalho vai para uma linha só, a branch do marco, que tem um PR aberto para a versão principal; cada envio atualiza o mesmo link de teste. A regra está em `docs/TUTORIAL.md#regra-de-ouro`.

Use o GitHub só por `gh api` (REST): `gh issue`, `gh pr` e `gh repo` usam GraphQL, que é bloqueado na nuvem. O `<dono>/<repo>` sai de `git remote get-url origin`.

1. **Quem pede.** Se a pessoa é desconhecida, pergunte "Arthur ou John?" antes de tudo.
2. **A linha do marco.** Leia em `docs/ROADMAP.md`, seção "Marco atual", os campos `Branch`, `PR`, `Link` e `Release`. Se faltar algum, pare e avise: não adivinhe a branch.
3. **Trazer a branch.** `git fetch origin`, `git switch <Branch>` (cria a cópia local a partir da `origin` se ainda não existe) e `git pull --rebase`. Se houver mudança local que não é deste pedido, pare e pergunte o que fazer com ela.
4. **Classificar o pedido** e dizer a classificação à pessoa em uma linha:
   - **Ajuste**: número, dado ou texto do que o jogo já tem ("aumente o ganho de ouro em 30%", "troque o nome da tropa"). Segue o caminho curto.
   - **Correção**: algo do que está em teste não funciona como deveria (bug do marco atual).
   - **Mecânica nova**: regra que o jogo ainda não tem. Na dúvida entre ajuste e mecânica nova, é mecânica nova.
   - **Fora do marco**: para outro marco, para depois ou fora do MVP, ou bug de outra coisa. Não execute: chame a skill `novo`, que registra como `futuro`.
   - Mudança na própria esteira (`tools/`, `.claude/`, `CLAUDE.md`, documentos de processo) não é ajuste do marco: vai para a versão principal por PR próprio, com a aprovação do Arthur.
   - Pedido vago ("deixe mais difícil"): pergunte o quê e quanto antes de mexer.
   - Número ou regra de jogo pedido pelo Arthur que muda uma decisão do John: execute e avise o John no commit (passo 6), porque a voz final das regras é dele.
5. **Fazer.**
   - **Caminho curto (ajuste):** mude o teste que fixa o valor para o valor pedido, veja o teste falhar, mude o dado e rode a suíte. Se nenhum teste fixa o valor, escreva um antes, com o valor pedido, e veja-o falhar. Declare a conta e o arredondamento na resposta e no commit (por exemplo: "30% a mais sobre 16 dá 20,8; arredondei para 21"). Sem documento de desenho, sem plano e sem revisão em dois eixos: `superpowers:brainstorming` e `superpowers:writing-plans` não entram aqui.
   - **Correção:** reproduza o defeito com um teste que falha (`superpowers:systematic-debugging`), conserte, rode a suíte e faça uma revisão do diff antes do envio.
   - **Mecânica nova:** escreva no chat um desenho de poucas linhas (o que muda para o jogador, a regra, o que fica igual) e espere o "sim" de quem pediu. Depois, testes primeiro (`superpowers:test-driven-development`), a mudança e uma revisão do diff antes do envio.
   - **Nunca apague nem afrouxe um teste que não seja o do valor pedido.** Se outro teste quebrar por causa da mudança, diga qual e por quê ANTES de mexer nele, e só mude a expectativa que decorre do pedido. Uma partida de referência regravada (por exemplo o `test_roteiro_de_referencia`) leva, junto da expectativa nova, a nota `Mudou em <data>, pedido de <pessoa>: <causa>, antes <valor>, depois <valor>`.
   - **Onde os testes rodam.** A suíte do jogo precisa do Godot: no PC, rode `GODOT=<executável do Godot> bash .github/scripts/rodar-testes-do-jogo.sh`. **Na nuvem não há Godot:** a suíte do jogo só roda na checagem do GitHub. Lá você escreve o teste e a mudança, envia, e a prova é a checagem do passo 8; diga isso à pessoa sem rodeio. A suíte da esteira roda em qualquer lugar: `python3 -m unittest discover -s tests -t .` (no Windows, `python`).
6. **Commit**, em palavras de jogador, citando a issue da release (campo `Release`). Ajuste pedido no chat não vira issue: o registro é a lista de commits do PR do marco.

   ```
   Ouro por inimigo derrotado sobe 30% (#264)

   Antes: 10 de ouro por inimigo. Agora: 13 (30% a mais sobre 10 dá 13).

   Pedido de: John
   Feito-por: John
   ```

   `Pedido de:` diz quem pediu e vai sempre. `Feito-por:` vai só nas sessões na nuvem, com o nome de quem está na sessão. Se o pedido do Arthur muda uma decisão do John, acrescente a linha `Avisar: John, muda a decisão <qual>` e diga isso no chat.
7. **Enviar.** O envio faz parte do pedido: não precisa perguntar. `git pull --rebase` e depois `git push`. Nunca push forçado.
   - Push recusado porque chegou commit novo: `git pull --rebase` de novo e repita.
   - Conflito no rebase: resolva só se tiver certeza do resultado (as duas mudanças ficam). Se não souber, `git rebase --abort`, pare e avise quem pediu, dizendo os arquivos em conflito.
   - **Na nuvem, push direto na branch do marco recusado por permissão** (não por conflito):
     1. Envie para a branch da sessão, sem `-u` (a origem do próximo `pull --rebase` continua sendo a branch do marco): `git push origin HEAD:<branch da sessão>`.
     2. Abra um PR para a branch do marco: `gh api -X POST repos/<dono>/<repo>/pulls -f title="<título do commit>" -f head=<branch da sessão> -f base=<Branch> -f body="<corpo do commit>"`.
     3. Espere a checagem `testes` desse PR (com o sha da branch da sessão) terminar em `success`. Esse PR publica um link próprio e temporário, que **não** é o link do marco: não o passe adiante como a versão em teste.
     4. Faça o merge: `gh api -X PUT repos/<dono>/<repo>/pulls/<n>/merge` (se o GitHub recusar o método, repita com `-f merge_method=squash`).
     5. Pegue o commit que ficou na branch do marco, `gh api repos/<dono>/<repo>/branches/<Branch> --jq .commit.sha`, e use ESSE sha no passo 8. É dele que o link do marco é refeito.
     O merge na branch do marco é livre; o merge na versão principal é só do Arthur, na release.
8. **Conferir a checagem e a publicação.** Pegue o commit da branch do marco: o enviado (`git rev-parse HEAD`) ou, no caminho por PR, o do passo 7.5. Consulte `gh api repos/<dono>/<repo>/commits/<sha>/check-runs` a cada minuto ou dois. Os testes do jogo levam alguns minutos, e a checagem `publicar` só aparece depois que `testes` termina: ver tudo `completed` não basta.
   - **O link só está atualizado quando existe, para esse commit, a checagem de nome `publicar` com `conclusion` `success`.** Aí diga que passou e mostre o endereço (campo `Link`) e o código curto da versão: o rodapé do jogo mostra `v<versão> · <sha7>`. Depois do `success`, o site pode levar um ou dois minutos para mostrar a versão nova.
   - `testes` com `failure`: `publicar` nem roda (fica `skipped` ou não aparece). Diga que falhou e que o link continua na versão anterior. Leia o erro, conserte com um commit novo ou desfaça com `git revert <sha>`, envie e confira de novo. Nunca push forçado.
   - `cancelled` porque chegou um envio mais novo: confira o commit mais novo da branch do marco.
   - Nenhuma checagem aparece depois de uns 5 minutos: o PR do marco pode estar em conflito com a versão principal, e aí o GitHub não roda os testes. Diga isso e avise o Arthur.
   - Consulta recusada (comum na nuvem): diga que não deu para conferir e que o link pode ainda não estar atualizado.
9. **Relatar.** O que mudou (antes e depois); o commit (título, link `https://github.com/<dono>/<repo>/commit/<sha>`, código curto e hora); o que foi testado e como (quais testes, onde rodaram, o resultado da checagem); e o que não foi testado (por exemplo: na nuvem, a suíte do jogo só rodou na checagem; ninguém jogou ainda). Termine com uma pergunta de ação: "Quer testar no link agora ou ajustar mais alguma coisa?"

Não use esta skill para a release: a homologação final é a skill `homologar` no PR do marco, e o merge é a `aprovar`, só do Arthur.
