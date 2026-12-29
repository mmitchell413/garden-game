#!/usr/bin/env python3
"""Makes the tiny bells behind the fairy doors. Needs numpy.

    python3 tools/sounds/make_notes.py

The same numbers come out every time. They go to assets/sounds as WAV. The notes of the
instruments come from finish_takes.py.
"""
import sys

import numpy as np

from make_sounds import OUT, RATE, seconds, swell
import wave

C = 261.63


def struck(length, partials, decay, attack=0.002):
    """A struck thing: (multiple of the pitch, loudness, share of the decay) for each partial."""
    t = seconds(length)
    out = np.zeros(len(t))
    for i, (times, loud, share) in enumerate(partials):
        out += loud * np.sin(2 * np.pi * C * times * t + 0.3 * i) * swell(length, attack, decay * share)
    return out


def fairy(rng):
    """Three tiny bells, one after another, behind a very small door."""
    out = np.zeros(int(1.6 * RATE))
    for i, times in enumerate((6.0, 7.56, 8.98)):
        bell = struck(1.2, [(times, 1.0, 1.0), (times * 2.76, 0.25, 0.4)], 0.26, 0.001)
        start = int(0.1 * i * RATE)
        out[start:start + len(bell)] += bell * (0.9 - 0.15 * i)
    return out


LOUD = {"fairy": 0.4}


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
            save(name, globals()[name](np.random.default_rng(46 + i)))
            print(name)
