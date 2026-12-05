class_name Inimigos
extends RefCounted
## Os inimigos vivos da partida (GDD §10 e §12): criação e movimento na rota e na travessia do castelo.

## Só os vivos, na ordem de criação. A mesma instância a partida inteira: a tela guarda a
## referência, e quem tira um inimigo dela (combate, castelo) tira no lugar.
var vivos: Array[Inimigo] = []

var _mapa: Mapa
var _fase: FichaFase
var _registro: Registro
var _eventos: Eventos
var _proximo_id := 1


func _init(mapa: Mapa, fase: FichaFase, registro: Registro, eventos: Eventos) -> void:
	_mapa = mapa
	_fase = fase
	_registro = registro
	_eventos = eventos


## Nulo, sem gastar id, se a rota não existe. `onda` 0 = fora de onda.
func criar(ficha: FichaUnidade, rota: int, onda: int = 0) -> Inimigo:
	if rota < 0 or rota >= _mapa.rotas.size():
		return null
	var inimigo := Inimigo.new()
	inimigo.id = _proximo_id
	_proximo_id += 1
	inimigo.ficha = ficha
	inimigo.rota = rota
	inimigo.s = 0.0
	inimigo.vida = ficha.vida
	inimigo.onda = maxi(onda, 0)
	vivos.append(inimigo)
	_registro.registrar_inimigo_criado()
	_eventos.emitir(Evento.Tipo.INIMIGO_ENTROU, inimigo.id, rota, 0)
	return inimigo


## Um passo na rota e, depois dela, na travessia até o portão: o s não para no fim da rota.
## O bloqueado não anda (GDD §11), nem o arqueiro com uma unidade na mira (§11.4); quem está fora
## do caminho é movido pelo `Combate`.
func mover() -> void:
	for inimigo in vivos:
		if inimigo.bloqueador != 0 or inimigo.fora_da_rota or inimigo.mira != 0:
			continue
		inimigo.s += inimigo.ficha.velocidade * _fase.velocidade_base * Relogio.DURACAO_DO_PASSO
