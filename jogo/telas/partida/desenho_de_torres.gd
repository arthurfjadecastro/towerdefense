class_name DesenhoDeTorres
extends Node3D
## Mostra as torres construídas (GDD §9) e o raio da que está com o card aberto. A altura e a cor
## da torre mostram o nível: é a "mudança visual" que o GDD §13 pede a cada evolução. Mesmo molde
## do `DesenhoDeTropas`: uma peça por torre, reaproveitada; as que sobram ficam escondidas. Sem
## MultiMesh (ver `DesenhoDeInimigos`); materiais sem luz.
##
## Com a `arte` (#264), cada torre é um sprite do nível, com um arqueiro no topo, atrás do
## parapeito da frente: ele olha para o alvo da torre e faz o `atacar` a cada disparo (a tela vê a
## `espera` da torre subir, como nas unidades). Sem a arte, o cilindro de antes.
##
## Sobre o mapa pintado (#255) o véu do raio sozinho some: a borda de cada véu ganha um aro opaco, na cor
## dele, na mesma malha do véu, como o raio da tropa (`DesenhoDaSelecao`, `ContornoEscuro`).

const RAIO_DA_TORRE := 1.2
## Quantas vezes o pixel da arte da torre é maior que o das unidades (#264, pedido do John: a torre
## parecia pequena perto dos arqueiros do topo). Com 1,6 a base do nível 1 cobre o disco do ponto e o
## arqueiro (1,8 u) tem 38% da altura da torre de nível 1. O arqueiro do topo fica do tamanho das unidades.
const ESCALA_DA_TORRE := 1.6
## Altura e cor por nível (base, 1ª e 2ª evolução). Nível acima do último usa o último. Com a arte, a
## altura desenhada: 76, 102 e 128 px no pixel da torre (`ESCALA_DA_TORRE`).
const ALTURAS := [4.8, 6.4, 8.0]
const CORES := [Color(0.36, 0.3, 0.24), Color(0.52, 0.36, 0.16), Color(0.8, 0.6, 0.14)]
const COR_DO_RAIO := Color(1, 1, 1, 0.18)
## O raio do próximo nível é um disco mais claro e levemente quente, sob o do nível atual.
const COR_DO_RAIO_DO_PROXIMO := Color(1, 0.97, 0.75, 0.16)
const ESPESSURA := 0.02
## Acima das rotas (0,01), da área do castelo e da borda dela (0,022 e 0,026) e do raio da tropa (0,04); abaixo do caminho (0,06).
const Y_DO_RAIO_DO_PROXIMO := 0.045
const Y_DO_RAIO := 0.05
const SEGMENTOS_DO_DISCO := 48
const COR_DO_ARO := Color(COR_DO_RAIO, 1.0)
const COR_DO_ARO_DO_PROXIMO := Color(COR_DO_RAIO_DO_PROXIMO, 1.0)
## O arqueiro e o parapeito da frente vão um pouco na direção da câmera, para ficarem na frente do corpo
## (os três são sprites virados para ela, no mesmo ponto).
const AVANCO_DO_ARQUEIRO := 0.15
const AVANCO_DA_FRENTE := 0.3
## Para o toque (`VistaDoMapa.area_da_torre_na_tela`): a meia largura de cada nível na arte de
## `arte/torres/` (47, 62 e 84 px no pixel da torre) e quanto o arqueiro passa do topo, em unidades do
## mapa.
const MEIAS_LARGURAS_DESENHADAS := [1.47, 1.94, 2.63]
const ARQUEIRO_ACIMA_DO_TOPO := 1.3
## A altura do arco acima dos pés do arqueiro do topo, de onde sai a flecha da torre.
const ALTURA_DO_ARCO := 1.0
## Arqueiros no topo: um por flecha do disparo do nível (`FichaNivelTorre.flechas_por_disparo`), até
## este máximo, lado a lado com este espaço entre eles (pedido do John, #264).
const MAXIMO_DE_ARQUEIROS := 3
const ESPACO_ENTRE_ARQUEIROS := 0.7
## Vida que a animação do arqueiro do topo vê: fixa (ele não toma dano).
const VIDA_DO_ARQUEIRO := 1.0

## A arte das torres e das unidades (o arqueiro do topo); sem a das torres, os cilindros.
var arte: ArteDasTorres
var folhas: FolhasDasUnidades
## Para virar o arqueiro do topo para a peça desenhada do alvo.
var desenho_de_inimigos: DesenhoDeInimigos
## Reserva para a torre sem ficha própria (`Torre.ficha`): quantas flechas cada nível dispara (= quantos
## arqueiros no topo). Nula: um. A catapulta (#275) não é desenhada aqui: é do `DesenhoDeCatapultas`.
var ficha: FichaTorre

var _pecas: Array[MeshInstance3D] = []
## Com a arte: por torre, o corpo, o arqueiro e o parapeito da frente; e a animação do arqueiro, por id.
var _corpos: Array[Sprite3D] = []
## `MAXIMO_DE_ARQUEIROS` por torre: os da torre i começam em i × MAXIMO_DE_ARQUEIROS.
var _arqueiros: Array[Sprite3D] = []
## Quantos arqueiros cada torre mostra.
var _quantos_arqueiros: Array[int] = []
var _frentes: Array[Sprite3D] = []
var _animacoes: Dictionary = {}
## O "para cima" e o "para a câmera" da câmera no último quadro (os dos sprites).
var _para_cima := Vector3.UP
var _para_a_camera := Vector3(0, 0, 1)
## O tamanho do pixel do corpo da torre `i` (`ESCALA_DA_TORRE` já aplicada).
var _pixels: Array[float] = []
var _alturas: Array[float] = []
## O alto de cada torre, onde ficam os arqueiros ou a catapulta (#275).
var _topos: Array[Vector3] = []
## O nível e o ponto em que cada peça foi pintada, para só mexer no que mudou.
var _niveis: Array[int] = []
var _pontos: Array[Vector2] = []
## Quantas vezes uma malha foi alterada (cada alteração a regera): os testes conferem que não
## sobe quando nada mudou.
var _regeracoes := 0
var _raio_pintado := 0.0
var _raio_do_proximo_pintado := 0.0
var _materiais: Array[StandardMaterial3D] = []
var _raio: MeshInstance3D
## As formas dos discos (raio, espessura, lados); a malha desenhada é a forma com o aro.
var _malha_do_raio: CylinderMesh
var _raio_do_proximo: MeshInstance3D
var _malha_do_raio_do_proximo: CylinderMesh


func _init() -> void:
	for nivel in ALTURAS.size():
		_materiais.append(_material(CORES[nivel]))
	_malha_do_raio = _novo_disco()
	_raio = _nova_peca("Raio", null, ContornoEscuro.material(true))
	_malha_do_raio_do_proximo = _novo_disco()
	_raio_do_proximo = _nova_peca("RaioDoProximo", null, ContornoEscuro.material(true))


static func meia_largura_desenhada(nivel: int) -> float:
	return MEIAS_LARGURAS_DESENHADAS[clampi(nivel, 0, MEIAS_LARGURAS_DESENHADAS.size() - 1)]


## Altura da torre no nível; acima do último, a do último.
static func altura_do_nivel(nivel: int) -> float:
	return ALTURAS[clampi(nivel, 0, ALTURAS.size() - 1)]


## Só mexe na peça (e na malha dela) quando a torre mudou de nível ou de ponto. `agora` é o tempo de
## jogo das animações (`AnimacaoDaUnidade.tempo_de_jogo`).
func atualizar(torres: Array[Torre], agora := 0.0) -> void:
	if arte != null:
		_atualizar_com_arte(torres, agora)
		return
	for i in torres.size():
		var torre := torres[i]
		var nivel := clampi(torre.nivel, 0, ALTURAS.size() - 1)
		var peca := _peca(i)
		if _niveis[i] != nivel:
			_niveis[i] = nivel
			_alturas[i] = ALTURAS[nivel]
			(peca.mesh as CylinderMesh).height = _alturas[i]
			_regeracoes += 1
			peca.material_override = _materiais[nivel]
		if _pontos[i] != torre.pos:
			_pontos[i] = torre.pos
			peca.position = Vector3(torre.pos.x, _alturas[i] / 2.0, torre.pos.y)
		elif not is_equal_approx(peca.position.y, _alturas[i] / 2.0):
			peca.position.y = _alturas[i] / 2.0
		if not peca.visible:
			peca.visible = true
	for i in range(torres.size(), _pecas.size()):
		if _pecas[i].visible:
			_pecas[i].visible = false


## Mostra o raio da torre e, se houver, o do próximo nível (`raio_do_proximo` 0 = não há).
## Só mexe na malha quando o raio mudou.
func mostrar_raio(centro_no_mapa: Vector2, raio: float, raio_do_proximo: float = 0.0) -> void:
	_raio_pintado = _pintar_disco(_raio, _malha_do_raio, COR_DO_RAIO, COR_DO_ARO, centro_no_mapa, raio,
			Y_DO_RAIO, _raio_pintado)
	if raio_do_proximo > 0.0:
		_raio_do_proximo_pintado = _pintar_disco(_raio_do_proximo, _malha_do_raio_do_proximo,
				COR_DO_RAIO_DO_PROXIMO, COR_DO_ARO_DO_PROXIMO, centro_no_mapa, raio_do_proximo,
				Y_DO_RAIO_DO_PROXIMO, _raio_do_proximo_pintado)
	elif _raio_do_proximo.visible:
		_raio_do_proximo.visible = false


func esconder_raio() -> void:
	_raio.visible = false
	_raio_do_proximo.visible = false


## O alto da torre no ponto `pos_da_torre` (onde fica a catapulta, #275): com a arte, onde ficariam os
## pés dos arqueiros; sem ela, o topo do cilindro. `Vector3.INF` sem torre ali.
func topo_da_torre(pos_da_torre: Vector2) -> Vector3:
	for i in mini(_pontos.size(), _topos.size()):
		if _pontos[i].is_equal_approx(pos_da_torre) and (arte != null or _pecas[i].visible):
			if arte == null:
				return Vector3(pos_da_torre.x, _alturas[i], pos_da_torre.y)
			return _topos[i]
	return Vector3.INF


## Com a arte: o tamanho do pixel do corpo da torre no ponto `pos_da_torre`, o que a catapulta (#275) usa
## também; 0 sem a arte ou sem torre ali.
func pixel_da_torre(pos_da_torre: Vector2) -> float:
	if arte == null:
		return 0.0
	for i in mini(_pontos.size(), _pixels.size()):
		if _pontos[i].is_equal_approx(pos_da_torre):
			return _pixels[i]
	return 0.0


## O "para cima" e o "para a câmera" dos sprites no último quadro.
func para_cima() -> Vector3:
	return _para_cima


func para_a_camera() -> Vector3:
	return _para_a_camera


func regeracoes() -> int:
	return _regeracoes


func pecas_visiveis() -> int:
	var total := 0
	for peca in _pecas:
		if peca.visible:
			total += 1
	for corpo in _corpos:
		if corpo.visible:
			total += 1
	return total


func posicao_da_peca(indice: int) -> Vector2:
	if arte != null:
		return _pontos[indice]
	return Vector2(_pecas[indice].position.x, _pecas[indice].position.z)


## Com a arte: de onde a flecha da torre no ponto `pos_da_torre` sai na tela, o arco de um dos arqueiros
## do topo (acima dos pés dele, no "para cima" da câmera): o de número `id_da_flecha` módulo os arqueiros
## da torre, e as flechas de um disparo, de ids seguidos, saem uma de cada. `Vector3.INF` sem a arte ou
## sem torre ali.
func ponto_de_saida_da_flecha(pos_da_torre: Vector2, id_da_flecha := 0) -> Vector3:
	if arte == null:
		return Vector3.INF
	for i in mini(_pontos.size(), _quantos_arqueiros.size()):
		var quantos := _quantos_arqueiros[i]
		if quantos > 0 and _pontos[i].is_equal_approx(pos_da_torre):
			var arqueiro := _arqueiros[i * MAXIMO_DE_ARQUEIROS + id_da_flecha % quantos]
			return arqueiro.position + _para_cima * ALTURA_DO_ARCO
	return Vector3.INF


## Com a arte: quantos arqueiros a torre `indice` mostra no topo.
func arqueiros_da_peca(indice: int) -> int:
	return _quantos_arqueiros[indice]


## Com a arte: o sprite do corpo, do arqueiro do topo e do parapeito da torre `indice`.
func corpo_da_peca(indice: int) -> Sprite3D:
	return _corpos[indice]


func arqueiro_da_peca(indice: int, qual := 0) -> Sprite3D:
	return _arqueiros[indice * MAXIMO_DE_ARQUEIROS + qual]


func frente_da_peca(indice: int) -> Sprite3D:
	return _frentes[indice]


## A animação do arqueiro `qual` do topo da torre de id `id_da_torre`, ou nula.
func animacao_do_arqueiro(id_da_torre: int, qual := 0) -> AnimacaoDaUnidade:
	return _animacoes.get(id_da_torre * MAXIMO_DE_ARQUEIROS + qual)


func altura_da_peca(indice: int) -> float:
	return _alturas[indice]


func cor_da_peca(indice: int) -> Color:
	return (_pecas[indice].material_override as StandardMaterial3D).albedo_color


## O meio da largura da torre: o raio do cilindro ou, com a arte, metade da largura do corpo desenhado.
func raio_da_peca(indice: int) -> float:
	if arte != null:
		var corpo := _corpos[indice]
		return corpo.texture.get_width() * corpo.pixel_size / 2.0
	return (_pecas[indice].mesh as CylinderMesh).top_radius


func raio_visivel() -> bool:
	return _raio.visible


func raio_mostrado() -> float:
	return _malha_do_raio.top_radius


func raio_do_proximo_visivel() -> bool:
	return _raio_do_proximo.visible


func raio_do_proximo_mostrado() -> float:
	return _malha_do_raio_do_proximo.top_radius


func centro_do_raio() -> Vector2:
	return Vector2(_raio.position.x, _raio.position.z)


## A cor do véu (a malha a guarda como cor por vértice, em 8 bits: `ContornoEscuro.em_8_bits`).
func cor_do_raio() -> Color:
	return COR_DO_RAIO


func cor_do_raio_do_proximo() -> Color:
	return COR_DO_RAIO_DO_PROXIMO


func _peca(indice: int) -> MeshInstance3D:
	while _pecas.size() <= indice:
		var malha := CylinderMesh.new()
		malha.top_radius = RAIO_DA_TORRE
		malha.bottom_radius = RAIO_DA_TORRE
		malha.radial_segments = 24
		malha.rings = 1
		var peca := _nova_peca("Torre%d" % _pecas.size(), malha, _materiais[0])
		peca.visible = true
		_pecas.append(peca)
		_alturas.append(0.0)
		_niveis.append(-1)
		_pontos.append(Vector2.INF)
		_topos.append(Vector3.INF)
	return _pecas[indice]


func _atualizar_com_arte(torres: Array[Torre], agora: float) -> void:
	var tamanho := folhas.tamanho_do_pixel_da_arte() if folhas != null else \
			FolhasDasUnidades.ALTURA_DA_INFANTARIA / FolhasDasUnidades.ALTURA_VISIVEL_DE_RESERVA
	var arte_do_arqueiro := folhas.arte(FolhasDasUnidades.LADO_DO_JOGADOR, FichaUnidade.Linha.ARQUEIRO) \
			if folhas != null else null
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	var para_a_camera := Vector3(0, 0, 1)
	# O sprite virado para a câmera sobe no "para cima" dela, não no do mundo: o topo da torre
	# desenhada fica ali (com a câmera inclinada, subir no mundo dá menos na tela).
	var para_cima := Vector3.UP
	if camera != null:
		para_a_camera = camera.global_basis.z
		para_cima = camera.global_basis.y
	_para_cima = para_cima
	_para_a_camera = para_a_camera
	for i in torres.size():
		var torre := torres[i]
		var nivel := clampi(torre.nivel, 0, arte.niveis() - 1)
		_garantir_sprites(i)
		while _alturas.size() <= i:
			_alturas.append(0.0)
			_niveis.append(-1)
			_pontos.append(Vector2.INF)
			_topos.append(Vector3.INF)
		_niveis[i] = nivel
		_alturas[i] = altura_do_nivel(nivel)
		_pontos[i] = torre.pos
		while _pixels.size() <= i:
			_pixels.append(0.0)
		var chao := Vector3(torre.pos.x, 0.0, torre.pos.y)
		var corpo := _corpos[i]
		var frente := _frentes[i]
		var tamanho_da_torre := tamanho * ESCALA_DA_TORRE
		_pixels[i] = tamanho_da_torre
		_pintar_sprite(corpo, arte.corpos[nivel], arte.base_x[nivel], tamanho_da_torre)
		_pintar_sprite(frente, arte.frentes[nivel], arte.base_x[nivel], tamanho_da_torre)
		if corpo.position != chao:
			corpo.position = chao
		var na_frente := chao + para_a_camera * AVANCO_DA_FRENTE
		if frente.position != na_frente:
			frente.position = na_frente
		var quantos := 0
		if arte_do_arqueiro != null:
			quantos = 1
			var da_torre := torre.ficha if torre.ficha != null else ficha
			if da_torre != null and not da_torre.niveis.is_empty():
				quantos = clampi(da_torre.niveis[clampi(torre.nivel, 0, da_torre.niveis.size() - 1)].flechas_por_disparo,
						1, MAXIMO_DE_ARQUEIROS)
		# A torre da catapulta (#275, pedido do John): o mesmo corpo, sem arqueiros; a catapulta fica no
		# topo, desenhada pelo `DesenhoDeCatapultas`.
		if _e_catapulta(torre):
			quantos = 0
		_quantos_arqueiros[i] = quantos
		for k in range(quantos, MAXIMO_DE_ARQUEIROS):
			var sobra := _arqueiros[i * MAXIMO_DE_ARQUEIROS + k]
			if sobra.visible:
				sobra.visible = false
		var pes := arte.pes_do_arqueiro[nivel]
		var altura_dos_pes := (arte.alturas[nivel] - pes.y) * tamanho_da_torre
		var no_topo := chao + Vector3((pes.x - arte.base_x[nivel]) * tamanho_da_torre, 0.0, 0.0) + para_cima * altura_dos_pes
		_topos[i] = no_topo
		if quantos == 0:
			continue
		var para_o_alvo := Vector2.ZERO
		if torre.alvo != 0 and desenho_de_inimigos != null:
			para_o_alvo = AnimacaoDoLado.para_o_ponto(torre.pos, desenho_de_inimigos.ponto_desenhado(torre.alvo))
		for k in quantos:
			var arqueiro := _arqueiros[i * MAXIMO_DE_ARQUEIROS + k]
			var chave := torre.id * MAXIMO_DE_ARQUEIROS + k
			var animacao: AnimacaoDaUnidade = _animacoes.get(chave)
			if animacao == null:
				animacao = AnimacaoDaUnidade.new(chave, arte_do_arqueiro, agora, torre.pos, torre.espera,
						VIDA_DO_ARQUEIRO, DirecaoDaArte.NORTE)
				_animacoes[chave] = animacao
			else:
				animacao.observar(agora, torre.pos, para_o_alvo, torre.espera, VIDA_DO_ARQUEIRO)
			PecaDeArte.pintar(arqueiro, arte_do_arqueiro, animacao, agora, tamanho)
			var desvio := (k - (quantos - 1) / 2.0) * ESPACO_ENTRE_ARQUEIROS
			var posicao := no_topo + Vector3(desvio, 0.0, 0.0) + para_a_camera * AVANCO_DO_ARQUEIRO
			if arqueiro.position != posicao:
				arqueiro.position = posicao
			if not arqueiro.visible:
				arqueiro.visible = true
	for i in range(torres.size(), _corpos.size()):
		_esconder_sprites(i)


func _esconder_sprites(i: int) -> void:
	if _corpos[i].visible:
		_corpos[i].visible = false
	if _frentes[i].visible:
		_frentes[i].visible = false
	_quantos_arqueiros[i] = 0
	for k in MAXIMO_DE_ARQUEIROS:
		var arqueiro := _arqueiros[i * MAXIMO_DE_ARQUEIROS + k]
		if arqueiro.visible:
			arqueiro.visible = false


static func _e_catapulta(torre: Torre) -> bool:
	return torre.ficha != null and torre.ficha.lanca_pedras()


## Só grava o que mudou.
func _pintar_sprite(sprite: Sprite3D, textura: Texture2D, base_x: float, tamanho: float) -> void:
	if sprite.texture != textura:
		sprite.texture = textura
		sprite.offset = Vector2(-base_x, 0.0)
		_regeracoes += 1
	if not is_equal_approx(sprite.pixel_size, tamanho):
		sprite.pixel_size = tamanho
	if not sprite.visible:
		sprite.visible = true


func _garantir_sprites(indice: int) -> void:
	while _corpos.size() <= indice:
		var n := _corpos.size()
		_corpos.append(_novo_sprite("CorpoDaTorre%d" % n))
		for k in MAXIMO_DE_ARQUEIROS:
			var arqueiro := _novo_sprite("ArqueiroDaTorre%d_%d" % [n, k])
			arqueiro.region_enabled = true
			_arqueiros.append(arqueiro)
		_frentes.append(_novo_sprite("FrenteDaTorre%d" % n))
		_quantos_arqueiros.append(0)


func _novo_sprite(nome: String) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.name = nome
	PecaDeArte.configurar(sprite)
	sprite.visible = false
	add_child(sprite)
	return sprite


func _nova_peca(nome: String, malha: Mesh, material: Material) -> MeshInstance3D:
	var peca := MeshInstance3D.new()
	peca.name = nome
	peca.mesh = malha
	peca.material_override = material
	peca.visible = false
	add_child(peca)
	return peca


func _novo_disco() -> CylinderMesh:
	var malha := CylinderMesh.new()
	malha.height = ESPESSURA
	malha.radial_segments = SEGMENTOS_DO_DISCO
	malha.rings = 1
	return malha


## Devolve o raio pintado.
func _pintar_disco(peca: MeshInstance3D, malha: CylinderMesh, cor: Color, cor_do_aro: Color, centro: Vector2,
		raio: float, y: float, raio_pintado: float) -> float:
	if not is_equal_approx(raio_pintado, raio):
		malha.top_radius = raio
		malha.bottom_radius = raio
		peca.mesh = ContornoEscuro.disco_com_aro(malha, cor, cor_do_aro)
		_regeracoes += 1
	var posicao := Vector3(centro.x, y, centro.y)
	if peca.position != posicao:
		peca.position = posicao
	if not peca.visible:
		peca.visible = true
	return raio


func _material(cor: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = cor
	return material
