#!/usr/bin/env python3
"""Makes sounds and tunes from plain math. Needs numpy and ffmpeg.

    python3 tools/sounds/make_sounds.py NAME ...

The sounds and tunes in the game now come from ElevenLabs (see finish_takes.py and
finish_tunes.py), and naming one here puts the old computer-made version back. Short sounds
go to assets/sounds as WAV, long loops and tunes as OGG. The same numbers come out every time.
"""
import subprocess
import sys
import wave
from pathlib import Path

import numpy as np

RATE = 44100
OUT = Path(__file__).resolve().parents[2] / "assets" / "sounds"
VERSIONS = 4


# --- Building blocks ---------------------------------------------------------------------

def seconds(length):
    return np.arange(int(length * RATE)) / RATE


def noise(rng, length):
    return rng.standard_normal(int(length * RATE))


def band(signal, low, high, soft=0.35):
    """Keeps the pitches between low and high, with gentle edges."""
    spectrum = np.fft.rfft(signal)
    pitch = np.maximum(np.fft.rfftfreq(len(signal), 1 / RATE), 1.0)
    keep = 1 / (1 + (low / pitch) ** (2 / soft)) / (1 + (pitch / high) ** (2 / soft))
    return np.fft.irfft(spectrum * keep, len(signal))


def swell(length, attack, decay):
    t = seconds(length)
    return np.minimum(t / attack, 1.0) * np.exp(-np.maximum(t - attack, 0.0) / decay)


def add(target, sound, at, gain=1.0):
    start = int(at * RATE)
    end = min(start + len(sound), len(target))
    if end > start >= 0:
        target[start:end] += sound[: end - start] * gain


def slow_wave(rng, length, per_second):
    """A smooth, random rise and fall between 0 and 1 that joins up end to end."""
    count = max(int(length * per_second), 3)
    points = rng.random(count)
    points = np.append(points, points[0])
    x = np.linspace(0, count, int(length * RATE), endpoint=False)
    i = x.astype(int)
    f = (1 - np.cos(np.pi * (x - i))) / 2
    return points[i] * (1 - f) + points[i + 1] * f


def crumbs(rng, length, count, low, high, first=0.0, tightness=2.0):
    """Many tiny clicks, thick at first and then sparse, like soil settling."""
    out = np.zeros(int(length * RATE))
    for _ in range(count):
        size = rng.uniform(0.004, 0.018)
        grain = band(noise(rng, 0.05), low, high) * swell(0.05, 0.001, size)
        add(out, grain, first + (length - first - 0.05) * rng.random() ** tightness, rng.uniform(0.2, 1.0))
    return out


def thump(length, pitch, drop, decay):
    t = seconds(length)
    phase = 2 * np.pi * (pitch * t + drop * 0.03 * (1 - np.exp(-t / 0.03)))
    return np.sin(phase) * swell(length, 0.003, decay)


def ring(length, partials, decay):
    """A struck thing: (pitch, loudness, share of the decay) for each partial."""
    t = seconds(length)
    out = np.zeros(len(t))
    for pitch, loud, share in partials:
        out += loud * np.sin(2 * np.pi * pitch * t) * np.exp(-t / (decay * share))
    return out * np.minimum(t / 0.002, 1.0)


# --- Tools and garden actions ------------------------------------------------------------

def dig(rng):
    out = band(noise(rng, 0.75), 250, 2600) * swell(0.75, 0.03, 0.07) * 0.8
    add(out, thump(0.3, 82 * rng.uniform(0.9, 1.1), 90, 0.06), 0.015, 0.9)
    return out + crumbs(rng, 0.75, 34, 700, 5200, 0.12) * 0.55


def till(rng):
    drag = band(noise(rng, 0.8), 500, 3600) * np.sin(np.pi * np.minimum(seconds(0.8) / 0.42, 1.0)) ** 1.5
    drag *= 0.55 + 0.45 * slow_wave(rng, 0.8, 45)
    return drag * 0.8 + crumbs(rng, 0.8, 40, 900, 5000, 0.2, 1.5) * 0.6


def plant(rng):
    out = np.zeros(int(0.8 * RATE))
    add(out, ring(0.05, [(2400 * rng.uniform(0.9, 1.1), 1, 1)], 0.008), 0.0, 0.25)
    for at in (0.2, 0.42):
        add(out, thump(0.2, 105 * rng.uniform(0.9, 1.1), 60, 0.04), at, 0.7)
        add(out, band(noise(rng, 0.2), 300, 2000) * swell(0.2, 0.01, 0.035), at, 0.5)
    return out + crumbs(rng, 0.8, 12, 900, 4500, 0.45) * 0.3


def water(rng):
    t = seconds(1.0)
    shape = np.minimum(t / 0.12, 1.0) * np.clip((1.0 - t) / 0.45, 0, 1)
    out = band(noise(rng, 1.0), 1400, 7500) * 0.22
    for _ in range(90):
        pitch = rng.uniform(900, 3400)
        length = rng.uniform(0.02, 0.05)
        s = seconds(length)
        add(out, np.sin(2 * np.pi * (pitch * s + pitch * 5 * s * s)) * np.sin(np.pi * s / length) ** 2, rng.uniform(0, 0.93), rng.uniform(0.05, 0.35))
    return out * shape


def snip(rng):
    out = np.zeros(int(0.5 * RATE))
    pitch = rng.uniform(0.94, 1.06)
    for at, loud in ((0.0, 0.5), (0.085, 1.0)):
        add(out, band(noise(rng, 0.09), 2200, 9000) * swell(0.09, 0.001, 0.012), at, 0.7 * loud)
        add(out, ring(0.12, [(3100 * pitch, 0.5, 1), (4650 * pitch, 0.3, 0.7)], 0.018), at, 0.35 * loud)
    add(out, band(noise(rng, 0.3), 1500, 6000) * swell(0.3, 0.06, 0.06), 0.16, 0.22)
    return out


def brush(rng):
    """Soft bristles over petals, three light dabs."""
    out = np.zeros(int(0.9 * RATE))
    for at in (0.1, 0.36, 0.62):
        out_dab = band(noise(rng, 0.24), 1300 * rng.uniform(0.9, 1.1), 5200) * np.sin(np.pi * seconds(0.24) / 0.24) ** 2
        add(out, out_dab * (0.7 + 0.3 * slow_wave(rng, 0.24, 30)), at + rng.uniform(-0.02, 0.02), rng.uniform(0.7, 1.0))
    return out


def rustle(rng, length=0.55):
    out = band(noise(rng, length), 1300, 7000) * (slow_wave(rng, length, 28) ** 2)
    return out * np.sin(np.pi * seconds(length) / length) ** 0.8


def pick(rng):
    out = np.zeros(int(0.7 * RATE))
    add(out, rustle(rng), 0.06, 0.5)
    add(out, band(noise(rng, 0.05), 900, 5000) * swell(0.05, 0.001, 0.008), 0.05, 1.0)
    add(out, thump(0.12, 240 * rng.uniform(0.9, 1.1), 200, 0.018), 0.05, 0.6)
    return out


def pull(rng):
    out = np.zeros(int(1.0 * RATE))
    creep = band(noise(rng, 0.42), 200, 1700) * (seconds(0.42) / 0.42) ** 2 * (0.5 + 0.5 * slow_wave(rng, 0.42, 40))
    add(out, creep, 0.0, 0.8)
    add(out, thump(0.2, 170 * rng.uniform(0.9, 1.1), -260, 0.04), 0.41, 1.0)
    return out + crumbs(rng, 1.0, 30, 700, 5000, 0.45) * 0.5


def basket(rng):
    out = np.zeros(int(0.5 * RATE))
    add(out, thump(0.2, 180 * rng.uniform(0.9, 1.1), 80, 0.03), 0.0, 0.9)
    for _ in range(6):
        add(out, ring(0.06, [(rng.uniform(500, 1300), 1, 1)], 0.012), rng.uniform(0.02, 0.25), rng.uniform(0.1, 0.3))
    return out


def knock(rng):
    pitch = rng.uniform(0.92, 1.08)
    out = ring(0.45, [(215 * pitch, 1, 1), (508 * pitch, 0.45, 0.5), (930 * pitch, 0.2, 0.3)], 0.07)
    return out + band(noise(rng, 0.45), 200, 1800) * swell(0.45, 0.001, 0.02) * 0.5


def chop(rng):
    pitch = rng.uniform(0.92, 1.08)
    out = np.zeros(int(0.4 * RATE))
    add(out, band(noise(rng, 0.1), 700, 4200) * swell(0.1, 0.001, 0.014), 0.0, 0.8)
    add(out, ring(0.35, [(165 * pitch, 1, 1), (392 * pitch, 0.5, 0.5), (760 * pitch, 0.2, 0.3)], 0.05), 0.002, 0.9)
    return out + crumbs(rng, 0.4, 5, 900, 3200, 0.05, 0.25) * 0.4


def crack(rng):
    pitch = rng.uniform(0.93, 1.07)
    out = np.zeros(int(0.45 * RATE))
    add(out, ring(0.3, [(1480 * pitch, 0.5, 0.5), (2310 * pitch, 0.35, 0.3), (640 * pitch, 0.6, 0.6)], 0.035), 0.0, 0.7)
    add(out, band(noise(rng, 0.12), 900, 5200) * swell(0.12, 0.001, 0.016), 0.0, 0.8)
    return out + crumbs(rng, 0.45, 9, 700, 2800, 0.06, 0.35) * 0.6


# --- Footsteps ---------------------------------------------------------------------------

def step(rng, low, high, heel, crunch):
    out = np.zeros(int(0.32 * RATE))
    for at, loud in ((0.0, 1.0), (0.075, 0.6)):
        add(out, band(noise(rng, 0.2), low, high) * swell(0.2, 0.008, 0.03), at, loud * 0.8)
        add(out, thump(0.12, heel * rng.uniform(0.9, 1.1), 40, 0.025), at, loud * 0.5)
    if crunch:
        out += crumbs(rng, 0.32, crunch, low * 1.5, high * 1.4, 0.0, 1.3) * 0.7
    return out


def step_grass(rng):
    return step(rng, 500, 3800, 75, 0)


def step_stone(rng):
    return step(rng, 900, 3200, 190, 3)


def step_wood(rng):
    return step(rng, 200, 1400, 135, 0) + ring(0.32, [(230 * rng.uniform(0.9, 1.1), 0.5, 1)], 0.05)


def step_snow(rng):
    return step(rng, 350, 2600, 60, 26)


def step_sand(rng):
    return step(rng, 700, 5200, 55, 14)


# --- Paper, wood and coins ---------------------------------------------------------------

def page(rng):
    length = 0.42
    t = seconds(length)
    return band(noise(rng, length), 1100, 7500) * np.sin(np.pi * t / length) ** 1.4 * (0.35 + 0.65 * slow_wave(rng, length, 30))


def tap(rng):
    pitch = rng.uniform(0.96, 1.04)
    return ring(0.14, [(620 * pitch, 1, 1), (1540 * pitch, 0.3, 0.5)], 0.02)


def dull(rng):
    return ring(0.22, [(165 * rng.uniform(0.97, 1.03), 1, 1), (330, 0.2, 0.5)], 0.035)


def coins(rng):
    out = np.zeros(int(0.7 * RATE))
    for i in range(4):
        pitch = rng.uniform(2300, 3300)
        add(out, ring(0.4, [(pitch, 1, 1), (pitch * 1.52, 0.5, 0.8), (pitch * 2.31, 0.3, 0.5)], 0.06), 0.02 + i * rng.uniform(0.05, 0.075), rng.uniform(0.35, 0.8))
    return out


def clink(rng):
    """Two or three small clay bells that touch in the wind."""
    out = np.zeros(int(1.3 * RATE))
    notes = rng.permutation([1046, 1318, 1568, 1976])[: rng.integers(2, 4)]
    for i, pitch in enumerate(notes):
        add(out, ring(1.0, [(pitch, 1, 1), (pitch * 2.76, 0.28, 0.4), (pitch * 4.1, 0.1, 0.2)], 0.17), 0.01 + i * rng.uniform(0.09, 0.2), rng.uniform(0.4, 0.9))
    return room(out, rng, 0.12, 0.5)


def rattle(rng):
    """A handful of dry shells that knock against each other."""
    out = np.zeros(int(1.1 * RATE))
    at = 0.01
    for i in range(int(rng.integers(5, 9))):
        pitch = rng.uniform(1500, 2900)
        add(out, ring(0.12, [(pitch, 1, 1), (pitch * 1.83, 0.45, 0.6), (pitch * 3.1, 0.2, 0.4)], 0.014), at, rng.uniform(0.3, 0.9))
        add(out, band(noise(rng, 0.03), 2500, 7000) * swell(0.03, 0.001, 0.006), at, 0.25)
        at += rng.uniform(0.03, 0.16)
    return room(out, rng, 0.1, 0.4)


def tock(rng):
    """Hollow bamboo that comes down on a stone."""
    out = np.zeros(int(0.9 * RATE))
    pitch = 330 * rng.uniform(0.98, 1.02)
    add(out, ring(0.5, [(pitch, 1, 1), (pitch * 2.42, 0.5, 0.55), (pitch * 4.3, 0.16, 0.3)], 0.055), 0.01)
    add(out, band(noise(rng, 0.05), 700, 2600) * swell(0.05, 0.001, 0.008), 0.01, 0.35)
    add(out, ring(0.3, [(pitch * 1.01, 1, 1), (pitch * 2.42, 0.4, 0.5)], 0.04), 0.15, 0.18)
    return room(out, rng, 0.25, 0.7)


def drip(rng):
    """One drop, a long way down a well, and its echo."""
    out = np.zeros(int(2.4 * RATE))
    pitch = rng.uniform(520, 760)
    s = seconds(0.11)
    drop = np.sin(2 * np.pi * (pitch * s + pitch * 4.2 * s * s)) * np.exp(-s / 0.03) * np.minimum(s / 0.003, 1.0)
    for i in range(6):
        add(out, band(drop, 200, 3200 * 0.72 ** i), 0.02 + i * 0.21, 0.52 ** i)
    return room(out, rng, 0.45, 1.2)


def door(rng):
    out = np.zeros(int(1.5 * RATE))
    t = seconds(0.9)
    pitch = 150 * rng.uniform(0.92, 1.05) + 55 * np.sin(np.pi * t / 0.9)
    creak = np.sign(np.sin(2 * np.pi * np.cumsum(pitch) / RATE)) * (0.5 + 0.5 * slow_wave(rng, 0.9, 22))
    add(out, band(creak, 350, 1500) * np.sin(np.pi * t / 0.9), 0.0, 0.22)
    add(out, knock(rng), 0.95, 0.9)
    add(out, thump(0.4, 70, 30, 0.09), 0.95, 0.7)
    return out


# --- Living things -----------------------------------------------------------------------

def whistle(points, length, wobble=0.0, wobble_rate=30):
    """A pitch that slides through the points, as a bird would sing it."""
    t = seconds(length)
    pitch = np.interp(t / length, np.linspace(0, 1, len(points)), points)
    pitch = pitch * (1 + wobble * np.sin(2 * np.pi * wobble_rate * t))
    phase = 2 * np.pi * np.cumsum(pitch) / RATE
    return (np.sin(phase) + 0.12 * np.sin(2 * phase)) * np.sin(np.pi * np.clip(t / length, 0, 1)) ** 0.7


def far(sound, rng, amount=0.3, tail=0.5):
    return room(np.append(sound, np.zeros(int(tail * RATE))), rng, amount, tail)


def robin(rng):
    out = np.zeros(int(1.7 * RATE))
    at = 0.0
    while at < 1.35:
        length = rng.uniform(0.07, 0.2)
        high = rng.uniform(2900, 5200)
        add(out, whistle([high, high * rng.uniform(0.7, 1.25), high * rng.uniform(0.8, 1.1)], length, rng.choice([0, 0, 0.03])), at, rng.uniform(0.4, 1.0))
        at += length + rng.uniform(0.02, 0.12)
    return far(out, rng)


def songbird(rng):
    out = np.zeros(int(1.3 * RATE))
    high = rng.uniform(3400, 4600)
    for i in range(rng.integers(3, 6)):
        add(out, whistle([high, high * 0.78], 0.11), 0.02 + i * 0.19, 0.9)
        add(out, whistle([high * 0.8, high * 0.86], 0.07), 0.13 + i * 0.19, 0.5)
    return far(out, rng, 0.4)


def dove(rng):
    out = np.zeros(int(2.4 * RATE))
    low = rng.uniform(430, 480)
    for at, length, up in ((0.0, 0.28, 1.0), (0.36, 0.62, 1.12), (1.06, 0.4, 1.0), (1.55, 0.26, 0.98), (1.88, 0.36, 0.95)):
        add(out, whistle([low * up * 0.95, low * up, low * up * 0.93], length, 0.012, 22), at, 0.8)
    return far(out, rng, 0.45, 0.7)


def owl(rng):
    out = np.zeros(int(3.0 * RATE))
    low = rng.uniform(330, 380)
    add(out, whistle([low, low * 1.05, low * 0.92], 0.55), 0.0, 0.8)
    add(out, whistle([low * 0.96, low], 0.16), 1.35, 0.5)
    add(out, whistle([low, low * 1.04, low * 0.88], 1.0, 0.03, 9), 1.62, 0.9)
    return far(out, rng, 0.6, 1.2)


def gull(rng):
    out = np.zeros(int(1.9 * RATE))
    high = rng.uniform(1050, 1250)
    for i in range(rng.integers(2, 5)):
        t = seconds(0.3)
        pitch = np.interp(t / 0.3, [0, 0.25, 1], [high * 0.8, high * 1.25, high * 0.85])
        phase = 2 * np.pi * np.cumsum(pitch) / RATE
        call = sum(np.sin(k * phase) / k ** 1.3 for k in range(1, 6)) * np.sin(np.pi * t / 0.3) ** 0.6
        add(out, call, i * 0.4, 0.5)
    return far(band(out, 700, 5000), rng, 0.6, 1.0)


def bee(rng):
    length = 3.2
    t = seconds(length)
    pitch = 205 * (1 + 0.05 * slow_wave(rng, length, 3)) * np.interp(t / length, [0, 0.5, 1], [1.05, 1.0, 0.93])
    phase = 2 * np.pi * np.cumsum(pitch) / RATE
    buzz = sum(np.sin(k * phase) / k for k in range(1, 9))
    return band(buzz, 150, 1600) * np.sin(np.pi * t / length) ** 2 * (0.75 + 0.25 * np.sin(2 * np.pi * 21 * t))


def frog(rng):
    out = np.zeros(int(0.9 * RATE))
    for i in range(2):
        t = seconds(0.28)
        pulses = np.maximum(np.sin(2 * np.pi * 34 * t), 0) ** 3
        add(out, np.sin(2 * np.pi * rng.uniform(500, 620) * t) * pulses * np.sin(np.pi * t / 0.28), i * 0.4, 0.8)
    return far(out, rng, 0.3)


def meow(rng):
    """A small, round question: up from a murmur, open in the middle and closed again."""
    length = rng.uniform(0.42, 0.62)
    t = seconds(length)
    x = t / length
    pitch = rng.uniform(430, 500) * np.interp(x, [0, 0.35, 0.7, 1], [0.86, 1.18, 1.1, 0.88])
    phase = 2 * np.pi * np.cumsum(pitch * (1 + 0.008 * np.sin(2 * np.pi * 6 * t))) / RATE
    mouth = np.interp(x, [0, 0.3, 0.65, 1], [500, 1250, 1100, 480])
    out = np.zeros(len(t))
    for k in range(1, 9):
        out += (np.exp(-((k * pitch - mouth) / 420) ** 2) + 0.12 / k) * np.sin(k * phase)
    out += 0.02 * band(noise(rng, length)[: len(t)], 900, 3500)
    return far(out * np.sin(np.pi * x) ** 0.7, rng, 0.12, 0.25)


def purr(rng):
    """Breath in, breath out, with the soft flutter of a cat close by."""
    length = 3.0
    t = seconds(length)
    beat = 25 * (1 + 0.04 * slow_wave(rng, length, 3))
    flutter = np.maximum(np.sin(2 * np.pi * np.cumsum(beat) / RATE), 0) ** 2
    breath = 0.35 + 0.65 * np.abs(np.sin(2 * np.pi * t / 2.0 + 0.3)) ** 0.7
    body = band(noise(rng, length), 60, 420) + 0.35 * band(noise(rng, length), 420, 1100)
    return body * flutter * breath * np.sin(np.pi * t / length) ** 0.5


def chirr(rng):
    """A turtle's small round hum with a creak in it, as if a very old door were pleased."""
    length = rng.uniform(0.34, 0.46)
    t = seconds(length)
    x = t / length
    pitch = rng.uniform(205, 235) * np.interp(x, [0, 0.4, 1], [0.92, 1.12, 0.96])
    phase = 2 * np.pi * np.cumsum(pitch) / RATE
    creak = 0.55 + 0.45 * np.maximum(np.sin(2 * np.pi * np.cumsum(np.interp(x, [0, 1], [27, 19])) / RATE), 0) ** 1.5
    out = np.sin(phase) + 0.42 * np.sin(2 * phase) + 0.16 * np.sin(3 * phase)
    out += 0.03 * band(noise(rng, length)[: len(t)], 300, 1400)
    return far(out * creak * np.sin(np.pi * x) ** 0.8, rng, 0.12, 0.2)


def huff(rng):
    """A puff of breath as a turtle pulls in, and the small knock of her shell closing."""
    out = np.zeros(int(0.6 * RATE))
    breath = band(noise(rng, 0.30), 280, 1500)
    add(out, breath * swell(0.30, 0.05, 0.10)[: len(breath)], 0.0, 0.8)
    add(out, thump(0.16, rng.uniform(300, 350), 0.12, 0.028), 0.27, 0.5)
    return far(out, rng, 0.10, 0.2)


def munch(rng):
    """Three unhurried bites out of a crisp leaf."""
    out = np.zeros(int(1.35 * RATE))
    for i in range(3):
        bite = crumbs(rng, 0.17, 26, 700, 2600)
        add(out, bite, 0.03 + i * rng.uniform(0.36, 0.42), rng.uniform(0.7, 1.0))
        add(out, thump(0.09, 170, 0.2, 0.02), 0.05 + i * 0.39, 0.22)
    return out


def chatter(rng):
    """A red squirrel's soft greeting: a quick run of small round chirps."""
    out = np.zeros(int(0.9 * RATE))
    at = 0.01
    count = int(rng.integers(5, 8))
    for i in range(count):
        length = rng.uniform(0.045, 0.06)
        t = seconds(length)
        x = t / length
        pitch = rng.uniform(1250, 1400) * (1 - 0.05 * i / count) * np.interp(x, [0, 0.3, 1], [0.86, 1.14, 0.78])
        phase = 2 * np.pi * np.cumsum(pitch) / RATE
        chirp = np.sin(phase) + 0.22 * np.sin(2 * phase) + 0.05 * band(noise(rng, length)[: len(t)], 1500, 4200)
        add(out, chirp * np.sin(np.pi * x) ** 1.2, at, 0.6 + 0.4 * np.sin(np.pi * (i + 0.7) / count))
        at += rng.uniform(0.082, 0.105)
    return far(out, rng, 0.12, 0.2)


def nibble(rng):
    """Small teeth going round a pinecone."""
    out = np.zeros(int(1.3 * RATE))
    at = 0.01
    while at < 1.1:
        for _ in range(int(rng.integers(3, 6))):
            add(out, crumbs(rng, 0.045, 60, 1300, 3800), at, rng.uniform(0.6, 1.0))
            at += rng.uniform(0.055, 0.075)
        at += rng.uniform(0.10, 0.18)
    return out[: int(1.3 * RATE)]


def scratch(rng):
    """Little paws digging in loose earth."""
    out = np.zeros(int(1.2 * RATE))
    for i in range(8):
        at = 0.01 + i * 0.13 + rng.uniform(0, 0.02)
        add(out, band(noise(rng, 0.09), 350, 1900) * swell(0.09, 0.015, 0.06)[: int(0.09 * RATE)], at, rng.uniform(0.6, 1.0))
        add(out, thump(0.06, 140, 0.2, 0.015), at, 0.2)
    return out


def quack(rng, count=None, soft=1.0):
    """A mallard hen, two or three round quacks that get quieter."""
    count = count or int(rng.integers(2, 4))
    out = np.zeros(int((0.24 * count + 0.15) * RATE))
    for i in range(count):
        length = rng.uniform(0.15, 0.19) * (1 - 0.1 * i)
        t = seconds(length)
        x = t / length
        pitch = rng.uniform(205, 235) * np.interp(x, [0, 0.25, 1], [0.9, 1.1, 0.82])
        phase = 2 * np.pi * np.cumsum(pitch) / RATE
        mouth = np.interp(x, [0, 0.3, 1], [700, 1250, 760])
        call = np.zeros(len(t))
        for k in range(1, 15):
            call += (np.exp(-((k * pitch - mouth) / 380) ** 2) + 0.35 * np.exp(-((k * pitch - 2300) / 500) ** 2) + 0.10 / k) * np.sin(k * phase)
        call *= 1 + 0.18 * np.sin(2 * np.pi * 58 * t)
        add(out, call * np.sin(np.pi * x) ** 0.6, 0.01 + 0.225 * i, soft * (1 - 0.24 * i))
    return far(out, rng, 0.12, 0.2)


def mutter(rng):
    """The low chuckle of a duck that has found something nice."""
    out = np.zeros(int(1.1 * RATE))
    at = 0.01
    while at < 0.9:
        length = rng.uniform(0.05, 0.075)
        t = seconds(length)
        pitch = rng.uniform(165, 200)
        call = sum((np.exp(-((k * pitch - 620) / 260) ** 2) + 0.12 / k) * np.sin(2 * np.pi * k * pitch * t) for k in range(1, 9))
        add(out, call * np.sin(np.pi * t / length), at, rng.uniform(0.5, 1.0))
        at += rng.uniform(0.09, 0.13)
    return far(out, rng, 0.1, 0.15)


def flap(rng):
    """Short wings beating a few times."""
    out = np.zeros(int(1.2 * RATE))
    for i in range(6):
        beat = band(noise(rng, 0.13), 180, 1500)
        add(out, beat * swell(0.13, 0.03, 0.04)[: len(beat)], 0.01 + i * 0.16 + rng.uniform(0, 0.012), 1 - 0.09 * i)
    return out


def kettle(rng):
    """It simmers, and then two soft notes climb out of the steam."""
    out = band(noise(rng, 2.6), 1800, 6000) * np.minimum(seconds(2.6) / 1.1, 1) * np.exp(-np.maximum(seconds(2.6) - 1.9, 0) / 0.2) * 0.16
    base = rng.uniform(1020, 1120)
    add(out, whistle([base * 0.8, base, base * 1.02, base * 0.97], 1.7, 0.008, 9), 0.55, 0.55)
    add(out, whistle([base * 1.19, base * 1.25, base * 1.22], 1.2, 0.01, 11), 0.95, 0.3)
    return out


def voice(rng):
    """A wordless gnome murmur of a few soft syllables."""
    vowels = [(420, 1000, 2300), (330, 850, 2250), (560, 1150, 2400), (380, 1750, 2500)]
    out = np.zeros(int(1.25 * RATE))
    at = 0.02
    base = 205
    for i in range(rng.integers(2, 5)):
        length = rng.uniform(0.13, 0.26)
        t = seconds(length)
        pitch = base * rng.uniform(0.88, 1.2) * np.interp(t / length, [0, 0.4, 1], [0.95, 1.06, 0.92])
        phase = 2 * np.pi * np.cumsum(pitch * (1 + 0.012 * np.sin(2 * np.pi * 5.5 * t))) / RATE
        glow = vowels[rng.integers(len(vowels))]
        syllable = np.zeros(len(t))
        for k in range(1, 16):
            here = k * base
            loud = sum(g * np.exp(-((here - f) / w) ** 2) for f, w, g in zip(glow, (130, 170, 260), (1.0, 0.45, 0.16)))
            syllable += (loud + 0.05 / k) * np.sin(k * phase)
        add(out, syllable * np.sin(np.pi * t / length) ** 0.6, at, 0.8)
        at += length + rng.uniform(0.02, 0.07)
    return out


# --- Weather and places, as loops ---------------------------------------------------------

def loop(make, length, rng):
    """Runs a little long and folds the end over the start, so the seam cannot be heard."""
    fold = 1.5
    sound = make(length + fold, rng)
    extra = int(fold * RATE)
    fade = np.sqrt(np.linspace(0, 1, extra))
    body = sound[:-extra].copy()
    body[:extra] = body[:extra] * fade + sound[-extra:] * fade[::-1]
    return body


def breeze(length, rng):
    soft = band(noise(rng, length), 120, 700) * (0.4 + 0.6 * slow_wave(rng, length, 0.35))
    leaves = band(noise(rng, length), 1800, 6500) * slow_wave(rng, length, 0.5) ** 2
    return soft + leaves * 0.28


def wind(length, rng):
    gust = slow_wave(rng, length, 0.45)
    low = band(noise(rng, length), 90, 520) * (0.35 + 0.65 * gust)
    leaves = band(noise(rng, length), 1200, 6000) * gust ** 2 * (0.6 + 0.4 * slow_wave(rng, length, 9))
    return low + leaves * 0.45


def rain(length, rng):
    out = band(noise(rng, length), 900, 8500) * (0.32 + 0.06 * slow_wave(rng, length, 1))
    drops = [band(noise(rng, 0.03), 500, 4500) * swell(0.03, 0.001, d) for d in (0.003, 0.005, 0.008)]
    for _ in range(int(length * 85)):
        add(out, drops[rng.integers(3)], rng.uniform(0, length), rng.uniform(0.3, 1.6))
    for _ in range(int(length * 1.3)):
        add(out, thump(0.12, rng.uniform(300, 520), -120, 0.025), rng.uniform(0, length), rng.uniform(0.1, 0.3))
    return out


def hail(length, rng):
    out = band(noise(rng, length), 1500, 8000) * 0.06
    taps = [ring(0.05, [(p, 1, 1), (p * 2.3, 0.3, 0.5)], 0.006) for p in (700, 980, 1300, 1700)]
    for _ in range(int(length * 34)):
        add(out, taps[rng.integers(4)], rng.uniform(0, length), rng.uniform(0.1, 0.6))
    return out


def crickets(length, rng):
    out = np.zeros(int(length * RATE))
    for pitch, every, loud in ((4150, 0.62, 0.5), (4520, 0.81, 0.35), (3900, 1.07, 0.25)):
        t = seconds(0.2)
        chirp = np.sin(2 * np.pi * pitch * t) * np.maximum(np.sin(2 * np.pi * 26 * t), 0) ** 1.5 * np.sin(np.pi * t / 0.2)
        at = rng.uniform(0, every)
        while at < length - 0.2:
            add(out, chirp, at, loud * rng.uniform(0.6, 1.0))
            at += every * rng.uniform(0.96, 1.05)
    return out + band(noise(rng, length), 150, 600) * 0.03


def sea(length, rng):
    out = band(noise(rng, length), 80, 420) * 0.5
    for start in np.arange(0, length, 7.1):
        t = seconds(6.5)
        shape = np.interp(t, [0, 2.2, 3.0, 6.5], [0, 0.5, 1.0, 0]) ** 1.6
        add(out, band(noise(rng, 6.5), 350, 4200) * shape, start + rng.uniform(0, 0.6), 0.6)
    return out


def thunder(rng):
    length = 5.0
    out = band(noise(rng, length), 28, 170, 0.5) * swell(length, 0.5, 1.3) * (0.4 + 0.6 * slow_wave(rng, length, 5))
    return out


# --- Instruments --------------------------------------------------------------------------

def hz(note):
    return 440.0 * 2 ** ((note - 69) / 12)


def guitar(note, length, rng, warmth=0.55):
    """A plucked string: a burst of noise that goes round and round, losing its edge."""
    pitch = hz(note)
    size = max(int(RATE / pitch), 8)
    lap = band(rng.uniform(-1, 1, size * 8), 60, 2600)[:size]
    lap -= lap.mean()
    laps = int(length * pitch) + 2
    out = np.empty(laps * size)
    keep = 0.5 ** (1 / (pitch * (1.5 - (note - 40) * 0.013)))
    for i in range(laps):
        out[i * size: (i + 1) * size] = lap
        lap = keep * (warmth * lap + (1 - warmth) * np.roll(lap, 1))
    x = seconds(length) * pitch * size
    sound = np.interp(x, np.arange(len(out)), out)
    return sound / (np.abs(sound).max() + 1e-9) * np.clip((length - seconds(length)) / 0.12, 0, 1)


def kalimba(note, length, rng):
    pitch = hz(note)
    sound = ring(length, [(pitch, 1, 1), (pitch * 2.0, 0.12, 0.6), (pitch * 5.4, 0.16, 0.12)], 0.75)
    add(sound, band(noise(rng, 0.03), 400, 2500) * swell(0.03, 0.001, 0.005), 0, 0.12)
    return sound * np.clip((length - seconds(length)) / 0.1, 0, 1)


def felt(note, length, rng):
    pitch = hz(note)
    partials = [(pitch * k * (1 + 0.0004 * k * k), 1 / k ** 2.1, 1 / k ** 0.6) for k in range(1, 8)]
    sound = ring(length, partials, 1.7 - (note - 48) * 0.016) * np.minimum(seconds(length) / 0.008, 1.0)
    add(sound, band(noise(rng, 0.06), 100, 700) * swell(0.06, 0.004, 0.015), 0, 0.12)
    return sound * np.clip((length - seconds(length)) / 0.18, 0, 1)


def celesta(note, length, rng):
    pitch = hz(note)
    return ring(length, [(pitch, 1, 1), (pitch * 4.0, 0.22, 0.35), (pitch * 2, 0.1, 0.7)], 0.9) * np.clip((length - seconds(length)) / 0.1, 0, 1)


def blown(note, length, partials, attack, breath, rng, shake=0.004):
    t = seconds(length)
    vibrato = 1 + shake * np.sin(2 * np.pi * 4.8 * t) * np.clip((t - 0.25) / 0.4, 0, 1)
    phase = 2 * np.pi * np.cumsum(hz(note) * vibrato) / RATE
    sound = sum(loud * np.sin(k * phase) for k, loud in partials)
    sound += band(noise(rng, length), 800, 3500) * breath
    return sound * np.minimum(t / attack, 1.0) ** 1.3 * np.clip((length - t) / 0.14, 0, 1)


def clarinet(note, length, rng):
    return blown(note, length, [(1, 1), (2, 0.05), (3, 0.36), (4, 0.03), (5, 0.13), (7, 0.05)], 0.07, 0.01, rng) * 0.6


def cello(note, length, rng):
    return blown(note, length, [(k, 1 / k ** 1.5) for k in range(1, 9)], 0.2, 0.008, rng, 0.006) * 0.5


def strings(note, length, rng):
    return sum(blown(note + d, length, [(k, 1 / k ** 1.9) for k in range(1, 6)], 0.6, 0.004, rng, 0.005) for d in (-0.06, 0.05)) * 0.3


def accordion(note, length, rng):
    return sum(blown(note + d, length, [(k, 1 / k ** 1.25) for k in range(1, 9)], 0.05, 0.002, rng, 0.0) for d in (-0.04, 0.05)) * 0.24


def bass(note, length, rng):
    return guitar(note, length, rng, 0.5) * 0.8 + thump(length, hz(note), 0, 0.35) * 0.5


def shaker(_note, length, rng):
    return band(noise(rng, 0.12), 3500, 9000) * swell(0.12, 0.02, 0.025) * 0.5


def hand_drum(_note, length, rng):
    return thump(0.25, 105, 60, 0.06) + band(noise(rng, 0.25), 300, 1500) * swell(0.25, 0.001, 0.015) * 0.25


def room(sound, rng, amount, tail=1.4):
    """The echo of a small wooden room."""
    size = int(tail * RATE)
    echo = band(rng.standard_normal(size), 180, 3800) * np.exp(-seconds(tail)[:size] / (tail / 5))
    echo /= np.sqrt((echo ** 2).sum())
    full = len(sound) + size
    n = 1 << (full - 1).bit_length()
    wet = np.fft.irfft(np.fft.rfft(sound, n) * np.fft.rfft(echo, n), n)[: len(sound)]
    return sound + wet * amount


# --- Tunes --------------------------------------------------------------------------------

MAJOR = [0, 2, 4, 5, 7, 9, 11]
# Chords by step of the scale, two bars of each line. The last line of a tune comes to rest.
SONGS = {
    "title": dict(tempo=66, key=65, lead=clarinet, back=guitar, color=felt, beats=4, seed=5,
                  chords=[[0, 5, 3, 4], [0, 2, 3, 3], [5, 3, 0, 4], [1, 4, 0, 3]]),
    "spring": dict(tempo=76, key=67, lead=guitar, back=bass, color=kalimba, beats=4, seed=11,
                   chords=[[0, 3, 0, 4], [5, 3, 1, 4], [3, 0, 1, 4], [0, 3, 0, 3]]),
    "summer": dict(tempo=70, key=62, lead=clarinet, back=guitar, color=shaker, beats=4, seed=23,
                   chords=[[0, 4, 3, 0], [5, 2, 3, 4], [3, 4, 0, 5], [1, 4, 0, 0]]),
    "autumn": dict(tempo=64, key=58, lead=felt, back=cello, color=clarinet, beats=3, seed=31,
                   chords=[[0, 5, 1, 4], [2, 5, 3, 4], [3, 2, 1, 0], [3, 4, 5, 3]]),
    "winter": dict(tempo=60, key=63, lead=felt, back=strings, color=celesta, beats=4, seed=41,
                   chords=[[0, 3, 5, 3], [1, 5, 3, 4], [0, 2, 3, 1], [3, 1, 0, 0]]),
    "market": dict(tempo=84, key=60, lead=accordion, back=guitar, color=hand_drum, beats=3, seed=53,
                   chords=[[0, 0, 4, 0], [3, 0, 1, 4], [0, 5, 3, 4], [1, 4, 0, 0]]),
    "night": dict(tempo=60, key=65, lead=kalimba, back=felt, color=None, beats=4, seed=61,
                  chords=[[0, 3, 0, 5], [3, 1, 4, 4], [5, 3, 0, 3], [1, 3, 0, 0]]),
}
# Where the notes of a bar fall and how long they last, in beats. None is a rest.
RHYTHMS = {
    4: [[(0, 1.5), (1.5, 0.5), (2, 2)], [(0, 1), (1, 1), (2, 1.5)], [(0, 2), (2.5, 0.5), (3, 1)], [(0.5, 0.5), (1, 1), (2, 2)]],
    3: [[(0, 2), (2, 1)], [(0, 1), (1, 1), (2, 1)], [(0, 1.5), (1.5, 0.5), (2, 1)], [(0, 1), (1, 2)]],
}


def step_note(key, step):
    return key + 12 * (step // 7) + MAJOR[step % 7]


def write_melody(song, rng):
    """One idea, the same idea again with a new ending, something else, then home."""
    bars = []
    rhythm = RHYTHMS[song["beats"]]
    idea = [(rhythm[rng.integers(len(rhythm))], rng.integers(-1, 2, 3)) for _ in range(2)]
    other = [(rhythm[rng.integers(len(rhythm))], rng.integers(-2, 3, 3)) for _ in range(2)]
    at = 4
    for line, chords in enumerate(song["chords"]):
        for bar, chord in enumerate(chords):
            shape, moves = (other if line == 2 else idea)[bar % 2]
            tones = [chord + 7 * o + t for o in (-1, 0, 1) for t in (0, 2, 4)]
            notes = []
            is_last = line == 3 and bar == 3
            for i, (start, length) in enumerate(shape):
                if i == 0 or length >= 1.5:
                    # Long notes and first beats belong to the chord.
                    wish = at + moves[i % 3]
                    at = min((t for t in tones if -1 <= t <= 9), key=lambda t: (abs(t - wish), t))
                else:
                    at = int(np.clip(at + (moves[i % 3] or 1), -1, 9))
                notes.append((start, length, at))
            if is_last:
                notes = [(0, song["beats"], min((t for t in tones if 0 <= t <= 7), key=lambda t: abs(t - at)))]
            # Room to breathe at the end of every line.
            elif bar == 3:
                notes = notes[:2]
            bars.append(notes)
    return bars


def tune(name):
    song = SONGS[name]
    rng = np.random.default_rng(song["seed"])
    beat = 60 / song["tempo"]
    beats = song["beats"]
    bar_time = beat * beats
    chords = [c for line in song["chords"] for c in line]
    melody = write_melody(song, rng)
    # Two bars alone, the tune, the tune again with more color, and a slow end.
    total = (2 + len(chords) * 2) * bar_time + 5
    left = np.zeros(int(total * RATE))
    right = np.zeros(int(total * RATE))

    def play(instrument, note, at, length, loud, side=0.0):
        at += rng.uniform(-0.012, 0.016)
        sound = instrument(note, length, rng) * loud * rng.uniform(0.88, 1.06)
        add(left, sound, max(at, 0), np.cos((side + 1) * np.pi / 4))
        add(right, sound, max(at, 0), np.sin((side + 1) * np.pi / 4))

    low = song["key"] - 12
    held = song["back"] in (cello, strings)
    progress = [chords[0]] * 2 + chords * 2
    for bar, chord in enumerate(progress):
        at = bar * bar_time
        is_last = bar == len(progress) - 1
        root = step_note(low, chord)
        while root > low + 6:
            root -= 12
        triad = [step_note(low, chord + s) for s in (0, 2, 4)]
        triad = [n - 12 if n > low + 11 else n for n in triad]
        if held:
            play(song["back"], root - (0 if root < 50 else 12), at, bar_time * 1.12, 0.5, -0.25)
            for i, note in enumerate(sorted(triad)[1:]):
                play(song["back"], note, at, bar_time * 1.1, 0.26, 0.2 * i)
        elif song["back"] is bass:
            play(bass, root - 12 if root > 47 else root, at, beat * 2.2, 0.75, -0.1)
            if not is_last:
                play(bass, root - 5 if root > 52 else root + 7, at + beat * 2, beat * 1.8, 0.45, -0.1)
            for i, note in enumerate(sorted(triad)):
                play(guitar, note, at + (i * 0.03 if is_last else beat * (1 + i * 0.5)), beat * 2.4, 0.22, 0.35)
        else:
            # A gentle broken chord.
            play(song["back"], root - (12 if root > 52 else 0), at, bar_time * 1.05, 0.55, -0.2)
            pattern = [0, 1, 2, 1, 2, 1, 0][: beats * 2 - 1]
            for i, which in enumerate(pattern):
                if is_last and i > 2:
                    break
                play(song["back"], sorted(triad)[which], at + beat * 0.5 * (i + 1), beat * 1.8, 0.26 if i % 2 else 0.32, -0.3)
        if bar < 2:
            continue
        place = (bar - 2) % len(chords)
        is_second = bar - 2 >= len(chords)
        for start, length, step in melody[place]:
            hold = beat * length * (1.0 if song["lead"] in (clarinet, accordion) else 1.0) + (0.05 if song["lead"] in (clarinet, accordion) else 0.9)
            play(song["lead"], step_note(song["key"], step), at + start * beat, hold, 0.8, 0.12)
        color = song["color"]
        if color in (shaker, hand_drum):
            if not is_last:
                for b in range(beats):
                    if color is shaker or b != 1:
                        play(color, 0, at + b * beat, 0.3, (0.3 if b % 2 else 0.18) if color is shaker else 0.3, 0.4)
        elif color and is_second and not is_last:
            # The color answers where the tune takes a breath.
            top = [step_note(song["key"] + (0 if color is clarinet else 12), chord + s) for s in (4, 2)]
            top = [n - 12 if n > song["key"] + 24 else n for n in top]
            if place % 2:
                for i, note in enumerate(top):
                    play(color, note, at + beat * (beats - 2 + i), beat * (0.95 if color is clarinet else 1.8), 0.24, -0.4)
    left = room(left, rng, 0.34, 1.8)
    right = room(right, rng, 0.34, 1.8)
    return np.stack([left, right], axis=1)


def cue(notes, instrument, gap, rng, length=1.4):
    out = np.zeros(int((gap * len(notes) + length + 0.3) * RATE))
    for i, note in enumerate(notes):
        add(out, instrument(note, length, rng), i * gap, 0.8)
    return room(out, rng, 0.35, 1.0)


# --- Files -------------------------------------------------------------------------------

SHORT = {
    # name: (how it is made, how loud its peak is)
    "dig": (dig, 0.6), "till": (till, 0.5), "plant": (plant, 0.5), "water": (water, 0.4), "snip": (snip, 0.4),
    "pick": (pick, 0.45), "pull": (pull, 0.55), "basket": (basket, 0.5), "knock": (knock, 0.5),
    "step_grass": (step_grass, 0.3), "step_stone": (step_stone, 0.3), "step_wood": (step_wood, 0.3),
    "step_snow": (step_snow, 0.34), "step_sand": (step_sand, 0.3),
    "page": (page, 0.25), "tap": (tap, 0.22), "dull": (dull, 0.35), "coins": (coins, 0.3), "door": (door, 0.5),
    "robin": (robin, 0.3), "songbird": (songbird, 0.25), "dove": (dove, 0.3), "owl": (owl, 0.3), "gull": (gull, 0.25),
    "bee": (bee, 0.2), "frog": (frog, 0.25), "voice": (voice, 0.4), "thunder": (thunder, 0.6),
    "chop": (chop, 0.45), "crack": (crack, 0.4), "brush": (brush, 0.22), "clink": (clink, 0.25),
    "drip": (drip, 0.3), "rattle": (rattle, 0.22), "tock": (tock, 0.4),
    "meow": (meow, 0.22), "purr": (purr, 0.35),
    "chirr": (chirr, 0.22), "huff": (huff, 0.2), "munch": (munch, 0.16),
    "chatter": (chatter, 0.2), "nibble": (nibble, 0.15), "scratch": (scratch, 0.18),
    "quack": (quack, 0.2), "mutter": (mutter, 0.16), "flap": (flap, 0.18),
    "kettle": (kettle, 0.2),
}
CUES = {
    "cue_sprout": ([72, 76], kalimba, 0.16, 0.4),
    "cue_harvest": ([76, 72, 67], guitar, 0.15, 0.4),
    "cue_discover": ([72, 76, 79, 84], celesta, 0.14, 0.35),
    "cue_night": ([72, 69, 65], felt, 0.55, 0.45),
}
LOOPS = {"breeze": (breeze, 0.25), "wind": (wind, 0.4), "rain": (rain, 0.4), "hail": (hail, 0.35), "crickets": (crickets, 0.2), "sea": (sea, 0.4)}
LOOP_SECONDS = 22
TUNE_PEAK = 0.6


def level(sound, peak):
    sound = sound - sound.mean(axis=0)
    return sound / (np.abs(sound).max() + 1e-9) * peak


def save(name, sound, as_ogg=False):
    data = (np.clip(sound, -1, 1) * 32767).astype("<i2")
    path = OUT / f"{name}.wav"
    with wave.open(str(path), "wb") as file:
        file.setnchannels(1 if data.ndim == 1 else data.shape[1])
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes(data.tobytes())
    if as_ogg:
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(path), "-c:a", "libvorbis", "-q:a", "3", str(path.with_suffix(".ogg"))], check=True)
        path.unlink()


def main():
    wanted = sys.argv[1:]
    if not wanted:
        sys.exit("Name what to make. Careful: it replaces the sound of the same name.")
    OUT.mkdir(parents=True, exist_ok=True)

    def is_wanted(name):
        return any(name.startswith(w) for w in wanted)

    for number, (name, (make, peak)) in enumerate(SHORT.items()):
        for version in range(1, VERSIONS + 1):
            if is_wanted(name):
                sound = level(make(np.random.default_rng([number, version])), peak)
                fade = min(len(sound), int(0.02 * RATE))
                sound[-fade:] *= np.linspace(1, 0, fade)
                save(f"{name}_{version}", sound)
    for number, (name, (notes, instrument, gap, peak)) in enumerate(CUES.items()):
        if is_wanted(name):
            save(name, level(cue(notes, instrument, gap, np.random.default_rng([90, number])), peak))
    for number, (name, (make, peak)) in enumerate(LOOPS.items()):
        if is_wanted("loop_" + name):
            save("loop_" + name, level(loop(make, LOOP_SECONDS, np.random.default_rng([70, number])), peak), True)
    for name in SONGS:
        if is_wanted("tune_" + name):
            save("tune_" + name, level(tune(name), TUNE_PEAK), True)


if __name__ == "__main__":
    main()
