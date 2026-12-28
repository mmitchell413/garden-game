"""Build the outdoor sets of decorations: the pond edge, garden music and the camp-out.

Shares its parts with decorations.py and furniture.py, and is run the same way:
    blender --background --python tools/models/outdoor_sets.py
Add -- NAME [NAME ...] to build only some. Run finish.py with the same names afterwards.

Everything faces +Z. Parts that move are models of their own, with their pivot at the origin.
"""
import sys
from math import atan2, cos, exp, pi, sin, sqrt, tau
from pathlib import Path

import bpy  # noqa: F401  Has to come before mathutils outside Blender.
from mathutils import noise

sys.path.insert(0, str(Path(__file__).resolve().parent))
import structures  # noqa: E402
from boundaries import sprig  # noqa: E402
from cottage import Relief  # noqa: E402
from decorations import LEAF, ball, flat, hoop  # noqa: E402
from decorations_finds import coat  # noqa: E402
from decorations_more import put, rock, spin  # noqa: E402
from furniture import clean, cushion, grained, plainly, run, shaped, tone  # noqa: E402
from garden_kit import O, X, Y, Z, add, cross, mul, paint, sub, unit  # noqa: E402
from gathering import MOSS, grass, moss, stone  # noqa: E402
from outings import bend, blade, sheet, wander  # noqa: E402
from sculpted import GOLDEN, mix, smooth  # noqa: E402
from wildlife import plume  # noqa: E402

ROPE, TWINE, RAFFIA = "ecd3a0", "d9b880", "d8bd7c"
HAZEL, HAZEL_DARK, PEELED = "9a6a45", "7a5138", "dfb67c"
PLANK = ("a97b4e", "9c7046", "b58858", "946a43", "a67d57")
SILVER = ("c6c1b2", "938b7e", "d2ccbd", "857d72")
FRESH = "e2b878"


def save(m, name):
    m.plain()
    structures.save(m, name)


# --- Shared parts --------------------------------------------------------------------------

def lerp(a, b, t):
    return add(mul(a, 1-t), mul(b, t))


def cut_end(m, at, axis, r, color=FRESH):
    """The pale end of a stick, with a few rings."""
    first = len(m.points)
    m.profile(at, [(0, r*.98, .72), (.0016, r*.93, .98), (.002, r*.72, 1.08), (.002, r*.62, .86), (.002, r*.42, 1.06), (.002, r*.3, .86), (.002, r*.05, .95)],
              color, 12, unit(axis), ref=X if abs(unit(axis)[0]) < .8 else Y, caps=False)
    plainly(m, first)


def rod(m, points, radii, color, seed=.3, n=9, way="upright", steps=4, rough=.05, ends=(True, True), tint=None, knots=()):
    """A stick that no lathe has seen: it bends, swells at its knots and is a little out of round."""
    path = bend([(*p, r) for p, r in zip(points, radii)], steps)
    count = len(path)
    first = len(m.points)

    def uneven(p, a, i, c):
        x, y, z, r = path[i]
        t = i/(count-1)
        k = 1+rough*(sin(2*a+seed*9+3*t)+.6*sin(3*a-seed*5+7*t)+.5*sin(9*t+seed*20))
        for at, side in knots:
            k += .45*exp(-((t-at)/.035)**2)*max(0, cos(a-side))**2
        q = add((x, y, z), mul(sub(p, (x, y, z)), k))
        shade = 1+.07*sin(a*3+seed*7+t*4)+.05*sin(11*t+seed*3)
        c = mul(c, shade)
        return q, tint(q, c) if tint else c
    m.sweep([(p[:3], p[3], .97) for p in path], color, n, X if abs(unit(sub(path[1][:3], path[0][:3]))[0]) < .8 else Z, deform=uneven)
    if way:
        grained(m, first, way, seed)
    else:
        plainly(m, first)
    for end, a, b in ((0, path[0], path[1]), (1, path[-1], path[-2])):
        if ends[end] and a[3] > .006:
            cut_end(m, a[:3], sub(a[:3], b[:3]), a[3])


def cordage(m, points, r, color=ROPE, n=8, pitch=2.6, seed=0):
    """Laid rope or twine along a path: two strands that turn around each other."""
    first = len(m.points)
    far = [0]
    for a, b in zip(points, points[1:]):
        far.append(far[-1]+sqrt(sum(k*k for k in sub(b, a))))

    def twist(p, a, i, c):
        k = cos(2*a-far[i]/r/pitch*2+seed)
        return add(points[i], mul(sub(p, points[i]), 1+.17*k)), mul(c, .9+.16*k)
    m.sweep([(p, r, 1) for p in points], color, n, Y if abs(unit(sub(points[1], points[0]))[1]) < .8 else X, deform=twist)
    plainly(m, first)


def wind(m, center, axis, r, turns, thick=.011, color=ROPE, gap=1.75, seed=0):
    """Rope wound around a stick, with its turns side by side."""
    axis = unit(axis)
    side = unit(cross(axis, X if abs(axis[0]) < .8 else Y))
    over = cross(side, axis)
    count = round(turns*14)
    path = []
    for i in range(count+1):
        t = i/count
        a = seed+t*turns*tau
        k = r+thick*(.75 if 0 < i < count else -.2)
        path.append(add(center, mul(axis, thick*gap*turns*(t-.5)), mul(side, k*cos(a)), mul(over, k*sin(a))))
    cordage(m, path, thick, color, 7)


def lashing(m, at, one, two, reach, deep, thick=.011, turns=3, color=ROPE):
    """Where two sticks cross: turns of rope over both diagonals. "deep" is half of both together."""
    one, two = unit(one), unit(two)
    out = unit(cross(one, two))
    for sign in (1, -1):
        way = unit(add(one, mul(two, sign)))
        side = cross(out, way)
        for k in range(turns):
            off = (k-(turns-1)/2)*thick*1.9
            path = []
            for i in range(19):
                a = i*tau/18
                c, s = cos(a), sin(a)
                c, s = (abs(c)**.75*(1 if c > 0 else -1), abs(s)**.75*(1 if s > 0 else -1))
                path.append(add(at, mul(way, reach*c), mul(out, (deep+thick*(.5 if sign > 0 else .9))*s), mul(side, off*(1-.25*abs(c)))))
            cordage(m, path, thick, color, 7, seed=k)


def lath(m, a, b, width, thick, color, seed=.3, up=Y, way="board", rings=12, wear=.011, warp=.004, shape=None, dish=0.0, tint=None):
    """A hand-split board along a line, with worn edges, a slight warp and enough rings to take the shade.
    "shape" gives its share of the width for a share of its length."""
    along = unit(sub(b, a))
    across = unit(cross(along, up))
    out = cross(across, along)
    w, h = width/2, thick/2
    e = min(wear, h*.8, w*.5)
    outline = [(-w, -h+e), (-w+e*.3, -h+e*.3), (-w+e, -h), (-w*.35, -h), (w*.35, -h), (w-e, -h), (w-e*.3, -h+e*.3), (w, -h+e),
               (w, h-e), (w-e*.3, h-e*.3), (w-e, h), (w*.5, h), (0, h), (-w*.5, h), (-w+e, h), (-w+e*.3, h-e*.3), (-w, h-e)]
    first = len(m.points)
    rows = []
    long = sqrt(sum(k*k for k in sub(b, a)))
    stops = [0, e/long*.6]+[k/(rings-1) for k in range(1, rings-1)]+[1-e/long*.6, 1]
    for i, t in enumerate(stops):
        k = shape(t) if shape else 1
        k *= 1+.012*sin(9*t+seed*20)
        pinch = 1-e*.7/w if i in (0, len(stops)-1) else 1
        thin = 1-e*.6/h if i in (0, len(stops)-1) else 1
        row = []
        for u, v in outline:
            # The end of a board is never quite square.
            slip = u*.05*sin(seed*31)*(1 if t < .5 else -1)*(abs(2*t-1)**6)
            lift = warp*(sin(5*t+seed*17)+.6*sin(11*t+seed*7)*u/w)-dish*(1-(u/w)**2)*(v > 0)*sin(pi*t)
            p = add(lerp(a, b, t), mul(along, slip), mul(across, u*k*pinch), mul(out, v*thin+lift))
            shade = (.98+.05*(v > 0)-.1*(v < 0))*(.86 if pinch < 1 else 1)*(1+.06*(abs(u) > w-e*1.1 and v > 0))
            c = tone(color, shade)
            row.append(m.point(p, tint(p, c) if tint else c))
        rows.append(row)
    for low, high in zip(rows, rows[1:]):
        m.strip(high, low)
    m.cap(rows[0])
    m.cap(rows[-1][::-1])
    grained(m, first, way, seed)


def ribbon(m, points, width, color, face=Z, fold=.18, tip=.05, start=.5):
    """A long strap of a leaf, thicker along its middle."""
    path = bend(points, 3)
    first = len(m.points)
    rows = []
    count = len(path)
    for i, p in enumerate(path):
        t = i/(count-1)
        along = unit(sub(path[min(i+1, count-1)], path[max(i-1, 0)]))
        across = unit(cross(along, face))
        out = cross(across, along)
        w = width*max(tip, min(1, start+t*4)*(1-t**2.6))
        rows.append([m.point(add(p, mul(across, u*w), mul(out, v*w)), paint(color, s*(.74+.36*t))) for u, v, s in ((-1, 0, 1), (0, -fold, .84), (1, 0, 1.04), (0, fold, 1.12))])
    for a, b in zip(rows, rows[1:]):
        m.strip(b, a)
    m.cap(rows[0])
    m.cap(rows[-1][::-1])
    plainly(m, first)


def wet(level=.32, soft=.05):
    """What stands in the pond is dark and green up to the water, with a pale line where it dries."""
    def tint(p, c):
        k = smooth(level+soft, level-soft, p[1]+.012*sin(9*p[0]+7*p[2]))
        green = .5+.5*noise.noise((p[0]*9, p[1]*9, p[2]*9))
        return mix(c, mix(mul(c, .55), paint("66733f"), .35+.45*green), k)
    return tint


def moss_cushion(m, bark, high, a0, y0, size, seed):
    """A soft cushion of moss on upright bark: small domes that have grown together, with its rim sunk in."""
    lumps = [(sqrt((i+.4)/9)*.95, i*GOLDEN+seed) for i in range(9)]
    rows, columns = 7, 20
    low, light = paint("66803c"), paint("86a04a")

    def swell(k, b):
        x, y = k*cos(b), k*sin(b)
        return sqrt(max(0, 1-min((x-q*cos(c))**2+(y-q*sin(c))**2 for q, c in lumps)*5.6))

    def spot(t, v):
        k, b = 1-t, v*tau
        far = size*k*(1+.12*sin(2*b+seed)+.09*sin(3*b+2*seed)+.05*sin(7*b))
        return k, b, far*cos(b), far*sin(b)*.82

    def place(t, v):
        k, b, x, y = spot(t, v)
        y = min(max(y0+y, .001), high-.012)
        p = bark(y/(high-.004), -(a0+x/.31)/tau)
        out = unit((p[0], 0, p[2]))
        return add(p, mul(out, .006+size*.40*((1-k**2.6)*(.62+.38*swell(k, b)))-.012*k**4), (0, size*.10*(1-k*k), 0))

    def shade(t, v):
        k, b, _, y = spot(t, v)
        return mul(mix(low, light, .15+.6*swell(k, b)+.25*(1-k)), (.90+.12*(1-k))*(.80+.20*smooth(.04, .30, y0+y)))
    sheet(m, rows, columns, lambda t, v: place(t, 1-v), lambda t, v: shade(t, 1-v))


def moss_ring(m, center, r, count, length=.03, seed=0, spread=.02):
    """Moss that has settled around the foot of a post or along a waterline."""
    for i in range(count):
        a = i*GOLDEN+seed
        p = add(center, (r*cos(a), spread*sin(5*a+seed), r*sin(a)))
        way = (cos(a), .5+.4*sin(3*i), sin(a))
        plume(m, p, add(p, mul(unit(way), length*(.7+.5*((i*.38) % 1)))), length*.42, MOSS[i % 3], normal=(-.5*cos(a), 1, -.5*sin(a)), distant=True)


# --- Pond edge -----------------------------------------------------------------------------

def jetty():
    """The deck is at 0.5. Its front half reaches over the water, and the rim of the pond carries it."""
    m = Relief()
    soak = wet(.31)
    # Bearers under the length of it, split logs with their flat side up.
    for s in (-1, 1):
        lath(m, (.40*s, .43, -.68), (.41*s, .43, .93), .075, .06, HAZEL, .3+.2*s, way="lengthwise", rings=10)
    # Two posts in the water. The right one goes on to hold a lantern.
    post_z = .60
    rod(m, [(.525, -.02, post_z), (.53, .3, post_z), (.522, .8, post_z), (.532, 1.2, post_z), (.522, 1.44, post_z)], (.05, .046, .042, .037, .034), HAZEL, .27, 14, knots=((.5, 1.2), (.78, 3)), tint=soak, rough=.035)
    rod(m, [(-.53, -.02, post_z), (-.525, .3, post_z), (-.53, .7, post_z)], (.052, .047, .043), HAZEL, .71, 14, knots=((.8, 2),), tint=soak, rough=.035)
    # A bearer from post to post, with the two long ones on it.
    rod(m, [(-.565, .363, post_z-.078), (0, .368, post_z-.078), (.565, .363, post_z-.078)], (.033, .036, .033), HAZEL_DARK, .4, 12, "board")
    for s in (-1, 1):
        lashing(m, (.526*s, .365, post_z-.04), X, Y, .056, .074, .0105)
    # Back legs stand on the bank.
    for s in (-1, 1):
        rod(m, [(.40*s, -.02, -.62), (.405*s, .2, -.62), (.40*s, .405, -.62)], (.047, .042, .04), HAZEL, .5+.2*s, 12, ends=(True, False))
    # A brace between the front posts, low in the water.
    rod(m, [(-.5, .13, post_z+.045), (0, .2, post_z+.055), (.5, .3, post_z+.045)], (.022, .024, .021), HAZEL_DARK, .6, 10, "board", tint=soak)
    for s, y in ((-1, .125), (1, .3)):
        wind(m, (.52*s, y, post_z+.022), (-.12*s, 1, 0), .062, 3, .009)
    # Planks, each as long as its tree let it be.
    count = 10
    z0, z1 = -.72, 1.0
    for i in range(count):
        a, b = z0+(z1-z0)*i/count, z0+(z1-z0)*(i+1)/count
        z, w = (a+b)/2, b-a-.009
        near = abs(z-post_z) < w/2+.055
        left, right = (.474, .474) if near else (.535+.022*sin(3.7*i), .535+.022*sin(2.3*i+1))
        lath(m, (-left, .479+.0025*sin(5*i), z), (right, .479+.0025*cos(3*i), z), w, .042, PLANK[(i*3) % 5], (.13+.37*i) % 1, wear=.012, warp=.003, rings=14)
        # Two wooden pegs hold each plank to its bearers.
        for s in (-1, 1):
            q = len(m.points)
            m.profile((.405*s+.01*sin(7*i), .499, z+.02*sin(4*i+s)), [(-.004, .0125, .7), (.003, .0125, .95), (.0055, .009, 1.1), (.0058, .001, 1.05)], "7d5434", 9, caps=False)
            plainly(m, q)
    # A split log to step up on.
    step = []
    for i in range(13):
        t = i/12
        x = -.33+.66*t
        k = 1 if 0 < i < 12 else .95
        row = []
        for j in range(16):
            a = pi+pi*j/15
            r = .125*k*(1+.04*sin(4*a+5*t)+.03*sin(7*a-3*t))
            row.append(m.point((x, .245+r*1.0*sin(a), -.86+r*1.05*cos(a)), paint("7a4c34", .8+.2*(sin(a)+1)+.1*sin(9*a))))
        for u in (.9, .45, 0, -.45, -.9):
            row.append(m.point((x, .25+.002*sin(11*t+u*3), -.86+.128*k*u), paint("cf9f68", 1.0+.05*sin(4*u+2*t))))
        step.append(row)
    q = len(m.points)-13*21
    for a, b in zip(step, step[1:]):
        m.strip(b, a)
    m.cap(step[0])
    m.cap(step[-1][::-1])
    grained(m, q, "board", .62)
    for i, (x, z) in enumerate(((-.2, -.86), (.21, -.85))):
        stone(m, (x, .055, z), (.115, .085, .11), 31+i, 260, moss=.5, square=.4)
    # The lantern hook: a forked twig, tied to the post.
    rod(m, [(.522, 1.12, post_z+.042), (.52, 1.27, post_z+.05), (.512, 1.40, post_z+.12), (.5, 1.42, post_z+.22), (.495, 1.36, post_z+.285), (.495, 1.305, post_z+.27), (.497, 1.30, post_z+.235)],
        (.021, .02, .018, .0155, .013, .011, .008), HAZEL_DARK, .8, 9, rough=.04)
    rod(m, [(.514, 1.38, post_z+.095), (.53, 1.46, post_z+.13), (.55, 1.50, post_z+.14)], (.013, .009, .006), HAZEL_DARK, .2, 8)
    for k, (dx, dy) in enumerate(((.05, .02), (-.02, .06), (.055, .055))):
        plume(m, (.549, 1.49, post_z+.14), (.549+dx, 1.49+dy, post_z+.15+.02*k), .021, LEAF[k], normal=Z)
    wind(m, (.523, 1.16, post_z+.02), Y, .055, 4, .0095)
    wind(m, (.523, 1.255, post_z+.02), Y, .052, 3, .0095)
    # Rope at the foot of both posts, just above the planks.
    wind(m, (-.529, .555, post_z), Y, .045, 4, .012)
    wind(m, (.526, .555, post_z), Y, .043, 4, .012)
    # A coil of rope, wound flat and then up.
    path = []
    turns = 6.4
    for i in range(round(turns*26)+1):
        a = i*tau/26
        t = a/tau
        r = .055+.024*min(t, 3.4)-.022*max(0, t-3.4)
        path.append((-.27+r*cos(a), .512+.021*smooth(3.1, 3.6, t)+.002*sin(3*a), -.32+r*sin(a)))
    a = path[-1]
    path += [add(a, d) for d in ((.02, .004, .018), (.045, .002, .02), (.075, -.012, .01), (.1, -.0215, -.012))]
    cordage(m, path, .0118, ROPE, 8)
    x, y, z = path[-1]
    path = bend([(x-.01, y, z), (x+.05, .512, z-.03), (x+.11, .511, z+.02), (x+.1, .511, z+.09), (x+.045, .512, z+.13)], 6)
    cordage(m, path, .0118, ROPE, 8)
    # A fishing float: cork painted by hand, with a quill through it.
    part = Relief()
    part.profile(O, [(-.047, .004, .8), (-.044, .014, .9), (-.032, .027, .95), (-.012, .036, 1), (.004, .037, 1), (.0075, .038, .86), (.010, .037, 1), (.022, .033, 1), (.036, .02, 1), (.043, .009, .95), (.047, .004, .9)], "ffffff", 20,
                 deform=lambda p, a, i, c: (p, mix(paint("f3ead6"), paint("c8473a"), smooth(4.5, 5.6, i+.25*sin(3*a))) if i < 11 else c))
    part.sweep([((0, -.085, 0), .003, .8), ((0, 0, 0), .0055, 1), ((0, .1, 0), .004, 1.1), ((.002, .118, 0), .0012, 1.1)], "ecdcb8", 7)
    plainly(part, 0)
    clean(part)
    wind(part, (0, -.052, 0), Y, .006, 3, .003, TWINE)
    put(m, part, (.045, .538, -.21), spin(Z, 1.38), spin(Y, .6))
    line = bend([(.12, .505, -.17), (.05, .503, -.09), (-.09, .503, -.1), (-.14, .52, -.18), (-.15, .54, -.24)], 5)
    q = len(m.points)
    m.sweep([(p, .0032, 1) for p in line], TWINE, 5, Y)
    plainly(m, q)
    # Green things where the wood is always damp.
    for s in (-1, 1):
        moss_ring(m, (.528*s, .325, post_z), .046, 16, .034, s)
    moss(m, (-.44, .5, -.63), .07, 9, .024)
    moss(m, (.2, .25, -.93), .05, 7, .022)
    grass(m, ((-.46, -.68), (.47, -.66), (-.4, -.9), (.41, -.88)), .19)
    save(m, "jetty")


def drift(m, points, radii, seed, color=0, flat_=1.0, face=Z, n=16, steps=5, twist=2.0, way="upright", tint=None):
    """A piece of driftwood: silver, furrowed along its length and worn round at both ends."""
    path = bend([(*p, r) for p, r in zip(points, radii)], steps)
    count = len(path)
    first = len(m.points)
    pale, dark, warm = paint(SILVER[color % 2*2]), paint(SILVER[color % 2*2+1]), paint("dcb58c")
    rows = []
    for i, q in enumerate(path):
        p, r = q[:3], q[3]
        t = i/(count-1)
        along = unit(sub(path[min(i+1, count-1)][:3], path[max(i-1, 0)][:3]))
        across = unit(cross(along, face))
        out = cross(across, along)
        row = []
        for j in range(n):
            a = j*tau/n
            b = a+twist*t+seed
            ridge = .5*sin(3*b+seed*3)+.35*sin(5*b-seed*5+2*t)+.3*sin(8*b+seed)
            k = 1+.13*ridge
            u, v = cos(a)*r*k, sin(a)*r*k*flat_
            c = mix(dark, pale, .55+.45*ridge)
            c = mix(c, warm, .28*max(0, sin(4*t+seed*7))*(.5+.5*sin(2*b)))
            c = mul(c, 1-.25*smooth(.5, 1.0, -ridge))
            pt = add(p, mul(across, u), mul(out, v))
            row.append(m.point(pt, tint(pt, c) if tint else c))
        rows.append(row)
    for a, b in zip(rows, rows[1:]):
        m.strip(b, a)
    m.cap(rows[0])
    m.cap(rows[-1][::-1])
    grained(m, first, way, seed)


def driftwood_heron():
    m = Relief()
    stone(m, (0, .07, 0), (.27, .1, .2), 212, 700, moss=.5, square=.35)
    stone(m, (.2, .035, .13), (.11, .065, .09), 214, 300, moss=.4)
    b = Relief()
    # It looks towards +X here, and is turned at the end.
    # The leg it stands on, with a knob for the joint and three toes over the stone.
    drift(b, [(.01, .13, 0), (.012, .2, 0), (.0, .33, 0), (.012, .41, .0), (.004, .5, 0), (-.02, .68, 0)], (.017, .0165, .018, .028, .02, .035), 1.2, 1, n=12)
    for a, long in ((-.55, .12), (.05, .14), (.7, .12), (3.0, .085)):
        c, s = cos(a), sin(a)
        drift(b, [(.0, .175, 0), (.04*c, .172, .04*s), (long*.7*c, .162, long*.7*s), (long*c, .146-.012*(long > .13), long*s)], (.014, .013, .011, .004), a+2, 1, n=9, steps=3, way="board")
    # The other is drawn up under its breast.
    drift(b, [(-.04, .68, .055), (.03, .6, .065), (.11, .565, .06), (.125, .555, .058)], (.032, .022, .02, .016), 3.1, 0, n=12)
    drift(b, [(.115, .575, .058), (.10, .5, .05), (.055, .41, .04), (.045, .385, .038)], (.018, .014, .012, .009), .4, 1, n=10)
    for k in (-1, 0, 1):
        drift(b, [(.047, .395, .038), (.055+.01*k, .345, .038+.018*k), (.035+.012*k, .3, .036+.03*k)], (.009, .008, .003), k+4, 1, n=7, steps=3)
    # Breast and body: one stout, bent root.
    drift(b, [(.225, .955, 0), (.2, .9, 0), (.12, .81, 0), (0, .75, 0), (-.13, .69, 0), (-.27, .62, 0), (-.36, .57, 0)], (.05, .085, .118, .125, .098, .055, .02), .7, 0, n=26, twist=1.0, way="board")
    # Long weathered splints lie over each other as the wing, and run out past the tail.
    for s in (-1, 1):
        for i, (y0, y1, x0, x1, r) in enumerate(((.925, .60, .17, -.43, .040), (.875, .565, .20, -.36, .043), (.82, .545, .19, -.27, .041), (.765, .575, .15, -.17, .036), (.945, .70, .08, -.40, .036))):
            z = (.085, .108, .112, .092, .05)[i]*s
            drift(b, [(x0+.02, y0-.01, z*.75), (x0-.06, y0-.02, z*1.08), ((x0+x1)/2, (y0+y1)/2+.035, z*1.12), (x1+.12, y1+.035, z*.72), (x1, y1-.01, z*.34)], (r*.35, r*.95, r, r*.7, r*.14), i*1.7+s, i, .5, (0, .25, s), 12, twist=.6, way="board")
    # A few splints for a tail.
    for k in range(3):
        drift(b, [(-.22, .65, .022*(k-1)), (-.36, .575-.01*k, .03*(k-1)), (-.485+.03*k, .50-.012*k, .036*(k-1))], (.03, .025, .007), k+.3, k, .5, (0, 1, 0), 10, twist=.4, way="board")
    # Loose slivers hang from its breast, as the long feathers do.
    for k in range(6):
        s = (k % 2)*2-1
        x = .235-.018*k
        drift(b, [(x-.02, .96-.012*k, .025*s), (x+.022, .86-.012*k, .042*s), (x+.004, .755+.02*sin(k*2), .05*s), (x-.02, .695+.03*sin(k*2), .045*s)], (.012, .017, .013, .003), k*1.3, k, .6, (1, 0, .4*s), 8, twist=.5)
    # Its neck is a branch that grew this way, and the head is where it was broken off.
    drift(b, [(.13, .87, 0), (.225, .95, 0), (.285, 1.05, 0), (.27, 1.15, 0), (.20, 1.235, 0), (.165, 1.32, 0), (.195, 1.4, 0), (.245, 1.425, 0)], (.07, .062, .047, .040, .036, .035, .040, .030), 2.2, 0, n=18, twist=2.4)
    drift(b, [(.155, 1.402, 0), (.19, 1.413, 0), (.24, 1.415, 0), (.29, 1.402, 0), (.33, 1.392, 0)], (.022, .042, .045, .033, .021), 1.9, 0, .8, (0, 0, 1), 16, twist=.4, way="board")
    drift(b, [(.30, 1.402, 0), (.37, 1.386, 0), (.46, 1.36, 0), (.545, 1.33, 0)], (.024, .0185, .0115, .003), 5.1, 1, .8, (0, 0, 1), 12, twist=.3, way="board",
          tint=lambda p, c: mix(c, paint("c08a52"), .55))
    drift(b, [(.30, 1.386, 0), (.38, 1.366, 0), (.47, 1.338, 0)], (.017, .011, .003), 2.6, 1, .8, (0, 0, 1), 9, twist=.3, way="board", tint=lambda p, c: mix(c, paint("9d6e44"), .5))
    # Two dark splinters for the crest, that all herons wear.
    for s, up in ((-1, 0), (1, .02)):
        drift(b, [(.235, 1.445, .012*s), (.17, 1.447, .016*s), (.08, 1.415+up, .02*s), (-.035, 1.345+up*1.5, .03*s)], (.008, .014, .011, .003), s+3, 1, .6, (0, 1, 0), 9, twist=.4, way="board", tint=lambda p, c: mix(c, paint("5b5560"), .7))
    # Eyes are small black pebbles in a knot hole.
    q = len(b.points)
    for s in (-1, 1):
        at = (.262, 1.424, .0315*s)
        b.profile(at, [(-.006, .0135, .7), (.002, .0145, 1), (.0045, .0115, 1.05), (.001, .0085, .6)], "d9ab6a", 14, mul(Z, s), caps=False)
        ball(b, add(at, (.0, 0, .001*s)), (.0085, .0085, .0055), "2c2629", 12)
        ball(b, add(at, (.003, .003, .0055*s)), (.002, .002, .0016), "fff4e0", 8)
    plainly(b, q)
    # Pegs and twine show how it was put together.
    wind(b, (-.012, .625, .0), (-.12, 1, 0), .034, 4, .0075, TWINE)
    wind(b, (.262, 1.01, 0), (.52, .85, 0), .0475, 4, .0075, TWINE)
    # A dry strand of bladderwrack was left over its back.
    put(m, b, (0, 0, 0), spin(Y, -.5))
    moss(m, (-.17, .15, .03), .09, 10, .03)
    moss(m, (.12, .13, -.12), .06, 7, .026)
    grass(m, ((-.25, .12), (.29, .02), (-.1, -.2), (.08, .24)), .2)
    save(m, "driftwood_heron")


def reed_plume(m, at, way, size, side, seed=0):
    """The head of common reed: soft, purple brown and hanging to one side."""
    way = unit(way)
    colors = ("93756a", "a98a74", "80635f", "bb9f83")
    path = [add(at, mul(way, size*t), (side*size*.33*t*t, -size*.12*t*t, 0)) for t in (0, .25, .5, .75, 1)]
    m.sweep([(p, .005*(1-.7*i/4), .9) for i, p in enumerate(path)], "a88b62", 5, X)
    for i in range(17):
        t = .06+.9*i/17
        k = min(3, int(t*4))
        root = lerp(path[k], path[k+1], t*4-k)
        a = i*GOLDEN+seed
        long = size*(.40*(1-t*.62))
        tip = add(root, mul(way, long*.62), (long*(.3*cos(a)+side*.42), -long*.12, long*.34*sin(a)))
        plume(m, root, tip, long*.135, colors[i % 4], normal=unit((cos(a), .1, sin(a))), thickness=.6, distant=True)


def cattail_head(m, at, way, size=1.0, seed=0):
    way = unit(way)
    q = len(m.points)
    m.profile(at, [(-.005, .008, .7), (.0, .017, .8), (.007, .0245, .92), (.02, .0275, 1), (.075, .0285, 1.03), (.125, .0275, 1), (.143, .024, .95), (.151, .014, .85), (.153, .005, .8)], "7a4c30", 14, way, deform=lambda p, a, i, c: (p, mul(c, 1+.06*sin(5*a+3*i+seed))))
    # The thin spike of last summer's pollen flowers above it.
    m.profile(at, [(.15, .0045, .9), (.166, .004, .95), (.17, .0085, .95), (.21, .0095, 1.05), (.25, .0065, 1.05), (.275, .001, 1.1)], "cda566", 8, way)
    plainly(m, q)


def reed_screen():
    for part in range(2):
        m = Relief()
        rails = (.2, .62, 1.0)
        for s in (-1, 1):
            x = .2*s
            rod(m, [(x, -.06, -.055), (x+.006*s, .5, -.056), (x-.004, 1.03+.05*s*(1-2*part), -.055)], (.03, .027, .024), HAZEL, .3+.2*s+.1*part, 11, knots=((.45, 1),))
        # Stems in two rows, that close the gaps of each other.
        greens = ("a9ab5c", "8f9f4e", "c3ad66", "b7a05a", "98a456", "cdb673")
        count = 26
        for i in range(count):
            x = -.4+.8*(i+.5)/count
            z = .013*(1 if i % 2 else -1)
            k = i*7+part*31
            tall = 1.09+.075*sin(k*1.7)
            lean = .014*sin(k*2.3)
            headed = i % 13 in ((3, 8), (5, 11))[part]
            plumed = i % 13 in ((0, 6, 10), (2, 8))[part]
            r = .0138+.0018*sin(k)
            q = len(m.points)
            top = 1.1+.12*(.5+.5*sin(k*3.1)) if headed or plumed else tall
            stops = [(-.04, 1.1, .6), (.1, 1.06, .85), (rails[0]+.09, 1.0, .95), (.45-.03*sin(k), .98, 1), (.458-.03*sin(k), 1.16, .82), (.466-.03*sin(k), .98, 1.05), (.80, .93, 1), (.86-.03*cos(k), 1.1, .82), (.87-.03*cos(k), .92, 1.05), (top, .72 if headed or plumed else .85, 1.08)]
            m.sweep([((x+lean*sin(pi*y/1.0)*.8, y, z), r*f, s) for y, f, s in stops], greens[k % 6], 7, X)
            plainly(m, q)
            tip = (x+lean*sin(pi*top)*.8, top, z)
            if headed:
                cattail_head(m, tip, (.05*sin(k), 1, .03), seed=k)
            elif plumed:
                q = len(m.points)
                reed_plume(m, tip, (.12*sin(k), 1, .05), .3, 1 if sin(k*1.3) > 0 else -1, k)
                plainly(m, q)
            else:
                cut_end(m, (tip[0], top-.0005, z), Y, r*.85, "e4cf96")
                q = len(m.points)
                m.profile((tip[0], top, z), [(.0022, r*.42, .5), (.0026, r*.02, .45)], "5a4632", 7, caps=False)
                plainly(m, q)
        # Long leaves, some still upright and some folded over the binding.
        for i in range(11):
            k = i*3+part*17
            x = -.35+.7*((i*.618+part*.3) % 1)
            s = 1 if sin(k*2.1) > 0 else -1
            z = .03 if i % 3 else -.032
            face = Z if z > 0 else mul(Z, -1)
            high = .62+.42*((i*.38) % 1)
            points = [(x, -.02, z*.7), (x+.01*s, high*.5, z*1.15), (x+.03*s, high*.95, z*1.5)]
            points += [(x+.09*s, high*1.12, z*2.1), (x+.17*s, high*1.03, z*2.6), (x+.2*s, high*.9, z*2.7)] if i % 2 else [(x+.055*s, high*1.35, z*1.8)]
            points = [(max(-.42, min(.42, p[0])), *p[1:]) for p in points]
            ribbon(m, points, .0145, ("7c9446", "93a552", "6d8841", "a7a856")[i % 4], face)
        # Withies in front and behind, sewn together through the reeds.
        for row, y in enumerate(rails):
            for z, tone_ in ((.035, "a87a4a"), (-.035, "8f6540")):
                rod(m, [(-.4, y, z), (-.13, y+.007*sin(row*2+part), z), (.14, y-.006, z), (.4, y, z)], (.0125, .0125, .0125, .0125), tone_, .2*row+.3, 8, "board", ends=(False, False), rough=.03)
            for i in range(6):
                x = -.4+.8*(i+.5)/6
                lean = .017*(1 if (i+row) % 2 else -1)
                for d in (-.0065, .0065):
                    path = []
                    for j in range(17):
                        a = j*tau/16
                        c, s = cos(a), sin(a)
                        path.append((x+d+lean*c, y+.0205*c, (.0515*(abs(s)**.6)*(1 if s > 0 else -1))))
                    q = len(m.points)
                    m.sweep([(p, .0062, .92+.14*(j % 2)) for j, p in enumerate(path)], RAFFIA, 6, X)
                    plainly(m, q)
            for s in (-1, 1):
                wind(m, (.2*s, y, -.055), Y, .029, 3, .0075, TWINE)
        for i in range(4):
            q = (-.3+.2*i+.05*part, .05*(-1)**i)
            grass(m, (q,), .19)
        moss(m, (-.2+.4*part, .0, .03), .08, 8, .03)
        save(m, "reed_screen_%d" % part)


def boat(size=1.0, paper="f7f0df", ink="7d6a62", mark="radish", seed=0):
    """A folded paper boat, 0.24 long. Its folds are crisp, so each panel is a sheet of its own."""
    m = Relief()
    half, wide = .12, .044

    def rim(t):
        s = abs(t)
        return (half*t, .018+.038*s**1.35+.0012*sin(9*t+seed), wide*(1-s**1.45))

    def keel(t):
        s = abs(t)
        return (half*t*(.60+.40*s), -.021+.073*s**2.4, .001)

    def crease(base, *cuts):
        shade = 1.0
        for c, w in cuts:
            shade -= .11*exp(-(c/w)**2)
        return tone(base, shade)

    def written(u, v):
        # A line of somebody's handwriting, now and then.
        return paper
    for s in (1, -1):
        flip = s < 0
        # The side, from the keel to the rim.
        def side(u, v, s=s, flip=flip):
            t = (2*v-1)*(-1 if flip else 1)
            a, b = keel(t), rim(t)
            p = lerp(a, b, u)
            belly = .006*sin(pi*u)*(1-abs(t))
            return p[0], p[1], s*(p[2]+belly)
        sheet(m, 7, 22, side, lambda u, v: crease(paper, (v-.5, .012), (u-.0, .1)), False)
        # Its inside.
        def inner(u, v, s=s, flip=flip):
            p = side(u, 1-v)
            return p[0]*.985, p[1]+.0015, p[2]-s*.0022
        sheet(m, 5, 22, inner, lambda u, v: tone(paper, .80+.14*u), False)
        # The brim that is folded up around it, a little proud and slanting to both ends.
        def brim(u, v, s=s, flip=flip):
            t = (2*v-1)*(-1 if flip else 1)
            a, b = keel(t), rim(t)
            low = .40+.12*abs(t)
            p = lerp(a, b, low+(1.02-low)*u)
            return p[0]*1.004, p[1]+.0006, s*(p[2]+.0036+.006*sin(pi*(low+(1-low)*u))*(1-abs(t)))
        sheet(m, 5, 22, brim, lambda u, v: crease(paper, (v-.5, .01), (u, .09), (v-.25-.25*u, .012), (v-.75+.25*u, .012)), False)
        def under(u, v, brim=brim, s=s):
            p = brim(0, v)
            return p[0], p[1], p[2]-s*.0036*(1-u)
        sheet(m, 1, 22, lambda u, v: under(u, v), lambda u, v: tone(paper, .72), False)
        def lip(u, v, brim=brim, s=s):
            p, q = brim(1, v), inner(1, 1-v)
            return lerp(p, q, u)
        sheet(m, 1, 22, lip, lambda u, v: tone(paper, 1.08), False)
        # The peak in its middle: a tall triangle that opens towards its foot.
        def peak(u, v, s=s, flip=flip):
            t = (2*v-1)*(-1 if flip else 1)
            foot = (.060*t, -.012+.024*t*t, .0165*(1-.75*abs(t))+.001)
            p = lerp(foot, (0, .118, .001), u)
            return p[0], p[1], s*(p[2]+.0015*sin(pi*u))
        sheet(m, 12, 16, peak, lambda u, v: crease(paper, (v-.5, .03), (u-.52, .02)), False)
        # What was printed on it.
        q = len(m.points)
        n = unit((0, .13, s))
        m.plane((0, .063, s*.0082), (s, 0, 0), cross(n, (s, 0, 0)))
        if mark == "radish":
            # The packet's radish: a round red root with a white tip and three leaves.
            for a, l in ((pi/2, .017), (pi/2-.62, .014), (pi/2+.62, .014)):
                sprig(m, .0105*cos(a), .004+.0125*sin(a), .0006, a, l*.62, .0046, "7d9a55" if l > .015 else "92ab66", .0011)
            sprig(m, 0, -.0065, .0009, pi/2, .0098, .0096, "c9544c", .0022)
            sprig(m, 0, -.0165, .0009, -pi/2, .0058, .0024, "eee0d0", .0014)
            sprig(m, -.0032, -.0035, .0028, 1.2, .0026, .0014, "e59a8c", .0006)
        elif mark == "letter":
            for k in range(4):
                w = .008+.006*(3-k)*(.8+.2*sin(k*3+seed))*.75
                line = [(-w+2*w*i/18, .022-.0125*k+.0011*sin(i*1.9+k)) for i in range(19)]
                m.sweep([(m.pos(x, y-.012, .0008+.0006*k*0), .00065, 1) for x, y in line], ink, 4, m.n)
        elif mark == "stamp":
            m.plane((0, .05, s*.0102), (s, 0, 0), cross(n, (s, 0, 0)))
            m.block(0, 0, .018, .021, 0, .0009, "7fa3a8", .002)
            sprig(m, 0, .001, .001, pi/2, .0062, .0036, "f3ead6", .0007)
        m.plane()
        # A border of seed packet green along the brim, or a line of ink.
        for k, (c, at) in enumerate((("86a06a", .80),) if mark == "radish" else (("c07a68", .72), ("6f8fa6", .82)) if mark == "stamp" else ((ink, .62),)):
            line = [add(brim(at, .5+(v-.5)*.8), (0, 0, s*.0004)) for v in (i/20 for i in range(21))]
            if mark == "letter":
                line = [add(p, (0, .0009*sin(i*2.3), 0)) for i, p in enumerate(line[3:17])]
            m.sweep([(p, .0013 if mark != "letter" else .0007, 1) for p in line], c, 4, (0, 0, s))
    plainly(m, 0)
    clean(m)
    return m


def paper_boat():
    m = boat()
    save(m, "paper_boat")


def boat_bowl():
    m = Relief()
    # Thrown on a wheel in soft clay: the finger lines still run around it.
    def thrown(p, a, i, c):
        k = 1+.012*sin(2*a+.6)+.006*sin(5*a)
        return (p[0]*k, p[1]+.003*sin(3*a+1)*(p[1] > .04), p[2]*k), mul(c, 1+.03*sin(3*a+i)+.03*sin(i*2.1))
    rows = [(0, .02, .6), (.0, .105, .62), (.004, .118, .8), (.014, .119, .95), (.022, .112, .86), (.03, .125, .92), (.045, .162, .98), (.060, .19, .95), (.075, .211, 1.0), (.09, .226, .97), (.105, .236, 1.02), (.116, .243, 1.04), (.127, .2495, 1.1), (.135, .249, 1.14), (.138, .242, 1.12),
            (.134, .234, 1.0), (.12, .226, .86), (.1, .214, .8), (.075, .19, .76), (.05, .15, .72), (.032, .09, .7), (.028, .03, .7), (.028, .002, .7)]
    q = len(m.points)

    def glaze(p, a, i, c):
        p, c = thrown(p, a, i, c)
        # Slip in cream over the shoulder, with a wavering lower edge.
        k = smooth(9.6, 10.6, i+.45*sin(4*a)+.3*sin(7*a+1))*smooth(16.6, 15.2, i)
        return p, mix(mix(c, paint("ecdcc0", .97+.05*sin(i*1.7)), .9*k), paint("86aaa6", .98+.07*sin(i*2.1)), smooth(15.3, 16.4, i+.3*sin(3*a)))
    m.profile(O, rows, "c4764f", 54, deform=glaze, caps=False)
    plainly(m, q)
    clean(m, q)
    # One thin line of blue below the slip, where the brush was held still.
    q = len(m.points)
    hoop(m, [((.1985*(1+.012*sin(2*a+.6)+.006*sin(5*a))*cos(a), .0655+.003*sin(3*a+1), .1985*(1+.012*sin(2*a+.6)+.006*sin(5*a))*sin(a)), .0032, 1) for a in (k*tau/60 for k in range(60))], "7fa3a4", 6)
    plainly(m, q)
    boats = ((-.085, .060, .055, .3, .16, -.12, "f7f0df", "radish", .96),
             (.095, .064, .075, -.75, -.2, .16, "f1e2c2", "letter", .92),
             (.045, .059, -.095, 2.6, .1, .15, "eef0ea", "stamp", .94),
             (-.092, .084, -.078, 1.35, -.22, -.12, "f6e3d2", "letter", .86),
             (-.02, .074, .118, 1.9, .3, .12, "dfe6cf", "radish", .8),
             (.122, .092, -.03, 1.2, .1, -.3, "f3d9cb", "stamp", .84),
             (.0, .132, -.005, .12, .05, .17, "f9f2e2", "radish", 1.04))
    for i, (x, y, z, turn, nod, roll, paper, mark, size) in enumerate(boats):
        put(m, boat(paper=paper, mark=mark, seed=i), (x, y, z), spin(X, nod), spin(Z, roll), spin(Y, turn), size=size)
    save(m, "boat_bowl")


def pond_steps():
    """A round of oak that stands in the pond. The flat top is at 0.42."""
    m = Relief()
    r0, high = .30, .42

    def outline(a):
        return 1+.022*sin(2*a+.5)+.018*sin(3*a+2)+.012*sin(5*a)

    def bark(u, v):
        a = -v*tau
        y = u*(high-.004)
        flare = .02*smooth(.16, 0, y)*(.6+.4*sin(5*a+1))
        ridge = 1-abs(sin(9*a+2.2*noise.noise((3*cos(a), y*3, 3*sin(a)))))**.6
        chip = noise.noise((cos(a)*4, y*9, sin(a)*4+3))
        k = r0*outline(a)+flare+.016*(1-ridge)+.012*chip-.014*smooth(.975, 1, u)
        return k*cos(a), y, k*sin(a)

    def bark_tint(u, v):
        a = -v*tau
        y = u*high
        ridge = 1-abs(sin(9*a+2.2*noise.noise((3*cos(a), y*3, 3*sin(a)))))**.6
        c = mix(paint("a47a55"), paint("5e4031"), ridge*.9)
        c = mul(c, 1+.12*noise.noise((cos(a)*6, y*11, sin(a)*6)))
        return wet(.315, .03)((cos(a)*r0, y, sin(a)*r0), c)
    def mossy(x, y, z):
        a = atan2(z, x)
        k = noise.noise((cos(a)*1.9+4, y*5, sin(a)*1.9))+.45*noise.noise((cos(a)*6, y*12, sin(a)*6))
        band = 1.05*exp(-((y-.285)/.05)**2)+.35*smooth(.3, .05, y)+.55*smooth(.55, 1, cos(a-2.2))
        return smooth(.42, .7, k+band)*smooth(high, high-.03, y)
    q = len(m.points)
    sheet(m, 30, 110, bark, bark_tint)
    plainly(m, q)
    # Cushions of moss, thickest at the waterline and hanging down where it is wet.
    for i in range(q, len(m.points)):
        x, y, z = m.points[i]
        k = mossy(x, y, z)
        far = sqrt(x*x+z*z)
        lump = .5+.5*noise.noise((x*24, y*24, z*24))
        m.points[i] = (x+x/far*k*(.003+.004*lump), y, z+z/far*k*(.003+.004*lump))
        m.colors[i] = mix(m.colors[i], mul(mix(paint("5d7538"), paint("728c43"), lump), .72+.20*smooth(.05, .33, y)), min(1, k*1.5))
    plainly(m, q)
    # Cushions of moss that have grown together, close along the waterline and fewer where it is always wet.
    spots = [(i*tau/17+.09*sin(i*5.1), .292+.020*sin(i*3.7), .070+.012*sin(i*2.3)) for i in range(17)]
    spots += [(i*tau/11+.2+.12*sin(i*4.1), .205+.030*sin(i*2.7), .066+.012*sin(i*1.9)) for i in range(11)]
    spots += [(i*tau/8+.5+.2*sin(i*3.3), .105+.035*sin(i*2.1), .056+.012*sin(i*2.9)) for i in range(8)]
    spots += [(2.0+.20*i, (.352, .366, .350)[i], .052) for i in range(3)]
    for i, (a, y, size) in enumerate(spots):
        moss_cushion(m, bark, high, a, y, size, i*1.7)
    clean(m, q)
    # The sawn top, worn a little hollow, with a paler ring of sapwood.
    q = len(m.points)

    def top(u, v):
        a = v*tau
        x, y, z = bark(1, v)
        y = high-.012*smooth(.05, 0, u)-.0015*sin(2*a+4*u)*(0 < u < 1)-.003*smooth(.5, 1, u)
        k = 1-u+.022*smooth(0, .04, u)*(1-u)
        return x*k, y, z*k
    sheet(m, 15, 72, top, lambda u, v: mul(mix(paint("a37246"), paint("c99f6c"), smooth(.62, .3, u)), .97-.35*smooth(.06, 0, u)+.04*wander(4*u, 6*v)))
    for i in range(q, len(m.points)):
        x, _, z = m.points[i]
        m.regions[i] = (30+x/.3-.08, z/.3+.05)
    # Turkey tail has found the dry side of it.
    for i, (a, y, w) in enumerate(((.95, .385, .085), (1.23, .362, .072), (.72, .352, .062), (1.02, .335, .055))):
        r = r0*outline(a)+.012

        def shelf(u, v, lift=0, a=a, y=y, w=w, r=r):
            b = (v-.5)*pi*.98
            k = w*u*(1+.06*sin(7*b+i))
            out, side = k*cos(b), k*sin(b)*1.12
            return (r-.012+out)*cos(a)-side*sin(a), y+lift-.10*out+.004*sin(5*b)*u, (r-.012+out)*sin(a)+side*cos(a)

        def zones(u, v):
            band = .5+.5*sin(u*21)
            c = mix(paint("8a6a50"), paint("c9a47c"), band)
            return mix(c, paint("f3e4c8"), smooth(.86, .95, u))
        s0 = len(m.points)
        sheet(m, 12, 18, lambda u, v: shelf(u, v, .012*(1-u)+.004), zones, False)
        sheet(m, 5, 18, lambda u, v: shelf(u, 1-v, -.006*(1-u)), lambda u, v: tone("efe0c4", .84+.1*u), False)
        plainly(m, s0)
    save(m, "pond_steps")


# --- Garden music --------------------------------------------------------------------------

DRUM_Y, DRUM_R = .335, .163


def log_drum():
    """A hollow log with six slit tongues. The top of it is at 0.5."""
    m = Relief()

    def at(x, a, r):
        k = 1+.012*sin(3*x*4+1)+.014*sin(2*a+.8)*(abs(a) > .7)
        return x, DRUM_Y+r*k*cos(a), r*k*sin(a)

    def grid(xs, turns, r, color, inward=False, skip=None, wrap=False):
        rows = [[m.point(at(x, a, r(x, a) if callable(r) else r), color(x, a)) for a in turns] for x in xs]
        for i in range(1, len(xs)):
            for j in range(0 if wrap else 1, len(turns)):
                if skip and skip((xs[i]+xs[i-1])/2, (turns[j]+turns[j-1])/2) and j:
                    continue
                p, q, s, t = rows[i-1][j-1], rows[i-1][j], rows[i][j], rows[i][j-1]
                m.faces += [(p, s, q), (p, t, s)] if inward else [(p, q, s), (p, s, t)]
        return rows
    wide, long = .66, .33
    rim = [.355, .3705, .3725, .3870, .3910, .422, .4530, .4560, .4710, .4730, .492, .5]
    xs = [-x for x in rim[::-1]]+[-long]+[-long+2*long*k/12 for k in range(1, 12)]+[long]+rim
    turns = [-wide+2*wide*k/10 for k in range(11)]+[wide+(tau-2*wide)*k/36 for k in range(1, 36)]

    def skin(x, a):
        band = .372 <= abs(x) <= .4715
        knobby = .005*noise.noise((x*5, cos(a)*2, sin(a)*2))+.0035*sin(7*a+3*sin(5*x))*smooth(.8, 1.4, abs(((a+pi) % tau)-pi))
        return DRUM_R+(0 if band else knobby)-(.006 if abs(x) > .495 else 0)+(.003 if band else 0)

    def wood(x, a):
        # Painted: a broad teal band between two of cream.
        if .3905 <= abs(x) <= .4535:
            return tone("3c7773", .98+.05*sin(5*a))
        if .372 <= abs(x) <= .4715:
            return tone("f2e4c2", .97+.04*sin(4*a+1))
        under = smooth(1.2, 2.2, abs(((a+pi) % tau)-pi))
        c = mix(paint("a8744a"), paint("77503a"), under*.7+.25*(.5+.5*sin(9*a+4*sin(4*x))))
        return mul(c, .8 if abs(x) in (.3705, .4730) else 1.0+.06*sin(13*x))
    q = len(m.points)
    grid(xs, turns, skin, wood, skip=lambda x, a: abs(x) < long and abs(a) < wide, wrap=True)
    grained(m, q, "board", .23)
    # The sawn rims, and the dark inside.
    q = len(m.points)
    around = [i*tau/46 for i in range(46)]
    for s in (-1, 1):
        rims = []
        for k, x, c in ((.965, .5, "d9ab72"), (.93, .503, "e4ba82"), (.86, .503, "cf9c64"), (.80, .5025, "e0b47a"), (.755, .497, "a87448"), (.74, .47, "7a5138"), (.73, .40, "553829"), (.72, .30, "3d2820")):
            rims.append([m.point(at(s*x, a, DRUM_R*k*(1+.02*sin(3*a+1)*(k < .9))), paint(c, 1+.05*sin(5*a))) for a in around])
        for a, b in zip(rims, rims[1:]):
            m.strip(*((a, b) if s > 0 else (b, a)))
        m.cap(rims[-1] if s > 0 else rims[-1][::-1])
    # Below the tongues it is hollow.
    ys = [-wide-.03+(2*wide+.06)*k/8 for k in range(9)]
    grid([-long-.01, 0, long+.01], ys, DRUM_R*.74, lambda x, a: tone("3a2620"))
    edge = [(x, -wide) for x in (-long, 0, long)]+[(long, a) for a in ys[1:-1]]+[(x, wide) for x in (long, 0, -long)]+[(-long, a) for a in ys[1:-1][::-1]]
    upper = [m.point(at(x, a, DRUM_R*1.0), paint("b98556")) for x, a in edge]
    lower = [m.point(at(x, a, DRUM_R*.72), paint("4a3024")) for x, a in edge]
    m.strip(upper, lower)
    plainly(m, q)
    # Six tongues, of three lengths, so that each has a note of its own.
    gap = .009
    cuts = (-.115, .10, -.03)
    for row in range(3):
        a0, a1 = -wide+2*wide*row/3, -wide+2*wide*(row+1)/3
        for s in (-1, 1):
            x0, x1 = (-long+.0, cuts[row]-gap/2) if s < 0 else (cuts[row]+gap/2, long)
            q = len(m.points)
            sides = [a0+gap/2/DRUM_R, a1-gap/2/DRUM_R]
            e = .006/DRUM_R
            spread = [sides[0], sides[0]+e]+[sides[0]+e+(sides[1]-sides[0]-2*e)*k/6 for k in range(1, 6)]+[sides[1]-e, sides[1]]
            stops = [x0, x0+.006]+[x0+.006+(x1-x0-.012)*k/9 for k in range(1, 9)]+[x1-.006, x1]
            color = ("c4935f", "b98452", "cfa06c", "c08c58", "ca9a66", "b5804e")[row*2+(s > 0)]
            rows = []
            for i, x in enumerate(stops):
                line = []
                for j, a in enumerate(spread):
                    rim = i in (0, len(stops)-1) or j in (0, len(spread)-1)
                    # The free end is worn hollow where the mallets fall.
                    free = (x-x0)/(x1-x0) if s < 0 else (x1-x)/(x1-x0)
                    dent = .003*smooth(.55, .8, free)*smooth(1.0, .85, free)
                    line.append(m.point(at(x, a, DRUM_R+.0035-(.006 if rim else 0)-dent), paint(color, .84 if rim else 1.02+.04*sin(9*x+row)-.0*dent)))
                rows.append(line)
            foot = [[m.point(at(x, a, DRUM_R-.022), paint(color, .55)) for a in (spread[0], spread[-1])] for x in stops]
            for i in range(1, len(stops)):
                for j in range(1, len(spread)):
                    p, b, c, d = rows[i-1][j-1], rows[i-1][j], rows[i][j], rows[i][j-1]
                    m.faces += [(p, b, c), (p, c, d)]
                p, b, c, d = rows[i-1][0], rows[i][0], foot[i][0], foot[i-1][0]
                m.faces += [(p, b, c), (p, c, d)]
                p, b, c, d = rows[i-1][-1], rows[i][-1], foot[i][1], foot[i-1][1]
                m.faces += [(p, c, b), (p, d, c)]
            for i, sign in ((0, 1), (-1, -1)):
                line = rows[i]
                for j in range(1, len(line)):
                    t0, t1 = (j-1)/(len(line)-1), j/(len(line)-1)
                    u = m.point(lerp(m.points[foot[i][0]], m.points[foot[i][1]], t0), paint(color, .55))
                    v = m.point(lerp(m.points[foot[i][0]], m.points[foot[i][1]], t1), paint(color, .55))
                    m.faces += [(line[j-1], u, line[j]), (line[j], u, v)] if sign > 0 else [(line[j-1], line[j], u), (line[j], v, u)]
            grained(m, q, "board", (.17+.29*(row*2+(s > 0))) % 1)
    # Diamonds cut through the painted bands.
    q = len(m.points)
    for s in (-1, 1):
        for i in range(17):
            a = i*tau/17
            n = (0, cos(a), sin(a))
            m.plane(at(.422*s, a, DRUM_R+.0025), X, cross(n, X))
            sprig(m, 0, 0, 0, 0, .0165, .0105, ("f7ead0", "f0b93e")[i % 2], .0045)
    m.plane()
    plainly(m, q)
    # It lies in two cradles of bent hazel, each on two splayed legs.
    for s in (-1, 1):
        x = .30*s
        arc = [(x+.004*sin(3*a), DRUM_Y-(DRUM_R+.0205)*cos(a), (DRUM_R+.0205)*sin(a)) for a in (-1.55, -1.25, -.8, -.4, 0, .4, .8, 1.25, 1.55)]
        rod(m, arc, (.013, .018, .021, .022, .023, .022, .021, .018, .013), HAZEL_DARK, .4+.2*s, 10, steps=3)
        for t in (-1, 1):
            rod(m, [(x+.035*s, -.015, .262*t), (x+.018*s, .09, .205*t), (x+.004*s, .185, .142*t), (x, .235, .108*t)], (.029, .026, .024, .018), HAZEL, .3+.13*s+.31*t, 11, knots=((.35, 1+s),), ends=(True, False))
            wind(m, (x+.004*s, .180, .150*t), (.1*s, .62, .5*-t), .0275, 5, .0085)
    rod(m, [(-.37, .122, 0), (0, .117, .006), (.37, .122, 0)], (.02, .022, .02), HAZEL, .55, 10, "board")
    for s in (-1, 1):
        lashing(m, (.30*s, .137, 0), X, Z, .037, .04, .0085, 2)
    # Loops of leather for the mallets.
    for x in (-.375, -.215, .215, .375):
        q = len(m.points)
        rows = []
        for i in range(21):
            a = pi+.5+(tau-1.0)*i/20
            c = (x, DRUM_Y+.018+.0185*sin(a)*1.05, .2075+.0185*cos(a)*1.45-.004)
            out = unit((0, sin(a), cos(a)))
            rows.append([m.point(add(c, (u*.0095, 0, 0), mul(out, v)), paint("8c5a3c", k)) for u, v, k in ((-1, -.0022, .7), (1, -.0022, .7), (1, .0022, 1.08), (-1, .0022, 1.02))])
        for a, b in zip(rows, rows[1:]):
            m.strip(b, a)
        m.cap(rows[0])
        m.cap(rows[-1][::-1])
        ball(m, (x, DRUM_Y+.0405, .172), (.0075, .0075, .006), "d9b06c", 10)
        ball(m, (x, DRUM_Y-.004, .172), (.0075, .0075, .006), "d9b06c", 10)
        plainly(m, q)
    moss(m, (-.36, .0, .25), .05, 6, .024)
    grass(m, ((.38, -.27), (-.37, -.25)), .15)
    save(m, "log_drum")

    m = Relief()
    rod(m, [(.004, 0, 0), (.1, .001, 0), (.2, -.001, 0), (.335, 0, 0)], (.0115, .0105, .0095, .009), "c99a66", .3, 10, "board", rough=.03)
    q = len(m.points)
    m.profile(O, [(-.002, .004, .8), (0, .0115, .95), (.008, .0142, 1.05), (.018, .0135, 1), (.024, .0115, .85)], "a5653f", 12, X, ref=Y)
    wind(m, (.066, 0, 0), X, .0105, 7, .0042, TWINE, 1.8)
    # The head: felt, drawn together with thread at both ends.
    def felt(p, a, i, c):
        k = 1+.05*abs(sin(4*a))*(i in (3, 4, 7, 8))+.02*noise.noise((cos(a)*3, i, sin(a)*3))
        return (p[0], p[1]*k, p[2]*k), mul(c, 1-.12*(1-abs(sin(4*a)))*(i in (1, 2, 3, 8, 9, 10))+.06*noise.noise((cos(a)*5, i*.9, sin(a)*5)))
    m.profile(O, [(.282, .0105, .8), (.286, .0165, .95), (.293, .0245, .98), (.302, .031, 1), (.313, .0345, 1.02), (.325, .0355, 1.03), (.337, .034, 1.02), (.347, .0295, 1), (.354, .022, .98), (.358, .012, .9), (.3585, .002, .8)], "d3695a", 26, X, ref=Y, deform=felt)
    wind(m, (.283, 0, 0), X, .0105, 3, .0036, "f0dfb8", 1.7)
    plainly(m, q)
    clean(m, q)
    save(m, "log_drum_mallet")


def carved_acorn(m, at, r, seed=0):
    """An acorn cut from a block, that sits in its cup with the point up. It is 3.1 r high."""
    q = len(m.points)

    def scales(p, a, i, c):
        x, y, z = p[0]-at[0], p[1]-at[1], p[2]-at[2]
        h = y/r
        k = 0
        if .25 < h < 1.45:
            row = (h-.2)*5.2
            k = max(0, cos(9*a+pi*int(row)))**.6*(1-(row % 1))**.7
        f = 1+.075*k
        return (at[0]+x*f, p[1], at[2]+z*f), mul(c, .82+.3*k if .25 < h < 1.45 else 1)
    cup = [(0, .55, .6), (.02, .72, .8), (.12, .80, .85), (.2, .7, .75)]+[(.25+1.15*k/22, .74+.36*sin(min(1, k/15)*pi/2), 1) for k in range(23)]+[(1.44, 1.06, 1.05), (1.45, .98, .8), (1.40, .93, .6)]
    m.profile(at, [(h*r, w*r, s) for h, w, s in cup], "8a5a3a", 36, deform=scales, caps=False)
    nut = [(1.36, .93, .7), (1.5, .96, .92), (1.75, .955, 1), (2.0, .90, 1.02), (2.3, .77, 1.02), (2.55, .57, 1.03), (2.74, .35, 1.03), (2.84, .19, .98), (2.90, .12, .9), (3.0, .085, 1), (3.1, .02, 1.05)]
    s0 = len(m.points)
    m.profile(at, [(h*r, w*r, s) for h, w, s in nut], "c2894f", 24)
    grained(m, s0, "upright", (.3+seed*.37) % 1)
    for i in range(q, s0):
        m.regions[i] = (0, 0)


def key_spot(i):
    """The middle of a key, and its share of the full length."""
    return -.9275+.265*i, .58+.42*i/7


def acorn_xylophone():
    m = Relief()

    def rail(x):
        return .118+.079*(x+.9275)/1.855
    # Low enough to walk onto: split rails that lie on the ground, and nothing that is higher than the bars.
    for s in (-1, 1):
        lath(m, (-1.10, .0165, s*rail(-1.10)), (1.10, .0165, s*rail(1.10)), .052, .031, HAZEL, .35+.2*s, rings=26, wear=.012, warp=.001)
        # The rope that carries the bars passes the pegs on alternate sides.
        path = []
        for i in range(8*8+1):
            t = i/64
            x = -1.06+2.12*t
            path.append((x, .0405, s*rail(x)+.0110*cos((x+1.06)/.265*pi)))
        cordage(m, path, .0100, ROPE, 8)
        for i in range(9):
            x = -1.06+.265*i
            z = s*rail(x)
            q = len(m.points)
            m.profile((x, 0, z-.0085*(-1)**i), [(.02, .0080, .7), (.05, .0080, .95), (.074, .0080, 1), (.080, .0060, 1.08), (.0815, .001, 1.05)], "d9ae78", 10)
            plainly(m, q)
    # Split logs under both ends. Each runs out into a carved acorn, that lies on its side.
    ends = ((-1.115, .195), (1.115, .285))
    for x, half in ends:
        lath(m, (x, .024, -half), (x, .024, half), .115, .052, OAKY, .3+.2*x, way="lengthwise", rings=14, wear=.022, warp=.002)
        for s in (-1, 1):
            part = Relief()
            carved_acorn(part, O, .036, half+s)
            put(m, part, (x, .040, s*(half-.012)), spin(X, s*pi/2))
    # A middle foot keeps the rails from bending when somebody walks over them.
    lath(m, (.0, .006, -.24), (.0, .006, .24), .09, .016, OAKY, .7, way="lengthwise", rings=9, wear=.007, warp=.001)
    # Leaves carved on the outer face of the end logs.
    for s, half in ((-1, .195), (1, .285)):
        q = len(m.points)
        m.plane((s*(1.115+.0575), .025, 0), (0, 0, -s), Y)
        for k in range(5):
            x = (k-2)*half*.34
            sprig(m, x, .0015*(-1)**k, -.001, .35*(-1)**k, half*.13, .0095, ("e6c891", "d9b67c")[k % 2], .005)
        m.plane()
        plainly(m, q)
    grass(m, ((-.98, .27), (.72, -.37), (.98, .37)), .09)
    save(m, "acorn_xylophone")

    m = Relief()
    pale = "ead9b8"
    # Hollowed underneath, as real keys are tuned.
    first = len(m.points)
    lath(m, (0, 0, -.35), (0, 0, .35), .24, .05, pale, .46, way="lengthwise", rings=21, wear=.013, warp=.0)
    for i in range(first, len(m.points)):
        x, y, z = m.points[i]
        if y < 0:
            m.points[i] = (x, y+.017*smooth(.13, .02, abs(z)), z)
        elif abs(x) < .1:
            m.points[i] = (x, y+.0022*(1-(x/.1)**2)-.0012, z)
    # Twine over the places where a key does not ring, through two holes.
    q = len(m.points)
    for s in (-1, 1):
        z = .196*s
        for x in (-.052, .052):
            m.profile((x, .0245, z), [(0, .0125, .75), (.0012, .0115, .8), (.0012, .001, .7)], "7d6148", 12, caps=False)
        for d in (-.0042, .0042):
            path = [(-.054, .021, z+d), (-.048, .0275, z+d), (-.02, .0288, z+d*1.1), (.02, .0288, z+d*1.1), (.048, .0275, z+d), (.054, .021, z+d)]
            m.sweep([(p, .0036, .95+.08*(i % 2)) for i, p in enumerate(bend(path, 4))], "f2e6c8", 6, Y)
        # A chip-carved leaf towards each end.
    for s in (-1, 1):
        flat(m, .0245)
        for k in (-1, 0, 1):
            sprig(m, .021*k, s*(.285-.006*abs(k)), 0, s*pi/2-.5*k*s, .021, .0072, "b99a72", .0022)
        m.plane()
    plainly(m, q)
    save(m, "acorn_xylophone_key")


OAKY = "a06c43"
GOURD_HOOKS = ((-.115, 1.143, 0), (.135, 1.163, 0), (.365, 1.10, 0))


def gourd(m, path, base, bands, seed):
    """A dried gourd. "path" has rows of a point and a radius, "bands" say what is painted where, for a share from top to bottom."""
    rows = bend([(*p, r) for p, r in path], 7)
    count = len(rows)
    n = 44

    def dry(p, a, i, c):
        t = i/(count-1)
        spot = noise.noise((cos(a)*1.8+seed, t*5, sin(a)*1.8))
        c = mix(paint(base), paint("a87a48"), .5*smooth(.0, .5, spot)+.25*smooth(.25, 0, t))
        c = mix(c, paint("f4e2b4"), .4*smooth(.1, .5, -spot))
        for t0, t1, color, kind, reps in bands:
            if kind == "band":
                half = max((t1-t0)/2, .9/count)
                c = mix(c, paint(color), .93*smooth(half+.006, half-.006, abs(t-(t0+t1)/2)))
        return p, mul(c, (1.02+.04*sin(4*a+seed))*1.12)
    m.sweep([(r[:3], max(r[3], .0008), 1) for r in rows], "ffffff", n, Z, deform=dry)

    def on_skin(t, a):
        k = min(count-2, int(t*(count-1)))
        u, v = rows[k], rows[k+1]
        x, y, z, r_ = lerp(u, v, t*(count-1)-k)
        far = sqrt((v[1]-u[1])**2+(v[3]-u[3])**2)
        out, up = (u[1]-v[1])/far, (v[3]-u[3])/far
        n = (cos(a)*out, up, sin(a)*out)
        across = (sin(a), 0, -cos(a))
        m.plane((x+r_*cos(a), y, z+r_*sin(a)), across, cross(n, across))
        return far*(count-1), r_
    # The marks were put on with a brush, thick enough to feel.
    for t0, t1, color, kind, reps in bands:
        if kind == "band":
            continue
        for i in range(reps):
            a = (i+.5)*tau/reps+.05*sin(i*5+seed)
            long, r_ = on_skin((t0+t1)/2, a)
            high, wide = long*(t1-t0)/2, pi*r_/reps
            if kind == "teeth":
                sprig(m, 0, 0, -.0005, -pi/2, high*1.05, wide*.70, color, .0046)
            elif kind == "wave":
                sprig(m, 0, 0, -.0003, .62*(-1)**i, wide*.86, high*.40, color, .0050)
            else:
                sprig(m, 0, 0, -.0006, 0, min(high, wide*.55), min(high, wide*.55), color, .0036)
    m.plane()


def gourd_rattles():
    m = Relief()
    # A bough with a good bend in it, on a cross of roots.
    rod(m, [(-.31, .02, 0), (-.325, .3, .01), (-.30, .62, -.01), (-.275, .9, 0), (-.20, 1.1, 0), (-.06, 1.182, .004), (.13, 1.198, 0), (.3, 1.16, 0), (.42, 1.105, 0), (.455, 1.11, 0)],
        (.056, .043, .038, .035, .032, .028, .025, .021, .0165, .011), "8c6144", .37, 14, knots=((.27, 1), (.42, 3.4), (.7, 2)), rough=.05)
    rod(m, [(-.285, .80, 0), (-.36, .95, .03), (-.38, 1.08, .045), (-.42, 1.2, .05)], (.026, .019, .014, .007), "8c6144", .62, 10)
    rod(m, [(.02, 1.19, 0), (.06, 1.24, -.03), (.13, 1.275, -.04)], (.016, .011, .006), "8c6144", .8, 8)
    for a, long in ((.15, .30), (1.75, .20), (2.95, .15), (4.5, .21)):
        c, s = cos(a), sin(a)
        rod(m, [(-.31+.01*c, .13, .01*s), (-.31+.07*c, .058, .07*s), (-.31+long*.65*c, .024, long*.65*s), (-.31+long*c, .002, long*s)], (.032, .034, .024, .009), "7d553c", a % 1, 11, "board", ends=(False, False))
    for i, (x, z, k) in enumerate(((-.16, .12, .062), (-.40, .14, .052), (-.23, -.15, .056), (.0, .055, .038))):
        rock(m, (x, k*.42, z), (k*1.15, k*.72, k), 540+i, spin(Y, i), triangles=150, moss=.4)
    # A turn of twine on the bough for each gourd, in a shallow notch.
    for i, (x, y, z) in enumerate(GOURD_HOOKS):
        t = (.028, .025, .0185)[i]
        wind(m, (x, y+t+.004, z), (1, (.35, -.05, -.4)[i], .06), t, 3, .0068, TWINE, 1.7)
    q = len(m.points)
    for x, y, z, dx, dy in ((-.42, 1.2, .05, -.02, .07), (-.40, 1.14, .05, -.075, .03), (-.385, 1.1, .045, .06, .045), (.13, 1.275, -.04, .07, .03), (.10, 1.262, -.035, .01, .065), (.455, 1.11, 0, .055, .03)):
        blade(m, (x, y, z), (x+dx*1.25, y+dy*1.25, z+.03), .024, LEAF[int(abs(dx)*100) % 3], up=Z, curl=.12, fold=.2, veins=4, teeth=.1, rows=8, columns=6)
    plainly(m, q)
    moss(m, (-.33, .03, .07), .08, 9, .028)
    grass(m, ((-.44, .02), (-.2, -.2), (-.1, .16)), .17)
    save(m, "gourd_rattles")
    shapes = (
        # A bottle gourd with a waist.
        (.10, [((0, -.098, 0), .008), ((.002, -.112, 0), .017), ((.003, -.14, 0), .034), ((.002, -.175, 0), .047), ((0, -.21, 0), .043), ((-.001, -.24, 0), .036), ((0, -.268, 0), .050), ((0, -.31, 0), .085), ((0, -.355, 0), .102), ((0, -.40, 0), .099), ((0, -.44, 0), .072), ((0, -.458, 0), .035), ((0, -.462, 0), .004)], "e3bd7c",
         ((.24, .27, "fbeecb", "band", 1), (.285, .345, "b83a33", "band", 1), (.36, .39, "fbeecb", "band", 1), (.55, .575, "fbeecb", "band", 1), (.59, .79, "b83a33", "band", 1), (.61, .77, "fbeecb", "wave", 12), (.805, .83, "fbeecb", "band", 1))),
        # A small round one.
        (.17, [((0, -.168, 0), .007), ((.0, -.182, 0), .013), ((.001, -.196, 0), .026), ((0, -.215, 0), .052), ((0, -.245, 0), .076), ((0, -.283, 0), .084), ((0, -.32, 0), .074), ((0, -.345, 0), .048), ((0, -.356, 0), .02), ((0, -.358, 0), .003)], "d9a660",
         ((.36, .385, "b83a33", "band", 1), (.40, .62, "fbeecb", "band", 1), (.43, .59, "b83a33", "teeth", 13), (.635, .66, "b83a33", "band", 1), (.72, .78, "fbeecb", "dots", 11))),
        # One with a long, bent neck.
        (.06, [((0, -.058, 0), .007), ((.004, -.075, 0), .014), ((.012, -.11, 0), .0185), ((.021, -.16, 0), .0195), ((.024, -.215, 0), .022), ((.018, -.265, 0), .031), ((.006, -.31, 0), .055), ((0, -.355, 0), .078), ((0, -.40, 0), .080), ((0, -.44, 0), .058), ((0, -.458, 0), .028), ((0, -.462, 0), .003)], "e6c98e",
         ((.14, .165, "b83a33", "band", 1), (.19, .215, "fbeecb", "band", 1), (.24, .265, "b83a33", "band", 1), (.55, .575, "fbeecb", "band", 1), (.60, 1.0, "b83a33", "band", 1), (.63, .70, "fbeecb", "dots", 12), (.73, .84, "fbeecb", "teeth", 12))))
    for i, (drop, path, base, bands) in enumerate(shapes):
        m = Relief()
        cordage(m, [(0, .006, 0), (.001, -drop*.5, 0), (0, -drop-.008, 0)] if drop < .08 else [(0, .006, 0), (.001, -drop*.33, 0), (-.001, -drop*.66, 0), (0, -drop-.008, 0)], .0052, TWINE, 7)
        gourd(m, path, base, bands, i*3+1)
        # Its dried stalk, with the twine tied under a knot.
        top = path[0][0]
        rod(m, [add(top, (0, -.008, 0)), add(top, (.002, .008, 0)), add(top, (.010, .022, .004))], (.0085, .0065, .0055), "7a5a3a", .4, 8, None)
        wind(m, add(top, (.001, .004, 0)), Y, .0065, 3, .0035, TWINE)
        plainly(m, 0)
        clean(m)
        save(m, "gourd_rattle_%d" % i)


def reed_pipes():
    m = Relief()
    tops, spread = 1.13, .098
    lengths = [.90-.075*i-.004*i*i*.5 for i in range(7)]
    greens = ("b99c5c", "a58a4a", "bfa468", "a99a54", "b5965a", "a3834a", "b89e62")
    for i, long in enumerate(lengths):
        x, r = (i-3)*spread, .0455-.0017*i
        top = tops+.02*sin(i*2.1)+.012*(3-abs(i-3))
        low = top-long
        q = len(m.points)
        rows = [(low, r*.90, .72), (low+.004, r*.985, .9), (low+.012, r, .96)]
        knots = [low+long*k for k in ((.2, .56) if i < 4 else (.35,))]
        for y in knots:
            rows += [(y-.05, r*.985, 1), (y-.012, r*.97, .97), (y-.005, r*1.045, .84), (y, r*1.075, 1.08), (y+.005, r*1.03, .8), (y+.014, r*.965, .98)]
        rows += [(top-.08, r*.98, 1.03), (top-.006, r*.985, 1.05), (top, r*.95, 1.16), (top-.001, r*.80, 1.05), (top-.01, r*.76, .6), (top-.09, r*.74, .34), (top-.09, .001, .3)]
        # Dry reed is streaked, and darker where it was burnt to tune it.
        m.profile((x, 0, 0), rows, greens[i], 22, caps=False,
                  deform=lambda p, a, k, c, i=i: (p, mul(mix(c, paint("93823f"), .28*smooth(.2, .9, sin(5*a+i)+.4*sin(11*a))), 1+.04*sin(9*a+i))))
        m.cap([m.point((x+r*.9*cos(-b*tau/16), low, r*.9*sin(-b*tau/16)), paint(greens[i], .6)) for b in range(16)][::-1])
        plainly(m, q)
        clean(m, q)
        # Colored cord, wound on below the mouth and again at the foot.
        for y, turns, k in ((1.062, 4, i), (low+.052, 4, i+1)):
            if y > .7 and y < .9:
                continue
            q = len(m.points)
            thick = .0062
            rows = [(-turns*thick, r*.97, .7)]
            for j in range(turns):
                c = (2*j+1-turns)*thick
                rows += [(c-thick*.62, r*1.0+thick*.95, .93), (c+thick*.10, r*1.0+thick*1.45, 1.06), (c+thick*.96, r*1.0+thick*.35, .66)]
            rows += [(turns*thick, r*.97, .7)]
            m.profile((x, y, 0), rows, ("3c7773", "f0b93e", "b83a33")[k % 3], 18, caps=False)
            plainly(m, q)
            clean(m, q)
    # Two bindings: a split withy in front and one behind, sewn on around every reed.
    for row, (y, half) in enumerate(((1.0, .375), (.80, .375))):
        for z, k in ((.054, 1), (-.056, .85)):
            lath(m, (-half, y+.004, z), (half, y-.004, z), .036, .013, (HAZEL, "8c6144")[row], .3+.2*k, up=mul(Z, 1 if z > 0 else -1), rings=12, wear=.005, warp=.002)
        for i in range(8):
            x = (i-3.5)*spread
            for lean in (-1, 1):
                path = []
                for j in range(17):
                    a = j*tau/16
                    path.append((x+.012*lean*cos(a), y+.0235*cos(a), -.001+.0645*abs(sin(a))**.35*(1 if sin(a) > 0 else -1)))
                q = len(m.points)
                m.sweep([(p, .0052, .92+.14*(j % 2)) for j, p in enumerate(path)], ("c9634c", RAFFIA)[row], 6, X)
                plainly(m, q)
    # The stand is one forked branch, peeled, with a few cuts to please the hand.
    rod(m, [(.0, .03, -.09), (-.012, .2, -.088), (.006, .34, -.092), (.002, .44, -.095)], (.052, .042, .041, .046), "b5835a", .43, 16, rough=.03, knots=((.55, 1),))
    for s in (-1, 1):
        rod(m, [(.0+.006*s, .40, -.094), (.075*s, .52, -.096), (.185*s, .66, -.095), (.262*s, .82, -.092), (.29*s, 1.0, -.09), (.315*s, 1.085, -.092), (.35*s, 1.115, -.094)], (.036, .034, .030, .027, .023, .0185, .013), "b5835a", .5+.2*s, 12, rough=.035, knots=((.6, 1+s),))
        for y in (1.0, .80):
            x = .29 if y > .9 else .254
            wind(m, (x*s, y, -.080), (.12*s, 1, 0), .035, 4, .008, ROPE)
    for y, r, c in ((.115, .0475, "b9503c"), (.137, .0465, "efe0bf"), (.31, .0425, "efe0bf"), (.332, .0432, "3f7a70")):
        q = len(m.points)
        m.profile((-.008+.006*smooth(.2, .34, y), y, -.0895), [(-.0085, r-.001, .8), (-.006, r+.0025, .98), (.006, r+.0025, 1.05), (.0085, r-.001, .9)], c, 22, caps=False)
        plainly(m, q)
    q = len(m.points)
    m.plane((-.01, .222, -.0455), X, Y)
    for k in range(4):
        for s in (-1, 1):
            sprig(m, .0125*s, -.045+.03*k, -.003, pi/2-.75*s, .0165, .0065, "e8cfa0", .0055)
    m.plane()
    plainly(m, q)
    # A foot sawn from a branch, with bark on it.
    q = len(m.points)
    m.profile((0, 0, -.045), [(-.01, .205, .6), (.008, .214, .85), (.03, .211, 1), (.052, .206, 1), (.06, .198, .9)], "7a553d", 40, caps=False,
              deform=lambda p, a, i, c: ((p[0]*(1+.03*sin(3*a)+.018*sin(8*a)), p[1], -.045+(p[2]+.045)*(1+.03*sin(3*a)+.018*sin(8*a))), mul(c, 1+.12*sin(8*a+1))))
    m.mark("log_bark", q)
    q = len(m.points)

    def face(u, v):
        a = v*tau
        k = .199*(1+.03*sin(3*a)+.018*sin(8*a))*(1-u)
        return k*cos(a), .060+.004*smooth(0, .06, u), -.045-k*sin(a)
    sheet(m, 9, 48, face, lambda u, v: tone("b98a58", .78+.24*smooth(0, .1, u)))
    for i in range(q, len(m.points)):
        x, _, z = m.points[i]
        m.regions[i] = (30+x/.2-.09, (z+.045)/.2+.04)
    for a in (.5, 2.2, 3.9):
        rod(m, [(.05*cos(a), .058, -.09+.05*sin(a)), (.028*cos(a), .1, -.09+.028*sin(a))], (.014, .008), "b5835a", a % 1, 8, None, ends=(False, False))
    moss(m, (-.12, .06, .04), .07, 9, .026)
    moss(m, (.15, .03, -.13), .07, 8, .026)
    grass(m, ((.2, .05), (-.2, -.12), (-.13, .13)), .17)
    save(m, "reed_pipes")


MUSIC = (log_drum, acorn_xylophone, gourd_rattles, reed_pipes)

# --- Camp-out ------------------------------------------------------------------------------

RHUBARB, RHUBARB_GREEN = "c4595c", ("6b9145", "7da04e", "5f8340", "86a854")


def tent_side(h, side=1):
    """The outline of the tent, bowed a little as bent hazel is. 0 is the ground and 1 is the ridge."""
    k = min(max(h, 0), 1.04)
    return side*.87*(1-k**1.38), 1.67*k**.93+min(h, 0)*1.67


def big_leaf(m, place, long, half, color, seed, back=True):
    """A leaf of rhubarb, grown as big as a door: heart-shaped, with a waved edge, blisters and stout ribs.
    "place" says where a spot across and along the leaf is, and how far it stands out from there."""
    base = paint(color)

    def ease(t):
        # More rows where the leaf rounds off at both ends.
        return .72*(.5-.5*cos(pi*t))+.28*t

    def surface(s, t):
        w = half*1.52*(t+.03)**.36*(1-t*.985)**.50*(1+.045*sin(17*t+seed+(2 if s > 0 else 0))*abs(s))
        x, y = w*s, long*(t-.17*abs(s)**1.3*(1-t)**3.2)
        blister = .5+.5*noise.noise((x*11+seed, y*11, seed))
        wave = abs(s)**2.5*(.036*sin(19*t+seed*2+(1.4 if s > 0 else 0))+.010)
        # Each half swells between the ribs, which lie in furrows.
        rib = max(0, cos(tau*(4.6*(t-.30*abs(s))+.1*(s > 0))))**4*smooth(.02, .2, abs(s))
        return x, y, .014*blister*(1-abs(s)**4)+wave+.030*sin(pi*abs(s))*.6-.010*rib

    def shade(t, v):
        s = 2*v-1
        x, y, _ = surface(s, t)
        rib = max(0, cos(tau*(4.6*(t-.30*abs(s))+.1*(s > 0))))**4
        return mul(base, .93+.13*t+.10*noise.noise((x*5+seed, y*5, 1))-.10*rib+.07*smooth(.7, 1, abs(s)))
    q = len(m.points)
    sheet(m, 18, 14, lambda t, v: place(*surface(2*v-1, ease(t))), lambda t, v: shade(ease(t), v), False)
    under = lambda t, v: (lambda x, y, o: place(x, y, o-.008))(*surface(1-2*v, ease(t)))
    if back:
        sheet(m, 9, 7, under, lambda t, v: mul(shade(ease(t), 1-v), .82), False)

    def vein(stops, r0, r1, c0, c1, n):
        path = []
        for s, t in stops:
            x, y, o = surface(s, t)
            path.append(place(x, y, o+.004))
        count = len(path)-1
        m.sweep([(p, r0+(r1-r0)*i/count, 1) for i, p in enumerate(path)], "ffffff", n, Y if abs(unit(sub(path[1], path[0]))[1]) < .8 else X,
                deform=lambda p, a, i, c: (p, mix(paint(c0), paint(c1), smooth(0, .8, i/count))), caps=False)
    vein([(0, .0), (0, .12), (0, .3), (0, .5), (0, .7), (0, .86), (0, .97)], .0165, .004, "cf6f74", "c6d58e", 7)
    for k in range(6):
        for side in (-1, 1):
            t = .03+.135*k+(.02 if side > 0 else 0)
            far = .92-.05*(k % 2)
            stops = [(side*far*g, t+(.33*far*g if k else .16*far*g)*(1-t*.55)+.03*g*g) for g in (0, .28, .56, .8, 1)]
            vein(stops, .0078-.0005*k, .0022, "cfa488" if k < 2 else "bccd86", "b4c97c", 3)
    plainly(m, q)
    clean(m, q)


def leaf_tent():
    m = Relief()
    slope = 1.93

    def on_side(side, z0, h0, turn, layer, lift=0.0, long=1.0):
        c, s = cos(turn), sin(turn)

        def place(x, y, out):
            z = z0+x*c+y*s
            h = h0-(y*c-x*s)/slope
            a, b = tent_side(h-.01, side), tent_side(h+.01, side)
            ax, ay = b[0]-a[0], b[1]-a[1]
            far = sqrt(ax*ax+ay*ay) or 1
            n = (side*abs(ay)/far, abs(ax)/far)
            px, py = tent_side(h, side)
            o = out+layer+lift*smooth(.35, 1, y/long)
            if h < 0:
                # What is longer than the slope lies out over the grass.
                return px+side*(o*.5), max(.012+out*.35, .02+.05*h+o*.35), z
            return px+n[0]*o, max(.012, py+n[1]*o), z
        # Across times down has to point out on both sides.
        return place if side > 0 else lambda x, y, out: place(-x, y, out)
    # An old layer below the good leaves keeps the rain out. It is what one sees from inside.
    for side in (-1, 1):
        def wall(u, v, side=side, out=.0):
            x, y = tent_side(-.004+1.004*u, side)
            z = -1.0+1.99*v+.014*sin(17*u+side)*(abs(v-.5) > .47)
            return x-side*out, y, z

        def dull(u, v):
            vein = max(0, cos(tau*3*(u+.8*abs(((v*2.5) % 1)-.5))))**8
            rib = exp(-((((v*2.5) % 1)-.5)/.035)**2)
            c = mul(paint("8aa65c"), .92+.16*noise.noise((u*5, v*7, 2+side)))
            return mix(c, paint("c9d694"), .5*max(vein*.7, rib))
        q = len(m.points)
        flip = side > 0
        sheet(m, 14, 22, lambda u, v: wall(u, v if flip else 1-v, out=.012), lambda u, v: dull(u, v if flip else 1-v), False)
        sheet(m, 6, 6, lambda u, v: wall(u, 1-v if flip else v), lambda u, v: tone("5c7a40"), False)
        plainly(m, q)
        clean(m, q)
    q = len(m.points)
    for face in (1, -1):
        def end(u, v, face=face):
            x, y = tent_side(-.004+1.004*u, 1)
            return x*(2*v-1)*.99*face, y, -.985+.006*face
        sheet(m, 10, 10, end, lambda u, v: tone("5f7c40"), False)
    plainly(m, q)
    clean(m, q)
    # Inside, three good leaves are hung over it, as on the outside.
    for i, (x, h, turn, long, half, k) in enumerate(((-.26, .98, -.16, .95, .40, 41), (.27, .95, .18, .93, .40, 43), (.0, 1.50, .02, 1.22, .50, 47))):
        def before(a, b, out, x=x, h=h, turn=turn, i=i):
            c, s = cos(turn), sin(turn)
            px, py = x-a*c-b*s, max(.02, h-b*c-a*s)
            most = tent_side((py/1.67)**(1/.93), 1)[0]-.075
            return max(-most, min(most, px)), py, -.965+.022*i+out*.7
        big_leaf(m, before, long, half, ("7da04e", "6b9145", "8bab5a")[i], k, back=False)
    # The good leaves: four low on each side, and three over them whose stalks cross at the ridge.
    for side in (-1, 1):
        for i, z in enumerate((-.76, -.27, .24, .73)):
            k = i+4*(side > 0)
            big_leaf(m, on_side(side, z+.02*sin(3*k), .60+.02*sin(5*k), .10*sin(2.3*k), .026+.022*(i % 2), .03, 1.12), 1.17+.04*sin(k*2), .40, RHUBARB_GREEN[(k*3) % 4], k*1.7)
        for i, z in enumerate((-.62, .0, .60)):
            k = i+3*(side > 0)+9
            z += .07*side
            big_leaf(m, on_side(side, z, .965, .12*sin(1.9*k), .088+.022*(i % 2), .06, 1.0), 1.08+.05*sin(k*3), .43, RHUBARB_GREEN[(k*3+1) % 4], k*1.7)
            # Its stalk goes on over the ridge, red and ribbed.
            tx = -side*(.13+.03*sin(k*2))
            start = on_side(side, z, .965, 0, .108)(0, .07, .0)
            over = [start, (side*.035, 1.765, z), (tx*.55, 1.825+.02*sin(k), z+.012), (tx*1.25, 1.90+.03*sin(k*2), z+.03*sin(k))]
            path = bend([(*p, r_) for p, r_ in zip(over, (.021, .025, .024, .027))], 5)
            s0 = len(m.points)
            m.sweep([(p[:3], p[3], 1) for p in path], RHUBARB, 14, Z, deform=lambda p, a, j, c, path=path: (add(path[j][:3], mul(sub(p, path[j][:3]), 1+.08*cos(6*a))), mul(mix(paint("b9bd74"), c, smooth(2, 9, j)), .95+.09*cos(6*a))))
            cut_end(m, path[-1][:3], sub(path[-1][:3], path[-2][:3]), path[-1][3]*.98, "e3d3a4")
            plainly(m, s0)
    # Two more close the back.
    for i, (x, h, turn, k) in enumerate(((-.27, 1.02, -.22, 31), (.29, 1.0, .20, 33), (.0, 1.56, .03, 35))):
        def behind(a, b, out, x=x, h=h, turn=turn, i=i):
            c, s = cos(turn), sin(turn)
            return x+a*c+b*s, max(.012, h-b*c+a*s), -1.0-.02-.036*i-out-.05*smooth(.6, 1.1, b)*(i == 2)
        big_leaf(m, behind, (1.06, 1.05, 1.12)[i], (.40, .41, .47)[i], RHUBARB_GREEN[(i*2+1) % 4], k)
    # The frame of hazel: three bent hoops, a ridge pole and a rail on each side.
    for j, z in enumerate((-.94, .02, .955)):
        for side in (-1, 1):
            pts = [tent_side(h, side) for h in (0, .2, .4, .6, .8, .97)]
            pts = [(x-side*.042, max(y-.02, -.02), z+.01*side) for x, y in pts]
            rod(m, pts, (.031, .029, .027, .025, .022, .018), HAZEL, (.2+.3*j+.17*side) % 1, 11, knots=((.3+.2*j, 1), (.62, 3)), ends=(False, False), steps=3)
    rod(m, [(0, 1.622, -1.10), (.008, 1.615, -.4), (-.006, 1.612, .4), (0, 1.628, 1.17)], (.027, .031, .031, .027), HAZEL_DARK, .44, 12, "lengthwise")
    for z in (-.94, .02, .955):
        lashing(m, (0, 1.612, z), Z, X, .05, .036, .0125, 2)
    for side in (-1, 1):
        x, y = tent_side(.45, side)
        rod(m, [(x-side*.082, y-.03, z) for z in (-.98, -.3, .4, 1.0)], (.02, .021, .021, .019), HAZEL_DARK, .7, 10, "lengthwise", steps=3)
        for z in (-.94, .02, .955):
            wind(m, (x-side*.062, y-.03, z), Z, .040, 2, .011)
    # The door leaves are gathered and tied back to the first hoop.
    for side in (-1, 1):
        def flap(u, v, side=side, back=0):
            h = .97-.93*u
            x, y = tent_side(h, side)
            tie = exp(-((u-.56)/.075)**2)
            wide = (.05+.20*smooth(0, .4, u)+.05*smooth(.6, 1, u))*(1-.72*tie)
            pleat = sin(v*tau*2.6+3*u+side)
            s_ = v-.5
            edge = .02*sin(9*u+side)*abs(s_)*2*(1-tie)
            return x-side*(.045+wide*(.5+s_)+edge*.6), max(.015, y-.02+.03*s_*(u > .8)), .995+(.026*(1-tie)+.012)*pleat*(.3+.7*smooth(0, .3, u))+.055*sin(pi*u)-back

        def tint(u, v):
            pleat = sin(v*tau*2.6+3*u+side)
            c = mul(paint(RHUBARB_GREEN[(side+1)//2+1]), .92+.12*pleat+.1*noise.noise((u*9, v*4, side)))
            c = mix(c, paint("c4d08c"), .55*max(0, cos(tau*(5*u-1.2*abs(v-.5))))**9)
            return mix(c, paint("cf7f82"), .8*exp(-((v-.5)/.035)**2)*(1-.6*u))
        q = len(m.points)
        sheet(m, 26, 18, (lambda u, v: flap(u, v)) if side > 0 else (lambda u, v: flap(u, 1-v)), (lambda u, v: tint(u, v)) if side > 0 else (lambda u, v: tint(u, 1-v)), False)
        sheet(m, 16, 12, (lambda u, v: flap(u, 1-v, back=.007)) if side > 0 else (lambda u, v: flap(u, v, back=.007)), lambda u, v: tone("7d9a55", .9), False)
        plainly(m, q)
        clean(m, q)
        x, y = tent_side(.97-.93*.56, side)
        c = (x-side*.075, y-.015, 1.035)
        for k in range(3):
            path = [add(c, (.062*cos(a)*1.05, (k-1)*.02+.012*sin(a), .058*sin(a))) for a in (i*tau/22 for i in range(23))]
            cordage(m, path, .010, ROPE, 7)
        for t in (-1, 1):
            cordage(m, bend([add(c, (.0, -.01, .058)), add(c, (.03*t, -.035, .075)), add(c, (.035*t, -.095, .07))], 5), .008, ROPE, 7)
    # Twine from the hoops to whittled pegs.
    for side in (-1, 1):
        for z, turn in ((-.94, -.25), (.93, .16)):
            x, y = tent_side(.20, side)
            peg = (side*1.075, .055, z+turn*.35)
            top = add(peg, (side*.012, .035, 0))
            rod(m, [add(peg, (-side*.022, -.085, 0)), peg, add(peg, (side*.022, .068, 0))], (.010, .0165, .018), PEELED, .4+turn, 9, rough=.04)
            line = [(x+side*.02, y, z), lerp((x+side*.02, y, z), top, .5), top]
            line[1] = add(line[1], (0, -.012, 0))
            cordage(m, bend(line, 3), .0072, TWINE, 5)
            wind(m, add(peg, (side*.011, .034, 0)), (side*.3, 1, 0), .0175, 3, .0065, TWINE)
    # A mat for a floor, woven over and under from flattened rushes, on a thin bed of moss.
    q = len(m.points)

    def bed(u, v):
        x, z = .86*(2*v-1), .02+1.0*(1-2*u)
        w = noise.noise((x*4+7, z*4, 2))
        return x*(1-.04*w), .003, z*(1-.03*w)
    sheet(m, 10, 10, bed, lambda u, v: tone("5f7638"), False)
    mat_x, z0, z1 = .765, -.90, .955
    across, down = 14, 34
    rushes = ("c9ae62", "bb9e52", "d4bb74", "c2a65b", "b3954b")

    def reed(points, side, wide, color):
        rows = [[m.point(add(p, mul(side, k*wide), (0, up, 0)), paint(color, s_*g)) for k, up, s_ in ((-1, -.0035, .74), (-.35, .0032, 1.0), (.35, .0032, 1.04), (1, -.0035, .78))] for p, g in points]
        for g, h in zip(rows, rows[1:]):
            for j in range(1, 4):
                m.faces += [(g[j-1], h[j-1], h[j]), (g[j-1], h[j], g[j])] if side[2] else [(g[j-1], h[j], h[j-1]), (g[j-1], g[j], h[j])]
    pitch_x, pitch_z = 2*mat_x/across, (z1-z0)/down
    for i in range(down):
        z = z0+(i+.5)*pitch_z
        points = [((-mat_x, .017, z), .9)]
        for j in range(across):
            up = (-1)**(i+j)
            points.append(((-mat_x+(j+.5)*pitch_x, .0195+.0065*up, z+.002*sin(3*i+j)), 1.04 if up > 0 else .84))
        points.append(((mat_x, .017, z), .9))
        reed(points, (0, 0, -1), pitch_z*.55, rushes[(i*3+i//4) % 5])
    for j in range(across):
        x = -mat_x+(j+.5)*pitch_x
        points = [((x, .017, z0), .9)]
        for i in range(down):
            up = -(-1)**(i+j)
            points.append(((x+.002*sin(2*j+i), .0195+.0065*up, z0+(i+.5)*pitch_z), 1.04 if up > 0 else .84))
        points.append(((x, .017, z1), .9))
        reed(points, X, pitch_x*.47, rushes[(j*2+1) % 5])
    m.cap([m.point((x, .0075, z), paint("8d7840")) for x, z in ((-mat_x, z1), (mat_x, z1), (mat_x, z0), (-mat_x, z0))])
    # Its hem is a rope of the same rushes.
    corners = ((-mat_x, z1), (mat_x, z1), (mat_x, z0), (-mat_x, z0))
    line = []
    for k in range(4):
        g, h = corners[k], corners[(k+1) % 4]
        count = 22 if k % 2 else 18
        line += [((g[0]+(h[0]-g[0])*j/count, .018, g[1]+(h[1]-g[1])*j/count), .0165+.002*(j % 2), .90+.14*(j % 2)) for j in range(count)]
    hoop(m, line, "bd9f52", 7)
    plainly(m, q)
    clean(m, q)
    # A few plants came with the moss.
    for i, (x, z) in enumerate(((-.66, .97), (.70, .93))):
        for k in range(3):
            a = i*1.3+k*2.1
            root = (x+.03*cos(a), .02, z+.03*sin(a))
            tip = add(root, (.03*cos(a), .065+.012*k, .03*sin(a)))
            m.sweep([(root, .0034, .9), (tip, .0026, 1)], "8aa552", 5, X)
            for j in range(3):
                b = a+j*tau/3
                sprout = (cos(b), .1, sin(b))
                plume(m, tip, add(tip, mul(sprout, .031)), .0155, LEAF[(j+k) % 3], normal=Y, distant=True)
    grass(m, ((-.98, .72), (.99, .66), (-1.0, -.6), (.97, -.75), (-.55, -1.1), (.6, -1.12)), .2)
    save(m, "leaf_tent")


DIPPER = ((-.70, .06), (-.56, -.05), (-.44, -.055), (-.31, .0), (-.29, .145), (-.105, .165), (-.075, -.015))
CASSIOPEIA = ((.20, -.42), (.315, -.29), (.41, -.41), (.53, -.30), (.655, -.45))
ORION = ((.20, .04), (.50, .015), (.31, .245), (.37, .225), (.43, .205), (.25, .50), (.57, .47), (.33, -.075))
SWAN = ((-.66, .68), (-.52, .55), (-.39, .43), (-.24, .295), (-.60, .36), (-.28, .60))


def star_blanket():
    m = Relief()
    half = .80

    def lie(x, z):
        return .026+.007*noise.noise((x*2.6, z*2.6, 4))+.003*sin(9*x+4*z)*smooth(.2, .8, abs(x)+abs(z)-.3)

    def cloth(u, v):
        x, z = half*(2*v-1), half*(1-2*u)
        x, z = x+.010*sin(7*z), z+.010*sin(6*x)
        rim = min(half-abs(half*(2*v-1)), half-abs(half*(1-2*u)))
        return x, max(.004, lie(x, z)-.014*smooth(.03, 0, rim)), z
    night, deep, pale = paint("4b6590"), paint("3b5078"), paint("d9cfae")

    def wool(u, v):
        x, z = half*(2*v-1), half*(1-2*u)
        rim = min(half-abs(x), half-abs(z))
        c = mix(deep, night, .5+.8*noise.noise((x*3, z*3, 9)))
        c = mul(c, 1+.06*noise.noise((x*30, z*30, 2))+.03*sin(z*150))
        stripe = smooth(.012, .006, abs(rim-.088))+.0
        c = mix(c, paint("7f98b4"), .75*smooth(.02, .013, abs(rim-.055)))
        return mix(c, pale, .8*stripe)
    sheet(m, 62, 62, cloth, wool, False)
    edge = [cloth(0, i/40) for i in range(40)]+[cloth(i/40, 1) for i in range(40)]+[cloth(1, 1-i/40) for i in range(40)]+[cloth(1-i/40, 0) for i in range(40)]
    hoop(m, [((p[0], .0125, p[2]), .0125, .95+.1*(i % 2)) for i, p in enumerate(edge)], "3f557e", 8)

    def stitch(a, b, r_=.0044, color="f6ecd0", rise=.0055):
        c, d = lerp((*a, 0), (*b, 0), .2), lerp((*a, 0), (*b, 0), .8)
        path = [(a[0], lie(*a)-.001, a[1]), (c[0], lie(*a)+rise*.8, c[1]), (d[0], lie(*b)+rise*.8, d[1]), (b[0], lie(*b)-.001, b[1])]
        m.sweep([(p, r_, (.9, 1.03, 1.03, .9)[i]) for i, p in enumerate(path)], color, 5, Y, caps=False)

    def felt_star(at, size, turn, color, sewn=True):
        """Cut from felt with five blunt points, lying flat, with a stitch over each point."""
        rings = []
        for k, up, shade in ((1.0, .0005, .80), (1.0, .0035, .98), (.86, .0060, 1.06), (.45, .0066, 1.03)):
            row = []
            for j in range(20):
                a = turn+j*tau/20
                tip = (1, .735, .50, .735)[j % 4] if k > .5 else .58
                x, z = at[0]+size*k*tip*sin(a), at[1]-size*k*tip*cos(a)
                row.append(m.point((x, lie(x, z)+up, z), paint(color, shade)))
            rings.append(row)
        for g, h in zip(rings, rings[1:]):
            m.strip(h, g)
        m.cap(rings[-1][::-1])
        for j in range(5 if sewn else 0):
            a = turn+j*tau/5
            c, d = [(at[0]+size*k*sin(a), at[1]-size*k*cos(a)) for k in (1.10, .74)]
            m.sweep([((c[0], lie(*c)-.001, c[1]), .0032, .9), ((at[0]+size*1.02*sin(a), lie(*c)+.0065, at[1]-size*1.02*cos(a)), .0034, 1), ((d[0], lie(*d)+.0065, d[1]), .0030, 1)], "c98a4a", 5, Y, caps=False)

    groups = ((DIPPER, ((0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (5, 6), (6, 3))), (CASSIOPEIA, ((0, 1), (1, 2), (2, 3), (3, 4))),
              (ORION, ((0, 2), (1, 4), (2, 3), (3, 4), (2, 5), (4, 6), (0, 7), (7, 1), (0, 1), (5, 6))), (SWAN, ((0, 1), (1, 2), (2, 3), (4, 2), (2, 5))))
    taken = []
    for g, (stars, lines) in enumerate(groups):
        for i, j in lines:
            a, b = stars[i], stars[j]
            far = sqrt((a[0]-b[0])**2+(a[1]-b[1])**2)
            room = .060
            n = max(1, round((far-2*room)/.043))
            for k in range(n):
                t0, t1 = (room+(far-2*room)*(k+.14)/n)/far, (room+(far-2*room)*(k+.80)/n)/far
                stitch(lerp((*a, 0), (*b, 0), t0)[:2], lerp((*a, 0), (*b, 0), t1)[:2], .0036, "b9cfdf")
        for k, at in enumerate(stars):
            felt_star(at, (.050, .042, .046)[(k+g) % 3], .5*sin(2.3*k+g), "f3e2ae")
            taken.append(at)
    # Fainter stars where there is room for them.
    for i in range(60):
        x, z = .66*(2*((i*.7549+.1) % 1)-1), .16+.55*(2*((i*.5698+.37) % 1)-1)
        if min((x-a)**2+(z-b)**2 for a, b in taken) > .115**2 and (x+.55)**2+(z+.38)**2 > .18**2:
            felt_star((x, z), .0165, i*.7, ("e6d6a6", "c3d3df")[i % 2], False)
            taken.append((x, z))
    # The moon is a patch of felt, sewn on with small stitches.
    def moon(u, v):
        a, b = pi*(.17+1.66*v), pi*(.30+1.40*v)
        p, q = (-.53+.108*cos(a), -.36-.108*sin(a)), (-.53+.046+.080*cos(b), -.36-.080*sin(b))
        x, z = lerp((*p, 0), (*q, 0), u)[:2]
        return x, lie(x, z)+.0085*smooth(-.01, .12, min(u, 1-u))-.001, z
    sheet(m, 8, 34, moon, lambda u, v: tone("ecd8a4", .82+.2*smooth(0, .2, min(u, 1-u))+.05*noise.noise((u*5, v*9, 1))), False)
    for k in range(17):
        a = pi*.27+(2*pi-pi*.54)*k/16
        p, q = (-.53+.114*cos(a), -.36-.114*sin(a)), (-.53+.097*cos(a), -.36-.097*sin(a))
        m.sweep([((p[0], lie(*p), p[1]), .003, .9), ((lerp((*p, 0), (*q, 0), .4)[0], lie(*p)+.0105, lerp((*p, 0), (*q, 0), .4)[1]), .003, 1), ((q[0], lie(*q)+.007, q[1]), .003, 1)], "c98a4a", 5, Y)
    # Knotted fringe to the left and right, combed by hand.
    for s in (-1, 1):
        for j in range(33):
            z = -.775+1.55*j/32
            x0 = s*(half+.010*sin(7*z)*s)
            for t in (-1, 1):
                w = .004*sin(j*2.3+t)
                m.sweep([((x0-s*.004, .013, z+.003*t), .0072, .9), ((x0+s*.030, .0085, z+.008*t+w*.4), .0066, 1), ((x0+s*(.062+.005*sin(j*1.7+t)), .006, z+.007*t+w), .0042, 1.05)], ("4b6590", "5d779f")[j % 2], 5, Y)
    # A second blanket, rolled up and tied, for a pillow.
    long, y0, z0 = .56, .0685, -.70

    def roll(u, v):
        a = v*tau
        x = long*(2*u-1)
        tie = max(exp(-((abs(x)-.30)/.022)**2), 0)
        k = .0585*(1-.12*tie+.02*sin(5*a+9*x)*(1-tie)+.03*noise.noise((x*5, cos(a), sin(a))))
        return x, max(.022, y0+k*sin(a)*.98), z0-k*cos(a)*1.12

    def stripes(u, v):
        x = abs(long*(2*u-1))
        c = paint("efe2c6")
        for at, w, tone_ in ((.44, .014, "c05c48"), (.475, .007, "3f7a78"), (.405, .007, "3f7a78"), (.10, .010, "c05c48"), (.072, .005, "3f7a78"), (.128, .005, "3f7a78")):
            c = mix(c, paint(tone_), .9*smooth(w+.004, w-.004, abs(x-at)))
        return mul(c, .98+.05*sin(5*v*tau+9*x)+.04*noise.noise((x*20, v*9, 1)))
    sheet(m, 66, 20, lambda u, v: roll(u, v), stripes)
    # Its ends show how it was rolled.
    for s in (-1, 1):
        spiral = []
        for i in range(47):
            t = i/46
            a = t*tau*2.4+1
            k = .053*(1-.9*t)
            spiral.append(((s*(long-.004+.010*t), y0+k*sin(a), z0+k*cos(a)*1.1), .0095, (.88 if i % 4 < 2 else .94)+.12*t))
        m.sweep(spiral, "efe2c6", 7, X)
        m.profile((s*long*.985, y0, z0), [(0, .056, .72), (.002, .001, .7)], "bfae90", 22, mul(X, s), ref=Y, caps=False)
        for k in (-1, 1):
            path = [(s*.30+.008*k, y0+.0565*sin(a), z0+.063*cos(a)) for a in (i*tau/24 for i in range(25))]
            cordage(m, path, .0062, "a8683f", 7)
        for t in (-1, 1):
            cordage(m, bend([(s*.30, y0+.056, z0+.012), (s*.30+.022*t, y0+.066, z0+.032), (s*.30+.034*t, y0+.044, z0+.056)], 5), .0052, "a8683f", 7)
    plainly(m, 0)
    clean(m)
    save(m, "star_blanket")


KETTLE_HOOK = (0, .715, 0)


def camp_kettle():
    m = Relief()
    # Three poles, tied together below their tops.
    knot = (0, 1.005, 0)
    for i in range(3):
        a = i*tau/3+pi/2+.12
        foot = (.42*cos(a), -.02, .42*sin(a))
        side = (-sin(a)*.022, 0, cos(a)*.022)
        top = add(mul(sub(knot, foot), 1.145), foot, side)
        rod(m, [foot, add(lerp(foot, top, .35), (.008*cos(a), .012, .008*sin(a))), add(lerp(foot, top, .7), mul(side, .6)), top], (.0265, .024, .021, .0165), (HAZEL, HAZEL_DARK, "93674a")[i], .2+.27*i, 12, knots=((.42+.15*i, 1), (.8, 3)))
        if i == 1:
            t = add(lerp(foot, top, .58), (0, 0, 0))
            rod(m, [t, add(t, (.05*cos(a), .05, .05*sin(a)))], (.012, .007), HAZEL_DARK, .3, 8)
            for d in ((.03, .05, 0), (-.03, .055, .03)):
                b = add(t, (.05*cos(a), .05, .05*sin(a)))
                plume(m, b, add(b, d), .019, LEAF[0], normal=Z)
    wind(m, (0, 1.0, 0), (.05, 1, .03), .052, 5, .0105)
    wind(m, (0, .998, 0), (-.3, 1, .2), .056, 3, .0095)
    # A forked twig hangs from the knot and carries the pot.
    x, y, z = KETTLE_HOOK
    cordage(m, bend([(0, 1.0, 0), (.004, .955, .003), (0, .905, .0)], 5), .009, ROPE, 7)
    rod(m, [(0, .93, 0), (.004, .85, 0), (.002, .765, 0), (.006, y-.012, 0), (-.010, y-.030, 0), (-.030, y-.022, 0), (-.042, y+.012, 0)], (.013, .0125, .0125, .0135, .0125, .010, .006), HAZEL_DARK, .5, 9)
    wind(m, (.001, .905, 0), Y, .0125, 4, .006, TWINE)
    # Stones around the fire, of all sizes, sooted on the inside.
    q = len(m.points)
    n = 9
    for i in range(n):
        a = i*tau/n+.2
        k = .060+.010*sin(i*2.9)
        rock(m, (.215*cos(a), k*.62, .215*sin(a)), (k*1.12, k*.95, k*.95), 610+i, spin(Y, -a+pi/2), triangles=190, moss=.15)
    for i in range(q, len(m.points)):
        px, py, pz = m.points[i]
        m.colors[i] = mix(m.colors[i], paint("4a3f3d"), .75*smooth(.215, .15, sqrt(px*px+pz*pz)))
    # Ash and embers.
    q = len(m.points)

    def bed(u, v):
        a = v*tau
        k = .185*(1-u)
        return k*cos(a), .012+.030*u+.010*noise.noise((k*cos(a)*22, k*sin(a)*22, 3)), -k*sin(a)

    def glow(u, v):
        a = v*tau
        k = .185*(1-u)
        hot = smooth(-.10, .16, noise.noise((k*cos(a)*26, k*sin(a)*26, 8))+.28*u)
        return mix(mul(paint("8d837c"), .82+.3*noise.noise((k*cos(a)*30, k*sin(a)*30, 1))), mix(paint("e93325"), paint("ff5a48"), hot), .95*hot*smooth(0, .25, u))
    sheet(m, 13, 40, bed, glow)
    for i in range(15):
        a = i*GOLDEN
        k = .115*sqrt((i+.5)/15)
        part = Relief()
        rock(part, O, (.022+.006*sin(i), .015, .018), 640+i, triangles=70, moss=0)
        for j, (px, py, pz) in enumerate(part.points):
            hot = smooth(.004, -.010, py)+.6*max(0, noise.noise((px*60+i, py*60, pz*60)))
            part.colors[j] = mix(paint("4b3f3e"), mix(paint("e93325"), paint("ff5a48"), hot), min(1, hot*1.1))
        put(m, part, (k*cos(a), .046, k*sin(a)), spin(Y, i))
    plainly(m, q)
    clean(m, q)
    # Sticks laid as a small tent, burnt at the top.
    for i in range(6):
        a = i*tau/6+.55+.12*sin(i*3)
        far = .150+.02*sin(i*2)
        tip = (.022*cos(a+2.4), .155+.012*sin(i*4), .022*sin(a+2.4))
        rod(m, [(far*cos(a), .028, far*sin(a)), (far*.5*cos(a), .10, far*.5*sin(a)), tip], (.0155, .0145, .010), ("8c6144", "a57850", "79543c")[i % 3], .15*i, 9,
            tint=lambda p, c: mix(c, paint("3b3231"), .92*smooth(.075, .125, p[1])))
    # Kindling that waits beside it.
    for i in range(5):
        rod(m, [(-.36+.014*i, .013+.021*(i % 2), .06+.004*i), (-.345+.02*i, .013+.021*(i % 2), .16), (-.36+.026*i, .012+.021*(i % 2), .27+.012*sin(i*3))], (.0105, .0125, .010), ("a57850", "8c6144", "b98a5c")[i % 3], .2*i, 8, "lengthwise")
    grass(m, ((.38, -.2), (-.36, -.24), (.09, .42)), .14)
    save(m, "camp_kettle")

    m = Relief()
    # The pot hangs from the middle of its handle, which is the origin.
    q = len(m.points)
    c = -.292
    rows = [(c-.112, .002, .6), (c-.112, .070, .65), (c-.107, .100, .8), (c-.088, .128, .9), (c-.055, .147, .96), (c-.015, .154, 1), (c+.025, .149, 1.02), (c+.058, .130, 1.03), (c+.080, .108, 1.02), (c+.088, .098, .9), (c+.093, .099, 1.02), (c+.100, .101, 1.08), (c+.104, .096, 1.0), (c+.102, .08, .8)]

    def soot(p, a, i, tint):
        k = 1+.012*sin(3*a+1)+.010*noise.noise((cos(a)*3, p[1]*22, sin(a)*3))
        black = smooth(c+.07, c-.06, p[1]+.035*noise.noise((cos(a)*2.4, 1, sin(a)*2.4))+.012*sin(5*a))
        tone_ = mix(paint("7d5c53"), paint("453d40"), .35+.65*black)
        tone_ = mix(tone_, paint("8c827c"), .22*max(0, noise.noise((cos(a)*5, p[1]*30, sin(a)*5))))
        return (p[0]*k, p[1], p[2]*k), mul(tone_, sum(tint)/3*1.18)
    m.profile(O, finer_rows(rows), "ffffff", 44, deform=soot)
    # A lid with a groove around it and an acorn for a knob.
    m.profile(O, [(c+.098, .095, .7), (c+.103, .097, 1.0), (c+.110, .093, 1.06), (c+.117, .078, 1), (c+.1195, .072, .82), (c+.123, .066, 1.02), (c+.133, .038, 1.05), (c+.137, .015, 1), (c+.1375, .002, 1)], "6d5653", 40)
    m.profile(O, [(c+.134, .012, .8), (c+.141, .0095, .9), (c+.146, .017, .95), (c+.152, .0205, 1), (c+.158, .0195, 1)], "7a5338", 16)
    m.profile(O, [(c+.157, .017, .9), (c+.166, .0165, 1), (c+.176, .0115, 1.05), (c+.182, .004, 1), (c+.186, .001, 1)], "c99656", 16)
    # The spout, in one curve with a cut lip.
    def lip(p, a, i, tint):
        return p, mix(tint, paint("4d4446"), .45)
    spout = bend([(.118, c-.028, 0, .040), (.165, c-.002, 0, .030), (.198, c+.040, 0, .0225), (.222, c+.078, 0, .0195), (.243, c+.092, 0, .0205)], 5)
    m.sweep([(p[:3], p[3], .9+.012*i) for i, p in enumerate(spout)], "7b5c54", 18, Z, deform=lip)
    a, b = spout[-1][:3], spout[-2][:3]
    m.profile(a, [(0, .0205, 1.05), (.002, .0165, 1.1), (.001, .0145, .5), (.0012, .001, .4)], "6d5653", 18, unit(sub(a, b)), ref=Z, caps=False)
    # A band of pressed leaves on its shoulder.
    for i in range(14):
        t = i*tau/14+.2
        if abs(((t+pi) % tau)-pi) < .22:
            continue
        out = unit((cos(t), .62, sin(t)))
        across = (sin(t), 0, -cos(t))
        m.plane((.1475*cos(t), c+.030, .1475*sin(t)), across, cross(out, across))
        sprig(m, 0, 0, -.001, pi/2-.55*(-1)**i, .020, .0085, "a87c68", .005)
    m.plane()
    # Lugs, and a handle of withy with a wrapped grip in the middle.
    for s in (-1, 1):
        m.sweep([((s*.118, c+.066, -.0), .013, .9), ((s*.132, c+.082, 0), .0125, 1), ((s*.133, c+.098, 0), .009, 1)], "6a5250", 12, Z)
    plainly(m, q)
    clean(m, q)
    arc = [(.131*s, c+.090, 0) for s in (-1,)]+[(-.142*cos(t), c+.105+(-c-.105-.0)*sin(t)**.8, 0) for t in (pi*k/14 for k in range(1, 14))]+[(.131, c+.090, 0)]
    rod(m, arc, [.0085+.002*sin(pi*i/(len(arc)-1)) for i in range(len(arc))], "8c6144", .6, 10, "board", steps=2, rough=.03)
    for s in (-1, 1):
        wind(m, (.1345*s, c+.108, 0), Y, .010, 4, .0052, "6b4b3a")
    save(m, "camp_kettle_pot")


def finer_rows(rows, steps=3):
    return [tuple(r_) for r_ in bend([tuple(row) for row in rows], steps)]


def bedroll():
    m = Relief()
    # The mat: ticking filled with chaff, with a rounded edge.
    wide, long, thick = .345, .80, .062

    def mat(u, v, under=0):
        x, z = wide*(2*v-1), long*(1-2*u)
        q = min(wide-abs(x), long-abs(z))
        rim = smooth(0, .06, q)**.5 if q > 0 else 0
        return x*(1+.012*sin(5*z)), .028+(thick-.028)*rim*(1+.05*sin(19*z))+.004*noise.noise((x*8, z*8, 1)), z
    ticking = lambda u, v: mix(mix(paint("d6c8a9"), paint("6f8795"), .75*smooth(.15, .5, cos(v*tau*11))), paint("c9b48c"), .15)
    q = len(m.points)
    sheet(m, 44, 60, mat, ticking, False)
    low = [mat(0, i/16) for i in range(16)]+[mat(i/36, 1) for i in range(36)]+[mat(1, 1-i/16) for i in range(16)]+[mat(1-i/36, 0) for i in range(36)]
    hoop(m, [((p[0]*.995, .021, p[2]*.998), .019, .92+.06*(i % 2)) for i, p in enumerate(low)], "d9c8a4", 10)
    # The quilt lies over it, with one corner turned back.
    z_top, z_low, side = -.40, .845, .378

    def cover(x, z):
        """How high the quilt lies. It is stuffed between seams that cross as diamonds."""
        across, down = x/.126, (z-z_top)/.1245
        puff = abs(sin(pi*across))**.45*abs(sin(pi*down))**.45
        edge = min(side-abs(x), z_low-z)
        fall = smooth(-.004, .075, edge)
        return .022+(.082+.030*puff)*fall**.75+.006*(1-fall)*puff

    def limit(u):
        z = z_top+(z_low-z_top)*u
        return min(1, .36+.64*(z-z_top)/.40)

    def quilt(u, v):
        z = z_top+(z_low-z_top)*u
        x = -side+2*side*limit(u)*v
        return x+.006*sin(11*z)*(abs(x) > .3), cover(x, z), z
    tones = ("a9564a", "d3c39f", "72876a", "b98f52", "587286", "cbb48c", "8a5d6c")

    def patch_at(x, z):
        i, j = int((x+side)/.126), int((z-z_top)/.1245)
        a, b = (x+side)/.126-i, (z-z_top)/.1245-j
        k = (i*3+j*2) % 7
        c = paint(tones[k])
        kind = (i*2+j*3) % 5
        if kind == 1:
            c = mix(c, paint("fff3d8"), .45*smooth(.2, .13, sqrt((a-.5)**2+(b-.5)**2)))
        elif kind == 3:
            c = mix(c, paint("fff3d8"), .30*(sin(a*tau*2.5) > .2))
        rim = min(a, 1-a, b, 1-b)
        return mul(c, .74+.28*smooth(0, .13, rim))
    sheet(m, 80, 52, lambda u, v: quilt(1-u, v), lambda u, v: patch_at(quilt(1-u, v)[0]*.999, quilt(1-u, v)[2]*.999), False)
    # Lining, folded back over the quilt.
    a, b = (-side+2*side*.36, z_top), (side, z_top+.40)
    d = unit((b[0]-a[0], b[1]-a[1], 0))
    corner = (side, z_top)
    t = (corner[0]-a[0])*d[0]+(corner[1]-a[1])*d[1]
    foot = (a[0]+d[0]*t, a[1]+d[1]*t)
    apex = (2*foot[0]-corner[0], 2*foot[1]-corner[1])

    def fold(u, v, up=0):
        p = lerp((*a, 0), (*b, 0), v)
        q_ = lerp(p, (*apex, 0), u*.985)
        bulge = .038*sin(min(1, u*4)*pi/2)*(1-.45*u)
        ends = smooth(0, .10, v)*smooth(1, .90, v)
        base = cover(min(q_[0], side-.02), q_[1])
        rise = cover(p[0], p[1])*.55 if u < .02 else 0
        return q_[0]-d[1]*0, base*(1 if u > .02 else .62)+bulge*(.35+.65*ends)+.004+.004*sin(17*v+5*u)*(u > .1), q_[1]
    lining = lambda u, v: mul(mix(paint("dccfae"), paint("a9564a"), .65*smooth(.35, .75, cos(tau*4.5*u+.6))), .95+.05*sin(9*u))
    sheet(m, 36, 24, lambda u, v: fold(u, 1-v), lambda u, v: lining(u, 1-v), False)

    def bind(points, r_=.0095):
        m.sweep([(p, r_, .95+.09*(i % 2)) for i, p in enumerate(points)], "b5533f", 8, Y)
    bind([quilt(0, i/14) for i in range(15)])
    bind([fold(i/14, 0) for i in range(15)])
    bind([fold(1-i/14, 1) for i in range(15)])
    bind([quilt(i/40, 0) for i in range(41)]+[quilt(1, i/20) for i in range(1, 21)]+[quilt(1-i/40, 1) for i in range(1, 28)])
    # Knots of wool where the seams meet.
    for j in range(1, 10):
        for i in range(1, 6):
            x, z = -side+.126*i, z_top+.1245*j
            if (i+j) % 2 or x > -side+2*side*limit((z-z_top)/(z_low-z_top))-.03:
                continue
            if (x-apex[0])**2+(z-apex[1])**2 < .12**2 or ((x-a[0])*d[1]-(z-a[1])*d[0]) > -.26 and z < b[1]:
                continue
            for k in range(3):
                g = k*tau/3+i
                m.sweep([((x, cover(x, z)-.002, z), .0035, .9), ((x+.012*cos(g), cover(x, z)+.012, z+.012*sin(g)), .003, 1.05)], "f5e8c8", 5, X)
    plainly(m, q)
    clean(m, q)
    # A small pillow with a pressed fern sewn on it.
    pillow = lambda u, v: mix(paint("d6c9ad"), paint("71876b"), .75*smooth(.045, .025, abs(abs(u-.5)-.33)))
    cushion(m, (-.01, .108, -.605), (.56, .098, .30), pillow, spin(X, -.10), spin(Y, .07), seed=3, piping="8ea27a", cord=.0085)
    # Two leather straps, undone, at its foot.
    for s in (-1, 1):
        q = len(m.points)
        line = bend([(.17*s, .075, .845), (.172*s, .035, .872), (.18*s, .006, .888), (.20*s, .0048, .925), (.215*s, .0048, .955)], 4)
        rows = [[m.point(add(p, (u*.0135, w, 0)), paint("8a5a3c", k)) for u, w, k in ((-1, -.003, .7), (1, -.003, .7), (1, .003, 1.05), (-1, .003, 1.0))] for p in line]
        for g, h in zip(rows, rows[1:]):
            m.strip(h, g)
        m.cap(rows[0])
        m.cap(rows[-1][::-1])
        hoop(m, [((.17*s+.020*cos(g), .110+.0*g, .800+.017*sin(g)), .0038, 1) for g in (k*tau/14 for k in range(14))], "c79a56", 7, Y)
        plainly(m, q)
    # A book lies beside it, with a leaf to keep the place.
    b = Relief()
    q = 0
    flat(b, 0)
    for y0, y1 in ((0, .0055), (.0365, .042)):
        b.slab([(-.065, -.092), (.068, -.092), (.068, .092), (-.065, .092)], y0, y1, "3f7a70", .0025, closed=True)
    b.slab([(-.060, -.086), (.062, -.086), (.062, .086), (-.060, .086)], .005, .037, "f3e6c8", .001)
    b.plane()
    for k in range(6):
        y = .0085+.0052*k
        for z in (-.0862, .0862):
            b.sweep([((-.058, y, z), .0011, .9), ((.061, y, z), .0011, .9)], "d3c19a", 4, Y)
        b.sweep([((.0622, y, -.085), .0011, .9), ((.0622, y, .085), .0011, .9)], "d3c19a", 4, Y)
    b.sweep([((-.0655, .021, z), .0215*k, s_) for z, k, s_ in ((-.0925, .93, .8), (-.09, 1, 1), (-.05, 1, 1), (-.047, 1.07, 1.05), (-.041, 1.07, 1.05), (-.038, 1, 1), (.038, 1, 1), (.041, 1.07, 1.05), (.047, 1.07, 1.05), (.05, 1, 1), (.09, 1, 1), (.0925, .93, .8))], "39706a", 16, Y,
            deform=lambda p, g, i, c: ((-.0655+(p[0]+.0655)*.5, p[1], p[2]), c))
    flat(b, .042)
    for k in range(5):
        for s in ((-1, 1) if k < 4 else (0,)):
            sprig(b, .003+s*.0135, -.045+.021*k+(.004 if s else -.004), -.0008, pi/2-.8*s, .0145, .0055, "e6c988", .0028)
    b.cord([(.003, .0425, .062), (.003, .0425, -.04)], .0016, "e6c988", 5, Y)
    for x, z in ((.058, .082), (.058, -.082)):
        b.block(x, -z, .017, .017, -.001, .0018, "d9ae5e", .003)
    b.plane()
    b.sweep([((.02, .037, .080), .0025, .9), ((.024, .034, .105), .0025, 1), ((.022, .020, .125), .0022, 1), ((.026, .008, .135), .002, 1)], "b5533f", 6, X)
    plainly(b, 0)
    clean(b)
    put(m, b, (.475, .001, -.50), spin(Y, -.32))
    save(m, "bedroll")


def puff_sweet(m, at, axis, r=.041, long=.068, how="white", seed=0):
    """A sweet from the root of the marsh mallow: a soft, dusted pillow, toasted or not."""
    axis = unit(axis)
    q = len(m.points)
    rows = [(-.5, .02, .92), (-.5, .45, .95), (-.485, .72, .97), (-.44, .90, .99), (-.35, .985, 1), (-.15, 1.0, 1), (.05, 1.01, 1), (.25, 1.0, 1), (.38, .975, 1.0), (.455, .88, 1), (.49, .70, 1), (.485, .40, .98), (.47, .02, .95)]

    def skin(p, a, i, c):
        t = rows[i][0]
        k = 1+.035*sin(2*a+seed)+.03*sin(3*a+t*4+seed*2)
        mid = add(at, mul(axis, t*long))
        lump = noise.noise((cos(a)*1.7+seed, t*3.2, sin(a)*1.7))
        base = paint("fbf0e0")
        if how == "white":
            c = mul(base, .97+.05*lump)
        elif how == "gold":
            hot = smooth(-.30, .30, lump+.55*t+.15)
            c = mix(mix(base, paint("f2c67e"), smooth(0, .45, hot)), paint("d08a45"), .85*smooth(.45, 1, hot))
        else:
            hot = smooth(-.55, .1, lump+.35*t+.12)
            c = mix(mix(paint("e0a764"), paint("8d5636"), smooth(0, .5, hot)), paint("4a332c"), smooth(.45, 1, hot))
            k += .05*lump
        return add(mid, mul(sub(p, mid), k)), c
    m.profile(at, [(t*long, k*r, s_) for t, k, s_ in rows], "ffffff", 22, axis, ref=X if abs(axis[0]) < .8 else Y, deform=skin, caps=False)
    plainly(m, q)
    clean(m, q)


def marshmallow_sticks():
    m = Relief()
    # A salt-glazed crock with a mallow painted on it in slip.
    cx, cz = -.055, -.055
    rows = [(0, .002, .6), (0, .074, .62), (.004, .084, .82), (.014, .087, .95), (.022, .083, .88), (.045, .094, .96), (.09, .107, 1), (.14, .111, 1.02), (.185, .105, 1.02), (.215, .092, 1), (.228, .086, .9), (.234, .089, 1), (.244, .097, 1.06), (.258, .1005, 1.1), (.266, .097, 1.12), (.268, .089, 1.05), (.262, .082, .85), (.235, .078, .62), (.15, .085, .42), (.10, .08, .32), (.10, .002, .3)]
    q = len(m.points)

    def crock(p, a, i, c):
        x, y, z = p[0]-cx, p[1], p[2]-cz
        k = 1+.010*sin(2*a+.5)+.004*sin(y*170)*(.03 < y < .21)
        c = mix(c, paint("a87a56"), .8*smooth(.05, .02, y+.008*sin(3*a))*(i < 30))
        c = mix(c, paint("6f8f9c"), .75*smooth(.012, .006, abs(y-.200))*(i < 32))
        return (cx+x*k, y, cz+z*k), mul(c, 1+.05*noise.noise((cos(a)*4, y*40, sin(a)*4)))
    m.profile((cx, 0, cz), finer_rows(rows), "d9ccb0", 46, deform=crock)
    # Ears to lift it by.
    for s in (-1, 1):
        m.sweep([((cx+s*x, y, cz), r_, k) for x, y, r_, k in ((.088, .222, .012, .9), (.110, .222, .0105, 1), (.126, .205, .010, 1.03), (.126, .182, .010, 1), (.108, .165, .012, .92))], "d3c4a4", 11, Z, soften=True)

    def on_crock(a, y, out=0.0):
        r_ = .1085 if y < .10 else .1105
        n = (sin(a), 0, cos(a))
        m.plane((cx+(r_+out)*n[0], y, cz+(r_+out)*n[2]), (cos(a), 0, -sin(a)), Y)
    mid, high = .12, .122
    for k in range(5):
        g = pi/2+k*tau/5
        on_crock(mid+.0245*cos(g)/.11, high+.0245*sin(g))
        sprig(m, 0, 0, -.001, g, .0225, .0175, ("e3a9b4", "ecbcc3")[k % 2], .0048)
        for d in (-.28, 0, .28):
            on_crock(mid+.018*cos(g+d)/.11, high+.018*sin(g+d))
            sprig(m, 0, 0, .0025, g+d, .0105, .0012, "b9617a", .0016)
    on_crock(mid, high)
    sprig(m, 0, 0, .003, 0, .0085, .0085, "a84f6d", .0045)
    sprig(m, 0, 0, .0065, 0, .0042, .0042, "f3e0b4", .0035)
    for g, far, size in ((.35, .058, .024), (2.7, .060, .023), (3.7, .058, .021), (-.6, .058, .021)):
        on_crock(mid+far*cos(g)/.11, high+far*sin(g)*.85)
        for d, w in ((0, 1), (.75, .62), (-.75, .62)):
            sprig(m, .007*cos(g+d), .007*sin(g+d), -.001, g+d, size*w*.72, size*.36*w, ("7f9a72", "8fa880")[d == 0], .0038)
    m.plane()
    plainly(m, q)
    clean(m, q)
    # Five sticks, whittled bare at the end that goes in the fire.
    for i, (a, lean, tall, how) in enumerate(((.3, .115, .745, "white"), (1.65, .125, .70, "gold"), (2.75, .13, .765, "white"), (4.1, .11, .72, "dark"), (5.3, .125, .775, "gold"))):
        c, s = cos(a), sin(a)
        foot = (cx-.045*c, .103, cz-.045*s)
        rim = (cx+.045*c, .262, cz+.045*s)
        way = unit(sub(rim, foot))
        way = unit((way[0]*.55, way[1], way[2]*.55))
        tip = add(rim, mul(way, (tall-.262)/way[1]))
        neck = lerp(rim, tip, .55)
        rod(m, [foot, rim, neck], (.0095, .0098, .0085), ("7d553c", "8c6144", "93674a")[i % 3], .17*i+.1, 9, rough=.06, ends=(False, False), knots=((.6, i),))
        rod(m, [lerp(rim, tip, .545), lerp(rim, tip, .8), add(tip, mul(way, .062))], (.0074, .0066, .0022), "e3c08a", .23*i, 9, rough=.03, ends=(False, False))
        puff_sweet(m, add(tip, mul(way, .012)), add(way, (.05*s, 0, .05*c)), .040+.003*sin(i*2), .068, how, i*1.9)
    # A tray cut from a slice of birch, with more of them.
    part = Relief()
    lath(part, (-.115, .010, 0), (.115, .010, 0), .142, .014, "c9a06a", .4, rings=12, wear=.005, warp=.0012)
    for s in (-1, 1):
        lath(part, (-.120, .019, .0705*s), (.120, .019, .0705*s), .012, .030, "a8784a", .5+.2*s, rings=9, wear=.004, warp=.001)
        lath(part, (.1205*s, .024, -.074), (.1205*s, .024, .074), .013, .044, "a8784a", .2+.3*s, way="lengthwise", rings=9, wear=.004, warp=.001, shape=None)
        rod(part, [(.128*s, .035, -.030), (.148*s, .040, -.018), (.150*s, .040, .018), (.128*s, .035, .030)], (.0055, .006, .006, .0055), "8c6144", .4, 8, "lengthwise")
    q = len(part.points)
    # Fig leaf and a dusting of starch below them.
    blade(part, (-.10, .0195, .03), (.095, .021, -.02), .055, "86a35c", up=Y, curl=.015, fold=.03, veins=5, teeth=.14, rows=14, columns=8)
    plainly(part, q)
    spots = ((-.078, .028, 0, .0), (-.074, -.034, 1, .4), (-.012, .024, 0, 1.2), (-.018, -.036, 0, .2), (.052, .030, 1, .8), (.046, -.032, 0, 2.0), (.012, -.004, 2, .5))
    for i, (x, z, how, turn) in enumerate(spots):
        if how == 2:
            puff_sweet(part, (x-.018, .0205+.082, z), (cos(turn), .10, sin(turn)), .031, .054, "white", 20+i)
        elif how:
            puff_sweet(part, (x, .0505, z), (cos(turn), 0, sin(turn)), .031, .052, "white", 20+i)
        else:
            puff_sweet(part, (x, .0215+.026, z), (.03, 1, .02), .0315, .052, "white", 20+i)
    put(m, part, (.075, 0, .142), spin(Y, .16))
    save(m, "marshmallow_sticks")


CAMP = (leaf_tent, star_blanket, camp_kettle, bedroll, marshmallow_sticks)

POND = (jetty, driftwood_heron, reed_screen, boat_bowl, paper_boat, pond_steps)

if __name__ == "__main__":
    run(POND+MUSIC+CAMP)
