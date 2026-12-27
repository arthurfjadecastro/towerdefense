class_name PainelDoCastelo
extends PanelContainer
## O painel do castelo (GDD §5.1 e §13; #203). Arrumação no estilo da referência desde 19/12/2026, pedido do
## John (#284; `arte/referencias/painel-do-castelo/`): o cabeçalho com o castelo, o título e o X; as abas
## Treinar Unidades e Evoluir Castelo; na aba das tropas, "Unidades Disponíveis" com as cartas (imagem, quatro
## atributos, custo e multiplicador; escolhe-se pelo toque), "Composição da Tropa" com o contador e os 10 lugares
## (`LugaresDaMontagem`), o resumo da tropa, a dica e Limpar, Repetir e Confirmar Tropa (antes "Treinar
## tropa"). O visual final (retratos, moldura, ícones) é o pedido de arte #300.
## A aba Evoluir Castelo (`Aba.EVOLUCOES`, #272) mostra as eras do castelo (`AbaDasEras`). Os presets saíram
## do painel no Marco 1 (#203, decisão do pedido #221); o núcleo ainda os tem.
## Guarda a `Composicao` que o jogador monta e não conhece a partida: recebe o saldo e a última tropa
## de quem o usa e avisa o que o jogador quer por sinais.
## Só o Treinar tropa compra: Repetir carrega a montagem, mesmo sem recurso para ela (o Treinar tropa
## fica desligado e vermelho). A montagem só some quando a tela manda (`limpar_montagem`), depois que a
## partida aceitou a compra.
## Cada carta tem um multiplicador (#280, GDD §7.2): os botões − e + escolhem de 1 a 10, e um toque na
## carta põe até essa quantidade de unidades. Ele fica salvo enquanto o painel existir (a partida).
## Todo botão, carta e lugar tem altura fixa, para o painel não mudar de tamanho enquanto se joga.

## `origem` diz de onde veio a montagem que vai ser comprada (para o registro da partida).
signal comprar(unidades: Array[FichaUnidade], origem: Origem)
## O jogador tocou em Repetir: quem conhece a última tropa a entrega em `carregar_a_ultima`.
signal repetir
signal fechar
## O jogador confirmou a evolução do castelo para a era seguinte (#272).
signal evoluir_era
## O jogador tocou na tecnologia que aumenta o teto de tropas (GDD §6.6).
signal ampliar_teto
## O jogador confirmou, na janela da evolução, a evolução da linha da carta `indice` (#273).
signal evoluir_tropa(indice: int)

enum Aba { TROPAS, EVOLUCOES }
## De onde veio a montagem: montada à mão, ou a última tropa que Repetir carregou, sem mudança.
enum Origem { MONTAGEM, ULTIMA_TROPA }

## A arte do painel (pedido do John, #300; registro em `res://arte/LEIAME.md`, seção `painel/`). Entra sem
## mudar a arrumação: o retrato no lugar da imagem da carta, no tamanho da arte, e a moldura do painel do
## lado de fora, na margem entre o painel e a borda da tela. A borda da carta continua a do tema: é ela que
## mostra o nível da evolução (bronze, prata e ouro, #273), e a moldura da arte a cobriria.
const PASTA_DA_ARTE := "res://arte/painel/"
const RETRATOS := {
	FichaUnidade.Linha.INFANTARIA: "retrato_troia_infantaria.png",
	FichaUnidade.Linha.ARQUEIRO: "retrato_troia_arqueiro.png",
	FichaUnidade.Linha.CAVALARIA: "retrato_troia_cavalaria.png",
}
## Os retratos da última evolução (#302, pedido do John): a linha que tem um aqui troca para ele quando a
## ficha chega a `FolhasDasUnidades.NIVEL_DE_ELITE`. O arqueiro começa de aço e vira o de bronze.
const RETRATOS_DE_ELITE := {
	FichaUnidade.Linha.ARQUEIRO: "retrato_troia_arqueiro_elite.png",
}
const MOLDURA_DO_PAINEL := "moldura_do_painel.png"
## A largura da borda dourada da moldura do painel, em px da arte. Os cantos (as volutas, com a cauda) vão
## até o px 47: a fatia de 48 deixa só a grega no trecho que se repete.
const BORDA_DA_MOLDURA := 18
const FATIA_DA_MOLDURA := 48
const TAMANHO_DO_NOME_DA_CARTA := 32
const TAMANHO_DO_DETALHE_DA_CARTA := 28
## Os números dos quatro status da carta (#276; a velocidade desde 19/12/2026), cada um com o seu ícone.
const TAMANHO_DOS_STATUS_DA_CARTA := 28
## A carta da tropa (#276, GDD §7.2), em pé desde a arrumação de 19/12/2026: a faixa do alto na cor do
## tipo, com o emblema e o nome; o retrato inteiro; o custo; o multiplicador; os quatro status embaixo de tudo
## (pedido do John, 20/12/2026).
const ALTURA_DA_FAIXA_DA_CARTA := 46
const TAMANHO_DO_EMBLEMA := 38
## Mudou em 20/12/2026, pedido do John: de 80 para 128, o retrato inteiro (128 px, em tamanho real).
const TAMANHO_DA_IMAGEM_DA_CARTA := 128
## À esquerda do retrato, quem a tropa vence e de quem ela perde (GDD §7.5, pedido do John em 26/12/2026): a palavra e o
## emblema do tipo, um par em cima do outro, no espaço livre ao lado da imagem.
const TEXTO_DE_VENCER := "Vence"
const TEXTO_DE_PERDER := "Perde"
const TAMANHO_DO_TEXTO_DA_VANTAGEM := 24
const LADO_DO_EMBLEMA_DA_VANTAGEM := 34
const COR_DE_VENCER := Color(0.55, 0.9, 0.45)
const COR_DE_PERDER := Color(1.0, 0.5, 0.44)
## Pixels da arte em volta da figura, no recorte da imagem da carta.
const FOLGA_DA_IMAGEM := 2
## Mudou em 19/12/2026, pedido do John (#300): de 24 para 32, o tamanho da arte dos ícones, que entra uma
## vez, sem reduzir (com 24 ficava o desenho por código). Vale para a carta, o resumo, a comida e o "i".
const TAMANHO_DO_ICONE_DO_STATUS := 32
const MARGEM_DE_DENTRO_DA_CARTA := 8
## O multiplicador da carta (#280): os botões − e + com o número entre eles, embaixo do custo. Pelo menos 64 x 56 de área
## de toque, para o dedo (revisão do #280); o número ocupa uma largura fixa, para a carta não mudar de jeito
## entre ×1 e ×10.
const MULTIPLICADOR_MINIMO := 1
## Onde ele começa em cada partida, nas três cartas (pedido do John em 26/12/2026; antes 1).
const MULTIPLICADOR_INICIAL := 5
const ALTURA_DO_BOTAO_DO_MULTIPLICADOR := 56
const LARGURA_DO_BOTAO_DO_MULTIPLICADOR := 64
const LARGURA_DO_NUMERO_DO_MULTIPLICADOR := 70
const TAMANHO_DO_TEXTO_DO_MULTIPLICADOR := 30
const MARGEM_DE_DENTRO_DO_MULTIPLICADOR := 4
const TEXTO_DO_MENOS := "\u2212"
const TEXTO_DO_MAIS := "+"
## A cor de cada tipo (GDD §7.4): infantaria laranja, arqueiros verde, cavalaria vermelho.
const CORES_DOS_TIPOS := {
	FichaUnidade.Linha.INFANTARIA: Color(0.85, 0.47, 0.12),
	FichaUnidade.Linha.ARQUEIRO: Color(0.24, 0.55, 0.22),
	FichaUnidade.Linha.CAVALARIA: Color(0.72, 0.16, 0.14),
}
## O emblema de cada tipo, desenhado (provisório): escudo, arco e ferradura.
const EMBLEMAS := {
	FichaUnidade.Linha.INFANTARIA: IconeDaCarta.Forma.ESCUDO,
	FichaUnidade.Linha.ARQUEIRO: IconeDaCarta.Forma.ARCO,
	FichaUnidade.Linha.CAVALARIA: IconeDaCarta.Forma.FERRADURA,
}
const FORMAS_DOS_STATUS := [IconeDaCarta.Forma.CORACAO, IconeDaCarta.Forma.ESPADA, IconeDaCarta.Forma.DEFESA,
		IconeDaCarta.Forma.VELOCIDADE]
const NOMES_DOS_STATUS := ["Vida", "Ataque", "Defesa", "Velocidade"]
const TAMANHO_DO_BOTAO := 28
## A segunda linha do Treinar tropa (destino, motivo ou aviso) é menor que a primeira, mas nunca
## abaixo de 26.
const TAMANHO_DO_DESTINO_DO_COMPRAR := 26
const MARGEM_DO_TEXTO_DO_COMPRAR := 8
## O Treinar tropa é o botão que mais pede texto: leva mais da faixa de ações que Limpar e Repetir (peso 1).
const PESO_DO_COMPRAR := 2.5
## Mudou em 19/12/2026, pedido do John (arrumação): antes "Treinar tropa".
const TEXTO_DO_COMPRAR := "Confirmar Tropa"
const MOTIVO_DE_NENHUMA := "Escolha %d unidades"
## Com o resto do mínimo: "Escolha mais 1 unidade".
const MOTIVO_DE_FALTAR := "Escolha mais %s"
const MOTIVO_DO_SALDO := "Falta Comida"
## O teto de tropas (GDD §6.6): sem lugar para uma tropa, ou com menos lugares que a montagem.
const MOTIVO_DO_TETO := "Limite de tropas atingido"
## Com ampliação à venda, o botão vira o atalho para ela (pedido do John em 27/12/2026: a jogadora não percebeu que
## o limite podia ser comprado).
const ACAO_DO_ATALHO := "Aumentar o limite de tropas"
const DETALHE_DO_ATALHO := "Limite de %d atingido: compre o de %d"
const DETALHE_DO_ATALHO_COM_VAGA := "Só há lugar para %d: compre o limite de %d"
const MOTIVO_DAS_VAGAS := "Só há lugar para mais %d"
## Sobra lugar, mas menos que o mínimo de uma tropa.
const MOTIVO_DO_MINIMO := "Só há lugar para %d (mínimo %d)"
const TEXTO_DAS_TROPAS_EM_CAMPO := "Tropas em campo %d/%d"
## A segunda linha do Treinar tropa quando dá para comprar: para onde a tropa vai (GDD §5.1). Toda
## tropa comprada nasce no portão e espera ali a ordem do jogador (#233, #252).
const DESTINO_DA_TROPA := "A tropa espera no portão"
## Os textos das abas. Mudou em 19/12/2026, pedido do John (arrumação): antes "Tropas" e "Eras e
## Tecnologias" (#272; antes ainda "Evoluções"). "Melhorias", da referência, fica fora do MVP.
const TEXTO_DA_ABA_DAS_TROPAS := "Treinar Unidades"
const TEXTO_DA_ABA_DAS_ERAS := "Evoluir Castelo"
## Mudou em 19/12/2026, pedido do John (arrumação): as abas com 80 de altura (antes 120, como os botões).
const ALTURA_DA_ABA := 80
## O cabeçalho (arrumação de 19/12/2026): o castelo, o título, o subtítulo e o X no lugar do Fechar.
const TITULO_DO_PAINEL := "Castelo"
const SUBTITULO_DO_PAINEL := "Recrute unidades e forme sua tropa."
## O X é a arte `icone_fechar.png` (#300) no dobro (64 px), sem letra; sem a arte, a letra "X".
const TEXTO_DO_FECHAR := "X"
const ARTE_DO_FECHAR := "icone_fechar.png"
const LADO_DA_ARTE_DO_FECHAR := 64
## Os ícones das abas (#300), em tamanho real, à esquerda do texto.
const ARTES_DAS_ABAS := ["icone_treinar.png", "icone_evoluir_castelo.png"]
const LADO_DO_FECHAR := 88
const TAMANHO_DO_TITULO := 36
const TAMANHO_DO_SUBTITULO := 26
const TAMANHO_DO_ICONE_DO_CASTELO := 64
## Os títulos das seções, o contador, o resumo e a dica.
const TITULO_DAS_UNIDADES := "Unidades Disponíveis"
const TITULO_DA_COMPOSICAO := "Composição da Tropa"
const TITULO_DO_RESUMO := "Resumo da Tropa"
const TEXTO_DA_DICA := "Selecione de %d a %d unidades para formar a tropa."
const TAMANHO_DO_TITULO_DA_SECAO := 26
const TAMANHO_DO_RESUMO := 28
const TAMANHO_DA_DICA := 26
const COR_DO_TITULO := Color(0.93, 0.82, 0.55)
const COR_DA_DICA := Color(0.85, 0.82, 0.76)
## O resumo de uma montagem vazia.
const SEM_VALOR := "-"
## O Limpar aceso, vermelho escuro como na referência; desligado, o do tema.
const COR_DO_LIMPAR := Color(0.5, 0.14, 0.12)
const COR_DO_LIMPAR_COM_HOVER := Color(0.56, 0.17, 0.14)
const COR_DO_LIMPAR_PRESSIONADO := Color(0.42, 0.11, 0.09)
const ALTURA_DO_BOTAO := 120
## A comida à direita do Treinar, que mostra o preço em Comida (pedido do John em 21/12/2026).
const LADO_DA_COMIDA := 36
## Mudou em 16/12/2026, pedido do John (#276): de 176 para 200, com a imagem e os ícones.
## Mudou em 16/12/2026, revisão do #280: de 200 para 224, para os botões − e + de 64 x 56 caberem sem cobrir
## o centro da carta.
## Mudou em 19/12/2026, pedido do John (arrumação): de 224 para 336, a carta em pé com a imagem, os quatro
## status, o custo, o multiplicador e o Selecionar, um embaixo do outro.
## Mudou em 20/12/2026, pedido do John: de 336 para 380, sem o Selecionar, com o retrato inteiro e os status
## embaixo; o espaço veio dos lugares da composição, mais baixos.
const ALTURA_DA_CARTA := 380
const MARGEM := 6
## Mudou em 19/12/2026, pedido do John (arrumação): de 6 para 4, para o painel com mais faixas caber
## embaixo da barra do topo.
const SEPARACAO := 4
const FUNDO_ALFA := 0.9
## GDD §5.1: a carta sem saldo fica vermelha; a carta de uma tropa cheia fica só desligada, no tom
## normal apagado (cheia não é falta de saldo).
const COR_DA_CARTA_SEM_SALDO := Color(0.42, 0.12, 0.1)
## O preço da seta de evolução sem Ouro (#273, GDD §7.7).
const COR_DO_PRECO_SEM_OURO := Color(1.0, 0.42, 0.36)
const ESCURECER_A_CARTA_CHEIA := 0.35
const OPACIDADE_DA_CARTA_CHEIA := 0.6
const COR_DO_TEXTO_DA_CARTA := Color(0.97, 0.94, 0.9)
## A aba selecionada: o dourado da borda dos botões, cheio, com a letra escura.
const COR_DA_ABA_EM_DESTAQUE := Color(0.78, 0.6, 0.25)
const COR_DO_TEXTO_DA_ABA_EM_DESTAQUE := Color(0.12, 0.1, 0.08)
## O Treinar tropa aceso (#234): azul, longe em matiz do dourado da aba e das cores dos lugares ocupados.
## O foco fica como o normal. Hover é um pouco mais claro e pressionado um pouco mais escuro que o azul
## base, e os três mantêm contraste de pelo menos 4,5:1 com a letra branca (o teste confere).
const COR_DO_COMPRAR_ACESO := Color(0.16, 0.42, 0.78)
const COR_DO_COMPRAR_ACESO_COM_HOVER := Color(0.19, 0.45, 0.81)
const COR_DO_COMPRAR_ACESO_PRESSIONADO := Color(0.12, 0.34, 0.68)
## Branco puro: a letra clara do painel dá 4,61:1 no azul normal, mas cai abaixo de 4,5:1 no hover.
const COR_DO_TEXTO_DO_COMPRAR_ACESO := Color.WHITE

var _cartas: Array[FichaUnidade] = []
var _botoes_das_cartas: Array[Button] = []
## Por carta (#280): o multiplicador (de 1 a `Composicao.MAXIMO_DE_UNIDADES`) e os nós dele. Só a
## carta nova de uma tela nova volta para `MULTIPLICADOR_INICIAL`; `trocar_cartas` e a montagem não mexem nele.
var _multiplicadores: Array[int] = []
var _botoes_do_menos: Array[Button] = []
var _botoes_do_mais: Array[Button] = []
var _rotulos_do_multiplicador: Array[Label] = []
var _contador: Label
## Vida, ataque, defesa e velocidade do resumo da tropa.
var _rotulos_do_resumo: Array[Label] = []
## Por carta: os rótulos que mudam com a ficha (o custo e os três status) e a evolução (#273).
var _rotulos_das_cartas: Array = []
## O nome na faixa de cada carta: muda com a evolução (Infantaria Pesada…).
var _nomes_das_cartas: Array[Label] = []
## A faixa de cada carta: todas da mesma altura, de uma linha ou, com um nome longo, de duas.
var _paineis_das_faixas: Array[PanelContainer] = []
## Por carta (#276): a faixa do tipo e a imagem da unidade.
var _faixas_das_cartas: Array[StyleBoxFlat] = []
var _imagens_das_cartas: Array[TextureRect] = []
## A arte das unidades, para a imagem da carta (#276); nula (os testes do painel sozinho): sem imagem.
var folhas: FolhasDasUnidades
## A moldura dourada do painel (#300) e o nó que a desenha, em volta dele; nulos sem a arte.
var _estilo_da_moldura: StyleBoxTexture
var _no_da_moldura: Node2D
var _evolucoes_das_cartas: Array[EvolucaoDaCarta] = []
var _janela: JanelaDaEvolucao
## A carta cuja evolução a janela mostra.
var _carta_da_janela := -1
## Por carta: por que mais uma unidade não entra (vazio se entra) e os dois estilos de carta desligada.
var _motivos_das_cartas: Array[StringName] = []
var _estilos_sem_saldo: Array[StyleBox] = []
var _estilos_cheios: Array[StyleBox] = []
var _composicao := Composicao.new()
## Muda num lugar só (`_mexeu_na_montagem`): Repetir a põe em `ULTIMA_TROPA`; qualquer mexida à mão
## (carta, lugar, Limpar), em `MONTAGEM`.
var _origem := Origem.MONTAGEM
var _saldo := 0
var _tem_ultima := false
var _custo_da_ultima := 0
## As unidades vivas em campo e o teto delas (0: sem teto).
var _em_campo := 0
var _teto := 0
## O teto que a próxima ampliação dá e a era dela; 0: não há mais.
var _proximo_teto := 0
var _era_do_proximo_teto := 0
## No toque de agora no botão de confirmar: 1, ele era o atalho do teto; 0, não era; -1, sem toque.
var _atalho_no_toque := -1
var _rotulo_das_tropas_em_campo: Label
var _aba := Aba.TROPAS
var _botoes_das_abas: Array[Button] = []
var _estilo_em_destaque: StyleBox
## Estilos do Treinar tropa aceso por estado (normal, hover, pressed, focus), feitos uma vez.
var _estilos_do_comprar_aceso := {}
var _conteudo_das_tropas: VBoxContainer
var _conteudo_das_evolucoes: VBoxContainer
## A aba das eras (#272), dentro de `_conteudo_das_evolucoes`; quem conhece a partida a reabastece.
var eras: AbaDasEras
var _lugares: LugaresDaMontagem
var _botao_limpar: Button
var _botao_repetir: Button
var _botao_comprar: Button
var _acao_do_comprar: Label
var _comida_do_comprar: TextureRect
var _destino_do_comprar: Label
## Se o Treinar tropa está com o fundo de destaque (ligado).
var _comprar_em_destaque := false
## Se o Treinar tropa está vermelho: falta recurso (Comida) para a montagem.
var _comprar_sem_saldo := false
## O estilo vermelho do Treinar tropa desligado por falta de recurso, feito uma vez.
var _estilo_do_comprar_sem_saldo: StyleBox
## Texto que toma a segunda linha do Treinar tropa (com a montagem vazia, logo depois da compra) até a
## próxima ação no painel: a tropa que espera no portão.
var _aviso := ""
## Só refaz os textos e os estados quando algo que eles mostram mudou.
var _sujo := true


## Cria os nós, com uma carta por ficha, na ordem. Os nomes únicos (`%Carta0`, `%BotaoComprarTropa`
## etc.) valem no dono (a tela) ou, sem dono, no próprio painel. Chamar já dentro da árvore.
func montar(cartas: Array[FichaUnidade], dono: Node = null) -> void:
	_cartas = cartas
	var raiz := dono if dono != null else self
	name = "PainelDoCastelo"
	unique_name_in_owner = true
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	visibility_changed.connect(_ao_mudar_a_visibilidade)
	# A margem de dentro é a do MarginContainer.
	PecasDePainel.fundo_translucido(self, FUNDO_ALFA, true)
	_montar_a_moldura()
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", SEPARACAO)
	PecasDePainel.margem(MARGEM, self).add_child(coluna)
	# De cima para baixo: o cabeçalho e as abas; na aba das tropas, as cartas, a composição, o resumo, a
	# dica e as ações; a aba das eras.
	_montar_o_cabecalho(coluna, raiz)
	_montar_o_topo(coluna, raiz)
	_conteudo_das_tropas = _conteudo("ConteudoTropas", coluna, raiz)
	var faixa_das_unidades := _faixa(_conteudo_das_tropas)
	_titulo_da_secao("TituloDasUnidades", TITULO_DAS_UNIDADES, faixa_das_unidades, raiz)
	_rotulo_das_tropas_em_campo = PecasDePainel.rotulo("TropasEmCampo", TAMANHO_DO_TITULO_DA_SECAO, faixa_das_unidades, raiz)
	_montar_as_cartas(_conteudo_das_tropas, raiz)
	_montar_o_titulo_da_composicao(_conteudo_das_tropas, raiz)
	_lugares = LugaresDaMontagem.new()
	_conteudo_das_tropas.add_child(_lugares)
	_lugares.montar(raiz)
	_lugares.tocado.connect(_ao_tocar_no_lugar)
	_montar_o_resumo(_conteudo_das_tropas, raiz)
	_montar_as_acoes(_conteudo_das_tropas, raiz)
	_conteudo_das_evolucoes = _conteudo("ConteudoEvolucoes", coluna, raiz)
	_montar_as_evolucoes(_conteudo_das_evolucoes, raiz)
	# Por cima de tudo (filha do painel, depois da coluna): a janela da evolução de tropa.
	_janela = JanelaDaEvolucao.new()
	add_child(_janela)
	_janela.montar(raiz)
	_janela.confirmada.connect(func() -> void: evoluir_tropa.emit(_carta_da_janela))
	if dono != null:
		owner = dono
	mostrar_aba(Aba.TROPAS)
	_atualizar_tudo()


## Chamado a cada quadro pela tela.
func atualizar(saldo_de_comida: int, tem_ultima: bool, custo_da_ultima: int, em_campo := 0, teto := 0,
		proximo_teto := 0, era_do_proximo := 0) -> void:
	if (saldo_de_comida != _saldo or tem_ultima != _tem_ultima or custo_da_ultima != _custo_da_ultima
			or em_campo != _em_campo or teto != _teto or proximo_teto != _proximo_teto):
		_proximo_teto = proximo_teto
		_era_do_proximo_teto = era_do_proximo
		_em_campo = em_campo
		_teto = teto
		_saldo = saldo_de_comida
		_tem_ultima = tem_ultima
		_custo_da_ultima = custo_da_ultima
		_sujo = true
	_atualizar_tudo()


## Não cabe mais uma tropa e há um limite maior à venda: o botão de confirmar leva até ele.
func _atalho_do_teto() -> bool:
	return _proximo_teto > 0 and _vagas_no_teto() < Composicao.MINIMO_DE_UNIDADES


## Quantas unidades ainda cabem em campo.
func _vagas_no_teto() -> int:
	return maxi(_teto - _em_campo, 0) if _teto > 0 else TetoDeTropas.SEM_LIMITE


func composicao() -> Composicao:
	return _composicao


## As fichas das cartas, na ordem (as atuais, depois de `trocar_cartas`).
func cartas() -> Array[FichaUnidade]:
	return _cartas


## Troca as fichas das cartas (#273: a ficha evoluída da linha, na mesma ordem) e as da montagem, pela
## linha: os números das cartas e o custo passam aos da ficha nova.
func trocar_cartas(fichas: Array[FichaUnidade]) -> void:
	_cartas = fichas
	for i in _cartas.size():
		_escrever_a_carta(i)
	_composicao.trocar_fichas(func(velha: FichaUnidade) -> FichaUnidade:
		for ficha in _cartas:
			if ficha.linha == velha.linha:
				return ficha
		return velha)
	_sujo = true
	_atualizar_tudo()


## A seta, a divisa e a borda da carta `indice` (#273). `custo` < 0 ou `proxima` nula: não há próxima.
func mostrar_evolucao_da_carta(indice: int, nivel: int, custo: int, recusa: StringName, proxima: FichaUnidade) -> void:
	_evolucoes_das_cartas[indice].mostrar(nivel, custo, recusa, proxima)


## Só para os testes: a tela não usa. A cor da borda da carta agora.
func cor_da_borda_da_carta(indice: int) -> Color:
	return _evolucoes_das_cartas[indice].cor_da_borda()


func _abrir_a_janela(indice: int) -> void:
	var evolucao := _evolucoes_das_cartas[indice]
	_carta_da_janela = indice
	_janela.abrir(_cartas[indice], evolucao.proxima, evolucao.custo)


func aba() -> Aba:
	return _aba


## Troca a aba. A montagem fica como está; nada é comprado. As duas abas têm a mesma altura.
func mostrar_aba(qual: Aba) -> void:
	_conteudo_das_evolucoes.custom_minimum_size.y = _conteudo_das_tropas.get_combined_minimum_size().y
	_aba = qual
	if _janela != null:
		_janela.hide()
	_conteudo_das_tropas.visible = qual == Aba.TROPAS
	_conteudo_das_evolucoes.visible = qual == Aba.EVOLUCOES
	for i in _botoes_das_abas.size():
		_destacar(_botoes_das_abas[i], i == qual)


## A tela chama depois de uma compra aceita que deixou a tropa esperando no portão. Com a montagem
## vazia, o texto vai na segunda linha do Treinar tropa e sai na próxima ação no painel (carta, lugar,
## Repetir, Limpar) ou ao fechá-lo. Os lugares continuam à vista.
func mostrar_aviso(texto: String) -> void:
	_aviso = texto
	_sujo = true
	_atualizar_tudo()


## Repetir (#203): põe a última tropa na montagem, sem comprar; a compra é pelo Treinar tropa. Carrega
## sempre, mesmo sem recurso para ela (GDD v0.11, §7.2; #280): sem recurso, o Treinar tropa fica
## desligado e vermelho.
func carregar_a_ultima(unidades: Array[FichaUnidade]) -> void:
	if _composicao.carregar(unidades):
		_mexeu_na_montagem(Origem.ULTIMA_TROPA)


## O Limpar, e a tela depois de uma compra aceita.
func limpar_montagem() -> void:
	_composicao.limpar()
	_mexeu_na_montagem()


## Fechar o painel tira o aviso e volta para a aba Tropas.
func _ao_mudar_a_visibilidade() -> void:
	if visible:
		return
	_janela.hide()
	if _aba != Aba.TROPAS:
		mostrar_aba(Aba.TROPAS)
	if not _aviso.is_empty():
		_aviso = ""
		_sujo = true
		_atualizar_tudo()


## Põe até `multiplicador_da_carta(indice)` unidades: as que couberem (lugares livres e saldo, pela regra do
## núcleo, `Composicao.cabe`). Se nem uma cabe, nada muda.
func _ao_tocar_na_carta(indice: int) -> void:
	var ficha := _cartas[indice]
	var entrou := false
	# `pressed.emit()` passa por cima de botão desligado: a regra é conferida aqui também.
	for _i in _multiplicadores[indice]:
		if not _composicao.cabe(ficha, _saldo, _vagas_no_teto()):
			break
		_composicao.adicionar(ficha)
		entrou = true
	if entrou:
		_mexeu_na_montagem()


## O multiplicador da carta `indice` (1 a 10): quantas unidades um toque na carta põe.
func multiplicador_da_carta(indice: int) -> int:
	return _multiplicadores[indice]


func _ao_mudar_o_multiplicador(indice: int, passo: int) -> void:
	_multiplicadores[indice] = clampi(_multiplicadores[indice] + passo, MULTIPLICADOR_MINIMO,
			Composicao.MAXIMO_DE_UNIDADES)
	_mostrar_o_multiplicador(indice)


func _mostrar_o_multiplicador(indice: int) -> void:
	var valor := _multiplicadores[indice]
	PecasDePainel.atribuir(_rotulos_do_multiplicador[indice], "×%d" % valor)
	_botoes_do_menos[indice].disabled = valor <= MULTIPLICADOR_MINIMO
	_botoes_do_mais[indice].disabled = valor >= Composicao.MAXIMO_DE_UNIDADES


## Tocar num lugar ocupado tira aquela unidade; num vazio, nada.
func _ao_tocar_no_lugar(indice: int) -> void:
	if _composicao.remover(indice):
		_mexeu_na_montagem()


## A montagem mudou: o único lugar que muda a origem. À mão (carta, lugar, Limpar) ela deixa de ser
## a última tropa como Repetir a carregou. Toda mudança tira o aviso.
func _mexeu_na_montagem(origem := Origem.MONTAGEM) -> void:
	_origem = origem
	_aviso = ""
	_sujo = true
	_atualizar_tudo()


## O dedo desceu no botão: guarda se ele era o atalho. As vagas mudam com a luta e ele pode trocar no meio do toque.
func _ao_descer_no_comprar() -> void:
	_atalho_no_toque = int(_atalho_do_teto())


func _ao_tocar_em_comprar() -> void:
	var trocou := _atalho_no_toque >= 0 and _atalho_no_toque != int(_atalho_do_teto())
	_atalho_no_toque = -1
	if trocou:
		return
	if _atalho_do_teto():
		mostrar_aba(Aba.EVOLUCOES)
		eras.escolher(AbaDasEras.TECNOLOGIA, _era_do_proximo_teto)
		return
	if _pode_comprar():
		comprar.emit(_composicao.unidades, _origem)


func _ao_tocar_em_repetir() -> void:
	if _pode_repetir():
		repetir.emit()


func _pode_comprar() -> bool:
	return (_composicao.quantidade() <= _vagas_no_teto()
			and Composicao.cabe_no_saldo(_composicao.unidades, _saldo))


## O Repetir não olha o saldo: liga sempre que existe última tropa (GDD v0.11, §7.2).
func _pode_repetir() -> bool:
	return _tem_ultima


func _atualizar_tudo() -> void:
	if _botao_comprar == null or not _sujo:
		return
	_sujo = false
	for i in _botoes_das_cartas.size():
		_atualizar_a_carta(i)
	_lugares.mostrar(_composicao.vagas())
	PecasDePainel.atribuir(_contador, "%d / %d unidades" % [_composicao.quantidade(), Composicao.MAXIMO_DE_UNIDADES])
	_atualizar_as_tropas_em_campo()
	_atualizar_o_resumo()
	_atualizar_o_comprar()
	_botao_limpar.disabled = _composicao.quantidade() == 0
	PecasDePainel.atribuir(_botao_repetir, "Repetir (%d)" % _custo_da_ultima if _tem_ultima else "Repetir")
	_botao_repetir.disabled = not _pode_repetir()


## As tropas em campo e o teto, como na barra do topo: em vermelho com o teto atingido; sem teto, some.
func _atualizar_as_tropas_em_campo() -> void:
	_rotulo_das_tropas_em_campo.visible = _teto > 0
	PecasDePainel.atribuir(_rotulo_das_tropas_em_campo, TEXTO_DAS_TROPAS_EM_CAMPO % [_em_campo, _teto])
	_rotulo_das_tropas_em_campo.add_theme_color_override("font_color",
			BarraDoTopo.COR_DO_LIMITE if _vagas_no_teto() == 0 else COR_DO_TEXTO_DA_CARTA)


## Primeira linha: a ação e o preço da montagem. Segunda: o aviso do portão (montagem vazia, logo
## depois da compra), para onde a tropa vai, quando dá para comprar, ou o que falta. Ligado e
## desligado vêm da mesma regra do núcleo que o toque usa; ligado, o botão fica em destaque.
func _atualizar_o_comprar() -> void:
	var atalho := _atalho_do_teto()
	var pode := atalho or _pode_comprar()
	var quantas := _composicao.quantidade()
	var acao := TEXTO_DO_COMPRAR
	if quantas > 0:
		acao = "%s · %d de Comida" % [TEXTO_DO_COMPRAR, _composicao.custo()]
	var detalhe := DESTINO_DA_TROPA
	if atalho:
		acao = ACAO_DO_ATALHO
		var vagas := _vagas_no_teto()
		detalhe = (DETALHE_DO_ATALHO % [_teto, _proximo_teto] if vagas == 0
				else DETALHE_DO_ATALHO_COM_VAGA % [vagas, _proximo_teto])
		if not _aviso.is_empty() and quantas == 0:
			detalhe = _aviso
	elif not _aviso.is_empty() and quantas == 0:
		detalhe = _aviso
	elif not pode:
		detalhe = _motivo_de_nao_comprar(quantas)
	PecasDePainel.atribuir(_botao_comprar, acao + "\n" + detalhe)
	var com_preco := quantas > 0 and not atalho
	if _comida_do_comprar.visible != com_preco:
		_comida_do_comprar.visible = com_preco
	PecasDePainel.atribuir(_acao_do_comprar, acao)
	PecasDePainel.atribuir(_destino_do_comprar, detalhe)
	_botao_comprar.disabled = not pode
	_pintar_o_comprar_sem_saldo(not pode and (detalhe == MOTIVO_DO_SALDO or detalhe == _motivo_do_teto(quantas)))
	_acao_do_comprar.modulate = Color(1, 1, 1, OPACIDADE_DA_CARTA_CHEIA) if not pode else Color.WHITE
	if pode != _comprar_em_destaque:
		_comprar_em_destaque = pode
		for estado in _estilos_do_comprar_aceso:
			if pode:
				_botao_comprar.add_theme_stylebox_override(estado, _estilos_do_comprar_aceso[estado])
			else:
				_botao_comprar.remove_theme_stylebox_override(estado)
		var letra := COR_DO_TEXTO_DO_COMPRAR_ACESO if pode else COR_DO_TEXTO_DA_CARTA
		for rotulo in [_acao_do_comprar, _destino_do_comprar]:
			rotulo.add_theme_color_override("font_color", letra)


## GDD §7.2: o Treinar tropa fica vermelho quando falta recurso. Desligado, ele mostra o fundo vermelho
## das cartas sem saldo (`COR_DA_CARTA_SEM_SALDO`); com o recurso (ou desligado por outro motivo), o do tema.
func _pintar_o_comprar_sem_saldo(sem_saldo: bool) -> void:
	if sem_saldo == _comprar_sem_saldo:
		return
	_comprar_sem_saldo = sem_saldo
	if sem_saldo:
		_botao_comprar.add_theme_stylebox_override("disabled", _estilo_do_comprar_sem_saldo)
	else:
		_botao_comprar.remove_theme_stylebox_override("disabled")


## O que o teto de tropas impede agora (vazio: nada): nem o mínimo de uma tropa cabe, ou a montagem passa.
func _motivo_do_teto(quantas: int) -> String:
	var vagas := _vagas_no_teto()
	if vagas == 0:
		return MOTIVO_DO_TETO
	if vagas < Composicao.MINIMO_DE_UNIDADES:
		return MOTIVO_DO_MINIMO % [vagas, Composicao.MINIMO_DE_UNIDADES]
	return MOTIVO_DAS_VAGAS % vagas if quantas > vagas else ""


## O teto de tropas vem antes: Comida não o resolve. Sem Comida para chegar ao mínimo (nem com a carta mais barata), pedir unidades seria pedir o
## impossível: o motivo é a Comida. Outro motivo que o painel não conhece fica com o destino.
func _motivo_de_nao_comprar(quantas: int) -> String:
	var do_teto := _motivo_do_teto(quantas)
	if do_teto != "":
		return do_teto
	var faltam := Composicao.MINIMO_DE_UNIDADES - quantas
	if faltam > 0 and _composicao.custo() + faltam * _menor_custo_das_cartas() > _saldo:
		return MOTIVO_DO_SALDO
	if quantas == 0:
		return MOTIVO_DE_NENHUMA % Composicao.MINIMO_DE_UNIDADES
	if faltam > 0:
		return MOTIVO_DE_FALTAR % Textos.contagem(faltam, "unidade")
	if _composicao.custo() > _saldo:
		return MOTIVO_DO_SALDO
	return DESTINO_DA_TROPA


func _menor_custo_das_cartas() -> int:
	var menor := 0
	for ficha in _cartas:
		if menor == 0 or ficha.custo_comida < menor:
			menor = ficha.custo_comida
	return menor


## Liga ou desliga a carta pelo motivo do núcleo: sem saldo é vermelha, cheia só apagada.
func _atualizar_a_carta(indice: int) -> void:
	var carta := _botoes_das_cartas[indice]
	var motivo := Composicao.motivo_de_nao_caber(_composicao.unidades, _cartas[indice], _saldo, _vagas_no_teto())
	carta.disabled = motivo != &""
	if motivo == _motivos_das_cartas[indice]:
		return
	_motivos_das_cartas[indice] = motivo
	var sem_saldo := motivo == Composicao.SEM_SALDO
	carta.add_theme_stylebox_override("disabled",
			_estilos_sem_saldo[indice] if sem_saldo else _estilos_cheios[indice])
	var cheia := motivo == Composicao.CHEIA or motivo == Composicao.SEM_VAGA
	carta.modulate = Color(1, 1, 1, OPACIDADE_DA_CARTA_CHEIA) if cheia else Color.WHITE


## Só para os testes: a tela não usa. Por que mais uma unidade da carta `indice` não entra agora: vazio,
## `Composicao.SEM_SALDO` ou `Composicao.CHEIA`.
func motivo_da_carta(indice: int) -> StringName:
	return _motivos_das_cartas[indice]


## Só para os testes: a tela não usa. O fundo que a carta mostra agora (o do estilo desligado, se ela
## está desligada). O teste lê a cor real do estilo, não a constante, para provar o que o olho vê.
func cor_de_fundo_da_carta(indice: int) -> Color:
	return _fundo_de(_botoes_das_cartas[indice])


## Só para os testes: a tela não usa. O fundo que o lugar `indice` mostra agora.
func cor_de_fundo_do_lugar(indice: int) -> Color:
	return _lugares.cor_de_fundo(indice)


## Só para os testes: a tela não usa. O fundo que o botão da aba mostra agora.
func cor_de_fundo_da_aba(qual: Aba) -> Color:
	return _fundo_de(_botoes_das_abas[qual])


## Só para os testes: a tela não usa. A aba está com o fundo de destaque.
func aba_em_destaque(qual: Aba) -> bool:
	return cor_de_fundo_da_aba(qual) == COR_DA_ABA_EM_DESTAQUE


func _fundo_de(botao: Button) -> Color:
	var estilo := botao.get_theme_stylebox("disabled" if botao.disabled else "normal") as StyleBoxFlat
	return estilo.bg_color


## Põe o estilo dourado cheio nos quatro estados do botão da aba e a letra escura, ou tira os dois e
## volta ao tema. Só as abas passam por aqui: o Treinar tropa aceso tem estilos próprios
## (`_estilos_do_comprar_aceso`), e a letra dele é a dos rótulos de dentro.
func _destacar(botao: Button, em_destaque: bool) -> void:
	for estado in [&"normal", &"hover", &"pressed", &"focus"]:
		if em_destaque:
			botao.add_theme_stylebox_override(estado, _estilo_em_destaque)
		else:
			botao.remove_theme_stylebox_override(estado)
	for cor in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color"]:
		if em_destaque:
			botao.add_theme_color_override(cor, COR_DO_TEXTO_DA_ABA_EM_DESTAQUE)
		else:
			botao.remove_theme_color_override(cor)


# --- As faixas do painel, de cima para baixo ---

## O cabeçalho: o castelo desenhado, o título e o subtítulo, e o X encostado à direita.
func _montar_o_cabecalho(pai: Control, dono: Node) -> void:
	var cabecalho := _faixa(pai)
	cabecalho.name = "CabecalhoDoCastelo"
	cabecalho.unique_name_in_owner = true
	cabecalho.owner = dono
	cabecalho.add_theme_constant_override("separation", 12)
	var icone := IconeDaCarta.new(IconeDaCarta.Forma.CASTELO, TAMANHO_DO_ICONE_DO_CASTELO)
	icone.name = "IconeDoCastelo"
	icone.unique_name_in_owner = true
	icone.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cabecalho.add_child(icone)
	icone.owner = dono
	var textos := VBoxContainer.new()
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.alignment = BoxContainer.ALIGNMENT_CENTER
	textos.add_theme_constant_override("separation", 0)
	cabecalho.add_child(textos)
	var titulo := PecasDePainel.rotulo("TituloDoCastelo", TAMANHO_DO_TITULO, textos, dono)
	titulo.text = TITULO_DO_PAINEL
	titulo.add_theme_color_override("font_color", COR_DO_TEXTO_DA_CARTA)
	var subtitulo := PecasDePainel.rotulo("SubtituloDoCastelo", TAMANHO_DO_SUBTITULO, textos, dono)
	subtitulo.text = SUBTITULO_DO_PAINEL
	subtitulo.add_theme_color_override("font_color", COR_DA_DICA)
	var botao_fechar := PecasDePainel.botao("BotaoFecharCastelo", TEXTO_DO_FECHAR, LADO_DO_FECHAR, TAMANHO_DO_TITULO,
			cabecalho, dono)
	botao_fechar.custom_minimum_size.x = LADO_DO_FECHAR
	botao_fechar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var arte_do_fechar := _arte(ARTE_DO_FECHAR)
	if arte_do_fechar != null:
		botao_fechar.text = ""
		botao_fechar.icon = arte_do_fechar
		botao_fechar.expand_icon = true
		botao_fechar.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		botao_fechar.add_theme_constant_override("icon_max_width", LADO_DA_ARTE_DO_FECHAR)
		# Só o X: sem letra no botão, o filtro sem borrar não pega texto nenhum.
		botao_fechar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for estado in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		var estilo: StyleBox = botao_fechar.get_theme_stylebox(estado, "Button").duplicate()
		estilo.set_content_margin_all(4)
		botao_fechar.add_theme_stylebox_override(estado, estilo)
	botao_fechar.pressed.connect(fechar.emit)


## As abas, que ocupam a faixa inteira.
func _montar_o_topo(pai: Control, dono: Node) -> void:
	var topo := _faixa(pai)
	for aba in [Aba.TROPAS, Aba.EVOLUCOES]:
		var nome := "AbaTropas" if aba == Aba.TROPAS else "AbaEvolucoes"
		var botao_da_aba := _botao(nome, TEXTO_DA_ABA_DAS_TROPAS if aba == Aba.TROPAS else TEXTO_DA_ABA_DAS_ERAS,
				topo, dono)
		botao_da_aba.custom_minimum_size.y = ALTURA_DA_ABA
		# O ícone da aba (#300), em tamanho real (32 px), sem esticar.
		botao_da_aba.icon = _arte(ARTES_DAS_ABAS[aba])
		botao_da_aba.pressed.connect(mostrar_aba.bind(aba))
		_botoes_das_abas.append(botao_da_aba)
	_estilo_em_destaque = _botoes_das_abas[0].get_theme_stylebox("normal", "Button").duplicate()
	if _estilo_em_destaque is StyleBoxFlat:
		_estilo_em_destaque.bg_color = COR_DA_ABA_EM_DESTAQUE
		_estilo_em_destaque.border_color = COR_DA_ABA_EM_DESTAQUE


## Um título de seção, à esquerda, no dourado claro.
func _titulo_da_secao(nome: String, texto: String, pai: Control, dono: Node) -> Label:
	var titulo := PecasDePainel.rotulo(nome, TAMANHO_DO_TITULO_DA_SECAO, pai, dono)
	titulo.text = texto
	titulo.add_theme_color_override("font_color", COR_DO_TITULO)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return titulo


## "Composição da Tropa" à esquerda e a dica, com o "i", à direita (na mesma faixa, para o painel caber
## embaixo da barra do topo).
func _montar_o_titulo_da_composicao(pai: Control, dono: Node) -> void:
	var faixa := _faixa(pai)
	_titulo_da_secao("TituloDaComposicao", TITULO_DA_COMPOSICAO, faixa, dono)
	_montar_a_dica(faixa, dono)


## "Resumo da Tropa" e, na mesma faixa, vida, ataque, defesa e velocidade da montagem, com os ícones das
## cartas, e o contador à direita.
func _montar_o_resumo(pai: Control, dono: Node) -> void:
	var faixa := _faixa(pai)
	faixa.add_theme_constant_override("separation", 16)
	var titulo := _titulo_da_secao("TituloDoResumo", TITULO_DO_RESUMO, faixa, dono)
	titulo.size_flags_horizontal = Control.SIZE_FILL
	var nomes := ["ResumoVida", "ResumoAtaque", "ResumoDefesa", "ResumoVelocidade"]
	for k in nomes.size():
		var parte := HBoxContainer.new()
		parte.add_theme_constant_override("separation", 4)
		faixa.add_child(parte)
		var icone := IconeDaCarta.new(FORMAS_DOS_STATUS[k], TAMANHO_DO_ICONE_DO_STATUS)
		icone.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		parte.add_child(icone)
		var valor := PecasDePainel.rotulo(nomes[k], TAMANHO_DO_RESUMO, parte, dono)
		valor.add_theme_color_override("font_color", COR_DO_TEXTO_DA_CARTA)
		valor.custom_minimum_size.x = 64
		_rotulos_do_resumo.append(valor)
	# O contador "N / 10 unidades" encostado à direita.
	_contador = PecasDePainel.rotulo("ContadorDaMontagem", TAMANHO_DO_RESUMO, faixa, dono)
	_contador.add_theme_color_override("font_color", COR_DO_TEXTO_DA_CARTA)
	_contador.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_contador.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


## A dica do mínimo e do máximo, com o "i", na faixa `faixa`.
func _montar_a_dica(faixa: Control, dono: Node) -> void:
	var icone := IconeDaCarta.new(IconeDaCarta.Forma.INFORMACAO, TAMANHO_DO_ICONE_DO_STATUS)
	icone.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	faixa.add_child(icone)
	var dica := PecasDePainel.rotulo("DicaDaMontagem", TAMANHO_DA_DICA, faixa, dono)
	dica.text = TEXTO_DA_DICA % [Composicao.MINIMO_DE_UNIDADES, Composicao.MAXIMO_DE_UNIDADES]
	dica.add_theme_color_override("font_color", COR_DA_DICA)


## Vida e ataque somados, defesa na média e a menor velocidade (a tropa anda no passo da mais lenta, GDD
## §5.2). Montagem vazia: "-".
func _atualizar_o_resumo() -> void:
	var unidades := _composicao.unidades
	var textos := [SEM_VALOR, SEM_VALOR, SEM_VALOR, SEM_VALOR]
	if not unidades.is_empty():
		var vida := 0.0
		var ataque := 0.0
		var defesa := 0.0
		var menor := INF
		for ficha in unidades:
			vida += ficha.vida
			ataque += ficha.ataque
			defesa += ficha.defesa
			menor = minf(menor, ficha.velocidade)
		textos = [str(roundi(vida)), str(roundi(ataque)), str(roundi(defesa / unidades.size())),
				texto_da_velocidade(menor)]
	for k in textos.size():
		PecasDePainel.atribuir(_rotulos_do_resumo[k], textos[k])


## A velocidade com uma casa e vírgula: 1,69 vira "1,7".
static func texto_da_velocidade(velocidade: float) -> String:
	return ("%.1f" % velocidade).replace(".", ",")


func _montar_as_cartas(pai: Control, dono: Node) -> void:
	var linha_das_cartas := _faixa(pai)
	for i in _cartas.size():
		_botoes_das_cartas.append(_carta(i, linha_das_cartas, dono))
		_escrever_a_carta(i)


## Limpar, Repetir e Treinar tropa.
func _montar_as_acoes(pai: Control, dono: Node) -> void:
	var acoes := _faixa(pai)
	_botao_limpar = _botao("BotaoLimpar", "Limpar", acoes, dono)
	_pintar(_botao_limpar, COR_DO_LIMPAR, COR_DO_LIMPAR_COM_HOVER, COR_DO_LIMPAR_PRESSIONADO)
	_botao_limpar.pressed.connect(limpar_montagem)
	_botao_repetir = _botao("BotaoRepetir", "Repetir", acoes, dono)
	_botao_repetir.pressed.connect(_ao_tocar_em_repetir)
	_botao_comprar = _botao("BotaoComprarTropa", "", acoes, dono)
	_botao_comprar.size_flags_stretch_ratio = PESO_DO_COMPRAR
	_montar_os_estilos_do_comprar_aceso(_botao_comprar)
	_texto_em_duas_linhas(_botao_comprar)
	_botao_comprar.button_down.connect(_ao_descer_no_comprar)
	_botao_comprar.pressed.connect(_ao_tocar_em_comprar)


## Os estilos do botão aceso numa cor (normal e foco, hover, pressionado); o desligado fica o do tema.
func _pintar(botao: Button, normal: Color, hover: Color, pressionado: Color) -> void:
	var cores := {&"normal": normal, &"focus": normal, &"hover": hover, &"pressed": pressionado}
	for estado in cores:
		var estilo: StyleBox = botao.get_theme_stylebox("normal", "Button").duplicate()
		if estilo is StyleBoxFlat:
			estilo.bg_color = cores[estado]
			estilo.border_color = cores[estado]
		botao.add_theme_stylebox_override(estado, estilo)


func _montar_os_estilos_do_comprar_aceso(botao: Button) -> void:
	var cores := {
		&"normal": COR_DO_COMPRAR_ACESO, &"focus": COR_DO_COMPRAR_ACESO,
		&"hover": COR_DO_COMPRAR_ACESO_COM_HOVER, &"pressed": COR_DO_COMPRAR_ACESO_PRESSIONADO,
	}
	for estado in cores:
		var estilo: StyleBox = botao.get_theme_stylebox("normal", "Button").duplicate()
		if estilo is StyleBoxFlat:
			estilo.bg_color = cores[estado]
			estilo.border_color = cores[estado]
		_estilos_do_comprar_aceso[estado] = estilo
	_estilo_do_comprar_sem_saldo = botao.get_theme_stylebox("disabled", "Button").duplicate()
	if _estilo_do_comprar_sem_saldo is StyleBoxFlat:
		_estilo_do_comprar_sem_saldo.bg_color = COR_DA_CARTA_SEM_SALDO


func _montar_as_evolucoes(pai: Control, dono: Node) -> void:
	eras = AbaDasEras.new()
	eras.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pai.add_child(eras)
	eras.montar(dono)
	eras.evoluir.connect(evoluir_era.emit)
	eras.ampliar_teto.connect(ampliar_teto.emit)


func _faixa(pai: Control) -> HBoxContainer:
	var faixa := HBoxContainer.new()
	faixa.add_theme_constant_override("separation", SEPARACAO)
	pai.add_child(faixa)
	return faixa


func _conteudo(nome: String, pai: Control, dono: Node) -> VBoxContainer:
	var conteudo := VBoxContainer.new()
	conteudo.name = nome
	conteudo.unique_name_in_owner = true
	conteudo.add_theme_constant_override("separation", SEPARACAO)
	pai.add_child(conteudo)
	conteudo.owner = dono
	return conteudo


## O custo (#276: sem a função da unidade, pedido do John).
func _detalhe_da_carta(ficha: FichaUnidade) -> String:
	return "%d de Comida" % ficha.custo_comida


static func _numeros_dos_status(ficha: FichaUnidade) -> Array[int]:
	var numeros: Array[int] = [roundi(ficha.vida), roundi(ficha.ataque), roundi(ficha.defesa)]
	return numeros


## Os textos e a imagem da carta `indice` a partir da ficha dela: o custo, os status, o `text` do botão e
## o retrato (que muda na última evolução do arqueiro, #302).
func _escrever_a_carta(indice: int) -> void:
	var ficha := _cartas[indice]
	var rotulos: Array = _rotulos_das_cartas[indice]
	var imagem := _imagem_da_unidade(ficha)
	if _imagens_das_cartas[indice].texture != imagem:
		_imagens_das_cartas[indice].texture = imagem
	PecasDePainel.atribuir(_nomes_das_cartas[indice], ficha.nome)
	_arrumar_as_faixas()
	PecasDePainel.atribuir(rotulos[0], _detalhe_da_carta(ficha))
	var numeros := _numeros_dos_status(ficha)
	for k in numeros.size():
		PecasDePainel.atribuir(rotulos[k + 1], str(numeros[k]))
	var velocidade := texto_da_velocidade(ficha.velocidade)
	PecasDePainel.atribuir(rotulos[4], velocidade)
	_botoes_das_cartas[indice].text = "%s\n%s\nVida %d · Atq %d · Def %d · Vel %s" % [ficha.nome,
			_detalhe_da_carta(ficha), numeros[0], numeros[1], numeros[2], velocidade]


## Todas as faixas com a mesma altura: a de uma linha, ou a de duas quando algum nome não cabe numa
## linha. A seta e a divisa de cada carta ficam logo abaixo da faixa.
func _arrumar_as_faixas() -> void:
	if _nomes_das_cartas.size() < _cartas.size() or _evolucoes_das_cartas.size() < _cartas.size():
		return
	var altura := float(ALTURA_DA_FAIXA_DA_CARTA)
	for i in _nomes_das_cartas.size():
		var nome := _nomes_das_cartas[i]
		if nome.size.x <= 0.0:
			return
		var fundo := _paineis_das_faixas[i].get_theme_stylebox("panel")
		var margens := fundo.get_margin(SIDE_TOP) + fundo.get_margin(SIDE_BOTTOM) if fundo != null else 0.0
		altura = maxf(altura, ceilf(nome.get_minimum_size().y + margens))
	for i in _paineis_das_faixas.size():
		if _paineis_das_faixas[i].custom_minimum_size.y != altura:
			_paineis_das_faixas[i].custom_minimum_size.y = altura
		_evolucoes_das_cartas[i].por_abaixo_da_faixa(altura)


## A cor do tipo da carta `indice` (#276), a da faixa do alto.
func cor_do_tipo_da_carta(indice: int) -> Color:
	return _faixas_das_cartas[indice].bg_color


## A moldura dourada (#300) fica do lado de fora do painel, na margem da tela: não tira espaço de dentro.
func _montar_a_moldura() -> void:
	var textura := _arte(MOLDURA_DO_PAINEL)
	if textura == null:
		return
	_estilo_da_moldura = StyleBoxTexture.new()
	_estilo_da_moldura.texture = textura
	_estilo_da_moldura.set_texture_margin_all(FATIA_DA_MOLDURA)
	_estilo_da_moldura.draw_center = false
	# A grega da borda repete inteira, em vez de esticar.
	_estilo_da_moldura.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	_estilo_da_moldura.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	# Um nó só para ela: o filtro sem borrar vale para a moldura e não para os textos do painel, e o
	# contêiner não o arruma (não é um `Control`). É o primeiro filho: fica por baixo do resto.
	_no_da_moldura = Node2D.new()
	_no_da_moldura.name = "MolduraDoPainel"
	_no_da_moldura.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_no_da_moldura.draw.connect(_desenhar_a_moldura)
	add_child(_no_da_moldura)
	resized.connect(_no_da_moldura.queue_redraw)


func _desenhar_a_moldura() -> void:
	_no_da_moldura.draw_style_box(_estilo_da_moldura, area_da_moldura())


## A textura da moldura do painel (#300); nula sem a arte.
func moldura_do_painel() -> Texture2D:
	return _estilo_da_moldura.texture if _estilo_da_moldura != null else null


## Onde a moldura é desenhada, nas coordenadas do painel: em volta dele, com a borda dourada toda de fora.
func area_da_moldura() -> Rect2:
	return Rect2(Vector2.ZERO, size).grow(BORDA_DA_MOLDURA)


## Uma arte do painel pelo nome do arquivo; nula se ela não está no projeto.
static func _arte(nome: String) -> Texture2D:
	if nome == "" or not ResourceLoader.exists(PASTA_DA_ARTE + nome):
		return null
	return load(PASTA_DA_ARTE + nome) as Texture2D


## O retrato das unidades da `linha` (#300); nulo se a linha não tem retrato.
static func retrato_da_linha(linha: int) -> Texture2D:
	return _arte(RETRATOS.get(linha, ""))


## A imagem da unidade na carta `indice`: o retrato (#300) ou, sem ele, o quadro parado da arte do mapa
## (#276); nula sem arte nenhuma.
func imagem_da_carta(indice: int) -> Texture2D:
	return _imagens_das_cartas[indice].texture


## O retrato de `ficha`: o de elite na última evolução de uma linha que o tem (#302); senão, e quando ele
## falta, o da linha (#300). Nulo se a linha não tem retrato.
static func retrato_da_ficha(ficha: FichaUnidade) -> Texture2D:
	if ficha.nivel >= FolhasDasUnidades.NIVEL_DE_ELITE:
		var de_elite := _arte(RETRATOS_DE_ELITE.get(ficha.linha, ""))
		if de_elite != null:
			return de_elite
	return retrato_da_linha(ficha.linha)


## O retrato de `ficha` ou, sem ele, o quadro parado da arte do mapa; nulo sem arte nenhuma.
func _imagem_da_unidade(ficha: FichaUnidade) -> Texture2D:
	var retrato := retrato_da_ficha(ficha)
	return retrato if retrato != null else quadro_parado_da_linha(ficha.linha)


## O quadro parado, de frente, da unidade do jogador da `linha`, na arte do mapa (#276): a imagem da carta
## quando a linha não tem retrato. Nulo sem a folha.
func quadro_parado_da_linha(linha: int) -> Texture2D:
	if folhas == null:
		return null
	var arte := folhas.arte(FolhasDasUnidades.LADO_DO_JOGADOR, linha)
	if arte == null or not arte.valida():
		return null
	var estado := AnimacaoDaUnidade.Estado.PARADO
	var folha := arte.textura(estado, DirecaoDaArte.SUL)
	if folha == null:
		return null
	var quadro := AtlasTexture.new()
	quadro.atlas = folha
	# Só a figura: um quadrado da altura visível, em pé sobre os pés, dentro da célula (a célula tem
	# folga em volta para as animações).
	var celula := arte.regiao(estado, DirecaoDaArte.SUL, 0)
	var lado := minf(float(arte.altura_visivel + FOLGA_DA_IMAGEM * 2), minf(celula.size.x, celula.size.y))
	var canto := Vector2(arte.pes.x - lado / 2.0, arte.pes.y + FOLGA_DA_IMAGEM - lado)
	canto = canto.clamp(Vector2.ZERO, celula.size - Vector2(lado, lado))
	quadro.region = Rect2(celula.position + canto, Vector2(lado, lado))
	return quadro


## A carta é um botão com o texto desenhado por rótulos e ícones (#276): a faixa do tipo com o emblema
## e o nome, a imagem da unidade com o custo e os três status. O `text` do botão guarda o texto inteiro,
## sem aparecer.
func _carta(indice: int, pai: Control, dono: Node) -> Button:
	var ficha := _cartas[indice]
	var carta := _botao("Carta%d" % indice, "", pai, dono)
	carta.custom_minimum_size.y = ALTURA_DA_CARTA
	_esconder_o_texto_do_botao(carta)
	var vermelho: StyleBox = carta.get_theme_stylebox("disabled", "Button").duplicate()
	if vermelho is StyleBoxFlat:
		vermelho.bg_color = COR_DA_CARTA_SEM_SALDO
	var normal: StyleBox = carta.get_theme_stylebox("normal", "Button").duplicate()
	var apagado: StyleBox = normal.duplicate()
	if apagado is StyleBoxFlat:
		apagado.bg_color = apagado.bg_color.darkened(ESCURECER_A_CARTA_CHEIA)
	carta.add_theme_stylebox_override("disabled", vermelho)
	carta.add_theme_stylebox_override("normal", normal)
	_estilos_sem_saldo.append(vermelho)
	_estilos_cheios.append(apagado)
	_motivos_das_cartas.append(&"?")
	var coluna := VBoxContainer.new()
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_theme_constant_override("separation", 2)
	carta.add_child(coluna)
	coluna.set_anchors_preset(Control.PRESET_FULL_RECT)
	for lado in ["offset_left", "offset_top"]:
		coluna.set(lado, MARGEM_DE_DENTRO_DA_CARTA)
	for lado in ["offset_right", "offset_bottom"]:
		coluna.set(lado, -MARGEM_DE_DENTRO_DA_CARTA)
	# A faixa do tipo: o emblema e o nome, à esquerda; a seta de evoluir fica por cima, à direita.
	var faixa := PanelContainer.new()
	faixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	faixa.custom_minimum_size.y = ALTURA_DA_FAIXA_DA_CARTA
	var cor_da_faixa := StyleBoxFlat.new()
	cor_da_faixa.bg_color = CORES_DOS_TIPOS.get(ficha.linha, Color(0.4, 0.4, 0.4))
	cor_da_faixa.set_corner_radius_all(6)
	cor_da_faixa.content_margin_left = 4
	cor_da_faixa.content_margin_right = 4
	faixa.add_theme_stylebox_override("panel", cor_da_faixa)
	coluna.add_child(faixa)
	_faixas_das_cartas.append(cor_da_faixa)
	var cabecalho := HBoxContainer.new()
	cabecalho.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cabecalho.add_theme_constant_override("separation", 6)
	faixa.add_child(cabecalho)
	var emblema := IconeDaCarta.new(EMBLEMAS.get(ficha.linha, IconeDaCarta.Forma.ESCUDO), TAMANHO_DO_EMBLEMA,
			cor_da_faixa.bg_color.darkened(0.35))
	emblema.name = "EmblemaDaCarta"
	emblema.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cabecalho.add_child(emblema)
	var nome := _rotulo_de_dentro("Nome", TAMANHO_DO_NOME_DA_CARTA, cabecalho)
	nome.text = ficha.nome
	# No centro da faixa (pedido do John em 21/12/2026): do outro lado, um vazio da largura do emblema.
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nome.autowrap_mode = TextServer.AUTOWRAP_OFF
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nome.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nome.add_theme_color_override("font_outline_color", Color.BLACK)
	nome.add_theme_constant_override("outline_size", 6)
	# O nome longo da evolução (Infantaria Campeã) quebra em duas linhas, com a mesma letra (pedido do John
	# em 21/12/2026); as faixas crescem juntas (`_arrumar_as_faixas`).
	nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nome.max_lines_visible = 2
	nome.resized.connect(_arrumar_as_faixas)
	_nomes_das_cartas.append(nome)
	var contrapeso := Control.new()
	contrapeso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	contrapeso.custom_minimum_size = emblema.get_combined_minimum_size()
	cabecalho.add_child(contrapeso)
	_paineis_das_faixas.append(faixa)
	# A imagem da unidade, centrada, no meio da carta (onde o jogador toca).
	var imagem := TextureRect.new()
	imagem.name = "ImagemDaCarta"
	imagem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	imagem.custom_minimum_size = Vector2(TAMANHO_DA_IMAGEM_DA_CARTA, TAMANHO_DA_IMAGEM_DA_CARTA)
	imagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	imagem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	imagem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	imagem.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	imagem.texture = _imagem_da_unidade(ficha)
	if retrato_da_linha(ficha.linha) != null:
		# O retrato entra no tamanho da arte, sem esticar: o meio dele aparece e o que sobra fica de fora.
		imagem.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		imagem.clip_contents = true
	coluna.add_child(imagem)
	_imagens_das_cartas.append(imagem)
	_montar_a_vantagem(ficha.linha, imagem)
	# Os quatro status, um em cada quarto.
	var status := HBoxContainer.new()
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status.add_theme_constant_override("separation", 0)
	coluna.add_child(status)
	# O custo, com o ícone da comida (#300) à esquerda, centrado.
	var linha_do_custo := HBoxContainer.new()
	linha_do_custo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha_do_custo.alignment = BoxContainer.ALIGNMENT_CENTER
	linha_do_custo.add_theme_constant_override("separation", 6)
	coluna.add_child(linha_do_custo)
	var comida := IconeDaCarta.new(IconeDaCarta.Forma.COMIDA, TAMANHO_DO_ICONE_DO_STATUS)
	comida.name = "IconeDaComida"
	comida.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	linha_do_custo.add_child(comida)
	var detalhe := _rotulo_de_dentro("Detalhe", TAMANHO_DO_DETALHE_DA_CARTA, linha_do_custo)
	detalhe.autowrap_mode = TextServer.AUTOWRAP_OFF
	var rotulos: Array = [detalhe]
	for k in NOMES_DOS_STATUS.size():
		var parte := HBoxContainer.new()
		parte.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		parte.alignment = BoxContainer.ALIGNMENT_CENTER
		parte.add_theme_constant_override("separation", 2)
		status.add_child(parte)
		var icone := IconeDaCarta.new(FORMAS_DOS_STATUS[k], TAMANHO_DO_ICONE_DO_STATUS)
		icone.name = "IconeDoStatus%d" % k
		icone.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		parte.add_child(icone)
		var numero := _rotulo_de_dentro(NOMES_DOS_STATUS[k], TAMANHO_DOS_STATUS_DA_CARTA, parte)
		numero.autowrap_mode = TextServer.AUTOWRAP_OFF
		rotulos.append(numero)
	# De cima para baixo, depois do retrato: o custo, o multiplicador (#280) e os status, embaixo de tudo
	# (pedido do John, 20/12/2026). O custo foi criado antes para ser o primeiro dos rótulos.
	coluna.move_child(linha_do_custo, status.get_index())
	var linha_do_multiplicador := HBoxContainer.new()
	linha_do_multiplicador.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha_do_multiplicador.alignment = BoxContainer.ALIGNMENT_CENTER
	coluna.add_child(linha_do_multiplicador)
	coluna.move_child(linha_do_multiplicador, status.get_index())
	_montar_o_multiplicador(indice, linha_do_multiplicador, dono)
	_rotulos_das_cartas.append(rotulos)
	var evolucao := EvolucaoDaCarta.new(carta, indice, normal, dono, COR_DO_PRECO_SEM_OURO)
	evolucao.tocada.connect(_abrir_a_janela.bind(indice))
	_evolucoes_das_cartas.append(evolucao)
	carta.pressed.connect(_ao_tocar_na_carta.bind(indice))
	return carta


## Linha sem emblema (fora do triângulo): sem a coluna.
func _montar_a_vantagem(linha: FichaUnidade.Linha, imagem: Control) -> void:
	if not EMBLEMAS.has(linha):
		return
	var coluna := VBoxContainer.new()
	coluna.name = "VantagemDaCarta"
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.alignment = BoxContainer.ALIGNMENT_CENTER
	coluna.add_theme_constant_override("separation", -4)
	imagem.add_child(coluna)
	coluna.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	for par: Array in [[TEXTO_DE_VENCER, COR_DE_VENCER, Vantagem.vence(linha)], [TEXTO_DE_PERDER, COR_DE_PERDER, Vantagem.perde_de(linha)]]:
		var texto := _rotulo_de_dentro(par[0], TAMANHO_DO_TEXTO_DA_VANTAGEM, coluna)
		texto.autowrap_mode = TextServer.AUTOWRAP_OFF
		texto.text = par[0]
		texto.add_theme_color_override("font_color", par[1])
		var emblema := IconeDaCarta.new(EMBLEMAS[par[2]], LADO_DO_EMBLEMA_DA_VANTAGEM, (CORES_DOS_TIPOS[par[2]] as Color))
		emblema.name = "%s%d" % [par[0], par[2]]
		emblema.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		coluna.add_child(emblema)


## O multiplicador da carta `indice` (#280): − ×N +, em fila, à esquerda. Os botões têm a altura da seta de
## evoluir ou mais e pegam o toque (o toque neles não chega à carta); o número não pega.
## Nomes únicos: `%MenosDaCarta<i>`, `%MultiplicadorDaCarta<i>`, `%MaisDaCarta<i>`.
func _montar_o_multiplicador(indice: int, pai: Control, dono: Node) -> void:
	var fila := HBoxContainer.new()
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_theme_constant_override("separation", 4)
	pai.add_child(fila)
	var menos := _botao_do_multiplicador("MenosDaCarta%d" % indice, TEXTO_DO_MENOS, fila, dono)
	menos.pressed.connect(_ao_mudar_o_multiplicador.bind(indice, -1))
	var numero := Label.new()
	numero.name = "MultiplicadorDaCarta%d" % indice
	numero.unique_name_in_owner = true
	numero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	numero.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	numero.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	numero.custom_minimum_size.x = LARGURA_DO_NUMERO_DO_MULTIPLICADOR
	numero.add_theme_font_size_override("font_size", TAMANHO_DO_TEXTO_DO_MULTIPLICADOR)
	numero.add_theme_color_override("font_color", COR_DO_TEXTO_DA_CARTA)
	fila.add_child(numero)
	numero.owner = dono
	var mais := _botao_do_multiplicador("MaisDaCarta%d" % indice, TEXTO_DO_MAIS, fila, dono)
	mais.pressed.connect(_ao_mudar_o_multiplicador.bind(indice, 1))
	_multiplicadores.append(MULTIPLICADOR_INICIAL)
	_botoes_do_menos.append(menos)
	_botoes_do_mais.append(mais)
	_rotulos_do_multiplicador.append(numero)
	_mostrar_o_multiplicador(indice)


func _botao_do_multiplicador(nome: String, texto: String, pai: Control, dono: Node) -> Button:
	var botao := PecasDePainel.botao(nome, texto, ALTURA_DO_BOTAO_DO_MULTIPLICADOR,
			TAMANHO_DO_TEXTO_DO_MULTIPLICADOR, pai, dono)
	botao.custom_minimum_size.x = LARGURA_DO_BOTAO_DO_MULTIPLICADOR
	# A margem de dentro do tema (32 px de cada lado) não deixa o sinal caber num botão pequeno.
	for estado in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		var estilo: StyleBox = botao.get_theme_stylebox(estado, "Button").duplicate()
		estilo.set_content_margin_all(MARGEM_DE_DENTRO_DO_MULTIPLICADOR)
		botao.add_theme_stylebox_override(estado, estilo)
	return botao


## Um botão só tem uma fonte: o `text` guarda as duas linhas, sem aparecer, e dois rótulos
## desenham a ação (maior) e o destino ou motivo (menor).
func _texto_em_duas_linhas(botao: Button) -> void:
	_esconder_o_texto_do_botao(botao)
	var margem := PecasDePainel.margem(MARGEM_DO_TEXTO_DO_COMPRAR, botao)
	margem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var coluna := VBoxContainer.new()
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.alignment = BoxContainer.ALIGNMENT_CENTER
	coluna.add_theme_constant_override("separation", 0)
	margem.add_child(coluna)
	# A comida logo depois do preço, na mesma linha (pedido do John em 21/12/2026): o texto é destes
	# rótulos, não do botão, então o ícone do botão não abriria espaço para ela.
	var linha_da_acao := HBoxContainer.new()
	linha_da_acao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha_da_acao.alignment = BoxContainer.ALIGNMENT_CENTER
	linha_da_acao.add_theme_constant_override("separation", 6)
	coluna.add_child(linha_da_acao)
	_acao_do_comprar = _rotulo_de_dentro("Acao", TAMANHO_DO_BOTAO, linha_da_acao)
	_acao_do_comprar.autowrap_mode = TextServer.AUTOWRAP_OFF
	_comida_do_comprar = IconeDaMoeda.novo(IconeDaMoeda.Moeda.COMIDA, LADO_DA_COMIDA, "IconeDaComidaDoComprar")
	_comida_do_comprar.unique_name_in_owner = true
	_comida_do_comprar.visible = false
	linha_da_acao.add_child(_comida_do_comprar)
	_comida_do_comprar.owner = botao.owner
	_destino_do_comprar = _rotulo_de_dentro("Detalhe", TAMANHO_DO_DESTINO_DO_COMPRAR, coluna)


## O `text` do botão fica guardado, sem aparecer e sem mexer na altura: sem quebra, cortado, pequeno
## e transparente. Quem desenha são os rótulos de dentro.
func _esconder_o_texto_do_botao(botao: Button) -> void:
	botao.autowrap_mode = TextServer.AUTOWRAP_OFF
	botao.clip_text = true
	botao.add_theme_font_size_override("font_size", 10)
	for cor in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color",
			"font_hover_pressed_color", "font_disabled_color"]:
		botao.add_theme_color_override(cor, Color(0, 0, 0, 0))


## Um rótulo que desenha parte do texto de um botão (carta, Treinar tropa): centrado, quebrando por
## palavra, sem pegar o toque.
func _rotulo_de_dentro(nome: String, tamanho: int, pai: Control) -> Label:
	var rotulo := Label.new()
	rotulo.name = nome
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo.add_theme_font_size_override("font_size", tamanho)
	rotulo.add_theme_color_override("font_color", COR_DO_TEXTO_DA_CARTA)
	pai.add_child(rotulo)
	return rotulo


func _botao(nome: String, texto: String, pai: Control, dono: Node) -> Button:
	var botao := PecasDePainel.botao(nome, texto, ALTURA_DO_BOTAO, TAMANHO_DO_BOTAO, pai, dono)
	botao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return botao
