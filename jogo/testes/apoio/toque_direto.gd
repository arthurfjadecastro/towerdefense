## Para os testes da tela (#200): sem os botões Castelo e Bandeira do canto, o painel do castelo abre
## tocando no corpo do castelo e o modo bandeira começa tocando na bandeira, como o jogador faz. Os
## toques passam pelo `RoteadorDoToque`, com as mesmas recusas (pausa tática, partida encerrada) e a
## mesma ordem: no modo bandeira o toque no castelo põe a bandeira lá, e com uma tropa selecionada ele
## é ordem para ela.


## Um ponto do corpo do castelo perto da base, na frente: longe das tropas paradas no portão e da
## bandeira, que ficam no alto da caixa do corpo na tela.
static func ponto_do_castelo(tela: TelaPartida) -> Vector2:
	var corpo := tela.vista.area_do_castelo_na_tela()
	return Vector2(corpo.get_center().x, corpo.end.y - corpo.size.y * 0.1)


static func tocar_no_castelo(tela: TelaPartida) -> void:
	tela.tocar_no_mapa(ponto_do_castelo(tela))


## O centro do pano da bandeira, no ponto em que ela está agora na partida.
static func ponto_da_bandeira(tela: TelaPartida) -> Vector2:
	return area_do_pano(tela).get_center()


static func tocar_na_bandeira(tela: TelaPartida) -> void:
	tela.tocar_no_mapa(ponto_da_bandeira(tela))


static func area_do_pano(tela: TelaPartida) -> Rect2:
	return DesenhoDaBandeira.area_do_pano_na_tela(tela.partida.mapa.ponto_de(tela.partida.bandeira),
			tela.vista.camera)
