---
name: novo
description: 'Registra algo novo como issue, nunca direto para a execução. Use quando disserem "quero adicionar", "tive uma ideia", "achei um bug", "mudança" ou "adicionar algo novo".'
---

# Novo

1. Se a pessoa é desconhecida, pergunte "Arthur ou John?" antes de tudo.
2. Faça uma entrevista curta, **uma pergunta por vez**: o que é, por que importa, como saber que ficou pronto (esses viram os critérios de aceite).
3. Classifique o tipo (`ideia`, `bug`, `mudanca`, `definicao` ou `hipotese`) e mostre à pessoa antes de criar.
3b. Se for `bug`, pergunte "Afeta alguma história já entregue? (#n)"; se disser um número, passe `--relacionada <n>` no comando.
4. Pergunte se é para agora ou para o futuro. O padrão é "agora" (etapa entrada); só use `--futuro` se ela disser que é para depois. Nada vai direto para a execução: a issue entra na fila e só é executada depois de refinada e autorizada pelo Arthur (`pronto-para-agente`).
5. Mostre o resumo (título, tipo, descrição, critérios) e peça confirmação ("Posso registrar?"). Sem confirmação, não grave.
6. Rode `python tools/esteira.py novo --tipo <tipo> --titulo "<título>" --descricao "<descrição>" --criterio "<critério>" [--criterio ...] [--futuro] [--relacionada <n>] --autor <Arthur|John>` (em Mac/Linux, `python3`).
7. Mostre o resultado (número e link) e pergunte o próximo passo.
