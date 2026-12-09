extends GutTest
# A leitura de "corpo a corpo" da ficha: quem não atira (GDD §11.1: mede a pé).

const Fabrica := preload("res://testes/apoio/fabrica.gd")


func test_infantaria_e_cavalaria_sao_corpo_a_corpo() -> void:
	assert_true(Fabrica.infantaria().e_corpo_a_corpo())
	assert_true(Fabrica.cavalaria().e_corpo_a_corpo())


func test_quem_atira_nao_e_corpo_a_corpo() -> void:
	assert_false(Fabrica.arqueiro().e_corpo_a_corpo())


func test_e_quem_nao_atira_mesmo_sem_capacidade_de_bloqueio() -> void:
	# Bloquear é outra coisa (a capacidade `bloqueio`, GDD §5.6): quem não atira e não bloqueia
	# continua medindo a pé.
	var ficha := Fabrica.arqueiro()
	ficha.a_distancia = false
	assert_eq(ficha.bloqueio, 0)
	assert_true(ficha.e_corpo_a_corpo())
