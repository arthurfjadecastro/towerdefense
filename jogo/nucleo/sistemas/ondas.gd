class_name Ondas
extends RefCounted
## As ondas de uma fase (GDD §3, item 3, §3.1 e §12). Guarda quais já começaram, a contagem
## da espera e a fila de entradas marcadas por passo; começa a onda chamada, antecipada ou que
## venceu a espera. Tempo sempre em passos.

## Quantas ondas já começaram.
var iniciadas := 0

var _fase: FichaFase
var _fichas: Array[FichaOnda]
var _inicio_da_ultima := 0
var _inicio_da_primeira := -1
## As entradas marcadas, sempre na ordem de entrada (`EntradaDeOnda.vem_antes_de`): as devidas num
## passo são as do começo da fila.
var _fila: Array[EntradaDeOnda] = []
## A onda do chefe com avulsos (`AvulsosDaOnda`), enquanto eles o acompanham; 0: nenhuma. E a volta em que estão, se o chefe
## já foi visto em campo e o que é preciso para repetir os avulsos.
var _onda_dos_avulsos := 0
var _volta_dos_avulsos := 0
var _chefe_entrou := false
var _inicio_dos_avulsos := 0
var _blocos_dos_avulsos: Array[BlocoDaOnda] = []
var _economia: Economia
var _registro: Registro
var _eventos: Eventos


## As ondas e a espera entre elas vêm da fase.
func _init(fase: FichaFase, economia: Economia, registro: Registro, eventos: Eventos) -> void:
	_fase = fase
	_fichas = fase.ondas
	_economia = economia
	_registro = registro
	_eventos = eventos


func total() -> int:
	return _fichas.size()


func ja_comecou() -> bool:
	return iniciadas > 0


func ha_proxima() -> bool:
	return iniciadas < _fichas.size()


## A próxima onda a começar, ou nulo.
func proxima() -> FichaOnda:
	if not ha_proxima():
		return null
	return _fichas[iniciadas]


## Passo em que a primeira onda começou; -1 antes dela.
func inicio_da_primeira() -> int:
	return _inicio_da_primeira


## Passos entre o começo da onda atual e o da próxima (`FichaFase.duracao_da_onda`).
func passos_da_espera() -> int:
	var atual: FichaOnda = _fichas[iniciadas - 1] if ja_comecou() else null
	return Relogio.passos_de(_fase.duracao_da_onda(atual))


## A janela de antecipação em passos. Nunca passa da espera [C]: com janela maior, fica sempre aberta e o
## extra é máximo no começo da espera.
func passos_da_janela() -> int:
	return mini(Relogio.passos_de(_fase.janela_de_antecipacao), passos_da_espera())


## Passos até a próxima onda começar sozinha. -1 antes da primeira (que só começa por
## comando) e quando não há próxima.
func passos_para_a_proxima(passo: int) -> int:
	if not ja_comecou() or not ha_proxima():
		return -1
	return maxi(0, _inicio_da_ultima + passos_da_espera() - passo)


## Começa a próxima onda neste passo e marca as entradas dela: em blocos (`BlocosDaOnda`), com os
## blocos de cada rota em intervalos iguais ao longo da duração da onda, também na última e
## na antecipada (#207). Um bloco pode misturar grupos da rota; cada entrada leva a velocidade do
## bloco, a do mais lento dele (decisão #240, opção C). O bloco é um pelotão em falange (pedido do
## John em 18/12/2026): em fileiras de `unidades_por_fileira`, a frente corpo a corpo, os arqueiros
## atrás e o chefe por último (`_lugares`); a primeira fileira entra no começo do bloco e cada uma das
## outras quando a da frente andou `espaco_entre_unidades`, na velocidade do bloco.
func iniciar_proxima(passo: int) -> void:
	if not ha_proxima():
		return
	var numero := iniciadas + 1
	var onda := _fichas[iniciadas]
	var blocos := BlocosDaOnda.calcular(onda, _fase.tamanho_do_bloco_da(onda), _fase.duracao_da_onda(onda))
	for b in blocos.size():
		var bloco := blocos[b]
		var do_bloco: Array[EntradaDeOnda] = []
		for parte in bloco.partes:
			for k in range(parte.primeiro_k, parte.primeiro_k + parte.quantidade):
				var entrada := EntradaDeOnda.new()
				entrada.onda = numero
				entrada.bloco = b
				entrada.grupo = parte.grupo
				entrada.k = k
				entrada.ficha = onda.grupos[parte.grupo].inimigo
				entrada.rota = bloco.rota
				entrada.velocidade_de_marcha = bloco.velocidade
				do_bloco.append(entrada)
		var segundos_por_fileira := _fase.espaco_entre_unidades / maxf(0.001, bloco.velocidade * _fase.velocidade_base)
		var por_fileira := maxi(1, _fase.unidades_por_fileira)
		var ordem := _lugares(do_bloco)
		for lugar in ordem.size():
			var entrada := do_bloco[ordem[lugar]]
			entrada.lugar = lugar
			@warning_ignore("integer_division")
			var fileira := lugar / por_fileira
			entrada.passo = passo + Relogio.passos_de(bloco.instante + fileira * segundos_por_fileira)
			_fila.append(entrada)
	_marcar_avulsos(onda, numero, blocos, passo)
	_ordenar_a_fila()
	iniciadas = numero
	_inicio_da_ultima = passo
	if numero == 1:
		_inicio_da_primeira = passo
	_registro.registrar_inicio_de_onda(passo)
	_eventos.emitir(Evento.Tipo.ONDA_COMECOU, 0, -1, numero)


func _ordenar_a_fila() -> void:
	_fila.sort_custom(func(a: EntradaDeOnda, b: EntradaDeOnda) -> bool: return a.vem_antes_de(b))


func _marcar_avulsos(onda: FichaOnda, numero: int, blocos: Array[BlocoDaOnda], passo: int) -> void:
	if _fase.primeira_onda_com_avulsos <= 0 or numero < _fase.primeira_onda_com_avulsos:
		return
	_fila.append_array(AvulsosDaOnda.calcular(onda, numero, blocos, _fase.duracao_da_onda(onda), passo))
	if onda.chefe() != null:
		_onda_dos_avulsos = numero
		_volta_dos_avulsos = 0
		_chefe_entrou = false
		_inicio_dos_avulsos = passo
		_blocos_dos_avulsos = blocos


## Os avulsos da onda do chefe ainda o acompanham: `cuidar_dos_avulsos` precisa rodar a cada passo.
func avulsos_seguem_o_chefe() -> bool:
	return _onda_dos_avulsos > 0


## Enquanto o chefe vive, os avulsos da onda dele se repetem a cada duração da onda, para as rotas ainda pedirem defesa
## (pedido do John, 30/12/2026). Quando ele cai, os que faltavam entrar não vêm mais.
func cuidar_dos_avulsos(passo: int, ha_chefe: bool) -> void:
	if not avulsos_seguem_o_chefe():
		return
	if ha_chefe:
		_chefe_entrou = true
	elif _chefe_entrou:
		var numero := _onda_dos_avulsos
		_fila = _fila.filter(func(e: EntradaDeOnda) -> bool: return not (e.avulso and e.onda == numero))
		_onda_dos_avulsos = 0
		return
	var onda := _fichas[_onda_dos_avulsos - 1]
	var duracao := _fase.duracao_da_onda(onda)
	var inicio_da_proxima := _inicio_dos_avulsos + Relogio.passos_de(duracao) * (_volta_dos_avulsos + 1)
	if _chefe_entrou and passo >= inicio_da_proxima:
		_volta_dos_avulsos += 1
		_fila.append_array(AvulsosDaOnda.calcular(onda, _onda_dos_avulsos, _blocos_dos_avulsos, duracao, inicio_da_proxima, _volta_dos_avulsos))
		_ordenar_a_fila()


## A primeira onda só começa por comando (GDD §3, item 3). Devolve uma `Recusa`.
func chamar_primeira(passo: int) -> StringName:
	var recusa := recusa_de_chamar_primeira()
	if recusa != Recusa.NENHUMA:
		return recusa
	iniciar_proxima(passo)
	return Recusa.NENHUMA


## Só se chama a primeira onda numa fase com ondas, uma vez.
func recusa_de_chamar_primeira() -> StringName:
	if total() == 0:
		return Recusa.SEM_PROXIMA_ONDA
	if ja_comecou():
		return Recusa.ONDA_JA_CHAMADA
	return Recusa.NENHUMA


## Começa a onda que venceu a espera e devolve as entradas devidas neste passo.
func entradas_do_passo(passo: int) -> Array[EntradaDeOnda]:
	if ja_comecou() and passos_para_a_proxima(passo) == 0:
		iniciar_proxima(passo)
	return entradas_de(passo)


## Antes da primeira onda (se a fase tem ondas) e, depois, enquanto falta no máximo a janela
## para a próxima começar: é quando o jogador vê e aciona o sinalizador (decisão #67).
func sinalizador_a_vista(passo: int) -> bool:
	if total() == 0:
		return false
	if not ja_comecou():
		return true
	return _na_janela(passo)


## Só se antecipa uma onda depois da primeira, enquanto houver próxima e dentro da janela.
func recusa_de_antecipar(passo: int) -> StringName:
	if total() == 0 or not ja_comecou() or not ha_proxima():
		return Recusa.SEM_PROXIMA_ONDA
	if not _na_janela(passo):
		return Recusa.FORA_DA_JANELA
	return Recusa.NENHUMA


## O que antecipar pagaria neste passo; zeros quando seria recusado.
func premio_de_antecipar(passo: int) -> Premio:
	if recusa_de_antecipar(passo) != Recusa.NENHUMA:
		return Premio.new()
	return Premio.de_antecipar(_fase, proxima(), passos_para_a_proxima(passo), passos_da_janela())


## Janela 0 nunca abre: a onda começa no passo em que a contagem zera, sem nada a antecipar.
func _na_janela(passo: int) -> bool:
	var janela := passos_da_janela()
	return janela > 0 and ja_comecou() and ha_proxima() and passos_para_a_proxima(passo) <= janela


## Começa já a próxima onda, somando com as que estão em campo (GDD §3.1), e paga o prêmio.
## Devolve uma `Recusa`.
func antecipar(passo: int, por_toque_duplo: bool) -> StringName:
	var recusa := recusa_de_antecipar(passo)
	if recusa != Recusa.NENHUMA:
		return recusa
	var pulados := passos_para_a_proxima(passo)
	# Com zero passos pulados a onda começaria agora de qualquer jeito: nada foi antecipado.
	if pulados > 0:
		_economia.receber_antecipacao(premio_de_antecipar(passo))
		_registro.registrar_antecipacao(pulados, por_toque_duplo)
		_eventos.emitir(Evento.Tipo.ONDA_ANTECIPADA, 0, -1, pulados)
	iniciar_proxima(passo)
	return Recusa.NENHUMA


## Tira da fila e devolve as entradas devidas até este passo, na ordem: passo, onda, bloco, grupo, k. Roda
## em todo passo; quase sempre a primeira da fila ainda não é devida e nada muda.
func entradas_de(passo: int) -> Array[EntradaDeOnda]:
	var devidas: Array[EntradaDeOnda] = []
	var quantas := 0
	while quantas < _fila.size() and _fila[quantas].passo <= passo:
		devidas.append(_fila[quantas])
		quantas += 1
	if quantas > 0:
		_fila = _fila.slice(quantas)
	return devidas


## Todas as ondas começaram e já entrou o último inimigo. Com zero ondas é verdadeiro desde o
## começo; por isso a `Partida` não usa isto numa fase sem ondas, em que quem alimenta a partida
## (a tela no modo de carga, um teste) diz quando a entrada acabou.
func entrada_encerrada() -> bool:
	return not ha_proxima() and _fila.is_empty()


## A ordem das entradas no pelotão: a frente corpo a corpo, depois os arqueiros (a distância) e o
## chefe por último; no mesmo posto, a ordem da mistura do bloco. Devolve os índices em `entradas`.
static func _lugares(entradas: Array[EntradaDeOnda]) -> Array[int]:
	var ordem: Array[int] = []
	for posto in 3:
		for i in entradas.size():
			if _posto(entradas[i].ficha) == posto:
				ordem.append(i)
	return ordem


static func _posto(ficha: FichaUnidade) -> int:
	if ficha.chefe:
		return 2
	return 1 if ficha.a_distancia else 0
