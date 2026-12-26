extends GutTest
# As tropas mandadas para o mesmo ponto do campo do castelo da praia ficam todas dentro do muro (pedido do John,
# 23/12/2026: "um arqueiro perdido no canto inferior direito, na área onde não deveria ser jogável"). Antes, a vaga do
# lado caía fora da área do castelo quando o ponto era perto da curva do muro.

const Fabrica := preload("res://testes/apoio/fabrica.gd")

const TROPAS := 5

var partida: Partida


func _unidades(quantas: Dictionary) -> Array[FichaUnidade]:
	var unidades: Array[FichaUnidade] = []
	for id: StringName in quantas:
		for _i in quantas[id]:
			unidades.append(Catalogo.unidade(id))
	return unidades


func _tropas_em(ponto: Vector2, quantas: Dictionary = { &"arqueiro": 5 }) -> Array[Tropa]:
	partida = Partida.new(Catalogo.fase(&"praia_de_troia"))
	var unidades := _unidades(quantas)
	var tropas: Array[Tropa] = []
	for _i in TROPAS:
		tropas.append(Fabrica.tropa_parada(partida, unidades, Posicao.no_castelo(ponto)))
	return tropas


## O ponto da foto: à direita, logo abaixo do fim da rota C. A segunda tropa ia para a direita, a 5,5 u, fora do muro.
func test_a_tropa_do_lado_nao_sai_do_muro_no_ponto_da_foto() -> void:
	var tropas := _tropas_em(Vector2(7.0, 18.0))
	for unidade in tropas[1].unidades:
		assert_true(partida.mapa.dentro_do_castelo(unidade.pos), "dentro do muro: %s" % unidade.pos)


## Em todo o campo, menos no grupo do portão, que tem a arrumação dele (#252): nenhuma tropa além da primeira
## (que fica no ponto pedido) tem unidade fora do muro, e duas nunca ficam no mesmo lugar.
func test_em_todo_o_campo_ninguem_fica_fora_do_muro_nem_em_cima_de_outra_tropa() -> void:
	var mapa := Mapa.new(Catalogo.fase(&"praia_de_troia"))
	var fora: Array[String] = []
	var juntas: Array[String] = []
	for x in range(-16, 17, 2):
		for y in range(17, 36, 2):
			var ponto := Vector2(x, y)
			if not mapa.dentro_do_castelo(ponto) or ponto.distance_to(mapa.portao) < 2.5:
				continue
			var tropas := _tropas_em(ponto)
			for i in range(1, TROPAS):
				for unidade in tropas[i].unidades:
					if not partida.mapa.dentro_do_castelo(unidade.pos):
						fora.append("%s vaga %d %s" % [ponto, tropas[i].vaga, unidade.pos])
				for k in i:
					if partida.tropas.ancora(tropas[i]).distance_to(partida.tropas.ancora(tropas[k])) < 1.0:
						juntas.append("%s vagas %d e %d" % [ponto, tropas[k].vaga, tropas[i].vaga])
	assert_eq(fora.size(), 0, "fora do muro: %s" % ", ".join(fora.slice(0, 5)))
	assert_eq(juntas.size(), 0, "no mesmo lugar: %s" % ", ".join(juntas.slice(0, 5)))


## Dois toques nunca são idênticos: a até 2,4 u um do outro ainda são "o mesmo ponto", e a vaga parte do ponto de cada
## tropa. A segunda não para em cima da primeira (as âncoras ficam a 2 u ou mais, a altura de um bloco de duas fileiras).
func test_com_toques_proximos_a_segunda_tropa_nao_para_em_cima_da_primeira() -> void:
	var mapa := Mapa.new(Catalogo.fase(&"praia_de_troia"))
	var juntas: Array[String] = []
	for x in range(-16, 17, 2):
		for y in range(17, 36, 2):
			for diferenca: float in [-2.4, -2.0, -1.5, 1.5, 2.0, 2.4]:
				var um := Vector2(x, y)
				var outro := um + Vector2(0, diferenca)
				if not mapa.dentro_do_castelo(um) or not mapa.dentro_do_castelo(outro) \
						or um.distance_to(mapa.portao) < 5.0 or outro.distance_to(mapa.portao) < 5.0:
					continue
				partida = Partida.new(Catalogo.fase(&"praia_de_troia"))
				var a := Fabrica.tropa_parada(partida, _unidades({ &"arqueiro": 5 }), Posicao.no_castelo(um))
				var b := Fabrica.tropa_parada(partida, _unidades({ &"arqueiro": 5 }), Posicao.no_castelo(outro))
				if partida.tropas.ancora(a).distance_to(partida.tropas.ancora(b)) < 2.0:
					juntas.append("%s e %s, vaga %d" % [um, outro, b.vaga])
	assert_eq(juntas.size(), 0, "em cima: %s" % ", ".join(juntas.slice(0, 5)))


## A tropa com as três linhas tem três fileiras ou mais: todas ficam dentro do muro, também embaixo.
func test_a_tropa_de_tres_linhas_cabe_inteira() -> void:
	var tropas := _tropas_em(Vector2(-17.0, 32.0), { &"cavalaria": 1, &"infantaria": 4, &"arqueiro": 5 })
	for i in range(1, TROPAS):
		for unidade in tropas[i].unidades:
			assert_true(partida.mapa.dentro_do_castelo(unidade.pos), "vaga %d: %s" % [tropas[i].vaga, unidade.pos])


## A vaga da frente (negativa) só vale no castelo: quem ainda marcha na rota não avança rumo ao inimigo por causa dela.
func test_quem_marcha_na_rota_para_uma_vaga_da_frente_nao_avanca() -> void:
	_tropas_em(Vector2(0.0, 36.0))
	var tropa := Fabrica.tropa_parada(partida, _unidades({ &"arqueiro": 5 }), Posicao.na_rota(1, 20.0))
	partida.tropas.definir_ponto(tropa, Posicao.no_castelo(Vector2(0.0, 36.0)))
	assert_lt(tropa.vaga, 0, "atrás não cabe mais")
	assert_almost_eq(partida.tropas.ancora(tropa).distance_to(partida.mapa.ponto_de(tropa.posicao)), 0.0, 0.001)
