from typing import Any


class FakeGitHub:
    """Dublê de `GitHub`: respostas por (método, caminho); registra as chamadas."""

    def __init__(self, respostas: dict[tuple[str, str], Any] | None = None,
                 repo: str = 'arthurfjadecastro/towerdefense'):
        self.repo = repo
        self.respostas = respostas or {}
        self.chamadas: list[tuple[str, str, dict | None]] = []

    def _chamar(self, metodo: str, caminho: str, dados: dict | None = None) -> Any:
        self.chamadas.append((metodo, caminho, dados))
        resposta = self.respostas.get((metodo, caminho))
        if isinstance(resposta, Exception):
            raise resposta
        return resposta

    def get(self, caminho: str) -> Any:
        return self._chamar('GET', caminho)

    def get_varios(self, caminhos: list[str]) -> list[Any]:
        """Em série, na ordem; cada chamada registrada como no `get` (para na primeira exceção)."""
        return [self.get(c) for c in caminhos]

    def post(self, caminho: str, dados: dict) -> Any:
        return self._chamar('POST', caminho, dados)

    def put(self, caminho: str, dados: dict) -> Any:
        return self._chamar('PUT', caminho, dados)

    def patch(self, caminho: str, dados: dict) -> Any:
        return self._chamar('PATCH', caminho, dados)

    def delete(self, caminho: str) -> None:
        self._chamar('DELETE', caminho)
