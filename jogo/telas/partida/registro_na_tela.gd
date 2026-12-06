class_name RegistroNaTela
extends RefCounted
## O registro da partida como a tela o mostra e grava (P0-08, spec §11): o texto do núcleo e, no fim,
## as linhas que só a tela sabe (versão do build, data, pausas, tempo em 2x, quadros por segundo). Copiar pode falhar no
## celular e a aba pode recarregar: por isso o texto também fica num campo selecionável e num
## arquivo em `user://`.

const LETRAS_DAS_ROTAS := "ABCDEFGH"
const CAMINHO_PADRAO := "user://registro_da_partida.txt"


## O texto do núcleo já traz a linha das vidas perdidas por rota; aqui entram as dez da tela.
##
## `data` vem de fora (a tela usa `data_de_agora`) para o teste poder fixar.
static func texto(partida: Partida, medidas: MedidasDaTela, versao: String, data: String) -> String:
	var linhas: Array[String] = [
		"versão: %s" % versao,
		"data: %s" % data,
		"pausas táticas: %d" % medidas.pausas_taticas,
		"tempo em pausa tática em segundos: %d" % roundi(medidas.segundos_em_pausa_tatica),
		"pausas de menu: %d" % medidas.pausas_de_menu,
		"tempo em pausa de menu em segundos: %d" % roundi(medidas.segundos_em_pausa_de_menu),
		"tempo em 2x em segundos: %d" % roundi(medidas.segundos_em_2x),
		"quadros por segundo em 1x: %s" % medidas.texto_dos_quadros(1),
		"quadros por segundo em 2x: %s" % medidas.texto_dos_quadros(2),
		"quadros descartados por volta ao jogo: %d" % medidas.quadros_descartados,
	]
	return "%s\n\n%s" % [partida.registro.como_texto(), "\n".join(linhas)]


## `A 3, B 0, C 4`: as rotas pelas letras.
static func texto_das_vidas_por_rota(perdidas: Array[int]) -> String:
	var partes: Array[String] = []
	for rota in perdidas.size():
		partes.append("%s %d" % [LETRAS_DAS_ROTAS[rota], perdidas[rota]])
	return ", ".join(partes)


## `2026-12-05 14:32`, pelo relógio do aparelho.
static func data_de_agora() -> String:
	return Time.get_datetime_string_from_system().replace("T", " ").substr(0, 16)


## Sobrescreve o registro anterior. Falhar (disco cheio, sem permissão) devolve falso e nada mais.
static func gravar(texto_do_registro: String, caminho: String) -> bool:
	var arquivo := FileAccess.open(caminho, FileAccess.WRITE)
	if arquivo == null:
		return false
	var gravou := arquivo.store_string(texto_do_registro) and arquivo.get_error() == OK
	arquivo.close()
	return gravou
