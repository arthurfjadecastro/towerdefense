class_name Combate
extends RefCounted
## Combate (GDD §11 e §2.6): um bloqueador por inimigo, as ajudantes, a herança e a troca do
## bloqueio, o excedente que para e ataca (decisão #64, em `Presas`), os arqueiros dos dois lados
## (§11.4, em `Arqueiros`) e a ordem do jogador, que encerra o combate da tropa (§11.5). Só a tropa
## parada no ponto de defesa luta: a em marcha está fora do combate (`_medir`). Muda o que é de
## combate (alvo, bloqueador, presa, mira, espera, vida e a posição de quem sai do caminho) e
## resolve as mortes; as unidades andam até o alvo pelas `Tropas`. A `Partida` chama as etapas na
## ordem do passo.

var _mapa: Mapa
var _fase: FichaFase
var _economia: Economia
var _registro: Registro
var _eventos: Eventos
var _presas: Presas
var _passagens: Passagens
var _arqueiros: Arqueiros
## O acúmulo do passo, o mesmo dos `Projeteis`: as flechas que chegam já estão nele quando os golpes
## corpo a corpo entram, e `trocar_golpes` aplica tudo junto.
var _dano: DanoDoPasso


func _init(mapa: Mapa, fase: FichaFase, economia: Economia, registro: Registro, eventos: Eventos, dano: DanoDoPasso) -> void:
	_dano = dano
	_mapa = mapa
	_fase = fase
	_economia = economia
	_registro = registro
	_eventos = eventos
	_presas = Presas.new(mapa, fase, registro)
	_passagens = Passagens.new(mapa, registro)
	_arqueiros = Arqueiros.new(mapa, fase)


## As decisões de combate do passo, com as posições do começo dele, uma fase por linha na ordem em
## que valem: bloquear todo inimigo livre vem antes de concentrar (a ajuda), e bloqueio vale mais
## que presa (a presa vem depois).
func decidir_bloqueios(tropas: Tropas, inimigos: Array[Inimigo], indices: IndicesDoPasso) -> void:
	_soltar_pendurados(inimigos, indices)
	_acompanhar_perseguicoes(tropas, indices.inimigo_por_id)
	var medidas := _medir(tropas, inimigos, indices.inimigo_por_id)
	_bloquear_livres(medidas, indices.inimigo_por_id)
	_distribuir_ajuda(medidas, inimigos)
	_presas.escolher(medidas, indices.unidade_por_id, inimigos)
	_arqueiros.mirar(medidas, inimigos, indices.unidade_por_id, tropas)
	_passagens.acompanhar(medidas)


## A perseguição de cada unidade que contra-ataca (#280; GDD v0.11, §11.4), com as posições do começo do
## passo. O arqueiro que não vale mais (morto, chegado ao portão, fora do caminho, de outra rota ou além do
## fim da rota: `Tropas.vale_perseguir`) encerra a perseguição, e a unidade passa a voltar ao lugar dela
## (`Unidade.voltando`). Em contato com ele, sem alvo: se ele não tem bloqueador, ela o bloqueia; se já
## tem (outra chegou antes), ela ajuda. Antes de medir os livres, para o arqueiro bloqueado já sair deles.
func _acompanhar_perseguicoes(tropas: Tropas, inimigo_por_id: Dictionary) -> void:
	for tropa in tropas.em_campo:
		for unidade in tropa.unidades:
			if unidade.contra_ataque == 0:
				continue
			var arqueiro: Inimigo = inimigo_por_id.get(unidade.contra_ataque)
			if arqueiro == null or not tropas.vale_perseguir(tropa, arqueiro):
				unidade.contra_ataque = 0
				unidade.voltando = true
			elif unidade.alvo == 0 and MedidasDoPasso.em_contato(_fase, unidade, _mapa.ponto_do(arqueiro)):
				if arqueiro.bloqueador == 0:
					_bloquear(arqueiro, unidade)
				else:
					unidade.alvo = arqueiro.id


## O que não muda no passo, medido uma vez (as decisões rodam em todo passo com todas as tropas e
## todos os inimigos): as tropas paradas no ponto de defesa, as unidades delas que podem bloquear e
## o maior raio entre elas, e os inimigos livres; a distância de cada par (tropa, livre), na
## primeira consulta. A tropa em marcha (fora do ponto de defesa, a recém-comprada também) não entra:
## é aqui, num lugar só, que ela fica fora do combate (#142 e #145; decidido no #156, opção A).
## Nenhuma etapa da decisão a vê, então ninguém a bloqueia nem a toma como presa, e ela não bloqueia,
## não ajuda nem atira (GDD v0.11, §7.3 e §11.5; #280); os vínculos que ela tinha a ordem já desfez
## (`soltar_tropa`). Só o arqueiro inimigo a alcança: ele mira as unidades em marcha no raio dele, por
## fora das medidas (`Arqueiros.mirar`, #264). Chegando, ela entra na decisão do passo seguinte. A torre
## é exceção (#156): não olha tropa e continua atirando em quem passa por ela.
## A unidade que persegue um arqueiro (`Unidade.contra_ataque`, #280) também fica fora das aptas: não
## bloqueia nem ajuda, está dedicada a ele (o revide de sempre continua valendo para ela).
func _medir(tropas: Tropas, inimigos: Array[Inimigo], inimigo_por_id: Dictionary) -> MedidasDoPasso:
	var grupos: Array[MedidasDoPasso.Grupo] = []
	var alvos: Dictionary = {}
	for tropa in tropas.em_campo:
		# O alvo da ordem de ataque que já morreu sai dela (#238).
		if tropa.alvo_da_ordem != 0 and not inimigo_por_id.has(tropa.alvo_da_ordem):
			tropa.alvo_da_ordem = 0
		if tropa.unidades.is_empty() or not tropas.esta_no_ponto(tropa):
			continue
		if tropa.alvo_da_ordem != 0:
			alvos[tropa.alvo_da_ordem] = true
		var grupo := MedidasDoPasso.Grupo.new(tropa, _mapa)
		for unidade in tropa.unidades:
			if _pode_bloquear(unidade) and unidade.contra_ataque == 0 and not _e_bloqueadora(unidade, inimigo_por_id):
				grupo.aptas.append(unidade)
				grupo.raio_das_aptas = maxf(grupo.raio_das_aptas, unidade.ficha.raio)
		grupos.append(grupo)
	# Sem tropa parada ninguém escolhe entre os livres: nem a ordem nem as medidas valem o custo.
	# As fases rodam assim mesmo, para soltar o que ficou (a presa, a mira, o alcance do registro).
	if grupos.is_empty():
		return MedidasDoPasso.new(_mapa, grupos, _com_bloqueador(inimigos, false))
	return MedidasDoPasso.new(_mapa, grupos, _alvos_primeiro(_do_mais_avancado(inimigos, false), alvos))


## Os alvos das ordens de ataque das tropas paradas vêm antes dos outros livres, na mesma ordem entre
## si (#238): é assim que a tropa que chegou ao ponto de encontro bloqueia o alvo, e não o mais
## avançado. Sem ordem de ataque, a lista volta como veio.
static func _alvos_primeiro(livres: Array[Inimigo], alvos: Dictionary) -> Array[Inimigo]:
	if alvos.is_empty():
		return livres
	var primeiro: Array[Inimigo] = []
	var depois: Array[Inimigo] = []
	for inimigo in livres:
		if alvos.has(inimigo.id):
			primeiro.append(inimigo)
		else:
			depois.append(inimigo)
	primeiro.append_array(depois)
	return primeiro


## Decide quem bloqueia quem (GDD §11.3): os inimigos livres, do mais avançado para o menos, ficam
## cada um com a unidade mais próxima entre as que podem bloqueá-lo. A ajudante também pode: ela
## larga o inimigo que ajudava, porque bloquear todo inimigo livre vem antes de concentrar. O
## bloqueado para de andar já neste passo, mesmo com o bloqueador longe. O inimigo com presa
## continua livre até aqui: quem o alcança o bloqueia, e o alcance de quem saiu do caminho vale pela
## posição real dele e pelo caminho a pé (`MedidasDoPasso`).
func _bloquear_livres(medidas: MedidasDoPasso, por_id: Dictionary) -> void:
	var grupos := medidas.grupos
	var n := grupos.size()
	if n == 0:
		return
	for j in medidas.livres.size():
		var inimigo := medidas.livres[j]
		var ponto := _mapa.ponto_do(inimigo)
		var escolhida: Unidade = null
		var menor := INF
		for i in n:
			var grupo := grupos[i]
			if grupo.aptas.is_empty() or medidas.minimos[j * n + i] > grupo.raio_das_aptas + Mapa.FOLGA_DO_ALCANCE:
				continue
			if not medidas.ao_alcance(j, i, grupo.raio_das_aptas):
				continue
			for unidade in grupo.aptas:
				# Quem já foi escolhida neste passo não está mais livre.
				if _e_bloqueadora(unidade, por_id):
					continue
				if unidade.ficha.raio < grupo.raio_das_aptas and not medidas.ao_alcance(j, i, unidade.ficha.raio):
					continue
				var distancia := unidade.pos.distance_to(ponto)
				if distancia < menor or (distancia == menor and _vem_antes(unidade, escolhida)):
					escolhida = unidade
					menor = distancia
		if escolhida != null:
			_bloquear(inimigo, escolhida)


## Desempate de quem bloqueia, à mesma distância [C]: a livre antes da ajudante (que teria de
## largar o alvo); entre iguais, a de menor id.
static func _vem_antes(unidade: Unidade, escolhida: Unidade) -> bool:
	var livre := unidade.alvo == 0
	var escolhida_livre := escolhida.alvo == 0
	if livre != escolhida_livre:
		return livre
	return unidade.id < escolhida.id


## Ajuda (GDD §11.3): a unidade corpo a corpo que continua livre depois dos bloqueios bate num
## inimigo bloqueado ao alcance da tropa dela [C], sem virar a bloqueadora. Mudou em 14/12/2026,
## pedido do John (#264, combate distribuído): antes, todas iam no bloqueado mais avançado
## ("concentrar vários no mesmo alvo"); depois, cada uma vai no bloqueado ao alcance com menos
## atacantes (bloqueador e ajudantes, de qualquer tropa), empate, o mais avançado; assim as ajudantes
## se dividem. Sem limite de ajudantes por inimigo ("sem limite de unidades por área").
func _distribuir_ajuda(medidas: MedidasDoPasso, inimigos: Array[Inimigo]) -> void:
	# Ordenados e contados só se alguma tropa tem quem ajudar.
	var bloqueados: Array[Inimigo] = []
	var atacantes: Dictionary = {}
	var preparado := false
	for grupo in medidas.grupos:
		var livres: Array[Unidade] = []
		for unidade in grupo.aptas:
			if unidade.alvo == 0:
				livres.append(unidade)
		if livres.is_empty():
			continue
		if not preparado:
			bloqueados = _do_mais_avancado(inimigos, true)
			atacantes = _atacantes_por_inimigo(medidas)
			preparado = true
		if bloqueados.is_empty():
			return
		# Os ao alcance de cada raio, medidos uma vez por tropa.
		var ao_alcance: Dictionary = {}
		for unidade in livres:
			var raio := unidade.ficha.raio
			if not ao_alcance.has(raio):
				ao_alcance[raio] = _ao_alcance(medidas, grupo, bloqueados, raio)
			var alvo := _com_menos_atacantes(ao_alcance[raio], atacantes)
			if alvo != null:
				unidade.alvo = alvo.id
				atacantes[alvo.id] = atacantes.get(alvo.id, 0) + 1


## Quantas unidades das tropas paradas têm cada inimigo como alvo (bloqueador ou ajudante).
static func _atacantes_por_inimigo(medidas: MedidasDoPasso) -> Dictionary:
	var atacantes: Dictionary = {}
	for grupo in medidas.grupos:
		for unidade in grupo.tropa.unidades:
			if unidade.alvo != 0:
				atacantes[unidade.alvo] = atacantes.get(unidade.alvo, 0) + 1
	return atacantes


## Os de `bloqueados` (do mais avançado para o menos) ao alcance da tropa pelo `raio`, na mesma ordem.
static func _ao_alcance(medidas: MedidasDoPasso, grupo: MedidasDoPasso.Grupo, bloqueados: Array[Inimigo], raio: float) -> Array[Inimigo]:
	var lista: Array[Inimigo] = []
	for inimigo in bloqueados:
		if medidas.ao_alcance_de(grupo, inimigo, raio):
			lista.append(inimigo)
	return lista


## O de menos atacantes; empate, o primeiro da lista (o mais avançado). Nulo com a lista vazia.
static func _com_menos_atacantes(candidatos: Array[Inimigo], atacantes: Dictionary) -> Inimigo:
	var escolhido: Inimigo = null
	var menor := 0
	for inimigo in candidatos:
		var n: int = atacantes.get(inimigo.id, 0)
		if escolhido == null or n < menor:
			escolhido = inimigo
			menor = n
	return escolhido


## Disparo dos arqueiros (GDD §11.4, em `Arqueiros`), depois do movimento e junto com o das torres,
## contra a mira decidida com os bloqueios.
func disparar_arqueiros(tropas: Tropas, inimigos: Array[Inimigo], projeteis: Projeteis, indices: IndicesDoPasso) -> void:
	_arqueiros.disparar(tropas, inimigos, projeteis, indices)


## Um passo de quem está fora do caminho (decisão #64): até a presa ou de volta ao caminho.
func mover_inimigos_fora_da_rota(inimigos: Array[Inimigo], indices: IndicesDoPasso) -> void:
	_presas.mover(inimigos, indices.unidade_por_id)


## Troca de golpes do passo (GDD §11.5 a §11.7). A espera de todos diminui, em combate ou fora
## dele. Primeiro o revide. Bate quem tem par (a unidade, o seu alvo; o inimigo, o seu bloqueador
## ou, sem ele, a sua presa), está em contato com ele e tem a espera zerada; todo golpe acerta. O
## dano entra no acúmulo do passo, depois das flechas que já chegaram, e só é descontado depois que
## todos bateram (`DanoDoPasso`): dois que se matam no mesmo passo morrem os dois.
func trocar_golpes(inimigos: Array[Inimigo], indices: IndicesDoPasso) -> void:
	var unidades := indices.unidades
	var inimigo_por_id := indices.inimigo_por_id
	var unidade_por_id := indices.unidade_por_id
	for unidade in unidades:
		unidade.espera = maxi(0, unidade.espera - 1)
	for inimigo in inimigos:
		inimigo.espera = maxi(0, inimigo.espera - 1)
	# Tropas com corpo a corpo vivo: o arqueiro delas não bloqueia quem o alcança (opção B do John).
	var com_corpo_a_corpo: Dictionary = {}
	for unidade in unidades:
		if unidade.vida > 0.0 and unidade.ficha.e_corpo_a_corpo():
			com_corpo_a_corpo[unidade.tropa] = true
	_revidar(inimigos, unidade_por_id, com_corpo_a_corpo)
	for unidade in unidades:
		var alvo: Inimigo = inimigo_por_id.get(unidade.alvo)
		# O arqueiro que bloqueia não golpeia: atira no que segura (`Arqueiros`), com o ataque e o
		# intervalo de sempre (GDD §5.6).
		if alvo != null and unidade.espera == 0 and not unidade.ficha.a_distancia and MedidasDoPasso.em_contato(_fase, unidade, _mapa.ponto_do(alvo)):
			_dano.somar_dano(alvo, Dano.por_golpe(unidade.ficha.ataque, alvo.defesa), Fonte.de_unidade(unidade.ficha))
			unidade.espera = Relogio.passos_de(unidade.ficha.intervalo)
	for inimigo in inimigos:
		# O bloqueado bate só no bloqueador; a presa só existe sem bloqueador.
		var alvo: Unidade = unidade_por_id.get(inimigo.bloqueador if inimigo.bloqueador != 0 else inimigo.presa)
		if alvo != null and inimigo.espera == 0 and MedidasDoPasso.em_contato(_fase, alvo, _mapa.ponto_do(inimigo)):
			_dano.somar_dano_na_unidade(alvo, Dano.por_golpe(inimigo.ataque, alvo.ficha.defesa), inimigo.ficha.linha)
			inimigo.espera = Relogio.passos_de(inimigo.ficha.intervalo)
	_dano.aplicar(inimigos, unidades)


## Revide [C]: a unidade corpo a corpo livre que é presa de um inimigo em contato com ela passa a
## bloqueá-lo no passo do contato, mesmo fora do alcance da tropa: ninguém apanha parado sem
## responder. Se mais de um encosta nela no mesmo passo, ela fica com o mais avançado (menor
## falta até o portão; empate, menor id), como no bloqueio (#105).
## O arqueiro alcançado também (GDD §5.6: "Alcançado, vira o bloqueador daquele inimigo, que passa
## a contar como bloqueado"; decidido no #146, opção B): é este o momento em que ele bloqueia, só
## o inimigo que o alcançou, um por vez, como qualquer bloqueador. Ele não entra na distribuição
## de bloqueios (`_pode_bloquear`, bloqueio 0 na ficha), não avança e continua atirando
## (`Arqueiros`). Com vários encostados no mesmo passo, fica com o de menor id, a mesma regra da
## mira do alcançado [C]: em geral, o que ele já mirava; quando não é (a mira olha o contato no
## começo do passo, e o revide, depois do movimento), a mira passa para o que ele bloqueia no
## passo seguinte.
## Mudou em 12/12/2026, pedido do John (#264; opção B): o arqueiro só bloqueia quem o alcançou quando a
## tropa dele não tem mais corpo a corpo vivo (`com_corpo_a_corpo`, ids das tropas que têm). Com corpo a
## corpo vivo, quem o alcançou bate nele sem ficar bloqueado e ele continua atirando, até a infantaria
## ou a cavalaria bloquear.
func _revidar(inimigos: Array[Inimigo], unidade_por_id: Dictionary, com_corpo_a_corpo: Dictionary = {}) -> void:
	var encostados: Array[Inimigo] = []
	var nos_arqueiros: Array[Inimigo] = []
	for inimigo in inimigos:
		if inimigo.bloqueador != 0 or inimigo.presa == 0:
			continue
		var presa: Unidade = unidade_por_id.get(inimigo.presa)
		if presa == null or presa.alvo != 0 or not MedidasDoPasso.em_contato(_fase, presa, _mapa.ponto_do(inimigo)):
			continue
		if _pode_bloquear(presa):
			encostados.append(inimigo)
		elif _e_arqueiro_vivo(presa) and not com_corpo_a_corpo.has(presa.tropa):
			nos_arqueiros.append(inimigo)
	if encostados.size() > 1:
		encostados = _do_mais_avancado(encostados, false)
	# Os do arqueiro, na ordem dos ids; as presas das duas listas são outras.
	encostados.append_array(nos_arqueiros)
	for inimigo in encostados:
		var presa: Unidade = unidade_por_id[inimigo.presa]
		if presa.alvo != 0:
			continue
		_bloquear(inimigo, presa)


## Quem tem vida zerada sai antes da chegada: morrer no passo em que chegaria não tira vida.
## Primeiro os inimigos, depois as unidades e, por fim, as tropas que ficaram vazias. É o único
## lugar que conta mortes, seja qual for a via que zerou a vida: pela fonte do último dano.
func resolver_mortes(tropas: Tropas, inimigos: Array[Inimigo]) -> void:
	var mortos: Array[Inimigo] = []
	for inimigo in inimigos:
		if inimigo.vida <= 0.0:
			mortos.append(inimigo)
	for inimigo in mortos:
		inimigos.erase(inimigo)
		_soltar_quem_o_atacava(tropas, inimigo)
		var comida := Inimigos.comida_do_abate(_fase, inimigo.ficha, inimigo.onda)
		_economia.receber_abate(comida, inimigo.ficha.ouro_por_abate)
		_registro.registrar_abate_por_fonte(inimigo.fonte_do_ultimo_dano)
		_eventos.emitir(Evento.Tipo.INIMIGO_MORREU, inimigo.id, inimigo.rota, maxi(0, comida))
	for unidade in tropas.retirar_mortas():
		_passar_o_bloqueio(tropas, inimigos, unidade)
		# O herói (#277) não tem retorno nem é unidade perdida da linha: a queda dele é do `Heroi`.
		if not unidade.ficha.heroi:
			_economia.receber_retorno(Economia.parte_de(unidade.ficha.custo_comida, _fase.retorno_por_unidade_morta))
			_registro.registrar_unidade_perdida(unidade.ficha.linha, unidade.linha_do_ultimo_dano)
		_eventos.emitir(Evento.Tipo.UNIDADE_MORREU, 0, -1, unidade.id)
	for tropa in tropas.retirar_vazias():
		Passagens.esquecer_tropa(inimigos, tropa.id)
		_eventos.emitir(Evento.Tipo.TROPA_ELIMINADA, 0, -1, tropa.id)


## Quem chegou ao portão ao alcance de uma tropa parada que nunca o bloqueou passou por ela
## (registro do bloqueio, em `Passagens`).
func contar_chegadas(tropas: Tropas, chegaram: Array[Inimigo]) -> void:
	_passagens.contar_chegadas(tropas, chegaram)


## O inimigo saiu (morreu): quem o bloqueava ou ajudava fica sem alvo e volta para o seu lugar.
func _soltar_quem_o_atacava(tropas: Tropas, inimigo: Inimigo) -> void:
	for tropa in tropas.em_campo:
		for unidade in tropa.unidades:
			if unidade.alvo == inimigo.id:
				unidade.alvo = 0


## A ordem do jogador encerra o combate da tropa na hora (GDD §11.2 e §11.5; decisões #66 e #129:
## a retirada sempre funciona): as unidades ficam sem alvo, os inimigos que elas bloqueavam ficam
## livres, quem tinha unidade dela como presa a esquece e ela sai do registro do bloqueio de todos
## (`Passagens.esquecer_tropa`). Daí até chegar ela está em marcha, fora do combate (`_medir`).
## Nada mais: sem lentidão, ataque de oportunidade, custo ou recarga, a espera de cada um não é
## mexida e a flecha no ar segue o voo (GDD §11.7). A ordem para onde ela já está também encerra o
## combate, que volta na decisão seguinte, com quem estiver no raio (#143, opção B). Chamada depois
## de as `Tropas` darem o ponto novo. Apaga também a perseguição e a volta do contra-ataque das unidades
## (#280): a ordem do jogador vale mais, e elas seguem a tropa como qualquer unidade sem alvo.
func soltar_tropa(tropa: Tropa, inimigos: Array[Inimigo]) -> void:
	# Chaves inteiras, só consultadas.
	var da_tropa: Dictionary = {}
	for unidade in tropa.unidades:
		da_tropa[unidade.id] = true
		unidade.alvo = 0
		unidade.contra_ataque = 0
		unidade.voltando = false
	for inimigo in inimigos:
		if da_tropa.has(inimigo.bloqueador):
			inimigo.bloqueador = 0
		if da_tropa.has(inimigo.presa):
			inimigo.presa = 0
	Passagens.esquecer_tropa(inimigos, tropa.id)


## Herança (GDD §11.3): morta a bloqueadora, a ajudante do inimigo mais próxima dele em linha
## reta (empate, menor id) vira a bloqueadora no mesmo passo, e ele não fica um passo livre. A
## espera dela continua. Sem ajudante, ele fica livre.
func _passar_o_bloqueio(tropas: Tropas, inimigos: Array[Inimigo], morta: Unidade) -> void:
	for inimigo in inimigos:
		if inimigo.bloqueador != morta.id:
			continue
		var ponto := _mapa.ponto_do(inimigo)
		var herdeira: Unidade = null
		var menor := INF
		for tropa in tropas.em_campo:
			for unidade in tropa.unidades:
				if unidade.alvo != inimigo.id:
					continue
				var distancia := unidade.pos.distance_to(ponto)
				if distancia < menor or (distancia == menor and unidade.id < herdeira.id):
					herdeira = unidade
					menor = distancia
		inimigo.bloqueador = 0
		if herdeira != null:
			_bloquear(inimigo, herdeira)


## O vínculo de bloqueio (GDD §11.3), escrito dos dois lados num lugar só: a unidade bate nele e
## ele bate só nela, para onde está e esquece a presa (bloqueio vale mais). Bloqueado por ela, ele
## não conta passagem pela tropa dela (`Passagens`).
static func _bloquear(inimigo: Inimigo, unidade: Unidade) -> void:
	unidade.alvo = inimigo.id
	inimigo.bloqueador = unidade.id
	inimigo.presa = 0
	Passagens.encerrar(inimigo, unidade)


## Guarda contra vínculo pendurado: a unidade cujo alvo não está mais entre os inimigos fica
## livre, e o inimigo cujo bloqueador não está mais em campo também. A ajudante de um inimigo que
## ficou sem bloqueador também fica livre: só se ajuda contra inimigo bloqueado.
func _soltar_pendurados(inimigos: Array[Inimigo], indices: IndicesDoPasso) -> void:
	for inimigo in inimigos:
		if inimigo.bloqueador != 0 and not indices.unidade_por_id.has(inimigo.bloqueador):
			inimigo.bloqueador = 0
	for unidade in indices.unidades:
		if unidade.alvo == 0:
			continue
		var alvo: Inimigo = indices.inimigo_por_id.get(unidade.alvo)
		if alvo == null or alvo.bloqueador == 0:
			unidade.alvo = 0


## Só bloqueia (e só ajuda) quem está vivo e tem capacidade de bloqueio (GDD §5.6). Não é o mesmo
## que `FichaUnidade.e_corpo_a_corpo`: quem não atira e tem `bloqueio` 0 mede a pé e não bloqueia.
func _pode_bloquear(unidade: Unidade) -> bool:
	return unidade.vida > 0.0 and unidade.ficha.bloqueio >= 1


## Vivo e atira: o arqueiro do jogador. Ele só bloqueia no revide (`_revidar`), que confere o
## contato com quem o alcançou.
static func _e_arqueiro_vivo(unidade: Unidade) -> bool:
	return unidade.vida > 0.0 and unidade.ficha.a_distancia


## Uma unidade segura um inimigo por vez (todas as fichas do Marco 1 têm bloqueio 0 ou 1). Ter
## alvo não basta: a ajudante tem alvo e não é a bloqueadora dele.
static func _e_bloqueadora(unidade: Unidade, inimigo_por_id: Dictionary) -> bool:
	var alvo: Inimigo = inimigo_por_id.get(unidade.alvo)
	return alvo != null and alvo.bloqueador == unidade.id


## Os inimigos sem bloqueador (ou, com `bloqueados`, só os que têm), do mais avançado para o
## menos (`Mapa.do_mais_avancado`).
func _do_mais_avancado(inimigos: Array[Inimigo], bloqueados: bool) -> Array[Inimigo]:
	return _mapa.do_mais_avancado(_com_bloqueador(inimigos, bloqueados))


## Os mesmos, na ordem da lista.
static func _com_bloqueador(inimigos: Array[Inimigo], bloqueados: bool) -> Array[Inimigo]:
	var lista: Array[Inimigo] = []
	for inimigo in inimigos:
		if (inimigo.bloqueador != 0) == bloqueados:
			lista.append(inimigo)
	return lista
