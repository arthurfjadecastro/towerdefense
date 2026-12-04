"""Carrega o gancho do briefing (.claude/hooks/briefing.py) como módulo, para os testes."""
import importlib.util
from pathlib import Path

CAMINHO = Path(__file__).resolve().parents[2] / '.claude' / 'hooks' / 'briefing.py'


def carregar():
    spec = importlib.util.spec_from_file_location('briefing_hook', CAMINHO)
    modulo = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(modulo)
    return modulo
