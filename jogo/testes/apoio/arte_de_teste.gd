extends RefCounted
## Folhas de sprites feitas à mão para os testes de desenho (#197): não dependem da arte que estiver
## em `res://arte/unidades/`. Célula 10 × 10, pés em (5, 9), altura visível 8. Cada linha de unidade
## tem a sua textura (para o teste saber qual folha a peça usa); cada animação, a sua faixa da folha:
## parado (4 quadros), andar (6), atacar (3), defender (2), morrer (5), nas 8 direções.

const QUADROS := {"parado": 4, "andar": 6, "atacar": 3, "defender": 2, "morrer": 5}


static func arte() -> ArteDaUnidade:
	var animacoes := {}
	var y := 0
	for nome: String in QUADROS:
		var por_direcao := {}
		for direcao: String in DirecaoDaArte.NOMES:
			por_direcao[direcao] = {"folha": 0, "x": 0, "y": y, "quadros": QUADROS[nome]}
			y += 10
		animacoes[nome] = por_direcao
	var textura := ImageTexture.create_from_image(Image.create(60, y, false, Image.FORMAT_RGBA8))
	return ArteDaUnidade.new({"celula": [10, 10], "pes": [5, 9], "altura_visivel": 8, "folhas": ["x.png"],
			"animacoes": animacoes}, [textura] as Array[Texture2D])


## As seis artes (dois lados, três linhas), cada uma com a sua textura.
static func folhas() -> FolhasDasUnidades:
	var folhas := FolhasDasUnidades.vazias()
	for lado in [FolhasDasUnidades.LADO_DO_JOGADOR, FolhasDasUnidades.LADO_DO_INIMIGO]:
		for linha in [FichaUnidade.Linha.INFANTARIA, FichaUnidade.Linha.ARQUEIRO, FichaUnidade.Linha.CAVALARIA]:
			folhas.definir(lado, linha, arte())
	return folhas
