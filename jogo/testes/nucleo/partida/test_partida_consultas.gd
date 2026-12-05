extends GutTest
# As consultas que a tela usa para não refazer regra (N15, #151): cada uma devolve o mesmo que o
# comando correspondente faria agora, sem fazer nada.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")

var partida: Partida


## Duas ondas; espera de 30 s (600 passos) e janela de 15 s (300 passos): a antecipação só abre
## nos últimos 300 passos da espera.
func before_each() -> void:
	var inimigo := Fabrica.inimigo()
	partida = Partida.new(Fabrica.fase_com_ondas([Fabrica.onda_a(inimigo), Fabrica.onda_b(inimigo)], 30.0))


## A recusa da consulta, sem mudar nada, e depois a do comando: as duas têm de ser iguais.
func _confere_pedir_onda(origem: StringName = &"botao") -> StringName:
	var comandos := partida.comandos.size()
	var comida := partida.economia.comida
	var prevista := partida.recusa_de_pedir_onda()
	assert_eq(partida.comandos.size(), comandos, "a consulta não registra comando")
	assert_eq(partida.economia.comida, comida, "a consulta não paga nada")
	var recusa := partida.pedir_onda(origem)
	assert_eq(prevista, recusa, "a recusa mostrada é a do comando")
	return recusa


func test_em_curso_ate_o_fim() -> void:
	assert_true(partida.em_curso())
	partida.desistir()
	assert_false(partida.em_curso())


func test_pedir_onda_antes_da_primeira_chama_a_primeira() -> void:
	assert_eq(_confere_pedir_onda(), Recusa.NENHUMA)
	assert_eq(partida.ondas.iniciadas, 1)
	assert_eq(partida.comandos_como_texto(), "0 chamar_primeira_onda")


func test_pedir_onda_depois_antecipa_com_a_origem() -> void:
	partida.chamar_primeira_onda()
	assert_eq(_confere_pedir_onda(), Recusa.FORA_DA_JANELA)
	Ajuda.rodar(partida, 300)
	assert_eq(_confere_pedir_onda(&"toque_duplo"), Recusa.NENHUMA)
	assert_eq(partida.ondas.iniciadas, 2)
	assert_eq(partida.comandos_como_texto(), "0 chamar_primeira_onda\n300 antecipar_onda origem=toque_duplo")
	assert_eq(partida.registro.antecipacoes_por_toque_duplo, 1)


func test_pedir_onda_sem_proxima() -> void:
	partida.chamar_primeira_onda()
	Ajuda.rodar(partida, 300)
	partida.antecipar_onda()
	assert_eq(_confere_pedir_onda(), Recusa.SEM_PROXIMA_ONDA)


func test_pedir_onda_em_pausa_e_com_a_partida_encerrada() -> void:
	partida.relogio.pausar_tatica()
	assert_eq(_confere_pedir_onda(), Recusa.PAUSA)
	partida.relogio.retomar()
	partida.desistir()
	assert_eq(_confere_pedir_onda(), Recusa.PARTIDA_ENCERRADA)


func test_pedir_onda_numa_fase_sem_ondas() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())
	assert_eq(_confere_pedir_onda(), Recusa.SEM_PROXIMA_ONDA)


## A recusa de construir, sem mudar nada, e depois a do comando.
func _confere_construir(indice: int) -> StringName:
	var ouro := partida.economia.ouro
	var prevista := partida.recusa_de_construir_torre(indice)
	assert_eq(partida.economia.ouro, ouro, "a consulta não paga nada")
	var recusa := partida.construir_torre(indice)
	assert_eq(prevista, recusa, "a recusa mostrada é a do comando")
	return recusa


func _confere_evoluir(indice: int) -> StringName:
	var ouro := partida.economia.ouro
	var prevista := partida.recusa_de_evoluir_torre(indice)
	assert_eq(partida.economia.ouro, ouro, "a consulta não paga nada")
	var recusa := partida.evoluir_torre(indice)
	assert_eq(prevista, recusa, "a recusa mostrada é a do comando")
	return recusa


func test_recusa_de_construir_igual_a_do_comando() -> void:
	# Ouro 1000; a torre custa 300.
	assert_eq(_confere_construir(-1), Recusa.PONTO_INVALIDO)
	assert_eq(_confere_construir(2), Recusa.PONTO_INVALIDO)
	assert_eq(_confere_construir(0), Recusa.NENHUMA)
	assert_eq(_confere_construir(0), Recusa.PONTO_OCUPADO)
	partida.economia.ouro = 299
	assert_eq(_confere_construir(1), Recusa.SEM_OURO)
	partida.economia.ouro = 1000
	partida.relogio.pausar_menu()
	assert_eq(_confere_construir(1), Recusa.PAUSA)
	partida.relogio.retomar()
	partida.desistir()
	assert_eq(_confere_construir(1), Recusa.PARTIDA_ENCERRADA)


func test_recusa_de_construir_numa_fase_sem_torre() -> void:
	var fase := Fabrica.fase_de_teste()
	fase.torre = null
	partida = Partida.new(fase)
	assert_eq(_confere_construir(0), Recusa.PONTO_INVALIDO)


func test_recusa_de_evoluir_igual_a_do_comando() -> void:
	# Evoluções de 150 e 300; a 2ª exige a era 2 neste teste.
	partida.fase.torre.niveis[2].era_exigida = 2
	assert_eq(_confere_evoluir(0), Recusa.SEM_TORRE)
	partida.construir_torre(0)
	partida.economia.ouro = 149
	assert_eq(_confere_evoluir(0), Recusa.SEM_OURO)
	partida.economia.ouro = 1000
	assert_eq(_confere_evoluir(0), Recusa.NENHUMA)
	assert_eq(_confere_evoluir(0), Recusa.ERA_INSUFICIENTE)
	partida.era = 2
	assert_eq(_confere_evoluir(0), Recusa.NENHUMA)
	assert_eq(_confere_evoluir(0), Recusa.NIVEL_MAXIMO)
	partida.relogio.pausar_tatica()
	assert_eq(_confere_evoluir(0), Recusa.PAUSA)


func test_as_recusas_das_torres_direto_no_sistema() -> void:
	# A regra mora em `Torres`; a `Partida` só junta o momento (pausa, fim).
	assert_eq(partida.torres.recusa_de_construir(0), Recusa.NENHUMA)
	assert_eq(partida.torres.recusa_de_evoluir(0, 1), Recusa.SEM_TORRE)
	partida.relogio.pausar_tatica()
	assert_eq(partida.torres.recusa_de_construir(0), Recusa.NENHUMA, "a pausa é da partida, não das torres")


# Revisão da N15: custo negativo na ficha não é Ouro de graça. Antes da N15 o comando devolvia
# SEM_OURO (o pagamento recusa quantia negativa); a consulta e o comando têm de concordar.
func test_custo_negativo_de_construir_e_sem_ouro_e_nada_e_construido() -> void:
	var fase := Fabrica.fase_de_teste()
	fase.torre.custo_ouro = -10
	partida = Partida.new(fase)
	var ouro := partida.economia.ouro
	assert_eq(_confere_construir(0), Recusa.SEM_OURO)
	assert_null(partida.torres.no_ponto(0))
	assert_eq(partida.economia.ouro, ouro)


func test_custo_negativo_de_evoluir_e_sem_ouro_e_nada_evolui() -> void:
	partida.fase.torre.niveis[1].custo_ouro = -10
	assert_eq(partida.construir_torre(0), Recusa.NENHUMA)
	var ouro := partida.economia.ouro
	assert_eq(_confere_evoluir(0), Recusa.SEM_OURO)
	assert_eq(partida.torres.no_ponto(0).nivel, 0)
	assert_eq(partida.economia.ouro, ouro)
