## O mapa da praia de Troia (limites, rotas, portão, área do castelo e pontos de torre) numa fase de teste, sem
## mexer no resto dela (economia, ondas, presets, torre). Para os testes de disposição da tela: desde o
## #199 o mapa fica preso embaixo, e as rotas da fase da fábrica começam no meio do mapa, onde ficam
## os painéis de baixo; no mapa do jogo elas começam no mar, no alto, e é ele que a tela tem de servir.


static func aplicar(fase: FichaFase) -> FichaFase:
	var praia := Catalogo.fase(&"praia_de_troia")
	fase.limites = praia.limites
	fase.rotas = praia.rotas.duplicate()
	fase.portao = praia.portao
	fase.raio_do_castelo = praia.raio_do_castelo
	fase.centro_do_castelo = praia.centro_do_castelo
	fase.largura_da_rota = praia.largura_da_rota
	fase.pontos_de_torre = praia.pontos_de_torre.duplicate()
	return fase
