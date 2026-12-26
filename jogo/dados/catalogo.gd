class_name Catalogo
extends RefCounted
## Porta de entrada das fichas de dados. As regras recebem fichas prontas: as dos arquivos com o
## balanceamento (`dados/balanceamento.tres`) aplicado. Só quem monta a partida (ou um teste) chama
## o catálogo.

const TROPAS: Array[StringName] = [&"infantaria", &"arqueiro", &"cavalaria"]
const INIMIGOS: Array[StringName] = [
	&"fraco_infantaria_1", &"fraco_infantaria_2", &"fraco_infantaria_3",
	&"fraco_arqueiro_1", &"fraco_arqueiro_2", &"fraco_arqueiro_3",
	&"fraco_cavalaria_1", &"fraco_cavalaria_2", &"fraco_cavalaria_3",
]

const FASES: Array[StringName] = [&"praia_de_troia"]
## Os chefes (#278).
const CHEFES: Array[StringName] = [&"aquiles"]
## Os heróis do jogador (#277).
const HEROIS: Array[StringName] = [&"heitor"]

const _PASTA_TROPAS := "res://dados/unidades/%s.tres"
const _PASTA_INIMIGOS := "res://dados/inimigos/%s.tres"
const _PASTA_HEROIS := "res://dados/herois/%s.tres"
const _TORRE := "res://dados/torres/torre.tres"
const _CATAPULTA := "res://dados/torres/catapulta.tres"
const _PASTA_FASES := "res://dados/fases/%s.tres"
const _BALANCEAMENTO := "res://dados/balanceamento.tres"

## Caminho da ficha base → `WeakRef` da ficha pronta: enquanto alguém usa a ficha pronta, o catálogo
## entrega a mesma (a fase e as telas usam a mesma ficha); quando ninguém mais a usa, ela some e é
## refeita do arquivo, como o cache de recursos do Godot faz com o `load`.
static var _prontas := {}


## Ficha de uma tropa do jogador ou de um inimigo, ou nulo se o id não existe.
static func unidade(id: StringName) -> FichaUnidade:
	if TROPAS.has(id):
		return _unidade_pronta(_PASTA_TROPAS % id)
	if INIMIGOS.has(id):
		return _unidade_pronta(_PASTA_INIMIGOS % id)
	if CHEFES.has(id):
		return _unidade_pronta(_PASTA_INIMIGOS % id)
	if HEROIS.has(id):
		return _unidade_pronta(_PASTA_HEROIS % id)
	return null


static func torre() -> FichaTorre:
	return _torre_pronta(_TORRE)


## A catapulta (#275), o segundo tipo de torre.
static func catapulta() -> FichaTorre:
	return _torre_pronta(_CATAPULTA)


## Ficha de uma fase, ou nulo se o id não existe. A torre, os inimigos das ondas e as tropas dos
## presets vêm prontos.
static func fase(id: StringName) -> FichaFase:
	if not FASES.has(id):
		return null
	return _pronta(_PASTA_FASES % id, func(base: Resource) -> Resource: return _fase_pronta(base)) as FichaFase


static func balanceamento() -> FichaBalanceamento:
	return load(_BALANCEAMENTO) as FichaBalanceamento


static func _pronta(caminho: String, aprontar: Callable) -> Resource:
	var guardada: WeakRef = _prontas.get(caminho)
	var pronta: Resource = guardada.get_ref() if guardada != null else null
	if pronta == null:
		pronta = aprontar.call(load(caminho))
		_prontas[caminho] = weakref(pronta)
	return pronta


static func _unidade_pronta(caminho: String) -> FichaUnidade:
	return _pronta(caminho, func(base: Resource) -> Resource: return balanceamento().unidade(base)) as FichaUnidade


static func _torre_pronta(caminho: String) -> FichaTorre:
	return _pronta(caminho, func(base: Resource) -> Resource: return balanceamento().torre(base)) as FichaTorre


static func _fase_pronta(base: FichaFase) -> FichaFase:
	var pronta := base.duplicate() as FichaFase
	pronta.dano_com_vantagem = balanceamento().dano_com_vantagem
	pronta.dano_com_desvantagem = balanceamento().dano_com_desvantagem
	pronta.torre = _torre_pronta(base.torre.resource_path)
	var outras: Array[FichaTorre] = []
	for outra in base.outras_torres:
		outras.append(_torre_pronta(outra.resource_path))
	pronta.outras_torres = outras
	if base.heroi != null:
		pronta.heroi = _unidade_pronta(base.heroi.resource_path)
	var ondas: Array[FichaOnda] = []
	for onda in base.ondas:
		var nova := onda.duplicate() as FichaOnda
		var grupos: Array[FichaGrupoDeOnda] = []
		for grupo in onda.grupos:
			var novo := grupo.duplicate() as FichaGrupoDeOnda
			novo.inimigo = _unidade_pronta(grupo.inimigo.resource_path)
			grupos.append(novo)
		nova.grupos = grupos
		ondas.append(nova)
	pronta.ondas = ondas
	var presets: Array[FichaPreset] = []
	for preset in base.presets:
		var novo := preset.duplicate() as FichaPreset
		var unidades: Array[FichaUnidade] = []
		for unidade_do_preset in preset.unidades:
			unidades.append(_unidade_pronta(unidade_do_preset.resource_path))
		novo.unidades = unidades
		presets.append(novo)
	pronta.presets = presets
	return pronta
