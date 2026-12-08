class_name ArteDaUnidade
extends RefCounted
## As medidas de uma folha de sprites de unidade (#197), do jeito que `tools/arte/empacotar.py` grava
## no `.json`: a célula, o ponto dos pés, a altura visível e, por animação e direção, a folha, o canto
## da primeira célula e quantos quadros tem a linha. Só lê; não desenha.
##
## O que falta na folha não quebra: a animação (ou a direção dela) que falta usa `parado` na mesma
## direção; sem ele, a pose parada da direção (`rotacao`); sem ela, `parado` e depois `rotacao` do sul;
## por fim, a primeira linha que houver. A troca é resolvida uma vez, aqui, numa tabela.

## Os nomes das animações no `.json`, na ordem de `AnimacaoDaUnidade.Estado`.
const NOMES_DOS_ESTADOS := ["parado", "andar", "atacar", "defender", "morrer"]

var celula := Vector2i.ZERO
var pes := Vector2.ZERO
var altura_visivel := 0
## As texturas das folhas, na ordem de `folhas` do `.json` (vazio nos testes que só medem).
var texturas: Array[Texture2D] = []

## Por estado e direção (índice estado * 8 + direção): a linha resolvida.
var _folha := PackedInt32Array()
var _canto := PackedVector2Array()
var _quadros := PackedInt32Array()
var _valida := false


func _init(medidas: Dictionary, as_texturas: Array[Texture2D] = []) -> void:
	texturas = as_texturas
	var lado: Array = medidas.get("celula", [])
	var animacoes: Dictionary = medidas.get("animacoes", {})
	if lado.size() != 2 or animacoes.is_empty():
		return
	celula = Vector2i(int(lado[0]), int(lado[1]))
	var ponto: Array = medidas.get("pes", [celula.x / 2.0, celula.y])
	pes = Vector2(float(ponto[0]), float(ponto[1]))
	altura_visivel = int(medidas.get("altura_visivel", celula.y))
	var reserva := _primeira_linha(animacoes)
	if reserva.is_empty():
		return
	var quantas := NOMES_DOS_ESTADOS.size() * DirecaoDaArte.NOMES.size()
	_folha.resize(quantas)
	_canto.resize(quantas)
	_quadros.resize(quantas)
	for estado in NOMES_DOS_ESTADOS.size():
		for direcao in DirecaoDaArte.NOMES.size():
			var linha := _linha_resolvida(animacoes, NOMES_DOS_ESTADOS[estado], DirecaoDaArte.NOMES[direcao])
			if linha.is_empty():
				linha = reserva
			var i := estado * DirecaoDaArte.NOMES.size() + direcao
			_folha[i] = int(linha.get("folha", 0))
			_canto[i] = Vector2(float(linha.get("x", 0)), float(linha.get("y", 0)))
			_quadros[i] = maxi(1, int(linha.get("quadros", 1)))
	_valida = true


## Falso se as medidas não tinham célula nem nenhuma linha: quem desenha usa a caixa.
func valida() -> bool:
	return _valida


func quadros(estado: int, direcao: int) -> int:
	return _quadros[_indice(estado, direcao)]


func folha(estado: int, direcao: int) -> int:
	return _folha[_indice(estado, direcao)]


## O retângulo do quadro `quadro` (trazido para dentro da linha) na folha.
func regiao(estado: int, direcao: int, quadro: int) -> Rect2:
	var i := _indice(estado, direcao)
	var dentro := clampi(quadro, 0, _quadros[i] - 1)
	return Rect2(_canto[i] + Vector2(dentro * celula.x, 0), Vector2(celula))


## A textura da folha da linha, ou nula sem texturas.
func textura(estado: int, direcao: int) -> Texture2D:
	var i := folha(estado, direcao)
	return texturas[i] if i < texturas.size() else null


func _indice(estado: int, direcao: int) -> int:
	return estado * DirecaoDaArte.NOMES.size() + direcao


static func _linha_resolvida(animacoes: Dictionary, estado: String, direcao: String) -> Dictionary:
	for par in [[estado, direcao], ["parado", direcao], ["rotacao", direcao], ["parado", "south"],
			["rotacao", "south"]]:
		var linha := _linha(animacoes, par[0], par[1])
		if not linha.is_empty():
			return linha
	return {}


static func _linha(animacoes: Dictionary, animacao: String, direcao: String) -> Dictionary:
	var por_direcao = animacoes.get(animacao)
	if not por_direcao is Dictionary:
		return {}
	var linha = (por_direcao as Dictionary).get(direcao)
	return linha if linha is Dictionary else {}


## A primeira linha na ordem do empacotador, para quando nada da direção nem do sul existe.
static func _primeira_linha(animacoes: Dictionary) -> Dictionary:
	for animacao in ["rotacao"] + NOMES_DOS_ESTADOS:
		for direcao in DirecaoDaArte.NOMES:
			var linha := _linha(animacoes, animacao, direcao)
			if not linha.is_empty():
				return linha
	return {}
