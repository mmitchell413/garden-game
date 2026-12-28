"""What the four-legged companions share: flesh made of balls, a skeleton to carry it, and the
file it all goes into. See zen.py and junior.py.

Forward is -Z. Every bone rests without a turn, so src/world/pet_model.gd can pose an animal by
simply saying where each limb points.
"""
import json
import struct
from math import cos, exp, sin, tau

import numpy as np
from mathutils import Vector


class Flesh:
    """Balls by the bone they belong to: bone, centre, radius, stretch."""

    def __init__(self):
        self.parts = []

    def ball(self, bone, centre, radius, stretch=(1, 1, 1)):
        self.parts.append((bone, tuple(centre), radius, stretch))

    def limb(self, bone, a, b, ra, rb, stretch=(1, 1, 1), steps=7):
        for i in range(steps):
            t = i / (steps - 1)
            self.ball(bone, Vector(a).lerp(Vector(b), t), ra + (rb - ra) * t, stretch)


def bind(points, faces, parts):
    """Which bones carry each point. Neighbours share a joint softly."""
    spots = np.array([tuple(p) for p in points])
    near = {}
    for bone, centre, radius, stretch in parts:
        # Roughly how far each point is outside this stretched ball.
        d = np.sqrt((((spots - centre) / stretch) ** 2).sum(axis=1)) - radius
        near[bone] = np.minimum(near.get(bone, 9), d)
    table = np.array(list(near.values())).T
    weights = []
    for row in table:
        least = row.min()
        weights.append({b: exp(-(d - least) * 24) for b, d in zip(near, row.tolist()) if d - least < .18})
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


class Skin:
    def __init__(self, joints):
        self.joints, self.names = joints, list(joints)
        self.rows = {name: [] for name in ("POSITION", "NORMAL", "COLOR_0", "TEXCOORD_0", "TEXCOORD_1", "JOINTS_0", "WEIGHTS_0")}
        self.faces = []

    def point(self, p, n, shade, tag, spot, own):
        best = sorted(own.items(), key=lambda pair: -pair[1])[:4]
        whole = sum(w for _, w in best)
        best += [(self.names[0], 0)] * (4 - len(best))
        color = shade if isinstance(shade, tuple) else (shade,) * 3
        for name, value in zip(self.rows, (tuple(p), tuple(n), color, tag, spot,
                                           tuple(self.names.index(b) for b, _ in best), tuple(w / whole for _, w in best))):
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

    def save(self, path, still=False):
        """"still" leaves the bones out."""
        joints, names, name = self.joints, self.names, path.stem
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
        for row, rows in self.rows.items():
            if still and row in ("JOINTS_0", "WEIGHTS_0"):
                continue
            code, component = ("H", 5123) if row == "JOINTS_0" else ("f", 5126)
            attributes[row] = add(rows, code, component, "VEC%d" % len(rows[0]))
        spots = accessors[attributes["POSITION"]]
        spots["min"], spots["max"] = [list(map(f, zip(*self.rows["POSITION"]))) for f in (min, max)]
        index = add([(i,) for f in self.faces for i in f], "H", 5123, "SCALAR")
        binds = add([(1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, *(-v for v in joints[n][1]), 1) for n in names], "f", 5126, "MAT4")
        nodes = [{"name": n, "translation": list(Vector(joints[n][1]) - (Vector(joints[joints[n][0]][1]) if joints[n][0] else Vector())),
                  "children": [i for i, k in enumerate(names) if joints[k][0] == n]} for n in names]
        for node in nodes:
            if not node["children"]:
                del node["children"]
        nodes += [{"name": name, "mesh": 0, "skin": 0}, {"name": name.capitalize(), "children": [0, len(names)]}]
        head = {
            "asset": {"version": "2.0", "generator": "tools/models/%s.py" % name}, "scene": 0,
            "scenes": [{"nodes": [len(nodes) - 1]}], "nodes": nodes,
            "meshes": [{"name": name, "primitives": [{"attributes": attributes, "indices": index}]}],
            "skins": [{"joints": list(range(len(names))), "inverseBindMatrices": binds, "skeleton": 0}],
            "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(data)}],
        }

        if still:
            head["nodes"], head["scenes"] = [{"name": name, "mesh": 0}], [{"nodes": [0]}]
            del head["skins"]

        def chunk(kind, raw, pad):
            raw = bytes(raw) + pad * (-len(raw) % 4)
            return struct.pack("<I4s", len(raw), kind) + raw

        body = chunk(b"JSON", json.dumps(head).encode(), b" ") + chunk(b"BIN\0", data, b"\0")
        assert len(self.rows["POSITION"]) < 65536
        path.write_bytes(struct.pack("<4sII", b"glTF", 2, 12 + len(body)) + body)


def turned(p, about, yaw, pitch=0.0):
    q = Vector(p)
    q = Vector((q.x, q.y * cos(pitch) - q.z * sin(pitch), q.y * sin(pitch) + q.z * cos(pitch)))
    return Vector((q.x * cos(yaw) + q.z * sin(yaw), q.y, -q.x * sin(yaw) + q.z * cos(yaw))) + about
