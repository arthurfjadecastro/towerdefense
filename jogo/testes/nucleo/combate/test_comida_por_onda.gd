extends GutTest
# Comida do abate maior nas ondas finais (#264, pedido do John em 14/12/2026: "aumentar a partir da 5
# onda o ganho de comida para chegar no final com mais fôlego", +10% por onda; depois, na praia, a partir
# da 4ª com 5%): o inimigo da onda n,
# a partir de `primeira_onda_do_aumento_de_comida`, rende a Comida da ficha vezes
# 1 + `aumento_de_comida_por_onda` × (n − primeira + 1), arredondada ao inteiro mais próximo (o meio
# para cima). Antes dela, e fora de onda, rende a da ficha. O Ouro do abate não muda.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")


func _partida(primeira: int, aumento: float) -> Partida:
	var fase := Fabrica.fase_de_teste()
	fase.primeira_onda_do_aumento_de_comida = primeira
	fase.aumento_de_comida_por_onda = aumento
	return Partida.new(fase)


## O inimigo da onda `onda` morre; devolve a Comida, o Ouro e o valor do evento.
func _abater(p: Partida, onda: int) -> Array[int]:
	var antes_comida := p.economia.comida
	var antes_ouro := p.economia.ouro
	var eventos: Array[Evento] = []
	var morto := p.criar_inimigo(Fabrica.inimigo(), 0, onda)
	eventos.append_array(p.recolher_eventos())
	morto.vida = 0.0
	Ajuda.rodar_recolhendo(p, 1, eventos)
	var morreu := Ajuda.eventos_do_tipo(eventos, Evento.Tipo.INIMIGO_MORREU)
	return [p.economia.comida - antes_comida, p.economia.ouro - antes_ouro, morreu[0].valor if morreu.size() == 1 else -1]


func test_a_comida_sobe_a_partir_da_onda_marcada() -> void:
	# A ficha de teste rende 15 de Comida e 8 de Ouro.
	var esperados := { 0: 15, 1: 15, 4: 15, 5: 17, 6: 18, 7: 20, 10: 24 }
	for onda: int in esperados:
		var p := _partida(5, 0.10)
		var r := _abater(p, onda)
		assert_eq(r[0], esperados[onda], "Comida na onda %d (15 × fator, arredondado)" % onda)
		assert_eq(r[1], 8, "Ouro na onda %d não muda" % onda)
		assert_eq(r[2], esperados[onda], "o número que sobe do abate na onda %d" % onda)


func test_sem_aumento_na_fase_a_comida_e_a_da_ficha() -> void:
	for onda in [1, 5, 10]:
		var p := _partida(0, 0.0)
		assert_eq(_abater(p, onda)[0], 15, "onda %d" % onda)


## Mudou em 14/12/2026, pedido do John (#264): "a partir da 4 onda o ganho de comida aumenta em 5% por
## onda"; antes a partir da 5ª com 10%, depois a partir da 4ª com 5% (onda 4 +5% ... onda 10 +35%).
## Mudou em 14/12/2026, pedido do John (#264, opção A): o aumento começa na onda 7, antes na 4 (onda 7
## +5% ... onda 10 +20%).
func test_a_praia_aumenta_5_por_cento_por_onda_a_partir_da_7() -> void:
	var fase := Catalogo.fase(&"praia_de_troia")
	assert_eq(fase.primeira_onda_do_aumento_de_comida, 7)
	assert_eq(fase.aumento_de_comida_por_onda, 0.05)
