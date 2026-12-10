## Para os testes da tela (#200): sem os botões Castelo e Bandeira do canto, o painel do castelo abre
## tocando no corpo do castelo, como o jogador faz. Os toques passam pelo `RoteadorDoToque`, com as
## mesmas recusas (pausa tática, partida encerrada) e a mesma ordem: com uma tropa selecionada, o toque
## no castelo tira a seleção e abre o painel (#225). Sem bandeira no Marco 1 (#233).


## Onde, de baixo para cima, o toque cai na caixa do corpo do castelo: a um décimo da altura dela. É a
## frente da muralha, na porta do desenho (na praia em 1920, 31 px acima da base da caixa, em y 1856,
## desde o castelo maior do #201), bem abaixo da área de toque das tropas paradas no portão, que ficam no
## alto da caixa; e ainda dentro dela, com folga para o arredondamento.
const FRACAO_DA_ALTURA_DO_CASTELO := 0.1
## Um ponto no ar acima de um ponto do mapa, em u ao longo dos eixos da câmera (x para a direita, y para
## cima), a partir do chão: onde ficava o centro do pano da bandeira até o #233.
const NO_AR := Vector2(0.95, 3.825)


## Um ponto do corpo do castelo perto da base, na frente, no meio.
static func ponto_do_castelo(tela: TelaPartida) -> Vector2:
	var corpo := tela.vista.area_do_castelo_na_tela()
	return Vector2(corpo.get_center().x, corpo.end.y - corpo.size.y * FRACAO_DA_ALTURA_DO_CASTELO)


static func tocar_no_castelo(tela: TelaPartida) -> void:
	tela.tocar_no_mapa(ponto_do_castelo(tela))


## Um ponto da tela no ar, acima de `ponto_do_mapa` (`NO_AR`): para os testes que provam que o toque ali é
## toque no chão debaixo do dedo, não em quem está ao pé.
static func ponto_no_ar(tela: TelaPartida, ponto_do_mapa: Vector2) -> Vector2:
	var camera := tela.vista.camera
	var pe := Vector3(ponto_do_mapa.x, 0.0, ponto_do_mapa.y)
	return camera.unproject_position(pe + camera.global_basis.x * NO_AR.x + camera.global_basis.y * NO_AR.y)
