class_name IndicesDoPasso
extends RefCounted
## Os índices do passo, só para consulta por id (nunca percorridos), e a lista das unidades em
## campo. A `Partida` os monta no começo das etapas de combate, depois de as ondas criarem os
## inimigos do passo, e as etapas os recebem por parâmetro. Valem até as mortes: entre a montagem
## e elas nenhuma etapa cria nem tira inimigo ou unidade, e depois delas nenhuma etapa do passo os
## usa. Quem chama as etapas fora da `Partida` (um teste) monta os seus. Os contêineres são os
## mesmos de um passo para o outro: só o conteúdo é refeito.

var inimigo_por_id: Dictionary = {}
var unidade_por_id: Dictionary = {}
## Todas as unidades em campo, na ordem das tropas e, dentro delas, das unidades.
var unidades: Array[Unidade] = []


func montar(tropas: Tropas, inimigos: Array[Inimigo]) -> void:
	unidades.clear()
	for tropa in tropas.em_campo:
		unidades.append_array(tropa.unidades)
	unidade_por_id.clear()
	for unidade in unidades:
		unidade_por_id[unidade.id] = unidade
	inimigo_por_id.clear()
	for inimigo in inimigos:
		inimigo_por_id[inimigo.id] = inimigo
