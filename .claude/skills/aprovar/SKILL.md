---
name: aprovar
description: 'Aprovação de PR, só para o Arthur. Use quando disserem "aprovar", "pode fazer merge" ou "ok no #N".'
---

# Aprovar

1. Só o Arthur aprova. Se a pessoa for John ou desconhecida, pergunte "Arthur ou John?"; se for John, explique que só o Arthur pode aprovar e pare.
2. Pergunte o número do PR, se não foi dito.
3. Diga o que será conferido: suíte de testes verde, homologação válida e, na nuvem, apenas a marcação de aprovação.
4. Rode `python tools/esteira.py aprovar --pr <N> --pessoa Arthur` (em Mac/Linux, `python3`).
5. Mostre o resultado exatamente como veio. Na nuvem só marca a aprovação; o merge acontece depois, no PC.
6. Termine perguntando o próximo passo.
