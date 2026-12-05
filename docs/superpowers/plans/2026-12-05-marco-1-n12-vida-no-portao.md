# Marco 1 · N12 · O inimigo tira a vida no portão (#130) · Plano

> História do núcleo e da tela da pilha do Marco 1 (épico #57). Aplica a **decisão do John no pedido #83 (opção B, 2026-12-05)**, que troca a regra provisória (a vida era tirada no fim da rota, na borda do círculo do castelo). Decisões marcadas [C] são do construtor.

**A decisão, palavra por palavra:** "No portão. Depois do fim da rota o inimigo ainda cruza o círculo do castelo até o portão, e uma tropa no portão é a última defesa das três rotas."

**Goal:** o inimigo que chega ao fim da rota continua andando, em linha reta, pelo círculo do castelo até o portão, e só lá tira a vida. Enquanto cruza, pode ser bloqueado, atingido pela torre e morto como em qualquer outro lugar. Uma tropa parada no portão alcança os inimigos das três rotas.

**Architecture:** o caminho do inimigo passa a ser a rota **mais a travessia do castelo** (do fim da rota até o portão, em linha reta). O `s` do inimigo continua crescendo além do comprimento da rota [C]; quem sabe converter esse `s` em ponto e em `Posicao` é o `Mapa`, num lugar só. Ninguém mais faz conta com `rota.comprimento` para saber onde o inimigo está ou quanto falta.

**Spec:** `docs/superpowers/specs/2026-12-04-marco-1-nucleo-design.md`, seções 4, 6 e 7; GDD §3.4 e §10; pedido #83.

## Global Constraints

- TDD: teste visto falhando antes do código. Suíte: `bash .github/scripts/rodar-testes-do-jogo.sh`, código 0, sem `SCRIPT ERROR`.
- `jogo/nucleo/` é código puro. Tempo em passos. Listas em ordem fixa. Nenhum número de balanceamento no código.
- Passos exatos dos testes calculados à mão, com a conta no comentário.
- Os testes das histórias anteriores que fixavam a chegada no fim da rota (passo da chegada, vidas num certo passo, âncoras das partidas inteiras) mudam para a regra nova; o relatório diz quais e por quê. Nenhum outro teste é enfraquecido.
- O teste de carga do combate continua dentro do limite.
- Conferência visual no PC em tempo real e na web, como manda o `LEIA-PRIMEIRO.md`.
- Commits citam `#130`.

## Review Focus

- Nenhum inimigo tira vida antes de chegar ao portão; nenhum fica parado no fim da rota.
- O inimigo dentro do círculo do castelo é bloqueado por uma tropa no portão, venha de que rota vier.
- A torre e as flechas miram o inimigo na posição real dele dentro do círculo.
- "O mais avançado" continua valendo com inimigos de rotas diferentes dentro do círculo: quem está mais perto do portão.
- Inimigo que morre dentro do círculo não tira vida e rende o abate.
- A tela desenha o inimigo cruzando o círculo, sem pular do fim da rota para o portão.

---

## Task 1 · O caminho do inimigo vai até o portão

**Arquivos:** `jogo/nucleo/mapa/mapa.gd`, `jogo/nucleo/sistemas/inimigos.gd`, `jogo/nucleo/sistemas/castelo.gd`, `jogo/nucleo/combate/combate.gd` (os lugares que usam `Posicao.na_rota(inimigo.rota, inimigo.s)` e `comprimento - s`), `jogo/nucleo/sistemas/torres.gd` e `jogo/nucleo/combate/projeteis.gd` (só se algum ainda não usar `ponto_do`); testes em `jogo/testes/nucleo/mapa/test_mapa.gd`, `jogo/testes/nucleo/sistemas/test_castelo.gd` (ou onde a chegada é testada), `test_inimigos.gd`

```gdscript
# Mapa ganha:
## Quanto o inimigo desta rota anda da entrada até o portão: a rota inteira mais a travessia do
## castelo (do fim da rota ao portão, em linha reta).
func comprimento_ate_o_portao(rota: int) -> float
## Quanto falta para o inimigo chegar ao portão.
func falta_para_o_portao(inimigo: Inimigo) -> float
## Onde o inimigo está, como `Posicao`: na rota enquanto `s` cabe nela; no castelo (no ponto da
## travessia) depois.
func posicao_do(inimigo: Inimigo) -> Posicao
# `ponto_do(inimigo)` passa a devolver o ponto da travessia quando `s` passa do fim da rota.
```

**Regras:**

- O inimigo livre anda `velocidade × passo` por passo, na rota e na travessia, sem parar no fim da rota.
- **Chegada:** quando `falta_para_o_portao(inimigo) <= FOLGA_DA_CHEGADA`, o inimigo tira as vidas dele e some (o resto da regra do `Castelo` não muda: registro por rota de origem, evento, zero vidas tiradas quando já não há).
- **Bloqueio dentro do castelo:** o alcance a pé usa `posicao_do(inimigo)`; o `Mapa.distancia_a_pe` já sabe medir de rota para castelo e dentro do castelo. Uma tropa cujo ponto de defesa é o portão alcança o inimigo que está a até o raio dela do portão, de qualquer rota.
- **O mais avançado:** quem tem a menor `falta_para_o_portao`; empate, menor id.
- Nada de `rota.comprimento - s` nem `Posicao.na_rota(inimigo.rota, inimigo.s)` fora do `Mapa` para falar de um inimigo: troque pelos três nomes acima.
- Se a história N9a já tiver posto o desvio do inimigo para fora da rota (`fora_da_rota`, `pos`), `ponto_do` continua devolvendo `pos` nesse caso; se ainda não, nada a fazer.

**Testes** (fase de teste: rota 0 de (0,-25) a (0,-5), comprimento 20; portão em (0,0), raio do castelo 5; confira esses valores na `Fabrica` e refaça as contas com os que estiverem lá):

- `comprimento_ate_o_portao(0)` = 20 + 5 = 25; para a rota 2 (que termina em (5,0)), comprimento da rota + 5.
- `ponto_do` com `s = 22` na rota 0 → (0,-3); com `s = 25` → o portão.
- `posicao_do` com `s = 10` → na rota 0, s 10; com `s = 22` → no castelo, ponto (0,-3).
- Inimigo de velocidade 1 (0,05 por passo) na rota 0: no passo em que `s` chega a 20 **não** tira vida; tira no passo em que chega a 25 (calcule: 500 passos, com a folga). Antes eram 400.
- Inimigo morto com `s = 23`: não tira vida; abate e recompensa contam.
- Tropa de 2 infantarias com o ponto de defesa no portão (bandeira no portão, a posição inicial): um inimigo da rota 0 e outro da rota 2 são bloqueados quando entram a 3 u do portão (calcule o `s` de cada um), e param dentro do círculo.
- Tropa parada na rota 0 em `s = 18` (2 u antes do fim): o inimigo que já passou do fim e está 1 u dentro do círculo está a 3 u a pé dela → ainda ao alcance.
- O mais avançado: inimigo A na rota 0 com 4 u de falta, inimigo B na rota 2 com 3 u de falta → B é bloqueado primeiro.
- Torre: com o alvo dentro do círculo, a flecha chega no ponto da travessia (confira pela posição do projétil ao chegar).
- Duas chegadas no mesmo passo, registro de chegadas por rota e evento `INIMIGO_CHEGOU`: como antes, agora no portão.
- Âncoras das partidas roteirizadas e da praia: atualize com um comentário dizendo que mudaram na N12 por causa da decisão #83 (o inimigo anda mais 7 u até o portão na praia); duas execuções continuam idênticas.
- Praia (dados): todo fim de rota fica a `raio_do_castelo` do portão (já deve ser verdade; se algum teste de dados já confere, basta).

## Task 2 · A travessia na tela

**Arquivos:** `jogo/telas/partida/vista_do_mapa.gd`, `jogo/telas/partida/desenho_de_inimigos.gd` (só se não usar `mapa.ponto_do`); testes nos arquivos de teste desses dois

- Os inimigos são desenhados onde `mapa.ponto_do` diz, inclusive dentro do círculo do castelo.
- A vista desenha, dentro do círculo, o caminho de cada fim de rota até o portão: uma faixa da largura da rota, na cor da rota, até o portão [C], e um marco no portão (um disco de 1,5 u, `Color(0.85, 0.75, 0.4)`), para o jogador ver onde a vida é tirada. O destaque da próxima onda inclui a travessia da rota destacada.
- O corpo do castelo continua translúcido (já é), para não esconder quem cruza.

**Testes:** um inimigo com `s` além do fim da rota é desenhado no ponto da travessia; a vista tem uma faixa por rota do fim dela até o portão e o marco do portão no ponto certo; com a rota destacada, a travessia dela também muda de cor.

## Task 3 · O desenho

**Arquivos:** `docs/superpowers/specs/2026-12-04-marco-1-nucleo-design.md` (commit próprio)

- Seção 4 (mapa) e onde o desenho falar da chegada ao castelo: o caminho do inimigo é a rota mais a travessia até o portão; a vida é tirada no portão.
- Tabela "O que depende do John": "Onde o inimigo tira a vida" → **Decidido no #83 (opção B):** no portão; o inimigo cruza o círculo do castelo, e a tropa no portão é a última defesa das três rotas. "Vitória com o último inimigo chegando ao castelo" → **Decidido no #84 (opção A):** vale, se sobram vidas; chefe que chega ao castelo é derrota (não há chefe no Marco 1). "Regras de bloqueio" → **Decidido no #105 (opção A):** mantidas. "Presets" → **Decidido no #92 (opção C):** a partida começa sem preset; entra na história N13.
- Na lista de histórias, acrescente a N12 (esta) e a N13 (presets vazios).

## Task 4 · Conferir com os olhos, no PC e na web

Capturas (PC em tempo real em 540 × 960 e 450 × 975; web em 540 × 960), com o prefixo `n12_`:

1. o mapa parado: as três travessias e o marco do portão visíveis dentro do círculo;
2. inimigos cruzando o círculo, sem defesa, e as vidas caindo só quando chegam ao portão;
3. uma tropa no portão (compre sem mover a bandeira) bloqueando inimigos de duas rotas diferentes dentro do círculo;
4. na web: comprar uma tropa sem mover a bandeira, começar a onda, e uma captura da luta no portão.

Confira: dá para entender que o portão é o alvo; as unidades e os inimigos dentro do círculo se enxergam por cima do corpo do castelo.
