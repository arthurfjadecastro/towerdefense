class_name Versao
extends RefCounted

const CAMINHO_COMMIT := "res://compartilhado/versao/commit.txt"


static func formatar(versao: String, commit: String) -> String:
	var limpo := commit.strip_edges()
	if limpo.is_empty():
		limpo = "dev"
	return "v%s · %s" % [versao, limpo]


static func atual() -> String:
	var versao: String = ProjectSettings.get_setting("application/config/version")
	var commit := ""
	if FileAccess.file_exists(CAMINHO_COMMIT):
		commit = FileAccess.get_file_as_string(CAMINHO_COMMIT)
	return formatar(versao, commit)
