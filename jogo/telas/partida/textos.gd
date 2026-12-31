class_name Textos
extends RefCounted
## Ajudante só da tela: o texto de uma contagem, no plural certo, e o ponto do milhar.

## "1 Arqueiro", "2 Arqueiros", "0 Arqueiros". Sem `plural`, vale o nome com "s" no fim (nome que
## já termina em "s" fica como está); com `plural`, ele vale para qualquer quantidade diferente de 1.
static func contagem(quantos: int, nome: String, plural := "") -> String:
	if quantos == 1:
		return "%d %s" % [quantos, nome]
	if not plural.is_empty():
		return "%d %s" % [quantos, plural]
	if nome.ends_with("s"):
		return "%d %s" % [quantos, nome]
	return "%d %ss" % [quantos, nome]


## O número com o ponto do milhar: "950", "1.000", "13.779".
static func milhar(numero: int) -> String:
	var algarismos := str(absi(numero))
	var texto := ""
	while algarismos.length() > 3:
		texto = "." + algarismos.right(3) + texto
		algarismos = algarismos.left(algarismos.length() - 3)
	return ("-" if numero < 0 else "") + algarismos + texto
