#!/usr/bin/env bash
# Testa o rodar-testes-do-jogo.sh com um Godot de mentira.
# Uso: bash .github/scripts/testar-rodar-testes-do-jogo.sh
# Sai com código diferente de zero se alguma verificação falhar.
set -uo pipefail

script="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/rodar-testes-do-jogo.sh"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

falhas=0
ok() { echo "ok - $1"; }
falha() { echo "FALHOU - $1"; falhas=$((falhas + 1)); }

# Godot de mentira: imprime o arquivo de saída e termina com o código pedido.
cat > "$tmp/godot" <<'FALSO'
#!/usr/bin/env bash
cat "$SAIDA_FALSA"
exit "$CODIGO_FALSO"
FALSO
chmod +x "$tmp/godot"

roda() { # roda <arquivo de saída> <código do Godot>; guarda o código em $codigo
	SAIDA_FALSA="$1" CODIGO_FALSO="$2" GODOT="$tmp/godot" bash "$script" > "$tmp/visto.txt" 2>&1
	codigo=$?
}

printf 'Tests                66\nPassing Tests        66\n---- All tests passed! ----\n' > "$tmp/verde.txt"
printf 'Tests                66\nPassing Tests        65\nFailing Tests         1\n' > "$tmp/falhou.txt"
printf 'SCRIPT ERROR: Parse Error: Identifier "Dano" not declared in the current scope.\n   at: GDScript::reload (res://testes/nucleo/test_dano.gd:6)\nTests                39\nPassing Tests        39\n---- All tests passed! ----\n' > "$tmp/quebrado.txt"

roda "$tmp/verde.txt" 0
if [ "$codigo" -eq 0 ]; then ok "suíte sem erro continua verde"; else falha "suíte sem erro continua verde (saiu $codigo)"; fi
if grep -q "All tests passed" "$tmp/visto.txt"; then ok "a saída do Godot aparece no log"; else falha "a saída do Godot aparece no log"; fi

roda "$tmp/falhou.txt" 1
if [ "$codigo" -ne 0 ]; then ok "teste falhando deixa vermelho"; else falha "teste falhando deixa vermelho"; fi

roda "$tmp/quebrado.txt" 0
if [ "$codigo" -ne 0 ]; then ok "arquivo de teste quebrado deixa vermelho"; else falha "arquivo de teste quebrado deixa vermelho"; fi
if grep -q "não carregou" "$tmp/visto.txt"; then ok "explica que um script não carregou"; else falha "explica que um script não carregou"; fi

roda "$tmp/falhou.txt" 3
if [ "$codigo" -eq 3 ]; then ok "o código do Godot é o que o script devolve"; else falha "o código do Godot é o que o script devolve (saiu $codigo)"; fi
if grep -q "Failing Tests" "$tmp/visto.txt"; then ok "com o Godot em erro a saída ainda é impressa"; else falha "com o Godot em erro a saída ainda é impressa"; fi

roda "$tmp/quebrado.txt" 0
if [ "$codigo" -eq 1 ]; then ok "SCRIPT ERROR com código 0 do Godot dá 1"; else falha "SCRIPT ERROR com código 0 do Godot dá 1 (saiu $codigo)"; fi
if grep -q "SCRIPT ERROR: Parse Error" "$tmp/visto.txt"; then ok "com SCRIPT ERROR a saída também é impressa"; else falha "com SCRIPT ERROR a saída também é impressa"; fi

GODOT="" bash "$script" > "$tmp/visto.txt" 2>&1
if [ $? -ne 0 ]; then ok "sem GODOT definido, falha"; else falha "sem GODOT definido, falha"; fi

if [ "$falhas" -gt 0 ]; then
	echo "$falhas verificação(ões) falharam"
	exit 1
fi
echo "todas as verificações passaram"
