"""Puddle, the mallard hen: every feather with its own pale edge, a blue flash on the wing, and orange feet.

Needs Blender's Python for the remeshing. Run it with
    blender --background --python tools/models/puddle.py
or with Python 3 after "pip install bpy". src/world/duck_model.gd poses her by the names of JOINTS.
"""
import sys
from math import atan2, cos, hypot, pi, sin, sqrt, tau
from pathlib import Path

import bpy  # noqa: F401  Loads the modules below.
from mathutils import Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
from kit.core import mix, smooth  # noqa: E402
from kit.stone import creases, fuse  # noqa: E402
from pets import Flesh, Skin, bind, turned  # noqa: E402

OUT = Path(__file__).resolve().parents[2] / "assets/models/wildlife/puddle.glb"

# Read by the shader: feathers whose color is painted here, a dark shining eye, and paint that is used as it is.
FUR, EYE, PLAIN = (76, 0), (77, 0), (73, 0)

# name: (parent, where it turns)
JOINTS = {
    "body": (None, (0, .42, .04)),
    "neck_0": ("body", (0, .50, -.225)),
    "neck_1": ("neck_0", (0, .585, -.290)),
    "neck_2": ("neck_1", (0, .665, -.318)),
    "head": ("neck_2", (0, .740, -.330)),
    "jaw": ("head", (0, .756, -.460)),
    "tail": ("body", (0, .47, .36)),
}
for side, s in (("l", -1), ("r", 1)):
    JOINTS.update({
        "lid_" + side: ("head", (s * .0955, .818, -.416)),
        "fold_" + side: ("body", (s * .150, .52, -.17)),
        "wing_" + side: ("body", (s * .110, .55, -.13)),
        "hand_" + side: ("wing_" + side, (s * .370, .55, -.16)),
        "leg_" + side: ("body", (s * .095, .30, .03)),
        "hock_" + side: ("leg_" + side, (s * .105, .190, .095)),
        "foot_" + side: ("hock_" + side, (s * .105, .022, .030)),
    })
EYE_RADIUS, EYE_TURN = .044, 1.02
EYE_DEPTH, LID_DROP = .74, 97

CREAM, BUFF, SAND = (.96, .86, .66), (.84, .63, .38), (.70, .49, .29)
BROWN, DARK, INK = (.44, .275, .17), (.285, .18, .125), (.17, .115, .10)
BLUE, WHITE = (.17, .33, .66), (.97, .94, .86)
ORANGE, SADDLE, NAIL = (.93, .50, .15), (.40, .24, .15), (.28, .17, .12)


def at(name):
    return Vector(JOINTS[name][1])


# Along her body: where the middle of each ring lies, how wide and how deep it is.
HULL = [(-.330, .455, .125), (-.265, .445, .185), (-.180, .430, .218), (-.080, .418, .232), (.020, .415, .234),
        (.120, .424, .218), (.215, .438, .182), (.300, .455, .132), (.365, .470, .085)]


def flesh():
    body = Flesh()
    ball, limb = body.ball, body.limb
    for (z, y, r), (z2, y2, r2) in zip(HULL, HULL[1:]):
        for k in range(3):
            t = k / 3
            ball("body", (0, y + (y2 - y) * t, z + (z2 - z) * t), r + (r2 - r) * t, (1.06, .93, 1))
    limb("tail", (0, .470, .355), (0, .492, .430), .082, .046, (1.15, .62, 1))
    # The breast rises into a soft neck that never looks thin.
    limb("neck_0", (0, .475, -.225), at("neck_1"), .150, .098, steps=8)
    limb("neck_1", at("neck_1"), at("neck_2"), .098, .082)
    limb("neck_2", at("neck_2"), at("head") + Vector((0, .02, -.01)), .086, .094)
    # A round head with full cheeks and a high brow.
    ball("head", (0, .815, -.375), .130, (.96, .98, 1.05))
    ball("head", (0, .795, -.425), .102, (.96, .90, 1))
    for s in (-1, 1):
        ball("head", (s * .046, .772, -.400), .088, (1, .95, 1.1))
    limb("head", (0, .798, -.475), (0, .788, -.518), .066, .050, (1.05, .85, 1), 4)
    for side, s in (("l", -1), ("r", 1)):
        leg, hock = at("leg_" + side), at("hock_" + side)
        limb("leg_" + side, leg + Vector((0, .035, -.01)), hock + Vector((0, .018, -.006)), .092, .034, (.92, 1, 1))
    return body.parts


def daub(p):
    return .5 + .5 * sin(p.x * 57 + 5 * sin(p.z * 21) + p.y * 33)


def coat(p, n, own):
    """The bare skin between the feathers, the belly, the neck and the head."""
    whole = sum(own.values())
    head = own.get("head", 0) / whole
    neck = sum(w for b, w in own.items() if b.startswith("neck")) / whole
    color = mix(SAND, BUFF, .35 + .3 * daub(p))
    color = mix(color, CREAM, .75 * smooth(.32, .24, p.y))
    if head + neck > .02:
        # Fine dark streaks down the neck, and a clean throat.
        a = atan2(p.x, -(p.z + .33))
        row = p.y * 27
        streak = smooth(.30, .80, sin(a * 11 + 2.2 * (int(row) % 2) + sin(p.y * 40)) * sin(pi * (row % 1)))
        tone = mix(BUFF, CREAM, .40 * smooth(1.6, .2, abs(a)))
        tone = mix(tone, BROWN, .62 * streak * smooth(.80, .74, p.y))
        color = mix(color, tone, min(1, head + neck))
    if head > .02:
        q = p - Vector((0, .815, -.375))
        crown = smooth(.052, .078, q.y - .30 * min(0, q.z + .03)) * smooth(-.175, -.15, q.z)
        # It runs down her forehead to the bill.
        crown = max(crown, smooth(.034, .020, abs(q.x) - .10 * max(0, q.y)) * smooth(-.02, .02, q.y) * smooth(-.05, -.09, q.z))
        fine = .5 + .5 * sin(q.x * 190 + 9 * sin(q.z * 40))
        color = mix(color, mix(DARK, BROWN, .5 * fine), .92 * head * max(crown, smooth(.055, .10, q.z) * smooth(-.09, .02, q.y)))
        # The dark line through the eye, with a pale brow over it.
        eye = at("lid_l" if p.x < 0 else "lid_r") - Vector((0, .815, -.375))
        along = q.z - eye.z
        line = q.y - eye.y + .06 * along
        reach = smooth(-.125, -.095, along) * smooth(.150, .095, along)
        color = mix(color, CREAM, .80 * head * smooth(.022, .014, abs(line - .042)) * reach * smooth(.030, .055, abs(q.x)))
        color = mix(color, DARK, .92 * head * smooth(.021, .010, abs(line)) * reach)
        color = mix(color, CREAM, .75 * head * smooth(-.030, -.055, q.y) * smooth(.06, 0, q.z))
    return color


class Coat:
    """Lays feathers on her, each a small curved leaf that starts under the one before."""

    def __init__(self, skin, points, faces, weights):
        self.skin, self.tree, self.faces, self.weights = skin, BVHTree.FromPolygons(points, faces), faces, weights
        self.points = [Vector(p) for p in points]

    def on(self, z, turn, lift=0.0):
        """A point on her body this far along it. "turn" is 0 on her back and pi on her belly.
        In front of her shoulders the rows bend round her breast."""
        y, front = 0, max(0, -.19 - z) / .20
        z = max(z, -.19)
        for (z1, y1, _), (z2, y2, _) in zip(HULL, HULL[1:]):
            if z1 <= z <= z2:
                y = y1 + (y2 - y1) * (z - z1) / (z2 - z1)
        y = y or (HULL[0][1] if z < 0 else HULL[-1][1])
        way = Vector((sin(turn) * cos(front), cos(turn) * cos(front), -sin(front)))
        p, n, face, _ = self.tree.ray_cast(Vector((0, y, z)) + way, -way)
        if p is None:
            p, n, face, _ = self.tree.find_nearest(Vector((0, y, z)))
        return p + n * lift, n, face

    def leaf(self, root, tip, up, wide, color, own, thick=.006, rows=7, across=6, bend=.0, blunt=2.2, spot=0.0):
        """One feather. "color" gets how far along it is and how far across."""
        way = tip - root
        long = way.length
        side = way.cross(up).normalized()
        over = side.cross(way).normalized()
        base = []
        for i in range(rows):
            t = 1 - (1 - i / (rows - 1)) ** 1.5
            half = wide * .5 * smooth(-.35, .35, t) * sqrt(max(0, 1 - max(0, (t - .45) / .55) ** blunt)) + .0006
            row = []
            for j in range(across):
                u = 2 * j / (across - 1) - 1
                high = thick * (1 - u * u) + bend * sin(pi * t) - thick * .9 * (u * u) - thick * .8 * smooth(.86, 1, t)
                p = root + way * t + side * (half * u) + over * high
                row.append(self.skin.point(p, over, tuple(color(t, u)), FUR, (t * long + spot, u * wide * .5 + spot * .7), own or self.weights_at(p)))
            base.append(row)
        for a, b in zip(base, base[1:]):
            for j in range(across - 1):
                self.skin.faces += [(a[j], a[j + 1], b[j]), (a[j + 1], b[j + 1], b[j])]
        self.skin.shade([i for row in base for i in row])

    def weights_at(self, p):
        """How the skin right under this point moves."""
        near, _, face, _ = self.tree.find_nearest(p)
        own, whole = {}, 0
        for i in self.faces[face]:
            share = 1 / ((self.points[i] - near).length + .002)
            whole += share
            for b, w in self.weights[i].items():
                own[b] = own.get(b, 0) + w * share
        return {b: w / whole for b, w in own.items()}

    def lay(self, z, turn, long, wide, color, lift=.004, tilt=.0, thick=.007, number=0):
        root, _, _ = self.on(z, turn, -.002)
        tip, n, _ = self.on(min(z + long, .42), turn + tilt, lift)
        middle, m, _ = self.on(z + long * .5, turn + tilt * .5, lift)
        # Follow the curve of her body.
        bend = (middle - (root + tip) * .5).dot(m)
        self.leaf(root, tip, m, wide, color, None, thick, bend=bend, spot=(number * .618) % 1, rows=6, across=5)


def scale(middle, edge, inner=None, light=1.0):
    """A dark feather with a pale rim, and on her sides a second pale line inside it."""
    def paint(t, u):
        rim = max(abs(u), 1 - (1 - t) / .30) if t > .7 else abs(u)
        far = hypot(u * .98, max(0, t - .40) / .60)
        c = mix(edge, middle, smooth(.97, .74, far))
        if inner:
            c = mix(c, inner, .85 * smooth(.13, .06, abs(far - .43)) * smooth(.15, .4, t))
        # The quill.
        c = mix(c, tuple(v * .72 for v in middle), .5 * smooth(.09, .02, abs(u)) * smooth(.95, .8, t))
        return tuple(v * light * (.74 + .26 * smooth(.10, .45, t)) + 0 * rim for v in c)
    return paint


def feathers(cover):
    number = 0
    # From the rump forward, each row over the roots of the one behind it.
    rows = 20
    for i in range(rows):
        share = i / (rows - 1)
        z = .285 - .795 * share
        long = .118 - .040 * share
        count = 18 + (i % 2)
        breast = smooth(-.10, -.26, z)
        for k in range(count):
            turn = (k - (count - 1) / 2) / (count / 2) * 3.02
            number += 1
            a = abs(turn)
            if z < -.19 and a < .84 * smooth(-.36, -.24, z):
                # Her neck is here.
                continue
            if z < -.13 and a < .62 or z < -.235 and a < 2.25:
                continue
            jog = .006 * sin(number * 2.4)
            dark = mix(BROWN, DARK, .75 * smooth(1.5, .4, a))
            edge = mix(BUFF, CREAM, .75 * smooth(1.0, 2.0, a))
            if a > 1.9:
                dark = mix(dark, SAND, .60 * smooth(1.9, 2.4, a))
            dark = mix(dark, mix(BROWN, SAND, .55), breast)
            edge = mix(edge, mix(BUFF, CREAM, .5), breast)
            side = .9 < a < 2.1 and z > -.11
            wide = tau * .225 / count * 1.02 * (.80 + .20 * smooth(.32, .0, z)) * (1.0 - .10 * share) * (1 - .42 * smooth(-.24, -.50, z))
            cover.lay(z + jog, turn, long, wide, scale(dark, edge, BUFF if side else None), number=number)
    # Her breast and the root of her neck: rows that hang down in front and point back along her sides,
    # smaller and paler as they go up, until only the streaks of her neck are left.
    for row in range(17):
        up = row / 16
        y = .262 + .378 * up
        long, middle = .078 - .042 * up, -.13 - .175 * smooth(.25, .85, up)
        round_neck = smooth(.60, .72, up)
        reach = 1.62 + (pi - 1.62) * round_neck
        far = cover.tree.ray_cast(Vector((0, y, middle - 1)), Vector((0, 0, 1)))[0]
        count = max(9, round(2 * reach * abs(far.z - middle) / (.046 - .020 * up)))
        for k in range(count):
            number += 1
            a = (2 * (k + .5 * (row % 2)) / count - 1) * reach + .02 * sin(number * 2.4)
            out = Vector((sin(a), 0, -cos(a)))
            root, n, _, _ = cover.tree.ray_cast(Vector((0, y + .004 * sin(number * 1.7), middle)) + out, -out)
            if root is None:
                continue
            back = smooth(.75, 1.5, abs(a)) * (1 - round_neck)
            way = Vector((sin(a) * .25 * back, -1 + .72 * back, .95 * back)).normalized()
            tip, m, _, _ = cover.tree.find_nearest(root + way * long)
            half, h, _, _ = cover.tree.find_nearest((root + tip) * .5)
            tone = mix(mix(BROWN, SAND, .30 + .15 * sin(number * 3.1)), SAND, .55 * smooth(.45, 1, up))
            edge = mix(mix(BUFF, CREAM, .45), BUFF, up)
            tip = tip + m * (.009 - .004 * up)
            wide = 2 * reach * abs(far.z - middle) / count * 1.45
            cover.leaf(root - n * .003, tip, h, wide, scale(tone, edge), None, .007 - .003 * up, bend=max(0, (half - (root + tip) * .5).dot(h)) + .002, spot=(number * .618) % 1, rows=5, across=5)
    # Pale ones along the middle of her belly.
    for i in range(9):
        for k in range(-3, 4):
            number += 1
            cover.lay(-.03 - .031 * i, pi + .17 * k + .085 * (i % 2), .088, .056, scale(mix(BROWN, SAND, .7), CREAM), .008, 0, .006, number)
    # Small pale ones on her thighs, and under the root of her tail.
    for side, s in (("l", -1), ("r", 1)):
        hip, hock = at("leg_" + side), at("hock_" + side)
        for row in range(4):
            for k in range(9):
                number += 1
                a = tau * (k + .5 * (row % 2)) / 9
                middle = hip.lerp(hock, .78 - .20 * row)
                way = Vector((sin(a), 0, cos(a)))
                root, n, _, _ = cover.tree.find_nearest(middle + way * .10)
                tip, m, _, _ = cover.tree.find_nearest(root + (hock - hip).normalized() * .055 + way * .01)
                cover.leaf(root, tip + m * .007, (n + m).normalized(), .046, scale(mix(BUFF, SAND, .5), CREAM), None, .006, spot=number * .37, rows=5, across=4)
    for i in range(3):
        for k in range(-2, 3):
            number += 1
            cover.lay(.23 + .035 * i, pi + .30 * k + .15 * (i % 2), .085, .066, scale(mix(BROWN, SAND, .3 + .2 * (k % 2)), CREAM), .008, 0, .007, number)
    # Between her neck and her shoulders.
    for row in range(5):
        z = -.105 - .036 * row
        for k in range(9):
            number += 1
            a = (k - 4 + .5 * (row % 2)) * .235
            around = Vector((sin(a), cos(a), 0))
            root, n, _, _ = cover.tree.find_nearest(Vector((0, .43, z)) + around * .205)
            tip, m, _, _ = cover.tree.find_nearest(root + Vector((0, -.012, .092)))
            tone = mix(DARK, BROWN, .35 + .5 * abs(a) + .12 * row)
            cover.leaf(root - n * .003, tip + m * .010, (n + m).normalized(), .066, scale(tone, mix(BUFF, SAND, .3)), None, .008, bend=.004, spot=number * .41, rows=6, across=5)
    # Long feathers over her shoulders, down to the root of the tail.
    for i in range(4):
        for s in (-1, 1):
            for k in range(3):
                number += 1
                cover.lay(-.060 + .078 * i + .01 * k, s * (.16 + .15 * (i % 2) + .30 * k), .165, .082, scale(DARK, BUFF, SAND if k else None), .012, s * -.05, .010, number)


def tail(cover):
    body = {"tail": 1}
    for i in range(9):
        k = i - 4
        root = Vector((k * .010, .492 - .003 * abs(k), .385))
        tip = Vector((k * .030, .555 - .010 * abs(k) - .003 * k * k, .575 - .006 * k * k))
        tone = mix(BROWN, CREAM, .22 * abs(k))
        cover.leaf(root, tip, Vector((0, 1, -.3)), .066, scale(tone, CREAM, BUFF if abs(k) < 3 else None), body, .008, spot=i * .37)
        # Her under side, seen when she tips up.
        cover.leaf(root - Vector((0, .008, 0)), tip - Vector((0, .010, .012)), Vector((0, -1, .3)), .064, scale(CREAM, BUFF), body, .006, spot=i * .53)
    for k in range(-2, 3):
        cover.leaf(Vector((k * .022, .420, .315)), Vector((k * .026, .497, .475)), Vector((k * .2, -1, .5)), .070, scale(SAND, CREAM), body, .012, spot=k * .3)


def folded(skin, cover):
    """The closed wing on her side: three rows of coverts, the blue flash between its white lines, and the long quills."""
    def place(z, turn, lift):
        p, n, _ = cover.on(z, turn, lift)
        return p, n

    for side, s in (("l", -1), ("r", 1)):
        own = {"fold_" + side: 1}
        number = 0

        def quill(z, turn, z2, turn2, wide, paint, lift, lift2, thick=.008, bend=.0, rows=7):
            nonlocal number
            number += 1
            root, _ = place(z, s * turn, lift)
            tip, n2 = place(min(z2, .36), s * turn2, lift2)
            if z2 > .36:
                tip += Vector((-s * .10 * (z2 - .36), .18 * (z2 - .36), z2 - .36))
            mid, m = place((z + min(z2, .36)) / 2, s * (turn + turn2) / 2, (lift + lift2) / 2)
            cover.leaf(root, tip, m, wide, paint, own, thick, bend=max(0, (mid - (root + tip) * .5).dot(m)) + bend, spot=number * .31, rows=rows)

        # A smooth bed for the feathers to lie on, so that nobody looks in under them.
        rows = []
        for i in range(17):
            t = i / 16
            row = []
            for j in range(13):
                v = j / 12
                turn = 1.70 - (1.06 - .1 * t) * v - .32 * t * (1 - v)
                swell = min(1, 3.2 * sin(pi * t) ** .8) * min(1, 3.0 * sin(pi * v) ** .8)
                p, n = place(-.235 + .43 * t, s * turn, -.006 + .030 * swell)
                row.append(skin.point(p, n, mix(BROWN, SAND, .55), FUR, (t * .4, v * .2), own))
            rows.append(row)
        for a, b in zip(rows, rows[1:]):
            for j in range(12):
                skin.faces += [(a[j], b[j], a[j + 1]), (a[j + 1], b[j], b[j + 1])] if s < 0 else [(a[j], a[j + 1], b[j]), (a[j + 1], b[j + 1], b[j])]
        skin.shade([i for row in rows for i in row])
        # The hidden half of the primaries shows as two dark points crossed over her rump.
        for k in range(4):
            quill(.13, .82 - .05 * k, .435 - .032 * k, .30 + .05 * k, .052, scale(INK, SAND), .020 + .002 * k, .030 - .002 * k)
        # Flight feathers: blue near their ends, between black and white.
        for k in range(7):
            def flash(t, u, k=k):
                c = mix(BROWN, DARK, .4)
                band = [(0.45, WHITE), (.495, INK), (.53, BLUE), (.80, INK), (.86, WHITE), (.94, BROWN)]
                for start, tone in band:
                    c = mix(c, tone, smooth(start - .010, start + .010, t))
                if .53 < t < .80:
                    c = mix(c, (.34, .56, .86), .55 * smooth(.6, -.6, u) * smooth(.53, .62, t))
                return tuple(v * (1 - .22 * smooth(.6, 1, abs(u))) for v in c)
            quill(-.02 + .012 * k, 1.62 - .115 * k, .235 + .012 * k, 1.36 - .125 * k, .056, flash, .020 + .0022 * k, .026 + .0022 * k, rows=14)
        # Long brown feathers close the wing along her back.
        for k in range(3):
            quill(-.03, .86 - .10 * k, .300 - .02 * k, .62 - .10 * k, .078, scale(BROWN, BUFF, None), .026 + .003 * k, .022 + .002 * k, .009)
        # Coverts, from the longest to the ones at the shoulder.
        for row, (z, long, count, wide, tone) in enumerate([(-.075, .135, 7, .066, BROWN), (-.125, .110, 7, .062, mix(BROWN, SAND, .3)), (-.170, .090, 6, .058, mix(BROWN, SAND, .5)), (-.205, .075, 5, .052, SAND)]):
            for k in range(count):
                share = k / (count - 1)
                turn = 1.66 - .05 * row - (.98 - .10 * row) * (share + (.5 / count if row % 2 else 0))
                quill(z + .012 * sin(k * 2.1 + row), turn, z + long * (1 + .10 * sin(k * 3.7 + row)), turn - .05, wide, scale(tone, mix(BUFF, CREAM, .3)), .018 + .003 * row, .026 + .002 * row, .009)


def spread(skin, cover):
    """The open wing, straight out to her side. It is folded away until she flaps."""
    for side, s in (("l", -1), ("r", 1)):
        root, wrist = at("wing_" + side), at("hand_" + side)
        span = .66

        def bone(p):
            share = smooth(-.05, .05, (p.x - wrist.x) * s)
            return {"wing_" + side: 1.001 - share, "hand_" + side: share + .001}

        for i in range(17):
            t = i / 16
            start = root + Vector((s * span * .82 * t, .004 * (i % 2), -.02 - .05 * sin(pi * min(1, t * 1.2)) + .05 * t))
            turn = 1.52 - .10 * t - 1.05 * smooth(.55, 1.0, t)
            long = .215 + .045 * smooth(.4, .8, t)
            tip = start + Vector((s * cos(turn), -.02, sin(turn))) * long
            inner = t < .56

            def upper(a, u, inner=inner):
                c = mix(BROWN, DARK, .3 if inner else .8)
                if inner:
                    for low, tone in [(.60, WHITE), (.65, INK), (.69, BLUE), (.86, INK), (.90, WHITE)]:
                        c = mix(c, tone, smooth(low - .02, low + .02, a))
                return tuple(v * (1 - .25 * smooth(.5, 1, abs(u))) for v in c)
            wide = .068 if inner else .056
            cover.leaf(start, tip, Vector((0, 1, 0)), wide, upper, bone(start), .005, rows=14, spot=i * .3)
            cover.leaf(start - Vector((0, .010, 0)), tip - Vector((0, .008, 0)), Vector((0, -1, 0)), wide, scale(mix(CREAM, SAND, .25), CREAM), bone(start), .004, spot=i * .3)
        for row in range(3):
            for i in range(12 - row):
                t = (i + .3 * row) / 12
                start = root + Vector((s * span * .80 * t, .010 + .006 * row, -.055 - .012 * row - .045 * sin(pi * min(1, t * 1.2)) + .05 * t))
                tip = start + Vector((s * (.02 + .05 * smooth(.6, 1, t)), 0, .125 - .025 * row))
                cover.leaf(start, tip, Vector((0, 1, 0)), .066, scale(mix(BROWN, SAND, .25 * row), BUFF), bone(start), .007, spot=i * .4)
                cover.leaf(start - Vector((0, .024, 0)), tip - Vector((0, .020, 0)), Vector((0, -1, 0)), .066, scale(CREAM, WHITE), bone(start), .005, spot=i * .4)
        # The front edge is round.
        rings = []
        for i in range(15):
            t = i / 14
            middle = root + Vector((s * span * .80 * t, .002, -.070 - .045 * sin(pi * min(1, t * 1.2)) + .05 * t))
            r = .022 * (1 - .55 * t) * sqrt(max(.02, 1 - t ** 6))
            rings.append([(middle + Vector((0, r * cos(a), r * 1.3 * sin(a))), mix(BROWN, SAND, .5), FUR, (t * span, a * .02), t) for a in (tau * j / 10 for j in range(10))])
        last = None
        base = []
        for ring in rings:
            row = [skin.point(p, (0, 1, 0), c, tag, spot, bone(p)) for p, c, tag, spot, _ in ring]
            base += row
            if last:
                for j in range(10):
                    a, b, c, d = last[j - 1], last[j], row[j - 1], row[j]
                    skin.faces += [(a, c, b), (b, c, d)] if s > 0 else [(a, b, c), (b, d, c)]
            last = row
        skin.shade(base)


def bill(skin):
    """Broad and flat with a rounded end, high at the brow. Hers is orange with a dark saddle."""
    def half(upper):
        rings = []
        rows, around = 22, 30
        start, long = (-.478, .200) if upper else (-.456, .196)
        for i in range(rows + 1):
            t = i / rows
            close = sqrt(max(.0, 1 - smooth(.80, 1.0, t) ** 2.2))
            wide = (.056 - .008 * sin(pi * min(1, t * 1.7)) + .015 * smooth(.45, .85, t)) * close + .0004
            high = ((.054 * (1 - smooth(.0, .62, t)) + .017) if upper else .008 + .007 * (1 - t)) * (close ** .7) + .0003
            z = start - long * t
            y = .786 - .022 * smooth(0, .6, t) - .006 * smooth(.7, 1, t)
            ring = []
            for j in range(around):
                a = tau * j / around
                x, h = sin(a), cos(a)
                if upper:
                    # Flat below, and its edge hangs over the lower half.
                    p = Vector((x * wide, y + (h * high if h > 0 else h * .008), z))
                else:
                    p = Vector((x * wide * .74, y - .001 + (h * high if h < 0 else h * .003), z))
                dark = smooth(.55, 1.05, (h if upper else -1) + .55 * sin(t * 9 + 1.2) * .5 + .25 * sin(x * 7 + t * 21))
                tone = mix(ORANGE, SADDLE, .88 * dark * smooth(.10, .25, t) * smooth(.90, .72, t))
                tone = mix(tone, NAIL, .85 * (upper and smooth(.93, .965, t) * smooth(.75, .35, abs(x))))
                tone = tuple(v * (.84 if not upper else 1) * (.72 + .28 * smooth(-.6, .1, h) if upper else 1) for v in tone)
                if upper:
                    # A nostril on each side.
                    tone = mix(tone, NAIL, .9 * smooth(1.0, .7, hypot((t - .26) / .060, (abs(x) - .62) / .20)) * (h > 0))
                ring.append((p, tone, PLAIN, (0, 0)))
            rings.append(ring[::-1])
        skin.surface(rings, "head" if upper else "jaw")
    half(True)
    half(False)


def eyes(skin, face):
    for side, s in (("l", -1), ("r", 1)):
        middle, yaw = at("lid_" + side), -s * EYE_TURN
        rings = []
        for i in range(9):
            a = 1.62 * i / 8
            rings.append([(turned((sin(a) * cos(tau * j / 28) * EYE_RADIUS, sin(a) * sin(tau * j / 28) * EYE_RADIUS, -cos(a) * EYE_RADIUS * EYE_DEPTH), middle, yaw),
                           1.0, EYE, (sin(a) * cos(tau * j / 28), sin(a) * sin(tau * j / 28))) for j in range(28)][::-1])
        skin.surface(rings, "head")
        rings = []
        down = LID_DROP * pi / 180
        for i in range(19):
            a = .5 * pi * i / 18
            r = EYE_RADIUS * 1.03
            ring = []
            for j in range(40):
                t = tau * j / 40
                # Where this point lies once the lid is shut. It is flatter there, and takes the color of
                # the face around it, so that her stripe and her cheek run on over a closed eye.
                lifted = turned((r * sin(a) * cos(t), r * cos(a), -r * sin(a) * sin(t)), Vector(), 0, .92)
                shut = turned(lifted, Vector(), 0, -down)
                shut.z *= .90
                near, n, _, _ = face.find_nearest(turned(shut, middle, yaw))
                tone = coat(near, n, {"head": 1})
                # A dark lash along the edge that moves.
                tone = mix(tone, INK, smooth(.86, .95, i / 18) * smooth(-.1, .25, sin(t)))
                ring.append((turned(turned(shut, Vector(), 0, down), middle, yaw), tone, FUR, (shut.x, shut.y)))
            rings.append(ring)
        skin.surface(rings, "lid_" + side)


def feet(skin):
    """Scaly orange legs, and three toes with a web between them."""
    for side, s in (("l", -1), ("r", 1)):
        hock, foot = at("hock_" + side), at("foot_" + side)
        rings = []
        for i in range(15):
            t = i / 14
            p = (hock + Vector((0, .030, -.012))).lerp(foot + Vector((0, .002, 0)), t)
            r = .0225 - .0070 * smooth(0, .4, t) + .004 * smooth(.75, 1, t) + .0012 * (i % 2)
            tone = mix(ORANGE, SADDLE, .20 * (i % 2) + .10)
            rings.append([(p + Vector((r * cos(a), 0, r * 1.1 * sin(a))), tone, PLAIN, (0, 0)) for a in (tau * j / 12 for j in range(12))][::-1])
        skin.surface(rings, "hock_" + side)
        toes = [(-.50, .122), (0, .142), (.50, .122)]

        def reach(turn):
            """How far the web goes: out to each claw, and in between them."""
            near = min(toes, key=lambda toe: abs(toe[0] - turn))
            return near[1] * (1 - .16 * smooth(.0, .25, abs(turn - near[0])))
        for top in (True, False):
            rings = []
            for i in range(9):
                t = i / 8
                ring = []
                for j in range(33):
                    turn = -.56 + 1.12 * j / 32
                    away = reach(turn) * t
                    ridge = max(smooth(.10, .02, abs(turn - a)) for a, _ in toes)
                    # Above and below meet at the edge, a hair over the ground.
                    y = -.006 + ((.012 * ridge + .008) * (1 - t ** 3) + .002 if top else -.002)
                    tone = mix(mix(ORANGE, SADDLE, .28), ORANGE, ridge)
                    tone = mix(tone, SADDLE, .30 * ridge * smooth(.4, .9, sin(t * 40)))
                    if not top:
                        tone = mix(tone, SADDLE, .35)
                    ring.append((foot + Vector((sin(turn + s * .06) * away, y - .010, .012 - cos(turn) * away)), tone, PLAIN, (0, 0)))
                rings.append(ring[::-1] if top else ring)
            skin.surface(rings, "foot_" + side, False)
        for turn, long in toes + [(pi - s * .3, .050)]:
            way = Vector((sin(turn + s * .06), 0, -cos(turn)))
            start = foot + Vector((0, -.010 if long > .1 else -.003, .012 if long > .1 else .004)) + way * (long * .90 if long > .1 else -.008)
            rings = []
            for i in range(6):
                t = i / 5
                p = start + way * (.030 if long > .1 else .050) * t - Vector((0, (.004 if long > .1 else .008) * t * t, 0))
                r = (.0085 if long > .1 else .011) * (1 - t ** 2) + .0008
                rings.append([(p + Vector((way.z * r * cos(a), r * sin(a), -way.x * r * cos(a))), NAIL if long > .1 or t > .6 else ORANGE, PLAIN, (0, 0)) for a in (tau * j / 8 for j in range(8))][::-1])
            skin.surface(rings, "foot_" + side)


def main():
    parts = flesh()
    points, faces, ways = fuse([(c, r, s) for _, c, r, s in parts], .0105, 15000, 0.0, 1)
    weights = bind(points, faces, parts)
    for p, own in zip(points, weights):
        # The whole face goes with the head, however far that turns.
        face = smooth(.735, .780, p.y) * sum(own.values())
        if face > 0 and "head" in own:
            whole = sum(own.values())
            for bone in own:
                own[bone] = own[bone] * (1 - face / whole) if bone != "head" else max(own[bone], face)
    light = creases(points, faces, ways, .20)
    skin = Skin(JOINTS)
    for p, n, own, open_sky in zip(points, ways, weights, light):
        shade = .62 + .38 * open_sky
        skin.point(p, n, tuple(c * shade for c in coat(p, n, own)), FUR, (p.y + .5 * p.z, p.x + .5 * p.z), own)
    skin.faces = [tuple(f) for f in faces]
    cover = Coat(skin, points, faces, weights)
    feathers(cover)
    tail(cover)
    folded(skin, cover)
    spread(skin, cover)
    bill(skin)
    eyes(skin, cover.tree)
    feet(skin)
    print("side of the head at the eye:", cover.tree.ray_cast(Vector((1, .818, -.418)), Vector((-1, 0, 0)))[0])
    skin.save(OUT)
    print("puddle: %d points, %d triangles" % (len(skin.rows["POSITION"]), len(skin.faces)))


if __name__ == "__main__":
    main()
