class_name Registro
extends RefCounted
## O que aconteceu na partida, para conferir e comparar (desenho do Marco 1, seção 12).

var inimigos_criados := 0
var chegadas_por_rota: Array[int] = []
var vidas_perdidas_por_rota: Array[int] = []
## Índice = número da onda (0 = fora de onda). Cresce conforme a necessidade.
var vidas_perdidas_por_onda: Array[int] = []
## Passo em que cada onda começou, na ordem.
var inicio_das_ondas: Array[int] = []
var antecipacoes := 0
var antecipacoes_por_toque_duplo := 0
## Soma dos passos pulados pelas antecipações.
var passos_antecipados := 0
## Duração da partida em passos.
var passos := 0
## Um `Partida.Estado`.
var resultado := 0
var vidas_no_fim := 0
var estrelas := 0


func _init(numero_de_rotas: int) -> void:
	for _i in numero_de_rotas:
		chegadas_por_rota.append(0)
		vidas_perdidas_por_rota.append(0)


## Soma uma chegada à rota e à onda do inimigo.
func contar_chegada(rota: int, onda: int, vidas: int) -> void:
	chegadas_por_rota[rota] += 1
	vidas_perdidas_por_rota[rota] += vidas
	while vidas_perdidas_por_onda.size() <= onda:
		vidas_perdidas_por_onda.append(0)
	vidas_perdidas_por_onda[onda] += vidas


func como_texto() -> String:
	var linhas: Array[String] = [
		"resultado: %s" % _nome_do_resultado(),
		"estrelas: %d" % estrelas,
		"vidas no fim: %d" % vidas_no_fim,
		"duração em passos: %d" % passos,
		"inimigos criados: %d" % inimigos_criados,
		_linha_de_lista("chegadas por rota", chegadas_por_rota),
		_linha_de_lista("vidas perdidas por rota", vidas_perdidas_por_rota),
		_linha_de_lista("vidas perdidas por onda", vidas_perdidas_por_onda),
		_linha_de_lista("início das ondas em passos", inicio_das_ondas),
		"antecipações: %d" % antecipacoes,
		"antecipações por toque duplo: %d" % antecipacoes_por_toque_duplo,
		"passos antecipados: %d" % passos_antecipados,
	]
	return "\n".join(linhas)


func _nome_do_resultado() -> String:
	match resultado:
		Partida.Estado.VITORIA:
			return "vitória"
		Partida.Estado.DERROTA:
			return "derrota"
	return "em curso"


func _linha_de_lista(titulo: String, lista: Array[int]) -> String:
	var numeros := PackedStringArray()
	for n in lista:
		numeros.append(str(n))
	if numeros.is_empty():
		return "%s:" % titulo
	return "%s: %s" % [titulo, ", ".join(numeros)]
