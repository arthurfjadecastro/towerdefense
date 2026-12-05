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
