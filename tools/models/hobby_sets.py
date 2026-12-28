"""Build the hobby corner, the collector's shelves and the music corner of the cottage.

Run it with Python that has bpy, or in Blender's background:
    python3 tools/models/hobby_sets.py -- NAME [NAME ...]
Run finish.py with the same names afterwards. Everything faces +Z. Parts that move or that are added
one after another (the stages of the model cottage and of the clay) are models of their own.
"""
import sys
from math import atan2, cos, exp, pi, sin, sqrt, tau
from pathlib import Path

import bpy  # noqa: F401  Has to come before mathutils outside Blender.
from mathutils import Vector, noise
from mathutils.bvhtree import BVHTree
from mathutils.geometry import tessellate_polygon

sys.path.insert(0, str(Path(__file__).resolve().parent))
from boundaries import flower, sprig  # noqa: E402
from cottage import Relief  # noqa: E402
from decorations import ball, beam as beam_inside_out, board, flat, hoop, side_on, weaver  # noqa: E402
from decorations_finds import scallop, sheet as found_sheet, whelk  # noqa: E402
from decorations_more import pansy, put, rock, spin  # noqa: E402
from furniture import (BRICK, CREAM, DARK, HONEY, LINEN, MULBERRY, MUSTARD, OAK, PINE, ROSE, SAGE, SLATE, STOUT, TEAL, TURNED, WALNUT,  # noqa: E402
                       bowed, clean, cushion, grained, knob, pad, piping, plainly, run, shaped, span, tone, turned, turned_feet)
from garden_kit import O, X, Y, Z, add, cross, finer, mul, paint, sub, unit  # noqa: E402
from gathering import WILLOW, WILLOW_DARK  # noqa: E402
from outings import bend, sheet, wander  # noqa: E402
from players import acorn  # noqa: E402
from sculpted import GOLDEN, mix, smooth  # noqa: E402
from structures import BRASS, IRON, ROPE, collar, save  # noqa: E402

LEAVES = ("6d8b50", "86a05c", "5f7f45", "93ad68")
STEEL = "8d9298"
INK = "3e3230"


# --- Shared parts --------------------------------------------------------------------------

def beam(m, *args, **kw):
    """The squared timber of decorations.py, with its faces turned to the outside."""
    k = len(m.faces)
    beam_inside_out(m, *args, **kw)
    m.faces[k:] = [f[::-1] for f in m.faces[k:]]


def lathe(m, at, rows, color, n=28, axis=Y, steps=3, wood=None, seed=.3, **kw):
    """Something turned, with a smooth curve through its rows of (height, radius, shade)."""
    first = len(m.points)
    m.profile(at, finer(rows, steps), color, n, axis, ref=X if abs(axis[0]) < .8 else Y, **kw)
    if wood:
        grained(m, first, wood, seed)
    else:
        plainly(m, first)


def rod(m, points, r, color, n=8, ref=X, end=None, curve=True, shade=1.0):
    """A cord, wire or stem through some points. "end" is its radius at the far end."""
    first = len(m.points)
    path = bend(points) if curve and len(points) > 2 else points
    last = max(1, len(path)-1)
    e = r if end is None else end
    m.sweep([(p, r+(e-r)*i/last, shade*(.95+.05*(i % 2))) for i, p in enumerate(path)], color, n, ref)
    plainly(m, first)


def grid(m, w, h, z, color, nx=12, ny=12, at=(0, 0), wave=0.0):
    """A flat face on the current plane with enough points for its baked shade. "color" may be a function of two shares."""
    first = len(m.points)
    rows = []
    for j in range(ny+1):
        row = []
        for i in range(nx+1):
            u, v = i/nx, j/ny
            c = color(u, v) if callable(color) else paint(color)
            row.append(m.point(m.pos(at[0]+(u-.5)*w, at[1]+(v-.5)*h, z+wave*wander(5*u, 4*v, 1)), c))
        rows.append(row)
    for a, b in zip(rows, rows[1:]):
        for i in range(nx):
            m.faces += [(a[i], a[i+1], b[i+1]), (a[i], b[i+1], b[i])]
    plainly(m, first)


def peg(m, at, r, out=Z, color="7a4a30", rise=.004):
    first = len(m.points)
    m.profile(at, [(-.004, r, .8), (rise*.6, r*.97, 1), (rise, r*.6, 1.08), (rise*1.05, r*.05, 1.05)], color, 10, out, ref=Y if abs(out[1]) < .8 else X)
    plainly(m, first)


def refined(points, tris, limit):
    """Cuts every edge that is longer than the limit in half, until none is."""
    points = list(points)
    while True:
        middle, out, cut = {}, [], False

        def half(i, j):
            key = (min(i, j), max(i, j))
            (x0, y0), (x1, y1) = points[i], points[j]
            if (x1-x0)**2+(y1-y0)**2 <= limit*limit:
                return None
            if key not in middle:
                points.append(((x0+x1)/2, (y0+y1)/2))
                middle[key] = len(points)-1
            return middle[key]
        for a, b, c in tris:
            corners, cuts = (a, b, c), [half(a, b), half(b, c), half(c, a)]
            n = sum(k is not None for k in cuts)
            cut = cut or n > 0
            if n == 0:
                out.append((a, b, c))
            elif n == 3:
                p, q, r = cuts
                out += [(a, p, r), (p, b, q), (r, q, c), (p, q, r)]
            else:
                while cuts[0] is None or (n == 2 and cuts[1] is None):
                    corners, cuts = corners[1:]+corners[:1], cuts[1:]+cuts[:1]
                a, b, c = corners
                if n == 1:
                    out += [(a, cuts[0], c), (cuts[0], b, c)]
                else:
                    out += [(cuts[0], b, cuts[1]), (a, cuts[0], cuts[1]), (a, cuts[1], c)]
        tris = out
        if not cut:
            return points, tris


def fret(m, outer, holes, back, front, color, seed=.3, way="board", bevel=.004, fine=None, hidden=False):
    """A board on the current plane with shapes sawn out of it. Outlines are lists of (x, y)."""
    def turn(loop, ccw):
        area = sum(a[0]*b[1]-b[0]*a[1] for a, b in zip(loop[-1:]+loop[:-1], loop))
        return loop if (area > 0) == ccw else loop[::-1]
    first = len(m.points)
    outer, holes = turn(outer, True), [turn(h, False) for h in holes]
    loops = [outer]+holes
    flat_ = [p for loop in loops for p in loop]
    tris = tessellate_polygon([[Vector((x, y, 0)) for x, y in loop] for loop in loops])
    plain = flat_, tris
    if fine:
        flat_, tris = refined(flat_, tris, fine)
    for z, s, up in ((front, 1.02, True), (back, .8, False)):
        if hidden and not up:
            flat_, tris = plain
        ids = [m.point(m.pos(x, y, z), tone(color, s)) for x, y in flat_]
        for a, b, c in tris:
            (x0, y0), (x1, y1), (x2, y2) = flat_[a], flat_[b], flat_[c]
            ccw = (x1-x0)*(y2-y0)-(x2-x0)*(y1-y0) > 0
            m.faces.append((ids[a], ids[b], ids[c]) if ccw == up else (ids[c], ids[b], ids[a]))
    for loop in loops:
        rings = [[m.point(m.pos(x, y, z), tone(color, s)) for x, y in loop] for z, s in (((back, .8), (front, 1.1)) if hidden else ((back, .7), (front-bevel, .9), (front, 1.1)))]
        for a, b in zip(rings, rings[1:]):
            m.strip(a, b)
    if way:
        grained(m, first, way, seed)
    else:
        plainly(m, first)


def leaf_shape(x, y, a, long, wide, n=16):
    """A pointed leaf outline, from its foot at x, y."""
    out = []
    for i in range(n):
        t = i/n*2
        s, k = (t, 1) if t <= 1 else (2-t, -1)
        w = wide*sin(pi*s**.8)**.9 if 0 < s < 1 else 0
        out.append((x+cos(a)*long*s-sin(a)*w*k, y+sin(a)*long*s+cos(a)*w*k))
    return out


def lie_on(m, first, faces_from):
    """What of the model since then is a ground: gives a function that finds its surface from above, or along a way."""
    base = first
    tree = BVHTree.FromPolygons([Vector(p) for p in m.points[base:]], [tuple(i-base for i in f) for f in m.faces[faces_from:]])

    def find(p, way=(0, -1, 0)):
        hit = tree.ray_cast(Vector(p), Vector(way))
        return tuple(hit[0]) if hit[0] else None
    return find


def brush(m, foot, tip, r=.009, color=OAK, paint_="c4483a"):
    """A paint brush, "foot" being the end of its handle."""
    way = unit(sub(tip, foot))
    long = sqrt(sum(k*k for k in sub(tip, foot)))
    ref = X if abs(way[0]) < .8 else Y
    at = lambda t: add(foot, mul(way, long*t))
    first = len(m.points)
    m.sweep([(at(t), r*k, s) for t, k, s in ((0, .3, .8), (.03, .55, 1), (.3, .75, 1), (.55, 1.15, 1.03), (.68, .85, .95))], color, 9, ref)
    m.sweep([(at(t), r*k, s) for t, k, s in ((.67, .92, .8), (.69, 1.02, 1.05), (.78, 1.02, 1), (.8, .95, .85))], BRASS, 10, ref)
    m.sweep([(at(t), r*k, s) for t, k, s in ((.79, .9, .8), (.84, 1.2, 1), (.88, 1.2, 1.05))], "e0c493", 9, ref)
    m.sweep([(at(t), r*k, s) for t, k, s in ((.875, 1.22, .95), (.93, 1.05, 1), (.975, .55, 1.05), (1, .08, 1.1))], paint_, 9, ref)
    plainly(m, first)


def dab(m, at, r, color, seed=0, height=.4):
    """A blob of paint, glue or wax that has settled."""
    first = len(m.points)
    m.profile(at, [(0, r, .85), (r*height*.5, r*.95, .97), (r*height*.9, r*.6, 1.05), (r*height, r*.05, 1.1)], color, 14,
              deform=lambda p, a, i, c: ((at[0]+(p[0]-at[0])*(1+.16*sin(3*a+seed)), p[1], at[2]+(p[2]-at[2])*(1+.16*sin(2*a+seed))), c), caps=False)
    plainly(m, first)


def violet(m, x, y, z, r, color="7d6cab"):
    """A sweet violet in low relief on the current plane: two petals up, two to the sides and a broad lip."""
    for a, long, wide, k in ((1.95, .5, .3, .0), (1.19, .5, .3, .0), (3.45, .46, .27, .004), (-.31, .46, .27, .004), (-pi/2, .56, .38, .007)):
        sprig(m, x+r*.5*cos(a), y+r*.5*sin(a), z+k*r*12, a, r*long, r*wide, color, r*.16)
    sprig(m, x, y-r*.08, z+r*.16, 0, r*.15, r*.13, "f2d48a", r*.1)


def tiny_gnome(m, at, h, coat=TEAL, hat=BRICK, beard=CREAM, facing=0.0, arms=(.4, .4), lean=.12, skirt=False):
    """A gnome whittled from a twig. "h" is its height with the hat, and "arms" how far each is raised."""
    g = Relief()
    first = 0
    if skirt:
        for s in (-1, 1):
            g.sweep([((.035*s, .0, .0), .016, .8), ((.035*s, .05, 0), .02, 1), ((.035*s, .16, 0), .022, .95)], "ead3b0", 9)
            g.sweep([((.035*s, .008, -.012), .017, .8), ((.036*s, .014, .012), .021, 1), ((.037*s, .011, .042), .013, 1.05)], ROSE, 9, Y)
        g.profile(O, finer([(.13, .16, .7), (.115, .178, .95), (.135, .168, 1.05), (.2, .125, 1), (.27, .085, .98), (.34, .088, 1.02), (.42, .07, 1.02), (.46, .035, 1)], 2), coat, 40,
                  deform=lambda p, a, i, c: ((p[0]*(1+.09*sin(9*a)*max(0, .27-p[1])*7), p[1]+.008*sin(9*a)*(p[1] < .2), p[2]*(1+.09*sin(9*a)*max(0, .27-p[1])*7)), mul(c, 1+.1*sin(9*a)*(p[1] < .24))))
        hoop(g, [((.088*cos(a), .285, .088*sin(a)), .011, 1) for a in (k*tau/20 for k in range(20))], CREAM, 6)
    else:
        for s in (-1, 1):
            g.sweep([((.055*s, .03, -.03), .036, .75), ((.057*s, .037, .015), .044, 1), ((.06*s, .034, .06), .036, 1.05), ((.061*s, .03, .088), .012, 1)], "5d4034", 12, Y, soften=True)
            g.sweep([((.052*s, .04, -.005), .037, .8), ((.05*s, .12, 0), .043, 1)], "7a5a44", 12)
        g.profile(O, finer([(.09, .1, .7), (.085, .128, .9), (.1, .134, 1.03), (.2, .124, 1), (.3, .108, 1), (.4, .085, 1.03), (.46, .045, 1)], 2), coat, 28,
                  deform=lambda p, a, i, c: ((p[0]*(1+.02*sin(5*a)), p[1], p[2]*.92), mul(c, 1+.05*sin(5*a))))
        hoop(g, [((.121*cos(a), .215, .112*sin(a)), .0125, .95+.05*(k % 2)) for k, a in ((k, k*tau/24) for k in range(24))], "6a4632", 7)
        board(g, 0, .215, .042, .04, .11, .127, BRASS, 0, None, .008)
    for s, up in zip((-1, 1), arms):
        elbow = (s*(.13+.04*up), .3+.1*up, .02)
        hand = (s*(.14+.09*up), .2+.33*up, .07-.04*up)
        g.sweep([((s*.07, .385, 0), .036, .85), (elbow, .036, 1), (add(mul(elbow, .35), mul(hand, .65)), .034, 1.02), (add(mul(elbow, .04), mul(hand, .96)), .031, 1.05)], coat, 12, Z, soften=True)
        ball(g, hand, (.029, .032, .029), "f0b487", 14)
    # The face, with a round nose and cheeks.
    ball(g, (0, .5, .008), (.088, .085, .082), "f0b487", 22)
    ball(g, (0, .497, .095), (.022, .02, .021), "e88f68", 14)
    for s in (-1, 1):
        ball(g, (s*.05, .485, .066), (.02, .016, .016), "eb9b77", 12)
        ball(g, (s*.031, .525, .083), (.0085, .0115, .006), INK, 10)
        ball(g, (s*.086, .5, 0), (.014, .021, .014), "eaa277", 10)
    if beard:
        for k, (x, long, w) in enumerate(((-.055, .13, .032), (.055, .13, .032), (-.024, .18, .036), (.024, .175, .036), (0, .2, .03))):
            g.sweep([((x*1.1, .478, .07), w*.7, .85), ((x, .44, .092), w, 1), ((x*.8, .478-long*.75, .1), w*.8, 1.02), ((x*.5+.006*(-1)**k, .478-long, .094), .006, 1.05)], beard, 10, X, soften=True)
        for s in (-1, 1):
            g.sweep([((.004*s, .478, .1), .013, .95), ((.04*s, .47, .097), .017, 1.03), ((.07*s, .478, .082), .005, 1.05)], beard, 9, Y, soften=True)
    else:
        ball(g, (0, .49, -.022), (.092, .086, .082), "a8653a", 20)
        rod(g, [(-.022, .475, .083), (0, .467, .087), (.022, .475, .083)], .004, "b5604a", 6, Z)
        for s in (-1, 1):
            g.sweep([((.075*s, .54, -.01), .03, .85), ((.092*s, .46, .01), .027, 1), ((.098*s, .39, .03), .022, .95), ((.095*s, .345, .036), .017, 1.05), ((.094*s, .325, .036), .004, 1.05)], "a8653a", 10, soften=True,
                    deform=lambda p, a, i, c: (p, mul(c, 1+.09*sin(3*a+i))))
    # A tall felt hat with a rolled brim that bends at its tip.
    path = [((0, .545, 0), .1, .75), ((0, .55, 0), .112, .95), ((0, .575, 0), .11, 1.08), ((0, .59, 0), .098, .85), ((0, .68, -.004), .076, 1), ((lean*.12, .78, -.01), .055, 1.03),
            ((lean*.4, .88, -.018), .035, 1.05), ((lean*.8, .96, -.024), .018, 1.08), ((lean, .995, -.026), .005, 1.1)]
    g.sweep(path, hat, 26, X, deform=lambda p, a, i, c: (p, mul(c, 1+.05*sin(3*a+i))))
    plainly(g, first)
    put(m, g, at, spin(Y, facing), size=h)


# --- Hobby corner --------------------------------------------------------------------------

EASEL_TILT = pi*8/180
CANVAS_AT = .935


def begun_picture(m, w, h, z, y0):
    """A beginner's landscape on the linen: loose sepia lines and a few first washes that stop short of the edges."""
    linen = paint("d9c9a6")
    ridge = lambda u: .33+.21*exp(-((u-.64)/.24)**2)+.02*sin(9*u)
    far = lambda u: .47+.09*exp(-((u-.2)/.2)**2)+.03*sin(5*u+1)

    def wash(u, v):
        n = wander(6*u, 5*v, 4)
        a, b = u+.03*wander(7*v, 3*u, 8), v+.03*wander(8*u, 3*v, 9)
        soft = lambda d, q=.02: smooth(-q, q, d)
        inside = soft(min(a-.1, .9-a, b-.13, .88-b), .025)
        c = linen
        c = mix(c, paint("7f9fb0"), .85*inside*soft(b-far(u)-.03)*(1-.85*soft(.085-sqrt(((a-.42)/1.7)**2+(b-.76)**2), .03))*(.82+.25*n))
        c = mix(c, paint("8fa3a0"), .7*inside*soft(far(u)-b)*soft(b-ridge(u)))
        c = mix(c, paint("8a9a58"), .88*inside*soft(ridge(u)-.005-b)*(.85+.25*n))
        c = mix(c, paint("c99a4a"), .9*inside*soft(.255+.05*sin(6*u)-b, .03))
        # The path up to the door, the walls that are still bare, the roof and the tree.
        path = .7-.36*max(0, .54-v)-.05*sin(14*v)
        c = mix(c, paint("dcc08a"), .85*inside*soft(.02+.1*max(0, .54-v)-abs(u-path), .012)*soft(.53-v))
        c = mix(c, paint("e2d3b0"), soft(min(u-.6, .8-u, v-.5, .66-v), .008))
        c = mix(c, paint("b9713f"), .9*soft(min(v-.645, .8-v, .145-abs(u-.7)-.6*(v-.645)), .008))
        c = mix(c, paint("6f8a4e"), .92*soft(1-sqrt(((a-.27)/.115)**2+((b-.62)/.155)**2), .1)*(.88+.25*n))
        return c
    grid(m, w, h, z, wash, 60, 46, (0, y0))

    def line(points, r=.0026, k=0):
        path = bend([((u-.5)*w, y0+(v-.5)*h) for u, v in points], 3) if len(points) > 2 else [((u-.5)*w, y0+(v-.5)*h) for u, v in points]
        rows, last = [], len(path)-1
        for i, (x, y) in enumerate(path):
            (x0, y_0), (x1, y_1) = path[max(0, i-1)], path[min(last, i+1)]
            d = sqrt((x1-x0)**2+(y_1-y_0)**2) or 1
            q = r*(.75+.35*sin(1.7*i+k))*(.55 if i in (0, last) else 1)
            a, b = -(y_1-y_0)/d*q, (x1-x0)/d*q
            c = tone("5f4230", .95+.12*sin(i+k))
            rows.append([m.point((x+a, y+b, z+.0016), c), m.point((x-a, y-b, z+.0016), c)])
        for (a, b), (c, d) in zip(rows, rows[1:]):
            m.faces += [(a, b, d), (a, d, c)]
    span_ = lambda f_, a, b, n: [(a+(b-a)*i/n, f_(a+(b-a)*i/n)) for i in range(n+1)]
    line(span_(ridge, .09, .585, 9), .003)
    line(span_(ridge, .82, .93, 3), .003, 1)
    line(span_(lambda u: far(u)+.008, .39, .57, 4), .002, 2)
    line(span_(lambda u: far(u)+.008, .07, .16, 2), .002, 3)
    # The cottage, with corners that overshoot.
    for k, points in enumerate((((.598, .67), (.602, .485)), ((.8, .67), (.797, .49)), ((.585, .5), (.815, .497)), ((.54, .64), (.86, .648)), ((.545, .63), (.612, .81)),
                                ((.6, .797), (.8, .803)), ((.79, .81), (.862, .635)), ((.745, .8), (.745, .865)), ((.782, .8), (.78, .862)), ((.737, .86), (.79, .862)),
                                ((.672, .5), (.672, .585), (.695, .61), (.718, .585), (.718, .5)), ((.742, .55), (.742, .605)), ((.777, .55), (.777, .605)), ((.735, .605), (.783, .605)), ((.735, .55), (.783, .55)))):
        line(points, .0026, k)
    # The tree: a trunk and one loose line that goes around the crown.
    line([(.252, .35), (.258, .42), (.25, .5), (.235, .55)], .0032)
    line([(.288, .35), (.28, .43), (.286, .5), (.31, .56)], .0032, 2)
    crown = []
    for i in range(29):
        a = -1.3+i*tau/27
        q = 1+.09*sin(8*a)
        crown.append((.272+.118*q*cos(a), .625+.157*q*sin(a)))
    line(crown, .0026)
    # The path and a few strokes of grass.
    line([(.668, .49), (.655, .43), (.6, .35), (.57, .27), (.49, .18)], .0024)
    line([(.722, .49), (.71, .43), (.68, .35), (.67, .27), (.63, .18)], .0024, 2)
    for k, (u, v) in enumerate(((.17, .27), (.38, .24), (.8, .3), (.85, .24), (.44, .32))):
        for q in (-1, 0, 1):
            line([(u+.012*q, v), (u+.021*q, v+.036-.008*abs(q))], .002, k)


def painting_easel():
    m = Relief()
    back = spin(X, -EASEL_TILT)
    f = Relief()
    # Two legs that lean to each other, a crosspiece below and a cap above.
    for s in (-1, 1):
        beam(f, (.375*s, .012, 0), (.093*s, 1.42, 0), .066, .046, HONEY if s < 0 else "cf8f52", .23+.4*(s > 0))
        for y in (.285, 1.4):
            peg(f, (s*(.375-.29*y/1.45), y, .034), .009)
    beam(f, (-.345, .285, .004), (.345, .285, .004), .05, .052, OAK, .3, "board")
    first = len(f.points)
    shaped(f, [(x*.17, 1.4+y) for x, y in ((-1, -.032), (-.5, -.038), (0, -.04), (.5, -.038), (1, -.032), (1.06, 0), (1, .03), (.75, .045), (.5, .07), (.25, .1), (0, .108), (-.25, .1), (-.5, .07), (-.75, .045), (-1, .03), (-1.06, 0))],
           -.03, .034, WALNUT, .01)
    grained(f, first, "board", .7)
    first = len(f.points)
    violet(f, 0, 1.425, .034, .036)
    for s in (-1, 1):
        sprig(f, .058*s, 1.408, .034, pi/2-1.35*s, .03, .015, LEAVES[s > 0], .009)
        sprig(f, .105*s, 1.401, .034, pi/2-1.65*s, .024, .011, LEAVES[2+(s > 0)], .008)
    plainly(f, first)
    # The middle mast that the clamp slides on.
    board(f, 0, .86, .06, 1.12, -.022, .014, "b9774a", .55, "upright", .014)
    # The canvas: linen drawn over a frame of slats and tacked down behind.
    w, h = .656, .5
    y0 = CANVAS_AT
    first = len(f.points)
    ring_ = [(-.018, .3, .7), (-.018, .02, .82), (-.012, .004, .88), (.004, 0, .95), (.013, .003, 1), (.016, .012, 1.04)]
    outline = []
    for i, (sx, sy) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))):
        for k in range(4):
            a = (i+k/3)*pi/2
            outline.append((sx*(w/2-.012)+.012*cos(a), sy*(h/2-.012)+.012*sin(a)))
    dense = []
    for a, b in zip(outline, outline[1:]+outline[:1]):
        n = max(1, round(sqrt((a[0]-b[0])**2+(a[1]-b[1])**2)/.05))
        dense += [(a[0]+(b[0]-a[0])*k/n, a[1]+(b[1]-a[1])*k/n) for k in range(n)]
    rings = []
    for z, inset, s in ring_[1:]:
        rings.append([f.point((x*(1-inset/(w/2)), y0+y*(1-inset/(h/2)), .036+z), tone("d9c9a6", s)) for x, y in dense])
    for a, b in zip(rings, rings[1:]):
        f.strip(a, b)
    f.plane()
    plainly(f, first)
    # The painted side lies at .052. The player's photo hangs at .0597, so the sketch stays below .0545.
    begun_picture(f, w-.024, h-.024, .052, y0)
    clean(f, first)
    # The raw back of the linen shows between the slats.
    first = len(f.points)
    f.plane((0, y0, .031), (-1, 0, 0), Y)
    grid(f, w-.014, h-.014, 0, lambda u, v: tone("d8c6a0", .97+.05*wander(9*u, 7*v, 3)), 12, 9)
    f.plane()
    clean(f, first)
    for s in (-1, 1):
        f.plane((0, y0, .02), (-1, 0, 0), Y)
        board(f, s*(w/2-.034), 0, .05, h-.03, -.008, .008, PINE, .3*s, "upright", .01)
        board(f, 0, s*(h/2-.034), w-.08, .05, -.008, .0065, "d9a062", .4*s, "board", .01)
        f.plane((0, y0, .018), (-1, 0, 0), Y)
        first = len(f.points)
        for k in range(6):
            x = (k-2.5)*.108
            ball(f, f.pos(x, s*(h/2-.012), .002), (.0055, .0055, .004), IRON, 8)
        for k in range(4):
            ball(f, f.pos(s*(w/2-.012), (k-1.5)*.11, .002), (.0055, .0055, .004), IRON, 8)
        plainly(f, first)
    f.plane()
    # A clamp from above with a wing screw.
    top = y0+h/2
    board(f, 0, top+.026, .13, .05, -.03, .072, OAK, .8, "board", .014)
    board(f, 0, top-.002, .1, .018, .0525, .072, OAK, .2, "board", .006)
    wing_nut(f, (0, top+.034, .072), .02, Z)
    put(m, f, O, back)

    at = lambda x, y, z: back((x, y, z))
    # A ledge that lies level, on two brackets.
    ledge = at(0, y0-h/2, .03)
    y = ledge[1]-.006
    zc = ledge[2]
    flat(m, y)
    board(m, 0, -(zc+.03), .86, .135, -.026, 0, HONEY, .12, "board", .016)
    m.plane()
    board(m, 0, y+.004, .87, .044, zc+.09, zc+.108, OAK, .62, "board", .012)
    for s in (-1, 1):
        m.plane((.225*s-.013, 0, 0), DOWN_Z, Y)
        first = len(m.points)
        m.slab([(-(zc+.08), y-.026), (-(zc-.05), y-.026), (-(zc-.03), y-.15), (-(zc-.012), y-.15), (-(zc+.012), y-.09), (-(zc+.05), y-.055)], 0, .026, WALNUT, .006, closed=True)
        grained(m, first, "upright", .3+.2*s)
    m.plane()
    # Paint in mussel and cockle shells, a thimble of brushes, one brush that lies there, and a rag.
    first = len(m.points)
    for k, (x, color, turn) in enumerate(((-.3, "c4483a", .3), (-.22, "e8b04a", -.5), (-.14, "4c7f9c", .2), (-.06, "6d8b50", .7))):
        z = zc+.045+.006*(-1)**k
        shell = Relief()
        scallop(shell, (0, 0, -.036), (0, -1, 0), (0, .06, 1), .068, (("f0d2b8", "d99a7c"), ("f3e6cf", "d8b48c"), ("e9dcc8", "a98f80"), ("e6b49c", "bf7a62"))[k], ribs=8, fine=4)
        dab(shell, (0, -.0135, .004), .026, color, k, .32)
        put(m, shell, (x, y+.0235, z), spin(Y, turn))
    lathe(m, (-.383, y, zc+.04), [(0, .022, .8), (.004, .025, 1), (.012, .0245, .95), (.04, .029, 1), (.052, .031, 1.05), (.056, .034, 1.1), (.06, .032, 1.1), (.057, .027, .8), (.012, .02, .5), (.01, .002, .5)], "b9b4a4", 26,
          deform=lambda p, a, i, c: (p, mul(c, 1-.12*(sin(12*a)*sin(i*1.9) > .3)*(8 < i < 14))))
    for (dx, dz, tx, tz, long), color in zip(((-.012, .006, -.045, .035, .17), (.008, -.004, .03, .015, .2), (.004, .012, .012, .05, .15)), ("c4483a", "4c7f9c", "e8b04a")):
        brush(m, (dx-.383, y+.014, zc+.04+dz), (min(tx, .0)-.383, y+long, zc+.04+tz), .0075, (OAK, BRICK, TEAL)[(dx > 0)+(dz > .01)], color)
    brush(m, (.1, y+.011, zc+.03), (.29, y+.015, zc+.055), .009, SLATE, "8a4f68")
    def fall(u, v):
        # Over the lip of the ledge, with a corner that hangs lower.
        s = u*.21
        x = .335+.115*(v-.5)*(1-.15*u)+.008*sin(6*u+2)
        if s < .085:
            return x, y+.004+.012*max(0, sin(7*v+1))*(1-.6*u)+smooth(.055, .078, s)*.022, zc+.014+s
        d = s-.085
        b = min(1, d/.02)*pi/2
        k = max(0, d-.018)*(1+.35*v)
        return x+.008*sin(12*v)*min(1, k*20), y+.03-.012*(1-cos(b))-k, zc+.099+.018*sin(b)+.007*sin(13*v+1)*min(1, k*18)
    first = len(m.points)
    sheet(m, 26, 18, fall, lambda u, v: mix(paint("efe2c6"), paint(("c4483a", "e8b04a", "4c7f9c")[int(3*v) % 3]), .75*smooth(.5, .62, noise.noise(Vector((5*u+3, 5*v, 2)))+.5)*(u > .2)), False, back=.004)
    plainly(m, first)
    # The third leg swings on a pin and is held by a cord.
    beam(m, at(0, 1.36, -.045), (0, .012, -.475), .06, .046, WALNUT, .37)
    first = len(m.points)
    m.profile(at(0, 1.345, -.045), [(-.075, .008, .8), (-.07, .012, 1), (.07, .012, 1), (.075, .008, .8)], BRASS, 12, X, ref=Y)
    for s in (-1, 1):
        q = at(.062*s, 1.36, -.045)
        m.sweep([(add(q, (0, .035, .04)), .013, .9), (add(q, (0, .0, .012)), .013, 1), (add(q, (0, -.022, 0)), .012, .95)], IRON, 9)
    a, b = at(0, .285, -.026), (0, .285, -.379)
    line = [add(mul(a, 1-t), mul(b, t), (0, -.035*sin(pi*t), 0)) for t in (k/10 for k in range(11))]
    m.sweep([(p, .0062, .92+.12*(i % 2)) for i, p in enumerate(line)], ROPE, 7, X)
    for p in (a, b):
        hoop(m, [(add(p, (.031*cos(t), .027*sin(t), -.003 if p is a else 0)), .0062, 1) for t in (k*tau/16 for k in range(16))], ROPE, 6, Z)
    plainly(m, first)
    # The palette hangs from a peg on one leg.
    p = Relief()
    first = len(p.points)
    outline = []
    for i in range(44):
        a = i*tau/44
        r = 1-.26*exp(-((a-5.45)/.32)**2)+.05*cos(2*a)
        outline.append((.125*r*cos(a), .1*r*sin(a)))
    hole = [(.052+.017*cos(i*tau/16), -.044+.014*sin(i*tau/16)) for i in range(16)]
    fret(p, outline, [hole], -.005, .005, "c98a50", .4)
    for k, color in enumerate(("c4483a", "e8b04a", "f6ead0", "4c7f9c", "6d8b50", "8a4f68")):
        a = .75+k*.5
        blob = Relief()
        dab(blob, O, .0165+.003*sin(3*k), color, k, .42)
        put(p, blob, (.09*cos(a), .068*sin(a), .0045), spin(X, pi/2))
    hang = at(.29, .44, .028)
    # Its thumb hole goes over the peg, so it hangs with that side up.
    turn = spin(Z, 2.27)
    q = turn((.052, -.044, 0))
    put(m, p, sub(add(hang, (0, -.007, .006)), q), turn, back)
    first = len(m.points)
    m.profile(add(hang, (0, 0, -.014)), [(0, .0085, .8), (.028, .0075, 1), (.034, .013, 1.05), (.041, .011, 1.1), (.044, .002, 1.1)], DARK, 12, Z, ref=Y)
    plainly(m, first)
    save(m, "painting_easel")


DOWN_Z = (0, 0, -1)


def wing_nut(m, at, size, out=Y, turn=0.0, color=BRASS):
    """A nut with two rounded ears. "size" is the length of one ear."""
    g = Relief()
    s_ = size
    g.profile(O, [(0, s_*.62, .8), (s_*.12, s_*.68, 1), (s_*.45, s_*.5, 1.04), (s_*.6, s_*.46, 1.05), (s_*.66, s_*.3, .8)], color, 16)
    for s in (-1, 1):
        g.sweep([((s*s_*.3, s_*.3, 0), s_*.2, .9), ((s*s_*.7, s_*.55, 0), s_*.24, 1), ((s*s_*1.05, s_*.95, 0), s_*.3, 1.06), ((s*s_*1.15, s_*1.2, 0), s_*.2, 1.1), ((s*s_*1.17, s_*1.3, 0), s_*.04, 1.1)], color, 10, Z,
                deform=lambda p, a, i, c: ((p[0], p[1], p[2]*.55), c), soften=True)
    plainly(g, 0)
    put(m, g, at, spin(Y, turn), *([spin(X, pi/2)] if out == Z else []))


def flower_press():
    m = Relief()
    w, d = .4, .37

    def corners(w, d, r, wob=0.0):
        out = []
        for i, (sx, sy) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))):
            for k in range(5):
                a = (i+k/4)*pi/2
                out.append((sx*(w/2-r)+r*cos(a)+wob*sin(5*a+i), sy*(d/2-r)+r*sin(a)+wob*cos(4*a+i)))
        return out
    for s in (-1, 1):
        beam(m, (.13*s, .012, -.165), (.13*s, .012, .165), .05, .028, WALNUT, .3+.2*s, "lengthwise", Y)
    for y, color, seed in ((.024, HONEY, .15), (.176, "cf8f52", .6)):
        flat(m, y)
        first = len(m.points)
        m.slab(corners(w, d, .035), 0, .036, color, .009, closed=True)
        grained(m, first, "board", seed)
    # Card, blotting paper and what lies between. No two sheets were cut alike.
    first = len(m.points)
    y = .0602
    layers = [("c9a36c", .0125), ("f2e6cc", .005), ("ead7b4", .005), ("f6ecd6", .0055), ("c9a36c", .0115), ("efe0c0", .005), ("f6ecd6", .005), ("dfe3d0", .005), ("f2e6cc", .0055), ("c9a36c", .0115), ("f6ecd6", .005), ("ead7b4", .006), ("f3dcc8", .005), ("c9a36c", .0275)]
    total = sum(t for _, t in layers)
    for k, (color, t) in enumerate(layers):
        t = t*.1158/total
        flat(m, y)
        card = color == "c9a36c"
        a = .02*sin(k*2.7)
        shape = [(x*cos(a)-z*sin(a)+.004*sin(3*k), x*sin(a)+z*cos(a)+.004*cos(5*k)) for x, z in corners(w-(.055 if card else .075)-.008*(k % 3), d-(.055 if card else .07)-.007*(k % 2), .008)]
        m.slab(shape, 0, t, color, .0016 if not card else .003, closed=True)
        y += t
    m.plane()
    # Petals and leaves that peep out, flat between the sheets.
    def flatly(x, y, z, a, long, wide, color):
        g = Relief()
        n = 9
        rows = []
        for i in range(n+1):
            t = i/n
            q = wide*sin(pi*min(1, t*.86+.1))**.7
            row = [g.point((v*q, .0008+.004*t*t+.002*sin(4*t+v*2)-.0016*abs(v), long*t), tone(color, .86+.18*t-.12*(v == 0)+.05*sin(9*v+3))) for v in (-1, -.5, 0, .5, 1)]
            rows.append(row)
        for p, q in zip(rows, rows[1:]):
            for i in range(4):
                g.faces += [(p[i], q[i+1], p[i+1]), (p[i], q[i], q[i+1])]
        k = len(g.points)
        for i in range(k):
            g.point(add(g.points[i], (0, -.0015, 0)), mul(g.colors[i], .8))
        g.faces += [tuple(i+k for i in f[::-1]) for f in g.faces]
        plainly(g, 0)
        put(m, g, (x, y, z), spin(Y, a))
    for x, y, z, a, long, wide, color in ((-.11, .083, .125, -.1, .075, .024, "7a6aa8"), (-.075, .084, .13, .25, .07, .026, "8d7ab8"), (-.142, .0825, .12, -.5, .062, .022, "e8c25a"),
                                          (.07, .123, .13, .1, .07, .02, "6d8b50"), (.1, .1225, .12, .5, .06, .017, "86a05c"), (.03, .146, .135, -.2, .058, .025, "d98a7c"), (.0, .1465, .135, -.6, .05, .022, "c9705f"),
                                          (.13, .1, -.03, pi/2+.1, .075, .024, "e8c25a"), (.13, .1005, .01, pi/2-.35, .07, .022, "b06f94"), (.13, .147, .08, pi/2, .065, .017, "6d8b50"),
                                          (-.13, .123, -.05, -pi/2, .07, .026, "7a6aa8"), (-.13, .124, -.01, -pi/2+.4, .066, .022, "e8c25a"), (-.13, .083, .05, -pi/2-.2, .06, .018, "86a05c"),
                                          (.05, .1, -.13, pi-.1, .066, .024, "8d7ab8"), (-.06, .146, -.125, pi+.2, .064, .018, "6d8b50")):
        flatly(x, y, z, a, long, wide, color)
    # Four screws that go right through, with their nuts.
    first = len(m.points)
    for i, (sx, sz) in enumerate(((-1, -1), (1, -1), (-1, 1), (1, 1))):
        x, z = .165*sx, .15*sz
        m.profile((x, 0, z), [(.012, .014, .7), (.018, .017, .95), (.026, .015, .9)], BRASS, 14)
        rows = [(.02, .0085, .8)]
        top = .278+.006*sin(5*i)
        k = .2
        while k < top-.004:
            rows += [(k, .0082, .82), (k+.0035, .0098, 1.08)]
            k += .007
        m.profile((x, 0, z), rows+[(top, .0085, 1.05), (top+.004, .004, 1.1)], BRASS, 10)
        m.profile((x, .2118, z), [(0, .024, .75), (.003, .026, 1), (.006, .024, 1.08), (.007, .01, .9)], STEEL, 18)
        wing_nut(m, (x, .2188, z), .028, Y, (.5, -.35, 1.1, .1)[i])
    plainly(m, first)
    # The lid is painted with a wreath, and a pansy in its middle.
    flat(m, .2122)
    first = len(m.points)
    for i in range(16):
        a = i*tau/16
        x, z = .098*cos(a), .09*sin(a)
        sprig(m, x*(1.1 if i % 2 else .9), z*(1.1 if i % 2 else .9), -.001, a+pi/2+(.6 if i % 2 else -.55), .021, .009, LEAVES[i % 4], .0045)
    hoop(m, [(m.pos(.098*cos(a), .09*sin(a), .001), .0025, 1) for a in (k*tau/40 for k in range(40))], "5f7f45", 6)
    for i in range(5):
        a = i*tau/5+.3
        violet(m, .098*cos(a), .09*sin(a), .002, .016, ("d98a7c", "e8c25a", "7d6cab", "e6b0a0", "8fa5c4")[i])
    plainly(m, first)
    first = len(m.points)
    pansy(m, (0, .2135, .004), Y, .055, "7a6aa8")
    plainly(m, first)
    save(m, "flower_press")


def yarn_ball(m, at, r, colors, seed=0, turns=16, n=14):
    """Wool wound around and around itself, a few strands one way and then a few the other."""
    first = len(m.points)
    ball(m, at, (r*.95,)*3, colors[0], 20)
    for i in range(turns):
        group, k = i//4, i % 4
        b = group*GOLDEN+seed
        up = .85*sin(group*1.7+seed)
        axis = unit((cos(b)*sqrt(1-up*up), up, sin(b)*sqrt(1-up*up)))
        side = unit(cross(axis, X if abs(axis[0]) < .7 else Y))
        over = cross(side, axis)
        off = (k-1.5)*.17
        q = r*sqrt(1-off*off)*1.005
        hoop(m, [(add(at, mul(axis, off*r), mul(side, q*cos(a)), mul(over, q*sin(a))), r*.088, .93+.1*sin(3*a+i)) for a in (j*tau/n for j in range(n))], colors[(group+k//2) % len(colors)], 4, axis)
    plainly(m, first)


def mending_basket():
    m = Relief()
    rx, rz, high = .245, .195, .235
    n = 36

    def side(a, y, out=0.0):
        k = .8+.2*smooth(-.03, .16, y)+.03*max(0, y-.16)/.1+out
        return rx*k*cos(a), y, rz*k*sin(a)
    outward = lambda p: unit((p[0]/rx, .0001, p[2]/rz))
    first = len(m.points)
    y = .018
    row = 0
    while y < high-.004:
        weaver(m, [side(i*tau/n, y) for i in range(n)], .0108, (WILLOW, "c49c58", WILLOW)[row % 3] if row not in (6, 7) else "7c8f5e", row, .0055, 4, way=outward, closed=True)
        y += .0186
        row += 1
    for i in range(n//2):
        a = 2*i*tau/n
        m.sweep([(side(a, .008), .0075, .8), (side(a, .1, .012), .0075, .95), (side(a, high, .008), .007, 1)], WILLOW_DARK, 6, X)
    # A foot of thicker rods, a floor, and a dark lining that keeps light out of the gaps.
    for strand in range(2):
        hoop(m, [(add(side(a, .014, .035+.012*cos(9*a+strand*pi)), (0, .006*sin(9*a+strand*pi), 0)), .011, .9+.1*sin(9*a)) for a in (i*tau/54 for i in range(54))], (WILLOW_DARK, "c49c58")[strand], 7)
    m.profile((0, .012, 0), [(0, rx*.8, .5), (.004, rx*.79, .5), (.005, .01, .5)], WILLOW_DARK, 40, deform=lambda p, a, i, c: ((p[0], p[1], p[2]*rz/rx), c))
    rows = [[m.point(side(i*tau/n, y, -.045), tone(WILLOW_DARK, .6)) for i in range(n)] for y in (.012, .1, .19, high)]
    for a, b in zip(rows, rows[1:]):
        m.strip(a, b)
        m.strip(b[::-1], a[::-1])
    for strand in range(3):
        path = []
        for i in range(68):
            a, t = i*tau/68, i*tau*14/68+strand*tau/3
            p = side(a, high, .012+.045*cos(t))
            path.append((add(p, (0, .006+.0115*sin(t), 0)), .0115, .95+.1*sin(t)))
        hoop(m, path, (WILLOW, "c49c58", "e0bd7e")[strand], 6)
    # Two rods twisted into a handle, bound where they meet the rim.
    arch = [(cos(b)*(rx*1.015), high-.05+(.45-.02-high+.05)*sin(b)**.8 if sin(b) > 0 else high-.05, 0) for b in (pi*k/44 for k in range(45))]
    for strand in range(2):
        m.sweep([(add(p, (.0105*cos(i*.75+strand*pi)*(abs(p[0]) > .15 or 1), .0, .0115*sin(i*.75+strand*pi))), .0115, .95+.1*(i % 2)) for i, p in enumerate(arch)], ("c49c58", WILLOW)[strand], 8, Z)
    for s in (-1, 1):
        for k in range(5):
            p = arch[(3+k)] if s > 0 else arch[-4-k]
            q = arch[(4+k)] if s > 0 else arch[-5-k]
            collar(m, p, .0235, .0105, ROPE, unit(sub(q, p)), 14)
    plainly(m, first)
    # Folded mending fills the basket to its rim.
    def heap(u, v):
        a = v*tau
        x, z = rx*.99*u*cos(a), rz*.99*u*sin(a)
        return x, .165+.045*(1-u*u)+.016*noise.noise(Vector((x*13, 3, z*13)))+.008*sin(34*x+20*z), z
    first = len(m.points)
    patch_ = ("b9604c", "dba860", "5f7f93", "8ea070", "d9b98a")

    def cloth(u, v):
        a = v*tau
        x, z = rx*u*cos(a), rz*u*sin(a)
        k = int(3+2*noise.noise(Vector((x*7+2, z*7, 1)))+1.5*sin(9*x+4*z)) % 5
        return mul(paint(patch_[k]), .92+.14*sin(34*x+20*z))
    sheet(m, 10, 44, lambda u, v: heap(max(u, .01), v), cloth)
    plainly(m, first)
    yarn_ball(m, (-.115, .262, -.055), .088, ("c4604a", "d57a60"), 1)
    yarn_ball(m, (.02, .255, -.095), .074, ("e3b254", "eec673"), 2.2)
    yarn_ball(m, (-.13, .24, .078), .062, ("7f9aa8", "9db4be"), 4.1, 14, 14)
    # A strand that wanders over the rim, with its end on the floor.
    rod(m, [(-.12, .292, .105), (-.105, .272, .15), (-.11, .262, .2), (-.12, .2, .228), (-.115, .12, .222), (-.13, .05, .222), (-.115, .011, .245), (-.06, .0065, .255), (-.03, .0065, .235), (-.075, .0065, .222)], .0055, "9db4be", 7, X)
    darning(m)
    # The button tin stands open in the corner.
    tin = Relief()
    first = len(tin.points)
    tin.profile(O, [(0, .052, .7), (.004, .057, .95), (.04, .057, 1), (.043, .0595, 1.08), (.047, .0585, 1.08), (.046, .054, .85), (.03, .053, .6), (.028, .003, .55)], "7d9472", 28)
    for i in range(10):
        a = i*tau/10
        tin.plane((.0572*cos(a), .021, .0572*sin(a)), (-sin(a), 0, cos(a)), (0, -1, 0))
        sprig(tin, 0, 0, 0, .7*(-1)**i, .0125, .0055, "e9dcb4", .0022)
    tin.plane()
    for i in range(14):
        a = i*GOLDEN
        r = .043*sqrt((i+.3)/14)
        b = Relief()
        s = .0135+.004*sin(3*i)
        b.profile(O, [(0, s, .85), (.004, s, 1.08), (.0046, s*.82, 1.05), (.0032, s*.7, .92), (.0032, s*.05, .95)], ("c4483a", "f2e6cc", "4c7f9c", "e3aa4c", "8a4f68", "6d8b50", "d9a9a0")[i % 7], 12)
        for k in range(4):
            q = k*pi/2+.7
            b.profile((s*.28*cos(q), .0034, s*.28*sin(q)), [(0, s*.11, .5), (.0004, s*.1, .5)], INK, 5, caps=False)
            b.cap([b.point((s*.28*cos(q)+s*.1*cos(-e), .0038, s*.28*sin(q)+s*.1*sin(-e)), paint(INK, .5)) for e in (j*tau/5 for j in range(5))])
        put(tin, b, (r*cos(a), .037+.009*(1-(r/.043)**2)+.0025*(i % 3), r*sin(a)), spin((cos(2.1*i), 0, sin(2.1*i)), .33))
    lid = Relief()
    lid.profile(O, [(0, .058, .8), (.001, .0605, 1), (.013, .0605, 1.03), (.017, .056, 1.08), (.018, .04, 1), (.0195, .02, 1), (.02, .002, 1)], "7d9472", 34)
    lid.profile(O, [(.012, .056, .5), (.0115, .003, .55)], "6a7f60", 24)
    lid.faces += [f[::-1] for f in lid.faces[-24*2:]]
    flat(lid, .0182)
    violet(lid, 0, 0, 0, .026, "e9dcb4")
    lid.plane()
    put(tin, lid, (.0, .048, -.053), spin(X, -1.25))
    plainly(tin, first)
    put(m, tin, (.142, .2, -.02), spin(Z, -.1), spin(Y, -.35))
    # A felt leaf that holds the needles hangs over the rim in front.
    felt = Relief()
    first = len(felt.points)
    shaped(felt, leaf_shape(0, .055, -pi/2, .125, .043, 28), -.004, .004, "7f9a5c", .003, .004)
    for k in range(22):
        x, y = leaf_shape(0, .047, -pi/2, .11, .035, 22)[k]
        x2, y2 = leaf_shape(0, .047, -pi/2, .11, .035, 22)[(k+1) % 22]
        felt.cord([(x, y, .0072), (x+(x2-x)*.5, y+(y2-y)*.5, .0076)], .0012, CREAM, 5, Z)
    rod(felt, [(0, .043, .008), (.002, -.01, .0085), (0, -.058, .007)], .0014, CREAM, 5)
    for x0, y0, x1, y1, c in ((-.02, .035, .016, -.024, None), (.022, .02, -.012, -.05, None)):
        felt.sweep([((x0, y0, .0135), .0012, 1), ((x0*.8+x1*.2, y0*.8+y1*.2, .0128), .0017, 1), ((x1, y1, .0085), .001, 1.05)], "b9bcb8", 6, Z)
        hoop(felt, [((x0+.0025*cos(a)*.7, y0+.004+.0055*sin(a), .0135), .001, 1) for a in (k*tau/10 for k in range(10))], "b9bcb8", 5, Z)
    rod(felt, [(-.02, .04, .0135), (-.032, .052, .012), (-.04, .02, .011), (-.047, -.01, .006), (-.04, -.045, .003), (-.05, -.075, .002)], .0017, "c4483a", 5, Z)
    ball(felt, (.026, -.004, .012), (.006, .006, .006), "c4483a", 12)
    plainly(felt, first)
    put(m, felt, (.075, .195, .2065), spin(X, .06), spin(Y, .35))
    save(m, "mending_basket")


def darning(m):
    """A sock drawn over a turned wooden mushroom, with a woven patch half finished over its heel."""
    g = Relief()
    wool, pale = "6f879c", "f0e2c4"
    # The sock runs up from its toe, over the dome of the mushroom, to its cuff.
    path = [((-.17, -.055, .055), .006, .9), ((-.163, -.052, .052), .026, 1), ((-.142, -.04, .045), .036, 1), ((-.112, -.018, .034), .0385, 1), ((-.075, .003, .02), .042, 1), ((-.038, .015, .006), .056, 1), ((0, .016, 0), .066, 1),
            ((.03, .012, -.002), .063, 1), ((.055, .005, -.006), .049, 1), ((.078, -.001, -.012), .042, 1), ((.1, -.004, -.018), .0405, 1), ((.122, -.006, -.023), .042, 1), ((.13, -.007, -.025), .043, .95)]
    rows = []
    for (p, r, s), (q, r1, s1) in zip(path, path[1:]):
        for k in range(2):
            t = k/2
            rows.append((add(mul(p, 1-t), mul(q, t)), r+(r1-r)*t, s))
    rows.append(path[-1])
    last = len(rows)-1

    def knit(p, a, i, c):
        t = i/last
        mid = rows[i][0]
        rib = cos(16*a) if t > .8 else .35*cos(24*a+pi*(i % 2))
        k = 1+.028*rib
        base = paint(pale) if t < .2 or t > .95 or .84 < t < .88 else paint(wool)
        return add(mid, mul(sub(p, mid), k)), mul(base, .93+.09*rib)
    first = len(g.points)
    g.sweep(rows, wool, 40, Y, deform=knit)
    # The handle comes out of the cuff.
    way = unit((.13-.03, -.012, -.025))
    start = (.06, 0, -.01)
    plainly(g, first)
    first = len(g.points)
    g.sweep([(add(start, mul(way, t)), r, s) for t, r, s in finer([(.0, .014, .6), (.07, .014, .7), (.09, .015, 1), (.115, .013, 1), (.14, .018, 1.04), (.158, .021, 1.06), (.17, .017, 1.05), (.176, .003, 1.05)], 2)], "c98a50", 16, Y)
    grained(g, first, "board", .35)
    # The hole in the heel, and threads that weave over it. The last rows are still missing.
    first = len(g.points)
    turn = lambda p: spin(X, .32)((p[0]*.066, p[1]*.066, p[2]*.066))
    ground = lambda u, v, up: add((.0, .016, 0), turn((u*(up), sqrt(max(0, 1-u*u-v*v))*up, v*up)))
    g.plane()
    ring_ = [(ground(.52*cos(a)*(1+.05*sin(5*a)), .5*sin(a), 1.035), .0032, 1) for a in (k*tau/30 for k in range(30))]
    hoop(g, ring_, "d9943f", 6)
    hole = [g.point(ground(.5*q*cos(a), .48*q*sin(a), 1.028), tone("c98a50", .8)) for q in (.02,) for a in (k*tau/18 for k in range(18))]
    prev = hole
    for q in (.35, .7, 1):
        nxt = [g.point(ground(.5*q*cos(a), .48*q*sin(a), 1.028), tone("c98a50", .82)) for a in (k*tau/18 for k in range(18))]
        g.strip(nxt, prev)
        prev = nxt
    g.cap(hole[::-1])
    for i in range(9):
        u = (i-4)*.108
        reach = .5*sqrt(max(0, 1-(u/.54)**2))
        g.sweep([(ground(u, v*reach, 1.052+.012*(-1)**(i+j)), .0026, 1) for j, v in enumerate(k/5-1 for k in range(11))], "eeb04e", 4, X)
    for i in range(6):
        v = -.42+i*.108
        reach = .52*sqrt(max(0, 1-(v/.52)**2))
        g.sweep([(ground(u*reach, v, 1.052-.012*(-1)**(i+j)), .0026, 1.02) for j, u in enumerate(k/5-1 for k in range(11))], "f2c676", 4, Z)
    # The needle waits in the last row.
    a, b = ground(-.62, .22, 1.12), ground(.62, .25, 1.16)
    g.sweep([(a, .0008, 1), (add(mul(a, .5), mul(b, .5), (0, .006, .002)), .002, 1), (b, .0022, 1)], "b9bcb8", 7, Z)
    g.sweep([(p, .0018, 1) for p in bend([b, add(b, (.018, -.012, .012)), add(b, (.01, -.03, .03)), ground(.42, .2, 1.05)], 4)], "eeb04e", 5, Y)
    plainly(g, first)
    put(m, g, (.03, .262, .09), spin(Y, -.18))


# --- The model of the cottage --------------------------------------------------------------

STAND = .62
PLATE = STAND+.022
HOUSE = (.09, -.045)
HALF, DEEP = .215, .155     # Half its length and depth, along the outside of the frame.
FOOT = PLATE+.05            # The top of the stone footing.
EAVE = FOOT+.2
RIDGE = EAVE+.2
DOOR = -.075


def model_cottage():
    m = Relief()
    # A stout bench with turned legs and a shelf for what is not built yet.
    flat(m, STAND)
    tones = (HONEY, "c98a50", "d9a062", "cf8f52")
    for i in range(4):
        a, b = -.375+.1875*i, -.375+.1875*(i+1)
        board(m, .004*sin(5*i), (a+b)/2, .95-.008*(i % 2), .1855, -.036, 0, tones[i], .13+.27*i, "board", .012)
    m.plane()
    for sx in (-1, 1):
        for sz in (-1, 1):
            turned(m, (.4*sx, 0, .305*sz), (.4*sx, STAND-.035, .305*sz), .037, OAK, STOUT, .3+.17*sx+.09*sz)
    for s in (-1, 1):
        m.plane((0, 0, .29*s), (s, 0, 0), Y)
        board(m, 0, STAND-.075, .76, .08, 0, .026, WALNUT, .4*s, "board", .012)
        m.plane((.385*s, 0, 0), (0, 0, -s), Y)
        board(m, 0, STAND-.075, .57, .08, 0, .026, WALNUT, .7*s, "lengthwise", .012)
    flat(m, .155)
    for i in range(3):
        board(m, 0, (i-1)*.205, .82, .2, -.024, 0, ("b9774a", OAK, "b06d42")[i], .2+.3*i, "board", .01)
    m.plane()
    # Spare timber, a roll of plans tied with a ribbon, and a box of shingles.
    for i, (x, z, y, long, c) in enumerate(((-.1, -.17, .17, .5, PINE), (-.07, -.135, .17, .44, HONEY), (-.12, -.1, .17, .47, "d9a062"), (-.08, -.15, .195, .42, "e0b070"), (-.1, -.115, .195, .46, PINE))):
        beam(m, (x-long/2, y, z), (x+long/2, y+.001, z+.012*sin(3*i)), .026, .026, c, .17*i, "board", Y)
    first = len(m.points)
    for k, (r, z, x, c) in enumerate(((.026, .06, -.2, "f3e8cf"), (.022, .115, -.2, "eadbb8"))):
        m.profile((x-.17, .155+r, z), [(0, r*.55, .5), (.0, r*.6, .8), (0, r*.97, 1), (.003, r, 1.02), (.17, r*.98, 1), (.337, r, 1), (.34, r*.97, 1), (.34, r*.6, .8), (.33, r*.5, .5)], c, 20, X, ref=Y)
        rod(m, [(x+.171, .155+r+(r*(1-.12*q/3))*sin(q)*.72, z+(r*(1-.12*q/3))*cos(q)*.72) for q in (j*.6 for j in range(20))], .0016, "d9c7a0", 4, Y, curve=False)
        hoop(m, [((x+.02, .155+r+(r+.002)*cos(a), z+(r+.002)*sin(a)), .0045, 1) for a in (j*tau/22 for j in range(22))], (BRICK, TEAL)[k], 6, X)
    plainly(m, first)
    for s in (-1, 1):
        board(m, .24, .2, .2, .085, .06+.075*s-.007, .06+.075*s+.007, "c98a50", .3*s, "board", .006)
        side_on(m, .24+.093*s)
        board(m, -.06, .2, .136, .085, -.007, .007, "b9774a", .6*s, "lengthwise", .006)
    m.plane()
    first = len(m.points)
    for i in range(17):
        g = Relief()
        g.plane()
        g.slab([(-.021, -.03), (.021, -.03), (.023, .022), (.01, .03), (-.01, .03), (-.023, .022)], -.004, .004, SHINGLES[i % 6], .002, closed=True)
        put(m, g, (.165+.0094*i, .213+.012*sin(5*i), .06+.018*sin(9*i)), spin(Y, pi/2+.12*sin(4*i)), spin(Z, .25))
    plainly(m, first)
    # The plate that the house will stand on: moss and sand on a board, with a path to the door.
    px, pw, pd = .085, .74, .66
    flat(m, STAND)
    board(m, px, 0, pw, pd, 0, .014, WALNUT, .55, "board", .012)
    m.plane()
    rows, columns = 34, 38
    hx, hz = HOUSE

    def ground(u, v):
        x, z = px+(v-.5)*(pw-.03), (u-.5)*(pd-.03)
        rim = min(u, 1-u, v, 1-v)
        near = max(abs(x-hx)-HALF-.03, abs(z-hz)-DEEP-.03)
        path = abs(x-(hx+DOOR)-.05*sin(max(0, z-hz-DEEP)*13)) if z > hz else 9
        lie = 1-smooth(.0, .03, near)
        way = 1-smooth(.036, .05, path)
        lump = .5+.5*noise.noise(Vector((x*15, 1, z*15)))+.35*noise.noise(Vector((x*38, 4, z*38)))
        h = .0205+.012*lump*smooth(0, .06, rim)
        h = h*(1-lie)+.022*lie if lie else h
        h = h*(1-way)+(.0205+.0015*lump)*way
        c = mix(paint("56712f"), paint("839c4a"), lump)
        c = mix(c, paint("dcc49a"), max(lie, way)*(.92+.08*lump))
        return (x, STAND+h*smooth(-.02, .03, rim), z), c
    first = len(m.points)
    sheet(m, rows, columns, lambda u, v: ground(u, v)[0], lambda u, v: ground(u, v)[1], False)
    if sum(cross(sub(m.points[first+1], m.points[first]), sub(m.points[first+columns+1], m.points[first]))) < 0:
        m.faces[-rows*columns*2:] = [f[::-1] for f in m.faces[-rows*columns*2:]]
    # Skirt around the turf.
    edge = [first+j for j in range(columns+1)]+[first+i*(columns+1)+columns for i in range(1, rows+1)]+[first+rows*(columns+1)+j for j in range(columns-1, -1, -1)]+[first+i*(columns+1) for i in range(rows-1, 0, -1)]
    low = [m.point((m.points[i][0], STAND+.012, m.points[i][2]), mul(m.colors[i], .7)) for i in edge]
    high = [m.point(m.points[i], mul(m.colors[i], .85)) for i in edge]
    m.strip(high, low)
    plainly(m, first)
    # The plan of the house in chalk, drawn by hand: walls, an inner wall and the door.
    first = len(m.points)
    y = PLATE+.0012
    def chalk(a, b, seed):
        k = 12
        pts = []
        for i in range(k+1):
            t = i/k
            pts.append((hx+a[0]+(b[0]-a[0])*t+.0018*sin(9*t+seed), y, hz+a[1]+(b[1]-a[1])*t+.0018*cos(8*t+seed)))
        m.sweep([(p, .0036*(1+.22*sin(5*i+seed)), 1.05) for i, p in enumerate(pts)], "fbf5e4", 6, Y, deform=lambda p, a, i, c: ((p[0], y+(p[1]-y)*.45, p[2]), c))
    w, d = HALF-.012, DEEP-.012
    for k, (a, b) in enumerate((((-w-.014, -d), (w+.02, -d)), ((w, -d-.018), (w, d+.012)), ((w+.012, d), (DOOR+.038, d)), ((DOOR-.038, d), (-w-.018, d)), ((-w, d+.014), (-w, -d-.01)), ((.05, -d), (.05, d-.09)), ((.05, d-.035), (.05, d)))):
        chalk(a, b, k)
    chalk((DOOR-.038, d), (DOOR+.02, d-.055), 3)
    m.sweep([((hx+DOOR+.02+.02*sin(q)-.0*q, y, hz+d-.055+.055*(1-cos(q))), .0025, 1.05) for q in (j*pi/20 for j in range(11))], "fbf5e4", 5, Y)
    plainly(m, first)
    tools_beside(m)
    save(m, "model_cottage")
    stage_1()
    stage_2()
    stage_3()
    stage_4()
    stage_5()


SHINGLES = ("8a7a72", "776d72", "94826f", "7f7268", "a08a72", "6e6a74")
FIELD = ("e0cda8", "ead9b8", "d3bd9b", "cbb896", "e4d2ae")


def tools_beside(m):
    """A tiny saw, a glue pot with its brush, a folding rule, a pencil and a piece of chalk on the bench."""
    x0 = -.375
    y = STAND
    saw = Relief()
    first = len(saw.points)
    teeth = []
    for i in range(23):
        teeth.append((-.012+.0068*i, 0 if i % 2 else -.0055))
    flat(saw, 0)
    saw.slab([(-.012, .034)]+teeth+[(.14, .02)], 0, .0032, "aab0b0", .0008, closed=True, exposed=None)
    plainly(saw, first)
    first = len(saw.points)
    outer = [(-.066+.0*k, 0) for k in ()]+[(-.036+.034*cos(a)*(1.08 if cos(a) < 0 else 1.0), .014+.029*sin(a)*(1+.1*sin(2*a))) for a in (k*tau/28 for k in range(28))]
    fret(saw, outer, [[(-.043+.0145*cos(a), .013+.0135*sin(a)) for a in (k*tau/14 for k in range(14))]], -.004, .0085, "b0683e", .5, "board", .003)
    for x, z in ((-.012, .023), (-.012, .008)):
        peg(saw, (x, .0085, -z), .004, Y, BRASS, .0015)
    put(m, saw, (x0+.005, y+.0045, .225), spin(Y, 1.45))
    lathe(m, (x0+.0, y, -.03), [(0, .026, .75), (.004, .031, .95), (.03, .037, 1), (.045, .034, 1.03), (.052, .038, 1.1), (.058, .037, 1.1), (.056, .031, .85), (.045, .029, .6)], "a8593c", 28, caps=False)
    lathe(m, (x0, y+.044, -.03), [(0, .03, .9), (.002, .02, 1), (.0025, .001, 1.02)], "e9cf96", 20, caps=False)
    dab(m, (x0+.03, y+.032, -.012), .009, "e9cf96", 1, 1.0)
    first = len(m.points)
    m.sweep([((x0+.0375, y+.05, -.02), .006, 1), ((x0+.04, y+.03, -.017), .0065, 1), ((x0+.0405, y+.012, -.0155), .0075, 1.03), ((x0+.04, y+.004, -.016), .003, 1.03)], "e9cf96", 9)
    plainly(m, first)
    brush(m, (x0-.045, y+.125, -.07), (x0+.004, y+.046, -.026), .0078, HONEY, "e9cf96")
    # The rule, with its ink marks.
    first = len(m.points)
    turn = spin(Y, .32)
    for k, (a, x) in enumerate(((0, .0), (.32, .0))):
        g = Relief()
        flat(g, 0)
        g.slab([(-.009, 0), (.009, 0), (.009, .125), (-.009, .125)], 0, .005, "ecc878", .0014, closed=True)
        for j in range(11):
            g.slab([(.0085, .008+.011*j), (.0085, .0094+.011*j), (.003 if j % 5 else -.001, .0094+.011*j), (.003 if j % 5 else -.001, .008+.011*j)], .0045, .0054, INK, .0002)
        put(m, g, (x0-.02, y+.0052*k, .06), spin(Y, a-.05))
    peg(m, (x0-.02, y+.0098, .057), .0055, Y, BRASS, .002)
    plainly(m, first)
    first = len(m.points)
    a, b = (x0-.055, y+.0058, -.17), (x0+.05, y+.0058, -.215)
    lay = lambda t: add(mul(a, 1-t), mul(b, t))
    m.sweep([(lay(0), .005, .9), (lay(.05), .0055, 1), (lay(.8), .0055, 1)], TEAL, 6, Y)
    m.sweep([(lay(.8), .0055, 1.05), (lay(.94), .002, 1.05)], "ecc890", 8, Y)
    m.sweep([(lay(.93), .0022, 1), (lay(1), .0003, 1)], INK, 6, Y)
    m.sweep([((x0+.01, y+.006, -.27), .0055, .95), ((x0+.035, y+.006, -.262), .006, 1), ((x0+.037, y+.006, -.261), .004, .95)], "fbf5e4", 10, Y)
    # Shavings that curled off a board.
    for i in range(5):
        cx, cz, s = x0+.02*sin(5*i)+.01, -.115+.03*i-.05*(i > 2), .008+.002*sin(3*i)
        path = [(cx+.012*q/6*(-1)**i, y+s+.0012-s*cos(q), cz+s*sin(q)*(1-.05*q)) for q in (j*.55 for j in range(14))]
        m.sweep([(p, .0052, .95+.1*sin(j)) for j, p in enumerate(path)], "eecb92", 5, X, deform=lambda p, a, j, c, path=path: (add(path[j], mul(sub(p, path[j]), 1), mul(sub(path[j], (path[j][0], y+s, cz)), -.55*abs(cos(a))*0)), c))
    plainly(m, first)


def stage_1():
    m = Relief()
    hx, hz = HOUSE
    first = len(m.points)
    seed = 0
    # Field stones laid dry, two courses, around an earth floor with boards on it.
    for course in range(2):
        for side, (long, deep) in enumerate(((HALF, DEEP), (DEEP, HALF), (HALF, DEEP), (DEEP, HALF))):
            a = side*pi/2
            u, n = (cos(a), 0, -sin(a)), (sin(a), 0, cos(a))
            count = 8 if long == HALF else 6
            edges = [-long-.012+(2*long+.024)*(i+(.11*sin(7*i+side+course*3) if 0 < i < count else 0)+(.35 if course and 0 < i < count else 0))/count for i in range(count+1)]
            edges[-1] = long+.012
            for x0, x1 in zip(edges, edges[1:]):
                seed += 1
                w = (x1-x0)/2
                h = .0145+.001*sin(seed*2.3)
                rock(m, add((hx, PLATE+.0095+.0238*course, hz), mul(u, (x0+x1)/2), mul(n, deep-.013)), (w*1.03, h, .026), seed+900, spin(Y, a), triangles=44, moss=0, square=.66, rough=.05, tones=(FIELD[seed % 5], FIELD[(seed+2) % 5]))
    plainly(m, first)
    flat(m, FOOT-.012)
    for i in range(7):
        board(m, hx, -hz+(i-3)*.0375, 2*HALF-.05, .0368, -.008, 0, (PINE, "d9a062", "c98a50")[i % 3], .2*i, "board", .003)
    m.plane()
    first = len(m.points)
    m.profile((hx, PLATE-.002, hz), [(0, .1, .6), (.034, .1, .6)], "7a5f48", 4)
    # A flat stone in front of the door.
    rock(m, (hx+DOOR, PLATE+.012, hz+DEEP+.032), (.052, .016, .028), 961, triangles=130, moss=.1, square=.6, rough=.05, tones=("cdbfa8", "ddd0b8"))
    plainly(m, first)
    save(m, "model_cottage_1")


POST = .024


def stage_2():
    m = Relief()
    hx, hz = HOUSE
    p = lambda x, y, z: (hx+x, y, hz+z)
    w, d = HALF-POST/2, DEEP-POST/2
    k = 0
    def stick(a, b, wide=POST, thick=POST, face=Z, color=None):
        nonlocal k
        k += 1
        vertical = abs(a[1]-b[1]) > .6*sqrt(sum(q*q for q in sub(a, b)))
        way = "upright" if vertical else "board" if abs(a[0]-b[0]) > abs(a[2]-b[2]) else "lengthwise"
        beam(m, p(*a), p(*b), wide, thick, color or ("a5673f", "9a5c38", "b0713f")[k % 3], .37*k, way, face)
    for s in (-1, 1):
        # Sills, posts and plates along both long sides.
        stick((-HALF, FOOT+POST/2, d*s), (HALF, FOOT+POST/2, d*s))
        stick((-HALF-.012, EAVE-POST/2, d*s), (HALF+.012, EAVE-POST/2, d*s))
        stick((w*s, FOOT+POST/2, -d), (w*s, FOOT+POST/2, d), face=X)
        stick((w*s, EAVE-POST/2, -d), (w*s, EAVE-POST/2, d), face=X)
        for x in (-w, DOOR-.047, DOOR+.047, .085, w) if s > 0 else (-w, -.06, .06, w):
            stick((x, FOOT+.012, d*s), (x, EAVE-.012, d*s))
        stick((w*s, FOOT+.012, -.0), (w*s, EAVE-.012, -.0), face=X)
        # Braces in the corners.
        for z in (-1, 1):
            stick((w*s, FOOT+.12, d*z), (w*s, EAVE-.018, d*z-.07*z), .017, .015, X)
        # Rafters, with a post and a collar in each gable, and pairs in between.
        stick((w*s, EAVE-.01, 0), (w*s, RIDGE-.02, 0), .02, .02, X)
        stick((w*s, EAVE+.088, -.083), (w*s, EAVE+.088, .083), .018, .017, X)
    stick((-w, FOOT+.1, -d), (-.13, EAVE-.018, -d), .017, .015)
    stick((w, FOOT+.1, -d), (.13, EAVE-.018, -d), .017, .015)
    for x in (-w, -.105, 0, .105, w):
        for s in (-1, 1):
            stick((x, EAVE-.006, (DEEP+.012)*s), (x, RIDGE-.004, .002*s), .02, .02, X)
    stick((-HALF-.02, RIDGE-.004, 0), (HALF+.02, RIDGE-.004, 0), .024, .024)
    for s in (-1, 1):
        stick((-HALF-.012, EAVE+.09, .088*s), (HALF+.012, EAVE+.09, .088*s), .016, .016)
    # Treenails where the posts are joined.
    first = len(m.points)
    for s in (-1, 1):
        for x in (-w, w):
            for y in (FOOT+.013, EAVE-.012):
                for q in (-.005, .005):
                    peg(m, p(x+q, y+q, s*(d+POST/2-.0005)), .0032, mul(Z, s), "e0b070", .002)
    for x in (DOOR-.047, DOOR+.047, .085):
        peg(m, p(x, EAVE-.012, d+POST/2-.0005), .0032, Z, "e0b070", .002)
    save(m, "model_cottage_2")


def stage_3():
    m = Relief()
    hx, hz = HOUSE
    inset = .006
    LIME = "f0e2c2"

    def wall(cx, cz, u, half, height, openings, gable=False):
        """One wall, with holes for its windows."""
        n = cross(u, Y)
        m.plane((hx+cx, FOOT, hz+cz), u, Y)
        outer = [(-half, .02), (half, .02), (half, height)]
        if gable:
            outer += [(half*(1-t), height+(RIDGE-.026-FOOT-height)*t) for t in (.3, .6, .9)]+[(-half*(1-t), height+(RIDGE-.026-FOOT-height)*t) for t in (.9, .6, .3)]
        outer += [(-half, height)]
        dense = []
        for a, b in zip(outer, outer[1:]+outer[:1]):
            q = max(1, round(sqrt((a[0]-b[0])**2+(a[1]-b[1])**2)/.03))
            dense += [(a[0]+(b[0]-a[0])*t/q, a[1]+(b[1]-a[1])*t/q) for t in range(q)]
        first = len(m.points)
        fret(m, dense, [[(x+w*a, y+h*b) for a, b in ((-1, -1), (0, -1), (1, -1), (1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0))] for x, y, w, h in openings], -.012, 0, LIME, 0, None, .002, .045)
        plainly(m, first)

    def window(x, y, w, h, shutters=False, box=False, bars=1):
        first = len(m.points)
        grid(m, 2*w, 2*h, -.007, lambda a, b: tone("f3cf86", .8+.28*b), 4, 4, (x, y))
        grid_back = len(m.faces)
        for f in m.faces[-32:]:
            m.faces.append(f[::-1])
        for s in (-1, 1):
            m.slab([(x+s*w-.0045, y-h-.004), (x+s*w+.0045, y-h-.004), (x+s*w+.0045, y+h+.004), (x+s*w-.0045, y+h+.004)], -.014, .0065, CREAM, .0015, closed=True)
            m.slab([(x-w-.004, y+s*h-.0045), (x+w+.004, y+s*h-.0045), (x+w+.004, y+s*h+.0045), (x-w-.004, y+s*h+.0045)], -.014, .007, CREAM, .0015, closed=True)
        m.slab([(x-.0022, y-h), (x+.0022, y-h), (x+.0022, y+h), (x-.0022, y+h)], -.01, .001, CREAM, .0008, closed=True)
        for k in range(bars):
            q = y-h+2*h*(k+1)/(bars+1)
            m.slab([(x-w, q-.0022), (x+w, q-.0022), (x+w, q+.0022), (x-w, q+.0022)], -.01, .0014, CREAM, .0008, closed=True)
        m.slab([(x-w-.01, y-h-.012), (x+w+.01, y-h-.012), (x+w+.01, y-h-.004), (x-w-.01, y-h-.004)], -.002, .014, "a5673f", .002, closed=True)
        plainly(m, first)
        if shutters:
            first = len(m.points)
            for s in (-1, 1):
                sx = x+s*(w*1.5+.007)
                m.slab([(sx-w*.48, y-h), (sx+w*.48, y-h), (sx+w*.48, y+h), (sx-w*.48, y+h)], 0, .0085, "6f9a8a", .002, closed=True)
                for q in (-.55, .55):
                    m.slab([(sx-w*.44, y+h*q-.003), (sx+w*.44, y+h*q-.003), (sx+w*.44, y+h*q+.003), (sx-w*.44, y+h*q+.003)], .007, .0115, "5c8678", .0008, closed=True)
                sprig(m, sx, y, .0085, pi/2, .007, .0045, "f2e6c4", .002)
            plainly(m, first)
    height = EAVE-FOOT-.02
    f = DEEP-inset
    # Front: a door between two posts, and a wide window with shutters.
    wall(0, f, X, HALF-inset, height, [(DOOR, .083, .034, .062), (-.158, .1, .017, .028), (.142, .1, .026, .03)])
    window(-.158, .1, .017, .028)
    window(.142, .1, .026, .03, True)
    first = len(m.points)
    # A round-topped green door of three boards.
    for k in range(3):
        x = DOOR+(k-1)*.0205
        m.slab([(x-.0098, .022), (x+.0098, .022), (x+.0098, .143), (x-.0098, .143)], -.012, -.001, ("3f7f74", "4a8a7c", "3b776d")[k], .0018, closed=True)
    for y in (.045, .122):
        m.slab([(DOOR-.03, y-.005), (DOOR+.03, y-.005), (DOOR+.03, y+.005), (DOOR-.03, y+.005)], -.003, .003, "336a61", .0012, closed=True)
    ball(m, m.pos(DOOR+.022, .082, .004), (.004, .004, .004), BRASS, 10)
    m.slab([(DOOR+.012*cos(a), .1+.012*sin(a)) for a in (j*tau/14 for j in range(14))], -.002, .0015, "f3cf86", .001, closed=True)
    plainly(m, first)
    wall(0, -f, (-1, 0, 0), HALF-inset, height, [(0, .1, .034, .03)])
    window(0, .1, .034, .03, False, bars=1)
    for s in (-1, 1):
        wall((HALF-inset)*s, 0, (0, 0, -s), DEEP-inset, height, [(-.072*s, .095, .022, .028), (.0305, .245, .0135, .015)] if s > 0 else [(.072, .095, .022, .028)], True)
        window(-.072*s, .095, .022, .028)
        if s > 0:
            window(.0305, .245, .0135, .015)
    # A few stones look through the plaster near the ground.
    first = len(m.points)
    for cx, cz, u, spots in ((0, f, X, ((.03, .034), (.052, .034), (.041, .05), (.19, .035), (-.187, .036))), (0, -f, (-1, 0, 0), ((-.1, .036), (-.125, .035), (-.112, .052), (.11, .036), (.133, .036))),
                             (HALF-inset, 0, (0, 0, -1), ((.05, .036), (.075, .036), (.06, .052), (-.1, .035))), (-(HALF-inset), 0, Z, ((.045, .036), (-.05, .036), (-.074, .036), (-.06, .052)))):
        m.plane((hx+cx, FOOT, hz+cz), u, Y)
        for i, (x, y) in enumerate(spots):
            m.mound([(x+.0125*cos(a)*(1+.1*sin(3*a+i)), y+.0082*sin(a)*(1+.12*cos(2*a+i))) for a in (j*tau/12 for j in range(12))], -.0005, (x, y), .0042, FIELD[i % 5], .82)
    plainly(m, first)
    m.plane()
    save(m, "model_cottage_3")


def slope_at(s):
    """The plane of one side of the roof: a corner at the ridge, and the ways along and down."""
    hx, hz = HOUSE
    low, high = (0, EAVE+.004, (DEEP+.012)), (0, RIDGE+.012, 0)
    down = unit(sub(low, high))
    return (hx, RIDGE+.012, hz), (0, down[1], down[2]*s)


ROOF_LONG = .285


def stage_4():
    m = Relief()
    hx, hz = HOUSE
    half = HALF+.036
    for s in (-1, 1):
        origin, down = slope_at(s)
        up = unit(cross((s, 0, 0), mul(down, -1)))
        m.plane(origin, (s, 0, 0), mul(down, -1))
        first = len(m.points)
        m.slab([(-half, -ROOF_LONG), (half, -ROOF_LONG), (half, 0), (-half, 0)], .0, .011, "7a4f38", .002, closed=True)
        for x in (-half, half):
            m.slab([(x-.007, -ROOF_LONG-.006), (x+.007, -ROOF_LONG-.006), (x+.007, .006), (x-.007, .006)], -.02, .022, "a5673f", .003, closed=True)
        m.plane()
        grained(m, first, "board", .3)
        first = len(m.points)
        at = lambda x, t: add(origin, (x, 0, 0), mul(down, t), mul(up, .013))
        left, right = (-half+.004, half-.004) if s > 0 else (half-.004, -half+.004)
        m.tiles((at(left, ROOF_LONG+.004), at(right, ROOF_LONG+.004)), (at(left, .004), at(right, .004)), 8, 13, SHINGLES, .0045)
        # Moss has settled here and there.
        for i in range(15):
            t, x = ((i*.618+.1*s) % 1), -half+.04+(2*half-.08)*((i*.754+.3*(s > 0)) % 1)
            if noise.noise(Vector((x*8, t*3, s*2))) < -.12:
                continue
            c = at(x, .03+(ROOF_LONG-.05)*t)
            m.plane(add(c, mul(up, .0045)), (s, 0, 0), mul(down, -1))
            size = .017+.009*sin(5*i)
            m.mound([(size*1.35*cos(a)*(1+.2*sin(3*a+i)), size*.8*sin(a)*(1+.2*cos(2*a+i))) for a in (j*tau/14 for j in range(14))], -.003, (0, 0), .0095, ("82903c", "a3a343", "748337")[i % 3], .85)
        m.plane()
        plainly(m, first)
    first = len(m.points)
    # Half-round tiles along the ridge.
    for i in range(12):
        x0 = hx-half+(2*half)*i/12
        long = 2*half/12
        m.sweep([((x0-.004, RIDGE+.0165, hz), .0215, .8), ((x0, RIDGE+.0175, hz), .0235, 1.05), ((x0+long*.9, RIDGE+.0155, hz), .0195, 1)], ("b8674a", "c47654", "a95c42")[i % 3], 12, Y)
    plainly(m, first)
    save(m, "model_cottage_4")


def stage_5():
    m = Relief()
    hx, hz = HOUSE
    first = len(m.points)
    # A chimney of small stones that comes up through the back of the roof.
    cx, cz = hx+.12, hz-.05
    seed = 0
    for row in range(8):
        y = EAVE+.115+.0205*row
        for i in range(4):
            seed += 1
            a = i*pi/2+(row % 2)*pi/2
            off = (.0125*cos(a)+.0125*sin(a), 0, .0125*sin(a)-.0125*cos(a))
            rock(m, add((cx, y, cz), off), (.0165+.0015*sin(seed), .0125, .0165+.0015*cos(2*seed)), seed+700, triangles=36, moss=0, square=.6, rough=.05, tones=(FIELD[seed % 5], FIELD[(seed+3) % 5]))
    top = EAVE+.115+.0205*7
    m.profile((cx, top, cz), [(0, .028, .7), (.036, .028, .7)], "b9a486", 4)
    m.plane((cx, top+.012, cz), X, (0, 0, -1))
    m.slab([(-.036, -.036), (.036, -.036), (.036, .036), (-.036, .036)], 0, .012, "c9a98a", .004, closed=True)
    m.plane()
    lathe(m, (cx, top+.022, cz), [(0, .015, .75), (.02, .0125, 1), (.024, .017, 1), (.032, .0165, 1.1), (.033, .011, .8), (.01, .009, .3), (.009, .001, .25)], "c0694a", 18)
    # Moss where it leaves the roof.
    slope = 1.0
    for i in range(7):
        a = i*tau/7
        x, z = cx+.034*cos(a), cz+.034*sin(a)
        yy = RIDGE+.03-(RIDGE-EAVE)/(DEEP+.012)*abs(z-hz)
        ball(m, (x, yy, z), (.0125, .0075, .011), ("82903c", "a3a343")[i % 2], 9)
    # A flag on the ridge, with a leaf sewn on.
    fx = hx-HALF+.02
    lathe(m, (fx, RIDGE+.03, hz), [(0, .009, .8), (.006, .011, 1), (.012, .0055, 1), (.17, .0042, 1), (.196, .004, 1), (.2, .0075, 1.05), (.208, .008, 1.1), (.215, .001, 1.1)], "e0b070", 10, wood="upright")
    y0 = RIDGE+.17

    def flag(u, v):
        return fx+.003+.1*u, y0+(v-.5)*.058*(1-.0*u)-.012*u*u, hz+.0105*sin(6.5*u+.3)*u**.5
    first2 = len(m.points)
    sheet(m, 14, 6, flag, lambda u, v: paint("c4483a") if abs(v-.5) > .19 or u < .1 else paint("e0c08a") if .3 < u < .75 and abs(v-.5) < .12 else paint("c4483a"), False, back=.0025)
    # Whichever side faces +Z, both are cloth.
    m.faces += [f[::-1] for f in m.faces if min(f) >= first2]
    # A tiny neighbor waves from the doorstep.
    tiny_gnome(m, (hx+DOOR+.075, PLATE+.002, hz+DEEP+.075), .128, "4c7f9c", "c4483a", arms=(1.6, .1), facing=.15)
    # A border under the window, hedges beside the wall, and a picket fence along the front.
    def tuft_(x, z, r, tall, color, seed):
        for i in range(9):
            a = i*GOLDEN+seed
            q = r*sqrt((i+.3)/9)
            m.sweep([((x+q*cos(a)*.6, PLATE-.004, z+q*sin(a)*.6), .0032, .8), ((x+q*cos(a), PLATE+tall*(.6+.12*sin(3*i)), z+q*sin(a)), .0055, 1), ((x+q*cos(a)*1.35, PLATE+tall*(1+.15*sin(5*i)), z+q*sin(a)*1.35), .0008, 1.1)], color[i % len(color)], 5)
    for k in range(5):
        x = hx+.062+.036*k
        tuft_(x, hz+DEEP+.036, .012, .036, ("6f9345", "8fae50"), k)
        for j in range(3):
            q = (x+.012*cos(2.1*j+k), PLATE+.036+.009*j, hz+DEEP+.04+.008*sin(2.1*j+k))
            m.cord([(q[0], PLATE, q[2]), q], .0013, "6f9345", 4)
            m.plane(q, X, unit((0, .75, -.6)))
            for a in range(5):
                sprig(m, .005*cos(a*tau/5), .005*sin(a*tau/5), 0, a*tau/5, .0055, .0038, ("d9607a", "8d7ab8", "f0b05a", "f0d9e0", "d9607a")[k], .0025)
            sprig(m, 0, 0, .0018, 0, .0028, .0028, "f7e08a", .0018)
            m.plane()
    # Round box bushes, made of many leaves.
    for x, z, r in ((hx-HALF-.045, hz+DEEP-.01, .032), (hx-HALF-.052, hz+.07, .025), (hx+HALF+.05, hz-.1, .034), (hx+HALF+.045, hz-.03, .024)):
        ball(m, (x, PLATE+r*.8, z), (r*.86, r*.86, r*.86), "557a3f", 14)
        for i in range(44):
            up = 1-1.35*(i+.5)/44
            a = i*GOLDEN
            q = sqrt(max(0, 1-up*up))
            n = (q*cos(a), up, q*sin(a))
            c = add((x, PLATE+r*.8, z), mul(n, r*.86))
            side_ = unit(cross(n, Y if abs(up) < .9 else X))
            m.plane(c, side_, cross(n, side_))
            sprig(m, 0, 0, -.001, 2*i, r*.27, r*.17, ("6d8f47", "7fa253", "5f8440")[i % 3], r*.13)
        m.plane()
    fz = .292
    path_x = hx+DOOR+.05*sin((fz-hz-DEEP)*13)
    k = 0
    x = -.26
    while x < .435:
        if abs(x-path_x) > .042:
            k += 1
            t = .052+.004*sin(3*k)
            m.plane((x, PLATE-.004, fz), (cos(.05*sin(k)), 0, -sin(.05*sin(k))), unit((.05*sin(2*k), 1, 0)))
            m.slab([(-.0072, 0), (.0072, 0), (.0072, t-.009), (0, t), (-.0072, t-.009)], -.003, .003, "f2e6cc", .0014, closed=True)
        x += .0215
    m.plane()
    for a, b in ((-.27, path_x-.045), (path_x+.045, .435)):
        for y in (.018, .036):
            beam(m, (a, PLATE+y, fz-.005), (b, PLATE+y, fz-.005), .006, .005, "e4d3b0", 0, None)
    # A pumpkin and a fly agaric by the corner.
    lathe(m, (hx+HALF+.04, PLATE-.002, hz+DEEP+.05), [(0, .008, .7), (.002, .017, .85), (.012, .0225, 1), (.022, .017, 1.06), (.0255, .006, .95), (.024, .001, .85)], "de8a3c", 40, deform=lambda p, a, i, c: ((hx+HALF+.04+(p[0]-hx-HALF-.04)*(.87+.13*abs(cos(4*a))), p[1], hz+DEEP+.05+(p[2]-hz-DEEP-.05)*(.87+.13*abs(cos(4*a)))), mul(c, .85+.18*abs(cos(4*a)))))
    rod(m, [(hx+HALF+.04, PLATE+.02, hz+DEEP+.05), (hx+HALF+.043, PLATE+.031, hz+DEEP+.052), (hx+HALF+.049, PLATE+.034, hz+DEEP+.052)], .003, "6d8b50", 6)
    plainly(m, first)
    save(m, "model_cottage_5")



# --- The potter's corner -------------------------------------------------------------------

WHEEL = (0, .56, -.13)      # The middle of the wheel head, on its top.
SLIP = "c9a98c"


def potters_wheel():
    m = Relief()
    x0, zb, zf = .4, -.5, .17
    # Four posts in sledge feet that run through to the bench.
    for s in (-1, 1):
        beam(m, (x0*s, .035, -.57), (x0*s, .035, .57), .085, .07, WALNUT, .3+.3*s, "lengthwise", X)
        beam(m, (x0*s, .06, zb), (x0*s, .86, zb), .062, .062, OAK, .2+.3*s)
        beam(m, (x0*s, .06, zf), (x0*s, .515, zf), .062, .062, OAK, .5+.3*s)
        beam(m, (x0*s, .06, .47), (x0*s, .415, .47), .062, .062, OAK, .8+.3*s)
        beam(m, (x0*s, .395, .13), (x0*s, .395, .55), .055, .05, "b5764a", .4*s, "lengthwise", X)
        beam(m, (x0*s, .49, -.53), (x0*s, .49, .2), .055, .05, "b5764a", .7*s, "lengthwise", X)
        # Curved braces, and pegs that hold the joints.
        first = len(m.points)
        m.sweep([((x0*s, .2, zf-.02), .017, .85), ((x0*s, .29, zf-.045), .019, 1), ((x0*s, .39, zf-.12), .019, 1.03), ((x0*s, .468, zf-.23), .016, .95)], WALNUT, 12, X, soften=True)
        grained(m, first, "upright", .3)
        for y, z in ((.49, zb), (.49, zf), (.395, .47), (.395, zf), (.06, zb), (.06, zf), (.06, .47)):
            peg(m, ((x0+.032)*s, y, z), .0105, mul(X, s), "e0b070")
    # Two bearers carry the tray between the side rails.
    for z in (-.13, .13):
        beam(m, (-x0, .4365, WHEEL[2]+z), (x0, .4365, WHEEL[2]+z), .05, .055, WALNUT, .4+z, "board", Y)
    for y, z, c in ((.49, zb, "b5764a"), (.49, zf, "b5764a"), (.2, zb, WALNUT)):
        beam(m, (-x0+.02, y, z), (x0-.02, y, z), .05, .045, c, y+z, "board", Y)
    # A bearing block for the foot of the shaft, on its own beam.
    beam(m, (-x0, .035, WHEEL[2]), (x0, .035, WHEEL[2]), .085, .05, WALNUT, .7, "board", Y)
    lathe(m, (0, .055, WHEEL[2]), [(0, .036, .8), (.008, .034, 1), (.016, .022, 1)], IRON, 20)
    # The splash tray: a shallow tub of clay-stained wood around the wheel head, open at its bottom for the shaft.
    first = len(m.points)

    def stain(p, a, i, c):
        wet = smooth(-.15, .5, noise.noise(Vector((p[0]*7, p[1]*9, p[2]*7))))
        return p, mix(c, paint(SLIP), .75*wet*(4 < i < 24))
    m.profile((0, 0, WHEEL[2]), finer([(.46, .05, .7), (.459, .2, .75), (.462, .3, .85), (.475, .322, .95), (.55, .333, 1), (.578, .336, 1.08), (.586, .328, 1.12), (.58, .317, 1.05), (.55, .312, .9), (.492, .303, .85), (.483, .27, .9), (.482, .16, .92), (.482, .052, .8), (.46, .05, .7)], 2), HONEY, 60, deform=stain, caps=False)
    plainly(m, first)
    first = len(m.points)
    for y, r in ((.49, .3275), (.552, .3355)):
        hoop(m, [((r*cos(a), y, WHEEL[2]+r*sin(a)), .0075, .95) for a in (k*tau/60 for k in range(60))], "6e6872", 7)
    # Splashes of slip, dried on the rim and the bench.
    for i in range(9):
        a = i*GOLDEN
        dab(m, (.326*cos(a), .584, WHEEL[2]+.326*sin(a)), .0085+.004*sin(3*i), SLIP, i, .5)
    for i, (x, z, r) in enumerate(((-.2, .33, .013), (-.27, .37, .008), (.25, .35, .011))):
        dab(m, (x, .4505, z), r, SLIP, i, .25)
    plainly(m, first)
    # The bench, hollowed a little where the potter sits.
    planky = Relief()
    n1, n2 = 22, 9
    rows = []
    for side in (1, -1):
        g = []
        for j in range(n2+1):
            row = []
            for i in range(n1+1):
                u, v = 2*i/n1-1, 2*j/n2-1
                rim = max(abs(u)**12, abs(v)**6)
                y = (.452-.016*max(0, 1-(u/.62)**2)*max(0, 1-v*v*.6)-.012*rim) if side > 0 else .414+.01*rim
                p = (u*.47*(1-.004*abs(v)**8), y, .44+v*.135*(1-.02*abs(u)**8))
                row.append(planky.point(p, tone("cf8f52", (1.0 if side > 0 else .7)+.05*rim)))
            g.append(row)
        for a, b in zip(g, g[1:]):
            for i in range(n1):
                f = [(a[i], b[i], b[i+1]), (a[i], b[i+1], a[i+1])]
                planky.faces += f if side > 0 else [q[::-1] for q in f]
        rows.append(g)
    top, low = rows
    loop = lambda g: [g[0][i] for i in range(n1+1)]+[g[j][n1] for j in range(1, n2+1)]+[g[n2][i] for i in range(n1-1, -1, -1)]+[g[j][0] for j in range(n2-1, 0, -1)]
    planky.strip(loop(top), loop(low))
    grained(planky, 0, "board", .35)
    put(m, planky)
    # The shelf behind, with a rail and a carved back, for what is drying.
    flat(m, .86)
    board(m, 0, .5, .93, .15, -.028, .0, HONEY, .25, "board", .012)
    m.plane()
    for s in (-1, 1):
        beam(m, (x0*s, .72, zb+.02), (x0*s, .835, zb+.07), .035, .03, WALNUT, .3, "upright", X)
    bowed(m, span(-.455, .455, 27), lambda x: .855, lambda x: .9+.055*cos(x*3.4)**2, lambda x: zb-.063, .022, OAK, .6)
    first = len(m.points)
    for s in (-1, 1):
        for k in range(4):
            sprig(m, s*(.045+.055*k), .912-.006*k*k*.5, zb-.053, (pi if s < 0 else 0)+s*(.4*(-1)**k-.08), .03, .012, LEAVES[k], .008)
    for k in range(3):
        a = pi/2+k*tau/3
        sprig(m, .013*cos(a), .92+.013*sin(a), zb-.053, a, .015, .011, "c9705f", .008)
    plainly(m, first)
    # Two pots of its making, one glazed and one still raw, and a tool jar.
    drip = lambda p, a, i, c: (p, mix(c, paint("5c8a86"), .92) if i > 9+2.4*sin(3*a+1)+1.2*sin(7*a) else c)
    lathe(m, (-.24, .86, zb+.005), [(0, .034, .7), (.006, .04, .95), (.03, .054, 1), (.065, .06, 1), (.095, .045, 1), (.115, .031, .98), (.128, .034, 1.05), (.136, .041, 1.1), (.137, .036, 1), (.12, .026, .6), (.1, .003, .45)], "c98662", 44, deform=drip)
    lathe(m, (.03, .86, zb+.01), [(0, .038, .7), (.005, .043, .95), (.025, .062, 1), (.05, .072, 1.02), (.07, .074, 1.06), (.075, .07, 1.08), (.07, .066, .9), (.035, .053, .7), (.018, .03, .7), (.014, .002, .7)], "d3b094", 40,
          deform=lambda p, a, i, c: (p, mul(c, 1+.045*sin(i*2.1))))
    lathe(m, (.26, .86, zb), [(0, .028, .7), (.005, .032, .95), (.04, .034, 1), (.07, .031, 1.02), (.076, .034, 1.08), (.08, .033, 1.08), (.076, .028, .8), (.02, .025, .5), (.016, .002, .5)], "8a5a44", 26)
    first = len(m.points)
    for k, (dx, dz, tall, c) in enumerate(((-.012, .005, .15, "e0b070"), (.01, -.006, .17, OAK), (.002, .012, .13, "c98a50"))):
        a, b = (.26+dx*.6, .885, zb+dz*.6), (.26+dx*2.4, .86+tall, zb+dz*2.2)
        m.sweep([(a, .005, .9), (add(mul(a, .3), mul(b, .7)), .0062, 1), (b, .005, 1.05)], c, 8)
        if k == 0:
            hoop(m, [(add(b, (.011*cos(t), .016+.017*sin(t), 0)), .0022, 1) for t in (j*tau/14 for j in range(14))], STEEL, 5, Z)
        elif k == 1:
            shaped_leaf = Relief()
            shaped(shaped_leaf, leaf_shape(0, 0, pi/2, .045, .014, 14), -.003, .003, "e0b070", .002)
            put(m, shaped_leaf, add(b, (0, -.006, 0)))
        else:
            ball(m, add(b, (0, .006, 0)), (.009, .012, .009), "d9b98a", 10)
    plainly(m, first)
    # The water bowl stands on a corner of the frame, on a bracket, with a sponge.
    flat(m, .53)
    board(m, .355, -.125, .15, .15, -.02, 0, OAK, .5, "board", .014)
    m.plane()
    bx, bz = .37, .125
    lathe(m, (bx, .53, bz), [(0, .034, .7), (.006, .04, .95), (.025, .059, 1), (.05, .067, 1.03), (.058, .0675, 1.1), (.061, .064, 1.1), (.057, .059, .9), (.03, .05, .75)], "7c9a94", 36, caps=False)
    first = len(m.points)
    m.profile((bx, .53, bz), [(.045, .0595, .95), (.0455, .04, 1), (.046, .001, 1.02)], "b9a68c", 30, caps=False)
    m.profile((bx, .53, bz), [(.012, .034, .6), (.002, .034, .6)], "7c9a94", 20)
    clean(m, first)
    first = len(m.points)
    for i in range(1):
        n = 22
        last = None
        for r in range(12):
            b = .05+(pi-.1)*r/11
            row = []
            for j in range(n):
                a = j*tau/n
                w = (sin(b)*cos(a), cos(b), sin(b)*sin(a))
                q = noise.noise(Vector((w[0]*3, w[1]*3, w[2]*3+4)))
                k = 1+.2*q
                row.append(m.point((bx+.022+.034*w[0]*k, .598+.019*w[1]*k, bz-.03+.026*w[2]*k), tone("e6bd6a", .95+.45*q)))
            if last:
                m.strip(last, row)
            else:
                m.cap(row[::-1])
            last = row
        m.cap(last)
    plainly(m, first)
    # A cloth hangs from the side rail.
    def towel(u, v):
        s = (u-.5)*.34
        z = -.33+.13*(v-.5)*(1+.12*abs(s)*4)
        k = abs(s)
        side = 1 if s > 0 else -1
        bend_ = min(1, k/.04)*pi/2
        return -x0-side*.037*sin(bend_)-side*.006*sin(16*v+2*side)*min(1, k*9), .519+.012*cos(bend_)-max(0, k-.03)*(1 if side > 0 else .72), z
    first = len(m.points)
    k = len(m.faces)
    sheet(m, 30, 16, towel, lambda u, v: paint("c4705c") if min(abs(u-.07), abs(u-.12), abs(u-.93), abs(u-.88)) < .017 else paint("ead9b8"), False, back=.005)
    plainly(m, first)
    save(m, "potters_wheel")
    potters_wheel_disc()
    clay_stages()


def potters_wheel_disc():
    """The wheel head, its shaft and the heavy wheel below that is kicked. Its pivot is the middle of the head, on top."""
    m = Relief()
    first = len(m.points)
    m.profile(O, finer([(-.034, .03, .7), (-.034, .12, .75), (-.03, .152, .85), (-.018, .158, 1), (-.006, .157, 1.05), (0, .15, 1.08), (.0, .13, 1), (.0, .1, 1), (.0, .07, 1), (.0, .04, 1), (.0, .01, 1)], 2), "c99a6a", 48, deform=lambda p, a, i, c: (p, mix(c, paint(SLIP), .55*smooth(-.1, .4, noise.noise(Vector((p[0]*14, 2, p[2]*14))))*(i > 8))))
    # Rings scratched for centering.
    for r in (.05, .085, .12):
        hoop(m, [((r*cos(a), .0003, r*sin(a)), .0016, .72) for a in (k*tau/44 for k in range(44))], "a5764c", 5)
    plainly(m, first)
    lathe(m, O, [(-.505, .012, .7), (-.49, .017, .9), (-.44, .02, 1), (-.08, .021, 1), (-.06, .03, .95), (-.034, .036, .95)], "7a5a48", 20, wood="upright")
    lathe(m, O, [(-.075, .031, .8), (-.07, .034, 1), (-.058, .034, 1.04), (-.053, .03, .9)], IRON, 20)
    # The kick wheel: six wedges of oak, with an iron tire and a worn track for the foot.
    y, r = -.44, .285
    for i in range(6):
        a0, a1 = i*tau/6+.007, (i+1)*tau/6-.007
        shape = [(.05*cos(a1), .05*sin(a1)), (.05*cos(a0), .05*sin(a0))]+[(r*cos(a), r*sin(a)) for a in (a0+(a1-a0)*k/10 for k in range(11))]
        flat(m, y)
        first = len(m.points)
        m.slab(shape, -.024, .028, (OAK, "b5764a", "a5673f")[i % 3], .004, closed=True)
        grained(m, first, "board" if i % 3 != 1 else "lengthwise", .17*i)
    m.plane()
    first = len(m.points)
    m.profile((0, y, 0), [(-.0245, r-.01, .5), (-.024, .02, .5)], WALNUT, 40, caps=False)
    m.profile((0, y, 0), [(-.018, .02, .5), (-.0185, r-.01, .5)][::-1], WALNUT, 40, caps=False)
    m.profile((0, y, 0), [(-.026, r-.004, .75), (-.024, r+.007, .9), (.0, r+.009, 1), (.026, r+.007, 1.08), (.03, r-.004, 1)], "6e6872", 60, caps=False)
    m.profile((0, y, 0), [(.03, r-.004, .9), (.026, r-.01, .8)], "6e6872", 60, caps=False)
    m.profile((0, y, 0), [(-.026, r-.01, .7), (-.026, r-.004, .75)], "6e6872", 60, caps=False)
    for i in range(6):
        a = (i+.5)*tau/6
        ball(m, ((r+.008)*cos(a), y, (r+.008)*sin(a)), (.009, .009, .009), "8a828c", 10)
        for q in (.075, .24):
            peg(m, (q*cos(a), y+.0282, q*sin(a)), .008, Y, "e0b070")
    lathe(m, (0, y, 0), [(.026, .062, .8), (.034, .058, 1), (.044, .04, 1.03), (.056, .026, 1), (.066, .02, .9)], WALNUT, 28, wood="board")
    lathe(m, (0, y, 0), [(-.052, .024, .7), (-.044, .05, .85), (-.026, .056, .9), (-.022, .05, .9)], WALNUT, 28, wood="board")
    plainly(m, first)
    save(m, "potters_wheel_disc")


def clay_stages():
    clay = "c98f72"
    # A wet lump, just thrown down and patted into a dome.
    m = Relief()
    n = 56

    def lump(p, a, i, c):
        t = i/30
        k = 1+.05*sin(3*a+1)*(1-t)+.035*noise.noise(Vector((3*cos(a), 9*p[1], 3*sin(a))))
        dent = sum(exp(-((((a-b+pi) % tau)-pi)/.33)**2-((p[1]-h)/.022)**2) for b, h in ((.7, .055), (2.2, .07), (3.7, .05), (5.2, .066)))
        k -= .13*dent
        return (p[0]*k+.006*p[1]/.1, p[1]+.004*sin(2*a)*t, p[2]*k), mul(c, 1-.2*dent+.06*sin(24*p[1]*9+2*sin(a)))
    m.profile(O, finer([(0, .095, .7), (.004, .104, .82), (.02, .108, .95), (.045, .1, 1), (.075, .083, 1.03), (.1, .058, 1.06), (.114, .03, 1.08), (.119, .002, 1.1)], 4), clay, n, deform=lump)
    plainly(m, 0)
    clean(m)
    save(m, "clay_stage_0")

    # Fingers have left a slow spiral up the side.
    def thrown(center_steps):
        def shape(p, a, i, c):
            wave = sin(p[1]*tau/.0165+a)
            k = 1+.011*wave
            return (p[0]*k, p[1], p[2]*k), mul(c, 1+.07*wave)
        return shape
    m = Relief()
    m.profile(O, finer([(0, .055, .7), (.004, .061, .85), (.012, .06, .95), (.024, .071, 1), (.045, .092, 1.02), (.07, .108, 1.03), (.09, .1165, 1.06), (.098, .118, 1.1), (.102, .115, 1.12), (.1, .11, 1.05), (.085, .103, .9), (.06, .09, .84), (.036, .066, .82), (.022, .035, .84), (.02, .002, .86)], 5), clay, n, deform=thrown(0))
    clean(m)
    save(m, "clay_stage_1")
    m = Relief()
    m.profile(O, finer([(0, .052, .7), (.004, .058, .85), (.015, .057, .95), (.05, .075, 1), (.1, .0905, 1.02), (.145, .086, 1.03), (.185, .062, 1.02), (.215, .042, 1), (.235, .0385, 1), (.252, .045, 1.05), (.263, .056, 1.1), (.266, .0565, 1.12), (.265, .052, 1.08), (.25, .04, .85), (.232, .033, .65), (.205, .034, .5), (.19, .002, .42)], 5), clay, n, deform=thrown(0))
    clean(m)
    save(m, "clay_stage_2")


# --- Collector's shelves -------------------------------------------------------------------

def fern_leaf(m, x, y, z, a, long, colors, pairs=9, wide=.36, height=.006, curl=0.0):
    """A pinnate frond in low relief on the current plane."""
    first = len(m.points)
    path = []
    for i in range(pairs+3):
        t = i/(pairs+2)
        b = a+curl*t
        path.append((x+long*t*cos(b), y+long*t*sin(b), b))
    m.sweep([(m.pos(px, py, z+height*.3), long*.012*(1-.7*i/len(path)), 1) for i, (px, py, b) in enumerate(path)], colors[-1], 5, m.n)
    for i in range(1, pairs+2):
        t = i/(pairs+2)
        q = long*wide*sin(pi*min(1, t*.86+.13))**.8*.5
        px, py, b = path[i]
        for s in (-1, 1):
            c = b+s*1.05
            sprig(m, px+q*cos(c), py+q*sin(c), z, c, q, q*.3+long*.006, colors[(i+(s > 0)) % (len(colors)-1)], height)
    px, py, b = path[-1]
    sprig(m, px, py, z, b, long*.05, long*.018, colors[0], height)
    plainly(m, first)


CASE = dict(columns=4, rows=3, w=.24, h=.262, x=.257, y=.284, low=.335, back=-.15, front=.142)


def finds_case():
    m = Relief()
    half, deep = .535, .165
    c = CASE
    y0, y1 = c["low"]-.028, c["low"]+3*c["y"]-.022+.012
    # Sides of framed boards, a planked back, and a base on turned feet.
    for s in (-1, 1):
        side_on(m, s*(half-.013))
        board(m, 0, (y0+y1)/2, 2*deep, y1-y0+.02, -.013, .013, OAK, .3+.2*s, "upright", .01)
        m.plane((half*s, 0, 0), (0, 0, -s), Y)
        for k in range(2):
            first = len(m.points)
            board(m, 0, y0+.23+.42*k, .22, .36, -.002, .009, "c98a50", .1+.3*s+.2*k, "upright", .02)
            fern_leaf(m, 0, y0+.1+.42*k, .009, pi/2, .24, ("7d5a3a", "8a6440", "6e4c30"), 8, .42, .005)
    m.plane()
    for i in range(5):
        x = (i-2)*.207
        m.plane((x, 0, -deep), (-1, 0, 0), Y)
        board(m, 0, (y0+y1)/2, .204, y1-y0, -.012, .008, (WALNUT, "7a4a32", "916040")[i % 3], .2*i, "upright", .008)
    m.plane()
    board(m, 0, y0-.025, 2*half+.03, .055, -deep-.008, deep+.012, OAK, .4, "board", .014)
    board(m, 0, y0-.062, 2*half-.02, .03, -deep, deep-.002, WALNUT, .8, "board", .008)
    # A drawer for labels and tweezers.
    board(m, 0, .185, 2*half-.05, .13, -deep+.004, deep-.016, WALNUT, .4, "board", .012)
    for s in (-1, 1):
        board(m, .255*s, .186, .475, .1, deep-.03, deep, "c98a50", .3+.3*s, "board", .014)
        first = len(m.points)
        whorl_knob(m, (.255*s, .186, deep))
        plainly(m, first)
    board(m, 0, .112, 2*half+.02, .036, -deep-.004, deep+.008, OAK, .15, "board", .012)
    turned_feet(m, half-.05, deep-.05, .1, .046, WALNUT)
    # Shelves and uprights with rounded fronts, then linen in every box.
    for j in range(4):
        y = c["low"]-.011+c["y"]*j
        flat(m, 0)
        board(m, 0, -.0, 2*half-.05, 2*deep-.022, y-.011, y+.0105, ("cf8f52", HONEY)[j % 2], .2+.23*j, "board", .006)
    for i in range(1, 4):
        side_on(m, (i-2)*c["x"])
        board(m, 0, (y0+y1)/2, 2*deep-.03, y1-y0-.02, -.0085, .0085, "c98a50", .3*i, "upright", .006)
    m.plane()
    linen = ("ede0c4", "e6d8bb", "f0e4cb")
    for j in range(3):
        for i in range(4):
            x, y = (i-1.5)*c["x"], c["low"]+c["y"]*j
            seed = i+4*j
            w = c["w"]
            weave = lambda u, v: tone(linen[seed % 3], .97+.05*sin(60*u)*sin(60*v)+.03*wander(5*u, 4*v, seed))
            begin = len(m.points)
            grid(m, w+.008, c["h"]+.004, c["back"], lambda u, v: mul(weave(u, v), 1.12), 9, 9, (x, y+c["h"]/2))
            m.plane((x, y+.0012, 0), X, (0, 0, -1))
            grid(m, w+.008, c["front"]-c["back"]-.004, .0, weave, 9, 9, (0, -(c["front"]+c["back"])/2))
            for q in range(begin, len(m.points)):
                m.regions[q] = (27, 0)
            m.plane()
            # A little paper label below each, with nothing on it but a pressed scrap.
            first = len(m.points)
            ly = y-.0115
            m.slab([(x-.034, ly-.0085), (x+.034, ly-.0085), (x+.034, ly+.0085), (x-.034, ly+.0085)], deep-.012, deep-.0085, "f6ebd0", .0012, closed=True)
            for s in (-1, 1):
                ball(m, (x+.0295*s, ly, deep-.0085), (.0028, .0028, .002), BRASS, 8)
            if j < 3:
                k = seed % 6
                z = deep-.0086
                if k == 0:
                    sprig(m, x, ly, z, .2, .012, .0055, LEAVES[0], .002)
                elif k == 1:
                    ball(m, (x, ly, z), (.0055, .0058, .002), "b9503c", 10)
                elif k == 2:
                    m.sweep([(m.pos(x+.006*cos(t)*(1-t/14), ly+.006*sin(t)*(1-t/14), z+.0006), .0013, 1) for t in (q*.7 for q in range(17))], "a9764c", 5, Z)
                elif k == 3:
                    for q in range(5):
                        b = q*tau/5+pi/2
                        sprig(m, x+.004*cos(b), ly+.004*sin(b), z, b, .0045, .0018, "d9943f", .0015)
                elif k == 4:
                    sprig(m, x-.004, ly, z, .5, .0085, .0032, "7c8fa0", .0018)
                    sprig(m, x+.005, ly, z, -.4, .0085, .0032, "94a5b0", .0018)
                else:
                    ball(m, (x, ly-.001, z), (.0055, .0045, .002), "8a5637", 10)
                    ball(m, (x, ly+.003, z), (.0062, .0025, .0025), "6b4630", 10)
            plainly(m, first)
    # A hood with a carved crest: fronds that unroll to both sides of an ammonite.
    board(m, 0, y1+.012, 2*half+.05, .04, -deep-.012, deep+.022, OAK, .6, "board", .012)
    board(m, 0, y1+.042, 2*half+.075, .028, -deep-.014, deep+.033, HONEY, .1, "board", .012)
    base = y1+.05
    z = deep-.06
    crest = lambda x: base+.07+.1*exp(-(x/.17)**2)+.035*exp(-((abs(x)-.4)/.07)**2)-.03*smooth(.42, .53, abs(x))
    bowed(m, span(-.5, .5, 41), lambda x: base-.004, crest, lambda x: z, .036, OAK, .35)
    first = len(m.points)
    zf = z+.018
    spiral = []
    for k in range(66):
        t = k/65
        a = -.6+t*tau*2.35
        r = .05*(1-t)**.9+.003
        spiral.append(((r*cos(a), base+.082+r*sin(a), zf+.004+.006*t), .0165*(1-t)**.8+.003, .95+.11*(k % 2)))
    m.sweep(spiral, "d9b98a", 12, Z)
    for s in (-1, 1):
        fern_leaf(m, .075*s, base+.045, zf-.001, pi/2-1.32*s, .245, LEAVES, 10, .4, .009, -.12*s)
        path = [(s*(.375+.03*(1-t)*cos(2.6-t*8.5)), base+.075+.03*(1-t)*sin(2.6-t*8.5), zf+.003) for t in (k/26 for k in range(27))]
        m.sweep([((s*.325, base+.03, zf), .006, .95), ((s*.342, base+.055, zf+.001), .0068, 1)]+[(p, .0075*(1-.5*k/26), 1) for k, p in enumerate(path)], LEAVES[0], 8, Z)
    plainly(m, first)
    save(m, "finds_case")


def whorl_knob(m, at):
    """A drawer pull made of a snail shell."""
    x, y, z = at
    rows = []
    for k in range(40):
        t = k/39
        a = 2.2+t*tau*2.2
        r = .017*(1-t)**.9
        rows.append(((x+r*cos(a), y+r*sin(a), z+.012+.012*t), .0135*(1-t)**.8+.0025, .92+.16*t))
    m.sweep(rows, "d6a878", 12, Z, deform=lambda p, a, i, c: (p, mix(c, paint("8a5637"), .5*max(0, sin(a*1+.6))**4)))
    m.profile((x, y, z), [(0, .02, .8), (.006, .016, 1), (.012, .012, .95)], BRASS, 16, Z, ref=Y)


def record_stand():
    m = Relief()
    # A plinth turned from one piece of cherry, on a stepped foot.
    lathe(m, O, [(0, .245, .65), (.008, .258, .85), (.035, .262, 1), (.05, .255, 1.06), (.056, .236, .85), (.075, .232, 1), (.085, .222, 1.05), (.09, .19, .8), (.11, .172, .95), (.15, .16, 1), (.27, .152, 1), (.38, .16, 1), (.42, .175, 1), (.44, .2, 1.03), (.45, .222, .9), (.456, .238, .95), (.49, .245, 1.03), (.508, .24, 1.07), (.516, .22, 1.0), (.517, .15, .95), (.517, .02, .95)],
          "b06a42", 56, wood="upright", seed=.35, steps=2)
    for y, r, c in ((.0935, .188, "e0b070"), (.428, .188, "e0b070")):
        first = len(m.points)
        hoop(m, [((r*cos(a), y, r*sin(a)), .0085, 1+.12*(k % 2)) for k, a in ((k, k*tau/72) for k in range(72))], c, 7)
        plainly(m, first)
    # Feet like acorn cups.
    for i in range(4):
        a = i*pi/2+pi/4
        lathe(m, (.215*cos(a), -.0, .215*sin(a)), [(0, .02, .7), (.004, .034, .9), (.018, .04, 1), (.028, .03, .9)], WALNUT, 18, wood="upright")
    # Bay branches that meet in front, each leaf folded along its rib.
    r_at = lambda y: .155+.05*abs(y-.27)**2*4

    def wrap(u, v, out=0.0):
        """A place on the drum: "u" along it to the right, in metres, and "v" its height."""
        r = r_at(v)+out
        a = u/.155
        return (r*sin(a), v, r*cos(a))

    def bay(u, v, a, long, wide, color):
        first = len(m.points)
        rows = []
        n = 8
        for i in range(n+1):
            t = i/n
            w = wide*sin(pi*min(1, t**.85*.97+.02))**.8
            row = []
            for q in (-1, -.55, 0, .55, 1):
                x, y = long*t, w*q
                lift = .004+.011*sin(pi*t)*(1-.25*abs(q))-.005*(q == 0)+.007*t*t
                row.append(m.point(wrap(u+x*cos(a)-y*sin(a), v+x*sin(a)+y*cos(a), lift), tone(color, .84+.2*t+(.14 if q == 0 else 0)-.05*(q < 0))))
            rows.append(row)
        for p, q in zip(rows, rows[1:]):
            for k in range(4):
                m.faces += [(p[k], q[k+1], p[k+1]), (p[k], q[k], q[k+1])]
        under = [[m.point(add(m.points[i], mul(unit((m.points[i][0], 0, m.points[i][2])), -.005)), mul(m.colors[i], .7)) for i in row] for row in rows]
        for p, q in zip(under, under[1:]):
            for k in range(4):
                m.faces += [(p[k], p[k+1], q[k+1]), (p[k], q[k+1], q[k])]
        plainly(m, first)
    greens = ("6f8a4c", "839c58", "5e7a42", "93a866")
    for s in (-1, 1):
        stem = [(s*(.012+.145*sin(t*pi*.62)), .165+.21*t) for t in (k/12 for k in range(13))]
        rod(m, [wrap(u, v, .006) for u, v in stem], .0045, "7a5a3a", 7, Z, .002)
        for k in range(1, 12):
            (u0, v0), (u, v), (u1, v1) = stem[k-1], stem[k], stem[k+1]
            a = atan2(v1-v0, u1-u0)
            for q in (-1, 1):
                bay(u, v, a+q*(.62+.08*sin(3*k)), .054-.0014*k, .0125, greens[(k*2+q) % 4])
            if k in (4, 7, 9):
                first = len(m.points)
                for e in (-1, 1):
                    ball(m, wrap(u+e*.007, v-.004+.006*e, .0115), (.0065, .0068, .0065), "4a3550", 10)
                plainly(m, first)
        bay(*stem[-1], atan2(stem[-1][1]-stem[-2][1], stem[-1][0]-stem[-2][0]), .045, .011, greens[0])
    # The plaque hangs between them.
    first = len(m.points)
    ringed = []
    for z, k in ((.004, 1.0), (.0095, 1.0), (.0115, .95), (.0095, .9), (.0092, .6), (.0092, .3), (.0092, .02)):
        row = []
        for i in range(40):
            a = i*tau/40
            q = (abs(cos(a))**4+abs(sin(a))**4)**-.25
            row.append(m.point(wrap(.056*q*cos(a)*k, .285+.031*q*sin(a)*k, z), tone("cf9f52", (.8, 1.0, 1.14, .95, 1, 1, 1)[len(ringed)])))
        ringed.append(row)
    for a, b in zip(ringed, ringed[1:]):
        m.strip(a, b)
    m.cap(ringed[-1])
    for s in (-1, 1):
        ball(m, wrap(.045*s, .285, .0105), (.0042, .0042, .0035), "8a6a38", 9)
    # A tiny carrot and beet engraved on it.
    m.plane(wrap(0, .285, .0095), X, Y)
    sprig(m, -.004, -.004, 0, -pi/2, .0145, .0062, "a5742f", .003)
    for k in (-1, 0, 1):
        sprig(m, -.004+.0045*k, .0145, 0, pi/2-.5*k, .008, .0028, "a5742f", .0022)
    m.plane()
    plainly(m, first)
    # The rosette: pleated ribbon, a wooden button and two tails.
    g = Relief()
    first = 0
    for r, z, count, c0, c1 in ((.066, 0, 18, "c4483a", "a93c33"), (.048, .008, 16, "f3e4c3", "e2cfa4"), (.032, .015, 14, "c4483a", "a93c33")):
        inner, outer = [], []
        rings = []
        for q, h in ((.3, .004), (.62, .007), (.94, .0055), (1, .002)):
            row = []
            for k in range(count*4):
                a = k*tau/(count*4)
                fold = sin(count*a)
                row.append(g.point((r*q*(1+.03*fold)*cos(a), r*q*(1+.03*fold)*sin(a), z+h+.0045*fold*q), mix(paint(c0), paint(c1), .5-.5*fold)))
            rings.append(row)
        back = [g.point((r*q*cos(k*tau/(count*4)), r*q*sin(k*tau/(count*4)), z-.002), tone(c1, .7)) for q in (1,) for k in range(count*4)]
        g.strip(back, rings[-1])
        for a, b in zip(rings[::-1], rings[::-1][1:]):
            g.strip(a, b)
        g.cap(rings[0])
        g.cap(back[::-1])
    g.profile((0, 0, .02), [(0, .019, .8), (.005, .02, 1), (.009, .017, 1.06), (.0095, .012, .95), (.0095, .001, 1)], "e3aa4c", 24, Z, ref=Y)
    for k in range(5):
        a = k*tau/5+pi/2
        sprig(g, .006*cos(a), .006*sin(a), .0295, a, .0065, .0032, "8a5a30", .002)
    for s in (-1, 1):
        path = []
        k = len(g.faces)
        def tail(u, v, s=s):
            y = -.03-.115*u
            x = s*(.012+.03*u+.006*sin(5*u))+(v-.5)*.027
            if u > .9:
                y -= .012*abs(v-.5)*2-.006
            return x, y, -.001+.006*sin(6*u+s)-.004*u
        sheet(g, 12, 4, tail, lambda u, v: paint("c4483a") if .22 < v < .78 or True else paint(CREAM), False, back=.0025)
    plainly(g, 0)
    a = .72
    put(m, g, (.2035*sin(a)+.02, .43, .2035*cos(a)+.018), spin(X, -.12), spin(Y, a))
    # A velvet cushion with corded edge and tassels, pressed in where the prize will lie.
    c = Relief()
    cushion(c, O, (.42, .15, .42), lambda u, v: tone("7d3f5c", 1.0), piping="e3b254", seed=0, cord=.0085)
    top = .625
    for i, (x, y, z) in enumerate(c.points):
        # Lay its belly flat on the stand, and hollow its crown.
        r = sqrt(x*x+z*z)
        if y < 0:
            y *= .62
        else:
            y -= .02*exp(-(r/.095)**2)
        c.points[i] = (x, y, z)
    low = min(p[1] for p in c.points)
    put(m, c, (0, .517-low-.006, 0), spin(Y, .0))
    first = len(m.points)
    corner = [p for p in c.points if p[0] > .17 and p[2] > .17]
    cy = sum(p[1] for p in corner)/len(corner)+.517-low-.006
    for sx in (-1, 1):
        for sz in (-1, 1):
            x, z = max(p[0] for p in corner)*sx, max(p[2] for p in corner)*sz
            q = unit((sx, 0, sz))
            at = add((x*.985, cy, z*.985), mul(q, .004))
            ball(m, at, (.0125, .0125, .0125), "e3b254", 14)
            m.sweep([(add(at, (0, -.008, 0)), .008, .9), (add(at, mul(q, .003), (0, -.02, 0)), .0095, .8), (add(at, mul(q, .005), (0, -.026, 0)), .0085, 1), (add(at, mul(q, .008), (0, -.06, 0)), .0155, 1), (add(at, mul(q, .008), (0, -.063, 0)), .012, .8)], "e3b254", 18, X,
                    deform=lambda p, a, i, c_: (p, mul(c_, 1+.16*sin(9*a)*(i > 2))))
    plainly(m, first)
    crown = max(p[1] for p in m.points)
    middle = [p[1] for p in m.points if p[0]**2+p[2]**2 < .02**2]
    print("record_stand: cushion crown", round(crown, 4), "in its hollow", round(max(middle), 4))
    save(m, "record_stand")



def fern_prints():
    m = Relief()
    first = 0
    # Three frames in a row, each made from different wood and hung from the one before with cord.
    frames = ((-.392, .3, .33, .5, OAK, "2f6b52", _maidenhair), (0, .285, .35, .54, WALNUT, "f0e2c0", _harts_tongue), (.392, .3, .33, .5, HONEY, "b9653f", _oak_fern))
    for i, (x, y, w, h, wood, mount, draw) in enumerate(frames):
        back, rail = -.03, .045
        m.plane()
        board(m, x, y, w-.02, h-.02, back, back+.012, "9a6a45", .3*i, "upright", .008)
        first = len(m.points)
        grid(m, w-.06, h-.06, back+.016, lambda u, v: tone(mount, .97+.05*wander(5*u, 6*v, i)), 8, 10, (x, y))
        clean(m, first)
        # Deckled paper, a little askew.
        g = Relief()
        pw, ph = w-.125, h-.145
        outline = []
        for (ax, ay), (bx, by) in zip(((-1, -1), (1, -1), (1, 1), (-1, 1)), ((1, -1), (1, 1), (-1, 1), (-1, -1))):
            for k in range(12):
                t = k/12
                px, py = (ax+(bx-ax)*t)*pw/2, (ay+(by-ay)*t)*ph/2
                j = .0028*noise.noise(Vector((px*60, py*60, i)))
                outline.append((px+j, py+j))
        g.slab(outline, 0, .0035, "f7ecd2", .0012, closed=False)
        grid(g, pw-.004, ph-.004, .0038, lambda u, v: mul(paint("f7ecd2"), 1.0+.03*wander(6*u, 6*v, 2*i)), 9, 12)
        draw(g, .0042)
        clean(g, 0)
        put(m, g, (x, y, back+.0162), spin(Z, (.018, -.012, -.02)[i]))
        # The frame. Its rails are mitred by eye: they lap over one another.
        if i == 0:
            for s in (-1, 1):
                m.plane()
                board(m, x+s*(w-rail)/2, y, rail, h, back, .018, wood, .2+.4*s, "upright", .012)
                board(m, x, y+s*(h-rail)/2, w+.026, rail, back+.003, .026, "b5764a", .5+.3*s, "board", .012)
                for t in (-1, 1):
                    peg(m, (x+s*(w-rail)/2, y+t*(h-rail)/2, .026), .0075, Z, "e0b070")
        elif i == 1:
            # Carved from one board, with a wavy inner edge and leaves in its corners.
            outer = []
            for a in range(56):
                b = a*tau/56
                q = (abs(cos(b))**9+abs(sin(b))**9)**(-1/9)
                outer.append((x+w/2*q*cos(b), y+h/2*q*sin(b)))
            hole = []
            for a in range(56):
                b = a*tau/56
                q = (abs(cos(b))**7+abs(sin(b))**7)**(-1/7)*(1+.012*cos(12*b))
                hole.append((x+(w/2-rail)*q*cos(b), y+(h/2-rail)*q*sin(b)))
            fret(m, outer, [hole], back, .022, wood, .45, "upright", .008, .06)
            for sx in (-1, 1):
                for sy in (-1, 1):
                    first = len(m.points)
                    a = atan2(sy, sx)
                    for t in (-.75, 0, .75):
                        sprig(m, x+sx*(w/2-.029)-sx*.011*(abs(t) > 0)+.0*t, y+sy*(h/2-.029)-sy*.011*(abs(t) > 0), .0215, a+pi+t*1.25 if t else a, .021 if t else .017, .009, "c08a5a", .008)
                    plainly(m, first)
        else:
            # Round twigs, lashed where they cross.
            for s in (-1, 1):
                first = len(m.points)
                m.sweep([((x+s*(w-rail)/2+.003*sin(5*t+s), y-h/2-.018+(h+.036)*t, -.006), .0215*(1+.07*sin(9*t+s)), .95+.05*sin(12*t)) for t in (k/9 for k in range(10))], wood, 16, Z)
                grained(m, first, "upright", .3+.3*s)
                first = len(m.points)
                m.sweep([((x-w/2-.018+(w+.036)*t, y+s*(h-rail)/2+.003*sin(6*t+2*s), .008), .0205*(1+.07*sin(8*t+2*s)), .95+.05*sin(11*t)) for t in (k/8 for k in range(9))], "cf8f52", 16, Y)
                grained(m, first, "board", .6+.3*s)
                first = len(m.points)
                for t in (-1, 1):
                    c = (x+s*(w-rail)/2, y+t*(h-rail)/2, .001)
                    for d in (-1, 1):
                        for e in (-.007, .0, .007):
                            u = unit((1, d, 0))
                            v = unit((-d, 1, 0))
                            hoop(m, [(add(c, mul(v, e), mul(u, .0335*cos(a)), (0, 0, .031*sin(a))), .0042, 1) for a in (k*tau/16 for k in range(16))], ROPE, 5, v)
                plainly(m, first)
    # Rings and cord between them, and a loop on the wall for each.
    first = len(m.points)
    for x0, x1 in ((-.392+.165, -.175), (.175, .392-.165)):
        for y in (.17, .43):
            for x, s in ((x0, 1), (x1, -1)):
                m.sweep([((x-.012*s, y, -.012), .005, .9), ((x+.004*s, y, -.012), .005, 1)], BRASS, 9, Y)
                hoop(m, [((x+s*(.011+.0085*cos(a)), y+.0085*sin(a), -.012), .003, 1) for a in (k*tau/16 for k in range(16))], BRASS, 6, Z)
            mid = (x0+x1)/2
            for k in (-1, 1):
                m.sweep([((x0+.017+(x1-x0-.034)*t, y-.008*sin(pi*t)+.002*k*cos(9*t), -.012+.003*k*sin(9*t)), .003, .95+.08*(j % 2)) for j, t in enumerate(q/8 for q in range(9))], ROPE, 6, Y)
            m.sweep([((mid-.006, y-.006, -.012), .003, .9), ((mid, y-.007, -.009), .0068, 1), ((mid+.006, y-.007, -.012), .003, .9)], ROPE, 8, Y)
    plainly(m, first)
    save(m, "fern_prints")


def _maidenhair(g, z):
    """Adiantum: thin black stalks that fork, each side stalk with fans on hair-fine stems."""
    black = "3c2b28"
    ink = ("4f7f55", "6b9663", "5f8c5a")
    foot = (.0, -.165)
    main = bend([(foot[0], foot[1], z), (.006, -.09, z), (-.004, .0, z), (.008, .085, z), (.004, .135, z)], 5)
    g.sweep([(p, .0021*(1-.6*i/len(main)), 1) for i, p in enumerate(main)], black, 5, Z)

    def fan(x, y, a, size, k):
        # A wedge with a scalloped outer edge, on a stalk at its point.
        stem = (x-.45*size*cos(a), y-.45*size*sin(a))
        g.sweep([((*stem, z), .0008, 1), ((x, y, z+.0006), .0007, 1)], black, 4, Z)
        ids = [g.point((x, y, z+.0008), tone(ink[k % 3], .82))]
        prev = None
        n = 12
        for r, up in ((.55, .0032), (1, .0018)):
            row = []
            for j in range(n+1):
                t = -1.02+2.04*j/n
                q = size*r*(1-.16*t*t)*(1-.07*(r == 1)*(j % 4 == 0))
                row.append(g.point((x+q*cos(a+t), y+q*sin(a+t), z+up), tone(ink[k % 3], (.95 if r < 1 else 1.12)+.05*(j % 2))))
            if prev:
                for j in range(n):
                    g.faces += [(prev[j], row[j], row[j+1]), (prev[j], row[j+1], prev[j+1])]
            else:
                for j in range(n):
                    g.faces.append((ids[0], row[j], row[j+1]))
            prev = row
    k = 0
    for i, (t, long, s) in enumerate(((.26, .078, 1), (.34, .085, -1), (.46, .078, 1), (.55, .074, -1), (.66, .06, 1), (.75, .054, -1), (.85, .036, 1), (.9, .032, -1))):
        p = main[int(t*(len(main)-1))]
        a = pi/2-s*.95
        side = [(p[0]+long*q*cos(a+s*.35*q), p[1]+long*q*sin(a+s*.35*q), z) for q in (j/6 for j in range(7))]
        g.sweep([(q, .0012, 1) for q in side], black, 4, Z)
        count = 3 if long > .07 else 2
        for j in range(1, count+1):
            q = side[round(6*j/(count+.4))]
            b = atan2(side[3][1]-p[1], side[3][0]-p[0])
            for e in (-1, 1):
                k += 1
                size = .0205-.0025*j+.001*sin(k)
                fan(q[0]+.0085*cos(b+e*1.15), q[1]+.0085*sin(b+e*1.15), b+e*.95, size, k)
        k += 1
        fan(side[-1][0]+.005*cos(b), side[-1][1]+.005*sin(b), b, .019, k)
    fan(main[-1][0], main[-1][1]+.006, pi/2, .021, 1)


def _harts_tongue(g, z):
    """Asplenium scolopendrium: whole, wavy straps with a heart-shaped foot, and spore stripes on one that lies face down."""
    for i, (x0, lean, long, wide, c, spores) in enumerate(((-.012, .42, .27, .0225, "5f8a4c", False), (.012, -.5, .25, .021, "6f9a58", True), (0, -.03, .325, .025, "4f7a45", False))):
        foot = (x0*.6, -.172)
        n = 22
        rows = []
        lift = .0012*i
        at = lambda t: (foot[0]+(x0-foot[0])*t-long*sin(lean*t)*t**.8, foot[1]+long*t*cos(lean*t*.9))
        for k in range(n+1):
            t = .16+.84*k/n
            p, q = at(min(1, t+.01)), at(t-.01)
            u = unit((p[0]-q[0], p[1]-q[1], 0))
            side = (-u[1], u[0])
            w = wide*(sin(pi*min(1, (t-.16)/.84*.62+.38))**.75)*(1.0+.2*exp(-((t-.19)/.03)**2)) if k < n else .0008
            row = []
            for v in (-1, -.55, -.08, .08, .55, 1):
                wave = 1+.09*sin(k*1.7+(v > 0)*1.3)*(abs(v) == 1)
                c0 = at(t)
                high = z+lift+.0018+.003*(1-v*v)*(1 if abs(v) > .1 else .55)+.0013*sin(k*1.7+2*v)*abs(v)
                row.append(g.point((c0[0]+side[0]*w*v*wave, c0[1]+side[1]*w*v*wave, high), tone(c, .92+.13*abs(v)+(.3 if abs(v) < .1 else 0)+.05*(k % 2))))
            rows.append(row)
        for a, b in zip(rows, rows[1:]):
            for j in range(5):
                g.faces += [(a[j], b[j], b[j+1]), (a[j], b[j+1], a[j+1])]
        g.sweep([((*at(t), z+lift+.0015), .0024-.001*t, 1) for t in (0, .06, .12, .18)], "6b4a35", 6, Z)
        if spores:
            for k in range(4, 19):
                t = .16+.84*k/n
                c0, c1 = at(t), at(t+.02)
                u = unit((c1[0]-c0[0], c1[1]-c0[1], 0))
                w = wide*sin(pi*min(1, (t-.16)/.84*.62+.38))**.75
                for s in (-1, 1):
                    a = (c0[0]-u[1]*w*.2*s, c0[1]+u[0]*w*.2*s, z+lift+.0052)
                    b = (c0[0]-u[1]*w*.74*s+u[0]*.006, c0[1]+u[0]*w*.74*s+u[1]*.006, z+lift+.0042)
                    g.sweep([(a, .0009, 1), (b, .0009, 1)], "8a5a35", 4, Z)


def _oak_fern(g, z):
    """Gymnocarpium: one thin stalk and three triangular fronds that lie flat, each cut twice."""
    ink = ("6f9e52", "83b060", "5f8f48")
    stalk = [(.02, -.172, z), (.012, -.11, z), (.002, -.05, z), (0, -.012, z)]
    g.sweep([(p, .0021-.0003*i, 1) for i, p in enumerate(bend(stalk, 4))], "4a3630", 5, Z)

    def pinna(x, y, a, long, k):
        # A narrow leaflet, lobed like an oak leaf.
        n = 10
        left, right = [], []
        for i in range(n+1):
            t = i/n
            w = long*.21*(1-t)**.6*(.75+.32*abs(sin(t*pi*4.5+.5)))+.0006
            left.append((t*long, w))
            right.append((t*long, -w))
        put_ = lambda u, v, h: g.point((x+u*cos(a)-v*sin(a), y+u*sin(a)+v*cos(a), z+h), tone(ink[k % 3], .9+.18*(h < .002)+.05*(k % 2)))
        rows = [(put_(u, w, .0012), put_(u, 0, .0036), put_(u, -w, .0012)) for (u, w) in left]
        for p, q in zip(rows, rows[1:]):
            for j in range(2):
                g.faces += [(p[j], p[j+1], q[j+1]), (p[j], q[j+1], q[j])]

    def triangle(x, y, a, long, k):
        g.sweep([((x+long*t*cos(a), y+long*t*sin(a), z+.0008), .0014*(1-.6*t), 1) for t in (0, .3, .6, .95)], "5a6b38", 4, Z)
        for i in range(8):
            t = .1+.105*i
            q = long*.56*(1-t)**.95+.004
            for s in (-1, 1):
                pinna(x+long*t*cos(a), y+long*t*sin(a), a+s*(1.2-.35*t), q, k+i+(s > 0))
        pinna(x+long*.9*cos(a), y+long*.9*sin(a), a, long*.12, k)
    triangle(0, -.012, pi/2, .165, 0)
    triangle(0, -.014, pi/2-1.36, .092, 1)
    triangle(0, -.014, pi/2+1.36, .092, 2)


def shell_tray():
    m = Relief()
    w, d = .5, .36
    # A tray hollowed from one board: feet, floor, rounded sides and two crossing slats.
    for s in (-1, 1):
        beam(m, (.17*s, .01, -.14), (.17*s, .01, .14), .036, .02, WALNUT, .3*s, "lengthwise", Y)
    def superellipse(a, rw, rd, e=5):
        q = (abs(cos(a))**e+abs(sin(a))**e)**(-1/e)
        return rw*q*cos(a), rd*q*sin(a)
    flat(m, .02)
    first = len(m.points)
    m.slab([superellipse(i*tau/60, w/2-.006, d/2-.006) for i in range(60)], 0, .012, "b9774a", .004, closed=True)
    grained(m, first, "board", .2)
    m.plane()
    first = len(m.points)
    n = 88
    rings = []
    for y, inset, k in ((.022, .004, .75), (.03, 0, .9), (.055, -.001, 1), (.066, .002, 1.08), (.07, .008, 1.1), (.067, .015, 1.04), (.06, .0175, .92), (.034, .019, .8)):
        row = []
        for i in range(n):
            a = i*tau/n
            x, z = superellipse(a, w/2-inset, d/2-inset)
            dip = -.016*exp(-((abs(x)-w/2)/.06)**2)*exp(-(z/.055)**2)*(y > .05)
            row.append(m.point((x, y+dip, -z), tone(HONEY, k)))
        rings.append(row)
    for a, b in zip(rings, rings[1:]):
        m.strip(a, b)
    grained(m, first, "board", .3)
    for x in (-.077, .083):
        side_on(m, x)
        board(m, 0, .044, d-.036, .03, -.005, .005, "c98a50", .5+x, "lengthwise", .006)
    m.plane()
    board(m, 0, .043, w-.036, .029, -.005+.004, .005+.004, "c98a50", .8, "board", .006)
    # Each box is lined with something: sand, felt, moss-green cloth.
    felt = ("d9c49c", "5f7f86", "e6d6b2", "7d9472", "d9c49c", "8a5a68")
    boxes = []
    for j, z in enumerate((-.081, .088)):
        for i, (x, bw) in enumerate(((-.156, .145), (.003, .148), (.158, .138))):
            k = i+3*j
            boxes.append((x, z))
            first = len(m.points)
            flat(m, .0335)
            sandy = k in (0, 4)
            g = .148
            grid(m, bw+.002, g, 0, lambda u, v: tone(felt[k], .95+(.12*noise.noise(Vector((40*u, 40*v, k))) if sandy else .02*sin(40*u))), 10, 10, (x, -z), .0015 if sandy else 0)
            m.plane()
            for q in range(first, len(m.points)):
                # Trimmed to the round corners of the tray.
                px, py, pz = m.points[q]
                over = ((abs(px)/(w/2-.012))**5+(abs(pz)/(d/2-.012))**5)**.2
                if over > 1:
                    m.points[q] = (px/over, py, pz/over)
            clean(m, first)
    y = .034
    first = len(m.points)

    def lay(part, x, z, turn, *before, h=0.0):
        put(m, part, (x, y+h, z), *before, spin(Y, turn))
    # Scallops, one of them chipped, one showing its inside.
    for x, z, r, turn, k, chip in ((-.185, -.105, .036, .5, 0, .35), (-.13, -.075, .042, -.4, 1, 0), (-.188, -.05, .028, 1.1, 2, -.4)):
        g = Relief()
        scallop(g, (0, 0, r*.5), (0, 1, 0), (0, .04, -1), r, (("f0d2b8", "d9826a"), ("f3e6cf", "c98f62"), ("e6b49c", "b9604c"))[k], chip, 9, 5)
        lay(g, x, z, turn, h=.0015)
    # Whelks.
    for x, z, r, turn, c in ((-.035, -.085, .021, .6, ("e9d3b0", "b5764a")), (.03, -.1, .017, -1.9, ("d9c3a4", "8a6a58")), (.02, -.05, .019, 2.6, ("efdcc0", "c98f62"))):
        g = Relief()
        whelk(g, (0, 0, 0), (1, .06, 0), r, c)
        # Its mouth opens to the side.
        g.sweep([((.35*r, 0, .3*r), .5*r, .95), ((0, -.02*r, .28*r), .62*r, 1), ((-.45*r, -.06*r, .2*r), .5*r, 1), ((-.95*r, -.12*r, .1*r), .27*r, 1), ((-1.35*r, -.16*r, .04*r), .13*r, 1.05), ((-1.5*r, -.17*r, .02*r), .04*r, 1.05)], c[0], 14, Y, soften=True)
        g.sweep([((.12*r, .3*r, .76*r), .05*r, .9), ((-.1*r, .28*r, .74*r), .2*r, .95), ((-.45*r, .2*r, .56*r), .21*r, .9), ((-.95*r, .04*r, .29*r), .09*r, .9), ((-1.2*r, -.04*r, .17*r), .03*r, .9)], "a8604a", 12, Y, soften=True)
        low = min(p[1] for p in g.points)
        lay(g, x-.012*cos(turn), z+.012*sin(turn), turn, h=-low)
    # Cockles: plump, with strong ribs.
    for x, z, r, turn, c in ((.125, -.1, .027, .3, ("f0e0c4", "c98a62")), (.182, -.105, .023, -.8, ("e9c9a4", "b0654a")), (.15, -.05, .029, 2.4, ("f3e8d4", "d6a06c")), (.2, -.055, .019, 1.2, ("ead0b0", "a8603f"))):
        # The ribs run out from the beak over a plump back, and the rim lies flat all around.
        g = Relief()
        grid_ = []
        count, ribs = 9, 9
        for i in range(count):
            k = .02+.98*i/(count-1)
            row = []
            for j in range(ribs*3+1):
                t = (j/(ribs*3)*2-1)*1.38
                rib = -cos(j*tau/3) if j % 3 else -1
                reach = 1.66*r*cos(t)**.62*k*(1+.02*rib*k)
                high = r*.8*sin(pi*(.17+.83*k))**.72*(1-.25*(abs(t)/1.38)**2)*(1+.045*rib) if k < 1 else 0
                row.append((reach*sin(t), max(0, high), r*.83-reach*cos(t)))
            grid_.append(row)

        def tint(i, j, c=c, ribs=ribs):
            rib = -cos(j*tau/3) if j % 3 else -1
            return mul(mix(paint(c[0]), paint(c[1]), .75*max(0, sin(i*1.35))**2), .95+.11*rib)
        found_sheet(g, grid_, Y, .0012, tint)
        ball(g, (0, r*.4, r*.76), (r*.2, r*.22, r*.24), c[0], 12)
        lay(g, x, z, turn)
    # Sea glass, worn round.
    for i, (x, z, r, c) in enumerate(((-.2, .05, .019, "7fb3a2"), (-.155, .045, .0215, "a9cdd6"), (-.112, .055, .017, "c9b06a"), (-.19, .098, .022, "5f8fa3"), (-.14, .1, .0185, "8fbf8a"), (-.105, .105, .0165, "e3e6da"), (-.165, .134, .016, "b56a50"))):
        g = Relief()
        n = 20
        g.profile(O, [(0, r*.72, .85), (r*.13, r*.95, .98), (r*.3, r, 1.05), (r*.48, r*.9, 1.12), (r*.56, r*.6, 1.12), (r*.57, r*.05, 1.1)], c, n,
                  deform=lambda p, a, k, col: ((p[0]*(1+.2*cos(3*a+i)+.07*sin(2*a)), p[1]+.05*p[0], p[2]*(1+.13*sin(2*a+i))), mul(col, 1+.06*sin(3*a))))
        k0 = len(m.points)
        lay(g, x, z, i*1.3)
        clean(m, k0)
    # A sand dollar with its five-petalled mark, and a small one that leans on it.
    for x, z, r, tilt, turn in ((.0, .078, .04, 0, .3), (.035, .122, .026, -.42, -.5)):
        g = Relief()
        g.profile(O, [(0, r*.9, .8), (r*.05, r, .95), (r*.13, r*.98, 1.02), (r*.2, r*.82, 1.03), (r*.26, r*.5, 1.04), (r*.28, r*.2, 1.05), (r*.285, r*.01, 1.05)], "ebdcc0", 40)
        flat(g, 0)
        for k in range(5):
            a = k*tau/5+pi/2
            for s in (-1, 1):
                pts = []
                for q in range(9):
                    t = q/8
                    u, v = r*(.1+.55*t), s*r*.1*sin(pi*t)**.8
                    rr = sqrt(u*u+v*v)/r
                    h = r*(.285-.115*max(0, rr-.2)**1.1/.62**1.1*1.0)
                    pts.append((g.pos(u*cos(a)-v*sin(a), u*sin(a)+v*cos(a), h), r*.02, 1))
                g.sweep(pts, "a98a66", 4, Y)
        g.plane()
        lay(g, x, z, turn, spin(X, tilt), h=0 if not tilt else .0105)
    # Periwinkles and a limpet in the last box.
    for i, (x, z, r, c) in enumerate(((.12, .05, .0165, "7a5a68"), (.165, .045, .018, "c99a3e"), (.205, .055, .0155, "94644a"), (.125, .1, .0175, "d6b64c"), (.17, .095, .015, "6b6474"), (.205, .115, .0165, "b5764a"))):
        rows = []
        for k in range(26):
            t = k/25
            a = t*tau*1.9
            q = r*(1-t)**.85
            rows.append(((q*.52*cos(a), r*.62+r*1.0*t, q*.52*sin(a)), q*.62+.0008, .84+.26*t))
        g = Relief()
        g.sweep(rows, c, 12, Y, deform=lambda p, a, k, col: (p, mul(col, 1+.1*sin(4*a))))
        low = min(p[1] for p in g.points)
        lay(g, x, z, 1.7*i, spin(X, .5*(-1)**i), h=-low*.72)
    g = Relief()
    g.profile(O, [(0, .021, .8), (.003, .0215, .95), (.009, .0145, 1), (.0145, .006, 1.05), (.016, .001, 1.05)], "a99a86", 36, deform=lambda p, a, i, c: ((p[0]*(1+.06*abs(sin(6*a))), p[1], p[2]*.85*(1+.06*abs(sin(6*a)))), mix(mul(c, .9+.2*abs(sin(6*a))), paint("e6d9c0"), .4*(i == 3))))
    lay(g, .15, .138, .4)
    # A tiny label stands before each box on the slat or the rim.
    for k, (x, z) in enumerate(boxes):
        g = Relief()
        g.plane()
        g.slab([(-.022, 0), (.022, 0), (.022, .017), (-.022, .017)], -.0009, .0009, "f7ecd2", .0008, closed=True)
        _scrawl = [(-.015+.03*q/16, .0085+.0024*sin(q*2.1+k), .0013) for q in range(17)]
        g.sweep([(p, .0007, 1) for p in _scrawl], "6b5648", 4, Z)
        put(m, g, (x+.03*(-1)**k*0, .0555 if k < 3 else .0535, .0095 if k < 3 else .1595), spin(X, -.38))
    plainly(m, first)
    save(m, "shell_tray")



# --- Music corner --------------------------------------------------------------------------

BODY = .37


def fiddle_outline(grow=0.0):
    """The outline of the body from its foot up: a wide lower bout, corners around a waist, and a narrower upper bout."""
    half = [(0, 0), (.035, .001), (.068, .009), (.094, .03), (.107, .062), (.108, .094), (.1, .12), (.0905, .137), (.0935, .1455), (.0845, .1475), (.074, .162), (.0675, .183), (.069, .205), (.0755, .222), (.0805, .2275),
            (.0765, .2325), (.0815, .245), (.0875, .268), (.0885, .294), (.0825, .322), (.067, .347), (.045, .362), (.022, .3685), (0, .37)]
    out = []
    for i, (x, y) in enumerate(half):
        a, b = half[max(0, i-1)], half[min(len(half)-1, i+1)]
        n = unit((b[1]-a[1], a[0]-b[0], 0))
        if x == 0:
            n = (0, -1 if y < .1 else 1, 0)
        out.append((x+n[0]*grow if x else 0, y+n[1]*grow))
    return out+[(-x, y) for x, y in out[-2:0:-1]]


def _fiddle():
    """Stands on its end button at the origin and shows its belly to +Z. Its back is at z = 0."""
    g = Relief()
    first = len(g.points)
    spruce, maple = "c8743c", "a4552e"
    ribs_ = fiddle_outline(-.0045)
    rings = [[g.point((x, y, z), tone(maple, s)) for x, y in ribs_] for z, s in ((.007, .85), (.02, .97), (.041, 1))]
    for a, b in zip(rings, rings[1:]):
        g.strip(a, b)
    burst = lambda c: (lambda k, a: mix(paint(c), paint("6e3320"), .55*smooth(.62, 1, k)))
    k0 = len(g.faces)
    shaped(g, fiddle_outline(), .039, .046, spruce, .003, .0135, shade=burst("d98844"))
    top = lie_on(g, 0, k0)
    g.plane((0, 0, .009), (-1, 0, 0), Y)
    shaped(g, fiddle_outline(), 0, .008, maple, .003, .0125, shade=burst("b9653a"))
    g.plane()
    grained(g, first, "upright", .37)
    first = len(g.points)
    # A dark line follows the edge.
    belly = lambda x, y: (top((x, y, .2), (0, 0, -1)) or (x, y, .05))[2]
    purfle = fiddle_outline(-.0075)
    hoop(g, [((x, y, belly(x, y)+.0002), .0011, 1) for x, y in purfle], "4a2a20", 5, Z)
    # Sound holes: an f and its mirror image, each with a round eye at both ends and a nick in its middle.
    for s in (-1, 1):
        path = []
        for k in range(17):
            t = k/16
            y = .158+.062*t
            x = .043-.0125*sin((t-.5)*pi*1.0)**1+.0035*sin(t*tau)
            path.append(((s*x, y, belly(s*x, y)-.0004), .0012+.0022*sin(pi*t)**.8, 1))
        g.sweep(path, "2a1a18", 8, Z, deform=lambda p, a, i, c, path=path: ((p[0], p[1], path[i][0][2]+(p[2]-path[i][0][2])*.5), c))
        for x, y, q in ((.0525, .1585, .0046), (.0335, .2195, .0036)):
            g.profile((s*x, y, belly(s*x, y)-.0012), [(0, q, 1), (.0016, q*.98, 1), (.0021, q*.6, 1), (.0022, q*.05, 1)], "2a1a18", 12, Z, ref=Y)
        for e in (-1, 1):
            g.cord([(s*.0412+e*.0036, .189+e*s*.0004, belly(s*.043, .189)+.0009), (s*.0412+e*.0062, .189, belly(s*.043+e*.006, .189)+.0005)], .0008, "2a1a18", 5, Z)
    # Bridge with its little arch and feet.
    by = .189
    base = belly(0, by)
    g.plane((0, by-.0025, base), X, unit((0, .06, 1)))
    outline = [(-.0215, -.003), (-.012, -.003), (-.0115, .003), (-.006, .0065), (0, .0075), (.006, .0065), (.0115, .003), (.012, -.003), (.0215, -.003), (.021, .002), (.0155, .006), (.0185, .013), (.016, .018), (.0175, .0225), (.009, .0265), (0, .028), (-.009, .0265), (-.0175, .0225), (-.016, .018), (-.0185, .013), (-.0155, .006), (-.021, .002)]
    fret(g, outline, [[(.004*cos(a), .0165+.0035*sin(a)) for a in (k*tau/10 for k in range(10))]], -.0025, .0025, "e9c588", 0, None, .001)
    g.plane()
    ridge = base+.0265
    # Tailpiece like a willow leaf, its gut loop and the end button.
    k0 = len(g.points)
    rows = []
    for i in range(9):
        t = i/8
        y = .018+.105*t
        w = .0065+.0135*sin(pi*min(1, t*.62+.1))
        z = .0615+.0165*t
        rows.append([g.point((w*v, y, z+.0035*(1-v*v)-(.004 if j > 4 else 0)), tone("3a2826", .95+.3*(1-v*v)*(j < 5))) for j, v in enumerate((-1, -.5, 0, .5, 1, .6, -.6))])
    for a, b in zip(rows, rows[1:]):
        g.strip(b, a)
    g.cap(rows[0])
    g.cap(rows[-1][::-1])
    if vol_of(g, k0) < 0:
        g.faces = [f if min(f) < k0 else f[::-1] for f in g.faces]
    rod(g, [(-.004, .021, .062), (-.004, .003, .054), (0, -.004, .03), (.004, .003, .054), (.004, .021, .062)], .0014, "e6cf9e", 6, X)
    g.sweep([((0, .002, .0245), .006, .8), ((0, -.004, .0245), .0055, 1), ((0, -.0085, .0245), .008, 1.05), ((0, -.012, .0245), .0065, 1.1), ((0, -.0128, .0245), .001, 1.1)], "3a2826", 12, X)
    # A chin rest carved as a shallow leaf.
    c = Relief()
    n = 20
    dish = [[c.point((.03*k*cos(a), (.0085-.0068*(1-k*k)) if k < 1.01 else .001, .023*k*sin(a)*(1+.1*cos(a))), tone("4a2f28", (.85, .95, 1.05, 1.15, .8)[j])) for a in (-i*tau/n for i in range(n))] for j, k in enumerate((.1, .5, .82, 1.0, 1.02))]
    for a, b in zip(dish, dish[1:]):
        c.strip(a, b)
    c.cap(dish[0])
    c.cap(dish[-1][::-1])
    put(g, c, (-.058, .043, .0565), spin(X, pi/2), spin(Z, .5))
    # Neck, fingerboard and nut.
    plainly(g, first)
    first = len(g.points)
    g.sweep([((0, .345, .032), .019, .9), ((0, .372, .037), .0165, 1), ((0, .4, .047), .0115, 1), ((0, .47, .0505), .0105, 1), ((0, .54, .053), .0105, 1), ((0, .565, .053), .0115, 1)], maple, 16, X, deform=lambda p, a, i, c: ((p[0]*1.08, p[1], min(p[2], .0585)), c))
    grained(g, first, "upright", .2)
    first = len(g.points)
    rows = []
    for i in range(12):
        t = i/11
        y = .262+.3*t
        w = .0195-.0068*t
        z = .0665-.0055*t
        rows.append([g.point((w*v, y, z+.0042*(1-v*v) if j < 5 else z-.0065), tone("33262a", 1+.35*(1-v*v)*(j < 5))) for j, v in enumerate((-1, -.5, 0, .5, 1, .85, -.85))])
    for a, b in zip(rows, rows[1:]):
        g.strip(b, a)
    g.cap(rows[0])
    g.cap(rows[-1][::-1])
    if vol_of(g, first) < 0:
        g.faces = [f if min(f) < first else f[::-1] for f in g.faces]
    board(g, 0, .564, .0265, .0055, .055, .0665, "f0e2c0", 0, None, .001)
    # Four strings from the tailpiece over the bridge.
    for k in range(4):
        q = k-1.5
        x0, x1, x2 = q*.0062, q*.0092, q*.0056
        zb = ridge-.0004-.0009*q*q
        g.sweep([((x0, .114, .0795), .0011, 1), ((x1, by-.001, zb+.001), .0011, 1), ((x2, .564, .0672), .0011, 1), ((x2*.7, .582, .056), .001, 1)], ("cfc6b0", "cfc6b0", "d9b878", "e3c98a")[k], 5, X)
        ball(g, (x0, .113, .0795), (.0019, .0019, .0016), "e3c98a", 8)
    plainly(g, first)
    # The peg box, four pegs with flat heads, and a head that is a fern about to unroll.
    first = len(g.points)
    for s in (-1, 1):
        g.sweep([((.0098*s, .555, .051), .0058, .95), ((.0102*s, .585, .048), .0064, 1), ((.0088*s, .615, .0425), .006, 1)], maple, 10, X, deform=lambda p, a, i, c: ((p[0], p[1], .049+(p[2]-.049)*1.75), c))
    g.sweep([((0, .555, .0445), .009, .8), ((0, .59, .0405), .009, .85), ((0, .625, .037), .0095, 1)], maple, 12, X, deform=lambda p, a, i, c: (p, mul(c, .78 if p[2] > .044 else 1)))
    grained(g, first, "upright", .6)
    first = len(g.points)
    for k in range(4):
        y, s = .571+.0125*k, (-1)**k
        z = .051-.0022*k
        g.sweep([((-.0135*s, y, z), .0022, 1), ((.013*s, y, z), .0027, 1), ((.019*s, y, z), .0033, 1.05), ((.0215*s, y, z), .0046, 1.1), ((.0285*s, y, z), .0072, 1.12), ((.036*s, y, z), .0062, 1.15), ((.0385*s, y, z), .002, 1.15)], "3a2826", 12, Y,
                deform=lambda p, a, i, c, z=z: ((p[0], p[1], z+(p[2]-z)*(1 if i < 3 else .55)), c))
    path = []
    count = 46
    for i in range(count):
        t = i/(count-1)
        a = -pi*.58+t*tau*1.72
        q = .0265*(1-t)**.92+.002
        path.append(((0, .6475+q*sin(a)*1.0, .0405-q*cos(a)), .0108*(1-t)**.62+.0024, .92+.16*t+.05*(i % 2)))
    start = [((0, .612, .0365), .0105, .95), ((0, .622, .0335), .011, 1)]
    g.sweep(start+path, "8a5a34", 14, X, deform=lambda p, a, i, c: ((p[0]*1.12, p[1], p[2]), c))
    # Leaflets still folded along the outside of the coil.
    for i in range(1, 24, 2):
        (p, q, _), (p1, _, _) = path[i], path[i+1]
        out = unit(sub(p, (0, .6475, .0405)))
        for s in (-1, 1):
            root = add(p, mul(X, s*q*.95), mul(out, q*.4))
            tip = add(p, mul(X, s*q*.75), mul(out, q*1.5), mul(sub(p1, p), 1.8))
            g.sweep([(root, .0009, .9), (add(mul(root, .5), mul(tip, .5), (s*.0012, 0, 0)), .0026*(1-i/40), 1.05), (tip, .0006, 1.15)], ("7d8a4a", "93a058")[(i//2) % 2], 6, X)
    plainly(g, first)
    return g


def vol_of(m, first):
    total = 0
    for f in m.faces:
        if min(f) >= first:
            a, b, c = (m.points[i] for i in f)
            total += sum(p*q for p, q in zip(a, cross(b, c)))
    return total


FIDDLE_AT, FIDDLE_LEAN = (0, .36, .045), .13
BOW_AT = (.178, .222, -.052)


def fiddle_stand():
    m = Relief()
    # Three feet that uncurl from the column, like the shoots of a fern.
    cz = -.088
    for k, a in enumerate((pi/2, pi/2+tau/3, pi/2-tau/3)):
        far = .19 if k else .215
        d = (cos(a), 0, sin(a))
        at = lambda r, y: add((0, y, cz), mul(d, r))
        path = [at(.012, .19), at(.04, .165), at(.08, .108), at(.125, .058), at(far-.03, .03), at(far, .0225), at(far+.018, .036), at(far+.013, .056), at(far-.006, .058), at(far-.011, .045), at(far-.001, .04)]
        first = len(m.points)
        rows = bend(path, 4)
        radii = finer([(.022,), (.024,), (.023,), (.021,), (.02,), (.0195,), (.0165,), (.014,), (.012,), (.0095,), (.006,)], 4)
        m.sweep([(p, radii[i][0], .95+.08*i/len(rows)) for i, p in enumerate(rows)], WALNUT, 16, cross(Y, d), soften=False)
        grained(m, first, "lengthwise" if k == 0 else "board", .3*k)
        first = len(m.points)
        # A leaf carved on the back of each knee.
        side = (-d[2], 0, d[0])
        n = unit(add(mul(d, .62), (0, .78, 0)))
        m.plane(at(.092, .117), side, unit(cross(n, side)))
        for s in (-1, 1):
            sprig(m, .0085*s, -.006, .001, pi/2-.55*s if m.v[1] > 0 else -pi/2+.55*s, .02, .009, "b07a4a", .007)
        sprig(m, 0, .006, .003, pi/2 if m.v[1] > 0 else -pi/2, .023, .009, "c08a56", .008)
        m.plane()
        plainly(m, first)
    lathe(m, (0, 0, cz), [(.1, .012, .7), (.108, .026, .9), (.125, .032, 1), (.15, .036, 1), (.2, .03, 1), (.212, .036, 1.05), (.225, .034, 1.05), (.235, .0205, .92), (.3, .0225, 1), (.345, .024, 1), (.355, .033, 1), (.395, .035, 1.02), (.41, .025, .95), (.5, .02, 1), (.7, .0175, 1), (.84, .0165, 1), (.85, .024, 1.03), (.875, .0245, 1.05), (.885, .0165, .95), (.93, .015, 1), (.94, .0195, 1.04)],
          WALNUT, 22, wood="upright", seed=.42, steps=2)
    first = len(m.points)
    # An ivy leaf on top.
    leaf = Relief()
    outline = []
    for i in range(50):
        a = i*tau/50
        q = .034*(1+.32*cos(5*(a-pi/2))+.12*cos(a-pi/2)+.05*cos(10*(a-pi/2)))
        outline.append((q*cos(a), q*sin(a)))
    shaped(leaf, outline, -.005, .005, "6d8b50", .003, .004)
    for a, long in ((pi/2, .036), (pi/2+1.2, .028), (pi/2-1.2, .028), (pi/2+2.4, .02), (pi/2-2.4, .02)):
        for s in (-1, 1):
            leaf.sweep([((0, -.006, .0086*s), .0014, 1), ((long*.6*cos(a), long*.6*sin(a), .0075*s), .0011, 1), ((long*cos(a), long*sin(a), .0055*s), .0005, 1)], "a9bd7c", 5, Z)
    plainly(leaf, 0)
    put(m, leaf, (0, .985, cz), spin(X, -.08))
    m.sweep([((0, .938, cz), .006, .9), ((0, .958, cz), .0045, 1), ((0, .97, cz), .004, 1)], "6d8b50", 8)
    plainly(m, first)
    # The cradle: two arms that open like a bud, lined with felt.
    for s in (-1, 1):
        first = len(m.points)
        path = bend([(0, .375, cz), (.035*s, .355, cz+.02), (.075*s, .325, cz+.07), (.086*s, .318, cz+.125), (.088*s, .322, cz+.178), (.088*s, .344, cz+.206), (.088*s, .372, cz+.21)], 4)
        m.sweep([(p, .0145-.0035*i/len(path), .95+.1*i/len(path)) for i, p in enumerate(path)], WALNUT, 14, Y)
        grained(m, first, "lengthwise", .5+.2*s)
        first = len(m.points)
        ball(m, (.088*s, .3785, cz+.21), (.0135, .0135, .0135), "c08a56", 16)
        m.sweep([(add(p, (0, .0075, 0)), r, 1) for p, r in zip(path[9:21], (.004, .0112, .012, .012, .012, .012, .012, .012, .012, .0118, .011, .004))], "5f7f6a", 12, Y)
        plainly(m, first)
    f = _fiddle()
    lean = spin(X, -FIDDLE_LEAN)
    lift = FIDDLE_AT
    # A fork for its neck.
    neck = add(lift, lean((0, .452, .038)))
    first = len(m.points)
    lathe(m, (0, neck[1], cz), [(-.017, .0195, .9), (-.012, .024, 1), (.012, .024, 1.04), (.017, .0195, 1)], WALNUT, 20, wood="upright")
    for s in (-1, 1):
        path = bend([(0, neck[1], cz+.012), (.012*s, neck[1], cz+.026), (.0255*s, neck[1], neck[2]-.008), (.027*s, neck[1]+.001, neck[2]+.012), (.024*s, neck[1]+.004, neck[2]+.026)], 4)
        m.sweep([(p, .0075-.0015*i/len(path), 1) for i, p in enumerate(path)], WALNUT, 10, Y)
        ball(m, path[-1], (.0085, .0085, .0085), "c08a56", 12)
    plainly(m, first)
    put(m, f, lift, lean)
    # Below, a ledge for the foot of the bow, and above it a hook for its stick.
    bx, by, bz = BOW_AT
    first = len(m.points)
    rows = bend([(0, .205, cz), (.06, .19, cz+.012), (.125, .178, bz-.004), (bx, .1775, bz)], 4)
    m.sweep([(p, .0125-.003*i/len(rows), 1) for i, p in enumerate(rows)], WALNUT, 12, Y)
    rows = bend([(0, .545, cz), (.06, .53, cz+.004), (.125, .53, bz-.024), (bx-.004, .534, bz-.0165)], 4)
    m.sweep([(p, .0105-.0035*i/len(rows), 1) for i, p in enumerate(rows)], WALNUT, 12, Y)
    plainly(m, first)
    lathe(m, (0, .545, cz), [(-.016, .0195, .9), (-.011, .0255, 1), (.011, .0255, 1.04), (.016, .0195, 1)], WALNUT, 20, wood="upright")
    lathe(m, (bx, .178, bz), [(-.012, .006, .8), (-.006, .018, .95), (.002, .0235, 1), (.011, .0255, 1.05), (.015, .0245, 1.1), (.013, .0205, .95), (.004, .018, .85), (.003, .002, .85)], WALNUT, 24, wood="board")
    first = len(m.points)
    hoop_ = [((bx+.0125*cos(a), .534+.001*sin(2*a), bz+.0135*sin(a)), .0042, 1) for a in (-pi*.5-.0+t*pi*1.62/12-pi*.0 for t in range(13))]
    m.sweep(hoop_, WALNUT, 9, Y)
    ball(m, hoop_[-1][0], (.006, .006, .006), "c08a56", 12)
    plainly(m, first)
    save(m, "fiddle_stand")
    fiddle_stand_bow()


def fiddle_stand_bow():
    """The bow, upright: held at the origin, with its hair towards -X and its tip up."""
    m = Relief()
    first = len(m.points)
    stick = [(0, -.034), (0, .0), (.0, .06), (.003, .16), (.0058, .26), (.0045, .36), (-.001, .43), (-.004, .452)]
    path = bend([(x+.004, y, 0) for x, y in stick], 4)
    m.sweep([(p, .0046-.0016*i/len(path), 1) for i, p in enumerate(path)], "9c5630", 10, Z)
    grained(m, first, "upright", .4)
    first = len(m.points)
    # Tip, frog, screw and grip.
    m.plane((0, 0, 0), X, Y)
    m.slab([(.0045, .447), (.001, .468), (-.004, .474), (-.0125, .4695), (-.0135, .463), (-.006, .452)], -.0032, .0032, "9c5630", .0014, closed=True)
    m.slab([(-.0145, .4705), (-.0125, .4705), (-.0125, .4615), (-.0145, .4615)], -.0032, .0032, "f0e2c0", .0008, closed=True)
    m.slab([(-.001, -.026), (-.001, .012), (-.0065, .0135), (-.0105, .009), (-.012, .0), (-.0155, -.008), (-.0165, -.026)], -.0056, .0056, "3a2826", .0018, closed=True)
    for s in (-1, 1):
        m.profile((-.0085, -.014, .0056*s), [(-.001, .0042, .9), (.0006, .0038, 1.05), (.0008, .0004, 1.1)], "eadcc0", 14, mul(Z, s), ref=Y)
    lathe(m, (.004, -.047, 0), [(0, .003, .8), (.002, .0058, 1), (.009, .0058, 1.05), (.013, .005, .95)], BRASS, 14)
    for i in range(9):
        y = .017+.0042*i
        m.profile((.004, y, 0), [(-.002, .0048, .85), (0, .0057, 1.08), (.002, .0048, .9)], ("cfc6b0", "b9764a")[i % 2], 10)
    # The hair, a flat ribbon with a few strands in it.
    m.slab([(-.0145, -.012), (-.0125, -.012), (-.0122, .4635), (-.0138, .4635)], -.0034, .0034, "f3e8cf", .0004, closed=True)
    for k in (-1, 0, 1):
        m.sweep([((-.0147, -.01, .0022*k), .0005, 1), ((-.0141, .463, .0022*k), .0005, 1)], "d9caa8", 4, Z)
    m.plane()
    plainly(m, first)
    save(m, "fiddle_stand_bow")


BOX_W, BOX_D, BOX_H = .29, .22, .125
DRUM = (.045, .098, -.03)
DANCE = (-.088, .1, .0)


def smaller(m, k=.88):
    m.points = [mul(p, k) for p in m.points]
    return m


def music_box():
    m = Relief()
    w, d = BOX_W/2, BOX_D/2
    y0, y1 = .024, .024+BOX_H
    for sx in (-1, 1):
        for sz in (-1, 1):
            lathe(m, ((w-.022)*sx, 0, (d-.022)*sz), [(0, .009, .7), (.004, .0155, .9), (.012, .0175, 1), (.02, .013, .95), (.026, .015, .95)], WALNUT, 18, wood="upright")
    flat(m, y0-.004)
    board(m, 0, 0, 2*w+.014, 2*d+.014, 0, .012, WALNUT, .2, "board", .008)
    m.plane()
    high = y1-y0-.008
    t = .014
    for s in (-1, 1):
        m.plane()
        board(m, 0, y0+.008+high/2, 2*w, high, s*(d-t/2)-t/2, s*(d-t/2)+t/2, "a4623c", .3+.2*s, "board", .004)
        m.plane((s*(w-t), 0, 0), (0, 0, -s), Y)
        board(m, 0, y0+.008+high/2, 2*d-2*t+.002, high, 0, t, "a4623c", .5+.2*s, "lengthwise", .004)
        # A pale line let into the wood on each side.
        m.plane((s*w, 0, 0), (0, 0, -s), Y)
        first = len(m.points)
        _inlay_frame(m, 0, y0+.008+high/2, 2*d-.034, high-.03)
        for k in range(3):
            sprig(m, -.03+.03*k, y0+.008+high/2-(.012 if k != 1 else -.004), .0, .5+.9*k, .014, .006, ("d9b06a", "8fa06a", "d9b06a")[k], .0012) if s < 0 else None
        plainly(m, first)
    m.plane()
    first = len(m.points)
    cy = y0+.008+high/2
    _inlay_frame(m, 0, cy, 2*w-.034, high-.03, d)
    m.plane((0, 0, -d), (-1, 0, 0), Y)
    _inlay_frame(m, 0, cy, 2*w-.034, high-.03)
    m.plane()
    # Lily of the valley in pale and green wood across the front.
    for s in (-1, 1):
        stem = [(s*(.018+.078*t), cy-.024+.044*sin(t*pi*.62), d+.0006) for t in (k/10 for k in range(11))]
        m.sweep([(p, .0011, 1) for p in stem], "8fa06a", 5, Z)
        for k in range(3, 11, 2):
            x, y, z = stem[k]
            m.cord([(x, y, z), (x+.002*s, y-.006, z)], .0007, "8fa06a", 4, Z)
            _bell(m, x+.002*s, y-.011, d, .0062-.0003*k)
        sprig(m, s*.036, cy-.013, d-.0002, pi/2-1.15*s, .034, .0095, "7d9458", .0018)
        sprig(m, s*.021, cy+.004, d-.0002, pi/2-.45*s, .027, .0085, "93a86a", .0018)
    # A keyhole plate.
    m.profile((0, cy+.02, d), [(0, .0085, .85), (.0015, .0085, 1.05), (.0022, .007, 1.1), (.0022, .0005, 1.05)], BRASS, 18, Z, ref=Y)
    ball(m, (0, cy+.0215, d+.0022), (.0021, .0021, .0006), INK, 8)
    m.slab([(-.0009, cy+.0155), (.0009, cy+.0155), (.0009, cy+.0215), (-.0009, cy+.0215)], d+.002, d+.0028, INK, .0003)
    plainly(m, first)
    # Inside: a felt floor, and the works on a brass bed.
    first = len(m.points)
    flat(m, .062)
    grid(m, 2*w-2*t+.004, 2*d-2*t+.004, 0, lambda u, v: tone("6d3f58", 1.05), 14, 10)
    m.plane()
    clean(m, first)
    first = len(m.points)
    x, y, z = DRUM
    flat(m, .0615)
    m.block(.045, -.006, .165, .125, 0, .006, "c9a05a", .008, closed=True)
    m.plane()
    for s in (-1, 1):
        # Posts that carry the drum.
        cx = x+.062*s
        m.plane((cx-.003, 0, 0), DOWN_Z, Y)
        m.slab([(-z-.012, .066), (-z+.012, .066), (-z+.0095, .092), (-z+.008, .103), (-z, .108), (-z-.008, .103), (-z-.0095, .092)], 0, .006, "b98a48", .0014, closed=True)
        m.plane()
        m.profile((cx+.003*s, y, z), [(-.001, .0052, .9), (.0015, .0048, 1.05), (.0018, .0004, 1.1)], "e6c98a", 12, mul(X, s), ref=Y)
    n = 40
    rows = [(-.057, .008, .7), (-.057, .0235, .85), (-.055, .0255, 1.05), (-.05, .0245, .98), (0, .0245, 1), (.05, .0245, .98), (.055, .0255, 1.05), (.057, .0235, .85), (.057, .008, .7)]
    m.profile((x, y, z), rows, "d6a656", n, X, ref=Y)
    # The tune: each row of pins is one tooth's part.
    for k in range(17):
        px = x-.046+.092*k/16
        for q in range(5):
            a = (k*2.39+q*1.31+(q*k % 3)*.4) % tau
            if q == 4 and k % 3:
                continue
            c = (px, y+.0243*sin(a), z+.0243*cos(a))
            o = (0, sin(a), cos(a))
            m.sweep([(c, .00135, .95), (add(c, mul(o, .0035)), .0009, 1.15)], "f0dcae", 5, X)
    # The comb, its teeth longest for the lowest notes.
    board(m, x, .0775, .108, .02, .046, .06, "9aa0a2", 0, None, .003)
    for k in range(17):
        px = x-.046+.092*k/16
        m.plane((px, .0885, .054), X, (0, .16, -.987))
        m.slab([(-.0021, -.004), (.0021, -.004), (.0021, .0255), (0, .0285), (-.0021, .0255)], -.0016, .0008, "b9bebc", .0005, closed=True)
        m.plane()
    for s in (-1, 1):
        m.profile((x+.036*s, .0895, .053), [(-.002, .0046, .85), (.0016, .0046, 1.05), (.0022, .0036, 1.1), (.0022, .0003, 1)], BRASS, 12)
        m.cord([(x+.036*s-.003, .0921, .053), (x+.036*s+.003, .0921, .053)], .0005, INK, 4, Z)
    # A wheel train, and the round stage it turns.
    dx, dy, dz = DANCE
    m.profile((dx, 0, dz), [(.061, .049, .7), (.066, .051, .95), (.08, .0505, 1), (.086, .053, 1.05), (.092, .053, 1.1), (.0935, .049, 1.05), (.0935, .042, .85), (.091, .041, .7), (.091, .003, .7)], "8a5637", 44)
    for k in range(18):
        a = k*tau/18
        sprig_at = (dx+.0512*cos(a), .0735, dz+.0512*sin(a))
        m.plane(sprig_at, (-sin(a), 0, cos(a)), (0, -1, 0))
        sprig(m, 0, 0, -.0005, .9*(-1)**k, .0062, .0026, "d9b06a", .0016)
    m.plane()
    plainly(m, first)
    # The lid leans back on two brass hinges and a ribbon. Inside it a moon and stars are let in.
    lid = Relief()
    lw, ld = 2*w+.014, 2*d+.012
    flat(lid, 0)
    n = 56
    outline = []
    for i in range(n):
        a = i*tau/n
        q = (abs(cos(a))**10+abs(sin(a))**10)**-.1
        outline.append((lw/2*q*cos(a), ld/2*q*sin(a)))
    lid.slab(outline, .014, .024, "a4623c", .004, closed=True)
    inner = [(x*(1-.02/(lw/2)), y*(1-.02/(ld/2))) for x, y in outline]
    fret(lid, outline, [inner], 0, .016, WALNUT, .3, "board", .003)
    grained(lid, 0, "board", .5)
    k0 = len(lid.points)
    _inlay_frame(lid, 0, 0, lw-.045, ld-.045, .024)
    for k in range(3):
        a = pi/2+k*tau/3
        sprig(lid, .017*cos(a), .017*sin(a), .0238, a, .018, .012, ("8fa06a", "7d9458", "93a86a")[k], .003)
    plainly(lid, k0)
    # The lining faces down when the lid is shut.
    lid.plane((0, .0138, 0), X, Z)
    lid.n = (0, -1, 0)
    k0 = len(lid.points)
    grid(lid, lw-.034, ld-.034, .0002, lambda u, v: mix(paint("33486a"), paint("5a6f94"), v*.6+.1), 14, 10)
    if vol_like(lid, k0, (0, -1, 0)) < 0:
        lid.faces = [f if min(f) < k0 else f[::-1] for f in lid.faces]
    clean(lid, k0)
    k0 = len(lid.points)
    lid.sweep([((-.055+.026*cos(b), .0118, .012+.026*sin(b)), .0092*sin(pi*(q+.35)/14.7)+.0006, 1) for q, b in ((q, 1.3+4.2*q/14) for q in range(15))], "f3dc9a", 10, Y, deform=lambda p, a, i, c: ((p[0], .0125+(p[1]-.0118)*.35, p[2]), c))
    for i, (sx, sz, q) in enumerate(((.0, .05, .008), (.045, .02, .0105), (.085, .055, .007), (.09, -.03, .0085), (.02, -.035, .0065), (-.095, .055, .0075), (-.1, -.045, .006), (.055, -.06, .0055))):
        star = []
        for k in range(10):
            a = k*tau/10+i*.4
            star.append((sx+q*(1 if k % 2 == 0 else .45)*cos(a), .0132, sz+q*(1 if k % 2 == 0 else .45)*sin(a)))
        ids = [lid.point(p, tone("f3dc9a", .98)) for p in star]
        tip = lid.point((sx, .0112, sz), tone("f3dc9a", 1.1))
        for k in range(10):
            lid.faces.append((ids[k-1], ids[k], tip))
    plainly(lid, k0)
    hinge = (0, y1+.001, -d-.003)
    open_ = spin(X, -1.83)
    put(m, lid, add(hinge, open_((0, 0, ld/2-.004))), open_)
    first = len(m.points)
    for s in (-1, 1):
        m.profile((.085*s, y1+.001, -d-.004), [(-.016, .003, .8), (-.014, .0048, 1), (-.0055, .0048, 1), (-.005, .0036, .7), (.005, .0036, .7), (.0055, .0048, 1), (.014, .0048, 1), (.016, .003, .8)], BRASS, 12, X, ref=Y)
        m.plane((0, 0, -d), (-1, 0, 0), Y)
        m.slab([(-.085*s-.013, y1-.022), (-.085*s+.013, y1-.022), (-.085*s+.013, y1-.001), (-.085*s-.013, y1-.001)], -.0005, .002, BRASS, .0008, closed=True)
        for q in (-.007, .007):
            ball(m, m.pos(-.085*s+q, y1-.014, .002), (.0018, .0018, .001), "8a6a38", 7)
        m.plane()
        a = (s*(w-.007), y1-.004, .012)
        b = add(hinge, open_((s*(w-.008), .004, .092)))
        m.sweep([(add(mul(a, 1-t), mul(b, t), (0, -.022*sin(pi*t), .012*sin(pi*t))), .0026, .95+.08*(k % 2)) for k, t in ((k, k/10) for k in range(11))], "c4604a", 7, X, deform=lambda p, a_, i, c: (p, c))
    # The hole for the crank has a brass collar.
    m.profile((w, y, z), [(-.001, .0125, .85), (.0025, .0125, 1.05), (.0035, .0105, 1.1), (.0035, .006, .7)], BRASS, 20, X, ref=Y)
    m.profile((w, y, z), [(.0034, .0062, .4), (.0036, .0003, .4)], INK, 12, X, ref=Y)
    plainly(m, first)
    save(smaller(m), "music_box")

    # The crank turns about X. It points down at rest.
    c = Relief()
    c.sweep([((-.012, 0, 0), .0042, .9), ((.012, 0, 0), .0046, 1), ((.02, -.0015, 0), .005, 1.05), ((.0215, -.016, 0), .0042, 1), ((.0215, -.036, 0), .0042, 1), ((.0215, -.0445, 0), .0056, 1.05)], BRASS, 12, Z, soften=True)
    c.profile((.0165, 0, 0), [(0, .0075, .9), (.004, .0085, 1.05), (.008, .007, 1.1), (.0095, .001, 1.1)], BRASS, 16, X, ref=Y)
    a = Relief()
    acorn(a, O, .0092, "c08a4a")
    put(c, a, (.0235, -.0445, 0), spin(Z, -pi/2))
    c.sweep([((.019, -.0445, 0), .0066, .85), ((.0245, -.0445, 0), .0066, 1.05)], BRASS, 14, Y)
    plainly(c, 0)
    save(smaller(c), "music_box_crank")

    g = Relief()
    g.profile(O, [(0, .0385, .8), (.0025, .0395, 1), (.0045, .038, 1.08), (.005, .03, 1), (.005, .015, 1), (.005, .001, 1)], "f0e2c0", 40)
    for k in range(8):
        a = k*tau/8
        flat(g, .0049)
        sprig(g, .0325*cos(a), .0325*sin(a), 0, a+pi/2+.4*(-1)**k, .0075, .003, ("c4604a", "7d9458")[k % 2], .0012)
    g.plane()
    tiny_gnome(g, (0, .0045, 0), .142, "d9708a", "c4483a", beard=None, arms=(1.55, 1.05), skirt=True, lean=.14)
    plainly(g, 0)
    save(smaller(g), "music_box_dancer")


def vol_like(m, first, way):
    """How far the faces since then look one way."""
    total = 0
    for f in m.faces:
        if min(f) >= first:
            a, b, c = (m.points[i] for i in f)
            total += sum(p*q for p, q in zip(cross(sub(b, a), sub(c, a)), way))
    return total


def _inlay_frame(m, x, y, w, h, z=0.0, color="e6c485"):
    """A thin pale line with notched corners, let into the current plane."""
    q = .008
    a, b = w/2, h/2
    loop = [(a-q, -b), (a-q, -b+q), (a, -b+q), (a, b-q), (a-q, b-q), (a-q, b), (-a+q, b), (-a+q, b-q), (-a, b-q), (-a, -b+q), (-a+q, -b+q), (-a+q, -b)]
    dense = []
    for p, r_ in zip(loop, loop[1:]+loop[:1]):
        n = max(1, round(sqrt((p[0]-r_[0])**2+(p[1]-r_[1])**2)/.03))
        dense += [(p[0]+(r_[0]-p[0])*k/n, p[1]+(r_[1]-p[1])*k/n) for k in range(n)]
    hoop(m, [(m.pos(x+u, y+v, z+.0002), .0013, 1) for u, v in dense], color, 5, m.n)


def _bell(m, x, y, z, r):
    """A lily of the valley bell, hanging, in low relief towards +Z."""
    m.sweep([((x, y+r*1.05, z), r*.25, .9), ((x, y+r*.85, z), r*.7, 1), ((x, y+r*.2, z), r*.95, 1.02), ((x, y-r*.45, z), r*.8, 1.04), ((x, y-r*.8, z), r*1.02, 1.1), ((x, y-r*.85, z), r*.3, .8)], "f7ecd2", 10, Z, deform=lambda p, a, i, c: ((p[0], p[1]-(.18*r*abs(cos(3*a)) if i == 4 else 0), z+(p[2]-z)*.45), c))



ORGAN = dict(back=-.54, front=.06, half=.6, treadle=(.165, .075, -.27), seat=(0, .45, .36))


def frond_holes(x, y, long, tall, side=1, count=6):
    """Leaves to saw from a panel: they stand to both sides of a stem that waves along."""
    holes = []
    for k in range(count):
        t = (k+.5)/count
        u = x+side*long*t
        v = y+tall*.16*sin(t*tau)
        slope = atan2(tall*.16*tau/long*cos(t*tau), 1)
        for s in (-1, 1):
            a = slope+s*.92
            q = tall*(.36+.07*sin(3*k+s))*(1-.35*t)
            a = a if side > 0 else pi-a
            holes.append(leaf_shape(u+.011*cos(a), v+.011*sin(a), a, q, q*.25, 8))
    a = 0 if side > 0 else pi
    holes.append(leaf_shape(x+side*long*1.0, y, a, tall*.26, tall*.075, 8))
    return holes


def pump_organ():
    m = Relief()
    B, F, H = ORGAN["back"], ORGAN["front"], ORGAN["half"]
    # Two sides cut to an old-fashioned outline: a deep foot, an arm for the keys, and a narrow head.
    outline = [(-.02, .0), (.02, .055), (.015, .09), (-.03, .12), (-.1, .16), (-.125, .24), (-.125, .4), (-.11, .5), (-.06, .56), (.01, .585), (.05, .61), (.062, .65), (.055, .72), (.045, .775), (.01, .8), (-.09, .81), (-.15, .84), (-.185, .9), (-.2, 1.0),
               (-.2, 1.1), (-.185, 1.17), (-.17, 1.2), (B+.006, 1.2), (B+.006, 0)]
    for s in (-1, 1):
        x = s*(H-.024)
        m.plane((x, 0, 0), DOWN_Z, Y)
        curve = bend([(-z, y) for z, y in outline[:-2]], 2)+[(-B-.006, 1.2), (-B-.006, .0)]
        fret(m, curve, [], -.024, .024, OAK, .3+.2*s, "upright", .007, .26)
        # An oak leaf and acorns carved on each cheek.
        m.plane((s*H, 0, 0), (0, 0, -s), Y)
        first = len(m.points)
        cx = .36*s
        for k in range(5):
            a = pi/2+(k-2)*.62
            sprig(m, cx+.055*cos(a), .97+.055*sin(a), -.001, a, .05, .018, "c98a50", .011)
        for q in (-1, 1):
            sprig(m, cx+.035*q, .925, -.001, pi/2+1.9*q, .024, .014, "8a5637", .012)
            sprig(m, cx+.055*q, .917, -.001, pi/2+1.9*q, .024, .0125, "dba860", .013)
        plainly(m, first)
    m.plane()
    # A back of boards, a floor, and the case around the bellows.
    for i in range(6):
        m.plane((0, 0, B), (-1, 0, 0), Y)
        board(m, (i-2.5)*.19, .61, .1875, 1.17, -.02, .0, (WALNUT, "7a4a32", "916040")[i % 3], .2*i, "upright", .006)
    m.plane()
    flat(m, .045)
    board(m, 0, .3, 2*H-.05, .43, -.03, 0, WALNUT, .3, "board", .008)
    m.plane()
    # Below the front panel it is open, so that the treadles have room. Behind them is the dark of the case.
    first = len(m.points)
    grid(m, 2*H-.05, .3, -.36, lambda u, v: tone("5a3a2c", .75+.2*v), 6, 4, (0, .17))
    plainly(m, first)
    board(m, 0, .3, 2*H-.05, .04, -.36, -.105, "7a4a32", .6, "board", .006)
    for s in (-1, 1):
        # Straps that pull the bellows run up from each treadle.
        x = s*ORGAN["treadle"][0]
        board(m, x, .235, .03, .14, -.225, -.219, "8a5a44", 0, None, .003)
    # The front panel, with fronds sawn out over cloth.
    first = len(m.points)
    grid(m, 1.06, .25, -.137, lambda u, v: tone("8a3f4c", 1.0+.05*sin(120*u)*sin(60*v)), 18, 5, (0, .435))
    clean(m, first)
    holes = frond_holes(.075, .435, .36, .165, 1)+frond_holes(-.075, .435, .36, .165, -1)
    for k in range(5):
        a = pi/2+k*tau/5
        holes.append(leaf_shape(.012*cos(a), .435+.012*sin(a), a, .046, .0135, 8))
    x0, x1, y0, y1 = -.548, .548, .315, .562
    frame = []
    for a, b in (((x0, y0), (x1, y0)), ((x1, y0), (x1, y1)), ((x1, y1), (x0, y1)), ((x0, y1), (x0, y0))):
        n = max(2, round((abs(a[0]-b[0])+abs(a[1]-b[1]))/.16))
        frame += [(a[0]+(b[0]-a[0])*k/n, a[1]+(b[1]-a[1])*k/n) for k in range(n)]
    fret(m, frame, holes, -.132, -.112, HONEY, .35, "board", .004, .4, True)
    for y, h in ((.32, .032), (.556, .032)):
        board(m, 0, y, 2*H-.05, h, -.13, -.094, OAK, y*3, "board", .008)
    for x in (-.535, .535):
        board(m, x, .438, .032, .22, -.13, -.096, OAK, .4+x, "upright", .008)
    # The bed of the keys: a rail in front, two cheeks, and a strip of red felt behind.
    flat(m, .655)
    board(m, 0, .11, 2*H-.05, .33, -.05, 0, OAK, .8, "board", .01)
    m.plane()
    board(m, 0, .675, 2*H-.05, .058, F-.022, F+.004, HONEY, .15, "board", .012)
    for s in (-1, 1):
        flat(m, .725)
        board(m, .5225*s, .065, .055, .235, -.075, 0, WALNUT, .3*s, "lengthwise", .012)
    m.plane()
    first = len(m.points)
    board(m, 0, .702, .99, .02, -.187, -.176, "a93c3c", 0, None, .004)
    white, black = "f4e8cc", "3c2c30"
    count = 21
    step = .985/count

    def key(x, w, y, h, z0, z1, color, round_=.004):
        rows = []
        for z, q, d in ((z0, 1, 0), (z1-round_, 1, 0), (z1, .9, round_)):
            row = [m.point((x+px*w/2*q, y+py-(d if py > 0 else 0), z), tone(color, k)) for px, py, k in ((-1, 0, .75), (-1, h-round_, .95), (-.86, h, 1.05), (-.3, h-.0012, 1.02), (.3, h-.0012, 1.02), (.86, h, 1.05), (1, h-round_, .95), (1, 0, .75))]
            rows.append(row)
        for a, b in zip(rows, rows[1:]):
            m.strip(b, a)
        m.cap(rows[-1][::-1])
        m.cap(rows[0])
    for k in range(count):
        x = (k-(count-1)/2)*step
        dip = .0035*(k in (6, 12))
        key(x, step-.0035, .668-dip, .034, -.178, F-.026, mul(paint(white), .97+.05*sin(k*2.3)))
        if k % 7 in (0, 1, 3, 4, 5) and k < count-1:
            key(x+step/2, step*.52, .69, .03, -.178, -.045, black, .006)
    plainly(m, first)
    # A sloping board above the keys with seven stops. Each knob is an acorn, and a few are drawn.
    slope = .5
    m.plane((0, .727, -.178), X, (0, cos(slope), -sin(slope)))
    first = len(m.points)
    m.slab([(-.552+1.104*k/16, 0) for k in range(17)]+[(.552-1.104*k/16, .125) for k in range(17)], -.025, 0, "c98a50", .006, closed=True)
    grained(m, first, "board", .6)
    first = len(m.points)
    out = m.n
    for k in range(7):
        x = (k-3)*.142
        pulled = (.012, .034, .012, .012, .03, .012, .034)[k]
        c = m.pos(x, .06, 0)
        m.profile(c, [(-.001, .021, .85), (.003, .0205, 1.05), (.0045, .015, 1.0), (.0045, .008, .6)], BRASS, 13, out, ref=X)
        m.sweep([(c, .0065, .85), (add(c, mul(out, pulled)), .0065, 1)], "8a5637", 10, X)
        nut = Relief()
        q = .0165
        nut.profile(O, [(0, q*.6, .8), (q*.15, q, .95), (q*.45, q*1.1, 1.05), (q*.56, q, 1.1), (q*.56, q*.82, .75)], "8a5a38", 10, deform=lambda p, a, i, c: (p, mul(c, .85+.3*abs(sin(5*a+(i % 2)*pi/2)))))
        nut.profile(O, [(q*.5, q*.86, .75), (q*.85, q*.9, 1), (q*1.25, q*.7, 1.1), (q*1.52, q*.3, 1.15), (q*1.62, q*.07, 1.1)], ("d9a04e", "c98a42")[k % 2], 10)
        put(m, nut, add(c, mul(out, pulled-.002)), spin(X, pi/2-slope))
        # A paper disc under each, painted with what it sounds like: a leaf, a reed, a bell.
        m.profile(m.pos(x, .021, 0), [(-.001, .0125, .9), (.0014, .0122, 1.05), (.0016, .0005, 1.04)], "f3e6c8", 12, out, ref=X)
        sprig(m, x, .021, .0014, (.6, 2.2, 1.57, .3, 1.9, 1.2, 2.6)[k], .009, .0038, ("6d8b50", "c4604a", "5f7f93", "d9943f", "8a4f68", "6d8b50", "c4604a")[k], .002)
    plainly(m, first)
    # The head: fretwork over green cloth on both sides, and a desk for music in the middle.
    m.plane()
    first = len(m.points)
    grid(m, 1.1, .33, -.247, lambda u, v: tone("4f7a68", 1.0+.05*sin(120*u)*sin(60*v)), 18, 5, (0, 1.005))
    clean(m, first)
    for s in (-1, 1):
        x0, x1 = (.215, .548) if s > 0 else (-.548, -.215)
        frame = []
        y0, y1 = .845, 1.165
        for a, b in (((x0, y0), (x1, y0)), ((x1, y0), (x1, y1)), ((x1, y1), (x0, y1)), ((x0, y1), (x0, y0))):
            n = max(2, round((abs(a[0]-b[0])+abs(a[1]-b[1]))/.055))
            frame += [(a[0]+(b[0]-a[0])*k/n, a[1]+(b[1]-a[1])*k/n) for k in range(n)]
        # A fern that stands upright in the panel.
        cx, holes = (x0+x1)/2, []
        for k in range(7):
            t = k/7
            for q in (-1, 1):
                a = pi/2-q*(1.12-.45*t)
                long = .125*(1-t*.78)
                holes.append(leaf_shape(cx+q*.009, .888+.03*k, a, long, .0125*(1-.35*t), 8))
        holes.append(leaf_shape(cx, 1.098, pi/2, .042, .0105, 8))
        fret(m, frame, holes, -.243, -.222, HONEY, .4+.3*s, "upright", .004, .35, True)
    board(m, 0, 1.005, .44, .33, -.243, -.224, "c98a50", .7, "upright", .008)
    for x in (-.217, .217):
        lathe(m, (x, .84, -.216), [(0, .018, .8), (.012, .02, 1), (.03, .012, .95), (.1, .0155, 1), (.165, .017, 1.02), (.23, .0155, 1), (.3, .012, .95), (.318, .02, 1), (.33, .018, .95)], WALNUT, 12, wood="upright", steps=1)
    board(m, 0, .846, 2*H-.05, .03, -.25, -.2, OAK, .2, "board", .008)
    # Cornice and crest.
    zc = (B-.17)/2
    dc = -.17-B
    board(m, 0, 1.19, 2*H-.03, .035, B+.003, -.165, OAK, .45, "board", .01)
    board(m, 0, 1.221, 2*H+.05, .032, B, -.142, HONEY, .75, "board", .012)
    crest = lambda x: 1.262+.085*exp(-(x/.16)**2)+.03*exp(-((abs(x)-.44)/.07)**2)-.012*smooth(.5, .58, abs(x))
    bowed(m, span(-.57, .57, 29), lambda x: 1.232, crest, lambda x: -.2, .034, OAK, .3)
    first = len(m.points)
    # Bluebells carved on the crest, that nod to both sides.
    z = -.183
    for s in (-1, 1):
        stem = [(s*(.012+.3*t), 1.262+.05*sin(pi*min(1, t*1.05))**.8*(1-.55*t), z+.002) for t in (k/16 for k in range(17))]
        m.sweep([(p, .0042*(1-.5*k/16), 1) for k, p in enumerate(stem)], "6d8b50", 7, Z)
        for k in (5, 8, 11, 14, 16):
            x, y, _ = stem[k]
            size = .021-.0007*k
            tip = (x+s*.012, y-.012)
            m.cord([(x, y, z+.002), (x+s*.009, y+.001, z+.004), (tip[0], tip[1], z+.004)], .0021, "6d8b50", 6, Z)
            m.sweep([((tip[0], tip[1]+.003, z+.002), size*.18, .85), ((tip[0], tip[1]-size*.2, z+.002), size*.42, .95), ((tip[0], tip[1]-size*.8, z+.002), size*.42, 1), ((tip[0], tip[1]-size*1.15, z+.002), size*.62, 1.08), ((tip[0], tip[1]-size*1.2, z+.002), size*.3, .7)], ("7480b8", "8a92c6")[k % 2], 9, Z,
                    deform=lambda p, a, i, c, tip=tip, size=size: ((p[0], p[1]+(.14*size*cos(6*a) if i == 3 else 0), z+.002+(p[2]-z-.002)*.7), c), fixed=(0, -1, 0))
        for k, (a, long) in enumerate(((.25, .075), (.62, .06), (-.12, .062))):
            sprig(m, s*(.028+long*.75*cos(a)), 1.25+long*.75*sin(a), z, a if s > 0 else pi-a, long, .0085, LEAVES[k], .007)
    sprig(m, 0, 1.306, z, pi/2, .024, .013, "7480b8", .014)
    for s in (-1, 1):
        sprig(m, .017*s, 1.301, z-.001, pi/2-.6*s, .022, .011, "8a92c6", .01)
    plainly(m, first)
    # The desk, leaning back, with a carved edge below and sheets of music on it.
    lean = spin(X, -.24)
    foot = (0, .868, -.172)
    desk = Relief()
    first = len(desk.points)
    top = lambda x: .238+.022*cos(x*8)**2
    edge = [(-.19+.38*k/14, 0) for k in range(15)]+[(.19-.38*k/20, top(.19-.38*k/20)) for k in range(21)]
    slots = [leaf_shape(x, .222, -pi/2, .03, .007, 10) for x in (-.16, .16)]
    fret(desk, edge, slots, -.008, .004, WALNUT, .3, "board", .003, .14)
    board(desk, 0, -.004, .41, .018, -.01, .032, OAK, .6, "board", .005)
    board(desk, 0, .008, .41, .014, .024, .033, OAK, .3, "board", .004)
    k0 = len(desk.points)
    for s in (-1, 1):
        n1, n2 = 8, 7
        rows = []
        for j in range(n2+1):
            row = []
            for i in range(n1+1):
                u, v = i/n1, j/n2
                x = s*(.002+.136*u)
                y = .008+.196*v+.004*u*s
                zz = .0065+.013*exp(-((u-.18)/.2)**2)*(1-.3*v)+.01*u**5*v**3
                row.append(desk.point((x, y, zz), tone("f7ecd2", .95+.09*smooth(0, .2, u))))
            rows.append(row)
        for a, b in zip(rows, rows[1:]):
            for i in range(n1):
                f = [(a[i], a[i+1], b[i+1]), (a[i], b[i+1], b[i])]
                desk.faces += f if s > 0 else [q[::-1] for q in f]
                desk.faces += [q[::-1] for q in f] if s > 0 else f
    paper = lambda x, y: .0065+.013*exp(-(((abs(x)-.002)/.136-.18)/.2)**2)*(1-.3*(y-.008)/.196)+.01*max(0, (abs(x)-.002)/.136)**5*max(0, (y-.008)/.196)**3
    for s in (-1, 1):
        for row in range(3):
            y0 = .158-.056*row
            for line in range(4):
                y = y0-.0062*line
                desk.sweep([((s*(.012+.115*t), y+.004*t*s, paper(s*(.012+.115*t), y)+.0007), .00065, 1) for t in (k/3 for k in range(4))], "8a7660", 3, Y)
            for k in range(6):
                if (k+row*2+(s > 0)) % 5 == 4:
                    continue
                x = s*(.021+.0185*k)
                y = y0-.0031*((k*5+row*3+(s > 0)*2) % 6)+.001
                zz = paper(x, y)+.0012
                if (k, row, s) == (2, 1, 1):
                    # One note is a leaf that fell on the page while the ink was wet.
                    sprig(desk, x+.002, y, zz-.0006, .7, .0105, .0052, "6d8b50", .003)
                    desk.cord([(x-.005, y-.005, zz+.0006), (x+.0085, y+.007, zz+.002)], .0006, "a9bd7c", 4, Z)
                    desk.sweep([((x+.0065, y+.004, zz), .0008, 1), ((x+.0065, y+.026, zz), .0007, 1)], "4a5f35", 4, X)
                    continue
                sprig(desk, x, y, zz-.0008, .35, .0041, .0031, INK, .0014)
                desk.sweep([((x+.0034, y, zz), .0006, 1), ((x+.0034, y+.0185, zz), .0006, 1)], INK, 3, X)
                if k % 3 == 1:
                    desk.sweep([((x+.0034, y+.0185, zz), .0013, 1), ((x+.0075, y+.0125, zz), .0009, 1), ((x+.0072, y+.008, zz), .0003, 1)], INK, 5, Z)
    plainly(desk, k0)
    put(m, desk, foot, lean)
    # Two sconces without candles: a stem that reaches forward, a drip leaf and a cup.
    for s in (-1, 1):
        first = len(m.points)
        x = .5*s
        zf = -.222
        m.profile((x, .9, zf), [(-.001, .021, .85), (.004, .0205, 1.05), (.007, .013, 1.05), (.012, .008, 1)], BRASS, 13, Z, ref=Y)
        path = bend([(x, .9, zf+.008), (x, .885, zf+.035), (x, .888, zf+.066), (x, .912, zf+.078), (x, .93, zf+.078)], 4)
        m.sweep([(p, .0058, .97+.05*(i % 2)) for i, p in enumerate(path)], BRASS, 7, X)
        for q in (-1, 1):
            sprig_ = Relief()
            shaped(sprig_, leaf_shape(0, 0, 0, .032, .009, 9), -.0015, .0015, "c99a4e", .001, .0015)
            put(m, sprig_, (x, .886, zf+.04), spin(X, -.9), spin(Y, pi/2+q*2.0))
        m.profile((x, .93, zf+.078), [(-.004, .006, .8), (.0, .022, .9), (.002, .031, 1), (.006, .034, 1.1), (.0065, .031, 1.05), (.004, .02, .9), (.005, .0125, .9), (.007, .0135, 1), (.024, .016, 1.05), (.03, .0175, 1.12), (.031, .0155, 1.1), (.0275, .013, .7), (.016, .012, .45), (.0155, .0005, .4)], BRASS, 20,
                  deform=lambda p, a, i, c, x=x: ((x+(p[0]-x)*(1+.07*cos(5*a)*(2 <= i <= 4)), p[1], zf+.078+(p[2]-zf-.078)*(1+.07*cos(5*a)*(2 <= i <= 4))), c))
        plainly(m, first)
    # Two song books lie on top.
    for k, (w, d, h, c, a) in enumerate(((.17, .13, .026, "8a4f68", .12), (.15, .115, .02, "5c7f7c", -.1))):
        g = Relief()
        flat(g, 0)
        g.slab([(-w/2, -d/2), (w/2, -d/2), (w/2, d/2), (-w/2, d/2)], 0, .003, c, .0015, closed=True)
        g.slab([(-w/2+.003, -d/2+.004), (w/2-.005, -d/2+.004), (w/2-.005, d/2-.004), (-w/2+.003, d/2-.004)], .003, h-.003, "f1e3c4", .001, closed=True)
        g.slab([(-w/2, -d/2), (w/2, -d/2), (w/2, d/2), (-w/2, d/2)], h-.003, h, c, .0015, closed=True)
        g.plane()
        g.sweep([((-w/2, h/2, -d/2+.001), h*.5, .85), ((-w/2, h/2, 0), h*.5, 1), ((-w/2, h/2, d/2-.001), h*.5, .95)], c, 12, Y, deform=lambda p, a_, i, col, w=w: ((-w/2+(p[0]+w/2)*.5, p[1], p[2]), col))
        plainly(g, 0)
        put(m, g, (.36, 1.237+.026*k, -.36), spin(Y, a))
    stool(m)
    save(m, "pump_organ")
    pump_organ_treadle()


def stool(m):
    x, top, z = ORGAN["seat"]
    r = .175
    # Three turned legs that lean out, held by rails to a wooden screw.
    lathe(m, (x, 0, z), [(.13, .018, .8), (.14, .036, .95), (.165, .042, 1), (.2, .04, 1), (.215, .028, .95), (.225, .0235, .95)], WALNUT, 16, wood="upright")
    first = len(m.points)
    rows = []
    for k in range(9):
        rows += [(.225+.015*k, .017, .82), (.2325+.015*k, .0225, 1.06)]
    m.profile((x, 0, z), rows+[(.375, .02, .9)], OAK, 12)
    plainly(m, first)
    for i in range(3):
        a = pi/2+i*tau/3+pi/3
        d = (cos(a), 0, sin(a))
        at = lambda q, y: add((x, y, z), mul(d, q))
        turned(m, at(.165, 0), at(.095, .325), .023, OAK, TURNED, .2+.3*i, 7)
        beam(m, at(.1, .325), at(-.0, .345), .05, .034, WALNUT, .3*i, "board", Y)
        turned(m, at(.137, .13), at(.03, .165), .0125, WALNUT, STOUT, .4+.2*i, 7, "board")
    lathe(m, (x, 0, z), [(.33, .03, .75), (.335, .13, .85), (.345, .165, .95), (.362, .174, 1), (.378, .172, 1.06), (.384, .16, 1), (.384, .02, .9)], WALNUT, 36, wood="board", steps=1)
    first = len(m.points)

    def plump(p, a, i, c):
        fold = .012*sin(16*a)*max(0, 1-abs(i-7)/5)
        px, py, pz = p
        return (x+(px-x)*(1+fold), py, z+(pz-z)*(1+fold)), mul(c, 1+3*fold)
    m.profile((x, 0, z), finer([(.383, .145, .7), (.388, .162, .85), (.405, .17, 1), (.428, .166, 1.03), (.445, .145, 1.04), (.45, .11, 1.02), (.4495, .07, 1), (.4475, .001, 1)], 2), "5f7f93", 32, deform=plump, caps=False)
    hoop(m, [((x+.169*cos(a), .4035, z+.169*sin(a)), .0062, .95+.1*(k % 2)) for k, a in ((k, k*tau/60) for k in range(40))], "e3c98f", 5)
    # Embroidered with a ring of forget-me-nots.
    ground = lie_on(m, 0, 0)
    for k in range(7):
        a = k*tau/7+.2
        px, pz = x+.093*cos(a), z+.093*sin(a)
        y = (ground((px, .6, pz)) or (0, .45, 0))[1]
        m.plane((px, y, pz), X, DOWN_Z)
        for q in range(5):
            b = q*tau/5+k
            sprig(m, .0105*cos(b), .0105*sin(b), -.0008, b, .0085, .0068, ("a9c4e6", "e6b0bc")[k % 2], .0035)
        sprig(m, 0, 0, .0012, 0, .0048, .0048, "f2c45a", .0032)
        for s in (-1, 1):
            b = -a+s*pi/2
            sprig(m, .03*cos(b), .03*sin(b), -.0008, b+.35*s, .0145, .0055, "a9bd7c", .003)
    m.plane()
    plainly(m, first)


def pump_organ_treadle():
    """A foot board that swings about its back edge, along X. It lies level here and its front reaches +Z."""
    m = Relief()
    w, long = .2, .27
    flat(m, 0)
    first = len(m.points)
    shape = [(-w/2+.004, .0), (w/2-.004, .0), (w/2, -.06), (w/2, -.2), (w/2-.012, -.245), (w/2-.05, -long+.003), (0, -long-.004), (-w/2+.05, -long+.003), (-w/2+.012, -.245), (-w/2, -.2), (-w/2, -.06)]
    dense = []
    for a, b in zip(shape, shape[1:]+shape[:1]):
        dense += [(a[0]+(b[0]-a[0])*k/2, a[1]+(b[1]-a[1])*k/2) for k in range(2)]
    m.slab(dense[::-1], -.011, .011, OAK, .005, closed=True)
    grained(m, first, "lengthwise", .4)
    # A carpet pad with a woven leaf, held by brass strips.
    first = len(m.points)
    g = Relief()
    pad(g, O, (w/2-.022, .006, .1), lambda f, q: mix(paint("9c4a48"), paint("e3c98f"), .8*(f == 1 and .72 < max(abs(q[0]), abs(q[2])) < .86)), r=.005, puff=.003, n=(14, 3, 22), even=True)
    put(m, g, (0, .0145, .14))
    flat(m, .0225)
    for k in range(4):
        for s in (-1, 1):
            sprig(m, .019*s, -.1-.024*k, 0, -pi/2+s*1.0, .0195, .0068, ("a9bd7c", "8fa06a")[k % 2], .0032)
    sprig(m, 0, -.2, 0, -pi/2, .018, .0066, "a9bd7c", .0032)
    m.cord([m.pos(0, -.075, .0012), m.pos(0, -.19, .0012)], .0021, "8fa06a", 6, Y)
    for z in (.043, .237):
        m.plane()
        flat(m, .011)
        m.slab([(-w/2+.012, -z-.007), (w/2-.012, -z-.007), (w/2-.012, -z+.007), (-w/2+.012, -z+.007)], 0, .0115, BRASS, .003, closed=True)
        for s in (-1, 1):
            ball(m, m.pos(s*(w/2-.024), -z, .0115), (.0042, .003, .0042), "8a6a38", 9)
    m.plane()
    # The hinge along the back edge.
    m.profile(O, [(-w/2+.004, .008, .8), (-w/2+.008, .0115, 1), (-.03, .0115, 1), (-.029, .009, .7), (.029, .009, .7), (.03, .0115, 1), (w/2-.008, .0115, 1), (w/2-.004, .008, .8)], IRON, 14, X, ref=Y)
    plainly(m, first)
    save(m, "pump_organ_treadle")


BUILD = [painting_easel, flower_press, mending_basket, model_cottage, potters_wheel, finds_case, record_stand, fern_prints, shell_tray, fiddle_stand, music_box, pump_organ]

if __name__ == "__main__":
    run(BUILD)
