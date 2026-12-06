class_name DesenhoDeTropas
extends Node3D
## Mostra as tropas do jogador (GDD §5.4): uma caixa por unidade viva e, por tropa, o número
## dela num `Label3D` virado para a câmera (o porta-estandarte: identifica a tropa sem
## depender da cor). Mesmo molde do `DesenhoDeInimigos`: peças reaproveitadas, as que sobram
## ficam escondidas, e a cada `atualizar` tudo é reposicionado. Sem MultiMesh (ver lá).

const TAMANHOS := {
	FichaUnidade.Linha.INFANTARIA: Vector3(0.8, 1.2, 0.8),
	FichaUnidade.Linha.ARQUEIRO: Vector3(0.6, 1.2, 0.6),
	FichaUnidade.Linha.CAVALARIA: Vector3(1.0, 1.5, 1.4),
}
const COR_INFANTARIA := Color(0.92, 0.56, 0.14)
const COR_ARQUEIRO := Color(0.22, 0.62, 0.3)
const COR_CAVALARIA := Color(0.82, 0.2, 0.2)
## Tropas de id ímpar clareadas, de id par escurecidas: o mesmo tipo se distingue entre tropas.
const CLAREAR_IMPAR := 0.18
const ESCURECER_PAR := 0.12
## O número fica esta folga acima do topo da unidade mais alta da tropa, alta o bastante para não ficar
## sob as barras de vida (T7).
const FOLGA_DO_NUMERO := 2.4
const TAMANHO_DA_FONTE := 48
const TAMANHO_DO_PIXEL := 0.02
const CONTORNO := 12
## O número da tropa selecionada.
const COR_DO_DESTAQUE := Color(1, 0.9, 0.2)
## O número da tropa que está levando flechada de longe (GDD §11.4); vale mais que o destaque.
const COR_SOB_FLECHAS := Color(1, 0.3, 0.25)
const TEXTO_SOB_FLECHAS := "Flechas!"

var _malhas: Dictionary = {}
var _pecas: Array[MeshInstance3D] = []
var _numeros: Array[Label3D] = []
var _usadas := 0
var _destacada := 0
var _sob_flechas: Array[int] = []
var _numeros_usados := 0
## Os 6 materiais (três linhas, tropa de id par e ímpar), montados uma vez: por linha, [par, ímpar].
var _materiais: Dictionary = {}
## Quantas posições de peça foram gravadas (só quando mudaram; os testes conferem).
var _posicoes_gravadas := 0


func _init() -> void:
	for linha in TAMANHOS:
		var caixa := BoxMesh.new()
		caixa.size = TAMANHOS[linha]
		_malhas[linha] = caixa
		_materiais[linha] = [_novo_material(_cor_de(linha, 0)), _novo_material(_cor_de(linha, 1))]


## Quantas posições de peça e de número foram gravadas: quem não se mexeu não conta.
func posicoes_gravadas() -> int:
	return _posicoes_gravadas


func atualizar(tropas: Array[Tropa]) -> void:
	_usadas = 0
	_numeros_usados = 0
	for tropa in tropas:
		if tropa.unidades.is_empty():
			continue
		var soma := Vector2.ZERO
		var mais_alta := 0.0
		for unidade in tropa.unidades:
			soma += unidade.pos
			mais_alta = maxf(mais_alta, (TAMANHOS[unidade.ficha.linha] as Vector3).y)
			_desenhar_unidade(unidade, tropa.id)
		var centro := soma / tropa.unidades.size()
		_desenhar_numero(tropa.id, Vector3(centro.x, mais_alta + FOLGA_DO_NUMERO, centro.y))
	for i in range(_usadas, _pecas.size()):
		if _pecas[i].visible:
			_pecas[i].visible = false
	for i in range(_numeros_usados, _numeros.size()):
		if _numeros[i].visible:
			_numeros[i].visible = false


## Pinta de amarelo o número da tropa `id_da_tropa` (0 = nenhuma) na próxima `atualizar`.
func destacar(id_da_tropa: int) -> void:
	_destacada = id_da_tropa


## As tropas que levam flechada de longe, na próxima `atualizar`: o número delas fica vermelho e
## ganha o texto `Flechas!` (o aviso não depende só da cor).
func marcar_sob_flechas(ids_das_tropas: Array[int]) -> void:
	_sob_flechas.assign(ids_das_tropas)


## Área de toque de uma tropa na tela: o retângulo que envolve as caixas das unidades vivas
## dela, projetadas pela câmera (base e topo de cada caixa). Sem folga: quem soma é o
## `AlvoDoToque`. Tropa sem unidades: retângulo vazio.
func area_na_tela(tropa: Tropa, camera: Camera3D) -> Rect2:
	var area := Rect2()
	var primeiro := true
	for unidade in tropa.unidades:
		var tamanho: Vector3 = TAMANHOS[unidade.ficha.linha]
		for altura in [0.0, tamanho.y]:
			for lado in [-1.0, 1.0]:
				for fundo in [-1.0, 1.0]:
					var canto := Vector3(unidade.pos.x + lado * tamanho.x / 2.0, altura,
							unidade.pos.y + fundo * tamanho.z / 2.0)
					var ponto := camera.unproject_position(canto)
					area = Rect2(ponto, Vector2.ZERO) if primeiro else area.expand(ponto)
					primeiro = false
	return area


## Quantas peças estão de fato visíveis (lê `visible` de cada uma).
func pecas_visiveis() -> int:
	var total := 0
	for peca in _pecas:
		if peca.visible:
			total += 1
	return total


## Na ordem: tropas na ordem de criação, unidades na ordem da tropa.
func posicao_da_peca(indice: int) -> Vector3:
	return _pecas[indice].position


func cor_da_peca(indice: int) -> Color:
	return (_pecas[indice].material_override as StandardMaterial3D).albedo_color


## Os textos dos números visíveis, na ordem das tropas.
func numeros_visiveis() -> PackedStringArray:
	var textos := PackedStringArray()
	for numero in _numeros:
		if numero.visible:
			textos.append(numero.text)
	return textos


func cor_do_numero(indice: int) -> Color:
	return _numeros[indice].modulate


func posicao_do_numero(indice: int) -> Vector3:
	return _numeros[indice].position


func _desenhar_unidade(unidade: Unidade, id_da_tropa: int) -> void:
	var linha := unidade.ficha.linha
	var peca := _peca(_usadas, linha)
	_usadas += 1
	var altura: float = (TAMANHOS[linha] as Vector3).y
	var posicao := Vector3(unidade.pos.x, altura / 2.0, unidade.pos.y)
	if peca.position != posicao:
		peca.position = posicao
		_posicoes_gravadas += 1
	var material := _material_de(linha, id_da_tropa)
	if peca.material_override != material:
		peca.material_override = material
	if not peca.visible:
		peca.visible = true


func _desenhar_numero(id_da_tropa: int, posicao: Vector3) -> void:
	while _numeros.size() <= _numeros_usados:
		_numeros.append(_novo_numero())
	var numero := _numeros[_numeros_usados]
	_numeros_usados += 1
	if numero.position != posicao:
		numero.position = posicao
		_posicoes_gravadas += 1
	var sob_flechas := _sob_flechas.has(id_da_tropa)
	var texto := "%d %s" % [id_da_tropa, TEXTO_SOB_FLECHAS] if sob_flechas else str(id_da_tropa)
	if numero.text != texto:
		numero.text = texto
	var cor := COR_SOB_FLECHAS if sob_flechas else (COR_DO_DESTAQUE if id_da_tropa == _destacada else Color.WHITE)
	if numero.modulate != cor:
		numero.modulate = cor
	if not numero.visible:
		numero.visible = true


func _peca(indice: int, linha: FichaUnidade.Linha) -> MeshInstance3D:
	while _pecas.size() <= indice:
		var nova := MeshInstance3D.new()
		nova.visible = false
		add_child(nova)
		_pecas.append(nova)
	var peca := _pecas[indice]
	if peca.mesh != _malhas[linha]:
		peca.mesh = _malhas[linha]
	return peca


func _novo_numero() -> Label3D:
	var numero := Label3D.new()
	numero.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	numero.no_depth_test = true
	numero.shaded = false
	numero.font_size = TAMANHO_DA_FONTE
	numero.pixel_size = TAMANHO_DO_PIXEL
	numero.outline_size = CONTORNO
	numero.visible = false
	add_child(numero)
	return numero


func _material_de(linha: FichaUnidade.Linha, id_da_tropa: int) -> StandardMaterial3D:
	var por_paridade: Array = _materiais[linha]
	return por_paridade[id_da_tropa % 2]


func _novo_material(cor: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = cor
	return material


static func _cor_de(linha: FichaUnidade.Linha, id_da_tropa: int) -> Color:
	var base := COR_INFANTARIA
	if linha == FichaUnidade.Linha.ARQUEIRO:
		base = COR_ARQUEIRO
	elif linha == FichaUnidade.Linha.CAVALARIA:
		base = COR_CAVALARIA
	if id_da_tropa % 2 == 1:
		return base.lightened(CLAREAR_IMPAR)
	return base.darkened(ESCURECER_PAR)
