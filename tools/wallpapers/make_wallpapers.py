#!/usr/bin/env python3
"""Draws the wallpapers of the cottage, their samples for the build bar and the roll on its tab.

  pip install resvg-py numpy pillow scipy
  python3 tools/wallpapers/make_wallpapers.py [NAME ...]

Each paper repeats every 2 units across, so it meets itself in the corners of the room, and
covers the wall from the chair rail to the beam once. Names, prices and paint for the boards
below are in data/wallpapers.json.
"""
import io
import json
import math
import random
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
import resvg_py
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter, map_coordinates

from motifs import *

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/wallpapers"
W, H = 2000, 2070
PIXELS = 2048
SAMPLE = 112


class Sheet:
    """Layers of motifs that wrap around at the sides.

    The wall shows the sheet once from top to bottom, with a printed line along both edges. So
    whole motifs keep clear of the first and last 95 rows, and only grounds, stripes, boughs and
    ferns run through them.
    """

    def __init__(self, seed, ground, under="", wraps=False):
        self.rng = random.Random(seed)
        self.ground = ground
        self.under = under
        # Whether what leaves at the bottom comes back at the top.
        self.wraps = wraps
        self.layers = []

    def layer(self, shadow=.26, lift=9, rim=.34, opacity=1.0):
        self.layers.append({"parts": [], "shadow": shadow, "lift": lift, "rim": rim, "opacity": opacity})

    def add(self, what, x, y, reach, turn=0.0, size=1.0, flip=False):
        x = x % W
        y = y % H if self.wraps else y
        for dx in (-W, 0, W):
            for dy in (-H, 0, H) if self.wraps else (0,):
                if -reach < x + dx < W + reach and -reach < y + dy < H + reach:
                    self.layers[-1]["parts"].append(put(what, x + dx, y + dy, turn, size, flip))


def draw(markup):
    svg = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" width="{PIXELS}" height="{PIXELS}" preserveAspectRatio="none">{markup}</svg>'
    return np.asarray(Image.open(io.BytesIO(bytes(resvg_py.svg_to_bytes(svg_string=svg)))).convert("RGBA"), np.float32) / 255


def noise(seed, across, down):
    """Soft noise from -1 to 1 that repeats at the edges."""
    grid = np.random.default_rng(seed).standard_normal((PIXELS, PIXELS)).astype(np.float32)
    soft = gaussian_filter(grid, (down, across), mode="wrap")
    return soft / (np.abs(soft).max() + 1e-6)


def finish(sheet, repeats=False):
    """Stacks the layers like cut and painted paper: each catches light at its upper left edge
    and drops a small plum shadow. Then the whole sheet gets brushwork, grain and wobbly lines."""
    picture = draw(f'<rect width="{W}" height="{H}" fill="{sheet.ground}"/>' + sheet.under)[..., :3]
    plum = np.array(rgb("#4d3c58"), np.float32) / 255
    warm = np.array(rgb("#fff0c8"), np.float32) / 255
    for layer in sheet.layers:
        art = draw("".join(layer["parts"]))
        alpha = art[..., 3]
        color = np.where(alpha[..., None] > 0, art[..., :3], 0)
        shift = layer["lift"]
        fallen = gaussian_filter(np.roll(alpha, (shift, round(shift * .6)), (0, 1)), shift * .55, mode="wrap")
        picture = picture + (plum - picture) * (fallen * layer["shadow"])[..., None]
        soft = gaussian_filter(alpha, 2.2, mode="wrap")
        slope = np.roll(soft, (-4, -3), (0, 1)) - np.roll(soft, (4, 3), (0, 1))
        lit = np.clip(slope, 0, 1) * layer["rim"]
        shaded = np.clip(-slope, 0, 1) * layer["rim"] * .8
        color = color + (warm - color) * lit[..., None]
        color = color + (plum - color) * shaded[..., None]
        picture = picture + (color - picture) * (alpha * layer["opacity"])[..., None]
    wobble = [noise(5, 26, 26) * 5.0, noise(6, 26, 26) * 5.0]
    rows, columns = np.mgrid[0:PIXELS, 0:PIXELS].astype(np.float32)
    where = [rows + wobble[0], columns + wobble[1]]
    picture = np.stack([map_coordinates(picture[..., i], where, order=1, mode="grid-wrap") for i in range(3)], -1)
    paint = 1 + .035 * noise(1, 60, 60) + .03 * noise(2, 3, 22) + .022 * noise(3, 1.0, 1.0) + .02 * noise(4, 14, 2)
    picture = np.clip(picture * paint[..., None], 0, 1)
    # The outermost rows mixed top and bottom above. They lie under the beam and the rail.
    if not repeats:
        picture[:14] = picture[14]
        picture[-14:] = picture[-15]
    return picture


# --- The papers -----------------------------------------------------------------

def toadstools():
    """Clusters in a half drop, with ferns behind and a dusting of spores."""
    s = Sheet(3, "#efe3c8")
    r = s.rng
    s.layer(.1, 5, .2, .6)
    spots = [(x + 500 * (q % 2), 440 + 484 * q) for q in range(4) for x in (250, 1250)]
    for i, (x, y) in enumerate(spots):
        for turn in (-128, -52, -100, -78):
            s.add(fern(r.uniform(300, 370), "#b3b98a", 13, r.uniform(-24, 24)), x, y - 20, 420, turn + r.uniform(-5, 5))
    s.layer()
    caps = ["#bb5447", "#c1775a", "#a8505a", "#bb5447"]
    for i, (x, y) in enumerate(spots):
        flip = -1 if i % 2 else 1
        s.add(toadstool(r, 175, caps[(i + 1) % 4], 13 * flip), x + 128 * flip, y + 4, 260)
        s.add(toadstool(r, 268, caps[i % 4], -5 * flip), x - 24 * flip, y, 330)
        s.add(toadstool(r, 105, "#c79a62", -14 * flip, False), x - 172 * flip, y + 8, 150)
        s.add(moss(r, 440), x, y + 14, 260)
    s.layer(.14, 4, .2)
    for i, (x, y) in enumerate(spots):
        s.add(daisy(r, 27), x + 500, y - 190, 40)
        for k in range(7):
            a, b = r.uniform(-190, 190), r.uniform(-330, -40)
            if math.hypot(a, b + 190) < 50:
                continue
            s.add(oval(0, 0, 7, 7, r.choice(["#b9966a", "#a9b078", "#c08a78"])), x + 500 + a, y + b, 10)
    return s


def strawberries():
    """Runners climbing a lattice of whittled slats."""
    s = Sheet(8, "#ece6cb")
    r = s.rng
    step = (500, 517.5)
    s.layer(.2, 7, .4)
    for sign in (1, -1):
        for i in range(-5, 9):
            x = i * step[0] + 250
            wood = mix("#cdb086", "#c2a274", r.random())
            slat = f"M{x} -20 L{x + sign * (H + 40) * step[0] / step[1]:.1f} {H + 20}"
            s.layers[-1]["parts"].append(path(slat, stroke=dark("#c2a274", .22), width=40) + path(slat, stroke=wood, width=33)
                                         + path(slat, stroke=light(wood, .4), width=4, extra='stroke-dasharray="190 60 90 35" transform="translate(-7 0)"')
                                         + path(slat, stroke=dark(wood, .2), width=3, extra='stroke-dasharray="120 80 60 90" transform="translate(8 0)"'))
    s.layer(.24, 9)
    # The crossings under the beam carry only the runners.
    crossings = [((c + .5 * (q % 2)) * step[0] + 250, q * step[1] / 2) for q in range(8) for c in range(4)]
    for i, (x, y) in enumerate(crossings):
        flip = r.choice((-1, 1))
        s.add(path(f"M{-250 * flip} 259 C{-90 * flip} 210 {-110 * flip} 60 0 0 S{120 * flip} -190 {250 * flip} -259", stroke="#7c9153", width=11), x, y, 300)
    for i, (x, y) in enumerate(crossings):
        if y == 0:
            continue
        turn = r.uniform(0, 360)
        s.add(strawberry_leaf(r, 104, r.choice(["#6f8c50", "#7d9a58", "#658350"])), x + r.uniform(-14, 14), y - 20, 180, turn)
        s.add(strawberry_leaf(r, 78, "#8aa362"), x + r.uniform(-70, 70), y + r.uniform(40, 70), 130, turn + r.uniform(100, 180))
    s.layer()
    for i, (x, y) in enumerate(crossings):
        if y == 0:
            continue
        if (i + i // 4) % 2 == 0:
            s.add(strawberry(r, 124, r.choice(["#c14a3f", "#b9473f", "#c65a45"])), x - 40, y + 60, 190, r.uniform(-4, 14))
            s.add(strawberry(r, 92, r.choice(["#c14a3f", "#cc7257"])), x + 62, y + 34, 150, r.uniform(-22, -6))
        else:
            s.add(petals(r, 5, 56, 56, "#fbf4e4", "#e9e4b8") + daisy(r, 24, "#e6bb58"), x - 24, y + 8, 80, r.uniform(0, 70))
            s.add(petals(r, 5, 42, 42, "#fbf4e4", "#e9e4b8") + daisy(r, 18, "#e6bb58"), x + 58, y - 40, 80, r.uniform(0, 70))
    return s


def bumblebees():
    """Bees wandering between daisies, each with a looping trail behind it."""
    s = Sheet(21, "#efdca6")
    r = s.rng
    s.layer(0, 1, 0, .85)
    rows = [(0, 250), (1000, 703), (380, 1157), (1380, 1610)]
    for i, (x, y) in enumerate(rows):
        d = "M-1000 40 C-800 -90 -640 -150 -500 -20 C-400 90 -420 200 -520 190 C-640 175 -600 -40 -400 -60 C-200 -80 -60 90 90 60 C230 20 320 -150 480 -130 C680 -100 780 110 1000 40"
        s.add(path(d, stroke="#b98f5a", width=8, extra='stroke-dasharray="1 27"'), x, y, 1050)
    s.layer(.12, 5, .25)
    for i, (x, y) in enumerate(rows):
        for dx, dy, k in ((-130, 255, 1.0), (520, 190, .82), (240, 285, .62), (-700, 285, .7)):
            for turn in (r.uniform(20, 60), r.uniform(120, 160)):
                s.add(sprig(r, 118 * k, "#94a565", 3, 58 * k, bend=16), x + dx, y + dy, 220, turn)
    s.layer()
    for i, (x, y) in enumerate(rows):
        s.add(daisy(r, 88), x - 130, y + 255, 120, r.uniform(0, 30))
        s.add(daisy(r, 72, "#f3cfc2", "#d99a4a"), x + 520, y + 190, 120, r.uniform(0, 30))
        s.add(daisy(r, 50), x + 240, y + 285, 90, r.uniform(0, 30))
        s.add(daisy(r, 57, "#f3cfc2", "#d99a4a"), x - 700, y + 285, 90, r.uniform(0, 30))
    s.layer(.3, 14)
    for i, (x, y) in enumerate(rows):
        s.add(bee(164), x + 125, y + 42, 200, -14)
        s.add(bee(126), x - 335, y - 68, 170, -4)
        s.add(bee(138), x + 830, y + 55, 170, 10)
    return s


def acorns():
    """Oak sprigs climbing pale stripes, between stripes the green of a garden door."""
    cream, green = "#ece0c3", "#93a583"
    under = ""
    for i in range(4):
        x = i * 500
        under += f'<rect x="{x + 290}" width="210" height="{H}" fill="{green}"/>'
        for k in range(1, 6):
            under += path(f"M{x + 290 + 35 * k} 0 V{H}", stroke=mix(green, "#7f9472", .75), width=5)
        for at, tint, w in ((300, dark(green, .2), 7), (490, dark(green, .2), 7), (278, "#b48f62", 5), (512, "#b48f62", 5)):
            under += path(f"M{(x + at)} 0 V{H}", stroke=tint, width=w)
    under += path("M12 0 V2070", stroke="#b48f62", width=5)
    s = Sheet(5, cream, under)
    r = s.rng
    twig = lambda i, y: i * 500 + 145 + 26 * math.sin(math.pi * 2 * y / H + i)
    s.layer(.2, 7)
    for i in range(4):
        points = [(twig(i, H * t / 8), H * t / 8) for t in range(-1, 10)]
        s.layers[-1]["parts"].append(path(smooth(points, False), stroke="#8b6a4b", width=12) + path(smooth(points, False), stroke="#b08c62", width=4))
        for k in range(8):
            y = 222 + 232 * k + (i % 2) * 58
            side = 1 if k % 2 else -1
            tint = r.choice(["#7d9156", "#8d9f62", "#6f8553", "#b08a4f", "#a8734c"])
            long, turn = r.uniform(148, 168), side * r.uniform(46, 58) - 90
            # The stalk of the leaf is a little longer than where its shape begins.
            dx, dy = polar(turn, long * .12)
            s.add(oak_leaf(long, tint), twig(i, y) + dx, y + dy, 220, turn)
    s.layer()
    for i in range(4):
        for k in range(7):
            y = 222 + 232 * k + (i % 2) * 58 + 72
            side = 1 if k % 2 else -1
            pair = [(side * 52, 92, 86, "#b98750")] + ([(side * -14, 112, 68, "#c4a066")] if k % 2 else [])
            for dx, dy, size, nut in pair:
                turn = -math.copysign(9, dx)
                tip = polar(turn - 90, size * .48)
                stalk = path(f"M0 0 Q{dx * .9:.1f} {dy * .1:.1f} {dx + tip[0]:.1f} {dy + tip[1]:.1f}", stroke="#8f7a4e", width=8)
                s.add(stalk + put(acorn(size, nut), dx, dy, turn), twig(i, y), y, 220)
    return s


def roses():
    """Tied posies in a half drop, with loose buds between them."""
    s = Sheet(13, "#ecd2c6")
    r = s.rng
    spots = [(x + (250 if q % 2 else 0) * 2, y) for q, y in enumerate((300, 770, 1240, 1710)) for x in (280, 1280)]
    s.layer(.18, 6, .3)
    for x, y in spots:
        s.add(rosebud(r, 46, r.choice(["#cf8583", "#dd9f94", "#c4707c"])), x + 500, y - 20, 110, r.uniform(-16, 16))
    s.layer(.2, 7)
    for x, y in spots:
        for turn in (62, 84, 101, 119):
            s.add(path("M0 0 Q14 90 0 190", stroke="#7a8f58", width=9), x, y + 60, 260, 90 - turn)
        for turn in (-158, -122, -88, -52, -20, 14, 166):
            s.add(sprig(r, r.uniform(165, 190), r.choice(["#7d9560", "#8fa56c", "#6f8a5b"]), 4, 74, bend=r.uniform(-20, 20), teeth=7), x, y + 10, 330, turn)
    s.layer(.28, 10)
    for i, (x, y) in enumerate(spots):
        tints = [["#c4707c", "#dd9f94", "#b75b66"], ["#d99a8d", "#b75b66", "#ecc6b0"]][i % 2]
        s.add(rose(r, 62, tints[2]), x + 14, y - 128, 110, r.uniform(0, 90))
        s.add(rose(r, 88, tints[1]), x + 88, y - 30, 130, r.uniform(0, 90))
        s.add(rose(r, 104, tints[0]), x - 62, y - 14, 150, r.uniform(0, 90))
        s.add(rose(r, 54, tints[1]), x - 132, y - 122, 100, r.uniform(0, 90))
        s.add(blossom(r, 34, "#fbf0de", "#d9a05a"), x + 122, y - 128, 60)
        s.add(blossom(r, 30, "#fbf0de", "#d9a05a"), x + 16, y + 74, 60)
        ribbon = "#8fa9a4"
        bow = path(smooth([(0, 0), (-60, -40), (-84, -8), (-58, 24)]), ribbon) + path(smooth([(0, 0), (60, -36), (86, -4), (58, 26)]), dark(ribbon, .1))
        bow += path("M-6 4 Q-40 60 -66 104 L-42 112 Q-14 70 6 8Z", dark(ribbon, .16)) + path("M4 4 Q34 62 58 116 L36 118 Q10 66 -4 8Z", ribbon)
        bow += path("M-14 -4 Q-44 -22 -62 -12 M14 -4 Q44 -20 64 -8", stroke=light(ribbon, .5), width=5) + oval(0, 2, 17, 15, light(ribbon, .15))
        s.add(bow, x, y + 122, 140)
    return s


def robins():
    """Robins on the boughs of a cherry in flower."""
    s = Sheet(34, "#c3d3cf")
    r = s.rng
    bark = "#84634d"
    rows = [(0, 432), (1000, 890), (0, 1348), (1000, 1806)]
    curve = lambda t: 70 * math.sin(2 * math.pi * t) + 24 * math.sin(4 * math.pi * t + 1)
    s.layer(.1, 5, .15, .5)
    for x, y in rows:
        for k in range(6):
            s.add(sprig(r, 170, "#a9c0b6", 4, 66, bend=20), x + 180 + 340 * k, y - 230 + 60 * (k % 2), 260, r.uniform(-60, -10))
    s.layer(.24, 9)
    for x, y in rows:
        points = [(W * t / 14 - 1000, curve(t / 14)) for t in range(-1, 16)]
        bough = smooth(points, False)
        s.add(path(bough, stroke=dark(bark, .22), width=34) + path(bough, stroke=bark, width=27)
              + path(bough, stroke=light(bark, .3), width=5, extra='stroke-dasharray="90 40 150 60" transform="translate(0 -6)"'), x, y, 1100)
        for k in range(9):
            t = (k + .4) / 9
            up = -1 if k % 2 else 1
            px, py = W * t - 1000, curve(t)
            twig = path("M0 0 Q60 14 128 4", stroke=dark(bark, .1), width=12) + path("M0 0 Q60 14 128 4", stroke=bark, width=8)
            twig += put(leaf(92, 42, "#86a06a", 4, 7), 60, 10, 40) + put(leaf(84, 40, "#99b078", 4, 7), 84, 8, -48) + put(leaf(88, 40, "#7c9762", 4, 7), 126, 4, 8)
            s.add(twig, x + px, y + py, 260, up * r.uniform(34, 58))
    s.layer()
    for i, (x, y) in enumerate(rows):
        for k in range(9):
            t = (k + .4) / 9
            up = -1 if k % 2 else 1
            px, py = W * t - 1000, curve(t)
            for dx, dy, size in ((92, 62, 47), (30, 24, 39), (140, 104, 31)):
                if r.random() < .82:
                    s.add(blossom(r, size, r.choice(["#fbe9e2", "#f4d2cf", "#f8dedb"]), "#c4687a"), x + px + dx, y + py + up * dy, 70, r.uniform(0, 70))
    s.layer(.28, 11)
    for i, (x, y) in enumerate(rows):
        for t, size, flip in ((.21, 236, i % 2 == 0), (.7, 208, i % 2 == 1)):
            s.add(robin(size), x + W * t - 1000, y + curve(t) - size * .6 - 6, 300, flip=flip)
    return s


def moths():
    """Luna moths and moonflowers under the moon."""
    s = Sheet(55, "#474c68")
    r = s.rng
    spots = [(x + 500 * (q % 2), 392 + 436 * q) for q in range(4) for x in (280, 1280)]
    # Stars keep away from the flowers, the moths and the leaves.
    taken = []
    for i, (x, y) in enumerate(spots):
        flip = -1 if i % 4 > 1 else 1
        taken += [((x + dx * flip) % W, y + dy, far) for dx, dy, far in ((-176, -62, 130), (92, -232, 110), (80, 50, 230), (-226, 130, 110), (-190, 20, 110), (-112, -118, 120), (40, -214, 100), (190, -240, 120))]
    s.layer(0, 1, 0, .9)
    for k in range(150):
        x, y, size = r.uniform(0, W), r.uniform(0, H), r.uniform(3, 7)
        s.add(oval(0, 0, size, size, r.choice(["#b9b2a6", "#8d8ba0", "#d9cda4"])), x, y, 10)
    for k in range(16):
        for attempt in range(60):
            x, y = (k % 4) * 500 + r.uniform(0, 500), (k // 4) * 450 + r.uniform(130, 540)
            if all(math.hypot((x - a + W / 2) % W - W / 2, y - b) > far for a, b, far in taken):
                break
        else:
            continue
        taken.append((x, y, 160))
        star = "".join(path(f"M0 {-L} Q3 -3 {L * .8} 0 Q3 3 0 {L} Q-3 3 {-L * .8} 0 Q-3 -3 0 {-L}Z", "#e2cf98", extra=f'transform="rotate({a})"') for a, L in ((0, 27), (45, 13)))
        s.add(star, x, y, 40)
    s.layer(.3, 8, .22)
    for i, (x, y) in enumerate(spots):
        vine = "M-250 258 C-210 120 -250 60 -190 -10 S-70 -160 -20 -200 S180 -240 250 -258"
        s.add(path(vine, stroke="#6c8176", width=10), x, y, 380, flip=i % 4 > 1)
        flip = -1 if i % 4 > 1 else 1
        for dx, dy, turn, size in ((-226, 130, 200, 100), (-206, 20, -20, 88), (-112, -118, 215, 100), (40, -214, 70, 84), (150, -236, -100, 92), (-60, -170, 40, 74)):
            s.add(heart_leaf(size, r.choice(["#64796f", "#708678", "#5a7069"])), x + dx * flip, y + dy, 150, turn if flip > 0 else 180 - turn)
    s.layer(.34, 10)
    for i, (x, y) in enumerate(spots):
        flip = -1 if i % 4 > 1 else 1
        s.add(moonflower(r, 82), x - 176 * flip, y - 62, 110, r.uniform(0, 72))
        s.add(moonflower(r, 60), x + 92 * flip, y - 232, 90, r.uniform(0, 72))
        if i in (1, 3, 4, 6):
            s.add(moth(212, "#b7c19c" if i % 2 else "#adbf9f"), x + 104 * flip, y + 82, 280, r.uniform(-9, 9))
        else:
            moon = path("M52 -92 A104 104 0 1 0 98 44 A84 84 0 0 1 52 -92Z", "#ead9a6")
            moon += path("M34 -84 A92 92 0 0 0 76 64", stroke="#c9b27f", width=9) + oval(-62, 4, 12, 10, "#d3bf8c") + oval(-34, 52, 9, 8, "#d3bf8c") + oval(-42, -44, 7, 6, "#d3bf8c")
            s.add(moon, x + 66 * flip, y + 26, 150, -12 * flip)
    return s


def picnic():
    """A woven check, with clover and ladybugs on some of its pale squares."""
    cream, red = "#f0e5cd", "#b96557"
    n = 12
    w, h = W / n, H / n
    under = '<defs><pattern id="weave" width="10" height="10" patternUnits="userSpaceOnUse"><path d="M0 0 H5 V5 H0Z M5 5 H10 V10 H5Z" fill="#fff4dc" opacity=".13"/><path d="M5 0 H10 V5 H5Z" fill="#5b4a68" opacity=".07"/></pattern></defs>'
    for i in range(0, n, 2):
        under += f'<rect x="{i * w:.2f}" width="{w:.2f}" height="{H}" fill="{red}" opacity=".5"/>'
        under += f'<rect y="{(i - .5) * h:.2f}" width="{W}" height="{h:.2f}" fill="{red}" opacity=".5"/>'
        for a in (.1, .9):
            under += f'<rect x="{(i + 1 + a) * w - 3:.2f}" width="6" height="{H}" fill="{red}" opacity=".22"/><rect y="{(i + .5 + a) * h - 3:.2f}" width="{W}" height="6" fill="{red}" opacity=".22"/>'
    under += f'<rect width="{W}" height="{H}" fill="url(#weave)"/>'
    s = Sheet(44, cream, under)
    r = s.rng
    s.layer(.24, 6)
    for q in range(6):
        for c in range(6):
            x, y = (c * 2 + 1.5) * w, (q * 2 + 1) * h
            which = (c + q * 2) % 3
            if which == 0:
                s.add(trefoil(r, 48, r.choice(["#7d9a58", "#6f8c50"])), x - 20, y + 10, 90, -12)
                s.add(path("M0 0 Q-6 30 -24 58", stroke="#7d9a58", width=6) + put(clover_bloom(44), 0, 0), x + 36, y - 22, 80)
            elif which == 1 and q % 2 == 0:
                s.add(ladybug(66), x, y, 60, r.uniform(-60, 60))
            elif which == 1:
                s.add(trefoil(r, 40, "#8aa562"), x + 4, y - 8, 80, 24)
    return s


def radishes():
    """The kitchen garden in rows, each hung from a string."""
    s = Sheet(17, "#ede3cb")
    r = s.rng
    kinds = [(radish, 168, 60), (carrot, 178, 40), (beet, 160, 60), (carrot, 178, 40)]
    s.layer(.12, 4, .15)
    for q in range(4):
        y = 95 + 470 * q + 26
        line = "M-20 0 " + " ".join(f"Q{250 * k + 105} 26 {250 * k + 230} 0" for k in range(8))
        s.layers[-1]["parts"].append(put(path(line, stroke="#a98a62", width=9) + path(line, stroke="#d6bd92", width=4, extra='stroke-dasharray="9 9"'), 0, y))
        for k in range(8):
            x = 250 * k + 230
            s.add(oval(-9, 1, 13, 9, "#c3a273", 24) + oval(10, 1, 13, 9, "#b39163", -24) + oval(0, 0, 8, 8, "#a07f55"), x, y, 30)
            s.add(oval(0, 0, 8, 8, "#c9a58f") if k % 2 else daisy(r, 25), x, y + 250, 40)
    s.layer()
    for q, (kind, size, drop) in enumerate(kinds):
        y = 95 + 470 * q
        for k in range(8):
            x = 250 * k + 105
            if k % 4 == 3 and q % 2 == 0:
                s.add(pea_pod(158), x, y + 236, 200, -62)
                s.add(pea_pod(118, "#93ac60"), x + 64, y + 330, 160, -100)
            else:
                tint = {radish: ["#b5505f", "#c26a70"], carrot: ["#cb8149", "#c4713f"], beet: ["#8c5270", "#7f4a68"]}[kind]
                s.add(kind(r, size * r.uniform(.95, 1.05), r.choice(tint)), x, y + 278 + r.uniform(-8, 8), 260, r.uniform(-9, 9))
    return s


def shells():
    """Shells and starfish over rows of small waves."""
    ground = "#a9c2b8"
    under = ""
    w, h = W / 10, H / 20
    for q in range(-1, 23):
        for c in range(-1, 11):
            x, y = (c + .5 * (q % 2)) * w + w / 2, q * h
            under += f'<circle cx="{x:.1f}" cy="{y + h:.1f}" r="{w * .56:.1f}" fill="{mix(ground, "#b7cdc1", .5 + .5 * math.sin(q * math.pi / 5) * math.cos(c * math.pi / 5))}"/>'
            for k, o in ((.52, .75), (.38, .5), (.24, .35)):
                under += f'<circle cx="{x:.1f}" cy="{y + h:.1f}" r="{w * k:.1f}" fill="none" stroke="#dbe4d3" stroke-width="6" opacity="{o}"/>'
    s = Sheet(29, ground, under)
    r = s.rng
    spots = [(250 + 500 * c + (250 if q % 2 else 0), 200 + 239 * q) for q in range(8) for c in range(4)]
    # Seaweed on some of them, never two above each other.
    weedy = lambda i: i in (1, 7, 12, 18, 25, 31)
    s.layer(.2, 7)
    for i, (x, y) in enumerate(spots):
        if weedy(i):
            s.add(wrack(190, r.choice(["#7f9670", "#a08463"])), x - 16, y + 88, 230, r.uniform(-16, 16))
        for k in range(3):
            a, b = polar(r.uniform(0, 360), r.uniform(118, 140))
            if all(math.hypot((x + a - c + W / 2) % W - W / 2, y + b - d) > 112 for c, d in spots):
                s.add(oval(0, 0, r.uniform(7, 12), r.uniform(6, 10), r.choice(["#efe4cf", "#d8b79a", "#8ea59b"])), x + a, y + b, 15)
    s.layer(.3, 10)
    for i, (x, y) in enumerate(spots):
        q, c = divmod(i, 4)
        which = (q * 3 + c * 2 + q // 2) % 5
        turn = r.uniform(-32, 32)
        if weedy(i):
            s.add(scallop(112, "#ecd9bf"), x + 74, y + 74, 100, turn)
        elif which in (0, 3):
            s.add(scallop(178, ["#e0a68c", "#e9d3b4", "#cf8f86"][i % 3]), x, y, 140, turn)
        elif which == 1:
            s.add(starfish(r, 196, ["#cc7d5c", "#d9a466"][i % 2]), x, y, 160, turn)
        elif which == 2:
            s.add(whelk(172, ["#dcbf98", "#c99b86"][i % 2]), x, y, 170, turn * 1.6)
        else:
            s.add(starfish(r, 128, "#d9a466"), x - 46, y - 28, 100, turn)
            s.add(scallop(104, "#e0a68c"), x + 62, y + 40, 90, turn)
    return s


def meadow():
    """A meadow growing up from the chair rail, under hills and an evening sky."""
    under = '<defs><linearGradient id="sky" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#b9cdc9"/><stop offset=".42" stop-color="#e3dcc0"/><stop offset=".62" stop-color="#efd9b4"/></linearGradient></defs>'
    under += f'<rect width="{W}" height="{H}" fill="url(#sky)"/>'
    s = Sheet(77, "#e3dcc0", under)
    r = s.rng
    s.layer(.05, 4, .3, .8)
    for x, y, k in ((300, 330, 1.0), (1240, 210, .8), (1690, 520, .62), (820, 560, .5)):
        puff = "".join(oval(a * k, b * k, c * k, d * k, "#f4ead3") for a, b, c, d in ((-130, 20, 90, 42), (-50, -22, 95, 66), (55, -8, 88, 58), (140, 24, 82, 36), (0, 34, 190, 34)))
        s.add(puff, x, y, 260)
    for n, (base, tall, tint, shift) in enumerate(((1130, 95, "#b9c2ab", 0.4), (1260, 100, "#a9b78f", 2.1), (1400, 85, "#97aa78", 4.0))):
        s.layer(.12, 6, .3)
        ridge = lambda x: base - tall * (math.sin(2 * math.pi * x / W + shift) + .5 * math.sin(4 * math.pi * x / W + shift * 2)) / 1.5
        line = "M-40 2200 " + " ".join(f"L{x} {ridge(x):.1f}" for x in range(-40, W + 41, 20)) + f" L{W + 40} 2200Z"
        s.layers[-1]["parts"].append(path(line, tint))
        for k in range(12 + 3 * n):
            x = r.uniform(0, W)
            size = (30 + 13 * n) * r.uniform(.8, 1.3)
            green = dark(tint, r.uniform(.14, .26))
            if r.random() < .35:
                tree = path(smooth([(0, -size * 2.5), (size * .4, -size * 1.2), (size * .3, 0), (-size * .3, 0), (-size * .4, -size * 1.2)]), dark(tint, .3))
            else:
                tree = oval(0, -size * .7, size * .85, size * .75, green) + oval(-size * .6, -size * .4, size * .55, size * .5, green) + oval(size * .55, -size * .42, size * .55, size * .5, dark(green, .07)) + oval(-size * .2, -size * .95, size * .45, size * .36, light(green, .2))
            s.add(tree, x, ridge(x) + size * .15, 140)
    for depth, (tint, low, high, count) in enumerate((("#8fa267", 430, 660, 130), ("#7b9457", 330, 560, 130), ("#688350", 200, 430, 130))):
        s.layer(.2, 7, .2)
        for k in range(count):
            s.add(grass_blade(r.uniform(low, high), r.uniform(-90, 90), mix(tint, light(tint), r.uniform(0, .4))), W * k / count + r.uniform(-9, 9), 2066, 760)
        s.layer(.26, 9)
        if depth == 0:
            for x, tall in ((130, 1120), (560, 960), (1010, 1190), (1480, 1010), (1830, 900)):
                s.add(umbel(r, tall), x, 2066, 1300, r.uniform(-3, 3))
        elif depth == 1:
            for k, (x, tall) in enumerate(((330, 800), (790, 720), (1250, 830), (1700, 700))):
                s.add(bellflower(r, tall, "#8391b4" if k % 2 else "#9688ae"), x, 2066, 900, r.uniform(-4, 4))
            for x, tall in ((40, 690), (680, 820), (1130, 640), (1590, 800)):
                stem = path(f"M0 0 Q26 {-tall * .5:.0f} 0 {-tall}", stroke="#6f8a50", width=11)
                s.add(stem + put(poppy(r, 104), 0, -tall), x, 2066, 960, r.uniform(-4, 4))
        else:
            for x, tall in ((190, 470), (450, 560), (905, 500), (1385, 540), (1800, 480)):
                s.add(path(f"M0 0 Q-20 {-tall * .5:.0f} 0 {-tall}", stroke="#5f7a48", width=10) + put(daisy(r, 74), 0, -tall), x, 2066, 660, r.uniform(-5, 5))
            for x, tall in ((580, 370), (1010, 340), (1530, 390), (1940, 330)):
                s.add(path(f"M0 0 Q12 {-tall * .5:.0f} 0 {-tall}", stroke="#5f7a48", width=10) + put(poppy(r, 78, "#cf6f50"), 0, -tall), x, 2066, 520, r.uniform(-5, 5))
    s.layer(.24, 14)
    for x, y, size, turn, tint in ((420, 860, 150, 24, "#d58f57"), (1320, 700, 118, -28, "#e0b56a"), (1690, 960, 132, 16, "#d58f57"), (860, 780, 96, -14, "#e0b56a")):
        s.add(butterfly(size, tint), x, y, 150, turn)
    return s


def ferns():
    """The floor of the wood: fronds over fronds, with snails and small white flowers."""
    s = Sheet(61, "#44604c", "", True)
    r = s.rng
    s.layer(.3, 8, .1, .75)
    for q in range(5):
        for c in range(5):
            s.add(fern(470, "#507058", 17, r.uniform(-40, 40)), c * 400 + 200 * (q % 2), q * 414 + 160, 520, -90 + r.uniform(-50, 50))
    s.layer(.38, 11, .16)
    for q in range(4):
        for c in range(4):
            x, y = c * 500 + 250 * (q % 2) + 100, q * 517.5 + 330
            for turn in (-140, -40, -112, -70):
                s.add(fern(r.uniform(350, 420), r.choice(["#67875f", "#729266", "#5f805c"]), 16, (turn + 90) * .7), x, y, 520, turn + r.uniform(-7, 7))
    s.layer(.36, 10, .24)
    for q in range(4):
        for c in range(4):
            x, y = c * 500 + 250 * (q % 2) + 100, q * 517.5 + 330
            s.add(fern(r.uniform(270, 310), "#8ca873", 14, r.choice((-26, 26))), x, y, 360, -90 + r.uniform(-9, 9))
            if (q * 3 + c) % 4 < 2:
                s.add(fiddlehead(r.uniform(140, 200), "#9bb27a"), x + 74, y + 26, 220, 12)
            if (q + c * 3) % 4 in (1, 2):
                s.add(fiddlehead(r.uniform(100, 140), "#a9bd86"), x - 58, y + 28, 160, -10, flip=True)
    s.layer(.36, 8)
    for q in range(4):
        for c in range(4):
            x, y = c * 500 + 250 * (q % 2) + 100, q * 517.5 + 330
            if (q + c * 2) % 4 == 0:
                s.add(snail(150), x + 6, y + 44, 130, -4, flip=c % 2 == 1)
            elif (q + c) % 2:
                for dx, dy, size in ((-34, 34, 36), (22, 52, 44), (66, 12, 30)):
                    s.add(petals(r, 6, size, size * .66, "#eee9d6", "#d8dcae") + daisy(r, size * .3, "#e3bd62"), x + dx, y + dy, 60, r.uniform(0, 60))
            else:
                s.add(moss(r, 210, "#7f9458"), x + 6, y + 82, 150)
                s.add(toadstool(r, 112, "#c39a68", -8, False), x - 26, y + 74, 150)
                s.add(toadstool(r, 80, "#b9876a", 12, False), x + 46, y + 72, 110)
    return s


PAPERS = {
    "toadstools": toadstools, "strawberries": strawberries, "bumblebees": bumblebees, "acorns": acorns,
    "roses": roses, "robins": robins, "moths": moths, "picnic": picnic, "radishes": radishes,
    "shells": shells, "ferns": ferns, "meadow": meadow,
}


def make(name):
    picture = Image.fromarray((finish(PAPERS[name]()) * 255).round().astype(np.uint8))
    picture.save(OUT / f"{name}.jpg", quality=92, subsampling=0)


def corners(size, reach):
    """A soft-edged mask for a small square of paper."""
    big = Image.new("L", (size * 4, size * 4), 0)
    ImageDraw.Draw(big).rounded_rectangle((8, 8, size * 4 - 9, size * 4 - 9), reach * 4, fill=255)
    return big.resize((size, size), Image.LANCZOS)


def samples():
    """One row of small squares for the build bar, in the order of the list of papers."""
    names = list(json.loads((ROOT / "data/wallpapers.json").read_text()))
    row = Image.new("RGBA", (SAMPLE * len(names), SAMPLE))
    for i, name in enumerate(names):
        x, y, span = VIEWS.get(name, (0, 0, 1024))
        part = Image.open(OUT / f"{name}.jpg")
        part = part.crop((x, y, x + span, y + span)).resize((SAMPLE, SAMPLE), Image.LANCZOS).convert("RGBA")
        part.putalpha(corners(SAMPLE, 12))
        row.paste(part, (i * SAMPLE, 0))
    row.save(ROOT / "assets/ui/wallpapers.png")


def roll():
    """The picture on the Walls tab: a half-open roll of strawberry paper."""
    s = 1000
    r = random.Random(2)
    paper = "#efe3c4"
    sheet_d = smooth([(230, 250), (500, 262), (770, 250), (778, 560), (766, 838), (640, 862), (500, 838), (350, 866), (232, 842), (222, 560)])
    motif = ""
    for x, y, t, k in ((345, 420, -14, 1.0), (640, 470, 12, 1.0), (470, 640, 4, 1.0), (330, 760, 16, .8), (690, 730, -10, .85)):
        motif += put(strawberry_leaf(r, 84, "#6f8e4c"), x + 26, y - 26, -50 + t) + put(strawberry(r, 128 * k), x, y - 20, t)
    out = path(sheet_d, dark(paper, .4), dark(paper, .55), 26) + path(sheet_d, paper)
    out += within(sheet_d, motif + f'<rect x="200" y="235" width="620" height="100" fill="{PLUM}" opacity=".28"/><rect x="700" y="200" width="200" height="800" fill="{PLUM}" opacity=".12"/>')
    tube = smooth([(200, 145), (500, 138), (800, 145), (826, 215), (800, 292), (500, 300), (200, 292), (176, 215)])
    out += path(tube, dark("#c1665a", .3), dark("#c1665a", .5), 26) + path(tube, "#c1665a")
    out += within(tube, f'<rect x="100" y="230" width="800" height="100" fill="{PLUM}" opacity=".32"/>' + path("M215 178 H770", stroke=light("#c1665a", .5), width=16)
                  + "".join(path(f"M{x} 130 q26 80 0 180", stroke=light("#c1665a", .25), width=9) for x in (290, 390, 490, 590, 690)))
    out += oval(806, 217, 32, 72, light(paper, .2)) + oval(808, 217, 20, 47, dark(paper, .3)) + oval(809, 219, 10, 26, dark(paper, .6))
    svg = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="120 100 780 800" width="192" height="192">{out}</svg>'
    (ROOT / "assets/ui/wallpaper_roll.png").write_bytes(bytes(resvg_py.svg_to_bytes(svg_string=svg)))


# Where the sample of a paper is cut from, when the upper left quarter does not show it best.
VIEWS = {"meadow": (340, 900, 1140), "picnic": (0, 0, 1024), "moths": (820, 0, 1024), "roses": (300, 20, 1024)}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    with ProcessPoolExecutor() as pool:
        list(pool.map(make, sys.argv[1:] or PAPERS))
    samples()
    roll()


if __name__ == "__main__":
    main()
