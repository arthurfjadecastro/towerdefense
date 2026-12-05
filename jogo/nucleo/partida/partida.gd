class_name Partida
extends RefCounted
## A partida (GDD §3.4, §10 e §12). Raiz do estado: cria os sistemas, avança um passo fixo por
## vez chamando as etapas deles na ordem, e repassa os comandos. Cada regra mora no seu sistema.

enum Estado { EM_CURSO, VITORIA, DERROTA }

var fase: FichaFase
var mapa: Mapa
var relogio: Relogio
var registro: Registro
var estado := Estado.EM_CURSO
## As do castelo; os testes e a tela leem e escrevem por aqui.
var vidas: int:
	get:
		return castelo.vidas
	set(valor):
		castelo.vidas = valor
## Só os vivos, na ordem de criação; sempre a mesma lista (a tela guarda a referência).
var inimigos: Array[Inimigo]:
	get:
		return _inimigos.vivos
## Não entra mais inimigo. Com ondas, vem delas a cada passo; sem ondas, quem alimenta avisa.
var entrada_encerrada := false
## Comandos de jogo aceitos, na ordem. Pausa e velocidade não entram: não mudam o resultado.
var comandos: Array[Comando] = []
var ondas: Ondas
var economia: Economia
var tropas: Tropas
var combate: Combate
var castelo: Castelo
## A bandeira de reunião, que é das tropas.
var bandeira: Posicao:
	get:
		return tropas.bandeira
## O que a tela precisa saber que aconteceu; os sistemas emitem nela.
var eventos: Eventos

var _inimigos: Inimigos


func _init(ficha_da_fase: FichaFase) -> void:
	fase = ficha_da_fase
	mapa = Mapa.new(ficha_da_fase)
	relogio = Relogio.new()
	eventos = Eventos.new(relogio)
	registro = Registro.new(mapa.rotas.size())
	economia = Economia.new(ficha_da_fase.comida_inicial, ficha_da_fase.ouro_inicial, registro)
	tropas = Tropas.new(Formacao.new(ficha_da_fase), ficha_da_fase.presets, mapa.portao, registro, eventos)
	combate = Combate.new(mapa, ficha_da_fase, registro, eventos)
	castelo = Castelo.new(ficha_da_fase, mapa, registro, eventos)
	_inimigos = Inimigos.new(mapa, ficha_da_fase, registro, eventos)
	ondas = Ondas.new(ficha_da_fase.ondas, Relogio.passos_de(ficha_da_fase.espera_entre_ondas), registro, eventos)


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
	_etapa_de_ondas()
	economia.renda_da_partida(relogio.passo, ondas.inicio_da_primeira(), fase.renda_de_comida_por_segundo, fase.renda_de_ouro_por_segundo)
	combate.decidir_bloqueios(tropas, inimigos)
	_inimigos.mover()
	tropas.mover(mapa, fase.velocidade_base)
	combate.mover_unidades(tropas, inimigos)
	combate.trocar_golpes(tropas, inimigos)
	combate.resolver_mortes(tropas, inimigos, economia)
	castelo.receber_chegadas(inimigos)
	# O fim de fase é dentro do passo: o evento leva o passo atual; o registro, os rodados (este conta).
	_conferir_fim_de_fase(relogio.passo + 1)
	relogio.contar_passo()


func criar_inimigo(ficha: FichaUnidade, rota: int, onda: int = 0) -> Inimigo:
	if estado != Estado.EM_CURSO:
		return null
	return _inimigos.criar(ficha, rota, onda)


## Um comando por linha: é o que a comparação de partidas roteirizadas confere.
func comandos_como_texto() -> String:
	var linhas: Array[String] = []
	for comando in comandos:
		linhas.append(comando.como_texto())
	return "\n".join(linhas)


## Devolve os eventos acumulados desde a última chamada e esvazia a lista.
func recolher_eventos() -> Array[Evento]:
	return eventos.recolher()


## Estrelas só na vitória (GDD §3.4).
func estrelas() -> int:
	if estado != Estado.VITORIA:
		return 0
	return castelo.estrelas()


## Sai do menu de pausa, por isso vale também com o relógio em pausa. Devolve uma `Recusa`.
func desistir() -> StringName:
	if estado != Estado.EM_CURSO:
		return Recusa.PARTIDA_ENCERRADA
	comandos.append(Comando.new(relogio.passo, &"desistir"))
	_terminar(Estado.DERROTA, relogio.passo)
	return Recusa.NENHUMA


## A primeira onda só começa por comando (GDD §3, item 3). Devolve uma `Recusa`.
func chamar_primeira_onda() -> StringName:
	var recusa := _recusa_de_momento()
	if recusa == Recusa.NENHUMA:
		recusa = ondas.chamar_primeira(relogio.passo)
	return _registrar_se_aceito(recusa, &"chamar_primeira_onda")


## Começa já a próxima onda (GDD §3.1). `origem` é `&"botao"` ou `&"toque_duplo"`. Devolve
## uma `Recusa`.
func antecipar_onda(origem: StringName = &"botao") -> StringName:
	var recusa := _recusa_de_momento()
	if recusa == Recusa.NENHUMA:
		recusa = ondas.antecipar(relogio.passo, origem == &"toque_duplo", economia, fase)
	return _registrar_se_aceito(recusa, &"antecipar_onda", { "origem": origem })


## Compra uma tropa montada pelo jogador (GDD §5.1). Devolve uma `Recusa`.
func comprar_tropa(unidades: Array[FichaUnidade]) -> StringName:
	var recusa := _recusa_de_momento()
	if recusa == Recusa.NENHUMA:
		recusa = tropas.comprar(unidades, economia, mapa)
	return _registrar_compra_se_aceita(recusa, &"montagem")


## Compra o preset de índice `indice` (GDD §5.1). Devolve uma `Recusa`.
func comprar_preset(indice: int) -> StringName:
	var recusa := _recusa_de_momento()
	if recusa == Recusa.NENHUMA:
		recusa = tropas.comprar_preset(indice, economia, mapa)
	return _registrar_compra_se_aceita(recusa, &"preset", { "preset": indice })


## Troca a composição de um preset. A pausa só deixa ver o mapa e o HUD (D6), então não vale
## nela. Entra nos comandos porque muda o que as compras seguintes fazem.
func salvar_preset(indice: int, unidades: Array[FichaUnidade]) -> StringName:
	var recusa := _recusa_de_momento()
	if recusa == Recusa.NENHUMA:
		recusa = tropas.salvar_preset(indice, unidades)
	if recusa != Recusa.NENHUMA:
		return recusa
	return _registrar_se_aceito(recusa, &"salvar_preset", { "preset": indice, "unidades": _ids_em_texto(unidades) })


## Compra de novo a última composição comprada. Devolve uma `Recusa`.
func repetir_ultima_tropa() -> StringName:
	var recusa := _recusa_de_momento()
	if recusa == Recusa.NENHUMA:
		recusa = tropas.repetir_ultima(economia, mapa)
	return _registrar_compra_se_aceita(recusa, &"repetir")


## Move a bandeira (GDD §5.2): só as próximas compras vão para o lugar novo. Devolve uma `Recusa`.
func mover_bandeira(ponto: Vector2) -> StringName:
	var recusa := _recusa_de_momento()
	if recusa == Recusa.NENHUMA:
		tropas.mover_bandeira(ponto, mapa)
	return _registrar_se_aceito(recusa, &"mover_bandeira", { "x": ponto.x, "y": ponto.y })


## Manda a tropa para outro ponto (GDD §5.3). A ordem encerra o combate dela (GDD §11.2 e
## §11.5). Devolve uma `Recusa`.
func mover_tropa(id_da_tropa: int, ponto: Vector2) -> StringName:
	var recusa := _recusa_de_momento()
	if recusa == Recusa.NENHUMA:
		recusa = tropas.mandar(id_da_tropa, ponto, mapa)
	if recusa == Recusa.NENHUMA:
		combate.soltar_tropa(tropas.por_id(id_da_tropa), inimigos)
	return _registrar_se_aceito(recusa, &"mover_tropa", { "tropa": id_da_tropa, "x": ponto.x, "y": ponto.y })


## O que `antecipar_onda` pagaria neste passo; zeros sempre que ela seria recusada.
func premio_de_antecipar_agora() -> Premio:
	if _recusa_de_momento() != Recusa.NENHUMA:
		return Premio.new()
	return ondas.premio_de_antecipar(relogio.passo, fase)


## A parte da recusa que é da partida: encerrada ou em pausa (D6).
func _recusa_de_momento() -> StringName:
	if estado != Estado.EM_CURSO:
		return Recusa.PARTIDA_ENCERRADA
	if not relogio.aceita_comandos():
		return Recusa.PAUSA
	return Recusa.NENHUMA


## Registra o comando, se foi aceito, e devolve a recusa.
func _registrar_se_aceito(recusa: StringName, nome: StringName, dados: Dictionary = {}) -> StringName:
	if recusa == Recusa.NENHUMA:
		comandos.append(Comando.new(relogio.passo, nome, dados))
	return recusa


## O comando de uma compra aceita leva a composição comprada, que é a última das tropas.
func _registrar_compra_se_aceita(recusa: StringName, origem: StringName, extras: Dictionary = {}) -> StringName:
	if recusa != Recusa.NENHUMA:
		return recusa
	var dados := { "unidades": _ids_em_texto(tropas.ultima_composicao), "origem": origem }
	dados.merge(extras)
	return _registrar_se_aceito(recusa, &"comprar_tropa", dados)


func _ids_em_texto(unidades: Array[FichaUnidade]) -> String:
	var ids: Array[String] = []
	for ficha in unidades:
		ids.append(str(ficha.id))
	return ",".join(ids)


## Cria os inimigos que as ondas entregam neste passo.
func _etapa_de_ondas() -> void:
	if ondas.total() == 0:
		return
	for entrada in ondas.entradas_do_passo(relogio.passo):
		_inimigos.criar(entrada.ficha, entrada.rota, entrada.onda)
	entrada_encerrada = ondas.entrada_encerrada()


## A derrota vem antes da vitória.
func _conferir_fim_de_fase(passos_rodados: int) -> void:
	if castelo.caiu():
		_terminar(Estado.DERROTA, passos_rodados)
	elif entrada_encerrada and inimigos.is_empty():
		_terminar(Estado.VITORIA, passos_rodados)


func _terminar(final: Estado, passos_rodados: int) -> void:
	estado = final
	registro.registrar_fim(final, vidas, passos_rodados, estrelas())
	eventos.emitir(Evento.Tipo.FIM_DE_FASE, 0, -1, final)
