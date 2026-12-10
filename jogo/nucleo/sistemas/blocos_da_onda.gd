class_name BlocosDaOnda
extends RefCounted
## Os blocos de uma onda (#207): quem entra junto, por onde e quando. Regra pura, sem estado.
##
## Em cada rota, na ordem dos grupos da lista da onda, cada grupo vira `n = ceil(quantidade /
## tamanho_do_bloco)` blocos de inimigos iguais, de tamanhos parecidos: os primeiros `quantidade mod
## n` com `quantidade div n + 1` inimigos e os outros com `quantidade div n`. O bloco de índice `j`
## (a partir de 0) da rota entra `j × duracao / blocos_da_rota` segundos depois do começo da onda:
## cada rota tem o seu ritmo, e o primeiro bloco de cada rota entra no instante 0.


## Os blocos ordenados por instante e, no empate, por rota e grupo (`BlocoDaOnda.vem_antes_de`).
## Grupo com quantidade 0 ou negativa não vira bloco (a validação da fase o recusa antes). Tamanho do
## bloco menor que 1 vale 1.
static func calcular(onda: FichaOnda, tamanho_do_bloco: int, duracao: float) -> Array[BlocoDaOnda]:
	var tamanho := maxi(1, tamanho_do_bloco)
	# Por rota, os blocos na ordem da lista, ainda sem instante.
	var por_rota := {}
	for g in onda.grupos.size():
		var grupo := onda.grupos[g]
		if grupo.quantidade <= 0:
			continue
		if not por_rota.has(grupo.rota):
			por_rota[grupo.rota] = [] as Array[BlocoDaOnda]
		var primeiro_k := 0
		for quantidade in _tamanhos(grupo.quantidade, tamanho):
			var bloco := BlocoDaOnda.new()
			bloco.rota = grupo.rota
			bloco.grupo = g
			bloco.quantidade = quantidade
			bloco.primeiro_k = primeiro_k
			primeiro_k += quantidade
			por_rota[grupo.rota].append(bloco)
	var blocos: Array[BlocoDaOnda] = []
	for rota: int in por_rota:
		var da_rota: Array[BlocoDaOnda] = por_rota[rota]
		for j in da_rota.size():
			da_rota[j].ordem_na_rota = j
			da_rota[j].instante = duracao * j / da_rota.size()
		blocos.append_array(da_rota)
	blocos.sort_custom(func(a: BlocoDaOnda, b: BlocoDaOnda) -> bool: return a.vem_antes_de(b))
	return blocos


## Os tamanhos dos blocos de um grupo, do primeiro ao último.
static func _tamanhos(quantidade: int, tamanho: int) -> Array[int]:
	var n := ceili(quantidade / float(tamanho))
	var base := floori(quantidade / float(n))
	var maiores := quantidade % n
	var lista: Array[int] = []
	for i in n:
		lista.append(base + 1 if i < maiores else base)
	return lista
