class_name DesenhoDosAvisos
extends Node3D
## O que os avisos do combate desenham no chão (T7, #117): o marcador vermelho no portão com o
## número de vidas que caíram, a travessia vermelha da rota por onde o inimigo veio e a linha fina
## que liga a tropa sob flechas ao atirador (GDD §3.4 e §11.4). Só mostra: quem decide é o
## `AvisosDoCombate`. Peças criadas uma vez; o resto é mostrar, esconder e mover só o que mudou.
## Sem MultiMesh (ver `DesenhoDeInimigos`).
##
## O vermelho tem quase a luminância da terra do mapa pintado (#255): o marcador, a travessia e a linha
## ganham uma borda vermelho-escura de fora (`ContornoEscuro`), que aparece sobre a grama, a terra e a água.

const COR := Color(1, 0.3, 0.25)
const COR_DA_TRAVESSIA := Color(1, 0.3, 0.25, 0.85)
const RAIO_DO_MARCADOR := 2.0
const ESPESSURA := 0.02
## Alturas do centro das peças: a travessia acima das faixas das rotas e abaixo do marco do portão
## (0,07); o marcador e a linha acima dele.
const Y_DA_TRAVESSIA := 0.06
const Y_DO_MARCADOR := 0.085
const Y_DA_LINHA := 0.09
const LARGURA_DA_LINHA := 0.2
const ALTURA_DO_TEXTO := 2.6
const TAMANHO_DA_FONTE := 96
## O texto do marcador é branco com contorno escuro: vermelho sobre o disco vermelho não se lia.
const COR_DO_TEXTO := Color.WHITE
const COR_DO_CONTORNO := Color(0.35, 0.05, 0.05)
const TAMANHO_DO_PIXEL := 0.02
const CONTORNO := 14
## A borda das peças no chão: o vermelho-escuro do contorno do contador das barras de vida.
const COR_DA_BORDA := BarrasDeVida.COR_DO_CONTORNO_DO_CONTADOR

var _marcador: MeshInstance3D
var _texto: Label3D
var _travessias: Array[MeshInstance3D] = []
var _linhas: Array[MeshInstance3D] = []
var _malha_da_linha: BoxMesh
var _material_da_linha: StandardMaterial3D
var _malha_da_borda_da_linha: ArrayMesh
var _material_da_borda: StandardMaterial3D
var _versao_vista := -1
## Quantas linhas estão em uso e quantas posições de linha foram gravadas (os testes conferem).
var _em_uso := 0
var _posicoes_gravadas := 0
## Quantas vezes a visibilidade de uma travessia foi gravada (só nas trocas do piscar).
var visibilidades_gravadas := 0


## Cria o marcador, a travessia de cada rota e o texto. Montar de novo apaga o que havia.
func montar(fase: FichaFase) -> void:
	for filho in get_children():
		remove_child(filho)
		filho.queue_free()
	_travessias.clear()
	_linhas.clear()
	_versao_vista = -1
	_em_uso = 0
	_material_da_borda = ContornoEscuro.material(COR_DA_BORDA)
	var disco := CylinderMesh.new()
	disco.top_radius = RAIO_DO_MARCADOR
	disco.bottom_radius = RAIO_DO_MARCADOR
	disco.height = ESPESSURA
	disco.radial_segments = 32
	disco.rings = 1
	_marcador = _peca("MarcadorDeVida", disco, COR, Vector3(fase.portao.x, Y_DO_MARCADOR, fase.portao.y))
	ContornoEscuro.em(_marcador, ContornoEscuro.anel(RAIO_DO_MARCADOR, RAIO_DO_MARCADOR + ContornoEscuro.LARGURA),
			_material_da_borda, ESPESSURA / 2.0)
	_texto = Label3D.new()
	_texto.name = "TextoDoMarcador"
	_texto.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_texto.no_depth_test = true
	_texto.shaded = false
	_texto.font_size = TAMANHO_DA_FONTE
	_texto.pixel_size = TAMANHO_DO_PIXEL
	_texto.outline_size = CONTORNO
	_texto.modulate = COR_DO_TEXTO
	_texto.outline_modulate = COR_DO_CONTORNO
	_texto.position = Vector3(fase.portao.x, ALTURA_DO_TEXTO, fase.portao.y)
	_texto.visible = false
	add_child(_texto)
	for rota in fase.rotas.size():
		var fim := fase.rotas[rota][fase.rotas[rota].size() - 1]
		var faixa := BoxMesh.new()
		faixa.size = Vector3(fase.largura_da_rota, ESPESSURA, fim.distance_to(fase.portao))
		var peca := _peca("TravessiaVermelha%d" % rota, faixa, COR_DA_TRAVESSIA,
				Vector3((fim.x + fase.portao.x) / 2.0, Y_DA_TRAVESSIA, (fim.y + fase.portao.y) / 2.0))
		peca.rotation.y = atan2(fase.portao.x - fim.x, fase.portao.y - fim.y)
		ContornoEscuro.em(peca, ContornoEscuro.trilhos(faixa.size.x, faixa.size.z), _material_da_borda, ESPESSURA / 2.0)
		_travessias.append(peca)
	_malha_da_linha = BoxMesh.new()
	_malha_da_linha.size = Vector3(LARGURA_DA_LINHA, ESPESSURA, 1.0)
	_material_da_linha = material_sem_luz(COR)
	# Com 1 u de comprimento, como a malha da linha: a escala de cada linha estica a borda junto.
	_malha_da_borda_da_linha = ContornoEscuro.trilhos(LARGURA_DA_LINHA, 1.0)


## O marcador, o texto e as travessias só mudam quando um aviso nasce ou some; as linhas seguem a
## tropa e o atirador e só são regravadas quando um dos pontos se mexeu.
func atualizar(avisos: AvisosDoCombate, partida: Partida, desenho_de_inimigos: DesenhoDeInimigos = null) -> void:
	if avisos.versao != _versao_vista:
		_versao_vista = avisos.versao
		_marcador.visible = avisos.marcador_no_portao()
		_texto.visible = avisos.marcador_no_portao()
		if avisos.marcador_no_portao() and _texto.text != avisos.texto_do_marcador():
			_texto.text = avisos.texto_do_marcador()
	# A travessia pisca: só `visible` muda, e só quando a fase do tempo muda.
	for rota in _travessias.size():
		var acesa := avisos.rota_acesa(rota)
		if _travessias[rota].visible != acesa:
			_travessias[rota].visible = acesa
			visibilidades_gravadas += 1
	var pontos := avisos.linhas(partida, desenho_de_inimigos)
	_em_uso = pontos.size() / 2
	for i in _em_uso:
		_posicionar(_linha(i), pontos[2 * i], pontos[2 * i + 1])
	for i in range(_em_uso, _linhas.size()):
		if _linhas[i].visible:
			_linhas[i].visible = false


func marcador_visivel() -> bool:
	return _marcador.visible


func texto_do_marcador() -> String:
	return _texto.text if _texto.visible else ""


func travessia_visivel(rota: int) -> bool:
	return _travessias[rota].visible


func linhas_visiveis() -> int:
	var total := 0
	for linha in _linhas:
		if linha.visible:
			total += 1
	return total


func posicoes_gravadas() -> int:
	return _posicoes_gravadas


func _posicionar(peca: MeshInstance3D, de: Vector2, ate: Vector2) -> void:
	var meio := Vector3((de.x + ate.x) / 2.0, Y_DA_LINHA, (de.y + ate.y) / 2.0)
	var comprimento := maxf(de.distance_to(ate), 0.01)
	if peca.position != meio or not is_equal_approx(peca.scale.z, comprimento):
		peca.position = meio
		peca.scale = Vector3(1, 1, comprimento)
		peca.rotation.y = atan2(ate.x - de.x, ate.y - de.y)
		_posicoes_gravadas += 1
	if not peca.visible:
		peca.visible = true


func _linha(indice: int) -> MeshInstance3D:
	while _linhas.size() <= indice:
		var nova := MeshInstance3D.new()
		nova.name = "LinhaAteOAtirador"
		nova.mesh = _malha_da_linha
		nova.material_override = _material_da_linha
		nova.visible = false
		add_child(nova)
		ContornoEscuro.em(nova, _malha_da_borda_da_linha, _material_da_borda, ESPESSURA / 2.0)
		_linhas.append(nova)
	return _linhas[indice]


func _peca(nome: String, malha: PrimitiveMesh, cor: Color, posicao: Vector3) -> MeshInstance3D:
	var no := MeshInstance3D.new()
	no.name = nome
	no.mesh = malha
	no.material_override = material_sem_luz(cor)
	no.position = posicao
	no.visible = false
	add_child(no)
	return no


## O material dos avisos: sem luz e, com alfa abaixo de 1, transparente. O `AquecimentoDosMateriais`
## usa o mesmo, para compilar o shader da travessia antes da luta.
static func material_sem_luz(cor: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = cor
	if cor.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material
