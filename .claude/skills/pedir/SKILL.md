---
name: pedir
description: 'Cria um pedido de resposta para o Arthur, o John ou os dois decidirem. Use quando disserem "preciso que o John decida", "pedir decisão" ou "pergunta para os dois".'
---

# Pedir

1. Se a pessoa é desconhecida, pergunte "Arthur ou John?" antes de tudo. O agente do PC (`TD_AGENTE=1`) pode pedir; só não pode responder nem registrar.
2. Descubra, **uma pergunta por vez**:
   - A pergunta, em uma frase.
   - As opções, cada uma com letra e texto curto (A, B, C…). Texto livre vai no comentário da resposta, não vira opção.
   - A recomendação, em até 3 linhas ("sem recomendação" vale).
   - Quem responde: Arthur, John ou os dois.
   - A regra: "todos" (padrão, decisão conjunta) ou "qualquer um" (pergunta operacional).
   - A prioridade: P0, P1, P2 ou P3.
   - Quais histórias dependem da resposta (números), se houver.
   - Se a decisão tem código do escopo (por exemplo D10), ponha no título: "D10: 2D ou 3D?".
3. Mostre o pedido completo (pergunta, opções, recomendação, quem responde, regra, o que destrava) e peça confirmação ("Posso criar o pedido?"). Sem confirmação, não grave.
4. Rode `python tools/esteira.py pedir --titulo "<título>" --pergunta "<pergunta>" --opcao A="<texto>" --opcao B="<texto>" --recomendacao "<texto>" --quem Arthur --quem John --regra <todos|"qualquer um"> [--destrava <n>] --prioridade <P0|P1|P2|P3> --autor <Arthur|John>` (em Mac/Linux, `python3`). Repita `--opcao`, `--quem` e `--destrava` quanto precisar.
5. Se o comando recusar, mostre a mensagem em palavras simples (nada foi alterado) e volte à pergunta que corrige. Se parar no meio, mostre o que já foi feito e o que falhou.
6. Mostre o link do pedido e avise quem responde: "Para responder, diga 'responder'."
