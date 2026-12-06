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


# O roteiro de defesa da praia que os dois testes de ponta a ponta jogam (R1, #118), um pelos comandos
# da partida e o outro pela tela. Aqui só as escolhas, lidas da partida; quem dá o comando é o teste.

## Onde ficam as tropas, em fração do comprimento da rota a partir da entrada.
const FRENTE := 0.55
const ATRAS := 0.7
## Ondas antecipadas assim que o sinalizador delas aparece, e por onde.
const ANTECIPADAS := { 3: &"botao", 6: &"toque_duplo", 9: &"botao" }
## No começo desta onda os arqueiros da rota A (a tropa 2) vão para a rota C.
const ONDA_DA_TRAVESSIA := 5
const TROPA_DA_TRAVESSIA := 2
## Os pontos de torre 1, 2 e 3 alcançam as três rotas; o Ouro inicial paga três torres.
const PONTOS_DE_TORRE := [1, 2, 3]


static func ponto_da_rota(p: Partida, rota: int, fracao: float) -> Vector2:
	var r := p.mapa.rotas[rota]
	return r.ponto_em(r.comprimento * fracao)


## A rota com menos unidades vivas defendendo nela; empate, a de menor índice.
static func rota_mais_fraca(p: Partida) -> int:
	var vivas: Array[int] = []
	vivas.resize(p.mapa.rotas.size())
	vivas.fill(0)
	for tropa in p.tropas.em_campo:
		if not tropa.ponto_de_defesa.esta_no_castelo():
			vivas[tropa.ponto_de_defesa.rota] += tropa.unidades.size()
	var menor := 0
	for rota in vivas.size():
		if vivas[rota] < vivas[menor]:
			menor = rota
	return menor


## A torre de menor nível que a partida deixaria evoluir agora (empate, a construída antes), entre as
## que `pode_tocar` aceita (recebe a `Torre`; vazio aceita todas). Nula se nenhuma.
static func torre_a_evoluir(p: Partida, pode_tocar: Callable = Callable()) -> Torre:
	var escolhida: Torre = null
	for torre in p.torres.construidas:
		if p.recusa_de_evoluir_torre(torre.ponto) != Recusa.NENHUMA:
			continue
		if pode_tocar.is_valid() and not pode_tocar.call(torre):
			continue
		if escolhida == null or torre.nivel < escolhida.nivel:
			escolhida = torre
	return escolhida


## A Comida paga o reforço (o preset 1).
static func cabe_o_reforco(p: Partida) -> bool:
	return p.economia.comida >= Composicao.custo_de(p.tropas.composicao_do_preset(0))


## O reforço alterna: preset, Repetir, preset...
static func reforco_por_repetir(p: Partida) -> bool:
	return p.registro.compras_por_preset > p.registro.compras_por_repetir


## Se a próxima onda é das antecipadas e o pedido seria aceito agora, a origem dele; senão `&""`.
static func antecipacao_agora(p: Partida) -> StringName:
	var seguinte := p.ondas.iniciadas + 1
	if p.ondas.ja_comecou() and ANTECIPADAS.has(seguinte) and p.recusa_de_pedir_onda() == Recusa.NENHUMA:
		return ANTECIPADAS[seguinte]
	return &""
