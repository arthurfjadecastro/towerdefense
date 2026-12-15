extends GutTest
## O estado, a direção e o quadro da animação de uma unidade (#197), decididos a cada quadro só pelo
## que a tela observa. Tempo em segundos de jogo; 10 quadros por segundo.

const E := AnimacaoDaUnidade.Estado
const SUL := DirecaoDaArte.SUL
const NORTE := DirecaoDaArte.NORTE
const LESTE := DirecaoDaArte.LESTE
const OESTE := DirecaoDaArte.OESTE

var arte: ArteDaUnidade


## Todas as direções: parado 4 quadros, andar 6, atacar 3, defender 2, morrer 5.
func before_each() -> void:
	arte = _arte_com(3)


## A mesma arte, com `quadros_do_atacar` quadros no `atacar`.
func _arte_com(quadros_do_atacar: int) -> ArteDaUnidade:
	var animacoes := {}
	var quantos := {"parado": 4, "andar": 6, "atacar": quadros_do_atacar, "defender": 2, "morrer": 5}
	var y := 0
	for nome in quantos:
		var por_direcao := {}
		for direcao in DirecaoDaArte.NOMES:
			por_direcao[direcao] = {"folha": 0, "x": 0, "y": y, "quadros": quantos[nome]}
			y += 10
		animacoes[nome] = por_direcao
	return ArteDaUnidade.new({"celula": [10, 10], "pes": [5, 9], "altura_visivel": 8, "folhas": ["x.png"],
			"animacoes": animacoes})


func _nova(id := 10, pos := Vector2.ZERO, espera := 0, vida := 100.0) -> AnimacaoDaUnidade:
	return AnimacaoDaUnidade.new(id, arte, 0.0, pos, espera, vida)


func test_comeca_parada_de_frente() -> void:
	var a := _nova()
	assert_eq(a.estado, E.PARADO)
	assert_eq(a.direcao, SUL)


## O `parado` é pose fixa: o primeiro quadro da linha, sempre, para qualquer id. A arte gerada
## redesenha o corpo inteiro a cada quadro, e em laço as pernas pareciam correr no lugar.
func test_parado_e_pose_fixa_no_primeiro_quadro_para_qualquer_id() -> void:
	for id in [1, 2, 3, 7, 12]:
		var a := _nova(id)
		for passo in 61:
			var agora := passo * 0.05
			a.observar(agora, Vector2.ZERO, Vector2.ZERO, 0, 100.0)
			assert_eq(a.estado, E.PARADO)
			assert_eq(a.quadro(agora), 0, "id %d em %.2f s" % [id, agora])
			if a.quadro(agora) != 0:
				break


## Voltando a andar, o `andar` troca de quadro a 10 por segundo, como antes.
func test_parado_que_volta_a_andar_troca_de_quadro_no_andar() -> void:
	var a := _nova(12)
	a.observar(1.0, Vector2.ZERO, Vector2.ZERO, 0, 100.0)
	a.observar(1.05, Vector2(0, -0.1), Vector2.ZERO, 0, 100.0)
	assert_eq(a.estado, E.ANDAR)
	var primeiro := a.quadro(1.05)
	a.observar(1.15, Vector2(0, -0.2), Vector2.ZERO, 0, 100.0)
	assert_eq(a.quadro(1.15), (primeiro + 1) % 6)
	a.observar(1.65, Vector2(0, -0.7), Vector2.ZERO, 0, 100.0)
	assert_eq(a.quadro(1.65), primeiro, "volta ao primeiro depois dos 6 quadros")


func test_anda_enquanto_a_posicao_muda_virado_para_onde_vai() -> void:
	var a := _nova()
	a.observar(0.05, Vector2(0, -0.1), Vector2.ZERO, 0, 100.0)
	assert_eq(a.estado, E.ANDAR)
	assert_eq(a.direcao, NORTE)
	a.observar(0.1, Vector2(0.1, -0.1), Vector2.ZERO, 0, 100.0)
	assert_eq(a.direcao, LESTE)


func test_entre_dois_passos_da_regra_continua_andando() -> void:
	# A posição das tropas só muda de passo em passo (20 por segundo); a tela desenha mais quadros.
	var a := _nova()
	a.observar(0.05, Vector2(0, -0.1), Vector2.ZERO, 0, 100.0)
	a.observar(0.066, Vector2(0, -0.1), Vector2.ZERO, 0, 100.0)
	a.observar(0.083, Vector2(0, -0.1), Vector2.ZERO, 0, 100.0)
	assert_eq(a.estado, E.ANDAR)


func test_para_quando_a_posicao_fica_parada() -> void:
	var a := _nova()
	a.observar(0.05, Vector2(0, -0.1), Vector2.ZERO, 0, 100.0)
	a.observar(0.05 + AnimacaoDaUnidade.TEMPO_PARA_PARAR + 0.01, Vector2(0, -0.1), Vector2.ZERO, 0, 100.0)
	assert_eq(a.estado, E.PARADO)
	assert_eq(a.direcao, NORTE, "parado fica virado para onde andava")


func test_golpe_quando_a_espera_sobe_toca_atacar_uma_vez_virado_para_o_alvo() -> void:
	var a := _nova()
	a.observar(0.05, Vector2.ZERO, Vector2(-2, 0), 20, 100.0)
	assert_eq(a.estado, E.ATACAR)
	assert_eq(a.direcao, OESTE)
	assert_eq(a.quadro(0.05), 0)
	a.observar(0.15, Vector2.ZERO, Vector2(-2, 0), 18, 100.0)
	assert_eq(a.quadro(0.15), 1)
	a.observar(0.25, Vector2.ZERO, Vector2(-2, 0), 16, 100.0)
	assert_eq(a.quadro(0.25), 2)
	a.observar(0.36, Vector2.ZERO, Vector2(-2, 0), 14, 100.0)
	assert_eq(a.estado, E.PARADO, "acabados os 3 quadros, volta")
	assert_eq(a.direcao, OESTE, "entre um golpe e outro, de frente para o alvo")


## Durante o `atacar` o desenho avança na direção do alvo e volta: nada no começo, o pico no meio da
## animação (3 quadros: 0,15 s), nada no fim. Só desenho: a posição da unidade não muda.
func test_o_golpe_avanca_o_desenho_para_o_alvo_e_volta() -> void:
	var a := _nova()
	assert_eq(a.avanco_do_golpe(0.0), Vector2.ZERO, "parada")
	a.observar(0.05, Vector2.ZERO, Vector2(0, -2), 20, 100.0)
	assert_almost_eq(a.avanco_do_golpe(0.05), Vector2.ZERO, Vector2.ONE * 0.0001, "começo")
	assert_almost_eq(a.avanco_do_golpe(0.2), Vector2(0, -AnimacaoDaUnidade.AVANCO_DO_GOLPE), Vector2.ONE * 0.0001,
			"meio")
	assert_almost_eq(a.avanco_do_golpe(0.35), Vector2.ZERO, Vector2.ONE * 0.0001, "fim")
	assert_eq(AnimacaoDaUnidade.AVANCO_DO_GOLPE, 0.25)


## Num `atacar` comprido (10 quadros: 1 s) o golpe está desenhado nos primeiros quadros, e é neles
## que o desenho avança: o pico em 0,15 s e de volta em `TEMPO_DO_AVANCO`, não no meio da animação.
func test_num_atacar_comprido_o_avanco_acontece_no_comeco() -> void:
	arte = _arte_com(10)
	var a := _nova()
	a.observar(0.05, Vector2.ZERO, Vector2(0, -2), 20, 100.0)
	assert_almost_eq(a.avanco_do_golpe(0.05), Vector2.ZERO, Vector2.ONE * 0.0001, "começo")
	assert_almost_eq(a.avanco_do_golpe(0.2), Vector2(0, -AnimacaoDaUnidade.AVANCO_DO_GOLPE), Vector2.ONE * 0.0001,
			"pico no golpe")
	assert_almost_eq(a.avanco_do_golpe(0.35), Vector2.ZERO, Vector2.ONE * 0.0001, "de volta")
	assert_almost_eq(a.avanco_do_golpe(0.55), Vector2.ZERO, Vector2.ONE * 0.0001, "meio da animação: parado")
	assert_eq(AnimacaoDaUnidade.TEMPO_DO_AVANCO, 0.3)


## Num `atacar` comprido, quem volta a andar depois do golpe (`TEMPO_DO_GOLPE`) anda: não desliza pelo
## caminho na pose de ataque até o último quadro. Durante o golpe, e parada, continua no `atacar`.
func test_andar_interrompe_o_atacar_comprido_depois_do_golpe() -> void:
	arte = _arte_com(10)
	var a := _nova()
	a.observar(0.05, Vector2.ZERO, Vector2(0, 2), 20, 100.0)
	a.observar(0.3, Vector2(0.5, 0), Vector2.ZERO, 15, 100.0)
	assert_eq(a.estado, E.ATACAR, "andando no meio do golpe: ainda golpeia")
	a.observar(0.44, Vector2(0.8, 0), Vector2.ZERO, 13, 100.0)
	assert_eq(a.estado, E.ATACAR, "0,39 s de golpe: ainda golpeia")
	a.observar(0.45, Vector2(1, 0), Vector2.ZERO, 12, 100.0)
	assert_eq(a.estado, E.ANDAR, "0,4 s de golpe e andando: anda")
	assert_eq(a.direcao, LESTE)
	assert_eq(AnimacaoDaUnidade.TEMPO_DO_GOLPE, 0.4)


## Só interrompe quem se mexeu agora: quem deu um passo durante o golpe e já parou (ainda dentro de
## `TEMPO_PARA_PARAR`) continua no `atacar` até o fim.
func test_quem_ja_parou_nao_interrompe_o_atacar_comprido() -> void:
	arte = _arte_com(10)
	var a := _nova()
	a.observar(0.05, Vector2.ZERO, Vector2(0, 2), 20, 100.0)
	a.observar(0.38, Vector2(0.5, 0), Vector2(0, 2), 14, 100.0)
	a.observar(0.47, Vector2(0.5, 0), Vector2(0, 2), 12, 100.0)
	assert_eq(a.estado, E.ATACAR, "parou há 0,09 s: não é andar")
	assert_eq(a.quadro(0.47), 4)
	a.observar(0.9, Vector2(0.5, 0), Vector2(0, 2), 3, 100.0)
	assert_eq(a.estado, E.ATACAR)
	assert_eq(a.quadro(0.9), 8)


## Num `atacar` comprido (do tamanho do intervalo entre golpes) o `defender` só teria vez se o ataque
## parasse: o dano que chega depois do golpe (`TEMPO_DO_GOLPE`) toca o `defender` no lugar do
## preparo; o que chega durante o golpe não interrompe.
func test_dano_depois_do_golpe_toca_defender_no_atacar_comprido() -> void:
	arte = _arte_com(10)
	var a := _nova()
	a.observar(0.05, Vector2.ZERO, Vector2(0, 2), 20, 100.0)
	a.observar(0.3, Vector2.ZERO, Vector2(0, 2), 15, 90.0)
	assert_eq(a.estado, E.ATACAR, "dano durante o golpe: segue golpeando")
	a.observar(0.5, Vector2.ZERO, Vector2(0, 2), 11, 80.0)
	assert_eq(a.estado, E.DEFENDER, "dano depois do golpe: defende")
	assert_eq(a.quadro(0.5), 0)


## Depois de interrompido (pelo `defender` ou pelo `andar`), o golpe seguinte recomeça o `atacar`.
func test_golpe_seguinte_recomeca_o_atacar_depois_de_interrompido() -> void:
	arte = _arte_com(10)
	var a := _nova()
	a.observar(0.05, Vector2.ZERO, Vector2(0, 2), 20, 100.0)
	a.observar(0.5, Vector2.ZERO, Vector2(0, 2), 11, 80.0)
	assert_eq(a.estado, E.DEFENDER)
	a.observar(0.6, Vector2.ZERO, Vector2(0, 2), 9, 80.0)
	assert_eq(a.estado, E.DEFENDER, "o defender toca os 2 quadros dele")
	a.observar(1.05, Vector2.ZERO, Vector2(0, 2), 20, 80.0)
	assert_eq(a.estado, E.ATACAR)
	assert_eq(a.quadro(1.05), 0)
	a.observar(1.5, Vector2(1, 0), Vector2.ZERO, 11, 80.0)
	assert_eq(a.estado, E.ANDAR)
	a.observar(2.05, Vector2(1, 0), Vector2(0, 2), 20, 80.0)
	assert_eq(a.estado, E.ATACAR)
	assert_eq(a.quadro(2.05), 0)


func test_parada_o_atacar_comprido_toca_ate_o_fim() -> void:
	arte = _arte_com(10)
	var a := _nova()
	a.observar(0.05, Vector2.ZERO, Vector2(0, 2), 20, 100.0)
	a.observar(0.6, Vector2.ZERO, Vector2(0, 2), 9, 100.0)
	assert_eq(a.estado, E.ATACAR)
	assert_eq(a.quadro(0.6), 5)
	a.observar(1.0, Vector2.ZERO, Vector2(0, 2), 1, 100.0)
	assert_eq(a.quadro(1.0), 9)
	a.observar(1.06, Vector2.ZERO, Vector2(0, 2), 0, 100.0)
	assert_eq(a.estado, E.PARADO)


func test_golpe_sem_alvo_conhecido_avanca_para_onde_a_unidade_olha() -> void:
	var a := _nova()
	a.observar(0.05, Vector2(0.1, 0), Vector2.ZERO, 0, 100.0)
	a.observar(0.5, Vector2(0.1, 0), Vector2.ZERO, 20, 100.0)
	assert_eq(a.estado, E.ATACAR)
	assert_almost_eq(a.avanco_do_golpe(0.65), Vector2(AnimacaoDaUnidade.AVANCO_DO_GOLPE, 0), Vector2.ONE * 0.0001)


func test_espera_que_so_desce_nao_e_golpe() -> void:
	var a := _nova(10, Vector2.ZERO, 20)
	a.observar(0.05, Vector2.ZERO, Vector2(-2, 0), 19, 100.0)
	assert_eq(a.estado, E.PARADO)


func test_golpe_e_espera_que_volta_a_subir_mesmo_sem_ter_passado_pelo_zero_no_quadro() -> void:
	# Num quadro com dois passos a espera pode ir de 1 a 0 e voltar ao intervalo.
	var a := _nova(10, Vector2.ZERO, 1)
	a.observar(0.1, Vector2.ZERO, Vector2(0, 2), 19, 100.0)
	assert_eq(a.estado, E.ATACAR)
	assert_eq(a.direcao, SUL)


func test_vida_que_cai_toca_defender_uma_vez() -> void:
	var a := _nova()
	a.observar(0.05, Vector2.ZERO, Vector2.ZERO, 0, 90.0)
	assert_eq(a.estado, E.DEFENDER)
	assert_eq(a.quadro(0.05), 0)
	a.observar(0.15, Vector2.ZERO, Vector2.ZERO, 0, 90.0)
	assert_eq(a.quadro(0.15), 1)
	a.observar(0.26, Vector2.ZERO, Vector2.ZERO, 0, 90.0)
	assert_eq(a.estado, E.PARADO)


func test_defender_nao_interrompe_atacar() -> void:
	var a := _nova()
	a.observar(0.05, Vector2.ZERO, Vector2(2, 0), 20, 100.0)
	a.observar(0.1, Vector2.ZERO, Vector2(2, 0), 19, 80.0)
	assert_eq(a.estado, E.ATACAR)
	assert_eq(a.quadro(0.1), 0)


func test_golpe_no_meio_do_defender_vira_atacar() -> void:
	var a := _nova()
	a.observar(0.05, Vector2.ZERO, Vector2.ZERO, 0, 80.0)
	a.observar(0.1, Vector2.ZERO, Vector2(2, 0), 20, 80.0)
	assert_eq(a.estado, E.ATACAR)


func test_defender_e_atacar_valem_mais_que_andar() -> void:
	var a := _nova()
	a.observar(0.05, Vector2(1, 0), Vector2(0, 2), 20, 100.0)
	assert_eq(a.estado, E.ATACAR)
	assert_eq(a.direcao, SUL, "virado para o alvo, não para onde anda")
	a.observar(0.4, Vector2(2, 0), Vector2.ZERO, 10, 90.0)
	assert_eq(a.estado, E.DEFENDER)


func test_trocar_de_alvo_no_meio_do_atacar_nao_tira_o_quadro_da_linha() -> void:
	var a := _nova()
	a.observar(0.05, Vector2.ZERO, Vector2(2, 0), 20, 100.0)
	var tempo := 0.05
	for i in 30:
		tempo += 0.016
		var alvo := Vector2.from_angle(i * 0.7) * 2.0
		a.observar(tempo, Vector2(i * 0.01, 0), alvo, 20 - floori(i / 3.0), 100.0 - i)
		var quadro := a.quadro(tempo)
		assert_between(quadro, 0, arte.quadros(a.estado, a.direcao) - 1, "quadro %d em %.3f s" % [quadro, tempo])


func test_morrer_segura_o_ultimo_quadro_e_acaba_em_tempo_do_corpo() -> void:
	var a := _nova()
	a.morrer(1.0)
	assert_eq(a.estado, E.MORRER)
	assert_eq(a.quadro(1.0), 0)
	assert_eq(a.quadro(1.2), 2)
	assert_eq(a.quadro(1.9), 4, "fica no último")
	assert_false(a.acabou(1.0 + AnimacaoDaUnidade.TEMPO_DO_CORPO - 0.01))
	assert_true(a.acabou(1.0 + AnimacaoDaUnidade.TEMPO_DO_CORPO))


func test_o_corpo_apaga_no_ultimo_meio_segundo() -> void:
	var a := _nova()
	a.morrer(1.0)
	assert_eq(a.transparencia(1.0), 1.0)
	assert_eq(a.transparencia(1.99), 1.0)
	assert_almost_eq(a.transparencia(2.25), 0.5, 0.001)
	assert_eq(a.transparencia(2.5), 0.0)


func test_morrer_guarda_a_direcao_que_tinha() -> void:
	var a := _nova()
	a.observar(0.05, Vector2(-0.1, 0), Vector2.ZERO, 0, 100.0)
	a.morrer(0.1)
	assert_eq(a.direcao, OESTE)


func test_tempo_parado_congela_estado_e_quadro() -> void:
	# Na pausa o tempo de jogo não anda e a posição desenhada não muda: nada pode trocar.
	var a := _nova()
	a.observar(0.05, Vector2(0, -0.1), Vector2.ZERO, 0, 100.0)
	var quadro := a.quadro(0.05)
	for i in 20:
		a.observar(0.05, Vector2(0, -0.1), Vector2.ZERO, 0, 100.0)
	assert_eq(a.estado, E.ANDAR)
	assert_eq(a.quadro(0.05), quadro)


## Uma unidade da lista, já andando (o `andar` é o laço).
func _andando(id: int) -> AnimacaoDaUnidade:
	var a := AnimacaoDaUnidade.new(id, arte, 0.0, Vector2.ZERO, 0, 100.0)
	a.observar(0.001, Vector2(0, -0.1), Vector2.ZERO, 0, 100.0)
	return a


func test_unidades_diferentes_comecam_o_laco_em_quadros_diferentes() -> void:
	var quadros: Array[int] = []
	for id in [1, 2, 3]:
		quadros.append(_andando(id).quadro(0.0))
	assert_ne(quadros[0], quadros[1])
	assert_ne(quadros[1], quadros[2])


## Cada unidade troca de quadro num instante seu: com dez em laço, nunca trocam muitas no mesmo quadro
## da tela (o custo de regravar a região fica espalhado).
func test_unidades_em_laco_trocam_de_quadro_em_instantes_diferentes() -> void:
	var lista: Array[AnimacaoDaUnidade] = []
	for id in range(1, 11):
		lista.append(_andando(id))
	var antes: Array[int] = []
	for a in lista:
		antes.append(a.quadro(0.0))
	var mais_de_uma_vez := 0
	for passo in range(1, 1001):
		var agora := passo * 0.001
		var trocaram := 0
		for i in lista.size():
			var quadro := lista[i].quadro(agora)
			if quadro != antes[i]:
				trocaram += 1
				antes[i] = quadro
		if trocaram > 1:
			mais_de_uma_vez += 1
	assert_eq(mais_de_uma_vez, 0, "instantes de 1 ms em que mais de uma unidade trocou de quadro")


func test_sem_arte_o_quadro_e_sempre_o_zero() -> void:
	var a := AnimacaoDaUnidade.new(3, null, 0.0, Vector2.ZERO, 0, 100.0)
	a.observar(0.5, Vector2(1, 0), Vector2.ZERO, 0, 100.0)
	assert_eq(a.quadro(0.5), 0)
	a.morrer(0.6)
	assert_true(a.acabou(0.6 + AnimacaoDaUnidade.TEMPO_DO_CORPO))


func test_tempo_de_jogo_para_na_pausa_e_dobra_em_2x() -> void:
	# Quem roda os passos é a partida; aqui eles são contados à mão.
	var relogio := Relogio.new()
	for _i in relogio.consumir(0.13):
		relogio.contar_passo()
	assert_almost_eq(AnimacaoDaUnidade.tempo_de_jogo(relogio), 0.13, 0.0001, "passos rodados mais a sobra")
	relogio.pausar_tatica()
	relogio.consumir(0.5)
	assert_almost_eq(AnimacaoDaUnidade.tempo_de_jogo(relogio), 0.13, 0.0001, "pausa tática")
	relogio.retomar()
	relogio.pausar_menu()
	relogio.consumir(0.5)
	assert_almost_eq(AnimacaoDaUnidade.tempo_de_jogo(relogio), 0.13, 0.0001, "pausa do menu")
	relogio.retomar()
	relogio.definir_velocidade(2)
	for _i in relogio.consumir(0.1):
		relogio.contar_passo()
	assert_almost_eq(AnimacaoDaUnidade.tempo_de_jogo(relogio), 0.33, 0.0001, "2x: 0,1 s valem 0,2 s de jogo")
