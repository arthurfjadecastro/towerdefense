# Marco 1 · N2 · Relógio em passos fixos, pausas e 2x (#63) · Plano

> Segunda história da pilha do Marco 1 (épico #57). Decisões marcadas [C] são do construtor.

**Goal:** o relógio que converte o tempo real de cada quadro em passos fixos de 0,05 s, com pausa de menu, pausa tática e 2x. Só a regra; os botões vêm na história T6.

**Spec:** `docs/superpowers/specs/2026-12-04-marco-1-nucleo-design.md`, seções 2 e 5; GDD §3.2 e §17; D6.

## Global Constraints

- TDD. Testes: `GODOT=<godot> bash .github/scripts/rodar-testes-do-jogo.sh`, sem `SCRIPT ERROR`.
- Código puro em `jogo/nucleo/partida/`, sem relógio de parede: o tempo do quadro vem de fora.

## Review Focus

- Quadro enorme (aba voltou do fundo): no máximo 8 passos, e o resto é descartado [C].
- Tempo passado em pausa não é cobrado ao retomar.
- Soma de quadros de 1/60 s não perde um passo por erro de conta.
- Menu aberto por cima da pausa tática: fechar volta para a pausa tática [C].
- Velocidade fora de 1 e 2 é recusada sem mudar a atual.

---

## Task 1 · `Relogio`

`jogo/nucleo/partida/relogio.gd` (`class_name Relogio`):

- `PASSOS_POR_SEGUNDO = 20`, `DURACAO_DO_PASSO`, `MAXIMO_DE_PASSOS_POR_QUADRO = 8`, `enum Pausa { NENHUMA, TATICA, MENU }`.
- `static passos_de(segundos) -> int`: conversão usada pelas regras (75 s = 1500 passos).
- `consumir(delta_real) -> int`: quantos passos rodar agora.
- `contar_passo()`, `passo`, `segundos()`.
- `aceita_comandos() -> bool`: falso em qualquer pausa (D6).
- `definir_velocidade(1 ou 2) -> bool`, `pausar_tatica()`, `pausar_menu()`, `retomar()`.

Testes em `jogo/testes/nucleo/partida/test_relogio.gd` (21 testes).
