# Marco 1 · T16 · Tropas, inimigos e castelo desenhados e animados (#197) · Plano

> **Para quem executa:** use superpowers:subagent-driven-development ou superpowers:executing-plans, tarefa por tarefa, com TDD.

**Goal:** trocar as caixas das unidades (dos dois lados) e a caixa do castelo por arte em pixel, com as unidades animadas em 8 direções (parado, andar, atacar, defender, morrer), sem mudar nenhuma regra.

**Spec:** issue #197 (critérios de aceite) e este plano. Demanda fora de sprint, exceção decidida pelo Arthur em 2026-12-08.

**Architecture:** três camadas, só em `jogo/telas/`, `jogo/arte/` e `tools/arte/`:
1. **Empacotador (Python, fora do jogo):** lê os ZIPs do PixelLab e grava, por unidade e lado, uma folha de sprites PNG e um arquivo de medidas. O jogo só lê o que o empacotador gravou.
2. **Lógica de animação (GDScript puro, testável sem tela):** a partir do que a tela já lê do núcleo a cada quadro, decide o estado, a direção e o quadro de cada unidade.
3. **Desenho:** um `Sprite3D` por unidade (peças reaproveitadas, como hoje), virado para a câmera, no lugar da caixa; um `Sprite3D` parado para o castelo.

O núcleo (`jogo/nucleo/`) e os dados (`jogo/dados/`) não mudam.

**Tech Stack:** Godot 4.7.2 (GDScript, renderizador Compatibility, export web), GUT; Python 3 com Pillow só no empacotador (ferramenta de desenvolvimento; o CI não roda o empacotador, só os testes dele que não precisam do Pillow, ou os pula se ele faltar).

## Global Constraints

- Tudo em português (código, comentários, testes, commits). Commits citam `#197`.
- TDD: teste falhando antes do código. A suíte do jogo (`bash .github/scripts/rodar-testes-do-jogo.sh`) e a de Python (`python -m unittest discover -s tests -t .`) ficam verdes a cada commit.
- Nada muda em `jogo/nucleo/` nem em `jogo/dados/`. Nenhuma regra, nenhum número de balanceamento.
- Sem `MultiMesh` (não funciona no export web; ver o cabeçalho de `desenho_de_inimigos.gd`). Sem uniformes por instância (o Compatibility não tem).
- Arte em pixel: filtro de textura `nearest`, sem mipmaps, sem compressão com perda; nenhum quadro é redimensionado no empacotador.
- Nenhuma folha de sprites passa de 2048 px em qualquer lado.
- O número da tropa, as barras de vida, a seleção, a área de toque, os avisos e as flechas continuam funcionando; os métodos públicos que outras classes usam continuam existindo.
- Leia antes de começar: `C:/sistemas/towerdefense-m1/.superpowers/sdd/marco-1/LEIA-PRIMEIRO.md` (comandos do Godot, regras do código, conferência visual no PC e na web). Onde ele diz `C:/sistemas/towerdefense-m1`, a sua pasta é `C:/sistemas/towerdefense-197`; os scripts de captura continuam na pasta `.superpowers` de lá e podem ser usados de lá.
- Não faça push, não crie PR, não mexa em issues.

## Fatos medidos (não refaça a medida)

- Tela 1080 × 1920; câmera perspectiva inclinada 58° para baixo (`VistaDoMapa.INCLINACAO`), FOV 30; cerca de 21 a 27 px de tela por unidade de mapa.
- No mapa, `y` (o `z` do mundo) cresce na direção do castelo e da câmera. Inimigo anda para `+y` (desce a tela); tropa do jogador costuma andar para `-y` (sobe a tela, vista de costas).
- Caixas de hoje: `DesenhoDeTropas.TAMANHOS` e `DesenhoDeInimigos.TAMANHOS` (infantaria 0,8 × 1,2 × 0,8; arqueiro 0,6 × 1,2 × 0,6; cavalaria 1,0 × 1,5 × 1,4). Castelo: caixa `VistaDoMapa.CASTELO` = 14 × 5 × 7, com alfa 0,45, a câmera fica atrás dele.
- O que a tela já lê por quadro: `Unidade` (`pos`, `alvo`, `mira`, `espera`, `vida`), `Inimigo` (posição pelo `Mapa` ou `pos` fora da rota, `bloqueador`, `presa`, `mira`, `espera`, `vida`) e os eventos `UNIDADE_MORREU`, `INIMIGO_MORREU`, `INIMIGO_CHEGOU`, `UNIDADE_ATINGIDA_DE_LONGE`.

## A arte que chega (entrada do empacotador)

Pasta fora do repositório: `C:/sistemas/arte-pixellab/entrada/`.

- Seis ZIPs do PixelLab: `troia_infantaria.zip`, `troia_arqueiro.zip`, `troia_cavalaria.zip`, `grecia_infantaria.zip`, `grecia_arqueiro.zip`, `grecia_cavalaria.zip`. Estão sendo gerados; chegam ao longo da próxima hora. Comece com os que já estiverem lá e rode o empacotador de novo no fim.
- Dentro de cada ZIP: `Idle/rotations/<direção>.png`, `Idle/animations/<animação>/<direção>/frame_000.png` (três dígitos, a partir de 000) e `metadata.json`. Direções: `south`, `south-east`, `east`, `north-east`, `north`, `north-west`, `west`, `south-west`. `south` é de frente para quem olha.
- Animações: `parado`, `andar`, `atacar`, `defender`, `morrer`. Na `troia_infantaria` duas têm outro nome de pasta: `andar_v3` e `atacar_v3`. O empacotador aceita os dois nomes e grava sempre o nome sem sufixo.
- Tamanho do quadro: os personagens a pé foram criados em 48 × 48, mas os quadros das animações vêm em 68 × 68 (o personagem centralizado, com folga). A cavalaria foi criada em 64 × 64 e os quadros dela vêm maiores (o valor está nos arquivos). O quadro de uma mesma unidade tem um tamanho só; se vier mais de um, o empacotador centraliza no maior, sem redimensionar.
- Quantidade de quadros por animação: a que estiver no ZIP (o primeiro quadro das animações é a pose de referência; conta como quadro).
- Castelo: `troia_castelo.png`, 316 × 212, fundo transparente; a parte desenhada ocupa a caixa (21, 48) a (295, 164). Muralha vista de dentro, portão no meio.
- Se faltar um ZIP ou uma animação quando você terminar: o empacotador avisa o que faltou e o jogo usa `parado` no lugar da animação que falta (e a caixa de hoje no lugar da unidade sem folha). Diga no relatório o que faltou.

## O desenho [C]

### 1. Empacotador

`python tools/arte/empacotar.py --entrada <pasta dos ZIPs> --saida jogo/arte/unidades` grava, para cada ZIP:
- `jogo/arte/unidades/<nome>.png`: a folha. Grade de células iguais (o tamanho do quadro). Uma linha por par (animação, direção); uma coluna por quadro. Para caber em 2048 px, os blocos de animação ficam lado a lado (o arquivo de medidas diz onde está cada linha).
- `jogo/arte/unidades/<nome>.json`: `celula` (largura, altura), `pes` (o ponto dos pés dentro da célula: x no centro da célula, y na base da caixa visível da rotação `south`), `altura_visivel` (a altura em pixels da caixa visível da rotação `south`) e, por animação e direção, a posição da primeira célula e a quantidade de quadros.
- O castelo é copiado para `jogo/arte/castelo/troia_castelo.png`, recortado na caixa visível.

Ordem das animações e das direções: fixa e documentada no cabeçalho, para a folha ser a mesma a cada execução (saída idêntica byte a byte com a mesma entrada).

Os arquivos gerados entram no commit, junto com os `.import` que o Godot criar (com filtro e compressão conforme as restrições globais). `jogo/arte/LEIAME.md` diz de onde a arte veio (PixelLab, 2026-12-08, provisória), como regerar as folhas e que os ZIPs de origem ficam fora do repositório.

### 2. Lógica de animação (pura)

Uma classe por responsabilidade, em `jogo/telas/partida/`, sem `Node`:

- **Direção:** de um vetor do mapa para uma das 8 direções. `+y` é `south`, `-y` é `north`, `+x` é `east`. Vetor quase nulo mantém a direção anterior.
- **Estado de uma unidade**, decidido a cada quadro a partir do que a tela observa, com esta prioridade:
  1. `morrer`: a unidade saiu da lista por morte. Toca uma vez, fica no último quadro, some depois de `TEMPO_DO_CORPO` (1,5 s de jogo, com o último meio segundo apagando por transparência). Inimigo que chegou ao castelo (`INIMIGO_CHEGOU`) some na hora, sem morrer.
  2. `atacar`: toca uma vez quando a unidade dá um golpe ou um tiro. O golpe é o momento em que `espera` sobe de 0 (a regra já marca assim o intervalo entre golpes). Direção: para o alvo (`alvo`, `mira`, `presa` ou o `bloqueador`).
  3. `defender`: toca uma vez quando a `vida` cai e a unidade não está no meio de um `atacar`.
  4. `andar`: em laço, enquanto a posição desenhada muda. Direção: a do movimento.
  5. `parado`: em laço, no resto do tempo. Em combate, entre um golpe e outro, mantém a direção do alvo.
- **Relógio:** as animações andam com o tempo do jogo: param na pausa tática e no menu, e dobram em 2x. 10 quadros por segundo (constante com nome).
- Unidades do mesmo tipo começam o laço em quadros diferentes (a partir do id), para a tropa não marchar em uníssono.

### 3. Desenho das unidades

`DesenhoDeTropas` e `DesenhoDeInimigos` passam a usar `Sprite3D` no lugar de `MeshInstance3D` com caixa:
- `billboard` ligado, sem luz, `alpha_cut` por descarte (para a profundidade ordenar as unidades sem transparência misturada), filtro `nearest`, textura da folha com `region_rect` do quadro atual. Só grava a região quando o quadro muda.
- Os pés (`pes` do arquivo de medidas) ficam no ponto da unidade no chão.
- Um tamanho de pixel só para todas as unidades (`TAMANHO_DO_PIXEL_DA_ARTE`), calculado para a infantaria ter 1,8 unidade de mapa de altura visível. A cavalaria sai maior pela própria arte.
- Lado: tropas do jogador usam as folhas `troia_*`; inimigos usam `grecia_*`. O nível do inimigo (1, 2, 3) continua distinguível: mantenha o clareado e o escurecido de hoje aplicados como `modulate` (nível 1 mais claro, nível 3 mais escuro).
- O que as caixas davam e não pode se perder: tropas de id par e ímpar hoje têm tons diferentes (deixa de existir: quem identifica a tropa é o número); os lugares ímpares de um grupo de atacantes ficam mais escuros (mantenha com `modulate`); a suavização do desvio da peça e o espalhamento em círculo dos atacantes ficam como estão.
- Os "corpos" (unidades em `morrer`) são peças do mesmo molde, guardadas pela tela, não pelo núcleo.
- `TAMANHOS` continua valendo para a área de toque, as barras de vida e a altura do número (não mude o que eles medem). Se a arte ficar mais alta que a caixa e o número ou a barra ficarem em cima do sprite, ajuste só a folga do desenho e diga no relatório.

### 4. Castelo

Em `VistaDoMapa`, a caixa translúcida do castelo dá lugar a um `Sprite3D` com `troia_castelo.png`: 14 unidades de largura, a base da muralha na linha do portão, sem esconder as unidades que lutam no portão (se esconder, baixe o sprite ou deixe-o um pouco translúcido na faixa de cima, e diga no relatório o que fez). A matemática de toque e de enquadramento do castelo (`e_o_castelo`, `area_do_castelo_na_tela`, `pontos_de_enquadramento`) continua usando a caixa `CASTELO`.

## Review Focus

- Unidade que troca de alvo, de direção ou de estado no meio de um `atacar`: nada de quadro fora da folha, nada de animação presa.
- Morte no mesmo quadro em que a tropa inteira some: os corpos aparecem e somem, e nenhuma peça fica órfã na tela depois de `TEMPO_DO_CORPO`.
- Pausa tática e pausa de menu: tudo congela no quadro em que estava, inclusive os corpos; em 2x anda no dobro.
- Folha ou animação que falta: o jogo não quebra (usa `parado` ou a caixa).
- Fim de partida e partida nova na mesma sessão: nenhum corpo ou peça da partida anterior sobra.
- Desempenho no export web com a maior onda: a medida de quadros da tela de resultado não piora em relação à base.

---

## Task 1 · Empacotador e folhas

**Arquivos:** `tools/arte/empacotar.py`, `tests/arte/test_empacotar.py` (com ZIPs pequenos montados no próprio teste), `jogo/arte/unidades/*`, `jogo/arte/castelo/*`, `jogo/arte/LEIAME.md`.

**Testes:** grade e medidas de um ZIP de mentira com 2 animações × 2 direções; nome com sufixo `_v3` vira o nome sem sufixo; quadros de tamanhos diferentes são centralizados no maior sem redimensionar; animação que falta é avisada e não quebra; mesma entrada dá saída idêntica; nenhuma folha passa de 2048 px.

## Task 2 · Direção e estado da animação

**Arquivos:** classes novas em `jogo/telas/partida/`; testes em `jogo/testes/telas/partida/`.

**Testes:** as 8 direções e o vetor nulo; cada regra de prioridade da seção 2; `atacar` toca uma vez e volta; `defender` não interrompe `atacar`; `morrer` segura o último quadro e acaba em `TEMPO_DO_CORPO`; pausa congela; 2x dobra; unidades diferentes começam em quadros diferentes.

## Task 3 · Sprites das tropas e dos inimigos

**Arquivos:** `desenho_de_tropas.gd`, `desenho_de_inimigos.gd`, `tela_partida.gd` (só o que for preciso para passar o tempo de jogo e os eventos), uma classe que carrega as folhas e as medidas; testes correspondentes (os testes de hoje que conferem cor e malha das caixas são reescritos para conferir folha, região e posição: liste cada um no relatório, com o que media antes e o que mede agora).

## Task 4 · Castelo

**Arquivos:** `vista_do_mapa.gd` e o teste dela.

## Task 5 · Conferência visual e de desempenho

- PC e web, como manda o `LEIA-PRIMEIRO.md`: capturas da partida com tropas andando, lutando, morrendo e com o castelo; uma captura por estado, salvas em `C:/sistemas/arte-pixellab/capturas/`.
- Olhe as capturas você mesmo e diga no relatório o que viu de errado (pés flutuando, sprite cortado, direção trocada, castelo cobrindo a luta, número em cima da cabeça).
- Medida de quadros: jogue (pelo script) até uma onda grande na base e nesta branch e compare o texto de quadros da tela de resultado.
