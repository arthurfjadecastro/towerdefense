extends GutTest
# O sistema de ondas: espera, fila de entradas e fim da entrada.

const Fabrica := preload("res://testes/apoio/fabrica.gd")

const ESPERA := 200

var inimigo: FichaUnidade
var onda_a: FichaOnda
var onda_b: FichaOnda
var ondas: Ondas


func before_each() -> void:
	inimigo = Fabrica.inimigo()
	onda_a = Fabrica.onda_a(inimigo)
	onda_b = Fabrica.onda_b(inimigo)
	ondas = _ondas([onda_a, onda_b])


## Ondas sobre a fase de teste com estas fichas e a espera de `ESPERA` passos.
func _ondas(fichas: Array[FichaOnda]) -> Ondas:
	var fase := Fabrica.fase_com_ondas(fichas, ESPERA / float(Relogio.PASSOS_POR_SEGUNDO))
	return Ondas.new(fase, Economia.new(0, 0), Fabrica.registro(), Fabrica.eventos())


func test_antes_de_comecar() -> void:
	assert_false(ondas.ja_comecou())
	assert_true(ondas.ha_proxima())
	assert_eq(ondas.proxima(), onda_a)
	assert_eq(ondas.total(), 2)
	assert_eq(ondas.passos_para_a_proxima(0), -1)
	assert_eq(ondas.entradas_de(50).size(), 0)
	assert_false(ondas.entrada_encerrada())


# Mudou no #207: os inimigos entram em blocos de até 5 (a fase de teste tem bloco 5), antes um a
# cada 1,5 s (passos 100, 130 e 160), depois os três da onda A num bloco só, no passo 100.
func test_entradas_da_onda_a() -> void:
	ondas.iniciar_proxima(100)
	assert_eq(ondas.iniciadas, 1)
	assert_true(ondas.ja_comecou())
	assert_eq(ondas.entradas_de(99).size(), 0)
	var bloco := ondas.entradas_de(100)
	assert_eq(bloco.size(), 3)
	for entrada in bloco:
		assert_eq(entrada.rota, 0)
		assert_eq(entrada.onda, 1)
		assert_eq(entrada.ficha, inimigo)
	assert_eq(ondas.entradas_de(1000).size(), 0)


func test_contagem_da_espera() -> void:
	ondas.iniciar_proxima(100)
	assert_eq(ondas.passos_para_a_proxima(100), 200)
	assert_eq(ondas.passos_para_a_proxima(150), 150)
	assert_eq(ondas.passos_para_a_proxima(300), 0)
	assert_eq(ondas.passos_para_a_proxima(400), 0)


# Mudou no #207: antes os dois da onda B entravam 2 s depois do começo, um a cada 1 s (passos 340 e
# 360); depois, num bloco só, no começo da onda (passo 300).
func test_entradas_da_onda_b() -> void:
	ondas.iniciar_proxima(100)
	ondas.iniciar_proxima(300)
	assert_eq(ondas.entradas_de(299).size(), 3, "a onda A")
	var bloco := ondas.entradas_de(300)
	assert_eq(bloco.size(), 2)
	for entrada in bloco:
		assert_eq(entrada.rota, 1)
		assert_eq(entrada.onda, 2)


# Mudou no #207: o último inimigo é o bloco da onda B, no passo 300 em que ela começa; antes o 2º da
# onda B, no passo 360.
func test_entrada_encerrada_so_depois_do_ultimo_entrar() -> void:
	ondas.iniciar_proxima(100)
	ondas.iniciar_proxima(300)
	assert_false(ondas.entrada_encerrada())
	ondas.entradas_de(299)
	assert_false(ondas.entrada_encerrada())
	ondas.entradas_de(300)
	assert_true(ondas.entrada_encerrada())


func test_depois_da_ultima() -> void:
	ondas.iniciar_proxima(0)
	ondas.iniciar_proxima(200)
	assert_false(ondas.ha_proxima())
	assert_null(ondas.proxima())
	assert_eq(ondas.passos_para_a_proxima(250), -1)


func test_mesmo_passo_dois_grupos_na_ordem_da_ficha() -> void:
	var x := Fabrica.inimigo()
	var y := Fabrica.inimigo()
	var onda := Fabrica.onda([Fabrica.grupo(x, 1, 0), Fabrica.grupo(y, 1, 1)])
	var o := _ondas([onda])
	o.iniciar_proxima(10)
	var entradas := o.entradas_de(10)
	assert_eq(entradas.size(), 2)
	assert_eq(entradas[0].ficha, x)
	assert_eq(entradas[0].rota, 0)
	assert_eq(entradas[1].ficha, y)
	assert_eq(entradas[1].rota, 1)


func test_grupo_de_quantidade_zero_nao_gera_entrada() -> void:
	var onda := Fabrica.onda([Fabrica.grupo(inimigo, 0, 0)])
	var o := _ondas([onda])
	o.iniciar_proxima(0)
	assert_eq(o.entradas_de(1000).size(), 0)
	assert_true(o.entrada_encerrada())


# Mudou no #207: a ordem dos passos vem dos blocos, antes dos atrasos (X com atraso de 2 s e Y de
# 1 s: Y antes de X). Mudou no #207 (decisão #240, opção C): X e Y, da mesma rota, viram um bloco
# misturado; antes X e Z no começo e Y 5 s depois (X, Z, Y), depois os três no começo, o bloco da
# rota 0 inteiro antes do da rota 1 (X, Y, Z).
func test_entradas_atrasadas_vem_na_ordem_do_passo() -> void:
	var x := Fabrica.inimigo()
	var y := Fabrica.inimigo()
	var z := Fabrica.inimigo()
	# Rota 0: X e Y num bloco só, no passo 100. Rota 1: Z, último da lista, também no passo 100.
	var onda := Fabrica.onda([Fabrica.grupo(x, 1, 0), Fabrica.grupo(y, 1, 0), Fabrica.grupo(z, 1, 1)])
	var o := _ondas([onda])
	o.iniciar_proxima(100)
	var atrasadas := o.entradas_de(1000)
	assert_eq(atrasadas.size(), 3)
	assert_eq(atrasadas[0].ficha, x)
	assert_eq(atrasadas[1].ficha, y)
	assert_eq(atrasadas[2].ficha, z)
	for entrada in atrasadas:
		assert_eq(entrada.passo, 100)


# Mudou no #207: antes a onda A, um a cada 1,5 s (passos 100, 130 e 160, pedidos em 131 e 160);
# depois dez na rota 0 em dois blocos de 5 (passos 100 e 200, o 2º pedido em 250).
func test_entrada_atrasada_devolve_o_que_ficou_para_tras() -> void:
	# Dez na rota 0: dois blocos de 5, nos passos 100 e 200.
	var o := _ondas([Fabrica.onda([Fabrica.grupo(inimigo, 10, 0)])])
	o.iniciar_proxima(100)
	assert_eq(o.entradas_de(100).size(), 5)
	assert_eq(o.entradas_de(250).size(), 5)
	assert_eq(o.entradas_de(1000).size(), 0)


# Mudou no #207: antes a onda 1 (k = 2) e a onda 2 (k = 0) entravam juntas no passo 60 pelos atrasos;
# depois o 2º bloco da onda 1 e o bloco da onda 2 entram juntos no passo 100 (5 + 2 entradas).
func test_mesmo_passo_a_onda_menor_vem_primeiro() -> void:
	# Onda 1: dez na rota 0, blocos nos passos 0 e 100. Onda 2 (a B) começa no passo 100.
	var o := _ondas([Fabrica.onda([Fabrica.grupo(inimigo, 10, 0)]), onda_b])
	o.iniciar_proxima(0)
	o.entradas_de(99)
	o.iniciar_proxima(100)
	var ondas_na_ordem: Array[int] = []
	for entrada in o.entradas_de(100):
		ondas_na_ordem.append(entrada.onda)
	assert_eq(ondas_na_ordem, [1, 1, 1, 1, 1, 2, 2] as Array[int])


# --- Os blocos (#207): espera de 200 passos (10 s) e blocos de 5 ---


func test_os_inimigos_de_um_bloco_entram_no_mesmo_passo() -> void:
	# Doze na rota 0: três blocos de 4, um a cada 10 s / 3.
	var o := _ondas([Fabrica.onda([Fabrica.grupo(inimigo, 12, 0)])])
	o.iniciar_proxima(100)
	var intervalo := Relogio.passos_de(10.0 / 3)
	assert_eq(o.entradas_de(100).size(), 4)
	assert_eq(o.entradas_de(100 + intervalo - 1).size(), 0)
	assert_eq(o.entradas_de(100 + intervalo).size(), 4, "o segundo bloco, um intervalo depois")
	var terceiro := 100 + Relogio.passos_de(2 * 10.0 / 3)
	assert_eq(o.entradas_de(terceiro - 1).size(), 0)
	assert_eq(o.entradas_de(terceiro).size(), 4)
	assert_true(o.entrada_encerrada())


func test_cada_rota_entra_no_seu_ritmo() -> void:
	# Rota 0: dez (2 blocos, a cada espera / 2). Rota 1: quinze (3 blocos, a cada espera / 3).
	var o := _ondas([Fabrica.onda([Fabrica.grupo(inimigo, 10, 0), Fabrica.grupo(inimigo, 15, 1)])])
	o.iniciar_proxima(0)
	var por_passo := {}
	for passo in ESPERA:
		for entrada in o.entradas_de(passo):
			var chave := "%d:%d" % [entrada.rota, passo]
			por_passo[chave] = por_passo.get(chave, 0) + 1
	var segundos := ESPERA / float(Relogio.PASSOS_POR_SEGUNDO)
	var esperado := {}
	for j in 2:
		esperado["0:%d" % Relogio.passos_de(j * segundos / 2)] = 5
	for j in 3:
		esperado["1:%d" % Relogio.passos_de(j * segundos / 3)] = 5
	assert_eq(por_passo, esperado)


func test_onda_antecipada_com_outra_entrando_nao_perde_nem_duplica() -> void:
	var primeira := Fabrica.onda([Fabrica.grupo(inimigo, 12, 0), Fabrica.grupo(inimigo, 7, 1)])
	var segunda := Fabrica.onda([Fabrica.grupo(inimigo, 9, 0), Fabrica.grupo(inimigo, 3, 2)])
	var o := _ondas([primeira, segunda])
	o.iniciar_proxima(0)
	var vistas := {}
	var por_onda := { 1: 0, 2: 0 }
	for passo in 400:
		# A segunda começa no passo 50, com a primeira ainda entrando.
		if passo == 50:
			o.iniciar_proxima(50)
		for entrada in o.entradas_de(passo):
			assert_eq(entrada.passo, passo, "nada entra atrasado")
			var chave := "%d/%d/%d" % [entrada.onda, entrada.grupo, entrada.k]
			assert_false(vistas.has(chave), "duplicada: " + chave)
			vistas[chave] = true
			por_onda[entrada.onda] += 1
	assert_eq(por_onda, { 1: 19, 2: 12 })
	assert_true(o.entrada_encerrada())


# Mudou no #207 (decisão #240, opção C): no mesmo passo, os blocos entram na ordem deles (por rota),
# não mais na ordem dos grupos da lista; antes [1, 1, 1, 1, 0, 0, 0], depois [0, 0, 0, 1, 1, 1, 1].
func test_os_inimigos_de_um_bloco_vem_juntos_com_outra_rota_no_mesmo_passo() -> void:
	# No passo 0 entram o bloco da rota 1 e o da rota 0; nenhum se intercala com o outro.
	var x := Fabrica.inimigo()
	var y := Fabrica.inimigo()
	var o := _ondas([Fabrica.onda([Fabrica.grupo(x, 4, 1), Fabrica.grupo(y, 3, 0)])])
	o.iniciar_proxima(0)
	var rotas: Array[int] = []
	for entrada in o.entradas_de(0):
		rotas.append(entrada.rota)
	assert_eq(rotas, [0, 0, 0, 1, 1, 1, 1] as Array[int])


# --- Os blocos misturados (#207, decisão #240, opção C) ---


func test_o_bloco_misturado_entra_no_mesmo_passo_com_as_entradas_seguidas() -> void:
	# Rota 0: 2 infantarias (grupo 0) e 3 cavalarias (grupo 2), um bloco só. Rota 1: 4 cavalarias
	# (grupo 1), no mesmo passo. As do bloco da rota 0 vêm seguidas, por grupo, antes da rota 1.
	var infantaria := Fabrica.inimigo(1.0)
	var cavalaria := Fabrica.inimigo(1.5)
	var onda := Fabrica.onda([Fabrica.grupo(infantaria, 2, 0), Fabrica.grupo(cavalaria, 4, 1), Fabrica.grupo(cavalaria, 3, 0)])
	var o := _ondas([onda])
	o.iniciar_proxima(30)
	var entradas := o.entradas_de(30)
	var vistas: Array = []
	for entrada in entradas:
		assert_eq(entrada.passo, 30)
		vistas.append([entrada.rota, entrada.grupo, entrada.k, entrada.velocidade_de_marcha])
	assert_eq(vistas, [
		[0, 0, 0, 1.0], [0, 0, 1, 1.0], [0, 2, 0, 1.0], [0, 2, 1, 1.0], [0, 2, 2, 1.0],
		[1, 1, 0, 1.5], [1, 1, 1, 1.5], [1, 1, 2, 1.5], [1, 1, 3, 1.5],
	])
	assert_true(o.entrada_encerrada())


func test_cada_entrada_leva_a_ficha_do_proprio_grupo() -> void:
	var infantaria := Fabrica.inimigo(1.0)
	var cavalaria := Fabrica.inimigo(1.5)
	var o := _ondas([Fabrica.onda([Fabrica.grupo(infantaria, 1, 0), Fabrica.grupo(cavalaria, 1, 0)])])
	o.iniciar_proxima(0)
	var entradas := o.entradas_de(0)
	assert_eq(entradas.size(), 2)
	assert_same(entradas[0].ficha, infantaria)
	assert_same(entradas[1].ficha, cavalaria)


func test_onda_antecipada_com_blocos_misturados_nao_perde_nem_duplica() -> void:
	var infantaria := Fabrica.inimigo(1.0)
	var cavalaria := Fabrica.inimigo(1.5)
	# Rota 0 misturada nas duas ondas; a segunda começa com a primeira ainda entrando.
	var primeira := Fabrica.onda([Fabrica.grupo(infantaria, 8, 0), Fabrica.grupo(cavalaria, 4, 0), Fabrica.grupo(cavalaria, 7, 1)])
	var segunda := Fabrica.onda([Fabrica.grupo(cavalaria, 3, 0), Fabrica.grupo(infantaria, 6, 0), Fabrica.grupo(infantaria, 3, 2)])
	var o := _ondas([primeira, segunda])
	o.iniciar_proxima(0)
	var vistas := {}
	var por_onda := { 1: 0, 2: 0 }
	var anterior: EntradaDeOnda = null
	for passo in 400:
		if passo == 50:
			o.iniciar_proxima(50)
		for entrada in o.entradas_de(passo):
			assert_eq(entrada.passo, passo, "nada entra atrasado")
			if anterior != null:
				assert_true(anterior.vem_antes_de(entrada), "na ordem de entrada")
			anterior = entrada
			var chave := "%d/%d/%d" % [entrada.onda, entrada.grupo, entrada.k]
			assert_false(vistas.has(chave), "duplicada: " + chave)
			vistas[chave] = true
			por_onda[entrada.onda] += 1
	assert_eq(por_onda, { 1: primeira.quantidade_total(), 2: segunda.quantidade_total() })
	assert_true(o.entrada_encerrada())


func test_iniciar_sem_proxima_nao_faz_nada() -> void:
	var o := _ondas([] as Array[FichaOnda])
	o.iniciar_proxima(0)
	assert_eq(o.iniciadas, 0)
	assert_eq(o.entradas_de(10).size(), 0)


func test_inicio_da_primeira_onda() -> void:
	assert_eq(ondas.inicio_da_primeira(), -1, "antes de começar")
	ondas.iniciar_proxima(100)
	assert_eq(ondas.inicio_da_primeira(), 100)
	ondas.iniciar_proxima(250)
	assert_eq(ondas.inicio_da_primeira(), 100, "a segunda não muda")


# Com registro e eventos: o começo das ondas, a espera vencida, a primeira chamada e a
# antecipação (GDD §3, item 3, e §3.1). Fase de teste: renda 1/s, extra da antecipação 10%.

var relogio: Relogio
var registro: Registro
var eventos: Eventos
var economia: Economia


func _ondas_da_partida() -> Ondas:
	relogio = Relogio.new()
	registro = Registro.new(3)
	eventos = Eventos.new(relogio)
	economia = Economia.new(0, 0, registro)
	var fase := Fabrica.fase_com_ondas([onda_a, onda_b], ESPERA / float(Relogio.PASSOS_POR_SEGUNDO))
	return Ondas.new(fase, economia, registro, eventos)


func _tipos(lista: Array[Evento]) -> Array[int]:
	var tipos: Array[int] = []
	for evento in lista:
		tipos.append(evento.tipo)
	return tipos


func test_comecar_uma_onda_conta_no_registro_e_avisa() -> void:
	var o := _ondas_da_partida()
	relogio.passo = 100
	o.iniciar_proxima(100)
	assert_eq(registro.inicio_das_ondas, [100] as Array[int])
	var recolhidos := eventos.recolher()
	assert_eq(recolhidos.size(), 1)
	assert_eq(recolhidos[0].tipo, Evento.Tipo.ONDA_COMECOU)
	assert_eq(recolhidos[0].passo, 100)
	assert_eq(recolhidos[0].valor, 1)


func test_chamar_a_primeira() -> void:
	var o := _ondas_da_partida()
	assert_eq(o.chamar_primeira(0), Recusa.NENHUMA)
	assert_eq(o.iniciadas, 1)
	assert_eq(o.chamar_primeira(5), Recusa.ONDA_JA_CHAMADA)
	assert_eq(o.iniciadas, 1)
	var sem_ondas := _ondas([] as Array[FichaOnda])
	assert_eq(sem_ondas.chamar_primeira(0), Recusa.SEM_PROXIMA_ONDA)


# Mudou no #207: antes 1 inimigo no passo 0, os outros 2 até o 199 e o 1º da onda 2 no passo 240;
# depois os 3 da onda 1 no passo 0 e os 2 da onda 2 no passo 200, em que ela começa.
func test_entradas_do_passo_comecam_a_onda_que_venceu_a_espera() -> void:
	var o := _ondas_da_partida()
	assert_eq(o.entradas_do_passo(0).size(), 0, "a primeira só começa por comando")
	assert_eq(o.iniciadas, 0)
	o.chamar_primeira(0)
	assert_eq(o.entradas_do_passo(0).size(), 3, "o bloco da onda 1")
	assert_eq(o.entradas_do_passo(199).size(), 0)
	assert_eq(o.iniciadas, 1)
	var segunda := o.entradas_do_passo(200)
	assert_eq(o.iniciadas, 2, "a espera de 200 passos venceu")
	assert_eq(registro.inicio_das_ondas, [0, 200] as Array[int])
	assert_eq(segunda.size(), 2, "o bloco da onda 2 entra no passo em que ela começa")
	assert_eq(segunda[0].onda, 2)


func test_recusa_de_antecipar() -> void:
	var o := _ondas_da_partida()
	assert_eq(o.recusa_de_antecipar(0), Recusa.SEM_PROXIMA_ONDA, "antes da primeira")
	o.chamar_primeira(0)
	assert_eq(o.recusa_de_antecipar(1), Recusa.NENHUMA)
	o.iniciar_proxima(50)
	assert_eq(o.recusa_de_antecipar(51), Recusa.SEM_PROXIMA_ONDA, "todas começaram")
	assert_eq(_ondas([] as Array[FichaOnda]).recusa_de_antecipar(0), Recusa.SEM_PROXIMA_ONDA)


func test_premio_de_antecipar() -> void:
	var o := _ondas_da_partida()
	assert_eq(o.premio_de_antecipar(0).comida, 0, "recusada: zeros")
	o.chamar_primeira(0)
	# Janela de 15 s maior que a espera de 10 s (200 passos): vale a espera, 200 passos.
	# Pulando 100 passos (5 s): renda de 5 + 10% × 100/200 de 30 (2 inimigos de 15) = 1,5 → 2.
	var premio := o.premio_de_antecipar(100)
	assert_eq(premio.comida, 7)
	assert_eq(premio.ouro, 6)


func test_antecipar_paga_conta_avisa_e_comeca() -> void:
	var o := _ondas_da_partida()
	o.chamar_primeira(0)
	eventos.recolher()
	relogio.passo = 100
	assert_eq(o.antecipar(100, true), Recusa.NENHUMA)
	assert_eq(o.iniciadas, 2)
	assert_eq(economia.comida, 7)
	assert_eq(economia.ouro, 6)
	assert_eq(registro.antecipacoes, 1)
	assert_eq(registro.antecipacoes_por_toque_duplo, 1)
	assert_eq(registro.passos_antecipados, 100)
	var recolhidos := eventos.recolher()
	assert_eq(_tipos(recolhidos), [Evento.Tipo.ONDA_ANTECIPADA, Evento.Tipo.ONDA_COMECOU] as Array[int])
	assert_eq(recolhidos[0].valor, 100)
	assert_eq(recolhidos[1].valor, 2)


func test_antecipar_sem_passos_pulados_so_comeca() -> void:
	var o := _ondas_da_partida()
	o.chamar_primeira(0)
	eventos.recolher()
	assert_eq(o.antecipar(200, false), Recusa.NENHUMA)
	assert_eq(o.iniciadas, 2)
	assert_eq(economia.comida, 0)
	assert_eq(registro.antecipacoes, 0)
	assert_eq(_tipos(eventos.recolher()), [Evento.Tipo.ONDA_COMECOU] as Array[int])


func test_antecipar_recusado_nao_muda_nada() -> void:
	var o := _ondas_da_partida()
	assert_eq(o.antecipar(0, false), Recusa.SEM_PROXIMA_ONDA)
	assert_eq(o.iniciadas, 0)
	assert_eq(eventos.recolher().size(), 0)


# --- A janela de antecipação (decisão #67): espera de 75 s = 1500 passos, janela de 15 s = 300 ---

const ESPERA_LONGA := 1500
const JANELA := 300


## Três ondas, espera de 75 s e janela de 15 s; a primeira já foi chamada no passo 0.
func _ondas_com_janela(janela: float = 15.0, espera: float = 75.0) -> Ondas:
	var fase := Fabrica.fase_com_ondas([onda_a, onda_b, onda_a], espera)
	fase.janela_de_antecipacao = janela
	relogio = Relogio.new()
	registro = Registro.new(3)
	eventos = Eventos.new(relogio)
	economia = Economia.new(0, 0, registro)
	var o := Ondas.new(fase, economia, registro, eventos)
	o.chamar_primeira(0)
	eventos.recolher()
	return o


func test_antecipar_fora_da_janela_e_recusado_sem_efeito() -> void:
	var o := _ondas_com_janela()
	for passo in [1, 600, 1199]:
		assert_eq(o.recusa_de_antecipar(passo), Recusa.FORA_DA_JANELA, "passo %d" % passo)
		assert_eq(o.antecipar(passo, false), Recusa.FORA_DA_JANELA, "passo %d" % passo)
		var premio := o.premio_de_antecipar(passo)
		assert_eq(premio.comida + premio.ouro, 0, "sem prêmio no passo %d" % passo)
	assert_eq(o.iniciadas, 1)
	assert_eq(economia.comida, 0)
	assert_eq(registro.antecipacoes, 0)
	assert_eq(eventos.recolher().size(), 0)


func test_antecipar_ao_abrir_a_janela_paga_o_maximo() -> void:
	var o := _ondas_com_janela()
	# Passo 1200: faltam 300 passos (15 s). Renda de 15 s e extra de 10% inteiro de 30 e de 16.
	assert_eq(o.antecipar(1200, false), Recusa.NENHUMA)
	assert_eq(economia.comida, 15 + Economia.parte_de(30, 0.10))
	assert_eq(economia.ouro, 15 + Economia.parte_de(16, 0.10))
	assert_eq(o.iniciadas, 2)
	assert_eq(registro.inicio_das_ondas, [0, 1200] as Array[int])


func test_extra_cai_no_meio_da_janela() -> void:
	var o := _ondas_com_janela()
	# Passo 1350: faltam 150 passos = 7,5 s, 7 inteiros; extra de 10% × 150/300 = 5%.
	var premio := o.premio_de_antecipar(1350)
	assert_eq(premio.comida, 7 + Economia.parte_de(30, 0.05))
	assert_eq(premio.ouro, 7 + Economia.parte_de(16, 0.05))


func test_falta_um_passo_nao_paga_renda_e_o_extra_e_minimo() -> void:
	var o := _ondas_com_janela()
	# Passo 1499: falta 1 passo (0 s inteiros); extra de 10% × 1/300.
	assert_eq(o.antecipar(1499, false), Recusa.NENHUMA)
	assert_eq(economia.comida, Economia.parte_de(30, 0.10 * 1.0 / JANELA))
	assert_eq(economia.ouro, Economia.parte_de(16, 0.10 * 1.0 / JANELA))
	assert_eq(registro.passos_antecipados, 1)


func test_no_passo_1500_a_onda_comeca_sozinha_e_a_seguinte_so_na_janela() -> void:
	var o := _ondas_com_janela()
	o.entradas_do_passo(1500)
	assert_eq(o.iniciadas, 2)
	assert_eq(o.recusa_de_antecipar(1500), Recusa.FORA_DA_JANELA, "agora a próxima é a onda 3")
	# A onda 3 começa em 1500 + 1500 = 3000; a janela dela abre em 2700.
	assert_eq(o.recusa_de_antecipar(2699), Recusa.FORA_DA_JANELA)
	assert_eq(o.recusa_de_antecipar(2700), Recusa.NENHUMA)


func test_sem_cadeia() -> void:
	var o := _ondas_com_janela()
	assert_eq(o.antecipar(1200, false), Recusa.NENHUMA)
	assert_eq(o.antecipar(1201, false), Recusa.FORA_DA_JANELA, "a janela da onda 3 abre em 2400")
	assert_eq(o.iniciadas, 2)
	o.entradas_do_passo(2399)
	assert_eq(o.iniciadas, 2)
	assert_eq(o.recusa_de_antecipar(2399), Recusa.FORA_DA_JANELA)
	assert_eq(o.recusa_de_antecipar(2400), Recusa.NENHUMA)
	# A onda 3 começa sozinha 1500 passos depois do início da 2 (1200 + 1500).
	o.entradas_do_passo(2700)
	assert_eq(o.iniciadas, 3)


func test_sinalizador_a_vista() -> void:
	var o := _ondas_com_janela()
	var antes := Ondas.new(Fabrica.fase_com_ondas([onda_a, onda_b], 75.0), Economia.new(0, 0), Fabrica.registro(), Fabrica.eventos())
	assert_true(antes.sinalizador_a_vista(0), "antes da primeira onda")
	assert_true(antes.sinalizador_a_vista(500), "antes da primeira onda, a qualquer hora")
	assert_false(o.sinalizador_a_vista(1))
	assert_false(o.sinalizador_a_vista(1199))
	assert_true(o.sinalizador_a_vista(1200))
	assert_true(o.sinalizador_a_vista(1499))
	o.antecipar(1300, false)
	o.antecipar(1300, false)
	assert_false(o.sinalizador_a_vista(1301), "logo depois de antecipar")
	o.iniciar_proxima(2700)
	assert_false(o.sinalizador_a_vista(2800), "depois da última não há próxima")
	assert_false(_ondas([] as Array[FichaOnda]).sinalizador_a_vista(0), "fase sem ondas")


func test_janela_zero_nunca_deixa_antecipar() -> void:
	var o := _ondas_com_janela(0.0)
	assert_false(o.sinalizador_a_vista(1499))
	assert_eq(o.recusa_de_antecipar(1400), Recusa.FORA_DA_JANELA)
	var antes := Ondas.new(_fase_com_janela(0.0), Economia.new(0, 0), Fabrica.registro(), Fabrica.eventos())
	assert_true(antes.sinalizador_a_vista(0), "antes da primeira onda ainda vale")


func test_janela_igual_a_espera_fica_sempre_aberta() -> void:
	var o := _ondas_com_janela(75.0)
	assert_eq(o.recusa_de_antecipar(1), Recusa.NENHUMA)
	assert_true(o.sinalizador_a_vista(1))
	# Pulando 1499 passos (74 s inteiros): renda de 74 + 10% × 1499/1500 de 30.
	assert_eq(o.premio_de_antecipar(1).comida, 74 + Economia.parte_de(30, 0.10 * 1499.0 / ESPERA_LONGA))


func _fase_com_janela(janela: float) -> FichaFase:
	var fase := Fabrica.fase_com_ondas([onda_a, onda_b], 75.0)
	fase.janela_de_antecipacao = janela
	return fase


func test_janela_maior_que_a_espera_vale_a_espera_inteira() -> void:
	# Espera de 10 s = 200 passos e janela de 15 s: a janela é limitada à espera (200 passos).
	var o := _ondas_com_janela(15.0, 10.0)
	assert_true(o.sinalizador_a_vista(1))
	assert_true(o.sinalizador_a_vista(199))
	assert_eq(o.recusa_de_antecipar(1), Recusa.NENHUMA)
	# Passo 1: pulados 199 (9 s inteiros); extra = 10% × 199 ÷ 200 (passos da espera) de 30 e de 16.
	assert_eq(o.antecipar(1, false), Recusa.NENHUMA)
	assert_eq(economia.comida, 9 + Economia.parte_de(30, 0.10 * 199.0 / 200))
	assert_eq(economia.ouro, 9 + Economia.parte_de(16, 0.10 * 199.0 / 200))


func test_antecipar_no_passo_em_que_a_onda_comeca_sozinha_nao_paga() -> void:
	var o := _ondas_com_janela()
	# Passo 1500: faltam 0 passos; nada é pulado, então nada é pago nem registrado.
	assert_eq(o.antecipar(1500, false), Recusa.NENHUMA)
	assert_eq(o.iniciadas, 2)
	assert_eq(economia.comida + economia.ouro, 0)
	assert_eq(registro.antecipacoes, 0)


func test_a_janela_nao_vale_antes_da_primeira_onda() -> void:
	var antes := Ondas.new(_fase_com_janela(15.0), Economia.new(0, 0), Fabrica.registro(), Fabrica.eventos())
	assert_false(antes._na_janela(0), "sem contagem (-1 passos) não há janela")


# --- A falange (pedido do John, 18/12/2026): pelotões em fileiras de 5, a frente corpo a corpo e os
# arqueiros atrás; cada fileira entra quando a da frente andou o espaço entre unidades ---


## Ondas sobre a fase de teste com blocos de até 20.
func _ondas_de_pelotao(fichas: Array[FichaOnda]) -> Ondas:
	var fase := Fabrica.fase_com_ondas(fichas, ESPERA / float(Relogio.PASSOS_POR_SEGUNDO))
	fase.tamanho_do_bloco = 20
	return Ondas.new(fase, Economia.new(0, 0), Fabrica.registro(), Fabrica.eventos())


func _arqueiro_inimigo() -> FichaUnidade:
	var a := Fabrica.inimigo()
	a.id = &"arqueiro_inimigo_de_teste"
	a.linha = FichaUnidade.Linha.ARQUEIRO
	a.a_distancia = true
	return a


## As fichas que entram em cada passo, na ordem da fila, de `passo` até `passo + passos`.
func _fileiras(o: Ondas, passo: int, passos: int) -> Dictionary:
	var por_passo := {}
	for p in range(passo, passo + passos):
		var fichas: Array = []
		for entrada in o.entradas_de(p):
			fichas.append(entrada.ficha.id)
		if not fichas.is_empty():
			por_passo[p - passo] = fichas
	return por_passo


func test_o_pelotao_entra_em_fileiras_de_5_com_os_arqueiros_atras() -> void:
	# Os arqueiros vêm primeiro na ficha da onda, mas entram atrás: 12 infantarias e 8 arqueiros, um
	# pelotão de 20 em 4 fileiras. Velocidade 1 e espaço 1: uma fileira a cada 1 s.
	var arqueiro := _arqueiro_inimigo()
	var o := _ondas_de_pelotao([Fabrica.onda([Fabrica.grupo(arqueiro, 8, 0), Fabrica.grupo(inimigo, 12, 0)])])
	o.iniciar_proxima(0)
	var d := Relogio.passos_de(1.0)
	var i := inimigo.id
	var a := arqueiro.id
	assert_eq(_fileiras(o, 0, ESPERA), {
		0: [i, i, i, i, i],
		d: [i, i, i, i, i],
		2 * d: [i, i, a, a, a],
		3 * d: [a, a, a, a, a],
	})


func test_a_fileira_espera_conforme_a_velocidade_do_pelotao() -> void:
	# Velocidade 2 (o pelotão anda 2 u por s): a fileira de trás entra 0,5 s depois.
	var rapido := Fabrica.inimigo(2.0)
	var o := _ondas_de_pelotao([Fabrica.onda([Fabrica.grupo(rapido, 10, 0)])])
	o.iniciar_proxima(0)
	assert_eq(o.entradas_de(0).size(), 5)
	assert_eq(o.entradas_de(Relogio.passos_de(0.5)).size(), 5)


func test_o_chefe_entra_por_ultimo_atras_dos_arqueiros() -> void:
	var arqueiro := _arqueiro_inimigo()
	var chefe := Fabrica.chefe()
	var o := _ondas_de_pelotao([Fabrica.onda([
		Fabrica.grupo(chefe, 1, 0), Fabrica.grupo(arqueiro, 5, 0), Fabrica.grupo(inimigo, 4, 0)])])
	o.iniciar_proxima(0)
	var d := Relogio.passos_de(1.0)
	var i := inimigo.id
	var a := arqueiro.id
	assert_eq(_fileiras(o, 0, ESPERA), {0: [i, i, i, i, a], d: [a, a, a, a, chefe.id]})


func test_blocos_de_ate_5_entram_numa_fileira_so() -> void:
	# Como antes da falange: o bloco inteiro no mesmo passo.
	var arqueiro := _arqueiro_inimigo()
	var o := _ondas([Fabrica.onda([Fabrica.grupo(arqueiro, 2, 0), Fabrica.grupo(inimigo, 3, 0)])])
	o.iniciar_proxima(0)
	assert_eq(o.entradas_de(0).size(), 5)


# --- A duração própria da onda (pedido do John, 27/12/2026: ondas finais mais juntas) ---


## A onda A dura 5 s (100 passos) na fase de espera 10 s (200 passos).
func _com_a_onda_a_curta() -> Ondas:
	onda_a.duracao = 5.0
	return _ondas([onda_a, onda_b, Fabrica.onda_a(inimigo)])


func test_a_onda_com_duracao_propria_chama_a_seguinte_mais_cedo() -> void:
	var o := _com_a_onda_a_curta()
	o.iniciar_proxima(100)
	assert_eq(o.passos_para_a_proxima(100), 100)
	o.entradas_do_passo(199)
	assert_eq(o.iniciadas, 1)
	o.entradas_do_passo(200)
	assert_eq(o.iniciadas, 2)
	assert_eq(o.passos_para_a_proxima(200), 200, "a onda B, sem duração própria, usa a espera da fase")


func test_os_blocos_da_onda_com_duracao_propria_entram_dentro_dela() -> void:
	var onda := Fabrica.onda([Fabrica.grupo(inimigo, 10, 0)])
	onda.duracao = 5.0
	var o := _ondas([onda])
	o.iniciar_proxima(0)
	assert_eq(o.entradas_de(49).size(), 5, "o primeiro bloco")
	assert_eq(o.entradas_de(50).size(), 5, "o segundo, na metade dos 5 s")


func test_a_janela_de_antecipar_nao_passa_da_duracao_da_onda() -> void:
	onda_a.duracao = 5.0
	var fase := Fabrica.fase_com_ondas([onda_a, onda_b], 10.0)
	fase.janela_de_antecipacao = 8.0
	var o := Ondas.new(fase, Economia.new(0, 0), Fabrica.registro(), Fabrica.eventos())
	o.iniciar_proxima(0)
	assert_eq(o.passos_da_janela(), 100, "a onda A inteira")
	assert_eq(o.passos_da_espera(), 100)
	o.iniciar_proxima(100)
	assert_eq(o.passos_da_janela(), 160)
	assert_eq(o.passos_da_espera(), 200)
