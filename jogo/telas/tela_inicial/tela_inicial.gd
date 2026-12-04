class_name TelaInicial
extends Control

signal opcao_escolhida(opcao: String)

const MARGEM_VERTICAL := 0.05
const MARGEM_LATERAL := 0.06
# Posição do logo desenhado na arte, em fração da imagem (x0, y0, x1, y1).
const LOGO_NA_ARTE := Rect2(0.12, 0.233, 0.76, 0.19)
const FOLGA_LATERAL_PLACA := 24.0

@onready var _fundo: TextureRect = %Fundo
@onready var _area_segura: MarginContainer = %AreaSegura
@onready var _placa: PanelContainer = %Placa


## Retângulo do logo da arte na tela, para um fundo com `STRETCH_KEEP_ASPECT_COVERED`.
static func retangulo_do_logo(tela: Vector2, arte: Vector2) -> Rect2:
	var escala := maxf(tela.x / arte.x, tela.y / arte.y)
	var tamanho := arte * escala
	var origem := (tela - tamanho) / 2.0
	return Rect2(origem + LOGO_NA_ARTE.position * tamanho, LOGO_NA_ARTE.size * tamanho)


func _ready() -> void:
	%BotaoJogar.pressed.connect(opcao_escolhida.emit.bind("Jogar"))
	%BotaoConfiguracoes.pressed.connect(opcao_escolhida.emit.bind("Configurações"))
	%BotaoCreditos.pressed.connect(opcao_escolhida.emit.bind("Créditos"))
	%Rodape.text = Versao.atual()
	get_viewport().size_changed.connect(_ajustar)
	_ajustar()


func _ajustar() -> void:
	var tela := get_viewport_rect().size
	_area_segura.add_theme_constant_override("margin_top", roundi(tela.y * MARGEM_VERTICAL))
	_area_segura.add_theme_constant_override("margin_bottom", roundi(tela.y * MARGEM_VERTICAL))
	_area_segura.add_theme_constant_override("margin_left", roundi(tela.x * MARGEM_LATERAL))
	_area_segura.add_theme_constant_override("margin_right", roundi(tela.x * MARGEM_LATERAL))

	var logo := retangulo_do_logo(tela, _fundo.texture.get_size())
	var x0 := maxf(logo.position.x, FOLGA_LATERAL_PLACA)
	var x1 := minf(logo.end.x, tela.x - FOLGA_LATERAL_PLACA)
	var y0 := maxf(logo.position.y, tela.y * MARGEM_VERTICAL)
	_placa.position = Vector2(x0, y0)
	_placa.size = Vector2(x1 - x0, logo.end.y - y0)
