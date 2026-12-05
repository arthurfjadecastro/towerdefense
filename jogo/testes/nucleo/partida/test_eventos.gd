extends GutTest
# A lista de eventos da partida: quem emite não precisa conhecer a `Partida`.

var relogio: Relogio
var eventos: Eventos


func before_each() -> void:
	relogio = Relogio.new()
	eventos = Eventos.new(relogio)


func test_nova_nao_tem_eventos() -> void:
	assert_eq(eventos.recolher().size(), 0)


func test_emitir_guarda_os_campos_e_o_passo_do_relogio_no_momento() -> void:
	relogio.contar_passo()
	relogio.contar_passo()
	eventos.emitir(Evento.Tipo.INIMIGO_CHEGOU, 7, 2, 1)
	relogio.contar_passo()
	var recolhidos := eventos.recolher()
	assert_eq(recolhidos.size(), 1)
	assert_eq(recolhidos[0].tipo, Evento.Tipo.INIMIGO_CHEGOU)
	assert_eq(recolhidos[0].passo, 2)
	assert_eq(recolhidos[0].inimigo, 7)
	assert_eq(recolhidos[0].rota, 2)
	assert_eq(recolhidos[0].valor, 1)


func test_sem_inimigo_rota_nem_valor_os_campos_ficam_0_menos_1_e_0() -> void:
	eventos.emitir(Evento.Tipo.ONDA_COMECOU)
	var evento := eventos.recolher()[0]
	assert_eq(evento.inimigo, 0)
	assert_eq(evento.rota, -1)
	assert_eq(evento.valor, 0)


func test_recolher_devolve_na_ordem_e_esvazia() -> void:
	eventos.emitir(Evento.Tipo.TROPA_CRIADA, 0, -1, 1)
	relogio.contar_passo()
	eventos.emitir(Evento.Tipo.ONDA_COMECOU, 0, -1, 1)
	eventos.emitir(Evento.Tipo.INIMIGO_ENTROU, 1, 0)
	var recolhidos := eventos.recolher()
	assert_eq(recolhidos.size(), 3)
	assert_eq(recolhidos[0].tipo, Evento.Tipo.TROPA_CRIADA)
	assert_eq(recolhidos[0].passo, 0)
	assert_eq(recolhidos[1].tipo, Evento.Tipo.ONDA_COMECOU)
	assert_eq(recolhidos[1].passo, 1)
	assert_eq(recolhidos[2].tipo, Evento.Tipo.INIMIGO_ENTROU)
	assert_eq(eventos.recolher().size(), 0)


func test_a_lista_recolhida_nao_muda_com_novos_eventos() -> void:
	eventos.emitir(Evento.Tipo.TROPA_CRIADA, 0, -1, 1)
	var recolhidos := eventos.recolher()
	eventos.emitir(Evento.Tipo.TROPA_CRIADA, 0, -1, 2)
	assert_eq(recolhidos.size(), 1)
