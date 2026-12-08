class_name DesenhoDeTropas
extends Node3D
## Mostra as tropas do jogador (GDD §5.4): uma peça por unidade viva e, por tropa, o número dela num
## `Label3D` virado para a câmera (o porta-estandarte: identifica a tropa sem depender da cor). Mesmo
## molde do `DesenhoDeInimigos`: peças reaproveitadas, as que sobram ficam escondidas, e a cada
## `atualizar` tudo é reposicionado. Sem MultiMesh (ver lá).
##
## A peça é o sprite animado da folha de Troia da linha (#197; `PecaDeArte`, `AnimacaoDaUnidade`),
## com os pés no ponto da unidade; sem a folha da linha, a caixa de antes. Quem morre fica no chão
## como corpo por `AnimacaoDaUnidade.TEMPO_DO_CORPO` (só com arte), guardado aqui, não no núcleo.

## O tamanho da unidade para o toque, as barras de vida e a altura do número (e da caixa sem arte).
const TAMANHOS := {
	FichaUnidade.Linha.INFANTARIA: Vector3(0.8, 1.2, 0.8),
	FichaUnidade.Linha.ARQUEIRO: Vector3(0.6, 1.2, 0.6),
	FichaUnidade.Linha.CAVALARIA: Vector3(1.0, 1.5, 1.4),
}
## A cor da caixa da linha que ainda não tem folha.
const COR_INFANTARIA := Color(0.92, 0.56, 0.14)
const COR_ARQUEIRO := Color(0.22, 0.62, 0.3)
const COR_CAVALARIA := Color(0.82, 0.2, 0.2)
## O número fica esta folga acima do topo da unidade mais alta da tropa, alta o bastante para não ficar
## sob as barras de vida (T7), que com a arte ficam acima da cabeça do sprite (#197).
const FOLGA_DO_NUMERO := 3.8
const TAMANHO_DA_FONTE := 48
const TAMANHO_DO_PIXEL := 0.02
const CONTORNO := 12
## O número da tropa selecionada.
const COR_DO_DESTAQUE := Color(1, 0.9, 0.2)
## O número da tropa que está levando flechada de longe (GDD §11.4); vale mais que o destaque.
const COR_SOB_FLECHAS := Color(1, 0.3, 0.25)
const TEXTO_SOB_FLECHAS := "Flechas!"

## De onde vêm as folhas (os testes põem as suas antes do primeiro `atualizar`).
var folhas := FolhasDasUnidades.padrao()
## O desenho dos inimigos, para virar a unidade que golpeia para a peça do alvo (opcional).
var desenho_de_inimigos: DesenhoDeInimigos

var _malhas: Dictionary = {}
var _materiais: Dictionary = {}
var _sprites: Array[Sprite3D] = []
var _caixas: Array[MeshInstance3D] = []
var _corpos: Array[Sprite3D] = []
## As peças desenhadas neste quadro, na ordem das tropas e das unidades (sprites e caixas juntos).
var _desenhadas: Array[Node3D] = []
var _sprites_usados := 0
var _caixas_usadas := 0
var _corpos_usados := 0
var _numeros: Array[Label3D] = []
var _destacada := 0
var _sob_flechas: Array[int] = []
var _numeros_usados := 0
var _animacoes := AnimacoesDasUnidades.new()
var _mortes: Array[int] = []
## Quantas posições de peça foram gravadas (só quando mudaram; os testes conferem).
var _posicoes_gravadas := 0
var _regioes_gravadas := 0


func _init() -> void:
	for linha in TAMANHOS:
		var caixa := BoxMesh.new()
		caixa.size = TAMANHOS[linha]
		_malhas[linha] = caixa
		_materiais[linha] = _novo_material(_cor_de(linha))


## Quantas posições de peça e de número foram gravadas: quem não se mexeu não conta.
func posicoes_gravadas() -> int:
	return _posicoes_gravadas


## Quantas vezes a região (o quadro da folha) de uma peça foi gravada.
func regioes_gravadas() -> int:
	return _regioes_gravadas


## Os eventos do quadro: quem morreu (`UNIDADE_MORREU`) vira corpo no próximo `atualizar`.
func receber_eventos(eventos: Array[Evento]) -> void:
	_mortes.clear()
	for evento in eventos:
		if evento.tipo == Evento.Tipo.UNIDADE_MORREU:
			_mortes.append(evento.valor)
	_animacoes.receber_mortes(_mortes)


## `agora`: o tempo de jogo das animações (`AnimacaoDaUnidade.tempo_de_jogo`), sem valor padrão (ver
## `DesenhoDeInimigos.atualizar`).
func atualizar(tropas: Array[Tropa], agora: float) -> void:
	_sprites_usados = 0
	_caixas_usadas = 0
	_numeros_usados = 0
	_desenhadas.clear()
	_animacoes.comecar_quadro()
	var tamanho_do_pixel := folhas.tamanho_do_pixel_da_arte()
	for tropa in tropas:
		if tropa.unidades.is_empty():
			continue
		var soma := Vector2.ZERO
		var mais_alta := 0.0
		for unidade in tropa.unidades:
			soma += unidade.pos
			mais_alta = maxf(mais_alta, (TAMANHOS[unidade.ficha.linha] as Vector3).y)
			_desenhar_unidade(unidade, agora, tamanho_do_pixel)
		var centro := soma / tropa.unidades.size()
		_desenhar_numero(tropa.id, Vector3(centro.x, mais_alta + FOLGA_DO_NUMERO, centro.y))
	_animacoes.terminar_quadro(agora)
	_desenhar_corpos(agora, tamanho_do_pixel)
	_esconder_a_partir(_sprites, _sprites_usados)
	_esconder_a_partir(_caixas, _caixas_usadas)
	_esconder_a_partir(_corpos, _corpos_usados)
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


## Quantas peças de unidade viva estão de fato visíveis (lê `visible` de cada uma; corpos à parte).
func pecas_visiveis() -> int:
	return _contar_visiveis(_sprites) + _contar_visiveis(_caixas)


func corpos_visiveis() -> int:
	return _contar_visiveis(_corpos)


## Na ordem: tropas na ordem de criação, unidades na ordem da tropa. Sprite: o ponto dos pés, no chão;
## caixa: o centro dela.
func posicao_da_peca(indice: int) -> Vector3:
	return _desenhadas[indice].position


## A tinta da peça: `modulate` do sprite, ou a cor da caixa.
func cor_da_peca(indice: int) -> Color:
	var peca := _desenhadas[indice]
	if peca is Sprite3D:
		return (peca as Sprite3D).modulate
	return ((peca as MeshInstance3D).material_override as StandardMaterial3D).albedo_color


func textura_da_peca(indice: int) -> Texture2D:
	return (_desenhadas[indice] as Sprite3D).texture


func regiao_da_peca(indice: int) -> Rect2:
	return (_desenhadas[indice] as Sprite3D).region_rect


func posicao_do_corpo(indice: int) -> Vector3:
	return _corpos[indice].position


func regiao_do_corpo(indice: int) -> Rect2:
	return _corpos[indice].region_rect


func cor_do_corpo(indice: int) -> Color:
	return _corpos[indice].modulate


## A animação da unidade viva `id`, ou nula.
func animacao_da_unidade(id: int) -> AnimacaoDaUnidade:
	return _animacoes.animacao_de(id)


## Onde a unidade `id` foi vista no último `atualizar` (no mapa), ou `Vector2.INF`.
func ponto_da_unidade(id: int) -> Vector2:
	var animacao := _animacoes.animacao_de(id)
	return Vector2.INF if animacao == null else animacao.pos_vista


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


func _desenhar_unidade(unidade: Unidade, agora: float, tamanho_do_pixel: float) -> void:
	var linha := unidade.ficha.linha
	var arte := folhas.arte(FolhasDasUnidades.LADO_DO_JOGADOR, linha)
	var animacao := _animacoes.observar(unidade.id, arte, agora, unidade.pos, _para_o_alvo(unidade),
			unidade.espera, unidade.vida)
	var peca: Node3D
	var posicao: Vector3
	if arte != null:
		var sprite := _peca_da_lista(_sprites, _sprites_usados, false)
		_sprites_usados += 1
		if PecaDeArte.pintar(sprite, arte, animacao, agora, tamanho_do_pixel):
			_regioes_gravadas += 1
		peca = sprite
		posicao = Vector3(unidade.pos.x, 0.0, unidade.pos.y)
	else:
		var caixa := _caixa(_caixas_usadas, linha)
		_caixas_usadas += 1
		peca = caixa
		posicao = Vector3(unidade.pos.x, (TAMANHOS[linha] as Vector3).y / 2.0, unidade.pos.y)
	if peca.position != posicao:
		peca.position = posicao
		_posicoes_gravadas += 1
	if not peca.visible:
		peca.visible = true
	animacao.ponto = posicao
	_desenhadas.append(peca)


## Do ponto da unidade ao do inimigo que ela ataca (bloqueado) ou em que mira; zero sem alvo ou sem o
## desenho dos inimigos.
func _para_o_alvo(unidade: Unidade) -> Vector2:
	var alvo := unidade.alvo if unidade.alvo != 0 else unidade.mira
	if alvo == 0 or desenho_de_inimigos == null:
		return Vector2.ZERO
	var ponto := desenho_de_inimigos.ponto_desenhado(alvo)
	if ponto == Vector3.INF:
		return Vector2.ZERO
	return Vector2(ponto.x, ponto.z) - unidade.pos


func _desenhar_corpos(agora: float, tamanho_do_pixel: float) -> void:
	_corpos_usados = 0
	for corpo in _animacoes.corpos():
		if corpo.arte == null:
			continue
		var peca := _peca_da_lista(_corpos, _corpos_usados, true)
		_corpos_usados += 1
		PecaDeArte.pintar(peca, corpo.arte, corpo, agora, tamanho_do_pixel)
		if peca.position != corpo.ponto:
			peca.position = corpo.ponto
		var cor := Color(corpo.cor, corpo.transparencia(agora))
		if peca.modulate != cor:
			peca.modulate = cor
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


## A peça `indice` da lista; cria quando ainda não existe. As peças nunca são destruídas.
func _peca_da_lista(lista: Array[Sprite3D], indice: int, do_corpo: bool) -> Sprite3D:
	while lista.size() <= indice:
		var nova := PecaDeArte.nova(do_corpo)
		add_child(nova)
		lista.append(nova)
	return lista[indice]


func _caixa(indice: int, linha: FichaUnidade.Linha) -> MeshInstance3D:
	while _caixas.size() <= indice:
		var nova := MeshInstance3D.new()
		nova.visible = false
		add_child(nova)
		_caixas.append(nova)
	var caixa := _caixas[indice]
	if caixa.mesh != _malhas[linha]:
		caixa.mesh = _malhas[linha]
	if caixa.material_override != _materiais[linha]:
		caixa.material_override = _materiais[linha]
	return caixa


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


func _novo_material(cor: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = cor
	return material


static func _esconder_a_partir(pecas: Array, inicio: int) -> void:
	for i in range(inicio, pecas.size()):
		var peca: Node3D = pecas[i]
		if peca.visible:
			peca.visible = false


static func _contar_visiveis(pecas: Array) -> int:
	var total := 0
	for peca: Node3D in pecas:
		if peca.visible:
			total += 1
	return total


static func _cor_de(linha: FichaUnidade.Linha) -> Color:
	if linha == FichaUnidade.Linha.ARQUEIRO:
		return COR_ARQUEIRO
	if linha == FichaUnidade.Linha.CAVALARIA:
		return COR_CAVALARIA
	return COR_INFANTARIA
