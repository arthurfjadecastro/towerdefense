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
## A reserva: a cor de fundo da vista com cenário, que aparece onde a pintura não chega (as telas que
## enxergam além dela, como o tablet): a grama média da pintura (na praia, `Color8(90, 122, 5)`).
@export var cor_da_reserva: Color

@export_group("Castelo")
## A arte do castelo no lugar da de antes: desenhada com as regras de sempre (`VistaDoMapa`: 18 u de
## largura, a altura na proporção da arte, a base no chão recuada do portão).
@export var arte_do_castelo: Texture2D
## A linha dessa arte (de cima, a partir de 0) em que fica o centro da etiqueta `Castelo`: perto da ponta
## do arco do portão, sem encostar no que há acima dele (na arte de antes, a 46 de 116; na praia, a 32,
## abaixo do escudo do arco).
@export var linha_da_etiqueta_no_castelo: int
## O portão do desenho nessa arte, em colunas e linhas (de cima à esquerda, a partir de 0): a porta com
## a moldura do arco, até a base. Nenhum enfeite pode cobri-lo (o teste dos enfeites lê daqui).
@export var portao_no_castelo: Rect2i

@export_group("Pontos de torre")
## O disco de cada ponto de torre: deitado no chão, centrado no ponto da ficha (a pintura não tem os
## discos: mudou um ponto, o disco vai junto).
@export var arte_do_disco: Texture2D
## O diâmetro do disco no chão, em u.
@export var diametro_do_disco: float

@export_group("Enfeites")
## Tochas, tendas: artes em pé no chão, só de enfeite.
@export var enfeites: Array[EnfeiteDoCenario]

@export_group("Geometria da pintura")
## A geometria da fase em que a pintura foi feita: uma cópia, conferida contra a ficha da fase
## (`diferencas`) por um teste (a trava de `testes/dados/`) e pela `VistaDoMapa` ao montar, que desenha
## liso se não bate. Mudou a ficha, a pintura fica errada: refaça a pintura ou o cenário. Os pontos de
## torre não entram: os discos são desenhados por cima, no lugar da ficha.
@export var rotas: Array[PackedVector2Array]
@export var portao: Vector2
@export var limites: Rect2
@export var centro_do_castelo: Vector2
@export var raio_do_castelo: float
@export var largura_da_rota: float


## O que fazer quando a geometria gravada não é a da fase (a trava de `testes/dados/` e o aviso da vista).
const MENSAGEM_DA_TRAVA := "A pintura do cenário foi feita para outra geometria: refaça a pintura (veja jogo/arte/cenarios/praia_de_troia/LEIAME.md) ou atualize o cenário."


## O que difere entre a geometria em que a pintura foi feita e a da `fase`: as rotas ponto a ponto, o
## portão, os limites, a largura da rota e o centro e o raio do castelo que valem de fato (os do `Mapa`
## da fase: sem centro próprio, o centro é o portão). Vazio se tudo bate. Os pontos de torre não entram.
func diferencas(fase: FichaFase) -> Array[String]:
	var lista: Array[String] = []
	if rotas.size() != fase.rotas.size():
		lista.append("rotas: %d no cenário, %d na fase" % [rotas.size(), fase.rotas.size()])
	else:
		for i in fase.rotas.size():
			var pintada := rotas[i]
			var da_fase := fase.rotas[i]
			if pintada.size() != da_fase.size():
				lista.append("rota %d: %d pontos no cenário, %d na fase" % [i, pintada.size(), da_fase.size()])
				continue
			for j in da_fase.size():
				if pintada[j] != da_fase[j]:
					lista.append("rota %d, ponto %d: %s no cenário, %s na fase" % [i, j, pintada[j], da_fase[j]])
	if portao != fase.portao:
		lista.append("portão: %s no cenário, %s na fase" % [portao, fase.portao])
	if limites != fase.limites:
		lista.append("limites: %s no cenário, %s na fase" % [limites, fase.limites])
	var mapa := Mapa.new(fase)
	if centro_do_castelo != mapa.centro_do_castelo:
		lista.append("centro do castelo: %s no cenário, %s na fase" % [centro_do_castelo, mapa.centro_do_castelo])
	if raio_do_castelo != mapa.raio_do_castelo:
		lista.append("raio do castelo: %s no cenário, %s na fase" % [raio_do_castelo, mapa.raio_do_castelo])
	if largura_da_rota != fase.largura_da_rota:
		lista.append("largura da rota: %s no cenário, %s na fase" % [largura_da_rota, fase.largura_da_rota])
	return lista


## O cenário da fase de id `id_da_fase`, ou nulo se ela não tem um.
static func da_fase(id_da_fase: StringName) -> CenarioPintado:
	var caminho := CAMINHO % id_da_fase
	if not ResourceLoader.exists(caminho):
		return null
	return load(caminho) as CenarioPintado
