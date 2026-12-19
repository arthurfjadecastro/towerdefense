---
name: novo
description: 'Registra como issue uma ideia, bug ou mudança para outro marco, para depois ou fora do MVP. Use quando disserem "quero adicionar", "tive uma ideia", "achei um bug", "mudança", "quero uma arte" ou "adicionar algo novo". Pedido do marco atual (ajuste, correção, mudança no que está em teste) é da skill ajustar, que executa na hora.'
---

# Novo

1. Se a pessoa é desconhecida, pergunte "Arthur ou John?" antes de tudo.
1a. **É pedido de arte nova?** Imagem ou animação que entra no jogo como arquivo ("quero uma arte", "crie a arte de"); a regra está em `docs/TUTORIAL.md#arte-nova-quem-pede-e-quem-gera`. Arte para outro marco ou para depois é registrada em qualquer sessão, com `--futuro`. Arte do marco atual: se a sessão tem as ferramentas do PixelLab (nomes começando por `mcp__pixellab__`), não registre, porque quem gera é esta sessão, pela skill `ajustar`; sem elas, o pedido vira issue mesmo sendo do marco atual. Pule o passo 1b e, no lugar da entrevista do passo 2, pergunte, uma coisa por vez: o que é, onde aparece no jogo e se há referência (descrição, ou imagem enviada para `arte/referencias/`). O título começa por `Arte:`, o tipo é `mudanca` e um dos critérios é "A arte aparece na versão em teste, no lugar pedido". Siga do passo 4 em diante. Não desenhe no lugar; a única exceção é a provisória pedida com essa palavra (limite 2 da seção).
1b. **É do marco atual?** Pedido de ajuste, correção ou mudança no que está em teste no marco atual (seção "Marco atual" do `docs/ROADMAP.md`) não vira issue: diga que vai executar agora e siga a skill `ajustar`. Bug do que está em teste no marco atual também vai para a `ajustar` (correção). Esta skill é para ideia de outro marco, para depois ou fora do MVP, para bug de outra coisa ou que a pessoa quer só registrar para depois, e para mudança na própria esteira. Na dúvida, pergunte: "É para mudar agora, no jogo do marco, ou para depois?".
2. Faça uma entrevista curta, **uma pergunta por vez**: o que é, por que importa, como saber que ficou pronto (esses viram os critérios de aceite).
3. Classifique o tipo (`ideia`, `bug`, `mudanca`, `definicao` ou `hipotese`) e mostre à pessoa antes de criar.
3b. Se for `bug`, pergunte "Afeta alguma história já entregue? (#n)"; se disser um número, passe `--relacionada <n>` no comando.
4. Ideia para outro marco, para depois ou fora do MVP entra com `--futuro`. Sem `--futuro` (etapa entrada) só o que a pessoa quer registrar sem executar agora: bug a investigar, mudança na esteira. A issue é refinada depois e entra num marco quando chegar a vez; quando for do marco atual, basta pedir no chat (skill `ajustar`). Exceção: o pedido de arte do marco atual (passo 1a) entra sem `--futuro`; arte para outro marco ou para depois, com `--futuro`.
5. Mostre o resumo (título, tipo, descrição, critérios) e peça confirmação ("Posso registrar?"). Sem confirmação, não grave.
6. Rode `python tools/esteira.py novo --tipo <tipo> --titulo "<título>" --descricao "<descrição>" --criterio "<critério>" [--criterio ...] [--futuro] [--relacionada <n>] --autor <Arthur|John>` (em Mac/Linux, `python3`).
7. Mostre o resultado (número e link) e pergunte o próximo passo. Num pedido de arte, diga também: "A sessão do PC do Arthur gera e responde na issue. Só anda com ela aberta."
