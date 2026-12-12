#!/usr/bin/env bash
# Testa o publicar-pages.sh contra um repositório bare temporário.
# Uso: bash .github/scripts/testar-publicar-pages.sh
# Sai com código diferente de zero se alguma verificação falhar.
set -euo pipefail

script="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/publicar-pages.sh"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

falhas=0
ok() { echo "ok - $1"; }
falha() { echo "FALHOU - $1"; falhas=$((falhas + 1)); }

confere_existe() { if [ -e "$olhar/$1" ]; then ok "$2"; else falha "$2"; fi; }
confere_ausente() { if [ ! -e "$olhar/$1" ]; then ok "$2"; else falha "$2"; fi; }
confere_conteudo() {
	if [ "$(cat "$olhar/$1" 2>/dev/null)" = "$2" ]; then ok "$3"; else falha "$3"; fi
}

# Repositório remoto (bare) com um commit qualquer no main, sem gh-pages.
git init -q --bare "$tmp/remoto.git"
remoto="file://$tmp/remoto.git"
git init -q "$tmp/semente"
git -C "$tmp/semente" -c user.name=t -c user.email=t@t commit -q --allow-empty -m inicio
git -C "$tmp/semente" push -q "$remoto" HEAD:refs/heads/main

# Builds de mentira.
mkdir -p "$tmp/build-pr1" "$tmp/build-main1" "$tmp/build-main2" "$tmp/build-pr2"
echo "pr7 v1" > "$tmp/build-pr1/index.html"
echo "main v1" > "$tmp/build-main1/index.html"
echo "antigo" > "$tmp/build-main1/velho.js"
echo "main v2" > "$tmp/build-main2/index.html"
echo "pr7 v2" > "$tmp/build-pr2/index.html"

olhar="$tmp/olhar"
atualiza_olhar() {
	rm -rf "$olhar"
	git clone -q --branch gh-pages "$remoto" "$olhar"
}
ultima_mensagem() { git -C "$olhar" log -1 --format=%s; }
total_commits() { git -C "$olhar" rev-list --count HEAD; }

echo "# 0a. --remover sem gh-pages: sai 0 e não cria nada"
if bash "$script" --remover pr-7 "$remoto" "pr-7 removido"; then
	ok "--remover sem gh-pages sai 0"
else
	falha "--remover sem gh-pages sai 0"
fi
if git ls-remote --exit-code --heads "$remoto" gh-pages >/dev/null 2>&1; then
	falha "--remover sem gh-pages não cria a branch"
else
	ok "--remover sem gh-pages não cria a branch"
fi

echo "# 0b. Repositório inválido: publicar e --remover falham"
invalido="file://$tmp/nao-existe.git"
if bash "$script" "$invalido" "$tmp/build-pr1" pr-7 "x" 2>/dev/null; then
	falha "publicar com repositório inválido falha"
else
	ok "publicar com repositório inválido falha"
fi
if bash "$script" --remover pr-7 "$invalido" "x" 2>/dev/null; then
	falha "--remover com repositório inválido falha"
else
	ok "--remover com repositório inválido falha"
fi

echo "# 0c. Build sem index.html é recusado"
mkdir -p "$tmp/build-vazio"
if bash "$script" "$remoto" "$tmp/build-vazio" pr-7 "x" 2>/dev/null; then
	falha "build sem index.html recusado"
else
	ok "build sem index.html recusado"
fi

echo "# 1. PR 7 publica (gh-pages ainda não existe)"
bash "$script" "$remoto" "$tmp/build-pr1" pr-7 "pr-7 aaaaaaa"
atualiza_olhar
confere_conteudo pr-7/index.html "pr7 v1" "pr-7/ publicado"
confere_existe .nojekyll ".nojekyll na raiz"
if [ "$(ultima_mensagem)" = "pr-7 aaaaaaa" ]; then ok "mensagem do commit"; else falha "mensagem do commit"; fi
if [ "$(git -C "$olhar" rev-list --max-parents=0 HEAD)" = "$(git -C "$olhar" rev-parse HEAD)" ]; then
	ok "gh-pages criada órfã"
else
	falha "gh-pages criada órfã"
fi

echo "# 2. main publica na raiz duas vezes (a segunda troca a raiz)"
bash "$script" "$remoto" "$tmp/build-main1" raiz "main bbbbbbb"
bash "$script" "$remoto" "$tmp/build-main2" raiz "main ccccccc"
atualiza_olhar
confere_conteudo index.html "main v2" "raiz com o build novo"
confere_ausente velho.js "arquivo antigo da raiz apagado"
confere_conteudo pr-7/index.html "pr7 v1" "pr-7/ preservado pelo main"
confere_existe .nojekyll ".nojekyll mantido"

echo "# 3. PR 7 republica"
bash "$script" "$remoto" "$tmp/build-pr2" pr-7 "pr-7 ddddddd"
atualiza_olhar
confere_conteudo pr-7/index.html "pr7 v2" "pr-7/ atualizado"
confere_conteudo index.html "main v2" "raiz intacta"
confere_existe .nojekyll ".nojekyll mantido"

echo "# 4. Nada mudou: não cria commit"
antes="$(total_commits)"
bash "$script" "$remoto" "$tmp/build-pr2" pr-7 "pr-7 ddddddd"
atualiza_olhar
if [ "$(total_commits)" = "$antes" ]; then ok "sem commit vazio"; else falha "sem commit vazio"; fi

echo "# 5. PR 7 fechado: remove pr-7/"
bash "$script" --remover pr-7 "$remoto" "pr-7 removido"
atualiza_olhar
confere_ausente pr-7 "pr-7/ apagado"
confere_conteudo index.html "main v2" "raiz intacta"
confere_existe .nojekyll ".nojekyll mantido"

echo "# 6. Publicação concorrente: pr-8 entra entre o clone e o push da raiz"
mkdir -p "$tmp/build-pr8" "$tmp/build-main3"
echo "pr8 v1" > "$tmp/build-pr8/index.html"
echo "main v3" > "$tmp/build-main3/index.html"
# Gancho só para testes: roda uma vez, antes do primeiro push.
PUBLICAR_PAGES_ANTES_DO_PUSH="env -u PUBLICAR_PAGES_ANTES_DO_PUSH bash '$script' '$remoto' '$tmp/build-pr8' pr-8 'pr-8 eeeeeee'" \
	bash "$script" "$remoto" "$tmp/build-main3" raiz "main fffffff"
atualiza_olhar
confere_conteudo index.html "main v3" "raiz publicada apesar da corrida"
confere_conteudo pr-8/index.html "pr8 v1" "pr-8/ da corrida preservado"
confere_existe .nojekyll ".nojekyll mantido"
if [ "$(ultima_mensagem)" = "main fffffff" ]; then ok "commit da raiz por cima do pr-8"; else falha "commit da raiz por cima do pr-8"; fi

echo "# 7. Destino inválido é recusado"
if bash "$script" "$remoto" "$tmp/build-pr2" "../fora" "x" 2>/dev/null; then
	falha "destino inválido recusado"
else
	ok "destino inválido recusado"
fi

echo "# 8. PR do marco publica em teste/ (só teste/ muda)"
mkdir -p "$tmp/build-teste1" "$tmp/build-teste2"
echo "teste v1" > "$tmp/build-teste1/index.html"
echo "velho" > "$tmp/build-teste1/sobra.js"
echo "teste v2" > "$tmp/build-teste2/index.html"
bash "$script" "$remoto" "$tmp/build-teste1" teste "teste 1111111"
atualiza_olhar
confere_conteudo teste/index.html "teste v1" "teste/ publicado"
confere_conteudo index.html "main v3" "raiz intacta pelo teste"
confere_conteudo pr-8/index.html "pr8 v1" "pr-8/ intacto pelo teste"
if [ "$(ultima_mensagem)" = "teste 1111111" ]; then ok "mensagem do commit do teste"; else falha "mensagem do commit do teste"; fi
bash "$script" "$remoto" "$tmp/build-teste2" teste "teste 2222222"
atualiza_olhar
confere_conteudo teste/index.html "teste v2" "teste/ trocado pelo build novo"
confere_ausente teste/sobra.js "arquivo antigo de teste/ apagado"
confere_conteudo index.html "main v3" "raiz intacta pela troca do teste"

echo "# 9. A raiz preserva teste/ e as pr-*/"
mkdir -p "$tmp/build-main4"
echo "main v4" > "$tmp/build-main4/index.html"
bash "$script" "$remoto" "$tmp/build-main4" raiz "main 3333333"
atualiza_olhar
confere_conteudo index.html "main v4" "raiz com o build novo"
confere_conteudo teste/index.html "teste v2" "teste/ preservado pela raiz"
confere_conteudo pr-8/index.html "pr8 v1" "pr-8/ preservado pela raiz"

echo "# 10. Publicar pr-7 não toca em teste/"
bash "$script" "$remoto" "$tmp/build-pr1" pr-7 "pr-7 4444444"
atualiza_olhar
confere_conteudo pr-7/index.html "pr7 v1" "pr-7/ publicado"
confere_conteudo teste/index.html "teste v2" "teste/ intacto pelo pr-7"

echo "# 11. --remover teste apaga só teste/"
bash "$script" --remover teste "$remoto" "teste removido"
atualiza_olhar
confere_ausente teste "teste/ apagado"
confere_conteudo index.html "main v4" "raiz intacta pela remoção do teste"
confere_conteudo pr-7/index.html "pr7 v1" "pr-7/ intacto pela remoção do teste"
confere_conteudo pr-8/index.html "pr8 v1" "pr-8/ intacto pela remoção do teste"
confere_existe .nojekyll ".nojekyll mantido"

echo "# 12. Destinos parecidos com teste ou pr são recusados, citando os três"
antes="$(git ls-remote "$remoto" gh-pages)"
for errado in testes teste/x pr- ""; do
	if bash "$script" "$remoto" "$tmp/build-pr2" "$errado" "x" 2>"$tmp/erro"; then
		falha "publicar em '$errado' recusado"
	else
		ok "publicar em '$errado' recusado"
	fi
	if grep -qF "Destino inválido: '$errado' (esperado raiz, pr-<N> ou teste)" "$tmp/erro"; then
		ok "mensagem de destino inválido para '$errado' cita os três"
	else
		falha "mensagem de destino inválido para '$errado' cita os três"
	fi
done
for errado in testes raiz ""; do
	if bash "$script" --remover "$errado" "$remoto" "x" 2>/dev/null; then
		falha "--remover '$errado' recusado"
	else
		ok "--remover '$errado' recusado"
	fi
done
if [ "$(git ls-remote "$remoto" gh-pages)" = "$antes" ]; then
	ok "destinos recusados não mexem na gh-pages"
else
	falha "destinos recusados não mexem na gh-pages"
fi

if [ "$falhas" -ne 0 ]; then
	echo "$falhas verificação(ões) falharam"
	exit 1
fi
echo "Todas as verificações passaram"
