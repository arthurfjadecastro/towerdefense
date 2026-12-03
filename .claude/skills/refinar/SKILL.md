---
name: refinar
description: 'Refina uma issue: nível, prioridade, tamanho, pai e hipótese. Use quando disserem "refinar", "refinar o #N" ou "detalhar".'
---

# Refinar

1. Se a pessoa é desconhecida, pergunte "Arthur ou John?" antes de tudo. Se `TD_AGENTE=1`, não refine: só o Arthur ou o John.
2. Descubra a issue (número). Se não disseram, pergunte qual.
3. Pergunte, **uma pergunta por vez**:
   - Nível: épico, história ou tarefa?
   - Prioridade, explicando em uma linha: P0 = bloqueia o marco atual ou quebra o jogo; P1 = necessária para fechar o marco atual; P2 = próximo horizonte; P3 = algum dia (sempre relativa ao marco atual, revista no fechamento da sprint).
   - Tamanho (só se for história): P, M ou G?
   - Pai: tarefa vai sob uma história; história vai sob um épico; épico não tem pai. Qual o número?
   - Hipótese (opcional): qual (`H-xx`) esta issue ajuda a testar?
4. Para história: escreva com a pessoa a frase "Como jogador, quero… para…" e os critérios de aceite. Mostre o texto e, **só com confirmação**, grave no corpo da issue antes de refinar: `gh api -X PATCH repos/arthurfjadecastro/towerdefense/issues/<n> -f body="<corpo>"` (mantenha o que já estava no corpo).
5. Mostre o resumo (issue, nível, prioridade, tamanho, pai, hipótese) e peça confirmação ("Posso refinar?"). Sem confirmação, não grave.
6. Rode `python tools/esteira.py refinar --issue <n> --nivel <epico|historia|tarefa> --prioridade <P0|P1|P2|P3> [--tamanho <P|M|G>] [--pai <m>] [--hipotese <H-xx>]` (em Mac/Linux, `python3`).
7. Se o comando recusar, mostre a mensagem em palavras simples (nada foi alterado) e volte à pergunta que corrige. Se parar no meio, mostre o que já foi feito e o que falhou.
8. Mostre o resultado e pergunte o próximo passo.
