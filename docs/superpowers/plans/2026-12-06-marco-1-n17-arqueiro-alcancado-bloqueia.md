# Marco 1 · N17 · O arqueiro alcançado bloqueia (#158) · Plano

> História de núcleo da pilha do Marco 1 (épico #57). Aplica a decisão do John no #146 (opção B), que **muda regra** construída na história dos arqueiros (N9b). Vem depois da N16 (a ordem inviolável). Decisões marcadas [C] são do construtor.

**Goal:** o arqueiro do jogador alcançado por um inimigo corpo a corpo vira o bloqueador desse inimigo, que passa a contar como bloqueado.

**Architecture:** o vínculo é o mesmo de qualquer bloqueio (`Combate._bloquear`: `unidade.alvo`, `inimigo.bloqueador`, presa zerada, aviso às `Passagens`), criado num momento novo: quando o inimigo livre que tem o arqueiro como presa encosta nele. Nada de caminho paralelo de dano, de morte ou de registro.

**Spec:**
- Decisão #146, opção B: "O arqueiro alcançado vira o bloqueador daquele inimigo (ocupa o lugar de um bloqueio, e o inimigo conta como bloqueado)".
- GDD §5.6 (tabela: "Arqueiro | 0; só bloqueia se for alcançado, mantendo ataque e intervalo. Alcançado, vira o bloqueador daquele inimigo, que passa a contar como bloqueado") e §11.4.
- Desenho: `docs/superpowers/specs/2026-12-04-marco-1-nucleo-design.md`, seção 7, item "Arqueiros", subitem "Arqueiro alcançado".

## A regra, por inteiro

1. **Quando:** um inimigo corpo a corpo livre (sem bloqueador) que tem como presa um arqueiro do jogador (unidade que atira, de tropa parada no ponto de defesa) e está em contato com ele (`MedidasDoPasso.em_contato`). No passo do contato, o arqueiro passa a bloqueá-lo.
2. **Um por arqueiro** [C]: o arqueiro alcançado segura um inimigo por vez ("ocupa o lugar de um bloqueio"). Se vários encostam no mesmo passo, fica com o de menor id (a regra de hoje para a mira do alcançado). Os outros continuam atacando o arqueiro sem estar bloqueados, pela regra da presa (#64).
3. **Não é a capacidade da ficha:** `bloqueio` do arqueiro continua 0 nos dados. O arqueiro nunca avança para bloquear nem é escolhido na distribuição normal de bloqueios; só bloqueia quem o alcançou. Não mude `_pode_bloquear` para os arqueiros.
4. **Ataque e intervalo mantidos:** o arqueiro que bloqueia atira no inimigo que segura (a mira dele é esse inimigo enquanto durar o bloqueio), com o ataque, o intervalo e a flecha de sempre. Sem bônus nem penalidade. Ele não sai do lugar.
5. **O inimigo bloqueado pelo arqueiro** se comporta como qualquer bloqueado: para, bate no bloqueador em contato, não toma outra presa, não conta mais como livre. As outras unidades da tropa podem ajudar a batê-lo pela regra de ajuda que já existe; nenhuma unidade corpo a corpo livre "toma" o bloqueio do arqueiro [C].
6. **Fim do bloqueio:** morto o inimigo, o arqueiro volta a mirar o mais avançado no raio. Morto o arqueiro, vale a regra de sempre da unidade que morre bloqueando (herança para outra unidade da tropa, ou o inimigo fica livre). A ordem de mover solta o inimigo como em qualquer bloqueio.
7. **Registro** [C]: "atacaram sem bloqueio" continua contando o inimigo no momento em que ele toma a primeira presa (ele saiu para atacar sem estar bloqueado); a partir do contato ele é um bloqueado da tropa do arqueiro e não entra em "passaram sem bloqueio" por ela.
8. **Arqueiro inimigo** não muda: não toma presa, não é "alcançado" e não bloqueia.

## Global Constraints

- TDD: cada item da regra entra com teste que falha antes. Suíte: `bash .github/scripts/rodar-testes-do-jogo.sh`, código 0, sem `SCRIPT ERROR`.
- Núcleo puro; testes de regra criam a ficha no próprio teste.
- Valor esperado de teste antigo só muda se a regra nova explica (os de `test_arqueiro_atacado.gd` mudam; liste cada um com antes, depois e porquê).
- O vínculo é criado só por `Combate._bloquear`.
- Nenhum número de balanceamento muda. Nenhum caso de carga piora (3× antes, 3× depois).
- Commits citam `#158`.

## Review Focus

- O inimigo só fica bloqueado no passo do contato, nunca antes (enquanto anda até o arqueiro ele é livre e outra unidade pode bloqueá-lo pela regra normal).
- Dois inimigos no mesmo arqueiro: um bloqueado, o outro atacando sem bloqueio; morto o primeiro, o segundo passa a ser o bloqueado no passo seguinte em que estiver em contato.
- Arqueiro morto pelo inimigo que ele segurava: o inimigo não fica com bloqueador morto.
- Infantaria livre da mesma tropa com o inimigo no alcance: antes do contato ela o bloqueia (regra normal, e o arqueiro nunca chega a bloquear); depois do contato não rouba o bloqueio.
- Partida reproduzível.

---

## Task 1 · O arqueiro alcançado vira bloqueador

**Arquivos:** `jogo/nucleo/combate/arqueiros.gd`, `combate.gd` (e `presas.gd` se for o lugar do contato); testes em `jogo/testes/nucleo/combate/test_arqueiro_atacado.gd`.

**Testes:**
- inimigo com raio toma o arqueiro como presa, anda até ele e encosta: no passo do contato `inimigo.bloqueador` é o id do arqueiro e `arqueiro.alvo` é o id do inimigo; no passo anterior o bloqueador era 0;
- bloqueado, o inimigo bate no arqueiro e o arqueiro atira nele no intervalo dele (conte as flechas e o dano em N passos, com a ficha do teste);
- dois inimigos encostam no mesmo passo: o de menor id fica bloqueado, o outro não; os dois batem no arqueiro; morto o bloqueado, o outro passa a bloqueado;
- o arqueiro morre: o inimigo fica livre (tropa sem outra unidade que herde) ou passa para a herdeira (tropa com infantaria livre), como na regra de sempre;
- infantaria livre com o inimigo no alcance antes do contato: ela bloqueia e o arqueiro não;
- infantaria que fica livre depois do contato: ajuda (se a regra de ajuda a alcança) mas o bloqueador continua sendo o arqueiro;
- ordem de mover a tropa: o inimigo fica livre no passo da ordem;
- registro: o inimigo contou uma vez em "atacaram sem bloqueio"; não conta em "passaram sem bloqueio" pela tropa do arqueiro enquanto bloqueado.

## Task 2 · Partidas, carga e desenho

- Partidas inteiras antes e depois: explique cada mudança de registro pela regra; atualize valores esperados só nesses casos.
- Carga: tabela 3× antes e 3× depois.
- Desenho, seção 7: o subitem "Arqueiro alcançado" é reescrito pela regra deste plano, com "Decidido no #146 (opção B)"; na tabela "O que depende do John" sai a linha do #146. Aproveite e tire também as linhas do #147 (decidido: 12 a 13 minutos, nada muda no jogo), do #148 (decidido: a torre fica como está) e do #149 (decidido: a seleção mostra só o maior raio), se ainda estiverem lá, citando cada decisão onde o desenho fala do assunto.
