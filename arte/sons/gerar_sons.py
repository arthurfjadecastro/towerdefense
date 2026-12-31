#!/usr/bin/env python3
"""Gera a música e os efeitos do jogo por programação (pedido do John em 26/12/2026, #284). De fora só vieram as
gravações de `gravacoes/` (as lâminas dos golpes e os seis sons que o John escolheu em 27/12/2026): CC0 (domínio público), do pacote npm `game-sound-effects` 0.2.6;
e as vozes das tropas, de `gravacoes/0ad/`: CC BY-SA 3.0, da Wildfire Games (ver a `LICENCA.md` de lá).

Uso: python3 arte/sons/gerar_sons.py jogo/arte/sons [nome ...]
Sem nomes, cria só o que falta; com nomes, refaz esses. Os do jogo o John aprovou de ouvido, e refeitos podem mudar.
Precisa do numpy e, para a música em ogg, do ffmpeg.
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


GRAVACOES = Path(__file__).parent / "gravacoes"


def gravacao(nome, velocidade=1.0):
    """Uma gravação de `gravacoes/`, sem o silêncio do começo; `velocidade` acima de 1 deixa mais aguda e curta."""
    cru = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", str(next(GRAVACOES.glob(f"{nome}.*"))), "-ac", "1", "-ar", str(TAXA), "-f", "f32le", "-"],
                         capture_output=True, check=True).stdout
    s = np.frombuffer(cru, "<f4").astype(float)
    s = s[max(0, np.flatnonzero(np.abs(s) > 0.06 * np.abs(s).max())[0] - 40):]
    s = np.interp(np.arange(0, len(s) - 1, velocidade), np.arange(len(s)), s)
    return s / np.abs(s).max()


def espadas(batida, raspao, aguda, velocidade, atraso):
    """Duas lâminas de verdade: o estalo do encontro e o raspão de uma na outra. Sem nada abaixo de 1500 Hz: é ali que
    soava a panela batendo de que o John reclamou em 27/12/2026."""
    estalo = gravacao(batida, aguda)
    lamina = gravacao(raspao, velocidade)
    s = juntar((0, 0.75 * faixa(estalo, 1800, 12000)), (atraso, faixa(lamina, 1500, 12000)), (0.004, 0.5 * faixa(gravacao(batida, aguda * 1.37), 2500, 12000)))
    t = np.arange(len(s)) / TAXA
    return np.tanh(1.6 * s / np.abs(s).max()) * np.exp(-np.clip(t - 0.16, 0, None) * 9)


def trecho(nome, de=0.0, ate=9.0, some=0.0):
    """O pedaço da gravação de `de` a `ate`, em segundos; os últimos `some` segundos vão sumindo."""
    s = gravacao(nome)[int(de * TAXA):int(ate * TAXA)].copy()
    n = int(some * TAXA)
    if n:
        s[-n:] *= np.linspace(1, 0, n) ** 2
    return s


def voz(nome, alvo=0.32):
    """Uma fala com o volume igual ao das outras: o ganho sobe, sem estourar, até a média da fala chegar ao `alvo`."""
    s = trecho(nome)
    for ganho in np.arange(0.1, 12, 0.1):
        r = np.tanh(ganho * s) / np.tanh(ganho)
        if np.sqrt((r ** 2).mean()) >= alvo:
            break
    return r


def coracao():
    """O coração batendo. A gravação é quase toda abaixo de 150 Hz, que o alto-falante do celular não toca: vão juntos os
    tons mais agudos da mesma batida."""
    s = trecho("heartbeat-1")
    cheio = np.tanh(7 * s)
    return 0.4 * s + 1.3 * faixa(cheio, 250, 1500)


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


def toque_na_torre():
    """Escolher uma torre: duas pancadas de aldrava na madeira e um brilho de bronze."""
    m = tempo(0.22)
    batida = sum(f_ * np.sin(2 * np.pi * f * m) * np.exp(-m * q) for f, f_, q in ((240, 1.0, 22), (410, 0.7, 30), (760, 0.4, 45)))
    return juntar((0, batida), (0.11, 1.1 * batida), (0.11, 0.35 * metal(520, 0.5, 6)))


SONS = {
    # Avisos.
    "onda": lambda: juntar((0, trompa(146.8, 0.55)), (0.45, trompa(220.0, 1.0))),
    "vida_perdida": coracao,
    "chefe": lambda: juntar((0, tambor(52, 0.6)), (0.38, tambor(52, 0.6)), (0.76, tambor(46, 0.9, 1.3)), (0.8, 0.6 * trompa(98.0, 1.5, 900)), (0.8, 0.4 * trompa(103.8, 1.5, 900))),
    "heroi_caiu": lambda: juntar((0, trompa(220.0, 0.42)), (0.36, trompa(174.6, 0.42)), (0.72, trompa(146.8, 1.0, 1000)), (0.72, 0.6 * tambor(55, 0.8))),
    # Combate.
    "golpe_1": lambda: espadas("impactMetal_light_000", "knifeSlice", 1.7, 1.0, 0.012),
    "golpe_2": lambda: espadas("impactMetal_light_002", "drawKnife1", 1.5, 0.95, 0.02),
    "golpe_3": lambda: espadas("impactMetal_light_003", "knifeSlice2", 1.9, 1.1, 0.008),
    "golpe_4": lambda: espadas("impactMetal_light_001", "drawKnife2", 2.0, 1.25, 0.015),
    "golpe_5": lambda: espadas("impactMetal_light_004", "knifeSlice", 2.2, 1.2, 0.025),
    # O casco do cavalo, grave e curto, e a espada por cima.
    "golpe_cavalaria": lambda: juntar((0, 0.5 * tambor(120, 0.16)), (0.09, 0.6 * tambor(105, 0.18)), (0.1, 0.9 * espadas("impactMetal_light_002", "knifeSlice2", 1.6, 1.0, 0.01))),
    # A gravação tem mais de um disparo: cada um é um som.
    "flecha_1": lambda: trecho("arrow-1", 0.5, 0.82, 0.12),
    "flecha_2": lambda: trecho("arrow-1", 1.07, 1.39, 0.12),
    "flecha_da_torre": lambda: flecha(600, 3200, 0.22, 210),
    # O braço da catapulta: uma porta de madeira.
    "catapulta": lambda: trecho("doorOpen_2", 0, 0.7, 0.3),
    "pedra_1": lambda: trecho("ground_slam-1"),
    "pedra_2": lambda: trecho("explosionCrunch_000"),
    # As vozes das tropas, do 0 A.D.: ao serem escolhidas, ao andar e ao atacar.
    "voz_sim": lambda: voz("0ad/grego_yes_1"),
    "voz_as_ordens": lambda: voz("0ad/persa_by_your_order_1"),
    "voz_estou_indo": lambda: voz("0ad/grego_Imcoming_1"),
    "voz_em_frente": lambda: voz("0ad/persa_forward_1"),
    "voz_atacar_grego": lambda: voz("0ad/grego_attack_10"),
    "voz_atacar_persa": lambda: voz("0ad/persa_attack_1"),
    # Toque no castelo, o sino, e nas torres, a aldrava.
    "castelo": lambda: trecho("impactBell_heavy_001"),
    "torre": toque_na_torre,
}


# A música da batalha, "tambores de guerra": 32 compassos de 4 tempos a 136 por minuto (56 s), em ré dórico, que emendam o
# fim no começo. Escolhida pelo John em 27/12/2026 entre duas opções; ele achou a primeira, lenta, fúnebre.
BATIDA = 60 / 136
COMPASSOS = 32
# A fundamental de cada compasso, em semitons a partir do ré, no tema e na ponte, e quais acordes são maiores.
TEMA = [0, 0, 3, 5, 0, 0, -2, 0]
PONTE = [8, 10, 12, 12, 8, 10, 7, 7]
MAIORES = (3, 5, -2, 8, 10, 7)
# (tempo no compasso, semitom acima da fundamental); o 15 vira 16 no acorde maior.
RIFF = [(0, 12), (0.5, 12), (0.75, 12), (1, 15), (1.5, 12), (2, 17), (2.5, 15), (3, 14)]
# (tempo em 8 compassos, duração em tempos, semitom acima do ré).
CANTO = [(0, 2, 24), (2, 1, 22), (3, 1, 21), (4, 3, 19), (7, 1, 21), (8, 2, 22), (10, 1, 21), (11, 1, 19), (12, 2, 21), (14, 2, 17),
         (16, 2, 24), (18, 1, 26), (19, 1, 27), (20, 3, 24), (23, 1, 22), (24, 2, 22), (26, 1, 21), (27, 1, 17), (28, 4, 19)]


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
    corda, sopro, naipe, pele, fundo = (np.zeros(n) for _ in range(5))
    bumbo, tom, caixa = tambor(80, 0.4, 1.1), 0.8 * tambor(140, 0.25), 0.55 * tambor(250, 0.14)
    u = tempo(0.07)
    pandeiro = chiado(u, 5000, 12000) * np.exp(-u * 60)
    for c in range(COMPASSOS):
        parte = c // 8
        ponte = parte == 2
        raiz = (PONTE if ponte else TEMA)[c % 8]
        maior = raiz in MAIORES
        desce = 12 if ponte else 0
        for k in range(8):
            por(fundo, c * 4 + k * 0.5, lira(nota(raiz)), 0.9 if k % 2 == 0 else 0.6)
            por(pele, c * 4 + k * 0.5, pandeiro, 0.2)
        for k in (0, 0.75, 1.5, 2, 3):
            por(pele, c * 4 + k, bumbo, 1 if k in (0, 2) else 0.7)
        for k in (1, 2.5, 3, 3.5):
            por(pele, c * 4 + k, tom, 0.8)
        if parte > 0:
            for k in (1, 3):
                por(pele, c * 4 + k, caixa, 0.9)
        if c % 8 == 7:
            for k in range(8):
                por(pele, c * 4 + 2 + k * 0.25, tom, 0.4 + 0.08 * k)
        for quando, grau in RIFF:
            por(corda, c * 4 + quando, lira(nota((16 if maior and grau == 15 else grau) + raiz - desce)), 0.8)
        for quando, dura in ((0, 0.7), (1.5, 0.4), (2.5, 0.9)):
            for grau in (raiz, raiz + (4 if maior else 3), raiz + 7):
                por(naipe, c * 4 + quando, metais(nota(grau - desce), dura * BATIDA), 0.3 if parte else 0.16)
    for parte in (1, 3):
        for quando, dura, grau in CANTO:
            por(naipe, parte * 32 + quando, metais(nota(grau - 12), dura * BATIDA * 0.95), 0.5)
            if parte == 3:
                por(sopro, parte * 32 + quando, flauta(nota(grau), dura * BATIDA * 0.95), 0.35)
    seco = 0.4 * corda + 0.4 * sopro + 0.5 * naipe + 0.62 * pele + 0.45 * fundo
    molhado = 0.25 * corda + 0.35 * sopro + 0.35 * naipe + 0.15 * pele
    mono = seco + 0.32 * sala(molhado)
    return np.tanh(np.stack([mono, mono]) / np.abs(mono).max() * 1.4)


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
    pedidos = sys.argv[2:]
    for nome, fazer in SONS.items():
        arquivo = pasta / f"{nome}.wav"
        if nome in pedidos or not (pedidos or arquivo.exists()):
            gravar(arquivo, fazer())
    da_musica = pasta / "musica_da_batalha.ogg"
    if "musica_da_batalha" in pedidos or not (pedidos or da_musica.exists()):
        gravar_a_musica(da_musica)
