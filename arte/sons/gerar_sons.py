#!/usr/bin/env python3
"""Gera a música e os efeitos do jogo por programação (pedido do John em 26/12/2026, #284): nenhum arquivo veio de fora.

Uso: python3 arte/sons/gerar_sons.py jogo/arte/sons
Precisa do numpy e, para a música em ogg, do ffmpeg. A mesma semente dá sempre os mesmos arquivos.
"""
import subprocess
import sys
import wave
from pathlib import Path

import numpy as np

TAXA = 32000
acaso = np.random.default_rng(1184)


def tempo(segundos):
    return np.arange(int(TAXA * segundos)) / TAXA


def faixa(sinal, grave, agudo):
    """Só as frequências entre `grave` e `agudo` (Hz), com a borda suave."""
    espectro = np.fft.rfft(sinal)
    f = np.fft.rfftfreq(len(sinal), 1 / TAXA) + 1e-9
    ganho = 1 / (1 + (grave / f) ** 4) / (1 + (f / agudo) ** 4)
    return np.fft.irfft(espectro * ganho, len(sinal))


def chiado(t, grave, agudo):
    s = faixa(acaso.standard_normal(len(t)), grave, agudo)
    return s / np.abs(s).max()


def trompa(nota, segundos, brilho=1500):
    t = tempo(segundos)
    vibrato = 1 + 0.004 * np.sin(2 * np.pi * 5 * t) * np.clip(t * 3, 0, 1)
    s = np.zeros_like(t)
    for desvio in (0.996, 1.0, 1.005):
        fase = 2 * np.pi * np.cumsum(nota * desvio * vibrato) / TAXA
        for h in range(1, 13):
            s += np.sin(h * fase) / h
    s = faixa(s, nota * 0.7, brilho)
    return s * np.clip(t / 0.06, 0, 1) * np.clip((segundos - t) / 0.18, 0, 1)


def tambor(nota, segundos, forca=1.0):
    t = tempo(segundos)
    fase = 2 * np.pi * np.cumsum(nota * (1 + 1.2 * np.exp(-t * 28))) / TAXA
    return forca * (np.sin(fase) * np.exp(-t * 7) + 0.35 * chiado(t, 150, 1400) * np.exp(-t * 45))


def metal(base, segundos, queda):
    t = tempo(segundos)
    s = np.zeros_like(t)
    for razao, forca in ((1, 1), (1.47, 0.8), (2.09, 0.7), (2.56, 0.5), (3.39, 0.4), (4.08, 0.25)):
        s += forca * np.sin(2 * np.pi * base * razao * t + acaso.uniform(0, 6)) * np.exp(-t * queda * (0.6 + 0.4 * razao))
    return s / 3 + 0.7 * chiado(t, 1500, 7000) * np.exp(-t * 90)


def juntar(*partes):
    """Soma partes (começo em segundos, som)."""
    n = max(int(c * TAXA) + len(s) for c, s in partes)
    r = np.zeros(n)
    for c, s in partes:
        i = int(c * TAXA)
        r[i:i + len(s)] += s
    return r


def flecha(grave, agudo, segundos, corda):
    t = tempo(segundos)
    vento = chiado(t, grave, agudo) * np.sin(np.pi * np.clip(t / segundos, 0, 1)) ** 1.5
    estalo = np.sin(2 * np.pi * corda * t * (1 - 0.6 * t)) * np.exp(-t * 38)
    return 0.8 * vento + 0.7 * estalo


def queda_de_pedra():
    t = tempo(0.7)
    return tambor(58, 0.7, 1.2) + 0.7 * chiado(t, 90, 900) * np.exp(-t * 8) + 0.25 * chiado(t, 900, 4000) * np.exp(-t * 22)


SONS = {
    # Avisos.
    "onda": lambda: juntar((0, trompa(146.8, 0.55)), (0.45, trompa(220.0, 1.0))),
    "vida_perdida": lambda: juntar((0, tambor(70, 0.6)), (0, 0.5 * metal(330, 0.8, 5)), (0.2, 0.5 * metal(247, 0.9, 5))),
    "chefe": lambda: juntar((0, tambor(52, 0.6)), (0.38, tambor(52, 0.6)), (0.76, tambor(46, 0.9, 1.3)), (0.8, 0.6 * trompa(98.0, 1.5, 900)), (0.8, 0.4 * trompa(103.8, 1.5, 900))),
    "heroi_caiu": lambda: juntar((0, trompa(220.0, 0.42)), (0.36, trompa(174.6, 0.42)), (0.72, trompa(146.8, 1.0, 1000)), (0.72, 0.6 * tambor(55, 0.8))),
    # Combate.
    "golpe_1": lambda: metal(1180, 0.24, 16),
    "golpe_2": lambda: metal(980, 0.26, 15),
    "golpe_3": lambda: metal(1420, 0.22, 18),
    "golpe_cavalaria": lambda: juntar((0, 0.8 * tambor(95, 0.2)), (0.09, 0.9 * tambor(80, 0.24)), (0.1, 0.5 * metal(820, 0.26, 15))),
    "flecha": lambda: flecha(1200, 5000, 0.16, 420),
    "flecha_da_torre": lambda: flecha(600, 3200, 0.22, 210),
    "catapulta": lambda: juntar((0, 0.5 * chiado(tempo(0.16), 200, 1200) * np.exp(-tempo(0.16) * 18)), (0.08, tambor(120, 0.3)), (0.12, 0.5 * flecha(250, 1500, 0.4, 90))),
    "pedra": queda_de_pedra,
}


# A música da batalha: 24 compassos de 4 tempos a 96 por minuto (60 s), em ré frígio, que emendam o fim no começo.
BATIDA = 60 / 96
COMPASSOS = 24
# Semitons a partir do ré.
ACORDES = [(0, 7, 12, 15), (0, 7, 12, 15), (1, 8, 13, 17), (0, 7, 12, 15), (-2, 5, 10, 14), (1, 8, 13, 17), (3, 10, 15, 19), (0, 7, 12, 19)]
# (tempo dentro de 8 compassos, duração em tempos, semitom)
MELODIA = [(0, 3, 12), (3, 1, 13), (4, 2, 15), (6, 1, 13), (7, 1, 12), (8, 3, 13), (11, 1, 15), (12, 4, 12), (16, 2, 10), (18, 1, 12),
           (19, 1, 14), (20, 3, 13), (23, 1, 12), (24, 2, 15), (26, 1, 17), (27, 1, 15), (28, 1.5, 13), (29.5, 0.5, 10), (30, 2, 12)]


def nota(semitom, base=146.83):
    return base * 2 ** (semitom / 12)


def por(pista, tempo_em_batidas, som, forca):
    """Soma `som` na pista em volta: o que passa do fim cai no começo."""
    i = int(tempo_em_batidas * BATIDA * TAXA)
    np.add.at(pista, np.arange(i, i + len(som)) % len(pista), forca * som)


def lira(f):
    t = tempo(1.8)
    s = sum(np.sin(2 * np.pi * f * h * (1 + 0.0004 * h * h) * t) / h ** 1.2 * np.exp(-t * (1.8 + 1.1 * h)) for h in range(1, 9))
    return s * np.clip(t / 0.004, 0, 1) * np.clip((1.8 - t) / 0.1, 0, 1)


def flauta(f, segundos):
    t = tempo(segundos + 0.12)
    vibrato = 1 + 0.006 * np.sin(2 * np.pi * 5.2 * t) * np.clip((t - 0.25) * 3, 0, 1)
    fase = 2 * np.pi * np.cumsum(f * vibrato) / TAXA
    s = np.sin(fase) + 0.45 * np.sin(2 * fase) + 0.3 * np.sin(3 * fase) + 0.12 * np.sin(4 * fase)
    s += 0.12 * chiado(t, f, f * 5)
    return s * np.clip(t / 0.07, 0, 1) * np.clip((t[-1] - t) / 0.12, 0, 1)


def sala(pista):
    """Eco de sala, em volta, para o fim emendar no começo."""
    t = tempo(len(pista) / TAXA)[:len(pista)]
    resposta = acaso.standard_normal(len(t)) * np.exp(-t * 3.2)
    resposta /= np.sqrt((resposta ** 2).sum())
    return np.fft.irfft(np.fft.rfft(pista) * np.fft.rfft(resposta), len(pista))


def musica():
    n = int(COMPASSOS * 4 * BATIDA * TAXA)
    corda, sopro, pele, fundo = (np.zeros(n) for _ in range(4))
    grave, agudo = tambor(62, 0.7), 0.5 * tambor(170, 0.22)
    for c in range(COMPASSOS):
        acorde, parte = ACORDES[c % 8], c // 8
        for k, grau in enumerate((0, 1, 2, 1, 3, 2, 1, 2)):
            por(corda, c * 4 + k * 0.5, lira(nota(acorde[grau])), 0.9 if k % 4 == 0 else 0.6)
        f = nota(acorde[0]) / 2
        t = tempo(4 * BATIDA + 0.5)
        borda = np.clip(t / 0.5, 0, 1) * np.clip((t[-1] - t) / 0.5, 0, 1)
        por(fundo, c * 4, borda * sum(np.sin(2 * np.pi * f * h * d * t) / h ** 1.5 for h in range(1, 6) for d in (0.998, 1.003)), 0.5)
        for quando, forca in ((0, 1), (2.5, 0.7)) if parte < 2 else ((0, 1), (1.5, 0.6), (2.5, 0.9), (3.5, 0.5)):
            por(pele, c * 4 + quando, grave, forca)
        for quando in (1, 3) if parte < 2 else (1, 2, 3, 3.25, 3.75):
            por(pele, c * 4 + quando, agudo, 0.7)
    for parte in (1, 2):
        for quando, dura, grau in MELODIA:
            por(sopro, parte * 32 + quando, flauta(nota(grau), dura * BATIDA), 0.55)
            if parte == 2:
                por(sopro, parte * 32 + quando, flauta(nota(grau - 12), dura * BATIDA), 0.35)
    seco = 0.5 * corda + 0.42 * sopro + 0.75 * pele + 0.3 * fundo
    molhado = 0.4 * corda + 0.45 * sopro + 0.2 * pele
    lados = np.stack([seco + 0.5 * sala(molhado), seco + 0.5 * sala(molhado)])
    return np.tanh(lados / np.abs(lados).max() * 1.4)


def gravar_a_musica(caminho):
    s = musica()
    s = (s / np.abs(s).max() * 0.85 * 32767).astype("<i2").T.tobytes()
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "s16le", "-ar", str(TAXA), "-ac", "2", "-i", "-", "-map_metadata", "-1",
                    "-fflags", "+bitexact", "-flags:a", "+bitexact", "-c:a", "libvorbis", "-q:a", "2", str(caminho)], input=s, check=True)


def gravar(caminho, s):
    s = s / np.abs(s).max() * 0.89
    n = int(0.012 * TAXA)
    s[-n:] *= np.linspace(1, 0, n)
    with wave.open(str(caminho), "wb") as a:
        a.setnchannels(1)
        a.setsampwidth(2)
        a.setframerate(TAXA)
        a.writeframes((s * 32767).astype("<i2").tobytes())


if __name__ == "__main__":
    pasta = Path(sys.argv[1])
    pasta.mkdir(parents=True, exist_ok=True)
    for nome, fazer in SONS.items():
        gravar(pasta / f"{nome}.wav", fazer())
    gravar_a_musica(pasta / "musica_da_batalha.ogg")
