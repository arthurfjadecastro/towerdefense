class_name FichaFase
extends Resource
## Contrato de dados da fase (GDD §10 e §11.1): o ritmo e a economia, os campos do mapa e as ondas.
## Coordenadas em unidades de mapa (u): x cresce para a direita, y na direção do castelo.

@export var id: StringName
@export var nome: String
@export_group("Ritmo e economia")
# Os números de balanceamento da fase. Os ajustes gerais sobre as fichas (vida, ataque, custos,
# abate) ficam em `dados/balanceamento.tres` (`FichaBalanceamento`).

## u por segundo de quem tem velocidade 1,0.
@export var velocidade_base: float
## Vidas do castelo no começo da fase (GDD §3.4).
@export var vidas: int
## Menor número de vidas que ainda vale 3 estrelas, e 2 estrelas; abaixo disso, 1.
@export var estrelas_3_a_partir_de: int
@export var estrelas_2_a_partir_de: int
## Segundos entre o início de uma onda e o início da seguinte (D4). É também o tempo em que os blocos
## de cada onda entram, em intervalos iguais (#207).
@export var espera_entre_ondas: float
## Máximo de inimigos que entram juntos num bloco, misturados na proporção da rota (#207, decisão
## #240; `BlocosDaOnda`).
@export var tamanho_do_bloco: int
## A partir de que onda vêm inimigos avulsos atrás de cada pelotão, além dos da onda
## (`AvulsosDaOnda`; pedido do John, 30/12/2026). 0: a fase não tem avulsos.
@export var primeira_onda_com_avulsos: int = 0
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
## Quanto o inimigo fica mais forte a cada onda depois da primeira, somado (#264, pedido do John): o da
## onda n nasce com vida, ataque e defesa da ficha vezes 1 + `aumento_por_onda` × (n − 1). 0: sem aumento.
@export var aumento_por_onda: float = 0.0
## Comida do abate maior nas ondas finais (#264, pedido do John em 14/12/2026): o inimigo da onda n, a
## partir desta, rende a Comida da ficha vezes 1 + `aumento_de_comida_por_onda` × (n − primeira + 1),
## arredondada ao inteiro mais próximo. 0: sem aumento. O Ouro do abate não muda.
@export var primeira_onda_do_aumento_de_comida: int = 0
@export var aumento_de_comida_por_onda: float = 0.0
## A vantagem entre tropas (`Vantagem`, GDD §7.5): por quanto se multiplica o ataque contra quem se vence e contra quem
## vence. O `Catalogo` os traz de `dados/balanceamento.tres`; 1 nos dois: sem vantagem.
@export var dano_com_vantagem: float = 1.0
@export var dano_com_desvantagem: float = 1.0
## Fração máxima do que a onda rende em abates, paga ao antecipá-la (GDD §4.3).
@export var extra_da_antecipacao: float
## O herói (#277): a ficha dele (sem ficha, a fase não tem herói), o Favor no começo e a renda por
## segundo dele (a partir da primeira onda, como a Comida e o Ouro), a espera depois da queda e o Favor
## para reviver.
@export var heroi: FichaUnidade
@export var favor_inicial: int
@export var renda_de_favor_por_segundo: int
@export var segundos_para_reviver: float
@export var favor_para_reviver: int
## Quantas unidades de tropa podem estar vivas em campo no começo da fase (GDD §6.6); o herói não conta. Sobe
## com a tecnologia de cada era (`FichaEra.teto_de_tropas`). 0: sem teto.
@export var teto_de_tropas: int = 0
## Com quantas unidades uma tropa pode ficar juntando outras (GDD §7.3). 0: sem limite.
@export var limite_da_juncao: int = 0
## As eras do castelo (#272, GDD §8), na ordem; a primeira é a de começo. Vazio: o castelo não evolui.
@export var eras: Array[FichaEra]
## Evolução das tropas (#273, GDD §7.7, pedido do John em 16/12/2026): vida, ataque e defesa ganham esta
## fração a cada evolução, acumulada (1,15 e 1,15 × 1,15), e a Comida da unidade sobe esta outra,
## também acumulada (infantaria 70, 84 e 101), arredondada ao inteiro mais próximo. O ganho só vale para a tropa
## sem os números de cada evolução na ficha (`FichaUnidade.vidas_das_evolucoes` e as outras duas).
@export var ganho_por_evolucao_de_tropa: float = 0.15
@export var aumento_de_comida_por_evolucao_de_tropa: float = 0.2

@export_group("Mapa e ondas")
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
## A porta do castelo, onde o inimigo entra e tira vidas (pedido do John, 21/12/2026: não no portão, à frente
## do castelo desenhado). Depois do portão ele segue em linha reta até ela. Na praia, a muralha desenhada, onde
## o inimigo some atrás das ameias. Sem valor (fase de teste e dados
## antigos), vale o portão; a mesma regra de ordem de `centro_do_castelo`.
@export var porta_do_castelo: Vector2:
	set(valor):
		porta_do_castelo = valor
		tem_porta_do_castelo = true
@export var tem_porta_do_castelo := false
@export var pontos_de_torre: PackedVector2Array
## A torre que se constrói nos pontos desta fase (GDD §9), a de flechas. Sem ela, nenhum
## ponto aceita construção.
@export var torre: FichaTorre
## Os outros tipos de torre que o ponto vazio oferece, depois da `torre` (#275: a catapulta).
@export var outras_torres: Array[FichaTorre]
## Só para a tela e para as fileiras.
@export var largura_da_rota: float
## Área do mapa. É regra (#201): fora dela não há castelo, e a tropa no castelo para a meia largura da
## vaga das laterais dela (`Mapa`). A tela também enquadra por ela.
@export var limites: Rect2
## As ondas, na ordem em que começam.
@export var ondas: Array[FichaOnda]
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
## A unidade corpo a corpo livre de tropa parada ajuda contra o inimigo já bloqueado a até esta distância a
## pé, ou no raio dela, se for maior (pedido do John, 21/12/2026: distribuir para acabar logo com o inimigo).
@export var alcance_da_ajuda: float
## Os presets de tropa com que a partida começa (GDD §5.1).
@export var presets: Array[FichaPreset]


## Segundos do começo da onda até o começo da seguinte: a duração da própria onda ou, sem ela, a espera da fase.
func duracao_da_onda(onda: FichaOnda) -> float:
	return onda.duracao if onda != null and onda.duracao > 0.0 else espera_entre_ondas


## O máximo de inimigos num pelotão da onda: o da própria onda ou, sem ele, o da fase.
func tamanho_do_bloco_da(onda: FichaOnda) -> int:
	return onda.tamanho_do_bloco if onda != null and onda.tamanho_do_bloco > 0 else tamanho_do_bloco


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


## Os tipos de torre que se constroem nos pontos, na ordem da escolha: a `torre` e as `outras_torres`.
## O índice nesta lista é o `tipo` de `Partida.construir_torre`. Vazia se a fase não tem torre.
func tipos_de_torre() -> Array[FichaTorre]:
	var tipos: Array[FichaTorre] = []
	if torre == null:
		return tipos
	tipos.append(torre)
	tipos.append_array(outras_torres)
	return tipos
