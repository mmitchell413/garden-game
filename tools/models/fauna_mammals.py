"""Mammals that walk, run, climb and dig. See critter.py.

All of them share one skeleton, so src/world/fauna_model.gd walks a mole and a fox by the same
rules. Tails have as many links as they need.
"""
from critter import Creature, Vector, blend, cos, dabs, pi, sin, sqrt, tau
from kit.core import smooth, tone


class Mammal:
    def __init__(self, name, *, hips, chest, rump, belly, ribs, head, skull, muzzle, legs, tail, voxel, triangles=9500,
                 neck=.9, waist=0.0, cheeks=.0, arms=None, feet=(1.0, 1.0), stance=.62, brow=.3, hands=True, fine=False, grip=24.0, low=.35, flare=.0):
        """In gnome heights. "hips" and "chest" are [height, z] of the spine's ends, "head" the middle
        of the skull. "rump", "belly" and "ribs" are radii, "skull" is [wide, tall, long]. "muzzle" is
        [length, wide, tall, drop]. "legs" is [thigh, shin, paw] radii. "tail" is [links, length,
        radii from root to tip, rise]. "low" is how high on the rump it begins.
        "flare" widens the root of a long snout, so that it grows out of the face."""
        self.name = name
        hips, chest, head = (Vector((0, *at)) for at in (hips, chest, head))
        self.hips, self.chest, self.head, self.skull, self.muzzle = hips, chest, head, skull, muzzle
        self.rump, self.ribs, self.paws, self.feet_size = rump, ribs, legs, feet
        self.waist_drop = waist
        middle = hips.lerp(chest, .5) + Vector((0, waist, 0))
        joints = {"hips": (None, hips), "waist": ("hips", middle), "chest": ("waist", chest.lerp(middle, .25)),
                  "neck": ("chest", chest + Vector((0, ribs * .25, -ribs * .45))), "head": ("neck", head + Vector((0, -skull[1] * .2, skull[2] * .45)))}
        links, length, *tail_radii, rise = tail
        root = hips + Vector((0, rump * low, rump * .82))
        self.tail_at = [root + Vector((0, rise * length * (i / max(1, links)), length * i / max(1, links))) for i in range(links + 1)]
        for i in range(links):
            joints["tail_%d" % i] = ("tail_%d" % (i - 1) if i else "hips", self.tail_at[i])
        arm = arms or legs
        for side, s in (("l", -1), ("r", 1)):
            sx, hx = s * ribs * stance, s * rump * stance
            cy, hy = chest.y, hips.y
            joints["arm_" + side] = ("chest", (sx, cy - ribs * .25, chest.z))
            joints["elbow_" + side] = ("arm_" + side, (sx * 1.03, cy * .42, chest.z + cy * .16))
            joints["wrist_" + side] = ("elbow_" + side, (sx, arm[2] * .8, chest.z - cy * .04))
            joints["thigh_" + side] = ("hips", (hx, hy - rump * .2, hips.z))
            joints["knee_" + side] = ("thigh_" + side, (hx * 1.12, hy * .50, hips.z - hy * .24))
            joints["hock_" + side] = ("knee_" + side, (hx, hy * .24, hips.z + hy * .22))
            joints["foot_" + side] = ("hock_" + side, (hx, legs[2] * .75, hips.z + hy * .02))
        self.model = m = Creature(name, joints)
        self.voxel, self.triangles, self.grip, self.fine = voxel, triangles, grip, fine
        # One long body, thick enough that no ball shows.
        steps = 15
        for i in range(steps):
            t = i / (steps - 1)
            r = rump * (1 - smooth(0, .5, t)) + belly * (smooth(0, .5, t) - smooth(.5, 1, t)) + ribs * smooth(.5, 1, t)
            at = hips.lerp(chest, t) + Vector((0, waist * sin(pi * t), 0))
            m.ball("hips" if t < .33 else "waist" if t < .67 else "chest", at, r)
        for i in range(7):
            t = i / 6
            m.ball("neck", chest.lerp(head, t), ribs * .92 * (1 - t) * neck + min(skull) * .93 * t)
        m.ball("head", head, 1.0, skull)
        snout, wide, tall, drop = muzzle
        for i in range(7):
            t = i / 6
            r = 1 - .45 * t + flare * (1 - t) ** 2
            m.ball("head", head + Vector((0, -skull[1] * .18 - drop * t, -skull[2] * .55 - (snout) * t)), 1.0, (wide * r, tall * r, wide * r))
        for s in (-1, 1):
            if cheeks:
                m.ball("head", head + Vector((s * skull[0] * .55, -skull[1] * .30, -skull[2] * .30)), cheeks)
            if brow:
                m.ball("head", head + Vector((s * skull[0] * .50, skull[1] * .42, -skull[2] * .45)), skull[0] * brow)
        def thick(t):
            k = min(len(tail_radii) - 2, int(t * (len(tail_radii) - 1)))
            u = t * (len(tail_radii) - 1) - k
            return tail_radii[k] + (tail_radii[k + 1] - tail_radii[k]) * u
        for i in range(links * 6 + 1):
            t = i / (links * 6)
            m.ball("tail_%d" % min(links - 1, i // 6), self.tail_at[0].lerp(self.tail_at[-1], t), thick(t))
        for side, s in (("l", -1), ("r", 1)):
            m.limb("arm_" + side, m.at("arm_" + side), m.at("elbow_" + side), arm[0], arm[1])
            m.limb("elbow_" + side, m.at("elbow_" + side), m.at("wrist_" + side), arm[1], arm[2] * .86)
            if hands:
                self._paw("wrist_" + side, m.at("wrist_" + side), arm[2], feet[0])
            m.limb("thigh_" + side, m.at("thigh_" + side), m.at("knee_" + side), legs[0] * 1.35, legs[0] * .95)
            m.limb("knee_" + side, m.at("knee_" + side), m.at("hock_" + side), legs[0] * .95, legs[1])
            m.limb("hock_" + side, m.at("hock_" + side), m.at("foot_" + side), legs[1], legs[2] * .8)
            self._paw("foot_" + side, m.at("foot_" + side), legs[2], feet[1])

    def _paw(self, bone, at, r, long):
        m = self.model
        m.ball(bone, (at.x, r * .72, at.z), r, (1, .72, 1.05))
        if long > 1.4:
            # The sole reaches all the way to the toes.
            m.limb(bone, (at.x, r * .62, at.z), (at.x, r * .50, at.z - r * long * .95), r * .84, r * .74, (1, .66, 1), 7)
        for toe in (-1, 0, 1):
            m.ball(bone, (at.x + toe * r * .58, r * .46, at.z - r * long * (1.12 - .14 * abs(toe))), r * .46, (.9, 1, 1.15 * long))

    def cover(self, coat, shape=None):
        """"coat" gets the point, its normal, its bones and how far along the back it is."""
        a, b = self.hips, self.chest

        def color(p, n, own):
            t = (p.z - a.z) / (b.z - a.z)
            return coat(p, n, own, t)
        # A small one bends closer to its joints. Four bones at most move one point, and a wide
        # blend would drop a fifth in steps.
        self.model.flesh(self.voxel, self.triangles, color, shape, grip=24.0 * max(1.0, .40 / self.hips.y) if self.fine else self.grip)

    def under(self, p, n, own):
        """From 0 on the back to 1 on the belly, softly."""
        t = min(1, max(0, (p.z - self.hips.z) / (self.chest.z - self.hips.z)))
        line = self.hips.y + (self.chest.y - self.hips.y) * t
        body = smooth(.0, -1.0, .30 * n.y + .85 * (p.y - line) / (self.rump + (self.ribs - self.rump) * t))
        # A leg is only pale inside.
        inner = smooth(.25, -.75, n.x * (1 if p.x > 0 else -1) + .15 * n.y)
        legs = smooth(.35, .75, self.share(own, "arm", "elbow", "wrist", "thigh", "knee", "hock", "foot"))
        return body + (inner - body) * legs

    @staticmethod
    def share(own, *bones):
        return sum(w for b, w in own.items() if any(b.startswith(k) for k in bones))

    def ears(self, x, y, z, wide, tall, color, inner, lean=.25, point=.0, back=.0, deep=.55, bone="head", turn=.3):
        """Cupped ears. "point" from 0, round, to 1, pointed. "color" may be a function of the height."""
        m = self.model
        for s in (-1, 1):
            root = self.head + Vector((s * x, y, z))
            out = Vector((s * lean, 1, back)).normalized()
            face = Vector((s * turn, 0, -1)).normalized()
            face = (face - out * face.dot(out)).normalized()
            side = out.cross(face).normalized()
            for hollow in (False, True):
                rings = []
                for i in range(11):
                    t = 1 - (1 - i / 10) ** 1.9
                    round_ = sqrt(max(0, 1 - (max(0, t - .38) / .62) ** 2.2))
                    sharp = (1 - t) ** .75
                    w = wide * (.50 + .28 * smooth(0, .35, t) + .44 * t * (1 - point)) * (round_ * (1 - point) + sharp * point) * (.80 if hollow else 1) + .0008
                    d = wide * deep * (1 - .72 * t)
                    ring = []
                    for j in range(18):
                        a = tau * j / 18
                        c = cos(a)
                        # Hollow in front.
                        depth = sin(a) * d
                        if sin(a) > 0:
                            depth = d * (.28 - .85 * (1 - c * c) * (1 - .4 * t)) if not hollow else d * (.36 - .85 * (1 - c * c) * (1 - .4 * t))
                        elif hollow:
                            depth = d * (.26 - .85 * (1 - c * c) * (1 - .4 * t))
                        p = root + out * (tall * (t * (.93 if hollow else 1) * 1.10 - .18)) + side * (c * w) + face * depth
                        own = color(t) if callable(color) else color
                        ring.append((p, blend(blend(tone(inner, .72), inner, smooth(.0, .5, t)), own, smooth(.75, 1, t) * .4) if hollow else tone(own)))
                    rings.append(ring)
                m.surface(rings, bone)

    def eyes(self, yaw, pitch, radius, iris="2b1d1a", pupil=.8, depth=.75, z=0.0):
        for s in (-1, 1):
            at, look = self.model.seat((s * sin(yaw), pitch, -cos(yaw)), self.head + Vector((0, 0, z)), radius * depth)
            self.model.eye("head", at, look, radius, iris, pupil)

    def tip(self):
        snout, wide, tall, drop = self.muzzle
        return self.head + Vector((0, -self.skull[1] * .18 - drop, -self.skull[2] * .55 - snout - wide * .50))

    def nose(self, radii, color="4a3739", rise=.3):
        at = self.tip() + Vector((0, self.muzzle[2] * rise, 0))
        self.model.orb("head", at, radii, lambda out: blend(color, "ffffff", .16 * smooth(.4, .9, out.y)), n=14)
        return at

    def whiskers(self, length, color="cfc4b8", rows=3, spread=.5, thick=.0022):
        base = self.tip() + Vector((0, -self.muzzle[2] * .05, self.muzzle[1] * .55))
        for s in (-1, 1):
            for k in range(rows):
                a = base + Vector((s * self.muzzle[1] * .42, -self.muzzle[2] * .14 * k + self.muzzle[2] * .1, .004 * k))
                a = self.model.on_skin(a, (s * .7, 0, -.7), -.002) or a
                b = a + Vector((s * length, length * (.28 - .28 * k), length * spread))
                self.model.tube("head", [a, a.lerp(b, .5) + Vector((0, length * .06, 0)), b], [thick, thick * .8, thick * .2], color, 5)

    def smile(self, color="6b4c44", wide=.8, low=.55):
        snout, w, tall, drop = self.muzzle
        base = self.tip()
        for s in (-1, 1):
            path = []
            for i in range(13):
                t = i / 12
                way = Vector((s * w * wide * t, base.y - tall * low * (.4 + .6 * sin(pi * min(1, t * 1.1))) + tall * .25 * t * t, 0))
                hit = self.model.tree.ray_cast(Vector((way.x, way.y, base.z - 1)), Vector((0, 0, 1)))[0]
                # As far as the lips go, before the line would jump to the cheek.
                if hit and (not path or hit.z - path[-1].z < w * .30):
                    path.append(hit + Vector((0, 0, -w * .012)))
            if len(path) > 2:
                r = w * .040
                self.model.tube("head", path, [r] * (len(path) - 2) + [r * .7, r * .2], color, 6)

    def claws(self, bones, r, color, count=3, long=.5, spread=.58, reach=1.5):
        m = self.model
        for bone in bones:
            for side in "lr":
                at = m.at(bone + side)
                for k in range(count):
                    toe = (k / (count - 1) - .5) * 2
                    a = Vector((at.x + toe * r * spread, r * .5, at.z - r * reach * (1.0 - .1 * abs(toe))))
                    m.tube(lambda _, own=m.skin(a): own, [a, a + Vector((toe * r * .1, -r * .02, -r * long * .6)), a + Vector((toe * r * .14, -r * .32, -r * long))], [r * .16, r * .12, r * .02], color, 7)


def fur(p, size, amount=.5):
    """Fine soft locks that follow the back, from -amount to amount."""
    a = dabs(p.x / size * .36 + p.y / size * .22, p.z / size * .52, 6, 3, .26, .56)
    b = dabs(p.x / size * .25 - p.y / size * .33 + .4, p.z / size * .41 + .3, 6, 3, .24, .60)
    return amount * (.42 * a + .30 * b - .28)


def flecks(p, size):
    """Pale tips scattered through a rough coat, from 0 to 1."""
    a = dabs(p.x / size * .42 + p.y / size * .27, p.z / size * .62, 6, 3, .30, .46)
    b = dabs(p.x / size * .31 - p.y / size * .38 + .3, p.z / size * .50 + .2, 6, 3, .28, .50)
    return max(.8 * a, .65 * b)


def mouse(name, brown="b5845a", dark="8c6243", flank="cf9a63", white="f3e9da", ear="a77a58", tail=None, low=0.0, size=1.0, ears=1.0, nose=1.0, long=.42):
    """"nose" and "long" are the lengths of its snout and its tail. "tail" is the color of its upper side, for one with a white side below, and "low" how much
    farther up its sides the white reaches."""
    m = Mammal(name, hips=(.150, .125), chest=(.135, -.055), rump=.100, belly=.098, ribs=.080, head=(.190, -.165), skull=(.072, .066, .080),
               muzzle=(.050 * nose, .040, .034, .010), legs=(.040, .018, .018), tail=(7, long, .013, .005, -.10), voxel=.0066, neck=.95, waist=.015, feet=(1.1, 2.1), brow=.32, fine=True)
    pink = "e3aa9b"

    def coat(p, n, own, t):
        c = blend(brown, dark, .55 * smooth(.2, 1, n.y) + fur(p, .10, .30))
        c = blend(c, flank, .5 * (1 - smooth(.0, .3, abs(m.under(p, n, own) - .35))))
        c = blend(c, white, smooth(.52 - low, .68 - low, m.under(p, n, own)))
        c = blend(c, blend(white, tail, smooth(-.15, .15, n.y)) if tail else "9c7b6c", m.share(own, "tail_") * .9)
        q = p - m.head
        c = blend(c, white, m.share(own, "head") * smooth(-.012 + low * .06, -.030 + low * .06, q.y + .10 * (q.z + .10)))
        return blend(c, pink, max(m.share(own, "foot", "wrist"), m.share(own, "hock") * .5) * smooth(.040, .024, p.y))
    m.cover(coat)
    m.ears(.052, .058, .010, .044 * ears, .096 * ears, ear, "e0a797", lean=.42, back=.12)
    m.eyes(1.0, .30, .0195, "2a1a18", .95, z=-.02)
    m.nose((.0098, .008, .008), "d98c84")
    m.whiskers(.085, "8a7467", spread=.55, thick=.0013)
    if size != 1.0:
        m.model.scale(size)
    m.model.save()


def wood_mouse():
    mouse("wood_mouse")


def digger(name, velvet="4d4650", sheen="7b7080", pink="e2a196", muzzle=(.095, .044, .036, .012), tail=(2, .085, .017, .009, .55), bare=.145, spade=1.0, eyes=True):
    """A mole. "bare" is how far from the middle of its head the snout loses its fur."""
    m = Mammal(name, hips=(.150, .165), chest=(.150, -.080), rump=.135, belly=.150, ribs=.150, head=(.150, -.215), skull=(.098, .090, .105),
               muzzle=muzzle, legs=(.042, .026, .028), arms=(.070, .050, .026), tail=tail, voxel=.0085, neck=1.05, feet=(1.0, 1.4), stance=.86, brow=0, hands=False, flare=1.05)

    def coat(p, n, own, t):
        c = blend(velvet, sheen, .55 * smooth(.35, 1, n.y) * (.6 + .4 * sin(p.z * 26 + p.x * 9)) + fur(p, .16, .16))
        q = p - m.head
        c = blend(c, pink, smooth(-bare, -bare - .035, q.z))
        return blend(c, pink, max(smooth(.12, .35, m.share(own, "wrist")), smooth(.4, .9, m.share(own, "foot"))))
    m.cover(coat)
    # Broad spades with five claws, turned out.
    for side, s in (("l", -1), ("r", 1)):
        at = m.model.at("wrist_" + side)
        way = Vector((s * .82, -.06, -.57)).normalized()
        over = Vector((0, 1, 0))
        turn = way.cross(over).normalized()
        palm = Vector((at.x + s * .012, .040, at.z - .012))
        rings = []
        for i in range(9):
            t = i / 8
            w = .062 * spade * sin(pi * (.16 + .70 * t)) ** .6
            rings.append([(palm + way * (.112 * (t - .42)) + turn * (w * cos(a)) + over * ((.030 - .014 * t) * sin(a)), pink) for a in (tau * j / 14 for j in range(14))])
        m.model.surface(rings, "wrist_" + side)
        for k in range(5):
            u = (k - 2) / 2
            a = palm + way * (.060 - .012 * u * u) + turn * (u * .046 * spade)
            b = a + way * .050 + turn * (u * .014) - over * .012
            m.model.tube("wrist_" + side, [a, a.lerp(b, .5) + over * .003, b], [.0105, .008, .0015], "f4e3cc", 8)
    at = m.nose((.026, .020, .016) if eyes else (.021, .017, .014), "eeb0a4", .05)
    for s in (-1, 1):
        m.model.orb("head", at + Vector((s * .009, .001, -.0145)), (.0045, .0045, .003), "a5645f", n=8)
    if eyes:
        m.eyes(.92, .42, .0085, "1f171b", .95)
    m.whiskers(.06, "b9aeb4", spread=.35, thick=.0013)
    m.model.save()


def mole():
    digger("mole")


def hare(name, sand="a98a68", dark="715b48", nape="cda174", ear=.43, eartip="9c7d60", puff=False):
    """With "puff" its tail is all white and rounder."""
    m = Mammal(name, hips=(.42, .27), chest=(.36, -.17), rump=.275, belly=.250, ribs=.200, head=(.665, -.385), skull=(.172, .166, .195),
               muzzle=(.075, .094, .082, .020), legs=(.140, .060, .062), arms=(.075, .048, .044), tail=(1, .06, .098 if puff else .085, .080 if puff else .066, .35), low=.06, voxel=.0165, neck=.85, waist=.07, cheeks=.085, feet=(1.2, 2.6))
    cream = "efe3cf"

    def coat(p, n, own, t):
        c = blend(sand, dark, .35 * smooth(.1, 1, n.y) + fur(p, .13, .38))
        c = blend(c, nape, .50 * (1 - smooth(.0, .16, sqrt((p.z + .27) ** 2 + (p.y - .66) ** 2))) * smooth(-.3, .3, n.z))
        c = blend(c, cream, .92 * smooth(.62, .82, m.under(p, n, own)))
        c = blend(c, cream, m.share(own, "tail_") * (1 if puff else smooth(.25, -.15, n.y - .5 * n.z + .35)))
        q = p - m.head
        c = blend(c, cream, m.share(own, "head") * smooth(-.055, -.090, q.y + .15 * (q.z + .15)))
        ring = sqrt(((q.z + .055) / .060) ** 2 + ((q.y - .035) / .055) ** 2)
        return blend(c, cream, .6 * m.share(own, "head") * (1 - smooth(.8, 1.15, ring)) * smooth(.05, .1, abs(q.x)))
    m.cover(coat)
    m.ears(.075, .115, .055, .062, ear, eartip, "ddb09a", lean=.20, back=.26, point=.12, turn=.45)
    m.eyes(1.18, .20, .043, "4a2f22", .82, z=-.045)
    m.nose((.020, .014, .012), "c98e84", .28)
    m.whiskers(.15, "c9bdae", spread=.5, thick=.0024)
    m.model.save()


def rabbit():
    hare("rabbit")


def red_squirrel():
    m = Mammal("red_squirrel", hips=(.235, .150), chest=(.215, -.095), rump=.142, belly=.122, ribs=.108, head=(.375, -.215), skull=(.112, .106, .118),
               muzzle=(.050, .056, .048, .014), legs=(.065, .030, .028), arms=(.040, .025, .023), tail=(7, .84, .036, .070, .092, .100, .098, .086, .062, .014, .08), voxel=.0102, neck=.85, waist=.03, cheeks=.052, feet=(1.3, 2.2))
    red, deep, cream = "c0683a", "8c4527", "f6eada"

    def coat(p, n, own, t):
        c = blend(red, deep, .35 * smooth(.2, 1, n.y) + fur(p, .13, .40))
        c = blend(c, cream, smooth(.56, .80, m.under(p, n, own)) * (1 - m.share(own, "tail_")))
        tail = m.share(own, "tail_")
        c = blend(c, blend(red, "e39a5c", .5 + .5 * sin(p.z * 60 + 9 * abs(p.x) / .08)), tail * .75 * smooth(.02, .08, abs(p.x)))
        q = p - m.head
        c = blend(c, cream, m.share(own, "head") * smooth(-.030, -.050, q.y + .12 * (q.z + .1)))
        ring = sqrt(((q.z + .045) / .040) ** 2 + ((q.y - .022) / .036) ** 2)
        c = blend(c, "eccaa6", .55 * m.share(own, "head") * (1 - smooth(.8, 1.1, ring)) * smooth(.03, .06, abs(q.x)))
        return blend(c, deep, .7 * m.share(own, "foot", "wrist"))
    m.cover(coat)
    m.ears(.056, .078, .018, .043, .092, "a5552e", "d9a184", lean=.28, back=.05, point=.60)
    # Tufts on the ears.
    for s in (-1, 1):
        for k in (-1, 0, 1):
            a = m.head + Vector((s * (.056 + .018 + .004 * k), .078 + .064 - .010 * abs(k), .020 + .003 * k))
            m.model.tube("head", [a, a + Vector((s * (.012 + .005 * k), .040, .004)), a + Vector((s * (.016 + .012 * k), .078 - .012 * abs(k), .010))], [.010, .0065, .0008], "7d3d22", 7)
    # The brush: long locks that part to both sides of the tail.
    start = m.tail_at[0].z
    m.model.fuzz(lambda p, n: p.z > start + .10 and m.model.skin(p).get("hips", 0) < .3, .075, .010, lambda p, t: blend(red, "e2a06a", t), .021, (0, 0, .9))
    m.eyes(1.02, .24, .029, "2a1a18", .92, z=-.03)
    m.nose((.013, .010, .009), "5b3a34", .3)
    m.whiskers(.11, "6d5147", spread=.45, thick=.0016)
    m.claws(("wrist_", "foot_"), .026, "4b3631", long=.8)
    m.model.save()


def dormouse():
    m = Mammal("dormouse", hips=(.120, .085), chest=(.112, -.045), rump=.088, belly=.088, ribs=.074, head=(.165, -.125), skull=(.074, .066, .072),
               muzzle=(.030, .038, .032, .008), legs=(.036, .018, .018), tail=(5, .27, .020, .036, .042, .041, .034, .010, .05), voxel=.0062, neck=1.0, waist=.012, cheeks=.034, feet=(1.2, 1.7), brow=.10)
    gold, deep, cream, pink = "c99a5b", "aa7740", "fbeccc", "e8ae9c"

    def coat(p, n, own, t):
        c = blend(gold, deep, .40 * smooth(.2, 1, n.y) + fur(p, .09, .35))
        c = blend(c, cream, smooth(.60, .76, m.under(p, n, own)) * (1 - m.share(own, "tail_")))
        q = p - m.head
        c = blend(c, cream, m.share(own, "head") * smooth(-.016, -.030, q.y + .10 * (q.z + .08)))
        return blend(c, pink, .9 * m.share(own, "foot", "wrist") * smooth(.036, .022, p.y))
    m.cover(coat)
    start = m.tail_at[0].z
    m.model.fuzz(lambda p, n: p.z > start + .035, .026, .0042, lambda p, t: blend(gold, "e6b878", t), .0105, (0, 0, 1.0))
    m.ears(.052, .046, .008, .034, .052, "c5843f", "e9b295", lean=.5, back=.1)
    m.eyes(.98, .20, .0225, "1f1416", .97, z=-.015)
    m.nose((.0085, .007, .007), "d98f80", .3)
    m.whiskers(.10, "6b4e3f", spread=.4, thick=.0012)
    m.model.save()


def hedgehog():
    m = Mammal("hedgehog", hips=(.255, .20), chest=(.235, -.12), rump=.235, belly=.265, ribs=.215, head=(.200, -.335), skull=(.110, .100, .125),
               muzzle=(.090, .052, .044, .012), legs=(.055, .036, .036), tail=(1, .05, .028, .012, 0), voxel=.0125, neck=1.0, feet=(1.1, 1.5), stance=.62, brow=.22)
    face, fluff = "c7a481", "a98767"

    def coat(p, n, own, t):
        c = blend(fluff, "8a6b52", .5 * dabs(p.x * 3, p.z * 3 + p.y, 6, 5, .16, .5))
        q = p - m.head
        c = blend(c, face, m.share(own, "head"))
        c = blend(c, "6f5243", .75 * m.share(own, "head") * (1 - smooth(.5, 1.1, sqrt(((q.z + .13) / .10) ** 2 + ((q.y - .015) / .040) ** 2))))
        return blend(c, "7a5b4b", .8 * m.share(own, "foot", "wrist"))
    m.cover(coat)
    # Overlapping banded spines from the brow to the rump, thrown on the skin with even gaps.
    from random import Random
    dice = Random(7)
    skin = list(zip(m.model.rows["POSITION"], m.model.rows["NORMAL"]))
    dice.shuffle(skin)
    kept = []
    for place, out in skin:
        p, n = Vector(place), Vector(out)
        skirt = .122 + .10 * smooth(.0, -.24, p.z) + .10 * smooth(-.24, -.32, p.z)
        if p.y < skirt or p.z < -.335 or any((p - k).length < .0245 for k in kept):
            continue
        kept.append(p)
        lean = (n * .62 + Vector((0, .02, .80)) + Vector((dice.uniform(-.22, .22), dice.uniform(-.15, .22), 0))).normalized()
        size = dice.uniform(.105, .140) * (.62 + .38 * smooth(-.33, -.18, p.z))
        root, tip = p - n * .012, p + lean * size
        bone = "head" if p.z < -.25 else "chest" if p.z < -.06 else "waist" if p.z < .09 else "hips"
        side = lean.orthogonal().normalized()
        over = lean.cross(side)
        rings = []
        for t, r, c in ((0, .0070, "5a463c"), (.22, .0118, "6b5346"), (.42, .0120, "7d6350"), (.60, .0100, "e9d6b4"), (.80, .0066, "6b5243"), (1, .0008, "f1e2c6")):
            rings.append([(root.lerp(tip, t) + side * (r * cos(b)) + over * (r * sin(b)), c) for b in (tau * j / 5 for j in range(5))])
        m.model.surface(rings, bone, capped=False)
    m.ears(.078, .055, .030, .034, .055, "9c7a5f", "d3a28b", lean=.75, back=.1)
    m.eyes(.86, .24, .0195, "1f1719", .95, z=-.04)
    m.nose((.023, .019, .018), "3b2e33", .35)
    m.whiskers(.075, "a08a78", spread=.45, thick=.0016)
    m.smile("6b4c40", .7, .5)
    m.model.save()


def red_fox():
    m = Mammal("red_fox", hips=(1.02, .62), chest=(1.00, -.42), rump=.295, belly=.285, ribs=.315, head=(1.44, -.86), skull=(.265, .230, .255),
               muzzle=(.300, .112, .098, .060), legs=(.150, .070, .074), arms=(.115, .070, .068), tail=(7, 1.42, .085, .150, .205, .228, .215, .160, .030, -.34), voxel=.034, triangles=12000, neck=.80, waist=-.02, cheeks=.125, feet=(1.25, 1.35), brow=.25)
    orange, deep, cream, black = "c8703a", "a3562f", "f5ead8", "42343a"

    def coat(p, n, own, t):
        c = blend(orange, deep, .35 * smooth(.3, 1, n.y) + fur(p, .42, .35))
        c = blend(c, cream, smooth(.66, .82, m.under(p, n, own)) * (1 - m.share(own, "tail_")))
        # A white bib under the chin.
        c = blend(c, cream, smooth(.35, .75, -n.z - .8 * n.y + .25) * m.share(own, "neck", "chest") * smooth(.72, .82, p.y))
        q = p - m.head
        cheek = smooth(-.012, -.055, q.y + .30 * (q.z + .28) + .10 * abs(q.x) * (0 if q.z < -.25 else -2.2))
        c = blend(c, cream, m.share(own, "head") * cheek)
        legs = m.share(own, "elbow", "wrist", "knee", "hock", "foot")
        c = blend(c, black, legs * smooth(.56, .40, p.y))
        return blend(c, cream, m.share(own, "tail_") * smooth(1.95, 2.02, p.z + .05 * sin(p.x * 40 + p.y * 30)))
    m.cover(coat)
    m.ears(.150, .165, .035, .135, .310, "3f3237", "e8d5bf", lean=.32, back=.02, point=.92, turn=.25)
    m.eyes(.62, .17, .052, "b57a34", .74, depth=.86, z=-.05)
    # Lids that make the eyes almonds, a little higher at the outside.
    for s in (-1, 1):
        at, look = m.model.seat((s * sin(.62), .17, -cos(.62)), m.head + Vector((0, 0, -.05)), 0)
        across = Vector((0, 1, 0)).cross(look).normalized() * -s
        for over, thick, paint_ in ((.040, .019, "a95a30"), (-.044, .012, "c08a5e")):
            m.model.tube("head", [at + across * .060 + Vector((0, over * .1 - .002, 0)) - look * .012, at + across * .022 + Vector((0, over, 0)) + look * .012, at - across * .026 + Vector((0, over * .95 - .002, 0)) + look * .010, at - across * .064 + Vector((0, over * .1 - .008, 0)) - look * .004],
                         [thick * .4, thick, thick, thick * .4], paint_, 8)
    m.nose((.048, .037, .036), "38292e", .35)
    m.whiskers(.22, "5c4a48", spread=.5, thick=.0035)
    m.smile("5b3a33", .85, .5)
    m.model.save()


def badger():
    m = Mammal("badger", hips=(.72, .62), chest=(.68, -.38), rump=.420, belly=.440, ribs=.385, head=(.72, -.92), skull=(.248, .220, .272),
               muzzle=(.295, .140, .118, .054), legs=(.170, .110, .105), tail=(2, .36, .12, .10, .03, -.25), voxel=.034, triangles=12000, neck=.86, waist=.03, cheeks=.10, feet=(1.35, 1.3), stance=.66)
    gray, dark, white, black = "9b938f", "6b6362", "f3ecdf", "3d3538"

    def coat(p, n, own, t):
        c = blend(gray, dark, .30 + .30 * smooth(.2, 1, n.y))
        c = blend(c, "d2c9bd", .10 + .26 * flecks(p, .26))
        c = blend(c, black, smooth(.50, .72, m.under(p, n, own)))
        c = blend(c, black, smooth(.4, .7, m.share(own, "elbow", "wrist", "arm", "thigh", "knee", "hock", "foot")) * smooth(.62, .46, p.y))
        q = p - m.head
        h = smooth(.35, .75, m.share(own, "head") + .55 * m.share(own, "neck") * smooth(.32, .1, q.z))
        # A white face with a dark stripe through each eye, and a white line between them.
        middle = .122 + .038 * smooth(-.35, .15, q.z)
        stripe = 1 - smooth(.043, .055, abs(abs(q.x) - middle) + .55 * max(0, -.02 - q.y))
        f = blend(white, black, stripe * smooth(-.09, -.02, q.y))
        f = blend(f, black, smooth(-.125, -.16, q.y) * smooth(-.30, -.1, q.z))
        return blend(c, f, h)
    m.cover(coat)
    m.ears(.186, .140, .080, .050, .082, lambda t: blend(black, white, smooth(.62, .74, t)), "4a4044", lean=.55, back=.05)
    m.eyes(.66, .24, .031, "241a1d", .95, z=-.10)
    m.nose((.064, .048, .046), "2e2529", .35)
    m.whiskers(.15, "8f8580", spread=.5, thick=.003)
    m.smile("6b5550", .8, .5)
    m.claws(("wrist_",), .105, "d9ccb4", long=1.0)
    m.model.save()


def otter():
    m = Mammal("otter", hips=(.40, .56), chest=(.40, -.36), rump=.225, belly=.220, ribs=.225, head=(.62, -.78), skull=(.168, .135, .185),
               muzzle=(.105, .112, .082, .012), legs=(.095, .062, .066), tail=(6, 1.05, .135, .112, .080, .050, .018, -.22), voxel=.0225, triangles=11000, neck=.92, waist=.05, cheeks=.085, feet=(1.3, 1.5), brow=.2)
    brown, dark, cream = "82604a", "5f4539", "dcc7a8"

    def coat(p, n, own, t):
        c = blend(brown, dark, .4 * smooth(.1, 1, n.y) + fur(p, .16, .38))
        c = blend(c, "a98a70", smooth(.60, .85, m.under(p, n, own)))
        c = blend(c, cream, .9 * m.share(own, "neck", "chest") * smooth(.1, .6, -n.y - .4 * n.z) * smooth(-.35, -.5, p.z))
        q = p - m.head
        return blend(c, cream, m.share(own, "head") * smooth(-.020, -.060, q.y + .12 * (q.z + .15)))
    m.cover(coat)
    m.ears(.118, .085, .045, .038, .052, "6b4e40", "a98a78", lean=.8, back=.2)
    m.eyes(.78, .30, .025, "2a1c1a", .92, z=-.05)
    m.nose((.044, .029, .024), "3b2d30", .42)
    m.whiskers(.17, "d8cbb8", rows=4, spread=.45, thick=.0032)
    m.smile("5b4238", .8, .5)
    m.model.save()


def water_vole():
    m = Mammal("water_vole", hips=(.185, .150), chest=(.170, -.085), rump=.158, belly=.158, ribs=.135, head=(.215, -.205), skull=(.108, .098, .112),
               muzzle=(.036, .062, .050, .010), legs=(.050, .026, .026), tail=(4, .27, .020, .017, .006, -.22), voxel=.0095, neck=1.0, waist=.02, cheeks=.056, feet=(1.2, 1.5), brow=.2)
    brown, dark = "8a6248", "684734"

    def coat(p, n, own, t):
        c = blend(brown, dark, .35 * smooth(.2, 1, n.y) + fur(p, .11, .42))
        c = blend(c, "b8967a", .8 * smooth(.55, .85, m.under(p, n, own)) * (1 - m.share(own, "tail_")))
        return blend(c, "c79c8a", .8 * m.share(own, "foot", "wrist") * smooth(.05, .03, p.y))
    m.cover(coat)
    m.ears(.074, .062, .036, .028, .026, "79543f", "b98d78", lean=.7, back=.2)
    m.eyes(.92, .26, .0165, "1f1517", .95, z=-.03)
    m.nose((.015, .011, .010), "8a5f56", .3)
    m.whiskers(.105, "d8c8b4", rows=4, spread=.22, thick=.0022)
    m.model.save()


ALL = [wood_mouse, mole, rabbit, red_squirrel, dormouse, hedgehog, red_fox, badger, otter, water_vole]
