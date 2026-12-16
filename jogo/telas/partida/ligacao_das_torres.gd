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



## Cria o desenho das torres e o card como filhos da `tela`, que é a dona dos nomes únicos.
func _init(partida: Partida, vista: VistaDoMapa, tela: Control) -> void:
	_partida = partida
	_vista = vista
	desenho_de_torres = DesenhoDeTorres.new()
	desenho_de_torres.name = "DesenhoDeTorres"
	tela.add_child(desenho_de_torres)
	card = CardDaTorre.new()
	tela.add_child(card)
	card.montar(tela)
	card.comprar.connect(_ao_comprar)
	card.fechar.connect(fechar)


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
	card.visible = false
	desenho_de_torres.esconder_raio()


## Chamar a cada quadro, depois de a partida avançar. O Ouro muda, a torre evolui, a flecha anda.
func atualizar() -> void:
	desenho_de_torres.atualizar(_partida.torres.construidas, AnimacaoDaUnidade.tempo_de_jogo(_partida.relogio))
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


## Aceito: o card passa a mostrar o próximo estado da mesma torre. Recusado (pausa, sem Ouro): nada
## muda e o card continua como está.
func _ao_comprar() -> void:
	if _ponto < 0:
		return
	var recusa := _partida.construir_torre(_ponto) if _partida.torres.no_ponto(_ponto) == null \
			else _partida.evoluir_torre(_ponto)
	if recusa == Recusa.NENHUMA:
		_mostrar()


## Refaz o card e o raio a partir do estado de agora, se algo que eles mostram mudou.
func _mostrar() -> void:
	var ficha := _partida.fase.torre
	var torre := _partida.torres.no_ponto(_ponto)
	# O ligado e o motivo vêm da recusa do núcleo, que já junta pausa e partida encerrada.
	var recusa: StringName
	if torre == null:
		recusa = _partida.recusa_de_construir_torre(_ponto)
	else:
		recusa = _partida.recusa_de_evoluir_torre(_ponto)
	var ouro := _partida.economia.ouro
	var nivel := -1 if torre == null else torre.nivel
	if (_ponto == _ponto_visto and ouro == _ouro_visto and nivel == _nivel_visto
			and _partida.era == _era_vista and recusa == _recusa_vista):
		return
	_ponto_visto = _ponto
	_ouro_visto = ouro
	_nivel_visto = nivel
	_era_vista = _partida.era
	_recusa_vista = recusa
	remontagens += 1
	if torre == null:
		card.mostrar("Construir torre", _linhas_do_nivel(ficha.niveis[0]), ficha.custo_ouro,
				recusa == Recusa.NENHUMA, _motivo(recusa))
		# O raio do nível base, para ver o que a torre alcança antes de pagar.
		desenho_de_torres.mostrar_raio(_partida.mapa.pontos_de_torre[_ponto], ficha.niveis[0].raio)
		return
	var atual := ficha.niveis[torre.nivel]
	# Em pausa a recusa é a da pausa e não diz se é o último nível: pergunta à torre.
	if _partida.torres.recusa_de_evoluir(_ponto, _partida.era) == Recusa.NIVEL_MAXIMO:
		card.mostrar("Torre no nível máximo", _linhas_do_nivel(atual), -1, false)
		desenho_de_torres.mostrar_raio(torre.pos, atual.raio)
		return
	var proximo := ficha.niveis[torre.nivel + 1]
	card.mostrar("Evoluir torre", _linhas_da_evolucao(atual, proximo), proximo.custo_ouro,
			recusa == Recusa.NENHUMA, _motivo(recusa, _nome_da_era(proximo.era_exigida)))
	# O disco do próximo nível só aparece quando ele alcança mais longe.
	desenho_de_torres.mostrar_raio(torre.pos, atual.raio, proximo.raio if proximo.raio > atual.raio else 0.0)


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


static func _linhas_do_nivel(nivel: FichaNivelTorre) -> PackedStringArray:
	var flechas := "%d flecha por disparo" if nivel.flechas_por_disparo == 1 else "%d flechas por disparo"
	return PackedStringArray([
		"Ataque %s por flecha" % numero(nivel.ataque_por_flecha),
		flechas % nivel.flechas_por_disparo,
		"Raio %s" % numero(nivel.raio),
	])


## Uma linha por coisa que muda do nível `de` para o nível `para`.
static func _linhas_da_evolucao(de: FichaNivelTorre, para: FichaNivelTorre) -> PackedStringArray:
	var linhas := PackedStringArray()
	if not is_equal_approx(de.ataque_por_flecha, para.ataque_por_flecha):
		linhas.append("Ataque por flecha: %s para %s" % [numero(de.ataque_por_flecha), numero(para.ataque_por_flecha)])
	if not is_equal_approx(de.raio, para.raio):
		linhas.append("Raio: %s para %s" % [numero(de.raio), numero(para.raio)])
	if de.flechas_por_disparo != para.flechas_por_disparo:
		linhas.append("Flechas por disparo: %d para %d" % [de.flechas_por_disparo, para.flechas_por_disparo])
	return linhas


## Sem casa decimal quando o número é inteiro; senão, vírgula como separador (10,5).
static func numero(valor: float) -> String:
	if is_equal_approx(valor, roundf(valor)):
		return str(int(roundf(valor)))
	return ("%.2f" % valor).rstrip("0").replace(".", ",")
