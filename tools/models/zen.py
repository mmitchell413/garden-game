"""Zen, the tuxedo cat: one continuous skin over a skeleton, with a white bib and four white socks.

Needs Blender's Python for the remeshing. Run it with
    blender --background --python tools/models/zen.py
or with Python 3 after "pip install bpy". Forward is -Z. Every bone rests without a turn, so
src/world/pet_model.gd can pose him by simply saying where each limb points. JOINTS below and
the bones there share their names.
"""
import sys
from math import cos, pi, sin, sqrt, tau
from pathlib import Path

import bpy  # noqa: F401  Loads the modules below.
from mathutils import Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
from coats import Locks, clump, eyelid, raise_locks  # noqa: E402
from pets import Flesh, Skin, bind, turned  # noqa: E402
from sculpted import creases, fuse, mix, smooth  # noqa: E402

OUT = Path(__file__).resolve().parents[2] / "assets/models/wildlife/zen.glb"

# Read by the shader. The second number is how far a point lies inside the white.
COAT, EYE, PLAIN = 60, 61, 63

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
        "eye_" + side: ("head", (s * .140, 1.135, -.775)),
        "lid_" + side: ("head", (s * .140, 1.135, -.775)),
    })
EYE_RADIUS = .108
# How far a closed lid turns down, in degrees, and how far it sinks back. zen_model.gd uses the same.
LID_DROP = 106
LID_SINK = 0.016
# As in the shader.
BLACK = (.152, .134, .170)
LASHES = (.40, .31, .37)


def at(name):
    return Vector(JOINTS[name][1])


def flesh():
    body = Flesh()
    ball, limb = body.ball, body.limb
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
        limb("elbow_" + side, elbow, wrist, .118, .108)
        ball("wrist_" + side, wrist, .112)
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
    return body.parts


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


def lie(p, own):
    """Which way the hair lies: back from the nose, along the back, and down the legs."""
    whole = sum(own.values())
    total = Vector()
    for bone, w in own.items():
        kind = bone.split("_")[0]
        if kind == "head":
            way = (p - Vector((0, 1.05, -.93))).normalized() + Vector((0, 0, .25))
        elif kind == "neck":
            way = Vector((p.x * .6, -.75, .55 if p.z > -.45 else -.05))
        elif kind == "chest":
            way = Vector((0, -.55, .8)) if p.z > -.42 else Vector((-p.x * .8, -1, .15))
        elif kind in ("hips", "waist"):
            way = Vector((0, -.35, 1))
        elif kind == "tail":
            way = Vector((0, 0, 1))
        elif kind == "ear":
            way = Vector((0, 1, 0))
        elif kind in ("wrist", "foot"):
            way = Vector((0, -.6, -1))
        else:
            way = Vector((0, -1, .25))
        total += way.normalized() * (w / whole)
    return total + Vector((0, -.01, .01))


def eyes(skin, fur, face):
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
        skin.surface(rings, "eye_" + side)

        def furry(places, ways):
            return [tuple(c * (.75 + .55 * shade) for c in BLACK) for shade in fur.lay(places, ways)[2].tolist()]
        # It rests a little low, for a calm look, and the outer corner sits a touch lower.
        eyelid(skin, "lid_" + side, middle, yaw, EYE_RADIUS * 1.04, furry, LASHES, (PLAIN, 0), .80, LID_DROP, face, LID_SINK, s * .06)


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


def tufts(skin):
    """Soft points at the cheeks and on the chest, and pale hair in the ears."""
    def black(t, u):
        return .62 + .22 * t, (COAT, -.5)

    def snow(t, u):
        return .64 + .20 * t, (COAT, .5)
    for s in (-1, 1):
        for k, (y, z, long, wide) in enumerate(((1.040, -.590, .150, .078), (.965, -.610, .135, .074))):
            root = Vector((s * (.275 - .035 * k), y, z))
            clump(skin, "head", root, (s * .72, -.42 - .20 * k, .42), (0, -1, .2), long, wide, black, .62, .10)
        side = "r" if s > 0 else "l"
        for k in range(3):
            root = turned((s * (-.028 + .032 * k), -.020 - .012 * k, -.036), at("ear_" + side), -s * .30, 0)
            clump(skin, "ear_" + side, root, (s * (.02 + .10 * k), 1, -.10), (0, 0, -1),
                  .115 - .016 * k, .019, lambda t, u: ((.66 - .10 * t, .55 - .10 * t, .58 - .10 * t), (PLAIN, 0)), .4, .12)
    for x, y, long in ((-.085, .800, .17), (.085, .800, .17), (0, .800, .22)):
        clump(skin, "chest", (x, y, -.490 + .45 * abs(x)), (-x * .4, -1, -.10), (0, .1, -1), long, .078, snow, .55, .05)


def main():
    parts = flesh()
    points, faces, ways = fuse([(c, r, s) for _, c, r, s in parts], .0125, 62000, 0.0, 1)
    light = creases(points, faces, ways, .45)
    weights = bind(points, faces, parts)
    snow = [white(p, n, own) for p, n, own in zip(points, ways, weights)]
    small = [sum(w for b, w in own.items() if b[:4] in ("wris", "foot", "head")) / sum(own.values()) for own in weights]
    fur = Locks(points, ways, [lie(p, own) for p, own in zip(points, weights)], [.050 - .014 * k for k in small], 4.2)
    which, height, shade, spots = fur.lay(points, ways)
    # The hair of the face is short, so it is smoother there.
    face = [sum(w for b, w in own.items() if b == "head") / sum(own.values()) for own in weights]
    shade = [mix((a,), (.80,), .55 * k)[0] for a, k in zip(shade.tolist(), face)]
    raised, lit = raise_locks(points, faces, ways, height, [.0065 - .003 * k - .0022 * f for k, f in zip(small, face)])
    skin = Skin(JOINTS)
    for i, (p, n, own, open_sky) in enumerate(zip(raised, lit, weights, light)):
        # The edge of the white follows the locks, so it is softly ragged like hair.
        inside = .7 * snow[i] + .3 * max(-.06, min(.06, snow[fur.chosen[which[i]]]))
        skin.point(p, n, float(shade[i]) * (.62 + .38 * open_sky), (COAT, max(-.5, min(.5, inside * 14))), tuple(spots[i]), own)
    skin.faces = [tuple(f) for f in faces]
    ears(skin)
    eyes(skin, fur, BVHTree.FromPolygons(points, faces))
    nose(skin)
    mouth(skin, points, faces)
    whiskers(skin)
    tufts(skin)
    skin.save(OUT)
    print("zen: %d points, %d triangles, %.2f high" % (len(skin.rows["POSITION"]), len(skin.faces), max(p[1] for p in skin.rows["POSITION"])))


if __name__ == "__main__":
    main()
