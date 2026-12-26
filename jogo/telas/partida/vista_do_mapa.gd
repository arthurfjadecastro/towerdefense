class_name VistaDoMapa
extends Node3D
## O cenário 3D da fase (GDD §10, decisão D10: 2,5D) e a câmera. Provisório no visual
## (formas simples, sem luz), definitivo na estrutura. O ponto de mapa (x, y) vira
## Vector3(x, 0, y); 1 unidade de mapa = 1 unidade do mundo.

const INCLINACAO := 58.0
const FOV := 30.0

const COR_DO_FUNDO := Color(0.1, 0.1, 0.11)
const COR_DO_CHAO := Color(0.62, 0.6, 0.55)
const COR_DO_MAR := Color(0.36, 0.44, 0.5)
## A cor de toda rota, sempre (#206: a próxima onda não muda a cor; o sinalizador mostra onde ela entra
## e, ao toque, a rota tracejada, em `DesenhoDaRotaDaOnda`).
const COR_DA_ROTA := Color(0.43, 0.41, 0.38)
## A área do castelo (#201): a meia-lua da regra, um tom abaixo da areia; a borda do arco, clara, para
## o limite aparecer sobre a areia e onde as rotas chegam.
const COR_DA_AREA_DO_CASTELO := Color(0.52, 0.5, 0.46)
const COR_DA_BORDA_DO_CASTELO := Color(0.86, 0.81, 0.66)
## A largura da faixa da borda, para dentro do arco, em u.
const LARGURA_DA_BORDA_DO_CASTELO := 0.35
## Lados do polígono do círculo inteiro da área do castelo (o arco desenhado é o corte dele).
const LADOS_DA_AREA_DO_CASTELO := 128
## O portão é onde o inimigo tira a vida (decisão #83): o marco mostra o alvo ao jogador.
const COR_DO_PORTAO := Color(0.85, 0.75, 0.4)
## Com cenário (#255), o disco liso do marco destoava sobre o calçamento pintado e sumia sobre a terra: o
## marco vira um aro no chão, no mesmo lugar e com o mesmo raio de fora, uma faixa na cor do portão entre
## duas escuras (`ContornoEscuro`), que aparece sobre a terra e o calçamento claro. Larguras em u, de fora
## para dentro: escura, a do portão, escura.
const LARGURAS_DO_ARO_DO_MARCO := [0.12, 0.12, 0.12]
## Sem a arte, o castelo é a caixa de antes: meio transparente, porque o portão (onde nascem e esperam
## as tropas) cai atrás dela, vendo-se da câmera.
const COR_DO_CASTELO := Color(0.27, 0.27, 0.31)
const ALFA_DO_CASTELO := 0.45
## O castelo desenhado (#197): a muralha de Troia vista de dentro, num sprite virado para a câmera,
## da largura da caixa `CASTELO`. Tudo do castelo sai daqui: a largura (18 u desde o #201, 29 % mais que
## os 14 de antes), a arte e o recuo. A altura do desenho segue a proporção da arte (274 x 88 px desde
## 22/12/2026, #301: a muralha em arco, com o portão no ponto mais alto, colada na base; antes 274 x 116).
## Com cenário pintado, a arte (e a linha da etiqueta nela) vem do cenário (#255); o resto, daqui.
const ARTE_DO_CASTELO := "res://arte/castelo/troia_castelo.png"
const TAMANHO_DA_ARTE := Vector2(274, 88)
const LARGURA_DO_CASTELO := 18.0
## A base da muralha fica à frente do portão (do lado da câmera), não na linha dele: lá o alto cobriria,
## na tela, o chão além do portão, onde as tropas saem e lutam. Com 18 u, o recuo é o menor, de 9 a 12
## em passos de 0,25, em que nenhum pixel opaco da arte cobre a fileira de trás das tropas paradas nas
## vagas do portão (as torres da arte sobem mais que o meio), de 1920 a 3000 (#201): a base fica 0,75 u
## abaixo da borda de baixo do mapa, no chão estendido, e o desenho continua inteiro na tela de 1920 a
## 3000 (abaixo de 1920, onde o mapa encosta na borda da tela, o pé da muralha sai até uns 20 px). Com 9
## (a base na borda do mapa), as torres cobriam até 837 px das unidades de trás.
##
## É o menor recuo: na tela em que a base dela não chega à borda de baixo (de 1920 em diante), a muralha desce até
## encostar nela, sem faixa de chão embaixo (`_encostar_a_muralha`; pedido do John em 26/12/2026).
## Com arredores (#301, 26/12/2026) o corpo ainda sobe `subida_do_corpo()` a partir dessa base, e os
## arredores enchem os lados: a conta do que o desenho cobre está em `test_castelo_no_mapa.gd`.
const RECUO_DA_MURALHA := 9.75
const RECUO_MAXIMO_DA_MURALHA := 11.75
## O corpo do castelo, para o toque e o enquadramento: a largura do desenho, a altura na proporção da
## caixa de antes (14 x 5) e a profundidade do portão até a base da muralha.
const ALTURA_DO_CASTELO := LARGURA_DO_CASTELO * 5.0 / 14.0
const CASTELO := Vector3(LARGURA_DO_CASTELO, ALTURA_DO_CASTELO, RECUO_DA_MURALHA)
## A etiqueta `Castelo` (#200): texto no estilo do número das tropas, na muralha, acima do portão do
## desenho, logo abaixo das tropas paradas no portão do jogo. Mostra que o castelo é
## tocável; não é botão (o toque nela é toque no corpo do castelo). O centro dela fica, na arte, na
## linha 36 de 88 (a moldura do portão começa na 45 e a porta na 52; o portão vai até a base): na
## muralha, acima do portão, para a porta continuar à vista quando abre. Até 22/12/2026 (#301), na 46 de
## 116, na ponta do arco do portão. Essa linha em u, na arte em uso, é `altura_da_etiqueta()`.
const TEXTO_DA_ETIQUETA := "Castelo"
const LINHA_DA_ETIQUETA_NA_ARTE := 36
## O portão abre enquanto uma tropa em marcha (fora do ponto dela) está a esta distância dele, ou menos
## (#264, pedido do John): ela sai (ou entra) com ele aberto.
const DISTANCIA_DO_PORTAO_ABERTO := 4.0
## Raio com componente vertical menor que isto (em módulo) é tratado como paralelo ao chão.
const LIMIAR_DO_RAIO_PARALELO := 0.0001
## O chão que vale para toque são os limites da fase mais esta folga (em u).
const MARGEM_DOS_LIMITES := 2.0
## Quanto a câmera anda para medir a inclinação da correção da base, e quantas correções no máximo.
const PASSO_DA_CORRECAO := 0.05
const PASSOS_DA_CORRECAO := 8
const COR_DA_TORRE := Color(0.82, 0.8, 0.7)

const FAIXA_DO_MAR := 3.0
## Quanto a areia e o mar passam dos limites da fase, em u (#199), para os cantos e as bordas de toda
## tela de 1440 a 3000 caírem em chão ou mar desenhado. Medido na praia (o mais longe que a tela vê):
## dos lados, 18 u (em 1440): 30 deixa 12 de margem; embaixo, 2 u: 24 deixa 22; em cima, 83 u (em
## 3000): 120 deixa 37.
const AREIA_ALEM_DOS_LADOS := 30.0
const AREIA_ALEM_DE_BAIXO := 24.0
const MAR_ALEM_DO_ALTO := 120.0
const RAIO_DO_PONTO_DE_TORRE := 1.5
const RAIO_DO_MARCO_DO_PORTAO := 1.5
## Um toque a até esta distância (em u, no chão) de um ponto de torre é um toque nele.
const ALCANCE_DO_TOQUE_NA_TORRE := 2.5
## Quanto a área de movimento passa da beira da rota, em u (#200): o dedo que erra a beira por
## pouco ainda dá a ordem.
const FOLGA_DA_AREA_DE_MOVIMENTO := 1.0
const ALTURA_DO_PONTO_DE_TORRE := 0.3
const ESPESSURA := 0.02
## Lados do polígono que representa um disco (junta da rota, ponto de torre) nas medidas da tela.
const LADOS_DO_DISCO := 16
## O polígono é circunscrito (o raio dos vértices é maior que o do disco): o erro das medidas fica
## contra quem se afasta de uma rota ou de um ponto de torre, nunca a favor.
const FATOR_DO_DISCO_CIRCUNSCRITO := 1.0 / cos(PI / LADOS_DO_DISCO)
## Alturas do centro das peças rasas; cada uma num nível para não brigarem no desenho.
## A área do castelo fica um fio acima das rotas, que terminam na borda dela; a borda do arco, um fio
## acima da área (e abaixo das travessias, que seguem por ela até o portão).
const Y_DO_CHAO := -0.02
const Y_DO_MAR := -0.01
const Y_DA_ROTA := 0.01
const Y_DA_AREA_DO_CASTELO := 0.022
const Y_DA_BORDA_DO_CASTELO := 0.026
## A travessia e o marco do portão ficam por cima da área do castelo e por baixo do corpo dele. As
## faixas se cruzam perto do portão: cada uma num nível, senão a câmera, de longe, mostraria listras
## onde duas brigam pela mesma altura.
const Y_DA_TRAVESSIA := 0.02
const DEGRAU_DA_TRAVESSIA := 0.004
## O marco: o disco liso (sem cenário) tem o centro em 0,07 e o alto em 0,08; o aro (com cenário) é plano,
## em 0,075. Os dois ficam acima do alto da travessia vermelha dos avisos e do caminho da ordem (0,07) e
## abaixo do marcador de vida (de 0,075 a 0,095), que o cobre quando aparece.
const Y_DO_MARCO_DO_PORTAO := 0.07
const Y_DO_ARO_DO_MARCO_DO_PORTAO := 0.075
const Y_DO_PONTO_DE_TORRE := 0.15
## O plano da pintura (#255): no chão, abaixo de tudo o que se desenha por cima dele.
const Y_DO_CHAO_PINTADO := 0.001
## Com cenário, a pintura já traz estas formas lisas: elas ficam escondidas (não apagadas). O marco do
## portão não vai junto: com cenário ele fica fora das travessias (mostra o alvo do inimigo, #83). O chão
## e o mar também somem: onde a pintura não chega, aparece a cor de fundo, que é a reserva. Um plano
## liso logo abaixo da pintura brigaria com ela no desenho longe da câmera (o alto da tela saía listrado
## em 1920; com profundidade de 16 bits, nenhum vão pequeno resolve).
const ESCONDIDOS_PELA_PINTURA := ["Chao", "Mar", "Rotas", "AreaDoCastelo", "BordaDoCastelo", "Travessias"]
## O disco de cada ponto de torre com cenário: deitado no chão, por cima da pintura e abaixo de tudo o
## que se desenha no chão por cima dela (o mais baixo é o véu do alcance da tropa, a 0,04 - 0,01).
const Y_DO_DISCO_DO_PONTO_DE_TORRE := 0.03
## O limiar do descarte de alfa da pintura: o texel com alfa menor não é desenhado (ali aparece a reserva).
const LIMIAR_DO_ALFA_DA_PINTURA := 0.5

var camera: Camera3D
## O cenário pintado da fase (#255): com ele, o chão é a pintura, as formas lisas (e o chão liso) ficam
## escondidas e o fundo fica na cor da reserva. Nulo: o desenho liso. `montar` o escolhe pelo id da fase
## (`CenarioPintado.da_fase`) e confere a geometria dele contra a da fase: se não bate, avisa e desenha
## liso. Quem o deu antes de `montar` (os testes trocam ou anulam, como com `arte_do_castelo`) fica com
## o que deu, sem conferência.
var cenario: CenarioPintado:
	get:
		return _cenario
	set(valor):
		_cenario = valor
		_cenario_dado_por_fora = true
## A arte do castelo (os testes trocam antes de `montar`, para ver a caixa de reserva).
var arte_do_castelo := ARTE_DO_CASTELO
## A chave da água animada do cenário (#255), lida em `montar`: ligada, o chão pintado usa o shader da
## água (se o cenário tem os dados dela); desligada, o material simples, sem shader. A tela a desliga com
## `?agua=0` no link. Sem cenário, não faz nada.
var agua_ligada := true
## A água do chão pintado, ou nulo (água desligada, cenário sem água ou fase sem cenário).
var agua: AguaDoCenario
## A etiqueta `Castelo` (some com o painel do castelo aberto: quem a esconde é a `LigacaoDoCastelo`).
var etiqueta_do_castelo: Label3D
## A marca da era (#272, provisória), filha da etiqueta: a tela a atualiza a cada quadro.
var marca_da_era: MarcaDaEra
## O portão do castelo aberto (a arte do portão aberto do cenário à vista): `atualizar_portao` decide.
var portao_aberto := false

var _fase: FichaFase
## O mapa da partida: a área do castelo (centro, raio, limites) vem dele, a mesma da regra.
var _mapa: Mapa
var _cenario: CenarioPintado
var _cenario_dado_por_fora := false
## O tamanho, em px, da arte do castelo em uso e a linha da etiqueta nela (sem arte, os da de antes).
var _tamanho_da_arte := TAMANHO_DA_ARTE
var _linha_da_etiqueta: int = LINHA_DA_ETIQUETA_NA_ARTE
## O sprite do castelo (nulo com a caixa de reserva) e as artes dele, fechada e aberta (nula: não abre).
var _muralha: Sprite3D
## Os arredores do castelo (#301): o sprite em volta do corpo, com os lados e a faixa abaixo do pé do
## portão (nulo sem `CenarioPintado.artes_dos_arredores_do_castelo`), e quantas linhas de arte o corpo sobe
## por causa deles (0 sem arredores).
var _arredores: Sprite3D
var _base_dos_arredores := 0
## O recuo em uso nesta tela: `RECUO_DA_MURALHA` ou mais.
var _recuo_da_muralha := RECUO_DA_MURALHA
var _arte_fechada: Texture2D
var _arte_aberta: Texture2D
## A era do castelo que está desenhada (a partir de 1): `atualizar_era` a muda.
var _era_desenhada := 1


## Cria chão, mar, rotas, área e corpo do castelo, pontos de torre e a câmera. `mapa` é o da partida
## dessa ficha (a área do castelo desenhada é a dele). Com cenário pintado, também o chão pintado, o
## castelo do cenário, o disco de cada ponto de torre (no lugar do liso) e os enfeites, e esconde o que a
## pintura já traz. Montar de novo apaga o que a chamada anterior criou.
func montar(fase: FichaFase, mapa: Mapa) -> void:
	for filho in get_children():
		remove_child(filho)
		filho.queue_free()
	_fase = fase
	_mapa = mapa
	agua = null
	if not _cenario_dado_por_fora:
		_cenario = _cenario_conferido(fase)
	var ambiente := Environment.new()
	ambiente.background_mode = Environment.BG_COLOR
	# Com cenário, o fundo é a reserva: aparece onde a pintura não chega.
	ambiente.background_color = COR_DO_FUNDO if _cenario == null else _cenario.cor_da_reserva
	var mundo := WorldEnvironment.new()
	mundo.environment = ambiente
	add_child(mundo)

	var desenhado := cenario_desenhado()
	_plano(self, "Chao", desenhado[0], Y_DO_CHAO, COR_DO_CHAO)
	_plano(self, "Mar", desenhado[1], Y_DO_MAR, COR_DO_MAR)
	if _cenario != null:
		_montar_o_chao_pintado()

	var rotas := Node3D.new()
	rotas.name = "Rotas"
	add_child(rotas)
	for pontos in fase.rotas:
		_montar_rota(rotas, pontos, fase.largura_da_rota)

	_montar_area_do_castelo()
	var travessias := Node3D.new()
	travessias.name = "Travessias"
	add_child(travessias)
	for i in fase.rotas.size():
		var pontos := fase.rotas[i]
		_montar_travessia(travessias, pontos[pontos.size() - 1], fase, i)
	# Com cenário as travessias somem (a pintura traz o caminho) e o marco fica: ele vai para fora delas,
	# em aro.
	if _cenario == null:
		_disco(travessias, "MarcoDoPortao", RAIO_DO_MARCO_DO_PORTAO, ESPESSURA,
				Vector3(fase.portao.x, Y_DO_MARCO_DO_PORTAO, fase.portao.y), COR_DO_PORTAO)
	else:
		_montar_o_marco_em_aro(fase)

	_montar_castelo(fase)

	var torres := Node3D.new()
	torres.name = "PontosDeTorre"
	add_child(torres)
	for ponto in fase.pontos_de_torre:
		_disco(torres, "PontoDeTorre", RAIO_DO_PONTO_DE_TORRE, ALTURA_DO_PONTO_DE_TORRE,
				Vector3(ponto.x, Y_DO_PONTO_DE_TORRE, ponto.y), COR_DA_TORRE)

	if _cenario != null:
		for nome in ESCONDIDOS_PELA_PINTURA:
			(get_node(nome) as Node3D).visible = false
		# O disco liso dá lugar ao disco do cenário.
		torres.visible = false
		_montar_os_discos_dos_pontos_de_torre(fase)
		_montar_os_enfeites()

	camera = Camera3D.new()
	camera.name = "Camera"
	camera.fov = FOV
	camera.near = 1.0
	camera.far = 1000.0
	camera.current = true
	add_child(camera)


## A tela chama a cada quadro com o tempo de jogo das unidades (`AnimacaoDaUnidade.tempo_de_jogo`): a
## água anda com ele. Sem água, nada.
func atualizar_cenario(tempo_de_jogo: float) -> void:
	if agua != null:
		agua.atualizar(tempo_de_jogo)


## O cenário da fase pelo id, se a geometria em que foi pintado é a da fase; senão, avisa (a mesma
## mensagem da trava dos testes) e devolve nulo: a fase é desenhada lisa, sem pintura no lugar errado.
func _cenario_conferido(fase: FichaFase) -> CenarioPintado:
	var achado := CenarioPintado.da_fase(fase.id)
	if achado == null:
		return null
	var diferencas := achado.diferencas(fase)
	if not diferencas.is_empty():
		push_warning("%s Fase %s: %s." % [CenarioPintado.MENSAGEM_DA_TRAVA, fase.id, "; ".join(diferencas)])
		return null
	return achado


## Enquadra o mapa (os cantos dos limites e o topo do castelo) em `area`. Se ela é mais alta que
## `altura_maxima` (telas mais altas que a de referência), o mapa é enquadrado numa área dessa altura no
## alto de `area` e depois a câmera sobe, no próprio eixo de cima, até a base do mapa ficar tão longe da
## borda de baixo quanto fica na tela de referência (medido na hora, com a barra de agora): o mapa fica
## preso embaixo, com a largura que o enquadramento deu, e a sobra fica no alto, coberta pelo mar (#199). Subir no eixo de cima da câmera
## não muda a profundidade de nada: a largura do mapa na tela não muda, só a altura cresce um pouco.
## A câmera é sempre perspectiva. (Um ajuste direto numa área presa embaixo falhava nas telas muito
## altas: o ajuste só procura posições perto do centro do mapa.)
func enquadrar(area: Rect2, altura_maxima := INF) -> void:
	_enquadrar_o_mapa(area, altura_maxima)
	_encostar_a_muralha()


## A base do desenho do castelo na borda de baixo da tela, com a etiqueta e a caixa do toque; entre o recuo
## mínimo e o máximo. Com arredores, quem encosta na borda é a última linha deles, e o corpo fica em cima
## da faixa de baixo (`subida_do_corpo`).
func _encostar_a_muralha() -> void:
	var na_borda := _no_chao(Vector2(na_tela(_fase.portao).x, camera.get_viewport().get_visible_rect().size.y))
	_recuo_da_muralha = clampf(na_borda.y - _fase.portao.y, RECUO_DA_MURALHA, RECUO_MAXIMO_DA_MURALHA)
	var base := Vector3(_fase.portao.x, 0, _fase.portao.y + _recuo_da_muralha)
	if _muralha != null:
		_muralha.position = base
	if _arredores != null:
		_arredores.position = base
	etiqueta_do_castelo.position = base


func _enquadrar_o_mapa(area: Rect2, altura_maxima: float) -> void:
	var pontos := pontos_de_enquadramento()
	if area.size.y <= altura_maxima:
		Enquadramento.ajustar(camera, pontos, area, INCLINACAO, FOV)
		return
	var alvo := area.end.y - _folga_de_baixo_na_referencia(pontos, area, altura_maxima)
	area.size.y = altura_maxima
	Enquadramento.ajustar(camera, pontos, area, INCLINACAO, FOV)
	var eixo := camera.global_basis.y
	# Newton (a inclinação vem de um passo pequeno): a base é quase linear no deslocamento.
	for _passo in PASSOS_DA_CORRECAO:
		var antes := _base_na_tela(pontos)
		if absf(alvo - antes) < 0.25:
			break
		camera.global_position += eixo * PASSO_DA_CORRECAO
		var inclinacao := (_base_na_tela(pontos) - antes) / PASSO_DA_CORRECAO
		camera.global_position -= eixo * PASSO_DA_CORRECAO
		if absf(inclinacao) > 0.001:
			camera.global_position += eixo * ((alvo - antes) / inclinacao)


## O y mais baixo, na tela, dos pontos de enquadramento, vistos por `vista` (a câmera da tela, se nula).
func _base_na_tela(pontos: PackedVector3Array, vista: Camera3D = null) -> float:
	var olho := vista if vista != null else camera
	var base := -INF
	for ponto in pontos:
		base = maxf(base, olho.unproject_position(ponto).y)
	return base


## Quanto falta da base do mapa até a borda de baixo numa tela da altura de referência (o alto de
## `area` mais `altura_maxima`), enquadrada na mesma área: o mesmo enquadramento que uma tela dessa
## altura faria, com a barra de agora. A medida usa uma tela que não desenha, com câmera própria, e a
## solta logo depois (só existe durante a conta).
func _folga_de_baixo_na_referencia(pontos: PackedVector3Array, area: Rect2, altura_maxima: float) -> float:
	var altura := area.position.y + altura_maxima
	var tela_de_referencia := SubViewport.new()
	tela_de_referencia.name = "TelaDeReferencia"
	tela_de_referencia.render_target_update_mode = SubViewport.UPDATE_DISABLED
	tela_de_referencia.size = Vector2i(roundi(camera.get_viewport().get_visible_rect().size.x), roundi(altura))
	add_child(tela_de_referencia)
	var camera_de_referencia := Camera3D.new()
	camera_de_referencia.near = camera.near
	camera_de_referencia.far = camera.far
	tela_de_referencia.add_child(camera_de_referencia)
	Enquadramento.ajustar(camera_de_referencia, pontos, Rect2(area.position, Vector2(area.size.x, altura_maxima)),
			INCLINACAO, FOV)
	var folga := altura - _base_na_tela(pontos, camera_de_referencia)
	remove_child(tela_de_referencia)
	tela_de_referencia.queue_free()
	return folga


func no_mundo(ponto_do_mapa: Vector2) -> Vector3:
	return Vector3(ponto_do_mapa.x, 0.0, ponto_do_mapa.y)


## Onde o ponto do mapa (no chão) aparece na tela.
func na_tela(ponto_do_mapa: Vector2) -> Vector2:
	return camera.unproject_position(no_mundo(ponto_do_mapa))


## Ponto do mapa debaixo de um ponto da tela, pelo raio da câmera até o chão (y = 0).
## Devolve Vector2.INF quando o raio não encontra o chão, nem dentro dos limites da fase
## mais `MARGEM_DOS_LIMITES`.
func no_mapa(ponto_da_tela: Vector2) -> Vector2:
	var ponto_do_mapa := _no_chao(ponto_da_tela)
	if not _fase.limites.grow(MARGEM_DOS_LIMITES).has_point(ponto_do_mapa):
		return Vector2.INF
	return ponto_do_mapa


## Como `no_mapa`, sem conferir os limites da fase.
func _no_chao(ponto_da_tela: Vector2) -> Vector2:
	var origem := camera.project_ray_origin(ponto_da_tela)
	var direcao := camera.project_ray_normal(ponto_da_tela)
	if direcao.y > -LIMIAR_DO_RAIO_PARALELO:
		return Vector2.INF
	var distancia := -origem.y / direcao.y
	if distancia < 0.0:
		return Vector2.INF
	var ponto := origem + direcao * distancia
	return Vector2(ponto.x, ponto.z)


## O chão e o mar desenhados, em x e z do mundo: `[areia, mar]`. O mar ocupa a faixa de cima dos
## limites e segue para o alto; a areia, o resto, e segue para os lados e para baixo (#199). Os dois
## não se sobrepõem (de longe brigariam no desenho). Só desenho: o toque vale nos limites (`no_mapa`).
func cenario_desenhado() -> Array[Rect2]:
	var limites := _fase.limites
	var fim_do_mar := limites.position.y + FAIXA_DO_MAR
	var esquerda := limites.position.x - AREIA_ALEM_DOS_LADOS
	var largura := limites.size.x + 2.0 * AREIA_ALEM_DOS_LADOS
	return [Rect2(esquerda, fim_do_mar, largura, limites.end.y + AREIA_ALEM_DE_BAIXO - fim_do_mar),
			Rect2(esquerda, limites.position.y - MAR_ALEM_DO_ALTO, largura, FAIXA_DO_MAR + MAR_ALEM_DO_ALTO)]


## O índice do ponto de torre mais próximo do ponto do mapa, desde que a até
## `ALCANCE_DO_TOQUE_NA_TORRE` dele; senão, -1. Empate: o primeiro da ficha.
func ponto_de_torre_em(ponto_do_mapa: Vector2) -> int:
	var escolhido := -1
	var menor := 0.0
	for i in _fase.pontos_de_torre.size():
		var distancia := ponto_do_mapa.distance_to(_fase.pontos_de_torre[i])
		if distancia <= ALCANCE_DO_TOQUE_NA_TORRE and (escolhido == -1 or distancia < menor):
			escolhido = i
			menor = distancia
	return escolhido


## O ponto de torre (índice em `pontos_de_torre`) da torre cujo corpo, visto da câmera (base e topo,
## com a altura do nível), contém o toque; -1 se nenhuma. O alto de uma torre aparece acima do chão
## dela, então o raio até o chão erraria (mesmo caso do `castelo_na_tela`). Com duas, a de centro
## mais perto do toque.
func torre_na_tela(ponto_da_tela: Vector2, torres: Array[Torre]) -> int:
	var escolhido := -1
	var menor := INF
	for torre in torres:
		var area := area_da_torre_na_tela(torre)
		var distancia := area.get_center().distance_to(ponto_da_tela)
		if area.has_point(ponto_da_tela) and distancia < menor:
			escolhido = torre.ponto
			menor = distancia
	return escolhido


## O centro, na tela, do corpo da torre (o mesmo retângulo que o `torre_na_tela` usa).
func centro_da_torre_na_tela(torre: Torre) -> Vector2:
	return area_da_torre_na_tela(torre).get_center()


func toca_o_chao(ponto_da_tela: Vector2) -> bool:
	return no_mapa(ponto_da_tela) != Vector2.INF


## Onde uma tropa selecionada pode ser mandada (#200), pelas regras do `mapa` da partida: dentro da
## área do castelo (`Mapa.dentro_do_castelo`: a ordem vai para o ponto tocado, que
## `Mapa.posicao_mais_proxima` só afasta das laterais dos limites) ou a
## até meia largura da rota mais `FOLGA_DA_AREA_DE_MOVIMENTO` do eixo de alguma rota do núcleo (o ponto
## de `Rota.s_mais_proximo`). A largura da rota é a da ficha, a mesma que a vista desenha.
## `ponto_do_mapa` vem de `no_mapa` (`Vector2.INF` fora do chão: falso).
func esta_na_area_de_movimento(ponto_do_mapa: Vector2, mapa: Mapa) -> bool:
	if ponto_do_mapa == Vector2.INF:
		return false
	if mapa.dentro_do_castelo(ponto_do_mapa):
		return true
	var alcance := _fase.largura_da_rota / 2.0 + FOLGA_DA_AREA_DE_MOVIMENTO
	for rota in mapa.rotas:
		if ponto_do_mapa.distance_to(rota.ponto_em(rota.s_mais_proximo(ponto_do_mapa))) <= alcance:
			return true
	return false


## Verdadeiro se o ponto da tela cai no retângulo que envolve o corpo do castelo, visto da
## câmera (base e topo). É o único alvo do castelo (#200): o chão da área do castelo, fora desta caixa, não
## abre o painel. O alto do corpo aparece acima do chão dele, então o raio até o chão erraria.
func castelo_na_tela(ponto_da_tela: Vector2) -> bool:
	return area_do_castelo_na_tela().has_point(ponto_da_tela)


## O retângulo, na tela, que envolve o corpo do castelo (base e topo). É a caixa de sempre, do chão para
## cima: com arredores, pega também a faixa deles abaixo do portão e deixa de fora o alto do corpo, que
## subiu (`subida_do_corpo`), para não crescer sobre o gramado onde as tropas esperam.
func area_do_castelo_na_tela() -> Rect2:
	var primeiro := true
	var retangulo := Rect2()
	for altura in [0.0, ALTURA_DO_CASTELO]:
		for lado in [-1.0, 1.0]:
			for fundo in [0.0, _recuo_da_muralha]:
				var ponto := camera.unproject_position(Vector3(_fase.portao.x + lado * CASTELO.x / 2.0, altura, _fase.portao.y + fundo))
				retangulo = Rect2(ponto, Vector2.ZERO) if primeiro else retangulo.expand(ponto)
				primeiro = false
	return retangulo


## O retângulo, na tela, do desenho da muralha (o sprite do corpo inteiro, com o transparente): o sprite
## fica virado para a câmera, da base (no chão, no meio, subida a base dos arredores) para cima, com a
## largura do castelo e a altura na proporção da arte em uso.
func area_da_muralha_na_tela() -> Rect2:
	var base := Vector3(_fase.portao.x, 0, _fase.portao.y + _recuo_da_muralha) + camera.global_basis.y * subida_do_corpo()
	var meia := camera.global_basis.x * LARGURA_DO_CASTELO / 2.0
	var alto := camera.global_basis.y * LARGURA_DO_CASTELO * _tamanho_da_arte.y / _tamanho_da_arte.x
	var area := Rect2(camera.unproject_position(base - meia), Vector2.ZERO)
	for ponto in [base + meia, base - meia + alto, base + meia + alto]:
		area = area.expand(camera.unproject_position(ponto))
	return area


## O polígono, no chão, da área do castelo da regra (`Mapa.dentro_do_castelo`): o círculo de
## `raio_do_castelo` em volta do centro, cortado pelos limites. Na praia, a meia-lua.
func poligono_da_area_do_castelo() -> PackedVector2Array:
	var circulo := PackedVector2Array()
	for passo in LADOS_DA_AREA_DO_CASTELO:
		circulo.append(_ponto_do_arco(_mapa.raio_do_castelo, passo))
	var cortes := Geometry2D.intersect_polygons(circulo, _retangulo(_mapa.limites))
	return cortes[0] if not cortes.is_empty() else PackedVector2Array()


## O retângulo, na tela, do desenho dos arredores do castelo (o sprite inteiro, com o transparente): da
## última linha, no chão, para cima. Sem arredores, um retângulo vazio na base da muralha.
func area_dos_arredores_na_tela() -> Rect2:
	var base := Vector3(_fase.portao.x, 0, _fase.portao.y + _recuo_da_muralha)
	var area := Rect2(camera.unproject_position(base), Vector2.ZERO)
	if _arredores == null:
		return area
	var tamanho := Vector2(_arredores.texture.get_size()) * _arredores.pixel_size
	var meia := camera.global_basis.x * tamanho.x / 2.0
	var alto := camera.global_basis.y * tamanho.y
	for ponto in [base - meia, base + meia, base - meia + alto, base + meia + alto]:
		area = area.expand(camera.unproject_position(ponto))
	return area


## A altura da etiqueta `Castelo` na arte do castelo em uso: a linha dela em u, ao longo do eixo de
## cima da câmera, a partir da base da muralha (na arte de sempre, sem cenário: 18 / 274 · (88 - 36)).
## Com arredores, a base da muralha fica `subida_do_corpo()` acima do chão, e a etiqueta sobe junto.
func altura_da_etiqueta() -> float:
	return LARGURA_DO_CASTELO / _tamanho_da_arte.x * (_tamanho_da_arte.y - _linha_da_etiqueta)


## Quanto o corpo do castelo sobe, em u ao longo do eixo de cima da câmera, por causa dos arredores: a
## base deles (as linhas abaixo do pé do portão) no pixel do corpo. Sem arredores, 0.
func subida_do_corpo() -> float:
	return LARGURA_DO_CASTELO / _tamanho_da_arte.x * _base_dos_arredores


## O retângulo, na tela, do texto da etiqueta `Castelo` (a mesma conta dos números das tropas).
func area_da_etiqueta_do_castelo_na_tela() -> Rect2:
	return DesenhoDeTropas.area_do_rotulo_na_tela(etiqueta_do_castelo, camera)


## O retângulo, na tela, que envolve o disco do ponto de torre `indice` no chão.
func area_do_ponto_de_torre_na_tela(indice: int) -> Rect2:
	var area := Rect2()
	var centro := _fase.pontos_de_torre[indice]
	for passo in LADOS_DO_DISCO:
		var angulo := TAU * passo / LADOS_DO_DISCO
		var ponto := na_tela(centro + Vector2(cos(angulo), sin(angulo)) * RAIO_DO_PONTO_DE_TORRE * FATOR_DO_DISCO_CIRCUNSCRITO)
		area = Rect2(ponto, Vector2.ZERO) if passo == 0 else area.expand(ponto)
	return area


## A faixa que a rota `indice` ocupa no chão, vista da câmera: um polígono por trecho (com a
## largura da fase), um por junta e um para a travessia do castelo (do fim da rota ao portão).
## Cada polígono é convexo; quem mede a tela confere cada um.
func faixa_da_rota_na_tela(indice: int) -> Array[PackedVector2Array]:
	var faixa: Array[PackedVector2Array] = []
	var pontos := _fase.rotas[indice].duplicate()
	pontos.append(_fase.portao)
	var meia := _fase.largura_da_rota / 2.0
	for i in range(pontos.size() - 1):
		var lado := (pontos[i + 1] - pontos[i]).normalized().orthogonal() * meia
		faixa.append(PackedVector2Array([na_tela(pontos[i] + lado), na_tela(pontos[i + 1] + lado),
				na_tela(pontos[i + 1] - lado), na_tela(pontos[i] - lado)]))
	for ponto in _fase.rotas[indice]:
		var junta := PackedVector2Array()
		for passo in LADOS_DO_DISCO:
			var angulo := TAU * passo / LADOS_DO_DISCO
			junta.append(na_tela(ponto + Vector2(cos(angulo), sin(angulo)) * meia * FATOR_DO_DISCO_CIRCUNSCRITO))
		faixa.append(junta)
	return faixa


## Os 4 cantos dos limites no chão e os 4 do topo do castelo.
func pontos_de_enquadramento() -> PackedVector3Array:
	var pontos := PackedVector3Array()
	var limites := _fase.limites
	for canto in [limites.position, Vector2(limites.end.x, limites.position.y),
			Vector2(limites.position.x, limites.end.y), limites.end]:
		pontos.append(no_mundo(canto))
	var meia_largura := CASTELO.x / 2.0
	for lado in [-1.0, 1.0]:
		for fundo in [0.0, CASTELO.z]:
			pontos.append(Vector3(_fase.portao.x + lado * meia_largura, ALTURA_DO_CASTELO, _fase.portao.y + fundo))
	return pontos


## Um trecho por par de pontos seguidos e uma junta por ponto, todos na cor da rota.
func _montar_rota(pai: Node3D, pontos: PackedVector2Array, largura: float) -> void:
	for i in range(pontos.size() - 1):
		var de := pontos[i]
		var ate := pontos[i + 1]
		var trecho := _caixa(pai, "Trecho", Vector3(largura, ESPESSURA, de.distance_to(ate)),
				Vector3((de.x + ate.x) / 2.0, Y_DA_ROTA, (de.y + ate.y) / 2.0), COR_DA_ROTA)
		trecho.rotation.y = atan2(ate.x - de.x, ate.y - de.y)
	for ponto in pontos:
		_disco(pai, "Junta", largura / 2.0, ESPESSURA, Vector3(ponto.x, Y_DA_ROTA, ponto.y), COR_DA_ROTA)


## A faixa do caminho do inimigo dentro da área do castelo, do fim da rota ao portão.
func _montar_travessia(pai: Node3D, fim_da_rota: Vector2, fase: FichaFase, indice: int) -> void:
	var ate := fase.portao
	var faixa := _caixa(pai, "Travessia", Vector3(fase.largura_da_rota, ESPESSURA, fim_da_rota.distance_to(ate)),
			Vector3((fim_da_rota.x + ate.x) / 2.0, _altura_da_travessia(indice), (fim_da_rota.y + ate.y) / 2.0), COR_DA_ROTA)
	faixa.rotation.y = atan2(ate.x - fim_da_rota.x, ate.y - fim_da_rota.y)


func _altura_da_travessia(indice: int) -> float:
	return Y_DA_TRAVESSIA + indice * DEGRAU_DA_TRAVESSIA


## O corpo do castelo: a arte (a do cenário, se ele tem uma; senão `arte_do_castelo`), se existe; senão
## a caixa translúcida. O toque e o enquadramento usam a caixa `CASTELO` nos três casos. A etiqueta
## `Castelo` vai junto, na linha dela na arte em uso.
func _montar_castelo(fase: FichaFase) -> void:
	_tamanho_da_arte = TAMANHO_DA_ARTE
	_linha_da_etiqueta = LINHA_DA_ETIQUETA_NA_ARTE
	_muralha = null
	_arredores = null
	_base_dos_arredores = 0
	_arte_aberta = null
	portao_aberto = false
	_era_desenhada = 1
	var textura: Texture2D = null
	if _cenario != null and _cenario.arte_do_castelo != null:
		textura = _cenario.arte_do_castelo
		_arte_aberta = _cenario.arte_do_castelo_aberto
		_linha_da_etiqueta = _cenario.linha_da_etiqueta_no_castelo
	elif ResourceLoader.exists(arte_do_castelo):
		textura = load(arte_do_castelo) as Texture2D
	if textura != null:
		_tamanho_da_arte = Vector2(textura.get_size())
	# Os arredores são feitos para o corpo do cenário: com a arte de reserva, não entram.
	var arte_dos_arredores: Texture2D = null
	if _cenario != null and _cenario.arte_do_castelo != null:
		arte_dos_arredores = _arte_dos_arredores(1)
	if arte_dos_arredores != null:
		_base_dos_arredores = _cenario.base_dos_arredores_do_castelo
	_montar_a_etiqueta(fase)
	if textura != null:
		var muralha := Sprite3D.new()
		muralha.name = "Castelo"
		muralha.texture = textura
		PecaDeArte.configurar(muralha)
		muralha.offset = Vector2(-textura.get_width() / 2.0, _base_dos_arredores)
		muralha.pixel_size = LARGURA_DO_CASTELO / textura.get_width()
		muralha.position = Vector3(fase.portao.x, 0, fase.portao.y + _recuo_da_muralha)
		add_child(muralha)
		_muralha = muralha
		_arte_fechada = textura
		if arte_dos_arredores != null:
			_arredores = Sprite3D.new()
			_arredores.name = "ArredoresDoCastelo"
			PecaDeArte.configurar(_arredores)
			_arredores.pixel_size = muralha.pixel_size
			_arredores.position = muralha.position
			add_child(_arredores)
			_desenhar_os_arredores(arte_dos_arredores)
		return
	var castelo := _caixa(self, "Castelo", CASTELO, Vector3(fase.portao.x, ALTURA_DO_CASTELO / 2.0, fase.portao.y + CASTELO.z / 2.0), COR_DO_CASTELO)
	var material_do_castelo: StandardMaterial3D = castelo.mesh.material
	material_do_castelo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material_do_castelo.albedo_color.a = ALFA_DO_CASTELO


## No estilo do número das tropas (`DesenhoDeTropas`): virada para a câmera, por cima de tudo, branca
## com contorno. Fica na base da muralha e sobe pelo `offset`, que segue os eixos da câmera.
func _montar_a_etiqueta(fase: FichaFase) -> void:
	etiqueta_do_castelo = Label3D.new()
	etiqueta_do_castelo.name = "EtiquetaDoCastelo"
	etiqueta_do_castelo.text = TEXTO_DA_ETIQUETA
	etiqueta_do_castelo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	etiqueta_do_castelo.no_depth_test = true
	etiqueta_do_castelo.shaded = false
	etiqueta_do_castelo.font_size = DesenhoDeTropas.TAMANHO_DA_FONTE
	etiqueta_do_castelo.pixel_size = DesenhoDeTropas.TAMANHO_DO_PIXEL
	etiqueta_do_castelo.outline_size = DesenhoDeTropas.CONTORNO
	etiqueta_do_castelo.offset = Vector2(0, (altura_da_etiqueta() + subida_do_corpo()) / DesenhoDeTropas.TAMANHO_DO_PIXEL)
	etiqueta_do_castelo.position = Vector3(fase.portao.x, 0, fase.portao.y + _recuo_da_muralha)
	add_child(etiqueta_do_castelo)
	# Logo abaixo da etiqueta: acima dela ficam as tropas paradas no portão.
	marca_da_era = MarcaDaEra.new()
	marca_da_era.offset = etiqueta_do_castelo.offset - Vector2(0, DesenhoDeTropas.TAMANHO_DA_FONTE)
	etiqueta_do_castelo.add_child(marca_da_era)


## A tela chama a cada quadro com as tropas em campo: o portão abre enquanto alguma delas, em marcha
## (fora do ponto dela), está a `DISTANCIA_DO_PORTAO_ABERTO` dele ou menos, e fecha quando nenhuma está.
## A tropa que espera no portão está no ponto dela: com ela, fica fechado. Sem a arte aberta, nada muda.
func atualizar_portao(tropas: Array[Tropa]) -> void:
	if _muralha == null or _arte_aberta == null:
		return
	var aberto := false
	for tropa in tropas:
		if (not tropa.esta_no_ponto(_mapa)
				and _mapa.ponto_de(tropa.posicao).distance_to(_mapa.portao) <= DISTANCIA_DO_PORTAO_ABERTO):
			aberto = true
			break
	if aberto == portao_aberto:
		return
	portao_aberto = aberto
	_desenhar_a_muralha(_arte_aberta if aberto else _arte_fechada)


## A era do castelo que está desenhada na muralha (a partir de 1).
func era_desenhada() -> int:
	return _era_desenhada


## A muralha troca de desenho quando a era do castelo muda (`Castelo.era`: durante a obra vale a era
## antiga). A arte fechada e a aberta são as da era (`_arte_da_era`), e a textura respeita o portão aberto.
## A etiqueta, o toque e o enquadramento continuam os da arte da era 1 (`_tamanho_da_arte` não muda).
## Os arredores trocam junto, para a peça da mesma era (o vão dela é do tamanho do corpo dessa era).
## Só grava quando a era muda. Sem cenário pintado, sem muralha em sprite ou sem artes de era: não faz nada.
func atualizar_era(era: int) -> void:
	if _muralha == null or _cenario == null or era == _era_desenhada:
		return
	if _cenario.artes_do_castelo_das_eras.is_empty() and _cenario.artes_do_castelo_aberto_das_eras.is_empty():
		return
	_era_desenhada = era
	if _arredores != null:
		_desenhar_os_arredores(_arte_dos_arredores(era))
	_arte_fechada = _arte_da_era(_cenario.arte_do_castelo, _cenario.artes_do_castelo_das_eras, era)
	_arte_aberta = _arte_da_era(_cenario.arte_do_castelo_aberto, _cenario.artes_do_castelo_aberto_das_eras, era)
	_desenhar_a_muralha(_arte_aberta if portao_aberto and _arte_aberta != null else _arte_fechada)


## Põe `arte` na muralha, centrada na largura dela e com a base no chão (com arredores, em cima da base
## deles). As artes das eras são maiores que a da era 1 (#301) e o tamanho do pixel não muda (é o da era
## 1, dado em `_montar_castelo`): com a arte centrada, o miolo (o arco do portão) cai sempre no mesmo
## lugar e só os lados crescem.
func _desenhar_a_muralha(arte: Texture2D) -> void:
	_muralha.texture = arte
	_muralha.offset = Vector2(-arte.get_width() / 2.0, _base_dos_arredores)


## Põe `arte` nos arredores, centrada na largura dela e com a última linha no chão.
func _desenhar_os_arredores(arte: Texture2D) -> void:
	_arredores.texture = arte
	_arredores.offset = Vector2(-arte.get_width() / 2.0, 0)


## A peça dos arredores da `era` (a partir de 1): a da era, ou a da anterior que existir. Nula sem
## cenário pintado ou sem peças.
func _arte_dos_arredores(era: int) -> Texture2D:
	if _cenario == null:
		return null
	var pecas := _cenario.artes_dos_arredores_do_castelo
	for posicao in range(mini(era - 1, pecas.size() - 1), -1, -1):
		if pecas[posicao] != null:
			return pecas[posicao]
	return null


## A arte fechada do castelo na `era`, como o mapa a desenha (nula sem cenário pintado): a aba Evoluir
## Castelo mostra cada era com ela.
func arte_fechada_da_era(era: int) -> Texture2D:
	if _cenario == null:
		return null
	return _arte_da_era(_cenario.arte_do_castelo, _cenario.artes_do_castelo_das_eras, era)


## A arte da `era` numa lista de artes (a partir da era 2; `da_era_1` é a da era 1): a da era, ou a da
## anterior que existir, até a da era 1.
func _arte_da_era(da_era_1: Texture2D, das_eras: Array[Texture2D], era: int) -> Texture2D:
	for posicao in range(mini(era - 2, das_eras.size() - 1), -1, -1):
		if das_eras[posicao] != null:
			return das_eras[posicao]
	return da_era_1


## A área do castelo (a malha plana do polígono da regra) e a borda do arco: uma faixa clara da largura
## `LARGURA_DA_BORDA_DO_CASTELO`, para dentro, só nos trechos do círculo que ficam nos limites (o corte
## reto da meia-lua, na borda de baixo do mapa, não tem borda). Sem `MultiMesh` nem uniformes por
## instância: duas malhas comuns.
func _montar_area_do_castelo() -> void:
	var poligono := poligono_da_area_do_castelo()
	var triangulos := PackedVector3Array()
	for indice in Geometry2D.triangulate_polygon(poligono):
		triangulos.append(Vector3(poligono[indice].x, 0, poligono[indice].y))
	_superficie(self, "AreaDoCastelo", triangulos, Y_DA_AREA_DO_CASTELO, COR_DA_AREA_DO_CASTELO)
	var faixa := PackedVector3Array()
	var raio := _mapa.raio_do_castelo
	for passo in LADOS_DA_AREA_DO_CASTELO:
		var fora_de := _ponto_do_arco(raio, passo)
		var fora_ate := _ponto_do_arco(raio, passo + 1)
		if not (_mapa.nos_limites(fora_de) and _mapa.nos_limites(fora_ate)):
			continue
		var dentro_de := _ponto_do_arco(raio - LARGURA_DA_BORDA_DO_CASTELO, passo)
		var dentro_ate := _ponto_do_arco(raio - LARGURA_DA_BORDA_DO_CASTELO, passo + 1)
		for ponto in [fora_de, fora_ate, dentro_ate, fora_de, dentro_ate, dentro_de]:
			faixa.append(Vector3(ponto.x, 0, ponto.y))
	_superficie(self, "BordaDoCastelo", faixa, Y_DA_BORDA_DO_CASTELO, COR_DA_BORDA_DO_CASTELO)


## O vértice `passo` (de 0 a `LADOS_DA_AREA_DO_CASTELO`, que dá a volta e cai no 0) do polígono de
## `raio` em volta do centro do castelo: o mesmo para a área e para a borda, que assim se encontram.
func _ponto_do_arco(raio: float, passo: int) -> Vector2:
	var angulo := TAU * (passo % LADOS_DA_AREA_DO_CASTELO) / LADOS_DA_AREA_DO_CASTELO
	return _mapa.centro_do_castelo + Vector2.from_angle(angulo) * raio


static func _retangulo(area: Rect2) -> PackedVector2Array:
	return PackedVector2Array([area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)])


## O chão pintado (#255): um plano no retângulo do cenário, a `Y_DO_CHAO_PINTADO`, com a textura da
## pintura de ponta a ponta (a UV (0, 0) no canto de x e z menores). Sem luz, sem filtro, sem repetição
## e com descarte de alfa: o plano fica no passo opaco, como o chão liso (com mistura de alfa ele iria
## para o passo transparente e mudaria a ordem com os corpos e os véus de alcance). Com a água ligada e
## os dados dela no cenário, o material é o shader da água (`AguaDoCenario`), que dá a mesma cor fora da
## água; senão, o material simples. O chão aparece desde o primeiro quadro, então o shader da água
## compila ao abrir a partida, não no meio dela (não precisa do `AquecimentoDosMateriais`).
func _montar_o_chao_pintado() -> void:
	var r := _cenario.retangulo_do_chao
	var cantos := _retangulo(r)
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	for indice in [0, 1, 2, 0, 2, 3]:
		var canto := cantos[indice]
		vertices.append(Vector3(canto.x, 0, canto.y))
		uvs.append((canto - r.position) / r.size)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if agua_ligada and _cenario.tem_agua():
		agua = AguaDoCenario.new(_cenario)
		malha.surface_set_material(0, agua.material)
	else:
		malha.surface_set_material(0, _material_simples_do_chao_pintado())
	var chao := MeshInstance3D.new()
	chao.name = "ChaoPintado"
	chao.mesh = malha
	chao.position = Vector3(0, Y_DO_CHAO_PINTADO, 0)
	add_child(chao)


## O material do chão pintado sem a água: a pintura sem luz, sem filtro, sem repetição, com descarte de
## alfa.
func _material_simples_do_chao_pintado() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_texture = _cenario.textura_do_chao
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	material.texture_repeat = false
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.alpha_scissor_threshold = LIMIAR_DO_ALFA_DA_PINTURA
	return material


## O marco do portão com cenário: o aro de `LARGURAS_DO_ARO_DO_MARCO`, de fora para dentro a partir de
## `RAIO_DO_MARCO_DO_PORTAO`, plano, a `Y_DO_ARO_DO_MARCO_DO_PORTAO`. Uma malha, uma superfície, a cor por
## vértice (`ContornoEscuro`).
func _montar_o_marco_em_aro(fase: FichaFase) -> void:
	var faixas := []
	var fora := RAIO_DO_MARCO_DO_PORTAO
	for i in LARGURAS_DO_ARO_DO_MARCO.size():
		var dentro: float = fora - LARGURAS_DO_ARO_DO_MARCO[i]
		faixas.append([dentro, fora, COR_DO_PORTAO if i == 1 else ContornoEscuro.COR])
		fora = dentro
	var marco := MeshInstance3D.new()
	marco.name = "MarcoDoPortao"
	marco.mesh = ContornoEscuro.aneis(faixas)
	marco.material_override = ContornoEscuro.material()
	marco.position = Vector3(fase.portao.x, Y_DO_ARO_DO_MARCO_DO_PORTAO, fase.portao.y)
	add_child(marco)


## O disco de arenito de cada ponto de torre da ficha (a pintura não os tem): um sprite deitado no chão
## (no plano x-z, sem virar para a câmera), centrado no ponto, com o diâmetro do cenário, a
## `Y_DO_DISCO_DO_PONTO_DE_TORRE`. Sem luz, sem filtro e com descarte de alfa: fica no passo opaco,
## como a pintura, e tudo o que se desenha no chão por cima dela (véus, caminho, torre) fica por cima dele.
func _montar_os_discos_dos_pontos_de_torre(fase: FichaFase) -> void:
	var discos := Node3D.new()
	discos.name = "DiscosDosPontosDeTorre"
	add_child(discos)
	var textura := _cenario.arte_do_disco
	for ponto in fase.pontos_de_torre:
		var disco := Sprite3D.new()
		disco.name = "DiscoDoPontoDeTorre"
		disco.texture = textura
		disco.axis = Vector3.AXIS_Y
		disco.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		disco.shaded = false
		disco.double_sided = true
		disco.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		disco.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		disco.centered = true
		disco.pixel_size = _cenario.diametro_do_disco / textura.get_width()
		disco.position = Vector3(ponto.x, Y_DO_DISCO_DO_PONTO_DE_TORRE, ponto.y)
		discos.add_child(disco)


## Os enfeites do cenário (tochas, tendas): virados para a câmera como o castelo (descarte de alfa,
## sem mistura), com a linha da base no chão, no ponto dado.
func _montar_os_enfeites() -> void:
	var enfeites := Node3D.new()
	enfeites.name = "Enfeites"
	add_child(enfeites)
	for enfeite in _cenario.enfeites:
		enfeites.add_child(sprite_do_enfeite(enfeite))


## O sprite de um enfeite, no lugar dele (fora da árvore).
static func sprite_do_enfeite(enfeite: EnfeiteDoCenario) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.name = enfeite.nome
	sprite.texture = enfeite.textura
	PecaDeArte.configurar(sprite)
	sprite.pixel_size = enfeite.tamanho_do_pixel
	sprite.offset = enfeite.deslocamento()
	sprite.flip_h = enfeite.espelhado
	sprite.position = Vector3(enfeite.posicao.x, 0, enfeite.posicao.y)
	return sprite


## Uma malha plana de triângulos (vértices no chão, de três em três) na altura `y`, visível dos dois
## lados (a ordem dos vértices não importa).
func _superficie(pai: Node3D, nome: String, triangulos: PackedVector3Array, y: float, cor: Color) -> MeshInstance3D:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = triangulos
	var malha := ArrayMesh.new()
	if not triangulos.is_empty():
		malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = cor
	if malha.get_surface_count() > 0:
		malha.surface_set_material(0, material)
	var no := MeshInstance3D.new()
	no.name = nome
	no.mesh = malha
	no.position = Vector3(0, y, 0)
	pai.add_child(no)
	return no


## Uma caixa rasa que cobre `no_chao` (x e z do mundo) na altura `y`.
func _plano(pai: Node3D, nome: String, no_chao: Rect2, y: float, cor: Color) -> MeshInstance3D:
	var centro := no_chao.get_center()
	return _caixa(pai, nome, Vector3(no_chao.size.x, ESPESSURA, no_chao.size.y), Vector3(centro.x, y, centro.y), cor)


func _caixa(pai: Node3D, nome: String, tamanho: Vector3, posicao: Vector3, cor: Color) -> MeshInstance3D:
	var malha := BoxMesh.new()
	malha.size = tamanho
	return _peca(pai, nome, malha, posicao, cor)


func _disco(pai: Node3D, nome: String, raio: float, altura: float, posicao: Vector3, cor: Color) -> MeshInstance3D:
	var malha := CylinderMesh.new()
	malha.top_radius = raio
	malha.bottom_radius = raio
	malha.height = altura
	malha.radial_segments = 32
	malha.rings = 1
	return _peca(pai, nome, malha, posicao, cor)


func _peca(pai: Node3D, nome: String, malha: PrimitiveMesh, posicao: Vector3, cor: Color) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = cor
	malha.material = material
	var no := MeshInstance3D.new()
	no.name = nome
	no.mesh = malha
	no.position = posicao
	pai.add_child(no)
	return no


func area_da_torre_na_tela(torre: Torre) -> Rect2:
	var area := Rect2()
	var primeiro := true
	for altura in [0.0, DesenhoDeTorres.altura_do_nivel(torre.nivel)]:
		for lado in [-1.0, 1.0]:
			for fundo in [-1.0, 1.0]:
				var ponto := camera.unproject_position(Vector3(torre.pos.x + lado * DesenhoDeTorres.RAIO_DA_TORRE,
						altura, torre.pos.y + fundo * DesenhoDeTorres.RAIO_DA_TORRE))
				area = Rect2(ponto, Vector2.ZERO) if primeiro else area.expand(ponto)
				primeiro = false
	# A torre desenhada (#264) é um sprite virado para a câmera: sobe no "para cima" dela, com o
	# arqueiro acima do topo, e o nível 3 é mais largo que o cilindro.
	var chao := Vector3(torre.pos.x, 0.0, torre.pos.y)
	var cima := camera.global_basis.y * (DesenhoDeTorres.altura_do_nivel(torre.nivel) + DesenhoDeTorres.ARQUEIRO_ACIMA_DO_TOPO)
	var lado := camera.global_basis.x * DesenhoDeTorres.meia_largura_desenhada(torre.nivel)
	for canto in [chao - lado, chao + lado, chao - lado + cima, chao + lado + cima]:
		area = area.expand(camera.unproject_position(canto))
	return area
