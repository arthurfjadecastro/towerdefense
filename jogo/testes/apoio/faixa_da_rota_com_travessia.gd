## A faixa de cada rota no chão do mapa, em unidades de mapa, com a travessia do fim da rota até o portão:
## a mesma figura que a tela desenha (`VistaDoMapa.faixa_da_rota_na_tela`), um retângulo de largura
## `largura_da_rota` por trecho (os da rota e a travessia) e um disco de meia largura em cada ponto da
## rota. A tela só a dá em pixels, com a câmera montada; os testes de dados usam esta, e
## `telas/partida/test_faixa_da_rota_com_travessia.gd` a prende à da tela.


## Se `p` está na faixa de alguma rota da `fase`, com a travessia até o portão, bordas incluídas.
static func contem(fase: FichaFase, p: Vector2) -> bool:
	for indice in fase.rotas.size():
		if contem_na_rota(fase, indice, p):
			return true
	return false


## Se `p` está na faixa da rota `indice`, com a travessia até o portão.
static func contem_na_rota(fase: FichaFase, indice: int, p: Vector2) -> bool:
	var meia := fase.largura_da_rota / 2.0
	var pontos := fase.rotas[indice].duplicate()
	pontos.append(fase.portao)
	for i in range(pontos.size() - 1):
		var a := pontos[i]
		var b := pontos[i + 1]
		var comprimento := a.distance_to(b)
		if comprimento <= 0.0:
			continue
		var direcao := (b - a) / comprimento
		var ao_longo := (p - a).dot(direcao)
		if ao_longo >= 0.0 and ao_longo <= comprimento and absf((p - a).cross(direcao)) <= meia:
			return true
	for ponto in fase.rotas[indice]:
		if p.distance_to(ponto) <= meia:
			return true
	return false
