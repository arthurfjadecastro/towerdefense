extends GutTest
# A economia da praia de Troia jogada (#208, pedido do John): sem renda por segundo, o saldo só muda
# com compra, abate, retorno e prêmio; antecipar paga só o extra sobre o que a onda rende em abates.
# Lê os `.tres` da fase, por isso mora em `testes/dados`.
# Sem o herói (#277, em 16/12/2026): o cenário destes testes é de antes dele (`FaseDeEnsaio.sem_heroi`).

const FaseDeEnsaio := preload("res://testes/apoio/fase_de_ensaio.gd")


func _praia() -> Partida:
	return Partida.new(FaseDeEnsaio.sem_heroi(Catalogo.fase(&"praia_de_troia")))


## Sem tropas nem torres não há abate: a partida inteira, da primeira onda até a derrota, com o saldo
## do começo em todo passo. Antes do #208 a renda somava 1 de cada por segundo depois da primeira onda.
## Mudou no #250: o início subiu 50%; antes 700 de Comida e 500 de Ouro, depois 1050 e 750.
## Mudou em 13/12/2026, pedido do John (#264: "deixar 30% mais fácil", "aumentar a comida já resolveria"):
## a Comida do começo, antes 1050, depois 1365; o Ouro não muda.
## Mudou em 13/12/2026, pedido do John (#264: "reduzir um pouco a comida 10%", depois da vitória com 3,3 mil de Comida sobrando):
## a Comida do começo, antes 1365, depois 1229.
## Mudou em 16/12/2026, pedido de John (balanceamento depois da derrota na 5ª onda): antes 1229 e 750, depois 1500 e 900.
## Mudou em 17/12/2026, pedido de John (herói fraco e recurso escasso na 0c55077): antes 1500 e 900, depois 2000 e 1200.
## Mudou em 22/12/2026, pedido do John ("a partida está bem difícil"; avaliação de balanceamento): sem os 2% por onda (antes 2%) e 2500 de Comida no começo (antes 2000).
## Mudou em 26/12/2026, pedido do John (a sobra de Comida deixava a quantidade decidir a partida): Comida do começo antes 2500, depois 1000.
func test_sem_abates_o_saldo_nao_muda_com_o_tempo() -> void:
	var p := _praia()
	assert_eq(p.economia.comida, 1000)
	# Mudou em 18/12/2026, pedido de John (defesa das tropas +20%, 2000 de Ouro no começo, dano das torres +20%): Ouro antes 1200, depois 2000.
	# Mudou em 20/12/2026, pedido do John (vitória comprando tudo com Ouro sobrando na 333c135: Ouro do abate −20%, 1,0 → 0,8; 1300 de Ouro no começo): Ouro antes 2000, depois 1300.
	# Mudou em 21/12/2026, pedido do John ("quero que volte o ouro inicial para o padrão anterior"): Ouro inicial de volta a 2000 (antes 1300); o Ouro do abate continua 0,8.
	assert_eq(p.economia.ouro, 2000)
	assert_eq(p.chamar_primeira_onda(), Recusa.NENHUMA)
	var mudou_no_passo := -1
	while p.em_curso() and p.relogio.passo < 20000:
		p.avancar_passo()
		if mudou_no_passo < 0 and (p.economia.comida != 1000 or p.economia.ouro != 2000):
			mudou_no_passo = p.relogio.passo
	assert_gt(p.relogio.passo, 600, "a partida passou de 600 passos depois da primeira onda")
	assert_eq(p.registro.abates, 0, "nenhum abate")
	assert_eq(mudou_no_passo, -1, "o saldo não mudou em nenhum passo")
	assert_eq(p.registro.comida_por_tempo, 0)
	assert_eq(p.registro.ouro_por_tempo, 0)


## Avança da primeira onda até o primeiro passo da janela de antecipação da onda 2.
## Mudou de novo em 18/12/2026, decisão do Claude a pedido do John (pelotões de até 10): com pelotões
## menores a onda 1 chega antes e, sem defesa, a partida acabava antes do meio da janela da onda 2;
## antes a praia com as vidas dela, depois a de ensaio (`FaseDeEnsaio.praia`, vidas que não se esgotam
## e sem força por onda, que a praia já não tem). A economia é a mesma da fase real.
func _na_janela_da_onda_2() -> Partida:
	var p := Partida.new(FaseDeEnsaio.sem_heroi(FaseDeEnsaio.praia()))
	assert_eq(p.chamar_primeira_onda(), Recusa.NENHUMA)
	# Mudou em 18/12/2026 (pelotões em falange): o laço para se a partida acabar antes da janela, em vez
	# de rodar para sempre; aí o teste falha dizendo por quê.
	while p.em_curso() and p.recusa_de_pedir_onda() != Recusa.NENHUMA:
		p.avancar_passo()
	assert_true(p.em_curso(), "a partida corre na janela da onda 2")
	return p


## No primeiro passo da janela o extra é o máximo, 10% do que a onda 2 rende em abates; no meio da
## janela, a metade disso. Sem renda, é tudo o que o prêmio paga, e a partida paga o prêmio mostrado.
## Mudou no #250: o abate rende o dobro; antes a onda 2 rendia 312 e 156 em abates, com prêmio de 31 e
## 16 no primeiro passo e 16 e 8 no meio da janela; depois 624 e 312, com 62 e 31 e 31 e 16.
## Mudou em 12/12/2026, pedido do John (#264): o abate rende 50% mais (16 × 1,5 = 24 de Comida e
## 8 × 1,5 = 12 de Ouro); antes 624 e 312, com 62 e 31 e 31 e 16; depois 39 × 24 = 936 e 39 × 12 = 468,
## com 10% = 93,6 → 94 e 46,8 → 47 e, no meio, 5% = 46,8 → 47 e 23,4 → 23.
## Mudou de novo em 12/12/2026, pedido do John (#264): o abate rende a metade (12 e 6); antes 936 e
## 468, com 94 e 47 e 47 e 23; depois 39 × 12 = 468 e 39 × 6 = 234, com 46,8 → 47 e 23,4 → 23 e, no
## meio, 23,4 → 23 e 11,7 → 12.
## Mudou de novo em 12/12/2026, pedido do John (#264): o abate rende 18 e 9; antes 468 e 234, com 47 e
## 23 e 23 e 12; depois 39 × 18 = 702 e 39 × 9 = 351, com 70,2 → 70 e 35,1 → 35 e, no meio, 35,1 → 35
## e 17,55 → 18.
## Mudou em 13/12/2026, pedido do John (#264: "deixar 30% mais fácil", "aumentar a comida já resolveria"):
## a Comida do abate, antes 18, depois 24: antes 702, com 70 e, no meio, 35; depois 39 × 24 = 936, com
## 93,6 → 94 e, no meio, 46,8 → 47. O Ouro não muda.
## Mudou em 13/12/2026, pedido do John (#264: "reduzir um pouco a comida 10%", depois da vitória com 3,3 mil de Comida sobrando):
## a Comida do abate, antes 24, depois 22: antes 936, com 94 e, no meio, 47; depois 39 × 22 = 858, com
## 85,8 → 86 e, no meio, 42,9 → 43.
## Mudou em 14/12/2026, pedido do John (#264: "cheguei ao final com mais de 6k de comida", opção A): Comida do abate −20% (0,8775 → 0,702):
## antes 22, depois 17: antes 858, com 86 e, no meio, 43; depois 39 × 17 = 663, com 66,3 → 66 e, no meio,
## 33,15 → 33.
func test_antecipar_paga_so_o_extra() -> void:
	var p := _na_janela_da_onda_2()
	var fase := p.fase
	var onda := fase.ondas[1]
	var janela := roundi(fase.janela_de_antecipacao * Relogio.PASSOS_POR_SEGUNDO)
	assert_eq(p.ondas.passos_para_a_proxima(p.relogio.passo), janela, "primeiro passo da janela")
	var premio := p.premio_de_antecipar_agora()
	assert_eq(premio.comida, Economia.parte_de(onda.comida_em_abates(), fase.extra_da_antecipacao))
	assert_eq(premio.ouro, Economia.parte_de(onda.ouro_em_abates(), fase.extra_da_antecipacao))
	# A onda 2 são 39 infantarias de nível 1; 10% arredondado.
	# Mudou em 16/12/2026, pedido de John (balanceamento depois da derrota na 5ª onda: Heitor com vida 1200 e defesa 60, abate a 100% da ficha, 1500 de Comida e 900 de Ouro no começo, retorno de 25%): o abate a 100%
	# (24 e 12); em abates, antes 663 e 351, depois 936 (39 x 24) e 468 (39 x 12); o extra, antes 66 e 35,
	# depois 94 (93,6) e 47 (46,8); no meio da janela, antes 33 e 18, depois 47 (46,8) e 23 (23,4).
	# Mudou em 17/12/2026, pedido de John (herói fraco e recurso escasso na 0c55077: Heitor 1800/60/80, 50% mais rápido e regenerando 10 por segundo, tropas 30% mais rápidas, abate 25% maior, 2000 de Comida e 1200 de Ouro no começo): em abates, antes
	# 936 e 468, depois 1170 (39 x 30) e 585 (39 x 15); o extra, antes 94 e 47, depois 117 e 59 (58,5); no
	# meio da janela, antes 47 e 23, depois 59 (58,5) e 29 (29,25).
	# Mudou em 18/12/2026, pedido de John (abate −40%, 1,25 → 0,75; a onda 2 é de farme e continua com 39
	# inimigos de nível 1, agora 26 infantarias e 13 arqueiros): 18 de Comida e 9 de Ouro cada; em abates,
	# antes 1170 e 585, depois 702 e 351; o extra, antes 117 e 59, depois 70 (70,2) e 35 (35,1); no meio da
	# janela, antes 59 e 29, depois 35 (35,1) e 18 (17,55).
	# Mudou de novo em 18/12/2026, pedido de John ("tomei uma surra": abate de volta a 1,25 e pelotões de 10 a 15): o abate volta a 30 e 15; em
	# abates, antes 702 e 351, depois 1170 e 585; o extra, antes 70 e 35, depois 117 e 59; no meio, antes 35
	# e 18, depois 59 e 29.
	# Mudou de novo em 18/12/2026, pedido de John (vitória com 20 vidas e muita sobra na 093d184; "avalie se é necessário os 3 e executar"; decisão do Claude: abate −20% e pelotões de até 12, sem força por onda): 24 e 12 cada; em abates, antes 1170 e 585, depois 936 e 468; o extra, antes 117 e 59, depois
	# 94 (93,6) e 47 (46,8); no meio, antes 59 e 29, depois 47 (46,8) e 23 (23,4).
	# Mudou em 29/12/2026, pedido do John (lutas longas, opção B: vida dos dois lados e ataque das torres x 4, metade dos inimigos): 20 inimigos
	# na onda 2, de 32 e 12; antes 936 e 234, depois 640 e 240; o extra, antes 94 e 23, depois 64 e 24; no meio, antes 47 e 12, depois 32 e 12.
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes 640.
	assert_eq(onda.comida_em_abates(), 837)
	# Mudou em 20/12/2026, pedido do John (vitória comprando tudo com Ouro sobrando na 333c135: Ouro do abate −20%, 1,0 → 0,8; 1300 de Ouro no começo): o Ouro, antes 468, depois 390 (39 x 10);
	# o extra, antes 47, depois 39; no meio, antes 23, depois 20 (19,5).
	# Mudou em 23/12/2026, pedido do John (vitória perfeita na b01870a comprando tudo, com 4.565 de Ouro sobrando): Ouro do abate, 0,8 → 0,5; antes 390, depois 234 (39 x 6);
	# o extra, antes 39, depois 23 (23,4); no meio, antes 20, depois 12 (11,7).
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes 240.
	assert_eq(onda.ouro_em_abates(), 248)
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes [64, 24].
	assert_eq([premio.comida, premio.ouro], [84, 25])
	for _i in janela / 2:
		p.avancar_passo()
	var no_meio := p.premio_de_antecipar_agora()
	# Mudou em 30/12/2026, pedido do John ("a vinda deve ser constante", mais pressão e pelotão maior: 65% mais inimigos, pelotões de até 12): antes [32, 12].
	assert_eq([no_meio.comida, no_meio.ouro], [42, 12], "no meio da janela, metade do extra (5%)")
	var comida := p.economia.comida
	var ouro := p.economia.ouro
	assert_eq(p.antecipar_onda(&"botao"), Recusa.NENHUMA)
	assert_eq(p.economia.comida, comida + no_meio.comida, "a partida paga o prêmio mostrado")
	assert_eq(p.economia.ouro, ouro + no_meio.ouro)
	assert_eq(p.registro.comida_por_antecipacao, no_meio.comida)
	assert_eq(p.registro.ouro_por_antecipacao, no_meio.ouro)
