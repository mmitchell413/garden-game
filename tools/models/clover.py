"""Clover, a round bluebird in a red neckerchief with a daisy behind her crest. Local forward is +Z.

Her body, head and wing are separate models without bones, which src/world/songbird.gd poses. The feathers
on her body and head are the locks of coats.py, laid short and broad like shingles.
Run it like zen.py.
"""
import sys
from math import cos, pi, sin, tau
from pathlib import Path

import bpy  # noqa: F401  Loads the modules below.
from mathutils import Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
from coats import Locks, clump, raise_locks  # noqa: E402
from junior import egg  # noqa: E402
from kit.core import mix, smooth  # noqa: E402
from kit.stone import creases, fuse  # noqa: E402
from pets import Flesh, Skin, turned  # noqa: E402

FOLDER = Path(__file__).resolve().parents[2] / "assets/models/wildlife"

# Read by the shader: paint with fine barbs along each feather, an eye that can blink, and plain paint.
FEATHER, EYE, PLAIN = (78, 0), (79, 0), (73, 0)
BLUE, SKY, NAVY = (.235, .500, .655), (.420, .715, .800), (.195, .300, .475)
ORANGE, CREAM = (.930, .565, .240), (.985, .905, .760)
RED, DARK_RED, THREAD = (.745, .245, .195), (.520, .140, .130), (.985, .870, .700)
LEG, GOLD = (.800, .460, .190), (.985, .680, .220)


def times(color, k):
    return tuple(min(1, c * k) for c in color)


def feathered(skin, parts, voxel, triangles, lie, wide, color, relief, long=2.1, reach=.12, wash=None):
    """One skin over the balls, covered in short round feathers. "color" gets a place and which way it faces."""
    points, faces, ways = fuse([(c, r, s) for _, c, r, s in parts], voxel, triangles, 0.0, 1)
    light = creases(points, faces, ways, reach)
    coat = Locks(points, ways, [lie(p, n) for p, n in zip(points, ways)], [wide(p) for p in points], long)
    which, height, shine, spots = coat.lay(points, ways)
    raised, lit = raise_locks(points, faces, ways, height, [relief(p) for p in points])
    base = len(skin.rows["POSITION"])
    for i, p in enumerate(points):
        k = which[i]
        along = float(spots[i][1] / coat.long_of[k])
        # A feather has one color of its own, and a paler lip at its round end.
        root = Vector(coat.root[k]) + Vector(coat.lie[k]) * coat.long_of[k] * .3
        tone = mix(color(p, ways[i]), color(root, Vector(coat.up[k])), .70)
        if wash:
            tone = wash(p, tone)
        tone = mix(tone, mix(tone, (1, .97, .90), .30), smooth(.62, .92, along))
        shade = (.66 + .34 * light[i]) * (.72 + .30 * float(shine[i])) * (.95 + .10 * float(coat.tone[k]))
        skin.point(raised[i], lit[i], times(tone, shade), FEATHER, tuple(spots[i] * .8), {"bird": 1})
    skin.faces += [tuple(base + i for i in f) for f in faces]
    return BVHTree.FromPolygons(points, faces)


def quill(color, tip=None):
    """The paint of a long feather: a pale shaft, a darker root and a soft pale edge."""
    def paint(t, u):
        tone = mix(times(color, .66), color, smooth(0, .45, t))
        tone = mix(tone, tip or times(color, 1.22), .75 * smooth(.70, 1, t))
        tone = mix(tone, times(color, 1.35), .55 * smooth(.16, .05, abs(u)) + .45 * smooth(.72, .95, abs(u)))
        return tone, FEATHER
    return paint


def between(skin, a, b, wide, paint, out, **more):
    a, b = Vector(a), Vector(b)
    clump(skin, "bird", a, b - a, out, (b - a).length, wide, paint, **more)


def new():
    return Skin({"bird": (None, (0, 0, 0))})


def body():
    skin = new()
    form = Flesh()
    form.ball("bird", (0, .208, -.005), .186, (1, 1.0, 1.10))
    form.ball("bird", (0, .215, .050), .168, (1.0, 1.0, 1.05))
    form.limb("bird", (0, .215, -.08), (0, .235, -.195), .125, .058, (1.15, .9, 1), 6)
    form.limb("bird", (0, .27, .02), (0, .38, .045), .150, .120)
    for s in (-1, 1):
        form.limb("bird", (s * .075, .11, .012), (s * .082, .072, .010), .060, .036)

    def lie(p, n):
        front = smooth(.0, .5, n.z)
        return Vector((p.x * .35 * front, -1, 0)) * front + Vector((0, -.50, -1)) * (1 - front) + Vector((0, 0, -.01))

    def color(p, n):
        # An orange breast over a cream belly, and blue from the shoulders to the tail.
        bib = mix(CREAM, ORANGE, smooth(.090, .150, p.y))
        side = p.z - .020 - .42 * abs(p.x) + .10 * smooth(.16, .04, p.y)
        back = mix(BLUE, NAVY, .45 * smooth(-.05, -.20, p.z))
        return mix(back, bib, smooth(-.012, .012, side))
    feathered(skin, form.parts, .0062, 30000, lie, lambda p: .026 + .006 * smooth(.05, -.10, p.z), color, lambda p: .0052)
    # Five broad tail feathers under a row of coverts.
    for i in (-2, 2, -1, 1, 0):
        k = abs(i)
        between(skin, (.018 * i, .212 - .004 * k, -.120), (.066 * i, .300 - .014 * k, -.425 + .036 * k), .040, quill((NAVY, BLUE, SKY)[k]), (0, 1, 0), thick=.16, bend=.04, rows=16)
    for i in (-1.5, 1.5, -.5, .5):
        k = abs(i)
        between(skin, (.022 * i, .250 - .006 * k, -.125), (.054 * i, .290 - .012 * k, -.275 + .018 * k), .036, quill(BLUE, SKY), (0, 1, 0), thick=.24, bend=.03, rows=13)
    feet(skin)
    neckerchief(skin)
    skin.save(FOLDER / "clover.glb", True)


def feet(skin):
    form = Flesh()
    for s in (-1, 1):
        ankle = Vector((s * .083, .030, .012))
        form.limb("bird", (s * .082, .085, .008), ankle, .0185, .0165, steps=5)
        form.ball("bird", ankle - Vector((0, .006, 0)), .023, (1.05, .85, 1.1))
        for turn, long in ((-.50, .058), (0, .068), (.50, .058), (pi, .040)):
            way = Vector((sin(turn), 0, cos(turn)))
            form.limb("bird", ankle - Vector((0, .010, 0)), ankle + way * long - Vector((0, .016, 0)), .0165, .0135, steps=7)
            form.ball("bird", ankle + way * long - Vector((0, .0155, 0)), .0155, (1, .92, 1))
    points, faces, ways = fuse([(c, r, s) for _, c, r, s in form.parts], .0036, 9000, 0.0, 1)
    light = creases(points, faces, ways, .05)
    base = len(skin.rows["POSITION"])
    for p, n, open_sky in zip(points, ways, light):
        # Soft bands across the toes and the shin.
        far = Vector((abs(p.x) - .083, p.z - .012)).length
        band = smooth(.55, 1, sin((far if p.y < .042 else p.y) * 420))
        tone = mix(LEG, times(LEG, .74), .55 * band * smooth(-.2, .3, n.y + .3))
        skin.point(p, n, times(mix(tone, times(LEG, 1.22), .35 * smooth(.3, 1, n.y)), .62 + .40 * open_sky), FEATHER, (p.x, p.y + p.z), {"bird": 1})
    skin.faces += [tuple(base + i for i in f) for f in faces]
    for s in (-1, 1):
        for turn, long in ((-.50, .058), (0, .068), (.50, .058), (pi, .040)):
            way = Vector((sin(turn), 0, cos(turn)))
            root = Vector((s * .083, .017, .012)) + way * (long + .008)
            clump(skin, "bird", root, way - Vector((0, .35, 0)), (0, 1, 0), .017, .0062, lambda t, u: (mix((.42, .29, .24), (.28, .20, .19), t), PLAIN), .9, -.1, rows=6, around=8)


def cloth(shade, weave, hem=0.0):
    tone = mix(DARK_RED, RED, shade)
    return mix(tone, times(tone, 1.16), weave), hem


def neckerchief(skin):
    """A rolled cloth that goes all the way round, with soft folds, stitches along it, a knot and two ends."""
    around, across = 150, 26
    rings = []
    for i in range(around + 1):
        a = tau * i / around
        x, z = sin(a), cos(a)
        # Lower and fuller in front.
        middle = Vector((x * .156, .322 - .024 * z, .036 + z * (.146 if z > 0 else .160)))
        out = Vector((x, 0, z)).normalized()
        full = .0370 + .0050 * z + .0022 * sin(a * 3 + 1)
        ring = []
        for j in range(across):
            t = tau * j / across
            # Folds wind slowly round the roll.
            fold = sin(3 * t + 5 * a + .8 * sin(2 * a))
            r = full * (1 + .115 * fold)
            p = middle + out * (r * .92 * cos(t)) + Vector((0, r * 1.05 * sin(t), 0))
            tone = mix(DARK_RED, RED, .30 + .70 * smooth(-1, .45, fold))
            # A line of stitches near the lower edge.
            stitch = smooth(.16, .09, abs(t - (tau - .62))) * smooth(-.15, .25, sin(a * 34))
            ring.append((p, mix(tone, THREAD, .95 * stitch), FEATHER, (a * .15, t * .036)))
        rings.append(ring)
    skin.surface(rings, "bird")
    knot = Vector((.070, .284, .205))
    # The two ends hang from the knot, each a folded corner with a stitched hem.
    for way, long, wide, turn in (((.42, -1, .10), .125, .044, .15), ((-.20, -1, .16), .100, .038, -.20)):
        way = Vector(way).normalized()
        out = (Vector((.30, 0, 1)) - way * way.dot(Vector((.30, 0, 1)))).normalized()
        side = way.cross(out)
        rings = []
        for i in range(25):
            t = i / 24
            half = wide * (.30 + .85 * smooth(0, .55, t)) * (1 - smooth(.52, 1.02, t)) ** .8 + .0010
            ring = []
            for j in range(32):
                b = tau * j / 32
                u, v = cos(b), sin(b)
                wave = .010 * sin(u * 3.4 + 2.2 * t) * smooth(.1, .6, t)
                p = knot + way * (.008 + long * t) + side * (half * u + .015 * turn * t) + out * (.0052 * v + wave + .012 * t * (1 - t) - .010 * t)
                edge = min(1 - abs(u), (1 - t) * 1.6)
                stitch = smooth(.075, .045, abs(edge - .17)) * smooth(-.1, .3, sin(t * 62)) * (v > 0)
                tone = mix(DARK_RED, RED, .45 + .40 * smooth(0, .4, t) + .15 * cos(u * 3.4 + 2.2 * t))
                ring.append((p, mix(tone, THREAD, .95 * stitch), FEATHER, (half * u, long * t)))
            rings.append(ring)
        skin.surface(rings, "bird")

    def folded(q):
        r = 1 + .10 * sin(5 * q.x + 3 * q.y) - .16 * smooth(.35, 0, abs(q.x))
        return q * r
    egg(skin, "bird", knot, (.030, .027, .024), lambda q: mix(DARK_RED, times(RED, 1.06), .35 + .65 * smooth(-.6, .7, q.y + .35 * sin(5 * q.x + 3 * q.y))), FEATHER, folded, 16, 28)


def head():
    skin = new()
    form = Flesh()
    form.ball("bird", (0, .004, 0), .186, (1.0, 1.03, .97))
    for s in (-1, 1):
        form.ball("bird", (s * .078, -.052, .050), .112, (1.05, .92, 1))
    form.ball("bird", (0, -.028, .118), .062, (1.2, .9, 1))

    def lie(p, n):
        # Back from the bill in every direction, then down the nape.
        way = (p - Vector((0, -.022, .215))).normalized()
        return way + Vector((0, -.55 * smooth(.02, -.12, p.z), -.35))

    def color(p, n):
        edge = .016 + .16 * abs(p.x) - .48 * max(0, .119 - p.z)
        cap = mix(BLUE, SKY, .28 * smooth(.05, .16, p.y) * smooth(-.08, .10, p.z))
        tone = mix(cap, CREAM, smooth(-.008, .010, edge - p.y))
        for s in (-1, 1):
            # A pale ring round each eye, and a soft round blush under it.
            ring = Vector(((p.x - s * .103) / .057, (p.y - .008) / .069)).length
            tone = mix(tone, (.985, .840, .640), .95 * smooth(1.12, .98, ring) * (p.z > .05))
        return tone

    def blush(p, tone):
        """A soft round patch on each cheek."""
        away = min((p - Vector((s * .172, -.060, .098))).length for s in (-1, 1))
        return mix(tone, (.960, .500, .360), .62 * smooth(.062, .008, away))
    face = feathered(skin, form.parts, .0058, 32000, lie, lambda p: .0245 - .0085 * smooth(.06, .15, p.z), color, lambda p: .0044 - .0024 * smooth(.05, .13, p.z), 2.3, wash=blush)
    eyes(skin, face)
    beak(skin)
    # The crest: three soft feathers that sweep back from the crown.
    for i, tone in ((0, SKY), (2, SKY), (1, BLUE)):
        between(skin, (.022 - .020 * i, .155, .018 - .018 * i), (.090 - .066 * i, .246 - .014 * i, -.110 - .016 * i), .038, quill(tone, times(SKY, 1.18)), (0, 1, -.2), thick=.42, bend=.16, rows=15)
    daisy(skin, face)
    skin.save(FOLDER / "clover_head.glb", True)


def eyes(skin, face):
    for s in (-1, 1):
        hit, way, *_ = face.ray_cast(Vector((s * .103, .008, 1)), Vector((0, 0, -1)))
        yaw = s * .50
        rings = []
        for i in range(17):
            a = 1.60 * i / 16
            ring = []
            for j in range(40):
                t = tau * j / 40
                x, y = sin(a) * cos(t), sin(a) * sin(t)
                p = turned((x * .0470, y * .0600, cos(a) * .0270), hit - Vector((sin(yaw), 0, cos(yaw))) * .0125, yaw, -.04)
                # Drawn by the shader in this flat frame, with the lid that shuts over it.
                ring.append((p, 1.0, EYE, (x, y)))
            rings.append(ring)
        skin.surface(rings, "bird")


def beak(skin):
    """Short and round, in two halves with a smiling line between them."""
    def upper(q):
        z = max(0, q.z)
        return Vector((q.x * (1 - .42 * z), q.y * (1 if q.y > 0 else .55) - .42 * z * z + .16 * abs(q.x) * (q.y < .2), q.z))

    def lower(q):
        z = max(0, q.z)
        return Vector((q.x * (1 - .40 * z), q.y - .20 * z * z + .22 * abs(q.x), q.z))

    def horn(q):
        tone = mix(times(GOLD, .86), times(GOLD, 1.05), smooth(-.5, .8, q.y))
        tone = mix(tone, (.93, .54, .20), .55 * smooth(-.05, -.6, q.z) + .30 * smooth(.2, -.4, q.y))
        nostril = ((abs(q.x) - .42) ** 2 * 3 + (q.z - .34) ** 2 * 2.2) ** .5
        return mix(tone, (.50, .26, .12), smooth(.17, .10, nostril) * (q.y > .2))
    egg(skin, "bird", (0, -.014, .166), (.0450, .0290, .0760), horn, PLAIN, upper, 26, 40)
    egg(skin, "bird", (0, -.0285, .164), (.0370, .0065, .0570), (.38, .17, .12), PLAIN, lower, 18, 30)
    egg(skin, "bird", (0, -.0335, .160), (.0365, .0170, .0570), lambda q: mix(times(GOLD, .78), times(GOLD, .94), smooth(-.8, .4, q.y)), PLAIN, lower, 20, 32)


def daisy(skin, face):
    spot = Vector((-.118, .118, .098))
    hit, up, *_ = face.ray_cast(spot * 3, -spot)
    up = (hit - Vector((0, 0, .01))).normalized()
    side = up.cross(Vector((0, 1, 0))).normalized()
    over = side.cross(up)

    def petal(t, u):
        tone = mix((.95, .86, .62), (1, .975, .92), smooth(.05, .45, t))
        return times(tone, .93 + .07 * cos(u * 6) + .05 * t), PLAIN

    def green(t, u):
        return mix((.27, .44, .20), (.50, .66, .30), .75 * t + .35 * smooth(.2, .05, abs(u))), PLAIN
    for a in (3.7, 5.2):
        way = side * cos(a) + over * sin(a)
        clump(skin, "bird", hit + up * .001, way + up * .10, up, .080, .0185, green, .16, .05, rows=12)
    for row, (count, long, lift) in enumerate(((9, .051, .10), (8, .042, .22))):
        for k in range(count):
            a = tau * (k + .5 * row) / count
            way = side * cos(a) + over * sin(a)
            clump(skin, "bird", hit + up * (.007 + .003 * row), way + up * lift, up, long * (1 + .06 * sin(k * 2.3)), .0150, petal, .26, .08, rows=10, around=10)
    rings = []
    for i in range(10):
        a = .5 * pi * i / 9
        rings.append([(hit + up * (.011 + .0135 * cos(a)) + (side * cos(tau * j / 22) + over * sin(tau * j / 22)) * (.0180 * sin(a)),
                       mix((.98, .74, .22), (.80, .46, .12), .6 * smooth(.5, 1, i / 9) + .25 * (sin(i * 2.2 + 9 * tau * j / 22) > .3)), PLAIN, (0, 0)) for j in range(22)][::-1])
    skin.surface(rings, "bird")


def wing():
    skin = new()
    out = (1, 0, 0)
    # Flight feathers, two rows of coverts over them, and small round ones over the shoulder.
    for i in (5, 4, 3, 2, 1, 0):
        between(skin, (.004, .012, .050 - i * .022), (.030, -.176 + i * .013, -.066 - i * .042), .031, quill(NAVY if i % 2 else mix(NAVY, BLUE, .55)), out, thick=.20, bend=.05, rows=16)
    for i in (4, 3, 2, 1, 0):
        between(skin, (.018, .022, .064 - i * .024), (.050, -.112 + i * .012, -.014 - i * .038), .031, quill(BLUE), out, thick=.26, bend=.07, rows=14)
    for i in (3, 2, 1, 0):
        between(skin, (.026, .030, .066 - i * .026), (.062, -.058 + i * .009, .022 - i * .038), .029, quill(SKY), out, thick=.30, bend=.08, rows=13)
    form = Flesh()
    form.limb("bird", (.018, .012, .050), (.022, .008, -.030), .040, .032, (.80, 1, 1), 6)
    feathered(skin, form.parts, .0042, 6000, lambda p, n: Vector((.2, -.8, -.6)), lambda p: .0165, lambda p, n: mix(BLUE, SKY, .25), lambda p: .0036, 2.0)
    skin.save(FOLDER / "clover_wing.glb", True)


def main():
    body()
    head()
    wing()


if __name__ == "__main__":
    main()
