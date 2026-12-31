class_name FichaUnidade
extends Resource
## Contrato de dados de uma unidade, do jogador ou inimiga (GDD §17).
## Só números e nomes, e leituras diretas deles: nenhuma regra mora aqui.

enum Lado { JOGADOR, INIMIGO }
enum Linha { INFANTARIA, ARQUEIRO, CAVALARIA }

@export var id: StringName
@export var nome: String
@export var lado: Lado
@export var linha: Linha
## Nível de resistência do inimigo fraco (1 a 3). Tropa do jogador sem evolução: 1.
@export var nivel: int = 1
@export var vida: float
@export var ataque: float
@export var defesa: float
## Segundos entre dois golpes.
@export var intervalo: float = 1.0
## Raio em unidades de mapa (1 = diâmetro de uma infantaria).
@export var raio: float
## Velocidade em relação à infantaria (1,0).
@export var velocidade: float = 1.0
## Quantos inimigos a unidade segura (GDD §5.6).
@export var bloqueio: int
@export var a_distancia: bool
## Só para quem atira (`a_distancia`): unidades de mapa por segundo da flecha, que acompanha o alvo
## até o impacto (GDD §11.7). Corpo a corpo: 0.
@export var velocidade_do_projetil: float
## Só para tropas do jogador (GDD §4.1).
@export var custo_comida: int
## Só para tropas do jogador (#273, GDD §7.7): o Ouro de cada evolução da linha, na ordem (a 1ª exige a
## Fortificação, a 2ª a Conquista). Vazio: a linha não evolui.
@export var custos_das_evolucoes: PackedInt32Array
## O bloqueio depois de cada evolução, na ordem dos custos (GDD §7.6: infantaria e cavalaria passam a 2
## na 2ª). Vazio, ou mais curto que os custos: o bloqueio não muda.
@export var bloqueios_das_evolucoes: PackedInt32Array
## A vida, o ataque e a defesa depois de cada evolução, na ordem dos custos (pedido do John em 23/12/2026: 20% a mais
## que o inimigo do nível correspondente). Vazio, ou mais curto que os custos: a base vezes o ganho da fase
## (`FichaFase.ganho_por_evolucao_de_tropa`).
@export var vidas_das_evolucoes: PackedFloat32Array
@export var ataques_das_evolucoes: PackedFloat32Array
@export var defesas_das_evolucoes: PackedFloat32Array
## O nome depois de cada evolução, na ordem dos custos (pedido do John em 21/12/2026: Infantaria Pesada,
## Infantaria Campeã…). Vazio, ou mais curto que os custos: o nome não muda.
@export var nomes_das_evolucoes: PackedStringArray
## O herói do jogador (#277): entra sozinho numa tropa no começo da partida, não se junta com outra
## tropa, não evolui com a linha e, ao cair, revive pagando Favor (`Heroi`).
@export var heroi: bool
## Só para o herói: a vida que ele recupera por segundo em campo, até a cheia (pedido do John em
## 17/12/2026). Caído, não recupera.
@export var regeneracao_por_segundo: float
## Só para o herói: a vida que ele recupera por segundo parado no castelo, no lugar da `regeneracao_por_segundo`
## (pedido do John em 23/12/2026, #295: recuar para curar não pode custar mais que morrer). 0: vale a de sempre.
@export var regeneracao_no_castelo: float
## Só para inimigos: o chefe (#278, GDD §10.3), que entra no último bloco da rota dele, tem força e
## abate fixos (sem o aumento por onda) e, se chega ao castelo, encerra a fase em derrota.
@export var chefe: bool
## Só para o chefe: a fúria (pedido do John em 27/12/2026). Com esta fração da vida ou menos, ele entra em fúria e
## fica nela até morrer: o ataque vezes `ataque_em_furia`, um golpe a cada `intervalo_em_furia` segundos e a
## `regeneracao_em_furia` no lugar da de sempre. 0: sem fúria.
@export var furia_abaixo_de: float
@export var ataque_em_furia: float = 1.0
@export var intervalo_em_furia: float = 1.0
@export var regeneracao_em_furia: float
## Só para inimigos: peso no orçamento da onda (D3) e recompensa por abate (GDD §4.2).
@export var pontos_de_onda: int
@export var comida_por_abate: int
@export var ouro_por_abate: int
## Só para inimigos: vidas que tira do castelo ao chegar (GDD §3.4). Tropa do jogador: 0.
@export var vidas_que_tira: int


## Quem não atira luta corpo a corpo e mede o alcance a pé (GDD §11.1, decisão #65). Não é o mesmo
## que bloquear: isso é a capacidade `bloqueio` (GDD §5.6).
func e_corpo_a_corpo() -> bool:
	return not a_distancia
