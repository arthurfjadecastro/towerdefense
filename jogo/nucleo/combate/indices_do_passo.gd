class_name IndicesDoPasso
extends RefCounted
## Os índices do passo do `Combate`, só para consulta por id (nunca percorridos). Montados de novo
## no começo de cada decisão de bloqueios (a primeira etapa de combate do passo) e descartados no
## fim da troca de golpes e no fim das mortes, quando as listas mudam; uma etapa que os encontra
## descartados monta-os. Entre esses pontos valem como estão: quem chama as etapas fora da ordem da
## `Partida` e muda as listas no meio (um teste) recebe índices velhos. Os `Projeteis` usam os
## mesmos, para achar o alvo de cada flecha.

var inimigo_por_id: Dictionary = {}
var unidade_por_id: Dictionary = {}
## Todas as unidades em campo, na ordem das tropas e, dentro delas, das unidades.
var unidades: Array[Unidade] = []
var valem := false


## Monta, se ainda não valem.
func montar(tropas: Tropas, inimigos: Array[Inimigo]) -> void:
	if valem:
		return
	unidades = []
	for tropa in tropas.em_campo:
		unidades.append_array(tropa.unidades)
	unidade_por_id = {}
	for unidade in unidades:
		unidade_por_id[unidade.id] = unidade
	inimigo_por_id = {}
	for inimigo in inimigos:
		inimigo_por_id[inimigo.id] = inimigo
	valem = true
