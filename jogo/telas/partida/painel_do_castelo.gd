class_name PainelDoCastelo
extends PanelContainer
## O painel do castelo (GDD §5.1 e §13; #203): as abas Tropas e Evoluções, a Bandeira e o Fechar no
## topo. Na aba Tropas, as cartas, os 10 lugares da montagem (2 linhas de 5; a de cima é a fileira da
## frente), Limpar, Repetir, Comprar tropa e os presets. A aba Evoluções só avisa que vem depois.
## Guarda a `Composicao` que o jogador monta e não conhece a partida: recebe o saldo, os presets e a
## última tropa de quem o usa e avisa o que o jogador quer por sinais.
## Só o Comprar tropa compra: Repetir e os presets carregam a montagem. A montagem só some quando a
## tela manda (`limpar_montagem`), depois que a partida aceitou a compra.
## Todo botão, carta e lugar tem altura fixa, para o painel não mudar de tamanho enquanto se joga.

## `preset` é o índice do preset que ficou intacto na montagem, ou -1; `repetida` diz se a montagem
## é a última tropa que Repetir carregou, sem mudança. Os dois falsos: montagem.
signal confirmar(unidades: Array[FichaUnidade], preset: int, repetida: bool)
## O jogador tocou em Repetir: quem conhece a última tropa a entrega em `carregar_a_ultima`.
signal repetir
signal salvar_preset(indice: int, unidades: Array[FichaUnidade])
signal pedir_bandeira
signal fechar

enum Aba { TROPAS, EVOLUCOES }

const TAMANHO_DO_TEXTO := 28
const TAMANHO_DO_NOME_DA_CARTA := 32
const TAMANHO_DO_DETALHE_DA_CARTA := 28
## A linha dos atributos é a mais larga: com 26 cabe na carta de 325 px, com 28 quebraria em duas.
const TAMANHO_DOS_ATRIBUTOS_DA_CARTA := 26
const TAMANHO_DO_BOTAO := 28
## A segunda linha do Comprar tropa (destino ou motivo) é menor que a primeira, mas nunca abaixo de 26.
const TAMANHO_DO_DESTINO_DO_COMPRAR := 26
const MARGEM_DO_TEXTO_DO_COMPRAR := 8
## O Comprar tropa é o botão que mais pede texto: leva mais da faixa de ações que Limpar e Repetir (peso 1).
const PESO_DO_COMPRAR := 2.5
const TEXTO_DO_COMPRAR := "Comprar tropa"
const MOTIVO_DE_NENHUMA := "Escolha %d unidades"
## Com o resto do mínimo: "Escolha mais 1 unidade".
const MOTIVO_DE_FALTAR := "Escolha mais %s"
const MOTIVO_DO_SALDO := "Falta Comida"
const TEXTO_DAS_EVOLUCOES := "Evoluções das tropas: em breve."
const ALTURA_DO_BOTAO := 120
const ALTURA_DA_CARTA := 176
const ALTURA_DO_PRESET := 150
## O lugar tem pelo menos 120 de lado (área de toque); a largura vem da faixa dividida por 5.
const ALTURA_DO_LUGAR := 120
const LUGARES_POR_LINHA := 5
const TAMANHO_DO_NOME_NO_LUGAR := 28
## O "×" do lugar ocupado: grande o bastante para dizer que tocar tira a unidade.
const TAMANHO_DA_MARCA_DO_LUGAR := 32
## A largura da caixa do "×", contada da borda direita do lugar (a margem do lugar fica de fora).
const LARGURA_DA_MARCA_DO_LUGAR := 28
const MARGEM_DO_LUGAR := 8
const LARGURA_DO_BOTAO_DO_TOPO := 190
const MARGEM := 6
const SEPARACAO := 6
const FUNDO_ALFA := 0.9
const PRESETS_NA_TELA := 3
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
## A aba selecionada e o Comprar tropa ligado: o dourado da borda dos botões, cheio, com a letra escura.
const COR_DA_ABA_EM_DESTAQUE := Color(0.78, 0.6, 0.25)
const COR_DO_TEXTO_DA_ABA_EM_DESTAQUE := Color(0.12, 0.1, 0.08)
## O lugar vazio: só o contorno, apagado, com o número dele.
const COR_DO_CONTORNO_DO_LUGAR_VAZIO := Color(0.78, 0.6, 0.25, 0.4)
const COR_DO_FUNDO_DO_LUGAR_VAZIO := Color(0, 0, 0, 0.25)
const COR_DO_NUMERO_DO_LUGAR_VAZIO := Color(0.93, 0.82, 0.55, 0.45)
## O lugar ocupado: a cor-base do tipo (`DesenhoDeTropas.cor_de`), com a letra clara e contornada
## para ler em cima do laranja, do verde e do vermelho.
const COR_DO_NOME_NO_LUGAR := Color(1, 0.98, 0.94)
const COR_DO_CONTORNO_DO_NOME := Color(0.08, 0.06, 0.05)
const CONTORNO_DO_NOME := 6
const BORDA_DO_LUGAR := 3
const CANTO_DO_LUGAR := 12
const CLAREAR_A_BORDA_DO_LUGAR := 0.35
const ESCURECER_O_LUGAR_TOCADO := 0.25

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
var _aba := Aba.TROPAS
var _botoes_das_abas: Array[Button] = []
var _estilo_da_aba_em_destaque: StyleBox
var _conteudo_das_tropas: VBoxContainer
var _conteudo_das_evolucoes: VBoxContainer
var _lugares: VBoxContainer
var _botoes_dos_lugares: Array[Button] = []
## O que cada lugar mostra agora: o tipo (`FichaUnidade.Linha`) ou -1 (vazio); só refaz o que mudou.
var _linhas_nos_lugares: Array[int] = []
## Um estilo por tipo de unidade (e o do vazio, em -1), feitos uma vez.
var _estilos_dos_lugares := {}
var _botao_limpar: Button
var _botao_repetir: Button
var _botao_comprar: Button
var _acao_do_comprar: Label
var _destino_do_comprar: Label
## Se o Comprar tropa está com o fundo de destaque (ligado).
var _comprar_em_destaque := false
## Texto que toma a segunda linha do Comprar tropa (com a montagem vazia, logo depois da compra) até a
## próxima ação no painel: a tropa que espera no portão.
var _aviso := ""
var _botao_salvar: Button
## Só refaz os textos e os estados quando algo que eles mostram mudou.
var _sujo := true


## Cria os nós, com uma carta por ficha, na ordem. Os nomes únicos (`%Carta0`, `%BotaoComprarTropa`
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

	# As abas, Bandeira e Fechar na mesma faixa.
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", SEPARACAO)
	coluna.add_child(topo)
	for aba in [Aba.TROPAS, Aba.EVOLUCOES]:
		var nome := "AbaTropas" if aba == Aba.TROPAS else "AbaEvolucoes"
		var botao_da_aba := _botao(nome, "Tropas" if aba == Aba.TROPAS else "Evoluções", topo, raiz)
		botao_da_aba.pressed.connect(mostrar_aba.bind(aba))
		_botoes_das_abas.append(botao_da_aba)
	_estilo_da_aba_em_destaque = _botoes_das_abas[0].get_theme_stylebox("normal", "Button").duplicate()
	if _estilo_da_aba_em_destaque is StyleBoxFlat:
		_estilo_da_aba_em_destaque.bg_color = COR_DA_ABA_EM_DESTAQUE
		_estilo_da_aba_em_destaque.border_color = COR_DA_ABA_EM_DESTAQUE
	var botao_bandeira := _botao("BotaoBandeiraDoPainel", "Bandeira", topo, raiz)
	botao_bandeira.size_flags_horizontal = Control.SIZE_SHRINK_END
	botao_bandeira.custom_minimum_size.x = LARGURA_DO_BOTAO_DO_TOPO
	botao_bandeira.pressed.connect(pedir_bandeira.emit)
	var botao_fechar := _botao("BotaoFecharCastelo", "Fechar", topo, raiz)
	botao_fechar.size_flags_horizontal = Control.SIZE_SHRINK_END
	botao_fechar.custom_minimum_size.x = LARGURA_DO_BOTAO_DO_TOPO
	botao_fechar.pressed.connect(fechar.emit)

	_conteudo_das_tropas = _conteudo("ConteudoTropas", coluna, raiz)
	var linha_das_cartas := HBoxContainer.new()
	linha_das_cartas.add_theme_constant_override("separation", SEPARACAO)
	_conteudo_das_tropas.add_child(linha_das_cartas)
	for i in cartas.size():
		_botoes_das_cartas.append(_carta(i, linha_das_cartas, raiz))

	_montar_os_lugares(_conteudo_das_tropas, raiz)

	var acoes := HBoxContainer.new()
	acoes.add_theme_constant_override("separation", SEPARACAO)
	_conteudo_das_tropas.add_child(acoes)
	_botao_limpar = _botao("BotaoLimpar", "Limpar", acoes, raiz)
	_botao_limpar.pressed.connect(limpar_montagem)
	_botao_repetir = _botao("BotaoRepetir", "Repetir", acoes, raiz)
	_botao_repetir.pressed.connect(_ao_tocar_em_repetir)
	_botao_comprar = _botao("BotaoComprarTropa", "", acoes, raiz)
	_botao_comprar.size_flags_stretch_ratio = PESO_DO_COMPRAR
	_texto_em_duas_linhas(_botao_comprar)
	_botao_comprar.pressed.connect(_ao_tocar_em_comprar)

	var linha_dos_presets := HBoxContainer.new()
	linha_dos_presets.add_theme_constant_override("separation", SEPARACAO)
	_conteudo_das_tropas.add_child(linha_dos_presets)
	for i in PRESETS_NA_TELA:
		var preset := _botao("Preset%d" % i, "", linha_dos_presets, raiz)
		preset.custom_minimum_size.y = ALTURA_DO_PRESET
		preset.pressed.connect(_ao_tocar_no_preset.bind(i))
		_botoes_dos_presets.append(preset)
	_botao_salvar = _botao("BotaoSalvarPreset", "Salvar preset", linha_dos_presets, raiz)
	_botao_salvar.custom_minimum_size.y = ALTURA_DO_PRESET
	_botao_salvar.pressed.connect(_ao_tocar_em_salvar)

	_conteudo_das_evolucoes = _conteudo("ConteudoEvolucoes", coluna, raiz)
	var evolucoes := PecasDePainel.rotulo("TextoDasEvolucoes", TAMANHO_DO_TEXTO, _conteudo_das_evolucoes, raiz)
	evolucoes.text = TEXTO_DAS_EVOLUCOES
	evolucoes.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	evolucoes.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	evolucoes.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if dono != null:
		owner = dono
	mostrar_aba(Aba.TROPAS)
	_atualizar_tudo()


## Chamado a cada quadro pela tela. `destino` é o texto do botão de comprar (GDD §5.1).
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


func aba() -> Aba:
	return _aba


## Troca a aba. A montagem fica como está; nada é comprado. As duas abas têm a mesma altura. Sai do
## modo salvar: ao voltar, os presets carregam, não gravam por cima.
func mostrar_aba(qual: Aba) -> void:
	_conteudo_das_evolucoes.custom_minimum_size.y = _conteudo_das_tropas.get_combined_minimum_size().y
	_aba = qual
	_conteudo_das_tropas.visible = qual == Aba.TROPAS
	_conteudo_das_evolucoes.visible = qual == Aba.EVOLUCOES
	for i in _botoes_das_abas.size():
		_destacar(_botoes_das_abas[i], i == qual)
	if _modo_salvar:
		_modo_salvar = false
		_sujo = true
		_atualizar_tudo()


## A tela chama depois de uma compra aceita que deixou a tropa esperando no portão. Com a montagem
## vazia, o texto vai na segunda linha do Comprar tropa e sai na próxima ação no painel (carta, lugar,
## preset, Repetir, Limpar) ou ao fechá-lo. Os lugares continuam à vista.
func mostrar_aviso(texto: String) -> void:
	_aviso = texto
	_sujo = true
	_atualizar_tudo()


## Repetir (#203): põe a última tropa na montagem, sem comprar; a compra é pelo Comprar tropa. Não
## muda nada se ela não cabe no saldo, como o preset. Sai do modo salvar: o toque seguinte num preset
## carrega, não grava por cima.
func carregar_a_ultima(unidades: Array[FichaUnidade]) -> void:
	if not Composicao.cabe_no_saldo(unidades, _saldo):
		return
	_composicao.carregar(unidades)
	_aviso = ""
	_modo_salvar = false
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


## Fechar o painel desliga o modo salvar (ao reabrir, os presets voltam a carregar a montagem), tira o
## aviso e volta para a aba Tropas.
func _ao_mudar_a_visibilidade() -> void:
	if visible:
		return
	if _aba != Aba.TROPAS:
		mostrar_aba(Aba.TROPAS)
	if _modo_salvar or not _aviso.is_empty():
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
	_mexeu_na_montagem()


## Tocar num lugar ocupado tira aquela unidade; num vazio, nada.
func _ao_tocar_no_lugar(indice: int) -> void:
	if _composicao.remover(indice):
		_mexeu_na_montagem()


## A montagem mudou à mão: deixa de ser o preset ou a última tropa como vieram.
func _mexeu_na_montagem() -> void:
	_aviso = ""
	_preset_intacto = -1
	_repetida_intacta = false
	_sujo = true
	_atualizar_tudo()


func _ao_tocar_em_comprar() -> void:
	if not _pode_comprar():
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


func _pode_comprar() -> bool:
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
	_atualizar_os_lugares()
	_atualizar_o_comprar()
	_botao_limpar.disabled = _composicao.quantidade() == 0
	PecasDePainel.atribuir(_botao_repetir, "Repetir (%d)" % _custo_da_ultima if _tem_ultima else "Repetir")
	_botao_repetir.disabled = not _pode_repetir()
	_botao_salvar.disabled = not _composicao.pode_confirmar()
	_botao_salvar.modulate = COR_DO_MODO_SALVAR if _modo_salvar else Color.WHITE
	_atualizar_presets()


## Primeira linha: a ação e o preço da montagem. Segunda: para onde a tropa vai, quando dá para
## comprar, ou o que falta. Ligado e desligado vêm da mesma regra do núcleo que o toque usa.
func _atualizar_o_comprar() -> void:
	var pode := _pode_comprar()
	var quantas := _composicao.quantidade()
	var acao := TEXTO_DO_COMPRAR
	if quantas > 0:
		acao = "%s · %d de Comida" % [TEXTO_DO_COMPRAR, _composicao.custo()]
	var detalhe := _destino
	if not _aviso.is_empty() and quantas == 0:
		detalhe = _aviso
	elif not pode:
		var faltam := Composicao.MINIMO_DE_UNIDADES - quantas
		# Sem Comida para chegar ao mínimo (nem com a carta mais barata), pedir unidades seria pedir o
		# impossível: o motivo é a Comida.
		if faltam > 0 and _composicao.custo() + faltam * _menor_custo_das_cartas() > _saldo:
			detalhe = MOTIVO_DO_SALDO
		elif quantas == 0:
			detalhe = MOTIVO_DE_NENHUMA % Composicao.MINIMO_DE_UNIDADES
		elif faltam > 0:
			detalhe = MOTIVO_DE_FALTAR % Textos.contagem(faltam, "unidade")
		elif _composicao.custo() > _saldo:
			detalhe = MOTIVO_DO_SALDO
	PecasDePainel.atribuir(_botao_comprar, acao + "\n" + detalhe)
	PecasDePainel.atribuir(_acao_do_comprar, acao)
	PecasDePainel.atribuir(_destino_do_comprar, detalhe)
	_botao_comprar.disabled = not pode
	_acao_do_comprar.modulate = Color(1, 1, 1, OPACIDADE_DA_CARTA_CHEIA) if not pode else Color.WHITE
	if pode != _comprar_em_destaque:
		_comprar_em_destaque = pode
		_destacar(_botao_comprar, pode)
		var letra := COR_DO_TEXTO_DA_ABA_EM_DESTAQUE if pode else COR_DO_TEXTO_DA_CARTA
		for rotulo in [_acao_do_comprar, _destino_do_comprar]:
			rotulo.add_theme_color_override("font_color", letra)


func _menor_custo_das_cartas() -> int:
	var menor := 0
	for ficha in _cartas:
		if menor == 0 or ficha.custo_comida < menor:
			menor = ficha.custo_comida
	return menor


## Cada lugar mostra a sua vaga: o nome e a cor do tipo, com o "×", ou o número, apagado.
func _atualizar_os_lugares() -> void:
	var vagas := _composicao.vagas()
	for i in vagas.size():
		var ficha := vagas[i]
		var linha := -1 if ficha == null else int(ficha.linha)
		var lugar := _botoes_dos_lugares[i]
		PecasDePainel.atribuir(lugar, str(i + 1) if ficha == null else ficha.nome)
		if linha == _linhas_nos_lugares[i]:
			continue
		_linhas_nos_lugares[i] = linha
		lugar.disabled = ficha == null
		(lugar.get_node("Marca") as Label).visible = ficha != null
		var estilo: StyleBox = _estilo_do_lugar(linha)
		var tocado: StyleBox = _estilo_do_lugar_tocado(linha)
		for estado in [&"normal", &"hover", &"focus", &"disabled"]:
			lugar.add_theme_stylebox_override(estado, estilo)
		lugar.add_theme_stylebox_override(&"pressed", tocado)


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
	return _fundo_de(_botoes_das_cartas[indice])


## Só para os testes: a tela não usa. O fundo que o lugar `indice` mostra agora.
func cor_de_fundo_do_lugar(indice: int) -> Color:
	return _fundo_de(_botoes_dos_lugares[indice])


## Só para os testes: a tela não usa. O fundo que o botão da aba mostra agora.
func cor_de_fundo_da_aba(qual: Aba) -> Color:
	return _fundo_de(_botoes_das_abas[qual])


## Só para os testes: a tela não usa. A aba está com o fundo de destaque.
func aba_em_destaque(qual: Aba) -> bool:
	return cor_de_fundo_da_aba(qual) == COR_DA_ABA_EM_DESTAQUE


func _fundo_de(botao: Button) -> Color:
	var estilo := botao.get_theme_stylebox("disabled" if botao.disabled else "normal") as StyleBoxFlat
	return estilo.bg_color


## O fundo dourado cheio e a letra escura (a aba selecionada, o Comprar tropa ligado), ou o do tema.
func _destacar(botao: Button, em_destaque: bool) -> void:
	for estado in [&"normal", &"hover", &"pressed", &"focus"]:
		if em_destaque:
			botao.add_theme_stylebox_override(estado, _estilo_da_aba_em_destaque)
		else:
			botao.remove_theme_stylebox_override(estado)
	for cor in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color"]:
		if em_destaque:
			botao.add_theme_color_override(cor, COR_DO_TEXTO_DA_ABA_EM_DESTAQUE)
		else:
			botao.remove_theme_color_override(cor)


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


func _conteudo(nome: String, pai: Control, dono: Node) -> VBoxContainer:
	var conteudo := VBoxContainer.new()
	conteudo.name = nome
	conteudo.unique_name_in_owner = true
	conteudo.add_theme_constant_override("separation", SEPARACAO)
	pai.add_child(conteudo)
	conteudo.owner = dono
	return conteudo


## Os 10 lugares em 2 linhas de 5.
func _montar_os_lugares(pai: Control, dono: Node) -> void:
	_lugares = VBoxContainer.new()
	_lugares.name = "Lugares"
	_lugares.add_theme_constant_override("separation", SEPARACAO)
	pai.add_child(_lugares)
	var linha: HBoxContainer
	for i in Composicao.MAXIMO_DE_UNIDADES:
		if i % LUGARES_POR_LINHA == 0:
			linha = HBoxContainer.new()
			linha.add_theme_constant_override("separation", SEPARACAO)
			_lugares.add_child(linha)
		_botoes_dos_lugares.append(_lugar(i, linha, dono))
		_linhas_nos_lugares.append(-2)


## Um lugar é um botão: o texto é o nome do tipo ou o número; o "×" é um rótulo pequeno no canto.
func _lugar(indice: int, pai: Control, dono: Node) -> Button:
	var lugar := PecasDePainel.botao("Lugar%d" % indice, str(indice + 1), ALTURA_DO_LUGAR,
			TAMANHO_DO_NOME_NO_LUGAR, pai, dono)
	lugar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lugar.clip_text = true
	lugar.focus_mode = Control.FOCUS_NONE
	for cor in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color",
			&"font_hover_pressed_color"]:
		lugar.add_theme_color_override(cor, COR_DO_NOME_NO_LUGAR)
	lugar.add_theme_color_override(&"font_disabled_color", COR_DO_NUMERO_DO_LUGAR_VAZIO)
	lugar.add_theme_color_override(&"font_outline_color", COR_DO_CONTORNO_DO_NOME)
	lugar.add_theme_constant_override(&"outline_size", CONTORNO_DO_NOME)
	var marca := Label.new()
	marca.name = "Marca"
	marca.text = "×"
	marca.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marca.add_theme_font_size_override("font_size", TAMANHO_DA_MARCA_DO_LUGAR)
	marca.add_theme_color_override("font_color", COR_DO_NOME_NO_LUGAR)
	marca.add_theme_color_override("font_outline_color", COR_DO_CONTORNO_DO_NOME)
	marca.add_theme_constant_override("outline_size", CONTORNO_DO_NOME)
	marca.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	marca.offset_left = -LARGURA_DA_MARCA_DO_LUGAR - MARGEM_DO_LUGAR
	marca.offset_right = -MARGEM_DO_LUGAR
	marca.offset_top = 0
	marca.visible = false
	lugar.add_child(marca)
	lugar.pressed.connect(_ao_tocar_no_lugar.bind(indice))
	return lugar


## O estilo do lugar com a unidade da linha `linha`, ou o do vazio (-1).
func _estilo_do_lugar(linha: int) -> StyleBox:
	if not _estilos_dos_lugares.has(linha):
		var estilo := StyleBoxFlat.new()
		estilo.set_corner_radius_all(CANTO_DO_LUGAR)
		estilo.set_border_width_all(BORDA_DO_LUGAR)
		estilo.set_content_margin_all(MARGEM_DO_LUGAR)
		if linha < 0:
			estilo.bg_color = COR_DO_FUNDO_DO_LUGAR_VAZIO
			estilo.border_color = COR_DO_CONTORNO_DO_LUGAR_VAZIO
		else:
			var cor := DesenhoDeTropas.cor_de(linha as FichaUnidade.Linha)
			estilo.bg_color = cor
			estilo.border_color = cor.lightened(CLAREAR_A_BORDA_DO_LUGAR)
		_estilos_dos_lugares[linha] = estilo
	return _estilos_dos_lugares[linha]


func _estilo_do_lugar_tocado(linha: int) -> StyleBox:
	var chave := "tocado %d" % linha
	if not _estilos_dos_lugares.has(chave):
		var estilo := _estilo_do_lugar(linha).duplicate() as StyleBoxFlat
		estilo.bg_color = estilo.bg_color.darkened(ESCURECER_O_LUGAR_TOCADO)
		_estilos_dos_lugares[chave] = estilo
	return _estilos_dos_lugares[chave]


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
	var margem := PecasDePainel.margem(MARGEM_DO_TEXTO_DO_COMPRAR, botao)
	margem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var coluna := VBoxContainer.new()
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.alignment = BoxContainer.ALIGNMENT_CENTER
	coluna.add_theme_constant_override("separation", 0)
	margem.add_child(coluna)
	_acao_do_comprar = _linha_do_comprar("Acao", TAMANHO_DO_BOTAO, coluna)
	_destino_do_comprar = _linha_do_comprar("Detalhe", TAMANHO_DO_DESTINO_DO_COMPRAR, coluna)


func _linha_do_comprar(nome: String, tamanho: int, pai: Control) -> Label:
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
