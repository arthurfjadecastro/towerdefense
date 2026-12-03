---
name: pendencias
description: Lista o que está esperando a pessoa, com links. Use quando pedirem "pendências", "o que está comigo", "lista" ou "o que espera o Arthur".
---

# Pendências

1. Se a pessoa é desconhecida, pergunte "Arthur ou John?" uma vez por sessão.
2. Rode `python tools/esteira.py pendencias --pessoa <Arthur|John>` (em Mac/Linux, `python3`).
3. Apresente a saída sem inventar nada: os pedidos de resposta primeiro (diga que dá para responder com a skill `responder`), depois os alertas (inclusive "Pedido parado" e história autorizada que depende de algo aberto), depois o que espera a pessoa (em ordem de prioridade: P0, P1, P2, P3), os "Avisos leves" quando houver e as issues abertas por etapa, cada uma com seu link; "bloqueada por #n" indica dependência ainda aberta. Se o GitHub estiver indisponível, diga isso e mostre o resto.
4. Termine perguntando: "Por qual item quer começar?"

## Métricas

Se a pessoa disser "métricas" ou "como estamos indo", leia a "Sprint atual" no `docs/ROADMAP.md` e rode `python tools/esteira.py metricas --sprint "<Sprint atual do docs/ROADMAP.md>"`. Mostre o resultado sem inventar: "sem dados" é normal nas primeiras sprints.

Só lê: nunca escreve no GitHub.
