class_name Formacao
extends RefCounted
## Geometria das tropas no mapa (GDD §5.4). Tudo em unidades de mapa; as medidas vêm da fase.
## "Local" quer dizer: x = para o lado (atravessado na rota), y = para trás (na direção do castelo). As
## vagas crescem para trás nas rotas e nos pontos do castelo fora do portão; o grupo que espera no portão
## cresce para a frente, y local negativo (#252, `deslocamento_da_vaga_no_portao`).

var _fase: FichaFase


func _init(fase: FichaFase) -> void:
	_fase = fase


## Pontos de defesa a menos que isso, a pé, são "o mesmo ponto".
func distancia_do_mesmo_ponto() -> float:
	return _fase.distancia_do_mesmo_ponto


## Do centro da vaga de uma tropa até a beira dela (#201): a vaga é o lugar que uma tropa ocupa, um
## bloco de 5 mais folga.
func meia_largura_da_vaga() -> float:
	return _fase.largura_da_vaga / 2.0


## Lugar local de cada unidade de um bloco de `quantidade` unidades. A fileira da frente
## fica em y = 0 e as de trás em y = 1, 2…; cada fileira é centrada em x = 0. Vale em todo ponto, no
## portão também: lá o que cresce para a frente são as vagas, não as unidades do bloco.
func lugares(quantidade: int) -> PackedVector2Array:
	var por_fileira := _fase.unidades_por_fileira
	var espaco := _fase.espaco_entre_unidades
	var pontos := PackedVector2Array()
	for i in quantidade:
		var fileira := i / por_fileira
		var na_fileira := mini(por_fileira, quantidade - fileira * por_fileira)
		var coluna := i % por_fileira
		var x := (coluna - (na_fileira - 1) / 2.0) * espaco
		pontos.append(Vector2(x, fileira * espaco))
	return pontos


## Deslocamento local da vaga nas rotas e nos pontos do castelo fora do portão: 0 no meio, 1 de um lado
## (x negativo), 2 do outro; 3, 4 e 5 na fileira de trás; etc. O grupo do portão usa
## `deslocamento_da_vaga_no_portao`, que cresce para a frente.
func deslocamento_da_vaga(vaga: int) -> Vector2:
	var fileira := vaga / _fase.vagas_por_fileira
	var coluna := vaga % _fase.vagas_por_fileira
	var lado := 0.0
	if coluna == 1:
		lado = -_fase.largura_da_vaga
	elif coluna == 2:
		lado = _fase.largura_da_vaga
	return Vector2(lado, fileira * _fase.profundidade_da_vaga)


## Deslocamento local da vaga num ponto de rota (decisão #232, opção B: "sem espaço para distribuir na
## rota, a tropa vai logo atrás; nunca pode ficar fora da rota"). Se a fileira inteira de vagas cabe na
## largura da rota, como `deslocamento_da_vaga`; senão, uma tropa atrás da outra, no meio da rota.
func deslocamento_da_vaga_na_rota(vaga: int) -> Vector2:
	if not em_fila_na_rota():
		return deslocamento_da_vaga(vaga)
	return Vector2(0, vaga * _fase.profundidade_da_vaga)


## A fileira inteira de vagas não cabe na largura da rota: as tropas de um ponto de rota ficam em fila.
func em_fila_na_rota() -> bool:
	return _fase.vagas_por_fileira * _fase.largura_da_vaga > _fase.largura_da_rota


## Em fila numa rota de `comprimento`, onde fica (distância percorrida) a vaga de quem está em `s`: cada
## vaga `profundidade_da_vaga` mais para trás, rumo ao castelo, seguindo as curvas da rota. As que não
## cabem antes do fim da rota vão para a frente do ponto, depois da vaga 0, sem sair da rota (#232).
func s_da_vaga_na_rota(s: float, vaga: int, comprimento: float) -> float:
	var passo := _fase.profundidade_da_vaga
	if passo <= 0.0:
		return s
	var cabem_atras := floori(maxf(comprimento - s, 0.0) / passo + 0.000001)
	if vaga <= cabem_atras:
		return s + vaga * passo
	return maxf(s - (vaga - cabem_atras) * passo, 0.0)


## Deslocamento local da vaga de quem espera no portão do `mapa` (#252): as fileiras crescem para a frente
## (y local negativo, rumo às rotas), porque atrás do portão fica o castelo. As vagas das fileiras que cabem
## na frente do portão (`fileiras_na_frente_do_portao`) ficam como nas rotas, de `vagas_por_fileira` em
## `vagas_por_fileira`; depois delas, coluna do meio, uma vaga por fileira, seguindo para a frente.
func deslocamento_da_vaga_no_portao(vaga: int, mapa: Mapa) -> Vector2:
	var fileiras := fileiras_na_frente_do_portao(mapa)
	var nas_fileiras := fileiras * _fase.vagas_por_fileira
	if vaga < nas_fileiras:
		var atras := deslocamento_da_vaga(vaga)
		return Vector2(atras.x, -atras.y)
	return Vector2(0, -(fileiras + vaga - nas_fileiras) * _fase.profundidade_da_vaga)


## Quantas fileiras de vagas cabem na frente do portão do mapa (#252): da fileira do portão para a frente,
## a cada `profundidade_da_vaga`, enquanto o meio da fileira fica na área do castelo (a mesma regra do
## ponto onde a tropa mandada ao castelo para). A do portão conta sempre.
func fileiras_na_frente_do_portao(mapa: Mapa) -> int:
	if _fase.profundidade_da_vaga <= 0.0:
		return 1
	var frente := -Formacao.eixos(Posicao.no_castelo(mapa.portao), mapa)[0]
	var fileiras := 1
	while mapa.dentro_do_castelo(mapa.portao + frente * fileiras * _fase.profundidade_da_vaga):
		fileiras += 1
	return fileiras


## Eixos do mapa num ponto: [para trás, para o lado]. Na rota, "para trás" é a direção da rota
## (rumo ao castelo) e "para o lado" é Vector2(-tras.y, tras.x). No castelo, ou numa rota sem
## trecho, os eixos são fixos, com a frente para o lado de y menor.
static func eixos(posicao: Posicao, mapa: Mapa) -> Array[Vector2]:
	var tras := Vector2(0, 1)
	if not posicao.esta_no_castelo():
		var direcao := mapa.rotas[posicao.rota].direcao_em(posicao.s)
		if direcao != Vector2.ZERO:
			tras = direcao
	var resultado: Array[Vector2] = [tras, Vector2(-tras.y, tras.x)]
	return resultado


## Um ponto local levado para o mapa: ancora + lado × local.x + tras × local.y.
static func no_mapa(ancora: Vector2, tras: Vector2, lado: Vector2, local: Vector2) -> Vector2:
	return ancora + lado * local.x + tras * local.y
