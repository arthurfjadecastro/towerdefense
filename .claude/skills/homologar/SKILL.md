---
name: homologar
description: 'Conduz a homologação de um PR e registra no GitHub. Use quando disserem "homologar", "testei o #N" ou "homologação". Comentário solto nunca vale como homologação.'
---

# Homologar

1. Se a pessoa é desconhecida, pergunte "Arthur ou John?" antes de tudo. Pergunte também o número do PR, se não foi dito.
2. Rode `python tools/esteira.py questionario --pr <N>` (em Mac/Linux, `python3`). Se disser que a issue não tem "Critérios de aceite" ou que o PR não aponta para uma issue, pare e peça isso à pessoa: não invente critérios.
3. Faça **uma pergunta por vez** na conversa, na ordem da saída. Para cada critério, a resposta é sim, nao ou parcial. Depois vêm a experiência de jogar, o teste no celular, o comentário livre e o veredito (homologo, ressalvas ou nao). Experiência e celular entram no `comentario`.
4. Ao final, mostre um resumo das respostas e peça confirmação ("Posso registrar?"). Sem confirmação, não grave.
5. Grave num arquivo temporário (fora do repositório) um JSON assim:
   `{"criterios": {"<texto do critério>": "sim|nao|parcial"}, "comentario": "...", "veredito": "homologo|ressalvas|nao"}`
6. Rode `python tools/esteira.py homologar --pr <N> --pessoa <Arthur|John> --respostas <arquivo.json>`.
7. Mostre as ações devolvidas, sem acrescentar nada. Se disser que a homologação não vale para o PR, explique: só o Arthur homologa trabalho do John. Se disser que a conta do GitHub é de outra pessoa, nada foi gravado: confirme quem está homologando antes de tentar de novo.
8. Termine perguntando o próximo passo.
