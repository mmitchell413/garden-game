"""Build the lights for indoors: on the wall, from the ceiling, on the table and on the floor.

See furniture.py for how to run it. NAME_pane is all that glows, in the coordinates of NAME. It is drawn in one flat
color, so the ribs, seams and leading that give it a form stand in front of it, in the main model.
Pieces with bare candles have no pane; the game sets a flame on each wick. Their tips are printed.
"""
import sys
from math import atan2, cos, exp, hypot, pi, sin, sqrt, tau
from pathlib import Path

import bpy  # noqa: F401  Has to come before mathutils outside Blender.

sys.path.insert(0, str(Path(__file__).resolve().parent))
from cottage import Relief  # noqa: E402
from decorations import ball, hoop, patch  # noqa: E402
from decorations_finds import clump  # noqa: E402
from decorations_more import put, spin  # noqa: E402
from furniture import clean, grained, plainly, run, shaped, tone, turned  # noqa: E402
from garden_kit import O, X, Y, Z, add, cross, finer, mul, paint, sub, unit  # noqa: E402
from gathering import WILLOW, WILLOW_DARK  # noqa: E402
from home_sets import cloth, finer_path, hung, soft  # noqa: E402
from home_sets import twist as rope, wound as wrap  # noqa: E402
from outings import bend, blade, sheet  # noqa: E402
from sculpted import GOLDEN, mix, smooth  # noqa: E402
from structures import ROPE, save  # noqa: E402

WAX, WAX_DARK = "d8a548", "c08a38"
IRON, PEWTER = "57525c", "8d8f93"
OAK, WALNUT, PALE = "b07a48", "7d5236", "cfa06a"
GLOW = "ffe2a0"
UP, WALL, TABLE = 3.0, 1.2, .6


# --- Shared parts --------------------------------------------------------------------------

def length(v):
    return sqrt(sum(k*k for k in v))


def frame(normal):
    n = unit(normal)
    side = unit(cross(Y, n)) if abs(n[1]) < .95 else X
    return side, cross(n, side), n


def twist(m, points, r, color=ROPE, turns=17, n=4):
    rope(m, points, r, color, turns, n)


def wound(m, at, axis, r, thick, count, color=ROPE, n=10):
    wrap(m, at, axis, r, thick, count, color, n)


def band(m, at, rows, color, n=64, deform=None):
    """An open ring from the lathe. Its rows (height, radius, shade) go once around the section, up on the outside."""
    rings = []
    for i, (h, r, shade) in enumerate(rows):
        ring = []
        for k in range(n):
            a = -k*tau/n
            p, c = (at[0]+r*cos(a), at[1]+h, at[2]+r*sin(a)), paint(color, shade)
            if deform:
                p, c = deform(p, a, i, c)
            ring.append(m.point(p, c))
        rings.append(ring)
    for i in range(len(rings)):
        m.strip(rings[i-1], rings[i])


def spot(m, at, normal, r, color=GLOW, points=0, lift=.0015, turn=0.0, n=10):
    """A small flat hole of light, round or a star."""
    side, over, out = frame(normal)
    count = points*2 or n
    ring = []
    for i in range(count):
        a = i*tau/count+turn+pi/2
        k = r*(.45 if points and i % 2 else 1)
        ring.append(m.point(add(at, mul(side, k*cos(a)), mul(over, k*sin(a)), mul(out, lift)), paint(color)))
    tip = m.point(add(at, mul(out, lift*1.3)), paint(color))
    for i in range(count):
        m.faces.append((ring[i-1], ring[i], tip))


def star(r, inner=.5, points=5, turn=0.0, soften=.0):
    """An outline with rounded points."""
    out = []
    for i in range(points*8):
        a = i*tau/(points*8)
        k = abs(((i/8) % 1)-.5)*2
        out.append((r*(inner+(1-inner)*k**(1.1+soften))*sin(a+turn), r*(inner+(1-inner)*k**(1.1+soften))*cos(a+turn)))
    return out


def stitch(m, a, b, out, r=.0018, color="f0e0bd"):
    """One stitch, that rises from the cloth and goes back in."""
    m.sweep([(a, r*.6, .85), (add(mul(a, .7), mul(b, .3), mul(out, r*1.1)), r, 1), (add(mul(a, .3), mul(b, .7), mul(out, r*1.1)), r, 1.04), (b, r*.6, .85)], color, 3, out)


def candle(m, at, r, h, seed=0, runs=4, reach=.8, fine=2):
    """A stub of beeswax with a hollow top, wax that ran down it and a bent wick. Gives the tip of the wick."""
    x, y, z = at
    first = len(m.points)

    def melt(p, a, i, c):
        t = (p[1]-y)/h
        k = 1+.03*sin(3*a+seed)+.03*sin(9*t+a+seed)
        dip = .1*h*sin(a+seed*2)*smooth(.6, 1, t)
        return (x+(p[0]-x)*k, p[1]+dip, z+(p[2]-z)*k), mul(c, 1+.05*sin(5*a+seed))
    soft(m, at, [(0, r*1.06, .8), (.1*h, r*1.0, .9), (.5*h, r*.97, 1), (.86*h, r*.98, 1.08), (.97*h, r*.95, 1.2), (h, r*.8, 1.25), (.97*h, r*.6, 1.12), (.93*h, r*.3, 1.02), (.925*h, .001, 1)], WAX, 12+4*fine, fine, deform=melt)
    for k in range(runs):
        a = seed*1.7+k*tau/runs+.4*sin(3*k+seed)
        low = (1-reach*(.45+.55*abs(sin(2.3*k+seed))))*h
        top = h*(.98+.1*sin(a+seed*2))
        d = r*1.0
        path = [((x+q*cos(a), y+yy, z+q*sin(a)), s, c) for q, yy, s, c in ((r*.82, top, r*.12, 1.2), (d, top-.03*h, r*.19, 1.2), (d*1.02, (top+low)/2, r*.15, 1.12), (d*1.04, low+.03*h, r*.2, 1.12), (d*1.05, low, r*.24, 1.15), (d*1.02, low-r*.2, r*.1, 1))]
        m.sweep(finer_path(path, fine), WAX, 4+2*fine, (-sin(a), 0, cos(a)))
    lean = (.12*r*sin(seed*3), 0, .12*r*cos(seed*3))
    root = (x, y+.9*h, z)
    tip = add(root, (0, .1*h+.02, 0), mul(lean, 2))
    m.sweep([(root, .0024, .7), (add(root, (0, .05*h+.01, 0), lean), .0026, 1), (tip, .002, 1.3)], "3b2a26", 6, X)
    plainly(m, first)
    return tuple(round(k, 3) for k in tip)


def acorn_cup(m, at, r, deep=.62, color="9a6b42"):
    """The cup of an acorn, standing open. Its scales overlap from the rim to the foot."""
    first = len(m.points)
    h = r*deep*1.5
    rows = [(0, .12), (.08, .4), (.28, .72), (.55, .93), (.82, 1), (1, .97)]
    soft(m, at, [(h*a, r*b, .72) for a, b in rows]+[(h*1.03, r*.88, 1.1), (h*.9, r*.8, .8), (h*.5, r*.68, .6), (h*.42, .001, .6)], color, 22, 2)
    dense = finer(rows, 6)
    for k in range(6):
        t, q = dense[4+k*4]
        n = max(7, round(17*q))
        for i in range(n):
            a = (i+.5*(k % 2))*tau/n
            slope = .9*(1-t)
            out = unit((cos(a), -slope, sin(a)))
            clump(m, add(at, (r*q*cos(a), h*t, r*q*sin(a))), out, unit((cos(a)*.45, 1, sin(a)*.45)), r*.34, r*.235*max(.6, q), (color, "ab7a4c", "8c5f3a")[(i+k) % 3])
    plainly(m, first)


def acorn(m, at, r, way=(0, -1, 0), color="a9793f"):
    """A hanging acorn with its cup on."""
    part = Relief()
    soft(part, O, [(-2.5*r, .001, .9), (-2.42*r, .1*r, .9), (-2.2*r, .4*r, 1), (-1.6*r, .84*r, 1.05), (-.9*r, .95*r, 1), (-.4*r, .9*r, .85)], color, 18, 2)
    plainly(part, 0)
    cup = Relief()
    acorn_cup(cup, O, r*1.1)
    put(part, cup, (0, .12*r, 0), spin(X, pi))
    part.cord([(0, 0, 0), (.1*r, .5*r, 0), (0, 1.1*r, 0)], r*.14, "7a5436", 7, Z)
    way = unit(way)
    turn = spin(cross((0, -1, 0), way), atan2(length(cross((0, -1, 0), way)), -way[1])) if length(cross((0, -1, 0), way)) > 1e-4 else spin(X, 0)
    put(m, part, at, turn)


def ceiling_hook(m, color=OAK):
    """A turned rose and an iron hook, whose bow is .09 below the ceiling."""
    m.profile(O, [(-.034, .012, .7), (-.032, .03, .9), (-.024, .046, 1), (-.012, .058, 1), (-.004, .066, 1.03), (0, .064, .9)], color, 22)
    grained(m, 0, "board", .3)
    first = len(m.points)
    m.sweep(finer_path([((0, -.03, 0), .0065, .9), ((0, -.052, 0), .0065, 1), ((.014, -.066, 0), .0065, 1), ((.014, -.084, 0), .0065, 1), ((0, -.095, 0), .0065, 1), ((-.014, -.086, 0), .006, 1), ((-.015, -.074, 0), .003, 1)], 2), IRON, 7, Z)
    plainly(m, first)


def bee(m, at, size, *turns):
    """Looks along +X, sits on y=0."""
    part = Relief()
    rows = finer([(-1, .02), (-.93, .2), (-.6, .42), (-.2, .5), (.1, .44), (.2, .36), (.34, .42), (.56, .36), (.66, .22), (.76, .3), (.95, .27), (1.05, .02)], 2)

    def coat(p, a, i, c):
        t = rows[i][0]
        c = paint("d99a30") if t > .15 or int((t+1.02)/.21) % 2 else paint("4a3026")
        if .15 < t < .62:
            c = paint("e8c277")
        if t > .66:
            c = paint("4a3026")
        return p, mul(c, .94+.1*sin(a))
    part.sweep([((t, .5, 0), max(q, .02), 1) for t, q in rows], "ffffff", 12, Y, deform=coat, fixed=X)
    for s in (-1, 1):
        blade(part, (.3, .86, .12*s), (-.75, 1.2, .72*s), .3, "d9dcd2", Y, curl=.05, fold=.05, veins=3, rows=6, columns=4, point=.4)
        part.cord([(.98, .66, .1*s), (1.2, .9, .2*s), (1.42, .86, .26*s)], .035, "4a3026", 5, X)
        ball(part, (.92, .58, .2*s), (.075, .1, .06), "2c2224", 8)
        for k in range(3):
            part.cord([(.15+.2*k, .3, .3*s), (.12+.3*k, .3, .55*s), (.05+.38*k, 0, .66*s)], .035, "4a3026", 5, Y)
    clean(part)
    put(m, part, at, *turns, size=size)


# --- On the wall ---------------------------------------------------------------------------

def twin_sconce():
    m = Relief()
    foot, tall, back = .035, .465, -.12

    def across(u):
        """Half the width of an oak leaf: rounded lobes that grow towards the upper third."""
        body = .15*sin(pi*min(1, .05+.93*u**1.12))**.55*(.52+.55*u)
        return max(.004, body*(.78+.24*(abs(cos(pi*(4.25*u-.36)))**.75*2-1.15)*smooth(.02, .2, u)*smooth(1.04, .85, u)))*sqrt(max(.0, 1-max(0, (u-.9)/.1)**2))+.012*smooth(.1, 0, u)

    def carved(u, v):
        s = 2*v-1
        w = across(u)*s
        lobe = 4.25*u-.36
        y = foot+tall*.93*u+.24*abs(w)*smooth(0, .2, u)
        edge = 1-abs(s)**3
        rib = max(0, 1-abs(w)/.0095)
        vein = max(0, cos(tau*(lobe-.02)))**14*smooth(.02, .25, abs(s))*smooth(1, .7, abs(s))*smooth(.06, .16, u)
        z = back+.012+.026*edge**.5+.013*rib**.7*(1-.5*u)+.007*vein+.012*abs(s)**2*sin(pi*u)-.006*max(0, cos(tau*lobe+pi))**3*abs(s)
        return .012*sin(3.2*u-.6)+w, y, z+.02*smooth(.8, 1, u)

    def shade(u, v):
        s = abs(2*v-1)
        w = across(u)*s
        lobe = 4.25*u-.36
        rib = max(0, 1-w/.009)
        vein = max(0, cos(tau*(lobe-.02)))**10*smooth(.03, .2, s)
        c = mix(paint("9a6638"), paint("c08a4c"), .5*u+.35*s)
        return mul(c, .9+.26*rib+.2*vein-.2*smooth(.88, 1, s)-.16*(max(0, 1-abs(w-.013)/.006)))
    first = len(m.points)
    sheet(m, 84, 30, carved, shade, False)
    # Its edge and its flat back.
    n = 85
    for s in (0, 1):
        rim = [carved(i/84, s) for i in range(n)]
        for a, b in zip(rim, rim[1:]):
            q = [m.point(a, paint("8a5a34", .9)), m.point(b, paint("8a5a34", .9)), m.point((b[0], b[1], back), paint("8a5a34", .6)), m.point((a[0], a[1], back), paint("8a5a34", .6))]
            m.faces += [(q[0], q[1], q[2]), (q[0], q[2], q[3])] if s == 0 else [(q[0], q[2], q[1]), (q[0], q[3], q[2])]
    sheet(m, 84, 2, lambda u, v: (carved(u, 1-v)[0], carved(u, 1-v)[1], back), lambda u, v: paint("8a5a34", .7), False)
    grained(m, first, "upright", .37)
    # The stalk comes forward and forks into two arms.
    first = len(m.points)
    stem = (0, .068, -.062)
    m.sweep(finer_path([((-.004, .0, -.1), .009, .8), ((-.004, .006, -.096), .0165, .95), ((-.004, .03, -.088), .014, 1), (stem, .0165, 1), ((.002, .1, -.078), .012, 1.02), ((.004, .135, -.094), .006, 1)], 4), WALNUT, 12, X)
    tips = []
    for s, high, reach, h, seed in ((-1, .176, .158, .105, 1), (1, .15, .162, .135, 2.6)):
        path = [((0, .072, -.066), .0125, .9), ((.035*s, .058, -.03), .0118, 1), ((.085*s, .05, .02), .0108, 1), ((.135*s, .066, .05), .0102, 1.02), ((reach*s, .102, .062), .0098, 1.03), ((reach*s, high+.004, .064), .0105, 1.05)]
        m.sweep(finer_path(path, 6), WALNUT, 11, Y)
        # Knots where twigs were cut, and a tendril that curls back under the arm.
        for t, r in (((.05*s, .066, -.012), .009), ((.118*s, .066, .043), .0085)):
            ball(m, t, (r*1.2, r, r), "8c5f3c", 9)
        c = (.09*s, .024, .03)
        curl = [((.112*s, .054, .036), .0062, 1)]+[((c[0]+s*(.027-.0031*k)*cos(.95-.62*k), c[1]+(.027-.0031*k)*sin(.95-.62*k), c[2]+.0012*k), .0056-.00045*k, 1.02) for k in range(1, 9)]
        m.sweep(finer_path(curl, 3), "8c5f3c", 8, Z)
        blade(m, (.075*s, .053, .012), (.05*s, .108, .052), .02, "7d8f4c", (0, .3, 1), curl=.15, veins=4, rows=10, columns=8)
        at = (reach*s, high, .064)
        acorn_cup(m, at, .043)
        tip = candle(m, add(at, (0, .02, 0)), .0245, h, seed, 5, .85)
        tips.append(tip)
        # Wax that ran over the rim of the cup.
        a = pi/2-.5*s
        m.sweep(finer_path([(add(at, (.026*cos(a), .037, .026*sin(a))), .006, 1.1), (add(at, (.041*cos(a), .042, .041*sin(a))), .0068, 1.15), (add(at, (.0475*cos(a), .028, .0475*sin(a))), .0056, 1.1), (add(at, (.047*cos(a), .012, .047*sin(a))), .0068, 1.1), (add(at, (.045*cos(a), .003, .045*sin(a))), .002, 1.1)], 3), WAX, 8, Y)
    acorn(m, (-.013, .062, -.034), .0125, (-.25, -1, .15))
    acorn(m, (.016, .058, -.032), .0115, (.3, -1, .2))
    m.cord([(-.004, .07, -.06), (-.012, .078, -.044), (-.013, .073, -.034)], .003, "7a5436", 6, X)
    m.cord([(.002, .07, -.06), (.012, .076, -.042), (.015, .069, -.032)], .003, "7a5436", 6, X)
    plainly(m, first)
    hung(m, "twin_sconce", WALL)
    print("twin_sconce wicks", tips)


MOON = (-.012, .293)
MOON_BACK = -.07


def moon_sconce():
    m, g = Relief(), Relief()
    cx, cy = MOON
    R = .207
    # A plate of midnight blue clay. Its rim is a ring of small clouds, with a gap of light inside it.
    first = len(m.points)

    def uneven(p, a, i, c):
        k = 1+.006*sin(3*a)+.004*sin(7*a)
        return (cx+(p[0]-cx)*k, cy+(p[1]-cy)*k, p[2]), mul(c, 1+.05*sin(4*a+i)+.04*sin(9*a-i))
    m.profile((cx, cy, MOON_BACK), [(0, .001, .5), (0, R*.6, .5), (0, R*.966, .55), (.012, R*.955, .7), (.014, .16, .5)], "3f5470", 64, Z, deform=uneven)
    m.profile((cx, cy, MOON_BACK), [(.012, .1695, .6), (.02, .172, .8), (.0265, .1695, 1.12), (.0275, .164, 1.05), (.026, .15, .96), (.025, .12, .92), (.0245, .08, .9), (.0245, .04, .9), (.0245, .001, .9)], "46607f", 64, Z, deform=uneven)
    # The clouds of the rim run into each other.
    def cloudy(q, a):
        puff = abs(sin(11*a+.5*sin(3*a)))**.55
        return .0062*puff*(1+.25*sin(5*a)), puff
    rows = ((.001, .186, .5), (.0005, .1985, .6), (.004, .2, .8), (.012, .2025, .95), (.021, .2005, 1.05), (.0265, .196, 1.12), (.0275, .191, 1.1), (.023, .1865, 1), (.014, .1855, .8))
    rings = []
    for h, d, shade in rows:
        ring = []
        for k in range(220):
            a = k*tau/220
            more, puff = cloudy(d, a)
            q = d+more*(1 if d > .19 else -.35)
            ring.append(m.point((cx+q*cos(a), cy+q*sin(a), MOON_BACK+h*(.72+.5*puff)), paint("bfa67c", shade*(.8+.24*puff))))
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        m.strip(a, b)
    # Rays, scratched in the plate and standing up a little.
    for i in range(22):
        a = i*tau/22+.07
        long = (.03, .018)[i % 2]
        z = MOON_BACK+.0255
        m.sweep([((cx+d*cos(a), cy+d*sin(a), z), s, 1) for d, s in ((.163-long, .0008), (.163-long*.5, .0018), (.1615, .0014))], "c79a4a", 5, Z)
    g.profile((cx, cy, MOON_BACK), [(.013, .166, 1), (.0195, .171, 1), (.0205, .182, 1), (.0195, .191, 1), (.012, .197, 1)][::-1], GLOW, 64, Z)

    # The moon: a crescent that lies between two circles, with a face along its inner curve.
    A0, B0, big, small, off = .6487, 1.134, .165, .11, .085
    part = Relief()

    def edge(b):
        """How far the profile stands out from the inner circle, towards its middle."""
        y = small*sin(b)
        q = .013*exp(-((y-.045)/.016)**2)-.004*exp(-((y-.024)/.009)**2)
        q += .031*(exp(-(abs(y+.002)/.0135)**2.6) if y < -.002 else exp(-((y+.002)/.0195)**2))
        q += .015*exp(-((y+.0275)/.0065)**2)+.0135*exp(-((y+.0405)/.0065)**2)-.004*exp(-((y+.034)/.003)**2)
        return q+.0165*exp(-((y+.064)/.0125)**2)

    def skin(u, s, lift=0.0):
        """A place on the moon: along it from the upper horn, and across it from -1, outside, to 1."""
        a, b = A0+(tau-2*A0)*u, B0+(tau-2*B0)*u
        q = small-edge(b)
        o, i = (big*cos(a), big*sin(a)), (off+q*cos(b), q*sin(b))
        k = .5+.5*sin(s*pi/2)*.35+.325*s
        x, y = o[0]+(i[0]-o[0])*k, o[1]+(i[1]-o[1])*k
        wide = hypot(i[0]-o[0], i[1]-o[1])
        swell = min(.092, .02+.68*wide)*max(0, 1-abs(s)**2.6)**.5
        if s > 0:
            swell += .012*exp(-((y+.024)/.02)**2-((x+.062)/.025)**2)-.007*exp(-((y-.022)/.011)**2-((x+.022)/.02)**2)
        return x, y, -.047+swell+lift

    def glaze(u, v):
        s = 2*v-1
        x, y, z = skin(u, s)
        c = mix(paint("cdb78c"), paint("dccba6"), smooth(-.6, .5, s))
        c = mix(c, paint("c4705c"), .6*exp(-((y+.026)/.021)**2-((x+.066)/.025)**2))
        c = mix(c, paint("b5654f"), .55*exp(-((y+.034)/.011)**2)*smooth(.86, .97, s))
        return mul(c, .8+.25*max(0, 1-abs(s)**4)+.03*sin(17*u+3*s))
    sheet(part, 120, 26, lambda u, v: skin(u, 1-2*v), lambda u, v: glaze(u, 1-v), False)
    # Craters on the back of its head, a closed eye with lashes, a brow and a smile.

    def find(x, y):
        """Where on the moon this point is, by search."""
        best = min(((hypot(skin(u/90, s/20)[0]-x, skin(u/90, s/20)[1]-y), u/90, s/20) for u in range(8, 82) for s in range(-19, 20)))
        return best[1:]

    def on(x, y, lift=.0):
        u, s = find(x, y)
        return x, y, skin(u, s)[2]+lift
    for x, y, r in ((-.135, .03, .011), (-.118, -.058, .0135), (-.078, .098, .009), (-.052, -.122, .0105), (-.14, -.012, .006), (.012, -.142, .007)):
        rings = [[on(x+r*k*cos(a), y+r*k*sin(a), lift) for a in (i*tau/16 for i in range(16))] for k, lift in ((.5, .0008), (.8, .0012), (1.0, .0032), (1.22, .0025), (1.4, -.001))]
        patch(part, rings, "bfa777", (.82, .86, 1.12, 1.12, 1.0), Z)
    lid = [(-.079+.047*t, .0165-.0175*sin(pi*(.08+.84*t))+.006*t) for t in (i/9 for i in range(10))]
    rings = [[on(-.056+.021*k*cos(a), .0135+.0125*k*sin(a), .0055*(1-k*k)-.0005) for a in (i*tau/20 for i in range(20))] for k in (.2, .5, .75, .92, 1.05)]
    patch(part, rings, "d6c096", (1.04, 1.03, 1, .95, .88), Z)
    part.sweep([(on(x, y, .0045), .0009+.0022*sin(pi*(.1+.8*i/9)), 1) for i, (x, y) in enumerate(lid)], "5b3d38", 7, Z)
    for i in (1, 3, 5, 7):
        x, y = lid[i]
        part.sweep([(on(x, y, .0045), .0018, 1), (on(x-.004+.0011*i, y-.0065, .0055), .0014, 1), (on(x-.008+.0019*i, y-.0115, .0065), .0006, 1)], "5b3d38", 5, Z)
    part.sweep([(on(-.083+.046*t, .0385+.011*sin(pi*t*.9), .0015), .0008+.0024*sin(pi*(.1+.8*t)), 1) for t in (i/7 for i in range(8))], "a5835a", 7, Z)
    part.sweep([(on(-.032+.034*t, -.0345-.0075*sin(pi*(1-t)*.62)+.011*(1-t)**2, .0012), .0006+.0015*sin(pi*(.12+.8*t)), 1) for t in (i/8 for i in range(9))], "7c4038", 6, Z)
    ball(part, on(-.034, -.0262, .0005), (.0022, .0022, .0016), "9c5a4a", 7)

    # The nightcap covers the upper horn and falls to the side, with a rolled band and a woolen bobble.
    cap = finer([(-.032, .139, -.004, .044, .85), (-.006, .15, -.002, .0465, 1), (.028, .154, .002, .0435, 1), (.066, .146, .008, .0375, 1), (.105, .124, .012, .0315, 1), (.137, .091, .014, .0255, 1), (.158, .053, .014, .019, 1), (.168, .02, .014, .0125, 1), (.17, -.002, .014, .006, .9)], 5)
    first = len(part.points)

    def knit(p, a, i, c):
        t = i/(len(cap)-1)
        x, y, z = cap[i][:3]
        d = sub(p, (x, y, z))
        k = 1+.05*sin(3*a+9*t)*smooth(.15, .4, t)
        band = (t*7.2) % 1
        tint = mix(paint("a8493f"), paint("d9c193"), smooth(.62, .68, band)*smooth(.99, .93, band))
        return (x+d[0]*k, y+d[1]*k, max(-.043, z+d[2]*k*.82)), mul(tint, c[0]*(1+.07*sin(a*2+14*t)))
    part.sweep([((x, y, z), r, s) for x, y, z, r, s in cap], "ffffff", 22, Z, deform=knit)
    c0, way = cap[1][:3], unit(sub(cap[3][:3], cap[0][:3]))
    side = unit(cross(Z, way))
    for j in range(2):
        hoop(part, [(add(c0, mul(way, (j-.5)*.013), mul(side, .0445*cos(a)), (0, 0, max(-.036, .04*sin(a)))), .0088*(1+.1*sin(11*a+pi*j)), .97+.09*sin(11*a+pi*j)) for a in (i*tau/44 for i in range(44))], "d9c193", 8, way)
    end = cap[-1][:3]
    for i in range(46):
        y = 1-2*(i+.5)/46
        q = sqrt(1-y*y)
        out = (q*cos(i*GOLDEN), y, q*sin(i*GOLDEN))
        clump(part, add(end, (0, -.012, 0), mul(out, .0125)), out, unit(add(out, (0, -.35, 0))), .0125, .0066, ("dcc79c", "cfb888", "e2cfa8")[i % 3])
    plainly(part, first)
    put(m, part, (cx-.004, cy-.004, 0), spin(Z, .16))

    # Stars are pierced through the plate, in the hollow of the moon and around its back.
    for x, y, r, t in ((.082, .0, .021, .2), (.052, -.052, .0125, -.3), (.112, -.055, .0135, .5), (.05, .046, .0115, .1), (.128, .028, .0095, .4), (.09, -.098, .0085, 0)):
        z = MOON_BACK+.0262
        outline = [(cx+x+a, cy+y+b) for a, b in star(r, .48, 5, t)]
        shaped(g, outline, z-.004, z+.0008, GLOW, .0006, both=False)
        ring = [(cx+x+a, cy+y+b) for a, b in star(r*1.16, .5, 5, t)]
        hoop(m, [((a, b, z), .0019, 1) for a, b in ring[::2]], "c79a4a", 6, Z)
    for x, y in ((.1, -.028), (.066, .022), (.075, -.077), (.13, -.012), (.03, -.082), (-.02, .164), (-.075, .15)):
        spot(g, (cx+x, cy+y, MOON_BACK+.0262), Z, .0032, lift=.001)

    # Two small stars hang from the rim.
    for x, y, r, t in ((-.082, .044, .034, .12), (.052, .0365, .0365, -.1)):
        top = cy-sqrt(R*R-(x-cx)**2)+.012
        z = MOON_BACK+.018
        frame_ = star(r, .52, 5, t)
        shaped(m, [(x+a, y+b) for a, b in frame_], z-.006, z+.004, "b98d45", .003)
        inner = [(x+a*.7, y+b*.7) for a, b in frame_]
        shaped(g, inner, z+.002, z+.0058, GLOW, .0008, .002, both=False)
        hoop(m, [((a, b, z+.0055), .0026, 1.05) for a, b in inner[::2]], "cda259", 6, Z)
        for i in range(5):
            a = t+i*tau/5
            m.sweep([((x, y, z+.0078), .0024, 1), ((x+r*.4*sin(a), y+r*.4*cos(a), z+.0072), .0018, 1), ((x+r*.72*sin(a), y+r*.72*cos(a), z+.005), .0012, 1)], "cda259", 5, Z)
        q = (x+r*.96*sin(t), y+r*.96*cos(t), z)
        hoop(m, [((q[0]+.0042*cos(a), q[1]+.003+.0042*sin(a), z), .0014, 1) for a in (i*tau/12 for i in range(12))], IRON, 5, Z)
        m.cord([(q[0], q[1]+.006, z), (x, (top+y+r)/2+.002, z+.001), (x, top, z+.004)], .0015, "e0cda4", 5, X)
    clean(m)
    hung(m, "moon_sconce", WALL)
    clean(g)
    save(g, "moon_sconce_pane")


# --- From the ceiling ----------------------------------------------------------------------

def star_lantern():
    m, g = Relief(), Relief()
    ceiling_hook(m)
    middle = (0, -.7, 0)
    ways = [Y]+[(2/sqrt(5)*cos(k*tau/5+.3), 1/sqrt(5), 2/sqrt(5)*sin(k*tau/5+.3)) for k in range(5)]
    ways += [(2/sqrt(5)*cos(k*tau/5+.3+pi/5), -1/sqrt(5), 2/sqrt(5)*sin(k*tau/5+.3+pi/5)) for k in range(5)]+[(0, -1, 0)]
    tips = (.225, .325, .285, .33, .3, .315, .29, .335, .3, .325, .28, .3)
    dyes = ("b0584a", "c2934a", "5f7f86", "b0584a", "7c8a55", "c2934a", "7c8a55", "b0584a", "c2934a", "5f7f86", "b0584a", "5f7f86")
    cream = "a49270"
    core = .142
    first = len(m.points)
    seams = set()
    for k, way in enumerate(ways):
        near = [q for q in ways if .4 < sum(a*b for a, b in zip(q, way)) < .9]
        side, over, _ = frame(way)
        near.sort(key=lambda q: atan2(sum(a*b for a, b in zip(q, over)), sum(a*b for a, b in zip(q, side))))
        base = [mul(unit(add(way, near[i], near[(i+1) % 5])), core) for i in range(5)]
        sway = mul(add(mul(side, sin(2.3*k)), mul(over, cos(1.7*k))), .012*(0 < k < 11))
        tip = add(mul(way, tips[k]), sway)
        for i in range(5):
            a, b = base[i-1], base[i]
            out = unit(cross(sub(b, a), sub(tip, a)))
            tall = length(sub(tip, mul(add(a, b), .5)))
            half = length(sub(b, a))/2
            # The paper of each side gives a little between its folds.

            def on(s, t, lift, a=a, b=b, tip=tip, out=out):
                low = add(mul(a, (1-s)/2), mul(b, (1+s)/2))
                hollow = -.005*(1-s*s)*sin(pi*min(1, t*1.05))
                return add(middle, mul(low, 1-t), mul(tip, t), mul(out, lift+hollow))
            sheet(g, 6, 4, lambda u, v: on((2*v-1)*.97, .03+.93*u, -.0008), lambda u, v: paint(GLOW), False)

            def leaf(s0, s1, t0, t1, color, lift=.0024, rows=1, columns=1):
                """A bit of paper between two shares across, which may depend on the height, and two up."""
                sheet(m, rows, columns, lambda u, v: on(s0(t0+(t1-t0)*u)*(1-v)+s1(t0+(t1-t0)*u)*v, t0+(t1-t0)*u, lift), color, False)
            rim = .0085

            def inside(t):
                return max(0, 1-rim/max(half*(1-t), 1e-4))
            foot, bar = .235+.02*sin(3*i+k), .55
            tint = paint(dyes[k])
            pale = mul(paint(cream), 1+.06*sin(5*i+2*k))
            for s in (-1, 1):
                leaf(lambda t, s=s: -1 if s < 0 else inside(t), lambda t, s=s: -inside(t) if s < 0 else 1, foot, .9, lambda u, v: pale, rows=4)
            leaf(lambda t: -1, lambda t: 1, .86, .995, lambda u, v: mix(tint, pale, .3*(1-u)), .0028, 2, 2)
            leaf(lambda t: -1, lambda t: 1, 0, foot, lambda u, v: mul(tint, .82+.22*u), .0024, 3, 4)
            leaf(lambda t: -1, lambda t: 1, foot-.012, foot+.022, lambda u, v: pale, .0038, 1, 4)
            # A pointed bridge halfway, cut like a leaf.
            leaf(lambda t: -inside(t)*1.02, lambda t: inside(t)*1.02, bar-.018, bar+.018, lambda u, v: pale, .002, 1, 2)
            spine = [(0, foot), (.0, bar)]
            m.sweep([(on(0, foot+(bar-foot)*t, .001), .001+.003*sin(pi*t), 1) for t in (0, .2, .4, .6, .8, 1)], cream, 4, out)
            # Holes that a needle has made.
            for s, t, r in ((-.56, .1, .0052), (0, .125, .0075), (.56, .1, .0052), (-.28, .05, .0032), (.28, .05, .0032), (-.3, .175, .0034), (.3, .175, .0034)):
                spot(g, on(s, t, .0034), out, r, lift=.0006, n=8, points=5 if r > .007 else 0)
            m.sweep([(add(middle, mul(a, 1.004)), .0034, 1), (add(middle, mul(a, .5), mul(tip, .5)), .0031, 1.06), (add(middle, tip), .0022, 1.1)], "ae9e7c", 6, out)
            key = tuple(round(v, 3) for v in mul(add(a, b), .5))
            if key not in seams:
                seams.add(key)
                m.sweep([(add(middle, a), .0026, .8), (add(middle, b), .0026, .8)], "87704b", 5, out)
        ball(m, add(middle, tip), (.0048, .0048, .0048), "ae9e7c", 8)
    # The cord goes in at the upper point, under a turned bead and a knot.
    top = middle[1]+tips[0]
    twist(m, [(0, -.09, 0), (.002, -.25, .001), (0, top-.012, 0)], .0075)
    m.profile((0, top-.03, 0), [(0, .021, .75), (.004, .024, .95), (.014, .018, 1), (.022, .012, 1.05), (.024, .006, 1)], "a5713f", 18)
    soft(m, (0, top-.004, 0), [(0, .006, .7), (.004, .015, .9), (.018, .0225, 1), (.032, .0155, 1.04), (.036, .006, .9)], "b0584a", 20, 3)
    soft(m, (0, top+.033, 0), [(0, .006, .8), (.003, .011, 1), (.011, .0145, 1), (.019, .01, 1.05), (.022, .005, .9)], PALE, 18, 3)
    ball(m, (0, top+.062, 0), (.0115, .009, .0115), ROPE, 12)
    wound(m, (0, -.112, 0), Y, .0095, .0042, 5)
    plainly(m, first)
    hung(m, "star_lantern", UP)
    clean(g)
    save(g, "star_lantern_pane")


CUPS = (  # Height of the mouth, size, form, glaze, inside of the pattern, what is painted on it.
    (-.80, 1.0, "round", "6f8fa6", "violet"), (-.745, .95, "tulip", "d3bd92", "rose"), (-.835, 1.04, "straight", "b5706a", "clover"),
    (-.765, .97, "round", "d0b98c", "bluebell"), (-.815, 1.0, "tulip", "7f9a92", "primrose"))
CUP_FORMS = {"round": ((0, .5), (.06, .56), (.16, .7), (.34, .88), (.58, .97), (.82, 1.0), (1, 1.05)),
             "tulip": ((0, .48), (.07, .52), (.18, .66), (.38, .82), (.6, .84), (.82, .9), (1, 1.08)),
             "straight": ((0, .62), (.06, .7), (.14, .83), (.34, .9), (.58, .93), (.82, .96), (1, 1.0))}
RING, RING_Y = .322, -.45


def teacup_chandelier():
    m, g = Relief(), Relief()
    ceiling_hook(m)
    first = len(m.points)
    # Three rods of willow, bent around each other.
    for k in range(3):
        hoop(m, [(((RING+.0115*cos(4*a+k*tau/3))*cos(a), RING_Y+.0115*sin(4*a+k*tau/3)+.006*sin(2*a+1), (RING+.0115*cos(4*a+k*tau/3))*sin(a)), .0108+.001*sin(5*a+k), .95+.06*sin(9*a+k)) for a in (i*tau/60 for i in range(60))],
             (WILLOW, WILLOW_DARK, "a87f45")[k], 6)

    def ring(a, dy=0.0, d=0.0):
        return (RING+d)*cos(a), RING_Y+.006*sin(2*a+1)+dy, (RING+d)*sin(a)
    for i in range(3):
        a = i*tau/3+.5
        twist(m, [(.006*cos(a), -.092, .006*sin(a)), add(ring(a), (0, .012, 0))], .008)
        wound(m, ring(a), (-sin(a), 0, cos(a)), .0265, .0066, 4)
    wound(m, (0, -.125, 0), Y, .0135, .005, 5)
    # Leaves and buds of the willow itself still sit on the ring.
    for i in range(20):
        a = i*tau/20+.13*sin(4*i)
        s = (-1)**i
        way = unit((s*.7*cos(a)-.8*sin(a), .25+.2*sin(3*i), s*.7*sin(a)+.8*cos(a)))
        p = ring(a, .01, .012*s)
        blade(m, p, add(p, mul(way, .062+.012*sin(5*i))), .0105, ("7f9358", "8fa266", "6f854c")[i % 3], Y, curl=.12, veins=0, rows=5, columns=2, point=1.3)

    tint = {"violet": ("7a5f96", "5f7a4a"), "rose": ("ad5450", "6c8450"), "clover": ("ecd9b4", "4f6a40"), "bluebell": ("5f78a8", "64804c"), "primrose": ("ead08a", "4f6d48")}
    for i, (mouth, size, form, glaze, paintwork) in enumerate(CUPS):
        a = pi/2+i*tau/5
        r, h = .076*size, .112*size
        rows = CUP_FORMS[form]
        part, glow = Relief(), Relief()
        dense = finer(rows, 1)

        def wide(t):
            for (t0, r0), (t1, r1) in zip(dense, dense[1:]):
                if t <= t1:
                    return r*(r0+(r1-r0)*(t-t0)/max(t1-t0, 1e-6))
            return r*dense[-1][1]

        def on(b, t, lift=0.0):
            q = wide(t)+lift
            return q*cos(b), .012+h*t, q*sin(b)

        def brushed(p, b, k, c, glaze=glaze, i=i):
            t = (p[1]-.012)/h
            c = mul(paint(glaze), c[0])
            if k < len(dense) and (.88 < t < .93 or t < .07):
                c = mix(c, paint("a9793f"), .75)
            return p, mul(c, 1+.03*sin(3*b+i)+.02*sin(8*t+5*b))
        # Upright, the cup stands in its saucer. All of it is turned over at the end.
        part.profile(O, [(.012+h*t, r*q, .95+.1*t) for t, q in dense]+[(.012+h*1.02, r*dense[-1][1]-.002, 1.12), (.012+h*1.0, r*dense[-1][1]-.0055, 1.05), (.012+h*.8, r*.9, .7), (.012+h*.4, r*.75, .55), (.012+h*.3, .001, .5)], "ffffff", 26, deform=brushed)
        wave = 8 if form == "tulip" else 0

        def fluted(p, b, k, c, glaze=glaze, wave=wave):
            q = hypot(p[0], p[2])/(r*1.32)
            c = mul(paint(glaze), c[0])
            if .84 < q < .92:
                c = mix(c, paint("a9793f"), .7)
            k = 1+.022*cos(wave*b)*smooth(.6, 1, q)*(wave > 0)
            return (p[0]*k, p[1], p[2]*k), c
        soft(part, O, [(-.003, .001, .6), (-.003, r*.5, .7), (-.006, r*.54, .8), (-.003, r*.6, .85), (.002, r*.8, .92), (.012, r*1.12, .96), (.022, r*1.3, 1.04), (.0245, r*1.315, 1.12), (.0245, r*1.28, 1.1), (.016, r*1.08, 1), (.0085, r*.8, .9), (.0085, r*.45, .8)], "ffffff", 32, 1, deform=fluted)
        # Its handle.
        b0 = (-.9, .5, -2.3, 2.5, .2)[i]
        path = [on(b0, .84, -.002), on(b0, .92, .02), on(b0, .74, .042), on(b0, .46, .04), on(b0, .27, .018), on(b0, .24, -.003)]
        part.sweep([(p, .0056-.0008*sin(pi*j/15)+.0018*(j in (0, 15)), 1.02) for j, p in enumerate(bend(path, 3))], glaze, 7, (-sin(b0), 0, cos(b0)))
        # What is painted on it stands up a little, like thick glaze.
        bloom_, green = tint[paintwork]
        for b in (b0+pi*.62, b0+pi*1.38):
            def brush(line, color, w=.0022):
                part.sweep([(on(b+x/r, y, .0006), max(.0005, w*(sin(pi*(.08+.86*j/(len(line)-1))))), 1) for j, (x, y) in enumerate(line)], color, 3, (cos(b), 0, sin(b)))

            def petal(x, y, turn, long, broad, color):
                pts = [[on(b+(x+k*(long*(.5+.5*cos(q))*cos(turn)-broad*sin(q)*sin(turn)))/r, y+k*(long*(.5+.5*cos(q))*sin(turn)+broad*sin(q)*cos(turn))/h, lift) for q in (j*tau/7 for j in range(7))] for k, lift in ((.6, .0016), (1, -.0004))]
                patch(part, pts, color, (1.04, .9), (cos(b), 0, sin(b)))
            brush([(-.022, .26), (-.012, .4), (.0, .5), (.014, .56), (.026, .55)], green)
            brush([(-.006, .46), (-.012, .58), (-.022, .66)], green, .0018)
            for x, y, turn, long in ((-.017, .33, 2.6, .017), (-.012, .4, -.3, .018), (.006, .52, -1.0, .017), (.014, .55, 1.3, .013), (-.01, .54, .6, .013)):
                petal(x, y, turn, long, .0042, green)
            for x, y, s in ((.027, .55, 1.0), (-.024, .69, .85)):
                count = {"violet": 5, "rose": 6, "clover": 7, "bluebell": 4, "primrose": 5}[paintwork]
                for j in range(count):
                    petal(x, y, j*tau/count+.3, .0105*s, .0048*s, bloom_)
                p = on(b+x/r, y, .0012)
                clump(part, p, (cos(b), 0, sin(b)), (cos(b), 0, sin(b)), .0034*s, .0026*s, "c9963e" if paintwork != "primrose" else "b9702e")
        # The light: a low dome in the mouth, a bright line inside the rim and a row of pin holes above it.
        edge = r*dense[-1][1]
        glow.profile(O, [(.012+h*.86, edge*.86, 1), (.012+h*1.0, edge-.007, 1), (.012+h*1.055, edge-.008, 1), (.012+h*1.07, edge*.8, 1), (.012+h*1.12, edge*.5, 1), (.012+h*1.15, edge*.2, 1), (.012+h*1.155, .001, 1)], GLOW, 32)
        for j in range(14):
            b = j*tau/14+.2
            if min((b-b0) % tau, (b0-b) % tau) < .24:
                continue
            spot(glow, on(b, .82), (cos(b), -.05, sin(b)), .0042 if j % 2 else .0058, lift=.0012, n=8)
        # A wire guard, bent like petals, keeps fingers off it.
        for j in range(3):
            b = j*pi/3
            part.sweep([((edge*.93*sin(q)*cos(b), .012+h*(1.0+.2*cos(q)), edge*.93*sin(q)*sin(b)), .0018, 1) for q in (pi*(e/8-.5) for e in range(9))], "7b6a55", 4, (-sin(b), 0, cos(b)))
        hoop(part, [((edge*.5*cos(b), .012+h*1.175, edge*.5*sin(b)), .0016, 1) for b in (j*tau/16 for j in range(16))], "7b6a55", 4)
        x, _, z = ring(a)
        lean = spin((-sin(a), 0, cos(a)), .05*(-1)**i)
        top = mouth+h+.012
        for into, bit in ((m, part), (g, glow)):
            put(into, bit, (x, top, z), spin(X, pi), lean)
        y = top
        twist(m, [(x, ring(a)[1], z), (x+.001, (ring(a)[1]+y)/2, z), (x, y+.004, z)], .0068)
        wound(m, ring(a), (-sin(a), 0, cos(a)), .0265, .0066, 3)
        soft(m, (x, y+.001, z), [(0, .008, .7), (.003, .014, .95), (.012, .0185, 1), (.021, .0125, 1.05), (.024, .005, .9)], ("a5713f", "b0584a", "8a6a42", "5f7f86", "a5713f")[i], 14, 2)
        ball(m, (x, y+.03, z), (.009, .0075, .009), ROPE, 7)
    # Three spoons hang in between, the longest from the middle.
    twist(m, [(0, -.12, 0), (.001, -.4, 0), (0, -.735, 0)], .0062)
    ball(m, (0, -.66, 0), (.017, .015, .017), "5f7f86", 10)
    ball(m, (0, -.692, 0), (.0125, .011, .0125), "b0584a", 10)
    for x, y, z, turn, size in ((0, -.735, 0, .5, 1.25), (*ring(pi/2+.5*tau/5, -.09), .9, .95), (*ring(pi/2+2.5*tau/5, -.075), -.4, 1.0), (*ring(pi/2+3.5*tau/5, -.1), .2, .9)):
        if x or z:
            a = atan2(z, x)
            m.cord([ring(a, -.01), (x, y+.03, z), (x, y, z)], .0028, ROPE, 6, X)
            wound(m, ring(a), (-sin(a), 0, cos(a)), .0265, .0045, 2)
        spoon(m, (x, y, z), size, turn)
    clean(m, first)
    hung(m, "teacup_chandelier", UP)
    clean(g)
    save(g, "teacup_chandelier_pane")


def spoon(m, at, size, turn):
    """A pewter teaspoon that hangs by a hole in its handle."""
    part = Relief()

    def form(u, v):
        s = 2*v-1
        y = -.17*u
        bowl = smooth(.62, .72, u)
        w = .0068*(1-.55*smooth(.05, .45, u))*(1-bowl)+.0195*sin(pi*min(1, max(0, (u-.62)/.38))**.85)**.6*bowl+.0008
        z = .008*sin(pi*u*1.1)-bowl*.011*(1-s*s)*sin(pi*min(1, max(0, (u-.62)/.38)))+.0024*(1-s*s)*(1-bowl)
        return w*s, y+.004*(1-s*s)*(u < .02), z
    sheet(part, 15, 4, lambda u, v: form(u, v), lambda u, v: paint(PEWTER, .86+.2*abs(2*v-1)), False, back=.0026)
    hoop(part, [((.0052*cos(a), .003+.0052*sin(a), 0), .0017, 1) for a in (i*tau/14 for i in range(14))], PEWTER, 6, Z)
    for y, r in ((-.02, .0034), (-.029, .0026)):
        ball(part, (0, y, .0035), (r, r*1.3, .0022), "a5a7a8", 8)
    put(m, part, at, spin(Y, turn), size=size)


def hop(m, at, size, way=(0, -1, 0), seed=0):
    """A dried hop: papery scales that overlap around a small cone."""
    part = Relief()
    clump(part, (0, -.5, 0), X, (0, -1, 0), .5, .33, "7d8648")
    for k in range(4):
        t = k/3
        q = .5*sin(pi*(.2+.66*t))**.8
        for j in range(5):
            a = (j+.5*(k % 2))*tau/5+seed
            out = (cos(a), .1, sin(a))
            clump(part, (q*.75*cos(a), -.88*t-.08, q*.75*sin(a)), out, unit((.42*cos(a), -1, .42*sin(a))), .52, .3*(1-.3*t), ("9aa05a", "a9ab66", "8b9450")[(j+k) % 3])
    clump(part, (0, 0, 0), X, (0, 1, 0), .34, .05, "7c7a48")
    way = unit(way)
    axis = cross((0, -1, 0), way)
    turn = spin(axis, atan2(length(axis), -way[1])) if length(axis) > 1e-3 else spin(X, 0)
    put(m, part, at, turn, size=size)


def candle_wheel():
    m = Relief()
    ceiling_hook(m, WALNUT)
    y = -.735
    outer, inner = .435, .358
    # The rim, of four bent felloes, inside an iron tyre.
    for k in range(4):
        first = len(m.points)
        a0, a1 = k*pi/2+.012+.39, (k+1)*pi/2-.012+.39
        rings = []
        for i in range(17):
            a = a0+(a1-a0)*i/16
            end = .9 if i in (0, 16) else 1
            worn = .003*sin(5*a+k)
            ring = []
            for r, h, s in ((inner+.008, -.03, .7), (inner, -.022, .8), (inner, 0, .88), (inner, .02, .95), (inner+.008, .028, 1.08), ((inner+outer)/2, .0295, 1.03), (outer-.008, .028, 1.06), (outer, .02, .95), (outer, -.022, .8), (outer-.008, -.03, .72), ((inner+outer)/2, -.031, .7)):
                q = (inner+outer)/2+(r-(inner+outer)/2)*end+worn*(r < .4)
                ring.append(m.point((q*cos(a), y+h*end+.002*sin(7*a), q*sin(a)), paint(("a26d40", "94623a", "ad7748", "9b683d")[k], s*(1+.05*sin(23*a)))))
            rings.append(ring)
        for a, b in zip(rings, rings[1:]):
            m.strip(b, a)
        m.cap(rings[0])
        m.cap(rings[-1][::-1])
        grained(m, first, ("board", "lengthwise")[k % 2], .21*k)
    first = len(m.points)
    band(m, (0, y, 0), [(-.0235, outer-.004, .6), (-.023, outer+.007, .8), (-.018, outer+.0095, 1), (.016, outer+.0095, 1.05), (.021, outer+.007, 1.12), (.0215, outer-.004, .9)], IRON, 72, lambda p, a, i, c: (p, mix(mul(c, 1+.06*sin(9*a)), paint("8a5640"), .35*max(0, sin(5*a+1)*sin(11*a)))))
    for i in range(12):
        a = i*tau/12+.1
        clump(m, ((outer+.0095)*cos(a), y-.001, (outer+.0095)*sin(a)), (cos(a), 0, sin(a)), (cos(a), 0, sin(a)), .006, .007, "6d6872")
    plainly(m, first)
    # Spokes and the hub.
    for i in range(8):
        a = i*pi/4
        c, s = cos(a), sin(a)
        turned(m, (.06*c, y-.004, .06*s), ((inner+.012)*c, y-.002, (inner+.012)*s), .0185, ("a87345", "9c693f")[i % 2], [(0, .95, .85), (.25, .9, 1), (.6, .7, 1), (.84, .84, 1.03), (.9, 1.04, 1.06), (1, .8, .9)], .13*i, 8, "board" if abs(c) > .5 else "lengthwise")
    first = len(m.points)
    soft(m, (0, y, 0), [(-.115, .001, .6), (-.113, .012, .75), (-.104, .019, .95), (-.093, .016, .9), (-.085, .024, .9), (-.074, .046, .95), (-.055, .058, 1), (-.04, .06, 1), (0, .07, 1), (.038, .062, 1.02), (.052, .055, 1.05), (.06, .045, 1.05), (.063, .03, .95), (.06, .001, .8)], "9b683d", 24, 1)
    grained(m, first, "upright", .4)
    first = len(m.points)
    for h, r in ((-.047, .0605), (.036, .0635)):
        m.profile((0, y+h, 0), [(-.0085, r-.003, .7), (-.008, r+.003, .9), (.007, r+.003, 1.08), (.008, r-.003, .9)], IRON, 30)
    # Four ropes, knotted under the rim, meet in an iron ring.
    hoop(m, [((.0, -.112+.02*sin(a), .02*cos(a)), .0055, 1) for a in (i*tau/22 for i in range(22))], IRON, 8, X)
    for i in range(4):
        a = i*pi/2+pi/8+pi/4
        c, s = cos(a), sin(a)
        mid = (inner+outer)/2
        p, q = (mid*c, y+.03, mid*s), (.008*c, -.128, .008*s)
        twist(m, bend([(mid*c, y-.036, mid*s), p, add(mul(p, .5), mul(q, .5), (.004*c, -.008, .004*s)), q], 5), .0105, turns=15)
        for h, r in ((-.036, .0165), (-.047, .0145)):
            hoop(m, [((mid*c+r*cos(b), y+h+.004*sin(b+i), mid*s+r*sin(b)), .008, .95+.08*sin(3*b)) for b in (j*tau/13 for j in range(13))], ROPE, 5)
        for j in range(5):
            b = j*tau/5
            m.sweep([((mid*c+.006*cos(b), y-.05, mid*s+.006*sin(b)), .005, .9), ((mid*c+.011*cos(b), y-.07, mid*s+.011*sin(b)), .0055, 1), ((mid*c+.014*cos(b+.2), y-.086-.004*sin(3*j), mid*s+.014*sin(b+.2)), .002, 1.1)], ROPE, 5, X)
        hoop(m, [((mid*c+.0145*cos(b), y+.031, mid*s+.0145*sin(b)), .0045, .8) for b in (j*tau/12 for j in range(12))], "6b4630", 4)
    wound(m, (0, -.15, 0), Y, .0175, .0052, 5)
    # Eight clay cups, no two the same, each with a stub of candle.
    tips = []
    clays = ("a8623f", "b5774c", "9a5a42", "ad6d48")
    for i in range(8):
        a = i*pi/4+.0
        mid = (inner+outer)/2-.002
        at = (mid*cos(a), y+.0285, mid*sin(a))
        r = .034+.003*sin(2.1*i)
        kind = i % 3

        def thrown(p, b, k, c, i=i):
            return p, mul(c, 1+.06*sin(2*b+i)+.05*sin(900*p[1]))
        rows = ([(0, .62, .7), (.004, .74, .9), (.014, .9, 1), (.026, 1, 1), (.036, 1.02, 1.05), (.04, .97, 1.14), (.037, .86, .9), (.02, .8, .7), (.018, .001, .6)],
                [(0, .72, .7), (.003, .84, .9), (.012, .8, .95), (.024, .84, 1), (.032, .98, 1.05), (.037, 1.06, 1.12), (.0375, .98, 1.14), (.032, .84, .9), (.018, .78, .7), (.016, .001, .6)],
                [(0, .8, .7), (.003, .92, .9), (.01, 1.04, 1), (.02, 1.06, 1), (.03, .98, 1.02), (.036, .92, 1.12), (.0355, .84, 1), (.02, .8, .7), (.018, .001, .6)])[kind]
        soft(m, at, [(h, r*q, s) for h, q, s in rows], clays[i % 4], 16, 1, deform=thrown)
        hoop(m, [((at[0]+r*(1.03 if kind != 1 else .87)*cos(b), at[1]+.022, at[2]+r*(1.03 if kind != 1 else .87)*sin(b)), .0024, 1) for b in (j*tau/20 for j in range(20))], ("d0b98c", "6f8a8c")[i % 2], 4)
        tips.append(candle(m, add(at, (0, .017, 0)), r*.68, .062+.022*sin(1.9*i+1)+.012*(i % 2), i*1.3, 2+i % 2, .6, 1))
    # Dried hops are wound round part of the rim.
    vine, start, stop = [], -.35, 2.75
    for i in range(65):
        t = i/64
        a = start+(stop-start)*t
        b = 10*tau*t/1.6
        vine.append((((inner+outer)/2+.052*cos(b))*cos(a)) and ((((inner+outer)/2+.057*cos(b))*cos(a), y+.043*sin(b), ((inner+outer)/2+.057*cos(b))*sin(a)), .0036-.0014*t, 1))
    m.sweep(vine, "8a7a45", 5, Y)
    for i in range(27):
        a = start+(stop-start)*(i+.5)/27
        near = min(abs((a-k*pi/4+pi/8) % (pi/4)-pi/8) for k in range(1))
        out = 1 if i % 3 else -1
        d = (inner+outer)/2+out*.05
        p = (d*cos(a), y+(.012 if i % 2 else -.02), d*sin(a))
        if i % 9 != 4:
            hop(m, add(p, (0, -.008, 0)), .034+.006*sin(3*i), unit((out*.35*cos(a), -1, out*.35*sin(a))), i)
        if i % 2 == 0:
            way = unit((out*cos(a)-.5*sin(a), .15*sin(i), out*sin(a)+.5*cos(a)))
            root = add(p, (0, .012, 0))
            for turn, long in ((0, .05), (.8, .036), (-.8, .036)):
                w = spin(Y, turn)(way)
                blade(m, root, add(root, mul(w, long)), .0135, ("7e8a4c", "8d9656")[i % 4 // 2], Y, curl=.16, veins=0, rows=4, columns=2, point=1.2)
    plainly(m, first)
    hung(m, "candle_wheel", UP)
    print("candle_wheel wicks", tips)


# --- On the table and on the floor ---------------------------------------------------------

def toadstool_lamp():
    m, g = Relief(), Relief()
    # A turned foot with a groove, and a stalk that swells above it.
    soft(m, O, [(0, .001, .5), (0, .09, .55), (.003, .099, .8), (.012, .104, .97), (.022, .1, 1.05), (.027, .091, 1.05), (.029, .084, .8), (.031, .082, .85), (.036, .078, 1.03), (.041, .066, 1.05), (.043, .05, .95)], "8d5c38", 40, 2)
    grained(m, 0, "board", .3)
    first = len(m.points)
    stalk = [(.038, .042, .75), (.046, .0475, .92), (.062, .05, 1), (.082, .044, 1.02), (.12, .034, 1.02), (.17, .029, 1.03), (.22, .0275, 1), (.26, .029, .9), (.3, .031, .7)]

    def bend_(p, a, i, c):
        return (p[0]+.008*sin(p[1]*9), p[1], p[2]), mul(c, 1+.035*sin(7*a+20*p[1]))
    soft(m, O, stalk, "cfb588", 28, 4, deform=bend_)
    plainly(m, first)
    first = len(m.points)
    # Rings of warts at its foot, as on a real fly agaric.
    for k, (y, r) in enumerate(((.053, .0478), (.0655, .0492), (.078, .0458))):
        hoop(m, [((.004+(r+.0012*sin(9*a+2*k))*cos(a), y+.0022*sin(5*a+k)+.0012*sin(13*a), (r+.0012*sin(9*a+2*k))*sin(a)), .0034*(1+.28*sin(12*a+k)), .97+.1*sin(12*a+k)) for a in (i*tau/72 for i in range(72))], "d9c498", 7)

    # The skirt hangs in folds from the stalk.
    def skirt(u, v, inside=0.0):
        a = v*tau
        r = .0295+.036*u**.75+(.0045*sin(11*a)+.002*sin(5*a+1))*u-inside
        return .0165*sin(1.9)*.5+r*cos(a), .213-.05*u**1.6-.004*u*sin(11*a+1.2), r*sin(a)
    for back in (0, 1):
        sheet(m, 9, 77, (lambda u, v: skirt(u, v)) if not back else (lambda u, v: skirt(1-u, v, .0022)), lambda u, v: mul(paint("dcc9a0"), .86+.16*u+.08*sin(11*v*tau)-.18*back))
    hoop(m, [((*skirt(1, a/tau)[:1], skirt(1, a/tau)[1], skirt(1, a/tau)[2]), .0022, 1) for a in (i*tau/110 for i in range(110))], "e2d0a8", 5)

    # The cap. What glows is its skin; ribs, spots, rim and gills belong to the lamp.
    low, high, wide = .262, .166, .166

    def cap(a, t, lift=0.0):
        """From the middle, 0, to the rim, 1."""
        b = t*pi*.5*1.13
        r = wide*sin(min(b, pi/2))**.94*(1-.05*max(0, b-pi/2)/.2)*(1+.012*sin(3*a+.7)*t)
        y = low+.018+high*(1-.02*sin(2*a))*max(cos(b), -.2)**1.0 if b < pi/2 else low+.018-.09*(b-pi/2)
        n = unit((sin(b)*cos(a), cos(b)*1.0+.05, sin(b)*sin(a)))
        return .008+(r*cos(a))+n[0]*lift, y+n[1]*lift, r*sin(a)+n[2]*lift
    sheet(g, 18, 48, lambda u, v: cap(v*tau, .02+.98*u), lambda u, v: paint("e8764a"))
    ribs = 12
    for i in range(ribs):
        a = i*tau/ribs+.12
        start = .12 if i % 2 else .3
        m.sweep([(cap(a+.03*sin(5*t+i), t, .0006), (.0024+.0022*t), .95+.1*(1-t)) for t in (start+(1-start)*k/14 for k in range(15))], "8f3427", 7, Y)
    hoop(m, [(cap(a, .13, .001), .0034, 1.02) for a in (i*tau/24 for i in range(24))], "8f3427", 7)
    hoop(m, [(cap(a, 1.0, -.001), .0062+.0008*sin(5*a), .98+.05*sin(3*a)) for a in (i*tau/72 for i in range(72))], "a3402e", 9)
    # Cream spots, bigger at the top, with ragged edges.
    where = [(.4, .0, .0235)]+[((i*tau/5)+.35, .36, .0165+.003*sin(2*i)) for i in range(5)]+[((i*tau/9)+.1, .62+.03*sin(4*i), .0135+.0028*sin(3*i)) for i in range(9)]+[((i*tau/13)+.3, .86+.025*sin(5*i), .0092+.002*sin(2*i)) for i in range(13)]
    for k, (a, t, r) in enumerate(where):
        c = cap(a, max(t, .004))
        n = unit(sub(cap(a, max(t, .004), .01), c))
        side, over, _ = frame(n) if abs(n[1]) < .94 else (X, mul(Z, -1), n)

        def lie(x, z, lift):
            p = add(c, mul(side, x), mul(over, z))
            # Back to the skin of the cap.
            d = sub(p, (.008, low+.018, 0))
            b = atan2(hypot(d[0], d[2])/wide, max(d[1], -.01)/high)
            return cap(atan2(d[2], d[0]), min(1, b/(pi*.5*1.13)), lift)
        rings = [[lie(r*q*cos(b)*(1+.09*sin(2*b+k)+.05*sin(3*b+2*k)), r*q*sin(b)*(1+.09*sin(2*b+k)+.05*sin(3*b+2*k)), lift*(r/.02)**.5) for b in (i*tau/16 for i in range(16))] for q, lift in ((.35, .0066), (.68, .0056), (.9, .0032), (1, -.001))]
        patch(m, rings, "dccba4", (1.08, 1.05, .98, .82), n)
    # Cream gills underneath. The pane has a single tint, red, so what lights up the stalk is painted here.
    under = low+.0035
    m.profile((.008, 0, 0), [(under+.012, wide*.97, .7), (under+.012, wide*.6, .6), (under+.01, .02, .5)], "6b4334", 48)
    # A disc just inside the rim closes the hollow.
    sheet(m, 3, 48, lambda u, v: (.008+(.03+(wide*.965-.03)*(1-u))*cos(v*tau), under+.0055, (.03+(wide*.965-.03)*(1-u))*sin(v*tau)), lambda u, v: mul(mix(paint("f3dcab"), paint("ffe9bd"), u), 1))
    for i in range(44):
        a = i*tau/44
        r0 = .036 if i % 2 else .075
        pts = [(r0, under+.013), (r0+.012, under+.001), ((r0+wide)/2, under-.004), (wide*.93, under+.001), (wide*.965, under+.009)]
        ring_ = []
        for s in (-1, 1):
            ring_.append([m.point((.008+r*cos(a)-s*.0016*sin(a), y, r*sin(a)+s*.0016*cos(a)), paint("fbe6ba", (1, 1, 1, .98, .9)[j])) for j, (r, y) in enumerate(pts)])
        lo, hi = ring_
        for j in range(4):
            m.faces += [(lo[j], lo[j+1], hi[j+1]), (lo[j], hi[j+1], hi[j]), (hi[j], hi[j+1], lo[j+1]), (hi[j], lo[j+1], lo[j])]
        top = [m.point((.008+r*cos(a), under+.013, r*sin(a)), paint("f3dcab")) for r, _ in pts]
        for j in range(4):
            m.faces += [(lo[j], top[j+1], lo[j+1]), (lo[j], top[j], top[j+1]), (hi[j], hi[j+1], top[j+1]), (hi[j], top[j+1], top[j])]
    # The cord to pull, with a bead and a tiny acorn-colored knob.
    p = (.062, under, .078)
    m.cord([p, add(p, (.001, -.05, .001)), add(p, (0, -.095, 0))], .002, "e0cda4", 6, X)
    for k in range(6):
        ball(m, add(p, (0, -.012-.0125*k, 0)), (.0031, .0031, .0031), "d9c396", 6)
    soft(m, add(p, (0, -.125, 0)), [(0, .001, .7), (.001, .005, .85), (.007, .0115, 1), (.017, .0125, 1.02), (.025, .0075, 1.05), (.029, .004, .9)], "5f7f86", 16, 3)
    # A young one, still a button, has come up from the foot.
    soft(m, (-.066, .026, .05), [(0, .015, .75), (.006, .0165, .95), (.02, .0105, 1.03), (.036, .0095, .9)], "d5bd90", 16, 3)
    soft(m, (-.066, .055, .05), [(0, .009, .6), (-.001, .019, .8), (.004, .0235, .95), (.013, .0225, 1.05), (.022, .0145, 1.1), (.0265, .001, 1.12)], "a83e2c", 22, 3)
    for i, (a, y, q) in enumerate(((.3, .0135, .0215), (1.7, .0115, .0222), (3.0, .014, .0215), (4.4, .012, .022), (5.4, .0165, .0185), (1.0, .022, .013), (2.4, .0225, .0125), (0, .0262, .0))):
        ball(m, (-.066+q*cos(a), .055+y, .05+q*sin(a)), (.0036, .0033, .0036), "dccba4", 8)
    for a, long in ((2.3, .055), (1.55, .046), (2.95, .043)):
        root = (.062*cos(a), .042, .062*sin(a))
        blade(m, root, add(root, (.6*long*cos(a), .034, .6*long*sin(a))), .014, "76894a", Y, curl=.25, veins=4, rows=9, columns=6)
    clean(m, first)
    hung(m, "toadstool_lamp", TABLE)
    clean(g)
    save(g, "toadstool_lamp_pane")


# Patches that are whole cloth, by number: the color, and a small print or none.
CREAM_ = "ead9b4"
BLUE_, ROSE_, SAGE_ = "7f9fae", "d99a94", "9aa878"
CLOTHS = {0: (BLUE_, None), 2: (ROSE_, None), 4: (SAGE_, None), 7: (CREAM_, None), 10: (CREAM_, "dot"), 12: (BLUE_, "star"), 15: (ROSE_, "dot"), 18: (SAGE_, None), 21: (BLUE_, None)}
SHADE = (1.0, 1.435, .272, .112)


def shade_at(a, t, lift=0.0):
    """A place on the cone of cloth: around it, and from the lower hoop, 0, to the upper."""
    y0, y1, r0, r1 = SHADE
    r = r0+(r1-r0)*t-.018*sin(pi*t)-.0045*sin(pi*t)*abs(cos(4*a))+.0025*sin(3*a+2*t)
    n = unit((cos(a), (r0-r1)/(y1-y0), sin(a)))
    return (r+lift)*cos(a), y0+(y1-y0)*t+.004*sin(2*a+1)+lift*n[1], (r+lift)*sin(a)


def patchwork_lamp():
    m, g = Relief(), Relief()
    # Three bowed feet with scrolls, held by a turned block.
    for i in range(3):
        a = i*tau/3+pi/2
        first = len(m.points)
        c, s = cos(a), sin(a)
        path = [(.02, .19, .02), (.055, .176, .0235), (.105, .13, .0215), (.15, .07, .019), (.192, .03, .0185), (.232, .0215, .0205), (.258, .03, .0185), (.262, .047, .014), (.249, .055, .0105), (.238, .047, .008)]

        def squared(p, b, k, tint, c=c, s=s):
            return p, mul(tint, 1+.05*sin(3*b))
        m.sweep(finer_path([((r*c, y, r*s), q, .9+.6*y) for r, y, q in path], 3), ("a87244", "9f6b3f", "b07a4a")[i], 9, (-s, 0, c), deform=squared)
        grained(m, first, "lengthwise" if abs(s) > .7 else "board", .3*i)
        # A leaf carved over the knee.
        blade(m, (.05*c, .203, .05*s), (.142*c, .102, .142*s), .021, "8a5a34", (c*.7, .7, s*.7), curl=.12, fold=-.35, veins=5, rows=12, columns=8)
    turned(m, (0, .085, 0), (0, 1.09, 0), .043, "ae7846", [(0, .1, .7), (.006, .4, .85), (.02, .62, .95), (.035, .5, .9), (.045, .7, .95), (.06, 1.02, 1), (.12, 1.05, 1.02), (.135, .8, .95), (.15, .5, .9), (.165, .78, 1.04), (.18, .78, 1.04), (.195, .5, .92),
                                                              (.23, .62, 1), (.33, .84, 1.03), (.43, .66, 1), (.5, .46, .96), (.515, .72, 1.05), (.53, .72, 1.05), (.545, .46, .92), (.6, .5, 1), (.72, .43, 1), (.8, .37, 1), (.815, .58, 1.05), (.83, .58, 1.05), (.845, .36, .9), (1, .33, .8)], .37, 14)
    first = len(m.points)
    # A band painted on the column.
    for y, r, color in ((.085+1.005*.172, .0345, "5f7f86"), (.085+1.005*.5225, .032, "a34a3c"), (.085+1.005*.8225, .0258, "5f7f86")):
        hoop(m, [((r*cos(a), y, r*sin(a)), .0042, 1) for a in (i*tau/30 for i in range(30))], color, 7)
    # Hoops of willow, and spokes that carry the upper one.
    y0, y1, r0, r1 = SHADE
    for t, r in ((0, .0085), (1, .0075)):
        hoop(m, [(shade_at(a, t, .002), r, .96+.06*sin(7*a)) for a in (i*tau/46 for i in range(46))], "a06a3e", 7)
        n = 24 if t == 0 else 14
        for i in range(n):
            a = i*tau/n
            p = shade_at(a, t, .002)
            stitch(m, add(p, mul((cos(a), 0, sin(a)), r+.0008), (-.004*sin(a), -.006, .004*cos(a))), add(p, mul((cos(a), 0, sin(a)), r+.0008), (.004*sin(a), .006, -.004*cos(a))), (cos(a), .2, sin(a)), .0022, "d9c193")
    m.sweep([((0, 1.06, 0), .0125, .8), ((0, 1.4, 0), .008, .9), ((0, y1+.008, 0), .008, 1)], "7d5236", 10, X)
    for i in range(3):
        a = i*tau/3+.4
        p = shade_at(a, 1)
        m.sweep([((0, y1+.002, 0), .0045, .9), (mul(p, .5) and (p[0]*.5, y1+.01, p[2]*.5), .0042, 1), (p, .0045, 1)], IRON, 7, Y)
    soft(m, (0, y1+.006, 0), [(0, .001, .7), (0, .017, .8), (.005, .02, 1), (.01, .012, .95), (.016, .009, .95), (.026, .0165, 1), (.038, .0185, 1.03), (.05, .0125, 1.05), (.059, .004, 1.05), (.06, .001, 1)], "ae7846", 20, 2)

    # The cloth glows. It is one cone, with an inside.
    sheet(g, 14, 72, lambda u, v: shade_at(v*tau, 1-u), lambda u, v: paint(GLOW))
    sheet(g, 6, 72, lambda u, v: shade_at(v*tau, u, -.003), lambda u, v: paint(GLOW))
    # Seams part it into patches: three rows, and no two seams in line.
    rows = ((0, .37, 9, .1), (.37, .7, 8, .33), (.7, 1, 6, .2))
    folds = ("8a5a3c", "7a4a40", "58605a", "86693a")

    def seam(line, color, k):
        """A felled seam with crossed stitches over it."""
        out = [unit(sub(shade_at(a, t, .01), shade_at(a, t))) for a, t in line]
        m.sweep([(shade_at(a, t, .0005), .0036+.0005*sin(9*i+k), .95+.05*sin(5*i)) for i, (a, t) in enumerate(line)], color, 4, Y if abs(line[0][1]-line[-1][1]) < .05 else (cos(line[0][0]), 0, sin(line[0][0])))
        for i in range(1, len(line)-1):
            (a, t), (b, w) = line[i], line[i+1]
            p, q = shade_at(a, t, .003), shade_at(b, w, .003)
            way = unit(sub(q, p))
            over = cross(out[i], way)
            for s in ((1, -1) if (i+k) % 5 == 0 else (1,)):
                stitch(m, add(p, mul(over, .0098), mul(way, -.0035*s)), add(p, mul(over, -.0098), mul(way, .0035*s)), out[i], .0019, "ead7ac")
    for t in (.37, .7):
        r = r0+(r1-r0)*t
        n = round(tau*r/.026)
        hoop(m, [(shade_at(a, t+.006*sin(5*a), .0005), .0038, .96+.05*sin(9*a)) for a in (i*tau/64 for i in range(64))], folds[round(t*10) % 4], 5)
        for i in range(n):
            a = i*tau/n
            p = shade_at(a, t+.006*sin(5*a), .003)
            out = unit(sub(shade_at(a, t, .01), shade_at(a, t)))
            over = unit(cross(out, (-sin(a), 0, cos(a))))
            way = (-sin(a), 0, cos(a))
            stitch(m, add(p, mul(over, .0098), mul(way, -.0035)), add(p, mul(over, -.0098), mul(way, .0035)), out, .0019, "ead7ac")
    cells = []
    for j, (t0, t1, n, shift) in enumerate(rows):
        for i in range(n):
            a = (i+shift+.1*sin(3*i+j))*tau/n
            b = (i+1+shift+.1*sin(3*(i+1 if i < n-1 else 0)+j))*tau/n
            count = max(4, round((t1-t0)*.46/.029))
            seam([(a+.03*sin(4*q/count+i), t0+(t1-t0)*q/count) for q in range(count+1)], folds[(i+j) % 4], i)
            cells.append((a, b, t0, t1, i+2*j))
            if len(cells)-1 not in CLOTHS:
                continue
            # Real cloth over the light, on both sides of it. It bulges a little between its seams.
            dye, print_ = CLOTHS[len(cells)-1]
            left, right = i, i+1 if i < n-1 else 0

            def laid(u, v, lift, a=a, b=b, t0=t0, t1=t1, left=left, right=right):
                x = (a+.03*sin(4*u+left))*(1-v)+(b+.03*sin(4*u+right))*v
                return shade_at(x, t0+(t1-t0)*u, lift)

            def dyed(u, v, dye=dye):
                edge = min(u, 1-u, v, 1-v)
                return mul(paint(dye), .74+.17*smooth(0, .2, edge)+.03*sin(9*u+5*v))
            sheet(m, 4, 6, lambda u, v: laid(u, 1-v, .0022+.0022*sin(pi*u)*sin(pi*v)), lambda u, v: dyed(u, 1-v), False)
            sheet(m, 2, 4, lambda u, v: laid(u, v, -.0058), lambda u, v: mul(paint(dye), .8), False)
            if print_:
                for q in range(9):
                    u, v = .2+.3*(q // 3), .2+.3*(q % 3)-.05*((q // 3) % 2)
                    if abs(u-.5)+abs(v-.5) < .12 and print_ == "ring":
                        continue
                    p = laid(u, v, .0022+.0022*sin(pi*u)*sin(pi*v))
                    spot(m, p, sub(shade_at((a+b)/2+(v-.5)*(b-a), t0+(t1-t0)*u, .01), shade_at((a+b)/2+(v-.5)*(b-a), t0+(t1-t0)*u)), .0062, "f0e0bd" if dye != CREAM_ else "a0483c", 5 if print_ == "star" else 0, .001, .4*q, 6)
    # On the patches: checks, stripes, sprigs and shapes sewn on.
    reds = ("9c4338", "4f7076", "a8752e", "667a42", "7c4a62")
    for k, (a, b, t0, t1, seed) in enumerate(cells):
        mid, half = (a+b)/2, (b-a)/2
        tm = (t0+t1)/2
        r = r0+(r1-r0)*tm
        high = (t1-t0)*.46

        def on(x, y, lift):
            """x and y in meters from the middle of the patch."""
            t = tm+y/.46
            return shade_at(mid+x/(r0+(r1-r0)*t), t, lift+.0038*(k in CLOTHS))

        def applique(outline, color, size, lift=.0036, border=True):
            rings = [[on(x*size*q, y*size*q, h) for x, y in outline] for q, h in ((.5, lift), (.9, lift*.9), (1.0, -.0008))]
            patch(m, rings, color, (1.04, .98, .78), (cos(mid), .3, sin(mid)))
            if border:
                pick = outline[::max(1, len(outline)//10)]
                for i in range(len(pick)):
                    x, y = pick[i]
                    p = on(x*size*.9, y*size*.9, lift*1.0)
                    q = on(x*size*1.1, y*size*1.1, .0008)
                    stitch(m, p, q, (cos(mid), .3, sin(mid)), .0014, "ead7ac")
        kind = k % 6
        if CLOTHS.get(k, (0, 0))[1]:
            continue
        color = reds[k*2 % 5]
        w = half*r-.014
        if kind == 0:
            applique([(.95*sin(q)**3, .82*cos(q)-.3*cos(2*q)-.12*cos(3*q)+.1) for q in (i*tau/20 for i in range(20))], color, min(w, high/2)*.62)
        elif kind == 1:
            # Stripes, woven of two threads each.
            for x in (-.62, -.2, .22, .64):
                for d, thick in ((-.0035, .0021), (.0035, .0012)):
                    q = [(x*w+d, y*(high/2-.012)) for y in (-1, -.5, 0, .5, 1)]
                    m.sweep([(on(*p, .0003), thick, 1) for p in q[::2]], color, 4, (cos(mid), 0, sin(mid)))
        elif kind == 2:
            # A sprig with a blossom.
            line = [(-.35*w, -.66*high/2), (-.1*w, -.2*high/2), (.02*w, .2*high/2), (.1*w, .5*high/2)]
            m.sweep([(on(*p, .0006), .0022, 1) for p in line], "5c6f3c", 6, (cos(mid), 0, sin(mid)))
            for x, y, turn, long in ((-.2, -.42, 2.7, .026), (-.08, -.18, .1, .026), (0, .12, 2.5, .022), (.04, .2, .5, .02)):
                pts = [(x*w+long*(.5-.5*cos(q))*cos(turn)-.0075*sin(q)*sin(turn), y*high/2+long*(.5-.5*cos(q))*sin(turn)+.0075*sin(q)*cos(turn)) for q in (i*tau/9 for i in range(9))]
                cx, cy = sum(p[0] for p in pts)/9, sum(p[1] for p in pts)/9
                patch(m, [[on(cx+(px-cx)*q, cy+(py-cy)*q, h) for px, py in pts] for q, h in ((.7, .0026), (1, -.0006))], "667a42", (1.03, .8), (cos(mid), .3, sin(mid)))
            x, y = .1*w, .58*high/2
            for i in range(5):
                q = i*tau/5+.3
                pts = [(x+.0095*cos(q)+.0085*cos(e), y+.0095*sin(q)+.0085*sin(e)) for e in (c*tau/7 for c in range(7))]
                patch(m, [[on(x+.0095*cos(q)+(px-x-.0095*cos(q))*s, y+.0095*sin(q)+(py-y-.0095*sin(q))*s, h) for px, py in pts] for s, h in ((.7, .003), (1, -.0006))], color, (1.04, .8), (cos(mid), .3, sin(mid)))
            ball(m, on(x, y, .003), (.005, .005, .005), "c9963e", 8)
        elif kind == 3:
            applique([(p[0], p[1]) for p in star(1, .5, 5, .1)[::2]], color, min(w, high/2)*.7)
        elif kind == 4:
            # Checks of thin thread, with a knot where they cross.
            for x in (-.5, 0, .5):
                m.sweep([(on(x*w*1.1, y*(high/2-.012), .0002), .0017, 1) for y in (-1, 0, 1)], color, 4, (cos(mid), 0, sin(mid)))
            for y in (-.55, 0, .55):
                m.sweep([(on(x*w, y*high/2, .0004), .0017, 1) for x in (-1, -.5, 0, .5, 1)], color, 4, Y)
                for x in (-.5, 0, .5):
                    e = .0045
                    stitch(m, on(x*w*1.1-e, y*high/2-e, .001), on(x*w*1.1+e, y*high/2+e, .001), (cos(mid), .3, sin(mid)), .002, "ead7ac")
        else:
            # A toadstool, sewn on in two bits.
            s = min(w, high/2)*.66
            applique([(.22*cos(q)*(1.25-.35*sin(q)), -.42+.5*sin(q)) for q in (i*tau/12 for i in range(12))], "d3bd92", s, .003, False)
            applique([(cos(q)*.9, max(-.06, sin(q)*.78)+.04*(sin(q) < 0)*cos(3*q)+.02) for q in (i*tau/20 for i in range(20))], "9c4338", s, .005)
            for x, y, q in ((-.38, .28, .1), (.05, .5, .12), (.42, .24, .09), (.02, .18, .08)):
                ball(m, on(x*s, y*s, .0048), (q*s, q*s, .0025), "ead7ac", 8)
    # A fringe of cloth scallops, each with a knotted tassel.
    n = 22
    for i in range(n):
        a = (i+.5)*tau/n
        color = ("9c4338", "c0a473", "4f7076", "b07f38")[i % 4]
        half = pi/n*1.04

        def scallop(u, v, back=0):
            s = 2*v-1
            p = shade_at(a+s*half, 0, .0035+.003*u-.0022*back)
            return p[0], p[1]-.001-u*(.04*sqrt(max(0, 1-.93*s*s))), p[2]
        for back in (0, 1):
            sheet(m, 2, 8, (lambda u, v: scallop(u, v)) if not back else (lambda u, v: scallop(1-u, v, 1)), lambda u, v: mul(paint(color), (.88+.16*(1-abs(2*v-1)))*(1-.25*back)), False)
        m.sweep([(scallop(1, v), .0021, 1.05) for v in (j/8 for j in range(9))], "ead7ac", 3, (cos(a), 0, sin(a)))
        p = scallop(1, .5)
        clump(m, add(p, (0, -.002, 0)), (cos(a), 0, sin(a)), (0, -1, 0), .009, .005, "c9a25a")
        for j in range(2):
            b = j*pi+i
            m.sweep([(add(p, (.002*cos(b), -.006, .002*sin(b))), .0026, .95), (add(p, (.0035*cos(b), -.017, .0035*sin(b))), .003, 1), (add(p, (.005*cos(b), -.027, .005*sin(b))), .001, 1.1)], "c9a25a", 3, X)
    # The cord to pull.
    p = (.05, 1.075, .085)
    m.cord([(.012, 1.085, .012), (.03, 1.088, .05), p], .004, IRON, 6, Y)
    twist(m, [p, add(p, (0, -.1, 0)), add(p, (0, -.19, 0))], .0042, turns=40)
    soft(m, add(p, (0, -.222, 0)), [(0, .001, .8), (.002, .006, .9), (.009, .0125, 1), (.019, .0115, 1.05), (.027, .005, 1)], "9c4338", 12, 2)
    plainly(m, first)
    save(m, "patchwork_lamp")
    clean(g)
    save(g, "patchwork_lamp_pane")


def honey_lamp():
    m, g = Relief(), Relief()
    cx, cz = -.028, -.008
    form = finer([(.012, .098), (.03, .109), (.07, .1165), (.12, .118), (.165, .1135), (.195, .102), (.215, .086)], 6)
    full = .176

    def wide(y):
        for (y0, r0_), (y1, r1_) in zip(form, form[1:]):
            if y <= y1:
                return r0_+(r1_-r0_)*max(0, y-y0)/max(y1-y0, 1e-6)
        return form[-1][1]

    def on(a, y, lift=0.0):
        r = wide(y)+lift
        return cx+r*cos(a), y, cz+r*sin(a)
    glass = "9fb3a4"
    # Thick old glass: a foot, a shoulder over the honey, and the neck.
    first = len(m.points)
    soft(m, (cx, 0, cz), [(.004, .001, .5), (.004, .07, .55), (0, .08, .6), (.001, .094, .8), (.008, .103, .97), (.018, .1065, 1.05), (.026, .1085, 1.1), (.029, .1065, .8)], glass, 44, 1)

    def bubbly(p, a, i, c):
        q = max(0, cos(a-2.0))**20
        return p, mix(mul(c, 1+.04*sin(3*a+40*p[1])), paint("dfe8dc"), .5*q)
    soft(m, (cx, 0, cz), [(full-.004, wide(full)-.004, .8), (full-.002, wide(full)+.0022, .95), (full+.004, wide(full)+.0028, 1.1), (.19, wide(.19)+.002, 1), (.203, wide(.203)+.0015, .98), (.216, .0835, 1), (.226, .077, .98), (.236, .0765, 1), (.242, .0835, 1.05), (.249, .0855, 1.1), (.255, .082, 1.15), (.256, .07, 1), (.24, .068, .7)], glass, 44, 1, deform=bubbly)
    # The honey, and a wavy line where it touches the glass.
    g.profile((cx, 0, cz), [(y, wide(y)-.0012, 1) for y, _ in form if y <= full+.004], "f0a93a", 56)
    hoop(m, [(on(a, full-.006+.0032*sin(3*a)+.0015*sin(7*a), 0), .0036, 1) for a in (i*tau/60 for i in range(60))], "a8672a", 5)

    # Comb hangs in it: walls of dark wax in front of the light, thick where the piece has broken off.
    size = .0178

    def comb(middle, keep, filled):
        walls, seen = {}, {}
        for i in range(-6, 7):
            for j in range(-5, 6):
                x, y = size*sqrt(3)*(i+.5*(j % 2)), size*1.5*j
                if not keep(x, y):
                    continue
                pts = [(x+size*cos(pi/6+k*pi/3), y+size*sin(pi/6+k*pi/3)) for k in range(6)]
                for k in range(6):
                    p, q = pts[k], pts[(k+1) % 6]
                    key = tuple(sorted(((round(p[0], 3), round(p[1], 3)), (round(q[0], 3), round(q[1], 3)))))
                    walls[key] = walls.get(key, 0)+1
                    seen[key] = (p, q)
                if filled(i, j):
                    # A cell with its lid of wax still on.
                    rings = [[on(middle+(x+size*.86*w*cos(pi/6+e*pi/6))/.1165, .1+y+size*.86*w*sin(pi/6+e*pi/6), lift) for e in range(12)] for w, lift in ((.5, .005), (.9, .003), (1, .0004))]
                    patch(m, rings, "c18a45", (1.04, .95, .8), (cos(middle), 0, sin(middle)))
        for key, count in walls.items():
            p, q = seen[key]
            r = .0029 if count > 1 else .0044
            pts = [on(middle+(p[0]+(q[0]-p[0])*t)/.1165, .1+p[1]+(q[1]-p[1])*t, .0006) for t in (-.09, .5, 1.09)]
            m.sweep([(pts[0], r*1.1, .95), (pts[1], r*.9, 1.05), (pts[2], r*1.1, .95)], "8a5426" if count > 1 else "9c6530", 5, (cos(middle), 0, sin(middle)))
    comb(pi/2-.05, lambda x, y: (x/.098)**2+((y-.004)/.064)**2 < 1.0+.22*sin(40*x), lambda i, j: (i*3+j*5) % 7 == 0)
    comb(-pi/2+.2, lambda x, y: (x/.078)**2+((y-.006)/.058)**2 < 1.0+.2*sin(50*x+1), lambda i, j: (i*2+j*3) % 6 == 0)
    # Bubbles hang still at the sides, and runs of honey have dried on the glass.
    for a, y, r in ((.12, .05, .005), (.25, .085, .0036), (.02, .11, .0042), (.3, .135, .003), (-.1, .075, .003), (pi-.1, .06, .005), (pi+.12, .1, .0036), (pi-.02, .13, .0045), (pi+.2, .05, .003)):
        n = (cos(a), 0, sin(a))
        side = (-sin(a), 0, cos(a))
        hoop(m, [(add(on(a, y, .0003), mul(side, r*cos(b)), (0, r*sin(b), 0)), .0012, 1) for b in (i*tau/9 for i in range(9))], "b8772c", 4, n)
    for a, y in ((.5, .118), (2.75, .096), (-.45, .13), (3.7, .12)):
        m.sweep(finer_path([(on(a, .2, .001), .003, .95), (on(a, .185, .0032), .0052, 1.05), (on(a, (.185+y)/2, .001), .0034, 1.05), (on(a, y+.008, .001), .005, 1.1), (on(a, y, .0014), .0062, 1.12), (on(a, y-.006, .0005), .002, 1)], 3), "c17f2c", 9, (-sin(a), 0, cos(a)))

    # The cork lid, with a bee at rest on it.
    def corky(p, a, i, c):
        return p, mul(c, 1+.09*sin(13*a+300*p[1])*sin(7*a-120*p[1])+.04*sin(3*a))
    soft(m, (cx, 0, cz), [(.236, .066, .6), (.25, .068, .8), (.2565, .0695, .9), (.258, .079, .85), (.262, .082, 1), (.279, .0815, 1.02), (.286, .077, 1.08), (.2885, .066, 1.05), (.289, .03, 1.02), (.289, .001, 1.02)], "b98a56", 36, 1, deform=corky)
    for i in range(24):
        a, d = i*GOLDEN, .073*sqrt((i+.5)/24)
        spot(m, (cx+d*cos(a), .2888, cz+d*sin(a)), Y, .0024+.0012*sin(3*i), "7d5432", lift=.0006, n=6)
    for i in range(16):
        a = i*tau/16+.2*sin(4*i)
        spot(m, (cx+.0818*cos(a), .271+.006*sin(5*i), cz+.0818*sin(a)), (cos(a), 0, sin(a)), .0025, "7d5432", lift=.0009, n=6)
    soft(m, (cx, .287, cz), [(0, .016, .7), (.003, .019, .95), (.009, .011, .95), (.014, .012, 1), (.024, .0185, 1.05), (.031, .0165, 1.08), (.0345, .001, 1.05)], "8d5c38", 18, 3)
    bee(m, (cx+.004, .3205, cz+.002), .0205, spin(Y, -.75))
    # A linen ribbon around the neck, with a bow at the front.
    linen, line = "b9a47c", "7d4a42"
    for y, r in ((.2215, .0835), (.2275, .0812), (.2335, .0808)):
        hoop(m, [((cx+(r+.001*sin(9*a+y*999))*cos(a), y, cz+(r+.001*sin(9*a+y*999))*sin(a)), .0042, .95+.05*sin(13*a)) for a in (i*tau/44 for i in range(44))], line if .225 < y < .23 else linen, 5)
    knot = (cx+.0, .227, cz+.0865)

    def woven(u, v, side):
        return mul(mix(paint(linen), paint(line), .9*(abs(abs(v)-.62) < .13)), .95+.05*sin(50*u))
    for s in (-1, 1):
        loop = bend([knot, add(knot, (.022*s, .012, .009)), add(knot, (.05*s, .021, .01)), add(knot, (.064*s, .008, .006)), add(knot, (.05*s, -.006, .007)), add(knot, (.022*s, -.004, .006)), knot], 2)
        cloth(m, loop, unit((.15*s, .35, 1)), .0115, .0026, woven, 6)
        tail = bend([knot, add(knot, (.012*s, -.018, .012)), add(knot, (.024*s, -.044, .0205)), add(knot, (.03*s, -.066, .029-.004*s)), add(knot, (.041*s, -.083, .031))], 2)
        cloth(m, tail, unit((1, .45*s, .1)), .0105, .0024, woven, 6)
    ball(m, add(knot, (0, .001, .006)), (.0105, .0115, .0085), linen, 14)
    # The dipper leans against the jar, still wet.
    a, b = (.118, .031, .062), (.0725, .287, -.004)
    b = add(on(-.05, .25, .009), (0, .032, 0))
    along = unit(sub(b, a))
    part = Relief()
    rows = [(-.031, .001, .6), (-.03, .008, .8)]
    for k in range(6):
        y, r = -.026+.0098*k, (.0165, .0215, .024, .0238, .021, .0165)[k]
        rows += [(y-.0014, r*.62, .62), (y, r*.95, .95), (y+.003, r, 1.05), (y+.0062, r*.95, 1), (y+.0072, r*.62, .65)]
    rows += [(.036, .009, .9), (.05, .0068, 1), (.12, .0062, 1.02), (.19, .0072, 1.02), (.2, .0105, 1.05), (.209, .0115, 1.06), (.218, .008, 1.05), (.221, .001, 1)]
    part.profile(O, rows, "a87244", 22)
    grained(part, 0, "upright", .5)
    first2 = len(part.points)
    for k in range(7):
        c = k*tau/7+.3
        part.sweep(finer_path([((.0165*cos(c), .02+.006*sin(3*k), .0165*sin(c)), .003, 1), ((.024*cos(c), .004, .024*sin(c)), .0048, 1.08), ((.024*cos(c), -.008-.006*sin(2*k), .024*sin(c)), .0052, 1.1), ((.0205*cos(c), -.0185-.005*sin(2*k), .0205*sin(c)), .0024, 1)], 2), "c17f2c", 7, (-sin(c), 0, cos(c)))
    clean(part, first2)
    axis = cross(Y, along)
    put(m, part, a, spin(axis, atan2(length(axis), along[1])))
    # It has left a drop on the table.
    soft(m, (.122, 0, .068), [(0, .026, .85), (.002, .0265, 1), (.0045, .022, 1.08), (.0058, .012, 1.12), (.006, .001, 1.12)], "c17f2c", 22, 2, deform=lambda p, q, i, c: ((.122+(p[0]-.122)*(1+.14*sin(3*q)), p[1], .068+(p[2]-.068)*(1+.14*sin(3*q))), c))
    clean(m, first)
    hung(m, "honey_lamp", TABLE)
    clean(g)
    save(g, "honey_lamp_pane")


ALL = (twin_sconce, star_lantern, teacup_chandelier, candle_wheel, toadstool_lamp, patchwork_lamp, honey_lamp, moon_sconce)

if __name__ == "__main__":
    run(ALL)
