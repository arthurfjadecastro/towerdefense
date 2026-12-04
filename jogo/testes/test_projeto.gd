extends GutTest

func test_tamanho_base_retrato():
	assert_eq(ProjectSettings.get_setting("display/window/size/viewport_width"), 1080)
	assert_eq(ProjectSettings.get_setting("display/window/size/viewport_height"), 1920)

func test_esticar_mantem_largura():
	assert_eq(ProjectSettings.get_setting("display/window/stretch/mode"), "canvas_items")
	assert_eq(ProjectSettings.get_setting("display/window/stretch/aspect"), "keep_width")

func test_retrato_travado():
	assert_eq(ProjectSettings.get_setting("display/window/handheld/orientation"), 1)

func test_renderizador_compatibility():
	assert_eq(ProjectSettings.get_setting("rendering/renderer/rendering_method"), "gl_compatibility")

func test_versao_inicial():
	assert_eq(ProjectSettings.get_setting("application/config/version"), "0.1.0")

func test_nome_do_jogo():
	assert_eq(ProjectSettings.get_setting("application/config/name"), "Tower Defense Tactics")
