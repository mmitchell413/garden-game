"""Build the rainwater toys, the clipped box figures and the play pieces for each season.

Shares its parts with decorations.py, and is run the same way:
    blender --background --python tools/models/weather_garden.py
Add -- NAME [NAME ...] to build only some. Run finish.py with the same names afterwards.

Everything faces +Z. Parts that move, flow, glow or grow are models of their own. The box figures are
sculpted once as a smooth body. Willow rods follow slices through it, and real box shoots cover it.
"""
import random
import sys
from math import atan2, cos, exp, log, pi, sin, sqrt, tau
from pathlib import Path

import bpy  # Has to come before bmesh and mathutils outside Blender.
import bmesh
from mathutils import Vector, noise
from mathutils.kdtree import KDTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
from boundaries import sprig  # noqa: E402
from cottage import Relief  # noqa: E402
from decorations import CLAY, EARTH, LEAF, ball, beam, board, flat, hoop  # noqa: E402
from decorations_finds import cane, coat, sheet as solid  # noqa: E402
from decorations_more import put, rock, spin, tuft  # noqa: E402
from furniture import bowed, clean, grained, plainly, run, shaped, span, tone  # noqa: E402
from garden_kit import O, X, Y, Z, add, cross, finer, mul, paint, sub, unit  # noqa: E402
from gathering import WILLOW, WILLOW_DARK, grass, moss, sawn, stone  # noqa: E402
from market import CREAM, DARK, HONEY, OAK  # noqa: E402
from outings import bend, blade, lash, sheet  # noqa: E402
from sculpted import GOLDEN, creases, mix, smooth  # noqa: E402
from structures import ROPE, collar, save  # noqa: E402
from wildlife import plume  # noqa: E402

DOWN = mul(Y, -1)
WATER, FALL = "86b0b4", "c5e3e6"
WEATHERED = ("9f8f7b", "91826f", "aa9b88", "887a68")


def dot(a, b):
    return sum(p*q for p, q in zip(a, b))


def size_of(v):
    return sqrt(dot(v, v))


def wave(*p):
    """A slow wobble from -1 to 1."""
    return noise.noise(Vector((*p, 0, 0, 0)[:3]))


# --- Clipped box ---------------------------------------------------------------------------

BOX = ("54793d", "628846", "4a6d3a", "709350")
FRESH = ("9fb95e", "b2c873")


class Body:
    """A smooth body from overlapping parts: its points, faces and the way that each point faces."""
    def __init__(self, part, voxel, triangles, shrink=0.0, below=None, ease=4, groove=None):
        mesh = bpy.data.meshes.new("body")
        mesh.from_pydata([(x, -z, y) for x, y, z in part.points], [], [list(f) for f in part.faces])
        mesh = self.skinned(mesh, voxel, ease, None)
        if below is not None:
            bm = bmesh.new()
            bm.from_mesh(mesh)
            low, way = below
            cut = bmesh.ops.bisect_plane(bm, geom=bm.verts[:]+bm.edges[:]+bm.faces[:], plane_co=(0, 0, low), plane_no=(way[0], -way[2], way[1]), clear_outer=True)
            bmesh.ops.holes_fill(bm, edges=[e for e in cut["geom_cut"] if isinstance(e, bmesh.types.BMEdge)], sides=0)
            bm.to_mesh(mesh)
            bm.free()
            mesh = self.skinned(mesh, voxel, ease+14, None)
        if shrink:
            for v, n in [(v, v.normal.copy()) for v in mesh.vertices]:
                v.co -= n*shrink
        if groove:
            # Shears cut a line into it.
            for v, n in [(v, v.normal.copy()) for v in mesh.vertices]:
                v.co -= n*.026*groove((v.co.x, v.co.z, -v.co.y))
        self.fine = mesh
        thin = self.skinned(mesh.copy(), None, 0, triangles)
        self.points = [Vector((v.co.x, v.co.z, -v.co.y)) for v in thin.vertices]
        self.ways = [Vector((v.normal.x, v.normal.z, -v.normal.y)) for v in thin.vertices]
        thin.calc_loop_triangles()
        self.faces = [tuple(t.vertices) for t in thin.loop_triangles]
        self.open = creases(self.points, self.faces, self.ways, .3)

    @staticmethod
    def skinned(mesh, voxel, ease, triangles):
        thing = bpy.data.objects.new("body", mesh)
        scene = bpy.data.scenes.new("body")
        scene.collection.objects.link(thing)
        if voxel:
            skin = thing.modifiers.new("skin", "REMESH")
            skin.mode, skin.voxel_size = "VOXEL", voxel
            soft = thing.modifiers.new("ease", "SMOOTH")
            soft.factor, soft.iterations = .5, ease
        else:
            thin = thing.modifiers.new("thin", "DECIMATE")
            thin.ratio = min(1, triangles/sum(len(p.vertices)-2 for p in mesh.polygons))
        layer = scene.view_layers[0]
        layer.update()
        graph = layer.depsgraph
        graph.update()
        out = bpy.data.meshes.new_from_object(thing.evaluated_get(graph), depsgraph=graph)
        bpy.data.scenes.remove(scene)
        bpy.data.objects.remove(thing)
        return out

    def slices(self, at, way, least=.12):
        """The outlines where a plane cuts through the body, as closed loops of points."""
        bm = bmesh.new()
        bm.from_mesh(self.fine)
        cut = bmesh.ops.bisect_plane(bm, geom=bm.verts[:]+bm.edges[:]+bm.faces[:], plane_co=(at[0], -at[2], at[1]), plane_no=(way[0], -way[2], way[1]), clear_outer=True, clear_inner=True)
        near = {}
        for e in cut["geom_cut"]:
            if isinstance(e, bmesh.types.BMEdge):
                a, b = e.verts
                near.setdefault(a, []).append(b)
                near.setdefault(b, []).append(a)
        loops = []
        while near:
            v = next(iter(near))
            path = [v]
            while True:
                onward = [q for q in near.pop(path[-1], ()) if q in near]
                if not onward:
                    break
                path.append(onward[0])
            points = [(q.co.x, q.co.z, -q.co.y) for q in path]
            if len(points) > 5 and sum(size_of(sub(a, b)) for a, b in zip(points, points[1:])) > least:
                loops.append(points)
        bm.free()
        return loops


def eased(loop, step=.038, passes=2):
    """A loop with even gaps between its points, as a rod would bend."""
    closed = loop+[loop[0]]
    gone = [0]
    for a, b in zip(closed, closed[1:]):
        gone.append(gone[-1]+size_of(sub(a, b)))
    count = max(10, round(gone[-1]/step))
    out, k = [], 0
    for i in range(count):
        want = gone[-1]*i/count
        while gone[k+1] < want:
            k += 1
        t = (want-gone[k])/max(gone[k+1]-gone[k], 1e-9)
        out.append(mix(closed[k], closed[k+1], t))
    for _ in range(passes):
        out = [mul(add(out[i-1], p, p, out[(i+1) % count]), .25) for i, p in enumerate(out)]
    return out


def cage(m, loops, r=.0095, above=None, ends=()):
    """Bent willow rods, tied with cord where they cross. "ends" are rods that do not close."""
    made = []
    for k, loop in enumerate(loops):
        points = eased(loop)
        if above is not None and max(p[1] for p in points) < above:
            continue
        first = len(m.points)
        thick = r*(1+.12*sin(k*2.1))
        hoop(m, [(add(p, mul((wave(9*p[0], 9*p[1], k), 0, wave(9*p[2], 9*p[1], k+5)), .006)), thick*(1+.1*sin(i*.9+k)), .95+.09*sin(i*1.3+k)) for i, p in enumerate(points)],
             (WILLOW, "a57c45", WILLOW_DARK, "c49c58")[k % 4], 6)
        plainly(m, first)
        made.append(points)
    for k, path in enumerate(ends):
        first = len(m.points)
        m.sweep([(p, r*(1+.1*sin(i*.9+k)), .97+.08*sin(i*1.3+k)) for i, p in enumerate(path)], (WILLOW, "a57c45")[k % 2], 7, Y if abs(unit(sub(path[1], path[0]))[1]) < .7 else unit((.6, 0, .8)))
        plainly(m, first)
        made.append(path)
    done = []
    for i, a in enumerate(made):
        for b in made[:i]:
            near = sorted((size_of(sub(p, q)), u, v) for u, p in enumerate(a) for v, q in enumerate(b))
            for d, u, v in near:
                if d > .034:
                    break
                p = mul(add(a[u], b[v]), .5)
                if all(size_of(sub(p, q)) > .07 for q in done):
                    done.append(p)
                    first = len(m.points)
                    way = unit(sub(a[min(u+1, len(a)-1)], a[max(u-1, 0)]))
                    m.profile(p, [(-.016, r*1.2, .7), (-.012, r*1.75, .95), (-.004, r*1.6, .85), (.001, r*1.85, 1.05), (.007, r*1.6, .85), (.012, r*1.75, 1), (.016, r*1.2, .8)], ROPE, 8, way, ref=X if abs(way[0]) < .8 else Y)
                    plainly(m, first)
    return made


def box_leaf(m, root, way, face, length, width, color, soft=None, light=1.0):
    """A small, blunt oval leaf, cupped a little."""
    side = unit(cross(way, face))
    up = cross(side, way)
    base = paint(color)
    ids = []
    for t, s, h, k in ((0, 0, 0, .7), (.38, -.93, .3, .92), (.38, .93, .3, .97), (.8, -.72, .14, 1.05), (.8, .72, .14, 1.1), (1, 0, -.1, 1.14)):
        i = m.point(add(root, mul(way, length*t), mul(side, width*s), mul(up, width*h)), mul(base, k*light))
        ids.append(i)
        m.normals[i] = add(mul(add(up, mul(side, -.4*s)), .62), soft or up)
    a, l, r, u, v, t = ids
    m.faces += [(a, r, l), (l, r, v), (l, v, u), (u, v, t)]


def shoot(m, p, out, length, rng, colors, light=1.0, pairs=2, lean=.55, tip=True):
    """The end of a box twig: opposite pairs of leaves, each pair across the one below."""
    side = unit(cross(out, X if abs(out[0]) < .8 else Y))
    over = cross(out, side)
    turn = rng.uniform(0, pi)
    for k in range(pairs+(1 if tip else 0)):
        last = k == pairs
        for s in (0, pi):
            a = turn+k*pi/2+s+rng.uniform(-.2, .2)
            away = add(mul(side, cos(a)), mul(over, sin(a)))
            rise = 1.5 if last else lean+.35*k+rng.uniform(-.12, .15)
            way = unit(add(away, mul(out, rise)))
            face = unit(sub(out, mul(away, rise*.8)))
            long = length*(.72 if last else 1-.08*k)*rng.uniform(.88, 1.12)
            box_leaf(m, add(p, mul(out, length*.16*k)), way, face, long, long*.33, colors[1 if last and len(colors) > 1 else 0], out, light*(1+.05*k))


def spread(body, gap, seed, keep=None):
    """Places on a body, about evenly far from each other."""
    rng = random.Random(seed)
    areas = []
    for a, b, c in body.faces:
        areas.append((body.points[b]-body.points[a]).cross(body.points[c]-body.points[a]).length/2)
    whole = sum(areas)
    gaps = gap if callable(gap) else lambda p: gap
    widest = max(gaps(p) for p in body.points)
    least = min(gaps(p) for p in body.points)
    count = int(whole/(least*least)*6)
    picks = rng.choices(range(len(areas)), areas, k=count)
    cells, out = {}, []
    for f in picks:
        a, b, c = body.faces[f]
        u, v = rng.random(), rng.random()
        if u+v > 1:
            u, v = 1-u, 1-v
        w = 1-u-v
        p = body.points[a]*w+body.points[b]*u+body.points[c]*v
        n = (body.ways[a]*w+body.ways[b]*u+body.ways[c]*v).normalized()
        o = body.open[a]*w+body.open[b]*u+body.open[c]*v
        g = gaps(p)
        cell = tuple(int(k//widest) for k in p)
        if any((p-q).length_squared < g*g for i in (-1, 0, 1) for j in (-1, 0, 1) for k in (-1, 0, 1) for q in cells.get((cell[0]+i, cell[1]+j, cell[2]+k), ())):
            continue
        if keep and not keep(p, n):
            continue
        cells.setdefault(cell, []).append(p)
        out.append((tuple(p), tuple(n), o))
    return out


def foliage(m, body, gap, length, seed, fresh=.03, keep=None, pale=None, groove=None, fine=None):
    """Dense, clipped box over a dark heart. "pale" says how much fresher a place looks, "groove" where
    shears cut a line, and "fine" how small the leaves are."""
    rng = random.Random(seed)
    first = len(m.points)
    ids = [m.point(tuple(p), paint("44683a", (.5+.45*o)*(1-(.5*groove(p) if groove else 0)))) for p, o in zip(body.points, body.open)]
    for i, n in zip(ids, body.ways):
        m.normals[i] = tuple(n)
    m.faces += [tuple(ids[k] for k in f) for f in body.faces]
    for p, n, o in spread(body, gap, seed, keep):
        light = .62+.48*smooth(.25, .85, o)+.07*wave(5*p[0], 5*p[1], 5*p[2]+seed)
        broad = wave(3.1*p[0]+seed, 3.1*p[1], 3.1*p[2])
        cut = groove(p) if groove else 0
        if cut > .72:
            continue
        light *= 1.06-.5*cut if groove else 1
        size = length*(fine(p) if fine else 1)*(1-.3*cut)
        young = rng.random() < fresh+(pale(p) if pale else 0)
        color = BOX[min(3, int((rng.random()*.7+.5*broad+.35)*4)) % 4]
        way = unit(add(n, (rng.uniform(-.3, .3), rng.uniform(-.05, .4), rng.uniform(-.3, .3))))
        base = add(p, mul(n, -.004))
        if young:
            shoot(m, base, way, size*1.12, rng, (FRESH[0] if rng.random() < .5 else BOX[3], FRESH[1]), light*1.04, 2, .8)
        else:
            shoot(m, base, way, size, rng, (color,), light, 2, .4, tip=False)


def seedling(m, root, height, seed, length=.04):
    """A young box plant that has just been set: a few thin stems with their first leaves."""
    rng = random.Random(seed)
    for k in range(4):
        a = seed+k*GOLDEN
        high = height*(1-.17*k)
        out = .3*high
        path = [add(root, (out*t*t*cos(a), high*t-.01, out*t*t*sin(a))) for t in (0, .33, .66, 1)]
        first = len(m.points)
        m.sweep([(p, .0065*(1-.17*i), .8+.1*i) for i, p in enumerate(path)], "8a6b45", 6, X)
        for i in range(1, 9):
            t = .22+.1*(i-.5)*.98
            p = (root[0]+out*t*t*cos(a), root[1]+high*t-.01, root[2]+out*t*t*sin(a))
            shoot(m, p, unit((.5*t*cos(a), 1, .5*t*sin(a))), length*(1.05-.03*i), rng, (BOX[(i+k) % 4],), 1.05, 1, .5, tip=False)
        shoot(m, path[-1], unit(sub(path[-1], path[-2])), length, rng, (BOX[3], FRESH[1]), 1.08, 1, .9)
        plainly(m, first)


def ground(m, center, r, square=False, height=.05, seed=1, clods=26):
    """Dark, crumbled soil. It rises a little in the middle and breaks up into clods at its rim."""
    first = len(m.points)

    def lie(t, v):
        a = v*tau
        k = r*t
        if square:
            k *= min(1/max(abs(cos(a)), abs(sin(a))), 1.36)
        elif t > .8:
            k *= 1+.1*wave(2*cos(a), 2*sin(a), seed)
        x, z = k*cos(a), k*sin(a)
        bump = .016*wave(13*x+seed, 13*z)+.012*wave(29*x, 29*z, seed)
        drop = 0 if square else -.03*smooth(.86, 1, t)
        return center[0]+x, center[1]+height*(1-t*t)+bump*smooth(1.02, .8, t)+drop, center[2]+z
    sheet(m, 12, 44, lie, lambda u, v: tone("5b463b", .84+.5*max(-.4, wave(11*u*cos(v*tau), 11*u*sin(v*tau), seed))))
    for i in range(clods):
        t = sqrt((i+.5)/clods)*(.92 if square else 1.0)
        a = i*GOLDEN+seed
        p = lie(min(t, .97), (a/tau) % 1)
        s = .012+.011*((i*.618) % 1)
        lumpy(m, add(p, (0, s*.3, 0)), (s*1.2, s*.85, s), i+seed, ("65503f", "4f3d33", "705a49")[i % 3], 9)
    plainly(m, first)


def lumpy(m, at, radii, seed, color, n=10, rough=.35):
    """A small clod or crumb."""
    rows = max(5, round(n*.6))
    last = None
    for i in range(rows+1):
        b = .12+(pi-.24)*i/rows
        row = []
        for j in range(n):
            a = j*tau/n
            way = (sin(b)*cos(a), cos(b), sin(b)*sin(a))
            k = 1+rough*wave(1.7*way[0]+seed*3.1, 1.7*way[1], 1.7*way[2])
            row.append(m.point(add(at, tuple(q*w*k for q, w in zip(radii, way))), paint(color, .86+.2*way[1])))
        if last:
            m.strip(last, row)
        else:
            m.cap(row[::-1])
        last = row
    m.cap(last)


def planter(m, wide=.7, high=.27, seed=0.0, mark=None):
    """A square box of weathered boards, pegged to four posts."""
    h = wide/2
    post = .068
    for i, (sx, sz) in enumerate(((-1, -1), (1, -1), (1, 1), (-1, 1))):
        x, z = sx*(h-post/2), sz*(h-post/2)
        first = len(m.points)
        top = high+.028+.006*sin(3*i+seed)
        rings = []
        for y, k, s in ((0, .86, .6), (.012, 1, .8), (.1, 1, .95), (top*.6, .99, 1), (top-.03, 1.0, 1.02), (top-.022, .93, .8), (top-.012, 1.03, 1.08), (top, .9, 1.14), (top+.006, .5, 1.12)):
            ring = []
            for q in range(16):
                a = q*tau/16+pi/16
                c = (abs(cos(a))**5+abs(sin(a))**5)**-.2
                ring.append(m.point((x+post/2*k*c*cos(a), y, z-post/2*k*c*sin(a)), tone(WEATHERED[(i+2) % 4], s*.95)))
            rings.append(ring)
        for p, q in zip(rings, rings[1:]):
            m.strip(p, q)
        m.cap(rings[0][::-1])
        m.cap(rings[-1])
        grained(m, first, "upright", .13+.27*i+seed)
    for side in range(4):
        a = side*pi/2
        u, n = (cos(a), 0, -sin(a)), (sin(a), 0, cos(a))
        rows = 2
        for row in range(rows):
            first = len(m.points)
            low, up = .025+(high-.035)*row/rows+.002, .025+(high-.035)*(row+1)/rows-.003
            m.plane(mul(n, h-.052), u, Y)
            q = side*2.1+row*1.3+seed
            bowed(m, span(-(h-post*.62), h-post*.62, 15), lambda x: low+.0025*wave(6*x, q), lambda x: up+.0035*wave(5*x, q, 4), lambda x: .018+.0025*sin(q)+.002*wave(3*x, q, 9), .036, WEATHERED[(side*2+row*3) % 4], q, edge=.01, place=lambda p: m.pos(*p))
            grained(m, first, "lengthwise" if side % 2 else "board", q)
            for s in (-1, 1):
                # Pegs go through the post into the board.
                m.plane(mul(n, h), u, Y)
                first = len(m.points)
                m.profile(m.pos(s*(h-post/2), (low+up)/2+.004*s, -.006), [(0, .011, .8), (.01, .011, .95), (.014, .008, 1.1), (.015, .002, 1.1)], "c9a06c", 10, n, ref=Y)
                plainly(m, first)
        if mark:
            m.plane(mul(n, h-.052+.034), u, Y)
            mark(m, side)
    m.plane()
    # The bottom is closed.
    first = len(m.points)
    flat(m, 0)
    m.slab([(-h+.04, -h+.04), (h-.04, -h+.04), (h-.04, h-.04), (-h+.04, h-.04)], .02, .045, WEATHERED[3], .004, closed=True)
    m.plane()
    plainly(m, first)
    ground(m, (0, high-.045, 0), h-.05, True, .035, seed+2, 30)


def swept(part, rows, n=22, ref=X, soften=False):
    part.sweep([(p, r, 1) for p, r in rows], "ffffff", n, ref, soften=soften)


def curve(rows, steps=5):
    """Smooth rows of (centre, radius)."""
    flat_ = finer([(*p, r) for p, r in rows], steps)
    return [(q[:3], q[3]) for q in flat_]


_BODIES = {}


def bodies(name, build, voxel, triangles, low, tilt=Y, groove=None):
    """The whole body and the part that is covered halfway."""
    if name not in _BODIES:
        part = Relief()
        build(part)
        _BODIES[name] = (Body(part, voxel, triangles), Body(part, voxel, triangles, -.013, groove=groove),
                         Body(part, voxel, round(triangles*.6), .012, (low, tilt)))
    return _BODIES[name]


# The snail, seen from its side. Its shell is one long coil.
SHELL = (-.09, .735)


def coil(side, out=0.0, count=96):
    """The middle of the coil on one side, and how thick it is there."""
    rows = []
    for i in range(count+1):
        t = i/count
        k = exp(-1.75*t)
        a = -1.9-2.3*tau*t
        far = .275*k
        rows.append(((SHELL[0]+far*cos(a), SHELL[1]-.02+far*sin(a), side*(.035+.085*t+out*k)), k))
    return rows


def coil_groove(p):
    """1 in the cut between two turns of the shell, and 0 on top of a turn."""
    x, y = p[0]-SHELL[0], p[1]-SHELL[1]+.02
    far = sqrt(x*x+y*y)
    if far > .345 or far < .035 or abs(p[2]) < .06 or p[1] < .4:
        return 0
    t = log(.275/far)/1.75
    off = ((-1.9-2.3*tau*t-atan2(y, x))/tau) % 1
    return smooth(.27, .5, min(off, 1-off))*smooth(.345, .3, far)*smooth(.06, .09, abs(p[2]))


def snail_form(part):
    y0 = .3
    swept(part, curve([((-.5, y0+.025, 0), .02), ((-.43, y0+.035, 0), .055), ((-.3, y0+.05, 0), .1), ((-.05, y0+.05, 0), .13), ((.17, y0+.06, 0), .125), ((.31, y0+.12, 0), .108), ((.375, y0+.25, 0), .097), ((.4, y0+.36, 0), .105), ((.425, y0+.42, 0), .1), ((.44, y0+.46, 0), .06), ((.445, y0+.475, 0), .02)], 4), 24, Z)
    # Coils: every turn sits against the one inside it, and stands a little further out to the side.
    swept(part, [((SHELL[0], SHELL[1]-.02, z), r) for z, r in ((-.125, .02), (-.11, .05), (0, .1), (.11, .05), (.125, .02))], 20, X)
    for side in (-1, 1):
        swept(part, [(p, .1*k) for p, k in coil(side)], 20, Z)
    for s in (-1, 1):
        swept(part, curve([((.41, y0+.42, .045*s), .034), ((.45, y0+.54, .078*s), .02), ((.485, y0+.64, .106*s), .02), ((.503, y0+.69, .12*s), .046), ((.511, y0+.725, .125*s), .044), ((.516, y0+.76, .128*s), .012)], 4), 14)


def topiary_snail():
    whole, thick, half = bodies("snail", snail_form, .017, 2600, .56, unit((.35, 1, 0)), lambda p: .45*coil_groove(p))
    m = Relief()

    def mark(m, side):
        # A coil, whittled into each side.
        if side % 2 == 0:
            first = len(m.points)
            m.sweep([(m.pos(.052*exp(-.17*i*.35)*cos(.35*i+1), .15+.052*exp(-.17*i*.35)*sin(.35*i+1), .006), .0048*exp(-.03*i), 1) for i in range(34)], "6d5440", 7, m.n)
            plainly(m, first)
    planter(m, .7, .29, .0, mark)
    loops = whole.slices((0, 0, 0), Z)+whole.slices((-.27, 0, 0), X)+whole.slices((SHELL[0], 0, 0), X)+whole.slices((.1, 0, 0), X)+whole.slices((.36, .5, 0), unit((.6, 1, 0)))+whole.slices((.4, .62, 0), unit((.2, 1, 0)))
    ends = [[p for p, k in coil(side, .056, 64)] for side in (-1, 1)]
    for side in (-1, 1):
        low, top = (.41, .7, .04*side), (.516, 1.055, .128*side)
        # A rod runs up one side of each stalk and down the other.
        way = unit(cross(sub(top, low), Z))
        loop = max(whole.slices(low, unit(cross(sub(top, low), way))), key=lambda q: max(p[1] for p in q))
        loop = eased(loop, .03)
        start = min(range(len(loop)), key=lambda i: loop[i][1])
        loop = loop[start:]+loop[:start]
        ends.append([p for p in loop if p[1] > .735 and p[0] > .3])
        for p, q in ((low, .3), (low, .6), (low, .86)):
            loops += [c for c in whole.slices(mix(low, top, q), unit(sub(top, low))) if min(size_of(sub(v, mix(low, top, q))) for v in c) < .06 and max(size_of(sub(v, mix(low, top, q))) for v in c) < .1]
    cage(m, loops, above=.36, ends=ends)
    for i, (x, z, h) in enumerate(((-.17, .1, .27), (.1, -.1, .32), (.2, .07, .24), (-.05, -.02, .36), (-.24, -.1, .2))):
        seedling(m, (x, .27, z), h, i+3)
    save(m, "topiary_snail")
    m = Relief()
    foliage(m, half, .032, .042, 3, .07)
    save(m, "topiary_snail_half")
    m = Relief()
    stalk = lambda p: smooth(.7, .8, p[1])*smooth(.36, .4, p[0])
    foliage(m, thick, lambda p: .0365-.008*stalk(p), .044, 5, .02, groove=coil_groove, fine=lambda p: 1-.3*stalk(p))
    save(m, "topiary_snail_full")


def hare_form(part):
    # He has heard something, and sits up straight.
    swept(part, curve([((0, .03, -.05), .1), ((0, .06, -.05), .17), ((0, .17, -.05), .205), ((0, .32, -.035), .19), ((0, .48, -.005), .16), ((0, .63, .01), .142), ((0, .75, .015), .115), ((0, .83, .02), .09), ((0, .9, .03), .06)], 4), 24)
    swept(part, curve([((0, .9, -.09), .03), ((0, .915, -.06), .085), ((0, .925, .0), .115), ((0, .915, .07), .108), ((0, .89, .14), .083), ((0, .875, .185), .062), ((0, .87, .212), .02)], 4), 24)
    swept(part, [((0, .17, -.33), .03), ((0, .175, -.31), .06), ((0, .18, -.27), .078), ((0, .18, -.23), .06)], 18)
    for s in (-1, 1):
        swept(part, curve([((.13*s, .06, -.13), .03), ((.15*s, .12, -.1), .1), ((.165*s, .17, -.02), .115), ((.155*s, .15, .07), .085), ((.14*s, .1, .11), .03)], 4), 18)
        swept(part, curve([((.13*s, .04, -.02), .03), ((.135*s, .045, .06), .052), ((.14*s, .045, .16), .053), ((.142*s, .042, .23), .042), ((.142*s, .04, .262), .012)], 4), 16)
        # Forepaws hang in front of the chest.
        swept(part, curve([((.12*s, .69, .03), .04), ((.125*s, .6, .09), .055), ((.1*s, .52, .15), .043), ((.07*s, .5, .2), .037), ((.058*s, .465, .222), .036), ((.056*s, .44, .224), .012)], 4), 14)
        swept(part, curve([((.045*s, .98, -.03), .03), ((.06*s, 1.06, -.045), .05), ((.082*s, 1.17, -.06), .058), ((.103*s, 1.28, -.075), .05), ((.118*s, 1.35, -.085), .03), ((.123*s, 1.385, -.088), .008)], 4), 16)


def hare_groove(p):
    """The hollow of each ear, and the fold between haunch and flank."""
    ear = 0
    if p[1] > 1.03 and p[2] > -.05-.1*(p[1]-1.06):
        t = (p[1]-1.06)/.29
        ear = smooth(.034, .012, abs(abs(p[0])-(.06+.052*t)))*smooth(1.03, 1.08, p[1])*smooth(1.35, 1.29, p[1])*.7
    fold = 0
    if abs(p[0]) > .1 and p[1] < .4:
        d = abs(sqrt((p[1]-.15)**2+(p[2]+.02)**2)-.165)
        fold = .72*smooth(.035, .01, d)*smooth(.05, .16, p[1])
    return max(ear, .8*fold)


def topiary_hare():
    whole, thick, half = bodies("hare", hare_form, .016, 2600, .6, unit((0, 1, -.15)), lambda p: hare_groove(p)*smooth(.6, .9, p[1]))
    m = Relief()
    ground(m, (0, 0, 0), .36, False, .045, 4, 34)
    loops = whole.slices((0, 0, 0), X)
    for y in (.1, .28, .46, .63):
        loops += whole.slices((0, y, 0), unit((0, 1, .08)))
    loops += whole.slices((0, .5, -.03), Z)+whole.slices((0, .92, .02), Z, .3)+whole.slices((0, .9, .12), unit((0, -.2, 1)))+whole.slices((0, .925, 0), unit((0, 1, .15)))
    for s in (-1, 1):
        for t in (.25, .55, .85):
            at = mix((.05*s, 1.0, -.035), (.123*s, 1.385, -.088), t)
            loops += [c for c in whole.slices(at, unit((.18*s, 1, -.13))) if max(size_of(sub(v, at)) for v in c) < .1]
        # The outline of each ear is one long rod.
        lean = unit((.18*s, 1, -.13))
        loops += [[p for p in c] for c in whole.slices((.082*s, 1.17, -.06), unit(cross(lean, unit((1, 0, 0)))), .3)]
    m_loops = []
    for c in loops:
        # Two slices go through both ears. Keep each rod once.
        if not any(len(c) == len(d) and size_of(sub(c[0], d[0])) < .02 for d in m_loops):
            m_loops.append(c)
    cage(m, m_loops, above=.05)
    for i, (x, z, h) in enumerate(((-.12, .02, .3), (.11, -.12, .26), (.13, .1, .2), (-.03, -.1, .42), (-.1, -.2, .24), (.02, .08, .33))):
        seedling(m, (x, .03, z), h, i+11)
    grass(m, ((-.33, .14), (.34, -.1), (.12, -.36)), .15)
    save(m, "topiary_hare")
    m = Relief()
    foliage(m, half, .032, .042, 13, .07)
    save(m, "topiary_hare_half")
    m = Relief()
    head = lambda p: smooth(.8, .88, p[1])
    keep = lambda p, n: (abs(p[0])-.108)**2+(p[1]-.95)**2+(p[2]-.112)**2 > .0012 and p[0]**2+(p[1]-.885)**2+(p[2]-.24)**2 > .0004
    foliage(m, thick, lambda p: .0435-.012*head(p), .047, 15, .012, keep=keep, groove=hare_groove, fine=lambda p: 1-.33*head(p),
            pale=lambda p: .8*smooth(-.25, -.3, p[2])*(p[1] < .3))
    # Two sloes for eyes, deep in the leaves, and a hazelnut for a nose.
    first = len(m.points)
    for s in (-1, 1):
        ball(m, (.098*s, .95, .104), (.031, .034, .031), "3a2b34", 16)
        ball(m, add((.098*s, .95, .104), mul(unit((.75*s, .42, .7)), .029)), (.0075, .0085, .0075), "fff6e6", 8)
    ball(m, (0, .89, .238), (.025, .019, .018), "8a5a40", 14)
    clean(m, first)
    save(m, "topiary_hare_full")


# The teapot, in its box.
POT = (0, .6)


def teapot_form(part):
    base = .245
    swept(part, [((0, base+y, 0), r) for y, r in finer([(0, .16), (.015, .205), (.05, .225), (.075, .235), (.13, .3), (.24, .355), (.36, .355), (.47, .31), (.55, .245), (.6, .215), (.625, .21), (.66, .185), (.7, .13), (.725, .07), (.75, .052), (.775, .07), (.81, .082), (.845, .07), (.87, .03)], 3)], 30, Z)
    swept(part, curve([((.22, base+.17, 0), .1), ((.33, base+.2, 0), .088), ((.415, base+.29, 0), .066), ((.46, base+.42, 0), .052), ((.505, base+.52, 0), .049), ((.55, base+.575, 0), .056), ((.57, base+.592, 0), .05)], 5), 18, Z)
    swept(part, curve([((-.24, base+.52, 0), .05), ((-.34, base+.535, 0), .047), ((-.445, base+.51, 0), .045), ((-.5, base+.42, 0), .044), ((-.485, base+.3, 0), .044), ((-.415, base+.2, 0), .045), ((-.3, base+.14, 0), .05)], 5), 16, Z)


def teapot_groove(p):
    """A line under the lid, and one around its belly."""
    y = p[1]-.245
    far = sqrt(p[0]**2+p[2]**2)
    return max(smooth(.026, .006, abs(y-.565)), .72*smooth(.022, .006, abs(y-.085))) if far < .33 else 0


def topiary_teapot():
    whole, thick, half = bodies("teapot", teapot_form, .017, 2800, .6, unit((-.12, 1, .1)), teapot_groove)
    m = Relief()

    def mark(m, side):
        # A tea leaf and its bud, in low relief.
        if side % 2 == 0:
            first = len(m.points)
            for a, long in ((pi/2, .034), (pi/2-.8, .042), (pi/2+.8, .042)):
                sprig(m, long*cos(a), .118+long*sin(a), .004, a, long, long*.36, "7a6a58", .01)
            m.cord([m.pos(0, .09, .006), m.pos(.002, .13, .008)], .0045, "7a6a58", 6, m.n)
            plainly(m, first)
    planter(m, .7, .25, 1.7, mark)
    loops = whole.slices((0, 0, 0), Z)+whole.slices((0, 0, 0), X)
    for y, least in ((.37, .5), (.5, .9), (.67, .9), (.76, .5), (.88, .4), (.95, .1), (1.05, .1)):
        loops += [c for c in whole.slices((0, y, 0), Y, least)]
    for p, n in (((.33, .445, 0), (.7, .75, 0)), ((.43, .58, 0), (.35, 1, 0)), ((.5, .755, 0), (.45, 1, 0)), ((.56, .83, 0), (1, .6, 0)), ((-.4, .775, 0), X), ((-.5, .66, 0), Y), ((-.445, .48, 0), (-.7, .8, 0))):
        loops += [c for c in whole.slices(p, unit(n)) if max(size_of(sub(v, p)) for v in c) < .13]
    loops += whole.slices((0, 0, 0), unit((1, 0, 1)), .6)[:1]+whole.slices((0, 0, 0), unit((1, 0, -1)), .6)[:1]
    # The rods sit a little inside the body, and deeper where shears cut a line, so that the leaves close over them.
    tree = KDTree(len(whole.points))
    for i, p in enumerate(whole.points):
        tree.insert(p, i)
    tree.balance()
    loops = [[add(p, mul(tuple(whole.ways[tree.find(p)[1]]), -.009-.024*smooth(.075, .025, abs(p[1]-.81))*(sqrt(p[0]**2+p[2]**2) < .3)-.012*smooth(.9, .94, p[1]))) for p in loop] for loop in loops]
    cage(m, loops, above=.3)
    for i, (x, z, h) in enumerate(((-.17, .1, .27), (.12, -.12, .34), (.17, .11, .24), (-.02, -.0, .4), (-.15, -.13, .26))):
        seedling(m, (x, .235, z), h, i+23)
    save(m, "topiary_teapot")
    m = Relief()
    foliage(m, half, .035, .043, 23, .07)
    save(m, "topiary_teapot_half")
    m = Relief()
    thin = lambda p: smooth(.35, .42, sqrt(p[0]**2+p[2]**2))
    foliage(m, thick, lambda p: .041-.008*thin(p), .045, 25, .02, groove=teapot_groove, fine=lambda p: 1-.22*thin(p))
    save(m, "topiary_teapot_full")


CONE_TOP = 1.62


def cone_ridge(y):
    """How far the spiral has turned at this height, and how wide the cone is there."""
    s = y/CONE_TOP
    return -tau*4.1*s**.88+1.2, .315*(1-s)**.9+.028


def cone_point(y, a):
    turn, r = cone_ridge(y)
    off = ((a-turn)/tau) % 1
    # One side of the cut is steep, so that rain runs off the other.
    cut = smooth(.62, .8, off)*smooth(1.0, .9, off)
    k = 1-.62*cut*smooth(0, .1, y)*smooth(1.6, 1.45, y)
    return (r*k*cos(a), .06+y, r*k*sin(a)), cut


def spiral_form(part):
    rows = []
    for i in range(141):
        y = CONE_TOP*i/140
        rows.append([part.point(cone_point(y, j*tau/48)[0], (1, 1, 1)) for j in range(48)])
    for a, b in zip(rows, rows[1:]):
        part.strip(b, a)
    part.cap(rows[0])
    part.cap(rows[-1][::-1])


def spiral_groove(p):
    y = p[1]-.06
    if not .02 < y < CONE_TOP-.12:
        return 0
    return .7*cone_point(y, atan2(p[2], p[0]))[1]


def topiary_spiral():
    whole, thick, half = bodies("spiral", spiral_form, .016, 3000, .62, Y)
    m = Relief()
    ground(m, (0, 0, 0), .35, False, .05, 7, 32)
    first = len(m.points)
    m.sweep([((.004*sin(5*i), -.02+.185*i, .004*cos(4*i)), .021-.0012*i, .85+.02*i) for i in range(10)], WILLOW_DARK, 10, X)
    grained(m, first, "upright", .3)
    sawn(m, (.004*sin(45), -.02+.185*9, .004*cos(36)), .0105, 1, Y)

    def ridge(y):
        turn, r = cone_ridge(y)
        a = turn+tau*.32
        return r*cos(a), .06+y, r*sin(a)
    path = []
    y = -.03
    while y < 1.5:
        path.append(ridge(max(0, y)) if y > 0 else add(ridge(.001), (0, y, 0)))
        y += .012+.004*y
    ends = [path, eased_path([ridge(1.5), (0, 1.62, 0), (.0, 1.68, 0)])]
    # Four slim uprights hold the turns apart.
    for k in range(4):
        a = k*pi/2+.5
        ends.append([(q*cos(a), h, q*sin(a)) for h, q in ((-.03, .1), (.4, .078), (.8, .055), (1.2, .033), (1.6, .012))])
    cage(m, [[(.012*cos(j*tau/12), 1.58, .012*sin(j*tau/12)) for j in range(12)]], .009, ends=ends)
    y = .12
    while y < 1.4:
        p = ridge(y)
        first = len(m.points)
        m.sweep([((0, p[1]-.02, 0), .0065, .85), (mix((0, p[1]-.02, 0), p, .5), .007, 1), (p, .0065, 1)], "a57c45", 6, Y)
        plainly(m, first)
        y += .115
    for i, (x, z, h) in enumerate(((-.13, .1, .3), (.13, -.1, .34), (.1, .14, .24), (-.1, -.13, .38))):
        seedling(m, (x, .03, z), h, i+31)
    grass(m, ((-.3, .2), (.33, .08), (-.1, -.35)), .15)
    save(m, "topiary_spiral")
    m = Relief()
    foliage(m, half, .037, .044, 33, .07)
    save(m, "topiary_spiral_half")
    m = Relief()
    foliage(m, thick, lambda p: .047-.012*smooth(1.0, 1.5, p[1]), .05, 35, .02, groove=spiral_groove, fine=lambda p: 1-.25*smooth(1.1, 1.6, p[1]))
    save(m, "topiary_spiral_full")


def eased_path(points):
    return bend(points, 4)


# --- Rainwater -----------------------------------------------------------------------------

BIRCH, BIRCH_INSIDE = "d9cdb8", "c69a63"
FLOOR = .62


def channel(m, x0, x1, at, tilt=0.0, seed=0, r=.06, wall=.017, color="8f6b4b", rough=1.0, columns=30, tip=False):
    """Half of a hollowed branch, bark outside and worn smooth within. "at" is the middle of its floor."""
    long = x1-x0
    first = len(m.points)
    outside, inside = [], []
    for i in range(columns+1):
        t = i/columns
        x = x0+long*t
        # Both ends are alike everywhere, so that one length meets the next.
        free = smooth(0, .12, t)*smooth(1, .88, t) if not tip else smooth(0, .12, t)
        k = 1-(.3*smooth(.75, 1, t) if tip else 0)
        y = at[1]+tilt*(x-x0)
        out, into = [], []
        for j in range(15):
            a = pi+pi*(j-1.2)/11.6
            bump = free*rough*(.007*wave(7*x+seed, 2.2*cos(a), 2.2*sin(a))+.0045*sin(3*a+9*x+seed))
            edge = free*.006*wave(11*x, seed, j > 7)
            q = (r+wall)*k+bump
            lift = edge if j in (0, 14) else 0
            furrow = .5+.5*sin(14*a+2.5*free*wave(3*x, a*2, seed))
            out.append(m.point((x, y+r+q*sin(a)+lift, at[2]-q*cos(a)), tone(color, (.8+.22*furrow+.16*free*wave(5*x, 3*a, seed))*(1 if sin(a) > -.7 else .9))))
            q = r*k+.3*bump
            into.append(m.point((x, y+r+q*sin(a)+lift, at[2]-q*cos(a)), tone(BIRCH_INSIDE, .86+.12*sin(a)+.14*free*wave(2*x, 9*a, seed))))
        outside.append(out)
        inside.append(into)
    for i in range(columns):
        for j in range(14):
            a, b, c, d = outside[i][j], outside[i][j+1], outside[i+1][j+1], outside[i+1][j]
            m.faces += [(a, b, c), (a, c, d)]
            a, b, c, d = inside[i][j], inside[i][j+1], inside[i+1][j+1], inside[i+1][j]
            m.faces += [(a, c, b), (a, d, c)]
        for j, flip in ((0, False), (14, True)):
            a, b, c, d = outside[i][j], inside[i][j], inside[i+1][j], outside[i+1][j]
            m.faces += [(a, b, c), (a, c, d)] if flip else [(a, c, b), (a, d, c)]
    for i, flip in ((0, False), (columns, True)):
        for j in range(14):
            a, b, c, d = outside[i][j], outside[i][j+1], inside[i][j+1], inside[i][j]
            ends = [m.point(m.points[k], mul(tone(BIRCH_INSIDE), .95 if k in (c, d) else .7)) for k in (a, b, c, d)]
            a, b, c, d = ends
            m.faces += [(a, b, c), (a, c, d)] if flip else [(a, c, b), (a, d, c)]
    plainly(m, first)


def fork(m, foot, crotch, arms, r, color, seed):
    """A forked twig that was pushed into the ground, with the bark on it and its arms cut off."""
    def bark(p, a, i, tint):
        k = .0025*sin(3*a+1.7*i+seed)+.0015*sin(7*a+i)
        return add(p, (k*cos(a), 0, k*sin(a))), mul(tint, 1+.08*sin(5*a+i+seed))
    first = len(m.points)
    bow_ = .012*sin(seed*2.1)
    path = bend([foot, add(mix(foot, crotch, .4), (bow_, 0, -bow_*.6)), add(mix(foot, crotch, .75), (-bow_*.5, 0, bow_)), crotch], 4)
    m.sweep([(p, r*(1.12-.18*i/(len(path)-1)), .72+.28*min(1, i/4)) for i, p in enumerate(path)], color, 11, X, deform=bark)
    for k, (knee, tip) in enumerate(arms):
        way = bend([add(crotch, mul(sub(path[-2], crotch), .8)), crotch, knee, tip], 4)
        m.sweep([(p, r*(.86-.2*i/(len(way)-1)), .92+.08*i/len(way)) for i, p in enumerate(way)], color, 10, X, deform=bark)
        out = unit(sub(way[-1], way[-2]))
        m.profile(way[-1], [(-.002, r*.66, 1.0), (.0015, r*.58, 1.15), (.0015, .002, 1.2)], "e0b67e", 10, out, ref=X if abs(out[0]) < .8 else Y)
    # A bud or two and a knot.
    p = mix(foot, crotch, .55)
    m.profile(add(p, (0, 0, r*.7)), [(0, r*.62, .8), (r*.3, r*.5, .95), (r*.45, r*.3, 1.1), (r*.42, r*.02, .7)], color, 10, unit((.3*sin(seed), .3, 1)), ref=X)
    plainly(m, first)


def tie(m, at, long, r, turns=3, color=ROPE, axis=Y, cord=.008):
    """Cord wound around a round thing."""
    first = len(m.points)
    axis = unit(axis)
    ref = X if abs(axis[0]) < .8 else Y
    side = unit(cross(axis, ref))
    up = cross(side, axis)
    steps = turns*14
    path = []
    for i in range(steps+1):
        a = i*tau/14
        path.append((add(at, mul(axis, long*(i/steps-.5)), mul(side, r*cos(a)), mul(up, r*sin(a))), cord, .92+.12*(i % 2)))
    m.sweep(path, color, 7, axis)
    plainly(m, first)


def moss_tuft(m, at, r, count, seed, high=.6):
    """A small cushion of real moss: short shoots that lean every way from one mound."""
    first = len(m.faces)
    start = len(m.points)
    m.profile(add(at, (0, -.2*r, 0)), [(0, r*.98, .6), (r*high*.4, r*.9, .8), (r*high*.8, r*.55, .95), (r*high, r*.05, 1)], "66803a", 14,
              deform=lambda p, a, i, c: ((at[0]+(p[0]-at[0])*(1+.14*sin(3*a+seed)), p[1], at[2]+(p[2]-at[2])*(1+.12*sin(2*a+seed))), c), caps=False)
    coat(m, first, count, .02, .0075, ("779643", "8ba04c", "a3b85c"), seed, .1)
    plainly(m, start)


def rain_gutter():
    for part in range(2):
        m = Relief()
        channel(m, -.4, .4, (0, FLOOR, 0), 0, 3+7*part, columns=32)
        # It lies in the forks of two twigs that lean against each other a little.
        for k, (x, lean) in enumerate(((-.21, .035), (.2, -.03)) if part == 0 else ((.03, .02),)):
            foot = (x+lean, -.05, .02*(-1)**k)
            fork(m, foot, (x, .5, 0), [((x-.012, .565, .079), (x-.02, .71, .099)), ((x+.012, .56, -.08), (x+.01, .69+.02*k, -.103))], .023, ("7d5a3f", "8a6747")[(k+part) % 2], 2*k+part*3+1)
            tie(m, (x, .497, 0), .05, .026, 3)
        if part:
            # A split in the bark was mended with birch bark and cord, and moss has settled by it.
            first = len(m.points)
            rows = []
            for i in range(9):
                x = -.235+.011*i*1.6
                rows.append([(x+.003*sin(j*1.7), FLOOR+.06+(.0835+.002*sin(i*2+j))*sin(b), -(.0835+.002*sin(i*2+j))*cos(b)) for j, b in ((j, pi+pi*(j-.1)/11.8) for j in range(13))])
            marks = lambda i, j: mul(paint(BIRCH), .98-.42*(noise.noise(Vector((i*.35, j*1.9, 3))) > .22)+.05*sin(i+j))
            solid(m, rows, (0, -1, 0), .004, marks)
            plainly(m, first)
            for x in (-.225, -.11):
                loop = []
                for j in range(26):
                    a = j*tau/26
                    y = FLOOR+.06+.0885*sin(a) if sin(a) < 0 else FLOOR+.06+.004
                    loop.append(((x+.004*sin(2*a), y, .0885*cos(a)), .0062, .95+.1*(j % 2)))
                first = len(m.points)
                hoop(m, loop, ROPE, 6, X)
                plainly(m, first)
            moss_tuft(m, (.2, FLOOR+.066, .073), .03, 130, 3, .5)
            moss_tuft(m, (.25, FLOOR+.066, .07), .02, 70, 5, .5)
            tuft(m, (.06, -.01, .02), .1, .1, 7, .017, ("5f8a4a", "76a052", "6b9850"))
        else:
            # Ivy goes up one leg.
            for i in range(9):
                y = .03+.052*i
                a = 1.2+.75*i
                root = (.2-.03*(1-y/.5)+.025*cos(a), y, .025*sin(a)-.01)
                ivy(m, root, unit((cos(a), .55, sin(a))), .036-.0016*i, i)
        grass(m, ((-.28+.4*part, .05), (.27-.4*part, -.04)), .13)
        save(m, "rain_gutter_%d" % part)
    m = Relief()
    rows = []
    for i in range(25):
        x = -.4+.8*i/24
        rows.append([m.point((x, FLOOR+.016+.0022*sin(tau*(x*3.75)+j*.9)*(1-abs(j-4)/5), .0405*(j-4)/4), paint(WATER, 1+.09*sin(tau*x*2.5+j))) for j in range(9)])
    for a, b in zip(rows, rows[1:]):
        for j in range(8):
            m.faces += [(a[j], a[j+1], b[j+1]), (a[j], b[j+1], b[j])]
    save(m, "rain_gutter_water")


def ivy(m, root, out, size, seed):
    """One ivy leaf with its five points."""
    out = unit(out)
    down = unit(add((0, -1, 0), mul(out, .35), (.4*sin(seed*2.4), 0, .4*cos(seed*1.7))))
    side = unit(cross(down, out))
    face = cross(side, down)
    shape = [(-.12, 0), (-.3, .42), (.02, .62), (.2, .95), (.45, .5), (.72, .44), (1.15, 0), (.72, -.44), (.45, -.5), (.2, -.95), (.02, -.62), (-.3, -.42)]
    color = ("4f7446", "5e8450", "6d935a")[seed % 3]
    first = len(m.points)
    m.cord([root, add(root, mul(out, size*.4))], size*.05, "7d6a48", 5, X if abs(out[0]) < .8 else Y)
    at = add(root, mul(out, size*.42))
    for flip in (False, True):
        mid = m.point(add(at, mul(down, size*.3), mul(face, size*(.1 if not flip else .09))), paint(color, 1.12 if not flip else .7))
        ids = [m.point(add(at, mul(down, size*x), mul(side, size*y), mul(face, -size*.18*abs(y)-(size*.01 if flip else 0))), paint(color, .92 if not flip else .7)) for x, y in shape]
        for i in range(len(ids)):
            m.faces.append((ids[i-1], ids[i], mid) if flip else (ids[i], ids[i-1], mid))
    plainly(m, first)


# --- Bucket wheel ---

AXLE = (.03, .67)
WHEEL = .37


def tub(m, at, mouth, r, high, color, seed, axis=Z):
    """Half a little barrel with withy hoops, open at its mouth. "at" is the middle of its foot."""
    first = len(m.points)
    n = 24

    def staves(p, a, i, tint):
        k = (a*8/tau) % 1
        seam = smooth(.12, .0, min(k, 1-k))
        q = add(at, mul(mouth, dot(sub(p, at), mouth)))
        return add(q, mul(sub(p, q), 1-.045*seam)), mul(tint, (1-.3*seam)*(.93+.12*(int(a*8/tau+seed) % 3)*.5))
    m.profile(at, [(0, r*.6, .55), (0, r*.8, .7), (.006, r*.86, .85), (high*.5, r*1.0, 1), (high-.004, r*1.02, 1.04), (high, r*.99, 1.15), (high, r*.86, 1.1), (high-.008, r*.84, .8), (high*.4, r*.8, .62), (high*.15, r*.72, .5), (high*.15, r*.02, .5)],
              color, n, axis=mouth, ref=axis, deform=staves, caps=False)
    m.profile(at, [(0, .002, .55), (0, r*.62, .55)], color, n, axis=mul(mouth, 1), ref=axis, caps=False)
    m.faces[-2*n:] = [f[::-1] for f in m.faces[-2*n:]]
    for h in (.24, .76):
        m.profile(add(at, mul(mouth, high*h)), [(-.0075, r*.97, .7), (-.005, r*1.08, .95), (0, r*1.11, 1.05), (.005, r*1.08, .95), (.0075, r*.97, .75)], "b08a52", n, axis=mouth, ref=axis, caps=False)
    plainly(m, first)


def bucket_wheel():
    m = Relief()
    # The basin: a ring of stones with a dark floor.
    first = len(m.points)
    m.profile((AXLE[0], 0, 0), [(-.03, .37, .5), (.05, .36, .7), (.05, .33, .6), (.03, .3, .55), (.03, .003, .55)], "6f665c", 36, caps=False)
    plainly(m, first)
    for i in range(15):
        a = i*tau/15+.08*sin(4*i)
        s = 1+.14*sin(5*i+1)
        rock(m, (AXLE[0]+.375*cos(a), .055+.008*sin(3*i), .325*sin(a)), (.062, .068*s, .083*s), 1400+i, spin(Y, -a), triangles=130, moss=.55 if i % 4 == 0 else .15, square=.45)
    # Two trestles carry the axle.
    for s in (-1, 1):
        z = .175*s
        top = (AXLE[0], AXLE[1]+.05, z)
        for k, x in enumerate((-.3, .3)):
            beam(m, (AXLE[0]+x*1.02, -.03, z+.05*s), (AXLE[0]+x*.055, AXLE[1]+.075, z), .05, .046, (OAK, "a4683f")[k], .2+.3*k+.1*s)
        beam(m, (AXLE[0]-.215, .235, z+.034*s), (AXLE[0]+.215, .235, z+.034*s), .04, .036, HONEY, .4+.2*s, "board", (0, .2*s, 1))
        # The cap over the bearing.
        beam(m, (AXLE[0]-.085, AXLE[1]-.045, z+.004*s), (AXLE[0]+.085, AXLE[1]-.045, z+.004*s), .05, .064, DARK, .7, "board")
        first = len(m.points)
        m.profile((AXLE[0], AXLE[1], z), [(-.03, .03, .8), (-.026, .036, 1), (.026, .036, 1), (.03, .03, .85)], "c58b52", 18, Z)
        plainly(m, first)
    # Behind it stand two taller posts, with the spout between them.
    for s in (-1, 1):
        beam(m, (-.475, -.04, .105*s), (-.475, 1.27, .098*s), .052, .05, OAK, .35+.3*s)
        m.profile((-.475, 1.268, .098*s), [(0, .024, .9), (.006, .032, 1.05), (.02, .03, 1.1), (.036, .016, 1.12), (.041, .002, 1.1)], OAK, 16)
        beam(m, (-.47, .62, .1*s), (-.27, .3, .19*s), .036, .034, DARK, .6, face=X)
    beam(m, (-.475, 1.115, -.16), (-.475, 1.115, .16), .05, .052, HONEY, .15, "lengthwise", Y)
    beam(m, (-.475, .5, -.14), (-.475, .5, .14), .042, .04, HONEY, .55, "lengthwise", Y)
    channel(m, -.56, -.02, (0, 1.142, 0), -.035, 5, .045, .015, "8f6b4b", .8, 26, True)
    first = len(m.points)
    # The spout is closed at its far end with a round of wood.
    m.profile((-.55, 1.188, 0), [(-.006, .044, .8), (-.002, .047, 1), (.006, .047, 1.05), (.008, .04, 1.1), (.008, .002, 1.1)], "c58b52", 20, X, ref=Y)
    plainly(m, first)
    for i, (x, z) in enumerate(((-.36, .3), (.36, -.27), (.44, .13))):
        moss_tuft(m, (x, .06, z), .045, 150, i+2, .5)
    tuft(m, (-.44, 0, .22), .2, .24, 9, .022, ("5f8a4a", "76a052", "6b9850"))
    # Water forget-me-nots like wet feet.
    for i in range(9):
        a = i*GOLDEN
        root = (.43+.03*cos(a), 0, .24+.04*sin(a))
        tip = add(root, (.05*cos(a), .13+.05*sin(3*i), .05*sin(a)))
        first = len(m.points)
        m.sweep([(root, .005, .8), (mix(root, tip, .5), .0045, 1), (tip, .0035, 1.1)], "6f9345", 5, X)
        for k in range(3):
            forget(m, add(tip, (.014*cos(a+k*2.1), .006*k, .014*sin(a+k*2.1))), (.4*cos(a+k*2.1), 1, .4*sin(a+k*2.1)), .013)
        plume(m, root, add(root, (.08*cos(a+1), .05, .08*sin(a+1))), .013, LEAF[i % 3], distant=True)
        plainly(m, first)
    grass(m, ((-.55, -.12), (.12, -.4), (.05, .42)), .15)
    save(m, "bucket_wheel")

    # The wheel turns clockwise as seen from the front. Its middle is the origin.
    m = Relief()
    for s in (-1, 1):
        z = .088*s
        for ring_, wide, thick in ((WHEEL-.035, .042, .02),):
            first = len(m.points)
            n = 64
            rows = []
            for i in range(n):
                a = i*tau/n
                arc = (i % 16)/16
                seam = .72 if i % 16 in (0,) else 1
                cut = []
                for u, v in ((-1, -.7), (-.8, -1), (0, -1.0), (.8, -1), (1, -.7), (1, .7), (.8, 1), (0, 1.0), (-.8, 1), (-1, .7)):
                    q = ring_+wide/2*u
                    cut.append(m.point((q*cos(a), q*sin(a), z+thick/2*v), tone("bf8550", seam*(.95+.06*v*s+.07*sin(9*u+int(i/16)*2.1)+.05*sin(int(i/16)*2.6)))))
                rows.append(cut)
            for i in range(n):
                m.strip(rows[i-1], rows[i])
            plainly(m, first)
        for i in range(8):
            a = (i+.5)*tau/8
            beam(m, (.04*cos(a), .04*sin(a), z), ((WHEEL-.045)*cos(a), (WHEEL-.045)*sin(a), z), .03, .022, (OAK, HONEY)[i % 2], .13*i+.4*s)
            first = len(m.points)
            m.profile(((WHEEL-.037)*cos(a), (WHEEL-.037)*sin(a), z+.0095*s), [(0, .009, .8), (.004, .009, 1), (.007, .006, 1.1), (.0075, .001, 1.1)], "e0b67e", 8, mul(Z, s))
            plainly(m, first)
    first = len(m.points)
    m.profile(O, [(-.118, .042, .7), (-.112, .056, .95), (-.07, .06, 1), (0, .064, 1.02), (.07, .06, 1), (.112, .056, 1), (.118, .042, .85)], OAK, 22, Z)
    grained(m, first, "lengthwise", .3)
    first = len(m.points)
    m.profile(O, [(-.222, .012, .7), (-.217, .019, .95), (.217, .019, 1), (.222, .012, .9)], DARK, 14, Z)
    for s in (-1, 1):
        # A wedge keeps the axle in place.
        ball(m, (0, 0, .213*s), (.007, .034, .007), "e0b67e", 8)
    plainly(m, first)
    for i in range(8):
        a = i*tau/8
        out, on = (cos(a), sin(a), 0), (-sin(a), cos(a), 0)
        # The mouth looks back against the turn, tipped a little outwards.
        mouth = unit(add(on, mul(out, .28)))
        at = add(mul(out, WHEEL-.012), mul(mouth, -.062))
        tub(m, at, mouth, .058, .118, ("a9754a", "b98553", "9c6a44")[i % 3], i)
        first = len(m.points)
        m.profile(add(mul(out, WHEEL-.022), (0, 0, 0)), [(-.107, .007, .8), (-.103, .0115, 1), (.103, .0115, 1), (.107, .007, .9)], DARK, 10, Z)
        plainly(m, first)
    save(m, "bucket_wheel_wheel")

    m = Relief()
    # From the lip of the spout into the bucket at the top, and what drips on from there.
    lip = (-.02, 1.142-.035*.54+.012, 0)
    stream(m, [lip, add(lip, (.035, -.004, 0)), add(lip, (.062, -.03, 0)), add(lip, (.075, -.075, 0))], .017, 1.6)
    stream(m, [(.29, .4, 0), (.297, .25, 0), (.297, .078, 0)], .009, 1)
    pool(m, (AXLE[0], .08, 0), .315, .84, [(.267, 0)])
    save(m, "bucket_wheel_water")


def forget(m, at, facing, r):
    """A forget-me-not: five round petals and a yellow eye."""
    facing = unit(facing)
    side = unit(cross(facing, X if abs(facing[0]) < .8 else Z))
    up = cross(facing, side)
    for k in range(5):
        a = k*tau/5
        ids = []
        for t, w in ((.15, .12), (.6, .42), (1, .24)):
            for s in (-1, 1):
                b = add(mul(side, cos(a)*t-sin(a)*w*s), mul(up, sin(a)*t+cos(a)*w*s))
                ids.append(m.point(add(at, mul(b, r), mul(facing, r*.18*t)), paint("86a8d8", .84+.24*t)))
        for q in (0, 2):
            m.faces += [(ids[q], ids[q+2], ids[q+3]), (ids[q], ids[q+3], ids[q+1])]
            m.faces += [(ids[q], ids[q+3], ids[q+2]), (ids[q], ids[q+1], ids[q+3])]
    m.profile(at, [(0, r*.26, 1.05), (r*.16, r*.18, 1.1), (r*.2, r*.02, 1.1)], "f2c84e", 6, facing, ref=side)


def stream(m, points, r, flat_=1.0):
    """A thread of water that thins as it falls. "flat_" makes it broader along Z."""
    path = bend(points, 5)
    n = len(path)-1
    m.sweep([(p, r*(1-.35*i/n)*(1+.1*sin(1.7*i)), 1+.08*sin(2.3*i)) for i, p in enumerate(path)], FALL, 9, Z, caps=False,
            deform=lambda p, a, i, c: ((p[0], p[1], path[i][2]+(p[2]-path[i][2])*(flat_-(flat_-1)*i/n)), c))


def pool(m, at, r, squash=1.0, rings_at=()):
    """A still surface, with soft rings where something falls in."""
    def lie(t, v):
        a = v*tau
        x, z = r*(1-t)*cos(a), r*(1-t)*sin(a)*squash
        y = 0
        for u, w in rings_at:
            d = sqrt((x-u+at[0]*0)**2+(z-w)**2)
            y += .0035*cos(d*150)*exp(-d*26)
        return at[0]+x, at[1]+y, at[2]+z
    sheet(m, 16 if rings_at else 5, 40, lambda t, v: lie(min(t, .995), v), lambda t, v: tone(WATER, 1.02-.1*(1-t)))
    a, b, c = (m.points[i] for i in m.faces[-1])
    if cross(sub(b, a), sub(c, a))[1] < 0:
        for i in range(len(m.faces)-(16 if rings_at else 5)*80, len(m.faces)):
            m.faces[i] = m.faces[i][::-1]


# --- Drip cups ---

CUPS = [(1.235-.172*i) for i in range(6)]
DRIP_X = .2


def drip_cups():
    m = Relief()
    # A hazel rod, steamed and bent over like a shepherd's crook.
    path = bend([(-.2, -.06, -.02), (-.205, .3, -.012), (-.19, .7, -.005), (-.2, 1.08, 0), (-.175, 1.32, 0), (-.09, 1.455, 0), (.03, 1.485, 0), (.14, 1.44, 0), (.2, 1.355, 0), (.225, 1.31, 0), (.262, 1.305, 0), (.28, 1.335, 0)], 5)
    n = len(path)-1

    def bark(p, a, i, tint):
        ring_ = max(0, sin(i*1.05))**10
        k = .0022*sin(3*a+.8*i)+.003*ring_
        return add(p, (k*cos(a), 0, k*sin(a))), mul(tint, 1-.2*ring_*max(0, .4+sin(2*a+i))+.05*sin(5*a+i))
    first = len(m.points)
    m.sweep([(p, .027-.0145*(i/n)**1.2, .78+.22*min(1, i/8)) for i, p in enumerate(path)], "9a7650", 12, Z, deform=bark)
    m.profile(path[-1], [(-.001, .0125, 1), (.002, .011, 1.15), (.002, .001, 1.2)], "e0b67e", 10, unit(sub(path[-1], path[-2])), ref=Z)
    plainly(m, first)
    # Two leaves were left on.
    for at, tip, w in (((-.187, 1.2, .015), (-.32, 1.29, .07), .042), ((-.17, 1.3, -.01), (-.27, 1.43, -.06), .034)):
        hazel_leaf(m, at, tip, w)
    # A collar of stones holds it up.
    for i in range(8):
        a = i*tau/8+.3
        s = .05+.011*sin(3*i)
        rock(m, (-.2+.075*cos(a), .012+.004*sin(i), -.02+.075*sin(a)), (s*1.05, s*.8, s*.9), 1500+i, spin(Y, -a), triangles=100, moss=.35)
    tie(m, (-.194, .83, -.003), .06, .0265, 4)
    # Cups, one under the other. Each hangs by two links from the one above.
    glaze = (CLAY, "8fa58a", "d99b63", "7e98a6", "c67a52", "d8b36a")
    for i, y in enumerate(CUPS):
        flower_cup(m, (DRIP_X, y, 0), .066-.002*(i % 2), .092, glaze[i], i)
        above = CUPS[i-1]-.052 if i else 1.312
        below = y+.036
        links(m, (DRIP_X, above, 0), (DRIP_X, below, 0), 3 if i else 2, i)
    links(m, (DRIP_X, CUPS[-1]-.052, 0), (DRIP_X, .13, 0), 5, 9, True)
    # The stone dish.
    dish(m, (DRIP_X, 0, 0))
    for i, (x, z) in enumerate(((.02, .14), (.34, .17), (-.0, -.16))):
        s = .035+.008*sin(4*i)
        rock(m, (x, .008, z), (s*1.3, s*.8, s), 1540+i, triangles=80, moss=.3)
    moss_tuft(m, (-.1, .02, .1), .055, 220, 4, .5)
    fern = [(-.29, .0, -.09), (-.27, 0, .06)]
    tuft(m, fern[0], .17, .2, 8, .02, ("5f8a4a", "76a052", "6b9850"))
    # Lady's mantle would be too big here. Three violets do.
    for i in range(3):
        root = (-.3+.045*i, 0, .1+.03*(i % 2))
        violet_plant(m, root, .1+.02*i, i)
    grass(m, ((.42, -.08), (-.12, -.15)), .14)
    save(m, "drip_cups")
    m = Relief()
    for i, y in enumerate(CUPS):
        # Water stands in each cup, and runs on through the hole in its foot.
        pool(m, (DRIP_X, y+.022, 0), .0475)
        end = CUPS[i+1]+.022 if i < 5 else .091
        start = y-.05
        x = DRIP_X+.011
        rows = [((x+.003*sin(3*i+k), start+(end-start)*k/6, .004*sin(2*k+i)), .0062*(1.1 if k == 0 else .85+.2*sin(2.4*k+i)), 1+.08*(k % 2)) for k in range(7)]
        m.sweep(rows, FALL, 7, X, caps=False)
    pool(m, (DRIP_X, .09, 0), .15, .92, [(.011, 0)])
    save(m, "drip_cups_water")


def hazel_leaf(m, root, tip, width, color="7a9a4c", up=(.1, .8, .5)):
    """A round, toothed leaf with a sudden point."""
    first = len(m.points)
    blade(m, root, tip, width, color, unit(up), .1, .25, 6, .16, .7, 14, 8, .15)
    plainly(m, first)


def links(m, a, b, count, seed, small=False):
    """A chain of bent copper wire."""
    first = len(m.points)
    long = size_of(sub(a, b))/count
    for k in range(count):
        at = mix(a, b, (k+.5)/count)
        turn = (k+seed) % 2
        r = long*.5+.0035
        wide = min(.0085, r*.62)
        loop = []
        for j in range(12):
            t = j*tau/12
            u, v = wide*sin(t), r*cos(t)
            loop.append((add(at, (u, v, 0) if turn else (0, v, u)), .0027, 1+.1*sin(t)))
        hoop(m, loop, "a8745a", 5, Z if turn else X)
    plainly(m, first)


def flower_cup(m, at, r, high, color, seed):
    """A clay cup, pinched into six petals while it was wet. Its middle is "at"."""
    first = len(m.points)
    n = 48
    rows = [(-.55, .16, .55, 0), (-.55, .2, .7, 0), (-.5, .27, .88, 0), (-.38, .36, .95, .0), (-.2, .56, .98, .02), (.02, .74, 1.0, .05), (.22, .86, 1.03, .1), (.38, .98, 1.06, .17), (.45, 1.04, 1.13, .2),
            (.455, 1.0, 1.16, .19), (.42, .93, 1.0, .16), (.24, .79, .86, .1), (.0, .66, .76, .04), (-.2, .46, .68, 0), (-.34, .22, .6, 0), (-.36, .12, .4, 0), (-.5, .1, .35, 0)]

    def pinch(p, a, i, tint):
        h, k, s, lobe = rows[i]
        petal = abs(cos(3*a+seed*.7))
        q = 1+lobe*(petal**.7-.62)
        vein = .06*cos(18*a+seed)*(lobe > .04)
        lift = high*lobe*.75*(petal-.5)
        tint = mix(tint, mul(paint("e8d3b0"), s*.95), .55*smooth(.12, .2, lobe)*(.4+.6*petal))
        wob = 1+.02*sin(2*a+seed)
        return (at[0]+(p[0]-at[0])*q*wob, p[1]+lift, at[2]+(p[2]-at[2])*q*wob), mul(tint, 1+vein)
    m.profile(at, [(h*high, k*r, s) for h, k, s, _ in rows], color, n, deform=pinch, caps=False)
    clean(m, first)


def dish(m, at):
    """A flat stone, hollowed out by hand."""
    part = Relief()
    first = len(m.points)
    n = 40
    rows = [(-.03, .19, .55), (.012, .21, .72), (.05, .218, .9), (.082, .214, 1.0), (.1, .204, 1.1), (.106, .19, 1.14), (.106, .172, 1.12), (.1, .162, .95), (.085, .15, .8), (.066, .11, .74), (.06, .06, .72), (.058, .003, .72)]

    def chipped(p, a, i, tint):
        x, z = p[0]-at[0], p[2]-at[2]
        deep = i > 5
        k = 1+(.03 if deep else .12)*wave(1.4*cos(a), 1.4*sin(a), 3)+(.0 if deep else .075)*wave(3.2*cos(a), 3.2*sin(a), i*.45)
        speck = wave(30*x, 30*z, 9*p[1])
        green = smooth(-.05, .3, wave(5*x+2, 5*z, 7))*(i in (2, 3, 4, 5))
        tint = mix(mul(tint, 1+.12*speck+.06*wave(8*x, 8*z)), paint("8f9a45"), .55*green)
        return (at[0]+x*k, p[1]+.012*wave(2*cos(a), 2*sin(a), 8)*(i in (3, 4, 5, 6)), at[2]+z*k*.94), tint
    m.profile(at, finer(rows, 2), "aba294", n, deform=lambda p, a, i, c: chipped(p, a, i//2, c), caps=False)
    clean(m, first)


def violet_plant(m, root, high, seed):
    """A sweet violet: heart-shaped leaves close to the ground and nodding flowers."""
    first = len(m.points)
    for k in range(5):
        a = seed*1.3+k*tau/5
        tip = add(root, (.075*cos(a), .035+.012*(k % 2), .075*sin(a)))
        knee = add(root, (.032*cos(a), .034, .032*sin(a)))
        m.sweep([(root, .0035, .8), (knee, .003, 1)], "7d9a4e", 5, X)
        blade(m, knee, tip, .026, ("54783f", "628a49")[k % 2], Y, .12, .2, 4, .08, .6, 7, 6, .5)
    for k in range(2):
        a = seed*2+k*2.4+1
        top = add(root, (.028*cos(a), high-.014*k, .028*sin(a)))
        m.sweep([(root, .003, .8), (mix(root, top, .6), .0028, 1), (add(top, (0, .008, 0)), .0028, 1), (add(top, (.01*cos(a), .003, .01*sin(a))), .003, 1)], "8aa35a", 5, Z)
        at = add(top, (.012*cos(a), .002, .012*sin(a)))
        out = unit((cos(a), .1, sin(a)))
        side = unit(cross(Y, out))
        for b, long, wide in ((1.05, .02, .0085), (2.09, .02, .0085), (.1, .021, .0085), (pi-.1, .021, .0085), (-pi/2, .023, .012)):
            way = add(mul(side, cos(b)), mul(Y, sin(b)))
            plume(m, at, add(at, mul(way, long), mul(out, .006)), wide, ("7a5fa8", "8a6fb8")[int(b) % 2], normal=out, distant=True)
        ball(m, add(at, mul(out, .004)), (.0035, .0035, .0035), "f0c050", 6)
    plainly(m, first)


# --- Barrel ---

def overflow_barrel():
    m = Relief()
    high, r = .86, .3

    def wide(y):
        t = y/high
        return r*(.865+.15*sin(pi*(.06+.88*t)))
    # Staves, each a little different, with the notch cut in one of them on the right, towards a gutter.
    count = 20
    notch = 3.4
    ways = []
    for i in range(count):
        a0 = i*tau/count
        first = len(m.points)
        k = .94+.13*(.5+.5*sin(i*5.3))
        top = high+.004*sin(i*2.7)
        cut = i == NOTCH
        if cut:
            top -= .075
        rings = []
        ys = [0, .012, .1, .22, .34, .46, .58, .7, top-.03, top-.008, top]
        for q, y in enumerate(ys):
            shade = (.55, .75, .92, .98, 1, 1, 1, 1, 1.0, 1.05, 1.14)[q]
            ring_ = []
            for u, d in ((-1, -.002), (-.82, .005), (0, .008), (.82, .005), (1, -.002), (.96, -.03), (0, -.033), (-.96, -.03)):
                a = a0+u*pi/count*1.004
                q2 = wide(y)+d-(.006 if q in (0, 10) and d > -.01 else 0)
                ring_.append(m.point((q2*sin(a), y+.02, q2*cos(a)), tone(("a8713f", "b27c49", "9c6a3e")[i % 3], k*shade*(1 if d > -.01 else .6))))
            rings.append(ring_)
        for p, q in zip(rings, rings[1:]):
            m.strip(p, q)
        m.cap(rings[-1])
        m.cap(rings[0][::-1])
        grained(m, first, "upright", .37*i)
    first = len(m.points)
    m.profile((0, .02, 0), [(.03, wide(.03)*.95, .5), (.032, .003, .5)], "7a5a3e", 30, caps=False)
    # Dark and wet below the water.
    m.profile((0, .02, 0), [(.55, wide(.55)-.031, .6), (.551, .003, .55)], "54483a", 30, caps=False)
    plainly(m, first)
    # Withy hoops: split rods, wound twice and tucked under themselves.
    for j, y in enumerate((.1, .2, .62, .73)):
        for strand in range(2):
            first = len(m.points)
            q = wide(y)+.0125
            hoop(m, [((q*sin(i*tau/48)*(1+.004*sin(3*i)), y+.02+(.0125 if strand else -.0125)+.005*sin(i*tau/48*2+j+strand*pi*0)+(.004*sin(i*tau/7+strand*pi)), q*cos(i*tau/48)*(1+.004*sin(3*i))), .0125, .95+.07*sin(i*.7+j)) for i in range(48)],
                 ("b08a4c", "9f7a42", "bd975a")[(j+strand) % 3], 7)
            plainly(m, first)
        a = .5+j*1.9
        out = (sin(a), 0, cos(a))
        for w in (-1, 0, 1):
            tie_at = [(add(mul((sin(a+w*.034), 0, cos(a+w*.034)), wide(y)+d), (0, y+.02+h, 0)), .005, 1) for d, h in ((.002, -.029), (.02, -.026), (.028, -.008), (.028, .01), (.02, .026), (.002, .029))]
            first = len(m.points)
            m.sweep(tie_at, "8a6a38", 6, unit(cross(Y, out)), soften=True)
            plainly(m, first)
    # Three stones keep its foot dry.
    for i in range(5):
        a = i*tau/5+.5
        rock(m, (.225*sin(a), .004, .225*cos(a)), (.085, .03, .07), 1600+i, spin(Y, a), triangles=70, moss=.3)
    # The tap: a turned barrel and key.
    y = .27
    q = wide(y-.02)
    first = len(m.points)
    m.profile((0, y, q-.01), [(0, .03, .7), (.012, .034, .95), (.02, .034, 1.05), (.026, .024, .9), (.05, .0215, 1), (.075, .024, 1), (.082, .032, .95), (.09, .034, 1.05), (.122, .034, 1.05), (.13, .031, .95), (.137, .021, .9), (.16, .02, 1), (.166, .0225, 1.08), (.17, .019, 1.1), (.17, .012, .6), (.16, .011, .4), (.16, .001, .4)], "c58b52", 20, Z)
    grained(m, first, "lengthwise", .3)
    first = len(m.points)
    at = (0, y, q+.096)
    m.profile(at, [(-.042, .009, .7), (-.038, .013, .9), (.034, .0165, .95), (.04, .02, .8), (.052, .02, 1.0), (.058, .012, .9), (.07, .01, 1), (.078, .012, 1.05)], "8a5637", 14, Y)
    ball(m, add(at, (0, .09, 0)), (.034, .016, .012), "a56a42", 16)
    m.sweep([((0, y, q+.148), .0165, .9), ((0, y-.004, q+.162), .0165, 1), ((0, y-.022, q+.168), .015, 1), ((0, y-.034, q+.168), .0155, 1.06), ((0, y-.036, q+.168), .009, .5)], "c58b52", 12, X)
    plainly(m, first)
    # The notch, and the leaf that leads the water clear of the barrel.
    a = NOTCH*tau/count
    out, side = (sin(a), 0, cos(a)), (cos(a), 0, -sin(a))
    # Its tip hangs over the open end of a gutter that runs on from here.
    base = add(mul(out, wide(high-.08)-.035), (0, high-.046, 0))
    long = SPILL[0]-size_of((base[0], 0, base[2]))
    fall = base[1]-SPILL[1]
    first = len(m.points)

    def spout(t, v):
        s = 2*v-1
        w = .046*(sin(pi*min(1, .16+.8*t))**.65)*(1+.0*s)
        w = max(w, .002)
        x = long*t
        drop = -fall*(.25*t+.75*t*t*t)
        return add(base, mul(out, x), mul(side, w*s), (0, drop+.55*abs(w*s)**1.0*(1-.25*t)+.0025*sin(9*t+abs(s)*3)*(1-t), 0))

    def green(t, v):
        s = abs(2*v-1)
        rib = max(0, 1-s*7)
        vein = max(0, cos(tau*(6*(t-.2*s))))**6*(1-.5*s)
        return tone("7c9c50", .86+.16*t+.22*rib+.14*vein*(s > .12))
    sheet(m, 24, 12, lambda t, v: spout(t, 1-v), green, False, back=.005)
    # Its midrib lies close against the underside.
    m.sweep([(add(spout(t, .5), (0, -.006, 0)), .006-.004*t, .9+.1*t) for t in (0, .15, .3, .45, .6, .75, .92)], "8aa55a", 7, side)
    clean(m, first)
    # A clay frog sits on the rim and looks after it.
    part = Relief()
    clay_frog(part)
    # Part of the old lid is still there, and makes a good seat.
    a = -.5
    out, side = (sin(a), 0, cos(a)), (cos(a), 0, -sin(a))
    rim_ = wide(high)+.012
    for k, (low, far) in enumerate(((.115, .198), (.201, rim_-.002))):
        m.plane((0, high+.022, 0), side, mul(out, -1))
        edge = lambda q: sqrt(max(rim_**2-q*q, .0004))
        rim_points = []
        steps = 9
        for i in range(1, steps+1):
            q = low+(far-low)*i/steps
            rim_points.append((edge(q), -q))
        outline = [(-edge(low), -low)]+[(edge(low)*(-1+2*i/12), -low+.002*sin(i*1.7+k)) for i in range(1, 12)]+[(edge(low), -low)]+rim_points
        if far < .25:
            outline += [(edge(far)*(1-2*i/12), -far+.002*sin(i*1.3)) for i in range(1, 12)]
        outline += [(-x, y) for x, y in rim_points[::-1]]
        first = len(m.points)
        shaped(m, outline[::-1], 0, .022, ("a8713f", "b27c49")[k], .006)
        grained(m, first, "board", .3+.4*k)
    m.plane()
    put(m, part, add(mul(out, .2), (0, high+.043, 0)), spin(Y, a), size=.9)
    # Moss on the shady side, and bluebells at the foot.
    for i, (b, y, s) in enumerate(((2.6, .02, .055), (2.95, .02, .045), (3.4, .02, .06), (4.1, .02, .04))):
        moss_tuft(m, (.3*sin(b), y, .3*cos(b)), s, 80, i, .55)
    for i in range(3):
        bluebell(m, (-.285-.03*i, 0, .2-.075*i), .27+.05*(i % 2), i)
    grass(m, ((.31, .1), (.2, .3), (-.1, -.36), (.3, -.2)), .16)
    save(m, "overflow_barrel")
    m = Relief()
    pool(m, (0, high-.045, 0), wide(high-.045)-.03, 1, [(.05, -.06)])
    save(m, "overflow_barrel_water")


NOTCH = 5
SPILL = (.5, .8)


def bluebell(m, root, high, seed):
    """An English bluebell: strap leaves, and bells along one side of a stem that nods."""
    first = len(m.points)
    a = seed*1.9+.4
    way = (cos(a), 0, sin(a))
    path = bend([root, add(root, (0, high*.5, 0)), add(root, mul(way, high*.1), (0, high*.88, 0)), add(root, mul(way, high*.3), (0, high, 0)), add(root, mul(way, high*.42), (0, high*.93, 0))], 4)
    n = len(path)-1
    m.sweep([(p, .0062-.0032*i/n, .8+.2*i/n) for i, p in enumerate(path)], "7d9450", 7, unit(cross(Y, way)))
    for k in range(7):
        i = 7+round(k*(n-7)/6)
        p = path[i]
        b = a+.7*(-1)**k
        hang = add(p, (.02*cos(b), -.008, .02*sin(b)))
        m.sweep([(p, .002, .9), (mix(p, hang, .5), .002, 1), (hang, .0026, 1)], "7a6fa8", 5, Y)
        size = .034*(1-.05*k)
        down = unit((.45*cos(b), -1, .45*sin(b)))
        ref = unit(cross(down, Z))

        def lobes(q, t, row, tint, hang=hang, down=down, size=size):
            k_ = (0, 0, 0, .1, .4, .42)[row]
            axis = add(hang, mul(down, dot(sub(q, hang), down)))
            return add(axis, mul(sub(q, axis), 1+k_*(cos(6*t)))), mul(tint, 1-.06*cos(6*t))
        m.profile(hang, [(0, size*.1, .8), (size*.08, size*.24, .9), (size*.45, size*.29, 1), (size*.8, size*.32, 1.06), (size, size*.5, 1.15), (size*.97, size*.4, .8)], ("6f7fc4", "7c8bd0", "6775b8")[k % 3], 12, down, ref=ref, deform=lobes, caps=False)
        m.profile(hang, [(size*.9, size*.34, .55), (size*.5, size*.02, .5)], "6775b8", 8, down, ref=ref, caps=False)
    for k in range(5):
        b = a+2+k*GOLDEN
        plume(m, root, add(root, (high*.55*cos(b), high*(.5-.07*k), high*.55*sin(b))), .0125, ("4f7f45", "5e8f4c", "6b9a54")[k % 3], normal=unit((cos(b), .8, sin(b))), distant=True)
    plainly(m, first)


def clay_frog(m):
    """Squeezed from one lump of terracotta, with a thumb print or two and a bit of old glaze."""
    first = len(m.points)
    skin, belly = "a4583b", "c98a62"

    def form(p, a, row, tint):
        front = smooth(.03, .08, p[2])*smooth(.115, .06, p[1])
        return p, mul(mix(tint, paint(belly), .7*front), 1+.05*wave(40*p[0], 40*p[1], 40*p[2]))
    m.sweep(curve_rows([((0, .02, -.075), .012), ((0, .03, -.066), .045), ((0, .05, -.03), .066), ((0, .075, .005), .066), ((0, .1, .035), .06), ((0, .115, .06), .053), ((0, .115, .08), .036), ((0, .114, .092), .008)]), skin, 26, X, deform=form)
    for s in (-1, 1):
        ball(m, (.036*s, .158, .034), (.0235, .0245, .023), skin, 16)
        ball(m, (.041*s, .161, .049), (.014, .015, .0095), "f0dfba", 14)
        ball(m, (.0435*s, .1615, .0573), (.0072, .009, .0035), "4a3a34", 10)
        # Lids half down: nothing surprises him.
        m.sweep([((.024*s, .1745, .053), .003, .9), ((.041*s, .1745, .0595), .0045, 1), ((.057*s, .166, .05), .003, .9)], "8f4a32", 7, Y)
        m.sweep(curve_rows([((.04*s, .035, -.045), .024), ((.076*s, .05, -.02), .03), ((.09*s, .035, .015), .022), ((.075*s, .012, -.012), .014)]), skin, 12, Y)
        ball(m, (.082*s, .008, .022), (.02, .008, .032), "8f4a32", 12)
        m.sweep(curve_rows([((.046*s, .07, .042), .018), ((.056*s, .04, .066), .0145), ((.05*s, .01, .07), .012)]), skin, 10, X)
        for k in (-1, 0, 1):
            m.sweep([((.05*s, .008, .068), .007, 1), ((.05*s+.013*k, .005, .088), .006, 1), ((.05*s+.017*k, .004, .097), .0072, 1.05)], "8f4a32", 7, Y)
    # A long, level mouth.
    m.sweep([((.0495*sin(b), .1085-.0045*cos(2*b), .056+.0375*cos(b)), .0024, .8) for b in (-1.25+2.5*i/12 for i in range(13))], "5f3022", 6, Y)
    clean(m, first)


def curve_rows(rows, steps=4):
    return [(p, r, .84+.2*min(1, i/4)) for i, (p, r) in enumerate(curve(rows, steps))]


# --- Play for each season --------------------------------------------------------------------

def open_flower(m, at, facing, r, color, eye, notch=.0, turn=0.0, cup_=.25, back=True):
    """Five broad petals around an eye, as primroses and hawthorn have. Both sides are finished."""
    facing = unit(facing)
    side = unit(cross(facing, X if abs(facing[0]) < .8 else Z))
    up = cross(facing, side)
    first = len(m.points)
    for k in range(5):
        a = turn+k*tau/5
        for flip in ((False, True) if back else (False,)):
            rows = []
            for t, w in ((.12, .1), (.5, .42), (.84, .52), (1, .32)):
                row = []
                for s in (-1, 0, 1):
                    reach = t*(1-(notch if s == 0 and t == 1 else 0))
                    h = cup_*(t*t*.6+.35*abs(s)*w)-(.02 if flip else 0)
                    row.append(m.point(add(at, mul(side, r*(reach*cos(a)-s*w*sin(a))), mul(up, r*(reach*sin(a)+s*w*cos(a))), mul(facing, r*h)),
                                       mix(paint(color, .84+.22*t-(.14 if flip else 0)), paint(eye), .5*max(0, 1-t*2.4))))
                rows.append(row)
            for p, q in zip(rows, rows[1:]):
                for j in (0, 1):
                    fs = [(p[j], q[j], q[j+1]), (p[j], q[j+1], p[j+1])]
                    m.faces += [f[::-1] for f in fs] if flip else fs
    m.profile(at, [(r*.02, r*.17, 1), (r*.12, r*.13, 1.1), (r*.15, r*.01, 1.1)], eye, 7, facing, ref=side)
    plainly(m, first)


def hawthorn_leaf(m, root, way, face, size, color):
    """Small and deeply lobed."""
    shape = [(0, .06), (.2, .16), (.34, .46), (.46, .22), (.6, .5), (.74, .26), (.86, .3), (1, 0)]
    way = unit(way)
    side = unit(cross(way, face))
    up = cross(side, way)
    first = len(m.points)
    for flip in (False, True):
        d = -.012*size if flip else 0
        ribs_ = [m.point(add(root, mul(way, size*x), mul(up, d)), paint(color, 1.18 if not flip else .75)) for x in (.02, .3, .55, .8)]
        for s in (-1, 1):
            edge = [m.point(add(root, mul(way, size*x), mul(side, s*size*y), mul(up, d+size*.18*y)), paint(color, .84+.2*x-(.2 if flip else 0))) for x, y in shape]
            links_ = [(0, 0, 1), (0, 1, 2), (1, 2, 3), (1, 3, 4), (2, 4, 5), (2, 5, 6), (3, 6, 7)]
            fs = [(ribs_[k], edge[i], edge[j]) for k, i, j in links_]+[(ribs_[0], edge[2], ribs_[1]), (ribs_[1], edge[4], ribs_[2]), (ribs_[2], edge[6], ribs_[3])]
            m.faces += fs if (s < 0) == flip else [f[::-1] for f in fs]
    plainly(m, first)


TIE_AT = 2.2
LIMEWASH, TEAL = "f0e6cf", "4f8f8c"


def ribbon_pole():
    m = Relief()
    # Carved at the foot: rings, a rope twist and a row of leaves, then a painted shaft to the top.
    rows = finer([(-.06, .062, .6), (.02, .066, .8), (.05, .067, .95), (.075, .058, .8), (.095, .071, 1.05), (.125, .074, 1.08), (.15, .06, .85), (.165, .056, .8), (.2, .063, 1), (.235, .064, 1), (.27, .0655, 1), (.3, .066, 1.02), (.33, .065, 1), (.36, .0637, 1), (.39, .062, 1), (.42, .06, 1), (.455, .053, .82), (.475, .067, 1.06), (.5, .067, 1.06), (.52, .053, .84), (.56, .053, 1)], 3)
    rows += [(.56+.0305*i, .053-.0003*i, 1+.03*sin(.7*i)) for i in range(1, 58, 2)]

    def carved(p, a, i, tint):
        y = p[1]
        k = 1
        if .18 < y < .44:
            twist = sin(4*a-y*42)
            k += .1*twist*smooth(.18, .215, y)*smooth(.44, .4, y)
            tint = mix(tint, mul(mix(paint(TEAL), paint(LIMEWASH), smooth(-.45, .45, twist)), 1+.08*twist), smooth(.185, .205, y)*smooth(.435, .415, y))
        elif y > .56:
            k += .02*sin(2*a+y*2)+.012*sin(5*a+3*y)
            tint = mul(paint(LIMEWASH), 1+.04*sin(9*a+3*sin(y*4)))
        return (p[0]*k, y, p[2]*k), tint
    first = len(m.points)
    m.profile(O, rows, "bf935f", 32, deform=carved, caps=False)
    m.profile((0, rows[-1][0], 0), [(0, .0355, 1), (.03, .036, 1), (.034, .026, 1.02), (.05, .024, .95), (.062, .044, 1.02), (.09, .053, 1.05), (.12, .046, 1.1), (.145, .024, 1.1), (.156, .003, 1.1)], "c0905c", 22, caps=False)
    plainly(m, first)
    top = rows[-1][0]
    # One broad band of teal winds up to the crown.
    first = len(m.points)

    def strip(t, v):
        y = .565+(TIE_AT-.03-.565)*t
        a = 8.2*y+2.9*(v-.5)
        lift = .0028 if .01 < v < .99 else -.003
        q = (.053-.0003*(y-.56)/.0305)*(1+.02*sin(2*a+y*2)+.012*sin(5*a+3*y))+lift
        return q*cos(a), y+.004*wave(9*t, 3*(v > .5))*abs(2*v-1), -q*sin(a)

    def teal(t, v):
        return tone(TEAL, 1+.09*wave(40*t, 3*v)+.08*(abs(v-.5) > .42))
    sheet(m, 64, 10, strip, teal, False)
    a, b, c = (m.points[i] for i in m.faces[-1])
    if dot(cross(sub(b, a), sub(c, a)), (a[0], 0, a[2])) < 0:
        for i in range(len(m.faces)-64*20, len(m.faces)):
            m.faces[i] = m.faces[i][::-1]
    plainly(m, first)
    # Where the ribbons are tied: a turned ring with eight little pegs.
    first = len(m.points)
    m.profile((0, TIE_AT, 0), [(-.026, .035, .7), (-.022, .05, .95), (-.008, .056, 1.05), (.008, .056, 1.08), (.022, .05, 1), (.026, .035, .85)], "b9743f", 24, caps=False)
    for k in range(8):
        a = k*tau/8
        out = (sin(a), 0, cos(a))
        m.profile((0, TIE_AT, 0), [(.05, .007, .8), (.066, .007, 1), (.07, .01, 1.05), (.076, .009, 1.1), (.079, .002, 1.1)], "e0b67e", 8, out, ref=Y)
    plainly(m, first)
    # The crown is a willow hoop that hangs from the knob on three cords, thick with flowers.
    ring_y, ring_r = top-.02, .2
    for strand in range(3):
        first = len(m.points)
        hoop(m, [(((ring_r+.012*cos(j*tau/8+strand*tau/3))*cos(j*tau/48), ring_y+.012*sin(j*tau/8+strand*tau/3), (ring_r+.012*cos(j*tau/8+strand*tau/3))*sin(j*tau/48)), .0105, 1) for j in range(48)], (WILLOW, WILLOW_DARK, "a57c45")[strand], 6)
        plainly(m, first)
    for k in range(3):
        a = k*tau/3+.5
        first = len(m.points)
        m.sweep([(p, .005, .95+.08*(i % 2)) for i, p in enumerate(bend([(.028*cos(a), top+.045, .028*sin(a)), (.11*cos(a), top+.03, .11*sin(a)), (ring_r*cos(a), ring_y+.004, ring_r*sin(a))], 4))], ROPE, 6, Y)
        plainly(m, first)
    rng = random.Random(5)
    # Leaves first, all around and to every side.
    for i in range(76):
        a = i*tau/76+rng.uniform(-.05, .05)
        b = i*GOLDEN
        round_ = (cos(a), 0, sin(a))
        out = unit(add(mul(round_, cos(b)), mul(Y, sin(b))))
        root = add(mul(round_, ring_r), (0, ring_y, 0), mul(out, .014))
        way = unit(add(mul(out, .8), mul((-sin(a), 0, cos(a)), rng.uniform(.4, 1.0)), (0, rng.uniform(-.1, .3), 0)))
        hawthorn_leaf(m, root, way, out, .062+.016*rng.random(), ("5d8a45", "6f9a4e", "4f7a40")[i % 3])
    for i in range(15):
        a = i*tau/15+.08*sin(3*i)
        round_ = (cos(a), 0, sin(a))
        kind = i % 3
        lift = .5+.4*sin(i*2.1)
        out = unit(add(round_, (0, lift, 0)))
        base = add(mul(round_, ring_r), (0, ring_y, 0))
        side = unit(cross(Y, out))
        over = cross(out, side)
        if kind == 0:
            # Hawthorn flowers grow in flat clusters.
            for k in range(6):
                q = .038*sqrt((k+.3)/6)
                b = k*GOLDEN+i
                off = add(mul(side, q*cos(b)), mul(over, q*sin(b)))
                at = add(base, mul(out, .05-.25*q), off)
                open_flower(m, at, add(out, mul(off, 14)), .0235, "f6efe2", "d9a27c", .0, k, .35, False)
        elif kind == 1:
            for k in range(3):
                b = k*2.1+i
                off = add(mul(side, .023*cos(b)), mul(over, .023*sin(b)))
                open_flower(m, add(base, mul(out, .046), off), add(out, mul(off, 12)), .04, "f1e3a0", "e0a93c", .13, k, .2, False)
        else:
            for k in range(3):
                bell(m, add(base, mul(out, .03), mul(side, .03*(k-1)), (0, .012, 0)), add(mul(out, .05), mul(side, .02*(k-1)), (0, .012, 0)), .036, ("6f7fc4", "7c8bd0", "6775b8")[k])
    # Stones wedge the foot, with primroses between them.
    for i in range(9):
        a = i*tau/9+.1*sin(5*i)
        s = 1+.18*sin(3*i+1)
        rock(m, (.135*cos(a), .022+.008*sin(2*i), .135*sin(a)), (.06*s, .055, .052*s), 1700+i, spin(Y, -a), triangles=70, moss=.45 if i % 3 == 0 else .15, square=.2)
    for i, a in enumerate((.7, 2.5, 4.4)):
        primrose(m, (.225*cos(a), 0, .225*sin(a)), i)
    grass(m, ((.05, .24), (-.24, -.02), (.12, -.22)), .14)
    save(m, "ribbon_pole")
    # One ribbon, hanging from its peg at the origin. A little slack makes it sag and turn over.
    m = Relief()
    rows = []
    count = 46
    for i in range(count+1):
        t = i/count
        z = .066+(.95-.066)*(t**1.35)
        y = -1.7*t-.15*4*t*(1-t)*(1-.4*t)
        if t > .86:
            y += .05*smooth(.86, 1, t)**2
        turn = .75*sin(6.4*t+.3)*smooth(0, .15, t)+.2*sin(13*t)
        x = .05*sin(6.5*t)*t
        wide = .037*smooth(-.35, .1, t)
        row = []
        for j in range(7):
            u = j/3-1
            row.append((x+wide*u*cos(turn), y+wide*u*sin(turn)*.5-(.03*(abs(u)-.5) if i == count else 0), z+wide*u*sin(turn)*.85+.003*cos(pi*u)*sin(9*t)))
        rows.append(row)
    solid(m, rows, (0, .5, 1), .0028, lambda i, j: tone("f3ede1", .93+.07*(j in (1, 2, 3, 4, 5))+.035*sin(i*.9)), lambda i, j: tone("ebe4d6", .9+.05*(j in (1, 2, 3, 4, 5))))
    # The knot that holds it to its peg.
    ball(m, (0, -.003, .068), (.0135, .011, .01), "efe8da", 12)
    for s in (-1, 1):
        m.sweep([((0, 0, .072), .004, .9), ((.022*s, .012, .076), .0085, 1), ((.036*s, .002, .078), .006, 1), ((.022*s, -.008, .077), .0045, .95), ((0, -.002, .074), .003, .9)], "f3ede1", 8, Z)
    clean(m)
    save(m, "ribbon_pole_ribbon")


def bell(m, root, way, size, color):
    """One bluebell flower, with six tips that curl back."""
    down = unit(add(mul(unit(way), .8), (0, -.75, 0)))
    ref = unit(cross(down, X if abs(down[0]) < .8 else Z))
    first = len(m.points)

    def lobes(q, t, row, tint):
        axis = add(root, mul(down, dot(sub(q, root), down)))
        k = (0, 0, 0, .1, .4, .42)[row]
        return add(axis, mul(sub(q, axis), 1+k*cos(6*t))), mul(tint, 1-.06*cos(6*t))
    m.profile(root, [(0, size*.1, .8), (size*.08, size*.24, .9), (size*.45, size*.29, 1), (size*.8, size*.32, 1.06), (size, size*.5, 1.15), (size*.97, size*.4, .8)], color, 12, down, ref=ref, deform=lobes, caps=False)
    m.profile(root, [(size*.9, size*.34, .55), (size*.5, size*.02, .5)], color, 8, down, ref=ref, caps=False)
    plainly(m, first)


def primrose(m, root, seed):
    """A rosette of crinkled leaves with pale flowers just above it."""
    first = len(m.points)
    for k in range(6):
        a = seed+k*tau/6
        blade(m, add(root, (.012*cos(a), -.004, .012*sin(a))), add(root, (.1*cos(a), .03+.02*(k % 2), .1*sin(a))), .026, ("6f9a4c", "7fa856", "648f46")[k % 3], Y, .2, .2, 7, .1, .5, 7, 4, 0)
    for k in range(5):
        a = seed*2+k*GOLDEN
        q = .022+.026*(k % 3)/2
        top = add(root, (q*cos(a), .075+.012*sin(3*k), q*sin(a)))
        m.sweep([(add(root, (0, .005, 0)), .003, .8), (top, .003, 1)], "a3b574", 5, X)
        plainly(m, first)
        open_flower(m, top, (.5*cos(a), 1, .5*sin(a)), .029, "f1e3a0", "e0a93c", .15, k, .15)
    plainly(m, first)


# --- Sprinkler ---

HUB = (0, 1.03, .11)
UP55 = (0, sin(55*pi/180), cos(55*pi/180))
COPPER, PATINA = "c27d58", "7fa393"


def beaten(color, seed, k=.09):
    """Copper that was hammered by hand, and has gone green in the low places."""
    def shade(t, v):
        n = wave(9*t+seed, 7*v, seed*.3)
        c = tone(color, .92+.12*t+k*n)
        return mix(c, tone(PATINA), .75*smooth(.08, .4, wave(3*t+seed*2, 2.6*v, 5))*smooth(.6, .1, t))
    return shade


def metal_leaf(m, root, tip, width, color, up, seed, curl=.12, fold=.3, heart=.0, point=1.0, rows=12, columns=8, thick=.006, veins=0, glaze=False):
    along = sub(tip, root)
    length = size_of(along)
    along = unit(along)
    across = unit(cross(along, up))
    out = cross(across, along)
    # A glaze stays bright enough for the shader not to take it for oak.
    shade = (lambda t, v: tone(color, 1.12+.1*t+.05*wave(9*t+seed, 7*v, seed*.3))) if glaze else beaten(color, seed)

    def place(t, v):
        s = 2*v-1
        w = width*(sin(pi*min(1, t**(.6+.1*point)*.97+.03))**(.6+.28*point)+heart*max(0, 1-t*4.5))*s
        h = curl*length*(sin(pi*t*.9)-.6*t*t)+fold*abs(w)+.0035*wave(26*t+seed, 17*v)
        if veins:
            h -= .004*max(0, cos(tau*(veins*(t-.24*abs(s)))))**6*(abs(s) > .1)*(abs(s) < .9)
        return add(root, mul(along, length*t), mul(across, w), mul(out, h))

    def tint(t, v):
        s = abs(2*v-1)
        c = shade(t, v)
        rim = 1.12 if s > .85 else 1
        rib = max(0, 1-s*7)
        return mul(c, rim+.12*rib)
    sheet(m, rows, columns, place, tint, False, back=thick)


def sprinkler_flower():
    m = Relief()
    first = len(m.points)
    # The stem is one copper pipe that comes out of the ground in a lazy curve.
    end = add(HUB, mul(UP55, -.075))
    path = bend([(.06, -.05, -.2), (.055, .06, -.2), (.03, .3, -.17), (-.03, .56, -.1), (-.045, .78, -.03), (-.02, .92, .015), end], 5)
    n = len(path)-1

    def hammered(p, a, i, tint):
        c = path[i][0:3]
        g = smooth(.05, .4, wave(1.5*cos(a)+i*.35, 1.5*sin(a), 2))*smooth(.75*n, .3*n, i)
        return add(c, mul(sub(p, c), 1+.05*wave(2*cos(a)+i*.9, 2*sin(a), i*.4))), mix(tint, tone(PATINA), .7*g)
    m.sweep([(p, .026-.005*i/n, .9+.1*min(1, i/6)) for i, p in enumerate(path)], COPPER, 14, Z, deform=hammered)
    # Soldered collars.
    for i, k in ((9, 1.28), (20, 1.3), (n-1, 1.5)):
        way = unit(sub(path[min(i+1, n)], path[i-1]))
        q = .026-.005*i/n
        m.profile(path[i], [(-.014, q*.95, .7), (-.011, q*k, .95), (-.003, q*k*1.03, 1.08), (.004, q*k*.97, .96), (.011, q*k, 1.05), (.014, q*.95, .85)], "b98a4e", 16, way, ref=X, caps=False)
    # The bearing that the head turns in.
    m.profile(add(HUB, mul(UP55, -.078)), [(-.01, .02, .7), (0, .035, .9), (.012, .041, 1), (.03, .041, 1.05), (.036, .034, .9), (.05, .03, .9), (.052, .02, .7)], "a56f45", 20, UP55, ref=X)
    clean(m, first)
    # Two beaten leaves grow from it.
    for k, (i, tip, w, up) in enumerate(((12, (.33, .5, -.05), .095, (-.35, .9, .3)), (17, (-.36, .66, .06), .085, (.35, .9, .3)))):
        root = path[i]
        first = len(m.points)
        out = unit(sub(tip, root))
        knee = add(root, mul(out, .09), (0, .035, 0))
        m.sweep([(root, .012, .85), (mix(root, knee, .5), .0095, 1), (knee, .008, 1.05)], COPPER, 9, Z)
        metal_leaf(m, add(knee, mul(out, -.012)), tip, w, "7f9f58", up, 3+k*4, .22, .22, .35, .9, 14, 10, .006, 5, True)
        clean(m, first)
    # Bamboo brings the water, on two forked twigs, and is bound to the pipe with waxed cord.
    first = len(m.points)
    cane(m, (-.56, .15, -.29), (.03, .085, -.2), .034, "c9ae62", 4, .2, 16, (True, False))
    cane(m, (.0, .087, -.205), (.075, .08, -.193), .041, "b9a058", 1, .4, 16, (True, True))
    for x in (.012, .036, .06):
        collar(m, (x, .0855, -.2), .0445, .015, ROPE, unit((.99, -.1, .1)), 14)
    fork(m, (-.4, -.05, -.262), (-.4, .072, -.264), [((-.4, .1, -.305), (-.4, .165, -.317)), ((-.4, .1, -.222), (-.4, .17, -.21))], .015, "7d5a3f", 3)
    # Stones around the foot, and a damp patch of moss.
    for i in range(8):
        a = i*tau/8+.4
        if 2.6 < a < 3.6:
            continue
        s = .052+.012*sin(4*i)
        rock(m, (.06+.105*cos(a), .012, -.2+.1*sin(a)), (s*1.15, s*.8, s), 1800+i, spin(Y, -a), triangles=100, moss=.35)
    moss_tuft(m, (.19, .0, -.1), .055, 160, 2, .5)
    moss_tuft(m, (-.05, .0, -.09), .045, 130, 4, .5)
    # Red clover likes the splashing.
    for i, (x, z) in enumerate(((.2, -.26), (.24, -.18), (-.12, -.12))):
        clover_plant(m, (x, 0, z), .15+.03*(i % 2), i)
    grass(m, ((-.25, -.2), (.12, -.36), (.1, .02)), .15)
    save(m, "sprinkler_flower")

    # The head, around its hub at the origin.
    m = Relief()
    side = X
    over = cross(UP55, side)
    ring_way = lambda a: add(mul(side, cos(a)), mul(over, sin(a)))
    count = 14
    for row, (reach, w, lift, colors, tilt) in enumerate(((.3, .058, -.004, ("e8b23c", "f2c45a", "ecba49"), .05), (.235, .05, .012, ("e39a35", "e8a43c"), .13))):
        for i in range(count):
            a = (i+.5*row)*tau/count+.05*sin(3*i)
            way = ring_way(a)
            root = add(mul(way, .085), mul(UP55, lift))
            tip = add(mul(way, reach*(1+.04*sin(5*i+row))), mul(UP55, lift+tilt+.018*sin(4*i)))
            metal_leaf(m, root, tip, w, colors[i % len(colors)], UP55, i+row*20, .05, .32, 0, .35, 11, 6, .005, 0, True)
    # A turned disc of terracotta carries them, with a dome and rings of holes for the water.
    clean(m)
    first = len(m.points)
    m.profile(O, [(-.034, .02, .6), (-.03, .07, .75), (-.018, .098, .9), (-.004, .108, .95), (.004, .108, 1), (.016, .112, 1.04), (.03, .108, 1.05), (.036, .1, .92), (.038, .092, .8)], "c65e4e", 40, UP55, ref=X)
    plainly(m, first)
    first = len(m.points)

    def dimpled(p, a, i, tint):
        return add(p, mul(UP55, .0015*wave(40*p[0], 40*p[1], 40*p[2]))), tint
    m.profile(O, [(.034, .094, .8), (.044, .09, 1), (.056, .078, 1.05), (.067, .058, 1.08), (.074, .035, 1.1), (.077, .014, 1.12), (.077, .001, 1.12)], "ba584a", 36, UP55, ref=X, deform=dimpled, caps=False)
    spouts = {min(range(15, 40), key=lambda i: abs(((i*GOLDEN-k*tau/8+pi) % tau)-pi)+.02*abs(i-26)) for k in range(8)}
    for i in range(46):
        q = .084*sqrt((i+.6)/46)
        a = i*GOLDEN
        h = .077-.036*(q/.087)**2.3
        n_ = unit(add(UP55, mul(ring_way(a), 5.5*q)))
        at = add(mul(ring_way(a), q), mul(UP55, h))
        spray_ = i in spouts
        if spray_:
            # Spouts that throw the water a little sideways, which turns the head.
            lean = unit(add(n_, mul(ring_way(a+pi/2), .8)))
            m.profile(at, [(-.004, .0075, .8), (.01, .0065, 1), (.018, .008, 1.12), (.0185, .0055, 1.0), (.012, .004, .4), (.012, .001, .35)], "f2c45a", 10, lean, ref=X, caps=False)
        else:
            m.profile(at, [(-.002, .0062, .8), (.002, .0058, 1.05), (.0045, .0035, 1.15), (.005, .0005, 1.15)], "86382f", 7, n_, ref=X, caps=False)
    m.profile(O, [(-.05, .012, .7), (-.03, .02, .8)], "8a5a38", 12, UP55, ref=X)
    clean(m, first)
    save(m, "sprinkler_flower_head")


def clover_plant(m, root, high, seed):
    """Red clover: leaves in threes, each with its pale mark, and one round head."""
    first = len(m.points)
    for k in range(4):
        a = seed+k*1.7
        top = add(root, (.055*cos(a), high*(.45+.1*(k % 2)), .055*sin(a)))
        m.sweep([(root, .0035, .8), (mix(root, top, .55), .003, 1), (top, .0028, 1)], "7d9a4e", 5, X)
        for j in range(3):
            b = a+j*tau/3
            blade(m, top, add(top, (.036*cos(b), .006, .036*sin(b))), .0155, ("6b9450", "78a259")[k % 2], Y, .1, .25, 0, 0, .3, 6, 6, 0)
    top = add(root, (.012*cos(seed), high, .012*sin(seed)))
    m.sweep([(root, .004, .8), (top, .0034, 1)], "7d9a4e", 6, X)
    ball(m, add(top, (0, .012, 0)), (.014, .015, .014), "a85a78", 12)
    for i in range(34):
        t = (i+.5)/34
        b = i*GOLDEN
        e = 1.45-2.0*t
        way = (cos(b)*cos(e), sin(e), sin(b)*cos(e))
        p = add(top, (0, .012, 0), mul(way, .009))
        plume(m, p, add(p, mul(unit(add(way, (0, .5, 0))), .019)), .0042, ("c0708f", "cf8aa4", "b56284")[i % 3], normal=way, thickness=.6, distant=True)
    plainly(m, first)


# --- Leaves ---

AMBER, RUSSET, OLIVE = ("e0943a", "e89e3e"), ("b83d31", "a9382f", "c4473a"), ("7d8440", "8d9249")
MAPLE = ("c2622c", "a9442b", "cc8430", "953729")
OAKEN = ("9a5f2f", "ad7236", "87502a", "a3672f")
BEECH = ("b97530", "c98a38", "a0602b")
BIRCHEN = ("d9a53a", "e0b248", "c99634")


def _maple_outline():
    """Half of a maple leaf: a big lobe ahead, one at the side and a small one at its foot, all pointed."""
    half = [(0, 0), (-.07, .13), (-.1, .36), (.03, .33), (.14, .5), (.2, .42), (.34, .56), (.56, .66), (.5, .44), (.4, .2), (.6, .24), (.7, .36), (.76, .2), (.86, .13), (1.0, 0)]
    return half


def autumn_leaf(m, at, way, face, size, kind, color, curl=.12, back=False, stem=True, twist=0.0, bright=1.0):
    """A fallen leaf. "at" is its middle, "way" points to its tip and "face" is its upper side.
    "bright" lifts amber out of the range that the shader turns into oak."""
    face = unit(face)
    way = unit(sub(way, mul(face, dot(way, face))))
    side = cross(way, face)
    base = mul(paint(color), bright)
    first = len(m.points)

    def spot(x, y, d=0.0):
        """x runs along the leaf from its foot, and y to a side."""
        u = x-.45
        h = curl*(1.1*u*u-.25*abs(y)**1.5*2)+twist*u*y+.03*sin(7*x+3*y+at[0]*40)
        if kind == "beech":
            h += .012*cos(tau*7*(x-.35*abs(y)))
        return add(at, mul(way, size*u), mul(side, size*y), mul(face, size*h+d))

    def shade(x, y, rib, under):
        mottled = .12*wave(at[0]*9+x*2, at[2]*9+y*2, at[1]*9)
        c = mul(base, (.9 if not under else .8)+.12*x+mottled)
        return mix(c, mul(add(base, (.1, .1, .05)), 1.08), .45 if rib else 0)
    for under in ((False, True) if back else (False,)):
        d = -.0022 if under else 0
        put_ = lambda x, y, rib=False: m.point(spot(x, y, d), shade(x, y, rib, under))
        faces = []
        if kind == "maple":
            half = _maple_outline()
            hub = put_(.1, 0, True)
            mid = put_(.5, 0, True)
            for s in (-1, 1):
                edge = [put_(x, s*y, (x, y) in ((.56, .66), (1.0, 0), (-.1, .36))) for x, y in half]
                fs = [(hub, edge[i], edge[i+1]) for i in range(9)]+[(mid, edge[i], edge[i+1]) for i in range(9, len(edge)-1)]+[(hub, edge[9], mid)]
                faces += fs if s < 0 else [f[::-1] for f in fs]
        else:
            if kind == "oak":
                table = [(0, .02), (.1, .07), (.17, .16), (.24, .17), (.3, .1), (.38, .22), (.46, .24), (.51, .14), (.59, .28), (.68, .29), (.73, .17), (.8, .24), (.88, .22), (.96, .11), (1, 0)]
            elif kind == "beech":
                table = [(0, .015), (.1, .17), (.25, .28), (.42, .32), (.58, .29), (.74, .21), (.88, .1), (1, 0)]
            else:
                table = [(0, .02), (.07, .24), (.18, .36), (.26, .33), (.36, .34), (.46, .25), (.58, .24), (.7, .14), (.84, .08), (1, 0)]
            rows = [(put_(x, -y), put_(x, 0, True), put_(x, y)) for x, y in table]
            for p, q in zip(rows, rows[1:]):
                for j in (0, 1):
                    faces += [(p[j], q[j], q[j+1]), (p[j], q[j+1], p[j+1])]
            faces = [f[::-1] for f in faces]
        m.faces += [f[::-1] for f in faces] if under else faces
        for f in faces[:1]:
            a, b, c = (m.points[i] for i in f)
            if dot(cross(sub(b, a), sub(c, a)), face) < 0:
                k = len(m.faces)-len(faces)
                m.faces[k:] = [g[::-1] for g in m.faces[k:]]
    if stem:
        foot = spot(0 if kind != "maple" else .02, 0, -.001)
        m.sweep([(foot, size*.016, 1), (add(foot, mul(way, -size*.17), mul(face, size*.03)), size*.012, 1), (add(foot, mul(way, -size*.34), mul(face, size*.09)), size*.016, .85)], mul_shade(color, .82), 5, side)
    return first


def mul_shade(color, k):
    return "".join("%02x" % min(255, round(255*c*k)) for c in paint(color))


KINDS = (("maple", MAPLE, .25), ("beech", BEECH, .19), ("oak", OAKEN, .26), ("maple", MAPLE, .21), ("birch", BIRCHEN, .14), ("beech", BEECH, .17))


def heap(x, z):
    """How high the leaves lie at a place."""
    far = sqrt((x/.72)**2+(z/.63)**2)
    a = atan2(z, x)
    far /= 1+.07*sin(3*a+1)+.05*sin(5*a)
    k = max(0, 1-far**1.75)
    return .5*k**1.05+.028*wave(4*x, 4*z, 2)*min(1, k*4)


def leaf_pile():
    m = Relief()
    first = len(m.points)

    def under(t, v):
        a = v*tau
        x, z = .67*t*cos(a), .59*t*sin(a)
        return x, max(-.02, heap(x, z)-.035), z
    sheet(m, 16, 40, under, lambda t, v: tone(("8a4f2a", "9c5f2d", "7d4427")[int(23*t+17*v) % 3], .8+.2*wave(9*t, 17*v)))
    rng, painter = random.Random(12), random.Random(4)
    # From the rim up to the crown, so that the ones above lie over the ones below.
    count = 330
    for i in range(count):
        t = 1-(i+.5)/count
        q = 1.07*sqrt(t)
        a = i*GOLDEN
        x, z = .69*q*cos(a), .61*q*sin(a)
        e = .02
        y = heap(x, z)
        slope = unit((-(heap(x+e, z)-heap(x-e, z))/(2*e), 1, -(heap(x, z+e)-heap(x, z-e))/(2*e)))
        rim = q > .92
        wild = .12 if rim else .3
        face = unit(add(slope, (rng.uniform(-wild, wild), rng.uniform(-.05, .1), rng.uniform(-wild, wild))))
        b = rng.uniform(0, tau)
        kind, colors, size = KINDS[rng.choices(range(6), (3, 2.4, 2.4, 1.6, 1.9, 1.4))[0]]
        size *= rng.uniform(.86, 1.14)
        upright = rng.random() < .09 and not rim
        if upright:
            face = unit(add(face, mul(unit((cos(b+1), 0, sin(b+1))), 1.1)))
        dark, bright = rng.uniform(.74, 1.08), 1.0
        pick = painter.random()
        if pick < .27:
            colors, dark, bright = AMBER, 1, painter.uniform(1.12, 1.22)
        elif pick < .43:
            colors, dark = RUSSET, painter.uniform(.92, 1.15)
        elif pick < .5:
            colors, dark = OLIVE, painter.uniform(.85, 1.08)
        autumn_leaf(m, (x, max(.012, y+(.006 if rim else rng.uniform(.0, .032))+(.03 if upright else 0)), z), (cos(b), 0, sin(b)), face, size, kind, mul_shade(colors[int(rng.random()*len(colors))], dark),
                    rng.uniform(-.3, .55), upright or i % 6 == 0, (upright or i % 6 == 0) and rng.random() < .8, rng.uniform(-.5, .5), bright)
    plainly(m, first)
    # The rake leans on the heap.
    head, grip = (.57, .07, .5), (-.22, .95, -.19)
    way = unit(sub(grip, head))
    first = len(m.points)
    long = size_of(sub(grip, head))
    m.sweep([(add(head, mul(way, long*t), (0, .006*sin(5*t), 0)), .0165*(1+.06*sin(9*t)), .9+.12*t) for t in (k/14 for k in range(15))], HONEY, 12, X)
    grained(m, first, "board", .3)
    first = len(m.points)
    m.profile(grip, [(-.004, .0165, .9), (.0, .019, 1), (.018, .02, 1.05), (.028, .013, 1.1), (.031, .002, 1.1)], "b9743f", 12, way, ref=X)
    # Springy hazel tines, held apart by a crossbar.
    across = unit(cross(way, Y))
    under_ = unit(cross(across, way))
    if under_[1] > 0:
        under_ = mul(under_, -1)
    for k in range(9):
        u = (k-4)/4
        start = add(head, mul(way, .13), mul(across, .012*u))
        knee = add(head, mul(way, .0-.012*u*u), mul(across, .125*u))
        ahead = add(head, mul(way, -.075-.015*(1-u*u)), mul(across, .2*u))
        tip = add(ahead, mul(way, -.012), mul(across, .008*u), mul(under_, .042))
        m.sweep([(p, r_, 1) for p, r_ in zip(bend([start, knee, ahead, tip], 4), [.0072]*9+[.0066, .006, .0052, .004])], ("c49c58", "b98f4c")[k % 2], 7, under_)
    m.sweep([(add(head, mul(way, -.004-.03*u*u), mul(across, .15*u), mul(under_, -.006)), .009, .95+.05*sin(7*u)) for u in (k/5-1 for k in range(11))], "a5703f", 9, under_)
    plainly(m, first)
    tie(m, add(head, mul(way, .12)), .05, .0205, 5, axis=way, cord=.0055)
    save(m, "leaf_pile")
    for i, (kind, color) in enumerate((("maple", "c4473a"), ("oak", "e0943a"))):
        m = Relief()
        autumn_leaf(m, O, Z, Y, .135 if kind == "maple" else .145, kind, color, .42, True, True, .25, 1.2 if i else 1.05)
        plainly(m, 0)
        save(m, "loose_leaf_%d" % i)


# --- Snow ---

STONE_TOP = .072


def snowballs():
    """Rows of a cone that narrows: where each ball is and how big it is, and the gaps left for the light."""
    balls, gaps = [], []
    for row, (y, far, r, count, left_out) in enumerate(((.072, .232, .079, 9, (8,)), (.194, .193, .074, 8, (0, 3, 5)), (.301, .147, .068, 6, (1, 5)), (.401, .098, .062, 4, ()), (.492, .052, .056, 3, ()), (.572, 0, .058, 1, ()))):
        for i in range(count):
            a = (i+.5*(row % 2))*tau/count+.4*row+.09*sin(5*i+row)
            at = (far*cos(a), STONE_TOP+y+.004*sin(3*i+row), far*sin(a))
            if i in left_out:
                gaps.append(at)
            else:
                balls.append((at, r*(1+.08*sin(7*i+3*row))))
    return balls, gaps


def snow_lantern():
    m = Relief()
    # Flat stones in a ring, with one in the middle for the candle.
    count = 9
    for i in range(count):
        a = i*tau/count+.07*sin(4*i)
        s = 1+.1*sin(5*i+2)
        rock(m, (.236*cos(a), .034+.003*sin(3*i), .236*sin(a)), (.107*s, .04, .088*s), 1900+i, spin(Y, -a), triangles=170, moss=.3 if i % 4 == 1 else .06, square=.35, rough=.05)
    rock(m, (0, .026, 0), (.155, .036, .15), 1930, triangles=170, moss=0, square=.2, rough=.04)
    first = len(m.points)
    # A clay saucer and a stub of beeswax.
    m.profile((0, .058, 0), finer([(0, .05, .6), (.004, .062, .85), (.012, .078, 1), (.021, .084, 1.1), (.024, .08, 1.12), (.018, .072, .9), (.01, .056, .8), (.009, .003, .8)], 2), CLAY, 30, caps=False)
    clean(m, first)
    first = len(m.points)
    r, high = .043, .14

    def melted(p, a, i, tint):
        k = 1+.03*sin(3*a+1)+.018*sin(7*a)
        drop = .012*sin(a+.7)+.006*sin(3*a) if i > 12 else 0
        return (p[0]*k, p[1]+drop, p[2]*k), mul(tint, 1+.04*sin(5*a+i))
    m.profile((0, .064, 0), finer([(0, r*1.14, 1.0), (.01, r*1.05, 1.08), (.05, r, 1.12), (.1, r*.99, 1.16), (high-.006, r*.98, 1.22), (high, r*.9, 1.26), (high-.006, r*.72, 1.2), (high-.014, r*.4, 1.14), (high-.016, r*.03, 1.1)], 3), "f0c26c", 26, deform=melted, caps=False)
    for k in range(4):
        a = .6+k*1.55
        long = .035+.02*(k % 3)
        q = lambda d: (d*cos(a), 0, d*sin(a))
        m.sweep([(add(q(r*.86), (0, .064+high-.001, 0)), .009, 1.2), (add(q(r*1.0), (0, .064+high-.006, 0)), .0095, 1.2), (add(q(r*1.02), (0, .064+high-long*.6, 0)), .0065, 1.15), (add(q(r*1.03), (0, .064+high-long, 0)), .0095, 1.16), (add(q(r*1.0), (0, .064+high-long-.011, 0)), .002, 1.1)], "f3c876", 9, X, soften=True)
    m.sweep([((0, .064+high-.02, 0), .004, 1), ((.001, .064+high+.008, 0), .0036, .8), ((.005, .064+high+.02, .001), .0026, .55)], "4a3a34", 6, X)
    clean(m, first)
    # Holly, for the turn of the year.
    for k, (x, z, a) in enumerate(((.245, .235, .7), (.265, .21, -.35), (.225, .255, 1.75))):
        root = (.24, .073, .232)
        tip = add(root, (.1*cos(a), .012+.012*k, .1*sin(a)))
        holly_leaf(m, root, tip, .03, ("3f6a42", "4a784a", "375f3c")[k])
    first = len(m.points)
    for k in range(4):
        b = k*GOLDEN
        ball(m, (.24+.014*cos(b), .083+.006*(k == 3), .232+.014*sin(b)), (.0105, .0105, .0105), ("b93a30", "c4463a")[k % 2], 12)
    clean(m, first)
    save(m, "snow_lantern")

    balls, gaps = snowballs()
    m = Relief()
    white, pure, blue, amber = paint("dcdfe4"), paint("f2f4f6"), paint("aebfe0"), mul(paint("ffb04c"), 1.14)
    for i, (at, r) in enumerate(balls):
        others = [(q, s) for q, s in balls if q != at and size_of(sub(q, at)) < r+s+.06]
        n, rows, last = 24, 14, None
        for u in range(rows+1):
            b = .05+(pi-.1)*u/rows
            row = []
            for v in range(n):
                a = v*tau/n
                way = (sin(b)*cos(a), cos(b), sin(b)*sin(a))
                q = (way[0]*1.5+i*3.7, way[1]*1.5+i, way[2]*1.5)
                k = 1+.24*wave(*q)+.09*wave(*mul(q, 2.3))+.03*wave(*mul(q, 5))
                p = add(at, mul(way, 1.03*r*k))
                close = 0
                for c, s in others:
                    gap = size_of(sub(p, c))-s
                    close = max(close, smooth(.05, -.004, gap))
                    # Pressed flat where two of them meet.
                    if gap < 0:
                        p = add(p, mul(unit(sub(p, c)), -gap*.55))
                under = smooth(.25, -1, way[1])
                c = mix(mix(white, pure, smooth(-.3, .5, way[1])), blue, min(.7, .55*close**1.4+.22*under))
                # The candle warms the sides that face a gap, and everything within.
                warm = .9*smooth(.0, .75, -(way[0]*at[0]+way[2]*at[2])/max(.05, size_of((at[0], 0, at[2])))) if at[0] or at[2] else 0
                for g in gaps:
                    to = sub(g, at)
                    if size_of(to) < .21:
                        warm = max(warm, smooth(.35, .85, dot(way, unit(to))))
                row.append(m.point(p, mul(mix(c, amber, warm), 1.04+.04*wave(*mul(q, 4)))))
            if last:
                m.strip(last, row)
            else:
                m.cap(row[::-1])
            last = row
        m.cap(last)
    clean(m)
    save(m, "snow_lantern_snow")
    # What glows: the light that fills the cone, and the flame.
    m = Relief()
    m.profile((0, STONE_TOP, 0), [(-.02, .205, 1), (.07, .2, 1), (.19, .158, 1), (.3, .113, 1), (.4, .068, 1), (.49, .025, 1), (.53, .004, 1)], "ffd88a", 32, caps=False)
    flame(m)
    save(m, "snow_lantern_pane")
    m = Relief()
    flame(m)
    save(m, "snow_lantern_flame_pane")


FLAME = (.004, .216, 0)


def flame(m):
    m.sweep([(add(FLAME, (x, y, 0)), r, 1) for x, y, r in ((0, -.004, .003), (0, .004, .0105), (.0005, .015, .0145), (.001, .028, .0125), (.003, .042, .0075), (.006, .055, .0032), (.008, .063, .0005))], "ffe3a0", 12, X)


def holly_leaf(m, root, tip, width, color):
    """Stiff and wavy, with a spine on every wave."""
    along = sub(tip, root)
    long = size_of(along)
    along = unit(along)
    side = unit(cross(along, Y))
    up = cross(side, along)
    first = len(m.points)
    table = [(0, .1), (.1, .4), (.2, 1.05), (.3, .55), (.43, 1.15), (.55, .55), (.67, .95), (.78, .4), (.86, .5), (1, 0)]
    for under in (False, True):
        rows = []
        for i, (x, w) in enumerate(table):
            h = .1*long*sin(pi*x)-(.0025 if under else 0)
            spine = .3 if w > .9 else -.1
            rows.append([m.point(add(root, mul(along, long*x), mul(side, width*w*s), mul(up, h+width*(spine*abs(s)))), paint(color, (1.35 if s == 0 else .95+.12*(w > .9))*(.7 if under else 1))) for s in (-1, 0, 1)])
        for p, q in zip(rows, rows[1:]):
            for j in (0, 1):
                fs = [(p[j], q[j+1], q[j]), (p[j], p[j+1], q[j+1])]
                m.faces += [f[::-1] for f in fs] if under else fs
    a, b, c = (m.points[i] for i in m.faces[-(len(table)-1)*8])
    if dot(cross(sub(b, a), sub(c, a)), up) < 0:
        k = len(m.faces)-(len(table)-1)*8
        m.faces[k:] = [f[::-1] for f in m.faces[k:]]
    clean(m, first)


if __name__ == "__main__":
    run([rain_gutter, bucket_wheel, drip_cups, overflow_barrel, topiary_snail, topiary_hare, topiary_teapot, topiary_spiral,
         ribbon_pole, sprinkler_flower, leaf_pile, snow_lantern])
