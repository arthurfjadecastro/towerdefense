class_name ContornoEscuro
extends RefCounted
## O contorno fino que deixa legível o que se desenha no chão por cima do mapa (#255): sobre a grama, a
## terra e a água da pintura, a cor de um traço ou de um véu pode sumir; um contorno escuro (ou um aro
## opaco) aparece sobre os três (razão de contraste de 3 para 1 ou mais,
## `test_legibilidade_sobre_o_cenario.gd`). Vale com e sem cenário: o caminho liso também ganha o contorno.
##
## Cada peça é UMA malha: o miolo (a caixa ou o disco de sempre) e o contorno juntos, com a cor por vértice
## (`ARRAY_COLOR`; o material usa a cor do vértice como albedo, em sRGB, como a albedo de sempre). Assim a
## peça continua sendo um nó e uma chamada de desenho. O contorno é plano, no plano de cima da peça e do
## lado de fora dela (não se sobrepõe ao miolo, então não briga com ele no desenho); o aro dos véus fica por
## dentro da borda, `FOLGA_DO_ARO` acima do plano de cima. Só funções estáticas.

## A cor escura dos contornos de nome da montagem (`LugaresDaMontagem`), a mesma paleta.
const COR := LugaresDaMontagem.COR_DO_CONTORNO_DO_NOME
## A largura do contorno, em u (uns 3 px na tela de 1080 de largura).
const LARGURA := 0.15
const LADOS_DO_ANEL := 48
## O aro dos véus de alcance: a largura, por dentro da borda, e quanto ele fica acima do plano de cima do
## disco (que é translúcido e não o esconde).
const LARGURA_DO_ARO := LARGURA
const FOLGA_DO_ARO := 0.002


## O material das peças com contorno: sem luz, a cor do vértice como albedo (sRGB) e, `translucido`, com
## mistura de alfa (o alfa vem do vértice: o miolo de um véu é translúcido, o aro e o contorno não).
static func material(translucido := false) -> StandardMaterial3D:
	var novo := StandardMaterial3D.new()
	novo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	novo.vertex_color_use_as_albedo = true
	novo.vertex_color_is_srgb = true
	if translucido:
		novo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return novo


## Uma caixa de `tamanho` (centrada na origem) na `cor`, com um retângulo vazado em volta, no plano de
## cima dela, na `cor_do_contorno`.
static func caixa_com_moldura(tamanho: Vector3, cor: Color, cor_do_contorno: Color = COR) -> ArrayMesh:
	var partes := _partes()
	_caixa(partes, tamanho, cor)
	var dentro := Vector2(tamanho.x, tamanho.z) / 2.0
	var fora := dentro + Vector2.ONE * LARGURA
	var y := tamanho.y / 2.0
	# Dois lados compridos (de ponta a ponta, por fora) e duas tampas entre eles.
	for lado in [-1.0, 1.0]:
		_retangulo(partes, Vector2(lado * dentro.x, -fora.y), Vector2(lado * fora.x, fora.y), y, cor_do_contorno)
		_retangulo(partes, Vector2(-dentro.x, lado * dentro.y), Vector2(dentro.x, lado * fora.y), y, cor_do_contorno)
	return _malha(partes)


## Uma caixa de `tamanho` (centrada na origem) na `cor`, com uma faixa de cada lado (em x), no plano de
## cima dela, sem tampas nas pontas: para o que se emenda com o vizinho (caminho, linha, travessia).
static func caixa_com_trilhos(tamanho: Vector3, cor: Color, cor_do_contorno: Color = COR) -> ArrayMesh:
	var partes := _partes()
	_caixa(partes, tamanho, cor)
	var meia := tamanho.x / 2.0
	for lado in [-1.0, 1.0]:
		_retangulo(partes, Vector2(lado * meia, -tamanho.z / 2.0), Vector2(lado * (meia + LARGURA), tamanho.z / 2.0),
				tamanho.y / 2.0, cor_do_contorno)
	return _malha(partes)


## O disco do `cilindro` na `cor`, com um aro na `cor_do_aro` por dentro da borda (`LARGURA_DO_ARO`),
## `FOLGA_DO_ARO` acima do plano de cima: o véu de alcance.
static func disco_com_aro(cilindro: CylinderMesh, cor: Color, cor_do_aro: Color) -> ArrayMesh:
	var partes := _partes()
	_juntar(partes, cilindro, cor)
	var raio := cilindro.top_radius
	_anel(partes, maxf(raio - LARGURA_DO_ARO, 0.0), raio, cilindro.height / 2.0 + FOLGA_DO_ARO, cor_do_aro)
	return _malha(partes)


## O disco do `cilindro` na `cor`, com uma borda na `cor_da_borda` por fora dele (`LARGURA`), no plano de
## cima.
static func disco_com_borda(cilindro: CylinderMesh, cor: Color, cor_da_borda: Color = COR) -> ArrayMesh:
	var partes := _partes()
	_juntar(partes, cilindro, cor)
	var raio := cilindro.top_radius
	_anel(partes, raio, raio + LARGURA, cilindro.height / 2.0, cor_da_borda)
	return _malha(partes)


## Anéis planos em y = 0, centrados na origem, cada um `[raio de dentro, raio de fora, cor]`.
static func aneis(faixas: Array) -> ArrayMesh:
	var partes := _partes()
	for faixa: Array in faixas:
		_anel(partes, faixa[0], faixa[1], 0.0, faixa[2])
	return _malha(partes)


## A cor que a malha guarda para `cor`, como ela é lida de volta: a cor por vértice fica em 8 bits por
## canal, arredondada ao nível mais próximo (`_para_guardar`).
static func em_8_bits(cor: Color) -> Color:
	return Color8(roundi(cor.r * 255.0), roundi(cor.g * 255.0), roundi(cor.b * 255.0), roundi(cor.a * 255.0))


## O Godot guarda a cor por vértice em 8 bits e corta a fração: sem isto, 0,89 (226,95) viraria 226, um
## nível abaixo do que a mesma cor dá como albedo (227). Vai o nível arredondado com um quarto de nível a
## mais, para o corte não descer.
static func _para_guardar(cor: Color) -> Color:
	var nivel := func(canal: float) -> float: return (roundf(canal * 255.0) + 0.25) / 255.0
	return Color(nivel.call(cor.r), nivel.call(cor.g), nivel.call(cor.b), nivel.call(cor.a))


## A cor do miolo da peça (o primeiro vértice).
static func cor_do_miolo(malha: Mesh) -> Color:
	return (malha.surface_get_arrays(0)[Mesh.ARRAY_COLOR] as PackedColorArray)[0]


## As cores da peça, sem repetir, na ordem em que aparecem (o miolo primeiro).
static func cores(malha: Mesh) -> Array[Color]:
	var lista: Array[Color] = []
	for cor in malha.surface_get_arrays(0)[Mesh.ARRAY_COLOR] as PackedColorArray:
		if not lista.has(cor):
			lista.append(cor)
	return lista


## Os vértices, as cores e os índices da malha em montagem, em listas comuns (que são passadas por
## referência; as listas compactas dentro de um dicionário seriam copiadas a cada acréscimo).
static func _partes() -> Dictionary:
	return {"vertices": [], "cores": [], "indices": []}


## Junta os triângulos de uma forma pronta do Godot (a mesma geometria e a mesma ordem de sempre).
static func _juntar(partes: Dictionary, forma: PrimitiveMesh, cor: Color) -> void:
	var arrays := forma.get_mesh_arrays()
	var base: int = partes.vertices.size()
	for vertice: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
		partes.vertices.append(vertice)
		partes.cores.append(_para_guardar(cor))
	for indice: int in arrays[Mesh.ARRAY_INDEX]:
		partes.indices.append(base + indice)


static func _caixa(partes: Dictionary, tamanho: Vector3, cor: Color) -> void:
	var caixa := BoxMesh.new()
	caixa.size = tamanho
	_juntar(partes, caixa, cor)


## Um triângulo plano virado para cima (no Godot, a face da frente tem os vértices em sentido horário).
static func _triangulo(partes: Dictionary, a: Vector3, b: Vector3, c: Vector3, cor: Color) -> void:
	if (b - a).cross(c - a).y > 0.0:
		var troca := b
		b = c
		c = troca
	for ponto in [a, b, c]:
		partes.indices.append(partes.vertices.size())
		partes.vertices.append(ponto)
		partes.cores.append(_para_guardar(cor))


static func _retangulo(partes: Dictionary, a: Vector2, b: Vector2, y: float, cor: Color) -> void:
	_triangulo(partes, Vector3(a.x, y, a.y), Vector3(b.x, y, a.y), Vector3(b.x, y, b.y), cor)
	_triangulo(partes, Vector3(a.x, y, a.y), Vector3(b.x, y, b.y), Vector3(a.x, y, b.y), cor)


static func _anel(partes: Dictionary, raio_de_dentro: float, raio_de_fora: float, y: float, cor: Color) -> void:
	for passo in LADOS_DO_ANEL:
		var de := Vector2.from_angle(TAU * passo / LADOS_DO_ANEL)
		var ate := Vector2.from_angle(TAU * (passo + 1) / LADOS_DO_ANEL)
		var pontos: Array[Vector3] = []
		for ponto in [de * raio_de_fora, ate * raio_de_fora, ate * raio_de_dentro, de * raio_de_dentro]:
			pontos.append(Vector3(ponto.x, y, ponto.y))
		_triangulo(partes, pontos[0], pontos[1], pontos[2], cor)
		_triangulo(partes, pontos[0], pontos[2], pontos[3], cor)


static func _malha(partes: Dictionary) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array(partes.vertices)
	arrays[Mesh.ARRAY_COLOR] = PackedColorArray(partes.cores)
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(partes.indices)
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return malha
