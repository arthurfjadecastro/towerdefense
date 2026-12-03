---
name: responder
description: 'Responde a um pedido de decisão e, quando todos responderam, propõe registrar. Use quando disserem "responder", "minha resposta é" ou "responder a D10".'
---

# Responder

1. Se a pessoa é desconhecida, pergunte "Arthur ou John?" antes de tudo. Se `TD_AGENTE=1`, não responda nem registre: o agente nunca responde por ninguém.
2. Rode `python tools/esteira.py pedidos --pessoa <Arthur|John>` (em Mac/Linux, `python3`) e mostre a **mensagem completa** do pedido escolhido: pergunta, todas as opções, recomendação, quem responde, regra e o que já foi respondido. Se disseram o código (por exemplo D10) ou o número, vá direto a ele; se há vários, pergunte qual.
3. Pergunte a opção (a letra). Se a pessoa quer algo que não está nas opções, não invente uma letra: guarde como comentário e sugira conversar ou acrescentar uma opção ao pedido (isso é uma escrita, só com "ok").
4. Pergunte se quer deixar um comentário (opcional).
5. Confirme: "Registro a opção <letra> (<texto>) como resposta de <pessoa>?". Sem confirmação, não grave. Cada pessoa responde pela própria conta; nunca responda por outra pessoa.
6. Rode `python tools/esteira.py responder --pedido <n> --pessoa <Arthur|John> --opcao <letra> [--comentario "<texto>"]`.
7. Se o comando recusar, mostre a mensagem em palavras simples (nada foi alterado).
8. Mostre o resultado. Se o pedido ficou **pronto para registrar**, mostre a opção escolhida e o que será destravado e proponha: "Posso registrar a decisão?". Com o "ok" de qualquer pessoa da lista, rode `python tools/esteira.py registrar-decisao --pedido <n> --pessoa <Arthur|John>`. Se parar no meio, mostre o que foi feito e o que falhou; rodar de novo continua de onde parou.
9. Se ficou **em conflito**, mostre as respostas lado a lado e proponha: conversar, escolher uma terceira opção ou adiar. Nunca escolha por eles.
10. Se a decisão tem código do escopo (por exemplo D10), proponha separadamente atualizar a linha em `docs/MVP_ESCOPO.md` pelo fluxo normal.
