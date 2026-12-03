---
name: homologar
description: 'Conduz a homologação de um PR e registra no GitHub. Use quando disserem "homologar", "testei o #N" ou "homologação". Comentário solto nunca vale como homologação.'
---

# Homologar

1. Se a pessoa é desconhecida, pergunte "Arthur ou John?" antes de tudo. Pergunte também o número do PR, se não foi dito.
2. Rode `python tools/esteira.py questionario --pr <N>` (em Mac/Linux, `python3`). Se disser que a issue não tem "Critérios de aceite" ou que o PR não aponta para uma issue, pare e peça isso à pessoa: não invente critérios. A segunda linha da saída (depois do título do questionário) é `Versão em teste: <sha7> (último commit em <data hora> (Brasília))`: mostre-a à pessoa.
3. Antes de qualquer pergunta, pergunte "Você testou essa versão (<sha7>, último commit em <data hora> Brasília)?". Se a resposta for não, oriente a testar a versão atual e pare: nada é gravado. Guarde o `<sha7>` para o passo de registrar.
4. Faça **uma pergunta por vez** na conversa, na ordem da saída. Para cada critério, a resposta é sim, nao ou parcial. Depois vêm a experiência de jogar, o teste no celular, o comentário livre e o veredito (homologo, ressalvas ou nao). Experiência e celular entram no `comentario`.
5. Ao final, mostre um resumo das respostas e peça confirmação ("Posso registrar?"). Sem confirmação, não grave.
6. Grave num arquivo temporário (fora do repositório) um JSON assim:
   `{"criterios": {"<texto do critério>": "sim|nao|parcial"}, "comentario": "...", "veredito": "homologo|ressalvas|nao"}`
7. Rode `python tools/esteira.py homologar --pr <N> --pessoa <Arthur|John> --respostas <arquivo.json> --sha <sha7>`.
8. Mostre as ações devolvidas, sem acrescentar nada. Se disser que a homologação não vale para o PR, explique: só o Arthur homologa trabalho do John. Se disser que o PR mudou depois do teste, nada foi gravado: peça para testar a versão nova e comece de novo. Se disser "Parei no meio", parte já foi gravada: mostre o que foi feito e o que falhou, e ofereça repetir com as mesmas respostas e o mesmo `--sha` (repetir é seguro). Se disser que a conta do GitHub é de outra pessoa, nada foi gravado: confirme quem está homologando antes de tentar de novo.
9. Termine perguntando o próximo passo.
