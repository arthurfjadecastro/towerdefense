# Ondas em blocos, com o triplo de inimigos — plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** cada onda traz o triplo de inimigos, em blocos de até 5 iguais que entram juntos, com os blocos de cada rota em intervalos iguais ao longo da espera entre ondas.

**Architecture:** peça pura `BlocosDaOnda` no núcleo calcula os blocos de uma onda; `Ondas.iniciar_proxima` cria as entradas a partir dela. Os dados da fase ficam com quem vem e por onde (quantidades × 3), sem instantes.

**Tech Stack:** Godot 4.7.2, GDScript, testes GUT em `jogo/testes/`.

**Spec:** `docs/superpowers/specs/2026-12-10-ondas-em-blocos-design.md`

## Restrições globais
- Tudo em português. A palavra que nomeia ciclos com prazo, proibida pelo teste de guarda da esteira, não aparece em texto novo.
- Regra exata dos blocos: por rota, na ordem dos grupos na lista da onda; cada grupo vira `n = ceil(quantidade / tamanho_do_bloco)` blocos; os primeiros `quantidade mod n` blocos têm `quantidade div n + 1` inimigos e os outros `quantidade div n`; o bloco de índice `j` (a partir de 0) da rota entra em `j × duracao / total_de_blocos_da_rota` segundos depois do começo da onda; todos os inimigos do bloco entram no mesmo passo.
- `tamanho_do_bloco = 5`; `duracao = espera_entre_ondas` da fase (75 s na praia), também para a última onda e para a onda antecipada.
- Quantidades da praia: cada grupo × 3 (total da fase 537; por onda 30, 39, 48, 51, 54, 57, 60, 63, 66, 69). Tipos, níveis e rotas não mudam.
- Saem `atraso` e `espacamento` de `FichaGrupoDeOnda`, dos dados, da fábrica de testes e de quem os lê.
- Movimento, bloqueio, combate, prêmios, sinalizadores e painel da onda não mudam de regra. Sem MultiMesh, sem uniform por instância.
- Toda âncora ou teste de dados regravado leva o comentário `Mudou no #207: <causa>, antes <valor>, depois <valor>`, no molde dos comentários "Mudou no #201" que já existem.
- O teste pendente conhecido ("o castelo cobre unidades das fileiras de trás do portão") continua pendente; não mexa nele.
- Commits citam `(#207)` e terminam com `Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>`.

## Foco da revisão
- Onda com três rotas e grupos de tamanhos diferentes: cada rota tem o seu intervalo; nenhum bloco passa de 5; a soma dos blocos é a quantidade do grupo.
- Grupo com menos inimigos que o tamanho do bloco (3 inimigos): um bloco de 3. Quantidade 0 ou negativa nos dados: recusada pela validação da ficha, não vira bloco vazio.
- Onda antecipada com outra ainda entrando: as duas filas de blocos convivem; nenhuma entrada se perde nem duplica (a soma de `INIMIGO_ENTROU` bate com os dados).
- Velocidade 2x e pausa: os blocos entram nos mesmos passos (a regra é por passo, não por tempo de tela).
- Dois blocos de rotas diferentes no mesmo passo: as identidades de cada bloco são seguidas, para o desenho pôr cada inimigo numa faixa diferente da rota.
- Partida inteira no pior caso (onda 10 com restos da 9): o núcleo aguenta sem degradar (medida de tempo por passo no teste de carga).

---

### Task 1: a regra dos blocos e os dados da praia

**Files:**
- Create: `jogo/nucleo/sistemas/blocos_da_onda.gd`, `jogo/testes/nucleo/sistemas/test_blocos_da_onda.gd`
- Modify: `jogo/nucleo/sistemas/ondas.gd` (`iniciar_proxima` usa `BlocosDaOnda`), `jogo/nucleo/fichas/ficha_grupo_de_onda.gd` (saem `atraso` e `espacamento`), `jogo/nucleo/fichas/ficha_fase.gd` (`tamanho_do_bloco`, com validação em `problemas()`), `jogo/nucleo/sistemas/entrada_de_onda.gd` se a ordem das entradas depender dos campos que saem
- Modify: `jogo/dados/fases/praia_de_troia.tres` (quantidades × 3, sem `atraso`/`espacamento`, `tamanho_do_bloco = 5`); use um script descartável fora do repositório para a edição em massa e confira o resultado com os testes de dados
- Modify: `jogo/testes/apoio/fabrica.gd` e os testes que montam grupos com `atraso`/`espacamento`
- Test: `jogo/testes/dados/test_ondas_da_praia.gd`, `jogo/testes/nucleo/sistemas/test_ondas.gd`, `test_entrada_de_onda.gd`, `jogo/testes/nucleo/partida/test_partida_com_ondas.gd`, as âncoras de partida inteira, `jogo/testes/telas/partida/test_resumo_da_onda.gd`, `test_fase_inteira_na_tela.gd`
- Modify: `docs/GUIA_TESTE_MARCO_1.md`, `docs/MARCO_1_CONFERENCIA.md`

**Interfaces:**
- Produces: `BlocosDaOnda.calcular(onda: FichaOnda, tamanho_do_bloco: int, duracao: float) -> Array[Dictionary]`, cada item `{ "rota": int, "grupo": int (índice na lista da onda), "quantidade": int, "instante": float }`, ordenado por instante e, no empate, por rota e grupo. `FichaFase.tamanho_do_bloco: int`.

- [ ] **Step 1: testes da peça pura que falham** (`test_blocos_da_onda.gd`):
  - `test_o_exemplo_do_john`: 30 inimigos numa rota, bloco 5, 75 s → 6 blocos de 5 nos instantes 0; 12,5; 25; 37,5; 50; 62,5.
  - `test_tamanhos_parecidos`: 12 → 4, 4, 4; 24 → 5, 5, 5, 5, 4; 3 → 3; 5 → 5; 6 → 3, 3.
  - `test_cada_rota_tem_o_seu_ritmo`: rota 0 com 24 e rota 2 com 15 → rota 0 a cada 15 s (5 blocos), rota 2 a cada 25 s (3 blocos).
  - `test_grupos_da_mesma_rota_saem_na_ordem_da_lista`: rota com grupos de 12 e 9 → blocos 4, 4, 4, 5, 4 nessa ordem, um a cada 15 s.
  - `test_a_soma_dos_blocos_e_a_quantidade_do_grupo` para todas as ondas da praia; `test_nenhum_bloco_passa_do_tamanho`.
- [ ] **Step 2: rode e veja falhar** (classe inexistente).
- [ ] **Step 3: implemente `BlocosDaOnda`.**
- [ ] **Step 4: testes do sistema de ondas que falham** (`test_ondas.gd`, com fichas da fábrica): os inimigos de um bloco entram no mesmo passo; o bloco seguinte da rota entra `passos_de(duracao / n)` depois; onda antecipada com outra entrando não perde nem duplica entradas; as identidades de um bloco são seguidas mesmo com outro bloco de outra rota no mesmo passo.
- [ ] **Step 5: implemente em `Ondas.iniciar_proxima`** e tire `atraso`/`espacamento` da ficha, da fábrica e dos leitores.
- [ ] **Step 6: dados da praia** × 3 e sem os campos; atualize `test_ondas_da_praia.gd`: total 537; por onda `[30, 39, 48, 51, 54, 57, 60, 63, 66, 69]`; orçamento de pontos × 3; `test_conta_de_tempo_da_fase` com a última entrada da onda 10 calculada pela regra (fim da fase entre 11 e 14 minutos continua valendo; se não valer, PARE e relate os números); o teste do exemplo da onda 3 vira o exemplo dos blocos da onda 3.
- [ ] **Step 7: âncoras de partida inteira e teste da fase inteira na tela.** Rode, leia os números novos e regrave com o comentário "Mudou no #207". Se uma âncora que era vitória virar derrota (ou o contrário), regrave e liste no relatório: é consequência esperada do triplo de inimigos.
- [ ] **Step 8: carga.** Acrescente a `test_tela_partida.gd` (ou ao arquivo de desempenho que existir) um teste de rede de segurança: as ondas 9 e 10 da praia começadas em seguida (a 10 antecipada), sem tropas, 1500 passos de `avancar_passo` com o desenho atualizado a cada passo, em menos de 6000 ms no PC; imprima com `gut.p` o pico de inimigos em campo e o tempo médio por passo.
- [ ] **Step 9: suíte inteira.** `GODOT="C:/Users/arthu/ferramentas/godot/4.7.2/Godot_v4.7.2-stable_win64_console.exe" bash .github/scripts/rodar-testes-do-jogo.sh`: tudo passando (1 pendente conhecido), sem `SCRIPT ERROR` nem aviso novo.
- [ ] **Step 10: guias.** `docs/GUIA_TESTE_MARCO_1.md` e `docs/MARCO_1_CONFERENCIA.md`: inimigos em blocos de até 5, triplo por onda, blocos em intervalos iguais; números novos onde os guias citam quantidades.
- [ ] **Step 11: commit** `Núcleo: ondas em blocos de até 5, com o triplo de inimigos e intervalos iguais (#207)`.
