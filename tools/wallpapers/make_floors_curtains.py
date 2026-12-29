#!/usr/bin/env python3
"""Draws the floors and the curtain cloth of the cottage, and their samples for the build bar.

  pip install resvg-py numpy pillow scipy
  python3 tools/wallpapers/make_floors_curtains.py [NAME ...]

A floor is 4 by 3 units and repeats, so it lies in the room four times. Cloth repeats too, every
.62 units. Names and prices are in data/floors.json and data/curtains.json.
"""
import json
import math
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates

import make_wallpapers as wall
from make_wallpapers import H, ROOT, SAMPLE, W, Sheet, corners
from motifs import *

UNIT = 512
ACROSS, DOWN = 4, 3
SHAPE = (DOWN * UNIT, ACROSS * UNIT)
# Where each spot of the floor is, in units.
Y, X = [(a + .5) / UNIT for a in np.mgrid[0:SHAPE[0], 0:SHAPE[1]].astype(np.float32)]
PLUM_SHADE = np.array([.62, .52, .62], np.float32)


def tint(color):
    return np.array(rgb(color), np.float32) / 255


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def blend(a, b, share):
    share = np.asarray(share)[..., None]
    return a + (b - a) * share


def soft(seed, down, across):
    """Soft noise from about -1 to 1 that repeats at the edges."""
    grid = np.random.default_rng(seed).standard_normal(SHAPE).astype(np.float32)
    smooth_ = gaussian_filter(grid, (down, across), mode="wrap")
    return np.clip(smooth_ / (smooth_.std() * 2.4), -1.3, 1.3)


def luck(seed, *numbers):
    """A number from 0 to 1 for every whole number or group of them, the same all over one tile."""
    table = np.random.default_rng(seed).random(4099).astype(np.float32)
    key = 0
    for i, n in enumerate(numbers):
        key = key * 131 + n.astype(np.int64) * (i * 2 + 1) + 17
    return table[key % 4099]


def pick(colors, share):
    return np.stack([tint(c) for c in colors])[np.minimum((share * len(colors)).astype(int), len(colors) - 1)]


def lit(picture, height, strength):
    """Light from the upper left along every edge, warm where it falls and plum where it does not."""
    slope = (np.roll(height, -2, 0) - np.roll(height, 2, 0)) * .6 + (np.roll(height, -2, 1) - np.roll(height, 2, 1))
    slope = np.clip(slope * strength, -1, 1)
    picture = blend(picture, np.minimum(picture * 1.22 + .05, 1), np.clip(slope, 0, 1))
    return blend(picture, picture * PLUM_SHADE, np.clip(-slope, 0, 1))


def grain(seed, turned=False):
    """Long streaks of wood, down the picture or across it."""
    a, b = soft(seed, 90, 2.4), soft(seed + 1, 40, 1.0)
    streaks = .62 * a + .38 * b
    if turned:
        c, d = soft(seed + 2, 2.4, 90), soft(seed + 3, 1.0, 40)
        streaks = .62 * c + .38 * d
    return streaks


def done(picture, seed=9):
    wobble = [soft(seed + 5, 22, 22) * 1.6, soft(seed + 6, 22, 22) * 1.6]
    rows, columns = np.mgrid[0:SHAPE[0], 0:SHAPE[1]].astype(np.float32)
    where = [rows + wobble[0], columns + wobble[1]]
    picture = np.stack([map_coordinates(picture[..., i], where, order=1, mode="grid-wrap") for i in range(3)], -1)
    brushed = 1 + .035 * soft(seed, 60, 60) + .02 * soft(seed + 1, 3, 14) + .012 * soft(seed + 2, 1, 1)
    return np.clip(picture * brushed[..., None], 0, 1)


def planks(wide, long, seed):
    """Boards that run down the picture: the number of each, how far from its edges, and its ends."""
    column = np.floor(X / wide)
    along = Y + np.floor(luck(seed, column) * 8) / 8 * long
    row = np.floor(along / long) % round(DOWN / long)
    side = wide / 2 - np.abs(X - (column + .5) * wide)
    end = long / 2 - np.abs(along % long - long / 2)
    return column, row, side, end


# --- Floors -------------------------------------------------------------------------------

def whitewashed():
    column, row, side, end = planks(.25, 1.5, 3)
    edge = np.minimum(side, end)
    streaks = grain(20)
    wood = pick(["#b98f62", "#a98257", "#c49a6c"], luck(4, column, row)) * (1 + .16 * streaks)[..., None]
    paint = pick(["#d9cfb9", "#d0c7b3", "#dfd5bf", "#cac3b1"], luck(5, column, row)) * (1 + .05 * streaks)[..., None]
    # Worn through along the edges and wherever feet go most.
    worn = .55 * streaks + .75 * soft(30, 40, 26) + .9 * step(.03, .0, edge) - .62
    picture = blend(paint, wood, .85 * step(.0, .3, worn))
    picture = lit(picture, step(.0, .016, edge), 1.0)
    picture = blend(picture, tint("#6d5546"), step(.0065, .002, edge) * .9)
    for a in (-.075, .075):
        nail = np.hypot(X - (column + .5) * .25 - a, end - .045)
        picture = blend(picture, tint("#74665f"), step(.0105, .0075, nail))
        picture = blend(picture, tint("#c9bfae"), step(.005, .002, np.hypot(X - (column + .5) * .25 - a + .003, end - .042)) * .6)
    return done(picture)


def herringbone():
    # On the diagonal, so that every block lies at 45 degrees. Four blocks wide is one block long.
    w = .25 / math.sqrt(2)
    n = 4
    u, v = (X + Y) / math.sqrt(2) / w, (X - Y) / math.sqrt(2) / w
    i, j = np.floor(u), np.floor(v)
    k = (i - j) % (2 * n)
    flat = k < n
    # The first square of the block that this one belongs to.
    start_u, start_v = np.where(flat, i - k, i), np.where(flat, j, j - (2 * n - 1 - k))
    long = np.where(flat, u - start_u, v - start_v) * w
    across = np.where(flat, v - start_v, u - start_u) * w
    edge = np.minimum(np.minimum(long, n * w - long), np.minimum(across, w - across))
    middle_u, middle_v = start_u + np.where(flat, n / 2, .5), start_v + np.where(flat, .5, n / 2)
    middle_x, middle_y = (middle_u + middle_v) / math.sqrt(2) * w, (middle_u - middle_v) / math.sqrt(2) * w
    a, b = np.round(middle_x * 16) % (ACROSS * 16), np.round(middle_y * 16) % (DOWN * 16)
    chance = luck(6, a, b)
    # Grain follows each block. It is drawn straight and looked up along the block.
    straight = grain(40)
    shift = np.floor(luck(7, a, b) * 1900)
    rows = ((long * UNIT + shift) % SHAPE[0]).astype(int)
    columns = ((across * UNIT + shift * 1.7) % SHAPE[1]).astype(int)
    streaks = straight[rows, columns]
    picture = pick(["#b57f4c", "#a87244", "#c08d59", "#9c683f", "#b98453"], chance)
    picture = picture * (1 + .17 * streaks + .07 * soft(33, 30, 30))[..., None]
    picture = lit(picture, step(.0, .014, edge), 1.1)
    return done(blend(picture, tint("#59392a"), step(.0055, .0015, edge) * .92))


def checks():
    column, row, side, end = planks(.25, 1.5, 8)
    boards = np.minimum(side, end)
    streaks = grain(50)
    size = .5
    a, b = X / size + Y / size, X / size - Y / size
    i, j = np.floor(a), np.floor(b)
    inside = np.minimum(.5 - np.abs(a - i - .5), .5 - np.abs(b - j - .5)) * size / math.sqrt(2)
    middle_x, middle_y = (i + j + 1) / 2 * size, (i - j) / 2 * size
    chance = luck(9, np.round(middle_x * 8) % (ACROSS * 8), np.round(middle_y * 8) % (DOWN * 8))
    dark_ = ((i + j) % 2) == 0
    cream = pick(["#eadfc4", "#e6d9bc", "#eee4cb"], chance)
    sage = pick(["#7f9c86", "#76937e", "#88a48c"], chance)
    picture = np.where(dark_[..., None], sage, cream) * (1 + .055 * streaks)[..., None]
    wood = tint("#b0845a") * (1 + .17 * streaks)[..., None]
    worn = .62 * streaks + .7 * soft(52, 34, 30) + .55 * step(.02, .0, boards) + .3 * step(.012, .0, inside) - .82
    picture = blend(picture, wood, .85 * step(.0, .28, worn))
    # A line of darker paint where two checks meet.
    picture = blend(picture, tint("#5f7a68"), .55 * step(.0085, .004, inside))
    picture = lit(picture, step(.0, .012, boards), .7)
    return done(blend(picture, tint("#62503f"), step(.005, .0015, boards) * .8))


def tiles():
    wide, high = ACROSS / 12, DOWN / 10
    best, second = np.full(SHAPE, 9., np.float32), np.full(SHAPE, 9., np.float32)
    which = np.zeros(SHAPE, np.int64)
    # Six-sided tiles are all the places that are nearest to one middle.
    for r in range(-1, 12):
        for shift in (0,):
            c = np.floor(X / wide - .5 * (r % 2))
            for dc in (0, 1):
                mx, my = (c + dc + .5 * (r % 2)) * wide, r * high
                far = np.hypot(X - mx, (Y - my) * (wide * math.sqrt(3) / 2 / high))
                closer = far < best
                second = np.where(closer, best, np.minimum(second, far))
                which = np.where(closer, ((c + dc) % 12) * 100 + (r % 10), which)
                best = np.where(closer, far, best)
    edge = (second - best) / 2
    chance = luck(11, which)
    picture = pick(["#c17a56", "#b56c4b", "#cc8963", "#a96447", "#c4805e", "#d09470"], chance)
    picture = picture * (1 + .07 * soft(60, 34, 34) + .05 * soft(61, 5, 5))[..., None]
    # Fired darker towards the rim, with a few pale scuffs.
    picture = picture * (1 - .16 * step(.05, .012, edge))[..., None]
    picture = blend(picture, tint("#e2b490"), .5 * step(.75, 1.1, soft(62, 7, 12)))
    picture = lit(picture, step(.004, .026, edge), 1.5)
    grout = tint("#cbb497") * (1 + .1 * soft(63, 3, 3))[..., None]
    return done(blend(picture, grout * .86, step(.0115, .0075, edge)))


def flagstones():
    r = np.random.default_rng(14)
    nx, ny = 8, 6
    spots = [((c + .5 + r.uniform(-.34, .34)) * ACROSS / nx, (q + .5 + r.uniform(-.34, .34)) * DOWN / ny, q * nx + c) for q in range(ny) for c in range(nx)]
    wx, wy = X + .012 * soft(70, 26, 26), Y + .012 * soft(71, 26, 26)
    best, second = np.full(SHAPE, 9., np.float32), np.full(SHAPE, 9., np.float32)
    near = [np.zeros(SHAPE, np.float32) for _ in range(4)]
    which = np.zeros(SHAPE, np.int64)
    for mx, my, n in spots:
        for ox in (-ACROSS, 0, ACROSS):
            for oy in (-DOWN, 0, DOWN):
                if not (-.9 < mx + ox < ACROSS + .9 and -.9 < my + oy < DOWN + .9):
                    continue
                far = np.hypot(wx - mx - ox, wy - my - oy)
                closer, next_ = far < best, far < second
                near[2] = np.where(closer, near[0], np.where(next_, mx + ox, near[2]))
                near[3] = np.where(closer, near[1], np.where(next_, my + oy, near[3]))
                second = np.where(closer, best, np.where(next_, far, second))
                near[0], near[1] = np.where(closer, mx + ox, near[0]), np.where(closer, my + oy, near[1])
                which = np.where(closer, n, which)
                best = np.where(closer, far, best)
    apart = np.hypot(near[0] - near[2], near[1] - near[3])
    edge = (second ** 2 - best ** 2) / (2 * np.maximum(apart, .05))
    chance = luck(15, which)
    picture = pick(["#a9a49b", "#b7afa1", "#989a98", "#bdb3a0", "#a39c98", "#8f9390"], chance)
    picture = picture * (1 + .09 * soft(72, 40, 40) + .06 * soft(73, 6, 6))[..., None]
    # Layers in the stone, and lichen.
    layers = np.sin((wx * np.cos(chance * 6.3) + wy * np.sin(chance * 6.3)) * 34 + 3 * soft(74, 40, 40))
    picture = picture * (1 + .035 * step(.55, .95, layers) - .04 * step(-.5, -.95, layers))[..., None]
    picture = blend(picture, tint("#c9c3a4"), .45 * step(.8, 1.1, soft(75, 9, 9)))
    height = step(.008, .04, edge) + .05 * soft(76, 8, 8)
    picture = lit(picture, height, 1.7)
    gap = step(.0165, .0105, edge + .003 * soft(77, 5, 5))
    sand = tint("#8a7863") * (1 + .14 * soft(78, 2, 2))[..., None]
    moss_ = tint("#7d9150") * (1 + .2 * soft(79, 3, 3))[..., None]
    picture = blend(picture, blend(sand, moss_, step(.0, .5, soft(80, 30, 30))), gap)
    return done(picture)


def rushes():
    # Squares of plaited rush, sewn together with twine, turned a quarter each time.
    size = .5
    i, j = np.floor(X / size), np.floor(Y / size)
    turned = (i + j) % 2 == 0
    u = np.where(turned, X - i * size, Y - j * size)
    v = np.where(turned, Y - j * size, X - i * size)
    strand = size / 8
    s = np.floor(u / strand)
    inside = u / strand - s
    # Each braid is two rows of slanting stalks that meet in the middle.
    slant = v / (strand * .82) + np.abs(inside - .5) * 1.25 * 2 * .8
    stalk = np.floor(slant)
    t = slant - stalk
    side = inside > .5
    chance = luck(17, i * 8 + s, j * 40 + stalk + side * 20)
    picture = pick(["#d3b67c", "#c6a86c", "#dcc28c", "#b99a5f", "#ccb27e", "#bfa970"], chance)
    fibre = np.sin((v * np.where(side, 1, -1) + u * 1.9) * 520 + chance * 9)
    picture = picture * (1 + .05 * fibre + .07 * soft(85, 40, 40))[..., None]
    height = np.sqrt(np.clip(1 - (2 * t - 1) ** 2, 0, 1)) * np.sqrt(np.clip(1 - np.abs(4 * np.abs(inside - .5) - 1) ** 2.6, 0, 1))
    picture = picture * (.58 + .5 * height)[..., None]
    picture = lit(picture, height, .8)
    seam = np.minimum(size / 2 - np.abs(X - (i + .5) * size), size / 2 - np.abs(Y - (j + .5) * size))
    along = np.where(size / 2 - np.abs(X - (i + .5) * size) < size / 2 - np.abs(Y - (j + .5) * size), Y, X)
    picture = picture * (1 - .45 * step(.016, .004, seam))[..., None]
    stitch = step(.0105, .007, seam) * step(.28, .36, np.abs((along * 16) % 1 - .5) * -1 + .85)
    return done(blend(picture, tint("#8c5a45"), .9 * stitch))


# --- Cloth --------------------------------------------------------------------------------

def threads(a, b, share=.1):
    return (f'<defs><pattern id="weave" width="20" height="20" patternUnits="userSpaceOnUse"><path d="M0 0 H10 V10 H0Z M10 10 H20 V20 H10Z" fill="{a}" opacity="{share}"/>'
            f'<path d="M10 0 H20 V10 H10Z" fill="{b}" opacity="{share * .6}"/></pattern></defs>', f'<rect width="{W}" height="{H}" fill="url(#weave)"/>')


def cloth(seed, ground, under=""):
    pattern, over = threads("#fff6e0", "#5b4a68")
    return Sheet(seed, ground, pattern + under + over, True)


def linen():
    r = random.Random(3)
    under = "".join(f'<rect y="{r.uniform(0, H):.0f}" x="{r.uniform(-200, W):.0f}" width="{r.uniform(200, 900):.0f}" height="{r.uniform(5, 11):.0f}" fill="{r.choice(["#fff8e6", "#cdbd9d"])}" opacity=".5"/>' for _ in range(90))
    under += "".join(f'<rect x="{r.uniform(0, W):.0f}" y="{r.uniform(-200, H):.0f}" height="{r.uniform(200, 900):.0f}" width="{r.uniform(5, 11):.0f}" fill="{r.choice(["#fff8e6", "#cdbd9d"])}" opacity=".5"/>' for _ in range(90))
    s = cloth(1, "#eadfc6", under)
    # Small embroidered sprays, white on white but for their hearts.
    s.layer(.2, 6, .3)
    for q in range(4):
        for c in range(4):
            x, y = 250 + 500 * c + 250 * (q % 2), H * (q + .5) / 4
            for turn in (-150, -30, 90):
                s.add(leaf(92, 40, "#cdbf98", 0), x, y, 110, turn + 12 * (-1) ** (q + c))
            s.add(daisy(s.rng, 50, "#fffaf0", "#d9a860"), x, y, 60)
    return s


def picnic():
    cream, red, n = "#f3e8d0", "#c05a4c", 8
    under = ""
    for i in range(0, n, 2):
        under += f'<rect x="{i * W / n}" width="{W / n}" height="{H}" fill="{red}" opacity=".52"/><rect y="{i * H / n}" width="{W}" height="{H / n}" fill="{red}" opacity=".52"/>'
        for a in (.12, .88):
            under += f'<rect x="{(i + 1 + a) * W / n - 5}" width="10" height="{H}" fill="{red}" opacity=".3"/><rect y="{(i + 1 + a) * H / n - 5}" width="{W}" height="10" fill="{red}" opacity=".3"/>'
    return cloth(2, cream, under)


def leaves():
    s = cloth(3, "#efe5cb")
    r = s.rng
    for layer, tints in enumerate((["#c3cba2", "#cbd0aa"], ["#7f9c5f", "#6d8c57", "#93a869"])):
        s.layer(.12 if not layer else .22, 6, .3)
        for q in range(4):
            for c in range(3):
                x = (c + .25 + .5 * (q % 2) + .5 * layer) * W / 3
                y = (q + .2 + .5 * layer) * H / 4
                s.add(sprig(r, 390, r.choice(tints), 4, 118, bend=24 * (-1) ** (q + c)), x, y + 190, 480, -90 + 26 * (-1) ** (c + q + layer))
    s.layer(.2, 6)
    for q in range(4):
        for c in range(3):
            x, y = (c + .72 + .5 * (q % 2)) * W / 3, (q + .5) * H / 4
            for dx, dy in ((-26, 0), (24, 12), (0, -32)):
                s.add(oval(0, 0, 23, 23, "#c9705a") + oval(-7, -8, 6, 5, "#f0c3a6"), x + dx, y + dy, 30)
    return s


def berries():
    cream, pink = "#f4ead4", "#dba59c"
    under = ""
    for i in range(4):
        x = i * W / 4
        under += f'<rect x="{x}" width="{W / 8}" height="{H}" fill="{pink}" opacity=".85"/>'
        for a, w, c in ((-26, 9, "#b9606a"), (W / 8 + 17, 9, "#b9606a"), (16, 6, "#f8e6d8"), (W / 8 - 22, 6, "#f8e6d8")):
            under += f'<rect x="{x + a}" width="{w}" height="{H}" fill="{c}"/>'
    s = cloth(4, cream, under)
    r = s.rng
    s.layer(.26, 8)
    for i in range(4):
        for q in range(4):
            x, y = (i + .75) * W / 4, (q + .5 + .5 * (i % 2)) * H / 4
            s.add(strawberry_leaf(r, 100, "#7a9a58"), x + 26, y - 74, 130, 30 + 40 * (q % 2))
            s.add(strawberry(r, 176, "#c44a42"), x, y - 10, 150, r.uniform(-15, 15))
    return s


def sea():
    ground = "#7fa9b5"
    under = ""
    for q in range(8):
        y = (q + .5) * H / 8
        wave = f"M-250 {y}" + "".join(f" q{W / 16} {-46 if k % 2 else 46} {W / 8} 0" for k in range(11))
        under += path(wave, stroke="#e9f0e4" if q % 2 else "#5f8d9f", width=17 if q % 2 else 26)
        under += path(wave, stroke="#a8c8c9" if q % 2 else "#94bac0", width=6, extra='transform="translate(0 24)"')
    s = cloth(5, ground, under)
    s.layer(.26, 8)
    for q in range(4):
        for c in range(2):
            x, y = (c + .25 + .5 * (q % 2)) * W / 2, (q + .5) * H / 4
            s.add(scallop(168, "#f1dfc4") if (q + c) % 2 else starfish(s.rng, 172, "#e0a27c"), x, y, 140, 24 * (-1) ** (q + c))
    return s


def stars():
    s = cloth(6, "#3f4a72")
    r = s.rng
    five = lambda big: "M" + " L".join(f"{a:.1f} {b:.1f}" for a, b in (polar(-90 + 36 * k, big if k % 2 == 0 else big * .5) for k in range(10))) + "Z"
    s.layer(0, 1, 0, .8)
    for _ in range(70):
        size = r.uniform(5, 11)
        s.add(oval(0, 0, size, size, r.choice(["#8f97bb", "#c9c2b4", "#717aa3"])), r.uniform(0, W), r.uniform(0, H), 14)
    s.layer(.34, 8)
    for q in range(4):
        for c in range(4):
            x, y = (c + .25 + .5 * (q % 2)) * W / 4 + r.uniform(-26, 26), (q + .5) * H / 4 + r.uniform(-30, 30)
            if (q * 4 + c) % 8 == 2:
                s.add(path("M46 -88 A98 98 0 1 0 46 88 A78 78 0 1 1 46 -88Z", "#f1dc9e", "#f1dc9e", 8), x, y, 130, -18)
            else:
                s.add(path(five(r.uniform(52, 80)), "#ecc873", "#ecc873", 12), x, y, 100, r.uniform(-20, 20))
    return s


FLOORS = {"whitewashed": whitewashed, "herringbone": herringbone, "checks": checks, "tiles": tiles, "flagstones": flagstones, "rushes": rushes}
CLOTHS = {"linen": linen, "gingham": picnic, "leaves": leaves, "berries": berries, "sea": sea, "stars": stars}


def make(name):
    folder = ROOT / "assets" / ("floors" if name in FLOORS else "curtains")
    folder.mkdir(parents=True, exist_ok=True)
    if name in FLOORS:
        picture = FLOORS[name]()
    else:
        picture = wall.finish(CLOTHS[name](), repeats=True)
    image = Image.fromarray((picture * 255).round().astype(np.uint8))
    if name in CLOTHS:
        image = image.resize((1024, 1024), Image.LANCZOS)
    image.save(folder / f"{name}.jpg", quality=92, subsampling=0)


def samples(kind, span):
    names = list(json.loads((ROOT / f"data/{kind}.json").read_text()))
    row = Image.new("RGBA", (SAMPLE * len(names), SAMPLE))
    for i, name in enumerate(names):
        part = Image.open(ROOT / f"assets/{kind}/{name}.jpg").crop((0, 0, span, span)).resize((SAMPLE, SAMPLE), Image.LANCZOS).convert("RGBA")
        part.putalpha(corners(SAMPLE, 12))
        row.paste(part, (i * SAMPLE, 0))
    row.save(ROOT / f"assets/ui/{kind}.png")


if __name__ == "__main__":
    with ProcessPoolExecutor(3) as pool:
        list(pool.map(make, sys.argv[1:] or [*FLOORS, *CLOTHS]))
    samples("floors", 512)
    samples("curtains", 700)
