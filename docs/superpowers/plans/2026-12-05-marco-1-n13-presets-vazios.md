# Marco 1 · N13 · A partida começa sem presets (#131) · Plano

> História do núcleo e da tela da pilha do Marco 1 (épico #57). Aplica a **decisão do John no pedido #92 (opção C, 2026-12-05)**: "Começar sem preset nenhum: o jogador monta e salva os seus." Troca a proposta provisória (três composições prontas). Decisões marcadas [C] são do construtor.

**Goal:** os três presets (pouco, médio e muito recurso, GDD §5.1) começam vazios. O jogador monta uma tropa e a salva num deles; daí em diante o preset funciona como hoje.

**Architecture:** quase tudo é dado: os presets da praia ficam sem unidades. O núcleo passa a recusar a compra de um preset vazio com um motivo próprio, e o painel do castelo mostra o preset vazio como um lugar para salvar.

**Spec:** `docs/superpowers/specs/2026-12-04-marco-1-nucleo-design.md`, seção 8; GDD §5.1; pedido #92.

## Global Constraints

- TDD: teste visto falhando antes do código. Suíte: `bash .github/scripts/rodar-testes-do-jogo.sh`, código 0, sem `SCRIPT ERROR`.
- `jogo/nucleo/` é código puro; o painel não faz conta de regra.
- A `Fabrica` continua oferecendo uma fase de teste **com** presets preenchidos (os testes de compra por preset continuam valendo) e ganha um jeito de criar a fase com presets vazios.
- Os testes que usavam os presets prontos **da praia** mudam (montam a tropa, ou salvam o preset antes); o relatório diz quais.
- Conferência visual no PC em tempo real e na web.
- Commits citam `#131`.

## Review Focus

- Preset vazio não compra nada, não desconta Comida e não vira "última tropa".
- Salvar num preset vazio funciona na primeira tentativa e o botão passa a mostrar o custo.
- O painel não muda de altura entre preset vazio e preenchido.
- Os presets salvos valem até o fim da partida; uma partida nova começa vazia de novo [P, #135: o John ainda vai dizer se ficam guardados entre partidas].
- O registro continua distinguindo compra por montagem, por Repetir e por preset.

---

## Task 1 · Dados e núcleo

**Arquivos:** `jogo/dados/fases/praia_de_troia.tres`, `jogo/nucleo/sistemas/tropas.gd`, `jogo/nucleo/partida/recusa.gd`, `jogo/testes/apoio/fabrica.gd`; testes em `jogo/testes/dados/test_fase_praia.gd`, `jogo/testes/nucleo/sistemas/test_tropas*.gd` (onde os presets são testados), e as partidas na praia que compravam por preset

- A praia continua com **três** presets, com os nomes `Pouco recurso`, `Médio recurso` e `Muito recurso` (GDD §5.1: "o jogador salva composições para pouco, médio e muito recurso"), todos com a lista de unidades vazia.
- `Recusa` ganha `PRESET_VAZIO := &"preset_vazio"`. `comprar_preset(indice)`: índice fora da lista → `PRESET_INVALIDO` (como hoje); preset sem unidades → `PRESET_VAZIO`; nada muda no saldo, na última tropa nem no registro.
- `Tropas` ganha `preset_vazio(indice: int) -> bool`.
- `salvar_preset` não muda (continua exigindo composição válida, de 2 a 10).

**Testes:** praia: três presets com os três nomes e nenhuma unidade; comprar o preset 0 da praia → `PRESET_VAZIO`, Comida igual, sem tropa, `tem_ultima()` falso; salvar 2 infantarias no preset 0 e comprar → aceito, registro conta compra por preset; outra partida criada depois começa com o preset 0 vazio de novo; índice 3 → `PRESET_INVALIDO`; a fase de teste da `Fabrica` com presets continua comprando como antes. Partidas na praia que usavam preset: troque por compra montada com a mesma composição que o preset tinha (as âncoras não devem mudar; se mudarem, explique).

## Task 2 · O preset vazio no painel do castelo

**Arquivos:** `jogo/telas/partida/painel_do_castelo.gd`, `jogo/telas/partida/ligacao_do_castelo.gd`; testes em `jogo/testes/telas/partida/test_painel_do_castelo.gd` e `test_painel_do_castelo_na_tela.gd`

- Botão de preset vazio: texto com o nome e `(vazio)` na segunda linha (`Pouco recurso` / `(vazio)`), **desligado** fora do modo salvar. No modo salvar, ligado, como os outros.
- Depois de salvar, o botão mostra o nome e o custo, como hoje.
- Com os três vazios e fora do modo salvar, aparece uma linha de ajuda curta no lugar do "toque nas cartas para montar": `Monte uma tropa e toque em Salvar preset para guardar` [C], só enquanto a montagem está vazia e nenhum preset foi salvo.
- A ligação informa ao painel quais presets estão vazios (o painel não olha a lista).
- A altura do painel não muda.

**Testes:** com a praia (presets vazios): os três botões dizem `(vazio)` e estão desligados; `pressed` forçado num vazio não carrega nada na montagem; montar 2 infantarias, `Salvar preset`, tocar no preset 0 → o botão passa a `Pouco recurso` com o custo `(140)` e fica ligado; tocar nele carrega a montagem e confirmar compra por preset; a linha de ajuda aparece no começo e some depois do primeiro preset salvo; a altura do painel é a mesma com três vazios e com três preenchidos.

## Task 3 · Conferir com os olhos, no PC e na web

Capturas (PC 540 × 960 e 450 × 975; web 540 × 960), prefixo `n13_`: o painel no começo, com os três presets vazios e a linha de ajuda; o modo salvar com uma montagem pronta; o painel depois de salvar um preset. Na web, com toques de verdade: montar, salvar no primeiro preset, fechar, reabrir e comprar pelo preset.
