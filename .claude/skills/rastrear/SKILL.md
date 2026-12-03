---
name: rastrear
description: 'Mostra de onde um item veio e o que o liga: hipótese, épico, história, tarefas, PR, testes e homologação. Use quando disserem "rastrear", "de onde veio" ou "o que liga o #N".'
---

# Rastrear

1. Descubra o número da issue. Se a pessoa não disse, pergunte qual.
2. Rode `python tools/esteira.py rastrear --issue <n>` (em Mac/Linux, `python3`). Só lê o GitHub; nunca altera nada.
3. Mostre a árvore como veio, e explique em palavras simples:
   - a primeira linha é a hipótese (o porquê) que o item ajuda a testar;
   - abaixo vêm o épico, a história e as tarefas, com prioridade, tamanho e se estão abertas ou fechadas;
   - a linha do PR mostra se os testes estão verdes e quem já homologou, com a versão testada.
4. Se aparecer "Aviso" ou "GitHub indisponível", diga que a árvore pode estar incompleta e ofereça tentar de novo.
5. Pergunte se querem seguir para outro item ou refinar o que estiver sem pai ou sem hipótese (skill `refinar`).
