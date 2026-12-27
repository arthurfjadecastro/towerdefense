#!/usr/bin/env python3
"""Gera as falas do jogo (pedido do John em 27/12/2026, #284): "Sim, senhor!" e o grito de guerra.

Uso: python3 arte/sons/gerar_vozes.py <pasta dos modelos> jogo/arte/sons
Precisa do numpy e do sherpa-onnx<2. Os modelos são as vozes do Piper em português do Brasil (cadu, jeff e faber),
baixadas de github.com/k2-fsa/sherpa-onnx/releases (tts-models, vits-piper-pt_BR-<voz>-medium) e abertas na pasta, com o
sherpa-onnx-whisper-base (asr-models), que transcreve cada tentativa: só fica o "Sim, senhor!" que se entende.
A voz sai um pouco diferente a cada vez: depois de gerar, ouça antes de trocar.
"""
import glob
import re
import sys
from pathlib import Path

import numpy as np
import sherpa_onnx as so

from gerar_sons import TAXA, faixa, gravar

acaso = np.random.default_rng(300)
MODELOS, PASTA = sys.argv[1], Path(sys.argv[2])


def abrir(voz):
    d = glob.glob(f"{MODELOS}/**/vits-piper-pt_BR-{voz}-medium", recursive=True)[0]
    vits = so.OfflineTtsVitsModelConfig(model=f"{d}/pt_BR-{voz}-medium.onnx", tokens=f"{d}/tokens.txt", data_dir=f"{d}/espeak-ng-data")
    return so.OfflineTts(so.OfflineTtsConfig(model=so.OfflineTtsModelConfig(vits=vits)))


VOZES = {voz: abrir(voz) for voz in ("cadu", "jeff", "faber")}


def abrir_o_ouvinte():
    d = glob.glob(f"{MODELOS}/**/sherpa-onnx-whisper-base", recursive=True)[0]
    return so.OfflineRecognizer.from_whisper(encoder=f"{d}/base-encoder.int8.onnx", decoder=f"{d}/base-decoder.int8.onnx",
                                             tokens=f"{d}/base-tokens.txt", language="pt", num_threads=4)


OUVINTE = abrir_o_ouvinte()


def transcrever(s):
    borda = np.zeros(TAXA // 2)
    ouvido = OUVINTE.create_stream()
    ouvido.accept_waveform(TAXA, np.concatenate([borda, s / np.abs(s).max() * 0.8, borda]).astype(np.float32))
    OUVINTE.decode_stream(ouvido)
    return " ".join(re.findall(r"\w+", ouvido.result.text.lower()))


def sim_senhor(voz, velocidade, altura, acabamento):
    """A primeira tentativa que, já com o acabamento, se transcreve como "sim senhor"."""
    for _ in range(40):
        s = acabamento(falar(voz, "Sim, senhor!", velocidade, altura))
        if transcrever(s) == "sim senhor":
            return s
    raise SystemExit(f"nenhuma tentativa clara com a voz {voz}")


def falar(voz, texto, velocidade, altura=1.0):
    """A fala sem os silêncios das pontas; `altura` acima de 1 deixa mais aguda (e mais curta)."""
    a = VOZES[voz].generate(texto, sid=0, speed=velocidade)
    s = np.array(a.samples)
    cheio = np.flatnonzero(np.abs(s) > 0.04 * np.abs(s).max())
    s = s[max(0, cheio[0] - 200):cheio[-1] + 600]
    s = np.interp(np.arange(0, len(s), a.sample_rate * altura / TAXA), np.arange(len(s)), s)
    return s / np.abs(s).max()


def encorpar(s, forca):
    """Tira o grave que o celular não toca, realça a fala e segura os picos, para soar alto e claro."""
    s = faixa(s, 140, 9000) + 0.6 * faixa(s, 1800, 6000)
    return np.tanh(s / np.abs(s).max() * forca)


def eco(s, segundos, quanto):
    r = acaso.standard_normal(int(segundos * TAXA)) * np.exp(-np.arange(int(segundos * TAXA)) / TAXA * 6 / segundos)
    r /= np.sqrt((r ** 2).sum())
    n = len(s) + len(r)
    return np.pad(s, (0, len(r))) + quanto * np.fft.irfft(np.fft.rfft(s, n) * np.fft.rfft(r, n), n)[:n]


def grito(vozes, forca):
    """Várias gargantas no mesmo "Iáááá", com o "rrrr" crescendo do meio para o fim."""
    partes = []
    for voz, altura in vozes:
        s = falar(voz, "Iáááááá!", 0.55, altura)
        t = np.arange(len(s)) / TAXA
        rasgo = np.clip((t / t[-1] - 0.35) * 2, 0, 0.75)
        s = s * (1 - rasgo * (0.5 + 0.5 * np.sin(2 * np.pi * (27 + acaso.uniform(-4, 4)) * t)))
        partes.append(np.pad(np.tanh(2.2 * s), (int(acaso.uniform(0, 0.09) * TAXA) if partes else 0, 0)))
    n = max(map(len, partes))
    return eco(encorpar(sum(np.pad(p, (0, n - len(p))) for p in partes), forca), 0.35, 0.3)


if __name__ == "__main__":
    for i, voz in enumerate(("cadu", "jeff", "faber"), 1):
        gravar(PASTA / f"sim_senhor_{i}.wav", sim_senhor(voz, 1.05, 1.02, lambda s: encorpar(s, 1.5)))
    gravar(PASTA / "sim_senhor_heroi.wav", sim_senhor("faber", 1.15, 0.88, lambda s: eco(encorpar(s, 1.5), 0.25, 0.12)))
    tropa = [(voz, a) for a in (1.2, 1.38, 1.55) for voz in ("cadu", "jeff", "faber")]
    gravar(PASTA / "grito_1.wav", grito(tropa, 2.2))
    gravar(PASTA / "grito_2.wav", grito([(v, a * 0.92) for v, a in reversed(tropa)], 2.2))
    gravar(PASTA / "grito_heroi.wav", grito([("faber", 1.12), ("faber", 1.16), ("cadu", 1.3)], 2.6))
