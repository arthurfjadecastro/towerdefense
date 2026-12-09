extends "res://testes/apoio/base_de_tela.gd"

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const ArteDeTeste := preload("res://testes/apoio/arte_de_teste.gd")

const PONTO := Vector3(3, 0, -2)

var aquecimento: AquecimentoDosMateriais


func before_each() -> void:
	aquecimento = add_child_autofree(AquecimentoDosMateriais.new())


func _sprites() -> Array[Sprite3D]:
	var lista: Array[Sprite3D] = []
	for filho in aquecimento.get_children():
		if filho is Sprite3D:
			lista.append(filho)
	return lista


func _caixas() -> Array[MeshInstance3D]:
	var lista: Array[MeshInstance3D] = []
	for filho in aquecimento.get_children():
		if filho is MeshInstance3D:
			lista.append(filho)
	return lista


## O corpo que apaga só aparece na primeira morte; o primeiro desenho dele compila o shader. A peça
## de aquecimento é um corpo de verdade (mesma configuração, com uma folha), visível e de alfa 0.
func test_desenha_um_corpo_invisivel_configurado_como_o_corpo_de_verdade() -> void:
	var folhas := ArteDeTeste.folhas()
	aquecimento.montar(folhas, PONTO)
	var sprites := _sprites()
	assert_eq(sprites.size(), 1)
	var peca := sprites[0]
	var corpo := PecaDeArte.nova(true)
	assert_eq(peca.transparent, corpo.transparent)
	assert_eq(peca.alpha_cut, corpo.alpha_cut)
	assert_eq(peca.billboard, corpo.billboard)
	assert_eq(peca.shaded, corpo.shaded)
	assert_eq(peca.texture_filter, corpo.texture_filter)
	assert_eq(peca.double_sided, corpo.double_sided)
	assert_true(peca.region_enabled)
	assert_not_null(peca.texture)
	assert_eq(peca.texture, folhas.arte(FolhasDasUnidades.LADO_DO_INIMIGO, FichaUnidade.Linha.INFANTARIA)
			.textura(AnimacaoDaUnidade.Estado.MORRER, DirecaoDaArte.SUL))
	assert_gt(peca.region_rect.size.x, 0.0)
	# Pintada como o corpo de quem morre: o primeiro quadro do `morrer`, com os pés no ponto.
	var arte := folhas.arte(FolhasDasUnidades.LADO_DO_INIMIGO, FichaUnidade.Linha.INFANTARIA)
	var animacao := AnimacaoDaUnidade.new(1, arte, 0.0, Vector2.ZERO, 0, 0.0)
	animacao.morrer(0.0)
	PecaDeArte.pintar(corpo, arte, animacao, 0.0, folhas.tamanho_do_pixel_da_arte())
	assert_eq(peca.region_rect, corpo.region_rect)
	assert_eq(peca.offset, corpo.offset)
	assert_eq(peca.pixel_size, corpo.pixel_size)
	assert_eq(peca.modulate.a, 0.0, "não aparece na tela")
	assert_true(peca.visible, "tem de ser desenhada")
	assert_eq(peca.position, PONTO)
	corpo.free()


## A travessia vermelha (alfa 0,85) é o primeiro material transparente sem luz que aparece na luta;
## antes da arte, o castelo-caixa translúcido já o compilava ao montar.
func test_desenha_uma_caixa_invisivel_com_o_material_da_travessia_dos_avisos() -> void:
	var fase := Fabrica.fase_de_teste()
	var avisos := add_child_autofree(DesenhoDosAvisos.new()) as DesenhoDosAvisos
	avisos.montar(fase)
	var da_travessia := (avisos.get_node("TravessiaVermelha0") as MeshInstance3D).material_override as StandardMaterial3D
	aquecimento.montar(ArteDeTeste.folhas(), PONTO)
	var caixas := _caixas()
	assert_eq(caixas.size(), 1)
	var material := caixas[0].material_override as StandardMaterial3D
	assert_eq(material.shading_mode, da_travessia.shading_mode)
	assert_eq(material.transparency, da_travessia.transparency)
	assert_eq(material.albedo_color.a, 0.0, "não aparece na tela")
	assert_true(caixas[0].visible)
	assert_eq(caixas[0].position, PONTO)


func test_sem_folha_aquece_so_o_material_dos_avisos() -> void:
	aquecimento.montar(FolhasDasUnidades.vazias(), PONTO)
	assert_eq(_sprites().size(), 0)
	assert_eq(_caixas().size(), 1)


## Some depois de `QUADROS` quadros: o primeiro `_process` vem antes do primeiro desenho.
func test_some_depois_de_alguns_quadros() -> void:
	aquecimento.montar(ArteDeTeste.folhas(), PONTO)
	for _i in AquecimentoDosMateriais.QUADROS - 1:
		aquecimento._process(0.016)
	assert_false(aquecimento.is_queued_for_deletion(), "ainda não foi desenhado o bastante")
	aquecimento._process(0.016)
	assert_true(aquecimento.is_queued_for_deletion())
