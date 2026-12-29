"""Cushions, upholstery, thick cloth and wool.

Cushions are two squares of cloth that Blender sews together and blows up, so their seams pucker as real
ones do. That needs Blender or the bpy package."""
from math import atan2, cos, pi, sin, sqrt, tau

import bpy  # Before anything of mathutils, outside Blender.
from mathutils import noise

from .core import GOLDEN, X, Y, add, cross, mix, mul, paint, smooth, sub, tone, unit
from .marks import plainly
from .palette import CREAM, FLEECE
from .place import put
from .plants import bloom
from .relief import Relief
from .shapes import ball, hoop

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
    """A stuffed cushion that lies flat until it is turned. "size" is its width, thickness and depth, and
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
    """A cord along the edge of a cushion or a seat."""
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


def seam_flower(m, at, facing, r, color=CREAM, sides=12):
    """A flower sewn on cloth. bloom() without the wood grain."""
    first = len(m.points)
    bloom(m, at, facing, r, color, sides=sides)
    plainly(m, first)


def sewn(m, at, facing, r, mark, *more):
    """A motif on cloth, turned to face a way."""
    first = len(m.points)
    n = unit(facing)
    side = unit(cross(Y, n))
    m.plane(at, side, cross(n, side))
    mark(m, 0, 0, 0, r, *more)
    m.plane()
    plainly(m, first)


def cloth(m, path, across, half, thick, color, columns=16, place=None):
    """Thick cloth along a path. "color" gets a share along it, one across from -1 to 1, and which side it is."""
    first = len(m.points)
    across = unit(across)
    vs = [-1, -.975, -.93]+[-.86+1.72*k/(columns-1) for k in range(columns)]+[.93, .975, 1]
    rings = []
    for i, p in enumerate(path):
        way = unit(sub(path[min(i+1, len(path)-1)], path[max(i-1, 0)]))
        n = cross(across, way)
        end = .45 if i in (0, len(path)-1) else 1
        ring = []
        for side in (1, -1):
            for v in (vs if side > 0 else vs[-2:0:-1]):
                bulge = sqrt(max(0, 1-max(0, (abs(v)-.86)/.14)**2))
                q = add(p, mul(across, v*half), mul(n, side*thick/2*bulge*end))
                ring.append(m.point(place(q, i/(len(path)-1), v) if place else q, mul(color(i/(len(path)-1), v, side), .9+.12*bulge)))
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        m.strip(a, b)
    m.cap(rings[0][::-1])
    m.cap(rings[-1])
    plainly(m, first)


def puff(m, at, radii, seed, color=FLEECE[0], n=26, curl=1.0, whorl=None):
    """A lump of wool, with soft waves all over. "whorl" is the way that a rolled lock faces."""
    if whorl:
        across = unit(cross(whorl, X if abs(whorl[0]) < .8 else Y))
        over = cross(whorl, across)
    rows = round(n*.6)
    last = None
    for i in range(rows+1):
        b = .06+(pi-.12)*i/rows
        row = []
        for j in range(n):
            a = j*tau/n
            way = (sin(b)*cos(a), cos(b), sin(b)*sin(a))
            q = add(mul(way, 2.7), (seed*3.1, seed*1.7, 0))
            lumps = abs(noise.noise(q))
            fine = abs(noise.noise(mul(q, 2.3)))
            k = 1+curl*(.24*lumps+.07*fine-.07)
            groove = 0
            if whorl:
                # The lock winds inwards, as a snail shell does.
                u, v = (sum(p*q for p, q in zip(way, side)) for side in (across, over))
                groove = max(0, cos(atan2(v, u)-9.5*sqrt(u*u+v*v)+seed))**3*smooth(-.35, .1, sum(p*q for p, q in zip(way, whorl)))
                k -= .17*groove
            row.append(m.point(add(at, tuple(r*w*k for r, w in zip(radii, way))), paint(color, .92+.2*lumps+.1*fine+.05*way[1]-.34*groove)))
        if last:
            m.strip(last, row)
        else:
            m.cap(row[::-1])
        last = row
    m.cap(last)


def fleece(m, at, radii, seed, tone=0, curls=24, n=16):
    """A lock of raw wool: small puffs packed together, as on the footstool."""
    puff(m, at, mul(radii, .8), seed, FLEECE[tone], n+4, .5)
    size = 1.95/sqrt(curls)
    for i in range(curls):
        y = 1-2*(i+.5)/curls
        a = i*GOLDEN+seed
        s = sqrt(1-y*y)
        way = (s*cos(a), y, s*sin(a))
        r = size*(1+.2*sin(5*i+seed))
        puff(m, add(at, tuple(u*v*.74 for u, v in zip(radii, way))), tuple(u*r for u in radii), i+seed*5, FLEECE[(tone+(i % 4 == 0)) % 3], n+2, .75, unit(way))


def wisp(m, points, r, seed):
    """Loose wool that trails off in ever smaller puffs. Keep the points closer together than "r", or it looks like beads."""
    for i, p in enumerate(points):
        k = r*(1-.72*i/(len(points)-1))
        puff(m, p, (k*1.25, k*.85, k), seed+i, FLEECE[(seed+i) % 3], 12, .75)
