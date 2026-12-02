#!/usr/bin/env python3
"""Briefing diário do projeto.

Coleta o que mudou desde a última visita de quem abriu a sessão (commits, issues,
PRs, builds, sprint do ROADMAP) e entrega como texto para o Claude apresentar.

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
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(os.environ.get('CLAUDE_PROJECT_DIR') or Path(__file__).resolve().parents[2])
CONFIG = ROOT / '.claude' / 'briefing.json'
STATE = ROOT / '.claude' / 'briefing-state.local.json'
NOW = dt.datetime.now(dt.timezone.utc)
NUVEM = os.environ.get('CLAUDE_CODE_REMOTE') == 'true'
ORIGEM_JANELA = 'últimas 24 h'
MAX_JANELA = dt.timedelta(days=7)
JANELA_PADRAO = dt.timedelta(hours=24)


def run(args: list[str], timeout: int = 20) -> str | None:
    try:
        r = subprocess.run(args, cwd=ROOT, capture_output=True, text=True,
                           encoding='utf-8', errors='replace', timeout=timeout)
    except (OSError, subprocess.TimeoutExpired):
        return None
    return r.stdout.strip() if r.returncode == 0 else None


def run_json(args: list[str]):
    out = run(args)
    if not out:
        return None
    try:
        return json.loads(out)
    except json.JSONDecodeError:
        return None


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


# ---------- ROADMAP ----------

def sprint_atual() -> dict:
    path = ROOT / load_json(CONFIG).get('roadmap', 'docs/ROADMAP.md')
    try:
        text = path.read_text(encoding='utf-8')
    except OSError:
        return {}
    m = re.search(r'^## Sprint atual\s*$(.*?)(?=^## |\Z)', text, re.M | re.S)
    if not m:
        return {}
    campos = dict(re.findall(r'^- ([^:\n]+):\s*(.+)$', m.group(1), re.M))
    datas = re.findall(r'\d{4}-\d{2}-\d{2}', campos.get('Datas', ''))
    if len(datas) == 2:
        ini, fim = (dt.date.fromisoformat(d) for d in datas)
        hoje = dt.date.today()
        total = (fim - ini).days + 1
        campos['_dia'] = max(0, min(total, (hoje - ini).days + 1))
        campos['_total'] = total
        campos['_restam'] = (fim - hoje).days
    return campos


# ---------- Git ----------

def commits_desde(desde: dt.datetime) -> list[dict]:
    # Marcadores visíveis: str.strip() apagaria separadores de controle (\x1e, \x1f) no fim da saída.
    fs, rs = '<<F>>', '<<C>>'
    fmt = f'%H{fs}%an{fs}%ae{fs}%aI{fs}%s{fs}%(trailers:key=Feito-por,valueonly,separator=;){rs}'
    # Só branches locais e remotos: --all traria refs internas (checkpoints de sessões de agente).
    out = run(['git', 'log', '--branches', '--remotes', f'--since={desde.isoformat()}', f'--format={fmt}'])
    commits = []
    for rec in (out or '').split(rs):
        parts = rec.strip().split(fs)
        if len(parts) < 6:
            continue
        sha, nome, email, quando, assunto, feito = parts
        autor = (pessoa_por(nome=feito.strip()) if feito.strip() else None) or pessoa_por(nome=nome, email=email)
        commits.append({'sha': sha[:7], 'autor': autor or f'não identificado ({nome})',
                        'quando': quando[:16].replace('T', ' '), 'assunto': assunto})
    return commits


def nao_enviados() -> int:
    out = run(['git', 'rev-list', '--count', '@{u}..HEAD'])
    return int(out) if out and out.isdigit() else 0


# ---------- GitHub ----------

def nome_repo() -> str | None:
    """owner/repo a partir do remoto (funciona também com o proxy das sessões na nuvem)."""
    url = run(['git', 'remote', 'get-url', 'origin']) or ''
    m = re.search(r'([^/:]+)/([^/]+?)(?:\.git)?/?$', url)
    return f'{m.group(1)}/{m.group(2)}' if m else None


def _issue(i: dict) -> dict:
    return {'number': i['number'], 'title': i['title'], 'state': i['state'].upper(),
            'assignees': [{'login': a['login']} for a in i.get('assignees') or []],
            'labels': [{'name': l['name']} for l in i.get('labels') or []],
            'url': i['html_url'], 'updatedAt': i.get('updated_at')}


def github(desde: dt.datetime, milestone_nome: str | None) -> dict:
    """Só REST (gh api): nas sessões na nuvem o GraphQL é bloqueado, então gh issue/pr/repo falham."""
    if run(['gh', '--version']) is None:
        return {'erro': 'o GitHub CLI (gh) não está instalado'}
    r = nome_repo()
    if not r:
        return {'erro': 'não identifiquei o repositório pelo remoto origin'}
    api = lambda caminho: ['gh', 'api', caminho]
    pedidos = {
        'login': ['gh', 'api', 'user', '--jq', '.login'],
        'milestones': api(f'repos/{r}/milestones?state=open&sort=due_on&direction=asc'),
        'issues_recentes': api(f'repos/{r}/issues?state=all&since={desde.strftime("%Y-%m-%dT%H:%M:%SZ")}&per_page=50'),
        'prs': api(f'repos/{r}/pulls?state=all&sort=updated&direction=desc&per_page=20'),
        'runs': api(f'repos/{r}/actions/runs?per_page=5'),
        'pages': ['gh', 'api', f'repos/{r}/pages', '--jq', '.html_url'],
        'release': api(f'repos/{r}/releases/latest'),
    }
    with ThreadPoolExecutor(max_workers=len(pedidos)) as pool:
        futuros = {k: pool.submit(run, v) for k, v in pedidos.items()}
        bruto = {k: f.result() for k, f in futuros.items()}

    def js(k):
        try:
            return json.loads(bruto[k]) if bruto[k] else None
        except json.JSONDecodeError:
            return None

    milestones = js('milestones')
    if milestones is None:
        return {'erro': 'sem acesso à API do GitHub (fora da nuvem: rode gh auth login)'}
    prs = [{'number': p['number'], 'title': p['title'], 'author': {'login': p['user']['login']},
            'state': p['state'].upper(), 'mergedAt': p.get('merged_at'), 'url': p['html_url'],
            'updatedAt': p.get('updated_at'), 'isDraft': p.get('draft', False)} for p in js('prs') or []]
    runs = [{'workflowName': w['name'], 'status': w['status'], 'conclusion': w.get('conclusion'),
             'url': w['html_url'], 'headBranch': w.get('head_branch')}
            for w in (js('runs') or {}).get('workflow_runs', [])]
    rel = js('release')
    release = ({'tagName': rel['tag_name'], 'url': rel['html_url'],
                'assets': [{'name': a['name']} for a in rel.get('assets', [])]} if rel else None)
    dados = {'repo': f'https://github.com/{r}', 'login': bruto['login'], 'pages': bruto['pages'],
             'prs': prs, 'runs': runs, 'release': release,
             'issues_recentes': [_issue(i) for i in js('issues_recentes') or [] if 'pull_request' not in i]}
    atual = next((m for m in milestones if milestone_nome and m['title'] == milestone_nome),
                 milestones[0] if milestones else None)
    dados['milestone'] = atual
    dados['issues_sprint'] = []
    if atual:
        lista = run_json(api(f"repos/{r}/issues?milestone={atual['number']}&state=all&per_page=100")) or []
        dados['issues_sprint'] = [_issue(i) for i in lista if 'pull_request' not in i]
    return dados


# ---------- montagem do texto ----------

def nomes_assignees(issue: dict) -> str:
    nomes = [pessoa_por(login=a['login']) or a['login'] for a in issue.get('assignees', [])]
    return ', '.join(nomes) or 'sem responsável'


def labels(issue: dict) -> set[str]:
    return {l['name'] for l in issue.get('labels', [])}


def montar(eu: str, desde: dt.datetime) -> str:
    sprint = sprint_atual()
    gh = github(desde, sprint.get('Milestone no GitHub'))
    commits = commits_desde(desde)
    linhas = [f'# Dados do briefing (coletados {NOW.astimezone():%Y-%m-%d %H:%M})',
              f'Pessoa: {eu}. Janela: desde {desde.astimezone():%Y-%m-%d %H:%M} ({ORIGEM_JANELA}).', '']
    if eu == 'desconhecido':
        linhas += ['Pessoa não identificada: pergunte "Arthur ou John?" antes do briefing.', '']

    # Sprint
    if sprint:
        dia = f"dia {sprint['_dia']} de {sprint['_total']}, faltam {sprint['_restam']} dias" if '_dia' in sprint else ''
        linhas += ['## Sprint (docs/ROADMAP.md)',
                   f"Sprint {sprint.get('Sprint', '?')} · {sprint.get('Datas', '')} · {dia}",
                   f"Marco: {sprint.get('Marco', '?')} · Etapa: {sprint.get('Etapa', '?')}",
                   f"Objetivo: {sprint.get('Objetivo', '?')}",
                   f"Bloqueios conhecidos: {sprint.get('Bloqueios conhecidos', 'nenhum')}", '']
    else:
        linhas += ['## Sprint', 'Seção "Sprint atual" não encontrada no ROADMAP.', '']

    # Issues da sprint
    alertas = []
    if 'erro' in gh:
        linhas += ['## GitHub', f"Indisponível: {gh['erro']}", '']
    else:
        iss = gh['issues_sprint']
        if gh['milestone']:
            fechadas = [i for i in iss if i['state'] == 'CLOSED']
            linhas += [f"## Issues da sprint ({gh['milestone']['title']}): "
                       f"{len(fechadas)} de {len(iss)} fechadas · {gh['milestone']['html_url']}"]
            for i in sorted(iss, key=lambda i: (i['state'] == 'CLOSED', i['number'])):
                tags = ', '.join(sorted(labels(i))) or '-'
                linhas.append(f"- #{i['number']} [{i['state'].lower()}] {i['title']} · {nomes_assignees(i)} "
                              f"· labels: {tags} · {i['url']}")
            linhas.append('')
            if sprint.get('_total') and iss:
                tempo = sprint['_dia'] / sprint['_total']
                if tempo > 0.5 and len(fechadas) / len(iss) < 1 / 3:
                    alertas.append(f'Passou da metade da sprint e só {len(fechadas)} de {len(iss)} itens fecharam.')
            for i in iss:
                upd = parse_time(i.get('updatedAt'))
                if i['state'] == 'OPEN' and 'bloqueado' in labels(i) and upd and NOW - upd > dt.timedelta(days=2):
                    alertas.append(f"#{i['number']} está bloqueado há mais de 2 dias.")
                if i['state'] == 'OPEN' and 'decisao' in labels(i):
                    alertas.append(f"#{i['number']} aguarda decisão: {i['title']}.")
        else:
            linhas += ['## Issues da sprint', 'Nenhum milestone aberto no GitHub.', '']

        ids_sprint = {i['number'] for i in iss}
        fora = [i for i in gh['issues_recentes'] if i['number'] not in ids_sprint]
        if fora:
            linhas.append('## Outras issues mexidas na janela (ideias, backlog, futuro)')
            for i in fora[:15]:
                linhas.append(f"- #{i['number']} [{i['state'].lower()}] {i['title']} · "
                              f"labels: {', '.join(sorted(labels(i))) or '-'} · {i['url']}")
            linhas.append('')

        prs = [p for p in gh['prs'] if (parse_time(p.get('updatedAt')) or NOW) >= desde or p['state'] == 'OPEN']
        if prs:
            linhas.append('## Pull requests (abertos ou mexidos na janela)')
            for p in prs[:15]:
                autor = pessoa_por(login=p['author']['login']) or p['author']['login']
                estado = 'merged' if p.get('mergedAt') else p['state'].lower()
                linhas.append(f"- #{p['number']} [{estado}{', rascunho' if p.get('isDraft') else ''}] "
                              f"{p['title']} · {autor} · {p['url']}")
            linhas.append('')

        linhas.append('## Testar no celular')
        linhas.append(f"- Versão web (GitHub Pages): {gh['pages'] or 'ainda não publicada'}")
        rel = gh.get('release')
        if rel:
            apks = [a for a in rel.get('assets', []) if a.get('name', '').endswith('.apk')]
            linhas.append(f"- Última release {rel['tagName']}: {rel['url']}"
                          + (f" (APK: {apks[0]['name']})" if apks else ''))
        if gh['runs']:
            ultimo = gh['runs'][0]
            linhas.append(f"- Último build: {ultimo['workflowName']} em {ultimo['headBranch']} → "
                          f"{ultimo.get('conclusion') or ultimo['status']} · {ultimo['url']}")
            if ultimo.get('conclusion') == 'failure':
                alertas.append('O último build falhou: o link de teste pode estar desatualizado.')
        else:
            linhas.append('- Nenhum build automático configurado ainda.')
        linhas.append('')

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
                           '(passo 2 do docs/PLAYBOOK_DIARIO.md) ou use o trailer "Feito-por:".')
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
            run(['git', 'fetch', '--quiet', '--unshallow', 'origin'], timeout=40)
        # Todas as branches do remoto: a nuvem pode clonar só a da sessão.
        run(['git', 'fetch', '--quiet', '--prune', 'origin', '+refs/heads/*:refs/remotes/origin/*'], timeout=30)
        login = run(['gh', 'api', 'user', '--jq', '.login'])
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
                  '(oi, bom dia, e aí...), apresente o briefing conforme .claude/skills/briefing/SKILL.md.')
        print(json.dumps({'hookSpecificOutput': {'hookEventName': 'SessionStart',
                                                 'additionalContext': texto}}, ensure_ascii=False))
    else:
        print(texto)
    return 0


if __name__ == '__main__':
    sys.exit(main())
