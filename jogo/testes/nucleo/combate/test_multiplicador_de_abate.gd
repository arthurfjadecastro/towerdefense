extends GutTest
# Multiplicador de abate na fase (#264, pedido do John em 13/12/2026: "importante termos os números em
# variáveis para fácil ajustes"): a Comida e o Ouro do abate são os da ficha do inimigo vezes o
# `multiplicador_de_abate` da fase, arredondados para cima. Um número só para mexer no que todos os
# inimigos rendem; 1: o da ficha. Vale no abate e no extra da antecipação.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")


func _ficha() -> FichaUnidade:
	var ficha := Fabrica.inimigo()
	ficha.comida_por_abate = 27
	ficha.ouro_por_abate = 15
	return ficha


func _comida_e_ouro_do_abate(multiplicador: float) -> Array:
	var fase := Fabrica.fase_de_teste()
	fase.multiplicador_de_abate = multiplicador
	var p := Partida.new(fase)
	var comida := p.economia.comida
	var ouro := p.economia.ouro
	var eventos: Array[Evento] = []
	p.criar_inimigo(_ficha(), 0).vida = 0.0
	Ajuda.rodar_recolhendo(p, 1, eventos)
	var morreu := Ajuda.eventos_do_tipo(eventos, Evento.Tipo.INIMIGO_MORREU)
	assert_eq(morreu.size(), 1)
	assert_eq(morreu[0].valor, p.economia.comida - comida, "o evento leva a Comida paga")
	assert_eq(p.registro.comida_por_abate, p.economia.comida - comida, "o registro soma a Comida paga")
	assert_eq(p.registro.ouro_por_abate, p.economia.ouro - ouro, "o registro soma o Ouro pago")
	return [p.economia.comida - comida, p.economia.ouro - ouro]


func test_o_abate_paga_a_ficha_vezes_o_multiplicador_arredondado_para_cima() -> void:
	# 27 x 0,75 = 20,25 → 21; 15 x 0,75 = 11,25 → 12.
	assert_eq(_comida_e_ouro_do_abate(0.75), [21, 12])


func test_com_multiplicador_1_o_abate_paga_a_ficha() -> void:
	assert_eq(_comida_e_ouro_do_abate(1.0), [27, 15])


func test_a_fase_sem_multiplicador_paga_a_ficha() -> void:
	assert_eq(FichaFase.new().multiplicador_de_abate, 1.0)


func test_o_que_a_onda_rende_em_abates_usa_o_multiplicador() -> void:
	var fase := Fabrica.fase_de_teste()
	fase.multiplicador_de_abate = 0.75
	var onda := FichaOnda.new()
	var grupo := FichaGrupoDeOnda.new()
	grupo.inimigo = _ficha()
	grupo.quantidade = 4
	onda.grupos = [grupo]
	assert_eq(onda.comida_em_abates(fase), 84, "4 x 21")
	assert_eq(onda.ouro_em_abates(fase), 48, "4 x 12")
	assert_eq(onda.comida_em_abates(), 108, "sem fase, a ficha: 4 x 27")


## Na praia, 25% a menos que a ficha (pedido do John em 12/12/2026, #264).
func test_a_praia_paga_75_por_cento_do_abate() -> void:
	assert_eq(Catalogo.fase(&"praia_de_troia").multiplicador_de_abate, 0.75)
