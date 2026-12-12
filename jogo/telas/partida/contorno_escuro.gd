class_name ContornoEscuro
extends RefCounted
## O contorno fino que deixa legível o que se desenha no chão por cima do mapa (#255): sobre a grama, a
## terra e a água da pintura, a cor de um traço ou de um véu pode sumir; um contorno escuro aparece sobre
## os três (razão de contraste de 3 para 1 ou mais, `test_legibilidade_sobre_o_cenario.gd`). Vale com e
## sem cenário: o caminho liso também ganha o contorno.
##
## As malhas são planas, em y = 0 do nó, e ficam do lado de fora da peça que contornam (não se sobrepõem
## a ela): postas no plano de cima da peça, não brigam com ela no desenho. Só funções estáticas.

## A cor escura dos contornos de nome da montagem (`LugaresDaMontagem`), a mesma paleta.
const COR := LugaresDaMontagem.COR_DO_CONTORNO_DO_NOME
## A largura do contorno, em u (uns 3 px na tela de 1080 de largura).
const LARGURA := 0.15
const LADOS_DO_ANEL := 48
## O nome do nó do contorno, filho da peça contornada.
const NOME := "Contorno"


## O material do contorno: sem luz, opaco, visto dos dois lados.
static func material(cor: Color = COR) -> StandardMaterial3D:
	var novo := StandardMaterial3D.new()
	novo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	novo.cull_mode = BaseMaterial3D.CULL_DISABLED
	novo.albedo_color = cor
	return novo


## O nó do contorno, já filho de `peca`, a `y` acima do centro dela (o plano de cima da peça).
static func em(peca: Node3D, malha: Mesh, material_do_contorno: Material, y: float) -> MeshInstance3D:
	var no := MeshInstance3D.new()
	no.name = NOME
	no.mesh = malha
	no.material_override = material_do_contorno
	no.position = Vector3(0, y, 0)
	peca.add_child(no)
	return no


## Um retângulo vazado em volta de uma peça de `tamanho` (x, z), centrado na origem.
static func moldura(tamanho: Vector2, largura := LARGURA) -> ArrayMesh:
	var dentro := tamanho / 2.0
	var fora := dentro + Vector2.ONE * largura
	var vertices := PackedVector3Array()
	# Dois lados compridos (de ponta a ponta, por fora) e duas tampas entre eles.
	for lado in [-1.0, 1.0]:
		_retangulo(vertices, Vector2(lado * dentro.x, -fora.y), Vector2(lado * fora.x, fora.y))
		_retangulo(vertices, Vector2(-dentro.x, lado * dentro.y), Vector2(dentro.x, lado * fora.y))
	return _malha(vertices)


## Duas faixas dos lados (em x) de uma peça de largura `largura_da_peca` e `comprimento` (em z), sem
## tampas nas pontas: para o que se emenda com o vizinho (caminho, linha, travessia).
static func trilhos(largura_da_peca: float, comprimento: float, largura := LARGURA) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var meia := largura_da_peca / 2.0
	for lado in [-1.0, 1.0]:
		_retangulo(vertices, Vector2(lado * meia, -comprimento / 2.0), Vector2(lado * (meia + largura), comprimento / 2.0))
	return _malha(vertices)


## Um anel de `raio_de_dentro` a `raio_de_fora`, centrado na origem.
static func anel(raio_de_dentro: float, raio_de_fora: float) -> ArrayMesh:
	var malha := ArrayMesh.new()
	acrescentar_anel(malha, raio_de_dentro, raio_de_fora)
	return malha


## Acrescenta à `malha` uma superfície com o anel (para anéis de cores diferentes na mesma peça).
static func acrescentar_anel(malha: ArrayMesh, raio_de_dentro: float, raio_de_fora: float,
		material_do_anel: Material = null) -> void:
	var vertices := PackedVector3Array()
	for passo in LADOS_DO_ANEL:
		var de := Vector2.from_angle(TAU * passo / LADOS_DO_ANEL)
		var ate := Vector2.from_angle(TAU * (passo + 1) / LADOS_DO_ANEL)
		for ponto in [de * raio_de_fora, ate * raio_de_fora, ate * raio_de_dentro,
				de * raio_de_fora, ate * raio_de_dentro, de * raio_de_dentro]:
			vertices.append(Vector3(ponto.x, 0, ponto.y))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if material_do_anel != null:
		malha.surface_set_material(malha.get_surface_count() - 1, material_do_anel)


static func _retangulo(vertices: PackedVector3Array, a: Vector2, b: Vector2) -> void:
	for ponto in [Vector2(a.x, a.y), Vector2(b.x, a.y), Vector2(b.x, b.y),
			Vector2(a.x, a.y), Vector2(b.x, b.y), Vector2(a.x, b.y)]:
		vertices.append(Vector3(ponto.x, 0, ponto.y))


static func _malha(vertices: PackedVector3Array) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return malha
