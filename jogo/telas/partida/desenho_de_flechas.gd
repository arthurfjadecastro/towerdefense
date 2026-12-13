class_name DesenhoDeFlechas
extends Node3D
## Mostra as flechas em voo (GDD §11.7): uma caixa fina por projétil, virada para o alvo. Não há
## evento de flecha: a tela lê `partida.projeteis.em_voo` a cada quadro e reposiciona tudo. Peças
## reaproveitadas; as que sobram ficam escondidas. Sem MultiMesh (ver `DesenhoDeInimigos`).
## Com a `textura` (#264, provisória: `arte/projeteis/flecha.png`, ponta para a direita), a flecha é
## um plano deitado com o desenho, no lugar da caixa; o comprimento continua no eixo z da peça.

const TAMANHO := Vector3(0.3, 0.3, 1.8)
const COR := Color(1, 0.95, 0.6)
## Altura do centro da flecha: no ar, acima das cabeças dos inimigos (1,5 u no maior).
const ALTURA := 1.5
const ARTE_DA_FLECHA := "res://arte/projeteis/flecha.png"
## O plano da flecha desenhada: largura e comprimento, em unidades do mapa.
const TAMANHO_DA_ARTE := Vector2(0.3, 1.4)

## A arte da flecha; nula, a caixa de antes (os testes montam sem ela).
var textura: Texture2D
## Com a arte das torres: a flecha da torre sai do arqueiro do topo e desce até a altura de sempre.
var desenho_de_torres: DesenhoDeTorres

var _pecas: Array[MeshInstance3D] = []
var _malha: Mesh
var _material: StandardMaterial3D


func montar() -> void:
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if textura == null:
		var caixa := BoxMesh.new()
		caixa.size = TAMANHO
		_malha = caixa
		_material.albedo_color = COR
		return
	# Plano deitado (normal para cima): x é a largura, z o comprimento. A arte tem a ponta para a
	# direita; girada aqui, a ponta vai para +z, para onde a peça aponta.
	var plano := PlaneMesh.new()
	plano.size = TAMANHO_DA_ARTE
	_malha = plano
	var imagem := textura.get_image()
	imagem.rotate_90(CLOCKWISE)
	_material.albedo_texture = ImageTexture.create_from_image(imagem)
	_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED


## Uma peça por flecha em voo, virada para o `ponto_do_alvo` que a partida gravou no passo. A partida
## já tira de `em_voo` a flecha cujo alvo saiu de campo. Com o `desenho` dos inimigos, a flecha em
## inimigo aponta para a peça desenhada dele (que pode estar espalhada em volta do ponto real).
func atualizar(em_voo: Array[Projetil], desenho: DesenhoDeInimigos = null) -> void:
	var usadas := 0
	for projetil in em_voo:
		var alvo := projetil.ponto_do_alvo
		if desenho != null and projetil.lado_do_alvo == FichaUnidade.Lado.INIMIGO:
			var desenhado := desenho.ponto_desenhado(projetil.alvo)
			if desenhado != Vector3.INF:
				alvo = Vector2(desenhado.x, desenhado.z)
		var peca := _peca(usadas)
		_posicionar(peca, projetil.pos, alvo)
		if projetil.fonte == Fonte.Tipo.TORRE and desenho_de_torres != null:
			_sair_do_arqueiro(peca, projetil, alvo)
		usadas += 1
	for i in range(usadas, _pecas.size()):
		_pecas[i].visible = false


func pecas_visiveis() -> int:
	var total := 0
	for peca in _pecas:
		if peca.visible:
			total += 1
	return total


func posicao_da_peca(indice: int) -> Vector3:
	return _pecas[indice].position


func cor_da_peca(indice: int) -> Color:
	return (_pecas[indice].material_override as StandardMaterial3D).albedo_color


func tamanho_da_peca(indice: int) -> Vector3:
	return (_pecas[indice].mesh as BoxMesh).size


func rotacao_da_peca(indice: int) -> float:
	return _pecas[indice].rotation.y


## Para onde aponta o comprimento da caixa (o eixo z dela), no mundo.
func frente_da_peca(indice: int) -> Vector3:
	return _pecas[indice].global_transform.basis.z.normalized()


func _posicionar(peca: MeshInstance3D, de: Vector2, para: Vector2) -> void:
	peca.position = Vector3(de.x, ALTURA, de.y)
	# Sobre o alvo não há direção: a flecha fica na horizontal padrão (a peça é reaproveitada e
	# herdaria a rotação de outra flecha).
	peca.rotation.y = 0.0 if de.is_equal_approx(para) else atan2(para.x - de.x, para.y - de.y)
	peca.visible = true


## A flecha da torre vai do arco do arqueiro do topo até a altura de sempre no alvo, na proporção do
## caminho já feito (de `origem` até `pos`, do total até o alvo). Só desenho.
func _sair_do_arqueiro(peca: MeshInstance3D, projetil: Projetil, alvo: Vector2) -> void:
	var saida := desenho_de_torres.ponto_de_saida_da_flecha(projetil.origem, projetil.id)
	if saida == Vector3.INF:
		return
	var feito := projetil.origem.distance_to(projetil.pos)
	var total := feito + projetil.pos.distance_to(alvo)
	var t := 1.0 if total <= 0.0 else feito / total
	var chegada := Vector3(alvo.x, ALTURA, alvo.y)
	var ponto := saida.lerp(chegada, t)
	peca.position = ponto
	var rumo := chegada - ponto
	if Vector2(rumo.x, rumo.z).length_squared() > 0.0001:
		peca.rotation.y = atan2(rumo.x, rumo.z)


func _peca(indice: int) -> MeshInstance3D:
	while _pecas.size() <= indice:
		var peca := MeshInstance3D.new()
		peca.name = "Flecha%d" % _pecas.size()
		peca.mesh = _malha
		peca.material_override = _material
		add_child(peca)
		_pecas.append(peca)
	return _pecas[indice]
