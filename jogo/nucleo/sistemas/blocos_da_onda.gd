class_name BlocosDaOnda
extends RefCounted
## Os blocos de uma onda (#207): quem entra junto, por onde e quando. Regra pura, sem estado.
##
## Em cada rota, na ordem dos grupos da lista da onda, cada grupo vira `n = ceil(quantidade /
## tamanho_do_bloco)` blocos de inimigos iguais, de tamanhos parecidos: os primeiros `quantidade mod
## n` com `quantidade div n + 1` inimigos e os outros com `quantidade div n`. O bloco de índice `j`
## (a partir de 0) da rota entra `j × duracao / blocos_da_rota` segundos depois do começo da onda:
## cada rota tem o seu ritmo, e o primeiro bloco de cada rota entra no instante 0.


## Cada item: `{ "rota": int, "grupo": int (índice na lista da onda), "quantidade": int,
## "instante": float (segundos desde o começo da onda) }`, ordenado por instante e, no empate, por
## rota e grupo. Grupo com quantidade 0 ou negativa não vira bloco (a validação da fase o recusa
## antes). Tamanho do bloco menor que 1 vale 1.
static func calcular(onda: FichaOnda, tamanho_do_bloco: int, duracao: float) -> Array[Dictionary]:
	var tamanho := maxi(1, tamanho_do_bloco)
	# Por rota, os blocos na ordem da lista: [grupo, quantidade].
	var por_rota := {}
	for g in onda.grupos.size():
		var grupo := onda.grupos[g]
		if grupo.quantidade <= 0:
			continue
		if not por_rota.has(grupo.rota):
			por_rota[grupo.rota] = []
		for quantidade in _tamanhos(grupo.quantidade, tamanho):
			por_rota[grupo.rota].append([g, quantidade])
	var blocos: Array[Dictionary] = []
	for rota: int in por_rota:
		var da_rota: Array = por_rota[rota]
		for j in da_rota.size():
			blocos.append({
				"rota": rota,
				"grupo": da_rota[j][0],
				"quantidade": da_rota[j][1],
				"instante": duracao * j / da_rota.size(),
				"_ordem": j,
			})
	# O sort do Godot não é estável: o índice do bloco na rota desempata dois blocos do mesmo grupo no
	# mesmo instante (só com duração zero).
	blocos.sort_custom(_vem_antes)
	for bloco in blocos:
		bloco.erase("_ordem")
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


static func _vem_antes(a: Dictionary, b: Dictionary) -> bool:
	if a["instante"] != b["instante"]:
		return a["instante"] < b["instante"]
	if a["rota"] != b["rota"]:
		return a["rota"] < b["rota"]
	if a["grupo"] != b["grupo"]:
		return a["grupo"] < b["grupo"]
	return a["_ordem"] < b["_ordem"]
