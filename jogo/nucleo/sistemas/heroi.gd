class_name Heroi
extends RefCounted
## O herói do jogador (#277, GDD v0.11; desenho confirmado pelo John em 16/12/2026). Entra no começo da
## partida, sozinho numa tropa parada no portão, e se comanda como uma tropa (`Tropas`). Ao cair (a
## tropa dele sai de campo), espera `FichaFase.segundos_para_reviver` e então volta sozinho ao portão,
## pagando `FichaFase.favor_para_reviver` de Favor assim que o tem (pedido do John em 27/12/2026).

enum Estado { SEM_HEROI, EM_CAMPO, CAIDO }

var estado := Estado.SEM_HEROI
## O passo em que caiu pela última vez; -1 enquanto nunca caiu.
var passo_da_queda := -1

var _id_da_tropa := 0
var _relogio: Relogio
var _fase: FichaFase
var _mapa: Mapa
var _tropas: Tropas
var _economia: Economia
var _registro: Registro
var _eventos: Eventos


## Com herói na fase, ele já entra em campo.
func _init(fase: FichaFase, mapa: Mapa, relogio: Relogio, tropas: Tropas, economia: Economia, registro: Registro, eventos: Eventos) -> void:
	_fase = fase
	_relogio = relogio
	_mapa = mapa
	_tropas = tropas
	_economia = economia
	_registro = registro
	_eventos = eventos
	if fase.heroi != null:
		_entrar()


## A tropa do herói em campo, ou nula (caído ou sem herói).
func tropa() -> Tropa:
	if estado != Estado.EM_CAMPO:
		return null
	return _tropas.por_id(_id_da_tropa)


## A ficha do herói, ou nula se a fase não tem.
func ficha() -> FichaUnidade:
	return _fase.heroi


## Depois das mortes do passo que está rodando: a tropa dele fora de campo é a queda. A espera conta
## do fim deste passo (o valor que o relógio terá ao contá-lo).
func avancar() -> void:
	if estado != Estado.EM_CAMPO:
		return
	var em_campo := _tropas.por_id(_id_da_tropa)
	if em_campo != null:
		_regenerar(em_campo)
		return
	estado = Estado.CAIDO
	passo_da_queda = _relogio.passo + 1
	_registro.registrar_queda_do_heroi()
	_eventos.emitir(Evento.Tipo.HEROI_CAIU, 0, -1, _id_da_tropa)


## Passos que faltam para poder reviver; 0 se já pode (ou se não está caído).
func passos_para_reviver() -> int:
	if estado != Estado.CAIDO:
		return 0
	var espera := Relogio.passos_de(_fase.segundos_para_reviver)
	return maxi(0, passo_da_queda + espera - _relogio.passo)


## Por que ele ainda não volta.
func recusa_de_reviver() -> StringName:
	match estado:
		Estado.SEM_HEROI:
			return Recusa.SEM_HEROI
		Estado.EM_CAMPO:
			return Recusa.HEROI_EM_CAMPO
	if passos_para_reviver() > 0:
		return Recusa.HEROI_EM_ESPERA
	if not _economia.pode_pagar_favor(_fase.favor_para_reviver):
		return Recusa.SEM_FAVOR
	return Recusa.NENHUMA


## A cada passo, antes do combate: acabada a espera e com o Favor, paga e põe o herói de novo no portão, com a
## vida cheia.
func voltar_se_puder() -> void:
	if recusa_de_reviver() != Recusa.NENHUMA:
		return
	var pagou := _economia.pagar_favor(_fase.favor_para_reviver)
	assert(pagou, "o Favor foi conferido antes: cobre o custo")
	_registro.registrar_heroi_revivido(_fase.favor_para_reviver)
	_entrar()
	_eventos.emitir(Evento.Tipo.HEROI_VOLTOU, 0, -1, _id_da_tropa)


## A vida que volta neste passo (a regeneração por segundo dividida pelos passos do segundo), até a cheia.
## Parado num ponto do castelo, vale a `regeneracao_no_castelo` da ficha, se ela tem (pedido do John em 23/12/2026,
## #295); andando ou numa rota, a `regeneracao_por_segundo`.
func _regenerar(tropa: Tropa) -> void:
	var por_segundo := _fase.heroi.regeneracao_por_segundo
	if (_fase.heroi.regeneracao_no_castelo > 0.0 and tropa.ponto_de_defesa.esta_no_castelo()
			and _tropas.esta_no_ponto(tropa)):
		por_segundo = _fase.heroi.regeneracao_no_castelo
	if por_segundo <= 0.0:
		return
	for unidade in tropa.unidades:
		if unidade.vida > 0.0 and unidade.vida < unidade.ficha.vida:
			unidade.vida = minf(unidade.ficha.vida, unidade.vida + por_segundo / Relogio.PASSOS_POR_SEGUNDO)


func _entrar() -> void:
	var portao := Posicao.no_castelo(_mapa.portao)
	var unidades: Array[FichaUnidade] = [_fase.heroi]
	var nova := _tropas.criar(unidades, portao, false)
	_tropas.definir_ponto(nova, portao)
	_tropas.colocar_no_lugar(nova)
	_id_da_tropa = nova.id
	estado = Estado.EM_CAMPO
	_eventos.emitir(Evento.Tipo.TROPA_CRIADA, 0, -1, nova.id)
