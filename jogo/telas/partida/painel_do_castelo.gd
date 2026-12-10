class_name PainelDoCastelo
extends PanelContainer
## O painel de treinar tropas (GDD §5.1 e §13): cartas, montagem, Repetir, presets e a ação
## de definir a bandeira. Guarda a `Composicao` que o jogador monta e não conhece a partida:
## recebe o saldo, os presets e a última tropa de quem o usa e avisa o que o jogador quer por sinais.
## Só o Confirmar compra: Repetir e os presets carregam a montagem (#203). A montagem só some quando
## a tela manda (`limpar_montagem`), depois que a partida aceitou a compra.
## Todo botão e carta tem altura fixa, para o painel não mudar de tamanho enquanto se joga.

## `preset` é o índice do preset que ficou intacto na montagem, ou -1; `repetida` diz se a montagem
## é a última tropa que Repetir carregou, sem mudança. Os dois falsos: montagem.
signal confirmar(unidades: Array[FichaUnidade], preset: int, repetida: bool)
## O jogador tocou em Repetir: quem conhece a última tropa a entrega em `carregar_a_ultima`.
signal repetir
signal salvar_preset(indice: int, unidades: Array[FichaUnidade])
signal pedir_bandeira
signal fechar

const TAMANHO_DO_TITULO := 32
const TAMANHO_DO_TEXTO := 26
const TAMANHO_DO_NOME_DA_CARTA := 32
const TAMANHO_DO_DETALHE_DA_CARTA := 28
## A linha dos atributos é a mais larga: com 26 cabe na carta de 325 px, com 28 quebraria em duas.
const TAMANHO_DOS_ATRIBUTOS_DA_CARTA := 26
const TAMANHO_DO_BOTAO := 28
## A segunda linha do Confirmar (destino ou motivo) é menor que a primeira, mas nunca abaixo de 26.
const TAMANHO_DO_DESTINO_DO_CONFIRMAR := 26
const MARGEM_DO_TEXTO_DO_CONFIRMAR := 8
## O Confirmar é o botão que mais pede texto: leva mais da faixa de ações que Limpar e Repetir (peso 1).
const PESO_DO_CONFIRMAR := 2.5
const MOTIVO_DO_MINIMO := "Mínimo de %d unidades"
const MOTIVO_DO_SALDO := "Falta Comida"
const ALTURA_DO_BOTAO := 120
const ALTURA_DA_CARTA := 176
const ALTURA_DO_PRESET := 150
const LARGURA_DO_BOTAO_DO_TOPO := 190
const MARGEM := 6
const SEPARACAO := 6
const FUNDO_ALFA := 0.9
const PRESETS_NA_TELA := 3
const AJUDA_DO_PRESET := "Monte e toque em Salvar preset"
## GDD §5.1: a carta sem saldo fica vermelha; a carta de uma tropa cheia fica só desligada, no tom
## normal apagado (cheia não é falta de saldo).
const COR_DA_CARTA_SEM_SALDO := Color(0.42, 0.12, 0.1)
const ESCURECER_A_CARTA_CHEIA := 0.35
const OPACIDADE_DA_CARTA_CHEIA := 0.6
## Uma linha curta com a função da unidade (GDD §5.5 e §13); texto da tela, não da ficha.
const FUNCAO_DA_LINHA := {
	FichaUnidade.Linha.INFANTARIA: "Linha de frente",
	FichaUnidade.Linha.ARQUEIRO: "Dano à distância",
	FichaUnidade.Linha.CAVALARIA: "Reação rápida",
}
const COR_DO_TEXTO_DA_CARTA := Color(0.97, 0.94, 0.9)
const COR_DO_MODO_SALVAR := Color(0.6, 1, 0.65)

var _cartas: Array[FichaUnidade] = []
var _botoes_das_cartas: Array[Button] = []
## Por carta: por que mais uma unidade não entra (vazio se entra) e os dois estilos de carta desligada.
var _motivos_das_cartas: Array[StringName] = []
var _estilos_sem_saldo: Array[StyleBox] = []
var _estilos_cheios: Array[StyleBox] = []
var _composicao := Composicao.new()
var _saldo := 0
var _tem_ultima := false
var _custo_da_ultima := 0
var _destino := ""
var _pode_repetir_agora := false
var _preset_intacto := -1
## A montagem é a última tropa que Repetir carregou, sem mudança.
var _repetida_intacta := false
var _modo_salvar := false
var _nomes_dos_presets := PackedStringArray()
var _composicoes_dos_presets: Array = []
## Um bool por preset, vindo pronto de quem usa o painel; vazio quer dizer nenhum vazio.
var _presets_vazios: Array = []
var _botoes_dos_presets: Array[Button] = []
var _texto_da_montagem: Label
var _botao_limpar: Button
var _botao_repetir: Button
var _botao_confirmar: Button
var _acao_do_confirmar: Label
var _destino_do_confirmar: Label
## Texto que toma o lugar da montagem até a próxima ação no painel (a tropa que espera no portão).
var _aviso := ""
var _botao_salvar: Button
## Só refaz os textos e os estados quando algo que eles mostram mudou.
var _sujo := true


## Cria os nós, com uma carta por ficha, na ordem. Os nomes únicos (`%Carta0`, `%BotaoConfirmar`
## etc.) valem no dono (a tela) ou, sem dono, no próprio painel. Chamar já dentro da árvore.
func montar(cartas: Array[FichaUnidade], dono: Node = null) -> void:
	_cartas = cartas
	var raiz := dono if dono != null else self
	name = "PainelDoCastelo"
	unique_name_in_owner = true
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	visibility_changed.connect(_ao_mudar_a_visibilidade)
	# A margem de dentro é a do MarginContainer.
	PecasDePainel.fundo_translucido(self, FUNDO_ALFA, true)
	var margem := PecasDePainel.margem(MARGEM, self)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", SEPARACAO)
	margem.add_child(coluna)

	# Título, montagem, Bandeira e Fechar na mesma faixa.
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", SEPARACAO)
	coluna.add_child(topo)
	var resumo := VBoxContainer.new()
	resumo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resumo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	resumo.add_theme_constant_override("separation", 0)
	topo.add_child(resumo)
	var titulo := Label.new()
	titulo.text = "Castelo"
	titulo.add_theme_font_size_override("font_size", TAMANHO_DO_TITULO)
	resumo.add_child(titulo)
	_texto_da_montagem = Label.new()
	_texto_da_montagem.name = "TextoDaMontagem"
	_texto_da_montagem.unique_name_in_owner = true
	_texto_da_montagem.clip_text = true
	_texto_da_montagem.add_theme_font_size_override("font_size", TAMANHO_DO_TEXTO)
	resumo.add_child(_texto_da_montagem)
	_texto_da_montagem.owner = raiz
	var botao_bandeira := _botao("BotaoBandeiraDoPainel", "Bandeira", topo, raiz)
	botao_bandeira.size_flags_horizontal = Control.SIZE_SHRINK_END
	botao_bandeira.custom_minimum_size.x = LARGURA_DO_BOTAO_DO_TOPO
	botao_bandeira.pressed.connect(pedir_bandeira.emit)
	var botao_fechar := _botao("BotaoFecharCastelo", "Fechar", topo, raiz)
	botao_fechar.size_flags_horizontal = Control.SIZE_SHRINK_END
	botao_fechar.custom_minimum_size.x = LARGURA_DO_BOTAO_DO_TOPO
	botao_fechar.pressed.connect(fechar.emit)

	var linha_das_cartas := HBoxContainer.new()
	linha_das_cartas.add_theme_constant_override("separation", SEPARACAO)
	coluna.add_child(linha_das_cartas)
	for i in cartas.size():
		_botoes_das_cartas.append(_carta(i, linha_das_cartas, raiz))

	var acoes := HBoxContainer.new()
	acoes.add_theme_constant_override("separation", SEPARACAO)
	coluna.add_child(acoes)
	_botao_limpar = _botao("BotaoLimpar", "Limpar", acoes, raiz)
	_botao_limpar.pressed.connect(limpar_montagem)
	_botao_repetir = _botao("BotaoRepetir", "Repetir", acoes, raiz)
	_botao_repetir.pressed.connect(_ao_tocar_em_repetir)
	_botao_confirmar = _botao("BotaoConfirmar", "", acoes, raiz)
	_botao_confirmar.size_flags_stretch_ratio = PESO_DO_CONFIRMAR
	_texto_em_duas_linhas(_botao_confirmar)
	_botao_confirmar.pressed.connect(_ao_tocar_em_confirmar)

	var linha_dos_presets := HBoxContainer.new()
	linha_dos_presets.add_theme_constant_override("separation", SEPARACAO)
	coluna.add_child(linha_dos_presets)
	for i in PRESETS_NA_TELA:
		var preset := _botao("Preset%d" % i, "", linha_dos_presets, raiz)
		preset.custom_minimum_size.y = ALTURA_DO_PRESET
		preset.pressed.connect(_ao_tocar_no_preset.bind(i))
		_botoes_dos_presets.append(preset)
	_botao_salvar = _botao("BotaoSalvarPreset", "Salvar preset", linha_dos_presets, raiz)
	_botao_salvar.custom_minimum_size.y = ALTURA_DO_PRESET
	_botao_salvar.pressed.connect(_ao_tocar_em_salvar)
	if dono != null:
		owner = dono
	_atualizar_tudo()


## Chamado a cada quadro pela tela. `destino` é o texto do botão de confirmar (GDD §5.1).
## `pode_repetir` vem pronto de quem conhece a lista da última tropa.
func atualizar(saldo_de_comida: int, tem_ultima: bool, custo_da_ultima: int, destino: String,
		pode_repetir := false) -> void:
	if saldo_de_comida != _saldo or tem_ultima != _tem_ultima or custo_da_ultima != _custo_da_ultima \
			or destino != _destino or pode_repetir != _pode_repetir_agora:
		_pode_repetir_agora = pode_repetir
		_saldo = saldo_de_comida
		_tem_ultima = tem_ultima
		_custo_da_ultima = custo_da_ultima
		_destino = destino
		_sujo = true
	_atualizar_tudo()


## Cada composição é um `Array[FichaUnidade]`; `nomes` e `composicoes` andam juntos. `vazios` diz
## quais presets ainda não guardam tropa (um bool por preset; sem a lista, nenhum está vazio).
func definir_presets(nomes: PackedStringArray, composicoes: Array, vazios: Array = []) -> void:
	_nomes_dos_presets = nomes
	_composicoes_dos_presets = composicoes
	_presets_vazios = vazios
	_sujo = true
	_atualizar_tudo()


func composicao() -> Composicao:
	return _composicao


## A tela chama depois de uma compra aceita que deixou a tropa esperando no portão. O texto ocupa o
## lugar da montagem e sai na próxima ação no painel (carta, preset, Repetir, Limpar) ou ao fechá-lo.
func mostrar_aviso(texto: String) -> void:
	_aviso = texto
	_sujo = true
	_atualizar_tudo()


## Repetir (#203): põe a última tropa na montagem, sem comprar; a compra é pelo Confirmar. Não muda
## nada se ela não cabe no saldo, como o preset.
func carregar_a_ultima(unidades: Array[FichaUnidade]) -> void:
	if not Composicao.cabe_no_saldo(unidades, _saldo):
		return
	_composicao.carregar(unidades)
	_aviso = ""
	_preset_intacto = -1
	_repetida_intacta = true
	_sujo = true
	_atualizar_tudo()


## A tela chama depois de uma compra aceita.
func limpar_montagem() -> void:
	_aviso = ""
	_composicao.limpar()
	_preset_intacto = -1
	_repetida_intacta = false
	_sujo = true
	_atualizar_tudo()


## Fechar o painel desliga o modo salvar: ao reabrir, os presets voltam a comprar.
func _ao_mudar_a_visibilidade() -> void:
	if not visible and (_modo_salvar or not _aviso.is_empty()):
		_modo_salvar = false
		_aviso = ""
		_sujo = true
		_atualizar_tudo()


func _ao_tocar_na_carta(indice: int) -> void:
	var ficha := _cartas[indice]
	# `pressed.emit()` passa por cima de botão desligado: a regra é conferida aqui também.
	if not _composicao.cabe(ficha, _saldo):
		return
	_composicao.adicionar(ficha)
	_aviso = ""
	_preset_intacto = -1
	_repetida_intacta = false
	_sujo = true
	_atualizar_tudo()


func _ao_tocar_em_confirmar() -> void:
	if not _pode_confirmar():
		return
	confirmar.emit(_composicao.unidades, _preset_intacto, _repetida_intacta)


func _ao_tocar_em_repetir() -> void:
	if _pode_repetir():
		repetir.emit()


func _ao_tocar_em_salvar() -> void:
	if not _composicao.pode_confirmar():
		return
	_modo_salvar = not _modo_salvar
	_sujo = true
	_atualizar_tudo()


func _ao_tocar_no_preset(indice: int) -> void:
	if indice >= _composicoes_dos_presets.size():
		return
	if not _modo_salvar and _preset_vazio(indice):
		return
	if _modo_salvar:
		if not _composicao.pode_confirmar():
			return
		_modo_salvar = false
		salvar_preset.emit(indice, _composicao.unidades)
		_sujo = true
		_atualizar_tudo()
		return
	var unidades: Array[FichaUnidade] = _composicoes_dos_presets[indice]
	if not Composicao.cabe_no_saldo(unidades, _saldo):
		return
	_composicao.carregar(unidades)
	_aviso = ""
	_preset_intacto = indice
	_repetida_intacta = false
	_sujo = true
	_atualizar_tudo()


func _pode_confirmar() -> bool:
	return Composicao.cabe_no_saldo(_composicao.unidades, _saldo)


func _pode_repetir() -> bool:
	return _tem_ultima and _pode_repetir_agora


func _atualizar_tudo() -> void:
	if _botao_salvar == null or not _sujo:
		return
	_sujo = false
	if _modo_salvar and not _composicao.pode_confirmar():
		_modo_salvar = false
	for i in _botoes_das_cartas.size():
		_atualizar_a_carta(i)
	PecasDePainel.atribuir(_texto_da_montagem, _texto_da_montagem_agora())
	_atualizar_o_confirmar()
	_botao_limpar.disabled = _composicao.quantidade() == 0
	PecasDePainel.atribuir(_botao_repetir, "Repetir (%d)" % _custo_da_ultima if _tem_ultima else "Repetir")
	_botao_repetir.disabled = not _pode_repetir()
	_botao_salvar.disabled = not _composicao.pode_confirmar()
	_botao_salvar.modulate = COR_DO_MODO_SALVAR if _modo_salvar else Color.WHITE
	_atualizar_presets()


## Primeira linha: a ação e o preço. Segunda: o motivo de estar desligado (só com algo montado) ou,
## no resto, para onde a tropa vai. Ligado e desligado vêm da mesma regra do núcleo que o toque usa.
func _atualizar_o_confirmar() -> void:
	var pode := _pode_confirmar()
	var acao := "Confirmar"
	var detalhe := _destino
	if _composicao.quantidade() > 0:
		acao = "Confirmar (%d de Comida)" % _composicao.custo()
		# Só os dois motivos que o núcleo nomeia; outro motivo de estar desligado fica sem texto.
		if not pode and _composicao.quantidade() < Composicao.MINIMO_DE_UNIDADES:
			detalhe = MOTIVO_DO_MINIMO % Composicao.MINIMO_DE_UNIDADES
		elif not pode and _composicao.custo() > _saldo:
			detalhe = MOTIVO_DO_SALDO
	PecasDePainel.atribuir(_botao_confirmar, acao + "\n" + detalhe)
	PecasDePainel.atribuir(_acao_do_confirmar, acao)
	PecasDePainel.atribuir(_destino_do_confirmar, detalhe)
	_botao_confirmar.disabled = not pode
	_acao_do_confirmar.modulate = Color(1, 1, 1, OPACIDADE_DA_CARTA_CHEIA) if not pode else Color.WHITE


## Liga ou desliga a carta pelo motivo do núcleo: sem saldo é vermelha, cheia só apagada.
func _atualizar_a_carta(indice: int) -> void:
	var carta := _botoes_das_cartas[indice]
	var motivo := Composicao.motivo_de_nao_caber(_composicao.unidades, _cartas[indice], _saldo)
	carta.disabled = motivo != &""
	if motivo == _motivos_das_cartas[indice]:
		return
	_motivos_das_cartas[indice] = motivo
	var sem_saldo := motivo == Composicao.SEM_SALDO
	carta.add_theme_stylebox_override("disabled",
			_estilos_sem_saldo[indice] if sem_saldo else _estilos_cheios[indice])
	carta.modulate = Color(1, 1, 1, OPACIDADE_DA_CARTA_CHEIA) if motivo == Composicao.CHEIA else Color.WHITE


## Só para os testes: a tela não usa. Por que mais uma unidade da carta `indice` não entra agora: vazio,
## `Composicao.SEM_SALDO` ou `Composicao.CHEIA`.
func motivo_da_carta(indice: int) -> StringName:
	return _motivos_das_cartas[indice]


## Só para os testes: a tela não usa. O fundo que a carta mostra agora (o do estilo desligado, se ela
## está desligada). O teste lê a cor real do estilo, não a constante, para provar o que o olho vê.
func cor_de_fundo_da_carta(indice: int) -> Color:
	var carta := _botoes_das_cartas[indice]
	var estilo := carta.get_theme_stylebox("disabled" if carta.disabled else "normal") as StyleBoxFlat
	return estilo.bg_color


func _atualizar_presets() -> void:
	for i in _botoes_dos_presets.size():
		var botao := _botoes_dos_presets[i]
		var existe := i < _composicoes_dos_presets.size() and i < _nomes_dos_presets.size()
		botao.visible = existe
		if not existe:
			continue
		if _modo_salvar:
			PecasDePainel.atribuir(botao, "Salvar em %s" % _nomes_dos_presets[i])
			botao.disabled = false
		elif _preset_vazio(i):
			PecasDePainel.atribuir(botao, "%s\n(vazio)" % _nomes_dos_presets[i])
			botao.disabled = true
		else:
			var unidades: Array[FichaUnidade] = _composicoes_dos_presets[i]
			PecasDePainel.atribuir(botao, "%s (%d)" % [_nomes_dos_presets[i], Composicao.custo_de(unidades)])
			botao.disabled = not Composicao.cabe_no_saldo(unidades, _saldo)


func _preset_vazio(indice: int) -> bool:
	return indice < _presets_vazios.size() and _presets_vazios[indice]


## Nenhum preset foi salvo ainda: a ajuda de como guardar um aparece no lugar da dica das cartas.
func _todos_os_presets_vazios() -> bool:
	if _presets_vazios.is_empty():
		return false
	for vazio in _presets_vazios:
		if not vazio:
			return false
	return true


func _texto_da_montagem_agora() -> String:
	if not _aviso.is_empty():
		return _aviso
	# "Cheia" vem do núcleo (já calculada nas cartas) e o custo segue à vista: é a hora de enviar.
	var cheia := " · cheia" if _motivos_das_cartas.has(Composicao.CHEIA) else ""
	var primeira := "Tropa %d de %d%s · %d de Comida" % [_composicao.quantidade(),
			Composicao.MAXIMO_DE_UNIDADES, cheia, _composicao.custo()]
	if _composicao.quantidade() == 0:
		if _todos_os_presets_vazios():
			return primeira + "\n" + AJUDA_DO_PRESET
		return primeira + "\nToque nas cartas para montar"
	var partes := PackedStringArray()
	for ficha in _cartas:
		var quantas := _composicao.unidades.count(ficha)
		if quantas > 0:
			partes.append(Textos.contagem(quantas, ficha.nome))
	return primeira + "\n" + ", ".join(partes)


## A função e o custo; os atributos vão em outra linha, menor, para a carta não crescer.
func _detalhe_da_carta(ficha: FichaUnidade) -> String:
	return "%s\n%d de Comida" % [FUNCAO_DA_LINHA.get(ficha.linha, ""), ficha.custo_comida]


func _atributos_da_carta(ficha: FichaUnidade) -> String:
	return "Vida %d · Atq %d · Def %d" % [roundi(ficha.vida), roundi(ficha.ataque), roundi(ficha.defesa)]


## A carta é um botão com o texto desenhado por dois rótulos (o nome é maior que o resto, e um
## botão só tem uma fonte). O `text` do botão guarda o texto inteiro, sem aparecer.
func _carta(indice: int, pai: Control, dono: Node) -> Button:
	var ficha := _cartas[indice]
	var carta := _botao("Carta%d" % indice, "%s\n%s\n%s" % [ficha.nome, _detalhe_da_carta(ficha), _atributos_da_carta(ficha)], pai, dono)
	carta.custom_minimum_size.y = ALTURA_DA_CARTA
	# O texto do botão não aparece e não pode mexer na altura: sem quebra, cortado e pequeno.
	carta.autowrap_mode = TextServer.AUTOWRAP_OFF
	carta.clip_text = true
	carta.add_theme_font_size_override("font_size", 10)
	for cor in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color",
			"font_hover_pressed_color", "font_disabled_color"]:
		carta.add_theme_color_override(cor, Color(0, 0, 0, 0))
	var vermelho: StyleBox = carta.get_theme_stylebox("disabled", "Button").duplicate()
	if vermelho is StyleBoxFlat:
		vermelho.bg_color = COR_DA_CARTA_SEM_SALDO
	var normal: StyleBox = carta.get_theme_stylebox("normal", "Button").duplicate()
	var apagado: StyleBox = normal.duplicate()
	if apagado is StyleBoxFlat:
		apagado.bg_color = apagado.bg_color.darkened(ESCURECER_A_CARTA_CHEIA)
	carta.add_theme_stylebox_override("disabled", vermelho)
	carta.add_theme_stylebox_override("normal", normal)
	_estilos_sem_saldo.append(vermelho)
	_estilos_cheios.append(apagado)
	_motivos_das_cartas.append(&"?")
	var coluna := VBoxContainer.new()
	coluna.set_anchors_preset(Control.PRESET_FULL_RECT)
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.alignment = BoxContainer.ALIGNMENT_CENTER
	coluna.add_theme_constant_override("separation", 0)
	carta.add_child(coluna)
	_rotulo_da_carta("Nome", ficha.nome, TAMANHO_DO_NOME_DA_CARTA, coluna)
	_rotulo_da_carta("Detalhe", _detalhe_da_carta(ficha), TAMANHO_DO_DETALHE_DA_CARTA, coluna)
	_rotulo_da_carta("Atributos", _atributos_da_carta(ficha), TAMANHO_DOS_ATRIBUTOS_DA_CARTA, coluna)
	carta.pressed.connect(_ao_tocar_na_carta.bind(indice))
	return carta


## Um botão só tem uma fonte: o `text` guarda as duas linhas, sem aparecer, e dois rótulos
## desenham a ação (maior) e o destino ou motivo (menor).
func _texto_em_duas_linhas(botao: Button) -> void:
	botao.autowrap_mode = TextServer.AUTOWRAP_OFF
	botao.clip_text = true
	botao.add_theme_font_size_override("font_size", 10)
	for cor in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color",
			"font_hover_pressed_color", "font_disabled_color"]:
		botao.add_theme_color_override(cor, Color(0, 0, 0, 0))
	var margem := PecasDePainel.margem(MARGEM_DO_TEXTO_DO_CONFIRMAR, botao)
	margem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var coluna := VBoxContainer.new()
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.alignment = BoxContainer.ALIGNMENT_CENTER
	coluna.add_theme_constant_override("separation", 0)
	margem.add_child(coluna)
	_acao_do_confirmar = _linha_do_confirmar("Acao", TAMANHO_DO_BOTAO, coluna)
	_destino_do_confirmar = _linha_do_confirmar("Detalhe", TAMANHO_DO_DESTINO_DO_CONFIRMAR, coluna)


func _linha_do_confirmar(nome: String, tamanho: int, pai: Control) -> Label:
	var rotulo := Label.new()
	rotulo.name = nome
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo.add_theme_font_size_override("font_size", tamanho)
	rotulo.add_theme_color_override("font_color", COR_DO_TEXTO_DA_CARTA)
	pai.add_child(rotulo)
	return rotulo


func _rotulo_da_carta(nome: String, texto: String, tamanho: int, pai: Control) -> void:
	var rotulo := Label.new()
	rotulo.name = nome
	rotulo.text = texto
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo.add_theme_font_size_override("font_size", tamanho)
	rotulo.add_theme_color_override("font_color", COR_DO_TEXTO_DA_CARTA)
	pai.add_child(rotulo)


func _botao(nome: String, texto: String, pai: Control, dono: Node) -> Button:
	var botao := PecasDePainel.botao(nome, texto, ALTURA_DO_BOTAO, TAMANHO_DO_BOTAO, pai, dono)
	botao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return botao
