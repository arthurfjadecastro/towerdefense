---
name: aprovar
description: 'Aprovação de PR, só para o Arthur. Use quando disserem "aprovar", "pode fazer merge" ou "ok no #N".'
---

# Aprovar

Serve para a release do marco (o merge do PR do marco na versão principal) e para os PRs da esteira. Pedido do marco no dia a dia não passa por aqui: é executado na branch do marco (skill `ajustar`).

1. Só o Arthur aprova. Se a pessoa for John ou desconhecida, pergunte "Arthur ou John?"; se for John, explique que só o Arthur pode aprovar e pare.
2. Pergunte o número do PR, se não foi dito.
3. Diga o que será conferido: suíte de testes verde, homologação válida (no PR do marco, a do Arthur e a do John, positivas, na versão atual, de contas diferentes do GitHub) e, na nuvem, apenas a marcação de aprovação.
4. Rode `python tools/esteira.py aprovar --pr <N> --pessoa Arthur` (em Mac/Linux, `python3`).
5. Mostre o resultado exatamente como veio. Na nuvem só marca a aprovação; para concluir o merge, o Arthur diz "aprovar" no PC (por enquanto nada no PC faz o merge sozinho). A marca e as homologações valem só para a versão atual do PR: se chegar commit novo, é preciso homologar e aprovar de novo.
6. Depois do merge do PR do marco, lembre os passos seguintes da release: fechar à mão as histórias contidas no marco e seguir com a skill `fechar-marco`. Depois do merge de um PR da esteira, traga a versão principal para a branch do marco (campo `Branch`), para o link do marco não parar de atualizar por conflito nem por desencontro do fluxo de publicação (o motivo está nas regras do `CLAUDE.md`).
7. Termine perguntando o próximo passo.
