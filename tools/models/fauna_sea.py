"""What lives in the rock pools, on the reef, among the mangrove roots and in the mountain lake.
See critter.py. Crabs, fish and snails are chains of joints as in fauna_cold.py. Stars, anemones and
urchins have arms all round, "arm0_0" and on: the arm, and the joint on it. See _pose_star in
src/world/fauna_model.gd."""
from critter import (Creature, Vector, atan2, blend, cos, dabs, pi, sin, smooth, sqrt, tau, tone)
from fauna_bugs import SIDES
from fauna_cold import Chain, bead


# --- Crabs and their cousins ----------------------------------------------------------------------

def claw(m, bone, wrist, way, long, fat, color, tip, up=.0, open_=.16):
    """A pincer with a finger that stands a little apart."""
    way = Vector(way).normalized()
    side = way.cross(Vector((0, 1, 0))).normalized()
    if side.x * wrist.x > 0:
        side = -side
    over = side.cross(way).normalized()
    if over.y < 0:
        over = -over
    palm = wrist + way * long * .46
    end = wrist + way * long
    paint = lambda t: blend(color(t) if callable(color) else color, tip, smooth(.70, .92, t))
    m.tube(bone, [wrist, wrist.lerp(palm, .5), palm, palm.lerp(end, .55) - side * fat * .22, end], [fat * .42, fat * .92, fat, fat * .50, fat * .06], paint, 18, .66, side=side)
    a = palm + side * fat * .42 + way * long * .02
    m.tube(bone, [a, a.lerp(end, .5) + side * fat * (.40 + open_), end + side * fat * open_ * .8 - way * long * .02], [fat * .44, fat * .36, fat * .05], lambda t: blend(color(.6) if callable(color) else color, tip, smooth(.40, .85, t)), 14, .7, side=side)
    for k in range(4):
        # Blunt teeth inside.
        p = palm.lerp(end, .15 + .18 * k) + side * fat * .22
        m.orb(bone, p, (fat * .10,) * 3, tip, n=8)


def crab(name, *, wide, long, high, up, coat, arm, claws, legs, limb, tip, eyes=(.30, .020), front=2.6, teeth=5, k=1.0, stalk=None, color=None):
    """It faces -Z and walks to the side. "claws" is [length, fatness] of the left and the right one,
    and "legs" is how far the feet reach."""
    half = long * .5
    spine = [(up, -half), (up, -half * .5), (up, 0), (up, half * .5), (up, half)]
    rows = [(-half * .62, wide * .36, up, wide * .66, up + high * .20, -half * 1.35, wide * .60, -half * 1.9, 0)]
    for i in range(4):
        t = i / 3
        out = legs * (1 - .16 * abs(t - .4))
        rows.append((-half * .30 + half * .85 * t, wide * .44, up - high * .10, wide * .5 + out * .48, up + high * (.75 - .2 * t), half * (-.55 + 1.5 * t), wide * .5 + out, half * (-1.05 + 2.7 * t), 0))
    s = Chain(name, spine, 2, lambda t: high * .30 * sin(pi * min(1, .1 + .8 * t)), high * .09, 2500, lambda p, n, own, t: arm if not callable(arm) else arm(.5), legs=rows, grip=60, wide=wide / high * .9, tall=.8, steps=5)
    m = s.model
    rings = []
    count, around = 40, 76
    for i in range(count + 1):
        u = -1 + 2 * i / count
        ring = []
        # From the belly up over the shield, one ring behind the other.
        r = max(0, 1 - abs(u) ** 2.3) ** .5
        for j in range(around):
            a = tau * j / around
            q = cos(a)
            edge = (1 - abs(q) ** front) ** (1 / front) if abs(q) < 1 else 0
            z = half * (abs(sin(a)) ** .8 * (1 if sin(a) > 0 else -1)) * (1.0 if sin(a) < 0 else .92)
            x = wide * .5 * q
            y = up + (high * .60 * r if u > 0 else -high * .32 * r)
            # Rings shrink toward the top and the bottom.
            size = max(.02, sqrt(max(0, 1 - u * u)) ** .62)
            jag = 1 + (.035 * (1 if teeth and abs((a / tau * teeth * 6) % 1 - .5) > .25 else 0) * (1 if sin(a) < 0 else 0) * smooth(.3, .1, abs(u))) if teeth else 1
            p = Vector((x * size * jag, up + (high * .60 if u > 0 else high * .34) * (1 if u > 0 else -1) * (1 - (1 - abs(u)) ** 1.8), z * size * jag))
            ring.append((p, coat(p.x / (wide * .5), p.z / half, u)))
        rings.append(ring)
    m.surface(rings, "core", capped=False)
    for side, w in SIDES:
        for i, (z, x, yy, kx, ky, kz, fx, fz, r) in enumerate(rows):
            hip, knee, foot = m.at("leg%d_%s" % (i, side)), m.at("shin%d_%s" % (i, side)), Vector((w * fx, .004, fz))
            size = high * (.105 if i else .17)
            paint = (lambda t, o=0: limb(t)) if callable(limb) else (lambda t: tone(limb))
            if not i:
                size *= (claws[side == "r"][1] / (high * .34)) ** .4
                m.tube("leg0_" + side, [hip, hip.lerp(knee, .5) + Vector((w * .004, high * .06, 0)), knee], [size * .8, size, size * .95], arm, 12)
                m.orb("shin0_" + side, knee, (size,) * 3, arm(.2) if callable(arm) else arm, n=12)
                long_, fat = claws[side == "r"]
                claw(m, "shin0_" + side, knee, (-w * .62, -.04, -.78), long_, fat, arm, tip)
                continue
            m.tube("leg%d_%s" % (i, side), [hip, hip.lerp(knee, .5) + Vector((0, high * .10, 0)), knee], [size * 1.15, size * 1.25, size * .85], paint, 10, .7, side=(0, 0, 1))
            m.orb("shin%d_%s" % (i, side), knee, (size * .86,) * 3, paint(.6), n=10)
            m.tube("shin%d_%s" % (i, side), [knee, knee.lerp(foot, .5) + Vector((w * .006, .004, 0)), foot], [size * .85, size * .62, size * .10], lambda t: blend(paint(.6 + .4 * t), tip, smooth(.72, 1, t)), 9, .75, side=(0, 0, 1))
        x, r = eyes[0] * wide * .5, eyes[1]
        a = Vector((w * x, up + high * .30, -half * .84))
        b = a + (Vector(stalk) if stalk else Vector((0, high * .16, -r * .8)))
        b.x = w * (x + (stalk[0] if stalk else 0))
        m.tube("head", [a, a.lerp(b, .5), b], [r * .75, r * .62, r * .70], arm(.3) if callable(arm) else arm, 9)
        bead(m, "head", b + Vector((0, r * .4, 0)), r, "201b1e", w, 16)
        m.tube("head", [a + Vector((-w * x * .55, 0, -.004)), a + Vector((-w * x * .3, high * .10, -half * .5))], [r * .22, r * .05], tip, 6)
    if k != 1:
        m.scale(k)
    return m


def shore_crab():
    green, dark, pale, orange = "6f7a48", "424a35", "b9b67c", "c98a4c"

    def coat(x, z, u):
        c = blend(green, dark, .60 * dabs(x * .5 + .5, z * .5 + .5, 9, 8, .40, .36) + .25 * smooth(.2, .9, u))
        # A pale mask of dents behind the eyes, and a yellow belly.
        c = blend(c, pale, .60 * dabs(abs(x) * .8 + .1, z * .5 + .6, 15, 12, .16, .20) * smooth(-.1, .2, u))
        c = blend(c, dark, .75 * (1 - smooth(.03, .08, abs(abs(x) - .30 - .22 * z * z))) * smooth(.2, .5, u))
        return blend(c, "d9c98c", smooth(-.05, -.4, u))
    crab("shore_crab", wide=.215, long=.165, high=.072, up=.062, coat=coat, arm=lambda t: blend(green, orange, .30 + .3 * sin(t * 9)), claws=((.105, .029), (.112, .034)), legs=.135,
         limb=lambda t: blend(blend(green, orange, .25), dark, .6 * smooth(.3, .8, sin(t * 21))), tip="e9c78c", eyes=(.34, .0098)).save()


def mangrove_crab():
    brown, dark, cream, olive = "6b5642", "3f352f", "d8c39a", "7d7650"

    def coat(x, z, u):
        c = blend(blend(brown, olive, .45), dark, .75 * dabs(x * .5 + .5, z * .5 + .5, 8, 7, .42, .34))
        c = blend(c, cream, .55 * dabs(x * .5 + .53, z * .5 + .56, 8, 7, .20, .16) * smooth(0, .3, u))
        return blend(c, "b8a27c", smooth(-.05, -.4, u))
    # A nearly square shell with an eye at each corner.
    crab("mangrove_crab", wide=.150, long=.138, high=.058, up=.052, coat=coat, arm=lambda t: blend(brown, "c9a06c", .4), claws=((.062, .020), (.062, .020)), legs=.118, front=5.0, teeth=3,
         limb=lambda t: blend(blend(brown, cream, .30), dark, .85 * smooth(.2, .7, sin(t * 19 + .6))), tip="efdcb0", eyes=(.80, .0098)).save()


def fiddler_crab():
    purple, dark, cream, orange = "6d5a78", "443848", "f4e6c6", "e39a4e"

    def coat(x, z, u):
        c = blend(purple, dark, .55 * dabs(x * .5 + .5, z * .5 + .5, 7, 6, .42, .36))
        c = blend(c, cream, .75 * (1 - smooth(.04, .10, abs(abs(x) - .24 - .3 * abs(z)))) * smooth(.2, .5, u))
        return blend(c, "c9b79c", smooth(-.05, -.4, u))
    # One claw is for eating, and one is for show.
    crab("fiddler_crab", wide=.140, long=.098, high=.062, up=.056, coat=coat, arm=lambda t: blend(orange, cream, smooth(.2, .8, t)), claws=((.044, .013), (.190, .047)), legs=.098, front=4.0, teeth=0,
         limb=lambda t: blend(blend(purple, "b08c86", .5), dark, .55 * smooth(.3, .8, sin(t * 17))), tip="faf1de", eyes=(.26, .0072), stalk=(.004, .048, -.006)).save()


def spiral(m, bone, at, axis, wide, long, turns, color, *, tight=.52, rows=150, n=26, flare=1.0, over=(1, 0, 0), bumps=None, squash=1.0, lip=(.0, .0), inside=None):
    """A snail's shell that winds down from its tip to its mouth. "axis" points at the
    tip. The mouth opens downward on the right, and "lip" says how far it reaches and spreads."""
    axis = Vector(axis).normalized()
    side = axis.cross(Vector(over)).normalized()
    up = side.cross(axis).normalized()
    at = Vector(at)
    rings = []
    for i in range(rows):
        t = i / (rows - 1)
        turn = pi / 2 - tau * turns * (1 - t)
        size = tight ** (turns * (1 - t))
        r = wide * size * (1 + (flare - 1) * smooth(.90, 1, t))
        along = long * (1 - size)
        out = side * cos(turn) + up * sin(turn)
        fore = (up * cos(turn) - side * sin(turn))
        middle = at + axis * along * .92 + out * (r * .55)
        ring = []
        for j in range(n):
            a = tau * j / n
            knob = 1 + (bumps(t, turn, a) if bumps else 0)
            p = middle + (out * cos(a) * r * .62 + axis * sin(a) * r * .80 * squash) * knob
            ring.append((p, color(t, turn, a)))
        rings.append(ring)
    if lip[0]:
        down, middle = -side, at + up * (wide * flare * .55)
        rim = [p for p, c in rings[-1]]
        for i in list(range(1, 11)) + list(range(10, 0, -1)):
            f = i / 10
            back = len(rings) >= rows + 10
            ring = []
            for j, p in enumerate(rim):
                out = p - middle
                # It spreads most to the outside.
                wide_ = 1 + lip[1] * f ** 1.6 * smooth(-1.1, .6, cos(tau * j / n)) - (.10 if back else 0)
                c = inside if back else rings[rows - 1][j][1]
                ring.append((middle + out * wide_ + down * (lip[0] * f - (0 if back else .0)), blend(c, inside, smooth(.75, 1, f)) if inside else c))
            rings.append(ring)
    m.surface(rings, bone)


def hermit_crab():
    red, dark, cream, straw, brown = "c4603c", "7d3a2c", "f0d9b4", "d9bd8c", "8a5f42"
    spine = ((.050, -.150), (.055, -.105), (.060, -.030), (.066, .040), (.066, .090))
    rows = [(-.090, .022, .050, .064, .060, -.140, .060, -.200, 0)] + [(-.060 + .022 * i, .026, .046, .080 + .010 * i, .082, -.120 + .040 * i, .128 + .010 * i, -.165 + .062 * i, 0) for i in range(2)]
    s = Chain("hermit_crab", spine, 2, lambda t: .022 + .012 * sin(pi * t), .0050, 4500, lambda p, n, own, t: blend(red, dark, .5 * dabs(p.x * 9, p.z * 8, 5, 5, .34, .34)), legs=rows, grip=70, wide=1.15, tall=.85, horns=(.010, .062, -.135))
    m = s.model
    for side, k in SIDES:
        for i, (z, x, yy, kx, ky, kz, fx, fz, r) in enumerate(rows):
            hip, knee, foot = m.at("leg%d_%s" % (i, side)), m.at("shin%d_%s" % (i, side)), Vector((k * fx, .003, fz))
            band = lambda t: blend(blend(red, dark, .6 * smooth(.2, .7, sin(t * 17))), cream, .5 * smooth(.8, 1, t))
            if i:
                m.tube("leg%d_%s" % (i, side), [hip, hip.lerp(knee, .5) + Vector((0, .010, 0)), knee], [.0085, .0092, .0080], band, 10)
                m.tube("shin%d_%s" % (i, side), [knee, knee.lerp(foot, .5) + Vector((k * .004, .002, 0)), foot], [.0082, .0062, .0010], band, 10)
            else:
                big = 1.35 if side == "r" else .85
                m.tube("leg0_" + side, [hip, hip.lerp(knee, .6), knee], [.0110 * big, .0125 * big, .0120 * big], red, 12)
                claw(m, "shin0_" + side, knee, (-k * .30, -.10, -.9), .088 * big, .0230 * big, lambda t: blend(red, cream, .6 * dabs(t * 1.4, .5 + t, 5, 6, .3, .3)), cream)
        a = Vector((k * .0125, .072, -.140))
        m.tube("head", [a, a + Vector((k * .004, .020, -.012))], [.0046, .0042], cream, 8)
        bead(m, "head", a + Vector((k * .0045, .025, -.014)), .0072, "231c1e", k, 14)
        root = m.at("horn_" + side)
        m.tube("horn_" + side, [root, root + Vector((k * .020, .030, -.050)), root + Vector((k * .075, .050, -.090)), root + Vector((k * .130, .030, -.095))], [.0028, .0022, .0014, .0005], "d9774e", 6)
    # Somebody else's old shell.
    def shell(t, turn, a):
        c = blend(straw, brown, .75 * smooth(.2, .9, sin(turn * 5.0 + 1.4 * sin(a * 2))) * smooth(-.9, .1, cos(a)))
        c = blend(c, "efe2c4", .7 * smooth(.62, .92, sin(a * 7)))
        return blend(c, "b98a78", .8 * smooth(.985, 1, t))
    spiral(m, "core", (-.030, .086, -.030), (.10, .42, .90), .098, .150, 3.2, shell, flare=1.05, lip=(.028, .10), inside="c9a08c", bumps=lambda t, turn, a: .035 * smooth(.3, .9, sin(a * 7)))
    m.save()


def spiny_lobster():
    rust, dark, cream, orange, green = "a0563c", "5f3330", "f4e4bc", "d98a4c", "6b6a4a"
    spine = ((.100, -.400), (.105, -.280), (.110, -.130), (.110, .020), (.104, .100), (.096, .175), (.086, .245), (.074, .310), (.060, .370), (.048, .425))

    def thick(t):
        return (.042 + .046 * smooth(.0, .24, t)) if t < .50 else .072 - .030 * (t - .50) / .5

    def coat(p, n, own, t):
        c = blend(blend(rust, green, .3), dark, .55 * dabs(p.x * 4, p.z * 4, 5, 5, .34, .34) + .20 * smooth(.3, 1, n.y))
        c = blend(c, orange, .5 * smooth(-.1, -.7, n.y))
        if t > .52:
            c = blend(c, dark, .85 * smooth(.62, .97, sin((p.z - .066) * tau / .0660)))
            # Two pale eyes on its tail, and dots at the sides.
            for z in (.135, .335):
                c = blend(c, cream, .95 * (1 - smooth(.011, .016, sqrt((p.z - z) ** 2 + (abs(p.x) - .036) ** 2))) * smooth(0, .3, n.y))
        return c
    rows = [(-.190 + .055 * i, .048, .075, .150 + .010 * i, .118, -.235 + .085 * i, .235 + .006 * i, -.290 + .120 * i, 0) for i in range(5)]
    s = Chain("spiny_lobster", spine, 3, thick, .0110, 9500, coat, legs=rows, grip=36, wide=1.05, tall=.90, horns=(.044, .125, -.345), steps=8)
    m = s.model
    for side, k in SIDES:
        for i, (z, x, yy, kx, ky, kz, fx, fz, r) in enumerate(rows):
            hip, knee, foot = m.at("leg%d_%s" % (i, side)), m.at("shin%d_%s" % (i, side)), Vector((k * fx, .005, fz))
            band = lambda t: blend(rust, cream, .75 * (1 - smooth(.05, .12, abs(abs(t - .5) - .30))))
            m.tube("leg%d_%s" % (i, side), [hip, hip.lerp(knee, .5) + Vector((0, .012, 0)), knee], [.0135, .0120, .0100], band, 10)
            m.orb("shin%d_%s" % (i, side), knee, (.0104,) * 3, rust, n=10)
            m.tube("shin%d_%s" % (i, side), [knee, knee.lerp(foot, .5), foot], [.0100, .0078, .0018], band, 10)
        # Feelers longer than its body, thick and thorny at the root.
        root = m.at("horn_" + side)
        m.tube("horn_" + side, [root, root + Vector((k * .030, .012, -.065)), root + Vector((k * .060, .040, -.115)), root + Vector((k * .190, .170, -.270)), root + Vector((k * .330, .290, -.250)), root + Vector((k * .470, .330, -.080))], [.0250, .0215, .0135, .0085, .0052, .0014], lambda t: blend(blend(rust, dark, .5 * smooth(.2, .8, sin(t * 60))), cream, .5 * smooth(.6, .95, sin(t * 26))), 10)
        for j in range(5):
            a = root + Vector((k * (.012 + .009 * j), .018 + .004 * j, -.016 - .016 * j))
            m.tube("horn_" + side, [a, a + Vector((k * .008, .020, -.014))], [.0055, .0006], cream, 6)
        m.tube("horn_" + side, [root + Vector((-k * .018, -.010, -.03)), root + Vector((-k * .008, .030, -.13)), root + Vector((k * .010, .038, -.21))], [.0062, .0040, .0012], orange, 7)
        a = Vector((k * .034, .150, -.330))
        m.tube("head", [a, a + Vector((k * .014, .020, -.014))], [.0120, .0125], rust, 10)
        bead(m, "head", a + Vector((k * .018, .028, -.018)), .0175, "231c1e", k, 16)
        m.tube("head", [a + Vector((-k * .004, .010, -.010)), a + Vector((-k * .002, .050, -.052)), a + Vector((-k * .002, .062, -.090))], [.0120, .0080, .0010], cream, 8)
    for i in range(26):
        # Rows of thorns that point forward.
        z = -.320 + .30 * (i // 2 % 13) / 12
        a = m.on_skin(Vector(((-1 if i % 2 else 1) * (.024 + .022 * ((i // 2) % 2)), .1, z)), (0, 1, 0), -.002)
        if a:
            m.tube("head" if z < -.2 else "up_0", [a, a + Vector((0, .014, -.012))], [.0050, .0006], cream, 6)
    fan(m, s.holder(9), (0, .046, .405), .105, rust, orange, .040)
    m.save()


def fan(m, bone, at, long, color, tip, wide):
    """The five paddles at the end of a lobster's or a prawn's tail."""
    for turn in (-.95, -.46, 0, .46, .95):
        way = Vector((sin(turn), -.10, cos(turn))).normalized()
        across = way.cross(Vector((0, 1, 0))).normalized()
        rings = []
        for i in range(12):
            t = i / 11
            w = wide * .5 * sqrt(max(0, 1 - max(0, (t - .62) / .38) ** 2.4)) * smooth(-.35, .5, t) + .0006
            rings.append([(Vector(at) + way * (long * t) + across * (w * cos(a)) + Vector((0, .0030 * sin(a) - .002 * abs(turn), 0)), blend(blend(color, tone(color, .7), .5 * smooth(.4, .95, abs(cos(a * 3)))), tip, .85 * smooth(.72, .95, t))) for a in (tau * j / 18 for j in range(18))])
        m.surface(rings, bone)


def prawn():
    clear, pale, line, orange, blue = "d3c7b0", "efe6d2", "7d4a3c", "e2a24a", "6b93a8"
    spine = ((.060, -.155), (.062, -.110), (.066, -.050), (.074, .010), (.078, .060), (.070, .105), (.054, .145), (.040, .185), (.034, .220))

    def thick(t):
        return (.012 + .013 * smooth(.0, .25, t)) if t < .45 else .0245 - .014 * (t - .45) / .55

    def coat(p, n, own, t):
        # So thin that its dark stripes seem to hang in the water.
        c = blend(clear, pale, .5 * smooth(-.4, .6, n.y))
        c = blend(c, line, .85 * smooth(.62, .92, sin((p.z + .35 * p.y) * 150)) * smooth(.10, .16, t))
        return blend(c, orange, .5 * dabs(p.x * 12 + .2, p.z * 9, 6, 6, .16, .18))
    rows = [(-.085 + .020 * i, .010, .048, .030 + .004 * i, .034, -.105 + .032 * i, .044 + .004 * i, -.120 + .045 * i, 0) for i in range(5)]
    s = Chain("prawn", spine, 3, thick, .0044, 6500, coat, legs=rows, grip=90, wide=.80, tall=1.15, horns=(.007, .070, -.140), steps=8)
    m = s.model
    for side, k in SIDES:
        for i, (z, x, yy, kx, ky, kz, fx, fz, r) in enumerate(rows):
            hip, knee, foot = m.at("leg%d_%s" % (i, side)), m.at("shin%d_%s" % (i, side)), Vector((k * fx, .003, fz))
            band = lambda t: blend(blend(pale, blue, .45), orange, .95 * (1 - smooth(.08, .16, abs(t - .85))))
            m.tube("leg%d_%s" % (i, side), [hip, knee], [.0030, .0026], band, 7)
            m.tube("shin%d_%s" % (i, side), [knee, foot], [.0026, .0010], band, 7)
        root = m.at("horn_" + side)
        m.tube("horn_" + side, [root, root + Vector((k * .030, .030, -.060)), root + Vector((k * .090, .040, -.050)), root + Vector((k * .160, .020, .060))], [.0022, .0017, .0012, .0004], "b5694a", 6)
        m.tube("horn_" + side, [root, root + Vector((k * .012, .040, -.070)), root + Vector((k * .026, .062, -.120))], [.0020, .0014, .0004], "b5694a", 6)
        a = Vector((k * .0125, .078, -.132))
        m.tube("head", [a + Vector((-k * .005, -.004, .004)), a], [.0038, .0040], pale, 8)
        bead(m, "head", a + Vector((k * .003, .002, -.003)), .0072, "2b2224", k, 14)
        for j in range(5):
            # Small paddles under its tail.
            b = Vector((k * .008, .056 - .007 * j, .030 + .026 * j))
            m.tube(s.holder(b.z), [b, b + Vector((k * .006, -.018, .006)), b + Vector((k * .007, -.028, .012))], [.0040, .0050, .0010], blend(pale, blue, .3), 8, .5)
    m.tube("head", [Vector((0, .080, -.120)), Vector((0, .086, -.165)), Vector((0, .098, -.205))], [.0058, .0036, .0005], blend(pale, line, .3), 8, .6)
    for i in range(7):
        a = Vector((0, .087 + .0015 * i, -.125 - .010 * i))
        m.tube("head", [a, a + Vector((0, .0075, -.004))], [.0018, .0003], line, 5)
    fan(m, s.holder(9), (0, .033, .212), .044, clear, blue, .017)
    m.save()


# --- Fish and a manatee ---------------------------------------------------------------------------

def fin(m, bone, a, b, lean_a, lean_b, long, color, rays, *, out=(1, 0, 0), thick=.006, bow=.0, count=26, edge=None):
    """A sheet from a line of roots, with rays. The leans say where its tips point at each end."""
    a, b = Vector(a), Vector(b)
    side = Vector(out).normalized()
    rings = []
    for i in range(19):
        t = i / 18
        reach = long(t) if callable(long) else long
        p = a.lerp(b, t)
        tip = p + Vector(lean_a).lerp(Vector(lean_b), t) * reach
        ring = []
        for j in range(16):
            u = tau * j / 16
            f = .5 - .5 * cos(u)
            c = blend(color, rays, .7 * smooth(.45, .95, abs(sin(t * count))) * smooth(.05, .4, f))
            ring.append((p.lerp(tip, f) + side * (thick * (1 - .85 * f) * sin(u) + bow * f * f), blend(c, edge, smooth(.84, .92, f)) if edge else c))
        rings.append(ring)
    m.surface(rings, bone)


def arctic_char():
    olive, silver, orange, cream, white = "5d6b57", "a9ad9a", "e0693a", "efd9a2", "fbf6ea"
    y = .20
    spine = [(y - .012, -.70), (y, -.56), (y + .004, -.38), (y + .004, -.18), (y + .004, .03), (y + .004, .22), (y + .004, .38), (y + .004, .52), (y + .004, .62)]

    def thick(t):
        return .145 * sin(pi * min(1, .04 + t * .93) ** .72) ** .80 * (1 - .36 * smooth(.55, 1, t)) + .012 + .026 * smooth(.80, .97, t)

    def coat(p, n, own, t):
        low = (p.y - y) / .12
        c = blend(blend(silver, olive, smooth(-.15, .45, low)), orange, smooth(-.25, -.62, low))
        c = blend(c, cream, .85 * dabs(p.y * 5.5, p.z * 2.7, 5, 5, .22, .24) * smooth(-.35, -.15, low) * smooth(.75, .45, low) * smooth(.20, .25, t))
        # The soft edge of its gill, on the cheek alone.
        return blend(c, "4b554a", .38 * (1 - smooth(.005, .020, abs(p.z + .400 + 1.6 * (p.y - y) ** 2))) * smooth(.60, .25, abs(low + .1)))
    s = Chain("arctic_char", spine, 3, thick, .0125, 9500, coat, grip=20, wide=.52, tall=1.0, steps=9, finer=1)
    m = s.model
    for k in (-1, 1):
        at, way = m.seat((k, .20, -.12), Vector((0, y + .014, -.565)), .009)
        m.eye("head", at, way + Vector((0, 0, -.15)), .021, "d9b45a", .58)
        m.tube("head", [Vector((0, y - .040, -.710)), Vector((k * .030, y - .046, -.665)), Vector((k * .044, y - .050, -.600))], [.0040, .0045, .0010], "463b36", 6)
    red, ray = "c85a38", "8d3e2c"
    fin(m, s.holder(.0), (0, y + .118, -.12), (0, y + .100, .09), (0, .92, .55), (0, .45, .85), .115, "6b725c", "4c5446", thick=.008)
    fin(m, s.holder(.33), (0, y + .072, .33), (0, y + .064, .365), (0, .75, .9), (0, .3, 1), .045, "6b725c", "4c5446", thick=.006)
    # White edges along the lower fins are its mark.
    fin(m, s.holder(.30), (0, y - .092, .20), (0, y - .066, .33), (0, -.95, .50), (0, -.35, .80), .105, red, ray, thick=.007)
    m.tube(s.holder(.30), [Vector((0, y - .092, .197)), Vector((0, y - .192, .250))], [.0062, .0040], white, 7)
    fin(m, s.holder(9), (0, y + .056, .595), (0, y - .050, .595), (0, .72, .85), (0, -.72, .85), lambda t: .205 * (1 - .28 * sin(pi * t)), "8a6048", "5a4438", thick=.010)
    for k, side in SIDES:
        k = side
        fin(m, s.holder(-.34), (k * .062, y - .055, -.365), (k * .058, y - .078, -.315), (k * .85, -.40, .75), (k * .45, -.45, .85), .140, red, ray, out=(0, 1, 0), thick=.007)
        m.tube(s.holder(-.34), [Vector((k * .062, y - .055, -.368)), Vector((k * .182, y - .110, -.262))], [.0060, .0040], white, 7)
        fin(m, s.holder(.10), (k * .034, y - .115, .05), (k * .028, y - .115, .10), (k * .60, -.60, .75), (k * .30, -.55, .85), .095, red, ray, out=(0, 1, 0), thick=.006)
        m.tube(s.holder(.10), [Vector((k * .034, y - .115, .047)), Vector((k * .090, y - .172, .118))], [.0055, .0036], white, 7)
    m.save()


def blenny():
    sand, dark, olive, cream, blue = "a88f69", "5b4a3a", "7d7a52", "e6d8b4", "8fb3b8"
    spine = [(.050, -.165), (.056, -.125), (.052, -.075), (.044, -.020), (.036, .040), (.031, .095), (.028, .145), (.026, .190), (.025, .220)]

    def thick(t):
        return (.030 + .018 * sin(pi * smooth(.0, .34, t))) * (1 - .72 * smooth(.25, 1, t)) * smooth(-.09, .05, t)

    def coat(p, n, own, t):
        c = blend(blend(sand, olive, .35), dark, .70 * dabs(p.y * 9 + p.x * 4, p.z * 7, 5, 5, .40, .36))
        c = blend(c, dark, .65 * smooth(.3, .8, sin(p.z * 74)) * smooth(-.3, .3, n.y))
        c = blend(c, blue, .8 * dabs(p.y * 14 + p.x * 5, p.z * 13, 6, 6, .14, .14))
        return blend(c, cream, .85 * smooth(-.25, -.75, n.y))
    s = Chain("blenny", spine, 3, thick, .0054, 7500, coat, grip=70, wide=.92, tall=1.05, steps=8)
    m = s.model
    for k in (-1, 1):
        # Bulging eyes high on a blunt face, thick lips, and a small feather over each eye.
        at, way = m.seat((k * .62, .66, -.42), Vector((0, .066, -.137)), .006)
        m.eye("head", at, way, .0135, "d98f45", .50)
        m.tube("head", [at + Vector((k * .002, .011, 0)), at + Vector((k * .005, .026, .003))], [.0024, .0005], dark, 6)
        m.tube("head", [Vector((0, .040, -.184)), Vector((k * .016, .038, -.176)), Vector((k * .026, .036, -.158))], [.0027, .0026, .0010], blend(sand, "b9796a", .3), 8)
        fin(m, s.holder(-.09), (k * .030, .040, -.105), (k * .032, .018, -.085), (k * .90, .10, .50), (k * .80, -.42, .45), .066, "b79b68", dark, out=(0, 0, 1), thick=.0030, count=20)
        m.tube(s.holder(-.10), [Vector((k * .010, .014, -.078)), Vector((k * .018, .003, -.092)), Vector((k * .023, .001, -.108))], [.0046, .0036, .0010], "8a7b55", 7)
    fin(m, s.holder(-.02), (0, .076, -.100), (0, .038, .175), (0, .95, .25), (0, .70, .6), lambda t: .040 * (1 - .45 * smooth(.3, .45, t) * smooth(.62, .45, t)) * (1 - .35 * t), "9a8658", dark, thick=.0028, count=60)
    fin(m, s.holder(.06), (0, .012, .010), (0, .014, .175), (0, -.55, .5), (0, -.45, .6), .020, "9a8658", dark, thick=.0026, count=40)
    fin(m, s.holder(9), (0, .040, .212), (0, .013, .212), (0, .42, .9), (0, -.42, .9), .052, "b79b68", dark, thick=.0034, count=18)
    m.save()


def queen_parrotfish():
    teal, blue, orange, yellow, deep = "3f9fa8", "4f7fc4", "e79a72", "ecd76a", "2f6f88"
    y = .34
    spine = [(y - .02, -.86), (y, -.68), (y + .01, -.46), (y + .01, -.22), (y + .01, .04), (y + .01, .27), (y + .01, .47), (y + .01, .62), (y + .01, .72)]

    def thick(t):
        return .225 * sin(pi * min(1, .06 + t * .90) ** .66) ** .72 * (1 - .28 * smooth(.62, 1, t)) + .020 + .045 * smooth(.80, .97, t)

    def coat(p, n, own, t):
        # Big scales, each with a rosy edge.
        row = (p.z * 15) % 1
        cell = ((p.y + .5 * (int(p.z * 15 // 1) % 2) / 13) * 13) % 1
        edge = max(smooth(.70, .95, row), .7 * smooth(.30, .48, abs(cell - .5)) * smooth(.3, .8, row))
        c = blend(blend(teal, "56b58f", .5 + .5 * sin(p.y * 16)), orange, .62 * edge * smooth(.22, .28, t))
        q = p.z + .67
        # Blue and orange lines round its mouth and eye.
        h = blend(teal, blue, .45 + .4 * sin((p.y - y) * 62 + q * 14))
        h = blend(h, orange, .90 * (1 - smooth(.014, .026, abs(p.y - y + .055 - .30 * q))) * smooth(-.20, -.12, q))
        h = blend(h, orange, .80 * (1 - smooth(.012, .022, abs(p.y - y + .120 - .22 * q))))
        c = blend(c, h, smooth(-.50, -.56, p.z))
        return blend(c, yellow, .55 * smooth(.09, .16, abs(p.y - y - .02)) * (1 - smooth(.02, .05, abs(p.y - y + .14))) * smooth(.3, .4, t))
    s = Chain("queen_parrotfish", spine, 3, thick, .0175, 11000, coat, grip=15, wide=.50, tall=1.0, steps=9, finer=2)
    m = s.model
    for k in (-1, 1):
        at, way = m.seat((k, .26, -.10), Vector((0, y + .050, -.665)), .010)
        m.eye("head", at, way + Vector((0, 0, -.12)), .028, "eb9a4a", .56)
    # A beak of fused teeth, and pale lips round it.
    beak = Vector((0, y - .045, -.855))
    m.tube("head", [beak + Vector((0, .024, .05)), beak + Vector((0, .022, -.020)), beak + Vector((0, .002, -.050))], [.046, .040, .012], "8fd0c4", 14, .80, side=(1, 0, 0))
    m.tube("head", [beak + Vector((0, -.024, .05)), beak + Vector((0, -.024, -.014)), beak + Vector((0, -.010, -.038))], [.040, .034, .010], "7cc0b8", 14, .80, side=(1, 0, 0))
    m.tube("head", [beak + Vector((0, .000, .02)), beak + Vector((0, -.002, -.052))], [.016, .010], "f7efdc", 12, 1.0)
    fin(m, s.holder(.0), (0, y + .195, -.40), (0, y + .110, .46), (0, .85, .50), (0, .60, .80), lambda t: .090 * smooth(-.15, .12, t) * (1 - .25 * t), orange, blue, thick=.008, count=54, edge=blue)
    fin(m, s.holder(.25), (0, y - .180, .02), (0, y - .095, .44), (0, -.80, .55), (0, -.55, .80), .080, orange, blue, thick=.007, count=34, edge=blue)
    # Long streamers above and below its tail.
    fin(m, s.holder(9), (0, y + .098, .69), (0, y - .078, .69), (0, .46, .95), (0, -.46, .95), lambda t: .200 + .16 * abs(2 * t - 1) ** 3, blue, yellow, thick=.012, count=22, edge=orange)
    for side, k in SIDES:
        fin(m, s.holder(-.40), (k * .096, y + .010, -.420), (k * .096, y - .062, -.400), (k * .70, .22, .75), (k * .62, -.40, .70), .185, "57aab8", yellow, out=(0, .3, 1), thick=.007, count=22, edge=blue)
        fin(m, s.holder(-.30), (k * .040, y - .185, -.330), (k * .034, y - .190, -.275), (k * .40, -.60, .80), (k * .20, -.55, .90), .130, orange, blue, out=(1, 0, 0), thick=.006, count=16)
    m.save()


def lined_seahorse():
    """It stands upright and holds on with its tail. "back_0" and on lead down to the curl."""
    straw, brown, cream, dark = "c08a4c", "80573a", "f0dcae", "4b372e"
    line = [(0, .150, .030), (0, .105, .042), (0, .066, .040), (0, .034, .020), (0, .020, -.012), (0, .028, -.042), (0, .052, -.050), (0, .066, -.032), (0, .058, -.014)]
    core = Vector((0, .215, .004))
    joints = {"core": (None, core), "up_0": ("core", Vector((0, .285, -.006))), "head": ("up_0", Vector((0, .352, -.012)))}
    above = "core"
    for i, at in enumerate(line[:-1]):
        joints["back_%d" % i] = (above, Vector(at))
        above = "back_%d" % i
    m = Creature("lined_seahorse", joints)
    path = [Vector((0, .355, -.006)), Vector((0, .335, .010)), Vector((0, .305, .006)), Vector((0, .265, -.010)), Vector((0, .215, -.014)), Vector((0, .180, .004))] + [Vector(p) for p in line]
    radii = [.0215, .0225, .0250, .0350, .0375, .0320, .0235, .0180, .0145, .0118, .0100, .0084, .0070, .0056, .0040]
    names = ["up_0", "up_0", "up_0", "core", "core", "core"] + ["back_%d" % i for i in range(8)] + ["back_7"]
    for i in range(len(path) - 1):
        for k in range(7):
            t = k / 7
            m.ball(names[i], path[i].lerp(path[i + 1], t), radii[i] + (radii[i + 1] - radii[i]) * t, (.72, 1, 1))
    for i in range(6):
        t = i / 5
        m.ball("head", Vector((0, .372 - .004 * t, -.004 - .026 * t)), .0265 - .006 * t, (.78, 1, 1))
    for i in range(8):
        t = i / 7
        m.ball("head", Vector((0, .360 - .012 * t, -.040 - .062 * t)), .0098 - .0018 * t + .003 * smooth(.8, 1, t))
    for i in range(4):
        # A knobbly crown.
        m.ball("head", Vector((0, .396 + .009 * i, .006 + .002 * i)), .0110 - .0018 * i, (.8, 1, 1))

    def coat(p, n, own):
        c = blend(straw, brown, .55 * dabs(p.x * 7 + p.z * 4, p.y * 5, 5, 5, .4, .4))
        # Rings of armor all the way down, and fine pale lines on the neck.
        c = blend(c, dark, .62 * smooth(.70, .98, sin(p.y * 330 if p.y > .06 else atan2(p.y - .045, p.z + .02) * 11)))
        c = blend(c, cream, .70 * smooth(.6, .95, sin(p.z * 420 + p.x * 90)) * smooth(.255, .29, p.y) * smooth(.36, .33, p.y))
        return blend(c, cream, .75 * smooth(.25, .75, -n.z) * smooth(.17, .20, p.y) * smooth(.28, .25, p.y))
    m.flesh(.0042, 8000, coat, grip=120)
    for s in (-1, 1):
        at, way = m.seat((s, .15, -.25), Vector((0, .376, -.018)), .004)
        m.eye("head", at, way, .0090, "e2b85a", .50)
        fin(m, "head", (s * .016, .352, .014), (s * .016, .338, .016), (s * .7, .2, .8), (s * .7, -.2, .8), .026, cream, straw, out=(0, 0, 1), thick=.0016, count=14)
        for y, z in ((.262, -.040), (.236, -.046), (.208, -.042)):
            a = m.on_skin(Vector((s * .012, y, z)), (s * .5, 0, -1), -.001)
            if a:
                m.tube("core", [a, a + Vector((s * .004, .003, -.007))], [.0030, .0005], cream, 6)
    for y in (.300, .275, .245, .215, .185, .150, .118):
        # Small spikes down its back.
        a = m.on_skin(Vector((0, y, .02)), (0, .1, 1), -.001)
        if a:
            m.tube(m.skin(a), [a, a + Vector((0, .003, .010))], [.0040, .0005], cream, 6)
    fin(m, "core", (0, .236, .024), (0, .190, .036), (0, .12, 1), (0, -.15, 1), .034, cream, brown, thick=.0018, count=30)
    m.scale(1.35)
    m.save()


def manatee():
    gray, dark, pale, green = "8b8784", "625f5f", "b5aea6", "7d8a62"
    y = .62
    spine = [(y - .10, -1.75), (y - .05, -1.42), (y, -1.02), (y + .02, -.55), (y + .02, .0), (y, .52), (y - .03, .95), (y - .06, 1.32), (y - .08, 1.62), (y - .09, 1.86)]

    def thick(t):
        return (.19 + .10 * smooth(.02, .20, t) + .20 * sin(pi * smooth(.10, .78, t))) * (1 - .60 * smooth(.60, .92, t)) * smooth(-.05, .03, t) if t < .92 else .10

    def coat(p, n, own, t):
        c = blend(gray, dark, .45 * dabs(p.x * .8 + p.y * .5, p.z * .8, 6, 6, .42, .4) + .25 * smooth(.4, 1, n.y))
        c = blend(c, dark, .38 * smooth(.75, .98, sin(p.z * 34 + 3 * p.y + sin(p.x * 9))) * smooth(-.6, .2, n.y))
        c = blend(c, green, .42 * dabs(p.x * .7, p.z * .6, 5, 4, .4, .4) * smooth(.3, .9, n.y) * smooth(.15, .3, t))
        c = blend(c, pale, .55 * smooth(-.2, -.8, n.y))
        return blend(c, pale, .45 * smooth(.09, .02, t))
    s = Chain("manatee", spine, 4, thick, .044, 11000, coat, grip=6, wide=1.12, tall=.92, steps=9, finer=1,
              bulges=(("head", (-.085, y - .17, -1.70), .125, (1, 1.05, 1)), ("head", (.085, y - .17, -1.70), .125, (1, 1.05, 1)), ("head", (0, y - .10, -1.78), .110, (1.1, .8, 1))))
    m = s.model
    for k in (-1, 1):
        at, way = m.seat((k, .38, -.35), Vector((0, y - .02, -1.50)), .014)
        bead(m, "head", at, .030, "231d20", k)
        m.orb("head", Vector((k * .050, y - .045, -1.868)), (.022, .014, .012), "433c3d", n=12)
        for i in range(12):
            # Stiff bristles on its big soft lips.
            a = m.on_skin(Vector((k * (.05 + .035 * (i % 4)), y - .13 - .045 * (i // 4), -1.7)), (k * .12, 0, -1), -.004)
            if a:
                m.tube("head", [a, a + Vector((k * .012, -.012, -.050))], [.0050, .0008], "efe6d6", 5)
        # Flippers with nails, which it walks on.
        root = Vector((k * .34, y - .22, -.92))
        rings = []
        way = Vector((k * .62, -.62, .30)).normalized()
        across = way.cross(Vector((k * .5, .6, 0))).normalized()
        thin = way.cross(across).normalized()
        for i in range(18):
            t = i / 17
            w = (.085 + .060 * smooth(0, .6, t)) * sqrt(max(0, 1 - max(0, (t - .68) / .32) ** 2.4)) + .004
            rings.append([(root + way * (.62 * t) + across * (w * cos(a) + .12 * t * t) + thin * (.055 * (1 - .6 * t) * sin(a)), blend(gray, dark, .4 * smooth(.2, .9, sin(t * 20 + a)))) for a in (tau * j / 20 for j in range(20))])
        m.surface(rings, s.holder(-.92))
    # A round paddle for a tail.
    rings = []
    base = Vector((0, y - .09, 1.66))
    for i in range(30):
        t = i / 29
        w = (.13 + .36 * smooth(0, .55, t)) * sqrt(max(0, 1 - max(0, (t - .55) / .45) ** 2.2)) + .004
        rings.append([(base + Vector((w * cos(a), .060 * (1 - .75 * t) * sin(a), .86 * t)), blend(blend(gray, dark, .45 * dabs(cos(a) * .5 + .5, t, 6, 6, .4, .4)), dark, .5 * smooth(.85, 1, t))) for a in (tau * j / 30 for j in range(30))])
    m.surface(rings, s.holder(9))
    m.save()


def reef_squid():
    """It hovers with its arms ahead, and shoots off with them behind."""
    sand, violet, green, gold, white = "d3b48e", "8a6478", "6fb0a0", "e6c264", "f5ead4"
    y = .16
    spine = [(y - .010, -.36), (y - .008, -.28), (y, -.19), (y + .004, -.08), (y + .006, .04), (y + .006, .16), (y + .004, .26), (y, .34)]

    def thick(t):
        return .012 + .030 * smooth(0, .22, t) if t < .27 else .058 * (1 - .86 * smooth(.35, 1, t) ** 1.5) * smooth(.22, .33, t) + .004

    def coat(p, n, own, t):
        c = blend(sand, white, .45 * smooth(.2, -.6, n.y))
        # Freckles that open and close, over a green shine.
        c = blend(c, violet, .75 * dabs(p.x * 9 + p.y * 4, p.z * 8, 6, 6, .24, .22) * smooth(-.4, .3, n.y))
        c = blend(c, green, .5 * smooth(.5, .95, n.y) * smooth(.3, .5, t))
        return blend(c, gold, .6 * dabs(p.x * 6 + .2, p.z * 6 + .1, 5, 5, .14, .14))
    s = Chain("reef_squid", spine, 3, thick, .0086, 8000, coat, grip=44, wide=1.12, tall=.86, steps=8, bulges=(("up_0", (-.036, y, -.165), .030, (1, 1, 1)), ("up_0", (.036, y, -.165), .030, (1, 1, 1))))
    m = s.model
    for k in (-1, 1):
        at, way = m.seat((k, .20, -.12), Vector((0, y, -.165)), .012)
        m.orb("up_0", at + way * .002, (.026, .026, .026), lambda out: blend(blend("7fbfa8", "1d191d", 1 - smooth(.42, .56, sqrt(out.y ** 2 + (out.z * 1.2) ** 2)) if out.x * k > 0 else 0), "ffffff", .85 * smooth(.92, .98, out.dot(Vector((k * .5, .75, -.45)).normalized()))), n=26)
        # A fin like a skirt runs all along each side.
        rings = []
        for i in range(34):
            t = i / 33
            a = Vector((k * .048 * (1 - .8 * smooth(.4, 1, t)), y + .004, -.115 + .445 * t))
            w = .066 * sin(pi * (.06 + .90 * t)) ** .7
            rings.append([(a + Vector((k * w * (.5 - .5 * cos(u)), .0035 * sin(u) + .012 * sin(t * 13) * (.5 - .5 * cos(u)), 0)), blend(blend(white, sand, .4), green, .55 * smooth(.6, 1, .5 - .5 * cos(u)))) for u in (tau * j / 14 for j in range(14))])
        m.surface(rings, lambda p: {s.holder(p[2]): 1})
    for i in range(10):
        a = tau * i / 10
        long = .165 if i not in (3, 7) else .210
        root = Vector((.017 * cos(a), y - .006 + .014 * sin(a), -.325))
        end = root + Vector((.040 * cos(a), .022 * sin(a) - .030, -long))
        m.tube("head", [root + Vector((0, 0, .02)), root.lerp(end, .5) + Vector((.012 * cos(a), .010 * sin(a), 0)), end], [.0115, .0075, .0016 if long < .2 else .0045], lambda t: blend(sand, violet, .6 * smooth(.3, .8, sin(t * 24))), 9)
    m.save()


# --- Snails and slugs of the sea ------------------------------------------------------------------

def snail(name, long, wide, foot, dark, *, up=.014, eyes=.0045, stalks=.022, steps=6, seat=(1.9, .92), rise=.4, tops=None, ahead=1.0):
    """The soft part: a broad foot with a head and two feelers. "seat" is how high and how far
    forward they sit. With "tops" the eyes are on their ends, with a ring of that color. "ahead"
    is how far the head reaches out, in halves of the foot."""
    half = long * .5
    spine = [(up, -half * ahead), (up * 1.15, -half * .66 * ahead), (up * 1.2, -half * .2), (up * 1.1, half * .25), (up * .8, half * .66), (up * .5, half)]
    s = Chain(name, spine, 2, lambda t: up * (.95 - .45 * smooth(.5, 1, t)) * smooth(-.12, .10, t), up * .22, 5000, lambda p, n, own, t: blend(blend(foot, dark, .5 * dabs(p.x * 14, p.z * 12, 6, 6, .3, .3)), foot, .5 * smooth(.2, -.5, n.y)), grip=3.0 / long, wide=wide / up * .5, tall=1.0, horns=(wide * .16, up * seat[0], -half * seat[1]), steps=steps)
    m = s.model
    for side, k in SIDES:
        a = m.at("horn_" + side)
        if tops:
            end = a + Vector((k * stalks * .45, stalks * .62, -stalks * .62))
            m.tube("horn_" + side, [a - Vector((0, up * .7, -.010)), a.lerp(end, .5) + Vector((k * .006, .004, 0)), end], [up * .36, up * .30, up * .27], lambda t: blend(blend(foot, dark, .45 * smooth(.3, .8, sin(t * 22))), tops, smooth(.86, .94, t)), 12)
            m.orb("horn_" + side, end + Vector((k * .002, .004, -.004)), (eyes * 1.05,) * 3, lambda out: tone(tops), n=14)
            m.eye("horn_" + side, end + Vector((k * .004, .006, -.006)), Vector((k * .45, .35, -1)).normalized(), eyes, tops, .55)
            continue
        m.tube("horn_" + side, [a - Vector((0, up * .7 * min(1, rise * 2.5), -.004)), a + Vector((k * stalks * .3, stalks * rise * .9, -stalks * .5)), a + Vector((k * stalks * .6, stalks * rise, -stalks))], [up * .24, up * .17, up * .05], blend(foot, dark, .3), 8)
        if not eyes:
            continue
        bead(m, "horn_" + side, a + Vector((k * stalks * .12, stalks * .10, -stalks * .10)), eyes, "231c1e", k, 10)
    return s


def dog_whelk():
    white, band, gray = "efe6d3", "8d6a50", "bdb3a4"
    s = snail("dog_whelk", .150, .052, "d9cfbd", "8a7f72")

    def shell(t, turn, a):
        c = blend(blend(white, gray, .35 * dabs(a / tau, t * 3, 7, 7, .4, .3)), band, .80 * smooth(.3, .7, sin(a * 3 + .6)))
        c = blend(c, gray, .6 * smooth(.75, .97, sin(a * 11)))
        return blend(c, "c98f72", .85 * smooth(.975, 1, t))
    spiral(s.model, "core", (-.026, .060, -.022), (.0, .40, .92), .066, .130, 3.4, shell, flare=1.05, lip=(.032, .16), inside="c98f72", bumps=lambda t, turn, a: .030 * smooth(.2, .9, sin(a * 11)), tight=.50)
    s.model.save()


def limpet():
    gray, cream, dark, green = "a39a86", "e4dac2", "6b6254", "8a8f62"
    s = snail("limpet", .120, .070, "b9ab8a", "7d7360", up=.011, stalks=.030, eyes=0, seat=(.75, .92), rise=.02)
    rings = []
    for i in range(46):
        q = i / 45
        ring = []
        for j in range(120):
            a = tau * j / 120
            rib = smooth(-.5, .8, sin(a * 24))
            wide = (.074 * (1 + .035 * rib * q)) * q
            c = blend(blend(gray, cream, .75 * rib), dark, .55 * smooth(.55, .95, sin(q * 27 + sin(a * 5))))
            c = blend(c, green, .4 * dabs(a / tau, q, 9, 5, .4, .4) * smooth(.3, .5, q))
            ring.append((Vector((sin(a) * wide * .88, .076 - .066 * q ** 1.25 + .0022 * rib * q, cos(a) * wide - .012 * (1 - q))), blend(c, cream, .85 * (1 - smooth(.10, .18, q)))))
        rings.append(ring)
    s.model.surface(rings, "core", capped=False)
    # A few barnacles have moved in.
    for a, q in ((.6, .62), (2.3, .70), (3.9, .55), (4.4, .74)):
        at = Vector((sin(a) * .066 * q, .076 - .066 * q ** 1.25, cos(a) * .074 * q - .012 * (1 - q)))
        out = Vector((sin(a) * .6, .8, cos(a) * .6)).normalized()
        s.model.tube("core", [at - out * .003, at + out * .008], [.0085, .0042], "efe8d8", 9)
        s.model.tube("core", [at + out * .0075, at + out * .0084], [.0026, .0022], dark, 8)
    s.model.save()


def chiton():
    olive, dark, cream, rust = "77785a", "45463a", "dcd0a6", "9b6a4c"
    s = snail("chiton", .160, .062, "a89a78", "6b614c", up=.010, stalks=.004, eyes=.0006)
    # A girdle like a scaly belt, and eight plates that overlap like roof tiles.
    rings = []
    for i in range(30):
        t = i / 29
        z = -.088 + .176 * t
        w = .048 * sqrt(max(0, 1 - abs(2 * t - 1) ** 2.6)) + .0006
        rings.append([(Vector((w * cos(a), .010 + .017 * max(0, sin(a)) * min(1, w / .03) - .004 * max(0, -sin(a)), z)), blend(blend(olive, dark, .85 * smooth(.2, .7, sin(t * 60)) * smooth(.3, .6, abs(cos(a)))), cream, .45 * dabs(a / tau, t, 16, 14, .22, .22))) for a in (tau * j / 28 for j in range(28))])
    s.model.surface(rings, lambda p: {s.holder(p[2]): 1})
    for i in range(8):
        t = (i + .5) / 8
        z = -.074 + .148 * t
        w = .032 * sqrt(max(.12, 1 - abs(2 * t - 1) ** 2.4))
        rings = []
        for j in range(9):
            u = j / 8
            q = z + .0135 * (1 - 2 * u)
            size = sin(pi * min(1, .12 + .88 * (1 - u) + .06)) ** .35 if u > .5 else 1 - .25 * (1 - 2 * u) ** 2
            rings.append([(Vector((w * x * size, .0235 + (.0125 + .0035 * (1 - u)) * (1 - abs(x) ** 1.25) * (1 if up else .35), q)), blend(blend(blend(olive, rust, .5 * (i % 2)), dark, .60 * smooth(.3, .9, sin(abs(x) * 17 + u * 8))), cream, .75 * (1 - smooth(.08, .16, abs(x))) + .5 * smooth(.12, .02, u))) for x, up in [(-1 + 2 * k / 12, True) for k in range(13)] + [(1 - 2 * k / 6, False) for k in range(1, 6)]])
        s.model.surface(rings, s.holder(z))
    s.model.save()


def queen_conch():
    peach, rose, tan, brown, cream = "ecc49a", "ec9a8c", "d2a473", "93683f", "f6ead2"
    s = snail("queen_conch", .34, .110, "b3a07c", "5f5440", up=.036, stalks=.090, eyes=.0165, seat=(1.1, 1.62), tops="e9c65a", ahead=1.62)
    m = s.model

    def shell(t, turn, a):
        c = blend(blend(peach, tan, .5 * dabs(a / tau, t * 4, 7, 9, .4, .3)), brown, .55 * smooth(.45, .9, sin(turn * 7 + 2 * sin(a * 2))))
        c = blend(c, cream, .55 * smooth(.6, .95, sin(a * 9)))
        return blend(c, rose, .9 * smooth(.96, 1, t))

    def knobs(t, turn, a):
        # Blunt spikes round its shoulder.
        return .34 * smooth(.35, .95, sin(turn * 8 + 1)) * smooth(.5, .95, cos(a - .95)) * smooth(.45, .7, t) + .02 * smooth(.3, .9, sin(a * 9))
    spiral(m, "core", (-.080, .165, -.050), (.0, .30, .95), .160, .225, 3.6, shell, flare=1.05, lip=(.070, .50), inside=rose, bumps=knobs, tight=.52, rows=210, n=34)
    m.save()


def sea_slug():
    white, orange, violet, gold = "f3e9e4", "e8823f", "9d7bc4", "f3c85a"
    spine = [(.018, -.110), (.021, -.080), (.021, -.040), (.020, .005), (.018, .050), (.013, .095), (.006, .140)]
    s = Chain("sea_slug", spine, 3, lambda t: .0185 * (1 - .72 * smooth(.45, 1, t)) * smooth(-.14, .10, t) + .0015, .0036, 5000, lambda p, n, own, t: blend(blend(white, violet, .35 * smooth(.2, .8, n.y)), orange, .75 * (1 - smooth(.10, .22, abs(p.x) / .02)) * smooth(.3, .8, n.y) * smooth(.12, .2, t)), grip=90, wide=1.1, tall=.95, horns=(.0075, .036, -.088))
    m = s.model
    for side, k in SIDES:
        a = m.at("horn_" + side)
        m.tube("horn_" + side, [a - Vector((0, .004, 0)), a + Vector((k * .004, .012, -.002)), a + Vector((k * .007, .026, -.006))], [.0036, .0038, .0010], lambda t: blend(orange, gold, .8 * smooth(.2, .8, sin(t * 30))), 8)
        b = Vector((k * .010, .018, -.112))
        m.tube("head", [b, b + Vector((k * .014, .003, -.018)), b + Vector((k * .024, .001, -.034))], [.0036, .0026, .0006], blend(white, violet, .5), 7)
    # Clusters of frills along its back, each with a bright tip where it keeps the stings.
    for i in range(9):
        z = -.055 + .160 * i / 8
        for k in (-1, 1):
            for j in range(4):
                a = m.on_skin(Vector((k * (.006 + .003 * j), .02, z + .004 * (j % 2))), (k * (.25 + .28 * j), 1, 0), -.001)
                if not a:
                    continue
                size = .036 * (1 - .45 * abs(i - 3.5) / 5) * (1 - .10 * j)
                end = a + Vector((k * (.25 + .28 * j), .95 - .15 * j, .55)).normalized() * size
                m.tube(m.skin(a), [a, a.lerp(end, .55) + Vector((0, .003, 0)), end], [.0030, .0040, .0007], lambda t: blend(blend(white, orange, smooth(.1, .5, t)), blend(violet, white, .3), smooth(.72, .84, t)), 8)
    m.scale(1.5)
    m.save()


# --- Stars, anemones and urchins ------------------------------------------------------------------

class Star:
    """A middle with arms all round that bend. "place" gives the joints of arm i."""

    def __init__(self, name, middle, arms, joints, place):
        bones = {"core": (None, Vector(middle))}
        for i in range(arms):
            above = "core"
            for k in range(joints):
                bones["arm%d_%d" % (i, k)] = (above, Vector(place(i, k)))
                above = "arm%d_%d" % (i, k)
        self.model = Creature(name, bones)
        self.arms, self.joints, self.place = arms, joints, place


def sea_star(name, R, r, high, coat, *, joints=4, puff=1.0, tip=.30, spines=None, voxel=None, triangles=9000):
    """Five thick arms. "coat" gets how far out along the arm a point is, how far off its middle, and the height."""
    turn = lambda i: tau * i / 5
    s = Star(name, (0, high * .45, 0), 5, joints, lambda i, k: Vector((sin(turn(i)), 0, -cos(turn(i)))) * (r * .8 + (R - r * .8) * k / joints) + Vector((0, high * .40, 0)))
    m = s.model
    m.ball("core", (0, high * .42, 0), r, (1, high * .55 / r, 1))
    for i in range(5):
        way = Vector((sin(turn(i)), 0, -cos(turn(i))))
        for k in range(30):
            t = k / 29
            at = way * (r * .35 + (R * .97 - r * .35) * t)
            wide = r * (.80 * puff * (1 - t) + tip * t)
            bone = max(0, min(joints - 1, int((at.length - r * .8) / (R - r * .8) * joints)))
            m.ball("arm%d_%d" % (i, bone) if at.length > r * .8 else "core", at + Vector((0, high * .42 * (1 - .45 * t), 0)), wide, (1, high * .52 * (1 - .35 * t) / wide, 1))

    def paint(p, n, own):
        flat = sqrt(p.x ** 2 + p.z ** 2)
        a = (atan2(p.x, -p.z) + tau / 10) % (tau / 5) - tau / 10
        return coat(flat * cos(a) / R, flat * sin(a) / r, n.y, p)
    m.flesh(voxel or R * .022, triangles, paint, grip=9 / R)
    if spines:
        count, size, color = spines
        for i in range(5):
            way = Vector((sin(turn(i)), 0, -cos(turn(i))))
            side = Vector((way.z, 0, -way.x))
            for k in range(count):
                t = (k + .6) / count
                for x in (-.55, 0, .55):
                    a = m.on_skin(way * R * (.10 + .86 * t) + side * (r * .70 * x * (1 - .7 * t)) + Vector((0, high * .5, 0)), side * x * .8 + Vector((0, 1, 0)), 0)
                    if a:
                        m.orb(m.skin(a), a, (size * (1 - .4 * t),) * 3, color, n=7)
    return m


def starfish():
    orange, deep, pale = "de7a3e", "b1512f", "f6d2a0"

    def coat(u, v, up, p):
        c = blend(orange, deep, .5 * dabs(p.x * 5, p.z * 5, 5, 5, .4, .4))
        return blend(c, pale, .9 * smooth(.1, -.4, up))
    m = sea_star("starfish", .30, .078, .074, coat, spines=(13, .0062, pale), tip=.26)
    m.orb("core", Vector((.022, .080, .020)), (.0085, .005, .0085), "f8e6c6", n=9)
    m.save()


def cushion_star():
    green, rust, cream = "8f9a63", "c97f4f", "efe2bb"

    def coat(u, v, up, p):
        c = blend(green, rust, .75 * dabs(p.x * 6, p.z * 6, 5, 5, .42, .42))
        return blend(c, cream, .9 * smooth(.1, -.4, up))
    sea_star("cushion_star", .135, .092, .058, coat, joints=2, puff=1.05, tip=.36, spines=(8, .0046, cream), voxel=.0048).save()


def brittle_star():
    rust, dark, cream = "a35b45", "4f3434", "ecd4b0"

    def coat(u, v, up, p):
        c = blend(rust, dark, .85 * smooth(.2, .7, sin(u * 58)))
        c = blend(c, cream, .9 * (1 - smooth(.10, .16, abs(((atan2(p.x, -p.z) / tau * 10) % 1) - .5))) * smooth(.17, .12, u))
        return blend(c, cream, .7 * smooth(.1, -.4, up))
    m = sea_star("brittle_star", .33, .046, .040, coat, joints=6, puff=.30, tip=.10, voxel=.0052, triangles=9500)
    for i in range(5):
        way = Vector((sin(tau * i / 5), 0, -cos(tau * i / 5)))
        side = Vector((way.z, 0, -way.x))
        for k in range(26):
            # Combs of thin spines down both sides of each arm.
            t = k / 25
            for s in (-1, 1):
                a = way * (.055 + .260 * t) + side * s * .010 * (1 - .6 * t) + Vector((0, .014, 0))
                m.tube(m.skin(a), [a, a + (side * s + way * .35).normalized() * (.020 * (1 - .5 * t))], [.0017, .0003], cream, 5)
    m.save()


def polyp(name, *, foot, high, rows, coat, arm, mouth, joints=2, lean=.9, size=1.0, droop=.0):
    """An anemone: a soft column and rings of tentacles. "rows" lists [count, how far from the
    mouth, length, thickness] of each ring."""
    spots = []
    for row, (count, out, long, thick) in enumerate(rows):
        for i in range(count):
            spots.append((tau * (i + .5 * (row % 2)) / count, out, long * (1 - .10 * (i % 3)), thick, row))

    def along(i, t):
        turn, out, long, thick, row = spots[i]
        way = Vector((sin(turn), 0, -cos(turn)))
        spread = lean * (.35 + .65 * out / foot)
        return way * (out + long * (spread * t + .25 * spread * t * t)) + Vector((0, high + long * (.95 - .55 * spread) * t - long * (.35 * spread + droop) * t * t, 0))
    s = Star(name, (0, high * .5, 0), len(spots), joints, lambda i, k: along(i, k / joints))
    m = s.model
    rings = []
    for i in range(26):
        t = i / 25
        # Out at the foot, in at the waist and out again round the mouth.
        r = foot * (1.12 - .30 * sin(pi * min(1, t * 1.05)) + .10 * smooth(.7, 1, t))
        rings.append([(Vector((r * cos(a) * (1 + .012 * sin(a * 9)), high * t, r * sin(a))), coat(t, a / tau)) for a in (tau * j / 40 for j in range(40))])
    for i in range(1, 12):
        t = i / 11
        r = foot * 1.22 * (1 - t) + .002
        rings.append([(Vector((r * cos(a), high * (1 + .10 * sin(pi * t) - .16 * t * t), r * sin(a))), mouth(t, a / tau)) for a in (tau * j / 40 for j in range(40))])
    m.surface(rings, "core")
    for i, (turn, out, long, thick, row) in enumerate(spots):
        for k in range(joints):
            a, b = k / joints, (k + 1) / joints
            path = [along(i, a + (b - a) * j / 4) for j in range(5)]
            if k == 0:
                path[0] -= Vector((0, high * .10, 0))
            m.tube("arm%d_%d" % (i, k), path, [thick * (1 - .62 * (a + (b - a) * j / 4)) for j in range(5)], lambda t, a=a, b=b: arm(a + (b - a) * t), 9)
        m.orb("arm%d_%d" % (i, joints - 1), along(i, 1), (thick * .40,) * 3, arm(1), n=8)
    if size != 1:
        m.scale(size)
    m.save()


def anemone():
    red, deep, rose, blue = "b8403a", "7d2a30", "d9736a", "5d8fce"
    polyp("anemone", foot=.082, high=.078, rows=((14, .030, .070, .0092), (20, .052, .080, .0092), (26, .076, .078, .0088)),
          coat=lambda t, a: blend(blend(red, deep, .5 * smooth(.3, .9, sin(a * tau * 14))), blend(red, blue, .95 * smooth(.2, .7, sin(a * tau * 24))), smooth(.90, .96, t)),
          arm=lambda t: blend(red, rose, .75 * t), mouth=lambda t, a: blend(blend(red, rose, .5), deep, max(smooth(.75, .95, t), .4 * smooth(.3, .9, sin(a * tau * 16)))))


def snakelocks():
    green, violet, brown, pale = "7fae5c", "b565b8", "8b7d5b", "b8cf86"
    polyp("snakelocks", foot=.070, high=.050, rows=((12, .024, .150, .0088), (18, .044, .185, .0088), (22, .066, .190, .0084)), joints=3, lean=.95, droop=.10,
          coat=lambda t, a: blend(brown, "6b6248", .5 * smooth(.3, .9, sin(a * tau * 12))), arm=lambda t: blend(blend(green, pale, .4 * t), violet, smooth(.86, .95, t)),
          mouth=lambda t, a: blend(blend(green, brown, .5), "5f6b3f", smooth(.7, .95, t)))


def urchin_of(name, r, long, thick, count, test, spine, *, flat=.62, pale=None, eyes=None, jitter=.0):
    """A ball of needles. Every needle has a joint, so that it can point at a shadow."""
    spots = []
    for i in range(count):
        y = 1 - 1.12 * (i + .5) / count
        a = i * 2.39996
        q = sqrt(max(0, 1 - y * y))
        spots.append(Vector((q * cos(a), y, q * sin(a))))
    middle = Vector((0, r * flat + .004, 0))
    foot = lambda v: middle + Vector((v.x * r, v.y * r * flat, v.z * r))
    s = Star(name, middle, count, 1, lambda i, k: foot(spots[i]))
    m = s.model
    m.orb("core", middle, (r, r * flat, r), lambda out: test(out), n=40)
    for i, v in enumerate(spots):
        way = Vector((v.x, v.y * .9 + .16, v.z)).normalized()
        size = long * (.72 + .28 * abs(sin(i * 5.3))) * (1 - .22 * smooth(.3, -.1, v.y))
        a = foot(v)
        m.tube("arm%d_0" % i, [a - way * thick, a + way * size * .12, a + way * size * .6, a + way * size], [thick * 1.35, thick, thick * .66, thick * .10], spine, 8)
        # A ring of shorter ones round each long one.
        for k in range(3):
            turn = i + k * tau / 3
            side = way.orthogonal().normalized()
            b = a + (side * cos(turn) + way.cross(side) * sin(turn)) * r * .17
            m.tube("arm%d_0" % i, [b - way * thick, b + way * size * .30, b + (way + (b - a) * 1.4 / r).normalized() * size * .52], [thick * .85, thick * .60, thick * .08], spine, 6)
    if eyes:
        for i in range(5):
            a = tau * i / 5
            m.orb("core", middle + Vector((cos(a) * r * .42, r * flat * .92, sin(a) * r * .42)), (.0055, .0035, .0055), eyes, n=9)
        m.orb("core", middle + Vector((0, r * flat * 1.0, 0)), (.012, .008, .012), "d98a3e", n=12)
    m.save()


def urchin():
    violet, deep, pale = "7d5690", "4a3358", "c9a9cf"
    urchin_of("urchin", .098, .078, .0050, 62, lambda out: blend(deep, violet, .5 * smooth(.2, .9, sin(atan2(out.x, out.z) * 10))), lambda t: blend(blend(violet, deep, .5 * smooth(.3, .0, t)), pale, .75 * smooth(.55, 1, t)))


def diadema():
    black, blue, gray = "2a2730", "5f86c9", "6b6672"
    urchin_of("diadema", .088, .30, .0044, 58, lambda out: blend(black, "443c50", .5 * smooth(.2, .9, sin(atan2(out.x, out.z) * 10))), lambda t: blend(black, gray, .55 * smooth(.2, .9, sin(t * 46)) * smooth(.1, .3, t)), flat=.60, eyes=blue)


def christmas_tree_worm():
    """Two spirals of feathers on a stony coral. They sink into the tube when a shadow passes."""
    red, gold, white, coral, dark = "d8503f", "f1b04a", "fbf3e2", "c99a5c", "8a6238"
    place = lambda i, k: Vector(((-1 if i % 2 else 1) * .034 + (0 if i < 2 else .125), .150 + (0 if i < 2 else -.026), -.010 + (0 if i < 2 else .055)))
    s = Star("christmas_tree_worm", (0, .02, 0), 4, 1, place)
    m = s.model
    rings = []
    for i in range(32):
        q = i / 31
        ring = []
        for j in range(72):
            a = tau * j / 72
            wide = .245 * q * (1 + .07 * sin(a * 3 + 1) + .03 * sin(a * 7))
            c = blend(coral, dark, .55 * dabs(cos(a) * q * .9 + .5, sin(a) * q * .9 + .5, 26, 26, .30, .30))
            ring.append((Vector((cos(a) * wide, .148 * (1 - q ** 2.6) ** .7 + .010 * sin(a * 5) * q * (1 - q), sin(a) * wide)), blend(c, dark, .5 * smooth(.85, 1, q))))
        rings.append(ring)
    m.surface(rings, "core", capped=False)
    for i in range(4):
        root = place(i, 0)
        big = 1.0 if i < 2 else .72
        color, tip = ((red, gold), (blend("3f78b8", white, .1), white))[i // 2]
        m.tube("core", [root - Vector((0, .06, 0)), root + Vector((0, .006, 0))], [.018 * big, .015 * big], "e6d8b8", 12)
        m.tube("arm%d_0" % i, [root - Vector((0, .02, 0)), root + Vector((0, .150 * big, 0))], [.0070 * big, .0020], white, 8)
        for k in range(120):
            # One long feather winds up round the stem and gets smaller, like a fir.
            t = k / 119
            a = t * tau * 5.2 * (1 if i % 2 else -1)
            y = .008 + .140 * t
            long = .062 * (1 - t) ** .8 + .006
            b = root + Vector((0, y * big, 0))
            out = Vector((cos(a), .28, sin(a)))
            m.tube("arm%d_0" % i, [b, b + out * long * .55 * big + Vector((0, .003, 0)), b + out * long * big], [.0026 * big, .0036 * big, .0010], lambda t: blend(color, tip, smooth(.55, .95, t)), 5)
    m.save()


def jellyfish():
    """Upside down on the bottom, with its frilly arms up in the sun."""
    olive, brown, blue, cream = "8d9468", "6b5f4a", "6f9fc4", "efe8cf"
    count = 8
    way = lambda i: Vector((sin(tau * i / count), 0, -cos(tau * i / count)))
    s = Star("jellyfish", (0, .030, 0), count, 3, lambda i, k: way(i) * (.028 + .048 * k) + Vector((0, .048 + .030 * k - .006 * k * k, 0)))
    m = s.model
    rings = []
    for i in range(30):
        q = i / 29
        r = .175 * sin(pi * .5 * q) ** .9 + .001
        rings.append([(Vector((r * cos(a) * (1 + .035 * smooth(.8, 1, q) * sin(a * 24)), .004 + .044 * q ** 3.0, r * sin(a) * (1 + .035 * smooth(.8, 1, q) * sin(a * 24)))), blend(blend(olive, brown, .4), cream, .80 * smooth(.2, .8, sin(a * 16)) * smooth(.5, .8, q))) for a in (tau * j / 96 for j in range(96))])
    for i in range(12):
        q = 1 - i / 11
        r = .168 * q + .001
        rings.append([(Vector((r * cos(a), .048 - .010 * sin(pi * q) + .010 * (1 - q), r * sin(a))), blend(blend(brown, cream, .55 * smooth(.2, .8, sin(a * 16)) * smooth(.4, .8, q)), olive, .3)) for a in (tau * j / 96 for j in range(96))])
    m.surface(rings, "core", capped=False)
    for i in range(count):
        for k in range(3):
            a = way(i) * (.028 + .048 * k) + Vector((0, .048 + .030 * k - .006 * k * k, 0))
            b = way(i) * (.028 + .048 * (k + 1)) + Vector((0, .048 + .030 * (k + 1) - .006 * (k + 1) ** 2, 0))
            m.tube("arm%d_%d" % (i, k), [a, a.lerp(b, .5) + Vector((0, .003, 0)), b], [.0115 - .002 * k, .0110 - .002 * k, .0095 - .002 * k], blend(brown, cream, .35), 9)
            side = way(i).cross(Vector((0, 1, 0)))
            for j in range(13):
                # Frills like lettuce, and blue paddles between them.
                t = j / 13
                at = a.lerp(b, t) + side * (.017 * sin(j * 2.2 + i)) + Vector((0, .010 + .008 * sin(j * 3.1), 0))
                m.orb("arm%d_%d" % (i, k), at, (.0098, .0082, .0098), blend(blend(olive, "a8b07a", .5 + .5 * sin(j * 1.7 + i)), cream, .35 * (j % 3 == 0)), n=8)
            if k:
                p = a.lerp(b, .6)
                m.tube("arm%d_%d" % (i, k), [p, p + Vector((0, .024, 0)) + way(i) * .008, p + Vector((0, .044, 0)) + way(i) * .012], [.0050, .0085, .0020], blend(blue, "4a6fb0", .3 * (i % 2)), 9, .5)
    m.save()


ALL = [shore_crab, mangrove_crab, fiddler_crab, hermit_crab, spiny_lobster, prawn, arctic_char, blenny, queen_parrotfish, lined_seahorse, manatee, reef_squid,
       dog_whelk, limpet, chiton, queen_conch, sea_slug, starfish, cushion_star, brittle_star, anemone, snakelocks, urchin, diadema, christmas_tree_worm, jellyfish]
