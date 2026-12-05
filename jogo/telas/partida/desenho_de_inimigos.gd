class_name DesenhoDeInimigos
extends Node3D
## Mostra os inimigos em lote: um MultiMesh por linha de unidade. Provisório no visual
## (caixas), definitivo na estrutura. Não guarda estado de partida: a cada `atualizar`
## reescreve tudo, então não há instância velha sobrando.

const LOTE_DA_CAPACIDADE := 64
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
## Por linha: MultiMesh.
var _multimeshes: Dictionary = {}
## Por linha: onde cada instância foi posta. O servidor de render sem tela (testes e
## exportação headless) não devolve o que recebeu, então a leitura vem daqui.
var _posicoes: Dictionary = {}


func montar(mapa: Mapa, largura_da_rota: float) -> void:
	_mapa = mapa
	_largura_da_rota = largura_da_rota
	for linha in TAMANHOS:
		var caixa := BoxMesh.new()
		caixa.size = TAMANHOS[linha]
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.vertex_color_use_as_albedo = true
		caixa.material = material
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.use_colors = true
		multimesh.mesh = caixa
		multimesh.instance_count = 0
		var no := MultiMeshInstance3D.new()
		no.name = "Linha%d" % linha
		no.multimesh = multimesh
		add_child(no)
		_multimeshes[linha] = multimesh
		var vazia: Array[Vector3] = []
		_posicoes[linha] = vazia


## `avanco_em_u` é só para suavizar entre dois passos: quanto cada inimigo de velocidade 1
## já andou desde o último passo.
func atualizar(inimigos: Array[Inimigo], avanco_em_u: float) -> void:
	var usados := {}
	for linha in _multimeshes:
		usados[linha] = 0
		(_posicoes[linha] as Array[Vector3]).resize(_contar(inimigos, linha))
		_garantir_capacidade(linha, _contar(inimigos, linha))
	for inimigo in inimigos:
		var linha := inimigo.ficha.linha
		var indice: int = usados[linha]
		usados[linha] = indice + 1
		var multimesh: MultiMesh = _multimeshes[linha]
		var posicao := _posicao_de(inimigo, avanco_em_u)
		(_posicoes[linha] as Array[Vector3])[indice] = posicao
		multimesh.set_instance_transform(indice, Transform3D(Basis.IDENTITY, posicao))
		multimesh.set_instance_color(indice, _cor_de(inimigo.ficha))
	for linha in _multimeshes:
		(_multimeshes[linha] as MultiMesh).visible_instance_count = usados[linha]


func instancias_visiveis(linha: FichaUnidade.Linha) -> int:
	return (_multimeshes[linha] as MultiMesh).visible_instance_count


func posicao_da_instancia(linha: FichaUnidade.Linha, indice: int) -> Vector3:
	return (_posicoes[linha] as Array[Vector3])[indice]


func _contar(inimigos: Array[Inimigo], linha: FichaUnidade.Linha) -> int:
	var total := 0
	for inimigo in inimigos:
		if inimigo.ficha.linha == linha:
			total += 1
	return total


## Só cresce, de 64 em 64. Mudar `instance_count` apaga as instâncias, mas `atualizar`
## reescreve todas em seguida.
func _garantir_capacidade(linha: FichaUnidade.Linha, necessario: int) -> void:
	var multimesh: MultiMesh = _multimeshes[linha]
	if necessario > multimesh.instance_count:
		multimesh.instance_count = ceili(necessario / float(LOTE_DA_CAPACIDADE)) * LOTE_DA_CAPACIDADE


func _posicao_de(inimigo: Inimigo, avanco_em_u: float) -> Vector3:
	var rota := _mapa.rotas[inimigo.rota]
	var ponto := rota.ponto_em(inimigo.s + avanco_em_u * inimigo.ficha.velocidade)
	var direcao := rota.direcao_em(inimigo.s)
	var perpendicular := Vector2(-direcao.y, direcao.x)
	ponto += perpendicular * ((inimigo.id % FAIXAS) - 2) * _largura_da_rota / DIVISOR_DA_FAIXA
	var altura: float = (TAMANHOS[inimigo.ficha.linha] as Vector3).y
	return Vector3(ponto.x, altura / 2.0, ponto.y)


func _cor_de(ficha: FichaUnidade) -> Color:
	var base: Color = CORES[ficha.linha]
	if ficha.nivel <= 1:
		return base.lightened(CLAREAR_NIVEL_1)
	if ficha.nivel >= 3:
		return base.darkened(ESCURECER_NIVEL_3)
	return base
