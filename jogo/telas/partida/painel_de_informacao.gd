class_name PainelDeInformacao
extends PanelContainer
## O painel de informação, no alto à esquerda, logo abaixo da barra do topo (pedido do John em 26/12/2026): o que é
## aquilo que foi tocado. O Heitor e o Aquiles, com o rosto, a vida, o ataque e a defesa; a sua tropa e a tropa
## inimiga, com a imagem e a quantidade de cada tipo e a vida somada. Não pega toque.
##
## Mostra a tropa selecionada (`SelecaoDeTropa`) ou o inimigo apontado por último (`mostrar_o_inimigo`), que
## vale até outra seleção, outro painel ou o toque no vazio. A "tropa inimiga" são os vivos do mesmo bloco da
## onda (mesma onda, rota e bloco); o chefe é mostrado sozinho. Só mostra: não dá ordem nenhuma.

const LARGURA := 440
const ESPACO_ATE_A_BARRA := 10.0
const COLUNAS := 3
const MARGEM_INTERNA := 14
const TAMANHO_DO_TITULO := 34
const TAMANHO_DO_SUBTITULO := 24
const TAMANHO_DA_VIDA := 28
const TAMANHO_DO_AVISO := 22
## O rosto: 36 pixels da folha, cada um em 3 x 3 na tela, mais ou menos.
const LADO_DO_ROSTO := 124.0
const PIXELS_DO_ROSTO := 36.0
const LADO_DO_ICONE := 32.0
const ALTURA_DA_BARRA := 14.0
const COR_DO_SUBTITULO := Color(0.75, 0.7, 0.6)
const COR_DO_AVISO := Color(1, 0.55, 0.45)
const COR_DA_VIDA := Color(0.35, 0.8, 0.3)
const COR_DA_VIDA_DO_INIMIGO := Color(0.91, 0.35, 0.29)
const PASTA_DAS_ARTES := "res://arte/painel/"
const TITULO_DA_TROPA := "Sua tropa"
const TITULO_DO_INIMIGO := "Tropa grega"
const SUBTITULO_DO_HEROI := "Herói de Troia"
const SUBTITULO_DO_CHEFE := "Chefe grego"
const TEXTO_DO_CHEFE := "No castelo, é derrota"
const TEXTO_DA_FURIA := "Em fúria! Não pare de bater"
## A tropa em marcha (decisões #142, #143 e #145).
const TEXTO_ANDANDO := "Andando (não luta)"

## Quantas vezes o painel foi refeito (só quando muda quem ou quantos ele mostra; a vida é à parte).
var refeitos := 0

var _partida: Partida
var _folhas: FolhasDasUnidades
var _selecao: SelecaoDeTropa
var _rosto: RostoRedondo
var _titulo: Label
var _subtitulo: Label
var _itens: GridContainer
var _vida: Label
var _barra: BarraDeContagem
var _status: HBoxContainer
var _ataque: Label
var _defesa: Label
var _aviso: Label
## O inimigo apontado: o chefe (id) ou o bloco (onda, rota, bloco); `_ha_inimigo` diz se há um.
var _ha_inimigo := false
var _id_do_chefe := 0
var _bloco := Vector3i.ZERO
## O que está montado agora: refeito só quando muda.
var _montado: Array = []
var _vida_mostrada := Vector2i(-1, -1)


## Cria os nós; `dono` é a tela (os nomes únicos valem nela).
func montar(partida: Partida, folhas: FolhasDasUnidades, selecao: SelecaoDeTropa, dono: Node) -> void:
	_partida = partida
	_folhas = folhas
	_selecao = selecao
	_selecao.inimigo_apontado.connect(mostrar_o_inimigo)
	_selecao.tropa_escolhida.connect(esquecer_o_inimigo)
	name = "PainelDeInformacao"
	unique_name_in_owner = true
	owner = dono
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.x = LARGURA
	add_theme_stylebox_override("panel", QuadroDaPartida.fundo(MARGEM_INTERNA))
	var linha := _linha(self)
	linha.alignment = BoxContainer.ALIGNMENT_BEGIN
	linha.add_theme_constant_override("separation", 14)
	_rosto = RostoRedondo.new()
	_rosto.name = "RostoDaInformacao"
	_rosto.unique_name_in_owner = true
	_rosto.custom_minimum_size = Vector2(LADO_DO_ROSTO, LADO_DO_ROSTO)
	_rosto.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	linha.add_child(_rosto)
	_rosto.owner = dono
	var coluna := VBoxContainer.new()
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.add_theme_constant_override("separation", 6)
	linha.add_child(coluna)
	var cabecalho := _linha(coluna)
	cabecalho.alignment = BoxContainer.ALIGNMENT_BEGIN
	cabecalho.add_theme_constant_override("separation", 12)
	_titulo = _texto("TituloDaInformacao", TAMANHO_DO_TITULO, cabecalho, dono)
	_subtitulo = _texto("SubtituloDaInformacao", TAMANHO_DO_SUBTITULO, cabecalho, dono, COR_DO_SUBTITULO)
	_itens = GridContainer.new()
	_itens.columns = COLUNAS
	_itens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_itens.add_theme_constant_override("h_separation", 6)
	_itens.add_theme_constant_override("v_separation", 6)
	coluna.add_child(_itens)
	var da_vida := _linha(coluna)
	da_vida.alignment = BoxContainer.ALIGNMENT_BEGIN
	_vida = _com_icone("VidaDaInformacao", "icone_vida.png", da_vida, dono)
	_status = _linha(da_vida)
	_ataque = _com_icone("AtaqueDaInformacao", "icone_ataque.png", _status, dono)
	_defesa = _com_icone("DefesaDaInformacao", "icone_defesa.png", _status, dono)
	_barra = BarraDeContagem.new()
	_barra.name = "BarraDaInformacao"
	_barra.unique_name_in_owner = true
	_barra.custom_minimum_size.y = ALTURA_DA_BARRA
	_barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_child(_barra)
	_barra.owner = dono
	_aviso = _texto("AvisoDaInformacao", TAMANHO_DO_AVISO, coluna, dono, COR_DO_AVISO)
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT


## Encosta no canto de baixo à esquerda do quadro da barra do topo.
func posicionar(da_barra: Rect2) -> void:
	var canto := Vector2(da_barra.position.x, da_barra.end.y + ESPACO_ATE_A_BARRA)
	if position != canto:
		position = canto


## Aponta o inimigo `id`: a tropa dele, ou o chefe sozinho. Quem não está em campo não muda nada.
func mostrar_o_inimigo(id: int) -> void:
	for inimigo in _partida.inimigos:
		if inimigo.id == id:
			_ha_inimigo = true
			_id_do_chefe = id if inimigo.ficha.chefe else 0
			_bloco = Vector3i(inimigo.onda, inimigo.rota, inimigo.bloco)
			return


func esquecer_o_inimigo() -> void:
	_ha_inimigo = false


## Chamar a cada quadro, depois da seleção. Com um painel de baixo aberto, some.
func atualizar(com_painel_aberto: bool) -> void:
	var mostrou := not com_painel_aberto and _partida.em_curso() and (_mostrar_o_apontado() or _mostrar_a_selecao())
	if visible != mostrou:
		visible = mostrou


func linhas() -> Array[LinhaDeUnidade]:
	var lista: Array[LinhaDeUnidade] = []
	for filho in _itens.get_children():
		lista.append(filho)
	return lista


## Só para os testes: tudo o que o painel diz, numa linha.
func descricao() -> String:
	if not visible:
		return ""
	var partes := PackedStringArray([_titulo.text, _subtitulo.text])
	for linha in linhas():
		partes.append(linha.texto())
	partes.append("Vida " + _vida.text)
	if _status.visible:
		partes.append("Ataque " + _ataque.text)
		partes.append("Defesa " + _defesa.text)
	if _aviso.visible:
		partes.append(_aviso.text)
	return " · ".join(partes)


func _mostrar_o_apontado() -> bool:
	if not _ha_inimigo:
		return false
	var fichas: Array[FichaUnidade] = []
	var vida := 0.0
	var maxima := 0.0
	for inimigo in _partida.inimigos:
		if _id_do_chefe != 0:
			if inimigo.id == _id_do_chefe:
				_mostrar_um(&"chefe", inimigo.ficha, inimigo.ataque, inimigo.defesa, TEXTO_DA_FURIA if inimigo.em_furia else TEXTO_DO_CHEFE)
				_mostrar_a_vida(inimigo.vida, inimigo.vida_maxima)
				return true
		elif not inimigo.ficha.chefe and Vector3i(inimigo.onda, inimigo.rota, inimigo.bloco) == _bloco:
			fichas.append(inimigo.ficha)
			vida += inimigo.vida
			maxima += inimigo.vida_maxima
	if fichas.is_empty():
		_ha_inimigo = false
		return false
	var quantos := "%d inimigo" % fichas.size() if fichas.size() == 1 else "%d inimigos" % fichas.size()
	_mostrar_a_tropa(&"inimigos", TITULO_DO_INIMIGO, quantos, fichas, "")
	_mostrar_a_vida(vida, maxima)
	return true


func _mostrar_a_selecao() -> bool:
	var tropa := _partida.tropas.por_id(_selecao.tropa) if _selecao.tropa != 0 else null
	if tropa == null or tropa.unidades.is_empty():
		return false
	var andando := TEXTO_ANDANDO if tropa.situacao(_partida.mapa) == &"andando" else ""
	if tropa.e_heroi():
		var heroi := tropa.unidades[0]
		_mostrar_um(&"heroi", heroi.ficha, heroi.ficha.ataque, heroi.ficha.defesa, andando)
		_mostrar_a_vida(heroi.vida, heroi.ficha.vida)
		return true
	var vida := 0.0
	var maxima := 0.0
	for unidade in tropa.unidades:
		vida += unidade.vida
		maxima += unidade.ficha.vida
	_mostrar_a_tropa(&"tropa", TITULO_DA_TROPA, "%d de %d vivos" % [tropa.unidades.size(), tropa.tamanho],
			tropa.fichas(), andando)
	_mostrar_a_vida(vida, maxima)
	return true


## O herói ou o chefe: o rosto e os status.
func _mostrar_um(tipo: StringName, ficha: FichaUnidade, ataque: float, defesa: float, aviso: String) -> void:
	var montado := [tipo, ficha, roundi(ataque), roundi(defesa), aviso]
	if montado == _montado:
		return
	var do_inimigo := tipo == &"chefe"
	_comecar(montado, do_inimigo, ficha.nome, SUBTITULO_DO_CHEFE if do_inimigo else SUBTITULO_DO_HEROI, aviso)
	_rosto.visible = true
	_rosto.mostrar(RostoDaUnidade.do_inimigo(_folhas, ficha, PIXELS_DO_ROSTO) if do_inimigo
			else RostoDaUnidade.de(_folhas.arte_do_jogador(ficha), PIXELS_DO_ROSTO),
			QuadroDaPartida.COR_DO_INIMIGO if do_inimigo else RetratoDoHeroi.COR_DO_ARO)
	_status.visible = true
	_ataque.text = str(montado[2])
	_defesa.text = str(montado[3])


## Uma tropa, minha ou inimiga: uma linha por tipo e nível.
func _mostrar_a_tropa(tipo: StringName, titulo: String, subtitulo: String, fichas: Array[FichaUnidade], aviso: String) -> void:
	var itens := LinhaDeUnidade.juntar(fichas)
	var montado := [tipo, subtitulo, aviso, itens]
	if montado == _montado:
		return
	_comecar(montado, tipo == &"inimigos", titulo, subtitulo, aviso)
	_rosto.visible = false
	_status.visible = false
	for item in itens:
		_itens.add_child(LinhaDeUnidade.criar(item, _folhas))


func _comecar(montado: Array, do_inimigo: bool, titulo: String, subtitulo: String, aviso: String) -> void:
	_montado = montado
	refeitos += 1
	add_theme_stylebox_override("panel", QuadroDaPartida.fundo(MARGEM_INTERNA, do_inimigo))
	_barra.cor = COR_DA_VIDA_DO_INIMIGO if do_inimigo else COR_DA_VIDA
	_titulo.text = titulo
	_subtitulo.text = subtitulo
	_aviso.text = aviso
	_aviso.visible = aviso != ""
	for filho in _itens.get_children():
		_itens.remove_child(filho)
		filho.queue_free()
	# Encolhe de novo até o conteúdo: cresce para a direita e para baixo.
	size = Vector2.ZERO


func _mostrar_a_vida(vida: float, maxima: float) -> void:
	_barra.encher(vida / maxf(maxima, 1.0))
	var vista := Vector2i(ceili(vida), roundi(maxima))
	if vista == _vida_mostrada:
		return
	_vida_mostrada = vista
	_vida.text = "%s / %s" % [Textos.milhar(vista.x), Textos.milhar(vista.y)]


static func _texto(nome: String, tamanho: int, pai: Control, dono: Node, cor := Color.WHITE) -> Label:
	var rotulo := PecasDePainel.rotulo(nome, tamanho, pai, dono)
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotulo.add_theme_color_override("font_color", cor)
	return rotulo


static func _linha(pai: Control) -> HBoxContainer:
	var linha := HBoxContainer.new()
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_theme_constant_override("separation", 6)
	pai.add_child(linha)
	return linha


static func _com_icone(nome: String, arte: String, linha: Control, dono: Node) -> Label:
	linha.add_child(QuadroDaPartida.icone(load(PASTA_DAS_ARTES + arte), LADO_DO_ICONE))
	return _texto(nome, TAMANHO_DA_VIDA, linha, dono)
