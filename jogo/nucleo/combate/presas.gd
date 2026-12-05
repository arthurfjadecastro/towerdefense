class_name Presas
extends RefCounted
## O excedente que para e ataca (decisão do John no #64, opção B): "Para e ataca qualquer unidade
## do jogador que esteja no raio dele, mesmo sem ser bloqueado. O excedente ataca a tropa do
## jogador; só avança quando não tiver mais ninguém vivo no raio dele." Vale para o inimigo corpo
## a corpo sem bloqueador; o arqueiro inimigo tem a regra dele na história dos arqueiros. Quem
## usa é o `Combate`: a escolha da presa entra depois da decisão de bloqueios e o desvio, no
## movimento.

## As unidades de uma tropa que podem ser presa e o círculo que as cobre.
class GrupoDePresas:
	var unidades: Array[Unidade] = []
	var centro := Vector2.ZERO
	var raio := 0.0


var _mapa: Mapa
var _fase: FichaFase
var _registro: Registro


func _init(mapa: Mapa, fase: FichaFase, registro: Registro) -> void:
	_mapa = mapa
	_fase = fase
	_registro = registro


## Depois dos bloqueios do passo. O bloqueado esquece a presa: bloqueio vale mais. O corpo a
## corpo livre fica com a presa que tem enquanto ela está viva, numa tropa parada, e a até o raio
## dele em linha reta do ponto dele [C]; senão escolhe de novo a mais próxima (empate, menor id).
## Qualquer linha serve de presa, ocupada ou não. Ao tomar a primeira presa ele sai do caminho,
## no ponto onde está; a primeira da vida dele conta no registro, na onda dele.
func escolher(tropas: Tropas, inimigos: Array[Inimigo]) -> void:
	var grupos := _grupos_de_presas(tropas)
	# Só para consulta por id; nunca percorrido.
	var por_id: Dictionary = {}
	for grupo in grupos:
		for unidade in grupo.unidades:
			por_id[unidade.id] = unidade
	for inimigo in inimigos:
		if inimigo.bloqueador != 0:
			inimigo.presa = 0
			continue
		if inimigo.ficha.a_distancia:
			continue
		var ponto := _mapa.ponto_do(inimigo)
		var alcance := inimigo.ficha.raio + Mapa.FOLGA_DO_ALCANCE
		var atual: Unidade = por_id.get(inimigo.presa)
		if atual != null and atual.pos.distance_to(ponto) <= alcance:
			continue
		inimigo.presa = _mais_proxima(grupos, ponto, alcance)
		if inimigo.presa == 0:
			continue
		if not inimigo.fora_da_rota:
			inimigo.fora_da_rota = true
			inimigo.pos = ponto
		if not inimigo.atacou_sem_bloqueio:
			inimigo.atacou_sem_bloqueio = true
			_registro.registrar_ataque_sem_bloqueio(inimigo.onda)


## Um passo de quem está fora do caminho e não está bloqueado: com presa, em linha reta até o
## contato com ela; sem presa, em linha reta de volta ao ponto do caminho em `s`, de onde saiu,
## e, chegando, volta ao caminho (segue no passo seguinte). Na velocidade dele.
func mover(tropas: Tropas, inimigos: Array[Inimigo]) -> void:
	# Só para consulta por id; nunca percorrido. Montado só se alguém tem presa.
	var por_id: Dictionary = {}
	for inimigo in inimigos:
		if inimigo.presa != 0:
			for tropa in tropas.em_campo:
				for unidade in tropa.unidades:
					por_id[unidade.id] = unidade
			break
	for inimigo in inimigos:
		if not inimigo.fora_da_rota or inimigo.bloqueador != 0:
			continue
		var passo := inimigo.ficha.velocidade * _fase.velocidade_base * Relogio.DURACAO_DO_PASSO
		var presa: Unidade = por_id.get(inimigo.presa)
		if presa != null:
			inimigo.pos = Mapa.aproximar(inimigo.pos, presa.pos, passo, _fase.contato_corpo_a_corpo)
			continue
		var volta := _mapa.ponto_no_caminho(inimigo.rota, inimigo.s)
		if Mapa.chega_no_passo(inimigo.pos, volta, passo):
			inimigo.pos = volta
			inimigo.fora_da_rota = false
		else:
			inimigo.pos = Mapa.aproximar(inimigo.pos, volta, passo)


## Quem pode ser presa, por tropa: as unidades vivas das tropas paradas no ponto. A tropa andando
## por ordem do jogador não serve de presa [C] (regra provisória até a retirada da N9c, pedido
## #129). Cada grupo leva o círculo que cobre as unidades, para pular a tropa inteira de longe.
func _grupos_de_presas(tropas: Tropas) -> Array[GrupoDePresas]:
	var grupos: Array[GrupoDePresas] = []
	for tropa in tropas.em_campo:
		if tropa.unidades.is_empty() or not tropas.esta_no_ponto(tropa):
			continue
		var grupo := GrupoDePresas.new()
		for unidade in tropa.unidades:
			if unidade.vida > 0.0:
				grupo.unidades.append(unidade)
				grupo.centro += unidade.pos
		if grupo.unidades.is_empty():
			continue
		grupo.centro /= grupo.unidades.size()
		for unidade in grupo.unidades:
			grupo.raio = maxf(grupo.raio, grupo.centro.distance_to(unidade.pos))
		grupos.append(grupo)
	return grupos


## O id da unidade mais próxima de `ponto` a até `alcance` (empate, menor id); 0 se ninguém.
static func _mais_proxima(grupos: Array[GrupoDePresas], ponto: Vector2, alcance: float) -> int:
	var escolhida: Unidade = null
	var menor := INF
	for grupo in grupos:
		if grupo.centro.distance_to(ponto) - grupo.raio > alcance:
			continue
		for unidade in grupo.unidades:
			var distancia := unidade.pos.distance_to(ponto)
			if distancia > alcance:
				continue
			if distancia < menor or (distancia == menor and unidade.id < escolhida.id):
				escolhida = unidade
				menor = distancia
	return escolhida.id if escolhida != null else 0
