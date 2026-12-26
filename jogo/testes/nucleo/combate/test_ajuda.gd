extends GutTest
# Ajuda (GDD §11.3; desde 14/12/2026, #264, distribuída entre os bloqueados): depois dos bloqueios do passo, cada
# unidade corpo a corpo livre de tropa parada no ponto que tem ao alcance um inimigo já bloqueado
# passa a bater nele sem virar a bloqueadora. O inimigo bloqueado bate só no bloqueador.
#
# Contas usadas abaixo. Rota 0 reta de (0,-25) a (0,-5); inimigo e infantaria de teste: 100 de
# vida, ataque 10, intervalo 1 s (20 passos), raio 3, 0,05 u por passo. Tropa parada em rota 0,
# s = 10, ponto (0,-15). Com 3 infantarias os lugares ficam em (1,-15), (0,-15) e (-1,-15) (o
# "lado" da rota 0 é (-1,0)). O inimigo nasce em s = 0 antes da chamada 1 e chega a s = 7, ponto
# (0,-18), na chamada 141: é bloqueado pela do meio, a 3 u (as outras estão a √10).
# - A bloqueadora anda 3 − 1 = 2 u até o contato: 40 passos (chamadas 141 a 180), contato na 180.
# - As ajudantes andam √10 − 1 ≈ 2,162 u: 44 passos (43 × 0,05 = 2,15 não basta), contato na 184.
# - Golpes de 10: bloqueadora na 180, 200, 220, 240; cada ajudante na 184, 204, 224. A vida do
#   inimigo: 90 (180), 70 (184), 60 (200), 40 (204), 30 (220), 10 (224), 0 (240): morre na 240,
#   pelo golpe da bloqueadora. No um contra um morreria no 10º golpe, na 180 + 9 × 20 = 360.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const TropaNoPonto := preload("res://testes/apoio/tropa_no_ponto.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")

const BLOQUEIO := 141
const CONTATO_DA_BLOQUEADORA := 180
const CONTATO_DAS_AJUDANTES := 184
const MORTE := 240

var partida: Partida


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())


func _tres_infantarias() -> Tropa:
	return Fabrica.tropa_parada_na_rota_0(partida, 10.0, [Fabrica.infantaria(), Fabrica.infantaria(), Fabrica.infantaria()])


func _inimigo() -> Inimigo:
	return partida.criar_inimigo(Fabrica.inimigo(), 0)


func _ate_a_chamada(chamada: int) -> void:
	Ajuda.rodar(partida, chamada - partida.relogio.passo)


func test_uma_bloqueia_e_as_outras_duas_ajudam() -> void:
	var tropa := _tres_infantarias()
	var inimigo := _inimigo()
	_ate_a_chamada(BLOQUEIO - 1)
	for unidade in tropa.unidades:
		assert_eq(unidade.alvo, 0, "ninguém tem alvo antes do bloqueio")
	_ate_a_chamada(BLOQUEIO)
	var meio := tropa.unidades[1]
	assert_eq(inimigo.bloqueador, meio.id, "a do meio, a 3 u, bloqueia")
	for unidade in tropa.unidades:
		assert_eq(unidade.alvo, inimigo.id, "a unidade %d tem o inimigo como alvo" % unidade.id)


func test_as_tres_em_contato_tiram_30_por_segundo_e_ele_morre_mais_cedo() -> void:
	_tres_infantarias()
	var inimigo := _inimigo()
	_ate_a_chamada(CONTATO_DA_BLOQUEADORA)
	assert_eq(inimigo.vida, 90.0, "só a bloqueadora em contato")
	_ate_a_chamada(CONTATO_DAS_AJUDANTES - 1)
	assert_eq(inimigo.vida, 90.0)
	_ate_a_chamada(CONTATO_DAS_AJUDANTES)
	assert_eq(inimigo.vida, 70.0, "as duas ajudantes encostam e batem juntas")
	_ate_a_chamada(CONTATO_DAS_AJUDANTES + 20)
	# Num segundo com as três em contato (184 a 204): 200 e 204, três golpes de 10.
	assert_eq(inimigo.vida, 40.0)
	_ate_a_chamada(MORTE - 1)
	assert_eq(inimigo.vida, 10.0)
	assert_true(partida.inimigos.has(inimigo))
	_ate_a_chamada(MORTE)
	assert_false(partida.inimigos.has(inimigo), "morre na 240, não na 360 do um contra um")


func test_so_a_bloqueadora_perde_vida() -> void:
	var tropa := _tres_infantarias()
	_inimigo()
	_ate_a_chamada(MORTE)
	# O inimigo bate na bloqueadora na 180, 200, 220 e 240 (no mesmo passo em que morre).
	assert_eq(tropa.unidades[1].vida, 60.0)
	assert_eq(tropa.unidades[0].vida, 100.0)
	assert_eq(tropa.unidades[2].vida, 100.0)


func test_o_abate_conta_uma_vez_e_o_dano_so_o_que_saiu_da_vida() -> void:
	_tres_infantarias()
	_inimigo()
	_ate_a_chamada(MORTE)
	assert_eq(partida.registro.abates, 1)
	assert_eq(partida.registro.abates_por_fonte, [1, 0, 0, 0] as Array[int])
	assert_eq(partida.registro.dano_por_fonte, [100.0, 0.0, 0.0, 0.0] as Array[float])


func test_morto_o_inimigo_as_tres_voltam_aos_lugares() -> void:
	var tropa := _tres_infantarias()
	_inimigo()
	_ate_a_chamada(MORTE)
	for unidade in tropa.unidades:
		assert_eq(unidade.alvo, 0)
	# A bloqueadora volta 2 u (40 passos, chamadas 241 a 280); as ajudantes, √10 − 1 (44 passos,
	# 241 a 284).
	_ate_a_chamada(MORTE + 44)
	Ajuda.assert_pontos(self, PackedVector2Array([tropa.unidades[0].pos, tropa.unidades[1].pos, tropa.unidades[2].pos]), [Vector2(1, -15), Vector2(0, -15), Vector2(-1, -15)])


## Mudou em 14/12/2026, pedido do John (#264, combate distribuído): as que sobram ajudam o bloqueado com
## menos atacantes (empate, o mais avançado); antes, as duas iam no mais avançado.
func test_dois_inimigos_e_quatro_infantarias_as_que_sobram_se_dividem() -> void:
	var quatro := Fabrica.lista([Fabrica.infantaria(), Fabrica.infantaria(), Fabrica.infantaria(), Fabrica.infantaria()])
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, quatro)
	var atras := _inimigo()
	var na_frente := _inimigo()
	atras.s = 7.5
	na_frente.s = 8.0
	# Lugares em x = 1,5, 0,5, −0,5 e −1,5 (y = −15). O da frente, em (0,-17), escolhe primeiro:
	# x = ±0,5 empatam a √4,25, fica a de menor id (x = 0,5). O de trás, em (0,-17,5), fica com a
	# mais próxima das que sobram: x = −0,5, a √6,5 (as das pontas estão a √8,5).
	Ajuda.rodar(partida, 1)
	assert_eq(na_frente.bloqueador, tropa.unidades[1].id)
	assert_eq(atras.bloqueador, tropa.unidades[2].id)
	assert_eq(tropa.unidades[0].alvo, na_frente.id, "a primeira que sobra: empate, o mais avançado")
	assert_eq(tropa.unidades[3].alvo, atras.id, "a segunda: o que tem menos atacantes")


func test_arqueiros_nao_viram_ajudantes() -> void:
	var mista := Fabrica.lista([Fabrica.infantaria(), Fabrica.infantaria(), Fabrica.arqueiro(), Fabrica.arqueiro()])
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, mista)
	var inimigo := _inimigo()
	inimigo.s = 8.0
	Ajuda.rodar(partida, 1)
	# Mudou em 12/12/2026, pedido do John (#264): no bloco as infantarias ficam na frente, em
	# (±0,5;-15), e os arqueiros atrás. As duas empatam na distância e bloqueia a de menor id, a
	# primeira; a outra ajuda. Antes, os quatro lado a lado: as infantarias em x = 1,5 e 0,5, e
	# bloqueava a de x = 0,5, a segunda.
	assert_eq(inimigo.bloqueador, tropa.unidades[0].id)
	assert_eq(tropa.unidades[1].alvo, inimigo.id)
	assert_eq(tropa.unidades[2].alvo, 0, "arqueiro não ajuda corpo a corpo")
	assert_eq(tropa.unidades[3].alvo, 0, "arqueiro não ajuda corpo a corpo")


func test_tropa_andando_nao_ajuda_e_passa_pelo_bloqueado() -> void:
	# Mudou no #157 (decisões #142 e #145: andando, a tropa não para por inimigo nenhum): a tropa em
	# marcha não ajuda (test_tropa_em_marcha.gd). Antes, desde a N9c, ela parava para ajudar na 301.
	# A tropa parada, de 1 infantaria em s = 10, bloqueia o inimigo na 141, em s = 7, e bate na 180,
	# 200, …, 360: no um contra um ele morre na 360. A comprada vai do portão até s = 5, (0,-20): 5 u
	# da travessia e 20 de rota, 400 chamadas; ela passa pelo bloqueado perto da 360 sem ajudar e
	# chega na 400, quando ele já morreu.
	var parada := Fabrica.tropa_parada_na_rota_0(partida, 10.0, [Fabrica.infantaria()])
	assert_eq(TropaNoPonto.comprar_e_mandar(partida, Fabrica.duas_infantarias(), Vector2(0, -20)), Recusa.NENHUMA)
	var andando := partida.tropas.em_campo[1]
	var inimigo := _inimigo()
	_ate_a_chamada(BLOQUEIO)
	assert_eq(inimigo.bloqueador, parada.unidades[0].id)
	for n in range(BLOQUEIO + 1, 400):
		_ate_a_chamada(n)
		for unidade in andando.unidades:
			assert_eq(unidade.alvo, 0, "chamada %d: andando, não ajuda" % n)
		assert_eq(partida.inimigos.has(inimigo), n < 360, "morre na 360, só com a parada (chamada %d)" % n)
		assert_false(partida.tropas.esta_no_ponto(andando), "chamada %d" % n)
	_ate_a_chamada(400)
	assert_true(partida.tropas.esta_no_ponto(andando), "chega na 400")


## Desde 21/12/2026, pedido do John (combate distribuído para acabar logo com o inimigo): a unidade
## corpo a corpo livre ajuda contra o bloqueado a até `FichaFase.alcance_da_ajuda` (8 u) a pé, não só
## no raio dela (3 u). Uma tropa de uma infantaria em s = 2 bloqueia o inimigo que nasce em s = 0;
## a outra tropa, parada em s = 7 (7 u dele, além do raio), vai ajudar.
func test_a_livre_ajuda_o_bloqueado_a_ate_8_u() -> void:
	var bloqueadora := Fabrica.tropa_parada_na_rota_0(partida, 2.0, [Fabrica.infantaria()])
	var ajudante := Fabrica.tropa_parada_na_rota_0(partida, 7.0, [Fabrica.infantaria()])
	var inimigo := _inimigo()
	Ajuda.rodar(partida, 1)
	assert_eq(inimigo.bloqueador, bloqueadora.unidades[0].id)
	assert_eq(ajudante.unidades[0].alvo, inimigo.id, "a 7 u, dentro do alcance da ajuda")


func test_alem_de_8_u_nao_ajuda() -> void:
	var bloqueadora := Fabrica.tropa_parada_na_rota_0(partida, 2.0, [Fabrica.infantaria()])
	var longe := Fabrica.tropa_parada_na_rota_0(partida, 11.0, [Fabrica.infantaria()])
	var inimigo := _inimigo()
	Ajuda.rodar(partida, 1)
	assert_eq(inimigo.bloqueador, bloqueadora.unidades[0].id)
	assert_eq(longe.unidades[0].alvo, 0, "a 11 u, além do alcance da ajuda")


## Desde 21/12/2026, pedido do John ("se alguma tropa está sendo atacada, por qualquer combatente inimigo,
## toda a tropa deve se movimentar para defender"): o inimigo que ataca uma unidade da tropa sem estar
## bloqueado (ela é a presa dele e já luta com outro) é bloqueado por uma livre de corpo a corpo da mesma
## tropa a até `FichaFase.alcance_da_ajuda` (8 u), não só no raio dela (3 u). Cena: 3 infantarias em s = 10,
## lugares (1,-15), (0,-15) e (-1,-15); o da frente, em s = 8, é bloqueado pela do meio; o outro, fora do
## caminho em (6,-15), tem a do meio de presa: a 5 u da de x = 1, a mais perto, que o bloqueia.
func _atacada_por_quem_esta_longe(presa_da_tropa: bool) -> Array:
	var tropa := _tres_infantarias()
	var da_frente := _inimigo()
	da_frente.s = 8.0
	Ajuda.rodar(partida, 1)
	assert_eq(da_frente.bloqueador, tropa.unidades[1].id, "a do meio bloqueia o da frente")
	var de_lado := _inimigo()
	de_lado.s = 10.0
	de_lado.fora_da_rota = true
	de_lado.pos = Vector2(6, -15)
	de_lado.presa = tropa.unidades[1].id if presa_da_tropa else 0
	Ajuda.rodar(partida, 1)
	return [tropa, de_lado]


func test_quem_ataca_a_tropa_sem_bloqueio_e_bloqueado_por_uma_livre_a_ate_8_u() -> void:
	var cena := _atacada_por_quem_esta_longe(true)
	var tropa: Tropa = cena[0]
	var de_lado: Inimigo = cena[1]
	assert_eq(de_lado.bloqueador, tropa.unidades[0].id, "a livre mais perto, a 5 u, o bloqueia")


func test_quem_nao_ataca_a_tropa_fora_do_raio_nao_e_bloqueado() -> void:
	var cena := _atacada_por_quem_esta_longe(false)
	var de_lado: Inimigo = cena[1]
	assert_eq(de_lado.bloqueador, 0, "sem atacar ninguém da tropa, a 5 u, fora do raio de 3")
