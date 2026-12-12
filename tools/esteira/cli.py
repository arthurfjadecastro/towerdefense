"""Comandos da esteira chamados pelas skills: `python tools/esteira.py <comando>`.

Comandos de leitura (painel, pendencias, testar, ajuda, progresso) nunca escrevem no GitHub
e nunca falham: qualquer problema vira mensagem legível e código 0.
"""
import argparse
import json
import os
import re
import subprocess
import sys
from datetime import datetime, timedelta, timezone
from pathlib import Path

from tools.esteira.acoes import (PedidoRecusado, RefinoRecusado, aprovar, criar_issue, data_da_cabeca, pedir, refinar,
                                 registrar_decisao, responder)
from tools.esteira.configurar import configurar
from tools.esteira.github import GitHub, GitHubIndisponivel, repo_do_remoto, todos_os_commits_do_pr
from tools.esteira.metricas import calcular, formatar
from tools.esteira.homologacao import RegistroParcial, questionario, registrar
from tools.esteira.painel import (AVISO_SEM_BUILD, AVISO_SEM_LINK, alertas_de_problemas, aviso_de_coleta, bloqueios, coletar, esperando,
                                  ler_marco, nome_do_marco_atual, pedidos_para_responder,
                                  renderizar, tabela, versao_em_teste)
from tools.esteira.progresso import coletar as coletar_progresso, montar_texto as texto_do_progresso
from tools.esteira.pedidos import estado, ler_pedido, ler_respostas
from tools.esteira.rastreio import rastrear
from tools.esteira.regras import ETAPAS, LABELS_MARCO, Homologacao, chave_prioridade, UmaHistoriaPorPR, issues_citadas, nivel_de, nome_do_marco, origem_do_pr

RAIZ = Path(__file__).resolve().parents[2]
ROADMAP = RAIZ / 'docs' / 'ROADMAP.md'
PESSOAS = {'arthur': 'Arthur', 'john': 'John'}
SEM_PESSOA = 'Pessoa não informada: pergunte Arthur ou John'
VEREDITOS = ('homologo', 'ressalvas', 'nao')
# Leitura (menu, briefing): cada chamada até 10 s (as de lista do painel, até LIMITE_DE_LISTA em
# tools/esteira/painel.py) e a coleta toda até 40 s; nunca trava a sessão.
LIMITE_LEITURA, PRAZO_LEITURA = 10, 40
RESULTADOS = ('sim', 'nao', 'parcial')


def _labels(x: dict) -> set[str]:
    return {l.get('name', '') for l in x.get('labels', [])}


def _criar_gh(leitura: bool = False):
    try:
        r = subprocess.run(['git', 'remote', 'get-url', 'origin'], cwd=RAIZ, capture_output=True,
                           text=True, encoding='utf-8', timeout=20)
        repo = repo_do_remoto(r.stdout) if r.returncode == 0 else None
    except (OSError, subprocess.SubprocessError):
        repo = None
    if not repo:
        return None
    return GitHub(repo, timeout=LIMITE_LEITURA, prazo=PRAZO_LEITURA) if leitura else GitHub(repo)


def _pessoa(valor):
    return PESSOAS.get((valor or '').strip().lower())


def _painel(gh, pessoa):
    local = os.environ.get('CLAUDE_CODE_REMOTE') != 'true'
    return coletar(gh, pessoa, local, ler_marco(str(ROADMAP)))


def _aviso_erro(p) -> list[str]:
    return [f'GitHub indisponível ({p.erro}); mostrando só o que está salvo aqui.'] if p.erro else []


def _pendencias(p) -> str:
    linhas = ['O que está com você']
    versao = versao_em_teste(p)  # revisão da #267: a mesma informação do painel, no começo
    if versao:
        linhas.append(f'Versão em teste do marco: {versao}')
    linhas += _aviso_erro(p)
    aviso = aviso_de_coleta(p)
    if aviso:
        linhas.append(f'{aviso}.')
    itens = esperando(p)
    if itens:
        linhas += [f'- {i.texto}' for i in itens if i.numero is None]
        quadro = tabela(itens)
        if quadro:
            linhas += [''] + quadro
    elif not p.erro:
        linhas.append('Nada esperando você agora.')
    leves = [a for a in alertas_de_problemas(p, com_leves=True) if a not in alertas_de_problemas(p)]
    if leves:
        linhas += ['', 'Avisos leves:'] + [f'- {a}' for a in leves]
    por_etapa = {}
    for i in sorted(p.issues_marco, key=chave_prioridade):
        if i.get('state') != 'open':
            continue
        etapa = next((e for e in ETAPAS if e in _labels(i)), 'sem etapa')
        por_etapa.setdefault(etapa, []).append(i)
    if por_etapa:
        linhas += ['', f"Fila do {nome_do_marco_atual(p) or 'marco atual'}, por etapa:"]
        for etapa in ETAPAS + ['sem etapa']:
            for i in por_etapa.get(etapa, []):
                nomes = ', '.join(a.get('login', '') for a in i.get('assignees', [])) or 'sem responsável'
                bloq = ''.join(f' · bloqueada por #{n}' for n in bloqueios(p, i))
                linhas.append(f"- [{etapa}] #{i['number']} {i.get('title', '')} · {nomes}{bloq} · {i.get('html_url', '')}")
    return '\n'.join(linhas)


SEMPRE_A_ULTIMA = 'É sempre a última versão do marco: o link só muda quando os testes passam.'


def _testar(p) -> str:
    linhas = ['Para testar']
    versao = versao_em_teste(p)  # #261: a versão em teste do marco vem primeiro, para os dois
    if versao:
        linhas += [f'- Versão em teste do marco: {versao}', f'  {SEMPRE_A_ULTIMA}']
    linhas += _aviso_erro(p)
    if p.link_falhou:  # #228: na nuvem, a consulta do link pode ser recusada; o resto aparece
        linhas.append(f'{AVISO_SEM_LINK}.')
    achou = bool(versao)
    if p.link_dia:
        linhas.append(f'- Versão do dia: {p.link_dia}')
        achou = True
    for pr in p.prs:
        if 'homologacao' in _labels(pr):
            linhas.append(f"- PR #{pr['number']} {pr.get('title', '')} → {pr.get('html_url', '')}")
            achou = True
    if p.ultimo_build:
        linhas.append(f"- Último build: {p.ultimo_build.get('conclusion') or p.ultimo_build.get('status')}"
                      f" · {p.ultimo_build.get('html_url', '')}")
    elif p.build_falhou:  # #228: recusado ou lento, no lugar da informação do build
        linhas.append(f'{AVISO_SEM_BUILD}.')
    if not achou and not p.erro and not p.link_falhou:
        linhas.append('Nada para testar agora.')
    return '\n'.join(linhas)


def _ajuda(p) -> str:
    itens = esperando(p)
    minhas = [i for i in p.issues_marco if i.get('state') == 'open'
              and any(a.get('login') for a in i.get('assignees', []))]
    etapas = sorted({e for i in minhas for e in ETAPAS if e in _labels(i)})
    pessoa = p.pessoa.lower()
    if p.erro or (p.ultimo_build or {}).get('conclusion') == 'failure':
        onde = 'GitHub indisponível ou build quebrado.'
        passo, palavra, ancora = ('Próximo passo: avisar quem cuida do PC e tentar de novo depois.',
                                  'diga "painel" para ver de novo', 'problemas-comuns')
    elif pedidos_para_responder(p):
        pedido = pedidos_para_responder(p)[0]
        onde = f'Você tem {len(pedidos_para_responder(p))} pedido(s) de resposta esperando.'
        cod = pedido.codigo or f'o pedido #{pedido.numero}'
        passo = f'Próximo passo: responder a {cod}' + (f' (#{pedido.numero})' if pedido.codigo else '')
        palavra, ancora = f'diga "responder a {cod}"', 'pedidos-de-resposta'
    elif itens:
        onde = f"Você tem {len(itens)} item(ns) esperando" + (f"; etapas: {', '.join(etapas)}." if etapas else '.')
        passo, palavra, ancora = f'Próximo passo: {itens[0].texto}', 'diga "pendências"', 'comandos'
        if {'entrada', 'refinando'} & set(etapas):
            palavra, ancora = 'diga "refinar o #N"', 'niveis-e-prioridades'
    else:
        onde = 'Nada está esperando você agora.'
        passo, palavra, ancora = 'Próximo passo: ver o menu ou adicionar algo novo.', 'diga "menu"', f'primeiros-passos-{pessoa}'
    return '\n'.join([f'Onde você está: {onde}', passo, f'Palavra ou comando: {palavra}',
                      f'Mais detalhes: docs/TUTORIAL.md#{ancora}'])


def historia_do_pr(gh, pr: int):
    """A issue-história do PR (label `historia`), ou a primeira citada; None se não cita nenhuma.

    Duas ou mais histórias: ValueError("Um PR, uma história: ...").
    """
    corpo = (gh.get(f'repos/{gh.repo}/pulls/{pr}') or {}).get('body')
    issues = [gh.get(f'repos/{gh.repo}/issues/{n}') or {'number': n} for n in issues_citadas(corpo)]
    if not issues:
        return None
    historias = [i for i in issues if nivel_de(i) == 'historia']
    if len(historias) > 1:
        nums = [f"#{i['number']}" for i in historias]
        raise UmaHistoriaPorPR(f"Um PR, uma história: este PR cita as histórias {', '.join(nums[:-1])} e {nums[-1]}.")
    return historias[0] if historias else issues[0]


BRASILIA = timezone(timedelta(hours=-3), 'Brasília')  # fixo: a nuvem roda em UTC


def _linha_versao(gh, n: int) -> str:
    sha = ((gh.get(f'repos/{gh.repo}/pulls/{n}') or {}).get('head') or {}).get('sha') or ''
    quando = data_da_cabeca(gh, sha)  # #261: a lista de commits pode parar nos 250 primeiros
    hora = quando.astimezone(BRASILIA).strftime('%Y-%m-%d %H:%M (Brasília)') if quando else 'data desconhecida'
    return f'Versão em teste: {sha[:7] or "desconhecida"} (último commit em {hora})'


def _cmd_questionario(gh, args) -> int:
    try:
        issue = historia_do_pr(gh, args.pr)
        if not issue:
            print(f'O PR #{args.pr} não aponta para nenhuma issue (faltou "Closes #n" na descrição).')
            return 1
        perguntas = questionario(issue.get('body') or '')
        versao = _linha_versao(gh, args.pr)
    except UmaHistoriaPorPR as e:
        print(e)
        return 1
    except ValueError:
        print('A issue não tem a seção "Critérios de aceite". Peça os critérios antes de homologar.')
        return 1
    except GitHubIndisponivel as e:
        print(f'GitHub indisponível: {e}')
        return 1
    except Exception as e:
        print(f'Não consegui montar o questionário ({type(e).__name__}: {e}).')
        return 1
    print(f'Questionário do PR #{args.pr} (issue #{issue["number"]}):')
    print(versao)
    print('\n'.join(f'{n}. {q}' for n, q in enumerate(perguntas, 1)))
    return 0


def _cmd_homologar(gh, args) -> int:
    pessoa = _pessoa(args.pessoa)
    if not pessoa:
        print(SEM_PESSOA)
        return 0
    if os.environ.get('TD_AGENTE') == '1':  # o agente usa a conta do Arthur: nunca homologa
        print('O agente do PC não pode homologar; só o Arthur ou o John. Nada foi registrado.')
        return 0
    if not re.fullmatch(r'[0-9a-fA-F]{7,40}', (args.sha or '').strip()):
        print('Informe a versão testada (--sha); rode o questionário para ver qual é')
        return 1
    try:
        with open(args.respostas, encoding='utf-8') as f:
            r = json.load(f)
        veredito = r['veredito']
        criterios = {str(k): str(v) for k, v in dict(r['criterios']).items()}
        comentario = str(r.get('comentario', ''))
    except (OSError, ValueError, KeyError, TypeError) as e:
        print(f'Não consegui ler o arquivo de respostas ({e}).')
        return 1
    if veredito not in VEREDITOS or any(v not in RESULTADOS for v in criterios.values()):
        print('Respostas inválidas: veredito deve ser homologo, ressalvas ou nao; '
              'cada critério deve ser sim, nao ou parcial.')
        return 1
    try:
        historia_do_pr(gh, args.pr)  # recusa PR com mais de uma história, antes de qualquer escrita
        dados_pr = gh.get(f'repos/{gh.repo}/pulls/{args.pr}') or {}
        origem = origem_do_pr(todos_os_commits_do_pr(gh, args.pr),
                              autor_pr=(dados_pr.get('user') or {}).get('login'),
                              head_sha=(dados_pr.get('head') or {}).get('sha'))
        h = Homologacao(pessoa, '', veredito, criterios, comentario,
                        datetime.now(timezone.utc).isoformat())
        acoes = registrar(gh, args.pr, h, origem, sha_testado=args.sha.strip())
    except RegistroParcial as e:
        print(f'Parei no meio. Já foi feito: {"; ".join(a.rstrip(".") for a in e.acoes)}. Falhou: {e.erro}.')
        return 1
    except UmaHistoriaPorPR as e:
        print(e)
        return 1
    except GitHubIndisponivel as e:
        print(f'GitHub indisponível: {e}')
        return 1
    except Exception as e:  # nunca mostrar traceback a quem usa pelo celular
        print(f'Não consegui registrar a homologação ({type(e).__name__}: {e}). Nada mais foi feito.')
        return 1
    print('\n'.join(acoes))
    return 0


def _cmd_novo(gh, args) -> int:
    autor = _pessoa(args.autor)
    if not autor:
        print(SEM_PESSOA)
        return 0
    try:
        r = criar_issue(gh, args.tipo, args.titulo, args.descricao, args.criterio or [],
                        args.futuro, autor, args.relacionada)
    except ValueError as e:
        print(e)
        return 1
    except GitHubIndisponivel as e:
        print(f'GitHub indisponível: {e}')
        return 1
    except Exception as e:  # nunca mostrar traceback a quem usa pelo celular
        print(f'Não consegui registrar ({type(e).__name__}: {e}). Nada mais foi feito.')
        return 1
    print(f'Registrado: #{r["numero"]} {r["url"]}')
    return 0


def _cmd_refinar(gh, args) -> int:
    try:
        acoes = refinar(gh, args.issue, args.nivel, args.prioridade, args.tamanho, args.pai,
                        args.hipotese)
    except RefinoRecusado as e:
        print(f'{str(e).rstrip(".")}. Nada foi alterado.')
        return 1
    except RegistroParcial as e:
        print(f'Parei no meio. Já foi feito: {"; ".join(a.rstrip(".") for a in e.acoes)}. Falhou: {e.erro}.')
        return 1
    except GitHubIndisponivel as e:
        print(f'GitHub indisponível: {e}')
        return 1
    except Exception as e:  # nunca mostrar traceback a quem usa pelo celular
        print(f'Não consegui refinar ({type(e).__name__}: {e}). Nada mais foi feito.')
        return 1
    print('\n'.join(acoes))
    return 0


def _cmd_aprovar(gh, args, pessoa) -> int:
    local = os.environ.get('CLAUDE_CODE_REMOTE') != 'true'
    try:
        print(aprovar(gh, args.pr, pessoa, local))
    except GitHubIndisponivel as e:
        print(f'GitHub indisponível: {e}')
        return 1
    except Exception as e:  # nunca mostrar traceback a quem usa pelo celular
        print(f'Não consegui aprovar ({type(e).__name__}: {e}). Nada mais foi feito.')
        return 1
    return 0


def _escrita(acao, verbo: str, *a, **kw):
    """Roda uma ação de pedido; devolve (código, linhas). Nenhuma falha mostra traceback."""
    try:
        return 0, acao(*a, **kw)
    except PedidoRecusado as e:
        return 1, [f'{str(e).rstrip(".")}. Nada foi alterado.']
    except RegistroParcial as e:
        return 1, [f'Parei no meio. Já foi feito: {"; ".join(x.rstrip(".") for x in e.acoes)}. Falhou: {e.erro}.']
    except GitHubIndisponivel as e:
        return 1, [f'GitHub indisponível: {e}']
    except Exception as e:  # nunca mostrar traceback a quem usa pelo celular
        return 1, [f'Não consegui {verbo} ({type(e).__name__}: {e}). Nada mais foi feito.']


def _cmd_pedir(gh, args, autor) -> int:
    opcoes = {}
    for item in args.opcao or []:
        letra, igual, texto = item.partition('=')
        if not igual:
            print(f'Opção "{item}" inválida: use LETRA="texto", por exemplo A="2D". Nada foi alterado.')
            return 1
        opcoes[letra.strip()] = texto.strip()
    quem = [_pessoa(q) or q for q in args.quem or []]
    codigo, linhas = _escrita(pedir, 'criar o pedido', gh, args.titulo, args.pergunta, opcoes,
                              args.recomendacao or '', quem, args.regra, args.destrava or [],
                              args.prioridade, autor)
    if codigo == 0:
        r = linhas
        linhas = [f'Pedido criado: #{r["numero"]} {r["url"]}'] + [a for a in r['acoes'][1:]]
    print('\n'.join(linhas))
    return codigo


def _cmd_responder(gh, args, pessoa) -> int:
    codigo, linhas = _escrita(responder, 'responder', gh, args.pedido, pessoa, args.opcao,
                              args.comentario or '')
    print('\n'.join(linhas))
    return codigo


def _cmd_registrar_decisao(gh, args, pessoa) -> int:
    codigo, linhas = _escrita(registrar_decisao, 'registrar a decisão', gh, args.pedido, pessoa)
    print('\n'.join(linhas))
    return codigo


def _pedidos_da_pessoa(gh, pessoa: str) -> str:
    """Pedidos abertos que esperam esta pessoa, com a mensagem completa. Só lê."""
    linhas = [f'Pedidos esperando {pessoa}']
    achados = gh.get(f'repos/{gh.repo}/issues?labels=decisao&state=open&per_page=100') or []
    mostrou = False
    for issue in achados:
        pedido = None if issue.get('pull_request') else ler_pedido(issue)
        if pedido is None or pessoa.lower() not in (q.lower() for q in pedido.quem):
            continue
        comentarios = gh.get(f'repos/{gh.repo}/issues/{pedido.numero}/comments?per_page=100') or []
        de_fora: list[str] = []
        respostas = ler_respostas(comentarios, de_fora)
        st, escolhida, avisos = estado(pedido, respostas, False, False)
        minha = any(r.pessoa.lower() == pessoa.lower() for r in respostas)
        if st == 'aguardando' and minha:
            continue
        mostrou = True
        prioridade = next((l for l in sorted(_labels(issue)) if l in ('P0', 'P1', 'P2', 'P3')), '')
        linhas += ['', f'#{pedido.numero} {pedido.titulo}' + (f' · {prioridade}' if prioridade else ''),
                   f'Situação: {st}' + (f' (opção {escolhida})' if escolhida else ''),
                   f'Pergunta: {pedido.pergunta}', 'Opções:']
        linhas += [f'  {l}: {t}' for l, t in pedido.opcoes.items()]
        linhas += [f'Recomendação: {pedido.recomendacao or "sem recomendação"}',
                   f'Quem responde: {", ".join(pedido.quem)} (regra: {pedido.regra})']
        linhas += [f'Respostas até agora: {r.pessoa}: opção {r.opcao}' for r in respostas] or []
        linhas += avisos + de_fora
        if issue.get('html_url'):
            linhas.append(f'Link: {issue["html_url"]}')
    if not mostrou:
        linhas.append('Nenhum pedido esperando você agora.')
    return '\n'.join(linhas)


def _cmd_configurar(gh, args) -> int:
    try:
        acoes = configurar(gh, args.aplicar)
    except GitHubIndisponivel as e:
        print(f'GitHub indisponível: {e}')
        return 1
    except Exception as e:  # nunca mostrar traceback a quem usa pelo celular
        print(f'Não consegui configurar ({type(e).__name__}: {e}). Nada mais foi feito.')
        return 1
    print('\n'.join(acoes))
    if not args.aplicar:
        print('Simulação: nada foi alterado. Use --aplicar para executar.')
    return 0


def main(argv: list[str] | None = None, gh=None) -> int:
    ap = argparse.ArgumentParser(prog='esteira')
    sub = ap.add_subparsers(dest='comando', required=True)
    for nome in ('painel', 'pendencias', 'testar', 'ajuda'):
        sub.add_parser(nome).add_argument('--pessoa')
    q = sub.add_parser('questionario')
    q.add_argument('--pr', type=int, required=True)
    h = sub.add_parser('homologar')
    h.add_argument('--pr', type=int, required=True)
    h.add_argument('--pessoa')
    h.add_argument('--respostas', required=True)
    h.add_argument('--sha')
    n = sub.add_parser('novo')
    n.add_argument('--tipo', required=True)
    n.add_argument('--titulo', required=True)
    n.add_argument('--descricao', required=True)
    n.add_argument('--criterio', action='append')
    n.add_argument('--futuro', action='store_true')
    n.add_argument('--autor')
    n.add_argument('--relacionada', type=int)
    rf = sub.add_parser('refinar')
    rf.add_argument('--issue', type=int, required=True)
    rf.add_argument('--nivel', required=True)
    rf.add_argument('--prioridade', required=True)
    rf.add_argument('--tamanho', choices=['P', 'M', 'G'])
    rf.add_argument('--pai', type=int)
    rf.add_argument('--hipotese')
    ra = sub.add_parser('rastrear')
    ra.add_argument('--issue', type=int, required=True)
    sub.add_parser('progresso').add_argument('--pessoa')
    mt = sub.add_parser('metricas')
    mt.add_argument('--marco', required=True)
    mt.add_argument('--anterior')
    a = sub.add_parser('aprovar')
    a.add_argument('--pr', type=int, required=True)
    a.add_argument('--pessoa')
    pd = sub.add_parser('pedir')
    pd.add_argument('--titulo', required=True)
    pd.add_argument('--pergunta', required=True)
    pd.add_argument('--opcao', action='append')
    pd.add_argument('--recomendacao')
    pd.add_argument('--quem', action='append')
    pd.add_argument('--regra', default='todos')
    pd.add_argument('--destrava', type=int, action='append')
    pd.add_argument('--prioridade', required=True)
    pd.add_argument('--autor')
    rs = sub.add_parser('responder')
    rs.add_argument('--pedido', type=int, required=True)
    rs.add_argument('--pessoa')
    rs.add_argument('--opcao', required=True)
    rs.add_argument('--comentario')
    rg = sub.add_parser('registrar-decisao')
    rg.add_argument('--pedido', type=int, required=True)
    rg.add_argument('--pessoa')
    pds = sub.add_parser('pedidos')
    pds.add_argument('--pessoa')
    c = sub.add_parser('configurar')
    c.add_argument('--aplicar', action='store_true')
    args = ap.parse_args(argv)

    if hasattr(sys.stdout, 'reconfigure'):
        try:
            sys.stdout.reconfigure(encoding='utf-8')
        except (OSError, ValueError):
            pass

    leitura = args.comando in ('painel', 'pendencias', 'testar', 'ajuda', 'rastrear', 'metricas', 'pedidos', 'progresso')
    pessoa = _pessoa(getattr(args, 'pessoa', None))
    if leitura and args.comando not in ('rastrear', 'metricas', 'progresso') and not pessoa:
        print(SEM_PESSOA)
        return 0
    if args.comando in ('homologar', 'aprovar', 'responder', 'registrar-decisao') and not pessoa:
        print(SEM_PESSOA)
        return 0
    if args.comando == 'metricas':
        for etiqueta in (args.marco, args.anterior):
            if etiqueta is not None and etiqueta not in LABELS_MARCO:
                print(f'"{etiqueta}" não é uma etiqueta de marco. Use uma destas: {", ".join(sorted(LABELS_MARCO))}.')
                return 1
    gh = gh or _criar_gh(leitura and args.comando != 'metricas')  # métricas: sem prazo curto
    if gh is None:
        print('GitHub indisponível: não identifiquei o repositório pelo remoto origin.')
        return 0 if leitura else 1
    if args.comando == 'rastrear':
        print(rastrear(gh, args.issue))
        return 0
    if args.comando == 'progresso':
        try:
            print(texto_do_progresso(coletar_progresso(gh, pessoa)))
        except Exception as e:  # leitura nunca quebra a sessão
            print(f'GitHub indisponível ({e}).')
        return 0
    if args.comando == 'metricas':
        try:
            atual = calcular(gh, args.marco)
            anterior = calcular(gh, args.anterior) if args.anterior else None
            print(f'Métricas do {nome_do_marco(args.marco)}')
            print(formatar(atual, anterior))
        except Exception as e:  # leitura nunca quebra a sessão
            print(f'Não consegui calcular as métricas ({type(e).__name__}: {e}).')
        return 0
    if args.comando == 'configurar':
        return _cmd_configurar(gh, args)
    if args.comando == 'pedir':
        autor = _pessoa(args.autor)
        if not autor:
            print(SEM_PESSOA)
            return 0
        return _cmd_pedir(gh, args, autor)
    if args.comando == 'responder':
        return _cmd_responder(gh, args, pessoa)
    if args.comando == 'registrar-decisao':
        return _cmd_registrar_decisao(gh, args, pessoa)
    if args.comando == 'pedidos':
        try:
            print(_pedidos_da_pessoa(gh, pessoa))
        except Exception as e:  # leitura nunca quebra a sessão
            print(f'GitHub indisponível ({e}).')
        return 0
    if args.comando == 'novo':
        return _cmd_novo(gh, args)
    if args.comando == 'refinar':
        return _cmd_refinar(gh, args)
    if args.comando == 'aprovar':
        return _cmd_aprovar(gh, args, pessoa)
    if args.comando == 'questionario':
        return _cmd_questionario(gh, args)
    if args.comando == 'homologar':
        return _cmd_homologar(gh, args)
    try:
        p = _painel(gh, pessoa)
        texto = {'painel': renderizar, 'pendencias': _pendencias,
                 'testar': _testar, 'ajuda': _ajuda}[args.comando](p)
    except Exception as e:  # leitura nunca quebra a sessão
        texto = f'GitHub indisponível ({e}).'
    print(texto)
    return 0
