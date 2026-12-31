class_name Tropas
extends RefCounted
## As tropas do jogador em campo, a última composição comprada e os presets (GDD §5.1 a §5.3), e o
## lugar e o passo de cada unidade no bloco (GDD §5.4). A tropa comprada defende o portão (#252).

## Defesa do castelo (pedido do John, 18/12/2026): até quantos u antes do fim da rota o arqueiro inimigo
## está "na borda" dela. Até 22/12/2026 era o limite para tirar a tropa do castelo (`contra_atacar`); desde
## então o arqueiro em qualquer ponto da rota a tira, e a borda só serve de medida nos testes.
const BORDA_DA_ROTA := 3.0
## Contra-ataque de quem defende uma rota contra o arqueiro que não está nela (na rota vizinha, ou já no castelo):
## só a até isto dela, em u, a pé; o dobro do raio dele (pedido do John, 26/12/2026).
const ALCANCE_FORA_DA_ROTA := 14.0

## Na ordem de criação.
var em_campo: Array[Tropa] = []
## Vazia até a primeira compra.
var ultima_composicao: Array[FichaUnidade] = []
## As evoluções das linhas (#273): a compra sai com a ficha atual de cada unidade. Nula (sistemas
## montados fora da partida, nos testes): a compra usa as fichas dadas.
var evolucoes: EvolucoesDasTropas
## O teto de tropas (GDD §6.6). Nulo (sistemas montados fora da partida, nos testes): sem teto.
var teto: TetoDeTropas

## Cada item é um `Array[FichaUnidade]`. Começa como cópia dos presets da fase.
var _presets: Array = []
var _nomes_dos_presets: Array[String] = []
var _proximo_id_de_tropa := 1
var _proximo_id_de_unidade := 1
var _fase: FichaFase
var _mapa: Mapa
var _formacao: Formacao
var _economia: Economia
var _registro: Registro
var _eventos: Eventos


## A formação, os presets e a velocidade base vêm da fase; o portão, do mapa.
func _init(fase: FichaFase, mapa: Mapa, economia: Economia, registro: Registro, eventos: Eventos) -> void:
	_fase = fase
	_mapa = mapa
	_formacao = Formacao.new(fase)
	_economia = economia
	_registro = registro
	_eventos = eventos
	for preset in fase.presets:
		_presets.append(preset.unidades.duplicate())
		_nomes_dos_presets.append(preset.nome)


## Manda a tropa para o ponto válido mais próximo do toque (GDD §5.3). Ela anda para lá a partir
## de onde está, em bloco: não existe ordem para uma unidade só. Devolve uma `Recusa`.
## A ordem do jogador vale mais que o contra-ataque: o `Combate.soltar_tropa`, que a `Partida` chama em
## seguida, apaga a perseguição e a volta das unidades dela (#280).
func mandar(id_da_tropa: int, ponto: Vector2) -> StringName:
	var tropa := por_id(id_da_tropa)
	if tropa == null:
		return Recusa.TROPA_INEXISTENTE
	definir_ponto(tropa, _mapa.posicao_mais_proxima(ponto))
	tropa.alvo_da_ordem = 0
	tropa.juntar_com = 0
	tropa.ponto_de_volta = null
	_registro.registrar_ordem_de_movimento()
	return Recusa.NENHUMA


## Por que a tropa `id_da_tropa` não pode se juntar à `id_do_destino` agora; `NENHUMA` = pode. Consulta sem efeito,
## a mesma para a ordem e para a tela (os anéis da junção). O destino precisa estar parado no ponto dele, e as duas,
## com quem já está a caminho dele, têm de caber no limite da junção (pedido do John em 26/12/2026).
func recusa_de_juntar(id_da_tropa: int, id_do_destino: int) -> StringName:
	var tropa := por_id(id_da_tropa)
	var destino := por_id(id_do_destino)
	if tropa == null or destino == null or tropa.unidades.is_empty() or destino.unidades.is_empty():
		return Recusa.TROPA_INEXISTENTE
	if tropa == destino:
		return Recusa.MESMA_TROPA
	if tropa.e_heroi() or destino.e_heroi():
		return Recusa.HEROI_NAO_JUNTA
	# Parado no ponto e sem junção própria pendente: quem vai juntar com outra é como se já estivesse em marcha.
	if not esta_no_ponto(destino) or destino.juntar_com != 0:
		return Recusa.TROPA_EM_MARCHA
	if _fase.limite_da_juncao > 0 and _unidades_da_juncao(tropa, destino) > _fase.limite_da_juncao:
		return Recusa.LIMITE_DA_JUNCAO
	return Recusa.NENHUMA


## As vivas das duas e das outras tropas que já estão indo se juntar ao mesmo destino.
func _unidades_da_juncao(tropa: Tropa, destino: Tropa) -> int:
	var total := tropa.unidades.size() + destino.unidades.size()
	for outra in em_campo:
		if outra != tropa and outra.juntar_com == destino.id:
			total += outra.unidades.size()
	return total


## A tropa vai se juntar a outra que está fora, num contra-ataque.
func _espera_o_destino(tropa: Tropa) -> bool:
	var destino := por_id(tropa.juntar_com)
	return destino != null and destino.ponto_de_volta != null


## Onde a tropa defende: o ponto de volta, se ela saiu num contra-ataque.
func _posto(tropa: Tropa) -> Posicao:
	return tropa.ponto_de_volta if tropa.ponto_de_volta != null else tropa.ponto_de_defesa


## Junção (#264): manda a tropa `id_da_tropa` para o ponto do `id_do_destino` e guarda com quem ela vai se
## juntar. Com o destino num contra-ataque, ela vai para o posto dele e o espera voltar (pedido do John em
## 27/12/2026): antes ia para o lugar da luta e podia acabar sozinha ali. Conta como ordem de movimento. Devolve uma `Recusa`.
func juntar(id_da_tropa: int, id_do_destino: int) -> StringName:
	var recusa := recusa_de_juntar(id_da_tropa, id_do_destino)
	if recusa != Recusa.NENHUMA:
		return recusa
	var tropa := por_id(id_da_tropa)
	var destino := por_id(id_do_destino)
	definir_ponto(tropa, _posto(destino))
	# A vaga do próprio destino, não uma livre ao lado: a origem anda direto até ele (sem o desvio
	# lateral que o John viu em 13/12/2026) e some ao chegar.
	if no_mesmo_ponto(destino.ponto_de_defesa, _posto(destino)):
		tropa.vaga = destino.vaga
	tropa.alvo_da_ordem = 0
	tropa.juntar_com = destino.id
	tropa.ponto_de_volta = null
	_registro.registrar_ordem_de_movimento()
	return Recusa.NENHUMA


## No começo do passo: cada tropa que chegou ao ponto do destino da junção passa as unidades para ele e
## sai de campo (avisa com `TROPA_JUNTADA`). Destino morto, fora de campo ou mandado para outro ponto: a junção se
## desfaz e ela fica como está. Destino que saiu dali num contra-ataque: ela o espera voltar.
func juntar_as_que_chegaram() -> void:
	var juntadas: Array[Tropa] = []
	for tropa in em_campo:
		if tropa.juntar_com == 0 or tropa.unidades.is_empty() or not esta_no_ponto(tropa):
			continue
		# Esperava o destino e saiu ela mesma num contra-ataque: a junção fica para a volta.
		if not no_mesmo_ponto(tropa.ponto_de_defesa, _posto(tropa)):
			continue
		var destino := por_id(tropa.juntar_com)
		if (destino == null or destino.unidades.is_empty() or destino.juntar_com != 0
				or not no_mesmo_ponto(_posto(destino), tropa.ponto_de_defesa)):
			tropa.juntar_com = 0
			continue
		if not esta_no_ponto(destino) or not no_mesmo_ponto(destino.ponto_de_defesa, tropa.ponto_de_defesa):
			if destino.ponto_de_volta == null:
				tropa.juntar_com = 0
			continue
		for unidade in tropa.unidades:
			unidade.tropa = destino.id
			destino.unidades.append(unidade)
		destino.tamanho += tropa.unidades.size()
		tropa.unidades.clear()
		juntadas.append(tropa)
		_eventos.emitir(Evento.Tipo.TROPA_JUNTADA, 0, -1, destino.id, tropa.id)
	for tropa in juntadas:
		em_campo.erase(tropa)


## Ordem de ataque (#238): manda a tropa para o ponto de encontro com o inimigo, calculado uma vez,
## agora (`PontoDeEncontro`), e guarda o alvo. Conta como ordem de movimento no registro. Quem chama
## já conferiu que o inimigo existe. Devolve uma `Recusa`.
func atacar(id_da_tropa: int, inimigo: Inimigo) -> StringName:
	var tropa := por_id(id_da_tropa)
	if tropa == null:
		return Recusa.TROPA_INEXISTENTE
	definir_ponto(tropa, PontoDeEncontro.calcular(_mapa, tropa, inimigo, _fase.velocidade_base))
	tropa.alvo_da_ordem = inimigo.id
	tropa.juntar_com = 0
	tropa.ponto_de_volta = null
	_registro.registrar_ordem_de_movimento()
	return Recusa.NENHUMA


## Contra-ataque em bloco (#237, #280; GDD v0.11, §11.4; defesa do castelo, pedido do John, 18/12/2026; na
## rota, pedido do John, 21/12/2026: "se uma unidade é acionada no contra-ataque, todos devem ir juntos e depois
## voltar"): atingida uma `unidade` de longe pelo arqueiro `atirador`, a tropa dela sai inteira, na hora, até
## onde ele está (ele para para atirar), e guarda o ponto para onde volta (`Tropa.ponto_de_volta`). Não é
## ordem do jogador e não conta no registro. Não sai: a tropa em marcha ou com junção pendente (a não ser que
## espere no posto a volta do destino), a que já saiu
## atrás de outro (o primeiro vale até acabar), a sem corpo a corpo vivo que bloqueie e a que tem unidade em
## luta corpo a corpo (a defesa vem primeiro). A `unidade` atingida tem de estar viva, mas pode ser um
## arqueiro da tropa. Parada numa rota, só contra o arqueiro perseguível (`vale_perseguir`: na mesma rota,
## ou perto dela); no castelo, contra o que invadiu a área dele ou está em qualquer ponto da rota. Mudou em
## 26/12/2026, pedido do John ("melhore tudo", sobre quem leva flechas sem reagir): o herói no castelo também sai,
## e a tropa na rota sai contra o arqueiro perto na vizinha; antes, os dois ficavam. Mudou em 22/12/2026, pedido do John ("se ele estiver na rota, mesmo que seja na
## borda, e uma tropa no raio do castelo, a tropa fica tomando dano sem reagir"): antes, da rota, só contra o que
## estava a até `BORDA_DA_ROTA` u do fim dela; o arqueiro alcança 7 u e acertava de mais longe sem resposta. Devolve se ela saiu; quem chama
## solta os vínculos dela (`Combate.soltar_tropa`).
func contra_atacar(unidade: Unidade, atirador: Inimigo) -> bool:
	var tropa := por_id(unidade.tropa)
	if tropa == null or unidade.vida <= 0.0:
		return false
	if (tropa.juntar_com != 0 and not _espera_o_destino(tropa)) or tropa.ponto_de_volta != null or not esta_no_ponto(tropa):
		return false
	var no_castelo := tropa.ponto_de_defesa.esta_no_castelo()
	if no_castelo:
		if atirador.fora_da_rota:
			return false
	elif not vale_perseguir(tropa, atirador):
		return false
	var quem_bloqueia := false
	for da_tropa in tropa.unidades:
		if da_tropa.alvo != 0:
			return false
		if da_tropa.vida > 0.0 and da_tropa.ficha.e_corpo_a_corpo() and da_tropa.ficha.bloqueio >= 1:
			quem_bloqueia = true
	if not quem_bloqueia:
		return false
	var volta := tropa.ponto_de_defesa.copia()
	definir_ponto(tropa, _onde_esta(atirador))
	tropa.alvo_da_ordem = atirador.id
	tropa.ponto_de_volta = volta
	return true


## O ponto de defesa onde está o arqueiro: na rota dele, ou o mais próximo, se passou do fim dela.
func _onde_esta(atirador: Inimigo) -> Posicao:
	if atirador.s > _mapa.rotas[atirador.rota].comprimento:
		return _mapa.posicao_mais_proxima(_mapa.ponto_no_caminho(atirador.rota, atirador.s))
	return Posicao.na_rota(atirador.rota, atirador.s)


## Fim do contra-ataque em bloco: a tropa que saiu atrás de um arqueiro volta ao ponto de antes quando ele não
## está mais em campo (`inimigo_por_id`: os inimigos em campo) ou, saída de uma rota, deixou de valer
## (`vale_perseguir`), e nenhuma unidade dela está em luta corpo a corpo. Enquanto ele vale, ela o segue:
## parada (chegou, ou parou nos inimigos do caminho, `parar_diante_de_inimigos`), sem ninguém em luta, e ele longe
## do ponto dela, o ponto passa a ser onde ele está.
## Sem ordem do jogador nem registro.
## Mudou em 22/12/2026, pedido do John ("se tem inimigo tem que matar antes de avançar"): antes, na volta o
## `ponto_de_volta` era esquecido na hora e a tropa voltava sem parar; depois ele fica guardado (com
## `alvo_da_ordem` 0) até ela chegar, e a volta também para nos inimigos do caminho (`parar_diante_de_inimigos`);
## parada no caminho e sem luta, ela retoma a volta.
## Mudou em 23/12/2026, pedido do John ("cavalaria inimiga avançou mesmo estando com parte em combate"): sem corpo
## a corpo vivo que bloqueie, a tropa não persegue mais (GDD §11.4) e volta; antes, morto o último, os arqueiros
## seguiam sozinhos atrás do arqueiro inimigo. Ter uma unidade como presa de um inimigo também é luta: ela não
## sai enquanto ele a ataca.
func voltar_ao_ponto(inimigo_por_id: Dictionary) -> void:
	var presas: Dictionary = {}
	for inimigo: Inimigo in inimigo_por_id.values():
		if inimigo.presa != 0:
			presas[inimigo.presa] = true
	for tropa in em_campo:
		if tropa.ponto_de_volta == null:
			continue
		var em_luta := false
		for unidade in tropa.unidades:
			if unidade.alvo != 0 or presas.has(unidade.id):
				em_luta = true
		if em_luta:
			continue
		var arqueiro: Inimigo = inimigo_por_id.get(tropa.alvo_da_ordem)
		var da_rota := not tropa.ponto_de_volta.esta_no_castelo()
		if arqueiro == null or _raio_de_quem_bloqueia(tropa) < 0.0 or (da_rota and not vale_perseguir(tropa, arqueiro)):
			tropa.alvo_da_ordem = 0
			if not _mesma_posicao(tropa.ponto_de_defesa, tropa.ponto_de_volta):
				definir_ponto(tropa, tropa.ponto_de_volta)
			elif esta_no_ponto(tropa):
				tropa.ponto_de_volta = null
		elif esta_no_ponto(tropa):
			var onde := _onde_esta(arqueiro)
			if _mapa.distancia_a_pe(tropa.ponto_de_defesa, onde) > _fase.contato_corpo_a_corpo:
				definir_ponto(tropa, onde)


## A tropa a caminho no contra-ataque (`Tropa.ponto_de_volta`) não atravessa os inimigos (pedido do John,
## 22/12/2026: "passou entre a infantaria; deve acontecer a distribuição uniforme entre os inimigos"): com um
## inimigo em campo ao alcance dela (o maior raio do corpo a corpo vivo que bloqueia, a pé), ela para onde está
## e luta, e o combate divide as unidades entre eles. Acabada a luta, ela segue atrás do arqueiro ou volta
## (`voltar_ao_ponto`). A ordem do jogador continua inviolável: só vale para o contra-ataque.
## Mudou em 22/12/2026, pedido do John ("se tem inimigo tem que matar antes de avançar, mesmo que seja todos no
## mesmo indivíduo; o mesmo vale para o jogador, exceto com ordem prioritária"; o inimigo ignora a tropa com
## ordem, opção A): antes, só na ida e medido do centro da tropa; depois, também na volta, e também o corpo a
## corpo ao alcance de qualquer unidade viva dela; o já bloqueado por outra tropa não a para (`_inimigo_ao_alcance`). Parada, ela entra no combate e os inimigos a enxergam.
## Mudou em 23/12/2026, pedido do John: a tropa só com arqueiros vivos também para, diante do corpo a corpo inimigo
## que alcança uma unidade dela; antes ela seguia, e ele passava.
func parar_diante_de_inimigos(inimigos: Array[Inimigo]) -> void:
	for tropa in em_campo:
		if tropa.ponto_de_volta == null or tropa.unidades.is_empty() or esta_no_ponto(tropa):
			continue
		# Sem quem bloqueie, o limite fica negativo: só para quem alcança uma unidade dela.
		if _inimigo_ao_alcance(tropa, inimigos, _raio_de_quem_bloqueia(tropa) + Mapa.FOLGA_DO_ALCANCE):
			definir_ponto(tropa, tropa.posicao)
			tropa.posicao = tropa.ponto_de_defesa.copia()


## O maior raio do corpo a corpo vivo da tropa que bloqueia; -1 se não tem nenhum.
static func _raio_de_quem_bloqueia(tropa: Tropa) -> float:
	var raio := -1.0
	for unidade in tropa.unidades:
		if unidade.vida > 0.0 and unidade.ficha.e_corpo_a_corpo() and unidade.ficha.bloqueio >= 1:
			raio = maxf(raio, unidade.ficha.raio)
	return raio


## Algum dos `inimigos` livres (sem bloqueador) vai lutar com a tropa se ela parar onde está: a até `limite` a
## pé da posição dela, onde o combate o bloqueia; ou, corpo a corpo, com uma unidade viva dela ao raio dele (em linha
## reta e a pé, pela conta de `Presas._a_pe_cabe`), que ele toma como presa e que revida. O arqueiro inimigo perto
## só de uma unidade não conta: ele não a toma como presa, e a tropa ficaria parada sem lutar.
func _inimigo_ao_alcance(tropa: Tropa, inimigos: Array[Inimigo], limite: float) -> bool:
	var centro := _mapa.ponto_de(tropa.posicao)
	for inimigo in inimigos:
		if inimigo.bloqueador != 0:
			continue
		var onde := _mapa.posicao_do(inimigo)
		var a_pe := _mapa.distancia_a_pe(tropa.posicao, onde)
		if a_pe <= limite:
			return true
		if inimigo.ficha.a_distancia:
			continue
		# Sem quem bloqueie, só para por quem vai atacá-la: quem já ataca outra tropa fica com a presa dele.
		if limite < 0.0 and inimigo.presa != 0 and not tropa.unidades.any(func(u: Unidade) -> bool: return u.id == inimigo.presa):
			continue
		# A posição real, como em `Presas`: quem saiu da rota pode estar longe do ponto dela.
		var ponto := _mapa.ponto_do(inimigo)
		var do_inimigo := inimigo.ficha.raio + Mapa.FOLGA_DO_ALCANCE
		for unidade in tropa.unidades:
			if unidade.vida <= 0.0 or unidade.pos.distance_to(ponto) > do_inimigo:
				continue
			if a_pe - unidade.pos.distance_to(centro) <= do_inimigo:
				return true
	return false


## As duas posições são exatamente o mesmo lugar (a mesma rota e o mesmo `s`, ou o mesmo ponto no castelo).
static func _mesma_posicao(a: Posicao, b: Posicao) -> bool:
	if a.rota != b.rota:
		return false
	if a.esta_no_castelo():
		return a.ponto.is_equal_approx(b.ponto)
	return is_equal_approx(a.s, b.s)


## O arqueiro `inimigo`, em campo, vale como alvo do contra-ataque de uma unidade da `tropa` (#280): o ponto que
## ela defende (o de volta, se já saiu) é numa rota (não no castelo) e ele está no caminho dele, na mesma rota ou,
## desde 26/12/2026 (pedido do John), a até `ALCANCE_FORA_DA_ROTA` u desse ponto, a pé. Fora disso a perseguição
## acaba e a tropa volta.
func vale_perseguir(tropa: Tropa, inimigo: Inimigo) -> bool:
	var ponto := _posto(tropa)
	if ponto.esta_no_castelo() or inimigo.fora_da_rota:
		return false
	if inimigo.rota == ponto.rota and inimigo.s <= _mapa.rotas[ponto.rota].comprimento:
		return true
	return _mapa.distancia_a_pe(ponto, _mapa.posicao_do(inimigo)) <= ALCANCE_FORA_DA_ROTA


func quantidade_de_presets() -> int:
	return _presets.size()


func nome_do_preset(indice: int) -> String:
	if indice < 0 or indice >= _nomes_dos_presets.size():
		return ""
	return _nomes_dos_presets[indice]


func tem_preset(indice: int) -> bool:
	return indice >= 0 and indice < _presets.size()


## Um preset que ainda não guarda tropa nenhuma (a partida começa assim, GDD §5.1). Falso se o
## índice não existe.
func preset_vazio(indice: int) -> bool:
	return tem_preset(indice) and _presets[indice].is_empty()


## Vazia se o índice não existe.
func composicao_do_preset(indice: int) -> Array[FichaUnidade]:
	var lista: Array[FichaUnidade] = []
	if tem_preset(indice):
		lista.assign(_presets[indice])
	return lista


## Guarda cópia; quem chama já validou o índice e a lista.
func guardar_preset(indice: int, unidades: Array[FichaUnidade]) -> void:
	_presets[indice] = unidades.duplicate()


## Troca a composição de um preset, se o índice existe e a lista vale. Devolve uma `Recusa`.
func salvar_preset(indice: int, unidades: Array[FichaUnidade]) -> StringName:
	if not tem_preset(indice):
		return Recusa.PRESET_INVALIDO
	if not Composicao.e_valida(unidades):
		return Recusa.TROPA_INVALIDA
	guardar_preset(indice, unidades)
	return Recusa.NENHUMA


## Compra uma tropa montada pelo jogador (GDD §5.1). Devolve uma `Recusa`.
func comprar(unidades: Array[FichaUnidade]) -> StringName:
	if not Composicao.e_valida(unidades):
		return Recusa.TROPA_INVALIDA
	return _comprar(unidades, &"montagem")


## Compra o preset de índice `indice`; índice que não existe ou composição inválida é
## preset inválido, e preset sem unidades é preset vazio. Devolve uma `Recusa`.
func comprar_preset(indice: int) -> StringName:
	if preset_vazio(indice):
		return Recusa.PRESET_VAZIO
	var unidades := composicao_do_preset(indice)
	if not Composicao.e_valida(unidades):
		return Recusa.PRESET_INVALIDO
	return _comprar(unidades, &"preset")


## Compra de novo a última composição comprada, como compra por Repetir: a tela chama quando a
## montagem que Repetir carregou é comprada sem mudança (#203). Devolve uma `Recusa`.
func comprar_a_ultima() -> StringName:
	if not tem_ultima():
		return Recusa.SEM_TROPA_ANTERIOR
	# A última saiu de uma compra, mas `criar` também é chamada direto (nos testes).
	if not Composicao.e_valida(ultima_composicao):
		return Recusa.TROPA_INVALIDA
	return _comprar(ultima_composicao, &"repetir")


## Quantas unidades de tropa estão vivas em campo; o herói não conta (GDD §6.6).
func unidades_em_campo() -> int:
	var total := 0
	for tropa in em_campo:
		for unidade in tropa.unidades:
			if unidade.vida > 0.0 and not unidade.ficha.heroi:
				total += 1
	return total


## Quantas unidades ainda cabem em campo (`TetoDeTropas.SEM_LIMITE` sem teto).
func vagas_no_teto() -> int:
	var limite := teto.atual() if teto != null else 0
	return maxi(limite - unidades_em_campo(), 0) if limite > 0 else TetoDeTropas.SEM_LIMITE


## Quem chama já conferiu a lista. Confere o teto de tropas e o saldo; aceita, paga, cria a tropa no portão com o ponto
## de defesa no portão (a menor vaga livre entre as que esperam ali, #252), põe as unidades nos lugares
## do bloco, conta e avisa. Devolve uma `Recusa`.
func _comprar(unidades: Array[FichaUnidade], origem: StringName) -> StringName:
	if evolucoes != null:
		unidades = evolucoes.atuais(unidades)
	if unidades.size() > vagas_no_teto():
		return Recusa.TETO_DE_TROPAS
	var custo := Composicao.custo_de(unidades)
	if not _economia.pode_pagar_comida(custo):
		return Recusa.SEM_COMIDA
	var pagou := _economia.pagar_comida(custo)
	assert(pagou, "o saldo foi conferido antes: cobre o custo")
	var portao := Posicao.no_castelo(_mapa.portao)
	var tropa := criar(unidades, portao)
	definir_ponto(tropa, portao)
	colocar_no_lugar(tropa)
	_registro.registrar_compra(unidades, origem, custo)
	_eventos.emitir(Evento.Tipo.TROPA_CRIADA, 0, -1, tropa.id)
	return Recusa.NENHUMA


## Cria a tropa e as suas unidades e guarda cópia da lista como última composição (a do herói, #277,
## não: `guardar_como_ultima` falso). A tropa defende o lugar onde nasce; para outro ponto,
## `definir_ponto`. Guarda cópia da posição.
func criar(unidades: Array[FichaUnidade], posicao: Posicao, guardar_como_ultima: bool = true) -> Tropa:
	var tropa := Tropa.new()
	tropa.id = _proximo_id_de_tropa
	_proximo_id_de_tropa += 1
	tropa.posicao = posicao.copia()
	tropa.ponto_de_defesa = posicao.copia()
	for ficha in unidades:
		var unidade := Unidade.new()
		unidade.id = _proximo_id_de_unidade
		_proximo_id_de_unidade += 1
		unidade.ficha = ficha
		unidade.vida = ficha.vida
		unidade.tropa = tropa.id
		tropa.unidades.append(unidade)
	tropa.tamanho = unidades.size()
	em_campo.append(tropa)
	if guardar_como_ultima:
		ultima_composicao = unidades.duplicate()
	return tropa


func tem_ultima() -> bool:
	return not ultima_composicao.is_empty()


## Nulo se não existe.
func por_id(id: int) -> Tropa:
	for tropa in em_campo:
		if tropa.id == id:
			return tropa
	return null


## Dá um ponto de defesa à tropa e escolhe a vaga dela nesse ponto: a menor livre, e que cabe ali
## (`_vaga_cabe`), entre as tropas que defendem o mesmo ponto. As outras não trocam de vaga. Quem continua no mesmo
## ponto fica com a vaga, a não ser que outra tropa já a ocupe (a recém-criada, por exemplo). Quem espera para se
## juntar a ela não ocupa vaga.
func definir_ponto(tropa: Tropa, ponto: Posicao) -> void:
	var mesmo_ponto := no_mesmo_ponto(tropa.ponto_de_defesa, ponto)
	tropa.ponto_de_defesa = ponto.copia()
	var ocupadas: Dictionary = {}
	var vizinhas: Array[Tropa] = []
	for outra in em_campo:
		if outra != tropa and outra.juntar_com != tropa.id and no_mesmo_ponto(outra.ponto_de_defesa, ponto):
			ocupadas[outra.vaga] = true
			vizinhas.append(outra)
	if not mesmo_ponto or ocupadas.has(tropa.vaga) or not _vaga_cabe(tropa, ponto, tropa.vaga) \
			or _em_cima_de_outra(ponto, tropa.vaga, vizinhas):
		tropa.vaga = _vaga_livre(tropa, ponto, ocupadas, vizinhas)


## A menor vaga livre que cabe no ponto e não fica em cima de outra tropa; no castelo, quando atrás não há
## mais nenhuma, as da frente (negativas). Se nada serve, a menor livre que cabe; se nem isso, a menor livre.
func _vaga_livre(tropa: Tropa, ponto: Posicao, ocupadas: Dictionary, vizinhas: Array[Tropa]) -> int:
	var maximo := _formacao.vagas_na_altura(_mapa.limites.size.y) + ocupadas.size()
	var em_ordem: Array = range(maximo) + range(-1, -maximo, -1)
	var que_cabe: Variant = null
	for vaga: int in em_ordem:
		if ocupadas.has(vaga) or not _vaga_cabe(tropa, ponto, vaga):
			continue
		if not _em_cima_de_outra(ponto, vaga, vizinhas):
			return vaga
		if que_cabe == null:
			que_cabe = vaga
	if que_cabe != null:
		return que_cabe
	var livre := 0
	while ocupadas.has(livre):
		livre += 1
	return livre


## O castelo fora do grupo do portão: ali as vagas são conferidas com o muro e entre si. Nas rotas e no portão, que
## têm a arrumação deles, não.
func _no_campo_do_castelo(ponto: Posicao) -> bool:
	return ponto.esta_no_castelo() and not no_mesmo_ponto(ponto, Posicao.no_castelo(_mapa.portao))


## Onde fica, no campo do castelo, o centro da fileira da frente de quem ocupa a `vaga` do `ponto`.
func _centro_da_vaga(ponto: Posicao, vaga: int) -> Vector2:
	var eixos := Formacao.eixos(ponto, _mapa)
	return Formacao.no_mapa(_mapa.ponto_de(ponto), eixos[0], eixos[1], _formacao.deslocamento_da_vaga(vaga))


## No campo do castelo, a vaga cabe se a tropa inteira fica dentro do muro (pedido do John, 23/12/2026: a tropa da
## vaga do lado ficava fora dele, perto da curva). A vaga 0 é o próprio ponto pedido e vale sempre. Nas rotas e no
## portão cabem todas, sem as da frente.
func _vaga_cabe(tropa: Tropa, ponto: Posicao, vaga: int) -> bool:
	if vaga == 0:
		return true
	if not _no_campo_do_castelo(ponto):
		return vaga > 0
	var eixos := Formacao.eixos(ponto, _mapa)
	var centro := _centro_da_vaga(ponto, vaga)
	var postos := PackedInt32Array()
	for unidade in tropa.unidades:
		postos.append(Formacao.posto_da_linha(unidade.ficha))
	for local in _formacao.lugares_por_linha(postos):
		if not _mapa.dentro_do_castelo(Formacao.no_mapa(centro, eixos[0], eixos[1], local)):
			return false
	return true


## No campo do castelo, a vaga cai em cima de uma das vizinhas: "o mesmo ponto" aceita toques diferentes, e a vaga
## parte do ponto de cada tropa, então duas vagas diferentes podem dar quase no mesmo lugar.
func _em_cima_de_outra(ponto: Posicao, vaga: int, vizinhas: Array[Tropa]) -> bool:
	if not _no_campo_do_castelo(ponto):
		return false
	var centro := _centro_da_vaga(ponto, vaga)
	for outra in vizinhas:
		if _no_campo_do_castelo(outra.ponto_de_defesa) \
				and centro.distance_to(_centro_da_vaga(outra.ponto_de_defesa, outra.vaga)) < _formacao.altura_do_bloco():
			return true
	return false


## Do mesmo tipo (as duas na mesma rota, ou as duas no castelo) e a menos de
## `distancia_do_mesmo_ponto` da formação, a pé.
func no_mesmo_ponto(a: Posicao, b: Posicao) -> bool:
	if a.rota != b.rota:
		return false
	return _mapa.distancia_a_pe(a, b) < _formacao.distancia_do_mesmo_ponto()


## Centro da fileira da frente da tropa no mapa: o ponto da posição atual dela mais o
## deslocamento da vaga. Os eixos são os da posição atual, então o bloco acompanha a rota.
func ancora(tropa: Tropa) -> Vector2:
	var na_fila := _lugar_na_fila(tropa)
	if na_fila != null:
		return _mapa.ponto_de(na_fila)
	var eixos := Formacao.eixos(tropa.posicao, _mapa)
	return Formacao.no_mapa(_mapa.ponto_de(tropa.posicao), eixos[0], eixos[1], _deslocamento_da_vaga(tropa))


## Numa rota estreita (decisão #232), a vaga da tropa parada num ponto de rota fica na própria rota,
## seguindo o caminho dela, e as que não cabem, abaixo, no campo do castelo: `Formacao.s_da_vaga_na_rota`. Em marcha, o bloco vai com ela, sem recuo
## (`_deslocamento_da_vaga`). Fora desse caso, null.
func _lugar_na_fila(tropa: Tropa) -> Posicao:
	if not _formacao.em_fila_na_rota() or tropa.ponto_de_defesa.esta_no_castelo() or tropa.posicao.esta_no_castelo():
		return null
	if not esta_no_ponto(tropa):
		return null
	var rota := tropa.posicao.rota
	var s := _formacao.s_da_vaga_na_rota(tropa.posicao.s, tropa.vaga, _mapa.comprimento_ate_o_portao(rota))
	if s <= _mapa.rotas[rota].comprimento:
		return Posicao.na_rota(rota, s)
	# Abaixo do fim da rota: no campo do castelo, no caminho até o portão.
	return Posicao.no_castelo(_mapa.ponto_no_caminho(rota, s))


## Para quem espera no portão (o ponto de defesa é "o mesmo ponto" do portão, a regra que agrupa as
## vagas), as fileiras crescem para a frente, rumo às rotas, porque atrás fica o castelo (#252). Vale para
## a comprada e para a mandada de volta ao portão. Numa rota, nunca fora dela (decisão #232):
## `deslocamento_da_vaga_na_rota`. Em outro ponto do castelo, para trás, como sempre.
func _deslocamento_da_vaga(tropa: Tropa) -> Vector2:
	if no_mesmo_ponto(tropa.ponto_de_defesa, Posicao.no_castelo(_mapa.portao)):
		return _formacao.deslocamento_da_vaga_no_portao(tropa.vaga, _mapa)
	if not tropa.ponto_de_defesa.esta_no_castelo():
		# Em fila, a vaga só vale parada no ponto (`_lugar_na_fila`); em marcha o bloco anda sem recuo,
		# senão as vagas altas ficariam dentro do castelo, ou à frente da tropa e depois atrás dela.
		if _formacao.em_fila_na_rota():
			return Vector2.ZERO
		return _formacao.deslocamento_da_vaga_na_rota(tropa.vaga)
	# A vaga da frente só vale no castelo: na rota, ela levaria a tropa rumo ao inimigo.
	if tropa.vaga < 0 and not tropa.posicao.esta_no_castelo():
		return Vector2.ZERO
	return _formacao.deslocamento_da_vaga(tropa.vaga)


## Onde está cada unidade da tropa, na ordem de `tropa.unidades`. O bloco é calculado pelas
## unidades que existem agora.
func lugares(tropa: Tropa) -> PackedVector2Array:
	var na_fila := _lugar_na_fila(tropa)
	var eixos := Formacao.eixos(tropa.posicao if na_fila == null else na_fila, _mapa)
	var centro := ancora(tropa)
	var pontos := PackedVector2Array()
	var postos := PackedInt32Array()
	for unidade in tropa.unidades:
		postos.append(Formacao.posto_da_linha(unidade.ficha))
	for local in _formacao.lugares_por_linha(postos):
		pontos.append(Formacao.no_mapa(centro, eixos[0], eixos[1], local))
	return pontos


## Põe as unidades da tropa nos seus lugares do bloco, sem caminhar: é onde elas nascem.
func colocar_no_lugar(tropa: Tropa) -> void:
	var pontos := lugares(tropa)
	for i in tropa.unidades.size():
		tropa.unidades[i].pos = pontos[i]


## Um passo de movimento das unidades, depois do das tropas (`inimigo_por_id`: o índice do passo). Com
## alvo vivo, a unidade anda em linha reta até o contato com ele. Senão, anda para o seu lugar no bloco. O
## lugar anda junto com a tropa, e a unidade é pelo menos tão rápida quanto a tropa; sem alvo e fora do lugar
## ela se reagrupa mais rápido (fator da fase), senão quem ficou para trás nunca alcançaria o bloco em
## movimento.
func mover_unidades(inimigo_por_id: Dictionary) -> void:
	for tropa in em_campo:
		var pontos := lugares(tropa)
		for i in tropa.unidades.size():
			var unidade := tropa.unidades[i]
			var passo := unidade.ficha.velocidade * _fase.velocidade_base * Relogio.DURACAO_DO_PASSO
			if inimigo_por_id.has(unidade.alvo):
				unidade.pos = Mapa.aproximar(unidade.pos, _mapa.ponto_do(inimigo_por_id[unidade.alvo]), passo, _fase.contato_corpo_a_corpo)
			else:
				unidade.pos = Mapa.aproximar(unidade.pos, pontos[i], passo * _fase.fator_de_reagrupamento)


## Tira das tropas as unidades sem vida e as devolve, na ordem das tropas e das unidades.
func retirar_mortas() -> Array[Unidade]:
	var mortas: Array[Unidade] = []
	for tropa in em_campo:
		var da_tropa: Array[Unidade] = []
		for unidade in tropa.unidades:
			if unidade.vida <= 0.0:
				da_tropa.append(unidade)
		for unidade in da_tropa:
			tropa.unidades.erase(unidade)
		mortas.append_array(da_tropa)
	return mortas


## Tira de campo as tropas que ficaram sem unidades e as devolve. Não há reforço (GDD §5.1), e
## a vaga delas fica livre para a próxima tropa mandada ao mesmo ponto.
func retirar_vazias() -> Array[Tropa]:
	var vazias: Array[Tropa] = []
	for tropa in em_campo:
		if tropa.unidades.is_empty():
			vazias.append(tropa)
	for tropa in vazias:
		em_campo.erase(tropa)
	return vazias


func esta_no_ponto(tropa: Tropa) -> bool:
	return tropa.esta_no_ponto(_mapa)


## Um passo de movimento (GDD §5.2): cada tropa fora do ponto de defesa anda o que a sua
## velocidade dá, sem passar do destino. Ela não para por inimigo nenhum: a ordem é inviolável
## (#142, opção C). Devolve as que chegaram neste passo.
func mover() -> Array[Tropa]:
	var chegaram: Array[Tropa] = []
	for tropa in em_campo:
		if tropa.unidades.is_empty() or esta_no_ponto(tropa):
			continue
		var distancia := tropa.velocidade() * _fase.velocidade_base * Relogio.DURACAO_DO_PASSO
		tropa.posicao = _mapa.andar(tropa.posicao, tropa.ponto_de_defesa, distancia)
		if esta_no_ponto(tropa):
			tropa.posicao = tropa.ponto_de_defesa.copia()
			chegaram.append(tropa)
			_eventos.emitir(Evento.Tipo.TROPA_CHEGOU, 0, -1, tropa.id)
	return chegaram
