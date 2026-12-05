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
## Não entra mais inimigo. Com ondas, a partida copia daqui a cada passo; sem ondas, quem alimenta avisa.
var entrada_encerrada := false
## Comandos de jogo aceitos, na ordem. Pausa e velocidade não entram: não mudam o resultado.
var comandos: Array[Comando] = []
## As ondas da fase. Numa fase sem ondas, quem alimenta a partida controla `entrada_encerrada`.
var ondas: Ondas
var economia: Economia
var tropas: Tropas
var combate: Combate
## A única bandeira de reunião (GDD §5.2): começa no portão e só se move.
var bandeira: Posicao

var _eventos: Array[Evento] = []
var _proximo_id := 1


func _init(ficha_da_fase: FichaFase) -> void:
	fase = ficha_da_fase
	mapa = Mapa.new(ficha_da_fase)
	relogio = Relogio.new()
	registro = Registro.new(mapa.rotas.size())
	vidas = ficha_da_fase.vidas
	economia = Economia.new(ficha_da_fase.comida_inicial, ficha_da_fase.ouro_inicial, registro)
	tropas = Tropas.new(ficha_da_fase.presets)
	combate = Combate.new(mapa, ficha_da_fase, registro)
	bandeira = Posicao.no_castelo(mapa.portao)
	ondas = Ondas.new(ficha_da_fase.ondas, Relogio.passos_de(ficha_da_fase.espera_entre_ondas))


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
	_etapa_de_renda()
	combate.decidir_bloqueios(tropas, inimigos)
	_mover_inimigos()
	_mover_tropas()
	combate.mover_unidades(tropas, inimigos)
	combate.trocar_golpes(tropas, inimigos)
	_etapa_de_mortes()
	_chegadas_ao_castelo()
	# O fim de fase acontece dentro do passo: o evento leva o passo atual, e o registro, os passos
	# rodados. `relogio.passo + 1` é o valor que `relogio.contar_passo()` vai dar logo abaixo.
	_conferir_fim_de_fase(relogio.passo + 1)
	relogio.contar_passo()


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


## Um comando por linha: é o que a comparação de partidas roteirizadas confere.
func comandos_como_texto() -> String:
	var linhas: Array[String] = []
	for comando in comandos:
		linhas.append(comando.como_texto())
	return "\n".join(linhas)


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
	comandos.append(Comando.new(relogio.passo, &"desistir"))
	_terminar(Estado.DERROTA, relogio.passo)
	return Recusa.NENHUMA


## A primeira onda só começa por comando (GDD §3, item 3). Devolve uma `Recusa`.
func chamar_primeira_onda() -> StringName:
	var recusa := _recusa_de_onda()
	if recusa != Recusa.NENHUMA:
		return recusa
	if ondas.ja_comecou():
		return Recusa.ONDA_JA_CHAMADA
	comandos.append(Comando.new(relogio.passo, &"chamar_primeira_onda"))
	_comecar_onda()
	return Recusa.NENHUMA


## Começa já a próxima onda, somando com as que estão em campo (GDD §3.1). `origem` é
## `&"botao"` ou `&"toque_duplo"`. Devolve uma `Recusa`.
func antecipar_onda(origem: StringName = &"botao") -> StringName:
	var recusa := _recusa_de_antecipar()
	if recusa != Recusa.NENHUMA:
		return recusa
	var pulados := ondas.passos_para_a_proxima(relogio.passo)
	var premio := Premio.de_antecipar(fase, ondas.proxima(), pulados, Relogio.passos_de(fase.espera_entre_ondas))
	comandos.append(Comando.new(relogio.passo, &"antecipar_onda", { "origem": origem }))
	# Com zero passos pulados a onda começaria agora de qualquer jeito: nada foi antecipado.
	if pulados > 0:
		registro.antecipacoes += 1
		if origem == &"toque_duplo":
			registro.antecipacoes_por_toque_duplo += 1
		registro.passos_antecipados += pulados
		economia.receber_antecipacao(premio)
		_emitir(Evento.Tipo.ONDA_ANTECIPADA, 0, -1, pulados)
	_comecar_onda()
	return Recusa.NENHUMA


## Compra uma tropa montada pelo jogador (GDD §5.1). Devolve uma `Recusa`.
func comprar_tropa(unidades: Array[FichaUnidade]) -> StringName:
	var recusa := _recusa_de_compra(unidades)
	if recusa != Recusa.NENHUMA:
		return recusa
	_comprar(unidades, &"montagem")
	return Recusa.NENHUMA


## Compra o preset de índice `indice` (GDD §5.1). Devolve uma `Recusa`.
func comprar_preset(indice: int) -> StringName:
	var unidades := tropas.composicao_do_preset(indice)
	var propria := Recusa.NENHUMA if Composicao.e_valida(unidades) else Recusa.PRESET_INVALIDO
	var recusa := _recusa_de_compra(unidades, propria)
	if recusa != Recusa.NENHUMA:
		return recusa
	_comprar(unidades, &"preset", { "preset": indice })
	return Recusa.NENHUMA


## Troca a composição de um preset. É configuração, não ordem de jogo: vale também em
## pausa. Entra nos comandos porque muda o que as compras seguintes fazem.
func salvar_preset(indice: int, unidades: Array[FichaUnidade]) -> StringName:
	var recusa := _recusa_de_encerrada()
	if recusa != Recusa.NENHUMA:
		return recusa
	if not tropas.tem_preset(indice):
		return Recusa.PRESET_INVALIDO
	if not Composicao.e_valida(unidades):
		return Recusa.TROPA_INVALIDA
	tropas.guardar_preset(indice, unidades)
	comandos.append(Comando.new(relogio.passo, &"salvar_preset", { "preset": indice, "unidades": _ids_em_texto(unidades) }))
	return Recusa.NENHUMA


## Compra de novo a última composição comprada. Devolve uma `Recusa`.
func repetir_ultima_tropa() -> StringName:
	var unidades := tropas.ultima_composicao
	var propria := Recusa.NENHUMA if tropas.tem_ultima() else Recusa.SEM_TROPA_ANTERIOR
	var recusa := _recusa_de_compra(unidades, propria)
	if recusa != Recusa.NENHUMA:
		return recusa
	_comprar(unidades, &"repetir")
	return Recusa.NENHUMA


## Move a bandeira para o ponto válido mais próximo do toque (GDD §5.2). Não mexe nas
## tropas que já existem: só as próximas compras vão para o lugar novo. Devolve uma `Recusa`.
func mover_bandeira(ponto: Vector2) -> StringName:
	var recusa := _recusa_de_momento()
	if recusa != Recusa.NENHUMA:
		return recusa
	bandeira = mapa.posicao_mais_proxima(ponto)
	registro.movimentos_da_bandeira += 1
	comandos.append(Comando.new(relogio.passo, &"mover_bandeira", { "x": ponto.x, "y": ponto.y }))
	return Recusa.NENHUMA


## Manda a tropa para o ponto válido mais próximo do toque (GDD §5.3). Ela anda para lá a
## partir de onde está, em bloco: não existe ordem para uma unidade só. Devolve uma `Recusa`.
func mover_tropa(id_da_tropa: int, ponto: Vector2) -> StringName:
	var recusa := _recusa_de_momento()
	if recusa != Recusa.NENHUMA:
		return recusa
	var tropa := tropas.por_id(id_da_tropa)
	if tropa == null:
		return Recusa.TROPA_INEXISTENTE
	tropas.definir_ponto(tropa, mapa.posicao_mais_proxima(ponto), mapa)
	registro.ordens_de_movimento += 1
	comandos.append(Comando.new(relogio.passo, &"mover_tropa", { "tropa": id_da_tropa, "x": ponto.x, "y": ponto.y }))
	return Recusa.NENHUMA


## O que `antecipar_onda` pagaria neste passo; zeros sempre que ela seria recusada.
func premio_de_antecipar_agora() -> Premio:
	if _recusa_de_antecipar() != Recusa.NENHUMA:
		return Premio.new()
	var pulados := ondas.passos_para_a_proxima(relogio.passo)
	return Premio.de_antecipar(fase, ondas.proxima(), pulados, Relogio.passos_de(fase.espera_entre_ondas))


func _recusa_de_antecipar() -> StringName:
	var recusa := _recusa_de_onda()
	if recusa != Recusa.NENHUMA:
		return recusa
	if not ondas.ja_comecou() or not ondas.ha_proxima():
		return Recusa.SEM_PROXIMA_ONDA
	return Recusa.NENHUMA


func _recusa_de_encerrada() -> StringName:
	if estado != Estado.EM_CURSO:
		return Recusa.PARTIDA_ENCERRADA
	return Recusa.NENHUMA


func _recusa_de_momento() -> StringName:
	var recusa := _recusa_de_encerrada()
	if recusa != Recusa.NENHUMA:
		return recusa
	if not relogio.aceita_comandos():
		return Recusa.PAUSA
	return Recusa.NENHUMA


func _recusa_de_saldo(unidades: Array[FichaUnidade]) -> StringName:
	if Composicao.custo_de(unidades) > economia.comida:
		return Recusa.SEM_COMIDA
	return Recusa.NENHUMA


## A cadeia de recusas das três compras: o momento, a recusa própria de quem compra
## (`propria`, vinda de fora), a validade da lista e o saldo, nesta ordem.
func _recusa_de_compra(unidades: Array[FichaUnidade], propria: StringName = Recusa.NENHUMA) -> StringName:
	var recusa := _recusa_de_momento()
	if recusa != Recusa.NENHUMA:
		return recusa
	if propria != Recusa.NENHUMA:
		return propria
	if not Composicao.e_valida(unidades):
		return Recusa.TROPA_INVALIDA
	return _recusa_de_saldo(unidades)


## Paga, cria a tropa no portão, avisa e registra. Quem chama já validou tudo.
func _comprar(unidades: Array[FichaUnidade], origem: StringName, extras: Dictionary = {}) -> void:
	var custo := Composicao.custo_de(unidades)
	var pagou := economia.pagar_comida(custo)
	assert(pagou, "a compra foi validada antes: o saldo cobre o custo")
	var tropa := tropas.criar(unidades, Posicao.no_castelo(mapa.portao))
	tropas.definir_ponto(tropa, bandeira, mapa)
	combate.colocar_no_lugar(tropas, tropa)
	registro.registrar_compra(unidades, origem, custo)
	var dados := { "unidades": _ids_em_texto(unidades), "origem": origem }
	dados.merge(extras)
	comandos.append(Comando.new(relogio.passo, &"comprar_tropa", dados))
	_emitir(Evento.Tipo.TROPA_CRIADA, 0, -1, tropa.id)


func _ids_em_texto(unidades: Array[FichaUnidade]) -> String:
	var ids: Array[String] = []
	for ficha in unidades:
		ids.append(str(ficha.id))
	return ",".join(ids)


func _recusa_de_onda() -> StringName:
	var recusa := _recusa_de_momento()
	if recusa != Recusa.NENHUMA:
		return recusa
	if ondas.total() == 0:
		return Recusa.SEM_PROXIMA_ONDA
	return Recusa.NENHUMA


func _comecar_onda() -> void:
	ondas.iniciar_proxima(relogio.passo)
	registro.inicio_das_ondas.append(relogio.passo)
	_emitir(Evento.Tipo.ONDA_COMECOU, 0, -1, ondas.iniciadas)


## Começa a onda que venceu a espera e cria os inimigos devidos neste passo.
func _etapa_de_ondas() -> void:
	if ondas.total() == 0:
		return
	if ondas.ja_comecou() and ondas.passos_para_a_proxima(relogio.passo) == 0:
		_comecar_onda()
	for entrada in ondas.entradas_de(relogio.passo):
		criar_inimigo(entrada.ficha, entrada.rota, entrada.onda)
	entrada_encerrada = ondas.entrada_encerrada()


## Renda por tempo (GDD §4.2): conta em passos desde a primeira onda, por isso em 2x
## rende o dobro por segundo real e o mesmo por tempo de partida.
func _etapa_de_renda() -> void:
	if registro.inicio_das_ondas.is_empty():
		return
	var rodados := relogio.passo + 1 - registro.inicio_das_ondas[0]
	economia.renda_do_passo(rodados, fase.renda_de_comida_por_segundo, fase.renda_de_ouro_por_segundo)


## O bloqueado não anda (GDD §11).
func _mover_inimigos() -> void:
	for inimigo in inimigos:
		if inimigo.bloqueador != 0:
			continue
		inimigo.s += inimigo.ficha.velocidade * fase.velocidade_base * Relogio.DURACAO_DO_PASSO


func _mover_tropas() -> void:
	for tropa in tropas.mover(mapa, fase.velocidade_base):
		_emitir(Evento.Tipo.TROPA_CHEGOU, 0, -1, tropa.id)


## Quem tem vida zerada sai antes da chegada: morrer no passo em que chegaria não tira vida.
## Primeiro os inimigos, depois as unidades e, por fim, as tropas que ficaram vazias. É o único
## lugar que conta mortes, seja qual for a via que zerou a vida: pela fonte do último dano.
func _etapa_de_mortes() -> void:
	var mortos: Array[Inimigo] = []
	for inimigo in inimigos:
		if inimigo.vida <= 0.0:
			mortos.append(inimigo)
	for inimigo in mortos:
		inimigos.erase(inimigo)
		combate.soltar_bloqueador(tropas, inimigo)
		economia.receber_abate(inimigo.ficha.comida_por_abate, inimigo.ficha.ouro_por_abate)
		registro.contar_abate_por_fonte(inimigo.fonte_do_ultimo_dano)
		_emitir(Evento.Tipo.INIMIGO_MORREU, inimigo.id, inimigo.rota, maxi(0, inimigo.ficha.comida_por_abate))
	for unidade in tropas.retirar_mortas():
		combate.soltar_bloqueado(inimigos, unidade)
		economia.receber_retorno(Economia.parte_de(unidade.ficha.custo_comida, fase.retorno_por_unidade_morta))
		registro.contar_unidade_perdida(unidade.ficha.linha, unidade.linha_do_ultimo_dano)
		_emitir(Evento.Tipo.UNIDADE_MORREU, 0, -1, unidade.id)
	for tropa in tropas.retirar_vazias():
		_emitir(Evento.Tipo.TROPA_ELIMINADA, 0, -1, tropa.id)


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
func _conferir_fim_de_fase(passos_rodados: int) -> void:
	if vidas <= 0:
		_terminar(Estado.DERROTA, passos_rodados)
	elif entrada_encerrada and inimigos.is_empty():
		_terminar(Estado.VITORIA, passos_rodados)


func _terminar(final: Estado, passos_rodados: int) -> void:
	estado = final
	registro.resultado = final
	registro.vidas_no_fim = vidas
	registro.passos = passos_rodados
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
