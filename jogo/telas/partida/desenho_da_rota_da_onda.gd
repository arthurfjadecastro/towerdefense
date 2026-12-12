class_name DesenhoDaRotaDaOnda
extends Node3D
## A rota de um sinalizador da próxima onda, tracejada no chão (#206): do começo da rota até o portão
## (a rota e a travessia do castelo), no eixo dela. Só desenha: quem decide quando mostrar e esconder é
## a tela. No molde do caminho da `DesenhoDaSelecao`: uma caixa por traço, criadas no primeiro uso e
## reaproveitadas, com a malha e o material (opaco e sem luz, como as rotas) compartilhados. Parado, sem
## MultiMesh e sem trabalho por quadro. Cada traço tem um contorno escuro fino (`ContornoEscuro`, #255): o
## creme some sobre a terra do mapa pintado.

## Comprimento de um traço e o vão entre dois seguidos, em u.
const TRACO := 1.5
const VAO := 1.0
const LARGURA := 0.6
const ESPESSURA := 0.02
## A altura do centro dos traços: acima das rotas e das travessias, abaixo do caminho da seleção (0,06)
## e do marco do portão (0,07).
const ALTURA := 0.045
const COR := Color(0.93, 0.89, 0.72)

## Quantas vezes os traços foram reposicionados (só quando a rota desenhada muda; os testes conferem).
var tracos_refeitos := 0

var _mapa: Mapa
var _malha: BoxMesh
var _material: StandardMaterial3D
var _malha_do_contorno: ArrayMesh
var _material_do_contorno: StandardMaterial3D
var _tracos: Array[MeshInstance3D] = []
## A rota à vista (-1: nada à vista).
var _rota_mostrada := -1
## A rota cujas posições estão nos traços e quantos traços ela usa: mostrar de novo a mesma rota só
## liga os traços, sem refazer as contas.
var _rota_posicionada := -1
var _quantos := 0


func _init() -> void:
	_malha = BoxMesh.new()
	_malha.size = Vector3(LARGURA, ESPESSURA, TRACO)
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.albedo_color = COR
	_malha_do_contorno = ContornoEscuro.moldura(Vector2(LARGURA, TRACO))
	_material_do_contorno = ContornoEscuro.material()


## O mapa da partida: as rotas e o portão vêm dele. Montar de novo esquece a rota que estava à vista.
func montar(mapa: Mapa) -> void:
	_mapa = mapa
	_rota_posicionada = -1
	_quantos = 0
	esconder()


## Traceja a rota `rota`; um índice fora das rotas esconde o que estava à vista.
func mostrar(rota: int) -> void:
	if _mapa == null or rota < 0 or rota >= _mapa.rotas.size():
		esconder()
		return
	if rota == _rota_mostrada:
		return
	if rota != _rota_posicionada:
		_posicionar(rota)
	for i in _tracos.size():
		_tracos[i].visible = i < _quantos
	_rota_mostrada = rota


func esconder() -> void:
	_rota_mostrada = -1
	for traco in _tracos:
		traco.visible = false


## A rota à vista, ou -1.
func rota_mostrada() -> int:
	return _rota_mostrada


func tracos_visiveis() -> int:
	return _quantos if _rota_mostrada >= 0 else 0


## Os centros dos traços à vista, do começo da rota para o portão.
func centros_dos_tracos() -> PackedVector3Array:
	var centros := PackedVector3Array()
	for i in tracos_visiveis():
		centros.append(_tracos[i].position)
	return centros


## Cada trecho reto da linha (os pontos da rota e o portão) recebe quantos traços cabem nele com os
## vãos, centrados no trecho; trecho mais curto que um traço fica sem.
func _posicionar(rota: int) -> void:
	var linha := _linha(rota)
	var usados := 0
	for i in range(linha.size() - 1):
		var de := linha[i]
		var ate := linha[i + 1]
		var comprimento := de.distance_to(ate)
		var quantos := floori((comprimento + VAO) / (TRACO + VAO))
		if quantos <= 0:
			continue
		var direcao := de.direction_to(ate)
		var ocupado := quantos * TRACO + (quantos - 1) * VAO
		var primeiro := (comprimento - ocupado) / 2.0 + TRACO / 2.0
		var angulo := atan2(ate.x - de.x, ate.y - de.y)
		for k in quantos:
			if usados == _tracos.size():
				_tracos.append(_novo_traco(usados))
			var centro := de + direcao * (primeiro + k * (TRACO + VAO))
			var traco := _tracos[usados]
			traco.position = Vector3(centro.x, ALTURA, centro.y)
			traco.rotation.y = angulo
			usados += 1
	_quantos = usados
	_rota_posicionada = rota
	tracos_refeitos += 1


## Os pontos da rota, na ordem do começo para o fim, e o portão.
func _linha(rota: int) -> PackedVector2Array:
	var caminho := _mapa.rotas[rota]
	var linha := PackedVector2Array([caminho.inicio()])
	linha.append_array(caminho.vertices_entre(0.0, caminho.comprimento))
	if caminho.numero_de_pontos() > 1:
		linha.append(caminho.fim())
	linha.append(_mapa.portao)
	return linha


func _novo_traco(indice: int) -> MeshInstance3D:
	var traco := MeshInstance3D.new()
	traco.name = "Traco%d" % indice
	traco.mesh = _malha
	traco.material_override = _material
	traco.visible = false
	add_child(traco)
	ContornoEscuro.em(traco, _malha_do_contorno, _material_do_contorno, ESPESSURA / 2.0)
	return traco
