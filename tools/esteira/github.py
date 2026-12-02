"""Cliente GitHub só-REST sobre a CLI `gh` (GraphQL é bloqueado na nuvem)."""
import json
import re
import subprocess
from typing import Any, Callable


class GitHubIndisponivel(Exception):
    """GitHub fora do ar, sem login ou resposta inválida."""


def executar_gh(args: list[str], entrada: str | None = None) -> tuple[int, str]:
    try:
        r = subprocess.run(args, input=entrada, capture_output=True, text=True,
                           encoding='utf-8', timeout=60)
    except (OSError, subprocess.SubprocessError) as erro:
        return 127, str(erro)
    return r.returncode, (r.stdout if r.returncode == 0 else (r.stderr or r.stdout))


class GitHub:
    def __init__(self, repo: str,
                 executar: Callable[[list[str], str | None], tuple[int, str]] = executar_gh):
        self.repo = repo
        self._executar = executar

    def _chamar(self, metodo: str, caminho: str, dados: dict | None = None) -> Any:
        args = ['gh', 'api', '-X', metodo, caminho]
        entrada = None
        if dados is not None:
            args += ['--input', '-']
            entrada = json.dumps(dados)
        codigo, saida = self._executar(args, entrada)
        if codigo != 0:
            if metodo == 'GET' and 'HTTP 404' in saida:
                return None
            raise GitHubIndisponivel(saida.strip() or f'gh terminou com código {codigo}')
        if not saida.strip():
            return None
        try:
            return json.loads(saida)
        except ValueError as erro:
            raise GitHubIndisponivel(f'resposta inválida do GitHub: {erro}')

    def get(self, caminho: str) -> Any:
        return self._chamar('GET', caminho)

    def post(self, caminho: str, dados: dict) -> Any:
        return self._chamar('POST', caminho, dados)

    def put(self, caminho: str, dados: dict) -> Any:
        return self._chamar('PUT', caminho, dados)

    def patch(self, caminho: str, dados: dict) -> Any:
        return self._chamar('PATCH', caminho, dados)

    def delete(self, caminho: str) -> None:
        self._chamar('DELETE', caminho)


def repo_do_remoto(url: str) -> str | None:
    """Extrai `owner/repo` de URL https, ssh ou de proxy."""
    url = url.strip()
    if url.endswith('.git'):
        url = url[:-4]
    url = url.rstrip('/')
    if re.match(r'^[\w.-]+@[\w.-]+:', url):
        caminho = url.split(':', 1)[1]
    else:
        caminho = re.sub(r'^[a-z+]+://[^/]+', '', url)
    partes = [p for p in caminho.split('/') if p]
    if len(partes) < 2:
        return None
    return f'{partes[-2]}/{partes[-1]}'
