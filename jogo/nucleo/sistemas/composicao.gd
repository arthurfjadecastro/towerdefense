class_name Composicao
extends RefCounted
## A tropa que o jogador está montando (GDD §5.1), em 10 vagas (#203): a unidade escolhida ocupa a
## primeira vaga livre e remover esvazia só a vaga dela. O saldo não muda durante a montagem: a tela
## mostra o custo acumulado, abatido só ao comprar.

## GDD §5: tropas de 2 a 10 unidades.
## Do arquivo de balanceamento (#264).
static var MINIMO_DE_UNIDADES: int = Catalogo.balanceamento().minimo_de_unidades_por_tropa
static var MAXIMO_DE_UNIDADES: int = Catalogo.balanceamento().maximo_de_unidades_por_tropa
## Por que mais uma unidade não entra (`motivo_de_nao_caber`); vazio quando entra.
const CHEIA := &"cheia"
const SEM_SALDO := &"sem_saldo"
## A tropa em montagem já ocupa todas as vagas do teto de tropas (GDD §6.6).
const SEM_VAGA := &"sem_vaga"
const FICHA_INVALIDA := &"ficha_invalida"

## As unidades das vagas ocupadas, na ordem das vagas e sem os buracos (#203): é o que vai para a
## compra, o custo, o saldo e a validação. Só leitura: cada leitura é uma lista nova.
var unidades: Array[FichaUnidade]:
	get:
		var ocupadas: Array[FichaUnidade] = []
		for ficha in _vagas:
			if ficha != null:
				ocupadas.append(ficha)
		return ocupadas

## Uma posição por vaga (`MAXIMO_DE_UNIDADES`); vaga vazia é `null`. A vaga i é o lugar i do bloco
## quando não há buraco antes dela (as unidades saem sem os buracos).
var _vagas: Array[FichaUnidade] = []


func _init() -> void:
	_vagas.resize(MAXIMO_DE_UNIDADES)


## Cópia das 10 vagas, com `null` nas vazias.
func vagas() -> Array[FichaUnidade]:
	return _vagas.duplicate()


## Ocupa a primeira vaga livre. Falso, sem mudar nada, se está cheia, se a ficha é nula ou não é
## do jogador.
func adicionar(ficha: FichaUnidade) -> bool:
	if not _aceita(ficha):
		return false
	_vagas[_vagas.find(null)] = ficha
	return true


func _aceita(ficha: FichaUnidade) -> bool:
	return _motivo_de_nao_aceitar(unidades, ficha) == &""


## Esvazia a vaga `indice`; as outras não mudam de lugar. Falso, sem mudar nada, se a vaga já está
## vazia ou não existe.
func remover(indice: int) -> bool:
	if indice < 0 or indice >= _vagas.size() or _vagas[indice] == null:
		return false
	_vagas[indice] = null
	return true


## Troca a montagem por `lista` (um preset, a última tropa), da primeira vaga em diante. Falso, sem
## mudar nada, se ela tem mais unidades que vagas ou alguma ficha que `adicionar` recusaria (nula ou
## do inimigo).
func carregar(lista: Array[FichaUnidade]) -> bool:
	if lista.size() > MAXIMO_DE_UNIDADES:
		return false
	for ficha in lista:
		if _motivo_de_nao_aceitar([], ficha) != &"":
			return false
	limpar()
	for i in lista.size():
		_vagas[i] = lista[i]
	return true


## Troca a ficha de cada vaga ocupada pelo que `trocar` devolve para ela (#273: a ficha evoluída da
## linha). As vagas vazias continuam vazias.
func trocar_fichas(trocar: Callable) -> void:
	for i in _vagas.size():
		if _vagas[i] != null:
			_vagas[i] = trocar.call(_vagas[i])


func limpar() -> void:
	_vagas.fill(null)


func quantidade() -> int:
	return MAXIMO_DE_UNIDADES - _vagas.count(null)


func custo() -> int:
	return custo_de(unidades)


func pode_comprar() -> bool:
	return e_valida(unidades)


## Falso quando a tropa está cheia, passaria do teto de tropas (`vagas_no_teto`), ou o saldo não cobre o acumulado
## mais esta unidade (GDD §5.1).
func cabe(ficha: FichaUnidade, saldo_de_comida: int, vagas_no_teto := TetoDeTropas.SEM_LIMITE) -> bool:
	return motivo_de_nao_caber(unidades, ficha, saldo_de_comida, vagas_no_teto) == &""


## Por que mais uma unidade desta ficha não entra em `unidades_` (GDD §5.1): `&""` (entra),
## `CHEIA` (a carta fica desligada), `SEM_VAGA` (o teto de tropas, idem), `SEM_SALDO` (o saldo não cobre o acumulado mais ela: a carta
## fica vermelha) ou `FICHA_INVALIDA` (nula ou do inimigo). Cheia vem antes do saldo.
static func motivo_de_nao_caber(unidades_: Array[FichaUnidade], ficha: FichaUnidade, saldo_de_comida: int,
		vagas_no_teto := TetoDeTropas.SEM_LIMITE) -> StringName:
	var motivo := _motivo_de_nao_aceitar(unidades_, ficha)
	if motivo != &"":
		return motivo
	if unidades_.size() >= vagas_no_teto:
		return SEM_VAGA
	if custo_de(unidades_) + ficha.custo_comida > saldo_de_comida:
		return SEM_SALDO
	return &""


static func _motivo_de_nao_aceitar(unidades_: Array[FichaUnidade], ficha: FichaUnidade) -> StringName:
	if ficha == null or ficha.lado != FichaUnidade.Lado.JOGADOR:
		return FICHA_INVALIDA
	if unidades_.size() >= MAXIMO_DE_UNIDADES:
		return CHEIA
	return &""


## Vale a mesma regra para uma lista pronta (Repetir e presets usam).
static func e_valida(unidades_: Array[FichaUnidade]) -> bool:
	if unidades_.size() < MINIMO_DE_UNIDADES or unidades_.size() > MAXIMO_DE_UNIDADES:
		return false
	for ficha in unidades_:
		if ficha == null or ficha.lado != FichaUnidade.Lado.JOGADOR:
			return false
	return true


## Lista válida cujo custo cabe no saldo: o que Treinar tropa, Repetir e os presets exigem.
static func cabe_no_saldo(unidades_: Array[FichaUnidade], saldo_de_comida: int) -> bool:
	return e_valida(unidades_) and custo_de(unidades_) <= saldo_de_comida


static func custo_de(unidades_: Array[FichaUnidade]) -> int:
	var total := 0
	for ficha in unidades_:
		if ficha != null:
			total += ficha.custo_comida
	return total
