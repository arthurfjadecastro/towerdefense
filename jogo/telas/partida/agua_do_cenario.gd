class_name AguaDoCenario
extends RefCounted
## A água animada do cenário pintado (#255): o material do chão pintado com o shader
## `agua_do_cenario.gdshader`, montado com os dados do `CenarioPintado`. Só desenho: não lê nem muda
## regra. O tempo é o de jogo, o mesmo das unidades (`AnimacaoDaUnidade.tempo_de_jogo`): a água para na
## pausa tática e na do menu e anda o dobro em 2x. O shader não tem relógio próprio: recebe o quadro
## inteiro da animação, só quando ele muda (6 vezes por segundo de jogo na praia).
##
## A `VistaDoMapa` cria esta peça só com a água ligada (`?agua=0` no link desliga) e com um cenário que
## tem os dados da água; senão o chão fica com o material simples, sem shader nenhum.

const SHADER := preload("res://telas/partida/agua_do_cenario.gdshader")
## Quantas cores cabem na rampa de cada região (o `rampa[24]` do shader: 3 regiões).
const CORES_POR_RAMPA := 8

## O material do chão pintado.
var material: ShaderMaterial
## O quadro da animação que o shader tem agora.
var quadro := 0
## Quantas vezes o quadro foi mandado ao shader (os testes conferem que é só quando ele muda).
var quadros_mandados := 0

var _cenario: CenarioPintado


## O material com a pintura, a máscara, os ladrilhos, as rampas e a câmera de referência do cenário (que
## precisa ter água: `CenarioPintado.tem_agua`). Começa no quadro 0.
func _init(cenario: CenarioPintado) -> void:
	_cenario = cenario
	material = ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("chao", cenario.textura_do_chao)
	material.set_shader_parameter("mascara", cenario.mascara_da_agua)
	material.set_shader_parameter("ladrilho_rio", cenario.ladrilho_do_rio)
	material.set_shader_parameter("ladrilho_queda", cenario.ladrilho_da_cachoeira)
	var r := cenario.retangulo_do_chao
	material.set_shader_parameter("retangulo", Vector4(r.position.x, r.position.y, r.end.x, r.end.y))
	material.set_shader_parameter("tamanho_chao", Vector2(cenario.textura_do_chao.get_size()))
	material.set_shader_parameter("pintura", cenario.medida_da_pintura())
	material.set_shader_parameter("vista_ref", cenario.vista_de_referencia())
	material.set_shader_parameter("velocidade", Vector3(cenario.velocidade_da_agua))
	material.set_shader_parameter("linhas_com_agua", Vector2(cenario.linhas_do_chao_com_agua()))
	material.set_shader_parameter("degraus_rio", cenario.degraus_do_rio)
	material.set_shader_parameter("degraus_queda", cenario.degraus_da_cachoeira)
	material.set_shader_parameter("degraus_riacho", cenario.degraus_do_riacho)
	material.set_shader_parameter("distancia_minima", float(cenario.distancia_minima_da_agua))
	material.set_shader_parameter("limiar_do_alfa", VistaDoMapa.LIMIAR_DO_ALFA_DA_PINTURA)
	# As três rampas, cada uma completada até CORES_POR_RAMPA com preto (nunca lido: o índice para na
	# última cor da região).
	var cores := PackedVector3Array()
	var quantas := Vector3i.ZERO
	var rampas := [cenario.rampa_do_rio, cenario.rampa_da_cachoeira, cenario.rampa_do_riacho]
	for regiao in rampas.size():
		var rampa: PackedColorArray = rampas[regiao]
		quantas[regiao] = rampa.size()
		for i in CORES_POR_RAMPA:
			var cor := rampa[i] if i < rampa.size() else Color.BLACK
			cores.append(Vector3(cor.r, cor.g, cor.b))
	material.set_shader_parameter("rampa", cores)
	material.set_shader_parameter("cores_na_rampa", quantas)
	material.set_shader_parameter("quadro", float(quadro))


## Chamada a cada quadro da tela com o tempo de jogo (s). Só mexe no material quando o quadro muda.
func atualizar(tempo_de_jogo: float) -> void:
	var novo := _cenario.quadro_da_agua(tempo_de_jogo)
	if novo == quadro:
		return
	quadro = novo
	quadros_mandados += 1
	material.set_shader_parameter("quadro", float(quadro))


## Se a água deve ficar ligada pelo link: `?agua=0` (web) ou `--agua=0` nos argumentos de usuário (PC)
## desliga; sem o parâmetro, ligada. Lido como o `?carga=N` (`ModoDeCarga.pedida`).
static func pedida() -> bool:
	if OS.has_feature("web"):
		return ligada_pelo_valor(JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('agua')"))
	return pedida_nos_argumentos(OS.get_cmdline_user_args())


## A chave pelos argumentos de usuário do PC (`--agua=0` desliga).
static func pedida_nos_argumentos(argumentos: PackedStringArray) -> bool:
	for argumento in argumentos:
		if argumento.begins_with("--agua="):
			return ligada_pelo_valor(argumento.trim_prefix("--agua="))
	return true


## O valor do parâmetro `agua` (nulo quando o link não o traz): só "0" desliga.
static func ligada_pelo_valor(valor: Variant) -> bool:
	if valor == null:
		return true
	return str(valor).strip_edges() != "0"
