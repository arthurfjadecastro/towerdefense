# Marco 1 · T3a · Tropas e bandeira na tela, e o toque no mapa (#101) · Plano

> História de tela da pilha do Marco 1 (épico #57). Decisões marcadas [C] são do construtor.

**Goal:** dá para **ver** as tropas e a bandeira no mapa e **tocar** no mapa: as unidades aparecem onde o núcleo diz que estão, com a cor do tipo e o número da tropa; a bandeira aparece no ponto dela; um toque no chão vira um ponto do mapa; o botão Bandeira deixa mover a bandeira com um toque. Ainda sem painel de compra (T3b) e sem selecionar tropa (T4): para ter o que ver, a tela ganha um botão provisório que compra o preset 0.

**Architecture:** a tela continua sem regra. `DesenhoDeTropas` segue o molde do `DesenhoDeInimigos` (uma peça por unidade, reaproveitada). `VistaDoMapa` ganha a conversão de toque para ponto do mapa (raio da câmera até o chão). `TelaPartida` passa a receber os toques que não caem em nenhum botão e decide o que fazer com eles conforme o modo (normal ou "pôr a bandeira").

**Spec:** `docs/superpowers/specs/2026-12-04-marco-1-nucleo-design.md`, seções 8 e 10; GDD §5.2, §5.4 e §13; decisão D5.

## Global Constraints

- TDD para tudo que tem comportamento testável. Suíte: `bash .github/scripts/rodar-testes-do-jogo.sh`, código 0, sem `SCRIPT ERROR`.
- `jogo/telas/` não muda o estado da partida por conta própria: só comandos (`mover_bandeira`, `comprar_preset`) e leituras (`partida.tropas.em_campo`, `unidade.pos`, `partida.bandeira`).
- Nos testes de tela, processamento automático desligado e `tela._process(delta)` com delta fixo.
- Sem `MultiMesh`. Materiais sem luz. Textos em português, só com caracteres comuns. Alvos de toque com pelo menos 120 × 120 px.
- Funciona em 1080 × 1920, 2340, 2520 e 1440.
- Conferência visual no PC em tempo real e na web, como manda o `LEIA-PRIMEIRO.md`.
- Commits citam `#101`.

## Review Focus

- Unidade que morre some da tela no mesmo quadro; tropa eliminada leva o número junto.
- Toque em cima de um botão (barra, sinalizador, painel) não chega ao mapa.
- Toque fora do chão (no céu, acima do horizonte do mapa) não vira ponto nem dá erro.
- No modo bandeira, o toque move a bandeira uma vez e o modo acaba; `Cancelar` sai sem mover.
- Trocar o tamanho da tela não quebra a conversão do toque.

---

## Task 1 · Do toque ao ponto do mapa

**Arquivos:**
- Modificar: `jogo/telas/partida/vista_do_mapa.gd`
- Teste: `jogo/testes/telas/partida/test_vista_do_mapa.gd` (acrescentar)

```gdscript
# VistaDoMapa ganha:
## Ponto do mapa debaixo de um ponto da tela, pelo raio da câmera até o chão (y = 0).
## Devolve Vector2.INF quando o raio não encontra o chão.
func no_mapa(ponto_da_tela: Vector2) -> Vector2
func toca_o_chao(ponto_da_tela: Vector2) -> bool
```

Use `camera.project_ray_origin` e `camera.project_ray_normal`; o chão é o plano y = 0; o resultado é `Vector2(x, z)` do ponto de encontro. Raio paralelo ao chão ou apontando para cima → não encontra.

**Testes** (fase de teste, `SubViewport` de 1080 × 1920, depois de `enquadrar`): ida e volta, `no_mapa(na_tela(p))` devolve `p` (tolerância 0,01) para o portão, o início de cada rota e os 4 cantos dos limites; `toca_o_chao` é verdadeiro nesses pontos; ida e volta continua valendo depois de reenquadrar em 1080 × 2340.

## Task 2 · Tropas e bandeira desenhadas

**Arquivos:**
- Criar: `jogo/telas/partida/desenho_de_tropas.gd`, `jogo/telas/partida/desenho_da_bandeira.gd`
- Modificar: `jogo/telas/partida/tela_partida.gd`
- Teste: `jogo/testes/telas/partida/test_desenho_de_tropas.gd`, `test_desenho_da_bandeira.gd`

```gdscript
class_name DesenhoDeTropas extends Node3D
func atualizar(tropas: Array[Tropa]) -> void
func pecas_visiveis() -> int                         # lê a visibilidade real das peças
func posicao_da_peca(indice: int) -> Vector3         # na ordem: tropas na ordem de criação, unidades na ordem da tropa
func cor_da_peca(indice: int) -> Color
func numeros_visiveis() -> PackedStringArray         # os textos dos números de tropa visíveis, na ordem das tropas
func posicao_do_numero(indice: int) -> Vector3

class_name DesenhoDaBandeira extends Node3D
func atualizar(ponto_do_mapa: Vector2) -> void
func posicao() -> Vector3
```

**Tropas** (GDD §5.4):

- Uma caixa por unidade viva, em `Vector3(unidade.pos.x, altura / 2, unidade.pos.y)`. Tamanhos: infantaria 0,8 × 1,2 × 0,8; arqueiro 0,6 × 1,2 × 0,6; cavalaria 1,0 × 1,5 × 1,4 (os mesmos dos inimigos da mesma linha).
- Cor-base pelo tipo: infantaria laranja `Color(0.92, 0.56, 0.14)`, arqueiro verde `Color(0.22, 0.62, 0.3)`, cavalaria vermelho `Color(0.82, 0.2, 0.2)`. Cada tropa recebe um tom próprio: tropas de id ímpar com a cor clareada em 0,18 e de id par escurecida em 0,12. Um material por cor, repartido.
- O **número da tropa** (o `id`) num `Label3D` sempre virado para a câmera, 1,2 u acima do centro das unidades vivas da tropa, tamanho de fonte 48, `pixel_size` 0,02, contorno de 12, sem teste de profundidade. É o papel do porta-estandarte: identifica a tropa sem depender da cor.
- Peças e números são reaproveitados; o que sobra fica escondido.

**Bandeira** (GDD §5.2): um mastro (caixa de 0,15 × 3 × 0,15) e um pano (caixa de 1,2 × 0,8 × 0,1) no topo, cor `Color(0.95, 0.85, 0.2)`, no ponto `mapa.ponto_de(partida.bandeira)`. Atualizada a cada quadro.

A tela cria os dois desenhos e os atualiza no `_process`, depois do desenho dos inimigos.

**Inimigo bloqueado não treme:** hoje o `DesenhoDeInimigos` adianta o `s` de todo inimigo pela fração do passo, para suavizar. O inimigo bloqueado (`inimigo.bloqueador != 0`) está parado, e adiantá-lo faz a peça tremer uns 0,06 u para a frente e para trás. Corrija no `DesenhoDeInimigos`: inimigo com bloqueador é desenhado exatamente no `s` dele, sem adiantar. Teste: com `avanco_em_u = 0.5`, um inimigo bloqueado fica no ponto do `s` dele e um livre fica 0,5 × velocidade à frente.

**Testes** (tropas criadas pela `Fabrica` numa `Partida` de teste; ponha `unidade.pos` à mão quando precisar):

- Sem tropas: 0 peças visíveis e nenhum número.
- Uma tropa de 2 infantarias e 1 arqueiro: 3 peças; posições iguais às `pos` das unidades (com a altura certa); cores do tipo, no tom da tropa 1; um número `"1"` acima do centro das três.
- Duas tropas: números `"1"` e `"2"`, tons diferentes para a mesma linha.
- Uma unidade tirada de `tropa.unidades`: uma peça a menos visível no próximo `atualizar`.
- Tropa tirada de `em_campo`: as peças e o número dela somem; a outra tropa continua certa.
- 150 → 3 unidades: só 3 peças com `visible` verdadeiro.
- Duas peças da mesma cor usam a mesma instância de material.
- Bandeira: no portão ao entrar; depois de `partida.mover_bandeira(Vector2(2, -15))` e um `_process`, em `(0, …, -15)` (o ponto da rota mais próximo).

## Task 3 · Toque no mapa e o modo de pôr a bandeira

**Arquivos:**
- Modificar: `jogo/telas/partida/tela_partida.gd`
- Criar (se ajudar a manter a tela pequena): `jogo/telas/partida/barra_de_acoes.gd`
- Teste: `jogo/testes/telas/partida/test_toque_no_mapa.gd`

```gdscript
# TelaPartida ganha:
enum Modo { NORMAL, BANDEIRA }
var modo: Modo
func tocar_no_mapa(ponto_da_tela: Vector2) -> void   # o que acontece quando um toque chega ao mapa
```

- A raiz da tela recebe em `_gui_input` os toques que nenhum botão consumiu (clique esquerdo pressionado; o toque do celular chega como clique) e chama `tocar_no_mapa(posição)`.
- **Barra de ações** (`%BarraDeAcoes`): uma coluna de botões na lateral direita da área do mapa, abaixo da barra do topo (GDD §13: ações na lateral). Nesta história: `Bandeira` (`%BotaoBandeira`) e, provisório até a T3b, `Tropa` (`%BotaoTropaProvisorio`), que chama `partida.comprar_preset(0)`. Deixe um comentário dizendo que o segundo sai na T3b.
- **Modo bandeira:** `Bandeira` entra no modo; aparece uma faixa (`%FaixaDoModo`) com o texto `Toque no mapa para mover a bandeira` e o botão `Cancelar` (`%BotaoCancelarModo`). Um toque no chão chama `partida.mover_bandeira(vista.no_mapa(toque))` e volta ao modo normal. Toque fora do chão não faz nada e o modo continua. `Cancelar` volta ao modo normal sem mover. Entrar no modo fecha o painel da onda, se estiver aberto.
- **Modo normal:** nesta história o toque no mapa não faz nada (a T3b abre o painel do castelo; a T4 seleciona tropas). Deixe `tocar_no_mapa` pronto para crescer.
- Com a partida encerrada, a barra de ações some e o modo volta ao normal.

**Testes** (fase de teste com ondas; `set_process(false)`):

- Ao entrar: `modo == NORMAL`, a faixa escondida, a barra de ações visível com os dois botões de pelo menos 120 × 120, dentro da tela nas quatro alturas e sem cruzar a barra do topo nem os sinalizadores.
- `%BotaoBandeira.pressed.emit()` → `modo == BANDEIRA`, faixa visível com o texto exato.
- No modo bandeira, `tocar_no_mapa(vista.na_tela(Vector2(2, -15)))` → a bandeira da partida vai para a rota 0, s = 10; o último comando é `mover_bandeira`; `modo == NORMAL`; a faixa some.
- No modo bandeira, toque fora do chão (um ponto da tela em que `vista.toca_o_chao` é falso; se não houver nenhum com a câmera da fase de teste, simule com um ponto acima do topo do mapa) → nenhum comando, o modo continua.
- `%BotaoCancelarModo.pressed.emit()` → `modo == NORMAL`, nenhum comando.
- No modo normal, `tocar_no_mapa` em qualquer ponto → nenhum comando.
- Em pausa tática, o toque no modo bandeira é recusado pela partida: a bandeira não muda e o modo volta ao normal.
- `%BotaoTropaProvisorio.pressed.emit()` → uma tropa em `partida.tropas.em_campo`, Comida menor, e depois de um `_process(0.05)` o desenho mostra as peças dela.
- Um clique real: mande um `InputEventMouseButton` pressionado para `tela._gui_input` na posição de tela de um ponto do chão, no modo bandeira → a bandeira se move.
- Partida encerrada: barra de ações escondida.

## Task 4 · Conferir com os olhos, no PC e na web

Capturas (PC em tempo real em 540 × 960 e 450 × 975; web em 540 × 960):

1. logo ao abrir: barra de ações na lateral, bandeira no portão;
2. depois de tocar em `Tropa` três vezes e esperar uns 3 s: três tropas no portão (vão ficar sobrepostas ou em fileiras, conforme o núcleo já tiver as fileiras), com os números visíveis;
3. depois de `Bandeira` e um toque no meio da rota do centro, mais `Tropa` e uns 15 s: a bandeira no lugar novo e a tropa nova andando até ela;
4. com a primeira onda começada e as tropas no caminho dela: tropas e inimigos na tela ao mesmo tempo (se o núcleo já tiver combate, o bloqueio aparece).

Na web, tire primeiro uma captura para ver onde estão os botões `Tropa` e `Bandeira` e só então mande os cliques. Confira: as tropas se distinguem dos inimigos pela cor; os números são legíveis; a bandeira é fácil de achar; a barra de ações não cobre as rotas.
