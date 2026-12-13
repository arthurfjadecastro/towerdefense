class_name DesenhoDeTorres
extends Node3D
## Mostra as torres construídas (GDD §9) e o raio da que está com o card aberto. A altura e a cor
## da torre mostram o nível: é a "mudança visual" que o GDD §13 pede a cada evolução. Mesmo molde
## do `DesenhoDeTropas`: uma peça por torre, reaproveitada; as que sobram ficam escondidas. Sem
## MultiMesh (ver `DesenhoDeInimigos`); materiais sem luz.
##
## Com a `arte` (#264, provisória), cada torre é um sprite do nível, com um arqueiro no topo, atrás do
## parapeito da frente: ele olha para o alvo da torre e faz o `atacar` a cada disparo (a tela vê a
## `espera` da torre subir, como nas unidades). Sem a arte, o cilindro de antes.
##
## Sobre o mapa pintado (#255) o véu do raio sozinho some: a borda de cada véu ganha um aro opaco, na cor
## dele, na mesma malha do véu, como o raio da tropa (`DesenhoDaSelecao`, `ContornoEscuro`).

const RAIO_DA_TORRE := 1.2
## Altura e cor por nível (base, 1ª e 2ª evolução). Nível acima do último usa o último.
const ALTURAS := [3.0, 4.0, 5.0]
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
## Para o toque (`VistaDoMapa.area_da_torre_na_tela`): a meia largura do desenho de cada nível (a das
## ameias, de `arte/torres/`) e quanto o arqueiro passa do topo, em unidades do mapa.
const MEIAS_LARGURAS_DESENHADAS := [1.05, 1.2, 1.85]
const ARQUEIRO_ACIMA_DO_TOPO := 1.3
## A altura do arco acima dos pés do arqueiro do topo, de onde sai a flecha da torre.
const ALTURA_DO_ARCO := 1.0
## Vida que a animação do arqueiro do topo vê: fixa (ele não toma dano).
const VIDA_DO_ARQUEIRO := 1.0

## A arte das torres e das unidades (o arqueiro do topo); sem a das torres, os cilindros.
var arte: ArteDasTorres
var folhas: FolhasDasUnidades
## Para virar o arqueiro do topo para a peça desenhada do alvo.
var desenho_de_inimigos: DesenhoDeInimigos

var _pecas: Array[MeshInstance3D] = []
## Com a arte: por torre, o corpo, o arqueiro e o parapeito da frente; e a animação do arqueiro, por id.
var _corpos: Array[Sprite3D] = []
var _arqueiros: Array[Sprite3D] = []
var _frentes: Array[Sprite3D] = []
var _animacoes: Dictionary = {}
## O "para cima" da câmera no último quadro (o dos sprites).
var _para_cima := Vector3.UP
var _alturas: Array[float] = []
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


## Com a arte: de onde a flecha da torre no ponto `pos_da_torre` sai na tela, o arco do arqueiro do
## topo (acima dos pés dele, no "para cima" da câmera); `Vector3.INF` sem a arte ou sem torre ali.
func ponto_de_saida_da_flecha(pos_da_torre: Vector2) -> Vector3:
	if arte == null:
		return Vector3.INF
	for i in mini(_pontos.size(), _arqueiros.size()):
		if _pontos[i].is_equal_approx(pos_da_torre) and _arqueiros[i].visible:
			return _arqueiros[i].position + _para_cima * ALTURA_DO_ARCO
	return Vector3.INF


## Com a arte: o sprite do corpo, do arqueiro do topo e do parapeito da torre `indice`.
func corpo_da_peca(indice: int) -> Sprite3D:
	return _corpos[indice]


func arqueiro_da_peca(indice: int) -> Sprite3D:
	return _arqueiros[indice]


func frente_da_peca(indice: int) -> Sprite3D:
	return _frentes[indice]


## A animação do arqueiro do topo da torre de id `id_da_torre`, ou nula.
func animacao_do_arqueiro(id_da_torre: int) -> AnimacaoDaUnidade:
	return _animacoes.get(id_da_torre)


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
	for i in torres.size():
		var torre := torres[i]
		var nivel := clampi(torre.nivel, 0, arte.niveis() - 1)
		_garantir_sprites(i)
		while _alturas.size() <= i:
			_alturas.append(0.0)
			_niveis.append(-1)
			_pontos.append(Vector2.INF)
		_niveis[i] = nivel
		_alturas[i] = altura_do_nivel(nivel)
		_pontos[i] = torre.pos
		var chao := Vector3(torre.pos.x, 0.0, torre.pos.y)
		var corpo := _corpos[i]
		var frente := _frentes[i]
		_pintar_sprite(corpo, arte.corpos[nivel], arte.base_x[nivel], tamanho)
		_pintar_sprite(frente, arte.frentes[nivel], arte.base_x[nivel], tamanho)
		if corpo.position != chao:
			corpo.position = chao
		var na_frente := chao + para_a_camera * AVANCO_DA_FRENTE
		if frente.position != na_frente:
			frente.position = na_frente
		var arqueiro := _arqueiros[i]
		if arte_do_arqueiro == null:
			arqueiro.visible = false
			continue
		var pes := arte.pes_do_arqueiro[nivel]
		var altura_dos_pes := (arte.alturas[nivel] - pes.y) * tamanho
		var no_topo := chao + Vector3((pes.x - arte.base_x[nivel]) * tamanho, 0.0, 0.0) + para_cima * altura_dos_pes
		var para_o_alvo := Vector2.ZERO
		if torre.alvo != 0 and desenho_de_inimigos != null:
			para_o_alvo = AnimacaoDoLado.para_o_ponto(torre.pos, desenho_de_inimigos.ponto_desenhado(torre.alvo))
		var animacao: AnimacaoDaUnidade = _animacoes.get(torre.id)
		if animacao == null:
			animacao = AnimacaoDaUnidade.new(torre.id, arte_do_arqueiro, agora, torre.pos, torre.espera,
					VIDA_DO_ARQUEIRO, DirecaoDaArte.NORTE)
			_animacoes[torre.id] = animacao
		else:
			animacao.observar(agora, torre.pos, para_o_alvo, torre.espera, VIDA_DO_ARQUEIRO)
		PecaDeArte.pintar(arqueiro, arte_do_arqueiro, animacao, agora, tamanho)
		var posicao := no_topo + para_a_camera * AVANCO_DO_ARQUEIRO
		if arqueiro.position != posicao:
			arqueiro.position = posicao
		if not arqueiro.visible:
			arqueiro.visible = true
	for i in range(torres.size(), _corpos.size()):
		_corpos[i].visible = false
		_arqueiros[i].visible = false
		_frentes[i].visible = false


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
		for lista: Array[Sprite3D] in [_corpos, _arqueiros, _frentes]:
			var sprite := Sprite3D.new()
			PecaDeArte.configurar(sprite)
			sprite.visible = false
			add_child(sprite)
			lista.append(sprite)
		_corpos[n].name = "CorpoDaTorre%d" % n
		_arqueiros[n].name = "ArqueiroDaTorre%d" % n
		_arqueiros[n].region_enabled = true
		_frentes[n].name = "FrenteDaTorre%d" % n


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
