class_name TelaInicial
extends Control

signal opcao_escolhida(opcao: String)

const MARGEM_VERTICAL := 0.05
const MARGEM_LATERAL := 0.06
# Placa de texto do logo desenhado na arte (do frontão às bordas), em fração da imagem
# (x, y, largura, altura), medida em fundo_tela_inicial.png (941 x 1672): x 112-826, y 490-702.
# O emblema acima da placa não tem texto e fica visível.
const LOGO_NA_ARTE := Rect2(0.119, 0.293, 0.759, 0.127)
const FOLGA_LATERAL_PLACA := 24.0
const TAMANHO_MAXIMO_TITULO := 72
const TAMANHO_MINIMO_TITULO := 12

@onready var _fundo: TextureRect = %Fundo
@onready var _area_segura: MarginContainer = %AreaSegura
@onready var _placa: PanelContainer = %Placa
@onready var _titulo: Label = %Titulo


## Retângulo do logo da arte na tela, para um fundo com `STRETCH_KEEP_ASPECT_COVERED`.
static func retangulo_do_logo(tela: Vector2, arte: Vector2) -> Rect2:
	var escala := maxf(tela.x / arte.x, tela.y / arte.y)
	var tamanho := arte * escala
	var origem := (tela - tamanho) / 2.0
	return Rect2(origem + LOGO_NA_ARTE.position * tamanho, LOGO_NA_ARTE.size * tamanho)


## Margens da área segura, em coordenadas lógicas da tela, com as chaves
## das constantes do MarginContainer (margin_top, margin_bottom, margin_left,
## margin_right). Cada lado usa o maior entre o mínimo (5% / 6%) e o recorte
## real do aparelho (câmera, barras do sistema). `area_segura` vem em pixels
## da janela; vazia ou igual à janela inteira, valem só os mínimos.
static func margens_seguras(tamanho_tela: Vector2, tamanho_janela: Vector2i, area_segura: Rect2i) -> Dictionary:
	var vertical := ceili(tamanho_tela.y * MARGEM_VERTICAL)
	var lateral := ceili(tamanho_tela.x * MARGEM_LATERAL)
	var margens := {
		"margin_top": vertical, "margin_bottom": vertical,
		"margin_left": lateral, "margin_right": lateral,
	}
	var janela := Rect2i(Vector2i.ZERO, tamanho_janela)
	if not area_segura.has_area() or not janela.has_area() or area_segura == janela:
		return margens
	# Mesma conta do stretch canvas_items: escala única, tela centralizada na janela.
	var escala := minf(tamanho_janela.x / tamanho_tela.x, tamanho_janela.y / tamanho_tela.y)
	var origem := (Vector2(tamanho_janela) - tamanho_tela * escala) / 2.0
	var inicio := (Vector2(area_segura.position) - origem) / escala
	var fim := (Vector2(area_segura.end) - origem) / escala
	margens["margin_top"] = maxi(vertical, ceili(inicio.y))
	margens["margin_bottom"] = maxi(vertical, ceili(tamanho_tela.y - fim.y))
	margens["margin_left"] = maxi(lateral, ceili(inicio.x))
	margens["margin_right"] = maxi(lateral, ceili(tamanho_tela.x - fim.x))
	return margens


func _ready() -> void:
	%BotaoJogar.pressed.connect(opcao_escolhida.emit.bind("Jogar"))
	%BotaoConfiguracoes.pressed.connect(opcao_escolhida.emit.bind("Configurações"))
	%BotaoCreditos.pressed.connect(opcao_escolhida.emit.bind("Créditos"))
	%Rodape.text = Versao.atual()
	get_viewport().size_changed.connect(_ajustar)
	_ajustar()


func _ajustar() -> void:
	var tela := get_viewport_rect().size
	var margens := margens_seguras(tela, DisplayServer.window_get_size(), _area_segura_na_janela())
	for lado: String in margens:
		_area_segura.add_theme_constant_override(lado, margens[lado])

	var logo := retangulo_do_logo(tela, _fundo.texture.get_size())
	var x0 := maxf(logo.position.x, FOLGA_LATERAL_PLACA)
	var x1 := minf(logo.end.x, tela.x - FOLGA_LATERAL_PLACA)
	var y0 := maxf(logo.position.y, margens["margin_top"])
	_placa.position = Vector2(x0, y0)
	_placa.size = Vector2(x1 - x0, logo.end.y - y0)
	_ajustar_titulo()


## Área segura do aparelho em pixels da janela (a do sistema vem em pixels da tela).
func _area_segura_na_janela() -> Rect2i:
	var janela := Rect2i(Vector2i.ZERO, DisplayServer.window_get_size())
	var segura := DisplayServer.get_display_safe_area()
	segura.position -= DisplayServer.window_get_position()
	return segura.intersection(janela)


## Diminui a fonte do título até o texto caber inteiro na placa.
func _ajustar_titulo() -> void:
	var bordas := _placa.get_theme_stylebox("panel").get_minimum_size()
	bordas += _titulo.get_theme_stylebox("normal").get_minimum_size()
	var espaco := _placa.size - bordas
	var fonte := _titulo.get_theme_font("font")
	var tamanho := TAMANHO_MAXIMO_TITULO
	while tamanho > TAMANHO_MINIMO_TITULO:
		var texto := fonte.get_string_size(_titulo.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho)
		if texto.x <= espaco.x and texto.y <= espaco.y:
			break
		tamanho -= 1
	_titulo.add_theme_font_size_override("font_size", tamanho)
