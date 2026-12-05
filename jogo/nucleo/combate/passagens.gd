class_name Passagens
extends RefCounted
## Registro do bloqueio (GDD §11.3, hipótese H-05) [C]: o inimigo livre que esteve ao alcance de
## uma tropa parada e sai dele pelo lado do castelo (menos caminho até o portão que o ponto de
## defesa) sem ter sido bloqueado por ela passou por ela; conta uma vez por par (inimigo, tropa),
## na onda dele; quem chega ao portão ainda no alcance dela também passou. Tropa que saiu de
## campo ou foi mandada andar antes disso não conta. Quem usa é o `Combate`, que já mediu as
## distâncias do passo. O "atacaram sem bloqueio" é contado em `Presas`, onde a presa é escolhida.

var _mapa: Mapa
var _registro: Registro


func _init(mapa: Mapa, registro: Registro) -> void:
	_mapa = mapa
	_registro = registro


## Depois das decisões do passo. `livres` são os inimigos que estavam livres no começo dele;
## `distancias[j][i]` é a distância do livre `j` à tropa parada `i`, a do alcance. O alcance é o
## maior raio entre as unidades da tropa, como o do bloqueio.
func acompanhar(paradas: Array[Combate.Parada], livres: Array[Inimigo], distancias: Array[PackedFloat64Array]) -> void:
	for j in livres.size():
		var inimigo := livres[j]
		if inimigo.bloqueador != 0:
			continue
		# Fora do caminho ele não passa por ninguém (o s não muda): só pode entrar no alcance.
		var fora := inimigo.fora_da_rota
		var falta := _mapa.falta_para_o_portao(inimigo)
		var dentro: Array[int] = []
		var saiu_para_o_castelo: Array[int] = []
		for i in paradas.size():
			if distancias[j][i] <= paradas[i].alcance + Mapa.FOLGA_DO_ALCANCE:
				dentro.append(paradas[i].tropa.id)
			elif falta < paradas[i].falta:
				saiu_para_o_castelo.append(paradas[i].tropa.id)
		var seguem: Array[int] = []
		for id in inimigo.ao_alcance_de:
			if dentro.has(id) or fora:
				seguem.append(id)
			elif saiu_para_o_castelo.has(id):
				inimigo.passagens_encerradas.append(id)
				_registro.registrar_passagem_sem_bloqueio(inimigo.onda)
		for id in dentro:
			if not seguem.has(id) and not inimigo.passagens_encerradas.has(id):
				seguem.append(id)
		inimigo.ao_alcance_de = seguem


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


## O inimigo bloqueado por uma unidade não conta passagem pela tropa dela.
static func encerrar(inimigo: Inimigo, bloqueadora: Unidade) -> void:
	inimigo.ao_alcance_de.erase(bloqueadora.tropa)
	if not inimigo.passagens_encerradas.has(bloqueadora.tropa):
		inimigo.passagens_encerradas.append(bloqueadora.tropa)
