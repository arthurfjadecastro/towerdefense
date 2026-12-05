## Ajudantes dos testes de regra: rodar passos, filtrar eventos e comparar vetores com tolerância.


static func rodar(partida: Partida, passos: int) -> void:
	for _i in passos:
		partida.avancar_passo()


## Roda e acrescenta a `eventos` os eventos de todos os passos rodados.
static func rodar_recolhendo(partida: Partida, passos: int, eventos: Array[Evento]) -> void:
	for _i in passos:
		partida.avancar_passo()
		eventos.append_array(partida.recolher_eventos())


static func eventos_do_tipo(eventos: Array[Evento], tipo: Evento.Tipo) -> Array[Evento]:
	var achados: Array[Evento] = []
	for evento in eventos:
		if evento.tipo == tipo:
			achados.append(evento)
	return achados


static func ponto_do(partida: Partida, inimigo: Inimigo) -> Vector2:
	return partida.mapa.rotas[inimigo.rota].ponto_em(inimigo.s)


static func assert_vetor(teste: GutTest, obtido: Vector2, esperado: Vector2) -> void:
	teste.assert_almost_eq(obtido.x, esperado.x, 0.001, "x de %s" % obtido)
	teste.assert_almost_eq(obtido.y, esperado.y, 0.001, "y de %s" % obtido)


## Um ponto por unidade, na ordem.
static func assert_pontos(teste: GutTest, obtido: PackedVector2Array, esperado: Array) -> void:
	teste.assert_eq(obtido.size(), esperado.size())
	for i in mini(obtido.size(), esperado.size()):
		teste.assert_almost_eq(obtido[i].x, esperado[i].x, 0.001, "x da unidade %d" % i)
		teste.assert_almost_eq(obtido[i].y, esperado[i].y, 0.001, "y da unidade %d" % i)
