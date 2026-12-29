"""Build lights for paths, ponds and fences: a fern with a light in its curl, a water lily, a sleepy clay gnome and more.

Run it like the other decorations, which it shares its parts with:
    blender --background --python tools/models/lights_paths.py
Add -- NAME [NAME ...] to build only some. Run finish.py with the same names afterwards.

What glows is a model of its own, NAME_pane, in the coordinates of the main piece. The game draws it in one flat
color, so everything that gives a light its shape, such as ribs, stamens and leading, belongs to the main piece.
"""
import random
import sys
from math import cos, exp, pi, sin, sqrt, tau
from pathlib import Path

import bpy  # noqa: F401  Has to come before mathutils outside Blender.
from mathutils import noise

sys.path.insert(0, str(Path(__file__).resolve().parent))
from decorations_finds import line_path  # noqa: E402
from kit.core import GOLDEN, O, X, Y, Z, add, cross, finer, mix, mul, smooth, sub, tone, unit  # noqa: E402
from kit.files import run, save  # noqa: E402
from kit.marks import clean, plainly  # noqa: E402
from kit.palette import HAZEL, PEBBLES, ROPE, WILLOW, WILLOW_DARK  # noqa: E402
from kit.place import aim, bend, put, spin, wander  # noqa: E402
from kit.plants import acorn_cap, blade, cushion_moss, grass_tuft as tuft, grassy, leaf_litter  # noqa: E402
from kit.relief import Relief  # noqa: E402
from kit.rope import bind, cord  # noqa: E402
from kit.shapes import ball, hoop, sheet, skin  # noqa: E402
from kit.stone import pebble  # noqa: E402
from kit.wood import twig  # noqa: E402

GLOW = "ffd288"
GRASS = ("7fa84a", "8fb552", "739a42")
MOSSY = ("5d7a30", "a2b552")
TERRACOTTA = "b8705a"
WAX = ("f0d08a", "f3dba4", "ecc678")


# --- Shared parts --------------------------------------------------------------------------

def feet(m, stones=(), tufts=(), seed=1):
    """A few stones and single tufts. Stones are (x, z, size), tufts are (x, z, height)."""
    for i, (x, z, r) in enumerate(stones):
        pebble(m, (x, r*.3, z), (r*1.2, r*.72, r), PEBBLES[(i*3+seed) % 5], seed*3+i, i*1.3, n=13, rows=8, moss=.5*(i % 2))
    rng = random.Random(seed)
    for i, (x, z, h) in enumerate(tufts):
        tuft(m, x, -.004, z, 5+i % 3, h, rng, GRASS, .55, .0085)


def around(a, r=1.0, y=0.0):
    """A place on a circle. Angle 0 is in front, and it runs to the right."""
    return r*sin(a), y, r*cos(a)


def petal(m, at, a, low, high, length, width, color, tip, cup=.35, rows=10, columns=6, point=.8, thick=.004, veins=.1, base=None, warm=.35):
    """One petal that leaves "at" at the slope "low" and ends at the slope "high", both in radians."""
    out = around(a)
    side = cross(out, Y)
    line, r, h = [], 0, 0
    for i in range(rows*2+1):
        e = low+(high-low)*i/(rows*2)
        line.append((r, h, e))
        r += length/(rows*2)*cos(e)
        h += length/(rows*2)*sin(e)

    def place(t, v):
        k = min(rows*2-1e-6, t*rows*2)
        i = int(k)
        (r0, h0, e), (r1, h1, _) = line[i], line[i+1]
        r_, h_ = r0+(r1-r0)*(k-i), h0+(h1-h0)*(k-i)
        s = 2*v-1
        w = width*sin(pi*(.05+.945*t**.8))**point
        up = add(mul(out, -sin(e)), mul(Y, cos(e)))
        return add(at, mul(out, r_), (0, h_, 0), mul(side, w*s), mul(up, w*cup*s*s))

    def shade(t, v):
        s = abs(2*v-1)
        q = mix(tone(base or color), tone(color), smooth(0, warm, t))
        q = mix(q, tone(tip), smooth(.45, 1, t)*.85)
        return mul(q, .95+.1*t+veins*max(0, cos(9*pi*s*(1-.3*t)))**3*(1-t)-.05*(s < .1))
    sheet(m, rows, columns, place, shade, False)
    # The outside is nearly as bright, for light falls through it.
    under = lambda t, v: add(place(t, v), mul(add(mul(out, sin(line[round(t*rows*2)][2])), mul(Y, -cos(line[round(t*rows*2)][2]))), thick*sin(pi*min(1, .1+.85*t))))
    sheet(m, rows, columns, lambda t, v: under(t, 1-v), lambda t, v: mul(shade(t, 1-v), 1.02), False)


def candle(m, at, r, high, color, seed=0.0, runs=3, n=26, below=None):
    """A beeswax candle with a soft hollow around its wick. Gives the tip of the wick."""
    first = len(m.points)
    x, y, z = at

    def melt(p, a, row, tint):
        k = 1+.03*sin(3*a+seed)+.02*sin(5*a+2*seed)
        sink = (.007*sin(a+seed)+.004*sin(2*a+3*seed)) if row > 5 else 0
        return (x+(p[0]-x)*k, p[1]+sink, z+(p[2]-z)*k), mul(tint, 1+.03*sin(4*a+row))
    rows = [(-.012, r*1.2, .95), (.004, r*1.13, 1.0), (.014, r*1.03, 1.05)]+[(high*q, r*(1+.02*sin(7*q+seed)), 1.06+.08*q) for q in (.3, .5, .7)]
    rows += [(high-.01, r*.99, 1.16), (high-.002, r*.95, 1.2), (high, r*.84, 1.22), (high-.006, r*.62, 1.18), (high-.01, r*.3, 1.12), (high-.011, r*.02, 1.1)]
    m.profile(at, rows, color, n, deform=melt, caps=False)
    for k in range(runs):
        a = seed*2+k*2.3
        long = high*(.35+.45*((k*.61+seed*.37) % 1))
        q = lambda d, down: (x+r*d*cos(a), y+high-down, z+r*d*sin(a))
        m.sweep([(q(.78, .004), r*.2, 1.2), (q(.98, .004), r*.25, 1.2), (q(1.05, .02), r*.22, 1.17), (q(1.05, long*.6), r*.17, 1.14), (q(1.06, long), r*.25, 1.15), (q(1.04, long+r*.3), r*.05, 1.1)], color, 8, X, soften=True)
    tip = (x+.005, y+high+.02, z+.001)
    m.sweep([((x, y+high-.014, z), .0036, .9), ((x+.001, y+high+.008, z), .0033, .7), (tip, .0024, .5)], "4a3a34", 6, X)
    clean(m, first)
    return tip


def painted(m, first, seed, share=.5, base=TERRACOTTA, size=.05, moss=0.0):
    """Paint that has weathered: the clay shows through in patches, and moss has settled low down."""
    for i in range(first, len(m.points)):
        p = m.points[i]
        q = mul(p, 1/size)
        n = noise.noise((q[0]+seed, q[1], q[2]))+.45*noise.noise((q[0]*2.3, q[1]*2.3+seed, q[2]*2.3))
        c = mul(m.colors[i], 1+.07*noise.noise((q[0]*.7, q[1]*.7, q[2]*.7+seed)))
        c = mix(c, mul(tone(base), .8+.25*sum(m.colors[i])/3), .72*smooth(1.0-share, 1.16-share, n+.32))
        if moss:
            c = mix(c, tone("8a9a4e"), .8*smooth(.12, .02, p[1])*smooth(-.1, .3, n)*moss)
        m.colors[i] = c


# --- Fern ----------------------------------------------------------------------------------

def crozier(m, foot, center, r, turns, thick, flip=1, inner=.45, leaves=26, scales=True, seed=0.0):
    """The rolled head of a young fern on its stem. It curls in the plane across Z."""
    cx, cy, cz = center
    total = turns*tau
    curl = []
    count = round(turns*20)
    for i in range(count+1):
        t = i/count
        q = r*(inner+(1-inner)*(1-t)**1.15)
        curl.append(((cx+flip*q*cos(t*total), cy+q*sin(t*total), cz+.006*sin(3*t)), t))
    side = cx+flip*r
    stem = bend([add(foot, (0, -.03, 0)), foot, (foot[0]*.72+side*.28-.012*flip, foot[1]+(cy-foot[1])*.38, foot[2]*.6+cz*.4+.006), (side-.006*flip, foot[1]+(cy-foot[1])*.78, cz), curl[0][0]], 5)[:-1]
    n = len(stem)
    rows = [(p, thick*(1.25-.35*smooth(0, n*.7, i)), .8+.2*smooth(0, n*.6, i)) for i, p in enumerate(stem)]+[(p, thick*(.92-.45*t), 1+.1*t) for p, t in curl]
    first = len(m.points)

    def green(p, a, i, tint):
        c = rows[i][0]
        # A groove runs along the inside.
        return add(c, mul(sub(p, c), 1-.12*max(0, cos(2*a)))), mul(mix(tone("7a6a3c"), tone("86ad4e"), smooth(1, n*.55, i)), rows[i][2]*(1+.07*sin(3*a+i*.4)))
    m.sweep(rows, "86ad4e", 10, Z, deform=green)
    # Its own side leaves are still rolled up, in two rows along the back.
    whole = [q[0] for q in rows]
    begin = n-6
    for k in range(leaves):
        t = k/(leaves-1)
        i = min(len(whole)-2, round(begin+(len(whole)-2-begin)*t*.93))
        p, q = whole[i], whole[i+1]
        along = unit(sub(q, p))
        back = unit((along[1]*flip, -along[0]*flip, 0))
        wide = rows[i][1]
        size = thick*(1.25-.75*t)*(.5+.5*smooth(0, .12, t))
        for s in (-1, 1):
            root = add(p, mul(back, wide*.55), (0, 0, s*wide*.62))
            knee = add(root, mul(back, size*.75), (0, 0, s*size*.75), mul(along, size*.4))
            end = add(root, mul(back, size*.35), (0, 0, s*size*1.35), mul(along, size*1.35))
            m.sweep([(root, size*.42, .85), (knee, size*.5, 1.02), (end, size*.4, 1.14), (add(end, mul(back, -size*.35), (0, 0, -s*size*.1)), size*.1, 1.1)], ("7ea34a", "93b957")[k % 2], 5, along)
    plainly(m, first)
    if scales:
        rng = random.Random(int(seed*10)+3)
        for k in range(20):
            i = min(n-4, 2+int(k*.62))
            a = k*GOLDEN
            p = stem[i]
            out = (cos(a), .0, sin(a))
            root = add(p, mul(out, thick*.8))
            grassy(m, root, add(root, mul(out, .011), (0, rng.uniform(.014, .024), 0)), .0036, ("a9794a", "8d6238")[k % 2])
    return curl[-1][0]


def frond(m, foot, tip, high, width, pairs, seed=0):
    """An open fern leaf that arches from its foot to its tip."""
    first = len(m.points)
    path = bend([foot, add(mul(foot, .72), mul(tip, .28), (0, high*.82, 0)), add(mul(foot, .35), mul(tip, .65), (0, high, 0)), tip], 7)
    last = len(path)-1
    m.sweep([(p, .0052*(1-.75*i/last), .85+.2*i/last) for i, p in enumerate(path)], "8a9a4c", 6, unit(cross(sub(tip, foot), Y)))
    flat_ = unit(cross(sub(tip, foot), Y))
    for k in range(pairs):
        t = .16+.82*k/(pairs-1)
        i = min(last-1, int(t*last))
        p = mix(path[i], path[i+1], t*last-i)
        along = unit(sub(path[i+1], path[i]))
        size = width*sin(pi*min(1, .22+.78*t**.8))**.8+.007
        for s in (-1, 1):
            end = add(p, mul(flat_, s*size), mul(along, size*.42), (0, -size*.16, 0))
            blade(m, p, end, size*.16+.003, ("6f9a48", "7faa52", "658f42")[(k+seed) % 3], curl=.1, veins=0, rows=5, columns=2, heart=.4)
    plainly(m, first)


def fern_light():
    m, glow = Relief(), Relief()
    bud = (-.018, .474, 0)
    crozier(m, (-.03, 0, -.01), bud, .112, 1.42, .0165, 1, .52)
    r = .043
    # The bud sits in the end of the curl, in five narrow sepals.
    skin(glow, 14, 22, lambda u, v: add(bud, (r*sin(pi*u)*cos(tau*v), r*sin(pi*u)*sin(tau*v), r*cos(pi*u))), lambda u, v: tone(GLOW), ("heart", bud))
    first = len(m.points)
    end = add(bud, (0, 0, 0))
    for side in (-1, 1):
        for k in range(6):
            a = k*tau/6+.3*side
            rows = []

            def sepal(t, v, a=a, side=side):
                b = pi/2-(t*1.02-.1)*pi/2*.86
                w = .3*(1-t)**.75*(1+.8*t)+.02
                c = a+(2*v-1)*w/max(.3, sin(b))*.72+.25*t
                q = r*1.05+.0016*(1-abs(2*v-1))
                return add(end, (q*sin(b)*cos(c), q*sin(b)*sin(c), side*q*cos(b)))
            skin(m, 7, 4, sepal, lambda t, v: tone("7fa54c", .82+.3*t+.16*(abs(2*v-1) < .3)), ("heart", bud), False)
    hoop(m, [(add(bud, ((r+.003)*cos(a), (r+.003)*sin(a), 0)), .0055, .95+.1*sin(3*a)) for a in (j*tau/26 for j in range(26))], "7a9c48", 6, Z)
    a = 1.42*tau
    m.sweep([(add(bud, (q*cos(a+b), q*sin(a+b), 0)), w, 1.05) for q, b, w in ((.0585, 0, .0085), (.053, .3, .0078), (.047, .62, .007))], "86ad4e", 9, Z)
    plainly(m, first)
    frond(m, (.008, -.012, .012), (.15, .085, .13), .15, .058, 11)
    frond(m, (-.038, -.012, -.012), (-.158, .11, -.1), .14, .05, 10, 1)
    # A bulb of old stalks, and a stone to hold it.
    first = len(m.points)
    for k in range(8):
        a = k*GOLDEN
        root = (-.028+.016*cos(a), -.02, -.006+.016*sin(a))
        m.sweep([(root, .0095, .7), (add(root, (.012*cos(a), .034, .012*sin(a))), .008, .95), (add(root, (.017*cos(a), .05+.01*(k % 3), .017*sin(a))), .003, 1.1)], ("7a5a38", "94703f")[k % 2], 6, X)
    plainly(m, first)
    pebble(m, (.05, .006, -.045), (.036, .022, .03), PEBBLES[1], 3, .5, n=12, rows=7, moss=.5)
    pebble(m, (-.075, .004, .045), (.025, .017, .022), PEBBLES[0], 5, 1.5, n=11, rows=6)
    save(m, "fern_light")
    save(glow, "fern_light_pane")


# --- Water lily ----------------------------------------------------------------------------

def lily_pad(m, at, r, turn, seed=0.0, notch=.2):
    """A round leaf with its slit, and a rim that turns up a little."""
    first = len(m.points)

    def place(u, v, shift=0.0):
        a = turn+notch+(tau-2*notch)*v
        lip = smooth(.8, 1, u)
        q = r*u*(1+.025*sin(5*a+seed)+.015*sin(9*a))*(1-.05*smooth(.06, 0, min(v, 1-v))*u)
        rib = max(0, cos(7*(a-turn)))**12*u*(1-u*.6)
        return add(at, around(a, q, .009*sin(2*a+seed)*u*u+.016*lip-.006*(1-u)-shift-.0035*rib))

    def green(u, v):
        a = turn+notch+(tau-2*notch)*v
        rib = max(0, cos(7*(a-turn)))**10*(1-u*.55)
        q = mix(tone("5f8a4a"), tone("7fa656"), .5+.5*wander(4*u*cos(a)+seed, 1, 4*u*sin(a)))
        q = mix(q, tone("a8c274"), .55*rib+.45*exp(-u*9))
        return mul(mix(q, tone("a8604a"), .7*smooth(.9, 1, u)), 1.02)
    skin(m, 9, 44, place, green, Y, False)
    skin(m, 5, 44, lambda u, v: place(u, v, .009*(1-.4*u)), lambda u, v: tone("a0665a", .82), (0, -1, 0), False)
    skin(m, 1, 44, lambda u, v: place(1, v, .0054*u), lambda u, v: tone("a8604a", .95), ("heart", at), False)
    for v in (0, 1):
        skin(m, 9, 1, lambda u, w: place(u, v, .009*(1-.4*u)*w), lambda u, w: tone("8a7a4a", .9), around(turn), False)
    clean(m, first)


def lily_lamp():
    m, glow = Relief(), Relief()
    for i, (a, far, r, turn) in enumerate(((.62, .158, .178, .62), (2.75, .172, .16, 2.9), (-1.35, .178, .155, -1.5))):
        lily_pad(m, around(a, far, .008+.006*i), r, turn, i*1.7)
    # Under water: the root foot, and a stalk to every leaf.
    first = len(m.points)

    def knobs(p, a, i, tint):
        k = 1+.09*sin(5*a+2*i)+.06*sin(3*a-i)
        return (p[0]*k, p[1], p[2]*k), mul(tint, 1+.1*sin(4*a+3*i))
    m.profile(O, [(-.35, .05, .6), (-.342, .1, .75), (-.32, .118, .85), (-.29, .1, .95), (-.262, .075, .95), (-.24, .045, .9)], "7a5f46", 22, deform=knobs)
    for k in range(8):
        a = k*GOLDEN
        m.sweep([(p, w, .8) for p, w in zip(bend([around(a, .07, -.3), around(a+.15, .13, -.325), around(a+.05, .185, -.345)], 3), (.013, .013, .012, .011, .009, .007, .004))], "8f7354", 6, Y)
    for a, far, y in ((.62, .148, .0), (2.75, .165, .0), (-1.35, .172, .006)):
        m.sweep([(p, .0085, .9+.03*i) for i, p in enumerate(bend([around(a, .03, -.27), around(a+.25, far*.75, -.15), around(a, far, y)], 4))], "8a7048", 8, X if abs(sin(a)) < .7 else Z)
    path = bend([(0, -.27, 0), (.008, -.12, .004), (-.004, .03, -.004), (0, .25, 0)], 5)
    m.sweep([(p, .03-.006*i/15+.004*sin(i*.9)*(i < 9), .82+.018*i) for i, p in enumerate(path)], "94884f", 18, X, deform=lambda p, a, i, c: (p, mul(mix(tone("8a6a48"), tone("93a75a"), i/15), .92+.012*i+.05*sin(6*a))))
    clean(m, first)
    # The flower: four green sepals, then three rounds of petals.
    at = (0, .247, 0)
    first = len(m.points)
    m.profile(at, [(-.022, .022, .8), (-.012, .038, .92), (.0, .05, 1), (.014, .05, 1), (.03, .044, .9), (.034, .002, .8)], "8fa658", 26)
    for k in range(4):
        petal(m, add(at, (0, -.002, 0)), k*tau/4+.35, .0, .4, .285, .064, "93ad62", "c9a08c", .3, 10, 6, .75, base="7d984e")
    for ring, (count, low, high, length, width, start) in enumerate(((8, .14, .86, .29, .064, .05), (8, .46, 1.16, .262, .059, .05+pi/8), (7, .72, 1.3, .2, .05, .2))):
        for k in range(count):
            a = start+k*tau/count+.04*sin(5*k+ring)
            petal(m, add(at, around(a, .012+.008*(2-ring), .006+.008*ring)), a, low+.05*sin(3*k), high+.06*sin(4*k+ring), length*(1+.03*sin(7*k)), width, ("eebcbd", "f3cdc9", "f8dfd8")[ring], ("dd8c97", "e6a0a6", "efb9b8")[ring],
                  .42, 10, 6, .72, base=("f3d9c9", mul(tone("f8d9a0"), 1.1), mul(tone("f8d9a0"), 1.14))[ring], warm=(.35, .55, .62)[ring])
    clean(m, first)
    # The heart shines through its stamens.
    heart = add(at, (0, .032, 0))
    bell = finer([(.0, .046), (.035, .064), (.078, .068), (.118, .055), (.142, .03), (.15, .001)], 3)
    skin(glow, len(bell)-1, 26, lambda u, v: add(heart, around(tau*v, bell[round(u*(len(bell)-1))][1], bell[round(u*(len(bell)-1))][0])), lambda u, v: tone(GLOW), ("heart", add(heart, (0, .05, 0))))
    first = len(m.points)
    # Petals and stamens grow from one warm collar.
    m.profile(at, [(.004, .036, .9), (.014, .05, 1), (.028, .054, 1.08), (.036, .05, 1.1), (.038, .03, 1)], "f4cf8c", 26, caps=False)
    for k in range(20):
        row = k % 2
        a = k*tau/20
        tall = (.12, .15)[row]+.01*sin(5*k)
        rows = [(add(heart, around(a+.05*sin(4*k)*t, q, y)), w, s) for t, q, y, w, s in ((0, .043, -.008, .0042, .95), (.4, .073+.006*row, tall*.4, .0036, 1.02), (.75, .079-.006*row, tall*.75, .0036, 1.1), (.9, .07-.012*row, tall*.93, .0058, 1.22), (1, .062-.014*row, tall, .0022, 1.24))]
        m.sweep(rows, ("f6b84a", "f8c765")[row], 5, X if abs(sin(a)) < .7 else Z)
    # A little star of stigmas closes it at the top.
    top = add(heart, (0, .149, 0))
    for k in range(9):
        a = k*tau/9
        m.sweep([(add(top, (0, .001, 0)), .0046, 1.08), (add(top, around(a, .02, -.003)), .0044, 1.12), (add(top, around(a, .034, -.014)), .0032, 1.15)], "f6b84a", 5, Y)
    clean(m, first)
    save(m, "lily_lamp")
    save(glow, "lily_lamp_pane")


# --- Gnome ---------------------------------------------------------------------------------

def gnome_lamp():
    m, glow = Relief(), Relief()
    # He was fired in one piece with his base and his stump.
    first = len(m.points)

    def base(p, a, i, tint):
        k = 1+.03*sin(3*a+.5)+.018*sin(7*a)
        return (p[0]*k*1.03, p[1]+(.004*sin(4*a) if i > 3 else 0), p[2]*k*.97), tint
    m.profile(O, finer([(-.03, .186, .7), (0, .198, .85), (.02, .2, 1), (.038, .192, 1.05), (.046, .176, 1.03), (.05, .1, 1), (.05, .003, 1)], 2), "8f9c6a", 44, deform=base, caps=False)
    painted(m, first, 1.5, .52, moss=1)
    first = len(m.points)

    def ridges(p, a, i, tint):
        k = 1+.05*sin(5*a+1)+.035*sin(9*a+.3*i)+(.16*max(0, cos(2.5*a+.4))**2 if i < 3 else .05*(i == 3))
        return (p[0]*k-.02*(k-1), p[1]+(.012*sin(a+1) if i > 6 else 0), -.112+(p[2]+.112)*k), mul(tint, 1+.13*sin(9*a+.3*i))
    m.profile((-.012, .03, -.112), finer([(0, .1, .75), (.03, .092, .9), (.1, .083, 1), (.2, .08, 1), (.3, .082, 1.03), (.335, .083, 1.05), (.345, .075, 1.1)], 2), "8a7463", 34, deform=ridges, caps=False)
    m.profile((-.012, .03, -.112), [(.345, .076, 1.05), (.341, .068, .85), (.345, .058, 1.05), (.341, .046, .85), (.345, .034, 1.05), (.341, .02, .85), (.344, .001, 1)], "c9ac86", 30, deform=lambda p, a, i, t: ((p[0], p[1]+.012*sin(a+1), p[2]), t), caps=False)
    painted(m, first, 3.1, .42)
    # Coat, with a row of buttons that the beard hides, and a belt.
    first = len(m.points)
    coat = "7f9079"

    def folds(p, a, i, tint):
        front = smooth(-.06, .05, p[2])
        k = 1+.018*sin(7*a+.6*i)*(i < 8)
        return (p[0]*k*1.06, p[1], -.04+(p[2]+.04)*k*(.98+.08*front*(i < 7))), mul(tint, 1+.06*sin(7*a+.6*i))
    m.sweep([((0, y, z), r, s) for y, z, r, s in finer([(.035, -.035, .105, .75), (.06, -.035, .125, .88), (.11, -.035, .126, .98), (.17, -.036, .118, 1), (.24, -.042, .112, 1), (.31, -.047, .102, 1.02), (.37, -.048, .08, 1.02), (.41, -.045, .05, 1)], 3)], coat, 34, Z, deform=folds)
    painted(m, first, 5.7, .42, size=.06)
    first = len(m.points)
    hoop(m, [(add((0, .16+.003*sin(3*a), -.036), (.129*sin(a), 0, .124*cos(a))), .0125, 1) for a in (j*tau/40 for j in range(40))], "6b4a3a", 8)
    painted(m, first, 9, .35)
    for s in (-1, 1):
        # Legs straight ahead, boots up.
        first = len(m.points)
        m.sweep([((x*s, y, z), r, 1) for x, y, z, r in finer([(.05, .09, .0, .055), (.07, .092, .06, .055), (.086, .09, .115, .047), (.093, .088, .15, .041)], 3)], "8b7a6b", 20, Y, soften=True)
        painted(m, first, 2+s, .45)
        first = len(m.points)
        m.sweep([((x*s, y, z), r, sh) for x, y, z, r, sh in finer([(.094, .066, .128, .02, .8), (.096, .072, .146, .043, .92), (.1, .098, .16, .044, 1), (.108, .138, .166, .039, 1.04), (.114, .17, .162, .031, 1.08), (.116, .188, .154, .012, 1.08)], 3)], "6d5347", 20, X)
        # Turned-down tops and soles.
        m.sweep([((x*s, y, z), r, .8) for x, y, z, r in ((.094, .05, .172, .012), (.096, .06, .184, .026), (.101, .098, .193, .027), (.109, .14, .193, .023), (.115, .17, .184, .01))], "57443c", 14, X)
        hoop(m, [(add((.089*s, .09, .128), (.047*cos(b), .047*sin(b), 0)), .012, 1.05+.05*sin(4*b)) for b in (j*tau/22 for j in range(22))], "7f6353", 8, Z)
        painted(m, first, 7+s, .47)
        # Sleeves come around the lantern, and his mittens lie against it.
        first = len(m.points)
        m.sweep([((x*s, y, z), r, sh) for x, y, z, r, sh in finer([(.078, .362, -.045, .04, 1), (.12, .33, -.03, .047, 1.02), (.15, .268, .0, .046, 1), (.148, .222, .045, .042, .98), (.112, .203, .092, .037, 1), (.092, .2, .106, .037, 1.05)], 3)], coat, 20, Y)
        painted(m, first, 11+s, .43, size=.06)
        first = len(m.points)
        hoop(m, [(add((.093*s, .2, .105), mul((.55*s, 0, .8), .034*cos(b)), (0, .034*sin(b), 0)), .0125, 1) for b in (j*tau/20 for j in range(20))], "d8c7a4", 8, unit((-.8*s, 0, .55)))
        m.sweep([((x*s, y, z), r, 1) for x, y, z, r in finer([(.092, .2, .106, .024), (.074, .2, .124, .029), (.066, .196, .146, .026), (.063, .193, .163, .012)], 2)], "c98a6c", 16, Y)
        m.sweep([((.08*s, .215, .118), .012, 1), ((.069*s, .233, .13), .0115, 1.04), ((.062*s, .238, .143), .006, 1.05)], "c98a6c", 10, X)
        painted(m, first, 13+s, .3)
    # His head has sunk to one side.
    h = Relief()
    clay = "d59a7c"
    ball(h, (0, 0, 0), (.083, .088, .08), clay, 26)
    for s in (-1, 1):
        ball(h, (.082*s, -.004, -.006), (.017, .026, .015), clay, 14)
        ball(h, (.045*s, -.014, .061), (.024, .02, .018), "cf7f68", 16)
        # Closed eyes: a heavy lid, and a dark line that hangs.
        ball(h, (.034*s, .019, .066), (.021, .016, .0145), "dba588", 16)
        h.sweep([((.034*s+.021*cos(b), .017-.0115*sin(b), .0795-.0065*abs(cos(b))**2), .0034, 1) for b in (pi*k/8 for k in range(9))], "5a3b32", 6, Z)
        h.sweep([((.012*s, .041, .078), .006, .95), ((.032*s, .05, .077), .0105, 1.04), ((.053*s, .044, .066), .0085, 1.02), ((.066*s, .03, .052), .003, 1)], "e3d8c3", 9, Y, soften=True)
    ball(h, (0, .0, .09), (.0235, .0215, .023), "cd7d66", 18)
    painted(h, 0, 4.4, .24, size=.04)
    # The beard: thick combed locks that all end near one point.
    here = len(h.points)
    for row, (count, wide, long, z, r) in enumerate(((7, .078, .15, .036, .03), (6, .064, .185, .052, .027), (5, .045, .2, .066, .023))):
        for k in range(count):
            u = 2*k/(count-1)-1
            root = (wide*u, -.022-.022*(1-u*u)+.012*abs(u), z*(1-.45*u*u)+.012)
            end = (.026*u+.012*sin(3*k+row), -.05-long*(1-.28*abs(u)), .036+.012*row-.012*abs(u))
            mid = add(mul(root, .5), mul(end, .5), (.017*u, .0, .02))
            h.sweep([(p, r*q, .92+.03*i+.05*(k % 2)) for i, (p, q) in enumerate(zip(bend([root, mid, end], 4), (.75, 1, 1.05, 1, .9, .77, .62, .44, .12)))], ("e6dcc8", "dcd0ba")[(k+row) % 2], 9, Z)
    for s in (-1, 1):
        h.sweep([((x*s, y, z), r, 1.04) for x, y, z, r in finer([(.004, -.025, .087, .0125), (.024, -.029, .089, .0155), (.05, -.041, .076, .013), (.07, -.058, .058, .008), (.078, -.056, .049, .003)], 2)], "ebe2cf", 11, Y)
        # Hair behind the ears.
        for k in range(3):
            h.sweep([((s*(.074-.014*k), .012, -.024-.02*k), .02, .92), ((s*(.083-.016*k), -.034, -.03-.02*k), .021, 1), ((s*(.074-.016*k), -.075, -.03-.018*k), .007, 1.04)], ("dcd0ba", "e6dcc8")[k % 2], 9, Z)
    ball(h, (0, -.049, .0845), (.0095, .0085, .006), "7a453a", 10)
    painted(h, here, 6.6, .28, size=.045)
    # A felt hat that has slipped forward, and has lost some of its blue.
    here = len(h.points)
    spine = finer([(0, .046, -.012, .097, .8), (0, .058, -.013, .1, .95), (.0, .074, -.014, .096, 1), (0, .11, -.01, .084, 1), (.004, .18, -.02, .064, 1.02), (.014, .26, -.032, .045, 1.02), (.034, .335, -.036, .031, 1.04), (.066, .392, -.03, .0215, 1.05), (.1, .42, -.02, .0145, 1.08), (.12, .418, -.013, .003, 1.1)], 3)

    def felt(p, a, i, tint):
        c = spine[i][:3]
        crease = .06*sin(2*a+.4*i)*smooth(4, 14, i)+.035*sin(i*1.25+a)*smooth(7, 15, i)
        return add(c, mul(sub(p, c), 1+crease)), mul(tint, 1+.8*crease)
    h.sweep([(q[:3], q[3], q[4]) for q in spine], "7793a8", 30, Z, deform=felt, caps=False)
    hoop(h, [((.099*sin(a), .054+.02*cos(a)*(cos(a) > 0)+.004*sin(2*a+.5), -.012+.097*cos(a)), .0125, 1.03+.05*sin(5*a)) for a in (j*tau/40 for j in range(40))], "8aa3b4", 9)
    painted(h, here, 8.2, .43, size=.06)
    put(m, h, (.004, .487, -.004), spin(X, .06), spin(Z, .2))
    clean(m)
    # The lantern on his lap: iron bars around four panes, a small roof and a ring.
    first = len(m.points)
    cx, cz, y0, y1, w = 0, .137, .132, .247, .046
    iron = "5a5a5c"

    def square(y, q, r=.3):
        """A square with soft corners."""
        out = []
        for k in range(4):
            for b in (-.3, 0, .3):
                a = pi/4+k*pi/2+b
                e = q*(1.0 if b == 0 else 1.03)
                x, z = sin(a)*sqrt(2)*q, cos(a)*sqrt(2)*q
                lim = q
                out.append((cx+max(-lim, min(lim, x*(1 if b else .93))), y, cz+max(-lim, min(lim, z*(1 if b else .93)))))
        return out

    def stack(rows, color):
        last = None
        for y, q, s in rows:
            ids = [m.point(p, tone(color, s)) for p in square(y, q)]
            if last:
                m.strip(last, ids)
            else:
                m.cap(ids[::-1])
            last = ids
        m.cap(last)
    stack([(y0-.012, .048, .7), (y0-.009, .054, .9), (y0-.001, .054, 1.05), (y0+.004, .049, 1.1), (y0+.006, .046, 1)], iron)
    stack([(y1-.004, .046, .8), (y1, .057, .85), (y1+.006, .058, 1.05), (y1+.012, .05, 1.1), (y1+.036, .021, 1.1), (y1+.041, .021, 1.1), (y1+.05, .024, 1.15), (y1+.055, .015, 1.15), (y1+.061, .005, 1.1)], iron)
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.sweep([((cx+.0445*sx, y, cz+.0445*sz), r, 1.05) for y, r in ((y0, .0065), (y0+.01, .0055), (y1-.012, .0055), (y1, .007))], iron, 8, X)
    for k in range(4):
        out = (sin(k*pi/2), 0, cos(k*pi/2))
        side = (cos(k*pi/2), 0, -sin(k*pi/2))
        at = lambda u, y, d=.0445: add((cx, y, cz), mul(out, d), mul(side, u))
        m.sweep([(at(0, y0), .0038, 1.1), (at(0, (y0+y1)/2), .0036, 1.1), (at(0, y1), .0038, 1.1)], iron, 6, side)
        for y in (y0+.04, y0+.078):
            m.sweep([(at(-.044, y), .0034, 1.1), (at(0, y), .0034, 1.1), (at(.044, y), .0034, 1.1)], iron, 6, Y)
        skin(glow, 1, 1, lambda u, v: at(-.043+.086*v, y0+.003+(y1-y0-.005)*u, .0412), lambda u, v: tone(GLOW), out, False)
    ring = (cx, y1+.073, cz)
    hoop(m, [(add(ring, (.015*cos(a), .015*sin(a), .003*cos(a))), .003, 1.1) for a in (j*tau/18 for j in range(18))], iron, 6, Z)
    for i in range(first, len(m.points)):
        p = mul(m.points[i], 1/.03)
        m.colors[i] = mix(m.colors[i], tone("9a6048"), .55*smooth(.12, .4, noise.noise(p)))
    clean(m, first)
    # Things that have come to live on him.
    cushion_moss(m, (-.1, .045, -.09), (.05, .03, .04), 2, 60, .012, .007, MOSSY)
    cushion_moss(m, (.115, .04, -.075), (.045, .022, .05), 5, 60, .012, .007, MOSSY)
    cushion_moss(m, (-.045, .36, -.135), (.034, .014, .03), 7, 44, .01, .006, MOSSY)
    leaf_litter(m, (.045, .388, -.135), .9, .06, "b9743c", 1)
    save(m, "gnome_lamp")
    save(glow, "gnome_lamp_pane")


# --- Snail ---------------------------------------------------------------------------------

SHELL = (-.045, .246, 0)


def coil(a, f=.41):
    """The middle of the shell's tube after this turn, in the plane across Z, and its radius."""
    r = .146*exp(-.139*a)
    # Its mouth sits on the snail's back, and it winds up behind and over the top.
    b = -1.3-a
    return (SHELL[0]+r*cos(b), SHELL[1]+r*sin(b), 0), r*f, r


def snail_lamp():
    m, glow = Relief(), Relief()
    first = len(m.points)
    # The body: x, y of its middle, half its width, half its height.
    spine = finer([(-.292, .012, .008, .006), (-.27, .017, .03, .014), (-.2, .032, .056, .03), (-.1, .044, .072, .042), (.0, .047, .078, .046), (.09, .052, .077, .051), (.155, .075, .067, .06), (.198, .122, .055, .053), (.217, .178, .048, .047), (.225, .228, .051, .05), (.232, .264, .05, .044), (.236, .29, .036, .026), (.238, .303, .004, .003)], 4)
    last = len(spine)-1

    def ring(i):
        a, b = spine[max(0, i-1)], spine[min(last, i+1)]
        way = unit((b[0]-a[0], b[1]-a[1], 0))
        return (spine[i][0], spine[i][1], 0), (-way[1], way[0], 0), spine[i][2], spine[i][3]

    def body(u, v):
        i = round(u*last)
        c, up, w, h = ring(i)
        a = tau*v
        s, k = sin(a), cos(a)
        low = smooth(.12, -.6, k)*smooth(30, 22, i)
        skirt = low*(1+.12*sin(i*1.35)*(abs(s) > .2))
        w *= 1.12+.3*smooth(0, 10, i)*smooth(34, 22, i)
        p = add(c, (0, 0, w*s*(1+.24*skirt)), mul(up, h*k))
        if i < 26:
            p = (p[0], max(p[1], .0), p[2])
        return p

    def face(i, side, lift=0.0):
        """A place on the front of its head: how high, and how far to one side."""
        k = int(i)
        p = mix(body(k/last, .5+side), body((k+1)/last, .5+side), i-k)
        c = mix(spine[k][:2]+(0,), spine[k+1][:2]+(0,), i-k)
        return add(p, mul(unit(sub(p, c)), lift))
    cheeks = [face(37.9, .155*i) for i in (-1, 1)]

    def clay(u, v):
        p = body(u, v)
        k = cos(tau*v)
        i = round(u*last)
        q = mix(tone("d08a6a"), tone("e6bf9a"), smooth(.1, -.7, k)*.9)
        # A blush on both cheeks.
        for c in cheeks:
            q = mix(q, tone("d8745c"), .75*smooth(.021, .006, sqrt(sum(d*d for d in sub(p, c)))))
        net = noise.cell((p[0]*30, p[1]*30, p[2]*30))
        return mul(q, 1+.05*net+.06*wander(p[0]*9, p[1]*9, p[2]*9)-.12*smooth(-.75, -.95, k)*(i < 26))

    sheet(m, last, 30, body, clay)
    # Pressed dots along its sides, as a potter leaves them.
    for s in (-1, 1):
        for i in range(9):
            q = body(.14+.042*i, .5+s*(.235+.012*sin(3*i)))
            ball(m, q, (.0085, .0075, .0055), "e9c9a4", 0)
        # Feelers, eyes that look up, and the short pair below.
        stalk = bend([(.236, .278, .021*s), (.241, .326, .032*s), (.243, .366, .041*s), (.247, .386, .044*s)], 3)
        m.sweep([(p, .0125-.0045*i/9, 1+.012*i) for i, p in enumerate(stalk)], "d8977a", 11, X)
        eye, r = (.248, .397, .045*s), .0205
        ball(m, eye, (r, r, r), "f3e6cf", 26)
        # Pupil and glint follow the round of the eye.
        for way, wide, far, color in (((.7, .7, .1*s), .62, 1.018, "47332e"), ((.72, .98, -.02*s), .17, 1.036, "f3e6cf")):
            way = unit(way)
            p, q = aim(way, Z)
            spot = lambda u, v: add(eye, mul(way, r*far*cos(wide*min(1, u*1.25))*(1 if u < .9 else .95)), mul(p, r*far*sin(wide*min(1, u*1.25))*cos(tau*v)), mul(q, r*far*sin(wide*min(1, u*1.25))*sin(tau*v)))
            skin(m, 5, 28, spot, lambda u, v: tone(color), way)
        root = face(33.6, .1*s)
        m.sweep([(face(33.6, .1*s, -.008), .0085, .95), (add(root, (.012, -.002, .004*s)), .0068, 1), (add(root, (.021, .003, .008*s)), .0075, 1.05), (add(root, (.026, .008, .009*s)), .0025, 1.08)], "d8977a", 9, Y)
    m.sweep([(face(36.5+.95*(k/6)**2, .049*k/6, .0002), .0017-.0006*abs(k/6)**3, 1) for k in range(-6, 7)], "a4654e", 6, Y)
    clean(m, first)
    # The shell. Its amber glass lies between the leads.
    turns = 2.72
    end = turns*tau
    z_of = lambda a: 2.1+.35*min(1, a/end)
    steps, n = 104, 20

    def tube(a, b, k=1.0):
        c, q, r = coil(a)
        out = unit(sub(c, SHELL))
        return add(c, mul(out, q*k*cos(b)), (0, 0, q*k*z_of(a)*sin(b)))
    sheet(glow, steps, n, lambda u, v: tube(end*u, tau*v, .985), lambda u, v: tone(GLOW))
    first = len(m.points)
    lead = "7f5a49"
    for s in (-1, 1):
        # The long lead follows the seam between one turn and the next.
        m.sweep([((lambda c, w: (c[0], c[1], s*w))(*(lambda a: (tube(a, pi*.93), abs(tube(a, pi*.8)[2])*1.0+.003))(end*i/110)), .0092*(1-.5*i/110)+.0008, 1+.06*sin(i*.7)) for i in range(111)], lead, 8, Z)
    # Short leads go across, closer together towards the middle.
    count = 33
    for k in range(count):
        t = (k+.35)/count
        a = end*t**1.12
        _, q, _ = coil(a)
        lean = .16
        hoop(m, [(tube(a+lean*sin(b)**2, b, 1.015), (.0068 if k % 3 else .0082)*(1-.5*t), 1.0+.05*sin(3*b+k)) for b in (j*tau/22 for j in range(22))], lead, 6, unit(cross(sub(coil(a)[0], SHELL), Z)))
    # And one more runs along each side of the widest turns, so that the panes lie like bricks.
    for s in (-1, 1):
        m.sweep([(tube(a, s*(pi*.37+.05*sin(2.2*a)), 1.012), .0058*(1-.4*j/60), 1.02) for j, a in enumerate(.25+(tau*1.3-.25)*j/60 for j in range(61))], lead, 6, Z)
    # Drops of solder where they meet the outside.
    for k in range(count):
        a = end*((k+.35)/count)**1.12
        if a < tau*.93:
            ball(m, tube(a, 0, 1.03), (.0098, .0098, .0098), "96705a", 0)
    for s in (-1, 1):
        c = coil(end)[0]
        ball(m, (c[0], c[1], s*(abs(tube(end, pi/2)[2])+.001)), (.0125, .0125, .008), lead, 14)
    # Its mouth is a thick clay lip that sits on the snail's back, and a seat of clay under it.
    hoop(m, [(tube(.02, b, 1.06), .0125, 1.05+.05*sin(2*b)) for b in (j*tau/26 for j in range(26))], "a8705a", 9, unit((.3, 1, 0)))
    c = coil(0)[0]
    q = coil(0)[1]
    # The snail fills its own front door.
    ball(m, add(c, (.006, 0, 0)), (q*.8, q*.95, q*z_of(0)*.95), "cf8a6b", 24)
    m.sweep([((x, y, 0), r, .95) for x, y, r in finer([(-.17, .04, .03), (-.12, .06, .055), (-.05, .068, .066), (.02, .068, .062), (.075, .07, .046), (.105, .066, .02)], 3)], "bd7f63", 20, Z, deform=lambda p, a, i, t: ((p[0], p[1], p[2]*1.4), t))
    clean(m, first)
    save(m, "snail_lamp")
    save(glow, "snail_lamp_pane")


# --- Candles on a stump --------------------------------------------------------------------

ROOTS = ((.35, 1.0), (1.5, .8), (2.75, .95), (3.9, .7), (5.15, 1.0))


def stump_r(a, y):
    """How far the bark is from the middle, at an angle and a height."""
    r = .183+.012*sin(2*a+.4)+.008*sin(5*a)
    for b, k in ROOTS:
        d = abs(((a-b+pi) % tau)-pi)
        r += k*(.128*exp(-max(0, y)/.052)*exp(-(d/.2)**2)+.022*exp(-(d/.42)**2)*smooth(.3, .05, y))
    ridge = noise.noise((9*cos(a)*1.4, y*3.2, 9*sin(a)*1.4))
    return r+.011*ridge+.004*sin(26*a+3*sin(9*y))


def stump_top(x, z):
    return .292+.05*x-.035*z


def candle_stump():
    m = Relief()
    first = len(m.points)
    rows = [-.03, -.012, .006, .022, .04, .06, .085, .115, .15, .185, .22, .25, .272, .288]

    def bark(u, v):
        k = u*(len(rows)-1)
        i = min(len(rows)-2, int(k))
        y = rows[i]+(rows[i+1]-rows[i])*(k-i)
        a = tau*v
        r = stump_r(a, y)
        x, z = r*sin(a), r*cos(a)
        t = y/.292
        return x, y+(stump_top(x, z)-.292)*smooth(.3, 1, t), z

    def shade(u, v):
        x, y, z = bark(u, v)
        a = tau*v
        ridge = noise.noise((9*cos(a)*1.4, y*3.2, 9*sin(a)*1.4))
        c = mul(mix(tone("6d5342"), tone("94755c"), smooth(-.35, .4, ridge+.3*sin(26*a+3*sin(9*y)))), .82+.25*smooth(-.02, .12, y))
        green = smooth(.05, .4, noise.noise((x*8, y*8+3, z*8))+.35*(z < -.02)-.6*smooth(.12, .3, y)*(z > 0))
        return mix(c, tone("83974a"), .75*green)
    skin(m, len(rows)-1, 110, bark, shade, ("heart", (0, .1, 0)))
    m.mark("log_bark", first)
    # Its old saw cut, a rim of bark around it.
    rim = lambda a, k, y=0.0: (lambda r: (k*r*sin(a), stump_top(k*r*sin(a), k*r*cos(a))+y, k*r*cos(a)))(stump_r(a, .288))
    first = len(m.points)
    skin(m, 1, 110, lambda u, v: rim(tau*v, 1-.06*u, -.004+.002*u), lambda u, v: tone("5f4839", 1.05), Y)
    plainly(m, first)
    cut = len(m.points)
    skin(m, 10, 80, lambda u, v: rim(tau*v, .945*(1-u)+.001, -.003-.004*(1-u)), lambda u, v: tone("cda476", .93+.1*u), Y)
    for k in range(cut, len(m.points)):
        x, _, z = m.points[k]
        m.regions[k] = (30+x/.19-.12, z/.19+.08)
    # Six candles. The oldest have burnt low, and their wax has found its way down the bark.
    wicks = []
    stubs = ((-.02, -.075, .043, .185), (.075, -.045, .034, .128), (-.105, -.02, .036, .098), (.02, .035, .039, .142), (-.055, .085, .031, .066), (.108, .05, .029, .058))
    for i, (x, z, r, high) in enumerate(stubs):
        first = len(m.points)
        y = stump_top(x, z)-.004
        # A puddle of wax that has set around it.

        def pool(u, v):
            a = tau*v
            q = r*(1.05+.62*(1+.3*sin(3*a+i)+.22*sin(5*a+2*i))*u)
            px, pz = x+q*cos(a), z+q*sin(a)
            return px, stump_top(px, pz)-.003+.0125*(1-u**2.5), pz
        skin(m, 4, 34, pool, lambda u, v: tone(WAX[i % 3], 1.12-.06*u), Y)
        clean(m, first)
        wicks.append(candle(m, (x, y, z), r, high, WAX[i % 3], i*1.3+.4, 3+(i % 2)))
    first = len(m.points)
    # Runs over the edge: angle, how far down, thickness.
    for i, (a, low, w, inner) in enumerate(((.12, .13, .0125, .62), (-.12, .2, .0095, .66), (.42, .215, .008, .7), (-.62, .09, .0135, .6), (-.88, .175, .009, .7), (1.05, .15, .0125, .62), (1.32, .21, .008, .72), (2.2, .16, .011, .66), (3.2, .11, .0125, .66), (3.42, .19, .0085, .7), (4.35, .135, .012, .62), (4.62, .2, .0085, .7))):
        path = [rim(a, inner, .001), rim(a, .82, .003), rim(a+.01, .97, .005)]
        for k in range(1, 7):
            y = .286-(.286-low)*k/6
            b = a+.03*sin(2.1*k+i)
            r = stump_r(b, y)+.002
            path.append((r*sin(b), y+(stump_top(r*sin(b), r*cos(b))-.292)*smooth(.3, 1, y/.292), r*cos(b)))
        q = [.55, 1.05, 1.2, 1.1, .95, .85, .85, 1.0, 1.35]
        rows_ = [(p, w*k, 1.12) for p, k in zip(path, q)]
        end = path[-1]
        rows_.append((add(end, (0, -w*1.1, 0)), w*.5, 1.05))
        m.sweep(rows_, WAX[i % 3], 10, (cos(a), 0, -sin(a)), soften=True)
    clean(m, first)
    # Acorn cups with a little wax, set down on the roots.
    for i, (b, far, r) in enumerate(((.35, .268, .03), (5.15, .262, .028), (1.5, .255, .026), (2.75, .27, .025))):
        d = min(abs(((b-c+pi) % tau)-pi) for c, _ in ROOTS)
        x, z = far*sin(b), far*cos(b)
        # The height of the bark at this distance.
        y = 0
        while y < .2 and stump_r(b, y) > far-r*.45:
            y += .002
        y = max(.0, y-.006)
        up = unit((.12*sin(b), 1, .12*cos(b)))
        at = add((x, y, z), mul(up, r*.68))
        acorn_cap(m, at, mul(up, -1), r, "8b5f3c", stalk=False, seed=i, inside=False, fine=False)
        first = len(m.points)
        side, over = aim(up, Z)
        m.profile(at, [(-.004, r*1.02, .9), (.002, r*.99, 1.05), (.001, r*.9, .9)], "9c7048", 30, up, ref=Z, caps=False)
        m.profile(at, [(.0, r*.93, 1.05), (-.002, r*.7, 1.12), (-.003, r*.3, 1.14), (-.003, r*.02, 1.14)], WAX[i % 3], 22, up, ref=Z, caps=False)
        tip = add(at, mul(up, .017), (.002, 0, 0))
        m.sweep([(add(at, mul(up, -.006)), .0028, .9), (add(at, mul(up, .006)), .0026, .7), (tip, .0018, .5)], "4a3a34", 6, X)
        clean(m, first)
        wicks.append(tip)
    # Moss, bracket fungus and what the wind left.
    for i, (a, y, r) in enumerate(((3.05, .05, .055), (3.35, .02, .05), (4.35, .012, .052), (.9, .012, .046), (2.2, .012, .05), (2.0, .27, .036))):
        q = stump_r(a, y)-.012
        cushion_moss(m, around(a, q if y < .2 else q-.02, y-.01), (r, .032+.1*r, r*.8), i, 64, .015, .008, MOSSY)
    for i, (a, y, r) in enumerate(((-1.32, .175, .046), (-1.5, .135, .035), (-1.18, .128, .031))):
        first = len(m.points)
        out = around(a)
        side = (out[2], 0, -out[0])
        root = around(a, stump_r(a, y)-.012, y)

        def bracket(u, v, under=False):
            b = pi*(v-.5)*1.06
            q = r*u*(1+.05*sin(7*b+i))
            h = .2*r*(1-u**2)+.1*r-.03*r*sin(9*u) if not under else -.05*r*(1-u)
            return add(root, mul(out, q*cos(b)*.92), mul(side, q*sin(b)), (0, h if u < 1 else .02*r, 0))
        skin(m, 9, 20, bracket, lambda u, v: mix(tone(("9a7a62", "c9a98a", "a98468")[int(u*6.9) % 3]), tone("f0e2c8"), smooth(.86, 1, u)), Y, False)
        skin(m, 4, 20, lambda u, v: bracket(u, v, True), lambda u, v: tone("ead9bd", .92), (0, -1, 0), False)
        plainly(m, first)
    leaf_litter(m, (.2, .014, .205), .5, .085, "b5743c", 1)
    leaf_litter(m, (-.235, .012, .15), 2.2, .075, "c08a46", 2)
    feet(m, ((-.13, .245, .02), (.255, -.12, .028)), ((-.05, -.27, .11), (.27, .02, .09), (-.27, -.05, .12), (-.045, .235, .08)), 4)
    save(m, "candle_stump")
    print("wicks", [tuple(round(c, 3) for c in p) for p in wicks])


# --- Flame --------------------------------------------------------------------------------

def candle_flame():
    """The one flame of a candle, 1.0 high from its foot at the origin. It is painted as fire_flame in gathering.py is,
    because the same finish makes it glow in its own colors."""
    m = Relief()
    rows = finer([(0, 0, .045), (.035, 0, .1), (.11, .001, .168), (.21, .002, .204), (.31, .001, .21), (.42, -.004, .19), (.54, -.012, .15), (.66, -.016, .106), (.77, -.01, .068), (.87, .01, .038), (.95, .036, .016), (1, .056, .002)], 2)

    def shape(p, a, i, tint):
        # Butter at the heart, orange towards the tip, with a brighter vein up the middle.
        t = p[1]+.035*sin(2*a+.6)
        hot = mix(tone("ffd062"), tone("ffeda6"), smooth(.02, .2, t))
        c = mix(hot, tone("ff9d32"), smooth(.36, .78, t+.07*(1-abs(sin(a)))))
        return p, mix(c, tone("e8542a"), .85*smooth(.8, 1.02, t))
    m.sweep([((x, y, .3*x), max(r, .002), 1) for y, x, r in rows], "ffffff", 24, X, deform=shape, fixed=Y)
    save(m, "candle_flame")


# --- Arch ----------------------------------------------------------------------------------

ARCH_X, ARCH_FOOT, ARCH_RISE = .7, 1.43, .57


def arch_at(t):
    """The middle of a bundle. 0 is its foot, 1 the top of the arch, and it goes on down the other side. For the left one."""
    straight = ARCH_FOOT
    bow = 1.18
    s = t*(straight+bow)
    if s < straight:
        k = s/straight
        return (-ARCH_X-.025*(1-k)**2, s, 0), (0, 1, 0)
    b = (s-straight)/bow*pi/2
    # Broader in its shoulders than a round arch, so that a hat fits through.
    power = lambda q: (abs(q)+1e-9)**.8*(1 if q > 0 else -1)
    at = lambda q: (-ARCH_X*power(cos(q)), ARCH_FOOT+ARCH_RISE*power(sin(q)), 0)
    return at(b), unit(sub(at(b+.03), at(max(0, b-.03))))


def off_arch(t, r, a, side, squash=1.0):
    """A place beside the bundle. The angle goes around it, and 0 is to the outside of the arch."""
    p, way = arch_at(t)
    out = (-way[1], way[0], 0)
    q = add(p, mul(out, r*cos(a)*squash), (0, 0, r*sin(a)))
    return (q[0]*side, q[1], q[2]), (mul(out, cos(a))[0]*side, mul(out, cos(a))[1], sin(a)), (way[0]*side, way[1], 0)


def trumpet(m, at, way, size, color, tip, seed):
    """One honeysuckle flower: a thin tube that flares into two lips, with its stamens out."""
    way = unit(way)
    side, over = aim(way, Y)
    down = unit(add(way, (0, -.55, 0)))
    path = bend([at, add(at, mul(way, size*.45)), add(at, mul(way, size*.72), mul(down, size*.1))], 3)
    m.sweep([(p, size*k, s) for p, k, s in zip(path, (.05, .052, .055, .062, .075, .095, .12), (.95, .97, 1, 1.02, 1.04, 1.06, 1.08))], tip, 7, side, caps=False)
    mouth = path[-1]
    for k, (a, long, wide) in enumerate(((pi/2, .42, .17), (pi/2-1.0, .34, .11), (pi/2+1.0, .34, .11), (-pi/2, .42, .1))):
        out = add(mul(side, cos(a)), mul(over, sin(a)))
        end = add(mouth, mul(out, size*long*.8), mul(way, size*.1*(1 if k < 3 else -.6)))
        blade(m, add(mouth, mul(out, size*.04), mul(way, -size*.03)), end, size*wide, color, up=way, curl=-.25, fold=.1, veins=0, rows=3, columns=2)
    for k in range(2):
        b = pi/2+(k-.5)*.6
        m.sweep([(mouth, size*.014, 1), (add(mouth, mul(way, size*.3), mul(add(mul(side, cos(b)), mul(over, sin(b))), size*.09)), size*.014, 1.05), (add(mouth, mul(way, size*.36), mul(add(mul(side, cos(b)), mul(over, sin(b))), size*.13)), size*.034, 1.1)], "f3d27c", 4, side)


def glow_arch():
    m, glow = Relief(), Relief()
    rng = random.Random(8)
    for side in (-1, 1):
        rods = 7
        for i in range(rods):
            a0 = i*tau/rods+.3*side
            reach = (1.24, 1.1, 1.3, 1.05, 1.2, 1.15, 1.27)[(i*3+(side > 0)) % 7]
            core = i == 0
            rows = []
            count = 34
            for k in range(count+1):
                t = -.02+(reach+.02)*k/count
                turn = a0+2.6*t*(1 if side > 0 else 1.1)
                spread = smooth(.24, 0, t)
                q = .039*(0 if core else 1)*(1-.25*t)+.004*sin(5*t+i)
                p, _, _ = off_arch(max(t, 0), q, turn, side)
                # Planted apart, so that it stands.
                z = (.04+.15*((i*.37) % 1))*(1 if i % 2 else -1)*(0 if core else 1)
                p = add(p, (side*.03*spread*cos(i*2.1), min(t, 0)*2.2, z*spread))
                if t > 1.02:
                    # The thin ends come loose behind the last binding.
                    k_ = (t-1.02)/.28
                    p = add(p, (0, .085*k_*k_*(.4+.6*((i*.61) % 1))+.02*k_, .06*sin(i*2.3)*k_*k_))
                rows.append((p, .0163*(1-.55*max(0, t)/1.3)*(1+.04*sin(i+k*1.7)), .93+.09*sin(k*.8+i)))
            first = len(m.points)
            m.sweep(rows, (WILLOW, "a57c45", WILLOW_DARK, "b98b4d")[(i+(side > 0)) % 4], 7, Z)
            plainly(m, first)
        for t, turns, r in ((.155, 4, .06), (.42, 3, .057), (.76, 3, .055)):
            p, _, way = off_arch(t, 0, 0, side)
            bind(m, p, way, r, turns, .009, ROPE, True, side+t*9)
        # Honeysuckle climbs from the foot.
        first = len(m.points)
        vine = []
        for k in range(47):
            t = .0+.9*k/46
            p, out, _ = off_arch(t, .068+.004*sin(k), 1.2+t*15*side, side)
            if t < .05:
                p = add(p, (side*.03*(1-t/.05), -.012, .05*(1-t/.05)))
            vine.append(p)
        m.sweep([(p, .009*(1-.6*k/46), .95+.08*sin(k)) for k, p in enumerate(vine)], "8f7350", 6, Z)
        count = 19
        for k in range(count):
            t = .1+.8*k/(count-1)
            i = round(t/.9*46)
            p = vine[min(46, i)]
            c, _, way = off_arch(t, 0, 0, side)
            out = unit(sub(p, c))
            across = unit(cross(out, way))
            size = .118*(1-.25*t)*(.9+.2*rng.random())
            for s in (-1, 1):
                lean = unit(add(mul(out, .62), mul(across, s*.85), (0, .22+.2*rng.random(), 0), mul(way, .25*rng.random())))
                # Nothing hangs into the passage.
                _, outer, _ = off_arch(t, 0, 0, side)
                inward = -sum(q*w for q, w in zip(lean, outer))
                if inward > .15:
                    lean = unit(add(lean, mul(outer, inward-.15), (0, .001, .2*(1 if lean[2] > 0 else -1))))
                root = add(p, mul(lean, .008))
                blade(m, root, add(p, mul(lean, size)), size*.29, ("5f8a4c", "6f9a56", "7ba560")[(k+(s > 0)) % 3], up=unit(add(out, (0, .5, 0))), curl=.16, fold=.2, veins=0, rows=6, columns=2, point=.4)
        # Flowers in whorls, sparingly.
        for n_, t in enumerate((.33, .62, .88) if side < 0 else (.5, .8)):
            a = (1.0, .5, 1.0)[n_] if side < 0 else (.9, 1.2)[n_]
            p, out, way = off_arch(t, .062, a, side)
            for k in range(6):
                b = k*tau/6
                lean = unit(add(mul(out, .75), mul(way, .62*cos(b)), mul(unit(cross(out, way)), .75*sin(b))))
                trumpet(m, add(p, mul(lean, .012)), lean, .105*(1-.1*(k % 2)), "fbf1d6", ("e79aa6", "f6dfb2")[k % 2], k)
            ball(m, add(p, mul(out, .008)), (.017, .017, .017), "7f9a50", 0)
        plainly(m, first)
        feet(m, ((side*.79, .09, .034), (side*.64, -.13, .03)), ((side*.76, -.17, .13), (side*.68, .19, .12)), 3+side)
    # Where they cross, one long binding holds them both.
    top = (0, ARCH_FOOT+ARCH_RISE, 0)
    bind(m, top, X, .073, 7, .0095, ROPE, True, 1.0)
    # The lights: one dark thread winds through it all.
    first = len(m.points)
    lights = 40
    thread, places = [], []
    per = 5
    for k in range(lights*per+1):
        s = -1+2*k/(lights*per)
        side = -1 if s < 0 else 1
        t = .1+.9*(1-abs(s))
        turn = 9.5*tau*(1-abs(s))*side
        p, out, _ = off_arch(t, .079+.005*sin(k*1.1), turn*side+.8, side)
        thread.append(p)
        if k % per == 2:
            places.append((p, out))
    m.sweep([(p, .0042, 1) for p in thread], "544a40", 5, Z)
    for k, (p, out) in enumerate(places):
        way = unit(add(out, (0, -.35, 0)))
        m.sweep([(add(p, mul(way, -.002)), .006, .9), (add(p, mul(way, .011)), .011, 1), (add(p, mul(way, .021)), .0175, 1.1)], "5f5244", 7, X if abs(way[0]) < .8 else Y)
        side, over = aim(way, Z)
        at = add(p, mul(way, .013))
        rows = ((0, .012), (.009, .0185), (.021, .0212), (.034, .017), (.046, .0085), (.053, .0008))
        skin(glow, 5, 9, lambda u, v: add(at, mul(way, rows[round(u*5)][0]), mul(side, rows[round(u*5)][1]*cos(tau*v)), mul(over, rows[round(u*5)][1]*sin(tau*v))), lambda u, v: tone(GLOW), ("heart", add(at, mul(way, .02))))
    clean(m, first)
    save(m, "glow_arch")
    save(glow, "glow_arch_pane")


# --- Acorns on a line ----------------------------------------------------------------------

LINE, ROPE_Y = 1.6, 1.44


def oak_leaf(m, root, way, face, size, color):
    """A small oak leaf with round lobes."""
    first = len(m.points)
    way = unit(way)
    side = unit(cross(way, face))
    up = cross(side, way)

    def place(t, v):
        s = 2*v-1
        w = size*(.05+.27*sin(pi*min(1, t**1.25*.96+.03))**.8*(.72+.28*cos(tau*(3.6*t-.62))))
        return add(root, mul(way, size*t), mul(side, w*s), mul(up, size*(.1*sin(pi*t)-.12*t*t)+.18*abs(w*s)))
    sheet(m, 18, 6, place, lambda t, v: tone(color, .9+.14*t+.2*(abs(2*v-1) < .2)), False, back=.0025)
    plainly(m, first)


def acorn_line():
    m, glow = Relief(), Relief()
    for x in (-LINE/2, LINE/2):
        # A hazel stick with a fork, just as it was cut from the hedge.
        crotch = (x+.004, 1.37, 0)
        twig(m, [(x-.004, -.07, .002), (x-.006, .3, .004), (x+.008, .72, -.004), (x-.004, 1.08, .003), crotch], .0315, .0265, HAZEL, .7, cuts=(True, False), steps=5, n=14, knots=.12, every=7)
        twig(m, [add(crotch, (0, -.035, 0)), add(crotch, (.022, .045, .03)), add(crotch, (.052, .125, .05)), add(crotch, (.06, .215, .058))], .0225, .0155, HAZEL, 1.4, cuts=(False, True), steps=4, n=12, knots=.12)
        twig(m, [add(crotch, (0, -.035, 0)), add(crotch, (-.024, .04, -.03)), add(crotch, (-.055, .11, -.05)), add(crotch, (-.07, .175, -.054))], .0215, .0145, HAZEL, 2.1, cuts=(False, True), steps=4, n=12, knots=.12)
        # A side shoot that was trimmed, and one that was not.
        twig(m, [(x+.006, .86, .0), (x+.028, .895, .022), (x+.036, .915, .03)], .013, .011, HAZEL, .3, cuts=(False, True), steps=3, n=9)
        twig(m, [(x-.002, 1.12, .0), (x-.022, 1.165, .024), (x-.03, 1.22, .034)], .0085, .005, HAZEL, .9, cuts=(False, True), steps=3, n=8)
        for a, high, size in ((.7, 1.2, .06), (2.6, 1.225, .055)):
            first = len(m.points)
            blade(m, (x-.029, high, .033), (x-.029+size*cos(a), high+.014, .033+size*sin(a)*.8), size*.4, ("86a552", "76984a")[a > 1], curl=.12, veins=4, teeth=.16, rows=8, columns=4, heart=.4, point=.6)
            plainly(m, first)
        bind(m, (x+.003, 1.335, 0), Y, .029, 4, .007, ROPE, True, 1.2)
        # The rope lies in the fork and is wound once around it.
        first = len(m.points)
        hoop(m, [((x+.037*cos(a), ROPE_Y-.052+.01*sin(2*a), .037*sin(a)), .0098, 1+.06*sin(8*a)) for a in (j*tau/26 for j in range(26))], ROPE, 7)
        plainly(m, first)
        feet(m, ((x+(.055 if x < 0 else .055), .042, .026), (x-.05, .03, .022)), ((x+.02, -.06, .13),), 5)
    path = line_path(ROPE_Y, .15)
    first = len(m.points)
    m.sweep([(p, .0098, .96+.08*(i % 2)) for i, p in enumerate(line_path(ROPE_Y, .15, 65))], ROPE, 7, Y)
    plainly(m, first)
    for i in range(7):
        t = (i+.5)/7+.012*sin(4*i+1)
        k = t*(len(path)-1)
        x, y, _ = mix(path[int(k)], path[int(k)+1], k-int(k))
        r = (.058, .053, .062, .056, .06, .052, .058)[i]
        hang = (.055, .085, .05, .075, .048, .09, .06)[i]
        lean = unit((.07*sin(3*i+1), 1, .05*cos(5*i)))
        rim = add((x, y-hang-r*.95, 0), O)
        top = add(rim, mul(lean, r*1.0))
        cord(m, [(x, y+.012, .0), (x+.001, y-.012, .001), mix((x, y, 0), top, .6), add(top, mul(lean, -.012))], .0042, "a88858")
        first = len(m.points)
        for s in (-1, 1):
            hoop(m, [((x+s*.007, y+.0135*cos(a), .0135*sin(a)), .0042, 1) for a in (j*tau/14 for j in range(14))], "a88858", 5, X)
        plainly(m, first)
        acorn_cap(m, rim, lean, r*1.1, ("8b5f3c", "7f5838", "94683f")[i % 3], seed=i, inside=False, fine=False)
        first = len(m.points)
        side, over = aim(lean, Z)
        m.profile(rim, [(-.003, r*1.1, .8), (-.0045, r*1.04, .9), (-.002, r*.9, .7)], "a87d52", 36, lean, ref=side, caps=False)
        nut = finer([(.006, .95), (.25, .985), (.6, .99), (1.0, .92), (1.35, .75), (1.6, .5), (1.74, .24), (1.8, .1)], 3)
        shape = lambda u, a, q=0.0: (lambda h, w: add(rim, mul(lean, -r*h), mul(side, (r*w+q)*cos(a)), mul(over, (r*w+q)*sin(a))))(*nut[min(len(nut)-1, round(u*(len(nut)-1)))])
        skin(glow, len(nut)-1, 22, lambda u, v: shape(u, tau*v), lambda u, v: tone(GLOW), ("heart", add(rim, mul(lean, -r*.8))))
        # Fine ribs follow the glass, and meet in its brown point.
        for b in range(7):
            a = b*tau/7+i
            m.sweep([(shape(j/10, a+.05*sin(j*.7+b), .0006), .0023-.0005*j/10, 1.05) for j in range(11)], "8f6236", 5, add(mul(side, -sin(a)), mul(over, cos(a))))
        m.profile(rim, [(-r*1.68, r*.4, .85), (-r*1.75, r*.27, 1), (-r*1.82, r*.13, 1), (-r*1.92, r*.07, 1.05), (-r*2.05, r*.02, 1.1)][::-1], "8a5d38", 12, lean, ref=side)
        plainly(m, first)
        if i in (1, 3, 5, 6):
            for s in ((-1, 1) if i != 5 else (1,)):
                oak_leaf(m, add(top, (0, -.004, 0)), (s*.8, -.35, .35-.5*(i % 3 == 0)), (0, .8, .6), .088, ("8aa552", "a5964a", "77964a")[(i+(s > 0)) % 3])
    save(m, "acorn_line_0")
    save(glow, "acorn_line_pane")


# --- Dandelion -----------------------------------------------------------------------------

CLOCK = (.012, 1.005, .02)


def lion_leaf(m, root, a, long, wide, high, color, seed=0):
    """The leaf that gave the dandelion its name, with teeth that point back to its root."""
    out = around(a)
    side = cross(out, Y)
    teeth = 5

    def edge(t):
        body = (.26+.74*smooth(0, .75, t))*smooth(1.06, .8, t)
        k = (t*teeth+.12*sin(seed+3*t)) % 1
        # Each tooth is broad at its lower side and comes in slowly above it.
        return wide*body*(.3+.7*(smooth(0, .1, k)*(1-.92*smooth(.1, 1, k)) if t < .8 else 1))+.0035

    def place(t, v):
        s = 2*v-1
        w = edge(t)*s
        back = .022*abs(s)*(t < .86)*((t*teeth) % 1 < .45)
        q = max(0, t*long-back)
        h = high*sin(pi*min(1, t**.8*.9))+.004+.32*abs(w)-.006*(1-abs(s))
        turn = .07*sin(2*t*pi+seed)*long
        return add(root, mul(out, q), mul(side, w+turn*t), (0, h, 0))

    def shade(t, v):
        s = abs(2*v-1)
        c = mix(tone(color), tone("b98a78"), .75*max(0, 1-s*5)*(1-.6*t))
        return mul(c, .88+.2*t+.1*(s > .8)+.06*sin(9*t+seed))
    sheet(m, 45, 6, place, shade, False, back=.004)


def dandelion_lamp():
    m, glow = Relief(), Relief()
    first = len(m.points)
    path = bend([(.0, -.03, .0), (-.004, .1, -.004), (-.026, .4, -.016), (-.014, .7, -.004), add(CLOCK, (0, -.045, -.002))], 7)
    last = len(path)-1
    m.sweep([(p, .0215-.0065*i/last, 1) for i, p in enumerate(path)], "c79a86", 18, Z, deform=lambda p, a, i, c: (p, mul(mix(tone("c98a80"), tone("b7c07c"), smooth(.05, .95, i/last)+.12*sin(3*a+.2*i)), .9+.14*i/last+.035*sin(7*a))))
    # Green bracts fold back below the clock.
    at = add(CLOCK, (0, -.036, 0))
    m.profile(at, [(-.016, .015, .9), (-.006, .024, 1), (.004, .03, 1.04), (.014, .031, 1), (.022, .026, .9)], "93ad5c", 22)
    for k in range(13):
        a = k*tau/13
        n_ = around(a)
        tip = add(at, around(a+.08*sin(3*k), .062+.006*sin(5*k), -.05-.012*(k % 3)))
        blade(m, add(at, mul(n_, .026), (0, .004, 0)), tip, .0088, ("8aa656", "9cb866")[k % 2], up=add(n_, (0, .4, 0)), curl=.28, fold=.2, veins=0, rows=6, columns=2)
    clean(m, first)
    # The seeds. Each stands on its own thin stalk, with a star of down at its end.
    core = .046
    skin(glow, 12, 20, lambda u, v: add(CLOCK, (core*sin(pi*u)*cos(tau*v), core*cos(pi*u), core*sin(pi*u)*sin(tau*v))), lambda u, v: tone(GLOW), ("heart", CLOCK))
    first = len(m.points)
    count = 92
    rng = random.Random(21)
    gone = unit((.62, .42, .66))
    for k in range(count):
        y = 1-2*(k+.5)/count
        a = k*GOLDEN
        n_ = (sqrt(1-y*y)*cos(a), y, sqrt(1-y*y)*sin(a))
        toward = sum(p*q for p, q in zip(n_, gone))
        if y < -.86 or toward > .79 or (toward > .7 and k % 2):
            # Bare places on the core, where seeds have left.
            continue
        n_ = unit(add(n_, (rng.uniform(-.05, .05), rng.uniform(-.05, .05), rng.uniform(-.05, .05))))
        side, over = aim(n_, Y)
        hub = .163+.012*rng.random()
        spot = lambda r, b=0.0, w=0.0: add(CLOCK, mul(n_, r), mul(side, w*cos(b)), mul(over, w*sin(b)))
        # The seed itself, brown and narrow.
        m.sweep([(spot(core-.004), .0028, .8), (spot(core+.012), .0044, 1), (spot(core+.022), .0032, 1.05), (spot(core+.03), .0016, 1.1)], "8f6a48", 5, side)
        m.sweep([(spot(core+.026), .0015, 1), (spot(hub), .0015, 1.05)], "e9dfca", 4, side, caps=False)
        rays = 12
        turn = rng.uniform(0, tau)
        tips = []
        for j in range(rays):
            b = turn+j*tau/rays
            long = .055*(1+.12*sin(5*j+k))
            tip = spot(hub+.056+.007*sin(3*j+k), b, long)
            tips.append(tip)
            c, s = cos(b), sin(b)
            across = add(mul(side, -s), mul(over, c))
            w = .0019
            root = [m.point(add(spot(hub-.002), mul(q, w)), tone("e6dcc8")) for q in (across, mul(add(across, mul(n_, 1.7)), -.5), mul(add(across, mul(n_, -1.7)), -.5))]
            mid = [m.point(add(mix(spot(hub), tip, .55), mul(q, w*.8), mul(n_, -.006)), tone("f6efe2")) for q in (across, mul(add(across, mul(n_, 1.7)), -.5), mul(add(across, mul(n_, -1.7)), -.5))]
            end = m.point(tip, tone("fffaf0"))
            fs = []
            for q in range(3):
                fs += [(root[q-1], root[q], mid[q]), (mid[q], mid[q-1], root[q-1]), (mid[q-1], mid[q], end)]
            p0, p1, p2 = (m.points[i] for i in fs[0])
            if sum(u*v for u, v in zip(cross(sub(p1, p0), sub(p2, p0)), sub(mul(add(p0, p1, p2), 1/3), mix(spot(hub), tip, .28)))) < 0:
                fs = [f[::-1] for f in fs]
            m.faces += fs
        # What shines: a bead where the star begins, and every third tip.
        for p, r in [(spot(hub+.001), .0052)]+[(tips[j], .005) for j in range(k % 3, rays, 3)]:
            ids = [glow.point(add(p, mul(q, r)), tone(GLOW)) for q in (n_, side, over, mul(side, -1), mul(over, -1), mul(n_, -1))]
            for j in range(4):
                glow.faces += [(ids[0], ids[1+j], ids[1+(j+1) % 4]), (ids[5], ids[1+(j+1) % 4], ids[1+j])]
    # Small pits show where the lost seeds sat.
    side, over = aim(gone, Y)
    for k in range(9):
        q, b = .7*sqrt((k+.4)/9), k*GOLDEN
        n_ = unit(add(gone, mul(side, q*cos(b)), mul(over, q*sin(b))))
        ball(m, add(CLOCK, mul(n_, core)), (.0036, .0036, .0036), "9a7650", 0)
    clean(m, first)
    first = len(m.points)
    for k in range(8):
        a = k*tau/8+.25+.12*sin(3*k)
        lion_leaf(m, around(a, .012, -.006), a, (.242, .205, .235, .19)[k % 4], .047-.006*(k % 2), (.07, .115, .055, .13)[k % 4], ("6f9a48", "7fa852", "648e42")[k % 3], k*1.3)
    # A bud that is still shut.
    p = bend([(.02, -.02, .015), (.05, .1, .035), (.088, .2, .056), (.098, .262, .06)], 4)
    m.sweep([(q, .0085-.0015*i/12, .92+.012*i) for i, q in enumerate(p)], "bd9a80", 10, X)
    top = p[-1]
    way = unit((.16, 1, .06))
    m.profile(top, [(-.006, .008, .85), (.004, .0195, .95), (.02, .0225, 1), (.04, .0175, 1.03), (.052, .012, 1)], "8aa656", 14, way)
    for k in range(9):
        a = k*tau/9
        s, o = aim(way, Z)
        d = add(mul(s, cos(a)), mul(o, sin(a)))
        blade(m, add(top, mul(d, .018), mul(way, .004)), add(top, mul(d, .0115), mul(way, .058)), .0068, ("93b05c", "7f9c4e")[k % 2], up=d, curl=.18, fold=.1, veins=0, rows=5, columns=2)
        if k < 5:
            blade(m, add(top, mul(d, .016)), add(top, mul(d, .034), mul(way, -.012)), .005, "8aa656", up=way, curl=.2, veins=0, rows=4, columns=2)
    m.profile(add(top, mul(way, .044)), [(0, .0115, 1.12), (.014, .0095, 1.18), (.021, .003, 1.2)], "f7c23e", 12, way, deform=lambda p, a, i, c: (add(p, mul(way, .004*(i > 0)*sin(6*a))), c))
    clean(m, first)
    pebble(m, (-.085, .006, .1), (.03, .02, .026), PEBBLES[0], 2, .4, moss=.4)
    save(m, "dandelion_lamp")
    save(glow, "dandelion_lamp_pane")


if __name__ == "__main__":
    run([fern_light, lily_lamp, gnome_lamp, snail_lamp, candle_stump, candle_flame, glow_arch, acorn_line, dandelion_lamp])
