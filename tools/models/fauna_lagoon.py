"""The animals of Lagoon Isle that live on land and in the air. See critter.py, and the files for
birds, mammals and bugs, whose builds they share."""
from critter import (Creature, Vector, atan2, blend, cos, dabs, pi, sin, smooth, sqrt, tau, tone)
from fauna_alpine import longhorn
from fauna_birds import Bird, woodpecker
from fauna_bugs import SIDES, Bug, Flier, leaf
from fauna_cold import Chain, bead, frog
from fauna_mammals import Mammal, fur
from fauna_seaside import brows, owl


# --- Birds ----------------------------------------------------------------------------------------

def osprey():
    b = Bird("osprey", height=1.55, tilt=60, length=.98, girth=.255, head=(1.34, -.34), skull=(.168, .160, .200),
             tail=(.46, .30, 7), wing=(2.30, .66, 6, .76), legs=.27, voxel=.0225, triangles=11000)
    brown, dark, white, tan = "5f4b40", "3f322f", "f8f2e6", "a08468"

    def coat(p, n, own):
        u, a = b.where(p)
        across = atan2(p.x, (p - b.middle).dot(b.back)) / tau
        front = smooth(.44, .54, a)
        back = blend(blend(brown, dark, .55 * dabs(across, u, 12, 10, .40, .30)), tan, .35 * dabs(across + .04, u + .045, 12, 10, .36, .12))
        belly = blend(white, tan, .75 * dabs(across, u, 17, 8, .20, .5) * (1 - smooth(.05, .10, abs(u - .22))))
        c = blend(back, belly, front)
        c = blend(c, white, .9 * (own.get("leg_l", 0) + own.get("leg_r", 0)))
        q = p - b.head
        h = smooth(.35, .65, own.get("head", 0) + .5 * own.get("neck", 0))
        # A white head with a dark band through the eye that runs down the neck.
        band = (1 - smooth(.030, .046, abs(q.y - .018 + .28 * max(0, q.z - .02)))) * smooth(-.165, -.13, q.z) * smooth(.035, .06, abs(q.x))
        f = blend(white, dark, .95 * max(band, .70 * dabs(q.x * 3, q.z * 1.6, 5, 4, .14, .55) * smooth(.09, .12, q.y)))
        return blend(c, f, h)
    b.cover(coat)

    def wing(t, c):
        col = blend(brown, dark, .5 * dabs(c, t, 4, 10, .42, .34))
        col = blend(col, tan, .55 * dabs(c, t + .045, 4, 10, .38, .11) * smooth(.62, .5, t))
        return blend(col, dark, .75 * smooth(.54, .70, t))
    b.folded(wing, 1.75)
    b.fan(lambda k, t, u: blend(blend("b9a695", dark, .75 * smooth(.2, .7, sin(t * 26))), white, .6 * smooth(.95, .99, t)))
    b.open(lambda t, c: blend(blend(brown, dark, .45 * (.5 + .5 * sin(c * 38))), dark, max(.7 * smooth(.48, .62, c), .75 * smooth(.76, .95, t))),
           lambda t, c: blend(blend(white, blend("b7aca0", dark, .6 * smooth(.4, .9, sin(t * 60))), smooth(.50, .58, c)), dark, max(.9 * (1 - smooth(.05, .10, sqrt((t - .50) ** 2 + (.5 * (c - .24)) ** 2))), .8 * (1 - smooth(.03, .06, abs(c - .47))) * smooth(.55, .35, t), .8 * smooth(.82, .97, t))), sweep=.22)
    b.eyes(.88, .026, .040, "f1c83e", .48, depth=.58, z=-.045)
    b.bill(.070, .062, "4a464c", hook=.092, tip="2c282f", y=-.016, cere="8d98a8", wide=.68)
    brows(b, "5a4840", .017, .054)
    b.feet("c4c9c4", claw="2c282f", reach=.17, thick=.0245)
    b.model.save()


def brown_pelican():
    neck = ((1.12, -.26), (1.26, -.42), (1.54, -.42), (1.84, -.36))
    b = Bird("brown_pelican", height=2.1, tilt=28, length=1.12, girth=.330, head=(1.98, -.50), skull=(.098, .098, .160), tail=(.26, .32, 6),
             wing=(2.55, .72, 6, .80), legs=.22, grip=.04, voxel=.027, triangles=11500, long_neck=neck, slim=.082, thighs=.30)
    gray, silver, dark, white, yellow, chestnut = "8a8078", "b9afa4", "4c423e", "f8f1df", "efd98f", "6b3f2e"

    def coat(p, n, own):
        u, a = b.where(p)
        across = atan2(p.x, (p - b.middle).dot(b.back)) / tau
        back = blend(silver, dark, .70 * dabs(across, u, 21, 7, .16, .6))
        belly = blend(dark, silver, .45 * dabs(across, u, 21, 8, .10, .6))
        c = blend(back, belly, smooth(.46, .62, a))
        line = sum(w for k, w in own.items() if k.startswith("neck"))
        # A chestnut mane down the back of the neck and a white stripe down each side.
        side = blend(tone(white), chestnut, smooth(.15, .45, n.z))
        c = blend(c, side, smooth(.2, .65, line) * smooth(1.24, 1.42, p.y))
        h = own.get("head", 0)
        q = p - b.head
        return blend(c, blend(white, yellow, .75 * smooth(-.01, .05, q.y) * smooth(.12, -.02, q.z)), smooth(.1, .5, h))
    b.cover(coat)

    def wing(t, c):
        col = blend(silver, dark, .72 * dabs(c, t, 5.4, 8, .15, .58))
        return blend(col, dark, .8 * smooth(.56, .72, t))
    b.folded(wing, 1.05, 1.05)
    b.fan(lambda k, t, u: blend(gray, dark, .4))
    b.open(lambda t, c: blend(blend(silver, dark, .6 * dabs(t, c, 22, 5, .16, .6)), dark, max(.75 * smooth(.50, .62, c), .8 * smooth(.70, .85, t))),
           lambda t, c: blend(gray, dark, max(.6 * smooth(.5, .62, c), .7 * smooth(.7, .85, t))))
    b.eyes(1.0, .016, .027, "efe5c0", .50, depth=.58, z=-.050)
    m = b.model
    # A very long bill that rests on its neck, with the pouch folded away below it.
    root = b.head + Vector((0, -.012, -.09))
    tip = root + Vector((0, -.34, -.66))
    m.tube("head", [root, root.lerp(tip, .3), root.lerp(tip, .7), root.lerp(tip, .95), tip + Vector((0, -.055, .010))], [.062, .046, .036, .030, .008], lambda t: blend(blend("b7a088", "dcc9ac", t), "d98a4a", smooth(.80, .97, t)), 14, .95, side=(1, 0, 0))
    rings = []
    for i in range(22):
        t = i / 21
        at = root.lerp(tip, .02 + .86 * t) + Vector((0, -.018, .012))
        deep = .105 * sin(pi * min(1, .12 + .88 * (1 - t))) ** 1.2 * smooth(1.02, .75, t) + .012
        wide = .046 * (1 - .45 * t)
        down = Vector((0, -.80, .60)).normalized()
        rings.append([(at + Vector((wide * sin(a), 0, 0)) + down * (deep * (.5 - .5 * cos(a))), blend(blend("7a6a55", "a08c6a", .5 + .5 * sin(a * 7 + t * 9)), "5b4c40", .5 * smooth(.7, 1, t))) for a in (tau * j / 20 for j in range(20))])
    m.surface(rings, "head")
    b.feet("4f4a4a", claw="302b2e", toes=(-.62, 0, .62), reach=.17, thick=.026)
    for side in "lr":
        foot = m.at("foot_" + side)
        for turn in (-.62, 0):
            rings = []
            for i in range(8):
                t = i / 7
                p, q = (foot + Vector((sin(w), 0, -cos(w))) * (.03 + .135 * t) for w in (turn, turn + .62))
                mid = foot + Vector((sin(turn + .31), 0, -cos(turn + .31))) * (.03 + .115 * t)
                rings.append([(v + Vector((0, h, 0)), "5e5757") for v, h in ((p, .016), (mid, .014), (q, .016), (q, .004), (mid, .003), (p, .004))])
            m.surface(rings, "foot_" + side)
    m.save()


def magnificent_frigatebird():
    b = Bird("frigatebird", height=1.55, tilt=40, length=1.06, girth=.225, head=(1.30, -.52), skull=(.120, .116, .165),
             tail=(1.02, .34, 4), wing=(2.95, .62, 5, 1.05), legs=.10, voxel=.0225, triangles=11000, thighs=.30)
    black, violet, green, red = "2b2831", "5b4a6e", "3f5b56", "d63a2e"

    def coat(p, n, own):
        u, a = b.where(p)
        across = atan2(p.x, (p - b.middle).dot(b.back)) / tau
        c = blend(black, "45414d", .45 * dabs(across, u, 13, 10, .40, .30))
        # Long plumes on its back shine purple and green.
        c = blend(c, blend(violet, green, .5 + .5 * sin(across * 60)), .65 * dabs(across, u, 19, 6, .14, .6) * smooth(.40, .25, a))
        return blend(c, red, .97 * (own.get("neck", 0) + .5 * own.get("head", 0)) * smooth(.25, .6, a) * smooth(.36, .44, u) * smooth(-.03, -.07, (p - b.head).y))
    b.cover(coat)
    b.folded(lambda t, c: blend(blend(black, "4a4552", .5 * dabs(c, t, 4, 10, .42, .34)), "1f1c24", .6 * smooth(.55, .7, t)), 1.15)
    # Two long points: the tail is a deep fork.
    b.fan(lambda k, t, u: blend(black, "4a4552", .4 * abs(u)), inside=.62)
    b.open(lambda t, c: blend(black, "4d4757", .55 * (1 - smooth(.06, .16, abs(c - .36))) * smooth(.6, .4, t) + .2 * (.5 + .5 * sin(c * 36))), lambda t, c: blend("38343e", black, smooth(.4, .6, c)), sweep=.42)
    b.eyes(.98, .024, .028, "3a2723", .72, depth=.55, z=-.050)
    b.bill(.300, .044, "a9a39c", hook=.110, tip="6d6768", y=-.016, wide=.60)
    # The red pouch under his chin, small and wrinkled while he is not showing off.
    b.model.orb("neck", b.head + Vector((0, -.150, -.030)), (.078, .120, .088), lambda out: blend(red, "9e2a26", .5 * smooth(.1, .9, sin(out.y * 16 + out.x * 5))), n=24)
    b.feet("4c4346", claw="2a262c", reach=.075, thick=.013)
    b.model.save()


def spoonbill():
    neck = ((1.50, -.24), (1.58, -.56), (1.94, -.66), (2.24, -.50))
    b = Bird("spoonbill", height=2.4, tilt=24, length=1.0, girth=.255, head=(2.33, -.66), skull=(.088, .086, .140), tail=(.26, .26, 6),
             wing=(2.0, .72, 6, .66), legs=.98, grip=.035, voxel=.0245, triangles=11500, long_neck=neck, slim=.058, thighs=.24)
    white, pink, rose, carmine, orange, bald = "faeee8", "f2bfc3", "e695a2", "cf3c56", "e6a24f", "c3cbb0"

    def coat(p, n, own):
        u, a = b.where(p)
        across = atan2(p.x, (p - b.middle).dot(b.back)) / tau
        c = blend(blend(pink, rose, .45 * dabs(across, u, 11, 8, .40, .34)), white, .25 * smooth(.5, .8, a) + .85 * smooth(.26, .42, u))
        line = sum(w for k, w in own.items() if k.startswith("neck"))
        c = blend(c, blend(white, pink, .25 + .25 * sin(p.y * 30)), smooth(.1, .5, line))
        q = p - b.head
        f = blend(bald, "a5ad93", .5 * dabs(q.x * 6, q.z * 5, 5, 5, .4, .4))
        f = blend(f, "3c363a", .9 * (1 - smooth(.018, .034, abs(q.z - .080 - .3 * q.y))))
        c = blend(c, f, smooth(.35, .7, own.get("head", 0)))
        return blend(c, "c75f68", .85 * (own.get("leg_l", 0) + own.get("leg_r", 0)) * smooth(1.22, 1.10, p.y))
    b.cover(coat)

    def wing(t, c):
        # One stroke of carmine along the shoulder.
        col = blend(pink, rose, .7 * dabs(c, t, 3.6, 7, .38, .40))
        return blend(col, carmine, .95 * (1 - smooth(.09, .17, abs(c - .74 + .30 * t))) * smooth(.10, .2, t) * smooth(.72, .5, t))
    b.folded(wing, 1.05, 1.04)
    b.fan(lambda k, t, u: blend(orange, "f0bd72", .5 * abs(u)))
    b.open(lambda t, c: blend(blend(rose, pink, smooth(.4, .7, c)), carmine, .95 * (1 - smooth(.07, .13, abs(c - .20))) * smooth(.75, .6, t)), lambda t, c: blend(rose, pink, .5 + .4 * sin(t * 50)))
    b.eyes(1.02, .016, .025, "cf3a35", .52, depth=.55, z=-.040)
    m = b.model
    # The spoon: flat and narrow in the middle, and round at the end.
    root = b.head + Vector((0, -.012, -.09))
    way = Vector((0, -.50, -.87)).normalized()
    over = Vector((0, .87, -.50))
    rings = []
    for i in range(44):
        t = i / 43
        wide = .046 - .020 * smooth(0, .45, t) + .068 * smooth(.62, .86, t)
        wide *= sqrt(max(0, 1 - max(0, (t - .86) / .14) ** 2.2)) + .01
        thick = .040 * (1 - smooth(0, .5, t)) + .011
        c = blend("a9ab98", "d6d4bf", .5 + .5 * sin(t * 40))
        c = blend(c, "6b6a60", .5 * smooth(.35, .55, t) * smooth(.75, .6, t))
        rings.append([(root + way * (.56 * t) + Vector((wide * cos(a), 0, 0)) + over * (thick * sin(a) * (1 - .3 * abs(cos(a)))), blend(c, "5c5a52", .6 * smooth(.80, .95, abs(cos(a))) * smooth(.5, .7, t))) for a in (tau * j / 24 for j in range(24))])
    m.surface(rings, "head")
    b.feet("a94a55", claw="4a3438", toes=(-.55, 0, .55, pi), reach=.17, thick=.0215)
    for side in "lr":
        m.orb("leg_" + side, m.at("foot_" + side) + Vector((0, .98 * .47, .01)), (.031, .044, .033), "a3444f", n=12)
    m.save()


def keel_toucan():
    b = Bird("keel_toucan", height=1.45, tilt=62, length=.86, girth=.215, head=(1.14, -.31), skull=(.150, .148, .168),
             tail=(.44, .22, 6), wing=(1.05, .56, 5, .38), legs=.11, voxel=.0195, triangles=10500, thighs=.42)
    black, maroon, yellow, red, white, green = "2d2a33", "5b3540", "f2d64c", "cf3b30", "f6f1e4", "8bbf55"

    def coat(p, n, own):
        u, a = b.where(p)
        across = atan2(p.x, (p - b.middle).dot(b.back)) / tau
        c = blend(black, "4a4552", .40 * dabs(across, u, 12, 9, .40, .30))
        q = p - b.head
        bib = smooth(.56, .68, a) * smooth(.06, .11, u) + smooth(-.055, -.085, q.y) * smooth(.06, .0, q.z) * smooth(.4, .7, own.get("head", 0) + own.get("neck", 0))
        # A lemon bib with a thin red line below it.
        c = blend(c, red, .96 * smooth(.56, .66, a) * (1 - smooth(.020, .038, abs(u - .075))))
        c = blend(c, yellow, min(1, bib))
        c = blend(c, maroon, .6 * smooth(.5, .8, own.get("neck", 0)) * smooth(.35, .15, a))
        c = blend(c, red, .95 * smooth(-.42, -.47, u) * smooth(.62, .74, a))
        c = blend(c, white, .95 * smooth(-.40, -.46, u) * smooth(.38, .25, a))
        d = sqrt(((q.z + .055) / .062) ** 2 + ((q.y - .030) / .052) ** 2)
        return blend(c, green, .95 * smooth(.45, .75, own.get("head", 0)) * (1 - smooth(.85, 1.08, d)) * smooth(.06, .09, abs(q.x)))
    b.cover(coat)
    b.folded(lambda t, c: blend(blend(black, "4a4552", .5 * dabs(c, t, 3.6, 8, .40, .32)), "201d25", .5 * smooth(.55, .7, t)), .85)
    b.fan(lambda k, t, u: blend(black, "4a4552", .4 * abs(u)))
    b.open(lambda t, c: blend(black, "4d4857", .4 * (.5 + .5 * sin(c * 34))), lambda t, c: blend("4a444f", black, smooth(.35, .55, c)))
    b.eyes(.98, .032, .031, "3b7a5b", .60, depth=.60, z=-.040)
    # A bill like a painted canoe, as long as half the bird, with a keel along the top.
    m = b.model
    root = b.head + Vector((0, .004, -.10))
    for lower in (False, True):
        rings = []
        for i in range(48):
            t = i / 47
            drop = .150 * t ** 2.2
            tall = (.098 * (1 - .42 * t) * sqrt(max(0, 1 - max(0, (t - .78) / .22) ** 2.4)) + .003) * (.42 if lower else .66)
            wide = .062 * (1 - .50 * t) * sqrt(max(0, 1 - max(0, (t - .80) / .20) ** 2.4)) + .002
            middle = root + Vector((0, -drop + (-tall - .010 * (1 - t) if lower else tall * .92 - .010), -.52 * t))
            ring = []
            for j in range(28):
                a = tau * j / 28
                y = sin(a)
                sharp = 1 - .35 * max(0, y) ** 2 if not lower else 1
                if lower:
                    c = blend(blend("7fc6d6", "57a0c0", t), "7cc26a", .75 * smooth(.35, .0, t))
                else:
                    c = blend("9ccf58", "e0db57", smooth(.55, .95, y))
                    c = blend(c, "ef9438", .92 * smooth(.38, .20, abs(t - .52) + .30 * abs(y + .25)))
                c = blend(c, red, .96 * smooth(.86, .92, t))
                # Black teeth marks along the edge, and a dark line at its root.
                if not lower:
                    c = blend(c, "3a3036", .8 * smooth(-.62, -.80, y) * smooth(.3, .7, sin(t * 66)) * smooth(.12, .2, t))
                c = blend(c, black, 1 - smooth(.012, .026, t))
                ring.append((middle + Vector((wide * cos(a) * sharp, tall * y, 0)), c))
            rings.append(ring)
        m.surface(rings, "head")
    b.feet("6f9fc4", claw="4a4a55", toes=(-.35, .35, pi - .35, pi + .35), reach=.125, thick=.0195)
    m.save()


def spectacled_owl():
    brown, dark, cream, white = "54392f", "38282a", "ecc583", "f9f1e2"

    def coat(u, a, across, legs, h, d, turn, q):
        front = smooth(.50, .60, a)
        back = blend(brown, dark, .5 * dabs(across, u, 10, 8, .40, .40))
        # A plain buff belly under a broad dark band.
        belly = blend(blend(cream, "d9a964", .40 * dabs(across, u, 15, 11, .34, .3)), brown, smooth(.10, .16, u + .015 * sin(across * 70)))
        c = blend(back, belly, front)
        c = blend(c, cream, .85 * legs)
        if h > .3:
            c = blend(c, blend(dark, brown, .45 * dabs(q.x * 2.4, q.z * 2 + q.y, 6, 5, .3, .4)), smooth(.3, .6, h))
            if q.z < -.02:
                # White spectacles: brows that sweep down between its eyes, and a line under each.
                c = blend(c, blend(brown, dark, .5), 1 - smooth(.88, 1.0, d))
                brow = abs(q.y - .050 - .35 * (abs(q.x) - .055) - 2.2 * max(0, .062 - abs(q.x)) ** 1.5 * -1)
                c = blend(c, white, .97 * (1 - smooth(.016, .027, brow)) * smooth(.235, .205, abs(q.x)))
                c = blend(c, white, .97 * (1 - smooth(.013, .023, abs(abs(q.x) - .030))) * smooth(.055, .035, q.y) * smooth(-.075, -.055, q.y))
                c = blend(c, white, .97 * (1 - smooth(.055, .12, abs(d - .93))) * smooth(-.02, -.055, q.y) * smooth(.035, .06, abs(q.x)))
                # A white collar under the chin.
                c = blend(c, white, .95 * smooth(-.150, -.172, q.y) * smooth(-.235, -.205, q.y) * smooth(-.04, -.10, q.z))
        return c

    def fold(t, c):
        col = blend(brown, dark, .5 * dabs(c, t, 4, 8, .42, .40))
        return blend(col, "8a6b58", .6 * smooth(.55, .7, t) * smooth(.3, .9, sin(t * 44)))
    owl("spectacled_owl", height=1.55, tilt=74, length=.98, girth=.330, head=(1.21, -.10), skull=(.280, .240, .255), tail=(.36, .30, 5), wing=(1.75, .74, 6, .56), legs=.11, voxel=.0240, face=(.110, -.004, .148), dish=.020,
        coat=coat, fold=fold, fan=lambda k, t, u: blend(brown, "a88a74", .7 * smooth(.6, .95, sin(t * 22))),
        top=lambda t, c: blend(brown, dark, .5 * smooth(.2, .8, sin(c * 17))), under=lambda t, c: blend(cream, brown, .6 * smooth(.3, .9, sin(c * 18)) * smooth(.3, .5, c)),
        iris="f0b52f", eye=.060, pupil=.50, bill=(.040, .042, "cfc58e", .058, None, -.038), feet=("d9b98c", .15, .031), tuck=(-.50, .24), thighs=.44)


def scarlet_macaw():
    b = Bird("scarlet_macaw", height=1.75, tilt=68, length=.98, girth=.225, head=(1.34, -.26), skull=(.170, .176, .190),
             tail=(1.42, .20, 7), wing=(1.55, .62, 6, .56), legs=.10, voxel=.0215, triangles=11000, thighs=.40)
    red, deep, yellow, blue, green, bald, sky = "d63a2c", "a82a28", "f1c63c", "3565ab", "5b9a50", "f5ead9", "76b4d6"

    def coat(p, n, own):
        u, a = b.where(p)
        across = atan2(p.x, (p - b.middle).dot(b.back)) / tau
        c = blend(red, deep, .55 * dabs(across, u, 13, 11, .40, .30))
        c = blend(c, sky, .9 * smooth(-.32, -.42, u) * smooth(.45, .3, a))
        q = p - b.head
        # A bare cream face crossed by thin lines of tiny red feathers.
        d = sqrt(((q.z + .070) / .112) ** 2 + ((q.y + .012) / .098) ** 2)
        f = blend(bald, red, .75 * smooth(.82, .97, sin((q.y + .3 * q.z) * 230)) * smooth(-.07, -.04, q.z + .10 * q.y))
        return blend(c, f, smooth(.45, .75, own.get("head", 0)) * (1 - smooth(.88, 1.02, d)) * smooth(.05, .08, abs(q.x)))
    b.cover(coat)

    def wing(t, c):
        # Scarlet shoulders, then yellow, then blue, each row edged with the next color.
        k = t + .10 * (1 - c) + .02 * sin(c * 30)
        col = blend(blend(red, deep, .5 * dabs(c, t, 3.6, 9, .40, .30)), blend(yellow, green, .55 * dabs(c, t, 3.6, 9, .28, .20)), smooth(.26, .30, k))
        return blend(col, blend(blue, "28497f", .5 * dabs(c, t, 3.2, 8, .3, .4)), smooth(.44, .48, k))
    b.folded(wing, .62)
    b.fan(lambda k, t, u: blend(blend(red, deep, .5 * smooth(.3, .9, abs(u))), sky if k > 1.6 else red, .85 * smooth(.15, .3, k) if k > 1.6 else 0), inside=-.58)
    b.open(lambda t, c: blend(blend(blend(red, deep, .4 * (.5 + .5 * sin(c * 40))), blend(yellow, green, .35 * smooth(.7, 1, sin(t * 40))), smooth(.26, .32, c)), blue, max(smooth(.44, .50, c), smooth(.66, .78, t))),
           lambda t, c: blend(blend(red, deep, .3 * (.5 + .5 * sin(c * 30))), "b8553e", .5 * smooth(.5, .7, c)))
    b.eyes(1.02, .030, .031, "efe0a2", .46, depth=.58, z=-.050)
    # A pale hook above, strong enough for a palm nut, and a black jaw below.
    m = b.model
    root = b.head + Vector((0, .032, -.105))
    m.tube("head", [root, root + Vector((0, .012, -.095)), root + Vector((0, -.040, -.178)), root + Vector((0, -.135, -.200)), root + Vector((0, -.215, -.165))], [.086, .078, .062, .036, .005], lambda t: blend("f4e6cb", "3a3238", max(smooth(.76, .92, t), .8 * smooth(.10, .0, t))), 18, .70, side=(1, 0, 0))
    m.tube("head", [root + Vector((0, -.100, .010)), root + Vector((0, -.150, -.058)), root + Vector((0, -.146, -.112))], [.060, .050, .020], "37303a", 14, .80, side=(1, 0, 0))
    b.feet("5b5556", claw="37313a", toes=(-.35, .35, pi - .35, pi + .35), reach=.125, thick=.0215)
    m.save()


def lineated_woodpecker():
    red, black, white, buff = "cf3a2f", "322e36", "f6ecd8", "dcc39b"
    k = 1.18

    def coat(b, p, n, own):
        u, a = b.where(p)
        across = atan2(p.x, (p - b.middle).dot(b.back)) / tau
        c = blend(black, "4f4a55", .45 * dabs(across, u, 13, 10, .40, .20))
        # Two white lines down its back that never meet, and a barred belly.
        c = blend(c, white, .95 * (1 - smooth(.016, .030, abs(abs(across) - .085 - .05 * max(0, u - .1)))) * smooth(-.05, .02, u))
        c = blend(c, blend(buff, black, .88 * smooth(-.1, .4, sin(u * 50 + sin(across * 50)))), smooth(.50, .58, a) * smooth(.22, .14, u))
        q = (p - b.head) / k
        side = smooth(.028, .045, abs(q.x))
        neck = own.get("head", 0) + own.get("neck", 0)
        # The white line starts at the bill and runs down the neck to the wing.
        line = 1 - smooth(.008, .015, abs(q.y + .016 + .42 * max(0, q.z + .03)))
        c = blend(c, white, line * side * smooth(.3, .6, neck) * smooth(-.26, -.20, q.y))
        h = own.get("head", 0)
        c = blend(c, blend(white, black, .7 * dabs(q.x * 7, q.y * 6, 4, 4, .16, .6)), .95 * smooth(-.058, -.068, q.y) * smooth(-.02, -.05, q.z) * smooth(.4, .7, h))
        c = blend(c, red, (1 - smooth(.009, .015, abs(q.y + .040))) * smooth(-.020, -.045, q.z) * side * smooth(.4, .7, h))
        return blend(c, red, smooth(.036, .044, q.y) * smooth(.4, .7, h))

    def wing(t, c):
        return blend(blend(black, "4f4a55", .45 * dabs(c, t, 3.6, 8, .4, .3)), white, .85 * (1 - smooth(.012, .026, abs(t - .60))) * smooth(.35, .15, c))
    keep = Creature.save

    def crowned(self):
        base = Vector((0, .735 * k, -.075 * k))
        for i in range(15):
            t = i / 14
            for s in ((-1, 1) if i % 2 else (0,)):
                root = base + Vector((s * .034 * k, (.068 + .030 * sin(pi * min(1, t * 1.15))) * k, (-.095 + .185 * t) * k))
                way = Vector((s * .004, .150, .175)) * k + base - root
                long = way.length * (.50 + .50 * t)
                way.normalize()
                side = way.cross(Vector((1, 0, 0))).normalized()
                rings = []
                for j in range(9):
                    f = j / 8
                    r = .020 * k * sqrt(max(0, 1 - max(0, (f - .25) / .75) ** 2)) * smooth(-.35, .2, f) + .0006
                    at = root + way * (long * f) + side * (-.10 * long * f * f)
                    rings.append([(at + Vector((r * .62 * cos(a), 0, 0)) + side * (r * sin(a)), blend(red, "e4644c", .55 * f)) for a in (tau * m / 9 for m in range(9))])
                self.surface(rings, "head")
        keep(self)
    Creature.save = crowned
    try:
        woodpecker("lineated_woodpecker", k, coat, wing, lambda j, t, u: blend(black, "4f4a55", .4 * abs(u)), lambda t, c: blend(black, white, .85 * (1 - smooth(.05, .09, abs(c - .40))) * smooth(.62, .55, t) * smooth(.3, .4, t)),
                   lambda t, c: blend(white, black, smooth(.34, .40, c)), .130, "f0ead8", claws="77747a", pupil=.42)
    finally:
        Creature.save = keep


# --- Mammals --------------------------------------------------------------------------------------

def agouti():
    m = Mammal("agouti", hips=(.560, .300), chest=(.480, -.200), rump=.262, belly=.232, ribs=.200, head=(.690, -.430), skull=(.128, .128, .178),
               muzzle=(.135, .078, .078, .040), legs=(.125, .046, .048), arms=(.070, .042, .040), tail=(1, .04, .030, .016, -.1), voxel=.0195, triangles=11000, neck=.92, waist=.045, cheeks=.062, feet=(1.3, 2.0), brow=.22)
    brown, orange, dark, pale = "8a5a3a", "c9793c", "4c352b", "d9b080"

    def coat(p, n, own, t):
        # Every hair is ringed, so the coat looks salted, and glows orange over the rump.
        c = blend(brown, dark, .50 * dabs(p.x * 2.6 + p.y * 1.7, p.z * 2.6, 17, 7, .34, .56))
        c = blend(c, pale, .30 * dabs(p.x * 2.6 + p.y * 1.7 + .04, p.z * 2.6 + .05, 17, 7, .22, .34))
        c = blend(c, blend(orange, dark, .25 * dabs(p.x * 2, p.z * 2, 15, 4, .16, .6)), .85 * smooth(.35, -.05, t) * smooth(.9, .4, m.under(p, n, own)))
        c = blend(c, pale, .65 * smooth(.62, .86, m.under(p, n, own)))
        c = blend(c, dark, .85 * m.share(own, "wrist", "foot", "hock", "elbow") * smooth(.24, .12, p.y))
        q = p - m.head
        ring = sqrt(((q.z + .045) / .056) ** 2 + ((q.y - .030) / .050) ** 2)
        c = blend(c, pale, .45 * m.share(own, "head") * (1 - smooth(.8, 1.15, ring)) * smooth(.04, .08, abs(q.x)))
        return blend(c, pale, .55 * m.share(own, "head") * smooth(-.055, -.085, q.y))
    m.cover(coat)
    # Long hair hangs over its rump like a skirt.
    end = m.hips.z
    m.model.fuzz(lambda p, n: p.z > end + .02 and p.y > .44 and n.z > -.2, .085, .0085, lambda p, t: blend(orange, "e0a05c", t) if t > .3 else tone(orange), .030, (0, -.75, .7))
    m.ears(.085, .098, .045, .068, .092, "93684c", "dca58f", lean=.48, back=.18)
    m.eyes(1.08, .28, .031, "2a1c18", .92, z=-.040)
    m.nose((.030, .022, .020), "5b443c", .30)
    m.whiskers(.14, "3f312c", spread=.5, thick=.0024)
    m.claws(("wrist_", "foot_"), .046, "4b3b33", long=.6)
    m.model.save()


def coati():
    m = Mammal("coati", hips=(.500, .380), chest=(.440, -.250), rump=.225, belly=.205, ribs=.190, head=(.620, -.530), skull=(.138, .130, .172),
               muzzle=(.235, .066, .058, .020), legs=(.110, .056, .062), arms=(.080, .056, .062), tail=(8, 1.15, .058, .062, .062, .058, .052, .044, .034, .018, .02), voxel=.0205, triangles=12000, neck=.95, waist=.045, cheeks=.062, feet=(1.5, 1.8), brow=.22)
    brown, dark, white, grizzle = "7d5a45", "49352d", "f8efe0", "bfa284"

    def coat(p, n, own, t):
        c = blend(brown, dark, .40 * smooth(.2, 1, n.y) + fur(p, .20, .40))
        c = blend(c, grizzle, (.70 * smooth(.35, .95, t) * dabs(p.x * 1.8 + p.y, p.z * 1.7, 15, 6, .30, .56) + .3 * smooth(.7, 1, t)) * smooth(-.3, .3, n.y))
        c = blend(c, "c79f74", .55 * smooth(.62, .86, m.under(p, n, own)))
        c = blend(c, dark, .9 * m.share(own, "elbow", "wrist", "knee", "hock", "foot") * smooth(.34, .20, p.y))
        z = p.z - m.tail_at[0].z
        c = blend(c, blend(blend(brown, grizzle, .35), dark, .85 * smooth(-.15, .35, sin(z * 42))), m.share(own, "tail_") * smooth(.03, .10, z))
        q = p - m.head
        h = smooth(.35, .75, m.share(own, "head"))
        # White round the nose, and one white mark above and one below each eye.
        f = blend(brown, dark, .65 * smooth(.06, -.10, q.z))
        f = blend(f, white, .97 * smooth(-.245, -.275, q.z))
        f = blend(f, white, .75 * smooth(-.040, -.065, q.y))
        for z_, y in ((-.045, .078), (-.060, -.022)):
            f = blend(f, white, .95 * (1 - smooth(.65, 1.05, sqrt(((q.z - z_) / .034) ** 2 + ((q.y - y) / .017) ** 2))) * smooth(.035, .06, abs(q.x)))
        return blend(c, f, h)
    m.cover(coat)
    start = m.tail_at[0].z
    m.model.fuzz(lambda p, n: p.z > start + .08 and m.model.skin(p).get("hips", 0) < .3, .042, .0085, lambda p, t: blend(blend(blend(brown, grizzle, .35), dark, .85 * smooth(-.15, .35, sin((p.z - start) * 42))), grizzle, .25 * t), .026, (0, 0, 1.0))
    m.ears(.092, .098, .045, .052, .060, lambda t: blend(dark, white, smooth(.60, .8, t)), "a98370", lean=.62, back=.1)
    m.eyes(.84, .26, .025, "2a1a18", .92, z=-.045)
    m.nose((.040, .030, .030), "2f282c", .30)
    m.whiskers(.12, "3f322d", spread=.5, thick=.0022)
    m.claws(("wrist_", "foot_"), .062, "e2d2b4", long=.75)
    m.model.save()


def mouse_opossum():
    m = Mammal("mouse_opossum", hips=(.145, .110), chest=(.138, -.055), rump=.094, belly=.092, ribs=.080, head=(.200, -.160), skull=(.076, .068, .084),
               muzzle=(.072, .036, .032, .012), legs=(.038, .020, .021), tail=(8, .56, .019, .0125, .011, .010, .008, .004, -.02), voxel=.0066, triangles=10500, neck=1.0, waist=.012, cheeks=.034, feet=(1.4, 1.6), brow=.16, fine=True)
    rust, deep, cream, black, pink = "b8734a", "8f5437", "f6e6c8", "32262a", "e6b0a0"

    def coat(p, n, own, t):
        c = blend(rust, deep, .45 * smooth(.2, 1, n.y) + fur(p, .10, .40))
        c = blend(c, cream, smooth(.55, .72, m.under(p, n, own)) * (1 - m.share(own, "tail_")))
        q = p - m.head
        h = m.share(own, "head")
        c = blend(c, cream, h * smooth(-.012, -.028, q.y + .08 * (q.z + .08)))
        # Dark rings make its big eyes look bigger still.
        ring = sqrt(((q.z + .046) / .036) ** 2 + ((q.y - .018) / .032) ** 2)
        c = blend(c, black, .92 * h * (1 - smooth(.85, 1.15, ring)) * smooth(.022, .042, abs(q.x)))
        c = blend(c, "c99a86", .92 * m.share(own, "tail_") * smooth(.045, .085, p.z - m.tail_at[0].z))
        return blend(c, pink, .9 * m.share(own, "foot", "wrist") * smooth(.042, .026, p.y))
    m.cover(coat)
    m.ears(.056, .054, .014, .056, .082, "a9796a", "d9a294", lean=.55, back=.05)
    m.eyes(.88, .24, .0250, "1c1114", .97, z=-.012)
    m.nose((.0105, .0085, .008), "e29a90", .3)
    m.whiskers(.115, "4b3832", rows=5, spread=.45, thick=.0013)
    m.model.save()


def kinkajou():
    m = Mammal("kinkajou", hips=(.370, .340), chest=(.350, -.210), rump=.190, belly=.182, ribs=.170, head=(.500, -.440), skull=(.150, .136, .150),
               muzzle=(.062, .076, .064, .014), legs=(.098, .054, .058), arms=(.074, .052, .056), tail=(9, 1.02, .058, .058, .056, .054, .052, .048, .042, .020, .02), voxel=.0185, triangles=11500, neck=.98, waist=.035, cheeks=.066, feet=(1.4, 1.6), brow=.12)
    gold, deep, pale, dark = "bd8a50", "93653a", "ecc886", "5c4231"

    def coat(p, n, own, t):
        c = blend(gold, deep, .45 * smooth(.3, 1, n.y) + fur(p, .17, .42))
        # A darker line down the middle of its back.
        c = blend(c, deep, .7 * (1 - smooth(.018, .050, abs(p.x))) * smooth(.4, .8, n.y) * (1 - m.share(own, "head")))
        c = blend(c, pale, .85 * smooth(.56, .80, m.under(p, n, own)) * (1 - m.share(own, "tail_")))
        c = blend(c, dark, .55 * m.share(own, "tail_") * smooth(.6, 1.0, p.z - m.tail_at[0].z))
        q = p - m.head
        c = blend(c, blend(pale, gold, .35), .55 * m.share(own, "head") * smooth(-.02, -.06, q.y))
        return blend(c, "8d6146", .55 * m.share(own, "head") * smooth(-.125, -.165, q.z))
    m.cover(coat)
    m.model.fuzz(lambda p, n: True if n.y > -.4 and p.y > .12 else False, .016, .0040, lambda p, t: blend(coat(p, Vector((0, 1, 0)), {}, 0), "c9955a", .5 * t), .026, (0, -.35, 1.0))
    m.ears(.112, .078, .030, .058, .066, "ab7a4b", "dfae92", lean=.85, back=.05)
    m.eyes(.76, .20, .036, "4a2a1c", .80, z=-.018)
    m.nose((.026, .020, .019), "4a3432", .30)
    m.whiskers(.10, "4b382d", spread=.5, thick=.0020)
    m.claws(("wrist_", "foot_"), .056, "e0cfb0", long=.55)
    m.model.save()


def sloth():
    m = Mammal("sloth", hips=(.420, .310), chest=(.480, -.170), rump=.230, belly=.242, ribs=.222, head=(.610, -.390), skull=(.142, .134, .125),
               muzzle=(.034, .060, .050, .006), legs=(.105, .076, .068), arms=(.100, .082, .068), tail=(1, .06, .060, .040, -.2), voxel=.0205, triangles=11000, neck=.90, waist=.010, cheeks=.040, feet=(1.0, 1.0), brow=.08, hands=False)
    gray, dark, green, face, black = "a0917d", "74675b", "8c9b68", "e3d6bd", "4a3a34"

    def coat(p, n, own, t):
        c = blend(gray, dark, .65 * dabs(p.x * 1.6 + p.y * .6, p.z * 1.2 + p.y * .8, 13, 4, .22, .70) + .15 * smooth(.3, 1, n.y))
        # Algae turn its long hair green.
        c = blend(c, green, .60 * dabs(p.x * 1.1, p.z * 1.4 + p.y * .4, 6, 4, .42, .46) * smooth(-.1, .5, n.y))
        q = p - m.head
        h = smooth(.35, .75, m.share(own, "head"))
        f = blend(face, "cdbda0", .5 * smooth(.04, .10, q.y))
        stripe = (1 - smooth(.014, .025, abs(q.y - .010 + .32 * max(0, abs(q.x) - .045)))) * smooth(.030, .048, abs(q.x))
        f = blend(f, black, .92 * stripe)
        f = blend(f, black, .7 * smooth(-.128, -.145, q.z) * smooth(.050, .030, abs(q.x)) * smooth(-.075, -.05, q.y))
        return blend(c, f, h * smooth(.03, -.035, q.z))
    m.cover(coat)
    m.model.fuzz(lambda p, n: (p - m.head).z > -.02 and p.y > .10, .062, .0062, lambda p, t: blend(blend(gray, dark, .45 + .4 * sin(p.x * 90 + p.z * 50)), blend("c3b49b", green, .5 + .5 * sin(p.x * 23 + p.z * 19)), t), .030, (0, -.7, .9))
    m.eyes(.62, .10, .0195, "2c1d1b", .92, z=-.02)
    m.nose((.030, .022, .018), "3a2d2c", .30)
    # A mouth that always seems to smile.
    m.smile("5d463c", 1.0, .55)
    # Three long hooks on every foot.
    for bone in ("wrist_", "foot_"):
        for side in "lr":
            at = m.model.at(bone + side)
            for k in (-1, 0, 1):
                a = Vector((at.x + k * .034, .052, at.z - .030))
                m.model.tube(bone + side, [a, a + Vector((0, .012, -.075)), a + Vector((0, -.012, -.140)), a + Vector((0, -.050, -.165))], [.0155, .0130, .0090, .0020], "ded0b0", 9)
    m.model.save()


# --- Lizards and a frog ---------------------------------------------------------------------------

def lizard(name, spine, core, thick, coat, legs, *, voxel, triangles=11000, grip=28, toes=(4, .10, .0095), claw=None, eye=(.86, .34, -.36), eye_at=1, eye_r=.018, iris="d9a33e", wide=1.0, tall=1.0, bulges=()):
    c = Chain(name, spine, core, thick, voxel, triangles, coat, legs=legs, grip=grip, wide=wide, tall=tall, steps=7, bulges=bulges)
    c.toes(toes[0], toes[1], toes[2], coat(Vector((.2, .02, legs[0][7])), Vector((0, 1, 0)), {"shin0_l": 1}, .3), spread=.85)
    m = c.model
    for s in (-1, 1):
        at, way = m.seat((s * eye[0], eye[1], eye[2]), c.points[eye_at] + Vector((0, eye_r * .7, 0)), eye_r * .55)
        m.eye("head", at, way, eye_r, iris, .52)
    return c


def fins(c, z0, z1, tall, wide, color, *, points=0, lean=.5, lift=-.004, bone=None):
    """A crest along the back. With "points" it is a row of spines, and otherwise a sail."""
    m = c.model
    if points:
        for i in range(points):
            t = i / (points - 1)
            z = z0 + (z1 - z0) * t
            a = m.on_skin(Vector((0, 0, z)), (0, 1, 0), lift)
            if a:
                h = tall(t)
                m.tube(bone or c.holder(z), [a, a + Vector((0, h * .6, h * lean * .4)), a + Vector((0, h, h * lean))], [wide * (.6 + .4 * h / max(tall(0), .001)), wide * .55, wide * .08], color, 7, .6)
        return
    rows = []
    for i in range(46):
        t = i / 45
        z = z0 + (z1 - z0) * t
        a = m.on_skin(Vector((0, 0, z)), (0, 1, 0), lift)
        if a:
            rows.append((a, tall(t), color(t)))
    rings = []
    for k, (a, h, c_) in enumerate(rows):
        ring = []
        for j in range(12):
            u = tau * j / 12
            f = .5 - .5 * cos(u)
            ray = blend(c_, tone(c_, .68), .7 * smooth(.3, .9, sin(k * 1.9)))
            ring.append((a + Vector((wide * (1 - .85 * f) * sin(u), h * f, h * lean * f)), ray))
        rings.append(ring)
    m.surface(rings, lambda p: {bone or c.holder(p[2]): 1})


def green_iguana():
    green, deep, pale, band, tan = "82ad52", "5a8242", "cddc9c", "4b4a40", "b39a63"
    spine = ((.275, -.560), (.285, -.450), (.250, -.330), (.215, -.180), (.205, .0), (.195, .180), (.170, .330), (.135, .500), (.100, .690), (.070, .880), (.048, 1.070), (.032, 1.260), (.022, 1.430))

    def thick(t):
        if t < .14:
            return .052 + .034 * smooth(0, .07, t)
        if t < .47:
            return .070 + .044 * sin(pi * smooth(.12, .50, t))
        return .066 * (1 - (t - .47) / .53) ** 1.05 + .006

    def coat(p, n, own, t):
        c = blend(green, deep, .50 * dabs(p.x * 2.4 + p.y, p.z * 3.6, 17, 11, .42, .38) + .20 * smooth(.4, 1, n.y))
        c = blend(c, pale, .75 * smooth(-.1, -.7, n.y))
        if t > .44:
            c = blend(blend(c, tan, .35 * smooth(.5, .9, t)), band, .82 * smooth(.15, .6, sin((t - .44) * 74)))
        c = blend(c, band, .40 * smooth(.45, .85, sin(p.z * 34 + .6)) * smooth(.16, .22, t) * smooth(.46, .40, t) * smooth(-.4, .2, n.y))
        return blend(c, pale, .45 * smooth(.10, .02, t))
    legs = ((-.185, .070, .200, .175, .165, -.205, .195, -.285, .034), (.185, .068, .185, .200, .165, .110, .205, .215, .042))
    c = lizard("green_iguana", spine, 4, thick, coat, legs, voxel=.0145, toes=(5, .085, .0085), eye_r=.0205, iris="d99a3a", tall=lambda t: 1.10, wide=lambda t: .86 if t < .14 else 1.0,
               bulges=(("head", (0, .205, -.445), .040, (.45, 1.5, 1.0)), ("head", (0, .180, -.415), .036, (.38, 1.4, 1.0))))
    m = c.model
    # A row of spines from the neck to the tail, longest over the shoulders.
    fins(c, -.375, .62, lambda t: .088 * (1 - smooth(.15, 1, t)) * smooth(-.15, .12, t) + .012, .0095, "a8bd72", points=38, lean=.55)
    for s in (-1, 1):
        # One big round scale below the ear.
        at = m.on_skin(Vector((0, .238, -.435)), (s, 0, 0), .000)
        m.orb("head", at, (.006, .0205, .0205), blend(pale, "ece8c8", .4), n=16)
        ear = m.on_skin(Vector((0, .278, -.405)), (s, 0, 0), -.001)
        m.orb("head", ear, (.003, .012, .011), "5f6a48", n=12)
    m.save()


def striped_basilisk():
    brown, dark, cream, olive = "7e6145", "49392e", "f1dc9a", "8d8450"
    spine = ((.190, -.330), (.205, -.260), (.185, -.180), (.160, -.090), (.150, .0), (.140, .095), (.120, .180), (.100, .290), (.082, .410), (.066, .540), (.050, .680), (.036, .820), (.026, .950))

    def thick(t):
        if t < .13:
            return .030 + .018 * smooth(0, .07, t)
        if t < .42:
            return .038 + .015 * sin(pi * smooth(.10, .46, t))
        return .036 * (1 - (t - .42) / .58) ** 1.05 + .0035

    def coat(p, n, own, t):
        c = blend(blend(brown, olive, .35), dark, .45 * dabs(p.x * 5 + p.y * 2, p.z * 6, 15, 10, .4, .36))
        c = blend(c, dark, .75 * smooth(.35, .8, sin(p.z * 46)) * smooth(.15, .7, n.y) * smooth(.16, .22, t))
        # A bright stripe from the lip, and another from the eye down its side.
        y = c_line(p.z)
        body = 1 - sum(w for b, w in own.items() if b.startswith(("leg", "shin")))
        c = blend(c, cream, .96 * (1 - smooth(.0050, .0085, abs(p.y - y - .020))) * smooth(.62, .48, t) * body)
        c = blend(c, cream, .90 * (1 - smooth(.0045, .008, abs(p.y - y + .012))) * smooth(.30, .22, t) * body)
        c = blend(c, "e3d3a2", .8 * smooth(-.35, -.8, n.y))
        return blend(c, dark, .6 * smooth(.2, .7, sin(t * 90)) * smooth(.48, .56, t))

    def c_line(z):
        for (y0, z0), (y1, z1) in zip(spine, spine[1:]):
            if z <= z1:
                return y0 + (y1 - y0) * max(0, (z - z0) / (z1 - z0))
        return spine[-1][0]
    legs = ((-.085, .034, .150, .090, .110, -.100, .100, -.155, .0150), (.095, .034, .135, .125, .130, .010, .135, .120, .0205))
    c = lizard("striped_basilisk", spine, 4, thick, coat, legs, voxel=.0082, grip=50, toes=(4, .062, .0046), eye_r=.0125, iris="d9a944")
    m = c.model
    # A sail on the back of his head, and low ones on his back and his tail.
    fins(c, -.262, -.165, lambda t: .078 * sin(pi * min(1, .18 + .82 * t)) ** .8, .0060, lambda t: blend(brown, cream, .25), lean=.55, bone="head")
    fins(c, -.110, .110, lambda t: .030 * sin(pi * (.1 + .8 * t)) + .003, .0042, lambda t: tone(brown), lean=.35)
    fins(c, .200, .560, lambda t: .022 * sin(pi * (.1 + .85 * t)) + .002, .0036, lambda t: tone(brown), lean=.35)
    # Fringes on the long hind toes hold it up on the water.
    m.save()


def red_eyed_frog():
    green, deep, blue, yellow, orange, cream = "6fb63f", "4d9134", "3a62a8", "f0dc72", "ec7a35", "f7f1e0"

    def coat(p, n):
        c = blend(green, deep, .35 * dabs(p.x * 2.4, p.z * 1.8, 3, 3, .30, .34) * smooth(.2, .7, n.y))
        # Blue sides crossed by yellow bars, which it hides while it sleeps.
        side = smooth(.30, .10, n.y) * smooth(-.18, -.12, p.z) * smooth(.06, .09, abs(p.x))
        c = blend(c, blend(blue, yellow, .96 * smooth(.35, .75, sin(p.z * 72 + 1.0))), side)
        return blend(c, cream, smooth(-.20, -.50, n.y))
    frog("red_eyed_frog", .92, coat, lambda t: blend(blend(green, blue, .55 * smooth(.10, .0, t) + .5 * smooth(.35, .2, abs(t - .15))), orange, smooth(.72, .88, t)), cream, "cf2f28", slim=.80, pads=.0190, toe=orange)


# --- Bugs -----------------------------------------------------------------------------------------

def leafcutter_ant():
    """Bigger than life, so that a gnome can see what it carries."""
    rust, dark, green = "a4522f", "6b3423", "7fb04a"
    b = Bug("leafcutter_ant", length=.115, width=.046, height=.036, clear=.030, feet=((.052, -.062), (.064, -.004), (.058, .060)), thick=.0030, hips=[-.20, -.06, .08], cases=False, head=(.052, -.046))
    m = b.model
    for i in range(6):
        t = i / 5
        m.ball("body", (0, .048 + .003 * sin(pi * t), -.030 + .042 * t), .0105 - .003 * t, (1, 1, 1))
    m.ball("body", (0, .044, .020), .0062)
    m.ball("body", (0, .044, .030), .0058)
    for i in range(6):
        t = i / 5
        m.ball("body", (0, .046 - .003 * t, .040 + .026 * t), .0165 * sin(pi * (.28 + .60 * t)), (1.08, 1, 1))
    for s in (-1, 1):
        # A head shaped like a heart, full of the muscles of its jaws.
        m.ball("head", (s * .0105, .056, -.050), .0165, (1, .86, 1))
        m.ball("head", (s * .0060, .050, -.066), .0110, (1, .85, 1))
    m.flesh(.0026, 6500, lambda p, n, own: blend(blend(rust, dark, .45 * smooth(.2, .9, n.y) * (.5 + .5 * sin(p.z * 240))), "c97a4a", .4 * smooth(.0, -.6, n.y)), grip=200)
    for s in (-1, 1):
        m.orb("head", b.brow + Vector((s * .0235, .006, -.012)), (.0032, .0042, .0042), "221a1c", n=10)
        a = Vector((s * .0075, .046, -.072))
        m.tube("head", [a, a + Vector((s * .0075, -.002, -.010)), a + Vector((-s * .0010, -.003, -.019))], [.0036, .0032, .0007], dark, 8)
        for z in (-.020, -.004, .010):
            # Spines on its back help to hold the leaf.
            m.tube("body", [Vector((s * .005, .057, z)), Vector((s * .011, .070, z + .004))], [.0022, .0003], dark, 6)
    b.legs(rust, dark, thigh=1.25)
    b.feelers(((0, 0, 0), (.016, .016, -.016), (.022, .010, -.046)), (.0020, .0016, .0018), dark)
    # A piece of leaf, cut in a curve and held up like a sail.
    rings = []
    for i in range(22):
        t = i / 21
        wide = .052 * sqrt(max(0, 1 - (2 * t - 1) ** 2)) * (1 - .30 * (1 - t)) + .0006
        y = .056 + .105 * t
        ring = []
        for j in range(22):
            a = tau * j / 22
            x = cos(a)
            vein = max(1 - smooth(.03, .07, abs(x + .1)), (1 - smooth(.06, .14, abs((t * 5 + abs(x + .1) * 1.3) % 1 - .5))) * .7)
            c = blend(blend(green, "5f8f38", .4 * smooth(.3, .9, abs(x))), "c3d98a", .6 * vein)
            ring.append((Vector((x * wide * .35 + .010 * sin(t * 3), y, -.030 + x * wide + .012 * t + .0)) + Vector((.0013 * sin(a) + .006 * x * x, 0, 0)), c))
        rings.append(ring)
    m.surface(rings, "head")
    m.save()


def harlequin_beetle():
    black, red, cream = "332c30", "cf5a3a", "dcd49a"

    def case(u, a):
        # Bold curls of red and cream on black, the same on both sides.
        x, y = a * 1.15, u * 3.1
        d = min(abs(sqrt((x - .48) ** 2 + (y - .62) ** 2) - .30), abs(sqrt((x - .52) ** 2 + (y - 1.42) ** 2) - .32), abs(sqrt((x - .46) ** 2 + (y - 2.25) ** 2) - .30))
        c = blend(black, red, 1 - smooth(.055, .085, d))
        e = min(sqrt((x - .48) ** 2 + (y - .62) ** 2), sqrt((x - .52) ** 2 + (y - 1.42) ** 2), sqrt((x - .46) ** 2 + (y - 2.25) ** 2))
        c = blend(c, cream, .95 * (1 - smooth(.10, .15, e)))
        c = blend(c, cream, .92 * (1 - smooth(.03, .055, abs(x - .10 - .05 * sin(y * 4)))) * smooth(.12, .3, y))
        return blend(c, cream, .92 * (1 - smooth(.03, .06, abs(x - 1.02 + .06 * sin(y * 5)))))

    def shield(u, a):
        c = blend(black, red, .95 * (1 - smooth(.07, .12, abs(a - .42 - .10 * sin(u * 9)))))
        return blend(c, cream, .92 * (1 - smooth(.04, .08, abs(a - .16))) * smooth(.95, .8, u))
    L, W = .330, .135
    # Its front legs are longer than its body.
    longhorn("harlequin_beetle", L, W, .070, (.480, .0050, lambda i, t: blend(black, cream, .8 * smooth(.22, .08, t))), case, shield, lambda t: blend(black, red, .85 * (1 - smooth(.10, .17, abs(t - .5)))),
             feet=((.215, -.255), (.142, .020), (.128, .165)), knob=.16, clear=.028, foot=black, thick=.0074)


def hercules_beetle():
    L, W, H = .400, .190, .130
    b = Bug("hercules_beetle", length=L, width=W, height=H, clear=.034, feet=((.158, -.175), (.182, .020), (.158, .195)), thick=.0092, hips=[-.20, .02, .18], head=(.034 + H * .34, -L * .45))
    olive, black, shine, hair = "a9a457", "2b272c", "5a5158", "cf9a55"
    floor = .034 + H * .24

    def case(u, a):
        c = blend(olive, "8a8a4a", .4 * smooth(.3, .9, sin(u * 7 + a * 5)))
        # Black drops on olive green. On damp nights the whole shell turns black.
        for z, turn, r in ((.30, .34, .060), (.42, .66, .050), (.56, .30, .045), (.68, .60, .060), (.80, .36, .042), (.22, .70, .038), (.50, .50, .026)):
            c = blend(c, black, 1 - smooth(.8, 1.15, sqrt((u - z) ** 2 + (.40 * (a - turn)) ** 2) / r))
        c = blend(c, black, .95 * (1 - smooth(.90, 1.1, u / .13 + a / .22)))
        return blend(c, black, .9 * smooth(.88, .97, a) + .9 * (1 - smooth(.02, .045, a)))
    for side, s in SIDES:
        b.dome("case_" + side, -L * .10, L * .50, W * .5, floor, .034 + H, case, square=2.7, split=s, rows=60, around=70, peak=.42)
    b.dome("body", -L * .16, L * .49, W * .46, floor, .034 + H * .90, lambda u, a: tone(black), square=2.5, belly=.42)
    b.dome("body", -L * .43, -L * .06, W * .475, floor, .034 + H * 1.02, lambda u, a: blend(black, shine, .7 * smooth(.30, .0, abs(a - .46))), square=2.4, peak=.62, rows=40, around=52)
    b.dome("head", -L * .54, -L * .36, W * .22, floor, .034 + H * .58, lambda u, a: blend(black, shine, .3), square=2.6, belly=.7)
    m = b.model
    # The great horn that grows from its shield, with gold velvet below, and the lower one from its head.
    root = Vector((0, .034 + H * .92, -L * .34))
    path = [root, root + Vector((0, .030, -.090)), root + Vector((0, .024, -.190)), root + Vector((0, -.010, -.285)), root + Vector((0, -.042, -.330))]
    m.tube("body", path, [.040, .026, .0190, .0125, .0030], lambda t: blend(black, shine, .4 * smooth(.2, .8, t)), 16, .82, side=(1, 0, 0))
    for s in (-1, 1):
        a = path[1].lerp(path[2], .7) + Vector((s * .012, -.004, 0))
        m.tube("body", [a, a + Vector((s * .012, -.012, -.014))], [.0085, .0012], black, 9)
    for i in range(46):
        t = i / 45
        k = min(3, int(t * 3.4))
        a = path[k].lerp(path[k + 1], min(1, t * 3.4 - k)) + Vector((.008 * (i % 3 - 1), -.018 * (1 - .5 * t), 0))
        m.tube("body", [a, a + Vector((.003 * (i % 3 - 1), -.016, -.004))], [.0030, .0005], hair, 5)
    low = b.brow + Vector((0, H * .10, -L * .07))
    m.tube("head", [low, low + Vector((0, -.002, -.080)), low + Vector((0, .030, -.165)), low + Vector((0, .078, -.212))], [.0190, .0140, .0105, .0020], lambda t: blend(black, shine, .3), 13)
    for z, h in ((-.095, .020), (-.140, .018)):
        a = low + Vector((0, .008 + (.012 if z < -.1 else 0), z))
        m.tube("head", [a, a + Vector((0, h, .003))], [.0070, .0010], black, 8)
    b.eye(W * .205, H * .06, -L * .020, (.0105, .0110, .0115), "6b4a34")
    b.membranes(L * .64, W * .40)
    b.legs(black, thigh=1.75, spines=3)
    b.feelers(((0, 0, -.004), (.026, .000, -.016), (.040, .002, -.026)), (.0038, .0032, .0030), "5b3a30", club=.024)
    m.save()


def melipona():
    black, gold, amber = "3a2f2c", "d99c4a", "a86c36"
    waist = .002

    def body(t, n, p):
        if p.z < -.044:
            return blend(black, gold, .75 * smooth(.35, .1, abs(n.x)) * smooth(.3, -.3, n.y))
        if p.z < waist:
            return blend(black, amber, .4 * smooth(.2, .9, n.y))
        # Narrow yellow rings round a dark abdomen.
        return blend(black, "ecc25a", .92 * smooth(.72, .92, sin((p.z - waist) * 330)))
    clear = lambda t, v: blend("e9dcc2", "a5834f", .8 * smooth(.84, .97, abs(sin(v * 4 + t * 2.6))) + .35 * smooth(.9, 1, abs(v)))

    def coat(m):
        m.fuzz(lambda p, n: -.046 < p.z < waist, .0056, .0012, lambda p, t: blend(amber, "f0c878", t), .0034, (0, .1, .9))
        m.fuzz(lambda p, n: p.z < -.050 and n.y > .1, .0032, .0010, lambda p, t: blend(black, gold, t), .0054, (0, .3, .1), 7)
    y = .046
    b = Flier("melipona", length=.122, thick=.0235, clear=y, body=body, head=1.04, eye=.95, after=coat, shape=[
        ("body", (0, y + .003, -.022), .0260, (1.02, 1, .98)), ("body", (0, y - .002, .002), .0125, (1, 1, 1)),
        ("tail", (0, y - .003, .024), .0240, (1.05, .90, 1.0)), ("tail", (0, y - .007, .042), .0220, (1.05, .88, 1.1)), ("tail", (0, y - .012, .058), .0140, (1, .88, 1.15))], wings=[
        (-.022, .118, -.10, lambda t: leaf(t, .10, .22, .6, .2), clear, clear), (-.002, .080, -.42, lambda t: leaf(t, .12, .22, .55, .2), clear, clear)])
    b.legs("4a3830", .0046)
    # Balls of pollen on her hind legs.
    for s in (-1, 1):
        b.model.orb("body", Vector((s * .040, .020, .012)), (.0088, .0110, .0100), "eec04e", n=12)
    b.feelers(.042, .0026, "4a3830", spread=.8)
    b.model.save()


def blue_morpho():
    blue, sky, black, brown = "2f7fd6", "6db4ee", "2a2630", "7b5c45"

    def fore(t, v):
        c = blend(blend(blue, sky, .55 * (.5 + .5 * sin(t * 7 + v * 2))), "8d86b8", .25 * smooth(.3, .0, t))
        c = blend(c, black, max(smooth(.78, .90, t + .06 * v), .95 * smooth(-.80, -.95, v), .85 * smooth(.92, 1.0, v)))
        for at, over in ((.90, -.30), (.915, .10), (.90, .42)):
            c = blend(c, "f3f0e8", 1 - smooth(.7, 1.1, sqrt((t - at) ** 2 + (.20 * (v - over)) ** 2) / .018))
        return c

    def hind(t, v):
        c = blend(blue, sky, .5 * (.5 + .5 * sin(t * 6 - v * 2)))
        return blend(c, black, max(smooth(.84, .92, t), .9 * smooth(.86, .98, v), .5 * smooth(.25, .05, t)))

    def under(spots):
        def paint(t, v):
            c = blend(brown, "4f3a30", .5 + .5 * sin(t * 15 + 3 * v))
            c = blend(c, "c9a987", .6 * (1 - smooth(.02, .05, abs(t - .82 + .05 * v))))
            for at, over, wide in spots:
                d = sqrt((t - at) ** 2 + (.30 * (v - over)) ** 2) / wide
                c = blend(c, "e6cf9d", 1 - smooth(1.0, 1.15, d))
                c = blend(c, "2d2528", 1 - smooth(.74, .88, d))
                c = blend(c, "b9562f", .8 * (1 - smooth(.42, .55, d)))
                c = blend(c, "f6f1e2", 1 - smooth(.14, .24, d))
            return c
        return paint
    b = Flier("blue_morpho", fine=(100, 76), length=.190, thick=.0130, clear=.036, body=lambda t, n, p: blend(black, "5b4a48", .6 * smooth(.3, .9, sin(t * 40))), wings=[
        (-.032, .275, .44, lambda t: leaf(t, .15, .44, .74, .10), fore, under(((.62, -.30, .060), (.60, .25, .050)))),
        (.000, .220, -.60, lambda t: tuple(r * (1 + .025 * sin(t * 40) * smooth(.5, .7, t)) for r in leaf(t, .56, .60, .64, .30)), hind, under(((.55, -.40, .070), (.62, .05, .058), (.60, .45, .055))))])
    b.legs("3a3034", .0018)
    b.feelers(.082, .0018, "3a3034", club=1.0)
    b.model.save()


ALL = [osprey, brown_pelican, magnificent_frigatebird, spoonbill, keel_toucan, spectacled_owl, scarlet_macaw, lineated_woodpecker,
       agouti, coati, mouse_opossum, kinkajou, sloth, green_iguana, striped_basilisk, red_eyed_frog,
       leafcutter_ant, harlequin_beetle, hercules_beetle, melipona, blue_morpho]
