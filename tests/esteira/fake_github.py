from collections.abc import Collection
from typing import Any

from tools.esteira.github import GitHubIndisponivel, GitHubLento


class FakeGitHub:
    """Dublê de `GitHub`: respostas por (método, caminho); registra as chamadas e os lotes."""

    def __init__(self, respostas: dict[tuple[str, str], Any] | None = None,
                 repo: str = 'arthurfjadecastro/towerdefense'):
        self.repo = repo
        self.respostas = respostas or {}
        self.chamadas: list[tuple[str, str, dict | None]] = []
        self.lotes: list[list[str]] = []  # os caminhos de cada `get_varios` com alguma chamada
        self.limites: dict[str, float | None] = {}  # caminho -> limite pedido na última chamada a ele

    def _chamar(self, metodo: str, caminho: str, dados: dict | None = None) -> Any:
        self.chamadas.append((metodo, caminho, dados))
        resposta = self.respostas.get((metodo, caminho))
        if isinstance(resposta, Exception):
            raise resposta
        return resposta

    def get(self, caminho: str, limite: float | None = None) -> Any:
        self.limites[caminho] = limite
        return self._chamar('GET', caminho)

    def get_varios(self, caminhos: list[str], limite: float | None = None,
                   opcionais: Collection[str] = ()) -> list[Any]:
        """Em série, na ordem; cada chamada registrada como no `get`. Na primeira exceção, para
        e a levanta com `parcial` ({índice: resposta}), como o cliente de verdade. A recusa de um
        caminho `opcionais` (erro que não é lentidão) vem no lugar da resposta, e o lote segue."""
        if caminhos:
            self.lotes.append(list(caminhos))
        respostas: list[Any] = []
        for c in caminhos:
            try:
                respostas.append(self.get(c, limite))
            except Exception as erro:
                if c in opcionais and isinstance(erro, GitHubIndisponivel) and not isinstance(erro, GitHubLento):
                    respostas.append(erro)
                    continue
                erro.parcial = dict(enumerate(respostas))
                raise
        return respostas

    def post(self, caminho: str, dados: dict) -> Any:
        return self._chamar('POST', caminho, dados)

    def put(self, caminho: str, dados: dict) -> Any:
        return self._chamar('PUT', caminho, dados)

    def patch(self, caminho: str, dados: dict) -> Any:
        return self._chamar('PATCH', caminho, dados)

    def delete(self, caminho: str) -> None:
        self._chamar('DELETE', caminho)
