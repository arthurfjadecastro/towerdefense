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


## Lugar local de cada unidade, linha a linha (pedido do John, 12/12/2026, #264): a cavalaria nas fileiras
## da frente, a infantaria nas do meio e os arqueiros nas de trás. `postos[i]` é a ordem da linha da
## unidade i (0 vai na frente); cada linha começa fileira nova, de `unidades_por_fileira` em
## `unidades_por_fileira`, centrada em x = 0, na ordem das unidades. Devolve na ordem de `postos`.
func lugares_por_linha(postos: PackedInt32Array) -> PackedVector2Array:
	var por_fileira := _fase.unidades_por_fileira
	var espaco := _fase.espaco_entre_unidades
	var pontos := PackedVector2Array()
	pontos.resize(postos.size())
	var fileira := 0
	var maior := -1
	for posto in postos:
		maior = maxi(maior, posto)
	for posto in range(maior + 1):
		var da_linha: Array[int] = []
		for i in postos.size():
			if postos[i] == posto:
				da_linha.append(i)
		var locais := lugares(da_linha.size())
		for k in da_linha.size():
			var local := locais[k]
			pontos[da_linha[k]] = Vector2(local.x, local.y + fileira * espaco)
		if not da_linha.is_empty():
			fileira += (da_linha.size() + por_fileira - 1) / por_fileira
	return pontos


## A ordem da linha no bloco: cavalaria 0 (frente), infantaria 1, arqueiro 2 (atrás).
static func posto_da_linha(ficha: FichaUnidade) -> int:
	match ficha.linha:
		FichaUnidade.Linha.CAVALARIA:
			return 0
		FichaUnidade.Linha.ARQUEIRO:
			return 2
	return 1


## Deslocamento local da vaga nas rotas e nos pontos do castelo fora do portão: 0 no meio, 1 de um lado
## (x negativo), 2 do outro; 3, 4 e 5 na fileira de trás; etc. O grupo do portão usa
## `deslocamento_da_vaga_no_portao`, que cresce para a frente. As negativas são as fileiras da frente, para
## quando atrás não cabe mais: −1 no meio, −2 e −3 dos lados; −4 na fileira seguinte; etc.
func deslocamento_da_vaga(vaga: int) -> Vector2:
	if vaga < 0:
		var atras := deslocamento_da_vaga(-vaga - 1 + _fase.vagas_por_fileira)
		return Vector2(atras.x, -atras.y)
	var fileira := vaga / _fase.vagas_por_fileira
	var coluna := vaga % _fase.vagas_por_fileira
	var lado := 0.0
	if coluna == 1:
		lado = -_fase.largura_da_vaga
	elif coluna == 2:
		lado = _fase.largura_da_vaga
	return Vector2(lado, fileira * _fase.profundidade_da_vaga)


## Quantas vagas há em fileiras que enchem `altura`, de uma ponta à outra.
func vagas_na_altura(altura: float) -> int:
	if _fase.profundidade_da_vaga <= 0.0:
		return _fase.vagas_por_fileira
	return (ceili(altura / _fase.profundidade_da_vaga) + 1) * _fase.vagas_por_fileira


## A altura de um bloco de duas fileiras: tropas mais juntas que isso ficam uma em cima da outra.
func altura_do_bloco() -> float:
	return 2.0 * _fase.espaco_entre_unidades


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


## Em fila, onde fica (distância percorrida no caminho) a vaga de quem está em `s`: cada vaga
## `profundidade_da_vaga` mais para trás, rumo ao castelo, seguindo as curvas da rota. Mudou em
## 12/12/2026, pedido do John (#264): as que não cabem na rota ficam abaixo, no campo aberto do castelo,
## no caminho até o portão (`fim`, o comprimento até ele), sem passar dele.
func s_da_vaga_na_rota(s: float, vaga: int, fim: float) -> float:
	return minf(s + vaga * maxf(_fase.profundidade_da_vaga, 0.0), maxf(fim, s))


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
