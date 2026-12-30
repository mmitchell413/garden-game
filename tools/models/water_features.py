"""Build the water features: tiered fountain, reflecting pool, water channel, lily tub, hand pump, clam fountain,
bamboo spout basin, log trough spring, little waterfall and arched bridge.

    python tools/models/water_features.py [-- NAME ...]

then finish.py with the same names, and paint_marks.py for the bridge and the pump. See docs/modeling.md.

NAME_water is a still surface with a shader of its own. Falling water is drawn by src/world/water_decor.gd, which
has to agree with this script on where each lip and spout is.
"""
import random
import sys
from math import atan2, cos, pi, sin, sqrt, tau
from pathlib import Path

import bpy  # noqa: F401  Has to come before mathutils outside Blender.
from mathutils import noise

sys.path.insert(0, str(Path(__file__).resolve().parent))
from kit.core import GOLDEN, O, X, Y, Z, add, cross, finer, mix, mul, smooth, sub, tone, unit  # noqa: E402
from kit.files import hung, run, save  # noqa: E402
from kit.marks import clean, plainly  # noqa: E402
from kit.palette import BAMBOO, BAMBOO_GREEN, BARK, CREAMY, HONEY, OAK, PEBBLES, ROPE, SHELLS, WALNUT, WATER, WILLOW, WILLOW_DARK  # noqa: E402
from kit.place import around, bend, put, spin, wander  # noqa: E402
from kit.plants import bloom, cushion_moss, grass, leaf, leafy, lily_pad, petal, tuft  # noqa: E402
from kit.relief import Relief  # noqa: E402
from kit.rope import wound  # noqa: E402
from kit.shapes import ball, collar, hoop, rod, sheet, skin, soft  # noqa: E402
from kit.shells import scallop, whelk  # noqa: E402
from kit.stone import pebble, rock, stone  # noqa: E402
from kit.wood import STOUT, beam, board, cane, lathe, sawn, turned  # noqa: E402

GREY = "c2b9a8"
GREYS = ("c2b9a8", "b8ae9f", "cbc2b0", "b3aca2", "c8bba6")
WET = "6f6a60"
FERN = ("6f9345", "5f8540", "7f9f4e")
IRIS = ("5f8a4a", "76a052", "6b9850")


def pool(m, outline, y, columns=28, rows=7):
    """A still surface inside an outline, given as a function from an angle to a radius or to (x, z)."""
    def place(u, v):
        q = outline(tau*v)
        x, z = q if isinstance(q, tuple) else (q*sin(tau*v), q*cos(tau*v))
        return x*u, y, z*u
    skin(m, rows, columns, place, lambda u, v: tone(WATER, 1.05-.1*u), Y)


def chip(a, b, c=0.0):
    return noise.noise((a*3.1+c, b*3.1, c*1.7))


def frond(m, root, way, long, seed=0, pairs=9, color=None):
    """One fern frond that arches out and curls over at its tip."""
    out = unit((way[0], 0, way[2]))
    side = cross(out, Y)
    path = [add(root, mul(out, long*(.1*t+.75*t*t)), (0, long*way[1]*(1.5*t-1.05*t*t), 0)) for t in (i/12 for i in range(13))]
    color = color or FERN[seed % 3]
    rod(m, path, .0055, "6f7f3c", 5, end=.002, curve=False)
    for i in range(1, pairs+1):
        k = i/(pairs+1)
        j = min(11, int(k*12))
        p = mix(path[j], path[j+1], k*12-j)
        along = unit(sub(path[j+1], path[j]))
        size = long*.33*(sin(pi*(.12+.86*k)))**.8
        for s in (-1, 1):
            leaf(m, p, add(mul(side, s), mul(along, .55), (0, .12, 0)), size, (color, FERN[(seed+i) % 3])[i % 2], .15*s)
    leaf(m, path[-2], sub(path[-1], path[-2]), long*.12, color)


def fern(m, at, long, count=7, seed=0, turn=None, spread=tau):
    for i in range(count):
        a = (turn or 0)+spread*((i+.5)/count-.5)+.2*sin(3*i+seed)
        frond(m, at, (sin(a), .62+.22*sin(2.3*i+seed), cos(a)), long*(.8+.25*((i*.618+seed*.3) % 1)), seed+i)


def creep(m, at, size, seed=0, *turns):
    """Moss that has crept over an edge."""
    part = Relief()
    cushion_moss(part, (0, -.012, 0), (size[0], size[1], size[2]), seed, 60)
    put(m, part, at, *turns)


# --- Tiered fountain -----------------------------------------------------------------------

LOW, MIDDLE, HIGH = .275, .9, 1.345  # Where the water stands in the three bowls.


def tiered_fountain():
    m = Relief()

    # The basin has eight lobes, with a carved flower on each.
    def lobes(p, a, row, tint):
        k = 1+.035*abs(cos(4*a))**.7-.02
        joint = smooth(.05, 0, abs(((a/tau*8+.5) % 1)-.5))
        spot = chip(3*sin(a), p[1]*2, 3*cos(a))
        return (p[0]*k, p[1], p[2]*k), mul(tint, 1-.2*joint*(p[1] > .05)+.1*spot)
    first = len(m.points)
    m.profile(O, finer([(-.05, .88, .62), (0, .9, .8), (.045, .9, .98), (.07, .87, .95), (.095, .825, .8), (.2, .81, .98), (.25, .83, .92), (.275, .88, .9), (.3, .905, 1.03), (.33, .905, 1.1), (.35, .885, 1.12),
                        (.352, .8, 1.06), (.335, .765, .9), (.27, .75, .68), (.13, .72, .5), (.11, .01, .48)], 2), GREY, 128, deform=lobes, caps=False)
    for i in range(8):
        a = tau*(i+.5)/8
        out = (sin(a), 0, cos(a))
        bloom(m, add(mul(out, .822), (0, .175, 0)), out, .062, "d6cdbb", sides=16)
        ball(m, add(mul(out, .842), (0, .175, 0)), (.017, .017, .017), "cfc09a", 10)
    # The stem, with a ring of upright leaves.
    soft(m, (0, .1, 0), [(0, .2, .6), (.06, .21, .8), (.1, .17, .95), (.14, .12, .85), (.2, .1, .95), (.36, .075, 1), (.5, .07, 1), (.56, .09, .95), (.6, .13, .85), (.66, .16, .8)], GREY, 36, caps=False)
    for i in range(8):
        a = tau*i/8
        petal(m, around(a, .1, .22), a, .9, 1.5, .24, .05, "cdc4b2", "d9d0bf", .2, 8, 6, .8)
    plainly(m, first)

    def flutes(count, deep):
        def shape(p, a, row, tint):
            # Scalloped, and lower where the water runs over.
            r = sqrt(p[0]**2+p[2]**2)
            k = 1+deep*cos(count*a)*smooth(.1, .3, r)
            return (p[0]*k, p[1]-.018*max(0, cos(count*a))**3*smooth(.8, 1, r/widest), p[2]*k), mul(tint, 1+.12*cos(count*a)*(r > .1)+.07*chip(2*p[0], p[1], 2*p[2]))
        return shape
    first = len(m.points)
    widest = .53
    m.profile((0, .7, 0), finer([(0, .1, .6), (.03, .2, .72), (.08, .35, .86), (.14, .46, .96), (.19, .515, 1.04), (.215, .53, 1.1), (.225, .515, 1.14), (.215, .48, 1), (.17, .42, .7), (.13, .25, .55), (.13, .01, .5)], 2), GREY, 112, deform=flutes(8, .045), caps=False)
    soft(m, (0, .82, 0), [(0, .1, .6), (.05, .11, .85), (.09, .08, .95), (.2, .055, 1), (.3, .05, 1), (.34, .07, .9), (.38, .09, .82)], GREY, 28, caps=False)
    widest = .29
    m.profile((0, 1.19, 0), finer([(0, .07, .6), (.03, .14, .78), (.08, .225, .95), (.13, .275, 1.05), (.155, .29, 1.12), (.165, .278, 1.16), (.155, .25, 1), (.12, .2, .7), (.11, .01, .5)], 2), GREY, 84, deform=flutes(6, .05), caps=False)
    # A stone lily on top, about to open. The water wells up from it.
    soft(m, (0, 1.29, 0), [(0, .05, .6), (.03, .05, .8), (.06, .036, .9), (.09, .04, .95), (.13, .055, .9), (.2, .05, .9), (.25, .02, .8), (.255, .003, .8)], "cfc6b4", 20)
    for ring, (count, size, low) in enumerate(((5, .2, .75), (5, .19, .95))):
        for k in range(count):
            petal(m, (0, 1.37, 0), tau*(k+ring/2)/count, low-.4*(1-ring), 1.75 if ring else 1.55, size, .058, "cdc4b2", "ddd4c4", .4, 9, 6, .75)
    plainly(m, first)
    for i, (a, y, r, s) in enumerate(((.5, .355, .845, .1), (2.6, .35, .85, .13), (4.4, .355, .84, .085), (3.6, .03, .9, .1), (5.6, .02, .9, .12))):
        creep(m, around(a, r, y), (s, .05, s*.6), i, spin(Y, a), *((spin((cos(a), 0, -sin(a)), .9),) if y < .1 else ()))
    creep(m, around(1.2, .5, .925), (.05, .03, .035), 9, spin(Y, 1.2))
    grass(m, [around(a, .97)[::2] for a in (.3, 1.5, 2.9, 4.1, 5.3)], .15)
    save(m, "tiered_fountain")
    m = Relief()
    pool(m, lambda a: .765*(1+.035*abs(cos(4*a))**.7-.02), LOW, 48)
    pool(m, lambda a: .475, MIDDLE, 32, 4)
    pool(m, lambda a: .245, HIGH, 24, 3)
    clean(m)
    save(m, "tiered_fountain_water")


# --- Reflecting pool -----------------------------------------------------------------------

def slab(m, x, z, w, d, high, seed, color, low=-.04, fine=16):
    """A dressed stone with worn corners and a chipped top. Its middle is x, z."""
    first = len(m.points)

    def place(u, v):
        a, b = pi*u, tau*v
        way = (sin(b)*sin(a), cos(a), cos(b)*sin(a))
        k = sum(abs(q)**9 for q in way)**(-1/9)
        q = mul(way, k)
        rough = 1+.018*chip(q[0]*w*5, q[2]*d*5, seed)
        return x+q[0]*w/2*rough, low+(high-low)*(q[1]+1)/2+.006*chip(q[0]*w*3, q[2]*d*3, seed+5)*(q[1] > .8), z+q[2]*d/2*rough
    skin(m, fine, 2*fine, place, lambda u, v: mul(tone(color), (.74+.34*smooth(1, .1, u))*(1+.13*chip(3*cos(tau*v), 3*u, seed)+.1*chip(8*u, 9*v, seed+2))), ("heart", (x, high/2, z)))
    plainly(m, first)


POOL = (1.08, .43)


def reflecting_pool():
    m = Relief()
    w, d = POOL
    edge = .15
    # The rim: long stones with a wide joint here and there, and a square one at each corner.
    n = 0
    for s in (-1, 1):
        x = -w
        for i, share in enumerate((.24, .29, .22, .25) if s > 0 else (.27, .21, .28, .24)):
            long = 2*w*share
            slab(m, x+long/2, s*(d+edge/2), long-.012, edge, .15+.006*sin(3*n), n, GREYS[n % 5])
            x += long
            n += 1
        z = -d
        for share in (.46, .54) if s > 0 else (.56, .44):
            long = 2*d*share
            slab(m, s*(w+edge/2), z+long/2, edge, long-.012, .15+.006*sin(3*n), n, GREYS[n % 5])
            z += long
            n += 1
        for t in (-1, 1):
            slab(m, s*(w+edge/2), t*(d+edge/2), edge+.05, edge+.05, .2, 30+n, GREYS[(n+t) % 5])
            first = len(m.points)
            soft(m, (s*(w+edge/2), .195, t*(d+edge/2)), [(0, .06, .7), (.015, .062, .9), (.03, .045, .85), (.045, .06, .95), (.075, .078, 1.04), (.11, .072, 1.1), (.135, .045, 1.14), (.145, .003, 1.15)], "cfc6b4", 24)
            plainly(m, first)
    first = len(m.points)
    # Dark, smooth walls below the water.
    m.plane()
    for s in (-1, 1):
        skin(m, 2, 8, lambda u, v: (w*(2*v-1), .13-.12*u, s*d), lambda u, v: tone(WET, .9-.3*u), (0, 0, -s), wraps=False)
        skin(m, 2, 4, lambda u, v: (s*w, .13-.12*u, d*(2*v-1)), lambda u, v: tone(WET, .9-.3*u), (-s, 0, 0), wraps=False)
    plainly(m, first)
    for i, (x, z, r) in enumerate(((-.62, d+.07, .1), (.35, -d-.06, .13), (w+.13, .2, .09), (-w-.12, -.12, .1), (.8, d+.02, .06))):
        creep(m, (x, .125, z), (r, .045, r*.55), i+3, spin(Y, 0 if abs(z) > .4 else pi/2))
    # Irises in one corner.
    for x, z, h in ((-.93, -.3, .52), (-.83, -.33, .44), (-.97, -.2, .38)):
        tuft(m, (x, .08, z), h*.32, h, 6, .017, IRIS, x*9)
    for i, (x, z, h) in enumerate(((-.9, -.27, .6), (-.8, -.31, .52))):
        rod(m, [(x, .08, z), (x+.01, .08+h*.5, z+.01), (x+.02, .08+h, z+.02)], .008, "6f8a45", 7)
        iris_flower(m, (x+.02, .08+h, z+.02), .085, i)
    grass(m, ((-1.2, .62), (.2, .64), (1.24, -.5), (-.5, -.65), (1.28, .3)), .13)
    save(m, "reflecting_pool")
    m = Relief()
    skin(m, 10, 22, lambda u, v: (w*(2*v-1), .108, d*(2*u-1)), lambda u, v: tone(WATER), Y, wraps=False)
    clean(m)
    save(m, "reflecting_pool_water")
    goldfish()


def iris_flower(m, at, r, seed=0):
    """Three petals that hang, and three that stand."""
    for i in range(3):
        petal(m, at, tau*i/3+seed, .5, -1.0, r*1.25, r*.36, "9b8cc4", "b6a8d8", .3, 9, 7, .7, base="f0cf6a", warm=.3)
        petal(m, add(at, (0, .004, 0)), tau*(i+.5)/3+seed, 1.15, 1.75, r*1.1, r*.27, "8a7ab8", "a99ad0", .35, 8, 6, .75)
    ball(m, at, (r*.13, r*.2, r*.13), "7f9a4e", 10)


def goldfish():
    """A goldfish that shows just below the surface: almost flat, and seen from above. It swims to +Z."""
    m = Relief()

    def body(u, v):
        t = u
        wide = .034*sin(pi*(.04+.9*t**.75))**.8*(1-.45*t)
        a = tau*v
        return wide*cos(a), .012*sin(a)*(wide/.034), .075-.15*t
    skin(m, 14, 14, body, lambda u, v: mix(tone("ee7434", 1.16), tone("fbe6c8", 1.05), smooth(.1, .3, sin(9*u+2)*cos(tau*v))*.9), ("heart", O))
    for s in (-1, 1):
        for x, z, out, back, long, wide in ((.002, -.06, .62, -.78, .07, .017), (.026, .028, .85, -.5, .036, .012)):
            def fin(u, v):
                w = wide*sin(pi*(.12+.8*u))**.7*(2*v-1)
                return s*(x+out*long*u-back*w), .004-.002*u, z+back*long*u+out*w
            skin(m, 7, 5, fin, lambda u, v: mix(tone("f6a468", 1.12), tone("8fb8a8"), .2+.35*u), Y, wraps=False)
        ball(m, (s*.017, .008, .052), (.004, .004, .004), "3a3034", 0)
    clean(m)
    save(m, "goldfish")


# --- Water channel -------------------------------------------------------------------------

RILL = .085
POOL_RING = .365


def water_channel():
    for part in range(2):
        m = Relief()
        n = part*20
        for s in (-1, 1):
            x = -.4
            for share in ((.36, .27, .37), (.3, .4, .3))[(part+(s > 0)) % 2]:
                long = .8*share
                slab(m, x+long/2, s*.185, long-.01, .12, .125+.012*sin(5*n), n, GREYS[(n+part) % 5], fine=10)
                x += long
                n += 1
        first = len(m.points)
        skin(m, 2, 8, lambda u, v: (.8*(v-.5), .05, .15*(2*u-1)), lambda u, v: tone(WET, .6), Y, wraps=False)
        plainly(m, first)
        creep(m, (-.17+.3*part, .1, .2-.4*part), (.1, .04, .045), part+3)
        creep(m, (.27-.5*part, .02, -.24+.48*part), (.09, .05, .05), part+6)
        grass(m, ((-.25+.4*part, .27), (.2-.35*part, -.27)), .1)
        save(m, "water_channel_%d" % part)
    m = Relief()
    skin(m, 4, 16, lambda u, v: (.8*(v-.5), RILL+.0025*sin(tau*v*2+3*u), .13*(2*u-1)), lambda u, v: tone(WATER, 1+.05*sin(9*v)), Y, wraps=False)
    clean(m)
    save(m, "water_channel_water")
    # Where channels end or turn, a round pool. Its stones are set by the game, around the mouths of the channels.
    m = Relief()
    first = len(m.points)
    m.profile(O, [(-.03, .4, .7), (.05, .4, .8), (.085, .36, .75), (.08, .3, .6), (.055, .25, .55), (.055, .003, .5)], WET, 32, caps=False)
    plainly(m, first)
    save(m, "water_channel_end")
    for i in range(3):
        m = Relief()
        slab(m, 0, POOL_RING, .225, .13, .15+.012*(i-1), 60+i, GREYS[(i*2) % 5], fine=12)
        if i == 1:
            creep(m, (.02, .1, POOL_RING+.05), (.09, .05, .05), 4)
        save(m, "water_channel_stone_%d" % i)
    m = Relief()
    pool(m, lambda a: .33, RILL+.006, 32, 6)
    clean(m)
    save(m, "water_channel_end_water")


# --- Lily tub ------------------------------------------------------------------------------

TUB = .385


def staves(m, count, rows, thick, colors, seed=0.0):
    """The staves of a tub, each a little different. Rows are (height, radius, shade) from the ground up."""
    for i in range(count):
        a0, first = i*tau/count, len(m.points)
        k = .93+.13*(.5+.5*sin(i*5.3+seed))
        rings = []
        for q, (y, r, shade) in enumerate(rows):
            end = q in (0, len(rows)-1)
            ring = []
            for u, d in ((-1, -.003), (-.82, .005), (0, .008), (.82, .005), (1, -.003), (.96, -thick), (0, -thick-.003), (-.96, -thick)):
                a = a0+u*pi/count*1.004
                far = r+d-(.005 if end and d > -.01 else 0)
                ring.append(m.point((far*sin(a), y+.004*sin(i*2.7)*(q == len(rows)-1), far*cos(a)), tone(colors[i % len(colors)], k*shade*(1 if d > -.01 else .6))))
            rings.append(ring)
        for p, q in zip(rings, rings[1:]):
            m.strip(p, q)
        m.cap(rings[-1])
        m.cap(rings[0][::-1])
        m.mark("upright", first, .37*i)


def withy_hoop(m, y, r, seed=0):
    """A split rod wound twice around a tub, with three ties."""
    first = len(m.points)
    for strand in (-1, 1):
        hoop(m, [((r+.011)*sin(i*tau/56), y+strand*.012+.004*sin(i*tau/56*2+seed), (r+.011)*cos(i*tau/56)) and (((r+.011)*sin(i*tau/56), y+strand*.012+.004*sin(i*tau/56*2+seed), (r+.011)*cos(i*tau/56)), .012, .95+.07*sin(i*.7+seed)) for i in range(56)],
             ("b08a4c", "9f7a42", "bd975a")[(seed+strand) % 3], 7)
    for j in range(3):
        a = seed*1.9+j*tau/3+.4
        for w in (-1, 0, 1):
            out = (sin(a+w*.028), 0, cos(a+w*.028))
            m.sweep([(add(mul(out, r+d), (0, y+h, 0)), .0048, 1) for d, h in ((0, -.03), (.02, -.027), (.027, -.008), (.027, .01), (.02, .027), (0, .03))], "8a6a38", 6, unit(cross(Y, out)), soften=True)
    plainly(m, first)


def lily_tub():
    m = Relief()

    def wide(y):
        return .4+.055*y/.44
    rows = [(y, wide(y), s) for y, s in ((0, .6), (.012, .78), (.1, .95), (.2, 1), (.3, 1), (.4, 1.02), (.432, 1.08), (.44, 1.16))]
    staves(m, 24, rows, .03, ("a8713f", "b27c49", "9c6a3e"))
    withy_hoop(m, .1, wide(.1), 1)
    withy_hoop(m, .34, wide(.34), 2)
    first = len(m.points)
    m.profile(O, [(.3, .4, .5), (.301, .003, .45)], "4a4438", 30, caps=False)
    plainly(m, first)
    y = TUB
    for i, (a, far, r, turn) in enumerate(((.5, .2, .165, .3), (2.3, .22, .15, 2.6), (-1.0, .25, .13, -.7), (3.7, .27, .1, 3.9))):
        lily_pad(m, around(a, far, y+.017+.003*i), r, turn, i*1.7)
    # Irises and a bulrush at the back, with a dragonfly on it.
    for i, (x, z, h) in enumerate(((-.2, -.26, .5), (-.1, -.3, .58), (-.28, -.18, .4))):
        tuft(m, (x, y-.03, z), h*.3, h, 6, .017, IRIS, i*2)
    for i, (x, z, h, lean) in enumerate(((-.16, -.27, .72, .05), (-.06, -.29, .58, .09))):
        top = (x+lean, y+h, z)
        rod(m, [(x, y-.03, z), (x+lean*.4, y+h*.5, z), top], .008, "8a9a50", 7)
        first = len(m.points)
        m.profile(add(top, (0, -.03, 0)), [(0, .008, .8), (.008, .022, .9), (.03, .026, 1), (.1, .026, 1.02), (.128, .021, 1.05), (.136, .007, 1), (.18, .004, 1.1)], "7a4a34", 14)
        plainly(m, first)
    dragonfly(m, (-.06+.09, y+.6, -.27))
    first = len(m.points)
    snail(m, around(1.35, .445, .447), 1.2)
    grass(m, [around(a, .49)[::2] for a in (.6, 2.2, 3.8, 5.2)], .15)
    save(m, "lily_tub")
    m = Relief()
    pool(m, lambda a: .422, TUB, 32, 5)
    clean(m)
    save(m, "lily_tub_water")
    # The flower, wide open and shut for the night.
    for name, rings in (("open", ((8, .12, .8, 1.0), (8, .42, 1.1, .92), (7, .7, 1.3, .74))), ("shut", ((6, 1.05, 1.78, .92), (5, 1.2, 1.8, .86)))):
        m = Relief()
        for k in range(4):
            petal(m, (0, 0, 0), k*tau/4+.35, *((0, .4) if name == "open" else (1.0, 1.72)), .125, .03, "93ad62", "c9a08c", .3, 9, 6, .75, base="7d984e")
        for ring, (count, low, high, size) in enumerate(rings):
            for k in range(count):
                petal(m, around(k*tau/count, .006, .003+.004*ring), .2*ring+k*tau/count+.04*sin(5*k), low, high+.05*sin(4*k), .125*size, .028*size, ("eebcbd", "f3cdc9", "f8dfd8")[ring], ("dd8c97", "e6a0a6", "efb9b8")[ring], .4, 9, 6, .72)
        if name == "open":
            for k in range(14):
                a = k*tau/14
                m.sweep([(around(a, .012, .01), .003, .95), (around(a, .024, .035), .003, 1.05), (around(a, .018, .054), .004, 1.15)], ("f0a93c", "f8c765")[k % 2], 5, X if abs(sin(a)) < .7 else Z)
            ball(m, (0, .02, 0), (.017, .014, .017), "f6c04e", 12)
        clean(m)
        hung(m, "lily_tub_"+name, TUB)


def snail(m, at, turn, size=1.0):
    """A small snail on its way."""
    part = Relief()
    first = len(part.points)
    part.sweep([((0, .004, -.05), .003, .9), ((0, .007, -.03), .01, 1), ((0, .009, 0), .013, 1), ((0, .01, .03), .012, 1), ((0, .022, .05), .011, 1.05), ((0, .033, .058), .009, 1.08), ((0, .037, .064), .002, 1.08)], "d9bf94", 12, X, soften=True)
    for s in (-1, 1):
        part.sweep([((s*.004, .035, .057), .0025, 1), ((s*.011, .056, .066), .002, 1.05), ((s*.012, .06, .067), .004, .7)], "cfae80", 6, X)
    path = []
    for i in range(34):
        t = i/33
        k = 1-.86*t
        a = -1.3+t*tau*2.2
        path.append(((.012*t*(1 if t else 0), .034+.02*k*sin(a), -.008-.02*k*cos(a)), .0165*k, .9+.2*t))
    part.sweep(path, "b5764a", 12, X, soften=True)
    clean(part, first)
    put(m, part, at, spin(Y, turn), size=size)


def dragonfly(m, at):
    """At rest, with its wings out."""
    first = len(m.points)
    x, y, z = at
    m.sweep([((x, y, z+.026), .009, 1), ((x, y+.002, z+.012), .012, 1.05), ((x, y, z-.012), .0085, 1), ((x, y+.004, z-.05), .005, .95), ((x, y+.012, z-.1), .0055, 1.05), ((x, y+.014, z-.108), .001, 1)], "4f8f9a", 9, X, soften=True)
    for s in (-1, 1):
        ball(m, (x+s*.007, y+.003, z+.032), (.007, .007, .007), "39505a", 0)
        for back, long in ((0, .085), (-.02, .075)):
            for up in (1, -1):
                skin(m, 6, 4, lambda u, v: (x+s*(.008+long*u), y+.01+.01*u+up*.0008, z+.012+back+(.012+.012*sin(pi*u**.7))*(v-.5)*2*sin(pi*min(1, .25+.8*u))**.6-.012*u*(back < 0)),
                     lambda u, v: tone("dbeae6", 1-.1*(v < .1 or v > .9)), (0, up, 0), wraps=False)
    clean(m, first)


# --- Hand pump -----------------------------------------------------------------------------

PUMP = -.52
SPOUT = (-.17, .74, 0)
PIVOT = (PUMP-.02, 1.05, .115)


def hand_pump():
    m = Relief()
    # A tall wooden box with a little shingled hat.
    stone(m, (PUMP, .0, 0), (.27, .075, .24), 31, 420, moss=.3, square=.75)
    first = len(m.points)
    beam(m, (PUMP, .02, 0), (PUMP, 1.17, 0), .2, .2, CREAMY[0], .4)
    for y in (.13, .9):
        for s in (-1, 1):
            beam(m, (PUMP-.12, y, s*.108), (PUMP+.12, y, s*.108), .055, .022, CREAMY[1], y+s, "board")
            beam(m, (PUMP+s*.108, y, -.12), (PUMP+s*.108, y, .12), .055, .022, CREAMY[1], y+s, "lengthwise")
    beam(m, (PUMP-.13, 1.175, 0), (PUMP+.13, 1.175, 0), .26, .03, CREAMY[2], .8, "board", face=Z)
    for s in range(4):
        part = Relief()
        part.tiles(((-.19, 1.19, .19), (.19, 1.19, .19)), ((-.02, 1.37, .02), (.02, 1.37, .02)), 4, 5, ("b0633f", "a4573a", "bd7048"), .012)
        put(m, part, (PUMP, 0, 0), spin(Y, s*pi/2))
    lathe(m, (PUMP, 1.35, 0), [(0, .03, .8), (.012, .034, 1), (.022, .02, .9), (.035, .03, 1), (.055, .034, 1.08), (.075, .022, 1.1), (.083, .003, 1.1)], HONEY, 18)
    # The spout, held up by a bracket.
    turned(m, (PUMP+.08, SPOUT[1]+.075, 0), (SPOUT[0]-.03, SPOUT[1]+.045, 0), .05, OAK, [(0, 1, .8), (.1, 1.05, .95), (.6, .95, 1), (.85, .95, 1), (.88, 1.15, 1.05), (.98, 1.12, 1.08), (1, .98, 1.12)], .3, 18, "board")
    first = len(m.points)
    m.profile((SPOUT[0]-.029, SPOUT[1]+.045, 0), [(0, .036, .5), (.001, .002, .35)], "4d3526", 16, X, ref=Y)
    plainly(m, first)
    beam(m, (PUMP+.09, SPOUT[1]-.13, 0), (PUMP+.24, SPOUT[1]+.02, 0), .035, .03, WALNUT, .7, "upright", face=Z)
    wound(m, (PUMP+.25, SPOUT[1]+.06, 0), X, .05, .009, 3)
    # The cheeks that hold the handle.
    for dz in (.0,):
        beam(m, (PIVOT[0], .93, PIVOT[2]+.002), (PIVOT[0], 1.12, PIVOT[2]+.002), .07, .035, WALNUT, .2)
    # The trough: planks on two stones, with a leg at each corner of its ends.
    left, right, half, low, high = -.26, .8, .2, .13, .43
    for x in (left+.17, right-.17):
        stone(m, (x, .03, 0), (.085, .1, .22), int(40+x*10), 300, moss=.35, square=.7)
    for s in (-1, 1):
        for i, y in enumerate((low+.05, low+.15, high-.05)):
            part = Relief()
            board(part, (left+right)/2, y, right-left+.06, .098, half-.0+.0, half+.035, (OAK, "b5764a", "a5653c")[(i+(s > 0)) % 3], i*.4+s, r=.014)
            put(m, part, O, *(() if s > 0 else (spin(Y, pi), lambda p: (p[0]+left+right, p[1], p[2]))))
    for s, x in ((-1, left), (1, right)):
        for i, y in enumerate((low+.05, low+.15, high-.05)):
            beam(m, (x, y, -half-.005), (x, y, half+.005), .098, .035, ("b5764a", OAK, "a5653c")[i], i+s, "lengthwise", face=Y if False else X)
        for t in (-1, 1):
            beam(m, (x+s*.03, low-.09, t*(half-.03)), (x+s*.03, high+.045, t*(half-.03)), .055, .04, WALNUT, x+t)
    first = len(m.points)
    skin(m, 4, 10, lambda u, v: (left+(right-left)*v, low+.03, half*(2*u-1)), lambda u, v: tone("5a4636", .8), Y, wraps=False)
    plainly(m, first)
    # A bucket waits at the end.
    creep(m, (PUMP-.17, .06, .15), (.1, .05, .07), 2)
    creep(m, (right-.1, high, half+.02), (.09, .04, .03), 4)
    tuft(m, (PUMP-.22, 0, -.16), .13, .22, 8, .017, IRIS)
    bloom(m, (.3, .29, half+.036), Z, .055, CREAMY[2], sides=16)
    grass(m, ((-.1, .26), (.9, .18), (.88, -.2), (.3, -.27), (PUMP-.3, .05)), .15)
    save(m, "hand_pump")
    m = Relief()
    skin(m, 5, 18, lambda u, v: (left+.018+(right-left-.036)*v, 0, (half-.004)*(2*u-1)), lambda u, v: tone(WATER), Y, wraps=False)
    clean(m)
    save(m, "hand_pump_water")
    # The handle, which turns on its peg at the origin. A long bent branch with a grip.
    m = Relief()
    first = len(m.points)
    turned(m, (0, 0, -.035), (0, 0, .045), .021, HONEY, [(0, 1, .8), (.75, 1, 1), (.78, 1.35, 1), (.97, 1.3, 1.08), (1, 1, 1.1)], .2, 14, "lengthwise")
    m.sweep([((.13, .045, 0), .02, .85), ((.12, .045, 0), .024, 1), ((0, .01, 0), .029, 1), ((-.16, -.06, 0), .025, 1), ((-.29, -.2, 0), .022, 1), ((-.35, -.37, 0), .021, 1.02), ((-.36, -.47, 0), .024, 1.06), ((-.36, -.485, 0), .016, 1.08)], OAK, 14, Z, soften=True)
    m.mark("upright", first, .5)
    wound(m, (-.355, -.4, 0), unit((.08, 1, 0)), .023, .008, 5)
    hung(m, "hand_pump_handle", PIVOT[1])


# --- Clam fountain -------------------------------------------------------------------------

CLAM = .312
LIPS = (-.62, 0.0, .62)  # The angles where the lip is low and the water runs over.


def valve(m, r, deep, inside, outside, folds=5, ribs=0, thick=.022, lift=.09, narrow=.74, tilt=O):
    """Half of a giant clam, lying on its back with its hinge at -Z: a bowl with a deeply waved lip."""
    def wave(a):
        return cos(folds*a)

    def place(u, v, shift=0.0):
        a = pi*1.04*(2*v-1)
        k = u**.8
        away = r*(1-.22*smooth(.55, 1, abs(a)/pi))*k
        fold = wave(a)*smooth(.25, 1, u)*smooth(1, .75, abs(a)/pi)
        away *= 1+.075*fold
        y = deep*(1-(1-u)**.0*(1-u**2.1))-lift*fold*u**2
        ridge = .008*sin(26*u)*u
        rib = ribs*(.5+.5*cos(2*folds*a))**.7*smooth(.12, .5, u)
        return away*sin(a), y+shift+(ridge-rib if shift < 0 else 0), away*narrow*cos(a)

    def lay(shift, colors, up):
        def shade(u, v):
            a = pi*1.04*(2*v-1)
            fold = wave(a)*smooth(.25, 1, u)
            if shift == 0:
                return mul(mix(mix(tone(colors[0]), tone(colors[1]), smooth(.1, .8, u)), tone(colors[2]), smooth(.86, 1, u)*.8), .8+.24*u+.06*fold*-1)
            q = mix(mix(tone(colors[0]), tone(colors[1]), .5+.5*sin(26*u)), tone("dc9f8c"), .55*smooth(.2, .9, sin(13*u+.6))*bool(ribs))
            return mul(q, .72+.3*u-.1*fold+(.16*cos(2*folds*a) if ribs else 0)*smooth(.12, .5, u))
        skin(m, 26, 96, lambda u, v: place(max(u, .0005), v, shift), shade, (0, up, 0), wraps=False)
    first = len(m.points)
    lay(0, inside, 1)
    lay(-thick*1.6, outside, -1)
    # The lip is as thick as a thumb.
    skin(m, 4, 96, lambda u, v: add(place(1, v, -thick*1.6*u), mul(unit((sin(pi*1.04*(2*v-1)), 0, cos(pi*1.04*(2*v-1)))), .012*sin(pi*u))), lambda u, v: tone(outside[1], 1.1-.2*u), ("heart", (0, deep, 0)), wraps=False)
    clean(m, first)


def clam_fountain():
    m = Relief()
    inside, outside = ("f7ddcb", "f3c9b8", "f8ead8"), ("dfc6a6", "f0dfc2")
    # It lies on a mound of sea stones.
    for i in range(11):
        a = i*tau/11+.2
        far = .33+.05*sin(3*i)
        s = .11+.025*sin(5*i+1)
        rock(m, around(a, far, .05), (s*1.15, s*.9, s), 200+i, spin(Y, a), triangles=170, moss=.12, tones=("b9ae9f", "d3c7b2", "a7a2a6"))
    stone(m, (0, .08, 0), (.3, .13, .25), 220, 500, moss=.1)
    part = Relief()
    valve(part, .5, .2, inside, outside)
    put(m, part, (0, .195, .03))
    part = Relief()
    valve(part, .47, .19, inside, outside, ribs=.03, lift=.075, narrow=.8)
    # The other half stands open behind it.
    put(m, part, (0, .3, -.3), lambda p: (p[0], p[1], p[2]+.29), spin(Y, pi), spin(X, pi/2-.3))
    first = len(m.points)
    # The hinge that holds the two halves.
    m.sweep([((-.2, .26, -.29), .002, .8), ((-.19, .26, -.295), .035, .85)]+[((-.15+.05*i, .265, -.31), .058+.009*(i % 2), .85+.12*(i % 2)) for i in range(7)]+[((.19, .26, -.295), .035, .85), ((.2, .26, -.29), .002, .8)], "b98f6c", 16, Y, soften=True)
    ball(m, (0, .415, .0), (.1, .1, .1), "f6efe6", 34)
    clean(m, first)
    # A coral, a starfish, and shells in the stones.
    for i, (x, z, h, a) in enumerate(((.44, -.16, .3, .5), (.5, -.06, .2, 1.4))):
        coral(m, (x, .06, z), h, a, i)
    starfish(m, (-.4, .15, .26), .11, unit((-.5, .8, .6)))
    whelk(m, (.36, .1, .36), (.8, .25, .5), .1, SHELLS[1])
    scallop(m, (-.25, .035, .5), (0, .7, .7), (.2, .7, -.7), .1, SHELLS[0])
    scallop(m, (.14, .03, .52), (.1, .8, .6), (-.5, .6, -.6), .075, SHELLS[2])
    for i, (x, z) in enumerate(((-.52, -.1), (.02, .57), (.3, .5), (-.32, .48), (-.45, -.33))):
        pebble(m, (x, .02, z), (.05, .032, .042), PEBBLES[i], i, i, moss=0)
    for s in (-1, 1):
        # Flat stones where the sides run over.
        for i, (x, z, q) in enumerate(((.6, .18, .075), (.68, .1, .05), (.66, .27, .055), (.54, .26, .05))):
            pebble(m, (s*x, .018, z), (q*1.1, .026, q), PEBBLES[(i+(s > 0)) % len(PEBBLES)], i, i+s, moss=0)
    tuft(m, (-.42, 0, -.28), .16, .4, 12, .014, ("a9b56a", "bcc47c", "98a85c"))
    tuft(m, (.3, 0, -.4), .12, .3, 9, .013, ("a9b56a", "bcc47c", "98a85c"), 2)
    save(m, "clam_fountain")
    m = Relief()

    def shore(a):
        # Where the water meets the shell: far out in the low folds, and close in under the high ones.
        b = ((a+pi) % tau)-pi
        fold = cos(5*b)*smooth(1, .75, abs(b)/pi)
        k = min(1, ((CLAM-.195)/(.2-.09*fold))**.488)
        q = .5*(1-.22*smooth(.55, 1, abs(b)/pi))*k**.8*(1+.075*fold)*1.01
        return q*sin(b), .03+q*.74*cos(b)
    pool(m, shore, CLAM, 100, 6)
    clean(m)
    save(m, "clam_fountain_water")


def coral(m, at, high, turn, seed=0):
    first = len(m.points)

    def grow(p, way, long, r, depth, k):
        end = add(p, mul(way, long))
        m.sweep([(p, r, .85), (mix(p, end, .5), r*.88, 1), (end, r*.8, 1.05)]+([(add(end, mul(way, r*.7)), r*.5, 1.15), (add(end, mul(way, r*.95)), .001, 1.15)] if not depth else []), "d9776a", 8, X if abs(way[0]) < .7 else Z)
        if depth:
            for s in (-1, 1):
                a = turn+k*1.1
                grow(end, unit(add(way, mul((cos(a), .1, sin(a)), s*(.55+.12*sin(k*3+s))))), long*.72, r*.78, depth-1, k*2+s)
    grow(at, unit((.15*sin(turn), 1, .15*cos(turn))), high*.42, .024, 3, seed+1)
    clean(m, first)


def starfish(m, at, r, up):
    part = Relief()

    def place(u, v):
        a = tau*v
        arm = (.5+.5*cos(5*a))**1.6
        k = u*r*(.36+.64*arm)
        return k*sin(a), .026*(1-u**2)*(1+.3*sin(40*u)*.2)+.012*(1-abs(sin(2.5*a)))*(1-u)*u*4*.5, k*cos(a)
    skin(part, 10, 80, place, lambda u, v: mul(mix(tone("e8995c"), tone("f3c088"), max(0, cos(2.5*tau*v))**8*.0+(.5+.5*sin(26*u))*.5), 1.05-.25*u**3), Y)
    clean(part)
    side = unit(cross(up, Z))
    front = cross(side, up)
    put(m, part, at, lambda p: add(mul(side, p[0]), mul(up, p[1]), mul(front, p[2])))


# --- Bamboo spout basin --------------------------------------------------------------------

BASIN, BOWL = (.1, 0, .05), .385
DRIP = (.045, .64, .03)


def spout_basin():
    m = Relief()
    x, _, z = BASIN

    def worn(p, a, row, tint):
        # A boulder that was hollowed out, not turned.
        way = (p[0]-x, p[2]-z)
        far = sqrt(way[0]**2+way[1]**2)
        outer = smooth(.17, .27, far)
        k = 1+outer*(.1*noise.noise((1.6*cos(a), p[1]*3.2, 1.6*sin(a)))+.035*noise.noise((6*cos(a), p[1]*13, 6*sin(a))))
        green = outer*smooth(-.05, .35, noise.noise((2.2*cos(a)+4, p[1]*5, 2.2*sin(a)))+(.25 if a > 2 else 0)-.12)
        q = mul(tint, 1+.2*noise.noise((9*cos(a), p[1]*16, 9*sin(a)))*outer)
        return (x+way[0]*k*1.05, p[1], z+way[1]*k*.95), mix(q, tone("8a9a48"), .8*green)
    first = len(m.points)
    m.profile((x, 0, z), finer([(-.05, .27, .6), (0, .3, .75), (.08, .335, .9), (.2, .35, .98), (.3, .33, 1), (.36, .295, 1.04), (.395, .25, 1.08), (.402, .225, 1.1), (.395, .205, 1.05), (.36, .19, .8), (.3, .17, .6), (.24, .1, .5), (.235, .003, .5)], 3), "a9a294", 72, deform=worn, caps=False)
    plainly(m, first)
    # The post and its spout.
    cane(m, (-.38, -.05, -.06), (-.38, .98, -.06), .05, BAMBOO, 7, .27, 18, (False, True))
    cane(m, (-.5, .86, -.085), (DRIP[0]-.02, DRIP[1]+.03, DRIP[2]), .031, "c3b562", 5, .26, 16)
    for s in (-1, 1):
        for k in range(3):
            hoop(m, [(add((-.38, .815, -.06), (.055*cos(t), .055*sin(t)*s*.6+.02*k-.02, .055*sin(t))), .0085, 1) for t in (i*tau/22 for i in range(22))], ROPE, 6)
    cane(m, (-.45, -.04, -.14), (-.43, .62, -.17), .024, BAMBOO_GREEN, 3, .2, 12, (False, True))
    # Two sticks across the bowl, and a ladle that rests on them.
    for i, dx in enumerate((.055, .125)):
        cane(m, (x+dx, .418, z-.31), (x+dx+.01, .416, z+.32), .0125, BAMBOO_GREEN, i+2, .19, 10)
    lx, ly = x+.27, .43
    cane(m, (x-.13, .444, z+.16), (x+.42, .447, z+.1), .009, "cbb36a", 4, .3, 9)
    first = len(m.points)
    cup = (x-.17, .43, z+.165)
    m.profile(cup, [(-.03, .038, .75), (-.026, .044, .9), (.02, .045, 1), (.034, .045, 1.05), (.036, .041, 1.15), (.03, .037, .75), (-.02, .036, .55), (-.022, .002, .5)], "c9b05e", 22, caps=False)
    clean(m, first)
    # Dark pebbles where it drips, larger stones and moss, a fern and young bamboo.
    rng = random.Random(4)
    for i in range(26):
        a = i*GOLDEN
        far = .33+.17*((i*.618) % 1)
        px, pz = x+far*sin(a)*1.02, z+far*cos(a)
        if pz > -.38:
            s = .03+.016*rng.random()
            pebble(m, (px, s*.3, pz), (s*1.2, s*.7, s), ("8f979c", "7d8288", "a9a49e", "6f7378")[i % 4], i, a, n=12, rows=7)
    stone(m, (-.3, .06, -.3), (.17, .13, .13), 71, 300, moss=.5)
    stone(m, (.42, .05, -.22), (.11, .1, .1), 72, 240, moss=.5)
    creep(m, (-.38, .02, .12), (.13, .08, .11), 3)
    creep(m, (-.24, .015, .26), (.1, .055, .08), 5)
    creep(m, (.42, .02, .28), (.1, .06, .08), 8)
    fern(m, (.33, .03, -.3), .4, 7, 3)
    grass(m, ((-.5, .12), (.5, .1)), .12)
    save(m, "spout_basin")
    m = Relief()
    pool(m, lambda a: (.2*sin(a), .19*cos(a)), 0, 26, 4)
    clean(m)
    # Around the origin, so that the game can place it.
    save(m, "spout_basin_water")


# --- Log trough spring ---------------------------------------------------------------------

SPRING = .455
TAP = (-.42, .8, 0)
NOTCH = (.8, .425, 0)


def log_spring():
    m = Relief()
    r, half, y = .235, .74, .37
    # The hollowed log, open at the top, cut lower at its right end for the overflow.
    part = Relief()

    def wobble(a, z):
        return 1+.035*sin(3*a+1.3)+.02*cos(5*a-1)+.012*sin(6*z+2*a)

    def ring(a, k, z):
        return k*wobble(a, z)*cos(a), y+k*wobble(a, z)*sin(a), z
    top, low = .5, -pi-.5

    def brim(x, s):
        return y+r*sin(top)+.002-(.05*(1-min(1, abs(x)/(r*.88))) if s > 0 else 0)
    first = len(part.points)
    skin(part, 16, 34, lambda u, v: ring(top+(low-top)*v, r*(1+.02*sin(5*u)), half*(2*u-1)),
         lambda u, v: mul(tone(BARK), .86+.1*sin(v*40+u*3)*.6+.09*sin(u*9)), ("heart", (0, y+.05, 0)), wraps=False)
    part.mark("log_bark", first)
    first = len(part.points)
    skin(part, 12, 18, lambda u, v: ring(top+.03-(pi+1.06)*v, r*.8, (half-.06)*(2*u-1)), lambda u, v: tone("b98452", .42+.45*abs(2*v-1)), Y, wraps=False)
    for side in (0, 1):
        a, b = (top, top+.03) if not side else (pi-top, pi-top-.03)
        skin(part, 18, 3, lambda u, v: add(ring(a+(b-a)*v, r*(1.01-.21*v), half*(2*u-1)), (0, .012*sin(pi*v), 0)), lambda u, v: tone("dba468", .92+.1*sin(u*30+v*5)), Y, wraps=False)
    plainly(part, first)
    for s in (-1, 1):
        # Sawn ends, up to where the hollow was cut open.
        first = len(part.points)
        for z, way in ((s*half, s), (s*(half-.06), -s)):
            def place(u, v, z=z):
                # Fanned out from the middle of the cut, which is lower where the water leaves.
                p = ring(top+(low-top)*v, r*.99, z)
                return p[0]*u, brim(0, s)*(1-u)+p[1]*u, z
            skin(part, 7, 34, place, lambda u, v: tone("e0b075", .9+.12*sin(u*24)), (0, 0, way), wraps=False)
        skin(part, 3, 34, lambda u, v: ring(top+(low-top)*v, r*.99, s*(half-.06*u)), lambda u, v: tone("a8794e", .95), ("heart", (0, y, 0)), wraps=False)
        skin(part, 1, 8, lambda u, v: (r*.88*(2*v-1), brim(r*.88*(2*v-1), s), s*(half-.06*u)), lambda u, v: tone("dba468"), Y, wraps=False)
        plainly(part, first)
    put(m, part, (.06, 0, 0), spin(Y, pi/2))
    # Log bolsters with a saddle.
    for x in (-.4, .5):
        first = len(m.points)
        beam(m, (x, .075, -.24), (x, .075, .24), .15, .17, WALNUT, x, "lengthwise")
        for s in (-1, 1):
            pebble(m, (x+.02*s, .02, s*.27), (.07, .05, .05), PEBBLES[1], x+s, s, moss=.6)
    # A half-round lip that leads the overflow away.
    first = len(m.points)
    for drop, side in ((0, Y), (.016, (0, -1, 0))):
        skin(m, 6, 12, lambda u, v: (.735+.175*u, .472-.022*u-(.052+drop)*cos(pi*(v-.5)), (.064+drop)*sin(pi*(v-.5))), lambda u, v: tone("c08a55", .8+.2*u), side, wraps=False)
    skin(m, 1, 12, lambda u, v: (.91, .45-(.052+.016*u)*cos(pi*(v-.5)), (.064+.016*u)*sin(pi*(v-.5))), lambda u, v: tone("dba468", 1.05), X, wraps=False)
    for z in (-.072, .072):
        rod(m, [(.735, .473, z), (.82, .462, z), (.914, .451, z)], .0095, "cf9a62", 8)
    plainly(m, first)
    # The spring post: a stripped trunk with a small roof, and a hart's face would be too much, so a carved flower.
    px = TAP[0]-.36
    first = len(m.points)

    def trunk(p, a, row, tint):
        k = 1+.03*sin(3*a+.4)+.02*sin(5*a+row*.3)
        return (px+(p[0]-px)*k, p[1], p[2]*k), mul(tint, 1+.05*sin(4*a+row))
    lathe(m, (px, 0, 0), [(-.06, .145, .7), (.02, .15, .85), (.12, .125, .95), (.5, .112, 1), (.95, .108, 1), (1.12, .105, 1.03)], "b98558", 26, steps=3, seed=.4, deform=trunk)
    bloom(m, (px, .97, .11), (0, 0, 1), .068, CREAMY[0], sides=20)
    ball(m, (px, .97, .127), (.02, .02, .014), "e8b458", 12)
    for s in (-1, 1):
        part = Relief()
        part.plane((0, 0, 0), X, Y)
        for i in range(4):
            w = .125
            board(part, (i-1.5)*w*.985, .0, w, .33+.02*sin(5*i+s), -.014, .014, ("8f6242", "9d6d49", "845a3d")[(i+(s > 0)) % 3], i*.3+s, "upright", .012)
        put(m, part, (px, 1.19, s*.115), spin(X, -s*(pi/2-.62) if s > 0 else (pi/2-.62)))
    beam(m, (px-.27, 1.285, 0), (px+.27, 1.285, 0), .055, .045, WALNUT, .6, "board")
    creep(m, (px-.12, 1.21, .12), (.12, .045, .08), 3, spin(X, .6))
    creep(m, (px+.14, 1.22, -.1), (.09, .04, .07), 5, spin(X, -.6))
    # A split branch for a spout.
    first = len(m.points)
    turned(m, (px+.05, TAP[1]+.05, 0), (TAP[0]-.02, TAP[1]+.035, 0), .042, OAK, [(0, 1, .8), (.2, 1.05, .95), (.6, .95, 1), (.98, .98, 1.05), (1, .88, 1.1)], .3, 16, "board")
    first = len(m.points)
    m.profile((TAP[0]-.019, TAP[1]+.035, 0), [(0, .03, .5), (.001, .002, .35)], "4d3526", 14, X, ref=Y)
    plainly(m, first)
    wound(m, (px+.2, TAP[1]+.045, 0), X, .043, .0085, 3)
    # Stones where it runs away, moss, and mountain flowers.
    for i, (x, z, s) in enumerate(((.95, .02, .075), (.88, .14, .06), (.9, -.13, .065), (1.02, .11, .045), (1.03, -.08, .05), (px-.05, .2, .09), (px+.02, -.2, .08), (px-.2, .03, .08))):
        rock(m, (x, .015, z), (s*1.2, s*.75, s), 330+i, spin(Y, i), triangles=120, moss=.35)
    creep(m, (.1, y+.1, .228), (.15, .05, .06), 6, spin(X, 1.0))
    creep(m, (.62, y+.02, .235), (.09, .05, .05), 7, spin(X, 1.3))
    creep(m, (-.2, y+.08, -.23), (.12, .05, .06), 8, spin(X, -1.1))
    for i, (x, z, h) in enumerate(((px+.18, .23, .17), (px+.27, .19, .13), (px-.17, .2, .15), (.2, .3, .12), (.28, .27, .16))):
        rod(m, [(x, 0, z), (x+.01, h*.6, z), (x+.02, h, z+.015)], .005, "7a9048", 6)
        bloom(m, (x+.02, h, z+.015), (.1, .8, .6), .038, ("f4efe2", "7f93c8", "f4efe2")[i % 3], sides=16)
        ball(m, (x+.022, h+.012, z+.022), (.011, .009, .011), "ecc04e", 0)
        leafy(m, (x, .005, z), (.2*(-1)**i, .6, .5), .09, 4, FERN, i)
    grass(m, ((-.55, .25), (.0, -.3), (.6, .3), (1.05, .2)), .15)
    save(m, "log_spring")
    m = Relief()
    # The hollow is about this wide where the water stands.
    skin(m, 5, 20, lambda u, v: (.06+(half-.062)*(2*v-1), SPRING, .176*(2*u-1)), lambda u, v: tone(WATER), Y, wraps=False)
    skin(m, 2, 6, lambda u, v: (.735+.178*v, SPRING-.001-.02*v*v, .053*(2*u-1)), lambda u, v: tone(WATER, 1.05), Y, wraps=False)
    clean(m)
    save(m, "log_spring_water")


# --- Little waterfall ----------------------------------------------------------------------

LEDGES = ((1.0, -.33, .17), (.6, -.05, .25))  # Height, depth and half width of each lip.
FOOT_POOL = .105


def little_waterfall():
    m = Relief()
    tones = ("a59a8b", "c7baa4", "9d97a0")

    def lay(at, size, seed, turn=0.0, moss=.45, square=.35, triangles=420):
        rock(m, at, size, seed, spin(Y, turn), triangles=triangles, moss=moss, square=square, tones=tones)
    # The back, the two shoulders and the steps between.
    lay((-.3, .26, -.5), (.34, .34, .25), 501, .3, .35)
    lay((.24, .3, -.52), (.36, .37, .24), 531, -.25, .35)
    lay((-.02, .7, -.55), (.3, .3, .18), 532, .1, .3)
    lay((-.02, .14, -.68), (.24, .18, .16), 533, .6, .5)
    lay((-.46, .72, -.42), (.27, .42, .25), 502, .3)
    lay((.42, .66, -.44), (.27, .4, .24), 503, -.35)
    lay((-.4, 1.1, -.45), (.2, .2, .19), 504, .7)
    lay((.33, 1.05, -.47), (.18, .2, .17), 505, 1.2)
    lay((0, .88, -.42), (.26, .115, .16), 506, 0, .0, .8)
    lay((0, .47, -.17), (.36, .125, .19), 507, 0, .0, .8)
    lay((-.56, .3, -.1), (.25, .32, .24), 508, .5)
    lay((.55, .27, -.12), (.26, .3, .24), 509, -.4)
    lay((-.7, .13, .14), (.2, .19, .2), 510, 1.0)
    lay((.72, .12, .1), (.19, .17, .2), 511, .4)
    lay((0, .2, -.02), (.42, .24, .14), 512, 0, .1, .6)
    # A ring of stones around the pool.
    spots = [(-.68, .36), (-.58, .52), (-.4, .63), (-.2, .69), (.02, .71), (.24, .69), (.43, .62), (.6, .5), (.7, .32)]
    for i, (x, z) in enumerate(spots):
        s = .105+.02*sin(5*i+1)
        lay((x, .045, z), (s*1.2, s*.95, s), 520+i, i*1.1, .35, .2, 200)
    first = len(m.points)
    skin(m, 7, 40, lambda u, v: (.76*u*sin(tau*v), .03+.075*u**5, .26+.5*u*cos(tau*v)), lambda u, v: tone(WET, .6+.3*u**4), Y)
    plainly(m, first)
    for i in range(10):
        # Small ones fill the gaps between them.
        a = pi*(-.62+1.24*i/9)
        pebble(m, (.74*sin(a), .07, .24+.47*cos(a)), (.045, .04, .04), PEBBLES[i % len(PEBBLES)], i, a, n=12, rows=7, moss=.4*(i % 3 == 0))
    # Two stones break the surface.
    pebble(m, (.27, .1, .42), (.07, .05, .055), PEBBLES[1], 2, .4, 16, 10, moss=.3)
    pebble(m, (-.3, .095, .38), (.05, .035, .045), PEBBLES[0], 4, 1.4, 14, 9)
    for i, (at, size, seed) in enumerate((((-.46, 1.12, -.36), (.13, .07, .1), 1), ((.45, 1.02, -.36), (.13, .07, .1), 2), ((-.6, .6, -.02), (.14, .07, .11), 3), ((.6, .55, -.03), (.14, .07, .12), 4), ((-.72, .3, .2), (.11, .06, .1), 5), ((.55, .11, .57), (.09, .05, .07), 6))):
        creep(m, at, size, seed)
    creep(m, (-.5, .57, -.06), (.13, .07, .11), 11)
    creep(m, (.52, .53, -.08), (.13, .07, .11), 12)
    fern(m, (-.5, .57, -.09), .33, 6, 1, .3, 3.6)
    fern(m, (.52, .53, -.11), .34, 6, 4, -.3, 3.6)
    creep(m, (.33, 1.2, -.46), (.12, .06, .1), 13)
    fern(m, (.33, 1.2, -.48), .28, 7, 7)
    fern(m, (-.86, .02, .0), .34, 6, 9, -1.0, 3.6)
    fern(m, (.86, .02, -.1), .3, 6, 11, 1.2, 3.6)
    for x, z in ((-.52, .4), (.52, .34)):
        tuft(m, (x, .06, z), .13, .4, 8, .016, IRIS, x*8)
    for i, (x, y, z) in enumerate(((-.5, .95, -.2), (.47, .87, -.22), (-.78, .22, .3))):
        # Little bell flowers in the cracks.
        for k in range(3):
            a = 1.1*k+i
            tip = (x+.06*sin(a), y+.09+.02*k, z+.07+.03*cos(a))
            rod(m, [(x, y, z), (x+.03*sin(a), y+.07, z+.04), tip], .0035, "7a9048", 5)
            bloom(m, tip, (.3*sin(a), .4, .8), .03, ("a99bd6", "b9add9")[k % 2], sides=12)
    grass(m, ((-.75, .55), (.78, .5), (-.8, -.4), (.76, -.42), (.1, .84)), .15)
    save(m, "little_waterfall")
    m = Relief()

    skin(m, 7, 64, lambda u, v: (.69*u*sin(tau*v), FOOT_POOL, .27+.45*u*cos(tau*v)), lambda u, v: tone(WATER, 1.05-.1*u), Y)
    for y, z, w in LEDGES:
        # A thin film that runs to each lip.
        skin(m, 4, 6, lambda u, v: (w*(2*v-1)*(1+.1*sin(3*u)), y+.004-.004*u, z-.18*(1-u)), lambda u, v: tone(WATER, 1.05), Y, wraps=False)
    clean(m)
    save(m, "little_waterfall_water")


# --- Arched bridge -------------------------------------------------------------------------

SPAN, RISE = 2.3, .4


def arch(z):
    """How high the boards are at a depth."""
    return .045+RISE*cos(pi*z/(SPAN+.12))**.92 if abs(z) < SPAN/2 else .045


def slope(z):
    return unit((0, arch(z+.01)-arch(z-.01), .02))


def arched_bridge():
    m = Relief()
    half, wide = SPAN/2, .43
    # Two bowed beams, and boards across them.
    for s in (-1, 1):
        first = len(m.points)
        rows = [i/28 for i in range(29)]
        rings = []
        for t in rows:
            z = half*(2*t-1)*.99
            y, along = arch(z)-.028, slope(z)
            up = cross(along, X)
            deep = .13
            shade = .95+.05*sin(9*t)
            low = max(-.03, y-deep)
            rings.append([m.point(p, tone(OAK, shade*k)) for p, k in (((s*(wide-.1)-.035, low, z), .6), ((s*(wide-.1)+.035, low, z), .6), ((s*(wide-.1)+.04, y-.01, z), 1), ((s*(wide-.1)-.04, y-.01, z), 1))])
        first_face = len(m.faces)
        for a, b in zip(rings, rings[1:]):
            for j in range(4):
                k = (j+1) % 4
                m.faces += [(a[j], a[k], b[k]), (a[j], b[k], b[j])]
        m.cap(rings[0][::-1])
        m.cap(rings[-1])
        # Face outwards, whichever way that came out.
        middle = (s*(wide-.1), 0, 0)
        f = m.faces[first_face+2]
        n = cross(sub(m.points[f[1]], m.points[f[0]]), sub(m.points[f[2]], m.points[f[0]]))
        if n[0]*(m.points[f[0]][0]-middle[0]) < 0:
            m.faces[first_face:] = [q[::-1] for q in m.faces[first_face:]]
        m.mark("lengthwise", first, .4+s)
    count = 17
    for i in range(count):
        z = half*(2*(i+.5)/count-1)
        along = slope(z)
        part = Relief()
        part.plane((0, 0, 0), X, (0, 0, -1))
        w = SPAN/count*1.03
        board(part, .008*sin(5*i), 0, 2*wide+.02*sin(3*i), w-.008, -.022, .022, ("c98a50", "b97c47", "d49a5c", "ad7040")[(i*3) % 4], i*.31, r=.012)
        angle = -(along[1]/abs(along[1]) if along[1] else 0)*atan2(abs(along[1]), along[2])
        put(m, part, (0, arch(z), z), spin(X, angle))
        for s in (-1, 1):
            first = len(m.points)
            ball(m, add((s*(wide-.1), arch(z), z), mul(cross(along, X), .022)), (.011, .006, .011), "7a5638", 0)
            plainly(m, first)
    # Posts, and a hand rail that follows the arch.
    for s in (-1, 1):
        x = s*(wide-.015)
        for i, z in enumerate((-half*.93, -half*.48, 0, half*.48, half*.93)):
            tall = .5 if abs(z) < half*.9 else .56
            beam(m, (x, arch(z)-.1, z), (x, arch(z)+tall, z), .06, .06, WALNUT if abs(z) > half*.9 else OAK, i+s)
            if abs(z) > half*.9:
                lathe(m, (x, arch(z)+tall-.005, z), [(0, .034, .8), (.012, .04, 1), (.024, .024, .9), (.04, .036, 1), (.062, .042, 1.08), (.084, .028, 1.1), (.093, .003, 1.12)], HONEY, 18)
        for k, (lift, r) in enumerate(((.45, .027), (.24, .017))):
            first = len(m.points)
            m.sweep([((x+.004*sin(8*t), arch(z)+lift+(.012*sin(17*t) if k else 0), z), r*(1+.06*sin(11*t+s)), .96+.05*sin(7*t)) for t, z in ((j/24, half*.93*(2*j/24-1)) for j in range(25))], (HONEY, "c98a50")[k], 12, X)
            m.mark("lengthwise", first, .6*k+s)
        for z in (-half*.48, 0, half*.48):
            wound(m, (x, arch(z)+.45, z), slope(z), .03, .008, 3)
    for i, (x, z, s) in enumerate(((.5, 1.1, .1), (-.52, 1.07, .085), (.51, -1.1, .09), (-.5, -1.12, .1), (.55, .93, .06), (-.56, -.94, .06))):
        rock(m, (x, .015, z), (s, s*.75, s*1.1), 610+i, spin(Y, i), triangles=170, moss=.4)
    creep(m, (.4, .1, 1.04), (.07, .05, .09), 2)
    creep(m, (-.42, .11, -1.0), (.07, .05, .1), 3)
    # A climber has found the rail.
    for i in range(12):
        t = i/11
        z = half*(.93-.62*t)
        a = 5*t
        p = (wide-.015+.032*cos(a), (.1+.35*min(1, t*2.2))+arch(z), z+.03*sin(a))
        leafy(m, p, (cos(a), .5, sin(a)), .075, 3, FERN, i)
        if i % 4 == 2:
            bloom(m, add(p, (.03, .03, .01)), (.8, .6, .2), .04, "f4efe2", sides=14)
    grass(m, ((.55, 1.2), (-.58, 1.18), (.57, -1.18), (-.56, -1.2), (.5, .6), (-.52, -.55)), .16)
    save(m, "arched_bridge")


ALL = (tiered_fountain, reflecting_pool, water_channel, lily_tub, hand_pump, clam_fountain, spout_basin, log_spring, little_waterfall, arched_bridge)

if __name__ == "__main__":
    run(ALL)
