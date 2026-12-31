class_name BlocosDaOnda
extends RefCounted
## Os blocos de uma onda (#207, decisão #240, opção C): quem entra junto, por onde, quando e em que
## velocidade marcha. Regra pura, sem estado.
##
## Em cada rota, juntam-se os inimigos de todos os grupos da rota, na ordem da lista da onda: são
## `total` inimigos e `n = ceil(total / tamanho_do_bloco)` blocos de tamanhos parecidos (os primeiros
## `total mod n` com `total div n + 1` inimigos e os outros com `total div n`). Os inimigos da rota
## entram numa fila misturada (`fila_misturada`), em que cada grupo aparece espalhado por igual, e os
## blocos cortam a fila na ordem: cada bloco leva os grupos da rota na proporção da rota. O bloco de
## índice `j` (a partir de 0) da rota entra `j × duracao / n` segundos depois do começo da onda (cada
## rota tem o seu ritmo, e o primeiro bloco de cada rota entra no instante 0) e anda na velocidade
## do inimigo mais lento dele.
##
## O chefe (#278) não entra na mistura: fica no fim da fila da rota dele, no último bloco.


## Os blocos ordenados por instante e, no empate, por rota (`BlocoDaOnda.vem_antes_de`). Grupo com
## quantidade 0 ou negativa não entra (a validação da fase o recusa antes). Tamanho do bloco menor
## que 1 vale 1.
static func calcular(onda: FichaOnda, tamanho_do_bloco: int, duracao: float) -> Array[BlocoDaOnda]:
	var tamanho := maxi(1, tamanho_do_bloco)
	var blocos: Array[BlocoDaOnda] = []
	for rota in _rotas(onda):
		blocos.append_array(_blocos_da_rota(onda, rota, tamanho, duracao))
	blocos.sort_custom(func(a: BlocoDaOnda, b: BlocoDaOnda) -> bool: return a.vem_antes_de(b))
	return blocos


## A fila misturada de grupos com estas quantidades: para cada posição `p` (de 0 a `total − 1`),
## entra o grupo `i` com o maior déficit `quantidade_i × (p + 1) / total − já_colocados_i`; no
## empate, o de menor índice. Devolve, por posição, o índice do grupo em `quantidades`. A conta é
## inteira (o déficit vezes `total`), para não depender de arredondamento. Quantidade negativa vale 0.
static func fila_misturada(quantidades: Array[int]) -> Array[int]:
	var total := 0
	for quantidade in quantidades:
		total += maxi(quantidade, 0)
	var colocados: Array[int] = []
	colocados.resize(quantidades.size())
	colocados.fill(0)
	var fila: Array[int] = []
	for p in total:
		var escolhido := -1
		var maior_deficit := 0
		for i in quantidades.size():
			var deficit := maxi(quantidades[i], 0) * (p + 1) - colocados[i] * total
			if escolhido == -1 or deficit > maior_deficit:
				escolhido = i
				maior_deficit = deficit
		colocados[escolhido] += 1
		fila.append(escolhido)
	return fila


## As rotas com inimigos na onda, em ordem crescente.
static func _rotas(onda: FichaOnda) -> Array[int]:
	var rotas: Array[int] = []
	for grupo in onda.grupos:
		if grupo.quantidade > 0 and not rotas.has(grupo.rota):
			rotas.append(grupo.rota)
	rotas.sort()
	return rotas


## Os blocos de uma rota, do primeiro ao último.
static func _blocos_da_rota(onda: FichaOnda, rota: int, tamanho: int, duracao: float) -> Array[BlocoDaOnda]:
	# Os grupos da rota, na ordem da lista, e as quantidades deles.
	var grupos: Array[int] = []
	var quantidades: Array[int] = []
	var chefes: Array[int] = []
	for g in onda.grupos.size():
		if onda.grupos[g].rota == rota and onda.grupos[g].quantidade > 0:
			grupos.append(g)
			var e_chefe := onda.grupos[g].inimigo != null and onda.grupos[g].inimigo.chefe
			quantidades.append(0 if e_chefe else onda.grupos[g].quantidade)
			if e_chefe:
				chefes.append(grupos.size() - 1)
	var fila := fila_misturada(quantidades)
	for i in chefes:
		for _k in onda.grupos[grupos[i]].quantidade:
			fila.append(i)
	var tamanhos := _tamanhos(fila.size(), tamanho)
	# Quantos de cada grupo da rota já foram para os blocos anteriores: o `primeiro_k` da parte.
	var ja_nos_blocos: Array[int] = []
	ja_nos_blocos.resize(grupos.size())
	ja_nos_blocos.fill(0)
	var blocos: Array[BlocoDaOnda] = []
	var inicio := 0
	for j in tamanhos.size():
		var do_bloco: Array[int] = []
		do_bloco.resize(grupos.size())
		do_bloco.fill(0)
		for p in range(inicio, inicio + tamanhos[j]):
			do_bloco[fila[p]] += 1
		inicio += tamanhos[j]
		var bloco := _bloco_de(onda, grupos, do_bloco, ja_nos_blocos)
		bloco.rota = rota
		bloco.ordem_na_rota = j
		bloco.instante = duracao * j / tamanhos.size()
		blocos.append(bloco)
	return blocos


## Um bloco com `do_bloco[i]` inimigos do grupo `grupos[i]`: uma parte por grupo presente, na ordem
## da lista, a partir do k em `ja_nos_blocos` (que avança), e a velocidade do mais lento. Sem rota
## nem instante. Todo bloco tem ao menos uma parte (os tamanhos são de 1 em diante).
static func _bloco_de(onda: FichaOnda, grupos: Array[int], do_bloco: Array[int], ja_nos_blocos: Array[int]) -> BlocoDaOnda:
	var bloco := BlocoDaOnda.new()
	for i in grupos.size():
		if do_bloco[i] == 0:
			continue
		var parte := BlocoDaOnda.Parte.new()
		parte.grupo = grupos[i]
		parte.quantidade = do_bloco[i]
		parte.primeiro_k = ja_nos_blocos[i]
		ja_nos_blocos[i] += do_bloco[i]
		var velocidade := onda.grupos[grupos[i]].inimigo.velocidade
		bloco.velocidade = velocidade if bloco.partes.is_empty() else minf(bloco.velocidade, velocidade)
		bloco.partes.append(parte)
	return bloco


## Os tamanhos dos blocos de uma rota com `quantidade` inimigos (1 ou mais: só rotas com inimigos
## chegam aqui), do primeiro ao último.
static func _tamanhos(quantidade: int, tamanho: int) -> Array[int]:
	var n := ceili(quantidade / float(tamanho))
	var base := floori(quantidade / float(n))
	var maiores := quantidade % n
	var lista: Array[int] = []
	for i in n:
		lista.append(base + 1 if i < maiores else base)
	return lista
