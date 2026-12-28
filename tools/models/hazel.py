"""Hazel, the American red squirrel: a round little body, a brush of a tail, and a pinecone to nibble.

Needs Blender's Python for the remeshing. Run it with
    blender --background --python tools/models/hazel.py
or with Python 3 after "pip install bpy". src/world/hazel_model.gd poses her by the names of JOINTS.
She is modeled twice as large as she stands in the garden.
"""
import sys
from math import cos, hypot, pi, sin, tau
from pathlib import Path

import bpy  # noqa: F401  Loads the modules below.
from mathutils import Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
from coats import Locks, clump, eyelid, raise_locks, smile  # noqa: E402
from junior import egg  # noqa: E402
from pets import Flesh, Skin, bind, turned  # noqa: E402
from sculpted import creases, fuse, mix, smooth  # noqa: E402

OUT = Path(__file__).resolve().parents[2] / "assets/models/wildlife/hazel.glb"

# Read by the shader: fur whose color is painted here, a dark shining eye, and paint that is used as it is.
FUR, EYE, PLAIN = (76, 0), (77, 0), (73, 0)

LINKS, LINK = 7, .135
# name: (parent, where it turns)
JOINTS = {
    "hips": (None, (0, .47, .24)),
    "waist": ("hips", (0, .52, .04)),
    "chest": ("waist", (0, .48, -.16)),
    "neck": ("chest", (0, .53, -.30)),
    "head": ("neck", (0, .580, -.375)),
    "cone": ("chest", (0, .40, -.42)),
}
for i in range(LINKS):
    JOINTS["tail_%d" % i] = ("tail_%d" % (i - 1) if i else "hips", (0, .50, .40 + LINK * i))
for side, s in (("l", -1), ("r", 1)):
    JOINTS.update({
        "arm_" + side: ("chest", (s * .115, .42, -.21)),
        "elbow_" + side: ("arm_" + side, (s * .125, .245, -.13)),
        "wrist_" + side: ("elbow_" + side, (s * .105, .085, -.21)),
        "thigh_" + side: ("hips", (s * .135, .42, .22)),
        "knee_" + side: ("thigh_" + side, (s * .175, .26, .05)),
        "hock_" + side: ("knee_" + side, (s * .150, .115, .31)),
        "foot_" + side: ("hock_" + side, (s * .150, .055, .15)),
        "ear_" + side: ("head", (s * .118, .825, -.410)),
        "eye_" + side: ("head", (s * .103, .698, -.539)),
        "lid_" + side: ("head", (s * .103, .698, -.539)),
    })
EYE_RADIUS = .056
EYE_TURN = .72
# Her eyes are set in a little flat. A closed lid turns this far down, in degrees, and sinks back this
# far. hazel_model.gd uses the same.
EYE_DEPTH, LID_DROP, LID_SINK = .86, 134, .022

RUST, DEEP, GLOW = (.62, .305, .145), (.385, .185, .100), (.80, .46, .22)
CREAM, STRIPE, TIP, PINK = (.95, .89, .77), (.20, .115, .085), (.93, .70, .43), (.80, .52, .44)


def at(name):
    return Vector(JOINTS[name][1])


def full(i):
    """How thick the brush is at a joint."""
    return .064 + .082 * smooth(-.4, 4.2, i) - .070 * smooth(4.9, 7.2, i)


def flesh():
    body = Flesh()
    ball, limb = body.ball, body.limb

    def lock(bone, a, b, wide, flat=(1, 1, 1), steps=7, tip=.010):
        limb(bone, a, b, wide, tip, flat, steps)

    # A pear: narrow at the shoulders, with a round behind.
    limb("hips", (0, .42, .27), (0, .44, .14), .222, .215, (1.0, 1, 1))
    limb("waist", (0, .445, .12), (0, .455, -.02), .212, .196)
    limb("chest", (0, .45, -.06), (0, .455, -.21), .184, .172)
    limb("neck", (0, .48, -.23), (0, .66, -.40), .172, .160)
    ball("neck", (0, .580, -.275), .138, (1.05, 1, 1))
    # A wide head with full cheeks and a short, blunt nose.
    ball("head", (0, .675, -.415), .180, (1.05, .98, 1.0))
    ball("head", (0, .705, -.395), .165, (1.02, .96, 1))
    for s in (-1, 1):
        ball("head", (s * .082, .612, -.470), .098, (1.0, .92, 1))
        ball("head", (s * .062, .782, -.450), .050, (1.2, .6, 1))
        limb("head", (s * .034, .628, -.530), (s * .020, .616, -.615), .064, .044, (1, .9, 1), 5)
    limb("head", (0, .678, -.525), (0, .650, -.627), .066, .040, (1.05, .92, 1), 6)
    ball("head", (0, .595, -.570), .044, (1.1, .75, 1))
    # The bib between her arms.
    for i in range(9):
        t = i / 8
        u = (i * .618034) % 1 * 2 - 1
        root = Vector((u * .085, .56 - .19 * t, -.365 + .085 * t + .05 * u * u))
        lock("neck" if t < .35 else "chest", root + Vector((0, 0, .05)), root + Vector((u * .012, -.085, -.004)), .052)
    # The brush. Broad soft locks part to both sides of it, and those on its surface are raised in main().
    ball("hips", (0, .47, .40), .090)
    for i in range(LINKS):
        a = at("tail_%d" % i)
        limb("tail_%d" % i, a, a + Vector((0, 0, LINK)), full(i), full(i + 1), (1.30, .84, 1), 5)
        for k in range(2):
            for s in (-1, 1):
                wide = full(i + k / 2)
                root = a + Vector((s * wide * .80, 0, LINK * (k / 2 + .12 * s)))
                lock("tail_%d" % i, root, root + Vector((s * wide * .50, .012 * (-1) ** k, .150)), .068, (1, 1, 1), 7, .026)
    end = at("tail_6") + Vector((0, 0, LINK))
    limb("tail_6", end - Vector((0, 0, .06)), end + Vector((0, 0, .08)), .086, .046, (1.2, .8, 1))
    for k in (-1, 0, 1):
        lock("tail_6", end + Vector((k * .055, 0, -.03)), end + Vector((k * .050, 0, .15 - .035 * abs(k))), .062, tip=.026)
    for side, s in (("l", -1), ("r", 1)):
        arm, elbow, wrist = (at(n + side) for n in ("arm_", "elbow_", "wrist_"))
        limb("arm_" + side, arm + Vector((-s * .02, .02, .02)), elbow, .092, .060)
        limb("elbow_" + side, elbow, wrist, .058, .041)
        ball("wrist_" + side, (wrist.x, .050, wrist.z - .026), .046, (1.02, .84, 1.05))
        # Four short fingers that curl.
        for k in range(4):
            u = (k - 1.5) / 1.5
            limb("wrist_" + side, (wrist.x + u * .029, .046, wrist.z - .044), (wrist.x + u * .034, .021, wrist.z - .080 + .012 * u * u), .0180, .0165, steps=6)
        thigh, knee, hock, foot = (at(n + side) for n in ("thigh_", "knee_", "hock_", "foot_"))
        limb("thigh_" + side, thigh + Vector((-s * .01, -.01, .02)), knee, .158, .088, (.74, 1, 1))
        limb("knee_" + side, knee, hock, .076, .046)
        limb("hock_" + side, hock, foot, .046, .042, (1, .92, 1))
        ball("foot_" + side, (foot.x, .046, foot.z - .020), .048, (1.0, .78, 1.2))
        for k in range(5):
            u = (k - 2) / 2
            limb("foot_" + side, (foot.x + u * .030, .040, foot.z - .040), (foot.x + u * .044, .022, foot.z - .112 + .026 * u * u), .0190, .0180, steps=6)
        # Round ears. Their tufts are single hairs, in details().
        ear = at("ear_" + side)
        tip = ear + Vector((s * .024, .070, .010))
        limb("ear_" + side, ear + Vector((-s * .006, -.045, 0)), ear.lerp(tip, .50), .062, .062, (1, 1, .50), 6)
        limb("ear_" + side, ear.lerp(tip, .45), tip, .060, .036, (1, 1, .50), 6)
    return body.parts


def ripple(p):
    return .5 + .5 * sin(p.x * 31 + 3 * sin(p.z * 13) + p.y * 17)


def coat(p, n, own, along=0.0):
    """The painted color of the fur. "along" is how far down its lock a place is."""
    whole = sum(own.values())

    def share(*names):
        return sum(w for b, w in own.items() if b.split("_")[0] in names) / whole
    tail, head, torso = share("tail"), share("head"), share("hips", "waist", "chest", "neck")
    legs = share("arm", "elbow", "thigh", "knee")
    color = mix(RUST, DEEP, .50 * smooth(.25, 1, n.y) * (1 - tail) + .16 * ripple(p))
    # White underneath, with the black line of summer along her side.
    side = p.y - (.400 + .085 * smooth(-.10, -.34, p.z) + .10 * smooth(-.24, -.36, p.z)) + .016 * (ripple(p) - .5)
    low = smooth(.012, -.012, side) * torso * smooth(.55, -.05, n.y)
    line = smooth(.030, .017, abs(side - .020)) * smooth(.26, .19, abs(p.z + .02)) * torso * smooth(.35, .7, abs(n.x))
    color = mix(color, STRIPE, .92 * line)
    color = mix(color, CREAM, min(1, low))
    inner = smooth(.25, .75, -n.x * (1 if p.x > 0 else -1)) * legs
    color = mix(color, CREAM, .85 * inner)
    # A pale chin, cheeks and ring around each eye.
    if head > .02:
        color = mix(color, CREAM, head * smooth(.630, .595, p.y + .16 * smooth(-.47, -.36, p.z)) * smooth(.55, -.05, n.y))
        color = mix(color, GLOW, .5 * head * smooth(-.535, -.595, p.z) * smooth(.62, .66, p.y))
        q = p - at("lid_l" if p.x < 0 else "lid_r")
        ring = hypot(q.y - .004, hypot(q.x, q.z)) / EYE_RADIUS
        color = mix(color, CREAM, .92 * head * smooth(1.62, 1.36, ring))
    ear = share("ear")
    if ear > .4:
        s = -1 if p.x < 0 else 1
        up = p.y - JOINTS["ear_l"][1][1]
        hollow = smooth(.35, .75, -n.z) * smooth(.030, .014, abs(p.x - s * (.118 + .22 * max(0, up)))) * smooth(.064, .046, up)
        color = mix(color, PINK, .8 * hollow * ear)
        color = mix(color, STRIPE, .75 * smooth(.074, .104, up))
    # Along the brush: rust in the middle, then darker, and pale only at the tips of the outer locks.
    if tail > .02:
        out = (abs(p.x) / 1.30 + .20 * abs(p.y - .50)) / full((p.z - .40) / LINK)
        far = smooth(.44, .62, p.z)
        color = mix(color, DEEP, .75 * tail * far * smooth(.45, .80, out) * (1 - .6 * along))
        color = mix(color, TIP, .95 * tail * max(far * smooth(.86, 1.10, out), smooth(1.30, 1.42, p.z)) * (.50 + .50 * smooth(.15, .80, along)))
    return mix(color, GLOW, .45 * share("wrist", "foot", "hock"))


def lie(p, own):
    """Which way the hair lies: back from the nose, along the back, down the front, and out along the brush."""
    whole = sum(own.values())
    total = Vector()
    for bone, w in own.items():
        kind = bone.split("_")[0]
        if kind == "head":
            way = (p - Vector((0, .655, -.70))).normalized() + Vector((0, -.1, .3))
        elif kind == "neck":
            way = Vector((p.x, -.7, .7)) if p.z > -.36 else Vector((p.x * 1.5, -1, .05))
        elif kind in ("hips", "waist", "chest"):
            way = Vector((0, -.45, 1))
        elif kind == "tail":
            way = Vector((p.x * 1.8, 0, 1))
        elif kind == "ear":
            way = Vector((0, 1, .2))
        elif kind in ("wrist", "foot"):
            way = Vector((0, -.5, -1))
        else:
            way = Vector((0, -1, .25))
        total += way.normalized() * (w / whole)
    return total + Vector((0, -.01, .01))


def eyes(skin, fur, face):
    for side, s in (("l", -1), ("r", 1)):
        middle, yaw = at("lid_" + side), -s * EYE_TURN
        rings = []
        for i in range(9):
            a = 1.62 * i / 8
            rings.append([(turned((sin(a) * cos(tau * j / 28) * EYE_RADIUS, sin(a) * sin(tau * j / 28) * EYE_RADIUS, -cos(a) * EYE_RADIUS * EYE_DEPTH), middle, yaw),
                           1.0, EYE, (sin(a) * cos(tau * j / 28), sin(a) * sin(tau * j / 28))) for j in range(28)][::-1])
        skin.surface(rings, "eye_" + side)

        def furry(places, ways):
            """The pale ring of the eye goes on over the lid, with a warmer fold on top."""
            light = fur.lay(places, ways)[2].tolist()
            return [tuple(c * (.84 + .14 * k) for c in mix(CREAM, GLOW, .08 + .30 * smooth(.45, 1.0, (p.y - middle.y) / EYE_RADIUS))) for p, k in zip(places, light)]
        eyelid(skin, "lid_" + side, middle, yaw, EYE_RADIUS * 1.045, furry, STRIPE, PLAIN, 1.22, LID_DROP, face, LID_SINK, s * .12)


def tube(skin, bone, line, wide, color):
    rings = []
    for i, p in enumerate(line):
        along = (line[min(i + 1, len(line) - 1)] - line[max(i - 1, 0)]).normalized()
        across = along.cross(Vector((0, 1, .01))).normalized()
        up = across.cross(along)
        r = wide * (1 - i / (len(line) - 1)) + .0008
        rings.append([(p + across * r * cos(tau * j / 6) + up * r * sin(tau * j / 6), color, PLAIN, (0, 0)) for j in range(6)])
    skin.surface(rings, bone)


def details(skin, face):
    def claw(bone, x, y, z):
        """From just inside the end of a toe."""
        hit = face.ray_cast(Vector((x, y, z - .12)), Vector((0, 0, 1)), .2)[0]
        a = Vector((x, y, (hit.z if hit else z) + .007))
        tube(skin, bone, [a, a + Vector((0, -.002, -.009)), a + Vector((0, -.008, -.016))], .0056, (.27, .19, .16))

    egg(skin, "head", (0, .662, -.667), (.024, .018, .017), lambda q: mix((.36, .20, .18), (.15, .08, .08), smooth(.4, .1, hypot(abs(q.x) - .5, q.y + .2)) * (q.z < 0)), PLAIN)
    smile(skin, "head", face, .648, .622, .044, .013, .0034, (.24, .13, .11), PLAIN)
    for s in (-1, 1):
        for k in range(3):
            root = Vector((s * (.036 + .004 * k), .636 - .009 * k, -.628 + .012 * k))
            way = Vector((s * .17, .040 - .034 * k, .020 + .014 * k))
            tube(skin, "head", [root + way * (i / 7) - Vector((0, .055 * (i / 7) ** 2, 0)) for i in range(8)], .0019, (.36, .25, .20))
    for side, s in (("l", -1), ("r", 1)):
        wrist, foot = at("wrist_" + side), at("foot_" + side)
        for k in range(4):
            u = (k - 1.5) / 1.5
            claw("wrist_" + side, wrist.x + u * .034, .021, wrist.z - .1)
        for k in range(5):
            u = (k - 2) / 2
            claw("foot_" + side, foot.x + u * .044, .022, foot.z - .1)
        ear = at("ear_" + side)
        for k in range(5):
            u = (k - 2) / 2
            root = ear + Vector((s * (.024 + .020 * u), .076 - .014 * u * u, .010))
            clump(skin, "ear_" + side, root, (s * (.12 + .30 * u), 1, .15), (s * u, 0, .3), .076 - .016 * abs(u), .0145,
                  lambda t, v: (tuple(c * (.85 + .35 * t) for c in STRIPE), FUR), .7, .10)


def cone(skin):
    """A pinecone across her chest: woody scales in a spiral, each with a pale lip."""
    middle, rows, around = at("cone"), 40, 48
    rings = []
    for i in range(rows + 1):
        t = i / rows
        body = .062 * sin(pi * min(1, max(0, t)) ** .80) ** .75 + .001
        ring = []
        for j in range(around):
            a = tau * j / around
            # Eight scales to a row, each row half a scale further round.
            row = t * 8.5
            turn = (a / tau * 8 + .5 * int(row)) % 1
            lip = (row % 1) * (1 - (2 * turn - 1) ** 2) ** .5
            r = body * (.80 + .34 * lip)
            tone = mix((.30, .17, .10), (.62, .40, .22), lip)
            tone = mix(tone, (.80, .60, .37), smooth(.72, .92, lip))
            ring.append((middle + Vector((.105 - .21 * t, r * cos(a), r * sin(a))), tone, PLAIN, (0, 0)))
        rings.append(ring)
    skin.surface(rings, "cone")


def main():
    parts = flesh()
    points, faces, ways = fuse([(c, r, s) for _, c, r, s in parts], .0078, 58000, 0.0, 1)
    weights = bind(points, faces, parts)
    # The whole face goes with the head, however far that turns.
    for p, own in zip(points, weights):
        face = smooth(-.44, -.52, p.z) * smooth(.52, .57, p.y) * sum(own.values())
        if face > 0 and "head" in own:
            for bone in own:
                own[bone] = own[bone] * (1 - face / sum(own.values())) if bone != "head" else max(own[bone], face)
        # So do the fingers with the hand, which bends more sharply than the arm.
        hand = "wrist_l" if p.x < 0 else "wrist_r"
        wrist = at(hand)
        share = smooth(wrist.z + .004, wrist.z - .030, p.z) * smooth(.105, .085, p.y) * (abs(p.x - wrist.x) < .10 and p.z > wrist.z - .15)
        if share > 0:
            whole = sum(own.values())
            for bone in list(own):
                own[bone] *= 1 - share
            own[hand] = own.get(hand, 0) + share * whole
    light = creases(points, faces, ways, .20)
    skin = Skin(JOINTS)
    face = BVHTree.FromPolygons(points, faces)

    def share(own, *names):
        return sum(w for b, w in own.items() if b.split("_")[0] in names) / sum(own.values())
    short = [share(own, "head", "wrist", "foot", "ear") for own in weights]
    brush = [share(own, "tail") for own in weights]
    fur = Locks(points, ways, [lie(p, own) for p, own in zip(points, weights)], [.031 - .010 * k + .008 * t for k, t in zip(short, brush)], 4.0)
    which, height, shine, spots = fur.lay(points, ways)
    raised, lit = raise_locks(points, faces, ways, height, [.0052 - .0036 * k + .0055 * t for k, t in zip(short, brush)])
    for i, (p, n, own, open_sky) in enumerate(zip(points, ways, weights, light)):
        k = which[i]
        # Half its own color and half that of its lock's root, so that the edges are ragged like hair.
        color = mix(coat(p, n, own, float(spots[i][1] / fur.long_of[k])), coat(Vector(fur.root[k]), Vector(fur.up[k]), weights[fur.chosen[k]]), .35 * (1 - brush[i]) * (1 - .6 * short[i]))
        low = .70 + .16 * short[i]
        shade = (.60 + .40 * open_sky) * (low + (1.05 - low) * float(shine[i])) * (.96 + .08 * float(fur.tone[k]))
        skin.point(raised[i], lit[i], tuple(min(1, c * shade) for c in color), FUR, tuple(spots[i]), own)
    skin.faces = [tuple(f) for f in faces]
    print("side of the head at the eye:", face.ray_cast(Vector((1, .765, -.56)), Vector((-1, 0, 0)))[0])
    eyes(skin, fur, face)
    details(skin, face)
    cone(skin)
    skin.save(OUT)
    print("hazel: %d points, %d triangles" % (len(skin.rows["POSITION"]), len(skin.faces)))


if __name__ == "__main__":
    main()
