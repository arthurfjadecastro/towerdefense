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
## O número fica esta folga acima do topo da unidade mais alta da tropa, alta o bastante para não ficar
## sob as barras de vida (T7), que com a arte ficam acima da cabeça do sprite (#197).
const FOLGA_DO_NUMERO := 5.0
const TAMANHO_DA_FONTE := 48
const TAMANHO_DO_PIXEL := 0.02
const CONTORNO := 12
## O número da tropa selecionada.
const COR_DO_DESTAQUE := Color(1, 0.9, 0.2)
## O número da tropa que está levando flechada de longe (GDD §11.4); vale mais que o destaque.
const COR_SOB_FLECHAS := Color(1, 0.3, 0.25)
const TEXTO_SOB_FLECHAS := "Flechas!"
## A arte do herói (#277) é mais alta que a da infantaria (58 contra 46 px visíveis): o nome sobe junto.
const ALTURA_DO_HEROI := 58.0 / 46.0

## De onde vêm as folhas (os testes põem as suas antes do primeiro `atualizar`).
var folhas := FolhasDasUnidades.padrao()
## O desenho dos inimigos, para virar a unidade que golpeia para a peça do alvo (opcional).
var desenho_de_inimigos: DesenhoDeInimigos

var _malhas: Dictionary = {}
var _materiais: Dictionary = {}
var _sprites: Array[Sprite3D] = []
var _caixas: Array[MeshInstance3D] = []
## As peças desenhadas neste quadro, na ordem das tropas e das unidades (sprites e caixas juntos).
var _desenhadas: Array[Node3D] = []
var _sprites_usados := 0
var _caixas_usadas := 0
var _numeros: Array[Label3D] = []
var _destacada := 0
var _sob_flechas: Array[int] = []
var _numeros_usados := 0
var _areas_dos_numeros: Array[Rect2] = []
var _lado: AnimacaoDoLado
## Quantas posições de peça foram gravadas (só quando mudaram; os testes conferem).
var _posicoes_gravadas := 0


func _init() -> void:
	_lado = AnimacaoDoLado.new(self, Evento.Tipo.UNIDADE_MORREU, DirecaoDaArte.NORTE, FichaUnidade.Lado.INIMIGO)
	for linha in TAMANHOS:
		var caixa := BoxMesh.new()
		caixa.size = TAMANHOS[linha]
		_malhas[linha] = caixa
		_materiais[linha] = _novo_material(CoresDasUnidades.de(linha))


## Quantas posições de peça e de número foram gravadas: quem não se mexeu não conta.
func posicoes_gravadas() -> int:
	return _posicoes_gravadas


## Quantas vezes a região (o quadro da folha) de uma peça foi gravada.
func regioes_gravadas() -> int:
	return _lado.regioes_gravadas


## Os eventos do quadro: quem morreu (`UNIDADE_MORREU`) vira corpo no próximo `atualizar`.
func receber_eventos(eventos: Array[Evento]) -> void:
	_lado.receber_eventos(eventos)


## As flechas em voo depois dos passos do quadro (`partida.projeteis.em_voo`): o arqueiro que atirou
## de longe vira para onde atirou (ver `AnimacaoDoLado`).
func receber_flechas(em_voo: Array[Projetil]) -> void:
	_lado.receber_flechas(em_voo)


## `agora`: o tempo de jogo das animações (`AnimacaoDaUnidade.tempo_de_jogo`), sem valor padrão (ver
## `DesenhoDeInimigos.atualizar`).
func atualizar(tropas: Array[Tropa], agora: float) -> void:
	_sprites_usados = 0
	_caixas_usadas = 0
	_numeros_usados = 0
	_desenhadas.clear()
	_lado.comecar_quadro()
	var tamanho_do_pixel := folhas.tamanho_do_pixel_da_arte()
	for tropa in tropas:
		if tropa.unidades.is_empty():
			continue
		var soma := Vector2.ZERO
		var mais_alta := 0.0
		var fundo := INF
		for unidade in tropa.unidades:
			soma += unidade.pos
			fundo = minf(fundo, unidade.pos.y)
			mais_alta = maxf(mais_alta, (TAMANHOS[unidade.ficha.linha] as Vector3).y)
			_desenhar_unidade(unidade, agora, tamanho_do_pixel)
		var centro := soma / tropa.unidades.size()
		# Na fileira de trás (a de menor y, a mais alta na tela): com cada linha nas suas fileiras
		# (#264), o centro cai entre elas e o número ficava em cima das barras de vida de trás.
		# O herói (#277) leva o nome no lugar do número, mais alto: a arte dele é maior.
		var rotulo := tropa.unidades[0].ficha.nome if tropa.e_heroi() else ""
		if tropa.e_heroi():
			mais_alta *= ALTURA_DO_HEROI
		_desenhar_numero(tropa.id, Vector3(centro.x, mais_alta + FOLGA_DO_NUMERO, fundo), rotulo)
	_lado.terminar_quadro(agora, tamanho_do_pixel)
	_esconder_a_partir(_sprites, _sprites_usados)
	_esconder_a_partir(_caixas, _caixas_usadas)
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
	return _lado.corpos_visiveis()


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
	return _lado.corpo(indice).position


func regiao_do_corpo(indice: int) -> Rect2:
	return _lado.corpo(indice).region_rect


func cor_do_corpo(indice: int) -> Color:
	return _lado.corpo(indice).modulate


## A animação da unidade viva `id`, ou nula.
func animacao_da_unidade(id: int) -> AnimacaoDaUnidade:
	return _lado.animacoes.animacao_de(id)


## Onde a unidade `id` foi vista no último `atualizar` (no mapa), ou `Vector2.INF`.
func ponto_da_unidade(id: int) -> Vector2:
	var animacao := _lado.animacoes.animacao_de(id)
	return Vector2.INF if animacao == null else animacao.pos_vista


## O retângulo, na tela, de cada número visível, na ordem das tropas (`area_do_rotulo_na_tela`).
func areas_dos_numeros(camera: Camera3D) -> Array[Rect2]:
	_areas_dos_numeros.clear()
	for numero in _numeros:
		if numero.visible:
			_areas_dos_numeros.append(area_do_rotulo_na_tela(numero, camera))
	return _areas_dos_numeros


## O retângulo, na tela, do texto de um `Label3D` virado para a câmera (os números das tropas, a etiqueta
## do castelo): o texto com a fonte e o contorno, centrado no ponto do rótulo deslocado pelo `offset`, ao
## longo dos eixos da `camera`. O rótulo precisa estar na árvore.
static func area_do_rotulo_na_tela(rotulo: Label3D, camera: Camera3D) -> Rect2:
	var direita := camera.global_basis.x
	var cima := camera.global_basis.y
	var tamanho := ThemeDB.fallback_font.get_string_size(rotulo.text, HORIZONTAL_ALIGNMENT_LEFT, -1, rotulo.font_size)
	tamanho = (tamanho + Vector2.ONE * rotulo.outline_size) * rotulo.pixel_size
	var deslocamento := rotulo.offset * rotulo.pixel_size
	var centro := rotulo.global_position + direita * deslocamento.x + cima * deslocamento.y
	var a := camera.unproject_position(centro - direita * tamanho.x / 2.0 - cima * tamanho.y / 2.0)
	var b := camera.unproject_position(centro + direita * tamanho.x / 2.0 + cima * tamanho.y / 2.0)
	return Rect2(a, Vector2.ZERO).expand(b)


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
	var arte := folhas.arte_do_jogador(unidade.ficha)
	var peca: Node3D
	var posicao := Vector3(unidade.pos.x, 0.0, unidade.pos.y)
	if arte != null:
		peca = _peca_da_lista(_sprites, _sprites_usados)
		_sprites_usados += 1
	else:
		peca = _caixa(_caixas_usadas, linha)
		_caixas_usadas += 1
		posicao.y = (TAMANHOS[linha] as Vector3).y / 2.0
	var para_o_alvo := _para_o_alvo(unidade)
	var animacao := _lado.observar(unidade.id, arte, agora, posicao, para_o_alvo, unidade.espera, unidade.vida)
	if para_o_alvo == Vector2.ZERO and unidade.ficha.a_distancia:
		_lado.virar_quem_atirou(animacao, agora)
	if arte != null:
		if _lado.pintar(peca as Sprite3D, animacao, agora, tamanho_do_pixel):
			_posicoes_gravadas += 1
	elif peca.position != posicao:
		peca.position = posicao
		_posicoes_gravadas += 1
	if not peca.visible:
		peca.visible = true
	_desenhadas.append(peca)


## Do ponto da unidade ao do inimigo que ela ataca (bloqueado) ou em que mira; zero sem alvo ou sem o
## desenho dos inimigos.
func _para_o_alvo(unidade: Unidade) -> Vector2:
	var alvo := unidade.alvo if unidade.alvo != 0 else unidade.mira
	if alvo == 0 or desenho_de_inimigos == null:
		return Vector2.ZERO
	return AnimacaoDoLado.para_o_ponto(unidade.pos, desenho_de_inimigos.ponto_desenhado(alvo))


func _desenhar_numero(id_da_tropa: int, posicao: Vector3, rotulo := "") -> void:
	while _numeros.size() <= _numeros_usados:
		_numeros.append(_novo_numero())
	var numero := _numeros[_numeros_usados]
	_numeros_usados += 1
	if numero.position != posicao:
		numero.position = posicao
		_posicoes_gravadas += 1
	var sob_flechas := _sob_flechas.has(id_da_tropa)
	var base := rotulo if rotulo != "" else str(id_da_tropa)
	var texto := "%s %s" % [base, TEXTO_SOB_FLECHAS] if sob_flechas else base
	if numero.text != texto:
		numero.text = texto
	var cor := COR_SOB_FLECHAS if sob_flechas else (COR_DO_DESTAQUE if id_da_tropa == _destacada else Color.WHITE)
	if numero.modulate != cor:
		numero.modulate = cor
	if not numero.visible:
		numero.visible = true


## A peça `indice` da lista; cria quando ainda não existe. As peças nunca são destruídas.
func _peca_da_lista(lista: Array[Sprite3D], indice: int) -> Sprite3D:
	while lista.size() <= indice:
		var nova := PecaDeArte.nova(false)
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

