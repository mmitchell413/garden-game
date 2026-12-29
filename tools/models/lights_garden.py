"""Build lights for the garden: a shepherd's lantern, a wooden moon, a sunflower that shines and more.

Run it like the other decorations, which it shares its parts with:
    blender --background --python tools/models/lights_garden.py
Add -- NAME [NAME ...] to build only some. Run finish.py with the same names afterwards.

What glows is a model of its own, NAME_pane, in the coordinates of the main piece. The game draws it in one flat
color, so everything that gives a light its shape, such as ribs, seeds and leading, belongs to the main piece.
"""
import random
import sys
from math import atan2, cos, exp, pi, sin, sqrt, tau
from pathlib import Path

import bpy  # noqa: F401  Has to come before mathutils outside Blender.

sys.path.insert(0, str(Path(__file__).resolve().parent))
from cottage import Relief  # noqa: E402
from decorations import ball, beam as beam_, hoop  # noqa: E402
from decorations_more import bark_round, spin  # noqa: E402
from fairy_garden import BARK, HAZEL, PEBBLES, aim, bind, cord, cushion_moss, grassy, leaf_litter, pebble, petals, skin, tuft, twig  # noqa: E402
from furniture import clean, grained, plainly, run, turned  # noqa: E402
from garden_kit import O, X, Y, Z, add, cross, mul, sub, unit  # noqa: E402
from gathering import sawn, stone  # noqa: E402
from outings import bend, blade, sheet, tone, wander  # noqa: E402
from sculpted import GOLDEN, mix, smooth  # noqa: E402
from structures import ROPE, save  # noqa: E402
from weather_garden import ivy  # noqa: E402

GLOW = "ffd288"
IRON = "55545c"
GRASS = ("7fa84a", "8fb552", "739a42")
STRAW = ("cda756", "c09a4a", "d8b766", "b68e42")


# --- Shared parts --------------------------------------------------------------------------

def beam(m, *args, **kw):
    """A squared timber whose faces look outwards."""
    first = len(m.faces)
    beam_(m, *args, **kw)
    m.faces[first:] = [f[::-1] for f in m.faces[first:]]


def feet(m, stones=(), tufts=(), seed=1):
    """A few stones and single tufts at the foot of a post. Stones are (x, z, size), tufts are (x, z, height)."""
    for i, (x, z, r) in enumerate(stones):
        pebble(m, (x, r*.3, z), (r*1.2, r*.72, r), PEBBLES[(i*3+seed) % 5], seed*3+i, i*1.3, n=13, rows=8, moss=.5*(i % 2))
    rng = random.Random(seed)
    for i, (x, z, h) in enumerate(tufts):
        tuft(m, x, -.004, z, 5+i % 3, h, rng, GRASS, .55, .0085)


def path_at(path, t):
    """A place along a list of points, for a share of its count."""
    k = min(len(path)-1.0001, max(0, t*(len(path)-1)))
    i = int(k)
    return add(mul(path[i], 1-k+i), mul(path[i+1], k-i))


def forged(m, path, r0, r1, n=10, seed=0.0):
    """A hammered iron rod."""
    first = len(m.points)
    last = len(path)-1
    m.sweep([(p, (r0+(r1-r0)*i/last)*(1+.06*sin(2.3*i+seed)), .94+.08*sin(1.7*i+seed)) for i, p in enumerate(path)], IRON, n, Z,
            deform=lambda p, a, i, c: (p, mul(c, 1+.1*wander(3*cos(a), .8*i, 3*sin(a)+seed))))
    clean(m, first)


def star(r, turn=0.0, inner=.5, points=5):
    """The outline of a star with softened points."""
    out = []
    for i in range(points*2):
        a = pi/2+turn+i*pi/points
        q = r if i % 2 == 0 else r*inner
        if i % 2 == 0:
            out += [(q*.97*cos(a-.07), q*.97*sin(a-.07)), (q*.97*cos(a+.07), q*.97*sin(a+.07))]
        else:
            out.append((q*cos(a), q*sin(a)))
    return out


def plate(m, ids_front, middle, color):
    """Close a star-shaped outline with a fan."""
    tip = m.point(middle, tone(color))
    m.faces += [(ids_front[i-1], ids_front[i], tip) for i in range(len(ids_front))]


def frond(m, root, way, long, high, color=("5f8f45", "7aa653"), pairs=13, wide=.2, seed=0.0):
    """A fern frond that arches over, with leaflets in pairs that get smaller to its tip."""
    first = len(m.points)
    way = unit((way[0], 0, way[2]))
    side = cross(way, Y)
    path = [add(root, mul(way, long*(.25*t+.75*t*t)), (0, high*(1.75*t-.95*t*t-.1*t**3)/.8, 0), mul(side, .05*long*sin(3*t+seed))) for t in (i/20 for i in range(21))]
    m.sweep([(p, .0052*(1-.8*i/20)*(long/.3)**.5, .85+.01*i) for i, p in enumerate(path)], "8a7a48", 6, side)
    for i in range(pairs):
        t = .16+.82*i/(pairs-1)
        p = path_at(path, t)
        along = unit(sub(path_at(path, min(1, t+.05)), path_at(path, t-.05)))
        size = long*wide*sin(pi*(.12+.86*t))**.8
        for s in (-1, 1):
            tip = add(p, mul(side, s*size), mul(along, size*.42), (0, -size*.16, 0))
            blade(m, p, tip, size*.2, color[(i+(s > 0)) % 2], curl=.1, veins=0, rows=3, columns=2)
    blade(m, path[-1], add(path[-1], mul(unit(sub(path[-1], path[-3])), long*.06)), long*.01, color[0], veins=0, rows=3, columns=2)
    plainly(m, first)


def heart_leaf(m, root, tip, width, color, up, curl=.09, veins=6):
    """A broad leaf with a rounded heart-shaped base. Its two lobes reach back past "root", where the stalk ends."""
    along = sub(tip, root)
    long = sqrt(sum(k*k for k in along))
    along = unit(along)
    across = unit(cross(along, up))
    out = cross(across, along)
    base = tone(color)

    def place(u, v):
        t, q = u**1.5, 2*v-1
        saw = 1+.05*sin(t*veins*4*pi)*smooth(.12, .3, t)*smooth(1, .85, t) if abs(q) > .9 else 1
        w = width*1.08*sin(pi*t**.62)**.72*(1-.25*t)*q*saw if 0 < t < 1 else 0
        back = .15*long*abs(q)**1.4*(t/.1)*exp(1-t/.1)
        rise = curl*long*(sin(pi*t*.9)-.55*t*t)+.1*abs(w)+.012*long*sin(7*t+3*q)*abs(q)
        return add(root, mul(along, long*t-back), mul(across, w), mul(out, rise))

    def shade(u, v):
        t, q = u**1.5, abs(2*v-1)
        vein = max(0, cos(tau*veins*(t-.24*q)))**7*(1-q*.6)
        return mul(base, .88+.12*t+.2*max(0, 1-q*6)+.13*vein*(q > .1)-.1*q*q+.05*wander(root[0]*9, t*2, q))
    sheet(m, 24, 12, place, shade, False, back=.0035)


def bee(m, at, along, out, k=1.0):
    """A bee carved from two bits of wood, with stripes painted on and wings of thin shavings."""
    first = len(m.points)
    out = unit(out)
    along = unit(sub(along, mul(out, sum(a*b for a, b in zip(along, out)))))
    side = cross(along, out)
    rows = [(-.036, .002), (-.032, .0085), (-.024, .0145), (-.015, .0178), (-.005, .0186), (.004, .0165), (.009, .0145), (.014, .016), (.022, .0172), (.029, .0135), (.033, .010)]
    shades = ("4a3428", "4a3428", "efc75a", "4a3428", "efc75a", "4a3428", "8a6238", "e2b45a", "e8c06a", "d3a44c", "4a3428")
    m.profile(add(at, mul(out, .013*k)), [(h*k, r*k, 1) for h, r in rows], "ffffff", 14, along, ref=out, deform=lambda p, a, i, c: (p, tone(shades[i], .9+.16*max(0, cos(a)))))
    head = add(at, mul(along, .040*k), mul(out, .0135*k))
    ball(m, head, (.0115*k,)*3, "4f3a2e", 12)
    for s in (-1, 1):
        m.sweep([(add(head, mul(along, .006*k), mul(side, s*.004*k), mul(out, .006*k)), .0013*k, 1), (add(head, mul(along, .016*k), mul(side, s*.008*k), mul(out, .016*k)), .0012*k, 1), (add(head, mul(along, .024*k), mul(side, s*.012*k), mul(out, .013*k)), .0018*k, 1)], "4f3a2e", 5, out)
        root = add(at, mul(along, .014*k), mul(side, s*.006*k), mul(out, .027*k))
        for q, (back, wide, lift) in enumerate(((-.024, .042, .017), (-.034, .024, .012))):
            blade(m, root, add(root, mul(along, back*k), mul(side, s*wide*k), mul(out, lift*k)), (.0115-.003*q)*k, "eadfc6", up=out, curl=.05, fold=.05, veins=3, rows=6, columns=4)
        for q in (-.004, .008, .02):
            m.sweep([(add(at, mul(along, q*k), mul(side, s*.012*k), mul(out, .008*k)), .0015*k, 1), (add(at, mul(along, (q-.003)*k), mul(side, s*.022*k), mul(out, -.001*k)), .0013*k, 1)], "4a3428", 5, along)
    plainly(m, first)


# --- 1. Shepherd's lantern -----------------------------------------------------------------

CROOK = (-.012, 1.598)
HOOK = (.05, 1.472, 0)


def shepherd_lantern():
    m = Relief()
    x0, r = -.15, .138
    stem = [(x0-.012, -.06, 0), (x0-.004, .2, .003), (x0-.002, .5, -.003), (x0+.002, .8, .002), (x0, 1.1, 0), (x0, 1.4, 0)]
    arc = [(CROOK[0]+r*cos(a), CROOK[1]+r*sin(a), 0) for a in (pi-(pi+.25)*i/10 for i in range(11))]
    end = [(HOOK[0]+.052, 1.508, 0), (HOOK[0]+.028, 1.480, 0), HOOK, (HOOK[0]-.028, 1.484, 0), (HOOK[0]-.037, 1.512, 0), (HOOK[0]-.024, 1.532, 0)]
    path = bend(stem+arc+end, 4)
    forged(m, path, .0165, .0095, 12)
    first = len(m.points)
    ball(m, end[-1], (.013, .013, .011), IRON, 12)
    # Halfway up, the smith twisted the rod while it was hot.
    m.sweep([((x0, 1.0+.0105*i, 0), .0165*(1+.32*sin(pi*i/20)**.5), .95+.06*(i % 2)) for i in range(21)], IRON, 20, X,
            deform=lambda p, a, i, c: (add((x0, p[1], 0), mul(sub(p, (x0, p[1], 0)), min(1.18, .92/max(abs(cos(a+.33*i)), abs(sin(a+.33*i)))))), mul(c, .84+.3*max(abs(cos(a+.33*i)), abs(sin(a+.33*i)))**6)))
    for y in (.99, 1.222):
        m.profile((x0, y, 0), [(-.013, .018, .8), (-.009, .0265, 1), (0, .028, 1.05), (.009, .0265, 1), (.013, .018, .8)], IRON, 16)
    clean(m, first)
    # A scroll and a leaf were forged onto the outside of the bend.
    turns = [(x0-.006, 1.30, 0), (x0-.02, 1.35, 0)]
    c = (x0-.062, 1.40)
    turns += [(c[0]+q*cos(a), c[1]+q*sin(a), 0) for q, a in ((.052*(1-.8*i/20), .35+1.55*tau*i/20) for i in range(21))]
    forged(m, bend([(x0, 1.262, 0)]+turns, 2), .0095, .0055, 9, 2)
    first = len(m.points)
    ball(m, turns[-1], (.0125, .0125, .010), IRON, 12)
    blade(m, (x0-.004, 1.262, 0), (x0-.098, 1.292, .012), .027, "6b6a70", up=Z, curl=.12, veins=4, rows=12, columns=6)
    clean(m, first)
    # Ivy found it long ago.
    vine = [(x0-.004+(.0225-.003*t)*cos(a), 1.0*t-.02, (.0225-.003*t)*sin(a)) for t, a in ((i/70, 4.6*tau*i/70+.6) for i in range(66))]
    first = len(m.points)
    m.sweep([(p, .0048*(1-.6*i/66), .9+.1*(i % 3 == 0)) for i, p in enumerate(vine)], "7a6442", 6, Y)
    plainly(m, first)
    for i in range(30):
        t = (i+.6)/30
        p = path_at(vine, t)
        a = atan2(p[2], p[0]-x0)
        out = (cos(a+.7*(-1)**i), .1, sin(a+.7*(-1)**i))
        ivy(m, p, out, (.043-.02*t)*(1+.2*sin(3.1*i)), i)
    # It trails over the stones at the foot.
    feet(m, ((x0+.075, .06, .056), (x0-.055, .09, .044), (x0+.03, -.085, .05), (x0+.15, -.02, .028), (x0-.07, -.05, .03)), ((x0+.16, .1, .12), (x0-.075, .15, .1), (x0+.09, -.16, .13), (x0-.07, -.13, .09)), 3)
    save(m, "shepherd_lantern")
    lantern_hung()


def lantern_hung():
    """Everything below the hook. The origin is where its ring rests on the iron."""
    m, glow = Relief(), Relief()
    first = len(m.points)
    hoop(m, [((0, -.0125+.0265*cos(a), .0265*sin(a)), .0042, 1) for a in (k*tau/24 for k in range(24))], IRON, 8, X)
    hoop(m, [((.011*cos(a), -.045+.0135*sin(a), 0), .0036, 1) for a in (k*tau/18 for k in range(18))], IRON, 7, Z)
    m.profile((0, -.075, 0), [(-.016, .03, .75), (-.004, .027, .95), (.006, .016, 1), (.014, .0085, 1.05), (.02, .007, 1)], IRON, 16)
    clean(m, first)
    apex, eave, wide = -.072, -.172, .148
    # Boards below the shingles, so that it is a roof from inside as well.
    corners = [(wide*.95*x, eave-.002, wide*.95*z) for x, z in ((-1, 1), (1, 1), (1, -1), (-1, -1))]
    first = len(m.points)
    for i in range(4):
        a, b = corners[i], corners[(i+1) % 4]
        way = unit((a[0]+b[0], 0, a[2]+b[2]))
        skin(m, 4, 6, lambda u, v: add(mul(add(mul(a, 1-v), mul(b, v)), 1-u), (0, (apex-.008)*u, 0), (0, -.007, 0)), lambda u, v: tone("8a5f3c", .7), (0, -1, 0), False)
        m.tiles([a, b], [(0, apex, 0), (0, apex, 0)], 5, 5, ("7a5a44", "8a6850", "6b4d3a", "94735a", "7f5f48"), .0052)
        m.sweep([(add(mul(a, 1-t), mul((0, apex+.004, 0), t), (0, .006, 0)), .0078*(1.05-.3*t), .95+.08*sin(9*t)) for t in (k/6 for k in range(7))], "8b6546", 8, way)
    m.mark("shingle", first)
    high, low = -.176, -.392
    half = lambda y: .076+(.104-.076)*(y-low)/(high-low)
    wood = ("a5713f", "b07b46", "9b6838")
    for i, (sx, sz) in enumerate(((-1, 1), (1, 1), (1, -1), (-1, -1))):
        beam(m, (sx*half(low), low-.004, sz*half(low)), (sx*half(high), high+.008, sz*half(high)), .021, .021, wood[i % 3], .2*i, face=Z)
    for i in range(4):
        turn = spin(Y, i*pi/2)
        for y, thick, out in ((high-.007, .02, .002), (low+.009, .02, .002)):
            q = half(y)
            beam(m, turn((-q, y, q+out)), turn((q, y, q+out)), .018, thick, wood[(i+1) % 3], .3+.2*i, "board" if i % 2 == 0 else "lengthwise", face=turn(Z))
        # A little tree of bent twigs holds each pane.
        first = len(m.points)
        z = lambda y: half(y)+.0035
        trunk = [turn((.002*sin(5*k), y, z(y))) for k, y in ((k, low+.018+(high-low-.034)*k/7) for k in range(8))]
        m.sweep([(p, .0048*(1-.35*k/7), .95+.1*(k % 2)) for k, p in enumerate(trunk)], "8b6546", 7, turn(X))
        for s, y0, reach, y1 in ((-1, .035, .9, .135), (1, .05, .9, .15), (-1, .095, .82, .178), (1, .108, .8, .182)):
            line = bend([(0, low+y0, 0), (s*.45*reach*half(low+y0+.03), low+y0+.5*(y1-y0)-.006, 0), (s*reach*half(low+y1), low+y1, 0)], 4)
            m.sweep([(turn((x, y, z(y))), .0036*(1-.3*k/8), 1) for k, (x, y, _) in enumerate(line)], "96704c", 6, turn(Z))
        plainly(m, first)
        skin(glow, 6, 6, lambda u, v: turn(((2*v-1)*half(low+(high-low)*u)*.93, low+(high-low)*u, half(low+(high-low)*u)-.004)), lambda u, v: tone(GLOW), turn(Z), False)
    # Its floor, with a turned drop below.
    first = len(m.points)
    m.plane((0, low-.006, 0), X, (0, 0, -1))
    m.block(0, 0, .2, .2, -.018, .004, "a5713f", .02, closed=True)
    m.plane()
    grained(m, first, "board", .4)
    first = len(m.points)
    m.profile((0, low-.022, 0), [(-.034, .0005, .8), (-.032, .006, .9), (-.024, .0098, 1), (-.016, .0068, .95), (-.012, .0125, 1), (-.004, .021, 1), (.004, .023, .8)], "8a5a34", 18)
    grained(m, first, "upright", .7)
    save(m, "shepherd_lantern_hung")
    save(glow, "shepherd_lantern_pane")


# --- 2. Crescent lamp ----------------------------------------------------------------------

MOON = (0, 1.176, 0)
TILT = .42


def crescent_lamp():
    m, glow = Relief(), Relief()
    big, small, off = .3, .232, .102
    a0 = 0.0
    cosine = (big*big+off*off-small*small)/(2*big*off)
    a0 = atan2(sqrt(1-cosine*cosine), cosine)
    b0 = atan2(big*sin(a0), big*cos(a0)-off)
    c, s = cos(TILT), sin(TILT)

    def turned_to(x, y, z=0.0):
        return MOON[0]+c*x-s*y, MOON[1]+s*x+c*y, z

    def rim(u):
        """The two edges for a share of the way from the lower tip to the upper one."""
        a, b = -a0-(tau-2*a0)*u, -b0-(tau-2*b0)*u
        return (big*cos(a), big*sin(a)), (off+small*cos(b), small*sin(b))

    def spot(u, q, z):
        (x0, y0), (x1, y1) = rim(u)
        return turned_to(x0+(x1-x0)*q, y0+(y1-y0)*q, z)

    def wide(u):
        (x0, y0), (x1, y1) = rim(u)
        return sqrt((x1-x0)**2+(y1-y0)**2)

    def thick(u):
        return .012+.043*min(1, wide(u)/.13)**.6

    def shares(u):
        """Where the wood ends and the paper begins, and where the thin inner rim begins."""
        w = max(wide(u), .012)
        lip = min(.014/w, .2)
        return 1-lip-min(.056/w, .42), 1-lip

    rows = 76
    rings = []
    for i in range(rows+1):
        u = .004+.992*i/rows
        t = thick(u)
        p, q = shares(u)
        # The groove for the paper runs out before the tips.
        deep = .5+.42*(1-smooth(.044, .052, u)*(1-smooth(.948, .956, u)))
        half = [(0, 0, .72), (.02, .42*t, .85), (.09, .74*t, .95), (.25*p+.05, .93*t, 1), (.6*p, 1.0*t, 1.02), (p-.03, .98*t, 1.05), (p, .86*t, 1.04), (p+.004, deep*t, deep), (q-.004, deep*t, deep), (q, .84*t, 1.0), (q+.45*(1-q), .9*t, 1.08), (1, .55*t, .95)]
        loop = half+[(a, -b, d*.96) for a, b, d in half[:0:-1]]
        ring = []
        for k, (a, b, d) in enumerate(loop):
            # Shallow gouge marks follow the curve of the moon.
            gouge = .0016*sin(30*a+2.2*sin(9*u)) if .1 < a < p-.05 else 0
            ring.append(m.point(spot(u, a, b+(gouge if b > 0 else -gouge)), tone(mix(tone("c4965a", .75), tone("a3743f", .75), .5+.5*wander(4*u, 5*a, 1)), d*(1+.04*sin(30*a+2.2*sin(9*u))))))
        rings.append(ring)
    first_face = len(m.faces)
    for a, b in zip(rings, rings[1:]):
        m.strip(a, b)
    m.cap(rings[0][::-1])
    m.cap(rings[-1])
    # Turn them all if they face in.
    f = m.faces[first_face+4*(len(rings[0]))*2]
    x, y, z = (m.points[k] for k in f)
    heart = mul(add(spot(4.5/rows, .5, 0)), 1)
    if sum(i*j for i, j in zip(cross(sub(y, x), sub(z, x)), sub(mul(add(x, y, z), 1/3), heart))) < 0:
        m.faces[first_face:] = [g[::-1] for g in m.faces[first_face:]]
    m.mark("upright", 0, .35)
    for side in (1, -1):
        def paper(u, v):
            u = .05+.9*u
            p, q = shares(u)
            return spot(u, p+(q-p)*v, side*thick(u)*(.6+.16*sin(pi*v)))
        skin(glow, 60, 4, paper, lambda u, v: tone(GLOW), mul(Z, side), False)
        # Ribs keep the paper round.
        first = len(m.points)
        for i in range(17):
            u = .075+.85*i/16
            p, q = shares(u)
            m.sweep([(spot(u+.004*sin(3*i), p-.02+(q-p+.05)*k/6, side*thick(u)*(.84+.08*sin(pi*k/6))), .0042, .95+.08*sin(pi*k/6)) for k in range(7)], "a8763f", 7, Z)
        # Stars were cut right through the wood, and have paper behind them too.
        for i, (u, q, r) in enumerate(((.5, .31, .034), (.36, .3, .024), (.635, .33, .027), (.18, .28, .014), (.755, .33, .018), (.435, .66, .011), (.57, .64, .012))):
            p = shares(u)[0]
            at = spot(u, q if q < .5 else p*.82, side*(thick(u)+.0025))
            shape = star(r, .5*i, .5)
            ids = [glow.point(add(at, (x*side, y, 0)), tone(GLOW)) for x, y in shape]
            tip = glow.point(at, tone(GLOW))
            glow.faces += [((ids[k-1], ids[k], tip) if side > 0 else (ids[k-1], ids[k], tip)) for k in range(len(ids))]
            outer = star(r*1.14, .5*i, .52)
            hoop(m, [(add(at, (x*side, y, side*.0008)), .0034 if r > .015 else .0024, .82+.2*(y > 0)) for x, y in outer], "9a6a38", 6, Z)
        plainly(m, first)
    # One star hangs in the hollow.
    u = .915
    top = spot(u, 1.0, 0)
    at = (MOON[0]+.075, MOON[1]+.028, 0)
    top = min((spot(k/200, 1.0, 0) for k in range(110, 198)), key=lambda p: abs(p[0]-at[0])-(p[1] > at[1])*1.0)
    cord(m, [top, add(mul(add(top, at), .5), (.001, 0, .0008)), add(at, (0, .063, 0))], .0021, "8a7350")
    first = len(m.points)
    for k in range(2):
        hoop(m, [(add(top, (.006*cos(a), -.003-.006*k, .02*sin(a))), .0024, 1) for a in (j*tau/14 for j in range(14))], "8a7350", 5, Y)
    outer, inner = star(.062, 0, .54), star(.041, 0, .54)
    rings = []
    for shape, z, d in ((inner, -.009, .85), (outer, -.0085, .85), ([(x*1.06, y*1.06) for x, y in outer], 0, .95), (outer, .0085, 1.05), (inner, .009, 1.0), (inner, 0, .6)):
        rings.append([m.point(add(at, (x, y, z)), tone("c08d4e", d)) for x, y in shape])
    for a, b in zip(rings, rings[1:]+rings[:1]):
        m.strip(a, b)
    hoop(m, [(add(at, (.0055*cos(a), .066+.0055*sin(a), 0)), .002, 1) for a in (j*tau/12 for j in range(12))], "8a7350", 5, Z)
    plainly(m, first)
    for side in (1, -1):
        ids = [glow.point(add(at, (x*side, y, side*.003)), tone(GLOW)) for x, y in star(.0425, 0, .54)]
        plate(glow, ids, add(at, (0, 0, side*.008)), GLOW)
    # A turned post with four carved feet, and a cup in which the moon lies.
    turned(m, (0, -.03, 0), (0, .893, 0), .056, "8c6040", [(0, .86, .7), (.05, .9, .9), (.2, .84, 1), (.23, 1.06, 1.05), (.26, 1.08, 1.05), (.29, .7, .92), (.33, .62, 1), (.5, .74, 1.02), (.68, .6, 1), (.71, .86, 1.05), (.74, .88, 1.05), (.77, .56, .95), (.86, .6, 1), (.92, .95, 1.03), (.97, 1.2, 1.05), (1, 1.16, .9)], .4, 24)
    first = len(m.points)
    for i in range(4):
        a = i*pi/2+pi/4
        way = (cos(a), 0, sin(a))
        line = bend([(.03*cos(a), .19, .03*sin(a)), (.07*cos(a), .165, .07*sin(a)), (.12*cos(a), .075, .12*sin(a)), (.19*cos(a), .022, .19*sin(a)), (.245*cos(a), .012, .245*sin(a))], 4)
        m.sweep([(p, .03-.007*k/16+.006*smooth(12, 16, k), .8+.02*k) for k, p in enumerate(line)], "7d5433", 14, cross(way, Y), deform=lambda p, b, k, t: ((p[0], max(-.03, p[1]), p[2]), t))
    grained(m, first, "upright", .8)
    # The moon is let into its cup, with a wedge on both sides.
    first = len(m.points)
    for side in (-1, 1):
        beam(m, (-.012, .84, side*.056), (.0, .93, side*.053), .05, .018, "8a5a2e", .3+side*.2, face=Z)
        for y in (.866, .908):
            m.profile((-.008, y, side*.061), [(0, .0075, .8), (.004, .0068, 1), (.006, .0004, 1.05)], "b98a50", 10, (0, 0, side))
    save(m, "crescent_lamp")
    save(glow, "crescent_lamp_pane")


# --- 3. Sunflower lamp ---------------------------------------------------------------------

FACE = (0, 1.232, .085)
LOOK = unit((.05, -.4, 1))


def sunflower_lamp():
    m, glow = Relief(), Relief()
    neck = add(FACE, mul(LOOK, -.05))
    path = bend([(.015, -.05, -.10), (.0, .3, -.115), (-.018, .65, -.105), (-.004, .98, -.125), (.004, 1.22, -.142), (.002, 1.36, -.115), (0, 1.385, -.055), (0, 1.335, -.002), neck], 6)
    first = len(m.points)
    last = len(path)-1
    m.sweep([(p, .0265-.0085*smooth(0, .75, i/last)+.012*smooth(.9, 1, i/last), .86+.16*i/last) for i, p in enumerate(path)], "7c9a4c", 18, X,
            deform=lambda p, a, i, c: (p, mul(c, 1+.09*sin(6*a+.3*i)+.02*wander(2*cos(a), .15*i, 2*sin(a)))))
    plainly(m, first)
    side, over = aim(LOOK)

    def on(q, a, h=0.0):
        return add(FACE, mul(side, q*cos(a)), mul(over, q*sin(a)), mul(LOOK, h))
    # The lamp: a low dome behind its seeds.
    dome = lambda q: .021*(1-(q/.108)**2)
    skin(glow, 9, 48, lambda u, v: on(.106*u, tau*v, dome(.106*u)), lambda u, v: tone(GLOW), LOOK)
    first = len(m.points)
    count = 190
    for i in range(count):
        q = .1035*sqrt((i+.5)/count)
        a = i*GOLDEN
        size = .0066+.0022*(q/.1)
        at = on(q, a, dome(q)-.001)
        out = add(mul(side, cos(a)), mul(over, sin(a)))
        around = add(mul(side, -sin(a)), mul(over, cos(a)))
        color = ("5b3a26", "6b4730", "4c3022")[i % 3]
        ring = [m.point(add(at, mul(out, size*1.25*x), mul(around, size*.62*y)), tone(color, .85)) for x, y in ((-1, 0), (-.3, -1), (.6, -.8), (1, 0), (.6, .8), (-.3, 1))]
        tip = m.point(add(at, mul(out, size*.15), mul(LOOK, size*.95)), tone(color, 1.25))
        m.faces += [(ring[k-1], ring[k], tip) for k in range(6)]
    # Small brown florets where the seeds end.
    for i in range(54):
        a = i*tau/54
        q = .106+.004*(i % 2)
        m.sweep([(on(q-.004, a, -.004), .0052, .8), (on(q, a, .011), .0055, 1), (on(q+.004, a+.02, .019+.004*(i % 2)), .0022, 1.1)], ("8a5a2c", "a06c34", "74481f")[i % 3], 6, side)
    plainly(m, first)
    # Two rows of petals, none quite like the next.
    first = len(m.points)
    for row, (n, reach, lift, color) in enumerate(((19, .236, -.004, ("f2da42", "f6e04e", "edd038")), (17, .205, .006, ("fae558", "f4dc46", "fbe864")))):
        for i in range(n):
            a = (i+.5*row)*tau/n+.05*sin(3.7*i+row)
            long = reach*(1+.055*sin(5.3*i+2*row))
            root = on(.098, a, lift-.004)
            tip = on(long, a+.05*sin(2.3*i), lift+.016+.02*sin(4.1*i+row))
            blade(m, root, tip, .0225+.002*sin(3*i), color[i % 3], up=LOOK, curl=.09, fold=.3, veins=4, rows=9, columns=6)
    plainly(m, first)
    # The green back of the flower.
    first = len(m.points)
    m.profile(FACE, [(-.062, .018, .8), (-.054, .038, .9), (-.036, .075, 1), (-.018, .104, 1), (-.006, .114, .9), (-.002, .105, .7)], "7f9c4c", 40, LOOK, ref=side, deform=lambda p, a, i, c: (p, mul(c, 1+.07*sin(17*a))))
    for i in range(15):
        a = i*tau/15+.1
        root = on(.088, a, -.028)
        blade(m, root, on(.158+.012*sin(5*i), a+.1*sin(3*i), -.022-.018*(i % 2)), .021, ("6f9145", "7fa04e")[i % 2], up=mul(LOOK, -1), curl=.16, veins=3, rows=7, columns=4)
    plainly(m, first)
    # Two big leaves on stalks of their own, and a small one.
    for i, (y, way, long, wide) in enumerate(((.52, (-.92, .28, .28), .235, .113), (.74, (.95, .22, .22), .22, .1), (.98, (-.6, .35, -.6), .15, .056))):
        p = min(path, key=lambda q: abs(q[1]-y)+(q[2] > -.09)*9)
        way = unit(way)
        end = add(p, mul(way, .085), (0, .012, 0))
        first = len(m.points)
        m.sweep([(p, .0085, .9), (add(p, mul(way, .04), (0, .014, 0)), .0062, 1), (end, .005, 1.05)], "86a552", 9, Z)
        heart_leaf(m, end, add(end, mul(unit((way[0], -.16, way[2])), long*.86)), wide, ("6d9744", "7ba44c", "86ad55")[i], (0, .8, .6), .055)
        plainly(m, first)
    feet(m, ((.085, -.05, .05), (-.07, -.05, .056), (.005, -.19, .046), (.03, .005, .036)), ((.14, .04, .13), (-.14, .03, .1), (-.09, -.18, .12), (.12, -.17, .1)), 5)
    save(m, "sunflower_lamp")
    save(glow, "sunflower_lamp_pane")


# --- 4. Glowcaps ---------------------------------------------------------------------------

BELL = ((0, .0), (.035, .16), (.1, .3), (.2, .43), (.36, .55), (.55, .655), (.74, .77), (.89, .9), (1, 1.02))


def glowcaps():
    m, glow = Relief(), Relief()
    # x, z, height of the rim, radius of the cap, lean, how many ribs
    family = ((-.03, -.085, .405, .118, (.1, .06), 18), (.165, .015, .295, .094, (.3, .12), 16), (-.2, .035, .255, .086, (-.3, .16), 15), (.055, .155, .16, .066, (.12, .34), 13), (-.115, .185, .105, .048, (-.2, .3), 11))
    for i, (x, z, high, r, lean, ribs) in enumerate(family):
        axis = unit((lean[0], 1, lean[1]))
        rim = (x+lean[0]*high*.42, high, z+lean[1]*high*.42)
        tall = r*1.22
        side, over = aim(axis, Z)

        def cap(t, a, shift=0.0, drop=0.0):
            """A place on the bell, 0 at its top and 1 at its rim."""
            k = t*(len(BELL)-1)
            j = min(len(BELL)-2, int(k))
            f = k-j
            (h0, q0), (h1, q1) = BELL[j], BELL[j+1]
            f = f if j else f**.75
            h, q = h0+(h1-h0)*f, q0+(q1-q0)*f
            wave = 1+.035*sin(3*a+i)*t*t
            return add(rim, mul(axis, tall*(1-h)-drop+.03*r*cos(ribs*a)*smooth(.8, 1, t)), mul(side, (r*q*wave+shift)*cos(a)), mul(over, (r*q*wave+shift)*sin(a)))
        first = len(m.points)
        # Its crown is solid, in a darker brown.
        skin(m, 7, 34, lambda u, v: cap(.37*u+.0001, tau*v, .0035*smooth(0, .3, u)*(1-smooth(.85, 1, u))), lambda u, v: mul(mix(tone("8a5f4c"), tone("b48a70"), smooth(.3, 1, u)), 1+.06*sin(ribs*tau*v)*u), axis)
        for k in range(ribs):
            a = (k+.5)*tau/ribs+.05*sin(5*k)
            # The ribs fork a little and get thinner towards the rim.
            m.sweep([(cap(t, a+.012*sin(9*t+k), .0008), r*(.047-.022*t), .86+.22*t) for t in (.33+.665*j/8 for j in range(9))], "a97f66", 5, axis)
        hoop(m, [(cap(.995, a, .0004), r*.026, .98+.08*cos(ribs*a)) for a in (j*tau/(ribs*3) for j in range(ribs*3))], "c9a68c", 6, axis)
        # Below are its gills, around the stem.
        skin(m, 3, ribs*3, lambda u, v: cap(1-.62*u, tau*v, -(.05+.05*(1-abs(sin(ribs*pi*v))))*r-.02*r*u), lambda u, v: tone("8c6a58", (.62+.4*(1-abs(sin(ribs*pi*v))))*(1-.35*u)), mul(axis, -1))
        plainly(m, first)
        skin(glow, 9, 34, lambda u, v: cap(.34+.655*u, tau*v, -.0022), lambda u, v: tone(GLOW), axis)
        foot = (x, .012, z)
        top = add(rim, mul(axis, tall*.52))
        path = bend([add(foot, (0, -.03, 0)), add(foot, (-.02*lean[0], high*.3, .015*sin(i))), add(mul(foot, .35), mul(rim, .65), (.012*sin(2*i), 0, -.01)), add(rim, mul(axis, -.02)), top], 5)
        first = len(m.points)
        last = len(path)-1
        m.sweep([(p, r*(.105-.035*k/last)*(1+.5*smooth(.22, 0, k/last)), 1) for k, p in enumerate(path)], "d9c3a8", 14, X,
                deform=lambda p, a, k, c: (p, mul(mix(tone("7d5644"), tone("e2cfb6"), smooth(.05, .75, k/last)), .97+.06*sin(5*a+k))))
        plainly(m, first)
        # Down at the foot of each.
        for k in range(7):
            a = k*GOLDEN+i
            grassy(m, add(foot, (.012*cos(a), 0, .012*sin(a))), add(foot, (.034*cos(a), .03+.012*(k % 3), .034*sin(a))), .0035, ("a8b85a", "8fa348")[k % 2])
    for i, (x, z, r) in enumerate(((-.03, -.095, .1), (.175, .0, .085), (-.215, .03, .078), (.05, .155, .064), (-.12, .19, .055), (.09, -.13, .06))):
        cushion_moss(m, (x, -.012, z), (r, .05+.12*r, r*.86), i, 60, .017, .009, ("5d7a30", "a2b552"))
    # A curl of bark that the moss is growing over, twigs and last year's leaves.
    first = len(m.points)

    def bark(u, v):
        a = pi*(-.12+1.18*v)
        q = .062+.006*sin(7*v+3*u)+.004*wander(9*u, 6*v, 1)
        x = -.31+.62*u
        return x, -.02+q*1.05*sin(a)+.012*sin(4*u), -.185-q*cos(a)*1.1+.055*sin(2.2*u+.4)
    skin(m, 30, 18, bark, lambda u, v: mul(tone("8a6a50"), .85+.25*wander(5*u, 14*v, 2)), (0, 1, 0), False)
    m.mark("log_bark", first)
    here = len(m.points)
    skin(m, 30, 18, lambda u, v: add(bark(u, v), mul(unit((0, sin(pi*(-.12+1.18*v)), -cos(pi*(-.12+1.18*v)))), -.013)), lambda u, v: tone("b98c62", .8), (0, -1, 0), False)
    for u in (0, 1):
        skin(m, 18, 1, lambda v, w: add(bark(u, v), mul((0, sin(pi*(-.12+1.18*v)), -cos(pi*(-.12+1.18*v))), -.013*w)), lambda v, w: tone("cfa274"), (1 if u else -1, 0, 0), False)
    for v in (0, 1):
        skin(m, 30, 1, lambda u, w: add(bark(u, v), mul((0, sin(pi*(-.12+1.18*v)), -cos(pi*(-.12+1.18*v))), -.013*w)), lambda u, w: tone("b98c62"), (0, -1, 0), False)
    grained(m, here, "board", .3)
    leaf_litter(m, (.27, .012, .1), .6, .1, "b0713c", 1)
    leaf_litter(m, (-.06, .014, .245), 2.5, .085, "c08a46", 2)
    twig(m, [(.1, .012, .22), (.17, .016, .19), (.25, .012, .2)], .008, .006, HAZEL, 1.0)
    feet(m, ((.31, -.02, .03), (-.29, .115, .036), (.215, .11, .022)), ((-.31, -.04, .1), (.3, -.1, .12), (.16, .25, .08), (.02, -.285, .1)), 2)
    save(m, "glowcaps")
    save(glow, "glowcaps_pane")


# --- 5. Skep lamp --------------------------------------------------------------------------

def skep_lamp():
    m, glow = Relief(), Relief()
    seat, wide, high = .44, .232, .475
    # The stand: a slice of a log on three legs that were branches.
    for i in range(3):
        a = i*tau/3+pi/2
        foot, top = (.235*cos(a), -.03, .235*sin(a)), (.13*cos(a), .40, .13*sin(a))
        twig(m, [foot, add(mul(foot, .55), mul(top, .45), (.012*sin(3*i), 0, .012*cos(2*i))), top], .031, .027, ("8b6546", BARK, "94714e")[i], .8*i, steps=6, n=14, knots=.12)
    ring = [(.158*cos(a), .165, .158*sin(a)) for a in (i*tau/3+pi/2 for i in range(3))]
    for i in range(3):
        a, b = ring[i], ring[(i+1) % 3]
        twig(m, [add(mul(a, 1.12), mul(b, -.12)), add(mul(a, .5), mul(b, .5), (0, .006, 0)), add(mul(b, 1.12), mul(a, -.12))], .0125, .011, HAZEL, i, steps=4, n=9)
        bind(m, add(a, (0, .0, 0)), (0, 1, .2), .03, 2.6, .0052, ROPE, seed=i)
    edge = lambda a: 1+.03*sin(3*a+1)+.018*sin(7*a)
    first = len(m.points)
    m.profile(O, [(.392, .2, .6), (.396, .238, .75), (.405, .25, .9), (.43, .252, 1), (.4395, .246, .95)], "86603f", 44, deform=lambda p, a, i, c: ((p[0]*edge(a), p[1], p[2]*edge(a)), mul(c, 1+.09*sin(13*a+i))))
    m.mark("log_bark", first)
    sawn(m, (0, .4365, 0), .248, .7, Y, "d9ab6e", edge)
    # Coils of straw, wound from the bottom to the top. Some have come loose, and light falls out.
    outline = [(wide*(1-(i/300)**2.5)**.52, seat+.018+high*(i/300)*(1-.04*i/300)) for i in range(301)]
    gone = [0]
    for a, b in zip(outline, outline[1:]):
        gone.append(gone[-1]+sqrt((a[0]-b[0])**2+(a[1]-b[1])**2))
    loose = {4: .026, 5: .017, 8: .025, 10: .016}
    at, k, coils = .006, 0, []
    while at < gone[-1]-.03:
        coils.append(next(p for p, g in zip(outline, gone) if g >= at))
        k += 1
        at += .0425+loose.get(k, 0)
    door_w, door_h = .066, seat+.142
    mouth = lambda y: door_w*sqrt(max(0, 1-max(0, (y-seat-.07)/(door_h-seat-.07))**2)) if y < door_h else 0
    for k, (r, y) in enumerate(coils):
        first = len(m.points)
        gap = mouth(y)
        n = max(26, round(r*230))
        begin = atan2(gap+.008, r) if gap else 0
        path = []
        for j in range(n+(1 if gap else 0)):
            a = pi/2+begin+(tau-2*begin)*j/n
            sway = .0045*sin(2*a+k)*(k in loose or k-1 in loose)
            path.append(((r+.0025*sin(5*a+2*k))*cos(a), y+sway, (r+.0025*sin(5*a+2*k))*sin(a)))
        tube = .0232 if r > .09 else .021
        straws = lambda p, b, i, c: (p, mul(c, 1+.13*sin(5*b+.55*i)+.05*sin(3*b-.9*i)))
        if gap:
            m.sweep([(p, tube*(.93+.07*(0 < i < n)), .98) for i, p in enumerate(path)], STRAW[k % 4], 11, Y, deform=straws)
        else:
            # Closed without a seam, with its straws laid at a slant.
            rings = []
            for i, p in enumerate(path):
                out = unit((p[0], 0, p[2]))
                rings.append([m.point(add(p, mul(out, tube*cos(b)), (0, tube*sin(b), 0)), mul(tone(STRAW[k % 4]), .98*(1+.13*sin(4*b+tau*round(.55*n/tau)*i/n))*(.86+.14*cos(b)))) for b in (q*tau/9 for q in range(9))])
            begin_face = len(m.faces)
            for i in range(n):
                m.strip(rings[i-1], rings[i])
            f = m.faces[begin_face]
            u, v, w = (m.points[q] for q in f)
            if sum(g*h for g, h in zip(cross(sub(v, u), sub(w, u)), sub(mul(add(u, v, w), 1/3), mul(add(path[-1], path[0]), .5)))) < 0:
                m.faces[begin_face:] = [g[::-1] for g in m.faces[begin_face:]]
        # Bramble bark holds the coils together.
        if r > .05:
            stitches = round(r*92)
            for j in range(stitches):
                a = pi/2+(j+.5*(k % 2)+.12*sin(3*j+k))*tau/stitches
                if gap and abs(sin((a-pi/2)/2)) < (gap+.022)/r/2 and sin(a) > 0:
                    continue
                way, slant = (cos(a), 0, sin(a)), (-sin(a)*.009, 0, cos(a)*.009)
                sway = .0045*sin(2*a+k)*(k in loose or k-1 in loose)
                m.sweep([(add(mul(way, r+tube*.62), (0, y+sway+tube*.8, 0), slant), .0036, .8), (add(mul(way, r+tube*1.06), (0, y+sway, 0)), .0042, 1.05), (add(mul(way, r+tube*.62), (0, y+sway-tube*.8, 0), mul(slant, -1)), .0036, .8)], "9a6b3a", 5, way)
        plainly(m, first)
    # Inside is the light.
    inner = [(q-.0135, y) for q, y in outline[4:276:16]]
    skin(glow, len(inner)-1, 52, lambda u, v: (max(.004, inner[round(u*(len(inner)-1))][0])*cos(tau*v), inner[round(u*(len(inner)-1))][1], max(.004, inner[round(u*(len(inner)-1))][0])*sin(tau*v)), lambda u, v: tone(GLOW), ("heart", (0, .6, 0)))
    # The way in has a plaited edge and a sill. Behind it hangs a piece of comb.
    first = len(m.points)
    arch = [(-door_w-.006, seat+.004), (-door_w-.006, seat+.04), (-door_w-.004, seat+.07)]+[(-(door_w+.004)*cos(b), seat+.07+(door_h-seat-.066)*sin(b)) for b in (pi*i/16 for i in range(1, 16))]+[(door_w+.004, seat+.07), (door_w+.006, seat+.04), (door_w+.006, seat+.004)]
    front = lambda y: next((q for q, h in outline if h >= y), .1)
    line = bend([(x, y, sqrt(max(.01, front(y)**2-x*x))+.012) for x, y in arch], 3)
    for strand in range(3):
        m.sweep([(add(p, (.0065*cos(i*.75+strand*tau/3), .0065*cos(i*.75+strand*tau/3), .0065*sin(i*.75+strand*tau/3))), .0078, .94+.12*((i+strand) % 2)) for i, p in enumerate(line)], STRAW[strand], 7, Z)
    plainly(m, first)
    first = len(m.points)
    cells = []
    for row in range(5):
        for col in range(5):
            x, y = (col-2+.5*(row % 2))*.026, seat+.142-.0225*row
            if x*x/.0034+(max(0, y-seat-.07)/.082)**2 < 1.0 and row-abs(x)*14 < 3.7:
                cells.append((x, y))
    for x, y in cells:
        hoop(m, [((x+.0145*cos(b), y+.0145*sin(b), sqrt(front(y)**2-x*x)-.0105), .0026, 1) for b in (pi/6+j*pi/3 for j in range(6))], "9c6a2e", 5, Z)
    plainly(m, first)
    first = len(m.points)
    m.plane((0, seat+.001, 0), X, (0, 0, -1))
    m.block(0, -.243, .15, .062, -.004, .011, "b98850", .02, closed=True)
    m.plane()
    grained(m, first, "board", .6)
    # Closed on top with a twist and a loop to carry it by.
    first = len(m.points)
    y = coils[-1][1]
    m.profile((0, y, 0), [(-.012, .05, .7), (.008, .046, .9), (.022, .032, 1), (.03, .018, 1.05), (.034, .002, 1.05)], STRAW[0], 24, deform=lambda p, a, i, c: (p, mul(c, 1+.12*sin(9*a+1.2*i))))
    for strand in range(2):
        m.sweep([(add((.034*cos(pi*i/18), y+.022+.052*sin(pi*i/18), 0), (0, .0045*cos(i*.8+strand*pi), .0045*sin(i*.8+strand*pi))), .0068, .95+.1*(i % 2)) for i in range(19)], STRAW[strand], 7, Z)
    for j in range(3):
        hoop(m, [((.03*cos(b), y+.021+.0055*j, .03*sin(b)), .0042, 1) for b in (q*tau/22 for q in range(22))], "9a6b3a", 6)
    plainly(m, first)
    # Two bees, cut from a bit of lime wood, come home.
    for a, t, turn, k in ((.72, .50, .5, 1.3), (2.12, .27, -.5, 1.2)):
        i = round(300*t)
        r, y = outline[i]
        out = unit((cos(a), .8*t*t, sin(a)))
        p = (r*cos(a)+out[0]*.02, y+out[1]*.02, r*sin(a)+out[2]*.02)
        bee(m, p, (sin(turn)*-sin(a), cos(turn), sin(turn)*cos(a)), out, k)
    feet(m, (), ((.21, .16, .1), (-.24, -.1, .12), (-.2, .15, .08), (.03, .25, .07)), 4)
    save(m, "skep_lamp")
    save(glow, "skep_lamp_pane")


# --- 6. Acorn lantern ----------------------------------------------------------------------

def acorn_lantern():
    m, glow = Relief(), Relief()
    bark_round(m, .2, .1, "7d5a40", 1.14, 2, 40, -.03)
    low, high, panes = .098, .49, 5

    def nut(t):
        """How wide the shell is, from its point to below the cap."""
        return .196*(1-(1-min(1, t/.78))**2.3)**.62*(1-.06*max(0, (t-.78)/.22)**2)

    def shell(t, a, shift=0.0):
        q = max(.002, nut(t)+shift)
        return q*sin(a), low+(high-low)*t, q*cos(a)
    t0, t1 = .2, .885

    def gap(t):
        """Half of a window: a beech leaf with its tip at the top."""
        x = (t-t0)/(t1-t0)
        if not 0 < x < 1:
            return 0
        return .455*sin(pi*x**.86)**1.15*(1+.03*sin(38*x))
    rows = 32
    heart = ("heart", (0, .32, 0))
    for k in range(panes):
        middle = k*tau/panes
        for s in (-1, 1):
            place = lambda u, v, shift=0.0: shell(.004+.996*u, middle+s*(gap(.004+.996*u)+(pi/panes-gap(.004+.996*u))*v), shift)
            skin(m, rows, 4, lambda u, v: place(u, v, .0035*sin(pi*min(1, 1.6*v))*(gap(u) > 0)), lambda u, v: mul(tone("b27a42"), (.8+.24*u)*(1+.05*sin(34*(middle+s*v))+.05*wander(3*u, 8*v, k))), heart, False)
            # The cut edge is as thick as the shell.
            skin(m, rows, 1, lambda u, w: place(u, 0, -.017*w), lambda u, w: tone("d9a868", .95-.25*w), (cos(middle)*s, 0, -sin(middle)*s), False)
        skin(glow, 26, 8, lambda u, v: shell(t0+(t1-t0)*u, middle+(2*v-1)*min(.6, gap(t0+(t1-t0)*u)+.035), -.012), lambda u, v: tone(GLOW), heart, False)
        first = len(m.points)
        edge = [(t0+(t1-t0)*i/20) for i in range(21)]
        loop = [shell(t, middle+gap(t), .002) for t in edge]+[shell(t, middle-gap(t), .002) for t in edge[-2:0:-1]]
        hoop(m, [(p, .0058, 1.0+.05*sin(i)) for i, p in enumerate(loop)], "8a5a30", 6, (sin(middle), 0, cos(middle)))
        # The veins of the leaf were left standing.
        m.sweep([(shell(t0-.05+(t1-t0+.05)*i/16, middle+.02*sin(i*.35), -.003), .0062-.0025*i/16, 1) for i in range(17)], "99683a", 7, (cos(middle), 0, -sin(middle)))
        for i in range(5):
            t = t0+.1+(t1-t0)*.145*i
            for s in (-1, 1):
                ends = t+.115
                m.sweep([(shell(t+(ends-t)*(j/6)**1.2, middle+s*gap(ends)*(j/6)*1.0, -.004), .0036-.0009*j/6, 1) for j in range(7)], "99683a", 6, (sin(middle), 0, cos(middle)))
        plainly(m, first)
    # The point of the nut stands in a wreath of twigs.
    for k, (r, y, thick, color) in enumerate(((.104, .112, .0135, HAZEL), (.092, .13, .011, BARK), (.112, .13, .0095, "a67c52"))):
        first = len(m.points)
        hoop(m, [((r*(1+.05*sin(3*a+k))*cos(a), y+.007*sin(4*a+2*k), r*(1+.05*sin(3*a+k))*sin(a)), thick*(1+.12*sin(7*a+k)), .95+.08*sin(5*a)) for a in (j*tau/40 for j in range(40))], color, 9)
        m.mark("log_bark", first)
    first = len(m.points)
    m.profile(O, [(.088, .1, .6), (.12, .075, .7), (.135, .04, .6)], "4a3a2c", 24)
    plainly(m, first)
    # The cap is a lid, with scales that overlap from the rim to the stalk.
    first = len(m.points)
    radius, tall, base = .222, .158, .487

    def scales(u, v):
        n, count = 8, 15
        k = u*n
        row, f = min(n-1, int(k)), k-min(n-1, int(k))
        a = tau*v+(row % 2)*pi/count
        across = abs(((a*count/tau) % 1)-.5)*2
        return row, f, across

    def lid(u, v):
        row, f, across = scales(u, v)
        b = u*pi/2
        lift = .0135*(1-f)**.8*(1-.75*across**2.2)*(1-.5*u)
        q = (radius+lift)*max(0, cos(b))**.72
        return q*cos(tau*v), base+(tall+lift*.7)*sin(b)-.004*(1-across)*(1-f)*(row > 0), q*sin(tau*v)

    def tint(u, v):
        row, f, across = scales(u, v)
        return mul(tone("74503a"), (.74+.42*(1-f)*(1-.55*across**2))*(1+.08*sin(5*row+3*int(v*15))))
    skin(m, 32, 90, lid, tint, ("heart", (0, base, 0)))
    skin(m, 5, 48, lambda u, v: ((radius-.05*u)*cos(tau*v), base-.004*sin(pi*u)-.0*u, (radius-.05*u)*sin(tau*v)), lambda u, v: tone("a97b4c", .9-.3*u), (0, -1, 0))
    m.profile((0, base, 0), [(-.0005, radius-.04, .7), (.012, .15, .5), (.013, .002, .5)][::-1], "5a4030", 30, caps=False)
    plainly(m, first)
    # A bent twig for a handle, pushed through the stalk's place.
    top = base+tall
    twig(m, [(-.062, top-.03, .004), (-.066, top+.03, .002), (-.036, top+.083, 0), (.02, top+.094, -.002), (.06, top+.05, 0), (.062, top-.03, -.004)], .0128, .0105, HAZEL, .6, cuts=(False, False), steps=5, n=12)
    twig(m, [(.03, top+.09, -.002), (.066, top+.103, .012), (.093, top+.09, .02)], .0068, .005, HAZEL, 1.6, cuts=(False, True), steps=3, n=9)
    first = len(m.points)
    blade(m, (.09, top+.09, .02), (.148, top+.062, .05), .023, "9a8a44", curl=.12, veins=4, teeth=.12, rows=10, columns=6)
    plainly(m, first)
    for s in (-1, 1):
        bind(m, (.064*s, top-.006, .0), Y, .0125, 2.4, .0045, ROPE, tail=s > 0, seed=s)
    # Around the stump.
    cushion_moss(m, (-.15, .082, .105), (.06, .032, .048), 2, 80, .014, .008, ("5d7a30", "a2b552"))
    leaf_litter(m, (.13, .108, .115), .9, .085, "b5743c", 2)
    # Two acorns of the usual size lie on the stump, for comparison.
    for x, z, y, turn in ((.17, -.02, .1, .5), (.045, .172, .1, 2.6)):
        first = len(m.points)
        way = (cos(turn), .1, sin(turn))
        m.profile((x, y, z), [(-.004, .012, .8), (.008, .0148, 1), (.022, .0135, 1.05), (.032, .007, 1.05), (.037, .0016, .9)], "b98548", 14, unit(way), ref=Y)
        m.profile((x, y, z), [(-.014, .003, .8), (-.012, .0105, .9), (-.004, .017, 1.0), (.003, .0172, 1.05), (.003, .012, .7)], "7a5638", 14, unit(way), ref=Y, deform=lambda p, a, i, c: (p, mul(c, 1+.15*sin(6*a+i*pi))))
        plainly(m, first)
    feet(m, (), ((-.2, -.12, .09), (.19, -.14, .11), (.08, .235, .07)), 6)
    save(m, "acorn_lantern")
    save(glow, "acorn_lantern_pane")


# --- 7. Watering can of lights -------------------------------------------------------------

CAN = (-.115, .985, 0)
TIP = -.62


def can_lamp():
    m, glow = Relief(), Relief()
    # A branch that grew just right: it leans over and has a stub to hang things on.
    path = twig(m, [(-.345, -.06, -.02), (-.362, .2, -.028), (-.348, .5, -.02), (-.37, .8, -.028), (-.352, 1.08, -.02), (-.27, 1.27, -.012), (-.13, 1.325, 0), (.03, 1.318, .004), (.12, 1.292, .01)], .036, .0165, "8a6a50", .5, steps=6, n=18, knots=.12, every=9)
    shoot = twig(m, [path_at(path, .5), add(path_at(path, .5), (-.05, .09, .02)), add(path_at(path, .5), (-.062, .16, .05))], .0165, .009, "8a6a50", 1.3, n=12)
    spray = twig(m, [path_at(path, .86), add(path_at(path, .86), (.06, .03, -.05)), add(path_at(path, .86), (.13, .028, -.085))], .011, .006, "8a6a50", 2.1, n=10)
    for i, (a, b) in enumerate(((shoot[-2], add(shoot[-2], (-.022, .055, .055))), (spray[-1], add(spray[-1], (.055, -.02, -.025))), (shoot[-3], add(shoot[-3], (-.02, -.045, .06))), (spray[-3], add(spray[-3], (.03, -.045, .03))))):
        first = len(m.points)
        blade(m, a, b, .02, ("8fae58", "7f9f4c")[i % 2], curl=.15, veins=4, rows=9, columns=6)
        plainly(m, first)
    turn = spin(Z, TIP)
    at = lambda p: add(CAN, turn(p))
    way = lambda p: turn(p)
    enamel, chipped, rim = tone("5f918c"), tone("8d9190"), tone("3f5f60")

    def worn(p, shade, more=0.0):
        """Teal enamel, gone in places where the can was knocked."""
        k = wander(13*p[0]+2, 11*p[1], 14*p[2])+.5*wander(37*p[0], 31*p[1]+1, 29*p[2])
        c = mix(enamel, chipped, smooth(.74-more, .82-more, k))
        return mul(mix(c, tone("4a4a4c"), .7*smooth(.05, .0, abs(k-.78+more))), shade)
    # Its body, in its own upright coordinates.
    rows = [(-.118, .098, .7), (-.114, .112, .85), (-.106, .1165, 1), (-.099, .1125, .95), (-.06, .112, 1), (0, .109, 1), (.06, .106, 1), (.088, .1045, .98), (.094, .1085, 1.0), (.102, .1095, 1.05), (.108, .106, 1.05)]
    dense = []
    for (h0, r0, s0), (h1, r1, s1) in zip(rows, rows[1:]):
        n = 5 if h1-h0 > .03 else 1
        dense += [(h0+(h1-h0)*k/n, r0+(r1-r0)*k/n, s0+(s1-s0)*k/n) for k in range(n)]
    dense.append(rows[-1])
    first = len(m.points)
    skin(m, len(dense)-1, 44, lambda u, v: at((dense[round(u*(len(dense)-1))][1]*cos(tau*v), dense[round(u*(len(dense)-1))][0], dense[round(u*(len(dense)-1))][1]*sin(tau*v))),
         lambda u, v: worn((cos(tau*v)*.11, dense[round(u*(len(dense)-1))][0], sin(tau*v)*.11), dense[round(u*(len(dense)-1))][2], .3*(dense[round(u*(len(dense)-1))][0] < -.1 or dense[round(u*(len(dense)-1))][0] > .09)), ("heart", CAN))
    # Open at the back half of its top, with a hood over the front half.
    skin(m, 4, 30, lambda u, v: at(((.106-.004*u)*cos(tau*v), .108-.13*u, (.106-.004*u)*sin(tau*v))), lambda u, v: tone("c9cfc6", .8-.45*u), way((0, 1, 0)))
    m.profile(at((0, -.022, 0)), [(0, .103, .32), (.0005, .002, .3)], "8d9190", 30, way(Y), ref=way(X), caps=False)
    m.profile(at((0, -.118, 0)), [(.0005, .002, .7), (0, .099, .7)], "5f918c", 30, way(Y), ref=way(X), caps=False)
    hood = lambda u, v: at((.106*cos(pi*(v-.5))*(1-.92*u)+.004*u, .108+.042*sin(u*pi/2)**.8*(1-.15*abs(2*v-1)), .106*sin(pi*(v-.5))*(1-.05*u)))
    skin(m, 8, 26, hood, lambda u, v: worn(sub(hood(u, v), CAN), .92+.12*u), way((.3, 1, 0)), False)
    skin(m, 8, 26, lambda u, v: add(hood(u, v), way((-.004*u, -.005, 0))), lambda u, v: tone("7f8f8c", .55), way((-.3, -1, 0)), False)
    m.sweep([(hood(1, k/20), .0046, 1) for k in range(21)], "47696a", 7, way(Y))
    hoop(m, [(at((.1075*cos(a), .106, .1075*sin(a))), .0055, 1+.05*sin(5*a)) for a in (k*tau/44 for k in range(44))], "47696a", 7, way(Y))
    clean(m, first)
    # The spout and its rose. A stay holds them.
    first = len(m.points)
    spout = bend([(.095, -.082, 0), (.15, -.062, 0), (.205, -.008, 0), (.252, .058, 0), (.288, .108, 0)], 5)
    last = len(spout)-1
    m.sweep([(at(p), .031-.0165*smooth(0, .8, i/last), .96+.05*i/last) for i, p in enumerate(spout)], "5f918c", 18, Z,
            deform=lambda p, a, i, c: (p, worn(sub(p, CAN), .96+.05*sin(a))))
    out = unit(sub(spout[-1], spout[-3]))
    rose = add(spout[-1], mul(out, .012))
    m.profile(at(spout[-1]), [(-.012, .0165, .85), (-.004, .0195, 1), (.004, .0195, 1.03), (.012, .017, .9)], "47696a", 18, way(out), ref=Z)
    m.profile(at(rose), [(-.004, .0165, .85), (.018, .03, .95), (.032, .047, 1), (.037, .0505, 1.05), (.041, .049, 1.0), (.0425, .044, .9)], "5f918c", 30, way(out), ref=Z, caps=False, deform=lambda p, a, i, c: (p, worn(sub(p, CAN), .95+.03*i)))
    face = add(rose, mul(out, .0425))
    skin(m, 5, 30, lambda u, v: add(at(add(face, mul(out, .009*(1-u*u)))), mul(way(cross(out, Z)), .0445*u*cos(tau*v)), mul(Z, .0445*u*sin(tau*v))), lambda u, v: tone("b3a27c", .95+.08*(1-u)), way(out))
    m.sweep([(at((.095, .085, 0)), .0048, .9), (at((.16, .07, 0)), .0045, 1), (at((.238, .046, 0)), .0048, .9)], "47696a", 8, Z)
    # A handle behind and one across the top.
    for line, r in (([(-.103, .078, 0), (-.15, .098, 0), (-.192, .06, 0), (-.196, -.005, 0), (-.16, -.062, 0), (-.108, -.082, 0)], .0092), ([(-.088, .104, 0), (-.082, .165, 0), (-.035, .213, 0), (.025, .208, 0), (.066, .16, 0), (.074, .13, 0)], .0088)):
        m.sweep([(at(p), r*(1+.35*(i in (0, 1))), 1) for i, p in enumerate(bend(line, 5))], "5f918c", 11, Z, deform=lambda p, a, i, c: (p, worn(sub(p, CAN), .98+.06*sin(a), .12)))
    clean(m, first)
    # Forget-me-nots, painted a long time ago, on both sides.
    first = len(m.points)
    for s in (1, -1):
        def on(x, y, h=.0012):
            q = .1105+h
            return at((q*sin(x/.11), y, s*q*cos(x/.11)))
        lines = ([(-.055, -.052), (-.028, -.036), (-.006, -.008), (.004, .034)], [(-.02, -.028), (.012, -.018), (.04, .006)], [(-.012, -.016), (-.034, .008), (-.044, .034)])
        for line in lines:
            pts = bend([(x, y, 0) for x, y in line], 4)
            m.sweep([(on(x, y, .0004), .0021, 1) for x, y, _ in pts], "44705a", 5, way((0, 0, s)))
        for x, y, a in ((-.034, -.036, 2.2), (-.014, -.014, -.3), (.022, -.012, 1.9), (-.026, .001, 3.4), (-.045, -.049, .1)):
            root, tip = on(x, y), on(x+.024*cos(a), y+.024*sin(a), .003)
            blade(m, root, tip, .006, "44705a", up=way((sin(x/.11), 0, s*cos(x/.11))), curl=.05, veins=0, rows=5, columns=2)
        for i, (x, y, r) in enumerate(((.004, .042, .0125), (.042, .012, .0118), (-.046, .042, .0115), (-.004, .02, .0095), (.026, .028, .009), (-.03, .024, .0085))):
            petals(m, on(x, y), way((sin(x/.11), 0, s*cos(x/.11))), r, 5, ("93b4e0", "7c9fd6")[i % 2], "f0cc5c", .66, .08, i, rows=2, columns=2, eye_r=.24, deep="c6d8f0")
    clean(m, first)
    # Hung from the branch by its own handle.
    grip = at((-.035, .213, 0))
    hang = min(path, key=lambda p: abs(p[0]-grip[0]))
    for k in (-1, 1):
        cord(m, bend([add(hang, (.004*k, .012, .016*k)), add(hang, (.005*k, -.02, .018*k)), add(grip, (.003*k, .02, .011*k)), add(grip, (0, -.0105, .002*k))], 4), .0052, ROPE, k)
    bind(m, hang, sub(path_at(path, .8), path_at(path, .74)), .024, 3.2, .0056, ROPE, seed=1)
    # The water: twisted threads that leave the rose together and fall apart, with a light at every drop.
    start, aimed = at(add(face, mul(out, .006))), way(out)
    bowl = (.285, 0, .012)
    rng = random.Random(4)
    ends = ((-.075, .0), (-.03, .072), (-.02, -.068), (.018, .02), (.052, -.05), (.06, .055), (.092, .004), (-.055, -.035), (.02, -.02))
    for i, (dx, dz) in enumerate(ends):
        from_ = add(start, mul(way(cross(out, Z)), -.026*dx/.09), mul(Z, .4*dz))
        end = (bowl[0]+dx*1.12, .072+.012*(i % 3), bowl[2]+dz*1.12)
        # A thrown drop: straight on at first, then ever steeper.
        steps = 26
        line = []
        for k in range(steps+1):
            t = k/steps
            s = t**.62
            line.append((from_[0]+(end[0]-from_[0])*s, from_[1]+aimed[1]*.10*t*(1-t)+(end[1]-from_[1])*t**1.12, from_[2]+(end[2]-from_[2])*s))
        first = len(m.points)
        for strand in range(2):
            m.sweep([(add(p, (.0019*cos(k*1.3+strand*pi), 0, .0019*sin(k*1.3+strand*pi))), .0014, .9+.15*(k % 2)) for k, p in enumerate(line)], ("9c9a86", "c4bfa2")[strand], 5, Z)
        count = 7-(i % 2)
        for k in range(count):
            t = .1+.86*(k+.35*sin(2.7*i+k)+.35)/count
            p = path_at(line, min(.985, t))
            r = .0115+.003*sin(3.3*i+2*k)
            side = (cos(2.1*k+i)*.006, 0, sin(2.1*k+i)*.006)
            q = add(p, side, (0, -.006, 0))
            # A little cup of brass wire carries each drop.
            m.profile(q, [(-.004, .0058, 1.05), (.002, .005, 1), (.006, .0016, .8)], "9a7a42", 7)
            m.sweep([(p, .0013, 1), (add(q, (0, .005, 0)), .0015, 1)], "9a7a42", 4, X)
            glow.profile(q, [(-r*3.0, r*.05, 1), (-r*2.3, r*.86, 1), (-r*1.6, r*1.0, 1), (-r*.7, r*.72, 1), (-.0005, r*.42, 1)], GLOW, 8)
        plainly(m, first)
    # A clay bowl catches them, among ferns.
    first = len(m.points)
    thrown = lambda p, a, i, c: ((bowl[0]+(p[0]-bowl[0])*(1+.012*sin(3*a+i)), p[1], bowl[2]+(p[2]-bowl[2])*(1+.012*sin(3*a+i))), mul(c, 1+.05*sin(2*a+1.1*i)))
    m.profile(bowl, [(-.022, .07, .6), (.0, .078, .8), (.012, .08, .9), (.02, .088, .95), (.045, .118, 1), (.07, .134, 1.02), (.08, .137, 1.05), (.086, .134, 1.1), (.085, .126, 1.05), (.07, .118, .85), (.05, .1, .7), (.036, .07, .6), (.032, .002, .55)], "b8714a", 46, deform=thrown, caps=False)
    m.profile(bowl, [(.05, .1235, .9), (.0535, .127, 1.05), (.06, .131, 1.05), (.0635, .1315, .9)], "d9b98a", 46, deform=thrown, caps=False)
    clean(m, first)
    for i in range(9):
        a, q = i*GOLDEN, .082*sqrt((i+.4)/9)
        pebble(m, (bowl[0]+q*cos(a), .044, bowl[2]+q*sin(a)), (.021, .013, .018), PEBBLES[i % 5], i+20, i, n=9, rows=6)
    for i, (x, z, a, long, high) in enumerate(((.24, -.085, 2.3, .15, .17), (.3, -.1, 1.45, .115, .22), (.36, -.075, .7, .11, .16), (.2, -.03, 2.9, .17, .1))):
        frond(m, (x, -.01, z), (cos(a), 0, -sin(a)), long, high, seed=i, pairs=10, wide=.26)
    for i, (x, z, r) in enumerate(((-.335, .055, .06), (-.27, -.035, .046), (-.4, -.055, .04), (-.262, .05, .03))):
        stone(m, (x, .012, z), (r, r*.72, r*.85), i+3, 260, moss=.5)
    feet(m, (), ((-.4, .06, .1), (-.22, .0, .08), (-.32, -.12, .12), (.4, .1, .07), (.13, .06, .06)), 8)
    save(m, "can_lamp")
    save(glow, "can_lamp_pane")


# --- 8. Jam jar tree -----------------------------------------------------------------------

def jam_jar(m, glow, top, hang, turn, seed, color):
    """A jar on twine. "top" is the middle of its mouth and "hang" the place on the branch above it."""
    here = lambda x, y, z: add(top, spin(Y, turn)((x, y, z)))
    begun, size = (len(m.points), len(glow.points)), 1.17
    hang = add(top, mul(sub(hang, top), 1/size))
    glass = "93aca4"
    first = len(m.points)
    # Thick glass shows at the mouth, the shoulder and the foot. Between them it is as good as not there.
    for y, r, thick, shade in ((0, .0435, .0052, 1.05), (-.021, .0445, .003, .95), (-.04, .0565, .0036, 1), (-.126, .0555, .0044, 1), (-.134, .05, .005, .95)):
        hoop(m, [(here(r*cos(a), y, r*sin(a)), thick, shade+.05*sin(3*a+seed)) for a in (k*tau/20 for k in range(20))], glass, 4)
    for k in range(4):
        a = k*tau/4+.75
        m.sweep([(here(r*cos(a), y, r*sin(a)), .002, s) for y, r, s in ((-.021, .0445, .9), (-.031, .051, 1), (-.04, .0565, 1.05), (-.085, .058, 1), (-.126, .0555, .95))], glass, 5, (-sin(a), 0, cos(a)))
    m.profile(here(0, -.137, 0), [(0, .046, .7), (.004, .05, .8), (.0055, .002, .75)], glass, 16)
    clean(m, first)
    # A paper label, with a berry drawn on it.
    first = len(m.points)
    label = lambda u, v, h=0.0: here((.0595+h)*sin((v-.5)*1.15), -.106+.036*u, (.0595+h)*cos((v-.5)*1.15))
    out = spin(Y, turn)(Z)
    if seed % 2 == 0:
        sheet(m, 3, 8, label, lambda u, v: tone("eadfc2", .95+.05*u), False, back=.0014)
        for x, y in ((-.05, .42), (.07, .42), (.01, .62)) if seed % 4 else ((.0, .5), (.0, .5), (.0, .5)):
            p = label(y, .5+x, .001)
            ball(m, p, (.0055 if seed % 4 else .0085, .0055 if seed % 4 else .0095, .002), color, 7)
        blade(m, label(.72, .52, .001), label(.86, .68, .002), .004, "7f9a55", up=out, veins=0, rows=4, columns=2)
    plainly(m, first)
    # Twine around the neck, a bail, and a knot on the branch.
    first = len(m.points)
    for k in range(2):
        hoop(m, [(here(.0478*cos(a), -.0165-.0052*(k-.5), .0478*sin(a)), .0032, .95+.1*(j % 2)) for j, a in enumerate(q*tau/20 for q in range(20))], ROPE, 5)
    plainly(m, first)
    knot = (top[0], min(hang[1]-.02, top[1]+.07), top[2])
    for s in (-1, 1):
        cord(m, bend([here(.049*s, -.017, 0), here(.04*s, .022, 0), add(knot, (0, -.004, 0))], 4), .003, ROPE, s)
    cord(m, [add(mul(knot, 1-t), mul(hang, t)) for t in (k/6 for k in range(7))], .0034, ROPE, 1)
    first = len(m.points)
    ball(m, knot, (.0068, .0075, .0068), ROPE, 7)
    plainly(m, first)
    # A stub of candle and its light.
    first = len(m.points)
    m.profile(here(0, -.1315, 0), [(0, .031, .8), (.004, .0325, .9), (.007, .027, 1), (.03, .0255, 1.02), (.036, .0245, 1.08), (.0365, .02, 1.0), (.034, .002, .9)], "efe0ba", 14, deform=lambda p, a, i, c: ((p[0], p[1]-.006*max(0, sin(2*a+seed))**2*(i in (4, 5)), p[2]), c), caps=False)
    for k in range(3):
        a = k*2.1+seed
        m.sweep([(here(.0255*cos(a), y, .0255*sin(a)), r, 1.05) for y, r in ((-.097, .004), (-.108, .0046), (-.117-.004*k, .0058), (-.121-.004*k, .003))], "efe0ba", 7, X)
    clean(m, first)
    glow.profile(here(0, -.0965, 0), [(0, .0225, 1), (.006, .0245, 1), (.018, .0265, 1), (.032, .0255, 1), (.046, .021, 1), (.058, .0145, 1), (.068, .0075, 1), (.076, .0005, 1)], GLOW, 18)
    for model, start in zip((m, glow), begun):
        for i in range(start, len(model.points)):
            p = model.points[i]
            model.points[i] = (*add(top, mul(sub(p[:3], top), size)), *p[3:])


def jar_tree():
    m, glow = Relief(), Relief()
    bark = "8a7058"
    low = (.02, .42, .0)
    fork = (-.015, .74, .01)
    trunk = twig(m, [(-.02, -.05, .01), (.012, .16, -.005), (.028, .32, .012), low, (-.02, .58, -.01), fork, (-.004, .8, .0)], .058, .034, bark, .5, cuts=(False, False), steps=6, n=22, knots=.16, every=7)
    # Its roots hold the ground between the stones.
    for i in range(5):
        a = i*tau/5+.5
        twig(m, [(.01*cos(a), .11, .01*sin(a)), (.05*cos(a), .06, .05*sin(a)), (.11*cos(a+.2), .02, .11*sin(a+.2)), (.17*cos(a+.3), -.02, .17*sin(a+.3))], .027, .012, bark, i, cuts=(False, False), steps=3, n=10)
    boughs = (
        ([low, (-.12, .55, .05), (-.25, .70, .08), (-.335, .87, .06), (-.42, .95, .02)], .028, .009),
        ([(.0, .5, -.004), (.12, .62, .08), (.21, .70, .19), (.29, .80, .26), (.38, .83, .28)], .026, .009),
        ([fork, (.11, .88, -.05), (.23, 1.02, -.09), (.30, 1.18, -.08), (.40, 1.27, -.10)], .028, .009),
        ([fork, (-.09, .92, -.03), (-.14, 1.09, -.07), (-.24, 1.25, -.09), (-.35, 1.32, -.07)], .028, .009),
        ([fork, (.02, .95, .035), (-.01, 1.18, .08), (.04, 1.36, .1), (.0, 1.5, .13)], .035, .009),
        ([(.014, .92, .025), (.03, 1.06, -.015), (.055, 1.2, -.07), (.09, 1.37, -.08), (.09, 1.54, -.05), (.15, 1.675, -.06)], .019, .007),
        ([(-.05, .84, -.02), (-.06, .93, -.13), (.01, 1.02, -.26), (.0, 1.1, -.37)], .02, .008))
    paths = [twig(m, points, r, tip, bark, i*.7, cuts=(False, True), steps=4, n=11, knots=.17, every=6) for i, (points, r, tip) in enumerate(boughs)]
    # Short crooked twigs, and a few buds that have not given up.
    for i, (b, t, d) in enumerate(((0, .45, (-.03, .12, .06)), (0, .75, (-.02, .1, -.07)), (1, .5, (.02, .12, -.04)), (1, .78, (.03, .09, .07)), (2, .4, (.1, .03, .05)), (2, .7, (-.01, .12, .06)), (3, .5, (.02, .13, .05)), (3, .74, (-.09, -.01, .07)), (4, .42, (-.09, .08, .05)), (4, .7, (.08, .08, .05)), (5, .5, (.09, .06, .04)), (5, .75, (-.08, .07, .03)), (6, .5, (-.08, .06, -.04)), (6, .8, (.07, .05, -.05)))):
        p = path_at(paths[b], t)
        bow = (.02*sin(3*i), .01, .02*cos(2*i))
        end = twig(m, [p, add(p, mul(d, .5), bow), add(p, d)], .0085, .0042, bark, i, cuts=(False, True), steps=3, n=7)[-1]
        first = len(m.points)
        for k in range(2):
            q = add(p, mul(d, .6+.38*k), mul(bow, 1-k))
            ball(m, add(q, (.004*cos(i+k), .006, .004*sin(i+k))), (.006, .0095, .006), "a7743f", 6)
        plainly(m, first)
    # Six jars. The branch, how far along it, how far the jar hangs below, its turn, and its fruit.
    for i, (b, t, drop, turn, color) in enumerate(((0, .86, .13, -.3, "a8423a"), (1, .85, .16, .3, "5a4478"), (2, .87, .2, .5, "c07a2c"), (3, .84, .12, -.4, "a8423a"), (4, .93, .15, .1, "6a4a80"), (6, .9, .21, 2.9, "a8423a"))):
        p = path_at(paths[b], t)
        a, c = path_at(paths[b], t-.06), path_at(paths[b], min(1, t+.06))
        way = unit(sub(c, a))
        bind(m, p, way, .0125, 2.1, .0042, ROPE, tail=True, seed=i)
        hang = add(p, (0, -.012, 0))
        jam_jar(m, glow, add(hang, (0, -drop, 0)), hang, turn, i, color)
    # A ring of field stones.
    count = 11
    for i in range(count):
        a = i*tau/count+.12*sin(3*i)
        r = .215+.016*sin(5*i)
        s = .055+.012*sin(2.3*i)
        stone(m, (r*cos(a), .018+.006*sin(i), r*sin(a)), (s*1.08, s*.88, s*.92), i+2, 210, moss=.55, square=.25)
    for i, (a, r) in enumerate(((.3, .13), (1.9, .12), (3.3, .14), (4.8, .12))):
        pebble(m, (r*cos(a), .012, r*sin(a)), (.034, .02, .028), PEBBLES[i], i+7, i)
    feet(m, (), ((.1, .1, .1), (-.12, .07, .12), (-.05, -.13, .1), (.13, -.06, .08), (.27, .13, .08), (-.27, -.1, .1), (-.2, .21, .07)), 9)
    for x, z, a, c in ((-.1, .13, .4, "b0713c"), (.29, -.1, 2.0, "c08a46")):
        leaf_litter(m, (x, .02, z), a, .085, c, a)
    save(m, "jar_tree")
    save(glow, "jar_tree_pane")


ALL = (shepherd_lantern, crescent_lamp, sunflower_lamp, glowcaps, skep_lamp, acorn_lantern, can_lamp, jar_tree)

if __name__ == "__main__":
    run(ALL)
