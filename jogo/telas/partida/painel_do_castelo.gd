class_name PainelDoCastelo
extends PanelContainer
## O painel do castelo (GDD §5.1 e §13; #203): as abas Tropas e Eras e Tecnologias e o Fechar no topo.
## Na aba Tropas, as cartas, os 10 lugares da montagem (`LugaresDaMontagem`), Limpar, Repetir e Treinar
## tropa. A aba Eras e Tecnologias (`Aba.EVOLUCOES`, #272) mostra as eras do castelo (`AbaDasEras`). Os presets saíram do painel no Marco 1
## (#203, decisão do pedido #221); o núcleo ainda os tem.
## Guarda a `Composicao` que o jogador monta e não conhece a partida: recebe o saldo e a última tropa
## de quem o usa e avisa o que o jogador quer por sinais.
## Só o Treinar tropa compra: Repetir carrega a montagem, mesmo sem recurso para ela (o Treinar tropa
## fica desligado e vermelho). A montagem só some quando a tela manda (`limpar_montagem`), depois que a
## partida aceitou a compra.
## Cada carta tem um multiplicador (#280, GDD §7.2): os botões − e + escolhem de 1 a 10, e um toque na
## carta põe até essa quantidade de unidades. Ele fica salvo enquanto o painel existir (a partida).
## Todo botão, carta e lugar tem altura fixa, para o painel não mudar de tamanho enquanto se joga.

## `origem` diz de onde veio a montagem que vai ser comprada (para o registro da partida).
signal comprar(unidades: Array[FichaUnidade], origem: Origem)
## O jogador tocou em Repetir: quem conhece a última tropa a entrega em `carregar_a_ultima`.
signal repetir
signal fechar
## O jogador confirmou a evolução do castelo para a era seguinte (#272).
signal evoluir_era
## O jogador confirmou, na janela da evolução, a evolução da linha da carta `indice` (#273).
signal evoluir_tropa(indice: int)

enum Aba { TROPAS, EVOLUCOES }
## De onde veio a montagem: montada à mão, ou a última tropa que Repetir carregou, sem mudança.
enum Origem { MONTAGEM, ULTIMA_TROPA }

const TAMANHO_DO_NOME_DA_CARTA := 32
const TAMANHO_DO_DETALHE_DA_CARTA := 28
## Os números dos três status da carta (#276), cada um com o seu ícone.
const TAMANHO_DOS_STATUS_DA_CARTA := 28
## A carta da tropa (#276, GDD §7.2): a faixa do alto na cor do tipo, com o emblema e o nome; a imagem
## da unidade e o custo; os três status embaixo.
const ALTURA_DA_FAIXA_DA_CARTA := 46
const TAMANHO_DO_EMBLEMA := 38
const TAMANHO_DA_IMAGEM_DA_CARTA := 92
## Pixels da arte em volta da figura, no recorte da imagem da carta.
const FOLGA_DA_IMAGEM := 2
const TAMANHO_DO_ICONE_DO_STATUS := 28
const MARGEM_DE_DENTRO_DA_CARTA := 8
## O multiplicador da carta (#280): os botões − e + com o número entre eles, embaixo do custo. Pelo menos 64 x 56 de área
## de toque, para o dedo (revisão do #280); o número ocupa uma largura fixa, para a carta não mudar de jeito
## entre ×1 e ×10.
const MULTIPLICADOR_MINIMO := 1
const ALTURA_DO_BOTAO_DO_MULTIPLICADOR := 56
const LARGURA_DO_BOTAO_DO_MULTIPLICADOR := 64
const LARGURA_DO_NUMERO_DO_MULTIPLICADOR := 70
const TAMANHO_DO_TEXTO_DO_MULTIPLICADOR := 30
const MARGEM_DE_DENTRO_DO_MULTIPLICADOR := 4
const TEXTO_DO_MENOS := "\u2212"
const TEXTO_DO_MAIS := "+"
## A cor de cada tipo (GDD §7.4): infantaria laranja, arqueiros verde, cavalaria vermelho.
const CORES_DOS_TIPOS := {
	FichaUnidade.Linha.INFANTARIA: Color(0.85, 0.47, 0.12),
	FichaUnidade.Linha.ARQUEIRO: Color(0.24, 0.55, 0.22),
	FichaUnidade.Linha.CAVALARIA: Color(0.72, 0.16, 0.14),
}
## O emblema de cada tipo, desenhado (provisório): escudo, arco e ferradura.
const EMBLEMAS := {
	FichaUnidade.Linha.INFANTARIA: IconeDaCarta.Forma.ESCUDO,
	FichaUnidade.Linha.ARQUEIRO: IconeDaCarta.Forma.ARCO,
	FichaUnidade.Linha.CAVALARIA: IconeDaCarta.Forma.FERRADURA,
}
const FORMAS_DOS_STATUS := [IconeDaCarta.Forma.CORACAO, IconeDaCarta.Forma.ESPADA, IconeDaCarta.Forma.DEFESA]
const NOMES_DOS_STATUS := ["Vida", "Ataque", "Defesa"]
const TAMANHO_DO_BOTAO := 28
## A segunda linha do Treinar tropa (destino, motivo ou aviso) é menor que a primeira, mas nunca
## abaixo de 26.
const TAMANHO_DO_DESTINO_DO_COMPRAR := 26
const MARGEM_DO_TEXTO_DO_COMPRAR := 8
## O Treinar tropa é o botão que mais pede texto: leva mais da faixa de ações que Limpar e Repetir (peso 1).
const PESO_DO_COMPRAR := 2.5
const TEXTO_DO_COMPRAR := "Treinar tropa"
const MOTIVO_DE_NENHUMA := "Escolha %d unidades"
## Com o resto do mínimo: "Escolha mais 1 unidade".
const MOTIVO_DE_FALTAR := "Escolha mais %s"
const MOTIVO_DO_SALDO := "Falta Comida"
## A segunda linha do Treinar tropa quando dá para comprar: para onde a tropa vai (GDD §5.1). Toda
## tropa comprada nasce no portão e espera ali a ordem do jogador (#233, #252).
const DESTINO_DA_TROPA := "A tropa espera no portão"
## O texto da aba das eras (#272; antes "Evoluções", que só avisava "em breve").
const TEXTO_DA_ABA_DAS_ERAS := "Eras e Tecnologias"
const ALTURA_DO_BOTAO := 120
## Mudou em 16/12/2026, pedido do John (#276): de 176 para 200, com a imagem e os ícones.
## Mudou em 16/12/2026, revisão do #280: de 200 para 224, para os botões − e + de 64 x 56 caberem sem cobrir
## o centro da carta.
const ALTURA_DA_CARTA := 224
const LARGURA_DO_BOTAO_DO_TOPO := 190
const MARGEM := 6
const SEPARACAO := 6
const FUNDO_ALFA := 0.9
## GDD §5.1: a carta sem saldo fica vermelha; a carta de uma tropa cheia fica só desligada, no tom
## normal apagado (cheia não é falta de saldo).
const COR_DA_CARTA_SEM_SALDO := Color(0.42, 0.12, 0.1)
## O preço da seta de evolução sem Ouro (#273, GDD §7.7).
const COR_DO_PRECO_SEM_OURO := Color(1.0, 0.42, 0.36)
const ESCURECER_A_CARTA_CHEIA := 0.35
const OPACIDADE_DA_CARTA_CHEIA := 0.6
const COR_DO_TEXTO_DA_CARTA := Color(0.97, 0.94, 0.9)
## A aba selecionada: o dourado da borda dos botões, cheio, com a letra escura.
const COR_DA_ABA_EM_DESTAQUE := Color(0.78, 0.6, 0.25)
const COR_DO_TEXTO_DA_ABA_EM_DESTAQUE := Color(0.12, 0.1, 0.08)
## O Treinar tropa aceso (#234): azul, longe em matiz do dourado da aba e das cores dos lugares ocupados.
## O foco fica como o normal. Hover é um pouco mais claro e pressionado um pouco mais escuro que o azul
## base, e os três mantêm contraste de pelo menos 4,5:1 com a letra branca (o teste confere).
const COR_DO_COMPRAR_ACESO := Color(0.16, 0.42, 0.78)
const COR_DO_COMPRAR_ACESO_COM_HOVER := Color(0.19, 0.45, 0.81)
const COR_DO_COMPRAR_ACESO_PRESSIONADO := Color(0.12, 0.34, 0.68)
## Branco puro: a letra clara do painel dá 4,61:1 no azul normal, mas cai abaixo de 4,5:1 no hover.
const COR_DO_TEXTO_DO_COMPRAR_ACESO := Color.WHITE

var _cartas: Array[FichaUnidade] = []
var _botoes_das_cartas: Array[Button] = []
## Por carta (#280): o multiplicador (de 1 a `Composicao.MAXIMO_DE_UNIDADES`) e os nós dele. Só a
## carta nova de uma tela nova volta para 1; `trocar_cartas` e a montagem não mexem nele.
var _multiplicadores: Array[int] = []
var _botoes_do_menos: Array[Button] = []
var _botoes_do_mais: Array[Button] = []
var _rotulos_do_multiplicador: Array[Label] = []
## Por carta: os rótulos que mudam com a ficha (o custo e os três status) e a evolução (#273).
var _rotulos_das_cartas: Array = []
## Por carta (#276): a faixa do tipo e a imagem da unidade.
var _faixas_das_cartas: Array[StyleBoxFlat] = []
var _imagens_das_cartas: Array[TextureRect] = []
## A arte das unidades, para a imagem da carta (#276); nula (os testes do painel sozinho): sem imagem.
var folhas: FolhasDasUnidades
var _evolucoes_das_cartas: Array[EvolucaoDaCarta] = []
var _janela: JanelaDaEvolucao
## A carta cuja evolução a janela mostra.
var _carta_da_janela := -1
## Por carta: por que mais uma unidade não entra (vazio se entra) e os dois estilos de carta desligada.
var _motivos_das_cartas: Array[StringName] = []
var _estilos_sem_saldo: Array[StyleBox] = []
var _estilos_cheios: Array[StyleBox] = []
var _composicao := Composicao.new()
## Muda num lugar só (`_mexeu_na_montagem`): Repetir a põe em `ULTIMA_TROPA`; qualquer mexida à mão
## (carta, lugar, Limpar), em `MONTAGEM`.
var _origem := Origem.MONTAGEM
var _saldo := 0
var _tem_ultima := false
var _custo_da_ultima := 0
var _aba := Aba.TROPAS
var _botoes_das_abas: Array[Button] = []
var _estilo_em_destaque: StyleBox
## Estilos do Treinar tropa aceso por estado (normal, hover, pressed, focus), feitos uma vez.
var _estilos_do_comprar_aceso := {}
var _conteudo_das_tropas: VBoxContainer
var _conteudo_das_evolucoes: VBoxContainer
## A aba das eras (#272), dentro de `_conteudo_das_evolucoes`; quem conhece a partida a reabastece.
var eras: AbaDasEras
var _lugares: LugaresDaMontagem
var _botao_limpar: Button
var _botao_repetir: Button
var _botao_comprar: Button
var _acao_do_comprar: Label
var _destino_do_comprar: Label
## Se o Treinar tropa está com o fundo de destaque (ligado).
var _comprar_em_destaque := false
## Se o Treinar tropa está vermelho: falta recurso (Comida) para a montagem.
var _comprar_sem_saldo := false
## O estilo vermelho do Treinar tropa desligado por falta de recurso, feito uma vez.
var _estilo_do_comprar_sem_saldo: StyleBox
## Texto que toma a segunda linha do Treinar tropa (com a montagem vazia, logo depois da compra) até a
## próxima ação no painel: a tropa que espera no portão.
var _aviso := ""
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
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", SEPARACAO)
	PecasDePainel.margem(MARGEM, self).add_child(coluna)
	# De cima para baixo: abas e Fechar; na aba Tropas, cartas, lugares e ações; a aba Evoluções.
	_montar_o_topo(coluna, raiz)
	_conteudo_das_tropas = _conteudo("ConteudoTropas", coluna, raiz)
	_montar_as_cartas(_conteudo_das_tropas, raiz)
	_lugares = LugaresDaMontagem.new()
	_conteudo_das_tropas.add_child(_lugares)
	_lugares.montar(raiz)
	_lugares.tocado.connect(_ao_tocar_no_lugar)
	_montar_as_acoes(_conteudo_das_tropas, raiz)
	_conteudo_das_evolucoes = _conteudo("ConteudoEvolucoes", coluna, raiz)
	_montar_as_evolucoes(_conteudo_das_evolucoes, raiz)
	# Por cima de tudo (filha do painel, depois da coluna): a janela da evolução de tropa.
	_janela = JanelaDaEvolucao.new()
	add_child(_janela)
	_janela.montar(raiz)
	_janela.confirmada.connect(func() -> void: evoluir_tropa.emit(_carta_da_janela))
	if dono != null:
		owner = dono
	mostrar_aba(Aba.TROPAS)
	_atualizar_tudo()


## Chamado a cada quadro pela tela.
func atualizar(saldo_de_comida: int, tem_ultima: bool, custo_da_ultima: int) -> void:
	if saldo_de_comida != _saldo or tem_ultima != _tem_ultima or custo_da_ultima != _custo_da_ultima:
		_saldo = saldo_de_comida
		_tem_ultima = tem_ultima
		_custo_da_ultima = custo_da_ultima
		_sujo = true
	_atualizar_tudo()


func composicao() -> Composicao:
	return _composicao


## As fichas das cartas, na ordem (as atuais, depois de `trocar_cartas`).
func cartas() -> Array[FichaUnidade]:
	return _cartas


## Troca as fichas das cartas (#273: a ficha evoluída da linha, na mesma ordem) e as da montagem, pela
## linha: os números das cartas e o custo passam aos da ficha nova.
func trocar_cartas(fichas: Array[FichaUnidade]) -> void:
	_cartas = fichas
	for i in _cartas.size():
		_escrever_a_carta(i)
	_composicao.trocar_fichas(func(velha: FichaUnidade) -> FichaUnidade:
		for ficha in _cartas:
			if ficha.linha == velha.linha:
				return ficha
		return velha)
	_sujo = true
	_atualizar_tudo()


## A seta, a divisa e a borda da carta `indice` (#273). `custo` < 0 ou `proxima` nula: não há próxima.
func mostrar_evolucao_da_carta(indice: int, nivel: int, custo: int, recusa: StringName, proxima: FichaUnidade) -> void:
	_evolucoes_das_cartas[indice].mostrar(nivel, custo, recusa, proxima)


## Só para os testes: a tela não usa. A cor da borda da carta agora.
func cor_da_borda_da_carta(indice: int) -> Color:
	return _evolucoes_das_cartas[indice].cor_da_borda()


func _abrir_a_janela(indice: int) -> void:
	var evolucao := _evolucoes_das_cartas[indice]
	_carta_da_janela = indice
	_janela.abrir(_cartas[indice], evolucao.proxima, evolucao.custo)


func aba() -> Aba:
	return _aba


## Troca a aba. A montagem fica como está; nada é comprado. As duas abas têm a mesma altura.
func mostrar_aba(qual: Aba) -> void:
	_conteudo_das_evolucoes.custom_minimum_size.y = _conteudo_das_tropas.get_combined_minimum_size().y
	_aba = qual
	if _janela != null:
		_janela.hide()
	if eras != null:
		eras.cancelar_confirmacao()
	_conteudo_das_tropas.visible = qual == Aba.TROPAS
	_conteudo_das_evolucoes.visible = qual == Aba.EVOLUCOES
	for i in _botoes_das_abas.size():
		_destacar(_botoes_das_abas[i], i == qual)


## A tela chama depois de uma compra aceita que deixou a tropa esperando no portão. Com a montagem
## vazia, o texto vai na segunda linha do Treinar tropa e sai na próxima ação no painel (carta, lugar,
## Repetir, Limpar) ou ao fechá-lo. Os lugares continuam à vista.
func mostrar_aviso(texto: String) -> void:
	_aviso = texto
	_sujo = true
	_atualizar_tudo()


## Repetir (#203): põe a última tropa na montagem, sem comprar; a compra é pelo Treinar tropa. Carrega
## sempre, mesmo sem recurso para ela (GDD v0.11, §7.2; #280): sem recurso, o Treinar tropa fica
## desligado e vermelho.
func carregar_a_ultima(unidades: Array[FichaUnidade]) -> void:
	if _composicao.carregar(unidades):
		_mexeu_na_montagem(Origem.ULTIMA_TROPA)


## O Limpar, e a tela depois de uma compra aceita.
func limpar_montagem() -> void:
	_composicao.limpar()
	_mexeu_na_montagem()


## Fechar o painel tira o aviso e volta para a aba Tropas.
func _ao_mudar_a_visibilidade() -> void:
	if visible:
		return
	_janela.hide()
	if _aba != Aba.TROPAS:
		mostrar_aba(Aba.TROPAS)
	if not _aviso.is_empty():
		_aviso = ""
		_sujo = true
		_atualizar_tudo()


## Põe até `multiplicador_da_carta(indice)` unidades: as que couberem (lugares livres e saldo, pela regra do
## núcleo, `Composicao.cabe`). Se nem uma cabe, nada muda.
func _ao_tocar_na_carta(indice: int) -> void:
	var ficha := _cartas[indice]
	var entrou := false
	# `pressed.emit()` passa por cima de botão desligado: a regra é conferida aqui também.
	for _i in _multiplicadores[indice]:
		if not _composicao.cabe(ficha, _saldo):
			break
		_composicao.adicionar(ficha)
		entrou = true
	if entrou:
		_mexeu_na_montagem()


## O multiplicador da carta `indice` (1 a 10): quantas unidades um toque na carta põe.
func multiplicador_da_carta(indice: int) -> int:
	return _multiplicadores[indice]


func _ao_mudar_o_multiplicador(indice: int, passo: int) -> void:
	_multiplicadores[indice] = clampi(_multiplicadores[indice] + passo, MULTIPLICADOR_MINIMO,
			Composicao.MAXIMO_DE_UNIDADES)
	_mostrar_o_multiplicador(indice)


func _mostrar_o_multiplicador(indice: int) -> void:
	var valor := _multiplicadores[indice]
	PecasDePainel.atribuir(_rotulos_do_multiplicador[indice], "×%d" % valor)
	_botoes_do_menos[indice].disabled = valor <= MULTIPLICADOR_MINIMO
	_botoes_do_mais[indice].disabled = valor >= Composicao.MAXIMO_DE_UNIDADES


## Tocar num lugar ocupado tira aquela unidade; num vazio, nada.
func _ao_tocar_no_lugar(indice: int) -> void:
	if _composicao.remover(indice):
		_mexeu_na_montagem()


## A montagem mudou: o único lugar que muda a origem. À mão (carta, lugar, Limpar) ela deixa de ser
## a última tropa como Repetir a carregou. Toda mudança tira o aviso.
func _mexeu_na_montagem(origem := Origem.MONTAGEM) -> void:
	_origem = origem
	_aviso = ""
	_sujo = true
	_atualizar_tudo()


func _ao_tocar_em_comprar() -> void:
	if _pode_comprar():
		comprar.emit(_composicao.unidades, _origem)


func _ao_tocar_em_repetir() -> void:
	if _pode_repetir():
		repetir.emit()


func _pode_comprar() -> bool:
	return Composicao.cabe_no_saldo(_composicao.unidades, _saldo)


## O Repetir não olha o saldo: liga sempre que existe última tropa (GDD v0.11, §7.2).
func _pode_repetir() -> bool:
	return _tem_ultima


func _atualizar_tudo() -> void:
	if _botao_comprar == null or not _sujo:
		return
	_sujo = false
	for i in _botoes_das_cartas.size():
		_atualizar_a_carta(i)
	_lugares.mostrar(_composicao.vagas())
	_atualizar_o_comprar()
	_botao_limpar.disabled = _composicao.quantidade() == 0
	PecasDePainel.atribuir(_botao_repetir, "Repetir (%d)" % _custo_da_ultima if _tem_ultima else "Repetir")
	_botao_repetir.disabled = not _pode_repetir()


## Primeira linha: a ação e o preço da montagem. Segunda: o aviso do portão (montagem vazia, logo
## depois da compra), para onde a tropa vai, quando dá para comprar, ou o que falta. Ligado e
## desligado vêm da mesma regra do núcleo que o toque usa; ligado, o botão fica em destaque.
func _atualizar_o_comprar() -> void:
	var pode := _pode_comprar()
	var quantas := _composicao.quantidade()
	var acao := TEXTO_DO_COMPRAR
	if quantas > 0:
		acao = "%s · %d de Comida" % [TEXTO_DO_COMPRAR, _composicao.custo()]
	var detalhe := DESTINO_DA_TROPA
	if not _aviso.is_empty() and quantas == 0:
		detalhe = _aviso
	elif not pode:
		detalhe = _motivo_de_nao_comprar(quantas)
	PecasDePainel.atribuir(_botao_comprar, acao + "\n" + detalhe)
	PecasDePainel.atribuir(_acao_do_comprar, acao)
	PecasDePainel.atribuir(_destino_do_comprar, detalhe)
	_botao_comprar.disabled = not pode
	_pintar_o_comprar_sem_saldo(not pode and detalhe == MOTIVO_DO_SALDO)
	_acao_do_comprar.modulate = Color(1, 1, 1, OPACIDADE_DA_CARTA_CHEIA) if not pode else Color.WHITE
	if pode != _comprar_em_destaque:
		_comprar_em_destaque = pode
		for estado in _estilos_do_comprar_aceso:
			if pode:
				_botao_comprar.add_theme_stylebox_override(estado, _estilos_do_comprar_aceso[estado])
			else:
				_botao_comprar.remove_theme_stylebox_override(estado)
		var letra := COR_DO_TEXTO_DO_COMPRAR_ACESO if pode else COR_DO_TEXTO_DA_CARTA
		for rotulo in [_acao_do_comprar, _destino_do_comprar]:
			rotulo.add_theme_color_override("font_color", letra)


## GDD §7.2: o Treinar tropa fica vermelho quando falta recurso. Desligado, ele mostra o fundo vermelho
## das cartas sem saldo (`COR_DA_CARTA_SEM_SALDO`); com o recurso (ou desligado por outro motivo), o do tema.
func _pintar_o_comprar_sem_saldo(sem_saldo: bool) -> void:
	if sem_saldo == _comprar_sem_saldo:
		return
	_comprar_sem_saldo = sem_saldo
	if sem_saldo:
		_botao_comprar.add_theme_stylebox_override("disabled", _estilo_do_comprar_sem_saldo)
	else:
		_botao_comprar.remove_theme_stylebox_override("disabled")


## Sem Comida para chegar ao mínimo (nem com a carta mais barata), pedir unidades seria pedir o
## impossível: o motivo é a Comida. Outro motivo que o painel não conhece fica com o destino.
func _motivo_de_nao_comprar(quantas: int) -> String:
	var faltam := Composicao.MINIMO_DE_UNIDADES - quantas
	if faltam > 0 and _composicao.custo() + faltam * _menor_custo_das_cartas() > _saldo:
		return MOTIVO_DO_SALDO
	if quantas == 0:
		return MOTIVO_DE_NENHUMA % Composicao.MINIMO_DE_UNIDADES
	if faltam > 0:
		return MOTIVO_DE_FALTAR % Textos.contagem(faltam, "unidade")
	if _composicao.custo() > _saldo:
		return MOTIVO_DO_SALDO
	return DESTINO_DA_TROPA


func _menor_custo_das_cartas() -> int:
	var menor := 0
	for ficha in _cartas:
		if menor == 0 or ficha.custo_comida < menor:
			menor = ficha.custo_comida
	return menor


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
	return _lugares.cor_de_fundo(indice)


## Só para os testes: a tela não usa. O fundo que o botão da aba mostra agora.
func cor_de_fundo_da_aba(qual: Aba) -> Color:
	return _fundo_de(_botoes_das_abas[qual])


## Só para os testes: a tela não usa. A aba está com o fundo de destaque.
func aba_em_destaque(qual: Aba) -> bool:
	return cor_de_fundo_da_aba(qual) == COR_DA_ABA_EM_DESTAQUE


func _fundo_de(botao: Button) -> Color:
	var estilo := botao.get_theme_stylebox("disabled" if botao.disabled else "normal") as StyleBoxFlat
	return estilo.bg_color


## Põe o estilo dourado cheio nos quatro estados do botão da aba e a letra escura, ou tira os dois e
## volta ao tema. Só as abas passam por aqui: o Treinar tropa aceso tem estilos próprios
## (`_estilos_do_comprar_aceso`), e a letra dele é a dos rótulos de dentro.
func _destacar(botao: Button, em_destaque: bool) -> void:
	for estado in [&"normal", &"hover", &"pressed", &"focus"]:
		if em_destaque:
			botao.add_theme_stylebox_override(estado, _estilo_em_destaque)
		else:
			botao.remove_theme_stylebox_override(estado)
	for cor in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color"]:
		if em_destaque:
			botao.add_theme_color_override(cor, COR_DO_TEXTO_DA_ABA_EM_DESTAQUE)
		else:
			botao.remove_theme_color_override(cor)


# --- As faixas do painel, de cima para baixo ---

## As abas e o Fechar na mesma faixa, que as três ocupam inteira: as abas crescem, o Fechar tem
## largura fixa.
func _montar_o_topo(pai: Control, dono: Node) -> void:
	var topo := _faixa(pai)
	for aba in [Aba.TROPAS, Aba.EVOLUCOES]:
		var nome := "AbaTropas" if aba == Aba.TROPAS else "AbaEvolucoes"
		var botao_da_aba := _botao(nome, "Tropas" if aba == Aba.TROPAS else TEXTO_DA_ABA_DAS_ERAS, topo, dono)
		botao_da_aba.pressed.connect(mostrar_aba.bind(aba))
		_botoes_das_abas.append(botao_da_aba)
	_estilo_em_destaque = _botoes_das_abas[0].get_theme_stylebox("normal", "Button").duplicate()
	if _estilo_em_destaque is StyleBoxFlat:
		_estilo_em_destaque.bg_color = COR_DA_ABA_EM_DESTAQUE
		_estilo_em_destaque.border_color = COR_DA_ABA_EM_DESTAQUE
	var botao_fechar := _botao("BotaoFecharCastelo", "Fechar", topo, dono)
	botao_fechar.size_flags_horizontal = Control.SIZE_SHRINK_END
	botao_fechar.custom_minimum_size.x = LARGURA_DO_BOTAO_DO_TOPO
	botao_fechar.pressed.connect(fechar.emit)


func _montar_as_cartas(pai: Control, dono: Node) -> void:
	var linha_das_cartas := _faixa(pai)
	for i in _cartas.size():
		_botoes_das_cartas.append(_carta(i, linha_das_cartas, dono))
		_escrever_a_carta(i)


## Limpar, Repetir e Treinar tropa.
func _montar_as_acoes(pai: Control, dono: Node) -> void:
	var acoes := _faixa(pai)
	_botao_limpar = _botao("BotaoLimpar", "Limpar", acoes, dono)
	_botao_limpar.pressed.connect(limpar_montagem)
	_botao_repetir = _botao("BotaoRepetir", "Repetir", acoes, dono)
	_botao_repetir.pressed.connect(_ao_tocar_em_repetir)
	_botao_comprar = _botao("BotaoComprarTropa", "", acoes, dono)
	_botao_comprar.size_flags_stretch_ratio = PESO_DO_COMPRAR
	_montar_os_estilos_do_comprar_aceso(_botao_comprar)
	_texto_em_duas_linhas(_botao_comprar)
	_botao_comprar.pressed.connect(_ao_tocar_em_comprar)


func _montar_os_estilos_do_comprar_aceso(botao: Button) -> void:
	var cores := {
		&"normal": COR_DO_COMPRAR_ACESO, &"focus": COR_DO_COMPRAR_ACESO,
		&"hover": COR_DO_COMPRAR_ACESO_COM_HOVER, &"pressed": COR_DO_COMPRAR_ACESO_PRESSIONADO,
	}
	for estado in cores:
		var estilo: StyleBox = botao.get_theme_stylebox("normal", "Button").duplicate()
		if estilo is StyleBoxFlat:
			estilo.bg_color = cores[estado]
			estilo.border_color = cores[estado]
		_estilos_do_comprar_aceso[estado] = estilo
	_estilo_do_comprar_sem_saldo = botao.get_theme_stylebox("disabled", "Button").duplicate()
	if _estilo_do_comprar_sem_saldo is StyleBoxFlat:
		_estilo_do_comprar_sem_saldo.bg_color = COR_DA_CARTA_SEM_SALDO


func _montar_as_evolucoes(pai: Control, dono: Node) -> void:
	eras = AbaDasEras.new()
	eras.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pai.add_child(eras)
	eras.montar(dono)
	eras.evoluir.connect(evoluir_era.emit)


func _faixa(pai: Control) -> HBoxContainer:
	var faixa := HBoxContainer.new()
	faixa.add_theme_constant_override("separation", SEPARACAO)
	pai.add_child(faixa)
	return faixa


func _conteudo(nome: String, pai: Control, dono: Node) -> VBoxContainer:
	var conteudo := VBoxContainer.new()
	conteudo.name = nome
	conteudo.unique_name_in_owner = true
	conteudo.add_theme_constant_override("separation", SEPARACAO)
	pai.add_child(conteudo)
	conteudo.owner = dono
	return conteudo


## O custo (#276: sem a função da unidade, pedido do John).
func _detalhe_da_carta(ficha: FichaUnidade) -> String:
	return "%d de Comida" % ficha.custo_comida


static func _numeros_dos_status(ficha: FichaUnidade) -> Array[int]:
	var numeros: Array[int] = [roundi(ficha.vida), roundi(ficha.ataque), roundi(ficha.defesa)]
	return numeros


## Os textos da carta `indice` a partir da ficha dela: o custo, os status e o `text` do botão.
func _escrever_a_carta(indice: int) -> void:
	var ficha := _cartas[indice]
	var rotulos: Array = _rotulos_das_cartas[indice]
	PecasDePainel.atribuir(rotulos[0], _detalhe_da_carta(ficha))
	var numeros := _numeros_dos_status(ficha)
	for k in numeros.size():
		PecasDePainel.atribuir(rotulos[k + 1], str(numeros[k]))
	_botoes_das_cartas[indice].text = "%s\n%s\nVida %d · Atq %d · Def %d" % [ficha.nome, _detalhe_da_carta(ficha),
			numeros[0], numeros[1], numeros[2]]


## A cor do tipo da carta `indice` (#276), a da faixa do alto.
func cor_do_tipo_da_carta(indice: int) -> Color:
	return _faixas_das_cartas[indice].bg_color


## A imagem da unidade na carta `indice` (#276), ou nula sem a arte.
func imagem_da_carta(indice: int) -> Texture2D:
	return _imagens_das_cartas[indice].texture


## O quadro parado, de frente, da unidade do jogador da linha de `ficha`; nulo sem a arte.
func _imagem_da_unidade(ficha: FichaUnidade) -> Texture2D:
	if folhas == null:
		return null
	var arte := folhas.arte(FolhasDasUnidades.LADO_DO_JOGADOR, ficha.linha)
	if arte == null or not arte.valida():
		return null
	var estado := AnimacaoDaUnidade.Estado.PARADO
	var folha := arte.textura(estado, DirecaoDaArte.SUL)
	if folha == null:
		return null
	var quadro := AtlasTexture.new()
	quadro.atlas = folha
	# Só a figura: um quadrado da altura visível, em pé sobre os pés, dentro da célula (a célula tem
	# folga em volta para as animações).
	var celula := arte.regiao(estado, DirecaoDaArte.SUL, 0)
	var lado := minf(float(arte.altura_visivel + FOLGA_DA_IMAGEM * 2), minf(celula.size.x, celula.size.y))
	var canto := Vector2(arte.pes.x - lado / 2.0, arte.pes.y + FOLGA_DA_IMAGEM - lado)
	canto = canto.clamp(Vector2.ZERO, celula.size - Vector2(lado, lado))
	quadro.region = Rect2(celula.position + canto, Vector2(lado, lado))
	return quadro


## A carta é um botão com o texto desenhado por rótulos e ícones (#276): a faixa do tipo com o emblema
## e o nome, a imagem da unidade com o custo e os três status. O `text` do botão guarda o texto inteiro,
## sem aparecer.
func _carta(indice: int, pai: Control, dono: Node) -> Button:
	var ficha := _cartas[indice]
	var carta := _botao("Carta%d" % indice, "", pai, dono)
	carta.custom_minimum_size.y = ALTURA_DA_CARTA
	_esconder_o_texto_do_botao(carta)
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
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_theme_constant_override("separation", 2)
	carta.add_child(coluna)
	coluna.set_anchors_preset(Control.PRESET_FULL_RECT)
	for lado in ["offset_left", "offset_top"]:
		coluna.set(lado, MARGEM_DE_DENTRO_DA_CARTA)
	for lado in ["offset_right", "offset_bottom"]:
		coluna.set(lado, -MARGEM_DE_DENTRO_DA_CARTA)
	# A faixa do tipo: o emblema e o nome, à esquerda; a seta de evoluir fica por cima, à direita.
	var faixa := PanelContainer.new()
	faixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	faixa.custom_minimum_size.y = ALTURA_DA_FAIXA_DA_CARTA
	var cor_da_faixa := StyleBoxFlat.new()
	cor_da_faixa.bg_color = CORES_DOS_TIPOS.get(ficha.linha, Color(0.4, 0.4, 0.4))
	cor_da_faixa.set_corner_radius_all(6)
	cor_da_faixa.content_margin_left = 4
	faixa.add_theme_stylebox_override("panel", cor_da_faixa)
	coluna.add_child(faixa)
	_faixas_das_cartas.append(cor_da_faixa)
	var cabecalho := HBoxContainer.new()
	cabecalho.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cabecalho.add_theme_constant_override("separation", 6)
	faixa.add_child(cabecalho)
	var emblema := IconeDaCarta.new(EMBLEMAS.get(ficha.linha, IconeDaCarta.Forma.ESCUDO), TAMANHO_DO_EMBLEMA,
			cor_da_faixa.bg_color.darkened(0.35))
	emblema.name = "EmblemaDaCarta"
	emblema.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cabecalho.add_child(emblema)
	var nome := _rotulo_de_dentro("Nome", TAMANHO_DO_NOME_DA_CARTA, cabecalho)
	nome.text = ficha.nome
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	nome.autowrap_mode = TextServer.AUTOWRAP_OFF
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nome.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nome.add_theme_color_override("font_outline_color", Color.BLACK)
	nome.add_theme_constant_override("outline_size", 6)
	# O meio: a imagem da unidade e o custo.
	var meio := HBoxContainer.new()
	meio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	meio.add_theme_constant_override("separation", 8)
	coluna.add_child(meio)
	var imagem := TextureRect.new()
	imagem.name = "ImagemDaCarta"
	imagem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	imagem.custom_minimum_size = Vector2(TAMANHO_DA_IMAGEM_DA_CARTA, TAMANHO_DA_IMAGEM_DA_CARTA)
	imagem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	imagem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	imagem.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	imagem.texture = _imagem_da_unidade(ficha)
	meio.add_child(imagem)
	_imagens_das_cartas.append(imagem)
	# À direita da imagem: o custo e, embaixo dele, o multiplicador (#280).
	var direita := VBoxContainer.new()
	direita.mouse_filter = Control.MOUSE_FILTER_IGNORE
	direita.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Encostada embaixo: o multiplicador fica na parte de baixo da carta e o centro dela, onde o jogador
	# toca, não cai em botão nenhum.
	direita.alignment = BoxContainer.ALIGNMENT_END
	direita.add_theme_constant_override("separation", 0)
	meio.add_child(direita)
	var detalhe := _rotulo_de_dentro("Detalhe", TAMANHO_DO_DETALHE_DA_CARTA, direita)
	detalhe.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	detalhe.autowrap_mode = TextServer.AUTOWRAP_OFF
	detalhe.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detalhe.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_montar_o_multiplicador(indice, direita, dono)
	# Os três status, um em cada terço.
	var status := HBoxContainer.new()
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_child(status)
	var rotulos: Array = [detalhe]
	for k in NOMES_DOS_STATUS.size():
		var parte := HBoxContainer.new()
		parte.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		parte.alignment = BoxContainer.ALIGNMENT_CENTER
		parte.add_theme_constant_override("separation", 4)
		status.add_child(parte)
		var icone := IconeDaCarta.new(FORMAS_DOS_STATUS[k], TAMANHO_DO_ICONE_DO_STATUS)
		icone.name = "IconeDoStatus%d" % k
		icone.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		parte.add_child(icone)
		var numero := _rotulo_de_dentro(NOMES_DOS_STATUS[k], TAMANHO_DOS_STATUS_DA_CARTA, parte)
		numero.autowrap_mode = TextServer.AUTOWRAP_OFF
		rotulos.append(numero)
	_rotulos_das_cartas.append(rotulos)
	var evolucao := EvolucaoDaCarta.new(carta, indice, normal, dono, COR_DO_PRECO_SEM_OURO)
	evolucao.tocada.connect(_abrir_a_janela.bind(indice))
	_evolucoes_das_cartas.append(evolucao)
	carta.pressed.connect(_ao_tocar_na_carta.bind(indice))
	return carta


## O multiplicador da carta `indice` (#280): − ×N +, em fila, à esquerda. Os botões têm a altura da seta de
## evoluir ou mais e pegam o toque (o toque neles não chega à carta); o número não pega.
## Nomes únicos: `%MenosDaCarta<i>`, `%MultiplicadorDaCarta<i>`, `%MaisDaCarta<i>`.
func _montar_o_multiplicador(indice: int, pai: Control, dono: Node) -> void:
	var fila := HBoxContainer.new()
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_theme_constant_override("separation", 4)
	pai.add_child(fila)
	var menos := _botao_do_multiplicador("MenosDaCarta%d" % indice, TEXTO_DO_MENOS, fila, dono)
	menos.pressed.connect(_ao_mudar_o_multiplicador.bind(indice, -1))
	var numero := Label.new()
	numero.name = "MultiplicadorDaCarta%d" % indice
	numero.unique_name_in_owner = true
	numero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	numero.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	numero.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	numero.custom_minimum_size.x = LARGURA_DO_NUMERO_DO_MULTIPLICADOR
	numero.add_theme_font_size_override("font_size", TAMANHO_DO_TEXTO_DO_MULTIPLICADOR)
	numero.add_theme_color_override("font_color", COR_DO_TEXTO_DA_CARTA)
	fila.add_child(numero)
	numero.owner = dono
	var mais := _botao_do_multiplicador("MaisDaCarta%d" % indice, TEXTO_DO_MAIS, fila, dono)
	mais.pressed.connect(_ao_mudar_o_multiplicador.bind(indice, 1))
	_multiplicadores.append(MULTIPLICADOR_MINIMO)
	_botoes_do_menos.append(menos)
	_botoes_do_mais.append(mais)
	_rotulos_do_multiplicador.append(numero)
	_mostrar_o_multiplicador(indice)


func _botao_do_multiplicador(nome: String, texto: String, pai: Control, dono: Node) -> Button:
	var botao := PecasDePainel.botao(nome, texto, ALTURA_DO_BOTAO_DO_MULTIPLICADOR,
			TAMANHO_DO_TEXTO_DO_MULTIPLICADOR, pai, dono)
	botao.custom_minimum_size.x = LARGURA_DO_BOTAO_DO_MULTIPLICADOR
	# A margem de dentro do tema (32 px de cada lado) não deixa o sinal caber num botão pequeno.
	for estado in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		var estilo: StyleBox = botao.get_theme_stylebox(estado, "Button").duplicate()
		estilo.set_content_margin_all(MARGEM_DE_DENTRO_DO_MULTIPLICADOR)
		botao.add_theme_stylebox_override(estado, estilo)
	return botao


## Um botão só tem uma fonte: o `text` guarda as duas linhas, sem aparecer, e dois rótulos
## desenham a ação (maior) e o destino ou motivo (menor).
func _texto_em_duas_linhas(botao: Button) -> void:
	_esconder_o_texto_do_botao(botao)
	var margem := PecasDePainel.margem(MARGEM_DO_TEXTO_DO_COMPRAR, botao)
	margem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var coluna := VBoxContainer.new()
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.alignment = BoxContainer.ALIGNMENT_CENTER
	coluna.add_theme_constant_override("separation", 0)
	margem.add_child(coluna)
	_acao_do_comprar = _rotulo_de_dentro("Acao", TAMANHO_DO_BOTAO, coluna)
	_destino_do_comprar = _rotulo_de_dentro("Detalhe", TAMANHO_DO_DESTINO_DO_COMPRAR, coluna)


## O `text` do botão fica guardado, sem aparecer e sem mexer na altura: sem quebra, cortado, pequeno
## e transparente. Quem desenha são os rótulos de dentro.
func _esconder_o_texto_do_botao(botao: Button) -> void:
	botao.autowrap_mode = TextServer.AUTOWRAP_OFF
	botao.clip_text = true
	botao.add_theme_font_size_override("font_size", 10)
	for cor in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color",
			"font_hover_pressed_color", "font_disabled_color"]:
		botao.add_theme_color_override(cor, Color(0, 0, 0, 0))


## Um rótulo que desenha parte do texto de um botão (carta, Treinar tropa): centrado, quebrando por
## palavra, sem pegar o toque.
func _rotulo_de_dentro(nome: String, tamanho: int, pai: Control) -> Label:
	var rotulo := Label.new()
	rotulo.name = nome
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo.add_theme_font_size_override("font_size", tamanho)
	rotulo.add_theme_color_override("font_color", COR_DO_TEXTO_DA_CARTA)
	pai.add_child(rotulo)
	return rotulo


func _botao(nome: String, texto: String, pai: Control, dono: Node) -> Button:
	var botao := PecasDePainel.botao(nome, texto, ALTURA_DO_BOTAO, TAMANHO_DO_BOTAO, pai, dono)
	botao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return botao
