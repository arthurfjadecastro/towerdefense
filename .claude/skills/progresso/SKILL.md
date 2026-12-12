---
name: progresso
description: Mostra em que pé está o marco, com barras de progresso e percentuais. Use quando disserem "progresso", "como estamos no marco", "em que pé estamos", "barras" ou "percentual".
---

# Progresso do marco

1. Se a pessoa é desconhecida, pergunte "Arthur ou John?" uma vez por sessão.
2. Rode `python tools/esteira.py progresso --pessoa <Arthur|John>` (em Mac/Linux, `python3`).
3. Mostre a saída exatamente como veio, dentro de um bloco de código, para as barras ficarem alinhadas. Não invente número, nem arredonde, nem some por conta própria. "sem dados" é uma resposta honesta: diga isso em vez de supor. Se o GitHub estiver fora do ar, diga isso e sugira tentar de novo mais tarde.
4. Se a pessoa pedir, explique em uma frase o que cada linha quer dizer:
   - Histórias do Marco N: quantas histórias do marco já foram entregues, isto é, já têm o código pronto e com testes passando.
   - Homologação do Marco N: quantas dessas histórias já foram testadas e aprovadas por gente. Dentro do marco não há homologação por item: essa barra anda na release, quando o Arthur e o John homologam o PR do marco e as histórias contidas fecham.
   - Decisões: quantos pedidos de decisão já foram respondidos e fechados.
   - PRs com testes verdes: quantas propostas de mudança abertas estão com os testes automáticos passando. "Pendente" quer dizer que os testes ainda estão rodando.
   - Falta entregar: as histórias que ainda não chegaram lá.
   - Esperando decisão: os pedidos abertos e quem ainda não respondeu.
   - PRs com teste falhando: mudanças que precisam de conserto antes de seguir.
5. Termine com uma pergunta de ação, como a `scrum-master` pede. Por exemplo, se há decisão esperando a pessoa: "Quer responder a #N agora?" (skill `responder`); senão: "Quer ver o que está com você?" (skill `pendencias`).

Só lê: nunca escreve no GitHub.
