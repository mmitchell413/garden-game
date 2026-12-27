#!/usr/bin/env python3
"""Turns the ElevenLabs music takes into the tunes of the game. Needs ffmpeg.

    python3 tools/sounds/finish_tunes.py FOLDER [NAME ...]

FOLDER holds one mp3 per tune, such as hollow_1.mp3. It becomes assets/sounds/tune_hollow_1.ogg.
The prompts are in docs/style/garden-music-made.md.

A tune plays under the birds and the tools, so its loudest and softest moments are brought a
little closer together. Then every tune is set to the same loudness, and silence at either end
is cut.
"""
import json
import re
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

OUT = Path(__file__).resolve().parents[2] / "assets" / "sounds"
# In LUFS, the way an ear weighs a whole piece. The night is quieter.
LOUDNESS = -19.0
AT_NIGHT = -21.0
PEAK = 0.7
# Fiddle, harmonica and steel strings are bright, and the kalimba clicks. These tunes have their highs turned down, in decibels.
SOFTER = {"prairie_1": -3, "prairie_2": -4, "prairie_3": -5, "night_1": -6}
QUIET = "-55dB"

TRIM = f"silenceremove=start_periods=1:start_threshold={QUIET}"
SHAPE = ",".join([
    TRIM, "areverse", TRIM, "areverse",
    # Slow enough to follow phrases, not single notes.
    "acompressor=threshold=-26dB:ratio=2:attack=250:release=1800:knee=6:detection=rms",
    # Rounds off hard plucks, which would otherwise stand far above the melody.
    "acompressor=threshold=-20dB:ratio=3:attack=4:release=120:knee=6",
    "afade=t=in:d=0.05", "areverse", "afade=t=in:d=2.5", "areverse",
])


def run(source: Path, chain: str, *output: str) -> str:
    done = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-y", "-i", source, "-af", chain, *output],
                          capture_output=True, text=True, check=True)
    return done.stderr


def finish(source: Path) -> str:
    shape = f"{SHAPE},highshelf=frequency=3500:gain={SOFTER.get(source.stem, 0)}"
    loudness = AT_NIGHT if source.stem.startswith("night") else LOUDNESS
    norm = f"loudnorm=I={loudness}:TP=-1:LRA=20"
    report = run(source, f"{shape},{norm}:print_format=json", "-f", "null", "-")
    heard = json.loads(re.search(r"\{[^{}]*\}\s*$", report).group())
    # One steady gain for the whole tune. The limiter only catches the few plucks that still stick out.
    gain = loudness - float(heard["input_i"])
    target = OUT / f"tune_{source.stem}.ogg"
    run(source, f"{shape},volume={gain:.2f}dB,alimiter=limit={PEAK}:attack=5:release=80:level=false", "-map_metadata", "-1", "-ar", "44100", "-c:a", "libvorbis", "-q:a", "4", str(target))
    return f"{target.name}: {gain:+.1f} dB, peaks held {float(heard["input_tp"]) + gain + 3:.1f} dB, {target.stat().st_size // 1024} KB"


def main() -> None:
    folder = Path(sys.argv[1])
    wanted = sys.argv[2:]
    takes = [take for take in sorted(folder.glob("*.mp3")) if not wanted or take.stem in wanted]
    with ThreadPoolExecutor(4) as pool:
        for line in pool.map(finish, takes):
            print(line)


if __name__ == "__main__":
    main()
