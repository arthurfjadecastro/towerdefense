class_name Inimigo
extends RefCounted
## Um inimigo vivo na partida. Só dados: quem muda são os sistemas (`Inimigos`, `Combate` e
## `Castelo`).

## Crescente a partir de 1, na ordem de criação.
var id: int
var ficha: FichaUnidade
var rota: int
## Distância percorrida na rota.
var s: float
## Quanto ele anda na rota, em múltiplos da velocidade base: a do bloco da onda em que entrou (a do
## mais lento do bloco, decisão #240, opção C), a vida toda; fora de onda, a da própria ficha.
var velocidade_de_marcha: float
var vida: float
## 0 = fora de onda.
var onda: int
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
