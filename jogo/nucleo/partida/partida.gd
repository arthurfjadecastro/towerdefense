class_name Partida
extends RefCounted
## A partida (GDD §3.4, §10 e §12). Raiz do estado e único lugar que o muda: avança um
## passo fixo por vez. Quem alimenta a partida (as ondas, a tela) chama `criar_inimigo`.

enum Estado { EM_CURSO, VITORIA, DERROTA }

## Folga para o erro de soma do ponto flutuante na comparação com o comprimento da rota.
const FOLGA_DA_CHEGADA := 0.000001

var fase: FichaFase
var mapa: Mapa
var relogio: Relogio
var registro: Registro
var estado := Estado.EM_CURSO
var vidas: int
## Só os vivos, na ordem de criação.
var inimigos: Array[Inimigo] = []
## Quem alimenta a partida avisa aqui que não entra mais inimigo.
var entrada_encerrada := false
## Comandos aceitos: { "passo": int, "nome": StringName, "dados": Dictionary }.
var comandos: Array[Dictionary] = []

var _eventos: Array[Evento] = []
var _proximo_id := 1


func _init(ficha_da_fase: FichaFase) -> void:
	fase = ficha_da_fase
	mapa = Mapa.new(ficha_da_fase)
	relogio = Relogio.new()
	registro = Registro.new(mapa.rotas.size())
	vidas = ficha_da_fase.vidas


## Pergunta ao relógio quantos passos rodar e roda. Devolve quantos rodou.
func avancar(delta_real: float) -> int:
	var rodados := 0
	for _i in relogio.consumir(delta_real):
		if estado != Estado.EM_CURSO:
			break
		avancar_passo()
		rodados += 1
	return rodados


func avancar_passo() -> void:
	if estado != Estado.EM_CURSO:
		return
	_mover_inimigos()
	_chegadas_ao_castelo()
	_conferir_fim_de_fase()
	relogio.contar_passo()
	if estado != Estado.EM_CURSO:
		registro.passos = relogio.passo


func criar_inimigo(ficha: FichaUnidade, rota: int, onda: int = 0) -> Inimigo:
	if estado != Estado.EM_CURSO or rota < 0 or rota >= mapa.rotas.size():
		return null
	var inimigo := Inimigo.new()
	inimigo.id = _proximo_id
	_proximo_id += 1
	inimigo.ficha = ficha
	inimigo.rota = rota
	inimigo.s = 0.0
	inimigo.vida = ficha.vida
	inimigo.onda = maxi(onda, 0)
	inimigos.append(inimigo)
	registro.inimigos_criados += 1
	_emitir(Evento.Tipo.INIMIGO_ENTROU, inimigo.id, rota, 0)
	return inimigo


## Devolve os eventos acumulados desde a última chamada e esvazia a lista.
func recolher_eventos() -> Array[Evento]:
	var eventos := _eventos
	_eventos = []
	return eventos


## Estrelas só na vitória (GDD §3.4).
func estrelas() -> int:
	if estado != Estado.VITORIA:
		return 0
	if vidas >= fase.estrelas_3_a_partir_de:
		return 3
	if vidas >= fase.estrelas_2_a_partir_de:
		return 2
	return 1


## Sai do menu de pausa, por isso vale também com o relógio em pausa. Devolve uma `Recusa`.
func desistir() -> StringName:
	if estado != Estado.EM_CURSO:
		return Recusa.PARTIDA_ENCERRADA
	comandos.append({ "passo": relogio.passo, "nome": &"desistir", "dados": {} })
	_terminar(Estado.DERROTA)
	registro.passos = relogio.passo
	return Recusa.NENHUMA


func _mover_inimigos() -> void:
	for inimigo in inimigos:
		inimigo.s += inimigo.ficha.velocidade * fase.velocidade_base * Relogio.DURACAO_DO_PASSO


func _chegadas_ao_castelo() -> void:
	var chegaram: Array[Inimigo] = []
	for inimigo in inimigos:
		if inimigo.s >= mapa.rotas[inimigo.rota].comprimento - FOLGA_DA_CHEGADA:
			chegaram.append(inimigo)
	for inimigo in chegaram:
		inimigos.erase(inimigo)
		# Com as vidas já em zero (duas chegadas no mesmo passo) a chegada ainda conta
		# no registro e no evento, com zero vidas tiradas.
		var tiradas := mini(inimigo.ficha.vidas_que_tira, vidas)
		vidas -= tiradas
		registro.contar_chegada(inimigo.rota, inimigo.onda, tiradas)
		_emitir(Evento.Tipo.INIMIGO_CHEGOU, inimigo.id, inimigo.rota, tiradas)


## A derrota vem antes da vitória.
func _conferir_fim_de_fase() -> void:
	if vidas <= 0:
		_terminar(Estado.DERROTA)
	elif entrada_encerrada and inimigos.is_empty():
		_terminar(Estado.VITORIA)


func _terminar(final: Estado) -> void:
	estado = final
	registro.resultado = final
	registro.vidas_no_fim = vidas
	registro.estrelas = estrelas()
	_emitir(Evento.Tipo.FIM_DE_FASE, 0, -1, final)


func _emitir(tipo: Evento.Tipo, id_do_inimigo: int, rota: int, valor: int) -> void:
	var evento := Evento.new()
	evento.tipo = tipo
	evento.passo = relogio.passo
	evento.inimigo = id_do_inimigo
	evento.rota = rota
	evento.valor = valor
	_eventos.append(evento)
