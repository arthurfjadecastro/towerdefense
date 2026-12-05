class_name ToqueDuplo
extends RefCounted
## Diz se um toque fecha um toque duplo: dois toques no mesmo alvo dentro da janela (GDD §3.1).

const JANELA_MS := 400

var _alvo := -1
var _ultimo_ms := 0
var _tem_toque := false


## Registra um toque no alvo `alvo` no instante `agora_ms` e devolve verdadeiro se ele
## é o segundo de um toque duplo. Depois de um toque duplo, o terceiro toque começa de novo.
func tocar(alvo: int, agora_ms: int) -> bool:
	if _tem_toque and alvo == _alvo and agora_ms - _ultimo_ms <= JANELA_MS:
		_tem_toque = false
		return true
	_tem_toque = true
	_alvo = alvo
	_ultimo_ms = agora_ms
	return false
