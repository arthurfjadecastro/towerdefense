class_name RegistroNaTela
extends RefCounted
## O registro da partida como a tela o mostra e grava (P0-08, spec §11): o texto do núcleo e, no fim,
## as linhas que só a tela sabe (versão do build, data, pausas, tempo em 2x). Copiar pode falhar no
## celular e a aba pode recarregar: por isso o texto também fica num campo selecionável e num
## arquivo em `user://`.

const CAMINHO_PADRAO := "user://registro_da_partida.txt"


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
		"vidas perdidas por rota: %s" % AvisosDoCombate.texto_das_vidas_por_rota(medidas.vidas_perdidas_por_rota),
	]
	return "%s\n\n%s" % [partida.registro.como_texto(), "\n".join(linhas)]


## `2026-12-05 14:32`, pelo relógio do aparelho.
static func data_de_agora() -> String:
	return Time.get_datetime_string_from_system().replace("T", " ").substr(0, 16)


## Sobrescreve o registro anterior. Falhar (disco cheio, sem permissão) devolve falso e nada mais.
static func gravar(texto_do_registro: String, caminho: String) -> bool:
	var arquivo := FileAccess.open(caminho, FileAccess.WRITE)
	if arquivo == null:
		return false
	arquivo.store_string(texto_do_registro)
	arquivo.close()
	return true
