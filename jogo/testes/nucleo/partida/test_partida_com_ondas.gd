extends GutTest
# A partida alimentada pelas ondas: primeira por comando, seguintes sozinhas, antecipação.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")

# Espera de 10 s = 200 passos.
var inimigo: FichaUnidade
var partida: Partida
var eventos: Array[Evento]


func before_each() -> void:
	inimigo = Fabrica.inimigo()
	partida = Partida.new(Fabrica.fase_com_ondas([Fabrica.onda_a(inimigo), Fabrica.onda_b(inimigo)], 10.0))
	eventos = []


func _passos_de_entrada() -> Array[int]:
	var passos: Array[int] = []
	for e in Ajuda.eventos_do_tipo(eventos, Evento.Tipo.INIMIGO_ENTROU):
		passos.append(e.passo)
	return passos


func test_sem_chamar_nada_entra() -> void:
	Ajuda.rodar_recolhendo(partida, 500, eventos)
	assert_eq(partida.inimigos.size(), 0)
	assert_eq(partida.registro.inimigos_criados, 0)
	assert_eq(Ajuda.eventos_do_tipo(eventos, Evento.Tipo.ONDA_COMECOU).size(), 0)
	assert_eq(partida.estado, Partida.Estado.EM_CURSO)


func test_chamar_a_primeira_onda() -> void:
	assert_eq(partida.chamar_primeira_onda(), Recusa.NENHUMA)
	Ajuda.rodar_recolhendo(partida, 1, eventos)
	var comecou := Ajuda.eventos_do_tipo(eventos, Evento.Tipo.ONDA_COMECOU)
	assert_eq(comecou.size(), 1)
	assert_eq(comecou[0].valor, 1)
	assert_eq(partida.inimigos.size(), 1)
	assert_eq(partida.inimigos[0].rota, 0)
	assert_eq(partida.inimigos[0].onda, 1)
	Ajuda.rodar_recolhendo(partida, 30, eventos)
	assert_eq(partida.inimigos.size(), 2)
	Ajuda.rodar_recolhendo(partida, 30, eventos)
	assert_eq(partida.inimigos.size(), 3)


func test_a_onda_2_comeca_sozinha_com_a_1_viva() -> void:
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, 201, eventos)
	var comecou := Ajuda.eventos_do_tipo(eventos, Evento.Tipo.ONDA_COMECOU)
	assert_eq(comecou.size(), 2)
	assert_eq(comecou[1].valor, 2)
	assert_eq(comecou[1].passo, 200)
	var da_onda_1 := 0
	for i in partida.inimigos:
		if i.onda == 1:
			da_onda_1 += 1
	assert_eq(da_onda_1, 3)
	Ajuda.rodar_recolhendo(partida, 100, eventos)
	var entradas_da_2: Array[int] = []
	for e in Ajuda.eventos_do_tipo(eventos, Evento.Tipo.INIMIGO_ENTROU):
		if e.rota == 1:
			entradas_da_2.append(e.passo)
	assert_eq(entradas_da_2, [240, 260] as Array[int])


func test_chamar_de_novo_e_recusado() -> void:
	partida.chamar_primeira_onda()
	assert_eq(partida.chamar_primeira_onda(), Recusa.ONDA_JA_CHAMADA)


func test_chamar_em_pausa() -> void:
	partida.relogio.pausar_tatica()
	assert_eq(partida.chamar_primeira_onda(), Recusa.PAUSA)
	assert_false(partida.ondas.ja_comecou())


func test_chamar_em_fase_sem_ondas() -> void:
	var sem_ondas := Partida.new(Fabrica.fase_de_teste())
	assert_eq(sem_ondas.chamar_primeira_onda(), Recusa.SEM_PROXIMA_ONDA)
	assert_eq(sem_ondas.antecipar_onda(), Recusa.SEM_PROXIMA_ONDA)


func test_chamar_com_a_partida_encerrada() -> void:
	partida.desistir()
	assert_eq(partida.chamar_primeira_onda(), Recusa.PARTIDA_ENCERRADA)
	assert_eq(partida.antecipar_onda(), Recusa.PARTIDA_ENCERRADA)


func test_antecipar_antes_da_primeira() -> void:
	assert_eq(partida.antecipar_onda(), Recusa.SEM_PROXIMA_ONDA)
	assert_eq(partida.comandos.size(), 0)


func test_antecipar_em_pausa() -> void:
	partida.chamar_primeira_onda()
	partida.relogio.pausar_tatica()
	assert_eq(partida.antecipar_onda(), Recusa.PAUSA)


func test_antecipar_sem_proxima_onda_nao_acrescenta_nada() -> void:
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, 20, eventos)
	assert_eq(partida.antecipar_onda(), Recusa.NENHUMA)
	var comandos_antes := partida.comandos.size()
	assert_eq(partida.antecipar_onda(), Recusa.SEM_PROXIMA_ONDA)
	assert_eq(partida.ondas.iniciadas, 2)
	assert_eq(partida.comandos.size(), comandos_antes)
	assert_eq(partida.registro.antecipacoes, 1)


func test_antecipar_no_passo_20() -> void:
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, 20, eventos)
	assert_eq(partida.antecipar_onda(), Recusa.NENHUMA)
	Ajuda.rodar_recolhendo(partida, 100, eventos)
	var antecipada := Ajuda.eventos_do_tipo(eventos, Evento.Tipo.ONDA_ANTECIPADA)
	assert_eq(antecipada.size(), 1)
	assert_eq(antecipada[0].valor, 180)
	var comecou := Ajuda.eventos_do_tipo(eventos, Evento.Tipo.ONDA_COMECOU)
	assert_eq(comecou[1].valor, 2)
	assert_eq(comecou[1].passo, 20)
	# Onda 1: 0, 30, 60. Onda 2: 20 + 40 e 20 + 60.
	assert_eq(_passos_de_entrada(), [0, 30, 60, 60, 80] as Array[int])
	# No passo 60 a onda 1 vem antes da onda 2.
	var ondas_na_ordem: Array[int] = []
	for i in partida.inimigos:
		ondas_na_ordem.append(i.onda)
	assert_eq(ondas_na_ordem, [1, 1, 1, 2, 2] as Array[int])


# Com espera de 10 s a janela de 15 s cobre a espera toda, então a cadeia ainda é possível;
# a regra decidida (#67) está nos testes de espera de 75 s, mais abaixo.
func test_antecipar_em_cadeia_quando_a_janela_cobre_a_espera_toda() -> void:
	partida = Partida.new(Fabrica.fase_com_ondas([Fabrica.onda_a(inimigo), Fabrica.onda_b(inimigo), Fabrica.onda_a(inimigo)], 10.0))
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, 20, eventos)
	partida.antecipar_onda()
	partida.antecipar_onda()
	Ajuda.rodar_recolhendo(partida, 100, eventos)
	assert_eq(partida.ondas.iniciadas, 3)
	assert_eq(partida.registro.passos_antecipados, 380)
	assert_eq(partida.registro.inicio_das_ondas, [0, 20, 20] as Array[int])
	var pulos: Array[int] = []
	for e in Ajuda.eventos_do_tipo(eventos, Evento.Tipo.ONDA_ANTECIPADA):
		pulos.append(e.valor)
	assert_eq(pulos, [180, 200] as Array[int])
	var comecos: Array[int] = []
	var numeros: Array[int] = []
	for e in Ajuda.eventos_do_tipo(eventos, Evento.Tipo.ONDA_COMECOU):
		comecos.append(e.passo)
		numeros.append(e.valor)
	assert_eq(comecos, [0, 20, 20] as Array[int])
	assert_eq(numeros, [1, 2, 3] as Array[int])
	# Onda 1: 0, 30, 60. Onda 2: 60, 80. Onda 3: 20, 50, 80.
	assert_eq(_passos_de_entrada(), [0, 20, 30, 50, 60, 60, 80, 80] as Array[int])
	var por_onda := { 1: 0, 2: 0, 3: 0 }
	for i in partida.inimigos:
		por_onda[i.onda] += 1
	assert_eq(por_onda, { 1: 3, 2: 2, 3: 3 })


func test_a_contagem_recomeca_na_antecipacao() -> void:
	partida = Partida.new(Fabrica.fase_com_ondas([Fabrica.onda_a(inimigo), Fabrica.onda_b(inimigo), Fabrica.onda_a(inimigo)], 10.0))
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, 20, eventos)
	partida.antecipar_onda()
	Ajuda.rodar_recolhendo(partida, 250, eventos)
	var comecou := Ajuda.eventos_do_tipo(eventos, Evento.Tipo.ONDA_COMECOU)
	assert_eq(comecou.size(), 3)
	assert_eq(comecou[2].valor, 3)
	assert_eq(comecou[2].passo, 220)


func test_antecipar_no_passo_em_que_a_onda_comecaria_sozinha() -> void:
	partida = Partida.new(Fabrica.fase_com_ondas([Fabrica.onda_a(inimigo), Fabrica.onda_b(inimigo), Fabrica.onda_a(inimigo)], 10.0))
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, 200, eventos)
	assert_eq(partida.antecipar_onda(), Recusa.NENHUMA)
	Ajuda.rodar_recolhendo(partida, 1, eventos)
	assert_eq(partida.ondas.iniciadas, 2)
	assert_eq(partida.registro.inicio_das_ondas, [0, 200] as Array[int])
	# Nada foi antecipado: o comando fica na lista, mas não conta como antecipação.
	assert_eq(partida.comandos.size(), 2)
	assert_eq(partida.comandos[1].nome, &"antecipar_onda")
	assert_eq(partida.registro.antecipacoes, 0)
	assert_eq(partida.registro.passos_antecipados, 0)
	assert_eq(Ajuda.eventos_do_tipo(eventos, Evento.Tipo.ONDA_ANTECIPADA).size(), 0)
	assert_eq(Ajuda.eventos_do_tipo(eventos, Evento.Tipo.ONDA_COMECOU).size(), 2)


func test_entrada_encerrada_no_passo_do_ultimo() -> void:
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, 260, eventos)
	assert_false(partida.entrada_encerrada)
	Ajuda.rodar_recolhendo(partida, 1, eventos)
	assert_true(partida.entrada_encerrada)


func test_vitoria_quando_todos_chegam() -> void:
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, 2000, eventos)
	assert_eq(partida.estado, Partida.Estado.VITORIA)
	assert_eq(partida.vidas, 15)
	assert_eq(partida.registro.inicio_das_ondas, [0, 200] as Array[int])


func test_grupo_de_rota_inexistente_nao_quebra() -> void:
	var com_rota_ruim := Fabrica.onda([Fabrica.grupo(inimigo, 2, 9), Fabrica.grupo(inimigo, 1, 0)])
	partida = Partida.new(Fabrica.fase_com_ondas([com_rota_ruim], 10.0))
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, 2000, eventos)
	assert_eq(partida.registro.inimigos_criados, 1)
	assert_eq(partida.estado, Partida.Estado.VITORIA)


func test_comandos_aceitos_ficam_na_lista() -> void:
	partida.antecipar_onda()
	partida.chamar_primeira_onda()
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, 20, eventos)
	partida.antecipar_onda()
	assert_eq(partida.comandos.size(), 2)
	assert_eq(partida.comandos[0].nome, &"chamar_primeira_onda")
	assert_eq(partida.comandos[0].passo, 0)
	assert_eq(partida.comandos[1].nome, &"antecipar_onda")
	assert_eq(partida.comandos[1].passo, 20)
	assert_eq(partida.comandos[1].dados["origem"], &"botao")


func test_comandos_como_texto_uma_linha_por_comando() -> void:
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, 20, eventos)
	partida.antecipar_onda()
	assert_eq(partida.comandos_como_texto(), "0 chamar_primeira_onda
20 antecipar_onda origem=botao")


func test_registro_da_antecipacao() -> void:
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, 20, eventos)
	partida.antecipar_onda()
	assert_eq(partida.registro.inicio_das_ondas, [0, 20] as Array[int])
	assert_eq(partida.registro.antecipacoes, 1)
	assert_eq(partida.registro.antecipacoes_por_toque_duplo, 0)
	assert_eq(partida.registro.passos_antecipados, 180)


func test_registro_da_antecipacao_por_toque_duplo() -> void:
	partida.chamar_primeira_onda()
	Ajuda.rodar_recolhendo(partida, 20, eventos)
	partida.antecipar_onda(&"toque_duplo")
	assert_eq(partida.registro.antecipacoes, 1)
	assert_eq(partida.registro.antecipacoes_por_toque_duplo, 1)
	assert_eq(partida.comandos[1].dados["origem"], &"toque_duplo")


# --- A janela de 15 s da decisão #67: espera de 75 s = 1500 passos, janela = 300 ---


func _partida_de_75s() -> void:
	partida = Partida.new(Fabrica.fase_com_ondas([Fabrica.onda_a(inimigo), Fabrica.onda_b(inimigo), Fabrica.onda_a(inimigo)], 75.0))
	partida.chamar_primeira_onda()


func test_antecipar_fora_da_janela_pela_partida() -> void:
	_partida_de_75s()
	Ajuda.rodar_recolhendo(partida, 600, eventos)
	var comandos_antes := partida.comandos.size()
	assert_eq(partida.antecipar_onda(), Recusa.FORA_DA_JANELA)
	assert_eq(partida.antecipar_onda(&"toque_duplo"), Recusa.FORA_DA_JANELA)
	assert_eq(partida.comandos.size(), comandos_antes, "recusado não vira comando")
	assert_eq(partida.ondas.iniciadas, 1)
	assert_eq(partida.registro.antecipacoes, 0)
	var premio := partida.premio_de_antecipar_agora()
	assert_eq(premio.comida + premio.ouro, 0, "fora da janela o botão mostra zeros")


func test_antecipar_dentro_da_janela_paga_o_que_o_botao_mostrava() -> void:
	_partida_de_75s()
	# Passo 1200 (faltam 300 passos): a janela abre.
	Ajuda.rodar_recolhendo(partida, 1200, eventos)
	var premio := partida.premio_de_antecipar_agora()
	assert_gt(premio.comida, 0)
	var comida_antes := partida.economia.comida
	var ouro_antes := partida.economia.ouro
	assert_eq(partida.antecipar_onda(), Recusa.NENHUMA)
	assert_eq(partida.economia.comida - comida_antes, premio.comida)
	assert_eq(partida.economia.ouro - ouro_antes, premio.ouro)
	assert_eq(partida.ondas.iniciadas, 2)


func test_sem_cadeia_na_partida() -> void:
	_partida_de_75s()
	Ajuda.rodar_recolhendo(partida, 1200, eventos)
	assert_eq(partida.antecipar_onda(), Recusa.NENHUMA)
	Ajuda.rodar_recolhendo(partida, 1, eventos)
	assert_eq(partida.antecipar_onda(), Recusa.FORA_DA_JANELA)
	# A onda 3 começa sozinha em 1200 + 1500 = 2700; a janela dela abre em 2400.
	Ajuda.rodar_recolhendo(partida, 1199, eventos)
	assert_eq(partida.relogio.passo, 2400)
	assert_eq(partida.antecipar_onda(), Recusa.NENHUMA)


func test_pausa_e_encerrada_vem_antes_da_janela() -> void:
	_partida_de_75s()
	partida.relogio.pausar_tatica()
	assert_eq(partida.antecipar_onda(), Recusa.PAUSA)
	partida.relogio.retomar()
	partida.desistir()
	assert_eq(partida.antecipar_onda(), Recusa.PARTIDA_ENCERRADA)


## Os índices do passo são montados depois da etapa das ondas: o inimigo que entra pela onda num
## passo já é visto pelo combate nesse mesmo passo. Tropa de duas infantarias parada na rota 0 em
## s = 0,5: as duas ficam a √0,5 = 0,71 u da entrada (contato 1 u). O inimigo entra no passo 0, é
## bloqueado pela primeira, a segunda o ajuda, e as duas batem (10 cada) no próprio passo 0.
func test_o_inimigo_que_entra_pela_onda_e_golpeado_no_passo_em_que_entra() -> void:
	partida = Partida.new(Fabrica.fase_com_ondas([Fabrica.onda([Fabrica.grupo(inimigo, 1, 0)])], 10.0))
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 0.5)
	partida.chamar_primeira_onda()
	partida.avancar_passo()
	assert_eq(partida.inimigos.size(), 1, "entrou no passo 0")
	var entrou := partida.inimigos[0]
	assert_eq(entrou.bloqueador, tropa.unidades[0].id)
	assert_eq(entrou.vida, 80.0, "golpeado no passo em que entrou")
