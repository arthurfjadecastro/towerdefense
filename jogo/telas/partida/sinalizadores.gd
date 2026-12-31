class_name Sinalizadores
extends Control
## Os sinalizadores da próxima onda (GDD §4.1): um `ChamadorDaOnda` por rota que ela usa, sobre o início
## da rota. Só existem antes da primeira onda e nos últimos 15 s da espera (decisão #67); quem
## diz é o núcleo. Não manda comando: avisa à tela quando um toque fecha um toque duplo.
##
## O da rota do ataque pesado também fica vermelho e pulsa (pedido do John em 27/12/2026).
## Na onda do chefe (#279) todos ficam vermelhos e pulsam devagar; o da rota do chefe mostra o rosto dele. As
## rotas não têm letra (pedido do John em 26/12/2026).

signal tocado(rota: int, agora_ms: int)

## O pulso: o botão cresce até `1 + PULSO` e volta, uma vez a cada `PERIODO_DO_PULSO` segundos.
const PULSO := 0.08
const PERIODO_DO_PULSO := 1.2

var toque := ToqueDuplo.new()

var _partida: Partida
var _vista: VistaDoMapa
var _area_do_mapa: Callable
var _folhas: FolhasDasUnidades
## Quantas ondas tinham começado quando os botões foram feitos pela última vez (-1: nunca).
var _iniciadas_vistas := -1
## Verdadeiro enquanto os botões existem (o núcleo mostra o sinalizador e a partida está em curso).
var a_vista := false
## Quantas vezes os textos dos botões foram refeitos (só quando os segundos mudam; os testes conferem).
var textos_refeitos := 0

## Os segundos que o texto de baixo mostra (-1: `Iniciar`; -2: nada mostrado ainda).
var _segundos_mostrados := -2
## Os botões de agora são da onda do chefe (#279).
var de_chefe := false
var _tempo_do_pulso := 0.0


## `area_do_mapa` devolve o `Rect2` onde os botões podem ficar.
func montar(partida: Partida, vista: VistaDoMapa, area_do_mapa: Callable, folhas: FolhasDasUnidades) -> void:
	_partida = partida
	_vista = vista
	_area_do_mapa = area_do_mapa
	_folhas = folhas


## Refaz os botões quando a próxima onda muda ou o sinalizador entra ou sai de vista (e esquece o
## toque pendente, que era no botão antigo); no mais, só muda o texto que mudou. Fora da janela,
## com a partida encerrada ou sem próxima onda, nada sobra.
## Devolve verdadeiro quando a próxima onda mudou (o resumo dela precisa ser refeito).
func atualizar() -> bool:
	var ondas := _partida.ondas
	var visivel := _partida.em_curso() and ondas.ha_proxima() and ondas.sinalizador_a_vista(_partida.relogio.passo)
	var onda_mudou := ondas.iniciadas != _iniciadas_vistas
	if onda_mudou or visivel != a_vista:
		_iniciadas_vistas = ondas.iniciadas
		a_vista = visivel
		toque.reiniciar()
		_refazer(ondas.proxima() if visivel else null)
	if visivel:
		_atualizar_textos()
	return onda_mudou


## Centrado no início da rota, puxado para dentro da área do mapa se sair dela.
func posicionar() -> void:
	var area: Rect2 = _area_do_mapa.call()
	for botao: ChamadorDaOnda in get_children():
		var inicio := _vista.na_tela(_partida.mapa.rotas[botao.rota].inicio())
		var canto := inicio - botao.size / 2.0
		canto.x = clampf(canto.x, area.position.x, maxf(area.position.x, area.end.x - botao.size.x))
		canto.y = clampf(canto.y, area.position.y, maxf(area.position.y, area.end.y - botao.size.y))
		botao.position = canto


func _process(delta: float) -> void:
	pulsar(delta)


## O pulso dos botões em alerta, juntos, crescendo a partir do meio.
func pulsar(delta: float) -> void:
	_tempo_do_pulso = fmod(_tempo_do_pulso + delta, PERIODO_DO_PULSO)
	var escala := 1.0 + PULSO * (0.5 - 0.5 * cos(TAU * _tempo_do_pulso / PERIODO_DO_PULSO))
	for botao: ChamadorDaOnda in get_children():
		if not botao.em_alerta:
			continue
		botao.pivot_offset = botao.size / 2.0
		botao.scale = Vector2(escala, escala)


func _refazer(proxima: FichaOnda) -> void:
	for filho in get_children():
		remove_child(filho)
		filho.queue_free()
	de_chefe = proxima != null and proxima.chefe() != null
	_tempo_do_pulso = 0.0
	for da_rota in ResumoDaOnda.por_rota(proxima):
		var rota: int = da_rota["rota"]
		var botao := ChamadorDaOnda.criar(rota, ResumoDaOnda.principal(da_rota["itens"]), _folhas,
				de_chefe or rota == proxima.rota_pesada)
		botao.pressed.connect(func() -> void: tocado.emit(rota, Time.get_ticks_msec()))
		add_child(botao)
	_segundos_mostrados = -2
	_atualizar_textos()
	for botao: ChamadorDaOnda in get_children():
		botao.size = botao.get_combined_minimum_size()
	posicionar()


## `Iniciar` antes da primeira onda, com o anel cheio, ou os segundos que faltam e o anel que se esvazia.
func _atualizar_textos() -> void:
	var passos := _partida.ondas.passos_para_a_proxima(_partida.relogio.passo)
	var janela := float(_partida.ondas.passos_da_janela())
	for botao: ChamadorDaOnda in get_children():
		botao.encher(1.0 if passos < 0 else passos / maxf(janela, 1.0))
	var segundos := -1 if passos < 0 else ceili(float(passos) / Relogio.PASSOS_POR_SEGUNDO)
	if segundos == _segundos_mostrados:
		return
	_segundos_mostrados = segundos
	textos_refeitos += 1
	for botao: ChamadorDaOnda in get_children():
		botao.mostrar_a_legenda("Iniciar" if segundos < 0 else "%d s" % segundos)
