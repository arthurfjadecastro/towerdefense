class_name FolhasDasUnidades
extends RefCounted
## Carrega as folhas de sprites das unidades (#197): o `.json` de medidas e as texturas que
## `tools/arte/empacotar.py` gravou em `res://arte/unidades/`. Tropas do jogador usam as de Troia;
## inimigos, as da Grécia. Unidade sem folha (ou com folha quebrada) não tem arte: quem desenha usa a
## caixa. Cada arte é carregada uma vez e guardada.

const PASTA := "res://arte/unidades/"
const LADO_DO_JOGADOR := "troia"
const LADO_DO_INIMIGO := "grecia"
const NOMES_DAS_LINHAS := {
	FichaUnidade.Linha.INFANTARIA: "infantaria",
	FichaUnidade.Linha.ARQUEIRO: "arqueiro",
	FichaUnidade.Linha.CAVALARIA: "cavalaria",
}
## As folhas especiais, fora das linhas: a do herói (#277), `troia_heroi`, e a do chefe (#278),
## `grecia_chefe`.
const NOME_DO_HEROI := "troia_heroi"
const NOME_DO_CHEFE := "grecia_chefe"
## As folhas de elite (#302, pedido do John): a linha do jogador que tem uma aqui troca para ela na
## última evolução, quando a ficha chega a `NIVEL_DE_ELITE`. O arqueiro começa de aço (a folha da linha,
## no Arqueiro e no Arqueiro Veterano) e vira o de bronze no Arqueiro de Elite. Linha sem folha de elite
## usa a da linha em todos os níveis.
const FOLHAS_DE_ELITE := {
	FichaUnidade.Linha.ARQUEIRO: "troia_arqueiro_elite",
}
## O `nivel` da ficha na última evolução: a base é 1 e cada linha tem duas evoluções.
const NIVEL_DE_ELITE := 3
## Um tamanho de pixel só para todas as unidades: o que dá à infantaria de Troia esta altura visível,
## em unidades de mapa. As outras saem do tamanho da própria arte (a cavalaria, maior).
const ALTURA_DA_INFANTARIA := 1.8
## A altura visível da infantaria de Troia quando a folha dela falta (a da arte atual).
const ALTURA_VISIVEL_DE_RESERVA := 46.0

static var _padrao: FolhasDasUnidades

var _pasta: String
## Por lado e, dentro dele, por linha: a arte, ou nulo quando não há; só entra depois de procurada.
## Duas chaves em vez do nome montado: `arte` é chamada por unidade a cada quadro, sem criar texto.
var _artes: Dictionary = {}
var _procurar := true
## Por nome de folha especial: a arte, ou nulo quando não há; só entra depois de procurada.
var _especiais: Dictionary = {}


func _init(pasta := PASTA) -> void:
	_pasta = pasta


## As folhas do jogo, carregadas uma vez por sessão e divididas entre as partidas.
static func padrao() -> FolhasDasUnidades:
	if _padrao == null:
		_padrao = FolhasDasUnidades.new()
	return _padrao


## Sem arquivo nenhum: só o que `definir` puser (testes de desenho).
static func vazias() -> FolhasDasUnidades:
	var folhas := FolhasDasUnidades.new()
	folhas._procurar = false
	return folhas


func arte(lado: String, linha: FichaUnidade.Linha) -> ArteDaUnidade:
	var do_lado := _do_lado(lado)
	if not do_lado.has(linha):
		do_lado[linha] = carregar(_pasta, "%s_%s" % [lado, NOMES_DAS_LINHAS[linha]]) if _procurar else null
	return do_lado[linha]


## A arte do herói (#277), ou nula se a folha falta.
func arte_do_heroi() -> ArteDaUnidade:
	return _especial(NOME_DO_HEROI)


## A arte do chefe (#278), ou nula se a folha falta.
func arte_do_chefe() -> ArteDaUnidade:
	return _especial(NOME_DO_CHEFE)


func definir_heroi(a_arte: ArteDaUnidade) -> void:
	_especiais[NOME_DO_HEROI] = a_arte


func definir_chefe(a_arte: ArteDaUnidade) -> void:
	_especiais[NOME_DO_CHEFE] = a_arte


## A arte de elite da `linha` do jogador (#302); nula se a linha não tem ou se a folha falta.
func arte_de_elite(linha: FichaUnidade.Linha) -> ArteDaUnidade:
	if not FOLHAS_DE_ELITE.has(linha):
		return null
	return _especial(FOLHAS_DE_ELITE[linha])


func definir_de_elite(linha: FichaUnidade.Linha, a_arte: ArteDaUnidade) -> void:
	_especiais[FOLHAS_DE_ELITE[linha]] = a_arte


func _especial(nome: String) -> ArteDaUnidade:
	if not _especiais.has(nome):
		_especiais[nome] = carregar(_pasta, nome) if _procurar else null
	return _especiais[nome]


## A arte de uma unidade do jogador: a do herói para ele; a de elite para quem está na última evolução
## de uma linha que tem folha de elite (#302); a da linha para os outros, e para esses dois quando a
## folha própria falta.
func arte_do_jogador(ficha: FichaUnidade) -> ArteDaUnidade:
	if ficha.heroi:
		var do_heroi := arte_do_heroi()
		if do_heroi != null:
			return do_heroi
	elif ficha.nivel >= NIVEL_DE_ELITE:
		var de_elite := arte_de_elite(ficha.linha)
		if de_elite != null:
			return de_elite
	return arte(LADO_DO_JOGADOR, ficha.linha)


## Procura as nove de uma vez (os dois lados, as três linhas, o herói, o chefe e as de elite): a partida
## chama antes do primeiro quadro, para não ler o disco no meio do jogo.
func carregar_todas() -> void:
	for lado in [LADO_DO_JOGADOR, LADO_DO_INIMIGO]:
		for linha: FichaUnidade.Linha in NOMES_DAS_LINHAS:
			arte(lado, linha)
	arte_do_heroi()
	arte_do_chefe()
	for linha: FichaUnidade.Linha in FOLHAS_DE_ELITE:
		arte_de_elite(linha)


## Quantas artes já foram procuradas (achadas ou não).
func procuradas() -> int:
	var total := _especiais.size()
	for lado in _artes:
		total += (_artes[lado] as Dictionary).size()
	return total


func definir(lado: String, linha: FichaUnidade.Linha, a_arte: ArteDaUnidade) -> void:
	_do_lado(lado)[linha] = a_arte


func _do_lado(lado: String) -> Dictionary:
	if not _artes.has(lado):
		_artes[lado] = {}
	return _artes[lado]


func tamanho_do_pixel_da_arte() -> float:
	var infantaria := arte(LADO_DO_JOGADOR, FichaUnidade.Linha.INFANTARIA)
	var altura := ALTURA_VISIVEL_DE_RESERVA
	if infantaria != null and infantaria.altura_visivel > 0:
		altura = infantaria.altura_visivel
	return ALTURA_DA_INFANTARIA / altura


## A arte de `<pasta><nome>.json` e das folhas que ele cita; nula se algo falta ou não se lê.
static func carregar(pasta: String, nome: String) -> ArteDaUnidade:
	var caminho := pasta + nome + ".json"
	if not FileAccess.file_exists(caminho):
		return null
	# `JSON.parse` (e não `parse_string`) para o arquivo quebrado não virar erro no console.
	var leitor := JSON.new()
	if leitor.parse(FileAccess.get_file_as_string(caminho)) != OK or not leitor.data is Dictionary:
		return null
	var medidas: Dictionary = leitor.data
	var texturas: Array[Texture2D] = []
	for folha in medidas.get("folhas", []):
		var textura := _textura(pasta + str(folha))
		if textura == null:
			return null
		texturas.append(textura)
	var arte_lida := ArteDaUnidade.new(medidas, texturas)
	return arte_lida if arte_lida.valida() and not texturas.is_empty() else null


## A textura importada pelo Godot; fora do projeto (a pasta dos testes), a imagem lida do disco.
static func _textura(caminho: String) -> Texture2D:
	if ResourceLoader.exists(caminho):
		return load(caminho) as Texture2D
	if not FileAccess.file_exists(caminho):
		return null
	var imagem := Image.load_from_file(caminho)
	return null if imagem == null else ImageTexture.create_from_image(imagem)
