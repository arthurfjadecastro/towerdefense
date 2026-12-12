---
name: testar
description: Mostra o que há para testar e onde. Use quando pedirem "testar", "o que tem pra testar", "link de teste" ou "ver o jogo".
---

# Testar

1. Se a pessoa é desconhecida, pergunte "Arthur ou John?" uma vez por sessão.
2. Rode `python tools/esteira.py testar --pessoa <Arthur|John>` (em Mac/Linux, `python3`).
3. Apresente os links e o estado do último build exatamente como vieram; explique em uma frase o que olhar em cada um, só se os dados disserem. Se não há nada para testar, diga isso.
4. Mostre também o link do marco: o campo `Link` da seção "Marco atual" do `docs/ROADMAP.md` (a saída do comando ainda não traz esse link). É lá que fica a última versão do marco; o rodapé do jogo mostra `v<versão> · <código>` do último envio que passou nos testes.
5. Termine perguntando: "Quer testar agora? Se quiser mudar algo no jogo do marco, é só pedir (por exemplo \"aumente o ouro em 30%\"). A homologação (\"homologar\") fica para a release do marco e para os PRs da esteira."

Só lê: nunca escreve no GitHub.
