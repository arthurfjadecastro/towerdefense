class_name DanoDoPasso
extends RefCounted
## O dano do passo (GDD §11.6 e §11.7; desenho, seção 6, itens 7 e 8): somado primeiro, de todas
## as vias, e aplicado depois, de uma vez. Assim dois que se matam no mesmo passo morrem os dois, e
## ninguém leva vantagem por ter sido criado antes. As flechas que chegam (`Projeteis`) entram antes
## dos golpes corpo a corpo (`Combate`) porque voam antes, na ordem do passo; o abate é de quem deu
## o último golpe nessa ordem. A `Partida` cria um só e o entrega aos dois.

## Um golpe do passo, guardado até todos baterem.
class Golpe:
	var dano: float
	## Golpe num inimigo: quem bateu, para o registro.
	var fonte := Fonte.Tipo.NENHUMA
	## Golpe numa unidade: a linha do inimigo que bateu.
	var linha_do_inimigo := -1

	func _init(valor: float) -> void:
		dano = valor


var _registro: Registro
## Os golpes ainda não aplicados, nos inimigos e nas unidades: id do alvo -> os golpes, na ordem em
## que saíram. Só para consulta; os mesmos de um passo para o outro.
var _em_inimigos: Dictionary = {}
var _em_unidades: Dictionary = {}


func _init(registro: Registro) -> void:
	_registro = registro


## Dano num inimigo, com quem o causou (`fonte`), para o registro e o abate.
func somar_dano(inimigo: Inimigo, dano: float, fonte: Fonte.Tipo) -> void:
	var golpe := Golpe.new(dano)
	golpe.fonte = fonte
	_anotar(_em_inimigos, inimigo.id, golpe)


## Dano numa unidade, com a linha do inimigo que o causou: é por ela que a perda é contada.
func somar_dano_na_unidade(unidade: Unidade, dano: float, linha_do_inimigo: int) -> void:
	var golpe := Golpe.new(dano)
	golpe.linha_do_inimigo = linha_do_inimigo
	_anotar(_em_unidades, unidade.id, golpe)


## Desconta a soma de cada um, na ordem das listas (primeiro os inimigos, depois as unidades), e
## esvazia o acúmulo. As mortes são contadas depois, por quem resolve as mortes.
func aplicar(inimigos: Array[Inimigo], unidades: Array[Unidade]) -> void:
	for inimigo in inimigos:
		if _em_inimigos.has(inimigo.id):
			_aplicar_no_inimigo(inimigo, _em_inimigos[inimigo.id])
	_em_inimigos.clear()
	for unidade in unidades:
		if _em_unidades.has(unidade.id):
			_aplicar_na_unidade(unidade, _em_unidades[unidade.id])
	_em_unidades.clear()


static func _anotar(golpes_por_alvo: Dictionary, id_do_alvo: int, golpe: Golpe) -> void:
	if not golpes_por_alvo.has(id_do_alvo):
		golpes_por_alvo[id_do_alvo] = []
	golpes_por_alvo[id_do_alvo].append(golpe)


## Anota a fonte do último. O registro conta, por fonte, só o que de fato saiu da vida.
func _aplicar_no_inimigo(inimigo: Inimigo, golpes: Array) -> void:
	var restante := maxf(inimigo.vida, 0.0)
	for golpe: Golpe in golpes:
		inimigo.vida -= golpe.dano
		var descontado := minf(golpe.dano, restante)
		restante -= descontado
		_registro.registrar_dano_por_fonte(golpe.fonte, descontado)
	var ultimo: Golpe = golpes.back()
	inimigo.fonte_do_ultimo_dano = ultimo.fonte


func _aplicar_na_unidade(unidade: Unidade, golpes: Array) -> void:
	for golpe: Golpe in golpes:
		unidade.vida -= golpe.dano
	var ultimo: Golpe = golpes.back()
	unidade.linha_do_ultimo_dano = ultimo.linha_do_inimigo
