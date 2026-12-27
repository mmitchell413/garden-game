"""The animals of Alpine Ledge. See critter.py, and the files for birds, mammals and bugs, whose
builds they share. Three of them have a second coat for the winter."""
from critter import (Creature, Vector, atan2, blend, cos, dabs, pi, sin, smooth, sqrt, tau, tone)
from fauna_birds import Bird, songbird, woodpecker
from fauna_bugs import SIDES, Bug, Flier, grasshopper, ladybug, leaf
from fauna_cold import salamander
from fauna_mammals import Mammal, fur
from fauna_seaside import brows, owl, shrew


# --- Birds ----------------------------------------------------------------------------------------

def golden_eagle():
    b = Bird("golden_eagle", height=1.95, tilt=60, length=1.22, girth=.350, head=(1.62, -.46), skull=(.205, .195, .255),
             tail=(.66, .42, 7), wing=(2.60, .98, 7, .94), legs=.27, voxel=.027, triangles=11000, thighs=.46)
    brown, dark, edge, gold = "654939", "43322d", "93735a", "cf9a58"

    def coat(p, n, own):
        u, a = b.where(p)
        across = atan2(p.x, (p - b.middle).dot(b.back)) / tau
        c = blend(brown, dark, .60 * dabs(across, u, 13, 11, .40, .30))
        c = blend(c, edge, .45 * dabs(across + .04, u + .045, 13, 11, .36, .12))
        c = blend(c, blend(edge, brown, .4), .8 * (own.get("leg_l", 0) + own.get("leg_r", 0)))
        # Gold needles of feathers lie over its crown and the back of its neck.
        q = p - b.head
        hood = own.get("head", 0) + own.get("neck", 0) + .3 * smooth(.28, .40, u)
        mane = blend(gold, "8a6040", .65 * dabs(across, p.y * 1.0 - p.z * .4, 20, 9, .18, .58))
        mane = blend(mane, brown, .8 * smooth(-.03, -.10, q.y) * smooth(.10, -.04, q.z))
        return blend(c, mane, smooth(.35, .65, hood) * smooth(.80, .55, a))
    b.cover(coat)

    def wing(t, c):
        col = blend(brown, dark, .5 * dabs(c, t, 4, 10, .42, .36))
        col = blend(col, edge, .75 * dabs(c, t + .045, 4, 10, .40, .13) * smooth(.62, .5, t))
        col = blend(col, "a98564", .40 * (1 - smooth(.08, .16, abs(t - .30))) * smooth(.3, .7, c))
        return blend(col, dark, .8 * smooth(.54, .70, t))
    b.folded(wing, 1.30)
    b.fan(lambda k, t, u: blend(blend("8d7768", dark, .5 * smooth(.2, .8, sin(t * 20))), dark, .85 * smooth(.76, .86, t)))
    b.open(lambda t, c: blend(blend(blend(brown, edge, .5 * (1 - smooth(.10, .22, abs(c - .34)))), dark, .4 * (.5 + .5 * sin(c * 40))), dark, max(.7 * smooth(.48, .62, c), .8 * smooth(.76, .95, t))),
           lambda t, c: blend(blend(brown, "8d7768", .55 * smooth(.42, .55, c)), dark, max(.45 * smooth(.3, .9, sin(t * 58)) * smooth(.45, .55, c), .85 * smooth(.92, .98, c), .8 * smooth(.80, .97, t))))
    b.eyes(.84, .032, .044, "c98a3c", .52, depth=.58, z=-.05)
    b.bill(.098, .088, "6f6a70", hook=.115, tip="35303a", y=-.018, cere="e9bd4a", wide=.66)
    brows(b, "7a5439", .026, .066)
    b.feet("e9bd4a", claw="37313a", reach=.20, thick=.029)
    b.model.save()


def bearded_vulture():
    b = Bird("bearded_vulture", height=2.1, tilt=50, length=1.30, girth=.345, head=(1.68, -.64), skull=(.190, .180, .245),
             tail=(.92, .44, 7), wing=(2.95, .92, 7, 1.02), legs=.29, voxel=.028, triangles=11000, thighs=.52)
    rust, cream, slate, dark, black = "d58b4e", "f3dcb8", "5d5a62", "3c3940", "26232a"

    def coat(p, n, own):
        u, a = b.where(p)
        across = atan2(p.x, (p - b.middle).dot(b.back)) / tau
        front = smooth(.34, .52, a)
        back = blend(slate, dark, .6 * dabs(across, u, 13, 10, .40, .34))
        back = blend(back, cream, .85 * dabs(across, u, 17, 11, .07, .52))
        # Mud baths dye its white feathers this warm rust.
        belly = blend(blend(cream, rust, .55 + .4 * smooth(-.35, .30, u)), "a9612f", .35 * dabs(across, u, 15, 8, .22, .55))
        c = blend(back, belly, max(front, smooth(.30, .40, u)))
        c = blend(c, blend(cream, rust, .4 + .2 * sin(p.y * 40)), .9 * (own.get("leg_l", 0) + own.get("leg_r", 0)))
        q = p - b.head
        h = smooth(.35, .70, own.get("head", 0) + .3 * own.get("neck", 0))
        f = blend(cream, rust, .35 * smooth(-.02, -.12, q.y) + .3 * smooth(.02, .15, q.z))
        # A black mask runs from the crown through the eye to the beard.
        side = smooth(.035, .07, abs(q.x))
        mask = (1 - smooth(.020, .036, abs(q.y - .028 - .12 * max(0, q.z + .05)))) * smooth(.10, .04, q.z) * side
        f = blend(f, black, .95 * max(mask, smooth(-.17, -.20, q.z) * smooth(.075, .05, q.y)))
        return blend(c, f, h)
    b.cover(coat)

    def wing(t, c):
        col = blend(slate, dark, .6 * dabs(c, t, 4, 10, .42, .36))
        col = blend(col, cream, .9 * dabs(c, t, 5.4, 11, .06, .50) * smooth(.55, .42, t))
        return blend(col, black, .6 * smooth(.50, .70, t))
    b.folded(wing, 1.55)
    b.fan(lambda k, t, u: blend(blend(slate, dark, .5), cream, .7 * (1 - smooth(.04, .10, abs(u)))), inside=-.42)
    b.open(lambda t, c: blend(blend(slate, dark, .4 + .3 * sin(c * 36)), cream, .75 * (1 - smooth(.10, .25, abs((t * 24) % 1 - .5))) * smooth(.62, .5, c)),
           lambda t, c: blend(blend("9a918c", rust, .30 * smooth(.35, .1, c)), dark, max(.9 * smooth(.40, .30, c), .5 * smooth(.6, .9, c), .5 * smooth(.85, .98, t))), sweep=.16)
    b.eyes(.90, .034, .038, "f0d9a0", .42, depth=.55, z=-.055)
    # A ring of bare red skin round the eye.
    for s in (-1, 1):
        at, look = b.model.seat((s * sin(.90), 0, -cos(.90)), b.head + Vector((0, .034, -.055)), .013)
        side = look.cross(Vector((0, 1, 0))).normalized()
        over = side.cross(look)
        b.model.tube("head", [at + (side * cos(a) + over * sin(a)) * .041 + look * .008 for a in (tau * i / 18 for i in range(19))], [.0085] * 19, "c8392c", 6)
    b.bill(.142, .078, "8a8078", hook=.110, tip="46404a", y=-.022, wide=.62)
    # The beard: stiff bristles that hang under the bill.
    for i in range(16):
        s = (i % 4 - 1.5) / 1.5
        root = b.head + Vector((s * .032, -.055 - .006 * (i // 4), -.225 - .022 * (i // 4)))
        b.model.tube("head", [root, root + Vector((s * .010, -.055, -.022)), root + Vector((s * .016, -.125 + .012 * abs(s), -.018))], [.0095, .0075, .0010], black, 6)
    b.feet("8c867f", claw="37313a", reach=.18, thick=.027)
    b.model.save()


def pygmy_owl():
    brown, dark, white = "80604c", "533e35", "f5ecdd"

    def coat(u, a, across, legs, h, d, turn, q):
        front = smooth(.44, .56, a)
        back = blend(brown, white, .85 * dabs(across, u, 13, 9, .15, .18))
        belly = blend(white, dark, .90 * dabs(across, u, 17, 6, .13, .60))
        belly = blend(belly, blend(brown, white, .3), .8 * smooth(.62, .54, a) * smooth(-.1, .1, u))
        c = blend(blend(back, belly, front), white, .6 * legs)
        c = blend(c, brown, .7 * front * (1 - smooth(.04, .07, abs(u - .30))))
        if h > .3:
            crown = blend(brown, white, .85 * dabs(q.x * 3.6, q.z * 2.4 + q.y * 1.6, 9, 7, .15, .20))
            c = blend(c, crown, smooth(.3, .6, h))
            if q.z < -.02:
                # Rings of dots round each eye, white brows and a white mustache.
                plate = blend(blend(brown, white, .35), white, .85 * smooth(.3, .8, sin(d * 24)) * smooth(-.2, .4, sin(turn * 15)))
                c = blend(c, plate, 1 - smooth(.90, 1.02, d))
                vee = abs(q.y - .030 - .70 * (abs(q.x) - .02))
                c = blend(c, white, .95 * (1 - smooth(.008, .017, vee)) * smooth(.085, .065, abs(q.x)))
                c = blend(c, white, .95 * (1 - smooth(.011, .020, abs(abs(q.x) - .022 - .4 * max(0, -.02 - q.y)))) * smooth(-.004, -.018, q.y) * smooth(-.075, -.05, q.y))
            else:
                # Two dark spots with a pale rim look like eyes at the back of its head.
                e = sqrt((abs(q.x) - .048) ** 2 + (q.y - .008) ** 2) / .026
                c = blend(c, white, .9 * (1 - smooth(1.35, 1.65, e)) * smooth(.04, .08, q.z))
                c = blend(c, "2f2523", (1 - smooth(.85, 1.05, e)) * smooth(.04, .08, q.z))
        return c

    def fold(t, c):
        col = blend(brown, white, .85 * dabs(c, t, 4.0, 8, .16, .20))
        return blend(col, white, .7 * smooth(.55, .68, t) * smooth(.55, .95, sin(t * 50)))
    owl("pygmy_owl", height=.60, tilt=66, length=.40, girth=.138, head=(.470, -.075), skull=(.126, .108, .116), tail=(.22, .105, 5), wing=(.62, .27, 6, .21), legs=.055, voxel=.0110, face=(.054, -.002, .066), dish=.006,
        coat=coat, fold=fold, fan=lambda k, t, u: blend(dark, white, .9 * smooth(.80, .97, sin(t * 26))),
        top=lambda t, c: blend(brown, white, .7 * dabs(t, c, 10, 7, .2, .2)), under=lambda t, c: blend(white, brown, .6 * smooth(.3, .9, sin(c * 20)) * smooth(.3, .5, c)),
        iris="f2cb45", eye=.029, pupil=.44, bill=(.022, .020, "d9c26a", .028, None, -.016), feet=("e0cfb2", .062, .0110), tuck=(-.48, .20), thighs=.38, lift=.004)


def alpine_chough():
    black, blue, yellow, red = "2d2a33", "4c4e62", "ecc244", "d64a34"

    def coat(q, u, a, across, head):
        c = blend(black, blue, .55 * dabs(across, u, 12, 9, .40, .28) + .10)
        return blend(c, blend(black, blue, .35 * dabs(q.x * 5, q.y * 4 + q.z * 3, 5, 5, .2, .5)), head)
    songbird("alpine_chough", 1.55, coat, lambda t, c: blend(blend(black, blue, .60 * dabs(c, t, 3.4, 7, .40, .34)), "201d25", .6 * smooth(.55, .7, t)), lambda j, t, u: blend(black, blue, .4 * abs(u)),
             lambda t, c: blend(black, blue, .35 * (.5 + .5 * sin(c * 34))), lambda t, c: blend("3a3740", "55525e", smooth(.42, .6, c)), .078, .0215, bill_color=yellow, claws=red, fan=(.40, .19, 7), legs=.105, hook=.022,
             tilt=38, wing_size=(.86, .36, 6, .30), eye=.021)


def ptarmigan(name, winter):
    white, gray, dark, buff, red = "fbf7ef", "a79c8f", "4b4340", "c9ad84", "cf4334"

    def coat(q, u, a, across, head):
        summer = blend(gray, dark, .70 * dabs(across, u, 21, 17, .42, .20))
        summer = blend(summer, buff, .55 * dabs(across + .03, u + .02, 21, 17, .30, .16))
        c = blend(summer, white, max(smooth(.62, .74, a), smooth(-.36, -.44, u) * smooth(.4, .6, a)))
        h = blend(blend(gray, dark, .65 * dabs(q.x * 6, q.y * 6 + q.z * 5, 6, 6, .32, .24)), buff, .30)
        if winter:
            c = blend(white, "dfe1e6", .45 * dabs(across, u, 13, 9, .40, .30))
            # A black line from the bill through the eye.
            h = blend(tone(white), dark, .96 * (1 - smooth(.010, .017, abs(q.y - .012))) * smooth(-.004, -.02, q.z) * smooth(.03, .05, abs(q.x)))
        return blend(blend(c, h, head), red, .96 * head * (1 - smooth(.75, 1.05, sqrt(((q.z + .030) / .036) ** 2 + ((q.y - .062) / .014) ** 2))) * smooth(.03, .05, abs(q.x)))

    def wing(t, c):
        if winter:
            return blend(white, "d9dce3", .5 * dabs(c, t, 3.4, 7, .40, .32))
        col = blend(blend(gray, dark, .70 * dabs(c, t, 5, 13, .42, .20)), buff, .5 * dabs(c + .1, t + .02, 5, 13, .3, .15))
        return blend(col, white, .95 * max(smooth(.50, .62, t) * smooth(.55, .3, c), smooth(.16, .05, c) * smooth(.25, .4, t)))
    keep = Creature.save

    def booted(self):
        # Feathers right down over its toes, like snow boots.
        for side in "lr":
            foot = self.at("foot_" + side)
            for i in range(3):
                self.orb("leg_" + side, foot + Vector((0, .030 + .034 * i, .004)), (.026 + .004 * i, .028, .028 + .004 * i), white, n=12)
            for turn in (-.42, 0, .42):
                way = Vector((sin(turn), 0, -cos(turn)))
                for k in range(3):
                    self.orb("foot_" + side, foot + way * (.022 + .026 * k) + Vector((0, .016, 0)), (.0195 - .002 * k, .016, .021), white, n=10)
        keep(self)
    Creature.save = booted
    try:
        songbird(name, 1.55, coat, wing, lambda j, t, u: blend(white if j < 1 else "39333a", white, smooth(.92, .97, t)), lambda t, c: tone(white), lambda t, c: blend(white, "e3e3e8", smooth(.4, .6, c)), .024, .026,
                 bill_color="37323a", claws="efe6d8", girth=.205, head=(.500, -.205), skull=(.098, .096, .108), fan=(.22, .17, 8), legs=.060, hook=.020, tilt=26, eye=.0215, wing_size=(.66, .33, 5, .20), tuck=(-.44, .16))
    finally:
        Creature.save = keep


def ptarmigan_bird():
    ptarmigan("ptarmigan_bird", False)


def ptarmigan_bird_winter():
    ptarmigan("ptarmigan_bird_winter", True)


def wallcreeper():
    gray, pale, black, crimson, white = "a4a5ae", "cdcbcd", "37343c", "c43450", "f6f0e8"

    def coat(q, u, a, across, head):
        c = blend(blend(gray, "8f909b", .5 * dabs(across, u, 11, 8, .40, .32)), "5b5963", .75 * smooth(.45, .62, a))
        h = blend(blend(gray, pale, .15), black, smooth(-.018, -.034, q.y + .10 * (q.z + .05)))
        return blend(blend(c, black, .85 * smooth(.66, .78, a) * smooth(.12, .24, u)), h, head)

    def wing(t, c):
        # A crimson shoulder, and black fingers with a white edge.
        col = blend(gray, crimson, .97 * smooth(.42, .30, c) * smooth(.06, .14, t) * smooth(.72, .62, t) + .9 * (1 - smooth(.10, .16, abs(t - .28))) * smooth(.80, .66, c))
        col = blend(col, black, smooth(.56, .64, t) * smooth(.14, .24, c))
        return blend(col, white, .9 * smooth(.95, .98, t))
    songbird("wallcreeper", 1.05, coat, wing, lambda j, t, u: blend(black, white, smooth(.84, .90, t)),
             lambda t, c: blend(blend(gray, crimson, smooth(.10, .20, c) * smooth(.10, .2, t)), blend(black, white, 1 - smooth(.045, .06, min(sqrt(((t - v) / 1.3) ** 2 + ((c - w) / 1.5) ** 2) for v, w in ((.62, .62), (.74, .62), (.86, .66), (.70, .82))))), smooth(.44, .52, c)),
             lambda t, c: blend(blend("77747d", crimson, .8 * smooth(.40, .25, c)), black, smooth(.44, .52, c)), .135, .0135, bill_color="37323a", claws="3b373d", girth=.142, head=(.525, -.170), skull=(.100, .098, .112), fan=(.20, .16, 6), hook=.030,
             eye=.020, climbs=True, wing_size=(.78, .40, 5, .26), legs=.075, tilt=66)


def three_toed_woodpecker():
    black, white, yellow = "322e35", "f4ede1", "e7bd42"
    k = .96

    def coat(b, p, n, own):
        u, a = b.where(p)
        across = atan2(p.x, (p - b.middle).dot(b.back)) / tau
        front = smooth(.46, .58, a)
        # A broad white stripe down the back, crossed by broken bars.
        back = blend(black, blend(white, black, .5 * smooth(.6, .95, sin(u * 40))), .96 * smooth(.115, .085, abs(across)))
        belly = blend(white, black, .82 * smooth(.35, .8, sin(u * 44 + 2 * sin(across * 40))) * smooth(.78, .62, a))
        c = blend(back, belly, front)
        h = own.get("head", 0) + .6 * own.get("neck", 0)
        q = (p - b.head) / k
        side = smooth(.030, .048, abs(q.x))
        face = tone(black)
        face = blend(face, white, .96 * (1 - smooth(.007, .013, abs(q.y - .044 + .16 * max(0, q.z)))) * side * smooth(-.035, -.005, q.z))
        face = blend(face, white, .96 * (1 - smooth(.012, .019, abs(q.y + .022 + .30 * max(0, q.z)))) * side)
        face = blend(face, white, .96 * smooth(-.062, -.072, q.y) * smooth(.02, -.02, q.z))
        # He wears yellow where other woodpeckers wear red.
        face = blend(face, blend(yellow, white, .4 * dabs(q.x * 6, q.z * 5, 6, 6, .15, .5)), smooth(.056, .070, q.y - .10 * q.z) * smooth(.055, .03, q.z))
        return blend(c, face, smooth(.3, .6, h))

    def wing(t, c):
        return blend(blend(black, "4f4a53", .45 * dabs(c, t, 3.6, 8, .4, .3)), white, .95 * dabs(c, t, 4.4, 13, .24, .20) * smooth(.40, .50, t))
    woodpecker("three_toed_woodpecker", k, coat, wing, lambda j, t, u: blend(black, white, (.92 if j >= 1.5 else 0) * smooth(.40, .48, t) * smooth(-.4, .2, sin(t * 24))),
               lambda t, c: blend(black, white, .9 * dabs(t, c, 12, 7, .22, .2) * smooth(.36, .46, c)), lambda t, c: blend("8f8a8c", white, .5 + .5 * dabs(t, c, 11, 5, .3, .25)), .100, "a9a5a8")


def grey_wagtail():
    gray, yellow, white, black = "8d939e", "eed14e", "f7f1e6", "39353d"

    def coat(q, u, a, across, head):
        c = blend(blend(gray, "7a808c", .4 * dabs(across, u, 10, 8, .4, .3)), yellow, max(smooth(.48, .58, a), smooth(-.32, -.40, u)))
        h = blend(gray, white, (1 - smooth(.005, .010, abs(q.y - .046 + .12 * max(0, q.z)))) * smooth(-.09, -.06, q.z) * smooth(.08, .04, q.z))
        bib = smooth(-.020, -.034, q.y + .16 * (q.z + .05))
        h = blend(h, white, (1 - smooth(.006, .012, abs(q.y + .020 + .16 * (q.z + .05)))) * smooth(.03, .05, abs(q.x)))
        return blend(c, blend(h, black, bib * smooth(.115, .08, sqrt(q.x ** 2 + (q.z + .07) ** 2))), head)
    songbird("grey_wagtail", .98, coat, lambda t, c: blend(blend(gray, black, smooth(.24, .36, t)), white, .9 * smooth(.12, .03, c) * smooth(.35, .5, t)), lambda j, t, u: tone(white if j > 2.2 else black),
             lambda t, c: blend(blend(gray, black, smooth(.3, .42, c)), white, .85 * (1 - smooth(.03, .06, abs(c - .5))) * smooth(.7, .6, t)), lambda t, c: blend(white, "8f8c92", smooth(.4, .6, c)),
             .052, .0155, bill_color="38333b", claws="b98a72", girth=.128, head=(.500, -.200), skull=(.098, .094, .108), fan=(.56, .13, 7), legs=.100, tilt=26, eye=.0205)


def nutcracker():
    brown, white, dark = "6b4b3b", "f6ecdb", "3f302d"

    def coat(q, u, a, across, head):
        # White drops all over a chocolate coat, and a plain dark cap.
        c = blend(blend(brown, dark, .3 * dabs(across, u, 9, 7, .4, .4)), white, .92 * dabs(across, u, 19, 11, .20 + .08 * smooth(.4, .7, a), .36))
        c = blend(c, white, smooth(-.38, -.46, u) * smooth(.45, .6, a))
        h = blend(blend(brown, white, .85 * dabs(q.x * 5.5, q.y * 5 + q.z * 2.4, 6, 6, .17, .45)), dark, smooth(.040, .058, q.y - .12 * q.z))
        return blend(c, h, head)
    songbird("nutcracker", 1.52, coat, lambda t, c: blend(blend(dark, "5b5a68", .4 * dabs(c, t, 3.4, 8, .4, .3)), white, .9 * dabs(c, t, 5, 11, .16, .28) * smooth(.36, .24, t)), lambda j, t, u: blend(dark, white, smooth(.80, .86, t) * (1 if j > .8 else .3)),
             lambda t, c: blend(dark, "5b5a68", .4 * (.5 + .5 * sin(c * 30))), lambda t, c: blend("5e5560", "3b353c", smooth(.4, .6, c)), .112, .0225, bill_color="332e35", claws="3b353a", fan=(.32, .17, 6), legs=.095, tilt=40, eye=.0225)


# --- Mammals --------------------------------------------------------------------------------------

def marmot():
    m = Mammal("marmot", hips=(.41, .35), chest=(.375, -.210), rump=.355, belly=.365, ribs=.300, head=(.560, -.530), skull=(.195, .170, .205),
               muzzle=(.095, .122, .104, .020), legs=(.122, .080, .082), tail=(4, .42, .066, .080, .080, .070, .022, -.20), voxel=.0245, triangles=11000, neck=1.0, waist=.04, cheeks=.112, feet=(1.35, 1.6), stance=.66, brow=.26)
    tan, gray, dark, cream, rust = "b08e68", "8b7f78", "463a37", "e7d3b0", "c4905a"

    def coat(p, n, own, t):
        c = blend(tan, gray, .55 * smooth(.45, 1.1, t) * smooth(-.2, .4, n.y) + .10)
        c = blend(c, "77624d", .35 * smooth(.3, 1, n.y) + fur(p, .20, .30))
        c = blend(c, cream, (.10 + .26 * dabs(p.x * 1.5 + p.y * .9, p.z * 1.5, 17, 6, .32, .60)) * smooth(-.2, .5, n.y))
        c = blend(c, rust, .70 * smooth(.45, .75, m.under(p, n, own)) * (1 - m.share(own, "tail_")))
        q = p - m.head
        h = smooth(.35, .75, m.share(own, "head"))
        # A dark gray crown and cheeks, with a pale band round the nose.
        f = blend(blend(gray, dark, .55 * smooth(.0, .08, q.y)), tan, .5 * smooth(-.02, -.09, q.y))
        f = blend(f, cream, .92 * smooth(-.215, -.265, q.z + .25 * abs(q.x)))
        f = blend(f, dark, .5 * (1 - smooth(.03, .06, abs(q.z + .165 - .3 * q.y))) * smooth(.02, .06, q.y))
        c = blend(c, f, h)
        c = blend(c, dark, .9 * m.share(own, "tail_") * smooth(.40, .60, p.z - m.tail_at[0].z + .18))
        return blend(c, blend(tan, cream, .45), .8 * m.share(own, "foot", "wrist"))
    m.cover(coat)
    start = m.tail_at[0].z
    m.model.fuzz(lambda p, n: p.z > start + .10 and m.model.skin(p).get("hips", 0) < .3, .070, .012, lambda p, t: blend("a07f5d" if p.z < start + .27 else dark, "8d705a", .4 * t), .030, (0, 0, 1.0))
    m.ears(.142, .118, .050, .052, .054, "77675c", "b79580", lean=.65, back=.15)
    m.eyes(.92, .30, .029, "2a1d1b", .94, z=-.045)
    m.nose((.040, .029, .026), "3e3030", .32)
    m.whiskers(.15, "6d5d54", spread=.5, thick=.0028)
    at = m.tip() + Vector((0, -.044, .030))
    for s in (-1, 1):
        m.model.orb("head", at + Vector((s * .011, 0, 0)), (.0105, .021, .008), "e8a552", n=10)
    m.claws(("wrist_",), .080, "3b302f", long=.6)
    m.model.save()


def snow_vole():
    m = Mammal("snow_vole", hips=(.150, .118), chest=(.138, -.070), rump=.122, belly=.122, ribs=.104, head=(.180, -.170), skull=(.086, .078, .092),
               muzzle=(.034, .050, .042, .010), legs=(.040, .021, .021), tail=(5, .24, .014, .013, .006, -.12), voxel=.0076, neck=1.0, waist=.016, cheeks=.044, feet=(1.2, 1.7), brow=.18, fine=True)
    gray, brown, white = "a89f95", "8a7a6c", "efe9df"

    def coat(p, n, own, t):
        c = blend(gray, brown, .55 * smooth(.2, 1, n.y) + fur(p, .10, .50))
        c = blend(c, white, .85 * smooth(.52, .80, m.under(p, n, own)))
        c = blend(c, white, .92 * m.share(own, "tail_"))
        q = p - m.head
        c = blend(c, white, .6 * m.share(own, "head") * smooth(-.022, -.045, q.y))
        return blend(c, "e6c0b2", .85 * m.share(own, "foot", "wrist") * smooth(.040, .024, p.y))
    m.cover(coat)
    m.ears(.062, .056, .020, .034, .040, "978a7e", "d8ada0", lean=.60, back=.2)
    m.eyes(.92, .28, .0150, "1f1517", .95, z=-.025)
    m.nose((.0120, .009, .008), "c08a80", .3)
    # Long white whiskers, to feel its way between the stones.
    m.whiskers(.125, "faf5ec", rows=5, spread=.35, thick=.0016)
    m.model.save()


def pika():
    m = Mammal("pika", hips=(.170, .120), chest=(.165, -.075), rump=.150, belly=.150, ribs=.130, head=(.235, -.175), skull=(.108, .100, .112),
               muzzle=(.034, .060, .052, .012), legs=(.048, .026, .026), tail=(1, .03, .040, .030, .3), voxel=.0092, triangles=10000, neck=1.0, waist=.018, cheeks=.055, feet=(1.2, 1.7), brow=.2)
    tan, rust, dark, cream = "a88a6c", "c68a56", "6d574a", "e9dac0"

    def coat(p, n, own, t):
        c = blend(tan, dark, .50 * dabs(p.x * 2.2 + p.y * 1.3, p.z * 2.4, 11, 6, .34, .60) * smooth(-.1, .5, n.y) + .10)
        c = blend(c, rust, .55 * m.share(own, "neck", "head", "chest") * smooth(-.4, .5, n.y))
        c = blend(c, cream, .85 * smooth(.55, .82, m.under(p, n, own)))
        q = p - m.head
        c = blend(c, cream, .55 * m.share(own, "head") * smooth(-.028, -.055, q.y))
        return blend(c, cream, .5 * m.share(own, "foot", "wrist") * smooth(.05, .03, p.y))
    m.cover(coat)
    # Round ears with a neat white rim.
    m.ears(.082, .080, .022, .062, .092, lambda t: blend("85705d", "f3e7d2", smooth(.78, .92, t)), "c69c86", lean=.55, back=.12)
    m.eyes(.96, .26, .0195, "1f1517", .95, z=-.030)
    m.nose((.0145, .0105, .0095), "4e3b38", .3)
    m.whiskers(.150, "efe6d8", rows=5, spread=.42, thick=.0019)
    # A mouthful of flowers for its haypile.
    at = m.tip() + Vector((0, -.020, .012))
    for i, (x, y, color) in enumerate(((-.115, .012, "e9c94e"), (-.088, -.022, "d886a8"), (.112, .004, "f4f0e2"), (.092, -.030, "8f86cf"), (.128, .034, "e9c94e"))):
        end = at + Vector((x, y, -.012 + .010 * (i % 3)))
        m.model.tube("head", [at + Vector((-x * .10, 0, 0)), at.lerp(end, .5) + Vector((0, .008, -.008)), end], [.0036, .0032, .0026], "84a052", 6)
        for k in range(6):
            a = k * tau / 6
            m.model.orb("head", end + Vector((.006 * (1 if x > 0 else -1), .0125 * cos(a), .0125 * sin(a))), (.0040, .0080, .0080), color, n=7)
        m.model.orb("head", end + Vector((.009 * (1 if x > 0 else -1), 0, 0)), (.0050, .0062, .0062), "d9a13e", n=7)
    m.model.save()


def alpine_hare(name, winter):
    m = Mammal(name, hips=(.51, .27), chest=(.45, -.17), rump=.245, belly=.222, ribs=.182, head=(.745, -.385), skull=(.176, .170, .192),
               muzzle=(.074, .098, .086, .020), legs=(.142, .064, .068), arms=(.078, .052, .050), tail=(1, .06, .095, .080, .9), voxel=.0165, neck=.90, waist=.07, cheeks=.090, feet=(1.3, 2.7))
    white, shade, brown, gray, dark = "fbf8f1", "d9dde4", "958576", "857f7b", "35302f"

    def coat(p, n, own, t):
        if winter:
            c = blend(white, shade, .30 * smooth(.35, .95, m.under(p, n, own)) + .55 * max(0, fur(p, .15, .5)))
            return blend(c, "c9b7a6", .30 * m.share(own, "head") * smooth(-.16, -.24, (p - m.head).z))
        c = blend(brown, gray, .35 * smooth(.6, .1, t) + .15)
        c = blend(c, "6f5b4b", .38 * smooth(.1, 1, n.y) + fur(p, .13, .38))
        c = blend(c, "efe8dc", .92 * smooth(.60, .82, m.under(p, n, own)))
        c = blend(c, white, .95 * m.share(own, "tail_"))
        q = p - m.head
        c = blend(c, "e6dccb", m.share(own, "head") * smooth(-.060, -.095, q.y + .15 * (q.z + .15)))
        ring = sqrt(((q.z + .055) / .060) ** 2 + ((q.y - .035) / .055) ** 2)
        c = blend(c, "e0d2bc", .55 * m.share(own, "head") * (1 - smooth(.8, 1.15, ring)) * smooth(.05, .1, abs(q.x)))
        return blend(c, "d9cfc0", .7 * m.share(own, "foot") * smooth(.10, .05, p.y))
    m.cover(coat)
    m.ears(.075, .118, .055, .062, .374, lambda t: blend(white if winter else "93775e", dark, smooth(.74, .82, t)), "e6c4b4" if winter else "d3a892", lean=.22, back=.22, point=.10, turn=.45)
    m.eyes(1.18, .20, .043, "5a3524", .80, z=-.045)
    m.nose((.020, .014, .012), "b0827a", .28)
    m.whiskers(.15, "8f857c" if winter else "efe6d8", spread=.5, thick=.0024)
    m.model.save()


def mountain_hare():
    alpine_hare("mountain_hare", False)


def mountain_hare_winter():
    alpine_hare("mountain_hare_winter", True)


def alpine_shrew():
    shrew("alpine_shrew", "6d6668", "534e53", "958d8b", 1.0, tail=(7, .36, .010, .008, .003, -.06), pink="cf9d92", ears=.55)


def stoat(name, winter):
    m = Mammal(name, hips=(.235, .330), chest=(.225, -.215), rump=.098, belly=.090, ribs=.094, head=(.345, -.395), skull=(.090, .078, .102),
               muzzle=(.050, .052, .042, .012), legs=(.050, .028, .031), arms=(.038, .027, .030), tail=(6, .46, .026, .032, .034, .036, .040, .012, -.04), voxel=.0118, triangles=11500, neck=.96, waist=.050, cheeks=.040, feet=(1.4, 1.8), brow=.22, fine=True)
    brown, dark, white, cream, black = "a4694a", "7f4e39", "fcf9f2", "f7ebc9", "29252a"

    def coat(p, n, own, t):
        z = p.z - m.tail_at[0].z
        if winter:
            c = blend(white, "dcdfe6", .30 * smooth(.3, 1, m.under(p, n, own)) + .5 * max(0, fur(p, .11, .5)))
            c = blend(c, cream, .35 * m.share(own, "hips", "tail_"))
        else:
            c = blend(brown, dark, .40 * smooth(.2, 1, n.y) + fur(p, .11, .35))
            q = p - m.head
            low = m.under(p, n, own) * (1 - m.share(own, "tail_"))
            c = blend(c, cream, smooth(.56, .66, low))
            c = blend(c, cream, m.share(own, "head", "neck") * smooth(-.012, -.026, q.y + .10 * (q.z + .08) + .30 * max(0, q.z)))
            c = blend(c, cream, .85 * m.share(own, "foot", "wrist") * smooth(.05, .03, p.y))
        return blend(c, black, m.share(own, "tail_") * smooth(.25, .30, z))
    m.cover(coat)
    start = m.tail_at[0].z
    m.model.fuzz(lambda p, n: p.z > start + .30, .052, .0072, lambda p, t: blend(black, "4b444a", .6 * t), .014, (0, 0, 1.0))
    m.ears(.064, .056, .022, .042, .046, white if winter else "8f5a41", "e0b3a2", lean=.62, back=.12)
    m.eyes(.80, .22, .0185, "1c1517", .95, z=-.028)
    m.nose((.0170, .0130, .0125), "3b2d30" if winter else "4b3230", .35)
    m.whiskers(.110, "fdf8ee" if not winter else "8f8788", spread=.45, thick=.0017)
    m.model.save()


def ermine():
    stoat("ermine", False)


def ermine_winter():
    stoat("ermine_winter", True)


# --- A salamander and a newt ----------------------------------------------------------------------

def alpine_salamander():
    black, sheen = "2c2a31", "565564"

    def coat(p, n, t, own):
        c = blend(black, sheen, .55 * smooth(.45, .95, n.y) * (.6 + .4 * sin(p.z * 60)))
        # Rows of round glands, and deep folds between its ribs.
        side = 1 - smooth(.0065, .0095, abs(abs(p.x) - .024))
        c = blend(c, "6a6877", .60 * side * smooth(.2, .8, sin(p.z * 250)) * smooth(.2, .6, n.y) * smooth(.12, .18, t))
        return blend(c, "17161a", .6 * smooth(.78, .98, sin(p.z * 190)) * smooth(.75, .2, abs(n.y)) * (1 if .24 < t < .5 else 0))
    salamander("alpine_salamander", .86, coat, eye="14131a", eyes=.0172)


def alpine_newt():
    slate, blue, orange, white, dark = "56657c", "7fb4cf", "ea7f2e", "eee9da", "2c3140"

    def coat(p, n, t, own):
        c = blend(slate, dark, .55 * dabs(p.x * 6, p.z * 5, 5, 5, .36, .30))
        # A pale band with black dots, a sky blue line under it, and a plain orange belly.
        low = smooth(.15, -.05, n.y)
        c = blend(c, blend(white, dark, .95 * dabs(p.z * 7, p.y * 9, 7, 6, .26, .26)), low * smooth(-.45, -.2, n.y))
        c = blend(c, blue, .9 * (1 - smooth(.08, .18, abs(n.y + .42))) * smooth(.15, .25, t))
        c = blend(c, orange, smooth(-.50, -.62, n.y))
        return c
    keep = Creature.save

    def crested(self):
        # A low wavy crest, cream with black bars, in spring.
        rings = []
        for i in range(64):
            t = i / 63
            z = (-.17 + .62 * t) * .80
            tail = smooth(.42, .52, t)
            tall = (.010 + .018 * tail * (1 - smooth(.7, 1, t))) * smooth(0, .06, t) * (1 - .9 * smooth(.93, 1, t))
            y = (.088 - .012 * smooth(.35, .5, t) - .048 * smooth(.5, 1, t)) * .80
            c = blend("efe2b4", dark, .95 * smooth(-.1, .3, sin(t * 74)))
            wide = .0032 * (1 - .5 * t)
            rings.append([(Vector((wide, y - .010, z)), c), (Vector((wide * .5, y + tall, z)), c), (Vector((-wide * .5, y + tall, z)), c), (Vector((-wide, y - .010, z)), c)])
        names = [("up_1", -.150), ("up_0", -.060), ("core", .030), ("back_0", .110), ("back_1", .190), ("back_2", .270), ("back_3", .345), ("back_4", .410)]
        self.surface(rings, lambda p: {next((b for b, z in reversed(names) if p[2] >= z * .80 - .001), "head"): 1})
        keep(self)
    Creature.save = crested
    try:
        salamander("alpine_newt", .80, coat, tail=1.10, eye="c9963a", eyes=.0165)
    finally:
        Creature.save = keep


# --- Bugs -----------------------------------------------------------------------------------------

def green_mountain_grasshopper():
    grasshopper("green_mountain_grasshopper", "6f9f42", "c9d982", "5d8a3c", "3b3a2c", wing=.62, size=1.08, shin="d0563f")


def two_spot_ladybug():
    ladybug("two_spot_ladybug", "c93f33", ((.46, .50, .135, .22),), W=.090)


def longhorn(name, L, W, H, feelers, case, shield, legs, *, tufts=None, clear=.022, feet=None, front=1.0, foot=None, knob=0.0, thick=.0052):
    """A long, flat beetle with feelers that go on and on. "feelers" is [length, radius, color of a joint]."""
    b = Bug(name, length=L, width=W, height=H, clear=clear, feet=feet or ((W * .85, -L * .40), (W * .98, L * .05), (W * .88, L * .44)), thick=thick, hips=[-.26, -.02, .16], head=(clear + H * .50, -L * .40))
    floor = clear + H * .24
    for side, s in SIDES:
        b.dome("case_" + side, -L * .20, L * .51, W * .5, floor, clear + H, case, square=2.5, split=s, rows=70, around=80, peak=.28)
    b.dome("body", -L * .22, L * .49, W * .45, floor, clear + H * .88, lambda u, a: shield(.9, .9), square=2.4, belly=.42, peak=.35)
    b.dome("body", -L * .39, -L * .15, W * .42, floor, clear + H * .96, shield, square=2.8, belly=.6, rows=40, around=56)
    b.dome("head", -L * .51, -L * .33, W * .28, floor + .002, clear + H * .82, shield, square=2.8, belly=1.0, rows=26)
    if knob:
        for s in (-1, 1):
            b.model.tube("body", [Vector((s * W * .38, clear + H * .55, -L * .27)), Vector((s * W * (.42 + knob), clear + H * .60, -L * .26))], [W * .07, W * .01], shield(.5, .8), 9)
    b.eye(W * .235, H * .06, -L * .030, (.0065, .0085, .0080))
    b.membranes(L * .66, W * .40)
    b.legs(legs, foot, thigh=1.5)
    long, r, color = feelers
    for side, s in SIDES:
        root = b.model.at("feeler_" + side)
        count = 11
        at = root.copy()
        turn = .35
        for i in range(count):
            # Each joint bends a little farther out and back.
            size = long * (.055 if i == 0 else .105)
            way = Vector((s * sin(turn), .20 - .055 * i, -cos(turn))).normalized()
            end = at + way * size
            b.model.tube("feeler_" + side, [at, at.lerp(end, .7), end], [r * (1.5 if i == 0 else 1.0) * (1 - .055 * i), r * .95 * (1 - .055 * i), r * 1.22 * (1 - .055 * i)], lambda t, i=i: color(i, t), 8)
            if tufts and 1 <= i <= 6:
                for k in range(9):
                    a = k * tau / 9
                    base = at.lerp(end, .90)
                    b.model.tube("feeler_" + side, [base, base + Vector((cos(a) * .0085, sin(a) * .0085, 0)) + way * .009], [.0024, .0004], tufts, 5)
            at = end
            turn += .20
    b.model.save()


def rosalia():
    blue, pale, black = "8fb0c8", "c4d6e0", "2d2b33"

    def case(u, a):
        c = blend(blue, pale, .45 * (.5 + .5 * sin(a * 9 + u * 6)))
        # Two spots and a broad band, each with a pale rim, as velvety as the rest is powdery.
        d = min(sqrt(((u - .17) / .085) ** 2 + ((a - .44) / .24) ** 2), sqrt(((u - .47) / .085) ** 2 + (max(0, a - .86) / .1) ** 2) + .10 * sin(a * 12), sqrt(((u - .80) / .055) ** 2 + ((a - .40) / .20) ** 2))
        c = blend(c, "eaf1f2", .85 * (1 - smooth(1.05, 1.50, d)))
        return blend(c, black, 1 - smooth(.80, 1.16, d))

    def shield(u, a):
        return blend(blend(blue, pale, .3), black, .97 * (1 - smooth(.85, 1.05, sqrt(((u - .28) / .24) ** 2 + (a / .34) ** 2))))
    longhorn("rosalia", .270, .088, .058, (.400, .0046, lambda i, t: blend(blue, black, smooth(.62, .74, t))), case, shield, "8fb0c8", tufts=black, foot="6f93b0")


def mountain_emerald():
    green, bronze, dark = "2f7d5c", "6d7b45", "263c38"

    def wing(t, v):
        c = blend("dfe8e0", "a7b5a8", .65 * smooth(.72, .96, abs(sin(v * 6 + t * 4))))
        c = blend(c, "cf9f4d", .55 * smooth(.14, .02, t))
        # A dark stamp near the tip.
        return blend(c, dark, .95 * (1 - smooth(.018, .028, abs(t - .86))) * smooth(-.55, -.72, v))

    def body(t, n, p):
        return blend(blend(green, bronze, .55 * (.5 + .5 * sin(t * 17))), dark, .55 * smooth(.6, .95, sin(t * 66)) * smooth(.4, .5, t))
    b = Flier("mountain_emerald", length=.350, thick=.0190, clear=.056, head=1.18, tail=.42, eyes="35b27a", eye=1.55, body=body, wings=[
        (-.056, .215, .06, lambda t: leaf(t, .062, .105, .78, .30), wing, wing), (-.036, .205, -.10, lambda t: leaf(t, .062, .150, .60, .45), wing, wing)])
    b.model.fuzz(lambda p, n: -.090 < p.z < -.030 and n.y > -.2, .0075, .0012, lambda p, t: blend(green, "c3b98a", t), .0050, (0, .1, .8))
    b.legs(dark, .0020)
    b.feelers(.016, .0010, dark)
    b.model.save()


def apollo():
    white, gray, black, red = "f8f4e8", "c5c4bd", "35313a", "cf3f34"

    def fore(t, v):
        c = blend(white, gray, .45 * smooth(.76, .92, t) + .30 * smooth(.3, .0, t))
        for at, over, wide in ((.40, -.42, .055), (.60, -.60, .048), (.62, -.05, .044), (.74, -.42, .034), (.46, .55, .050)):
            c = blend(c, black, 1 - smooth(.75, 1.05, sqrt((t - at) ** 2 + (.24 * (v - over)) ** 2) / wide))
        return c

    def hind(t, v):
        c = blend(white, gray, .4 * smooth(.84, .96, t))
        c = blend(c, "5b5560", .75 * smooth(.45, .75, v) * smooth(.62, .3, t))
        for at, over in ((.52, -.42), (.68, .30)):
            d = sqrt((t - at) ** 2 + (.30 * (v - over)) ** 2) / .092
            c = blend(c, black, 1 - smooth(.90, 1.08, d))
            c = blend(c, red, 1 - smooth(.64, .78, d))
            c = blend(c, white, 1 - smooth(.20, .32, d))
        return c
    b = Flier("apollo", fine=(90, 70), length=.165, thick=.0150, clear=.032, body=lambda t, n, p: blend("4a4448", gray, .6 * smooth(.3, .9, sin(t * 44))), wings=[
        (-.028, .200, .42, lambda t: leaf(t, .16, .46, .74, .10), fore, fore), (.000, .158, -.60, lambda t: leaf(t, .52, .58, .64, .30), hind, hind)],
        after=lambda m: m.fuzz(lambda p, n: p.z < .03, .0085, .0012, lambda p, t: blend("8a8078", "e9e2d2", t), .0044, (0, .1, .8)))
    b.legs("4a4448", .0016)
    b.feelers(.062, .0018, "4a4448", club=1.8)
    b.model.save()


ALL = [golden_eagle, bearded_vulture, pygmy_owl, alpine_chough, ptarmigan_bird, ptarmigan_bird_winter, wallcreeper, three_toed_woodpecker, grey_wagtail, nutcracker,
       marmot, snow_vole, pika, mountain_hare, mountain_hare_winter, alpine_shrew, ermine, ermine_winter, alpine_salamander, alpine_newt,
       green_mountain_grasshopper, two_spot_ladybug, rosalia, mountain_emerald, apollo]
