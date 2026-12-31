class_name DesenhoDeInimigos
extends Node3D
## Mostra os inimigos: uma peça por inimigo, reaproveitada entre quadros. Não guarda estado de
## partida: a cada `atualizar` reposiciona tudo, então não há peça velha sobrando.
##
## A peça é o sprite animado da folha da Grécia da linha (#197; `PecaDeArte`, `AnimacaoDaUnidade`),
## com os pés no ponto do inimigo no chão; sem a folha da linha, a caixa de antes. O nível continua
## distinguível pela tinta (`modulate`): nível 1 é a arte como veio, o 2 mais escuro, o 3 mais ainda.
## Quem morre (`INIMIGO_MORREU`) fica no chão como corpo por `AnimacaoDaUnidade.TEMPO_DO_CORPO`;
## quem chega ao castelo some na hora.
##
## Por que não MultiMesh: no export web (WebGL), as instâncias de um MultiMesh alteradas
## depois do primeiro desenho saíam erradas na tela (testado em 2026-12-04). Com dezenas
## de unidades, uma peça por inimigo é leve o bastante e usa o mesmo caminho do cenário.

## Tamanho (largura, altura, profundidade) para as barras de vida e para a caixa da linha sem folha.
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
## A tinta do nível, nos dois desenhos: a caixa (a cor da linha) é clareada no nível 1 e escurecida
## no 3. O sprite não clareia além da arte: o nível 1 é a arte, o 2 é a arte escurecida em
## `CLAREAR_NIVEL_1` e o 3 é o 2 escurecido em `ESCURECER_NIVEL_3`.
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
## As peças espalhadas, uma na frente da outra, viram um borrão só: nos lugares de ordem ímpar do
## grupo a peça fica mais escura, para dar para ver onde uma acaba e outra começa.
const ESCURECER_NO_GRUPO := 0.3
## Quando o desvio da peça (faixa da rota, lugar no grupo) muda, ela vai do ponto antigo ao novo
## nesse tempo real, em vez de saltar.
const TEMPO_DA_SUAVIZACAO := 0.2
## Folga, em segundos de jogo, na conta de quem andou no último passo: o tempo de jogo é uma soma de
## frações e não pode fazer quem anda parecer parado.
const FOLGA_DO_PASSO := 0.0001
## O chefe (#278): a arte dele é mais alta que a da infantaria (62 contra 49 px visíveis); a área do toque
## e o nome sobem junto. O nome fica acima da cabeça e da barra de vida, com a folga do número das tropas.
const ALTURA_DO_CHEFE := 62.0 / 49.0
const FOLGA_DO_NOME := DesenhoDeTropas.FOLGA_DO_NUMERO
const COR_DO_NOME_DO_CHEFE := Color(1, 0.45, 0.35)
## O chefe em fúria (pedido do John em 27/12/2026): avermelhado, e o nome diz.
const COR_DA_FURIA := Color(1, 0.5, 0.42)
const NOME_EM_FURIA := "%s em fúria"

## De onde vêm as folhas (os testes põem as suas antes de `montar`).
var folhas := FolhasDasUnidades.padrao()
## O desenho das tropas, para virar o inimigo que golpeia para a unidade (opcional).
var desenho_de_tropas: DesenhoDeTropas

var _mapa: Mapa
var _largura_da_rota := 1.0
## Por linha (FichaUnidade.Linha): a malha da caixa, a arte (nula: caixa), as peças já criadas e
## quantas estão em uso.
var _malhas: Dictionary = {}
var _artes: Dictionary = {}
## O chefe (#278): a arte dele (nula sem a folha: usa a da linha), as peças dele e o nome em cima.
var _arte_do_chefe: ArteDaUnidade
var _pecas_do_chefe: Array[Node3D] = []
var _usadas_do_chefe := 0
var _nome_do_chefe: Label3D
var _pecas: Dictionary = {}
var _usadas: Dictionary = {}
var _lado: AnimacaoDoLado
var _tamanho_do_pixel := 0.0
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
	## O `s` do último quadro e o tempo de jogo do quadro em que ele mudou.
	var s := NAN
	var s_mudou_em := 0.0


func _init() -> void:
	_lado = AnimacaoDoLado.new(self, Evento.Tipo.INIMIGO_MORREU, DirecaoDaArte.SUL, FichaUnidade.Lado.JOGADOR)


## Montar de novo apaga o que a chamada anterior criou.
func montar(mapa: Mapa, largura_da_rota: float) -> void:
	for filho in get_children():
		remove_child(filho)
		filho.queue_free()
	_malhas.clear()
	_artes.clear()
	_pecas.clear()
	_pecas_do_chefe.clear()
	_arte_do_chefe = folhas.arte_do_chefe()
	_nome_do_chefe = null
	_usadas.clear()
	_lado.limpar()
	_materiais.clear()
	_materiais_escuros.clear()
	_marcas.clear()
	_mapa = mapa
	_largura_da_rota = largura_da_rota
	_tamanho_do_pixel = folhas.tamanho_do_pixel_da_arte()
	for linha in TAMANHOS:
		var caixa := BoxMesh.new()
		caixa.size = TAMANHOS[linha]
		_malhas[linha] = caixa
		_artes[linha] = folhas.arte(FolhasDasUnidades.LADO_DO_INIMIGO, linha)
		var pecas: Array[Node3D] = []
		_pecas[linha] = pecas
		_usadas[linha] = 0
		_materiais[linha] = [_novo_material(_cor_de(linha, 1)), _novo_material(_cor_de(linha, 2)),
				_novo_material(_cor_de(linha, 3))]
		_materiais_escuros[linha] = [_novo_material(_cor_de(linha, 1).darkened(ESCURECER_NO_GRUPO)),
				_novo_material(_cor_de(linha, 2).darkened(ESCURECER_NO_GRUPO)),
				_novo_material(_cor_de(linha, 3).darkened(ESCURECER_NO_GRUPO))]


## Os eventos do quadro: quem morreu (`INIMIGO_MORREU`) vira corpo no próximo `atualizar`; a flecha de
## arqueiro inimigo que chegou (`UNIDADE_ATINGIDA_DE_LONGE`) diz para onde ele atirou.
func receber_eventos(eventos: Array[Evento]) -> void:
	_lado.receber_eventos(eventos)
	if desenho_de_tropas == null:
		return
	for evento in eventos:
		if evento.tipo == Evento.Tipo.UNIDADE_ATINGIDA_DE_LONGE and evento.inimigo != 0:
			var ponto := desenho_de_tropas.ponto_da_unidade(evento.valor)
			if ponto != Vector2.INF:
				_lado.acrescentar_tiro(evento.inimigo, Vector2.INF, ponto)


## As flechas em voo depois dos passos do quadro (`partida.projeteis.em_voo`): o arqueiro que atirou
## de longe vira para onde atirou (ver `AnimacaoDoLado`).
func receber_flechas(em_voo: Array[Projetil]) -> void:
	_lado.receber_flechas(em_voo)


## `avanco_em_u` é só para suavizar entre dois passos: quanto cada inimigo de velocidade de marcha 1
## já andou desde o último passo; só é somado a quem andou no último passo (`_andou_no_ultimo_passo`).
## `delta` é o tempo real do quadro, que conta a suavização do desvio.
## `agora`: o tempo de jogo das animações (`AnimacaoDaUnidade.tempo_de_jogo`), sem valor padrão: o
## mesmo `agora` em dois quadros congela as animações, e isso tem de ser de propósito (a pausa).
func atualizar(inimigos: Array[Inimigo], avanco_em_u: float, agora: float, delta := TEMPO_DA_SUAVIZACAO) -> void:
	for linha in _usadas:
		_usadas[linha] = 0
	_usadas_do_chefe = 0
	var chefe_desenhado := false
	_quadro += 1
	_pontos_dos_grupos.clear()
	_lugares_dos_grupos.clear()
	_lado.comecar_quadro()
	for inimigo in inimigos:
		var linha := inimigo.ficha.linha
		var arte := _arte_de(inimigo.ficha)
		var peca: Node3D
		if inimigo.ficha.chefe and _arte_do_chefe != null:
			peca = _peca_do_chefe(_usadas_do_chefe)
			_usadas_do_chefe += 1
		else:
			peca = _peca(linha, _usadas[linha])
			_usadas[linha] += 1
		var posicao := _posicao_de(inimigo, avanco_em_u, agora, delta)
		var escuro := _ultimo_lugar > 0 and _ultimo_lugar % 2 == 1
		if inimigo.ficha.chefe:
			chefe_desenhado = true
			_mostrar_o_nome(NOME_EM_FURIA % inimigo.ficha.nome if inimigo.em_furia else inimigo.ficha.nome, posicao)
		var para_o_alvo := _para_o_alvo(inimigo, posicao)
		var animacao := _lado.observar(inimigo.id, arte, agora, posicao, para_o_alvo, inimigo.espera, inimigo.vida,
				COR_DA_FURIA if inimigo.em_furia else modulado_de(inimigo.ficha.nivel, escuro))
		if para_o_alvo == Vector2.ZERO and inimigo.ficha.a_distancia:
			_lado.virar_quem_atirou(animacao, agora)
		if arte != null:
			if _lado.pintar(peca as Sprite3D, animacao, agora, _tamanho_do_pixel):
				_posicoes_gravadas += 1
		else:
			if peca.position != posicao:
				peca.position = posicao
				_posicoes_gravadas += 1
			var caixa := peca as MeshInstance3D
			var material := _material_de(inimigo.ficha, escuro)
			if caixa.material_override != material:
				caixa.material_override = material
		if not peca.visible:
			peca.visible = true
	for linha in _pecas:
		var pecas: Array[Node3D] = _pecas[linha]
		for i in range(_usadas[linha], pecas.size()):
			if pecas[i].visible:
				pecas[i].visible = false
	for i in range(_usadas_do_chefe, _pecas_do_chefe.size()):
		if _pecas_do_chefe[i].visible:
			_pecas_do_chefe[i].visible = false
	if not chefe_desenhado and _nome_do_chefe != null and _nome_do_chefe.visible:
		_nome_do_chefe.visible = false
	_lado.terminar_quadro(agora, _tamanho_do_pixel)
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


## A caixa do inimigo na tela, em volta da peça desenhada (o mesmo tamanho das barras de vida), como a
## `DesenhoDeTropas.area_na_tela`: é a área do toque e do arrasto sobre ele (#238). Vazia (tamanho zero
## na origem) se ele não foi desenhado; quem chama confere com `foi_desenhado`.
func area_na_tela(inimigo: Inimigo, camera: Camera3D) -> Rect2:
	var pe := ponto_desenhado(inimigo.id)
	if pe == Vector3.INF:
		return Rect2()
	var tamanho: Vector3 = TAMANHOS[inimigo.ficha.linha]
	if inimigo.ficha.chefe:
		tamanho *= ALTURA_DO_CHEFE
	var area := Rect2()
	var primeiro := true
	for altura in [0.0, tamanho.y]:
		for lado in [-1.0, 1.0]:
			for fundo in [-1.0, 1.0]:
				var ponto := camera.unproject_position(pe + Vector3(lado * tamanho.x / 2.0, altura, fundo * tamanho.z / 2.0))
				area = Rect2(ponto, Vector2.ZERO) if primeiro else area.expand(ponto)
				primeiro = false
	return area


func foi_desenhado(id_do_inimigo: int) -> bool:
	return _marcas.has(id_do_inimigo)


## Quantas posições de peça foram gravadas desde o início: quem não se mexeu não conta.
func posicoes_gravadas() -> int:
	return _posicoes_gravadas


func instancias_visiveis(linha: FichaUnidade.Linha) -> int:
	return _usadas[linha]


## Quantas peças da linha estão de fato visíveis (lê `visible` de cada uma; corpos à parte).
func pecas_visiveis(linha: FichaUnidade.Linha) -> int:
	var total := 0
	for peca: Node3D in _pecas[linha]:
		if peca.visible:
			total += 1
	return total


## Sprite: o ponto dos pés, no chão; caixa: o centro dela.
func posicao_da_instancia(linha: FichaUnidade.Linha, indice: int) -> Vector3:
	var pecas: Array[Node3D] = _pecas[linha]
	return pecas[indice].position


## A peça de índice `indice` da linha (o `Sprite3D` ou a caixa).
func peca_da_instancia(linha: FichaUnidade.Linha, indice: int) -> Node3D:
	var pecas: Array[Node3D] = _pecas[linha]
	return pecas[indice]


func corpos_visiveis() -> int:
	return _lado.corpos_visiveis()


func corpo(indice: int) -> Sprite3D:
	return _lado.corpo(indice)


func animacao_do_inimigo(id: int) -> AnimacaoDaUnidade:
	return _lado.animacoes.animacao_de(id)


## Quantas vezes a região (o quadro da folha) de uma peça foi gravada.
func regioes_gravadas() -> int:
	return _lado.regioes_gravadas


## A tinta do sprite do nível (ver `CLAREAR_NIVEL_1`); `escuro` nos lugares ímpares de um grupo.
static func modulado_de(nivel: int, escuro: bool) -> Color:
	var cor := Color.WHITE
	if nivel >= 2:
		cor = cor.darkened(CLAREAR_NIVEL_1)
	if nivel >= 3:
		cor = cor.darkened(ESCURECER_NIVEL_3)
	return cor.darkened(ESCURECER_NO_GRUPO) if escuro else cor


## A peça de índice `indice` da linha; cria quando ainda não existe: sprite se a linha tem arte,
## caixa se não. As peças nunca são destruídas: as que sobram ficam escondidas.
func _peca(linha: FichaUnidade.Linha, indice: int) -> Node3D:
	var pecas: Array[Node3D] = _pecas[linha]
	while pecas.size() <= indice:
		var nova: Node3D
		if _artes[linha] != null:
			nova = PecaDeArte.nova(false)
		else:
			var caixa := MeshInstance3D.new()
			caixa.mesh = _malhas[linha]
			nova = caixa
		nova.visible = false
		add_child(nova)
		pecas.append(nova)
	return pecas[indice]


## Do ponto desenhado do inimigo ao da unidade que ele ataca (presa ou bloqueador) ou em que mira;
## zero sem alvo ou sem o desenho das tropas.
func _para_o_alvo(inimigo: Inimigo, posicao: Vector3) -> Vector2:
	var alvo := inimigo.presa
	if alvo == 0:
		alvo = inimigo.mira if inimigo.mira != 0 else inimigo.bloqueador
	if alvo == 0 or desenho_de_tropas == null:
		return Vector2.ZERO
	var ponto := desenho_de_tropas.ponto_da_unidade(alvo)
	if ponto == Vector2.INF:
		return Vector2.ZERO
	return ponto - Vector2(posicao.x, posicao.z)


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
func _posicao_de(inimigo: Inimigo, avanco_em_u: float, agora: float, delta: float) -> Vector3:
	var marca: Marca = _marcas.get(inimigo.id)
	if marca == null:
		marca = Marca.new()
		_marcas[inimigo.id] = marca
	var ponto := _mapa.ponto_do(inimigo)
	var desvio := Vector2.ZERO
	_ultimo_lugar = -1
	# Fora do caminho (decisão #64) ele está na posição real: sem faixa nem avanço pela rota.
	if not inimigo.fora_da_rota:
		# Quem está parado na rota (o bloqueado, GDD §11; o arqueiro com a mira numa unidade, §11.4)
		# não é adiantado: a peça iria para a frente e voltaria a cada passo, e a animação o veria andar.
		var andou := inimigo.bloqueador == 0 and _andou_no_ultimo_passo(marca, inimigo.s, agora)
		# Na velocidade de marcha, a do bloco em que ele entrou (#207, decisão #240), não a da ficha.
		var avanco := avanco_em_u * inimigo.velocidade_de_marcha() if andou else 0.0
		ponto = _mapa.ponto_no_caminho(inimigo.rota, inimigo.s + avanco)
		var direcao := _mapa.direcao_no_caminho(inimigo.rota, inimigo.s)
		var perpendicular := Vector2(-direcao.y, direcao.x)
		desvio = perpendicular * ((inimigo.id % FAIXAS) - 2) * _largura_da_rota / DIVISOR_DA_FAIXA
	else:
		_ultimo_lugar = _lugar_no_grupo(inimigo, ponto)
		desvio = deslocamento_do_lugar(_ultimo_lugar)
	ponto += _desvio_suavizado(marca, desvio, delta)
	var altura := 0.0
	if _arte_de(inimigo.ficha) == null:
		altura = (TAMANHOS[inimigo.ficha.linha] as Vector3).y / 2.0
	var posicao := Vector3(ponto.x, altura, ponto.y)
	marca.posicao = posicao
	return posicao


## Andou pela rota no último passo: o `s` mudou há menos de um passo de jogo. Quem anda muda o `s` a
## cada passo, e o quadro que vê a mudança vem antes do passo seguinte. A tela não tem outro jeito de
## saber do arqueiro que parou para atirar: a `mira` dele se apaga no disparo, dentro do passo.
func _andou_no_ultimo_passo(marca: Marca, s: float, agora: float) -> bool:
	if s != marca.s:
		marca.s = s
		marca.s_mudou_em = agora
	return agora - marca.s_mudou_em < Relogio.DURACAO_DO_PASSO + FOLGA_DO_PASSO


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
func _desvio_suavizado(marca: Marca, alvo: Vector2, delta: float) -> Vector2:
	if marca.visto == 0:
		marca.alvo = alvo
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


## A arte de um inimigo: a do chefe para ele (#278; a da linha, se a folha dele falta), a da linha para os
## outros.
func _arte_de(ficha: FichaUnidade) -> ArteDaUnidade:
	if ficha.chefe and _arte_do_chefe != null:
		return _arte_do_chefe
	return _artes[ficha.linha]


func _peca_do_chefe(indice: int) -> Node3D:
	while _pecas_do_chefe.size() <= indice:
		var nova := PecaDeArte.nova(false)
		nova.visible = false
		add_child(nova)
		_pecas_do_chefe.append(nova)
	return _pecas_do_chefe[indice]


func _mostrar_o_nome(nome: String, posicao: Vector3) -> void:
	var altura := (TAMANHOS[FichaUnidade.Linha.INFANTARIA] as Vector3).y * ALTURA_DO_CHEFE + FOLGA_DO_NOME
	var onde := Vector3(posicao.x, altura, posicao.z)
	# Criado só quando o chefe aparece: montar de novo não deixa nó nenhum.
	if _nome_do_chefe == null:
		_nome_do_chefe = Label3D.new()
		_nome_do_chefe.name = "NomeDoChefe"
		_nome_do_chefe.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_nome_do_chefe.no_depth_test = true
		_nome_do_chefe.shaded = false
		_nome_do_chefe.font_size = DesenhoDeTropas.TAMANHO_DA_FONTE
		_nome_do_chefe.pixel_size = DesenhoDeTropas.TAMANHO_DO_PIXEL
		_nome_do_chefe.outline_size = DesenhoDeTropas.CONTORNO
		_nome_do_chefe.modulate = COR_DO_NOME_DO_CHEFE
		_nome_do_chefe.visible = false
		add_child(_nome_do_chefe)
	if _nome_do_chefe.text != nome:
		_nome_do_chefe.text = nome
	if _nome_do_chefe.position != onde:
		_nome_do_chefe.position = onde
	if not _nome_do_chefe.visible:
		_nome_do_chefe.visible = true


## O nome do chefe no mapa (para os testes): o texto, ou vazio se escondido.
func nome_do_chefe_visivel() -> String:
	return _nome_do_chefe.text if _nome_do_chefe != null and _nome_do_chefe.visible else ""
