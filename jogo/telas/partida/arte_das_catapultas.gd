class_name ArteDasCatapultas
extends RefCounted
## A arte da catapulta (#275, pedido do John no #291): por nível, a pose parada (com a pedra no copo) e a
## solta (logo depois do lançamento), no mesmo quadro. Lida de `arte/torres/catapultas.json` e dos PNGs que
## ele cita; nula se algo falta. A arte arremessa para a esquerda da tela.

const PASTA := "res://arte/torres/"

var paradas: Array[Texture2D] = []
var soltas: Array[Texture2D] = []
## O meio dos pés da máquina, em px a partir da esquerda (os pés ficam na última linha).
var base_x: Array[float] = []
var larguras: Array[int] = []
var alturas: Array[int] = []
## Quantos px abaixo dos pés do arqueiro da torre ficam os pés da máquina.
var assentos: Array[float] = []


func niveis() -> int:
	return paradas.size()


static func carregar(pasta := PASTA) -> ArteDasCatapultas:
	var caminho := pasta + "catapultas.json"
	if not FileAccess.file_exists(caminho):
		return null
	var medidas = JSON.parse_string(FileAccess.get_file_as_string(caminho))
	if not medidas is Dictionary:
		return null
	var arte := ArteDasCatapultas.new()
	var nivel := 1
	while (medidas as Dictionary).has("catapulta_%d" % nivel):
		var m: Dictionary = medidas["catapulta_%d" % nivel]
		var parada := FolhasDasUnidades._textura(pasta + "catapulta_%d.png" % nivel)
		var solta := FolhasDasUnidades._textura(pasta + "catapulta_%d_solta.png" % nivel)
		if parada == null or solta == null:
			return null
		arte.paradas.append(parada)
		arte.soltas.append(solta)
		arte.base_x.append(float(m["base_x"]))
		arte.larguras.append(int(m["largura"]))
		arte.alturas.append(int(m["altura"]))
		arte.assentos.append(float(m["assento"]))
		nivel += 1
	return arte if arte.niveis() > 0 else null
