# Marco 1 · T12 · Suíte de testes mais rápida (#170) · Plano

> Tarefa da pilha do Marco 1 (épico #57). A suíte do jogo passou de 56 para 88 segundos com os dois testes de fase inteira. Decisões marcadas [C] são do construtor.

**Goal:** a suíte inteira em 70 segundos ou menos no PC, sem apagar teste e sem enfraquecer asserção.

**Spec:** issue #170; relatório da história #118 (`.superpowers/sdd/marco-1/r1-relatorio.md`), que diz onde está o tempo dos dois testes de fase inteira (cada um cerca de 14 s, metade refazendo a partida).

## Global Constraints

- Nenhum teste é apagado; nenhuma asserção fica mais fraca; nenhum valor esperado muda.
- Só muda código de teste e de apoio de teste (`jogo/testes/`). Nada em `jogo/nucleo/` nem em `jogo/telas/`.
- Cada mutação que os relatórios da #118 e da #163 dizem que derruba um teste de fase inteira continua derrubando: refaça pelo menos estas quatro e mostre: painel deixado aberto atrás do resultado; replay divergindo; vida contada na rota errada; botão Enviar (hoje Confirmar) desligado.
- Tempo medido 3 vezes antes e 3 vezes depois, na mesma máquina, com a suíte inteira (`bash .github/scripts/rodar-testes-do-jogo.sh`).
- Commits citam `#170`.

## Review Focus

- Estado compartilhado entre testes (uma partida jogada uma vez e conferida por vários testes) não pode fazer um teste passar por causa de outro, nem depender da ordem.
- O que foi cortado é trabalho repetido, não prova.

---

## Task 1 · Medir onde está o tempo

Liste os 15 arquivos de teste mais lentos (tempo por arquivo; se o GUT não der, meça rodando arquivo por arquivo) e, dentro dos dois de fase inteira, o tempo de cada parte (partida, replay, sem defesa). Tabela no relatório.

## Task 2 · Cortar o trabalho repetido

Caminhos prováveis, a confirmar pela medida [C]:
- a partida de fase inteira jogada uma vez por arquivo e conferida por todos os testes dele (se já não for);
- o replay comparado enquanto roda, em vez de guardar e comparar depois; ou o replay da fase pela tela aproveitando o que o teste do núcleo já refaz, se a prova for a mesma (se não for a mesma, não corte);
- testes de carga que rodam mais passos do que precisam para medir;
- esperas por quadros (`wait_process_frames`) maiores que o necessário nos testes de tela.

Um corte por commit, com o tempo antes e depois de cada um.

## Task 3 · Provar que nada enfraqueceu

As quatro mutações acima, refeitas depois dos cortes, com o teste que cada uma derruba. A suíte 3 vezes: tempos e total de testes (o mesmo de antes).
