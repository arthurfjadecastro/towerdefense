class_name ResumoDaOnda
extends RefCounted
## O que a tela mostra de uma onda: por rota, quantos de cada inimigo.

## Pela posição na tela, sem letra (pedido do John em 26/12/2026).
const NOMES_DAS_ROTAS := ["esquerda", "meio", "direita"]


## Uma linha por rota usada, na ordem das rotas: { "rota": int, "itens": [{ "ficha", "quantidade" }] }. Os
## itens somam os grupos do mesmo tipo e nível (`LinhaDeUnidade.juntar`: o chefe primeiro).
static func por_rota(onda: FichaOnda) -> Array[Dictionary]:
	var linhas: Array[Dictionary] = []
	for rota in rotas(onda):
		var fichas: Array[FichaUnidade] = []
		var quantidades: Array[int] = []
		for grupo in onda.grupos:
			if grupo.rota == rota:
				fichas.append(grupo.inimigo)
				quantidades.append(grupo.quantidade)
		linhas.append({ "rota": rota, "itens": LinhaDeUnidade.juntar(fichas, quantidades) })
	return linhas


static func total_de_inimigos(onda: FichaOnda) -> int:
	var total := 0
	if onda != null:
		for grupo in onda.grupos:
			total += grupo.quantidade
	return total


## O inimigo que representa a rota no chamador: o chefe, se vem por ela; senão o tipo em maior número (no empate,
## o primeiro da lista).
static func principal(itens: Array[Dictionary]) -> FichaUnidade:
	var melhor: Dictionary = {}
	for item in itens:
		if item["ficha"].chefe:
			return item["ficha"]
		if melhor.is_empty() or item["quantidade"] > melhor["quantidade"]:
			melhor = item
	return melhor.get("ficha")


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
## o mostra em vermelho abaixo do título.
static func aviso(onda: FichaOnda) -> String:
	var chefe := onda.chefe() if onda != null else null
	return "Onda do chefe: %s" % chefe.nome if chefe != null else ""
