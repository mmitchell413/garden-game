"""Shared parts of the furniture: turned legs, bent boards, upholstery and cushions.

furniture_seats.py, furniture_tables.py and furniture_rooms.py build the pieces. Run them with Blender:
    blender --background --python tools/models/furniture_seats.py
Add -- NAME [NAME ...] to build only some. Run finish.py with the same names afterwards.

Everything faces +Z and stands on the floor at the origin. Cushions are two squares of cloth that
Blender sews together and blows up, so their seams pucker as real ones do.
"""
import sys
from math import atan2, cos, pi, sin, sqrt, tau
from pathlib import Path

import bpy  # Has to come before mathutils outside Blender.

sys.path.insert(0, str(Path(__file__).resolve().parent))
from boundaries import flower, sprig  # noqa: E402
from cottage import Relief  # noqa: E402
from decorations import ball, bloom, board, flat, hoop, side_on  # noqa: E402
from decorations_more import put, spin  # noqa: E402
from garden_kit import MARKINGS, O, X, Y, Z, add, cross, finer, mul, paint, sub, unit  # noqa: E402
from gathering import WILLOW, WILLOW_DARK  # noqa: E402
from market import CREAM, DARK, HONEY, OAK  # noqa: E402
from sculpted import GOLDEN, mix, smooth  # noqa: E402
from structures import BRASS, TEAL, collar  # noqa: E402

LINEN, ROSE, BRICK, MUSTARD = "f3e4c3", "d98a7c", "b9503c", "dfa544"
SAGE, SLATE, MULBERRY = "8aa07c", "5f7f93", "8a4f68"
PINE, WALNUT = "c98a50", "8a5637"


# --- Bookkeeping ---------------------------------------------------------------------------

def plainly(m, first):
    """Everything since "first" is cloth, clay or paint, and gets no wood grain."""
    for i in range(first, len(m.points)):
        m.regions.setdefault(i, (0, 0))


def clean(m, first=0):
    """Smooth things such as glass, china and close felt, without the brush strokes that other plain parts get."""
    for i in range(first, len(m.points)):
        if m.regions.get(i, (0, 0))[0] == 0:
            m.regions[i] = (27, 0)


def grained(m, first, way, seed):
    """Everything since "first" is one piece of wood, with its grain along "way": board, upright or lengthwise."""
    for i in range(first, len(m.points)):
        m.regions[i] = (MARKINGS[way], seed % 1)


def tone(color, shade=1.0):
    return mul(paint(color) if isinstance(color, str) else color, shade)


def run(builders):
    wanted = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    for build in builders:
        if not wanted or build.__name__ in wanted:
            build()


# --- Wood ----------------------------------------------------------------------------------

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


def span(a, b, n=14):
    return [a+(b-a)*i/(n-1) for i in range(n)]


def shaped(m, outline, back, front, color, bevel=.012, rise=0.0, both=True, shade=None):
    """A thick shape cut from a board, for outlines that reach around their middle such as a clover,
    a leaf or a heart. Its face can swell by "rise". "shade" gives a tint for a share from the middle to the rim
    and an angle. Works on the current plane."""
    if sum(a[0]*b[1]-b[0]*a[1] for a, b in zip(outline[-1:]+outline[:-1], outline)) < 0:
        outline = outline[::-1]
    n = len(outline)
    cx, cy = (sum(c)/n for c in zip(*outline))
    reach = sum(sqrt((x-cx)**2+(y-cy)**2) for x, y in outline)/n
    lip = bevel/reach
    deep = min(bevel, .45*(front-back))
    rows = [(back+rise*.0, .5, .74), (back, 1-lip, .74), (back+deep, 1, .84), (front-deep, 1, .97), (front-deep*.3, 1-lip*.35, 1.07), (front, 1-lip, 1.03)]
    rows += [(front+rise*(1-k**2.4), k*(1-lip), 1.0) for k in ((.94, .86, .76, .66, .55, .44, .33, .22, .11) if rise > .012 else (.86, .66, .44, .22))]
    if not both:
        rows = rows[1:]
    rings = []
    for z, k, s in rows:
        ring = []
        for x, y in outline:
            q = add(tone(color), O)
            if shade and z >= front-deep*.5:
                q = shade(k, atan2(y-cy, x-cx))
            ring.append(m.point(m.pos(cx+(x-cx)*k, cy+(y-cy)*k, z), mul(q, s)))
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        m.strip(a, b)
    q = shade(0, 0) if shade else tone(color)
    tip = m.point(m.pos(cx, cy, front+rise), q)
    for i in range(n):
        m.faces.append((rings[-1][i-1], rings[-1][i], tip))
    if both:
        base = m.point(m.pos(cx, cy, back), tone(color, .74))
        for i in range(n):
            m.faces.append((rings[0][i], rings[0][i-1], base))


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


def disc(r):
    return lambda v: sqrt(max(r*r-v*v, 1e-5))


def knob(m, at, r=.018, color=BRASS, out=Z):
    m.profile(at, [(0, r*.75, .7), (r*.25, r*.62, .85), (r*.6, r*.55, .95), (r*.85, r*.95, 1), (r*1.3, r*1.05, 1.1), (r*1.7, r*.75, 1.15), (r*1.9, r*.1, 1.1)], color, 16, out,
              ref=Y if abs(out[1]) < .8 else X)


def daisy_knob(m, at, r=.03, color=CREAM, out=Z):
    """A drawer pull carved as a flower."""
    first = len(m.points)
    bloom(m, at, out, r, color)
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


# --- Cloth ---------------------------------------------------------------------------------

_SEWN = {}


def _sew(seed, n=26):
    """Two squares of cloth, sewn along their hem and filled. Gives points in a unit square, faces and the hem."""
    if seed in _SEWN:
        return _SEWN[seed]
    points, faces, ids = [], [], {}

    def corner(i, j, side):
        rim = i in (0, n) or j in (0, n)
        key = (i, j, 0 if rim else side)
        if key not in ids:
            ids[key] = len(points)
            x, y = i/n-.5, j/n-.5
            points.append((x, y, 0 if rim else side*(.02+.003*sin(63*x+seed)*sin(31*y+2*seed))))
        return ids[key]
    for side in (1, -1):
        for i in range(n):
            for j in range(n):
                quad = [corner(i, j, side), corner(i+1, j, side), corner(i+1, j+1, side), corner(i, j+1, side)]
                faces.append(quad if side > 0 else quad[::-1])
    mesh = bpy.data.meshes.new("cushion")
    mesh.from_pydata(points, [], faces)
    thing = bpy.data.objects.new("cushion", mesh)
    scene = bpy.context.scene
    scene.collection.objects.link(thing)
    cloth = thing.modifiers.new("cloth", "CLOTH")
    how = cloth.settings
    how.quality, how.mass = 6, .2
    how.use_pressure, how.uniform_pressure_force = True, 5
    how.shrink_min = .02
    how.tension_stiffness = how.compression_stiffness = 22
    how.bending_stiffness = .02
    how.effector_weights.gravity = 0
    cloth.point_cache.frame_end = 40
    for frame in range(1, 41):
        scene.frame_set(frame)
    full = thing.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    blown = [tuple(v.co) for v in full.vertices]
    wide = max(abs(p[k]) for p in blown for k in (0, 1))*2
    tall = max(abs(p[2]) for p in blown)*2
    hem = [ids[k] for k in [(i, 0, 0) for i in range(n)]+[(n, j, 0) for j in range(n)]+[(n-i, n, 0) for i in range(n)]+[(0, n-j, 0) for j in range(n)]]
    flat_ = [(x+.5, y+.5) for x, y, _ in points]
    bpy.data.objects.remove(thing)
    blown = [(x/wide, y/wide, z/tall) for x, y, z in blown]
    # Filling draws the sides in and leaves the corners as long ears. Take most of that back.
    drawn = []
    for (x, y, z), (u, v) in zip(blown, flat_):
        a, b = u-.5, v-.5
        k = 1-.16*(4*a*b)**2-.03*max(4*a*a, 4*b*b)*(1-16*a*a*b*b)
        drawn.append((.25*x+.75*a*k, .25*y+.75*b*k, z))
    blown = drawn
    result = blown, faces, hem, flat_
    _SEWN[seed] = result
    return result


def cushion(m, at, size, color, *turns, piping=CREAM, seed=0, cord=.011, button=None):
    """A stuffed cushion that lies flat until it is turned. "size" is its width, height and depth, and
    "color" a name or a function of two shares across the cloth."""
    points, faces, hem, sheet_ = _sew(seed)
    w, h, d = size
    part = Relief()

    def settle(p):
        x, y, z = p
        # A dent where the button pulls it in.
        dent = 1-(.62*2.718**(-(x*x+y*y)/.012) if button else 0)
        return x*w, z*h*dent, -y*d
    for p, (u, v) in zip(points, sheet_):
        rim = min(u, 1-u, v, 1-v)
        base = color(u, v) if callable(color) else paint(color)
        fold = .05*sin(40*(u if min(v, 1-v) < min(u, 1-u) else v))*smooth(.2, .02, rim)
        part.point(settle(p), mul(base, .84+.2*smooth(0, .22, rim)+fold+.06*(p[2] > 0)))
    for a, b, c, e in faces:
        part.faces += [(a, b, c), (a, c, e)]
    if piping:
        hoop(part, [(settle(points[i]), cord, .96+.08*(k % 2)) for k, i in enumerate(hem)], piping)
    if button:
        for s in (1, -1):
            ball(part, (0, s*h*.2, 0), (.02, .012, .02), button, 14)
    plainly(part, 0)
    put(m, part, at, *turns)


def pad(m, at, half, color, *turns, r=.05, puff=.015, n=(14, 8, 14), shape=None, seed=0, even=False):
    """A stuffed block with rounded edges, for seats, arms and mattresses. "color" is a name or a function of
    the face it is on and where it is there. "shape" moves each point before it is turned. "even" spaces the
    points evenly, so that patches and stripes end on a row of them."""
    part = Relief()
    hx, hy, hz = half
    r = min(r, .98*min(half))
    spots = {}

    def ease(t):
        return t if even else .4*t+.6*sin(t*pi/2)

    def vertex(cell, face, u, v):
        key = cell
        if key in spots:
            return spots[key]
        q = [ease(2*c/k-1) for c, k in zip(cell, n)]
        p = [a*b for a, b in zip(q, half)]
        core = [max(r-b, min(b-r, a)) for a, b in zip(p, half)]
        out = sub(p, core)
        out = unit(out) if sum(k*k for k in out) > 1e-12 else Y
        a, b = (q[k] for k in range(3) if k != face)
        swell = puff*max(0, 1-a*a)**.6*max(0, 1-b*b)**.6
        p = add(core, mul(out, r+swell))
        base = color(face, q) if callable(color) else paint(color)
        soft = .5+.5*sin(7*q[0]+4*q[2]+3*q[1]+seed)
        tint = mul(base, (.88+.1*q[1])*(1+.05*soft)+.06*(swell/puff if puff else 0))
        if shape:
            p = shape(p, q)
        spots[key] = part.point(p, tint)
        return spots[key]
    for face in range(3):
        a, b = (k for k in range(3) if k != face)
        for side in (0, 1):
            for i in range(n[a]):
                for j in range(n[b]):
                    quad = []
                    for di, dj in ((0, 0), (1, 0), (1, 1), (0, 1)):
                        cell = [0, 0, 0]
                        cell[face], cell[a], cell[b] = side*n[face], i+di, j+dj
                        quad.append(vertex(tuple(cell), face, 0, 0))
                    # The cross product of the other two axes points along X and Z, but against Y.
                    if (side == 1) == (face == 1):
                        quad = quad[::-1]
                    part.faces += [(quad[0], quad[1], quad[2]), (quad[0], quad[2], quad[3])]
    plainly(part, 0)
    put(m, part, at, *turns)


def piping(m, points, color=CREAM, r=.011, closed=True):
    first = len(m.points)
    if closed:
        hoop(m, [(p, r, .96+.08*(i % 2)) for i, p in enumerate(points)], color, 8)
    else:
        m.sweep([(p, r, .96+.08*(i % 2)) for i, p in enumerate(points)], color, 8)
    plainly(m, first)


def patched(colors, across, down, seed=0):
    """Patchwork: plain, sprigged, checked and striped squares with a pale seam between them."""
    def color(u, v):
        i, j = min(int(u*across), across-1), min(int(v*down), down-1)
        a, b = u*across-i, v*down-j
        k = (i*2+j*3+seed) % len(colors)
        base = paint(colors[k])
        kind = (i+j*2+seed) % 4
        pale = 0
        if kind == 1:
            pale = .3*smooth(.2, .12, sqrt((a-.5)**2+(b-.5)**2))
        elif kind == 2:
            pale = .18*(sin(a*tau*2) > 0)
        edge = min(a, 1-a, b, 1-b)
        base = mix(base, paint("fff4dc"), pale)
        return mul(base, .62+.4*smooth(0, .13, edge))
    return color


def striped(colors, count, along=0):
    """Broad and narrow stripes by turns, across the first or the second share."""
    def color(u, v):
        t = (u, v)[along]*count
        k = int(t) % len(colors)
        return paint(colors[k])
    return color


def rush(m, w, d, y, r=.0145, colors=("c9a45c", "b98f4c", "d6b571"), front=1.0, back=.86):
    """A seat of twisted rushes. Each strand comes in over a rail and turns back at the diagonal, so
    that four fans meet in the middle. The seat is narrower at the back."""
    def at(u, v, lift=0.0):
        k = back+(front-back)*(v+1)/2
        sag = .02*(1-u*u)*(1-v*v)
        return u*w/2*k, y-sag+lift, v*d/2
    first = len(m.points)
    # What is under the strands.
    base = [at(u, v, -.012) for u, v in ((-1, -1), (-1, 1), (1, 1), (1, -1))]
    m.cap([m.point(p, tone("8a6a38", .8)) for p in base])
    m.cap([m.point(add(p, (0, -.008, 0)), tone("8a6a38", .7)) for p in base[::-1]])
    for side in range(4):
        long = w if side % 2 == 0 else d
        count = max(8, round(long/(r*1.9)))
        for i in range(count):
            t = -1+2*(i+.5)/count
            inner = abs(t)
            path = []
            for k, (s, lift) in enumerate(((1.075, -.05), (1.085, -.02), (1.04, .012), (.97, .016), (max(inner, .5)*.5+.48, .012), (inner*1.0, .004))):
                a, b = (t, s) if side == 0 else (s, t) if side == 1 else (t, -s) if side == 2 else (-s, t)
                path.append((at(a, b, lift), r*(1+.05*sin(3*i+k)), .9+.04*k+.05*sin(5*i+2*k)))
            m.sweep(path, colors[(i+side) % 3], 7, Y if side % 2 else X)
    plainly(m, first)


def seam_flower(m, at, facing, r, color=CREAM):
    first = len(m.points)
    bloom(m, at, facing, r, color)
    plainly(m, first)


# Motifs in low relief on the current plane, each about as big as a flower of that size.

def acorn_mark(m, x, y, z, r, color="d9a04e"):
    for s in (-1, 1):
        sprig(m, x+r*.75*s, y+r*.5, z, pi/2-.95*s, r*.62, r*.26, (SAGE, "93ad68")[s > 0], r*.2)
    sprig(m, x, y-r*.22, z+r*.05, -pi/2, r*.74, r*.46, color, r*.32)
    sprig(m, x, y+r*.28, z+r*.12, 0, r*.58, r*.27, "8d5c38", r*.34)
    m.cord([m.pos(x, y+r*.45, z+r*.2), m.pos(x+r*.1, y+r*.85, z+r*.2)], r*.09, "8d5c38", 6, X)


def apple_mark(m, x, y, z, r, color="c4483a"):
    ball(m, m.pos(x, y-r*.1, z), (r*.72, r*.68, r*.34), color, 18)
    m.cord([m.pos(x, y+r*.4, z+r*.2), m.pos(x+r*.1, y+r*.85, z+r*.2)], r*.09, "7a4c30", 6, X)
    sprig(m, x+r*.42, y+r*.68, z+r*.12, .35, r*.42, r*.2, "6d8b50", r*.14)


def berry_mark(m, x, y, z, r, color="b9503c"):
    for s in (-1, 1):
        sprig(m, x+r*.7*s, y+r*.45, z, pi/2-1.1*s, r*.6, r*.25, (SAGE, "93ad68")[s > 0], r*.18)
    for a in (.52, 2.62, 4.71):
        ball(m, m.pos(x+r*.36*cos(a), y-r*.05+r*.36*sin(a), z+r*.08), (r*.35, r*.35, r*.28), color, 14)


def heart_mark(m, x, y, z, r, color="c4604a"):
    shaped(m, [(x+r*.95*sin(t)**3, y+r*(.82*cos(t)-.3*cos(2*t)-.12*cos(3*t))) for t in (i*tau/30 for i in range(30))], z-.004, z+r*.12, color, r*.12, r*.12, both=False)


def sun_mark(m, x, y, z, r, color="eeb644"):
    for i in range(12):
        a = i*tau/12
        long = r*(.3 if i % 2 else .22)
        sprig(m, x+(r*.95-long)*cos(a), y+(r*.95-long)*sin(a), z, a, long, r*.11, color, r*.12)
    ball(m, m.pos(x, y, z), (r*.46, r*.46, r*.2), "f2c45a", 22)


def wheat_mark(m, x, y, z, r, color="e0b04e"):
    for turn in (-.5, 0, .5):
        way = (sin(turn), cos(turn))
        foot = (x, y-r)
        m.cord([m.pos(foot[0], foot[1], z+.002), m.pos(foot[0]+way[0]*r*1.2, foot[1]+way[1]*r*1.2, z+.002)], r*.05, "c49c58", 5, X)
        for k in range(4):
            q = r*(1.05+.24*k)
            for s in (-1, 1):
                sprig(m, foot[0]+way[0]*q+s*way[1]*r*.12, foot[1]+way[1]*q-s*way[0]*r*.12, z, pi/2-turn-.45*s, r*.19, r*.085, color, r*.09)


def fern_mark(m, x, y, z, long, side=1):
    """A frond that runs to one side."""
    m.cord([m.pos(x, y, z+.002), m.pos(x+side*long*.5, y+long*.07, z+.002), m.pos(x+side*long, y, z+.002)], .003, "6d8b50", 5, X)
    for k in range(8):
        t = .1+.11*k
        q = long*.2*(1-t*.8)
        for s in (-1, 1):
            sprig(m, x+side*(long*t+q*.4), y+long*.28*t*(1-t)+s*q*.8, z, (.95*s if side > 0 else pi-.95*s), q, q*.36, ("a9c090", SAGE)[k % 2], .007)


def rose_mark(m, x, y, z, r, color="cf6f66"):
    for k in range(3):
        b = .6+k*2.2
        sprig(m, x+r*.95*cos(b), y+r*.95*sin(b), z-.003, b, r*.6, r*.27, ("7d9a5a", "93ad68", "6d8b50")[k], r*.14)
    for ring, (q, count, size) in enumerate(((.5, 6, .45), (.24, 4, .33))):
        for k in range(count):
            b = k*tau/count+ring*.5
            sprig(m, x+r*q*cos(b), y+r*q*sin(b), z+r*.1*(ring+.6), b+pi/2, r*size, r*size*.7, color, r*.2)
    sprig(m, x, y, z+r*.34, 0, r*.2, r*.2, "b9504a", r*.13)


def sewn(m, at, facing, r, mark, *more):
    """A motif on cloth, turned to face a way."""
    first = len(m.points)
    n = unit(facing)
    side = unit(cross(Y, n))
    m.plane(at, side, cross(n, side))
    mark(m, 0, 0, 0, r, *more)
    m.plane()
    plainly(m, first)


def vine(m, points, z_out, leaf=.03, colors=("7d9a5a", "93ad68", "6d8b50"), blooms=()):
    """A painted vine in low relief on the current plane, with leaves by turns and flowers at some points."""
    first = len(m.points)
    m.cord([m.pos(x, y, z_out+.002) for x, y in points], .0045, colors[2], 6, m.n)
    for i in range(1, len(points)-1):
        (x0, y0), (x1, y1) = points[i-1], points[i+1]
        a = atan2(y1-y0, x1-x0)
        s = (-1)**i
        x, y = points[i]
        b = a+s*.9
        sprig(m, x+leaf*.8*cos(b), y+leaf*.8*sin(b), z_out, b, leaf, leaf*.42, colors[i % 2], .009)
    for x, y, r, c in blooms:
        if callable(c):
            c(m, x, y, z_out+.002, r)
        else:
            flower(m, x, y, z_out+.004, r, c)
    plainly(m, first)
