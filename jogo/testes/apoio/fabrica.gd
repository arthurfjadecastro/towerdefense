## Fichas de teste com números redondos. Testes de regra usam isto, nunca os .tres.


## Três rotas que terminam na borda do castelo (raio 5 em volta de (0,0)).
static func fase_de_teste() -> FichaFase:
	var f := FichaFase.new()
	f.id = &"fase_de_teste"
	f.nome = "Fase de teste"
	f.portao = Vector2(0, 0)
	f.raio_do_castelo = 5.0
	f.velocidade_base = 1.0
	f.largura_da_rota = 2.0
	f.limites = Rect2(-30, -30, 60, 40)
	f.rotas = [
		PackedVector2Array([Vector2(0, -25), Vector2(0, -5)]),
		PackedVector2Array([Vector2(-25, 0), Vector2(-5, 0)]),
		PackedVector2Array([Vector2(25, -10), Vector2(25, 0), Vector2(5, 0)]),
	]
	f.pontos_de_torre = PackedVector2Array([Vector2(-10, -10), Vector2(10, -10)])
	return f
