class_name ArteDasTorres
extends RefCounted
## A arte provisória das torres (#264): por nível, o corpo, o parapeito da frente (desenhado por cima
## do arqueiro do topo, que fica atrás dele) e onde ficam os pés desse arqueiro. Lida de
## `arte/torres/torres.json` e dos PNGs que ele cita; nula se algo falta.

const PASTA := "res://arte/torres/"

var corpos: Array[Texture2D] = []
var frentes: Array[Texture2D] = []
## Em px da folha, a partir do canto de cima à esquerda.
var pes_do_arqueiro: Array[Vector2] = []
## O meio da base da torre, em px da folha (a base é a última linha).
var base_x: Array[float] = []
var alturas: Array[int] = []


func niveis() -> int:
	return corpos.size()


static func carregar(pasta := PASTA) -> ArteDasTorres:
	var caminho := pasta + "torres.json"
	if not FileAccess.file_exists(caminho):
		return null
	var medidas = JSON.parse_string(FileAccess.get_file_as_string(caminho))
	if not medidas is Dictionary:
		return null
	var arte := ArteDasTorres.new()
	var nivel := 1
	while (medidas as Dictionary).has("torre_%d" % nivel):
		var m: Dictionary = medidas["torre_%d" % nivel]
		var corpo := FolhasDasUnidades._textura(pasta + "torre_%d.png" % nivel)
		var frente := FolhasDasUnidades._textura(pasta + "torre_%d_frente.png" % nivel)
		if corpo == null or frente == null:
			return null
		arte.corpos.append(corpo)
		arte.frentes.append(frente)
		arte.pes_do_arqueiro.append(Vector2(m["pes_do_arqueiro"][0], m["pes_do_arqueiro"][1]))
		arte.base_x.append(float(m["base_x"]))
		arte.alturas.append(int(m["altura"]))
		nivel += 1
	return arte if arte.niveis() > 0 else null
