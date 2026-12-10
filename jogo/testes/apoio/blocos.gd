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
		lista.append(bloco.quantidade)
	return lista


static func instantes(blocos: Array[BlocoDaOnda]) -> Array[float]:
	var lista: Array[float] = []
	for bloco in blocos:
		lista.append(bloco.instante)
	return lista


static func grupos(blocos: Array[BlocoDaOnda]) -> Array[int]:
	var lista: Array[int] = []
	for bloco in blocos:
		lista.append(bloco.grupo)
	return lista


static func primeiros_k(blocos: Array[BlocoDaOnda]) -> Array[int]:
	var lista: Array[int] = []
	for bloco in blocos:
		lista.append(bloco.primeiro_k)
	return lista
