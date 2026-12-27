"""Sculpt the soft, irregular models in Blender: stones, crumbled soil and full flower heads.

These need remeshing and baked creases, which garden_kit.py can't do alone. Run it with
    blender --background --python tools/models/sculpted.py
or paste exec(compile(open(PATH).read(), PATH, "exec"), {"__file__": PATH, "__name__": "__main__"}) into Blender's
console. The work happens in a scene of its own, which is removed afterwards.
"""
import sys
from math import cos, pi, sin, sqrt, tau
from pathlib import Path
from random import Random

import bmesh
import bpy
from mathutils import Quaternion, Vector, noise
from mathutils.bvhtree import BVHTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
from garden_kit import Model, O, mul, paint  # noqa: E402

GOLDEN = 2.39996


def mix(a, b, t):
    return tuple(x + (y - x) * t for x, y in zip(a, b))


def smooth(a, b, x):
    t = min(1, max(0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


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


def save(name, points, faces, color_at, opened):
    model = Model()
    for i, p in enumerate(points):
        model.point(tuple(p), color_at(p, opened[i], i))
    model.faces = faces
    model.save(name)


RIVER = ("a59a8b", "c7baa4", "9d97a0")


def rock(name, radius, height, seed, triangles, tones=RIVER, square=1.0, moss_share=.62):
    """A river stone: one worn mass, with a few shoulders and planes. Low "square" makes a block."""
    rng = Random(seed)
    balls = [(O, .84, (1, .92, 1))]
    for i in range(6):
        a = i * GOLDEN + rng.uniform(-.3, .3)
        balls.append(((.3 * cos(a), rng.uniform(-.18, .22), .3 * sin(a)), rng.uniform(.52, .66), (1, .92, 1)))
    points, faces, ways = fuse(balls, .06, triangles, .10, seed, 1.5)
    # Press a few broad facets into the side, as river stones have.
    for i in range(5):
        a, tilt = i * 1.33 + seed, rng.uniform(.05, .75)
        axis = Vector((cos(a) * cos(tilt), sin(tilt), sin(a) * cos(tilt)))
        reach = max(p.dot(axis) for p in points) * rng.uniform(.86, .93)
        for p in points:
            extra = p.dot(axis) - reach
            if extra > 0:
                p -= axis * extra * .74
    for lane, size in ((0, radius), (1, height), (2, radius)):
        widest = max(abs(p[lane]) for p in points)
        for p in points:
            q = p[lane] / widest
            p[lane] = size * (abs(q) ** square) * (1 if q > 0 else -1)
    opened = creases(points, faces, ways, .5)

    def color(p, light, i):
        q = Vector((p.x, p.y, p.z)) / radius
        broad = .5 + .5 * noise.noise(q * 1.9 + Vector((seed, 0, 0)))
        fine = noise.noise(q * 9)
        tone = mix(paint(tones[0]), paint(tones[1]), broad)
        tone = mix(tone, paint(tones[2]), .3 * smooth(.1, -.7, q.y))
        # Moss settles on a shoulder that faces the sky, never all of it.
        n = ways[i]
        moss = smooth(.55, .8, noise.noise(q * 1.5 + Vector((0, 4, seed))) + .5 * n.y + .15 * fine)
        tone = mix(tone, paint("8f9a45", 1 + .2 * fine), moss_share * moss)
        return mul(tone, (.7 + .3 * light) * (.9 + .14 * smooth(-.8, .7, p.y / height) + .07 * fine))
    save(name, points, faces, color, opened)


def earth(name, seed, lumps, triangles, voxel):
    """A handful of crumbs held together, wider than it is tall."""
    rng = Random(seed)
    balls = [((0, -.12, 0), .5, (1.1, .8, 1))] if lumps > 4 else []
    for i in range(lumps):
        a, r = i * GOLDEN, .74 * sqrt((i + .4) / lumps)
        size = rng.uniform(.2, .36) if lumps > 12 else rng.uniform(.34, .52)
        y = .42 * (1 - r * r / .6) + rng.uniform(-.1, .1)
        balls.append(((r * cos(a), y, r * sin(a)), size, (rng.uniform(.85, 1.2), .86, rng.uniform(.85, 1.2))))
    points, faces, ways = fuse(balls, voxel, triangles, .085, seed, 4.6)
    opened = creases(points, faces, ways, .55)

    def color(p, light, i):
        speck = noise.noise(p * 6.3)
        shade = (.4 + .6 * light) * (.72 + .28 * smooth(-.45, .5, p.y)) * (1 + .1 * speck)
        return paint("fff0dc", shade)
    save("soil/" + name, points, faces, color, opened)


def petal(model, at, along, face, length, width, cup, curl, tone, rows=3, notch=0.0):
    """A small cupped petal. Along and face are unit vectors."""
    side = along.cross(face).normalized()
    last = None
    for j in range(rows + 1):
        t = j / rows
        spread = width * (.34 + 1.1 * t - .62 * t ** 3) * .5
        turn = curl * t
        way = along * cos(turn) + face * sin(turn)
        middle = at + way * (length * t)
        ring = []
        for u in (-1, 0, 1):
            rim = u * u
            frill = notch * length * t ** 3 * (rim * .5 - (0 if u else 1))
            p = middle + side * (u * spread) + face * (cup * rim * spread * (1 - .35 * t)) + way * frill
            light = .66 + .36 * t - (.06 if u == 0 else 0)
            ring.append(model.point(tuple(p), mul(tone, light)))
        if last:
            for k in range(2):
                a, b, c, d = last[k], last[k + 1], ring[k], ring[k + 1]
                model.faces.extend([(a, b, c), (c, b, d)])
        last = ring


def pompom():
    """A French marigold: frilled petals packed into a dome, folding over its own rim."""
    model, normals, rng = Model(), {}, Random(12)
    model.profile(O, [(-.3, .2, .5), (-.16, .56, .56), (.18, .6, .6), (.44, .36, .62), (.55, .05, .62)],
                  "ffffff", 12)
    count = 74
    for i in range(count):
        # From the drooping skirt up to the tight middle.
        t = (i + .5) / count
        tilt = -.34 + 1.86 * t ** .86
        a = i * GOLDEN
        out = Vector((cos(a) * cos(tilt), sin(tilt), sin(a) * cos(tilt)))
        up = Vector((-cos(a) * sin(tilt), cos(tilt), -sin(a) * sin(tilt)))
        # Petals stand away from the dome and bend outwards at the tip.
        lean = .62 - .3 * t
        along = (out * cos(lean) + up * sin(lean)).normalized()
        face = (up * cos(lean) - out * sin(lean)).normalized()
        base = Vector((out.x * .46, out.y * .4 + .04, out.z * .46))
        first = len(model.points)
        size = (.56 - .24 * t) * rng.uniform(.9, 1.1)
        petal(model, base, along, face, size, size * 1.02, .22, -.42 + .25 * t,
              (1, .97 - .05 * (1 - t), .94), notch=-.1)
        for index in range(first, len(model.points)):
            # Light the head as one soft ball, with each petal still turned a little.
            p = Vector(model.points[index]) - Vector((0, -.05, 0))
            normals[index] = tuple((p.normalized() * .72 + face * .28).normalized())
    model.save("crops/pompom", normal_overrides=normals)


def florets(name, count, rows, wide):
    """A hydrangea head: four-petalled florets that cover a ball without hiding every gap."""
    model, normals, rng = Model(), {}, Random(5)
    model.profile(O, [(-.62, .1, .44), (-.42, .5, .48), (0, .7, .52), (.42, .54, .55), (.68, .1, .55)],
                  "ffffff", 12)
    for i in range(count):
        up = 1 - 1.74 * (i + .5) / count
        a = i * GOLDEN
        out = Vector((cos(a) * sqrt(1 - up * up), up, sin(a) * sqrt(1 - up * up)))
        axis = (out + Vector([rng.uniform(-.16, .16) for _ in range(3)])).normalized()
        side = axis.orthogonal().normalized()
        side.rotate(Quaternion(axis, rng.random() * tau))
        shade = rng.uniform(.9, 1.06)
        at = out * rng.uniform(.75, .82)
        for k in range(4):
            along = side.copy()
            along.rotate(Quaternion(axis, k * pi / 2))
            first = len(model.points)
            petal(model, at, (along * .96 + axis * .28).normalized(), (axis * .96 - along * .28).normalized(),
                  .27 * wide, .29 * wide, .14, -.35, tuple(min(1, shade * c) for c in (1, .99, 1)), rows=rows)
            for index in range(first, len(model.points)):
                normals[index] = tuple((out * .7 + axis * .3).normalized())
        model.profile(tuple(at + axis * .035), [(0, .036, 1), (.03, .02, 1)], "fff3c4", 5, axis=tuple(axis),
                      ref=tuple(side))
    model.save("crops/" + name, normal_overrides=normals)


def rosette():
    """A peony or garden rose: broad petals cupped around one another, closed at the heart."""
    model, normals, rng = Model(), {}, Random(21)
    count = 26
    for i in range(count):
        t = i / (count - 1)
        tilt = .12 + 1.2 * t ** .8 + rng.uniform(-.07, .07)
        a = i * GOLDEN
        flat = Vector((cos(a), 0, sin(a)))
        along = flat * cos(tilt) + Vector((0, sin(tilt), 0))
        face = Vector((0, cos(tilt), 0)) - flat * sin(tilt)
        length = (1.02 - .3 * t) * rng.uniform(.94, 1.06)
        first = len(model.points)
        petal(model, flat * (.13 - .05 * t) + Vector((0, -.42 + .16 * t, 0)), along, face, length,
              length * (1.0 - .2 * t), .3, 1.0 + .5 * t, (1, .95 + .05 * (1 - t), .95 + .05 * (1 - t)),
              rows=4, notch=-.06)
        for index in range(first, len(model.points)):
            p = Vector(model.points[index]) - Vector((0, -.45, 0))
            normals[index] = tuple((p.normalized() * .6 + face * .4).normalized())
    model.save("crops/rosette", normal_overrides=normals)


def lily_pad():
    """A flat, round pad resting on the water, with a narrow notch and a low rolled rim."""
    model = Model()
    segments = 60
    last = None
    for i in range(segments + 1):
        t = i / segments
        a = .13 + (tau - .26) * t
        # Round off the two corners beside the notch.
        corner = min(1, min(t, 1 - t) * 22)
        ring = []
        for r, h, shade in ((.012, .013, .78), (.13, .011, .92), (.29, .012, 1), (.44, .014, 1.02),
                            (.505, .021, 1.07), (.53, .033, 1.14), (.539, .026, .98), (.53, .002, .7)):
            edge = r * (1 + .012 * sin(5 * a) + .008 * sin(9 * a + 1)) * (1 - .1 * (1 - corner) ** 2 * r / .54)
            rib = .5 + .5 * cos(13 * a)
            lift = h + .004 * sin(3 * a + .6) * (r / .54) ** 2 + .0035 * rib * sin(pi * min(1, r / .5))
            tone = mix(paint("628a45"), paint("83a44f"), smooth(.05, .5, r))
            tone = mix(tone, paint("a9c070"), .42 * smooth(.86, 1, rib) * (1 - smooth(.3, .5, r)))
            ring.append(model.point((edge * cos(a), lift, -edge * sin(a)), mul(tone, shade)))
        if last:
            for j in range(1, len(ring)):
                model.faces.extend([(last[j - 1], last[j], ring[j]), (ring[j], ring[j - 1], last[j - 1])])
        last = ring
    model.save("scenery/pad")


if __name__ == "__main__":
    rock("scenery/bank", .5, .43, 3, 420)
    rock("scenery/boulder", 1, .9, 8, 900)
    # Coursed blocks of the seaside wall and the crags of the alpine ledge. The scene tints both.
    rock("landmarks/limestone", .53, .5, 5, 360, ("e9e2d6", "fbf6ea", "d6cfd0"), .62, .12)
    rock("landmarks/granite", .56, .5, 11, 420, ("dcdade", "f6f3ee", "c4c2cd"), .86, .3)
    earth("clod", 1, 22, 460, .075)
    earth("chunk", 2, 11, 200, .09)
    earth("crumb", 3, 4, 64, .12)
    pompom()
    rosette()
    florets("florets", 46, 2, 1)
    # A lighter head for the little flowers of alyssum and chives.
    florets("posy", 17, 1, 1.6)
    lily_pad()
