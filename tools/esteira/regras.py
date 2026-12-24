"""Regras de autorização da esteira: labels, origem do PR, suíte e merge."""
import re
from dataclasses import dataclass
from datetime import datetime
from typing import Literal

ARTHUR = 'arthurfjadecastro'
JOHN = 'Johnmaycon15'

ETAPAS = ['entrada', 'refinando', 'pronto-para-agente', 'em-andamento',
          'testes-automaticos', 'homologacao', 'homologado', 'refazer', 'futuro']
LABELS_ETAPA = frozenset(ETAPAS)
LABELS_TIPO = frozenset({'ideia', 'bug', 'mudanca', 'definicao', 'hipotese', 'processo'})
LABELS_MARCO = frozenset({'marco-1', 'marco-2', 'marco-3'})
LABELS_SINAL = frozenset({'decisao', 'bloqueado', 'aprovado-arthur'})
LABELS_NIVEL = frozenset({'epico', 'historia', 'tarefa'})
LABELS_PRIORIDADE = frozenset({'P0', 'P1', 'P2', 'P3'})
LABELS_TAMANHO = frozenset({'tam-P', 'tam-M', 'tam-G'})
LABELS_RESTRITOS = frozenset({'aprovado-arthur', 'refazer'})  # `pronto-para-agente` deixou de ser (#261)

POSITIVOS = ('homologo', 'ressalvas')


def nome_do_marco(etiqueta: str) -> str:
    """O nome do marco para a pessoa: a etiqueta `marco-1` (uma de `LABELS_MARCO`) vira `Marco 1`."""
    return 'Marco ' + etiqueta.removeprefix('marco-')


def label_valido(label: str, actor: str, via_veredito_nao: bool = False) -> bool:
    if label not in (LABELS_ETAPA | LABELS_TIPO | LABELS_MARCO | LABELS_SINAL
                     | LABELS_NIVEL | LABELS_PRIORIDADE | LABELS_TAMANHO):
        return False
    if label not in LABELS_RESTRITOS:
        return True
    if label == 'refazer' and via_veredito_nao:
        return True
    return actor == ARTHUR


# O PR do marco (#261): toda a linha do marco vai numa branch `versao-em-teste/<etiqueta do marco>`
# com um PR só para a versão principal. É reconhecido pela branch de origem, não por número nem etiqueta.
PREFIXO_DA_VERSAO_EM_TESTE = 'versao-em-teste/'


def e_pr_do_marco(pr: dict | None) -> bool:
    """Verdadeiro quando a branch de origem do PR (`head.ref`) começa com `versao-em-teste/` e é do
    próprio repositório (`head.repo.full_name == base.repo.full_name`): PR de fork não é o do marco.

    Faltando qualquer desses campos, não é: vale a regra de um PR comum."""
    pr = pr or {}
    head = pr.get('head') or {}
    ref = head.get('ref')
    origem = (head.get('repo') or {}).get('full_name')
    base = ((pr.get('base') or {}).get('repo') or {}).get('full_name')
    return (isinstance(ref, str) and ref.startswith(PREFIXO_DA_VERSAO_EM_TESTE)
            and isinstance(origem, str) and bool(origem) and origem == base)


_TRAILER_JOHN = re.compile(r'^\s*feito-por:\s*john\b', re.I | re.M)


def _nome_do_john(nome: str) -> bool:
    # "John", "John Maycon", "Johnmaycon15": na dúvida, é do John (a regra mais rígida)
    return nome.strip().lower().startswith('john')


def origem_do_pr(commits: list[dict], autor_pr: str | None = None,
                 head_sha: str | None = None) -> Literal['john', 'agente', 'arthur']:
    """De quem é o trabalho do PR. `autor_pr` é o login de quem abriu o PR (`user.login`).

    `head_sha` (a cabeça do PR): o GitHub lista só os 250 primeiros commits de um PR; se o último
    commit lido não é a cabeça, a lista está incompleta e a origem é a mais exigente, 'john' (#261).
    Commit sem `sha` (o GitHub sempre manda) não permite conferir: vale a lista como veio.
    """
    if autor_pr == JOHN:
        return 'john'
    if head_sha and commits and commits[-1].get('sha') not in (None, head_sha):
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


def ultimas_por_pessoa(homologacoes: list[Homologacao]) -> dict[str, Homologacao]:
    """A homologação mais recente de cada pessoa (ordem por `quando`; empate vale a última da lista)."""
    ultimas: dict[str, Homologacao] = {}
    for h in sorted(homologacoes, key=lambda h: h.quando):  # estável
        ultimas[h.pessoa] = h
    return ultimas


def pode_fazer_merge(origem: str, homologacoes: list[Homologacao],
                     aprovado_por: str | None, verde: bool, *, head_sha: str,
                     pr_do_marco: bool = False) -> tuple[bool, str]:
    """`head_sha` é a versão atual do PR: só contam homologações feitas nessa versão.

    `aprovado_por` deve vir já conferido contra a versão (aprovação depois do último commit).
    `pr_do_marco` (#261, ver `e_pr_do_marco`): além do que já era exigido, valem as condições de
    `falta_no_pr_do_marco` (a do Arthur e a do John positivas, de contas diferentes, sem "não").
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
    arthur_aprovou = aprovado_por == ARTHUR
    if pr_do_marco:
        return _merge_do_pr_do_marco(ultimas_por_pessoa(ordenadas), arthur_aprovou)
    if ordenadas and ordenadas[-1].veredito == 'nao':
        return False, 'a última homologação foi "não homologo"; falta nova homologação'
    validas = [h for h in ultimas_por_pessoa(ordenadas).values() if h.veredito in POSITIVOS]
    arthur_confirmado = any(h.autor_login == ARTHUR for h in validas
                            if h.pessoa == 'Arthur')
    if origem == 'john':
        if arthur_confirmado or (arthur_aprovou and any(h.pessoa == 'Arthur' for h in validas)):
            return True, 'homologado pelo Arthur'
        return False, 'falta a homologação do Arthur'
    if arthur_confirmado or (arthur_aprovou and validas):
        return True, 'homologado e aprovado'
    return False, 'falta a homologação do Arthur ou a aprovação dele'


def falta_no_pr_do_marco(ultimas: dict[str, Homologacao]) -> str | None:
    """O que impede as homologações do PR do marco de valerem, ou None se valem.

    `ultimas`: a última homologação de cada pessoa, só da versão atual. Valem quando a do Arthur e a
    do John são positivas e foram escritas por contas do GitHub diferentes. Um "não" diz de quem é.
    Serve ao merge (`pode_fazer_merge`) e à marca `homologado` (`homologacao.registrar`)."""
    nao = [p for p in ('Arthur', 'John') if p in ultimas and ultimas[p].veredito == 'nao']
    if len(nao) == 2:
        return 'o Arthur e o John não homologaram a versão atual'
    if nao:
        return f'o {nao[0]} não homologou a versão atual'
    faltam = [p for p in ('Arthur', 'John') if p not in ultimas or ultimas[p].veredito not in POSITIVOS]
    if len(faltam) == 2:
        return 'faltam as homologações do Arthur e do John na versão atual'
    if faltam:
        return f'falta a homologação do {faltam[0]} na versão atual'
    if ultimas['Arthur'].autor_login == ultimas['John'].autor_login:
        return 'as homologações do Arthur e do John vieram da mesma conta do GitHub; cada um homologa com a sua'
    return None


def _merge_do_pr_do_marco(ultimas: dict[str, Homologacao], arthur_aprovou: bool) -> tuple[bool, str]:
    """Além de `falta_no_pr_do_marco`, o que já era exigido: a homologação do Arthur veio da conta
    dele, ou ele aprovou esta versão."""
    motivo = falta_no_pr_do_marco(ultimas)
    if motivo:
        return False, motivo
    if ultimas['Arthur'].autor_login != ARTHUR and not arthur_aprovou:
        return False, 'a homologação do Arthur não veio da conta dele; falta a aprovação do Arthur nesta versão'
    return True, 'homologado pelo Arthur e pelo John'


# ---- camadas ágeis: nível, prioridade, tamanho ----

def _labels(issue: dict) -> set[str]:
    return {(l.get('name') if isinstance(l, dict) else l) for l in issue.get('labels') or []}


def _do_grupo(issue: dict, grupo: frozenset) -> list[str]:
    return sorted(_labels(issue) & grupo)


def _unico(issue: dict, grupo: frozenset) -> str | None:
    achados = _do_grupo(issue, grupo)
    return achados[0] if len(achados) == 1 else None


class UmaHistoriaPorPR(ValueError):
    """O PR cita duas ou mais histórias."""


def issues_citadas(corpo: str | None) -> list[int]:
    """Números citados após Closes/Fixes/Resolves (e variantes), na ordem, sem repetição.

    Aceita `Closes #7`, `Closes #7, #8` e `Closes #7, Closes #8`.
    """
    achados: list[int] = []
    for m in re.finditer(r'\b(?:close[sd]?|fix(?:e[sd])?|resolve[sd]?)\s+(#\d+(?:\s*,\s*#\d+)*)',
                         corpo or '', re.I):
        for n in re.findall(r'#(\d+)', m.group(1)):
            if int(n) not in achados:
                achados.append(int(n))
    return achados


# Entregue: na versão em teste, com os testes passando (a etapa a partir de `testes-automaticos`).
# Dentro do marco a história fica aberta até a release, então fechada não basta como sinal (#304).
ETAPAS_ENTREGUES = frozenset({'testes-automaticos', 'homologacao', 'homologado', 'aprovado-arthur'})
ETAPAS_HOMOLOGADAS = frozenset({'homologado', 'aprovado-arthur'})


def historia_entregue(historia: dict) -> bool:
    return historia.get('state') == 'closed' or bool(_labels(historia) & ETAPAS_ENTREGUES)


def historia_homologada(historia: dict) -> bool:
    return historia.get('state') == 'closed' or bool(_labels(historia) & ETAPAS_HOMOLOGADAS)


def nivel_de(issue: dict) -> str | None:
    return _unico(issue, LABELS_NIVEL)


def prioridade_de(issue: dict) -> str | None:
    return _unico(issue, LABELS_PRIORIDADE)


def tamanho_de(issue: dict) -> str | None:
    return _unico(issue, LABELS_TAMANHO)


def chave_prioridade(issue: dict) -> tuple[int, int]:
    """Para ordenar: P0, P1, P2, P3, sem prioridade; empate pelo número."""
    p = prioridade_de(issue)
    return (int(p[1]) if p else 4, issue.get('number', 0))


def refinada(issue: dict) -> bool:
    """Issue aberta que já saiu de `entrada`/`futuro`."""
    return issue.get('state') == 'open' and not (_labels(issue) & {'entrada', 'futuro'})


@dataclass(frozen=True)
class Problema:
    numero: int
    texto: str
    leve: bool


def problemas_estruturais(issues: list[dict], pais: dict[int, int | None],
                          isentos_p0: frozenset | set = frozenset()) -> list[Problema]:
    """Problemas de estrutura das issues refinadas. `pais` mapeia filho -> pai (ou None).

    `isentos_p0`: pedidos de resposta, cujos responsáveis são a lista "Quem responde"."""
    out: list[Problema] = []
    for i in issues:
        if not refinada(i):
            continue
        n = i['number']
        niveis = _do_grupo(i, LABELS_NIVEL)
        prios = _do_grupo(i, LABELS_PRIORIDADE)
        if _labels(i) & {'hipotese', 'decisao'}:
            # itens de gestão: fora da hierarquia; só o P0 sem responsável vale
            if 'P0' in prios and not i.get('assignees') and n not in isentos_p0:
                out.append(Problema(n, 'P0 aberto sem responsável', False))
            continue
        tams = _do_grupo(i, LABELS_TAMANHO)
        if not niveis:
            out.append(Problema(n, 'Item refinado sem nível (épico, história ou tarefa)', False))
        elif len(niveis) > 1:
            out.append(Problema(n, 'Tem mais de um nível: deixe só um', False))
        if not prios:
            out.append(Problema(n, 'Item refinado sem prioridade (P0 a P3)', False))
        elif len(prios) > 1:
            out.append(Problema(n, 'Tem mais de uma prioridade: deixe só uma', False))
        if len(tams) > 1:
            out.append(Problema(n, 'Tem mais de um tamanho: deixe só um', False))
        nivel = niveis[0] if len(niveis) == 1 else None
        if nivel == 'historia' and not tams:
            out.append(Problema(n, 'História sem tamanho (P, M ou G)', False))
        if nivel == 'tarefa' and not pais.get(n):
            out.append(Problema(n, 'Tarefa sem história-pai', False))
        if nivel == 'historia' and not pais.get(n):
            out.append(Problema(n, 'História sem épico', True))
        if 'P0' in prios and not i.get('assignees'):
            out.append(Problema(n, 'P0 aberto sem responsável', False))
    return out


_PAI_ESPERADO = {'tarefa': 'historia', 'historia': 'epico'}
_NOME = {'epico': 'épico', 'historia': 'história', 'tarefa': 'tarefa'}


def validar_refino(nivel: str, prioridade: str, tamanho: str | None,
                   nivel_do_pai: str | None, tem_pai: bool) -> str | None:
    """Mensagem de recusa para um refino inválido, ou None se estiver certo."""
    if tamanho and nivel != 'historia':
        return 'Só história tem tamanho: tire o tamanho'
    if nivel == 'historia' and not tamanho:
        return 'Toda história precisa de tamanho (P, M ou G)'
    if nivel == 'epico':
        return 'Um épico não tem pai' if tem_pai else None
    if not tem_pai:
        return 'Tarefa precisa de uma história-pai' if nivel == 'tarefa' else None
    if nivel_do_pai is None:
        return 'Refine o #<pai> primeiro (ele ainda não tem nível)'
    esperado = _PAI_ESPERADO[nivel]
    if nivel_do_pai != esperado:
        return f'O pai de uma {_NOME[nivel]} precisa ser {"uma história" if esperado == "historia" else "um épico"}'
    return None
