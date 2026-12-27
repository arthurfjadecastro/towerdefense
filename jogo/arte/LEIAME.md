# Arte do jogo

## `unidades/` (#197, #264)

Os seis personagens (infantaria, arqueiro e cavalaria de Troia e da Grécia), animados em 8 direções: parado, andar, atacar, defender e morrer. Gerados no PixelLab em 2026-12-13 (pedido do Arthur), a partir das pranchas do pacote "Troia Arte V3", e reduzidos à metade para o jogo.

- **De onde vêm.** Cada personagem é gerado grande (tela de 128 px, figura de uns 95 px) e reduzido por média de área até a altura do jogo (infantaria de Troia: 46 px). Os arquivos de origem ficam **fora do repositório**, em `C:/sistemas/arte-pixellab/troia-producao/` na máquina do Arthur: `unidades/<lado>_<linha>/` (o que o PixelLab devolveu), `preparar.py` (a redução), `unidades/prontos/` (os ZIPs que o empacotador lê) e `REGISTRO.md` (o que foi gerado, com que método e a que custo).
- **O ataque começa pelo golpe.** No `atacar`, o golpe (ou a flecha saindo) está nos primeiros quadros e o preparo vem no fim, emendando no golpe seguinte: o jogo aplica o dano no primeiro quadro. As linhas têm 10 quadros (1 s, o intervalo de ataque); a do arqueiro da Grécia tem 12 (1,2 s, o intervalo dele).
- O jogo não lê os ZIPs: lê só o que o empacotador gravou aqui.
  - `unidades/<lado>_<linha>.png`: a folha de sprites (grade de células iguais; uma linha por animação e direção). `<nome>_2.png` e seguintes só se não couber em 2048 px.
  - `unidades/<lado>_<linha>.json`: as medidas (tamanho da célula, ponto dos pés, altura visível e onde está cada linha da folha).
- Para regerar (da raiz do repositório, com o Pillow instalado):

```bash
python -P tools/arte/empacotar.py --entrada C:/sistemas/arte-pixellab/troia-producao/unidades/prontos --saida jogo/arte/unidades --saida-castelo <pasta fora do repositório>
```

O empacotador avisa o ZIP, a animação ou a direção que faltar. No jogo, animação que falta vira `parado` (ou a pose parada da direção) e unidade sem folha continua como caixa. Depois de regerar, abra o projeto no Godot (ou rode `--import`) para atualizar os `.import`, que entram no commit: sem mipmaps, sem compressão com perda (`compress/mode=0`, `detect_3d/compress_to=0`).

### Arqueiro de Troia com armadura: de aço no começo, de bronze na última evolução (#302)

A pedido do John (issue `Arte:` #302), o arqueiro tem duas folhas, trocadas pela evolução da tropa (decisão dele de 2026-12-22):

| Folha | Quem usa | Desenho | Célula |
|---|---|---|---|
| `unidades/troia_arqueiro.png` e `.json` | O Arqueiro e o Arqueiro Veterano (a folha da linha) e os arqueiros do alto das torres | Aço: elmo liso sem crista, couraça de escamas de aço, faixa branca e capa azul | 60×58 |
| `unidades/troia_arqueiro_elite.png` e `.json` | O Arqueiro de Elite (a última evolução) | Bronze: elmo de bronze com crista azul, couraça de escamas, ombreira, faixa branca e capa azul, no estilo da infantaria de Troia | 60×58 |

As duas têm as cinco animações, nas 8 direções, com 44 px de altura. A de bronze esteve sozinha no jogo em 2026-12-21, como `troia_arqueiro`; o arquivo de hoje é o mesmo, byte a byte, com o nome novo.

- **No jogo.** `FolhasDasUnidades.FOLHAS_DE_ELITE` diz que linha tem folha de elite, e `NIVEL_DE_ELITE` (3), a partir de que nível da ficha ela vale. A evolução vale para a linha toda, então o arqueiro que já está em campo troca de folha na hora. Sem a folha de elite, vale a da linha.
- **Retratos da carta.** `painel/retrato_troia_arqueiro.png` (aço) e `painel/retrato_troia_arqueiro_elite.png` (bronze), trocados pela mesma regra (`PainelDoCastelo.RETRATOS_DE_ELITE`).
- **Receita:** parado e queda por texto; marcha, tiro e reação pelo esqueleto, com as direções em que o arco sumia refeitas por texto (bronze: marcha e reação para leste e oeste, tiro para o sul e o oeste, queda para o sudeste; aço: marcha e reação para leste, oeste e norte, tiro para o sul, o oeste, o norte e o sudoeste). Os roteiros `marco2/arqueiro-armadura/montar_consertos.py` e `montar_consertos_aco.py`, na pasta de origem, montam essas trocas.
- **A referência do John** (`arte/referencias/arqueiro/`) foi usada só como direção, nunca como entrada do gerador.
- **Origem:** `C:/sistemas/arte-pixellab/troia-producao/unidades/troia_arqueiro_aco/` (aço) e `troia_arqueiro_armadura/` (bronze). Os ZIPs que o empacotador lê estão em `unidades/prontos-marco2/`: os seis de sempre, com o de aço como `troia_arqueiro.zip`, e o de bronze como `troia_arqueiro_elite.zip`. O arqueiro sem armadura continua em `unidades/prontos/`.

### Heitor e Aquiles (#277, #278)

`unidades/troia_heroi.png` e `.json`: o Heitor, herói do jogador. `unidades/grecia_chefe.png` e `.json`: o Aquiles, chefe da última onda. Gerados no PixelLab em 2026-12-15 (pedido do Arthur), no estilo das infantarias de cada lado (`style_character_id`), com as mesmas cinco animações em 8 direções e o ataque começando pelo golpe (10 quadros). São mais altos que a infantaria: 58 e 62 px de altura visível, contra 46 e 49.

- Mesma receita e mesmo empacotador das seis unidades; a origem fica em `C:/sistemas/arte-pixellab/troia-producao/marco2/herois/` (`prontos/troia_heroi.zip` e `prontos/grecia_chefe.zip`, as pranchas de `revisao/` e o registro do lote 9 no `REGISTRO.md`).
- Defeitos conhecidos, que o gerador não resolveu em duas tentativas: o ataque para o lado oeste nos dois (a lança sai com a ponta para trás), a reação do Heitor para leste (sem lança em quatro quadros) e uma queda de cada um (Heitor para nordeste, Aquiles para oeste), que vira para a câmera.
- Em 2026-12-15 as folhas ainda não eram usadas pelo jogo: entram com as histórias do herói (#277) e do chefe (#278).

## `castelo/` (#197)

`castelo/troia_castelo.png`, `troia_castelo_era_2.png` e `troia_castelo_era_3.png` (e as `_aberto`, com o portão aberto): o castelo de Troia nas eras Fundação, Fortificação e Conquista. `VistaDoMapa.atualizar_era` troca a arte quando `Castelo.era` muda.

- **Muralha em arco, colada na base (#301, pedido do John em 2026-12-22).** O castelo é uma muralha em arco voltada para o combate, vista por dentro, com o portão no ponto mais alto do arco e duas torres (ou dois conjuntos de torres) nos lados. Fica colado na base da tela e não tem área antes do portão, "para não perdermos espaço na tela do jogador": a arte acaba na base do portão. O arco é o mesmo nas três eras.
- **Cada era é maior e mais robusta.** Era 1: 274×88, torres quadradas baixas, portão de madeira. Era 2: 344×118, torres de telhado azul com flâmulas, estandartes azuis com faixa dourada, portão com ferragens. Era 3: 400×144, dois conjuntos de torres de telhado azul, faixas douradas, estandartes e portão com o sol.
- **Regra do miolo.** O miolo é o arco do portão (colunas 58 a 225 da arte da era 1, `CenarioPintado.miolo_do_castelo`). Nele nenhuma era passa da altura da arte da era 1 (88): o meio nunca cobre mais campo que na era 1; só os lados crescem, para cima e para fora. A arte maior fica centrada na largura e colada embaixo, com o pixel da era 1. O portão fica no mesmo lugar em toda era (`CenarioPintado.portao_no_castelo`, a moldura de pedra; o vão da porta fica nas colunas 126 a 152 e linhas 52 a 83 da arte da era 1): a arte aberta só difere da fechada ali. A etiqueta `Castelo` fica na linha 36, na muralha acima do portão. O teste `test_castelo_por_era.gd` confere.
- **O que saiu com a arte de antes.** As duas tochas ao lado do portão (enfeites do cenário) e o calçamento de pedra que ficava sob o castelo na pintura do chão, que passou a aparecer acima da muralha e foi trocado por gramado (`cenarios/praia_de_troia/chao.png`, só no retângulo de colunas 266 a 493 e linhas 1896 a 2015). O arquivo `tocha.png` continua na pasta do cenário.
- **De ponta a ponta, com arredores (#301, pedido do John em 2026-12-26).** O John achou que o castelo "está parecendo uma muralha" e pediu castelo de um lado ao outro da tela, até a borda de baixo, com torres e telhados em volta. O corpo (as artes acima, com o mesmo nome e o mesmo tamanho) continua sendo o arco com o portão; em volta dele entram os **arredores**, uma peça por era: `troia_castelo_arredores.png` (608×110), `troia_castelo_era_2_arredores.png` (608×140) e `troia_castelo_era_3_arredores.png` (608×166). Cada peça tem a largura da tela (608 px de arte cobrem os 1080 da tela), os lados do castelo e 22 linhas abaixo do pé do portão (o soco de pedra com ameias e os degraus), com o retângulo do corpo vazio. `VistaDoMapa` desenha a peça num segundo sprite (`ArredoresDoCastelo`), no mesmo ponto e com o mesmo pixel do corpo, e sobe o corpo essas 22 linhas (`CenarioPintado.artes_dos_arredores_do_castelo` e `base_dos_arredores_do_castelo`). Era 1: muros baixos com torres quadradas, só pedra. Era 2: torres com telhado azul e estandartes. Era 3: conjuntos de torres com telhado azul, faixas douradas e flâmulas. A porta é uma só, a do corpo. Do corpo, mudaram só as 3 últimas linhas fora do portão (o contorno escuro da base, que agora continua em pedra). Limites: os arredores cobrem os cantos de baixo do campo (uma tropa mandada para lá fica atrás das torres); o toque no castelo continua sendo no corpo; numa tela mais larga que a de referência os arredores acabam antes da borda.
- **Pontos em aberto.** As tropas continuam nascendo e esperando no portão do jogo, que não mudou de lugar: fica acima da muralha, com gramado entre os dois. E a caixa de toque do castelo continua indo do portão do jogo até a base, então tocar nesse gramado abre o painel do castelo.
- **Histórico.** Até 2026-12-22 a arte tinha a muralha reta com escadas e a frente do portão: 274×116 na era 1, 344×192 na era 2 e 400×224 na era 3 (2026-12-21), com o miolo no contorno da era 1; antes, até 2026-12-21, valia a regra do molde, com as eras do tamanho da era 1. A arte da era 1 de antes foi gerada no PixelLab em 2026-12-08.
- **Origem dos arredores:** `C:/sistemas/arte-pixellab/troia-producao/marco2/castelo-ponta-a-ponta/` (PixelLab `inpaint_image`, 2026-12-26, 140 gerações). `preparar.py` põe a arte de cada era no meio de uma tela de 608 px e manda gerar os lados em duas metades de 344 px; `preparar_meio.py` manda refazer a faixa abaixo do portão numa chamada só; `montar.py` junta as metades; `finalizar.py` conserta os defeitos pequenos e faz o portão aberto; `para_o_jogo.py` separa o corpo e os arredores.
- **Origem:** `C:/sistemas/arte-pixellab/troia-producao/marco2/castelo-parabola/` (PixelLab `inpaint_image`, 2026-12-22). `preparar_parabola.py` fez os conceitos; `preparar_eras.py` monta as telas das eras 1 e 2, com as torres da era e o portão do conceito A no lugar; `era3_do_conceito.py` corta o conceito A, escolhido pelo John, na base do portão; `finalizar.py` conserta os defeitos pequenos, desenha o portão aberto e confere a regra; `chao/preparar_chao.py` troca o calçamento por gramado. A conferência está em `arte/referencias/castelo/`.

## `cenarios/<id da fase>/` (#255)

O cenário pintado de uma fase, numa pasta com o `id` dela. Hoje só a Praia de Troia: ver `cenarios/praia_de_troia/LEIAME.md` (de onde veio cada arquivo, o md5 e a importação). A mesma regra de importação, mais: a máscara da água guarda números, não cor, e a pintura do chão e a água não passam pelo `fix_alpha_border`.

## `provisoria/`

Ver `provisoria/LEIAME.md`.

## `torres/` (#264)

As três torres (1 = base, 2 e 3 = evoluções), geradas no PixelLab em 2026-12-13 (pedido do Arthur) com a prancha A01 do pacote "Troia Arte V3" e o castelo do jogo como referências: a pedra clara do castelo, escoras de madeira, panos azuis e, na última, faixa de bronze e flâmulas. Cada nível é mais alto e mais largo que o anterior, e a base do nível 1 cabe no disco do ponto de torre.

- **Pixel da torre.** A torre é desenhada com o pixel 1,6 vez maior que o das unidades (`DesenhoDeTorres.ESCALA_DA_TORRE`, pedido do John), que é quase o do castelo. A arte tem 76, 102 e 128 px de altura, um pixel de arte por pixel de textura: são 4,8, 6,4 e 8 u no jogo.
- `torres/torre_<nível>.png`: o corpo da torre.
- `torres/torre_<nível>_frente.png`: só o que fica na frente dos arqueiros do topo: o parapeito da frente (um V, porque a torre é vista de quina) e, no nível 1, o poste da frente.
- `torres/torres.json`: por nível, a largura, a altura, o meio da base (`base_x`) e os pés do arqueiro do meio (`pes_do_arqueiro`), em px a partir do canto de cima à esquerda.
- Os arqueiros do topo usam a folha `unidades/troia_arqueiro.png` (a de aço, a da linha), no tamanho das unidades. Não trocam para a de elite quando a tropa evolui.
- **De onde vêm.** Os candidatos, o roteiro que monta os três arquivos de cada nível (`montar_torres.py`, com a escolha e as medidas em `niveis.json`) e o registro das gerações ficam **fora do repositório**, em `C:/sistemas/arte-pixellab/troia-producao/torres/` na máquina do Arthur. O gerador não acerta o tamanho pedido: as alturas foram fechadas por roteiro, repetindo ou tirando linhas de alvenaria e de pano (`esticar.py`, `encurtar.py`), e o nível 1 perdeu três colunas para caber no disco.

Para trocar uma torre, basta gravar PNGs com os mesmos nomes e acertar as medidas no `torres.json`. A importação segue a mesma regra das unidades.

- **A catapulta (#275).** `torres/catapulta_<nível>.png` é a catapulta parada (com a pedra no copo) e `torres/catapulta_<nível>_solta.png`, a pose logo depois do lançamento, no mesmo quadro (mesmo tamanho e mesma âncora). Ela fica no alto da torre do mesmo nível, no pixel da torre, e a arte arremessa para a esquerda da tela (o jogo espelha quando o alvo está à direita). `torres/catapultas.json` traz, por nível, a largura, a altura, o meio dos pés da máquina (`base_x`, em px a partir da esquerda; os pés ficam na última linha) e o `assento` (quantos px abaixo dos pés do arqueiro da torre ficam os pés da máquina). Vêm de `C:/sistemas/arte-pixellab/troia-producao/marco2/catapulta/` (fora do repositório), montados pelo roteiro `preparar_para_o_jogo.py`. A era do castelo não muda o visual da catapulta (pedido #291).

## `painel/` (#300)

A arte do painel do castelo, pedida pelo John em 2026-12-18 (issue `Arte:` #300) e gerada no PixelLab no mesmo dia, pela sessão do PC do Arthur. A referência de direção é `arte/referencias/painel-do-castelo/referencia.png`; a arte é pixel art, no estilo das unidades, e não a pintura da referência.

- **Retratos** (128×128, fundo transparente): `retrato_troia_infantaria.png`, `retrato_troia_arqueiro.png`, `retrato_troia_arqueiro_elite.png` (o da última evolução do arqueiro, #302) e `retrato_troia_cavalaria.png`. Feitos a partir do desenho de frente de cada unidade do jogo, para a carta mostrar o mesmo soldado do campo. O da cavalaria foi refeito com o cavalo ao lado, porque o primeiro saía igual ao da infantaria.
- **Molduras** (para esticar por nove fatias): `moldura_do_painel.png` (256×256, borda dourada com grega e cantos em voluta, miolo transparente; margem de 48 px em cada lado, que é até onde vão as volutas dos cantos) e `moldura_da_carta.png` (164×218, borda dourada fina e miolo azul-ardósia; margem de 12 px). `moldura_da_carta_borda.png` é a mesma moldura só com a borda (o miolo transparente), para ir por cima do fundo da carta, que muda de cor com o saldo.
- **Ícones** (32×32, fundo transparente): dos atributos (`icone_vida`, `icone_ataque`, `icone_defesa`, `icone_velocidade`), das abas (`icone_treinar`, `icone_evoluir_castelo`, `icone_melhorias`), do cabeçalho (`icone_castelo`), os emblemas das linhas (`icone_emblema_infantaria`, `_arqueiro`, `_cavalaria`) e os de apoio (`icone_comida`, `icone_ouro`, `icone_favor`, `icone_cadeado`, `icone_fechar`, `icone_mais`, `icone_tropa`, `icone_alcance`, `icone_tempo`). Há seis alternativas do mesmo conjunto: `icone_ataque_espadas`, `icone_defesa_hoplita`, `icone_treinar_elmo_de_frente`, `icone_castelo_com_torres`, `icone_melhorias_bigorna` e `icone_castelo_brasao`.
- **No jogo** (ligada em 18/12/2026, sem mudar a arrumação do painel; a tela tem 1080 de largura):
  - o retrato é a imagem da carta, no tamanho da arte (1 vez), centrado: aparece o meio dele, na altura que a carta dá à imagem;
  - a moldura do painel fica do lado de fora dele, na margem da tela, em 1 vez (fatia de 48 px, para a voluta do canto não se repetir na borda);
  - a moldura da carta **não** entrou: a borda da carta é a do tema, que muda de cor com o nível da evolução (bronze, prata e ouro, #273), e a moldura a cobriria;
  - os emblemas das linhas (1 vez, no círculo da cor do tipo) e o castelo do cabeçalho (2 vezes) vêm do `IconeDaCarta`, que desenha a arte de cada forma **sempre em múltiplo inteiro** e só quando ela cabe sem reduzir;
  - em 19/12/2026, a pedido do John, entraram também, em 1 vez (32 px): os ícones dos status na carta e no resumo (o lugar passou de 24 para 32 px), a comida ao lado do custo da carta e os ícones das abas (`icone_treinar` e `icone_evoluir_castelo`); e o X do cabeçalho, `icone_fechar`, em 2 vezes (64 px), sem a letra;
  - **ainda desenhado por código:** o "i" da dica, que não tem arte. Os outros ícones do conjunto (ouro, favor, cadeado, mais, tropa, alcance, tempo, melhorias e as alternativas) ainda não têm lugar no painel.
  - A conferência das peças juntas, fora do jogo, está em `arte/referencias/painel-do-castelo/maquete-da-arte.png`.
- **A carne da Comida (#303).** `icone_comida.png` era um feixe de trigo; em 21/12/2026, a pedido do John, virou um bife com osso (referência: o emoji 🥩), gerado no PixelLab com os ícones do ouro, da vida e da defesa como referência de estilo. Substitui a carne provisória que o agente dele tinha desenhado no mesmo dia. Os outros 15 candidatos ficam fora do repositório, em `marco2/painel/candidatos/carne/`. Em 22/12/2026 o John preferiu a carne desenhada por código pelo agente dele (bife com osso, 32×32), que voltou para `icone_comida.png`; o bife do PixelLab fica fora do jogo, na história do arquivo (commit e317cc7).
- **Os nomes são o contrato com a tela:** `testes/arte/test_arte_do_painel.gd` fixa os nomes, as medidas e a importação; `testes/telas/partida/test_arte_no_painel_do_castelo.gd`, a ligação com o painel.
- **De onde vêm.** Os candidatos (os quatro retratos da cavalaria, os 64 ícones do lote e as molduras como vieram), os roteiros `montar_painel.py` e `maquete.py` e o registro das gerações ficam **fora do repositório**, em `C:/sistemas/arte-pixellab/troia-producao/marco2/painel/` na máquina do Arthur. A importação segue a mesma regra das unidades.

## `sons/` (pedido do John em 26/12/2026, #284)

A música da batalha (`musica_da_batalha.ogg`, 56 s, emenda o fim no começo) e os efeitos (`.wav`, mono, 32 kHz), feitos por programação em `arte/sons/gerar_sons.py` (na raiz do repositório). Coração, sino, porta, pancada, explosão e flecha do arqueiro são gravações escolhidas pelo John em 27/12/2026, do mesmo pacote dos golpes. Os golpes (`golpe_*.wav`) misturam gravações de lâminas e de metal que vieram de fora (27/12/2026, pedido do John: "parece panelas sendo batidas"): ficam em `arte/sons/gravacoes/`, são CC0 (domínio público, sem crédito obrigatório) e vieram do pacote npm `game-sound-effects` 0.2.6. As outras exceções são `sim_senhor.wav` e `grito_de_guerra.wav`: a voz do John, gravada e enviada por ele em 27/12/2026 e usada no Heitor, só cortada e com o volume acertado; e as vozes das tropas (`voz_*.wav`), do jogo 0 A.D., © Wildfire Games, **CC BY-SA 3.0: o crédito no menu de pausa é obrigatório** (`arte/sons/gravacoes/0ad/LICENCA.md`). Para trocar um som, grave outro com o mesmo nome; o volume e o intervalo de cada um ficam em `telas/partida/sons_da_partida.gd`. Som vindo de biblioteca: anote aqui de onde veio e a licença.

## `projeteis/` (#264)

Desenhados por roteiro em 2026-12-13 (`C:/sistemas/arte-pixellab/troia-producao/tiros/gerar_tiros.py`, fora do repositório), sem gerador:

- `projeteis/flecha.png`, `flecha_da_torre.png` e `flecha_do_inimigo.png`: a flecha de cada origem, 28×6, com a ponta para a direita. Penas azuis (arqueiro de Troia), penas azuis com risca clara e ponta dourada (torre), penas vermelhas (arqueiro da Grécia).
- `projeteis/impacto.png`: o clarão da chegada da flecha, uma tira de 5 quadros de 16×16.
