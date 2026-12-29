"""Where wandering animals live: a burrow in a bank, a nest of leaves and a molehill. Run it like
fauna.py. The way in faces -Z."""
import sys
from pathlib import Path
from random import Random

sys.path.insert(0, str(Path(__file__).resolve().parent))
from critter import Creature, Vector, blend, cos, dabs, pi, sin, sqrt, tau  # noqa: E402
from kit.core import smooth  # noqa: E402


def clods(m, dice, count, wide, low, colors, size=.05, front=True):
    for i in range(count):
        a = dice.random() * tau
        r = wide * (.75 + .5 * dice.random())
        if not front and -cos(a) < -.6:
            continue
        s = size * (.5 + dice.random())
        at = (sin(a) * r, low + s * .3, cos(a) * r)
        m.orb("root", at, (s, s * .7, s * .9), colors[i % len(colors)], n=8)


def blades(m, dice, count, ring, tall, colors, gap=0.0):
    """Tufts of grass that grow over the edge."""
    for i in range(count):
        a = gap + (tau - 2 * gap) * (i + dice.random() * .8) / count
        r = ring * (.92 + .22 * dice.random())
        foot = Vector((-sin(a) * r, -.03, -cos(a) * r))
        out = Vector((-sin(a), 0, -cos(a))) * (.25 * tall * (dice.random() - .2))
        h = tall * (.6 + .6 * dice.random())
        m.tube("root", [foot, foot + Vector((0, h * .6, 0)) + out * .4, foot + Vector((0, h, 0)) + out], [.022, .016, .002], colors[i % len(colors)], 5, .35)


def burrow():
    """A low mound of sandy earth with a dark way in."""
    m = Creature("den_burrow", {"root": (None, (0, 0, 0))})
    dice = Random(4)
    earth, dry, dark, turf = "8a6146", "ab7d57", "2d2027", "87a556"
    for i in range(12):
        a = tau * i / 12
        m.ball("root", (sin(a) * .40, .04, cos(a) * .34 + .26), .27, (1, .72 + .25 * cos(a), 1))
    m.ball("root", (0, .12, .30), .46, (1.1, .84, .95))
    m.ball("root", (0, .16, .06), .34, (1.15, .95, .8))
    # A lip of dug earth in front.
    for x in (-.30, -.15, 0, .15, .30):
        m.ball("root", (x, -.03, -.36 + .8 * x * x), .15, (1.2, .6, 1.2))

    def shape(p):
        # Press the entrance into the bank.
        d = sqrt((p.x / .21) ** 2 + ((p.y - .15) / .21) ** 2)
        press = (1 - smooth(.70, 1.12, d)) * smooth(.12, .0, p.z) * smooth(.01, .06, p.y)
        q = p.copy()
        q.z += (.24 - p.z) * press
        return q

    def color(p, n, own):
        c = blend(earth, dry, .55 * dabs(p.x * 1.4, p.z * 1.4 + p.y, 5, 5, .4, .4) + .3 * smooth(.2, .8, n.y))
        within = smooth(1.16, .92, sqrt((p.x / .21) ** 2 + ((p.y - .15) / .21) ** 2)) * smooth(.36, .28, p.z)
        c = blend(blend(c, earth, within), dark, within * smooth(-.28, -.02, p.z))
        return blend(c, turf, (1 - within) * .9 * smooth(.25, .65, n.y) * smooth(-.10, .10, p.z + .06 * sin(p.x * 14)))
    m.flesh(.026, 6500, color, shape)
    clods(m, dice, 16, .60, .0, (earth, dry, "9a6e4e"), .045)
    blades(m, dice, 60, .62, .24, ("7f9f50", "97b160", "6d8d4a"), gap=.9)
    m.save()


def nest():
    """A heap of dry leaves with a hollow in it."""
    m = Creature("den_nest", {"root": (None, (0, 0, 0))})
    dice = Random(9)
    for i in range(9):
        a = tau * i / 9
        m.ball("root", (sin(a) * .26, .10, cos(a) * .26 + .1), .26, (1, .75, 1))
    m.ball("root", (0, .18, .14), .36, (1.05, .78, 1))

    def shape(p):
        d = sqrt((p.x / .24) ** 2 + ((p.y - .15) / .20) ** 2)
        return p + Vector((0, 0, .34 * (1 - smooth(.5, 1.1, d)) * smooth(.3, .0, p.z)))
    m.flesh(.028, 2600, lambda p, n, own: blend("6b4a35", "33241f", smooth(1.05, .6, sqrt((p.x / .24) ** 2 + ((p.y - .15) / .20) ** 2)) * smooth(.05, -.1, p.z)), shape)
    skin = list(zip(m.rows["POSITION"], m.rows["NORMAL"]))
    dice.shuffle(skin)
    kept = []
    for place, out in skin:
        p, n = Vector(place), Vector(out)
        if (p.z < .0 and abs(p.x) < .20 and p.y < .32) or p.y < .02 or any((p - k).length < .070 for k in kept):
            continue
        kept.append(p)
        side = n.orthogonal().normalized()
        turn = dice.random() * tau
        way = (side * cos(turn) + n.cross(side) * sin(turn) + n * .18 + Vector((0, -.25, 0))).normalized()
        over = way.cross(n).normalized()
        long, wide = .17 * dice.uniform(.8, 1.25), .058 * dice.uniform(.85, 1.2)
        tint = dice.choice(("a8693f", "c08a4d", "8b5637", "b5764a", "9a7a4a"))
        rings = []
        for i in range(9):
            t = i / 8
            half = wide * sin(pi * min(1, t * .96 + .03)) ** .8 + .002
            curl = n * (.028 + .030 * sin(pi * t) + .020 * t)
            rings.append([(p + way * (long * (t - .3)) + curl + over * (half * v) - n * (.014 * abs(v)) + n * lift,
                           blend(tint, "e0b878", .35 * (1 - smooth(.05, .18, abs(v))))) for v, lift in ((-1, 0), (-.5, .003), (0, .004), (.5, .003), (1, 0), (.5, -.003), (0, -.004), (-.5, -.003))])
        m.surface(rings, "root")
    m.save()


def molehill():
    m = Creature("den_molehill", {"root": (None, (0, 0, 0))})
    dice = Random(2)
    soil, dry = "5f4336", "80604a"
    m.ball("root", (0, .02, 0), .44, (1, .50, 1))
    for i in range(34):
        a, r = i * 2.4, .42 * sqrt((i + .5) / 34)
        h = .20 * (1 - (r / .46) ** 1.6)
        m.ball("root", (sin(a) * r, h, cos(a) * r), .070 + .045 * dice.random())
    m.flesh(.021, 5200, lambda p, n, own: blend(soil, dry, .75 * smooth(.0, .9, n.y) * (.45 + .55 * dabs(p.x * 2, p.z * 2, 6, 6, .4, .4))))
    clods(m, dice, 22, .46, .0, (soil, dry, "6d4e3e"), .040)
    m.save()


if __name__ == "__main__":
    for make in (burrow, nest, molehill):
        make()
