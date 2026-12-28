"""What every wandering animal is built from: one soft skin over a skeleton, painted point by point.

Needs Blender's Python for the remeshing, so run fauna.py, which uses this, with
    blender --background --python tools/models/fauna.py
or with Python 3 after "pip install bpy". Forward is -Z, the feet stand at the origin and one unit
is the height of a gnome, 30 cm. Every bone rests without a turn, so src/world/fauna_model.gd can
pose an animal by saying where each part points.
"""
import json
import struct
import sys
from math import atan2, cos, exp, floor, pi, sin, sqrt, tau
from pathlib import Path
from random import Random

import bpy  # noqa: F401  Loads the modules below.
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
from garden_kit import mul, paint  # noqa: E402
from sculpted import creases, fuse, mix, smooth  # noqa: E402

FAUNA = Path(__file__).resolve().parents[2] / "assets/models/fauna"
## Tells the shader that the paint is already complete. See tuxedo in markings.gdshaderinc.
PLAIN = (63, 0)
UP = Vector((0, 1, 0))


def tone(color, shade=1.0):
    return mul(paint(color) if isinstance(color, str) else color, shade)


def blend(a, b, t):
    return mix(tone(a), tone(b), min(1, max(0, t)))


def dabs(across, along, columns, rows, wide=.3, tall=.4):
    """Staggered soft spots in a grid, from 0 to 1. Wide ones make bars and tall ones streaks."""
    row = floor(along * rows)
    x = (across * columns + .5 * (row % 2) + .13 * sin(row * 2.3)) % 1 - .5
    y = along * rows - row - .5
    return 1 - smooth(.62, 1.15, sqrt((x / wide) ** 2 + (y / tall) ** 2))


def quiet(c):
    """Holds a bright color back a little, so that no animal outshines the flowers."""
    top, low = max(c), min(c)
    much = .8 * smooth(.50, .72, 1 - low / max(top, .001)) * smooth(.3, .6, top)
    # The lowest channel rises less than the middle one, so that orange does not turn pink. In a
    # pure red both rise alike, or it would turn orange.
    middle = .14 + .13 * smooth(.08, .40, (sum(c) - top - 2 * low) / max(top - low, .001))
    return tuple(v + (.14 if v == low else middle) * much * (top - v) for v in c)


def calm(paint):
    """The same for a paint. "save" does it for every animal of the fauna folder."""
    return lambda *at: quiet(tone(paint(*at)))


class Creature:
    def __init__(self, name, joints):
        self.name = name
        self.joints = {n: (above, Vector(at)) for n, (above, at) in joints.items()}
        self.names = list(self.joints)
        self.rows = {k: [] for k in ("POSITION", "NORMAL", "COLOR_0", "TEXCOORD_0", "JOINTS_0", "WEIGHTS_0")}
        self.faces = []
        self.parts = []
        self.tree = None

    def at(self, joint):
        return self.joints[joint][1].copy()

    def joint(self, name, above, at):
        """One more joint than the kind has. Add it before any skin."""
        self.joints[name] = (above, Vector(at))
        self.names.append(name)

    def scale(self, k):
        """The finished animal in another size."""
        self.joints = {n: (above, at * k) for n, (above, at) in self.joints.items()}
        self.rows["POSITION"] = [tuple(v * k for v in p) for p in self.rows["POSITION"]]

    def ball(self, bone, centre, radius, stretch=(1, 1, 1)):
        self.parts.append((bone, tuple(centre), radius, stretch))

    def limb(self, bone, a, b, ra, rb, stretch=(1, 1, 1), steps=6):
        for i in range(steps):
            t = i / (steps - 1)
            self.ball(bone, Vector(a).lerp(Vector(b), t), ra + (rb - ra) * t, stretch)

    def point(self, p, color, own, n=(0, 1, 0)):
        best = sorted(own.items(), key=lambda pair: -pair[1])[:4]
        whole = sum(w for _, w in best)
        best += [(self.names[0], 0)] * (4 - len(best))
        for key, value in zip(self.rows, (tuple(p), tuple(n), tuple(round(255 * min(1, max(0, c))) for c in color) + (255,), PLAIN,
                                          tuple(self.names.index(b) for b, _ in best), self._shares([w / whole for _, w in best]))):
            self.rows[key].append(value)
        return len(self.rows["POSITION"]) - 1

    @staticmethod
    def _shares(weights):
        """In whole bytes that add up to 255."""
        rest = [round(255 * w) for w in weights[1:]]
        return (255 - sum(rest), *rest)

    def flesh(self, voxel, triangles, color, shape=None, grip=24.0, crease=.4, finer=2):
        """Fuses the balls into one skin. "shape" may push a point, and "color" paints it."""
        points, faces, _ = fuse([(c, r, s) for _, c, r, s in self.parts], voxel, triangles, 0.0, 1)
        if shape:
            points = [shape(p) for p in points]
        ways = [Vector() for _ in points]
        for a, b, c in faces:
            n = (points[b] - points[a]).cross(points[c] - points[a])
            for i in (a, b, c):
                ways[i] += n
        ways = [n.normalized() for n in ways]
        light = list(creases(points, faces, ways, crease))
        bound = []
        for own in self._bind(points, faces, grip):
            whole = sum(own.values())
            bound.append({b: w / whole for b, w in own.items()})
        self.tree = BVHTree.FromPolygons(points, faces)
        paints = [tone(color(p, n, own)) for p, n, own in zip(points, ways, bound)]
        faces = [tuple(f) for f in faces]
        for _ in range(finer):
            faces = self._refine(points, ways, bound, light, paints, faces, color)
        for p, n, own, open_sky, c in zip(points, ways, bound, light, paints):
            self.point(p, tone(c, .60 + .40 * open_sky), own, n)
        self.faces += faces
        self.hide = KDTree(len(points))
        for i, p in enumerate(points):
            self.hide.insert(p, i)
        self.hide.balance()
        self.bound = bound

    def skin(self, p):
        """The bones that move the skin nearest to a point, for what is stuck on it."""
        return self.bound[self.hide.find(Vector(p))[1]]

    def on_skin(self, p, way, lift=0.0):
        """The skin along a line from outside, or None. "way" points outward."""
        way = Vector(way).normalized()
        hit = self.tree.ray_cast(Vector(p) + way * 5, -way)[0]
        return hit + way * lift if hit else None

    @staticmethod
    def _refine(points, ways, bound, light, paints, faces, color, least=.10):
        """Splits the edges that a marking crosses, so that its outline is drawn smoothly."""
        middles = {}

        def middle(a, b):
            key = (min(a, b), max(a, b))
            if key not in middles:
                middles[key] = None
                p = (points[a] + points[b]) / 2
                n = (ways[a] + ways[b]).normalized()
                # Round, as the skin between two points is.
                p = p + (ways[a] * ways[a].dot(points[b] - points[a]) - ways[b] * ways[b].dot(points[b] - points[a])) * -.125
                own = dict(bound[a])
                for bone, w in bound[b].items():
                    own[bone] = own.get(bone, 0) + w
                own = {bone: w / 2 for bone, w in own.items()}
                c = tone(color(p, n, own))
                if max(max(abs(x - y) for x, y in zip(paints[a], paints[b])), 2 * max(abs(z - (x + y) / 2) for x, y, z in zip(paints[a], paints[b], c))) > least:
                    middles[key] = len(points)
                    points.append(p), ways.append(n), bound.append(own), paints.append(c)
                    light.append((light[a] + light[b]) / 2)
            return middles[key]
        split = []
        for a, b, c in faces:
            ab, bc, ca = middle(a, b), middle(b, c), middle(c, a)
            for _ in range(3):
                if ab is None and (bc is not None or ca is not None) or ab is None:
                    a, b, c, ab, bc, ca = b, c, a, bc, ca, ab
            if ab is None:
                split.append((a, b, c))
            elif bc is None and ca is None:
                split += [(a, ab, c), (ab, b, c)]
            elif bc is not None and ca is not None:
                split += [(a, ab, ca), (ab, b, bc), (ca, bc, c), (ab, bc, ca)]
            elif bc is not None:
                split += [(ab, b, bc), (a, ab, bc), (a, bc, c)]
            else:
                split += [(a, ab, ca), (ab, b, ca), (ca, b, c)]
        return split

    def fuzz(self, test, long, thick, color, gap, lean=(0, 0, .8), seed=5, sides=4):
        """Short locks that stand up from the skin where "test" says so, and point along "lean".
        "color" gets the place on the skin and how far out along the lock."""
        dice = Random(seed)
        spots = list(zip(self.rows["POSITION"], self.rows["NORMAL"]))[:len(self.bound)]
        dice.shuffle(spots)
        kept = {}
        for place, out in spots:
            p, n = Vector(place), Vector(out)
            if not test(p, n):
                continue
            cell = tuple(floor(v / gap) for v in p)
            if any((p - k).length < gap for x in (-1, 0, 1) for y in (-1, 0, 1) for z in (-1, 0, 1) for k in kept.get((cell[0] + x, cell[1] + y, cell[2] + z), ())):
                continue
            kept.setdefault(cell, []).append(p)
            way = (n * .7 + Vector(lean) + Vector((dice.uniform(-.2, .2), dice.uniform(-.2, .2), dice.uniform(-.2, .2)))).normalized()
            size = long * dice.uniform(.75, 1.2)
            side = way.cross(n)
            side = side.normalized() if side.length > .05 else way.orthogonal().normalized()
            over = side.cross(way)
            own = self.skin(p)
            rings = []
            for t, r in ((-.15, .9), (.35, .8), (1, .04)):
                at = p + way * size * t - n * (.25 * size * max(0, t) ** 2)
                rings.append([(at + side * (thick * r * cos(a)) + over * (thick * r * .5 * sin(a)), color(p, max(0, t))) for a in (tau * j / sides for j in range(sides))])
            self.surface(rings, lambda _, own=own: own, capped=False)

    def _bind(self, points, faces, grip):
        def away(p, centre, radius, s):
            return Vector(((p.x - centre[0]) / s[0], (p.y - centre[1]) / s[1], (p.z - centre[2]) / s[2])).length - radius
        weights = []
        for p in points:
            near = {}
            for bone, centre, radius, stretch in self.parts:
                near[bone] = min(near.get(bone, 9), away(p, centre, radius, stretch))
            least = min(near.values())
            weights.append({b: exp(-(d - least) * grip) for b, d in near.items() if d - least < 4.4 / grip})
        beside = [set() for _ in points]
        for a, b, c in faces:
            beside[a] |= {b, c}
            beside[b] |= {a, c}
            beside[c] |= {a, b}
        for _ in range(6):
            eased = []
            for i, own in enumerate(weights):
                whole = sum(own.values())
                total = {b: w / whole for b, w in own.items()}
                for j in beside[i]:
                    share = sum(weights[j].values()) * len(beside[i])
                    for b, w in weights[j].items():
                        total[b] = total.get(b, 0) + w / share
                eased.append(total)
            weights = eased
        return weights

    def surface(self, rings, bone, closed=True, capped=True):
        """Joins rings of (point, color). "bone" is a name, or gives the weights of a point."""
        base, last = [], None
        first = len(self.faces)
        for k, ring in enumerate(rings):
            row = [self.point(p, tone(c), bone(p) if callable(bone) else bone if isinstance(bone, dict) else {bone: 1}) for p, c in ring]
            base += row
            if last:
                for i in (range(len(row)) if closed else range(1, len(row))):
                    a, b, c, d = last[i - 1], last[i], row[i - 1], row[i]
                    self.faces += [(a, c, b), (b, c, d)]
            last = row
        if capped and closed:
            count = len(rings[0])
            for ring, turned in ((base[:count], False), (base[-count:], True)):
                for i in range(1, count - 1):
                    self.faces.append((ring[0], ring[i], ring[i + 1]) if not turned else (ring[0], ring[i + 1], ring[i]))
        # The outside is whichever side makes the space within positive.
        places = self.rows["POSITION"]
        middle = Vector(places[base[0]])
        volume = 0.0
        for f in self.faces[first:]:
            a, b, c = (Vector(places[i]) - middle for i in f)
            volume += a.dot(b.cross(c))
        if volume < 0:
            self.faces[first:] = [(a, c, b) for a, b, c in self.faces[first:]]
        self._smooth(base, first)

    def _smooth(self, group, first):
        places, sums = self.rows["POSITION"], {}
        for f in self.faces[first:]:
            a, b, c = (Vector(places[i]) for i in f)
            n = (b - a).cross(c - a)
            for i in f:
                key = tuple(round(v, 5) for v in places[i])
                sums[key] = sums.get(key, Vector()) + n
        for i in group:
            n = sums.get(tuple(round(v, 5) for v in places[i]), Vector())
            self.rows["NORMAL"][i] = tuple(n.normalized()) if n.length > 0 else (0, 1, 0)

    def tube(self, bone, path, radii, color, n=10, flat=1.0, side=None):
        """A tapering tube along a path. "color" may be a function of how far along it is."""
        path = [Vector(p) for p in path]
        # Round the corners.
        for _ in range(2):
            eased, thick = [path[0]], [radii[0]]
            for i in range(len(path) - 1):
                for t in (.25, .75):
                    eased.append(path[i].lerp(path[i + 1], t))
                    thick.append(radii[i] + (radii[i + 1] - radii[i]) * t)
            path, radii = eased + [path[-1]], thick + [radii[-1]]
        rings = []
        ref = Vector(side) if side else Vector((1, 0, 0))
        for i, p in enumerate(path):
            along = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
            over = along.cross(ref)
            over = over.normalized() if over.length > .05 else along.orthogonal().normalized()
            ref = over.cross(along).normalized()
            c = color(i / (len(path) - 1)) if callable(color) else color
            rings.append([(p + ref * (radii[i] * cos(a)) + over * (radii[i] * flat * sin(a)), c) for a in (tau * j / n for j in range(n))])
        self.surface(rings, bone)

    def limb_tube(self, links, path, radii, color, n=16, mark=None):
        """One smooth limb over several joints. "links" lists each bone and the number of the point
        of the path where it begins. "mark" paints over it by the color there, how far along it is and
        how much it faces up."""
        first = len(self.rows["POSITION"])
        self.tube(links[0][0], path, radii, color, n)
        count = (len(self.rows["POSITION"]) - first) // n
        for i in range(count):
            u = i / (count - 1) * (len(path) - 1)
            for j in range(first + i * n, first + i * n + n) if mark else ():
                c = mark(tuple(v / 255 for v in self.rows["COLOR_0"][j][:3]), i / (count - 1), self.rows["NORMAL"][j][1])
                self.rows["COLOR_0"][j] = tuple(round(255 * v) for v in tone(c)) + (255,)
            own = {links[0][0]: 1.0}
            for bone, start in links[1:]:
                share = smooth(start - .42, start + .42, u)
                own = {b: w * (1 - share) for b, w in own.items()} | {bone: share}
            best = sorted(own.items(), key=lambda pair: -pair[1])[:4]
            best += [(self.names[0], 0)] * (4 - len(best))
            whole = sum(w for _, w in best)
            for j in range(first + i * n, first + i * n + n):
                self.rows["JOINTS_0"][j] = tuple(self.names.index(b) for b, _ in best)
                self.rows["WEIGHTS_0"][j] = self._shares([w / whole for _, w in best])

    def orb(self, bone, middle, radii, color, turn=None, n=18):
        """A stretched ball. "color" may be a function of the direction from its middle."""
        rings = []
        for i in range(n // 2 + 1):
            a = pi * i / (n // 2)
            ring = []
            for j in range(n):
                t = tau * j / n
                out = Vector((sin(a) * cos(t), sin(a) * sin(t), -cos(a)))
                p = Vector((out.x * radii[0], out.y * radii[1], out.z * radii[2]))
                ring.append((Vector(middle) + (turn @ p if turn else p), color(out) if callable(color) else color))
            rings.append(ring)
        self.surface(rings, bone, capped=False)

    def eye(self, bone, middle, look, radius, iris, pupil=.62, rim="2b2226", n=26):
        """Seated in the face, with one highlight up and to the left of whoever looks at it."""
        look = Vector(look).normalized()
        side = look.cross(UP).normalized()
        over = side.cross(look)
        rings = []
        for i in range(n // 2 + 1):
            a = pi * (i / (n // 2)) ** 1.25
            ring = []
            for j in range(n):
                t = tau * j / n
                x, y = sin(a) * cos(t), sin(a) * sin(t)
                d = a / (pi * .5)
                c = blend("171216", iris, smooth(pupil - .07, pupil + .05, d * 1.25))
                c = blend(c, tone(iris, .72), .8 * smooth(.2, 1, y) * smooth(pupil, 1, d * 1.25))
                c = blend(c, rim, smooth(.80, .92, d * 1.1))
                ring.append((Vector(middle) + side * (x * radius) + over * (y * radius) + look * (cos(a) * radius), c))
            rings.append(ring)
        self.surface(rings, bone, capped=False)
        for x, y, size in ((-.32, .42, .25), (.30, -.30, .11)):
            way = (look + side * x + over * y).normalized()
            self.orb(bone, Vector(middle) + way * (radius * .93), (radius * size,) * 3, "fffaf0" if size > .2 else "b9b3b8", n=10)

    def seat(self, eye_way, origin, depth):
        """Where a line from inside the head leaves the skin, less a little."""
        way = Vector(eye_way).normalized()
        hit = self.tree.ray_cast(Vector(origin) + way * 5, -way)[0]
        return hit - way * depth, way

    def save(self, folder=FAUNA, still=False):
        """"still" leaves the bones out, for what a shader moves or nothing does."""
        data, views, accessors = bytearray(), [], []
        if folder == FAUNA:
            self.rows["COLOR_0"] = [tuple(round(255 * v) for v in quiet([v / 255 for v in c[:3]])) + (255,) for c in self.rows["COLOR_0"]]

        def add(rows, code, component, kind):
            data.extend(b"\0" * (-len(data) % 4))
            start = len(data)
            for row in rows:
                data.extend(struct.pack("<%d%s" % (len(row), code), *row))
            views.append({"buffer": 0, "byteOffset": start, "byteLength": len(data) - start})
            accessors.append({"bufferView": len(views) - 1, "componentType": component, "count": len(rows), "type": kind})
            return len(accessors) - 1

        attributes = {}
        for name, rows in self.rows.items():
            if still and name in ("JOINTS_0", "WEIGHTS_0"):
                continue
            code, component = ("B", 5121) if name in ("COLOR_0", "JOINTS_0", "WEIGHTS_0") else ("f", 5126)
            attributes[name] = add(rows, code, component, "VEC%d" % len(rows[0]))
            if name in ("COLOR_0", "WEIGHTS_0"):
                accessors[-1]["normalized"] = True
        spots = accessors[attributes["POSITION"]]
        spots["min"], spots["max"] = [list(map(f, zip(*self.rows["POSITION"]))) for f in (min, max)]
        assert len(self.rows["POSITION"]) < 65536
        index = add([(i,) for f in self.faces for i in f], "H", 5123, "SCALAR")
        mesh = [{"name": self.name, "primitives": [{"attributes": attributes, "indices": index}]}]
        if still:
            self._write(folder, data, {"scenes": [{"nodes": [0]}], "nodes": [{"name": self.name, "mesh": 0}], "meshes": mesh, "accessors": accessors, "bufferViews": views})
            return
        binds = add([(1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, *(-v for v in self.at(n)), 1) for n in self.names], "f", 5126, "MAT4")
        nodes = []
        for n in self.names:
            above = self.joints[n][0]
            node = {"name": n, "translation": list(self.at(n) - (self.at(above) if above else Vector()))}
            below = [i for i, k in enumerate(self.names) if self.joints[k][0] == n]
            nodes.append(node | ({"children": below} if below else {}))
        nodes += [{"name": self.name, "mesh": 0, "skin": 0}, {"name": "animal", "children": [0, len(self.names)]}]
        self._write(folder, data, {
            "scenes": [{"nodes": [len(nodes) - 1]}], "nodes": nodes, "meshes": mesh,
            "skins": [{"joints": list(range(len(self.names))), "inverseBindMatrices": binds, "skeleton": 0}],
            "accessors": accessors, "bufferViews": views,
        })

    def _write(self, folder, data, scene):
        head = {"asset": {"version": "2.0", "generator": "tools/models/fauna.py"}, "scene": 0} | scene | {"buffers": [{"byteLength": len(data)}]}

        def chunk(kind, raw, pad):
            raw = bytes(raw) + pad * (-len(raw) % 4)
            return struct.pack("<I4s", len(raw), kind) + raw

        body = chunk(b"JSON", json.dumps(head).encode(), b" ") + chunk(b"BIN\0", data, b"\0")
        folder.mkdir(exist_ok=True)
        (folder / (self.name + ".glb")).write_bytes(struct.pack("<4sII", b"glTF", 2, 12 + len(body)) + body)
        print("%s: %d points, %d triangles, %.2f high" % (self.name, len(self.rows["POSITION"]), len(self.faces), max(p[1] for p in self.rows["POSITION"])), flush=True)
