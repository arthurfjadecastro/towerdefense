---
name: ajuda
description: Ajuda contextual da esteira. Use quando disserem "ajuda", "help", "como avanço" ou "não sei o que fazer".
---

# Ajuda

1. Se a pessoa é desconhecida, pergunte "Arthur ou John?" uma vez por sessão.
2. Rode `python tools/esteira.py ajuda --pessoa <Arthur|John>` (em Mac/Linux, `python3`).
3. Mostre a resposta (até 5 linhas): onde a pessoa está, o próximo passo, a palavra ou comando e o link `docs/TUTORIAL.md#<seção>`. Não acrescente links nem comandos que não vieram da saída.
3b. Se a pessoa quer mudar algo no jogo do marco atual, o caminho é pedir direto no chat (skill `ajustar`), mesmo que a saída aponte outro passo: dentro do marco ninguém espera autorização.
4. Termine perguntando: "Quer que eu faça esse próximo passo com você?"

Só lê: nunca escreve no GitHub.
