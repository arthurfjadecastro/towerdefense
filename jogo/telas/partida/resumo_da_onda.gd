class_name ResumoDaOnda
extends RefCounted
## O que a tela mostra de uma onda: por rota, quantos de cada inimigo.

## Pela posição na tela, sem letra (pedido do John em 26/12/2026).
const NOMES_DAS_ROTAS := ["esquerda", "meio", "direita"]
const ROTULOS_DAS_ROTAS := ["Rota da esquerda", "Rota do meio", "Rota da direita"]


## Uma linha por rota usada, na ordem das rotas: { "rota": int, "itens": [{ "nome", "quantidade" }] }.
## Grupos do mesmo inimigo na mesma rota somam, na ordem em que aparecem na ficha.
static func por_rota(onda: FichaOnda) -> Array[Dictionary]:
	var linhas: Array[Dictionary] = []
	for rota in rotas(onda):
		var itens: Array[Dictionary] = []
		for grupo in onda.grupos:
			if grupo.rota != rota:
				continue
			var nome := grupo.inimigo.nome
			var achado := false
			for item in itens:
				if item["nome"] == nome:
					item["quantidade"] += grupo.quantidade
					achado = true
					break
			if not achado:
				itens.append({ "nome": nome, "quantidade": grupo.quantidade })
		linhas.append({ "rota": rota, "itens": itens })
	return linhas


## Rotas usadas, sem repetir, em ordem crescente.
static func rotas(onda: FichaOnda) -> Array[int]:
	var usadas: Array[int] = []
	if onda == null:
		return usadas
	for grupo in onda.grupos:
		if not usadas.has(grupo.rota):
			usadas.append(grupo.rota)
	usadas.sort()
	return usadas


static func nome_da_rota(indice: int) -> String:
	if indice >= 0 and indice < NOMES_DAS_ROTAS.size():
		return NOMES_DAS_ROTAS[indice]
	return str(indice + 1)


## O aviso da onda do chefe (#278, #279): "Onda do chefe: Aquiles"; vazio sem chefe. O painel da onda
## o mostra numa linha vermelha à parte, acima das rotas.
static func aviso(onda: FichaOnda) -> String:
	var chefe := onda.chefe() if onda != null else null
	return "Onda do chefe: %s" % chefe.nome if chefe != null else ""


## Uma linha por rota: "Rota do meio: 8 Fracos arqueiros, nível 1, 1 Fraco de cavalaria, nível 1".
static func texto(onda: FichaOnda) -> String:
	var linhas: Array[String] = []
	for linha in por_rota(onda):
		var partes: Array[String] = []
		for item in linha["itens"]:
			partes.append(Textos.contagem_de_inimigo(item["quantidade"], item["nome"]))
		linhas.append("%s: %s" % [_rotulo_da_rota(linha["rota"]), ", ".join(partes)])
	return "\n".join(linhas)


static func _rotulo_da_rota(indice: int) -> String:
	if indice >= 0 and indice < ROTULOS_DAS_ROTAS.size():
		return ROTULOS_DAS_ROTAS[indice]
	return "Rota %d" % (indice + 1)
