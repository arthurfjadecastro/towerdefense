## Para os testes da tela (#199, #255): o que um ponto da tela mostra do cenário da `VistaDoMapa`. O raio
## da câmera até o plano do chão.
## - Sem cenário pintado: o chão ou o mar desenhados (os retângulos de `cenario_desenhado`, com os nós
##   `Chao` e `Mar` à vista), ou o fundo vazio.
## - Com cenário: a pintura (texel opaco do chão pintado) ou, onde ela não chega, a reserva (a cor de
##   fundo da vista, se for a do cenário; o chão e o mar lisos ficam escondidos).

const CHAO := "chão"
const PINTURA := "pintura"
const RESERVA := "reserva"
const VAZIO := "vazio"

static var _imagens := {}


## O que o ponto da tela mostra: `CHAO`, `PINTURA`, `RESERVA` ou `VAZIO`.
static func o_que_mostra(vista: VistaDoMapa, ponto_da_tela: Vector2) -> String:
	var no_chao := no_chao_em(vista, ponto_da_tela)
	if vista.cenario == null:
		return CHAO if _no_chao_liso(vista, no_chao) else VAZIO
	if no_chao != Vector2.INF and na_pintura(vista.cenario, no_chao):
		return PINTURA
	return RESERVA if cor_do_fundo(vista) == vista.cenario.cor_da_reserva else VAZIO


## Sem cenário: o ponto mostra o chão ou o mar desenhados e à vista.
static func tem_chao_em(vista: VistaDoMapa, ponto_da_tela: Vector2) -> bool:
	return _no_chao_liso(vista, no_chao_em(vista, ponto_da_tela))


## O ponto do chão (x, z) que a câmera enxerga no ponto da tela; `Vector2.INF` se o raio não chega ao chão.
static func no_chao_em(vista: VistaDoMapa, ponto_da_tela: Vector2) -> Vector2:
	var origem := vista.camera.project_ray_origin(ponto_da_tela)
	var direcao := vista.camera.project_ray_normal(ponto_da_tela)
	if direcao.y > -VistaDoMapa.LIMIAR_DO_RAIO_PARALELO:
		return Vector2.INF
	var distancia := -origem.y / direcao.y
	if distancia < 0.0:
		return Vector2.INF
	var ponto := origem + direcao * distancia
	return Vector2(ponto.x, ponto.z)


## O texel da pintura sob o ponto do chão é opaco (o descarte de alfa não o some)? Fora do plano, não.
static func na_pintura(cenario: CenarioPintado, ponto: Vector2) -> bool:
	var r := cenario.retangulo_do_chao
	if ponto == Vector2.INF or not r.has_point(ponto):
		return false
	var textura := cenario.textura_do_chao
	if not _imagens.has(textura):
		var imagem := textura.get_image()
		if imagem.is_compressed():
			imagem.decompress()
		_imagens[textura] = imagem
	var imagem: Image = _imagens[textura]
	var u := clampi(floori((ponto.x - r.position.x) / r.size.x * imagem.get_width()), 0, imagem.get_width() - 1)
	var v := clampi(floori((ponto.y - r.position.y) / r.size.y * imagem.get_height()), 0, imagem.get_height() - 1)
	return imagem.get_pixel(u, v).a >= 0.5


## A cor de fundo do ambiente da vista.
static func cor_do_fundo(vista: VistaDoMapa) -> Color:
	for filho in vista.get_children():
		if filho is WorldEnvironment:
			return (filho as WorldEnvironment).environment.background_color
	return Color.TRANSPARENT


static func _no_chao_liso(vista: VistaDoMapa, no_chao: Vector2) -> bool:
	if no_chao == Vector2.INF:
		return false
	var desenhado := vista.cenario_desenhado()
	for i in desenhado.size():
		var no := vista.get_node_or_null(["Chao", "Mar"][i]) as Node3D
		if no != null and no.is_visible_in_tree() and desenhado[i].has_point(no_chao):
			return true
	return false
