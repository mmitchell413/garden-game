"""Boards, timbers, turned legs, table tops, drawers, logs, twigs, bamboo and wooden tiles."""
from math import cos, pi, sin, sqrt, tau

from .core import O, X, Y, Z, add, cross, finer, mix, mul, paint, sub, tone, unit
from .marks import grained, plainly
from .palette import BAMBOO, BARK, BRASS, CREAM, DARK, HONEY, OAK, PALE_WOOD, PINE, TWIG_BARK, WALNUT
from .place import bend, flat
from .plants import bloom


def board(m, x, y, w, h, back, front, color, seed, grain="board", r=.03):
    """A plank with worn edges around x, y on the current plane, from "back" to "front". "grain" is board, upright, lengthwise or None."""
    first = len(m.points)
    m.block(x, y, w, h, back, front, color, r, closed=True)
    if grain:
        m.mark(grain, first, seed % 1)


def beam_inside_out(m, a, b, width, depth, color, seed, grain="upright", face=Z):
    """An early beam() whose faces look inwards. Older models keep it, so that they come out the same."""
    along = unit(sub(b, a))
    across = unit(cross(along, face))
    out = cross(across, along)
    first = len(m.points)
    rings = []
    for t, k, shade in ((0, .84, .66), (.03, 1, .94), (.35, .985, 1), (.68, 1.01, .97), (.97, 1, 1.04), (1, .86, .9)):
        p = add(mul(a, 1-t), mul(b, t))
        ring = []
        for u, v in ((-1, -.7), (-.7, -1), (.7, -1), (1, -.7), (1, .7), (.7, 1), (-.7, 1), (-1, .7)):
            q = add(p, mul(across, u*width*.5*k), mul(out, v*depth*.5*k))
            ring.append(m.point(q, paint(color, shade*(1+.05*v))))
        rings.append(ring)
    for low, high in zip(rings, rings[1:]):
        m.strip(low, high)
    m.cap(rings[0][::-1])
    m.cap(rings[-1])
    if grain:
        m.mark(grain, first, seed % 1)


def beam(m, a, b, width, depth, color, seed=.3, grain="upright", face=Z):
    """A squared timber between two points, with worn edges. "face" is the way its width looks, for one along Z always X."""
    if face == Z and abs(unit(sub(b, a))[2]) > .98:
        face = X
    k = len(m.faces)
    beam_inside_out(m, a, b, width, depth, color, seed, grain, face)
    m.faces[k:] = [f[::-1] for f in m.faces[k:]]


def lathe(m, at, rows, color, n=28, axis=Y, steps=3, wood=None, seed=.3, **kw):
    """Something turned, with a smooth curve through its rows of (height, radius, shade)."""
    first = len(m.points)
    m.profile(at, finer(rows, steps), color, n, axis, ref=X if abs(axis[0]) < .8 else Y, **kw)
    if wood:
        grained(m, first, wood, seed)
    else:
        plainly(m, first)


TURNED = [(0, .62, .7), (.03, .8, .9), (.1, .78, 1), (.16, .62, .95), (.19, .9, 1.04), (.22, .92, 1.04), (.25, .62, .92), (.34, .7, 1), (.52, .98, 1.03),
          (.68, .86, 1), (.76, .62, .94), (.79, .94, 1.05), (.83, .96, 1.05), (.86, .72, .95), (.92, .9, 1), (1, .9, .9)]
STOUT = [(0, .5, .66), (.05, .72, .88), (.14, .8, 1), (.3, .7, .98), (.36, 1, 1.05), (.44, 1.02, 1.05), (.5, .72, .93), (.7, .86, 1), (1, 1, .92)]
TAPER = [(0, .6, .68), (.04, .68, .9), (.3, .76, 1), (.7, .92, 1.02), (1, 1, .92)]


def turned(m, a, b, r, color, rows=TURNED, seed=.3, n=16, way="upright"):
    """A leg or a rail from the lathe, from "a" to "b"."""
    along = sub(b, a)
    first = len(m.points)
    m.sweep([(add(a, mul(along, t)), r*k, s) for t, k, s in finer(rows, 3)], color, n, X if abs(unit(along)[0]) < .8 else Y, fixed=unit(along))
    grained(m, first, way, seed)


def bowed(m, xs, low, high, depth, thick, color, seed=.2, way="board", place=None, edge=.012, marks=True):
    """A board that is bent, arched or both. "low", "high" and "depth" are functions of x, and
    "place" moves each finished point, to lean a whole back."""
    first = len(m.points)
    rings = []
    count = len(xs)
    for i, x in enumerate(xs):
        a, b, z = low(x), high(x), depth(x)
        end = min(i, count-1-i)
        pinch = .7 if end == 0 else 1
        e = min(edge, (b-a)*.3)
        t = thick/2*pinch
        if end == 0:
            a, b = a+e*.6, b-e*.6
        ring = []
        for y, d, s in ((a, t-e, .8), (a+e, t, .95), ((a+b)/2, t, 1), (b-e, t, 1.04), (b, t-e, 1.12), (b, e-t, 1.08), (b-e, -t, .96), ((a+b)/2, -t, .92), (a+e, -t, .88), (a, e-t, .76)):
            p = (x, y, z+d)
            ring.append(m.point(place(p) if place else p, tone(color, s)))
        rings.append(ring)
    for p, q in zip(rings, rings[1:]):
        m.strip(q, p)
    m.cap(rings[0])
    m.cap(rings[-1][::-1])
    if marks:
        grained(m, first, way, seed)
    else:
        plainly(m, first)


def planks(m, y, thick, reach, depth, count, colors, seed=.1, gap=.0035, bevel=.012):
    """A table top of planks side by side. "reach" says how far one goes to each side at a depth."""
    flat(m, 0)
    for i in range(count):
        a, b = -depth+2*depth*i/count+gap, -depth+2*depth*(i+1)/count-gap
        cuts = [a+(b-a)*k/6 for k in range(7)]
        right = [(reach(v), v) for v in cuts]
        outline = right+[(-x, v) for x, v in right[::-1]]
        first = len(m.points)
        m.slab(outline, y-thick, y+.0015*sin(4*i), colors[i % len(colors)], bevel, closed=True)
        grained(m, first, "board", seed+.29*i)
    m.plane()


def knob(m, at, r=.018, color=BRASS, out=Z):
    """A turned drawer knob."""
    m.profile(at, [(0, r*.75, .7), (r*.25, r*.62, .85), (r*.6, r*.55, .95), (r*.85, r*.95, 1), (r*1.3, r*1.05, 1.1), (r*1.7, r*.75, 1.15), (r*1.9, r*.1, 1.1)], color, 16, out,
              ref=Y if abs(out[1]) < .8 else X)


def daisy_knob(m, at, r=.03, color=CREAM, out=Z, sides=12):
    """A drawer pull carved as a flower."""
    first = len(m.points)
    bloom(m, at, out, r, color, sides=sides)
    plainly(m, first)


def drawer(m, x, y, w, h, z, color, seed, pull=None, lip=.022):
    """A drawer front with a sunk border around a raised panel. "z" is where the case ends."""
    m.plane()
    first = len(m.points)
    board(m, x, y, w, h, z-.02, z+lip*.55, color, seed, None)
    board(m, x, y, w-.05 if w > .16 else w*.8, h-.045 if h > .12 else h*.72, z, z+lip, mix(tone(color), paint("ffffff"), .06) and color, seed+.4, None, .022)
    if color in (HONEY, OAK, DARK, PINE, WALNUT):
        grained(m, first, "board", seed)
    else:
        plainly(m, first)
    if pull:
        pull(m, (x, y, z+lip))


def turned_feet(m, x, z, h, r, color=DARK):
    """Four round feet at the corners x, z."""
    for i, (sx, sz) in enumerate(((-1, -1), (1, -1), (-1, 1), (1, 1))):
        first = len(m.points)
        m.profile((sx*x, 0, sz*z), [(0, r*.7, .66), (h*.12, r*.95, .85), (h*.4, r*1.08, 1), (h*.7, r*.9, 1), (h*.8, r*.68, .9), (h, r*.85, .9)], color, 18)
        grained(m, first, "upright", .2+.2*i)


def apron(m, y, w, d, h, color, thick=.03, seed=.3):
    """Four boards that hold the legs together under a top. w and d are measured on the outside."""
    m.plane()
    for s in (1, -1):
        m.plane((0, 0, s*(d/2-thick)), (s, 0, 0), Y)
        board(m, 0, y, w, h, 0, thick, color, seed+.2*s, "board")
        m.plane((s*(w/2-thick), 0, 0), (0, 0, -s), Y)
        board(m, 0, y, d-thick*1.6, h, 0, thick, color, seed+.4*s, None)
    m.plane()


def sawn(m, center, r, turn, axis=Z, color="e7b675", wobble=lambda a: 1):
    """A pale cut end with growth rings, drawn by the shader."""
    cut = len(m.points)
    flat = [k for k in range(3) if not axis[k]]

    def contour(p, a, row, tint):
        k = wobble(a)
        return tuple(center[i]+(p[i]-center[i])*(k if i in flat else 1) for i in range(3)), tint
    m.profile(center, [(0, .9*r, .73), (.01, .85*r, 1)], color, 22, axis=axis, ref=X if not axis[0] else Y, deform=contour)
    for k in range(cut, len(m.points)):
        u = (m.points[k][flat[0]]-center[flat[0]])/r-.09
        v = (m.points[k][flat[1]]-center[flat[1]])/r+.04
        m.regions[k] = (30+u*cos(turn)-v*sin(turn), u*sin(turn)+v*cos(turn))


def log(m, x, y, r, back, front, color, seed):
    """A log along Z, with bark and sawn ends."""
    def wobble(a):
        return 1+.045*sin(3*a+seed)+.03*cos(5*a-seed)

    def contour(p, a, row, tint):
        k = wobble(a)*(1+.03*sin(2.1*row+seed))
        return (x+(p[0]-x)*k, y+(p[1]-y)*k, p[2]), mul(tint, 1+.07*sin(a*4+seed))
    bark = len(m.points)
    span = front-back
    m.profile((x, y, 0), [(back, r*.93, .72), (back+.03, r, .95), (back+.33*span, r*1.03, .88), (back+.66*span, r*.97, .94),
                          (front-.03, r, .9), (front, r*.94, 1)], color, 16, axis=Z, deform=contour)
    m.mark("log_bark", bark)
    sawn(m, (x, y, front), r, seed*2.4, Z, wobble=wobble)
    sawn(m, (x, y, back), r, seed*1.7, mul(Z, -1), wobble=wobble)


def bark_round(m, r, height, color=BARK, foot=1.18, seed=0, n=28, y=-.03):
    """A length of trunk that stands on its end, with a sawn top."""
    def ridges(p, a, row, tint):
        k = 1+.035*sin(3*a+seed)+.025*sin(7*a+2*seed)+(.05*max(0, sin(5*a+seed)) if row < 3 else 0)
        return (p[0]*k, p[1], p[2]*k), mul(tint, 1+.08*sin(11*a+row))
    first = len(m.points)
    m.profile(O, [(y, r*foot*1.04, .62), (.03, r*foot, .85), (height*.25, r*1.06, .94), (height*.6, r*.99, 1), (height-.035, r*1.01, .98), (height-.006, r*.97, .85)],
              color, n, deform=ridges, caps=False)
    m.mark("log_bark", first)
    m.profile(O, [(height-.03, r*1.02, .6), (height-.0125, r*1.0, .8), (height-.0125, .003, .9)], "b98a56", n, deform=ridges, caps=False)
    sawn(m, (0, height-.012, 0), r*1.04, seed, Y, "dcaa6c")


def twig(m, points, r, tip=None, color=TWIG_BARK, seed=0.0, cuts=(True, True), steps=4, n=9, knots=.16, every=5):
    """A knobbly twig through all the points, thicker where buds were, with pale cut_end ends. Use steps=12 where it bends sharply."""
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
            cut_end(m, a, unit(sub(a, b)), k*.93)
    return path


def cut_end(m, at, way, r, color=PALE_WOOD):
    """The pale end of a twig, with a darker heart."""
    first = len(m.points)
    m.profile(at, [(0, r, .82), (r*.12, r*.86, 1.02), (r*.13, r*.5, .92), (r*.14, r*.34, 1.04), (r*.14, r*.08, .86)], color, 10, way, ref=X if abs(way[0]) < .8 else Y)
    plainly(m, first)


def cane(m, a, b, r, color=BAMBOO, seed=0, step=.23, n=12, cut=(True, True)):
    """A length of bamboo, with its joints, and hollow where it is cut."""
    along = sub(b, a)
    long = sqrt(sum(v*v for v in along))
    way = unit(along)
    ref = X if abs(way[0]) < .8 else Y
    rows = [(0, 1, .84)]
    at = step*(.35+.5*((seed*.618) % 1))
    while at < long-.04:
        rows += [(at-step*.4, .975, 1), (at-.016, .97, .97), (at-.006, 1.09, 1.08), (at+.002, 1.1, 1.1), (at+.008, .97, .72), (at+.022, .96, .95)]
        at += step*(.94+.12*sin(3*at+seed))
    rows = sorted(row for row in rows if 0 <= row[0] < long)+[(long, 1, .98)]
    tint = lambda p, t, i, c: (p, mul(c, 1+.05*sin(t*2+seed)))
    m.sweep([(add(a, mul(way, t)), r*k, s) for t, k, s in rows], color, n, ref, fixed=way, deform=tint)
    for end, point, out in ((0, a, mul(way, -1)), (1, b, way)):
        if cut[end]:
            m.profile(point, [(0, r*.98, 1.05), (.003, r*.9, 1.22), (.003, r*.62, 1.18), (.0032, r*.6, .5), (.0034, r*.02, .32)], color, n, out, ref=ref, caps=False)


def hood_tiles(m, rows, color, count, thick=.007):
    """Shingles around a round hood. Rows are (height, radius) of each course, from the eave up."""
    for j in range(len(rows)-1):
        (y, r), (h, q) = rows[j], rows[j+1]
        n = max(7, round(count*r/rows[0][1]))
        for i in range(n):
            a = tau*(i+.5*(j % 2))/n
            out = (cos(a), 0, sin(a))
            foot, head = add(mul(out, r), (0, y, 0)), add(mul(out, q), (0, h, 0))
            slope = unit(sub(foot, head))
            up = unit(add(mul(out, -slope[1]), mul(Y, slope[0]*cos(a)+slope[2]*sin(a))))
            length = sum(k*k for k in sub(foot, head))**.5
            k = i*4.1+j*2.7
            m.tile(add(foot, mul(slope, .012+.004*sin(k))), slope, up, pi*r/n*1.02, length*1.35,
                   mul(paint(color), .84+.26*(.5+.5*sin(k*2.3))), thick)
