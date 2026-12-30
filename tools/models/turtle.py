"""The box turtle: an ornate box turtle of the prairie, with a shell she can close.

Needs Blender's Python for the remeshing. Run it with
    blender --background --python tools/models/turtle.py
or with Python 3 after "pip install bpy". src/world/turtle_model.gd poses her by the names of JOINTS.
"""
import sys
from math import atan2, cos, hypot, pi, sin, tau
from pathlib import Path

import bpy  # noqa: F401  Loads the modules below.
from mathutils import Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
from coats import eyelid, raise_locks, smile  # noqa: E402
from kit.core import mix, smooth  # noqa: E402
from kit.stone import creases, fuse  # noqa: E402
from pets import Flesh, Skin, bind, turned  # noqa: E402

OUT = Path(__file__).resolve().parents[2] / "assets/models/wildlife/turtle.glb"

# Read by the shader: a shining brown eye, and paint that is used as it is. A plate of the shell has 74,
# its own number, and where a point lies on it, so that the rays can be drawn finely.
EYE, PLAIN = (71, 0), (73, 0)

# name: (parent, where it turns)
JOINTS = {
    "shell": (None, (0, .16, 0)),
    "neck": ("shell", (0, .175, -.16)),
    "head": ("neck", (0, .245, -.385)),
    "tail": ("shell", (0, .115, .27)),
    "front": ("shell", (0, .080, -.025)),
    "back": ("shell", (0, .080, -.015)),
    "leaf": ("shell", (0, .42, .02)),
}
for side, s in (("l", -1), ("r", 1)):
    JOINTS.update({
        "arm_" + side: ("shell", (s * .150, .125, -.185)),
        "hand_" + side: ("arm_" + side, (s * .238, .062, -.262)),
        "leg_" + side: ("shell", (s * .160, .145, .165)),
        "foot_" + side: ("leg_" + side, (s * .222, .056, .235)),
        "eye_" + side: ("head", (s * .059, .298, -.480)),
        "lid_" + side: ("head", (s * .059, .298, -.480)),
    })
EYE_RADIUS = .039
EYE_TURN = .60
# How far a closed lid turns down, in degrees, and how far it sinks back. turtle_model.gd uses the same.
LID_DROP, LID_SINK = 130, .019

LONG, BROAD, HIGH, RIM = .355, .285, .415, .125
WARM = (.40, .255, .150)
HIDE, PALE, SPOT = (.47, .43, .29), (.80, .73, .50), (.95, .74, .31)
# The middles of the big plates, five down the back and four on each side, seen from above.
PLATES = [(0, v) for v in (-.74, -.38, 0, .38, .74)] + [(s * u, v) for s in (-1, 1) for u, v in ((.50, -.55), (.60, -.19), (.60, .19), (.50, .56))]
EDGES = 23


def at(name):
    return Vector(JOINTS[name][1])


def plate(u, v):
    """The plate that this point of the shell belongs to: how far from the seam, how far from its
    middle, the way round it, and which one."""
    q = hypot(u, v)
    turn = atan2(u, -v)
    if q > .86:
        step = (turn / tau * EDGES) % 1
        away = min(step, 1 - step) * tau / EDGES * q
        return min(away, (q - .86)), (q - .80) * .9, abs(step - .5) * 2.4, 100 + int(turn / tau * EDGES + EDGES)
    gaps = sorted((hypot((u - a) * 1.02, v - b), i) for i, (a, b) in enumerate(PLATES))
    seam = min((gaps[1][0] - gaps[0][0]) * .5, .86 - q)
    a, b = PLATES[gaps[0][1]]
    # The rays spring from the top of each plate, where it was when she hatched.
    a, b = a * .86, b * .94
    return seam, hypot(u - a, v - b), atan2(u - a, v - b), gaps[0][1]


def meridian(rows):
    """Steps of equal length from the top of the shell to its rim: how far out, and how high."""
    fine = [(sin(pi / 2 * i / 600) ** .84, cos(pi / 2 * i / 600) ** .80) for i in range(601)]
    run = [0]
    for (q, h), (q2, h2) in zip(fine, fine[1:]):
        run.append(run[-1] + hypot((q2 - q) * (LONG + BROAD) / 2, (h2 - h) * (HIGH - RIM)))
    steps, k = [], 0
    for i in range(rows + 1):
        while k < 600 and run[k] < run[-1] * i / rows - 1e-9:
            k += 1
        steps.append(fine[k])
    return steps


def shell(skin):
    rows, around = 80, 184
    rings, smoothed, profile = [], [], meridian(rows)
    for i in range(rows + 1):
        q, rise = profile[i]
        ring = []
        for j in range(around):
            t = tau * j / around
            u, v = sin(t) * q, -cos(t) * q
            # The plates are laid out along the curve of the shell, so they are as tall on the sides.
            seam, away, turn, which = plate(sin(t) * i / rows, -cos(t) * i / rows)
            # Broader behind, with a rim that lifts over her head and flares over her legs.
            x = u * BROAD * (1 + .07 * smooth(-.4, .7, v)) * (1 + .055 * smooth(.88, 1, q))
            z = v * LONG * (1 + .035 * smooth(.88, 1, q)) + .012
            rim = RIM + .040 * smooth(-.70, -1, v) * smooth(.6, .1, abs(u)) + .012 * smooth(.72, 1, v)
            y = rim + (HIGH - rim) * rise
            out = Vector((u * .8, .25 + rise, v * .8)).normalized()
            smoothed.append(Vector((x, y, z)) + out * .014)
            groove = smooth(.0, .040, seam)
            # Each plate is a low cushion with a few growth lines.
            swell = .0125 * groove + .0065 * smooth(.30, .0, away) * (which < 100)
            swell += .0011 * sin(seam * 150) * smooth(.035, .06, seam) * smooth(.17, .12, seam)
            p = Vector((x, y, z)) + out * swell
            shade = .42 + .58 * groove
            if which < 100:
                ring.append((p, shade, (74, which / 13), (away * sin(turn), away * cos(turn))))
            else:
                ring.append((p, shade, (75, sin(which * 5.1) * .5 + .5), (turn, away)))
        rings.append(ring[::-1])
    # The rim rolls under, and the inside is dark.
    for shrink, up, tone in ((.985, -.012, .60), (.93, -.004, .48), (.80, .05, .32), (.45, .20, .2), (.02, .235, .2)):
        rings.append([(Vector((p.x * shrink, min(p.y, .19) + up, (p.z - .012) * shrink + .012)), tone, tag, spot) for p, _, tag, spot in rings[rows]])
    skin.surface(rings, "shell")
    # The same dome without its grooves, for a leaf to lie on.
    return BVHTree.FromPolygons(smoothed, [
        (i * around + j, i * around + (j + 1) % around, (i + 1) * around + (j + 1) % around, (i + 1) * around + j) for i in range(rows) for j in range(around)])


def belly(skin):
    """The two halves of the belly shell, on a hinge across the middle."""
    for bone, way in (("front", -1), ("back", 1)):
        hinge = at(bone).z
        reach = .318 if way < 0 else .335
        rings = []
        for i in range(29):
            a = pi * i / 28
            ring = []
            for j in range(96):
                t = tau * j / 96
                # Half an oval, flat along the hinge.
                e = sin(a) ** .5
                x = cos(t) * e
                z = sin(t) * e
                z = (z + 1) / 2
                wide = .222 * (1 - .52 * z ** 3.2)
                p = Vector((x * wide, .080 + .016 * cos(a) + .012 * z * z, hinge + way * z * reach))
                seam = min(abs(p.x), abs(z - .52) * .3 + .004 * abs(x))
                # Dark, with yellow lines that spread from the middle of each plate, as on her back.
                row = .26 if z < .52 else .74
                rays = sin(atan2(abs(p.x) - .085, (z - row) * reach) * 7 + row * 5)
                color = mix((.21, .135, .090), (.90, .70, .33), smooth(.0, .012, seam) * smooth(.15, .65, rays))
                ring.append((p, color, PLAIN, (p.z, p.x)))
            rings.append(ring if way > 0 else ring[::-1])
        skin.surface(rings, bone)


def flesh():
    body = Flesh()
    ball, limb = body.ball, body.limb
    # All of this is inside the shell.
    limb("shell", (0, .175, -.11), (0, .17, .15), .098, .10, (1.55, .82, 1))
    limb("neck", (0, .172, -.14), (0, .228, -.350), .080, .064, (1.05, 1, 1))
    # Loose folds where the neck goes in.
    ball("neck", (0, .182, -.205), .088, (1.08, .98, .42))
    ball("neck", (0, .200, -.258), .078, (1.06, .98, .40))
    # A blunt head with full cheeks, a flat crown and a small hooked beak.
    ball("head", (0, .270, -.412), .096, (1.03, .94, 1.0))
    ball("head", (0, .288, -.445), .078, (1.08, .86, 1.0))
    for s in (-1, 1):
        ball("head", (s * .042, .240, -.440), .060, (1.02, .86, 1.08))
        ball("head", (s * .046, .339, -.446), .031, (1.15, .60, 1.1))
        limb("head", (s * .030, .262, -.480), (s * .012, .256, -.522), .046, .032, (1, .86, 1), 5)
    limb("head", (0, .272, -.480), (0, .262, -.530), .046, .027, (1.05, .86, 1), 5)
    # The hook, and a lower beak that sits behind it.
    ball("head", (0, .240, -.541), .013, (1.1, 1.5, .8))
    limb("head", (0, .216, -.440), (0, .220, -.506), .044, .028, (1.1, .66, 1), 5)
    limb("tail", (0, .128, .245), (0, .062, .392), .036, .011, steps=8)
    for side, s in (("l", -1), ("r", 1)):
        arm, hand = at("arm_" + side), at("hand_" + side)
        limb("arm_" + side, arm + Vector((-s * .03, .01, .02)), arm.lerp(hand, .55), .064, .052)
        limb("arm_" + side, arm.lerp(hand, .5), hand, .052, .049)
        limb("hand_" + side, hand, (s * .246, .036, -.285), .050, .043, (1.05, .84, 1.1), 4)
        for k in range(5):
            u = (k - 2) / 2
            ball("hand_" + side, (s * (.246 + .036 * u * -1), .024, -.318 + .016 * u * u), .0150, (.9, .95, 1.25))
        leg, foot = at("leg_" + side), at("foot_" + side)
        limb("leg_" + side, leg + Vector((-s * .03, .01, -.02)), leg.lerp(foot, .55), .078, .066)
        limb("leg_" + side, leg.lerp(foot, .5), foot, .066, .053)
        limb("foot_" + side, foot, (s * .230, .036, .232), .053, .045, (1.05, .84, 1.15), 4)
        for k in range(4):
            u = (k - 1.5) / 1.5
            ball("foot_" + side, (s * (.232 + .031 * u), .024, .180 + .012 * u * u), .0165, (.9, .95, 1.25))
    return body.parts


def scales(p, size, seed):
    """Soft scales: how far from the edge of one, and its own number."""
    best = []
    a, b, c = p.x / size + seed, p.y / size, p.z / size
    ia, ib, ic = round(a), round(b), round(c)
    for i in range(-1, 2):
        for j in range(-1, 2):
            for k in range(-1, 2):
                x, y, z = ia + i, ib + j, ic + k
                h = sin(x * 127.1 + y * 311.7 + z * 74.7) * 43758.5453 % 1
                g = sin(x * 269.5 + y * 183.3 + z * 246.1) * 43758.5453 % 1
                f = sin(x * 113.5 + y * 271.9 + z * 124.6) * 43758.5453 % 1
                best.append((hypot(a - x - .55 * (h - .5), b - y - .55 * (g - .5), c - z - .55 * (f - .5)), h))
    best.sort()
    return best[1][0] - best[0][0], best[0][1]


def pebbled(p, own):
    """The scale at this place: how far inside it, and its own number. They are largest on the legs."""
    whole = sum(own.values())
    legs = sum(w for b, w in own.items() if b.split("_")[0] in ("arm", "hand", "leg", "foot")) / whole
    return scales(p, .036 if legs > .5 else .027, 3.0), legs, own.get("head", 0) / whole


def hide(p, own):
    """Olive skin in round scales. Some are butter yellow as a whole, most of them on the front of the legs."""
    (gap, number), legs, head = pebbled(p, own)
    whole = sum(own.values())
    front = head * smooth(-.440, -.485, p.z)
    own_tone = .90 + .22 * (number * 7 % 1)
    color = tuple(c * own_tone for c in HIDE)
    chance = .24 + .36 * legs * smooth(.04, -.06, p.z) + .14 * head
    color = mix(color, SPOT, .92 * (number < chance) * smooth(.03, .16, gap) * (1 - .55 * front))
    color = mix(color, tuple(c * .58 for c in HIDE), .85 * smooth(.16, .03, gap) * (1 - .85 * front))
    # Pale under the chin and down the throat, and a pale beak.
    color = mix(color, PALE, .80 * max(head, own.get("neck", 0) / whole) * smooth(.238, .205, p.y - .10 * smooth(-.38, -.20, p.z) * -1))
    color = mix(color, (.80, .69, .43), .80 * front * (1 - .62 * (number < chance) * smooth(-.500, -.470, p.z)))
    beak = head * smooth(-.492, -.512, p.z)
    return mix(color, (.88, .75, .47), .9 * beak)


def eyes(skin, face):
    for side, s in (("l", -1), ("r", 1)):
        middle, yaw = at("lid_" + side), -s * EYE_TURN
        rings = []
        for i in range(9):
            a = 1.62 * i / 8
            ring = []
            for j in range(26):
                t = tau * j / 26
                x, y = sin(a) * cos(t), sin(a) * sin(t)
                ring.append((turned((x * EYE_RADIUS, y * EYE_RADIUS, -cos(a) * EYE_RADIUS), middle, yaw), 1.0, EYE, (x, y)))
            rings.append(ring[::-1])
        skin.surface(rings, "eye_" + side)

        def skinned(places, ways):
            return [(tuple(c * .96 for c in hide(p, {"head": 1})), PLAIN, (p.z, p.y)) for p in places]
        eyelid(skin, "lid_" + side, middle, yaw, EYE_RADIUS * 1.045, skinned, ((.24, .16, .10), PLAIN), 1.18, LID_DROP, face, LID_SINK, s * .06)


def claws(skin):
    for side, s in (("l", -1), ("r", 1)):
        # Five in front and four behind.
        for bone, x, z, count, broad in (("hand_", .246, -.332, 5, .036), ("foot_", .232, .166, 4, .030)):
            for k in range(count):
                u = k / (count - 1) * 2 - 1
                root = Vector((s * (x + broad * u), .021, z + .012 * u * u))
                rings = []
                for i in range(8):
                    t = sin(.5 * pi * i / 7)
                    r = .0098 * max(0, 1 - t ** 2) ** .5 + .0004
                    rings.append([(root + Vector((r * cos(tau * j / 12), .80 * r * sin(tau * j / 12) - .010 * t * t, -.019 * t + .005)), mix((.66, .54, .36), (.44, .33, .22), t), PLAIN, (0, 0)) for j in range(12)][::-1])
                skin.surface(rings, bone + side)


def leaf(skin, dome):
    """The bur oak leaf she is found under. It lies over the top of the shell like a blanket."""
    rows, across = 56, 26
    top, under = [], []
    for i in range(rows + 1):
        t = i / rows
        # Rounded lobes, deepest at the waist and broad at the tip, as a bur oak's are.
        lobes = .5 + .5 * cos(tau * (t * 5.2 + .12))
        body = .285 * (smooth(-.02, .22, t) * .74 + .42 * smooth(.40, .66, t)) * max(0, 1 - max(0, (t - .70) / .30) ** 2.4) ** .5
        wide = body * (1 - .42 * lobes * smooth(.02, .12, t) * smooth(1, .90, t)) + .007
        z = -.36 + .73 * t
        rows_top, rows_under = [], []
        for j in range(across + 1):
            u = j / across * 2 - 1
            x = u * wide
            tilt = z - .06 * abs(u)
            # It hugs the shell, sags past the rim of it, and its own edge curls up a little.
            q = hypot(x / BROAD, (tilt - .012) / LONG)
            hold = min(1, .93 / max(q, .01))
            hit, way, *_ = dome.ray_cast(Vector((x * hold, 1, .012 + (tilt - .012) * hold)), Vector((0, -1, 0)))
            way = way if way.y > 0 else -way
            ripple = .016 + .006 * sin(9 * t + 3 * u) + .016 * smooth(.75, 1, abs(u))
            p = hit + way * ripple + Vector((x * (1 - hold), -1.3 * max(0, q - .93) * .3, (tilt - .012) * (1 - hold)))
            vein = smooth(.030, .008, abs(u) * wide / .27 + .002) * 1.0
            branch = smooth(.86, .985, cos(tau * (t * 5.2 - abs(x) * 1.55 + .62))) * smooth(0, .15, abs(u)) * smooth(1, .75, abs(u))
            tone = mix((.70, .43, .18), (.83, .59, .25), .5 + .5 * sin(7 * t + 4 * u))
            tone = mix(tone, (.55, .29, .13), .75 * smooth(.72, 1, abs(u)))
            tone = mix(tone, (.93, .77, .45), .85 * max(vein, .75 * branch))
            rows_top.append((p, tone, PLAIN, (x, z)))
            rows_under.append((p - Vector((0, .006, 0)), tuple(c * .82 for c in tone), PLAIN, (x, z)))
        top.append(rows_top[::-1])
        under.append(rows_under)
    skin.surface(top, "leaf", closed=False)
    skin.surface(under, "leaf", closed=False)
    stalk = []
    for i in range(9):
        t = i / 8
        middle = Vector((.03 * t * t, top[0][0][0].y - .004 + .015 * t + .03 * t * t, top[0][0][0].z + .01 - .12 * t))
        stalk.append([(middle + Vector((.0085 * cos(tau * j / 8), .0085 * sin(tau * j / 8), 0)), (.62, .42, .22), PLAIN, (0, 0)) for j in range(8)][::-1])
    skin.surface(stalk, "leaf")


def main():
    parts = flesh()
    points, faces, ways = fuse([(c, r, s) for _, c, r, s in parts], .0062, 44000, 0.0, 1)
    light = creases(points, faces, ways, .10)
    weights = bind(points, faces, parts)
    # The whole face goes with the head, however far that is drawn in.
    for p, own in zip(points, weights):
        share = smooth(-.375, -.430, p.z) * smooth(.17, .20, p.y)
        if share > 0 and "head" in own:
            whole = sum(own.values())
            for bone in list(own):
                own[bone] *= 1 - share
            own["head"] += share * whole
    skin = Skin(JOINTS)
    face = BVHTree.FromPolygons(points, faces)
    # Each scale is a low round cushion.
    swell = []
    for p, own in zip(points, weights):
        (gap, _), legs, head = pebbled(p, own)
        swell.append(smooth(.0, .30, gap) * (.0032 + .0014 * legs) * (1 - .9 * head * smooth(-.440, -.485, p.z)))
    raised, lit = raise_locks(points, faces, ways, swell, [1] * len(swell))
    for i, (p, own, open_sky) in enumerate(zip(points, weights, light)):
        # A nostril on each side of the tip.
        hole = smooth(.0062, .003, hypot(abs(p.x) - .0125, p.y - .272)) * smooth(-.50, -.53, p.z)
        shade = (.58 + .42 * open_sky) * (1 - .7 * hole)
        skin.point(raised[i], lit[i], tuple(c * shade for c in hide(p, own)), PLAIN, (p.z, p.y), own)
    skin.faces = [tuple(f) for f in faces]
    print("side of the head at the eye:", face.ray_cast(Vector((1, .29, -.468)), Vector((-1, 0, 0)))[0])
    dome = shell(skin)
    belly(skin)
    eyes(skin, face)
    # A wide, contented mouth.
    smile(skin, "head", BVHTree.FromPolygons(raised, faces), .2325, .2325, .084, .020, .0034, (.27, .18, .11), PLAIN)
    claws(skin)
    leaf(skin, dome)
    skin.save(OUT)
    print("turtle: %d points, %d triangles" % (len(skin.rows["POSITION"]), len(skin.faces)))


if __name__ == "__main__":
    main()
