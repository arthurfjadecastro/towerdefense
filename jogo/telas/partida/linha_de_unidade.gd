class_name LinhaDeUnidade
extends PanelContainer
## Uma linha "imagem, ×N, tipo e nível" da composição de uma tropa ou de uma rota da onda (pedido do John em
## 26/12/2026). O chefe vem em vermelho, com o nome dele e sem nível.

const NOMES_DAS_LINHAS := {
	FichaUnidade.Linha.INFANTARIA: "Infantaria",
	FichaUnidade.Linha.ARQUEIRO: "Arqueiro",
	FichaUnidade.Linha.CAVALARIA: "Cavalaria",
}
const LADO_DA_IMAGEM := 78.0
## O rosto do inimigo: 26 pixels da folha, cada um em 3 x 3 na tela.
const LADO_DO_ROSTO := 26.0
const TAMANHO_DA_QUANTIDADE := 32
const TAMANHO_DO_NOME := 24
const TAMANHO_DO_NIVEL := 20
const NIVEIS := ["", "I", "II", "III"]
## Bronze, prata e ouro, como nas cartas das tropas (#273).
const CORES_DOS_NIVEIS := [Color.WHITE, Color(0.47, 0.37, 0.23), Color(0.55, 0.6, 0.67), Color(0.96, 0.77, 0.27)]

var ficha: FichaUnidade
var quantidade := 0
var imagem: TextureRect


## Junta fichas iguais (mesma linha e nível, ou o chefe) em itens `{ficha, quantidade}`: o chefe primeiro, depois
## infantaria, arqueiro e cavalaria, do nível menor ao maior.
static func juntar(fichas: Array[FichaUnidade], quantidades: Array[int] = []) -> Array[Dictionary]:
	var por_chave := {}
	for i in fichas.size():
		var da_vez := fichas[i]
		var chave := -1 if da_vez.chefe else da_vez.linha * 10 + da_vez.nivel
		var quantas: int = quantidades[i] if not quantidades.is_empty() else 1
		if por_chave.has(chave):
			por_chave[chave]["quantidade"] += quantas
		else:
			por_chave[chave] = {"ficha": da_vez, "quantidade": quantas}
	var chaves := por_chave.keys()
	chaves.sort()
	var itens: Array[Dictionary] = []
	for chave: int in chaves:
		itens.append(por_chave[chave])
	return itens


static func nome_de(da_ficha: FichaUnidade) -> String:
	return da_ficha.nome if da_ficha.chefe or da_ficha.heroi else NOMES_DAS_LINHAS[da_ficha.linha]


static func criar(item: Dictionary, folhas: FolhasDasUnidades) -> LinhaDeUnidade:
	var linha := LinhaDeUnidade.new()
	linha._montar(item["ficha"], item["quantidade"], folhas)
	return linha


func texto() -> String:
	return "%d %s" % [quantidade, nome_de(ficha)]


func _montar(da_ficha: FichaUnidade, quantas: int, folhas: FolhasDasUnidades) -> void:
	ficha = da_ficha
	quantidade = quantas
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", QuadroDaPartida.caixa(ficha.chefe, 4))
	var linha := HBoxContainer.new()
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_theme_constant_override("separation", 8)
	add_child(linha)
	imagem = QuadroDaPartida.icone(_arte(folhas), LADO_DA_IMAGEM)
	if ficha.lado == FichaUnidade.Lado.JOGADOR:
		# O retrato pintado (128 px) é reduzido: com suavização.
		imagem.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	linha.add_child(imagem)
	var coluna := VBoxContainer.new()
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.alignment = BoxContainer.ALIGNMENT_CENTER
	coluna.add_theme_constant_override("separation", -6)
	linha.add_child(coluna)
	var de_cima := HBoxContainer.new()
	de_cima.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_child(de_cima)
	var numero := _rotulo("×%d" % quantas, TAMANHO_DA_QUANTIDADE, de_cima)
	numero.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not ficha.chefe:
		_selo_do_nivel(de_cima)
	_rotulo(nome_de(ficha), TAMANHO_DO_NOME, coluna)


func _selo_do_nivel(pai: Control) -> void:
	var nivel := clampi(ficha.nivel, 1, 3)
	var selo := _rotulo(NIVEIS[nivel], TAMANHO_DO_NIVEL, pai)
	selo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	selo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	selo.custom_minimum_size.x = 34
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = CORES_DOS_NIVEIS[nivel]
	fundo.set_corner_radius_all(8)
	fundo.content_margin_left = 6
	fundo.content_margin_right = 6
	selo.add_theme_stylebox_override("normal", fundo)
	selo.add_theme_color_override("font_color", Color.WHITE if nivel == 1 else Color(0.1, 0.08, 0.06))


func _arte(folhas: FolhasDasUnidades) -> Texture2D:
	if ficha.lado == FichaUnidade.Lado.JOGADOR:
		return PainelDoCastelo.retrato_da_ficha(ficha)
	var rosto := RostoDaUnidade.do_inimigo(folhas, ficha, LADO_DO_ROSTO)
	return rosto.quadro() if rosto != null else null


static func _rotulo(texto_do_rotulo: String, tamanho: int, pai: Control) -> Label:
	var rotulo := Label.new()
	rotulo.text = texto_do_rotulo
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotulo.add_theme_font_size_override("font_size", tamanho)
	pai.add_child(rotulo)
	return rotulo
