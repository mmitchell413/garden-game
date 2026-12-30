"""The ground that every model stands on: vectors, colors, smooth curves and the mesh itself.

All coordinates use Godot's Y-up frame. A gnome is 1.6 units tall. One mesh per file, with painted vertex colors, so the
game can share toon materials and batch the parts. Needs plain Python only."""
import json
import struct
from math import cos, sin, sqrt, tau
from pathlib import Path

OUT = Path(__file__).resolve().parents[3] / "assets/models"
X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)
O = (0, 0, 0)


def add(*vs):
    """The sum of any number of points."""
    return tuple(map(sum, zip(*vs)))


def mul(v, a):
    """A point or color, scaled."""
    return tuple(x * a for x in v)


def sub(a, b):
    """The way from b to a."""
    return add(a, mul(b, -1))


def cross(a, b):
    """The direction square to both. X cross Y is Z."""
    x, y, z = a
    u, v, w = b
    return y*w-z*v, z*u-x*w, x*v-y*u


def unit(v):
    """The same direction, one long."""
    return mul(v, 1 / sqrt(sum(x*x for x in v)))


def paint(hex_code, shade=1):
    """A color by its hex code, as three numbers. "shade" makes it darker or lighter."""
    return tuple(min(1, c / 255 * shade) for c in bytes.fromhex(hex_code))


# UV.x selectors used by markings.gdshaderinc, structures and organic_roof.
MARKINGS = {
    "frog_face": 1, "frog_leg": 3, "dwarf_face": 6, "bunny": 16, "sun": 17, "pumpkin": 18,
    "snowman": 19, "mushroom": 20, "perch_bars": 21,
    "lengthwise": 2, "board": 22, "upright": 23, "stipe": 24, "log_bark": 25, "shingle": 26,
    "plumage": 27, "fuzz": 28, "bare_skin": 29,
    # Grass that stays out of the cottage, and places that snow never reaches.
    "tuft": -1, "sheltered": -2,
}


def finer(rows, steps=3):
    """A turned outline with a smooth curve through all of its rows of numbers."""
    out = []
    for i in range(len(rows)-1):
        a, b, c, d = (rows[min(len(rows)-1, max(0, i+k))] for k in (-1, 0, 1, 2))
        for k in range(steps):
            t = k/steps
            out.append(tuple(.5*(2*q+(r-p)*t+(2*p-5*q+4*r-s)*t*t+(3*q-p-3*r+s)*t**3) for p, q, r, s in zip(a, b, c, d)))
    return out+[tuple(rows[-1])]


class Model:
    def __init__(self):
        self.points, self.colors, self.faces = [], [], []
        self.regions = {}

    def mark(self, region, first=0, scale=1):
        """Tag a complete surface for the markings shader. Never split a triangle."""
        for i in range(first, len(self.points)):
            self.regions[i] = (MARKINGS[region], scale)

    def point(self, p, color):
        """Add one point. Returns its number, for faces."""
        self.points.append(p)
        self.colors.append(color)
        return len(self.points) - 1

    def strip(self, a, b):
        """Skin between two rings of points. It faces outwards if they run counterclockwise, seen from b."""
        for i in range(len(a)):
            self.faces.extend([(a[i-1], a[i], b[i]), (b[i], b[i-1], a[i-1])])

    def cap(self, ring):
        """Close a ring. It faces the side that sees it run counterclockwise."""
        for i in range(2, len(ring)):
            self.faces.append((ring[0], ring[i-1], ring[i]))

    def sweep(self, path, color, n=10, ref=X, deform=None, caps=True, fixed=None, soften=False):
        """Rows are (centre, radius, shade). Carry the frame along a curved path."""
        # Nothing that a gnome can walk up to shows its corners.
        widest = max(row[1] for row in path)
        n = max(n, 22 if widest > .08 else 16 if widest > .04 else 10 if widest > .017 else 0)
        rings = []
        for i, (p, r, shade) in enumerate(path):
            axis = fixed or unit(sub(path[min(i+1, len(path)-1)][0], path[max(i-1, 0)][0]))
            side = unit(cross(axis, ref))
            ref = cross(side, axis)
            ring = []
            for j in range(n):
                t = j * tau / n
                pos = add(p, mul(ref, r*cos(t)), mul(side, r*sin(t)))
                tint = paint(color, shade)
                if deform:
                    pos, tint = deform(pos, t, i, tint)
                ring.append(pos + tint)
            rings.append(ring)
        if soften:
            # One pass of corner cutting along the silhouette, preserving
            # the first and last rings so attachments stay at their anchors.
            rounded = [rings[0]]
            for i in range(1, len(rings)-1):
                for neighbor in (rings[i-1], rings[i+1]):
                    rounded.append([add(mul(p, .76), mul(q, .24))
                                    for p, q in zip(rings[i], neighbor)])
            rings = rounded + [rings[-1]]
        for i, row in enumerate(rings):
            ring = [self.point(v[:3], v[3:]) for v in row]
            if i:
                self.strip(last, ring)
            elif caps:
                self.cap(ring[::-1])
            last = ring
        if caps:
            self.cap(last)

    def profile(self, p, rows, color, n=16, axis=Y, **kw):
        """Turn something on a lathe. Rows are (height, radius, shade) along "axis" from p. "deform" moves and tints each point:
        it gets (point, angle, row, tint) and returns (point, tint)."""
        self.sweep([(add(p, mul(axis, h)), r, s) for h, r, s in rows], color, n, fixed=axis, **kw)

    def cord(self, points, radius, color, n=8, ref=X, soften=False):
        """A round rod of one thickness through some points."""
        self.sweep([(p, radius, 1) for p in points], color, n, ref, soften=soften)

    def save(self, name, *, uv=None, uv2=None, normal_overrides=None):
        """Write assets/models/NAME.glb. Most scripts save through files.save instead."""
        if self.regions:
            assert uv is None
            uv = [self.regions.get(i, (0, 0)) for i in range(len(self.points))]
        normals = [O] * len(self.points)
        kept = []
        for face in self.faces:
            a, b, c = (self.points[i] for i in face)
            way = cross(sub(b, a), sub(c, a))
            # Where a surface closes to a point, some of its faces fold to nothing.
            if sum(k*k for k in way) < 1e-18:
                continue
            kept.append(face)
            for i in face:
                normals[i] = add(normals[i], unit(way))
        self.faces = kept
        normals = [n if sum(k*k for k in n) > 1e-12 else Y for n in normals]
        if normal_overrides:
            for index, normal in normal_overrides.items():
                normals[index] = normal
        data, views, accessors = bytearray(), [], []

        def channel(values, size, index=False):
            while len(data) % 4:
                data.append(0)
            start = len(data)
            # Dense horizon meshes can span more than one 16-bit index range.
            fmt, component = ("f", 5126)
            if index:
                fmt, component = ("I", 5125) if len(self.points) > 65535 else ("H", 5123)
            pack = struct.Struct("<" + fmt * size).pack
            for value in values:
                data.extend(pack(*value))
            views.append(dict(buffer=0, byteOffset=start, byteLength=len(data)-start))
            accessors.append(dict(bufferView=len(views)-1, componentType=component,
                                  count=len(values), type="SCALAR" if index else f"VEC{size}"))
            return len(views)-1

        attrs = dict(POSITION=channel(self.points, 3),
                     NORMAL=channel(list(map(unit, normals)), 3),
                     COLOR_0=channel(self.colors, 3))
        if uv is not None:
            assert len(uv) == len(self.points)
            attrs["TEXCOORD_0"] = channel(uv, 2)
        if uv2 is not None:
            assert len(uv2) == len(self.points)
            attrs["TEXCOORD_1"] = channel(uv2, 2)
        accessors[0].update(min=list(map(min, zip(*self.points))), max=list(map(max, zip(*self.points))))
        primitive = dict(attributes=attrs, indices=channel([(v,) for f in self.faces for v in f], 1, True))
        scene = dict(asset=dict(version="2.0"), scene=0, scenes=[dict(nodes=[0])],
                     nodes=[dict(mesh=0, name=name)], meshes=[dict(primitives=[primitive])],
                     buffers=[dict(byteLength=len(data))], bufferViews=views, accessors=accessors)

        def chunk(kind, raw, pad):
            raw += pad * (-len(raw) % 4)
            return struct.pack("<I4s", len(raw), kind) + raw

        chunks = chunk(b"JSON", json.dumps(scene).encode(), b" ") + chunk(b"BIN\0", data, b"\0")
        (OUT / (name + ".glb")).write_bytes(struct.pack("<4sII", b"glTF", 2, 12+len(chunks)) + chunks)
        print(name, len(self.faces), "triangles")


GOLDEN = 2.39996


def mix(a, b, t):
    """From a to b, for a share t from 0 to 1. For colors and for points."""
    return tuple(x + (y - x) * t for x, y in zip(a, b))


def smooth(a, b, x):
    """0 below a, 1 above b, and a soft step between. Give a above b to turn it around."""
    t = min(1, max(0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def tone(color, shade=1.0):
    """paint() that also takes a color that is painted already."""
    return mul(paint(color) if isinstance(color, str) else color, shade)


DOWN = mul(Z, -1)


def mul_hex(color, shade):
    """A darker or lighter color, as a hex code."""
    return "".join("%02x" % round(255*c) for c in paint(color, shade))
