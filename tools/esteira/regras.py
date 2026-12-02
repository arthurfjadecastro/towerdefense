"""Regras de autorização da esteira: labels, origem do PR, suíte e merge."""
from dataclasses import dataclass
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


def origem_do_pr(commits: list[dict]) -> Literal['john', 'agente', 'arthur']:
    autores = []
    for c in commits:
        info = c.get('commit', {})
        autor = info.get('author', {}).get('name', '')
        autores.append(autor)
        linhas = [l.strip() for l in info.get('message', '').splitlines()]
        if autor == 'John' or 'Feito-por: John' in linhas:
            return 'john'
    if autores and all(a == 'Agente PC' for a in autores):
        return 'agente'
    return 'arthur'


def suite_verde(check_runs: list[dict]) -> bool:
    if not check_runs:
        return False
    return all(c.get('status') == 'completed'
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


def pode_fazer_merge(origem: str, homologacoes: list[Homologacao],
                     aprovado_por: str | None, verde: bool) -> tuple[bool, str]:
    if not verde:
        return False, 'a suíte de testes ainda não está verde'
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
