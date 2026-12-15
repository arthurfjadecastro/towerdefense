extends GutTest
# Golpes, mortes, recompensa e retorno (GDD §11.2, §11.5, §11.6, §11.7 e §4.4).
#
# Contas usadas abaixo (as mesmas de test_bloqueio.gd). Tropa de 2 infantarias parada em rota
# 0, s = 10, unidades em (0,5;-15) e (−0,5;-15). Inimigo nasce em s = 0 antes da chamada 1 e é
# bloqueado na 141, em s = 7, ponto (0,-18), pela 1ª unidade (empate de distância: menor id).
# Ela anda √9,25 − 1 ≈ 2,041 u até o contato: 41 passos de 0,05, nas chamadas 141 a 181. No
# contato (181) os dois têm espera 0 e batem. Intervalo de 1 s = 20 passos, e a espera diminui
# no começo de cada troca de golpes: os golpes seguintes saem nas chamadas 201, 221, 241…
# Desde a N9a a 2ª unidade ajuda: tem o inimigo como alvo desde a 141, está à mesma distância
# dele, encosta na 181 e bate junto, a cada 20 passos; o inimigo continua batendo só na 1ª.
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
	# Mudou na N9a: a bloqueadora e a ajudante batem no contato.
	assert_eq(inimigo.vida, 80.0)


func test_no_contato_os_dois_batem_e_depois_a_cada_20_passos() -> void:
	var tropa := _tropa()
	var unidade := tropa.unidades[0]
	var inimigo := _inimigo()
	# Mudou na N9a: o inimigo leva dois golpes de 10 por vez (bloqueadora e ajudante).
	_ate_a_chamada(CONTATO)
	assert_eq(inimigo.vida, 80.0)
	assert_eq(unidade.vida, 90.0)
	for n in 19:
		partida.avancar_passo()
		assert_eq(inimigo.vida, 80.0, "inimigo na chamada %d" % (CONTATO + 1 + n))
		assert_eq(unidade.vida, 90.0, "unidade na chamada %d" % (CONTATO + 1 + n))
	_rodar_guardando_os_ultimos_eventos(1)
	assert_eq(inimigo.vida, 60.0, "chamada 201")
	assert_eq(unidade.vida, 80.0, "chamada 201")
	assert_eq(tropa.unidades[1].vida, 100.0, "a ajudante não apanha: o inimigo bate só no bloqueador")


func test_ataque_25_das_duas_mata_no_segundo_golpe_20_passos_depois_do_primeiro() -> void:
	var tropa := _tropa(25.0)
	var unidade := tropa.unidades[0]
	var inimigo := _inimigo()
	# Mudou na N9a (antes: 4 golpes de uma só, morte na 241). Bloqueadora e ajudante batem 25 cada
	# uma nas chamadas 181 e 201: 100 − 2 × 50 = 0 na 201.
	_ate_a_chamada(CONTATO + 19)
	assert_eq(inimigo.vida, 50.0)
	assert_true(partida.inimigos.has(inimigo))
	_rodar_guardando_os_ultimos_eventos(1)
	assert_false(partida.inimigos.has(inimigo), "morre na chamada 201")
	assert_eq(Ajuda.eventos_do_tipo(eventos, Evento.Tipo.INIMIGO_MORREU).size(), 1)
	# Levou 2 golpes de 10, o último no mesmo passo em que matou.
	assert_eq(unidade.vida, 80.0)
	assert_eq(partida.economia.comida, 1015)
	assert_eq(partida.economia.ouro, 1008)
	assert_eq(partida.registro.abates, 1)
	assert_eq(partida.registro.abates_por_fonte, [1, 0, 0, 0] as Array[int])
	assert_eq(partida.registro.dano_por_fonte, [100.0, 0.0, 0.0, 0.0] as Array[float])


func test_dano_por_fonte_conta_so_o_que_foi_descontado() -> void:
	_tropa(30.0)
	var inimigo := _inimigo()
	# Mudou na N9a: dois golpes de 30 na 181 (sobram 40) e mais dois na 201, que só têm 40 para
	# tirar: o registro conta 100, não 120.
	_ate_a_chamada(CONTATO + 20)
	assert_false(partida.inimigos.has(inimigo))
	assert_eq(partida.registro.dano_por_fonte, [100.0, 0.0, 0.0, 0.0] as Array[float])


func test_duelo_igual_os_dois_morrem_no_mesmo_passo() -> void:
	var tropa := _tropa()
	var unidade := tropa.unidades[0]
	# Mudou na N9a: com a ajudante o inimigo leva 20 por vez; com ataque 20 ele tira 20 da
	# bloqueadora. Os dois zeram no 5º golpe, na chamada 181 + 4 × 20 = 261.
	var inimigo := _inimigo(100.0, 20.0)
	_ate_a_chamada(CONTATO + 4 * 20 - 1)
	assert_eq(inimigo.vida, 20.0)
	assert_eq(unidade.vida, 20.0)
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
	# Mudou na N9a: com a ajudante o primeiro morre na 201, não na 241 (veja o teste do ataque 25).
	_ate_a_chamada(CONTATO + 20)
	assert_false(partida.inimigos.has(primeiro))
	assert_eq(unidade.alvo, 0)
	# Do contato até o lugar (0,5;-15): √9,25 − 1 ≈ 2,041 u, 41 passos (chamadas 202 a 242).
	_ate_a_chamada(241)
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
	# Infantaria de ataque 25 e um arqueiro, que não bloqueia: só a infantaria segura alguém. Mudou
	# na N9b: o arqueiro passou a atirar, e o teste é só da espera da infantaria; ele fica sem atirar
	# (a_distancia falso) para não mudar a vida dos inimigos.
	var quieto := Fabrica.arqueiro()
	quieto.a_distancia = false
	# Mudou em 12/12/2026, pedido do John (#264): no bloco o arqueiro vai para a fileira de trás; este,
	# que só faz volume, fica na linha da infantaria para os dois seguirem lado a lado, como antes.
	quieto.linha = FichaUnidade.Linha.INFANTARIA
	var unidades: Array[FichaUnidade] = [_infantaria(25.0), quieto]
	var tropa := Fabrica.tropa_parada(partida, unidades, Posicao.na_rota(0, 10.0))
	var infantaria := tropa.unidades[0]
	var primeiro := _inimigo()
	_rodar_guardando_os_ultimos_eventos(60)
	# Mudou na N9a: o segundo é um arqueiro inimigo, para quem a regra do excedente (decisão #64)
	# não vale; um corpo a corpo pararia para atacar a infantaria ocupada, e o teste é da espera.
	# Mudou na N9b: o arqueiro inimigo para para atirar em quem está no raio dele; com raio 0 ele não
	# para por ninguém e passa, como antes.
	var ficha_do_segundo := Fabrica.inimigo()
	ficha_do_segundo.a_distancia = true
	ficha_do_segundo.raio = 0.0
	var segundo := partida.criar_inimigo(ficha_do_segundo, 0)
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


func test_unidade_morta_passa_o_bloqueio_para_a_ajudante_no_mesmo_passo() -> void:
	var tropa := _tropa()
	var primeira := tropa.unidades[0]
	var segunda := tropa.unidades[1]
	var inimigo := _inimigo(100.0, 100.0)
	_ate_a_chamada(CONTATO)
	assert_false(tropa.unidades.has(primeira), "morre no 1º golpe, na 181")
	# Mudou na N9a: a segunda, ajudante, herda o bloqueio no mesmo passo (antes, o inimigo ficava
	# livre na 181 e era bloqueado de novo na 182).
	assert_eq(inimigo.bloqueador, segunda.id, "chamada 181")
	assert_eq(segunda.alvo, inimigo.id)
	var s_parado := inimigo.s
	_rodar_guardando_os_ultimos_eventos(1)
	assert_eq(inimigo.bloqueador, segunda.id, "chamada 182")
	assert_eq(inimigo.s, s_parado)


## Inimigo forte (ataque 100, vida 1000) contra a tropa de 2 infantarias. A 1ª morre no contato
## (181). Mudou na N9a: a 2ª, ajudante, já encostou na 181 (mesma distância) e bateu junto; ela
## herda o bloqueio na própria 181, já em contato, e o inimigo a mata no golpe seguinte, na 201,
## quando ela bate pela 2ª vez. O inimigo leva 3 golpes de 10: 970.
func _tropa_eliminada() -> Array:
	var tropa := _tropa()
	var inimigo := _inimigo(1000.0, 100.0)
	_ate_a_chamada(200)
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
	assert_eq(inimigo.vida, 970.0)
	var s_parado := inimigo.s
	_rodar_guardando_os_ultimos_eventos(1)
	assert_gt(inimigo.s, s_parado, "volta a andar na 202")
	# Mudou na N12 (#83): de s = 7 faltam 13 u de rota e 5 u de travessia até o portão: 18 u,
	# 360 passos; na N9a, nas chamadas 202 a 561.
	_ate_a_chamada(560)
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
	# Golpes do inimigo nas chamadas 181 + 20 j até a 2141: j = 0…98, 99 golpes de 1. Mudou na
	# N9a: nos mesmos passos ele leva dois golpes de 10 (bloqueadora e ajudante).
	assert_eq(tropa.unidades[0].vida, 1.0)
	assert_eq(inimigo.vida, 10000.0 - 99 * 20.0)


func test_defesa_entra_na_conta() -> void:
	_tropa()
	var inimigo := _inimigo(100.0, 10.0, 100.0)
	_ate_a_chamada(CONTATO)
	# 10 × 100 ÷ (100 + 100) = 5, de cada uma das duas (a ajudante desde a N9a).
	assert_eq(inimigo.vida, 90.0)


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
