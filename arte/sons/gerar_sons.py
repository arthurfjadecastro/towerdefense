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
    """O baque e as lascas rolando. O corpo fica acima de 150 Hz, que é o que o alto-falante do celular toca."""
    t = tempo(1.1)
    baque = 0.35 * tambor(150, 1.1, 1.0) + 1.5 * chiado(t, 220, 1200) * np.exp(-t * 9) + 0.6 * chiado(t, 900, 5000) * np.exp(-t * 30)
    lascas = [(0.06 + 0.8 * acaso.random() ** 1.6, 0) for _ in range(26)]
    partes = [(0, baque)]
    for quando, _ in lascas:
        u = tempo(0.05)
        f = acaso.uniform(500, 2200)
        partes.append((quando, 0.45 * (1 - quando) * (np.sin(2 * np.pi * f * u) + chiado(u, f, f * 3)) * np.exp(-u * 110)))
    return juntar(*partes)


def disparo_da_catapulta():
    """A corda range, o braço bate na trave de madeira e a pedra sai cortando o ar."""
    r = tempo(0.2)
    rangido = np.sign(np.sin(2 * np.pi * np.cumsum(55 + 260 * r) / TAXA)) * chiado(r, 500, 2200) * (r / 0.2) ** 0.7
    m = tempo(0.3)
    madeira = sum(f_ * np.sin(2 * np.pi * f * m) * np.exp(-m * q) for f, f_, q in ((190, 1.0, 16), (310, 0.8, 22), (520, 0.6, 30), (930, 0.4, 45)))
    madeira += 0.8 * chiado(m, 400, 3500) * np.exp(-m * 60)
    v = tempo(0.55)
    vento = chiado(v, 350, 2200) * np.sin(np.pi * (v / 0.55) ** 0.6) ** 2
    return juntar((0, 0.45 * rangido), (0.18, madeira), (0.22, 0.6 * vento))


def toque_no_castelo():
    """Escolher o castelo: duas pancadas de aldrava na madeira e um brilho de bronze."""
    m = tempo(0.22)
    batida = sum(f_ * np.sin(2 * np.pi * f * m) * np.exp(-m * q) for f, f_, q in ((240, 1.0, 22), (410, 0.7, 30), (760, 0.4, 45)))
    return juntar((0, batida), (0.11, 1.1 * batida), (0.11, 0.35 * metal(520, 0.5, 6)))


def toque_na_torre():
    """Escolher a torre ou o lugar dela: uma pedra encaixando e uma nota curta para cima."""
    u = tempo(0.09)
    n = tempo(0.22)
    nota_curta = lambda f: (np.sin(2 * np.pi * f * n) + 0.3 * np.sin(4 * np.pi * f * n)) * np.exp(-n * 20) * np.clip(n / 0.003, 0, 1)
    return juntar((0, 0.8 * chiado(u, 500, 3000) * np.exp(-u * 70)), (0.02, 0.6 * nota_curta(587)), (0.09, 0.7 * nota_curta(880)))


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
    "catapulta": disparo_da_catapulta,
    "pedra": queda_de_pedra,
    # Toques.
    "castelo": toque_no_castelo,
    "torre": toque_na_torre,
}


# A música da batalha: 32 compassos de 4 tempos a 128 por minuto (60 s), em ré maior com a sétima abaixada (o modo das
# marchas alegres), que emendam o fim no começo. Trocada em 27/12/2026: o John achou a primeira, lenta e em tom menor, fúnebre.
BATIDA = 60 / 128
COMPASSOS = 32
# Fundamental em semitons a partir do ré, e se o acorde é maior. Tema (8 compassos) e ponte (8).
TEMA = [(0, 1), (0, 1), (-2, 1), (5, 1), (0, 1), (5, 1), (-2, 1), (0, 1)]
PONTE = [(5, 1), (0, 1), (5, 1), (0, 1), (-3, 0), (5, 1), (-2, 1), (7, 1)]
# (tempo, duração em tempos, semitom acima do ré), em 8 compassos.
CANTO_DO_TEMA = [(0, 1, 12), (1, 0.5, 12), (1.5, 0.5, 14), (2, 1, 16), (3, 1, 19), (4, 1.5, 21), (5.5, 0.5, 19), (6, 1, 16), (7, 1, 12),
                 (8, 1, 14), (9, 0.5, 14), (9.5, 0.5, 12), (10, 1, 10), (11, 1, 14), (12, 1.5, 17), (13.5, 0.5, 16), (14, 2, 14),
                 (16, 1, 12), (17, 0.5, 12), (17.5, 0.5, 14), (18, 1, 16), (19, 1, 19), (20, 1.5, 24), (21.5, 0.5, 21), (22, 1, 19), (23, 1, 17),
                 (24, 0.5, 14), (24.5, 0.5, 16), (25, 1, 17), (26, 1, 14), (27, 1, 10), (28, 1, 12), (29, 0.5, 12), (29.5, 0.5, 12), (30, 1.5, 12)]
CANTO_DA_PONTE = [(0, 1.5, 21), (1.5, 0.5, 21), (2, 1, 17), (3, 1, 21), (4, 1.5, 19), (5.5, 0.5, 19), (6, 1, 16), (7, 1, 12),
                  (8, 1.5, 21), (9.5, 0.5, 21), (10, 1, 17), (11, 1, 21), (12, 3, 19), (16, 1, 16), (17, 1, 12), (18, 1, 9), (19, 1, 12),
                  (20, 1, 17), (21, 1, 21), (22, 2, 24), (24, 0.5, 22), (24.5, 0.5, 21), (25, 1, 22), (26, 1, 17), (27, 1, 14),
                  (28, 1, 19), (29, 1, 14), (30, 0.5, 14), (30.5, 0.5, 16), (31, 0.5, 17), (31.5, 0.5, 11)]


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


def metais(f, segundos):
    """Um naipe de metais, com ataque firme e brilho que abre."""
    t = tempo(segundos + 0.1)
    s = sum(np.sin(2 * np.pi * f * d * h * t) / h ** 0.9 * np.clip(1.5 * np.exp(-t * h * 0.5), 0, 1) for h in range(1, 11) for d in (0.997, 1.003))
    return faixa(s, f * 0.7, 3500) / 2 * np.clip(t / 0.025, 0, 1) * np.clip((t[-1] - t) / 0.1, 0, 1)


def musica():
    n = int(round(COMPASSOS * 4 * BATIDA * TAXA))
    corda, sopro, metal_, pele, fundo = (np.zeros(n) for _ in range(5))
    bumbo, caixa = tambor(85, 0.35), 0.55 * tambor(230, 0.16)
    u = tempo(0.09)
    pandeiro = chiado(u, 5000, 12000) * np.exp(-u * 55)
    for c in range(COMPASSOS):
        parte = c // 8
        raiz, maior = (PONTE if parte == 2 else TEMA)[c % 8]
        acorde = (raiz, raiz + (4 if maior else 3), raiz + 7, raiz + 12)
        # A lira dança em colcheias; o baixo salta entre a fundamental e a quinta.
        for k, grau in enumerate((0, 2, 1, 2, 3, 2, 1, 2)):
            por(corda, c * 4 + k * 0.5, lira(nota(acorde[grau] + 12)), 0.8 if k % 2 == 0 else 0.55)
        for k, grau in ((0, 0), (1.5, 0), (2, 2), (3, 0), (3.5, 2)):
            por(fundo, c * 4 + k, lira(nota(acorde[grau])), 0.9)
        for k in (0, 1.5, 2) if parte == 0 else (0, 1.5, 2, 3.5):
            por(pele, c * 4 + k, bumbo, 1.0 if k in (0, 2) else 0.6)
        for k in (1, 3) if parte == 0 else (1, 2.75, 3):
            por(pele, c * 4 + k, caixa, 0.8)
        for k in range(8):
            por(pele, c * 4 + k * 0.5, pandeiro, 0.22 if k % 2 else 0.12)
        if c % 8 == 7:
            for k in range(8):
                por(pele, c * 4 + 2 + k * 0.25, caixa, 0.35 + 0.07 * k)
        if parte >= 1:
            for k, dura in ((0, 0.8), (1.5, 0.4), (2, 0.8)):
                for grau in acorde[:3]:
                    por(metal_, c * 4 + k, metais(nota(grau), dura * BATIDA), 0.22)
    for parte in range(4):
        for quando, dura, grau in CANTO_DA_PONTE if parte == 2 else CANTO_DO_TEMA:
            if parte < 3:
                por(sopro, parte * 32 + quando, flauta(nota(grau + 12), dura * BATIDA * 0.92), 0.5)
            if parte in (1, 3):
                por(metal_, parte * 32 + quando, metais(nota(grau), dura * BATIDA * 0.9), 0.5)
            if parte == 3:
                por(sopro, parte * 32 + quando, flauta(nota(grau + 12), dura * BATIDA * 0.92), 0.4)
    seco = 0.42 * corda + 0.45 * sopro + 0.42 * metal_ + 0.6 * pele + 0.45 * fundo
    molhado = 0.3 * corda + 0.35 * sopro + 0.3 * metal_ + 0.12 * pele
    lados = np.stack([seco + 0.32 * sala(molhado), seco + 0.32 * sala(molhado)])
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
