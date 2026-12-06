class_name Passagens
extends RefCounted
## Registro do bloqueio (GDD §11.3, hipótese H-05) [C]: o inimigo livre que esteve ao alcance de
## uma tropa parada e sai dele pelo lado do castelo (menos caminho até o portão que o ponto de
## defesa) sem ter sido bloqueado por ela passou por ela; conta uma vez por par (inimigo, tropa),
## na onda dele; quem chega ao portão ainda no alcance dela também passou. Tropa que saiu de
## campo ou foi mandada andar antes disso não conta. Quem usa é o `Combate`, que já mediu as
## distâncias do passo, só das tropas paradas. O "atacaram sem bloqueio" é contado em `Presas`, onde
## a presa é escolhida.

var _mapa: Mapa
var _registro: Registro


func _init(mapa: Mapa, registro: Registro) -> void:
	_mapa = mapa
	_registro = registro


## Depois das decisões do passo, com os livres do começo dela e os grupos, que são só das tropas
## paradas no ponto (a em marcha não conta). O alcance é o maior raio entre as unidades da tropa,
## medido como o do bloqueio.
func acompanhar(medidas: MedidasDoPasso) -> void:
	var grupos := medidas.grupos
	var n := grupos.size()
	for j in medidas.livres.size():
		var inimigo := medidas.livres[j]
		if inimigo.bloqueador != 0:
			continue
		var ao_alcance_de := inimigo.ao_alcance_de
		# As tropas em cujo alcance ele estava: fora do caminho ele não passa por ninguém (o s não
		# muda); no caminho, quem saiu do alcance pelo lado do castelo passou.
		if not inimigo.fora_da_rota and not ao_alcance_de.is_empty():
			var falta := _mapa.falta_para_o_portao(inimigo)
			for k in range(ao_alcance_de.size() - 1, -1, -1):
				var i := medidas.indice_da_tropa(ao_alcance_de[k])
				# Sem grupo, ela saiu de campo ou foi mandada andar.
				var parada := i >= 0
				if parada and medidas.ao_alcance(j, i, grupos[i].alcance):
					continue
				var id := ao_alcance_de[k]
				ao_alcance_de.remove_at(k)
				if parada and falta < grupos[i].falta():
					inimigo.passagens_encerradas.append(id)
					_registro.registrar_passagem_sem_bloqueio(inimigo.onda)
		# As tropas em cujo alcance ele entrou.
		for i in n:
			var grupo := grupos[i]
			if medidas.minimos[j * n + i] > grupo.alcance + Mapa.FOLGA_DO_ALCANCE:
				continue
			var id := grupo.tropa.id
			if ao_alcance_de.has(id) or inimigo.passagens_encerradas.has(id):
				continue
			if medidas.ao_alcance(j, i, grupo.alcance):
				ao_alcance_de.append(id)


## Quem chega ao portão (e tira a vida) estando ao alcance de uma tropa que continua parada e
## nunca o bloqueou passou por ela, no passo da chegada [C]: ele nunca sairia do alcance.
func contar_chegadas(tropas: Tropas, chegaram: Array[Inimigo]) -> void:
	for inimigo in chegaram:
		for id in inimigo.ao_alcance_de:
			var tropa := tropas.por_id(id)
			if tropa != null and not tropa.unidades.is_empty() and tropas.esta_no_ponto(tropa):
				inimigo.passagens_encerradas.append(id)
				_registro.registrar_passagem_sem_bloqueio(inimigo.onda)
		inimigo.ao_alcance_de = []


## A tropa saiu do combate (mandada andar ou eliminada): sai do `ao_alcance_de` de todos, sem contar
## passagem. Também de quem está bloqueado por outra tropa, que `acompanhar` não olha: senão ela
## sobraria ali e, parada em outro lugar, contaria a passagem de um inimigo que nunca passou por ela.
static func esquecer_tropa(inimigos: Array[Inimigo], id_da_tropa: int) -> void:
	for inimigo in inimigos:
		inimigo.ao_alcance_de.erase(id_da_tropa)


## O inimigo bloqueado por uma unidade não conta passagem pela tropa dela.
static func encerrar(inimigo: Inimigo, bloqueadora: Unidade) -> void:
	inimigo.ao_alcance_de.erase(bloqueadora.tropa)
	if not inimigo.passagens_encerradas.has(bloqueadora.tropa):
		inimigo.passagens_encerradas.append(bloqueadora.tropa)
