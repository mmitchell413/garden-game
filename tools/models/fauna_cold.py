"""Frogs, salamanders, a snake, a turtle, and what lives in the water or carries no bones at all.
See critter.py. Most of them are a chain of joints from nose to tail: "core" in the middle, "up_0"
and on toward the "head", and "back_0" and on toward the tail. See _pose_chain in
src/world/fauna_model.gd."""
from critter import (Creature, Vector, atan2, blend, cos, dabs, pi, sin, smooth, sqrt, tau, tone)
from fauna_bugs import SIDES
from fauna_mammals import mouse


def bead(model, bone, at, radius, color, side, n=20):
    """A round dark eye with one small crisp light on it."""
    model.orb(bone, at, (radius,) * 3, color, n=n)
    spark = Vector((side * .34, .74, -.58)).normalized()
    model.orb(bone, Vector(at) + spark * radius * .84, (radius * .24,) * 3, "fffaf0", n=8)


class Chain:
    def __init__(self, name, spine, core, thick, voxel, triangles, color, *, legs=(), grip=None, wide=1.0, tall=1.0, bulges=(), horns=None, steps=5, finer=2, shape=None):
        """"spine" lists [y, z] of the joints from the nose to the tip of the tail, and "core" is the
        number of the middle one. "thick" gives the radius at a share of the way. "legs" lists
        [z, x of the hip, y, x of the knee, y, z, x of the foot, z, radius] of the right ones."""
        points = [Vector((0, *at)) for at in spine]
        names = {}
        joints = {"core": (None, points[core])}
        above = "core"
        for i in range(core - 1, 0, -1):
            own = "head" if i == 1 else "up_%d" % (core - 1 - i)
            joints[own] = (above, points[i])
            names[i] = above = own
        names[core], above = "core", "core"
        for i in range(core + 1, len(points) - 1):
            own = "back_%d" % (i - core - 1)
            joints[own] = (above, points[i])
            names[i] = above = own

        def holder(z):
            """The bone that carries this part of the back."""
            best = core
            for i in range(1, len(points) - 1):
                if (i <= core and z <= points[i].z and i < best) or (i > core and z >= points[i].z):
                    best = i
            return names[best]
        self.holder = holder
        for i, (z, x, y, kx, ky, kz, fx, fz, r) in enumerate(legs):
            for side, s in SIDES:
                joints["leg%d_%s" % (i, side)] = (holder(z), (s * x, y, z))
                joints["shin%d_%s" % (i, side)] = ("leg%d_%s" % (i, side), (s * kx, ky, kz))
        if horns:
            for side, s in SIDES:
                joints["horn_" + side] = ("head", (s * horns[0], horns[1], horns[2]))
        self.model = m = Creature(name, joints)
        self.points, self.legs, self.core = points, legs, core
        whole = [0.0]
        for a, b in zip(points, points[1:]):
            whole.append(whole[-1] + (b - a).length)
        self.long = whole[-1]
        for i in range(len(points) - 1):
            for k in range(steps):
                t = k / steps
                at = points[i].lerp(points[i + 1], t)
                share = (whole[i] + (whole[i + 1] - whole[i]) * t) / self.long
                m.ball(holder(at.z), at, thick(share), (wide(share) if callable(wide) else wide, tall(share) if callable(tall) else tall, 1))
        for bone, at, r, stretch in bulges:
            m.ball(bone, at, r, stretch)
        for i, (z, x, y, kx, ky, kz, fx, fz, r) in enumerate(legs):
            for side, s in SIDES:
                if r > 0:
                    m.limb("leg%d_%s" % (i, side), (s * x, y, z), (s * kx, ky, kz), r * 1.15, r, steps=7)
                    m.limb("shin%d_%s" % (i, side), (s * kx, ky, kz), (s * fx, r * .8, fz), r, r * .72, steps=7)
        m.flesh(voxel, triangles, lambda p, n, own: color(p, n, own, self.along(p.z)), shape, grip=grip or 14.0 / self.long, finer=finer)

    def along(self, z):
        """How far from the nose to the tail."""
        a, b = self.points[0].z, self.points[-1].z
        return min(1, max(0, (z - a) / (b - a)))

    def toes(self, count, long, r, color, spread=.9, turn=0.0, tip=None):
        m = self.model
        for i, (z, x, y, kx, ky, kz, fx, fz, thick) in enumerate(self.legs):
            for side, s in SIDES:
                base = Vector((s * fx, r * 1.1, fz))
                for k in range(count):
                    a = turn + (k / (count - 1) - .5) * 2 * spread + (.5 if i else .15)
                    way = Vector((s * sin(a), 0, -cos(a)))
                    m.tube("shin%d_%s" % (i, side), [base, base + way * long * .55 + Vector((0, r * .3, 0)), base + way * long], [r * 1.15, r, r * .55], color, 7)
                    if tip:
                        m.orb("shin%d_%s" % (i, side), base + way * long, (tip, tip * .6, tip), color, n=8)


# --- Frogs ----------------------------------------------------------------------------------------

def frog(name, k, coat, limb, belly, iris, *, slim=1.0, pads=0.0, toe=None):
    """It sits with its hind legs folded. "k" is its size, and "limb" paints a leg by how far down it is."""
    hip = Vector((0, .150, .130)) * k
    joints = {"body": (None, Vector((0, .165, .02)) * k), "throat": ("body", Vector((0, .205, -.175)) * k)}
    arm = {"arm": (.105, .150, -.115), "palm": (.165, .070, -.090)}
    leg = {"thigh": (.070, .130, .150), "shin": (.215, .120, -.045), "foot": (.130, .035, .195)}
    for side, s in SIDES:
        above = "body"
        for bone, at in arm.items():
            joints["%s_%s" % (bone, side)] = (above, Vector((s * at[0] * slim, at[1], at[2])) * k)
            above = "%s_%s" % (bone, side)
        above = "body"
        for bone, at in leg.items():
            joints["%s_%s" % (bone, side)] = (above, Vector((s * at[0] * slim, at[1], at[2])) * k)
            above = "%s_%s" % (bone, side)
    m = Creature(name, joints)
    # A back that slopes down from the head, with a low bump over the hips.
    shape = ((-.330, .232, .034, 1.25), (-.285, .238, .062, 1.35), (-.225, .235, .084, 1.38), (-.150, .222, .100, 1.30), (-.060, .200, .110, 1.22), (.030, .170, .112, 1.20), (.110, .138, .098, 1.15), (.175, .110, .070, 1.10), (.215, .098, .040, 1.0))
    for a, b in zip(shape, shape[1:]):
        for t in (0, .25, .5, .75):
            z, y, r, w = (u + (v - u) * t for u, v in zip(a, b))
            m.ball("body", Vector((0, y, z)) * k, r * k, (w * slim, .86, 1))
    for s in (-1, 1):
        # Sockets stand up from the head.
        m.ball("body", Vector((s * .086 * slim, .296, -.215)) * k, .042 * k)
    m.flesh(.0098 * k, 8000, lambda p, n, own: coat(p / k, n), grip=60)
    for s in (-1, 1):
        look = Vector((s * .86, .36, -.36)).normalized()
        at = Vector((s * .090 * slim, .302, -.217)) * k + look * .016 * k
        side = look.cross(Vector((0, 1, 0))).normalized()
        over = side.cross(look)
        # A pupil that lies flat.
        rings = []
        for i in range(15):
            a = pi * (i / 14) ** 1.2
            ring = []
            for j in range(24):
                t = tau * j / 24
                x, y = sin(a) * cos(t), sin(a) * sin(t)
                c = blend("171216", iris, smooth(.86, 1.10, sqrt((x / .62) ** 2 + (y / .34) ** 2)) if a < pi / 2 else 1)
                c = blend(c, "3a2c26", smooth(.78, .95, sqrt(x * x + y * y)))
                ring.append((at + (side * x + over * y + look * cos(a)) * (.038 * k), c))
            rings.append(ring)
        m.surface(rings, "body", capped=False)
        m.orb("body", at + (look - side * .30 + over * .42).normalized() * (.0355 * k), (.0085 * k,) * 3, "fffaf0", n=8)
        for z, y, x in ((-.322, .262, .024),):
            m.orb("body", Vector((s * x, y, z)) * k, (.0045 * k,) * 3, "4b3a30", n=7)
    for side, s in SIDES:
        a, b = m.at("arm_" + side), m.at("palm_" + side)
        hand = Vector((s * .150 * slim, .010, -.150)) * k
        m.tube("arm_" + side, [a + Vector((-s * .03, .01, .01)) * k, a.lerp(b, .45) + Vector((s * .012, 0, .004)) * k, b], [.044 * k, .036 * k, .0275 * k], lambda t: limb(.4 * t), 14)
        m.tube("palm_" + side, [b, b.lerp(hand, .5), hand], [.0275 * k, .020 * k, .017 * k], lambda t: limb(.4 + .5 * t), 12)
        for j in range(4):
            u = (j - 1.5) / 1.5
            way = Vector((s * (.18 + .85 * u), 0, -1 + .35 * abs(u))).normalized()
            tip = hand + way * (.062 * k)
            m.tube("palm_" + side, [hand, hand + way * .034 * k + Vector((0, .004 * k, 0)), Vector((tip.x, .006 * k, tip.z))], [.0115 * k, .0085 * k, .0070 * k], toe or limb(1), 7)
            if pads:
                m.orb("palm_" + side, Vector((tip.x, .008 * k, tip.z)), (pads * k, pads * .5 * k, pads * k), toe or limb(1), n=10)
        hip_, knee, heel = m.at("thigh_" + side), m.at("shin_" + side), m.at("foot_" + side)
        m.tube("thigh_" + side, [hip_ + Vector((-s * .035, .0, .02)) * k, hip_.lerp(knee, .35) + Vector((s * .018, .012, .012)) * k, hip_.lerp(knee, .75), knee], [.050 * k, .060 * k, .049 * k, .0375 * k], lambda t: limb(t * .9), 18)
        m.tube("shin_" + side, [knee, knee.lerp(heel, .30) + Vector((s * .012, .004, 0)) * k, knee.lerp(heel, .75), heel], [.0375 * k, .040 * k, .029 * k, .0235 * k], lambda t: limb(.9 - t * .8), 16)
        # Round knees and elbows, so that a bent leg has no gap.
        for bone, at, r, t in (("palm_", b, .0280, .4), ("thigh_", knee, .0380, .9), ("shin_", heel, .0240, .1)):
            m.orb(bone + side, at, (r * k,) * 3, limb(t), n=14)
        ball = Vector((s * .190 * slim, .012, .060)) * k
        m.tube("foot_" + side, [heel, heel.lerp(ball, .5), ball], [.0235 * k, .019 * k, .017 * k], lambda t: limb(.1 + .7 * t), 12)
        ends = []
        for j in range(5):
            u = (j - 2) / 2
            way = Vector((s * (.34 + .62 * u), 0, -1 + .22 * abs(u))).normalized()
            tip = ball + way * ((.150 - .028 * abs(u - .3)) * k)
            tip.y = .006 * k
            ends.append(tip)
            m.tube("foot_" + side, [ball, ball.lerp(tip, .5) + Vector((0, .005 * k, 0)), tip], [.0110 * k, .0080 * k, .0062 * k], toe or limb(1), 7)
            if pads:
                m.orb("foot_" + side, Vector((tip.x, .008 * k, tip.z)), (pads * .9 * k, pads * .45 * k, pads * .9 * k), toe or limb(1), n=10)
        for a, b in zip(ends, ends[1:]):
            # Webs between the toes.
            rings = []
            for i in range(6):
                t = .15 + .55 * i / 5
                p, q = ball.lerp(a, t), ball.lerp(b, t)
                rings.append([(p + Vector((0, .0022 * k, 0)), blend(limb(.5), belly, .3)), (q + Vector((0, .0022 * k, 0)), blend(limb(.5), belly, .3)), (q - Vector((0, .0012 * k, 0)), belly), (p - Vector((0, .0012 * k, 0)), belly)])
            m.surface(rings, "foot_" + side)
    # The sac under its chin only fills when it sings.
    m.orb("throat", m.at("throat") + Vector((0, -.045, -.040)) * k, (.100 * k * slim, .088 * k, .085 * k), lambda out: blend(belly, limb(.2), .30 * smooth(-.2, .8, out.y)), n=26)
    m.save()


def tree_frog():
    green, deep, gold, dark, cream = "86b545", "5f8f3a", "c8c866", "4a3a2e", "f1ead0"

    def coat(p, n):
        c = blend(green, deep, .5 * dabs(p.x * 2.6, p.z * 2.0, 3, 3, .30, .34) * smooth(.2, .7, n.y))
        c = blend(c, gold, .5 * smooth(.0, -.3, n.y))
        c = blend(c, cream, smooth(-.15, -.55, n.y))
        # A dark mask from its nose through the eye to the shoulder.
        line = p.y - (.264 - .62 * max(0, p.z + .185))
        return blend(c, dark, .95 * (1 - smooth(.014, .022, abs(line))) * smooth(-.035, -.10, p.z) * smooth(.030, .048, abs(p.x)))
    frog("tree_frog", .78, coat, lambda t: blend(green, deep, .7 * smooth(.3, .9, sin(t * 13 + 1))), cream, "d9a548", slim=.92, pads=.0165, toe=blend(gold, "d9a56a", .4))


def leopard_frog():
    green, bronze, dark, pale, cream = "8fa14f", "a58a52", "4b4030", "e6dca0", "f4eed9"

    def spot(p):
        """Round dark spots with a pale rim, in loose rows."""
        d = 9.0
        for x, z, r in ((.030, -.120, .030), (-.034, -.060, .032), (.036, .005, .031), (-.028, .075, .030), (.030, .130, .024), (.122, -.090, .026), (.140, -.015, .030), (.128, .070, .028), (-.120, -.100, .028), (-.142, -.030, .027), (-.130, .050, .030), (.055, -.205, .018), (-.055, -.205, .018), (.0, -.260, .014)):
            d = min(d, sqrt((p.x - x) ** 2 + (p.z - z) ** 2 * .8) / r)
        return d

    def coat(p, n):
        c = blend(green, bronze, .35 + .4 * smooth(.06, .15, abs(p.x)))
        d = spot(p)
        up = smooth(.0, .4, n.y)
        c = blend(c, pale, .8 * (1 - smooth(1.15, 1.40, d)) * up)
        c = blend(c, dark, (1 - smooth(.88, 1.02, d)) * up)
        # Two light folds run down its back.
        c = blend(c, pale, .95 * (1 - smooth(.008, .014, abs(abs(p.x) - .083 + .10 * max(0, p.z)))) * smooth(-.19, -.16, p.z) * up)
        return blend(c, cream, smooth(-.02, -.40, n.y))
    frog("leopard_frog", 1.10, coat, lambda t: blend(blend(green, bronze, .5), dark, .9 * smooth(.45, .75, sin(t * 17 + .8))), cream, "cfa34c", slim=.94)


# --- Salamanders ----------------------------------------------------------------------------------

def salamander(name, k, coat, *, waist=1.0, tail=1.0, pinch=False, eye="2a2022", flat=.80, grooves=0, eyes=.0165):
    spine = ((.058, -.300), (.060, -.225), (.058, -.150), (.056, -.060), (.055, .030), (.052, .110), (.046, .190), (.036, .270), (.026, .345), (.018, .410), (.013, .460))

    def thick(t):
        r = .030 + .016 * (1 - smooth(.0, .13, abs(t - .10))) if t < .20 else .037 + .005 * sin(pi * min(1, max(0, (t - .2) / .30)))
        r = r * smooth(-.10, .05, t)
        if t > .5:
            r = (.034 - .026 * ((t - .5) / .5) ** 1.1) * tail
            if pinch:
                # The tail narrows where it begins.
                r *= 1 - .32 * (1 - smooth(.0, .045, abs(t - .545)))
        return r * k * (waist if .2 < t < .5 else 1)
    legs = ((-.135, .024, .050, .082, .052, -.150, .108, -.178, .0125), (.085, .024, .046, .082, .048, .060, .104, .098, .0135))
    c = Chain(name, [(y * k, z * k) for y, z in spine], 4, thick, .0056 * k, 9000, lambda p, n, own, t: coat(p / k, n, t, own), legs=[tuple(v * k for v in leg) for leg in legs],
              grip=70 / k, wide=lambda t: 1.18 if t < .16 else 1.0, tall=lambda t: flat if t < .16 else .92 if t < .5 else 1.12)
    c.toes(4, .030 * k, .0052 * k, coat(Vector((.10, .01, -.17)), Vector((0, 1, 0)), .3, {}), spread=.95)
    m = c.model
    for s in (-1, 1):
        at, way = m.seat((s * .80, .62, -.35), Vector((0, .060, -.243)) * k, .008 * k)
        bead(m, "head", at, eyes * k, eye, s)
    m.save()


def ensatina():
    orange, brown, yellow, belly = "c9683f", "8f4e36", "e9a34f", "f0c3a0"

    def coat(p, n, t, own):
        c = blend(orange, brown, .55 * smooth(.3, .9, n.y) * smooth(.12, .22, t))
        # Soft creases along its ribs.
        if .24 < t < .50:
            c = blend(c, "7d412e", .30 * smooth(.75, .98, sin(p.z * 190)) * smooth(.7, .1, abs(n.y)))
        c = blend(c, belly, smooth(-.1, -.6, n.y))
        legs = sum(w for b, w in own.items() if b.startswith("leg"))
        return blend(c, yellow, .95 * smooth(.35, .7, legs))
    salamander("ensatina", .92, coat, tail=1.12, pinch=True, eye="231b1f", eyes=.0178)


def red_eft():
    red, deep, dark, belly = "e0672f", "b84a26", "4b2b26", "f0a055"

    def coat(p, n, t, own):
        c = blend(red, deep, .40 * dabs(p.x * 5, p.z * 5, 5, 5, .3, .3))
        c = blend(c, belly, .8 * smooth(-.1, -.6, n.y))
        if t < .5 and not any(b.startswith(("leg", "shin")) and w > .4 for b, w in own.items()):
            # A row of bright spots with a dark ring down each side.
            d = min(sqrt((p.z - z) ** 2 + (abs(p.x) - .021) ** 2) for z in (-.145, -.095, -.045, .005, .055, .100))
            up = smooth(.1, .5, n.y)
            c = blend(c, dark, .95 * (1 - smooth(.0105, .0135, d)) * up)
            c = blend(c, "f2452c", (1 - smooth(.0060, .0085, d)) * up)
        return c
    salamander("red_eft", .72, coat, waist=.86, tail=.82, flat=.86, eye="2b2420", eyes=.0150)


# --- A snake and a turtle -------------------------------------------------------------------------

def garter_snake():
    count = 17
    dark, stripe, side, belly = "4a4636", "ecd06a", "cfc489", "d9dcae"
    seg = .115
    spine = [(.040, -.62 + seg * i) for i in range(count)]
    spine[0] = (.043, -.700)
    spine[1] = (.043, -.625)

    def thick(t):
        r = .021 + .017 * smooth(.0, .30, t) * smooth(1.05, .45, t)
        r *= 1 - .30 * (1 - smooth(.0, .022, abs(t - .068)))
        if t < .06:
            r = .0145 + .0125 * smooth(.0, .030, t)
        return max(.0035, r * smooth(1.06, .80, t))

    def coat(p, n, own, t):
        turn = abs(atan2(p.x, p.y - .038)) / pi
        # Three yellow stripes, and a checkered dark coat between them.
        c = blend(dark, "6b6248", .55 * dabs(p.x * 9 + (p.y * 9), p.z * 6.0, 3, 4, .34, .34))
        c = blend(c, "a8563f", .45 * dabs(p.x * 9 + (p.y * 9) + .5, p.z * 6.0 + .5, 3, 4, .20, .24) * smooth(.12, .2, turn))
        c = blend(c, belly, smooth(.60, .68, turn))
        if t > .055:
            # The stripe on its back begins as a point behind the head.
            slim = smooth(.050, .110, t)
            c = blend(c, stripe, (1 - smooth(.055 * slim, .055 * slim + .030, turn)) * smooth(.0, .25, slim))
            return blend(c, side, 1 - smooth(.040, .065, abs(turn - .515)))
        c = blend("5b5540", belly, smooth(.040, .034, p.y))
        # Dark bars down its pale lips.
        return blend(c, "3f3a2e", .8 * smooth(.6, .95, sin(p.z * 330)) * smooth(.041, .037, p.y) * smooth(.026, .033, p.y))
    s = Chain("garter_snake", spine, 8, thick, .0092, 13000, coat, grip=42, wide=lambda t: 1.22 if t < .05 else 1.0, tall=lambda t: .80 if t < .05 else .95, steps=9, finer=1)
    m = s.model
    for k in (-1, 1):
        at, way = m.seat((k * .85, .42, -.30), Vector((0, .044, -.652)), .0045)
        m.orb("head", at, (.0098, .0098, .0098), lambda out: blend(blend("c79a45", "1d181a", 1 - smooth(.52, .66, sqrt(out.y ** 2 + (out.z + .22) ** 2))), "ffffff", .8 * smooth(.93, .98, out.dot(Vector((k * .5, .75, -.4)).normalized()))), n=18)
    m.save()


def painted_turtle():
    olive, dark, red, yellow, skin = "5b5f45", "3a3f33", "c8472f", "e8c94c", "4a4c3e"
    spine = ((.190, -.420), (.185, -.330), (.155, -.225), (.135, .0), (.095, .245), (.075, .300), (.060, .355))

    def coat(p, n, own, t):
        # Yellow lines along its dark head and neck, and red ones down the legs.
        c = tone(skin)
        legs = sum(w for b, w in own.items() if b.startswith(("leg", "shin")))
        turn = atan2(p.x, p.y - .16)
        lines = smooth(.55, .85, sin(turn * 8.0 + .8))
        c = blend(c, yellow, .95 * lines * smooth(-.20, -.25, p.z) * (1 - legs))
        return blend(c, red, .85 * smooth(.35, .7, legs) * smooth(.4, .8, sin(p.z * 95 + p.y * 40)))
    legs = ((-.165, .120, .100, .205, .085, -.205, .240, -.255, .034), (.165, .120, .095, .200, .080, .195, .225, .245, .034))
    s = Chain("painted_turtle", spine, 3, lambda t: (.052 if t < .10 else .058 if t < .20 else .046 if t < .42 else .060 if t < .82 else .024 * (1.05 - t) / .2 + .004), .0125, 9000, coat, legs=legs, grip=42,
              wide=lambda t: 1.5 if .4 < t < .8 else 1.0, steps=8)
    s.toes(4, .038, .0100, skin, spread=.7)
    m = s.model
    for k in (-1, 1):
        at, way = m.seat((k * .80, .36, -.48), Vector((0, .192, -.360)), .008)
        m.orb("head", at, (.0185, .0185, .0185), lambda out: blend(blend("d9c04c", "1d181a", max(1 - smooth(.42, .56, sqrt(out.y ** 2 + (out.z + .45) ** 2)), .9 * (1 - smooth(.10, .20, abs(out.y))))), "ffffff", .85 * smooth(.92, .98, out.dot(Vector((k * .5, .75, -.45)).normalized()))), n=22)
    # The shell: smooth plates with pale seams, and red marks round the rim.
    long, broad, high, low = .300, .232, .275, .118

    def rim(u):
        return red
    rings = []
    rows, around = 84, 160
    for i in range(rows + 1):
        q = i / rows
        ring = []
        for j in range(around):
            a = tau * j / around
            wide = broad * (1 + .07 * smooth(-.2, .8, cos(a)))
            flare = 1 + .05 * smooth(.86, 1.0, q)
            x, z = sin(a) * wide * q * flare, cos(a) * long * q * flare + .010
            y = low + (high - low) * (1 - q ** 2.5) ** .62 if q < 1 else low
            y = max(y, low)
            c = blend(olive, dark, .45 * smooth(.2, .9, q))
            # Plates: a row of five down the back, four on each side, and small ones round the edge.
            seam = 9.0
            back = z / long
            for at in (-.60, -.20, .20, .60):
                seam = min(seam, abs(back - at - .04 * cos(x / broad * 9)) * long if abs(x) < broad * .30 else 9)
            if q < .84:
                seam = min(seam, abs(abs(x) - broad * (.30 + .035 * cos(back * 15.7))))
                if abs(x) > broad * .30:
                    for at in (-.42, .0, .42):
                        seam = min(seam, abs(back - at * (1 + .25 * (abs(x) / broad - .3))) * long)
            seam = min(seam, abs(q - .84) * broad)
            if q > .84:
                k = (a / tau * 25) % 1
                seam = min(seam, abs(k - .5) * .055)
                c = blend(c, red, .95 * (1 - smooth(.11, .17, abs(abs(k - .0 if k < .5 else 1 - k) - .22))) * smooth(.87, .90, q))
                c = blend(c, yellow, .8 * (1 - smooth(.02, .05, min(k, 1 - k))) * smooth(.87, .90, q))
            c = blend(c, blend(yellow, olive, .45), .85 * (1 - smooth(.0034, .0082, seam)))
            ring.append((Vector((x, y, z)), c))
        rings.append(ring)
    under = []
    for i in range(14):
        q = 1 - i / 13
        under.append([(Vector((sin(tau * j / around) * broad * (1 + .07 * smooth(-.2, .8, cos(tau * j / around))) * q * 1.05, low - .040 * (1 - q ** 3), cos(tau * j / around) * long * q * 1.05 + .010)), blend(yellow, red, .5 * smooth(.8, 1, q))) for j in range(around)])
    m.surface(rings + under[1:], "core", capped=False)
    m.save()


# --- In the water ---------------------------------------------------------------------------------

def salmon():
    red, deep, green, pale = "c9402f", "8f2a2c", "5c7350", "d9d3b0"
    y = .30
    spine = [(y - .035, -1.04), (y - .005, -.82), (y + .005, -.55), (y + .005, -.25), (y + .005, .05), (y + .005, .32), (y + .005, .56), (y + .005, .76), (y + .005, .90)]

    def thick(t):
        return .245 * sin(pi * min(1, .04 + t * .93) ** .72) ** .80 * (1 - .36 * smooth(.55, 1, t)) + .018 + .040 * smooth(.80, .97, t)

    def coat(p, n, own, t):
        c = blend(red, deep, .55 * smooth(.25, .9, n.y) + .25 * dabs(p.y * 5, p.z * 5, 5, 5, .3, .3))
        c = blend(c, "df6a4a", .40 * smooth(.0, -.6, n.y))
        # A green head and a gill cover with a clean edge.
        head = smooth(-.560, -.585, p.z + .55 * (p.y - y) ** 2)
        g = blend(green, "3f543f", .55 * smooth(.3, .9, n.y))
        g = blend(g, pale, .85 * smooth(-.10, -.55, n.y))
        c = blend(c, g, head)
        return blend(c, deep, .7 * (1 - smooth(.008, .020, abs(p.z + .570 + .55 * (p.y - y) ** 2))))
    s = Chain("salmon", spine, 3, thick, .0200, 11000, coat, grip=13, wide=.50, tall=1.0, steps=9, finer=1)
    m = s.model
    # The hooked jaws of a male on his way to spawn.
    m.tube("head", [Vector((0, y - .008, -.96)), Vector((0, y - .018, -1.09)), Vector((0, y - .040, -1.175)), Vector((0, y - .092, -1.215))], [.084, .056, .032, .010], green, 16, .62, side=(1, 0, 0))
    m.tube("head", [Vector((0, y - .085, -.90)), Vector((0, y - .108, -1.05)), Vector((0, y - .112, -1.12)), Vector((0, y - .084, -1.168))], [.070, .040, .026, .008], blend(green, pale, .55), 16, .62, side=(1, 0, 0))
    for k in (-1, 1):
        at, way = m.seat((k, .22, -.10), Vector((0, y + .020, -.815)), .012)
        m.eye("head", at, way + Vector((0, 0, -.15)), .032, "d8b04a", .60)

    def fin(bone, root, long, lean, out, color, wavy=.0, thick=.010):
        """A sheet from a line of roots, with rays. "lean" is where its tips point."""
        rings = []
        a, b = (Vector(v) for v in root)
        side = Vector(out).normalized()
        for i in range(15):
            t = i / 14
            edge = 1 - .16 * abs(sin(t * 20)) * .4
            ring = []
            p = a.lerp(b, t)
            tip = p + (Vector(lean[0]).lerp(Vector(lean[1]), t)) * long * edge
            for j in range(14):
                u = tau * j / 14
                f = .5 - .5 * cos(u)
                ring.append((p.lerp(tip, f) + side * (thick * (1 - .85 * f) * sin(u)), blend(color, deep, .6 * smooth(.55, .95, abs(sin(t * 26))) * f)))
            rings.append(ring)
        m.surface(rings, bone)
    fin(s.holder(.02), ((0, y + .195, -.16), (0, y + .165, .14)), .19, ((0, .92, .55), (0, .50, .85)), (1, 0, 0), "a63a32")
    fin(s.holder(.50), ((0, y + .110, .49), (0, y + .098, .54)), .075, ((0, .75, .9), (0, .35, 1)), (1, 0, 0), "a63a32")
    fin(s.holder(.42), ((0, y - .150, .30), (0, y - .105, .50)), .17, ((0, -.95, .50), (0, -.40, .80)), (1, 0, 0), "a63a32")
    last = s.holder(9)
    fin(last, ((0, y + .085, .86), (0, y - .080, .86)), .33, ((0, .72, .85), (0, -.72, .85)), (1, 0, 0), "8f3530", thick=.016)
    for k, side in ((-1, "l"), (1, "r")):
        fin(s.holder(-.50), ((k * .105, y - .085, -.54), (k * .098, y - .120, -.46)), .23, ((k * .85, -.40, .75), (k * .45, -.45, .85)), (0, 1, 0), "a8483a")
        fin(s.holder(.12), ((k * .055, y - .185, .06), (k * .045, y - .185, .14)), .15, ((k * .60, -.60, .75), (k * .30, -.55, .85)), (0, 1, 0), "a8483a")
    m.save()


def crayfish():
    rust, dark, pale, tipc = "a4583a", "6e3a2e", "d99a68", "e8c49a"
    y = .058
    spine = ((.062, -.150), (.064, -.095), (.062, -.030), (.058, .045), (.054, .085), (.050, .120), (.045, .152), (.038, .182), (.030, .215))

    def thick(t):
        return (.020 + .026 * smooth(.0, .22, t)) if t < .52 else .036 - .014 * (t - .52) / .48

    def coat(p, n, own, t):
        c = blend(rust, dark, .50 * dabs(p.x * 8, p.z * 7, 5, 5, .34, .34) + .20 * smooth(.3, 1, n.y))
        c = blend(c, pale, .8 * smooth(-.1, -.7, n.y))
        if t > .54:
            # Armor in rings over the tail.
            c = blend(c, dark, .85 * smooth(.62, .97, sin((p.z - .066) * tau / .0325)))
            return blend(c, pale, .45 * smooth(.62, .97, sin((p.z - .066) * tau / .0325 - 1.4)))
        # The curved groove across its shield.
        return blend(c, dark, .85 * (1 - smooth(.003, .0065, abs(p.z + .038 - 1.6 * p.x * p.x * 8))))
    legs = [(-.048 + .026 * i, .020, .040, .078 + .006 * i, .064, -.055 + .042 * i, .118 + .004 * i, -.066 + .058 * i, 0) for i in range(4)]
    s = Chain("crayfish", spine, 3, thick, .0056, 8500, coat, legs=[(-.070, .030, .048, .088, .056, -.130, .070, -.215, 0)] + legs, grip=75, wide=1.12, tall=.86, horns=(.012, .070, -.118), steps=7)
    m = s.model
    for side, k in SIDES:
        for i, (z, x, yy, kx, ky, kz, fx, fz, r) in enumerate(s.legs):
            hip, knee = m.at("leg%d_%s" % (i, side)), m.at("shin%d_%s" % (i, side))
            foot = Vector((k * fx, .003, fz))
            if i:
                m.tube("leg%d_%s" % (i, side), [hip, hip.lerp(knee, .5) + Vector((0, .006, 0)), knee], [.0070, .0056, .0048], rust, 8)
                m.orb("leg%d_%s" % (i, side), hip, (.0074,) * 3, rust, n=10)
                m.orb("shin%d_%s" % (i, side), knee, (.0051,) * 3, rust, n=10)
                m.tube("shin%d_%s" % (i, side), [knee, knee.lerp(foot, .5), foot], [.0048, .0036, .0012], lambda t: blend(rust, tipc, smooth(.3, .9, t)), 8)
                continue
            # Big claws, one finger of which could close.
            m.tube("leg0_" + side, [hip, hip.lerp(knee, .6) + Vector((k * .006, .004, 0)), knee], [.0095, .0110, .0125], rust, 12)
            palm = knee + Vector((-k * .010, -.004, -.052))
            tip = knee + Vector((-k * .034, -.008, -.128))
            m.tube("shin0_" + side, [knee, knee.lerp(palm, .5) + Vector((k * .004, 0, 0)), palm, palm.lerp(tip, .5) + Vector((k * .012, 0, 0)), tip], [.0115, .0245, .0260, .0125, .0022], lambda t: blend(blend(rust, dark, .3 * smooth(.2, .8, sin(t * 26))), tipc, smooth(.74, .96, t)), 16, .62, side=(1, 0, 0))
            m.tube("shin0_" + side, [palm + Vector((-k * .014, 0, -.004)), palm + Vector((-k * .032, 0, -.036)), tip + Vector((-k * .006, 0, .006))], [.0125, .0095, .0018], lambda t: blend(rust, tipc, smooth(.5, .95, t)), 12, .7, side=(1, 0, 0))
        # Eyes on short stalks, and feelers longer than its body.
        m.tube("head", [Vector((k * .013, .074, -.126)), Vector((k * .021, .083, -.140))], [.0062, .0060], rust, 8)
        bead(m, "head", Vector((k * .0225, .0855, -.143)), .0092, "231c1e", k, 16)
        root = m.at("horn_" + side)
        m.tube("horn_" + side, [root, root + Vector((k * .030, .020, -.060)), root + Vector((k * .115, .030, -.060)), root + Vector((k * .190, .006, .060))], [.0036, .0028, .0020, .0006], "b5694a", 7)
        m.tube("horn_" + side, [root + Vector((-k * .004, .002, -.012)), root + Vector((k * .004, .014, -.052)), root + Vector((k * .014, .016, -.084))], [.0022, .0016, .0005], "b5694a", 6)
        # Paddles beside the end of the tail.
        for turn, long in ((.42, .050), (.95, .048)):
            way = Vector((k * sin(turn), -.10, cos(turn))).normalized()
            across = way.cross(Vector((0, 1, 0))).normalized()
            base = Vector((k * .008, .030, .205))
            rings = []
            for i in range(10):
                t = i / 9
                w = .0165 * sqrt(max(0, 1 - max(0, (t - .55) / .45) ** 2.2)) * smooth(-.4, .5, t) + .0006
                rings.append([(base + way * (long * t) + across * (w * cos(a)) + Vector((0, .0028 * sin(a), 0)), blend(rust, tipc, .8 * smooth(.80, .98, t))) for a in (tau * j / 14 for j in range(14))])
            m.surface(rings, s.holder(9))
    way = Vector((0, -.10, 1)).normalized()
    rings = []
    for i in range(10):
        t = i / 9
        w = .0155 * sqrt(max(0, 1 - max(0, (t - .6) / .4) ** 2.6)) + .0006
        rings.append([(Vector((w * cos(a), .031 - .004 * t + .0030 * sin(a), .200 + .058 * t)), blend(rust, tipc, .8 * smooth(.80, .98, t))) for a in (tau * j / 14 for j in range(14))])
    m.surface(rings, s.holder(9))
    # The point between its eyes.
    m.tube("head", [Vector((0, .080, -.105)), Vector((0, .082, -.140)), Vector((0, .084, -.172))], [.0085, .0060, .0008], dark, 9, .6)
    m.scale(1.15)
    m.save()


# --- Without legs, or with far too many ------------------------------------------------------------

def banana_slug():
    yellow, olive, dark, foot = "e2bb3a", "b8973a", "4a3d2a", "ecd99a"
    spine = ((.050, -.330), (.056, -.250), (.062, -.170), (.066, -.085), (.066, .0), (.062, .090), (.054, .175), (.040, .255), (.020, .330))

    def thick(t):
        return .064 * sin(pi * min(1, .10 + .86 * t) ** .80) ** .62 * (1 - .45 * smooth(.6, 1, t)) + .003

    def shape(p):
        # A broad flat foot with a frill along its edge.
        if p.y < .030:
            out = 1 + .30 * smooth(.030, .004, p.y) * (1 + .10 * sin(p.z * 130))
            return Vector((p.x * out, max(p.y, .0035), p.z))
        # The mantle lies over its front like a saddle cloth, with a raised edge.
        lap = smooth(.004, -.012, p.z + .020 - 5 * p.x * p.x) * smooth(.030, .046, p.y) * smooth(-.265, -.225, p.z)
        return p + Vector((p.x * .10, .0065, 0)) * lap

    def coat(p, n, own, t):
        turn = atan2(p.x, p.y - .045)
        c = blend(yellow, olive, .45 * dabs(turn * 1.1, p.z * 4, 5, 3, .30, .45) * smooth(.36, .44, t))
        # Net-like furrows behind the smooth saddle.
        if t > .40:
            c = blend(c, olive, .50 * max(smooth(.80, .98, abs(sin(turn * 9 + p.z * 22))), smooth(.80, .98, abs(sin(turn * 9 - p.z * 22)))) * smooth(.018, .030, p.y))
        for z, a, r in ((.060, .5, .024), (.140, -.35, .020), (.105, -1.1, .017), (.200, .7, .015), (-.090, -.5, .017), (-.020, .9, .014), (.020, -.9, .019), (.250, -.2, .012)):
            c = blend(c, dark, .92 * (1 - smooth(.75, 1.15, sqrt((p.z - z) ** 2 + ((turn - a) * .050) ** 2) / r)) * smooth(.022, .034, p.y))
        # The saddle ends in a soft edge.
        c = blend(c, olive, .8 * (1 - smooth(.004, .011, abs(p.z + .020 - 5 * p.x * p.x))) * smooth(.030, .045, p.y))
        # The hole that it breathes through, on its right side.
        c = blend(c, "2e2620", 1 - smooth(.006, .009, sqrt((p.z + .045) ** 2 + (p.y - .066) ** 2) if p.x > .02 else 9))
        return blend(c, foot, smooth(.022, .012, p.y))
    s = Chain("banana_slug", spine, 4, thick, .0078, 10000, coat, grip=34, wide=.92, tall=1.0, horns=(.020, .082, -.290), steps=8, shape=shape, bulges=[("head", (s * .021, .080, -.285), .019, (1, 1, 1)) for s in (-1, 1)])
    m = s.model
    for side, k in SIDES:
        root = m.at("horn_" + side) + Vector((0, -.018, .006))
        tip = root + Vector((k * .034, .098, -.046))
        m.tube("horn_" + side, [root, root.lerp(tip, .5) + Vector((k * .002, .006, 0)), tip], [.0135, .0080, .0062], lambda t: blend(yellow, olive, .4 * t), 12)
        m.orb("horn_" + side, tip, (.0098, .0098, .0098), lambda out: blend(olive, "241d1a", smooth(-.25, .15, out.y - .5 * out.z)), n=14)
        root = Vector((k * .016, .036, -.338))
        m.tube("head", [root + Vector((0, .002, .014)), root + Vector((k * .009, -.008, -.022))], [.0080, .0052], yellow, 9)
    m.save()


def monarch():
    """The caterpillar, on its way to milkweed or to where it will hang up."""
    white, black, yellow = "f3eedc", "33303a", "eec63f"
    count = 11
    seg = .0245
    y = .030
    spine = [(y, -.135 + seg * i) for i in range(count + 1)]

    def coat(p, n, own, t):
        # Black, yellow, black on white, over and over.
        f = ((p.z + .118) / .0218) % 1
        c = blend(white, yellow, 1 - smooth(.13, .17, abs(f - .5)))
        c = blend(c, black, max(1 - smooth(.055, .085, abs(f - .28)), 1 - smooth(.055, .085, abs(f - .74))))
        c = blend(c, black, .85 * smooth(-.45, -.80, n.y) * .5)
        if p.z < -.121:
            c = blend(yellow, black, smooth(.35, .75, sin(atan2(p.x, p.y - y) * 5 + 1.5)))
        return c
    s = Chain("monarch", spine, 5, lambda t: .0205 * sin(pi * min(1, .10 + .82 * t)) ** .32, .0032, 9000, coat, grip=150, steps=6, horns=(.006, .048, -.106))
    m = s.model
    for side, k in SIDES:
        root = m.at("horn_" + side)
        m.tube("horn_" + side, [root, root + Vector((k * .006, .016, -.012)), root + Vector((k * .013, .030, -.030))], [.0030, .0022, .0008], black, 7)
        root = Vector((k * .006, .046, .108))
        m.tube(s.holder(.108), [root, root + Vector((k * .004, .010, .006)), root + Vector((k * .008, .018, .016))], [.0026, .0018, .0007], black, 7)
        for z, r, long in ((-.105, .0026, .0), (-.090, .0026, .0), (-.075, .0026, .0), (-.010, .0052, .002), (.014, .0052, .002), (.038, .0052, .002), (.062, .0052, .002), (.112, .0052, .002)):
            m.tube(s.holder(z), [Vector((k * .010, .020, z)), Vector((k * .013, .010, z)), Vector((k * (.012 + long), .001, z))], [r * 1.2, r, r * .8], black, 8)
        bead(m, "head", Vector((k * .0125, .028, -.1385)), .0030, "1d181c", k, 8)
    m.save()


def harvest_mouse():
    mouse("harvest_mouse", "a9794f", "7a5439", "d29a5e", "f6ecdc", "8f6a50", tail="8d6f5c", low=.10, size=.74, ears=.78)


ALL = [tree_frog, leopard_frog, ensatina, red_eft, garter_snake, painted_turtle, salmon, crayfish, banana_slug, monarch, harvest_mouse]
