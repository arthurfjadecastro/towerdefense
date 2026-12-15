class_name DesenhoDeFlechas
extends Node3D
## Mostra as flechas em voo (GDD §11.7): uma caixa fina por projétil, virada para o alvo. Não há
## evento de flecha: a tela lê `partida.projeteis.em_voo` a cada quadro e reposiciona tudo. Peças
## reaproveitadas; as que sobram ficam escondidas. Sem MultiMesh (ver `DesenhoDeInimigos`).
## Com a `textura` (#264: `arte/projeteis/flecha.png`, ponta para a direita), a flecha é um plano
## deitado com o desenho, no lugar da caixa; o comprimento continua no eixo z da peça. Com a arte:
## - cada origem tem a flecha dela (a do arqueiro do jogador, a da torre e a do arqueiro inimigo);
## - a flecha voa em arco, com a ponta subindo e descendo (só desenho: a posição no chão é a do projétil);
## - a que sai de `em_voo` parada no ponto do alvo chegou, e deixa um impacto curto ali. A que perde
##   o alvo (ele saiu de campo) é tirada sem se mexer e some sem impacto. A que é lançada e chega no
##   mesmo passo (alvo a menos de um passo) a tela nunca vê: fica sem impacto.

const TAMANHO := Vector3(0.3, 0.3, 1.8)
const COR := Color(1, 0.95, 0.6)
## Altura do centro da flecha: no ar, acima das cabeças dos inimigos (1,5 u no maior).
const ALTURA := 1.5
const ARTE_DA_FLECHA := "res://arte/projeteis/flecha.png"
const ARTE_DA_FLECHA_DA_TORRE := "res://arte/projeteis/flecha_da_torre.png"
const ARTE_DA_FLECHA_DO_INIMIGO := "res://arte/projeteis/flecha_do_inimigo.png"
const ARTE_DO_IMPACTO := "res://arte/projeteis/impacto.png"
## O plano da flecha desenhada: largura e comprimento, em unidades do mapa.
const TAMANHO_DA_ARTE := Vector2(0.3, 1.4)
## De quem é a flecha, para a arte: do arqueiro do jogador, da torre ou do arqueiro inimigo.
enum Origem { JOGADOR, TORRE, INIMIGO }
## O arco do voo: quanto a flecha sobe no meio do caminho, por unidade de distância do tiro, e o teto.
const ARCO_POR_DISTANCIA := 0.12
const ARCO_MAXIMO := 1.2
## O máximo que a ponta sobe ou desce. A flecha é um plano deitado e a câmera olha de cima, inclinada:
## mais que isto, voando para longe da câmera, ela ficaria de perfil e sumiria.
const INCLINACAO_MAXIMA := PI / 6.0
## O impacto: a altura do centro (o corpo do alvo), a largura em unidades do mapa e o ritmo, em
## quadros por segundo de jogo. A arte é uma tira de quadros quadrados.
const ALTURA_DO_IMPACTO := 1.0
const TAMANHO_DO_IMPACTO := 1.3
const QUADROS_DO_IMPACTO_POR_SEGUNDO := 16.0
## Folga na conta do quadro do impacto.
const FOLGA := 0.0001

## A arte da flecha; nula, a caixa de antes (os testes montam sem ela).
var textura: Texture2D
## A da torre e a do arqueiro inimigo; nulas, vale a `textura`.
var textura_da_torre: Texture2D
var textura_do_inimigo: Texture2D
## A tira do impacto; nula, sem impacto.
var textura_do_impacto: Texture2D
## Com a arte das torres: a flecha da torre sai do arqueiro do topo e desce até a altura de sempre.
var desenho_de_torres: DesenhoDeTorres

var _pecas: Array[MeshInstance3D] = []
var _malha: Mesh
## O material de cada `Origem` (com uma textura só, o mesmo nas três).
var _materiais: Array[StandardMaterial3D] = []
var _origens: Array[int] = []
## As flechas vistas no último `atualizar` e no anterior, por id: a flecha e o ponto desenhado do
## alvo dela. Dois dicionários que se revezam, para não criar um por quadro.
var _vistas: Dictionary = {}
var _vistas_antes: Dictionary = {}
## As peças de impacto e quando cada uma começou (tempo de jogo).
var _impactos: Array[Sprite3D] = []
var _inicios_dos_impactos: Array[float] = []


func montar() -> void:
	_materiais.clear()
	if textura == null:
		var caixa := BoxMesh.new()
		caixa.size = TAMANHO
		_malha = caixa
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = COR
		for origem in Origem.size():
			_materiais.append(material)
		return
	# Plano deitado (normal para cima): x é a largura, z o comprimento.
	var plano := PlaneMesh.new()
	plano.size = TAMANHO_DA_ARTE
	_malha = plano
	var comum := _material_da_arte(textura)
	_materiais.append(comum)
	_materiais.append(comum if textura_da_torre == null else _material_da_arte(textura_da_torre))
	_materiais.append(comum if textura_do_inimigo == null else _material_da_arte(textura_do_inimigo))


## A arte tem a ponta para a direita; girada aqui, a ponta vai para +z, para onde a peça aponta.
func _material_da_arte(arte: Texture2D) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var imagem := arte.get_image()
	imagem.rotate_90(CLOCKWISE)
	material.albedo_texture = ImageTexture.create_from_image(imagem)
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


static func origem_de(projetil: Projetil) -> Origem:
	if projetil.lado_do_alvo == FichaUnidade.Lado.JOGADOR:
		return Origem.INIMIGO
	if projetil.fonte == Fonte.Tipo.TORRE:
		return Origem.TORRE
	return Origem.JOGADOR


## Uma peça por flecha em voo, virada para o `ponto_do_alvo` que a partida gravou no passo. A partida
## já tira de `em_voo` a flecha cujo alvo saiu de campo. Com o `desenho` dos inimigos, a flecha em
## inimigo aponta para a peça desenhada dele (que pode estar espalhada em volta do ponto real).
## `agora` é o tempo de jogo das animações (`AnimacaoDaUnidade.tempo_de_jogo`), para o impacto.
func atualizar(em_voo: Array[Projetil], desenho: DesenhoDeInimigos = null, agora := 0.0) -> void:
	var usadas := 0
	var com_impacto := textura_do_impacto != null
	if com_impacto:
		var troca := _vistas_antes
		_vistas_antes = _vistas
		_vistas = troca
		_vistas.clear()
	for projetil in em_voo:
		var alvo := projetil.ponto_do_alvo
		if desenho != null and projetil.lado_do_alvo == FichaUnidade.Lado.INIMIGO:
			var desenhado := desenho.ponto_desenhado(projetil.alvo)
			if desenhado != Vector3.INF:
				alvo = Vector2(desenhado.x, desenhado.z)
		var peca := _peca(usadas)
		var origem := origem_de(projetil)
		if _origens[usadas] != origem:
			_origens[usadas] = origem
			peca.material_override = _materiais[origem]
		_posicionar(peca, projetil.pos, alvo)
		var do_arqueiro := Vector3.INF
		if projetil.fonte == Fonte.Tipo.TORRE and desenho_de_torres != null:
			do_arqueiro = desenho_de_torres.ponto_de_saida_da_flecha(projetil.origem, projetil.id)
		if textura != null or do_arqueiro != Vector3.INF:
			_voar(peca, projetil, alvo, do_arqueiro)
		if com_impacto:
			_vistas[projetil.id] = [projetil, Vector3(alvo.x, ALTURA_DO_IMPACTO, alvo.y)]
		usadas += 1
	for i in range(usadas, _pecas.size()):
		_pecas[i].visible = false
	if com_impacto:
		# Primeiro os que acabaram saem, para as peças deles servirem aos que começam agora.
		_tocar_impactos(agora)
		for id in _vistas_antes:
			if _vistas.has(id):
				continue
			# Saiu de `em_voo`. O núcleo põe no ponto do alvo a flecha que chega e não mexe na que
			# perdeu o alvo: é o que separa as duas, mesmo que a tela tenha pulado passos.
			var flecha: Projetil = _vistas_antes[id][0]
			if flecha.pos.is_equal_approx(flecha.ponto_do_alvo):
				_comecar_impacto(_vistas_antes[id][1], agora)


func pecas_visiveis() -> int:
	var total := 0
	for peca in _pecas:
		if peca.visible:
			total += 1
	return total


func posicao_da_peca(indice: int) -> Vector3:
	return _pecas[indice].position


func origem_da_peca(indice: int) -> Origem:
	return _origens[indice] as Origem


func material_da_peca(indice: int) -> Material:
	return _pecas[indice].material_override


func impactos_visiveis() -> int:
	var total := 0
	for impacto in _impactos:
		if impacto.visible:
			total += 1
	return total


func pecas_de_impacto() -> int:
	return _impactos.size()


## O `indice`-ésimo impacto visível.
func posicao_do_impacto(indice: int) -> Vector3:
	return _impacto_visivel(indice).position


func quadro_do_impacto(indice: int) -> int:
	var impacto := _impacto_visivel(indice)
	return roundi(impacto.region_rect.position.x / impacto.region_rect.size.x)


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
	peca.rotation = Vector3(0.0, 0.0 if de.is_equal_approx(para) else atan2(para.x - de.x, para.y - de.y), 0.0)
	peca.visible = true


## O voo de quem não fica só sobre o ponto do projétil, na proporção do caminho já feito (de `origem`
## até `pos`, do total até o alvo). A flecha da torre sai do arco do arqueiro do topo (`do_arqueiro`)
## e desce até a altura de sempre no alvo. Com a arte, toda flecha sobe no arco e a ponta acompanha;
## a caixa (sem a arte) não faz arco nem inclina. Só desenho.
func _voar(peca: MeshInstance3D, projetil: Projetil, alvo: Vector2, do_arqueiro: Vector3) -> void:
	var feito := projetil.origem.distance_to(projetil.pos)
	var total := feito + projetil.pos.distance_to(alvo)
	var t := 1.0 if total <= 0.0 else feito / total
	var chegada := Vector3(alvo.x, ALTURA, alvo.y)
	var ponto := Vector3(projetil.pos.x, ALTURA, projetil.pos.y)
	var descida := 0.0
	if do_arqueiro != Vector3.INF:
		ponto = do_arqueiro.lerp(chegada, t)
		descida = chegada.y - do_arqueiro.y
		var rumo := chegada - ponto
		if Vector2(rumo.x, rumo.z).length_squared() > 0.0001:
			peca.rotation.y = atan2(rumo.x, rumo.z)
	if textura == null:
		peca.position = ponto
		return
	var arco := minf(total * ARCO_POR_DISTANCIA, ARCO_MAXIMO)
	ponto.y += arco * 4.0 * t * (1.0 - t)
	peca.position = ponto
	if total > 0.0:
		var subida := descida + arco * 4.0 * (1.0 - 2.0 * t)
		# Girar em x positivo abaixa a ponta (+z): para subir, negativo.
		peca.rotation.x = -clampf(atan2(subida, total), -INCLINACAO_MAXIMA, INCLINACAO_MAXIMA)


func _comecar_impacto(ponto: Vector3, agora: float) -> void:
	var livre := -1
	for i in _impactos.size():
		if not _impactos[i].visible:
			livre = i
			break
	if livre < 0:
		var impacto := Sprite3D.new()
		impacto.name = "Impacto%d" % _impactos.size()
		PecaDeArte.configurar(impacto)
		impacto.centered = true
		impacto.texture = textura_do_impacto
		impacto.region_enabled = true
		impacto.pixel_size = TAMANHO_DO_IMPACTO / textura_do_impacto.get_height()
		add_child(impacto)
		_impactos.append(impacto)
		_inicios_dos_impactos.append(agora)
		livre = _impactos.size() - 1
	_inicios_dos_impactos[livre] = agora
	var lado := textura_do_impacto.get_height()
	_impactos[livre].region_rect = Rect2(0, 0, lado, lado)
	_impactos[livre].position = ponto
	_impactos[livre].visible = true


## Cada impacto toca os quadros da tira uma vez e some.
func _tocar_impactos(agora: float) -> void:
	var lado := textura_do_impacto.get_height()
	var quantos := textura_do_impacto.get_width() / lado
	for i in _impactos.size():
		var impacto := _impactos[i]
		if not impacto.visible:
			continue
		var quadro := floori((agora - _inicios_dos_impactos[i]) * QUADROS_DO_IMPACTO_POR_SEGUNDO + FOLGA)
		if quadro >= quantos or quadro < 0:
			impacto.visible = false
			continue
		var regiao := Rect2(quadro * lado, 0, lado, lado)
		if impacto.region_rect != regiao:
			impacto.region_rect = regiao


func _impacto_visivel(indice: int) -> Sprite3D:
	var visto := 0
	for impacto in _impactos:
		if impacto.visible:
			if visto == indice:
				return impacto
			visto += 1
	return null


func _peca(indice: int) -> MeshInstance3D:
	while _pecas.size() <= indice:
		var peca := MeshInstance3D.new()
		peca.name = "Flecha%d" % _pecas.size()
		peca.mesh = _malha
		peca.material_override = _materiais[Origem.JOGADOR]
		add_child(peca)
		_pecas.append(peca)
		_origens.append(Origem.JOGADOR)
	return _pecas[indice]
