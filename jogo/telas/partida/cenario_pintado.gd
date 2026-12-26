class_name CenarioPintado
extends Resource
## O cenário pintado de uma fase (#255): o que a tela precisa para desenhar a fase com a pintura no
## lugar das formas lisas. Só da tela: o núcleo e as fichas das fases não o conhecem. Mora junto da arte,
## em `res://arte/cenarios/<id da fase>/cenario.tres`, e a `VistaDoMapa` o acha pelo id da fase (fase
## sem a pasta é desenhada lisa, como as de fábrica dos testes).

## Onde fica o cenário de cada fase; `%s` é o id da fase.
const CAMINHO := "res://arte/cenarios/%s/cenario.tres"

## A pintura do chão, projetada no plano do chão (vista de cima, x para a direita, z para a câmera).
## Os texels fora do que a câmera de referência via são transparentes: ali aparece a reserva.
@export var textura_do_chao: Texture2D
## Onde o plano da pintura fica no chão, em x e z do mundo. O canto de x e z menores é a UV (0, 0).
@export var retangulo_do_chao: Rect2
## A reserva: a cor de fundo da vista com cenário, que aparece onde a pintura não chega (as telas que
## enxergam além dela, como o tablet): a grama média da pintura (na praia, `Color8(90, 122, 5)`).
@export var cor_da_reserva: Color

@export_group("Castelo")
## A arte do castelo no lugar da de antes: desenhada com as regras de sempre (`VistaDoMapa`: 18 u de
## largura, a altura na proporção da arte, a base no chão recuada do portão).
@export var arte_do_castelo: Texture2D
## A mesma arte com o portão aberto (do mesmo tamanho): aparece enquanto uma tropa passa por ele
## (`VistaDoMapa.atualizar_portao`). Nula: o portão não abre.
@export var arte_do_castelo_aberto: Texture2D
## As artes do castelo das eras seguintes, fechadas, na ordem das eras a partir da 2 (a da era 1 é
## `arte_do_castelo`). Cada uma é maior que a anterior (#301), mas só pelos lados: no `miolo_do_castelo`
## nenhuma passa da altura da arte da era 1. A arte maior fica centrada na largura e colada embaixo, com
## o pixel da era 1, para o miolo e o portão caírem no mesmo lugar do mapa. Lista vazia ou posição nula:
## a era usa a arte da era anterior que existir (no fim, a da era 1). `VistaDoMapa.atualizar_era` escolhe.
@export var artes_do_castelo_das_eras: Array[Texture2D] = []
## As mesmas artes com o portão aberto, na mesma ordem e com a mesma regra de reserva.
@export var artes_do_castelo_aberto_das_eras: Array[Texture2D] = []
## O miolo do castelo: as colunas de `arte_do_castelo` (da primeira até antes da segunda, a partir de 0)
## em que as eras seguintes não passam da altura dela, o arco do portão. Fora dele (as torres dos lados e
## o que nascer para fora) a arte das eras pode crescer.
@export var miolo_do_castelo: Vector2i
## A linha dessa arte (de cima, a partir de 0) em que fica o centro da etiqueta `Castelo`: na muralha,
## acima do portão do desenho (na praia, em `troia_castelo.png`, a 36 de 88; até 22/12/2026, a 46 de 116,
## na ponta do arco do portão).
@export var linha_da_etiqueta_no_castelo: int
## O portão do desenho nessa arte, em colunas e linhas (de cima à esquerda, a partir de 0): a porta com
## a moldura do arco, até a base. Nenhum enfeite pode cobri-lo (o teste dos enfeites lê daqui), e só nele
## a arte aberta de cada era difere da fechada (com a arte da era centrada e colada embaixo).
@export var portao_no_castelo: Rect2i
## Os arredores do castelo (#301, pedido do John em 26/12/2026): o castelo de ponta a ponta da tela, com
## torres e telhados em volta do corpo. Uma peça por era, a partir da era 1, desenhada em volta de
## `arte_do_castelo` (o corpo) com o mesmo pixel, centrada e com a última linha no chão: os lados e a
## faixa abaixo do pé do portão. O retângulo do corpo fica vazio na peça. Lista vazia: sem arredores, o
## corpo fica com a base no chão. Posição que falta: a da era anterior que existir.
@export var artes_dos_arredores_do_castelo: Array[Texture2D] = []
## Quantas linhas das peças dos arredores ficam abaixo do pé do portão: com arredores, o corpo sobe isso.
@export var base_dos_arredores_do_castelo: int

@export_group("Pontos de torre")
## O disco de cada ponto de torre: deitado no chão, centrado no ponto da ficha (a pintura não tem os
## discos: mudou um ponto, o disco vai junto).
@export var arte_do_disco: Texture2D
## O diâmetro do disco no chão, em u.
@export var diametro_do_disco: float

@export_group("Enfeites")
## Tochas, tendas: artes em pé no chão, só de enfeite.
@export var enfeites: Array[EnfeiteDoCenario]

@export_group("Água")
## A água animada (#255): o shader `agua_do_cenario.gdshader` no material do chão pintado (`AguaDoCenario`)
## anima o rio, a cachoeira e o riacho em passos de pixel inteiro da pintura. Sem estes dados (ou com a
## água desligada), o chão usa o material simples.
##
## A máscara, na grade da pintura (o núcleo mais a margem espelhada dos dois lados): dados nos canais, não
## cor. R = região × 60 (1 rio, 2 cachoeira, 3 riacho; 0 fora da água), G = distância à margem (px),
## B = índice da cor calma na rampa da região × 20.
@export var mascara_da_agua: Texture2D
## Os ladrilhos de ondinhas: degraus no canal R (0 nada, 85 claro, 170 brilho, 255 sombra), com
## repetição. O do rio também serve ao riacho, lido em pé.
@export var ladrilho_do_rio: Texture2D
@export var ladrilho_da_cachoeira: Texture2D
## As cores de cada região, da mais escura à mais clara, todas tiradas da pintura (sRGB). No máximo
## `AguaDoCenario.CORES_POR_RAMPA` em cada uma.
@export var rampa_do_rio: PackedColorArray
@export var rampa_da_cachoeira: PackedColorArray
@export var rampa_do_riacho: PackedColorArray
## A margem espelhada da pintura, em px, de cada lado do núcleo (a máscara tem o núcleo mais duas).
@export var margem_da_pintura: int
## A câmera em que a pintura foi feita (a da tela de 1080 x 3000): o shader leva cada texel do chão a ela
## para achar o pixel da pintura (e da máscara) que ele copia. Não é a câmera do jogo.
@export var camera_de_referencia: Transform3D
## O campo de visão vertical, em graus (a câmera do jogo mantém a altura).
@export var fov_da_camera_de_referencia: float
## A tela da câmera de referência, em px: dá a proporção da projeção.
@export var tela_da_camera_de_referencia: Vector2i
@export var perto_da_camera_de_referencia: float
@export var longe_da_camera_de_referencia: float
## Quadros da animação por segundo de jogo e o laço (o quadro volta a 0 depois de tantos).
@export var quadros_por_segundo_da_agua: float
@export var laco_da_agua: int
## Quanto o ladrilho anda por quadro, em px da pintura: o rio para a direita (x), a cachoeira (y) e o
## riacho (z) para baixo.
@export var velocidade_da_agua: Vector3i
## Quantas cores da rampa o ladrilho sobe ou desce em cada degrau (claro, brilho, sombra), por região:
## dependem das rampas (o riacho tem uma cor a mais).
@export var degraus_do_rio: Vector3i
@export var degraus_da_cachoeira: Vector3i
@export var degraus_do_riacho: Vector3i
## A distância à margem (px, o canal G da máscara) a partir da qual o ladrilho vale.
@export var distancia_minima_da_agua: int
## A última linha da máscara (de cima, a partir de 0) com algum pixel de água: abaixo dela o shader nem
## faz a conta (`linhas_do_chao_com_agua`). Calculada da máscara (um teste confere); muda com a máscara.
@export var ultima_linha_com_agua: int

@export_group("Geometria da pintura")
## A geometria da fase em que a pintura foi feita: uma cópia, conferida contra a ficha da fase
## (`diferencas`) por um teste (a trava de `testes/dados/`) e pela `VistaDoMapa` ao montar, que desenha
## liso se não bate. Mudou a ficha, a pintura fica errada: refaça a pintura ou o cenário. Os pontos de
## torre não entram: os discos são desenhados por cima, no lugar da ficha.
@export var rotas: Array[PackedVector2Array]
@export var portao: Vector2
@export var limites: Rect2
@export var centro_do_castelo: Vector2
@export var raio_do_castelo: float
@export var largura_da_rota: float


## O que fazer quando a geometria gravada não é a da fase (a trava de `testes/dados/` e o aviso da vista).
const MENSAGEM_DA_TRAVA := "A pintura do cenário foi feita para outra geometria: refaça a pintura (veja jogo/arte/cenarios/praia_de_troia/LEIAME.md) ou atualize o cenário."


## O que difere entre a geometria em que a pintura foi feita e a da `fase`: as rotas ponto a ponto, o
## portão, os limites, a largura da rota e o centro e o raio do castelo que valem de fato (os do `Mapa`
## da fase: sem centro próprio, o centro é o portão). Vazio se tudo bate. Os pontos de torre não entram.
func diferencas(fase: FichaFase) -> Array[String]:
	var lista: Array[String] = []
	if rotas.size() != fase.rotas.size():
		lista.append("rotas: %d no cenário, %d na fase" % [rotas.size(), fase.rotas.size()])
	else:
		for i in fase.rotas.size():
			var pintada := rotas[i]
			var da_fase := fase.rotas[i]
			if pintada.size() != da_fase.size():
				lista.append("rota %d: %d pontos no cenário, %d na fase" % [i, pintada.size(), da_fase.size()])
				continue
			for j in da_fase.size():
				if pintada[j] != da_fase[j]:
					lista.append("rota %d, ponto %d: %s no cenário, %s na fase" % [i, j, pintada[j], da_fase[j]])
	if portao != fase.portao:
		lista.append("portão: %s no cenário, %s na fase" % [portao, fase.portao])
	if limites != fase.limites:
		lista.append("limites: %s no cenário, %s na fase" % [limites, fase.limites])
	var mapa := Mapa.new(fase)
	if centro_do_castelo != mapa.centro_do_castelo:
		lista.append("centro do castelo: %s no cenário, %s na fase" % [centro_do_castelo, mapa.centro_do_castelo])
	if raio_do_castelo != mapa.raio_do_castelo:
		lista.append("raio do castelo: %s no cenário, %s na fase" % [raio_do_castelo, mapa.raio_do_castelo])
	if largura_da_rota != fase.largura_da_rota:
		lista.append("largura da rota: %s no cenário, %s na fase" % [largura_da_rota, fase.largura_da_rota])
	return lista


## Se o cenário tem tudo o que a água precisa (máscara, ladrilhos, as três rampas, a câmera e o ritmo).
func tem_agua() -> bool:
	for rampa in [rampa_do_rio, rampa_da_cachoeira, rampa_do_riacho]:
		if rampa.is_empty() or rampa.size() > AguaDoCenario.CORES_POR_RAMPA:
			return false
	return (mascara_da_agua != null and ladrilho_do_rio != null and ladrilho_da_cachoeira != null
			and fov_da_camera_de_referencia > 0.0
			and tela_da_camera_de_referencia.x > 0 and tela_da_camera_de_referencia.y > 0
			and quadros_por_segundo_da_agua > 0.0 and laco_da_agua > 0)


## O que `na_grade` e `pixel_da_pintura` devolvem quando o ponto cai acima ou abaixo da pintura: ali o
## shader não lê a máscara e fica a cor da pintura projetada.
const FORA_DA_GRADE := Vector2i(-1, -1)
## Linhas da pintura projetada (texels do chão) somadas depois da última que pode ter água.
const FOLGA_DAS_LINHAS_COM_AGUA := 2


## O pixel da grade da pintura em `p` (px contínuos de `na_pintura`), como no shader: a coluna fora da
## grade é espelhada (como `projetar.py --espelhar`) e presa a ela; a linha fora de [0, altura) dá
## `FORA_DA_GRADE`.
func na_grade(p: Vector2) -> Vector2i:
	var pintura := medida_da_pintura()
	if p.y < 0.0 or p.y >= pintura.y:
		return FORA_DA_GRADE
	var largura := pintura.x + 2.0 * pintura.z
	var u := -p.x if p.x < 0.0 else p.x
	u = 2.0 * largura - u if u >= largura else u
	return Vector2i(clampi(floori(u), 0, int(largura) - 1), floori(p.y))


## O centro do texel da pintura projetada (a textura do chão) em que o ponto do chão cai: é ele que o
## shader leva à pintura.
func centro_do_texel_do_chao(ponto: Vector2) -> Vector2:
	var tamanho := Vector2(textura_do_chao.get_size())
	var texel := ((ponto - retangulo_do_chao.position) / retangulo_do_chao.size * tamanho).floor()
	texel = texel.clamp(Vector2.ZERO, tamanho - Vector2.ONE)
	return retangulo_do_chao.position + (texel + Vector2(0.5, 0.5)) / tamanho * retangulo_do_chao.size


## As linhas da pintura projetada (texels do chão, de cima, a partir de 0) em que o shader faz a conta da
## água: da primeira que cai dentro da grade da pintura até a última que cai numa linha até
## `ultima_linha_com_agua`, mais `FOLGA_DAS_LINHAS_COM_AGUA`. Fora delas, a cor é a da pintura sem
## conta nenhuma. A linha da pintura só depende de z (a câmera de referência não gira de lado), e cresce
## com ele: uma conta por linha do chão basta.
func linhas_do_chao_com_agua() -> Vector2i:
	var altura := textura_do_chao.get_height()
	var primeira := altura
	var ultima := -1
	var vista := vista_de_referencia()
	for j in altura:
		var z := retangulo_do_chao.position.y + (j + 0.5) / altura * retangulo_do_chao.size.y
		var v := _na_pintura_pela(vista, Vector2(0.0, z)).y
		if v < 0.0:
			continue
		primeira = mini(primeira, j)
		if floori(v) > ultima_linha_com_agua:
			break
		ultima = j
	return Vector2i(primeira, mini(ultima + FOLGA_DAS_LINHAS_COM_AGUA, altura - 1))


## O tamanho da pintura em px: largura do núcleo, altura e a margem espelhada (a máscara tem o núcleo
## mais as duas margens).
func medida_da_pintura() -> Vector3:
	if mascara_da_agua == null:
		return Vector3.ZERO
	return Vector3(mascara_da_agua.get_width() - 2 * margem_da_pintura, mascara_da_agua.get_height(), margem_da_pintura)


## Projeção × vista da câmera de referência (o `vista_ref` do shader).
func vista_de_referencia() -> Projection:
	var proporcao := float(tela_da_camera_de_referencia.x) / float(tela_da_camera_de_referencia.y)
	var projecao := Projection.create_perspective(fov_da_camera_de_referencia, proporcao,
			perto_da_camera_de_referencia, longe_da_camera_de_referencia)
	return projecao * Projection(camera_de_referencia.affine_inverse())


## Onde um ponto do chão (x, z do mundo) cai na pintura, em px contínuos (coluna com a margem, linha),
## sem espelho: a conta do shader e do `projetar.py`.
func na_pintura(ponto_no_chao: Vector2) -> Vector2:
	return _na_pintura_pela(vista_de_referencia(), ponto_no_chao)


## `na_pintura` com a vista de referência já calculada (`vista_de_referencia()`), para os laços que fazem
## a conta em muitos pontos: a vista é calculada uma vez por chamada do laço, nunca guardada.
func _na_pintura_pela(vista: Projection, ponto_no_chao: Vector2) -> Vector2:
	var clip := vista * Vector4(ponto_no_chao.x, 0.0, ponto_no_chao.y, 1.0)
	var ndc := Vector2(clip.x, clip.y) / clip.w
	var pintura := medida_da_pintura()
	return Vector2((ndc.x * 0.5 + 0.5) * pintura.x + pintura.z, (0.5 - ndc.y * 0.5) * pintura.y)


## O pixel da pintura (e da máscara) que um ponto do chão copia, pela conta do shader: o centro do texel
## do chão, a câmera de referência e a grade (`FORA_DA_GRADE` acima ou abaixo da pintura).
func pixel_da_pintura(ponto_no_chao: Vector2) -> Vector2i:
	return na_grade(na_pintura(centro_do_texel_do_chao(ponto_no_chao)))


## O quadro da animação da água no tempo de jogo (s): `floor(tempo × quadros por segundo)` no laço. A
## folga é a das unidades (`AnimacaoDaUnidade.FOLGA`, um décimo de milésimo de quadro): evita que um sexto
## de segundo somado em passos vire 0,9999.
func quadro_da_agua(tempo_de_jogo: float) -> int:
	return posmod(floori(tempo_de_jogo * quadros_por_segundo_da_agua + AnimacaoDaUnidade.FOLGA), laco_da_agua)


## O cenário da fase de id `id_da_fase`, ou nulo se ela não tem um.
static func da_fase(id_da_fase: StringName) -> CenarioPintado:
	var caminho := CAMINHO % id_da_fase
	if not ResourceLoader.exists(caminho):
		return null
	return load(caminho) as CenarioPintado
