class_name DesenhoDaSelecao
extends Node3D
## O que a seleção de tropa mostra no chão (GDD §11.1): o raio da tropa selecionada, um disco
## translúcido, e o caminho da última ordem, uma faixa fina. Só desenha: quem decide é a
## `SelecaoDeTropa`. Sem MultiMesh; materiais sem luz.
##
## Sobre o mapa pintado (#255) o véu sozinho some: a borda dele ganha um aro opaco, na cor do véu, e o
## caminho, um contorno escuro dos lados, cada um na mesma malha da peça (`ContornoEscuro`).

const COR_DO_RAIO := Color(1, 1, 1, 0.22)
const COR_DO_CAMINHO := Color(1, 0.9, 0.2, 0.8)
const LARGURA_DO_CAMINHO := 0.4
const ESPESSURA := 0.02
## Alturas do centro das peças: acima das rotas (0,01), da área do castelo e da borda dela (0,022 e 0,026) e dos
## pontos de torre, e o caminho um fio acima do raio.
const Y_DO_RAIO := 0.04
const Y_DO_CAMINHO := 0.06
const SEGMENTOS_DO_DISCO := 48
## O aro da borda do raio: a cor do véu, opaca (largura e folga em `ContornoEscuro`).
const COR_DO_ARO := Color(COR_DO_RAIO, 1.0)
## A malha de cada faixa do caminho tem 1 u de comprimento e a faixa a estica pela escala; a escala não
## pode ser zero (dois pontos iguais), então fica no mínimo este comprimento.
const COMPRIMENTO_MINIMO_DA_FAIXA := 0.001

var _raio: MeshInstance3D
## A forma do disco (raio, espessura, lados); a malha desenhada é ela com o aro (`ContornoEscuro`).
var _malha_do_raio: CylinderMesh
var _caminho: Node3D
var _faixas: Array[MeshInstance3D] = []
var _malha_do_caminho: ArrayMesh
var _material_do_caminho: StandardMaterial3D
var _pontos := PackedVector2Array()
## O último raio e centro gravados: a malha só é regerada quando o raio muda, o disco só se move
## quando o centro muda (a seleção chama a cada quadro).
var _raio_gravado := -1.0
var _centro_gravado := Vector2.INF
var _regeracoes := 0
var _reposicionamentos := 0


func _init() -> void:
	_malha_do_raio = CylinderMesh.new()
	_malha_do_raio.height = ESPESSURA
	_malha_do_raio.radial_segments = SEGMENTOS_DO_DISCO
	_malha_do_raio.rings = 1
	_raio = MeshInstance3D.new()
	_raio.name = "Raio"
	_raio.material_override = ContornoEscuro.material(true)
	_raio.visible = false
	add_child(_raio)
	_malha_do_caminho = ContornoEscuro.caixa_com_trilhos(Vector3(LARGURA_DO_CAMINHO, ESPESSURA, 1.0), COR_DO_CAMINHO)
	_material_do_caminho = ContornoEscuro.material(true)
	_caminho = Node3D.new()
	_caminho.name = "Caminho"
	add_child(_caminho)


func mostrar_raio(centro_no_mapa: Vector2, raio: float) -> void:
	if raio != _raio_gravado:
		_raio_gravado = raio
		_malha_do_raio.top_radius = raio
		_malha_do_raio.bottom_radius = raio
		_raio.mesh = ContornoEscuro.disco_com_aro(_malha_do_raio, COR_DO_RAIO, COR_DO_ARO)
		_regeracoes += 1
	if centro_no_mapa != _centro_gravado:
		_centro_gravado = centro_no_mapa
		_raio.position = Vector3(centro_no_mapa.x, Y_DO_RAIO, centro_no_mapa.y)
		_reposicionamentos += 1
	if not _raio.visible:
		_raio.visible = true


func esconder_raio() -> void:
	_raio.visible = false


## Quantas vezes a malha do disco foi regerada (só quando o raio muda; os testes conferem).
func regeracoes_do_raio() -> int:
	return _regeracoes


## Quantas vezes o disco foi movido (só quando o centro muda).
func reposicionamentos_do_raio() -> int:
	return _reposicionamentos


func raio_visivel() -> bool:
	return _raio.visible


func raio_mostrado() -> float:
	return _malha_do_raio.top_radius


func centro_do_raio() -> Vector2:
	return Vector2(_raio.position.x, _raio.position.z)


## Uma faixa por trecho entre pontos seguidos; as peças são reaproveitadas. Menos de dois
## pontos não têm o que desenhar.
func mostrar_caminho(pontos: PackedVector2Array) -> void:
	_pontos = pontos if pontos.size() >= 2 else PackedVector2Array()
	var trechos := maxi(_pontos.size() - 1, 0)
	while _faixas.size() < trechos:
		_faixas.append(_nova_faixa(_faixas.size()))
	for i in _faixas.size():
		var faixa := _faixas[i]
		if i >= trechos:
			faixa.visible = false
			continue
		var de := _pontos[i]
		var ate := _pontos[i + 1]
		faixa.scale.z = maxf(de.distance_to(ate), COMPRIMENTO_MINIMO_DA_FAIXA)
		faixa.position = Vector3((de.x + ate.x) / 2.0, Y_DO_CAMINHO, (de.y + ate.y) / 2.0)
		faixa.rotation.y = atan2(ate.x - de.x, ate.y - de.y)
		faixa.visible = true


func esconder_caminho() -> void:
	_pontos = PackedVector2Array()
	for faixa in _faixas:
		faixa.visible = false


func caminho_visivel() -> bool:
	return not _pontos.is_empty()


func pontos_do_caminho() -> PackedVector2Array:
	return _pontos


func _nova_faixa(indice: int) -> MeshInstance3D:
	var faixa := MeshInstance3D.new()
	faixa.name = "Faixa%d" % indice
	faixa.mesh = _malha_do_caminho
	faixa.material_override = _material_do_caminho
	faixa.visible = false
	_caminho.add_child(faixa)
	return faixa
