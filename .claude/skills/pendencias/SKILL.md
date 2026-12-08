---
name: pendencias
description: Lista o que está esperando a pessoa, com links. Use quando pedirem "pendências", "o que está comigo", "lista" ou "o que espera o Arthur".
---

# Pendências

1. Se a pessoa é desconhecida, pergunte "Arthur ou John?" uma vez por sessão.
2. Rode `python tools/esteira.py pendencias --pessoa <Arthur|John>` (em Mac/Linux, `python3`).
3. Apresente a saída sem inventar nada: os pedidos de resposta primeiro (diga que dá para responder com a skill `responder`), depois os alertas (inclusive "Pedido parado" e história autorizada que depende de algo aberto), depois o que espera a pessoa, que já vem numa tabela pronta (Issue, Atividade, Onde fica), os "Avisos leves" quando houver e as issues abertas por etapa, cada uma com seu link; "bloqueada por #n" indica dependência ainda aberta. Se o GitHub estiver indisponível, diga isso e mostre o resto.
   A tabela é mostrada como veio, sem reescrever linhas nem trocar a ordem (primeiro o que é da sprint de agora, depois o que está sem sprint, por último o futuro; dentro de cada grupo, por prioridade). **Issue** é o número com o link. **Atividade** começa pelo verbo do que a pessoa faz (Homologar, Revisar o PR do John, Decidir, Autorizar, Fazer, Ajustar o seu PR, Responder, Registrar, Resolver o conflito). **Onde fica** diz quando (Agora, Sem sprint, o nome da sprint ou Futuro), o marco, o que é (PR em homologação, pedido de resposta, a etapa da issue) e, se houver, "bloqueada por #n". Alertas sem número ficam em linhas antes da tabela.
4. Termine perguntando: "Por qual item quer começar?"

## Métricas

Se a pessoa disser "métricas" ou "como estamos indo", leia a "Sprint atual" no `docs/ROADMAP.md` e rode `python tools/esteira.py metricas --sprint "<Sprint atual do docs/ROADMAP.md>"`. Mostre o resultado sem inventar: "sem dados" é normal nas primeiras sprints.

Só lê: nunca escreve no GitHub.
