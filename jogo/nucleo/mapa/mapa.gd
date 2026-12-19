class_name Mapa
extends RefCounted
## Mapa lógico da fase (GDD §10 e §11.1). As rotas só se ligam pela área do castelo,
## então não há busca em grafo: toda distância a pé é conta fechada. A travessia do
## castelo é uma linha reta entre os dois pontos.
## A área do castelo (#201) é o círculo de `raio_do_castelo` em volta de `centro_do_castelo`,
## cortado pelos `limites`: com o centro na borda de baixo do mapa, uma meia-lua. É convexa, então
## a reta entre dois pontos dela não sai dela.

## Tolerância para o fim da rota estar "na borda" da área do castelo (no arco), em u.
const TOLERANCIA_DA_BORDA := 0.05
## Quanto a tropa no castelo para além da meia vaga, longe da lateral, em u (#201): a caixa das unidades
## da ponta, perto da borda de baixo, fica mais perto da câmera e se abre na perspectiva; só com a meia
## vaga, a cavalaria no canto da praia sobrava 0,06 px dentro da tela em 1920. Com esta folga, uns 7.
const FOLGA_DAS_LATERAIS := 0.25
## Dois fins de rota mais perto que isto se confundem, em u.
const DISTANCIA_MINIMA_ENTRE_FINS := 0.5
## Folgas das comparações de distância, em u: sem elas, um erro de arredondamento custaria um
## passo a mais.
## Chegada ao portão e ao ponto de defesa: o s soma passos em precisão dupla.
const FOLGA_DA_CHEGADA := 0.000001
## Raio, contato e chegada da unidade ao seu lugar: `Vector2` é de precisão simples e o s do
## inimigo acumula 0,05 por passo (6,99999999999998 depois de 140 passos). 1/10 000 de u,
## invisível no jogo e bem menor que o passo de 0,05.
const FOLGA_DO_ALCANCE := 0.0001
## Pontos de torre (#202), em u. O centro do ponto fica a pelo menos esta distância do caminho de toda
## rota (o eixo e a travessia até o portão): na praia, 1 u fora da faixa de 5 u, junto à borda.
const DISTANCIA_MINIMA_DO_PONTO_DE_TORRE_AO_EIXO := 3.5
## Quanto o ponto de torre fica além do raio do castelo: o raio do disco do ponto desenhado.
const FOLGA_DO_PONTO_DE_TORRE_AO_CASTELO := 1.5
## Dois pontos de torre a menos que isto (dois discos) se sobrepõem.
const DISTANCIA_MINIMA_ENTRE_PONTOS_DE_TORRE := 3.0

var rotas: Array[Rota] = []
var portao: Vector2
## Sem valor na ficha, o portão.
var centro_do_castelo: Vector2
var raio_do_castelo: float
## A área do mapa, com as bordas: fora dela não há castelo.
var limites: Rect2
var pontos_de_torre: PackedVector2Array
## No castelo, a tropa para a esta distância das laterais dos limites: meia largura da
## vaga de uma tropa (`Formacao`) mais `FOLGA_DAS_LATERAIS`, para o bloco caber no mapa e na tela.
var margem_das_laterais: float

var _velocidade_base: float
## Calculado uma vez por rota: a conta roda para todo inimigo em todo passo.
var _comprimentos_ate_o_portao: PackedFloat64Array = PackedFloat64Array()


func _init(ficha: FichaFase) -> void:
	for pontos in ficha.rotas:
		rotas.append(Rota.new(pontos))
	portao = ficha.portao
	centro_do_castelo = ficha.centro_do_castelo if ficha.tem_centro_do_castelo else ficha.portao
	raio_do_castelo = ficha.raio_do_castelo
	limites = ficha.limites
	pontos_de_torre = ficha.pontos_de_torre
	_velocidade_base = ficha.velocidade_base
	margem_das_laterais = Formacao.new(ficha).meia_largura_da_vaga() + FOLGA_DAS_LATERAIS
	for rota in rotas:
		_comprimentos_ate_o_portao.append(rota.comprimento + rota.fim().distance_to(portao))


func ponto_de(p: Posicao) -> Vector2:
	if p.esta_no_castelo():
		return p.ponto
	return rotas[p.rota].ponto_em(p.s)


## Quanto o inimigo desta rota anda da entrada até o portão: a rota inteira mais a travessia do
## castelo (do fim da rota ao portão, em linha reta). Decisão do #83: a vida é tirada no portão.
func comprimento_ate_o_portao(rota: int) -> float:
	return _comprimentos_ate_o_portao[rota]


## Quanto falta para o inimigo chegar ao portão.
func falta_para_o_portao(inimigo: Inimigo) -> float:
	return comprimento_ate_o_portao(inimigo.rota) - inimigo.s


## Cópia de `inimigos` do mais avançado (menor falta até o portão) para o menos; empate, menor id.
## A falta de cada um é calculada uma vez, antes de ordenar. É a ordem do bloqueio (#105), do
## revide, da ajuda e da mira dos arqueiros do jogador.
func do_mais_avancado(inimigos: Array[Inimigo]) -> Array[Inimigo]:
	var faltas := PackedFloat64Array()
	var ordem: Array[int] = []
	for k in inimigos.size():
		faltas.append(falta_para_o_portao(inimigos[k]))
		ordem.append(k)
	ordem.sort_custom(func(i: int, j: int) -> bool:
		if faltas[i] != faltas[j]:
			return faltas[i] < faltas[j]
		return inimigos[i].id < inimigos[j].id)
	var lista: Array[Inimigo] = []
	for k in ordem:
		lista.append(inimigos[k])
	return lista


## Onde o inimigo está: fora do caminho (decisão #64), a posição real dele; no caminho, o ponto
## da rota enquanto o s dele cabe nela e, depois, o da travessia do castelo, sem passar do portão.
## Combate, torres, flechas e tela chegam ao ponto do inimigo só por aqui.
func ponto_do(inimigo: Inimigo) -> Vector2:
	if inimigo.fora_da_rota:
		return inimigo.pos
	return ponto_no_caminho_do(inimigo)


## O ponto do caminho no `s` do inimigo (fora do caminho, o de onde ele saiu). Medido de novo só
## quando o `s` ou a rota mudaram desde a última medida, e guardado nele: assim quem muda o `s`
## (o movimento, um teste) não precisa avisar ninguém.
func ponto_no_caminho_do(inimigo: Inimigo) -> Vector2:
	if inimigo.s != inimigo.s_do_ponto_guardado or inimigo.rota != inimigo.rota_do_ponto_guardado:
		inimigo.ponto_guardado = ponto_no_caminho(inimigo.rota, inimigo.s)
		inimigo.s_do_ponto_guardado = inimigo.s
		inimigo.rota_do_ponto_guardado = inimigo.rota
	return inimigo.ponto_guardado


## O ponto do caminho da rota (rota e travessia do castelo) à distância `s` da entrada. A tela usa
## para desenhar o inimigo um pouco adiante do `s` dele, entre dois passos.
func ponto_no_caminho(rota: int, s: float) -> Vector2:
	var r := rotas[rota]
	if s <= r.comprimento:
		return r.ponto_em(s)
	return r.fim().move_toward(portao, s - r.comprimento)


## Para onde o caminho aponta em `s`: o trecho da rota e, depois dela, a travessia em linha reta.
func direcao_no_caminho(rota: int, s: float) -> Vector2:
	var r := rotas[rota]
	if s <= r.comprimento:
		return r.direcao_em(s)
	return r.fim().direction_to(portao)


## Onde o inimigo está no caminho, como `Posicao`: na rota enquanto o s dele cabe nela; depois,
## no castelo. Fora do caminho vale o ponto de onde ele saiu, em `s`: é por ela que a distância a
## pé (o alcance das tropas) é medida [C].
func posicao_do(inimigo: Inimigo) -> Posicao:
	if inimigo.s <= rotas[inimigo.rota].comprimento:
		return Posicao.na_rota(inimigo.rota, inimigo.s)
	return Posicao.no_castelo(ponto_no_caminho_do(inimigo))


## Quem vai de `de` rumo a `para` andando `passo` chega neste passo a `parar_a` dele: falta no
## máximo o passo, com a folga do alcance.
static func chega_no_passo(de: Vector2, para: Vector2, passo: float, parar_a: float = 0.0) -> bool:
	return de.distance_to(para) - parar_a <= passo + FOLGA_DO_ALCANCE


## Anda `passo` de `de` rumo a `para`, em linha reta, e para a `parar_a` de distância dele.
## Quem já está a essa distância, ou menos, não se mexe; quem chega neste passo para exatamente lá.
static func aproximar(de: Vector2, para: Vector2, passo: float, parar_a: float = 0.0) -> Vector2:
	var distancia := de.distance_to(para)
	if distancia - parar_a <= 0.0:
		return de
	if chega_no_passo(de, para, passo, parar_a):
		return para + (de - para) / distancia * parar_a
	return de + (para - de) / distancia * passo


## Anda `passo` de `de` rumo a `destino` seguindo a linha da rota `rota`, em vez de cortar caminho (#280;
## GDD v0.11, §11.4: a unidade do contra-ataque vai e volta "pela rota"). Enquanto a projeção de `de` na
## rota está a mais de um passo da de `destino`, o passo vai em direção ao ponto da rota um passo adiante,
## no sentido do `destino`: o caminho segue a curva e a distância à linha só diminui (a corda de um passo
## nunca passa de um passo mais o desvio). Com a projeção a menos de um passo, vai em linha reta até o
## `destino` e para a `parar_a` dele. Quem já está a `parar_a` ou menos não se mexe.
func andar_pela_rota(de: Vector2, destino: Vector2, rota: int, passo: float, parar_a: float = 0.0) -> Vector2:
	if de.distance_to(destino) - parar_a <= 0.0:
		return de
	var r := rotas[rota]
	var s_de := r.s_mais_proximo(de)
	var falta := r.s_mais_proximo(destino) - s_de
	if absf(falta) <= passo:
		return aproximar(de, destino, passo, parar_a)
	return aproximar(de, r.ponto_em(s_de + signf(falta) * passo), passo)


func distancia_reta(a: Posicao, b: Posicao) -> float:
	return ponto_de(a).distance_to(ponto_de(b))


## O s de uma posição na rota, limitado à rota: fora dela vale a ponta.
func _s_na_rota(p: Posicao) -> float:
	return clampf(p.s, 0.0, rotas[p.rota].comprimento)


func distancia_a_pe(a: Posicao, b: Posicao) -> float:
	var sa := 0.0 if a.esta_no_castelo() else _s_na_rota(a)
	var sb := 0.0 if b.esta_no_castelo() else _s_na_rota(b)
	if a.esta_no_castelo() and b.esta_no_castelo():
		return a.ponto.distance_to(b.ponto)
	if a.esta_no_castelo():
		var rb := rotas[b.rota]
		return a.ponto.distance_to(rb.fim()) + (rb.comprimento - sb)
	if b.esta_no_castelo():
		var ra := rotas[a.rota]
		return (ra.comprimento - sa) + ra.fim().distance_to(b.ponto)
	if a.rota == b.rota:
		return absf(sa - sb)
	var rota_a := rotas[a.rota]
	var rota_b := rotas[b.rota]
	return (rota_a.comprimento - sa) + rota_a.fim().distance_to(rota_b.fim()) + (rota_b.comprimento - sb)


## Anda `distancia` de `de` rumo a `para`, pelo caminho da distância a pé: resto da rota de
## saída, travessia do castelo em linha reta e subida da rota de chegada. Nunca passa do
## destino. Devolve uma posição nova; não altera as recebidas.
func andar(de: Posicao, para: Posicao, distancia: float) -> Posicao:
	if distancia <= 0.0:
		return de.copia()
	if distancia >= distancia_a_pe(de, para):
		return para.copia()
	if not de.esta_no_castelo() and not para.esta_no_castelo() and de.rota == para.rota:
		var s_de := _s_na_rota(de)
		return Posicao.na_rota(de.rota, s_de + signf(_s_na_rota(para) - s_de) * distancia)
	var restante := distancia
	var origem := de.ponto
	if not de.esta_no_castelo():
		var rota_de := rotas[de.rota]
		var s_de := _s_na_rota(de)
		var resto_da_rota := rota_de.comprimento - s_de
		if restante <= resto_da_rota:
			return Posicao.na_rota(de.rota, s_de + restante)
		restante -= resto_da_rota
		origem = rota_de.fim()
	var chegada := para.ponto
	if not para.esta_no_castelo():
		chegada = rotas[para.rota].fim()
	var travessia := origem.distance_to(chegada)
	if restante <= travessia:
		return Posicao.no_castelo(origem.lerp(chegada, restante / travessia))
	restante -= travessia
	return Posicao.na_rota(para.rota, rotas[para.rota].comprimento - restante)


## Os pontos do caminho a pé de `de` até `para`, na ordem, começando no ponto de `de` e
## terminando no ponto de `para`: é a linha que a tela desenha. Segue o mesmo caminho de
## `andar` e tem o comprimento de `distancia_a_pe`. Sem pontos repetidos em sequência.
func caminho(de: Posicao, para: Posicao) -> PackedVector2Array:
	var pontos := PackedVector2Array()
	_acrescentar(pontos, ponto_de(de))
	if not de.esta_no_castelo() and not para.esta_no_castelo() and de.rota == para.rota:
		pontos.append_array(rotas[de.rota].vertices_entre(_s_na_rota(de), _s_na_rota(para)))
		_acrescentar(pontos, ponto_de(para))
		return pontos
	if not de.esta_no_castelo():
		var rota_de := rotas[de.rota]
		pontos.append_array(rota_de.vertices_entre(_s_na_rota(de), rota_de.comprimento))
		_acrescentar(pontos, rota_de.fim())
	if not para.esta_no_castelo():
		var rota_para := rotas[para.rota]
		_acrescentar(pontos, rota_para.fim())
		pontos.append_array(rota_para.vertices_entre(rota_para.comprimento, _s_na_rota(para)))
	_acrescentar(pontos, ponto_de(para))
	return pontos


## Só acrescenta se o ponto não repete o último.
func _acrescentar(pontos: PackedVector2Array, ponto: Vector2) -> void:
	if pontos.is_empty() or not pontos[pontos.size() - 1].is_equal_approx(ponto):
		pontos.append(ponto)


## Se `p` está na área do castelo: a até um raio do centro e dentro dos limites, bordas incluídas.
func dentro_do_castelo(p: Vector2) -> bool:
	return p.distance_to(centro_do_castelo) <= raio_do_castelo and nos_limites(p)


## Se `p` está dentro dos limites do mapa, com as quatro bordas (`Rect2.has_point` deixa de fora a
## da direita e a de baixo, e o centro da praia fica na de baixo).
func nos_limites(p: Vector2) -> bool:
	return p.x >= limites.position.x and p.x <= limites.end.x \
			and p.y >= limites.position.y and p.y <= limites.end.y


## O ponto do castelo onde a tropa para: a `margem_das_laterais` das laterais dos limites, para o
## bloco caber inteiro no mapa. Só o x muda; com o centro do castelo entre as margens, isso aproxima o
## ponto do centro, então ele continua no castelo.
func _longe_das_laterais(p: Vector2) -> Vector2:
	return Vector2(clampf(p.x, limites.position.x + margem_das_laterais, limites.end.x - margem_das_laterais), p.y)


## O ponto da borda da área do castelo para `p`, que está fora dela: projetado a partir do
## centro até o arco (se está fora do raio) e trazido para dentro dos limites. Com o centro nos
## limites, trazer para dentro não afasta do centro, então o ponto continua no castelo.
func _borda_do_castelo(p: Vector2) -> Vector2:
	var borda := p
	if p.distance_to(centro_do_castelo) > raio_do_castelo:
		borda = centro_do_castelo + (p - centro_do_castelo).normalized() * raio_do_castelo
	return Vector2(clampf(borda.x, limites.position.x, limites.end.x), clampf(borda.y, limites.position.y, limites.end.y))


## Onde um toque no mapa cai. Dentro do castelo é o próprio ponto, no castelo. Fora, é o
## ponto válido mais perto entre a borda do castelo e as rotas; em empate, a rota. No castelo, o
## ponto fica a meia largura da vaga de uma tropa das laterais dos limites (#201): o toque perto da
## lateral é aceito e a tropa para um pouco para dentro.
func posicao_mais_proxima(p: Vector2) -> Posicao:
	if dentro_do_castelo(p):
		return Posicao.no_castelo(_longe_das_laterais(p))
	var melhor_rota := -1
	var melhor_s := 0.0
	var melhor_distancia := INF
	for i in rotas.size():
		var s := rotas[i].s_mais_proximo(p)
		var distancia := p.distance_to(rotas[i].ponto_em(s))
		if distancia < melhor_distancia:
			melhor_distancia = distancia
			melhor_rota = i
			melhor_s = s
	var borda := _borda_do_castelo(p)
	var distancia_da_borda := p.distance_to(borda)
	if nos_limites(p):
		# Só o arco: a conta direta, sem o arredondamento de medir até o ponto projetado.
		distancia_da_borda = p.distance_to(centro_do_castelo) - raio_do_castelo
	if melhor_rota >= 0 and melhor_distancia <= distancia_da_borda:
		return Posicao.na_rota(melhor_rota, melhor_s)
	return Posicao.no_castelo(_longe_das_laterais(borda))


## Uma mensagem por problema; vazio quando o mapa está certo.
func problemas() -> PackedStringArray:
	var msgs := PackedStringArray()
	if rotas.is_empty():
		msgs.append("O mapa não tem nenhuma rota.")
	var completas: Array[int] = []
	for i in rotas.size():
		if rotas[i].numero_de_pontos() < 2:
			msgs.append("A rota %d tem menos de 2 pontos." % i)
			continue
		completas.append(i)
		var fora := absf(rotas[i].fim().distance_to(centro_do_castelo) - raio_do_castelo)
		if fora > TOLERANCIA_DA_BORDA:
			msgs.append("O fim da rota %d não está na borda da área do castelo." % i)
	for k in completas.size():
		for m in range(k + 1, completas.size()):
			var i := completas[k]
			var j := completas[m]
			if rotas[i].fim().distance_to(rotas[j].fim()) < DISTANCIA_MINIMA_ENTRE_FINS:
				msgs.append("Os fins da rota %d e da rota %d estão a menos de %s u um do outro." % [i, j, DISTANCIA_MINIMA_ENTRE_FINS])
	if raio_do_castelo <= 0.0:
		msgs.append("O raio do castelo precisa ser maior que zero.")
	elif not dentro_do_castelo(portao):
		msgs.append("O portão não está dentro da área do castelo.")
	if not nos_limites(centro_do_castelo):
		msgs.append("O centro do castelo está fora dos limites do mapa.")
	# O encaixe longe das laterais (`_longe_das_laterais`) só vale assim: com o mapa mais estreito que
	# duas margens, o mínimo passa do máximo e o ponto troca de lado; com o centro a menos de uma margem
	# de uma lateral, o encaixe pode tirar o ponto do castelo.
	if limites.size.x < 2.0 * margem_das_laterais:
		msgs.append("O mapa é mais estreito que duas margens das laterais (%s u)." % (2.0 * margem_das_laterais))
	elif centro_do_castelo.x < limites.position.x + margem_das_laterais \
			or centro_do_castelo.x > limites.end.x - margem_das_laterais:
		msgs.append("O centro do castelo está a menos de %s u de uma lateral dos limites." % margem_das_laterais)
	if _velocidade_base <= 0.0:
		msgs.append("A velocidade base precisa ser maior que zero.")
	msgs.append_array(_problemas_dos_pontos_de_torre(completas))
	return msgs


## Cada ponto de torre (#202): dentro dos limites, fora da área do castelo com a folga do disco, longe
## do caminho de toda rota completa e dos outros pontos. Uma mensagem por ponto e motivo.
func _problemas_dos_pontos_de_torre(completas: Array[int]) -> PackedStringArray:
	var msgs := PackedStringArray()
	for k in pontos_de_torre.size():
		var p := pontos_de_torre[k]
		if not nos_limites(p):
			msgs.append("O ponto de torre %d está fora dos limites do mapa." % k)
		if p.distance_to(centro_do_castelo) < raio_do_castelo + FOLGA_DO_PONTO_DE_TORRE_AO_CASTELO:
			msgs.append("O ponto de torre %d está dentro da área do castelo ou a menos de %s u dela." % [k, FOLGA_DO_PONTO_DE_TORRE_AO_CASTELO])
		for i in completas:
			var r := rotas[i]
			if p.distance_to(r.ponto_em(r.s_mais_proximo(p))) < DISTANCIA_MINIMA_DO_PONTO_DE_TORRE_AO_EIXO:
				msgs.append("O ponto de torre %d está a menos de %s u do eixo da rota %d." % [k, DISTANCIA_MINIMA_DO_PONTO_DE_TORRE_AO_EIXO, i])
			elif p.distance_to(Geometry2D.get_closest_point_to_segment(p, r.fim(), portao)) < DISTANCIA_MINIMA_DO_PONTO_DE_TORRE_AO_EIXO:
				msgs.append("O ponto de torre %d está a menos de %s u da travessia da rota %d até o portão." % [k, DISTANCIA_MINIMA_DO_PONTO_DE_TORRE_AO_EIXO, i])
		for m in k:
			if p.distance_to(pontos_de_torre[m]) < DISTANCIA_MINIMA_ENTRE_PONTOS_DE_TORRE:
				msgs.append("O ponto de torre %d está a menos de %s u do ponto de torre %d." % [k, DISTANCIA_MINIMA_ENTRE_PONTOS_DE_TORRE, m])
	return msgs
