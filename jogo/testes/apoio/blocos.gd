## Ajudantes dos testes dos blocos de onda (#207): filtrar por rota e ler um campo de cada bloco.


## Os blocos de uma rota, na ordem em que entram.
static func da_rota(blocos: Array[BlocoDaOnda], rota: int) -> Array[BlocoDaOnda]:
	var lista: Array[BlocoDaOnda] = []
	for bloco in blocos:
		if bloco.rota == rota:
			lista.append(bloco)
	return lista


static func quantidades(blocos: Array[BlocoDaOnda]) -> Array[int]:
	var lista: Array[int] = []
	for bloco in blocos:
		lista.append(bloco.quantidade())
	return lista


static func instantes(blocos: Array[BlocoDaOnda]) -> Array[float]:
	var lista: Array[float] = []
	for bloco in blocos:
		lista.append(bloco.instante)
	return lista


static func velocidades(blocos: Array[BlocoDaOnda]) -> Array[float]:
	var lista: Array[float] = []
	for bloco in blocos:
		lista.append(bloco.velocidade)
	return lista


## A composição de cada bloco (decisão #240): uma lista de `[grupo, quantidade]` por bloco, na ordem
## das partes.
static func composicoes(blocos: Array[BlocoDaOnda]) -> Array:
	var lista: Array = []
	for bloco in blocos:
		var partes: Array = []
		for parte in bloco.partes:
			partes.append([parte.grupo, parte.quantidade])
		lista.append(partes)
	return lista


## Quantos inimigos do grupo `grupo` vêm em cada bloco (0 quando o bloco não tem o grupo).
static func do_grupo_por_bloco(blocos: Array[BlocoDaOnda], grupo: int) -> Array[int]:
	var lista: Array[int] = []
	for bloco in blocos:
		var quantos := 0
		for parte in bloco.partes:
			if parte.grupo == grupo:
				quantos += parte.quantidade
		lista.append(quantos)
	return lista
