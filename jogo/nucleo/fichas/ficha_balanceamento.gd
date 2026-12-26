class_name FichaBalanceamento
extends Resource
## O arquivo de balanceamento do jogo (`dados/balanceamento.tres`, #264): os ajustes gerais num lugar
## só. Os multiplicadores valem sobre o valor base de cada ficha (1 = o da ficha); o `Catalogo` os
## aplica ao carregar as fichas e a fase, e as regras recebem as fichas prontas. Números inteiros
## (custos, Comida e Ouro do abate) arredondam para cima.
## Para ajustar uma unidade só, mexa na ficha dela (`dados/unidades`, `dados/inimigos`, `dados/torres`);
## para ajustar o ritmo e a economia da fase, na ficha da fase (`dados/fases`).

@export_group("Inimigos")
@export var vida_dos_inimigos := 1.0
@export var ataque_dos_inimigos := 1.0
@export var defesa_dos_inimigos := 1.0
## Sobre a Comida que o abate rende.
@export var comida_do_abate := 1.0
## Sobre o Ouro que o abate rende.
@export var ouro_do_abate := 1.0

@export_group("Tropas do jogador")
@export var vida_das_tropas := 1.0
@export var ataque_das_tropas := 1.0
@export var defesa_das_tropas := 1.0
## Sobre o custo em Comida.
@export var custo_das_tropas := 1.0

@export_group("Vantagem entre tropas")
## Sobre o ataque contra a linha que se vence e contra a que vence (GDD §7.5), dos dois lados.
@export var dano_com_vantagem := 1.0
@export var dano_com_desvantagem := 1.0

@export_group("Torre")
## Sobre o ataque por flecha, em todos os níveis.
@export var ataque_da_torre := 1.0
## Sobre o raio, em todos os níveis.
@export var raio_da_torre := 1.0
## Sobre o custo em Ouro da construção e das evoluções.
@export var custo_da_torre := 1.0

@export_group("Montagem da tropa")
## Quantas unidades a tropa precisa ter (GDD §5.1).
@export var minimo_de_unidades_por_tropa := 2
## Quantas unidades a tropa pode ter; a tela de montagem mostra uma vaga por unidade.
@export var maximo_de_unidades_por_tropa := 10

## Tira o erro de ponto flutuante de contas exatas antes de arredondar para cima (24 × 0,75 = 18).
const _FOLGA := 0.0001


## Uma cópia da ficha com os multiplicadores do lado dela (tropa ou inimigo); a ficha base não muda.
func unidade(base: FichaUnidade) -> FichaUnidade:
	var pronta := base.duplicate() as FichaUnidade
	if base.lado == FichaUnidade.Lado.INIMIGO:
		pronta.vida = base.vida * vida_dos_inimigos
		pronta.ataque = base.ataque * ataque_dos_inimigos
		pronta.defesa = base.defesa * defesa_dos_inimigos
		pronta.comida_por_abate = _para_cima(base.comida_por_abate, comida_do_abate)
		pronta.ouro_por_abate = _para_cima(base.ouro_por_abate, ouro_do_abate)
	else:
		pronta.vida = base.vida * vida_das_tropas
		pronta.ataque = base.ataque * ataque_das_tropas
		pronta.defesa = base.defesa * defesa_das_tropas
		pronta.vidas_das_evolucoes = _vezes(base.vidas_das_evolucoes, vida_das_tropas)
		pronta.ataques_das_evolucoes = _vezes(base.ataques_das_evolucoes, ataque_das_tropas)
		pronta.defesas_das_evolucoes = _vezes(base.defesas_das_evolucoes, defesa_das_tropas)
		pronta.custo_comida = _para_cima(base.custo_comida, custo_das_tropas)
	return pronta


## Uma cópia da torre, e de cada nível, com os multiplicadores da torre; a ficha base não muda.
func torre(base: FichaTorre) -> FichaTorre:
	var pronta := base.duplicate() as FichaTorre
	pronta.custo_ouro = _para_cima(base.custo_ouro, custo_da_torre)
	var niveis: Array[FichaNivelTorre] = []
	for nivel in base.niveis:
		var pronto := nivel.duplicate() as FichaNivelTorre
		pronto.custo_ouro = _para_cima(nivel.custo_ouro, custo_da_torre)
		pronto.ataque_por_flecha = nivel.ataque_por_flecha * ataque_da_torre
		pronto.raio = nivel.raio * raio_da_torre
		niveis.append(pronto)
	pronta.niveis = niveis
	return pronta


static func _vezes(valores: PackedFloat32Array, multiplicador: float) -> PackedFloat32Array:
	var prontos := PackedFloat32Array()
	for valor in valores:
		prontos.append(valor * multiplicador)
	return prontos


static func _para_cima(valor: int, multiplicador: float) -> int:
	return ceili(valor * multiplicador - _FOLGA)
