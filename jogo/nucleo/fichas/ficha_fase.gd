class_name FichaFase
extends Resource
## Contrato de dados da fase (GDD §10 e §11.1). Os campos do mapa e as ondas.
## Coordenadas em unidades de mapa (u): x cresce para a direita, y na direção do castelo.

@export var id: StringName
@export var nome: String
@export var rotas: Array[PackedVector2Array]
@export var portao: Vector2
@export var raio_do_castelo: float
## Centro da área do castelo (#201): a área é o círculo de `raio_do_castelo` em volta dele, cortado
## pelos `limites`. Sem valor, vale o portão (dados antigos e a fábrica de teste). Dar um valor
## marca `tem_centro_do_castelo`, que vai gravado no .tres: assim até o centro (0, 0), que o Godot
## não grava por ser o padrão, continua informado ao carregar.
## Depende da ordem: vale o último que se escreve. Dar o centro e depois `tem_centro_do_castelo = false`
## desliga o centro; o contrário o liga de novo. O .tres é lido na ordem em que foi gravado (a da
## declaração), então o centro chega antes do booleano gravado; quem escreve os dois em código dá o
## centro primeiro. Não troque a ordem dos dois campos.
@export var centro_do_castelo: Vector2:
	set(valor):
		centro_do_castelo = valor
		tem_centro_do_castelo = true
@export var tem_centro_do_castelo := false
@export var pontos_de_torre: PackedVector2Array
## A torre que se constrói nos pontos desta fase (GDD §9: um tipo de torre). Sem ela, nenhum
## ponto aceita construção.
@export var torre: FichaTorre
## Só para a tela e para as fileiras.
@export var largura_da_rota: float
## Área do mapa. É regra (#201): fora dela não há castelo, e a tropa no castelo para a meia largura da
## vaga das laterais dela (`Mapa`). A tela também enquadra por ela.
@export var limites: Rect2
## u por segundo de quem tem velocidade 1,0.
@export var velocidade_base: float
## Vidas do castelo no começo da fase (GDD §3.4).
@export var vidas: int
## Menor número de vidas que ainda vale 3 estrelas, e 2 estrelas; abaixo disso, 1.
@export var estrelas_3_a_partir_de: int
@export var estrelas_2_a_partir_de: int
## As ondas, na ordem em que começam.
@export var ondas: Array[FichaOnda]
## Segundos entre o início de uma onda e o início da seguinte (D4). É também o tempo em que os blocos
## de cada onda entram, em intervalos iguais (#207).
@export var espera_entre_ondas: float
## Máximo de inimigos que entram juntos num bloco, misturados na proporção da rota (#207, decisão
## #240; `BlocosDaOnda`).
@export var tamanho_do_bloco: int
## Segundos finais da espera em que a próxima onda aparece e pode ser antecipada (decisão #67).
@export var janela_de_antecipacao: float
## Saldo no começo da fase (GDD §4.1).
@export var comida_inicial: int
@export var ouro_inicial: int
## Renda por tempo, a partir da primeira onda (GDD §4.2).
@export var renda_de_comida_por_segundo: int
@export var renda_de_ouro_por_segundo: int
## Fração do custo da unidade devolvida em Comida quando ela morre (GDD §4.4).
@export var retorno_por_unidade_morta: float
## Quanto a unidade sem alvo e fora do lugar é mais rápida que o normal para voltar ao bloco
## (1 = igual à tropa, que nunca a alcançaria).
@export var fator_de_reagrupamento := 1.0
## Formação das tropas (GDD §5.4), em u (1 u = 1 diâmetro de infantaria): distância entre
## vizinhos no bloco e quantos cabem numa fileira.
@export var espaco_entre_unidades: float
@export var unidades_por_fileira: int
## Vagas das tropas que defendem o mesmo ponto: quantas por fileira (no meio, de um lado, do
## outro), a largura (cabe um bloco de 5 mais folga) e a profundidade (cabem 2 fileiras mais folga).
@export var vagas_por_fileira: int
@export var largura_da_vaga: float
@export var profundidade_da_vaga: float
## Pontos de defesa mais perto que isso, a pé, são "o mesmo ponto".
@export var distancia_do_mesmo_ponto: float
## Corpo a corpo bate a até esta distância do alvo [C].
@export var contato_corpo_a_corpo: float
## Quanto o inimigo fica mais forte a cada onda depois da primeira, somado (#264, pedido do John): o da
## onda n nasce com vida, ataque e defesa da ficha vezes 1 + `aumento_por_onda` × (n − 1). 0: sem aumento.
@export var aumento_por_onda: float = 0.0
## Quanto o abate rende, sobre a Comida e o Ouro da ficha do inimigo, arredondado para cima (#264,
## pedido do John: um número só para ajustar o que todos os inimigos rendem). 1: o da ficha.
@export var multiplicador_de_abate: float = 1.0
## Fração máxima do que a onda rende em abates, paga ao antecipá-la (GDD §4.3).
@export var extra_da_antecipacao: float
## Os presets de tropa com que a partida começa (GDD §5.1).
@export var presets: Array[FichaPreset]


## Uma mensagem por problema nas ondas; vazio quando estão certas (#207). Os problemas do mapa são do
## `Mapa.problemas()`.
func problemas() -> PackedStringArray:
	var msgs := PackedStringArray()
	if tamanho_do_bloco < 1:
		msgs.append("O tamanho do bloco precisa ser de pelo menos 1 inimigo (é %d)." % tamanho_do_bloco)
	for n in ondas.size():
		var grupos := ondas[n].grupos
		for g in grupos.size():
			if grupos[g].inimigo == null:
				msgs.append("A onda %d, grupo %d, não diz qual inimigo." % [n + 1, g + 1])
			if grupos[g].quantidade < 1:
				msgs.append("A onda %d, grupo %d, precisa de pelo menos 1 inimigo (tem %d)." % [n + 1, g + 1, grupos[g].quantidade])
	return msgs


## A Comida que o abate deste inimigo rende na fase: a da ficha vezes `multiplicador_de_abate`,
## arredondada para cima (a folga tira o erro de ponto flutuante de contas exatas, como 24 × 0,75).
func comida_do_abate(inimigo: FichaUnidade) -> int:
	return _do_abate(inimigo.comida_por_abate)


## O Ouro que o abate deste inimigo rende na fase (ver `comida_do_abate`).
func ouro_do_abate(inimigo: FichaUnidade) -> int:
	return _do_abate(inimigo.ouro_por_abate)


func _do_abate(da_ficha: int) -> int:
	return ceili(da_ficha * multiplicador_de_abate - 0.0001)
