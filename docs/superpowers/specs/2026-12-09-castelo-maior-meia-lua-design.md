# Castelo maior, com raio em meia-lua de uma lateral à outra (issue #201)

Data: 2026-12-09. Terceira história do pacote de ajustes do John ("Castle Defense Tactics: ajustes do MVP", 08/12). Sai em cima de "Toque direto no castelo e na bandeira" (#200, PR #217).

## Intenção

Pedido do John: "Aumentar o castelo e o raio dele. O raio deve ter formato de meia-lua e ir de uma lateral à outra da tela."

Critérios da issue: (1) o castelo e o raio dele estão maiores; (2) o raio tem formato de meia-lua e vai de uma lateral à outra da tela; (3) o John testa no celular e confirma.

Diferente das duas histórias anteriores, esta mexe em regra: o raio do castelo é do núcleo e diz onde as tropas podem ficar.

## Como é hoje (levantamento de 09/12)

- **O número:** `jogo/dados/fases/praia_de_troia.tres:438-439`: portão em (0, 27), raio 7. Campos em `jogo/nucleo/.../ficha_fase.gd:9-10` e `jogo/nucleo/mapa/mapa.gd:21-22,34`.
- **Onde o núcleo lê o raio (só dois lugares):** `Mapa.posicao_mais_proxima` (`mapa.gd:228-245`: até um raio do portão vale o próprio ponto; fora, a rota mais perto ou a borda do círculo, projetando a partir do portão) e `Mapa.problemas` (`mapa.gd:259-261,268`: o fim de cada rota tem de estar a um raio do portão, tolerância 0,05).
- **Onde o núcleo NÃO lê o raio:** o caminho do inimigo é a rota mais uma reta até o portão (`mapa.gd:38,99-111`); ele tira a vida no portão (`castelo.gd:26`, decisão #83) e luta dentro do círculo como em qualquer lugar. Movimento das tropas cruza o castelo em reta (`mapa.gd:149-217`). A tropa nasce no portão (`tropas.gd:139`); as vagas no castelo têm eixos fixos (`formacao.gd:49-56`). A bandeira começa no portão (`tropas.gd:37`) e é encaixada por `posicao_mais_proxima` (`:44`). Alcances medem em reta.
- **Na tela:** `VistaDoMapa.esta_na_area_de_movimento` (`vista_do_mapa.gd:301`) e o disco `CirculoDoCastelo` (`:125`, `_disco` com `CylinderMesh`, `:483-490`).
- **Geometria (u):** limites x de −20 a 20, y de −36 a 36. Fins das rotas hoje: (−6,06; 23,5), (0; 20), (6,06; 23,5); comprimentos 57,9 / 54,2 / 57,8; largura 5. Ponto de torre mais perto: (4,7; 15). Vagas no portão: (0, 27) e (±5,5; 27); fileiras seguintes em y = 29,5, 32 e 34,5.
- **Castelo desenhado:** caixa `CASTELO` de 14 × 5 × 7 (`vista_do_mapa.gd:54`); sprite `jogo/arte/castelo/troia_castelo.png` (274 × 116) com 14 u de largura, base em y = 34 (`RECUO_DA_MURALHA` 7, `:29,445`). A câmera enquadra os 4 cantos do mapa e os 4 cantos do topo da caixa (`:368-378`); o mapa só encolhe na tela se a largura passar de 40. O teste `test_vista_do_mapa.gd:265` exige que o topo da muralha não passe da linha do portão. `ALTURA_DA_ETIQUETA` (3,58, `:36`) é 70/116 da altura do sprite.
- **Testes que prendem:** dados em `test_fase_praia.gd` (`:20` rotas de 50 a 65 u; `:30-34` fim a um raio do portão e caminho = rota + raio; `:45-48` torres fora do castelo; `:61-65` raio 7 e portão (0, 27); `:68-71` 40 a 55 s); apoio `jogo/testes/apoio/mapa_da_praia.gd:12` copia o raio; núcleo `test_mapa.gd:182-233,271,285` e `test_bloqueio_no_portao.gd` (fábrica com raio 5 em (0, 0), `fabrica.gd:10`); tela `test_vista_do_mapa.gd:44,245,265,307,324`, `test_roteador_do_toque.gd:156,174`, `test_selecao_de_tropa.gd:205,216`, `test_painel_do_castelo_na_tela.gd:75`, `test_bandeira_e_castelo_no_mapa.gd:303,342,359,394`, `test_tropas_no_fim_das_rotas.gd:81`, `test_mapa_nas_telas_altas.gd`.
- **GDD v0.10:** `:191` (move-se para as rotas e para o raio do castelo), `:280` (as tropas podem ficar dentro do raio), `:281` (o castelo cresce com a era), `:307-308` (chegar ao fim da rota "deve ser de fato um problema"). Não fala em forma.

## Objetivos

1. A área do castelo passa a ser uma meia-lua que vai de uma lateral do mapa à outra, e é regra: as tropas podem ficar em qualquer ponto dela, e é ali que a bandeira e as ordens são aceitas "no castelo".
2. O castelo desenhado fica maior, sem cobrir o portão, as tropas paradas nele, a bandeira nem o fim das rotas.
3. A forma e o tamanho são números dos dados da fase: mudar a altura da meia-lua depois é trocar número, não código.

## Fora do objetivo

- Onde o inimigo tira a vida (continua no portão, decisão #83) e o caminho dele (rota mais reta até o portão).
- As vagas das tropas no portão, o agrupamento e a velocidade (história "Movimento das tropas").
- Mover pontos de torre.
- Formas que não sejam um arco de círculo (elipse, polígono).
- O GDD: é atualizado no fim do pacote, depois da homologação.

## O que seria um fracasso

- A tela mostrar uma meia-lua e a regra continuar com o círculo pequeno (tocar na meia-lua e a tropa ir parar longe do dedo).
- O castelo maior encolher o mapa na tela ou cobrir o portão.
- A mudança alterar sem aviso o tempo que o inimigo leva até o portão.

## Abordagens

| | Como | Troca |
|---|---|---|
| A. Só a tela | Desenho e área de toque em meia-lua; o núcleo fica com o círculo de 7 | O desenho contradiz a regra: toque aceito na meia-lua é encaixado na borda do círculo pequeno |
| **B. Centro do castelo separado do portão; a área continua um círculo, cortado pelos limites do mapa** (escolhida) | O núcleo ganha `centro_do_castelo`. Com o centro na borda de baixo do mapa, (0, 36), e raio 20, a parte do círculo que cabe no mapa é uma meia-lua de x −20 a +20 | Duas funções do núcleo mudam; a altura é só número; os testes do núcleo com a fábrica (centro = portão) ficam como estão |
| C. Forma genérica (elipse, polígono) | "Está dentro" e "ponto da borda mais perto" para qualquer forma | Mais matemática e mais testes; só vale se o John pedir uma forma que um arco de círculo não dá |

## Desenho

### Regra (núcleo e dados)

- `FichaFase` ganha `centro_do_castelo: Vector2`. Quando não é informado, vale o portão (os dados e a fábrica de teste antigos continuam valendo sem mudança).
- `Mapa` ganha `centro_do_castelo` e a consulta única `dentro_do_castelo(p: Vector2) -> bool`: `p` está a até um raio do centro **e** dentro dos limites do mapa.
- `Mapa.posicao_mais_proxima`: dentro do castelo vale o próprio ponto; fora, o ponto mais perto entre as rotas e a borda da área (a borda é o arco, projetando a partir do centro, e nunca sai dos limites do mapa).
- `Mapa.problemas`: o fim de cada rota tem de estar a um raio do **centro** (tolerância 0,05); o portão tem de estar dentro do castelo; o centro pode ficar na borda dos limites.
- O caminho do inimigo continua "rota mais reta até o portão"; a reta fica inteira dentro da área, porque um círculo é convexo.
- **Dados da praia:** `centro_do_castelo` (0, 36), `raio_do_castelo` 20, portão (0, 27) sem mudança. As três rotas são cortadas onde cruzam o arco novo: perto de (−8,8; 18,1), (0; 16) e (8,3; 17,8) (calcule o cruzamento exato de cada rota com o círculo). Nenhum outro ponto de rota muda.
- **Efeito no balanceamento (medido no levantamento, a confirmar por teste):** as rotas perdem cerca de 6,1 / 4 / 6,1 u, e a travessia em reta até o portão passa de 7 para cerca de 11 a 12,6 u; o tempo da infantaria inimiga até o portão muda de −0,5 a −1 s e continua dentro da faixa de 40 a 55 s que o teste de dados exige. A área para as tropas passa de cerca de 154 para cerca de 628 u². O ponto de torre (4,7; 15) fica fora por 1,5 u e não muda.

### Tela

- A área de movimento passa a perguntar ao núcleo (`mapa.dentro_do_castelo`); sai a conta própria com portão e raio.
- O `CirculoDoCastelo` vira a meia-lua: a mesma área da regra, desenhada só dentro dos limites do mapa (uma malha em leque cortada em y = 36, ou o disco inteiro se a parte de fora ficar escondida atrás do chão estendido e do castelo; sem `MultiMesh` e sem uniformes por instância). A borda de cima do arco tem de ficar legível sobre a areia e as rotas.
- **Castelo maior:** largura de 14 para 18 u (+29 %), mantendo a proporção do desenho; `RECUO_DA_MURALHA` de 7 para 9 (a base do desenho fica na borda de baixo do mapa); a caixa `CASTELO`, a caixa de toque e a `ALTURA_DA_ETIQUETA` escalam juntas. O topo da muralha continua sem passar da linha do portão, e o castelo não cobre tropa parada no portão, bandeira, etiqueta nem fim de rota.
- O enquadramento não pode encolher o mapa: em 1920, a altura de tela ocupada pelos limites do mapa fica pelo menos igual à de antes desta história.
- Pendência da história anterior que entra aqui: com o castelo refeito, a caixa de toque do corpo não cobre mais o fim das rotas da esquerda e da direita (hoje cobre 19 × 45 px).

### Com o John (pedido de resposta, sem parar a construção)

Constrói-se o semicírculo de raio 20 com centro em (0, 36), que é a leitura direta de "meia-lua de uma lateral à outra". A alternativa é um arco mais baixo, que mantém o fim das rotas onde está hoje (centro (0; 40,5), raio 20,5, altura 16): trocar é só número nos dados e o corte das rotas.

Vão escritos no PR para ele avaliar no teste do pacote: a meia-lua é regra (tropas ficam em qualquer ponto dela; uma tropa no meio alcança duas travessias, o que é mais forte que hoje); o castelo cresceu 29 %, o máximo sem cobrir o portão; o ponto de torre mais perto ficou onde estava.

### Testes

- **Núcleo** (com a fábrica e com um mapa de teste de centro fora do portão): `dentro_do_castelo` (dentro, na borda, fora do raio, dentro do raio mas fora dos limites); `posicao_mais_proxima` (dentro vale o ponto; fora encaixa na rota ou no arco; nunca devolve ponto fora dos limites); `problemas` (fim de rota fora do arco; portão fora do castelo; ficha sem `centro_do_castelo` vale o portão). Os testes existentes com a fábrica continuam verdes sem mudança de valor esperado.
- **Dados da praia:** centro (0, 36), raio 20, portão (0, 27); cada rota termina no arco; rotas de 50 a 65 u e 40 a 55 s continuam valendo (se alguma faixa não valer, pare e diga os números); torres fora do castelo; caminho do inimigo = rota + reta até o portão, com o comprimento medido.
- **Partida inteira:** a suíte que joga a fase do começo ao fim continua verde; se algum teste de balanceamento ou de meta de status mudar de resultado, pare e diga qual e quanto.
- **Tela:** a área de movimento bate com `dentro_do_castelo` em pontos dentro, na borda e fora; a meia-lua desenhada cobre de uma lateral à outra na base e não passa dos limites; o castelo com 18 u não cobre portão, tropas paradas (inclusive as fileiras de trás), bandeira, etiqueta nem fim de rota, de 1920 a 3000; a caixa de toque do corpo não cobre rota; o mapa não encolhe na tela; as propriedades das histórias anteriores (sem fundo vazio, disputa no portão) continuam verdes.

### Documentos

`docs/GUIA_TESTE_MARCO_1.md` e `docs/MARCO_1_CONFERENCIA.md`: onde descrevem o círculo do castelo e o tamanho dele.

### Conferência antes do PR

Suíte inteira. Capturas por `SubViewport` em 1080 × 1920 e 1080 × 2340: partida com tropas no portão e uma tropa mandada para um canto da meia-lua; painel do castelo; modo bandeira com a bandeira posta dentro da meia-lua. Depois do push, eu confiro no export web.

## O que fica com quem constrói

O cruzamento exato das rotas com o arco, a malha da meia-lua e a cor da borda, nomes internos, e quais testes antigos são reescritos (dizendo quais e por quê).
