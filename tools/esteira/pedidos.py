"""Pedidos de resposta: leitura do pedido, respostas, estado calculado e registro da decisão (regras puras)."""
import re
from dataclasses import dataclass, replace

from tools.esteira.homologacao import PESSOA_DA_CONTA, como_texto, dados_da_equipe, linha_json
from tools.esteira.regras import ultimas_por_pessoa

MARCADOR_RESPOSTA = '<!-- esteira:resposta:v1 -->'
MARCADOR_DECISAO = '<!-- esteira:decisao:v1 -->'

ESTADOS = ('aguardando', 'em conflito', 'pronto para registrar', 'decidido')


@dataclass(frozen=True)
class Pedido:
    numero: int
    titulo: str
    pergunta: str
    opcoes: dict[str, str]
    recomendacao: str
    quem: tuple[str, ...]
    regra: str  # 'todos' ou 'qualquer um'
    destrava: tuple[int, ...]
    codigo: str | None


@dataclass(frozen=True)
class Resposta:
    pessoa: str
    autor_login: str
    opcao: str
    comentario: str
    quando: str


_OPCAO = re.compile(r'^\s*[-*]\s+([A-Za-z0-9]+)\s*:\s*(.+?)\s*$')
_ITEM = re.compile(r'^\s*[-*]\s+(.+?)\s*$')
_CODIGO = re.compile(r'\bD(\d+)\b')
_DEPENDE = re.compile(r'^[ \t]*depende de:[ \t]*(#\d+(?:[ \t]*,[ \t]*#\d+)*)', re.I | re.M)


def _secoes(corpo: str) -> dict[str, list[str]]:
    secoes: dict[str, list[str]] = {}
    atual = None
    for linha in (corpo or '').splitlines():
        m = re.match(r'^##\s+(.+?)\s*$', linha)
        if m:
            atual = m.group(1).lower()
            secoes.setdefault(atual, [])
        elif atual is not None:
            secoes[atual].append(linha)
    return secoes


def _texto(linhas: list[str]) -> str:
    return '\n'.join(linhas).strip()


def ler_pedido(issue: dict) -> Pedido | None:
    """O pedido descrito pela issue, ou None se faltar Pergunta, Opções ou Quem responde."""
    secoes = _secoes(issue.get('body') or '')
    pergunta = _texto(secoes.get('pergunta', []))
    opcoes: dict[str, str] = {}
    for linha in secoes.get('opções', []):
        m = _OPCAO.match(linha)
        if m:
            opcoes[m.group(1).upper()] = m.group(2)
    quem = tuple(m.group(1) for m in map(_ITEM.match, secoes.get('quem responde', [])) if m)
    if not pergunta or not opcoes or not quem:
        return None
    regra = 'qualquer um' if _texto(secoes.get('regra', [])).lower().startswith('qualquer') else 'todos'
    destrava = tuple(dict.fromkeys(int(n) for n in re.findall(r'#(\d+)', _texto(secoes.get('destrava', [])))))
    titulo = issue.get('title') or ''
    codigo = _CODIGO.search(titulo)
    return Pedido(
        numero=issue.get('number', 0), titulo=titulo, pergunta=pergunta, opcoes=opcoes,
        recomendacao=_texto(secoes.get('recomendação', [])), quem=quem, regra=regra,
        destrava=destrava, codigo=f'D{codigo.group(1)}' if codigo else None)


def formatar_resposta(r: Resposta) -> str:
    linhas = [MARCADOR_RESPOSTA,
              linha_json({'pessoa': r.pessoa, 'opcao': r.opcao, 'comentario': r.comentario, 'quando': r.quando}),
              '', f'**Resposta de {r.pessoa}**: opção {r.opcao}']
    if r.comentario:
        linhas += ['', f'Comentário: {r.comentario}']
    return '\n'.join(linhas)


def ler_respostas(comentarios: list[dict], avisos: list[str] | None = None) -> list[Resposta]:
    """Respostas escritas pela equipe (R3; as de fora viram um aviso em `avisos`).

    Conta conhecida manda no nome; conta da equipe desconhecida vale o declarado.
    Dados com tipo errado são ignorados: um comentário quebrado nunca derruba quem lê.
    """
    lidas = []
    for autor, d in dados_da_equipe(comentarios, MARCADOR_RESPOSTA, avisos):
        if d is None:
            continue
        pessoa, opcao, quando = d.get('pessoa'), d.get('opcao'), d.get('quando', '')
        if not all(isinstance(x, str) for x in (pessoa, opcao, quando)):
            continue
        lidas.append(Resposta(pessoa=PESSOA_DA_CONTA.get(autor, pessoa), autor_login=autor, opcao=opcao,
                              comentario=como_texto(d.get('comentario')), quando=quando))
    return lidas


def ler_registros(comentarios: list[dict], avisos: list[str] | None = None) -> list[dict]:
    """Registros de decisão escritos pela equipe (R3), na ordem dos comentários; os malformados ficam de fora."""
    lidos = []
    for _, d in dados_da_equipe(comentarios, MARCADOR_DECISAO, avisos):
        if d is not None and isinstance(d.get('opcao'), str) and all(
                isinstance(d.get(campo, ''), str) for campo in ('quando', 'quem_registrou')):
            lidos.append(d)
    return lidos


def _canonico(pessoa: str, quem: tuple[str, ...]) -> str | None:
    """O nome listado em "Quem responde" que corresponde a `pessoa` (sem diferenciar caixa), ou None."""
    for q in quem:
        if q.strip().lower() == pessoa.strip().lower():
            return q
    return None


def estado(pedido: Pedido, respostas: list[Resposta], fechado: bool,
           registrado: bool) -> tuple[str, str | None, list[str]]:
    """(estado, opção escolhida ou None, avisos). Sempre calculado do pedido e das respostas atuais."""
    avisos: list[str] = []
    validas: list[Resposta] = []
    # só pessoas listadas contam (com o nome como está no pedido); vale a última resposta de cada uma
    listadas = [replace(r, pessoa=c) for r in respostas if (c := _canonico(r.pessoa, pedido.quem))]
    for r in ultimas_por_pessoa(listadas).values():
        letra = r.opcao.strip().upper()
        if letra in pedido.opcoes:
            validas.append(replace(r, opcao=letra))
        else:
            avisos.append(f'A resposta de {r.pessoa} ("{r.opcao}") foi ignorada: essa opção não existe no pedido.')
    escolhida: str | None = None
    if pedido.regra == 'qualquer um':
        if validas:
            escolhida = sorted(validas, key=lambda r: r.quando)[-1].opcao
            calculado = 'pronto para registrar'
        else:
            calculado = 'aguardando'
    else:
        if {r.pessoa for r in validas} != set(pedido.quem):
            calculado = 'aguardando'
        elif len({r.opcao for r in validas}) == 1:
            escolhida, calculado = validas[0].opcao, 'pronto para registrar'
        else:
            calculado = 'em conflito'
    if fechado and registrado:
        return 'decidido', escolhida, avisos
    return calculado, escolhida, avisos


def dependencias(corpo: str) -> list[int]:
    """Números das linhas `Depende de: #n, #m`, na ordem e sem repetição."""
    achados: list[int] = []
    for m in _DEPENDE.finditer(corpo or ''):
        for n in re.findall(r'#(\d+)', m.group(1)):
            if int(n) not in achados:
                achados.append(int(n))
    return achados


def formatar_registro(pedido: Pedido, opcao: str, respostas: list[Resposta],
                      quem_registrou: str, quando: str) -> str:
    dados = linha_json({
        'pedido': pedido.numero, 'opcao': opcao, 'quem_registrou': quem_registrou, 'quando': quando,
        'respostas': [{'pessoa': r.pessoa, 'autor_login': r.autor_login, 'opcao': r.opcao,
                       'comentario': r.comentario, 'quando': r.quando} for r in respostas]})
    linhas = [MARCADOR_DECISAO, dados, '',
              f'**Decisão registrada por {quem_registrou}**: opção {opcao}: {pedido.opcoes.get(opcao, "")}',
              '', f'Pergunta: {pedido.pergunta}', '', 'Respostas:']
    linhas += [f'- {r.pessoa}: opção {r.opcao}' + (f' ({r.comentario})' if r.comentario else '')
               for r in respostas]
    return '\n'.join(linhas)
