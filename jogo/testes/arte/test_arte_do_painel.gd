extends GutTest
## A arte do painel do castelo (pedido do John, #300): os arquivos estão no projeto, com a medida certa,
## e a importação não borra nem comprime (sem perda, sem mipmaps e sem a troca para compressão de GPU).
## Os nomes são o contrato com a tela: o painel do castelo e os ícones carregam as artes por eles.
## Registro de origem em `res://arte/LEIAME.md`, seção `painel/`.

const PASTA := "res://arte/painel/"
const RETRATO := Vector2i(128, 128)
const ICONE := Vector2i(32, 32)

## O arqueiro tem dois (#302): o da linha (de aço) e o da última evolução (de bronze).
const RETRATOS := ["retrato_troia_infantaria.png", "retrato_troia_arqueiro.png", "retrato_troia_arqueiro_elite.png",
		"retrato_troia_cavalaria.png"]
const MOLDURAS := {
	"moldura_do_painel.png": Vector2i(256, 256),
	"moldura_da_carta.png": Vector2i(164, 218),
	"moldura_da_carta_borda.png": Vector2i(164, 218),
}
## Os que a issue pede (atributos, abas e cabeçalho) e os de apoio do mesmo conjunto.
const ICONES := [
	"icone_vida.png", "icone_ataque.png", "icone_defesa.png", "icone_velocidade.png",
	"icone_treinar.png", "icone_evoluir_castelo.png", "icone_melhorias.png", "icone_castelo.png",
	"icone_emblema_infantaria.png", "icone_emblema_arqueiro.png", "icone_emblema_cavalaria.png",
	"icone_comida.png", "icone_ouro.png", "icone_favor.png", "icone_cadeado.png", "icone_fechar.png",
	"icone_mais.png", "icone_tropa.png", "icone_alcance.png", "icone_tempo.png",
	"icone_ataque_espadas.png", "icone_defesa_hoplita.png", "icone_treinar_elmo_de_frente.png",
	"icone_castelo_com_torres.png", "icone_melhorias_bigorna.png", "icone_castelo_brasao.png",
]


func _medidas() -> Dictionary:
	var medidas := MOLDURAS.duplicate()
	for nome in RETRATOS:
		medidas[nome] = RETRATO
	for nome in ICONES:
		medidas[nome] = ICONE
	return medidas


func test_cada_arte_esta_no_projeto_com_a_medida_certa() -> void:
	var medidas := _medidas()
	for nome in medidas:
		var textura := load(PASTA + nome) as Texture2D
		assert_not_null(textura, "%s: não carregou" % nome)
		if textura != null:
			assert_eq(Vector2i(textura.get_size()), medidas[nome], nome)


func test_a_pasta_nao_tem_arte_fora_da_lista() -> void:
	var medidas := _medidas()
	for arquivo in DirAccess.get_files_at(PASTA):
		if arquivo.ends_with(".png"):
			assert_true(medidas.has(arquivo), "%s: arte sem medida neste teste" % arquivo)


func test_a_importacao_nao_borra_nem_comprime() -> void:
	for nome in _medidas():
		var cfg := ConfigFile.new()
		assert_eq(cfg.load(PASTA + nome + ".import"), OK, "%s: falta o .import (rode o Godot com --import)" % nome)
		assert_eq(cfg.get_value("params", "compress/mode", -1), 0, "%s: compressão sem perda" % nome)
		assert_false(cfg.get_value("params", "mipmaps/generate", true), "%s: sem mipmaps" % nome)
		assert_eq(cfg.get_value("params", "detect_3d/compress_to", -1), 0, "%s: sem troca para compressão de GPU" % nome)


func test_retratos_e_icones_tem_fundo_transparente_e_desenho() -> void:
	for nome in RETRATOS + ICONES:
		var imagem := Image.new()
		assert_eq(imagem.load_png_from_buffer(FileAccess.get_file_as_bytes(PASTA + nome)), OK, nome)
		assert_eq(imagem.get_pixel(0, 0).a, 0.0, "%s: o canto de cima é transparente" % nome)
		assert_false(imagem.is_invisible(), "%s: tem desenho" % nome)
