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
## Inimigos mortos e o que a economia recebeu, por fonte (GDD §4).
var abates := 0
var comida_por_tempo := 0
var ouro_por_tempo := 0
var comida_por_abate := 0
var ouro_por_abate := 0
var comida_por_retorno := 0
var comida_por_antecipacao := 0
var ouro_por_antecipacao := 0
## Compras de tropas (GDD §5.1), por origem, e o que custaram.
var tropas_compradas := 0
var compras_por_montagem := 0
var compras_por_repetir := 0
var compras_por_preset := 0
## Infantaria, arqueiro e cavalaria, na ordem de `FichaUnidade.Linha`.
var unidades_compradas_por_linha: Array[int] = [0, 0, 0]
var comida_gasta_em_tropas := 0
## Bandeira movida e tropas mandadas para outro ponto (GDD §5.2 e §5.3).
var movimentos_da_bandeira := 0
var ordens_de_movimento := 0
## Duração da partida em passos.
var passos := 0
## Um `Partida.Estado`.
var resultado := 0
var vidas_no_fim := 0
var estrelas := 0
## Combate (GDD §11), uma posição por `Fonte.Tipo` (infantaria, arqueiro, cavalaria e torre). O
## dano é o que de fato saiu da vida dos inimigos; o abate conta para a fonte do último dano.
var dano_por_fonte: Array[float] = []
var abates_por_fonte: Array[int] = []
## Unidades do jogador mortas, pela linha delas e pela linha do inimigo do último dano.
var unidades_perdidas_por_linha: Array[int] = [0, 0, 0]
var unidades_perdidas_por_linha_do_inimigo: Array[int] = [0, 0, 0]


func _init(numero_de_rotas: int) -> void:
	for _i in numero_de_rotas:
		chegadas_por_rota.append(0)
		vidas_perdidas_por_rota.append(0)
	for _i in Fonte.QUANTIDADE:
		dano_por_fonte.append(0.0)
		abates_por_fonte.append(0)


## Soma uma chegada à rota e à onda do inimigo.
func contar_chegada(rota: int, onda: int, vidas: int) -> void:
	chegadas_por_rota[rota] += 1
	vidas_perdidas_por_rota[rota] += vidas
	while vidas_perdidas_por_onda.size() <= onda:
		vidas_perdidas_por_onda.append(0)
	vidas_perdidas_por_onda[onda] += vidas


## Dano que de fato saiu da vida de um inimigo; de `Fonte.Tipo.NENHUMA`, em nenhuma posição.
func contar_dano_por_fonte(fonte: Fonte.Tipo, dano: float) -> void:
	if fonte != Fonte.Tipo.NENHUMA:
		dano_por_fonte[fonte] += dano


## Abate pela fonte do último dano; de `Fonte.Tipo.NENHUMA`, em nenhuma posição. O total de
## abates é contado pela `Economia`, junto com a recompensa.
func contar_abate_por_fonte(fonte: Fonte.Tipo) -> void:
	if fonte != Fonte.Tipo.NENHUMA:
		abates_por_fonte[fonte] += 1


## Unidade perdida, pela linha dela e pela do inimigo do último dano (-1: nenhuma).
func contar_unidade_perdida(linha: int, linha_do_inimigo: int) -> void:
	unidades_perdidas_por_linha[linha] += 1
	if linha_do_inimigo >= 0:
		unidades_perdidas_por_linha_do_inimigo[linha_do_inimigo] += 1


## Conta uma compra de tropa aceita. `origem` é `&"montagem"`, `&"repetir"` ou `&"preset"`.
func registrar_compra(unidades: Array[FichaUnidade], origem: StringName, custo: int) -> void:
	match origem:
		&"montagem":
			compras_por_montagem += 1
		&"repetir":
			compras_por_repetir += 1
		&"preset":
			compras_por_preset += 1
		_:
			push_error("origem de compra desconhecida: %s" % origem)
			return
	tropas_compradas += 1
	comida_gasta_em_tropas += custo
	for ficha in unidades:
		unidades_compradas_por_linha[ficha.linha] += 1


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
		"abates: %d" % abates,
		"comida por tempo: %d" % comida_por_tempo,
		"ouro por tempo: %d" % ouro_por_tempo,
		"comida por abate: %d" % comida_por_abate,
		"ouro por abate: %d" % ouro_por_abate,
		"comida por retorno: %d" % comida_por_retorno,
		"comida por antecipação: %d" % comida_por_antecipacao,
		"ouro por antecipação: %d" % ouro_por_antecipacao,
		"tropas compradas: %d" % tropas_compradas,
		"compras por montagem: %d" % compras_por_montagem,
		"compras por repetir: %d" % compras_por_repetir,
		"compras por preset: %d" % compras_por_preset,
		_linha_de_lista("unidades compradas por linha", unidades_compradas_por_linha),
		"comida gasta em tropas: %d" % comida_gasta_em_tropas,
		"movimentos da bandeira: %d" % movimentos_da_bandeira,
		"ordens de movimento: %d" % ordens_de_movimento,
		_linha_de_dano("dano por fonte", dano_por_fonte),
		_linha_de_lista("abates por fonte", abates_por_fonte),
		_linha_de_lista("unidades perdidas por linha", unidades_perdidas_por_linha),
		_linha_de_lista("unidades perdidas por linha do inimigo", unidades_perdidas_por_linha_do_inimigo),
	]
	return "\n".join(linhas)


func _nome_do_resultado() -> String:
	match resultado:
		Partida.Estado.VITORIA:
			return "vitória"
		Partida.Estado.DERROTA:
			return "derrota"
	return "em curso"


## Uma casa decimal, ponto como separador.
func _linha_de_dano(titulo: String, lista: Array[float]) -> String:
	var numeros := PackedStringArray()
	for n in lista:
		numeros.append("%.1f" % n)
	return "%s: %s" % [titulo, ", ".join(numeros)]


func _linha_de_lista(titulo: String, lista: Array[int]) -> String:
	var numeros := PackedStringArray()
	for n in lista:
		numeros.append(str(n))
	if numeros.is_empty():
		return "%s:" % titulo
	return "%s: %s" % [titulo, ", ".join(numeros)]
