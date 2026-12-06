class_name TelaDeResultado
extends Control
## A tela de resultado (GDD §3.4): "Vitória" com as estrelas, ou "Derrota", e o resumo da partida.
## Cobre a tela inteira e engole todo toque. Só mostra e avisa: quem decide que a partida acabou
## e de onde vêm os números é a tela da partida.

signal voltar

const FUNDO := Color(0.08, 0.08, 0.09, 0.92)
## Amarelo dos quadrados conquistados e do contorno dos que faltam.
const COR_CHEIA := Color(1.0, 0.82, 0.2)
const TAMANHO_DO_TITULO := 96
const TAMANHO_DAS_ESTRELAS := 56
const TAMANHO_DO_RESUMO := 44
const TAMANHO_DO_BOTAO := 44
const LADO_DO_QUADRADO := 72
const CONTORNO_DO_QUADRADO := 6
const ALTURA_DO_BOTAO := 140
const LARGURA_DO_BOTAO := 560
const SEPARACAO := 40
const ESTRELAS_NO_MAXIMO := 3

## Quantas vezes `mostrar` foi chamado (os testes conferem que a tela só mostra o fim uma vez).
var vezes_mostrada := 0

var _titulo: Label
var _linha_das_estrelas: HBoxContainer
var _estrelas: Label
var _quadrados: HBoxContainer
var _resumo: Label
var _painel_do_registro: PainelDoRegistro


## Cria os nós; `dono` é a tela, para os nomes únicos (`%TelaDeResultado` etc.) valerem nela.
## Chamar depois de pôr a tela de resultado na árvore, dentro da tela.
func montar(dono: Node) -> void:
	name = "TelaDeResultado"
	unique_name_in_owner = true
	owner = dono
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var fundo := ColorRect.new()
	fundo.name = "FundoDoResultado"
	fundo.unique_name_in_owner = true
	fundo.color = FUNDO
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fundo)
	fundo.owner = dono
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centro)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", SEPARACAO)
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centro.add_child(coluna)

	_titulo = _rotulo("TituloDoResultado", TAMANHO_DO_TITULO, coluna, dono)
	_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_linha_das_estrelas = HBoxContainer.new()
	_linha_das_estrelas.name = "LinhaDasEstrelas"
	_linha_das_estrelas.unique_name_in_owner = true
	_linha_das_estrelas.alignment = BoxContainer.ALIGNMENT_CENTER
	_linha_das_estrelas.add_theme_constant_override("separation", SEPARACAO)
	_linha_das_estrelas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_child(_linha_das_estrelas)
	_linha_das_estrelas.owner = dono
	# Sem símbolo de estrela no texto: pode não existir na fonte da web.
	_estrelas = _rotulo("Estrelas", TAMANHO_DAS_ESTRELAS, _linha_das_estrelas, dono)
	_quadrados = HBoxContainer.new()
	_quadrados.name = "QuadradosDasEstrelas"
	_quadrados.unique_name_in_owner = true
	_quadrados.add_theme_constant_override("separation", SEPARACAO / 2)
	_quadrados.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_linha_das_estrelas.add_child(_quadrados)
	_quadrados.owner = dono
	for i in ESTRELAS_NO_MAXIMO:
		var quadrado := Panel.new()
		quadrado.name = "Quadrado%d" % i
		quadrado.custom_minimum_size = Vector2(LADO_DO_QUADRADO, LADO_DO_QUADRADO)
		quadrado.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_quadrados.add_child(quadrado)

	_resumo = _rotulo("ResumoDoResultado", TAMANHO_DO_RESUMO, coluna, dono)
	_resumo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var botao_do_registro := PecasDePainel.botao("BotaoRegistro", "Registro da partida", ALTURA_DO_BOTAO,
			TAMANHO_DO_BOTAO, coluna, dono)
	botao_do_registro.custom_minimum_size.x = LARGURA_DO_BOTAO
	botao_do_registro.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var botao := Button.new()
	botao.name = "BotaoVoltarDoResultado"
	botao.unique_name_in_owner = true
	botao.text = "Voltar ao início"
	botao.custom_minimum_size = Vector2(LARGURA_DO_BOTAO, ALTURA_DO_BOTAO)
	botao.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	botao.add_theme_font_size_override("font_size", TAMANHO_DO_BOTAO)
	botao.pressed.connect(voltar.emit)
	coluna.add_child(botao)
	botao.owner = dono

	_painel_do_registro = PainelDoRegistro.new()
	add_child(_painel_do_registro)
	_painel_do_registro.montar(dono)
	botao_do_registro.pressed.connect(_painel_do_registro.mostrar)


## O texto do registro da partida, que o painel mostra (`Registro da partida`).
func definir_o_registro(texto: String) -> void:
	_painel_do_registro.definir_o_texto(texto)


## `onda`: a onda em que a partida parou (na vitória, é a última). `duracao_em_segundos`: tempo de
## jogo, não de relógio de parede. `vidas_perdidas_por_rota`: vazio não mostra a linha.
func mostrar(vitoria: bool, estrelas: int, vidas: int, vidas_totais: int, onda: int, ondas: int,
		abates: int, duracao_em_segundos: int, vidas_perdidas_por_rota: Array[int] = []) -> void:
	vezes_mostrada += 1
	_titulo.text = "Vitória" if vitoria else "Derrota"
	_linha_das_estrelas.visible = vitoria
	_estrelas.text = "%d estrela" % estrelas if estrelas == 1 else "%d estrelas" % estrelas
	for i in ESTRELAS_NO_MAXIMO:
		_quadrados.get_child(i).add_theme_stylebox_override("panel", _caixa(i < estrelas))
	var linhas: Array[String] = [
		"Vidas: %d de %d" % [vidas, vidas_totais],
		"Ondas: %d de %d" % [onda, ondas],
		"Inimigos abatidos: %d" % abates,
		"Tempo de partida: %d min %d s" % [floori(duracao_em_segundos / 60.0), duracao_em_segundos % 60],
	]
	if not vidas_perdidas_por_rota.is_empty():
		linhas.append("Vidas perdidas por rota: %s" % AvisosDoCombate.texto_das_vidas_por_rota(vidas_perdidas_por_rota))
	_resumo.text = "\n".join(linhas)
	visible = true


## Cheio e amarelo para a estrela conquistada; só o contorno para a que faltou.
func _caixa(cheia: bool) -> StyleBoxFlat:
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = COR_CHEIA if cheia else Color(COR_CHEIA, 0.0)
	caixa.border_color = COR_CHEIA
	caixa.set_border_width_all(CONTORNO_DO_QUADRADO)
	return caixa


func _rotulo(nome: String, tamanho: int, pai: Control, dono: Node) -> Label:
	var rotulo := Label.new()
	rotulo.name = nome
	rotulo.unique_name_in_owner = true
	rotulo.add_theme_font_size_override("font_size", tamanho)
	pai.add_child(rotulo)
	rotulo.owner = dono
	return rotulo
