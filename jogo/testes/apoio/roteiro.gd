## Roda uma partida com ações marcadas por passo, sem tela: serve para testes reproduzíveis.


## Cada ação é `{ "passo": int, "fazer": Callable }`; a `Callable` recebe a partida. Antes de
## cada passo `n`, chama as ações marcadas para `n`, na ordem da lista; depois avança o passo.
## Para ao rodar `passos` passos ou quando a partida terminar.
static func rodar(partida: Partida, passos: int, acoes: Array[Dictionary]) -> void:
	for n in passos:
		if partida.estado != Partida.Estado.EM_CURSO:
			return
		for acao in acoes:
			if acao["passo"] == n:
				acao["fazer"].call(partida)
		partida.avancar_passo()


## Replay: roda a partida do zero repetindo a lista de comandos gravada, cada um no passo dele, até
## ela terminar ou rodar `limite` passos. Cada comando tem de ser aceito de novo. `ficha_de`
## recebe o id de uma unidade (texto) e devolve a ficha.
static func repetir_comandos(teste: GutTest, partida: Partida, comandos: Array[Comando], limite: int, ficha_de: Callable) -> void:
	var proximo := 0
	for n in limite:
		while proximo < comandos.size() and comandos[proximo].passo == n:
			var comando := comandos[proximo]
			teste.assert_eq(_executar(partida, comando, ficha_de), Recusa.NENHUMA, comando.como_texto())
			proximo += 1
		if partida.estado != Partida.Estado.EM_CURSO:
			break
		partida.avancar_passo()
	teste.assert_eq(proximo, comandos.size(), "todos os comandos foram repetidos")


static func _executar(p: Partida, comando: Comando, ficha_de: Callable) -> StringName:
	var d := comando.dados
	match comando.nome:
		&"chamar_primeira_onda":
			return p.chamar_primeira_onda()
		&"antecipar_onda":
			return p.antecipar_onda(d["origem"])
		&"comprar_tropa":
			match d["origem"]:
				&"repetir":
					return p.repetir_ultima_tropa()
				&"preset":
					return p.comprar_preset(d["preset"])
			return p.comprar_tropa(_fichas(d["unidades"], ficha_de))
		&"salvar_preset":
			return p.salvar_preset(d["preset"], _fichas(d["unidades"], ficha_de))
		&"mover_bandeira":
			return p.mover_bandeira(Vector2(d["x"], d["y"]))
		&"mover_tropa":
			return p.mover_tropa(d["tropa"], Vector2(d["x"], d["y"]))
		&"construir_torre":
			return p.construir_torre(d["ponto"])
		&"evoluir_torre":
			return p.evoluir_torre(d["ponto"])
		&"desistir":
			return p.desistir()
	return &"comando_desconhecido"


static func _fichas(ids: String, ficha_de: Callable) -> Array[FichaUnidade]:
	var lista: Array[FichaUnidade] = []
	for id in ids.split(","):
		lista.append(ficha_de.call(id))
	return lista
