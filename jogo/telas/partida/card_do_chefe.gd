class_name CardDoChefe
extends PanelContainer
## O card do chefe (#278, pedido do John em 16/12/2026): tocar no Aquiles, sem tropa selecionada, abre
## embaixo, no lugar dos outros painéis, um card simples com a imagem dele, o nome, a vida atual, o
## ataque, a defesa e o aviso de que ele no castelo é derrota. A vida acompanha a luta; o jogo não pausa.
## Fecha pelo botão Fechar, pelo toque fora (o `DonoDosPaineis`) e quando o chefe sai de campo.

const TAMANHO_DO_TITULO := 44
const TAMANHO_DO_TEXTO := 32
const TAMANHO_DO_AVISO := 28
const ALTURA_DO_BOTAO := 100
const LARGURA_DO_FECHAR := 220
const LADO_DA_IMAGEM := 150
const MARGEM := 24
const FUNDO_ALFA := 0.85
const COR_DO_AVISO := Color(1, 0.55, 0.45)
## Folga em volta da figura no recorte da imagem, em pixels da folha.
const FOLGA_DA_IMAGEM := 2

## O inimigo mostrado (o id), ou 0.
var inimigo := 0
## Quantas vezes os status foram refeitos (só quando a vida inteira muda).
var status_refeitos := 0

var _partida: Partida
var _folhas: FolhasDasUnidades
var _imagem: TextureRect
var _titulo: Label
var _status: Label
var _vida_mostrada := -1


## Cria os nós; `dono` é a tela (os nomes únicos valem nela).
func montar(partida: Partida, folhas: FolhasDasUnidades, dono: Node) -> void:
	_partida = partida
	_folhas = folhas
	name = "CardDoChefe"
	unique_name_in_owner = true
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	PecasDePainel.fundo_translucido(self, FUNDO_ALFA)
	var margem := PecasDePainel.margem(MARGEM, self)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 20)
	margem.add_child(linha)
	_imagem = TextureRect.new()
	_imagem.name = "ImagemDoChefe"
	_imagem.custom_minimum_size = Vector2(LADO_DA_IMAGEM, LADO_DA_IMAGEM)
	_imagem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_imagem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_imagem.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_imagem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	linha.add_child(_imagem)
	_imagem.owner = dono
	_imagem.unique_name_in_owner = true
	var coluna := VBoxContainer.new()
	coluna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.add_theme_constant_override("separation", 6)
	linha.add_child(coluna)
	_titulo = PecasDePainel.rotulo("TituloDoChefe", TAMANHO_DO_TITULO, coluna, dono)
	_status = PecasDePainel.rotulo("StatusDoChefe", TAMANHO_DO_TEXTO, coluna, dono)
	var aviso := PecasDePainel.rotulo("AvisoDoChefe", TAMANHO_DO_AVISO, coluna, dono)
	aviso.text = "Se chegar ao castelo, a fase acaba em derrota"
	aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	aviso.add_theme_color_override("font_color", COR_DO_AVISO)
	var fechar := PecasDePainel.botao("BotaoFecharChefe", "Fechar", ALTURA_DO_BOTAO, TAMANHO_DO_TEXTO, coluna, dono)
	fechar.custom_minimum_size.x = LARGURA_DO_FECHAR
	fechar.size_flags_horizontal = Control.SIZE_SHRINK_END
	fechar.pressed.connect(fechar_o_card)
	owner = dono


## Abre o card do inimigo `id` (só o chefe tem card). Devolve verdadeiro se abriu.
func abrir(id: int) -> bool:
	var mostrado := _vivo(id)
	if mostrado == null or not mostrado.ficha.chefe:
		return false
	inimigo = id
	_titulo.text = "%s · Chefe" % mostrado.ficha.nome
	_imagem.texture = _imagem_de(mostrado.ficha)
	_vida_mostrada = -1
	visible = true
	atualizar()
	return true


func fechar_o_card() -> void:
	visible = false
	inimigo = 0


## Chamar a cada quadro: a vida acompanha a luta; o chefe fora de campo fecha o card.
func atualizar() -> void:
	if not visible:
		return
	var mostrado := _vivo(inimigo)
	if mostrado == null:
		fechar_o_card()
		return
	var vida := ceili(mostrado.vida)
	if vida == _vida_mostrada:
		return
	_vida_mostrada = vida
	status_refeitos += 1
	_status.text = "Vida %d/%d · Ataque %d · Defesa %d" % [vida, roundi(mostrado.vida_maxima),
			roundi(mostrado.ataque), roundi(mostrado.defesa)]


func _vivo(id: int) -> Inimigo:
	if id == 0:
		return null
	for candidato in _partida.inimigos:
		if candidato.id == id:
			return candidato
	return null


## O quadro parado, de frente, recortado em volta da figura, como na carta das tropas; nulo sem a arte.
func _imagem_de(ficha: FichaUnidade) -> Texture2D:
	if _folhas == null:
		return null
	var arte := _folhas.arte_do_chefe() if ficha.chefe else null
	if arte == null:
		arte = _folhas.arte(FolhasDasUnidades.LADO_DO_INIMIGO, ficha.linha)
	if arte == null or not arte.valida():
		return null
	var estado := AnimacaoDaUnidade.Estado.PARADO
	var folha := arte.textura(estado, DirecaoDaArte.SUL)
	if folha == null:
		return null
	var celula := arte.regiao(estado, DirecaoDaArte.SUL, 0)
	var lado := minf(float(arte.altura_visivel + FOLGA_DA_IMAGEM * 2), minf(celula.size.x, celula.size.y))
	var canto := Vector2(arte.pes.x - lado / 2.0, arte.pes.y + FOLGA_DA_IMAGEM - lado)
	canto = canto.clamp(Vector2.ZERO, celula.size - Vector2(lado, lado))
	var quadro := AtlasTexture.new()
	quadro.atlas = folha
	quadro.region = Rect2(celula.position + canto, Vector2(lado, lado))
	return quadro
