# Torre na borda da rota, com raio e ataque pela metade — plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** os quatro pontos de torre ficam junto à borda da rota mais próxima e a torre tem metade do raio e do ataque em todos os níveis.

**Architecture:** só dados (`praia_de_troia.tres`, ficha da torre), uma validação nova dos pontos de torre no mapa e testes. Nenhuma regra da torre muda.

**Tech Stack:** Godot 4.7.2, GDScript, testes GUT em `jogo/testes/`.

**Spec:** `docs/superpowers/specs/2026-12-10-torre-na-borda-da-rota-design.md`

## Restrições globais
- Tudo em português. A palavra que nomeia ciclos com prazo, proibida pelo teste de guarda da esteira, não aparece em texto novo.
- Torre, valores exatos: base ataque 7,5 e raio 4,5; evoluções 1 e 2 ataque 9,5 e raio 5,25. Flechas (2, 2, 3), intervalo, velocidade da flecha, pausa entre flechas e custos (300; 150; 300 de Ouro) não mudam.
- Pontos de torre: centro a 3,5 u (folga ±0,05) do eixo da rota alvo, do mesmo lado em que o ponto está hoje. Rotas alvo, na ordem dos pontos: 0 (A), 2 (C), 1 (B), 2 (C). Valores de partida, calculados pela regra do desenho: (−12,53; −21,25), (11,32; −11,55), (−6,09; −1,17) e, para o quarto, (5,53; 15,33) deslizado ao longo da rota C para longe do castelo até ficar a 21,5 u ou mais do centro do castelo (0; 36).
- Restrições de todo ponto de torre: dentro de `limites`; fora da área do castelo com 1,5 u de folga (distância ao centro (0; 36) ≥ 21,5); a 3,5 u ou mais do eixo de toda rota, contando a travessia até o portão; a 3,0 u ou mais de outro ponto.
- As regras da torre no núcleo (alvo, disparo, evolução, custo) não mudam. Sem MultiMesh, sem uniform por instância.
- Toda âncora regravada leva `Mudou no #202: <causa>, antes <valor>, depois <valor>`.
- A meta M4 de `test_metas_de_status.gd` (torre base mata um inimigo fraco em 3 a 4 s) deixa de valer por decisão do John na issue ("as metas são refeitas depois do teste"): o teste vira `pending` com esse motivo e o número medido; não apague a meta nem mude a faixa.
- O teste pendente conhecido do castelo cobrindo tropas no portão continua pendente; não mexa nele.
- Commits citam `(#202)` e terminam com `Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>`.

## Foco da revisão
- Um ponto de torre posto em cima da rota, dentro da meia-lua ou fora do mapa: a validação da fase acusa, com uma mensagem que diz qual ponto e por quê.
- Cada torre alcança de verdade a rota alvo: um inimigo no ponto do eixo mais próximo da torre está dentro do raio da torre base, e a torre base NÃO alcança o eixo de outra rota.
- O toque no ponto de torre e na torre construída continua funcionando nas telas de 1920 a 3000 de altura, e o disco do ponto não fica coberto por um sinalizador nem pelo castelo.
- O card da torre mostra os números novos com vírgula (7,5; 4,5; 9,5; 5,25), sem zeros sobrando.
- Partida inteira com torres: as torres ainda abatem (abates de torre > 0) nas posições novas.

---

### Task 1: pontos na borda, torre pela metade

**Files:**
- Modify: `jogo/dados/fases/praia_de_troia.tres` (`pontos_de_torre`), `jogo/dados/torres/torre.tres` (ataque e raio dos três níveis)
- Modify: `jogo/nucleo/mapa/mapa.gd` (ou onde está `problemas()` do mapa/fase): validação dos pontos de torre
- Test: `jogo/testes/dados/test_fase_praia.gd`, `test_textos_da_torre.gd`, `test_catalogo.gd`, `test_metas_de_status.gd`, `test_partida_na_praia.gd`, `test_partida_inteira_com_defesa.gd`, o teste do mapa que cobre `problemas()`, `jogo/testes/apoio/roteiro.gd` (comentários e escolha de pontos), `jogo/testes/telas/partida/` (toque e desenho dos pontos de torre, fase inteira na tela)
- Modify: `docs/STATUS_V0.md` (tabela da torre e nota da M4), `docs/GUIA_TESTE_MARCO_1.md`, `docs/MARCO_1_CONFERENCIA.md`

**Interfaces:**
- Produces: `problemas()` do mapa passa a devolver, para cada ponto de torre inválido, uma mensagem com o índice do ponto e o motivo (fora dos limites / dentro da área do castelo / perto demais da rota N / perto demais do ponto M). Constantes com nome para 3,5 (distância mínima ao eixo), 1,5 (folga da área do castelo) e 3,0 (distância mínima entre pontos).

- [ ] **Step 1: testes que falham.**
  - Mapa: `test_ponto_de_torre_em_cima_da_rota_e_problema`, `..._dentro_da_area_do_castelo_e_problema`, `..._fora_dos_limites_e_problema`, `..._colado_em_outro_ponto_e_problema`, `test_pontos_validos_nao_dao_problema` (com fichas da fábrica de testes).
  - `test_fase_praia.gd`: `test_cada_ponto_de_torre_fica_junto_a_borda_da_rota_alvo` (distância ao eixo da rota alvo entre 3,45 e 3,55, rotas alvo [0, 2, 1, 2]); `test_a_torre_base_alcanca_a_rota_alvo_e_so_ela` (o ponto mais próximo do eixo da rota alvo está dentro de 4,5; o eixo das outras rotas fica a mais de 4,5); `test_a_praia_nao_tem_problemas` continua valendo.
  - `test_catalogo.gd`/`test_textos_da_torre.gd`: números e textos novos ("Ataque 7,5 por flecha", "Raio 4,5", "Ataque por flecha: 7,5 para 9,5", "Raio: 4,5 para 5,25").
- [ ] **Step 2: rode e veja falhar** pelos motivos certos.
- [ ] **Step 3: implemente** a validação e mude os dados. Para o quarto ponto, calcule o deslize com um script descartável fora do repositório e escreva no relatório a posição final e as distâncias.
- [ ] **Step 4: âncoras e roteiro.** Rode as partidas de teste; regrave as âncoras com "Mudou no #202"; ajuste os comentários e a escolha de pontos do roteiro (cada torre agora cobre uma rota). Se uma afirmação estrutural deixar de valer (ex.: "com defesa perde menos vidas que sem defesa", "a torre abate"), NÃO afrouxe: relate os números e pare esse teste.
- [ ] **Step 5: M4 pendente** com o motivo e o tempo medido; `docs/STATUS_V0.md` com a tabela nova da torre e a nota de que as metas serão refeitas depois do teste (#202).
- [ ] **Step 6: testes de tela** dos pontos de torre (toque, desenho, telas altas): ajuste o que fixava posições antigas; acrescente `test_os_pontos_de_torre_ficam_tocaveis_e_fora_dos_sinalizadores_de_1920_a_3000`.
- [ ] **Step 7: suíte inteira**, sem `SCRIPT ERROR` nem aviso novo.
- [ ] **Step 8: guias** (`GUIA_TESTE_MARCO_1.md`, `MARCO_1_CONFERENCIA.md`): onde ficam os pontos, o alcance menor (uma rota por torre) e os números novos.
- [ ] **Step 9: commit** `Dados: pontos de torre junto à borda da rota; torre com metade do raio e do ataque (#202)`.
