## Para os testes da tela (#200): sem os botões Castelo e Bandeira do canto, o painel do castelo abre
## tocando no corpo do castelo e o modo bandeira começa tocando na bandeira, como o jogador faz. Os
## toques passam pelo `RoteadorDoToque`, com as mesmas recusas (pausa tática, partida encerrada) e a
## mesma ordem: no modo bandeira o toque no castelo põe a bandeira no portão, e com uma tropa selecionada ele
## é ordem para ela.


## Onde, de baixo para cima, o toque cai na caixa do corpo do castelo: a um décimo da altura dela. É a
## frente da muralha, na porta do desenho (na praia em 1920, 31 px acima da base da caixa, em y 1856,
## desde o castelo maior do #201), bem abaixo da área de toque das tropas paradas no portão e da
## bandeira, que ficam no alto da caixa; e ainda dentro dela, com folga para o arredondamento.
const FRACAO_DA_ALTURA_DO_CASTELO := 0.1


## Um ponto do corpo do castelo perto da base, na frente, no meio.
static func ponto_do_castelo(tela: TelaPartida) -> Vector2:
	var corpo := tela.vista.area_do_castelo_na_tela()
	return Vector2(corpo.get_center().x, corpo.end.y - corpo.size.y * FRACAO_DA_ALTURA_DO_CASTELO)


static func tocar_no_castelo(tela: TelaPartida) -> void:
	tela.tocar_no_mapa(ponto_do_castelo(tela))


## O centro do pano da bandeira, no ponto em que ela está agora na partida.
static func ponto_da_bandeira(tela: TelaPartida) -> Vector2:
	return area_do_pano(tela).get_center()


static func tocar_na_bandeira(tela: TelaPartida) -> void:
	tela.tocar_no_mapa(ponto_da_bandeira(tela))


static func area_do_pano(tela: TelaPartida) -> Rect2:
	return DesenhoDaBandeira.area_do_pano_na_tela(DesenhoDaBandeira.ponto_da_bandeira(tela.partida), tela.vista.camera)
