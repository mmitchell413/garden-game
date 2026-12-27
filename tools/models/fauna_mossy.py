"""The animals of Mossy Wood. See critter.py, and the files for birds, mammals and bugs, whose
builds they share."""
from critter import (Creature, Vector, atan2, blend, cos, dabs, pi, sin, smooth, sqrt, tau, tone)
from fauna_birds import Bird, disc, owl_face, songbird, woodpecker
from fauna_bugs import SIDES, Bug, Flier, leaf
from fauna_mammals import Mammal, digger, fur


# --- Birds ----------------------------------------------------------------------------------------

def bald_eagle():
    b = Bird("bald_eagle", height=1.95, tilt=60, length=1.20, girth=.355, head=(1.60, -.46), skull=(.215, .205, .265),
             tail=(.60, .44, 7), wing=(2.55, .96, 7, .92), legs=.27, voxel=.027, triangles=11000)
    brown, dark, edge, white, gold = "5d4438", "3d2e2c", "8d6f58", "f8f2e6", "e9b13e"

    def coat(p, n, own):
        u, a = b.where(p)
        across = atan2(p.x, (p - b.middle).dot(b.back)) / tau
        c = blend(brown, dark, .60 * dabs(across, u, 13, 11, .40, .30))
        c = blend(c, edge, .45 * dabs(across + .04, u + .045, 13, 11, .36, .12))
        c = blend(c, brown, .7 * (own.get("leg_l", 0) + own.get("leg_r", 0)))
        c = blend(c, white, smooth(-.40, -.50, u))
        # The white hood ends in long points that lie over the brown.
        hood = own.get("head", 0) + own.get("neck", 0) + .35 * smooth(.26, .40, u)
        white_ = blend(white, "d9d2cb", .40 * dabs(across, p.y * .8, 15, 9, .16, .55))
        return blend(c, white_, smooth(.42, .62, hood + .22 * sin(across * 78) * smooth(1.0, .4, hood)))

    b.cover(coat)

    def wing(t, c):
        col = blend(brown, dark, .5 * dabs(c, t, 4, 10, .42, .36))
        col = blend(col, edge, .5 * dabs(c, t + .045, 4, 10, .40, .12) * smooth(.62, .5, t))
        return blend(col, dark, .8 * smooth(.52, .70, t))
    b.folded(wing, 1.25)
    b.fan(lambda k, t, u: blend(white, "d5cfc9", .45 * smooth(.6, 1, abs(u))))
    b.open(lambda t, c: blend(blend(brown, edge, .35 * (.5 + .5 * sin(c * 40)) * smooth(.5, .3, c)), dark, max(.75 * smooth(.42, .6, c), .8 * smooth(.76, .95, t))),
           lambda t, c: blend(brown, dark, max(.7 * smooth(.35, .55, c), .8 * smooth(.80, .97, t))))
    b.eyes(.84, .034, .047, "e8d27a", .50, depth=.58, z=-.05)
    b.bill(.128, .104, gold, hook=.130, tip="f0c65c", y=-.018, wide=.66)
    # A heavy brow gives it its stern look.
    for s in (-1, 1):
        at, _ = b.model.seat((s * .76, .40, -.66), b.head + Vector((0, .026, -.05)), .006)
        b.model.tube("head", [at + Vector((s * .000, -.014, -.066)), at + Vector((s * .010, .0, 0)), at + Vector((s * .006, .010, .070))], [.009, .026, .008], "e4dcd0", 9)
    b.feet(gold, claw="37313a", reach=.20, thick=.029)
    b.model.save()


def saw_whet_owl():
    b = Bird("saw_whet_owl", height=.72, tilt=74, length=.42, girth=.178, head=(.545, -.050), skull=(.182, .150, .160),
             tail=(.12, .13, 5), wing=(.78, .34, 6, .27), legs=.060, voxel=.0136, triangles=9500, thighs=.40)
    brown, rust, white, dark = "8a5f45", "a86b47", "f5ecdd", "54392f"
    face = (.072, -.006, .098)

    def coat(p, n, own):
        u, a = b.where(p)
        across = atan2(p.x, (p - b.middle).dot(b.back)) / tau
        front = smooth(.42, .56, a)
        back = blend(brown, white, .85 * dabs(across, u, 9, 6, .20, .22) * smooth(.36, .24, u))
        # Broad rusty streaks run down a white breast.
        belly = blend(white, rust, .92 * dabs(across, u, 19, 5, .30, .62))
        c = blend(back, belly, front)
        c = blend(c, blend(white, "d9b48c", .5), .9 * (own.get("leg_l", 0) + own.get("leg_r", 0)))
        h = own.get("head", 0) + .4 * own.get("neck", 0)
        if h > .3:
            d, turn, q = disc(b, p, *face)
            crown = blend(brown, white, .85 * dabs(q.x * 3.2, q.z * 1.6 + q.y * 1.8, 7, 5, .12, .55))
            c = blend(c, crown, smooth(.3, .6, h) * smooth(-.10, -.02, q.y))
            if q.z < -.02:
                # Fine rays spread from each eye, white where they meet over the bill.
                ray = smooth(.1, .9, sin(turn * 21))
                plate = blend(blend("d8b592", rust, .55 * ray), white, smooth(.42, .30, d))
                plate = blend(plate, white, .95 * smooth(.050, .020, abs(q.x)) * smooth(-.075, -.03, q.y))
                c = blend(c, plate, 1 - smooth(.92, 1.03, d))
                vee = abs(q.y - .020 - 1.05 * abs(q.x))
                c = blend(c, white, (1 - smooth(.016, .028, vee)) * smooth(.090, .070, abs(q.x)))
                c = blend(c, dark, .55 * (1 - smooth(.04, .10, abs(d - 1.04))) * smooth(.05, .08, abs(q.x)))
        return c

    b.cover(coat, owl_face(b, *face, .013))

    def wing(t, c):
        col = blend(brown, white, .9 * dabs(c, t, 3.0, 6.5, .22, .20))
        return blend(col, dark, .4 * smooth(.6, .75, t) * smooth(.2, .9, sin(t * 48)))
    b.folded(wing, tuck=(-.40, .12))
    b.fan(lambda k, t, u: blend(brown, white, .8 * smooth(.80, .97, sin(t * 16))))
    b.open(lambda t, c: blend(brown, white, .75 * dabs(t, c, 9, 6, .22, .2)), lambda t, c: blend(white, brown, .5 * smooth(.3, .9, sin(c * 18)) * smooth(.3, .5, c)))
    b.eyes(.45, .002, .046, "f2c53c", .54)
    b.bill(.024, .024, "3f383c", hook=.032, y=-.030)
    b.feet("ead9c0", toes=(-.4, .3, pi - .3, pi + .4), reach=.075, thick=.0150)
    b.model.save()


def spotted_owl():
    b = Bird("spotted_owl", height=1.36, tilt=72, length=.86, girth=.315, head=(1.070, -.105), skull=(.268, .232, .245),
             tail=(.34, .29, 5), wing=(1.65, .66, 6, .54), legs=.10, voxel=.0225, triangles=11000)
    brown, dark, white, tan = "6e4c3b", "49332c", "f3e9d8", "b18c6d"
    face = (.104, -.004, .142)

    def coat(p, n, own):
        u, a = b.where(p)
        across = atan2(p.x, (p - b.middle).dot(b.back)) / tau
        front = smooth(.42, .56, a)
        back = blend(brown, white, .85 * dabs(across, u, 12, 9, .22, .24))
        # Oval white spots, not streaks, all the way down.
        belly = blend(brown, white, .95 * dabs(across, u, 16, 11, .33, .27))
        c = blend(back, belly, front)
        c = blend(c, blend(tan, white, .4), .8 * (own.get("leg_l", 0) + own.get("leg_r", 0)))
        h = own.get("head", 0) + .4 * own.get("neck", 0)
        if h > .3:
            d, turn, q = disc(b, p, *face)
            # Round spots all over: rows by height at the back, and by depth on top.
            back_ = smooth(.06, .13, q.z)
            crown = blend(brown, white, .85 * max(dabs(q.x * 2.2, q.z * 1.8 + q.y, 6, 6, .14, .22) * (1 - back_), dabs(q.x * 1.8, q.y * 1.9, 6, 6, .17, .24) * back_))
            c = blend(c, crown, smooth(.3, .6, h) * smooth(-.16, -.05, q.y))
            if q.z < -.03:
                plate = blend(tan, dark, .55 * smooth(.1, .8, sin(d * 21 + .6 * sin(turn * 3))))
                c = blend(c, plate, 1 - smooth(.90, 1.0, d))
                c = blend(c, dark, .9 * (1 - smooth(.035, .085, abs(d - 1.03))))
                # Two pale crescents stand back to back between the eyes.
                c = blend(c, white, .95 * (1 - smooth(.012, .024, abs(abs(q.x) - .020 - 2.6 * (q.y - .008) ** 2))) * smooth(.115, .085, abs(q.y - .012)))
        return c

    b.cover(coat, owl_face(b, *face, .022))

    def wing(t, c):
        col = blend(brown, white, .85 * dabs(c, t, 3.6, 8, .20, .20))
        return blend(col, tan, .55 * smooth(.6, .72, t) * smooth(.3, .9, sin(t * 48)))
    b.folded(wing, tuck=(-.44, .16))
    b.fan(lambda k, t, u: blend(brown, white, .7 * smooth(.70, .95, sin(t * 21))))
    b.open(lambda t, c: blend(blend(brown, white, .75 * dabs(t, c, 10, 7, .22, .2)), tan, .5 * smooth(.5, .7, c) * smooth(.2, .8, sin(t * 40))), lambda t, c: blend(tan, brown, .7 * smooth(.2, .8, sin(c * 22))))
    b.eyes(.44, .004, .056, "35241f", .62)
    b.bill(.034, .036, "cdbb7a", hook=.050, y=-.036)
    b.feet("b79a7e", toes=(-.4, .3, pi - .3, pi + .4), reach=.13, thick=.026)
    b.model.save()


def red_breasted_sapsucker():
    red, black, white, lemon = "bf3f35", "38343c", "f6eedd", "ead9a0"

    def coat(b, p, n, own):
        u, a = b.where(p)
        across = atan2(p.x, (p - b.middle).dot(b.back)) / tau
        c = blend(black, white, .85 * dabs(across, u, 9, 9, .36, .20) * smooth(.24, .16, abs(across)))
        belly = blend(lemon, "6b625c", .75 * dabs(across, u, 20, 9, .22, .42) * smooth(.20, .05, abs(.5 - abs(across)) * -1 + .16))
        c = blend(c, belly, smooth(.42, .54, a))
        c = blend(c, white, smooth(-.24, -.32, u) * smooth(.4, .2, a))
        k = .84
        q = (p - b.head) / k
        # Red from the crown to the breast, in one piece.
        hood = own.get("head", 0) + own.get("neck", 0)
        hood = max(hood, smooth(.02, .10, u) * smooth(.40, .54, a))
        shade = blend(red, "d8604c", .5 * dabs(q.x * 6, q.y * 5 + q.z * 2, 5, 5, .2, .35))
        c = blend(c, shade, smooth(.35, .6, hood) * smooth(.30, .36, u + .30 * smooth(.35, .55, a) + .5 * own.get("head", 0)))
        # A white spot in front of the eye.
        spot = sqrt(((q.y - .010) / .013) ** 2 + ((q.z + .098) / .026) ** 2)
        return blend(c, white, .95 * (1 - smooth(.8, 1.2, spot)) * smooth(.03, .045, abs(q.x)) * smooth(.4, .7, own.get("head", 0)))

    def wing(t, c):
        col = blend(black, white, .85 * dabs(c, t, 3.2, 11, .28, .22) * smooth(.40, .52, t))
        # A long white bar down the shoulder.
        return blend(col, white, (1 - smooth(.075, .105, abs(c - .27))) * smooth(.08, .14, t) * smooth(.58, .52, t))
    woodpecker("red_breasted_sapsucker", .84, coat, wing, lambda j, t, u: blend(black, white, .85 * smooth(.35, .9, sin(t * 30)) * (j < 1)),
               lambda t, c: blend(blend(black, white, .8 * dabs(t, c, 10, 8, .3, .22)), white, (1 - smooth(.05, .08, abs(c - .20))) * smooth(.45, .40, t)), lambda t, c: blend("d8d0c2", black, .6 * dabs(t, c, 10, 8, .4, .3)), .112, "3b2a26", claws="7d746c")


def pileated_woodpecker():
    red, black, white = "c8372e", "322e36", "f6eedf"
    k = 1.34

    def coat(b, p, n, own):
        u, a = b.where(p)
        across = atan2(p.x, (p - b.middle).dot(b.back)) / tau
        c = blend(black, "4f4c58", .5 * dabs(across, u, 13, 10, .40, .20))
        q = (p - b.head) / k
        side = smooth(.028, .045, abs(q.x))
        # The white line runs from the bill under the cheek and down the neck.
        drop = -.018 - .55 * max(0, q.z + .01)
        line = 1 - smooth(.013, .021, abs(q.y - drop))
        neck = own.get("head", 0) + own.get("neck", 0)
        c = blend(c, white, line * side * smooth(.3, .6, neck) * smooth(-.30, -.24, q.y))
        # And down the side of the neck to the wing.
        c = blend(c, white, .95 * (1 - smooth(.030, .050, abs(abs(across) - .235))) * smooth(.12, .20, u) * smooth(.3, .6, neck + smooth(.24, .32, u)) * smooth(-.10, -.14, q.y))
        h = own.get("head", 0)
        c = blend(c, white, .95 * smooth(-.048, -.058, q.y) * smooth(-.02, -.05, q.z) * smooth(.4, .7, h))
        # A red mustache, a thin white brow and a red crown.
        c = blend(c, red, (1 - smooth(.010, .016, abs(q.y + .042))) * smooth(-.030, -.052, q.z) * side * smooth(.4, .7, h))
        c = blend(c, white, (1 - smooth(.004, .009, abs(q.y - .040))) * smooth(.05, .02, q.z) * side * smooth(.4, .7, h))
        return blend(c, red, smooth(.047, .054, q.y) * smooth(.4, .7, h))

    def wing(t, c):
        col = blend(black, "4f4c58", .45 * dabs(c, t, 3.6, 8, .4, .3))
        return blend(col, white, .9 * (1 - smooth(.012, .026, abs(t - .60))) * smooth(.35, .15, c))
    # The crest is a pile of long feathers, swept back to a point.
    keep = Creature.save

    def crowned(self):
        base = Vector((0, .735 * k, -.075 * k))
        for i in range(15):
            t = i / 14
            for s in ((-1, 1) if i % 2 else (0,)):
                root = base + Vector((s * .036 * k, (.070 + .030 * sin(pi * min(1, t * 1.15))) * k, (-.095 + .185 * t) * k))
                # All of them lean toward one point behind the crown.
                way = Vector((s * .004, .168, .205)) * k + base - root
                long = way.length * (.50 + .50 * t)
                way.normalize()
                side = way.cross(Vector((1, 0, 0))).normalized()
                rings = []
                for j in range(9):
                    f = j / 8
                    r = .021 * k * sqrt(max(0, 1 - max(0, (f - .25) / .75) ** 2)) * smooth(-.35, .2, f) + .0006
                    at = root + way * (long * f) + side * (-.10 * long * f * f)
                    rings.append([(at + Vector((r * .62 * cos(a), 0, 0)) + side * (r * sin(a)), blend(red, "e0604a", .55 * f)) for a in (tau * m / 9 for m in range(9))])
                self.surface(rings, "head")
        keep(self)
    Creature.save = crowned
    try:
        woodpecker("woodpecker", k, coat, wing, lambda j, t, u: blend(black, "4f4c58", .4 * abs(u)), lambda t, c: blend(black, white, .9 * (1 - smooth(.05, .09, abs(c - .40))) * smooth(.62, .55, t) * smooth(.3, .4, t)),
                   lambda t, c: blend(white, black, smooth(.34, .40, c)), .150, "ecc64e", claws="77747a", pupil=.46)
    finally:
        Creature.save = keep


def varied_thrush():
    slate, dark, orange, white = "6f7c93", "363641", "e08a35", "f2e8d6"

    def coat(q, u, a, across, head):
        c = blend(slate, "5b677e", .5 * dabs(across, u, 10, 8, .4, .3))
        belly = blend(orange, white, smooth(-.12, -.32, u))
        belly = blend(belly, slate, .65 * dabs(across, u, 17, 10, .34, .22) * smooth(.0, -.18, u))
        c = blend(c, belly, smooth(.44, .56, a))
        # A dark band hangs across the breast like a necklace.
        band = u - .165 - .22 * smooth(.75, .42, a)
        c = blend(c, dark, .96 * (1 - smooth(.036, .052, abs(band))) * smooth(.36, .46, a))
        h = blend(slate, "59647b", smooth(.03, .08, q.y))
        h = blend(h, orange, smooth(-.030, -.042, q.y + .10 * q.z))
        # The dark mask widens behind the eye, under an orange brow.
        h = blend(h, dark, .96 * (1 - smooth(.018, .026, abs(q.y - .000 + .10 * (q.z + .05)) - .10 * max(0, q.z + .05))))
        h = blend(h, orange, .96 * (1 - smooth(.008, .014, abs(q.y - .037 + .06 * q.z))) * smooth(-.075, -.050, q.z))
        return blend(c, h, head)

    def wing(t, c):
        col = blend(slate, dark, .30 + .7 * smooth(.42, .60, t))
        for at in (.26, .40):
            col = blend(col, orange, .96 * (1 - smooth(.018, .030, abs(t - at - .05 * (c - .5)))) * smooth(.98, .86, c))
        return blend(col, orange, .85 * (1 - smooth(.03, .06, abs(c - .40 - .1 * sin(t * 7)))) * smooth(.52, .58, t) * smooth(.86, .76, t))
    songbird("varied_thrush", 1.34, coat, wing, lambda j, t, u: blend(slate, dark, .5), lambda t, c: blend(blend(slate, dark, smooth(.3, .6, c)), orange, .9 * (1 - smooth(.03, .06, abs(c - .33))) * smooth(.75, .65, t)),
             lambda t, c: blend(slate, orange, .8 * (1 - smooth(.08, .13, abs(c - .30)))), .064, .0215, bill_color="4b4446", claws="c8986a", fan=(.29, .17, 5), eye=.026, girth=.160)


def dipper():
    slate, brown = "7d8189", "74665f"

    def coat(q, u, a, across, head):
        c = blend(slate, "676b75", .5 * dabs(across, u, 11, 9, .4, .3))
        c = blend(c, "93969c", .35 * smooth(.6, .9, a))
        h = blend(brown, slate, smooth(-.05, -.12, q.y))
        # White eyelids that flash when it blinks.
        lid = abs(sqrt((q.z + .079) ** 2 + (q.y - .018) ** 2) - .0275)
        return blend(c, blend(h, "f2eee6", .95 * (1 - smooth(.0035, .0075, lid)) * smooth(.05, .07, abs(q.x))), head)
    songbird("dipper", 1.12, coat, lambda t, c: blend(slate, "52555f", .3 + .5 * smooth(.4, .7, t)), lambda j, t, u: tone("5b5f69"), lambda t, c: blend(slate, "565a64", smooth(.35, .6, c)), lambda t, c: blend("8c8f96", "666a73", smooth(.4, .6, c)),
             .056, .0165, bill_color="4c4848", claws="d8b9a4", girth=.186, head=(.505, -.180), skull=(.112, .110, .118), fan=(.225, .17, 6), legs=.100, tilt=38, eye=.026, wing_size=(.56, .32, 5, .19), tuck=(-.40, .10), droop=-.42)


def pacific_wren():
    brown, dark, pale = "8b5a3c", "4e3227", "c6966c"

    def coat(q, u, a, across, head):
        bars = smooth(.15, .85, sin(u * 58 + 1.6 * cos(across * 44))) * smooth(-.46, -.34, u)
        c = blend(brown, dark, .45 * bars * smooth(.22, -.10, u))
        belly = blend(blend(pale, brown, .35), dark, .60 * bars * smooth(.02, -.25, u))
        c = blend(c, belly, smooth(.46, .62, a))
        h = blend(brown, pale, .75 * smooth(-.020, -.050, q.y))
        h = blend(h, "d9b48a", .85 * (1 - smooth(.007, .013, abs(q.y - .042 + .05 * q.z))) * smooth(.03, .05, abs(q.x)))
        return blend(c, h, head)

    def wing(t, c):
        return blend(blend(brown, dark, .30), blend(dark, pale, .75 * smooth(-.2, .5, sin(t * 74))), smooth(.34, .46, t))
    keep = Bird.fan

    def cocked(self, color, droop=.0, inside=.0):
        # The stub of a tail points at the sky.
        length, width, count = self.tail
        way = (self.back * .92 - self.axis * .40).normalized()
        over = (self.axis * .92 + self.back * .40).normalized()
        for i in range(count):
            k = i - (count - 1) / 2
            share = k / ((count - 1) / 2)
            root = self.rump + self.back * (self.girth * .10) + Vector((share * self.girth * .22, 0, 0)) - over * (.004 * abs(k))
            self.plume("tail", root, root + way * (length * (1 - .12 * share * share)) + Vector((share * width * .5, 0, 0)), width / count * 2.2, lambda t, u, k=abs(k): color(k, t, u), over)
    Bird.fan = cocked
    try:
        songbird("pacific_wren", .74, coat, wing, lambda j, t, u: blend(brown, dark, .75 * smooth(.0, .7, sin(t * 34))), lambda t, c: blend(brown, dark, .7 * smooth(.1, .8, sin(t * 60))), lambda t, c: blend(pale, brown, .6 * smooth(.2, .8, sin(c * 30))),
                 .064, .0145, bill_color="5d483c", claws="b98d6c", girth=.180, head=(.485, -.185), skull=(.112, .108, .118), fan=(.21, .15, 5), tilt=30, eye=.027, legs=.085, wing_size=(.50, .28, 5, .16), tuck=(-.38, .10))
    finally:
        Bird.fan = keep


# --- Mammals --------------------------------------------------------------------------------------

def douglas_squirrel():
    m = Mammal("douglas_squirrel", hips=(.225, .145), chest=(.205, -.090), rump=.136, belly=.118, ribs=.104, head=(.355, -.205), skull=(.108, .102, .114),
               muzzle=(.048, .054, .046, .014), legs=(.062, .029, .027), arms=(.038, .024, .022), tail=(7, .72, .032, .058, .076, .082, .080, .070, .050, .012, .08), voxel=.0100, neck=.85, waist=.03, cheeks=.050, feet=(1.3, 2.2))
    olive, deep, orange, black, frost = "7a6350", "5a4638", "d9924f", "3a2f2e", "e8d3ae"

    def coat(p, n, own, t):
        u = m.under(p, n, own)
        c = blend(olive, deep, .40 * smooth(.2, 1, n.y) + fur(p, .13, .40))
        c = blend(c, "9a5f3e", .55 * smooth(.55, 1, n.y) * (1 - smooth(.0, .035, abs(p.x))))
        # A black line divides its brown sides from an orange belly in summer.
        body = 1 - m.share(own, "tail_", "head")
        c = blend(c, orange, smooth(.58, .66, u) * body)
        c = blend(c, black, .9 * (1 - smooth(.050, .085, abs(u - .565))) * smooth(-.10, -.05, p.z) * smooth(.15, .09, p.z) * body * (1 - m.share(own, "arm", "elbow", "thigh", "knee", "hock", "foot", "wrist")))
        tail = m.share(own, "tail_")
        c = blend(c, blend("6d4a38", black, smooth(.02, .055, abs(p.x))), .9 * tail)
        q = p - m.head
        c = blend(c, orange, m.share(own, "head") * smooth(-.028, -.046, q.y + .12 * (q.z + .1)))
        ring = sqrt(((q.z + .043) / .042) ** 2 + ((q.y - .021) / .038) ** 2)
        c = blend(c, "eeb878", .9 * m.share(own, "head") * (1 - smooth(.8, 1.1, ring)) * smooth(.03, .06, abs(q.x)))
        return blend(c, orange, .75 * m.share(own, "foot", "wrist"))
    m.cover(coat)
    m.ears(.056, .074, .018, .040, .070, "5e4a3c", "c9a184", lean=.30, back=.05, point=.50)
    for s in (-1, 1):
        for k in (-1, 0, 1):
            a = m.head + Vector((s * (.070 + .004 * k), .122 - .008 * abs(k), .020 + .003 * k))
            m.model.tube("head", [a, a + Vector((s * (.008 + .004 * k), .022, .003)), a + Vector((s * (.011 + .008 * k), .040 - .008 * abs(k), .008))], [.008, .005, .0007], black, 7)
    start = m.tail_at[0].z
    m.model.fuzz(lambda p, n: p.z > start + .10 and m.model.skin(p).get("hips", 0) < .3, .070, .0095, lambda p, t: blend(blend("6d4a38", black, smooth(.1, .6, t)), frost, smooth(.72, .95, t)), .020, (0, 0, .9))
    m.eyes(1.02, .24, .029, "2a1a18", .92, z=-.03)
    m.nose((.013, .010, .009), "4b3833", .3)
    m.whiskers(.11, "5d4b42", spread=.45, thick=.0016)
    m.claws(("wrist_", "foot_"), .026, "3f3330", long=.8)
    m.model.save()


def townsends_chipmunk():
    m = Mammal("townsends_chipmunk", hips=(.170, .125), chest=(.158, -.085), rump=.102, belly=.094, ribs=.082, head=(.245, -.185), skull=(.084, .076, .092),
               muzzle=(.046, .044, .037, .011), legs=(.046, .022, .022), arms=(.030, .019, .018), tail=(6, .46, .020, .034, .044, .048, .046, .036, .010, .16), voxel=.0076, triangles=11000, neck=.95, waist=.018, cheeks=.052, feet=(1.2, 2.0), brow=.28, fine=True)
    brown, dark, pale, cream = "94653f", "43322b", "c9a679", "efdcbb"

    def coat(p, n, own, t):
        line = m.hips.y + (m.chest.y - m.hips.y) * min(1, max(0, t))
        turn = abs(atan2(p.x, p.y - line)) / pi * 180
        c = blend(brown, "7a5034", .3 * smooth(.2, 1, n.y) + fur(p, .10, .25))
        # Five dark stripes with paler ones between them.
        stripes = blend(blend(brown, pale, .75), dark, .95 * smooth(.45, .80, cos(turn / 25 * tau)))
        on = smooth(66, 60, turn) * smooth(-.165, -.12, p.z) * smooth(.215, .16, p.z) * (1 - m.share(own, "tail_", "foot", "wrist", "elbow", "hock"))
        c = blend(c, stripes, on)
        c = blend(c, cream, smooth(.62, .78, m.under(p, n, own)) * (1 - m.share(own, "tail_")))
        c = blend(c, blend("b5683a", dark, smooth(.010, .030, abs(p.x))), .85 * m.share(own, "tail_"))
        q = p - m.head
        h = m.share(own, "head")
        # Stripes on its cheeks run through the eye.
        low = q.y - .012 + .10 * (q.z + .05)
        f = blend(brown, cream, max(1 - smooth(.006, .011, abs(low - .024)), 1 - smooth(.006, .011, abs(low + .020))) * smooth(.022, .035, abs(q.x)))
        f = blend(f, dark, .92 * max(1 - smooth(.008, .013, abs(low)), .8 * (1 - smooth(.005, .009, abs(low + .036)))) * smooth(.022, .035, abs(q.x)) * smooth(-.085, -.07, q.z))
        f = blend(f, cream, smooth(-.036, -.048, q.y + .10 * (q.z + .08)))
        return blend(c, f, smooth(.35, .75, h))
    m.cover(coat)
    start = m.tail_at[0].z
    m.model.fuzz(lambda p, n: p.z > start + .05 and m.model.skin(p).get("hips", 0) < .3, .042, .0060, lambda p, t: blend(blend("a5633c", dark, smooth(.1, .6, t)), "e3cba6", smooth(.7, .95, t)), .0145, (0, 0, 1.0))
    m.ears(.056, .058, .018, .032, .056, lambda t: blend("6b4b38", "d9c4a4", smooth(.7, .9, t)), "c99c80", lean=.40, back=.10, point=.25)
    m.eyes(1.02, .24, .0215, "231819", .95, z=-.018)
    m.nose((.0105, .0085, .008), "6b4540", .3)
    m.whiskers(.085, "5f4b3e", spread=.45, thick=.0013)
    m.claws(("wrist_",), .021, "4b3a30", long=.8)
    m.model.save()


def townsends_mole():
    digger("townsends_mole", "3f3b44", "6d6672", "dfa297", muzzle=(.120, .050, .036, .010), tail=(3, .115, .020, .014, .008, .15), bare=.160, spade=1.28)


def mountain_beaver():
    """No beaver at all, but a round rodent with hardly any tail."""
    m = Mammal("mountain_beaver", hips=(.335, .250), chest=(.310, -.170), rump=.300, belly=.310, ribs=.262, head=(.375, -.440), skull=(.185, .160, .195),
               muzzle=(.080, .108, .092, .020), legs=(.095, .056, .058), arms=(.062, .050, .050), tail=(1, .045, .040, .022, .1), voxel=.0205, triangles=11000, neck=1.02, waist=.05, cheeks=.105, feet=(1.35, 1.7), stance=.64, brow=.16)
    brown, dark, gray, pink = "7d5640", "543a30", "a08674", "c79a88"

    def coat(p, n, own, t):
        c = blend(brown, dark, .40 * smooth(.2, 1, n.y) + fur(p, .17, .40))
        c = blend(c, "a3775a", .35 * dabs(p.x * 1.5 + p.y * .9, p.z * 1.5, 19, 7, .16, .60) * smooth(-.2, .4, n.y))
        c = blend(c, gray, .85 * smooth(.62, .85, m.under(p, n, own)))
        q = p - m.head
        h = smooth(.35, .75, m.share(own, "head") + .5 * m.share(own, "neck"))
        c = blend(c, blend(brown, dark, .5 * smooth(.02, .10, q.y)), .7 * h)
        # A small white spot under each ear.
        spot = sqrt((q.y - .010) ** 2 + (q.z - .062) ** 2)
        c = blend(c, "f3ead8", (1 - smooth(.020, .034, spot)) * smooth(.10, .13, abs(q.x)) * h)
        c = blend(c, gray, .6 * h * smooth(-.05, -.09, q.y))
        return blend(c, pink, .85 * m.share(own, "foot", "wrist") * smooth(.085, .055, p.y))
    m.cover(coat)
    m.ears(.142, .076, .055, .038, .042, "6b4a3a", "b98f7c", lean=.85, back=.10)
    m.eyes(.90, .20, .0215, "1f1618", .96, z=-.05)
    m.nose((.034, .026, .024), "b47f74", .30)
    m.whiskers(.21, "e9ddcb", rows=4, spread=.45, thick=.0026)
    m.claws(("wrist_",), .056, "e6d3b8", count=4, long=1.05)
    m.model.save()


def flying_squirrel():
    m = Mammal("flying_squirrel", hips=(.200, .130), chest=(.185, -.090), rump=.108, belly=.100, ribs=.090, head=(.290, -.195), skull=(.100, .092, .100),
               muzzle=(.036, .044, .038, .012), legs=(.050, .024, .024), arms=(.034, .021, .021), tail=(6, .50, .026, .042, .052, .054, .048, .034, .05), voxel=.0086, triangles=10500, neck=.95, waist=.022, cheeks=.046, feet=(1.25, 2.1), brow=.24, fine=True)
    brown, gray, cream, dark = "a07c5e", "857870", "f3e7d2", "5a4840"
    # The skin between wrist and ankle, drawn as it is in a glide. See _pose_mammal.
    for side, s in SIDES:
        m.model.joint("sail_" + side, "waist", (s * .040, .185, .02))

    def coat(p, n, own, t):
        c = blend(brown, gray, .45 + fur(p, .11, .40))
        c = blend(c, cream, smooth(.56, .70, m.under(p, n, own)) * (1 - m.share(own, "tail_")))
        # A dark seam where the loose skin folds along its side.
        c = blend(c, dark, .75 * (1 - smooth(.035, .075, abs(m.under(p, n, own) - .50))) * smooth(-.09, -.05, p.z) * smooth(.14, .09, p.z) * (1 - m.share(own, "tail_", "head")))
        c = blend(c, blend(gray, dark, .35), .8 * m.share(own, "tail_"))
        q = p - m.head
        h = m.share(own, "head")
        c = blend(c, cream, h * smooth(-.018, -.036, q.y + .12 * (q.z + .1)))
        ring = sqrt(((q.z + .038) / .046) ** 2 + ((q.y - .020) / .043) ** 2)
        return blend(c, dark, .75 * h * (1 - smooth(.85, 1.12, ring)) * smooth(.03, .06, abs(q.x)))
    m.cover(coat)
    start = m.tail_at[0].z
    # A tail as flat as a feather.
    m.model.fuzz(lambda p, n: p.z > start + .04 and abs(n.x) > .35 and m.model.skin(p).get("hips", 0) < .3, .060, .0085, lambda p, t: blend("7d6c62", "a9988a", t), .0120, (0, 0, 1.1))
    m.ears(.062, .064, .012, .036, .058, "9a7d66", "e0b8a2", lean=.45, back=.06)
    m.eyes(.92, .22, .0330, "1d1416", .97, z=-.022)
    m.nose((.0115, .009, .0085), "c08a80", .3)
    m.whiskers(.12, "5d4b42", spread=.42, thick=.0015)
    m.claws(("wrist_", "foot_"), .023, "4b3a35", long=.7)
    # The sail: a square of skin, wide as the arms can reach.
    for side, s in SIDES:
        root = m.model.at("sail_" + side)
        rings = []
        for i in range(17):
            u = i / 16
            z = -.150 + .330 * u
            reach = .222 - .070 * sin(pi * u) - .030 * abs(2 * u - 1) ** 8
            ring = []
            for j in range(24):
                a = tau * j / 24
                x = .5 - .5 * cos(a)
                y = (.0045 + .012 * sin(pi * x)) * (1 if sin(a) > 0 else -1) * abs(sin(a)) ** .5 + .036 * sin(pi * x) * sin(pi * u)
                # Front and back edges curve inward between the paws.
                bow = .022 * sin(pi * x) * (2 * u - 1)
                ring.append((Vector((root.x + s * reach * x, root.y + y, z - bow)), blend(blend(brown, gray, .5), dark, .8 * smooth(.84, .97, x)) if sin(a) >= 0 else blend(cream, dark, .5 * smooth(.9, 1, x))))
            rings.append(ring)
        m.model.surface(rings, "sail_" + side)
    m.model.save()


def marten():
    m = Mammal("marten", hips=(.480, .420), chest=(.450, -.270), rump=.200, belly=.180, ribs=.185, head=(.690, -.590), skull=(.172, .148, .175),
               muzzle=(.120, .080, .066, .030), legs=(.100, .054, .060), arms=(.070, .050, .056), tail=(7, .86, .055, .090, .112, .118, .110, .086, .030, -.10), voxel=.0205, triangles=11500, neck=.90, waist=.055, cheeks=.085, feet=(1.4, 1.6), brow=.26)
    brown, dark, orange, pale = "8d5d3c", "4a332b", "e6a557", "d9b98f"

    def coat(p, n, own, t):
        c = blend(brown, "6b4531", .40 * smooth(.2, 1, n.y) + fur(p, .20, .40))
        # Darker down the legs and the tail.
        c = blend(c, dark, .9 * m.share(own, "elbow", "wrist", "knee", "hock", "foot") * smooth(.32, .18, p.y))
        c = blend(c, dark, m.share(own, "tail_") * smooth(.05, .55, (p.z - m.tail_at[0].z)))
        # Its throat glows orange.
        bib = smooth(.1, .55, -n.y - .55 * n.z) * m.share(own, "neck", "chest", "head") * smooth(-.24, -.33, p.z) * smooth(.22, .30, p.y)
        c = blend(c, orange, .96 * bib)
        q = p - m.head
        h = smooth(.35, .75, m.share(own, "head"))
        f = blend(pale, brown, smooth(.12, -.04, q.z) * .55 + .25 * smooth(.04, .12, q.y))
        f = blend(f, dark, .75 * (1 - smooth(.016, .030, abs(abs(q.x) - .040 - .16 * (q.y - .04)))) * smooth(.02, .06, q.y) * smooth(-.02, -.09, q.z))
        f = blend(f, pale, .7 * smooth(-.03, -.07, q.y))
        return blend(c, f, h * (1 - bib))
    m.cover(coat)
    start = m.tail_at[0].z
    m.model.fuzz(lambda p, n: p.z > start + .12 and m.model.skin(p).get("hips", 0) < .3, .075, .0125, lambda p, t: blend("5a3e31", "7d5a45", t) if p.z < start + .5 else blend(dark, "6b4c3c", t), .030, (0, 0, 1.0))
    m.ears(.112, .108, .040, .068, .110, lambda t: blend("6b4835", "f1dfc2", smooth(.55, .75, t)), "d3ae8d", lean=.42, back=.05, point=.18)
    m.eyes(.70, .20, .033, "2a1a18", .92, z=-.05)
    m.nose((.034, .026, .025), "35282b", .35)
    m.whiskers(.16, "d8cbb8", spread=.45, thick=.0026)
    m.smile("5b3f33", .82, .5)
    m.claws(("wrist_", "foot_"), .058, "e0cfb4", long=.6)
    m.model.save()


# --- Beetles and a bumblebee ----------------------------------------------------------------------

def snail_eater():
    """A ground beetle with a head slim enough for the door of a snail shell."""
    L, W, H = .290, .124, .092
    b = Bug("snail_eater", length=L, width=W, height=H, clear=.036, feet=((.118, -.160), (.148, .010), (.136, .165)), thick=.0064, hips=[-.17, -.02, .13], head=(.036 + H * .46, -L * .43))
    black, violet, copper = "332d3a", "6a4d86", "9c5a6a"
    floor = .036 + H * .26

    def case(u, a):
        c = blend(black, violet, .62 * smooth(.50, .0, abs(a - .42)))
        c = blend(c, copper, .75 * smooth(.80, .95, a))
        # Rows of fine pits.
        return blend(c, "221d28", .65 * smooth(.60, .97, abs(sin(a * 22))) * smooth(.05, .15, u) * (.75 + .25 * sin(u * 120)))
    for side, s in SIDES:
        b.dome("case_" + side, -L * .10, L * .52, W * .5, floor, .036 + H, case, square=2.1, split=s, rows=46, around=72, peak=.52)
    b.dome("body", -L * .14, L * .50, W * .44, floor, .036 + H * .88, lambda u, a: tone(black), square=2.2, belly=.42)
    m = b.model
    b.dome("body", -L * .30, -L * .06, W * .235, floor + .006, .036 + H * .74, lambda u, a: blend(black, violet, .65 * smooth(.40, .0, abs(a - .34))), square=2.4, peak=.42, rows=30)
    # A long narrow head, with jaws like tweezers.
    b.dome("head", -L * .52, -L * .27, W * .125, floor + .010, .036 + H * .66, lambda u, a: blend(black, violet, .4 * smooth(.4, .0, abs(a - .3))), square=2.6, belly=.7)
    for s in (-1, 1):
        root = Vector((s * W * .070, floor + .016, -L * .50))
        m.tube("head", [root, root + Vector((s * .008, .001, -.020)), root + Vector((-s * .006, .000, -.040))], [.0062, .0048, .0010], black, 8, .7)
        m.orb("head", Vector((s * W * .125, floor + .024, -L * .425)), (.0062, .0072, .0076), lambda out: blend("241e28", "ffffff", .75 * smooth(.90, .97, out.dot(Vector((-.35, .75, -.5)).normalized()))), n=14)
    b.legs(black, thigh=1.4, spines=2)
    b.feelers(((0, 0, -.018), (.036, .022, -.044), (.074, .020, -.080), (.108, .006, -.100)), (.0034, .0028, .0025, .0014), "4b3a42")
    m.save()


def june_beetle():
    L, W, H = .270, .138, .112
    b = Bug("june_beetle", length=L, width=W, height=H, clear=.024, feet=((.098, -.128), (.118, .008), (.106, .122)), thick=.0062, hips=[-.24, .0, .18])
    brown, dark, white, chest = "8d6142", "5b3d30", "f5ecda", "6b4a38"
    floor = .024 + H * .24

    def case(u, a):
        c = blend(brown, "b0815a", .40 * smooth(.45, .0, abs(a - .42)))
        # Ten white lines: a short one and three long ones on each case, and one on its seam.
        for at, wide, start in ((.0, .020, .0), (.20, .036, .05), (.44, .042, .03), (.68, .036, .06)):
            c = blend(c, white, .96 * (1 - smooth(wide * .8, wide * 1.35, abs(a - at))) * smooth(start, start + .04, u) * smooth(.93, .88, u))
        return blend(c, white, .96 * (1 - smooth(.022, .038, abs(a - .32))) * smooth(.05, .08, u) * smooth(.30, .26, u))
    for side, s in SIDES:
        b.dome("case_" + side, -L * .17, L * .46, W * .5, floor, .024 + H, case, square=2.7, split=s, rows=52, around=84, peak=.46)
    b.dome("body", -L * .20, L * .51, W * .45, floor, .024 + H * .88, lambda u, a: blend(chest, "c9ab88", .6 * smooth(.55, .9, a)), square=2.5, belly=.44)

    def shield(u, a):
        c = blend(chest, "8a6450", .5 * smooth(.45, .0, abs(a - .35)))
        for at in (.02, .30, .62):
            c = blend(c, white, .95 * (1 - smooth(.034, .058, abs(a - at - .06 * u))) * smooth(.06, .16, u))
        return c
    b.dome("body", -L * .40, -L * .11, W * .46, floor, .024 + H * .92, shield, square=2.5, peak=.70, rows=38, around=64)
    b.dome("head", -L * .53, -L * .33, W * .25, floor + .002, .024 + H * .62, lambda u, a: blend(chest, white, .9 * (1 - smooth(.05, .09, abs(a - .30)))), square=3.4)
    m = b.model
    b.eye(W * .235, H * .06, .000, (.0090, .0098, .0100))
    # A fringe of pale wool under the chest.
    for s in (-1, 1):
        for k in range(16):
            z = -L * (.37 - .021 * k)
            a = Vector((s * W * (.36 + .06 * sin(k * .2)), floor - .002 - .003 * (k % 2), z))
            m.tube("body", [a, a + Vector((s * .004, -.010, .003)), a + Vector((s * .003, -.019, .008))], [.0042, .0032, .0006], "e2c9a2", 6)
    b.membranes(L * .66, W * .44)
    b.legs("6b4636", dark, thigh=1.6, spines=2)
    # His feelers end in a great fan of leaves.
    for side, s in SIDES:
        root = m.at("feeler_" + side)
        elbow = root + Vector((s * .024, .010, -.014))
        m.tube("feeler_" + side, [root, elbow], [.0036, .0032], "7d5a42", 7)
        for k in range(6):
            f = (k - 2.5) / 2.5
            way = Vector((s * (.72 + .10 * f), .34 * f + .10, -.70)).normalized()
            m.tube("feeler_" + side, [elbow, elbow + way * .034, elbow + way * (.068 - .006 * abs(f))], [.0030, .0075, .0035], blend("a5714a", "c08a5c", .5 + .5 * f), 10, .28, side=(0, 1, 0))
    m.save()


def golden_buprestid():
    L, W, H = .220, .088, .062
    b = Bug("golden_buprestid", length=L, width=W, height=H, clear=.016, feet=((.068, -.090), (.080, .000), (.070, .078)), thick=.0046, hips=[-.24, -.02, .16])
    green, gold, copper, blue = "3fa36a", "c9cf5a", "d0703c", "2f7f86"
    floor = .016 + H * .26

    def case(u, a):
        # Bright ridges with deep blue-green valleys, and copper all along the edge.
        ridge = .5 + .5 * cos(a * tau * 3.6)
        c = blend(blend(green, blue, .55 * (1 - ridge)), gold, .55 * smooth(.6, 1, ridge) * smooth(.75, .2, u))
        c = blend(c, copper, .95 * smooth(.80, .90, a))
        return blend(c, copper, .9 * (1 - smooth(.035, .075, a)))
    for side, s in SIDES:
        b.dome("case_" + side, -L * .18, L * .53, W * .5, floor, .016 + H, case, square=1.75, split=s, rows=52, around=84, peak=.30)
    b.dome("body", -L * .20, L * .50, W * .44, floor, .016 + H * .86, lambda u, a: blend(copper, gold, .4), square=1.8, belly=.48, peak=.32)
    b.dome("body", -L * .42, -L * .13, W * .475, floor, .016 + H * .93, lambda u, a: blend(blend(green, gold, .65 * smooth(.40, .0, abs(a - .34))), copper, .9 * smooth(.66, .82, a)), square=2.7, peak=.80, rows=34, around=56)
    b.dome("head", -L * .51, -L * .34, W * .37, floor + .001, .016 + H * .78, lambda u, a: blend(green, gold, .6 * smooth(.5, .1, a)), square=2.6, belly=.6)
    b.eye(W * .335, H * .20, -L * -.045, (.0078, .0105, .0105), "3a2a26")
    b.membranes(L * .68, W * .40)
    b.legs(blend(green, copper, .35), "4b5a3c", thigh=1.5)
    b.feelers(((0, 0, 0), (.014, .008, -.014), (.030, .006, -.022)), (.0024, .0022, .0016), "4b5a3c")
    b.model.save()


def bumble_queen():
    black, yellow = "36303a", "ecc44e"
    y = .070

    def ring(z):
        """The color of her coat at a place along her body."""
        if z < -.040:
            return blend(yellow, black, smooth(-.048, -.041, z))
        # One yellow band near the end of a black body.
        return blend(black, yellow, smooth(.070, .076, z) * smooth(.100, .094, z))
    clear = lambda t, v: blend("dfd3bf", "7d6552", .80 * smooth(.86, .98, abs(sin(v * 4 + t * 2.6))) + .35 * smooth(.9, 1, abs(v)))

    def coat(m):
        m.fuzz(lambda p, n: p.y > y - .034, .0115, .0021, lambda p, t: blend(tone(ring(p.z), .82), ring(p.z), t), .0052, (0, .05, .8))
    b = Flier("bumble_queen", length=.200, thick=.0420, clear=y, body=lambda t, n, p: ring(p.z), head=.84, eye=.80, after=coat, shape=[
        ("body", (0, y + .004, -.034), .0450, (1.04, 1, .95)), ("body", (0, y - .002, .000), .0300, (1, 1, 1)),
        ("tail", (0, y - .004, .040), .0460, (1.04, .96, 1.0)), ("tail", (0, y - .010, .072), .0420, (1.02, .94, 1.0)), ("tail", (0, y - .018, .102), .0260, (1, .92, 1.0))], wings=[
        (-.034, .170, -.12, lambda t: leaf(t, .10, .22, .62, .2), clear, clear), (-.004, .115, -.46, lambda t: leaf(t, .12, .24, .55, .2), clear, clear)])
    b.legs(black, .0078)
    b.feelers(.052, .0040, black, spread=.8)
    b.model.save()


ALL = [bald_eagle, saw_whet_owl, spotted_owl, red_breasted_sapsucker, pileated_woodpecker, varied_thrush, dipper, pacific_wren,
       douglas_squirrel, townsends_chipmunk, townsends_mole, mountain_beaver, flying_squirrel, marten,
       snail_eater, june_beetle, golden_buprestid, bumble_queen]
