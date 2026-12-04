extends GutTest

const CAMINHO := "res://export_presets.cfg"

var _cfg: ConfigFile
var _secao: String = ""

func before_each() -> void:
	_cfg = ConfigFile.new()
	_cfg.load(CAMINHO)
	_secao = ""
	for s in _cfg.get_sections():
		if _cfg.get_value(s, "name", "") == "Web":
			_secao = s
			break

func _opcao(chave: String) -> Variant:
	return _cfg.get_value(_secao + ".options", chave, null)

func test_preset_web_existe() -> void:
	assert_ne(_secao, "", "preset 'Web' não encontrado em export_presets.cfg")

func test_plataforma_web() -> void:
	assert_eq(_cfg.get_value(_secao, "platform", ""), "Web")

func test_inclui_arquivo_de_commit() -> void:
	var filtro: String = _cfg.get_value(_secao, "include_filter", "")
	assert_string_contains(filtro, "compartilhado/versao/commit.txt")

func test_caminho_de_exportacao() -> void:
	assert_eq(_cfg.get_value(_secao, "export_path", ""), "../build/web/index.html")

func test_sem_threads() -> void:
	assert_eq(_opcao("variant/thread_support"), false)

func test_pwa_ligado() -> void:
	assert_eq(_opcao("progressive_web_app/enabled"), true)

func test_pwa_tela_cheia() -> void:
	assert_eq(_opcao("progressive_web_app/display"), 0)

func test_pwa_retrato() -> void:
	assert_eq(_opcao("progressive_web_app/orientation"), 2)

func test_pwa_sem_cabecalhos_de_isolamento() -> void:
	assert_eq(_opcao("progressive_web_app/ensure_cross_origin_isolation_headers"), false)
