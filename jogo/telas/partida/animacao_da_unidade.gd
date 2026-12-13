class_name AnimacaoDaUnidade
extends RefCounted
## O estado, a direção e o quadro da animação de uma unidade, dos dois lados (#197). Só tela: decide
## a cada quadro a partir do que a tela já lê do núcleo (posição desenhada, para onde está o alvo,
## `espera` e `vida`), sem mudar nada na partida. Prioridade, da maior para a menor:
## 1. `morrer`: quem chama `morrer` (a unidade saiu da lista por morte). Uma vez, fica no último
##    quadro e acaba em `TEMPO_DO_CORPO`, apagando no fim.
## 2. `atacar`: uma vez, quando ela golpeia ou atira. A regra marca o golpe pondo o intervalo na
##    `espera`; a tela vê a espera subir. Virado para o alvo. O golpe está nos primeiros quadros da
##    linha e o preparo vem no fim, emendando no golpe seguinte: a linha dura o intervalo entre
##    golpes. Passado `TEMPO_DO_GOLPE`, o dano e o andar interrompem o preparo.
## 3. `defender`: uma vez, quando a `vida` cai, se não está no meio de um golpe. Em luta contínua
##    toma o lugar do preparo, entre um golpe e o seguinte.
## 4. `andar`: em laço, enquanto a posição muda. Virado para onde vai.
## 5. `parado`: no resto do tempo, pose fixa (o primeiro quadro da linha); virado para o alvo, se tem.
##    A arte gerada redesenha o corpo inteiro a cada quadro do `parado`, e em laço as pernas pareciam
##    correr no lugar.
## O tempo é o de jogo (`tempo_de_jogo`): para na pausa e dobra em 2x.

enum Estado { PARADO, ANDAR, ATACAR, DEFENDER, MORRER }
## O nome da pasta da animação de cada estado, o mesmo no `.json` das folhas.
const NOMES_DAS_ANIMACOES := {
	Estado.PARADO: "parado",
	Estado.ANDAR: "andar",
	Estado.ATACAR: "atacar",
	Estado.DEFENDER: "defender",
	Estado.MORRER: "morrer",
}

const QUADROS_POR_SEGUNDO := 10.0
## Quanto tempo o corpo fica no chão, em segundos de jogo; no último `TEMPO_DO_APAGAR` ele apaga.
const TEMPO_DO_CORPO := 1.5
const TEMPO_DO_APAGAR := 0.5
## As tropas só mudam de posição de passo em passo (20 por segundo) e a tela desenha mais quadros que
## isso: parada por menos que este tempo de jogo, a unidade ainda está andando.
const TEMPO_PARA_PARAR := 0.15
## No `andar`, unidades de ids seguidos começam o laço tantos quadros adiante uma da outra, para a
## tropa não marchar em uníssono.
const DESVIO_POR_ID := 3
## E trocam de quadro em instantes diferentes: cada uma ganha uma fração de quadro a partir do id
## (múltiplos da razão áurea, que se espalham por igual), para as regiões não serem regravadas todas
## no mesmo quadro da tela.
const FRACAO_POR_ID := 0.618034
## Visto de costas, o golpe aparece pouco na arte: durante o `atacar` o desenho avança na direção
## do alvo e volta, com este pico (unidades de mapa). Só desenho.
const AVANCO_DO_GOLPE := 0.25
## O avanço dura no máximo isto, a partir do primeiro quadro do `atacar`: é onde a arte desenha o golpe.
const TEMPO_DO_AVANCO := 0.3
## Quanto do `atacar` é o golpe em si, em segundos. Passado isto, quem anda volta a andar (em vez de
## deslizar na pose de ataque até o último quadro) e quem leva dano mostra o `defender`.
const TEMPO_DO_GOLPE := 0.4
## Folga na conta do quadro, para 0,2 s não virar 1,999 quadro.
const FOLGA := 0.0001

var id: int
var arte: ArteDaUnidade
var estado := Estado.PARADO
var direcao := DirecaoDaArte.SUL
## Onde a unidade foi desenhada e com que cor no último quadro: o corpo é desenhado ali.
var ponto := Vector3.ZERO
var cor := Color.WHITE
## O quadro da tela em que foi observada pela última vez (quem guarda é `AnimacoesDasUnidades`).
var vista_no_quadro := 0
## A posição no mapa da última observação em que o tempo andou.
var pos_vista := Vector2.ZERO

## Quando começou o `atacar`, o `defender` ou o `morrer`.
var _inicio := 0.0
var _agora := 0.0
var _ultimo_movimento := -INF
var _espera := 0
var _vida := 0.0
## Para onde o golpe em curso avança (comprimento 1).
var _rumo_do_golpe := Vector2.ZERO


func _init(o_id: int, a_arte: ArteDaUnidade, agora: float, pos: Vector2, espera: int, vida: float,
		direcao_inicial := DirecaoDaArte.SUL) -> void:
	id = o_id
	direcao = direcao_inicial
	arte = a_arte
	_agora = agora
	pos_vista = pos
	_espera = espera
	_vida = vida


## O tempo de jogo para as animações, em segundos: os passos rodados mais o que já correu do próximo.
## Não anda na pausa (o relógio não consome) e anda o dobro em 2x.
static func tempo_de_jogo(relogio: Relogio) -> float:
	return relogio.passo * Relogio.DURACAO_DO_PASSO + relogio.fracao_do_passo() * Relogio.DURACAO_DO_PASSO


## O que a tela viu da unidade neste quadro. `para_o_alvo`: do ponto dela ao do alvo (zero sem alvo).
func observar(agora: float, pos: Vector2, para_o_alvo: Vector2, espera: int, vida: float) -> void:
	if estado == Estado.MORRER:
		return
	# Tempo parado (pausa): nada muda, nem o que ela viu, para não ver de uma vez o que andou depois.
	if agora <= _agora:
		return
	_agora = agora
	var golpe := espera > _espera
	var dano := vida < _vida
	var movimento := pos - pos_vista
	_espera = espera
	_vida = vida
	pos_vista = pos
	var andou_agora := movimento.length_squared() > DirecaoDaArte.COMPRIMENTO_MINIMO * DirecaoDaArte.COMPRIMENTO_MINIMO
	if andou_agora:
		_ultimo_movimento = agora
	if golpe:
		_comecar(Estado.ATACAR, agora)
		direcao = DirecaoDaArte.de(para_o_alvo, direcao)
		_rumo_do_golpe = para_o_alvo.normalized() if para_o_alvo != Vector2.ZERO else DirecaoDaArte.vetor(direcao)
		return
	if dano and not _golpeando(agora) and not _tocando(Estado.DEFENDER, agora):
		_comecar(Estado.DEFENDER, agora)
		return
	if _tocando(Estado.DEFENDER, agora):
		return
	# Passado o golpe, só quem se mexeu agora deixa o `atacar`: quem deu um passo e já parou segue nele.
	if _tocando(Estado.ATACAR, agora) and (_golpeando(agora) or not andou_agora):
		return
	if agora - _ultimo_movimento <= TEMPO_PARA_PARAR:
		estado = Estado.ANDAR
		direcao = DirecaoDaArte.de(movimento, direcao)
	else:
		estado = Estado.PARADO
		direcao = DirecaoDaArte.de(para_o_alvo, direcao)


## Começou um `atacar` na observação de `agora`.
func golpeou_em(agora: float) -> bool:
	return estado == Estado.ATACAR and _inicio == agora


## Vira o golpe em curso para `rumo` (do ponto da unidade ao alvo); zero não muda nada. Para quem
## atira de longe, cujo alvo a tela só conhece pela flecha.
func virar_o_golpe_para(rumo: Vector2) -> void:
	if rumo == Vector2.ZERO:
		return
	direcao = DirecaoDaArte.de(rumo, direcao)
	_rumo_do_golpe = rumo.normalized()


func morrer(agora: float) -> void:
	_comecar(Estado.MORRER, agora)


## O quadro da linha (estado, direção) em `agora`, sempre dentro dela.
func quadro(agora: float) -> int:
	if arte == null:
		return 0
	if estado == Estado.PARADO:
		return 0
	var quantos := arte.quadros(estado, direcao)
	if estado == Estado.ANDAR:
		var desvio := id * DESVIO_POR_ID + fposmod(id * FRACAO_POR_ID, 1.0)
		return posmod(floori(agora * QUADROS_POR_SEGUNDO + desvio + FOLGA), quantos)
	return clampi(floori((agora - _inicio) * QUADROS_POR_SEGUNDO + FOLGA), 0, quantos - 1)


## Quanto o desenho avança na direção do golpe em `agora` (zero fora do `atacar`): sobe até
## `AVANCO_DO_GOLPE` e volta a zero, no tempo da animação ou em `TEMPO_DO_AVANCO`, o que for menor.
func avanco_do_golpe(agora: float) -> Vector2:
	if estado != Estado.ATACAR:
		return Vector2.ZERO
	var duracao := minf((1 if arte == null else arte.quadros(estado, direcao)) / QUADROS_POR_SEGUNDO, TEMPO_DO_AVANCO)
	var andamento := clampf((agora - _inicio) / duracao, 0.0, 1.0)
	return _rumo_do_golpe * AVANCO_DO_GOLPE * sin(PI * andamento)


## O corpo já ficou o tempo dele no chão.
func acabou(agora: float) -> bool:
	return estado == Estado.MORRER and agora - _inicio >= TEMPO_DO_CORPO - FOLGA


## 1 até o corpo começar a apagar; dali cai até 0 em `TEMPO_DO_APAGAR`.
func transparencia(agora: float) -> float:
	if estado != Estado.MORRER:
		return 1.0
	var falta := TEMPO_DO_CORPO - (agora - _inicio)
	return clampf(falta / TEMPO_DO_APAGAR, 0.0, 1.0)


func _comecar(novo: Estado, agora: float) -> void:
	estado = novo
	_inicio = agora


## O golpe em si do `atacar` em curso: os primeiros `TEMPO_DO_GOLPE` (a linha inteira, se for mais
## curta). Nele nada interrompe; no resto da linha (o preparo do golpe seguinte), o dano e o andar sim.
func _golpeando(agora: float) -> bool:
	return _tocando(Estado.ATACAR, agora) and agora - _inicio < TEMPO_DO_GOLPE - FOLGA


## O `atacar` ou o `defender` em curso ainda não passou do último quadro.
func _tocando(qual: Estado, agora: float) -> bool:
	if estado != qual:
		return false
	var quantos := 1 if arte == null else arte.quadros(estado, direcao)
	return (agora - _inicio) * QUADROS_POR_SEGUNDO + FOLGA < quantos
