"""Bramble's picnic, built to fit the stump table on the market green.

Run python tools/models/picnic.py, then add the soft shade with
    blender --background --python tools/models/finish.py -- market/picnic_
Colours are stored linear, as in interiors.py, and drawn with the botanical finish.
"""
from math import cos, pi, sin, tau
from random import Random

from garden_kit import O, X, Y, Z, add, mul
from interiors import LEAF, LEAF_DEEP, LEAF_NEW, Art, bezier, flat_circle, lin
from market_center import save, tomato

TEAL, CREAM, RUST, HONEY = "3f8078", "fbeccb", "b4503a", "c08e5a"


def bowl(m, color, band):
    """A footed, glazed bowl with a turned lip, a painted band and a ring of dots."""
    m.turn(O, [(0, .1, .7), (.014, .116, .95), (.03, .106, .72), (.072, .166), (.128, .193, 1.08), (.158, .2, 1.16),
               (.172, .19, 1.25), (.17, .174, 1.0), (.13, .156, .66)], color, 40,
           shade=lambda t, h: 1 + .05 * sin(t * 3 + h * 30))
    m.pipe(flat_circle(.186, .122, 48), .007, band, 6, closed=True)
    for i in range(16):
        a = tau * i / 16
        m.ball((.172 * cos(a), .087, .172 * sin(a)), (.011, .011, .011), band, 7)


def radish(m, at, tilt):
    axis = (sin(tilt) * .7, cos(tilt), sin(tilt) * .7)
    m.turn(at, [(-.012, .045, .8), (0, .056), (.012, .052, 1.1)], "d63f55", 18, axis)
    m.turn(add(at, mul(axis, .012)), [(0, .047), (.004, .03, 1.05), (.006, .008)], "fff1d8", 18, axis)


def salad():
    m, rng = Art(), Random(3)
    bowl(m, TEAL, CREAM)
    for i in range(17):
        a = i * 2.4
        inner = i > 10
        way = (cos(a), .55 if not inner else 1.4, sin(a))
        m.leaf((cos(a) * .045, .128 + (.025 if inner else 0), sin(a) * .045), way, (-cos(a) * .5, 1, -sin(a) * .5),
               rng.uniform(.14, .175) * (.75 if inner else 1), .13 * (.7 if inner else 1),
               rng.choice(("8cb648", "a9c95c", "6f9c40")), cup=.45, droop=.3, rows=8, ripple=.03, vein="d4e68c")
    for at, tilt in (((-.085, .216, .05), .5), ((.07, .218, .085), .75), ((.075, .222, -.065), -.3)):
        radish(m, at, tilt)
    for at, r in (((-.045, .235, -.06), .042), ((.012, .256, .022), .037)):
        tomato(m, at, r, "e2462c", rng)
    save(m, "picnic_salad")


def soup():
    m, rng = Art(), Random(4)
    bowl(m, "b8503a", "f2b64a")
    m.turn(O, [(.128, .162, .85), (.146, .1, 1.05), (.149, .01, 1.1)], "e8912e", 32,
           shade=lambda t, h: 1 + .05 * sin(t * 2))
    # A swirl of cream, a few vegetables and a sprig of herbs.
    swirl = [(cos(k * .42) * (.012 + k * .0037), .152, sin(k * .42) * (.012 + k * .0037)) for k in range(28)]
    m.pipe(swirl, .006, "ffe6b0", 5, taper=lambda t: 1.2 - t * .8)
    for i, color in enumerate(("7fa653", "d9502e", "f6d46a", "7fa653", "d9502e", "f6d46a")):
        a = i * 2.4 + .4
        m.ball((cos(a) * .105, .149, sin(a) * .105), (.022, .011, .019), color, 9)
    for k in range(3):
        a = k * 2.1
        m.leaf((.04, .156, -.05), (cos(a), .2, sin(a)), Y, .062, .034, LEAF, cup=.3, droop=.15, rows=5)
    path = [bezier((.05, .13, .02), (.2, .22, -.05), (.29, .31, -.125), i / 8) for i in range(9)]
    m.pipe(path, .014, HONEY, 8, taper=lambda t: 1.15 - .35 * t)
    m.ball(path[-1], (.028, .026, .024), HONEY, 10)
    save(m, "picnic_soup")


def jam():
    m = Art()
    m.turn(O, [(0, .09, .66), (.012, .112, .9), (.03, .124), (.1, .132, 1.1), (.172, .126), (.196, .108, 1.3),
               (.214, .1, 1.1), (.232, .104)], "a92c48", 36)
    # A paper label with a painted blossom.
    m.turn(O, [(.056, .134, .85), (.062, .136), (.158, .133), (.164, .131, .85)], CREAM, 36)
    for side in (-1, 1):
        m.bloom((0, .11, .137 * side), (0, 0, side), .036, "e4533f", 5)
        for k in (-1, 1):
            m.leaf((0, .09, .137 * side), (k, -.2, 0), (0, 0, side), .045, .024, LEAF, cup=.1, droop=0, rows=4)

    # A gathered gingham cloth, tied with twine.
    def gingham(t, h):
        across, down = int((t / tau) * 24) % 2, int(h * 70) % 2
        return 1.0 if across != down else .74

    def flutes(rows, color):
        n = 72
        rings = []
        for h, r, wave in rows:
            ring = []
            for i in range(n):
                a = tau * i / n
                k = r * (1 + wave * cos(12 * a))
                ring.append(m.point((k * cos(a), h - wave * .1 * cos(12 * a), k * sin(a)),
                                    tuple(c * gingham(a, h + k) for c in color)))
            rings.append(ring)
        m.loft(rings)

    flutes([(.205, .148, .11), (.232, .118, .04), (.25, .12, 0), (.28, .108, 0), (.29, .06, 0), (.292, .004, 0)],
           lin("ffe2b0"))
    m.pipe(flat_circle(.12, .238, 40), .008, HONEY, 6, closed=True)
    for s in (-1, 1):
        m.pipe([(0, .238, .124), (s * .03, .226, .142), (s * .055, .236, .128), (s * .022, .248, .124), (0, .238, .126)],
               .006, HONEY, 5)
        m.pipe([(0, .236, .126), (s * .022, .19, .15), (s * .034, .162, .146)], .005, HONEY, 5)
    save(m, "picnic_jam")


def posy():
    m, rng = Art(), Random(10)
    m.turn(O, [(0, .082, .72), (.02, .108, .95), (.075, .128, 1.05), (.15, .112), (.215, .072, .9), (.262, .068),
               (.284, .088, 1.15), (.296, .084, 1.2), (.286, .066, .5)], TEAL, 32,
           shade=lambda t, h: 1 + .05 * sin(t * 3 + h * 24))
    m.pipe(flat_circle(.076, .235, 32), .008, "f2b64a", 6, closed=True)
    m.bloom((0, .105, .13), (0, .2, 1), .048, CREAM, 7)
    colors = ("ffb934", "ee7a50", "fff0d0", "ffb934", "c98ad0", "fff0d0", "ee8279", "ffb934", "ee7a50")
    for i, color in enumerate(colors):
        a = i * 2.4
        r = ((i + .2) / 9) ** .5 * .15
        head = (cos(a) * r, .56 - 3.2 * r * r + rng.uniform(-.025, .025), sin(a) * r)
        m.pipe([(cos(a) * r * .15, .22, sin(a) * r * .15), (cos(a) * r * .55, .4, sin(a) * r * .55), head],
               .007, "5f7d34", 5)
        m.bloom(head, (cos(a) * r * 6, 1, sin(a) * r * 6), rng.uniform(.062, .078), color, (9, 6, 5)[i % 3],
                rng.random() * tau, "c8742a" if color == "ffb934" else "f2b63c", rng)
    for i in range(9):
        a = i * tau / 9 + .3
        m.leaf((cos(a) * .05, .3, sin(a) * .05), (cos(a), rng.uniform(.2, .8), sin(a)), Y, rng.uniform(.12, .17),
               .065, rng.choice((LEAF_DEEP, LEAF, LEAF_NEW)), cup=.35, droop=.3, rows=5, veins=3)
    save(m, "picnic_posy")


if __name__ == "__main__":
    salad()
    soup()
    jam()
    posy()
