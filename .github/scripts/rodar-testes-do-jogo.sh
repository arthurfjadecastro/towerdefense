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

saida="$(mktemp)"
trap 'rm -f "$saida"' EXIT

"$GODOT" --headless --path jogo -s addons/gut/gut_cmdln.gd -gdir=res://testes -ginclude_subdirs -gexit 2>&1 | tee "$saida"
codigo=${PIPESTATUS[0]}

if grep -q "SCRIPT ERROR" "$saida"; then
	echo "::error::Algum script não carregou (veja as linhas com SCRIPT ERROR acima): os testes dele não rodaram."
	exit 1
fi
exit "$codigo"
