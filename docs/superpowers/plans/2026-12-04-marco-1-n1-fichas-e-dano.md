# Marco 1 · N1 · Fórmula de dano e fichas de dados (#62) · Plano

> Primeira história da pilha do Marco 1 (épico #57). Autorizada pelo Arthur em 2026-12-04, que pediu para avançar sem perguntas: as escolhas marcadas [C] são do construtor.

**Goal:** a fórmula de dano do GDD §11.6 em código puro, os contratos de dados das unidades e da torre, os números da proposta de status (PR #55) em `jogo/dados/` e as metas de tempo para matar conferidas por teste.

**Spec:** `docs/superpowers/specs/2026-12-04-marco-1-nucleo-design.md` (seções 1, 2 e 3) e `docs/STATUS_V0.md` do PR #55.

## Global Constraints

- TDD: teste visto falhando antes do código. Testes: `GODOT=<godot> bash .github/scripts/rodar-testes-do-jogo.sh`, sem nenhuma linha `SCRIPT ERROR`.
- `jogo/nucleo/` não usa nós, cenas nem `SceneTree`.
- Nenhum número de balanceamento em código de regra: tudo em `jogo/dados/`.
- Os números são proposta aguardando o John (#21, #58, #68).

## Review Focus

- Ataque 0 ou defesa altíssima: o dano nunca fica abaixo de 1.
- Divisão exata (vida 100, dano 20): não vira um golpe a mais por erro de ponto flutuante.
- Id de ficha que não existe: o catálogo devolve nulo, sem erro.
- Campo com nome errado num `.tres` vira zero em silêncio: o teste de contrato confere que nenhum número obrigatório é zero.
- Mudar um número de status tem de quebrar o teste da meta correspondente, e só ele.

---

## Task 1 · Fórmula de dano

`jogo/nucleo/combate/dano.gd` (`class_name Dano`):

- `static func por_golpe(ataque: float, defesa: float) -> float`: ataque × 100 ÷ (100 + defesa), mínimo 1.
- `static func golpes_para_matar(vida: float, dano_por_ataque: float) -> int`: arredonda para cima, mínimo 1.

Testes em `jogo/testes/nucleo/combate/test_dano.gd`: defesa 0, defesa 100 (metade), caso base (20 contra 10 = 18,18), dano mínimo, defesa 200, arredondamento, divisão exata.

## Task 2 · Contratos de dados

`jogo/nucleo/fichas/`: `FichaUnidade` (enums `Lado` e `Linha`), `FichaNivelTorre`, `FichaTorre`. Campos na seção 3 do desenho. `era_exigida` existe em `FichaNivelTorre` e fica em 0 no Marco 1 (#68).

## Task 3 · Dados e catálogo

- `jogo/dados/unidades/{infantaria,arqueiro,cavalaria}.tres`, `jogo/dados/inimigos/fraco_{infantaria,arqueiro,cavalaria}_{1,2,3}.tres`, `jogo/dados/torres/torre.tres`, com os números do PR #55.
- Recompensa por abate por nível: 15, 18 e 20 de Comida; 8, 9 e 10 de Ouro (dentro da faixa do GDD §4.2) [C, vira pedido na história da economia].
- `jogo/dados/catalogo.gd` (`class_name Catalogo`): listas `TROPAS` e `INIMIGOS`, `unidade(id)` e `torre()`. Índice explícito, sem listar pastas [C].

Testes em `jogo/testes/dados/test_catalogo.gd`: contrato de cada ficha, custos, bloqueio e torre do GDD, pontos de onda da D3, inimigo mais forte a cada nível.

## Task 4 · Metas de tempo para matar

`jogo/testes/dados/test_metas_de_status.gd`: as metas M1 a M8 do PR #55, calculadas das fichas com `Dano`. M1 é decisão do John (D9); M2 a M8 são proposta.
