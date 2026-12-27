class_name SonsDaPartida
extends Node
## O som da batalha (pedido do John em 26/12/2026; escopo D15): a música de base, em volta, e por cima dela os efeitos,
## cada um disparado pelo que aconteceu na partida. Só lê a partida. Os arquivos saem de `arte/sons/gerar_sons.py`.
## Dezenas de unidades lutam juntas: cada efeito espera um intervalo para repetir e o combate tem poucas vozes; sem voz
## livre, o som se perde. Os avisos têm vozes só deles, uma para cada, e nunca se perdem. O que o jogador toca também
## responde com som (pedido do John em 27/12/2026): a tropa e o herói falam, o castelo e a torre soam.

## Um efeito começou a tocar.
signal tocou(nome: StringName)

## Carregados uma vez só, com o script, e não a cada partida: na web o Godot decodifica cada arquivo novo inteiro e não
## o solta, e a memória da aba cresceria a cada partida.
const MUSICA := preload("res://arte/sons/musica_da_batalha.ogg")
const ARQUIVOS := {
	"onda": preload("res://arte/sons/onda.wav"),
	"vida_perdida": preload("res://arte/sons/vida_perdida.wav"),
	"chefe": preload("res://arte/sons/chefe.wav"),
	"heroi_caiu": preload("res://arte/sons/heroi_caiu.wav"),
	"golpe_1": preload("res://arte/sons/golpe_1.wav"),
	"golpe_2": preload("res://arte/sons/golpe_2.wav"),
	"golpe_3": preload("res://arte/sons/golpe_3.wav"),
	"golpe_cavalaria": preload("res://arte/sons/golpe_cavalaria.wav"),
	"flecha": preload("res://arte/sons/flecha.wav"),
	"flecha_da_torre": preload("res://arte/sons/flecha_da_torre.wav"),
	"catapulta": preload("res://arte/sons/catapulta.wav"),
	"pedra": preload("res://arte/sons/pedra.wav"),
	"sim_senhor_1": preload("res://arte/sons/sim_senhor_1.wav"),
	"sim_senhor_2": preload("res://arte/sons/sim_senhor_2.wav"),
	"sim_senhor_3": preload("res://arte/sons/sim_senhor_3.wav"),
	"sim_senhor_heroi": preload("res://arte/sons/sim_senhor_heroi.wav"),
	"grito_1": preload("res://arte/sons/grito_1.wav"),
	"grito_2": preload("res://arte/sons/grito_2.wav"),
	"grito_heroi": preload("res://arte/sons/grito_heroi.wav"),
	"castelo": preload("res://arte/sons/castelo.wav"),
}
const VOLUME_DA_MUSICA := -15.0
const VOZES_DO_COMBATE := 6
const VOZES_DAS_CATAPULTAS := 5
const VOZES_DOS_AVISOS := 4
const VOZES_DOS_TOQUES := 2
## O que toca onde. A catapulta e as pedras, que duram mais, não tiram a vez das espadas e flechas. A fala e o grito têm
## uma voz cada: o novo cala o anterior. O grito também cala a fala, e a fala nunca corta um grito.
enum Grupo { COMBATE, CATAPULTA, AVISO, TOQUE, FALA, GRITO }

## A altura do som de combate muda um pouco a cada vez, para não soar repetido.
const VARIACAO_DA_ALTURA := 0.07
## Por efeito: os arquivos (um sorteado por vez), o volume em dB e os ms até poder repetir. O aviso espera mais do que
## dura: assim cada um dos quatro ocupa no máximo uma voz, e nunca corta outro.
const EFEITOS := {
	&"onda": {"arquivos": ["onda"], "volume": -6.0, "intervalo": 1500, "grupo": Grupo.AVISO},
	&"vida_perdida": {"arquivos": ["vida_perdida"], "volume": -5.0, "intervalo": 1200, "grupo": Grupo.AVISO},
	&"chefe": {"arquivos": ["chefe"], "volume": -3.0, "intervalo": 2500, "grupo": Grupo.AVISO},
	&"heroi_caiu": {"arquivos": ["heroi_caiu"], "volume": -6.0, "intervalo": 2000, "grupo": Grupo.AVISO},
	&"golpe": {"arquivos": ["golpe_1", "golpe_2", "golpe_3"], "volume": -17.0, "intervalo": 170, "grupo": Grupo.COMBATE},
	&"golpe_da_cavalaria": {"arquivos": ["golpe_cavalaria"], "volume": -15.0, "intervalo": 280, "grupo": Grupo.COMBATE},
	&"flecha": {"arquivos": ["flecha"], "volume": -19.0, "intervalo": 200, "grupo": Grupo.COMBATE},
	&"flecha_da_torre": {"arquivos": ["flecha_da_torre"], "volume": -18.0, "intervalo": 260, "grupo": Grupo.COMBATE},
	&"catapulta": {"arquivos": ["catapulta"], "volume": -8.0, "intervalo": 300, "grupo": Grupo.CATAPULTA},
	&"pedra": {"arquivos": ["pedra"], "volume": -8.0, "intervalo": 300, "grupo": Grupo.CATAPULTA},
	&"sim_senhor": {"arquivos": ["sim_senhor_1", "sim_senhor_2", "sim_senhor_3"], "volume": -6.0, "intervalo": 250, "grupo": Grupo.FALA},
	&"sim_senhor_do_heroi": {"arquivos": ["sim_senhor_heroi"], "volume": -5.0, "intervalo": 250, "grupo": Grupo.FALA},
	&"grito": {"arquivos": ["grito_1", "grito_2"], "volume": -5.0, "intervalo": 250, "grupo": Grupo.GRITO},
	&"grito_do_heroi": {"arquivos": ["grito_heroi"], "volume": -5.0, "intervalo": 250, "grupo": Grupo.GRITO},
	&"castelo": {"arquivos": ["castelo"], "volume": -8.0, "intervalo": 150, "grupo": Grupo.TOQUE},
	&"torre": {"arquivos": ["castelo"], "volume": -8.0, "intervalo": 150, "grupo": Grupo.TOQUE},
}

var musica: AudioStreamPlayer

var _guarda: GuardaDoSom
## A música já começou e não foi desligada. Não serve o `playing`: ele é falso com a música pausada pelo menu.
var _musica_comecou := false
## O menu está aberto. Guardado aqui porque a música parada não lembra que estava pausada, e na web ligar e pausar em
## seguida não pausa: a música só começa com o menu fechado.
var _no_menu := false
## Por `Grupo`: as vozes dele.
var _vozes := {}
var _livre_em := {}
var _sorteio := RandomNumberGenerator.new()
## O que já foi ouvido: os lançamentos contados e o dano corpo a corpo somado.
var _flechas := 0
var _flechas_da_torre := 0
var _pedras_lancadas := 0
var _pedras_caidas := 0
var _dano_a_pe := 0.0
var _dano_da_cavalaria := 0.0


func montar(guarda: GuardaDoSom) -> void:
	_guarda = guarda
	musica = AudioStreamPlayer.new()
	musica.name = "Musica"
	musica.stream = MUSICA
	# O arquivo já toca em volta; na web ele pode acabar, e então recomeça aqui.
	musica.finished.connect(musica.play)
	musica.volume_db = VOLUME_DA_MUSICA
	add_child(musica)
	_criar_vozes(Grupo.COMBATE, VOZES_DO_COMBATE)
	_criar_vozes(Grupo.AVISO, VOZES_DOS_AVISOS)
	_criar_vozes(Grupo.TOQUE, VOZES_DOS_TOQUES)
	_criar_vozes(Grupo.CATAPULTA, VOZES_DAS_CATAPULTAS)
	_criar_vozes(Grupo.FALA, 1)
	_criar_vozes(Grupo.GRITO, 1)
	aplicar_a_guarda()


## Os botões do menu mudaram a guarda: a música para na hora e, ligada, começa quando o menu fecha; efeito desligado cala na hora.
func aplicar_a_guarda() -> void:
	if not _guarda.musica:
		musica.stop()
		_musica_comecou = false
	elif not _musica_comecou and not _no_menu:
		musica.play()
		_musica_comecou = true
	if not _guarda.efeitos:
		_calar_os_efeitos()


## O menu abriu. Na hora, sem esperar o quadro: com a aba do navegador escondida não há quadros, e a música seguiria.
func pausar_a_musica() -> void:
	_no_menu = true
	musica.stream_paused = true


## Chamar a cada quadro com os eventos novos da partida. `agora` em ms do relógio de parede: o intervalo entre
## repetições é o que se ouve, igual em 1x e 2x.
func receber(eventos: Array[Evento], partida: Partida, agora: int) -> void:
	var no_menu := partida.relogio.pausa == Relogio.Pausa.MENU
	if _no_menu != no_menu:
		_no_menu = no_menu
		musica.stream_paused = no_menu
		aplicar_a_guarda()
	for evento in eventos:
		match evento.tipo:
			Evento.Tipo.ONDA_COMECOU:
				tocar(&"onda", agora)
			Evento.Tipo.INIMIGO_CHEGOU:
				if evento.valor > 0:
					tocar(&"vida_perdida", agora)
			Evento.Tipo.HEROI_CAIU:
				tocar(&"heroi_caiu", agora)
			Evento.Tipo.INIMIGO_ENTROU:
				if _e_o_chefe(partida, evento.inimigo):
					tocar(&"chefe", agora)
	_ouvir_os_golpes(partida.registro, agora)
	_ouvir_as_flechas(partida.projeteis.lancados, agora)
	_ouvir_as_pedras(partida.pedras, agora)


## Toca o efeito, se ele está ligado, já pode repetir e há voz livre.
func tocar(nome: StringName, agora: int) -> void:
	if not _guarda.efeitos or agora < _livre_em.get(nome, 0):
		return
	var efeito: Dictionary = EFEITOS[nome]
	var voz := _voz_para(efeito["grupo"])
	if voz == null:
		return
	_livre_em[nome] = agora + int(efeito["intervalo"])
	var arquivos: Array = efeito["arquivos"]
	voz.stream = ARQUIVOS[arquivos[_sorteio.randi() % arquivos.size()]]
	voz.volume_db = efeito["volume"]
	voz.pitch_scale = (1.0 + _sorteio.randf_range(-VARIACAO_DA_ALTURA, VARIACAO_DA_ALTURA)
			if efeito["grupo"] in [Grupo.COMBATE, Grupo.CATAPULTA] else 1.0)
	if efeito["grupo"] == Grupo.GRITO:
		_vozes[Grupo.FALA][0].stop()
	voz.play()
	tocou.emit(nome)


## O jogador escolheu uma tropa ou o herói.
func responder_a_escolha(tropa: Tropa) -> void:
	tocar(&"sim_senhor_do_heroi" if tropa.e_heroi() else &"sim_senhor", Time.get_ticks_msec())


## O jogador mandou a tropa ou o herói atacar.
func responder_ao_ataque(tropa: Tropa) -> void:
	tocar(&"grito_do_heroi" if tropa.e_heroi() else &"grito", Time.get_ticks_msec())


func responder_ao_castelo() -> void:
	tocar(&"castelo", Time.get_ticks_msec())


func responder_a_torre() -> void:
	tocar(&"torre", Time.get_ticks_msec())


## A partida acabou: a música para; o último aviso termina de soar.
func encerrar() -> void:
	musica.stop()


func _ouvir_os_golpes(registro: Registro, agora: int) -> void:
	var a_pe := registro.dano_por_fonte[Fonte.Tipo.INFANTARIA] + registro.dano_do_heroi
	if a_pe > _dano_a_pe:
		tocar(&"golpe", agora)
	_dano_a_pe = a_pe
	var da_cavalaria := registro.dano_por_fonte[Fonte.Tipo.CAVALARIA]
	if da_cavalaria > _dano_da_cavalaria:
		tocar(&"golpe_da_cavalaria", agora)
	_dano_da_cavalaria = da_cavalaria


## As do inimigo (sem fonte) soam como as nossas.
func _ouvir_as_flechas(lancados: Array[int], agora: int) -> void:
	var de_arqueiro := lancados[Fonte.Tipo.ARQUEIRO] + lancados[Fonte.Tipo.NENHUMA]
	if de_arqueiro > _flechas:
		tocar(&"flecha", agora)
	_flechas = de_arqueiro
	if lancados[Fonte.Tipo.TORRE] > _flechas_da_torre:
		tocar(&"flecha_da_torre", agora)
	_flechas_da_torre = lancados[Fonte.Tipo.TORRE]


func _ouvir_as_pedras(pedras: Pedras, agora: int) -> void:
	if pedras.lancadas > _pedras_lancadas:
		tocar(&"catapulta", agora)
	_pedras_lancadas = pedras.lancadas
	var caidas := pedras.lancadas - pedras.em_voo.size()
	if caidas > _pedras_caidas:
		tocar(&"pedra", agora)
	_pedras_caidas = caidas


func _e_o_chefe(partida: Partida, id: int) -> bool:
	for inimigo in partida.inimigos:
		if inimigo.id == id:
			return inimigo.ficha.chefe
	return false


## A voz livre do grupo, ou nenhuma. A da fala e a do grito servem sempre.
func _voz_para(grupo: Grupo) -> AudioStreamPlayer:
	for voz: AudioStreamPlayer in _vozes[grupo]:
		if not voz.playing or grupo in [Grupo.FALA, Grupo.GRITO]:
			return voz
	return null


func _criar_vozes(grupo: Grupo, quantas: int) -> void:
	var vozes: Array[AudioStreamPlayer] = []
	for _i in quantas:
		var voz := AudioStreamPlayer.new()
		add_child(voz)
		vozes.append(voz)
	_vozes[grupo] = vozes


func _calar_os_efeitos() -> void:
	for vozes: Array in _vozes.values():
		for voz: AudioStreamPlayer in vozes:
			voz.stop()
