"""Lançador da esteira: `python tools/esteira.py <comando>`."""
import os
import sys

# A biblioteca importa como `tools.esteira...`: a raiz do repositório precisa estar no caminho.
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

if __name__ == '__main__':
    from tools.esteira.cli import main
    raise SystemExit(main(sys.argv[1:]))
