"""Build the fairy hamlet: a toadstool, an acorn, a teapot and a birch tower to live in, a door among roots,
a stump with stairs, and what gives light between them.

    python3 tools/models/fairy_homes.py [-- NAME ...]
Run finish.py with the same names afterwards.

Fairies are as tall as a gnome's thumb is long, so doors are about 0.2 high. Everything faces +Z. Every
front door is a model of its own, NAME_door, and hangs on its left edge: its origin is the lower end of the
hinge, on the outer face. What glows at dusk is NAME_pane, in the coordinates of the house.

Walls are functions of two shares, up and around, where 0 around is the front. Openings are cut into
them (Hole), and warts, moss and painted flowers lie on them (decal).
"""
import sys
from math import atan2, cos, exp, hypot, pi, sin, sqrt, tau
from pathlib import Path

import bpy  # noqa: F401  Has to come before mathutils outside Blender.
from mathutils import Vector, noise

sys.path.insert(0, str(Path(__file__).resolve().parent))
from cottage import Relief  # noqa: E402
from decorations import ball, grass, hoop  # noqa: E402
from decorations_more import put, rock, spin  # noqa: E402
from furniture import clean, grained, plainly, run, tone  # noqa: E402
from garden_kit import O, X, Y, Z, add, cross, mul, sub, unit  # noqa: E402
from gathering import sawn  # noqa: E402
from outings import bend, blade  # noqa: E402
from sculpted import GOLDEN, mix, smooth  # noqa: E402
from structures import save  # noqa: E402

BRASS, TWIG, TWINE, IVORY = "e1ad62", "8f6440", "dcc08a", "efe2c4"
GREENS = ("6f9345", "8fae50", "7da04a")
NIGHT = "33241f"


# --- Surfaces ------------------------------------------------------------------------------

def rough(x, y=0.0, z=0.0):
    return noise.noise(Vector((x, y, z)))


def curve(keys):
    """A smooth function through (x, y, ...) keys."""
    xs = [k[0] for k in keys]
    size = len(keys[0])-1

    def slope(i, c):
        a, b = max(0, i-1), min(len(keys)-1, i+1)
        return (keys[b][c]-keys[a][c])/(xs[b]-xs[a])

    def at(x):
        x = min(xs[-1], max(xs[0], x))
        i = max(0, min(len(xs)-2, sum(k <= x for k in xs)-1))
        h = xs[i+1]-xs[i]
        t = (x-xs[i])/h
        out = tuple((2*t**3-3*t*t+1)*keys[i][c]+(t**3-2*t*t+t)*h*slope(i, c)+(3*t*t-2*t**3)*keys[i+1][c]+(t**3-t*t)*h*slope(i+1, c) for c in range(1, size+1))
        return out[0] if size == 1 else out
    return at


def facing(f, u, v, e=.003):
    """Where a surface is, the way it faces, and how far it runs for each share up and around."""
    p = f(u, v)
    a, b = max(0, u-e), min(1, u+e)
    up = mul(sub(f(b, v), f(a, v)), 1/(b-a))
    side = mul(sub(f(u, v+e), f(u, v-e)), .5/e)
    n = cross(side, up)
    n = unit(n) if hypot(*n) > 1e-9 else Y
    return p, n, max(hypot(*up), 1e-3), max(hypot(*side), 1e-3)


def chance(*n):
    """A number from 0 to 1 that looks like luck, and is the same every time."""
    return sin(sum(k*q for k, q in zip(n, (127.1, 311.7, 74.7)))+.5)*43758.5453 % 1


class Hole:
    """An opening in a wall, on a plane with its middle at "at". "shape" goes around it against the clock."""
    def __init__(self, at, turn, shape, middle=(0, 0), tilt=0.0, deep=.15):
        self.at, self.shape, self.middle, self.deep = at, shape, middle, deep
        self.n = (sin(turn)*cos(tilt), sin(tilt), cos(turn)*cos(tilt))
        self.u = (cos(turn), 0, -sin(turn))
        self.v = cross(self.n, self.u)

    def pos(self, x, y, z=0.0):
        return add(self.at, mul(self.u, x), mul(self.v, y), mul(self.n, z))

    def reach(self, a):
        """How far the edge is from the middle at an angle."""
        c, s = cos(a), sin(a)
        for (x0, y0), (x1, y1) in zip(self.shape, self.shape[1:]+self.shape[:1]):
            x0, x1, y0, y1 = x0-self.middle[0], x1-self.middle[0], y0-self.middle[1], y1-self.middle[1]
            p, q = x0*s-y0*c, x1*s-y1*c
            if p*q <= 0 and p != q:
                t = p/(p-q)
                r = (x0+(x1-x0)*t)*c+(y0+(y1-y0)*t)*s
                if r > 0:
                    return r
        return 0

    def edge(self, p):
        """The point pushed out to the edge if it is inside, or None."""
        d = sub(p, self.at)
        x, y, z = (sum(a*b for a, b in zip(d, way)) for way in (self.u, self.v, self.n))
        if abs(z) > self.deep:
            return None
        x, y = x-self.middle[0], y-self.middle[1]
        r, far = self.reach(atan2(y, x)), hypot(x, y)
        if far >= r:
            return None
        k = r/max(far, 1e-6)
        return self.pos(self.middle[0]+x*k, self.middle[1]+y*k, z)

    def grown(self, by):
        """The outline moved outwards."""
        out = []
        for i, (x, y) in enumerate(self.shape):
            (a, b), (c, d) = self.shape[i-1], self.shape[(i+1) % len(self.shape)]
            q = hypot(c-a, d-b)
            out.append((x+(d-b)/q*by, y-(c-a)/q*by))
        return out


def even(points, n):
    """The same closed outline in n even steps."""
    loop = points+points[:1]
    away = [0]
    for (a, b), (c, d) in zip(loop, loop[1:]):
        away.append(away[-1]+hypot(c-a, d-b))
    out, i = [], 0
    for k in range(n):
        s = away[-1]*k/n
        while away[i+1] < s:
            i += 1
        t = (s-away[i])/max(away[i+1]-away[i], 1e-9)
        out.append(tuple(p+(q-p)*t for p, q in zip(loop[i], loop[i+1])))
    return out


def arched(w, h, crook=0.0, n=56, round_=1.0):
    """A doorway with a round head, standing on y=0. "crook" bends it to one side."""
    r = w/2
    top = h-r*round_
    pts = [(r*(k/6*2-1), 0) for k in range(7)]
    pts += [(r, top*k/6) for k in range(1, 6)]
    pts += [(r*cos(a), top+r*round_*sin(a)) for a in (pi*k/22 for k in range(23))]
    pts += [(-r, top*(1-k/6)) for k in range(1, 6)]
    return even([(x+crook*sin(pi*y/h)+.018*w*sin(31*y+3), y) for x, y in pts], n)


def circle(r, n=24, uneven=.03, seed=0.0):
    return [(r*(1+uneven*sin(2*a+seed)+uneven*.6*sin(3*a+2*seed))*cos(a), r*(1+uneven*sin(2*a+seed))*sin(a)) for a in (k*tau/n for k in range(n))]


def skin(m, rows, columns, f, color, holes=(), wraps=True, region=(0, 0)):
    """A wall from a function of two shares, with openings. "color" gets the point, its normal and both shares."""
    first = len(m.points)
    wide = columns if wraps else columns+1
    spots = [[f(i/rows, j/columns) for j in range(wide)] for i in range(rows+1)]
    moved = [[None]*wide for _ in spots]
    for hole in holes:
        for i, row in enumerate(spots):
            for j, p in enumerate(row):
                moved[i][j] = moved[i][j] or hole.edge(p)
    gone = [[bool(q) for q in row] for row in moved]
    for i in range(rows+1):
        for j in range(wide):
            u, v = i/rows, j/columns
            p, n, _, _ = facing(f, u, v)
            m.regions[m.point(moved[i][j] or p, color(p, n, u, v))] = region
    for i in range(rows):
        for j in range(columns):
            k = (j+1) % wide
            corners = ((i, j), (i, k), (i+1, k), (i+1, j))
            for t in ((0, 1, 2), (0, 2, 3)):
                if not all(gone[corners[q][0]][corners[q][1]] for q in t):
                    m.faces.append(tuple(first+corners[q][0]*wide+corners[q][1] for q in t))


def decal(m, f, u0, v0, reach, rise, color, n=16, rows=(1, .93, .72, .4), turn=0.0, lumps=0.0, region=(0, 0), sink=.003):
    """A raised patch that lies on a wall. "reach" is a radius, a (long, wide) pair along "turn", or a function of
    the angle, and 0 for the turn runs around the wall. "lumps" makes moss of it."""
    p0, n0, up, side = facing(f, u0, v0)
    c, s = cos(turn), sin(turn)
    first = len(m.points)

    def spot(k, b):
        if callable(reach):
            r = reach(b)
            x, y = r*cos(b), r*sin(b)
        else:
            long, wide = reach if isinstance(reach, tuple) else (reach, reach)
            x, y = long*cos(b), wide*sin(b)
        x, y = k*(x*c-y*s), k*(x*s+y*c)
        u, v = min(.9999, max(0, u0+y/up)), v0+x/side
        p, way, _, _ = facing(f, u, v)
        high = rise*(1-k**3)-sink*(k > .99)
        if lumps and k < .99:
            high += rise*lumps*rough(p[0]*52, p[1]*52, p[2]*52)*(1-k*k)
        return add(p, mul(way, high)), way
    last = None
    for k in rows:
        ring = []
        for i in range(n):
            p, way = spot(k, i*tau/n)
            q = color(p, k) if callable(color) else tone(color, .86+.2*(1-k**4))
            ring.append(m.point(p, q))
        if last:
            m.strip(last, ring)
        last = ring
    p, _ = spot(0, 0)
    tip = m.point(p, color(p, 0) if callable(color) else tone(color, 1.06))
    for i in range(n):
        m.faces.append((last[i-1], last[i], tip))
    for i in range(first, len(m.points)):
        m.regions[i] = region


def mossy(p, k=0.0):
    q = .5+1.1*rough(p[0]*34, p[1]*34, p[2]*34)
    return tone(mix(tone("5d7a34"), tone("a3b858"), min(1, max(0, q))), 1.06-.24*k**3)


def moss_on(m, f, u, v, r, seed=0.0, rise=None):
    """A cushion of moss on a wall or a roof."""
    decal(m, f, u, v, lambda b: r*(1+.24*sin(2*b+seed)+.11*sin(3*b+2.3*seed)+.035*sin(8*b+seed)), rise or .22*r, mossy, 22, (1, .94, .8, .6, .4, .18), lumps=.65, sink=.005)


def level(at, r=1.0):
    """The ground, or any level place, as a surface for decal and moss_on: the middle is (.5, 0)."""
    def f(u, v):
        return at[0]+v*r, at[1], at[2]-(u-.5)*r
    return f


def mound(m, r, high, color=mossy, seed=0.0, n=64, rows=12, squash=1.0, flat=.0):
    """Mossy ground that a thing sits in. Gives its surface."""
    def f(u, v):
        a = v*tau
        k = 1-u*.995
        q = r*k*(1+.07*sin(2*a+seed)+.05*sin(3*a+2*seed)+.03*sin(7*a))
        t = min(1, (1-k)/(1-flat)) if flat < 1 else 1
        y = high*(1-(1-t)**2.2)+.09*high*rough(q*sin(a)*22, seed, q*cos(a)*22)*min(1, t*5)-.012*(u == 0)
        return q*sin(a), y, q*cos(a)*squash
    skin(m, rows, n, f, lambda p, way, u, v: color(p, 1-min(1, u*3)))
    return f


def lawn(p, k=0.0):
    """The green of the lawn around it, a little deeper in the folds."""
    q = .72+.9*rough(p[0]*17, p[1]*17, p[2]*17)+.35*rough(p[0]*60, p[1]*60, p[2]*60)
    return tone(mix(tone("6b9440"), tone("86a94a"), min(1, max(0, q))), 1.12-.06*k)


def fringe(m, ground, count, high=.075, seed=0.0, clear=()):
    """Lawn grass that grows over the rim of a mound, so that nobody sees where it begins.
    "clear" holds (angle, half width) where something stands. It stays outside when the piece stands in a room."""
    first = len(m.points)
    for i in range(count):
        a = tau*(i+.75*chance(i, seed))/count
        if any(abs((a-b+pi) % tau-pi) < w for b, w in clear):
            continue
        # Three in four stand just outside, in the lawn, and hide the edge.
        if i % 4:
            off = .002+.026*chance(i, seed, 2)
            root_ = add(ground(0, a/tau), (off*sin(a), 0, off*cos(a)))
        else:
            root_ = add(ground(.03+.09*chance(i, seed, 1), a/tau), (0, -.006, 0))
        for j in range(4+int(3*chance(i, seed, 3))):
            b = a+(chance(i, j, seed+4)-.5)*3.6
            h = high*(.45+.75*chance(i, j, seed+5))
            lean = h*(.35+.75*chance(i, j, seed+6))
            wide = .0052+.0028*chance(i, j, seed+7)
            out, side = (sin(b), 0, cos(b)), (cos(b), 0, -sin(b))
            foot = add(root_, mul(side, .012*(chance(i, j, seed+8)-.5)), mul(out, .006))
            color = ("86a94a", "6b9440", "9abd52", "7da146")[int(4*chance(i, j, seed+9))]
            for back in (0, 1):
                ids = []
                for t, w, k in ((0, .8, .95), (.5, 1, 1.08), (1, .0, 1.22)):
                    q = add(foot, mul(out, lean*t*t), (0, h*(1.25*t-.25*t*t), 0))
                    for s in ((-1, 1) if w else (0,)):
                        ids.append(m.point(add(q, mul(side, s*w*wide)), tone(color, k)))
                        m.normals[ids[-1]] = unit(add(Y, mul(out, .25)))
                l0, r0, l1, r1, tip = ids
                for f in ((l0, r0, r1), (l0, r1, l1), (l1, r1, tip)):
                    m.faces.append(f[::-1] if back else f)
    m.mark("tuft", first)


# --- Openings ------------------------------------------------------------------------------

def niche(m, hole, back, front, inside=NIGHT, floor=None):
    """The dark space behind an opening. "floor" lays two boards and a step at the back of it."""
    n = len(hole.shape)
    first = len(m.points)
    last = None
    for t in (0, .4, 1):
        z = front+(back-front)*t
        ring = [m.point(hole.pos(x, y, z), tone(inside, 1.7-1.1*t)) for x, y in hole.shape]
        if last:
            m.strip(last, ring)
        last = ring
    mid = m.point(hole.pos(*hole.middle, back), tone(inside, .5))
    for i in range(n):
        m.faces.append((last[i-1], last[i], mid))
    plainly(m, first)
    if floor:
        w = max(x for x, _ in hole.shape)-min(x for x, _ in hole.shape)
        m.plane(hole.pos(0, 0, 0), hole.u, mul(hole.n, -1))
        for k in range(3):
            d = (front-back)/3
            first = len(m.points)
            m.block(0, -front+d*(k+.5), w*.97, d*.94, -.004, .006, floor, .004)
            grained(m, first, "board", .2+.3*k)
        first = len(m.points)
        m.block(.1*w, -back-.018, w*.7, .034, .004, .034, floor, .006)
        grained(m, first, "board", .7)
        m.plane()


def surround(m, hole, wide, back, front, color, inner=-.0016, seed=1.0, bumps=.12, grain=.2, region=(0, 0), skip=None, twist=0.0):
    """A frame around an opening, whittled from one bent piece. "skip" leaves out what lies below that height."""
    n = len(hole.shape)
    first = len(m.points)
    e = min(wide, front-back)*.3
    section = ((0, back), (0, front-e), (e, front), (wide*.5, front+e*.35), (wide-e, front), (wide, front-e), (wide*1.0, back))
    rings = []
    for off, z in section:
        ring = []
        for i, (x, y) in enumerate(hole.grown(1)):
            x0, y0 = hole.shape[i]
            q = rough(x0*24+seed, y0*24, seed)
            k = inner+off*(1+bumps*2*q*(off > 0))
            lift = z+(front-back)*bumps*q*(z > back)
            shade = .9+.14*(z >= front)+grain*rough(off*150+seed, i*.22, seed)+.06*(y > hole.middle[1])
            ring.append(m.point(hole.pos(x0+(x-x0)*k, y0+(y-y0)*k, lift), tone(color, shade)))
        rings.append(ring)
    for low, high in zip(rings, rings[1:]):
        for i in range(n):
            if skip is not None and hole.shape[i][1] < skip and hole.shape[i-1][1] < skip:
                continue
            a, b, c, d = low[i-1], low[i], high[i], high[i-1]
            m.faces.extend([(a, c, b), (a, d, c)])
    for i in range(first, len(m.points)):
        m.regions[i] = region


def footed(m, hole, wide, front, seed=1):
    """Two little stones that the posts of a door frame stand on."""
    w = max(x for x, y in hole.shape if y < .01)
    for s in (-1, 1):
        rock(m, hole.pos(s*(w+wide*.5), .008, front*.2), (wide*.85, .016, .028), 700+seed*3+s, triangles=90, square=.6, rough=.05, moss=0, tones=("cfc0a6", "e0d2b6", "a99a88"))


def pane(p, hole, z, bulge=.004):
    """Old glass, a little fuller in its middle."""
    last = None
    for k in (1, .55):
        ring = [p.point(hole.pos(hole.middle[0]+(x-hole.middle[0])*k*1.02, hole.middle[1]+(y-hole.middle[1])*k*1.02, z+bulge*(1-k*k)), tone("ffd288")) for x, y in hole.shape]
        if last:
            p.strip(last, ring)
        last = ring
    mid = p.point(hole.pos(*hole.middle, z+bulge), tone("ffd288"))
    for i in range(len(last)):
        p.faces.append((last[i-1], last[i], mid))


def blend(a, b, t):
    """Between two colors, written as they are."""
    return "".join("%02x" % round(255*c) for c in mix(tone(a), tone(b), t))


def bars(m, hole, z, color, r=.0042, cols=(0,), rows=(0,)):
    """Glazing bars from edge to edge, given as shares from the middle."""
    first = len(m.points)
    xs, ys = zip(*hole.shape)
    cx, cy = hole.middle
    for way, shares in ((0, cols), (1, rows)):
        for s in shares:
            half = (max(xs)-cx if way == 0 else max(ys)-cy)
            at = [(cx if way == 0 else cy)+s*half]*2
            ends = []
            for sign in (1, -1):
                # Walk out until the edge.
                k = 0
                while k < 200:
                    q = sign*k*.002
                    dx, dy = (at[0]-cx, q) if way == 0 else (q, at[0]-cy)
                    if hypot(dx, dy) >= hole.reach(atan2(dy, dx)):
                        break
                    k += 1
                ends.append(sign*k*.002)
            pts = [(at[0], cy+q) if way == 0 else (cx+q, at[0]) for q in (ends[0], sum(ends)/2+.004, ends[1])]
            m.sweep([(hole.pos(x, y, z+.001*(way == 0)), r*(1+.1*(i == 1)), .92+.08*i) for i, (x, y) in enumerate(pts)], color, 8, hole.n)
    plainly(m, first)


def window(m, p, hole, frame="a9764a", wide=.014, front=.012, back=-.03, sill=True, seed=1.0, cols=(0,), rows=(0,), bar=.0042, inside=NIGHT):
    niche(m, hole, -.035, 0, inside)
    surround(m, hole, wide, back, front, frame, seed=seed)
    pane(p, hole, -.012)
    bars(m, hole, -.003, blend(frame, IVORY, .25), bar, cols, rows)
    if sill:
        low = min(y for _, y in hole.shape)
        half = max(x for x, _ in hole.shape)
        tube(m, [hole.pos(-half-wide*1.4, low-wide*.7, front*.6), hole.pos(0, low-wide*.85, front*.6+.003), hole.pos(half+wide*1.4, low-wide*.6, front*.6)], wide*.62, TWIG, tip=wide*.5, seed=seed)


def lining(hole, x, high):
    """Where the edge crosses an upright line: its highest or lowest point."""
    ys = []
    for (x0, y0), (x1, y1) in zip(hole.shape, hole.shape[1:]+hole.shape[:1]):
        if (x0-x)*(x1-x) <= 0 and x0 != x1:
            ys.append(y0+(y1-y0)*(x-x0)/(x1-x0))
    return (max if high else min)(ys) if ys else None


def door(name, hole, colors, thick=.016, count=5, peep=True, metal=BRASS, knob=None, gap=.004, extra=None):
    """The plank door for an opening, hung on its left edge. Writes NAME_door and gives its pivot."""
    m = Relief()
    xs = [x for x, _ in hole.shape]
    left, right = min(xs)+gap, max(xs)-gap
    low, high = min(y for _, y in hole.shape), max(y for _, y in hole.shape)
    pivot = hole.pos(left, low)
    m.plane((-left, -low, 0))
    w = right-left
    for i in range(count):
        a, b = left+w*i/count+.0008, left+w*(i+1)/count-.0008
        cuts = [a+(b-a)*k/5 for k in range(6)]
        inside = [min(right-.001, max(left+.001, x)) for x in cuts]
        top = [(x, (lining(hole, x, True) or 0)-gap-.0015*(i % 2)) for x in inside]
        bottom = [(x, (lining(hole, x, False) or 0)+gap) for x in inside]
        first = len(m.points)
        m.slab(bottom+top[::-1], -thick, .0008*sin(5*i), colors[i % len(colors)], .0028, closed=True)
        grained(m, first, "upright", .21+.37*i)
    span = high-low
    first = len(m.points)
    # Straps that a smith cut from a tin lid, with a curl at their ends.
    for y in (low+span*.18, low+span*.56):
        long = w*.62
        m.slab([(left-.001, y-.0065), (left+long*.7, y-.005), (left+long*.86, y-.009), (left+long, y), (left+long*.86, y+.009), (left+long*.7, y+.005), (left-.001, y+.0065)], -.001, .0042, metal, .0015, closed=True)
        for x in (.1, .5, .8):
            ball(m, m.pos(left+long*x, y, .004), (.0032, .0032, .0022), "7a5a3c", 8)
        m.cord([m.pos(left, y-.012, 0), m.pos(left, y+.012, 0)], .0045, metal, 8)
    if peep:
        c = (left+w*.55, low+span*.775)
        ring = [(c[0]+.017*cos(a), c[1]+.017*sin(a)) for a in (k*tau/20 for k in range(20))]
        hoop(m, [(m.pos(x, y, .001), .0042, 1) for x, y in ring], "c08e5a", 8, Z)
        m.cap([m.point(m.pos(x, y, .0015), tone("fbe493", 1.1)) for x, y in ring])
        m.cord([m.pos(c[0]-.016, c[1], .003), m.pos(c[0]+.016, c[1], .003)], .0018, "c08e5a", 6, Z)
        m.cord([m.pos(c[0], c[1]-.016, .003), m.pos(c[0], c[1]+.016, .003)], .0018, "c08e5a", 6, Z)
    at = m.pos(right-w*.13, low+span*.41, 0)
    if knob:
        knob(m, at)
    else:
        m.profile(at, [(0, .008, .8), (.002, .008, 1), (.004, .0036, .9), (.009, .004, 1), (.012, .0085, 1.08), (.016, .0085, 1.12), (.019, .004, 1.15)], metal, 14, Z)
    m.cap([m.point(q, tone(NIGHT)) for q in (m.pos(right-w*.13-.002, low+span*.31, .0012), m.pos(right-w*.13+.002, low+span*.31, .0012), m.pos(right-w*.13+.002, low+span*.34, .0012), m.pos(right-w*.13-.002, low+span*.34, .0012))])
    if extra:
        extra(m, left, right, low, high)
    plainly(m, first)
    # The ledges at the back that hold the boards together.
    for y in (low+span*.18, low+span*.56):
        first = len(m.points)
        m.block((left+right)/2, y, w*.86, .02, -thick-.007, -thick+.001, colors[-1], .003, closed=True)
        grained(m, first, "board", y*5 % 1)
    m.plain()
    save(m, name+"_door")
    print("  pivot of", name+"_door", tuple(round(c, 3) for c in pivot))
    return pivot


# --- Small things --------------------------------------------------------------------------

def tube(m, points, r, color=TWIG, tip=None, n=9, seed=.4, bark=True, knots=.12):
    """A twig: a little crooked, thicker at its knots, with its bark along it."""
    if len(points) == 2:
        a, b = points
        off = mul(unit(cross(sub(b, a), (.31, .23, .77))), hypot(*sub(b, a))*.022*sin(9*seed))
        points = [a, add(mul(a, .6), mul(b, .4), off), b]
    path = bend(points, max(2, 9//len(points)))
    first = len(m.points)
    end = r if tip is None else tip
    last = len(path)-1
    ways = unit(sub(path[-1], path[0]))
    ref = X if abs(ways[0]) < .75 else Z
    rows = [(p, (r+(end-r)*i/last)*(1+knots*sin(2.4*i+7*seed)), .9+.12*sin(1.7*i+5*seed)) for i, p in enumerate(path)]
    m.sweep(rows, color, n, ref)
    if bark:
        grained(m, first, ("board", "upright", "lengthwise")[max(range(3), key=lambda k: abs(ways[k]))], seed)
    else:
        plainly(m, first)


def wound(m, center, axis, r, turns, thick, color=TWINE, wide=None):
    """Twine wound around a stick or a neck, as one long coil."""
    axis = unit(axis)
    side = unit(cross(axis, X if abs(axis[0]) < .8 else Y))
    over = cross(axis, side)
    wide = wide or turns*thick*1.7
    first = len(m.points)
    n = 9
    m.sweep([(add(center, mul(axis, wide*(i/(turns*n)-.5)), mul(side, r*cos(i*tau/n)), mul(over, r*sin(i*tau/n))), thick, .92+.14*(i % 2)) for i in range(turns*n+1)], color, 5, axis)
    plainly(m, first)


def toadstool(m, at, h, r, color, lean=(0, 0), warts=True, gills=True, seed=0.0, pale="efe2c4"):
    """A small mushroom with gills and warts that belong to its cap."""
    first = len(m.points)
    top = add(at, (lean[0], h, lean[1]))
    way = unit(add(Y, (lean[0]*1.5/h, 0, lean[1]*1.5/h)))
    m.sweep([(p, r*k, s) for p, k, s in zip(bend([add(at, (0, -.012, 0)), add(at, (lean[0]*.2, h*.4, lean[1]*.2)), top], 3), (.34, .3, .25, .22, .21, .22, .25), (.7, .85, .95, 1, 1, .95, .85))], pale, 12, X)
    side = unit(cross(way, Z))
    front = cross(side, way)

    def cap(u, v):
        a = v*tau
        k = cos(u*pi/2)**.75
        y = sin(u*pi/2)**.9*r*.62
        q = r*k*(1+.04*sin(3*a+seed)+.02*sin(5*a))
        return add(top, mul(way, y-.05*r), mul(side, q*sin(a)), mul(front, q*cos(a)))
    skin(m, 8, 26, cap, lambda p, n, u, v: tone(color, .92+.16*u))

    def under(u, v):
        a = v*tau
        q = r*(.2+.8*u)*(1+(.04*sin(3*a+seed)+.02*sin(5*a))*u)
        return add(top, mul(way, -.05*r+r*.16*(1-u)*(u > 0)), mul(side, q*sin(a)), mul(front, q*cos(a)))
    skin(m, 3, 52, under, lambda p, n, u, v: tone(pale, (.98 if round(v*52) % 2 else .74) if gills else .9))
    if warts:
        for i in range(9):
            decal(m, cap, .16+.7*((i*.618+seed) % 1), i*GOLDEN/tau*1.0+seed, r*(.09+.05*((i*.37) % 1)), r*.07, "f6ead0", 8, (1, .7))
    plainly(m, first)


def frond(m, root, tip, width, color="6c9450", up=Y, pairs=9):
    """A fern frond with its leaflets in pairs, longest below the middle."""
    along = sub(tip, root)
    long = hypot(*along)
    side = unit(cross(along, up))
    out = cross(side, unit(along))
    first = len(m.points)

    def on(t):
        return add(root, mul(along, t), mul(out, long*.22*sin(pi*t*.8)))
    m.sweep([(on(i/9), .0045*long/.2*(1-.8*i/9), .9) for i in range(10)], color, 6, out)
    for i in range(pairs*2):
        t = .14+.84*(i//2)/pairs
        s = (-1)**i
        w = width*sin(pi*min(1, t*.93+.12))**.8
        a = on(t)
        b = add(a, mul(side, s*w), mul(unit(along), w*.45), mul(out, -w*.12))
        blade(m, a, b, w*.22, color, up=out, curl=.1, fold=.2, veins=0, rows=4, columns=2)
    plainly(m, first)


def tufts(m, spots, height=.09, r=.0065, colors=GREENS, count=5):
    """Blades of grass at the scale of a fairy. They stay outside when the piece stands in a room."""
    first = len(m.points)
    for i, (x, z) in enumerate(spots):
        for j in range(count):
            a = i*1.9+j*tau/count
            h = height*(.62+.38*sin(3*a+i))
            q = h*(.35+.3*((j*.618+i*.3) % 1))
            blade(m, (x+.006*cos(a), -.008, z+.006*sin(a)), (x+q*cos(a), h, z+q*sin(a)), r, colors[(i+j) % 3], up=unit((cos(a)*.4, 1, sin(a)*.4)), curl=.18, veins=0, rows=5, columns=2)
    m.mark("tuft", first)


def five(m, f, u, v, r, color, eye="f2c45a", turn=0.0, rise=None):
    """A five-petalled flower painted or grown flat on a surface."""
    p, n, up, side = facing(f, u, v)
    rise = rise or r*.22
    for i in range(5):
        a = turn+i*tau/5
        decal(m, f, u+r*.56*sin(a)/up, v+r*.56*cos(a)/side, (r*.44, r*.36), rise, color, 7, (1, .65), a, sink=.002, region=(27, 0))
    decal(m, f, u, v, r*.27, rise*1.7, IVORY, 7, (1, .7), sink=.0, region=(27, 0))
    decal(m, f, u, v, r*.17, rise*2.3, eye, 6, (.8,), sink=0, region=(27, 0))


def posy(m, root, tip, r, color, eye="f2c45a", stem="6f9345", face=None):
    """A real five-petalled flower on a stalk: primrose, violet or forget-me-not."""
    first = len(m.points)
    m.cord(bend([root, add(mul(add(root, tip), .5), (.004, .006, 0)), tip], 3), r*.09, stem, 6)
    way = unit(face or (.2, 1, .5))
    side = unit(cross(way, X))
    over = cross(side, way)
    for i in range(5):
        a = i*tau/5
        out = add(mul(side, cos(a)), mul(over, sin(a)))
        blade(m, tip, add(tip, mul(out, r), mul(way, r*.18)), r*.42, color, up=way, curl=.12, fold=.1, veins=0, point=.2, rows=3 if r < .016 else 4, columns=2)
    m.profile(add(tip, mul(way, r*.05)), [(0, r*.2, 1), (r*.12, r*.17, 1.1), (r*.17, r*.03, 1.1)], eye, 10, way, ref=side)
    plainly(m, first)


def small_leaf(m, root, tip, w, color, up=Y, lobes=0, curl=.12):
    """A leaf with a midrib. With lobes it is an oak's."""
    first = len(m.points)
    if not lobes:
        blade(m, root, tip, w, color, up=up, curl=curl, veins=4, rows=6, columns=2)
        plainly(m, first)
        return
    along = sub(tip, root)
    long = hypot(*along)
    side = unit(cross(along, up))
    out = cross(side, unit(along))

    def f(t, v, under=0):
        s = 2*v-1
        k = max(0, t-.12)/.88
        wide = w*(.06+(k > 0)*(max(0, sin(pi*min(1, k**1.25*.97)))**.65)*(.72+.34*cos(tau*(lobes*k-.55-.03*(s > 0)))))
        rise = curl*long*sin(pi*t)+.16*abs(s)*wide+.025*long*sin(9*t+3*s)*abs(s)-under
        return add(root, mul(along, t-.03*abs(s)*sin(pi*t)), mul(side, wide*s), mul(out, rise))
    base = tone(color)

    def paint_leaf(p, n, t, v):
        s = abs(2*v-1)
        return mul(base, .92+.26*max(0, 1-s*7)+.12*max(0, cos(tau*(lobes*(t-.2*s))))**6*(s > .1)-.08*s)
    skin(m, 22, 6, f, paint_leaf, wraps=False)
    skin(m, 22, 6, lambda t, v: f(t, 1-v, .004), lambda p, n, t, v: mul(base, .8), wraps=False)


def stone_step(m, at, size, seed, moss=.15):
    rock(m, at, size, seed, triangles=190, square=.55, rough=.05, moss=moss, tones=("cfc0a6", "e0d2b6", "a99a88"))


# --- Homes ---------------------------------------------------------------------------------

def toadstool_house():
    m, p = Relief(), Relief()
    stalk = curve([(-.03, .315), (.03, .318), (.1, .305), (.2, .27), (.33, .228), (.46, .205), (.58, .205), (.66, .23)])

    def wall(u, v):
        a, y = v*tau, -.03+.69*u
        r = stalk(y)*(1+.02*sin(2*a+.5)+.018*sin(3*a+1)+.012*rough(sin(a)*4, y*2, cos(a)*4))
        # What is left of the volva: broken, scaly rings around the swollen foot.
        for k, ring in enumerate((.045, .095, .14)):
            d = y-ring-.012*sin(2*a+k*2)
            r += .013*max(0, min(1, .6+1.6*rough(sin(a)*3+k*5, cos(a)*3)))*(smooth(-.016, -.004, d)*smooth(.022, -.004, d))
        return r*sin(a)+.02*sin(3*y), y, r*cos(a)
    ivory, tan = tone("f1e4c8"), tone("c9ab7c")

    def flesh(q, n, u, v):
        a = v*tau
        fibre = rough(sin(a)*22, q[1]*2.5, cos(a)*22)
        c = mix(ivory, tan, min(1, max(0, .16+.5*fibre)+.5*smooth(.09, -.02, q[1])))
        return mix(c, tone("9aa860"), .5*smooth(.1, .0, q[1]+.05*rough(a*3)))
    front = Hole((0, .045, .292), 0, arched(.16, .225, .008), (0, .1))
    holes = [front]
    for turn, y, r in ((-.98, .3, .044), (1.02, .27, .046), (2.75, .3, .042), (-2.3, .2, .038)):
        q = wall((y+.03)/.69, turn/tau)
        holes.append(Hole(add(q, mul((sin(turn), 0, cos(turn)), .002)), turn, circle(r, seed=turn), tilt=.12))
    skin(m, 36, 88, wall, flesh, holes)
    niche(m, front, -.13, .022, floor="a87a4a")
    surround(m, front, .021, -.05, .02, "a06c42", seed=3, skip=.004)
    footed(m, front, .021, .02)
    # Its frame has a key stone of bark and two little stones at its foot.
    for i, h in enumerate(holes[1:]):
        window(m, p, h, "a9764a", seed=i+2.0)
    # The skirt hangs over the door and keeps the rain off.
    def skirt(u, v, under=0.0):
        a = v*tau
        y = .492-.075*u**1.5+.012*u*sin(5*a+1)+.007*u*sin(13*a)
        r = stalk(.49)-.005+.115*u**.8*(1+.08*sin(4*a))-under*.7
        return r*sin(a)+.02*sin(3*y), y-under, r*cos(a)
    skin(m, 6, 66, lambda u, v: skirt(1-u, v), lambda q, n, u, v: tone("f3e6c9", .9+.12*sin(33*v*tau)*.5+.06*u))
    skin(m, 6, 66, lambda u, v: skirt(u, v, .006), lambda q, n, u, v: tone("dcc79c", .93+.1*sin(33*v*tau)))
    skin(m, 1, 66, lambda u, v: skirt(1, v, .006*(1-u)), lambda q, n, u, v: tone("f6ead0", 1))

    # The cap, a little askew, with gills right up to the stalk.
    def edge(a):
        return .432*(1+.022*sin(3*a+.6)+.012*sin(7*a))

    def tip(x, y, z):
        return x+.02, y+.085*x-.05*z+.0, z-.005

    def cap(u, v):
        a = v*tau
        k = max(0, cos(u*pi/2))**.78
        y = .578+.345*sin(u*pi/2)**.92-.012*sin(3*a+.6)*(1-u)
        r = edge(a)*k
        return tip(r*sin(a), y, r*cos(a))
    red = tone("c9453a", 1.02)
    skin(m, 28, 80, cap, lambda q, n, u, v: mul(mix(red, tone("d9604c", 1.1), .6*smooth(.25, 0, u)+.22*rough(q[0]*7, q[1]*7, q[2]*7)), .95+.1*u))

    def gills(u, v):
        a = v*tau
        y = .578-.012*sin(3*a+.6)*u+.06*(1-u)**1.5-.02*sin(pi*min(1, u*1.02))*(round(v*160) % 2)
        r = .19+(edge(a)*.985-.19)*u
        return tip(r*sin(a), y, r*cos(a))
    skin(m, 6, 160, gills, lambda q, n, u, v: tone("f2e4c2", (1.02 if round(v*160) % 2 else .72)-.1*(1-u)))
    rim = [(tip(edge(a)*.992*sin(a), .576-.012*sin(3*a+.6), edge(a)*.992*cos(a)), .0085, 1) for a in (i*tau/80 for i in range(80))]
    hoop(m, rim, "d8604e", 8)
    for i in range(34):
        u = 1-sqrt((i+.7)/36)*.97
        a = i*GOLDEN+.35
        big = (.034+.022*((i*.618) % 1))*(1-.45*(1-u)**2)
        if abs((a-.33+pi) % tau-pi) < .5 and .2 < u < .8:
            continue
        decal(m, cap, u, a/tau, lambda b, i=i, big=big: big*(1+.16*sin(2*b+i)+.12*sin(3*b+2*i)+.07*sin(5*b+i)), .011, "eedfbd", 16, (1, .85, .5))
    moss_on(m, cap, .5, .62, .075, 1)
    moss_on(m, cap, .32, .7, .05, 2)

    # A dormer looks out through the cap.
    turn = .33
    out, across = (sin(turn), 0, cos(turn)), (cos(turn), 0, -sin(turn))
    base = add(tip(0, 0, 0), (0, .703, 0))
    w = .066

    def hood(u, v):
        # From one foot over the ridge to the other, and from the front back into the cap.
        s = 2*v-1
        a = s*pi*.5
        x = (w+.022)*sin(a)*(1+.1*(abs(s) > .8))
        y = .112*max(0, cos(a))**.8+.012*max(0, 1-abs(s)*3)-.012*u
        z = .43-.25*u
        return add(base, mul(across, x), (0, y+.005, 0), mul(out, z))
    dormer = Hole(add(base, mul(out, .413), (0, .0, 0)), turn, [(x, y-.012) for x, y in arched(.088, .1, 0, 36)], (0, .035), deep=.05)
    first = len(m.points)
    skin(m, 8, 24, lambda u, v: hood(u, v), lambda q, n, u, v: tone("b9593c", 1.0+.12*rough(q[0]*30, q[1]*30, q[2]*30)+.1*(u < .1)), wraps=False)
    skin(m, 2, 24, lambda u, v: add(hood((1-u)*.5, v), mul(sub(add(base, (0, .02, 0)), add(hood(0, v), mul(out, -.43))), .13)), lambda q, n, u, v: tone("8c5a38", .8), wraps=False)
    lip = [hood(0, k/24) for k in range(25)]
    m.sweep([(q, .0085, 1) for q in lip], "f1e2c0", 8, out)
    # Its front wall, a slab of the pale flesh.
    m.plane(add(base, mul(out, .395)), across, Y)
    m.slab([(-w-.012, -.075), (w+.012, -.075)]+[((w+.012)*cos(a), .012+.083*sin(a)) for a in (pi*k/14 for k in range(15))], -.05, .012, "ead9b4", .004)
    m.plane()
    plainly(m, first)
    surround(m, dormer, .012, -.012, .008, "a9764a", seed=8)
    niche(m, Hole(dormer.pos(0, 0, .0), turn, dormer.shape, dormer.middle), -.0055, .004)
    pane(p, dormer, .001, .002)
    bars(m, dormer, .006, "c79a68", .0035, (0,), (.1,))
    tube(m, [dormer.pos(-.066, -.021, .01), dormer.pos(.066, -.021, .01)], .0085, TWIG)

    # The chimney was thrown on a wheel by someone in a hurry.
    first = len(m.points)
    stack = bend([(-.13, .8, -.12), (-.145, .9, -.13), (-.14, .965, -.135), (-.165, 1.02, -.14), (-.162, 1.045, -.14)], 5)
    m.sweep([(q, .043-.008*i/len(stack)+.003*sin(i*1.3), .9+.1*(i % 2)*.6) for i, q in enumerate(stack)], "c67a55", 20, Z, caps=False)
    top = stack[-1]
    m.profile(top, [(-.012, .035, .8), (-.008, .05, .95), (.006, .053, 1.05), (.014, .048, 1.12), (.015, .034, .9), (-.02, .029, .5), (-.05, .026, .3), (-.0505, .002, .25)], "c67a55", 22, caps=False)
    m.profile((-.143, .905, -.13), [(-.014, .05, .8), (-.002, .06, 1), (.012, .052, 1.05), (.016, .04, .95)], "b0694a", 22, caps=False)
    for i in range(3):
        a = 1+i*2.2
        wound(m, add(stack[8+3*i], (0, 0, 0)), Y, .0415-.001*i, 1, .0025, "a85d40", wide=.004)
    plainly(m, first)

    # Bell pull: a boot lace with its tag, and a bluebell cast in brass.
    first = len(m.points)
    hook = (.125, .3, .268)
    m.cord(bend([(.125, .318, .2), (.127, .325, .262), (.127, .318, .29), (.127, .308, .295)], 4), .0045, "6b5a52", 8)
    m.profile((.127, .262, .295), [(0, .024, .95), (.003, .0245, 1.1), (.01, .0195, 1), (.026, .0165, 1), (.036, .011, 1.05), (.041, .003, 1.1)], "e8b765", 20, caps=False)
    m.profile((.127, .262, .295), [(.003, .02, .5), (.02, .002, .4)][::-1], "8a5f35", 16, caps=False)
    lace = bend([(.127, .275, .295), (.128, .24, .297), (.124, .19, .3), (.13, .14, .306), (.126, .1, .308)], 5)
    m.sweep([(q, .0036, 1 if i % 2 else .72) for i, q in enumerate(lace)], "c2503f", 7, X)
    m.cord([(.126, .102, .308), (.1255, .082, .309)], .0042, "d9c08a", 8)
    ball(m, (.127, .256, .295), (.006, .008, .006), "8a5f35", 10)
    plainly(m, first)

    stone_step(m, (0, .01, .355), (.105, .03, .052), 912)
    stone_step(m, (.03, -.006, .43), (.07, .022, .038), 913)
    # Small ones of its own kind, moss and violets at its foot.
    toadstool(m, (.31, 0, .16), .13, .06, "c9463a", (.02, .012), seed=.3)
    toadstool(m, (.36, 0, .09), .075, .036, "d0503f", (.015, .0), seed=.7)
    for x, z, r, s in ((-.27, .17, .085, 1), (-.31, .03, .07, 2), (.24, -.23, .1, 3), (-.12, -.31, .08, 4), (.31, .13, .06, 5)):
        moss_on(m, level((x, -.004, z)), .5, 0, r, s, .035)
    for i, (x, z) in enumerate(((-.24, .24), (-.29, .2), (-.225, .275))):
        for k in range(3):
            b = i+k*2.1
            small_leaf(m, (x, .0, z), (x+.045*cos(b), .035, z+.045*sin(b)), .02, GREENS[k])
        posy(m, (x, 0, z), (x+.01, .085-.012*i, z+.012), .019, ("8a74b8", "9a86c4", "7a66a8")[i], face=(-.2, .5, 1))
    tufts(m, ((.2, .31), (-.36, -.09), (.12, -.35), (-.2, -.3), (.36, -.06)), .1)
    m.plain()
    save(m, "toadstool_house")
    save(p, "toadstool_house_pane")
    door("toadstool_house", front, ("5f8f86", "548078", "69988d"))


def cookie(m, at, r, thick, seed=1.0, wobble=.03):
    """A slice of a branch, with its bark on and its rings on top."""
    def even_(a):
        return 1+wobble*sin(3*a+seed)+.6*wobble*sin(5*a-seed)
    first = len(m.points)

    def rim(p, a, i, c):
        k = even_(a)*(1+.02*sin(17*a))
        return (at[0]+(p[0]-at[0])*k, p[1], at[2]+(p[2]-at[2])*k), mul(c, 1+.12*sin(13*a+seed))
    m.profile(at, [(-thick, r*.1, .6), (-thick, r*.93, .7), (-thick*.8, r, .9), (-.004, r*1.0, 1), (0, r*.96, 1.05), (-.001, r*.86, 1)], "80573a", 40, deform=rim, caps=False)
    m.mark("log_bark", first)
    sawn(m, (at[0], at[1]-.0085, at[2]), r*1.06, seed*2, Y, "e0b070", even_)


def scales(m, f, shares, wide, long, colors, thick=.0165, square=0.0, ragged=0.0, seed=0.0):
    """Overlapping scales or shingles, in rings from the lowest share up. "square" gives them a straight foot."""
    for j, u in enumerate(shares):
        _, _, _, around = facing(f, u, 0)
        count = max(5, round(around/wide))
        for i in range(count):
            v = (i+.5*(j % 2)+.08*sin(i*4.7+j))/count
            _, n, up, side = facing(f, u, v)
            half = around/count*.56/side
            tall = long*(1-.35*u)/up
            k = .92+.13*sin(i*5.3+j*2.9+seed)
            color = colors[int(chance(i, j, seed)*len(colors))]
            slip = ragged*rough(i*1.7+seed, j*2.3)
            first = len(m.points)
            grid = []
            for t, w, lift in ((0, .28+.6*square, -.004), (-.03, .36+.56*square, .73*thick), (.16, .84+.14*square, thick), (.45, 1, .73*thick), (1.0, .8, -.003)):
                line = []
                for s in (-1, -.36, .36, 1):
                    q = f(min(.999, max(0, u+tall*(t+slip*(t < .3)+(.05*abs(s)*(1-square)+.05*ragged*rough(i+s*3, j+seed))*(t < .3)))), v+half*w*s)
                    line.append(m.point(add(q, mul(n, lift*(1+ragged*.5*s*sin(i*3.1+j))-.005*s*s)), tone(color, k*(1.16-.34*t if t >= 0 else .8))))
                grid.append(line)
            for low, high in zip(grid, grid[1:]):
                for b in range(3):
                    m.faces += [(low[b], low[b+1], high[b+1]), (low[b], high[b+1], high[b])]
            plainly(m, first)


def acorn_house():
    m, p = Relief(), Relief()
    nut = curve([(0, .07), (.05, .135), (.12, .197), (.22, .238), (.34, .256), (.46, .25), (.58, .222), (.62, .2)])

    def wall(u, v):
        a, y = v*tau, .62*u
        r = nut(y)*(1+.012*sin(2*a+.5)+.006*sin(5*a))
        return r*sin(a), y, r*cos(a)
    front = Hole((0, .3, .26), 0, arched(.145, .2, -.006), (0, .09))
    holes = [front]
    for turn, y, r in ((-.92, .36, .043), (.98, .35, .045), (2.9, .33, .045), (-.42, .15, .028), (-2.2, .26, .032)):
        q = wall(y/.62, turn/tau)
        holes.append(Hole(add(q, mul((sin(turn), 0, cos(turn)), .002)), turn, circle(r, seed=turn), tilt=-.25 if y < .2 else .0))

    def shell(q, n, u, v):
        a = v*tau
        streak = rough(sin(a)*30, q[1]*1.6, cos(a)*30)+.5*rough(sin(a)*11, q[1]*1.2, cos(a)*11)
        c = mix(tone("a86a30"), tone("d79a4e"), min(1, max(0, .5+.75*streak)))
        # Paler where the cap has kept the sun off, darker at the point.
        c = mix(c, tone("e6c07c"), .6*smooth(.44, .54, q[1]))
        return mul(c, .82+.2*smooth(.02, .22, q[1]))
    skin(m, 36, 90, wall, shell, holes)
    niche(m, front, -.12, .006, floor="b0824e")
    surround(m, front, .018, -.04, .016, "7d5233", seed=5, skip=.004)
    for i, h in enumerate(holes[1:]):
        window(m, p, h, "8a5c38", wide=.013 if i < 3 else .01, seed=i+4.0, bar=.004 if i < 3 else .003)

    # The cap is the roof. It begins underneath, against the nut.
    lid = curve([(0, .218, .565), (.08, .25, .532), (.16, .282, .532), (.25, .294, .56), (.42, .284, .635), (.62, .232, .715), (.82, .13, .775), (1, .0, .8)])

    def cap(u, v):
        a = v*tau
        r, y = lid(u)
        r *= 1+.012*sin(3*a+1)
        return r*sin(a), y+.02*r*sin(a)*3, r*cos(a)
    skin(m, 10, 40, cap, lambda q, n, u, v: tone("7a5534", .8))
    scales(m, cap, [.17+.8*(j/11)**.96 for j in range(11)], .066, .082, ("8e6640", "9b7148", "845c39"))
    # Its stalk is hollow, and makes a good chimney.
    stack = bend([(.0, .78, 0), (-.012, .84, -.004), (.006, .9, -.01), (.045, .955, -.012)], 5)
    first = len(m.points)
    m.sweep([(q, .036-.012*sin(pi*i/len(stack))*.8+.010*(i/len(stack))**3, .9+.08*(i % 2)) for i, q in enumerate(stack)], "8b6540", 18, Z, caps=False, deform=lambda q, a, i, c: (add(q, mul((cos(a), 0, sin(a)), .003*sin(5*a+i*.4))), mul(c, 1+.12*sin(5*a))))
    way = unit(sub(stack[-1], stack[-3]))
    m.profile(stack[-1], [(-.003, .034, .9), (.004, .036, 1.12), (.008, .031, 1.2), (.006, .021, .8), (-.02, .018, .35), (-.0205, .001, .3)], "a87c50", 18, way, caps=False)
    plainly(m, first)

    # A twig from the same oak: three leaves and an acorn that has not grown up yet.
    knot = stack[7]
    twig_ = [knot, add(knot, (.05, .03, .03)), add(knot, (.1, .035, .05)), add(knot, (.135, .02, .06))]
    tube(m, twig_, .0075, tip=.005, n=8)
    small_leaf(m, twig_[2], add(knot, (.24, -.03, .16)), .062, "7c9d48", lobes=4)
    small_leaf(m, twig_[3], add(knot, (.3, -.045, -.03)), .058, "8fae50", lobes=4)
    small_leaf(m, twig_[1], add(knot, (.02, .015, .2)), .055, "6f9345", up=unit((0, 1, .4)), lobes=4)

    # The balcony is one slice of a branch, on two props.
    floor, bz, br = .3, .292, .128
    cookie(m, (0, floor, bz), br, .024, 1.4)
    for s in (-1, 1):
        tube(m, [(.055*s, .165, .2), (.07*s, .225, .3), (.08*s, .282, .372)], .010, tip=.0085, n=9, seed=.3+s*.1)
    posts = []
    for i, a in enumerate((-1.75, -1.25, -.75, -.25, .2, .98, 1.6)):
        x, z = (br-.012)*sin(a), bz+(br-.012)*cos(a)
        h = .078+.008*sin(5*i)
        tube(m, [(x, floor-.004, z), (x*1.03, floor+h, z+.003)], .0066, ("a57c50", TWIG)[i % 2], tip=.0055, n=8, seed=i*.31)
        posts.append((x*1.03, floor+h-.008, z+.003))
    for run_ in (posts[:5], posts[5:]):
        for drop, r in ((0, .0062), (.036, .0042)):
            tube(m, [add(q, (0, -drop, 0)) for q in [add(run_[0], (-.008, .001, -.012))]+run_+[add(run_[-1], (.01, .002, -.004))]] if len(run_) > 2 else [add(run_[0], (-.006, -drop, .012)), add(run_[1], (.006, -drop, -.02))], r, "9a6f46", n=8, seed=r*90)
        for q in run_:
            wound(m, q, Y, .0085, 2, .0022)
    # The ladder stands in the gap.
    a = .6
    out, across = (sin(a), 0, cos(a)), (cos(a), 0, -sin(a))
    top = add((0, floor+.055, bz), mul(out, br+.008))
    foot = add((0, -.012, bz), mul(out, br+.085))
    for s in (-1, 1):
        tube(m, [add(foot, mul(across, .036*s)), add(mul(add(foot, top), .5), mul(across, .033*s), (0, 0, .003*s)), add(top, mul(across, .030*s))], .0085, tip=.0065, n=9, seed=.5+.2*s)
    for i in range(8):
        t = .09+.112*i
        q = add(mul(foot, 1-t), mul(top, t))
        tube(m, [add(q, mul(across, -.046), (0, .003*sin(3*i), 0)), add(q, mul(across, .046), (0, -.003*sin(3*i), 0))], .0058, ("b98a58", "a57c50")[i % 2], n=8, seed=i*.23)
        for s in (-1, 1):
            wound(m, add(q, mul(across, .034*s)), sub(top, foot), .0098, 2, .0021)

    # A besom by the door, and a pail made from an acorn's cup, let down on a string.
    first = len(m.points)
    bx = -.092
    tube(m, [(bx-.012, .345, .305), (bx+.002, .44, .276)], .0045, "b98a58", n=8)
    for i in range(16):
        a = i*GOLDEN
        k = .013*sqrt((i+.5)/16)
        m.sweep([((bx-.012, .35, .305), .0028, .9), ((bx-.013+k*cos(a), .33, .307+k*sin(a)), .003, 1), ((bx-.016+1.6*k*cos(a), .302, .311+1.4*k*sin(a)), .0018, 1.1)], ("c49a5c", "b0854a")[i % 2], 5, X)
    wound(m, (bx-.0125, .34, .3055), (.1, 1, 0), .0105, 3, .0022, "a8503c")
    pail = (-.115, .135, .375)
    m.profile(pail, [(-.022, .004, .7), (-.019, .015, .85), (-.006, .026, 1), (.008, .029, 1.05), (.012, .0275, 1.15), (.009, .023, .7), (-.006, .018, .5), (-.008, .001, .5)], "9b7148", 22, caps=False,
              deform=lambda q, a, i, c: (q, mul(c, .9+.2*abs(sin(6*a+(i % 2)*pi/2)))))
    for s in (-1, 1):
        m.cord(bend([add(pail, (.026*s, .008, 0)), add(pail, (.02*s, .035, 0)), add(pail, (0, .048, 0))], 3), .0024, TWINE, 6, Z)
    m.cord(bend([add(pail, (0, .046, 0)), (-.116, .24, .374), (-.114, .325, .366), posts[1]], 4), .0026, TWINE, 6)
    wound(m, add(posts[1], (0, -.034, 0)), Y, .009, 3, .0026)
    plainly(m, first)

    # It has sunk into a cushion of moss, with a few stones to keep it straight.
    ground = mound(m, .3, .085, lawn, seed=2.0)
    fringe(m, ground, 60, seed=1.0)
    for i, (a, r, k) in enumerate(((.95, .235, 1), (2.5, .235, .85), (3.9, .24, 1.05), (5.5, .225, .8))):
        rock(m, (r*sin(a), .055, r*cos(a)), (.055*k, .04*k, .042*k), 930+i, spin(Y, a), triangles=130, moss=.3, rough=.06, tones=("b9ab95", "d3c6ad", "958a80"))
    for i, (a, r, long, turn) in enumerate(((1.9, .2, .17, 1.2), (4.6, .22, .18, 4.2), (3.2, .22, .16, 2.6))):
        root = (r*sin(a), .085, r*cos(a))
        small_leaf(m, root, add(root, (long*sin(turn), -.07, long*cos(turn))), .05, ("b9743a", "a8622f", "c98a45")[i], lobes=4, curl=.2)
    for i, (x, z) in enumerate(((-.2, .19), (-.235, .14), (-.17, .235))):
        for k in range(4):
            b = i+k*1.6
            small_leaf(m, (x, .04, z), (x+.05*cos(b), .06, z+.05*sin(b)), .018, GREENS[k % 3], curl=.25)
        posy(m, (x, .04, z), (x-.004, .105+.01*i, z+.012), .02, ("f4dc8c", "f6e4a2", "f1d47c")[i], "e8a63c", face=(-.35, .7, .8))
    m.plain()
    save(m, "acorn_house")
    save(p, "acorn_house_pane")
    door("acorn_house", front, ("b9583f", "a94e38", "c4644a"))


def teapot_house():
    m, p = Relief(), Relief()
    lean, middle = .13, (-.02, .3, 0)
    turn = spin(Z, lean)

    def world(q):
        return add(middle, turn(q))
    side = curve([(-.285, .205), (-.27, .212), (-.255, .2), (-.225, .238), (-.12, .308), (0, .332), (.1, .312), (.17, .262), (.215, .2), (.235, .178), (.262, .176), (.268, .168)])
    cream = tone("f1e6cc")

    def wall(u, v):
        a, y = v*tau, -.285+.553*u
        r = side(y)*(1+.008*sin(3*a+1))
        return world((r*sin(a), y, r*cos(a)))

    def share(y):
        return (y+.285)/.553

    def glaze(q, n, u, v):
        c = mix(cream, tone("d9d8c6"), .35*smooth(.35, 0, u)+.25*rough(q[0]*5, q[1]*5, q[2]*5))
        # Tea has crept into the glaze below, and the foot was never glazed.
        return mix(c, tone("c99a6c"), .8*smooth(.055, .03, u))
    front = Hole((-.045, .125, .322), 0, arched(.155, .215, .006), (0, .1))
    holes = [front]
    for a, y, r in ((-.88, .05, .05), (.82, .06, .05), (2.75, .03, .052), (-2.58, .06, .04)):
        q, n, _, _ = facing(wall, share(y), a/tau)
        way = atan2(n[0], n[2])
        holes.append(Hole(add(q, mul(n, .001)), way, circle(r, seed=a), tilt=asin_(n[1])))
    first = len(m.points)
    skin(m, 34, 84, wall, glaze, holes, region=(27, 0))
    base = [m.point(world((.205*sin(a), -.285, .205*cos(a))), tone("b98a60", .7)) for a in (k*tau/40 for k in range(40))]
    m.cap(base[::-1])
    niche(m, front, -.14, .008, floor="b0824e")
    surround(m, front, .02, -.06, .017, "a06c42", seed=4, skip=.004)
    for i, h in enumerate(holes[1:]):
        window(m, p, h, "a9764a", seed=i+7.0)

    def band(y, wide, color, rise=.0022):
        def ring(u, v):
            q, n, _, _ = facing(wall, share(y+wide*(u-.5)*(1+.18*sin(9*v*tau))), v)
            return add(q, mul(n, rise*(1-abs(2*u-1)**2)-.0006))
        skin(m, 4, 96, ring, lambda q, n, u, v: tone(color, .95+.1*rough(v*40)), region=(27, 0))
    band(.205, .014, "6f93b8")
    band(-.235, .012, "6f93b8")

    # Forget-me-nots, as somebody painted them once: raised strokes on the glaze.
    def spray(a, y, flip, size=1.0, long=5):
        first = len(m.points)
        path = []
        for k in range(long+3):
            t = k/(long+2)
            path.append((a+flip*size*(.05+.30*t+.05*sin(4*t)), y+size*(-.075+.2*t-.06*t*t)))
        pts = [facing(wall, share(y_), a_/tau)[:2] for a_, y_ in path]
        m.sweep([(add(q, mul(n, .0008)), .0032*(1-.5*i/len(pts)), 1) for i, (q, n) in enumerate(pts)], "7f9a62", 6, Y)
        for k in range(1, long+2):
            s = (-1)**k
            a_, y_ = path[k]
            decal(m, wall, share(y_+.02*s*size), (a_+flip*.02)/tau, (.021*size, .0085*size), .0035, ("7f9a62", "98ae72")[k % 2], 12, (1, .7), (.5 if flip > 0 else pi-.5)+.9*s*flip, sink=.001, region=(27, 0))
        for k, (da, dy) in enumerate(((.0, 0), (.075, .028), (.09, -.028), (-.055, .04), (.02, .062), (-.06, -.032))[:long]):
            a_, y_ = path[-2]
            five(m, wall, share(y_+dy*size), (a_+flip*da*size)/tau, .021*size*(1-.05*k), ("7a9fd0", "92b2da", "6f8fc4", "c69ab8")[k % 4], turn=k, rise=.004)
    # What the pot was called hangs in clusters over the whole belly.
    for a, y, flip, size, n_ in ((-.33, .1, -1, .8, 4), (.2, -.06, 1, .75, 5), (1.45, -.03, 1, 1.05, 6), (-1.65, -.02, -1, 1.05, 6), (2.35, -.12, -1, .8, 5), (3.02, .03, 1, .9, 6), (-2.7, -.13, -1, .7, 4)):
        spray(a, y, flip, size, n_)

    # The crack was mended with staples, the way it used to be done.
    first = len(m.points)
    crack = [(.62, .235), (.7, .2), (.64, .165), (.72, .13), (.66, .095)]
    crack = [(1.12+(a-.62)*.7, y) for a, y in crack]+[(1.19, .05), (1.16, .005), (1.2, -.05), (1.18, -.09)]
    pts = [facing(wall, share(y), a/tau)[:2] for a, y in crack]
    m.sweep([(add(q, mul(n, .0002)), .0024*(1-.6*i/len(pts)), 1) for i, (q, n) in enumerate(pts)], "7d5a48", 6, Y)
    for i in range(1, len(crack)-1):
        a, y = crack[i]
        q, n, _, _ = facing(wall, share(y), a/tau)
        d = unit(sub(pts[i+1][0], pts[i-1][0]))
        w = mul(unit(cross(n, d)), .021)
        m.cord([add(q, w, mul(n, -.004)), add(q, w, mul(n, .005)), add(q, mul(w, .5), mul(n, .0065)), add(q, mul(w, -.5), mul(n, .0065)), add(q, mul(w, -1), mul(n, .005)), add(q, mul(w, -1), mul(n, -.004))], .0036, BRASS, 7, d)
    plainly(m, first)

    # Spout, with a chip out of its lip, and handle.
    first = len(m.points)
    way = bend([world(q) for q in ((.25, -.1, 0), (.345, -.075, 0), (.415, .01, 0), (.44, .11, 0), (.485, .195, 0))], 5)
    size = curve([(0, .1), (.25, .082), (.5, .056), (.8, .041), (1, .043)])
    last = len(way)-1
    rings = []
    for i, q in enumerate(way):
        t = i/last
        along = unit(sub(way[min(last, i+1)], way[max(0, i-1)]))
        over = unit(cross(along, Z))
        ring_ = []
        for k in range(28):
            a = k*tau/28
            d = add(mul(over, -cos(a)), mul(Z, sin(a)))
            chip = smooth(.5, .15, abs((a-2.3+pi) % tau-pi)) if i == last else 0
            q_ = add(q, mul(d, size(t)*(1+.05*(t == 1))), mul(along, -.02*chip))
            ring_.append((q_, mix(mul(cream, .9+.12*t), tone("d3a47a"), chip)))
        rings.append(ring_)
    # The lip turns inwards, and it is dark down there.
    for inward, back, shade in ((.8, .004, 1.02), (.66, -.012, .7), (.6, -.05, .32), (.05, -.052, .25)):
        rings.append([(add(way[-1], mul(sub(q_, way[-1]), inward), mul(along, back)), mul(c, shade)) for q_, c in rings[last]])
    ids = [[m.point(*x) for x in ring_] for ring_ in rings]
    for a, b in zip(ids, ids[1:]):
        m.strip(a, b)
    hoop_at = way[-3]
    grip = bend([world(q) for q in ((-.25, .155, 0), (-.34, .215, 0), (-.44, .19, 0), (-.475, .08, 0), (-.435, -.05, 0), (-.36, -.12, 0), (-.275, -.13, 0))], 6)
    m.sweep([(q, .03+.012*(abs(i/(len(grip)-1)-.5)*2)**3, .94+.08*sin(pi*i/len(grip))) for i, q in enumerate(grip)], "f1e6cc", 18, Z)
    clean(m, first)
    for i in range(first, len(m.points)):
        m.regions[i] = (27, 0)

    # Inside the neck is a pane under crossed twigs. The lid is propped open over it.
    first = len(m.points)
    for low, high, shade, back in ((.262, .2, .8, 0), (.2, .19, .4, 0)):
        a_, b_ = ([m.point(world((r*sin(k*tau/48), y, r*cos(k*tau/48))), tone("e6d6b4", s)) for k in range(48)] for y, r, s in ((low, .164, 1), (high, .16, shade)))
        m.strip(a_, b_)
    m.cap([m.point(world((.162*sin(k*tau/40), .192, .162*cos(k*tau/40))), tone(NIGHT)) for k in range(40)])
    clean(m, first)
    glass = [p.point(world((.158*sin(k*tau/40), .222, .158*cos(k*tau/40))), tone("ffd288")) for k in range(40)]
    peak = p.point(world((0, .236, 0)), tone("ffd288"))
    for i in range(40):
        p.faces.append((glass[i-1], glass[i], peak))
    for z in (-.055, .055):
        tube(m, [world((-.15, .236, z)), world((.0, .244, z+.004)), world((.15, .236, z))], .0065, "a57c50", n=8)
        tube(m, [world((z, .246, -.15)), world((z+.005, .254, 0)), world((z, .246, .15))], .0065, n=8)
    cap = Relief()
    rows = [(-.03, .148), (-.026, .154), (-.004, .156), (-.003, .188), (.004, .194), (.012, .19), (.03, .165), (.05, .12), (.064, .075), (.072, .036), (.08, .024), (.092, .024), (.098, .031), (.106, .0355), (.114, .0372), (.122, .036), (.129, .031), (.1345, .0225), (.138, .012), (.139, .001)]
    cap.profile(O, [(y, r, .94+.7*max(0, y)) for y, r in rows], "f1e6cc", 48, caps=False)
    cap.profile(O, [(-.03, .148, .9), (-.029, .138, .8), (-.005, .13, .62), (.02, .09, .55), (.03, .002, .5)][::-1], "e6d6b4", 48, caps=False)

    def dome(u, v):
        r = .182-.13*u
        k = (r-.036)/.15
        y = .012+.058*(1-k**1.6) if k > 0 else .07
        return r*sin(v*tau), y+.001, r*cos(v*tau)
    clean(cap)
    ring_ = [(0, .0, 0)]
    for i in range(7):
        five(cap, dome, .42+.12*(i % 2), i/7, .019, ("7a9fd0", "92b2da", "6f8fc4")[i % 3], turn=i, rise=.004)
        decal(cap, dome, .4, (i+.5)/7, (.02, .008), .0035, "7f9a62", 12, (1, .7), .5*(-1)**i, sink=.001, region=(27, 0))
    hoop(cap, [((.0245*sin(k*tau/30), .086, .0245*cos(k*tau/30)), .0035, 1) for k in range(30)], "6f93b8", 7)
    clean(cap)
    hinge = (-.178, .272, 0)
    put(m, cap, world(hinge), lambda q: add(q, (.178, 0, 0)), spin(Y, .12), spin(Z, .5+lean))
    tube(m, [world((.09, .262, .135)), world((.098, .345, .112)), world((.088, .43, .09))], .008, tip=.0065)

    # Twig stairs up to the door.
    x0 = front.at[0]
    for s in (-1, 1):
        tube(m, [(x0+.074*s, -.015, .535), (x0+.072*s, .055, .44), (x0+.066*s, .105, .325)], .0115, tip=.01, seed=.4+.2*s)
    for i in range(5):
        t = i/4
        y, z = .02+.092*t, .515-.155*t
        for k in range(2):
            tube(m, [(x0-.095+.006*sin(3*i+k), y+.012, z-.013+.024*k), (x0+.095+.005*sin(5*i+k), y+.011, z-.013+.024*k)], .0125, ("b98a58", "a57c50", "c49a68")[(i+k) % 3], tip=.0115, seed=(i*.37+k*.51) % 1)
    # A tag still hangs from the handle on its thread, with a leaf drawn on it.
    first = len(m.points)
    top = add(grip[14], (0, -.0, .0))
    thread = bend([add(top, (0, .034, 0)), add(top, (-.012, .01, .042)), add(top, (-.02, -.07, .05)), add(top, (-.014, -.13, .052))], 4)
    m.cord(thread, .0024, "f4ead0", 6)
    wound(m, top, sub(grip[15], grip[13]), .0335, 2, .0026, "f4ead0", .008)
    c = add(thread[-1], (0, -.036, .0))
    m.plane(c, unit((1, .12, .25)), unit(cross(cross(X, Y), unit((1, .12, .25)))))
    m.slab([(-.027, -.034), (.027, -.034), (.027, .024), (.014, .038), (-.014, .038), (-.027, .024)], -.0018, .0018, "f0dfb4", .0012, closed=True)
    for s in (1, -1):
        m.plane(c, mul(unit((1, .12, .25)), s), m.v)
        decal(m, lambda u, v: m.pos(v*.05, (u-.5)*.05-.003, .0018), .5, 0, (.017, .008), .002, "7f9a62", 12, (1, .7), .9)
    m.plane()
    plainly(m, first)

    ground = mound(m, .36, .06, lawn, seed=4.0, n=72)
    fringe(m, ground, 70, seed=2.0, clear=((-.12, .3), (.31, .1)))
    # A thimble with primroses beside the stairs, and more of what is painted on the pot.
    first = len(m.points)
    at = (.13, .012, .4)
    m.profile(at, [(0, .034, .75), (.004, .041, 1), (.01, .041, 1.1), (.014, .037, .85), (.05, .033, 1), (.07, .0315, 1.02), (.074, .034, 1.1), (.077, .031, 1), (.068, .028, .5)], "a9a6a0", 30, caps=False,
              deform=lambda q, a, i, c: (q, mul(c, 1-.13*(sin(15*a+i*pi/2) > .3)*(i in (4, 5)))))
    m.profile(at, [(.066, .0285, .8), (.071, .015, 1), (.072, .001, 1)], "5d4538", 16, caps=False)
    plainly(m, first)
    for k in range(6):
        b = k*tau/6
        small_leaf(m, add(at, (0, .07, 0)), add(at, (.055*cos(b), .083, .055*sin(b))), .017, GREENS[k % 3], curl=.3)
    for k in range(4):
        b = .8+k*1.7
        posy(m, add(at, (0, .07, 0)), add(at, (.022*cos(b), .115+.01*(k % 2), .022*sin(b))), .02, ("f4dc8c", "f6e4a2")[k % 2], "e8a63c", face=(cos(b)*.5, 1, sin(b)*.5+.4))
    for i, (x, z, h) in enumerate(((-.27, .27, .12), (-.31, .22, .1), (-.24, .31, .09), (-.33, .28, .075), (.31, -.22, .09))):
        for k in range(3):
            b = i*1.3+k*2.1
            small_leaf(m, (x, .01, z), (x+.05*cos(b), .05, z+.05*sin(b)), .012, GREENS[k])
        for k in range(3):
            b = i+k*2.2
            posy(m, (x, .01, z), (x+.02*cos(b), h-.012*k, z+.02*sin(b)), .0125, ("7a9fd0", "92b2da", "86a8d6")[k], face=(.3*cos(b), .8, .5))
    m.plain()
    save(m, "teapot_house")
    save(p, "teapot_house_pane")
    door("teapot_house", front, ("6f93b8", "6486aa", "7da0c2"))
    print("  spout", tuple(round(c, 3) for c in add(way[-1], mul(along, .01))))


def asin_(x):
    return atan2(x, sqrt(max(0, 1-x*x)))


def tread(m, at, turn, reach, wide, thick, seed):
    """Half a twig, split side up, that sticks out from a wall. "at" is its inner end, level with its top."""
    out, across = (sin(turn), 0, cos(turn)), (cos(turn), 0, -sin(turn))
    first = len(m.points)
    rings = []
    for t, k in ((0, 1), (.33, 1.04), (.7, .97), (.97, 1), (1, .9)):
        ring = []
        for b in range(11):
            a = pi+b*pi/10
            q = add(at, mul(out, reach*t), mul(across, wide/2*k*cos(a)*(1+.05*sin(5*t+seed*9))), (0, thick*k*sin(a)*(1+.1*sin(9*t+seed*5)), 0))
            ring.append(m.point(q, tone("80583a", .8+.25*(-sin(a)*.3+.5))))
        for s in (.8, 0, -.8):
            ring.append(m.point(add(at, mul(out, reach*t), mul(across, wide/2*k*s), (0, .0025, 0)), tone("d8a565", .98+.05*t)))
        rings.append(ring)
    for low, high in zip(rings, rings[1:]):
        m.strip(low, high)
    m.cap(rings[-1])
    grained(m, first, "lengthwise" if abs(out[2]) > .7 else "board", seed % 1)


def spiral(m, center, start, sweep_, count, rise, inner, outer, wide, base=.0, every=2, rail=.12, posts_from=0):
    """A winding stair with a rail outside. "inner" gives the wall's radius at a height."""
    x, z = center
    tops = []
    for i in range(count):
        a = start+sweep_*i/(count-1)
        y = base+rise*(i+1)/count
        r = inner(y)-.03
        at = (x+r*sin(a), y, z+r*cos(a))
        tread(m, at, a, outer-r, wide*(1+.1*sin(i*2.3)), .02, .13+.37*i)
        if i % 2 == 0 and y > .09:
            r0 = inner(y-.07)-.012
            tube(m, [(x+r0*sin(a), y-.075, z+r0*cos(a)), (x+(outer-.045)*sin(a), y-.012, z+(outer-.045)*cos(a))], .0072, tip=.0062, n=8, seed=i*.29)
        if i >= posts_from and ((i-posts_from) % every == 0 or i == count-1):
            q = outer-.016
            top = (x+(q+.004)*sin(a+.01), y+rail+.005*sin(4*i), z+(q+.004)*cos(a+.01))
            tube(m, [(x+q*sin(a), y-.012, z+q*cos(a)), top], .0068, ("a57c50", TWIG)[i % 2], tip=.0058, n=8, seed=i*.41)
            tops.append(add(top, (0, -.008, 0)))
    return tops


def rail_along(m, points, r=.0072, tie=TWINE, steps=3):
    path = bend(points, steps)
    first = len(m.points)
    m.sweep([(q, r*(1+.1*sin(2.2*i)), .92+.1*sin(1.3*i)) for i, q in enumerate(path)], "9a6f46", 9, Y)
    plainly(m, first)
    for i, q in enumerate(points[1:-1]):
        way = sub(points[i+2], points[i])
        wound(m, q, way, r*1.35, 2, .0023, tie)


def bracket(m, at, turn, w, tones=("8a5f42", "b98352", "7a5742", "cf9f66", "f3e3bd"), n=17, first_tilt=.02):
    """A shelf fungus: banded above, pale and full below, grown into what is behind it."""
    out, across = (sin(turn), 0, cos(turn)), (cos(turn), 0, -sin(turn))
    first = len(m.points)
    last = None
    rows = [(.04, tones[0], .02), (.28, tones[1], .022), (.5, tones[2], .02), (.72, tones[3], .017), (.92, tones[4], .011), (1, tones[4], .004), (.95, "e9d7ad", -.004), (.5, "dcc598", -.014), (.05, "c9ae80", -.026)]
    for k, color, y in rows:
        ring = []
        for i in range(n):
            t = pi*i/(n-1)
            q = w*k*(1+.06*sin(5*t+w*90)+.03*sin(9*t))
            d = q*.82*sin(t)-.014
            ring.append(m.point(add(at, mul(out, d), mul(across, -q*cos(t)), (0, y*w/.09+first_tilt*d+.05*w*sin(5*t+w*90)*k, 0)), tone(color, 1.0)))
        if last:
            for i in range(n-1):
                m.faces += [(last[i], ring[i], ring[i+1]), (last[i], ring[i+1], last[i+1])]
        last = ring
    plainly(m, first)


def peel(m, f, u, v, long, high):
    """A strip of birch bark that has come loose at one end and rolled itself up."""
    q, n, up, around = facing(f, u, v)
    side = unit(cross(Y, n))

    def strip_(s, t, off=0.0):
        x = long*(1-s)
        roll = .013
        free = max(0, x-long*.45)
        a = free/roll*(1.05+.35*(t-.5))
        base = f(min(1, max(0, u+(t-.5)*high*(1-.25*(x/long))/up)), v+min(x, long*.45)/around)
        spread = roll*(1+.05*a)
        return add(base, mul(side, spread*sin(a)+(-off*sin(a) if a > 0 else 0)), mul(n, .0015+spread*(1-cos(a))+off*cos(a)))
    skin(m, 14, 5, lambda s, t: strip_(t*0+1-s, 1-t), lambda p, w, s, t: tone("eae2d2", .97), wraps=False)
    skin(m, 14, 5, lambda s, t: strip_(1-s, t, -.0028), lambda p, w, s, t: tone("d6a67e", 1.0+.1*rough(p[1]*80, s*3)), wraps=False)


def birch_tower():
    m = Relief()
    panes = [Relief() for _ in range(3)]
    lap = tau+.22
    floors = ((.0, .425, .252, .236, (0, 0), 2.2, .0), (.435, .785, .214, .203, (.018, -.012), 4.2, .012), (.795, 1.09, .18, .176, (-.012, .006), 1.2, -.02))

    def storey(k):
        y0, y1, r0, r1, (cx, cz), seam, tip = floors[k]

        def share(a):
            return ((a-seam) % tau)/lap

        def f(u, v):
            a = seam+v*lap
            y = y0+(y1-y0)*u
            r = r0+(r1-r0)*u+(.035*(1-u*4)**2 if k == 0 and u < .25 else 0)
            r *= 1+.012*sin(2*a+k)+.01*sin(3*a+2*k)
            r += .006*v
            # The loose end of the sheet has let go and rolls outwards.
            loose = max(0, (v-.945)/.055)
            r += .046*loose**2*(.55+.45*sin(3+5*u+k))
            a -= .05*loose**3
            # Its upper hem curls too, here and there.
            hem = max(0, (u-.9)/.1)**2*max(0, sin(2*a+k*2)+.35)
            r += .016*hem
            y += .010*max(0, (u-.9)/.1)*sin(5*a+k)+.006*max(0, (u-.95)/.05)*sin(17*a)
            return cx+tip*(y-y0)*3+r*sin(a), y, cz+r*cos(a)
        return f, share

    def white(q, n, u, v):
        c = mix(tone("efe9da"), tone("d5c8b4"), min(1, max(0, .35+1.1*rough(q[0]*6+3, q[1]*11, q[2]*6))))
        c = mix(c, tone("e4b894"), .75*smooth(.93, .97, v)*smooth(1.0, .985, v)+.35*max(0, rough(q[0]*9, q[1]*5+8, q[2]*9)))
        c = mix(c, tone("a9b06e"), .55*smooth(.1, .0, q[1]+.05*rough(q[0]*15, q[2]*15)))
        # Fine grey threads run around the trunk.
        return mul(c, .97+.09*rough(v*9, q[1]*95, 2))
    front = Hole((0, .04, .27), 0, arched(.15, .215, .005), (0, .1))
    for k in range(3):
        f, share = storey(k)
        y0, y1 = floors[k][:2]
        spots = (((.93, .24, .042), (-1.0, .2, .043), (2.75, .335, .034)), ((1.35, .62, .042), (-1.35, .625, .042), (3.0, .62, .04)),
                 ((.0, .945, .046), (1.6, .94, .036), (-1.6, .95, .036), (3.2, .94, .036)))[k]
        holes = [front] if k == 0 else []
        for a, y, r in spots:
            q = f((y-y0)/(y1-y0), share(a))
            holes.append(Hole(add(q, mul((sin(a), 0, cos(a)), .002)), a, circle(r, seed=a+k)))
        if k == 1:
            q = f(.1, share(0))
            tall = Hole((q[0], .447, q[2]+.004), 0, arched(.105, .2, .004), (0, .1))
            holes.append(tall)
        skin(m, 22, 76, f, white, holes, wraps=False)
        # The warm inner side of the loose end and of the hems.
        skin(m, 14, 8, lambda u, v: add(f(u, 1-.09*v), mul(facing(f, u, 1-.09*v)[1], -.0035)), lambda q, n, u, v: tone("cf9468", .95+.1*rough(q[1]*50, v*4)), wraps=False)
        skin(m, 3, 84, lambda u, v: add(f(1-.12*u, v), mul(facing(f, 1-.12*u, v)[1], -.004)), lambda q, n, u, v: tone("cf9468"), wraps=False)
        for i in range(76-10*k):
            u, a = .04+.92*chance(i, k, 1), tau*chance(i, k, 2)
            v = share(a)
            q = f(u, v)
            if v > .92 or any(h.edge(q) or hypot(*sub(q, h.pos(*h.middle))) < .03+h.reach(1) for h in holes):
                continue
            decal(m, f, u, v, (.007+.026*chance(i, k)**2, .002+.0022*chance(i, 5, k)), .0016, ("4b3d3a", "6a5850", "57463f")[i % 3], 10, (1,), .06*sin(i), sink=.0006)
        for i in range(3-(k == 2)):
            # Where a bough fell, the bark is black and cracked.
            a, u = (2.0, 4.3, 5.75)[i]+k*1.9, (.62, .35, .8)[i]
            v = share(a)
            q = f(u, v)
            if v > .9 or any(hypot(*sub(q, h.pos(*h.middle))) < .05+h.reach(1) for h in holes):
                continue
            decal(m, f, u, v, lambda b, i=i: .013+.012*abs(cos(b))**1.5+.004*sin(3*b+i)+.003*sin(7*b), .005, lambda q, w: tone("5b4842", .85+.5*max(0, rough(q[0]*70, q[1]*190, q[2]*70))), 22, (1, .8, .5), sink=.001)
        # Thin curls that have let go of the trunk.
        for i in range(6-k):
            a, u = tau*chance(i, k, 7), .12+.7*chance(i, k, 8)
            v = share(a)
            q = f(u, v)
            if .06 < v < .82 and not any(hypot(*sub(q, h.pos(*h.middle))) < .07+h.reach(1) for h in holes):
                peel(m, f, u, v, .07+.03*chance(i, 3), .035+.05*chance(i, 4))
        for i, h in enumerate(holes):
            if h is front:
                niche(m, h, -.13, .022, floor="b0824e")
                surround(m, h, .02, -.05, .018, "8a5c38", seed=6, skip=.004)
                footed(m, h, .02, .018, 2)
            elif k == 1 and h is tall:
                niche(m, h, -.035, .004)
                surround(m, h, .013, -.03, .012, "8a5c38", seed=9)
                pane(panes[1], h, -.01)
                bars(m, h, -.002, "b98d5e", .0038, (0,), (-.45, .1))
            else:
                window(m, panes[k], h, ("8a5c38", "96683f", "8a5c38")[k], wide=.0125, seed=i+3.0*k, sill=not (k == 2))

    # Decks between the storeys: boards on round joists.
    for k in (1, 2):
        low = floors[k-1]
        c0 = low[4]
        first = len(m.points)
        m.profile((c0[0]+low[6]*3*(low[1]-low[0]), 0, c0[1]), [(low[1]-.06, low[3]-.016, .6), (low[1]-.02, low[3]-.013, .8), (floors[k][0]-.008, low[3]-.013, .7)], "6b4a36", 48, caps=False)
        plainly(m, first)
        y, r = floors[k][0], floors[k][2]+.034
        cx, cz = floors[k][4]
        for i in range(9):
            a = i*tau/9+.35
            if k == 1 and min(a % tau, tau-a % tau) < .5:
                continue
            tube(m, [(cx+.12*sin(a), y-.02, cz+.12*cos(a)), (cx+(r+.014)*sin(a), y-.021+.003*sin(i), cz+(r+.014)*cos(a))], .0095, ("a57c50", TWIG)[i % 2], n=9, seed=i*.27)
        first = len(m.points)
        m.profile((cx, y, cz), [(-.014, r*.6, .7), (-.013, r*.97, .75), (-.009, r, .95), (.003, r, 1.05), (.006, r*.97, 1.08), (.006, r*.7, 1)], "b98a58", 60, caps=False,
                  deform=lambda q, a, i, c: ((cx+(q[0]-cx)*(1+.015*sin(9*a)), q[1], cz+(q[2]-cz)*(1+.015*sin(9*a))), mul(c, .93+.13*(sin(12*a) > .2))))
        grained(m, first, "lengthwise", .3*k)

    # The balcony over the door, big enough for one chair.
    bx, bz, br, by = .012, .275, .112, .444
    cookie(m, (bx, by, bz), br, .022, 3.1)
    for s in (-1, 1):
        tube(m, [(bx+.07*s, .31, .222), (bx+.075*s, .37, .28), (bx+.066*s, .427, .335)], .0095, tip=.008, n=9, seed=.4+.1*s)
    posts = []
    for i, a in enumerate((-1.02, -.5, 0, .5, 1.02, 1.55)):
        x, z = bx+(br-.01)*sin(a), bz+(br-.01)*cos(a)
        top = (x+.002*sin(3*i), by+.075+.004*sin(5*i), z+.003)
        tube(m, [(x, by-.004, z), top], .006, ("a57c50", TWIG)[i % 2], tip=.005, n=8, seed=i*.37)
        posts.append(add(top, (0, -.008, 0)))
    ends = [add(posts[0], (-.012, .001, -.01))]+posts[1:-1]+[add(posts[-1], (.006, .001, -.022))]
    rail_along(m, [posts[0]]+posts[1:], .0062)
    rail_along(m, [add(q, (0, -.034, 0)) for q in posts], .0043)
    # The stair starts to the right of the door and winds all the way around to it.
    tops = spiral(m, (0, 0), .62, 4.72, 16, .435, lambda y: .25-.03*y, .352, .078, base=0, every=2, rail=.095, posts_from=1)
    rail_along(m, tops+[add(posts[0], (-.004, .004, 0))], .0068)

    # A roof of bark shingles that leans a little, as pointed hats do.
    def hat(u, v):
        a = v*tau
        k = 1-u
        r = .292*k**.93*(1+.022*sin(3*a+.4))+.003
        y = 1.045+.385*u-.018*sin(3*a+.4)*k+.03*k*k*0
        return -.022+r*sin(a)+.075*u**3, y+.03*r*sin(a), .006+r*cos(a)-.02*u**2
    skin(m, 10, 48, hat, lambda q, n, u, v: tone("8a5a3a", .8))
    skin(m, 3, 48, lambda u, v: (lambda q: (q[0], q[1]+.004+.018*sin(pi*u*.5)*0, q[2]))((lambda e, c: add(mul(e, .55+.43*u), mul(c, .45-.43*u)))(hat(0, v), (-.022, 1.075, .006))), lambda q, n, u, v: tone("a06a44", .8+.1*(sin(22*v*tau) > 0)))
    scales(m, hat, [.0+.9*(j/9)**.95 for j in range(10)], .07, .078, ("b9784c", "a5683f", "c48a5c", "97603c", "b06f45", "ddceb6", "bb8052", "a5683f"), .013, .85, .35, 3)
    # A crooked pipe of clay, and a twig with one birch leaf for a weather vane.
    first = len(m.points)
    pipe = bend([(.1, 1.14, -.09), (.125, 1.23, -.11), (.112, 1.29, -.112), (.13, 1.33, -.114)], 5)
    m.sweep([(q, .024+.002*sin(i*1.4), .9+.1*(i % 2)*.6) for i, q in enumerate(pipe)], "c67a55", 18, Z, caps=False)
    m.profile(pipe[-1], [(-.01, .024, .8), (-.006, .034, .95), (.004, .036, 1.05), (.011, .033, 1.12), (.012, .023, .9), (-.02, .019, .5), (-.0205, .001, .25)], "c67a55", 20, caps=False)
    plainly(m, first)
    peak = hat(1, 0)
    tube(m, [add(peak, (-.008, -.05, .003)), add(peak, (.002, .01, 0)), add(peak, (.012, .055, .004))], .0085, tip=.005, n=8)
    small_leaf(m, add(peak, (.011, .05, .004)), add(peak, (.082, .066, .02)), .024, "e2b04e", up=(0, .3, 1))
    small_leaf(m, add(peak, (.004, .02, .002)), add(peak, (-.05, .045, .03)), .019, "a9b665", up=(0, .3, 1))

    # A mushroom lights the porch: it belongs to the ground floor's panes.
    lamp = (-.128, .245, .262)
    first = len(m.points)
    m.sweep([(q, .0058, 1) for q in bend([(-.12, .2, .2), (-.128, .2, .235), (-.13, .215, .26), lamp], 4)], "efe2c4", 9, X)
    m.profile(add(lamp, (0, -.002, 0)), [(-.004, .006, .8), (-.001, .024, .95), (.003, .0245, 1), (.004, .012, .9)], "e2cfa6", 20, caps=False)
    plainly(m, first)
    panes[0].profile(add(lamp, (0, .0, 0)), [(.001, .027, .9), (.004, .029, 1), (.013, .025, 1), (.022, .015, 1), (.026, .002, 1)], "ffd288", 22, caps=False)
    # An acorn's cup under the pipe would be too easy: it is a barrel for the rain, by the stairs.
    ground = mound(m, .335, .05, lawn, seed=6.0, n=72)
    fringe(m, ground, 66, seed=3.0, clear=((-.03, .27), (.72, .07)))
    stone_step(m, (0, .022, .335), (.095, .026, .045), 941)
    stone_step(m, (-.03, .004, .41), (.065, .02, .035), 942)
    for i, (x, z, h) in enumerate(((-.26, .2, .1), (-.215, .25, .075), (-.29, .14, .085))[:2]):
        toadstool(m, (x, .0, z), h, .026-.003*i, ("b9824e", "c99560", "a8743f")[i], (.006*i, .006), warts=False, seed=i*.37)
    for i, (x, z) in enumerate(((.27, -.21), (.3, -.15), (.22, -.27))):
        for k in range(4):
            b = i+k*1.6
            small_leaf(m, (x, .0, z), (x+.045*cos(b), .035, z+.045*sin(b)), .017, GREENS[k % 3], curl=.25)
        for k in range(2):
            posy(m, (x, .0, z), (x+.02*cos(i+k*3), .085+.012*k, z+.02*sin(i+k*3)), .017, ("9a86c4", "8a74b8")[k], face=(.5, .6, -.5))
    m.plain()
    save(m, "birch_tower")
    for k in range(3):
        save(panes[k], "birch_tower_%d_pane" % k)
    door("birch_tower", front, ("7d9472", "72886a", "8aa07c"))


# --- Wood that is still a tree -------------------------------------------------------------

def furrow(x, y, z, seed=0.0):
    """How high the bark is: long ridges with deep cracks between them, from -1 to 1."""
    return .55-2.1*abs(rough(x*16+seed, y*3.2, z*16))+.3*rough(x*40, y*9+seed, z*40)


def bark_tone(q, high, green=0.0, warm=0.0):
    c = mix(tone("553a2c"), tone("a37450"), min(1, max(0, .5+.62*high)))
    c = mix(c, tone("b98a5e"), warm)
    return mix(c, tone(mix(tone("61803a"), tone("9db257"), min(1, max(0, .5+high*.5+rough(*mul(q, 30)))))), min(1, max(0, green)))


def root(m, points, r0, r1, seed=0.0, n=20, steps=6, gnarl=.13, green=.0, back=None):
    """A root or a bough with furrowed bark. "back" keeps it in front of the wall."""
    path = bend(points, steps)
    last = len(path)-1
    first = len(m.points)

    def grow(p, a, i, c):
        t = i/last
        mid = path[i]
        q = sub(p, mid)
        k = 1+gnarl*(.9*sin(2*a+3*t+seed)+.5*sin(3*a-5*t+2*seed))*(1-t*.5)
        f = .5-1.9*abs(rough(cos(a)*2.4+seed, sin(a)*2.4, t*4+seed))+.3*rough(cos(a)*7, sin(a)*7+seed, t*14)
        k += .15*f
        p = add(mid, mul(q, k))
        up = q[1]/max(1e-6, hypot(*q))
        c = bark_tone(p, f, green+.75*smooth(.25, .75, up*.55+.8*rough(p[0]*9+seed, p[1]*9, p[2]*9)))
        if back is not None and p[2] < back:
            p = (p[0], p[1], back)
        return p, mul(c, .9+.12*up)
    m.sweep([(q, (r1+(r0-r1)*(1-i/last)**.85)*min(1, .12+(i/last/.16)**.6)*min(1, .3+((1-i/last)/.08)**.6*.7), 1) for i, q in enumerate(path)], "806040", n, Z if abs(unit(sub(path[-1], path[0]))[2]) < .8 else X, deform=grow)
    for i in range(first, len(m.points)):
        m.regions[i] = (0, 0)
    return path


def root_door():
    m, p = Relief(), Relief()
    back = -.17
    width = curve([(-.02, .31), (.1, .27), (.25, .215), (.38, .165), (.5, .13), (.7, .112), (.9, .092), (1.06, .055)])
    full = curve([(-.02, .215), (.15, .2), (.33, .185), (.5, .14), (.75, .118), (.95, .09), (1.06, .07)])
    drift = curve([(-.02, 0), (.3, 0), (.5, -.018), (.7, .02), (.9, -.005), (1.06, .03)])

    def wall(u, v):
        s = 2*v-1
        tall = 1.02+.03*sin(5*s+1)-.1*abs(s)**2+.012*sin(17*s)
        y = -.02+(tall+.02)*u
        x = drift(y)+s*width(y)*(1+.05*rough(y*7, s > 0))
        round_ = max(0, 1-abs(s)**2.6)**.5
        z = back+full(y)*round_
        ridge = furrow(x, y, z*.4, 3)
        return x, y, z+.017*ridge*round_*(1-.55*smooth(.35, .1, abs(x))*smooth(.34, .2, y))

    def bark(q, n, u, v):
        f = furrow(q[0], q[1], q[2]*.4, 3)
        green = .9*smooth(.1, .5, rough(q[0]*6+2, q[1]*4, 7)+.5*n[1]+.25*smooth(.35, 0, q[1]))
        return bark_tone(q, f, green)
    front = Hole((0, .055, .05), 0, arched(.17, .245, .008), (0, .115))
    holes = [front]
    for x, y, r, turn in ((-.03, .5, .046, -.12), (.03, .675, .04, .14), (-.012, .84, .033, -.05)):
        s = (x-drift(y))/width(y)
        z = back+full(y)*(1-abs(s)**2.6)**.5
        holes.append(Hole((x, y, z+.004), turn, circle(r, seed=y*9)))
    skin(m, 84, 46, wall, bark, holes, wraps=False)
    # The back is sawn flat.
    first = len(m.points)
    skin(m, 24, 20, lambda u, v: (*wall(u, 1-v)[:2], back), lambda q, n, u, v: tone("b98a5a", .85), wraps=False)
    grained(m, first, "upright", .4)
    niche(m, front, back+.012-front.at[2], .01, floor="a87a4a")
    for i, h in enumerate(holes[1:]):
        window(m, p, h, ("a06c42", "966339", "a9764a")[i], wide=.0125, front=.014, back=-.035, seed=i+2.0, inside=NIGHT)

    # Two roots grow over the door and hold it like a pair of arms.
    root(m, [(-.12, .47, -.09), (-.075, .385, .0), (-.085, .325, .056), (-.118, .2, .068), (-.128, .09, .085), (-.19, .02, .125), (-.29, -.022, .15)], .042, .016, 1, back=back)
    root(m, [(-.07, .36, -.02), (-.035, .362, .05), (.02, .36, .068), (.08, .318, .078), (.118, .22, .07), (.13, .1, .085), (.17, .02, .135), (.225, -.022, .185)], .046, .015, 2, back=back)
    root(m, [(.12, .42, -.1), (.17, .28, -.05), (.225, .13, -.015), (.3, .03, .01), (.395, -.02, .035)], .055, .017, 3, back=back)
    root(m, [(-.12, .4, -.1), (-.175, .27, -.055), (-.235, .12, -.03), (-.31, .025, -.02), (-.4, -.02, .01)], .055, .016, 4, back=back)
    root(m, [(-.19, .2, -.06), (-.235, .08, .02), (-.29, .01, .07), (-.36, -.022, .09)], .034, .012, 5, n=16, back=back)
    root(m, [(.09, .98, -.13), (.085, .82, -.095), (.105, .62, -.1), (.12, .42, -.1)], .02, .03, 6, n=14, back=back)
    # A twig frame lines the opening where the roots leave a gap.
    surround(m, front, .013, -.045, .012, "7d5233", seed=11, skip=.004)
    # A shelf fungus keeps the rain off the middle window, and its young ones follow.
    h = holes[2]
    bracket(m, h.pos(.0, .056, -.006), h_turn(h), .068)
    bracket(m, (-.085, .6, -.075), -.7, .036)
    bracket(m, (-.09, .632, -.085), -.8, .026)
    bracket(m, (.07, .905, -.095), .6, .03)

    stone_step(m, (0, .012, .115), (.115, .036, .05), 951, .1)
    # Cushions of moss, and one long one over the door.
    for u, v, r, s in ((.36, .36, .055, 1), (.4, .72, .05, 2), (.6, .12, .05, 3), (.76, .8, .045, 5), (.13, .1, .07, 6)):
        moss_on(m, wall, u, v, r, s)
    for x, y, z, r in ((-.2, .035, .135, .05), (.18, .035, .13, .045), (.31, .025, .03, .06), (-.32, .02, .03, .055)):
        moss_on(m, level((x, y, z)), .5, 0, r, x*20, .025)
    # A letter box made of half a walnut, and today a letter has come.
    first = len(m.points)
    tube(m, [(.255, -.02, .115), (.262, .075, .12), (.256, .135, .118)], .009, n=9)

    def nut(u, v):
        a, b = v*tau, u*pi
        k = 1+.05*sin(4*a+3*sin(3*b))*sin(b)
        return .257+.040*k*sin(b)*sin(a)*(1+.1*(sin(b)*abs(sin(a)))**6), .165-.031*k*cos(b), .121+.031*k*sin(b)*cos(a)
    skin(m, 14, 34, nut, lambda q, n, u, v: tone("b98250", .95+.2*rough(q[0]*90, q[1]*90, q[2]*90)))
    m.sweep([(add(nut(u, .25 if s > 0 else .75), (.001*s, 0, 0)), .0032, 1) for s, us in ((1, [k/9 for k in range(1, 9)]),) for u in us]+[], "8d5f36", 6, Z)
    m.plane((.257, .168, .151), X, Y)
    m.slab([(-.021, -.003), (.021, -.003), (.021, .003), (-.021, .003)], -.004, .0025, NIGHT, .001)
    m.plane((.262, .175, .158), unit((1, .12, 0)), unit((-.12, 1, .5)))
    m.slab([(-.016, -.014), (.016, -.014), (.016, .012), (-.016, .012)], -.0012, .0012, "f4ead0", .0006, closed=True)
    sprig_at = m.pos(.0, .004, .0014)
    ball(m, sprig_at, (.0035, .0035, .002), "b9503c", 8)
    m.plane()
    plainly(m, first)
    # Ferns and violets in the shelter of the roots.
    for tip, w in (((-.3, .16, .1), .03), ((-.21, .175, .17), .028), ((-.14, .1, .21), .024), ((-.33, .09, .16), .024)):
        frond(m, (-.225, .02, .095), tip, w, "6c9450", up=(0, 1, .5), pairs=7)
    for i, (x, z) in enumerate(((.33, .1), (.36, .06))):
        for k in range(4):
            b = i+k*1.6
            small_leaf(m, (x, -.01, z), (x+.04*cos(b), .035, z+.04*sin(b)), .018, GREENS[k % 3], curl=.25)
        for k in range(2):
            posy(m, (x, -.01, z), (x+.016*cos(i+k*3), .075-.012*k, z+.016*sin(i+k*3)+.008), .017, ("9a86c4", "8a74b8")[k], face=(.1, .5, 1))
    tufts(m, ((.12, .2), (-.36, .13)), .08)
    m.plain()
    save(m, "root_door")
    save(p, "root_door_pane")
    door("root_door", front, ("a8683f", "9a5c37", "b47648"), peep=True)


def h_turn(h):
    return atan2(h.n[0], h.n[2])


def stump_stair():
    m, p = Relief(), Relief()
    high = .5
    size = curve([(-.03, .35), (.04, .33), (.12, .3), (.25, .28), (.4, .272), (.5, .276)])

    def body(y, a):
        low = max(0, 1-y/.17)
        k = 1+.02*sin(2*a+1)+.022*sin(3*a+.4)+.012*sin(5*a)
        # Roots spread at the foot, away from the window.
        k += .23*low**1.8*max(0, sin(2.5*a+1.2))**1.5
        return size(y)*k

    def wall(u, v):
        a, y = v*tau, -.03+(high+.03)*u
        r = body(y, a)
        f = furrow(sin(a)*.27, y, cos(a)*.27, 9)
        r += .013*f*(1-.5*smooth(.93, 1, u))
        return r*sin(a), y+.008*sin(7*a)*smooth(.8, 1, u), r*cos(a)

    def bark(q, n, u, v):
        a = v*tau
        f = furrow(sin(a)*.27, q[1], cos(a)*.27, 9)
        green = .95*smooth(.12, .5, rough(sin(a)*1.7+4, q[1]*5, cos(a)*1.7)+.5*smooth(.2, 0, q[1])+.7*max(0, n[1]))
        return bark_tone(q, f, green)
    q = body(.165, -.06)
    light = Hole((q*sin(-.06), .11, q*cos(-.06)+.006), -.06, arched(.085, .115, .003), (0, .055))
    skin(m, 40, 120, wall, bark, [light])
    window(m, p, light, "a9764a", wide=.014, front=.016, back=-.04, seed=3, rows=(.05,))

    # The top: a lip of bark, then rings that the shader draws.
    def top(u, v):
        x, y, z = wall(1, v)
        k = 1-u
        q = hypot(x, z)
        return x*k*(1-.03*(u > 0)), high-.004*(u > 0)+.008*sin(7*v*tau)*(1-min(1, u*7)), z*k*(1-.03*(u > 0))
    first = len(m.points)
    skin(m, 9, 120, top, lambda q, n, u, v: tone("e0b070", 1.0) if u > .05 else tone("8c6242", 1.1))
    for i in range(first, len(m.points)):
        x, _, z = m.points[i]
        m.regions[i] = (30+(x+.03)/.285, (-z+.02)/.285)

    tops = spiral(m, (0, 0), .52, 5.2, 14, .5, lambda y: size(y), .405, .088, base=0, every=2, rail=.135, posts_from=0)
    end = tops[-1]
    # The rail ends at a post on the landing, with an acorn for a knob.
    a = -.62
    last = (.245*sin(a), high+.125, .245*cos(a))
    tube(m, [(last[0], high-.02, last[2]), add(last, (.002, .012, 0))], .009, n=9)
    knob = add(last, (.002, .01, 0))
    first = len(m.points)
    m.profile(knob, [(0, .008, .8), (.004, .016, 1), (.011, .0165, 1.1), (.013, .0125, .8)], "8a5f3c", 16, caps=False)
    m.profile(knob, [(.011, .013, .9), (.02, .0125, 1), (.028, .008, 1.08), (.032, .002, 1.1)], "c98a45", 16, caps=False)
    plainly(m, first)
    rail_along(m, tops+[add(last, (0, -.012, 0))], .0082, steps=4)
    rail_along(m, [add(q, (0, -.055, 0)) for q in tops], .005, steps=4)

    # Oyster mushrooms in tiers, real ones, and moss over the shoulder of the stump.
    for i, (a, y, w) in enumerate(((.3, .39, .058), (.2, .35, .046), (.34, .325, .04), (.12, .4, .034))):
        r = body(y, a)
        oyster(m, (r*sin(a), y, r*cos(a)), a, w, i)
    for u, a, r, s in ((.985, 1.6, .06, 1), (.98, 3.4, .07, 2), (.97, 4.4, .05, 3), (.16, -.55, .06, 4), (.5, 2.0, .06, 5), (.42, 4.9, .06, 6), (.1, .28, .05, 7)):
        moss_on(m, wall, u, a/tau, r, s)
    for i, a in enumerate((-.5, -.42, .22)):
        q = body(0, a)+.05
        x, z = q*sin(a), q*cos(a)
        for k in range(4):
            b = i+k*1.6
            small_leaf(m, (x, -.01, z), (x+.05*cos(b), .035, z+.05*sin(b)), .019, GREENS[k % 3], curl=.25)
        for k in range(2):
            posy(m, (x, -.01, z), (x+.02*cos(i+k*3), .09-.015*k, z+.02*sin(i+k*3)+.01), .02, ("f4dc8c", "f6e4a2")[k], "e8a63c", face=(sin(a), .6, 1))
    stone_step(m, (.225, .0, .365), (.06, .018, .045), 961)
    tufts(m, ((-.36, .15), (.3, -.27), (-.2, -.36), (.38, .16)), .1)
    m.plain()
    save(m, "stump_stair")
    save(p, "stump_stair_pane")


def oyster(m, at, turn, w, seed=0, color="cdb9a0", glow=None):
    """An oyster mushroom: a fan that grows from the wood on a short stem, with gills that run down it.
    With "glow" its upper side goes to that model."""
    out, across = (sin(turn), 0, cos(turn)), (cos(turn), 0, -sin(turn))
    first = len(m.points)

    def fan(u, v, low=0.0):
        t = -.62*pi+v*1.24*pi
        q = w*u*(.72+.28*cos(t))*(1+.05*sin(5*t+seed)*u)
        dip = -.10*w*(1-u)-.22*w*max(0, u-.72)**1.0*(u > .72)
        return add(at, mul(out, -.012+q*cos(t)*1.15+.12*w), mul(across, q*sin(t)), (0, dip-.2*q*cos(t)+.03*w*sin(3*t+seed)*u-low, 0))
    target = glow or m
    f0 = len(target.points)
    skin(target, 7, 22, lambda u, v: fan(1-u, v), lambda q, n, u, v: tone(color, .92+.16*(1-u)+.05*sin(9*u)), wraps=False)
    if glow is None:
        plainly(target, f0)
    skin(m, 4, 44, lambda u, v: fan(u, v, .007+.2*w*(1-u)**1.4), lambda q, n, u, v: tone("ecdfc2", 1.0 if round(v*44) % 2 else .76), wraps=False)
    m.sweep([(add(at, mul(out, -.02), (0, -.42*w, 0)), .15*w, .8), (add(at, mul(out, .10*w), (0, -.34*w, 0)), .17*w, .95), (add(at, mul(out, .2*w), (0, -.24*w, 0)), .13*w, 1)], "e2d2b2", 12, across)
    plainly(m, first)


# --- Lights --------------------------------------------------------------------------------

def snowdrop_lamps():
    m, p = Relief(), Relief()
    ground = mound(m, .235, .085, seed=8.0, n=60)

    def flower(top, turn, long, open_=.62):
        """Three long outer tepals around a small bell with green marks. "top" is where the stalk meets it."""
        first = len(m.points)
        # The seed pod, a green bead that is part of the stalk.
        m.sweep([(add(top, (0, y*long, 0)), r*long, s) for y, r, s in ((.02, .03, .9), (-.03, .062, .95), (-.09, .08, 1), (-.16, .07, 1), (-.2, .05, .9))], "7c9c58", 18, X)
        base = add(top, (0, -.19*long, 0))
        for i in range(3):
            a = turn+i*tau/3
            out, across = (sin(a), 0, cos(a)), (cos(a), 0, -sin(a))
            swing = open_*(1+.08*sin(i*2.7+turn))

            def tepal(t, v, off=0.0):
                s = 2*v-1
                w = long*.235*max(0, sin(pi*(.04+.93*t**1.25)))**.72*(1-.12*t)
                far = long*(.03+swing*.95*sin(1.25*t))-long*.2*t**3-.30*w*s*s-off
                return add(base, mul(across, w*s), mul(out, far), (0, -long*(.02+.97*t*(1-.12*swing))+.02*long*s*s*t, 0))
            tint = lambda q, n, t, v: tone(mix(tone("dfe6c6"), tone("f6f1e2"), smooth(0, .22, t)), 1-.05*max(0, cos(5*pi*(2*v-1)))**4*(t < .9)+.02*t)
            skin(m, 16, 10, lambda t, v: tepal(1-t, v), lambda q, n, t, v: tint(q, n, 1-t, v), wraps=False)
            skin(m, 16, 10, lambda t, v: tepal(t, v, .0035), lambda q, n, t, v: mul(tint(q, n, t, v), .95), wraps=False)
            rim = [tepal(k/20, 0, .0017) for k in range(21)]+[tepal(1-k/20, 1, .0017) for k in range(1, 21)]
            m.sweep([(q, .0028, 1) for q in rim], "f6f1e2", 6, out)

        # The inner bell glows. Every one of its three lobes has a green mark, like an upturned V.
        def bell(u, v):
            a = v*tau+turn+pi/3
            lobe = abs(cos(1.5*(v*tau)))
            t = 1-u
            q = long*(.05+.145*smooth(0, .5, t)+.045*t*t)*(1+.05*cos(3*v*tau))
            return add(base, (q*sin(a), -long*(.02+(.44+.07*lobe)*t), q*cos(a)))
        skin(p, 14, 42, bell, lambda q, n, u, v: tone("fff0c8"))
        skin(p, 14, 42, lambda u, v: add(bell(1-u, v), mul(facing(bell, 1-u, v)[1], -.002)), lambda q, n, u, v: tone("fff0c8"))
        for i in range(3):
            v = i/3
            line = bend([facing(bell, .13+.17*(1-abs(k))**1.0-.02*(abs(k) == 1), v+k*.062)[:2] and (.13+.17*(1-abs(k))-.02*(abs(k) == 1), v+k*.062, 0) for k in (-1, -.55, -.18, 0, .18, .55, 1)], 3)
            spots = [facing(bell, max(.01, a), b)[:2] for a, b, _ in line]
            mid = (len(spots)-1)/2
            m.sweep([(add(q, mul(n, .001)), .030*long*(.55+.45*sin(pi*min(1, abs(k-mid)/mid*.8+.2)))+.0008, 1) for k, (q, n) in enumerate(spots)], "6f9a45", 9, Y)
        ball(m, add(base, (0, -.36*long, 0)), (.02*long/.16, .07*long, .02*long/.16), "e8b84e", 12)
        plainly(m, first)
    for i, (x, z, high, reach, turn, long) in enumerate(((-.02, -.03, .7, .13, .5, .19), (.055, .03, .54, .115, 1.5, .168), (-.05, .04, .41, .12, -.75, .15))):
        way = (sin(turn), 0, cos(turn))
        foot = (x, .03, z)
        neck = add(foot, mul(way, reach*.12), (0, high-.05, 0))
        path = bend([foot, add(foot, mul(way, -.012), (0, high*.45, 0)), neck, add(neck, mul(way, reach*.33), (0, .032, 0)), add(neck, mul(way, reach*.72), (0, .018, 0)), add(neck, mul(way, reach*.92), (0, -.02, 0))], 7)
        first = len(m.points)
        last = len(path)-1
        m.sweep([(q, .0115-.0065*(k/last)**1.6, .9+.14*k/last) for k, q in enumerate(path)], "7f9f6a", 12, unit(cross(way, Y)))
        # The papery sheath that kept the bud.
        knee = path[15]
        blade(m, add(knee, (0, -.02, 0)), add(knee, mul(way, reach*.42), (0, .062, 0)), .012, "9db88a", up=add(Y, mul(way, -.6)), curl=.22, fold=.5, veins=0, rows=8, columns=4)
        plainly(m, first)
        flower(path[-1], (pi/3+.12, pi/3+.3, pi/3+.45)[i], long, (.72, .64, .5)[i])
    # Strap leaves, blue-green, with a blunt tip and a groove along them.
    for i in range(10):
        a = i*GOLDEN+.4
        x, z = .045*sin(a*1.3), .04*cos(a*1.3)
        k = (.17, .11, .2, .14)[i % 4]
        tall = (.33, .42, .24, .37, .3)[i % 5]
        first = len(m.points)
        blade(m, (x, .05, z), (x+k*sin(a), tall, z+k*cos(a)), .0165, ("7d9f8a", "8bab93", "6f937c")[i % 3], up=unit((-sin(a), .5, -cos(a))), curl=-.12, fold=.28, veins=0, point=-.7, rows=14, columns=4)
        plainly(m, first)
    # A late one, still shut.
    first = len(m.points)
    path = bend([(.09, .04, -.03), (.1, .17, -.035), (.115, .235, -.03), (.135, .24, -.022), (.145, .222, -.018)], 5)
    m.sweep([(q, .0065-.003*k/len(path), 1) for k, q in enumerate(path)], "7f9f6a", 10, Z)
    m.sweep([(add(path[-1], (0, -y, 0)), r, s) for y, r, s in ((0, .006, .9), (.012, .012, 1), (.022, .009, .95))], "7c9c58", 12, X)
    m.sweep([(add(path[-1], (0, -y, 0)), r, s) for y, r, s in ((.02, .009, .92), (.035, .0165, 1), (.056, .017, 1.02), (.078, .009, 1), (.086, .002, 1))], "f4efdf", 18, X, deform=lambda q, a, i, c: (q, mul(c, .92+.1*abs(sin(1.5*a)))))
    plainly(m, first)
    for i, (x, z, r) in enumerate(((.15, .1, .035), (-.16, .08, .028), (.03, .185, .026))):
        rock(m, (x, .03, z), (r, r*.7, r*.85), 970+i, triangles=130, moss=.35, rough=.07, tones=("b9ab95", "d3c6ad", "958a80"))
    for i, (u, a, r) in enumerate(((.35, .7, .05), (.4, 2.9, .06), (.3, 4.6, .055), (.55, 5.8, .045))):
        moss_on(m, ground, u, a/tau, r, i+1)
    # Last year's leaves, small ones of a beech.
    for i, (x, z, b) in enumerate(((-.1, .15, 1.9), (.13, -.12, 4))):
        small_leaf(m, (x, .055, z), (x+.09*cos(b), .035, z+.09*sin(b)), .025, ("b9743a", "a8622f")[i], curl=.25)
    tufts(m, ((.2, -.03), (-.19, -.08), (-.09, .2)), .09)
    m.plain()
    save(m, "snowdrop_lamps")
    save(p, "snowdrop_lamps_pane")


def firefly_jar():
    m, g = Relief(), Relief()
    yaw = spin(Y, -.45)
    mid = .183

    def lay(q):
        """From the jar's own frame, its mouth along +X, to where it lies."""
        return add(yaw(add(q, (0, 0, 0))), (-.01, mid, 0))

    def jar(size, x0, x1, uneven=0.0):
        def f(u, v):
            a = v*tau
            x = x0+(x1-x0)*u
            q = size(x)
            x += uneven*(sin(3*a+1)+.5*sin(7*a))*(u > .99)
            return lay((x, q*cos(a), q*sin(a)))
        return f
    glass = curve([(-.21, .178), (-.1, .183), (.03, .181), (.11, .168), (.165, .14), (.2, .124), (.225, .12)])
    skin(g, 22, 52, jar(glass, -.205, .222), lambda q, n, u, v: tone("cfe3dc"))
    clean(g)
    # A foot of brown clay, glazed once, and a clay neck with a turned lip.
    clay, glaze_ = "b9744f", "7c9a8c"
    foot = curve([(-.3, .125), (-.292, .15), (-.272, .172), (-.24, .184), (-.2, .187), (-.17, .1865)])

    def earthen(q, n, u, v):
        a = v*tau
        line = .52+.12*sin(2*a+1)+.07*sin(5*a)
        c = mix(tone(clay, .96+.1*rough(u*20, a)), tone(glaze_, 1.02), smooth(line-.03, line+.03, u))
        return mul(c, 1+.06*sin(u*40))
    skin(m, 14, 56, jar(foot, -.3, -.165, .006), earthen, region=(27, 0))
    first = len(m.points)
    skin(m, 1, 56, lambda u, v: jar(foot, -.3, -.165, .006)(1, v) if u == 0 else lay((-.166, .176*cos(v*tau), .176*sin(v*tau))), lambda q, n, u, v: tone(glaze_, 1.08))
    skin(m, 5, 56, lambda u, v: lay((-.166-.11*min(1, u*1.6), .176*(1 if u < .5 else 1-(u-.5)*1.98)*cos(v*tau), .176*(1 if u < .5 else 1-(u-.5)*1.98)*sin(v*tau))), lambda q, n, u, v: tone("8c5a40", .9-.35*u))
    skin(m, 3, 56, lambda u, v: lay((-.3-.004*sin(u*pi), .125*u*cos(v*tau)+0, .125*u*sin(v*tau))), lambda q, n, u, v: tone(clay, .8+.12*u))
    neck = [(.182, .1335), (.19, .137), (.2, .136), (.208, .131), (.236, .131), (.244, .142), (.254, .15), (.268, .152), (.278, .148), (.283, .138), (.281, .124), (.27, .116), (.24, .113), (.2, .116), (.184, .124), (.182, .1335)]

    def lip(u, v):
        i = min(len(neck)-1, round(u*(len(neck)-1)))
        x, q = neck[i]
        a = v*tau
        chip = smooth(.42, .1, abs((a-1.0+pi) % tau-pi))*(.25 < x)*.014
        return lay((x-chip, q*(1-.3*chip)*cos(a), q*(1-.3*chip)*sin(a)))
    skin(m, len(neck)-1, 56, lip, lambda q, n, u, v: mix(tone(glaze_ if u < .66 else clay, (1, 1.1)[.3 < u < .66]*(.7 if u > .72 else 1)), tone("d89a70", 1.05), smooth(.42, .1, abs((v*tau-1.0+pi) % tau-pi))*(.4 < u < .75)))
    clean(m, first)
    # Twine around the neck, with a bow on the upper side.
    for i, x in enumerate((.2135, .2195, .2255, .2315)):
        hoop(m, [(lay((x+.0008*sin(5*b+i), .1335*cos(b), .1335*sin(b))), .0043, .9+.14*(k % 2)) for k, b in enumerate(j*tau/72 for j in range(72))], TWINE, 6, yaw(X))
    first = len(m.points)
    tie = .75
    o, side = (0, cos(tie), sin(tie)), (0, -sin(tie), cos(tie))
    knot = add((.2225, 0, 0), mul(o, .142))
    ball(m, lay(knot), (.0095, .009, .0095), TWINE, 12)
    for s in (-1, 1):
        loop = bend([knot, add(knot, mul(side, .03*s), mul(o, .024), (.006, 0, 0)), add(knot, mul(side, .056*s), mul(o, .012), (.012, 0, 0)), add(knot, mul(side, .046*s), mul(o, -.004), (.016, 0, 0)), knot], 5)
        m.cord([lay(q) for q in loop], .0038, TWINE, 7, X)
        m.cord([lay(q) for q in bend([knot, add(knot, mul(side, .02*s), mul(o, .003), (.02, 0, 0)), add(knot, mul(side, .04*s), mul(o, -.012), (.032+.01*s, 0, 0))], 4)], .0036, TWINE, 7, X)
    plainly(m, first)

    # Inside: a bed of moss that has filled the lower side, a fern and one small mushroom.
    def bed(u, v):
        x = -.255+.45*u
        inner = (glass(x) if x > -.2 else .178)-.0065
        y = -.085-.05*smooth(.6, 1, u)-.03*smooth(.12, 0, u)+.020*rough(x*16, v*5)+.012*rough(x*38, v*14)
        half = sqrt(max(1e-6, inner*inner-y*y))
        return lay((x, y, half*(2*v-1)))
    skin(m, 30, 26, bed, lambda q, n, u, v: mossy(q, .3), wraps=False)

    def under(u, v):
        a_, b_ = bed(u, 0), bed(u, 1)
        x = -.255+.45*u
        inner = (glass(x) if x > -.2 else .178)-.006
        y0 = -.085-.05*smooth(.6, 1, u)-.03*smooth(.12, 0, u)
        low = asin_(max(-1, min(1, sqrt(max(0, inner*inner-y0*y0))/inner)))
        a = -low+2*low*(1-v)
        if v in (0, 1):
            return b_ if v == 0 else a_
        return lay((x, -inner*cos(a), inner*sin(a)))
    skin(m, 18, 20, under, lambda q, n, u, v: mix(tone("5d4538"), tone("7d9a45"), smooth(.24, .0, min(v, 1-v))+.35*max(0, rough(q[0]*30, q[1]*30, q[2]*30))), wraps=False)
    root_ = (-.07, -.085, .0)
    for i in range(6):
        a = i*tau/6+.5
        k = (.105, .085, .12)[i % 3]
        frond(m, lay(root_), lay(add(root_, (k*1.15*cos(a), (.16, .12, .19)[i % 3], .75*k*sin(a)))), .026, ("6c9450", "7da05c", "5f8a4a")[i % 3], up=(0, 1, 0), pairs=7)
    toadstool(m, lay((.075, -.1, .03)), .085, .028, "c9463a", (.01, .008), seed=.2)
    toadstool(m, lay((.11, -.115, -.015)), .05, .017, "d0503f", (.008, 0), seed=.6)
    # Its cork, with crumbs out of its edge, and two pebbles that keep the jar from rolling.
    first = len(m.points)
    part = Relief()
    part.profile(O, [(-.045, .001, .8), (-.045, .083, .85), (-.04, .091, .95), (-.018, .094, 1), (.006, .0985, 1), (.03, .102, 1), (.04, .099, 1.06), (.043, .085, 1.08), (.043, .05, 1.05), (.043, .001, 1.05)], "c99a63", 44, caps=False,
                 deform=lambda q, a, i, c: ((q[0]*(1-.05*max(0, rough(a*3, q[1]*30))), q[1], q[2]*(1-.05*max(0, rough(a*3, q[1]*30)))), mul(c, 1+.28*min(.2, rough(q[0]*50+3, q[1]*50, q[2]*50)))))
    clean(part)
    put(m, part, (.05, .044, .285), spin(Z, .05))
    for i, (x, z, k) in enumerate(((-.09, .185, 1), (.06, -.2, 1.1), (-.22, -.12, .8))):
        rock(m, (x, .02, z), (.05*k, .038*k, .04*k), 980+i, triangles=140, moss=.3, rough=.07, tones=("b9ab95", "d3c6ad", "958a80"))
    for i, (x, z, r) in enumerate(((-.18, .16, .09), (.12, .16, .075), (-.02, -.19, .1), (-.31, .02, .075), (.2, -.1, .07))):
        moss_on(m, level((x, -.002, z)), .5, 0, r, i*1.3, .03)
    tufts(m, ((-.27, .14), (-.33, -.05), (-.08, .27), (.16, -.2), (-.13, -.25), (.35, .1), (.36, .3)), .15, .0085)
    for i, (x, z, h) in enumerate(((-.22, .21, .13), (-.25, .175, .1), (.24, .26, .09))):
        for k in range(3):
            leaf3 = i+k*tau/3
            small_leaf(m, (x+.0*k, .035, z), (x+.032*cos(leaf3), .048, z+.032*sin(leaf3)), .017, GREENS[k], curl=.1)
        m.cord([(x, -.01, z), (x, .036, z)], .0022, "7da04a", 6)
        clover_head(m, (x+.012, h, z+.008), (x, 0, z), .019)
    m.plain()
    save(m, "firefly_jar")
    save(g, "firefly_jar_glass")


def clover_head(m, at, foot, r):
    """White clover: a ball of narrow florets, the lowest already hanging."""
    first = len(m.points)
    m.cord(bend([foot, add(mul(add(foot, at), .5), (.004, 0, .003)), at], 3), .0028, "7da04a", 6)
    for i in range(26):
        t = (i+.5)/26
        y = 1-1.55*t
        q = sqrt(max(0, 1-y*y))
        a = i*GOLDEN
        way = (q*cos(a), y, q*sin(a))
        m.sweep([(add(at, mul(way, r*.25)), r*.10, .8), (add(at, mul(way, r*.75), (0, -r*.05, 0)), r*.2, .98), (add(at, mul(way, r*1.08), (0, r*.02, 0)), r*.07, 1.08)], ("f3ecdb", "f0dfd6", "ead3cc")[min(2, int(3*t))], 5, X if abs(way[0]) < .8 else Y)
    plainly(m, first)


def foxfire_log():
    m, p = Relief(), Relief()
    cy = .142

    def split(x):
        """How far a crack has opened, from the right end towards the middle."""
        return smooth(-.12, .45, x)

    def wall(u, v):
        a = v*tau
        x = -.52+1.02*u
        r = .162*(1+.05*sin(2*a+1)+.03*sin(3*a+x*5)+.045*sin(x*6+1)-.05*smooth(.2, .5, x))
        f = .5-1.9*abs(rough(cos(a)*2.6+4, sin(a)*2.6, x*2.2))+.35*rough(cos(a)*8, sin(a)*8, x*7)
        r += .014*f
        crack = abs((a-.95-.12*sin(x*9)+pi) % tau-pi)
        r -= .085*split(x)*max(0, 1-crack/(.10+.26*split(x)))**.8
        end = smooth(.9, 1, u)
        x += end*(.055*sin(3*a+.5)+.035*sin(8*a)+.03*rough(cos(a)*6, sin(a)*6))
        x -= smooth(.06, 0, u)*(.02*sin(3*a)+.012*sin(7*a))
        return x, max(cy+r*cos(a)*.96, -.015+.0*a), r*sin(a)

    def bark(q, n, u, v):
        a, x = v*tau, q[0]
        f = .5-1.9*abs(rough(cos(a)*2.6+4, sin(a)*2.6, x*2.2))+.35*rough(cos(a)*8, sin(a)*8, x*7)
        crack = abs((a-.95-.12*sin(x*9)+pi) % tau-pi)
        inside = split(x)*smooth(.11+.26*split(x), .05+.16*split(x), crack)
        green = .95*smooth(.15, .6, n[1]*.75+.9*rough(x*4+1, cos(a)*2, sin(a)*2))*(1-inside)*smooth(1, .9, u)
        # Where the bark has gone the wood is pale, soft and streaked.
        bare = smooth(.18, .32, rough(x*3.3+7, cos(a)*1.4, sin(a)*1.4))*(1-inside)
        c = bark_tone(q, f, 0)
        wood = tone(mix(tone("c08a58"), tone("7d5238"), min(1, max(0, .45+rough(x*5, cos(a)*14, sin(a)*14)))))
        c = mix(c, wood, max(inside, .8*bare))
        return bark_mix(c, green, q)
    skin(m, 60, 84, wall, bark)

    # The left end is hollow, the right end is all splinters.
    def hollow(u, v):
        x, y, z = wall(0, v)
        k = (1, .8, .72, .66, .5, .02)[round(u*5)]
        return x+(0, -.008, .02, .09, .17, .2)[round(u*5)], cy-.01+(y-cy+.01)*k, z*k
    skin(m, 5, 84, lambda u, v: hollow(1-u, v), lambda q, n, u, v: tone(("2c1f1c", "3a2922", "5b3e2c", "9b6c46", "c08a58", "a87a50")[round(u*5)]))

    def splinter(u, v):
        x, y, z = wall(1, v)
        k = 1-u
        a = v*tau
        jag = .055*rough(cos(a)*5*k+3, sin(a)*5*k, 1)+.045*rough(cos(a)*11*k, sin(a)*11*k, 4)
        return x*k+(.47)*(1-k)-.055*sin(pi*u)+jag*sin(pi*min(1, u*1.3+.1))*1.2, cy+(y-cy)*k, z*k
    skin(m, 13, 84, splinter, lambda q, n, u, v: mul(mix(tone("d2a06a"), tone("8a5c3c"), min(1, max(0, .4+1.2*rough(q[1]*45, q[2]*45, 2)))), 1-.22*u))

    # Glowing threads of the fungus, in the crack and wherever the wood lies bare.
    def vein(points, wide):
        pts = [wall(u, a/tau) for u, a in bend2(points)]
        ways = [facing(wall, u, a/tau)[1] for u, a in bend2(points)]
        last = len(pts)-1
        p.sweep([(add(q, mul(n, .003)), wide*.76*(1-.65*i/last)*(1+.22*sin(i*1.9)), 1) for i, (q, n) in enumerate(zip(pts, ways))], "9fe0a8", 7, Y)
    for points, wide in (([(.97, .93), (.86, .99), (.74, .9), (.62, 1.0), (.5, .95), (.42, 1.05)], .0062), ([(.86, .99), (.8, 1.16), (.71, 1.3), (.64, 1.27)], .0042), ([(.66, .98), (.6, .8), (.52, .72), (.45, .76)], .0042),
                         ([(.3, 1.45), (.24, 1.32), (.16, 1.38), (.09, 1.25)], .0048), ([(.24, 1.32), (.21, 1.12), (.15, 1.05)], .0035), ([(.7, 5.2), (.6, 5.05), (.5, 5.15), (.38, 5.0), (.3, 5.1)], .005), ([(.6, 5.05), (.55, 4.8), (.47, 4.75)], .0038)):
        vein(points, wide)

    # Bitter oyster, the shelf that really does glow, along the side; bonnets on top.
    for i, (u, a, w) in enumerate(((.13, .95, .05), (.19, 1.3, .066), (.255, .9, .046), (.3, 1.42, .05), (.47, 1.42, .06), (.535, 1.62, .044), (.42, 5.3, .06), (.35, 5.0, .046), (.76, 5.25, .056), (.82, 5.0, .042))):
        q = wall(u, a/tau)
        oyster(m, q, 0 if a < pi else pi, w, i, glow=p)
    for i, (u, a, h, r, dx, dz) in enumerate(((.33, .12, .12, .032, .012, .02), (.37, .3, .085, .026, .03, .025), (.29, .28, .07, .022, -.02, .02), (.355, 6.1, .06, .019, .015, -.022), (.62, 6.15, .105, .029, -.012, -.01), (.655, 6.05, .07, .022, .016, -.022), (.9, .1, .065, .02, .015, .01))):
        bonnet(m, p, wall(u, a/tau), h, r, (dx, dz), i)
    for u, v, r, s in ((.2, .02, .09, 1), (.46, -.03, .11, 2), (.55, .06, .07, 3), (.75, -.04, .1, 4), (.08, -.1, .06, 5), (.5, .74, .08, 6), (.3, .8, .07, 7)):
        moss_on(m, wall, u, v % 1, r, s, .018)
    for i, (x, z, r) in enumerate(((-.3, .17, .085), (.12, .18, .1), (.38, -.15, .09), (-.12, -.18, .1), (-.44, -.13, .07))):
        moss_on(m, level((x, -.004, z)), .5, 0, r, i*1.7, .035)
    for i, (at, tip, w) in enumerate((((-.4, 0, .17), (-.52, .15, .24), .03), ((-.4, 0, .17), (-.37, .19, .24), .03), ((-.4, 0, .17), (-.28, .12, .25), .026), ((.3, 0, -.17), (.42, .16, -.22), .03), ((.3, 0, -.17), (.24, .19, -.23), .03))):
        frond(m, at, tip, w, ("6c9450", "7da05c")[i % 2], up=Y, pairs=8)
    for i, (x, z, b, k) in enumerate(((.24, .2, .6, .11), (.0, .21, 2.7, .1), (-.05, -.22, 4.4, .11))):
        small_leaf(m, (x, .012, z), (x+k*cos(b), .02, z+k*sin(b)*.4), .032, ("b9743a", "a8622f", "c98a45")[i], lobes=4, curl=.2)
    tufts(m, ((.42, .15), (-.18, .2), (-.52, .02), (.05, -.21), (.53, -.05)), .13, .008)
    m.plain()
    save(m, "foxfire_log")
    save(p, "foxfire_log_pane")


def bend2(points):
    return [q[:2] for q in bend([(*q, 0) for q in points], 5)]


def bark_mix(c, green, q):
    return mix(c, tone(mix(tone("61803a"), tone("9db257"), min(1, max(0, .5+rough(*mul(q, 30)))))), min(1, max(0, green)))


def bonnet(m, p, at, h, r, lean, seed=0):
    """A bonnet mushroom: a bell with a combed hem on a thin stalk. The bell glows."""
    first = len(m.points)
    top = add(at, (lean[0], h, lean[1]))
    m.sweep([(q, .0042*(1.25-.35*i/6), .85+.03*i) for i, q in enumerate(bend([add(at, (0, -.012, 0)), add(at, (lean[0]*.15, h*.5, lean[1]*.15)), top], 3))], "cdbb98", 8, X)
    way = unit((lean[0]*1.2/h, 1, lean[1]*1.2/h))
    side = unit(cross(way, Z))
    front = cross(side, way)
    size = curve([(0, 1.0), (.12, .97), (.35, .78), (.6, .56), (.82, .33), (.95, .13), (1, .0)])

    def cap(u, v, inset=0.0):
        a = v*tau
        q = r*size(u)*(1+.035*sin(12*a)*(1-u))-inset
        return add(top, mul(way, r*(-.62+1.3*u)), mul(side, q*sin(a)), mul(front, q*cos(a)))
    skin(p, 9, 36, cap, lambda q, n, u, v: tone("a8e8b0"))
    skin(m, 3, 36, lambda u, v: add(top, mul(way, r*(-.6+.75*(1-u))), mul(side, r*(.08+.88*u)*sin(v*tau)), mul(front, r*(.08+.88*u)*cos(v*tau))), lambda q, n, u, v: tone("d9e2bf", 1 if round(v*36) % 2 else .72))
    plainly(m, first)


ALL = (toadstool_house, acorn_house, teapot_house, birch_tower, root_door, stump_stair, snowdrop_lamps, firefly_jar, foxfire_log)

if __name__ == "__main__":
    run(ALL)
