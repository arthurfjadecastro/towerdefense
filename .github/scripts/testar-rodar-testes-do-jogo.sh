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

roda() { # roda <arquivo de saída> <código do Godot> [<modo>]; guarda o código em $codigo
	SAIDA_AO_VIVO="${3:-}" SAIDA_FALSA="$1" CODIGO_FALSO="$2" GODOT="$tmp/godot" bash "$script" > "$tmp/visto.txt" 2>&1
	codigo=$?
}

printf 'Tests                66
Passing Tests        66
---- All tests passed! ----
' > "$tmp/verde.txt"
printf 'Tests                66
Passing Tests        65
Failing Tests         1
' > "$tmp/falhou.txt"
printf 'SCRIPT ERROR: Parse Error: Identifier "Dano" not declared in the current scope.
   at: GDScript::reload (res://testes/nucleo/test_dano.gd:6)
Tests                39
Passing Tests        39
---- All tests passed! ----
' > "$tmp/quebrado.txt"

# Todos os casos rodam nos dois modos (1: ao vivo, com `tee`; 0: arquivo e `cat` no fim), e o mesmo
# caso tem de dar o mesmo código e a mesma saída nos dois.
for modo in 1 0; do
	m="modo $modo"
	roda "$tmp/verde.txt" 0 "$modo"
	if [ "$codigo" -eq 0 ]; then ok "$m: suíte sem erro continua verde"; else falha "$m: suíte sem erro continua verde (saiu $codigo)"; fi
	if cmp -s "$tmp/visto.txt" "$tmp/verde.txt"; then ok "$m: a saída do Godot aparece no log, uma vez só"; else falha "$m: a saída do Godot aparece no log, uma vez só"; fi

	roda "$tmp/falhou.txt" 1 "$modo"
	if [ "$codigo" -eq 1 ]; then ok "$m: teste falhando deixa vermelho"; else falha "$m: teste falhando deixa vermelho (saiu $codigo)"; fi

	roda "$tmp/falhou.txt" 3 "$modo"
	if [ "$codigo" -eq 3 ]; then ok "$m: o código do Godot é o que o script devolve"; else falha "$m: o código do Godot é o que o script devolve (saiu $codigo)"; fi
	if cmp -s "$tmp/visto.txt" "$tmp/falhou.txt"; then ok "$m: com o Godot em erro a saída ainda é impressa"; else falha "$m: com o Godot em erro a saída ainda é impressa"; fi

	roda "$tmp/quebrado.txt" 0 "$modo"
	if [ "$codigo" -eq 1 ]; then ok "$m: SCRIPT ERROR com código 0 do Godot dá 1"; else falha "$m: SCRIPT ERROR com código 0 do Godot dá 1 (saiu $codigo)"; fi
	if grep -q "não carregou" "$tmp/visto.txt"; then ok "$m: explica que um script não carregou"; else falha "$m: explica que um script não carregou"; fi
	if grep -q "SCRIPT ERROR: Parse Error" "$tmp/visto.txt"; then ok "$m: com SCRIPT ERROR a saída também é impressa"; else falha "$m: com SCRIPT ERROR a saída também é impressa"; fi
done

# Interrompido (o Godot manda TERM ao script depois de escrever): o que já havia sai no log, uma vez só.
cat > "$tmp/godot_travado" <<'FALSO'
#!/usr/bin/env bash
echo "linha antes de travar"
kill -TERM "$PPID" 2>/dev/null
sleep 1
FALSO
chmod +x "$tmp/godot_travado"
for modo in 1 0; do
	SAIDA_AO_VIVO="$modo" GODOT="$tmp/godot_travado" bash "$script" > "$tmp/visto.txt" 2>&1
	if [ "$(grep -c "linha antes de travar" "$tmp/visto.txt")" -eq 1 ]; then ok "modo $modo: interrompido, a saída que havia aparece uma vez só"; else falha "modo $modo: interrompido, a saída que havia aparece uma vez só"; fi
done

# Sem a variável, o sistema decide e o script roda do mesmo jeito.
roda "$tmp/verde.txt" 0
if [ "$codigo" -eq 0 ] && cmp -s "$tmp/visto.txt" "$tmp/verde.txt"; then ok "sem SAIDA_AO_VIVO, o sistema escolhe o modo e a saída é a mesma"; else falha "sem SAIDA_AO_VIVO, o sistema escolhe o modo e a saída é a mesma"; fi

GODOT="" bash "$script" > "$tmp/visto.txt" 2>&1
if [ $? -ne 0 ]; then ok "sem GODOT definido, falha"; else falha "sem GODOT definido, falha"; fi

if [ "$falhas" -gt 0 ]; then
	echo "$falhas verificação(ões) falharam"
	exit 1
fi
echo "todas as verificações passaram"
