class_name AvulsosDaOnda
extends RefCounted
## Os inimigos avulsos de uma onda (pedido do John em 30/12/2026): entre um pelotão e o seguinte vêm 1, 2 ou 3 inimigos
## soltos, para dar a sensação de que a todo momento tem inimigo chegando. São além dos inimigos da onda. Regra pura, sem
## estado nem sorteio (as quantidades se revezam): a mesma partida se repete igual.

## Os revezamentos: em que ponto do intervalo até o pelotão seguinte da rota entra cada avulso. Três (dois separados e, mais
## atrás, um sozinho), um e dois. Nas três rotas ao mesmo tempo, cada uma está num deles.
const REVEZAMENTO: Array[Array] = [[0.3, 0.42, 0.7], [0.5], [0.35, 0.65]]
const MAXIMO_POR_INTERVALO := 3


## Os avulsos da onda de número `numero` com estes `blocos` (`BlocosDaOnda.calcular`), que começa ou recomeça no passo
## `inicio`. `volta`: 0 no tempo da onda; de 1 em diante, as repetições com o chefe vivo. Cada um é de um tipo comum da
## rota (nunca o chefe), em rodízio, marcha na velocidade do pelotão da frente, para o padrão não se desfazer no caminho, e
## tem um bloco só dele.
static func calcular(onda: FichaOnda, numero: int, blocos: Array[BlocoDaOnda], duracao: float, inicio: int, volta: int = 0) -> Array[EntradaDeOnda]:
	var lista: Array[EntradaDeOnda] = []
	var por_rota := {}
	for bloco in blocos:
		por_rota[bloco.rota] = int(por_rota.get(bloco.rota, 0)) + 1
	var da_volta := blocos.size() * MAXIMO_POR_INTERVALO
	for b in blocos.size():
		var bloco := blocos[b]
		var grupos := _grupos_comuns(onda, bloco.rota)
		if grupos.is_empty():
			continue
		var intervalo := duracao / int(por_rota[bloco.rota])
		var vez := bloco.ordem_na_rota + volta * int(por_rota[bloco.rota])
		var pontos: Array = REVEZAMENTO[(numero + bloco.rota + vez) % REVEZAMENTO.size()]
		for a in pontos.size():
			var entrada := EntradaDeOnda.new()
			entrada.avulso = true
			entrada.rende_ouro = onda.avulsos_rendem_ouro and volta == 0
			entrada.onda = numero
			entrada.bloco = blocos.size() + volta * da_volta + b * MAXIMO_POR_INTERVALO + a
			entrada.grupo = grupos[(numero + vez + a) % grupos.size()]
			entrada.ficha = onda.grupos[entrada.grupo].inimigo
			entrada.rota = bloco.rota
			entrada.velocidade_de_marcha = bloco.velocidade
			entrada.passo = inicio + Relogio.passos_de(bloco.instante + float(pontos[a]) * intervalo)
			lista.append(entrada)
	return lista


static func _grupos_comuns(onda: FichaOnda, rota: int) -> Array[int]:
	var lista: Array[int] = []
	for g in onda.grupos.size():
		var grupo := onda.grupos[g]
		if grupo.rota == rota and grupo.quantidade > 0 and not grupo.inimigo.chefe:
			lista.append(g)
	return lista
