extends GutTest
# Combate distribuído (#264, pedido do John em 14/12/2026: "durante a batalha não acontece uma
# distribuição de combate, todos vão no mesmo inimigo"; desenho confirmado por ele, opção 1). Muda o
# GDD §11.3, que dizia "concentrar vários no mesmo alvo":
# - Ajuda corpo a corpo: a unidade livre ajuda o inimigo bloqueado ao alcance com menos atacantes
#   (bloqueador e ajudantes); empate, o mais avançado.
# - Arqueiros do jogador: cada um mira o inimigo ao alcance com menos flechas já miradas no passo;
#   empate, o mais avançado.
# - Inimigos sem bloqueador: a presa é a unidade ao alcance com menos inimigos em cima (bloqueado por
#   ela ou com ela de presa); empate, a mais perto (e o menor id).
# Fica igual: um bloqueador por inimigo, o mais avançado bloqueado primeiro, a torre no mais avançado
# e o arqueiro que bloqueia mirando quem ele segura.
#
# Cenário: a fase de teste, rota 0 reta de (0,-25) a (0,-5); tropa parada em rota 0, s = 10, ponto
# (0,-15). Inimigos parados (velocidade 0) e com vida 1000, para a decisão do primeiro passo valer.

const Fabrica := preload("res://testes/apoio/fabrica.gd")
const Ajuda := preload("res://testes/apoio/ajuda.gd")

var partida: Partida


func before_each() -> void:
	partida = Partida.new(Fabrica.fase_de_teste())


func _parado(s: float) -> Inimigo:
	var ficha := Fabrica.inimigo(0.0)
	ficha.vida = 1000.0
	var inimigo := partida.criar_inimigo(ficha, 0)
	inimigo.s = s
	return inimigo


func _arqueiro() -> FichaUnidade:
	var ficha := Fabrica.arqueiro()
	ficha.raio = 7.0
	return ficha


func _atacantes(tropa: Tropa, inimigo: Inimigo) -> int:
	var total := 0
	for unidade in tropa.unidades:
		if unidade.alvo == inimigo.id:
			total += 1
	return total


## Quatro infantarias e dois inimigos: cada inimigo com um bloqueador, e as duas que sobram vão uma
## para cada (antes, as duas iam no mais avançado).
func test_as_ajudantes_se_dividem_entre_os_bloqueados() -> void:
	var quatro := Fabrica.lista([Fabrica.infantaria(), Fabrica.infantaria(), Fabrica.infantaria(), Fabrica.infantaria()])
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, quatro)
	var atras := _parado(7.5)
	var na_frente := _parado(8.0)
	Ajuda.rodar(partida, 1)
	assert_ne(na_frente.bloqueador, 0, "o da frente está bloqueado")
	assert_ne(atras.bloqueador, 0, "o de trás está bloqueado")
	assert_eq(_atacantes(tropa, na_frente), 2, "o da frente: bloqueadora e uma ajudante")
	assert_eq(_atacantes(tropa, atras), 2, "o de trás: bloqueadora e uma ajudante")


## Seis infantarias e dois inimigos: três em cada.
func test_seis_contra_dois_ficam_tres_em_cada() -> void:
	var seis: Array = []
	for _i in 6:
		seis.append(Fabrica.infantaria())
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, Fabrica.lista(seis))
	var atras := _parado(7.5)
	var na_frente := _parado(8.0)
	Ajuda.rodar(partida, 1)
	assert_eq(_atacantes(tropa, na_frente), 3)
	assert_eq(_atacantes(tropa, atras), 3)


## Dois arqueiros e dois inimigos ao alcance: a primeira flecha vai no mais avançado (B) e a segunda
## no outro (A), que tem menos flechas miradas (antes, as duas iam em B).
func test_os_arqueiros_dividem_as_flechas() -> void:
	Fabrica.tropa_parada_na_rota_0(partida, 10.0, [_arqueiro(), _arqueiro()])
	var a := _parado(5.0)
	var b := _parado(6.0)
	Ajuda.rodar(partida, 1)
	var alvos: Array[int] = []
	for projetil in partida.projeteis.em_voo:
		alvos.append(projetil.alvo)
	alvos.sort()
	var esperado: Array[int] = [a.id, b.id]
	esperado.sort()
	assert_eq(alvos, esperado, "uma flecha em cada")


## Com um inimigo só ao alcance, os dois arqueiros atiram nele.
func test_com_um_inimigo_so_os_arqueiros_atiram_todos_nele() -> void:
	Fabrica.tropa_parada_na_rota_0(partida, 10.0, [_arqueiro(), _arqueiro()])
	var a := _parado(5.0)
	Ajuda.rodar(partida, 1)
	assert_eq(partida.projeteis.em_voo.size(), 2)
	for projetil in partida.projeteis.em_voo:
		assert_eq(projetil.alvo, a.id)


## Dois inimigos sem bloqueador chegam a dois arqueiros (que não bloqueiam): o mais avançado fica com
## o arqueiro mais perto (empate, o de menor id) e o outro, com o arqueiro que ninguém ataca (antes,
## os dois iam no mesmo).
func test_os_inimigos_sem_bloqueador_dividem_as_presas() -> void:
	var tropa := Fabrica.tropa_parada_na_rota_0(partida, 10.0, [_arqueiro(), _arqueiro()])
	var primeiro := _parado(7.5)
	var segundo := _parado(7.4)
	Ajuda.rodar(partida, 1)
	assert_eq(primeiro.bloqueador, 0)
	assert_eq(segundo.bloqueador, 0)
	assert_ne(primeiro.presa, 0, "o primeiro tem presa")
	assert_ne(segundo.presa, 0, "o segundo tem presa")
	assert_ne(primeiro.presa, segundo.presa, "cada um numa unidade")
	assert_true(primeiro.presa in [tropa.unidades[0].id, tropa.unidades[1].id])
	assert_true(segundo.presa in [tropa.unidades[0].id, tropa.unidades[1].id])
