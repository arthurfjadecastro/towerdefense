class_name RostoDaUnidade
extends RefCounted
## O rosto (a cabeça e os ombros) de uma unidade, recortado da folha de sprites dela, na figura parada quase de
## frente: o retrato do herói, o painel de informação e o chamador da onda. O recorte é em pixel inteiro.

## O centro do rosto, em fração da altura visível a partir dos pés.
const ALTURA_DO_ROSTO := 0.72
const DIRECAO := DirecaoDaArte.SUDESTE
const SEGMENTOS := 48

var folha: Texture2D
var regiao := Rect2()


## O rosto de `arte` num quadrado de `lado` pixels da folha; nulo sem a arte.
static func de(arte: ArteDaUnidade, lado: float) -> RostoDaUnidade:
	if arte == null or not arte.valida():
		return null
	var estado := AnimacaoDaUnidade.Estado.PARADO
	var textura := arte.textura(estado, DIRECAO)
	if textura == null:
		return null
	var rosto := RostoDaUnidade.new()
	rosto.folha = textura
	var celula := arte.regiao(estado, DIRECAO, 0)
	var meio := (celula.position + Vector2(arte.pes.x, arte.pes.y - arte.altura_visivel * ALTURA_DO_ROSTO)).round()
	rosto.regiao = Rect2(meio - Vector2(lado, lado) / 2.0, Vector2(lado, lado))
	return rosto


static func do_inimigo(folhas: FolhasDasUnidades, ficha: FichaUnidade, lado: float) -> RostoDaUnidade:
	if folhas == null:
		return null
	var arte := folhas.arte_do_chefe() if ficha.chefe else null
	if arte == null:
		arte = folhas.arte(FolhasDasUnidades.LADO_DO_INIMIGO, ficha.linha)
	return de(arte, lado)


func quadro() -> AtlasTexture:
	var textura := AtlasTexture.new()
	textura.atlas = folha
	textura.region = regiao
	return textura


## O rosto num círculo de `raio` em volta de `centro`, desenhado por `no` (dentro do `_draw` dele).
func desenhar_redondo(no: CanvasItem, centro: Vector2, raio: float, cor := Color.WHITE) -> void:
	var pontos := PackedVector2Array()
	var uvs := PackedVector2Array()
	var tamanho := folha.get_size()
	for i in SEGMENTOS:
		var direcao := Vector2.from_angle(TAU * i / SEGMENTOS)
		pontos.append(centro + direcao * raio)
		uvs.append((regiao.get_center() + direcao * regiao.size.x / 2.0) / tamanho)
	no.draw_colored_polygon(pontos, cor, uvs, folha)
