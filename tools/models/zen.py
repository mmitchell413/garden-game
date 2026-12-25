"""Zen, the tuxedo cat: one continuous skin over a skeleton, with a white bib and four white socks.

Needs Blender's Python for the remeshing. Run it with
    blender --background --python tools/models/zen.py
or with Python 3 after "pip install bpy". Forward is -Z. Every bone rests without a turn, so
src/world/zen_model.gd can pose him by simply saying where each limb points. JOINTS below and
the bones there share their names.
"""
import json
import struct
import sys
from math import cos, exp, pi, sin, sqrt, tau
from pathlib import Path

import bpy  # noqa: F401  Loads the modules below.
from mathutils import Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
from sculpted import creases, fuse, mix, smooth  # noqa: E402

OUT = Path(__file__).resolve().parents[2] / "assets/models/wildlife/zen.glb"

# Read by the shader. The second number is how far a point lies inside the white.
COAT, EYE, LID, PLAIN = 60, 61, 62, 63

# name: (parent, where it turns)
JOINTS = {
    "hips": (None, (0, .80, .40)),
    "waist": ("hips", (0, .83, .12)),
    "chest": ("waist", (0, .83, -.14)),
    "neck": ("chest", (0, .90, -.37)),
    "head": ("neck", (0, 1.02, -.50)),
}
for i in range(7):
    JOINTS["tail_%d" % i] = ("tail_%d" % (i - 1) if i else "hips", (0, .86, .62 + .155 * i))
for side, s in (("l", -1), ("r", 1)):
    JOINTS.update({
        "arm_" + side: ("chest", (s * .165, .70, -.32)),
        "elbow_" + side: ("arm_" + side, (s * .165, .42, -.25)),
        "wrist_" + side: ("elbow_" + side, (s * .155, .13, -.31)),
        "thigh_" + side: ("hips", (s * .165, .70, .40)),
        "knee_" + side: ("thigh_" + side, (s * .185, .43, .29)),
        "hock_" + side: ("knee_" + side, (s * .165, .22, .54)),
        "foot_" + side: ("hock_" + side, (s * .165, .095, .41)),
        "ear_" + side: ("head", (s * .20, 1.335, -.56)),
        "lid_" + side: ("head", (s * .140, 1.135, -.775)),
    })
NAMES = list(JOINTS)
EYE_RADIUS = .108


def at(name):
    return Vector(JOINTS[name][1])


def flesh():
    """Balls by the bone they belong to: bone, centre, radius, stretch."""
    parts = []

    def ball(bone, centre, radius, stretch=(1, 1, 1)):
        parts.append((bone, tuple(centre), radius, stretch))

    def limb(bone, a, b, ra, rb, stretch=(1, 1, 1), steps=7):
        for i in range(steps):
            t = i / (steps - 1)
            ball(bone, Vector(a).lerp(Vector(b), t), ra + (rb - ra) * t, stretch)

    # A deep chest, a soft belly and a rounded rump.
    limb("hips", (0, .77, .47), (0, .775, .28), .275, .275, (1, 1.0, 1))
    limb("waist", (0, .765, .24), (0, .765, -.02), .275, .27, (1, 1.02, 1))
    limb("chest", (0, .775, -.08), (0, .79, -.33), .27, .26, (.98, 1.05, 1))
    limb("neck", (0, .86, -.36), (0, 1.00, -.50), .245, .235, (1, 1, 1))
    # A broad, low head with full cheeks, a short muzzle and a small chin.
    ball("head", (0, 1.12, -.57), .315, (1.12, .93, .98))
    ball("head", (0, 1.19, -.54), .25, (1.14, .94, 1))
    for s in (-1, 1):
        ball("head", (s * .17, 1.03, -.63), .18, (1.1, .92, 1))
        ball("head", (s * .060, 1.005, -.845), .088, (1.05, .80, .95))
        # The brow and the cheek hold the eye between them.
        ball("head", (s * .15, 1.225, -.735), .105, (1.15, .62, .9))
        ball("head", (s * .235, 1.12, -.70), .085, (.8, 1.1, .9))
    ball("head", (0, 1.06, -.79), .10, (.85, 1.1, 1.05))
    ball("head", (0, .955, -.80), .070, (1.1, .75, .95))
    # The tail stays thick to its rounded tip.
    for i in range(7):
        a = at("tail_%d" % i)
        limb("tail_%d" % i, a - Vector((0, 0, .10 if i == 0 else 0)), a + Vector((0, 0, .155)),
             .104 - .005 * i, .099 - .005 * i, steps=5)
    ball("hips", (0, .845, .58), .150)
    for side, s in (("l", -1), ("r", 1)):
        arm, elbow, wrist = (at(n + side) for n in ("arm_", "elbow_", "wrist_"))
        limb("arm_" + side, arm + Vector((-s * .02, .03, .02)), elbow, .165, .115)
        limb("elbow_" + side, elbow, wrist, .115, .098)
        ball("wrist_" + side, wrist, .100)
        ball("wrist_" + side, (wrist.x, .098, -.365), .122, (1.02, .82, 1.10))
        for toe in (-1, 0, 1):
            ball("wrist_" + side, (wrist.x + toe * .064, .068, -.462 + .020 * abs(toe)), .058, (.95, 1.08, 1.05))
        thigh, knee, hock = (at(n + side) for n in ("thigh_", "knee_", "hock_"))
        limb("thigh_" + side, thigh + Vector((-s * .02, .01, .02)), knee, .235, .155, (.92, 1, 1))
        limb("knee_" + side, knee, hock, .135, .088)
        limb("hock_" + side, hock, (s * .165, .10, .44), .088, .096)
        ball("foot_" + side, (s * .165, .096, .375), .120, (1.02, .82, 1.12))
        for toe in (-1, 0, 1):
            ball("foot_" + side, (s * .165 + toe * .063, .066, .280 + .020 * abs(toe)), .057, (.95, 1.08, 1.05))
    return parts


def away(p, centre, radius, stretch):
    """Roughly how far p is outside a stretched ball."""
    q = Vector(((p.x - centre[0]) / stretch[0], (p.y - centre[1]) / stretch[1], (p.z - centre[2]) / stretch[2]))
    return q.length - radius


def bind(points, faces, parts):
    """Which bones carry each point. Neighbours share a joint softly."""
    weights = []
    for p in points:
        near = {}
        for bone, centre, radius, stretch in parts:
            d = away(p, centre, radius, stretch)
            near[bone] = min(near.get(bone, 9), d)
        least = min(near.values())
        weights.append({b: exp(-(d - least) * 24) for b, d in near.items() if d - least < .18})
    beside = [set() for _ in points]
    for a, b, c in faces:
        beside[a] |= {b, c}
        beside[b] |= {a, c}
        beside[c] |= {a, b}
    for _ in range(8):
        eased = []
        for i, own in enumerate(weights):
            total = {b: w / sum(own.values()) for b, w in own.items()}
            for j in beside[i]:
                whole = sum(weights[j].values()) * len(beside[i])
                for b, w in weights[j].items():
                    total[b] = total.get(b, 0) + w / whole
            eased.append(total)
        weights = eased
    return weights


def white(p, n, own):
    """How far inside the white a point lies, below zero in the black."""
    whole = sum(own.values())
    legs = sum(w for b, w in own.items() if b[:4] in ("arm_", "elbo", "wris", "thig", "knee", "hock", "foot")) / whole
    # Socks, a little higher at the back, with an uneven edge.
    front = p.z < 0
    wobble = .008 * sin(p.z * 31 + p.x * 23)
    sock = (.185 if front else .20) + wobble - p.y
    # The bib runs from under the chin to between the front legs, pointed at the foot.
    up = (p.y - .52) / .50
    half = .20 * smooth(-.08, .60, up) * (1 - .55 * smooth(.72, 1.06, up)) + .006 * sin(p.y * 37)
    bib = min(half - abs(p.x), .985 - p.y, (-.02 - n.z) * .3, -.2 - p.z, (p.y - .53) * .8)
    bib -= .5 * smooth(.35, .8, own.get("head", 0) / whole)
    return max(sock, bib - .16 * smooth(.45, .9, legs))


class Skin:
    def __init__(self):
        self.rows = {name: [] for name in ("POSITION", "NORMAL", "COLOR_0", "TEXCOORD_0", "TEXCOORD_1", "JOINTS_0", "WEIGHTS_0")}
        self.faces = []

    def point(self, p, n, shade, tag, spot, own):
        best = sorted(own.items(), key=lambda pair: -pair[1])[:4]
        whole = sum(w for _, w in best)
        best += [(NAMES[0], 0)] * (4 - len(best))
        color = shade if isinstance(shade, tuple) else (shade,) * 3
        for name, value in zip(self.rows, (tuple(p), tuple(n), color, tag, spot,
                                           tuple(NAMES.index(b) for b, _ in best), tuple(w / whole for _, w in best))):
            self.rows[name].append(value)
        return len(self.rows["POSITION"]) - 1

    def surface(self, rings, bone, closed=True):
        """Joins rings of (point, shade, tag, spot). Normals come from the finished faces."""
        base, last = [], None
        for ring in rings:
            row = [self.point(p, (0, 1, 0), shade, tag, spot, {bone: 1}) for p, shade, tag, spot in ring]
            base += row
            if last:
                span = range(len(row)) if closed else range(1, len(row))
                for i in span:
                    a, b, c, d = last[i - 1], last[i], row[i - 1], row[i]
                    self.faces += [(a, c, b), (b, c, d)]
            last = row
        self.shade(base)

    def shade(self, group):
        places, sums = self.rows["POSITION"], {}
        chosen = set(group)
        for f in self.faces:
            if f[0] in chosen:
                a, b, c = (Vector(places[i]) for i in f)
                n = (b - a).cross(c - a)
                for i in f:
                    key = tuple(round(v, 5) for v in places[i])
                    sums[key] = sums.get(key, Vector()) + n
        for i in group:
            n = sums.get(tuple(round(v, 5) for v in places[i]), Vector((0, 1, 0)))
            self.rows["NORMAL"][i] = tuple(n.normalized()) if n.length > 0 else (0, 1, 0)

    def save(self, path):
        data, views, accessors = bytearray(), [], []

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
            code, component = ("H", 5123) if name == "JOINTS_0" else ("f", 5126)
            attributes[name] = add(rows, code, component, "VEC%d" % len(rows[0]))
        spots = accessors[attributes["POSITION"]]
        spots["min"], spots["max"] = [list(map(f, zip(*self.rows["POSITION"]))) for f in (min, max)]
        index = add([(i,) for f in self.faces for i in f], "H", 5123, "SCALAR")
        binds = add([(1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, *(-v for v in JOINTS[n][1]), 1) for n in NAMES], "f", 5126, "MAT4")
        nodes = [{"name": n, "translation": list(at(n) - (at(JOINTS[n][0]) if JOINTS[n][0] else Vector())),
                  "children": [i for i, k in enumerate(NAMES) if JOINTS[k][0] == n]} for n in NAMES]
        for node in nodes:
            if not node["children"]:
                del node["children"]
        nodes += [{"name": "zen", "mesh": 0, "skin": 0}, {"name": "Zen", "children": [0, len(NAMES)]}]
        head = {
            "asset": {"version": "2.0", "generator": "tools/models/zen.py"}, "scene": 0,
            "scenes": [{"nodes": [len(nodes) - 1]}], "nodes": nodes,
            "meshes": [{"name": "zen", "primitives": [{"attributes": attributes, "indices": index}]}],
            "skins": [{"joints": list(range(len(NAMES))), "inverseBindMatrices": binds, "skeleton": 0}],
            "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(data)}],
        }

        def chunk(kind, raw, pad):
            raw = bytes(raw) + pad * (-len(raw) % 4)
            return struct.pack("<I4s", len(raw), kind) + raw

        body = chunk(b"JSON", json.dumps(head).encode(), b" ") + chunk(b"BIN\0", data, b"\0")
        path.write_bytes(struct.pack("<4sII", b"glTF", 2, 12 + len(body)) + body)


def turned(p, about, yaw, pitch=0.0):
    q = Vector(p)
    q = Vector((q.x, q.y * cos(pitch) - q.z * sin(pitch), q.y * sin(pitch) + q.z * cos(pitch)))
    return Vector((q.x * cos(yaw) + q.z * sin(yaw), q.y, -q.x * sin(yaw) + q.z * cos(yaw))) + about


def eyes(skin):
    for side, s in (("l", -1), ("r", 1)):
        middle, yaw = at("lid_" + side), -s * .34
        rings = []
        for i in range(9):
            a = 1.62 * i / 8
            ring = []
            for j in range(28):
                t = tau * j / 28
                x, y = sin(a) * cos(t), sin(a) * sin(t)
                # The eye is drawn by the shader in this flat frame, one unit across.
                ring.append((turned((x * EYE_RADIUS, y * EYE_RADIUS, -cos(a) * EYE_RADIUS), middle, yaw),
                             1.0, (EYE, 0), (x, y)))
            rings.append(ring[::-1])
        skin.surface(rings, "head")
        # A lid that turns down over the eye. It rests a little low, for a calm look.
        rings = []
        for i in range(8):
            a = .5 * pi * i / 7
            r = EYE_RADIUS * 1.04
            ring = []
            for j in range(26):
                t = tau * j / 26
                x, y, z = r * sin(a) * cos(t), r * cos(a), -r * sin(a) * sin(t)
                # The outer corner sits a touch lower than the inner one, so he looks kind.
                x, y = x * cos(.06) + s * y * sin(.06), y * cos(.06) - s * x * sin(.06)
                ring.append((turned((x, y, z), middle, yaw, .80), 1.0, (LID, i / 7), (0, 0)))
            rings.append(ring)
        skin.surface(rings, "lid_" + side)


def ears(skin):
    """Cupped triangles with a rounded tip, thick at the root."""
    for side, s in (("l", -1), ("r", 1)):
        root = at("ear_" + side)
        for inner in (False, True):
            rings = []
            for i in range(9):
                t = i / 8
                wide = .150 * (1 - t ** 1.5) ** .8 * (.80 if inner else 1)
                deep = .062 * (1 - t) ** .7 + .014
                ring = []
                for j in range(20):
                    a = tau * j / 20
                    x, z = cos(a) * wide, sin(a) * deep
                    # The front face is hollow.
                    if z < 0:
                        z *= -.45 if inner else .35
                    if inner:
                        z = -deep * .35 * sqrt(1 - (.8 * cos(a)) ** 2) - .004
                    height = -.125 + .31 * t * (.92 if inner else 1) + (.012 if inner else 0)
                    p = turned((x + s * .04 * t, height, z - .02 * t), root, -s * .30, 0)
                    # Follow the crown out to the side.
                    p.x += s * .10 * (p.y - root.y)
                    tone = (.36, .27, .32) if inner else 1.0
                    ring.append((p, tone, (PLAIN if inner else COAT, -.5), (p.z, p.y)))
                rings.append(ring)
            skin.surface(rings, "ear_" + side)


def nose(skin):
    middle = Vector((0, 1.062, -.905))
    rings = []
    for i in range(7):
        a = pi * i / 6
        ring = []
        for j in range(16):
            t = tau * j / 16
            x, y = sin(a) * cos(t), sin(a) * sin(t)
            # Wide on top, narrow below.
            ring.append((middle + Vector((x * .036 * (1 + .45 * y), y * .024, -cos(a) * .022)), (.25, .19, .22), (PLAIN, 0), (0, 0)))
        rings.append(ring[::-1])
    skin.surface(rings, "head")


def mouth(skin, points, faces):
    """A small soft smile, drawn on the muzzle under the nose."""
    face = BVHTree.FromPolygons(points, faces)
    for s in (-1, 1):
        rings = []
        for i in range(12):
            t = i / 11
            x = s * .062 * smooth(.2, 1, t)
            y = 1.040 - .045 * smooth(0, .45, t) - .012 * sin(pi * smooth(.35, 1, t)) + .012 * smooth(.6, 1, t)
            p = face.ray_cast(Vector((x, y, -2)), Vector((0, 0, 1)))[0]
            r = .0062 * (1 - .5 * t)
            rings.append([(p + Vector((r * cos(u) * (1 - .5 * t), r * sin(u), -r * .6 * cos(u))), (.40, .31, .37), (PLAIN, 0), (0, 0))
                          for u in (tau * j / 6 for j in range(6))])
        skin.surface(rings, "head")


def whiskers(skin):
    for s in (-1, 1):
        for k in range(3):
            a = Vector((s * .10, 1.015 - .018 * k, -.875))
            b = a + Vector((s * .27, .055 - .055 * k, .06 + .012 * k))
            rings = []
            for i in range(6):
                t = i / 5
                p = a.lerp(b, t) + Vector((0, -.045 * t * t, 0))
                r = .0042 * (1 - .8 * t)
                rings.append([(p + Vector((0, r * cos(u), -s * r * sin(u))), (.50, .47, .50), (PLAIN, 0), (0, 0))
                              for u in (tau * j / 5 for j in range(5))])
            skin.surface(rings, "head")


def main():
    parts = flesh()
    points, faces, ways = fuse([(c, r, s) for _, c, r, s in parts], .018, 15000, 0.0, 1)
    light = creases(points, faces, ways, .45)
    weights = bind(points, faces, parts)
    skin = Skin()
    for p, n, own, open_sky in zip(points, ways, weights, light):
        skin.point(p, n, .62 + .38 * open_sky, (COAT, max(-.5, min(.5, white(p, n, own)))), (p.z, p.y), own)
    skin.faces = [tuple(f) for f in faces]
    ears(skin)
    eyes(skin)
    nose(skin)
    mouth(skin, points, faces)
    whiskers(skin)
    skin.save(OUT)
    print("zen: %d points, %d triangles, %.2f high" % (len(skin.rows["POSITION"]), len(skin.faces), max(p[1] for p in skin.rows["POSITION"])))


if __name__ == "__main__":
    main()
