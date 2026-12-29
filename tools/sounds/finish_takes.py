#!/usr/bin/env python3
"""Turns the ElevenLabs takes into the sounds of the game. Needs numpy and ffmpeg.

    python3 tools/sounds/finish_takes.py TAKES.mp3 TAKES.json [NAME ...]

TAKES.mp3 is every take in one long file, and TAKES.json says where each one starts and how
many samples it has. Both are too large to keep here. The prompts are in
docs/style/sound-effects-made.md.

Each take is cut close, so it answers a click at once. Sharp highs are softened, because most
of these sounds are heard hundreds of times in an evening. Then it is set to the loudness in
LOUDNESS, so that no version of a sound jumps out.
"""
import json
import subprocess
import sys
import tempfile
import wave
from pathlib import Path

import numpy as np

from make_sounds import OUT, RATE, band, save

PEAK = 0.7

# How loud the loudest tenth of a second is, in decibels, as an ear would weigh it.
LOUDNESS = {
    "dig": -22, "till": -21, "plant": -26, "water": -20, "snip": -26, "pick": -25, "pull": -24,
    "basket": -25, "knock": -24, "chop": -21, "crack": -27, "brush": -24, "step_grass": -27, "step_stone": -26,
    "step_wood": -30, "step_snow": -24, "step_sand": -26, "page": -24, "tap": -29, "dull": -32, "coins": -23,
    "clink": -22, "rattle": -29, "tock": -24, "drip": -21, "door": -26, "robin": -20, "songbird": -22,
    "dove": -20, "owl": -23, "gull": -22, "bee": -27, "frog": -25, "meow": -20, "purr": -30,
    "woof": -20, "pant": -29, "sniff": -29, "shake": -26, "sigh": -30,
    "chirr": -26, "huff": -30, "munch": -31,
    "chatter": -27, "nibble": -32, "scratch": -29,
    "quack": -23, "mutter": -30, "flap": -28,
    "voice": -18, "thunder": -30, "cue_sprout": -17, "cue_harvest": -17, "cue_discover": -19, "cue_night": -18, "loop_breeze": -31,
    "cast": -27, "plop": -24, "bite": -22, "splash": -24, "bounce": -23, "hop": -31, "shells": -26,
    "wool": -29, "moss": -27, "shutter": -26, "compost": -24, "net": -27, "honey": -26, "gate": -28, "creak": -31, "rope": -32,
    "mailbox": -26, "cue_friend": -19, "note_fiddle": -15.6, "note_box": -14.9, "note_organ": -19.1, "note_drum": -16.4,
    "note_wood": -17.7, "note_pipe": -17.1, "loop_brook": -28, "loop_pond": -33, "loop_trickle": -31, "loop_fire": -31, "loop_hive": -34,
    "loop_wind": -26, "loop_rain": -27, "loop_hail": -29, "loop_crickets": -33, "loop_sea": -28,
}

# name: takes, then how to treat them.
#   speed   below 1 is lower and slower
#   top     highs above this many hertz are softened
#   low     rumble below this many hertz is taken out
#   main    keep only the loudest hit and what follows it
#   longest seconds that are kept
#   begin   how quiet, below the loudest moment, the start may be. -24 when it is left out
#   gentle  seconds it takes to come in and to go out
#   again   the sound comes a second time, this many seconds later and at this speed
#   under   a second set of takes laid quietly under the first, with its speed, top and share
RECIPES = {
    "dig": dict(top=6000, begin=-9),
    "till": dict(top=5500, begin=-12),
    "plant": dict(top=6000, begin=-12),
    "water": dict(takes=["water_1", "water_2", "water_4", ("water_4", 0.84)], top=6500, low=250),
    "snip": dict(takes=["snip_1", "snip_2", "snip_3", "snipb_2"], speed=0.72, top=5500, main=True, longest=0.35),
    "pick": dict(top=5500, speed=0.92, begin=-9),
    "pull": dict(top=5000, speed=0.92, begin=-12),
    "basket": dict(takes="basketb", top=5000, main=True, longest=0.45, under=("basket", 0.8, 3500, 0.3)),
    "knock": dict(top=6000, main=True),
    "chop": dict(takes=["chopb_1", "chopb_3", "chopb_4", ("chopb_3", 0.86)], top=6500, main=True, longest=0.5, under=("chopc", 0.92, 4000, 0.8)),
    "crack": dict(takes="crackb", top=5000, main=True, longest=0.45, under=("crack", 0.6, 3500, 0.35)),
    "brush": dict(takes="brushb", top=5500, low=300),
    "step_grass": dict(low=120, top=5000, main=True, longest=0.32, under=("step_grassb", 0.85, 4500, 0.7)),
    "step_stone": dict(low=120, top=5000, main=True, longest=0.3),
    "step_wood": dict(top=5000, main=True, longest=0.3),
    "step_snow": dict(top=5000, longest=0.4),
    "step_sand": dict(top=5000, main=True, longest=0.35),
    "page": dict(top=6000, begin=-12),
    "tap": dict(top=4500, main=True, longest=0.16),
    "dull": dict(top=3000, main=True, longest=0.22),
    "coins": dict(speed=0.55, top=5000, low=300),
    "clink": dict(speed=0.67, top=5500, low=250),
    "rattle": dict(speed=0.8, top=5000, low=250),
    "tock": dict(takes="tockb", speed=2.2, top=4500, main=True),
    "drip": dict(top=6000),
    "door": dict(top=5500, begin=-32),
    "robin": dict(top=6500, low=900, gentle=(0.04, 0.4)),
    "songbird": dict(top=6500, low=900, gentle=(0.04, 0.4)),
    "dove": dict(top=5000, low=150, gentle=(0.04, 0.4)),
    "owl": dict(top=5000, low=200, gentle=(0.04, 0.4)),
    "gull": dict(top=4500, low=400, gentle=(0.04, 0.4)),
    "bee": dict(top=3500, low=90, gentle=(0.25, 0.6)),
    "frog": dict(top=5000, low=250, gentle=(0.04, 0.4)),
    "meow": dict(takes=["meow_1", ("meow_2", 1.0, 0.86), ("meow_3", 1.0, 0.95), "meow_4"], top=6000, low=200),
    "purr": dict(top=4000, gentle=(0.25, 0.6)),
    # Junior. His takes are in a file of their own.
    "woof": dict(top=4000, low=80, main=True, longest=0.45, gentle=(0.008, 0.2)),
    "pant": dict(top=4000, low=150, gentle=(0.06, 0.3)),
    "sniff": dict(top=4500, low=200, gentle=(0.02, 0.15)),
    "shake": dict(top=3800, low=120, gentle=(0.05, 0.25)),
    "sigh": dict(top=3000, low=120, gentle=(0.15, 0.6)),
    "voice": dict(takes=[("voice_1", 1.0, 0.82), ("voice_2", 1.0, 0.94), ("voice_3", 1.0, 0.98), ("voice_4", 1.0, 0.95)], top=6000, low=100),
    "thunder": dict(top=3000, gentle=(0.25, 0.6)),
    # Pebble, Hazel and Puddle. Their takes are in a file of their own too.
    "chirr": dict(top=4000, low=110, gentle=(0.02, 0.2)),
    "huff": dict(top=3800, low=120, gentle=(0.015, 0.15)),
    "munch": dict(takes=["munchb_1", "munch_2", "munch_3", "munchb_4"], top=4500, low=250, begin=-14, gentle=(0.01, 0.25)),
    "chatter": dict(takes="chatterb", top=4500, low=150, gentle=(0.005, 0.12)),
    "nibble": dict(top=5000, low=300, begin=-16, gentle=(0.004, 0.2)),
    # Only two of the takes have the quick rhythm of digging, so each is used twice.
    "scratch": dict(takes=["scratchc_1", "scratchc_4", ("scratchc_1", 0.88), ("scratchc_4", 1.14)], top=4500, low=200, begin=-14, gentle=(0.006, 0.15)),
    "quack": dict(takes="quackb", top=3800, low=150, gentle=(0.008, 0.2)),
    "mutter": dict(top=3500, low=130, gentle=(0.01, 0.2)),
    "flap": dict(top=4000, low=120, begin=-14, gentle=(0.01, 0.25)),
    # A cast is a small net swish, quicker and higher.
    "cast": dict(takes=["net_1", "net_2", "net_3", "net_4"], speed=1.4, top=6000, low=300, gentle=(0.02, 0.12)),
    "plop": dict(takes=["plop_1", "plop_2", ("plop_1", 0.86), ("plop_2", 1.15)], top=4500, low=150, main=True, longest=0.3),
    # Two dips of the cork, the second a little higher.
    "bite": dict(takes=["plop_2", "plop_1", ("plop_2", 0.9), ("plop_1", 1.12)], speed=1.25, top=4500, low=150, main=True,
        longest=0.16, again=(0.17, 1.18)),
    "splash": dict(top=5000, low=150, begin=-10),
    "bounce": dict(takes=[("bounceb_1", 3.0), ("bounceb_2", 2.9), ("bounceb_3", 2.2), ("bounceb_4", 3.6)], top=4000, low=120),
    "hop": dict(top=4500, low=200, main=True, longest=0.3),
    "shells": dict(speed=0.5, top=4500, low=300, begin=-12, longest=0.7),
    "wool": dict(top=3500, low=200, longest=0.32, gentle=(0.02, 0.2)),
    "moss": dict(takes=["moss_1", "moss_2", "moss_4", ("moss_1", 0.8)], speed=0.85, top=4500, low=150, begin=-16, longest=0.5),
    "shutter": dict(top=5000, low=150, begin=-14, longest=0.45),
    "compost": dict(top=5000, low=150, begin=-12),
    "net": dict(top=5000, low=200, gentle=(0.03, 0.15)),
    "honey": dict(takes=[("honey_2", 0.62), ("honey_3", 0.5), ("honey_4", 0.5), ("honey_2", 0.52)], top=2500, begin=-12,
        longest=1.3, gentle=(0.02, 0.3)),
    "gate": dict(speed=0.65, top=4000, low=120, main=True, longest=0.7, gentle=(0.02, 0.2)),
    "creak": dict(top=3500, low=150, main=True, longest=0.45, gentle=(0.02, 0.15)),
    "rope": dict(top=3000, low=150, gentle=(0.05, 0.25)),
    "mailbox": dict(takes=["mailbox_2", "mailbox_4", ("mailbox_2", 0.9), ("mailbox_4", 1.1)], top=5000, low=150, begin=-14),
    # The chimes share the notes of C major, so two at once still agree.
    "cue_sprout": dict(takes=["cue_sprout_1"], top=6000),
    "cue_harvest": dict(takes=[("cue_harvest_1", 1.189)], top=6000),
    "cue_discover": dict(takes=["cue_discover_3"], top=6000),
    "cue_night": dict(takes=["cue_night_3"], top=6000),
    # One clean C, struck as G and then as C.
    "cue_friend": dict(takes=[("cue_friend_4", 0.749, 0.32)], top=5000, again=(0.2, 1.335)),
    # The instruments. Their takes are in a file of their own. The game plays every other note from
    # this one, so each is brought to an exact C. The music box is an octave up, like a real one,
    # with a quiet C two octaves higher for the ring of its steel.
    "note_fiddle": dict(takes=[("fiddle_2", 0.9983)], top=3500, low=150, begin=-14, gentle=(0.006, 0.2)),
    "note_box": dict(takes=["boxc_1"], top=9000, low=300, gentle=(0.001, 0.3), under=("box", 1.3418, 9000, 0.3)),
    "note_organ": dict(takes=[("organ_1", 0.992)], top=5000, low=150, begin=-10, gentle=(0.01, 0.2)),
    "note_drum": dict(takes=["drum_3"], top=5000, low=130, gentle=(0.001, 0.2)),
    "note_wood": dict(takes=[("wood_1", 0.9983)], top=7000, low=150, begin=-12, gentle=(0.001, 0.2)),
    "note_pipe": dict(takes=[("pipe_2", 1.0078)], top=4500, low=180, begin=-14, longest=1.15, gentle=(0.01, 0.45)),
}
LOOPS = {
    "loop_breeze": dict(low=140, top=6000),
    "loop_wind": dict(low=70, top=6000),
    "loop_rain": dict(low=90, top=7000),
    "loop_hail": dict(low=120, top=5500),
    "loop_crickets": dict(low=250, top=6000),
    "loop_sea": dict(low=60, top=6000),
    "loop_brook": dict(take="loop_brook_1", low=120, top=5500),
    "loop_pond": dict(take="loop_pond_2", low=120, top=4500),
    "loop_trickle": dict(take="loop_trickle_1", low=150, top=5000),
    "loop_fire": dict(take="loop_fire_1", low=120, top=5000),
    "loop_hive": dict(take="loop_hive_1", low=100, top=2500),
}


def loudness(sound, whole=False):
    """The loudest tenth of a second, or the whole of a loop, weighed as an ear does."""
    spectrum = np.fft.rfft(sound)
    f2 = np.fft.rfftfreq(len(sound), 1 / RATE) ** 2
    weight = 1.2589 * 12194**2 * f2**2 / ((f2 + 20.6**2) * np.sqrt((f2 + 107.7**2) * (f2 + 737.9**2)) * (f2 + 12194**2))
    power = np.fft.irfft(spectrum * weight, len(sound)) ** 2
    size = min(int(0.1 * RATE), len(power))
    if whole:
        return 10 * np.log10(power.mean() + 1e-12)
    total = np.cumsum(np.insert(power, 0, 0.0))
    return 10 * np.log10((total[size:] - total[:-size]).max() / (0.1 * RATE) + 1e-12)


def tone(sound, low=20, top=12000):
    return band(sound, low, top, 0.8) if len(sound) else sound


def at_speed(sound, speed):
    if speed == 1.0:
        return sound
    if speed > 1.0:
        sound = band(sound, 5, RATE / 2 / speed * 0.9)
    return np.interp(np.arange(0, len(sound) - 1, speed), np.arange(len(sound)), sound)


def steps_of(sound):
    """Loudness every five milliseconds, against the loudest of them."""
    size = RATE // 200
    rms = np.sqrt((sound[: len(sound) // size * size].reshape(-1, size) ** 2).mean(axis=1))
    return 20 * np.log10(rms / rms.max() + 1e-6), size


def cut(sound, main=False, longest=None, begin=-24, gentle=(0.003, 0.15)):
    levels, size = steps_of(sound)
    if main:
        first = int(levels.argmax())
        while first > 0 and levels[first - 1] > -20:
            first -= 1
    else:
        first = int(np.argmax(levels > begin))
    last = len(levels) - int(np.argmax(levels[::-1] > -42))
    start = max(first * size - RATE // 250, 0)
    end = min(last * size, len(sound))
    if longest:
        end = min(end, start + int(longest * RATE))
    sound = sound[start:end].copy()
    rise = min(int(gentle[0] * RATE), len(sound) // 3)
    fall = min(int(gentle[1] * RATE), len(sound) // 2)
    sound[:rise] *= np.sin(np.linspace(0, np.pi / 2, rise)) ** 2
    sound[-fall:] *= np.cos(np.linspace(0, np.pi / 2, fall)) ** 2
    return sound


def level(sound, wanted, whole=False):
    sound = sound - sound.mean()
    sound = sound * 10 ** ((wanted - loudness(sound, whole)) / 20)
    # Round off the few peaks that stand too tall, instead of turning everything down.
    knee = PEAK * 0.7
    tall = np.abs(sound) > knee
    sound[tall] = np.sign(sound[tall]) * (knee + (PEAK - knee) * np.tanh((np.abs(sound[tall]) - knee) / (PEAK - knee)))
    return sound


def main():
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    with tempfile.TemporaryDirectory() as folder:
        path = Path(folder) / "takes.wav"
        subprocess.run(["ffmpeg", "-loglevel", "error", "-i", sys.argv[1], "-ar", str(RATE), "-ac", "1", str(path)], check=True)
        with wave.open(str(path)) as file:
            everything = np.frombuffer(file.readframes(-1), "<i2") / 32768
    places = json.loads(Path(sys.argv[2]).read_text())
    wanted = sys.argv[3:]

    def take(name):
        start, size = places[name]
        return everything[start : start + size]

    for name, how in RECIPES.items():
        if wanted and name not in wanted:
            continue
        takes = how.get("takes", name)
        if isinstance(takes, str):
            takes = [f"{takes}_{i}" for i in range(1, 5)]
        for number, entry in enumerate(takes, 1):
            entry = (entry,) if isinstance(entry, str) else entry
            sound = take(entry[0])
            if len(entry) > 2:
                sound = sound[: int(entry[2] * RATE)]
            speed = how.get("speed", 1.0) * (entry[1] if len(entry) > 1 else 1.0)
            sound = tone(at_speed(sound, speed), how.get("low", 40), how["top"])
            sound = cut(sound, **{key: how[key] for key in ("main", "longest", "begin", "gentle") if key in how})
            if "again" in how:
                delay, speed = how["again"]
                second = at_speed(sound, speed)
                late = int(delay * RATE)
                both = np.zeros(max(len(sound), late + len(second)))
                both[: len(sound)] += sound
                both[late : late + len(second)] += second
                sound = both
            if "under" in how:
                other, speed, top, share = how["under"]
                extra = tone(at_speed(take(f"{other}_{number}"), speed), 200, top)
                extra = cut(extra, True, how.get("longest"))
                extra *= share * 10 ** ((loudness(sound) - loudness(extra)) / 20)
                both = np.zeros(max(len(sound), len(extra)))
                both[: len(sound)] += sound
                both[: len(extra)] += extra
                sound = both
            save(name if len(takes) == 1 else f"{name}_{number}", level(sound, LOUDNESS[name]))
    for name, how in LOOPS.items():
        if wanted and name not in wanted:
            continue
        # The filter wraps around, so it leaves the seam alone. The end is folded over the start.
        sound = tone(take(how.get("take", name)), how["low"], how["top"])
        extra = RATE
        fade = np.sqrt(np.linspace(0, 1, extra))
        body = sound[:-extra].copy()
        body[:extra] = body[:extra] * fade + sound[-extra:] * fade[::-1]
        save(name, level(body, LOUDNESS[name], True), True)


if __name__ == "__main__":
    main()
