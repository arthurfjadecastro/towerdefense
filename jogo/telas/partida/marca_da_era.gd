class_name MarcaDaEra
extends Label3D
## O visual provisório das eras no castelo (#272, pedido do John em 16/12/2026; a arte do castelo troca por era
## em `VistaDoMapa.atualizar_era`): na muralha, logo abaixo da etiqueta `Castelo` (acima dela ficam as tropas paradas no
## portão), a era que vale ("Era II") e, durante a obra, o quanto ela andou ("Obra 40%"), pulsando de
## leve. Filha da etiqueta: some com ela quando o painel do castelo abre. Numa fase sem eras, não aparece.

const NUMEROS := ["I", "II", "III", "IV", "V"]
const TEXTO_DA_ERA := "Era %s"
const TEXTO_DA_OBRA := "Obra %d%%"
## A marca é menor que a etiqueta (48), para não disputar com ela.
const TAMANHO_DA_FONTE := 36
## O pulso da obra: o alfa vai de 1 a este valor e volta, uma vez por `PERIODO_DO_PULSO` segundos.
const ALFA_MINIMO_DO_PULSO := 0.55
const PERIODO_DO_PULSO := 1.0
## A obra em andamento, num dourado claro, para se ver que algo está acontecendo.
const COR_DA_OBRA := Color(1.0, 0.85, 0.45)


func _init() -> void:
	name = "MarcaDaEra"
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	no_depth_test = true
	shaded = false
	font_size = TAMANHO_DA_FONTE
	pixel_size = DesenhoDeTropas.TAMANHO_DO_PIXEL
	outline_size = DesenhoDeTropas.CONTORNO
	visible = false


## Chamado a cada quadro. `quantas_eras` é o tamanho da lista de eras da fase (0: a marca some); `tempo`,
## em segundos de jogo, faz o pulso (parado na pausa, como as unidades).
func mostrar(castelo: Castelo, quantas_eras: int, tempo: float) -> void:
	visible = quantas_eras > 0
	if not visible:
		return
	if castelo.era_em_obra != 0:
		text = TEXTO_DA_OBRA % roundi(castelo.fracao_da_obra() * 100.0)
		var onda := (cos(TAU * tempo / PERIODO_DO_PULSO) + 1.0) / 2.0
		modulate = Color(COR_DA_OBRA, lerpf(ALFA_MINIMO_DO_PULSO, 1.0, onda))
		return
	var numero: String = NUMEROS[castelo.era - 1] if castelo.era - 1 < NUMEROS.size() else str(castelo.era)
	text = TEXTO_DA_ERA % numero
	modulate = Color.WHITE
