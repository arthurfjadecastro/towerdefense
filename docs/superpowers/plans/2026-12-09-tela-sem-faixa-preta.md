# Tela sem a faixa preta, com pausa e velocidade no topo: plano de implementação

> **Para quem executa:** SUB-SKILL OBRIGATÓRIA: use superpowers:subagent-driven-development (recomendado) ou superpowers:executing-plans para implementar este plano tarefa a tarefa. Os passos usam caixas (`- [ ]`).

**Objetivo:** o mapa da partida vai até a borda de baixo da tela, sem fundo vazio em nenhuma altura de 1440 a 3000, e Pausa e velocidade passam para a barra do topo (issue #199, pedido do John).

**Arquitetura:** só a tela muda (`jogo/telas/partida/`). A área do mapa perde a margem de baixo; nas telas altas o mapa fica preso embaixo; o chão e o mar são desenhados além dos limites. Pausa e velocidade saem da `BarraDeAcoes` e entram na segunda linha da `BarraDoTopo`. A marca da pausa tática sobe para baixo da barra do topo.

**Tecnologia:** Godot 4.7.2 (GDScript), testes com GUT em `jogo/testes/`.

**Desenho:** `docs/superpowers/specs/2026-12-09-tela-sem-faixa-preta-design.md` (leia antes; traz o levantamento com arquivo e linha; em conflito com este plano, vale o desenho).

## Restrições globais

- Tudo em português: identificadores, comentários, textos, testes, commits.
- `jogo/nucleo/` e os dados do mapa (`*.tres` de mapa) não mudam. Portão, castelo e rotas ficam onde estão.
- Sem `MultiMesh` e sem uniformes por instância (o export web usa o renderizador Compatibility).
- Área de toque mínima de botão: 120 de lado.
- Alturas de tela que o jogo aceita: 1440 a 3000, com largura 1080. Referência: 1920. Celular do Arthur: cerca de 1876.
- Suíte do jogo: `GODOT="C:/Users/arthu/ferramentas/godot/4.7.2/Godot_v4.7.2-stable_win64_console.exe" bash .github/scripts/rodar-testes-do-jogo.sh` na raiz (antes da primeira vez: `"$GODOT" --headless --path jogo --import`). Hoje: 1638 de 1638. Verde em todo commit, sem `SCRIPT ERROR` e sem aviso novo.
- Teste antes do código (vermelho, verde, refatorar).
- Commits citam `#199` e terminam com `Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>`.
- Sem acesso de escrita ao GitHub (nada de `gh`, nada de `git push`). Não mexer em `tools/`, `.github/`, `.claude/`, `GGD oficial/`.

## Foco da revisão

1. Fundo vazio em alturas fora das mais testadas (1440, 1876, 2340, 3000): cantos e bordas da tela têm de cair em chão ou mar desenhado. (Tarefa 1)
2. Toque fora dos limites do mapa, em cima do chão estendido: continua não valendo como ponto do mapa (não move bandeira, não seleciona, não constrói). (Tarefa 1)
3. Texto da onda mais comprido ao lado dos botões novos em 1080 de largura: não pode ser cortado. (Tarefa 2)
4. Pausa e velocidade com painel aberto e com a pausa tática ligada: continuam visíveis e funcionando; o toque neles não chega ao mapa. (Tarefa 2)
5. Mudança de tamanho da janela no meio da partida (girar ou redimensionar): o enquadramento e a barra se refazem sem deixar fundo vazio. (Tarefas 1 e 2)

---

### Task 1: o mapa vai até a borda e o fundo vazio some

**Arquivos:**
- Modificar: `jogo/telas/partida/tela_partida.gd`, `jogo/telas/partida/vista_do_mapa.gd`, `jogo/telas/partida/ligacao_das_pausas.gd` (só a marca da pausa tática), e o que mais o enquadramento usar (`enquadramento.gd`, `pecas_de_painel.gd` se a margem de 96 vier de lá para o mapa)
- Testes: `jogo/testes/telas/partida/test_mapa_nas_telas_altas.gd`, `test_tela_partida.gd`, `test_pausas_na_tela.gd` e os que dependem de `altura − 96` para o mapa (lista no desenho)

**Interfaces:**
- Produz: uma forma de perguntar à `VistaDoMapa` se um ponto da tela cai em chão ou mar desenhado (por exemplo `tem_chao_em(ponto_da_tela: Vector2) -> bool`), usada pelos testes de propriedade. A Tarefa 2 não depende de nome nenhum daqui.
- Não muda: a posição dos painéis presos à base; os quatro botões da `BarraDeAcoes` (a Tarefa 2 mexe neles).

- [ ] **Passo 1: testes de propriedade** (substituem as caixas exatas; diga no relatório quais testes antigos viraram propriedade e quais saíram):
  - para cada altura de 1440 a 3000, de 20 em 20: os 4 cantos da tela e pontos a cada 60 px ao longo das 4 bordas da área abaixo da barra do topo caem em chão ou mar desenhado;
  - para as mesmas alturas: os 4 cantos dos limites do mapa e o topo da caixa do castelo caem dentro da área (entre a base da barra do topo e a borda de baixo), e nenhum fica sob a barra;
  - em 1920: a altura de tela ocupada pelos limites do mapa é maior que 1462 (o valor de hoje, de 311 a 1773);
  - em alturas maiores que 1920: o ponto mais baixo dos limites do mapa fica à mesma distância da borda de baixo que em 1920 (mapa preso embaixo), e a sobra fica no alto;
  - toque num ponto de chão estendido fora dos limites: não vira ponto do mapa (o caminho de toque que hoje recusa pontos fora dos limites continua recusando);
  - a marca da pausa tática: visível com a pausa ligada, logo abaixo da barra do topo, na largura da tela, sem receber toque (`mouse_filter` de ignorar) e fora dos 96 px de baixo;
  - depois de mudar o tamanho da janela (por exemplo de 1920 para 2340 e de volta), as propriedades acima continuam valendo.
- [ ] **Passo 2: rode e veja falhar** pelo motivo certo.
- [ ] **Passo 3: implemente.** A área do mapa vai até a borda de baixo. Nas telas mais altas que a referência, o mapa fica preso embaixo. Estenda os planos do chão (areia) e do mar além dos limites, com folga para a altura de 3000 e para a de 1440 (onde hoje sobram faixas dos lados). Mova a marca da pausa tática.
- [ ] **Passo 4: suíte inteira verde.** Ajuste os testes que dependiam da margem de 96 para o mapa, sem enfraquecer o que eles protegem (painéis continuam presos à base como hoje).
- [ ] **Passo 5: confira de olho.** Rode o jogo sem janela ou com captura (veja como os testes existentes capturam imagem, ou use o que houver em `jogo/testes/` para fotografar a tela) em 1080×1920 e 1080×1440 e guarde as imagens em `C:/sistemas/arte-pixellab/capturas/` com o prefixo `tela199_`. Diga no relatório o que viu.
- [ ] **Passo 6: commit** `Tela: o mapa vai até a borda de baixo e o fundo vazio some (#199)`.

---

### Task 2: pausa e velocidade na barra do topo

**Arquivos:**
- Modificar: `jogo/telas/partida/barra_do_topo.gd`, `jogo/telas/partida/barra_de_acoes.gd`, `jogo/telas/partida/ligacao_das_pausas.gd`, `jogo/telas/partida/tela_partida.gd`
- Testes: `jogo/testes/telas/partida/test_pausas_na_tela.gd`, `test_botoes_fora_das_rotas.gd`, `test_tela_partida.gd` e os da barra do topo
- Modificar: `docs/GUIA_TESTE_MARCO_1.md` (perto das linhas 36-38 e 125) e `docs/MARCO_1_CONFERENCIA.md` (perto das linhas 153-154): os botões de pausa e velocidade agora ficam no topo; a faixa preta de baixo não existe mais

**Interfaces:**
- Consome: a área do mapa da Tarefa 1 (começa abaixo da barra do topo, vai até a borda).
- Produz: a `BarraDoTopo` expõe os botões de pausa e de velocidade para a `LigacaoDasPausas` ligar (mesmos sinais e textos de hoje). A `BarraDeAcoes` fica só com Bandeira e Castelo.

- [ ] **Passo 1: testes**
  - os botões de pausa e de velocidade são filhos da barra do topo, ficam na segunda linha, à direita, com pelo menos 120×120 cada, dentro da tela em 1080 de largura;
  - não se sobrepõem a Vidas, Comida, Ouro, Menu nem ao texto da onda;
  - para cada texto que a linha da onda pode mostrar (levante a lista no código que escreve nessa linha), o texto cabe sem corte em 1080 de largura ao lado dos botões (quebrando em duas linhas ou encolhendo, sem empurrar os botões para fora);
  - tocar em Pausa liga e desliga a pausa tática como hoje; tocar na velocidade alterna 1x e 2x como hoje; os textos e estados dos botões são os de hoje;
  - com o painel do castelo aberto, e com o card da torre aberto: Pausa e velocidade continuam visíveis e funcionam; Bandeira e Castelo somem como hoje;
  - o toque em Pausa ou na velocidade não chega ao mapa (não move bandeira, não seleciona tropa);
  - a `BarraDeAcoes` não tem mais botão de pausa nem de velocidade; Bandeira e Castelo continuam com as garantias de hoje na varredura de 1440 a 3000 (não cobrem rota, portão nem ponto de torre; pelo menos 120 de lado);
  - a área do mapa começa abaixo da barra do topo já com a altura nova da barra, em 1440, 1920 e 3000; as propriedades da Tarefa 1 continuam valendo.
- [ ] **Passo 2: rode e veja falhar.**
- [ ] **Passo 3: implemente.** Na segunda linha da barra: o texto da onda à esquerda, ocupando o resto; `Pausa` e a velocidade à direita, lado a lado, 120 de altura. Tire os dois da `BarraDeAcoes` e a lógica que os escondia com painel aberto.
- [ ] **Passo 4: atualize os dois documentos.**
- [ ] **Passo 5: suíte inteira verde.**
- [ ] **Passo 6: confira de olho** em 1080×1920 e 1080×1440, com e sem pausa tática, com o painel do castelo aberto; imagens em `C:/sistemas/arte-pixellab/capturas/` com o prefixo `tela199_topo_`.
- [ ] **Passo 7: commit** `Tela: pausa e velocidade na barra do topo (#199)`.
