#!/usr/bin/env python3
"""Gera todo o áudio do jogo por síntese (composição e efeitos originais).
Saída: <projeto>/assets/audio/*.wav  (mono, 16 bits, 22050 Hz)
Uso: python3 make_audio.py <pasta_do_projeto>
"""
import os
import sys
import wave

import numpy as np

SR = 22050
OUT = os.path.join(sys.argv[1], "assets", "audio")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(1225)


def mtof(m):
    return 440.0 * 2.0 ** ((m - 69) / 12.0)


def t_axis(dur):
    return np.arange(int(dur * SR)) / SR


def write(name, data, peak=0.8):
    data = np.nan_to_num(data)
    m = float(np.max(np.abs(data))) or 1.0
    data = data / m * peak
    pcm = (data * 32767).astype(np.int16)
    with wave.open(os.path.join(OUT, name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    print(f"{name:24s} {len(pcm) / SR:6.2f}s  {os.path.getsize(os.path.join(OUT, name)) / 1024:7.1f} KB")


def fade(x, a=0.004, r=0.01):
    n = len(x)
    na, nr = max(1, int(a * SR)), max(1, int(r * SR))
    env = np.ones(n)
    env[:na] = np.linspace(0, 1, na)
    env[-nr:] = np.minimum(env[-nr:], np.linspace(1, 0, nr))
    return x * env


def tone(f, dur, partials, tau, amp=1.0, attack=0.004):
    """Nota com parciais (ratio, amplitude) e decaimento exponencial."""
    t = t_axis(dur)
    y = np.zeros_like(t)
    for ratio, a in partials:
        y += a * np.sin(2 * np.pi * f * ratio * t) * np.exp(-t / (tau / (0.6 + 0.4 * ratio)))
    env = np.minimum(1.0, t / attack)
    return fade(y * env * amp, a=0.001, r=0.03)


CELESTA = [(1, 1.0), (2, 0.35), (3, 0.14), (4.01, 0.06)]
MUSICBOX = [(1, 1.0), (2.0, 0.28), (3.0, 0.22), (5.04, 0.12), (7.1, 0.05)]
BELL = [(1, 1.0), (2.76, 0.5), (5.4, 0.25), (8.93, 0.1)]


def place(buf, start, sig):
    i = int(start * SR)
    j = min(len(buf), i + len(sig))
    if i < len(buf):
        buf[i:j] += sig[: j - i]


def pad(f, dur, amp):
    t = t_axis(dur)
    y = (np.sin(2 * np.pi * f * t) + 0.4 * np.sin(2 * np.pi * f * 2 * t + 0.3) + 0.25 * np.sin(2 * np.pi * f * 0.5 * t)) / 1.65
    env = np.minimum(1, t / 0.6) * np.minimum(1, (dur - t) / 0.9)
    return y * np.clip(env, 0, 1) * amp


def reverb(x, tail=1.6, mix=0.3, decay=3.2):
    n = int(tail * SR)
    t = np.arange(n) / SR
    ir = rng.standard_normal(n) * np.exp(-t * decay)
    # suaviza (filtro simples) para um som menos "chiado"
    k = np.ones(6) / 6
    ir = np.convolve(ir, k, mode="same")
    ir[0] = 1.0
    size = len(x) + n
    nfft = 1 << (size - 1).bit_length()
    y = np.fft.irfft(np.fft.rfft(x, nfft) * np.fft.rfft(ir, nfft), nfft)[:size]
    wet = y / (np.max(np.abs(y)) or 1) * (np.max(np.abs(x)) or 1)
    out = np.zeros(size)
    out[: len(x)] += x * (1 - mix * 0.5)
    out += wet * mix
    return out


def loopify(x, length):
    """Dobra a cauda sobre o começo para o loop ficar sem emenda."""
    out = x[:length].copy()
    tail = x[length:]
    out[: len(tail)] += tail
    return out


# ------------------------------------------------------------ música principal
def make_theme():
    bpm = 76
    beat = 60.0 / bpm
    bars = 16
    length = int(bars * 4 * beat * SR)
    buf = np.zeros(length + int(2.5 * SR))
    # acordes (raiz, terça, quinta) em D maior: D, Bm, G, A
    chords = [
        (50, [54, 57], 38), (47, [50, 54], 35), (43, [47, 50], 31), (45, [49, 52], 33),
    ]
    for bar in range(bars):
        root, others, bass = chords[bar % 4]
        t0 = bar * 4 * beat
        for k, m in enumerate([root] + others):
            place(buf, t0, pad(mtof(m + 12), 4 * beat + 0.5, 0.10))
        place(buf, t0, tone(mtof(bass + 12), 3.2 * beat, [(1, 1), (2, 0.2)], 1.4, 0.28))
        # arpejo suave de apoio
        for q, m in enumerate([root + 12, others[0] + 12, others[1] + 12, others[0] + 24]):
            place(buf, t0 + (q * 1.0 + 0.5) * beat, tone(mtof(m), 1.6, CELESTA, 0.9, 0.07))

    # melodia (começo em beats, nota MIDI, duração em beats) - 8 compassos
    N = {"D4": 62, "B4": 71, "C#5": 73, "D5": 74, "E5": 76, "F#5": 78, "G5": 79, "A5": 81, "B5": 83}
    melody = [
        (0, "F#5", 1.5), (1.5, "E5", .5), (2, "D5", 1), (3, "F#5", 1),
        (4, "B5", 1.5), (5.5, "A5", .5), (6, "F#5", 2),
        (8, "G5", 1.5), (9.5, "F#5", .5), (10, "E5", 1), (11, "G5", 1),
        (12, "A5", 2), (14, "E5", 1), (15, "C#5", 1),
        (16, "D5", 1), (17, "F#5", 1), (18, "A5", 1.5), (19.5, "G5", .5),
        (20, "F#5", 1), (21, "D5", 1), (22, "B4", 2),
        (24, "E5", 1), (25, "G5", 1), (26, "B5", 1.5), (27.5, "A5", .5),
        (28, "A5", 3),
    ]
    for rep in range(2):
        for start, name, dur in melody:
            m = N[name] + (12 if (rep == 1 and start < 16) else 0)
            amp = 0.30 if rep == 0 else 0.22
            place(buf, (rep * 32 + start) * beat, tone(mtof(m), dur * beat + 1.4, CELESTA, 1.0, amp))
            if rep == 1 and start >= 16:
                place(buf, (rep * 32 + start) * beat, tone(mtof(m - 12), dur * beat + 1.0, BELL, 0.9, 0.06))
    # guizos suaves (ruído filtrado curtinho) no contratempo
    for bar in range(bars):
        for b in (1, 3):
            t = t_axis(0.12)
            sh = rng.standard_normal(len(t)) * np.exp(-t / 0.03)
            sh = np.diff(sh, prepend=0) * 0.5
            place(buf, (bar * 4 + b) * beat, sh * 0.05)

    buf = reverb(buf, tail=2.0, mix=0.35)
    buf = loopify(buf, length)
    write("music_theme.wav", buf, 0.7)


# ---------------------------------------------------------- caixinha de música
def make_musicbox():
    bpm = 100
    beat = 60.0 / bpm
    notes = {"C5": 72, "D5": 74, "E5": 76, "F5": 77, "G5": 79, "A5": 81, "B5": 83, "C6": 84, "D6": 86}
    bars = [
        ["E5", "G5", "C6"], ["B5", "G5", "E5"], ["D5", "F5", "A5"], ["G5", None, None],
        ["E5", "G5", "C6"], ["D6", "C6", "G5"], ["A5", "F5", "D5"], ["C5", None, None],
    ]
    basses = [48, 43, 41, 43, 48, 43, 41, 48]
    length = int(len(bars) * 3 * beat * SR)
    buf = np.zeros(length + int(2.5 * SR))
    for b, bar in enumerate(bars):
        t0 = b * 3 * beat
        place(buf, t0, tone(mtof(basses[b]), 2.0, MUSICBOX, 1.0, 0.35))
        for k in (1, 2):
            place(buf, t0 + k * beat, tone(mtof(basses[b] + 12 + (4 if k == 1 else 7)), 1.0, MUSICBOX, 0.6, 0.12))
        for i, nm in enumerate(bar):
            if nm:
                dur = 3.2 if (i == 0 and bar[1] is None) else 1.8
                place(buf, t0 + i * beat, tone(mtof(notes[nm]), dur, MUSICBOX, 0.9, 0.4))
    buf = reverb(buf, tail=2.0, mix=0.3)
    buf = loopify(buf, length)
    write("music_musicbox.wav", buf, 0.7)


# ------------------------------------------------------------------- vento
def make_wind():
    dur = 14.0
    n = int(dur * SR)
    noise = rng.standard_normal(n)
    spec = np.fft.rfft(noise)
    freqs = np.fft.rfftfreq(n, 1 / SR)
    shape = 1.0 / (1.0 + (freqs / 380.0) ** 2) * (freqs > 40)
    y = np.fft.irfft(spec * shape, n)
    t = np.arange(n) / SR
    gust = 0.55 + 0.25 * np.sin(2 * np.pi * t / 7.0 + 1.0) + 0.2 * np.sin(2 * np.pi * t / 3.3)
    y = y * gust
    # emenda do loop com crossfade de 2 s
    xf = int(2.0 * SR)
    head, tail = y[:xf].copy(), y[-xf:].copy()
    w = np.linspace(0, 1, xf)
    mix = head * w + tail * (1 - w)
    y = np.concatenate([mix, y[xf:-xf]])
    write("ambient_wind.wav", y, 0.5)


# ------------------------------------------------------------------ efeitos
def noise_burst(dur, tau, lp=None):
    t = t_axis(dur)
    x = rng.standard_normal(len(t)) * np.exp(-t / tau)
    if lp:
        k = max(1, int(SR / lp))
        x = np.convolve(x, np.ones(k) / k, mode="same")
    return x


def make_sfx():
    # passo na neve
    x = noise_burst(0.12, 0.035, lp=3500)
    for _ in range(6):
        i = int(rng.integers(0, int(0.08 * SR)))
        x[i:i + 20] += rng.standard_normal(min(20, len(x) - i)) * 0.8
    write("sfx_step.wav", fade(x), 0.55)

    # golpe no ar
    t = t_axis(0.22)
    x = rng.standard_normal(len(t))
    x = np.diff(x, prepend=0)
    x *= np.sin(np.pi * np.clip(t / 0.22, 0, 1)) ** 2 * np.linspace(0.4, 1.0, len(t))
    write("sfx_swing.wav", fade(x), 0.6)

    # impacto
    t = t_axis(0.2)
    f = 150 * np.exp(-t * 9) + 45
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.07) + 0.6 * noise_burst(0.2, 0.02, lp=4000)
    write("sfx_hit.wav", fade(x), 0.8)

    # dano na Vanessa
    t = t_axis(0.3)
    f = 420 * np.exp(-t * 3.2) + 110
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.12) * (1 + 0.3 * np.sin(2 * np.pi * 28 * t))
    write("sfx_hurt.wav", fade(x), 0.7)

    # coleta
    buf = np.zeros(int(0.9 * SR))
    for i, m in enumerate([84, 88, 91, 96]):
        place(buf, i * 0.07, tone(mtof(m), 0.6, BELL, 0.35, 0.5))
    write("sfx_pickup.wav", buf, 0.6)

    # subir de nível
    buf = np.zeros(int(1.6 * SR))
    for i, m in enumerate([72, 76, 79, 84, 88, 91, 96]):
        place(buf, i * 0.09, tone(mtof(m), 1.0, BELL, 0.6, 0.45))
    write("sfx_levelup.wav", buf, 0.7)

    # magia (habilidade)
    t = t_axis(0.8)
    f = 380 + 1500 * (t / 0.8) ** 1.5
    x = np.sin(2 * np.pi * np.cumsum(f + 25 * np.sin(2 * np.pi * 14 * t)) / SR) * np.sin(np.pi * np.clip(t / 0.8, 0, 1)) ** 0.7
    buf = np.zeros(len(t) + int(0.3 * SR))
    buf[: len(x)] += x * 0.5
    place(buf, 0.35, tone(mtof(91), 0.6, BELL, 0.5, 0.35))
    write("sfx_magic.wav", buf, 0.7)

    # cura
    buf = np.zeros(int(1.0 * SR))
    place(buf, 0.0, tone(mtof(88), 0.9, CELESTA, 0.6, 0.5))
    place(buf, 0.18, tone(mtof(93), 0.8, CELESTA, 0.6, 0.45))
    write("sfx_heal.wav", buf, 0.6)

    # tique de diálogo
    t = t_axis(0.04)
    write("sfx_blip.wav", fade(np.sin(2 * np.pi * 760 * t) * np.exp(-t / 0.02)), 0.35)

    # clique de interface
    t = t_axis(0.05)
    write("sfx_click.wav", fade(np.sin(2 * np.pi * 520 * t) * np.exp(-t / 0.015)), 0.4)

    # inimigo desfazendo
    t = t_axis(0.5)
    x = noise_burst(0.5, 0.14, lp=2200) + 0.7 * np.sin(2 * np.pi * np.cumsum(260 * np.exp(-t * 4) + 60) / SR) * np.exp(-t / 0.2)
    write("sfx_enemy_die.wav", fade(x), 0.75)

    # projétil mágico da Days
    t = t_axis(0.2)
    f = 1300 - 600 * (t / 0.2)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.08)
    write("sfx_bolt.wav", fade(x), 0.4)

    # pancada do chefe
    t = t_axis(0.7)
    f = 90 * np.exp(-t * 4) + 32
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.25) + 0.8 * noise_burst(0.7, 0.08, lp=900)
    write("sfx_slam.wav", fade(x), 0.9)

    # segredo encontrado
    buf = np.zeros(int(1.8 * SR))
    for i, m in enumerate([79, 83, 86, 91]):
        place(buf, i * 0.16, tone(mtof(m), 1.4, CELESTA, 0.9, 0.4))
    write("sfx_secret.wav", buf, 0.6)

    # abrir presente / baú
    buf = np.zeros(int(0.8 * SR))
    place(buf, 0.0, noise_burst(0.12, 0.03, lp=2500) * 0.4)
    for i, m in enumerate([76, 83, 88]):
        place(buf, 0.06 + i * 0.07, tone(mtof(m), 0.6, BELL, 0.35, 0.4))
    write("sfx_gift.wav", buf, 0.6)

    # beber chocolate quente
    t = t_axis(0.5)
    x = np.zeros_like(t)
    for k in range(3):
        f0 = 300 + 80 * k
        seg = np.sin(2 * np.pi * np.cumsum(f0 + 250 * (t % 0.16) / 0.16) / SR) * (np.sin(np.pi * ((t % 0.16) / 0.16)) ** 2)
        x += seg * (t > k * 0.16) * (t < (k + 1) * 0.16)
    write("sfx_drink.wav", fade(x), 0.45)


# ---------------------------------------------------- futuro (casamento e família)
def make_futuro():
    """Valsa lenta e calorosa em Fá maior, 3/4. Original."""
    bpm = 66
    beat = 60.0 / bpm
    bars = 16
    length = int(bars * 3 * beat * SR)
    buf = np.zeros(length + int(2.5 * SR))
    chords = [(53, [57, 60]), (50, [53, 57]), (46, [50, 53]), (48, [52, 55])]
    for bar in range(bars):
        root, others = chords[bar % 4]
        t0 = bar * 3 * beat
        place(buf, t0, tone(mtof(root - 12), 2.6 * beat, [(1, 1), (2, 0.25)], 1.6, 0.26))
        for k in (1, 2):
            for m in others:
                place(buf, t0 + k * beat, tone(mtof(m), 1.4, CELESTA, 0.9, 0.06))
        place(buf, t0, pad(mtof(root + 12), 3 * beat + 0.6, 0.07))
    N = {"C5": 72, "D5": 74, "E5": 76, "F5": 77, "G5": 79, "A5": 81, "Bb5": 82, "C6": 84}
    melody = [
        (0, "A5", 2), (2, "G5", 1), (3, "F5", 2), (5, "A5", 1),
        (6, "C6", 2), (8, "Bb5", 1), (9, "A5", 3),
        (12, "G5", 2), (14, "A5", 1), (15, "Bb5", 2), (17, "G5", 1),
        (18, "F5", 3), (21, "E5", 1), (22, "F5", 2),
        (24, "C6", 2), (26, "A5", 1), (27, "F5", 2), (29, "A5", 1),
        (30, "G5", 3), (33, "E5", 1), (34, "G5", 2),
        (36, "F5", 3), (39, "A5", 3), (42, "F5", 6),
    ]
    for rep in range(1):
        for start, name, dur in melody:
            place(buf, start * beat, tone(mtof(N[name]), dur * beat + 1.2, CELESTA, 1.0, 0.30))
    buf = reverb(buf, tail=2.2, mix=0.36)
    buf = loopify(buf, length)
    write("music_futuro.wav", buf, 0.7)


# ------------------------------------------------------------------ carta
def make_carta():
    """Bem delicada: caixinha de música devagar sobre um colchão suave, em Dó maior. Original."""
    bpm = 54
    beat = 60.0 / bpm
    bars = 12
    length = int(bars * 4 * beat * SR)
    buf = np.zeros(length + int(3.0 * SR))
    chords = [(48, [52, 55]), (45, [48, 52]), (41, [45, 48]), (43, [47, 50])]
    for bar in range(bars):
        root, others = chords[bar % 4]
        t0 = bar * 4 * beat
        place(buf, t0, pad(mtof(root + 12), 4 * beat + 0.8, 0.09))
        place(buf, t0, tone(mtof(root - 12), 3.0 * beat, [(1, 1), (2, 0.2)], 1.8, 0.2))
        for q, m in enumerate([root + 12, others[0] + 12, others[1] + 12, others[0] + 24]):
            place(buf, t0 + q * beat, tone(mtof(m), 2.2, MUSICBOX, 1.0, 0.10))
    N = {"E5": 76, "G5": 79, "A5": 81, "C6": 84, "D6": 86, "B5": 83}
    melody = [
        (0, "E5", 2), (2, "G5", 2), (4, "A5", 3), (7, "G5", 1),
        (8, "E5", 2), (10, "C6", 2), (12, "B5", 3), (15, "G5", 1),
        (16, "A5", 2), (18, "C6", 2), (20, "D6", 3), (23, "C6", 1),
        (24, "G5", 2), (26, "E5", 2), (28, "G5", 6),
        (32, "E5", 2), (34, "G5", 2), (36, "C6", 4), (40, "B5", 2),
        (42, "A5", 2), (44, "G5", 4),
    ]
    for start, name, dur in melody:
        place(buf, start * beat, tone(mtof(N[name]), dur * beat + 1.4, MUSICBOX, 1.0, 0.36))
    buf = reverb(buf, tail=2.6, mix=0.4)
    buf = loopify(buf, length)
    write("music_carta.wav", buf, 0.65)


# ------------------------------------------------------------------ final
def make_final():
    """Brilhante e calma para a tela final: sinos e celesta em Sol maior. Original."""
    bpm = 60
    beat = 60.0 / bpm
    bars = 12
    length = int(bars * 4 * beat * SR)
    buf = np.zeros(length + int(3.0 * SR))
    chords = [(55, [59, 62]), (52, [55, 59]), (48, [52, 55]), (50, [54, 57])]
    for bar in range(bars):
        root, others = chords[bar % 4]
        t0 = bar * 4 * beat
        for m in [root] + others:
            place(buf, t0, pad(mtof(m + 12), 4 * beat + 0.8, 0.09))
        place(buf, t0, tone(mtof(root - 12), 3.4 * beat, [(1, 1), (2, 0.3)], 1.8, 0.24))
        for q, m in enumerate([root + 12, others[0] + 12, others[1] + 12, others[0] + 24, others[1] + 12, others[0] + 12]):
            place(buf, t0 + q * (4 * beat / 6.0), tone(mtof(m), 1.8, CELESTA, 0.9, 0.07))
    N = {"B4": 71, "D5": 74, "E5": 76, "G5": 79, "A5": 81, "B5": 83, "D6": 86}
    melody = [
        (0, "D5", 2), (2, "G5", 2), (4, "B5", 3), (7, "A5", 1),
        (8, "G5", 2), (10, "E5", 2), (12, "D5", 4),
        (16, "E5", 2), (18, "G5", 2), (20, "A5", 3), (23, "B5", 1),
        (24, "D6", 4), (28, "B5", 2), (30, "A5", 2),
        (32, "G5", 3), (35, "B5", 1), (36, "D6", 3), (39, "B5", 1),
        (40, "A5", 2), (42, "G5", 6),
    ]
    for start, name, dur in melody:
        place(buf, start * beat, tone(mtof(N[name]), dur * beat + 1.6, BELL, 1.0, 0.26))
        place(buf, start * beat, tone(mtof(N[name]), dur * beat + 1.2, CELESTA, 1.0, 0.16))
    buf = reverb(buf, tail=2.8, mix=0.42)
    buf = loopify(buf, length)
    write("music_final.wav", buf, 0.7)


if __name__ == "__main__":
    make_theme()
    make_musicbox()
    make_futuro()
    make_carta()
    make_final()
    make_wind()
    make_sfx()
