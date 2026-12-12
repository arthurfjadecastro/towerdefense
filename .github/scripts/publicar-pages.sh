#!/usr/bin/env bash
# Publica o build web do jogo na branch gh-pages.
#
# Uso:
#   publicar-pages.sh <repositorio> <pasta_do_build> <destino> <mensagem>
#   publicar-pages.sh --remover <pr-N|teste> <repositorio> <mensagem>
#
#   repositorio     URL ou caminho do repositório remoto (no GitHub Actions,
#                   https://x-access-token:<token>@github.com/<dono>/<repo>).
#   pasta_do_build  pasta com o export web (index.html e companhia).
#   destino         "raiz" (push no main), "pr-<N>" (PR número N) ou
#                   "teste" (PR do marco, branch versao-em-teste/...).
#   mensagem        texto do commit na gh-pages ("main <sha>", "pr-<N> <sha>").
#
# Comportamento:
#   - Cria a gh-pages órfã (sem histórico) se ela não existir.
#   - raiz: troca tudo na raiz pelo build, preservando as pastas pr-*/ e teste/.
#   - pr-<N> ou teste: troca só a pasta do destino.
#   - --remover pr-<N> ou --remover teste: apaga só a pasta do destino.
#   - Garante o arquivo .nojekyll na raiz.
#   - Se nada mudou, não faz commit nem push.
#   - Falha (código diferente de zero) se não conseguir consultar o repositório.
#   - Push recusado (outro destino publicou ao mesmo tempo): pega a gh-pages
#     de novo, reaplica e tenta outra vez, até 5 vezes. Nunca força o push.
#
# Só para testes: PUBLICAR_PAGES_ANTES_DO_PUSH, se definida, é um comando
# rodado uma vez antes do primeiro push (simula uma publicação concorrente).
set -euo pipefail

uso() {
	sed -n '2,13p' "$0" >&2
	exit 2
}

destino_invalido() {
	echo "Destino inválido: '$1' (esperado raiz, pr-<N> ou teste)" >&2
	exit 2
}

# Pasta própria de um destino: pr-<N> ou teste. A raiz não passa por aqui.
valida_pasta() {
	if [[ ! "$1" =~ ^(pr-[0-9]+|teste)$ ]]; then
		destino_invalido "$1"
	fi
}

remover=""
if [ "${1:-}" = "--remover" ]; then
	[ $# -eq 4 ] || uso
	remover="$2"
	repositorio="$3"
	mensagem="$4"
	valida_pasta "$remover"
	destino="$remover"
	build=""
else
	[ $# -eq 4 ] || uso
	repositorio="$1"
	build="$2"
	destino="$3"
	mensagem="$4"
	[ "$destino" = "raiz" ] || valida_pasta "$destino"
	if [ ! -f "$build/index.html" ]; then
		echo "Build não encontrado: '$build/index.html'" >&2
		exit 1
	fi
	build="$(cd "$build" && pwd)"
fi

tentativas=5
trabalho=""
trap 'if [ -n "$trabalho" ]; then rm -rf "$trabalho"; fi' EXIT

git_bot() {
	git -C "$trabalho" \
		-c user.name="github-actions[bot]" \
		-c user.email="41898282+github-actions[bot]@users.noreply.github.com" \
		"$@"
}

# Diz se a gh-pages existe no remoto. Só o código 2 do ls-remote significa
# "não existe"; qualquer outro erro (acesso, rede, URL) interrompe tudo.
gh_pages_existe() {
	local rc=0
	git ls-remote --exit-code --heads "$repositorio" gh-pages >/dev/null || rc=$?
	case "$rc" in
		0) return 0 ;;
		2) return 1 ;;
		*)
			echo "Falha ao consultar o repositório (git ls-remote saiu com $rc)." >&2
			exit 1
			;;
	esac
}

# Prepara uma cópia nova da gh-pages em $trabalho (ou uma órfã vazia).
preparar_copia() {
	if [ -n "$trabalho" ]; then rm -rf "$trabalho"; fi
	trabalho="$(mktemp -d)"
	if gh_pages_existe; then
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
}

# Aplica a mudança pedida na cópia de trabalho.
aplicar() {
	if [ -n "$remover" ]; then
		rm -rf "${trabalho:?}/$remover"
	elif [ "$destino" = "raiz" ]; then
		find "$trabalho" -mindepth 1 -maxdepth 1 \
			! -name .git ! \( -type d \( -name 'pr-*' -o -name teste \) \) \
			-exec rm -rf {} +
		cp -R "$build/." "$trabalho/"
	else
		rm -rf "${trabalho:?}/$destino"
		mkdir -p "$trabalho/$destino"
		cp -R "$build/." "$trabalho/$destino/"
	fi
	touch "$trabalho/.nojekyll"
}

# Outro destino pode publicar ao mesmo tempo. Se o push for recusado,
# pega a gh-pages de novo, reaplica a mudança e tenta outra vez (sem forçar).
for tentativa in $(seq 1 "$tentativas"); do
	preparar_copia
	aplicar

	git -C "$trabalho" add -A
	if git -C "$trabalho" rev-parse -q --verify HEAD >/dev/null &&
		git -C "$trabalho" diff --cached --quiet; then
		echo "Nada mudou em $destino; sem commit."
		exit 0
	fi
	git_bot commit -q -m "$mensagem"

	# Gancho só para os testes: simula outra publicação antes do primeiro push.
	if [ "$tentativa" -eq 1 ] && [ -n "${PUBLICAR_PAGES_ANTES_DO_PUSH:-}" ]; then
		bash -c "$PUBLICAR_PAGES_ANTES_DO_PUSH"
	fi

	if git -C "$trabalho" push -q origin HEAD:refs/heads/gh-pages; then
		echo "Publicado em $destino: $mensagem"
		exit 0
	fi
	echo "Push recusado (tentativa $tentativa de $tentativas)." >&2
	# Depois da última tentativa não há por que esperar.
	if [ "$tentativa" -lt "$tentativas" ]; then
		sleep "$((tentativa * 2))"
	fi
done

echo "Não foi possível publicar em $destino depois de $tentativas tentativas." >&2
exit 1
