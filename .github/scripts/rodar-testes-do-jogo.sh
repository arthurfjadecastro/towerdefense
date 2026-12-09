#!/usr/bin/env bash
# Roda os testes do jogo (GUT) a partir da raiz do repositório.
# Uso: GODOT=<executável do Godot> bash .github/scripts/rodar-testes-do-jogo.sh
#
# Falha quando um teste falha e também quando algum script não carrega: nesse caso o
# Godot imprime "SCRIPT ERROR", o GUT pula o arquivo e termina com código 0, como se
# tudo tivesse passado.
set -uo pipefail

if [ -z "${GODOT:-}" ]; then
	echo "Defina GODOT com o caminho do executável do Godot." >&2
	exit 2
fi

# SAIDA_AO_VIVO=1 mostra a saída enquanto o Godot roda (`tee`); =0 grava no arquivo e imprime no fim.
# Sem a variável: ao vivo, menos no Windows (Git Bash), onde o pipe para o `tee` custa cerca de 12 ms
# por linha impressa, 26 s na suíte inteira (#170). Ao vivo o log do CI mostra onde travou.
if [ -z "${SAIDA_AO_VIVO:-}" ]; then
	case "$(uname -s)" in
		MINGW* | MSYS* | CYGWIN*) SAIDA_AO_VIVO=0 ;;
		*) SAIDA_AO_VIVO=1 ;;
	esac
fi

saida="$(mktemp)"
impresso=0
# Se o script for interrompido antes de imprimir, o que o Godot já escreveu não se perde.
terminar() {
	if [ "$impresso" -eq 0 ] && [ -s "$saida" ]; then
		cat "$saida"
	fi
	rm -f "$saida"
}
trap terminar EXIT
trap 'exit 143' INT TERM

comando=("$GODOT" --headless --path jogo -s addons/gut/gut_cmdln.gd -gdir=res://testes -ginclude_subdirs -gexit)
if [ "$SAIDA_AO_VIVO" = "1" ]; then
	impresso=1
	"${comando[@]}" 2>&1 | tee "$saida"
	codigo=${PIPESTATUS[0]}
else
	"${comando[@]}" > "$saida" 2>&1
	codigo=$?
	impresso=1
	cat "$saida"
fi

if grep -q "SCRIPT ERROR" "$saida"; then
	echo "::error::Algum script não carregou (veja as linhas com SCRIPT ERROR acima): os testes dele não rodaram."
	exit 1
fi
exit "$codigo"
