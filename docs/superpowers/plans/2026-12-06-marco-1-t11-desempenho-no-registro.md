# Marco 1 · T11 · Desempenho medido no registro (#169) · Plano

> História pequena de tela da pilha do Marco 1 (épico #57). O jogo nunca foi medido num celular de verdade; aqui o próprio jogo passa a medir, e o número sai no registro que os produtores colam depois de jogar. Decisões marcadas [C] são do construtor.

**Goal:** o registro da partida diz, para 1x e para 2x, a média de quadros por segundo, o pior quadro e quantos quadros foram lentos.

**Architecture:** só tela. `MedidasDaTela` (que já mede pausas e tempo em 2x pelo `delta` do quadro) ganha a contagem de quadros; `RegistroNaTela` ganha as linhas. O núcleo não sabe de quadro nem de relógio de parede.

**Spec:** issue #169; roteiro de teste do Marco 1 (hipótese de desempenho, H-12); `docs/MARCO_1_CONFERENCIA.md`, seção 5 (pendência do desempenho num celular).

## A medida [C]

- Conta o quadro quando a partida está em curso e sem pausa (nem tática, nem de menu). Separa por velocidade: 1x e 2x.
- De cada quadro usa o `delta` que a tela já recebe no `_process`.
- Quadro com `delta` acima de 1,0 s não entra (é a volta de outra aba ou de outro aplicativo, não lentidão do jogo); quantos foram descartados aparece no registro.
- Quadro lento: `delta` acima de 33,4 ms (abaixo de 30 quadros por segundo).
- Guarda só números (quantidade, soma, maior, lentos, descartados) por velocidade: nada de lista por quadro.

## As linhas no registro (depois das linhas da tela que já existem)

```
quadros por segundo em 1x: 58 (pior quadro 41 ms; 12 lentos de 20431)
quadros por segundo em 2x: 55 (pior quadro 64 ms; 30 lentos de 5120)
quadros descartados por volta ao jogo: 2
```

Sem quadro medido numa velocidade: `quadros por segundo em 2x: sem medida`. A média é quadros ÷ soma dos deltas, arredondada para inteiro; o pior quadro em milissegundos inteiros (para cima).

## Global Constraints

- TDD. Suíte: `bash .github/scripts/rodar-testes-do-jogo.sh`, código 0, sem `SCRIPT ERROR`.
- `jogo/nucleo/` não muda.
- Medir não aloca por quadro nem refaz texto por quadro: o texto do registro só é montado quando o registro é pedido.
- Os testes usam `delta` fixo passado ao `_process` (nunca o relógio de parede).
- `tela_partida.gd` até 450 linhas.
- Commits citam `#169`.

## Review Focus

- Pausa tática, pausa de menu e partida encerrada não contam quadro.
- A troca entre 1x e 2x no meio da partida põe cada quadro na velocidade em que ele rodou.
- O quadro gigante da volta ao jogo não estraga a média nem o pior quadro.
- Divisão por zero quando não houve quadro numa velocidade.

---

## Task 1 · A contagem e as linhas

**Arquivos:** `jogo/telas/partida/medidas_da_tela.gd`, `registro_na_tela.gd` (e a ligação que alimenta as medidas); testes em `jogo/testes/telas/partida/test_registro_na_tela.gd`.

**Testes:** 100 quadros de 0,02 s em 1x → `50 (pior quadro 20 ms; 0 lentos de 100)`; um quadro de 0,05 s no meio → pior 50 ms e 1 lento; 10 quadros em 2x depois de trocar a velocidade → vão para a linha de 2x; quadros em pausa tática e com o menu aberto não contam; quadro de 2,0 s → descartado e contado em "descartados"; sem nenhum quadro em 2x → `sem medida`; depois do fim da partida nada mais conta; o texto do registro traz as três linhas no formato acima, depois das que já existiam; medir 1000 quadros não cria objeto nem muda o texto guardado (contador).

## Task 2 · Guia e conferência

- `docs/GUIA_TESTE_MARCO_1.md`: em "Para ler o registro", como ler as três linhas (em palavras simples: acima de 50 está liso; abaixo de 30 está lento; "lentos" são os quadros que demoraram demais), e o pedido de anotar a onda em que ficou lento continua.
- `docs/MARCO_1_CONFERENCIA.md`: a pendência do desempenho num celular passa a dizer que o registro mede e que falta o número de um celular de verdade.
- Na web (Chrome sem janela, 540 × 960): jogue pelo menos duas ondas, abra o registro e capture as linhas (`t11_web_registro.png`); diga os números no relatório.
