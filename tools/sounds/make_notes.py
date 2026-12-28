#!/usr/bin/env python3
"""Makes the single notes that the instruments in the garden are played with. Needs numpy.

    python3 tools/sounds/make_notes.py [NAME ...]

Every note is a middle C, and the game speeds it up or slows it down for the others. The same
numbers come out every time. They go to assets/sounds as WAV.
"""
import sys

import numpy as np

from make_sounds import OUT, RATE, band, noise, seconds, swell
import wave

C = 261.63


def struck(length, partials, decay, attack=0.002):
    """A struck thing: (multiple of the pitch, loudness, share of the decay) for each partial."""
    t = seconds(length)
    out = np.zeros(len(t))
    for i, (times, loud, share) in enumerate(partials):
        out += loud * np.sin(2 * np.pi * C * times * t + 0.3 * i) * swell(length, attack, decay * share)
    return out


def note_drum(rng):
    """A tongue cut in a hollow log: a warm knock with the hollow humming after it."""
    out = struck(1.1, [(1, 1.0, 1.0), (2.02, 0.32, 0.35), (3.9, 0.12, 0.12)], 0.2, 0.003)
    knock = band(noise(rng, 1.1), 300, 1900) * swell(1.1, 0.001, 0.012)
    return out + 0.5 * knock


def note_wood(rng):
    """A wooden bar on ropes: bright at first, and gone quickly."""
    out = struck(1.0, [(1, 1.0, 1.0), (3.93, 0.3, 0.3), (9.1, 0.08, 0.1)], 0.17)
    return out + 0.22 * band(noise(rng, 1.0), 900, 5000) * swell(1.0, 0.001, 0.006)


def note_pipe(rng):
    """Breath across the top of a bamboo pipe."""
    length = 1.5
    t = seconds(length)
    shape = np.minimum(t / 0.07, 1.0) * np.clip((length - t) / 0.7, 0.0, 1.0) ** 1.4
    wobble = 0.0035 * np.sin(2 * np.pi * 4.6 * t) * np.minimum(t / 0.4, 1.0)
    phase = 2 * np.pi * C * (t + np.cumsum(wobble) / RATE)
    tone = np.sin(phase) + 0.09 * np.sin(2 * phase) + 0.15 * np.sin(3 * phase)
    breath = band(noise(rng, length), C * 0.9, C * 6) * (0.24 + 0.8 * np.exp(-t / 0.05))
    return (tone + 0.8 * breath) * shape


def note_fiddle(rng):
    """One stroke of a bow: slow to speak, with a gentle vibrato."""
    length = 1.0
    t = seconds(length)
    vibrato = 0.006 * np.sin(2 * np.pi * 5.4 * t) * np.clip((t - 0.12) / 0.2, 0.0, 1.0)
    phase = 2 * np.pi * C * (t + np.cumsum(vibrato) / RATE)
    out = np.zeros(len(t))
    for k in range(1, 15):
        # The body rings most around these pitches and swallows the shrill ones.
        body = 1.0 + 1.1 * np.exp(-((k * C - 480) / 210) ** 2) + 0.8 * np.exp(-((k * C - 1150) / 380) ** 2)
        out += body / k ** 1.25 * np.exp(-k * C / 3600) * np.sin(k * phase + 0.4 * k)
    out *= 1.0 + 0.05 * band(noise(rng, length), 3, 24) / 0.03 * 0.02
    out += 0.12 * band(noise(rng, length), 700, 3200) * (0.4 + np.exp(-t / 0.04))
    return out * np.minimum(t / 0.055, 1.0) * np.clip((length - t) / 0.42, 0.0, 1.0) ** 1.2


def note_organ(rng):
    """Reeds and bellows: round, a little wheezy, with two reeds not quite in tune."""
    length = 1.3
    t = seconds(length)
    out = np.zeros(len(t))
    for detune in (0.9985, 1.0017):
        for k, loud in ((1, 1.0), (2, 0.55), (3, 0.34), (4, 0.2), (5, 0.12), (6, 0.08), (8, 0.04)):
            out += loud * np.sin(2 * np.pi * C * k * detune * t + k * 0.7)
    out *= 1.0 + 0.05 * np.sin(2 * np.pi * 3.1 * t)
    out += 0.4 * band(noise(rng, length), 200, 1400)
    return out * np.minimum(t / 0.06, 1.0) * np.clip((length - t) / 0.45, 0.0, 1.0) ** 1.3


def note_box(rng):
    """A steel tooth of a music box."""
    out = struck(2.0, [(2, 1.0, 1.0), (4.01, 0.34, 0.6), (6.27, 0.16, 0.25), (11.5, 0.07, 0.08)], 0.5, 0.001)
    return out + 0.05 * band(noise(rng, 2.0), 2500, 9000) * swell(2.0, 0.0005, 0.004)


def fairy(rng):
    """Three tiny bells, one after another, behind a very small door."""
    out = np.zeros(int(1.6 * RATE))
    for i, times in enumerate((6.0, 7.56, 8.98)):
        bell = struck(1.2, [(times, 1.0, 1.0), (times * 2.76, 0.25, 0.4)], 0.26, 0.001)
        start = int(0.1 * i * RATE)
        out[start:start + len(bell)] += bell * (0.9 - 0.15 * i)
    return out


LOUD = {"note_drum": 0.8, "note_wood": 0.7, "note_pipe": 0.5, "note_fiddle": 0.5, "note_organ": 0.42, "note_box": 0.5, "fairy": 0.4}


def save(name, sound):
    fade = int(0.01 * RATE)
    sound[-fade:] *= np.linspace(1.0, 0.0, fade)
    sound = sound / np.abs(sound).max() * LOUD[name]
    with wave.open(str(OUT / f"{name}.wav"), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes((sound * 32767).astype("<i2").tobytes())


if __name__ == "__main__":
    for i, name in enumerate(LOUD):
        if len(sys.argv) < 2 or name in sys.argv[1:]:
            save(name, globals()[name](np.random.default_rng(40 + i)))
            print(name)
