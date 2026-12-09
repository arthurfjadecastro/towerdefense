#!/usr/bin/env python3
"""Briefing diário do projeto.

Coleta o que mudou desde a última visita de quem abriu a sessão (commits, marco atual do
ROADMAP) e junta o painel e o menu do dia (tools/esteira/painel.py) para o Claude apresentar.

Uso:
  briefing.py --hook   saída JSON para o gancho SessionStart do Claude Code (marca a visita)
  briefing.py --texto  saída em texto, sem marcar a visita (usado pelo /briefing)

Só usa a biblioteca padrão. Nunca falha a sessão: qualquer erro vira um aviso no texto.
"""
from __future__ import annotations

import argparse
import datetime as dt
import json
import os
import re
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(os.environ.get('CLAUDE_PROJECT_DIR') or Path(__file__).resolve().parents[2])
CONFIG = ROOT / '.claude' / 'briefing.json'
STATE = ROOT / '.claude' / 'briefing-state.local.json'
NOW = dt.datetime.now(dt.timezone.utc)
NUVEM = os.environ.get('CLAUDE_CODE_REMOTE') == 'true'
ORIGEM_JANELA = 'últimas 24 h'
MAX_JANELA = dt.timedelta(days=7)
JANELA_PADRAO = dt.timedelta(hours=24)
# O gancho tem 60 s (.claude/settings.json). Orçamento interno menor, com folga para responder.
INICIO = time.monotonic()
ORCAMENTO_S = 45
LIMITE_GH_S, PRAZO_PAINEL_S = 10, 40  # cada chamada ao GitHub e a coleta do painel inteira


def restante() -> float:
    return ORCAMENTO_S - (time.monotonic() - INICIO)


def run(args: list[str], timeout: float = 20) -> str | None:
    timeout = max(2.0, min(timeout, restante()))  # comandos locais rápidos ainda rodam no fim
    try:
        r = subprocess.run(args, cwd=ROOT, capture_output=True, text=True,
                           encoding='utf-8', errors='replace', timeout=timeout)
    except (OSError, subprocess.TimeoutExpired):
        return None
    return r.stdout.strip() if r.returncode == 0 else None


def argumentos_fetch(unshallow: bool) -> list[str]:
    """Comando do fetch. Abaixo de 1 kB/s por 10 s o git desiste sozinho (rede lenta)."""
    base = ['git', '-c', 'http.lowSpeedLimit=1000', '-c', 'http.lowSpeedTime=10', 'fetch', '--quiet']
    if unshallow:
        return base + ['--unshallow', 'origin']
    # Todas as branches do remoto: a nuvem pode clonar só a da sessão.
    return base + ['--prune', 'origin', '+refs/heads/*:refs/remotes/origin/*']


def fazer_fetch(unshallow: bool, timeout: float) -> None:
    """Fetch sem canais de saída: a saída não é usada e, no Windows, um filho (git-remote-https)
    que herdasse os pipes seguraria o gancho depois do timeout. Nunca levanta."""
    timeout = max(2.0, min(timeout, restante()))
    try:
        subprocess.run(argumentos_fetch(unshallow), cwd=ROOT, stdin=subprocess.DEVNULL,
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=timeout)
    except (OSError, subprocess.SubprocessError):
        pass


def parse_time(value: str | None) -> dt.datetime | None:
    if not value:
        return None
    try:
        return dt.datetime.fromisoformat(value.replace('Z', '+00:00'))
    except ValueError:
        return None


def load_json(path: Path) -> dict:
    try:
        return json.loads(path.read_text(encoding='utf-8'))
    except (OSError, json.JSONDecodeError):
        return {}


# ---------- quem é quem ----------

def equipe() -> list[dict]:
    return load_json(CONFIG).get('equipe', [])


def pessoa_por(nome: str = '', email: str = '', login: str = '') -> str | None:
    nome, email, login = nome.lower(), email.lower(), login.lower()
    for p in equipe():
        if login and login == p.get('github', '').lower():
            return p['nome']
        if nome and nome in [n.lower() for n in p.get('nomes_git', [])]:
            return p['nome']
        if email and email in [e.lower() for e in p.get('emails', [])]:
            return p['nome']
    return None


# Linha "Feito-por: Nome" em qualquer posição da mensagem. O painel tem a sua regra, só para
# saber se o trabalho é do John (tools/esteira/regras.py); aqui o nome vale para toda a equipe.
_FEITO_POR = re.compile(r'^[ \t]*feito-por:[ \t]*(.+?)[ \t]*\r?$', re.I | re.M)


def pessoa_do_feito_por(valor: str) -> str | None:
    """A pessoa de um valor de Feito-por: começa com um dos nomes dela (palavra inteira, então
    "John Maycon" e "John <e-mail>" valem, "Johnny" não) ou é o login dela no GitHub."""
    valor = valor.strip().lower()
    for p in equipe():
        if valor and valor == p.get('github', '').lower():
            return p['nome']
        for nome in p.get('nomes_git', []):
            if nome and re.match(re.escape(nome.lower()) + r'(?!\w)', valor):
                return p['nome']
    return None


def autor_do_commit(nome: str, email: str, mensagem: str) -> str | None:
    """Quem fez o commit: o primeiro Feito-por que é da equipe; sem ele, o autor do git."""
    for feito in _FEITO_POR.findall(mensagem or ''):
        pessoa = pessoa_do_feito_por(feito)
        if pessoa:
            return pessoa
    return pessoa_por(nome=nome, email=email)


def quem_sou(login: str | None) -> tuple[str, str]:
    """Devolve (chave para o estado, nome para exibir). Nunca adivinha: sem match, 'desconhecido'."""
    if login and pessoa_por(login=login):
        return login, pessoa_por(login=login)
    nome = run(['git', 'config', 'user.name']) or ''
    email = run(['git', 'config', 'user.email']) or ''
    p = pessoa_por(nome=nome, email=email)
    if p:
        return email or nome, p
    return login or email or nome or 'desconhecido', 'desconhecido'


# ---------- biblioteca da esteira ----------

def marco_atual() -> dict:
    sys.path.insert(0, str(ROOT))  # a biblioteca importa como tools.esteira...
    from tools.esteira.painel import ler_marco
    return ler_marco(str(ROOT / load_json(CONFIG).get('roadmap', 'docs/ROADMAP.md')))


def etiqueta_valida(marco: dict) -> bool:
    """Marco sem etiqueta de marco válida é "sem marco" para a esteira, como no painel."""
    sys.path.insert(0, str(ROOT))
    from tools.esteira.regras import LABELS_MARCO
    return str(marco.get('Etiqueta') or '').strip() in LABELS_MARCO


def painel_texto(eu: str, marco: dict) -> str:
    """Cabeçalho e menu do dia, pela mesma coleta que o comando `painel`."""
    from tools.esteira.github import GitHub, repo_do_remoto
    from tools.esteira.painel import coletar, renderizar
    repo = repo_do_remoto(run(['git', 'remote', 'get-url', 'origin']) or '')
    if not repo:
        return 'GitHub indisponível: não identifiquei o repositório pelo remoto origin.'
    # Prazo do painel: o que sobrar do orçamento (até 40 s); acabado, mostra "GitHub lento".
    prazo = max(0.0, min(PRAZO_PAINEL_S, restante() - 5))
    gh = GitHub(repo, timeout=LIMITE_GH_S, prazo=prazo)
    return renderizar(coletar(gh, eu, not NUVEM, marco))


# ---------- Git ----------

# Cada campo termina em NUL (%x00): mensagem de commit nunca tem NUL, então nenhum texto se
# confunde com separador, e str.strip() não o apaga (apagaria \x1e e \x1f no fim da saída).
# %B é a mensagem inteira, que traz o Feito-por onde ele estiver.
FORMATO_DO_LOG = '%H%x00%an%x00%ae%x00%aI%x00%s%x00%B%x00'
_CAMPOS_DO_LOG = 6


def ler_commits(saida: str) -> list[dict]:
    """Commits da saída do `git log --format=FORMATO_DO_LOG`. Registro cortado é ignorado."""
    campos = saida.split('\x00')
    commits = []
    for i in range(0, len(campos) - _CAMPOS_DO_LOG + 1, _CAMPOS_DO_LOG):
        sha, nome, email, quando, assunto, mensagem = campos[i:i + _CAMPOS_DO_LOG]
        autor = autor_do_commit(nome, email, mensagem)
        # O git separa os registros com uma quebra de linha, que cai no começo do sha seguinte.
        commits.append({'sha': sha.strip()[:7], 'autor': autor or f'não identificado ({nome})',
                        'quando': quando[:16].replace('T', ' '), 'assunto': assunto})
    return commits


def commits_desde(desde: dt.datetime) -> list[dict]:
    # Só branches locais e remotos: --all traria refs internas (checkpoints de sessões de agente).
    out = run(['git', 'log', '--branches', '--remotes', f'--since={desde.isoformat()}',
               f'--format={FORMATO_DO_LOG}'])
    return ler_commits(out or '')


def nao_enviados() -> int:
    out = run(['git', 'rev-list', '--count', '@{u}..HEAD'])
    return int(out) if out and out.isdigit() else 0


# ---------- montagem do texto ----------

def montar(eu: str, desde: dt.datetime) -> str:
    try:
        marco = marco_atual()
    except Exception:
        marco = {}
    commits = commits_desde(desde)
    alertas = []
    linhas = [f'# Dados do briefing (coletados {NOW.astimezone():%Y-%m-%d %H:%M})',
              f'Pessoa: {eu}. Janela: desde {desde.astimezone():%Y-%m-%d %H:%M} ({ORIGEM_JANELA}).', '']
    if eu == 'desconhecido':
        linhas += ['Pessoa não identificada: pergunte "Arthur ou John?" antes do briefing.', '']

    # Marco atual
    if marco and not etiqueta_valida(marco):
        linhas += ['## Marco',
                   'Sem marco atual: a seção "Marco atual" do ROADMAP não tem uma etiqueta de marco válida.', '']
    elif marco:
        linhas += ['## Marco (docs/ROADMAP.md)',
                   f"Marco: {marco.get('Marco', '?')}",
                   f"Objetivo: {marco.get('Objetivo', '?')}",
                   f"Sai quando: {marco.get('Sai quando', '?')}", '']
    else:
        linhas += ['## Marco', 'Seção "Marco atual" não encontrada no ROADMAP.', '']

    # Painel e menu do GitHub (só com a pessoa conhecida)
    if eu != 'desconhecido':
        try:
            linhas += ['## Painel e menu (apresente exatamente este cabeçalho e este menu)',
                       painel_texto(eu, marco), '']
        except Exception as exc:
            linhas += ['## GitHub', f'Indisponível: {exc!r}', '']

    # Commits por pessoa
    linhas.append('## Commits na janela (todas as branches)')
    if commits:
        por_autor: dict[str, list] = {}
        for c in commits:
            por_autor.setdefault(c['autor'], []).append(c)
        for autor, lista in por_autor.items():
            linhas.append(f'### {autor} ({len(lista)})')
            linhas += [f"- {c['quando']} {c['sha']} {c['assunto']}" for c in lista[:15]]
        if any(a.startswith('não identificado') for a in por_autor):
            alertas.append('Há commits sem autor identificado: configure git user.name '
                           '(docs/TUTORIAL.md#primeiros-passos-arthur) ou use o trailer "Feito-por:".')
    else:
        linhas.append('Nenhum commit novo.')
    pend = nao_enviados()
    if pend:
        linhas.append(f'Atenção: {pend} commit(s) locais ainda não enviados ao GitHub nesta máquina.')
    linhas.append('')

    linhas.append('## Alertas calculados')
    linhas += [f'- {a}' for a in alertas] or ['- Nenhum.']
    return '\n'.join(linhas)


def main() -> int:
    for s in (sys.stdout, sys.stderr):
        if hasattr(s, 'reconfigure'):
            s.reconfigure(encoding='utf-8')
    ap = argparse.ArgumentParser()
    ap.add_argument('--hook', action='store_true')
    ap.add_argument('--texto', action='store_true')
    ap.add_argument('--desde', help='AAAA-MM-DD: amplia a janela (máximo 7 dias)')
    args = ap.parse_args()
    global ORIGEM_JANELA

    try:
        if NUVEM and run(['git', 'rev-parse', '--is-shallow-repository']) == 'true':
            fazer_fetch(True, timeout=25)
        fazer_fetch(False, timeout=15)
        login = run(['gh', 'api', 'user', '--jq', '.login'], timeout=LIMITE_GH_S)
        chave, eu = quem_sou(login)
        estado = load_json(STATE)
        minha = estado.get(chave, {})
        ref = minha.get('anterior') if args.texto else minha.get('ultima')
        if args.desde:
            desde = dt.datetime.fromisoformat(args.desde).replace(tzinfo=dt.timezone.utc)
            ORIGEM_JANELA = 'pedida na conversa'
        elif parse_time(ref) and not NUVEM:
            desde = parse_time(ref)
            ORIGEM_JANELA = 'sua última visita nesta máquina'
        else:
            desde = NOW - JANELA_PADRAO
            ORIGEM_JANELA = ('últimas 24 h: sessão na nuvem não guarda a última visita; '
                             'para ampliar, peça o briefing desde uma data' if NUVEM else 'últimas 24 h')
        desde = max(desde, NOW - MAX_JANELA)
        texto = montar(eu, desde)
        if args.hook:
            estado[chave] = {'anterior': desde.isoformat(), 'ultima': NOW.isoformat()}
            try:
                STATE.write_text(json.dumps(estado, indent=2), encoding='utf-8')
            except OSError:
                pass
    except Exception as exc:  # a sessão nunca pode quebrar por causa do briefing
        texto = f'# Dados do briefing\nFalha ao coletar: {exc!r}'

    if args.hook:
        texto += ('\n\nInstrução: se a primeira mensagem desta sessão for uma saudação '
                  '(oi, bom dia, e aí...), apresente o menu conforme .claude/skills/menu/SKILL.md.')
        print(json.dumps({'hookSpecificOutput': {'hookEventName': 'SessionStart',
                                                 'additionalContext': texto}}, ensure_ascii=False))
    else:
        print(texto)
    return 0


if __name__ == '__main__':
    sys.exit(main())
