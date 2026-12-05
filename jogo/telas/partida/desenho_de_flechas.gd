class_name DesenhoDeFlechas
extends Node3D
## Mostra as flechas em voo (GDD §11.7): uma caixa fina por projétil, virada para o alvo. Não há
## evento de flecha: a tela lê `partida.projeteis.em_voo` a cada quadro e reposiciona tudo. Peças
## reaproveitadas; as que sobram ficam escondidas. Sem MultiMesh (ver `DesenhoDeInimigos`).

const TAMANHO := Vector3(0.3, 0.3, 1.8)
const COR := Color(1, 0.95, 0.6)
## Altura do centro da flecha: no ar, acima das cabeças dos inimigos (1,5 u no maior).
const ALTURA := 1.5

var _mapa: Mapa
var _pecas: Array[MeshInstance3D] = []
## Reaproveitados a cada quadro (limpos antes de usar): sem alocação por quadro. As unidades só
## são indexadas quando alguma flecha (do arqueiro inimigo) mira uma unidade.
var _alvos: Dictionary = {}
var _unidades: Dictionary = {}
var _malha: BoxMesh
var _material: StandardMaterial3D


func montar(mapa: Mapa) -> void:
	_mapa = mapa
	_malha = BoxMesh.new()
	_malha.size = TAMANHO
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.albedo_color = COR


## `inimigos` e as unidades das `tropas` são quem está em campo: dão o ponto do alvo de cada flecha
## (a da torre e a do arqueiro do jogador miram um inimigo; a do arqueiro inimigo, uma unidade, que
## pode ter o mesmo id de um inimigo). Flecha cujo alvo não está lá não é desenhada (a partida a
## tira de `em_voo` no passo seguinte).
func atualizar(em_voo: Array[Projetil], inimigos: Array[Inimigo], tropas: Array[Tropa] = []) -> void:
	var usadas := 0
	if not em_voo.is_empty():
		_alvos.clear()
		for inimigo in inimigos:
			_alvos[inimigo.id] = inimigo
		_unidades.clear()
		var unidades_indexadas := false
		for projetil in em_voo:
			var ponto: Vector2
			if projetil.lado_do_alvo == FichaUnidade.Lado.JOGADOR:
				if not unidades_indexadas:
					for tropa in tropas:
						for unidade in tropa.unidades:
							_unidades[unidade.id] = unidade
					unidades_indexadas = true
				var unidade: Unidade = _unidades.get(projetil.alvo)
				if unidade == null:
					continue
				ponto = unidade.pos
			else:
				var alvo: Inimigo = _alvos.get(projetil.alvo)
				if alvo == null:
					continue
				ponto = _mapa.ponto_do(alvo)
			_posicionar(_peca(usadas), projetil.pos, ponto)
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


func _peca(indice: int) -> MeshInstance3D:
	while _pecas.size() <= indice:
		var peca := MeshInstance3D.new()
		peca.name = "Flecha%d" % _pecas.size()
		peca.mesh = _malha
		peca.material_override = _material
		add_child(peca)
		_pecas.append(peca)
	return _pecas[indice]
