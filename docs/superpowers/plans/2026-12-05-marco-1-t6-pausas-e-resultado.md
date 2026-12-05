# Marco 1 · T6 · Pausas, 2x, desistir e tela de resultado (#113) · Plano

> História de tela da pilha do Marco 1 (épico #57). Decisões marcadas [C] são do construtor; a regra do painel do castelo na pausa tática é a decisão do John no pedido #69 (opção A, 2026-12-05): "Na pausa tática ele só visualiza o mapa e pode tocar em tropas e torres para ver as informações; não pode dar nenhum comando."

**Goal:** o jogador pausa pelo menu (o menu cobre o mapa), usa a pausa tática (o jogo congela com o mapa visível, só para olhar e selecionar), acelera para 2x, desiste pelo menu, e ao fim da fase vê a tela de resultado com as estrelas (GDD §3.2 e §3.4). O jogo pausa sozinho quando o celular tira o jogo da frente.

**Architecture:** a tela continua sem regra: pausa e velocidade já são do `Relogio`, e desistir já é comando da `Partida`. Esta história põe os botões, o menu, a marca de pausa e a tela de resultado, e fecha na tela o que não pode acontecer em pausa.

**Spec:** `docs/superpowers/specs/2026-12-04-marco-1-nucleo-design.md`, seções 5 e 10; GDD §3.2 e §3.4; decisão D6; pedido #69.

## Global Constraints

- TDD para tudo que tem comportamento testável. Suíte: `bash .github/scripts/rodar-testes-do-jogo.sh`, código 0, sem `SCRIPT ERROR`.
- `jogo/telas/` não muda o estado da partida por conta própria: só `relogio.pausar_menu`, `pausar_tatica`, `retomar`, `definir_velocidade`, o comando `desistir` e leituras.
- Nos testes de tela, processamento automático desligado e `tela._process(delta)` com delta fixo.
- Textos em português, só com caracteres comuns. Botões com pelo menos 120 px de altura.
- Funciona em 1080 × 1920, 2340, 2520 e 1440.
- Conferência visual no PC em tempo real e na web, como manda o `LEIA-PRIMEIRO.md`.
- Commits citam `#113`.

## Review Focus

- Em pausa (qualquer uma), nenhum toque dá ordem: nem tropa, nem bandeira, nem torre, nem compra, nem onda.
- Na pausa tática dá para selecionar tropa e torre e ver o raio; não dá para mandar.
- Fechar o menu aberto por cima da pausa tática volta para a pausa tática (o `Relogio` já faz; a tela precisa mostrar certo).
- Sair do jogo para outra aba e voltar: a partida está em pausa de menu, não correu sozinha.
- Desistir pede confirmação; a confirmação cancelada volta ao menu.
- A tela de resultado aparece uma vez, com os números do fim, e a partida não continua por trás.

---

## Task 1 · Botões de pausa e de velocidade

**Arquivos:**
- Modificar: `jogo/telas/partida/tela_partida.gd`, `jogo/telas/partida/barra_de_acoes.gd`
- Teste: `jogo/testes/telas/partida/test_pausas_na_tela.gd`

- Na barra do topo, o botão `Voltar` dá lugar ao botão `Menu` (`%BotaoMenu`), que chama `relogio.pausar_menu()` e abre o menu (Task 2).
- Na barra de ações (lateral), acima dos outros: `Pausa` (`%BotaoPausaTatica`) e `2x` (`%BotaoVelocidade`).
  - `Pausa`: `relogio.pausar_tatica()`; o texto do botão vira `Continuar`, que chama `relogio.retomar()`.
  - `2x`: alterna `definir_velocidade(2)` e `definir_velocidade(1)`; o texto mostra a velocidade **atual**: `1x` ou `2x` [C].
- **Marca de pausa tática** (`%MarcaDePausa`): uma faixa com o texto `Pausa tática: olhe o mapa, sem dar ordens`, visível só na pausa tática, sem cobrir o mapa (logo abaixo da barra do topo).
- **Na pausa tática** (GDD §3.2, D6 e decisão #69: "pode tocar em tropas e torres para ver as informações; não pode dar nenhum comando"): tocar numa tropa continua selecionando e mostrando o raio e a composição; tocar numa torre ou num ponto de torre abre o card **só para olhar**: o botão de comprar fica desligado, com o motivo `Em pausa tática` (a ligação das torres passa esse motivo; o card não muda). Não abrem: o painel do castelo (decisão #69) e o painel da onda; os que estiverem abertos fecham ao pausar (o card da torre pode ficar, já em modo de olhar). O modo bandeira é cancelado ao pausar. Um toque no mapa com tropa selecionada não manda ordem (a partida recusaria; a tela nem tenta, e a seleção continua).
- Os números da barra do topo continuam aparecendo; a contagem da onda fica parada (ela conta em passos).

**Testes:** `Pausa` → `relogio.pausa == TATICA`, texto `Continuar`, marca visível; `Continuar` → sem pausa, marca escondida; em pausa tática, 60 `_process(1/60)` não mudam `relogio.passo`; `2x` → `relogio.velocidade == 2` e texto `2x`; de novo → 1 e `1x`; em 2x, 60 `_process(1/60)` rodam 40 passos; pausar com o painel do castelo ou o painel da onda aberto fecha os dois; o card da torre aberto continua aberto e o botão dele desliga com `Em pausa tática`; ao continuar, o botão volta a ligar se houver Ouro; em pausa tática, toque numa tropa seleciona e mostra a composição, toque numa torre abre o card com o botão desligado e `comprar` emitido à força não constrói nem evolui, toque no castelo não abre o painel, toque num sinalizador não abre o painel da onda, toque no chão com tropa selecionada não gera comando; pausar no modo bandeira volta ao modo normal; os botões cabem na tela nas quatro alturas e não cruzam os sinalizadores.

## Task 2 · Menu de pausa e desistir

**Arquivos:**
- Criar: `jogo/telas/partida/menu_de_pausa.gd`
- Modificar: `jogo/telas/partida/tela_partida.gd`
- Teste: `jogo/testes/telas/partida/test_menu_de_pausa.gd`

```gdscript
class_name MenuDePausa extends Control
signal continuar
signal desistir          # só depois de confirmado
```

- O menu **cobre o mapa inteiro** (GDD §3.2: "um menu cobre o mapa, sem comandos"): um fundo opaco `Color(0.08, 0.08, 0.09)` em tela cheia, com o título `Pausa`, e os botões `Continuar` (`%BotaoContinuar`) e `Desistir` (`%BotaoDesistir`).
- `Desistir` troca o conteúdo por uma confirmação: texto `Desistir conta como derrota. Sair da fase?` com `Sim, desistir` (`%BotaoConfirmarDesistir`) e `Não, voltar` (`%BotaoCancelarDesistir`). Só `Sim, desistir` emite `desistir`.
- A tela: `continuar` → `relogio.retomar()` e fecha o menu (se havia pausa tática por baixo, a marca dela volta a aparecer, e o botão da pausa tática mostra `Continuar`). `desistir` → `partida.desistir()`, fecha o menu, e a tela de resultado aparece (Task 3).
- **Pausa automática:** ao perder o foco da aplicação (`NOTIFICATION_APPLICATION_FOCUS_OUT`, e no navegador quando a aba fica escondida, que o Godot entrega como perda de foco), a tela chama `relogio.pausar_menu()` e abre o menu, se a partida estiver em curso. Ao voltar, o jogo **continua em pausa**: o jogador toca em `Continuar`.

**Testes:** `%BotaoMenu` → `relogio.pausa == MENU`, menu visível cobrindo a tela inteira (o retângulo dele contém a tela); `Continuar` → sem pausa, menu escondido; menu aberto por cima da pausa tática e `Continuar` → `relogio.pausa == TATICA`, menu escondido, marca de pausa visível; `Desistir` mostra a confirmação e **não** desiste; `Não, voltar` volta ao menu; `Sim, desistir` → `partida.estado == DERROTA`, comando `desistir` registrado, menu escondido; com o menu aberto, nenhum botão de trás responde (clique pelo viewport sobre a posição do `%BotaoBandeira` não entra no modo bandeira); a notificação de perda de foco com a partida em curso abre o menu e pausa; com a partida encerrada, não faz nada; perda de foco duas vezes seguidas não empilha nada.

## Task 3 · Tela de resultado

**Arquivos:**
- Criar: `jogo/telas/partida/tela_de_resultado.gd`
- Modificar: `jogo/telas/partida/tela_partida.gd` (o painel de fim provisório da T1 sai)
- Teste: `jogo/testes/telas/partida/test_tela_de_resultado.gd`

```gdscript
class_name TelaDeResultado extends Control
signal voltar
func mostrar(vitoria: bool, estrelas: int, vidas: int, vidas_totais: int, onda: int, ondas: int, abates: int, duracao_em_segundos: int) -> void
```

Cobre a tela com um fundo `Color(0.08, 0.08, 0.09, 0.92)`. Mostra:

- título (`%TituloDoResultado`): `Vitória` ou `Derrota`;
- estrelas (`%Estrelas`), só na vitória: o texto `3 estrelas`, `2 estrelas` ou `1 estrela` (sem símbolo de estrela: pode não existir na fonte da web) e, ao lado, três quadrados, os conquistados cheios e amarelos e os outros só com contorno;
- resumo (`%ResumoDoResultado`), uma linha cada: `Vidas: 17 de 20`, `Ondas: 10 de 10` (na derrota, a onda em que parou), `Inimigos abatidos: 162`, `Tempo de partida: 12 min 40 s`;
- botão `Voltar ao início` (`%BotaoVoltarDoResultado`), que emite `voltar`.

A `TelaPartida` mostra o resultado quando `partida.estado` deixa de ser `EM_CURSO`, uma vez só, com os números do `Registro` e da partida no fim; fecha qualquer painel, card ou menu aberto; e o sinal `voltar` do resultado vira o `voltar` da tela (o `Principal` já retorna à tela inicial). Os nós `%PainelFim`, `%TextoFim` e `%BotaoVoltarFim` da T1 deixam de existir: adapte os testes que os usavam para os nós novos, conferindo o mesmo comportamento.

**Testes:** vitória com 20 vidas → `Vitória`, `3 estrelas`, três quadrados cheios; com 12 vidas → `2 estrelas`, dois cheios e um vazio; com 5 → `1 estrela`; derrota → `Derrota`, sem estrelas; as linhas do resumo com os números passados (`Tempo de partida: 12 min 40 s` para 760 s; `0 min 45 s` para 45 s); `voltar` no botão; na `TelaPartida`: partida que termina em derrota mostra o resultado depois de um `_process`, com as vidas 0 e a onda em que parou; partida que termina em vitória mostra as estrelas da partida; o resultado aparece uma vez (mais `_process` não recriam nem mudam os números); desistir pelo menu mostra `Derrota`; com o resultado na tela, `partida.avancar` não é mais chamado; o resultado cobre a tela nas quatro alturas e o botão tem pelo menos 120 de altura.

## Task 4 · Conferir com os olhos, no PC e na web

Capturas (PC em tempo real em 540 × 960 e 450 × 975; web em 540 × 960):

1. a partida com os botões `Menu`, `Pausa` e `1x`;
2. pausa tática: a marca, o botão `Continuar` e uma tropa selecionada com o raio;
3. o menu de pausa cobrindo o mapa, e a confirmação de desistir;
4. a tela de resultado de derrota (depois de desistir) e a de vitória com 2 estrelas (monte a vitória com uma fase curta de teste no script de captura do PC);
5. na web, com toques de verdade: `Pausa`, `Continuar`, `Menu`, `Desistir`, `Sim, desistir`, e a captura do resultado.

Confira: nada do menu deixa o mapa aparecer; os quadrados das estrelas se entendem sem legenda; o tempo e os números cabem; em 2x a partida anda visivelmente mais rápido (compare duas capturas com o mesmo intervalo real).
