class_name Inimigo
extends RefCounted
## Um inimigo vivo na partida. Só dados: quem muda são os sistemas (`Inimigos`, `Combate` e
## `Castelo`); a única conta é a da velocidade de marcha (a do bloco, ou a da ficha).

## Crescente a partir de 1, na ordem de criação.
var id: int
var ficha: FichaUnidade
var rota: int
## Distância percorrida na rota.
var s: float
var vida: float
## Vida, ataque e defesa com que ele nasceu: os da ficha com o aumento da onda dele
## (`FichaFase.aumento_por_onda`, #264).
var vida_maxima: float
var ataque: float
var defesa: float
## O chefe está em fúria (`FichaUnidade.furia_abaixo_de`); não passa mais.
var em_furia := false
## 0 = fora de onda.
var onda: int
## O bloco da onda em que ele entrou (`EntradaDeOnda.bloco`); -1 = fora de bloco. É por onda, rota e bloco que a
## tela junta a tropa inimiga tocada.
var bloco := -1
## Veio sozinho entre os pelotões (`AvulsosDaOnda`).
var avulso := false
## O abate dele rende Ouro (`EntradaDeOnda.rende_ouro`).
var rende_ouro := true
## Id da unidade que o bloqueia; 0 = livre.
var bloqueador: int
## Verdadeiro enquanto está fora do caminho (decisão #64): indo até a presa, lutando ou voltando
## ao ponto do caminho em `s`, de onde saiu. O `s` não muda enquanto isso.
var fora_da_rota := false
## Onde ele está quando fora do caminho.
var pos: Vector2
## Id da unidade do jogador que ele ataca sem estar bloqueado; 0 = nenhuma.
var presa: int
## Arqueiro inimigo: id da unidade do jogador em que ele atira neste passo; 0 = nenhuma. Com mira
## ele não anda. Decidida na etapa de bloqueios e apagada no disparo.
var mira: int
## Já tomou uma presa na vida (o registro conta o ataque sem bloqueio uma vez por inimigo).
var atacou_sem_bloqueio := false
## Ids das tropas paradas em cujo alcance ele está, livre, e pelas quais ainda não foi bloqueado.
var ao_alcance_de: Array[int] = []
## Ids das tropas cuja passagem já foi decidida: contada, ou ele foi bloqueado por ela.
var passagens_encerradas: Array[int] = []
## Passos até poder golpear de novo; 0 = pode.
var espera: int
## De quem veio o último dano. É por ela que a morte é contada.
var fonte_do_ultimo_dano := Fonte.Tipo.NENHUMA
## Guardado e lido só pelo `Mapa` (`ponto_no_caminho_do`): o ponto do caminho em `s` e o `s` e a
## rota em que foi medido. O ponto é pedido muitas vezes por passo e só muda quando ele anda.
var ponto_guardado := Vector2.ZERO
var s_do_ponto_guardado := NAN
var rota_do_ponto_guardado := -1
## A velocidade do bloco da onda em que entrou; só vale com `_em_bloco` (`marchar_em_bloco`).
var _velocidade_do_bloco: float
var _em_bloco := false


## Entrou num bloco de onda: marcha a vida toda na velocidade do bloco, a do mais lento dele (#207,
## decisão #240, opção C), mesmo que os mais lentos morram.
func marchar_em_bloco(velocidade_do_bloco: float) -> void:
	_velocidade_do_bloco = velocidade_do_bloco
	_em_bloco = true


## Segundos entre dois golpes dele agora.
func intervalo() -> float:
	return ficha.intervalo_em_furia if em_furia else ficha.intervalo


## Quanto ele anda no caminho, em múltiplos da velocidade base: a do bloco em que entrou; sem bloco
## (fora de onda, ou criado direto), a da própria ficha.
func velocidade_de_marcha() -> float:
	return _velocidade_do_bloco if _em_bloco else ficha.velocidade
