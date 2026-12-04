#!/usr/bin/env bash
# Publica o build web do jogo na branch gh-pages.
#
# Uso:
#   publicar-pages.sh <repositorio> <pasta_do_build> <destino> <mensagem>
#   publicar-pages.sh --remover <pr-N> <repositorio> <mensagem>
#
#   repositorio     URL ou caminho do repositório remoto (no GitHub Actions,
#                   https://x-access-token:<token>@github.com/<dono>/<repo>).
#   pasta_do_build  pasta com o export web (index.html e companhia).
#   destino         "raiz" (push no main) ou "pr-<N>" (PR número N).
#   mensagem        texto do commit na gh-pages ("main <sha>", "pr-<N> <sha>").
#
# Comportamento:
#   - Cria a gh-pages órfã (sem histórico) se ela não existir.
#   - raiz: troca tudo na raiz pelo build, preservando as pastas pr-*/.
#   - pr-<N>: troca só a pasta pr-<N>/.
#   - --remover pr-<N>: apaga só a pasta pr-<N>/.
#   - Garante o arquivo .nojekyll na raiz.
#   - Se nada mudou, não faz commit nem push.
# Execuções simultâneas são serializadas pelo "concurrency" do workflow.
set -euo pipefail

uso() {
	sed -n '2,12p' "$0" >&2
	exit 2
}

valida_pr() {
	if [[ ! "$1" =~ ^pr-[0-9]+$ ]]; then
		echo "Destino inválido: '$1' (esperado raiz ou pr-<N>)" >&2
		exit 2
	fi
}

remover=""
if [ "${1:-}" = "--remover" ]; then
	[ $# -eq 4 ] || uso
	remover="$2"
	repositorio="$3"
	mensagem="$4"
	valida_pr "$remover"
	destino="$remover"
	build=""
else
	[ $# -eq 4 ] || uso
	repositorio="$1"
	build="$2"
	destino="$3"
	mensagem="$4"
	[ "$destino" = "raiz" ] || valida_pr "$destino"
	if [ ! -f "$build/index.html" ]; then
		echo "Build não encontrado: '$build/index.html'" >&2
		exit 1
	fi
	build="$(cd "$build" && pwd)"
fi

trabalho="$(mktemp -d)"
trap 'rm -rf "$trabalho"' EXIT

git_bot() {
	git -C "$trabalho" \
		-c user.name="github-actions[bot]" \
		-c user.email="41898282+github-actions[bot]@users.noreply.github.com" \
		"$@"
}

if git ls-remote --exit-code --heads "$repositorio" gh-pages >/dev/null 2>&1; then
	git clone -q --depth 1 --branch gh-pages --single-branch "$repositorio" "$trabalho"
else
	if [ -n "$remover" ]; then
		echo "gh-pages não existe; nada a remover."
		exit 0
	fi
	echo "gh-pages não existe; criando órfã."
	git init -q "$trabalho"
	git -C "$trabalho" checkout -q --orphan gh-pages
	git -C "$trabalho" remote add origin "$repositorio"
fi
# O build tem binários (.wasm, .pck): nada de conversão de fim de linha.
git -C "$trabalho" config core.autocrlf false

if [ -n "$remover" ]; then
	rm -rf "${trabalho:?}/$remover"
elif [ "$destino" = "raiz" ]; then
	find "$trabalho" -mindepth 1 -maxdepth 1 \
		! -name .git ! \( -type d -name 'pr-*' \) \
		-exec rm -rf {} +
	cp -R "$build/." "$trabalho/"
else
	rm -rf "${trabalho:?}/$destino"
	mkdir -p "$trabalho/$destino"
	cp -R "$build/." "$trabalho/$destino/"
fi

touch "$trabalho/.nojekyll"

git -C "$trabalho" add -A
if git -C "$trabalho" diff --cached --quiet 2>/dev/null && git -C "$trabalho" rev-parse -q --verify HEAD >/dev/null; then
	echo "Nada mudou em $destino; sem commit."
	exit 0
fi

git_bot commit -q -m "$mensagem"
git -C "$trabalho" push -q origin HEAD:refs/heads/gh-pages
echo "Publicado em $destino: $mensagem"
