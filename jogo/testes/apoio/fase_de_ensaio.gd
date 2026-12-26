## A fase de ensaio dos testes de ponta a ponta com o roteiro (#202): a praia de Troia do catálogo com
## tantas vidas que nenhum roteiro as esgota, para a partida atravessar as dez ondas qualquer que seja o
## equilíbrio. O equilíbrio do pacote está em ajuste (a torre ficou com metade do raio e do ataque no
## #202, a economia mudou no #208 e o balanceamento vem depois): estes testes provam o fluxo (ondas,
## comandos, replay, registro, toque), não quem ganha. Quem ganha na fase real é âncora, em
## `test_partida_inteira_com_defesa.gd`. Mudam `vidas` e, desde 12/12/2026 (#264, pedido do John),
## `aumento_por_onda`, que fica 0: a força por onda é equilíbrio, e com ela a tropa da ordem de
## movimento morria no caminho. Mapa, pontos de torre, ondas, torre e economia são os da fase real.

const VIDAS_DE_ENSAIO := 100_000


static func praia() -> FichaFase:
	var fase: FichaFase = Catalogo.fase(&"praia_de_troia").duplicate()
	fase.vidas = VIDAS_DE_ENSAIO
	fase.aumento_por_onda = 0.0
	return fase


## Cópia de `fase` sem o teto de tropas (26/12/2026, pedido do John: 50 na praia): para os testes que enchem o
## campo e medem lugar, não o teto.
static func sem_teto(fase: FichaFase) -> FichaFase:
	var copia: FichaFase = fase.duplicate()
	copia.teto_de_tropas = 0
	return copia


## Cópia de `fase` sem o herói (#277): para os testes cujo cenário é de antes dele (só as tropas
## compradas, os ids delas a partir de 1, as vagas do portão), que continuam medindo a mesma coisa. O
## efeito do herói na fase real fica na âncora de `test_partida_inteira_com_defesa.gd`.
static func sem_heroi(fase: FichaFase) -> FichaFase:
	var copia: FichaFase = fase.duplicate()
	copia.heroi = null
	return copia
