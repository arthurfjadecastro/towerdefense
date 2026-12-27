class_name Partida
extends RefCounted
## A partida (GDD §3.4, §10 e §12). Raiz do estado: cria os sistemas, avança um passo fixo por
## vez chamando as etapas deles na ordem, e repassa os comandos. Cada regra mora no seu sistema.

enum Estado { EM_CURSO, VITORIA, DERROTA }

var fase: FichaFase
var mapa: Mapa
var relogio: Relogio
var registro: Registro
var estado := Estado.EM_CURSO
## As do castelo; os testes e a tela leem e escrevem por aqui.
var vidas: int:
	get:
		return castelo.vidas
	set(valor):
		castelo.vidas = valor
## Só os vivos, na ordem de criação; sempre a mesma lista (a tela guarda a referência).
var inimigos: Array[Inimigo]:
	get:
		return _inimigos.vivos
## Não entra mais inimigo. Com ondas, vem delas a cada passo; sem ondas, quem alimenta avisa.
var entrada_encerrada := false
## Comandos de jogo aceitos, na ordem. Pausa e velocidade não entram: não mudam o resultado.
var comandos: Array[Comando] = []
var ondas: Ondas
var economia: Economia
var tropas: Tropas
var torres: Torres
var combate: Combate
## As flechas em voo, das torres e dos arqueiros.
var projeteis: Projeteis
## As pedras da catapulta em voo (#275).
var pedras: Pedras
var castelo: Castelo
## O herói e a volta dele pelo Favor (#277).
var heroi: Heroi
## O nível de cada linha de tropa e as fichas evoluídas (#273).
var evolucoes: EvolucoesDasTropas
## O teto de tropas e as ampliações dele (GDD §6.6).
var teto: TetoDeTropas
## Era do castelo (#272, GDD §8), que as evoluções da torre podem exigir; mora no castelo. Os testes
## de tela escrevem por aqui para pular a obra.
var era: int:
	get:
		return castelo.era
	set(valor):
		castelo.era = valor
## O que a tela precisa saber que aconteceu; os sistemas emitem nela.
var eventos: Eventos

var _inimigos: Inimigos
var _indices := IndicesDoPasso.new()


func _init(ficha_da_fase: FichaFase) -> void:
	fase = ficha_da_fase
	mapa = Mapa.new(ficha_da_fase)
	relogio = Relogio.new()
	eventos = Eventos.new(relogio)
	registro = Registro.new(mapa.rotas.size())
	economia = Economia.new(ficha_da_fase.comida_inicial, ficha_da_fase.ouro_inicial, registro)
	economia.favor = ficha_da_fase.favor_inicial
	tropas = Tropas.new(ficha_da_fase, mapa, economia, registro, eventos)
	evolucoes = EvolucoesDasTropas.new(ficha_da_fase, economia, registro, eventos)
	tropas.evolucoes = evolucoes
	teto = TetoDeTropas.new(ficha_da_fase, registro)
	tropas.teto = teto
	var dano := DanoDoPasso.new(registro)
	combate = Combate.new(mapa, ficha_da_fase, economia, registro, eventos, dano)
	projeteis = Projeteis.new(mapa, dano)
	pedras = Pedras.new(mapa, dano)
	torres = Torres.new(ficha_da_fase, mapa, economia, projeteis, registro, eventos, pedras)
	castelo = Castelo.new(ficha_da_fase, mapa, registro, eventos)
	_inimigos = Inimigos.new(mapa, ficha_da_fase, registro, eventos)
	ondas = Ondas.new(ficha_da_fase, economia, registro, eventos)
	heroi = Heroi.new(ficha_da_fase, mapa, relogio, tropas, economia, registro, eventos)


## Nem vitória nem derrota ainda.
func em_curso() -> bool:
	return estado == Estado.EM_CURSO


## Pergunta ao relógio quantos passos rodar e roda. Devolve quantos rodou.
func avancar(delta_real: float) -> int:
	var rodados := 0
	for _i in relogio.consumir(delta_real):
		if not em_curso():
			break
		avancar_passo()
		rodados += 1
	return rodados


func avancar_passo() -> void:
	if not em_curso():
		return
	castelo.avancar_obra()
	_etapa_de_ondas()
	economia.renda_da_partida(relogio.passo, ondas.inicio_da_primeira(), fase.renda_de_comida_por_segundo, fase.renda_de_ouro_por_segundo, fase.renda_de_favor_por_segundo)
	# As junções (#264) antes dos índices do passo: a tropa que se juntou já não está em campo.
	tropas.juntar_as_que_chegaram()
	# Antes da decisão de bloqueios: a tropa do contra-ataque que encontra inimigos no caminho para e já
	# entra na decisão deste passo.
	tropas.parar_diante_de_inimigos(inimigos)
	# Daqui até as mortes ninguém cria nem tira inimigo ou unidade: os índices valem para todas as
	# etapas de combate do passo.
	_indices.montar(tropas, inimigos)
	combate.decidir_bloqueios(tropas, inimigos, _indices)
	torres.escolher_alvos(inimigos)
	_inimigos.mover()
	combate.mover_inimigos_fora_da_rota(inimigos, _indices)
	tropas.mover()
	tropas.mover_unidades(_indices.inimigo_por_id)
	torres.disparar(_indices)
	combate.disparar_arqueiros(tropas, inimigos, projeteis, _indices)
	# As flechas que chegam entram no dano do passo, aplicado junto com os golpes.
	var chegaram := projeteis.avancar(_indices)
	_avisar_as_flechadas(chegaram)
	pedras.avancar(inimigos)
	combate.trocar_golpes(inimigos, _indices)
	combate.resolver_mortes(tropas, inimigos)
	heroi.avancar()
	_inimigos.enfurecer()
	# Depois das mortes, como a do Heitor: quem morreu neste passo não volta.
	_inimigos.regenerar()
	# Depois das mortes: o arqueiro morto neste passo não puxa ninguém.
	_contra_atacar(chegaram)
	_voltar_ao_ponto()
	combate.contar_chegadas(tropas, castelo.receber_chegadas(inimigos))
	# O fim de fase acontece dentro do passo: o evento leva o passo atual, e o registro, os passos
	# rodados. `relogio.passo + 1` é o valor que `relogio.contar_passo()` vai dar logo abaixo.
	_conferir_fim_de_fase(relogio.passo + 1)
	relogio.contar_passo()


## Cada flecha de inimigo que chega numa unidade vira um evento, para a tela mostrar de onde vem. O
## atirador que já morreu sai como 0; a rota dele ficou guardada na flecha.
func _avisar_as_flechadas(chegaram: Array[Projetil]) -> void:
	for projetil in chegaram:
		if projetil.lado_do_alvo != FichaUnidade.Lado.JOGADOR:
			continue
		var atirador: int = projetil.atirador if _indices.inimigo_por_id.has(projetil.atirador) else 0
		var unidade: Unidade = _indices.unidade_por_id.get(projetil.alvo)
		eventos.emitir(Evento.Tipo.UNIDADE_ATINGIDA_DE_LONGE, atirador, projetil.rota_do_atirador, projetil.alvo, unidade.tropa)


## Contra-ataque em bloco (#237, #280; pedido do John, 21/12/2026): atingida por flecha de arqueiro inimigo
## vivo, a tropa da unidade sai inteira até ele (`Tropas.contra_atacar`). Não é comando do jogador. Roda
## depois das mortes do passo: o atirador tem de estar vivo em campo.
func _contra_atacar(chegaram: Array[Projetil]) -> void:
	for projetil in chegaram:
		if projetil.lado_do_alvo != FichaUnidade.Lado.JOGADOR:
			continue
		var atirador: Inimigo = _indices.inimigo_por_id.get(projetil.atirador)
		var unidade: Unidade = _indices.unidade_por_id.get(projetil.alvo)
		if atirador == null or not inimigos.has(atirador) or unidade == null:
			continue
		if tropas.contra_atacar(unidade, atirador):
			combate.soltar_tropa(tropas.por_id(unidade.tropa), inimigos)


## A tropa que saiu atrás de um arqueiro o segue e volta ao ponto dela quando ele acaba (`Tropas`).
func _voltar_ao_ponto() -> void:
	var em_campo: Dictionary = {}
	for inimigo in inimigos:
		em_campo[inimigo.id] = inimigo
	tropas.voltar_ao_ponto(em_campo)


func criar_inimigo(ficha: FichaUnidade, rota: int, onda: int = 0) -> Inimigo:
	if not em_curso():
		return null
	return _inimigos.criar(ficha, rota, onda)


## Um comando por linha: é o que a comparação de partidas roteirizadas confere.
func comandos_como_texto() -> String:
	var linhas: Array[String] = []
	for comando in comandos:
		linhas.append(comando.como_texto())
	return "\n".join(linhas)


## Devolve os eventos acumulados desde a última chamada e esvazia a lista.
func recolher_eventos() -> Array[Evento]:
	return eventos.recolher()


## Estrelas só na vitória (GDD §3.4).
func estrelas() -> int:
	if estado != Estado.VITORIA:
		return 0
	return castelo.estrelas()


## Sai do menu de pausa, por isso vale também com o relógio em pausa. Devolve uma `Recusa`.
func desistir() -> StringName:
	if not em_curso():
		return Recusa.PARTIDA_ENCERRADA
	comandos.append(Comando.new(relogio.passo, &"desistir"))
	_terminar(Estado.DERROTA, relogio.passo)
	return Recusa.NENHUMA


## A primeira onda só começa por comando (GDD §3, item 3). Devolve uma `Recusa`.
func chamar_primeira_onda() -> StringName:
	return _comandar(&"chamar_primeira_onda", ondas.chamar_primeira.bind(relogio.passo))


## Começa já a próxima onda, somando com as que estão em campo (GDD §3.1). `origem` é
## `&"botao"` ou `&"toque_duplo"`. Devolve uma `Recusa`.
func antecipar_onda(origem: StringName = &"botao") -> StringName:
	return _comandar(&"antecipar_onda", ondas.antecipar.bind(relogio.passo, origem == &"toque_duplo"), { "origem": origem })


## Começa a primeira onda ou, depois dela, antecipa a próxima: o mesmo pedido do sinalizador e do
## botão, conforme o momento. `origem`: `&"botao"` ou `&"toque_duplo"`. Devolve uma `Recusa`.
func pedir_onda(origem: StringName = &"botao") -> StringName:
	if ondas.ja_comecou():
		return antecipar_onda(origem)
	return chamar_primeira_onda()


## A recusa que `pedir_onda` daria agora, sem fazer nada (para a tela mostrar no botão).
func recusa_de_pedir_onda() -> StringName:
	var recusa := _recusa_de_momento()
	if recusa != Recusa.NENHUMA:
		return recusa
	if ondas.ja_comecou():
		return ondas.recusa_de_antecipar(relogio.passo)
	return ondas.recusa_de_chamar_primeira()


## Compra uma tropa montada pelo jogador (GDD §5.1). Devolve uma `Recusa`.
func comprar_tropa(unidades: Array[FichaUnidade]) -> StringName:
	return _comandar(&"comprar_tropa", tropas.comprar.bind(unidades), _dados_da_compra.bind(&"montagem"))


## Compra o preset de índice `indice` (GDD §5.1). Devolve uma `Recusa`.
func comprar_preset(indice: int) -> StringName:
	return _comandar(&"comprar_tropa", tropas.comprar_preset.bind(indice), _dados_da_compra.bind(&"preset", { "preset": indice }))


## Troca a composição de um preset. A pausa só deixa ver o mapa e o HUD (D6), então não vale
## nela. Entra nos comandos porque muda o que as compras seguintes fazem.
func salvar_preset(indice: int, unidades: Array[FichaUnidade]) -> StringName:
	var dados := func() -> Dictionary: return { "preset": indice, "unidades": _ids_em_texto(unidades) }
	return _comandar(&"salvar_preset", tropas.salvar_preset.bind(indice, unidades), dados)


## Cópia da última tropa comprada (vazia antes da primeira compra), sem comprar nada: é o que Repetir
## carrega na montagem (#203). A compra vem depois, pelo botão de comprar.
func ultima_tropa() -> Array[FichaUnidade]:
	return evolucoes.atuais(tropas.ultima_composicao)


## Compra de novo a última tropa comprada; conta como compra por Repetir. A tela chama quando a
## montagem que Repetir carregou é comprada sem mudança (mudada, é `comprar_tropa`), como faz com o
## preset intacto. Devolve uma `Recusa`.
func comprar_a_ultima_tropa() -> StringName:
	return _comandar(&"comprar_tropa", tropas.comprar_a_ultima, _dados_da_compra.bind(&"repetir"))


## Manda a tropa para o ponto válido mais próximo do toque (GDD §5.3), em bloco: não existe
## ordem para uma unidade só. Devolve uma `Recusa`.
func mover_tropa(id_da_tropa: int, ponto: Vector2) -> StringName:
	return _comandar(&"mover_tropa", _mandar_tropa.bind(id_da_tropa, ponto), { "tropa": id_da_tropa, "x": ponto.x, "y": ponto.y })


## Junção (#264): manda a tropa `id_da_tropa` para o ponto da `id_do_destino` (parada nele); ao chegar,
## as unidades dela passam para o destino. Como a ordem de mover, encerra o combate da tropa. Devolve
## uma `Recusa`.
func juntar_tropas(id_da_tropa: int, id_do_destino: int) -> StringName:
	return _comandar(&"juntar_tropas", _juntar.bind(id_da_tropa, id_do_destino), { "tropa": id_da_tropa, "destino": id_do_destino })


## Ordem de ataque (#238): manda a tropa para o ponto de encontro com o inimigo `id_do_inimigo`
## (`PontoDeEncontro`), em bloco, e lá o bloqueio começa por ele. Como a ordem de mover, encerra o
## combate da tropa. Devolve uma `Recusa`.
func atacar_inimigo(id_da_tropa: int, id_do_inimigo: int) -> StringName:
	return _comandar(&"atacar_inimigo", _atacar.bind(id_da_tropa, id_do_inimigo), { "tropa": id_da_tropa, "inimigo": id_do_inimigo })


## Constrói a torre do `tipo` (índice em `FichaFase.tipos_de_torre`: 0 = a de flechas, 1 = a
## catapulta, #275) no ponto de torre `indice` (GDD §9). Devolve uma `Recusa`. O comando só leva o
## tipo quando não é o 0, e fica como antes da catapulta.
func construir_torre(indice: int, tipo: int = 0) -> StringName:
	var dados := { "ponto": indice }
	if tipo != 0:
		dados["tipo"] = tipo
	return _comandar(&"construir_torre", torres.construir.bind(indice, tipo), dados)


## Evolui a torre do ponto `indice` (GDD §9). Devolve uma `Recusa`.
func evoluir_torre(indice: int) -> StringName:
	return _comandar(&"evoluir_torre", torres.evoluir.bind(indice, era), { "ponto": indice })


## Paga a era seguinte do castelo e começa a obra dela (#272). Devolve uma `Recusa`.
func evoluir_era() -> StringName:
	return _comandar(&"evoluir_era", castelo.evoluir_era.bind(economia), { "era": castelo.era + 1 })


## Paga o Favor e põe o herói caído de novo no portão (#277). Devolve uma `Recusa`.
func reviver_heroi() -> StringName:
	return _comandar(&"reviver_heroi", heroi.reviver)


## A recusa que `reviver_heroi` daria agora, sem fazer nada.
func recusa_de_reviver_heroi() -> StringName:
	var recusa := _recusa_de_momento()
	if recusa != Recusa.NENHUMA:
		return recusa
	return heroi.recusa_de_reviver()


## A recusa que `evoluir_era` daria agora, sem fazer nada.
func recusa_de_evoluir_era() -> StringName:
	var recusa := _recusa_de_momento()
	if recusa != Recusa.NENHUMA:
		return recusa
	return castelo.recusa_de_evoluir_era(economia)


## Compra a próxima ampliação do teto de tropas (GDD §6.6). Devolve uma `Recusa`.
func ampliar_teto_de_tropas() -> StringName:
	return _comandar(&"ampliar_teto_de_tropas", _ampliar_o_teto, func() -> Dictionary: return { "teto": teto.atual() })


func _ampliar_o_teto() -> StringName:
	return teto.ampliar(economia, era)


## A recusa que `ampliar_teto_de_tropas` daria agora, sem fazer nada.
func recusa_de_ampliar_teto_de_tropas() -> StringName:
	var recusa := _recusa_de_momento()
	if recusa != Recusa.NENHUMA:
		return recusa
	return teto.recusa_de_ampliar(economia, era)


## Quantas unidades cabem em campo agora (0: sem teto), quantas estão vivas nele e quantas ainda cabem.
func teto_de_tropas() -> int:
	return teto.atual()


func unidades_em_campo() -> int:
	return tropas.unidades_em_campo()


func vagas_para_tropas() -> int:
	return tropas.vagas_no_teto()


## Evolui a linha de `ficha` (#273, GDD §7.7): as unidades em campo e as próximas compras. Devolve uma `Recusa`.
func evoluir_tropa(ficha: FichaUnidade) -> StringName:
	return _comandar(&"evoluir_tropa", evolucoes.evoluir.bind(ficha, era, tropas.em_campo), { "unidade": str(ficha.id) })


## A recusa que `evoluir_tropa` daria agora, sem fazer nada.
func recusa_de_evoluir_tropa(ficha: FichaUnidade) -> StringName:
	var recusa := _recusa_de_momento()
	if recusa != Recusa.NENHUMA:
		return recusa
	return evolucoes.recusa_de_evoluir(ficha, era)


func nivel_da_linha(linha: FichaUnidade.Linha) -> int:
	return evolucoes.nivel_da_linha(linha)


## A ficha de `ficha` no nível atual da linha dela.
func ficha_atual(ficha: FichaUnidade) -> FichaUnidade:
	return evolucoes.ficha_atual(ficha)


## A ficha da próxima evolução da linha de `ficha`, ou nula.
func proxima_ficha(ficha: FichaUnidade) -> FichaUnidade:
	return evolucoes.proxima_ficha(ficha)


## O Ouro da próxima evolução da linha de `ficha`; -1 se não há.
func custo_da_evolucao(ficha: FichaUnidade) -> int:
	return evolucoes.custo_da_evolucao(ficha)


## A recusa que `construir_torre` daria agora, sem fazer nada.
func recusa_de_construir_torre(indice: int, tipo: int = 0) -> StringName:
	var recusa := _recusa_de_momento()
	if recusa != Recusa.NENHUMA:
		return recusa
	return torres.recusa_de_construir(indice, tipo)


## A recusa que `evoluir_torre` daria agora, sem fazer nada.
func recusa_de_evoluir_torre(indice: int) -> StringName:
	var recusa := _recusa_de_momento()
	if recusa != Recusa.NENHUMA:
		return recusa
	return torres.recusa_de_evoluir(indice, era)


## O que `antecipar_onda` pagaria neste passo; zeros sempre que ela seria recusada.
func premio_de_antecipar_agora() -> Premio:
	if _recusa_de_momento() != Recusa.NENHUMA:
		return Premio.new()
	return ondas.premio_de_antecipar(relogio.passo)


## A parte da recusa que é da partida: encerrada ou em pausa (D6).
func _recusa_de_momento() -> StringName:
	if not em_curso():
		return Recusa.PARTIDA_ENCERRADA
	if not relogio.aceita_comandos():
		return Recusa.PAUSA
	return Recusa.NENHUMA


## O caminho de todo comando de jogo: confere o momento (partida encerrada, pausa), repassa ao
## sistema dono (`repassar` devolve a `Recusa`) e, se aceito, registra o `Comando`. `dados` é
## um `Dictionary` ou uma `Callable` que o devolve, chamada só depois de aceito (quando os dados
## dependem do que o sistema fez ou de uma lista que só então se sabe válida).
func _comandar(nome: StringName, repassar: Callable, dados: Variant = {}) -> StringName:
	var recusa := _recusa_de_momento()
	if recusa == Recusa.NENHUMA:
		recusa = repassar.call()
	if recusa == Recusa.NENHUMA:
		var registrados: Dictionary = dados.call() if dados is Callable else dados
		comandos.append(Comando.new(relogio.passo, nome, registrados))
	return recusa


## A ordem do jogador encerra o combate da tropa (GDD §11.2 e §11.5): as Tropas dão o ponto
## novo e o Combate solta as unidades e os inimigos que tinham vínculo com ela (a retirada).
func _mandar_tropa(id_da_tropa: int, ponto: Vector2) -> StringName:
	var recusa := tropas.mandar(id_da_tropa, ponto)
	if recusa == Recusa.NENHUMA:
		combate.soltar_tropa(tropas.por_id(id_da_tropa), inimigos)
	return recusa


func _juntar(id_da_tropa: int, id_do_destino: int) -> StringName:
	var recusa := tropas.juntar(id_da_tropa, id_do_destino)
	if recusa == Recusa.NENHUMA:
		combate.soltar_tropa(tropas.por_id(id_da_tropa), inimigos)
	return recusa


func _atacar(id_da_tropa: int, id_do_inimigo: int) -> StringName:
	var alvo: Inimigo = null
	for inimigo in inimigos:
		if inimigo.id == id_do_inimigo:
			alvo = inimigo
			break
	if alvo == null:
		return Recusa.INIMIGO_INEXISTENTE
	var recusa := tropas.atacar(id_da_tropa, alvo)
	if recusa == Recusa.NENHUMA:
		combate.soltar_tropa(tropas.por_id(id_da_tropa), inimigos)
	return recusa


## O comando de uma compra aceita leva a composição comprada, que é a última das tropas.
func _dados_da_compra(origem: StringName, extras: Dictionary = {}) -> Dictionary:
	var dados := { "unidades": _ids_em_texto(tropas.ultima_composicao), "origem": origem }
	dados.merge(extras)
	return dados


func _ids_em_texto(unidades: Array[FichaUnidade]) -> String:
	var ids: Array[String] = []
	for ficha in unidades:
		ids.append(str(ficha.id))
	return ",".join(ids)


## Cria os inimigos que as ondas entregam neste passo e copia delas `entrada_encerrada`.
func _etapa_de_ondas() -> void:
	# Fase sem ondas: `ondas.entrada_encerrada()` seria verdadeiro desde o começo (vitória no
	# primeiro passo); quem alimenta a partida controla `entrada_encerrada`.
	if ondas.total() == 0:
		return
	for entrada in ondas.entradas_do_passo(relogio.passo):
		_inimigos.criar_em_bloco(entrada.ficha, entrada.rota, entrada.onda, entrada.velocidade_de_marcha,
				entrada.bloco)
	entrada_encerrada = ondas.entrada_encerrada()


## A derrota vem antes da vitória.
func _conferir_fim_de_fase(passos_rodados: int) -> void:
	if castelo.caiu():
		_terminar(Estado.DERROTA, passos_rodados)
	elif entrada_encerrada and inimigos.is_empty():
		_terminar(Estado.VITORIA, passos_rodados)


func _terminar(final: Estado, passos_rodados: int) -> void:
	estado = final
	registro.registrar_fim(final, vidas, passos_rodados, estrelas())
	eventos.emitir(Evento.Tipo.FIM_DE_FASE, 0, -1, final)
