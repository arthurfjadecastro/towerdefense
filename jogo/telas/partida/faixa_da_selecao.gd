class_name FaixaDaSelecao
extends PanelContainer
## O texto da tropa selecionada (GDD §5.3 e §13), numa faixa embaixo da área do mapa, de uma linha
## (duas quando a tropa anda e o texto não cabe), no mesmo lugar dos painéis de baixo. Fica fora da barra do topo: a linha da onda nunca some e nada
## muda de lugar. Não pega toque (a tropa selecionada recebe ordens pelo mapa) e a tela a esconde
## enquanto um painel de baixo está aberto, para nunca cobrir nem ser coberta por ele.

const TAMANHO_DO_TEXTO := 32
const MARGEM_INTERNA := 12
const FUNDO_ALFA := 0.8

var texto: Label


## Cria os nós; `dono` é a tela, para o nome único `%TextoDaSelecao` valer nela.
func montar(dono: Node) -> void:
	name = "FaixaDaSelecao"
	unique_name_in_owner = true
	owner = dono
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	PecasDePainel.ancorar_embaixo(self)
	# Pedido do John em 21/12/2026: o retrato do herói desceu para a base à esquerda; a faixa começa à direita
	# da coluna dele, para não o cobrir.
	offset_left = RetratoDoHeroi.LARGURA_DA_COLUNA
	PecasDePainel.fundo_translucido(self, FUNDO_ALFA)
	var margem := PecasDePainel.margem(MARGEM_INTERNA, self)
	margem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texto = PecasDePainel.rotulo("TextoDaSelecao", TAMANHO_DO_TEXTO, margem, dono)
	texto.visible = false
	texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# A tropa em marcha acrescenta o estado ao texto: se não cabe numa linha, vai para a segunda (a
	# faixa cresce para cima) em vez de ser cortada.
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
