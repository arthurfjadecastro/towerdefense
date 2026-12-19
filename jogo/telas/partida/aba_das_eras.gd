class_name AbaDasEras
extends VBoxContainer
## A aba Eras e Tecnologias do painel do castelo (#272, GDD §8): um bloco por era, lado a lado (a atual
## acesa; as já conquistadas e as seguintes apagadas, as seguintes com o que liberam), e o botão de
## evoluir, em dois toques: o primeiro mostra Confirmar, o segundo pede a evolução. Durante a obra o
## botão conta os segundos. Não conhece a partida: recebe as eras, o estado e a recusa do núcleo de quem
## a usa (`LigacaoDoCastelo`) e avisa por sinal.

## O jogador confirmou a evolução para a era seguinte.
signal evoluir

const TAMANHO_DO_TEXTO := 28
const ALTURA_DO_BLOCO := 176
const ALTURA_DO_BOTAO := 120
const SEPARACAO := 6
const MARGEM_DO_BLOCO := 8
const OPACIDADE_APAGADA := 0.5
const COR_DO_TEXTO := Color(0.97, 0.94, 0.9)
## A era atual: o dourado da aba em destaque, com a letra escura.
const COR_DA_ERA_ATUAL := Color(0.78, 0.6, 0.25)
const COR_DO_TEXTO_DA_ERA_ATUAL := Color(0.12, 0.1, 0.08)
const COR_DA_ERA := Color(0.2, 0.17, 0.14)
## Sem Ouro, como a carta sem Comida (GDD §5.1).
const COR_SEM_OURO := Color(0.42, 0.12, 0.1)
const TEXTO_DA_ATUAL := "Era atual"
const TEXTO_DA_CONQUISTADA := "Conquistada"
const TEXTO_EM_OBRA := "Em obra"
const TEXTO_DO_LIBERA := "Libera: %s"
const TEXTO_DO_EVOLUIR := "Evoluir para %s · %d de Ouro"
const TEXTO_DO_CONFIRMAR := "Confirmar: %s · %d de Ouro"
const TEXTO_DA_OBRA := "Construindo %s… %d s"
const TEXTO_DO_MAXIMO := "Todas as eras conquistadas"
const TEXTO_SEM_ERAS := "Sem eras nesta fase"
const MOTIVO_SEM_OURO := "Falta Ouro"
const MOTIVO_DA_PAUSA := "Em pausa"

var _blocos_das_eras: HBoxContainer
var _blocos: Array[Label] = []
var _estilos_dos_blocos: Array[StyleBoxFlat] = []
var _botao: Button
var _estilo_sem_ouro: StyleBox
var _dono: Node
var _confirmando := false
var _pode := false
## O que a aba mostra agora, para só refazer quando muda (vazio: nada mostrado ainda).
var _visto: Array = []
var _eras: Array[FichaEra] = []


## Cria os nós (`%Era1`, `%Era2`…, `%BotaoEvoluirEra`) com nomes únicos no `dono` (sem dono, na aba).
func montar(dono: Node) -> void:
	_dono = dono if dono != null else self
	name = "AbaDasEras"
	add_theme_constant_override("separation", SEPARACAO)
	_blocos_das_eras = HBoxContainer.new()
	_blocos_das_eras.name = "BlocosDasEras"
	_blocos_das_eras.add_theme_constant_override("separation", SEPARACAO)
	_blocos_das_eras.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_blocos_das_eras)
	_botao = PecasDePainel.botao("BotaoEvoluirEra", "", ALTURA_DO_BOTAO, TAMANHO_DO_TEXTO, self, _dono)
	_botao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_botao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_botao.pressed.connect(_ao_tocar)
	var vermelho: StyleBox = _botao.get_theme_stylebox("disabled", "Button").duplicate()
	if vermelho is StyleBoxFlat:
		vermelho.bg_color = COR_SEM_OURO
	_estilo_sem_ouro = vermelho


## Chamado a cada quadro por quem conhece a partida. `era` é a que vale (a partir de 1), `em_obra` a da
## obra (0 sem obra) e `segundos` o que falta dela; `recusa` é a que a evolução teria agora.
func mostrar(eras: Array[FichaEra], era: int, em_obra: int, segundos: int, recusa: StringName) -> void:
	if recusa != Recusa.NENHUMA:
		_confirmando = false
	var visto := [eras.size(), era, em_obra, segundos, recusa, _confirmando]
	if visto == _visto and eras == _eras:
		return
	_visto = visto
	_eras = eras
	_pode = recusa == Recusa.NENHUMA
	_montar_os_blocos(eras.size())
	for n in eras.size():
		_mostrar_o_bloco(n + 1, eras[n], era, em_obra)
	_mostrar_o_botao(eras, era, em_obra, segundos, recusa)


## O Confirmar volta ao primeiro toque (trocar de aba, fechar o painel).
func cancelar_confirmacao() -> void:
	if not _confirmando:
		return
	_confirmando = false
	_refazer()


## Só para os testes: o bloco da era `n` está aceso (a era atual).
func era_acesa(n: int) -> bool:
	return _estilos_dos_blocos[n - 1].bg_color == COR_DA_ERA_ATUAL


## Só para os testes: o fundo que o botão mostra agora.
func cor_de_fundo_do_botao() -> Color:
	var estilo := _botao.get_theme_stylebox("disabled" if _botao.disabled else "normal") as StyleBoxFlat
	return estilo.bg_color


func _ao_tocar() -> void:
	# `pressed.emit()` passa por cima de botão desligado: a regra é conferida aqui também.
	if not _pode:
		return
	if not _confirmando:
		_confirmando = true
		_refazer()
		return
	_confirmando = false
	_refazer()
	evoluir.emit()


## Mostra de novo o último estado recebido (o Confirmar mudou).
func _refazer() -> void:
	if _visto.is_empty():
		return
	var ultimo := _visto
	_visto = []
	mostrar(_eras, ultimo[1], ultimo[2], ultimo[3], ultimo[4])


func _montar_os_blocos(quantas: int) -> void:
	while _blocos.size() < quantas:
		var n := _blocos.size() + 1
		var bloco := PecasDePainel.rotulo("Era%d" % n, TAMANHO_DO_TEXTO, _blocos_das_eras, _dono)
		bloco.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bloco.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		bloco.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bloco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bloco.size_flags_vertical = Control.SIZE_EXPAND_FILL
		bloco.custom_minimum_size.y = ALTURA_DO_BLOCO
		var estilo := StyleBoxFlat.new()
		estilo.bg_color = COR_DA_ERA
		estilo.set_corner_radius_all(8)
		estilo.set_content_margin_all(MARGEM_DO_BLOCO)
		bloco.add_theme_stylebox_override("normal", estilo)
		_blocos.append(bloco)
		_estilos_dos_blocos.append(estilo)
	for i in _blocos.size():
		_blocos[i].visible = i < quantas


func _mostrar_o_bloco(n: int, ficha: FichaEra, era: int, em_obra: int) -> void:
	var situacao := TEXTO_DO_LIBERA % ficha.libera
	if n == era:
		situacao = TEXTO_DA_ATUAL
	elif n < era:
		situacao = TEXTO_DA_CONQUISTADA
	elif n == em_obra:
		situacao = TEXTO_EM_OBRA
	var bloco := _blocos[n - 1]
	PecasDePainel.atribuir(bloco, "%s\n%s" % [ficha.nome, situacao])
	var atual := n == era
	_estilos_dos_blocos[n - 1].bg_color = COR_DA_ERA_ATUAL if atual else COR_DA_ERA
	bloco.add_theme_color_override("font_color", COR_DO_TEXTO_DA_ERA_ATUAL if atual else COR_DO_TEXTO)
	bloco.modulate = Color.WHITE if atual or n == em_obra else Color(1, 1, 1, OPACIDADE_APAGADA)


func _mostrar_o_botao(eras: Array[FichaEra], era: int, em_obra: int, segundos: int, recusa: StringName) -> void:
	var texto := ""
	if eras.is_empty():
		texto = TEXTO_SEM_ERAS
	elif em_obra != 0:
		texto = TEXTO_DA_OBRA % [eras[em_obra - 1].nome, segundos]
	elif era >= eras.size():
		texto = TEXTO_DO_MAXIMO
	else:
		var proxima := eras[era]
		var modelo := TEXTO_DO_CONFIRMAR if _confirmando else TEXTO_DO_EVOLUIR
		texto = modelo % [proxima.nome, proxima.custo_ouro]
		if recusa == Recusa.SEM_OURO:
			texto += "\n" + MOTIVO_SEM_OURO
		elif recusa == Recusa.PAUSA:
			texto += "\n" + MOTIVO_DA_PAUSA
	PecasDePainel.atribuir(_botao, texto)
	_botao.disabled = not _pode
	if recusa == Recusa.SEM_OURO:
		_botao.add_theme_stylebox_override("disabled", _estilo_sem_ouro)
	else:
		_botao.remove_theme_stylebox_override("disabled")
