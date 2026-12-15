class_name PresetsDoJogador
extends RefCounted
## Junta o que o jogador guardou no aparelho (`GuardaDePresets`) com a ficha da fase e as
## cartas. Mora na camada da tela: o núcleo não lê nem grava arquivo.
## Fora de uso desde o #203: os presets saíram do painel do castelo no Marco 1 (decisão do pedido de
## resposta #221, "presets ficam para depois"). Nenhuma tela chama este arquivo nem a `GuardaDePresets`;
## os dois ficam, com os testes deles, para os presets voltarem. Para religar: a tela da partida aplica
## `aplicar` na ficha da fase antes de criar a partida e chama `guardar` depois de um salvar aceito.
const CAMINHO_PADRAO := "user://presets.json"


## Uma **cópia** da ficha da fase com os presets guardados em `caminho`. Os nomes e a
## quantidade de presets são os da fase; o que está guardado preenche, na ordem, os que forem
## válidos (`Composicao.e_valida`, com unidades das `cartas`); o resto fica como na fase. A
## ficha do catálogo é compartilhada: só a lista de presets é refeita, o resto continua dela.
static func aplicar(fase: FichaFase, cartas: Array[FichaUnidade], caminho: String) -> FichaFase:
	var guardados := GuardaDePresets.ler(caminho)
	var copia: FichaFase = fase.duplicate()
	var presets: Array[FichaPreset] = []
	for i in fase.presets.size():
		var preset := FichaPreset.new()
		preset.nome = fase.presets[i].nome
		var unidades := fase.presets[i].unidades.duplicate()
		if i < guardados.size():
			var composicao := _fichas_de(guardados[i], cartas)
			if Composicao.e_valida(composicao):
				unidades = composicao
		preset.unidades.assign(unidades)
		presets.append(preset)
	copia.presets = presets
	return copia


## Grava os presets atuais da partida (só os da fase atual, nem mais nem menos). Falso se não conseguiu.
static func guardar(tropas: Tropas, caminho: String) -> bool:
	var ids: Array[PackedStringArray] = []
	for i in tropas.quantidade_de_presets():
		var lista := PackedStringArray()
		for ficha in tropas.composicao_do_preset(i):
			lista.append(String(ficha.id))
		ids.append(lista)
	return GuardaDePresets.gravar(caminho, ids)


## Vazia se algum id não é de uma das cartas.
static func _fichas_de(ids: PackedStringArray, cartas: Array[FichaUnidade]) -> Array[FichaUnidade]:
	var fichas: Array[FichaUnidade] = []
	for id in ids:
		var achada: FichaUnidade = null
		for carta in cartas:
			if String(carta.id) == id:
				achada = carta
				break
		if achada == null:
			return []
		fichas.append(achada)
	return fichas
