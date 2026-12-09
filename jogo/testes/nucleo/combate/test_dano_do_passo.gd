extends GutTest
# O dano do passo sozinho: somado de todas as vias e aplicado de uma vez (desenho, seção 6, itens 7
# e 8). Sem partida nem combate: inimigos e unidades montados à mão.

const Fabrica := preload("res://testes/apoio/fabrica.gd")

var registro: Registro
var dano: DanoDoPasso


func before_each() -> void:
	registro = Registro.new(3)
	dano = DanoDoPasso.new(registro)


func _inimigo(id: int, vida: float = 100.0) -> Inimigo:
	var inimigo := Inimigo.new()
	inimigo.id = id
	inimigo.ficha = Fabrica.inimigo()
	inimigo.vida = vida
	return inimigo


func _unidade(id: int) -> Unidade:
	var unidade := Unidade.new()
	unidade.id = id
	unidade.ficha = Fabrica.infantaria()
	unidade.vida = 100.0
	return unidade


func _so(inimigo: Inimigo) -> Array[Inimigo]:
	var lista: Array[Inimigo] = [inimigo]
	return lista


func test_dois_danos_no_mesmo_inimigo_somam_e_so_saem_da_vida_ao_aplicar() -> void:
	var inimigo := _inimigo(1)
	dano.somar_dano(inimigo, 10.0, Fonte.Tipo.TORRE)
	dano.somar_dano(inimigo, 15.0, Fonte.Tipo.ARQUEIRO)
	assert_eq(inimigo.vida, 100.0, "somar não mexe na vida")
	dano.aplicar(_so(inimigo), [] as Array[Unidade])
	assert_eq(inimigo.vida, 75.0)
	assert_eq(registro.dano_por_fonte, [0.0, 15.0, 0.0, 10.0] as Array[float])


func test_a_fonte_do_ultimo_dano_somado_vale_para_o_abate() -> void:
	var inimigo := _inimigo(1, 15.0)
	dano.somar_dano(inimigo, 10.0, Fonte.Tipo.TORRE)
	dano.somar_dano(inimigo, 10.0, Fonte.Tipo.CAVALARIA)
	dano.aplicar(_so(inimigo), [] as Array[Unidade])
	assert_eq(inimigo.vida, -5.0)
	assert_eq(inimigo.fonte_do_ultimo_dano, Fonte.Tipo.CAVALARIA)
	assert_eq(registro.dano_por_fonte, [0.0, 0.0, 5.0, 10.0] as Array[float], "só o que saiu da vida")


func test_na_unidade_soma_e_guarda_a_linha_do_ultimo_inimigo() -> void:
	var unidade := _unidade(1)
	var unidades: Array[Unidade] = [unidade]
	dano.somar_dano_na_unidade(unidade, 10.0, FichaUnidade.Linha.INFANTARIA)
	dano.somar_dano_na_unidade(unidade, 20.0, FichaUnidade.Linha.ARQUEIRO)
	dano.aplicar([] as Array[Inimigo], unidades)
	assert_eq(unidade.vida, 70.0)
	assert_eq(unidade.linha_do_ultimo_dano, FichaUnidade.Linha.ARQUEIRO)
	assert_eq(registro.dano_por_fonte, [0.0, 0.0, 0.0, 0.0] as Array[float], "dano em unidade não é dano por fonte")


func test_aplicar_esvazia_o_acumulo() -> void:
	var inimigo := _inimigo(1)
	var unidade := _unidade(1)
	var unidades: Array[Unidade] = [unidade]
	dano.somar_dano(inimigo, 10.0, Fonte.Tipo.TORRE)
	dano.somar_dano_na_unidade(unidade, 10.0, FichaUnidade.Linha.INFANTARIA)
	dano.aplicar(_so(inimigo), unidades)
	dano.aplicar(_so(inimigo), unidades)
	assert_eq(inimigo.vida, 90.0)
	assert_eq(unidade.vida, 90.0)


func test_quem_nao_esta_nas_listas_nao_recebe() -> void:
	var fora := _inimigo(2)
	dano.somar_dano(fora, 10.0, Fonte.Tipo.TORRE)
	dano.aplicar(_so(_inimigo(1)), [] as Array[Unidade])
	assert_eq(fora.vida, 100.0)
