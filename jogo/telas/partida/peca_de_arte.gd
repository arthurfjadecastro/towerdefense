class_name PecaDeArte
extends RefCounted
## A peça que desenha uma unidade com arte (#197): um `Sprite3D` virado para a câmera, sem luz, com o
## filtro `nearest` (pixels nítidos) e a região da folha do quadro atual. Os pés da arte ficam no
## ponto do nó, que quem desenha põe no chão, no ponto da unidade. Sem MultiMesh nem uniforme por
## instância (ver `DesenhoDeInimigos`): uma peça por unidade, reaproveitada.
##
## A peça de quem vive corta o transparente por descarte: a profundidade ordena as unidades sem
## mistura. A do corpo mistura a transparência, para apagar aos poucos.


static func nova(do_corpo: bool) -> Sprite3D:
	var peca := Sprite3D.new()
	configurar(peca)
	peca.region_enabled = true
	if do_corpo:
		peca.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
		peca.transparent = true
	peca.visible = false
	return peca


## O jeito de desenhar arte em pixel no mundo, também o do castelo: virado para a câmera, sem luz,
## pixels nítidos, transparente cortado por descarte e o nó no ponto de baixo (sem centralizar).
static func configurar(sprite: Sprite3D) -> void:
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.shaded = false
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.centered = false


## Põe na `peca` o quadro de `animacao` em `agora`. Só grava o que mudou; devolve se a região mudou.
static func pintar(peca: Sprite3D, arte: ArteDaUnidade, animacao: AnimacaoDaUnidade, agora: float,
		tamanho_do_pixel: float) -> bool:
	var estado := animacao.estado
	var direcao := animacao.direcao
	var textura := arte.textura(estado, direcao)
	if peca.texture != textura:
		peca.texture = textura
	# Sem centralizar, o canto de baixo à esquerda da célula fica no nó; os pés sobem até ele.
	var deslocamento := Vector2(-arte.pes.x, -(arte.celula.y - arte.pes.y))
	if peca.offset != deslocamento:
		peca.offset = deslocamento
	if not is_equal_approx(peca.pixel_size, tamanho_do_pixel):
		peca.pixel_size = tamanho_do_pixel
	var regiao := arte.regiao(estado, direcao, animacao.quadro(agora))
	if peca.region_rect == regiao:
		return false
	peca.region_rect = regiao
	return true
