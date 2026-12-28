"""Build the decorations inside the cottage and the neighbors' homes.

Run python tools/models/interiors.py, then add the soft shade to the solid pieces with
    blender --background --python tools/models/finish.py -- interior/NAME.glb ...
for the names in SOLID. Leaves and flowers carry their own painted shade.

Coordinates are Godot's Y-up frame in metres. Colours are written as they should look in
sRGB, like the Color() values in the interior scripts, and stored linear.
"""
from math import atan2, cos, pi, sin, sqrt, tau
from pathlib import Path
from random import Random

from garden_kit import OUT, Model, O, X, Y, Z, add, cross, mul, sub, unit

FOLDER = "interior/"
# The pieces that take finish.py's creases. Rounded boards are smooth enough already.
SOLID = ("lantern", "porthole", "shutter_window", "barometer", "barometer_face", "telescope", "books_row",
         "books_stack", "teapot", "stool", "letter", "plate", "packet_rose", "packet_blue",
         "packet_rust", "packet_leaf", "seed_drawers", "desk_leg", "apples", "seedling", "bowl",
         "fittings", "pegs")

WOOD, HONEY, CREAM, RUST = "8d5a3c", "c08e5a", "ffe1ad", "b94e38"
BRASS, BRASS_LIT, IRON, INK = "d2ae5c", "ecd080", "8a6f60", "39475a"
LEAF_DEEP, LEAF, LEAF_NEW = "3f6b3a", "6f9640", "a4bb5c"
# Regions that painted.gdshader reads from UV.x on joinery.
METAL = (55.0, 0.0)


def lin(hex_code, shade=1.0):
    """An sRGB colour as the linear triple that the meshes store."""
    return tuple(min(1.0, (c / 255) ** 2.2 * shade) for c in bytes.fromhex(hex_code))


def mix(a, b, t):
    return tuple(x + (y - x) * t for x, y in zip(a, b))


def length(v):
    return sqrt(sum(x * x for x in v))


def norm(v):
    return unit(v) if length(v) > 1e-9 else Y


def dot(a, b):
    return sum(x * y for x, y in zip(a, b))


class Art(Model):
    """A painted model with rounded boards, turned pieces, leaves and petals."""

    def tri(self, a, b, c, out=None):
        n = cross(sub(self.points[b], self.points[a]), sub(self.points[c], self.points[a]))
        if length(n) < 1e-10:
            return
        if out is not None and dot(n, out) < 0:
            b, c = c, b
        self.faces.append((a, b, c))

    def grid(self, rows, out):
        """Join rows of point indices into a sheet that faces the way out."""
        for j in range(1, len(rows)):
            a, b = rows[j - 1], rows[j]
            for i in range(len(a) - 1):
                self.tri(a[i], a[i + 1], b[i], out)
                self.tri(a[i + 1], b[i + 1], b[i], out)

    def loft(self, rings, closed=False):
        """Join closed rings of point indices into a solid skin facing outwards."""
        first = len(self.faces)
        if closed:
            rings = rings + [rings[0]]
        for a, b in zip(rings, rings[1:]):
            for i in range(len(a)):
                q = (i + 1) % len(a)
                self.tri(a[i], a[q], b[i])
                self.tri(a[q], b[q], b[i])
        self.outward(first)

    def outward(self, first):
        faces = self.faces[first:]
        if not faces:
            return
        origin = self.points[faces[0][0]]
        volume = sum(dot(sub(self.points[a], origin),
                         cross(sub(self.points[b], origin), sub(self.points[c], origin))) for a, b, c in faces)
        if volume < 0:
            self.faces[first:] = [(a, c, b) for a, b, c in faces]

    def tag(self, first, region):
        for i in range(first, len(self.points)):
            self.regions[i] = region

    def box(self, at, size, color, r=.02, basis=(X, Y, Z)):
        """A rounded board. Its long faces stay flat and every edge turns softly."""
        half = [s / 2 for s in size]
        r = min(r, min(half) * .9)

        def steps(h):
            inner = h - r
            # A small bevel needs only one turn.
            return [-h, -inner, inner, h] if r <= .02 else [-h, -h + r * .3, -inner, inner, h - r * .3, h]

        made = {}
        tone = lin(color)

        def vertex(p):
            key = tuple(round(c, 5) for c in p)
            if key not in made:
                core = [max(-(half[k] - r), min(half[k] - r, p[k])) for k in range(3)]
                away = [p[k] - core[k] for k in range(3)]
                d = length(away)
                q = [core[k] + away[k] * r / d for k in range(3)] if d > 1e-9 else list(p)
                world = add(at, mul(basis[0], q[0]), mul(basis[1], q[1]), mul(basis[2], q[2]))
                # A little more light on the upper edges, as if worn.
                made[key] = self.point(world, mul(tone, 1 + .12 * max(0, q[1]) / half[1] * min(1, r / .02)))
            return made[key]

        for axis in range(3):
            u, v = [k for k in range(3) if k != axis]
            for side in (-1, 1):
                rows = []
                for b in steps(half[v]):
                    row = []
                    for a in steps(half[u]):
                        p = [0, 0, 0]
                        p[axis], p[u], p[v] = side * half[axis], a, b
                        row.append(vertex(p))
                    rows.append(row)
                self.grid(rows, mul(basis[axis], side))

    def turn(self, at, rows, color, n=20, axis=Y, shade=None):
        """Turned work. Rows are (height along axis, radius[, shade]); ends close to a point."""
        axis = norm(axis)
        side = norm(cross(axis, Z if abs(axis[2]) < .9 else X))
        over = cross(axis, side)
        tone = lin(color)
        rings = []
        for row in [(rows[0][0], .0004, .7)] + list(rows) + [(rows[-1][0], .0004, 1.0)]:
            h, r = row[0], row[1]
            k = row[2] if len(row) > 2 else 1.0
            ring = []
            for i in range(n):
                t = tau * i / n
                p = add(at, mul(axis, h), mul(side, r * cos(t)), mul(over, r * sin(t)))
                ring.append(self.point(p, mul(tone, k * (shade(t, h) if shade else 1.0))))
            rings.append(ring)
        self.loft(rings)

    def pipe(self, path, radius, color, n=8, closed=False, taper=None):
        """A round rod, cord or ring along a path."""
        tone = lin(color)
        rings, ref = [], None
        count = len(path)
        for i, p in enumerate(path):
            before = path[i - 1] if (i or closed) else p
            after = path[(i + 1) % count] if (i < count - 1 or closed) else p
            axis = norm(sub(after, before))
            if ref is None:
                ref = norm(cross(axis, Z if abs(axis[2]) < .9 else X))
            ref = side = norm(sub(ref, mul(axis, dot(ref, axis))))
            over = cross(axis, side)
            r = radius * (taper(i / max(1, count - 1)) if taper else 1)
            rings.append([self.point(add(p, mul(side, r * cos(tau * k / n)), mul(over, r * sin(tau * k / n))),
                                     mul(tone, 1 + .1 * sin(tau * k / n))) for k in range(n)])
        if not closed:
            ends = []
            for end, ring in ((path[0], rings[0]), (path[-1], rings[-1])):
                ends.append([self.point(add(end, mul(sub(self.points[v], end), .02)), tone) for v in ring])
            rings = [ends[0]] + rings + [ends[1]]
        self.loft(rings, closed)

    def ball(self, at, radii, color, n=12, shade=1.0):
        a, b, c = radii
        tone = lin(color, shade)
        rows = n // 2 + 2
        rings = []
        for j in range(rows + 1):
            phi = -pi / 2 + pi * j / rows
            girth = max(cos(phi), .02)
            rings.append([self.point(add(at, (a * girth * cos(tau * i / n), b * sin(phi),
                                              c * girth * sin(tau * i / n))),
                                     mul(tone, .88 + .2 * sin(phi))) for i in range(n)])
        self.loft(rings)

    def leaf(self, base, way, face, size, width, color, cup=.32, droop=.18, heart=0.0, rows=6,
             vein=None, veins=0, ripple=0.0):
        """A blade with a sunk midrib, lifted margins and a pointed tip. Both sides are drawn."""
        way = norm(way)
        face = norm(sub(face, mul(way, dot(face, way))))
        side = cross(way, face)
        tone = lin(color)
        rib = lin(vein) if vein else mul(tone, 1.55)
        for layer in (1, -1):
            sheet = []
            for j in range(rows + 1):
                t = j / rows
                if heart:
                    spread = width * .5 * (max(0, sin(pi * (.16 + .84 * t))) ** .72) * (1 - .1 * t)
                else:
                    spread = width * .5 * (max(0, sin(pi * t ** .82)) ** .85)
                ring = []
                for u in (-1, -.5, 0, .5, 1):
                    lift = cup * spread * u * u - droop * size * t * t + ripple * size * sin(t * 19 + u * 2) * abs(u)
                    back = heart * size * (1 - t) ** 3 * abs(u) ** 1.3
                    p = add(base, mul(way, t * size - back), mul(side, u * spread), mul(face, lift + .0015 * layer))
                    colour = mul(tone, .74 + .34 * t + .1 * abs(u))
                    if u == 0:
                        colour = mix(colour, rib, .75 * (1 - t * .6))
                    elif veins and abs((t * veins - abs(u) * .9) % 1 - .5) < .2:
                        colour = mix(colour, rib, .3)
                    if layer < 0:
                        colour = mul(mix(colour, rib, .18), .86)
                    ring.append(self.point(p, colour))
                sheet.append(ring)
            self.grid(sheet, mul(face, layer))
        if not heart or not vein:
            return

        def on_blade(t, u):
            spread = width * .5 * (max(0, sin(pi * (.16 + .84 * t))) ** .72) * (1 - .1 * t)
            lift = cup * spread * u * u - droop * size * t * t + ripple * size * sin(t * 19 + u * 2) * abs(u)
            back = heart * size * (1 - t) ** 3 * abs(u) ** 1.3
            return add(base, mul(way, t * size - back), mul(side, u * spread), mul(face, lift + .004))

        self.pipe([on_blade(j / 8, 0) for j in range(9)], size * .013, vein, 5, taper=lambda t: 1 - .85 * t)
        for flank in (-1, 1):
            for start, stop, reach in ((.06, .0, .72), (.2, .46, .84), (.42, .68, .8), (.64, .86, .66)):
                self.pipe([on_blade(start + (stop - start) * (j / 5) ** 1.4, flank * reach * j / 5) for j in range(6)],
                          size * .007, vein, 4, taper=lambda t: 1 - .8 * t)

    def petal(self, base, way, face, size, width, color, cup=.3, curl=.2, heart_color=None):
        way = norm(way)
        face = norm(sub(face, mul(way, dot(face, way))))
        side = cross(way, face)
        tone = lin(color)
        inner = lin(heart_color) if heart_color else mul(tone, .82)
        for layer in (1, -1):
            rows = []
            for j in range(4):
                t = j / 3
                spread = width * .5 * (.22, .82, 1.0, .46)[j]
                ring = []
                for u in (-1, 0, 1):
                    reach = size * (.9 if j == 3 and u == 0 else 1.0)
                    p = add(base, mul(way, t * reach), mul(side, u * spread),
                            mul(face, cup * spread * u * u + curl * size * t * t + .001 * layer))
                    colour = mix(inner, tone, min(1, t * 1.8))
                    colour = mul(colour, (.9 + .14 * t - (.07 if u == 0 else 0)) * (1 if layer > 0 else .82))
                    ring.append(self.point(p, colour))
                rows.append(ring)
            self.grid(rows, mul(face, layer))

    def bloom(self, at, face, radius, color, petals=5, spin=0.0, heart="f2b63c", rng=None):
        """Cupped petals seated around a domed centre with a few stamens."""
        face = norm(face)
        side = norm(cross(face, Y if abs(face[1]) < .9 else X))
        over = cross(face, side)
        for i in range(petals):
            a = spin + tau * i / petals
            way = add(mul(side, cos(a)), mul(over, sin(a)))
            r = radius * (rng.uniform(.92, 1.08) if rng else 1)
            self.petal(add(at, mul(way, radius * .1), mul(face, radius * .03 * (i % 2))), way, face,
                       r, r * min(1.02, 4.4 / petals), color, cup=.34, curl=.24)
        self.turn(at, [(0, radius * .27, .8), (radius * .14, radius * .25), (radius * .24, radius * .13, 1.2)],
                  heart, 9, face)
        for i in range(3):
            a = spin + i * 2.4
            tip = add(at, mul(face, radius * .28), mul(side, cos(a) * radius * .12), mul(over, sin(a) * radius * .12))
            self.ball(tip, (radius * .05,) * 3, "ffe08a", 5)

    def save_as(self, name):
        # Drop any point that lost its only face.
        used = sorted({v for f in self.faces for v in f})
        index = {old: new for new, old in enumerate(used)}
        uv = [self.regions.get(i, (0, 0)) for i in used] if self.regions else None
        self.points = [self.points[i] for i in used]
        self.colors = [self.colors[i] for i in used]
        self.faces = [tuple(index[v] for v in f) for f in self.faces]
        self.regions = {}
        self.save(FOLDER + name, uv=uv)


def circle(r, z, n=32, wobble=0.0, waves=0):
    return [((r + wobble * sin(waves * tau * i / n)) * cos(tau * i / n),
             (r + wobble * sin(waves * tau * i / n)) * sin(tau * i / n), z) for i in range(n)]


def flat_circle(r, y, n=40):
    return [(r * cos(tau * i / n), y, r * sin(tau * i / n)) for i in range(n)]


def bezier(a, b, c, t):
    return tuple((1 - t) ** 2 * x + 2 * (1 - t) * t * y + t * t * z for x, y, z in zip(a, b, c))


# Garlands -------------------------------------------------------------------

def vine(m, points, rng, blooms):
    """A twisted two-stem vine along a path, with leaves in twos and threes, buds and blossom."""
    spans = [length(sub(b, a)) for a, b in zip(points, points[1:])]
    total = sum(spans)

    def along(d):
        for (a, b), s in zip(zip(points, points[1:]), spans):
            if d <= s:
                return mix(a, b, d / s), norm(sub(b, a))
            d -= s
        return points[-1], norm(sub(points[-1], points[-2]))

    fine = max(6, int(total / .06))
    for phase, radius, color in ((0, .015, "6b5a32"), (pi, .009, "6f8a3a")):
        path = []
        for i in range(fine + 1):
            p, way = along(total * i / fine)
            side = norm(cross(way, Z))
            a = phase + i * .9
            path.append(add(p, mul(side, .018 * cos(a)), mul(Z, .018 * sin(a))))
        m.pipe(path, radius, color, 5, taper=lambda t: 1 - .35 * t)
    d, i = .02, 0
    while d < total:
        p, way = along(d)
        side = norm(cross(way, Z))
        count = rng.choice((2, 3, 3))
        for k in range(count):
            flank = 1 if (i + k) % 2 else -1
            out = add(mul(side, flank * rng.uniform(.7, 1.0)), mul(way, rng.uniform(-.5, .7)),
                      mul(Z, rng.uniform(.1, .55)))
            if k == 2:
                out = add(mul(way, rng.uniform(-.8, .8)), mul(Y, rng.uniform(-.9, -.3)), mul(Z, .6))
            size = rng.uniform(.13, .2)
            color = rng.choice((LEAF_DEEP, LEAF, LEAF, LEAF_NEW, "58823c"))
            stalk = add(p, mul(norm(out), .035))
            face = add(Z, mul(Y, rng.uniform(-.1, .6)), mul(X, rng.uniform(-.35, .35)))
            m.leaf(stalk, out, face, size, size * rng.uniform(.56, .7), color,
                   cup=.3, droop=rng.uniform(.04, .2), rows=5, veins=3)
        d += .09
        i += 1
    d, i = .09, 0
    while d < total:
        p, way = along(d)
        side = norm(cross(way, Z))
        flank = 1 if i % 2 else -1
        at = add(p, mul(side, flank * rng.uniform(.015, .055)), (0, -.02, .078))
        face = (rng.uniform(-.45, .45), rng.uniform(-.25, .5), 1)
        if i % 3 == 2:
            for k in range(3):
                bud = add(at, (rng.uniform(-.04, .04), -.02 - k * .033, rng.uniform(0, .02)))
                m.pipe([p, bud], .0035, "6f8a3a", 4)
                m.turn(bud, [(-.012, .006, .8), (.004, .017), (.026, .012, 1.1), (.038, .003, 1.2)],
                       blooms[k % len(blooms)], 7, (rng.uniform(-.3, .3), -1, .4))
                m.turn(bud, [(-.016, .008), (-.004, .016), (.004, .012)], LEAF, 6, (0, -1, .4))
        else:
            r = rng.uniform(.062, .092)
            m.bloom(at, face, r, blooms[i % len(blooms)], 5 if i % 4 else 6, rng.random() * tau, rng=rng)
        d += rng.uniform(.17, .25)
        i += 1


def tendril(m, at, way, rng):
    side = norm(cross(way, Z))
    path = []
    for i in range(20):
        t = i / 19
        a = t * 3.6 * pi
        r = .045 * (1 - .65 * t)
        path.append(add(at, mul(norm(way), .2 * t), mul(side, r * sin(a)), mul(Z, r * (cos(a) - 1) * .5 + .02)))
    m.pipe(path, .004, LEAF_NEW, 4, taper=lambda t: 1 - .7 * t)


def swag(a, b, sag, n=9, wave=.012):
    return [add(mix(a, b, i / n), (0, -sag * sin(pi * i / n) + wave * sin(i * 2.3) * sin(pi * i / n), 0))
            for i in range(n + 1)]


def garlands():
    # Over the back window: cream blossom on the left, coral on the right.
    m, rng = Art(), Random(41)
    for side, blooms, end in ((-1, ("fff3e0", "ffd9bc", "fff8ee"), 2.2), (1, ("f4968c", "ffc0a8", "f08678"), 1.86)):
        top = swag((0, 2.89, -2.71), (1.14 * side, 2.8, -2.71), .055)
        drop = swag(top[-1], (side * 1.06, end, -2.68), .03, 7)
        vine(m, top + drop[1:], rng, blooms)
        tendril(m, drop[-1], (side * .25, -1, 0), rng)
        tendril(m, top[len(top) // 2], (-side * .5, -.8, 0), rng)
    m.bloom((0, 2.87, -2.6), (0, .15, 1), .105, "fff3e0", 6, .3, rng=rng)
    m.save_as("garland_window")
    # Over the door. It faces into the room, so build towards +Z and turn it about.
    m, rng = Art(), Random(73)
    for side in (-1, 1):
        top = swag((0, 2.855, -2.66), (1.28 * side, 2.83, -2.66), .075, 10)
        drop = swag(top[-1], (side * 1.42, 1.9, -2.66), .02, 7)
        vine(m, top + drop[1:], rng, ("f6b196", "ffe6cc", "f29a86"))
        tendril(m, drop[-1], (side * .2, -1, 0), rng)
    m.points = [(-x, y, -z) for x, y, z in m.points]
    m.save_as("garland_door")


# Pots and house plants ------------------------------------------------------

def pot():
    """A turned terracotta pot of radius one, with a thick lip, a dark recess and crumbly soil."""
    m, rng = Art(), Random(5)

    def fired(t, h):
        return 1 + .08 * sin(t * 3 + h * 5) * sin(h * 7 + 1) - (.1 if sin(t * 11 + h * 23) > .95 else 0)

    m.turn(O, [(0, .6, .7), (.03, .72, .82), (.1, .75, .95), (.16, .73, .9), (.62, .85), (1.04, .96, 1.04),
               (1.1, .99, .72), (1.13, 1.09, 1.12), (1.22, 1.13), (1.34, 1.11, 1.1), (1.41, 1.04, 1.24),
               (1.42, .95, 1.1), (1.36, .9, .55), (1.22, .87, .38)], "bc7a57", 28, shade=fired)
    m.turn(O, [(1.18, .89, .8), (1.27, .72), (1.31, .4, 1.1), (1.33, .1, 1.15)], "5c3f35", 18)
    for i in range(16):
        a, r = i * 2.4, .76 * sqrt((i + .5) / 16)
        m.ball((r * cos(a), 1.3 + rng.uniform(-.02, .03), r * sin(a)),
               (rng.uniform(.07, .14), rng.uniform(.04, .08), rng.uniform(.07, .13)),
               rng.choice(("6b4a3a", "4f352c", "7a563f")), 7)
    m.save_as("pot")


def posies():
    """What grows in a small pot: a mound of leaves and a few open blooms, for a pot of radius one."""
    for seed, (name, color, petals) in enumerate((("cream", "fff0d0", 8), ("red", "e4533f", 5),
                                                  ("lilac", "c98ad0", 6), ("orange", "f08a50", 9),
                                                  ("gold", "ffb934", 11), ("pink", "ee8279", 5))):
        m, rng = Art(), Random(seed + 30)
        soil = 1.28
        for i in range(17):
            a = i * 2.4
            out = (cos(a), rng.uniform(.2, 1.3), sin(a))
            base = (cos(a) * .34, soil + rng.uniform(0, .5), sin(a) * .34)
            m.pipe([(cos(a) * .2, soil - .05, sin(a) * .2), base], .035, "5f7d34", 4)
            size = rng.uniform(.72, 1.02)
            m.leaf(base, out, (-cos(a) * .4, 1, -sin(a) * .4), size, size * .62,
                   rng.choice((LEAF_DEEP, LEAF, LEAF_NEW)), cup=.4, droop=.3, rows=5, veins=3)
        for i in range(8):
            a = i * 2.4 + .7
            r = sqrt((i + .35) / 8)
            top = (cos(a) * r, soil + 1.62 - .55 * r * r + rng.uniform(-.1, .18), sin(a) * r)
            m.pipe([(cos(a) * r * .25, soil, sin(a) * r * .25),
                    (cos(a) * r * .75, soil + .9, sin(a) * r * .75), top], .032, "5f7d34", 4)
            face = (cos(a) * r * .8, 1, sin(a) * r * .8 + .35)
            m.bloom(top, face, rng.uniform(.4, .52), color, petals, rng.random() * tau,
                    "c8742a" if name == "gold" else "f2b63c", rng)
        m.save_as("bloom_" + name)


def taro():
    """Broad heart-shaped leaves on arching stalks, for the big pot at the lookout."""
    m = Art()
    soil = (0, .37, 0)
    # Each leaf: compass angle, height and reach of the stalk, blade length.
    for a, high, reach, size, color in ((.3, 1.2, .22, .5, "6f9c46"), (2.0, 1.0, .32, .48, "5a8a3e"),
                                        (3.6, .86, .34, .44, "7fa653"), (5.0, 1.08, .28, .48, "679443"),
                                        (1.2, .66, .34, .39, "4f7f3c"), (4.3, .56, .32, .35, "86ad55"),
                                        (2.8, 1.34, .1, .4, "8fb65a")):
        flat = (cos(a), 0, sin(a))
        top = add(soil, mul(flat, reach), (0, high - .37, 0))
        bend = add(soil, mul(flat, reach * .25), (0, (high - .37) * .85, 0))
        root = add(soil, mul(flat, .05), (0, -.03, 0))
        path = [bezier(root, bend, top, i / 9) for i in range(10)]
        m.pipe(path, .023, "7d9c42", 7, taper=lambda t: 1 - .55 * t)
        way = add(flat, (0, -.55, 0))
        face = add(Y, mul(flat, .5))
        m.leaf(add(top, mul(norm(way), -.02)), way, face, size, size * .86, color, cup=.22, droop=.14,
               heart=.3, rows=10, vein="b9cc78", ripple=.008)
    # A new leaf still rolled.
    path = [bezier(soil, (-.03, .9, 0), (-.08, 1.12, .05), i / 6) for i in range(7)]
    m.pipe(path, .016, "8fae4c", 7)
    m.turn(path[-1], [(0, .016, .8), (.08, .034), (.18, .022, 1.15), (.27, .003, 1.25)], "a9c064", 10,
           (-.15, 1, .1))
    m.save_as("taro")


def seedling():
    """A thumb pot with a pair of seed leaves, at its real size on a shelf."""
    m = Art()
    m.turn(O, [(0, .078, .72), (.012, .1, .95), (.19, .128), (.2, .147, 1.1), (.232, .147, 1.15),
               (.238, .128, 1.1), (.21, .116, .5)], "bc7a57", 20)
    m.turn(O, [(.2, .118), (.222, .07, 1.1), (.226, .01)], "5c3f35", 14)
    m.pipe([(0, .21, 0), (.006, .28, 0), (0, .33, 0)], .008, "8aa648", 6)
    for s in (-1, 1):
        m.leaf((0, .325, 0), (s, .35, .15 * s), (0, 1, .5), .11, .072, "7fa653", cup=.3, droop=.12)
    m.leaf((0, .33, 0), (.1, 1, .2), Z, .07, .04, "a9b665", cup=.5, droop=-.05)
    m.save_as("seedling")


# Lanterns, windows and wall pieces -----------------------------------------

def lantern():
    """A hanging lantern. Heights are the room's, under a ceiling at 3.25."""
    m = Art()
    m.turn((0, 3.19, 0), [(0, .03), (.012, .075), (.04, .11, 1.1), (.075, .1, .8)], IRON, 20)
    # Alternating chain links.
    for i in range(6):
        y = 3.175 - i * .062
        ring = [((cos(tau * k / 12) * .022, y + sin(tau * k / 12) * .042, 0) if i % 2 else
                 (0, y + sin(tau * k / 12) * .042, cos(tau * k / 12) * .022)) for k in range(12)]
        m.pipe(ring, .0085, IRON, 6, closed=True)

    # A flared hood with a scalloped eave.
    def scallop(t, h):
        return 1.15 if cos(6 * t) > .6 else 1.0
    m.turn((0, 2.66, 0), [(0, .27, .7), (.008, .315, 1.25), (.03, .3, 1.1), (.06, .225), (.105, .14, .9),
                          (.14, .085), (.15, .1, 1.2), (.17, .06), (.185, .03), (.2, .042, 1.2), (.215, .012)],
           IRON, 24, shade=scallop)
    m.turn((0, 2.63, 0), [(0, .2, .8), (.02, .215, 1.2), (.045, .2, .7)], "8a6a45", 6)
    for i in range(6):
        a, b = tau * i / 6, tau * (i + 1) / 6
        flat, other = (cos(a), 0, sin(a)), (cos(b), 0, sin(b))
        top, mid, low = add(mul(flat, .192), (0, 2.65, 0)), add(mul(flat, .2), (0, 2.45, 0)), \
            add(mul(flat, .128), (0, 2.29, 0))
        m.pipe([bezier(top, mid, low, k / 6) for k in range(7)], .014, IRON, 6)
        # A pointed arch in each pane.
        m.pipe([add(mul(flat, .183), (0, 2.54, 0)), add(mul(add(flat, other), .094), (0, 2.62, 0)),
                add(mul(other, .183), (0, 2.54, 0))], .007, IRON, 5)
    m.turn((0, 2.245, 0), [(0, .06, .8), (.012, .135), (.035, .15, 1.2), (.055, .135, .8)], IRON, 6)
    m.turn((0, 2.17, 0), [(0, .008), (.02, .036, 1.15), (.045, .018), (.06, .045), (.075, .05)], BRASS, 14)
    m.tag(0, METAL)
    m.save_as("lantern")
    glass = Art()
    glass.turn((0, 2.29, 0), [(0, .112, .85), (.08, .148), (.19, .17, 1.05), (.36, .178)], "ffe9b8", 6)
    glass.save_as("lantern_glass")


def porthole():
    """The round side window: a turned oak ring, pegged, with curved bars and a bracketed sill."""
    m = Art()
    # Swept around the opening: (radius, depth, shade).
    profile = ((.66, -.04, .7), (.675, .05, .85), (.655, .1, 1.0), (.62, .115, 1.1), (.59, .095, .7),
               (.565, .125, 1.05), (.535, .135, 1.18), (.515, .115, .95), (.51, .02, .6), (.53, -.04, .5))
    n = 56
    tone = lin(WOOD)
    rings = []
    for i in range(n):
        a = tau * i / n
        grain = 1 + .08 * sin(a * 17) * sin(a * 5 + 1) - (.18 if i % 14 == 7 else 0)
        rings.append([m.point((r * cos(a), r * sin(a), z), mul(tone, k * grain)) for r, z, k in profile])
    m.loft(rings, closed=True)
    for i in range(8):
        a = tau * (i + .5) / 8
        m.ball((.615 * cos(a), .615 * sin(a), .118), (.022, .022, .014), HONEY, 9)
    for upright in (False, True):
        path = []
        for i in range(13):
            t = -.53 + 1.06 * i / 12
            z = .105 + .012 * sin(pi * i / 12)
            path.append((0, t, z) if upright else (t, 0, z))
        m.pipe(path, .026, HONEY, 8)
    m.turn((0, 0, .112), [(0, .075), (.02, .07, 1.1), (.036, .042, 1.2)], HONEY, 16, Z)
    m.box((0, -.655, .1), (1.52, .09, .34), HONEY, .03)
    m.box((0, -.72, .08), (1.4, .055, .27), WOOD, .018)
    for s in (-1, 1):
        for y, depth in ((-.775, .2), (-.835, .13), (-.89, .065)):
            m.box((s * .53, y, depth / 2 - .05), (.09, .07, depth), WOOD, .022)
    m.save_as("porthole")


def shutter_window():
    """The coastal house's square window with louvred shutters, casing and a drip cap."""
    m, rng = Art(), Random(8)
    cream, blue, light = "fff0cf", "5f8a9e", "7fa6b6"
    for s in (-1, 1):
        m.box((s * .69, .01, .06), (.095, 1.46, .11), cream, .025)
        m.box((0, s * .675, .065), (1.47, .095, .12), cream, .025)
    m.box((0, 0, .06), (.05, 1.32, .06), cream, .014)
    m.box((0, 0, .06), (1.32, .05, .06), cream, .014)
    for s in (-1, 1):
        m.box((s * .33, 0, .045), (.024, 1.3, .035), cream, .008)
    # Drip cap with a scalloped valance under it.
    m.box((0, .815, .1), (1.72, .07, .24), HONEY, .022)
    m.box((0, .755, .075), (1.56, .06, .15), WOOD, .018)
    for i in range(9):
        x = -.64 + i * .16
        m.turn((x, .725, .12), [(-.022, .068), (0, .072, 1.1), (.022, .066)], light if i % 2 else blue, 16, Z)
    m.box((0, -.745, .12), (1.7, .085, .31), HONEY, .028)
    m.box((0, -.815, .085), (1.52, .07, .2), WOOD, .022)
    for s in (-1, 1):
        m.box((s * .6, -.9, .06), (.09, .12, .14), WOOD, .028)
        centre = s * .955
        for t in (-1, 1):
            m.box((centre + t * .19, 0, .1), (.07, 1.44, .075), blue, .022)
        for y, high in ((.68, .1), (0, .085), (-.68, .11)):
            m.box((centre, y, .1), (.33, high, .07), blue, .022)
        for y0 in (.055, -.615):
            for k in range(6):
                y = y0 + .047 + k * .097
                tilt = -.5
                basis = (X, (0, cos(tilt), sin(tilt)), (0, -sin(tilt), cos(tilt)))
                m.box((centre + rng.uniform(-.004, .004), y, .098), (.32, .085, .022),
                      light if k % 3 else "8db1bd", .009, basis)
        for y in (.46, -.46):
            m.box((s * .83, y, .147), (.18, .04, .014), IRON, .006)
            for x in (.77, .84, .89):
                m.ball((s * x, y, .158), (.011, .011, .008), BRASS, 7)
            m.turn((s * .75, y - .04, .12), [(0, .016), (.04, .02, 1.2), (.08, .016)], IRON, 10)
    m.save_as("shutter_window")


def barometer():
    """A carved and brass-bound dial reading from storm on the left to fair on the right."""
    m = Art()
    m.turn(O, [(-.04, .84, .6), (.04, .85, .9), (.09, .83, 1.05), (.1, .78, .8)], WOOD, 56, Z,
           shade=lambda t, h: 1 + .08 * sin(t * 13) * sin(t * 4))
    for i in range(20):
        a = tau * (i + .5) / 20
        m.ball((.81 * cos(a), .81 * sin(a), .07), (.085, .085, .06), WOOD, 10, 1.05)
    m.pipe(circle(.765, .11, 56), .032, HONEY, 8, closed=True)
    frame, m = m, Art()
    first = len(m.points)
    m.turn(O, [(.09, .735, .6), (.15, .745), (.18, .715, 1.2), (.185, .68, 1.1), (.15, .65, .6)], BRASS, 56, Z)
    m.tag(first, METAL)
    m.turn(O, [(.1, .665, .86), (.158, .652, .93), (.163, .5, 1.0), (.168, .02, 1.04)], CREAM, 56, Z)
    m.pipe(circle(.425, .166, 48), .006, BRASS, 5, closed=True)

    def spoke(a, inner, outer, width, color):
        way, side = (cos(a), sin(a), 0), (-sin(a), cos(a), 0)
        reach = (inner + outer) / 2
        m.box((way[0] * reach, way[1] * reach, .172), (width, outer - inner, .016), color, .007, (side, way, Z))

    for i in range(33):
        a = pi / 2 - (-120 + 7.5 * i) * pi / 180
        if i % 4 == 0:
            spoke(a, .48, .625, .028, INK)
        else:
            spoke(a, .57, .625, .011, "6a6a70")

    # Painted weather around the dial: storm cloud, rain, fair cloud and sun.
    def cloud(x, y, color):
        for dx, dy, r in ((-.05, 0, .045), (0, .024, .06), (.055, 0, .043)):
            m.ball((x + dx, y + dy, .17), (r, r * .85, .016), color, 12)

    def drop(x, y):
        m.ball((x, y, .172), (.016, .022, .012), "5f8a9e", 8)
        m.turn((x, y + .012, .172), [(0, .012), (.025, .002)], "5f8a9e", 8)

    cloud(-.29, -.02, "7b8296")
    for x in (-.34, -.29, -.23):
        drop(x, -.11)
    cloud(-.14, .26, "c9b9a4")
    drop(-.14, .17)
    for i in range(10):
        a = tau * i / 10
        way, side = (cos(a), sin(a), 0), (-sin(a), cos(a), 0)
        m.box((.27 + cos(a) * .092, .09 + sin(a) * .092, .17), (.022, .055, .014), "e8a63c", .006, (side, way, Z))
    m.turn((.27, .09, .163), [(0, .062), (.02, .055, 1.1), (.028, .03, 1.2)], "f2c45a", 20, Z)
    m.bloom((0, -.34, .17), Z, .09, "e98a70", 6)
    for s in (-1, 1):
        m.leaf((s * .06, -.36, .17), (s, -.25, 0), Z, .14, .065, LEAF, cup=.1, droop=0)
    # The hand, with a leaf-shaped point and a curled tail.
    a = pi / 2 - 42 * pi / 180
    way, side = (cos(a), sin(a), 0), (-sin(a), cos(a), 0)
    m.box((way[0] * .19, way[1] * .19, .21), (.03, .46, .022), RUST, .009, (side, way, Z))
    m.turn((way[0] * .4, way[1] * .4, .21), [(-.02, .012), (.03, .052), (.09, .034), (.17, .003, 1.2)], RUST, 4, way)
    tail = mul(way, -.16)
    m.pipe([(tail[0] + cos(tau * k / 12) * .042, tail[1] + sin(tau * k / 12) * .042, .21) for k in range(12)],
           .013, RUST, 6, closed=True)
    first = len(m.points)
    m.turn((0, 0, .18), [(0, .085), (.04, .08, 1.1), (.065, .05, 1.25), (.085, .018, 1.3)], BRASS_LIT, 24, Z)
    m.tag(first, METAL)
    # A hanging loop and a sprig of oak leaves along the top.
    frame.pipe([(cos(pi * k / 8) * .09, .84 + sin(pi * k / 8) * .1, .02) for k in range(9)], .022, BRASS, 7)
    for s in (-1, 1):
        for k in range(3):
            a = pi / 2 - s * (.16 + k * .2)
            frame.leaf((.8 * cos(a), .8 * sin(a), .14), (s * sin(a), -s * cos(a), 0), Z, .2, .1,
                   "7d9c48" if k % 2 else "5e8440", cup=.2, droop=0, veins=3)
    m.save_as("barometer_face")
    frame.save_as("barometer")


def telescope():
    """A brass glass on a turned tripod. The origin is the pivot, 1.13 above the floor."""
    m = Art()
    axis = unit((-1.4, .69, 1.05))
    navy = "3d5470"
    first = len(m.points)
    # Draw tubes stepping down towards the eyepiece.
    m.turn(O, [(-.64, .062, .7), (-.62, .07), (-.36, .072), (-.35, .082, 1.2), (-.32, .084)], BRASS, 28, axis)
    m.turn(O, [(-.32, .098, .8), (-.3, .106, 1.2), (-.27, .1), (-.06, .108), (-.04, .12, 1.2), (-.01, .118)],
           BRASS, 28, axis)
    m.turn(O, [(.5, .19, .8), (.53, .212, 1.15), (.6, .205), (.69, .214), (.72, .222, 1.25), (.745, .21),
               (.75, .185, .8), (.7, .172, .45)], BRASS, 32, axis)
    for h, r in ((.02, .15), (.47, .178)):
        m.turn(O, [(h - .035, r, .7), (h - .018, r + .022, 1.2), (h + .018, r + .022, 1.1), (h + .035, r, .8)],
               BRASS, 32, axis)
    m.turn(O, [(-.735, .048, .7), (-.72, .06, 1.2), (-.66, .058), (-.64, .066, 1.2), (-.62, .05)],
           BRASS, 24, axis)
    m.tag(first, METAL)
    # Stitched leather barrel.
    m.turn(O, [(-.01, .132, .8), (.0, .14), (.24, .157, 1.05), (.47, .174), (.485, .168, .8)], navy, 32, axis)
    side = norm(cross(axis, Y))
    up = norm(cross(side, axis))
    for i in range(12):
        h = .05 + i * .035
        r = .141 + (.174 - .141) * (h / .47)
        m.ball(add(mul(axis, h), mul(up, r)), (.008, .008, .008), "f2d397", 6)
    for end, r in ((.71, .17), (-.73, .045)):
        m.turn(mul(axis, end), [(0, r), (.012, r * .8, 1.25), (.022, r * .45, 1.7), (.026, r * .1, 2.0)],
               "2d4a66", 24, axis if end > 0 else mul(axis, -1))
    m.ball(add(mul(axis, .737), mul(up, .07), mul(side, .05)), (.02, .028, .012), "e8f4ff", 8)
    # Yoke, pivot knobs and head.
    first = len(m.points)
    for s in (-1, 1):
        m.pipe([add(mul(side, s * .05), (0, -.2, 0)), add(mul(side, s * .165), (0, -.13, 0)),
                mul(side, s * .175)], .022, BRASS, 8)
        m.turn(mul(side, s * .15), [(0, .04), (.035, .048, 1.2), (.05, .028, 1.3)], BRASS_LIT, 14, mul(side, s))
    m.tag(first, METAL)
    m.turn((0, -.31, 0), [(0, .045, .7), (.02, .09), (.07, .095, 1.15), (.1, .06), (.13, .05, 1.2)], WOOD, 20)
    for i in range(3):
        a = tau * i / 3
        foot = (cos(a) * .53, -1.13, sin(a) * .53)
        top = (cos(a) * .045, -.27, sin(a) * .045)
        way = sub(foot, top)
        far = length(way)
        m.turn(top, [(0, .044), (.06, .052, 1.15), (.1, .038), (far * .55, .048, 1.05), (far * .86, .03),
                     (far * .9, .042, 1.2), (far - .015, .022, .8)], WOOD, 14, way)
        first = len(m.points)
        m.turn(top, [(far * .9, .04), (far * .92, .045, 1.2), (far - .02, .033)], BRASS, 14, way)
        m.tag(first, METAL)
        m.pipe([mix(top, foot, .55), (0, -.82, 0)], .014, WOOD, 8)
    m.turn((0, -.86, 0), [(0, .04), (.04, .065, 1.15), (.08, .04)], HONEY, 16)
    m.save_as("telescope")


def book(m, at, wide, high, deep, color, band, facing, rng, lean=0.0):
    """A cloth-bound book standing on its end, spine towards facing (+1 or -1 along Z)."""
    up = (sin(lean), cos(lean), 0)
    right = (cos(lean), -sin(lean), 0)
    basis = (right, up, Z)

    def put(x, y, z, size, tone, r):
        m.box(add(at, mul(right, x), mul(up, y), (0, 0, z * facing)), size, tone, r, basis)

    board = .022
    for s in (-1, 1):
        put(s * (wide / 2 - board / 2), high / 2, 0, (board, high, deep), color, .009)
    put(0, high / 2, -.008, (wide - board * 1.6, high - .034, deep - .03), "f4e6c4", .006)
    for k in range(5):
        put(-wide * .3 + k * wide * .15, high - .017, -.012, (.003, .004, deep - .06), "c9b48a", .0015)
    # A rounded spine with raised bands and a paper label.
    put(0, high / 2, deep / 2 - .03, (wide, high, .062), color, .03)
    for y in (high * .14, high * .8):
        put(0, y, deep / 2 + .001, (wide * .9, .026, .012), band, .006)
    put(0, high * .57, deep / 2 + .001, (wide * .62, high * .22, .01), "f2dfb0", .005)
    for k in range(2):
        put(0, high * (.6 - .07 * k), deep / 2 + .008, (wide * (.4 - .1 * k), .012, .004), "7a5638", .0018)
    if rng.random() > .5:
        m.pipe([add(at, mul(right, .01), mul(up, high - .02), (0, 0, facing * (deep / 2 - .09))),
                add(at, mul(right, .02), mul(up, high + .008), (0, 0, facing * (deep / 2 - .02))),
                add(at, mul(right, .03), mul(up, high - .09), (0, 0, facing * (deep / 2 + .02)))],
               .009, "c8473a", 6)


def books():
    accent, trim, blue = "80566a", "5f7f9e", "527898"
    m, rng = Art(), Random(19)
    x = -.57
    for wide, high, lean, color in ((.19, .44, 0, blue), (.16, .5, 0, accent), (.2, .47, 0, "b78253"),
                                    (.15, .58, 0, trim), (.21, .53, 0, "4f5f74"), (.14, .42, .27, "a8553c")):
        gap = .08 if lean else 0
        book(m, (x + wide / 2 + gap, 0, 0), wide, high, rng.uniform(.33, .36), color, BRASS, -1, rng, lean)
        x += wide + .012 + gap
    m.save_as("books_row")
    # A stack lying flat, each a little askew.
    m, rng = Art(), Random(23)
    y = 0.0
    for i, color in enumerate((blue, accent, "c08e5a")):
        high, wide, deep = .135 - .008 * i, .64 - .05 * i, .47 - .025 * i
        a = (.05, -.09, .12)[i]
        u, w = (cos(a), 0, -sin(a)), (sin(a), 0, cos(a))
        centre = (.03 * i, y + high / 2, 0)

        def put(px, py, pz, size, tone, r):
            m.box(add(centre, mul(u, px), (0, py, 0), mul(w, pz)), size, tone, r, (u, Y, w))

        for s in (-1, 1):
            put(0, s * (high / 2 - .012), 0, (wide, .024, deep), color, .01)
        put(.012, 0, -.006, (wide - .03, high - .04, deep - .034), "f4e6c4", .006)
        for k in (-1, 0, 1):
            put(.012, k * .018, deep / 2 - .022, (wide - .05, .003, .004), "c9b48a", .0012)
        put(-wide / 2 + .03, 0, 0, (.064, high, deep), color, .03)
        for px in (-wide * .3, wide * .3):
            put(px, 0, deep / 2 - .012, (.02, high * .2, .004), BRASS, .0018)
        put(-wide / 2 - .001, 0, 0, (.01, high * .4, deep * .55), "f2dfb0", .004)
        y += high
    m.pipe([(.12, y - .06, .1), (.14, y + .002, .14), (.19, y - .002, .24), (.2, y - .12, .26)], .011, RUST, 6)
    m.save_as("books_stack")


# Kitchen, seed room and workshop -------------------------------------------

def plate():
    """A glazed plate of radius one, facing +Z, with a painted flower and a scalloped rim."""
    m = Art()
    m.turn(O, [(-.1, .55, .7), (-.04, .9, .85), (.04, 1.0), (.14, .97, 1.15), (.15, .9, 1.05), (.08, .76, .82),
               (.065, .7, .95), (.07, .02)], "fbeccb", 48, Z, shade=lambda t, h: 1 + (.04 if cos(16 * t) > 0 else -.02))
    m.pipe(circle(.835, .14, 64, wobble=.022, waves=18), .026, "6d7a45", 6, closed=True)
    m.pipe(circle(.68, .085, 48), .012, "6d7a45", 5, closed=True)
    for i in range(8):
        a = tau * i / 8
        way = (cos(a), sin(a), 0)
        m.petal((way[0] * .1, way[1] * .1, .09), way, Z, .48, .26, "b4503a", cup=.14, curl=0, heart_color="d98a4a")
        b = a + tau / 16
        m.leaf((cos(b) * .2, sin(b) * .2, .083), (cos(b), sin(b), 0), Z, .34, .13, "6d8a45", cup=.08, droop=0)
    m.turn((0, 0, .08), [(0, .15), (.05, .13, 1.1), (.08, .06, 1.2)], "e3ab4b", 20, Z)
    for i in range(8):
        a = tau * (i + .5) / 8
        m.ball((cos(a) * .76, sin(a) * .76, .09), (.035, .035, .02), "d99a3e", 7)
    m.save_as("plate")


def packets():
    for name, color, petals in (("rose", "d57168", 5), ("blue", "527898", 6), ("rust", "b94e38", 9),
                                ("leaf", "688444", 7)):
        m, rng = Art(), Random(petals)
        paper = "f6e2b4"
        # A plump paper envelope with a crimped top and bottom.
        cols, rows = 10, 12
        sheet = []
        for j in range(rows + 1):
            v = j / rows
            row = []
            for i in range(cols + 1):
                u = i / cols - .5
                puff = .03 * sqrt(max(0, 1 - (2 * u) ** 2)) * sin(pi * min(1, max(0, (v - .08) / .84)))
                crimp = .008 * (i % 2) if j in (0, 1, rows - 1, rows) else 0
                edge = .007 * (i % 2) if j in (0, rows) else 0
                tone = mix(lin(paper), lin("d8b985"), .5 if j in (1, rows - 1) else 0)
                if v > .8:
                    tone = lin(color)
                row.append(m.point((u * .31 * (1 + .015 * sin(v * 9)), (v - .5) * .44 + edge,
                                    .004 + puff + crimp), tone))
            sheet.append(row)
        m.grid(sheet, Z)
        m.box((0, 0, -.012), (.31, .43, .028), "e6cc98", .008)
        m.pipe([(0, -.14, .038), (.012, -.07, .045), (0, .01, .05)], .007, LEAF, 6)
        for s in (-1, 1):
            m.leaf((.004, -.09 + .012 * s, .044), (s, .45, 0), Z, .08, .042, LEAF, cup=.1, droop=0)
        m.bloom((0, .035, .046), Z, .078, color, petals, .2, rng=rng)
        m.pipe([(-.13, -.17, .014), (.13, -.17, .014)], .004, "b08a58", 4)
        m.pipe([(-.12, .135, .02), (.12, .135, .02)], .004, "f6e2b4", 4)
        m.save_as("packet_" + name)


def seed_drawers():
    """Twenty small drawers, each with a brass pull and a paper label, in the room's frame."""
    m, rng = Art(), Random(2)
    for row in range(5):
        for col in range(4):
            x, y, z = 1.98 + col * .435, .24 + row * .39, -2.038
            front = "b78253" if (row + col) % 3 else "7f9f5a"
            m.box((x, y, z + .018), (.405, .352, .09), WOOD, .016)
            m.box((x, y, z + .055), (.372, .318, .05), front, .022)
            first = len(m.points)
            m.box((x, y + .08, z + .084), (.232, .085, .014), BRASS, .006)
            m.tag(first, METAL)
            m.box((x, y + .08, z + .093), (.2, .058, .01), "f8e8c0", .004)
            for k in range(2):
                m.box((x + rng.uniform(-.01, .01), y + .092 - k * .022, z + .1),
                      (rng.uniform(.07, .14), .008, .003), "6a5546", .0012)
            first = len(m.points)
            m.turn((x, y - .055, z + .078), [(0, .045), (.012, .034, 1.15), (.03, .02, .9), (.048, .042, 1.2),
                                             (.064, .03, 1.3), (.07, .008, 1.3)], BRASS, 18, Z)
            m.tag(first, METAL)
    m.save_as("seed_drawers")


def apples():
    m, rng = Art(), Random(9)
    for i in range(9):
        a = i * 2.4
        reach = .21 if i < 6 else .095
        x, z = cos(a) * reach, sin(a) * reach
        y = .15 if i >= 6 else 0.0
        color = rng.choice(("e8755c", "ea8064", "df6852", "e57058"))
        r = .112
        phase = rng.random() * 6
        warm = lin("ffcf72")
        first = len(m.points)
        m.turn((x, y, z), [(-r * .88, r * .16, .7), (-r * .96, r * .34, .74), (-r * .92, r * .6, .82), (-r * .68, r * .87, .92), (-r * .36, r * 1.0), (-r * .1, r * 1.05),
                           (r * .2, r * 1.05, 1.04),
                           (r * .5, r * .97, 1.08), (r * .74, r * .82, 1.13), (r * .89, r * .6, 1.15), (r * .92, r * .38, 1.08), (r * .84, r * .2, .9),
                           (r * .72, r * .06, .6)], color, 34,
               (rng.uniform(-.2, .2), 1, rng.uniform(-.2, .2)),
               shade=lambda t, h: 1 + .1 * sin(t * 3 + phase) + .06 * sin(t * 9 + h * 40))
        # A golden blush with fine streaks, on the side that hung in the sun.
        for k in range(first, len(m.points)):
            u, v, w = sub(m.points[k], (x, y, z))
            turn = atan2(w, u)
            pale = .5 * max(0, cos(turn - phase)) ** 3 * max(0, 1 - abs(v / r - .1)) + .3 * max(0, sin(turn * 11 + 2 * sin(turn * 3))) ** 3 * max(0, v / r)
            m.colors[k] = mix(m.colors[k], warm, min(.34, .6 * pale))
        m.pipe([(x, y + .07, z), (x + .008, y + .12, z), (x + .022, y + .15, z)], .009, "8f6844", 9)
        if i % 2 == 0:
            m.leaf((x + .01, y + .12, z), (cos(a), .2, sin(a)), Y, .12, .065, "739538", cup=.3, droop=.15)
    m.save_as("apples")


def stool():
    """A three-legged milking stool with a tufted, piped cushion."""
    m = Art()
    for i in range(3):
        a = tau * i / 3 + .5
        top, foot = (cos(a) * .15, .39, sin(a) * .15), (cos(a) * .25, 0, sin(a) * .25)
        way = sub(foot, top)
        far = length(way)
        m.turn(top, [(0, .052), (far * .2, .06, 1.1), (far * .28, .042), (far * .7, .058, 1.1), (far * .9, .038),
                     (far - .02, .046, 1.1), (far - .004, .032, .7)], WOOD, 14, way)
    for i in range(3):
        a, b = tau * i / 3 + .5, tau * (i + 1) / 3 + .5
        m.pipe([(cos(a) * .215, .14, sin(a) * .215), (cos(b) * .215, .14, sin(b) * .215)], .018, HONEY, 8)
    m.turn(O, [(.36, .24, .7), (.38, .315, .9), (.415, .34, 1.1), (.445, .335, 1.15), (.455, .3, .9)],
           "b78253", 40)
    m.turn(O, [(.45, .3, .75), (.485, .315), (.52, .28, 1.08), (.545, .17, 1.12), (.548, .06, 1.0), (.535, .02, .8)],
           "6d7a45", 40, shade=lambda t, h: 1 - (.1 if cos(t * 8) > .8 and h > .49 else 0))
    m.pipe(flat_circle(.304, .457, 48), .016, "f2dfb0", 7, closed=True)
    m.ball((0, .543, 0), (.04, .018, .04), "e3ab4b", 14)
    m.save_as("stool")


def desk_leg():
    """A turned table leg one metre tall, scaled to the height of each desk."""
    m = Art()
    m.turn(O, [(0, .058, .7), (.02, .074), (.08, .08, 1.1), (.11, .052, .8), (.16, .07, 1.05), (.22, .058),
               (.42, .082, 1.1), (.56, .07), (.72, .056), (.76, .086, 1.15), (.8, .06, .8), (.84, .094),
               (1.0, .094)], WOOD, 20, shade=lambda t, h: 1 + .06 * sin(t * 5 + h * 9))
    m.save_as("desk_leg")


def teapot():
    """A round blue-grey pot with a swan spout, a looped handle and a glazed band. Origin at its belly."""
    m = Art()
    glaze = "7493a6"
    m.turn(O, [(-.245, .15, .6), (-.225, .19, .85), (-.17, .262), (-.05, .3, 1.05), (.06, .286, 1.1),
               (.15, .235, 1.12), (.195, .19, 1.15), (.212, .2, .9)], glaze, 40,
           shade=lambda t, h: 1 + .05 * sin(t * 3 + h * 30))
    m.turn(O, [(-.265, .15, .8), (-.245, .17, 1.1), (-.23, .15, .9)], glaze, 32)
    m.pipe(flat_circle(.3, -.035, 48), .009, "f2dfb0", 6, closed=True)
    for i in range(9):
        a = tau * i / 9
        m.bloom((cos(a) * .301, .035, sin(a) * .301), (cos(a), .2, sin(a)), .045, "f6e2b4", 5)
    m.turn(O, [(.195, .2, .8), (.23, .205, 1.2), (.245, .16), (.29, .08, 1.1), (.3, .045), (.315, .03, .7),
               (.335, .062), (.36, .058, 1.15), (.385, .02, 1.25)], glaze, 32)
    m.pipe(flat_circle(.2, .215), .011, BRASS, 6, closed=True)
    path = [bezier((.24, -.08, 0), (.45, -.06, 0), (.4, .11, 0), i / 8) for i in range(9)]
    path += [bezier((.4, .11, 0), (.385, .17, 0), (.47, .19, 0), i / 4) for i in range(1, 5)]
    m.pipe(path, .07, glaze, 14, taper=lambda t: 1 - .6 * t)
    handle = [bezier((-.235, .14, 0), (-.5, .2, 0), (-.45, -.02, 0), i / 8) for i in range(9)]
    handle += [bezier((-.45, -.02, 0), (-.42, -.15, 0), (-.26, -.12, 0), i / 6) for i in range(1, 7)]
    m.pipe(handle, .032, "a8774a", 10)
    for p in (handle[0], handle[-1]):
        m.ball(p, (.045, .045, .045), glaze, 10)
    m.save_as("teapot")


def letter():
    """A folded note with a wax seal, resting on an oak stand. Origin as the old letter stand."""
    m = Art()
    m.box((0, -.172, 0), (.58, .05, .26), WOOD, .016)
    m.box((0, -.142, .085), (.5, .03, .035), HONEY, .012)
    tilt = -22 * pi / 180
    up, out = (0, cos(tilt), sin(tilt)), (0, -sin(tilt), cos(tilt))
    basis = (X, up, out)

    def pos(x, y, z):
        return add(mul(X, x), mul(up, y), mul(out, z))

    m.box(pos(0, 0, -.01), (.52, .37, .04), HONEY, .018, basis)
    cols, rows = 12, 10
    sheet = []
    for j in range(rows + 1):
        v = j / rows - .5
        row = []
        for i in range(cols + 1):
            u = i / cols - .5
            curl = .7 * max(0, u - .3) * max(0, v - .2)
            wave = .003 * sin(u * 11) * sin(v * 7)
            tone = mix(lin("fdf0cc"), lin("e8cf9a"), min(1, (2 * max(abs(u), abs(v))) ** 4))
            row.append(m.point(pos(u * .46, v * .32 + .004 * sin(u * 23), .016 + wave + curl), tone))
        sheet.append(row)
    m.grid(sheet, out)
    rng = Random(4)
    for k in range(4):
        x = -.17
        while x < .15 - k * .03:
            wide = rng.uniform(.025, .06)
            m.box(pos(x + wide / 2, .09 - k * .045, .022), (wide, .01, .003), INK, .0012, basis)
            x += wide + .014
    for s in (-1, 1):
        m.pipe([pos(.135, -.075, .025), pos(.135 + s * .028, -.125, .024), pos(.135 + s * .045, -.165, .022)],
               .011, "8f3a30", 6)
    m.turn(pos(.135, -.075, .018), [(0, .056), (.014, .052, 1.1), (.022, .038, .8), (.026, .03, 1.15)],
           RUST, 20, out, shade=lambda t, h: 1 + .12 * sin(t * 5))
    m.bloom(pos(.135, -.075, .045), out, .022, "d9654c", 5)
    m.save_as("letter")


def bowl():
    """A footed supper bowl of broth with a wooden spoon. Origin on the table."""
    m = Art()
    m.turn(O, [(0, .09, .7), (.015, .11, .95), (.03, .1, .75), (.07, .16), (.115, .188, 1.08), (.128, .19, 1.2),
               (.13, .17, 1.05), (.1, .148, .6)], "f4e2bb", 32)
    m.pipe(flat_circle(.174, .092), .009, "b4503a", 6, closed=True)
    m.turn(O, [(.095, .15, .85), (.107, .1, 1.05), (.11, .02, 1.1)], "c8742a", 24)
    for i, color in enumerate(("e4533f", "7fa653", "f2c45a", "7fa653", "e4533f")):
        a = i * 2.4
        m.ball((cos(a) * .07, .11, sin(a) * .07), (.028, .012, .024), color, 8)
    m.pipe([(.02, .1, .02), (.13, .15, .09), (.23, .185, .15)], .016, HONEY, 8, taper=lambda t: 1.2 - .5 * t)
    m.ball((.02, .103, .02), (.045, .016, .036), HONEY, 10)
    m.save_as("bowl")


def fittings():
    """Burdock's tool rail, pegged hooks and bench vise, in the room's frame."""
    m = Art()
    m.box((-2.54, 2.284, -2.711), (2.14, .1, .074), HONEY, .022)
    for x in (-3.55, -1.53):
        m.ball((x, 2.284, -2.67), (.03, .03, .02), BRASS, 10)
    for i in range(3):
        for s in (-1, 1):
            x = -3.26 + .71 * i + s * .087
            path = [(x, 2.28, -2.75), (x, 2.27, -2.56), (x, 2.285, -2.47), (x, 2.34, -2.45), (x, 2.385, -2.455)]
            m.pipe(path, .028, WOOD, 10)
            m.ball((x, 2.4, -2.455), (.04, .036, .04), BRASS, 12)
            m.turn((x, 2.28, -2.674), [(0, .052), (.016, .046, 1.2), (.024, .03)], HONEY, 14, Z)
    first = len(m.points)
    for s in (-1, 1):
        z = -1.96 + s * .16
        m.box((-1.3, .9, z), (.46, .2, .11), "59606e", .03)
        m.box((-1.3, 1.02, z), (.5, .07, .125), "737b8a", .02)
    m.turn((-1.3, .91, -2.18), [(0, .045), (.03, .06, 1.2), (.06, .045)], BRASS, 16, Z)
    m.turn((-1.3, .91, -1.8), [(0, .075), (.05, .068, 1.2), (.09, .05), (.16, .046), (.19, .06, 1.2), (.23, .03)],
           BRASS, 20, Z)
    for i in range(9):
        ring = [(-1.3 + cos(tau * k / 12) * .045, .91 + sin(tau * k / 12) * .045, -2.05 + i * .022 + k * .0018)
                for k in range(13)]
        m.pipe(ring, .007, BRASS, 5)
    m.tag(first, METAL)
    a = 28 * pi / 180
    way = (-sin(a), cos(a), 0)
    ends = [add((-1.3, .91, -1.605), mul(way, s * .19)) for s in (-1, 1)]
    m.pipe(ends, .022, HONEY, 10)
    for end in ends:
        m.ball(end, (.036, .036, .036), WOOD, 10)
    m.save_as("fittings")


def pegs():
    """Pairs of rounded dowel heads on the four corner braces, in the room's frame."""
    m = Art()
    for side in (-1, 1):
        for end in (-1, 1):
            for way in (-1, 1):
                at = (side * 3.51 - side * way * .254, 2.72 + way * .27, end * 2.77 - end * .094)
                m.turn(at, [(-.02, .046), (.008, .042, 1.15), (.026, .026, 1.3), (.032, .006, 1.3)], HONEY, 14,
                       (0, 0, -end))
    m.save_as("pegs")


def cloud(m, at, size, seed):
    """One soft skin over a cluster of puffs, scalloped where they meet."""
    rng = Random(seed)
    balls = [((0, 0, 0), size * .68)]
    for i in range(6):
        a = i * tau / 6 + rng.uniform(-.2, .2)
        balls.append(((cos(a) * size * .58, sin(a) * size * .3 + size * .04, rng.uniform(-.05, .05)),
                      size * rng.uniform(.4, .5)))
    n, rows = 40, 22
    rings = []
    tone_high, tone_low = lin("fff6df"), lin("d9cbd2")
    for j in range(rows + 1):
        phi = -pi / 2 + pi * min(max(j / rows, .012), .988)
        ring = []
        for i in range(n):
            d = (cos(phi) * cos(tau * i / n), sin(phi), cos(phi) * sin(tau * i / n))
            reach = 0.0
            for c, r in balls:
                along = dot(c, d)
                inside = along * along - dot(c, c) + r * r
                if inside > 0:
                    reach = max(reach, along + sqrt(inside))
            p = (d[0] * reach, max(d[1] * reach, -size * .42), d[2] * reach * .68)
            t = min(1, max(0, (p[1] / size + .4) / .9))
            ring.append(m.point(add(at, p), mix(tone_low, tone_high, t)))
        rings.append(ring)
    m.loft(rings)


def raincloud():
    """Wren's mobile of three clouds and their drops. Heights are the room's."""
    m = Art()
    for i in range(3):
        x = (i - 1) * .4
        size = .42 if i == 1 else .3
        cloud(m, (x, 2.39 + (.03 if i == 1 else 0), .02 if i == 1 else -.03), size, 7 + i)
        m.pipe([(x, 2.55, 0), (x, 3.25, 0)], .008, "c08e5a", 6)
        m.pipe([(x, 1.6, .02), (x, 2.3, .02)], .007, "c08e5a", 6)
        for y in (1.9 + .04 * i, 2.08 - .03 * i):
            m.ball((x, y, .02), (.022, .026, .022), "e3ab4b", 10)
        drop_y = 1.55 + (.05 if i == 1 else 0)
        m.turn((x, drop_y, .02), [(-.14, .03, .8), (-.12, .066), (-.075, .092), (-.02, .08, 1.08),
                                  (.04, .048, 1.15), (.09, .02, 1.2), (.125, .004, 1.3)], "6f9cc0", 20)
        m.ball((x - .035, drop_y - .055, .095), (.016, .028, .01), "e8f6ff", 8)
    m.save_as("raincloud")


# Rugs -----------------------------------------------------------------------

def braid(m, radius, stretch, width, height, color, y=0.0, stitches=None):
    """One coil of a braided rug: slanted, plump stitches round an oval."""
    n = (stitches or max(18, int(radius * 62))) * 3
    tone = lin(color)
    profile = ((-.52, .0, .66), (-.34, .7, .92), (0, 1.0, 1.08), (.34, .72, .98), (.52, 0, .66))
    rows = []
    for i in range(n):
        pinch = (.55, 1.0, .9)[i % 3]
        row = []
        for across, lift, shade in profile:
            a = tau * (i + across * 2.2) / n
            r = radius + across * width
            row.append(m.point((r * stretch * cos(a), y + height * lift * pinch, r * sin(a)),
                               mul(tone, shade * (.88 + .12 * pinch))))
        rows.append(row)
    for i in range(n):
        m.grid([rows[i], rows[(i + 1) % n]], Y)


def disc(m, radius, stretch, y, color, n=72):
    tone = lin(color)
    hub = m.point((0, y, 0), tone)
    ring = [m.point((radius * stretch * cos(tau * i / n), y, radius * sin(tau * i / n)), tone) for i in range(n)]
    for i in range(n):
        m.tri(hub, ring[i], ring[(i + 1) % n], Y)


def applique(m, angle, start, size, wide, y, color):
    """A stitched felt petal sewn flat on a rug."""
    way, side = (sin(angle), 0, cos(angle)), (cos(angle), 0, -sin(angle))
    n = 12
    rows, edge = [], []
    for j in range(n + 1):
        t = j / n
        spread = wide * .5 * max(0, sin(pi * (.04 + .92 * t))) ** .7 * (.55 + .6 * t)
        at = add(mul(way, start + size * t), (0, y, 0))
        rows.append([m.point(add(at, mul(side, spread)), lin(color, .84)),
                     m.point(add(at, (0, .006 * sin(pi * t), 0)), lin(color, 1.06)),
                     m.point(add(at, mul(side, -spread)), lin(color, .84))])
        edge.append((at, spread))
    m.grid(rows, Y)
    for j in range(1, n):
        at, spread = edge[j]
        for s in (-1, 1):
            p = add(at, mul(side, s * spread * .82), (0, .005, 0))
            m.pipe([add(p, mul(way, -.012)), add(p, mul(way, .012))], .0035, "9a6a3c", 3)


def round_rug(name, accent, trim):
    m = Art()
    disc(m, 1.19, 1.33, .008, accent)
    r = 1.385
    for color in (accent, accent, "ffe1ad", trim, accent):
        braid(m, r, 1.33, .046, .02, color, .008)
        r -= .047
    for k in range(3):
        braid(m, .66 - k * .045, 1.2, .044, .011, ("ffe1ad", trim, "ffe1ad")[k], .008)
    for i in range(8):
        applique(m, tau * i / 8, .17, .45, .24, .022, "ffe9bd")
        applique(m, tau * (i + .5) / 8, .2, .25, .1, .016, trim)
    for k in range(5):
        braid(m, .045 + k * .046, 1.0, .045, .022 - k * .001, "b78253" if k % 2 else "d8a352", .014, 14 + k * 5)
    m.save_as("rug_" + name)


def lookout_rug():
    accent, trim, brass = "80566a", "5f7f9e", "e3ab4b"
    m = Art()
    disc(m, 1.17, 1.0, .012, trim)
    r = 1.342
    for color in (accent, accent, brass, brass, trim):
        braid(m, r, 1.0, .044, .02, color, .008)
        r -= .044
    for i in range(48):
        a = tau * i / 48
        m.pipe([(sin(a - .02) * 1.04, .018, cos(a - .02) * 1.04), (sin(a + .02) * 1.04, .018, cos(a + .02) * 1.04)],
               .005, "ffe1ad", 4)
    for i in range(8):
        applique(m, i * pi / 4, .12, .84 if i % 2 == 0 else .52, .2, .022 if i % 2 == 0 else .026,
                 "ffe9bd" if i % 2 == 0 else brass)
    for i in range(8):
        applique(m, (i + .5) * pi / 4, .18, .24, .09, .017, accent)
    for k in range(4):
        braid(m, .045 + k * .046, 1.0, .045, .022, brass if k % 2 == 0 else "c98a3a", .016, 14 + k * 5)
    m.save_as("rug_wren")


def runner(name, width, accent, trim):
    """A rag runner: braided strips side by side, with knotted fringe at both ends."""
    m, rng = Art(), Random(int(width * 100))
    stripes = (trim, "ffe1ad", accent, accent, accent)
    profile = ((-.5, .0, .66), (-.34, .7, .92), (0, 1.0, 1.08), (.34, .72, .98), (.5, 0, .66))
    for i in range(15):
        z = (i - 7) * .145
        tone = lin(stripes[i % 5])
        steps = int(width / .04)
        rows = []
        for j in range(steps + 1):
            x = -width / 2 + width * j / steps
            pinch = (.6, 1.0, .9)[j % 3]
            fade = rng.uniform(.95, 1.05)
            row = []
            for across, lift, shade in profile:
                slant = across * .075 * (-1 if i % 2 else 1) if 0 < j < steps else 0
                row.append(m.point((x + slant, .006 + .018 * lift * pinch, z + across * .148 + .006 * sin(x * 4 + i)),
                                   mul(tone, shade * fade * (.9 + .1 * pinch))))
            rows.append(row)
        m.grid(rows, Y)
    for s in (-1, 1):
        for i in range(30):
            z = -1.06 + i * .073
            x = s * width / 2
            bend = rng.uniform(-.018, .018)
            m.ball((x + s * .018, .014, z), (.022, .012, .022), "f2dfb0", 7)
            for k in (-1, 1):
                m.pipe([(x + s * .03, .013, z), (x + s * .09, .008, z + bend + k * .012),
                        (x + s * (.14 + rng.uniform(-.015, .02)), .006, z + bend * 1.6 + k * .022)],
                       .007, "ffe9bd", 4, taper=lambda t: 1 - .5 * t)
    m.save_as("rug_" + name)


def rugs():
    round_rug("home", "397974", "b94e38")
    round_rug("pip", "b0724f", "7f9f5a")
    lookout_rug()
    runner("bramble", 3.1, "6d7a45", "a8553c")
    runner("burdock", 2.16, "4f6877", "8a6242")


if __name__ == "__main__":
    (Path(OUT) / FOLDER).mkdir(parents=True, exist_ok=True)
    garlands()
    pot()
    posies()
    taro()
    seedling()
    lantern()
    porthole()
    shutter_window()
    barometer()
    telescope()
    books()
    plate()
    packets()
    seed_drawers()
    apples()
    stool()
    desk_leg()
    teapot()
    letter()
    bowl()
    fittings()
    pegs()
    raincloud()
    rugs()
