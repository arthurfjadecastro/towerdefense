extends GutTest
# Guarda do núcleo (#252): no Marco 1 não há bandeira, nem como regra escondida. A partida,
# as tropas e o registro não têm propriedade nem método com a palavra no nome, o texto do registro não
# a cita e o replay dos testes recusa um comando com esse nome como comando desconhecido, sem erro de
# script. Este arquivo e a guarda da tela (`test_castelo_no_mapa.gd`) são os únicos lugares de `jogo/`
# que escrevem a palavra.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Roteiro := preload("res://testes/apoio/roteiro.gd")
const TropaNoPonto := preload("res://testes/apoio/tropa_no_ponto.gd")

const PALAVRA := "bandeira"


## As propriedades e os métodos de `objeto` com `PALAVRA` no nome, sem distinguir maiúsculas.
func _nomes_com_a_palavra(objeto: Object) -> Array[String]:
	var achados: Array[String] = []
	for propriedade in objeto.get_property_list():
		if str(propriedade["name"]).to_lower().contains(PALAVRA):
			achados.append("propriedade %s" % propriedade["name"])
	for metodo in objeto.get_method_list():
		if str(metodo["name"]).to_lower().contains(PALAVRA):
			achados.append("método %s" % metodo["name"])
	return achados


func test_partida_tropas_e_registro_nao_tem_nada_com_a_palavra_no_nome() -> void:
	var partida := Partida.new(Fabrica.fase_de_teste())
	assert_eq(_nomes_com_a_palavra(partida), [] as Array[String], "Partida")
	assert_eq(_nomes_com_a_palavra(partida.tropas), [] as Array[String], "Tropas")
	assert_eq(_nomes_com_a_palavra(partida.registro), [] as Array[String], "Registro")
	assert_false(partida.has_method("mover_" + PALAVRA))
	assert_false(partida.tropas.has_method("mover_" + PALAVRA))
	assert_false(PALAVRA in partida, "Partida sem a propriedade")
	assert_false(PALAVRA in partida.tropas, "Tropas sem a propriedade")


## Nenhum tipo de evento (o que a tela fica sabendo) e nenhuma recusa (o motivo de um comando não ser
## aceito) tem a palavra no nome. Não há lista de nomes de comando no núcleo: cada comando é um método
## da `Partida` (conferido acima) e o replay só conhece os que repete (conferido abaixo).
func test_eventos_e_recusas_nao_tem_a_palavra_no_nome() -> void:
	var achados: Array[String] = []
	for nome: String in Evento.Tipo.keys():
		if nome.to_lower().contains(PALAVRA):
			achados.append("evento %s" % nome)
	var recusas := (Recusa as Script).get_script_constant_map()
	assert_gt(recusas.size(), 1, "as recusas foram lidas (o teste só vale assim)")
	for nome: String in recusas:
		if nome.to_lower().contains(PALAVRA) or str(recusas[nome]).to_lower().contains(PALAVRA):
			achados.append("recusa %s" % nome)
	assert_gt(Evento.Tipo.size(), 1, "os eventos foram lidos (o teste só vale assim)")
	assert_eq(achados, [] as Array[String])


## Com uma compra e uma ordem aceitas, o texto do registro (que o jogador vê no painel do registro) não
## tem a palavra.
func test_o_texto_do_registro_nao_tem_a_palavra() -> void:
	var partida := Partida.new(Fabrica.fase_de_teste())
	assert_eq(TropaNoPonto.comprar_e_mandar(partida, Fabrica.duas_infantarias(), Vector2(0, -15)), Recusa.NENHUMA)
	for _i in 10:
		partida.avancar_passo()
	assert_false(partida.registro.como_texto().to_lower().contains(PALAVRA), partida.registro.como_texto())


## Um comando com o nome antigo (como numa lista gravada antes do #252) cai no "comando desconhecido"
## do replay: nada é executado, nada é gravado e não há erro de script.
func test_o_replay_recusa_o_comando_antigo_como_desconhecido() -> void:
	var partida := Partida.new(Fabrica.fase_de_teste())
	var antigo := Comando.new(0, StringName("mover_" + PALAVRA), { "x": 0.0, "y": -15.0 })
	assert_eq(Roteiro._executar(partida, antigo, Callable()), &"comando_desconhecido")
	assert_eq(partida.comandos.size(), 0, "nada gravado")
	assert_eq(partida.registro.ordens_de_movimento, 0)
