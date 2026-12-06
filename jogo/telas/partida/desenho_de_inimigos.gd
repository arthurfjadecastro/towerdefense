class_name DesenhoDeInimigos
extends Node3D
## Mostra os inimigos: uma caixa por inimigo, reaproveitada entre quadros. Provisório no
## visual, definitivo na estrutura. Não guarda estado de partida: a cada `atualizar`
## reposiciona tudo, então não há peça velha sobrando.
##
## Por que não MultiMesh: no export web (WebGL), as instâncias de um MultiMesh alteradas
## depois do primeiro desenho saíam erradas na tela (testado em 2026-12-04). Com dezenas
## de unidades, uma peça por inimigo é leve o bastante e usa o mesmo caminho do cenário.

## Tamanho desenhado (largura, altura, profundidade), constante da tela (H-04 aberta).
const TAMANHOS := {
	FichaUnidade.Linha.INFANTARIA: Vector3(0.8, 1.2, 0.8),
	FichaUnidade.Linha.ARQUEIRO: Vector3(0.6, 1.2, 0.6),
	FichaUnidade.Linha.CAVALARIA: Vector3(1.0, 1.5, 1.4),
}
const CORES := {
	FichaUnidade.Linha.INFANTARIA: Color(0.55, 0.2, 0.15),
	FichaUnidade.Linha.ARQUEIRO: Color(0.45, 0.2, 0.5),
	FichaUnidade.Linha.CAVALARIA: Color(0.3, 0.2, 0.15),
}
const CLAREAR_NIVEL_1 := 0.25
const ESCURECER_NIVEL_3 := 0.3
## O deslocamento lateral usa 5 faixas por inimigo (id % 5) dentro de 1/3 da largura da rota.
const FAIXAS := 5
const DIVISOR_DA_FAIXA := 6.0
## Quem ataca a mesma unidade (presa, ou o bloqueador, que é a unidade que ele ataca) fora do caminho
## fica no mesmo ponto no núcleo; a tela o espalha para dar para contar (T7, #117; só desenho). O 1º
## fica no ponto; os 6 seguintes num círculo de 0,9 u, de 60 em 60 graus; os outros num de 1,8 u, de
## 30 em 30 graus. O lugar vem da ordem da lista (a dos ids).
const RAIO_DO_1O_CIRCULO := 0.9
const LUGARES_DO_1O_CIRCULO := 6
const RAIO_DO_2O_CIRCULO := 1.8
const LUGARES_DO_2O_CIRCULO := 12
## Só entra no espalhamento quem está a até esta distância do primeiro do grupo: quem ainda anda até
## a presa continua no ponto real dele.
const ALCANCE_DO_GRUPO := 2.0
## Só vira grupo de atacantes, para o contador, de tantos para cima.
const MINIMO_PARA_CONTAR := 3
## As peças espalhadas são caixas de cor lisa e uma na frente da outra viram um borrão só: nos lugares
## de ordem ímpar do grupo a peça fica mais escura, para dar para ver onde uma acaba e outra começa.
const ESCURECER_NO_GRUPO := 0.3
## Quando o desvio da peça (faixa da rota, lugar no grupo) muda, ela vai do ponto antigo ao novo
## nesse tempo real, em vez de saltar.
const TEMPO_DA_SUAVIZACAO := 0.2

var _mapa: Mapa
var _largura_da_rota := 1.0
## Por linha (FichaUnidade.Linha): a malha da caixa, as peças já criadas e quantas estão em uso.
var _malhas: Dictionary = {}
var _pecas: Dictionary = {}
var _usadas: Dictionary = {}
## Os 9 materiais (três linhas em três níveis), montados uma vez: por linha, [nível 1, nível 2, nível 3].
var _materiais: Dictionary = {}
## Os mesmos 9 materiais, mais escuros, dos lugares ímpares de um grupo.
var _materiais_escuros: Dictionary = {}
## O lugar no grupo do último inimigo medido em `_posicao_de` (-1: fora de grupo).
var _ultimo_lugar := -1
## Quantas vezes a posição de uma peça foi gravada (só quando mudou; os testes conferem).
var _posicoes_gravadas := 0
## Por id do inimigo: o desvio que ele tem agora, a suavização em curso e o ponto da peça.
var _marcas: Dictionary = {}
var _quadro := 0
## Por unidade atacada, no quadro: o ponto do primeiro do grupo e quantos lugares já foram dados.
var _pontos_dos_grupos: Dictionary = {}
var _lugares_dos_grupos: Dictionary = {}
var _marcas_velhas: Array[int] = []
## Os grupos de atacantes do último quadro com `MINIMO_PARA_CONTAR` ou mais: o ponto real do primeiro
## (no mapa) e quantos entraram. Refeitos no lugar a cada `atualizar`.
var _centros_dos_grupos := PackedVector2Array()
var _quantos_dos_grupos := PackedInt32Array()


## O que o desenho sabe de cada inimigo de um quadro ao outro.
class Marca:
	extends RefCounted
	var alvo := Vector2.ZERO
	var desvio_inicial := Vector2.ZERO
	var andamento := 1.0
	var visto := 0
	var posicao := Vector3.ZERO


## Montar de novo apaga o que a chamada anterior criou.
func montar(mapa: Mapa, largura_da_rota: float) -> void:
	for filho in get_children():
		remove_child(filho)
		filho.queue_free()
	_malhas.clear()
	_pecas.clear()
	_usadas.clear()
	_materiais.clear()
	_materiais_escuros.clear()
	_marcas.clear()
	_mapa = mapa
	_largura_da_rota = largura_da_rota
	for linha in TAMANHOS:
		var caixa := BoxMesh.new()
		caixa.size = TAMANHOS[linha]
		_malhas[linha] = caixa
		var pecas: Array[MeshInstance3D] = []
		_pecas[linha] = pecas
		_usadas[linha] = 0
		_materiais[linha] = [_novo_material(_cor_de(linha, 1)), _novo_material(_cor_de(linha, 2)),
				_novo_material(_cor_de(linha, 3))]
		_materiais_escuros[linha] = [_novo_material(_cor_de(linha, 1).darkened(ESCURECER_NO_GRUPO)),
				_novo_material(_cor_de(linha, 2).darkened(ESCURECER_NO_GRUPO)),
				_novo_material(_cor_de(linha, 3).darkened(ESCURECER_NO_GRUPO))]


## `avanco_em_u` é só para suavizar entre dois passos: quanto cada inimigo de velocidade 1
## já andou desde o último passo. `delta` é o tempo real do quadro, que conta a suavização do desvio.
func atualizar(inimigos: Array[Inimigo], avanco_em_u: float, delta := TEMPO_DA_SUAVIZACAO) -> void:
	for linha in _usadas:
		_usadas[linha] = 0
	_quadro += 1
	_pontos_dos_grupos.clear()
	_lugares_dos_grupos.clear()
	for inimigo in inimigos:
		var linha := inimigo.ficha.linha
		var peca := _peca(linha, _usadas[linha])
		_usadas[linha] += 1
		var posicao := _posicao_de(inimigo, avanco_em_u, delta)
		if peca.position != posicao:
			peca.position = posicao
			_posicoes_gravadas += 1
		var material := _material_de(inimigo.ficha, _ultimo_lugar > 0 and _ultimo_lugar % 2 == 1)
		if peca.material_override != material:
			peca.material_override = material
		if not peca.visible:
			peca.visible = true
	for linha in _pecas:
		var pecas: Array[MeshInstance3D] = _pecas[linha]
		for i in range(_usadas[linha], pecas.size()):
			if pecas[i].visible:
				pecas[i].visible = false
	_centros_dos_grupos.clear()
	_quantos_dos_grupos.clear()
	for atacada in _pontos_dos_grupos:
		if _lugares_dos_grupos[atacada] >= MINIMO_PARA_CONTAR:
			_centros_dos_grupos.append(_pontos_dos_grupos[atacada])
			_quantos_dos_grupos.append(_lugares_dos_grupos[atacada])
	_esquecer_quem_saiu()


## Os grupos de 3 ou mais atacando a mesma unidade, com a mesma conta do espalhamento: `centro`
## (ponto do mapa do primeiro do grupo) e `quantos`. Para os testes; o desenho lê os vetores abaixo.
func grupos_de_atacantes() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for i in _centros_dos_grupos.size():
		lista.append({"centro": _centros_dos_grupos[i], "quantos": _quantos_dos_grupos[i]})
	return lista


func centros_dos_grupos() -> PackedVector2Array:
	return _centros_dos_grupos


func quantos_dos_grupos() -> PackedInt32Array:
	return _quantos_dos_grupos


## Onde a peça do inimigo está, no mundo, no último `atualizar` (já com o lugar no grupo e a
## suavização); `Vector3.INF` se o inimigo não foi desenhado. Barras, flechas e avisos usam este
## ponto, para não ficarem longe da peça.
func ponto_desenhado(id_do_inimigo: int) -> Vector3:
	var marca: Marca = _marcas.get(id_do_inimigo)
	return Vector3.INF if marca == null else marca.posicao


## Quantas posições de peça foram gravadas desde o início: quem não se mexeu não conta.
func posicoes_gravadas() -> int:
	return _posicoes_gravadas


func instancias_visiveis(linha: FichaUnidade.Linha) -> int:
	return _usadas[linha]


## Quantas peças da linha estão de fato visíveis (lê `visible` de cada uma).
func pecas_visiveis(linha: FichaUnidade.Linha) -> int:
	var total := 0
	for peca: MeshInstance3D in _pecas[linha]:
		if peca.visible:
			total += 1
	return total


func posicao_da_instancia(linha: FichaUnidade.Linha, indice: int) -> Vector3:
	var pecas: Array[MeshInstance3D] = _pecas[linha]
	return pecas[indice].position


## A peça de índice `indice` da linha; cria quando ainda não existe. As peças nunca são
## destruídas: as que sobram ficam escondidas.
func _peca(linha: FichaUnidade.Linha, indice: int) -> MeshInstance3D:
	var pecas: Array[MeshInstance3D] = _pecas[linha]
	while pecas.size() <= indice:
		var nova := MeshInstance3D.new()
		nova.mesh = _malhas[linha]
		nova.visible = false
		add_child(nova)
		pecas.append(nova)
	return pecas[indice]


## Nível 1 ou menos é a primeira cor da tabela, 3 ou mais a terceira, o resto a do meio.
func _material_de(ficha: FichaUnidade, escuro: bool) -> StandardMaterial3D:
	var por_nivel: Array = (_materiais_escuros if escuro else _materiais)[ficha.linha]
	return por_nivel[0 if ficha.nivel <= 1 else (2 if ficha.nivel >= 3 else 1)]


func _novo_material(cor: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = cor
	return material


## O primeiro da lista com aquela unidade como alvo define o ponto do grupo (`_pontos_dos_grupos`).
## Enquanto ele não chega à unidade, quem vem depois e está a mais de `ALCANCE_DO_GRUPO` dele não é
## espalhado: fica no ponto real.
func _posicao_de(inimigo: Inimigo, avanco_em_u: float, delta: float) -> Vector3:
	var ponto := _mapa.ponto_do(inimigo)
	var desvio := Vector2.ZERO
	_ultimo_lugar = -1
	# Fora do caminho (decisão #64) ele está na posição real: sem faixa nem avanço pela rota.
	if not inimigo.fora_da_rota:
		# O bloqueado está parado (GDD §11): adiantá-lo faria a peça tremer para a frente e para trás.
		var avanco := 0.0 if inimigo.bloqueador != 0 else avanco_em_u * inimigo.ficha.velocidade
		ponto = _mapa.ponto_no_caminho(inimigo.rota, inimigo.s + avanco)
		var direcao := _mapa.direcao_no_caminho(inimigo.rota, inimigo.s)
		var perpendicular := Vector2(-direcao.y, direcao.x)
		desvio = perpendicular * ((inimigo.id % FAIXAS) - 2) * _largura_da_rota / DIVISOR_DA_FAIXA
	else:
		_ultimo_lugar = _lugar_no_grupo(inimigo, ponto)
		desvio = deslocamento_do_lugar(_ultimo_lugar)
	ponto += _desvio_suavizado(inimigo.id, desvio, delta)
	var altura: float = (TAMANHOS[inimigo.ficha.linha] as Vector3).y
	var posicao := Vector3(ponto.x, altura / 2.0, ponto.y)
	(_marcas[inimigo.id] as Marca).posicao = posicao
	return posicao


## O lugar de quem ataca a mesma unidade que outros fora do caminho, na ordem da lista (0 = o ponto
## real); -1 se ele não faz parte de um grupo.
func _lugar_no_grupo(inimigo: Inimigo, ponto: Vector2) -> int:
	var atacada := inimigo.presa if inimigo.presa != 0 else inimigo.bloqueador
	if atacada == 0:
		return -1
	if not _pontos_dos_grupos.has(atacada):
		_pontos_dos_grupos[atacada] = ponto
		_lugares_dos_grupos[atacada] = 1
		return 0
	if ponto.distance_to(_pontos_dos_grupos[atacada]) > ALCANCE_DO_GRUPO:
		return -1
	var lugar: int = _lugares_dos_grupos[atacada]
	_lugares_dos_grupos[atacada] = lugar + 1
	return lugar


## O desvio do lugar `lugar` do grupo (0 = o do próprio ponto); passando dos lugares dos dois círculos,
## os seguintes repetem os do segundo.
static func deslocamento_do_lugar(lugar: int) -> Vector2:
	if lugar <= 0:
		return Vector2.ZERO  # inclui o -1, de quem não está num grupo
	if lugar <= LUGARES_DO_1O_CIRCULO:
		return Vector2.from_angle(deg_to_rad(360.0 / LUGARES_DO_1O_CIRCULO * (lugar - 1))) * RAIO_DO_1O_CIRCULO
	var indice := (lugar - 1 - LUGARES_DO_1O_CIRCULO) % LUGARES_DO_2O_CIRCULO
	return Vector2.from_angle(deg_to_rad(360.0 / LUGARES_DO_2O_CIRCULO * indice)) * RAIO_DO_2O_CIRCULO


## O desvio que a peça mostra: o alvo mais o que falta do caminho desde o desvio antigo, que diminui
## até zero em `TEMPO_DA_SUAVIZACAO` de tempo real. Peça nova nasce já no alvo.
func _desvio_suavizado(id: int, alvo: Vector2, delta: float) -> Vector2:
	var marca: Marca = _marcas.get(id)
	if marca == null:
		marca = Marca.new()
		marca.alvo = alvo
		_marcas[id] = marca
	marca.visto = _quadro
	marca.andamento = minf(1.0, marca.andamento + maxf(delta, 0.0) / TEMPO_DA_SUAVIZACAO)
	if alvo != marca.alvo:
		marca.desvio_inicial = marca.alvo + marca.desvio_inicial * (1.0 - smoothstep(0.0, 1.0, marca.andamento)) - alvo
		marca.alvo = alvo
		marca.andamento = 0.0
	return marca.alvo + marca.desvio_inicial * (1.0 - smoothstep(0.0, 1.0, marca.andamento))


## Esquece quem não foi desenhado neste quadro (morreu ou chegou ao castelo).
func _esquecer_quem_saiu() -> void:
	if _marcas.size() <= _contagem_do_quadro():
		return
	_marcas_velhas.clear()
	for id in _marcas:
		if (_marcas[id] as Marca).visto != _quadro:
			_marcas_velhas.append(id)
	for id in _marcas_velhas:
		_marcas.erase(id)


func _contagem_do_quadro() -> int:
	var total := 0
	for linha in _usadas:
		total += _usadas[linha]
	return total


static func _cor_de(linha: FichaUnidade.Linha, nivel: int) -> Color:
	var base: Color = CORES[linha]
	if nivel <= 1:
		return base.lightened(CLAREAR_NIVEL_1)
	if nivel >= 3:
		return base.darkened(ESCURECER_NIVEL_3)
	return base
