"""Beetles and grasshoppers, a few times larger than life so a gnome can enjoy them. See critter.py.

Their joints: body, head, six legs of three parts, two feelers, and for those that fly two wing
cases with the clear wings folded under them.
"""
from critter import Creature, Vector, blend, cos, dabs, pi, sin, sqrt, tau
from kit.core import smooth, tone
from wings import FORE, HIND, INK, disc, rim, row, sheet, veins

SIDES = (("l", -1), ("r", 1))


class Bug:
    def __init__(self, name, *, length, width, height, clear, feet, thick, hips=None, cases=True, leap=False, head=None):
        """"feet" lists [x, z] of the three right feet. "clear" is the gap under the belly."""
        self.length, self.width, self.height, self.clear = length, width, height, clear
        self.middle = Vector((0, clear + height * .42, 0))
        self.brow = Vector((0, clear + height * .34, -length * .5)) if head is None else Vector((0, *head))
        joints = {"body": (None, self.middle), "head": ("body", self.brow)}
        self.hips = hips or [-.30, -.05, .16]
        for side, s in SIDES:
            for i, (x, z) in enumerate(feet):
                hip = Vector((s * width * .24, clear + height * .16, self.hips[i] * length))
                foot = Vector((s * x, 0, z))
                knee = hip.lerp(foot, .46) + Vector((0, height * (.34 if not leap or i < 2 else 1.1), 0))
                ankle = knee.lerp(foot, .72) + Vector((s * .1 * width, -.02 * height, 0))
                joints["hip%d_%s" % (i, side)] = ("body", hip)
                joints["knee%d_%s" % (i, side)] = ("hip%d_%s" % (i, side), knee)
                joints["toe%d_%s" % (i, side)] = ("knee%d_%s" % (i, side), ankle)
            joints["feeler_" + side] = ("head", self.brow + Vector((s * width * .10, height * .04, -length * .05)))
            if cases:
                joints["case_" + side] = ("body", Vector((s * width * .10, clear + height * .66, -length * .24)))
                joints["wing_" + side] = ("body", Vector((s * width * .12, clear + height * .60, -length * .22)))
        self.model = Creature(name, joints)
        self.feet, self.thick = feet, thick

    def legs(self, color, foot=None, thigh=1.5, hind=1.0, spines=0):
        m, r = self.model, self.thick
        for side, s in SIDES:
            for i, (x, z) in enumerate(self.feet):
                hip, knee, toe = (m.at("%s%d_%s" % (k, i, side)) for k in ("hip", "knee", "toe"))
                end = Vector((s * x, r * .5, z))
                big = hind if i == 2 else 1
                m.tube("hip%d_%s" % (i, side), [hip, hip.lerp(knee, .35), hip.lerp(knee, .75), knee], [r * thigh, r * thigh * 1.15 * big, r * (1.1 + .3 * (big - 1)), r * .95], color, 10)
                m.tube("knee%d_%s" % (i, side), [knee, knee.lerp(toe, .5), toe], [r * .95, r * .85, r * .75], color, 9)
                for k in range(spines):
                    a = knee.lerp(toe, .35 + .5 * k / max(1, spines - 1))
                    m.tube("knee%d_%s" % (i, side), [a, a + Vector((s * r * .9, -r * .3, r * 1.6))], [r * .34, r * .06], color, 5)
                m.tube("toe%d_%s" % (i, side), [toe, toe.lerp(end, .5), end, end + (end - toe).normalized() * r * 1.2], [r * .6, r * .5, r * .5, r * .2], foot or color, 7)

    def dome(self, bone, front, back, wide, low, high, color, square=2.0, rows=26, around=30, split=0, lift=0.0, belly=.35, peak=.5):
        """A smooth shell from "front" to "back" along Z. With "split" -1 or 1 it is half of one, a
        wing case with a seam down the back. "color" gets how far back, and round it: 0 on the
        seam and 1 at the rim. "peak" is where it is widest."""
        rings = []
        for i in range(rows + 1):
            t = i / rows
            # Even steps round the ends keep them smooth.
            u = .5 - .5 * cos(pi * t)
            q = (peak - u) / peak if u < peak else (u - peak) / (1 - peak)
            full = max(0, 1 - q ** square) ** (1 / 2.0)
            z = front + (back - front) * u
            ring = []
            for j in range(around):
                if split:
                    a = (j / (around * .72)) if j < around * .72 else 1 - (j - around * .72) / (around * .28)
                    outer = j < around * .72
                    turn = a * pi * .5
                    x = split * (sin(turn) * wide * full * (1 if outer else .90) + .0006)
                    y = low + lift + (high - low) * cos(turn) ** .86 * full * (1 if outer else .86)
                    ring.append((Vector((x, y, z)), color(u, a) if outer else tone("5b4438")))
                else:
                    turn = tau * j / around
                    x = sin(turn) * wide * full
                    y = low + cos(turn) * full * ((high - low) if cos(turn) > 0 else (high - low) * belly)
                    ring.append((Vector((x, y, z)), color(u, abs(1 - abs(1 - 2 * j / around)))))
            rings.append(ring)
        self.model.surface(rings, bone, capped=False)

    def membranes(self, long, wide, tint="cdb98f", vein="8f7a5c"):
        """Clear wings do not suit the paint, so these are pale parchment with veins."""
        m = self.model
        for side, s in SIDES:
            root = m.at("wing_" + side)
            rings = []
            for i in range(15):
                t = i / 14
                half = wide * .5 * sqrt(max(0, 1 - (2 * t ** .8 - 1) ** 2)) + .0004
                mid = root + Vector((s * wide * .35 * t, .0, long * t))
                rings.append([(mid + Vector((half * cos(a), .0012 * sin(a), 0)), blend(tint, vein, .8 * smooth(.8, .97, abs(sin(cos(a) * 4 + t * 3))))) for a in (tau * j / 14 for j in range(14))])
            m.surface(rings, "wing_" + side)

    def feelers(self, path, radii, color, club=None):
        for side, s in SIDES:
            root = self.model.at("feeler_" + side)
            spots = [root + Vector((s * x, y, z)) for x, y, z in path]
            self.model.tube("feeler_" + side, spots, radii, color, 7)
            if club:
                for k in range(3):
                    a = spots[-1] + Vector((0, 0, club * .22 * k))
                    self.model.tube("feeler_" + side, [a, a + Vector((s * club * .55, club * .30 - club * .1 * k, -club * .55))], [club * .10, club * .13], color, 7)

    def eye(self, x, y, z, radii, color="2a2024"):
        for s in (-1, 1):
            self.model.orb("head", self.brow + Vector((s * x, y, z)), radii, lambda out: blend(color, "ffffff", .75 * smooth(.90, .97, out.dot(Vector((-.35, .75, -.5)).normalized()))), n=20)


def ladybug(name, red, spots, W=.098, lines=False, keep=False):
    """"spots" says where they sit on each wing case: how far along, how far round, radius.
    "lines" are the two pale ones on the shield that lean toward each other. "keep" hands it over
    instead of saving it."""
    L, H = .118, .054
    b = Bug(name, length=L, width=W, height=H, clear=.012, feet=((.050, -.052), (.062, -.002), (.054, .046)), thick=.0036)
    black, white = "332c33", "f4ecdc"
    floor = .012 + H * .20

    def shell(s):
        def color(u, a):
            c = blend(red, "e06a4a", .35 * smooth(.2, .7, a))
            q = (.5 - u) * 2
            arc = 1.35 * W * .5 * sqrt(max(.02, 1 - q * q))
            for z, turn, r in spots:
                # Round, however the shell bends there.
                c = blend(c, black, 1 - smooth(.93, 1.05, sqrt(((u - z) * L * .84) ** 2 + ((a - turn) * arc) ** 2) / r))
            return c if lines else blend(c, white, (1 - smooth(.85, 1.1, sqrt(((u - .035) / .045) ** 2 + ((a - .34) / .13) ** 2))))
        return color
    for side, s in SIDES:
        b.dome("case_" + side, -L * .34, L * .50, W * .5, floor, .012 + H, shell(s), split=s, rows=84, around=108)
    b.dome("body", -L * .36, L * .47, W * .44, floor + .001, .012 + H * .90, lambda u, a: tone(black), belly=.30)

    def shield(u, a):
        if lines:
            return blend(black, white, max(1 - smooth(.025, .050, abs(a - .70)), 1 - smooth(.034, .060, abs(a - .36 + .26 * u) + .6 * max(0, abs(u - .52) - .22))))
        return blend(black, white, 1 - smooth(.8, 1.0, sqrt(((u - .36) / .26) ** 2 + ((a - .62) / .24) ** 2)))
    b.dome("body", -L * .47, -L * .20, W * .36, floor, .012 + H * .70, shield, square=2.4, rows=44, around=60)
    b.dome("head", -L * .56, -L * .36, W * .21, floor + .002, .012 + H * .46, lambda u, a: blend(black, white, .95 * (1 - smooth(.8, 1.1, sqrt(((u - .48) / .16) ** 2 + ((a - .42) / .13) ** 2)))), square=2.2)
    b.eye(W * .165, H * .06, .001, (.0050, .0056, .0056), "1d181c")
    if not keep:
        b.membranes(L * .74, W * .42)
    b.legs(black, thigh=1.3)
    b.feelers(((0, 0, 0), (.008, .003, -.010), (.016, .002, -.016)), (.0016, .0014, .0026), "6b4a3a")
    if keep:
        return b
    b.model.save()


def seven_spot_ladybug():
    ladybug("seven_spot_ladybug", "cc4334", ((.13, .0, .0105), (.34, .56, .0115), (.58, .26, .0118), (.76, .60, .0100)))


def rose_chafer():
    L, W, H = .182, .112, .078
    b = Bug("rose_chafer", length=L, width=W, height=H, clear=.016, feet=((.066, -.088), (.082, .004), (.076, .082)), thick=.0050, hips=[-.26, .0, .2])
    green, deep, gold, white = "5f9450", "3f6b46", "b9a85a", "efe6cc"
    floor = .016 + H * .22

    def case(u, a):
        c = blend(green, gold, .55 * smooth(.45, .0, abs(a - .42)))
        c = blend(c, deep, .45 * smooth(.6, 1, a) + .35 * (1 - smooth(.0, .05, a)))
        # The small triangle between the wing cases.
        c = blend(c, "35583e", .9 * (1 - smooth(.90, 1.1, u / .26 + a / .17)))
        for z, turn, long, wide in ((.58, .50, .021, .070), (.69, .28, .018, .060), (.76, .56, .020, .068), (.50, .74, .016, .055), (.86, .36, .016, .060)):
            c = blend(c, white, .92 * (1 - smooth(.85, 1.12, sqrt(((u - z) / long) ** 2 + ((a - turn) / wide) ** 2))))
        return c
    for side, s in SIDES:
        b.dome("case_" + side, -L * .20, L * .50, W * .5, floor, .016 + H, case, square=2.9, split=s, rows=110, around=110, peak=.40)
    b.dome("body", -L * .22, L * .485, W * .45, floor, .016 + H * .90, lambda u, a: blend("7a5a44", "b08056", .5 * smooth(.4, .9, sin(u * 40))), square=2.6, belly=.34)
    b.dome("body", -L * .47, -L * .10, W * .455, floor, .016 + H * .90, lambda u, a: blend(blend(green, gold, .55 * smooth(.45, .0, abs(a - .36))), deep, .4 * smooth(.38, .5, a)), square=2.1, peak=.72, rows=34)
    b.dome("head", -L * .57, -L * .36, W * .23, floor + .003, .016 + H * .58, lambda u, a: blend(green, deep, .5), square=3.0)
    b.eye(W * .20, H * .06, .004, (.0075, .0078, .0078))
    b.membranes(L * .66, W * .40)
    b.legs("5d5a3c", "473f38", thigh=1.6, spines=2)
    b.feelers(((0, 0, 0), (.010, .004, -.010), (.018, .006, -.014)), (.0024, .0020, .0020), "5d4334", club=.020)
    b.model.save()


def stag_beetle():
    L, W, H = .34, .150, .092
    b = Bug("stag_beetle", length=L, width=W, height=H, clear=.030, feet=((.150, -.175), (.172, .020), (.150, .165)), thick=.0074, hips=[-.20, .02, .17], head=(.030 + H * .40, -L * .50))
    chestnut, rim, black = "7d4032", "562c2a", "3a3038"
    floor = .030 + H * .26

    def case(u, a):
        c = blend(chestnut, "a45c44", .55 * smooth(.35, .0, abs(a - .40)))
        c = blend(c, black, .9 * (1 - smooth(.90, 1.1, u / .20 + a / .16)))
        return blend(c, rim, .7 * smooth(.72, 1, a) + .5 * (1 - smooth(.0, .06, a)))
    for side, s in SIDES:
        b.dome("case_" + side, -L * .16, L * .52, W * .5, floor, .030 + H, case, square=2.7, split=s, rows=40, around=44, peak=.42)
    b.dome("body", -L * .20, L * .50, W * .45, floor, .030 + H * .90, lambda u, a: tone(black), square=2.5, belly=.36)
    b.dome("body", -L * .41, -L * .10, W * .47, floor, .030 + H * .92, lambda u, a: blend(black, "6a5a66", .55 * smooth(.35, .0, abs(a - .34))), square=2.6, peak=.62, rows=34)
    b.dome("head", -L * .60, -L * .36, W * .43, floor + .002, .030 + H * .78, lambda u, a: blend(black, "6a5a66", .5 * smooth(.3, .0, abs(a - .34))), square=3.6, belly=.5)
    m = b.model
    # Antlers: jaws with a fork at the tip and a tine inside.
    for s in (-1, 1):
        root = b.brow + Vector((s * W * .26, -.002, -L * .075))
        path = [root, root + Vector((s * .040, .006, -.055)), root + Vector((s * .036, .012, -.120)), root + Vector((-s * .008, .012, -.170))]
        m.tube("head", path, [.0175, .0145, .0125, .0035], chestnut, 12, .72)
        for a, out, r in ((path[1].lerp(path[2], .45), Vector((-s * .034, .002, -.010)), .0085), (path[2].lerp(path[3], .35), Vector((s * .020, .004, -.040)), .0085)):
            m.tube("head", [a, a + out * .55, a + out], [r, r * .7, r * .18], chestnut, 9, .8)
    b.eye(W * .40, H * .10, -L * .020, (.0095, .0100, .0110))
    b.membranes(L * .64, W * .40)
    b.legs(black, thigh=1.5, spines=3)
    b.feelers(((0, 0, -.004), (.040, .004, -.018), (.056, .006, -.056)), (.0040, .0034, .0032), black, club=.026)
    m.save()


def grasshopper(name, green="85a24c", pale="c3cc7e", brown="9c7a50", dark="5b4a38", wing=1.0, chevrons=None, size=1.0, shin=None):
    """"wing" is how far back they reach, and "chevrons" color the big thighs."""
    L = .270
    b = Bug(name, length=L, width=.060, height=.080, clear=.030, feet=((.056, -.120), (.066, -.022), (.058, .150)), thick=.0046, hips=[-.30, -.14, .02], cases=False, leap=True, head=(.082, -.118))
    m = b.model
    def on(z):
        t = (z + .110) / .250
        return .076 - .020 * t
    for i in range(20):
        t = i / 19
        z = -.100 + .235 * t
        r = .0245 * (1 - .10 * t) * (1 - .62 * smooth(.62, 1, t)) * (.96 + .10 * smooth(.35, .0, t))
        m.ball("body", (0, on(z), z), r, (.92, 1.12, 1))
    for i in range(7):
        t = i / 6
        # A long face that slopes back to the mouth.
        m.ball("head", (0, .097 - .050 * t, -.128 - .010 * sin(pi * t) + .012 * t), .0205 - .006 * t, (.88, 1, 1))

    def coat(p, n, own):
        c = blend(green, pale, smooth(.1, -.7, n.y))
        c = blend(c, brown, .75 * smooth(.45, .75, n.y))
        c = blend(c, dark, .35 * smooth(.6, .95, sin(p.z * 190)) * smooth(.02, .05, p.z))
        if own.get("head", 0) > .4:
            c = blend(green, pale, .6 * smooth(.080, .055, p.y))
        # A saddle behind the head, with a pale keel.
        saddle = smooth(-.104, -.098, p.z) * smooth(-.046, -.056, p.z)
        c = blend(c, blend(green, brown, .5 * smooth(.3, .8, n.y)), .9 * saddle)
        return blend(c, pale, saddle * (1 - smooth(.03, .10, abs(abs(n.x) - .60))))
    m.flesh(.0036, 6500, coat, grip=160)
    # Wings folded along the back.
    for s in (-1, 1):
        rings = []
        for i in range(22):
            t = i / 21
            z = -.058 + .205 * wing * t
            tall = .0185 * sqrt(max(0, 1 - (max(0, t - .5) / .5) ** 2.6)) * smooth(-.12, .12, t) + .0006
            top = on(z) + .0285 - .007 * t
            # They close over each other at the back, and end in a round tip.
            out = .0235 * (1 - .55 * t) * sqrt(max(.002, 1 - (max(0, t - .66) / .34) ** 2.4))
            rings.append([(Vector((s * (.004 - .0062 * smooth(.35, .75, t) + out * smooth(0, 1, .5 - .5 * c) + .0014 * sin(a)), top - tall * 1.7 * (.5 - .5 * c), z)), blend(brown, blend(green, dark, .3), .5 + .4 * sin((.5 - .5 * c) * 16 + t * 5))) for a, c in ((tau * j / 14, cos(tau * j / 14)) for j in range(14))])
        m.surface(rings, "body")
    b.eye(.0165, .020, -.012, (.0070, .0105, .0085), "5a3d2e")
    b.legs(green, shin or brown, thigh=1.25, hind=2.5, spines=3)
    if chevrons:
        # Dark arrows, one behind the other down the outside of each big thigh.
        for side, s in SIDES:
            hip, knee = m.at("hip2_" + side), m.at("knee2_" + side)
            along = (knee - hip).normalized()
            out = (Vector((s, 0, 0)) - along * along.x * s).normalized()
            over = along.cross(out).normalized()
            for k in range(6):
                t = .20 + .10 * k
                wide = .0046 * 2.5 * 1.06 * (1 - .75 * max(0, t - .35))
                for up in (-1, 1):
                    a, c = (hip.lerp(knee, t - .055 * v) + out * (wide * cos(v * 1.05) + .0004) + over * (up * wide * sin(v * 1.05)) for v in (0, 1))
                    mid = hip.lerp(knee, t - .0275) + out * (wide * cos(.52) + .0008) + over * (up * wide * sin(.52))
                    m.tube("hip2_" + side, [a, mid, c], [.0017, .0015, .0007], chevrons, 6)
    b.feelers(((-.002, .014, .002), (.012, .060, -.030), (.034, .074, -.085)), (.0024, .0019, .0012), brown)
    m.scale(size)
    m.save()


def meadow_grasshopper():
    grasshopper("meadow_grasshopper")


class Flier:
    """Four broad wings on a slender body. They fold up over the back about their roots."""

    def __init__(self, name, *, length, thick, clear, wings, body, furry=False, head=1.0, tail=1.0, eyes="2b2024", eye=.8, shape=None, after=None, fine=(57, 40)):
        """"wings" lists the fore and the hind pair as [z of the root, length, turn, outline, top,
        under]. "outline" gives half the breadth at a share of the length, and the paints get how
        far out a point is and how far back, from -1 to 1. A wing of a butterfly is [z of the root,
        size, outline, top, under] instead, for "sheet" in wings.py. "body" paints by how far back it is. "shape"
        lists the balls of a body that is not one long tube, and "after" may work on the bare skin.
        "fine" is how many points lie along and across each wing, for small markings."""
        L = length
        middle = Vector((0, clear, 0))
        joints = {"body": (None, middle), "head": ("body", middle + Vector((0, thick * .2, -L * .30))), "tail": ("body", middle + Vector((0, 0, L * .10)))}
        for side, s in SIDES:
            joints["feeler_" + side] = ("head", middle + Vector((s * thick * .3, thick * (.40 if shape else .62), -L * .30 - thick * (1.12 if shape else .95))))
            for k, w in enumerate(wings):
                joints["%s_%s" % (("fore", "hind")[k], side)] = ("body", middle + Vector((s * thick * .35, thick * .55, w[0])))
        self.model = m = Creature(name, joints)
        for bone, at, r, stretch in shape or ():
            m.ball(bone, at, r, stretch)
        for i in range(0 if shape else 64):
            t = i / 63
            z = -L * .28 + L * .78 * t
            waist = 1 - (.32 if tail <= 1 else .46) * (1 - smooth(.0, .09, abs(t - .36)))
            r = thick * (1.0 - (1 - .62 * tail) * smooth(.28, .5, t)) * waist * (1 - .6 * smooth(.88, 1, t))
            m.ball("body" if t < .42 else "tail", (0, clear - thick * .1 * t, z), r)
        m.ball("head", m.at("head") + Vector((0, 0, -thick * .55)), thick * .74 * head)
        m.flesh(thick * .19, 5200, lambda p, n, own: body((p.z + L * .28) / (L * .78), n, p), grip=90)
        if after:
            after(m)
        for s in (-1, 1):
            m.orb("head", m.at("head") + Vector((s * thick * .50 * head, thick * .14, -thick * .72)), (thick * .34 * eye, thick * .42 * eye, thick * .42 * eye), lambda out: blend(eyes, "ffffff", .7 * smooth(.92, .98, out.dot(Vector((-.35, .75, -.5)).normalized()))), n=14)
        for k, w in enumerate(wings):
            if len(w) == 5:
                for side, s in SIDES:
                    bone = "%s_%s" % (("fore", "hind")[k], side)
                    root = m.at(bone)
                    sheet(m, bone, w[1], *w[2:], at=(root.x, root.y, 0), s=s, order=k)
        for k, (z, long, turn, outline, top, under) in enumerate(w if len(w) == 6 else (0, 0, 0, None, None, None) for w in wings):
            if not outline:
                continue
            for side, s in SIDES:
                root = m.at("%s_%s" % (("fore", "hind")[k], side))
                way = Vector((s * cos(turn), 0, -sin(turn)))
                back = Vector((s * sin(turn), 0, cos(turn)))
                rings = []
                for i in range(fine[0]):
                    t = i / (fine[0] - 1)
                    ahead, behind = outline(t)
                    ring = []
                    for j in range(fine[1]):
                        a = tau * j / fine[1]
                        v = cos(a)
                        across = (behind if v > 0 else ahead) * v * long
                        lift = long * .0045 * (1.4 - t) * sin(a) + long * .02 * sin(pi * t)
                        ring.append((root + way * (long * t) + back * across + Vector((0, lift, 0)), (top if sin(a) >= 0 else under)(t, v)))
                    rings.append(ring)
                m.surface(rings, "%s_%s" % (("fore", "hind")[k], side))
        self.thick, self.length = thick, L

    def legs(self, color, r):
        m, base = self.model, self.model.at("body")
        for s in (-1, 1):
            for k in range(3):
                a = base + Vector((s * self.thick * .5, -self.thick * .5, -self.length * (.20 - .09 * k)))
                m.tube("body", [a, a + Vector((s * self.thick * 1.1, self.thick * .1, (k - 1) * self.thick * .8)), Vector((s * self.thick * 2.1, 0, a.z + (k - 1) * self.thick * 1.6))], [r, r * .8, r * .5], color, 6)

    def feelers(self, long, r, color, club=0.0, spread=.5):
        for side, s in SIDES:
            a = self.model.at("feeler_" + side)
            self.model.tube("feeler_" + side, [a, a + Vector((s * long * spread * .5, long * .35, -long * .55)), a + Vector((s * long * spread, long * .5, -long))], [r, r * .7, r * (.7 + club)], color, 6)


def leaf(t, ahead, behind, peak=.62, root=.12):
    """Half the breadth of a wing toward the front and the back."""
    round_ = sqrt(max(0, 1 - max(0, (t - peak) / (1 - peak)) ** 2.3))
    rise = root + (1 - root) * smooth(0, peak, t)
    return ahead * rise * round_ + .002, behind * rise * round_ + .002


def red_admiral():
    dark, red, white, brown = "3a302f", "c9553c", "efe7d8", "6b4c3b"

    def fore(q):
        c = veins(blend(brown, dark, smooth(.25, .55, q.f)), q, "2c2526", .4)
        # A red band slants across it, and white marks lie near the tip.
        c = blend(c, red, 1 - smooth(.0095, .0125, abs(q.x - .118 - .42 * (q.z + .030)) + .10 * max(0, -.075 - q.z)))
        for x, z, r, tall in ((.134, -.090, .0110, .0070), (.156, -.074, .0060, .0050), (.160, -.056, .0048, .0044), (.158, -.040, .0040, .0036)):
            c = blend(c, white, disc(q, x, z, r, tall))
        return blend(c, "8a7f86", .5 * rim(q, .0030, .40, .78))

    def hind(q):
        c = veins(blend(brown, dark, smooth(.4, .7, q.f)), q, "2c2526", .4)
        c = blend(c, red, rim(q, .0200, .32, .74))
        return blend(c, INK, row(q, .0100, .0044, .34, .72, 5))

    def under(q):
        c = blend("7a604f", "4a3a35", .5 + .5 * sin(q.f * 21 + 5 * sin(q.s * 26)))
        c = blend(c, "a98b72", .4 * smooth(.4, .9, sin(q.x * 160 + 3 * sin(q.z * 90))))
        return blend(c, "b5a08a", .6 * rim(q, .0040, .22, .76))

    def fore_under(q):
        return blend(blend(under(q), fore(q), .75 * smooth(.45, .55, q.f)), "c9b59a", .5 * smooth(.150, .165, q.x))
    b = Flier("red_admiral", length=.155, thick=.0125, clear=.030, body=lambda t, n, p: blend("4a3a35", brown, .6 * smooth(.3, .9, sin(t * 40))),
              wings=[(-.018, 1.02, FORE, fore, fore_under), (-.006, 1.02, HIND, hind, under)])
    b.legs("4a3a35", .0016)
    b.feelers(.070, .0018, "4a3a35", club=1.4)
    b.model.save()


def mason_bee():
    rust, dark, gold = "b86a38", "3f3230", "dba665"
    waist = .002

    def body(t, n, p):
        if p.z < -.044:
            return blend(dark, "5d463d", .5 * smooth(.2, .9, n.y))
        if p.z < waist:
            return blend(rust, gold, .45 * smooth(.2, .9, n.y))
        # Rings of paler hair round a dark, shining abdomen.
        c = blend(rust, "8d4a2c", smooth(.02, .07, p.z))
        return blend(c, dark, .75 * smooth(.35, .75, sin((p.z - waist) * 330)))
    clear = lambda t, v: blend("e4dccb", "a08b74", .75 * smooth(.86, .98, abs(sin(v * 4 + t * 2.6))) + .3 * smooth(.9, 1, abs(v)))

    def coat(m):
        m.fuzz(lambda p, n: -.046 < p.z < waist, .0058, .0013, lambda p, t: blend(rust, gold, t), .0034, (0, .1, .9))
        m.fuzz(lambda p, n: p.z > waist and p.y > .028, .0038, .0010, lambda p, t: blend("9c5630", gold, .8 * t), .0036, (0, .0, 2.2), 6)
        m.fuzz(lambda p, n: p.z < -.050 and n.y > .1, .0040, .0012, lambda p, t: blend(dark, "8a6f60", t), .0050, (0, .3, .1), 7)
    y = .050
    b = Flier("mason_bee", length=.128, thick=.0250, clear=y, body=body, head=.98, eye=.86, after=coat, shape=[
        ("body", (0, y + .003, -.022), .0275, (1.02, 1, .98)), ("body", (0, y - .002, .002), .0135, (1, 1, 1)),
        ("tail", (0, y - .003, .026), .0265, (1, .94, 1.0)), ("tail", (0, y - .007, .044), .0250, (1, .92, 1.1)), ("tail", (0, y - .013, .064), .0165, (1, .9, 1.15))], wings=[
        (-.022, .115, -.10, lambda t: leaf(t, .10, .22, .6, .2), clear, clear), (-.002, .080, -.42, lambda t: leaf(t, .12, .22, .55, .2), clear, clear)])
    b.legs("3f3230", .0046)
    b.feelers(.034, .0025, "3f3230", spread=.8)
    b.model.save()


def demoiselle():
    blue, deep, green = "35659c", "253f72", "3f7f8c"

    def wing(t, v):
        # A dark blue band on a wing that is clear at both ends.
        c = blend("cfe0dc", "8fb0b0", .6 * smooth(.7, .95, abs(sin(v * 7 + t * 3))))
        return blend(c, blend(deep, blue, .4 + .4 * sin(v * 9)), smooth(.34, .44, t) * smooth(.90, .80, t))
    b = Flier("demoiselle", length=.330, thick=.0098, clear=.050, head=1.5, tail=.72, eyes="3b2a30", eye=1.35, body=lambda t, n, p: blend(blend(blue, green, .5 + .5 * sin(t * 9)), deep, .6 * smooth(.8, .97, sin(t * 62))), wings=[
        (-.050, .205, .16, lambda t: leaf(t, .072, .150, .70, .10), wing, wing), (-.034, .195, -.10, lambda t: leaf(t, .072, .156, .68, .10), wing, wing)])
    b.legs("2f3f55", .0014)
    b.feelers(.020, .0010, "2f3f55")
    b.model.save()


ALL = [seven_spot_ladybug, rose_chafer, stag_beetle, meadow_grasshopper, red_admiral, mason_bee, demoiselle]
