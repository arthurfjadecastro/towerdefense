class_name Projetil
extends RefCounted
## Um projétil em voo (GDD §11.7). Só dados: quem muda é o sistema `Projeteis`.

## Crescente a partir de 1, na ordem de lançamento.
var id: int
var pos: Vector2
## De onde saiu (o ponto de quem atirou, no lançamento). Só para a tela (#264): o arco do voo de toda
## flecha, e a da torre saindo do arqueiro do topo.
var origem: Vector2
## De que lado é o alvo: um inimigo (flecha da torre e do arqueiro do jogador) ou uma unidade do
## jogador (flecha do arqueiro inimigo).
var lado_do_alvo := FichaUnidade.Lado.INIMIGO
## Id do inimigo ou da unidade que ele acompanha, conforme o lado.
var alvo: int
## Onde o alvo estava no último passo em que o projétil andou: é para lá que ele voa. A tela desenha
## por aqui, sem procurar o alvo.
var ponto_do_alvo: Vector2
## O dano sai na chegada: `Dano.por_golpe(ataque, defesa do alvo)`.
var ataque: float
## Quem atirou, para o registro do dano nos inimigos; `NENHUMA` na flecha do inimigo.
var fonte: Fonte.Tipo
## Flecha do inimigo: a linha dele, para o registro das unidades perdidas; -1 nas outras.
var linha_do_inimigo := -1
## Flecha do inimigo: o id e a rota de quem atirou, para o evento da chegada (o atirador pode já
## ter morrido); 0 e -1 nas outras.
var atirador := 0
var rota_do_atirador := -1
## Unidades de mapa por segundo.
var velocidade: float
