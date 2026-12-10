class_name Formacao
extends RefCounted
## Geometria das tropas no mapa (GDD §5.4). Tudo em unidades de mapa; as medidas vêm da fase.
## "Local" quer dizer: x = para o lado (atravessado na rota), y = para trás (na direção do castelo).

var _fase: FichaFase


func _init(fase: FichaFase) -> void:
	_fase = fase


## Pontos de defesa a menos que isso, a pé, são "o mesmo ponto".
func distancia_do_mesmo_ponto() -> float:
	return _fase.distancia_do_mesmo_ponto


## Do centro do bloco de uma fileira cheia até a beira dele (#201): cada unidade ocupa um espaço,
## como na largura da vaga ("cabe um bloco de 5 mais folga").
func meia_largura_do_bloco() -> float:
	return _fase.unidades_por_fileira * _fase.espaco_entre_unidades / 2.0


## Lugar local de cada unidade de um bloco de `quantidade` unidades. A fileira da frente
## fica em y = 0 e as de trás em y = 1, 2…; cada fileira é centrada em x = 0.
func lugares(quantidade: int) -> PackedVector2Array:
	var por_fileira := _fase.unidades_por_fileira
	var espaco := _fase.espaco_entre_unidades
	var pontos := PackedVector2Array()
	for i in quantidade:
		var fileira := i / por_fileira
		var na_fileira := mini(por_fileira, quantidade - fileira * por_fileira)
		var coluna := i % por_fileira
		var x := (coluna - (na_fileira - 1) / 2.0) * espaco
		pontos.append(Vector2(x, fileira * espaco))
	return pontos


## Deslocamento local da vaga: 0 no meio, 1 de um lado (x negativo), 2 do outro; 3, 4 e 5 na
## fileira de trás; etc.
func deslocamento_da_vaga(vaga: int) -> Vector2:
	var fileira := vaga / _fase.vagas_por_fileira
	var coluna := vaga % _fase.vagas_por_fileira
	var lado := 0.0
	if coluna == 1:
		lado = -_fase.largura_da_vaga
	elif coluna == 2:
		lado = _fase.largura_da_vaga
	return Vector2(lado, fileira * _fase.profundidade_da_vaga)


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
