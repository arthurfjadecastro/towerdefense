"""Lançador da esteira: `python tools/esteira.py <comando>`."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

if __name__ == '__main__':
    try:
        from esteira.cli import main
    except ModuleNotFoundError:
        print('A esteira ainda não tem comandos instalados.')
        raise SystemExit(0)
    raise SystemExit(main(sys.argv[1:]))
