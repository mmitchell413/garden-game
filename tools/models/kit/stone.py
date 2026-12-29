"""Stones and hollow trunks, sculpted with Blender's remesher. Needs Blender or the bpy package."""
from math import cos, pi, sin, sqrt, tau

import bpy  # Before anything of mathutils, outside Blender.
import bmesh
from mathutils import Vector, noise
from mathutils.bvhtree import BVHTree

from .core import GOLDEN, O, add, mix, mul, paint, smooth, tone
from .marks import clean
from .palette import RIVER
from .place import put, wander
from .relief import Relief
from .shapes import skin


def fuse(balls, voxel, triangles, relief, seed, detail=3.0):
    """Join overlapping balls into one skin, roughen it, and thin it out.

    Balls are (centre, radius, stretch) in Godot's Y-up frame.
    """
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1)
    ball = [v.co.copy() for v in bm.verts]
    sides = [[v.index for v in f.verts] for f in bm.faces]
    bm.free()
    corners, joined = [], []
    for (x, y, z), radius, (sx, sy, sz) in balls:
        joined += [[i + len(corners) for i in side] for side in sides]
        corners += [(v.x * radius * sx + x, v.y * radius * sz - z, v.z * radius * sy + y) for v in ball]
    mesh = bpy.data.meshes.new("sculpt")
    mesh.from_pydata(corners, [], joined)
    shape = bpy.data.objects.new("sculpt", mesh)
    scene = bpy.data.scenes.new("sculpt")
    scene.collection.objects.link(shape)
    remesh = shape.modifiers.new("skin", "REMESH")
    remesh.mode = "VOXEL"
    remesh.voxel_size = voxel
    ease = shape.modifiers.new("ease", "SMOOTH")
    ease.factor, ease.iterations = .5, 3

    def baked():
        layer = scene.view_layers[0]
        layer.update()
        graph = layer.depsgraph
        graph.update()
        return bpy.data.meshes.new_from_object(shape.evaluated_get(graph), depsgraph=graph)

    skin = baked()
    shape.modifiers.clear()
    offset = Vector((seed * 7.3, seed * 3.1, seed * 5.7))
    normals = [v.normal.copy() for v in skin.vertices]
    for v, n in zip(skin.vertices, normals):
        broad = noise.fractal(v.co * detail + offset, 1.0, 2.0, 3)
        v.co += n * (relief * broad)
    shape.data = skin
    thin = shape.modifiers.new("thin", "DECIMATE")
    thin.ratio = min(1, triangles / sum(len(p.vertices) - 2 for p in skin.polygons))
    final = baked()
    final.calc_loop_triangles()
    points = [Vector((v.co.x, v.co.z, -v.co.y)) for v in final.vertices]
    faces = [tuple(t.vertices) for t in final.loop_triangles]
    ways = [Vector((v.normal.x, v.normal.z, -v.normal.y)) for v in final.vertices]
    bpy.data.scenes.remove(scene)
    bpy.data.objects.remove(shape)
    for old in (mesh, skin, final):
        bpy.data.meshes.remove(old)
    return points, faces, ways


def creases(points, faces, ways, reach):
    """How open each point is to the sky and its surroundings, from 0 to 1."""
    tree = BVHTree.FromPolygons(points, faces)
    opened = []
    for p, n in zip(points, ways):
        side = n.orthogonal().normalized()
        over = n.cross(side)
        hits = 0
        for i in range(24):
            up = 1 - .93 * (i + .5) / 24
            flat = sqrt(1 - up * up)
            ray = n * up + side * (flat * cos(i * GOLDEN)) + over * (flat * sin(i * GOLDEN))
            hits += tree.ray_cast(p + n * .004, ray, reach)[0] is None
        opened.append(hits / 24)
    return opened


def stone(m, at, size, seed, triangles=900, tones=RIVER, moss=.5, square=0, rough=.085):
    """One worn stone, "size" being its half-widths, set into a larger model.

    "square" from 0 to 1 is how far it was dressed into a block."""
    balls = [(O, .8, (1, 1, 1))]
    for i in range(5):
        a = i*GOLDEN+seed
        balls.append(((.3*cos(a), .2*sin(a*1.7), .3*sin(a)), .58, (1, .95, 1)))
    points, faces, ways = fuse(balls, .09, triangles, rough, seed, 1.5)
    if square:
        points = [p*(p.length/max(map(abs, p)))**square for p in points]
    widest = [max(abs(p[k]) for p in points) for k in range(3)]
    opened = creases(points, faces, ways, .5)
    first = len(m.points)
    for i, p in enumerate(points):
        q = tuple(p[k]/widest[k] for k in range(3))
        broad = .5+.5*noise.noise((q[0]*1.6+seed, q[1]*1.6, q[2]*1.6))
        tone = mix(paint(tones[0]), paint(tones[1]), broad)
        tone = mix(tone, paint(tones[2]), .4*smooth(.2, -.8, q[1]))
        # Layers of a paler and a rosier stone, and small chips that show fresh rock.
        layer = q[1]*5.2+1.6*noise.noise((q[0]*1.3, seed*2.1, q[2]*1.3))+.8*q[0]
        band = .5+.5*sin(layer*2.2+seed)
        tone = mix(tone, mix(paint(tones[2]), paint(tones[1]), .3), .42*smooth(.62, .9, band))
        tone = mul(tone, 1-.16*smooth(.12, 0, abs(band-.5)))
        chip = noise.noise((q[0]*4.1+seed, q[1]*4.1, q[2]*4.1+seed))
        tone = mul(tone, 1+.17*smooth(.28, .5, chip)-.13*smooth(.3, .52, -chip))
        green = moss*smooth(.6, .85, ways[i].y*.7+.4*noise.noise((q[0]*2, seed, q[2]*2)))
        tone = mix(tone, paint("8f9a45"), green)
        m.point(add(at, tuple(q[k]*size[k] for k in range(3))), mul(tone, (.68+.32*opened[i])*(.93+.09*q[1])))
    m.faces.extend(tuple(first+k for k in face) for face in faces)


def lump(m, at, size, seed, tones=("c97a56", "d68d64", "8f4730"), dents=7, n=44, square=0):
    """Soft clay that was squeezed in a hand: thumb dents with raised, smoother rims."""
    marks = []
    for i in range(dents):
        y = .92-1.5*(i+.5)/dents
        a = i*GOLDEN+seed
        s = (1-y*y)**.5
        marks.append(((s*cos(a), y, s*sin(a)), .4+.12*sin(3*i+seed)))
    rows = round(n*.6)
    last = None
    for i in range(rows+1):
        b = .04+(pi-.08)*i/rows
        ring = []
        for j in range(n):
            a = j*tau/n
            way = (sin(b)*cos(a), cos(b), sin(b)*sin(a))
            k = 1+.09*noise.noise((way[0]*1.3+seed, way[1]*1.3, way[2]*1.3))
            if square:
                k *= sum(abs(v)**6 for v in way)**(-square/6)
            shade = 1.0
            for spot, wide in marks:
                off = (2-2*sum(u*v for u, v in zip(way, spot)))**.5/wide
                k -= .13*smooth(1, .15, off)-.035*smooth(.35, 0, abs(off-1.08))
                shade += -.24*smooth(1, .3, off)+.16*smooth(.3, 0, abs(off-1.06))
            # Faint streaks where fingers slid over it.
            streak = sin(17*way[1]+5*noise.noise((way[0]*2, way[1]*2+seed, way[2]*2))+3*way[0])
            tone = mix(paint(tones[0]), paint(tones[1]), .3+.3*noise.noise(mul(way, 2.1))+.12*streak)
            tone = mix(tone, paint(tones[2]), .5*smooth(-.2, -.95, way[1]))
            ring.append(m.point(add(at, tuple(s*w*k for s, w in zip(size, way))), mul(tone, shade)))
        if last:
            m.strip(last, ring)
        else:
            m.cap(ring[::-1])
        last = ring
    m.cap(last)


def rock(m, at, size, seed, *turns, triangles=150, **kw):
    """A stone that is turned before it is laid."""
    part = Relief()
    if "tones" in kw:
        kw["tones"] = (*kw["tones"], kw["tones"][0])
    stone(part, O, size, seed, triangles, **kw)
    put(m, part, at, *turns)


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


def hollow_trunk(m, high, seed, inner=None, floor=0, turns=12, roots=7, grown=.5):
    """What is left of a fir: bark that flares into roots, with moss on it. "high" gives the height of the
    broken edge at an angle, +Z being pi/2. With "inner" it is a hollow of that radius down to "floor"."""
    n = 132

    def bark(a, k):
        # Deep furrows that run up the trunk and wander a little.
        b = a+.10*sin(k*4+seed)
        return .5-1.6*abs(noise.noise(Vector((cos(b)*6, sin(b)*6, seed+k*.8))))+.35*noise.noise(Vector((cos(b)*15, sin(b)*15, seed+k*3)))

    def row(k, r, shade, inside=False):
        out = []
        for i in range(n):
            a = i*tau/n
            top = high(a)
            y = (floor+(top-floor)*k) if inside else -.06+(top+.06)*k
            q = r
            if not inside:
                low = max(0, 1-y/.24)
                q *= 1+.24*low*low*(.5+.5*cos(roots*a+seed))**2+.09*low+.055*bark(a, k)
            else:
                q *= 1+.05*noise.noise(Vector((cos(a)*3, sin(a)*3, y*5+seed)))
            tone = paint("6b4b38", shade*(1+.42*bark(a, k)))
            if inside:
                tone = paint("b58350", shade*(1+.35*noise.noise(Vector((cos(a)*9, sin(a)*9, y*2)))))
            green = 0 if inside else smooth(.05, .5, noise.noise(Vector((cos(a)*1.8+seed, sin(a)*1.8, y*3)))+grown*.7)*smooth(.02, .16, y)
            tone = tuple(c*(1-.7*green)+d*.7*green for c, d in zip(tone, paint("6f8a3c", shade)))
            out.append(m.point((q*cos(a), y, q*sin(a)), tone))
        return out
    rows = [row(k/turns, .47-.05*k/turns, .6+.45*smooth(0, .5, k/turns)) for k in range(turns)]+[row(1, .41, 1.12)]
    if inner:
        rows += [row(1, inner+.03, 1.15, True), row(.9, inner, .98, True), row(.5, inner-.005, .72, True), row(0, inner-.02, .5, True)]
    for a, b in zip(rows, rows[1:]):
        m.strip(b, a)
    return rows[-1]
