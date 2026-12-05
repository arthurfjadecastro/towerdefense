class_name Formacao
extends RefCounted
## Geometria das tropas no mapa (GDD §5.4). Tudo em unidades de mapa.
## "Local" quer dizer: x = para o lado (atravessado na rota), y = para trás (na direção do castelo).

## 1 u = 1 diâmetro de infantaria.
const ESPACO_ENTRE_UNIDADES := 1.0
const UNIDADES_POR_FILEIRA := 5
## No meio, de um lado, do outro.
const VAGAS_POR_FILEIRA := 3
## Cabe o bloco de 5 unidades mais uma folga.
const LARGURA_DA_VAGA := 5.5
## Cabem as 2 fileiras de um bloco de 10 mais uma folga.
const PROFUNDIDADE_DA_VAGA := 2.5
## Pontos de defesa mais perto que isso, a pé, são "o mesmo ponto".
const MESMO_PONTO := 2.5


## Lugar local de cada unidade de um bloco de `quantidade` unidades. A fileira da frente
## fica em y = 0 e as de trás em y = 1, 2…; cada fileira é centrada em x = 0.
static func lugares(quantidade: int) -> PackedVector2Array:
	var pontos := PackedVector2Array()
	for i in quantidade:
		var fileira := i / UNIDADES_POR_FILEIRA
		var na_fileira := mini(UNIDADES_POR_FILEIRA, quantidade - fileira * UNIDADES_POR_FILEIRA)
		var coluna := i % UNIDADES_POR_FILEIRA
		var x := (coluna - (na_fileira - 1) / 2.0) * ESPACO_ENTRE_UNIDADES
		pontos.append(Vector2(x, fileira * ESPACO_ENTRE_UNIDADES))
	return pontos


## Deslocamento local da vaga: 0 no meio, 1 de um lado (x negativo), 2 do outro; 3, 4 e 5 na
## fileira de trás; etc.
static func deslocamento_da_vaga(vaga: int) -> Vector2:
	var fileira := vaga / VAGAS_POR_FILEIRA
	var coluna := vaga % VAGAS_POR_FILEIRA
	var lado := 0.0
	if coluna == 1:
		lado = -LARGURA_DA_VAGA
	elif coluna == 2:
		lado = LARGURA_DA_VAGA
	return Vector2(lado, fileira * PROFUNDIDADE_DA_VAGA)


## Eixos do mapa num ponto: [para trás, para o lado]. Na rota, "para trás" é a direção da rota
## (rumo ao castelo) e "para o lado" é Vector2(-tras.y, tras.x). No castelo, ou numa rota sem
## trecho, os eixos são fixos, com a frente para o lado de y menor.
static func eixos(posicao: Posicao, mapa: Mapa) -> Array[Vector2]:
	var tras := Vector2(0, 1)
	if not posicao.esta_no_castelo():
		var direcao := mapa.rotas[posicao.rota].direcao_em(posicao.s)
		if direcao != Vector2.ZERO:
			tras = direcao
	var resultado: Array[Vector2] = [tras, Vector2(-tras.y, tras.x)]
	return resultado


## Um ponto local levado para o mapa: ancora + lado × local.x + tras × local.y.
static func no_mapa(ancora: Vector2, tras: Vector2, lado: Vector2, local: Vector2) -> Vector2:
	return ancora + lado * local.x + tras * local.y
