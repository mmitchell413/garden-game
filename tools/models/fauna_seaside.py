"""The animals of Seaside Terrace. See critter.py, and the files for birds, mammals and bugs, whose
builds they share."""
from critter import Creature, Vector, atan2, blend, cos, dabs, pi, sin, sqrt, tau
from fauna_birds import Bird, disc, owl_face, woodpecker
from fauna_bugs import SIDES, Bug
from fauna_cold import Chain, bead
from fauna_mammals import Mammal, fur, mouse
from fauna_prairie import mantis
from kit.core import smooth, tone


def tufts(bird, x, y, z, long, wide, color, dark, out=.45, back=.35, count=4):
    """Ears of feathers on an owl. They are for show, and hear nothing."""
    for s in (-1, 1):
        for i in range(count):
            # Broad where they grow out of the crown, and pointed at the tip.
            t = i / max(1, count - 1)
            root = bird.head + Vector((s * (x + wide * .22 * (t - .5)), y - .10 * long - t * wide * .20, z + .010 * i))
            way = Vector((s * (out + .12 * t), 1, back)).normalized()
            side = Vector((1, 0, 0)) - way * way.x
            side.normalize()
            over = side.cross(way)
            size = long * (1.12 - .26 * t)
            rings = []
            for k in range(13):
                h = k / 12
                half = wide * .80 * (1 - h) ** .95 * (1 - .2 * t) + .0012
                rings.append([(root + way * size * (h * 1.2 - .2) + side * (half * cos(a)) + over * (half * .42 * sin(a)) + Vector((-s * .10 * size * h * h, 0, 0)), blend(color, dark, smooth(.30, .75, h) * (.30 + .55 * smooth(.2, .8, abs(sin(a * 2.5 + i)))) + .3 * smooth(.7, 1, h))) for a in (tau * j / 16 for j in range(16))])
            bird.model.surface(rings, "head")


def brows(bird, color, wide=.024, long=.066, yaw=.76, up=.40):
    """The ridge over its eyes that gives an eagle its stern look."""
    for s in (-1, 1):
        at, _ = bird.model.seat((s * yaw, up, -.66), bird.head + Vector((0, .026, -.05)), .006)
        bird.model.tube("head", [at + Vector((0, -.014, -long)), at + Vector((s * .010, 0, 0)), at + Vector((s * .006, .010, long * 1.05))], [wide * .35, wide, wide * .3], color, 9)


# --- Birds ----------------------------------------------------------------------------------------

def yellow_legged_gull():
    b = Bird("yellow_legged_gull", height=1.45, tilt=22, length=.98, girth=.245, head=(1.16, -.52), skull=(.152, .150, .185),
             tail=(.34, .26, 7), wing=(1.95, .58, 5, .62), legs=.36, grip=.035, hip=.04, voxel=.0205, triangles=10500, thighs=.30)
    white, gray, black, shade = "faf6ee", "a3acb8", "35333d", "dcdde0"

    def coat(p, n, own):
        u, a = b.where(p)
        across = atan2(p.x, (p - b.middle).dot(b.back)) / tau
        back = blend(gray, "929ba9", .5 * dabs(across, u, 11, 8, .42, .30))
        c = blend(back, blend(white, shade, .35 * dabs(across, u, 14, 9, .30, .40)), max(smooth(.26, .36, a), smooth(.24, .34, u), smooth(-.36, -.44, u)))
        head = smooth(.3, .7, own.get("head", 0) + own.get("neck", 0))
        return blend(c, blend(white, shade, .30 * dabs(p.x * 3, p.z * 3 + p.y, 5, 5, .16, .5)), head)
    b.cover(coat)

    def wing(t, c):
        col = blend(gray, "8f98a6", .5 * dabs(c, t, 3.8, 9, .40, .32))
        # White tips along the edge, then black fingers with white spots.
        col = blend(col, white, .95 * smooth(.09, .03, c) * smooth(.30, .42, t))
        col = blend(col, black, smooth(.66, .72, t))
        return blend(col, white, .95 * smooth(.70, .75, t) * (1 - smooth(.28, .42, abs((t * 17) % 1 - .5))) * smooth(.62, .30, c))
    b.folded(wing, 1.75, .92, (-.52, .20))
    b.fan(lambda k, t, u: tone(white))
    b.open(lambda t, c: blend(blend(blend(gray, "929ba9", .3 * (.5 + .5 * sin(c * 34))), white, .95 * smooth(.86, .93, c) * smooth(.80, .7, t)), blend(black, white, .9 * (1 - smooth(.012, .03, abs(t - .955)))), smooth(.74, .82, t + .10 * (c - .5))),
           lambda t, c: blend(white, blend("b9bec7", black, smooth(.80, .88, t)), .8 * max(smooth(.5, .72, c) * smooth(.3, .5, t), smooth(.80, .88, t))), sweep=.20)
    b.eyes(.98, .034, .031, "ead27a", .44, depth=.58, z=-.045)
    # A ring of red skin round the eye.
    for s in (-1, 1):
        at, look = b.model.seat((s * sin(.98), 0, -cos(.98)), b.head + Vector((0, .034, -.045)), .012)
        side = look.cross(Vector((0, 1, 0))).normalized()
        over = side.cross(look)
        ring = [at + (side * cos(a) + over * sin(a)) * .036 + look * .006 for a in (tau * i / 16 for i in range(17))]
        b.model.tube("head", ring, [.0062] * 17, "d2553a", 6)
    b.bill(.215, .056, "f0bd3f", hook=.052, tip="f4d070", y=-.022, wide=.56)
    # The red spot that a chick pecks at when it is hungry.
    for s in (-1, 1):
        b.model.orb("head", b.head + Vector((s * .013, -.046, -.318)), (.011, .013, .024), "cc3f2f", n=12)
    b.feet("f0bd3f", claw="4a4145", toes=(-.52, 0, .52, pi), reach=.155, thick=.019, nail=.4)
    for side in "lr":
        # Webs between the toes.
        foot = b.model.at("foot_" + side)
        for turn in (-.52, 0):
            rings = []
            for i in range(8):
                t = i / 7
                p, q = (foot + Vector((sin(w), 0, -cos(w))) * (.02 + .125 * t) for w in (turn, turn + .52))
                mid = foot + Vector((sin(turn + .26), 0, -cos(turn + .26))) * (.02 + .120 * t)
                rings.append([(v + Vector((0, h, 0)), "e2aa3a") for v, h in ((p, .013), (mid, .012), (q, .013), (q, .004), (mid, .003), (p, .004))])
            b.model.surface(rings, "foot_" + side)
    b.model.save()


def owl(name, *, height, tilt, length, girth, head, skull, tail, wing, legs, voxel, face, dish, coat, fold, fan, top, under, iris, eye, pupil, bill, feet, ears=None, tuck=(-.56, .34), thighs=.40, yaw=.44, lift=.003, flank=.35):
    """What the owls here share. "coat" gets the place on the body in the ways that it needs."""
    b = Bird(name, height=height, tilt=tilt, length=length, girth=girth, head=head, skull=skull, tail=tail, wing=wing, legs=legs, voxel=voxel, triangles=11000, thighs=thighs, flank=flank)

    def paint(p, n, own):
        u, a = b.where(p)
        across = atan2(p.x, (p - b.middle).dot(b.back)) / tau
        d, turn, q = disc(b, p, *face)
        h = own.get("head", 0) + .4 * own.get("neck", 0)
        return coat(u, a, across, own.get("leg_l", 0) + own.get("leg_r", 0), h, d, turn, q)
    b.cover(paint, owl_face(b, *face, dish))
    b.folded(fold, tuck=tuck)
    b.fan(fan)
    b.open(top, under)
    b.eyes(yaw, lift, eye, iris, pupil)
    b.bill(*bill)
    b.feet(feet[0], toes=(-.4, .3, pi - .3, pi + .4), reach=feet[1], thick=feet[2])
    if ears:
        tufts(b, *ears)
    b.model.save()


def scops_owl():
    gray, dark, pale, warm = "a08d7d", "4c3d38", "e8dcc8", "b58a66"

    def coat(u, a, across, legs, h, d, turn, q):
        front = smooth(.42, .58, a)
        # Like bark: thin dark streaks over a fine crumble of gray and brown.
        c = blend(gray, warm, .55 * dabs(across, u, 9, 7, .4, .4))
        c = blend(c, pale, (.20 + .35 * front) * dabs(across + .03, u, 24, 19, .34, .24))
        c = blend(c, dark, .88 * dabs(across, u + .02, 17, 6, .11, .66))
        c = blend(c, dark, .20 * dabs(across, u, 34, 24, .40, .16))
        c = blend(c, pale, .5 * legs)
        if h > .3:
            crown = blend(blend(gray, warm, .4), dark, .85 * dabs(q.x * 3.4, q.z * 2 + q.y, 6, 5, .13, .6))
            c = blend(c, crown, smooth(.3, .6, h) * smooth(-.12, -.02, q.y))
            if q.z < -.02:
                plate = blend(blend(gray, pale, .55), dark, .42 * smooth(.2, .9, sin(d * 26)))
                plate = blend(plate, pale, .8 * smooth(.036, .014, abs(q.x)) * smooth(-.08, -.03, q.y))
                c = blend(c, plate, 1 - smooth(.90, 1.02, d))
                c = blend(c, dark, .30 * (1 - smooth(.05, .16, abs(d - 1.05))) * smooth(.04, .07, abs(q.x)))
        return c

    def fold(t, c):
        col = blend(blend(gray, warm, .4), dark, .85 * dabs(c, t, 5, 6, .11, .6))
        col = blend(col, dark, .5 * smooth(.55, .7, t) * smooth(.2, .8, sin(t * 40)))
        return blend(col, pale, .95 * dabs(c + .5, t, 3, 7, .20, .32) * smooth(.62, .80, c) * smooth(.62, .4, t))
    owl("scops_owl", height=.70, tilt=80, length=.44, girth=.145, head=(.565, -.045), skull=(.142, .122, .132), tail=(.13, .11, 5), wing=(.88, .32, 6, .28), legs=.070, voxel=.0120, face=(.060, -.004, .080), dish=.012,
        coat=coat, fold=fold, fan=lambda k, t, u: blend(blend(gray, warm, .4), dark, .6 * smooth(.5, .95, sin(t * 21))),
        top=lambda t, c: blend(blend(blend(gray, warm, .4), dark, .75 * dabs(t, c, 11, 7, .32, .28)), pale, .5 * dabs(t, c + .06, 11, 7, .26, .10)), under=lambda t, c: blend(pale, gray, .7 * smooth(.3, .9, sin(c * 20))),
        iris="f0c23e", eye=.037, pupil=.44, bill=(.020, .019, "4a4146", .026, None, -.022), feet=("c9b7a2", .062, .0105), ears=(.086, .092, .010, .078, .050, blend(gray, warm, .4), dark, .45, .35, 3), tuck=(-.46, .16), thighs=.36)


def eagle_owl():
    tawny, dark, black, pale = "b98a57", "5d4335", "37292a", "e9d3ae"

    def coat(u, a, across, legs, h, d, turn, q):
        front = smooth(.40, .60, a)
        base = blend(blend(tawny, dark, .45), tawny, front)
        c = blend(base, pale, .30 * dabs(across + .04, u + .05, 13, 10, .40, .30))
        # Bold black streaks on the breast, thinner toward the belly, over fine bars.
        c = blend(c, dark, .45 * dabs(across, u, 26, 24, .44, .16) * front)
        c = blend(c, black, .90 * dabs(across, u, 14, 6, .20 + .10 * smooth(.0, .3, u), .58))
        c = blend(c, blend(tawny, pale, .35), .8 * legs)
        # A white bib shows when it calls.
        c = blend(c, "f6ecd9", .90 * (1 - smooth(.012, .055, abs(u - .35 + 6 * (.5 - abs(across)) ** 2))) * smooth(.70, .84, a) * smooth(.75, .4, h))
        if h > .3:
            crown = blend(blend(tawny, dark, .35), black, .85 * dabs(q.x * 2.2, q.z * 1.5 + q.y * 1.2, 7, 5, .18, .5))
            c = blend(c, crown, smooth(.3, .6, h) * smooth(-.16, -.02, q.y))
            if q.z < -.03:
                plate = blend(blend(tawny, pale, .55), dark, .34 * smooth(.1, .9, sin(d * 22)))
                plate = blend(plate, "f3e6cf", .9 * smooth(.075, .03, abs(q.x)) * smooth(.10, .02, abs(q.y + .015)))
                c = blend(c, plate, 1 - smooth(.90, 1.0, d))
                c = blend(c, black, .85 * (1 - smooth(.03, .10, abs(d - 1.03))) * smooth(.06, .10, abs(q.x)))
        return c

    def fold(t, c):
        col = blend(blend(tawny, dark, .30), black, .80 * dabs(c, t, 4, 7, .18, .56))
        col = blend(col, pale, .55 * dabs(c + .125, t, 4, 7, .16, .34))
        return blend(col, tawny, .8 * smooth(.55, .68, t) * smooth(.2, .8, sin(t * 44)))
    owl("eagle_owl", height=2.0, tilt=74, length=1.24, girth=.450, head=(1.50, -.13), skull=(.345, .292, .305), tail=(.42, .38, 6), wing=(2.3, .92, 6, .74), legs=.13, voxel=.030, face=(.136, -.006, .178), dish=.028,
        coat=coat, fold=fold, fan=lambda k, t, u: blend(tawny, black, .75 * smooth(.2, .8, sin(t * 24))),
        top=lambda t, c: blend(blend(tawny, dark, .25), black, .75 * dabs(t, c, 11, 7, .32, .30)), under=lambda t, c: blend(pale, dark, .6 * smooth(.2, .8, sin(c * 17)) * smooth(.3, .5, c)),
        iris="e8792b", eye=.078, pupil=.50, bill=(.055, .054, "4a4247", .078, None, -.044), feet=("c9a676", .20, .040), ears=(.190, .235, .02, .25, .105, blend(tawny, dark, .35), black, .62, .30, 3), thighs=.46)


def bonellis_eagle():
    b = Bird("bonellis_eagle", height=1.75, tilt=62, length=1.10, girth=.305, head=(1.46, -.40), skull=(.186, .178, .225),
             tail=(.62, .36, 7), wing=(2.25, .84, 6, .80), legs=.27, voxel=.0245, triangles=11000)
    brown, dark, white, streak = "6a4e40", "43332f", "f3e9da", "4d3a33"

    def coat(p, n, own):
        u, a = b.where(p)
        across = atan2(p.x, (p - b.middle).dot(b.back)) / tau
        front = smooth(.44, .56, a)
        back = blend(brown, dark, .55 * dabs(across, u, 12, 10, .40, .30))
        # A white patch between the shoulders is its mark from above.
        back = blend(back, white, .85 * (1 - smooth(.25, 1.1, sqrt((across / .085) ** 2 + ((u - .20) / .19) ** 2))))
        belly = blend(white, streak, .92 * dabs(across, u, 19, 7, .13, .62))
        c = blend(back, belly, front)
        c = blend(c, blend(white, "b79d85", .55 * dabs(across, p.y * 1.4, 16, 6, .2, .5)), .9 * (own.get("leg_l", 0) + own.get("leg_r", 0)))
        h = own.get("head", 0) + .5 * own.get("neck", 0)
        if h > .3:
            q = p - b.head
            top = smooth(-.055, -.005, q.y - .25 * max(0, -q.z - .05))
            face = blend(blend(white, streak, .75 * dabs(q.x * 3, q.y * 2.4, 7, 5, .14, .55)), blend(brown, dark, .5 * dabs(q.x * 3, q.z * 2, 6, 5, .16, .5)), top)
            c = blend(c, face, smooth(.3, .6, h))
        return c
    b.cover(coat)

    def wing(t, c):
        col = blend(brown, dark, .5 * dabs(c, t, 4, 10, .42, .34))
        col = blend(col, "9a7d68", .5 * dabs(c, t + .045, 4, 10, .38, .11) * smooth(.62, .5, t))
        return blend(col, dark, .75 * smooth(.54, .70, t))
    b.folded(wing, 1.30)
    b.fan(lambda k, t, u: blend(blend("b6aba2", dark, .40 * smooth(.4, .9, sin(t * 34))), dark, .9 * smooth(.80, .87, t)))
    b.open(lambda t, c: blend(blend(brown, dark, .45 * (.5 + .5 * sin(c * 38))), dark, max(.7 * smooth(.45, .62, c), .75 * smooth(.76, .95, t))),
           lambda t, c: blend(blend(blend(white, streak, .55 * dabs(t, c, 16, 8, .16, .4)), blend("9a9490", dark, .6 * smooth(.4, .9, sin(t * 60))), smooth(.52, .60, c)), dark, max(.88 * (1 - smooth(.055, .11, abs(c - .46))) * smooth(.1, .3, t), .85 * smooth(.84, .97, t))))
    b.eyes(.86, .030, .041, "f0b63c", .50, depth=.58, z=-.045)
    b.bill(.082, .072, "68636a", hook=.098, tip="37323a", y=-.018, cere="e6bb4c", wide=.68)
    brows(b, "4e3a32", .022, .058)
    b.feet("e6bb4c", claw="37313a", reach=.18, thick=.0245)
    b.model.save()


def flamingo():
    neck = ((2.18, -.30), (2.02, -.66), (2.44, -.90), (2.92, -.70), (3.20, -.62))
    b = Bird("flamingo", height=3.5, tilt=20, length=1.02, girth=.265, head=(3.30, -.80), skull=(.105, .112, .160), tail=(.26, .26, 5),
             wing=(1.95, .66, 6, .66), legs=1.72, grip=.04, voxel=.027, triangles=12000, long_neck=neck, slim=.062, thighs=.24, flowing=True)
    blush, rose, coral, black, white = "f3cfc9", "eaa49e", "dd6468", "372f36", "fbeee8"

    def coat(p, n, own):
        u, a = b.where(p)
        across = atan2(p.x, (p - b.middle).dot(b.back)) / tau
        c = blend(blend(blush, rose, .45 * dabs(across, u, 11, 8, .40, .34)), white, .55 * smooth(.45, .75, a))
        line = sum(w for k, w in own.items() if k.startswith("neck")) + own.get("head", 0)
        c = blend(c, blend(blush, rose, .30 + .25 * sin(p.y * 26 + p.x * 20)), smooth(.1, .6, line))
        return blend(c, "e79a93", .9 * (own.get("leg_l", 0) + own.get("leg_r", 0)) * smooth(1.95, 1.82, p.y))
    b.cover(coat)

    def wing(t, c):
        col = blend(blush, rose, .75 * dabs(c, t, 3.6, 7, .38, .40))
        col = blend(col, coral, .55 * smooth(.62, .95, c) * smooth(.7, .3, t))
        return blend(col, black, .92 * smooth(.80, .88, t))
    b.folded(wing, 1.15, 1.02)
    b.fan(lambda k, t, u: blend(blush, white, .4))
    b.open(lambda t, c: blend(blend(coral, rose, .6 * smooth(.30, .0, c)), black, smooth(.46, .54, c)), lambda t, c: blend(blend(coral, "e98a88", .4), black, smooth(.44, .52, c)))
    b.eyes(1.02, .022, .026, "f1dc8c", .40, depth=.55, z=-.035)
    # A big bill that bends down in the middle. It feeds with its head upside down.
    m = b.model
    root = b.head + Vector((0, -.012, -.10))
    path = [root, root + Vector((0, -.012, -.125)), root + Vector((0, -.060, -.215)), root + Vector((0, -.165, -.262)), root + Vector((0, -.262, -.258))]
    m.tube("head", path, [.072, .064, .060, .044, .010], lambda t: blend(blend("f4dcd2", "eb9c98", smooth(.10, .35, t)), black, smooth(.60, .66, t)), 16, .70, side=(1, 0, 0))
    for s in (-1, 1):
        # Where the halves of the bill meet.
        line = [root + Vector((s * .036, -.030, -.05)), root + Vector((s * .040, -.040, -.135)), root + Vector((s * .034, -.090, -.205)), root + Vector((s * .020, -.175, -.244))]
        m.tube("head", line, [.003, .0045, .0045, .002], "8d5a5c", 6)
    b.feet("e58f8c", claw="7c5458", toes=(-.55, 0, .55, pi), reach=.20, thick=.026, nail=.4)
    for side in "lr":
        foot = m.at("foot_" + side)
        # Knobbly ankles half way up that people take for knees.
        m.orb("leg_" + side, foot + Vector((0, 1.72 * .47, .01)), (.040, .058, .042), "d97b7b", n=14)
        for turn in (-.55, 0):
            rings = []
            for i in range(8):
                t = i / 7
                p, q = (foot + Vector((sin(w), 0, -cos(w))) * (.03 + .155 * t) for w in (turn, turn + .55))
                mid = foot + Vector((sin(turn + .27), 0, -cos(turn + .27))) * (.03 + .147 * t)
                rings.append([(v + Vector((0, h, 0)), "d98684") for v, h in ((p, .015), (mid, .013), (q, .015), (q, .004), (mid, .003), (p, .004))])
            m.surface(rings, "foot_" + side)
    m.save()


def lesser_spotted_woodpecker():
    black, white, red, buff = "332e36", "f5ecdc", "cf4335", "e6d2b4"
    k = .74

    def coat(b, p, n, own):
        u, a = b.where(p)
        across = atan2(p.x, (p - b.middle).dot(b.back)) / tau
        front = smooth(.44, .56, a)
        # A ladder of white bars down its back.
        back = blend(black, white, .95 * smooth(.25, .6, sin(u * 46)) * smooth(.24, .16, u) * smooth(.20, .13, abs(across)))
        c = blend(back, blend(blend(white, buff, .45), black, .75 * dabs(across, u, 24, 8, .10, .5) * smooth(.62, .5, a)), front)
        h = own.get("head", 0) + .6 * own.get("neck", 0)
        q = (p - b.head) / k
        face = blend(white, buff, .35)
        face = blend(face, black, smooth(.030, .022, abs(q.y + .050 + .22 * (q.z + .05))) * smooth(.035, .055, abs(q.x)))
        face = blend(face, buff, .9 * smooth(-.075, -.095, q.z) * smooth(-.02, .0, q.y))
        crown = blend(red, "a8322b", .5 * dabs(q.x * 5, q.z * 4, 5, 5, .2, .4))
        face = blend(face, crown, smooth(.040, .052, q.y) * smooth(.085, .06, q.z))
        face = blend(face, black, smooth(.060, .085, q.z) * smooth(-.07, -.03, q.y))
        return blend(c, face, smooth(.3, .6, h))

    def wing(t, c):
        return blend(black, white, .96 * smooth(.2, .6, sin(t * 44 + 2 * c)) * smooth(.04, .14, t) * smooth(.02, .10, c))
    woodpecker("lesser_spotted_woodpecker", k, coat, wing, lambda j, t, u: blend(black, white, (.9 if j >= 1.5 else 0) * smooth(.2, .7, sin(t * 24))),
               lambda t, c: blend(black, white, .95 * smooth(.15, .5, sin(t * 40)) * smooth(.10, .16, c) * (1 - smooth(.97, .99, t))), lambda t, c: blend(white, "8f8a8c", .7 * smooth(.2, .6, -sin(t * 40)) * smooth(.3, .4, c)), .072, "6b2f26")


# --- Mammals --------------------------------------------------------------------------------------

def algerian_mouse():
    mouse("algerian_mouse", "b2926b", "8a6c50", "c9a878", "f6eddc", "a88a6c", tail="9a7f66", low=.12, size=.92, ears=.80, long=.33)


def garden_dormouse():
    m = Mammal("garden_dormouse", hips=(.170, .130), chest=(.158, -.065), rump=.112, belly=.108, ribs=.092, head=(.225, -.190), skull=(.082, .074, .092),
               muzzle=(.056, .044, .038, .012), legs=(.044, .022, .021), tail=(7, .46, .020, .021, .020, .024, .032, .034, .012, .02), voxel=.0072, triangles=11000, neck=.95, waist=.015, cheeks=.036, feet=(1.2, 1.8), brow=.18, fine=True)
    brown, dark, cream, black = "a5755a", "7c5747", "f8efdf", "2f2629"

    def coat(p, n, own, t):
        c = blend(brown, dark, .40 * smooth(.2, 1, n.y) + fur(p, .11, .35))
        c = blend(c, cream, smooth(.50, .64, m.under(p, n, own)))
        q = p - m.head
        h = smooth(.35, .7, m.share(own, "head"))
        c = blend(c, cream, h * smooth(-.004, -.020, q.y + .06 * (q.z + .1)))
        # A black mask from the whiskers past the eye to below the ear.
        line = abs(q.y - .012 - .10 * max(0, q.z + .04))
        c = blend(c, black, .96 * (1 - smooth(.017, .024, line)) * smooth(.028, .042, abs(q.x)) * smooth(.075, .055, q.z) * smooth(-.125, -.10, q.z) * smooth(.2, .5, m.share(own, "head", "neck")))
        tail = m.share(own, "tail_")
        z = p.z - m.tail_at[0].z
        c = blend(c, blend(blend(brown, dark, .4), blend(black, cream, smooth(.05, -.3, n.y)), smooth(.22, .27, z)), .95 * tail)
        c = blend(c, cream, .9 * tail * smooth(.40, .44, z))
        return blend(c, "e8b3a2", .85 * m.share(own, "foot", "wrist") * smooth(.040, .024, p.y))
    m.cover(coat)
    start = m.tail_at[0].z
    m.model.fuzz(lambda p, n: p.z > start + .25, .036, .0048, lambda p, t: blend(cream if p.z > start + .40 or p.y < m.tail_at[-1].y - .012 else black, "fffaf0", .3 * t), .0095, (0, 0, 1.0))
    m.ears(.056, .058, .012, .052, .094, "9a7461", "e2aa98", lean=.42, back=.10)
    m.eyes(1.0, .16, .0205, "1c1316", .97, z=-.020)
    m.nose((.0105, .0085, .008), "d98f80", .3)
    m.whiskers(.115, "5d4639", rows=4, spread=.4, thick=.0013)
    m.model.save()


def shrew(name, top, dark, under, size=1.0, tail=(6, .27, .010, .007, .003, -.08), fringe=None, ears=1.0, pink="dda091"):
    """A long nose that never stops twitching, on a very small animal."""
    m = Mammal(name, hips=(.092, .098), chest=(.088, -.050), rump=.060, belly=.060, ribs=.052, head=(.108, -.135), skull=(.050, .044, .064),
               muzzle=(.089, .026, .020, .012), legs=(.024, .013, .013), tail=tail, voxel=.0046, triangles=9000, neck=1.05, waist=.008, feet=(1.2, 1.9), brow=0, fine=True, flare=.75)

    def coat(p, n, own, t):
        c = blend(top, dark, .45 * smooth(.2, 1, n.y) + fur(p, .070, .40))
        c = blend(c, under, smooth(.55, .78, m.under(p, n, own)))
        tail_ = m.share(own, "tail_")
        c = blend(c, blend(dark, under, smooth(.15, -.3, n.y)), .9 * tail_)
        q = p - m.head
        c = blend(c, under, .7 * m.share(own, "head") * smooth(-.012, -.026, q.y))
        c = blend(c, pink, .85 * m.share(own, "head") * smooth(-.113, -.131, q.z))
        return blend(c, pink, .9 * max(m.share(own, "foot", "wrist"), .6 * m.share(own, "hock", "elbow")) * smooth(.030, .016, p.y))
    m.cover(coat)
    if fringe:
        start = m.tail_at[0].z
        m.model.fuzz(lambda p, n: p.z > start + .03 and m.model.skin(p).get("hips", 0) < .3, .014, .0012, lambda p, t: blend(fringe, "fffaf0", .4 * t), .012, (0, 0, 1.2))
    m.ears(.036 * ears, .034, .010, .025 * ears, .031 * ears, blend(top, pink, .35), pink, lean=.65, back=.25)
    m.eyes(1.02, .34, .0052, "171013", .97, z=-.022)
    m.nose((.0080, .0072, .0065), "c67b72", .1)
    m.whiskers(.072, "d8cbbb", rows=5, spread=.55, thick=.0010)
    if size != 1:
        m.model.scale(size)
    m.model.save()


def etruscan_shrew():
    shrew("etruscan_shrew", "a58a72", "7c6656", "dccbb8", .80, fringe="cdbba8", ears=.66)


def beech_marten():
    m = Mammal("beech_marten", hips=(.470, .420), chest=(.440, -.270), rump=.195, belly=.178, ribs=.182, head=(.675, -.590), skull=(.168, .144, .175),
               muzzle=(.118, .078, .064, .030), legs=(.098, .054, .060), arms=(.070, .050, .056), tail=(7, .82, .055, .086, .108, .112, .106, .084, .030, -.10), voxel=.0205, triangles=11500, neck=.90, waist=.055, cheeks=.082, feet=(1.4, 1.6), brow=.26)
    brown, dark, white, pale = "957763", "5b463d", "fbf5ea", "c0a78f"

    def coat(p, n, own, t):
        c = blend(brown, "6f5647", .45 * smooth(.2, 1, n.y) + fur(p, .20, .42))
        c = blend(c, dark, .9 * m.share(own, "elbow", "wrist", "knee", "hock", "foot") * smooth(.34, .18, p.y))
        c = blend(c, dark, m.share(own, "tail_") * smooth(.05, .5, p.z - m.tail_at[0].z))
        # A white bib that splits in two and runs down the front legs.
        front = smooth(.05, .50, -n.y - .60 * n.z)
        bib = front * m.share(own, "neck", "chest", "head") * smooth(-.22, -.31, p.z) * smooth(.24, .30, p.y)
        bib *= 1 - smooth(.42, .34, p.y) * smooth(.045, .02, abs(p.x))
        bib = max(bib, .9 * smooth(.2, .6, -n.z) * m.share(own, "arm") * smooth(.24, .30, p.y))
        c = blend(c, white, .96 * bib)
        q = p - m.head
        h = smooth(.10, .95, m.share(own, "head"))
        f = blend(brown, pale, smooth(-.02, -.14, q.z) * .7)
        f = blend(f, dark, .45 * (1 - smooth(.022, .045, abs(abs(q.x) - .055))) * smooth(-.02, .03, q.y) * smooth(-.02, -.09, q.z))
        f = blend(f, white, .65 * smooth(-.045, -.08, q.y))
        return blend(c, f, h * (1 - bib))
    m.cover(coat)
    start = m.tail_at[0].z
    m.model.fuzz(lambda p, n: p.z > start + .10 and m.model.skin(p).get("hips", 0) < .3, .080, .0125, lambda p, t: blend(dark, "8d7362", t), .029, (0, 0, 1.0))
    m.ears(.110, .100, .040, .066, .096, lambda t: blend("7a6152", "f3e7d2", smooth(.55, .75, t)), "d8b39a", lean=.48, back=.05, point=.05)
    m.eyes(.70, .20, .032, "2a1a18", .92, z=-.05)
    m.nose((.033, .025, .024), "c98d80", .35)
    m.whiskers(.16, "eadfcf", spread=.45, thick=.0026)
    m.claws(("wrist_", "foot_"), .058, "e0cfb4", long=.6)
    m.model.save()


# --- A tortoise -----------------------------------------------------------------------------------

def hermanns_tortoise():
    gold, black, skin, claw = "b8954e", "3d352f", "8b7d58", "5b4c3d"
    spine = ((.225, -.560), (.225, -.460), (.180, -.330), (.190, .0), (.120, .300), (.085, .365), (.060, .425))

    def coat(p, n, own, t):
        # Scales like small tiles on the legs and the head.
        c = blend(skin, "66593f", .6 * dabs(p.x * 2.4 + p.z, p.y * 3.4 + p.z * .8, 9, 7, .36, .34))
        c = blend(c, "b7a265", .55 * smooth(-.44, -.50, p.z) * smooth(.24, .20, p.y))
        return blend(c, "4d4333", .55 * smooth(-.43, -.48, p.z) * smooth(.235, .26, p.y))
    legs = ((-.215, .140, .150, .232, .115, -.270, .235, -.300, .058), (.215, .140, .145, .222, .110, .250, .226, .285, .062))
    c = Chain("hermanns_tortoise", spine, 3, lambda t: (.066 if t < .10 else .070 if t < .20 else .058 if t < .40 else .075 if t < .75 else .034 * (1.06 - t) / .3 + .004), .0165, 9000, coat, legs=legs, grip=32,
              wide=lambda t: 1.55 if .36 < t < .78 else .95, steps=8)
    m = c.model
    for i, (z, x, y, kx, ky, kz, fx, fz, r) in enumerate(legs):
        for side, s in SIDES:
            # Legs like an elephant's, with blunt nails.
            m.orb("shin%d_%s" % (i, side), Vector((s * fx, .034, fz)), (.050, .034, .053), lambda out: blend(skin, "66593f", .5), n=16)
            for k in (-1.5, -.5, .5, 1.5):
                a = Vector((s * fx + k * .026, .020, fz - .055 + abs(k) * .006))
                m.tube("shin%d_%s" % (i, side), [a, a + Vector((k * .004, -.004, -.026)), a + Vector((k * .006, -.014, -.040))], [.012, .010, .004], claw, 8)
    for k in (-1, 1):
        at, way = m.seat((k * .84, .36, -.40), Vector((0, .232, -.485)), .010)
        bead(m, "head", at, .0165, "2a2022", k)
    # A horny beak.
    m.tube("head", [Vector((0, .214, -.560)), Vector((0, .212, -.606)), Vector((0, .196, -.632))], [.044, .032, .009], "6d5b42", 14, .9)
    long, broad, low = .385, .300, .150
    rings = []
    rows, around = 84, 168
    middles = [(-.70, .0), (-.36, .0), (.0, .0), (.36, .0), (.70, .0)] + [(z, s * .62) for z in (-.52, -.175, .175, .52) for s in (-1, 1)]
    for i in range(rows + 1):
        q = i / rows
        ring = []
        for j in range(around):
            a = tau * j / around
            x, z = sin(a) * q, cos(a) * q
            # A high dome, and each plate on it is a low knob with rings of growth.
            y = low + .285 * (1 - q ** 2.7) ** .55 if q < 1 else low
            if q > .87:
                k = (a / tau * 25) % 1
                edge = min(k, 1 - k)
                # One dark wedge on each plate of the rim, narrow at the bottom.
                reach = .40 * (1 - .75 * smooth(.87, .99, q))
                c = blend(gold, black, .90 * (1 - smooth(reach - .05, reach + .05, abs(k - .5))) * smooth(1.0, .975, q))
                c = blend(c, "6a5a3c", .7 * (1 - smooth(.015, .035, abs(q - .875))))
                y += .006 * sin(pi * edge * 2)
            else:
                d = sorted((sqrt(((z - v) / 1.0) ** 2 + ((x - w) / 1.05) ** 2), v, w) for v, w in middles)
                seam = d[1][0] - d[0][0]
                within = d[0][0]
                c = blend(gold, "e6c877", .4 * smooth(.4, .9, sin(within * 95)))
                # An uneven dark patch in each plate, and dark along its front and its sides.
                turn = atan2(x - d[0][2], z - d[0][1])
                patch = .085 * (1 + .45 * sin(2 * turn + 5 * d[0][1]) + .25 * sin(3 * turn + 9 * d[0][2]))
                c = blend(c, black, .85 * (1 - smooth(patch * .8, patch * 1.2, within)))
                front = (z - d[0][1])
                c = blend(c, black, .92 * smooth(.16, .11, seam) * smooth(.02, -.03, front))
                c = blend(c, "5a4b36", .85 * (1 - smooth(.012, .032, seam)))
                y += .012 * smooth(.0, .16, seam)
            flare = 1 + .05 * smooth(.88, 1, q)
            ring.append((Vector((x * broad * flare, y, z * long * flare + .010)), c))
        rings.append(ring)
    under = []
    for i in range(12):
        q = 1 - i / 11
        under.append([(Vector((sin(tau * j / around) * broad * q * 1.05, low - .055 * (1 - q ** 3), cos(tau * j / around) * long * q * 1.05 + .010)), blend(gold, black, .8 * smooth(.1, .2, abs(sin(tau * j / around)) * q) * smooth(.62, .5, abs(sin(tau * j / around)) * q))) for j in range(around)])
    m.surface(rings + under[1:], "core", capped=False)
    m.save()


# --- Bugs -----------------------------------------------------------------------------------------

def cicada():
    L, W, H = .270, .118, .092
    b = Bug("cicada", length=L, width=W, height=H, clear=.022, feet=((.058, -.112), (.076, -.030), (.072, .036)), thick=.0052, hips=[-.32, -.18, -.06], head=(.022 + H * .46, -L * .36))
    gray, black, pale, tan = "8f867b", "3c3634", "ded3bd", "ab8a63"
    floor = .022 + H * .24
    m = b.model
    b.dome("body", -L * .10, L * .40, W * .37, floor - .004, .022 + H * .82, lambda u, a: blend(blend(gray, black, .75 * smooth(.3, .8, sin(u * 44))), pale, .5 * smooth(.6, .95, a)), square=2.2, belly=.6, peak=.30)

    def back(u, a):
        c = blend(gray, tan, .45 * smooth(.2, .6, a))
        # A dark pattern like brush strokes, with a pale rim behind.
        c = blend(c, black, .88 * max(1 - smooth(.05, .09, abs(a - .22 - .18 * u)), 1 - smooth(.04, .08, abs(a - .55 + .10 * u)), .9 * (1 - smooth(.03, .07, a)) * smooth(.75, .6, u)))
        return blend(c, pale, .8 * smooth(.88, .94, u) + .5 * (1 - smooth(.02, .05, abs(u - .44))))
    b.dome("body", -L * .33, L * .06, W * .48, floor, .022 + H, back, square=2.6, belly=.6, rows=44, around=60, peak=.55)
    b.dome("head", -L * .45, -L * .24, W * .43, floor + .004, .022 + H * .86, lambda u, a: blend(blend(gray, tan, .3), black, .8 * (1 - smooth(.05, .11, abs(a - .30))) + .7 * (1 - smooth(.03, .08, a))), square=3.2, belly=.8, rows=30, around=44)
    for s in (-1, 1):
        m.orb("head", b.brow + Vector((s * W * .355, H * .10, .008)), (.0118, .0135, .0135), lambda out: blend("5e4a3c", "ffffff", .75 * smooth(.90, .97, out.dot(Vector((-.35, .75, -.5)).normalized()))), n=20)
    for x, z in ((-.010, 0), (.010, 0), (0, -.012)):
        # Three tiny extra eyes like rubies.
        m.orb("head", b.brow + Vector((x * .8, H * .372, z)), (.0026, .0018, .0026), "a84a42", n=10)
    # Clear wings with dark veins that meet like a roof over its back. See "roof" in fauna_model.gd.
    high = lambda t: .022 + H * (1.02 - .50 * t)
    for s in (-1, 1):
        rings = []
        for i in range(80):
            t = i / 79
            close = sqrt(max(.0009, 1 - max(0, (t - .56) / .44) ** 2.3)) * sqrt(max(.03, 1 - max(0, (.30 - t) / .30) ** 2))
            ring = []
            for j in range(56):
                a = tau * j / 56
                v = .5 - .5 * cos(a)
                # From the ridge over its back down to the edge along its side.
                ridge = Vector((.0045 - .0025 * t, high(t) + .008, -L * .08 + L * .71 * t))
                side = Vector((.050 + .010 * sin(pi * min(1, t * 1.3)) - .020 * t, .022 + H * (.60 - .26 * t), -L * .10 + L * .78 * t))
                share = .40 + (v - .40) * close
                p = ridge.lerp(side, share) + Vector((.55, .84, 0)) * (.0085 * sin(pi * share) * smooth(0, .15, t) + .0009 * sin(a))
                lines = min(abs(v - k) for k in (.0, .14 + .08 * t, .33 + .10 * t, .53 + .09 * t, .72 + .06 * t, 1.0))
                vein = max(1 - smooth(.010, .020, lines), (1 - smooth(.035, .060, abs((t * 5.5 + v * 1.1) % 1 - .5))) * smooth(.36, .42, t))
                c = blend(blend("bdb7a4", "8f8371", .85 * smooth(.35, .0, t)), "54463a", .90 * vein)
                c = blend(c, "6b5a49", .70 * max(1 - smooth(.016, .026, sqrt((t - z) ** 2 + (.35 * (v - w)) ** 2)) for z, w in ((.50, .24), (.60, .43), (.72, .24), (.80, .60))))
                ring.append((Vector((p.x * s, p.y, p.z)), c))
            rings.append(ring)
        m.surface(rings, "wing_" + ("l" if s < 0 else "r"))
    b.legs(blend(gray, tan, .5), "4a3f38", thigh=1.5, spines=2)
    b.feelers(((0, 0, -.004), (.008, .004, -.018), (.012, .004, -.032)), (.0024, .0012, .0006), black)
    m.save()


def praying_mantis():
    mantis("praying_mantis", "86a94f", "c9d68f", "a9b25e", "3b332e", .35, .205, True)


def rhinoceros_beetle():
    L, W, H = .330, .176, .128
    b = Bug("rhinoceros_beetle", length=L, width=W, height=H, clear=.030, feet=((.140, -.150), (.162, .020), (.140, .160)), thick=.0082, hips=[-.22, .02, .18], head=(.030 + H * .34, -L * .47))
    chestnut, deep, shine, hair = "6b3528", "472420", "a4603f", "cf8f4e"
    floor = .030 + H * .24

    def case(u, a):
        c = blend(chestnut, shine, .65 * smooth(.34, .0, abs(a - .42)) * smooth(1, .7, u))
        c = blend(c, deep, .8 * (1 - smooth(.90, 1.1, u / .16 + a / .20)))
        c = blend(c, deep, .25 * smooth(.5, .9, sin(a * 52)))
        return blend(c, deep, .7 * smooth(.76, 1, a) + .6 * (1 - smooth(.0, .035, a)))
    for side, s in SIDES:
        b.dome("case_" + side, -L * .13, L * .50, W * .5, floor, .030 + H, case, square=2.7, split=s, rows=46, around=60, peak=.45)
    b.dome("body", -L * .20, L * .49, W * .46, floor, .030 + H * .90, lambda u, a: tone(deep), square=2.5, belly=.40)

    def shield(u, a):
        c = blend(chestnut, shine, .6 * smooth(.30, .0, abs(a - .50)))
        return blend(c, deep, .6 * smooth(.45, .20, u) * smooth(.40, .20, a))
    # A shield with a hollow in front and a ridge behind it, and one curved horn.
    b.dome("body", -L * .44, -L * .08, W * .475, floor, .030 + H * 1.06, shield, square=2.5, peak=.68, rows=40, around=52)
    m = b.model
    # One low ridge across the shield, highest in the middle.
    m.tube("body", [Vector((x, .030 + H * 1.015 - 7.5 * x * x, -L * .195)) for x in (-.046, -.026, 0, .026, .046)], [.004, .0105, .0135, .0105, .004], lambda t: blend(chestnut, shine, .35 * sin(pi * t)), 14)
    b.dome("head", -L * .56, -L * .36, W * .26, floor - .002, .030 + H * .62, lambda u, a: blend(deep, chestnut, .4), square=2.6, belly=.6)
    root = b.brow + Vector((0, H * .12, -L * .05))
    m.tube("head", [root, root + Vector((0, .034, -.030)), root + Vector((0, .082, -.034)), root + Vector((0, .124, -.006)), root + Vector((0, .138, .016))], [.0220, .0185, .0135, .0080, .0020], lambda t: blend(chestnut, deep, smooth(.3, 1, t)), 14)
    # Gold hair along its sides and between its legs.
    for s in (-1, 1):
        for i in range(64):
            t = i / 63
            a = Vector((s * W * (.36 + .10 * sin(pi * t)), floor - .004 - .010 * (i % 2), -L * .36 + L * .76 * t))
            m.tube("body", [a, a + Vector((s * .008, -.010, .004))], [.0019, .0004], blend(hair, deep, .3), 5)
    b.eye(W * .235, H * .04, -L * .015, (.0095, .0100, .0105))
    b.membranes(L * .64, W * .40)
    b.legs(deep, thigh=1.75, spines=3)
    b.feelers(((0, 0, -.004), (.024, .000, -.018), (.036, .000, -.030)), (.0036, .0030, .0028), "8a4a30", club=.022)
    m.save()


ALL = [yellow_legged_gull, scops_owl, eagle_owl, bonellis_eagle, flamingo, lesser_spotted_woodpecker, algerian_mouse, garden_dormouse, etruscan_shrew, beech_marten,
       hermanns_tortoise, cicada, praying_mantis, rhinoceros_beetle]
