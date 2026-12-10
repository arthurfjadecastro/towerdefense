## A fase de ensaio dos testes de ponta a ponta com o roteiro (#202): a praia de Troia do catálogo com
## tantas vidas que nenhum roteiro as esgota, para a partida atravessar as dez ondas qualquer que seja o
## equilíbrio. O equilíbrio do pacote está em ajuste (a torre ficou com metade do raio e do ataque no
## #202, a economia mudou no #208 e o balanceamento vem depois): estes testes provam o fluxo (ondas,
## comandos, replay, registro, toque), não quem ganha. Quem ganha na fase real é âncora, em
## `test_partida_inteira_com_defesa.gd`. Só `vidas` muda; mapa, pontos de torre, ondas, torre e
## economia são os da fase real.

const VIDAS_DE_ENSAIO := 100_000


static func praia() -> FichaFase:
	var fase: FichaFase = Catalogo.fase(&"praia_de_troia").duplicate()
	fase.vidas = VIDAS_DE_ENSAIO
	return fase
