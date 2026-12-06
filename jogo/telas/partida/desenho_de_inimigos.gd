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

var _mapa: Mapa
var _largura_da_rota := 1.0
## Por linha (FichaUnidade.Linha): a malha da caixa, as peças já criadas e quantas estão em uso.
var _malhas: Dictionary = {}
var _pecas: Dictionary = {}
var _usadas: Dictionary = {}
## Os 9 materiais (três linhas em três níveis), montados uma vez: por linha, [nível 1, nível 2, nível 3].
var _materiais: Dictionary = {}
## Quantas vezes a posição de uma peça foi gravada (só quando mudou; os testes conferem).
var _posicoes_gravadas := 0


## Montar de novo apaga o que a chamada anterior criou.
func montar(mapa: Mapa, largura_da_rota: float) -> void:
	for filho in get_children():
		remove_child(filho)
		filho.queue_free()
	_malhas.clear()
	_pecas.clear()
	_usadas.clear()
	_materiais.clear()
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


## `avanco_em_u` é só para suavizar entre dois passos: quanto cada inimigo de velocidade 1
## já andou desde o último passo.
func atualizar(inimigos: Array[Inimigo], avanco_em_u: float) -> void:
	for linha in _usadas:
		_usadas[linha] = 0
	for inimigo in inimigos:
		var linha := inimigo.ficha.linha
		var peca := _peca(linha, _usadas[linha])
		_usadas[linha] += 1
		var posicao := _posicao_de(inimigo, avanco_em_u)
		if peca.position != posicao:
			peca.position = posicao
			_posicoes_gravadas += 1
		var material := _material_de(inimigo.ficha)
		if peca.material_override != material:
			peca.material_override = material
		if not peca.visible:
			peca.visible = true
	for linha in _pecas:
		var pecas: Array[MeshInstance3D] = _pecas[linha]
		for i in range(_usadas[linha], pecas.size()):
			if pecas[i].visible:
				pecas[i].visible = false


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
func _material_de(ficha: FichaUnidade) -> StandardMaterial3D:
	var por_nivel: Array = _materiais[ficha.linha]
	return por_nivel[0 if ficha.nivel <= 1 else (2 if ficha.nivel >= 3 else 1)]


func _novo_material(cor: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = cor
	return material


func _posicao_de(inimigo: Inimigo, avanco_em_u: float) -> Vector3:
	var ponto := _mapa.ponto_do(inimigo)
	# Fora do caminho (decisão #64) ele está na posição real: sem faixa nem avanço pela rota.
	if not inimigo.fora_da_rota:
		# O bloqueado está parado (GDD §11): adiantá-lo faria a peça tremer para a frente e para trás.
		var avanco := 0.0 if inimigo.bloqueador != 0 else avanco_em_u * inimigo.ficha.velocidade
		ponto = _mapa.ponto_no_caminho(inimigo.rota, inimigo.s + avanco)
		var direcao := _mapa.direcao_no_caminho(inimigo.rota, inimigo.s)
		var perpendicular := Vector2(-direcao.y, direcao.x)
		ponto += perpendicular * ((inimigo.id % FAIXAS) - 2) * _largura_da_rota / DIVISOR_DA_FAIXA
	var altura: float = (TAMANHOS[inimigo.ficha.linha] as Vector3).y
	return Vector3(ponto.x, altura / 2.0, ponto.y)


static func _cor_de(linha: FichaUnidade.Linha, nivel: int) -> Color:
	var base: Color = CORES[linha]
	if nivel <= 1:
		return base.lightened(CLAREAR_NIVEL_1)
	if nivel >= 3:
		return base.darkened(ESCURECER_NIVEL_3)
	return base
