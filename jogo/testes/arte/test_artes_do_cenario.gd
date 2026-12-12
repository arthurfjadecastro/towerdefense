extends GutTest
## As artes do cenário pintado da praia (#255): estão no projeto, com a medida certa, e a importação
## não muda nenhum pixel (sem perda, sem mipmaps e sem a troca para compressão de GPU ao aparecer num
## material 3D). Registro de origem em `res://arte/cenarios/praia_de_troia/LEIAME.md`.

const PASTA := "res://arte/cenarios/praia_de_troia/"
const LADO_MAXIMO := 2048

## Tipos de arte, pelo uso:
## - "sprite": figura com fundo transparente; segue as artes de hoje (`fix_alpha_border` ligado, que só
##   mexe na cor dos pixels transparentes);
## - "chao": a pintura projetada; o jogo descarta a transparência, e a importação não pode mexer em nada;
## - "dados": a máscara da água; os canais são números, não cor;
## - "ladrilho": as ondinhas da água; os tons de cinza são degraus lidos pelo shader.
const ARTES := {
	"chao.png": {"medida": Vector2i(760, 2040), "tipo": "chao"},
	"castelo.png": {"medida": Vector2i(163, 69), "tipo": "sprite"},
	"disco_do_ponto_de_torre.png": {"medida": Vector2i(38, 38), "tipo": "sprite"},
	"tocha.png": {"medida": Vector2i(24, 40), "tipo": "sprite"},
	"tenda_a.png": {"medida": Vector2i(64, 52), "tipo": "sprite"},
	"tenda_b.png": {"medida": Vector2i(64, 52), "tipo": "sprite"},
	"agua_mascara.png": {"medida": Vector2i(392, 956), "tipo": "dados"},
	"agua_rio.png": {"medida": Vector2i(64, 32), "tipo": "ladrilho"},
	"agua_queda.png": {"medida": Vector2i(32, 64), "tipo": "ladrilho"},
}

## Tipos em que a imagem importada tem de ser igual ao PNG em todos os bytes, até nos pixels transparentes.
const TIPOS_EXATOS := ["chao", "dados", "ladrilho"]


func _importacao(nome: String) -> ConfigFile:
	var cfg := ConfigFile.new()
	var erro := cfg.load(PASTA + nome + ".import")
	assert_eq(erro, OK, "%s: falta o .import (rode o Godot com --import)" % nome)
	return cfg


## O PNG lido direto do arquivo, sem passar pela importação.
func _imagem_do_arquivo(nome: String) -> Image:
	var bytes := FileAccess.get_file_as_bytes(PASTA + nome)
	var imagem := Image.new()
	if bytes.is_empty() or imagem.load_png_from_buffer(bytes) != OK:
		return null
	imagem.convert(Image.FORMAT_RGBA8)
	return imagem


## A imagem como o jogo a recebe, depois da importação.
func _imagem_importada(nome: String) -> Image:
	if not ResourceLoader.exists(PASTA + nome):
		return null
	var textura := load(PASTA + nome) as Texture2D
	if textura == null:
		return null
	var imagem := textura.get_image()
	imagem.convert(Image.FORMAT_RGBA8)
	return imagem


func test_cada_arte_existe_com_a_medida_da_tabela() -> void:
	for nome: String in ARTES:
		assert_true(FileAccess.file_exists(PASTA + nome), "%s: o arquivo não está no projeto" % nome)
		var medida: Vector2i = ARTES[nome]["medida"]
		var do_arquivo := _imagem_do_arquivo(nome)
		assert_not_null(do_arquivo, "%s: o PNG não abriu" % nome)
		if do_arquivo != null:
			assert_eq(do_arquivo.get_size(), medida, "%s: medida do PNG" % nome)
		var textura: Texture2D = load(PASTA + nome) as Texture2D if ResourceLoader.exists(PASTA + nome) else null
		assert_not_null(textura, "%s: a textura importada não carregou" % nome)
		if textura != null:
			assert_eq(textura.get_size(), Vector2(medida), "%s: medida da textura" % nome)


func test_nenhum_lado_passa_de_2048() -> void:
	for nome: String in ARTES:
		var medida: Vector2i = ARTES[nome]["medida"]
		assert_lte(maxi(medida.x, medida.y), LADO_MAXIMO, "%s: lado maior que %d" % [nome, LADO_MAXIMO])
		var imagem := _imagem_do_arquivo(nome)
		assert_not_null(imagem, "%s: o PNG não abriu" % nome)
		if imagem != null:
			assert_lte(maxi(imagem.get_width(), imagem.get_height()), LADO_MAXIMO, nome)


## A regra do projeto (`res://arte/LEIAME.md`) e o que a web pede: sem perda, sem mipmaps e
## `detect_3d/compress_to=0` explícito (o padrão, 1, troca para compressão de GPU quando a textura
## aparece num material 3D salvo, o que estraga as cores da pintura e os números da máscara).
func test_importacao_sem_perda_sem_mipmaps_sem_troca_no_3d() -> void:
	for nome: String in ARTES:
		var cfg := _importacao(nome)
		assert_eq(cfg.get_value("remap", "importer", ""), "texture", "%s: importador" % nome)
		assert_eq(cfg.get_value("params", "compress/mode", -1), 0, "%s: compress/mode" % nome)
		assert_eq(cfg.get_value("params", "mipmaps/generate", true), false, "%s: mipmaps/generate" % nome)
		assert_eq(cfg.get_value("params", "detect_3d/compress_to", -1), 0, "%s: detect_3d/compress_to" % nome)
		assert_eq(cfg.get_value("params", "process/size_limit", -1), 0, "%s: process/size_limit" % nome)


## Nada na importação mexe nos canais: sem troca de canal, sem pré-multiplicar o alfa e, fora dos
## sprites, sem `fix_alpha_border`. O "tratar como cor" (sRGB) não é parâmetro da importação no Godot 4:
## é o uso que decide, e o shader não pode declarar a máscara com `source_color` (ver o LEIAME do cenário).
func test_importacao_nao_mexe_nos_canais() -> void:
	for nome: String in ARTES:
		var cfg := _importacao(nome)
		var tipo: String = ARTES[nome]["tipo"]
		assert_eq(cfg.get_value("params", "process/channel_remap/red", -1), 0, "%s: canal vermelho" % nome)
		assert_eq(cfg.get_value("params", "process/channel_remap/green", -1), 1, "%s: canal verde" % nome)
		assert_eq(cfg.get_value("params", "process/channel_remap/blue", -1), 2, "%s: canal azul" % nome)
		assert_eq(cfg.get_value("params", "process/channel_remap/alpha", -1), 3, "%s: canal alfa" % nome)
		assert_eq(cfg.get_value("params", "process/premult_alpha", true), false, "%s: premult_alpha" % nome)
		assert_eq(cfg.get_value("params", "compress/normal_map", -1), 0, "%s: normal_map" % nome)
		assert_eq(
			cfg.get_value("params", "process/fix_alpha_border", -1), tipo == "sprite",
			"%s: fix_alpha_border (ligado só nos sprites)" % nome)


## A pintura, a máscara e os ladrilhos saem da importação iguais ao PNG em todos os bytes.
func test_importacao_nao_muda_a_pintura_nem_os_dados() -> void:
	for nome: String in ARTES:
		if ARTES[nome]["tipo"] not in TIPOS_EXATOS:
			continue
		var do_arquivo := _imagem_do_arquivo(nome)
		var importada := _imagem_importada(nome)
		assert_not_null(do_arquivo, "%s: o PNG não abriu" % nome)
		assert_not_null(importada, "%s: a textura importada não carregou" % nome)
		if do_arquivo == null or importada == null:
			continue
		assert_eq(importada.get_size(), do_arquivo.get_size(), "%s: medida" % nome)
		assert_true(importada.get_data() == do_arquivo.get_data(),
			"%s: a importação mudou bytes da imagem" % nome)


## Nos sprites, nenhum pixel visível muda de cor; os transparentes continuam transparentes (o
## `fix_alpha_border` só muda a cor escondida deles).
func test_importacao_nao_muda_a_cor_dos_sprites() -> void:
	for nome: String in ARTES:
		if ARTES[nome]["tipo"] != "sprite":
			continue
		var do_arquivo := _imagem_do_arquivo(nome)
		var importada := _imagem_importada(nome)
		assert_not_null(do_arquivo, "%s: o PNG não abriu" % nome)
		assert_not_null(importada, "%s: a textura importada não carregou" % nome)
		if do_arquivo == null or importada == null:
			continue
		var visiveis_mudados := 0
		var alfas_mudados := 0
		var visiveis := 0
		for y in do_arquivo.get_height():
			for x in do_arquivo.get_width():
				var antes := do_arquivo.get_pixel(x, y)
				var depois := importada.get_pixel(x, y)
				if antes.a8 != depois.a8:
					alfas_mudados += 1
				if antes.a8 > 0:
					visiveis += 1
					if antes != depois:
						visiveis_mudados += 1
		assert_gt(visiveis, 0, "%s: nenhum pixel visível" % nome)
		assert_eq(visiveis_mudados, 0, "%s: pixels visíveis com a cor mudada" % nome)
		assert_eq(alfas_mudados, 0, "%s: pixels com o alfa mudado" % nome)
