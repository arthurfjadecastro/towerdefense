class_name EvolucoesDasTropas
extends RefCounted
## Evolução das tropas do jogador (#273, GDD §7.7): o nível de cada linha (0 sem evolução) e as fichas
## evoluídas. A evolução da vez exige a era seguinte à do nível (a 1ª, a era 2; a 2ª, a era 3), custa o
## Ouro da ficha (`custos_das_evolucoes`) e vale para a linha toda: as unidades em campo trocam de ficha,
## com a vida na mesma proporção, e as compras seguintes saem com a ficha evoluída.
## A ficha evoluída tem a vida, o ataque e a defesa da evolução na ficha (`vidas_das_evolucoes` e as outras
## duas) ou, sem eles, os da base vezes (1 + ganho)^n, a Comida vezes
## (1 + aumento)^n, arredondada, `nivel` = 1 + n, o bloqueio e o nome da evolução. O `id` não muda.

## Sobe a cada evolução: quem guarda contas feitas com as fichas (a tela) sabe quando refazer.
var versao := 0

var _fase: FichaFase
var _economia: Economia
var _registro: Registro
var _eventos: Eventos
## Linha → nível (0, 1, 2…).
var _niveis := {}
## Id → ficha base (a primeira sem evolução vista com esse id).
var _bases := {}
## "id:nível" → ficha evoluída, feita uma vez.
var _evoluidas := {}


func _init(fase: FichaFase, economia: Economia, registro: Registro, eventos: Eventos) -> void:
	_fase = fase
	_economia = economia
	_registro = registro
	_eventos = eventos


func nivel_da_linha(linha: FichaUnidade.Linha) -> int:
	return _niveis.get(linha, 0)


## A ficha da linha de `ficha` no nível atual dela (a própria, sem evolução ou para inimigo).
func ficha_atual(ficha: FichaUnidade) -> FichaUnidade:
	if ficha.lado != FichaUnidade.Lado.JOGADOR:
		return ficha
	return _no_nivel(ficha, nivel_da_linha(ficha.linha))


## A lista com cada ficha no nível atual da linha dela, na ordem.
func atuais(fichas: Array[FichaUnidade]) -> Array[FichaUnidade]:
	var lista: Array[FichaUnidade] = []
	for ficha in fichas:
		lista.append(ficha_atual(ficha))
	return lista


## A ficha da próxima evolução da linha de `ficha`, ou nula se não há.
func proxima_ficha(ficha: FichaUnidade) -> FichaUnidade:
	var nivel := nivel_da_linha(ficha.linha)
	if nivel >= _base_de(ficha).custos_das_evolucoes.size():
		return null
	return _no_nivel(ficha, nivel + 1)


## Ouro da próxima evolução da linha de `ficha`; -1 se não há.
func custo_da_evolucao(ficha: FichaUnidade) -> int:
	var custos := _base_de(ficha).custos_das_evolucoes
	var nivel := nivel_da_linha(ficha.linha)
	return custos[nivel] if nivel < custos.size() else -1


## Por que `evoluir` recusaria agora, nesta ordem: nível máximo, era insuficiente e sem Ouro.
func recusa_de_evoluir(ficha: FichaUnidade, era: int) -> StringName:
	var custo := custo_da_evolucao(ficha)
	if ficha.lado != FichaUnidade.Lado.JOGADOR or custo < 0:
		return Recusa.NIVEL_MAXIMO
	if era < nivel_da_linha(ficha.linha) + 2:
		return Recusa.ERA_INSUFICIENTE
	if not _economia.pode_pagar_ouro(custo):
		return Recusa.SEM_OURO
	return Recusa.NENHUMA


## Paga e sobe a linha de `ficha` um nível; troca a ficha das unidades dela em campo. Devolve uma `Recusa`.
func evoluir(ficha: FichaUnidade, era: int, tropas: Array[Tropa]) -> StringName:
	var recusa := recusa_de_evoluir(ficha, era)
	if recusa != Recusa.NENHUMA:
		return recusa
	var custo := custo_da_evolucao(ficha)
	var pagou := _economia.pagar_ouro(custo)
	assert(pagou, "o Ouro foi conferido antes: cobre o custo")
	_niveis[ficha.linha] = nivel_da_linha(ficha.linha) + 1
	versao += 1
	for tropa in tropas:
		for unidade in tropa.unidades:
			if unidade.ficha.lado == FichaUnidade.Lado.JOGADOR and not unidade.ficha.heroi and unidade.ficha.linha == ficha.linha:
				var nova := ficha_atual(unidade.ficha)
				unidade.vida = unidade.vida / unidade.ficha.vida * nova.vida
				unidade.ficha = nova
	_registro.registrar_evolucao_de_tropa(custo)
	_eventos.emitir(Evento.Tipo.TROPA_EVOLUIDA, 0, -1, ficha.linha)
	return Recusa.NENHUMA


## A base de `ficha`: ela mesma sem evolução (guardada pelo id na primeira vez), ou a guardada.
func _base_de(ficha: FichaUnidade) -> FichaUnidade:
	if ficha.nivel <= 1:
		if not _bases.has(ficha.id):
			_bases[ficha.id] = ficha
		return ficha
	return _bases[ficha.id]


func _no_nivel(ficha: FichaUnidade, nivel: int) -> FichaUnidade:
	var base := _base_de(ficha)
	if nivel == 0:
		return ficha if ficha.nivel <= 1 else base
	var chave := "%s:%d" % [base.id, nivel]
	if not _evoluidas.has(chave):
		_evoluidas[chave] = _evoluir_a_ficha(base, nivel)
	return _evoluidas[chave]


func _evoluir_a_ficha(base: FichaUnidade, nivel: int) -> FichaUnidade:
	var nova := base.duplicate() as FichaUnidade
	var fator := pow(1.0 + _fase.ganho_por_evolucao_de_tropa, nivel)
	nova.vida = _da_evolucao(base.vidas_das_evolucoes, nivel, base.vida * fator)
	nova.ataque = _da_evolucao(base.ataques_das_evolucoes, nivel, base.ataque * fator)
	nova.defesa = _da_evolucao(base.defesas_das_evolucoes, nivel, base.defesa * fator)
	nova.custo_comida = roundi(base.custo_comida * pow(1.0 + _fase.aumento_de_comida_por_evolucao_de_tropa, nivel))
	nova.nivel = base.nivel + nivel
	if nivel - 1 < base.bloqueios_das_evolucoes.size():
		nova.bloqueio = base.bloqueios_das_evolucoes[nivel - 1]
	if nivel - 1 < base.nomes_das_evolucoes.size():
		nova.nome = base.nomes_das_evolucoes[nivel - 1]
	return nova


## O valor da evolução `nivel` na lista da ficha; sem ele, `sem_valor`.
func _da_evolucao(valores: PackedFloat32Array, nivel: int, sem_valor: float) -> float:
	return valores[nivel - 1] if nivel - 1 < valores.size() else sem_valor
