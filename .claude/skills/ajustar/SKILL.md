---
name: ajustar
description: 'Executa na hora um pedido do Arthur ou do John dentro do marco atual, na branch do marco, e atualiza o link de teste. Use quando disserem "ajustar", "ajuste", "aumente", "diminua", "mude", "troque", "deixe mais", "pode mudar", "corrija", "conserte" ou "achei um bug no que está em teste" sobre o jogo do marco atual (o que está em teste). Ideia para outro marco, para depois ou fora do MVP vai para a skill novo.'
---

# Ajustar

Dentro do marco atual, o Arthur e o John pedem e você executa na hora. Não espere etiqueta de autorização, pedido de resposta nem homologação por item: a aprovação fica só na release do marco. Todo o trabalho vai para uma linha só, a branch do marco, que tem um PR aberto para a versão principal; cada envio atualiza o mesmo link de teste. A regra está em `docs/TUTORIAL.md#regra-de-ouro`.

Use o GitHub só por `gh api` (REST): `gh issue`, `gh pr` e `gh repo` usam GraphQL, que é bloqueado na nuvem. O `<dono>/<repo>` sai de `git remote get-url origin`.

1. **Quem pede.** Se a pessoa é desconhecida, pergunte "Arthur ou John?" antes de tudo.
2. **A linha do marco.** Leia em `docs/ROADMAP.md`, seção "Marco atual", os campos `Branch`, `PR`, `Link` e `Release`. Se faltar algum, pare e avise: não adivinhe a branch.
3. **Trazer a branch.** Antes de trocar, anote a branch em que a sessão começou (`git branch --show-current`): é a "branch da sessão" do caminho por PR (passo 7). Depois `git fetch origin`, `git switch <Branch>` (cria a cópia local a partir da `origin` se ainda não existe) e `git pull --rebase`. Se o `git switch` recusar porque a branch do marco já está aberta em outra pasta de trabalho (worktree, comum no PC), trabalhe nessa pasta em vez de trocar de branch aqui. Se houver mudança local que não é deste pedido, pare e pergunte o que fazer com ela.
4. **Classificar o pedido** e dizer a classificação à pessoa em uma linha:
   - **Ajuste**: número, dado ou texto do que o jogo já tem ("aumente o ganho de ouro em 30%", "troque o nome da tropa"). Segue o caminho curto.
   - **Correção**: algo do que está em teste não funciona como deveria (bug do marco atual).
   - **Mecânica nova**: regra que o jogo ainda não tem. Na dúvida entre ajuste e mecânica nova, é mecânica nova.
   - **Arte nova**: imagem ou animação que entra no jogo como arquivo (a definição e a regra estão em `docs/TUTORIAL.md#arte-nova-quem-pede-e-quem-gera`). Confira esta antes das outras. Sem as ferramentas do PixelLab na sessão (nomes começando por `mcp__pixellab__`; é o normal na nuvem): não execute nem desenhe no lugar; chame a skill `novo`. A única exceção é a provisória pedida com essa palavra (limite 2 da seção): faça-a como ajuste e chame a `novo` para a arte final. Com elas: caminho de arte do passo 5. Arte para outro marco ou para depois é "Fora do marco".
   - **Fora do marco**: para outro marco, para depois ou fora do MVP, ou bug de outra coisa. Não execute: chame a skill `novo`, que registra como `futuro`.
   - Mudança na própria esteira (`tools/`, `.claude/`, `CLAUDE.md`, documentos de processo) não é ajuste do marco: vai para a versão principal por PR próprio, com a aprovação do Arthur.
   - Pedido vago ("deixe mais difícil"): pergunte o quê e quanto antes de mexer.
   - Número ou regra de jogo pedido pelo Arthur que muda uma decisão do John: execute e avise o John no commit (passo 6), porque a voz final das regras é dele.
5. **Fazer.**
   - **Caminho curto (ajuste):** mude o teste que fixa o valor para o valor pedido, veja o teste falhar, mude o dado e rode a suíte. Se nenhum teste fixa o valor, escreva um antes, com o valor pedido, e veja-o falhar. Sem documento de desenho, sem plano e sem revisão em dois eixos: `superpowers:brainstorming` e `superpowers:writing-plans` não entram aqui.
   - **Arredondamento:** resultado quebrado vira o inteiro mais próximo, e o meio vai para cima (10,4 → 10; 10,5 → 11). Valor que já tem casas decimais na ficha (vida, ataque) mantém as casas que a ficha usa. Declare sempre a conta, na resposta e no commit ("30% a mais sobre 16 dá 20,8; arredondei para 21"). Quem pediu pode mandar arredondar de outro jeito.
   - **Correção:** reproduza o defeito com um teste que falha (`superpowers:systematic-debugging`), conserte, rode a suíte e faça a revisão (abaixo) antes do envio.
   - **Mecânica nova:** escreva no chat um desenho de poucas linhas (o que muda para o jogador, a regra, o que fica igual) e espere o "sim" de quem pediu. Depois, testes primeiro (`superpowers:test-driven-development`), a mudança e a revisão (abaixo) antes do envio.
   - **Arte nova (só com o PixelLab na sessão):** gere, confira a arte no tamanho real da tela com uma captura do jogo, rode a suíte e envie. Se a arte pede mudança de código, essa parte segue o caminho de correção ou de mecânica nova, com a revisão. Se o pedido veio de uma issue `Arte:`, o commit cita também essa issue, e a resposta vai nela. No relato (passo 9) e na issue, diga quantas gerações gastou e o saldo que sobrou.
   - **A revisão** (correção e mecânica nova): um subagente novo lendo o diff, com `superpowers:requesting-code-review` se estiver instalada. Sem subagente disponível, releia você o diff inteiro contra o pedido antes de enviar e diga que a revisão foi sua. Não é a revisão em dois eixos do processo completo.
   - **Ache TODOS os testes que o pedido toca, antes de enviar.** Além do teste do próprio valor, procure com `grep` em `jogo/testes/` (e nos guias em `docs/`) o valor antigo e os valores DERIVADOS dele: totais por onda, prêmios, textos de tela que mostram números. Exemplo: "Antecipar (+62 Comida, +31 Ouro)" é derivado do ouro por abate. Atualize os que dá para calcular, dizendo a conta.
   - **Nunca apague nem afrouxe um teste que não seja o do valor pedido.** Se outro teste quebrar por causa da mudança, diga qual e por quê ANTES de mexer nele, e só mude a expectativa que decorre do pedido. Uma partida de referência regravada leva, junto da expectativa nova, a nota `# Mudou em <data>, pedido de <pessoa>: <causa>, antes <valor>, depois <valor>`.
   - **Onde os testes rodam.** A suíte da esteira roda em qualquer lugar: `python3 -m unittest discover -s tests -t .` (no Windows, `python`). A suíte do jogo precisa do Godot: `GODOT=<executável do Godot> bash .github/scripts/rodar-testes-do-jogo.sh`.
   - **Sem Godot (comum na nuvem):**
     1. Não dá para ver o teste falhar antes. Pule essa etapa e diga isso à pessoa.
     2. Tente ter o Godot: veja em `.github/workflows/jogo.yml` a versão e como a checagem baixa o Godot, baixe do mesmo jeito para uma pasta FORA do repositório e rode `bash .github/scripts/rodar-testes-do-jogo.sh` com `GODOT` apontando para ele. Se o download for recusado ou demorar mais de uns minutos, siga sem.
     3. Sem Godot, as partidas de referência (os testes com a nota "Mudou no #NNN", que gravam passo, vidas e abates de uma partida inteira, como os de `jogo/testes/dados/test_partida_na_praia.gd`) não dá para recalcular. Envie. Se a checagem do jogo falhar nelas, leia os valores novos na saída da checagem (`gh api repos/<dono>/<repo>/actions/jobs/<id do job>/logs`) e regrave com a nota. Se não conseguir ler a saída, diga à pessoa que o link fica na versão anterior até as partidas de referência serem regravadas numa sessão com o Godot (o PC), e deixe o commit como está: não desfaça sem a pessoa pedir.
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
     3. Espere as checagens desse PR (com o sha da branch da sessão, como no passo 8) ficarem todas `completed` e nenhuma com `failure`. Esse PR publica um link próprio e temporário, que **não** é o link do marco: não o passe adiante como a versão em teste.
     4. Faça o merge: `gh api -X PUT repos/<dono>/<repo>/pulls/<n>/merge` (se o GitHub recusar o método, repita com `-f merge_method=squash`).
     5. Pegue o commit que ficou na branch do marco, `gh api repos/<dono>/<repo>/branches/<Branch> --jq .commit.sha`, e use ESSE sha no passo 8. É dele que o link do marco é refeito.
     O merge na branch do marco é livre; o merge na versão principal é só do Arthur, na release.
8. **Conferir a checagem e a publicação.** Pegue o commit da branch do marco: o enviado (`git rev-parse HEAD`) ou, no caminho por PR, o do passo 7.5. Leia as checagens dele com:

   ```
   gh api repos/<dono>/<repo>/commits/<sha>/check-runs --jq '.check_runs[] | "\(.name) \(.status) \(.conclusion)"'
   ```

   O estado da versão em teste também aparece no painel (linha `VERSÃO EM TESTE <link> · <estado>`) e no `testar`: diga isso à pessoa, para ela conferir sozinha depois. Isso não troca a espera abaixo: o link só está atualizado com a `publicar` em `success`.

   Consulte de novo a cada 30 a 60 segundos, por no máximo **20 minutos**. Duas checagens se chamam `testes`: a da esteira (rápida) e a do jogo (alguns minutos). A `publicar` só aparece depois que a `testes` do jogo termina, e só depende dela: ver tudo `completed` não basta.
   - **O link só está atualizado quando existe, para esse commit, a checagem de nome `publicar` com `conclusion` `success`.** Aí diga que passou e mostre o endereço (campo `Link`) e o código curto da versão: o rodapé da tela inicial mostra `v<versão> · <código curto>`. Depois do `success`, o site pode levar um ou dois minutos para mostrar a versão nova.
   - A `testes` do jogo com `failure`: a `publicar` nem roda (fica `skipped` ou não aparece) e o link continua na versão anterior. Diga isso. Leia o erro, conserte com um commit novo ou desfaça com `git revert <sha>`, envie e confira de novo. Nunca push forçado.
   - A `testes` do jogo passou e a `publicar` terminou com `failure`: o defeito é da publicação, não do pedido. Não desfaça nem mexa no pedido. Diga à pessoa que o link continua na versão anterior e avise o Arthur. Causa conhecida: o fluxo de publicação mudou na versão principal e a branch do marco ainda não a recebeu (a saída da checagem diz "Destino inválido"); o conserto é trazer a versão principal para a branch do marco, pelo Arthur ou pelo agente do PC.
   - A `testes` da esteira com `failure`: não segura a publicação, mas precisa ser consertada também, com um commit novo.
   - Passaram 20 minutos sem `publicar` em `success`: pare de esperar e diga isso à pessoa, com o estado de cada checagem que você viu.
   - `cancelled` porque chegou um envio mais novo: confira o commit mais novo da branch do marco.
   - Nenhuma checagem aparece depois de uns 5 minutos: o PR do marco pode estar em conflito com a versão principal, e aí o GitHub não roda os testes. Diga isso e avise o Arthur.
   - **Consulta recusada** (o `gh api` devolve erro, como HTTP 403, comum na nuvem): não insista nem tente outro comando `gh` "para testar". Não diga que o link está atualizado. Dê este recado, com os valores preenchidos: "Enviei a mudança (commit <código curto>), mas daqui não consigo ver a checagem do GitHub. O link só mostra a versão nova quando o rodapé da tela inicial disser `v<versão> · <código curto>`. Se continuar no código antigo depois de uns 15 minutos, a checagem falhou: me avise que eu olho."
   - **Se o pedido entregou uma história do marco** (a issue dela tem a etiqueta do marco e `historia`, e os critérios de aceite dela ficaram todos cobertos): depois da `publicar` em `success`, passe a história para a etapa `homologacao`, para o painel e o `progresso` contarem a entrega. Tire a etiqueta de etapa que ela tinha, `gh api -X DELETE repos/<dono>/<repo>/issues/<n>/labels/<etapa antiga>`, e ponha a nova, `gh api -X POST repos/<dono>/<repo>/issues/<n>/labels -f "labels[]=homologacao"`. Ela fica ali até a release; não é pedido de homologação por história. Entrega parcial não muda a etapa.
9. **Relatar.** O que mudou (antes e depois); o commit (título, link `https://github.com/<dono>/<repo>/commit/<sha>`, código curto e hora); o que foi testado e como (quais testes, onde rodaram, o resultado da checagem); e o que não foi testado (por exemplo: na nuvem, a suíte do jogo só rodou na checagem; ninguém jogou ainda). Termine com uma pergunta de ação: "Quer testar no link agora ou ajustar mais alguma coisa?"

Não use esta skill para a release: a homologação final é a skill `homologar` no PR do marco, e o merge é a `aprovar`, só do Arthur.
