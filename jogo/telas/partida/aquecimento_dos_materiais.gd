class_name AquecimentoDosMateriais
extends Node3D
## No renderizador Compatibility, o primeiro desenho de um material compila o shader dele no meio do
## quadro. Na web com desenho por software, isso dava um quadro de 60 a 70 ms (medido em 2x, #197) em
## dois momentos da luta: a primeira morte (o corpo que apaga, `PecaDeArte.nova(true)`) e a primeira
## vida perdida (a travessia vermelha de `DesenhoDosAvisos`, transparente e sem luz). Antes da arte, o
## castelo-caixa translúcido compilava o segundo ao montar, sem querer.
##
## A tela monta isto antes do primeiro quadro: um corpo e uma caixa com esses materiais, de alfa 0 (o
## desenho não muda nada na tela), desenhados nos primeiros quadros; depois o nó se apaga.

## O primeiro `_process` vem antes do primeiro desenho: com 3, as peças são desenhadas ao menos duas vezes.
const QUADROS := 3
const INVISIVEL := Color(1, 1, 1, 0)

var _quadros := 0


## `ponto`: onde a câmera vê (o portão), para as peças não ficarem fora do enquadramento e serem puladas.
func montar(folhas: FolhasDasUnidades, ponto: Vector3) -> void:
	var arte := folhas.arte(FolhasDasUnidades.LADO_DO_INIMIGO, FichaUnidade.Linha.INFANTARIA)
	if arte != null:
		var corpo := PecaDeArte.nova(true)
		corpo.name = "Corpo"
		var morto := AnimacaoDaUnidade.new(0, arte, 0.0, Vector2.ZERO, 0, 0.0)
		morto.morrer(0.0)
		PecaDeArte.pintar(corpo, arte, morto, 0.0, folhas.tamanho_do_pixel_da_arte())
		corpo.modulate = INVISIVEL
		corpo.position = ponto
		corpo.visible = true
		add_child(corpo)
	var caixa := MeshInstance3D.new()
	caixa.name = "Transparente"
	caixa.mesh = BoxMesh.new()
	# A cor é um parâmetro e não troca o shader: alfa 0 compila o mesmo da travessia.
	caixa.material_override = DesenhoDosAvisos.material_sem_luz(INVISIVEL)
	caixa.position = ponto
	add_child(caixa)


func _process(_delta: float) -> void:
	_quadros += 1
	if _quadros >= QUADROS:
		queue_free()
