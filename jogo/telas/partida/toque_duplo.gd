class_name ToqueDuplo
extends RefCounted
## Diz se um toque fecha um toque duplo: dois toques no mesmo alvo dentro da janela (GDD §3.1).

const JANELA_MS := 400
## Depois de um duplo aceito, os toques não formam duplo por este tempo: quatro toques
## rápidos antecipam uma onda, não duas.
const TRAVA_DEPOIS_DE_ACEITO_MS := 1000

var _alvo := -1
var _ultimo_ms := 0
var _tem_toque := false
var _travado_ate_ms := -1


## Registra um toque no alvo `alvo` no instante `agora_ms` e devolve verdadeiro se ele
## é o segundo de um toque duplo. Depois de um toque duplo, o terceiro toque começa de novo.
## Durante a trava o toque não conta para nada.
func tocar(alvo: int, agora_ms: int) -> bool:
	if agora_ms < _travado_ate_ms:
		_tem_toque = false
		return false
	if _tem_toque and alvo == _alvo and agora_ms - _ultimo_ms <= JANELA_MS:
		_tem_toque = false
		return true
	_tem_toque = true
	_alvo = alvo
	_ultimo_ms = agora_ms
	return false


## Avisa que o toque duplo foi aceito (começou ou antecipou uma onda): trava o duplo.
func registrar_aceito(agora_ms: int) -> void:
	_travado_ate_ms = agora_ms + TRAVA_DEPOIS_DE_ACEITO_MS
	_tem_toque = false


## Esquece o toque pendente (o alvo mudou de lugar), mas não a trava.
func reiniciar() -> void:
	_tem_toque = false
