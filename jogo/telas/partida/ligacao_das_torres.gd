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

var card: CardDaTorre
var desenho_de_torres: DesenhoDeTorres
var desenho_de_flechas: DesenhoDeFlechas

var _partida: Partida
var _vista: VistaDoMapa
## Quantas vezes o card e o raio foram refeitos (só quando algo que eles mostram muda).
var remontagens := 0

## Em pausa o card abre só para olhar (pedido #69): o botão fica desligado e o motivo diz por quê.
var so_olhar := false:
	set(valor):
		if valor == so_olhar:
			return
		so_olhar = valor
		_chave = []
		if _ponto >= 0:
			_mostrar()

## O ponto de torre do card aberto, ou -1.
var _ponto := -1
## O que o card mostrava na última montagem: ponto, Ouro, nível (-1 sem torre) e era.
var _chave: Array[int] = []


## Cria os desenhos e o card como filhos da `tela`, que é a dona dos nomes únicos.
func _init(partida: Partida, vista: VistaDoMapa, tela: Control) -> void:
	_partida = partida
	_vista = vista
	desenho_de_torres = DesenhoDeTorres.new()
	desenho_de_torres.name = "DesenhoDeTorres"
	tela.add_child(desenho_de_torres)
	desenho_de_flechas = DesenhoDeFlechas.new()
	desenho_de_flechas.name = "DesenhoDeFlechas"
	tela.add_child(desenho_de_flechas)
	desenho_de_flechas.montar(partida.mapa)
	card = CardDaTorre.new()
	tela.add_child(card)
	card.montar(tela)
	card.comprar.connect(_ao_comprar)
	card.fechar.connect(fechar)


## Trata um toque do modo normal, já abaixo da barra do topo. Devolve verdadeiro quando caiu num
## ponto de torre: o card daquele ponto abre. Partida encerrada: nunca abre.
func tocar(ponto_da_tela: Vector2) -> bool:
	if _partida.estado != Partida.Estado.EM_CURSO:
		return false
	# O corpo da torre vem antes do chão: o alto dela aparece acima do ponto no chão.
	var indice := _vista.torre_na_tela(ponto_da_tela, _partida.torres.construidas)
	if indice < 0:
		indice = _vista.ponto_de_torre_em(_vista.no_mapa(ponto_da_tela))
	if indice < 0 or _partida.fase.torre == null:
		return false
	_ponto = indice
	_mostrar()
	aberto.emit()
	return true


func fechar() -> void:
	_ponto = -1
	_chave = []
	card.visible = false
	desenho_de_torres.esconder_raio()


## Chamar a cada quadro, depois de a partida avançar. O Ouro muda, a torre evolui, a flecha anda.
func atualizar() -> void:
	desenho_de_torres.atualizar(_partida.torres.construidas)
	desenho_de_flechas.atualizar(_partida.projeteis.em_voo, _partida.inimigos, _partida.tropas.em_campo)
	if _ponto < 0:
		return
	if _partida.estado != Partida.Estado.EM_CURSO:
		fechar()
		return
	_mostrar()


## Aceito: o card passa a mostrar o próximo estado da mesma torre. Recusado (pausa, sem Ouro): nada
## muda e o card continua como está.
func _ao_comprar() -> void:
	if _ponto < 0 or so_olhar:
		return
	var recusa := _partida.construir_torre(_ponto) if _partida.torres.no_ponto(_ponto) == null \
			else _partida.evoluir_torre(_ponto)
	if recusa == Recusa.NENHUMA:
		_mostrar()


## Refaz o card e o raio a partir do estado de agora, se algo que eles mostram mudou.
func _mostrar() -> void:
	var ficha := _partida.fase.torre
	var torre := _partida.torres.no_ponto(_ponto)
	var ouro := _partida.economia.ouro
	var chave: Array[int] = [_ponto, ouro, -1 if torre == null else torre.nivel, _partida.era]
	if chave == _chave:
		return
	_chave = chave
	remontagens += 1
	if torre == null:
		card.mostrar("Construir torre", _linhas_do_nivel(ficha.niveis[0]), ficha.custo_ouro,
				_pode(ouro >= ficha.custo_ouro), _motivo("Falta Ouro"))
		# O raio do nível base, para ver o que a torre alcança antes de pagar.
		desenho_de_torres.mostrar_raio(_partida.mapa.pontos_de_torre[_ponto], ficha.niveis[0].raio)
		return
	var atual := ficha.niveis[torre.nivel]
	if torre.nivel + 1 >= ficha.niveis.size():
		card.mostrar("Torre no nível máximo", _linhas_do_nivel(atual), -1, false)
		desenho_de_torres.mostrar_raio(torre.pos, atual.raio)
		return
	var proximo := ficha.niveis[torre.nivel + 1]
	var exige_era := proximo.era_exigida > _partida.era
	var motivo := "Exige a %dª era" % proximo.era_exigida if exige_era else "Falta Ouro"
	card.mostrar("Evoluir torre", _linhas_da_evolucao(atual, proximo), proximo.custo_ouro,
			_pode(not exige_era and ouro >= proximo.custo_ouro), _motivo(motivo))
	# O disco do próximo nível só aparece quando ele alcança mais longe.
	desenho_de_torres.mostrar_raio(torre.pos, atual.raio, proximo.raio if proximo.raio > atual.raio else 0.0)


func _pode(saldo_cobre: bool) -> bool:
	return saldo_cobre and not so_olhar


func _motivo(da_compra: String) -> String:
	return MOTIVO_DA_PAUSA if so_olhar else da_compra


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
