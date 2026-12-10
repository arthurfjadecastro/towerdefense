extends GutTest
# A economia da praia de Troia jogada (#208, pedido do John): sem renda por segundo, o saldo só muda
# com compra, abate, retorno e prêmio; antecipar paga só o extra sobre o que a onda rende em abates.
# Lê os `.tres` da fase, por isso mora em `testes/dados`.


func _praia() -> Partida:
	return Partida.new(Catalogo.fase(&"praia_de_troia"))


## Sem tropas nem torres não há abate: a partida inteira, da primeira onda até a derrota, com o saldo
## do começo em todo passo. Antes do #208 a renda somava 1 de cada por segundo depois da primeira onda.
func test_sem_abates_o_saldo_nao_muda_com_o_tempo() -> void:
	var p := _praia()
	assert_eq(p.economia.comida, 700)
	assert_eq(p.economia.ouro, 500)
	assert_eq(p.chamar_primeira_onda(), Recusa.NENHUMA)
	var mudou_no_passo := -1
	while p.em_curso() and p.relogio.passo < 20000:
		p.avancar_passo()
		if mudou_no_passo < 0 and (p.economia.comida != 700 or p.economia.ouro != 500):
			mudou_no_passo = p.relogio.passo
	assert_gt(p.relogio.passo, 600, "a partida passou de 600 passos depois da primeira onda")
	assert_eq(p.registro.abates, 0, "nenhum abate")
	assert_eq(mudou_no_passo, -1, "o saldo não mudou em nenhum passo")
	assert_eq(p.registro.comida_por_tempo, 0)
	assert_eq(p.registro.ouro_por_tempo, 0)


## Avança da primeira onda até o primeiro passo da janela de antecipação da onda 2.
func _na_janela_da_onda_2() -> Partida:
	var p := _praia()
	assert_eq(p.chamar_primeira_onda(), Recusa.NENHUMA)
	while p.recusa_de_pedir_onda() != Recusa.NENHUMA:
		p.avancar_passo()
	return p


## No primeiro passo da janela o extra é o máximo, 10% do que a onda 2 rende em abates; no meio da
## janela, a metade disso. Sem renda, é tudo o que o prêmio paga, e a partida paga o prêmio mostrado.
func test_antecipar_paga_so_o_extra() -> void:
	var p := _na_janela_da_onda_2()
	var fase := p.fase
	var onda := fase.ondas[1]
	var janela := roundi(fase.janela_de_antecipacao * Relogio.PASSOS_POR_SEGUNDO)
	assert_eq(p.ondas.passos_para_a_proxima(p.relogio.passo), janela, "primeiro passo da janela")
	var premio := p.premio_de_antecipar_agora()
	assert_eq(premio.comida, Economia.parte_de(onda.comida_em_abates(), fase.extra_da_antecipacao))
	assert_eq(premio.ouro, Economia.parte_de(onda.ouro_em_abates(), fase.extra_da_antecipacao))
	# A onda 2 são 39 infantarias de nível 1: 312 de Comida e 156 de Ouro em abates; 10% arredondado.
	assert_eq(onda.comida_em_abates(), 312)
	assert_eq(onda.ouro_em_abates(), 156)
	assert_eq([premio.comida, premio.ouro], [31, 16])
	for _i in janela / 2:
		p.avancar_passo()
	var no_meio := p.premio_de_antecipar_agora()
	assert_eq([no_meio.comida, no_meio.ouro], [16, 8], "no meio da janela, metade do extra (5%)")
	var comida := p.economia.comida
	var ouro := p.economia.ouro
	assert_eq(p.antecipar_onda(&"botao"), Recusa.NENHUMA)
	assert_eq(p.economia.comida, comida + no_meio.comida, "a partida paga o prêmio mostrado")
	assert_eq(p.economia.ouro, ouro + no_meio.ouro)
	assert_eq(p.registro.comida_por_antecipacao, no_meio.comida)
	assert_eq(p.registro.ouro_por_antecipacao, no_meio.ouro)
