"""Build the seasonal decorations: season wreath, season garland, egg tree, kite, bunting, lemonade stand, corn stook,
harvest cart, trimmed fir and winter sled.

    python tools/models/seasonal.py [-- NAME ...]

then finish.py with the same names, and paint_marks.py for the stand and the cart. See docs/modeling.md.

NAME_spring, NAME_summer, NAME_autumn and NAME_winter are worn over the plain wreath and garland, one at a time.
What moves is in src/world/season_decor.gd, which has to agree with this script on where eggs, candles and string hang.
"""
import sys
from math import atan2, dist, cos, pi, sin, sqrt, tau
from pathlib import Path

import bpy  # noqa: F401  Has to come before mathutils outside Blender.
from mathutils import noise

sys.path.insert(0, str(Path(__file__).resolve().parent))
from kit.cloth import pad  # noqa: E402
from kit.core import GOLDEN, O, X, Y, Z, add, cross, mix, mul, smooth, sub, tone, unit  # noqa: E402
from kit.files import hung, run, save  # noqa: E402
from kit.marks import clean, plainly  # noqa: E402
from kit.palette import BARK, BRASS, BUTTER, CLAY, CREAM, CREAMY, DARK, FLEECE, HAT_RED, HONEY, IRON, KALE, LEAF, LINEN, OAK, PAPER, PINE, ROPE, SLATE, STRAW, TWIG_BARK, WALNUT, WASHED_BLUE, WILLOW, WILLOW_DARK  # noqa: E402
from kit.place import around, bend, put, sagging, span, spin  # noqa: E402
from kit.plants import acorn, apple, bloom, blade, ear, grass, grassy, leaf, petals, pinecone, plume, stalk, strawberry, tuft  # noqa: E402
from kit.relief import Relief  # noqa: E402
from kit.rope import cord, twist, wound  # noqa: E402
from kit.shapes import ball, hoop, rod, shaped, skin, soft, thin_solid  # noqa: E402
from kit.stone import pebble  # noqa: E402
from kit.wood import STOUT, TAPER, beam, board, lathe, sawn, turned, twig  # noqa: E402

SEASONS = ("spring", "summer", "autumn", "winter")
FIR = ("3f6644", "4d7850", "5f8a58")
# Strong reds stay red and near-full oranges stay orange in the game. Anything between turns to oak.
FALL = ("ff8d2e", "c8382e", "ffb733", "b2302f", "ff9f3f")
LINE = 1.6


def ribbon_bow(m, at, size, color, out=Z, tails=1.0):
    """Two loops and two tails, facing "out"."""
    first = len(m.points)
    side = unit(cross(Y, out)) if abs(out[1]) < .9 else X
    up = unit(cross(out, side))

    def p(x, y, z):
        return add(at, mul(side, x*size), mul(up, y*size), mul(out, z*size))
    for k in (-1, 1):
        m.sweep([(p(0, 0, 0), .1*size, .8), (p(.4*k, .26, .1), .2*size, 1), (p(.78*k, .28, .08), .19*size, 1.06), (p(.74*k, -.05, .06), .15*size, .95), (p(0, 0, .03), .08*size, .85)], color, 10, out, soften=True)
        m.sweep([(p(0, 0, 0), .08*size, .85), (p(.22*k, -.5*tails, .06), .14*size, 1), (p(.4*k, -1.05*tails, .03), .17*size, 1.05), (p(.42*k, -1.1*tails, .03), .05*size, .9)], color, 9, out)
    ball(m, p(0, 0, .1), (.15*size, .15*size, .14*size), color, 14)
    clean(m, first)


def oak_leaf(m, root, way, size, color, up):
    """An oak leaf, with five lobes on a side."""
    way, up = unit(way), unit(up)
    side = unit(cross(way, up))
    up = cross(side, way)
    first = len(m.points)

    def place(u, v):
        x = 2*v-1
        wide = .3*size*sin(pi*min(1, .08+.9*u))**.7*(.78+.3*abs(sin(3.5*pi*u)))
        return add(root, mul(way, size*u), mul(side, x*wide), mul(up, .16*size*(x*x*.5+.35*sin(pi*u))))
    skin(m, 14, 6, place, lambda u, v: mul(tone(color), .92+.16*u-.14*(abs(2*v-1) < .1)), up, False, back=.003)
    clean(m, first)


def berries(m, at, out, r, color, count=3):
    first = len(m.points)
    side = unit(cross(out, (.3, .8, .2)))
    over = cross(out, side)
    for i in range(count):
        a = i*tau/count+1
        ball(m, add(at, mul(out, .6*r), mul(side, 1.05*r*cos(a)), mul(over, 1.05*r*sin(a))), (r, r, r), color, 10)
    clean(m, first)


def brighten(m, first, by=1.3):
    """Pale petals that shade each other come out grey without this."""
    for i in range(first, len(m.points)):
        m.colors[i] = mul(m.colors[i], by)


def dressing(m, season, at, out, leaves, spots, size=1.0):
    """Leaves, flowers and fruit along a line. at(t) is a place on it for a share t, out(t, a) the way off it at an
    angle a, and spots are (share, angle) where the large things sit."""
    for i in range(leaves):
        t = (i+.5)/leaves
        a = i*GOLDEN
        p, way = at(t), out(t, a)
        # Not through a flower.
        if any(dist(p, at(ts)) < .075*size and sum(q*w for q, w in zip(way, out(ts, as_))) > .45 for ts, as_ in spots):
            continue
        along = unit(sub(at(min(1, t+.01)), at(max(0, t-.01))))
        lean = unit(add(way, mul(along, .9*(-1)**i)))
        long = size*(.085+.022*sin(5*i))
        if season == 0:
            leaf(m, p, lean, long, ("93b45a", "a9c56c", "7da04a")[i % 3], .2)
        elif season == 1:
            leaf(m, p, lean, long*1.05, LEAF[i % 3], .2)
        elif season == 2:
            first = len(m.points)
            oak_leaf(m, p, lean, long*1.25, FALL[i % 5], add(way, (.2*sin(i), .2, .3)))
            brighten(m, first, 1.25)
        else:
            for k in (-.5, -.17, .17, .5):
                grassy(m, p, add(p, mul(unit(add(lean, mul(along, k))), long*1.1)), .02*size, FIR[(i+int(k*3)) % 3])
    for i, (t, a) in enumerate(spots):
        way = out(t, a)
        p = add(at(t), mul(way, .062*size))
        r = size*(.066+.008*sin(3*i))
        if season == 0:
            first = len(m.points)
            if i % 3 == 1:
                petals(m, p, way, r*.95, 6, "f6d766", eye="e79a35", rows=8, columns=5, cup=.13, deep="fbc94a")
            else:
                petals(m, p, way, r, 5, ("f5a3b6", "fff1ea", "ea7f9c")[(i//2) % 3], eye="f0c85a", rows=8, columns=5, notch=.15, cup=.13, deep=("f08aa2", "ffe9c8", "e0708c")[(i//2) % 3])
            clean(m, first)
            brighten(m, first)
        elif season == 1:
            first = len(m.points)
            if i % 3 == 1:
                strawberry(m, add(p, mul(way, .01)), r*.95, way, fine=True)
            else:
                petals(m, p, way, r*1.1, 12, ("fdf6e6", "f3bd3e")[(i//2) % 2], eye="b9772e" if (i//2) % 2 else "f0b83c", wide=.42, rows=8, columns=5, eye_r=.3, cup=.12, deep=("ffe9c8", "f0b030")[(i//2) % 2])
                clean(m, first)
                brighten(m, first)
        elif season == 2:
            if i % 3 == 1:
                berries(m, p, way, r*.4, "c23a2c", 5)
            elif i % 3 == 2:
                gourd(m, add(p, mul(way, r*.3)), r*.95, way, ("ea8426", "7f9a4c")[(i//3) % 2])
            else:
                for k in (-1, 1):
                    acorn(m, add(p, mul(cross(way, Y), .03*size*k)), r*.42, "c58a45")
        elif i % 2:
            berries(m, p, way, r*.36, HAT_RED, 5)
        else:
            pinecone(m, add(p, mul(way, r*.5)), r*1.02, pi-.5*sin(2*i), .7*i, 40, 1, True)


def gourd(m, at, r, way, color, ribs=8, stem=True):
    """A small ribbed squash with its stalk along "way"."""
    way = unit(way)
    side = unit(cross(way, X if abs(way[0]) < .8 else Z))
    over = cross(way, side)
    first = len(m.points)

    def place(u, v):
        b, a = pi*(.02+.96*u), tau*v
        k = r*sin(b)**.8*(.9+.1*abs(sin(ribs/2*a))**.6)
        y = r*.72*cos(b)*(1-.12*exp_(b))
        return add(at, mul(way, y), mul(side, k*cos(a)), mul(over, k*sin(a)))
    skin(m, 14, ribs*5, place, lambda u, v: mul(tone(color), .92+.16*abs(sin(ribs/2*tau*v))**.6-.1*smooth(.7, 1, u)), ("heart", at))
    clean(m, first)
    brighten(m, first, 1.28)
    if stem:
        first = len(m.points)
        top = add(at, mul(way, r*.62))
        m.sweep([(top, r*.17, .8), (add(top, mul(way, r*.2)), r*.1, 1), (add(top, mul(way, r*.42), mul(side, r*.14)), r*.095, 1.08)], "7a8a48", 9, side)
        plainly(m, first)


def exp_(b):
    return smooth(.6, 0, b)


def pumpkin(m, at, r, seed=0, color="f26c1c", tilt=(0, 1, 0), ribs=10):
    gourd(m, at, r, tilt, color, ribs)
    way = unit(tilt)
    first = len(m.points)
    top = add(at, mul(way, r*.72))
    for k in range(2):
        a = seed*2.1+k*2.6
        blade(m, top, add(top, (.62*r*cos(a), .06*r, .62*r*sin(a))), .42*r, LEAF[k], up=Y, teeth=.12, rows=8, columns=6)
    m.sweep([(add(top, (.09*r*cos(.9*k+seed)+.05*r*k*cos(seed), .1*r+.012*r*k, .09*r*sin(.9*k+seed)+.05*r*k*sin(seed))), .03*r, 1) for k in range(14)], "6f8a45", 6, Y)
    plainly(m, first)


# --- Season wreath -------------------------------------------------------------------------

WREATH = (0, .33, .055)
WREATH_R = .225


def ring(t):
    a = tau*t
    return WREATH[0]+WREATH_R*sin(a), WREATH[1]+WREATH_R*cos(a), WREATH[2]


def off_ring(t, a):
    # Never backwards into the wall.
    a = pi*(.5+.62*sin(a))
    return unit((sin(tau*t)*cos(a), cos(tau*t)*cos(a), max(-.05, sin(a))))


def season_wreath():
    m = Relief()
    for k in range(6):
        twig(m, [add(ring((i/14+.17*k) % 1), (.012*sin(2.3*i+k), .012*cos(1.7*i+2*k), .02*sin(i*1.9+k*1.1))) for i in range(15)], .0125, .008, (WILLOW, WILLOW_DARK, "a5803f")[k % 3], k, steps=4, n=7)
    for t in (.12, .45, .8):
        p = ring(t)
        wound(m, p, (cos(tau*t), -sin(tau*t), 0), .036, .007, 4)
    cord(m, bend([(-.03, .55, .05), (0, .635, .02), (.03, .55, .05)], 6), .006)
    ball(m, (0, .635, .02), (.014, .014, .012), BRASS, 12)
    save(m, "season_wreath")
    for s, name in enumerate(SEASONS):
        m = Relief()
        spots = [(.5+.052*(i-5)*(1.15 if s != 2 else 1.1), .35*sin(2.2*i)) for i in range(11)]
        dressing(m, s, ring, off_ring, (86, 86, 130, 74)[s], spots)
        ribbon_bow(m, (0, WREATH[1]+WREATH_R-.01, .1), .1, ("f0c4cf", "f6e3a0", "c8382e", "c23b36")[s], tails=1.15)
        clean(m, len(m.points))
        save(m, "season_wreath_"+name)


# --- Season garland ------------------------------------------------------------------------

GARLAND = 1.36


def swag(t):
    return LINE*(t-.5)*.985, GARLAND-.27*4*t*(1-t), 0


def off_swag(t, a):
    return unit((.25*sin(3*a), cos(a)*.8-.15, sin(a)))


def season_garland():
    m = Relief()
    for s in (-1, 1):
        x = s*LINE/2
        twig(m, [(x, -.08, 0), (x+.012*s, .4, .01), (x-.008, .9, -.008), (x, GARLAND+.12, 0)], .034, .027, TWIG_BARK, s, n=10)
        # A fork at the top holds the rope.
        twig(m, [(x, GARLAND-.05, 0), (x+.05, GARLAND+.05, .01), (x+.065, GARLAND+.16, .012)], .018, .013, TWIG_BARK, s+3)
        wound(m, (x, GARLAND-.005, 0), Y, .032, .008, 4)
        pebble(m, (x+.05, .015, .05), (.05, .035, .045), "b8ae9f", s+2, s, moss=.6)
        pebble(m, (x-.05, .012, -.045), (.04, .03, .04), "c9bda9", s+5, s, moss=.4)
    twist(m, [swag(i/30) for i in range(31)], .012, WILLOW, 26)
    grass(m, ((-.76, .09), (.75, -.09)), .16)
    save(m, "season_garland_0")
    for s, name in enumerate(SEASONS):
        m = Relief()
        n = 9
        spots = [((i+.5)/n, (pi/2+.35*sin(2*i))*side) for i in range(n) for side in (1, -1)]
        dressing(m, s, swag, off_swag, (96, 96, 190, 84)[s], spots, 1.4)
        for side in (-1, 1):
            for z in (-1, 1):
                ribbon_bow(m, (side*LINE/2*.985, GARLAND+.0, .045*z), .085, ("f0c4cf", "f6e3a0", "c8382e", "c23b36")[s], (0, 0, z), 1.3)
        save(m, "season_garland_"+name)


# --- Egg tree ------------------------------------------------------------------------------

# Where the eggs hang.
EGGS = ((-.3, .66, .1), (.31, .7, .06), (-.13, .8, .2), (.15, .62, .23), (.02, .98, .05), (-.24, .92, -.1), (.25, .94, -.12), (-.04, .7, -.24), (.4, .88, .16), (-.4, .84, .02))


def egg_tree():
    m = Relief()
    soft(m, O, [(0, .1, .75), (.01, .115, .9), (.1, .145, 1), (.2, .165, 1.02), (.235, .17, 1), (.245, .185, 1.05), (.285, .188, 1.1), (.295, .178, 1.12), (.285, .16, .8), (.25, .155, .6), (.248, .003, .55)], CLAY, 40, caps=False)
    first = len(m.points)
    for i in range(14):
        a = i*tau/14
        bloom(m, around(a, .16, .15), around(a), .021, (CREAM, "e9c6cf")[i % 2], sides=10)
    for y in (.09, .21):
        m.cord([around(i*tau/40, .1475+.0205*(y > .15), y) for i in range(41)], .0045, PAPER, 5, Y)
    clean(m, first)
    first = len(m.points)
    m.profile((0, .25, 0), [(-.01, .157, .8), (.012, .12, 1), (.02, .003, 1.05)], "7a9a48", 26, caps=False)
    plainly(m, first)
    tuft(m, (0, .25, 0), .13, .1, 26, .012, LEAF)
    # Branches that divide twice. Each egg has a twig of its own.
    for i, egg in enumerate(EGGS):
        low = (.03*sin(2*i), .24, .03*cos(2*i))
        mid = (egg[0]*.32+.02*sin(3*i), .46+.03*sin(i), egg[2]*.32)
        high = (egg[0]*.82, egg[1]+.075, egg[2]*.82)
        tip = (egg[0]*1.25, egg[1]+.12+.05*sin(4*i), egg[2]*1.25)
        path = bend([low, mid, high, (egg[0], egg[1]+.09, egg[2]), tip], 5)
        rod(m, path, .0125, TWIG_BARK, 7, end=.0045, curve=False)
        side = (tip[0]*.55+.12*cos(2*i), tip[1]+.12, tip[2]*.55+.12*sin(2*i))
        rod(m, bend([mid, mix(mid, side, .5), side], 5), .0075, "8a6547", 6, end=.0035)
        for k in range(9):
            t = .35+.65*k/8
            p = path[int(t*(len(path)-1))]
            a = k*GOLDEN+i
            way = unit((cos(a), .7, sin(a)))
            if k % 3 == 1:
                # Soft catkins.
                ball(m, add(p, mul(way, .02)), (.012, .02, .012), FLEECE[k % 3], 9)
            else:
                leaf(m, p, way, .045, ("a9c56c", "93b45a")[k % 2], .2)
        for k in range(3):
            leaf(m, side, unit((cos(k*2.1+i), .9, sin(k*2.1+i))), .045, "a9c56c", .2)
    grass(m, ((.17, .08), (-.16, .1)), .1)
    save(m, "egg_tree")
    for k, (base, trim, dots) in enumerate((("f2a7b4", "fdf1e2", "c9566e"), ("a5cfe0", "fdf3d8", "4f86a8"), ("f5d36c", "fdf6e6", "d9772f"), ("bfa9dc", "f9ecf4", "7d5fa8"))):
        m = Relief()
        rows = []
        for i in range(17):
            b = pi*i/16
            rows.append((-.092-.05*cos(b), max(.0015, .037*sin(b)*(1+.13*cos(b))), .92+.12*i/16))

        def banded(p, a, i, tint):
            h = i/16
            if .4 < h < .6:
                return p, mul(tone(trim), .97)
            if k % 2 and (.24 < h < .32 or .68 < h < .76):
                return p, tone(dots)
            return p, tint
        m.profile(O, rows, base, 24, deform=banded)
        for i in range(8):
            a = i*tau/8
            bloom(m, around(a, .0385, -.092), around(a), .0125, dots, sides=8)
        for i in range(6):
            a = i*tau/6+.3
            for y, r in ((-.063, .0275), (-.121, .034)):
                if not k % 2:
                    ball(m, around(a, r, y), (.0055, .0055, .0055), trim, 8)
        m.cord([(0, -.045, 0), (.006, -.02, 0), (0, .004, 0), (-.006, -.02, 0), (0, -.045, 0)], .0022, dots, 5, Z)
        clean(m)
        hung(m, "egg_tree_egg_%d" % k, .8)


# --- Kite ----------------------------------------------------------------------------------

REEL = (0, .5, -.05)


def kite():
    m = Relief()
    # A stake with a reel on it, and a bundle of spare bows.
    turned(m, (0, -.08, 0), (0, .66, 0), .032, OAK, [(0, .7, .7), (.1, 1, .85), (.7, .95, 1), (.93, 1, 1.05), (.97, 1.3, 1.08), (1, .5, 1.1)], .4, 14)
    first = len(m.points)
    turned(m, (-.13, REEL[1], REEL[2]), (.13, REEL[1], REEL[2]), .02, HONEY, [(0, 1.4, .95), (.06, 1.5, 1.05), (.1, .9, 1), (.9, .9, 1), (.94, 1.5, 1.05), (1, 1.4, .95)], .2, 12, "board")
    for s in (-1, 1):
        m.profile((s*.075, REEL[1], REEL[2]), [(-.009, .06, .85), (-.007, .068, 1), (.007, .068, 1), (.009, .06, 1.05), (.009, .002, 1)], PINE, 20, X, ref=Y)
    for k in range(10):
        hoop(m, [((-.06+.0133*k, REEL[1]+.046*cos(a), REEL[2]+.046*sin(a)), .0085, .92+.1*(k % 2)) for a in (i*tau/18 for i in range(18))], LINEN, 5, X)
    plainly(m, first+0)
    rod(m, [(.12, REEL[1], REEL[2]), (.135, REEL[1]+.045, REEL[2]), (.17, REEL[1]+.05, REEL[2])], .009, WALNUT, 7, curve=False)
    ribbon_bow(m, (0, .6, .04), .085, "4f8fb0")
    for i in range(5):
        a = i*tau/5+.4
        pebble(m, around(a, .075, .02), (.055, .04, .045), ("b8ae9f", "c9bda9", "a9a49e")[i % 3], i, a, moss=.4)
    grass(m, ((.12, .05), (-.11, .07), (.03, -.12)), .16)
    save(m, "kite")
    # The kite itself, tied at the origin: four fields of cloth over two sticks.
    m = Relief()
    w, up, down = .42, .36, .62
    colors = ("e4573f", "f6cf5c", "4f9cc0", "f8ecd0")

    def bowed_(x, y):
        return .1*(1-(x/w)**2)-.02*(y/down)**2-.06

    for k, (sx, top) in enumerate(((-1, 1), (1, 1), (-1, -1), (1, -1))):
        grid = []
        for r in range(9):
            v = r/8
            y = v*(up if top > 0 else -down)
            reach = w*(1-v)
            grid.append([(sx*reach*c/8, y, bowed_(sx*reach*c/8, y)-.035*sin(pi*c/8)*sin(pi*v)) for c in range(9)])
        # A stripe along the hem.
        thin_solid(m, grid, Z, .006, lambda r, c, k=k: mul(tone(colors[(k*3) % 4] if c < 7 else PAPER), .93+.1*noise.noise((r*.5, c*.5, k))))
    first = len(m.points)
    rod(m, [(0, up+.02, bowed_(0, up)-.012), (0, 0, bowed_(0, 0)-.012), (0, -down-.02, bowed_(0, -down)-.012)], .009, HONEY, 7)
    rod(m, [(-w-.02, 0, bowed_(-w, 0)-.012), (-w/2, 0, bowed_(w/2, 0)-.012), (0, 0, bowed_(0, 0)-.016), (w/2, 0, bowed_(w/2, 0)-.012), (w+.02, 0, bowed_(w, 0)-.012)], .009, HONEY, 7)
    clean(m)
    bloom(m, (0, 0, bowed_(0, 0)+.004), Z, .1, "f8ecd0", sunflower=True, sides=24)
    for x, y in ((0, up*.75), (0, -down*.6)):
        rod(m, [(x, y, bowed_(x, y)), (0, y*.3, .16), (0, 0, .24)], .003, LINEN, 5)
    clean(m, first)
    m.points = [add(p, (0, 0, -.24)) for p in m.points]
    hung(m, "kite_sail", 2)
    m = Relief()
    ribbon_bow(m, O, .11, "e4573f", tails=.6)
    clean(m)
    hung(m, "kite_bow_0", 2)
    m = Relief()
    ribbon_bow(m, O, .1, "f6cf5c", tails=.6)
    clean(m)
    hung(m, "kite_bow_1", 2)


# --- Bunting -------------------------------------------------------------------------------

FLAGS = 1.5


def bunting():
    m = Relief()
    path = sagging((-LINE/2, FLAGS, 0), (LINE/2, FLAGS, 0), .15, 49)
    for s in (-1, 1):
        x = s*LINE/2
        turned(m, (x, -.06, 0), (x, FLAGS+.1, 0), .026, CREAMY[0], [(0, .9, .65), (.05, 1.2, .85), (.09, 1, .95), (.5, .92, 1), (.92, .9, 1.03), (.94, 1.35, 1.05), (.96, 1, 1), (1, .8, 1)], s, 14)
        striped = len(m.points)

        def spiral(p, a, q, tint):
            # The points turn along with the stripe, so its edge is clean.
            b = atan2(p[2], p[0]-x)+q*.3
            return (x+.0285*cos(b), p[1], .0285*sin(b)), tone(HAT_RED, 1.1) if a/tau % 1 < .43 else mul(tint, 1.1)
        m.profile((x, 0, 0), [(.1+1.36*q/90, .0285, 1) for q in range(91)], CREAMY[0], 26, caps=False, deform=spiral)
        clean(m, striped)
        ball(m, (x, FLAGS+.135, 0), (.042, .042, .042), "d9604c", 18)
        clean(m, len(m.points)-60)
        wound(m, (x, FLAGS, 0), Y, .027, .007, 3)
    m.cord(path, .0065, PAPER, 6, Y)
    count = 9
    prints = (("e4705c", None), ("f8eccf", "stripe"), ("6fa9c4", None), ("f4cd62", "check"), ("8fae62", None), ("f8eccf", "dots"))
    for i in range(count):
        first = len(m.points)
        color, mark = prints[(i*5) % 6]
        mid = (i+.5)/count
        wide, long = LINE/count*.46, .215

        def line(x):
            t = x/LINE+.5
            return FLAGS-.15*4*t*(1-t)
        cx = LINE*(mid-.5)
        grid = []
        fine = 2 if mark == "check" else 1
        for r in range(10*fine+1):
            v = r/10/fine
            grid.append([(cx+(c/8/fine*2-1)*wide*(1-v*.97), line(cx+(c/8/fine*2-1)*wide)*(1-v)+(line(cx)-long)*v+.004, .01*sin(3*(c/8/fine*2-1)+i)*v+.025*v*sin(1.7*i)+.003) for c in range(8*fine+1)])

        def print_(r, c):
            q = tone(color, .95+.05*r/10/fine)
            if mark == "stripe" and c in (1, 2, 5, 6):
                q = tone("5f93b4")
            if mark == "check" and (r//4+c//4) % 2:
                q = tone("fbf0cf")
            return mul(q, .72) if r == 0 else q
        thin_solid(m, grid, Z, .007, print_)
        if mark == "dots":
            for r, c in ((1, 1), (1, 4), (1, 7), (4, 2), (4, 6), (7, 4)):
                for z, d in ((.0005, 1), (-.0075, -1)):
                    m.profile(add(grid[r][c], (0, 0, z)), [(0, .0125, .9), (.003, .011, 1), (.0035, .001, 1)], "dd6a57", 12, (0, 0, d), ref=X)
        clean(m, first)
    grass(m, ((-.76, .07), (.75, -.07)), .16)
    save(m, "bunting_0")


# --- Lemonade stand ------------------------------------------------------------------------

TOP = .84
WARM = ("fbe3b0", "f6d9a0", "ffe9bd", "f3d49a")


def lemon(m, at, r, way=X, color="f7d348"):
    first = len(m.points)
    m.profile(at, [(-1.42*r, .02*r, .9), (-1.36*r, .16*r, .9), (-1.15*r, .3*r, .95), (-.85*r, .72*r, .98), (-.4*r, .97*r, 1), (0, 1.02*r, 1.02), (.4*r, .97*r, 1.02), (.85*r, .7*r, 1.02), (1.15*r, .28*r, 1), (1.4*r, .02*r, .95)], color, 16, way, ref=Y if abs(way[1]) < .8 else X)
    clean(m, first)


def lemon_slice(m, at, r, out=Z):
    part = Relief()
    part.profile(O, [(0, r*.96, .9), (.012, r, 1), (.018, r*.97, 1.05), (.018, r*.86, 1)], "f4c63c", 30, Z, caps=False)
    part.profile(O, [(.018, r*.87, 1), (.0185, .002, 1)], "fdf3cf", 30, Z)
    for i in range(8):
        a = (i+.5)*tau/8
        outline = [(r*.1*sin(a), r*.1*cos(a))]+[(r*.78*sin(a+d), r*.78*cos(a+d)) for d in (.31, .16, 0, -.16, -.31)]
        part.plane()
        part.slab(outline, .012, .025, "f7cf3a", bevel=.006)
    clean(part)
    if out == Z:
        put(m, part, at)
    else:
        put(m, part, at, spin(Y, pi) if out[2] < -.5 else spin(X, -pi/2))


def lemonade_stand():
    m = Relief()
    w, front = .78, .3
    # Posts, the lower ones behind.
    for x in (-w+.05, w-.05):
        beam(m, (x, -.03, front-.05), (x, 1.62, front-.05), .06, .06, OAK, x)
        beam(m, (x, -.03, -front+.05), (x, 1.87, -front+.05), .06, .06, OAK, x+1)
        beam(m, (x, 1.585, front-.02), (x, 1.85, -front+.02), .05, .05, OAK, x+2, "lengthwise", face=X)
        beam(m, (x, .12, -front+.05), (x, .12, front-.05), .06, .045, WALNUT, x+3, "lengthwise", face=X)
    for y, z in ((1.58, front-.05), (1.85, -front+.05)):
        beam(m, (-w, y, z), (w, y, z), .055, .05, OAK, y, "board")
    # The painted front and sides, extra pale because the counter and the awning shade them.
    first = len(m.points)
    n = 9
    for i in range(n):
        x = -w+.06+(i+.5)*(2*w-.12)/n
        board(m, x, .44, (2*w-.12)/n*.975, .72, front-.03, front+.0, WARM[i % 4], i*.7, "upright", .012)
    for s in (-1, 1):
        for i in range(3):
            z = -front+.1+(i+.5)*(2*front-.2)/3
            part = Relief()
            board(part, -z*s, .44, (2*front-.2)/3*.975, .72, 0, .028, WARM[(i+s) % 4], i+s, "upright", .012)
            put(m, part, (s*(w-.035), 0, 0), spin(Y, s*pi/2))
    for i in range(first, len(m.points)):
        m.colors[i] = mul(m.colors[i], 1.45 if abs(m.points[i][0]) < w-.05 else 1.25)
    beam(m, (-w+.02, .1, front+.008), (w-.02, .1, front+.008), .075, .03, HONEY, .3, "board")
    # The counter and a shelf for the back.
    for i in range(4):
        z = -front-.02+(i+.5)*(2*front+.12)/4
        beam(m, (-w-.05, TOP-.022, z), (w+.05, TOP-.022, z), (2*front+.12)/4*.98, .045, (HONEY, PINE, "dca265", HONEY)[i], i, "board", face=Y)
    beam(m, (-w+.08, .34, -.08), (w-.08, .34, -.08), .34, .03, PINE, .8, "board", face=Y)
    for x, r in ((-.4, .1), (-.12, .085)):
        lathe(m, (x, .355, -.1), [(0, r*.8, .8), (.01, r*.9, .95), (.12, r, 1), (.2, r*.95, 1), (.21, r*1.04, 1.06), (.225, r*.96, 1), (.23, .002, .9)], OAK, 22)
    # The sign: a slice of lemon in a wreath of leaves.
    first = len(m.points)
    outline = [(.235*cos(a)*(1+.02*sin(3*a)), .47+.2*sin(a)*(1+.02*cos(2*a))) for a in (i*tau/36 for i in range(36))]
    shaped(m, outline, front+.0, front+.03, "a5653c", .012)
    for i in range(18):
        a = i*tau/18
        p = (.17*cos(a), .47+.145*sin(a), front+.034)
        leaf(m, p, (-sin(a), cos(a), .35), .065, LEAF[i % 3], .2*(-1)**i)
    # The awning, in broad stripes with a scalloped hem.
    first = len(m.points)
    stripes = 10

    def awning(u, v):
        x = (2*v-1)*(w+.1)
        z = -front-.06+(2*front+.32)*min(u/.84, 1)
        y = 1.965-.4*min(u/.84, 1)-.035*sin(pi*min(u/.84, 1))
        if u > .84:
            fall = (u-.84)/.16
            y -= fall*(.085+.05*abs(sin(stripes*pi*v))**.7)
            z += .02*fall
        return x, y, z

    def cloth_(u, v):
        return mul(tone("f2c44c" if int(min(v, .9999)*stripes) % 2 else "efe2c2"), (.84+.1*abs(sin(stripes*pi*v)))*(.86 if u > .95 else 1)*(.8 if abs(v*stripes-round(v*stripes)) < .02 else 1))
    skin(m, 16, stripes*6, awning, cloth_, (0, 1, .4), False, back=.008)
    clean(m, first)
    # A bowl for whatever there is.
    first = len(m.points)
    soft(m, (.5, TOP, .06), [(0, .06, .8), (.012, .07, .95), (.05, .125, 1), (.085, .15, 1.05), (.092, .147, 1.1), (.085, .138, .9), (.04, .1, .7), (.035, .003, .65)], WASHED_BLUE, 32, caps=False)
    clean(m, first)
    grass(m, ((-.84, .28), (.85, .2), (-.8, -.3), (.8, -.33), (.2, .36), (-.35, .37)), .16)
    save(m, "lemonade_stand")
    # In the warm half of the year: a jug and three beakers.
    m = Relief()
    w, front = .78, .3
    soft(m, (-.12, TOP, .02), [(0, .075, .75), (.01, .088, .92), (.06, .108, 1), (.13, .105, 1), (.2, .07, 1.02), (.245, .062, 1.03), (.275, .075, 1.08), (.281, .07, 1.1), (.27, .062, .85), (.2, .06, .7), (.195, .003, .7)], "f6ecd4", 34, caps=False)
    m.sweep([((-.215, TOP+.09, .02), .0145, .9), ((-.275, TOP+.13, .02), .0145, 1), ((-.265, TOP+.215, .02), .0145, 1.02), ((-.185, TOP+.24, .02), .0145, 1)], "f6ecd4", 10, Z, soften=True)
    for i in range(3):
        lemon(m, add((-.12, TOP+.1, .02), mul((sin(.9*i-.9), 0, cos(.9*i-.9)), .101)), .02, unit((cos(.9*i-.9), .4, -sin(.9*i-.9))))
    rod(m, [(-.13, TOP+.2, .02), (-.1, TOP+.33, .03), (-.085, TOP+.4, .035)], .006, HONEY, 7)
    lemon_slice(m, (-.075, TOP+.276, .075), .034)
    for i, (x, z) in enumerate(((.13, .13), (.24, .05), (.12, -.04))):
        soft(m, (x, TOP, z), [(0, .03, .8), (.006, .036, .95), (.1, .044, 1.04), (.104, .042, 1.08), (.1, .038, .9), (.082, .036, .8)], ("a9d3e0", "f0b7a4", "b9cf9a")[i], 22, caps=False)
        m.profile((x, TOP+.082, z), [(0, .0365, 1), (.001, .001, 1.05)], "f9e27c", 22)
        rod(m, [(x-.01, TOP+.04, z), (x+.02, TOP+.15, z+.01)], .0038, "e4705c", 6)
    clean(m)
    # The sign is a slice of lemon, with more lemons beside it, at a post and in the bowl.
    lemon_slice(m, (0, .47, front+.032), .115)
    for s in (-1, 1):
        for i, (dx, dy) in enumerate(((.44, .1), (.53, -.03), (.42, -.09))):
            lemon(m, (s*dx, .46+dy, front+.012), .036, unit((1, .5*s*(-1)**i, 0)))
            for k in (-1, 1):
                leaf(m, (s*dx, .49+dy, front+.012), (.7*k, .7, .3), .055, LEAF[i], .2)
    for i, (x, y, z) in enumerate(((.44, .095, .03), (.55, .095, .02), (.5, .095, .13), (.5, .155, .06))):
        lemon(m, (x, TOP+y, z), .047, unit((cos(2*i), .15, sin(2*i))))
    leaf(m, (.5, TOP+.2, .06), (.5, .5, .3), .07, LEAF[0], .2)
    leaf(m, (.5, TOP+.2, .06), (-.5, .5, .2), .06, LEAF[1], .2)
    for i in range(4):
        p = (w-.05, 1.42-.1*i, front-.0)
        lemon(m, p, .034, unit((.6*(-1)**i, .7, .3)))
        for k in (-1, 1):
            leaf(m, add(p, (0, .04, 0)), (.8*k, .3, .5), .06, LEAF[i % 3], .2)
    cord(m, [(w-.05, 1.56, front), (w-.045, 1.3, front+.01), (w-.05, 1.06, front)], .005)
    save(m, "lemonade_stand_warm")
    # When it is cold there is cocoa.
    m = Relief()
    soft(m, (-.12, TOP, .02), [(0, .08, .7), (.01, .1, .9), (.05, .125, 1), (.11, .12, 1), (.155, .085, 1.02), (.165, .088, 1.05), (.185, .06, 1), (.2, .02, 1), (.21, .018, 1), (.222, .026, 1.1), (.236, .018, 1.12), (.24, .002, 1.1)], "c4503f", 36)
    m.sweep([((-.02, TOP+.07, .02), .026, .85), ((.045, TOP+.12, .02), .019, 1), ((.075, TOP+.165, .02), .015, 1.05), ((.09, TOP+.172, .02), .014, 1.05)], "c4503f", 12, Z, soften=True)
    m.sweep([((-.2, TOP+.14, .02), .0085, .9), ((-.19, TOP+.27, .02), .0085, 1), ((-.12, TOP+.31, .02), .012, 1.05), ((-.05, TOP+.27, .02), .0085, 1), ((-.04, TOP+.14, .02), .0085, .9)], IRON, 8, Z, soften=True)
    for i, (x, z) in enumerate(((.2, .13), (.3, .02), (.16, -.06))):
        soft(m, (x, TOP, z), [(0, .034, .8), (.006, .042, .95), (.05, .047, 1), (.085, .046, 1.04), (.089, .044, 1.08), (.085, .04, .9), (.07, .039, .8)], ("f6ecd4", "a9c8d0", "e8c36a")[i], 24, caps=False)
        m.profile((x, TOP+.07, z), [(0, .0395, 1), (.001, .001, 1.05)], "7a4a34", 22)
        for k in range(3):
            soft(m, (x+.016*cos(2.1*k+i), TOP+.068, z+.016*sin(2.1*k+i)), [(0, .009, .95), (.004, .0115, 1), (.013, .0115, 1.05), (.016, .008, 1.05), (.017, .001, 1.05)], "fdf5ea", 10)
        m.sweep([((x+.043, TOP+.022, z), .0065, .95), ((x+.075, TOP+.03, z), .0065, 1), ((x+.075, TOP+.065, z), .0065, 1), ((x+.044, TOP+.072, z), .0065, 1)], ("f6ecd4", "a9c8d0", "e8c36a")[i], 8, Z, soften=True)
    clean(m)
    # The sign is a mug, between sprigs of fir with berries. Cones hang at the post, and there are biscuits.
    first = len(m.points)
    m.profile((0, .47, front+.032), [(0, .115, .9), (.008, .118, 1), (.012, .11, 1.05), (.012, .001, 1.05)], "ffe9bd", 34, Z, caps=False)
    shaped(m, [(-.05, .52), (-.045, .42), (-.03, .405), (.03, .405), (.045, .42), (.05, .52)][::-1], front+.042, front+.06, "c4473a", .006)
    m.sweep([((.045, .5, front+.05), .007, .95), ((.075, .495, front+.05), .007, 1), ((.075, .445, front+.05), .007, 1), ((.044, .435, front+.05), .007, 1)], "c4473a", 8, Z, soften=True)
    for x in (-.02, .012, .03):
        rod(m, bend([(x-.02, .535, front+.05), (x-.008, .552, front+.05), (x-.022, .57, front+.05)], 4), .004, "b08a6a", 5)
    clean(m, first)

    def sprig(at, ways, long, out):
        for way in ways:
            for k in range(6):
                p = add(at, mul(way, long*k/6), mul(out, .008))
                side = cross(way, out)
                for q in (-1, 1):
                    grassy(m, p, add(p, mul(unit(add(way, mul(side, .9*q), mul(out, .35))), .055)), .013, FIR[k % 3], .1)
    for s in (-1, 1):
        p = (s*.47, .47, front+.012)
        sprig(p, ((-.8*s, .6, 0), (.5*s, .85, 0), (.9*s, -.4, 0), (-.5*s, -.85, 0)), .11, Z)
        berries(m, add(p, (0, 0, .012)), Z, .02, HAT_RED, 5)
    cord(m, [(w-.05, 1.56, front), (w-.045, 1.3, front+.01), (w-.05, 1.06, front)], .005)
    for i in range(4):
        p = (w-.05, 1.42-.1*i, front+.0)
        sprig(add(p, (0, .04, 0)), ((-.8, .25, 0), (.8, .25, 0)), .05, Z)
        if i % 2:
            berries(m, add(p, (0, .01, .02)), Z, .017, HAT_RED, 4)
        else:
            pinecone(m, add(p, (0, .02, .02)), .075, pi, i, 40, 1, True)
    first = len(m.points)
    for i in range(9):
        a, r = i*GOLDEN, .075*sqrt((i+.5)/9)
        n = unit((.35*sin(a), 1, .35*cos(a)))
        p = add((.5, TOP+.078+.014*(i % 3)+.016*(i > 5), .06), around(a, r))
        m.profile(p, [(0, .034, .8), (.006, .038, 1), (.013, .034, 1.06), (.015, .001, 1.1)], ("d9954a", "c67f3c")[i % 2], 16, n, ref=X)
        for k in range(4):
            ball(m, add(p, mul(n, .014), around(k*1.6+i, .018)), (.005, .004, .005), "6b4030", 6)
    clean(m, first)
    save(m, "lemonade_stand_cold")


# --- Corn stook ----------------------------------------------------------------------------

STOOK = .98  # Where the crow sits.


def corncob(m, at, way, size, husk=True, color="f3c34a"):
    way = unit(way)
    side = unit(cross(way, X if abs(way[0]) < .8 else Z))
    over = cross(way, side)
    first = len(m.points)

    def place(u, v):
        a = tau*v
        r = .19*size*(sin(pi*min(.985, .13+.86*u)))**.55*(1+.075*abs(sin(6*a))*abs(sin(11*pi*u+(int(v*12) % 2)*pi/2)))
        return add(at, mul(way, size*(u-.0)), mul(side, r*cos(a)), mul(over, r*sin(a)))
    skin(m, 33, 48, place, lambda u, v: mul(tone(color), .84+.24*abs(sin(6*tau*v))*abs(sin(11*pi*u+(int(v*12) % 2)*pi/2))), ("heart", add(at, mul(way, size*.5))))
    clean(m, first)
    if husk:
        for k in range(5):
            a = k*tau/5+.3
            out = add(mul(side, cos(a)), mul(over, sin(a)))
            blade(m, add(at, mul(out, .06*size)), add(at, mul(way, size*(-.22 if k % 2 else .2)), mul(out, .5*size)), .2*size, ("dcc37c", "c9b368", "b9ae62")[k % 3], up=unit(sub(way, mul(out, .4))), rows=7, columns=4)


def corn_stook():
    m = Relief()
    # Stalks lean together and are tied below their tassels.
    n = 34
    for i in range(n):
        a = i*GOLDEN
        far = .1+.24*sqrt((i+.5)/n)
        foot = around(a, far, -.02)
        waist = around(a+.25, .02+.075*(far-.1)/.24, .78)
        high = 1.12+.1*sin(3*i)
        top = around(a+.4, .09+.12*((i*.618) % 1), high)
        path = bend([foot, mix(foot, waist, .55), waist, top], 4)
        first = len(m.points)
        rod(m, path, .0135, ("c9ac5e", "b99a50", "d6bd74", "a9a055")[i % 4], 7, end=.007, curve=False)
        # Long dry leaves that bend over.
        for k in range(3):
            q = path[2+(3*k+i) % 9]
            b = a+1.3*(k-1)+.4*sin(i)
            out = around(b)
            long = .3+.08*sin(2*i+k)
            tip = add(q, mul(out, long*.62), (0, -.12-.05*sin(i), 0))
            mid = add(q, mul(out, long*.34), (0, .12, 0))
            w = .021
            across = cross(out, Y)

            def strap(u, v):
                p = add(mul(q, (1-u)**2), mul(mid, 2*u*(1-u)), mul(tip, u*u))
                return add(p, mul(across, w*(2*v-1)*(sin(pi*min(1, .2+.8*u)))**.6*(1 if u < .98 else .2)), (0, .008*abs(2*v-1), 0))
            skin(m, 7, 2, strap, lambda u, v: tone(("d8c27c", "c4b060", "e2cf90", "aeb06a")[(i+k) % 4], .85+.25*u), Y, False, back=.002)
        # The tassel.
        for k in range(4):
            b = a+k*1.6
            rod(m, [top, add(top, around(b, .045, .06)), add(top, around(b, .1, .075-.02*(k % 2)))], .0055, ("d9b45c", "c9994a")[k % 2], 5, end=.003)
        plainly(m, first)
    for k in range(5):
        wound(m, (0, .74+.017*k, 0), Y, .118, .011, 1)
    ribbon_bow(m, (0, .78, .135), .1, "c8382e", tails=1.2)
    for i, a in enumerate((-.75, .7, 2.3, -2.4)):
        corncob(m, around(a, .19+.02*(i % 2), .62), add(around(a, .5), (0, -1, 0)), .19)
    pumpkin(m, (.36, .13, .26), .17, 1)
    pumpkin(m, (-.33, .1, .33), .125, 3, "f47d26", (-.2, 1, .1), 8)
    gourd(m, (.12, .065, .42), .085, (.5, .6, .5), "8a9f55")
    corncob(m, (-.12, .05, .44), (1, .1, .25), .21, True, "e9a24a")
    # A stick across the top, for a crow to stand on.
    twig(m, [(-.19, 1.082, .012), (0, 1.09, .018), (.2, 1.096, .012)], .0125, .01, TWIG_BARK, 2, n=8)
    grass(m, ((.42, -.1), (-.38, -.15), (.1, -.4)), .15)
    save(m, "corn_stook")
    # The crow, which stands on the stalks. Its head turns by itself.
    m = Relief()
    first = len(m.points)
    ink, sheen = "434a63", "5f6d92"
    m.sweep([((0, .1, -.25), .004, .8), ((0, .098, -.24), .03, .85), ((0, .1, -.14), .04, .9), ((0, .115, -.08), .06, .95), ((0, .14, .0), .082, 1), ((0, .175, .06), .072, 1.05), ((0, .215, .085), .048, 1.05), ((0, .235, .09), .02, 1)], ink, 18, X, soften=True)
    for s in (-1, 1):
        # Wings with three rows of feathers.
        for row, (z, long, y) in enumerate(((.05, .2, .165), (.055, .15, .18), (.06, .1, .195))):
            for k in range(4):
                root = (s*(.062-.006*k), y-.018*k, z-.015*k)
                blade(m, root, add(root, (s*.018-s*.03*(row == 0), -.045-.012*k, -long)), .045, (ink, sheen, "4d5674")[row], up=(s, .35, 0), rows=7, columns=4)
        rod(m, [(s*.028, .08, .01), (s*.03, .03, .015), (s*.03, .008, .018)], .007, "6d6258", 7)
        for d in (-.6, 0, .6):
            rod(m, [(s*.03, .008, .018), (s*.03+.032*sin(d), .004, .018+.034*cos(d))], .0055, "6d6258", 5, end=.003)
    clean(m, first)
    hung(m, "corn_stook_crow", STOOK)
    m = Relief()
    ball(m, (0, .03, .012), (.05, .05, .054), ink, 20)
    m.sweep([((0, .028, .055), .021, .9), ((0, .026, .09), .015, 1), ((0, .018, .125), .003, 1.05)], "e0a24a", 10, X, soften=True)
    for s in (-1, 1):
        ball(m, (s*.036, .042, .038), (.0125, .0125, .0125), "fdf6e6", 12)
        ball(m, (s*.041, .043, .045), (.0075, .0075, .0075), "2a2530", 10)
    for k in range(5):
        blade(m, (.008*(k-2), .055, -.01), (.016*(k-2), .1-.006*abs(k-2), -.062), .013, sheen, up=(.2*(k-2), .7, .5), rows=5, columns=3)
    clean(m)
    hung(m, "corn_stook_head", STOOK+.23)


# --- Harvest cart --------------------------------------------------------------------------

def cart_wheel(m, at, r, seed):
    """A wheel with eight spokes that faces Z."""
    part = Relief()
    first = len(part.points)
    part.profile(O, [(-.026, r*.86, .8), (-.026, r*.99, .9), (-.02, r, .95), (.02, r, 1), (.026, r*.99, 1.05), (.026, r*.86, 1), (.02, r*.84, .8), (-.02, r*.84, .7), (-.026, r*.86, .8)], OAK, 48, Z, caps=False)
    plainly(part, first)
    for i in range(8):
        a = i*tau/8+seed
        turned(part, (.05*cos(a), .05*sin(a), 0), (r*.88*cos(a), r*.88*sin(a), 0), .019, HONEY, TAPER, i*.3, 10, "upright")
    lathe(part, O, [(-.05, .03, .8), (-.045, .055, .9), (0, .066, 1), (.045, .055, 1.05), (.06, .035, 1.08), (.066, .002, 1.1)], WALNUT, 22, axis=Z)
    for i in range(8):
        a = i*tau/8+seed+tau/16
        ball(part, (r*.92*cos(a), r*.92*sin(a), .027), (.011, .011, .006), IRON, 8)
    put(m, part, at)


def harvest_cart():
    m = Relief()
    half, long, bed = .3, .52, .42
    for s in (-1, 1):
        put(m, _wheel(s), (0, 0, 0))
        # The shafts run the whole length and end in handles.
        m.sweep([((-long-.02, bed-.03, s*.24), .026, .9), ((.3, bed-.03, s*.24), .026, 1), ((.75, bed+.02, s*.235), .024, 1.02), ((.98, bed+.09, s*.225), .02, 1.05), ((1.08, bed+.105, s*.222), .024, 1.05), ((1.1, bed+.105, s*.222), .012, 1.05)], OAK, 12, Y, soften=True)
        beam(m, (.5, bed-.04, s*.225), (.56, -.01, s*.24), .05, .045, WALNUT, s)
    turned(m, (-.08, .34, -.42), (-.08, .34, .42), .026, IRON, [(0, 1, 1), (1, 1, 1)], 0, 12, "lengthwise")
    beam(m, (.52, .2, -.2), (.52, .2, .2), .04, .03, WALNUT, .5, "lengthwise", face=X)
    # The bed, with boards that lean out.
    for i in range(5):
        z = -half+(i+.5)*2*half/5
        beam(m, (-long, bed+.005, z), (long-.02, bed+.005, z), 2*half/5*.98, .03, (PINE, HONEY)[i % 2], i, "board", face=Y)
    for s in (-1, 1):
        for k in range(2):
            y, z = bed+.075+.115*k, half+.02+.035*k
            beam(m, (-long-.02, y, s*z), (long+.0, y, s*z), .108, .026, CREAMY[(k+(s > 0)) % 4], k+s, "board", face=(0, .3, s))
            beam(m, (s*(long-.0+.02*k), y, -half-.01), (s*(long-.0+.02*k), y, half+.01), .108, .026, CREAMY[(k+1) % 4], k+s+2, "lengthwise", face=(s, .2, 0))
        for x in (-.46, .0, .44):
            beam(m, (x, bed-.02, s*(half+.02)), (x, bed+.27, s*(half+.085)), .05, .025, OAK, x+s)
        bloom(m, (-.36, bed+.195, s*(half+.082)), (0, .25, s), .06, "e8a23c", sides=20, sunflower=True)
        bloom(m, (.24, bed+.195, s*(half+.082)), (0, .25, s), .06, "e8a23c", sides=20, sunflower=True)
    # Straw, and the harvest on it.
    first = len(m.points)
    skin(m, 8, 16, lambda u, v: (long*.95*(2*v-1), bed+.1+.1*sin(pi*u)*sin(pi*v)+.02*sin(9*u+13*v), half*(2*u-1)), lambda u, v: tone(STRAW[int(23*v+7*u) % 4], .9), Y, False)
    plainly(m, first)
    for i in range(60):
        a = i*GOLDEN
        x, z = long*.92*sin(2.1*i), half*.95*cos(3.7*i)
        stalk(m, (x, bed+.13, z), (max(-.47, min(.47, x+.14*cos(a))), bed+.2+.05*sin(i), max(-.28, min(.28, z*1.02+.1*sin(a)))), STRAW[i % 4], .006)
    pumpkin(m, (-.27, bed+.27, .02), .2, 1)
    pumpkin(m, (.1, bed+.23, -.1), .155, 2, "f47d26", (.15, 1, 0), 8)
    pumpkin(m, (.33, bed+.2, .1), .125, 4, "ee581e", (0, 1, .35), 10)
    gourd(m, (.08, bed+.2, .17), .1, (.4, .7, .6), "8a9f55")
    gourd(m, (-.07, bed+.34, .06), .085, (-.4, .8, .5), "f3cf6b", 10)
    for i, (x, y, z) in enumerate(((.37, .2, -.14), (.42, .19, -.03), (.29, .24, -.19), (-.46, .19, -.18), (-.44, .19, .2))):
        apple(m, (x, bed+y-.03, z), .055, "c8402f")
    corncob(m, (-.12, bed+.2, .24), (1, .25, .2), .2)
    corncob(m, (-.42, bed+.26, -.12), (.4, .7, -.6), .2)
    for i in range(9):
        p = (.44+.04*sin(3*i), bed+.12, -.2+.02*i)
        top = add(p, (.1+.05*sin(2*i), .34+.05*sin(5*i), -.05+.02*i))
        stalk(m, p, top, STRAW[i % 4], .0055)
        ear(m, top, unit((.5, 1, .1*sin(i))), .13, STRAW[(i+1) % 4], 5)
    vine_ = bend([(-.5, bed+.27, half+.03), (-.3, bed+.3, half+.07), (-.1, bed+.24, half+.1), (.1, bed+.28, half+.09), (.2, bed+.18, half+.11)], 5)
    rod(m, vine_, .0085, "6f8a45", 7, end=.004, curve=False)
    for i, p in enumerate(vine_[2::4]):
        blade(m, p, add(p, (.05*(-1)**i, .035, .1)), .085, LEAF[i % 3], up=(0, .8, .6), teeth=.12, rows=8, columns=6)
    grass(m, ((-.4, .46), (.1, -.46), (.6, .3), (-.2, .48)), .16)
    # The shafts take room too, so the middle of its place is not the middle of the bed.
    m.points = [add(p, (-.25, 0, 0)) for p in m.points]
    save(m, "harvest_cart")


def _wheel(s):
    part = Relief()
    cart_wheel(part, (-.08, .34, s*.4), .34, .2*s)
    if s < 0:
        flat = Relief()
        cart_wheel(flat, O, .34, .2)
        part = Relief()
        put(part, flat, (-.08, .34, -.4), spin(Y, pi))
    return part


# --- Trimmed fir ---------------------------------------------------------------------------

# Where the wicks are, from the middle of the tree.
CANDLES = [(a, r, y) for a, r, y in ((.2, .47, .62), (1.5, .48, .66), (2.7, .47, .61), (3.9, .48, .65), (5.2, .47, .6),
                                     (.9, .34, .96), (2.3, .34, 1.0), (3.6, .34, .95), (5.0, .34, 1.01), (.3, .21, 1.3), (2.5, .2, 1.33), (4.4, .21, 1.29))]
CANDLE_FOOT = .085


def fir_reach(y):
    """How far the branches reach at a height."""
    t = max(0, min(1, (y-.36)/1.32))
    return .56*(1-t)**.85+.03


def narrow(y):
    """Needles are shorter near the top, which ends in a point."""
    return 1-.6*smooth(1.2, 1.62, y)


def trimmed_fir():
    m = Relief()
    # A tub with a cloth and a rope around it.
    lathe(m, O, [(0, .17, .7), (.012, .185, .9), (.12, .205, 1), (.24, .225, 1.02), (.262, .228, 1.06), (.27, .215, 1.05), (.25, .2, .7), (.235, .003, .6)], OAK, 36, caps=False)
    for y in (.06, .2):
        hoop(m, [(around(i*tau/40, .2+.017*(y > .1), y), .0125, .95+.08*(i % 2)) for i in range(40)], "b08a4c", 7)
    ribbon_bow(m, (0, .15, .222), .13, "c23b36", tails=.8)
    lathe(m, (0, .2, 0), [(0, .05, .7), (.3, .042, .9), (1.2, .014, 1)], BARK, 14)
    # A dark heart, then branches in rings that droop and turn up at their tips.
    first = len(m.points)
    m.profile(O, [(.37, .02, .5), (.38, .2, .55), (.6, .24, .62), (.95, .16, .66), (1.3, .08, .7), (1.62, .02, .75)], "3c5c3e", 24)
    # Needles hang over the heart like thatch, so that nothing bare shows between the branches.
    for row in range(27):
        y = .4+1.2*row/26
        r = .82*fir_reach(y)*(.62+.1*sin(2.1*row))
        n = round(9+115*r)
        for i in range(n):
            a = i*tau/n+row*.61
            long = (.085+.13*r/.4)*(1+.22*sin(4.1*i+row))*narrow(y)
            way = unit(add(around(a+.35*sin(7*i), .95), (0, -.75+.25*sin(5*i+row), 0)))
            root = around(a, r, y+.05)
            grassy(m, root, add(root, mul(way, long)), .035, ("3f6a41", "4a7747", "385f3d")[(i+row) % 3], .15)
    plainly(m, first)
    first = len(m.points)
    k = 0
    for tier in range(13):
        y = .4+1.2*(tier/12)**.92
        reach = fir_reach(y)
        n = max(5, round(5+reach*19))
        for i in range(n):
            a = i*tau/n+tier*.77+.12*sin(3*k)
            r = reach*(.93+.12*sin(2.3*k))
            out, side = around(a), around(a+pi/2)

            def at(t):
                return add(mul(out, r*(.18+.82*t)), (0, y+.05-.19*reach*sin(pi*.62*t)*1.5+.05*reach*t**3, 0))
            for j in range(7):
                t = .28+.72*j/6
                p = at(t)
                long = (.125 if tier < 11 else .1)*(1.1-.5*t)*narrow(y)
                for s in (-1, 1) if j < 6 else (0,):
                    way = unit(add(mul(out, .75 if s else 1), mul(side, s*.85), (0, (-.5, .12, -.22)[j % 3], 0)))
                    grassy(m, p, add(p, mul(way, long)), .028, FIR[(k+j) % 3], .1)
            k += 1
    for j in range(24):
        a, y = j*GOLDEN, 1.5+.13*j/24
        plume(m, (0, y, 0), (.045*sin(a), y+.06-.02*(j % 2), .045*cos(a)), .02, FIR[j % 3], normal=around(a), distant=True)
    plainly(m, first)
    # A string of berries and popped corn winds down the tree.
    first = len(m.points)
    n = 150
    for i in range(n):
        t = i/(n-1)
        y = 1.5-1.03*t
        a = 5.2*tau*t**.86+.3
        p = around(a, fir_reach(y)*1.0+.015, y+.012*cos(5*a)-.03)
        if i % 4 == 3:
            ball(m, p, (.0145, .0145, .0145), HAT_RED, 9)
        else:
            ball(m, add(p, (0, .004*sin(3*i), 0)), (.0125, .011, .0125), "fbf1d8", 8)
    clean(m, first)
    # Wooden stars, hearts and small apples hang from the tips.
    for i in range(15):
        y = .52+.066*i
        a = i*GOLDEN+.7
        r = fir_reach(y)*1.02+.004
        p = around(a, r, y-.045)
        part = Relief()
        f = len(part.points)
        if i % 3 == 0:
            shaped(part, [((.05 if q % 2 == 0 else .024)*sin(q*pi/5), (.05 if q % 2 == 0 else .024)*cos(q*pi/5)) for q in range(10)], -.007, .007, "e8b659", .005)
        elif i % 3 == 1:
            heart = [(.05*(sin(q)**3), .042*(.8125*cos(q)-.3125*cos(2*q)-.125*cos(3*q)-.0625*cos(4*q))) for q in (e*tau/28 for e in range(28))]
            shaped(part, heart, -.007, .007, "f6ead0", .005)
            bloom(part, (0, .002, .008), Z, .02, HAT_RED, sides=10)
        else:
            ball(part, (0, -.005, 0), (.036, .034, .036), ("c8402f", "e3b04b")[i % 2], 16)
            ball(part, (0, .031, 0), (.006, .01, .006), WALNUT, 6)
        clean(part, f)
        rod(part, [(0, .035, 0), (0, .085, -.035)], .0025, LINEN, 5)
        put(m, part, p, spin(Y, a))
    for i in range(6):
        a = i*tau/6+.55
        pinecone(m, around(a, .4, .4), .062, pi, i, 40, 1, True)
    # Candles on small dishes.
    first = len(m.points)
    for a, r, y in CANDLES:
        foot = around(a, r, y-CANDLE_FOOT)
        soft(m, foot, [(-.008, .008, .7), (-.004, .027, .9), (.004, .032, 1.05), (.006, .029, 1.1), (.0, .02, .9), (-.001, .002, .9)], BRASS, 18, caps=False)
        m.profile(foot, [(0, .0115, .92), (.05, .011, 1), (CANDLE_FOOT-.018, .0112, 1.05), (CANDLE_FOOT-.014, .008, 1.08), (CANDLE_FOOT-.016, .001, 1)], "f8edd2", 12)
        rod(m, [add(foot, (0, CANDLE_FOOT-.017, 0)), add(foot, (0, CANDLE_FOOT-.003, 0))], .0018, "5a4a40", 5)
    clean(m, first)
    # A star of straw and wood at the top.
    first = len(m.points)
    star = [((.115 if q % 2 == 0 else .05)*sin(q*pi/5), 1.76+(.115 if q % 2 == 0 else .05)*cos(q*pi/5)) for q in range(10)]
    shaped(m, star, -.013, .013, "f0bd4e", .009, rise=.014)
    clean(m, first)
    for z in (-1, 1):
        bloom(m, (0, 1.76, .02*z), (0, 0, z), .04, "f8ecd0", sides=16)
    grass(m, ((.24, .1), (-.22, .12), (.02, -.26)), .13)
    save(m, "trimmed_fir")


# --- Winter sled ---------------------------------------------------------------------------

def winter_sled():
    m = Relief()
    high, half, long = .27, .21, .5
    for s in (-1, 1):
        x = s*half
        # A runner is one bent board, with an iron shoe.
        path = bend([(x, .035, -long-.06), (x, .03, 0), (x, .032, long-.05), (x, .075, long+.09), (x, .17, long+.19), (x, .29, long+.18), (x, .345, long+.1), (x, .335, long+.05)], 5)
        first = len(m.points)
        rows = [(p, .024, .95+.1*(i % 2 == 0)*0) for i, p in enumerate(path)]
        m.sweep(rows, WALNUT, 10, X, soften=True)
        m.mark("lengthwise", first, .4)
        first = len(m.points)
        m.sweep([(add(p, (0, -.021, .004)), .011, 1) for p in path[:26]], IRON, 7, X)
        clean(m, first)
        for z in (-.34, .02, .36):
            turned(m, (x, .04, z), (x*.96, high-.02, z), .023, OAK, STOUT, z+s, 12)
        beam(m, (x*.98, high-.02, -long+.03), (x*.98, high-.02, long-.02), .035, .04, OAK, s, "lengthwise", face=X)
    for z in (-.34, .02, .36):
        beam(m, (-half-.03, high-.035, z), (half+.03, high-.035, z), .045, .035, WALNUT, z, "board")
    turned(m, (-half-.035, .33, long+.075), (half+.035, .33, long+.075), .02, OAK, [(0, 1.2, .9), (.05, 1.25, 1), (.1, .95, 1), (.9, .95, 1), (.95, 1.25, 1.05), (1, 1.2, 1)], .1, 12, "board")
    for i in range(5):
        x = (i-2)*.098
        long_ = long+.03-.02*abs(i-2)
        beam(m, (x, high+.012, -long_), (x, high+.012, long_-.02), .092, .026, ("c4473a", "f4e6c6", "c4473a", "f4e6c6", "c4473a")[i], i*.7, "lengthwise", face=Y)
    first = len(m.points)
    for x in (-.196, -.098, 0, .098, .196):
        for z in (-.34, .36):
            ball(m, (x, high+.026, z), (.009, .006, .009), IRON, 7)
    clean(m, first)
    bloom(m, (0, high+.027, .3), Y, .06, "f8ecd0", sides=20)
    # A folded blanket at the back, tied down, with a sprig of fir.
    def plaid(face, q):
        u, v = (.5+.5*q[k] for k in ((0, 2) if face == 1 else (0, 1) if face == 2 else (2, 1)))
        a, b = int(u*20.99), int(v*14.99)
        if a % 7 == 3 or b % 7 == 3:
            return tone("f0dfb8")
        return tone("a03c36" if (a//7+b//7) % 2 else "bb4a3e")
    pad(m, (0, high+.075, -.35), (.185, .045, .115), plaid, r=.035, n=(28, 8, 20), seed=3, even=True)
    pad(m, (0, high+.135, -.36), (.165, .028, .1), "f1e4c8", r=.025, seed=5)
    for x in (-.09, .09):
        rod(m, bend([(x, high+.02, -.225), (x, high+.12, -.235), (x, high+.172, -.36), (x, high+.12, -.48), (x, high+.02, -.485)], 4), .0085, ROPE, 7, curve=False)
    for i in range(9):
        a = -.8+1.6*i/8
        p = (0, high+.175, -.36)
        for k in range(5):
            q = add(p, (.028*k*sin(a*1.6), .006*k, .028*k*cos(a*1.6)))
            for s in (-1, 1):
                grassy(m, q, add(q, (.05*sin(a*1.6+.7*s), .015, .05*cos(a*1.6+.7*s))), .014, FIR[(i+k) % 3], .1)
    pinecone(m, (-.035, high+.21, -.35), .05, pi/2, .5, 40, 1, True)
    pinecone(m, (.045, high+.205, -.37), .045, pi/2, 2.2, 40, 1, True)
    berries(m, (.0, high+.2, -.3), Y, .014, HAT_RED, 4)
    # The rope to pull it by, lying over the front.
    rope_ = bend([(-.165, .31, long+.09), (-.165, .33, long+.115), (-.18, .24, long+.24), (-.13, .06, long+.32), (0, .02, long+.36), (.13, .06, long+.32), (.18, .24, long+.24), (.165, .33, long+.115), (.165, .31, long+.09)], 7)
    twist(m, rope_, .0105, ROPE, 26)
    for s in (-1, 1):
        wound(m, (s*.165, .33, long+.075), X, .024, .008, 3)
    save(m, "winter_sled")


if __name__ == "__main__":
    run((season_wreath, season_garland, egg_tree, kite, bunting, lemonade_stand, corn_stook, harvest_cart, trimmed_fir, winter_sled))
