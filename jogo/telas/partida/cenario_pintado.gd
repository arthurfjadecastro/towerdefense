class_name CenarioPintado
extends Resource
## O cenário pintado de uma fase (#255): o que a tela precisa para desenhar a fase com a pintura no
## lugar das formas lisas. Só da tela: o núcleo e as fichas das fases não o conhecem. Mora junto da arte,
## em `res://arte/cenarios/<id da fase>/cenario.tres`, e a `VistaDoMapa` o acha pelo id da fase (fase
## sem a pasta é desenhada lisa, como as de fábrica dos testes).

## Onde fica o cenário de cada fase; `%s` é o id da fase.
const CAMINHO := "res://arte/cenarios/%s/cenario.tres"

## A pintura do chão, projetada no plano do chão (vista de cima, x para a direita, z para a câmera).
## Os texels fora do que a câmera de referência via são transparentes: ali aparece a reserva.
@export var textura_do_chao: Texture2D
## Onde o plano da pintura fica no chão, em x e z do mundo. O canto de x e z menores é a UV (0, 0).
@export var retangulo_do_chao: Rect2
## A cor do chão liso que continua por baixo da pintura, para as telas que enxergam além dela (tablet):
## a grama média da pintura (na praia, `Color8(90, 122, 5)`).
@export var cor_da_reserva: Color

@export_group("Geometria da pintura")
## A geometria da fase em que a pintura foi feita: uma cópia, conferida contra a ficha da fase por um
## teste (a trava de `testes/dados/`). Mudou a ficha, a pintura fica errada: refaça a pintura ou o
## cenário. Os pontos de torre não entram: os discos são desenhados por cima, no lugar da ficha.
@export var rotas: Array[PackedVector2Array]
@export var portao: Vector2
@export var limites: Rect2
@export var centro_do_castelo: Vector2
@export var raio_do_castelo: float
@export var largura_da_rota: float


## O cenário da fase de id `id_da_fase`, ou nulo se ela não tem um.
static func da_fase(id_da_fase: StringName) -> CenarioPintado:
	var caminho := CAMINHO % id_da_fase
	if not ResourceLoader.exists(caminho):
		return null
	return load(caminho) as CenarioPintado
