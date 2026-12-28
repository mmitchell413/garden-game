"""Build the fairy garden: rings, ponds, bridges and tiny rooms for neighbors no bigger than a gnome's thumb.

Everything is made from what a gnome could find: twigs, bark, acorns, thimbles, shells and pressed petals.
    blender --background --python tools/models/fairy_garden.py
Add -- NAME [NAME ...] to build only some. Run finish.py with the same names afterwards.

Everything faces +Z. Parts that move are models of their own, with their pivot at their origin.
"""
import random
import sys
from math import atan2, cos, exp, pi, sin, sqrt, tau
from pathlib import Path

import bpy  # noqa: F401  Has to come before mathutils outside Blender.

sys.path.insert(0, str(Path(__file__).resolve().parent))
from boundaries import sprig  # noqa: E402
from cottage import Relief  # noqa: E402
from decorations import ball, board, flat, hoop  # noqa: E402
from decorations_finds import moss_pad, sagging  # noqa: E402
from decorations_more import put, rock, spin  # noqa: E402
from furniture import clean, grained, plainly, run, shaped  # noqa: E402
from garden_kit import O, X, Y, Z, add, cross, mul, paint, sub, unit  # noqa: E402
from gathering import CLAY, sawn, stone  # noqa: E402
from market import CREAM, DARK, HONEY, OAK  # noqa: E402
from outings import bend, blade, sheet, tone, wander  # noqa: E402
from sculpted import GOLDEN, mix, smooth  # noqa: E402
from structures import BRASS, ROPE, save  # noqa: E402

BARK, HAZEL, PALE = "7d5a40", "96704c", "e2bd84"
GREEN = ("5f8a45", "76a052", "8cb060")
DEEP = ("4d7a40", "5d8c48", "6d9a50")
LAWN = ("9fc056", "aecb62", "8fb04c", "b6d06e")
SLATE, SLATE_DARK = "6585a0", "4b6a86"
PEBBLES = ("c9bda9", "a9a49e", "cfa98a", "e0d6c4", "8f979c")
GRASS_ROPE = ("b7a860", "9da659")


# --- Shared parts --------------------------------------------------------------------------

def aim(axis, near=Y):
    """Two directions across an axis, so that side x over runs along it."""
    axis = unit(axis)
    side = unit(cross(near, axis)) if abs(sum(a*b for a, b in zip(axis, near))) < .97 else unit(cross(Z if abs(axis[2]) < .9 else X, axis))
    return side, cross(axis, side)


def skin(m, rows, columns, point, color, out, wraps=True, back=None):
    """A sheet that surely faces the right way. "out" is a direction, or the middle of what it encloses as ("heart", point)."""
    first = len(m.faces)
    sheet(m, rows, columns, point, color, wraps)
    total = 0
    for f in m.faces[first:]:
        a, b, c = (m.points[k] for k in f)
        way = sub(mul(add(a, b, c), 1/3), out[1]) if out[0] == "heart" else out
        total += sum(u*v for u, v in zip(cross(sub(b, a), sub(c, a)), way))
    if total < 0:
        m.faces[first:] = [f[::-1] for f in m.faces[first:]]


def turning(axis, r, a, near=Y):
    side, over = aim(axis, near)
    return add(mul(side, r*cos(a)), mul(over, r*sin(a)))


def twig(m, points, r, tip=None, color=BARK, seed=0.0, cuts=(True, True), steps=4, n=9, knots=.16, every=5):
    """A knobbly twig through all the points, thicker where buds were, with pale cut ends."""
    path = bend(points, steps) if len(points) > 2 else [add(mul(points[0], 1-k/6), mul(points[-1], k/6)) for k in range(7)]
    last = len(path)-1
    tip = r*.8 if tip is None else tip
    first = len(m.points)
    rows = []
    for i, p in enumerate(path):
        bump = max(0, cos((i+seed*3)*tau/every))**4
        rows.append((p, (r+(tip-r)*i/last)*(1+knots*bump+.05*sin(2.1*i+seed)), .92+.1*sin(1.7*i+seed)-.1*bump))

    def bark(p, a, i, tint):
        c = rows[i][0]
        return add(c, mul(sub(p, c), 1+.07*sin(3*a+seed+.5*i))), mul(tint, 1+.08*sin(4*a+2*seed+.8*i))
    way = unit(sub(path[-1], path[0]))
    m.sweep(rows, color, n, X if abs(way[0]) < .8 else Y, deform=bark)
    m.mark("log_bark", first)
    for end, a, b, k in ((0, path[0], path[1], r), (1, path[-1], path[-2], tip)):
        if cuts[end]:
            cut(m, a, unit(sub(a, b)), k*.93)
    return path


def cut(m, at, way, r, color=PALE):
    """The pale end of a twig, with a darker heart."""
    first = len(m.points)
    m.profile(at, [(0, r, .82), (r*.12, r*.86, 1.02), (r*.13, r*.5, .92), (r*.14, r*.34, 1.04), (r*.14, r*.08, .86)], color, 10, way, ref=X if abs(way[0]) < .8 else Y)
    plainly(m, first)


def bind(m, at, axis, r, turns=3.5, thick=.004, color=ROPE, tail=True, seed=0.0):
    """Cord wound around something, with a short end that sticks out."""
    first = len(m.points)
    axis = unit(axis)
    count = max(12, round(turns*7))
    path = []
    for i in range(count+1):
        a = i/count*turns*tau+seed
        path.append((add(at, turning(axis, r+thick*.6, a), mul(axis, (i/count-.5)*turns*thick*1.75)), thick*(1+.08*(-1)**i), .96+.09*(i % 2)))
    if tail:
        out = unit(sub(path[-1][0], add(at, mul(axis, .5*turns*thick*1.75))))
        path.append((add(path[-1][0], mul(out, thick*2.6), (0, -thick*2, 0)), thick*.9, 1))
        path.append((add(path[-1][0], mul(out, thick*1.6), (0, -thick*4, 0)), thick*.8, 1.05))
    m.sweep(path, color, 6, axis)
    plainly(m, first)


def cord(m, points, r, color=ROPE, seed=0.0, n=6):
    """A twisted cord."""
    first = len(m.points)
    m.sweep([(p, r*(1+.07*(-1)**i), .95+.1*(i % 2)) for i, p in enumerate(points)], color, n, X if abs(unit(sub(points[-1], points[0]))[0]) < .8 else Z)
    plainly(m, first)


def grassy(m, root, tip, width, color, lift=.3, foot=.66):
    """One blade of grass, bent and folded, in as few points as it takes."""
    way = sub(tip, root)
    across = unit(cross(way, Y) if abs(way[0])+abs(way[2]) > 1e-5 else X)
    out = unit(cross(across, way))
    if out[1] < 0:
        out = mul(out, -1)
    base = tone(color)
    first = len(m.points)
    rings = []
    for t, w, s in ((0, .7, foot), (.35, 1, max(.9, foot)), (.7, .74, 1.06)):
        c = add(root, mul(way, t), (0, lift*sin(pi*t)*way[1]*.5, 0))
        rings.append([m.point(add(c, mul(across, -width*w)), mul(base, s)), m.point(add(c, mul(out, -width*w*.35)), mul(base, s*.84)), m.point(add(c, mul(across, width*w)), mul(base, s*1.05)),
                      m.point(add(c, mul(out, width*w*.12)), mul(base, s*.93))])
    end = m.point(tip, mul(base, 1.2))
    faces = []
    for a, b in zip(rings, rings[1:]):
        for i in range(4):
            faces += [(a[i-1], b[i], a[i]), (b[i], a[i-1], b[i-1])]
    faces += [(rings[-1][i-1], end, rings[-1][i]) for i in range(4)]
    p, q, r = (m.points[k] for k in faces[0])
    heart = mul(add(*(m.points[k] for k in rings[0]+rings[1])), 1/8)
    if sum(u*v for u, v in zip(cross(sub(q, p), sub(r, p)), sub(mul(add(p, q, r), 1/3), heart))) < 0:
        faces = [f[::-1] for f in faces]
    m.faces.extend(faces)
    plainly(m, first)


def tuft(m, x, y, z, count, high, rng, colors=LAWN, spread=.6, width=.006, foot=.66):
    """Blades that come up together and lean apart."""
    turn = rng.uniform(0, tau)
    for i in range(count):
        a = turn+i*tau/count+rng.uniform(-.35, .35)
        h = high*rng.uniform(.72, 1)
        lean = h*spread*rng.uniform(.55, 1.15)
        grassy(m, (x+.006*cos(a), y-.008, z+.006*sin(a)), (x+lean*cos(a), y+h, z+lean*sin(a)), width*rng.uniform(.85, 1.2), colors[(i+int(turn*3)) % len(colors)], .45, foot)


def petals(m, at, facing, r, count, color, eye=None, wide=.62, cup=.25, start=0.0, notch=.0, rows=4, columns=3, eye_r=.2, deep=None):
    """An open flower with separate, overlapping petals around its eye."""
    first = len(m.points)
    facing = unit(facing)
    side, over = aim(facing)
    base, throat = tone(color), tone(deep or color, .8 if not deep else 1)
    for k in range(count):
        a = start+k*tau/count
        out, along = add(mul(side, cos(a)), mul(over, sin(a))), add(mul(side, -sin(a)), mul(over, cos(a)))
        lean = 1+.12*sin(5*k+start)

        def place(u, v):
            s = 2*v-1
            reach = r*lean*(.08+.92*u)*(1-.13*s*s*u-notch*(1-abs(s))*u*u)
            w = r*wide*sin(pi*min(1, .13+.72*u))**.8*s
            return add(at, mul(out, reach), mul(along, w), mul(facing, r*(cup*u*u+.09*u*s*s+.05*s)))
        sheet(m, rows, columns, place, lambda u, v: mul(mix(throat, base, smooth(.1, .5, u)), .88+.18*u-.07*(1-abs(2*v-1))), False, back=r*.035)
    if eye:
        m.profile(at, [(r*.01, r*eye_r, .8), (r*.12, r*eye_r*.75, 1.05), (r*.16, r*.01, 1.05)], eye, 7, facing, ref=side, caps=False)
    plainly(m, first)


def pack(count, inside, size, seed, turns=160):
    """Spreads circles over a shape until they hardly overlap. "inside" pulls a point back into the shape."""
    rng = random.Random(seed)
    spots = [[rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(*size)] for _ in range(count)]
    spots.sort(key=lambda s: -s[2])
    for s in spots:
        s[0], s[1] = inside(s[0], s[1], s[2], True)
    for _ in range(turns):
        for i, a in enumerate(spots):
            for b in spots[:i]:
                dx, dz = a[0]-b[0], a[1]-b[1]
                far = sqrt(dx*dx+dz*dz) or 1e-6
                gap = a[2]+b[2]-far
                if gap > 0:
                    k = .5*gap/far
                    a[0] += dx*k; a[1] += dz*k; b[0] -= dx*k; b[1] -= dz*k
        for s in spots:
            s[0], s[1] = inside(s[0], s[1], s[2], False)
    return spots


def cobble(m, spots, index, height, color, gap=.006, edge=None, lay=None, n=15, seed=0.0, sink=.012, tight=1.22):
    """One flat pebble that fits between its neighbors. "edge" gives how far the border is in a direction."""
    x, z, r = spots[index]
    reach = []
    for j in range(n):
        a = j*tau/n
        ux, uz = cos(a), sin(a)
        near = (r*tight)**-7
        for k, (p, q, s) in enumerate(spots):
            dx, dz = p-x, q-z
            far = sqrt(dx*dx+dz*dz)
            if k == index or far > 3*(r+s):
                continue
            c = (dx*ux+dz*uz)/far
            if c > .12:
                near += (far*r/(r+s)/c)**-7
        if edge:
            near += max(1e-4, edge(x, z, ux, uz))**-7
        reach.append(max(r*.35, near**(-1/7)-gap/2))
    lay = lay or (lambda x, y, z: (x, y, z))
    base = tone(color)
    first = len(m.points)
    rings = []
    tip_x, tip_z = .1*sin(seed*3.3), .1*cos(seed*2.1)
    for k, h, s in ((1, None, .6), (1, .3, .82), (.94, .72, .98), (.8, .95, 1.06), (.42, 1.0, 1.02)):
        ring = []
        for j in range(n):
            a = -j*tau/n
            q = reach[-j % n]*k
            px, pz = x+q*cos(a), z+q*sin(a)
            y = -sink if h is None else height*(h+tip_x*k*cos(a)+tip_z*k*sin(a))
            ring.append(m.point(lay(px, y, pz), mul(base, s*(1+.05*wander(30*px+seed, 9*k, 30*pz)))))
        rings.append(ring)
    tip = m.point(lay(x, height*1.0, z), mul(base, 1.0))
    for a, b in zip(rings, rings[1:]):
        m.strip(a, b)
    for j in range(n):
        m.faces.append((rings[-1][j-1], rings[-1][j], tip))
    clean(m, first)


def pebble(m, at, size, color, seed=0.0, turn=0.0, n=13, rows=8, moss=0.0, lean=0.0):
    """A worn pebble, seen from all sides. "moss" is how much of its shoulder is green."""
    first = len(m.points)
    c, s = cos(turn), sin(turn)
    base = tone(color)

    def place(u, v):
        b, a = pi*u, tau*v
        w = (sin(b)*cos(a), cos(b), sin(b)*sin(a))
        k = 1+.09*wander(1.1*w[0]+seed, .9*w[1]+seed*2, 1.3*w[2])+.05*wander(2.2*w[2]+seed, w[0], w[1])
        x, y, z = (size[i]*w[i]*k*(1 if i == 1 else (abs(w[0])**4+abs(w[2])**4+1e-9)**0) for i in range(3))
        y += lean*x
        return add(at, (c*x+s*z, y, -s*x+c*z))

    def shade(u, v):
        up = cos(pi*u)
        q = mul(base, .86+.16*smooth(-1, .7, up)+.05*wander(seed+3*u, 5*v, seed))
        # A paler vein crosses some of them.
        q = mix(q, tone("efe6d6"), .5*(seed*7 % 3 < 1)*smooth(.93, 1, cos(tau*v+2.5*u+seed)))
        return mix(q, tone("8fa24a"), moss*smooth(.35, .8, up+.35*wander(4*v*tau, seed, 3*u)))
    skin(m, rows, n, lambda u, v: place(u, v), shade, ("heart", at))
    clean(m, first)


def cushion_moss(m, at, size, seed=0, count=70, length=.02, width=.01, colors=("425c26", "88993f")):
    """A deep cushion of moss: soft domes that have grown together, and a few shoots. "count" is its detail."""
    first = len(m.points)
    lumps = max(5, min(26, count//4))
    spots = [(sqrt((i+.4)/lumps), i*GOLDEN+seed, .8+.5*((i*.389+seed*.3) % 1)) for i in range(lumps)]
    rows, columns = (5, 16) if count < 45 else (8, 25)

    def swell(k, a):
        x, z = k*cos(a), k*sin(a)
        near = min(((x-q*cos(b))**2+(z-q*sin(b))**2)/w for q, b, w in spots)
        return sqrt(max(0, 1-near*lumps*.62))

    def place(u, v):
        a = tau*v
        k = u*(1+.1*sin(3*a+seed)+.06*sin(5*a+2*seed))
        h = (1-u**2.6)*(.66+.34*swell(k, a))-.3*(u > .99)
        return at[0]+size[0]*k*cos(a), at[1]+size[1]*h, at[2]+size[2]*k*sin(a)

    def shade(u, v):
        a = tau*v
        return mul(mix(tone(colors[0]), tone(colors[1]), .1+.75*swell(u, a)+.15*(1-u)), 1+.09*wander(9*u*cos(a)+seed, 2*seed, 9*u*sin(a)))
    skin(m, rows, columns, place, shade, Y)
    for i in range(count//6 if colors[0] == "425c26" else 0):
        q, a = .85*sqrt((i+.5)/(count//6)), i*GOLDEN+seed*2
        p = place(q, (a/tau) % 1)
        t = size[1]*.32+.003
        grassy(m, add(p, (0, -.002, 0)), add(p, (.4*t*cos(a), t, .4*t*sin(a))), t*.17, ("a5b659", "8fa348")[i % 2])
    clean(m, first)


def toadstool(m, at, axis, r, dome, rise, colors, gills=18, umbo=0.0, lip=.05, wavy=.02, seed=0.0, stem=.14, fine=6, streaks=.0, spread=None, rows=11, notch=0.0, deep=.075):
    """A cap on its stalk's tip "at": skin above, real gills or pores below. "dome" bends its skin and "rise"
    is how high it is. "colors" are for the rim, the middle and the gills."""
    first = len(m.points)
    axis = unit(axis)
    side, over = aim(axis, Z)
    rim, middle, below = (tone(c) for c in colors)

    def edge(a):
        return r*(1+wavy*(sin(3*a+seed)+.6*sin(5*a+2*seed)+.4*sin(8*a+seed)))*(1-notch*max(0, cos(a))**6)

    def height(k, a):
        return rise*(1-k**dome)+umbo*exp(-(k/.3)**2)+r*wavy*1.3*k**3*sin(4*a+seed)

    def spot(k, a, h):
        q = edge(a)*k
        return add(at, mul(side, q*cos(a)), mul(over, q*sin(a)), mul(axis, h))
    n = 36 if r < .15 else 60

    def top(u, v):
        a = tau*v
        k = sin(u*pi/2)**.9
        return spot(k, a, height(k, a))
    skin(m, rows, n, top, lambda u, v: mul(mix(middle, rim, smooth(.05, .75, sin(u*pi/2)**.9)), (.96+.1*(1-u))*(1+streaks*sin(gills*tau*v)*smooth(.5, 1, u)+.05*wander(3*u, 2*cos(tau*v), 2*sin(tau*v)+seed))), axis)
    columns = gills*fine
    deep *= r

    def under(u, v):
        a = tau*v
        k = 1-u*(1-stem)
        ridge = abs(sin(gills*pi*v))**.8
        roof = height(1, a)-lip*r*(u > 0)+rise*.62*smooth(1, .2, k)*(u > .1)
        return spot(k*(1 if u else 1), a, roof-deep*(1-ridge)*smooth(1, .82, k)*smooth(stem*.8, stem*2, k))
    skin(m, 6, columns, under, lambda u, v: mul(below if u > .08 else mix(rim, below, .4), .62+.42*(1-abs(sin(gills*pi*v))**.8)-.12*u), mul(axis, -1))
    plainly(m, first)


def leaf_litter(m, at, turn, size, color, seed=0.0, teeth=.0, curl=.12):
    first = len(m.points)
    way = (cos(turn), .05*sin(seed*3), sin(turn))
    blade(m, add(at, mul(way, -size*.5)), add(at, mul(way, size*.5)), size*.27, color, curl=curl, teeth=teeth, rows=9, columns=6, veins=5)
    tail = add(at, mul(way, -size*.5))
    m.sweep([(add(tail, mul(way, size*.03)), size*.022, .9), (add(tail, mul(way, -size*.14), (0, size*.02, 0)), size*.016, .85), (add(tail, mul(way, -size*.24), (0, size*.05, 0)), size*.02, .8)], color, 5, Y)
    plainly(m, first)


def clover_leaf(m, foot, top, size, color, turn=0.0):
    first = len(m.points)
    m.cord([foot, top], size*.07, "7d9a55", 5)
    for k in range(3):
        a = turn+k*tau/3
        way = (cos(a), .12, sin(a))

        def place(u, v):
            s = 2*v-1
            w = size*.52*sin(pi*(.06+.74*u))**.8*s
            out = size*(u*.95-.13*u*u*(1-abs(s))**1.5)
            return add(top, mul(way, out), (-sin(a)*w, size*(.1*abs(s)+.1*sin(pi*u)), cos(a)*w))
        sheet(m, 5, 4, lambda u, v: place(u, 1-v), lambda u, v: mix(mul(tone(color), .85+.2*u), tone("b9cf96"), .5*smooth(.12, .0, abs(u-.55+.25*abs(2*v-1)))), False, back=size*.02)
    plainly(m, first)


# --- 1. Fairy ring -------------------------------------------------------------------------

def fairy_ring():
    m = Relief()
    rng = random.Random(3)

    def edge(a):
        """Where the ring's own ground runs out, behind the tufts and nowhere near a circle."""
        return .465*(1+.035*sin(5*a+.4)+.03*sin(8*a+2)+.02*sin(13*a+1))

    def ground(q, a):
        """The lawn itself shows through the ring: a skin of its own always looked like a mat."""
        x, z = q*cos(a), q*sin(a)
        return max(-.012, .004+.0015*wander(15*x, 1, 15*z)-.016*smooth(.9, 1.02, q/edge(a)))

    # The ring's own grass stands in clumps, each of its own size, with gaps where only short grass grows.
    lush = ("b3cf62", "a3c257", "c0d86f", "98b850")
    pale = ("bdd56a", "cbe07a", "aecb60")
    a = .2
    for i, (gap, far, count) in enumerate(((.0, .2, 11), (.52, .13, 6), (.36, .09, 4), (.5, .22, 13), (.6, .1, 5), (.33, .15, 8), (.47, .08, 4), (.42, .2, 11), (.62, .12, 6), (.36, .17, 9), (.5, .09, 4), (.4, .19, 10), (.56, .12, 6), (.36, .1, 5))):
        a += gap
        middle = .515+.03*sin(4.1*i)
        for k in range(count):
            b = a+far*max(-1, min(1, rng.gauss(0, .55)))
            q = max(.44, min(.585, middle+rng.gauss(0, .036)))
            # Three lengths: the longest in the heart of a clump, the shortest around it.
            high = (.1, .068, .042)[min(2, int(3.2*abs(b-a)/far+rng.uniform(-.25, .8)))]
            tuft(m, q*cos(b), 0, -q*sin(b), 3+k % 3, high, rng, lush, .7, .0082 if high > .05 else .007, .92)
    # Short grass all the way round ties the clumps together.
    for i in range(112):
        b = i*tau/112+rng.uniform(-.05, .05)
        q = edge(b)*rng.uniform(.93, 1.05)
        tuft(m, q*cos(b), 0, -q*sin(b), 2+i % 3, rng.uniform(.026, .056), rng, pale, 1.1, .0055, .95)
    for i in range(16):
        b, q = i*GOLDEN*1.7+.4, rng.uniform(.57, .62)
        tuft(m, q*cos(b), 0, -q*sin(b), 2+i % 2, rng.uniform(.035, .06), rng, pale, 1.0, .0058, .95)
    for i in range(13):
        b = i*GOLDEN+rng.uniform(-.3, .3)
        q = .38*sqrt((i+.6)/22)*rng.uniform(.8, 1.08)
        tuft(m, q*cos(b), 0, -q*sin(b), 3+i % 3, rng.choice((.035, .05, .07)), rng, pale, .95, .006, .95)
    for i, (q, a, s) in enumerate(((.22, .6, .024), (.27, .75, .02), (.24, .95, .022), (.33, 3.6, .024), (.29, 3.75, .02), (.36, 5.2, .021), (.4, 2.3, .022), (.37, 2.45, .019))):
        foot = (q*cos(a), 0, -q*sin(a))
        clover_leaf(m, foot, add(foot, (.004, .024+.006*(i % 3), .004)), s, ("8fbb5c", "9dc868")[i % 2], i*1.3)
    for i, a in enumerate((.35, 1.5, 2.9, 4.3, 5.6)):
        q = .5+.03*sin(3*i)
        cushion_moss(m, (q*cos(a), .004, -q*sin(a)), (.05+.012*(i % 2), .026, .038), i, 60, .015, .0085, ("7d9a3e", "b4cc5c"))
    for i, (q, a, t, s, c) in enumerate(((.42, 1.05, 2.2, .1, "c98a3e"), (.57, 2.55, .4, .115, "b9683a"), (.3, 4.6, 3.9, .085, "d3a04a"), (.55, 5.15, 1.5, .1, "a9583a"))):
        leaf_litter(m, (q*cos(a), max(0, ground(q, a))+.022, -q*sin(a)), t, s, c, i, .15)
    save(m, "fairy_ring")

    # Marasmius oreades: tan caps with a knob in the middle, and few, broad gills.
    for k, (high, r, dome, rise, lean, tint) in enumerate(((.22, .06, 2.6, .017, .1, ("b07f50", "83502b")), (.17, .05, 2.3, .024, -.18, ("b98854", "8b592f")),
                                                       (.135, .042, 2.4, .027, .24, ("ab7646", "7a4926")), (.1, .029, 2.7, .031, -.12, ("a06a3c", "703f20")))):
        m = Relief()
        axis = unit((lean*1.2, 1, .1*sin(2*k+1)))
        top = (lean*.22, high-rise-.004, 0)
        knee = add(top, mul(axis, -high*.55), (0, 0, .006*sin(3*k)))
        path = [add(mul((0, -.02, 0), (1-t)**2), mul(knee, 2*t*(1-t)), mul(top, t*t)) for t in (i/14 for i in range(15))]+[add(top, mul(axis, rise*.6))]
        thick = .0036+.0007*(3-k)
        first = len(m.points)
        m.sweep([(p, thick*(1.35-.35*smooth(0, 4, i)+.15*smooth(9, 12, i)), .8+.25*i/16) for i, p in enumerate(path)], "ecd6ae", 11, X)
        plainly(m, first)
        toadstool(m, top, axis, r, dome, rise, (tint[0], tint[1], "fbeccb"), 15+(k < 2)*3, rise*.42, .05, .022, k*1.7, .1, 6, .1)
        # Down at its foot, and a blade or two of grass that it pushed aside.
        for i in range(5):
            a = i*GOLDEN+k
            grassy(m, (.008*cos(a), -.012, .008*sin(a)), (.03*cos(a), .025+.012*(i % 2), .03*sin(a)), .0045, DEEP[i % 3])
        save(m, "fairy_ring_cap_%d" % k)


# --- 2. Puddle pond ------------------------------------------------------------------------

POND = .05


def pond_edge(a):
    return .325*(1+.09*cos(2*a+.5)+.06*sin(3*a+1)+.03*sin(5*a)), .275*(1+.07*cos(2*a+.5)+.06*sin(3*a+1)+.03*sin(5*a))


def forget_me_nots(m, foot, count, high, seed=0):
    """Soft leaves and curled sprays of small blue flowers."""
    for i in range(4):
        a = i*GOLDEN+seed
        first = len(m.points)
        blade(m, foot, add(foot, (.07*cos(a), .035+.02*(i % 2), .07*sin(a))), .013, GREEN[i % 3], curl=.2, veins=0, rows=6, columns=4)
        plainly(m, first)
    for i in range(count):
        a = i*tau/count+seed
        top = add(foot, (.035*cos(a)+.01, high*(.8+.2*sin(3*i+seed)), .035*sin(a)))
        first = len(m.points)
        m.sweep([(foot, .003, .8), (add(mul(foot, .5), mul(top, .5), (.006, .012, 0)), .0027, 1), (top, .002, 1)], "7f9f58", 5, X)
        plainly(m, first)
        for k in range(3):
            b = k*GOLDEN+i
            at = add(top, (.017*cos(b)*(k > 0), .006-.007*k, .017*sin(b)*(k > 0)))
            petals(m, at, (cos(b)*.6*(k > 0), 1, sin(b)*.6*(k > 0)+.2), .0135, 5, ("6fa3d6", "85b3df", "6fa3d6", "b9a3d8")[k], "f0c955", .7, .1, b, rows=2, columns=2, eye_r=.26)


def water_mint(m, foot, high, seed=0, lean=(0, 0)):
    """Square stalk, toothed leaves in crossing pairs and a round lilac head on top."""
    def stem(t):
        return add(foot, (lean[0]*t*t, high*t, lean[1]*t*t))
    first = len(m.points)
    m.sweep([(stem(i/6), .0052-.0018*i/6, .8+.05*i) for i in range(7)], "8d5f4e", 6, X)
    plainly(m, first)
    for i in range(5):
        t = .2+.155*i
        for s in (0, pi):
            a = seed+i*pi/2+s
            size = .07*(1-.55*abs(t-.4)-.25*(i == 4))
            first = len(m.points)
            blade(m, stem(t), add(stem(t), (size*cos(a), size*.42, size*sin(a))), size*.29, ("5f8f52", "74a35c")[i % 2], curl=.22, teeth=.25, veins=4, rows=5, columns=4, heart=.2)
            plainly(m, first)
    for at, r in ((stem(1.0), .021), (stem(.86), .013)):
        first = len(m.points)
        ball(m, at, (r*.72, r*.7, r*.72), "7d6a94", 9)
        for i in range(20 if r > .015 else 9):
            n = 20 if r > .015 else 9
            y = 1-1.85*(i+.5)/n
            a = i*GOLDEN
            q = sqrt(max(0, 1-y*y))
            way = (q*cos(a), y, q*sin(a))
            m.profile(add(at, mul(way, r*.55)), [(0, r*.09, .75), (r*.35, r*.12, 1), (r*.52, r*.24, 1.12), (r*.5, r*.05, .8)], ("a98ac2", "bd9fd0", "9b7bb8")[i % 3], 5, way, ref=X if abs(way[0]) < .8 else Y, caps=False)
        plainly(m, first)


def puddle_pond():
    m = Relief()

    def bed(u, v):
        a = tau*v
        rx, rz = pond_edge(a)
        # The bank runs out into the lawn, further in some places than in others.
        far = 1.33+.07*sin(4*a+1)+.05*sin(7*a)+.035*sin(13*a+2)
        k = 1.06*u/.7 if u < .7 else 1.06+(far-1.06)*(u-.7)/.3
        y = .012+.04*smooth(.45, 1.0, k)-.064*smooth(1.04, far, k)
        return rx*k*cos(a), y+.004*wander(12*k*cos(a), 3, 12*k*sin(a)), rz*k*sin(a)

    def mud(u, v):
        x, y, z = bed(u, v)
        rx, rz = pond_edge(tau*v)
        k = sqrt((x/rx)**2+(z/rz)**2)
        return mul(mix(mix(tone("4f5f4a"), tone("6d5f48"), smooth(.35, .85, k)), tone("93b552"), smooth(.98, 1.1, k)), 1+.1*wander(14*x, 2, 17*z))
    skin(m, 18, 68, bed, mud, Y)
    clean(m)
    rng = random.Random(8)
    # Pebbles of every size around the water, big ones and small ones as they came.
    sizes = (.062, .04, .03, .055, .034, .046, .026, .065, .036, .03, .05, .042, .028, .058, .033, .044, .06, .027, .038, .052, .031, .064, .035, .047, .029)
    total, gone = sum(sizes), 0
    for i, wide in enumerate(sizes):
        a = (gone+wide/2)/total*tau
        gone += wide
        rx, rz = pond_edge(a)
        k = 1.0+.045*sin(i*1.7)
        around = atan2(rz*cos(a), -rx*sin(a))
        pebble(m, (rx*k*cos(a), .03+.006*sin(3*i), rz*k*sin(a)), (wide, .018+.42*wide, .026+.3*wide), PEBBLES[(i*3+i//4) % 5], i, -around+.25*sin(5*i), moss=.55*(i % 4 == 1), lean=.12*sin(4*i), n=11, rows=7)
    # A few heaps further out, where somebody left off. Elsewhere the grass comes up to the bank.
    for g, (a0, k0, heap) in enumerate(((1.95, 1.17, (.045, .028, .02, .016)), (.95, 1.2, (.034, .022)), (3.45, 1.19, (.038, .026, .018)), (5.0, 1.18, (.05, .03, .02)), (6.1, 1.2, (.03, .02, .036)))):
        rx, rz = pond_edge(a0)
        cx, cz = rx*k0*cos(a0), rz*k0*sin(a0)
        for j, q in enumerate(heap):
            b = g*1.7+j*2.2
            far = 0 if not j else heap[0]*1.05+q*.85
            pebble(m, (cx+far*cos(b), .024-.006*(j > 0), cz+far*sin(b)), (q*1.15, q*.72, q*.95), PEBBLES[(g*2+j*3+1) % 5], g*7+j+30, b, n=10, rows=6, moss=.4*(j == 0 and g % 2))
    for i in range(16):
        a, q = i*GOLDEN, .8*sqrt((i+.5)/16)
        rx, rz = pond_edge(a)
        s = .012+.008*((i*.37) % 1)
        pebble(m, (rx*q*cos(a), .016, rz*q*sin(a)), (s*1.3, s*.6, s), ("8f9688", "a39c86", "7d8a7c")[i % 3], i+60, i, n=9, rows=6)
    for i, (a, k, r) in enumerate(((2.5, 1.18, .07), (3.0, 1.3, .055), (5.45, 1.22, .06), (.5, 1.26, .055), (1.35, 1.32, .05))):
        rx, rz = pond_edge(a)
        cushion_moss(m, (rx*k*cos(a), .03, -rz*k*sin(a)*-1), (r, .04, r*.75), i+2, 90, .017, .009)
    # Plants with their feet in the water at the back.
    for i, (x, z, h, lean) in enumerate(((-.235, -.17, .3, (-.03, -.02)), (-.175, -.205, .25, (.02, -.035)), (-.27, -.19, .17, (-.05, -.03)))):
        water_mint(m, (x, .02, z*1.12), h, i*.7, lean)
    forget_me_nots(m, (.27, .03, -.225), 4, .135, .3)
    forget_me_nots(m, (.335, .03, -.16), 3, .1, 1.2)
    forget_me_nots(m, (-.35, .02, .14), 3, .085, 2.2)
    for i in range(34):
        a = i*tau/34+rng.uniform(-.1, .1)
        rx, rz = pond_edge(a)
        k = rng.uniform(1.2, 1.46)
        tuft(m, rx*k*cos(a), .0, rz*k*sin(a), 3+i % 3, rng.uniform(.04, .08), rng, LAWN, .75, .0065)
    # A hazel twig for a rod, wedged between two pebbles, with a rosehip for a float.
    path = twig(m, [(.42, .01, .15), (.345, .085, .115), (.22, .185, .055), (.07, .235, .0)], .0085, .003, HAZEL, 1.4, n=9)
    bind(m, path[6], sub(path[7], path[5]), .0075, 3, .003, "b9604a")
    tip = path[-1]
    bind(m, path[-2], sub(path[-1], path[-2]), .0035, 2.5, .0018, CREAM, tail=False)
    first = len(m.points)
    m.sweep([(tip, .0014, 1), (add(tip, (-.004, -.09, .004)), .0013, 1), ((.06, POND+.014, .008), .0014, 1)], "f3ead8", 5, X)
    m.profile((.06, POND+.004, .008), [(-.011, .002, .8), (-.008, .0085, .95), (0, .0115, 1), (.006, .0095, 1.08), (.0095, .005, 1.05), (.0105, .001, .9)], "c4432f", 13)
    for k in range(5):
        a = k*tau/5
        grassy(m, (.06, POND+.0125, .008), (.06+.007*cos(a), POND+.018, .008+.007*sin(a)), .0014, "5f4030")
    plainly(m, first)
    save(m, "puddle_pond")

    m = Relief()

    def face(u, v):
        a = tau*v
        rx, rz = pond_edge(a)
        q = 1.07*u
        # One small ring runs out from the float.
        x, z = rx*q*cos(a), rz*q*sin(a)
        d = sqrt((x-.06)**2+(z-.008)**2)
        return x, POND+.0016*sin(d*150)*exp(-(d/.07)**2), z
    skin(m, 22, 56, face, lambda u, v: tone("8fb8bd"), Y)
    clean(m)
    save(m, "puddle_pond_water")

    # A boat is a leaf that has dried into a curl. Its waterline is at the origin.
    for k, (hull, deep, sail) in enumerate((("a9693a", "8a4f2c", "d9553f"), ("6d9650", "527a40", "efd9e2"))):
        m = Relief()

        def boat(u, v):
            t, s = 2*u-1, 2*v-1
            w = .0275*max(0, 1-abs(t)**(2.3 if t > 0 else 3.2))**.75
            y = -.0125+.026*abs(s)**2.1*(1-.3*abs(t))+.034*abs(t)**3.2+.0015*sin(18*t)*abs(s)
            return t*.06, y, s*w*(1+.12*abs(s))
        first = len(m.points)

        def veins(u, v):
            t, s = 2*u-1, abs(2*v-1)
            rib = smooth(.12, .0, s)
            side = smooth(.75, 1, cos(tau*(5*t-1.1*s)))*(s > .08)
            return mul(mix(mix(tone(hull), tone(deep), .5*smooth(.2, .9, s)), tone("dcb27a" if not k else "a9c27c"), .8*rib+.35*side), .9+.2*s)
        sheet(m, 22, 14, boat, veins, False, back=.0022)
        m.sweep([((.057, .017, 0), .0024, .9), ((.068, .028, 0), .0022, 1), ((.074, .042, 0), .0028, 1.05)], deep, 7, Z)
        plainly(m, first)
        twig(m, [(.006, -.011, 0), (.007, .035, .001), (.003, .084, 0)], .0026, .0016, HAZEL, k, n=8)
        bind(m, (.0062, -.0085, 0), Y, .0032, 2.5, .0014, '8a9a50', tail=False)
        first = len(m.points)

        def cloth(u, v):
            # A petal, threaded on the mast at its foot and its tip, and filled by the wind.
            s = 2*v-1
            w = .031*sin(pi*(.1+.8*u))**.6*(1+.15*(1-u)) if not k else .029*sin(pi*(.07+.88*(1-u)))**.8
            return .0045+.017*sin(pi*u)*(1-.55*s*s)-.003*u, .017+.061*u+.004*(1-s*s)*(u > .9), s*w
        sheet(m, 12, 10, cloth, lambda u, v: mul(mix(tone(sail), tone("7a2f28" if not k else "c98aa8"), .6*smooth(.35, 0, u)), .9+.16*u+.07*cos(9*(2*v-1)*(1.2-u))), False, back=.0011)
        plainly(m, first)
        for y in (.0185, .076):
            bind(m, (.006, y, 0), Y, .0026, 2, .0011, ROPE, tail=False)
        cord(m, [(.003, .08, 0), (.034, .048, 0), (.06, .024, 0)], .0008)
        save(m, "leaf_boat_%d" % k)


# --- 3. Twig bridge ------------------------------------------------------------------------

def twig_bridge():
    m = Relief()

    def arch(x, up=0.0):
        """The bridge goes up and down along X."""
        k = x/.43
        return .025+.125*(1-k*k)+up

    def slope(x):
        return unit((1, -.25*x/.43/.43, 0))
    for s in (-1, 1):
        for q, r in ((-.0, .0165), (.021, .012)):
            z = s*(.118-q)
            twig(m, [(x, arch(x, -.022-.3*q), z+.004*sin(9*x+s)) for x in (-.45, -.34, -.2, -.06, .08, .22, .34, .45)], r, r*.86, (BARK, "8b6546")[q > 0], s*.7+q*40, steps=3, n=10)
    # The deck: round twigs side by side, none of them quite as long as the next.
    count = 27
    for i in range(count):
        x = -.4+.8*i/(count-1)
        r = .0138+.0022*sin(i*2.7)
        y = arch(x)+.0008
        a, b = .148+.012*sin(i*1.9), .148+.012*cos(i*2.6)
        twig(m, [(x-.003*sin(i), y, -a), (x+.004*sin(2*i), y+.002, 0), (x+.003*sin(i*3), y, b)], r, r*.92, ("a67c52", "93694a", "b58b5c", "86603f")[(i*3+i//5) % 4], i*.7, steps=3, n=8, knots=.1)
    # Cord goes over and under the deck, once along each side.
    for s in (-1, 1):
        first = len(m.points)
        path = []
        for i in range(count*4-3):
            x = -.4+.8*i/(4*(count-1))
            path.append(((x, arch(x)+.0025+.0145*cos(i*pi/2)*(1 if i % 4 != 2 else .2), s*.112), .0036, .95+.1*(i % 2)))
        m.sweep(path, ROPE, 6, Z)
        plainly(m, first)
    posts = (-.355, -.12, .12, .355)
    for s in (-1, 1):
        rails = []
        for i, x in enumerate(posts):
            foot = arch(x, -.05)
            top = .195 if i in (0, 3) else .305
            lean = .012*s*(1+.4*sin(i*3))
            path = twig(m, [(x, foot, s*.142), (x+.006*sin(5*i+s), (foot+top)/2, s*.146), (x+.004*sin(i), top+.028, s*.142+lean)], .0115, .009, ("8a6142", "7a5539")[i % 2], i+s, n=10)
            bind(m, (x, arch(x, -.006), s*.1385), (0, 1, 0), .0135, 3, .0042, seed=i)
            rails.append((x+.004*sin(i), top, s*(.153+.003*i % 2)+lean*.6))
        # The upper rail is one bent hazel rod. The lower one is thinner.
        hand = [(-.435, .148, s*.158)]+[(x, y, s*.163) for x, y, z in rails[:2]]+[(0, .322, s*.163)]+[(x, y, s*.163) for x, y, z in rails[2:]]+[(.435, .148, s*.158)]
        twig(m, hand, .0098, .0085, HAZEL, s*.4, steps=4, n=10)
        low = [(-.375, .115, s*.158)]+[(x, arch(x)+.052+(.02 if abs(x) < .2 else -.012), s*.159) for x in posts]+[(.375, .115, s*.158)]
        twig(m, low, .0066, .006, "a1774c", s, steps=4, n=9)
        for i, (x, y, z) in enumerate(rails):
            bind(m, (x, y, s*.153), unit((1, .55*(-1)**i, 0)), .017, 3.2, .0042, seed=i*2+s)
            bind(m, (x, arch(x)+.052+(.02 if abs(x) < .2 else -.012), s*.152), unit((1, .6*(-1)**(i+1), 0)), .0135, 2.2, .0036, seed=i)
    # Both ends rest on pebbles, with moss that has begun to climb.
    for i, (x, z, w) in enumerate(((-.445, -.1, .05), (-.45, .01, .044), (-.44, .11, .048), (.445, .1, .05), (.45, -.02, .046), (.44, -.12, .044))):
        pebble(m, (x*.985, .004, z), (w*.72, .022, w), PEBBLES[(i*2) % 5], i+3, .3*sin(i), moss=.4*(i % 2))
    for i, (x, z, r) in enumerate(((-.41, .15, .05), (.4, -.155, .055), (.425, .15, .04), (-.42, -.15, .036))):
        cushion_moss(m, (x, .008, z), (r, .034, r*.6), i, 80, .017, .009)
    for i in range(18):
        a = i*GOLDEN
        x, z = (-.43, .43)[i % 2]+.03*cos(a), .16*sin(a)
        grassy(m, (x, -.006, z), (x+.02*cos(3*a), .05+.02*sin(i), z+.025*sin(2*a)), .006, GREEN[i % 3])
    # A violet has come up beside the first step.
    for i in range(4):
        a = i*1.7+.4
        first = len(m.points)
        blade(m, (.4, .005, .185), (.4+.045*cos(a), .035, .185+.035*sin(a)), .02, GREEN[i % 3], curl=.25, veins=3, rows=7, columns=5, heart=.6)
        plainly(m, first)
    for i, (dx, h, dz) in enumerate(((-.018, .075, .016), (.016, .062, .02))):
        first = len(m.points)
        m.sweep([((.4, .0, .185), .0026, .8), ((.4+dx, h, .185+dz*.4), .0023, 1), ((.4+dx, h-.004, .185+dz), .002, 1)], "7f9f58", 5, X)
        plainly(m, first)
        petals(m, (.4+dx, h-.004, .185+dz), (.3*sin(3*i), .25, 1), .02, 5, "7e67b4", "f0b64a", .52, .12, pi/2, rows=3, columns=2, eye_r=.16, deep="e6dcf0")
    save(m, "twig_bridge")


# --- 4. Pebble path ------------------------------------------------------------------------

def pebble_path():
    half, deep = .4, .15
    for part in range(2):
        m = Relief()

        def wave(x, side):
            """How far the soil goes on one side. Both ends of every panel are alike, so that panels join."""
            loose = smooth(0, .13, half-abs(x))
            return .137+loose*(.021*sin(13*x+2.1*side+1.9*part)+.012*sin(31*x+side*1.3+part))

        def jut(x, z):
            """Here and there a stone lies outside the row."""
            side = 1 if z > 0 else -1
            return smooth(0, .1, half-abs(x))*(.004+.03*sin(17*x+1.7*side+2.3*part))

        def inside(x, z, r, spread):
            if spread:
                x, z = x*half, z*deep
            lip = deep+jut(x, z)
            return max(-half+r*.96, min(half-r*.96, x)), max(-lip+r, min(lip-r, z))
        spots = pack(47, inside, (.02, .043), 11+part*4)

        def bed(u, v):
            x, k = -half+2*half*u, 2*v-1
            loose = sin(pi*u)**.4
            z = k*wave(x, 1 if k > 0 else -1)
            return x, .011*(1-abs(k)**4)-.012*smooth(.8, 1, abs(k))+.0035*loose*wander(26*x, 4*part, 30*z), z
        skin(m, 40, 16, bed, lambda u, v: mul(mix(mix(tone("7a9d44"), tone("7a664c"), .5+.5*wander(9*u*2, part, 7*v)*sin(pi*u)**.4), tone("86a94a"), smooth(.62, .86, abs(2*v-1))), 1+.1*wander(50*u, 3, 20*v)*sin(pi*u)**.4), Y, False)
        clean(m)

        def border(x, z, ux, uz):
            q = 9.0
            if ux:
                # Rounded, or the last stones of a path look sawn off.
                q = min(q, abs((half if ux > 0 else -half)-x)*abs(ux)**-.3)
            if uz:
                q = min(q, ((1 if uz > 0 else -1)*(deep+jut(x, uz))-z)/uz*1.02)
            return q
        for i, (x, z, r) in enumerate(spots):
            c = ("a89c89", "8c8a88", "a48c78")[(0, 0, 1, 0, 2, 1, 0, 2, 0, 1, 0)[(i*7+part*3) % 11]]
            cobble(m, spots, i, .021+.005*sin(i*2.7), tone(c, .95+.1*sin(5*i)), .0075, border, None, 15, i+part*50)
        # Moss swells up out of the joints, wherever there is room.
        rng = random.Random(part)
        for i in range(30):
            best = max(((min(sqrt((x-p)**2+(z-q)**2)/r for p, q, r in spots), x, z) for x, z in ((rng.uniform(-.385, .385), rng.uniform(-.15, .15)) for _ in range(30))))
            _, x, z = best
            cushion_moss(m, (x, .008, z), (.017+.006*(i % 3), .014, .015), i, 14, .009, .006)
        for i in range(46):
            s = (-1)**i
            x = max(-.37, min(.37, -.375+.0163*i+rng.uniform(-.02, .02)))
            z = s*(wave(x, s)+rng.uniform(-.006, .02))
            for k in range(3+i % 2):
                a, h = k*2.2+i, rng.uniform(.03, .062)
                end = max(-.4, min(.4, x+.6*h*cos(a)))
                grassy(m, (x, -.006, z), (end, h, z+.6*h*sin(a)), .006, LAWN[(i+k) % 4], .45)
        save(m, "pebble_path_%d" % part)


# --- 5. Twig fence -------------------------------------------------------------------------

def acorn_cap(m, at, axis, r, color="8b5f3c", stalk=True, seed=0.0, inside=True, fine=True):
    """The scaly cup of an acorn, turned over. "at" is the middle of its rim, and the axis points at its stalk."""
    first = len(m.points)
    axis = unit(axis)
    side, over = aim(axis, Z)

    def place(u, v):
        a, b = tau*v, u*pi/2
        rows = 6
        k = (u*rows) % 1
        turn = floor_half(u*rows)
        scale = max(0, cos(9*(a+turn)))
        q = r*cos(b)**.75*(1+.075*(1-k)*(.4+scale))
        return add(at, mul(side, q*cos(a)), mul(over, q*sin(a)), mul(axis, r*.68*sin(b)))

    def floor_half(x):
        return (int(x+1e-6) % 2)*pi/9

    def shade(u, v):
        k = (u*6) % 1
        return tone(color, .74+.42*(1-k)*(.5+.5*cos(9*(tau*v+floor_half(u*6))))+.1*u)
    skin(m, 18 if fine else 12, 54 if r > .02 and fine else 36, place, shade, axis)
    if inside:
        skin(m, 6 if fine else 4, 24 if fine else 16, lambda u, v: add(at, turning_in(side, over, r*.9*cos(u*pi/2)**.8, tau*v), mul(axis, r*.48*sin(u*pi/2))), lambda u, v: tone("c39a6a", .95-.4*u), mul(axis, -1))
        skin(m, 1, 36 if fine else 20, lambda u, v: add(at, turning_in(side, over, r*(1.03-.13*u), tau*v)), lambda u, v: tone("a87d52"), mul(axis, -1))
    if stalk:
        top = add(at, mul(axis, r*.66))
        m.sweep([(top, r*.13, .85), (add(top, mul(axis, r*.2), mul(side, r*.04)), r*.1, 1), (add(top, mul(axis, r*.42), mul(side, r*.14)), r*.12, 1.08)], "6f4a30", 8, over)
    plainly(m, first)


def turning_in(side, over, r, a):
    return add(mul(side, r*cos(a)), mul(over, r*sin(a)))


def button(m, at, facing, r, color, thread=CREAM):
    """A coat button with a raised rim, four holes and the stitches that hold it."""
    first = len(m.points)
    facing = unit(facing)
    side, over = aim(facing)
    m.profile(at, [(-r*.12, r*.86, .72), (-r*.06, r*.99, .88), (r*.1, r, 1), (r*.2, r*.93, 1.1), (r*.2, r*.82, 1.08), (r*.12, r*.72, .88), (r*.1, r*.5, .95), (r*.12, r*.02, 1)], color, 26, facing, ref=side)
    for s in (-1, 1):
        for t in (-1, 1):
            hole = add(at, mul(side, r*.24*s), mul(over, r*.24*t))
            m.profile(hole, [(r*.105, r*.115, .5), (r*.125, r*.1, .4), (r*.126, r*.01, .3)], "3a2c2a", 9, facing, ref=side, caps=False)
        m.sweep([(add(at, mul(side, r*.24*s), mul(over, r*.24*k), mul(facing, r*(.13+.07*(1-k*k)))), r*.055, 1) for k in (-1, -.5, 0, .5, 1)], thread, 6, side)
    plainly(m, first)


def winter_cherry(m, top, size, seed=0.0, turn=0.0, lean=0.0, body=True, ribs=True):
    """The paper lantern of a physalis, hanging from "top": five ribs that meet at its tip."""
    way = spin(Z, lean)

    def place(u, v, out=1.0):
        a = tau*v+turn
        belly = sin(pi*min(1, u**.72*.93+.05))**.72*(1-.35*u**3)
        rib = abs(cos(2.5*a))
        q = size*.47*belly*(.86+.17*rib**2)*out
        return add(top, way((q*cos(a), -size*1.12*u-.02*size*rib*sin(pi*u), q*sin(a))))
    if body:
        first = len(m.points)
        skin(m, 16, 40, place, lambda u, v: mul(mix(tone("c9512a"), tone("e08a3a"), .55*(1-abs(cos(2.5*(tau*v+turn))))+.3*u), 1.0+.1*wander(5*u, 9*v, seed)), ("heart", add(top, way((0, -size*.5, 0)))))
        plainly(m, first)
    if ribs:
        first = len(m.points)
        for k in range(5):
            v = (k*tau/5-turn)/tau
            m.sweep([(place(i/12, v, 1.02), size*(.022-.0008*i), .95+.02*i) for i in range(13)], "a83f22", 6, X if abs(cos(k*tau/5)) < .7 else Z)
        plainly(m, first)
    return place


def twig_fence():
    high = (.205, .245, .185, .225, .2), (.235, .19, .22, .18, .24)
    for part in range(2):
        m = Relief()
        tops = []
        for i in range(5):
            x = -.16+.08*i
            tall = high[part][i]
            r = .0105+.0016*sin(3*i+part)
            path = twig(m, [(x, -.03, 0), (x+.002*sin(i), tall*.35, .001), (x+.007*sin(4*i+part), tall*.72, .002*cos(i)), (x+.005*sin(7*i+part), tall, .004*sin(2*i))], r, r*.8, (BARK, HAZEL, "856045", "a07a55")[(i*3+part) % 4], i+part*3, steps=4, n=11, knots=.24, every=6)
            tops.append(path[-1])
            if (i+part) % 2:
                # A side shoot that was cut short.
                p = path[7+(i % 2)]
                b = 1.0+2.2*i
                twig(m, [p, add(p, (.012*cos(b), .012, .012*sin(b))), add(p, (.019*cos(b), .028, .017*sin(b)))], r*.55, r*.42, HAZEL, i, n=7, steps=2)
        for row, (y, r, c) in enumerate(((.062, .0062, "a8804f"), (.128, .0056, "b58f5a"))):
            path = []
            for j in range(41):
                x = -.2+.01*j
                over = sin(pi*(x+.2)/.08)*(-1)**(row+part)
                path.append(((x, y+.004*sin(pi*(x+.2)/.2)*sin(9*x+row), .0155*over), r*(1+.06*sin(pi*j/20)*sin(1.9*j)), .97+.09*over))
            first = len(m.points)
            m.sweep(path, c, 9, Y)
            m.mark("log_bark", first)
        if part == 0:
            acorn_cap(m, add(tops[1], (0, -.006, 0)), (.12, 1, .05), .0205)
            # A blue button that somebody lost, threaded on for the look of it.
            button(m, (tops[3][0], .176, .0145), Z, .0155, SLATE)
            cushion_moss(m, (-.08, .002, .008), (.03, .018, .022), 1, 40, .011, .007)
            cushion_moss(m, (.155, .002, -.008), (.026, .015, .02), 2, 34, .011, .007)
        else:
            p = tops[2]
            arm = twig(m, [(p[0], .185, .003), (p[0]+.016, .2, .018), (p[0]+.02, .196, .033)], .0036, .0025, HAZEL, 1, n=7, steps=3)
            winter_cherry(m, add(arm[-1], (0, -.006, 0)), .036)
            cord(m, [add(arm[-1], (0, .003, 0)), add(arm[-1], (0, -.008, 0))], .0018, "7f9f58")
            cushion_moss(m, (.08, .002, .01), (.032, .019, .022), 3, 42, .011, .007)
        for i in range(14):
            x = -.19+.029*i
            z = .016*(-1)**i
            grassy(m, (x, -.006, z), (x+.014*sin(5*i+part), .034+.018*sin(3*i+part), z*1.7), .0052, GREEN[i % 3])
        save(m, "twig_fence_%d" % part)


# --- 6. Teacup garden ----------------------------------------------------------------------

CUP_SOIL = .3


def crumbs(m, center, r, height, seed=0, lie=None, rows=9, columns=34):
    """Crumbly, dark soil that rounds up in the middle."""
    x, y, z = center
    first = len(m.points)

    def place(u, v):
        a = tau*v
        q = r*u
        return x+q*cos(a), y+height*(1-u*u)+.05*r*wander(9*q*cos(a)/r+seed, 9*q*sin(a)/r, 5*u)*(u < .97), z+q*sin(a)
    skin(m, rows, columns, place, lambda u, v: tone("5d4334", .92+.22*wander(15*u*cos(tau*v), 15*u*sin(tau*v), seed)), Y)
    for i in range(9):
        a = i*GOLDEN+seed
        q = r*.9*sqrt((i+.5)/9)
        ball(m, (x+q*cos(a), y+height*(1-(q/r)**2)+.002, z+q*sin(a)), (r*(.045+.02*(i % 3)), r*(.035+.012*(i % 2)), r*.05), ("6b4b39", "4d372b", "7a5641")[i % 3], 7)
    clean(m, first)


def teacup_garden():
    m = Relief()
    foot, high, china = .042, .36, "e3dac6"

    def side(y):
        t = max(0, min(1, (y-foot)/(high-foot)))
        return .088+.098*t**.5+.012*smooth(.86, 1, t)

    def rim(a):
        """Two chips are out of the lip, beside the ladder."""
        out = 0
        for at, wide, deep in ((.62, .2, .034), (.86, .09, .014)):
            d = abs((a-at+pi) % tau-pi)
            out = max(out, deep*smooth(wide, wide*.35, d)*(1+.18*sin(41*a)))
        return high-out
    # 0 is the front and a quarter turn is +X.
    skin(m, 20, 92, lambda u, v: (side(foot+(rim(tau*v)-foot)*u)*sin(tau*v), foot+(rim(tau*v)-foot)*u, side(foot+(rim(tau*v)-foot)*u)*cos(tau*v)),
         lambda u, v: tone(china, .86+.12*u+.015*sin(5*tau*v)), ("heart", (0, .2, 0)))

    def raw(a):
        return smooth(high-.002, high-.007, rim(a))

    def lip(u, v):
        a = tau*v
        y = rim(a)
        q = side(y)-.013*u
        return q*sin(a), y+.0045*sin(pi*u)*(1-raw(a)), q*cos(a)
    skin(m, 5, 92, lip, lambda u, v: mix(tone(china, 1.02), tone("b99b77"), raw(tau*v)*(.15 < u < .95)), Y)

    def inner(u, v):
        a = tau*v
        y = rim(a)+(CUP_SOIL-.03-rim(a))*u
        q = side(y)-.013
        return q*sin(a), y, q*cos(a)
    skin(m, 6, 92, inner, lambda u, v: tone(china, .96-.22*u), ("heart", (3, 0, 0)))
    # That last test cannot tell in from out, so make sure.
    face = m.faces[-1]
    p, q, w = (m.points[k] for k in face)
    if sum(i*j for i, j in zip(cross(sub(q, p), sub(w, p)), (p[0], 0, p[2]))) > 0:
        count = 2*6*92
        m.faces[-count:] = [f[::-1] for f in m.faces[-count:]]
    # Foot ring and saucer, with a blue line around each.
    m.profile(O, [(.026, .07, .8), (.032, .083, .9), (foot-.002, .086, .95), (foot+.004, .09, .94), (foot+.01, .094, .92)], china, 60, caps=False)
    plate = [(0, .12, .66), (.004, .135, .8), (.012, .15, .92), (.022, .21, .97), (.034, .262, 1), (.04, .272, 1.02), (.0445, .2745, 1.05), (.0465, .269, 1.06), (.041, .255, 1.02), (.0295, .21, .98), (.022, .16, .95), (.02, .11, .9), (.024, .1, .9), (.024, .06, .85)]
    m.profile(O, plate, china, 66, caps=False)
    m.profile(O, [(.0005, .125, .7), (.0008, .004, .7)][::-1], china, 40, caps=False)

    def band(y0, y1, at=side, color=SLATE, lift=.0018):
        skin(m, 3, 72, lambda u, v: ((at(y0+(y1-y0)*u)+lift*sin(pi*(.12+.76*u)))*sin(tau*v), y0+(y1-y0)*u, (at(y0+(y1-y0)*u)+lift*sin(pi*(.12+.76*u)))*cos(tau*v)),
             lambda u, v: tone(color, 1+.05*sin(7*tau*v)), ("heart", (0, .2, 0)))
    band(.07, .084)
    band(.09, .0935)
    band(.316, .327)
    skin(m, 3, 72, lambda u, v: ((.226+.013*u)*sin(tau*v), .0355+.0045*u, (.226+.013*u)*cos(tau*v)), lambda u, v: tone(SLATE), Y)

    def on(a, y):
        q = side(y)+.0008
        slant = (side(y+.01)-side(y-.01))/.02
        m.plane((q*sin(a), y, q*cos(a)), (cos(a), 0, -sin(a)), unit((slant*sin(a), 1, slant*cos(a))))

    def vine(a):
        return .2+.036*sin(4*a+.6)
    # Bluebells and willow leaves in two blues, in low relief all the way around.
    hoop(m, [(((side(vine(a))+.0012)*sin(a), vine(a), (side(vine(a))+.0012)*cos(a)), .0024, 1) for a in (i*tau/96 for i in range(96))], SLATE_DARK, 6)
    for i in range(32):
        a = i*tau/32
        up = (-1)**i
        b = a+.012
        y = vine(b)+up*.02
        on(b, y)
        sprig(m, 0, 0, -.0006, pi/2*up-.6*up, .021, .0075, (SLATE, "7f9cb4", SLATE_DARK)[i % 3], .0042)
        if i % 4 == 2:
            y = vine(a)+.052
            on(a, y)
            for k in range(5):
                c = k*tau/5+.3*i
                sprig(m, .0115*cos(c), .0115*sin(c), -.0004, c, .0105, .0075, ("8aa6bd", SLATE)[i % 8 == 2], .005)
            sprig(m, 0, 0, .002, 0, .0052, .0052, "e8d9a8", .004)
        if i % 4 == 0:
            y = vine(a)-.047
            on(a, y)
            for k in (-1, 0, 1):
                sprig(m, .007*k, -.002*abs(k), -.0004+.0008*(k == 0), -pi/2+.35*k, .0125, .0056, (SLATE, SLATE_DARK)[k == 0], .0045)
            sprig(m, 0, .012, 0, pi/2, .009, .0022, SLATE_DARK, .002)
    m.plane()
    ear = bend([(.165, .315, 0), (.205, .335, 0), (.25, .315, 0), (.268, .255, 0), (.25, .185, 0), (.205, .135, 0), (.135, .12, 0)], 5)
    m.sweep([(p, .0125+.0065*(abs(i/(len(ear)-1)-.5)*2)**3, .94+.08*sin(pi*i/len(ear))) for i, p in enumerate(ear)], china, 16, Z)
    m.sweep([(add(p, mul(unit(sub(p, (.17, .22, 0))), .0105)), .0042, 1) for p in ear[5:-6]], SLATE, 8, Z)
    clean(m)
    # What grows in it. The middle stays free for a real flower.
    crumbs(m, (0, CUP_SOIL-.018, 0), .1655, .018, 2)
    spots = []
    for i in range(9):
        t = i/8
        a = .02+2.2*t**1.2
        q = .139-.056*t**.7
        for s in (-1, 1):
            spots.append([(q+.017*s)*sin(a+.06*(-1)**i), (q+.017*s)*cos(a+.06*(-1)**i), .0165+.002*sin(5*i+s)])
    top = lambda x, y, z: (x, y+CUP_SOIL+.002-.018*(x*x+z*z)/.1655**2, z)
    for i in range(len(spots)):
        cobble(m, spots, i, .0095+.002*sin(3*i), ("a89c89", "8c8a88", "a48c78", "bdb29f")[(i*3) % 4], .003, None, top, 12, i, tight=1.12)
    for i, (a, q, w, h) in enumerate(((3.3, .104, .056, .044), (4.2, .11, .049, .032), (5.0, .112, .044, .036), (2.75, .118, .04, .028), (5.65, .124, .034, .026), (.95, .144, .019, .018), (1.75, .138, .024, .02))):
        cushion_moss(m, (q*sin(a), CUP_SOIL-.012, q*cos(a)), (w, h, w*.85), i, 76 if w > .045 else 44, .012, .007)
    for i in range(16):
        a = 2.9+i*.17
        q = .09+.055*((i*.618) % 1)
        root = (q*sin(a), CUP_SOIL, q*cos(a))
        grassy(m, root, add(root, (.02*sin(3*i), .035+.03*((i*.38) % 1), .02*cos(4*i))), .004, GREEN[i % 3])
    for i, (x, z, h) in enumerate(((-.105, -.075, .062), (-.085, -.1, .045), (-.125, -.05, .038))):
        axis = unit((.12*sin(3*i), 1, .15))
        first = len(m.points)
        m.sweep([((x, CUP_SOIL-.005, z), .0042, .85), ((x+.003, CUP_SOIL+h*.5, z), .0034, 1), ((x, CUP_SOIL+h-.004, z), .0034, 1)], "e2cfa8", 9, X)
        plainly(m, first)
        toadstool(m, (x, CUP_SOIL+h-.006, z), axis, .017-.003*i, 2.4, .013, ("9c4a33", "8c3f2c", "f0e0c0"), 10, 0, .05, .02, i, .16, 4, rows=6)
    # A ladder of twigs, for anyone who would rather not climb the handle.
    for s in (-1, 1):
        twig(m, [(.024*s, .043, .243), (.0225*s, .2, .222), (.02*s, .345, .2055), (.019*s, .412, .194)], .0052, .0044, ("8b6546", HAZEL)[s > 0], s, steps=4, n=9)
    for i in range(8):
        t = .07+.125*i
        y, z = .043+.36*t, .243-.052*t+.006*sin(pi*t)
        w = .0325-.004*t
        twig(m, [(-w, y+.002*sin(3*i), z+.0045), (w*(1+.08*sin(5*i)), y+.002*cos(2*i), z+.0045)], .0037, .0034, ("a67c52", "b58b5c")[i % 2], i, n=7)
        for s in (-1, 1):
            if i % 2 == (s > 0):
                bind(m, (.0225*s*(1-.12*t), y, z+.0025), unit((1, .8*s, 0)), .0058, 2, .0015, seed=i)
    pebble(m, (.004, CUP_SOIL+.004, .145), (.027, .02, .015), "a49a8b", 3)
    save(m, "teacup_garden")


# --- 7. Leaf swing -------------------------------------------------------------------------

SWING, STRAND = (.02, .765, 0), .066


def swing_twig(t):
    """The bent hazel rod, from one stone over to the other. It is level at the pivot."""
    a = pi*(1-t)
    x = .02+.27*cos(a)*(1+.1*sin(a)) if t < .5 else .02+.25*cos(a)*(1+.1*sin(a))
    return x, .08+.685*sin(a)**.62 if 0 < t < 1 else .02, .012*sin(6*t)


def hazel_leaf(m, root, way, size, color, up=Y):
    first = len(m.points)
    way = unit(way)
    foot = add(root, mul(way, size*.22))
    m.sweep([(root, size*.022, .8), (foot, size*.018, 1)], "8f7a45", 6, X if abs(way[0]) < .8 else Y)
    blade(m, foot, add(root, mul(way, size*1.15)), size*.36, color, up=up, curl=.16, fold=.12, veins=6, teeth=.22, point=.2, rows=14, columns=8, heart=.35)
    plainly(m, first)


def catkin(m, top, long, seed=0.0):
    """Male flowers of the hazel: a soft tassel of yellow scales."""
    first = len(m.points)

    def place(u, v):
        a = tau*v
        k = (u*11) % 1
        q = long*.085*sin(pi*(.12+.84*u))**.5*(1+.28*(1-k)*(.4+max(0, cos(4*a+(int(u*11) % 2)*pi/4))))
        return top[0]+q*cos(a)+.05*long*sin(3*u+seed)*u, top[1]-long*u, top[2]+q*sin(a)
    skin(m, 33, 14, place, lambda u, v: tone("b99a45", .78+.4*(1-(u*11) % 1)), ("heart", add(top, (0, -long/2, 0))))
    plainly(m, first)


def leaf_swing():
    m = Relief()
    stone(m, (-.255, .045, 0), (.115, .085, .1), 5, 420, moss=.55, square=.2)
    stone(m, (.275, .025, .005), (.08, .05, .07), 9, 300, moss=.45, square=.2)
    pebble(m, (-.13, .012, .055), (.034, .024, .028), PEBBLES[0], 2, .4)
    pebble(m, (.185, .01, -.05), (.026, .018, .022), PEBBLES[2], 5, 1.4)
    pts = [swing_twig(i/22) for i in range(23)]
    first = len(m.points)
    twig(m, [(-.255, .06, 0)]+pts[1:-1]+[(.268, .04, 0)], .0195, .0115, HAZEL, .3, steps=2, n=14, knots=.13, every=7)
    # Side shoots with the first leaves of spring, and catkins.
    for i, (k, b, long) in enumerate(((5, 2.7, .085), (7, .8, .07), (15, .5, .085), (18, .1, .06))):
        p = pts[k]
        way = (cos(b)*.8, .62, .35*(-1)**i)
        end = add(p, mul(unit(way), long))
        twig(m, [p, add(p, mul(unit(way), long*.5), (0, .006, 0)), end], .0065, .004, HAZEL, i, n=8, steps=3)
        for j in range(2):
            c = b+(j-.5)*1.5
            hazel_leaf(m, add(end, mul(unit(way), -.02*j)), (cos(c), .25-.35*j, .55*(-1)**(i+j)), .105-.018*j-.008*i, ("7fa64e", "93b45c", "6f9a48")[(i+j) % 3])
    for i, (k, z, long) in enumerate(((3, .02, .075), (3, .028, .06), (17, .016, .07), (17, .026, .085), (17, .02, .055))):
        p = add(pts[k], (.01*(i-2), 0, z*.4))
        q = add(p, (.004*(-1)**i, -.022, z))
        cord(m, [p, add(p, (0, .004, z*.6)), q], .0022, "8f7a45")
        catkin(m, q, long, i)
    # Cord keeps the ropes from sliding.
    for s in (-1, 1):
        for j in (-1, 1):
            x = SWING[0]+s*STRAND+j*.0115
            t = min((abs(swing_twig(i/200)[0]-x), i/200) for i in range(30, 170))[1]
            bind(m, swing_twig(t), unit(sub(swing_twig(t+.01), swing_twig(t-.01))), .0165, 1.6, .0032, GRASS_ROPE[0], tail=False)
    for i, (x, y, z, q) in enumerate(((-.2, .09, .05, .06), (-.31, .07, -.05, .055), (-.17, .01, -.06, .05), (.3, .045, .03, .045), (.24, .01, .06, .04))):
        cushion_moss(m, (x, y, z), (q, .035, q*.8), i, 80)
    for i in range(26):
        a = i*GOLDEN
        c, q = ((-.255, .13), (.275, .09))[i % 2]
        root = (c+q*cos(a), -.008, q*.9*sin(a))
        grassy(m, root, add(root, (.035*cos(a), .06+.035*((i*.38) % 1), .03*sin(a))), .0075, GREEN[i % 3])
    # Snowdrops by the larger stone.
    for i, (x, z, h) in enumerate(((-.12, .1, .125), (-.155, .125, .15), (-.095, .135, .1))):
        first = len(m.points)
        lean = .02*(-1)**i
        top = (x+lean, h, z+.006)
        m.sweep([((x, -.01, z), .0032, .75), ((x+lean*.3, h*.6, z), .0028, 1), (top, .0025, 1.05), ((x+lean*1.5, h-.004, z+.014), .0022, 1), ((x+lean*1.6, h-.014, z+.018), .0032, 1)], "6f9a52", 6, X)
        head = (x+lean*1.6, h-.017, z+.018)
        plainly(m, first)
        for k in range(3):
            a = k*tau/3+i
            first = len(m.points)
            blade(m, add(head, (0, .003, 0)), add(head, (.0135*cos(a), -.027, .0135*sin(a))), .0085, "f3f1e4", up=(cos(a), .3, sin(a)), curl=.2, fold=-.25, veins=0, rows=7, columns=4)
            plainly(m, first)
        first = len(m.points)
        m.profile(head, [(-.0145, .0052, .9), (-.011, .0056, 1), (-.004, .0045, 1), (.0, .002, 1)], "9dba6e", 9)
        plainly(m, first)
        for k in range(2):
            a = i*1.3+k*2.8
            first = len(m.points)
            blade(m, (x, -.01, z), (x+.045*cos(a), h*.72, z+.035*sin(a)), .0055, "6d9566", curl=.2, veins=0, rows=7, columns=3)
            plainly(m, first)
    save(m, "leaf_swing")

    # The seat hangs from the twig, which goes through the origin.
    m = Relief()
    low = -.5

    def seat(u, v):
        """A big leaf, curled up into a bucket: its tip is the back."""
        s = 2*v-1
        w = .083*sin(pi*(.1+.86*u))**.62
        bow = u**1.6
        z = .085-.2*u+.045*u**3
        y = low+.012*(1-u)**2+.115*bow**1.5
        edge = abs(s)**2.2
        return s*w*(1-.1*edge), y+.042*edge*(1-.35*u)+.0025*sin(16*u+2*s)*abs(s), z+.03*edge*u*u

    def veins(u, v):
        s = abs(2*v-1)
        rib = smooth(.11, .0, s)
        line = smooth(.72, 1, cos(tau*(6*u-1.3*s)))*(s > .07)
        return mul(mix(mix(tone("6f9a48"), tone("557f3c"), .6*smooth(.2, .9, s)), tone("b7cc84"), .75*rib+.35*line), .92+.14*u)
    first = len(m.points)
    sheet(m, 26, 18, seat, veins, False, back=.0035)
    m.sweep([(add(seat(.02, .5), (0, -.002, 0)), .0042, .85), (add(seat(.02, .5), (.004, -.008, .02)), .0036, 1), (add(seat(.02, .5), (.012, -.02, .037)), .0045, 1.05)], "8fae5a", 8, X)
    plainly(m, first)
    # A cushion made of a rose petal or two.
    first = len(m.points)
    for i, (z, turn, c) in enumerate(((.012, .3, "c97a86"), (-.012, -.35, "d88f97"))):
        way = spin(Y, turn)
        base = seat(.42, .5)

        def soft(u, v):
            a = tau*v
            q = .043*u*(1+.06*cos(2*a)+.03*sin(5*a))
            x, _, zz = way((q*cos(a), 0, q*sin(a)*.8))
            return x, base[1]+.012+.006*i+.007*(1-u*u)+.004*u*u*sin(3*a), base[2]+zz+z
        skin(m, 6, 26, soft, lambda u, v: tone(c, .84+.16*u), Y)
        skin(m, 6, 26, lambda u, v: add(soft(u, v), (0, -.006*(1-u*u)-.001, 0)), lambda u, v: tone(c, .7), mul(Y, -1))
    plainly(m, first)
    for s in (-1, 1):
        drop = swing_drop(s)
        hook = (s*STRAND, drop, 0)
        ends = [seat(.38, .5+.485*s), seat(.72, .5+.47*s)]
        knot = add(mul(add(*ends), .5), (0, .085, 0))
        knot = (s*STRAND*1.04, knot[1], -.004)
        for strand in range(3):
            path = []
            for i in range(49):
                t = i/48
                c = add(mul(hook, 1-t), mul(knot, t))
                a = i*.85+strand*tau/3
                path.append((add(c, (.0034*cos(a), 0, .0034*sin(a))), .0036, .93+.08*((i+strand) % 2)))
            first = len(m.points)
            m.sweep(path, (GRASS_ROPE[0], GRASS_ROPE[1], "c9b974")[strand], 6, X)
            plainly(m, first)
        # Around the twig, and down to two holes in the leaf.
        first = len(m.points)
        for j in (-1, 1):
            hoop(m, [((s*STRAND+j*.0036, drop+.0205*cos(b)*1.0, .0205*sin(b)), .0042, .95+.09*(k % 2)) for k, b in enumerate(q*tau/22 for q in range(22))], GRASS_ROPE[j > 0], 7, X)
        plainly(m, first)
        bind(m, add(hook, (0, -.03, 0)), Y, .0065, 4, .003, "c9b974", seed=s)
        for i, p in enumerate(ends):
            cord(m, bend([knot, add(mul(add(knot, p), .5), (.006*s, 0, 0)), add(p, (.004*s, .004, 0)), add(p, (.001*s, -.012, 0)), add(p, (-.009*s, -.008, 0)), add(p, (-.006*s, .006, 0))], 4), .003, GRASS_ROPE[i])
            first = len(m.points)
            ball(m, add(p, (.0045*s, -.011, 0)), (.0062, .0055, .0062), GRASS_ROPE[0], 9)
            plainly(m, first)
        bind(m, knot, Y, .0065, 4, .0032, "c9b974", seed=s+1)
    save(m, "leaf_swing_seat")


def swing_drop(s):
    """How far the twig is below the pivot where a rope goes around it."""
    x = SWING[0]+s*STRAND
    return min((abs(swing_twig(i/400)[0]-x), swing_twig(i/400)[1]) for i in range(60, 340))[1]-SWING[1]


# --- 8. Fairy table ------------------------------------------------------------------------

def stalk(m, x, z, high, r, color="d9c6a0", seed=0.0, belly=.25):
    """A stout mushroom foot with fine ridges."""
    first = len(m.points)

    def ridged(p, a, i, tint):
        k = 1+.06*sin(3*a+seed)+.03*sin(7*a+seed)+.012*sin(19*a+.4*i)
        return (x+(p[0]-x)*k, p[1], z+(p[2]-z)*k), mul(tint, 1+.07*sin(19*a+.4*i)+.04*sin(5*a))
    rows = [(-.02, r*1.15, .66), (.0, r*1.22, .8), (high*.14, r*(1.18+belly), .92), (high*.34, r*(1.08+belly*.8), .98), (high*.58, r, 1), (high*.8, r*.94, .98), (high*.95, r*1.06, .9), (high, r*1.3, .8)]
    m.profile((x, 0, z), rows, color, 44, deform=ridged)
    plainly(m, first)


def fairy_table():
    m = Relief()
    # One flat brown cap to eat from, and two smaller ones to sit on. All three grew here.
    stalk(m, 0, 0, .262, .052, seed=1)
    toadstool(m, (0, .262, 0), Y, .222, 5.5, .038, ("86603f", "704b31", "d0bf95"), 46, 0, .085, .016, .7, .24, 4, .02, rows=16, deep=.022)
    for s, z, h, q in ((-1, .06, .158, .096), (1, -.03, .146, .092)):
        x = .3*s
        stalk(m, x, z, h-.03, .03, seed=s+3, belly=.4)
        toadstool(m, (x, h-.028, z), unit((-.05*s, 1, .02)), q, 4.2, .028, ("94694a", "7c5438", "d0bf95"), 30, 0, .1, .02, s*2.0, .3, 4, .02, rows=12, deep=.03)
    # The runner is one long poppy petal, laid across and hanging down in front and behind.
    first = len(m.points)

    def cloth(u, v):
        s = 2*v-1
        d = (2*u-1)*.315
        w = (.052+.022*abs(2*u-1)**1.5+.003*sin(17*u))*s
        far = abs(d)
        lip = .211
        z = min(far, lip)
        k = sqrt(z*z+w*w)
        way = 1 if d > 0 else -1
        # It follows the waves of the cap, see toadstool().
        a = atan2(z*way, -w)
        k /= .222*(1+.016*(sin(3*a+.7)+.6*sin(5*a+1.4)+.4*sin(8*a+.7)))
        y = .262+.038*(1-min(1, k)**5.5)+.222*.016*1.3*k**3*sin(4*a+.7)+.0058
        if far > lip:
            y -= (far-lip)*.94
            z += .02*smooth(0, .025, far-lip)+.006*sin(3.2*s*pi)*smooth(.02, .09, far-lip)
        return w, y, z*way

    def ink(u, v):
        s, e = 2*v-1, abs(2*u-1)
        vein = smooth(.75, 1, cos(s*21*(1.25-.35*e)))
        return mul(mix(mix(tone("c86a5e"), tone("dd9a86"), smooth(.55, .98, e)), tone("a94c46"), .3*vein), .95+.08*e)
    sheet(m, 60, 16, cloth, ink, False, back=.0018)
    plainly(m, first)
    for i, (x, z, w) in enumerate(((.05, .062, .05), (-.07, .02, .045), (.36, .03, .04), (-.34, .0, .045), (.02, -.075, .05), (.25, -.08, .035))):
        cushion_moss(m, (x, .0, z), (w, .026, w*.8), i, 76, .013, .007)
    for i in range(34):
        a = i*GOLDEN
        cx, cz, q = ((0, 0, .095), (-.3, .06, .06), (.3, -.03, .06))[i % 3]
        root = (cx+q*cos(a), -.006, cz+q*sin(a))
        grassy(m, root, add(root, (.025*cos(a), .04+.03*((i*.38) % 1), .025*sin(a))), .0055, GREEN[i % 3])
    # A young one is still closed, next to the table's foot.
    stalk(m, .1, .055, .06, .013, seed=5)
    toadstool(m, (.1, .056, .055), unit((.15, 1, .1)), .027, 2.2, .026, ("9a6b44", "7d5133", "dccba0"), 14, 0, .1, .02, 1, .4, 4)
    save(m, "fairy_table")

    # An acorn's cup, with a grass stem for a handle and rosehip tea.
    m = Relief()
    acorn_cap(m, (0, .0245, 0), mul(Y, -1), .0225, "94683f", stalk=False)
    first = len(m.points)
    m.profile(O, [(0, .0105, .7), (.002, .0125, .9), (.006, .0115, 1), (.0105, .0085, .95)], "7a5334", 16)
    skin(m, 2, 24, lambda u, v: (.0188*u*cos(tau*v), .0195, .0188*u*sin(tau*v)), lambda u, v: tone("a84a26", 1.02+.1*u), Y)
    m.sweep([(p, .0021, 1) for p in bend([(.0205, .0215, 0), (.03, .0245, 0), (.0365, .0175, 0), (.031, .0095, 0), (.017, .008, 0)], 4)], "8fa353", 7, Z)
    plainly(m, first)
    save(m, "fairy_cup")

    # A rosehip with a hollow twig for its spout and a dry flower for its lid.
    m = Relief()
    first = len(m.points)
    m.profile(O, [(0, .017, .68), (.003, .0215, .85), (.012, .032, .95), (.026, .0375, 1), (.04, .035, 1.03), (.051, .026, 1.04), (.0565, .0175, .96), (.058, .013, .8)], "b8412c", 34, deform=lambda p, a, i, c: (p, mul(mix(c, tone("d9823e"), .35*smooth(-.2, 1, cos(a-1))*(2 < i < 7)), 1+.03*sin(5*a))))
    m.profile(O, [(.055, .0175, .75), (.058, .0195, .95), (.0615, .0175, 1.05), (.064, .009, 1), (.067, .0045, .95), (.0715, .0055, 1.05), (.0745, .0035, 1.1), (.075, .0005, 1)], "7a5334", 20)
    for k in range(5):
        a = k*tau/5+.3
        blade(m, (.012*cos(a), .0605, .012*sin(a)), (.0285*cos(a), .059+.004*(k % 2), .0285*sin(a)), .0052, ("7f8d49", "93a058")[k % 2], curl=.35, veins=0, rows=6, columns=4)
    plainly(m, first)
    twig(m, [(.03, .02, 0), (.047, .03, 0), (.056, .045, 0), (.0655, .056, 0)], .0072, .0048, HAZEL, 1, cuts=(False, False), n=11, steps=3)
    first = len(m.points)
    way = unit((.0095, .011, 0))
    m.profile((.0655, .056, 0), [(-.0008, .0048, 1.0), (.0006, .0044, 1.1), (.0004, .003, .8), (-.002, .0028, .4), (-.002, .0002, .35)], PALE, 12, way, ref=Z, caps=False)
    plainly(m, first)
    twig(m, [(-.026, .046, 0), (-.045, .056, 0), (-.0605, .042, 0), (-.055, .023, 0), (-.034, .0155, 0)], .0036, .003, "8b6546", 2, cuts=(False, False), n=8)
    bind(m, (-.031, .0485, 0), unit((-.8, .5, 0)), .004, 2.4, .0013, "9da659")
    bind(m, (.041, .0265, 0), unit((.8, .5, 0)), .0076, 2.4, .0014, "9da659")
    save(m, "fairy_pot")

    # A tart on a leaf: crimped pastry, one blackberry, redcurrants and a sprig of thyme.
    m = Relief()
    first = len(m.points)

    def plate(u, v):
        a = tau*v
        q = .043*u*(1+.1*max(0, cos(a))**5+.035*abs(sin(6*a)))
        return q*cos(a), .003+.007*u**3+.001*sin(6*a)*u, q*sin(a)
    skin(m, 8, 48, plate, lambda u, v: mul(mix(tone("6b9347"), tone("a9c479"), .8*smooth(.9, 1, abs(cos(3*tau*v)))*(u < .92)), .9+.12*u), Y)
    skin(m, 8, 48, lambda u, v: add(plate(u, v), (0, -.0025, 0)), lambda u, v: tone("5a7f3e", .8), mul(Y, -1))
    m.profile((0, .003, 0), [(0, .021, .72), (.002, .0235, .9), (.011, .0285, 1.03), (.0145, .0312, 1.1), (.0165, .0305, 1.16), (.016, .027, 1.08), (.012, .0255, .85)], "c4935a", 64, caps=False,
              deform=lambda p, a, i, c: ((p[0]*(1+.05*abs(sin(8*a))*(i > 1)), p[1]+.0014*abs(sin(8*a))*(i > 2), p[2]*(1+.05*abs(sin(8*a))*(i > 1))), mul(c, .9+.16*abs(sin(8*a)))))
    m.profile((0, .003, 0), [(.0125, .0265, .9), (.0135, .02, 1), (.014, .0005, 1.02)], "dcc489", 30, caps=False)

    def blackberry(at, q):
        ball(m, at, (q*.7, q*.8, q*.7), "3f2440", 10)
        for i in range(26):
            y = 1-1.7*(i+.5)/26
            a = i*GOLDEN
            w = sqrt(1-y*y)
            ball(m, add(at, (q*.68*w*cos(a), q*.85*y, q*.68*w*sin(a))), (q*.29,)*3, ("55305c", "6a3d70", "452850")[i % 3], 0)
    blackberry((-.006, .0265, -.003), .0125)
    for i, (x, z) in enumerate(((.0135, .003), (.007, .0145), (-.009, .0145), (.012, -.0125), (-.0195, .004), (-.003, -.0175))):
        ball(m, (x, .0205, z), (.0056, .0054, .0056), ("b8332b", "c9443a")[i % 2], 11)
        ball(m, (x+.0006, .0258, z), (.0013, .001, .0013), "5a3a2a", 0)
    for i in range(6):
        p = (.004+.0035*i, .034+.0012*i, .001)
        for s in (-1, 1):
            blade(m, p, add(p, (.003, .002, .0068*s)), .0023, "7fa35a", veins=0, rows=4, columns=2)
    m.sweep([((-.002, .033, .001), .0009, .9), ((.022, .041, .001), .0007, 1)], "8f7a45", 5, Z)
    plainly(m, first)
    save(m, "fairy_cake")


# --- 9. Wishing branch ---------------------------------------------------------------------

def wish_ends():
    """The twelve free ends of the branch, where ribbons hang. Four boughs carry three each."""
    ends, boughs = [], []
    for j, (turn, far, y) in enumerate(((.5, .19, .86), (2.15, .2, .78), (3.65, .17, .92), (5.2, .21, .74))):
        node = (far*cos(turn), y, -far*sin(turn)*.82)
        mine = []
        for k, (d, q, up) in enumerate(((-.62, .36, .16), (.08, .31, .36), (.66, .39, .235))):
            a = turn+d+.07*sin(3*j+k)
            q += .035*sin(2.3*j+1.7*k)
            mine.append((q*cos(a), min(1.345, y+up+.055*sin(4*j+k)), -q*sin(a)*.82))
        boughs.append((node, mine))
        ends += mine
    return ends, boughs


def may_leaf(m, root, way, size, color):
    """A hawthorn leaf: small, with deep round lobes."""
    first = len(m.points)
    way = unit(way)
    side = unit(cross(way, Y))
    up = cross(side, way)

    def place(u, v):
        s = 2*v-1
        lobes = .62+.38*abs(sin(pi*(3.1*u**.9+.02)))
        w = size*.5*sin(pi*(.1+.84*u))**.7*lobes*s
        return add(root, mul(way, size*(.12+.88*u)), mul(side, w), mul(up, size*(.16*sin(pi*u)+.16*abs(s)*u)))
    sheet(m, 9, 2, place, lambda u, v: mul(mix(tone(color), tone("b8cc84"), .6*smooth(.3, .0, abs(2*v-1))), .9+.14*u), False, back=size*.03)
    m.sweep([(root, size*.03, .8), (add(root, mul(way, size*.16)), size*.025, 1)], "8d9a50", 5, X if abs(way[0]) < .8 else Y)
    plainly(m, first)


def wishing_branch():
    m = Relief()
    first = len(m.points)
    r, h = .15, .25

    def thrown(p, a, i, tint):
        return p, mul(tint, 1+.03*sin(3*a+1.3*i)+.02*sin(9*a))
    m.profile(O, [(0, .09, .62), (.004, .102, .82), (.02, .108, .92), (.09, .13, .97), (.165, .147, 1), (.185, .15, .9), (.19, .163, .97), (.2, .169, 1.06), (.232, .171, 1.08), (.246, .166, 1.12), (.25, .156, 1.12), (.245, .146, .9), (.2, .138, .6)], "b86e49", 56, deform=thrown, caps=False)
    m.profile(O, [(.0006, .1, .7), (.0004, .003, .7)][::-1], "b86e49", 30, caps=False)
    # A ring of slip with finger marks.
    m.profile(O, [(.112, .1372, .9), (.116, .1395, 1), (.134, .1435, 1.03), (.138, .1425, .92)], "dcc094", 72, caps=False, deform=lambda p, a, i, c: (mul(p, 1) if i in (0, 3) else (p[0]*(1+.006*sin(18*a)), p[1]+.002*sin(18*a), p[2]*(1+.006*sin(18*a))), c))
    clean(m, first)
    crumbs(m, (0, .2, 0), .142, .02, 4)
    for i in range(25):
        a = i*GOLDEN
        q = .125*sqrt((i+.8)/25.5)
        s = .023+.007*((i*.38) % 1)
        pebble(m, (q*cos(a), .226-.012*(q/.125)**2+.006*sin(3*i), q*sin(a)), (s*1.2, s*.75, s), PEBBLES[(i*3+i//5) % 5], i, i*1.3, n=10, rows=6)
    cushion_moss(m, (-.085, .222, .075), (.045, .03, .038), 2, 80)
    cushion_moss(m, (.1, .22, -.06), (.036, .025, .032), 3, 70)
    ends, boughs = wish_ends()
    # The trunk forks twice.
    low = (.012, .5, .004)
    left, right = (-.045, .625, .02), (.05, .645, -.012)
    twig(m, [(.0, .16, 0), (-.014, .3, .01), (.01, .42, -.004), low, add(low, (.012, .05, 0))], .027, .021, "85705c", .4, cuts=(False, False), steps=5, n=16, knots=.1, every=8)
    twig(m, [(.008, .46, .002), low, left], .019, .0155, "85705c", .9, cuts=(False, False), steps=5, n=14, knots=.1)
    twig(m, [(.008, .46, .002), low, right], .0195, .0155, "85705c", 1.7, cuts=(False, False), steps=5, n=14, knots=.1)
    rng = random.Random(12)
    for j, (node, mine) in enumerate(boughs):
        fork = right if node[0] > 0 else left
        root = add(fork, mul(unit(sub(fork, low)), -.025))
        middle = add(mul(fork, .5), mul(node, .5), (.018*sin(5*j), -.012, .018*cos(4*j)))
        path = twig(m, [root, fork, middle, node], .0145, .0105, "8f7a64", j, cuts=(False, False), steps=5, n=12)
        # Thorns, as short as they are sharp.
        for k in (7, 11):
            p = path[k]
            b = 2.1*k+j
            first = len(m.points)
            m.sweep([(p, .0042, .9), (add(p, (.032*cos(b), .017, .032*sin(b))), .0006, 1.1)], "7a6350", 6, Y)
            plainly(m, first)
        for k, end in enumerate(mine):
            out = unit(sub(end, node))
            bow = add(mul(node, .45), mul(end, .55), (.02*sin(7*j+k), .016-.03*(k == 1), .02*cos(5*j+2*k)))
            line = twig(m, [add(node, mul(out, -.018)), node, bow, end], .0088, .0052, "9a836a", j+k*.3, cuts=(False, True), steps=5, n=7, every=5)
            last = len(line)-1
            for q, t in enumerate((.4, .6, .78)):
                p = line[round(last*t)]
                b = 2.4*(3*j+k+q)+q
                spur = unit((cos(b), .75, sin(b)))
                if q != 1 or (j+k) % 2:
                    # A cluster of may blossom: five round petals and rosy anthers.
                    for f in range(3 if q == 2 else 2):
                        c = b+(f-1)*1.5
                        way = unit((cos(c), .7+.3*(f == 1), sin(c)))
                        at = add(p, mul(way, .03+.006*f))
                        first = len(m.points)
                        m.sweep([(p, .0016, .8), (at, .0015, 1)], "8d9a50", 5, X if abs(way[0]) < .8 else Z)
                        plainly(m, first)
                        petals(m, at, add(way, (0, .3, 0)), .0225-.002*f, 5, "f1e9dc", "d98e93", .62, .28, c, rows=2, columns=2, eye_r=.24, deep="e9c7bd")
                for f in range(2 if q == 1 else 1):
                    c = b+pi+f*1.4
                    may_leaf(m, p, (cos(c), .45, sin(c)), .055+.008*sin(5*b), ("7fa64e", "93b45c", "6f9a48")[(j+k+q+f) % 3])
    save(m, "wishing_branch")
    for i, p in enumerate(ends):
        print("  end %2d: (%.3f, %.3f, %.3f)" % (i, *p))


def wish_ribbon():
    m = Relief()

    def strip(points, wide, turnings, tail):
        path = bend(points, 6)
        last = len(path)-1

        def place(u, v):
            i = min(last, u*last)
            a = int(min(last-1, i))
            f = i-a
            c = add(mul(path[a], 1-f), mul(path[a+1], f))
            t = turnings(u)
            s = (2*v-1)*wide*(1 if u < .9 or not tail else 1)
            notch = .017*(1-abs(2*v-1))*smooth(.93, 1, u) if tail else 0
            return add(c, (s*cos(t), notch, s*sin(t)), mul((-sin(t), 0, cos(t)), .0024*sin(pi*v)))

        def shade(u, v):
            hem = smooth(.8, .93, abs(2*v-1))
            return tone("fffaf0", .93+.05*sin(9*u+3*v)-.1*hem*(abs(2*v-1) < .97)+.04*(abs(2*v-1) >= .97))
        sheet(m, 6*len(points), 8, place, shade, False, back=.0016)
    # Two tails of their own length turn lazily in the air.
    strip([(-.003, -.022, .006), (-.012, -.07, .011), (-.014, -.14, .003), (-.004, -.21, .008), (-.01, -.283, .002)], .0125, lambda u: .25+1.0*sin(2.6*u), True)
    strip([(.003, -.022, .002), (.013, -.06, .0), (.018, -.115, .008), (.012, -.17, .004), (.02, -.222, .01)], .0125, lambda u: -.35-1.15*sin(2.4*u), True)
    # Around the twig at the origin, then a knot.
    first = len(m.points)

    def loop(u, v):
        a = -pi/2+tau*(.03+.94*u)
        q = .0092+.0022*abs(sin(3*pi*v))
        return (v-.5)*.02*(1-.45*abs(2*u-1)**4), q*sin(a)-.001-.009*(abs(2*u-1)**6), q*cos(a)
    sheet(m, 26, 8, loop, lambda u, v: tone("fffaf0", .9+.1*abs(sin(3*pi*v))), False, back=.0014)

    def knot(p, a, i, tint):
        fold = abs(sin(2.5*a+.5*i))
        return (p[0]*(1+.1*fold), p[1], p[2]*(.75+.12*fold)), mul(tint, .82+.2*fold)
    m.profile((0, -.018, .003), [(-.0085, .0035, .8), (-.007, .0085, .92), (-.002, .0118, 1), (.003, .0112, 1.02), (.0075, .0075, .95), (.0085, .003, .85)], "fffaf0", 24, deform=knot)
    clean(m)
    save(m, "wish_ribbon")


# --- 10. Skirting door ---------------------------------------------------------------------

PAINTED = "c9bea6"


def plk(m, x, y, w, h, back, front, color, seed=0, grain=None, bevel=.003):
    """A small board on the current plane, like board() in decorations.py, but in far fewer points."""
    lying = w >= h
    long, wide = (w, h) if lying else (h, w)
    e = min(bevel, wide*.3, (front-back)*.3)
    rings = []
    steps = max(1, min(5, round(long/.14)))
    for i in range(-1, steps+2):
        t = min(1, max(0, i/steps))
        k = e*.7 if i in (-1, steps+1) else 0
        a = -long/2+long*t
        if i in (0, steps):
            a += e if i == 0 else -e
        ring = []
        b, f = back+k, front-k
        o = wide/2-k
        for c, z, s in ((-o+e, f, 1.0), (-o, f-e, .9), (-o, b+e, .8), (-o+e, b, .74), (o-e, b, .76), (o, b+e, .88), (o, f-e, 1.0), (o-e, f, 1.06)):
            q = (x+a, y+c) if lying else (x-c, y+a)
            ring.append(m.point(m.pos(*q, z), tone(color, s*(1+.03*sin(9*a+seed*7))*(.86 if k else 1))))
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        m.strip(a, b)
    m.cap(rings[0][::-1])
    m.cap(rings[-1])


def panelled(m, x0, x1, y0, y1, back, front, color, nx=14, ny=16):
    """A broad board with points all over its face, for paint that is lit evenly."""
    first = len(m.points)
    m.plane()
    paint_ = lambda u, v: tone(color, 1+.025*wander(5*(x0+(x1-x0)*v), 3*u, 2)+.02*sin(140*(x0+(x1-x0)*v)+2*sin(9*u)))
    skin(m, ny, nx, lambda u, v: (x0+(x1-x0)*v, y0+(y1-y0)*u, front), paint_, Z, False)
    skin(m, 3, nx, lambda u, v: (x0+(x1-x0)*v, y0+(y1-y0)*u, back), lambda u, v: tone(color, .8), mul(Z, -1), False)
    for x, out in ((x0, -1), (x1, 1)):
        skin(m, ny, 2, lambda u, v: (x, y0+(y1-y0)*u, back+(front-back)*v), lambda u, v: tone(color, .9), mul(X, out), False)
    for y, out in ((y0, -1), (y1, 1)):
        skin(m, 2, nx, lambda u, v: (x0+(x1-x0)*v, y, back+(front-back)*u), lambda u, v: tone(color, .9), mul(Y, out), False)
    clean(m, first)


def mould(m, x0, x1, profile, color, columns=14):
    """A strip of molding along X. The profile goes from its back foot over the front to its back top, as (y, z, shade)."""
    first = len(m.points)
    rings = []
    for i in range(columns+1):
        x = x0+(x1-x0)*i/columns
        rings.append([m.point((x, y+.0006*sin(23*x+3*y), z), tone(color, s*(1+.02*sin(31*x)))) for y, z, s in profile])
    for a, b in zip(rings, rings[1:]):
        m.strip(a, b)
    m.cap(rings[0][::-1])
    m.cap(rings[-1])
    # Whichever way around the profile was given, it has to face out.
    f = m.faces[-1]
    p, q, w = (m.points[k] for k in f)
    if cross(sub(q, p), sub(w, p))[0] < 0:
        count = 2*len(profile)*columns+2*(len(profile)-2)
        m.faces[-count:] = [t[::-1] for t in m.faces[-count:]]
    plainly(m, first)


def thimble(m, at, r, high, color="a9a498", up=True, rows=34, n=60, deep="5d5a55"):
    """A sewing thimble with its rows of dents. With "up" its mouth is above."""
    first = len(m.points)

    def wall(u, v):
        """From the closed end to the mouth."""
        a = tau*v
        if u < .22:
            k = u/.22
            q, y = r*.76*sin(k*pi/2), .1*high*(1-cos(k*pi/2))
        else:
            k = (u-.22)/.78
            q, y = r*(.76+.2*k), high*(.1+.9*k)
        dent = max(0, sin(12*a+pi*(int(k*6) % 2)))*max(0, sin(pi*((k*6) % 1))) if .22 < u < .78 else 0
        band = .05*r*smooth(.84, .86, u)*smooth(.93, .91, u)
        q -= .06*r*dent-band
        return at[0]+q*cos(a), at[1]+(y if up else high-y), at[2]+q*sin(a)
    skin(m, rows, n, wall, lambda u, v: tone(color, .84+.16*u), ("heart", add(at, (0, high/2, 0))))
    y, s = (at[1]+high, 1) if up else (at[1], -1)
    hoop(m, [((at[0]+r*.985*cos(i*tau/40), y-s*r*.03, at[2]+r*.985*sin(i*tau/40)), r*.065, 1.06) for i in range(40)], color, 8)
    if up:
        skin(m, 5, 30, lambda u, v: (at[0]+r*(.93-.14*u-.79*max(0, u*5-4))*cos(tau*v), y-high*.7*min(1, u*1.25), at[2]+r*(.93-.14*u-.79*max(0, u*5-4))*sin(tau*v)), lambda u, v: tone(deep, 1-.45*u), Y)
    clean(m, first)


def skirting_door():
    m = Relief()
    back, face = -.05, -.016
    half, top = .074, .226
    # The hole in the wall was filled up around the frame with clay, between pebbles that hold it.
    m.plane()
    side_x, crest = .112, .322

    def arch(x):
        return max(top+.001, .208+(crest-.212)*sqrt(max(0, 1-(x/side_x)**2)))

    def clay(x, y):
        return mul(tone("a08d76"), 1+.09*wander(26*x, y*9, 2)+.05*wander(60*x, 60*y, 5))
    first = len(m.points)
    for z, out in ((face, 1), (back, -1)):
        lump = (lambda x, y: .0014*wander(40*x, 40*y, 1)*smooth(.03, .045, sqrt(x*x+(y-.279)**2))) if out > 0 else (lambda x, y: 0)
        for s in (-1, 1):
            skin(m, 12, 4, lambda u, v: (s*(half+(side_x-half)*v), top*u, z+lump(s*(half+(side_x-half)*v), top*u)), lambda u, v: clay(s*(half+(side_x-half)*v), top*u), mul(Z, out), False)
        skin(m, 8, 24, lambda u, v: (side_x*(2*v-1), top+(arch(side_x*(2*v-1))-top)*u, z+lump(side_x*(2*v-1), top+(arch(side_x*(2*v-1))-top)*u)), lambda u, v: clay(side_x*(2*v-1), top+(arch(side_x*(2*v-1))-top)*u), mul(Z, out), False)
    clean(m, first)
    # Pebbles up one side, over the top and down the other. No two are alike.
    first = len(m.points)
    line = [(-side_x, .02*i) for i in range(11)]+[(-side_x*cos(b), .212+(crest-.212)*sin(b)) for b in (pi*i/40 for i in range(1, 40))]+[(side_x, .2-.02*i) for i in range(11)]
    gone = [0]
    for a, b in zip(line, line[1:]):
        gone.append(gone[-1]+sqrt((a[0]-b[0])**2+(a[1]-b[1])**2))
    halves = (.026, .018, .023, .029, .017, .021, .027, .019, .024, .016, .028, .02, .025, .018, .027, .022, .017, .026)
    scale = gone[-1]/(2*sum(halves))
    at = 0
    for i, q in enumerate(halves):
        q *= scale
        want = at+q
        at += 2*q
        k = min(len(gone)-2, max(j for j in range(len(gone)) if gone[j] <= want))
        t = (want-gone[k])/(gone[k+1]-gone[k])
        a, b = line[k], line[k+1]
        x, y = a[0]+(b[0]-a[0])*t, a[1]+(b[1]-a[1])*t
        way = atan2(b[1]-a[1], b[0]-a[0])
        part = Relief()
        thick = (.0175, .0205, .016, .019)[i % 4]
        pebble(part, O, (q*1.07, thick, .0235+.003*sin(5*i)), ("a89c89", "8f8c88", "b7a184", "9c8b74", "a5a29a")[(i*3+i//5) % 5], i+3, 0, n=12, rows=8, moss=.5*(i in (4, 10, 15)))
        put(m, part, (x, max(y, q*.86), -.029), spin(Z, way+.12*sin(7*i)))
    # Whatever goes behind the wall is cut off flat.
    m.points[first:] = [(x, max(0, y), max(back, z)) for x, y, z in m.points[first:]]
    clean(m, first)
    # The hall behind the door: striped paper, a floor board, a hook with a scarf and a picture.
    m.plane()
    first = len(m.points)
    for i in range(9):
        x = -half+2*half*(i+.5)/9
        board(m, x, top/2+.003, 2*half/9+.0003, top-.004, back+.0005, back+.0035, ("c9966b", "d8b48a")[i % 2], 0, None, .0006)
    for s in (-1, 1):
        m.plane((s*half, 0, 0), (0, 0, s), Y)
        board(m, s*(back+face)/2 if s > 0 else -(back+face)/2, top/2, .034, top, -.001, .0015, "a97a55", 0, None, .001)
    m.plane()
    board(m, 0, .055, 2*half, .005, back+.003, back+.006, "8a5a3a", 0, None, .001)
    ball(m, (-.03, .15, back+.006), (.0035, .0035, .005), BRASS, 9)
    m.sweep([((-.031, .15, back+.008), .004, .9), ((-.036, .12, back+.0085), .006, 1), ((-.034, .085, back+.0085), .0068, 1.02), ((-.035, .078, back+.0085), .005, .9)], "6b7f9c", 9, X)
    board(m, .03, .14, .034, .042, back+.003, back+.007, HONEY, 0, None, .003)
    board(m, .03, .14, .024, .032, back+.006, back+.0078, "f0e4c8", 0, None, .001)
    sprig(m, .03, .143, back+.0078, .9, .009, .004, "7f9f58", .002)
    sprig(m, .027, .134, back+.0078, -1.0, .006, .003, "b8432f", .002)
    plainly(m, first)
    first = len(m.points)
    board(m, 0, .004, 2*half, .008, back, face+.006, "9a6a45", .4, None, .002)
    grained(m, first, "board", .4)
    # Frame with a stepped profile, corner blocks and a lintel.
    first = len(m.points)
    trim = "d8cfba"
    for s in (-1, 1):
        edge = [(-.0105, back+.008, .7), (-.0105, face+.004, .85), (-.0088, face+.0072, .98), (-.0052, face+.0074, .9), (-.0042, face+.0102, 1), (0, face+.0108, 1.04)]
        edge += [(-x, z, q) for x, z, q in edge[-2::-1]]
        skin(m, 14, len(edge)-1, lambda u, v: (s*(half+.0085)+edge[round(v*(len(edge)-1))][0], .008+(top-.006)*u, edge[round(v*(len(edge)-1))][1]), lambda u, v: tone(trim, edge[round(v*(len(edge)-1))][2]), Z, False)
        board(m, s*(half+.0085), .015, .026, .03, face-.004, face+.0125, trim, 0, None, .003)
    board(m, 0, top+.0095, 2*half+.046, .021, face-.004, face+.0095, trim, 0, None, .003)
    board(m, 0, top+.023, 2*half+.058, .008, face-.004, face+.0165, trim, 0, None, .003)
    plainly(m, first)
    # A round window over it, with a turned frame and two glazing bars.
    first = len(m.points)
    cy = .279
    m.profile((0, cy, face), [(.0006, .0215, .5), (.0007, .012, .42), (.0008, .0005, .4)], "4a3428", 30, Z, ref=Y, caps=False)
    m.profile((0, cy, face), [(-.002, .0305, .7), (.004, .0308, .92), (.0085, .0285, 1.05), (.0095, .0255, 1.08), (.0085, .0225, 1), (.0045, .021, .85), (.0005, .0208, .6)], trim, 40, Z, ref=Y, caps=False)
    for a in (.0, pi/2):
        d = (cos(a)*.0215, sin(a)*.0215, 0)
        m.sweep([(add((0, cy, face+.0055), mul(d, k)), .0017, 1) for k in (-1, 0, 1)], trim, 6, Z)
    plainly(m, first)
    # A blue button is the doormat, and a thimble holds a paper umbrella.
    button(m, (.0, .003, .0165), Y, .031, "5f7f93", "e8d9b8")
    thimble(m, (.115, 0, .026), .0215, .047)
    first = len(m.points)
    foot, tip = (.118, .012, .028), (.104, .134, .008)
    way = unit(sub(tip, foot))
    m.sweep([(foot, .0013, .9), (add(foot, mul(way, .06)), .0014, 1), (tip, .0014, 1.05)], "d8b27a", 7, X)
    side, over = aim(way, Z)

    def paper(u, v):
        a = tau*v
        fold = abs(sin(4*a))
        q = (.0024+.0088*sin(pi*(.06+.62*u))**1.2)*(.62+.38*fold)
        return add(foot, mul(way, .108-.071*u), mul(side, q*cos(a)), mul(over, q*sin(a)))
    skin(m, 12, 48, paper, lambda u, v: mul(tone("c9524a") if not (.62 < u < .8) else tone("f0dfb8"), .72+.36*abs(sin(4*tau*v))), ("heart", add(foot, mul(way, .07))))
    ball(m, tip, (.0024,)*3, "8c4a4a", 9)
    m.sweep([(add(foot, mul(way, .062), mul(side, .009*cos(k*tau/16)), mul(over, .009*sin(k*tau/16))), .0009, 1) for k in range(17)], "f0dfb8", 5, way)
    plainly(m, first)
    # Clogs from two halves of a pistachio shell.
    for s in (-1, 1):
        first = len(m.points)
        turn = spin(Y, .25+.3*s)

        def shoe(u, v, q=1.0):
            a = tau*v
            z = (u-.5)*.036
            w = .0082*max(0, sin(pi*(.001+.998*u)))**.5*(1-.12*u)*q
            return add((-.112+.0115*s, 0, .024), turn((w*cos(a), .0062+w*.75*sin(a)*(1 if sin(a) < 0 else (1.15 if u > .5 else .3)), z)))
        skin(m, 12, 18, shoe, lambda u, v: mix(tone("d9c195", .9+.1*u), tone("6b4c38"), .85*smooth(.3, .6, sin(tau*v))*(u < .52)), ("heart", (-.112+.0115*s, .0062, .024)))
        clean(m, first)
    save(m, "skirting_door")

    # The door turns on the line x = 0, z = 0 at its left edge.
    m = Relief()
    wide, low, high, thick = 2*half-.004, .0145, top-.003, .0105
    paint_ = "64845f"
    first = len(m.points)
    m.plane()
    board(m, wide/2, (low+high)/2, wide, high-low, -thick, -.003, paint_, 0, None, .002)
    frame = [(wide/2, high-.0115, wide, .023), (wide/2, low+.0155, wide, .031), (wide/2, .108, wide, .02), (.0115, (low+high)/2, .023, high-low), (wide-.0115, (low+high)/2, .023, high-low), (wide/2, (low+high)/2, .018, high-low)]
    for i, (x, y, w, h) in enumerate(frame):
        for z0, z1 in ((-.004, .0008*(i % 2)), (-thick-.0025-.0008*(i % 2), -thick+.001)):
            board(m, x, y, w, h, z0, z1, paint_, 0, None, .0018)
    for x in (.0435, wide-.0435):
        for y0, y1 in ((.0475, .096), (.12, high-.025)):
            for z0, z1 in ((-.004, -.0006), (-thick-.002, -thick+.001)):
                board(m, x, (y0+y1)/2, .033, y1-y0-.004, z0, z1, "71946b", 0, None, .004)
    plainly(m, first)
    # A brass pin for a knob, on both sides, and hinges bent from wire.
    first = len(m.points)
    m.profile((wide-.0115, .108, 0), [(0, .0052, .75), (.0014, .005, .95), (.002, .0022, .85), (.007, .002, .95), (.0078, .0052, .95), (.0095, .0066, 1.05), (.012, .0058, 1.12), (.0138, .003, 1.15), (.0142, .0003, 1.15)], "b98f4a", 18, Z, ref=Y)
    m.profile((wide-.0115, .108, -thick-.002), [(0, .003, .8), (.004, .0022, .9), (.0055, .0048, 1), (.008, .0035, 1.1), (.0085, .0003, 1.1)], "b98f4a", 14, mul(Z, -1), ref=Y)
    for y in (.045, .185):
        m.profile((.0, y, .0008), [(-.009, .0022, .8), (-.008, .003, 1), (-.0008, .003, 1.05), (0, .0026, .7), (.0008, .003, 1), (.008, .003, 1.05), (.009, .0022, .9)], "b98f4a", 11)
        board(m, .0105, y, .018, .008, -.001, .0016, "b98f4a", 0, None, .001)
        ball(m, (.015, y, .0016), (.0014, .0014, .001), "7a5a30", 7)
    clean(m, first)
    # A wreath of thyme with a scrap of ribbon.
    at = (wide/2, .163, .0025)
    first = len(m.points)
    hoop(m, [(add(at, (.0175*cos(k*tau/26), .0175*sin(k*tau/26), 0)), .0013, 1) for k in range(26)], "8f7a45", 5, Z)
    for i in range(30):
        a = i*tau/30
        p = add(at, (.0175*cos(a), .0175*sin(a), .0008))
        b = a+pi/2+.8*(-1)**i
        blade(m, p, add(p, (.0085*cos(b), .0085*sin(b), .0022)), .0021, ("5f8a4a", "7fa35a", "93b060")[i % 3], up=Z, veins=0, rows=4, columns=2)
        if i % 5 == 2:
            petals(m, add(p, (0, 0, .003)), Z, .0042, 4, "b79ac8", "f0e0c0", .6, .2, i, rows=2, columns=2)
    for s in (-1, 1):
        m.sweep([(add(at, (0, -.0175, .003)), .0016, .9), (add(at, (.0045*s, -.026, .0035)), .0019, 1), (add(at, (.0055*s, -.036, .0025)), .0016, 1.05)], "c9524a", 6, Z)
        m.sweep([(add(at, (.006*s*(1-cos(q))+.0005*s, -.0175+.0036*sin(q), .0035)), .0011, 1) for q in (k*tau/10 for k in range(11))], "c9524a", 5, Z)
    ball(m, add(at, (0, -.0175, .004)), (.0024, .0022, .002), "a83f38", 9)
    plainly(m, first)
    save(m, "skirting_door_door")

    m = Relief()
    m.plane()
    board(m, 0, .0112, 2*half-.003, .0056, face-.012, face-.006, "ffe2a0", 0, None, .0005)
    m.profile((0, cy, face), [(.0022, .0212, 1), (.0026, .012, 1), (.0028, .0005, 1)], "ffe2a0", 30, Z, ref=Y, caps=False)
    save(m, "skirting_door_pane")


# --- 11. Jar garden ------------------------------------------------------------------------

def maidenhair(m, root, way, size, seed=0, reach=.6, wall=.122):
    """A frond on a wiry black stem, with small fans on both sides."""
    first = len(m.points)
    way = unit((way[0], 0, way[2]))
    side = cross(way, Y)
    path = [add(root, mul(way, size*reach*(.16*t+.84*t*t)), (0, size*(1.18*t-.52*t**3), 0), mul(side, size*.06*sin(3*t+seed))) for t in (i/9 for i in range(10))]
    # The glass is in the way of the longest ones.
    for i, (x, y, z) in enumerate(path):
        far = sqrt(x*x+z*z)
        if far > wall*.8:
            k = wall*(.8+.2*(1-exp(-(far/wall-.8)/.2)))/far
            path[i] = (x*k, y+.25*(far-far*k), z*k)
    m.sweep([(p, size*(.0125-.0008*i), .9+.03*i) for i, p in enumerate(path)], "4a3330", 5, side)

    def fan(at, out, up, q, color):
        across = unit(cross(up, out))
        lift = cross(out, across)

        def place(u, v):
            b = (v-.5)*2.5
            k = q*u*(1+.06*cos(4*pi*v))*(1-.12*(2*v-1)**2)
            return add(at, mul(out, k*cos(b)), mul(across, k*sin(b)), mul(lift, q*.16*(u*u)*cos(5*pi*v)*.6))
        sheet(m, 2, 4, place, lambda u, v: tone(color, .8+.28*u), False, back=q*.04)
    for i in range(3, 10):
        along = unit(sub(path[i], path[i-1]))
        grow = sin(pi*(i-1)/11)
        for s in (-1, 1):
            q = size*(.085+.06*grow)
            stem = add(path[i], mul(side, s*size*.07*(1+grow)), mul(along, size*.05), (0, .01*size, 0))
            m.sweep([(path[i], size*.006, .9), (stem, size*.005, 1)], "4a3330", 4, along)
            out = unit(add(mul(side, s), mul(along, .55), (0, -.22, 0)))
            fan(stem, out, (0, .8, .6), q, ("86ad5c", "9cc070", "76a052")[(i+(s > 0)+seed) % 3])
    fan(path[-1], unit(sub(path[-1], path[-2])), Y if abs(unit(sub(path[-1], path[-2]))[1]) < .9 else way, size*.12, "a9ca7c")
    plainly(m, first)


JAR = ((.052, .118), (.056, .138), (.066, .149), (.085, .153), (.16, .156), (.3, .156), (.36, .15), (.4, .133), (.43, .108), (.447, .092), (.458, .087), (.472, .086))


def jar_garden():
    m = Relief()
    first = len(m.points)
    # A slice of a branch, bark and all.
    knobbly = lambda a: 1+.02*sin(3*a+1)+.014*sin(7*a)+.008*sin(13*a)
    m.profile(O, [(0, .168, .62), (.004, .176, .8), (.012, .18, .95), (.03, .178, 1), (.038, .175, .95), (.041, .169, .8)], "7a573d", 72, caps=False, deform=lambda p, a, i, c: ((p[0]*knobbly(a), p[1], p[2]*knobbly(a)), mul(c, 1+.09*sin(23*a+i))))
    m.mark("log_bark", first)
    m.profile(O, [(.0006, .169, .7), (.0004, .001, .75)][::-1], "b98a56", 40, caps=False)
    sawn(m, (0, .0335, 0), .19, .7, Y, "d3a468", wobble=lambda a: 1)
    m.profile(O, [(.0405, .1695, .8), (.0435, .167, 1), (.0438, .15, 1)], "d3a468", 60, caps=False, deform=lambda p, a, i, c: ((p[0]*knobbly(a), p[1], p[2]*knobbly(a)), c))
    # From below: gravel, then dark soil, then the hills.
    rng = random.Random(4)
    for row in range(3):
        for i in range(23):
            a = (i+.5*row)*tau/23
            q = .126+.003*sin(3*i)
            pebble(m, (q*cos(a), .0685+.0185*row, q*sin(a)), (.0195, .0125, .018), PEBBLES[(i*3+row*2+i//4) % 5], i+row*30, -a, n=8, rows=5)
    m.profile(O, [(.0585, .001, .6), (.0588, .125, .7), (.112, .13, .6)], "6d6257", 34, caps=False)

    def hills(q, a):
        x, z = q*cos(a), q*sin(a)
        back = .048*exp(-((x+.05)**2+(z+.062)**2)/.0042)+.03*exp(-((x-.075)**2+(z+.05)**2)/.003)
        edge = .012*exp(-((x+.095)**2+(z-.05)**2)/.0018)+.014*exp(-((x-.1)**2+(z-.055)**2)/.0016)
        return .149+back+edge
    m.profile(O, [(.106, .001, .5), (.106, .1435, .8), (.11, .1475, .95), (.128, .1485, 1), (.146, .1475, 1.05)], "6e4f3c", 60, caps=False, deform=lambda p, a, i, c: ((p[0], p[1]+(.004*sin(5*a)+.0025*sin(11*a) if i in (1, 2) else 0), p[2]), mul(c, 1+.12*sin(17*a+3*i))))
    plainly(m, first+0)

    def path_at(z):
        return .012+.03*sin(17*(z+.01))
    green = [(i*GOLDEN, sqrt((i+.5)/70), .7+.5*((i*.389) % 1)) for i in range(70)]

    def swell(x, z):
        near = min(((x/.146-q*cos(b))**2+(z/.146-q*sin(b))**2)/w for b, q, w in green)
        return sqrt(max(0, 1-near*70*.62))

    def ground(u, v):
        a = tau*v
        q = .1465*u
        x, z = q*cos(a), q*sin(a)
        trod = smooth(.026, .015, abs(x-path_at(z)))*smooth(-.03, -.01, z)
        return x, hills(q, a)+(.0085*swell(x, z)-.002)*(1-trod)-(.012 if u > .99 else 0)-.002*trod, z

    def cover(u, v):
        x, y, z = ground(u, v)
        trod = smooth(.026, .015, abs(x-path_at(z)))*smooth(-.03, -.01, z)
        moss_ = mix(tone("456128"), tone("90a344"), .1+.8*swell(x, z))
        return mul(mix(moss_, tone("7b6047"), trod), 1+.08*wander(60*x, 3, 55*z))
    here = len(m.points)
    skin(m, 21, 66, ground, cover, Y)
    clean(m, here)
    spots = [[path_at(z)+s*.0068+.0012*sin(9*i), z+.002*s, .0066+.0009*sin(4*i+s)] for i, z in enumerate((.122, .108, .094, .08, .066, .052, .038, .024)) for s in (-1, 1)]
    for i in range(len(spots)):
        cobble(m, spots, i, .0045+.001*sin(3*i), ("a89c89", "8c8a88", "bdb29f", "a48c78")[(i*3) % 4], .002, None, lambda x, y, z: (x, y+.1475, z), 10, i, sink=.004, tight=1.1)
    # A house grown from an acorn, with its cap for a roof.
    hx, hz = path_at(.012)-.002, -.018
    base = .1465
    here = len(m.points)

    def nut(p, a, i, c):
        return p, mul(c, 1+.035*sin(26*a)+.03*sin(3*a))
    m.profile((hx, base, hz), [(-.006, .03, .7), (.004, .036, .85), (.018, .0405, .95), (.036, .042, 1), (.052, .0405, .98), (.066, .036, .8)], "c49a63", 48, caps=False, deform=nut)
    acorn_cap(m, (hx, base+.056, hz), unit((.1, 1, .02)), .0535, "7f5637", inside=False)
    skin(m, 1, 36, lambda u, v: (hx+(.0535-.02*u)*cos(tau*v), base+.0565-.1*(.0535-.02*u)*cos(tau*v), hz+(.0535-.02*u)*sin(tau*v)), lambda u, v: tone("5a3d29"), mul(Y, -1))
    # Door, window and a doorstep, set on the round wall.
    z = hz+.0405
    m.plane((hx, base, z), X, Y)
    arch = [(-.0115, .002), (.0115, .002)]+[(.0115*cos(b), .0265+.0115*sin(b)) for b in (k*pi/10 for k in range(11))]
    m.slab([(1.28*x, .002+1.13*(y-.002)) for x, y in arch], -.006, .0012, "e0cfa6", .0015, closed=True)
    m.slab(arch, -.004, .0026, "a8483a", .0012, closed=True)
    for x in (-.0038, .0038):
        m.cord([(hx+x, base+.004, z+.0028), (hx+x, base+.034, z+.0028)], .0005, "7a3228", 4)
    ball(m, (hx+.0068, base+.018, z+.0038), (.0015,)*3, "d9b45c", 8)
    for a in (-.86, .82):
        way = (sin(a), 0, cos(a))
        at = add((hx, base+.031, hz), mul(way, .0402))
        m.profile(at, [(-.002, .0092, .8), (.0016, .0094, 1), (.0024, .008, 1.08), (.0012, .0066, .8)], "e0cfa6", 18, way, ref=Y, caps=False)
        m.profile(at, [(.0008, .0068, 1.08), (.001, .0002, 1.12)], "f2c868", 14, way, ref=Y, caps=False)
        across = cross(Y, way)
        m.cord([add(at, mul(across, -.0066), mul(way, .0018)), add(at, mul(across, .0066), mul(way, .0018))], .0007, "e0cfa6", 5, Y)
        m.cord([add(at, (0, -.0066, 0), mul(way, .0018)), add(at, (0, .0066, 0), mul(way, .0018))], .0007, "e0cfa6", 5, across)
    m.plane()
    plainly(m, here)
    # Ferns behind, and two fairy-sized toadstools in front.
    for i, (a, q, k) in enumerate(((2.7, .16, 0), (1.7, .185, 0), (3.6, .125, 0), (.9, .17, 0), (4.5, .1, 0), (.1, .13, 0), (2.2, .13, 0))):
        maidenhair(m, (-.056+.006*cos(a), .19, -.066-.006*sin(a)), (cos(a), 0, -sin(a)), q, i)
    for i, (a, q) in enumerate(((.5, .085), (2.2, .08), (3.9, .06))):
        maidenhair(m, (.082, .172, -.055), (cos(a), 0, -sin(a)), q, i)
    for x, zz, h in ((-.062, .06, .03), (-.078, .047, .021), (.075, .066, .024)):
        here = len(m.points)
        y = ground(sqrt(x*x+zz*zz)/.1465, (atan2(zz, x)/tau) % 1)[1]-.003
        m.sweep([((x, y, zz), .0032, .85), ((x+.001, y+h*.6, zz), .0024, 1), ((x, y+h, zz), .0024, 1)], "eee0c2", 8, X)
        plainly(m, here)
        toadstool(m, (x, y+h-.002, zz), unit((.1, 1, .15)), .0105, 2.3, .0085, ("b8402f", "a83628", "f3e8d0"), 10, 0, .05, .01, x*50, .2, 4, rows=6)
        here = len(m.points)
        for k in range(7):
            a, q = k*GOLDEN, (0, .45, .5, .52, .78, .8, .76)[k]
            top = .0085*(1-q**2.3)
            p = add((x, y+h-.002, zz), (q*.0105*cos(a), top*.99, q*.0105*sin(a)))
            m.profile(p, [(-.0002, .0014, .95), (.0007, .0011, 1.05), (.0009, .0001, 1.08)], "f4ead4", 7, unit((q*cos(a), 1.1, q*sin(a))), caps=False)
        plainly(m, here)
    # The cork, and string around the neck with a paper tag.
    here = len(m.points)

    def corky(p, a, i, c):
        pit = max(0, wander(95*p[0]+3*i, 210*p[1]+2*sin(9*a), 95*p[2]))**2
        return (p[0]*(1-.02*pit), p[1], p[2]*(1-.02*pit)), mul(c, 1-.28*pit)
    m.profile(O, [(.425, .001, .7), (.426, .072, .75), (.43, .077, .85), (.45, .08, .95), (.472, .082, .98), (.49, .0835, 1), (.51, .0845, 1.0), (.53, .0855, 1), (.543, .0845, 1.04), (.55, .079, 1.08), (.5505, .055, 1.02), (.551, .028, 1.03), (.551, .0005, 1.02)], "b98a5c", 52, caps=False, deform=corky)
    clean(m, here)
    for k in range(3):
        here = len(m.points)
        hoop(m, [((.0945*cos(i*tau/50), .4475+.0052*k+.0008*sin(3*i), .0945*sin(i*tau/50)), .0031, .94+.1*(i % 2)) for i in range(50)], ROPE, 6)
        plainly(m, here)
    cord(m, bend([(.03, .452, .092), (.045, .43, .107), (.05, .405, .124)], 4), .0018)
    here = len(m.points)
    m.plane((.052, .378, .143), unit((1, 0, -.35)), unit((-.05, 1, -.3)))
    m.slab([(-.017, -.022), (.017, -.022), (.017, .015), (.009, .024), (-.009, .024), (-.017, .015)], -.0008, .0009, "efe3c6", .0006, closed=True)
    for s in (-1, 0, 1):
        sprig(m, .0055*s, .001-.002*abs(s), .0008, pi/2-.75*s, .0085, .003, ("7f9f58", "93b060")[s == 0], .0016)
    m.cord([m.pos(0, -.014, .0012), m.pos(0, .003, .0012)], .0007, "7f9f58", 4)
    m.plane()
    plainly(m, here)
    save(m, "jar_garden")

    m = Relief()
    rows = [(.0455, .001), (.0455, .1), (.0465, .112)]+[(y-.001, q) for y, q in JAR]
    lip = [(.474, .092), (.479, .0965), (.4855, .098), (.492, .096), (.4955, .0905), (.493, .0865), (.486, .0855), (.472, .0835)]
    m.profile(O, [(y, q, 1) for y, q in rows+lip], "cfe0dc", 60, caps=False)
    clean(m)
    save(m, "jar_garden_glass")


# --- 12. Fairy dollhouse -------------------------------------------------------------------

FLOORS = (.045, .345)
CEILINGS = (.325, .618)


def crate_side(m, x, seed):
    """Four boards, nailed to a batten in front and one behind."""
    s = 1 if x > 0 else -1
    m.plane((x, 0, 0), (0, 0, -s), Y)
    for i in range(4):
        y = .03+.1475*(i+.5)
        first = len(m.points)
        plk(m, (.02+.0015*sin(3*i+seed))*s, y, .378, .1468, -.011, .011, ("b98048", "c08b52", "ad7440", "b5844e")[(i+seed) % 4], 0, None, .008)
        grained(m, first, "lengthwise", .17+.23*i+.1*seed)
    for u in (-.155*s, .195*s):
        first = len(m.points)
        plk(m, u, .325, .034, .59, .009, .024, "a3713f", 0, None, .006)
        grained(m, first, "upright", .4+u)
        first = len(m.points)
        for i in range(8):
            y = .066+.0735*i
            m.profile(m.pos(u+.006*(-1)**i, y, .0235), [(0, .0046, .7), (.0012, .0042, 1), (.0018, .0004, 1.05)], "6f665e", 6, m.n, ref=Y)
        plainly(m, first)
    m.plane()


def scrap(m, x0, x1, y0, y1, z, color, mark, step, seed=0, torn=.004):
    """A piece of wallpaper with a torn edge, and its print in low relief."""
    first = len(m.points)
    m.plane()

    def place(u, v):
        rag = lambda t: torn*(.6*sin(23*t+seed)+.4*sin(57*t+2*seed))
        x = x0+(x1-x0)*v+(rag(9*u) if v in (0, 1) else 0)
        y = y0+(y1-y0)*u+(rag(9*v+2) if u in (0, 1) else 0)
        return x, y, z+.0012*wander(9*u, 7*v, seed)*(0 < u < 1)
    skin(m, 9, 12, place, lambda u, v: tone(color, .98+.05*wander(5*u, 4*v, seed)), Z, False)
    if mark:
        rows, columns = round((y1-y0)/step), round((x1-x0)/step)
        for j in range(rows):
            for i in range(columns):
                x, y = x0+(x1-x0)*(i+.5+.5*(j % 2)-.25)/columns, y0+(y1-y0)*(j+.5)/rows
                mark(m, x, y, z+.0006, i+j)
    m.plane()
    plainly(m, first)


def fleck(m, x, y, z, a, long, wide, color, rise=.0008):
    """A painted leaf or petal, as small as they come."""
    u, v = cos(a), sin(a)
    rim = [m.point(m.pos(x+u*long*p-v*wide*q, y+v*long*p+u*wide*q, z), tone(color, .92)) for p, q in ((-1, 0), (-.45, -.85), (.35, -.9), (1, 0), (.35, .9), (-.45, .85))]
    tip = m.point(m.pos(x, y, z+rise), tone(color, 1.03))
    m.faces += [(rim[i-1], rim[i], tip) for i in range(6)]


def print_sprig(m, x, y, z, k):
    for a in (.5, 2.6, 4.7):
        fleck(m, x+.007*cos(a+k), y+.007*sin(a+k), z, a+k, .0075, .0034, ("7f9f6a", "93ad7a")[k % 2], .001)


def print_bud(m, x, y, z, k):
    for q in range(4):
        a = q*tau/4+.4*k
        fleck(m, x+.0055*cos(a), y+.0055*sin(a), z, a, .0056, .0042, ("b8605a", "c97a6a")[k % 2], .001)
    fleck(m, x, y, z+.0009, 0, .0026, .0026, "eec76a", .0008)


def print_star(m, x, y, z, k):
    for q in range(3):
        fleck(m, x, y, z, q*pi/3+.2*k, .0085-.002*(k % 2), .0017, "f0dca0", .001)


def print_dash(m, x, y, z, k):
    fleck(m, x, y, z, pi/4+(k % 2)*pi/2, .0085, .0028, ("7f9cb4", "5f7f93")[k % 2], .001)


def fairy_dollhouse():
    m = Relief()
    m.plane()
    # The back of the crate, seen from inside and from behind.
    for i in range(5):
        first = len(m.points)
        plk(m, -.312+.156*i, .325, .1556, .6, -.21, -.192, ("a9743f", "b5814a", "a06c3a", "b98850", "a9743f")[i], 0, None, .005)
        grained(m, first, "upright", .13+.21*i)
    for s in (-1, 1):
        crate_side(m, .392*s, s+1)
    for y in (.1, .56):
        first = len(m.points)
        plk(m, 0, y, .74, .036, -.214, -.2085, "a3713f", 0, None, .003)
        grained(m, first, "board", y)
    # Floors of narrow boards. The upper one has a hatch for the ladder, on the right at the back.
    hatch = (.262, .372, -.19, -.075)
    for k, (top, thick) in enumerate(((FLOORS[0], .03), (FLOORS[1], .02), (.636, .018))):
        flat(m, top)
        for i in range(6):
            z0, z1 = -.19+.0605*i, -.19+.0605*(i+1)
            spans = [(-.379, .379)]
            if k == 1 and z0 < hatch[3]-.01:
                spans = [(-.379, hatch[0]), (hatch[1], .379)]
            for a, b in spans:
                first = len(m.points)
                plk(m, (a+b)/2, -(z0+z1)/2, b-a, z1-z0-.0012, -thick, 0, ("b88a58", "c4965f", "ab7c4c", "bd9160")[(i+k*2) % 4], 0, None, .0025)
                grained(m, first, "board", .11*i+.3*k)
        m.plane()
        first = len(m.points)
        plk(m, 0, top-thick*.55, .79, thick*1.25, .172, .184, "9a693c", 0, None, .004)
        grained(m, first, "board", .3+.2*k)
    m.plane()
    for a, b in (((hatch[0], FLOORS[1]-.01, hatch[2]), (hatch[0], FLOORS[1]-.01, hatch[3])),):
        first = len(m.points)
        m.plane((hatch[0], 0, 0), (0, 0, -1), Y)
        plk(m, .1325, FLOORS[1]-.008, .118, .026, -.006, .006, "9a693c", 0, None, .003)
        grained(m, first, "lengthwise", .4)
    m.plane()
    # Walls between the rooms, cut from a cigar box, each with an arch to walk through.
    for k, x in enumerate((-.03, .035)):
        lo, hi = FLOORS[k], CEILINGS[k]
        m.plane((x, 0, 0), (0, 0, -1), Y)
        outline = [(-.172, lo), (-.128, lo)]+[(-.075-.053*cos(t), lo+.15+.045*sin(t)) for t in (i*pi/12 for i in range(13))]+[(-.022, lo), (.19, lo), (.19, hi), (-.172, hi)]
        # Two halves, because an arch cannot be filled from its middle.
        first = len(m.points)
        for piece in ([(-.172, lo), (-.128, lo)]+[(-.075-.053*cos(t), lo+.15+.045*sin(t)) for t in (i*pi/12 for i in range(7))]+[(-.075, hi), (-.172, hi)],
                      [(-.075-.053*cos(t), lo+.15+.045*sin(t)) for t in (i*pi/12 for i in range(6, 13))]+[(-.022, lo), (.19, lo), (.19, hi), (-.075, hi)]):
            wall_piece(m, piece, -.008, .008, "c79a66")
        grained(m, first, "upright", .3+.3*k)
        first = len(m.points)
        for z in (-.0095, .0095):
            m.sweep([(m.pos(-.128, lo, z), .0042, .9)]+[(m.pos(-.075-.053*cos(t), lo+.15+.045*sin(t), z), .0042, 1) for t in (i*pi/12 for i in range(13))]+[(m.pos(-.022, lo, z), .0042, .9)], "9a693c", 7, m.n)
        plainly(m, first)
    m.plane()
    # Every room has paper of its own, saved from parcels and packets.
    z = -.1905
    scrap(m, -.376, -.042, FLOORS[0]+.022, CEILINGS[0]-.004, z, "e2d3ae", print_sprig, .042, 1)
    scrap(m, -.018, .376, FLOORS[0]+.022, CEILINGS[0]-.004, z, "dfe0d6", print_dash, .034, 2)
    scrap(m, -.376, .023, FLOORS[1]+.022, CEILINGS[1]-.004, z, "566f86", print_star, .05, 3)
    scrap(m, .047, .376, FLOORS[1]+.022, CEILINGS[1]-.004, z, "ecd9bd", print_bud, .044, 4)
    # A patch where the first roll ran out.
    scrap(m, -.376, -.27, FLOORS[0]+.022, .19, z+.0022, "c98f78", None, .05, 6)
    scrap(m, .27, .376, .47, CEILINGS[1]-.004, z+.0022, "b7c4a0", None, .05, 7)
    for k, (x0, x1) in enumerate(((-.379, -.038), (-.022, .379), (-.379, .027), (.043, .379))):
        first = len(m.points)
        lo = FLOORS[k//2]
        plk(m, (x0+x1)/2, lo+.011, x1-x0, .022, -.1925, -.185, ("e8dfca", "8fa38c", "e8dfca", "b9695a")[k], 0, None, .003)
        plainly(m, first)
    # Rugs: a felt round, a scrap of ticking.
    first = len(m.points)
    m.profile((-.21, FLOORS[0], .02), [(0, .092, .8), (.0022, .0945, .95), (.0034, .092, 1.03), (.0036, .07, 1), (.0036, .046, 1), (.0036, .024, 1), (.0036, .0005, 1)], "8a4f68", 44, caps=False, deform=lambda p, a, i, c: (p, (tone("dcb06a") if i == 3 else tone("e8dcc0") if i == 5 else c)))
    flat(m, FLOORS[1])
    for i in range(9):
        plk(m, .2-.072+.018*i, -.055, .0184, .1, 0, .003, ("6f8aa0", "e8dcc4")[i % 2], 0, None, .001)
    m.plane()
    plainly(m, first)
    # A ladder up to the hatch.
    for s in (-1, 1):
        twig(m, [(.317+.03*s, FLOORS[0], -.07), (.317+.029*s, .2, -.112), (.317+.028*s, .398, -.166)], .0062, .0052, ("8b6546", HAZEL)[s > 0], s, steps=4, n=9)
    for i in range(7):
        t = .1+.128*i
        y, zz = FLOORS[0]+.353*t, -.07-.096*t-.003*sin(pi*t)
        twig(m, [(.279, y+.001*sin(3*i), zz+.004), (.355, y+.0015*cos(2*i), zz+.004)], .0044, .004, ("a67c52", "b58b5c")[i % 2], i, n=7)
    # Acorn cups over the lamps, one in each room.
    for x, y, zz in LAMPS:
        hi = CEILINGS[0] if y < .33 else CEILINGS[1]
        cord(m, [(x, hi+.003-(hi+.003-y-.026)*i/6, zz) for i in range(7)], .0016, "6b5040")
        first = len(m.points)
        m.profile((x, hi, zz), [(-.005, .0025, .8), (-.004, .008, .95), (0, .0095, 1)], "8a5a3a", 14)
        plainly(m, first)
        acorn_cap(m, (x, y, zz), Y, .026, "8b5f3c", fine=False)
    # Gables of board, front and back. The attic window has a frame and bars.
    ridge, eave, reach = 1.012, .628, .432
    line = lambda x: ridge-.012-(ridge-eave)*abs(x)/reach
    for zz, out in ((.158, 1), (-.2, -1)):
        for i in range(9):
            x0, x1 = -.392+.0871*i, -.392+.0871*(i+1)
            m.plane((0, 0, zz), (out, 0, 0), Y)
            a, b = (x0*out, x1*out) if out > 0 else (x1*out, x0*out)
            if out < 0:
                a, b = -x1, -x0
            top = [line(a), line(b)]
            if min(top) < .64:
                top = [max(t, .641) for t in top]
            shape = [(a+.0006, .632), (b-.0006, .632), (b-.0006, top[1])]+([(0, line(0))] if a < 0 < b else [])+[(a+.0006, top[0])]
            first = len(m.points)
            m.slab(shape, -.007, .007, ("c08b52", "b17a45", "b98048", "c79459")[(i*3+(out > 0)) % 4], .0025, closed=True)
            grained(m, first, "upright", .19*i)
    m.plane()
    first = len(m.points)
    wy, zf = .775, .165
    m.profile((0, wy, zf), [(.0006, .066, .5), (.0008, .04, .42), (.001, .001, .4)], "4a3428", 40, Z, ref=Y, caps=False)
    m.profile((0, wy, zf), [(-.002, .084, .7), (.006, .0845, .92), (.0115, .081, 1.05), (.013, .075, 1.08), (.0115, .068, 1), (.006, .0645, .85), (.0008, .064, .6)], "e8dfca", 52, Z, ref=Y, caps=False)
    for a in (0, pi/2):
        d = (cos(a)*.066, sin(a)*.066, 0)
        m.sweep([(add((0, wy, zf+.0065), mul(d, k)), .0036, 1) for k in (-1, -.5, 0, .5, 1)], "e8dfca", 8, Z)
    # A window box from half a hazelnut, with primroses.
    m.sweep([((-.06, wy-.095, zf+.012), .006, .75), ((-.045, wy-.0955, zf+.014), .0135, .95), ((0, wy-.096, zf+.015), .0165, 1.02), ((.045, wy-.0955, zf+.014), .0135, .95), ((.06, wy-.095, zf+.012), .006, .8)], "96633a", 14, Y)
    plainly(m, first)
    for i in range(7):
        x = -.045+.015*i
        first = len(m.points)
        blade(m, (x, wy-.087, zf+.016), (x+.018*sin(3*i), wy-.064+.004*(i % 2), zf+.03+.006*cos(2*i)), .009, GREEN[i % 3], curl=.3, veins=3, rows=6, columns=4)
        plainly(m, first)
    for i in range(5):
        x = -.04+.02*i
        petals(m, (x, wy-.066+.005*(i % 2), zf+.031), (.2*sin(3*i), .5, 1), .0125, 5, "efe0a0", "e0a540", .66, .15, i, notch=.2, rows=2, columns=2)
    # Bark shingles, over boards that close the roof from below.
    for s in (-1, 1):
        slope = unit((s*reach, eave-ridge, 0))
        long = sqrt(reach*reach+(ridge-eave)**2)+.02
        up = unit((s*(ridge-eave), reach, 0))
        for i in range(4):
            a = .004+long*i/4
            m.plane(add((0, ridge, .0), mul(slope, a+long/8), mul(up, -.002)), (0, 0, -s), mul(slope, -1))
            first = len(m.points)
            plk(m, 0, 0, .405, long/4-.001, -.012, 0, "9a6a3f", 0, None, .003)
            grained(m, first, "lengthwise", .23*i)
        first = len(m.points)
        front, rear = .212, -.21
        lo = add((0, ridge, 0), mul(slope, long+.004), mul(up, .001))
        hi = add((0, ridge, 0), mul(up, .001))
        ends = (rear, front) if s < 0 else (front, rear)
        m.tiles([(lo[0], lo[1], ends[0]), (lo[0], lo[1], ends[1])], [(hi[0], hi[1], ends[0]), (hi[0], hi[1], ends[1])], 8, 6, ("7a5a44", "8a6850", "6b4d3a", "94735a", "7f5f48"), .0065)
        m.mark("shingle", first)
    first = len(m.points)
    m.plane()
    twig(m, [(0, ridge+.009, .222), (.002, ridge+.012, .08), (-.002, ridge+.01, -.08), (0, ridge+.009, -.216)], .0165, .0155, "8a6a50", .3, steps=5, n=14, knots=.08)
    # The chimney is a cork, and moss has found the shady side.
    first = len(m.points)
    cx, cz = .21, -.07
    cy = ridge-(ridge-eave)*cx/reach
    m.profile((cx, cy, cz), [(-.03, .03, .8), (0, .0305, .9), (.05, .031, 1), (.085, .032, 1.02), (.092, .0305, 1.05), (.0925, .02, .9), (.085, .017, .5), (.08, .001, .4)], "b98a5c", 28, caps=False, deform=lambda p, a, i, c: (p, mul(c, 1-.3*max(0, wander(8*cos(a), 4*i, 8*sin(a)))**2)))
    m.profile((cx, cy, cz), [(.083, .034, .8), (.085, .0365, 1), (.092, .0365, 1.05), (.094, .034, 1)], "8a5a3a", 28, caps=False)
    clean(m, first)
    for i, (x, zz, q) in enumerate(((-.12, -.13, .05), (-.3, .1, .045), (.16, .12, .04), (.27, -.12, .05), (-.23, -.02, .035))):
        s = 1 if x > 0 else -1
        part = Relief()
        cushion_moss(part, O, (q, .018, q*.8), i, 44, .012, .008)
        put(m, part, (x, ridge-(ridge-eave)*abs(x)/reach+.014, zz), spin(Z, -s*atan2(ridge-eave, reach)))
    # Rope handles, because it is a crate after all.
    for s in (-1, 1):
        path = bend([(.4*s, .445, -.075), (.418*s, .44, -.07), (.432*s, .405, -.045), (.436*s, .392, .0), (.432*s, .405, .045), (.418*s, .44, .07), (.4*s, .445, .075)], 5)
        for strand in range(2):
            first = len(m.points)
            m.sweep([(add(p, (.0035*cos(i*1.1+strand*pi), .0035*sin(i*1.1+strand*pi), 0)), .0048, .94+.1*(i % 2)) for i, p in enumerate(path)], (ROPE, "d9b987")[strand], 7, X)
            plainly(m, first)
        for zz in (-.074, .074):
            first = len(m.points)
            ball(m, (.408*s, .444, zz), (.0075, .009, .009), ROPE, 10)
            plainly(m, first)
    save(m, "fairy_dollhouse")
    m = Relief()
    for x, y, zz in LAMPS:
        m.profile((x, y, zz), [(-.0155, .0004, 1), (-.0145, .0055, 1), (-.009, .0112, 1), (-.002, .0122, 1), (.004, .009, 1), (.009, .005, 1), (.0095, .0003, 1)], "ffe2a0", 16)
    m.profile((0, wy, zf), [(.003, .0655, 1), (.0034, .04, 1), (.0036, .001, 1)], "ffe2a0", 40, Z, ref=Y, caps=False)
    save(m, "fairy_dollhouse_pane")
    tiny_furniture()


LAMPS = ((-.21, .262, .0), (.13, .262, .02), (-.17, .555, .0), (.2, .555, .02))


def wall_piece(m, outline, back, front, color):
    """A flat piece of thin board that is seen from both sides."""
    if sum(a[0]*b[1]-b[0]*a[1] for a, b in zip(outline[-1:]+outline[:-1], outline)) < 0:
        outline = outline[::-1]
    from mathutils.geometry import tessellate_polygon
    from mathutils import Vector
    tris = tessellate_polygon([[Vector((x, y, 0)) for x, y in outline]])
    for depth, flip in ((front, False), (back, True)):
        ids = [m.point(m.pos(x, y, depth), tone(color, .96)) for x, y in outline]
        for t in tris:
            a, b, c = (outline[k] for k in t)
            ccw = (b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1]) > 0
            f = tuple(ids[k] for k in t)
            m.faces.append(f if ccw != flip else f[::-1])
    low = [m.point(m.pos(x, y, back), tone(color, .85)) for x, y in outline]
    high = [m.point(m.pos(x, y, front), tone(color, .95)) for x, y in outline]
    m.strip(low, high)


def matchbox(m, w, h, d, color, at=O, drawer=.0, label=None):
    """The sleeve of a matchbox with its drawer inside. Open ends face +Z and -Z."""
    x, y, z = at
    first = len(m.points)
    m.plane((x, y, z), X, Y)
    t = .0022
    for yy in (t/2, h-t/2):
        plk(m, 0, yy, w, t, -d/2, d/2, color, 0, None, .0007)
    for s in (-1, 1):
        plk(m, s*(w-t)/2, h/2, t, h, -d/2, d/2, color, 0, None, .0007)
        # The rough strip for striking.
        m.plane((x+s*w/2, y, z), (0, 0, -s), Y)
        plk(m, 0, h/2, d*.94, h*.62, -.0004, .0007, "6b4638", 0, None, .0003)
        m.plane((x, y, z), X, Y)
    plk(m, 0, h/2, w-2*t-.001, h-2*t-.001, -d/2+.001+drawer, d/2+.0012+drawer, "dcc79c", 0, None, .001)
    m.plane()
    plainly(m, first)


def tiny_furniture():
    # A bed: the drawer of a matchbox between two rows of matches, with a quilt of felt.
    m = Relief()
    m.plane()
    first = len(m.points)
    w, long = .092, .16
    for s in (-1, 1):
        plk(m, s*(w/2-.0015), .0325, .003, .029, -long/2, long/2, "dcc79c", 0, None, .001)
        m.plane((s*w/2, 0, 0), (0, 0, -s), Y)
        plk(m, 0, .0325, long*.96, .017, -.0002, .0009, "6b4638", 0, None, .0003)
        m.plane()
    flat(m, .021)
    plk(m, 0, 0, w, long, -.003, 0, "dcc79c", 0, None, .001)
    m.plane()
    for z in (-long/2, long/2):
        plk(m, 0, .0325, w, .029, z-.0015, z+.0015, "dcc79c", 0, None, .001)
    plainly(m, first)
    for k, z in enumerate((-long/2-.0035, long/2+.0035)):
        high = (.096, .062)[k]
        for i in range(5):
            x = -.042+.021*i
            tall = high-.0045*abs(i-2)**1.4
            first = len(m.points)
            plk(m, x, tall/2, .0056, tall, z-.0028, z+.0028, "d9b27c", 0, None, .0008)
            grained(m, first, "upright", .2*i)
            first = len(m.points)
            m.profile((x, tall-.004, z), [(0, .0032, .8), (.003, .0048, .95), (.0075, .0046, 1.05), (.0105, .0026, 1.1), (.0112, .0002, 1.1)], ("b8432f", "5f7f93", "b8432f", "5f7f93", "b8432f")[i], 11)
            plainly(m, first)
        first = len(m.points)
        plk(m, 0, high*.55, .092, .006, z-.0042*(-1)**k-.001, z-.0042*(-1)**k+.001, "c79a66", 0, None, .001)
        grained(m, first, "board", .3)
    first = len(m.points)

    def quilt(u, v):
        s = 2*v-1
        x = s*.0545
        z = -.034+.112*u
        y = .062-.026*smooth(.8, 1.02, abs(s))-.004*smooth(.8, 1, u)
        puff_ = abs(sin(4*pi*v))**.5*abs(sin(4*pi*u))**.5
        return min(.0505, abs(x))*(1 if x > 0 else -1)+.0015*sin(20*u)*(abs(s) > .8), y+.0045*puff_*(abs(s) < .85), z

    def patches(u, v):
        i, j = min(3, int(v*4)), min(3, int(u*4))
        seam = min(abs(sin(4*pi*v)), abs(sin(4*pi*u)))
        return mul(tone(("b9604a", "e2c78e", "7f94a5", "8a9c6c", "d8a99a")[(i*2+j*3) % 5]), .7+.34*smooth(0, .5, seam))
    sheet(m, 24, 32, quilt, patches, False, back=.003)
    # The mattress and a folded sheet show above the quilt.
    part = Relief()
    part.plane()
    flat(part, .05)
    board(part, 0, 0, .086, .152, -.03, .008, "efe6d2", 0, None, .007)
    put(m, part)
    m.sweep([((-.049, .056, -.036), .0042, .85), ((-.045, .0625, -.036), .0052, 1), ((0, .0645, -.0365), .0055, 1.04), ((.045, .0625, -.036), .0052, 1), ((.049, .056, -.036), .0042, .85)], "f3ecdc", 9, Z)
    m.profile((0, .0655, -.0585), [(-.034, .003, .85), (-.031, .0085, .95), (-.02, .0115, 1), (0, .0122, 1.02), (.02, .0115, 1), (.031, .0085, .95), (.034, .003, .85)], "f6f0e2", 18, X, ref=Y, deform=lambda p, a, i, c: ((p[0], .0655+(p[1]-.0655)*.62, -.0585+(p[2]+.0585)*1.25), c))
    plainly(m, first)
    save(m, "tiny_bed")

    # A cotton reel, still half full of thread.
    m = Relief()
    first = len(m.points)
    wood = [(0, .031, .66), (.002, .036, .85), (.007, .0375, 1), (.011, .036, 1.03), (.016, .024, .9)]
    m.profile(O, wood, "c4965f", 36, caps=False)
    m.profile(O, [(.053, .024, .8), (.058, .036, .9), (.062, .0385, 1), (.0675, .038, 1.05), (.07, .0355, 1.1), (.0702, .022, 1), (.0702, .0075, .95), (.069, .0065, .7), (.05, .006, .35), (.05, .0002, .3)], "c4965f", 40, caps=False)
    m.profile(O, [(.0004, .0315, .7), (.0002, .0002, .7)][::-1], "c4965f", 24, caps=False)
    grained(m, first, "upright", .3)
    first = len(m.points)
    turns = 11
    m.profile(O, [(.0125+.0445*i/(2*turns), .0262+.0026*sin(pi*i/(2*turns))+(.0011 if i % 2 else 0), .78+.3*(i % 2)) for i in range(2*turns+1)], "8a4f68", 30, caps=False, deform=lambda p, a, i, c: ((p[0], p[1]+.0007*sin(a+i), p[2]), c))
    m.sweep([(p, .0011, 1) for p in bend([(.0277, .03, .006), (.034, .022, .014), (.041, .008, .018), (.05, .0015, .013), (.053, .0014, .0), (.047, .0014, -.004)], 5)], "8a4f68", 5, Y)
    plainly(m, first)
    save(m, "tiny_table")

    # A slice of cork on bent wire, as is made from the stopper of a good bottle.
    m = Relief()
    first = len(m.points)

    def corky(p, a, i, c):
        pit = max(0, wander(7*cos(a)+3, 5*i, 7*sin(a)))**2
        return (p[0]*(1-.02*pit), p[1], p[2]*(1-.02*pit)), mul(c, 1-.35*pit)
    m.profile(O, [(.036, .001, .7), (.036, .022, .75), (.038, .0252, .9), (.044, .026, 1), (.05, .0252, 1.04), (.0525, .0225, 1.08), (.0528, .012, 1), (.0528, .0005, 1.02)], "bd9062", 32, caps=False, deform=corky)
    clean(m, first)
    first = len(m.points)
    wire = "8d7a5a"
    for s in (-1, 1):
        for z in (-1, 1):
            m.sweep([(p, .0018, 1) for p in bend([(.0265*s, .043, .012*z), (.0245*s, .03, .0165*z), (.024*s, .012, .02*z), (.0245*s, .0018, .0215*z), (.0262*s, .0022, .0255*z), (.0245*s, .0045, .0265*z)], 3)], wire, 7, X)
    hoop(m, [((.0268*cos(k*tau/32), .0435, .0268*sin(k*tau/32)), .0018, 1) for k in range(32)], wire, 7)
    m.sweep([(p, .0019, 1) for p in bend([(-.0215, .0435, -.0165), (-.026, .064, -.021), (-.0265, .084, -.0245), (-.018, .1005, -.026), (-.006, .0985, -.0262), (0, .0885, -.026), (.006, .0985, -.0262), (.018, .1005, -.026), (.0265, .084, -.0245), (.026, .064, -.021), (.0215, .0435, -.0165)], 5)], wire, 7, Z)
    for s in (-1, 1):
        m.sweep([(p, .0014, 1) for p in bend([(0, .0885, -.0258), (.0095*s, .0795, -.025), (.0125*s, .068, -.0235), (.006*s, .06, -.0225), (.0012*s, .066, -.0232), (.0055*s, .0715, -.0238)], 4)], wire, 6, Z)
    m.sweep([((-.0258, .0605, -.0205), .0014, 1), ((0, .0592, -.0225), .0014, 1), ((.0258, .0605, -.0205), .0014, 1)], wire, 6, Z)
    clean(m, first)
    first = len(m.points)
    m.profile((0, .053, 0), [(-.001, .0205, .8), (.001, .0225, .95), (.004, .0215, 1.03), (.0062, .014, 1.04), (.0054, .004, .92), (.005, .0003, .85)], "8aa07c", 26, caps=False)
    plainly(m, first)
    save(m, "tiny_chair")

    # Three matchboxes on top of each other, with pins for knobs.
    m = Relief()
    y = .008
    for i, (color, out) in enumerate((("5f7f93", .0), ("b9604a", .0075), ("5f7f93", .0))):
        matchbox(m, .086, .0295, .05, color, (.0008*(-1)**i, y, 0), out)
        first = len(m.points)
        m.plane((0, y, .0265+out), X, Y)
        plk(m, 0, .01475, .074, .0205, -.001, .0008, ("ecdcb4", "f0e4c8", "ecdcb4")[i], 0, None, .0006)
        for s in (-1, 1):
            m.profile((.0215*s, y+.01475, .0272+out), [(0, .0012, .8), (.0025, .0012, .9), (.003, .003, 1), (.005, .003, 1.1), (.0062, .0012, 1.15), (.0063, .0001, 1.15)], "b98f4a", 10, Z, ref=Y)
            sprig(m, .0335*s, .01475, .0008, pi/2, .006, .0022, "8aa07c", .0008)
        for k in range(5):
            a = k*tau/5+.3
            sprig(m, .0042*cos(a), .01475+.0042*sin(a), .0008, a, .004, .0027, ("7d6ab0", "b9604a", "7d6ab0")[i], .001)
        sprig(m, 0, .01475, .0015, 0, .0018, .0018, "eec76a", .0008)
        m.plane()
        plainly(m, first)
        y += .0298
    first = len(m.points)
    flat(m, y)
    plk(m, 0, 0, .094, .058, 0, .004, "b88a58", 0, None, .0014)
    grained(m, first, "board", .4)
    m.plane()
    for sx in (-1, 1):
        for sz in (-1, 1):
            first = len(m.points)
            m.profile((.036*sx, 0, .019*sz), [(0, .0026, .7), (.003, .0042, .95), (.006, .0045, 1), (.0085, .003, .9)], "8a5a3a", 11)
            plainly(m, first)
    # A sequin in a brass ring for a mirror.
    first = len(m.points)
    at = (0, y+.03, -.014)
    m.profile(at, [(0, .021, 1.0), (.0008, .0195, 1.05), (.0009, .0003, 1.08)], "a9bfc2", 28, Z, ref=Y, caps=False)
    m.profile(at, [(-.0012, .0003, .8), (-.0012, .021, .8)], "8a5a3a", 28, Z, ref=Y, caps=False)
    hoop(m, [(add(at, (.0215*cos(k*tau/34), .0215*sin(k*tau/34), 0)), .0021, 1) for k in range(34)], "b98f4a", 7, Z)
    m.sweep([(add(at, (0, -.022, 0)), .002, .9), (add(at, (0, -.0275, 0)), .003, 1)], "b98f4a", 8, X)
    clean(m, first)
    save(m, "tiny_dresser")

    # Half a walnut on four beads, full of warm water and foam.
    m = Relief()
    first = len(m.points)

    def shell(u, v, q=1.0):
        a, b = tau*v, u*pi/2
        point = 1+.13*cos(a)**12
        wrinkle = (1-abs(sin(4.5*a+.9*sin(5*b)+.5*sin(3*a+9*b))))**3
        k = (1.02-.075*wrinkle*(q > .99))*q
        return .062*cos(b)**.62*k*cos(a)*point, .06-.0465*sin(b)*k, .04*cos(b)**.62*k*sin(a)
    skin(m, 20, 84, shell, lambda u, v: tone("a5703f", 1.05-.32*(1-abs(sin(4.5*tau*v+.9*sin(5*u*pi/2)+.5*sin(3*tau*v+9*u*pi/2))))**3-.12*u), ("heart", (0, .06, 0)))
    inner = len(m.faces)
    skin(m, 7, 60, lambda u, v: shell(u*.75, v, .9), lambda u, v: tone("d9b27c", 1-.3*u), Y)
    skin(m, 1, 84, lambda u, v: add(shell(0, v, 1.0-.1*u), (0, .0008*(1-u), 0)), lambda u, v: tone("c4935a", 1.05), Y)
    skin(m, 5, 50, lambda u, v: (.0565*u*cos(tau*v)*(1+.13*cos(tau*v)**12)*.98, .052, .0358*u*sin(tau*v)), lambda u, v: tone("a9ccd0", .95+.08*u), Y)
    cushion_moss(m, (-.021, .0505, 0), (.031, .0135, .0255), 3, 72, colors=("c9d3d2", "f4f2ea"))
    cushion_moss(m, (.022, .0512, -.011), (.011, .005, .009), 5, 40, colors=("c9d3d2", "f4f2ea"))
    clean(m, first)
    first = len(m.points)
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.sweep([((.037*sx, .02, .019*sz), .005, .85), ((.043*sx, .011, .0235*sz), .0052, 1), ((.046*sx, .0045, .0255*sz), .0045, 1.02), ((.0475*sx, .0, .027*sz), .0048, .9)], "b98f4a", 10, Z)
    # A folded towel over the rim.
    def towel(u, v):
        t = 2*u-1
        edge = .0405
        z = edge+(.0065 if t > 0 else -.0045)*min(1, abs(t)*5)
        return .022+.0115*(2*v-1), .0635-.0002-(.026 if t > 0 else .012)*max(0, abs(t)-.12), z+.0012*sin(9*v+3*t)*abs(t)
    sheet(m, 18, 8, towel, lambda u, v: tone("c97a6a") if .84 < u < .9 or .76 < u < .8 else tone("f0e6d2", .95+.05*u), False, back=.0018)
    plainly(m, first)
    save(m, "tiny_bath")

    # A thimble turned over, with a straw for its flue and a bent pin to open the fire door.
    m = Relief()
    thimble(m, (0, .014, 0), .034, .064, "8f8b85", up=False)
    first = len(m.points)
    m.profile(O, [(.013, .0005, .5), (.0135, .0335, .6)], "4d4a48", 30, caps=False)
    for k in range(3):
        a = k*tau/3+pi/2
        m.sweep([((.024*cos(a), .017, .024*sin(a)), .0035, .9), ((.031*cos(a), .009, .031*sin(a)), .003, 1), ((.034*cos(a), .0, .034*sin(a)), .0042, .95)], "6b665f", 8, X)
    m.plane((0, .042, .0318), X, unit((0, 1, -.1)))
    door = [(-.0125, -.0125), (.0125, -.0125)]+[(.0125*cos(b), .003+.0125*sin(b)) for b in (k*pi/10 for k in range(11))]
    m.slab([(1.2*x, 1.2*y) for x, y in door], -.006, .0018, "77726b", .001, closed=True)
    m.slab(door, -.002, .0034, "5d5955", .001, closed=True)
    for i in range(3):
        plk(m, 0, -.0065+.0055*i, .015, .0026, .003, .0042, "f0a848", 0, None, .0006)
    m.sweep([(m.pos(.0095, .004, .0036), .0009, .9), (m.pos(.0115, .004, .0075), .0009, 1), (m.pos(.0115, -.002, .0088), .0014, 1.1)], "b98f4a", 6, Y)
    m.plane()
    m.profile((0, .078, 0), [(-.002, .024, .8), (.0008, .0275, .95), (.0032, .028, 1.03), (.0045, .026, 1.08), (.0046, .014, 1), (.0046, .0004, 1)], "77726b", 32, caps=False)
    for x in (-.0105,):
        m.profile((x, .0826, .007), [(0, .009, .8), (.0008, .0092, 1), (.0012, .0075, .9), (.0012, .0002, .8)], "5d5955", 20, caps=False)
    # A kettle no larger than a pea.
    m.profile((-.0105, .0835, .007), [(0, .007, .75), (.002, .0088, .95), (.006, .0084, 1.03), (.0098, .0045, 1.05), (.0106, .0015, .9), (.0128, .0018, 1.1), (.0135, .0002, 1.1)], "a8653f", 18)
    m.sweep([((-.0025, .0875, .009), .0016, .9), ((.0008, .091, .0098), .0012, 1), ((.0018, .0945, .0102), .0014, 1.05)], "a8653f", 7, X)
    m.sweep([((-.0105+.0072*cos(b), .0925+.0085*sin(b), .007), .0008, 1) for b in (k*pi/8 for k in range(9))], "5d5955", 6, Z)
    clean(m, first)
    first = len(m.points)
    m.sweep([(p, .0062, .96+.06*(i % 3 == 0)) for i, p in enumerate(bend([(.012, .08, -.01), (.0122, .11, -.0102), (.012, .15, -.0098), (.0121, .185, -.01)], 4))], "b99c60", 12, X)
    m.profile((.012, .0826, -.01), [(0, .0095, .8), (.002, .0092, 1), (.004, .007, 1)], "77726b", 14)
    m.profile((.012, .118, -.01), [(-.0015, .0066, .8), (-.001, .0073, 1), (.001, .0073, 1.05), (.0015, .0066, .9)], "77726b", 14)
    acorn_cap(m, (.0121, .187, -.01), unit((.12, 1, 0)), .0115, "7f5637")
    plainly(m, first)
    save(m, "tiny_stove")


# --- 13. Petal mobile ----------------------------------------------------------------------

MOBILE = -.15


def honesty(m, top, size, turn=0.0, glow=False, body=True, frame=True):
    """The silvery window of an honesty pod, with a thin rim, its seeds and the point at its tip."""
    out = (sin(turn), 0, cos(turn))
    side = (cos(turn), 0, -sin(turn))
    middle = add(top, (0, -size*1.14, 0))

    def spot(q, a, z=0.0):
        """Oval, narrower towards its foot and drawn out into a point at its tip."""
        low = max(0, -cos(a))
        return add(middle, mul(side, size*(.72-.05*cos(a))*q*sin(a)), (0, size*q*cos(a)*(1+.16*low**14), 0), mul(out, z+size*.045*(1-q*q)))
    if body:
        first = len(m.points)
        for s in (1, -1):
            skin(m, 5, 30, lambda u, v: add(spot(u, tau*v), mul(out, (s-1)*size*.05*(1-u*u)+s*.0004)), lambda u, v: tone("f0e8d2", .98+.04*sin(3*tau*v)*u), mul(out, s))
        plainly(m, first)
    if frame:
        first = len(m.points)
        hoop(m, [(spot(1, k*tau/34), size*.03, 1) for k in range(34)], "b09a6c", 6, out)
        m.sweep([(add(middle, (0, -size*1.12, 0)), size*.026, 1), (add(middle, (0, -size*1.36, 0)), size*.01, 1.05)], "b09a6c", 6, side)
        m.sweep([(top, size*.022, .9), (add(middle, (0, size*.99, 0)), size*.03, 1)], "b09a6c", 6, side)
        # Flat seeds, each on a thread of its own from the rim: three on one side and two on the other.
        for k, (x, y) in enumerate(((-.36, .5), (-.42, .02), (-.3, -.47), (.38, .27), (.36, -.24))):
            q, a = sqrt((x/.72)**2+y*y), atan2(x/.72, y)
            for s in (1, -1):
                p = add(spot(q, a), mul(out, size*(.004 if s > 0 else -.094*(1-q*q)-.004)))
                m.plane(p, mul(side, s), Y)
                rim = [(size*(.115+.018*cos(2*b+k))*cos(b), size*.095*sin(b)) for b in (j*tau/10 for j in range(10))]
                ids = [m.point(m.pos(u, v, 0), tone("a98860", .92)) for u, v in rim]
                tip = m.point(m.pos(0, 0, size*.03), tone("b99a70"))
                m.faces += [(ids[j-1], ids[j], tip) for j in range(10)]
                m.plane()
            m.sweep([(spot(q, a), size*.011, 1), (spot(.98, a-.16*(1 if x > 0 else -1)), size*.01, 1)], "b9a57c", 4, out)
        plainly(m, first)


def maple_key(m, top, size, turn, color):
    """Two winged seeds that hang together."""
    first = len(m.points)
    out = (sin(turn), 0, cos(turn))
    side = (cos(turn), 0, -sin(turn))
    joint = add(top, (0, -size*.2, 0))
    m.sweep([(top, size*.014, .9), (joint, size*.018, 1)], "8f7a45", 5, side)
    for s in (-1, 1):
        seed = add(joint, mul(side, size*.1*s), (0, -size*.03, 0))
        ball(m, seed, (size*.1, size*.085, size*.05), "8a6a3c", 11)
        way = unit(add(mul(side, s*.72), (0, -.7, 0)))
        across = unit(cross(way, out))

        def wing(u, v):
            t = v
            w = size*(.05+.3*sin(pi*min(1, .12+.8*u))**.8)
            return add(seed, mul(way, size*(.02+.93*u)), mul(across, s*w*(t-.22)), mul(out, size*(.05*sin(3*u)+.012*sin(26*t))))
        sheet(m, 12, 8, wing, lambda u, v: mul(mix(tone(color), tone("8a5a34"), .45*smooth(.35, .0, v)), .88+.16*u+.07*cos(24*v+5*u)), False, back=size*.018)
    plainly(m, first)


def poppy_petal(m, top, size, turn, color, heart="4a2a34"):
    """One broad, pleated petal, hanging from its narrow foot."""
    first = len(m.points)
    out = (sin(turn), 0, cos(turn))
    side = (cos(turn), 0, -sin(turn))

    def place(u, v):
        b = (v-.5)*2.15
        q = size*u*(1+.035*sin(9*b)+.02*sin(23*b))
        return add(top, mul(side, q*sin(b)*.95), (0, -q*cos(b)*.95-.0*size, 0), mul(out, size*(.16*sin(pi*.8*u)+.03*u*sin(11*b)-.12*sin(b)**2*u)))
    sheet(m, 10, 22, place, lambda u, v: mul(mix(tone(heart), tone(color), smooth(.16, .34, u)), .88+.14*u+.05*cos(44*(v-.5))), False, back=size*.014)
    plainly(m, first)


def larkspur(m, at, size, turn, color):
    """A whole flower with its spur, pressed nearly flat."""
    out = (sin(turn), 0, cos(turn))
    petals(m, at, out, size, 5, color, "efe6e0", .6, .12, pi/2, rows=4, columns=3, eye_r=.16, deep="cfc4e6")
    first = len(m.points)
    m.sweep([(add(at, mul(out, -size*.05)), size*.12, .9), (add(at, mul(out, -size*.3), (0, size*.35, 0)), size*.09, 1), (add(at, mul(out, -size*.34), (0, size*.8, 0)), size*.05, 1), (add(at, mul(out, -size*.22), (0, size*1.02, 0)), size*.02, 1.05)], color, 8, cross(Y, out))
    plainly(m, first)


def petal_mobile():
    m = Relief()
    # A screw hook in a turned wooden button.
    first = len(m.points)
    m.profile(O, [(0, .034, .75), (-.003, .036, .9), (-.009, .034, 1), (-.013, .026, 1.04), (-.016, .012, 1), (-.0165, .001, .95)][::-1], "a9743f", 30, caps=False)
    grained(m, first, "board", .4)
    first = len(m.points)
    m.sweep([(p, .0033, 1) for p in bend([(0, -.012, 0), (0, -.024, 0), (.009, -.031, 0), (.0125, -.043, 0), (.004, -.0535, 0), (-.0075, -.0505, 0), (-.0115, -.041, 0)], 5)], "9a7a48", 9, Z)
    clean(m, first)
    ring_y = -.128
    cord(m, [(.0025*sin(i), -.0495-(abs(ring_y)-.0495-.019)*i/12, .0) for i in range(13)], .0022, "e2d2ae")
    first = len(m.points)
    m.sweep([((.0055*cos(b), -.0475+.0055*sin(b), .0035*sin(2*b)), .0018, 1) for b in (k*tau/12 for k in range(13))], "e2d2ae", 6, Z)
    # A small wreath of willow, twisted from one rod, that the turning ring hangs below.
    for strand in range(3):
        hoop(m, [(((.021+.0032*cos(3*a+strand*tau/3))*cos(a), ring_y+(.021+.0032*cos(3*a+strand*tau/3))*sin(a), .0032*sin(3*a+strand*tau/3)), .0028, .95+.08*(i % 2)) for i, a in enumerate(k*tau/42 for k in range(42))], ("a8804f", "8f6a3e", "b8915c")[strand], 7, Z)
    plainly(m, first)
    bind(m, (0, ring_y+.0205, 0), X, .0065, 3.4, .0019, "e2d2ae")
    bind(m, (0, ring_y-.0205, 0), X, .0065, 3.4, .0019, "e2d2ae", tail=False)
    save(m, "petal_mobile")

    # The turning ring. Its pivot is the bottom of the small wreath.
    m = Relief()
    r, y = .315, -.135
    for strand in range(3):
        first = len(m.points)
        hoop(m, [(((r+.0065*cos(9*a+strand*tau/3)+.004*sin(3*a))*cos(a), y+.0065*sin(9*a+strand*tau/3)+.005*sin(2*a), (r+.0065*cos(9*a+strand*tau/3)+.004*sin(3*a))*sin(a)), .0056-.0008*strand, .95+.07*(i % 2)) for i, a in enumerate(k*tau/108 for k in range(108))], ("a8804f", "8f6a3e", "b8915c")[strand], 7)
        m.mark("log_bark", first)
    at = lambda a, d=0.0: ((r+.004*sin(3*a))*cos(a), y+.005*sin(2*a)+d, (r+.004*sin(3*a))*sin(a))
    for k in range(4):
        a = k*pi/2+.35
        cord(m, [add(mul(O, 1-t), mul(at(a, .008), t), (0, -.012*sin(pi*t), 0)) for t in (i/18 for i in range(19))], .0018, "e2d2ae")
        bind(m, at(a), (-sin(a), 0, cos(a)), .0115, 3.2, .0022, "e2d2ae", seed=k)
    first = len(m.points)
    m.profile(O, [(-.017, .0005, .9), (-.0165, .004, .9), (-.0135, .0072, 1), (-.0095, .0075, 1.05), (-.0055, .0045, 1), (-.002, .0025, .95), (0, .0022, 1)], "b9604a", 14)
    hoop(m, [((0, .0025+.0045*sin(b), .0045*cos(b)), .0016, 1) for b in (k*tau/12 for k in range(12))], "e2d2ae", 6, X)
    plainly(m, first)
    # Fourteen threads of different lengths, in no order that anyone would notice.
    kinds = ("poppy", "honesty", "larkspur", "key", "honesty", "poppy", "key", "larkspur", "honesty", "poppy", "key", "honesty", "larkspur", "poppy")
    drops = (.2, .32, .1, .26, .14, .36, .07, .24, .38, .12, .31, .19, .35, .27)
    for i, (kind, drop) in enumerate(zip(kinds, drops)):
        drop *= .87
        a = i*tau/14+.09*sin(5*i)
        p = at(a, -.004)
        turn = -a+pi/2+.9*sin(2.7*i)
        end = add(p, (0, -drop, 0))
        first = len(m.points)
        hoop(m, [(add(at(a), (.0105*cos(b)*cos(a), .0105*sin(b), .0105*cos(b)*sin(a))), .0014, 1) for b in (k*tau/14 for k in range(14))], "e2d2ae", 5, (-sin(a), 0, cos(a)))
        m.sweep([(p, .0011, 1), (add(p, (.002, -drop*.5, 0)), .0011, 1), (end, .0011, 1)], "e2d2ae", 5, X)
        plainly(m, first)
        k = i*.618 % 1
        if kind == "poppy":
            poppy_petal(m, end, .1+.016*k, turn, ("c83a38", "d65550", "b43034", "dd706c")[i % 4])
            stop = .05
        elif kind == "honesty":
            honesty(m, end, .047+.008*k, turn)
        elif kind == "larkspur":
            larkspur(m, add(end, (0, -.048, 0)), .046+.006*k, turn, ("5b63b0", "7a6cc0", "6b86c8")[i % 3])
        else:
            maple_key(m, end, .085+.014*k, turn, ("c79a58", "b8743f", "a9a050")[i % 3])
        # Every now and then a seed is threaded on.
        if i % 3 == 1:
            first = len(m.points)
            ball(m, add(p, (.0015, -drop*.45, 0)), (.0055, .007, .0055), ("8c4a3a", "d9a04a")[i % 2], 11)
            plainly(m, first)
    save(m, "petal_mobile_ring")


# --- 14. Seed lights -----------------------------------------------------------------------

def light_line(t):
    """The string along the wall, for a share of its length."""
    x = -.785+1.57*t
    return x, .325-.17*(1-(2*t-1)**2)+.006*sin(9*t), -.008+.004*sin(7*t)


PODS = [(.06+.11*i, ("cherry", "honesty")[i % 2]) for i in range(9)]


def seed_lights():
    m = Relief()
    glow = Relief()
    for strand in range(2):
        first = len(m.points)
        m.sweep([(add(light_line(i/150), (0, .0022*cos(i*.8+strand*pi), .0022*sin(i*.8+strand*pi))), .0024, .95+.08*(i % 2)) for i in range(151)], ("8f7f55", "a8955f")[strand], 6, Z)
        plainly(m, first)
    # Two thorns in the wall, each with the string wound around it.
    for s in (0, 1):
        x, y, z = light_line(s)
        first = len(m.points)
        m.sweep([((x, y+.001, -.0445), .0105, .7), ((x, y+.002, -.036), .0085, .95), ((x, y+.004, -.012), .006, 1), ((x, y+.0075, .008), .0042, 1.05), ((x, y+.012, .022), .0008, 1.1)], "8a6242", 11, X)
        plainly(m, first)
        bind(m, (x, y+.004, -.008), unit((0, .15, 1)), .0068, 4, .0024, "a8955f", seed=s)
        first = len(m.points)
        d = -1 if s == 0 else 1
        m.sweep([(p, .0021, 1) for p in bend([(x, y-.002, -.006), (x+.012*d, y-.03, -.004), (x+.004*d, y-.065, -.006), (x+.012*d, y-.09, -.004)], 5)], "a8955f", 6, Z)
        plainly(m, first)
    for i, (t, kind) in enumerate(PODS):
        p = light_line(t)
        q = light_line(t+.01)
        bind(m, p, unit(sub(q, p)), .0042, 3, .0018, "8f9a58", tail=False)
        if kind == "cherry":
            size = .088+.007*sin(2.7*i)
            top = add(p, (.003*sin(4*i), -.036-.006*sin(3*i), .002))
            lean = .1*sin(3.1*i)
            winter_cherry(glow, top, size, i, .4*i, lean, True, False)
            winter_cherry(m, top, size, i, .4*i, lean, False, True)
            first = len(m.points)
            m.sweep([(p, .0021, .9), (add(p, (.004, -.018, .003)), .0019, 1), (add(top, (0, .001, 0)), .0032, 1.05)], "7f8f4a", 7, X)
            # Where the five ribs meet, the calyx is still green.
            m.profile(top, [(-.006, .0135*size/.088, .9), (-.002, .0105, 1), (.002, .004, 1.05)], "8f8a48", 15, caps=False)
            plainly(m, first)
        else:
            size = .04+.003*sin(3*i)
            for k, (dx, dy, turn) in enumerate(((-.022, -.022, -.3), (.024, -.036, .35))):
                top = add(p, (dx, dy, .004-.01*k))
                honesty(glow, top, size*(1-.1*k), turn, body=True, frame=False)
                honesty(m, top, size*(1-.1*k), turn, body=False, frame=True)
                first = len(m.points)
                m.sweep([(p, .0018, .9), (add(mul(add(p, top), .5), (dx*.2, .004, .002)), .0016, 1), (top, .0014, 1)], "8f7a45", 6, Z)
                plainly(m, first)
    # Ivy-leaved toadflax has nothing to do with it, but a few leaves hide the knots.
    for i in range(15):
        t = .025+.0665*i
        p = light_line(t)
        b = -pi/2+1.25*(-1)**i
        first = len(m.points)
        blade(m, p, add(p, (.036*cos(b), .026*sin(b)+.028*(i % 3 == 0), .014)), .0105, ("7f9f58", "93ad62", "6d8f4c")[i % 3], up=Z, curl=.22, veins=3, rows=7, columns=4)
        plainly(m, first)
    save(m, "seed_lights")
    save(glow, "seed_lights_pane")


# --- 15. Book stairs -----------------------------------------------------------------------

def tome(m, x, y, w, h, d, z, color, lean=0.0, bands="d9a64c", ribs=(.2, .5, .8), seed=0):
    """A bound book, standing with its spine at z. Leaning turns it about its lower left corner."""
    m.plane((x, y, z), (cos(lean), sin(lean), 0), (-sin(lean), cos(lean), 0))
    first = len(m.points)
    t = .0055
    # One skin of cloth: a board, around the spine, and the other board.
    outline = [(0, -d), (0, -.03), (0, -.012), (.004, -.0095), (.0015, -.004), (w*.12, .002), (w*.3, .0058), (w*.5, .007), (w*.7, .0058), (w*.88, .002), (w-.0015, -.004), (w-.004, -.0095), (w, -.012), (w, -.03), (w, -d)]
    inside = [(t, -d), (t, -.03), (t, -.012), (t+.002, -.012), (t+.003, -.009), (w*.2, -.005), (w*.35, -.003), (w*.5, -.002), (w*.65, -.003), (w*.8, -.005), (w-t-.003, -.009), (w-t-.002, -.012), (w-t, -.012), (w-t, -.03), (w-t, -d)]
    levels = [(0, .8), (.004, .95), (.12, .98), (.3, 1), (.5, 1.01), (.7, 1.02), (.88, 1.03), (.996, 1.05), (1, .95)]
    fore, rear = [], []
    for v, s in levels:
        swell = [.0032*max(0, 1-abs(v-r)*60) for r in ribs]
        fore.append([m.point(m.pos(u, v*h, q), tone(color, s*(1+.03*wander(9*u+seed, 7*v, q*9)))) for u, q in outline])
        rear.append([m.point(m.pos(u, v*h, q), tone(color, .7)) for u, q in inside])
    for a, b in zip(fore, fore[1:]):
        for i in range(1, len(outline)):
            m.faces += [(a[i-1], a[i], b[i]), (b[i], b[i-1], a[i-1])]
    for a, b in zip(rear, rear[1:]):
        for i in range(1, len(outline)):
            m.faces += [(a[i-1], b[i], a[i]), (b[i], a[i-1], b[i-1])]
    for low, i in ((True, 0), (False, -1)):
        for k in range(1, len(outline)):
            f = [(fore[i][k-1], fore[i][k], rear[i][k]), (rear[i][k], rear[i][k-1], fore[i][k-1])]
            m.faces += [q[::-1] for q in f] if low else f
    for i in (0, -1):
        for a, b, c, e in zip(fore, fore[1:], rear, rear[1:]):
            f = [(a[i], b[i], e[i]), (e[i], c[i], a[i])]
            m.faces += f if i == 0 else [q[::-1] for q in f]
    # Pages, a little smaller than the boards and wavy at their edges.
    plk(m, w/2, h/2, w-2*t+.001, h-.014, -d+.007, -.006, "eadcb8", 0, None, .002)
    for k in range(4):
        u = t+(w-2*t)*(k+.7)/4.4
        board(m, u, h/2, .0008, h-.0155, -d+.0055, -.01, "cdb98c", 0, None, .0002)
    # Raised cords under the cloth of the spine, with gilt lines on both sides.
    for r_ in ribs:
        for dy, q, c, k in ((0, .0035, color, 1.1), (.007, .0011, bands, 1.05), (-.007, .0011, bands, 1.05)):
            m.sweep([(m.pos(u, r_*h+dy, z_-.0008), q, k) for u, z_ in outline[4:11]], c, 7, m.v)
    plainly(m, first)
    m.plane()


def book_stairs():
    m = Relief()
    front = .06
    lean = -.13
    x = -.293
    books = ((.073, .185, .16, "a4533f"), (.058, .225, .17, "c99a4a"), (.083, .205, .15, "5c7f7c"), (.062, .25, .175, "7a6488"))
    for i, (w, h, d, c) in enumerate(books):
        tome(m, x, w*sin(-lean)+.0006, w, h, d, front-.004*(i % 2), c, lean, "e2bd6a", ((.18, .82), (.15, .5, .85), (.2, .8), (.16, .4, .84))[i], i)
        x += w/cos(lean)+.0015
    # The last of the four rests against a book that stands up straight.
    x += books[-1][1]*sin(-lean)-.0095
    tome(m, x, 0, .08, .285, .165, front, "7d9472", 0, "e2bd6a", (.14, .86), 5)
    x += .0815
    wide = .168
    tome(m, x, 0, wide, .42, .185, front, "46647c", 0, "e2bd6a", (.09, .93), 6)
    middle = x+wide/2
    # Steps are sawn from matches and a broken ruler, and glued on one by one.
    sill = .212
    count = 10
    first_x, last_x = -.257, x+.012
    treads = []
    for i in range(count):
        t = i/(count-1)
        sx, sy = first_x+(last_x-first_x)*t, .024+(sill-.024)*(i/count)
        treads.append((sx, sy))
        first = len(m.points)
        flat(m, sy)
        board(m, sx, -(front+.0225), .058+.002*sin(3*i), .053+.003*sin(2*i), -.0085, 0, ("d3a468", "c4935a", "dcb27a", "b98850")[(i*3) % 4], 0, None, .0022)
        grained(m, first, "board", .13*i)
        m.plane()
        # A peg under each, and a blob of old glue.
        first = len(m.points)
        if not i:
            continue
        m.sweep([((sx, sy-.024, front+.004), .0036, .8), ((sx, sy-.0165, front+.018), .0034, 1), ((sx, sy-.008, front+.032), .0036, .95)], "8a5a3a", 8, X)
        ball(m, (sx, sy-.0245, front+.006), (.0065, .0048, .0032), "d8bd84", 9)
        plainly(m, first)
    first = len(m.points)
    flat(m, sill)
    board(m, middle+.004, -(front+.0275), wide-.012, .062, -.0095, 0, "c4935a", 0, None, .003)
    grained(m, first, "board", .7)
    m.plane()
    for s in (-1, 1):
        first = len(m.points)
        m.sweep([((middle+.04*s, sill-.047, front+.006), .0045, .8), ((middle+.04*s, sill-.028, front+.028), .0042, 1), ((middle+.04*s, sill-.008, front+.044), .0045, .95)], "8a5a3a", 9, X)
        plainly(m, first)
    # Matches with burnt heads hold a rail of thread.
    rail = []
    posts = [(sx, sy) for i, (sx, sy) in enumerate(treads) if i % 2 == 0]+[(x+.036, sill), (x+wide-.012, sill)]
    for i, (sx, sy) in enumerate(posts):
        z = front+.0435 if i < 5 else front+.0535
        first = len(m.points)
        board(m, sx, sy+.027, .0052, .06, z-.0026, z+.0026, "dcb27a", 0, None, .0008)
        grained(m, first, "upright", .2*i)
        first = len(m.points)
        m.profile((sx, sy+.054, z), [(0, .003, .8), (.003, .0046, 1), (.0075, .0044, 1), (.0102, .0024, 1.05), (.0108, .0002, 1.05)], ("b8432f", "4f3f3a")[i % 3 == 1], 11)
        plainly(m, first)
        rail.append((sx, sy+.047, z))
    path = []
    for a, b in zip(rail, rail[1:]):
        path += sagging(a, b, .006, 9)[:-1]
    path.append(rail[-1])
    cord(m, path, .0019, "b9604a")
    for i, p in enumerate(rail):
        bind(m, p, Y, .0036, 2.2, .0018, "b9604a", tail=False)
    # The front door is in the spine of the last book.
    z = front+.0066
    first = len(m.points)
    m.plane((middle, sill, z), X, Y)
    arch = [(-.0265, 0), (.0265, 0)]+[(.0265*cos(b), .061+.0265*sin(b)) for b in (k*pi/14 for k in range(15))]
    m.slab([(1.24*q, 1.0*y+.0055*(y > .05)) for q, y in arch], -.006, .0028, "e2cfa0", .0022, closed=True)
    m.slab([(1.02*q, y+.0005) for q, y in arch], -.002, .0036, "5a3826", .0008, closed=True)
    for i in range(4):
        x0, x1 = -.0258+.0129*i, -.0258+.0129*(i+1)
        tops = [(q, .061+sqrt(max(1e-6, .0258**2-q*q))) for q in (x0+(x1-x0)*k/4 for k in range(5))]
        m.slab([(x0+.0003, .001), (x1-.0003, .001)]+[(min(x1-.0003, max(x0+.0003, q)), y) for q, y in tops[::-1]], 0, .0058, ("a8483a", "b5533f", "9f4236", "ad4d3c")[i], .001, closed=True)
    for y in (.017, .058):
        board(m, -.0065, y, .036, .0052, .005, .0072, "b98f4a", 0, None, .001)
        for q in (-.02, .007):
            m.profile(m.pos(q, y, .0072), [(0, .0015, .8), (.0008, .0012, 1), (.001, .0001, 1)], "7a5a30", 7, Z, ref=Y)
    m.profile(m.pos(.018, .036, .0058), [(0, .0036, .8), (.001, .0034, 1), (.0015, .0015, .85), (.004, .0015, .95), (.0048, .0036, 1), (.007, .0036, 1.1), (.0083, .0002, 1.15)], "b98f4a", 14, Z, ref=Y)
    m.plane()
    # A felt mat, and a round window above with a tiny shade over it.
    flat(m, sill)
    board(m, middle, -(front+.024), .042, .021, 0, .0025, "7d9472", 0, None, .001)
    m.plane()
    wy = sill+.1355
    m.profile((middle, wy, z), [(.0006, .0185, .5), (.0007, .01, .42), (.0008, .0004, .4)], "4a3428", 26, Z, ref=Y, caps=False)
    m.profile((middle, wy, z), [(-.004, .0255, .7), (.0032, .0258, .92), (.007, .024, 1.05), (.0078, .0215, 1.08), (.007, .019, 1), (.0036, .0179, .85), (.0006, .0178, .6)], "e2cfa0", 34, Z, ref=Y, caps=False)
    for a in (0, pi/2):
        d = (cos(a)*.0185, sin(a)*.0185, 0)
        m.sweep([(add((middle, wy, z+.0045), mul(d, k)), .0014, 1) for k in (-1, 0, 1)], "e2cfa0", 6, Z)
    plainly(m, first)
    # A bookmark hangs out of the tall book, and a reader's lamp-post toadstool grows from an acorn cup on the green one.
    first = len(m.points)
    ribbon = [(x+.13, .4145, front-.09), (x+.134, .4155, front-.03), (x+.1355, .4215, front-.004), (x+.1355, .418, front+.0095), (x+.136, .4, front+.0125), (x+.1335, .378, front+.0105), (x+.1355, .355, front+.012)]
    line = bend(ribbon, 5)

    def tape(u, v):
        i = min(len(line)-1, u*(len(line)-1))
        a = min(len(line)-2, int(i))
        p = add(mul(line[a], 1-(i-a)), mul(line[a+1], i-a))
        return add(p, ((v-.5)*.011, .004*(1-abs(2*v-1))*(u > .97), 0))
    sheet(m, 30, 4, tape, lambda u, v: tone("c9524a", .92+.1*sin(9*u)*.5), False, back=.0009)
    plainly(m, first)
    gx = x-.041
    acorn_cap(m, (gx, .2985, front-.05), mul(Y, -1), .0195, "8b5f3c", stalk=False)
    crumbs(m, (gx, .2945, front-.05), .0165, .003, 3, rows=5, columns=18)
    for i in range(7):
        a = i*GOLDEN
        first = len(m.points)
        root = (gx+.004*cos(a), .296, front-.05+.004*sin(a))
        blade(m, root, add(root, (.026*cos(a), .017+.006*(i % 2), .026*sin(a))), .0085, GREEN[i % 3], curl=.3, veins=3, rows=7, columns=4)
        plainly(m, first)
    for i in range(4):
        a = i*tau/4+.4
        top = (gx+.0095*cos(a), .325+.006*(i % 2), front-.05+.0095*sin(a))
        first = len(m.points)
        m.sweep([((gx, .297, front-.05), .0011, .8), (top, .001, 1)], "93ad62", 5, X)
        plainly(m, first)
        petals(m, top, (cos(a)*.5, .8, sin(a)*.5+.5), .0105, 5, ("e8c65a", "f0d98a")[i % 2], "d98a30", .66, .15, a, notch=.2, rows=2, columns=2)
    save(m, "book_stairs")

    m = Relief()
    m.profile((middle, wy, z), [(.002, .0182, 1), (.0023, .01, 1), (.0024, .0004, 1)], "ffe2a0", 26, Z, ref=Y, caps=False)
    save(m, "book_stairs_pane")
    print("  first step x %.3f, sill y %.3f, door x %.3f" % (first_x, sill, middle))


# --- 16. What fairies leave behind ---------------------------------------------------------

def fairy_parcel():
    m = Relief()
    heart, half = (-.017, .0275, 0), (.042, .0275, .032)

    def round_box(c, e=.42):
        return abs(c)**e*(1 if c > 0 else -1)

    def pack_(u, v, grow=1.0):
        a, b = tau*v, pi*(u-.5)
        k = max(0, cos(b))**.42
        return add(heart, (half[0]*grow*k*round_box(cos(a)), half[1]*grow*round_box(sin(b)), half[2]*grow*k*round_box(sin(a))))
    leaf, rib = tone("a8c55a"), tone("b8487a")
    first = len(m.points)
    skin(m, 16, 48, pack_, lambda u, v: mul(leaf, .74+.2*u+.05*sin(3*tau*v)), ("heart", heart))

    def fold(way, a0, a1, wide, lift, shade):
        """A side of the leaf, wrapped over the top and down. "way" is the direction it goes to, and it ends in a point."""
        across = (way[2], 0, -way[0])
        long = half[0] if way[0] else half[2]

        def place(u, v):
            q = 2*v-1
            a = a0+(a1-a0)*u
            w = wide*min(1, 1.75*(1-u)**.75)*(1-.04*abs(sin(9*u)))
            ruffle = .0012*sin(13*u+2*q)*q*q
            return add(heart, mul(way, (long+lift+ruffle)*round_box(cos(a))), (0, (half[1]+lift+ruffle)*round_box(sin(a)), 0), mul(across, w*q))

        def color(u, v):
            q = abs(2*v-1)
            vein = smooth(.8, 1, cos(tau*(4.5*u-.9*q)))*(q > .1)
            return mul(mix(mix(leaf, tone("c9d98a"), .45*vein), rib, .85*smooth(.13, .04, q)+.55*smooth(.86, 1, q)), shade*(.9+.14*u))
        sheet_at = len(m.faces)
        sheet(m, 22, 10, place, color, False, back=.0012)
        # The upper side comes first. It has to look up where the leaf lies on top.
        f = m.faces[sheet_at]
        x, y, z = (m.points[k] for k in f)
        out = sub(mul(add(x, y, z), 1/3), heart)
        if sum(i*j for i, j in zip(cross(sub(y, x), sub(z, x)), out)) < 0:
            m.faces[sheet_at:] = [g[::-1] for g in m.faces[sheet_at:]]
    fold((-1, 0, 0), pi*.55, -.2, .0225, .0012, .9)
    fold((1, 0, 0), pi*.55, -.2, .0225, .0012, .9)
    fold((0, 0, 1), pi*.86, -.3, .034, .003, 1.05)
    clean(m, first)

    # Tied up with long blades of dry grass, once each way.
    straw = ("efd98c", "dcc06a")
    first = len(m.points)
    for k, (way, long) in enumerate(((X, half[0]), (Z, half[2]))):
        across = Z if k == 0 else X

        def band(u, v):
            a = tau*v
            return add(heart, mul(way, (long+.0052)*round_box(cos(a))), (0, max(-half[1]+.0002, (half[1]+.0052)*round_box(sin(a))), 0), mul(across, .0042*(2*u-1)))
        skin(m, 2, 44, band, lambda u, v: tone(straw[k], (.9, 1.06, .92)[round(u*2)]), ("heart", heart))
    top = add(heart, (0, half[1]+.006, 0))
    for i, (s, tall, long, z, c) in enumerate(((-1, .047, .036, .004, 0), (1, .049, .034, .002, 0), (-1, .026, .046, -.004, 1), (1, .027, .043, -.006, 1))):
        line = bend([top, add(top, (.4*long*s, tall*.62, z)), add(top, (.8*long*s, tall*.98, z*1.6)), add(top, (long*s, tall*.72, z*1.8)), add(top, (.72*long*s, tall*.26, z*1.5)), add(top, (0, .001, z*.5))], 4)

        def loop(u, v):
            at = min(len(line)-1, round(u*(len(line)-1)))
            # Turned a little, so that its broad side shows from the front as well.
            q = (2*v-1)*(.003+.0048*sin(pi*u))
            return add(line[at], (-s*.75*q, .15*q, .65*q))
        sheet(m, len(line)-1, 3, loop, lambda u, v: tone(straw[c], .84+.24*sin(pi*u)-.1*(abs(2*v-1) < .5)), False, back=.0011)
    for s, x, z in ((-1, .05, .038), (1, .034, .043)):
        line = bend([top, add(top, (.4*s*x, .011, .4*z)), add(top, (.8*s*x, .004, .8*z)), add(top, (s*x, -.014, z))], 5)

        def tail(u, v):
            q = (2*v-1)*.0046*min(1, .5+2*u, 2.6*(1-u)+.02)
            return add(line[min(len(line)-1, round(u*(len(line)-1)))], (q*z/.055, 0, -q*s*x/.055))
        # Its broad side has to look up.
        sheet(m, len(line)-1, 2, tail, lambda u, v: tone(straw[0], .86+.2*u-.1*(round(2*v) == 1)), False, back=.001)
    ball(m, add(top, (0, .002, .001)), (.0075, .0062, .0075), straw[1], 14)
    plainly(m, first)

    # A sweet violet under the bow: two petals up, three down, with one of its own leaves.
    at = add(top, (-.004, .007, .0135))
    face = unit((-.1, .55, 1))
    first = len(m.points)
    m.sweep([(add(top, (.002, .002, .002)), .0014, .9), (add(at, mul(face, -.003)), .0013, 1)], "7fa353", 5, X)
    blade(m, add(top, (.004, .003, .006)), add(top, (.027, .004, .02)), .0105, "5f8f45", curl=.2, veins=4, rows=8, columns=6, heart=.7)
    plainly(m, first)
    petals(m, at, face, .0165, 5, "8461c4", "f2b23c", .6, .16, pi/2+pi/5, rows=4, columns=3, eye_r=.17, deep="d9c8ee")

    # The note: thin birch bark, rolled up, with a red thread. It leans against the parcel.
    first = len(m.points)
    foot, head = (.053, .0095, .016), (.0345, .083, .002)
    axis = unit(sub(head, foot))
    side, over = aim(axis, Z)
    size = sqrt(sum(k*k for k in sub(head, foot)))

    def roll(u, v):
        a = 2.35*tau*v+.6
        r = .0055+.0048*v+.0016*smooth(.93, 1, v)
        return add(foot, mul(axis, size*u+.0025*(1-v)*(1 if u > .5 else -1)), mul(side, r*cos(a)), mul(over, r*sin(a)))

    def birch(u, v):
        mark = smooth(.62, .9, sin(41*u+3*sin(9*v)))*smooth(.2, .8, sin(37*v+11*round(6.5*u)))
        return mix(tone("efe6d6", .9+.1*v), tone("5d4a40"), .8*mark)
    here = len(m.faces)
    sheet(m, 14, 56, roll, birch, False, back=.0009)
    x, y, z = (m.points[k] for k in m.faces[here+55])
    if sum(i*j for i, j in zip(cross(sub(y, x), sub(z, x)), sub(x, foot))) < 0:
        m.faces[here:] = [g[::-1] for g in m.faces[here:]]
    plainly(m, first)
    first = len(m.points)
    middle = add(foot, mul(axis, size*.52))
    for k in range(2):
        hoop(m, [(add(middle, mul(axis, .0028*k), mul(side, .0118*cos(q*tau/22)), mul(over, .0118*sin(q*tau/22))), .0015, 1) for q in range(22)], "c23b45", 6, axis)
    plainly(m, first)
    save(m, "fairy_parcel")


def fairy_tracks():
    """Two bare feet, damp on the ground. They walk to -Z, like the mouse in players.py."""
    m = Relief()
    for s, z0 in ((-1, -.026), (1, .026)):
        # 0 is the heel and 1 the ball of the foot. The hollow of the arch is on the inner side.
        def sole(u, v):
            q = 2*v-1
            wide = (.0052+.0024*smooth(.35, .8, u))*max(0, sin(pi*(.0005+.999*u)))**.42
            hollow = .0034*exp(-((u-.42)/.17)**2)
            x = q*wide
            if q*s < 0:
                x *= 1-hollow/.0055
            return s*.0125+x+s*.0012*(u-.5), -.0006+.0034*max(0, 1-abs(q)**3)*max(0, sin(pi*(.01+.98*u)))**.4, z0+.0155-.0275*u
        skin(m, 12, 6, sole, lambda u, v: tone("43342a", 1-.12*abs(2*v-1)), Y, False)
        for k in range(5):
            # The big toe is on the inner side.
            x = s*(.0125+.0008-.0058+.0031*k+(-.0006 if not k else 0))
            z = z0-.0152+(.0, -.0006, .0003, .0017, .0036)[k]
            r = (.0024, .0017, .0016, .0015, .0013)[k]
            ball(m, (x, .0002, z), (r, .0024, r*1.25), "43342a", 6)
    clean(m)
    save(m, "fairy_tracks")


ALL = (fairy_ring, puddle_pond, twig_bridge, pebble_path, twig_fence, teacup_garden, leaf_swing, fairy_table, wishing_branch, wish_ribbon,
       skirting_door, jar_garden, fairy_dollhouse, petal_mobile, seed_lights, book_stairs, fairy_parcel, fairy_tracks)

if __name__ == "__main__":
    run(ALL)
