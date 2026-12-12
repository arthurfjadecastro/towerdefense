extends "res://testes/apoio/base_de_tela.gd"
# A água animada do cenário pintado (#255): um shader no material do chão pintado anima o rio, a cachoeira
# e o riacho em passos de pixel inteiro da pintura. O tempo é o de jogo, o mesmo das unidades
# (`AnimacaoDaUnidade.tempo_de_jogo`): o quadro da água é `floor(tempo × 6) mod 64`, para na pausa tática
# e na do menu e anda o dobro em 2x. O shader não tem relógio próprio: recebe o quadro só quando ele muda.
# A água pode ser desligada (`?agua=0` no link): desligada, o chão é o material simples, sem shader.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const CENA := preload("res://telas/partida/tela_partida.tscn")

const PASTA := "res://arte/cenarios/praia_de_troia/"
const SHADER_DA_AGUA := "res://telas/partida/agua_do_cenario.gdshader"
## As três rampas da água (de `lote5/mascara_agua.json`), em sRGB 0 a 255: rio, cachoeira, riacho.
const RAMPAS_DA_PRAIA := [
	[[45, 101, 144], [60, 133, 191], [92, 164, 207], [168, 206, 222], [194, 232, 234]],
	[[60, 133, 191], [92, 164, 207], [168, 206, 222], [194, 232, 234], [230, 244, 247]],
	[[45, 101, 144], [60, 133, 191], [92, 164, 207], [115, 182, 217], [168, 206, 222], [194, 232, 234]],
]
## A câmera de referência em que a pintura foi feita (`prototipo/camera_3000.json`): a de 1080 x 3000.
const POSICAO_DA_CAMERA_DE_REFERENCIA := Vector3(0.0, 204.239120483398, 100.408996582031)
const BASE_Y_DA_CAMERA_DE_REFERENCIA := Vector3(0.0, 0.529919266700745, -0.848048090934753)
const BASE_Z_DA_CAMERA_DE_REFERENCIA := Vector3(0.0, 0.848048090934753, 0.529919266700745)
## Pontos do chão e onde a câmera de referência os via na tela de 1080 x 3000 (a `conferencia` do JSON).
const CONFERENCIA_DA_CAMERA := [
	[Vector2(-20, -36), Vector2(83.9270248413086, 1330.08679199219)],
	[Vector2(20, 36), Vector2(1080.0, 2947.42456054688)],
	[Vector2(0, 0), Vector2(540.0, 2070.61889648438)],
	[Vector2(0, 27), Vector2(540.0, 2713.4365234375)],
	[Vector2(-15.5, -32), Vector2(183.464965820313, 1406.63488769531)],
]
## A pintura: núcleo de 344 x 956 px com 24 px de margem espelhada de cada lado (a máscara tem 392).
const PINTURA := Vector3(344, 956, 24)
## Pixels de cada região na máscara (R = região × 60), todos animados (a margem já ficou de fora).
const PIXELS_POR_REGIAO := {60: 8819, 120: 2522, 180: 3946}
const DISTANCIA_MINIMA := 2

var _vp: SubViewport


func _cenario() -> CenarioPintado:
	return CenarioPintado.da_fase(&"praia_de_troia")


func _praia() -> FichaFase:
	return Catalogo.fase(&"praia_de_troia")


func _vista(agua_ligada := true) -> VistaDoMapa:
	var vp := SubViewport.new()
	vp.size = Vector2i(1080, 1920)
	add_child_autofree(vp)
	var vista := VistaDoMapa.new()
	vista.agua_ligada = agua_ligada
	vp.add_child(vista)
	return vista


func _montar_na(vista: VistaDoMapa, fase: FichaFase) -> void:
	vista.montar(fase, Mapa.new(fase))


func _material_do_chao(vista: VistaDoMapa) -> Material:
	var chao := vista.get_node_or_null("ChaoPintado") as MeshInstance3D
	if chao == null:
		return null
	return chao.mesh.surface_get_material(0)


func _tela(agua_ligada := true) -> TelaPartida:
	_vp = SubViewport.new()
	_vp.size = Vector2i(1080, 1920)
	add_child_autofree(_vp)
	var tela: TelaPartida = CENA.instantiate()
	tela.agua_ligada = agua_ligada
	_vp.add_child(tela)
	tela.set_process(false)
	await wait_process_frames(2)
	return tela


func _avancar(relogio: Relogio, segundos_reais: float, quadros: int) -> void:
	for i in quadros:
		for j in relogio.consumir(segundos_reais / quadros):
			relogio.contar_passo()


func _cores8(rampa: PackedColorArray) -> Array:
	var lista := []
	for cor in rampa:
		lista.append([cor.r8, cor.g8, cor.b8])
	return lista


# --- Os dados da água no cenário ---

func test_a_praia_tem_os_dados_da_agua_dentro_do_projeto() -> void:
	var cenario := _cenario()
	assert_true(cenario.tem_agua(), "a praia tem água")
	assert_same(cenario.mascara_da_agua, load(PASTA + "agua_mascara.png"))
	assert_same(cenario.ladrilho_do_rio, load(PASTA + "agua_rio.png"))
	assert_same(cenario.ladrilho_da_cachoeira, load(PASTA + "agua_queda.png"))
	assert_eq(cenario.mascara_da_agua.get_size(), Vector2(392, 956))
	assert_eq(cenario.ladrilho_do_rio.get_size(), Vector2(64, 32))
	assert_eq(cenario.ladrilho_da_cachoeira.get_size(), Vector2(32, 64))
	assert_eq(_cores8(cenario.rampa_do_rio), RAMPAS_DA_PRAIA[0], "rampa do rio")
	assert_eq(_cores8(cenario.rampa_da_cachoeira), RAMPAS_DA_PRAIA[1], "rampa da cachoeira")
	assert_eq(_cores8(cenario.rampa_do_riacho), RAMPAS_DA_PRAIA[2], "rampa do riacho")
	assert_eq(cenario.margem_da_pintura, 24)
	assert_eq(cenario.medida_da_pintura(), PINTURA)
	assert_eq(cenario.quadros_por_segundo_da_agua, 6.0)
	assert_eq(cenario.laco_da_agua, 64)
	assert_eq(cenario.velocidade_da_agua, Vector3i(1, 2, 1), "px da pintura por quadro: rio, cachoeira, riacho")
	# Degraus do ladrilho (claro, brilho, sombra) em passos da rampa de cada região, e a margem sem ladrilho.
	assert_eq(cenario.degraus_do_rio, Vector3i(1, 2, -1))
	assert_eq(cenario.degraus_da_cachoeira, Vector3i(1, 1, -1))
	assert_eq(cenario.degraus_do_riacho, Vector3i(1, 2, -1))
	assert_eq(cenario.distancia_minima_da_agua, DISTANCIA_MINIMA)


func test_a_camera_de_referencia_e_a_da_tela_de_3000() -> void:
	var cenario := _cenario()
	var camera := cenario.camera_de_referencia
	assert_almost_eq(camera.origin, POSICAO_DA_CAMERA_DE_REFERENCIA, Vector3.ONE * 0.0001)
	assert_almost_eq(camera.basis.x, Vector3.RIGHT, Vector3.ONE * 0.000001)
	assert_almost_eq(camera.basis.y, BASE_Y_DA_CAMERA_DE_REFERENCIA, Vector3.ONE * 0.000001)
	assert_almost_eq(camera.basis.z, BASE_Z_DA_CAMERA_DE_REFERENCIA, Vector3.ONE * 0.000001)
	assert_eq(cenario.fov_da_camera_de_referencia, 30.0)
	assert_eq(cenario.tela_da_camera_de_referencia, Vector2i(1080, 3000))
	assert_eq(cenario.perto_da_camera_de_referencia, 1.0)
	assert_eq(cenario.longe_da_camera_de_referencia, 1000.0)


## O chão vai à pintura pela câmera de referência: os pontos que ela via na tela de 3000 caem no pixel
## da pintura que fica nesse lugar da tela (x: 344 de 1080, mais a margem; y: 956 de 3000).
func test_um_ponto_do_chao_cai_no_pixel_da_pintura_que_a_camera_de_referencia_via() -> void:
	var cenario := _cenario()
	for par in CONFERENCIA_DA_CAMERA:
		var tela: Vector2 = par[1]
		var esperado := Vector2(tela.x / 1080.0 * PINTURA.x + PINTURA.z, tela.y / 3000.0 * PINTURA.y)
		assert_almost_eq(cenario.na_pintura(par[0]), esperado, Vector2.ONE * 0.01, "ponto %s" % par[0])


## A grade da pintura, como no shader: a coluna fora do núcleo e da margem é espelhada (como
## `projetar.py --espelhar`); a linha fora de [0, altura) fica fora da grade, e a máscara não é lida.
func test_na_grade_espelha_as_colunas_e_deixa_de_fora_as_linhas_que_saem() -> void:
	var cenario := _cenario()
	var largura := int(PINTURA.x + 2 * PINTURA.z)
	assert_eq(cenario.na_grade(Vector2(10.5, 500.5)), Vector2i(10, 500))
	assert_eq(cenario.na_grade(Vector2(-3.4, 500.5)), Vector2i(3, 500), "3,4 px antes da coluna 0: a 3")
	assert_eq(cenario.na_grade(Vector2(largura + 3.4, 500.5)), Vector2i(largura - 4, 500), "depois da última")
	assert_eq(cenario.na_grade(Vector2(10.5, 0.0)), Vector2i(10, 0))
	assert_eq(cenario.na_grade(Vector2(10.5, PINTURA.y - 0.01)), Vector2i(10, int(PINTURA.y) - 1))
	assert_eq(cenario.na_grade(Vector2(10.5, -0.01)), CenarioPintado.FORA_DA_GRADE, "acima da grade")
	assert_eq(cenario.na_grade(Vector2(10.5, PINTURA.y)), CenarioPintado.FORA_DA_GRADE, "abaixo da grade")


## Como no shader, o ponto do chão vai primeiro ao centro do texel da pintura projetada em que cai.
func test_o_ponto_do_chao_vai_ao_centro_do_texel_antes_de_ir_a_pintura() -> void:
	var cenario := _cenario()
	var r := cenario.retangulo_do_chao
	var texel := r.size / Vector2(cenario.textura_do_chao.get_size())
	var centro := r.position + texel * Vector2(400.5, 1500.5)
	for desvio in [Vector2.ZERO, texel * 0.45, -texel * 0.45, Vector2(texel.x * 0.45, -texel.y * 0.45)]:
		assert_almost_eq(cenario.centro_do_texel_do_chao(centro + desvio), centro, Vector2.ONE * 0.00001)
		assert_eq(cenario.pixel_da_pintura(centro + desvio), cenario.na_grade(cenario.na_pintura(centro)))
	# O alto da pintura projetada (z = -120) fica acima do que a câmera de referência via: fora da grade.
	assert_eq(cenario.pixel_da_pintura(Vector2(0, -120.5)), CenarioPintado.FORA_DA_GRADE)


func test_a_ultima_linha_com_agua_e_a_da_mascara() -> void:
	var cenario := _cenario()
	var linhas := _linhas_com_agua_na_mascara(cenario)
	assert_eq(linhas.max(), cenario.ultima_linha_com_agua)
	assert_eq(cenario.ultima_linha_com_agua, 419)


## Linhas da máscara que têm algum pixel de água.
func _linhas_com_agua_na_mascara(cenario: CenarioPintado) -> Array:
	var imagem := cenario.mascara_da_agua.get_image()
	var linhas := []
	for y in imagem.get_height():
		for x in imagem.get_width():
			if imagem.get_pixel(x, y).r8 != 0:
				linhas.append(y)
				break
	return linhas


## A saída cedo do shader: as linhas da pintura projetada (texels do chão) fora de `linhas_do_chao_com_agua`
## nem fazem a conta da câmera. Varrendo a máscara: nenhuma delas cai numa linha da pintura com água. A linha
## da pintura só depende de z (a câmera de referência não gira de lado), então basta uma conta por linha.
func test_as_linhas_do_chao_fora_da_saida_cedo_nao_tem_agua() -> void:
	var cenario := _cenario()
	var r := cenario.retangulo_do_chao
	var altura := cenario.textura_do_chao.get_height()
	var limites := cenario.linhas_do_chao_com_agua()
	var com_agua := {}
	for y in _linhas_com_agua_na_mascara(cenario):
		com_agua[y] = true
	var ultima_ate_a_agua := -1
	var anterior := -INF
	var problemas := []
	for j in altura:
		var z := r.position.y + (j + 0.5) / altura * r.size.y
		var v := cenario.na_pintura(Vector2(0, z)).y
		if v <= anterior:
			problemas.append("linha %d: a linha da pintura não cresce com z" % j)
		anterior = v
		for x in [r.position.x + 0.01, -10.0, 10.0, r.end.x - 0.01]:
			if absf(cenario.na_pintura(Vector2(x, z)).y - v) > 0.001:
				problemas.append("linha %d: depende de x" % j)
		if v >= 0.0 and floori(v) <= cenario.ultima_linha_com_agua:
			ultima_ate_a_agua = j
		var fora := j < limites.x or j > limites.y
		if fora and v >= 0.0 and v < PINTURA.y and com_agua.has(floori(v)):
			problemas.append("linha %d do chão: fora da conta, mas cai na linha %d da pintura, com água" % [j, floori(v)])
		if j < limites.x and v >= 0.0:
			problemas.append("linha %d do chão: antes da primeira, mas dentro da grade (%f)" % [j, v])
	assert_eq(problemas, [], "%s" % [problemas.slice(0, 5)])
	assert_eq(limites.y, ultima_ate_a_agua + CenarioPintado.FOLGA_DAS_LINHAS_COM_AGUA, "a última, com a folga")
	assert_between(limites.x, 1, limites.y - 1)
	# A conta para antes do alto da área de jogo: o mapa inteiro (a maior parte da tela) sai cedo.
	var z_da_ultima := r.position.y + (limites.y + 1.0) / altura * r.size.y
	assert_lt(z_da_ultima, cenario.limites.position.y, "a última linha com conta fica acima do mapa")


func test_a_mascara_tem_as_tres_regioes_e_os_indices_cabem_nas_rampas() -> void:
	var cenario := _cenario()
	var imagem := cenario.mascara_da_agua.get_image()
	var contagem := {}
	var fora_da_rampa := 0
	var perto_da_margem := 0
	var rampas := [cenario.rampa_do_rio, cenario.rampa_da_cachoeira, cenario.rampa_do_riacho]
	for y in imagem.get_height():
		for x in imagem.get_width():
			var cor := imagem.get_pixel(x, y)
			if cor.r8 == 0:
				continue
			contagem[cor.r8] = contagem.get(cor.r8, 0) + 1
			var regiao := roundi(cor.r8 / 60.0)
			if regiao < 1 or regiao > 3 or roundi(cor.b8 / 20.0) >= (rampas[regiao - 1] as PackedColorArray).size():
				fora_da_rampa += 1
			if cor.g8 < DISTANCIA_MINIMA:
				perto_da_margem += 1
	assert_eq(contagem, PIXELS_POR_REGIAO, "rio (60), cachoeira (120) e riacho (180)")
	assert_eq(fora_da_rampa, 0, "a cor calma de cada pixel está na rampa da região")
	assert_eq(perto_da_margem, 0, "a margem ficou de fora da máscara")


## Nenhuma água da máscara cai sobre uma rota (na largura inteira), o portão ou um ponto de torre: o
## chão é levado à máscara pela mesma conta do shader (o centro do texel da pintura projetada, depois a
## câmera de referência e a grade).
func test_nenhuma_agua_cai_sobre_rota_portao_ou_ponto_de_torre() -> void:
	var cenario := _cenario()
	var fase := _praia()
	var imagem := cenario.mascara_da_agua.get_image()
	var amostras: Array[Vector2] = []
	var meia_largura := fase.largura_da_rota / 2.0
	for pontos in fase.rotas:
		var rota := Rota.new(pontos)
		var s := 0.0
		while s <= rota.comprimento:
			var direcao := rota.direcao_em(minf(s, rota.comprimento - 0.001))
			var lado := Vector2(-direcao.y, direcao.x)
			var d := -meia_largura
			while d <= meia_largura + 0.001:
				amostras.append(rota.ponto_em(s) + lado * d)
				d += 0.25
			s += 0.25
	var raio := cenario.diametro_do_disco / 2.0
	for centro in [fase.portao] + Array(fase.pontos_de_torre):
		for i in 25:
			for j in 25:
				var p := Vector2(-raio + i * raio / 12.0, -raio + j * raio / 12.0)
				if p.length() <= raio:
					amostras.append(centro + p)
	var pixels := {}
	var na_agua: Array[Vector2] = []
	var fora_da_grade := 0
	for p in amostras:
		var px := cenario.pixel_da_pintura(p)
		if px == CenarioPintado.FORA_DA_GRADE:
			fora_da_grade += 1
			continue
		pixels[px] = true
		if imagem.get_pixelv(px).r8 != 0:
			na_agua.append(p)
	assert_eq(fora_da_grade, 0, "a geometria inteira fica dentro da grade da pintura")
	assert_gt(pixels.size(), 2000, "as amostras cobrem a rota inteira na pintura")
	assert_eq(na_agua.size(), 0, "água sobre a geometria: %s" % [na_agua.slice(0, 5)])
	# Controle: a mesma conta acha água acima do mapa (o rio corre além do alto da área de jogo).
	var agua_acima := 0
	var z := -36.0
	while z > -118.0:
		var px := cenario.pixel_da_pintura(Vector2(0, z))
		if px != CenarioPintado.FORA_DA_GRADE and imagem.get_pixelv(px).r8 != 0:
			agua_acima += 1
		z -= 0.25
	assert_gt(agua_acima, 0, "a conta acha o rio acima do mapa")


func test_cenario_sem_os_dados_da_agua_nao_tem_agua() -> void:
	assert_false(CenarioPintado.new().tem_agua(), "cenário vazio")
	var sem_mascara := _cenario().duplicate() as CenarioPintado
	sem_mascara.mascara_da_agua = null
	assert_false(sem_mascara.tem_agua(), "sem máscara")
	var sem_rampa := _cenario().duplicate() as CenarioPintado
	sem_rampa.rampa_do_riacho = PackedColorArray()
	assert_false(sem_rampa.tem_agua(), "sem a rampa do riacho")


# --- O quadro da água ---

func test_o_quadro_da_agua_muda_seis_vezes_por_segundo_e_fecha_o_laco_em_64() -> void:
	var cenario := _cenario()
	assert_eq(cenario.quadro_da_agua(0.0), 0)
	assert_eq(cenario.quadro_da_agua(0.16), 0, "ainda no primeiro sexto de segundo")
	assert_eq(cenario.quadro_da_agua(1.0 / 6.0), 1)
	assert_eq(cenario.quadro_da_agua(1.0), 6)
	assert_eq(cenario.quadro_da_agua(63.0 / 6.0), 63)
	assert_eq(cenario.quadro_da_agua(64.0 / 6.0), 0, "o laço fecha")
	assert_eq(cenario.quadro_da_agua(65.0 / 6.0), 1)
	# Pelo relógio da partida, em quadros de 60 por segundo: um segundo de jogo, seis quadros da água.
	var relogio := Relogio.new()
	var vistos := {}
	for i in 60:
		_avancar(relogio, 1.0 / 60.0, 1)
		vistos[cenario.quadro_da_agua(AnimacaoDaUnidade.tempo_de_jogo(relogio))] = true
	assert_eq(cenario.quadro_da_agua(AnimacaoDaUnidade.tempo_de_jogo(relogio)), 6)
	assert_eq(vistos.keys(), [0, 1, 2, 3, 4, 5, 6], "cada quadro passa, nenhum pula")


func test_o_quadro_da_agua_para_na_pausa_tatica_e_na_do_menu() -> void:
	var cenario := _cenario()
	var relogio := Relogio.new()
	_avancar(relogio, 0.5, 30)
	var antes := cenario.quadro_da_agua(AnimacaoDaUnidade.tempo_de_jogo(relogio))
	assert_eq(antes, 3)
	relogio.pausar_tatica()
	_avancar(relogio, 2.0, 120)
	assert_eq(cenario.quadro_da_agua(AnimacaoDaUnidade.tempo_de_jogo(relogio)), antes, "pausa tática")
	relogio.retomar()
	relogio.pausar_menu()
	_avancar(relogio, 2.0, 120)
	assert_eq(cenario.quadro_da_agua(AnimacaoDaUnidade.tempo_de_jogo(relogio)), antes, "pausa do menu")


func test_o_quadro_da_agua_anda_o_dobro_em_2x() -> void:
	var cenario := _cenario()
	var relogio := Relogio.new()
	relogio.definir_velocidade(2)
	_avancar(relogio, 1.0, 60)
	assert_eq(cenario.quadro_da_agua(AnimacaoDaUnidade.tempo_de_jogo(relogio)), 12)


# --- O shader ---

func test_o_shader_da_agua_carrega_sem_erro() -> void:
	var shader := load(SHADER_DA_AGUA) as Shader
	assert_not_null(shader, SHADER_DA_AGUA)
	if shader == null:
		return
	assert_eq(shader.get_mode(), Shader.MODE_SPATIAL)
	var nomes := []
	for uniform in shader.get_shader_uniform_list():
		nomes.append(uniform["name"])
	for nome in ["chao", "mascara", "ladrilho_rio", "ladrilho_queda", "quadro", "vista_ref", "retangulo",
			"tamanho_chao", "pintura", "velocidade", "rampa", "cores_na_rampa", "degraus_rio", "degraus_queda",
		"degraus_riacho", "distancia_minima", "limiar_do_alfa", "linhas_com_agua"]:
		assert_has(nomes, nome, "uniform %s" % nome)


## O que o texto do shader tem de garantir: o que o material simples também tem (sem luz, as duas faces,
## descarte de alfa no limiar da vista; nada escreve ALPHA, então fica no passo opaco), sem tempo próprio,
## a máscara e os ladrilhos sem tratamento de cor e sem filtro, a pintura como cor.
func test_o_shader_e_sem_luz_sem_tempo_proprio_e_le_a_mascara_como_dados() -> void:
	var codigo := (load(SHADER_DA_AGUA) as Shader).code
	var modos := RegEx.create_from_string("render_mode\\s+([^;]*);").search(codigo)
	assert_not_null(modos, "render_mode")
	if modos != null:
		var lista := Array(modos.get_string(1).split(",")).map(func(m: String) -> String: return m.strip_edges())
		assert_has(lista, "unshaded", "sem luz, como SHADING_MODE_UNSHADED")
		assert_has(lista, "cull_disabled", "as duas faces, como CULL_DISABLED")
	assert_false(codigo.contains("TIME"), "o tempo vem do quadro, não do relógio do shader")
	assert_false(codigo.contains("ALPHA"), "nada escreve ALPHA: o chão fica no passo opaco")
	var descarte := RegEx.create_from_string("if\\s*\\(\\s*base\\.a\\s*<\\s*limiar_do_alfa\\s*\\)\\s*\\{\\s*discard;").search(codigo)
	assert_not_null(descarte, "descarta o texel com alfa abaixo do limiar (o do material simples)")
	for nome in ["degraus_rio", "degraus_queda", "degraus_riacho", "distancia_minima", "limiar_do_alfa"]:
		var declaracao := _declaracao_de(codigo, "\\w+", nome)
		assert_false(declaracao.contains("="), "%s vem do cenário, sem valor no shader: %s" % [nome, declaracao])
	for nome in ["vista_ref", "retangulo", "tamanho_chao", "pintura", "linhas_com_agua"]:
		assert_string_contains(_declaracao_de(codigo, "\\w+", nome), "highp", false)
	assert_true(_declaracao(codigo, "chao").contains("source_color"), "a pintura é cor")
	for nome in ["mascara", "ladrilho_rio", "ladrilho_queda"]:
		var declaracao := _declaracao(codigo, nome)
		assert_true(declaracao.contains("filter_nearest"), "%s sem filtro: %s" % [nome, declaracao])
		for dica in ["source_color", "hint_default", "hint_normal", "hint_roughness", "hint_screen"]:
			assert_false(declaracao.contains(dica), "%s guarda dados, não cor: %s" % [nome, declaracao])


func _declaracao(codigo: String, nome: String) -> String:
	return _declaracao_de(codigo, "sampler2D", nome)


## A declaração do uniform `nome` de tipo `tipo` (expressão regular), com a precisão, se houver.
func _declaracao_de(codigo: String, tipo: String, nome: String) -> String:
	var regex := RegEx.create_from_string("uniform\\s+(?:(?:lowp|mediump|highp)\\s+)?%s\\s+%s\\b[^;]*;" % [tipo, nome])
	var achado := regex.search(codigo)
	assert_not_null(achado, "uniform %s" % nome)
	return achado.get_string() if achado != null else ""


# --- A vista ---

func test_com_a_agua_ligada_o_chao_pintado_usa_o_shader_com_os_dados_do_cenario() -> void:
	var vista := _vista()
	assert_true(vista.agua_ligada, "ligada por padrão")
	_montar_na(vista, _praia())
	var material := _material_do_chao(vista) as ShaderMaterial
	assert_not_null(material, "o chão pintado usa o ShaderMaterial")
	if material == null:
		return
	assert_not_null(vista.agua)
	assert_same(vista.agua.material, material)
	var cenario := vista.cenario
	assert_eq(material.shader.resource_path, SHADER_DA_AGUA)
	assert_same(material.get_shader_parameter("chao"), cenario.textura_do_chao)
	assert_same(material.get_shader_parameter("mascara"), cenario.mascara_da_agua)
	assert_same(material.get_shader_parameter("ladrilho_rio"), cenario.ladrilho_do_rio)
	assert_same(material.get_shader_parameter("ladrilho_queda"), cenario.ladrilho_da_cachoeira)
	var r := cenario.retangulo_do_chao
	assert_eq(material.get_shader_parameter("retangulo"), Vector4(r.position.x, r.position.y, r.end.x, r.end.y))
	assert_eq(material.get_shader_parameter("tamanho_chao"), Vector2(760, 2040))
	assert_eq(material.get_shader_parameter("pintura"), PINTURA)
	assert_eq(material.get_shader_parameter("velocidade"), Vector3(1, 2, 1))
	assert_eq(material.get_shader_parameter("vista_ref"), cenario.vista_de_referencia())
	assert_eq(material.get_shader_parameter("cores_na_rampa"), Vector3i(5, 5, 6))
	var rampa: PackedVector3Array = material.get_shader_parameter("rampa")
	assert_eq(rampa.size(), 24)
	for regiao in 3:
		var cores: Array = RAMPAS_DA_PRAIA[regiao]
		for i in cores.size():
			var esperada := Vector3(cores[i][0], cores[i][1], cores[i][2]) / 255.0
			assert_almost_eq(rampa[regiao * 8 + i], esperada, Vector3.ONE * 0.0001, "rampa %d, cor %d" % [regiao, i])
	assert_eq(material.get_shader_parameter("quadro"), 0.0, "começa no quadro 0")
	assert_eq(material.render_priority, 0)
	assert_eq(material.get_shader_parameter("degraus_rio"), cenario.degraus_do_rio)
	assert_eq(material.get_shader_parameter("degraus_queda"), cenario.degraus_da_cachoeira)
	assert_eq(material.get_shader_parameter("degraus_riacho"), cenario.degraus_do_riacho)
	assert_eq(material.get_shader_parameter("distancia_minima"), float(cenario.distancia_minima_da_agua))
	assert_eq(material.get_shader_parameter("limiar_do_alfa"), VistaDoMapa.LIMIAR_DO_ALFA_DA_PINTURA,
			"o descarte do material simples")
	assert_eq(material.get_shader_parameter("linhas_com_agua"), Vector2(cenario.linhas_do_chao_com_agua()),
			"só essas linhas da pintura projetada fazem a conta da água")


func test_com_a_agua_desligada_o_chao_pintado_usa_o_material_simples() -> void:
	var vista := _vista(false)
	_montar_na(vista, _praia())
	var material := _material_do_chao(vista)
	assert_true(material is StandardMaterial3D, "o material simples, sem shader")
	assert_null(vista.agua)
	vista.atualizar_cenario(5.0)
	assert_true(_material_do_chao(vista) is StandardMaterial3D, "atualizar não muda nada")


func test_cenario_sem_os_dados_da_agua_usa_o_material_simples() -> void:
	var vista := _vista()
	var sem_agua := _cenario().duplicate() as CenarioPintado
	sem_agua.mascara_da_agua = null
	vista.cenario = sem_agua
	_montar_na(vista, _praia())
	assert_true(_material_do_chao(vista) is StandardMaterial3D)
	assert_null(vista.agua)
	vista.atualizar_cenario(5.0)


func test_fase_sem_cenario_ignora_a_chave_da_agua() -> void:
	for ligada in [true, false]:
		var vista := _vista(ligada)
		_montar_na(vista, Fabrica.fase_de_teste())
		assert_null(vista.get_node_or_null("ChaoPintado"))
		assert_null(vista.agua)
		vista.atualizar_cenario(5.0)


func test_atualizar_cenario_manda_o_quadro_ao_shader_so_quando_ele_muda() -> void:
	var vista := _vista()
	_montar_na(vista, _praia())
	var agua := vista.agua
	assert_eq(agua.quadros_mandados, 0)
	var relogio := Relogio.new()
	for i in 60:
		_avancar(relogio, 1.0 / 60.0, 1)
		vista.atualizar_cenario(AnimacaoDaUnidade.tempo_de_jogo(relogio))
	assert_eq(agua.quadro, 6)
	assert_eq(agua.quadros_mandados, 6, "seis vezes num segundo, não sessenta")
	assert_eq(agua.material.get_shader_parameter("quadro"), 6.0)
	for i in 10:
		vista.atualizar_cenario(AnimacaoDaUnidade.tempo_de_jogo(relogio))
	assert_eq(agua.quadros_mandados, 6, "o mesmo tempo não manda de novo")


func test_montar_de_novo_recomeca_a_agua_no_quadro_zero() -> void:
	var vista := _vista()
	_montar_na(vista, _praia())
	vista.atualizar_cenario(2.0)
	_montar_na(vista, _praia())
	assert_eq(vista.agua.quadro, 0)
	assert_eq(vista.agua.material.get_shader_parameter("quadro"), 0.0)
	assert_same((_material_do_chao(vista) as ShaderMaterial), vista.agua.material)


# --- A tela ---

func test_a_tela_anima_a_agua_com_o_tempo_de_jogo_das_unidades() -> void:
	var tela := await _tela()
	var agua := tela.vista.agua
	assert_not_null(agua, "a água ligada por padrão na praia")
	if agua == null:
		return
	var relogio := tela.partida.relogio
	for i in 60:
		tela._process(1.0 / 60.0)
	var esperado := tela.vista.cenario.quadro_da_agua(AnimacaoDaUnidade.tempo_de_jogo(relogio))
	assert_eq(esperado, 6, "um segundo de jogo")
	assert_eq(agua.quadro, esperado)
	relogio.pausar_tatica()
	for i in 60:
		tela._process(1.0 / 60.0)
	assert_eq(agua.quadro, esperado, "parada na pausa tática")
	relogio.pausar_menu()
	for i in 60:
		tela._process(1.0 / 60.0)
	assert_eq(agua.quadro, esperado, "parada na pausa do menu")
	relogio.retomar()
	relogio.retomar()
	relogio.definir_velocidade(2)
	for i in 30:
		tela._process(1.0 / 60.0)
	assert_eq(agua.quadro, esperado + 6, "em 2x, meio segundo real anda seis quadros")


func test_a_tela_com_a_agua_desligada_monta_o_chao_simples() -> void:
	var tela := await _tela(false)
	assert_false(tela.vista.agua_ligada)
	assert_null(tela.vista.agua)
	var chao := tela.vista.get_node("ChaoPintado") as MeshInstance3D
	assert_true(chao.mesh.surface_get_material(0) is StandardMaterial3D)
	tela._process(1.0 / 60.0)


## `?agua=0` no link (web) ou `--agua=0` nos argumentos de usuário (PC), como o `?carga=N`: desliga. Sem
## o parâmetro, ou com outro valor, a água fica ligada.
func test_o_parametro_agua_0_desliga_a_agua() -> void:
	assert_false(AguaDoCenario.ligada_pelo_valor("0"), "?agua=0")
	assert_false(AguaDoCenario.ligada_pelo_valor(" 0 "))
	assert_true(AguaDoCenario.ligada_pelo_valor(null), "sem o parâmetro")
	assert_true(AguaDoCenario.ligada_pelo_valor(""))
	assert_true(AguaDoCenario.ligada_pelo_valor("1"))
	assert_true(AguaDoCenario.ligada_pelo_valor("sim"))
	assert_false(AguaDoCenario.pedida_nos_argumentos(PackedStringArray(["--agua=0"])))
	assert_false(AguaDoCenario.pedida_nos_argumentos(PackedStringArray(["--carga=200", "--agua=0"])))
	assert_true(AguaDoCenario.pedida_nos_argumentos(PackedStringArray()), "no PC, sem parâmetro: ligada")
	assert_true(AguaDoCenario.pedida_nos_argumentos(PackedStringArray(["--carga=200"])))
	assert_true(AguaDoCenario.pedida_nos_argumentos(PackedStringArray(["--agua=1"])))
	# A suíte roda sem argumentos de usuário: a água pedida é a ligada.
	assert_true(AguaDoCenario.pedida())
