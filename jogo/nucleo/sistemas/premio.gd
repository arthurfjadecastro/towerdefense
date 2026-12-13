class_name Premio
extends RefCounted
## O que o jogador recebe ao antecipar uma onda (GDD §4.3, decisão #67). A conta mora aqui para
## a partida pagar e a tela mostrar no botão exatamente o mesmo valor.

var comida := 0
var ouro := 0


## `pulados`: passos que faltavam para a onda começar; `janela`: a janela de antecipação, em passos.
## Soma a renda do tempo pulado (segundos inteiros) e o extra, que é máximo (o da ficha) quando
## a janela abre e vai a zero no fim dela (GDD §4.3, decisão #67).
static func de_antecipar(fase: FichaFase, onda: FichaOnda, pulados: int, janela: int) -> Premio:
	var premio := Premio.new()
	if onda == null or pulados <= 0 or janela <= 0:
		return premio
	var segundos_pulados := pulados / Relogio.PASSOS_POR_SEGUNDO
	var fracao_do_extra := fase.extra_da_antecipacao * pulados / janela
	premio.comida = maxi(0, segundos_pulados * fase.renda_de_comida_por_segundo) \
			+ Economia.parte_de(onda.comida_em_abates(fase), fracao_do_extra)
	premio.ouro = maxi(0, segundos_pulados * fase.renda_de_ouro_por_segundo) \
			+ Economia.parte_de(onda.ouro_em_abates(fase), fracao_do_extra)
	return premio
