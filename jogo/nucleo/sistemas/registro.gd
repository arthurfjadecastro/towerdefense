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
## A composição de cada compra, na ordem (o roteiro de teste pede, para a H-01): quantas de cada
## linha, como `2I+1A` (I, A e C: infantaria, arqueiro e cavalaria).
var composicao_das_compras: Array[String] = []
var comida_gasta_em_tropas := 0
## Tropas mandadas para outro ponto (GDD §5.3).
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
## O herói (#277): o dano e os abates dele (fora das listas por fonte), as quedas, as vezes que voltou,
## e o Favor recebido por tempo e o gasto em revivê-lo.
var dano_do_heroi := 0.0
var abates_do_heroi := 0
var quedas_do_heroi := 0
var revividas_do_heroi := 0
var favor_por_tempo := 0
var favor_gasto := 0
## Torres construídas e evoluções compradas (GDD §9), e o Ouro gasto nas duas coisas.
var torres_construidas := 0
var evolucoes_de_torre := 0
var ouro_gasto_em_torres := 0
## Eras do castelo compradas (#272) e o Ouro gasto nelas.
var evolucoes_de_era := 0
var ouro_gasto_em_eras := 0
var ampliacoes_do_teto := 0
var ouro_gasto_em_tetos := 0
## Evoluções de tropa compradas (#273) e o Ouro gasto nelas.
var evolucoes_de_tropa := 0
var ouro_gasto_em_evolucoes_de_tropa := 0
## Bloqueio (GDD §11.3, hipótese H-05), por onda do inimigo (índice = número da onda, 0 = fora de
## onda; cresce conforme a necessidade): inimigos que atacaram sem estar bloqueados (decisão #64)
## e passagens por uma tropa sem serem bloqueados por ela.
var atacaram_sem_bloqueio_por_onda: Array[int] = []
var passaram_sem_bloqueio_por_onda: Array[int] = []


func _init(numero_de_rotas: int) -> void:
	for _i in numero_de_rotas:
		chegadas_por_rota.append(0)
		vidas_perdidas_por_rota.append(0)
	for _i in Fonte.QUANTIDADE:
		dano_por_fonte.append(0.0)
		abates_por_fonte.append(0)


## Soma uma chegada à rota e à onda do inimigo.
func registrar_chegada(rota: int, onda: int, vidas: int) -> void:
	chegadas_por_rota[rota] += 1
	vidas_perdidas_por_rota[rota] += vidas
	while vidas_perdidas_por_onda.size() <= onda:
		vidas_perdidas_por_onda.append(0)
	vidas_perdidas_por_onda[onda] += vidas


## Dano que de fato saiu da vida de um inimigo; de `Fonte.Tipo.NENHUMA`, em nenhuma posição; do
## herói, no dano dele.
func registrar_dano_por_fonte(fonte: Fonte.Tipo, dano: float) -> void:
	if fonte == Fonte.Tipo.HEROI:
		dano_do_heroi += dano
	elif fonte != Fonte.Tipo.NENHUMA:
		dano_por_fonte[fonte] += dano


## Abate pela fonte do último dano; de `Fonte.Tipo.NENHUMA`, em nenhuma posição. O total de
## abates é contado pela `Economia`, junto com a recompensa.
func registrar_abate_por_fonte(fonte: Fonte.Tipo) -> void:
	if fonte == Fonte.Tipo.HEROI:
		abates_do_heroi += 1
	elif fonte != Fonte.Tipo.NENHUMA:
		abates_por_fonte[fonte] += 1


func registrar_queda_do_heroi() -> void:
	quedas_do_heroi += 1


func registrar_heroi_revivido(favor: int) -> void:
	revividas_do_heroi += 1
	favor_gasto += favor


## Um inimigo que atacou sem estar bloqueado (decisão #64), na onda dele.
func registrar_ataque_sem_bloqueio(onda: int) -> void:
	_somar_na_onda(atacaram_sem_bloqueio_por_onda, onda)


## Um inimigo que passou por uma tropa sem ser bloqueado por ela, na onda dele.
func registrar_passagem_sem_bloqueio(onda: int) -> void:
	_somar_na_onda(passaram_sem_bloqueio_por_onda, onda)


static func _somar_na_onda(lista: Array[int], onda: int) -> void:
	while lista.size() <= onda:
		lista.append(0)
	lista[onda] += 1


## Unidade perdida, pela linha dela e pela do inimigo do último dano (-1: nenhuma).
func registrar_unidade_perdida(linha: int, linha_do_inimigo: int) -> void:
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
	var desta: Array[int] = [0, 0, 0]
	for ficha in unidades:
		unidades_compradas_por_linha[ficha.linha] += 1
		desta[ficha.linha] += 1
	var partes := PackedStringArray()
	for linha in desta.size():
		if desta[linha] > 0:
			partes.append("%d%s" % [desta[linha], "IAC"[linha]])
	composicao_das_compras.append("+".join(partes))


## Conta um inimigo que entrou na partida.
func registrar_inimigo_criado() -> void:
	inimigos_criados += 1


## Conta uma onda antecipada que de fato pulou `passos` passos.
func registrar_antecipacao(passos: int, por_toque_duplo: bool) -> void:
	antecipacoes += 1
	if por_toque_duplo:
		antecipacoes_por_toque_duplo += 1
	passos_antecipados += passos


func registrar_inicio_de_onda(passo: int) -> void:
	inicio_das_ondas.append(passo)


func registrar_ordem_de_movimento() -> void:
	ordens_de_movimento += 1


func registrar_torre_construida(custo: int) -> void:
	torres_construidas += 1
	ouro_gasto_em_torres += custo


func registrar_evolucao_de_torre(custo: int) -> void:
	evolucoes_de_torre += 1
	ouro_gasto_em_torres += custo


## `final` é um `Partida.Estado`.
func registrar_evolucao_de_era(custo: int) -> void:
	evolucoes_de_era += 1
	ouro_gasto_em_eras += custo


func registrar_ampliacao_do_teto(custo: int) -> void:
	ampliacoes_do_teto += 1
	ouro_gasto_em_tetos += custo


func registrar_evolucao_de_tropa(custo: int) -> void:
	evolucoes_de_tropa += 1
	ouro_gasto_em_evolucoes_de_tropa += custo


func registrar_fim(final: int, vidas: int, passos_rodados: int, estrelas_: int) -> void:
	resultado = final
	vidas_no_fim = vidas
	passos = passos_rodados
	estrelas = estrelas_


## As receitas da `Economia`, já sem negativos.
func registrar_renda_por_tempo(de_comida: int, de_ouro: int, de_favor: int = 0) -> void:
	comida_por_tempo += de_comida
	ouro_por_tempo += de_ouro
	favor_por_tempo += de_favor


## Um inimigo morto e a recompensa dele.
func registrar_abate(de_comida: int, de_ouro: int) -> void:
	abates += 1
	comida_por_abate += de_comida
	ouro_por_abate += de_ouro


func registrar_retorno(de_comida: int) -> void:
	comida_por_retorno += de_comida


func registrar_premio_de_antecipacao(de_comida: int, de_ouro: int) -> void:
	comida_por_antecipacao += de_comida
	ouro_por_antecipacao += de_ouro


## Pares [título, valor em texto], na ordem de `como_texto()`. Lista vazia vira valor vazio.
func linhas() -> Array:
	return [
		["resultado", _nome_do_resultado()],
		["estrelas", str(estrelas)],
		["vidas no fim", str(vidas_no_fim)],
		["duração em passos", str(passos)],
		["inimigos criados", str(inimigos_criados)],
		["chegadas por rota", _lista_em_texto(chegadas_por_rota)],
		["vidas perdidas por rota", _lista_em_texto(vidas_perdidas_por_rota)],
		["vidas perdidas por onda", _lista_em_texto(vidas_perdidas_por_onda)],
		["início das ondas em passos", _lista_em_texto(inicio_das_ondas)],
		["antecipações", str(antecipacoes)],
		["antecipações por toque duplo", str(antecipacoes_por_toque_duplo)],
		["passos antecipados", str(passos_antecipados)],
		["abates", str(abates)],
		["comida por tempo", str(comida_por_tempo)],
		["ouro por tempo", str(ouro_por_tempo)],
		["comida por abate", str(comida_por_abate)],
		["ouro por abate", str(ouro_por_abate)],
		["comida por retorno", str(comida_por_retorno)],
		["comida por antecipação", str(comida_por_antecipacao)],
		["ouro por antecipação", str(ouro_por_antecipacao)],
		["tropas compradas", str(tropas_compradas)],
		["compras por montagem", str(compras_por_montagem)],
		["compras por repetir", str(compras_por_repetir)],
		["compras por preset", str(compras_por_preset)],
		["unidades compradas por linha", _lista_em_texto(unidades_compradas_por_linha)],
		["composição de cada compra", ", ".join(composicao_das_compras)],
		["comida gasta em tropas", str(comida_gasta_em_tropas)],
		["ordens de movimento", str(ordens_de_movimento)],
		["dano por fonte", _dano_em_texto(dano_por_fonte)],
		["abates por fonte", _lista_em_texto(abates_por_fonte)],
		["unidades perdidas por linha", _lista_em_texto(unidades_perdidas_por_linha)],
		["unidades perdidas por linha do inimigo", _lista_em_texto(unidades_perdidas_por_linha_do_inimigo)],
		["torres construídas", str(torres_construidas)],
		["evoluções de torre", str(evolucoes_de_torre)],
		["ouro gasto em torres", str(ouro_gasto_em_torres)],
		["evoluções de era", str(evolucoes_de_era)],
		["ouro gasto em eras", str(ouro_gasto_em_eras)],
		["ampliações do teto de tropas", str(ampliacoes_do_teto)],
		["ouro gasto no teto de tropas", str(ouro_gasto_em_tetos)],
		["evoluções de tropa", str(evolucoes_de_tropa)],
		["ouro gasto em evoluções de tropa", str(ouro_gasto_em_evolucoes_de_tropa)],
		["atacaram sem bloqueio por onda", _lista_em_texto(atacaram_sem_bloqueio_por_onda)],
		["passaram sem bloqueio por onda", _lista_em_texto(passaram_sem_bloqueio_por_onda)],
		["dano do herói", "%.1f" % dano_do_heroi],
		["abates do herói", str(abates_do_heroi)],
		["quedas do herói", str(quedas_do_heroi)],
		["revividas do herói", str(revividas_do_heroi)],
		["favor por tempo", str(favor_por_tempo)],
		["favor gasto", str(favor_gasto)],
	]


func titulos() -> PackedStringArray:
	var lista := PackedStringArray()
	for linha: Array in linhas():
		lista.append(linha[0])
	return lista


## O valor de uma linha pelo título; texto vazio se o título não existe.
func valor_de(titulo: String) -> String:
	for linha: Array in linhas():
		if linha[0] == titulo:
			return linha[1]
	return ""


## Uma linha por par, "título: valor"; com valor vazio, só "título:".
func como_texto() -> String:
	var texto := PackedStringArray()
	for linha: Array in linhas():
		if String(linha[1]).is_empty():
			texto.append("%s:" % linha[0])
		else:
			texto.append("%s: %s" % [linha[0], linha[1]])
	return "\n".join(texto)


func _nome_do_resultado() -> String:
	match resultado:
		Partida.Estado.VITORIA:
			return "vitória"
		Partida.Estado.DERROTA:
			return "derrota"
	return "em curso"


## Uma casa decimal, ponto como separador.
func _dano_em_texto(lista: Array[float]) -> String:
	var numeros := PackedStringArray()
	for n in lista:
		numeros.append("%.1f" % n)
	return ", ".join(numeros)


func _lista_em_texto(lista: Array[int]) -> String:
	var numeros := PackedStringArray()
	for n in lista:
		numeros.append(str(n))
	return ", ".join(numeros)
