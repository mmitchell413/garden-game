"""Birds that perch, climb and soar: owls, hawks and woodpeckers. See critter.py.

A bird is modeled at rest on its perch with its wings closed. The open wings are a second pair,
which src/world/fauna_model.gd grows out of the shoulders as the bird takes off.
"""
from critter import Creature, Vector, atan2, blend, cos, dabs, pi, sin, sqrt, tau
from kit.core import smooth, tone


def along_curve(a, b, c, d, t):
    """From b to c, on a curve that comes from a and goes on to d."""
    return (b * 2 + (c - a) * t + (a * 2 - b * 5 + c * 4 - d) * t * t + (b * 3 - a - c * 3 + d) * t * t * t) * .5


class Bird:
    ## Rows and columns of the closed wing. More of them draw its markings with a sharper edge.
    crisp = (96, 60)
    ## How much narrower the open wing gets on its way out, up to 1.
    pointed = 0.0

    def __init__(self, name, *, height, tilt, length, girth, head, skull, tail, wing, hip=.0, legs=.12, grip=.035,
                 depth=1.0, voxel=.02, triangles=9000, long_neck=None, slim=.05, thighs=.40, flank=.0, flowing=False):
        """All in gnome heights. "tilt" is how upright it sits, in degrees. "head" is [y, z] of the
        middle of the skull, "skull" its radii. "tail" is [length, width, feathers], "wing" is
        [half span, breadth, fingers, finger length]. "long_neck" lists [y, z] of the bends of a
        long one, from its root, and "slim" is how thick it gets. "flowing" rounds the bends off."""
        t = tilt * pi / 180
        self.axis = Vector((0, sin(t), -cos(t)))
        self.back = Vector((0, cos(t), sin(t)))
        self.length, self.girth, self.depth = length, girth, depth
        self.head = Vector((0, head[0], head[1]))
        self.skull = skull
        self.tail, self.wing = tail, wing
        self.middle = Vector((0, legs + girth * .9 + length * .30 * sin(t), .02 + hip))
        self.rump = self.on(-.46, .12)
        self.shoulder = self.on(.30, .28)
        out = girth * .74
        joints = {"body": (None, self.middle), "neck": ("body", self.on(.36, .1)), "head": ("neck", self.head - Vector((0, skull[1] * .45, 0))),
                  "tail": ("body", self.rump)}
        self.bends, self.slim = None, slim
        if long_neck:
            self.bends = [Vector((0, *at)) for at in long_neck]
            joints["neck"] = ("body", self.bends[0])
            above = "neck"
            for i, at in enumerate(self.bends[1:]):
                joints["neck_%d" % (i + 1)] = (above, at)
                above = "neck_%d" % (i + 1)
            joints["head"] = (above, self.head + Vector((0, -skull[1] * .2, skull[2] * .5)))
        for side, s in (("l", -1), ("r", 1)):
            at = self.shoulder + Vector((s * out, 0, 0))
            joints["fold_" + side] = ("body", at)
            joints["wing_" + side] = ("body", at - Vector((s * out * .35, 0, 0)))
            joints["hand_" + side] = ("wing_" + side, at + Vector((s * wing[0] * .46, 0, 0)))
            leg = Vector((s * girth * .46, legs + girth * .25, self.middle.z - girth * .1))
            joints["leg_" + side] = ("body", leg)
            joints["foot_" + side] = ("leg_" + side, Vector((leg.x, grip, leg.z - .01)))
        self.model = Creature(name, joints)
        self.voxel, self.triangles, self.legs, self.grip, self.thighs = voxel, triangles, legs, grip, thighs
        self.flank, self.flowing = flank, flowing
        self._flesh()

    def on(self, along, over, x=0.0):
        """A place on the body: along the spine in lengths, and toward the back in girths."""
        return self.middle + self.axis * (along * self.length) + self.back * (over * self.girth) + Vector((x, 0, 0))

    def where(self, p):
        """How far along the body a point is, and the way round it: 0 on the back, half on the breast."""
        q = p - self.middle
        return q.dot(self.axis) / self.length, abs(atan2(q.x, q.dot(self.back))) / pi

    def _flesh(self):
        m, g = self.model, self.girth
        shape = ((-.50, .46, .10), (-.36, .70, .02), (-.20, .90, -.04), (-.04, 1.0, -.08), (.10, 1.02, -.08), (.23, .94, -.03), (.34, .78, .02))
        for low, high in zip(shape, shape[1:]):
            # Close enough together that no ring shows.
            for t in (0, .33, .67):
                along, r, over = (a + (b - a) * t for a, b in zip(low, high))
                m.ball("body", self.on(along, over), g * r, (1, self.depth, self.depth))
        if self.bends:
            path = self.bends + [self.head]
            if self.flowing:
                m.limb("body", self.on(.22, -.02), path[0], g * .94, g * .74, steps=10)
            for i in range(len(path) - 1):
                thick = [g * .74 if k == 0 else self.slim * (1.5 if k == 1 else 1) for k in (i, i + 1)]
                bone = "neck_%d" % i if i else "neck"
                if not self.flowing:
                    m.limb(bone, path[i], path[i + 1], *thick, steps=10)
                    continue
                ends = [path[max(0, min(len(path) - 1, k))] for k in (i - 1, i, i + 1, i + 2)]
                for k in range(15):
                    t = k / 15
                    m.ball(bone, along_curve(*ends, t), thick[0] + (thick[1] - thick[0]) * smooth(0, 1, t ** (.62 if i == 0 else 1)))
        for i in range(0 if self.bends else 5):
            t = i / 4
            m.ball("neck", self.on(.36, .02).lerp(self.head, t * .8), g * .76 * (1 - t) + min(self.skull[0], self.skull[1]) * .90 * t)
        m.ball("head", self.head, 1.0, self.skull)
        if self.flank:
            # Loose belly feathers that hang over the thighs.
            m.ball("body", self.middle - Vector((0, g * self.flank, g * .10)), g * .84, (1.02, 1, 1.15))
        for s, side in ((-1, "l"), (1, "r")):
            hip = m.at("leg_" + side)
            m.limb("leg_" + side, hip + Vector((0, g * .12, 0)), (hip.x, self.legs * .62 + self.grip, hip.z), g * self.thighs * (1 if self.bends else .90), self.slim * .62 if self.bends else g * self.thighs * .58, steps=22 if self.bends else 9)

    def cover(self, color, shape=None, grip=24.0):
        # The big birds have small enough triangles for their markings without a second round.
        self.model.flesh(self.voxel, self.triangles, color, shape, grip, finer=1)

    def feet(self, skin="d9b25a", claw="4b4145", toes=(-.5, 0, .5, pi), reach=.13, thick=.017, nail=1.0):
        """"nail" makes the claws of a swimmer shorter."""
        m = self.model
        for side in "lr":
            foot = m.at("foot_" + side)
            m.tube("leg_" + side, [foot + Vector((0, self.legs * .75, .01)), foot + Vector((0, .02, 0))], [thick * 1.3, thick * 1.15], skin)
            for turn in toes:
                way = Vector((sin(turn), 0, -cos(turn)))
                size = reach * (.72 if abs(turn) > 2 else 1)
                m.tube("foot_" + side, [foot + Vector((0, .012, 0)), foot + way * size * .5 + Vector((0, .014, 0)), foot + way * size + Vector((0, -.012, 0))],
                       [thick * 1.15, thick * 1.1, thick * .9], skin, 8)
                m.tube("foot_" + side, [foot + way * size * .93 + Vector((0, -.004, 0)), foot + way * size * (.93 + .25 * nail) + Vector((0, -.008, 0)), foot + way * size * (.93 + .35 * nail) + Vector((0, -.012 - .020 * nail, 0))],
                       [thick * .8, thick * .55, thick * .12], claw, 7)

    def plume(self, bone, root, tip, width, color, over, thin=.09, curve=0.0, rows=11, sided=False):
        """One flat feather with a rounded end. "color" gets how far along and across a point is,
        and with "sided" whether it is on top."""
        root, tip = Vector(root), Vector(tip)
        way = tip - root
        side = way.cross(over).normalized()
        lift = side.cross(way).normalized()
        rings = []
        for i in range(rows):
            t = 1 - (1 - i / (rows - 1)) ** 1.7
            half = width * .5 * (smooth(-.25, .30, t) * sqrt(max(0, 1 - max(0, (t - .62) / .38) ** 2.4))) + .0015
            middle = root + way * t + lift * (curve * sin(pi * t))
            rings.append([(middle + side * (half * cos(a)) + lift * (half * thin * 2.2 * sin(a) + .0016 * sin(a)), color(t, cos(a), sin(a) > 0) if sided else color(t, cos(a))) for a in (tau * j / 10 for j in range(10))])
        self.model.surface(rings, bone)

    def fan(self, color, droop=.0, inside=.0):
        """The tail. "color" gets the feather, counted from the middle, and the place on it."""
        length, width, count = self.tail
        way = -self.axis + Vector((0, -droop, 0))
        way.normalize()
        over = self.back
        for i in range(count):
            k = i - (count - 1) / 2
            share = k / max(1, (count - 1) / 2)
            root = self.rump + Vector((share * self.girth * .22, 0, 0)) + over * (-.012 * abs(k))
            tip = self.rump + way * (length * (1 - .10 * share * share + inside * abs(share))) + Vector((share * width * .5, 0, 0)) + over * (-.012 * abs(k))
            self.plume("tail", root, tip, width / count * 2.3, lambda t, u, k=abs(k): color(k, t, u), over)

    def folded(self, color, reach=1.0, broad=1.0, tuck=(-.56, .34)):
        """The closed wing: a long leaf that hugs the side, from the shoulder to the crossed tips.
        "tuck" says where on the body the tips end.
        "color" gets how far down it is and how far below its edge on the back, both from 0 to 1."""
        for side, s in (("l", -1), ("r", 1)):
            top = self.on(.40, .02)
            end = self.on(*tuck) - self.axis * (self.tail[0] * .30 * reach)
            rings = []
            steps, around = self.crisp
            for i in range(steps + 1):
                t = i / steps
                wide = self.girth * broad * .74 * (sqrt(smooth(-.012, .26, t)) * (1 - .97 * smooth(.42, 1.04, t) ** 1.1))
                line = top.lerp(end, t)
                # The leaf bends round the body and closes over the rump.
                bulk = self.girth * (1.06 * smooth(-.16, .26, t) * (1 - .84 * smooth(.45, 1.0, t)) + .03)
                ring = []
                for j in range(around):
                    a = tau * j / around
                    c = cos(a)
                    turn = c * wide / max(bulk, .02) * .82
                    turn = max(-1.15, min(1.15, turn))
                    skin = bulk + self.girth * (.10 if sin(a) > 0 else -.16) * abs(sin(a)) ** .6 * (1 - .6 * t)
                    # Both edges lie down on the body.
                    skin -= self.girth * (.30 * max(0, c) ** 3 + .14 * max(0, -c) ** 3) * (1 - .5 * t)
                    x = s * cos(turn) * skin
                    over = sin(turn) * skin * .92
                    # Lie on the feathers wherever the body is under the wing.
                    way = (Vector((x, 0, 0)) + self.back * over).normalized()
                    hit = self.model.tree.ray_cast(line + way * self.girth * 3, -way)[0]
                    if hit:
                        # Three rows of feathers overlap like tiles, and the front edge sinks in.
                        row, share = self._row(t, c)
                        tile = .030 * share if row < 4 else 0
                        rest = (hit - line).length + self.girth * ((.13 * sqrt(max(0, 1 - c * c)) ** .8 * smooth(-.02, .22, t) + .012 + tile - .05 * (1 - smooth(.0, .10, t))) if sin(a) >= 0 else -.10)
                        hold = 1 - smooth(.55, .95, t)
                        x += (way.x * rest - x) * hold
                        over += (way.dot(self.back) * rest - over) * hold
                    scallop = 1 - .02 * sin(t * 60)
                    ring.append((line + Vector((x * scallop, 0, 0)) + self.back * over, self._tiled(color(t, .5 - .5 * c), t, c) if sin(a) > -.2 else tone("6d5f57")))
                rings.append(ring)
            self.model.surface(rings, "fold_" + side)

    @staticmethod
    def _row(t, across):
        """Which row of rounded feathers a point on the closed wing is in, and how far down it."""
        last = 0.0
        for row in range(4):
            x = (across * 2 + .5 * (row % 2)) % 1 * 2 - 1
            tip = .115 + .135 * row + .036 * (1 - x * x)
            if t < tip:
                return row, (t - last) / (tip - last)
            last = tip
        return 4, (t - last) / .15

    def _tiled(self, c, t, across):
        """A soft shadow under the edge of each row of feathers."""
        row, share = self._row(t, across)
        return blend(c, tone(c, .76), .7 * smooth(.30, .0, share)) if row > 0 else c

    def open(self, top, under, sweep=.10):
        """The spread wing. Both paints get how far out and how far back a point is."""
        span, breadth, fingers, finger = self.wing
        m = self.model
        for side, s in (("l", -1), ("r", 1)):
            root = m.at("wing_" + side)
            wrist = m.at("hand_" + side)

            def bone(p, side=side, s=s, wrist=wrist):
                share = smooth(-.05, .05, (p[0] - wrist.x) * s)
                return {"wing_" + side: 1.001 - share, "hand_" + side: share + .001}
            # The arm is one smooth plank as deep at the wrist as at the shoulder. Flight feathers
            # overlap along all of its back edge and fan out round the tip without a break.
            palm = span - finger * .95

            def paint(p, c, upper):
                return (top if upper else under)(min(1, abs(p.x - root.x) / span), c)

            def front(t):
                return -breadth * (.30 + .10 * sin(pi * min(1, t * 1.1)) - .12 * smooth(.70, 1, t)) + sweep * breadth * t
            rings = []
            steps, around = 34, 26
            for i in range(steps + 1):
                t = i / steps
                close = sqrt(max(.0004, 1 - smooth(.86, 1.0, t) ** 2))
                ahead, behind = front(t), breadth * (.20 - .06 * t) + sweep * breadth * t
                centre = ahead + (behind - ahead) * .38
                ahead, behind = centre + (ahead - centre) * close, centre + (behind - centre) * close
                ring = []
                for j in range(around):
                    a = tau * j / around
                    c = .5 - .5 * cos(a)
                    thick = breadth * .055 * (1 - .5 * t) * (sin(pi * min(1, c ** .6)) * .9 + .06)
                    upper = sin(a) > 0
                    p = root + Vector((s * palm * t, breadth * .055 * sin(pi * c) + breadth * .012 + (thick if upper else -thick * .5) * abs(sin(a)) ** .5, ahead + (behind - ahead) * c))
                    ring.append((p, paint(p, .50 * c, upper)))
                rings.append(ring)
            m.surface(rings, bone)
            inner = 10
            for i in range(inner + fingers + 3):
                outer = max(0, (i - inner + 1) / (fingers + 3))
                t = .02 + (i / inner) * .84 if i < inner else .86 + .11 * outer
                turn = 1.46 - .10 * i / inner if outer == 0 else 1.36 - 1.14 * outer ** 1.15
                length = breadth * .74 if outer == 0 else breadth * .74 + (finger * 1.26 - breadth * .74) * smooth(-.1, .80, outer) - finger * .16 * smooth(.80, 1, outer)
                start = root + Vector((s * palm * t, breadth * .035 - .0022 * i * breadth, sweep * breadth * t - breadth * (.06 + .18 * outer)))
                tip = start + Vector((s * cos(turn), -.02, sin(turn))) * length
                length *= 1 - self.pointed * t * (1 - .45 * outer)
                wide = breadth * .25 if outer == 0 else breadth * .27 + (finger * .23 - breadth * .27) * outer
                shade = .55 + .4 * outer

                def feather(t, v, upper, start=start, tip=tip, shade=shade, outer=outer):
                    p = start.lerp(tip, t)
                    c = paint(p, .45 + .50 * t if outer < .35 else shade, upper)
                    # Every feather is darker along one edge, so that it can be told from the next.
                    return blend(c, tone(c, .74), .75 * smooth(.35, .98, v * s) + .25 * smooth(.10, .0, abs(v)) * smooth(.1, .4, t))
                self.plume(bone, start, tip, wide, feather, Vector((0, 1, 0)), .045, breadth * .018, 13, True)

    def bill(self, length, deep, color, hook=0.0, tip=None, y=0.0, wide=.8, cere=None, back=.5, cere_long=.22):
        root = self.head + Vector((0, y, -self.skull[2] * back))
        reach = self.skull[2] * (1 - back)
        path, radii = [], []
        for i in range(9):
            t = i / 8
            path.append(root + Vector((0, .15 * deep * t - hook * t ** 3, -(reach + length) * (t if hook == 0 else sin(t * pi * .5 * (1 - .12 * min(1, hook * 9)))))))
            radii.append(deep * (1 - .93 * t ** (1.15 if hook == 0 else 1.7)))
        share = reach / (reach + length)

        def shade(t):
            c = blend(color, tip or color, smooth(.6, .9, t))
            return blend(cere, c, smooth(share + cere_long - .17, share + cere_long, t)) if cere else c
        self.model.tube("head", path, radii, shade, 14, wide, side=(1, 0, 0))

    def eyes(self, yaw, y, radius, iris, pupil=.62, pitch=0.0, depth=.72, z=0.0):
        """Returns where they sit, for the marks round them."""
        for s in (-1, 1):
            way = Vector((s * sin(yaw), pitch, -cos(yaw)))
            at, look = self.model.seat(way, self.head + Vector((0, y, z)), radius * depth)
            self.model.eye("head", at, look, radius, iris, pupil)


def owl_face(bird, spread, y, radius, dish):
    """Hollows out the two dishes of an owl's face."""
    def shape(p):
        q = p - bird.head
        if q.z > 0 or q.length > bird.skull[0] * 1.35:
            return p
        d = min(sqrt((q.x - s * spread) ** 2 + (q.y - y) ** 2) for s in (-1, 1)) / radius
        front = smooth(-.15, -.6, q.z / bird.skull[2])
        rim = .5 * (1 - smooth(0, .22, abs(d - 1.03)))
        return p + Vector((0, 0, front * dish * ((1 - smooth(.2, .95, d)) - rim)))
    return shape


def disc(bird, p, spread, y, radius):
    """How far a point is from the middle of the nearer dish, and the way round it."""
    q = p - bird.head
    s = 1 if q.x > 0 else -1
    return sqrt((q.x - s * spread) ** 2 + (q.y - y) ** 2) / radius, atan2(q.y - y, (q.x - s * spread) * s), q


# --- Owls -----------------------------------------------------------------------------------------

def tawny_owl():
    b = Bird("tawny_owl", height=1.27, tilt=74, length=.86, girth=.285, head=(1.02, -.10), skull=(.285, .25, .245),
             tail=(.40, .27, 5), wing=(1.5, .66, 6, .52), legs=.09, voxel=.022, triangles=10500)
    rust, dark, pale, cream = "a4744c", "5f4334", "d9b98d", "efe0c4"
    face = (.112, .0, .150)

    def coat(p, n, own):
        u, a = b.where(p)
        across = atan2(p.x, (p - b.middle).dot(b.back)) / tau
        front = smooth(.45, .72, a)
        base = blend(rust, pale, front)
        streaks = dabs(across, u, 15, 7, .17, .52)
        bars = dabs(across, u + .03, 30, 21, .42, .22)
        c = blend(base, dark, max(.78 * streaks, .30 * bars * front, .28 * bars * (1 - front)))
        h = own.get("head", 0) + .5 * own.get("neck", 0)
        if h > .3:
            d, turn, q = disc(b, p, *face)
            crown = blend(rust, dark, .70 * dabs(q.x * 2.4, q.z * 1.6 + q.y, 6, 5, .16, .45))
            # Two pale lines run up over the crown.
            crown = blend(crown, cream, .75 * (1 - smooth(.012, .032, abs(abs(q.x) - .055))) * smooth(.05, .12, q.y))
            c = blend(c, crown, smooth(.3, .6, h) * smooth(-.16, -.02, q.y))
            if q.z < -.03:
                plate = blend("dcc3a0", "b98f66", .5 + .5 * sin(d * 21))
                plate = blend(plate, cream, smooth(.75, .30, abs(q.x) / .10) * smooth(.95, .5, d))
                c = blend(c, plate, 1 - smooth(.90, 1.0, d))
                c = blend(c, dark, .85 * (1 - smooth(.05, .13, abs(d - 1.02))) * smooth(-.03, -.09, q.z))
        return c

    b.cover(coat, owl_face(b, *face, .035))

    def wing(t, c):
        col = blend(rust, dark, .75 * dabs(c, t, 5, 9, .16, .42))
        col = blend(col, dark, .62 * smooth(.45, .6, t) * (.5 + .5 * sin(t * 46)))
        # A row of white dabs along the shoulder.
        return blend(col, cream, .9 * dabs(c * 1.0 + .5, t, 3, 8, .2, .28) * smooth(.62, .82, c) * smooth(.62, .4, t))
    b.folded(wing)
    b.fan(lambda k, t, u: blend(rust, dark, .55 * smooth(.2, .8, sin(t * 26))))
    b.open(lambda t, c: blend(blend(rust, dark, .25), dark, .75 * dabs(t, c, 11, 7, .34, .30)),
           lambda t, c: blend(cream, "b08a64", .6 * smooth(.2, .8, sin(c * 15)) * smooth(.25, .5, c)))
    b.eyes(.44, .012, .062, "3a2620", .80)
    b.bill(.050, .040, "d8c08a", hook=.055, tip="c5ab74", y=-.030)
    b.feet("cdb591", toes=(-.4, .3, pi - .3, pi + .4))
    b.model.save()


def barn_owl():
    b = Bird("barn_owl", height=1.2, tilt=76, length=.80, girth=.235, head=(1.0, -.09), skull=(.235, .225, .20),
             tail=(.32, .21, 5), wing=(1.5, .58, 6, .50), legs=.20, voxel=.02, triangles=10500)
    gold, gray, white = "cf9f5e", "9d9795", "f4ecdd"
    face = (.082, -.004, .150)

    def heart(q):
        # Two dishes that meet in a dip on top and a point below.
        d = min(sqrt((q.x - s * .072) ** 2 + ((q.y - .015) * (1 if q.y > .015 else .84)) ** 2) for s in (-1, 1)) / .138
        return d

    def coat(p, n, own):
        u, a = b.where(p)
        across = atan2(p.x, (p - b.middle).dot(b.back)) / tau
        front = smooth(.40, .56, a)
        back = blend(gold, gray, .50 * dabs(across, u, 9, 8, .45, .42) + .1)
        back = blend(back, "fff6e4", .8 * dabs(across, u, 18, 13, .14, .2))
        belly = blend(white, "8b6b4c", .55 * dabs(across, u, 20, 12, .11, .14))
        belly = blend(belly, gold, .16 * smooth(.1, .4, u))
        c = blend(back, belly, max(front, own.get("leg_l", 0) + own.get("leg_r", 0)))
        h = own.get("head", 0) + .4 * own.get("neck", 0)
        if h > .3:
            q = p - b.head
            crown = blend(gold, gray, .4 * dabs(q.x * 2, q.z * 2, 7, 6, .4, .4))
            c = blend(c, crown, smooth(.3, .6, h) * smooth(-.15, .02, q.y + .3 * q.z))
            if q.z < -.02:
                d = heart(q)
                plate = blend(white, "dcb98c", .45 * (1 - smooth(.10, .55, sqrt((abs(q.x) - .055) ** 2 + q.y ** 2) / .1)))
                c = blend(c, plate, 1 - smooth(.94, 1.02, d))
                c = blend(c, "9a6a3e", .85 * (1 - smooth(.04, .11, abs(d - 1.05))))
        return c

    def shape(p):
        q = p - b.head
        if q.z > 0 or q.length > .32:
            return p
        d = heart(q)
        front = smooth(-.1, -.6, q.z / b.skull[2])
        ridge = 1 - smooth(.0, .055, abs(q.x))
        return p + Vector((0, 0, front * (.036 * (1 - smooth(.3, .95, d)) * (1 - ridge) - .020 * (1 - smooth(0, .16, abs(d - 1.05))))))
    b.cover(coat, shape)

    def wing(t, c):
        col = blend(gold, gray, .45 * dabs(c, t, 4, 8, .45, .4) + .08)
        col = blend(col, "fff6e4", .85 * dabs(c, t, 4, 8, .13, .16) * smooth(.75, .5, t))
        return blend(col, "7d6350", .5 * smooth(.55, .68, t) * smooth(.3, .9, sin(t * 44)))
    b.folded(wing)
    b.fan(lambda k, t, u: blend("e6c896", "9d7f60", .6 * smooth(.5, .95, sin(t * 20))))
    b.open(lambda t, c: blend(blend(blend(gold, gray, .4 * dabs(t, c, 9, 6, .45, .4)), "fff6e4", .8 * dabs(t, c, 9, 6, .12, .16) * smooth(.55, .45, c)), "8a6a4c", .6 * dabs(t, c, 12, 8, .34, .26) * smooth(.40, .5, c)),
           lambda t, c: blend(white, "d9c3a0", .25 * smooth(.6, 1, c)))
    b.eyes(.40, -.002, .042, "2a1f20", .85)
    b.bill(.035, .030, "e8d5b4", hook=.055, y=-.028)
    b.feet("dcc6a6", toes=(-.4, .3, pi - .3, pi + .4), thick=.014)
    b.model.save()


def little_owl():
    b = Bird("little_owl", height=.75, tilt=68, length=.50, girth=.185, head=(.605, -.075), skull=(.185, .150, .160),
             tail=(.20, .16, 5), wing=(.92, .40, 6, .32), legs=.12, voxel=.0145, triangles=9500)
    brown, dark, white = "8a6b52", "5a4438", "ece2cd"
    face = (.076, .0, .092)

    def coat(p, n, own):
        u, a = b.where(p)
        across = atan2(p.x, (p - b.middle).dot(b.back)) / tau
        front = smooth(.42, .56, a)
        back = blend(brown, white, .85 * dabs(across, u, 11, 8, .22, .26))
        belly = blend(white, brown, .85 * dabs(across, u, 13, 8, .22, .50) * smooth(.36, .22, u))
        c = blend(back, belly, max(front, own.get("leg_l", 0) + own.get("leg_r", 0)))
        # A brown collar over a plain bib.
        c = blend(c, brown, .75 * front * (1 - smooth(.03, .06, abs(u - .25))))
        h = own.get("head", 0) + .4 * own.get("neck", 0)
        if h > .3:
            d, turn, q = disc(b, p, *face)
            crown = blend(brown, white, .85 * dabs(q.x * 3.2, q.z * 2.6 + q.y, 5, 5, .15, .24))
            c = blend(c, crown, smooth(.3, .6, h) * smooth(-.09, .0, q.y))
            if q.z < -.03:
                plate = blend("c4a988", brown, .4 * smooth(.2, .9, sin(turn * 13)))
                c = blend(c, plate, 1 - smooth(.88, 1.0, d))
                # White brows slant down to the bill and give it a stern look.
                brow = abs(q.y - .058 - .26 * (abs(q.x) - .07))
                c = blend(c, white, (1 - smooth(.012, .024, brow)) * smooth(.155, .125, abs(q.x)))
                c = blend(c, white, (1 - smooth(.014, .028, abs(abs(q.x) - .030))) * smooth(.05, .02, q.y) * smooth(-.10, -.06, q.y))
        return c

    b.cover(coat, owl_face(b, *face, .018))

    def wing(t, c):
        col = blend(brown, white, .85 * dabs(c, t, 3.4, 7, .20, .24))
        return blend(col, dark, .45 * smooth(.6, .75, t) * smooth(.2, .9, sin(t * 48)))
    b.folded(wing)
    b.fan(lambda k, t, u: blend(brown, white, .7 * smooth(.55, .95, sin(t * 19))))
    b.open(lambda t, c: blend(brown, white, .75 * dabs(t, c, 9, 6, .24, .2)), lambda t, c: blend(white, brown, .5 * smooth(.3, .9, sin(c * 18)) * smooth(.3, .5, c)))
    b.eyes(.44, .002, .045, "f1cb45", .50)
    b.bill(.028, .026, "d9cf9a", hook=.034, y=-.022)
    b.feet("d8cbb0", toes=(-.4, .3, pi - .3, pi + .4), reach=.095, thick=.012)
    b.model.save()


# --- Hawks ----------------------------------------------------------------------------------------

def buzzard():
    b = Bird("buzzard", height=1.6, tilt=58, length=1.02, girth=.285, head=(1.33, -.40), skull=(.195, .185, .220),
             tail=(.55, .32, 7), wing=(2.05, .78, 6, .74), legs=.26, voxel=.023, triangles=10500)
    brown, dark, cream = "7d573e", "4e382d", "ead9bb"

    def coat(p, n, own):
        u, a = b.where(p)
        across = atan2(p.x, (p - b.middle).dot(b.back)) / tau
        front = smooth(.50, .72, a)
        back = blend(brown, dark, .55 * dabs(across, u, 12, 10, .40, .24))
        belly = blend(cream, brown, .85 * dabs(across, u, 19, 12, .40, .24))
        # Dark over the upper breast with a pale band like a necklace under it.
        belly = blend(belly, brown, .85 * smooth(.20, .30, u + .02 * sin(across * 90)))
        belly = blend(belly, cream, .7 * (1 - smooth(.04, .10, abs(u - .13))))
        c = blend(back, belly, front)
        c = blend(c, blend(brown, cream, .35 * smooth(.4, .9, sin(p.y * 80))), .8 * (own.get("leg_l", 0) + own.get("leg_r", 0)))
        h = own.get("head", 0) + .5 * own.get("neck", 0)
        if h > .3:
            q = p - b.head
            face = blend(brown, dark, .6 * dabs(q.x * 3, q.z * 2 - q.y, 6, 6, .16, .5))
            face = blend(face, cream, .55 * smooth(-.02, -.10, q.y) * smooth(.12, -.02, q.z) * (.7 + .3 * sin(q.x * 160)))
            c = blend(c, face, smooth(.3, .6, h))
        return c

    b.cover(coat)

    def wing(t, c):
        col = blend(brown, cream, .42 * (1 - dabs(c, t, 4.2, 9, .42, .40)) * smooth(.62, .5, t))
        return blend(col, dark, .7 * smooth(.55, .72, t) + .3 * smooth(.3, .0, c))
    b.folded(wing, 1.45)
    b.fan(lambda k, t, u: blend(blend("b4906c", dark, .5 * smooth(.3, .9, sin(t * 42))), dark, .85 * smooth(.84, .90, t) * smooth(.99, .95, t)))
    b.open(lambda t, c: blend(blend(brown, dark, .6 * dabs(t, c, 11, 7, .36, .30)), dark, .75 * smooth(.76, .97, t)),
           lambda t, c: blend(blend(blend(brown, cream, smooth(.32, .48, c)), dark, .55 * smooth(.45, .8, c) * smooth(.3, .9, sin(c * 38))), dark, max(.8 * smooth(.90, .97, c), .85 * smooth(.80, .97, t), .8 * (1 - smooth(.03, .08, sqrt((t - .50) ** 2 + (.35 * (c - .22)) ** 2))))))
    b.eyes(.88, .028, .046, "9a6238", .58, depth=.60, z=-.03)
    b.bill(.062, .062, "6a6468", hook=.095, tip="3a3438", y=-.018, cere="d9b45a", wide=.70)
    # A brow that shades the eye.
    for s in (-1, 1):
        at, _ = b.model.seat((s * .80, .38, -.66), b.head + Vector((0, .02, -.03)), .008)
        b.model.tube("head", [at + Vector((s * .004, -.010, -.050)), at + Vector((s * .008, .0, 0)), at + Vector((s * .004, .006, .055))], [.008, .022, .007], "6b4833", 9)
    b.feet("d9b45a", reach=.16, thick=.021)
    b.model.save()


# --- Woodpeckers ----------------------------------------------------------------------------------

def woodpecker(name, scale, coat, wing, tail, top, under, bill, iris, claws="77716f", pupil=.62):
    """Clings to a trunk in front of it, propped on its stiff tail."""
    k = scale
    b = Bird(name, height=.9 * k, tilt=82, length=.60 * k, girth=.140 * k, head=(.735 * k, -.075 * k), skull=(.105 * k, .102 * k, .125 * k),
             tail=(.30 * k, .13 * k, 5), wing=(.72 * k, .36 * k, 5, .26 * k), legs=.11 * k, grip=.02 * k, hip=.09 * k, voxel=.0115 * k, triangles=10000, thighs=.30)
    b.cover(lambda p, n, own: coat(b, p, n, own))
    b.folded(wing, .8, 1.04)
    b.fan(tail, inside=-.16)
    b.open(top, under)
    b.eyes(.98, .018 * k, .023 * k, iris, pupil, depth=.55, z=-.02 * k)
    b.bill(bill * k, .034 * k, "605b60", tip="8d8788", y=-.004 * k, wide=.86)
    b.feet(claws, toes=(-.35, .35, pi - .5, pi + .5), reach=.085 * k, thick=.0105 * k)
    # The feet reach forward to the bark.
    b.model.save()


def great_spotted_woodpecker():
    black, white, red, buff = "36323c", "f5eddb", "c8473a", "ead9bd"
    k = .86

    def coat(b, p, n, own):
        u, a = b.where(p)
        front = smooth(.42, .54, a)
        c = blend(blend(black, "5a5666", .5 * dabs(atan2(p.x, (p - b.middle).dot(b.back)) / tau, u, 13, 10, .40, .20)), buff, front)
        # Red between its legs and under the tail.
        c = blend(c, buff, smooth(.15, .45, own.get("leg_l", 0) + own.get("leg_r", 0)))
        c = blend(c, red, smooth(.60, .72, a) * smooth(-.16, -.25, u))
        h = own.get("head", 0) + .6 * own.get("neck", 0)
        if h > .25:
            q = (p - b.head) / k
            cheek = blend(white, black, smooth(.030, .046, q.y - .10 * max(0, -q.z - .05)))
            # The black moustache runs from the bill down to the breast and back to the nape.
            line = abs(q.y + .046 + .28 * (q.z + .02))
            cheek = blend(cheek, black, 1 - smooth(.012, .022, line))
            cheek = blend(cheek, black, smooth(.050, .072, q.z) * smooth(-.075, -.045, q.y))
            throat = smooth(-.050, -.066, q.y + .28 * (q.z + .02))
            cheek = blend(cheek, buff, throat * front)
            cheek = blend(cheek, "e9dcc4", (1 - smooth(.02, .035, abs(q.y - .01))) * smooth(-.095, -.115, q.z))
            # He wears a red patch on the nape.
            cheek = blend(cheek, red, smooth(.055, .072, q.z) * smooth(.004, .02, q.y) * smooth(.084, .066, q.y))
            c = blend(c, cheek, smooth(.25, .55, h))
        return c

    def wing(t, c):
        patch = 1 - smooth(.76, 1.10, sqrt(((c - .70) / .22) ** 2 + ((t - .27) / .19) ** 2))
        rows = dabs(c, t, 3.6, 11, .30, .20) * smooth(.46, .54, t)
        return blend(black, white, max(patch, .95 * rows))
    woodpecker("great_spotted_woodpecker", k, coat, wing, lambda j, t, u: blend(black, white, (.9 if j >= 2 else 0) * smooth(.35, .9, sin(t * 19))),
               lambda t, c: blend(black, white, max(dabs(t, c, 11, 6, .22, .2) * smooth(.36, .46, c), smooth(.12, .18, t) * smooth(.38, .32, t) * smooth(.2, .3, c) * smooth(.62, .5, c))),
               lambda t, c: blend("8f8a8c", white, .5 + .5 * dabs(t, c, 11, 5, .3, .25)), .105, "7a3328")


def green_woodpecker():
    green, pale, red, dark, yellow = "71824a", "d3d0a8", "c8473a", "3a343a", "cdbf5c"
    k = 1.17

    def coat(b, p, n, own):
        u, a = b.where(p)
        front = smooth(.42, .60, a)
        across = atan2(p.x, (p - b.middle).dot(b.back)) / tau
        c = blend(blend(green, "5b6a3e", .45 * dabs(across, u, 13, 10, .40, .22)), pale, front)
        c = blend(c, "71804e", .55 * dabs(across, u, 16, 13, .40, .16) * front * smooth(-.05, -.2, u))
        # The yellow rump shows when it flies.
        c = blend(c, yellow, smooth(.35, .2, a) * smooth(-.24, -.36, u))
        h = own.get("head", 0) + .6 * own.get("neck", 0)
        if h > .25:
            q = (p - b.head) / k
            face = blend(pale, green, smooth(.04, .09, q.z))
            crown = blend(red, "a13a37", .5 * dabs(q.x * 5, q.z * 5, 5, 4, .2, .3))
            face = blend(face, crown, smooth(.040, .052, q.y - .16 * max(0, q.z)))
            # A dark mask round the eye, and the plain dark moustache of a hen.
            mask = sqrt(((q.z + .066) / .042) ** 2 + ((q.y - .014) / .027) ** 2)
            face = blend(face, dark, 1 - smooth(.85, 1.1, mask))
            beard = sqrt(((q.z + .022) / .046) ** 2 + ((q.y + .048 + .40 * (q.z + .022)) / .0115) ** 2)
            face = blend(face, dark, (1 - smooth(.75, 1.20, beard)) * smooth(.02, .04, abs(q.x)))
            c = blend(c, face, smooth(.25, .55, h))
        return c

    def wing(t, c):
        col = blend(green, "889a58", .5 * dabs(c, t, 3, 7, .40, .4))
        return blend(col, blend("5a5340", "e8e2bd", smooth(.4, .9, sin(t * 62))), smooth(.56, .66, t) * smooth(.62, .3, c))
    woodpecker("green_woodpecker", k, coat, wing, lambda j, t, u: blend("5f6d3c", "4a4636", .6 * smooth(.3, .9, sin(t * 24))),
               lambda t, c: blend(blend(green, "889a58", .4 * dabs(t, c, 9, 5, .4, .4)), blend("5a5340", "e8e2bd", smooth(.4, .9, sin(c * 30))), smooth(.55, .7, t)),
               lambda t, c: blend(pale, "77805a", .5 * smooth(.3, .9, sin(c * 24)) * smooth(.3, .5, c)), .115, "e9dfc6", pupil=.86)


# --- Waders ---------------------------------------------------------------------------------------

def grey_heron():
    neck = ((1.62, -.22), (1.86, -.44), (2.16, -.30), (2.44, -.24))
    b = Bird("grey_heron", height=2.8, tilt=36, length=1.05, girth=.235, head=(2.60, -.40), skull=(.082, .085, .165), tail=(.30, .22, 5),
             wing=(2.35, .82, 6, .74), legs=1.08, grip=.03, voxel=.024, triangles=11000, long_neck=neck, slim=.056)
    gray, pale, black, white = "8f98a4", "c9ccd0", "3a3a44", "f1ede3"

    def coat(p, n, own):
        u, a = b.where(p)
        across = atan2(p.x, (p - b.middle).dot(b.back)) / tau
        c = blend(blend(gray, "78828f", .5 * dabs(across, u, 9, 7, .40, .35)), pale, smooth(.45, .70, a))
        neck = sum(w for k, w in own.items() if k.startswith("neck"))
        if neck > .02:
            line = blend(blend(pale, "b3b0b0", .5 * smooth(.0, .8, n.z)), white, smooth(.1, -.5, n.z))
            c = blend(c, line, smooth(.1, .6, neck))
        h = own.get("head", 0)
        if h > .02:
            q = p - b.head
            stripe = smooth(.018, .030, q.y - .02 * smooth(0, .1, q.z)) * smooth(-.075, -.03, q.z) * smooth(.018, .036, abs(q.x))
            c = blend(c, blend(white, black, stripe), smooth(.1, .5, h))
        return c

    b.cover(coat)

    def wing(t, c):
        col = blend(blend(gray, "a3abb5", .7 * dabs(c, t, 3.4, 7, .38, .42)), black, smooth(.58, .74, t))
        return blend(col, black, .9 * smooth(.20, .06, c) * smooth(.22, .06, t))
    b.folded(wing, 1.1, 1.05)
    b.fan(lambda k, t, u: blend(gray, "78828f", .4 * smooth(.2, .9, t)))
    b.open(lambda t, c: blend(blend(gray, "a3abb5", .5 * dabs(t, c, 9, 5, .4, .4)), black, max(smooth(.50, .66, c), smooth(.62, .74, t))),
           lambda t, c: blend("a5a9b0", "4c4d58", max(.8 * smooth(.50, .66, c), .8 * smooth(.62, .74, t))))
    b.eyes(1.02, .012, .027, "e6c34e", .50, depth=.55, z=-.045)
    b.bill(.36, .046, "d3a24d", tip="b98a45", y=-.010, wide=.72, back=.42)
    # Two long plumes behind the eye, and a few that hang from the breast.
    for s in (-1, 1):
        a = b.head + Vector((s * .045, .045, .10))
        b.model.tube("head", [a, a + Vector((s * .01, -.02, .13)), a + Vector((s * .02, -.12, .30))], [.014, .012, .002], black, 7)
    m = b.model
    path = [b.bends[i].lerp(b.bends[i + 1], t / 8) for i in range(3) for t in range(8)]
    for s in (-1, 1):
        for i in range(4, 21, 2):
            # Two broken lines of slim dashes down the front of the neck.
            dash = []
            for t in (0, .5, 1, 1.5):
                k = min(len(path) - 2, int(i + t))
                along = (path[k + 1] - path[k]).normalized()
                front = Vector((0, -along.z, along.y)) if along.y > 0 else Vector((0, along.z, -along.y))
                front = front if front.z < 0 else -front
                dash.append(m.on_skin(path[k].lerp(path[k + 1], i + t - int(i + t)) + Vector((s * .017, 0, 0)), front, .001))
            if all(dash):
                m.tube(m.skin, dash, [.002, .0075, .0065, .001], black, 7, .45)
    # Loose plumes that grow from the foot of the neck and lie over each other on the breast.
    for row, (y, long) in enumerate(((1.52, .30), (1.60, .27), (1.67, .22))):
        for i in range(5):
            k = i - 2 + .5 * (row % 2)
            a = m.on_skin((k * .036, y, b.bends[0].z - .1), (0, .15, -1), -.012)
            if a:
                m.tube(m.skin(a) and "neck", [a, a + Vector((k * .004, -long * .45, -.020)), a + Vector((k * .007, -long, .035 + .010 * abs(k)))], [.020, .021, .002], blend(pale, white, .35 + .3 * (i % 2)), 8, .5)
    b.feet("9a8a62", "5b534a", toes=(-.6, 0, .6, pi), reach=.20, thick=.020)
    b.model.save()


# --- Songbirds and a snipe ------------------------------------------------------------------------

def songbird(name, k, coat, wing, tail, top, under, bill, deep, iris="2a1d1c", bill_color="5b5355", claws="7b6a62", tilt=46, girth=.150,
             head=(.510, -.180), skull=(.115, .110, .122), fan=(.30, .15, 5), legs=.062, hook=0.0, eye=.025, eye_yaw=.92, climbs=False, wing_size=(.66, .32, 5, .22), drop=0.0, tuck=(-.56, .34), droop=0.0, spread=None, crest=None, after=None, crisp=None):
    """Small birds of one build. The paints get colors in the same way as in Bird. "spread" makes
    the outer tail feathers longer than the middle ones, or shorter. "crest" lists [y, z] of the
    root and the tip of a crest and its thickness there. "after" adds what only this bird has."""
    b = Bird(name, height=.6 * k, tilt=tilt, length=.50 * k, girth=girth * k, head=(head[0] * k, head[1] * k), skull=tuple(r * k for r in skull),
             tail=(fan[0] * k, fan[1] * k, fan[2]), wing=(wing_size[0] * k, wing_size[1] * k, wing_size[2], wing_size[3] * k), legs=legs * k, grip=.015 * k, voxel=.0118 * k, triangles=8000, thighs=.25, flank=0 if climbs else .52)

    def color(p, n, own):
        u, a = b.where(p)
        across = atan2(p.x, (p - b.middle).dot(b.back)) / tau
        head = smooth(.25, .6, own.get("head", 0) + .55 * own.get("neck", 0))
        return coat((p - b.head) / k, u, a, across, head)
    b.crisp = crisp or b.crisp
    if crest:
        (y, z), (high, far), thick, thin = crest
        b.model.limb("head", b.head + Vector((0, y, z)) * k, b.head + Vector((0, high, far)) * k, thick * k, thin * k, (.62, 1, 1), 9)
    # The face stays with the skull when the bird looks over its back.
    b.cover(color, grip=72 / k)
    b.folded(wing, .85, 1.0, tuck)
    b.fan(tail, droop, inside=spread if spread is not None else -.10 if climbs else .03)
    b.open(top, under)
    b.eyes(eye_yaw, .016 * k, eye * k, iris, .74, depth=.70, z=-.022 * k)
    b.bill(bill * k, deep * k, bill_color, hook=hook * k, y=(-.010 - drop) * k, wide=.86)
    b.feet(claws, toes=(-.42, 0, .42, pi), reach=.066 * k, thick=.0082 * k)
    if after:
        after(b, k)
    b.model.save()


def fieldfare():
    gray, brown, dark, buff, white = "9aa0ab", "7d5444", "463b40", "dca661", "f2ead9"

    def coat(q, u, a, across, head):
        front = smooth(.44, .60, a)
        c = blend(blend(brown, "6a463a", .5 * dabs(across, u, 10, 8, .4, .3)), gray, smooth(-.20, -.32, u))
        belly = blend(blend(buff, white, smooth(.16, -.06, u)), dark, .9 * dabs(across, u, 15, 9, .22, .30) * smooth(-.38, -.25, u))
        c = blend(c, belly, front)
        h = blend(gray, blend(buff, dark, .6 * dabs(q.x * 6, q.y * 5, 5, 5, .15, .4)), smooth(-.035, -.07, q.y + .3 * min(0, q.z + .05)) * smooth(.06, .0, q.z))
        h = blend(h, dark, .8 * (1 - smooth(.02, .038, abs(q.y - .012))) * smooth(-.075, -.10, q.z))
        return blend(c, h, head)
    songbird("fieldfare", 1.42, coat, lambda t, c: blend(blend(brown, "94685a", .5 * dabs(c, t, 3, 6, .38, .4)), dark, smooth(.50, .66, t)), lambda j, t, u: tone(dark),
             lambda t, c: blend(brown, dark, smooth(.45, .62, max(t, c))), lambda t, c: blend(white, "8b8589", smooth(.42, .6, c)), .062, .022, bill_color="d9a746", fan=(.36, .17, 5))


def bullfinch():
    rose, gray, black, white = "d9826e", "98969e", "322d35", "f4ece0"

    def coat(q, u, a, across, head):
        c = blend(blend(gray, "85838d", .5 * dabs(across, u, 9, 7, .4, .3)), rose, smooth(.42, .54, a))
        c = blend(c, white, smooth(-.26, -.36, u))
        # A black cap that reaches round the bill, over rosy cheeks.
        cap = max(smooth(.006, .022, q.y + .10 * q.z), 1 - smooth(.055, .072, sqrt(q.x ** 2 + (q.y + .010) ** 2) + max(0, q.z + .06)))
        h = blend(rose, gray, smooth(.05, .09, q.z))
        return blend(c, blend(h, black, cap * smooth(.125, .09, q.z)), head)

    def wing(t, c):
        # One pale bar across a black wing.
        col = blend(gray, black, smooth(.26, .32, t))
        return blend(col, white, (1 - smooth(.028, .066, abs(t - .37 - .16 * (c - .5) ** 2))) * smooth(.98, .86, c))
    songbird("bullfinch", 1.06, coat, wing, lambda j, t, u: tone(black), lambda t, c: blend(gray, black, smooth(.30, .40, c)), lambda t, c: blend(white, "8f8c92", smooth(.4, .6, c)),
             .030, .040, bill_color="37323a", girth=.172, head=(.518, -.148), skull=(.124, .114, .122), hook=.012, tilt=52)


def nightingale():
    brown, rust, pale = "a07a58", "b5714a", "e6d8c0"

    def coat(q, u, a, across, head):
        c = blend(blend(brown, "8d6848", .4 * dabs(across, u, 9, 7, .4, .3)), pale, smooth(.48, .66, a))
        c = blend(c, rust, smooth(.5, .35, a) * smooth(-.15, -.35, u))
        h = blend(brown, pale, smooth(-.012, -.055, q.y))
        ring = abs(sqrt((q.z + .079) ** 2 + (q.y - .016) ** 2) - .031)
        return blend(c, blend(h, "f0e4cd", .75 * (1 - smooth(.003, .007, ring)) * smooth(.05, .07, abs(q.x))), head)
    songbird("nightingale", 1.08, coat, lambda t, c: blend(brown, rust, .4 + .5 * smooth(.3, .8, t)), lambda j, t, u: blend(rust, "96583a", .4 * smooth(.3, .9, sin(t * 9))),
             lambda t, c: blend(brown, rust, smooth(.3, .7, c)), lambda t, c: blend(pale, "b59a7c", smooth(.4, .7, c)), .058, .018, bill_color="7d624e", claws="b08a70", fan=(.34, .16, 5), eye=.027)


def treecreeper():
    brown, dark, pale, white = "95734f", "5b4534", "e6d3b0", "f6efe1"

    def coat(q, u, a, across, head):
        c = blend(brown, pale, .8 * dabs(across, u, 12, 8, .16, .42))
        c = blend(c, dark, .5 * dabs(across + .04, u + .05, 12, 8, .16, .40))
        c = blend(c, white, smooth(.42, .54, a))
        h = blend(blend(brown, pale, .7 * dabs(q.x * 6, q.z * 5, 5, 5, .15, .4)), white, smooth(-.004, -.030, q.y + .10 * q.z))
        h = blend(h, white, (1 - smooth(.010, .020, abs(q.y - .040 - .10 * q.z))) * smooth(.03, .05, abs(q.x)))
        return blend(c, h, head)
    songbird("treecreeper", .88, coat, lambda t, c: blend(blend(brown, pale, .8 * dabs(c, t, 3, 6, .2, .35)), blend(dark, pale, smooth(.5, .9, sin(t * 48))), smooth(.45, .55, t)),
             lambda j, t, u: blend("9b7a56", dark, .4 * smooth(.6, .9, abs(u))), lambda t, c: blend(blend(brown, pale, .75 * dabs(t, c, 10, 8, .2, .30) * smooth(.48, .40, c)), blend(dark, pale, .9 * dabs(t, c, 11, 6, .30, .24)), smooth(.42, .52, c)), lambda t, c: tone(white),
             .115, .0115, hook=.045, bill_color="6b5a50", tilt=76, girth=.128, head=(.560, -.085), skull=(.092, .088, .112), fan=(.36, .11, 5), eye=.021, climbs=True)


def snipe():
    brown, dark, straw, white = "8f6a49", "46352c", "e8cf98", "f2e9d8"

    def coat(q, u, a, across, head):
        c = blend(brown, dark, .85 * dabs(across, u, 13, 10, .40, .36))
        # Straw lines down the back, like dry grass.
        c = blend(c, straw, (1 - smooth(.020, .034, abs(abs(across) - .10))) * smooth(-.42, -.30, u))
        belly = blend(white, dark, .8 * dabs(across, u, 17, 10, .36, .26) * smooth(-.12, .10, u))
        c = blend(c, belly, smooth(.46, .60, a))
        h = blend("d9bd92", dark, .5 * dabs(q.x * 7, q.y * 6 + q.z * 3, 5, 5, .2, .35))
        side = abs(q.x)
        h = blend(h, dark, .95 * smooth(.040, .050, q.y) * smooth(.011, .017, side))
        h = blend(h, dark, .9 * (1 - smooth(.010, .020, abs(q.y - .006 + .15 * (q.z + .06)))))
        return blend(c, h, head)

    def wing(t, c):
        col = blend(brown, dark, .85 * dabs(c, t, 3.4, 9, .40, .38))
        return blend(col, straw, .9 * (1 - smooth(.05, .09, abs(c - .82))) * smooth(.75, .6, t) + .75 * dabs(c, t + .050, 3.4, 9, .42, .10))
    songbird("snipe", 1.42, coat, wing, lambda j, t, u: blend("b5744a", dark, .8 * smooth(.2, .8, sin(t * 26))), lambda t, c: blend(blend(blend(brown, dark, .8 * dabs(t, c, 10, 7, .4, .34)), straw, .6 * dabs(t, c + .06, 10, 7, .4, .10)), white, .8 * smooth(.95, .99, c)),
             lambda t, c: blend(white, dark, .6 * dabs(t, c, 12, 7, .4, .3)), .30, .0145, bill_color="8a6d52", claws="8f9270", tilt=30, girth=.158, head=(.470, -.225), skull=(.092, .096, .120), fan=(.18, .15, 7), legs=.095, eye=.030, eye_yaw=1.12, drop=.008)


ALL = [grey_heron, tawny_owl, barn_owl, little_owl, buzzard, great_spotted_woodpecker, green_woodpecker, fieldfare, bullfinch, nightingale, treecreeper, snipe]
