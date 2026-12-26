class_name LigacaoDasTorres
extends RefCounted
## Liga as torres à tela (GDD §9 e §13): decide se um toque caiu num ponto de torre, monta os
## textos do card de construir e evoluir a partir da ficha, traduz o `comprar` nos comandos
## `construir_torre` e `evoluir_torre` e reabastece o card e os desenhos a cada quadro. Mesmo
## molde da `LigacaoDoCastelo` e da `SelecaoDeTropa`: a tela só repassa o toque e chama
## `atualizar`; o card não conhece a partida e a partida não conhece o card.

## O jogador abriu o card: a tela fecha os outros painéis de baixo.
signal aberto

const MOTIVO_DA_PAUSA := "Em pausa tática"
const MOTIVO_SEM_OURO := "Falta Ouro"

var card: CardDaTorre
## O balão da torre construída (pedido do John em 20/12/2026): o card fica só para construir.
var balao: BalaoDaTorre
## A seta dourada sobre cada torre que o Ouro de agora evolui.
var setas: SetasDeEvoluir
var desenho_de_torres: DesenhoDeTorres

var _partida: Partida
var _vista: VistaDoMapa
## Quantas vezes o card e o raio foram refeitos (só quando algo que eles mostram muda).
var remontagens := 0

## O ponto de torre do card aberto, ou -1.
var _ponto := -1
## O que o card mostrava na última montagem: ponto, Ouro, nível (-1 sem torre), era e a recusa do
## núcleo (que traz a pausa: o card abre só para olhar, pedido #69). Campos soltos: nada é alocado
## por quadro. `_ponto_visto` -1 quer dizer que nada foi montado.
var _ponto_visto := -1
var _ouro_visto := 0
var _nivel_visto := 0
var _era_vista := 0
var _recusa_vista: StringName = &"?"
## O tipo escolhido no ponto vazio (#275: 0 = a torre de flechas, 1 = a catapulta) e o da última montagem.
var _tipo := 0
var _tipo_visto := -1
var _tela: Control
## O que as setas mostravam: um resumo das torres (ponto, nível, se evolui) e o tamanho da tela. As
## posições só são refeitas quando ele muda.
var _assinatura_das_setas := -1
var _tamanho_das_setas := Vector2.ZERO


## Cria o desenho das torres e o card como filhos da `tela`, que é a dona dos nomes únicos.
func _init(partida: Partida, vista: VistaDoMapa, tela: Control) -> void:
	_partida = partida
	_vista = vista
	desenho_de_torres = DesenhoDeTorres.new()
	desenho_de_torres.name = "DesenhoDeTorres"
	tela.add_child(desenho_de_torres)
	_tela = tela
	setas = SetasDeEvoluir.new()
	tela.add_child(setas)
	card = CardDaTorre.new()
	tela.add_child(card)
	card.montar(tela)
	card.comprar.connect(_ao_comprar)
	card.fechar.connect(fechar)
	card.escolher_tipo.connect(_ao_escolher_tipo)
	balao = BalaoDaTorre.new()
	tela.add_child(balao)
	balao.montar(tela)
	balao.evoluir.connect(_ao_evoluir)


## Se o card ou o balão está aberto.
func aberto_na_tela() -> bool:
	return card.visible or balao.visible


## Consulta sem efeito: a que distância, na tela, do centro do que o toque pegaria (o corpo da torre,
## se caiu nele; senão o ponto de torre no chão). `INF` se não pegaria nada. É com isto que o
## roteador decide entre tropa e torre.
func distancia_ate_a_torre_tocada(ponto_da_tela: Vector2) -> float:
	var alvo := _alvo_do_toque(ponto_da_tela)
	return INF if alvo.is_empty() else ponto_da_tela.distance_to(alvo["centro"])


## Trata um toque do modo normal, já abaixo da barra do topo. Devolve verdadeiro quando caiu num
## ponto de torre: o card daquele ponto abre. Partida encerrada: nunca abre.
func tocar(ponto_da_tela: Vector2) -> bool:
	var alvo := _alvo_do_toque(ponto_da_tela)
	if alvo.is_empty():
		return false
	if alvo["ponto"] != _ponto:
		_tipo = 0
	_ponto = alvo["ponto"]
	_mostrar()
	aberto.emit()
	return true


## O ponto de torre que o toque pegaria e o centro dele na tela, ou vazio se não pegaria nenhum.
## O corpo da torre vem antes do chão: o alto dela aparece acima do ponto no chão.
func _alvo_do_toque(ponto_da_tela: Vector2) -> Dictionary:
	if not _partida.em_curso() or _partida.fase.torre == null:
		return {}
	var indice := _vista.torre_na_tela(ponto_da_tela, _partida.torres.construidas)
	if indice >= 0:
		return { "ponto": indice, "centro": _vista.centro_da_torre_na_tela(_partida.torres.no_ponto(indice)) }
	indice = _vista.ponto_de_torre_em(_vista.no_mapa(ponto_da_tela))
	if indice < 0:
		return {}
	return { "ponto": indice, "centro": _vista.na_tela(_partida.mapa.pontos_de_torre[indice]) }


func fechar() -> void:
	_ponto = -1
	_ponto_visto = -1
	_tipo = 0
	card.visible = false
	balao.fechar()
	desenho_de_torres.esconder_raio()


## Chamar a cada quadro, depois de a partida avançar. O Ouro muda, a torre evolui, a flecha anda.
func atualizar() -> void:
	desenho_de_torres.atualizar(_partida.torres.construidas, AnimacaoDaUnidade.tempo_de_jogo(_partida.relogio))
	_atualizar_as_setas()
	if _ponto < 0:
		return
	if not _partida.em_curso():
		fechar()
		return
	_mostrar()


## Refaz o card se o que ele mostra mudou (a pausa liga e desliga o botão sem esperar o quadro).
func atualizar_o_card() -> void:
	if _ponto >= 0 and _partida.em_curso():
		_mostrar()


## Selecionar no card: aceito, a torre fica construída e o card fecha (pedido do John em 20/12/2026:
## escolher, Selecionar, construída). Recusado (pausa, sem Ouro): nada muda e o card continua.
func _ao_comprar() -> void:
	if _ponto < 0 or _partida.torres.no_ponto(_ponto) != null:
		return
	if _partida.construir_torre(_ponto, _tipo) == Recusa.NENHUMA:
		fechar()


## Evoluir no balão: aceito, o balão passa a mostrar o nível seguinte. Recusado: nada muda.
func _ao_evoluir() -> void:
	if _ponto < 0 or _partida.torres.no_ponto(_ponto) == null:
		return
	if _partida.evoluir_torre(_ponto) == Recusa.NENHUMA:
		_mostrar()


## O jogador escolheu outro tipo de torre no ponto vazio: o card passa a mostrar o dele.
func _ao_escolher_tipo(indice: int) -> void:
	_tipo = indice
	if _ponto >= 0:
		_mostrar()


## Refaz o card e o raio a partir do estado de agora, se algo que eles mostram mudou.
func _mostrar() -> void:
	var tipos := _partida.fase.tipos_de_torre()
	var torre := _partida.torres.no_ponto(_ponto)
	var ficha := tipos[_tipo] if torre == null else torre.ficha
	# O ligado e o motivo vêm da recusa do núcleo, que já junta pausa e partida encerrada.
	var recusa: StringName
	if torre == null:
		recusa = _partida.recusa_de_construir_torre(_ponto, _tipo)
	else:
		recusa = _partida.recusa_de_evoluir_torre(_ponto)
	var ouro := _partida.economia.ouro
	var nivel := -1 if torre == null else torre.nivel
	if (_ponto == _ponto_visto and ouro == _ouro_visto and nivel == _nivel_visto
			and _partida.era == _era_vista and recusa == _recusa_vista and _tipo == _tipo_visto):
		return
	_tipo_visto = _tipo
	_ponto_visto = _ponto
	_ouro_visto = ouro
	_nivel_visto = nivel
	_era_vista = _partida.era
	_recusa_vista = recusa
	remontagens += 1
	var pedras := ficha.lanca_pedras()
	var nome := _nome(ficha).to_lower()
	if torre == null:
		balao.fechar()
		card.mostrar_tipos(_nomes_da_escolha(tipos), _tipo, _artes_da_escolha(tipos))
		# Na escolha lado a lado (pedido do John em 20/12/2026) o texto é para que a torre serve; os
		# números vão para as barras. Sem o propósito na ficha, ficam as linhas de antes.
		var texto := PackedStringArray([ficha.proposito]) if not ficha.proposito.is_empty() \
				else _linhas_do_nivel(ficha.niveis[0], pedras)
		card.mostrar("Construir " + nome, texto, ficha.custo_ouro, recusa == Recusa.NENHUMA, _motivo(recusa))
		card.mostrar_detalhes(_etiqueta(ficha), _barras(ficha, tipos))
		# O raio do nível base, para ver o que a torre alcança antes de pagar.
		desenho_de_torres.mostrar_raio(_partida.mapa.pontos_de_torre[_ponto], ficha.niveis[0].raio)
		return
	card.visible = false
	var atual := ficha.niveis[torre.nivel]
	var titulo := "%s · Nível %d" % [_nome_na_escolha(ficha), torre.nivel + 1]
	# Em pausa a recusa é a da pausa e não diz se é o último nível: pergunta à torre.
	if _partida.torres.recusa_de_evoluir(_ponto, _partida.era) == Recusa.NIVEL_MAXIMO:
		balao.mostrar(titulo, _linhas_do_nivel(atual, pedras), -1, false)
		_por_o_balao(torre)
		desenho_de_torres.mostrar_raio(torre.pos, atual.raio)
		return
	var proximo := ficha.niveis[torre.nivel + 1]
	balao.mostrar(titulo, _linhas_da_evolucao(atual, proximo, pedras), proximo.custo_ouro,
			recusa == Recusa.NENHUMA, _motivo(recusa, _nome_da_era(proximo.era_exigida)), recusa == Recusa.SEM_OURO)
	_por_o_balao(torre)
	# O disco do próximo nível só aparece quando ele alcança mais longe.
	desenho_de_torres.mostrar_raio(torre.pos, atual.raio, proximo.raio if proximo.raio > atual.raio else 0.0)


## O balão ao lado da torre, no campo entre a barra do topo e a base da tela.
func _por_o_balao(torre: Torre) -> void:
	var tela := _tela.get_rect()
	var topo := 0.0
	var barra := _tela.get_node_or_null("%BarraDoTopo") as Control
	if barra != null:
		topo = barra.get_global_rect().end.y
	var area := Rect2(PecasDePainel.MARGEM_LATERAL, topo + PecasDePainel.MARGEM_LATERAL,
			tela.size.x - 2 * PecasDePainel.MARGEM_LATERAL,
			tela.size.y - topo - PecasDePainel.MARGEM_LATERAL - PecasDePainel.MARGEM_DE_BAIXO)
	balao.posicionar(_vista.area_da_torre_na_tela(torre), area)


## As setas sobre as torres que o Ouro de agora evolui. As posições só são refeitas quando muda uma
## torre, o que ela pode, ou o tamanho da tela; fora da partida (encerrada), nenhuma.
func _atualizar_as_setas() -> void:
	var em_curso := _partida.em_curso()
	var assinatura := 0
	var alguma := false
	if em_curso:
		for torre in _partida.torres.construidas:
			var evolui := _partida.torres.recusa_de_evoluir(torre.ponto, _partida.era) == Recusa.NENHUMA
			alguma = alguma or evolui
			assinatura = (assinatura * 31 + torre.ponto * 8 + torre.nivel * 2 + int(evolui)) % 1000000007
	assinatura = assinatura * 2 + int(alguma)
	var tamanho := _tela.size
	if assinatura == _assinatura_das_setas and tamanho == _tamanho_das_setas:
		return
	_assinatura_das_setas = assinatura
	_tamanho_das_setas = tamanho
	var pontos := PackedVector2Array()
	if alguma:
		for torre in _partida.torres.construidas:
			if _partida.torres.recusa_de_evoluir(torre.ponto, _partida.era) == Recusa.NENHUMA:
				var area := _vista.area_da_torre_na_tela(torre)
				pontos.append(Vector2(area.get_center().x, area.position.y))
	setas.mostrar(pontos)


## O nome da torre como na escolha e no balão: "Torre de flechas" e o da ficha nas outras.
static func _nome_na_escolha(ficha: FichaTorre) -> String:
	return ficha.nome if ficha.lanca_pedras() else "Torre de flechas"


## O nome nos títulos do card: "Torre" na de flechas (como antes da catapulta) e o da ficha nas outras.
static func _nome(ficha: FichaTorre) -> String:
	return ficha.nome if ficha.lanca_pedras() else "Torre"


## As cartas da escolha do ponto vazio (#275; lado a lado desde 20/12/2026, pedido do John):
## "Torre de flechas\n300 de Ouro" e "Catapulta\n450 de Ouro". Com um tipo só, a carta dele aparece
## igual (ao lado da "Em breve").
static func _nomes_da_escolha(tipos: Array[FichaTorre]) -> PackedStringArray:
	var nomes := PackedStringArray()
	for ficha in tipos:
		nomes.append("%s\n%d de Ouro" % [_nome_na_escolha(ficha), ficha.custo_ouro])
	return nomes


static func _artes_da_escolha(tipos: Array[FichaTorre]) -> Array:
	var artes := []
	for ficha in tipos:
		artes.append(ficha.arte_da_carta)
	return artes


## A faixa do tipo: a da ficha, ou o nome em maiúsculas quando a ficha não tem.
static func _etiqueta(ficha: FichaTorre) -> String:
	return ficha.etiqueta if not ficha.etiqueta.is_empty() else _nome(ficha).to_upper()


## As três barras do nível base: ataque (dano por disparo), alcance (raio) e ritmo (disparos por
## segundo), cada uma em relação ao maior entre os tipos da fase.
static func _barras(ficha: FichaTorre, tipos: Array[FichaTorre]) -> Array:
	var maior := Vector3.ZERO
	for outra in tipos:
		maior = maior.max(_medidas(outra.niveis[0]))
	var minha := _medidas(ficha.niveis[0])
	var nivel := ficha.niveis[0]
	var ataque := "Ataque %s em área" % numero(nivel.ataque_por_flecha) if ficha.lanca_pedras() \
			else "Ataque %s" % numero(nivel.ataque_por_flecha)
	if not ficha.lanca_pedras() and nivel.flechas_por_disparo > 1:
		ataque += " × %d" % nivel.flechas_por_disparo
	return [
		[ataque, _fracao(minha.x, maior.x)],
		["Alcance %s" % numero(nivel.raio), _fracao(minha.y, maior.y)],
		["Ritmo %s s" % numero(nivel.intervalo), _fracao(minha.z, maior.z)],
	]


static func _medidas(nivel: FichaNivelTorre) -> Vector3:
	var ritmo := 1.0 / nivel.intervalo if nivel.intervalo > 0.0 else 0.0
	return Vector3(nivel.ataque_por_flecha * nivel.flechas_por_disparo, nivel.raio, ritmo)


static func _fracao(valor: float, maior: float) -> float:
	return valor / maior if maior > 0.0 else 0.0


## A era `numero` pelo nome dela na fase (#272: "Fortificação"); numa fase sem eras, "a 2ª era".
func _nome_da_era(numero: int) -> String:
	var eras := _partida.fase.eras
	if numero >= 1 and numero <= eras.size():
		return eras[numero - 1].nome
	return "a %dª era" % numero


## O texto que explica a recusa no card (vazio quando não há o que explicar).
static func _motivo(recusa: StringName, era_exigida := "") -> String:
	match recusa:
		Recusa.SEM_OURO:
			return MOTIVO_SEM_OURO
		Recusa.ERA_INSUFICIENTE:
			return "Exige %s" % era_exigida
		Recusa.PAUSA:
			return MOTIVO_DA_PAUSA
	return ""


static func _linhas_do_nivel(nivel: FichaNivelTorre, pedras := false) -> PackedStringArray:
	if pedras:
		var por_disparo := "%d pedra a cada %s s" if nivel.flechas_por_disparo == 1 else "%d pedras a cada %s s"
		return PackedStringArray([
			"Dano %s em área de raio %s" % [numero(nivel.ataque_por_flecha), numero(nivel.area)],
			por_disparo % [nivel.flechas_por_disparo, numero(nivel.intervalo)],
			"Raio %s (não alcança a menos de %s)" % [numero(nivel.raio), numero(nivel.raio_interno)],
		])
	var flechas := "%d flecha por disparo" if nivel.flechas_por_disparo == 1 else "%d flechas por disparo"
	return PackedStringArray([
		"Ataque %s por flecha" % numero(nivel.ataque_por_flecha),
		flechas % nivel.flechas_por_disparo,
		"Raio %s" % numero(nivel.raio),
	])


## Uma linha por coisa que muda do nível `de` para o nível `para`. Na catapulta (`pedras`), até três:
## o dano com a área, o raio e o ritmo (intervalo e pedras por disparo).
static func _linhas_da_evolucao(de: FichaNivelTorre, para: FichaNivelTorre, pedras := false) -> PackedStringArray:
	var linhas := PackedStringArray()
	if pedras:
		return _linhas_da_evolucao_da_catapulta(de, para)
	if not is_equal_approx(de.ataque_por_flecha, para.ataque_por_flecha):
		linhas.append("Ataque por flecha: %s para %s" % [numero(de.ataque_por_flecha), numero(para.ataque_por_flecha)])
	if not is_equal_approx(de.raio, para.raio):
		linhas.append("Raio: %s para %s" % [numero(de.raio), numero(para.raio)])
	if de.flechas_por_disparo != para.flechas_por_disparo:
		linhas.append("Flechas por disparo: %d para %d" % [de.flechas_por_disparo, para.flechas_por_disparo])
	return linhas


static func _linhas_da_evolucao_da_catapulta(de: FichaNivelTorre, para: FichaNivelTorre) -> PackedStringArray:
	var linhas := PackedStringArray()
	var dano_muda := not is_equal_approx(de.ataque_por_flecha, para.ataque_por_flecha)
	var area_muda := not is_equal_approx(de.area, para.area)
	if dano_muda or area_muda:
		linhas.append("Dano em área: %s para %s (área %s para %s)" % [numero(de.ataque_por_flecha),
				numero(para.ataque_por_flecha), numero(de.area), numero(para.area)])
	if not is_equal_approx(de.raio, para.raio):
		linhas.append("Raio: %s para %s" % [numero(de.raio), numero(para.raio)])
	var ritmo := PackedStringArray()
	if not is_equal_approx(de.intervalo, para.intervalo):
		ritmo.append("Intervalo: %s s para %s s" % [numero(de.intervalo), numero(para.intervalo)])
	if de.flechas_por_disparo != para.flechas_por_disparo:
		ritmo.append("%sedras: %d para %d" % ["p" if not ritmo.is_empty() else "P", de.flechas_por_disparo, para.flechas_por_disparo])
	if not ritmo.is_empty():
		linhas.append("; ".join(ritmo))
	return linhas


## Sem casa decimal quando o número é inteiro; senão, vírgula como separador (10,5).
static func numero(valor: float) -> String:
	if is_equal_approx(valor, roundf(valor)):
		return str(int(roundf(valor)))
	return ("%.2f" % valor).rstrip("0").replace(".", ",")
