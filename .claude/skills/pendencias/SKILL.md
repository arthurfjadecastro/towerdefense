---
name: pendencias
description: Lista o que está esperando a pessoa, com links. Use quando pedirem "pendências", "o que está comigo", "lista" ou "o que espera o Arthur".
---

# Pendências

1. Se a pessoa é desconhecida, pergunte "Arthur ou John?" uma vez por sessão.
2. Rode `python tools/esteira.py pendencias --pessoa <Arthur|John>` (em Mac/Linux, `python3`).
3. Apresente a saída sem inventar nada: os pedidos de resposta primeiro (diga que dá para responder com a skill `responder`), depois os alertas (inclusive "Pedido parado" e, do jeito antigo do painel, a história "autorizada, mas depende de #n"), depois o que espera a pessoa, que já vem numa tabela pronta (Issue, Atividade, Onde fica), os "Avisos leves" quando houver e a fila do marco atual por etapa ("Fila do Marco N, por etapa"), cada issue com seu link; "bloqueada por #n" indica dependência ainda aberta. Se o GitHub estiver indisponível, diga isso e mostre o resto.
   A tabela vem pronta: mostre como veio, sem reescrever linhas nem mudar a ordem. O significado das colunas está em `docs/TUTORIAL.md#tabela-do-que-espera-voce`.
   Linhas como "Autorizar", "Revisar o PR do John" ou "história autorizada que depende de algo aberto" vêm do jeito antigo do painel. Dentro do marco elas não são porta de entrada: o agente não espera por elas para executar um pedido (skill `ajustar`).
4. Termine perguntando: "Por qual item quer começar?"

## Métricas

Se a pessoa disser "métricas" ou "como estamos indo", leia o campo `Etiqueta` da seção "Marco atual" no `docs/ROADMAP.md` e rode `python tools/esteira.py metricas --marco <Etiqueta do "Marco atual" do docs/ROADMAP.md>`. Mostre o resultado sem inventar: "sem dados" é normal no começo do marco.

Só lê: nunca escreve no GitHub.
