"""Junior, the golden retriever: one feathered skin over a skeleton, with a jaw that opens and a tongue.

Needs Blender's Python for the remeshing. Run it with
    blender --background --python tools/models/junior.py
or with Python 3 after "pip install bpy". src/world/junior_model.gd poses him by the names of JOINTS.
"""
import sys
from math import cos, pi, sin, tau
from pathlib import Path

import bpy  # noqa: F401  Loads the modules below.
from mathutils import Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
from pets import Flesh, Skin, bind, turned  # noqa: E402
from sculpted import creases, fuse, mix, smooth  # noqa: E402

OUT = Path(__file__).resolve().parents[2] / "assets/models/wildlife/junior.glb"

# Read by the shader. The second number runs from the red gold of his ears, below zero, to cream at one.
COAT, EYE, LID, PLAIN = 70, 71, 72, 73

# name: (parent, where it turns)
JOINTS = {
    "hips": (None, (0, .94, .48)),
    "waist": ("hips", (0, .97, .15)),
    "chest": ("waist", (0, .97, -.16)),
    "neck": ("chest", (0, 1.05, -.42)),
    "head": ("neck", (0, 1.27, -.58)),
    "jaw": ("head", (0, 1.235, -.76)),
    "tongue": ("jaw", (0, 1.215, -.93)),
}
for i in range(7):
    JOINTS["tail_%d" % i] = ("tail_%d" % (i - 1) if i else "hips", (0, 1.02, .72 + .145 * i))
for side, s in (("l", -1), ("r", 1)):
    JOINTS.update({
        "arm_" + side: ("chest", (s * .185, .82, -.34)),
        "elbow_" + side: ("arm_" + side, (s * .185, .50, -.26)),
        "wrist_" + side: ("elbow_" + side, (s * .175, .15, -.33)),
        "thigh_" + side: ("hips", (s * .185, .82, .47)),
        "knee_" + side: ("thigh_" + side, (s * .205, .51, .34)),
        "hock_" + side: ("knee_" + side, (s * .185, .265, .62)),
        "foot_" + side: ("hock_" + side, (s * .185, .11, .48)),
        "ear_" + side: ("head", (s * .235, 1.515, -.575)),
        "lid_" + side: ("head", (s * .138, 1.418, -.806)),
    })
EYE_RADIUS = .086
EYE_TURN = .30


def at(name):
    return Vector(JOINTS[name][1])


def flesh():
    body = Flesh()
    ball, limb = body.ball, body.limb

    def lock(bone, a, b, wide, flat=(1, 1, 1)):
        """A tapering tuft of long hair."""
        limb(bone, a, b, wide, .016, flat, 8)

    # A deep chest, a level back and a rounded rump.
    limb("hips", (0, .93, .56), (0, .93, .32), .285, .285)
    limb("waist", (0, .92, .27), (0, .92, -.03), .285, .295)
    limb("chest", (0, .91, -.09), (0, .93, -.36), .305, .29, (1, 1.06, 1))
    limb("neck", (0, 1.00, -.38), (0, 1.27, -.56), .240, .215)
    limb("neck", (0, 1.06, -.26), (0, 1.27, -.47), .212, .188)
    # A broad skull with a clear stop, and a long, square muzzle.
    ball("head", (0, 1.405, -.61), .285, (1.10, .94, 1))
    ball("head", (0, 1.44, -.55), .25, (1.10, .92, 1))
    for s in (-1, 1):
        ball("head", (s * .130, 1.30, -.67), .160, (1, .95, 1))
        # The brow over the eye, and the cheek under it.
        ball("head", (s * .125, 1.505, -.785), .092, (1.25, .66, .95))
        ball("head", (s * .150, 1.330, -.79), .10, (1.05, .85, 1))
        ball("head", (s * .225, 1.42, -.72), .10, (.8, 1, 1))
        # Soft upper lips, highest at the corners for a smile.
        limb("head", (s * .100, 1.325, -.84), (s * .060, 1.270, -1.035), .104, .092, (.95, .92, 1))
    limb("head", (0, 1.338, -.80), (0, 1.328, -1.045), .130, .104, (1.10, .90, 1))
    ball("head", (0, 1.31, -1.070), .088, (1.2, .95, .8))
    limb("head", (0, 1.268, -.90), (0, 1.262, -1.065), .070, .064)
    # Tail, thick with hair underneath and tapering to a plume.
    ball("hips", (0, .99, .66), .15)
    for i in range(7):
        a = at("tail_%d" % i)
        limb("tail_%d" % i, a - Vector((0, 0, .08 if i == 0 else 0)), a + Vector((0, 0, .145)), .088 - .006 * i, .082 - .006 * i, steps=5)
        drop = .10 + .17 * sin(pi * min(1, (i + 1.2) / 7.4))
        for k in range(2):
            for s in (-1, 1):
                root = a + Vector((s * .018, -.03, .036 + .072 * k + .018 * s))
                lock("tail_%d" % i, root, root + Vector((s * .022, -drop * (.72 + .5 * ((i * 4 + k * 2 + (s > 0)) * .618034 % 1)), .13 + .012 * i)), .062, (.8, 1, 1))
    lock("tail_6", at("tail_6") + Vector((0, 0, .10)), at("tail_6") + Vector((0, -.05, .34)), .058)
    # The ruff: staggered locks from the throat down over the chest, longest in the middle.
    for i in range(34):
        t = i / 33
        u = (i * .618034) % 1 * 2 - 1
        long = (.15 + .10 * ((i * .381966) % 1)) * (1 - .35 * smooth(.6, 1, t))
        y = 1.20 - .46 * t
        x = u * (.17 + .06 * t)
        z = -.735 + .10 * t + .17 * u * u
        tip = Vector((x * (1.22 + .1 * t), y - long, z - .035 + .05 * abs(u)))
        lock("neck" if t < .45 else "chest", (x, y, z + .06), tip, .070 + .012 * (1 - abs(u)), (1, 1, .85))
    # Shorter hair carries it on between the forelegs.
    for i in range(16):
        t = i / 15
        u = (i * .618034) % 1 * 2 - 1
        y, z = .80 - .15 * t, -.60 + .20 * t + .05 * abs(u)
        lock("chest", (u * .12, y, z + .07), (u * .13, y - .10 - .05 * ((i * .381966) % 1), z + .02), .060)
    for s in (-1, 1):
        # Long hair behind the cheek, and a fringe along the belly.
        lock("neck", (s * .19, 1.23, -.52), (s * .285, .98, -.46), .09)
        lock("neck", (s * .20, 1.12, -.42), (s * .295, .88, -.34), .09)
        for i in range(5):
            z = -.10 + .115 * i
            lock("chest" if z < 0 else "waist" if z < .28 else "hips", (s * .125, .72, z), (s * .135, .575 + .012 * i, z + .10), .065)
    for side, s in (("l", -1), ("r", 1)):
        arm, elbow, wrist = (at(n + side) for n in ("arm_", "elbow_", "wrist_"))
        limb("arm_" + side, arm + Vector((-s * .02, .04, .02)), elbow, .175, .118)
        limb("elbow_" + side, elbow, wrist, .115, .102)
        # Feathers down the back of the foreleg.
        for i in range(5):
            root = elbow.lerp(wrist, .02 + .19 * i) + Vector((0, 0, .055))
            lock("elbow_" + side, root, root + Vector((s * .008, -.085, .125 - .016 * i)), .055, (.75, 1, 1))
        ball("wrist_" + side, wrist, .108)
        ball("wrist_" + side, (wrist.x, .105, -.385), .132, (1.02, .80, 1.12))
        for toe, along in ((-1.5, .035), (-.5, 0), (.5, 0), (1.5, .035)):
            ball("wrist_" + side, (wrist.x + toe * .052, .070, -.492 + along), .056, (.95, 1.12, 1.15))
        thigh, knee, hock = (at(n + side) for n in ("thigh_", "knee_", "hock_"))
        limb("thigh_" + side, thigh + Vector((-s * .02, .02, .02)), knee, .245, .165, (.90, 1, 1))
        limb("knee_" + side, knee, hock, .145, .094)
        # Breeches behind the thigh.
        for i in range(5):
            root = Vector((s * (.17 + .012 * i), .86 - .085 * i, .65 - .012 * i))
            lock("thigh_" + side, root, root + Vector((s * .012, -.17, .135 - .012 * i)), .085, (.85, 1, 1))
        limb("hock_" + side, hock, (s * .185, .115, .52), .094, .100)
        ball("foot_" + side, (s * .185, .102, .445), .128, (1.02, .80, 1.14))
        for toe, along in ((-1.5, .035), (-.5, 0), (.5, 0), (1.5, .035)):
            ball("foot_" + side, (s * .185 + toe * .051, .068, .340 + along), .055, (.95, 1.12, 1.15))
    return body.parts


def gold(p, n, own):
    """How pale the coat is here: cream on the feathers and belly, deeper on the back and ears."""
    whole = sum(own.values())

    def share(*names):
        return sum(w for b, w in own.items() if b.split("_")[0] in names) / whole
    pale = .22 - .22 * smooth(.2, .95, n.y)
    pale += .40 * share("chest", "neck") * smooth(-.40, -.66, p.z) * smooth(1.30, 1.10, p.y)
    pale += .45 * share("chest", "waist", "hips") * smooth(.92, .60, p.y)
    pale += .48 * share("tail") * smooth(.97, .80, p.y)
    pale += .48 * share("thigh") * smooth(.64, .80, p.z)
    pale += .40 * share("elbow") * smooth(-.24, -.16, p.z) + .26 * smooth(.24, .08, p.y)
    # The muzzle, the cheeks and a spot over each eye.
    head = share("head")
    pale += head * (.34 * smooth(-.84, -.96, p.z) + .22 * smooth(1.33, 1.22, p.y))
    return min(1, max(-.4, pale))


def eyes(skin):
    for side, s in (("l", -1), ("r", 1)):
        middle, yaw = at("lid_" + side), -s * EYE_TURN
        rings = []
        for i in range(9):
            a = 1.62 * i / 8
            ring = []
            for j in range(28):
                t = tau * j / 28
                x, y = sin(a) * cos(t), sin(a) * sin(t)
                ring.append((turned((x * EYE_RADIUS, y * EYE_RADIUS, -cos(a) * EYE_RADIUS), middle, yaw), 1.0, (EYE, 0), (x, y)))
            rings.append(ring[::-1])
        skin.surface(rings, "head")
        rings = []
        for i in range(8):
            a = .5 * pi * i / 7
            r = EYE_RADIUS * 1.045
            ring = []
            for j in range(26):
                t = tau * j / 26
                x, y, z = r * sin(a) * cos(t), r * cos(a), -r * sin(a) * sin(t)
                # The outer corner sits lower, for a gentle look.
                x, y = x * cos(.16) + s * y * sin(.16), y * cos(.16) - s * x * sin(.16)
                ring.append((turned((x, y, z), middle, yaw, .80), 1.0, (LID, i / 7), (0, 0)))
            rings.append(ring)
        skin.surface(rings, "lid_" + side)


def ears(skin, head):
    """Soft folded flaps that hang from the side of the crown to the jaw."""
    for side, s in (("l", -1), ("r", 1)):
        root = at("ear_" + side)
        rings = []
        for i in range(15):
            t = i / 14
            wide = .128 * (.30 + 1.0 * smooth(-.06, .40, t)) * (1 - smooth(.40, 1.10, t) ** 1.25) + .004
            thick = .040 * (1 - .35 * t) * (1 - t ** 6) + .003
            # Out over the skull, then down and a little forward against the cheek.
            out = .108 * (1 - (1 - min(1, t / .42)) ** 2) - .035 * smooth(.45, 1, t)
            middle = root + Vector((s * (out + .005), .035 - .37 * t ** 1.12, -.045 * t))
            ring = []
            for j in range(22):
                a = tau * j / 22
                x, z = sin(a) * thick, cos(a) * wide
                # The front edge curls in, and the hair makes the rim uneven.
                ripple = 1 + .09 * sin(6 * a + 11 * t) * smooth(.40, .8, t)
                p = middle + Vector((s * (x - .30 * abs(z) * smooth(.1, .6, t) * (z < 0) * .5), 0, z * ripple))
                # It lies on his head, never in it.
                under = head.ray_cast(Vector((s * 2, p.y, p.z)), Vector((-s, 0, 0)))[0]
                if under and i:
                    p.x = s * max(s * p.x, s * under.x + .015 + (thick if x > 0 else 0))
                ring.append((p, 1.0 if x > 0 else .82, (COAT, .02 - .20 * smooth(.02, .35, t) + .16 * smooth(.5, 1, t)), (p.z, p.y)))
            rings.append(ring if s < 0 else ring[::-1])
        skin.surface(rings, "ear_" + side)


def egg(skin, bone, middle, radii, color, tag, shape=None, rows=8, sides=18):
    rings = []
    for i in range(rows + 1):
        a = pi * i / rows
        ring = []
        for j in range(sides):
            t = tau * j / sides
            q = Vector((sin(a) * cos(t), sin(a) * sin(t), -cos(a)))
            if shape:
                q = shape(q)
            p = Vector(middle) + Vector((q.x * radii[0], q.y * radii[1], q.z * radii[2]))
            ring.append((p, color(q) if callable(color) else color, tag, (p.z, p.y)))
        rings.append(ring[::-1])
    skin.surface(rings, bone)


def mouth(skin):
    """The lower jaw, the dark inside of the mouth, and a tongue."""
    jaw = Flesh()
    jaw.limb("jaw", (0, 1.205, -.80), (0, 1.196, -1.02), .080, .060, (1.12, .58, 1))
    for s in (-1, 1):
        jaw.limb("jaw", (s * .088, 1.245, -.76), (s * .040, 1.198, -1.02), .060, .048, (1, .62, 1))
    jaw.ball("jaw", (0, 1.196, -1.035), .056, (1.1, .72, .9))
    points, faces, ways = fuse([(c, r, s) for _, c, r, s in jaw.parts], .012, 1400, 0.0, 1)
    # Dark skin along the rim and the floor of the mouth, with an edge of its own.
    inside = [smooth(.35, .75, n.y) * smooth(-.78, -.84, p.z) for p, n in zip(points, ways)]
    known, cuts = {}, {}

    def cut(a, b):
        """The point between two others where the dark skin begins."""
        key = min(a, b), max(a, b)
        if key not in cuts:
            t = (.5 - inside[a]) / (inside[b] - inside[a])
            cuts[key] = len(points)
            points.append(points[a].lerp(points[b], t))
            ways.append(ways[a].lerp(ways[b], t).normalized())
        return cuts[key]

    def corner(i, is_dark):
        if (i, is_dark) not in known:
            p = points[i]
            shade, tag = ((.33, .19, .22), (PLAIN, 0)) if is_dark else (.96, (COAT, .72))
            known[i, is_dark] = skin.point(p, ways[i], shade, tag, (p.z + .8 * p.x, p.y), {"jaw": 1})
        return known[i, is_dark]
    for f in faces:
        sides = {True: [], False: []}
        for k, a in enumerate(f):
            b = f[(k + 1) % len(f)]
            sides[inside[a] > .5].append(a)
            if (inside[a] > .5) != (inside[b] > .5):
                edge = cut(a, b)
                sides[True].append(edge)
                sides[False].append(edge)
        for is_dark, ring in sides.items():
            for k in range(1, len(ring) - 1):
                skin.faces.append(tuple(corner(i, is_dark) for i in (ring[0], ring[k], ring[k + 1])))
    egg(skin, "head", (0, 1.250, -.880), (.075, .024, .12), (.33, .17, .21), (PLAIN, 0))

    def spoon(q):
        # A groove down the middle, wider towards the tip.
        return Vector((q.x * (1 - .22 * q.z), q.y - .20 * (1 - abs(q.x)) ** 2 * (q.y > 0) - 2.2 * max(0, -q.z - .2) ** 2, q.z))
    egg(skin, "tongue", (0, 1.236, -.975), (.056, .021, .125), lambda q: (.93, .50, .53) if q.y > 0 else (.80, .40, .45), (PLAIN, 0), spoon, 12)


def nose(skin):
    def shape(q):
        # Wide and square on top, narrow below, with two nostrils.
        return Vector((q.x * (1 + .34 * q.y), q.y * (1 - .12 * q.x * q.x), q.z))

    def color(q):
        hole = smooth(.34, .16, ((abs(q.x) - .52) ** 2 + (q.y + .10) ** 2) ** .5) * (q.z < 0)
        return mix((.225, .165, .185), (.09, .06, .08), hole)
    egg(skin, "head", (0, 1.366, -1.122), (.074, .052, .048), color, (PLAIN, 0), shape, 12, 26)


def main():
    parts = flesh()
    points, faces, ways = fuse([(c, r, s) for _, c, r, s in parts], .0165, 24000, 0.0, 1)
    light = creases(points, faces, ways, .45)
    weights = bind(points, faces, parts)
    skin = Skin(JOINTS)
    face = BVHTree.FromPolygons(points, faces)
    for p, n, own, open_sky in zip(points, ways, weights, light):
        # The line down from the nose to the lips.
        line = smooth(.0085, .003, abs(p.x)) * smooth(-1.10, -1.13, p.z) * smooth(1.215, 1.24, p.y)
        skin.point(p, n, (.60 + .40 * open_sky) * (1 - .5 * line), (COAT, gold(p, n, own)), (p.z + .8 * p.x, p.y), own)
    skin.faces = [tuple(f) for f in faces]
    print("front of the muzzle:", face.ray_cast(Vector((0, 1.33, -3)), Vector((0, 0, 1)))[0])
    ears(skin, face)
    eyes(skin)
    nose(skin)
    mouth(skin)
    skin.save(OUT)
    print("junior: %d points, %d triangles, %.2f high" % (len(skin.rows["POSITION"]), len(skin.faces), max(p[1] for p in skin.rows["POSITION"])))


if __name__ == "__main__":
    main()
