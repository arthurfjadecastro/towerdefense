## Para os testes da tela (#233): no Marco 1 a tela não mostra nem move a bandeira, mas o núcleo a
## guarda e uma partida gravada pode movê-la. `mover` a move por fora, pela partida (o mesmo comando que
## a gravação repete), e confere que foi aceito. Os testes que provam que nada muda na tela usam todos
## os mesmos `PONTOS`, fora do portão: a rota A, a rota B e um ponto da área do castelo.

const PONTOS := [Vector2(0, -15), Vector2(-15, 0), Vector2(2, 2)]


static func mover(teste: GutTest, tela: TelaPartida, ponto: Vector2) -> void:
	teste.assert_eq(tela.partida.mover_bandeira(ponto), Recusa.NENHUMA,
			"a bandeira do núcleo foi para %s (o teste só vale assim)" % ponto)
