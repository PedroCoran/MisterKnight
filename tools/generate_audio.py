#!/usr/bin/env python3
"""Gera arquivos WAV de áudio (música + SFX) para o MisterKnight.

Versão leve: escreve os samples direto no arquivo sem acumular listas
enormes em memória. Round robin: cada tipo tem várias variantes (_01, _02...).
"""

import os
import math
import struct
import array

ROOT = "assets/audio"
MUSIC_DIR = os.path.join(ROOT, "music")
SFX_DIR = os.path.join(ROOT, "sfx")
os.makedirs(MUSIC_DIR, exist_ok=True)
os.makedirs(SFX_DIR, exist_ok=True)

SAMPLE_RATE = 44100


def write_wav(path, sample_iter, total_samples):
    """Escreve um WAV mono 16-bit a partir de um iterador de floats (-1..1)."""
    buf = array.array("h")
    for s in sample_iter:
        buf.append(int(max(-1, min(1, s)) * 32767))
    data = buf.tobytes()
    header = struct.pack(
        "<4sI4s4sIHHIIHH4sI",
        b"RIFF",
        36 + len(data),
        b"WAVE",
        b"fmt ",
        16,
        1,
        1,
        SAMPLE_RATE,
        SAMPLE_RATE * 2,
        2,
        16,
        b"data",
        len(data),
    )
    with open(path, "wb") as f:
        f.write(header + data)


def tone(duration_sec, freq, volume=0.3, wave="sine"):
    """Gera samples de um tom."""
    n = int(SAMPLE_RATE * duration_sec)
    attack = int(0.01 * SAMPLE_RATE)
    release = int(0.05 * SAMPLE_RATE)
    for i in range(n):
        t = i / SAMPLE_RATE
        if wave == "sine":
            v = math.sin(2 * math.pi * freq * t)
        elif wave == "square":
            v = 1.0 if math.sin(2 * math.pi * freq * t) >= 0 else -1.0
        elif wave == "saw":
            v = 2 * (t * freq - math.floor(t * freq + 0.5))
        elif wave == "noise":
            import random
            v = random.uniform(-1, 1)
        else:
            v = 0.0
        env = 1.0
        if i < attack:
            env = i / attack
        elif i > n - release:
            env = (n - i) / release
        yield v * volume * env


def chord(freqs, duration_sec, volume=0.15):
    """Gera samples de um acorde (mix de senos)."""
    n = int(SAMPLE_RATE * duration_sec)
    attack = int(0.01 * SAMPLE_RATE)
    release = int(0.05 * SAMPLE_RATE)
    for i in range(n):
        t = i / SAMPLE_RATE
        v = 0.0
        for f in freqs:
            v += math.sin(2 * math.pi * f * t)
        mx = len(freqs) or 1
        v = v / mx * volume
        env = 1.0
        if i < attack:
            env = i / attack
        elif i > n - release:
            env = (n - i) / release
        yield v * env


def music_menu():
    """Música do menu: acordes menores suaves, loopável (6 s)."""
    total = 6.0
    n = int(SAMPLE_RATE * total)
    sections = [
        (0.0, 2.0, [220, 261.6, 329.6]),   # A menor
        (2.0, 2.0, [196, 233.1, 293.7]),   # G
        (4.0, 2.0, [220, 261.6, 329.6]),
    ]
    # Pré-calcula os acordes
    for t0, dur, freqs in sections:
        start = int(t0 * SAMPLE_RATE)
        end = min(start + int(dur * SAMPLE_RATE), n)
        for i in range(start, end):
            t = (i - start) / SAMPLE_RATE
            v = sum(math.sin(2 * math.pi * f * t) for f in freqs) / len(freqs) * 0.10
            env = 1.0
            att = int(0.01 * SAMPLE_RATE)
            rel = int(0.05 * SAMPLE_RATE)
            if i - start < att:
                env = (i - start) / att
            elif i > end - rel:
                env = (end - i) / rel
            yield v * env
    # Arpegio sobreposto leve
    for t0 in [0.0, 1.0, 2.0, 3.0, 4.0, 5.0]:
        start = int(t0 * SAMPLE_RATE)
        end = min(start + int(1.0 * SAMPLE_RATE), n)
        freqs = [329.6, 392.0, 440.0, 523.3]
        step = max(1, (end - start) // len(freqs))
        for k, f in enumerate(freqs):
            s = start + k * step
            e = min(s + step, n)
            for i in range(s, e):
                tt = (i - s) / SAMPLE_RATE
                env = 1.0
                att = int(0.005 * SAMPLE_RATE)
                rel = int(0.08 * SAMPLE_RATE)
                if i - s < att:
                    env = (i - s) / att
                elif i > e - rel:
                    env = (e - i) / rel
                yield math.sin(2 * math.pi * f * tt) * env * 0.05
    # fade out final para loop suave
    fade = int(0.5 * SAMPLE_RATE)
    for i in range(n - fade, n):
        yield 0.0


def music_combat():
    """Música de combate: mais rápida, tensão (5 s)."""
    n = int(SAMPLE_RATE * 5.0)
    sections = [
        (0.0, 1.25, [130.8, 164.8, 196.0]),
        (1.25, 1.25, [116.5, 146.8, 174.6]),
        (2.5, 1.25, [130.8, 164.8, 196.0]),
        (3.75, 1.25, [146.8, 185.0, 220.0]),
    ]
    for t0, dur, freqs in sections:
        start = int(t0 * SAMPLE_RATE)
        end = min(start + int(dur * SAMPLE_RATE), n)
        for i in range(start, end):
            t = (i - start) / SAMPLE_RATE
            v = sum(math.sin(2 * math.pi * f * t) for f in freqs) / len(freqs) * 0.12
            yield v
    # Bombo
    for t0 in [0.0, 0.625, 1.25, 1.875, 2.5, 3.125, 3.75, 4.375]:
        start = int(t0 * SAMPLE_RATE)
        seg = list(tone(0.15, 60, 0.25, "sine"))
        for i in range(start, min(start + len(seg), n)):
            yield seg[i - start]
    # fade out
    fade = int(0.4 * SAMPLE_RATE)
    for i in range(n - fade, n):
        yield 0.0


write_wav(os.path.join(MUSIC_DIR, "menu_music.wav"), music_menu(), int(SAMPLE_RATE * 6.0))
write_wav(os.path.join(MUSIC_DIR, "combat_music.wav"), music_combat(), int(SAMPLE_RATE * 5.0))
print("Música gerada: menu_music.wav, combat_music.wav")

# ===========================================================================
# SFX do jogador (round robin)
# ===========================================================================
sfx_player = {
    "player_jump": [(440, 0.12, "sine"), (523, 0.12, "sine")],
    "player_dash": [(150, 0.18, "square"), (120, 0.18, "square")],
    "player_attack_swing": [(300, 0.15, "square"), (280, 0.15, "square")],
    "player_attack_hit": [(400, 0.12, "square"), (450, 0.12, "square")],
    "player_hurt": [(120, 0.3, "saw"), (100, 0.3, "saw")],
    "player_parry": [(800, 0.1, "sine"), (1000, 0.1, "sine")],
    "player_parry_perfect": [(1200, 0.12, "sine"), (1500, 0.12, "sine")],
    "player_death": [(80, 1.0, "saw"), (60, 1.0, "saw")],
}
for name, variants in sfx_player.items():
    for k, (f, dur, wave) in enumerate(variants, 1):
        write_wav(os.path.join(SFX_DIR, "%s_%02d.wav" % (name, k)), tone(dur, f, 0.35, wave=wave), int(SAMPLE_RATE * dur))
print("SFX player gerados:", len(sfx_player), "tipos")

# ===========================================================================
# SFX de inimigos (round robin)
# ===========================================================================
sfx_enemy = {
    "enemy_telegraph": [(220, 0.35, "sine"), (200, 0.35, "sine")],
    "enemy_strike": [(350, 0.1, "square"), (380, 0.1, "square")],
    "enemy_parried": [(900, 0.12, "sine"), (1100, 0.12, "sine")],
    "enemy_death": [(100, 0.6, "saw"), (80, 0.6, "saw")],
}
for name, variants in sfx_enemy.items():
    for k, (f, dur, wave) in enumerate(variants, 1):
        write_wav(os.path.join(SFX_DIR, "%s_%02d.wav" % (name, k)), tone(dur, f, 0.4, wave=wave), int(SAMPLE_RATE * dur))
print("SFX enemy gerados:", len(sfx_enemy), "tipos")

# ===========================================================================
# SFX de UI
# ===========================================================================
sfx_ui = {
    "ui_click": [(600, 0.05, "sine"), (700, 0.05, "sine")],
    "ui_confirm": [(800, 0.1, "sine"), (1000, 0.1, "sine")],
    "ui_back": [(300, 0.1, "sine")],
}
for name, variants in sfx_ui.items():
    for k, (f, dur, wave) in enumerate(variants, 1):
        write_wav(os.path.join(SFX_DIR, "%s_%02d.wav" % (name, k)), tone(dur, f, 0.25, wave=wave), int(SAMPLE_RATE * dur))
print("SFX UI gerados:", len(sfx_ui), "tipos")
print("ÁUDIO TOTAL gerado com sucesso.")
