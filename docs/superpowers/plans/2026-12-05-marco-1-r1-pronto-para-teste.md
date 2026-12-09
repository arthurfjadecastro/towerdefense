# Marco 1 · R1 · Pronto para o teste dos produtores (#118) · Plano

> Última história da pilha do Marco 1 (épico #57). Não cria regra nem tela nova: prova que o marco está pronto para o Arthur e o John testarem (`docs/MVP_ESCOPO.md`, seção 6) e conserta o que a prova achar. Decisões marcadas [C] são do construtor.

**Goal:** a fase "praia de Troia" inteira roda do começo ao fim, no núcleo e na tela, sem erro; cada item do Marco 1 do escopo aponta para os testes que o provam; o registro da partida grava o que o roteiro de teste pede; e existe um guia curto para quem vai testar.

**Architecture:** testes de ponta a ponta no núcleo (partida roteirizada com defesa de verdade) e na tela (a `TelaPartida` jogada por toques simulados até o resultado), mais um documento de conferência. Defeito achado é corrigido aqui com TDD se for pequeno (até cerca de 30 linhas de código de produção); se for maior, pare e relate ao controlador, que abre uma história própria.

**Spec:** `docs/MVP_ESCOPO.md`, seções 3 (Marco 1) e 6; `docs/superpowers/specs/2026-12-04-marco-1-nucleo-design.md`; `docs/ROTEIRO_TESTE_MARCO_1.md` (está no PR #56; leia com `git show origin/definicao/roteiro-teste-marco-1:docs/ROTEIRO_TESTE_MARCO_1.md`).

## Global Constraints

- TDD para todo conserto. Suíte: `bash .github/scripts/rodar-testes-do-jogo.sh`, código 0, sem `SCRIPT ERROR`.
- Nenhum número de balanceamento muda aqui: se a fase estiver fácil ou difícil demais, isso vai para o relatório, não para os dados (os números são do John).
- Os testes de ponta a ponta não fixam quem ganha: fixam que a partida termina, sem erro, e que duas execuções são idênticas.
- Conferência visual no PC em tempo real e na web, como manda o `LEIA-PRIMEIRO.md`.
- Commits citam `#118`.

## Review Focus

- A partida inteira com defesa chega ao fim (vitória ou derrota) em menos passos que o limite; nunca fica presa.
- Nenhum erro nem aviso do motor na saída dos testes de ponta a ponta nem no console do navegador.
- O registro final tem todos os campos do roteiro de teste, com valores coerentes entre si (abates por fonte somam o total; vidas perdidas por rota somam as vidas perdidas).
- A tela aguenta a fase inteira: nenhuma peça de desenho sobrando visível no fim, nenhum painel aberto por trás do resultado.
- O guia de teste não promete nada que o jogo não faz.

---

## Task 1 · Partida inteira com defesa, no núcleo

**Arquivos:** teste em `jogo/testes/nucleo/partida/test_partida_inteira_com_defesa.gd` (use os ajudantes de `jogo/testes/apoio/`)

Roteiro fixo na praia de Troia, só com comandos da `Partida`: constrói as torres que o Ouro inicial paga; compra tropas com a bandeira em pontos das três rotas (infantaria na frente, arqueiros atrás); a cada onda, gasta o que tem (repetir tropa; evoluir torre quando o Ouro der); antecipa algumas ondas; manda uma tropa de uma rota para outra no meio da partida.

**Testes:**
- a partida termina (vitória ou derrota) em menos de 30 000 passos, sem erro;
- duas execuções do mesmo roteiro dão o mesmo registro, texto a texto, e a mesma lista de comandos;
- reexecutar a lista de comandos gravada (replay) dá o mesmo registro;
- coerência do registro: abates por fonte somam os abates; inimigos criados = abatidos + que chegaram + vivos no fim; Comida e Ouro nunca negativos em nenhum passo; vidas entre 0 e 20;
- o mesmo roteiro **sem** defesa perde, e **com** defesa abate mais e perde menos vidas (a defesa serve para alguma coisa; sem fixar número);
- tempo de parede do teste inteiro abaixo de 20 s (aviso no relatório se passar de 10 s).

## Task 2 · Fase inteira pela tela

**Arquivos:** teste em `jogo/testes/telas/partida/test_fase_inteira_na_tela.gd`

A `TelaPartida` com a praia de Troia, processamento automático desligado, `_process` com delta fixo e 2x: os comandos entram pelos nós da tela (botões, painel do castelo, card da torre, toques no mapa pelo viewport), não pela partida.

**Testes:**
- a fase vai até a tela de resultado, sem erro;
- no fim: nenhum painel, card ou menu aberto atrás do resultado; os desenhos não têm peça visível de quem não existe mais (tropas, inimigos, flechas, barras de vida);
- o texto do registro mostrado no fim tem as linhas da partida e as da tela;
- quantidade de nós da tela no fim não passa do dobro da do começo (não vaza nó).

## Task 3 · Conferência do escopo

**Arquivos:** criar `docs/MARCO_1_CONFERENCIA.md`

Uma tabela com os 11 itens do Marco 1 (`docs/MVP_ESCOPO.md`, seção 3): para cada um, a história e o PR que o entregou, os arquivos de teste que o provam, e o que ficou como proposta aguardando o John (com o número do pedido). Depois, os quatro pontos da seção 6, cada um com a prova. E uma lista "Fora do que foi pedido ou diferente do GDD", se houver. Só fatos conferidos no código e nos testes: para cada linha, abra o teste e confirme que ele existe e passa.

Se algum item não tiver teste que o prove, escreva o teste (ou relate se o item não foi feito).

## Task 4 · Fase inteira na web e guia de teste

**Arquivos:** criar `docs/GUIA_TESTE_MARCO_1.md`

1. Exporte para a web e jogue a fase com toques de verdade pelo `web_captura.mjs` (comprar tropas, pôr a bandeira, construir e evoluir torre, selecionar e mover, antecipar onda, pausa tática, 2x, menu, até o resultado e o registro). Capturas dos momentos principais em `capturas/` com o prefixo `r1_`. Anote erros do console do navegador (tem de ser zero).
2. No PC, em tempo real, a mesma volta em 540 × 960 e 450 × 975.
3. Meça na web quantos quadros por segundo a fase mantém na onda mais cheia (uma conta simples por `requestAnimationFrame` no script de captura) e anote.
4. Escreva o guia para o Arthur e o John, curto e em linguagem simples: o que dá para fazer nesta versão, como fazer cada coisa (um passo por linha), o que ainda é provisório (formas simples no lugar da arte, sem som, números aguardando o John com a lista de pedidos), e como mandar o registro da partida depois de jogar. Não repita o roteiro de teste: aponte para ele.

## Task 5 · Relatório

No relatório: o resultado da partida roteirizada (quem ganhou, vidas, duração em minutos de jogo, abates por fonte, Comida e Ouro que sobraram), para o John ter um primeiro retrato do balanceamento; o que foi consertado; o que ficou para história própria; e a medida de quadros por segundo.

---

## Notas do controlador (acrescentadas em 06/12, depois das decisões do John e das histórias T8, N16 e N17)

**Decisões.** Não há pedido de decisão aberto: todos os pedidos do Marco 1 foram respondidos (o último, #156). Na conferência (Task 3), a coluna "aguardando o John" vira "decisão que vale", com o número do pedido. Confira com `gh issue list --state all --label decisao` e com a tabela do desenho; se algum pedido novo aparecer aberto, liste-o.

**Regras que mudaram no fim e têm de estar certas no guia de teste (Task 4):**
- a ordem de mover é inviolável: a tropa vai até o destino sem parar; andando, não ataca nem é atacada (só a flecha que já estava no ar acerta; as torres continuam atirando); chegando, luta com quem estiver no raio (#142, #143, #145, #156; PR #160);
- o arqueiro alcançado segura o inimigo que encostou nele, um por arqueiro (#146; PR #161);
- a seleção mostra um círculo só, com o maior raio (#149); a fase tem 12 a 13 minutos (#147); a torre fica como está (#148).

**A partida roteirizada (Task 1)** tem de respeitar a regra nova: tropa em marcha não luta. O trecho "manda uma tropa de uma rota para outra no meio da partida" continua, e o teste confere que ela chega sem parar.

**Lista "Fora do que foi pedido ou diferente do GDD" e pendências conhecidas** (confira cada uma no código antes de escrever; tire as que já não valem):
- vidas mostradas como número, não como corações (GDD §3.4);
- arqueiro com vida 90 nos dados e ficha `fraco_arqueiro_3` sem uso em nenhuma onda;
- formas simples no lugar da arte, sem som;
- `Composicao.cabe_no_saldo` e `motivo_de_nao_caber` comparam custo e saldo por fora da `Economia` (só diverge com custo negativo nos dados, que não existe);
- a ordem para o lugar onde a tropa já está pode deixar de contar uma passagem em "passaram sem bloqueio" (janela de um instante);
- `Projeteis.avancar` devolve uma lista que só os testes usam;
- o arqueiro que segura um inimigo não volta para o lugar dele no bloco enquanto segura; no empate ele fica com o inimigo de menor número e a infantaria com o mais avançado;
- a pausa ao sair do jogo na web usa um trecho próprio (`visibilitychange`), conferido por simulação e não num celular de verdade;
- as alturas de tela 1440, 2340 e 2520 só têm teste automático, sem captura (aproveite a Task 4 para capturar pelo menos uma tela alta, 1080 × 2340 em escala, e dizer o que se vê);
- efeitos de jogo para o John avaliar no teste: dá para "bater e sair" com ordens repetidas (aceito no #143 e no #156); a tropa recém-comprada não defende até chegar à bandeira; a decisão #64 deixou as lutas mais difíceis; o arqueiro inimigo (7 u em linha reta) castiga tropa parada corpo a corpo.

**Tamanho.** Se a história ficar grande demais, a ordem de prioridade é: Task 1 e Task 2 (as provas), Task 3 (conferência), Task 4 (web e guia), Task 5. Pare ao fim de uma Task inteira e relate o que falta.
