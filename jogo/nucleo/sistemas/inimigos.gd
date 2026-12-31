class_name Inimigos
extends RefCounted
## Os inimigos vivos da partida (GDD §10 e §12): criação e movimento na rota e na travessia do castelo.

## Tira o erro de ponto flutuante antes de arredondar (15 × 1,3 = 19,4999…).
const _FOLGA_DO_ARREDONDAMENTO := 0.0001

## Só os vivos, na ordem de criação. A mesma instância a partida inteira: a tela guarda a
## referência, e quem tira um inimigo dela (combate, castelo) tira no lugar.
var vivos: Array[Inimigo] = []

var _mapa: Mapa
var _fase: FichaFase
var _registro: Registro
var _eventos: Eventos
var _proximo_id := 1


func _init(mapa: Mapa, fase: FichaFase, registro: Registro, eventos: Eventos) -> void:
	_mapa = mapa
	_fase = fase
	_registro = registro
	_eventos = eventos


## O multiplicador da vida, do ataque e da defesa do inimigo da onda `onda` (#264): 1 na primeira e
## fora de onda (0), mais `aumento_por_onda` a cada onda depois dela.
static func fator_da_onda(fase: FichaFase, onda: int) -> float:
	return 1.0 + fase.aumento_por_onda * maxi(onda - 1, 0)


## A Comida que o inimigo da onda `onda` rende no abate (#264): a da ficha até a onda anterior a
## `primeira_onda_do_aumento_de_comida` e fora de onda; dali em diante, mais `aumento_de_comida_por_onda`
## a cada onda, somado, arredondada ao inteiro mais próximo (o meio para cima).
static func comida_do_abate(fase: FichaFase, ficha: FichaUnidade, onda: int) -> int:
	var primeira := fase.primeira_onda_do_aumento_de_comida
	if ficha.chefe or primeira <= 0 or onda < primeira:
		return ficha.comida_por_abate
	var fator := 1.0 + fase.aumento_de_comida_por_onda * (onda - primeira + 1)
	return floori(ficha.comida_por_abate * fator + 0.5 + _FOLGA_DO_ARREDONDAMENTO)


## Fora de um bloco de onda: marcha na velocidade da própria ficha. Nulo, sem gastar id, se a rota
## não existe. `onda` 0 = fora de onda.
func criar(ficha: FichaUnidade, rota: int, onda: int = 0) -> Inimigo:
	if rota < 0 or rota >= _mapa.rotas.size():
		return null
	var inimigo := Inimigo.new()
	inimigo.id = _proximo_id
	_proximo_id += 1
	inimigo.ficha = ficha
	inimigo.rota = rota
	inimigo.s = 0.0
	inimigo.onda = maxi(onda, 0)
	# O chefe (#278) tem força fixa.
	var fator := 1.0 if ficha.chefe else fator_da_onda(_fase, inimigo.onda)
	inimigo.vida_maxima = ficha.vida * fator
	inimigo.vida = inimigo.vida_maxima
	inimigo.ataque = ficha.ataque * fator
	inimigo.defesa = ficha.defesa * fator
	vivos.append(inimigo)
	_registro.registrar_inimigo_criado()
	_eventos.emitir(Evento.Tipo.INIMIGO_ENTROU, inimigo.id, rota, 0)
	return inimigo


## Num bloco de onda (#207, decisão #240): marcha a vida toda na velocidade do bloco. Nulo, sem
## gastar id, se a rota não existe.
func criar_em_bloco(ficha: FichaUnidade, rota: int, onda: int, velocidade_do_bloco: float,
		bloco := -1) -> Inimigo:
	var inimigo := criar(ficha, rota, onda)
	if inimigo != null:
		inimigo.marchar_em_bloco(velocidade_do_bloco)
		inimigo.bloco = bloco
	return inimigo


## O chefe vivo com `furia_abaixo_de` da vida ou menos entra em fúria, uma vez.
func enfurecer() -> void:
	for inimigo in vivos:
		var ficha := inimigo.ficha
		if ficha.furia_abaixo_de <= 0.0 or inimigo.em_furia or inimigo.vida <= 0.0:
			continue
		if inimigo.vida <= inimigo.vida_maxima * ficha.furia_abaixo_de:
			inimigo.em_furia = true
			inimigo.ataque *= ficha.ataque_em_furia
			_eventos.emitir(Evento.Tipo.CHEFE_EM_FURIA, inimigo.id, inimigo.rota)


## A vida que volta neste passo a cada inimigo vivo com `regeneracao_por_segundo` na ficha (pedido do John
## em 21/12/2026, para o Aquiles): a regeneração dividida pelos passos do segundo, até a vida máxima, também
## no meio da luta, como a do Heitor (`Heroi._regenerar`).
func regenerar() -> void:
	for inimigo in vivos:
		var por_segundo := inimigo.ficha.regeneracao_em_furia if inimigo.em_furia else inimigo.ficha.regeneracao_por_segundo
		if por_segundo > 0.0 and inimigo.vida > 0.0 and inimigo.vida < inimigo.vida_maxima:
			inimigo.vida = minf(inimigo.vida_maxima, inimigo.vida + por_segundo / Relogio.PASSOS_POR_SEGUNDO)


## Um passo na rota e, depois dela, na travessia até o portão: o s não para no fim da rota. Na
## velocidade de marcha (a do bloco em que entrou, decisão #240). O bloqueado não anda (GDD §11), nem
## o arqueiro com uma unidade na mira (§11.4); quem está fora do caminho é movido pelo `Combate`.
func mover() -> void:
	for inimigo in vivos:
		if inimigo.bloqueador != 0 or inimigo.fora_da_rota or inimigo.mira != 0:
			continue
		inimigo.s += inimigo.velocidade_de_marcha() * _fase.velocidade_base * Relogio.DURACAO_DO_PASSO
