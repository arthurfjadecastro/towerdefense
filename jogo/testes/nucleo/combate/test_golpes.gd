extends GutTest
# Golpes, mortes, recompensa e retorno (GDD §11.2, §11.5, §11.6, §11.7 e §4.4).
#
# Contas usadas abaixo (as mesmas de test_bloqueio.gd). Tropa de 2 infantarias parada em rota
# 0, s = 10, unidades em (0,5;-15) e (−0,5;-15). Inimigo nasce em s = 0 antes da chamada 1 e é
# bloqueado na 141, em s = 7, ponto (0,-18), pela 1ª unidade (empate de distância: menor id).
# Ela anda √9,25 − 1 ≈ 2,041 u até o contato: 41 passos de 0,05, nas chamadas 141 a 181. No
# contato (181) os dois têm espera 0 e batem. Intervalo de 1 s = 20 passos, e a espera diminui
# no começo de cada troca de golpes: os golpes seguintes saem nas chamadas 201, 221, 241…
# Fase de teste sem ondas: não há renda, então a Comida e o Ouro só mudam por abate e retorno.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")

const CONTATO := 181

var partida: Partida
## Os eventos da última chamada de `_rodar`.
var eventos: Array[Evento] = []


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())
	eventos = []


func _infantaria(ataque: float = 10.0) -> FichaUnidade:
	var ficha := Fabrica.infantaria()
	ficha.ataque = ataque
	return ficha


func _tropa(ataque: float = 10.0) -> Tropa:
	var unidades: Array[FichaUnidade] = [_infantaria(ataque), _infantaria(ataque)]
	return Fabrica.tropa_parada(partida, unidades, Posicao.na_rota(0, 10.0))


func _inimigo(vida: float = 100.0, ataque: float = 10.0, defesa: float = 0.0) -> Inimigo:
	var ficha := Fabrica.inimigo()
	ficha.vida = vida
	ficha.ataque = ataque
	ficha.defesa = defesa
	return partida.criar_inimigo(ficha, 0)


## Roda `passos` chamadas; `eventos` fica com os eventos da última.
func _rodar_guardando_os_ultimos_eventos(passos: int) -> void:
	for _i in passos:
		partida.avancar_passo()
		eventos = partida.recolher_eventos()


func _ate_a_chamada(chamada: int) -> void:
	_rodar_guardando_os_ultimos_eventos(chamada - partida.relogio.passo)


func test_ninguem_perde_vida_antes_do_contato() -> void:
	var tropa := _tropa()
	var inimigo := _inimigo()
	for n in CONTATO - 1:
		partida.avancar_passo()
		assert_eq(inimigo.vida, 100.0, "inimigo na chamada %d" % (n + 1))
		assert_eq(tropa.unidades[0].vida, 100.0, "unidade na chamada %d" % (n + 1))
	_rodar_guardando_os_ultimos_eventos(1)
	assert_eq(inimigo.vida, 90.0)


func test_no_contato_os_dois_batem_e_depois_a_cada_20_passos() -> void:
	var tropa := _tropa()
	var unidade := tropa.unidades[0]
	var inimigo := _inimigo()
	_ate_a_chamada(CONTATO)
	assert_eq(inimigo.vida, 90.0)
	assert_eq(unidade.vida, 90.0)
	for n in 19:
		partida.avancar_passo()
		assert_eq(inimigo.vida, 90.0, "inimigo na chamada %d" % (CONTATO + 1 + n))
		assert_eq(unidade.vida, 90.0, "unidade na chamada %d" % (CONTATO + 1 + n))
	_rodar_guardando_os_ultimos_eventos(1)
	assert_eq(inimigo.vida, 80.0, "chamada 201")
	assert_eq(unidade.vida, 80.0, "chamada 201")
	assert_eq(tropa.unidades[1].vida, 100.0, "a outra unidade não luta")


func test_ataque_25_mata_no_4o_golpe_60_passos_depois_do_primeiro() -> void:
	var tropa := _tropa(25.0)
	var unidade := tropa.unidades[0]
	var inimigo := _inimigo()
	# Golpes nas chamadas 181, 201, 221 e 241: 100 − 4 × 25 = 0 na 241.
	_ate_a_chamada(CONTATO + 59)
	assert_eq(inimigo.vida, 25.0)
	assert_true(partida.inimigos.has(inimigo))
	_rodar_guardando_os_ultimos_eventos(1)
	assert_false(partida.inimigos.has(inimigo), "morre na chamada 241")
	assert_eq(Ajuda.eventos_do_tipo(eventos, Evento.Tipo.INIMIGO_MORREU).size(), 1)
	# Levou 4 golpes de 10, o último no mesmo passo em que matou.
	assert_eq(unidade.vida, 60.0)
	assert_eq(partida.economia.comida, 1015)
	assert_eq(partida.economia.ouro, 1008)
	assert_eq(partida.registro.abates, 1)
	assert_eq(partida.registro.abates_por_fonte, [1, 0, 0, 0] as Array[int])
	assert_eq(partida.registro.dano_por_fonte, [100.0, 0.0, 0.0, 0.0] as Array[float])


func test_dano_por_fonte_conta_so_o_que_foi_descontado() -> void:
	_tropa(30.0)
	var inimigo := _inimigo()
	# 30 + 30 + 30 e o 4º golpe só tem 10 de vida para tirar.
	_ate_a_chamada(CONTATO + 60)
	assert_false(partida.inimigos.has(inimigo))
	assert_eq(partida.registro.dano_por_fonte, [100.0, 0.0, 0.0, 0.0] as Array[float])


func test_duelo_igual_os_dois_morrem_no_mesmo_passo() -> void:
	var tropa := _tropa()
	var unidade := tropa.unidades[0]
	var inimigo := _inimigo()
	# 10 golpes de 10 de cada lado: o 10º sai na chamada 181 + 9 × 20 = 361.
	_ate_a_chamada(CONTATO + 9 * 20 - 1)
	assert_eq(inimigo.vida, 10.0)
	assert_eq(unidade.vida, 10.0)
	_rodar_guardando_os_ultimos_eventos(1)
	assert_false(partida.inimigos.has(inimigo))
	assert_false(tropa.unidades.has(unidade))
	assert_eq(tropa.unidades.size(), 1)
	var mortes_de_unidade := Ajuda.eventos_do_tipo(eventos, Evento.Tipo.UNIDADE_MORREU)
	var mortes_de_inimigo := Ajuda.eventos_do_tipo(eventos, Evento.Tipo.INIMIGO_MORREU)
	assert_eq(mortes_de_unidade.size(), 1)
	assert_eq(mortes_de_inimigo.size(), 1)
	assert_eq(mortes_de_unidade[0].valor, unidade.id)
	assert_eq(mortes_de_unidade[0].passo, mortes_de_inimigo[0].passo)
	# Abate: 15 de Comida e 8 de Ouro. Retorno: parte_de(70, 0,15) = 11.
	assert_eq(partida.economia.comida, 1000 + 15 + 11)
	assert_eq(partida.economia.ouro, 1008)
	assert_eq(partida.registro.comida_por_abate, 15)
	assert_eq(partida.registro.comida_por_retorno, 11)


func test_morto_o_alvo_a_unidade_volta_ao_lugar_e_fica_livre() -> void:
	var tropa := _tropa(25.0)
	var unidade := tropa.unidades[0]
	var primeiro := _inimigo()
	_ate_a_chamada(CONTATO + 60)
	assert_false(partida.inimigos.has(primeiro))
	assert_eq(unidade.alvo, 0)
	# Do contato até o lugar (0,5;-15): √9,25 − 1 ≈ 2,041 u, 41 passos (chamadas 242 a 282).
	_ate_a_chamada(281)
	assert_ne(unidade.pos, Vector2(0.5, -15))
	_rodar_guardando_os_ultimos_eventos(1)
	assert_eq(unidade.pos, Vector2(0.5, -15))
	# Um segundo inimigo nasce agora e chega a s = 7 140 chamadas depois: as duas estão livres e
	# empatam, e fica a de menor id, a que acabou de lutar.
	var segundo := _inimigo()
	_rodar_guardando_os_ultimos_eventos(141)
	assert_eq(segundo.bloqueador, unidade.id)
	assert_eq(unidade.alvo, segundo.id)


func test_a_espera_nao_zera_na_troca_de_alvo() -> void:
	# Infantaria de ataque 25 e um arqueiro, que não bloqueia: só a infantaria segura alguém.
	var unidades: Array[FichaUnidade] = [_infantaria(25.0), Fabrica.arqueiro()]
	var tropa := Fabrica.tropa_parada(partida, unidades, Posicao.na_rota(0, 10.0))
	var infantaria := tropa.unidades[0]
	var primeiro := _inimigo()
	_rodar_guardando_os_ultimos_eventos(60)
	var segundo := _inimigo()
	# O segundo nasce antes da chamada 61 e passa livre pelo raio (a infantaria está ocupada).
	# O primeiro morre na 241, com o último golpe da infantaria. Na 242 o segundo está em
	# s = 0,05 × (242 − 61) = 9,05, ao alcance: é bloqueado.
	_ate_a_chamada(241)
	assert_false(partida.inimigos.has(primeiro))
	assert_eq(segundo.bloqueador, 0)
	assert_eq(infantaria.vida, 60.0)
	_rodar_guardando_os_ultimos_eventos(1)
	assert_eq(segundo.bloqueador, infantaria.id, "chamada 242")
	assert_almost_eq(segundo.s, 9.05, 0.0001)
	# A infantaria parou a 1 u de (0,-18), em (0,1644;-17,0136); até 1 u de (0,-15,95) faltam
	# ≈ 0,076 u: dois passos, contato na chamada 243.
	_rodar_guardando_os_ultimos_eventos(1)
	assert_almost_eq(infantaria.pos.distance_to(Ajuda.ponto_do(partida, segundo)), partida.fase.contato_corpo_a_corpo, 0.001, "contato na 243")
	# O segundo tinha espera 0 e bate no contato; a infantaria, não: a espera dela vem do golpe
	# da chamada 241 e só zera na 261.
	assert_eq(infantaria.vida, 50.0)
	assert_eq(segundo.vida, 100.0)
	for n in 17:
		partida.avancar_passo()
		assert_eq(segundo.vida, 100.0, "chamada %d" % (244 + n))
	_rodar_guardando_os_ultimos_eventos(1)
	assert_eq(segundo.vida, 75.0, "chamada 261")


func test_unidade_morta_solta_o_inimigo_e_a_outra_o_bloqueia() -> void:
	var tropa := _tropa()
	var primeira := tropa.unidades[0]
	var segunda := tropa.unidades[1]
	var inimigo := _inimigo(100.0, 100.0)
	_ate_a_chamada(CONTATO)
	assert_false(tropa.unidades.has(primeira), "morre no 1º golpe, na 181")
	assert_eq(inimigo.bloqueador, 0)
	var s_parado := inimigo.s
	_rodar_guardando_os_ultimos_eventos(1)
	assert_eq(inimigo.bloqueador, segunda.id, "chamada 182")
	assert_eq(segunda.alvo, inimigo.id)
	assert_eq(inimigo.s, s_parado)


## Inimigo forte (ataque 100, vida 1000) contra a tropa de 2 infantarias. A 1ª morre no contato
## (181). A 2ª bloqueia na 182, ainda em (−0,5;-15): √9,25 até o inimigo, contato 41 passos
## depois, na 222; o inimigo, com a espera zerada desde a 201, a mata ali mesmo.
func _tropa_eliminada() -> Array:
	var tropa := _tropa()
	var inimigo := _inimigo(1000.0, 100.0)
	_ate_a_chamada(221)
	assert_eq(tropa.unidades.size(), 1)
	assert_true(partida.tropas.em_campo.has(tropa))
	_rodar_guardando_os_ultimos_eventos(1)
	return [tropa, inimigo]


func test_tropa_eliminada_sai_de_campo_e_o_inimigo_volta_a_andar() -> void:
	var resultado := _tropa_eliminada()
	var tropa: Tropa = resultado[0]
	var inimigo: Inimigo = resultado[1]
	assert_true(tropa.unidades.is_empty())
	assert_false(partida.tropas.em_campo.has(tropa))
	var eliminadas := Ajuda.eventos_do_tipo(eventos, Evento.Tipo.TROPA_ELIMINADA)
	assert_eq(eliminadas.size(), 1)
	assert_eq(eliminadas[0].valor, tropa.id)
	assert_eq(Ajuda.eventos_do_tipo(eventos, Evento.Tipo.UNIDADE_MORREU).size(), 1)
	assert_eq(inimigo.bloqueador, 0)
	assert_eq(inimigo.vida, 980.0)
	var s_parado := inimigo.s
	_rodar_guardando_os_ultimos_eventos(1)
	assert_gt(inimigo.s, s_parado, "volta a andar na 223")
	# Mudou na N12 (#83): de s = 7 faltam 13 u de rota e 5 u de travessia até o portão: 18 u,
	# 360 passos, nas chamadas 223 a 582.
	_ate_a_chamada(581)
	assert_eq(partida.vidas, 20)
	_rodar_guardando_os_ultimos_eventos(1)
	assert_eq(partida.vidas, 19)
	var nova := _tropa()
	assert_eq(nova.vaga, 0, "a vaga da tropa eliminada ficou livre")


func test_retorno_e_registro_das_unidades_perdidas() -> void:
	_tropa_eliminada()
	assert_eq(partida.registro.comida_por_retorno, 22)
	assert_eq(partida.economia.comida, 1022)
	assert_eq(partida.registro.unidades_perdidas_por_linha, [2, 0, 0] as Array[int])
	assert_eq(partida.registro.unidades_perdidas_por_linha_do_inimigo, [2, 0, 0] as Array[int])


func test_inimigo_bloqueado_nunca_chega_ao_castelo() -> void:
	var tropa := _tropa()
	var inimigo := _inimigo(10000.0, 1.0)
	_ate_a_chamada(141)
	var s_parado := inimigo.s
	_rodar_guardando_os_ultimos_eventos(2000)
	assert_eq(partida.vidas, 20)
	assert_true(partida.inimigos.has(inimigo))
	assert_eq(inimigo.s, s_parado)
	# Golpes do inimigo nas chamadas 181 + 20 j até a 2141: j = 0…98, 99 golpes de 1.
	assert_eq(tropa.unidades[0].vida, 1.0)
	assert_eq(inimigo.vida, 10000.0 - 99 * 10.0)


func test_defesa_entra_na_conta() -> void:
	_tropa()
	var inimigo := _inimigo(100.0, 10.0, 100.0)
	_ate_a_chamada(CONTATO)
	# 10 × 100 ÷ (100 + 100) = 5.
	assert_eq(inimigo.vida, 95.0)


# A morte é contada num lugar só, a etapa de mortes, pela fonte do último dano recebido: assim
# vale para qualquer via que zere a vida (a torre e os arqueiros vêm depois).

func _soma(lista: Array[int]) -> int:
	var total := 0
	for n in lista:
		total += n
	return total


func test_golpe_guarda_a_fonte_do_ultimo_dano_nos_dois_lados() -> void:
	var tropa := _tropa()
	var inimigo := _inimigo()
	_ate_a_chamada(CONTATO - 1)
	assert_eq(inimigo.fonte_do_ultimo_dano, Fonte.Tipo.NENHUMA)
	assert_eq(tropa.unidades[0].linha_do_ultimo_dano, -1)
	_rodar_guardando_os_ultimos_eventos(1)
	assert_eq(inimigo.fonte_do_ultimo_dano, Fonte.Tipo.INFANTARIA)
	assert_eq(tropa.unidades[0].linha_do_ultimo_dano, FichaUnidade.Linha.INFANTARIA)
	assert_eq(tropa.unidades[1].linha_do_ultimo_dano, -1)


func test_inimigo_zerado_a_mao_sem_dano_conta_o_abate_sem_fonte() -> void:
	var tropa := _tropa()
	var inimigo := _inimigo()
	_ate_a_chamada(141)
	assert_eq(inimigo.bloqueador, tropa.unidades[0].id)
	inimigo.vida = 0.0
	_rodar_guardando_os_ultimos_eventos(1)
	assert_false(partida.inimigos.has(inimigo))
	assert_eq(partida.registro.abates, 1)
	assert_eq(_soma(partida.registro.abates_por_fonte), 0)
	assert_eq(tropa.unidades[0].alvo, 0)


func test_inimigo_ferido_e_zerado_por_outra_via_conta_para_a_fonte_do_ultimo_dano() -> void:
	_tropa()
	var inimigo := _inimigo()
	_ate_a_chamada(CONTATO)
	# Entre dois golpes da infantaria a vida é zerada por fora, como fará a torre.
	inimigo.vida = 0.0
	_rodar_guardando_os_ultimos_eventos(1)
	assert_false(partida.inimigos.has(inimigo))
	assert_eq(partida.registro.abates, 1)
	assert_eq(partida.registro.abates_por_fonte, [1, 0, 0, 0] as Array[int])


func test_abate_da_torre_conta_na_quarta_fonte() -> void:
	_tropa()
	var inimigo := _inimigo()
	_ate_a_chamada(CONTATO)
	inimigo.vida = 0.0
	inimigo.fonte_do_ultimo_dano = Fonte.Tipo.TORRE
	_rodar_guardando_os_ultimos_eventos(1)
	assert_eq(partida.registro.abates_por_fonte, [0, 0, 0, 1] as Array[int])


func test_unidade_zerada_a_mao_conta_a_perda_sem_linha_do_inimigo() -> void:
	var tropa := _tropa()
	var unidade := tropa.unidades[0]
	unidade.vida = 0.0
	_rodar_guardando_os_ultimos_eventos(1)
	assert_false(tropa.unidades.has(unidade))
	assert_eq(Ajuda.eventos_do_tipo(eventos, Evento.Tipo.UNIDADE_MORREU).size(), 1)
	assert_eq(partida.registro.comida_por_retorno, 11)
	assert_eq(partida.registro.unidades_perdidas_por_linha, [1, 0, 0] as Array[int])
	assert_eq(partida.registro.unidades_perdidas_por_linha_do_inimigo, [0, 0, 0] as Array[int])
