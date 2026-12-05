# Marco 1 · N11 · Ondas como o John decidiu: janela de 15 s para antecipar (#122) · Plano

> História do núcleo e da tela da pilha do Marco 1 (épico #57). Aplica no jogo a **decisão do John no pedido #67 (opção C, 2026-12-05)**, que troca a regra provisória de espera e antecipação. Decisões marcadas [C] são do construtor.

**A decisão, palavra por palavra:** "A 1ª onda só começa quando o jogador aciona o sinalizador. A partir da 2ª, as ondas são automáticas: cada onda dura 75 s, contados do início dela. O sinalizador da próxima onda aparece nos últimos 15 s, e só então o jogador pode antecipar. Não há antecipação em cadeia. Com inimigos vivos, as ondas se somam. Renda do tempo pulado e extra de até 10% como no GDD §4.3, contados dentro da janela de 15 s."

**Goal:** a próxima onda só pode ser antecipada nos últimos 15 s da espera; o sinalizador só aparece nessa janela (e antes da primeira onda); o extra da antecipação vai de 10% na abertura da janela a zero no fim dela.

**O que já vale e não muda:** a primeira onda só começa por comando; cada onda seguinte começa sozinha 75 s depois do **início** da anterior (antecipada ou não); as ondas se somam com inimigos vivos; a renda do tempo pulado conta segundos inteiros [C].

**O que muda:** hoje dá para antecipar a qualquer momento depois da primeira onda, inclusive várias seguidas (cadeia), e o extra é proporcional ao tempo pulado sobre a espera inteira.

**Architecture:** a regra fica no sistema `Ondas` e na conta do `Premio`; a janela é um dado da fase. A tela não decide nada: pergunta ao núcleo se o sinalizador está à vista.

**Spec:** `docs/superpowers/specs/2026-12-04-marco-1-nucleo-design.md`, seção 9 (que esta história reescreve); GDD §3.1 e §4.3; pedido #67.

## Global Constraints

- TDD: teste visto falhando antes do código. Suíte: `bash .github/scripts/rodar-testes-do-jogo.sh`, código 0, sem `SCRIPT ERROR`.
- `jogo/nucleo/` é código puro. Nenhum número de balanceamento no código: a janela vem da `FichaFase`.
- Tempo em passos (`Relogio.passos_de`). Passos exatos dos testes calculados à mão, com a conta no comentário.
- `jogo/telas/` não muda o estado da partida por conta própria e não repete regra: usa o que o núcleo diz.
- Os testes das histórias anteriores que fixavam a regra provisória (antecipar fora da janela, antecipar em cadeia, extra sobre a espera inteira, sinalizador sempre à vista depois da primeira onda) mudam para a regra nova; o relatório diz quais e por quê. Nenhum outro teste é enfraquecido.
- Conferência visual no PC em tempo real e na web, como manda o `LEIA-PRIMEIRO.md`.
- Commits citam `#122`.

## Review Focus

- Antecipar fora da janela é recusado e não paga nada, nem pelo botão nem pelo toque duplo.
- Sem cadeia: logo depois de antecipar (ou de a onda começar sozinha), a seguinte só pode ser antecipada 60 s depois.
- O valor que o botão mostra é exatamente o que a partida paga no mesmo passo.
- Na borda: com exatamente 15 s faltando a janela está aberta e o extra é o máximo; com 0 s não há o que antecipar.
- A tela não mostra sinalizador nem deixa abrir o painel da onda fora da janela; se a janela fecha (a onda começou) com o painel aberto, ele fecha.
- A última onda não tem próxima: nenhum sinalizador.

---

## Task 1 · A janela no núcleo

**Arquivos:** `jogo/nucleo/fichas/ficha_fase.gd`, `jogo/dados/fases/praia_de_troia.tres`, `jogo/testes/apoio/fabrica.gd`, `jogo/nucleo/sistemas/ondas.gd`, `jogo/nucleo/sistemas/premio.gd`, `jogo/nucleo/partida/recusa.gd`, `jogo/nucleo/partida/partida.gd` (só se precisar repassar); testes em `jogo/testes/nucleo/sistemas/test_ondas.gd`, `test_premio.gd` (ou onde o prêmio é testado hoje), `jogo/testes/nucleo/partida/test_partida_com_ondas.gd`, `test_partida_economia.gd`, `jogo/testes/dados/test_fase_praia.gd`

```gdscript
# FichaFase ganha:
## Segundos finais da espera em que a próxima onda aparece e pode ser antecipada (decisão #67).
@export var janela_de_antecipacao: float      # praia: 15.0; Fabrica: 15.0

# Recusa ganha:
const FORA_DA_JANELA := &"fora_da_janela"

# Ondas ganha:
## Verdadeiro quando o jogador pode ver e acionar o sinalizador: antes da primeira onda (se a fase
## tem ondas) e, depois, enquanto falta no máximo a janela para a próxima começar.
func sinalizador_a_vista(passo: int) -> bool
```

**Regras:**

- `recusa_de_antecipar` passa a receber o passo. Recusas, nesta ordem: `SEM_PROXIMA_ONDA` (como hoje); `FORA_DA_JANELA` quando `passos_para_a_proxima(passo) > passos_de(janela_de_antecipacao)`.
- **Extra** (GDD §4.3, "dentro da janela de 15 s"): fração do extra = `extra_da_antecipacao × pulados ÷ passos da janela`. Máximo (10%) ao abrir a janela, zero no fim. `Premio.de_antecipar` recebe a janela em passos no lugar da espera.
- **Renda do tempo pulado:** como hoje (segundos inteiros pulados × renda por segundo); no máximo 15 s.
- **Sem cadeia:** não há código próprio para isso; é consequência da janela (a onda antecipada começa agora, e a seguinte só abre a janela 60 s depois). O teste fixa.
- `premio_de_antecipar` devolve zeros fora da janela (como já faz para qualquer recusa).
- Fase com janela maior ou igual à espera: a janela fica sempre aberta depois da primeira onda (não é erro; é o que o dado diz).
- Fase com janela 0: nunca dá para antecipar; `sinalizador_a_vista` só vale antes da primeira onda.

**Testes** (fase de teste com espera de 75 s e janela de 15 s; 20 passos por segundo: espera 1500 passos, janela 300):

- Depois de chamar a primeira onda no passo 0: `antecipar` nos passos 1, 600 e 1199 → `FORA_DA_JANELA`, sem prêmio, sem evento, sem registro, e a onda 2 não começa.
- No passo 1200 (faltam exatamente 300): aceito; prêmio = 15 s de renda + 10% do que a onda 2 rende em abates (escreva a conta com os números da ficha de teste); a onda 2 começa no passo 1200.
- No passo 1350 (faltam 150): extra de 5%; renda de 7 s (150 passos = 7,5 s → 7 inteiros).
- No passo 1499 (falta 1 passo): renda 0 e extra `parte_de(..., 0,10 × 1 ÷ 300)`; aceito.
- No passo 1500 a onda 2 começa sozinha; antecipar aí vale para a onda 3 e é `FORA_DA_JANELA`.
- **Sem cadeia:** antecipa a onda 2 no passo 1200; no passo 1201, antecipar de novo → `FORA_DA_JANELA`; a onda 3 começa sozinha no passo 2700 (1200 + 1500); a janela dela abre no 2400.
- `premio_de_antecipar_agora()` da partida: zeros fora da janela; igual ao pago dentro dela (compare o saldo antes e depois).
- `sinalizador_a_vista`: verdadeiro antes da primeira onda; falso nos passos 1 e 1199; verdadeiro em 1200 e 1499; depois da última onda, falso; fase sem ondas, falso.
- Em pausa e com a partida encerrada, as recusas da partida vêm antes (como hoje).
- Janela 0 e janela igual à espera, um teste cada.
- Dados: a praia tem `janela_de_antecipacao == 15.0`.
- Partidas roteirizadas e da praia que antecipavam fora da janela: mude o roteiro para antecipar dentro dela (ou tire a antecipação, se não era o assunto do teste), atualize as âncoras com um comentário dizendo que mudaram na N11 por causa da decisão #67, e confirme que duas execuções continuam idênticas.

## Task 2 · O sinalizador só na janela

**Arquivos:** `jogo/telas/partida/sinalizadores.gd`, `jogo/telas/partida/tela_partida.gd` (ou o script que hoje liga o painel da onda), `jogo/telas/partida/painel_da_onda.gd` (só se o texto mudar); testes em `jogo/testes/telas/partida/test_sinalizador.gd` e nos testes do painel da onda e do toque duplo

**Regras da tela:**

- Os botões dos sinalizadores e o destaque das rotas da próxima onda só existem enquanto `partida.ondas.sinalizador_a_vista(passo)` é verdadeiro. Fora disso, nenhum botão e nenhuma rota destacada.
- Antes da primeira onda nada muda (`Iniciar`).
- Na janela, o sinalizador mostra a letra da rota e os segundos que faltam (de 15 a 0), como hoje.
- O painel da onda só abre pelo sinalizador; se a próxima onda começa (sozinha ou antecipada) com o painel aberto, ele fecha, como hoje.
- O toque duplo só existe onde há sinalizador; a trava de 1 s depois de um toque duplo aceito continua.
- O texto da barra do topo (`Onda x de y · próxima em N s`) continua aparecendo o tempo todo: é só informação [C].
- Fora da janela não há como chamar `antecipar_onda` pela tela.

**Testes** (com `_process` de delta fixo; avance a partida à mão para os passos certos):

- Antes da primeira onda: sinalizadores à vista com `Iniciar`.
- Depois de chamar a primeira onda: no quadro seguinte, nenhum sinalizador e nenhuma rota destacada; o texto da barra do topo continua com a contagem.
- Ao entrar na janela (faltando 15 s): os sinalizadores das rotas da onda 2 aparecem, com `15`; as rotas ficam destacadas.
- Na janela, um toque abre o painel com o botão de antecipar mostrando o prêmio; o botão antecipa e a Comida e o Ouro sobem exatamente o valor mostrado; os sinalizadores somem no quadro seguinte.
- Toque duplo na janela antecipa; fora da janela não há botão para tocar (e um toque no lugar onde o sinalizador estaria cai no mapa, sem antecipar).
- A onda começa sozinha com o painel aberto: o painel fecha e os sinalizadores somem.
- Última onda em campo: nenhum sinalizador.
- Os sinalizadores não cruzam a barra do topo nas quatro alturas (os testes que já existem continuam valendo dentro da janela).

## Task 3 · O desenho e as decisões do John

**Arquivos:** `docs/superpowers/specs/2026-12-04-marco-1-nucleo-design.md` (commit próprio)

- Seção 9: reescreva com a regra decidida (a citação do John no alto deste plano), tirando as marcas `[P]`. Fica `[C]` só o que é do construtor: segundos inteiros na renda do tempo pulado, e a contagem da barra do topo sempre à vista.
- Tabela "O que depende do John": troque o título da coluna do meio para "Proposta ou decisão" e marque as linhas já decididas pelo John em 2026-12-05, sem mudar as outras:
  - Efeito da 2ª evolução da torre → **Decidido no #58 (opção A):** terceira flecha por disparo.
  - 2ª evolução da torre sem era no Marco 1 → **Decidido no #68 (opção A):** liberada; a exigência de era volta no Marco 2.
  - Quando o inimigo corpo a corpo para → **Decidido no #64 (opção B):** para e ataca qualquer unidade do jogador no raio dele; só avança sem ninguém vivo no raio. Entra na história N9a.
  - Arqueiros e torre atiram entre rotas → **Decidido no #65 (opção A):** sim, quem atira mede em linha reta.
  - Arqueiro inimigo atira em quem recua → **Decidido no #66 (opção A):** não.
  - Espera, antecipação em cadeia e extra → **Decidido no #67 (opção C):** seção 9.
  - Painel do castelo na pausa tática → **Decidido no #69 (opção A):** fechado; na pausa tática só se olha o mapa e se toca em tropas e torres para ver as informações.
  - Lista das 10 ondas → **Decidido no #80 (opção A):** ponto de partida, a ajustar depois do teste do Marco 1.
  - Medidas do mapa → **Decidido no #74 (opção A):** ponto de partida, a ajustar depois do teste.
  - Recompensa por abate → **Decidido no #81 (opção A):** ponto de partida.
- Na lista de histórias, acrescente a N11 (esta) depois da T5, e na N9a acrescente "e o excedente que para e ataca (#64)".
- Onde o resto do desenho citar `[P, #58]`, `[P, #65]`, `[P, #66]`, `[P, #68]`, `[P, #69]`, troque por "decidido no #n". Não mexa no que cita #64 fora da tabela (a N9a faz) nem nos pedidos ainda abertos (#83, #84, #92, #105, #59).

Não altere o GDD em `GGD oficial/`: a atualização dele é a issue #86, que espera a autorização do Arthur (#88).

## Task 4 · Conferir com os olhos, no PC e na web

Capturas (PC em tempo real em 540 × 960 e 450 × 975; web em 540 × 960), com o prefixo `n11_`:

1. antes da primeira onda: sinalizador com `Iniciar`;
2. onda 1 em campo, fora da janela: nenhum sinalizador, rotas sem destaque, contagem na barra do topo;
3. dentro da janela: sinalizadores com os segundos e as rotas destacadas (use 2x para chegar lá mais rápido no PC; na web, espere o tempo de verdade ou use o que o `web_captura.mjs` oferecer);
4. painel da onda aberto na janela, com o prêmio no botão;
5. logo depois de antecipar: duas ondas em campo, sem sinalizador.

Confira: fica claro que a onda vem aí quando o sinalizador aparece (ele não passa despercebido); a contagem do topo bate com a do sinalizador.
