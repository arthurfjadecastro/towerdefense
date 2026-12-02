"""Regras de autorização da esteira: labels, origem do PR, suíte e merge."""
import re
from dataclasses import dataclass
from datetime import datetime
from typing import Literal

ARTHUR = 'arthurfjadecastro'
JOHN = 'Johnmaycon15'

LABELS_ETAPA = frozenset({
    'entrada', 'futuro', 'refinando', 'pronto-para-agente', 'em-andamento',
    'testes-automaticos', 'homologacao', 'homologado', 'refazer'})
LABELS_TIPO = frozenset({'ideia', 'bug', 'mudanca', 'definicao', 'hipotese'})
LABELS_MARCO = frozenset({'marco-1', 'marco-2', 'marco-3'})
LABELS_SINAL = frozenset({'decisao', 'bloqueado', 'aprovado-arthur'})
LABELS_RESTRITOS = frozenset({'pronto-para-agente', 'aprovado-arthur', 'refazer'})

POSITIVOS = ('homologo', 'ressalvas')


def label_valido(label: str, actor: str, via_veredito_nao: bool = False) -> bool:
    if label not in LABELS_ETAPA | LABELS_TIPO | LABELS_MARCO | LABELS_SINAL:
        return False
    if label not in LABELS_RESTRITOS:
        return True
    if label == 'refazer' and via_veredito_nao:
        return True
    return actor == ARTHUR


_TRAILER_JOHN = re.compile(r'^\s*feito-por:\s*john\b', re.I | re.M)


def _nome_do_john(nome: str) -> bool:
    # "John", "John Maycon", "Johnmaycon15": na dúvida, é do John (a regra mais rígida)
    return nome.strip().lower().startswith('john')


def origem_do_pr(commits: list[dict], autor_pr: str | None = None) -> Literal['john', 'agente', 'arthur']:
    """De quem é o trabalho do PR. `autor_pr` é o login de quem abriu o PR (`user.login`)."""
    if autor_pr == JOHN:
        return 'john'
    autores = []
    for c in commits:
        info = c.get('commit') or {}
        autor = (info.get('author') or {}).get('name') or ''
        autores.append(autor)
        login = (c.get('author') or {}).get('login')  # conta do GitHub do commit; pode ser null
        if login == JOHN or _nome_do_john(autor) or _TRAILER_JOHN.search(info.get('message') or ''):
            return 'john'
    if autores and all(a == 'Agente PC' for a in autores):
        return 'agente'
    return 'arthur'


CHECK_DOS_TESTES = 'testes'  # job de .github/workflows/testes.yml


def suite_verde(check_runs: list[dict]) -> bool:
    """Verde só com o check `testes` presente e com sucesso, e nenhum outro check pendente ou falho."""
    testes_ok = any(c.get('name') == CHECK_DOS_TESTES and c.get('status') == 'completed'
                    and c.get('conclusion') == 'success' for c in check_runs)
    return testes_ok and all(c.get('status') == 'completed'
                             and c.get('conclusion') in ('success', 'skipped', 'neutral')
                             for c in check_runs)


@dataclass(frozen=True)
class Homologacao:
    pessoa: str
    autor_login: str
    veredito: str
    criterios: dict[str, str]
    comentario: str
    quando: str
    sha: str = ''  # versão (commit do PR) que foi testada


def data_iso(valor) -> datetime | None:
    """Data ISO 8601 do GitHub ('...Z' ou com fuso); None se faltar ou for inválida."""
    if not isinstance(valor, str) or not valor:
        return None
    try:
        d = datetime.fromisoformat(valor.replace('Z', '+00:00'))
    except ValueError:
        return None
    return d if d.tzinfo else None


def ultimo_commit_em(commits: list[dict]) -> datetime | None:
    """Data do commit mais novo do PR (data do committer). None se algum commit não tiver data."""
    datas = [data_iso(((c.get('commit') or {}).get('committer') or {}).get('date')) for c in commits]
    if not datas or any(d is None for d in datas):
        return None
    return max(datas)


def pode_fazer_merge(origem: str, homologacoes: list[Homologacao],
                     aprovado_por: str | None, verde: bool, *, head_sha: str) -> tuple[bool, str]:
    """`head_sha` é a versão atual do PR: só contam homologações feitas nessa versão.

    `aprovado_por` deve vir já conferido contra a versão (aprovação depois do último commit).
    """
    if not verde:
        return False, 'a suíte de testes ainda não está verde'
    if not head_sha:
        return False, 'não consegui conferir a versão do PR'
    da_versao = [h for h in homologacoes if h.sha == head_sha]
    if homologacoes and not da_versao:
        return False, 'as homologações são de uma versão anterior do PR; falta homologar a versão atual'
    homologacoes = da_versao
    ordenadas = sorted(homologacoes, key=lambda h: h.quando)  # estável: empate vale a última da lista
    if ordenadas and ordenadas[-1].veredito == 'nao':
        return False, 'a última homologação foi "não homologo"; falta nova homologação'
    ultima_por_pessoa: dict[str, Homologacao] = {}
    for h in ordenadas:
        ultima_por_pessoa[h.pessoa] = h
    validas = [h for h in ultima_por_pessoa.values() if h.veredito in POSITIVOS]
    arthur_confirmado = any(h.autor_login == ARTHUR for h in validas
                            if h.pessoa == 'Arthur')
    arthur_aprovou = aprovado_por == ARTHUR
    if origem == 'john':
        if arthur_confirmado or (arthur_aprovou and any(h.pessoa == 'Arthur' for h in validas)):
            return True, 'homologado pelo Arthur'
        return False, 'falta a homologação do Arthur'
    if arthur_confirmado or (arthur_aprovou and validas):
        return True, 'homologado e aprovado'
    return False, 'falta a homologação do Arthur ou a aprovação dele'
