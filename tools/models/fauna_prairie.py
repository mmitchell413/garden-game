"""The animals of Prairie Rise. See critter.py, and the files for birds, mammals and bugs, whose
builds they share."""
from critter import Creature, Vector, atan2, blend, cos, dabs, pi, sin, sqrt, tau
from fauna_birds import Bird, disc, owl_face, songbird, woodpecker
from fauna_bugs import SIDES, Bug, grasshopper, ladybug
from fauna_mammals import Mammal, digger, flecks, fur, hare, mouse
from kit.core import smooth, tone


# --- Birds ----------------------------------------------------------------------------------------

def red_tailed_hawk():
    b = Bird("red_tailed_hawk", height=1.62, tilt=60, length=1.0, girth=.305, head=(1.34, -.36), skull=(.200, .188, .225),
             tail=(.52, .36, 7), wing=(2.1, .86, 6, .74), legs=.25, voxel=.023, triangles=10500)
    brown, dark, cream, rust = "80593f", "523b2f", "f1e4ca", "c26c42"

    def coat(p, n, own):
        u, a = b.where(p)
        across = atan2(p.x, (p - b.middle).dot(b.back)) / tau
        front = smooth(.50, .66, a)
        back = blend(brown, dark, .55 * dabs(across, u, 12, 10, .40, .24))
        back = blend(back, cream, .5 * dabs(across + .04, u, 9, 7, .20, .26) * smooth(.30, .10, u))
        # A pale breast with a belt of dark streaks.
        belly = blend(cream, "dca77c", .45 * smooth(.12, .36, u))
        belt = smooth(-.24, -.14, u) * smooth(.08, -.02, u)
        belly = blend(belly, dark, .9 * belt * dabs(across, u, 24, 8, .20, .62))
        c = blend(back, belly, front)
        c = blend(c, blend(cream, "d79c70", .4), .8 * (own.get("leg_l", 0) + own.get("leg_r", 0)))
        h = own.get("head", 0) + .5 * own.get("neck", 0)
        if h > .3:
            q = p - b.head
            face = blend(brown, dark, .55 * dabs(q.x * 3, q.z * 2 - q.y, 6, 6, .16, .5))
            face = blend(face, cream, .75 * smooth(-.085, -.125, q.y) * smooth(.05, -.05, q.z) * smooth(.12, .06, abs(q.x)))
            c = blend(c, face, smooth(.3, .6, h))
        return c

    b.cover(coat)

    def wing(t, c):
        # Pale marks make a loose V on the back.
        col = blend(brown, dark, .5 * dabs(c, t, 4, 9, .40, .34))
        col = blend(col, cream, .55 * dabs(c, t, 5, 7, .24, .30) * smooth(.55, .85, c) * smooth(.55, .35, t))
        return blend(col, dark, .7 * smooth(.55, .72, t))
    b.folded(wing, 1.3)
    b.fan(lambda k, t, u: blend(blend(rust, "d98a5b", .4 * smooth(.3, 1, abs(u))), dark, .9 * (1 - smooth(.012, .028, abs(t - .885)))))

    def under(t, c):
        col = blend(cream, "cfa47d", .3 * smooth(.2, .45, c) * dabs(t, c, 10, 6, .3, .3))
        # The dark bar on the front of the arm tells it from every other hawk.
        col = blend(col, dark, .9 * smooth(.17, .11, c) * smooth(.46, .40, t) * smooth(.03, .08, t))
        col = blend(col, "a98d78", .5 * smooth(.45, .7, c) * smooth(.3, .9, sin(c * 38)))
        return blend(col, dark, max(.8 * smooth(.90, .97, c), .85 * smooth(.84, .98, t)))
    b.open(lambda t, c: blend(blend(brown, dark, .5 * smooth(.45, .7, c) * (.5 + .5 * sin(c * 34))), dark, .75 * smooth(.76, .95, t)), under)
    b.eyes(.88, .028, .046, "6d432c", .60, depth=.60, z=-.03)
    b.bill(.062, .062, "5f5a60", hook=.095, tip="38323a", y=-.018, cere_long=.11, cere="dcc05c", wide=.70)
    for s in (-1, 1):
        at, _ = b.model.seat((s * .80, .38, -.66), b.head + Vector((0, .02, -.03)), .008)
        b.model.tube("head", [at + Vector((s * .004, -.010, -.050)), at + Vector((s * .008, .0, 0)), at + Vector((s * .004, .006, .055))], [.008, .022, .007], "6a4a38", 9)
    b.feet("dcbb58", reach=.16, thick=.022)
    b.model.save()


def burrowing_owl():
    b = Bird("burrowing_owl", height=.84, tilt=72, length=.46, girth=.165, head=(.700, -.062), skull=(.165, .135, .148),
             tail=(.15, .14, 5), wing=(.90, .36, 6, .30), legs=.265, voxel=.0138, triangles=9500, thighs=.36)
    brown, dark, white, buff = "9a7656", "604838", "f1e7d2", "d8b88c"
    face = (.066, .0, .084)

    def coat(p, n, own):
        u, a = b.where(p)
        across = atan2(p.x, (p - b.middle).dot(b.back)) / tau
        front = smooth(.42, .56, a)
        back = blend(brown, white, .85 * dabs(across, u, 12, 8, .22, .26))
        # Bars, not streaks, on the breast.
        belly = blend(white, brown, .80 * dabs(across, u, 11, 11, .46, .24) * smooth(-.42, -.25, u) * smooth(.36, .24, u))
        c = blend(back, belly, front)
        c = blend(c, blend(white, buff, .5), own.get("leg_l", 0) + own.get("leg_r", 0))
        h = own.get("head", 0) + .4 * own.get("neck", 0)
        if h > .3:
            d, turn, q = disc(b, p, *face)
            crown = blend(brown, white, .85 * dabs(q.x * 3.4, q.z * 2.8 + q.y, 5, 5, .14, .24))
            c = blend(c, crown, smooth(.3, .6, h) * smooth(-.09, .0, q.y))
            if q.z < -.02:
                plate = blend(buff, brown, .35 * smooth(.2, .9, sin(turn * 13)))
                c = blend(c, plate, 1 - smooth(.88, 1.0, d))
                brow = abs(q.y - .054 - .10 * (abs(q.x) - .05))
                c = blend(c, white, (1 - smooth(.013, .022, brow)) * smooth(.135, .110, abs(q.x)))
                # A white chin over a dark collar.
                c = blend(c, white, (1 - smooth(.034, .046, abs(q.y + .088))) * smooth(.105, .085, abs(q.x)))
                c = blend(c, dark, .85 * (1 - smooth(.008, .018, abs(q.y + .128 - .9 * q.x * q.x))) * smooth(.115, .09, abs(q.x)))
        return c

    b.cover(coat, owl_face(b, *face, .014))

    def wing(t, c):
        col = blend(brown, white, .85 * dabs(c, t, 3.6, 8, .20, .24))
        return blend(col, dark, .45 * smooth(.6, .75, t) * smooth(.2, .9, sin(t * 48)))
    b.folded(wing)
    b.fan(lambda k, t, u: blend(brown, white, .7 * smooth(.55, .95, sin(t * 19))))
    b.open(lambda t, c: blend(brown, white, .75 * dabs(t, c, 9, 6, .24, .2)), lambda t, c: blend(white, brown, .5 * smooth(.3, .9, sin(c * 18)) * smooth(.3, .5, c)))
    b.eyes(.44, .000, .040, "f3cf4c", .46)
    b.bill(.026, .024, "dcd0a0", hook=.032, y=-.020)
    b.feet("d6c4a4", toes=(-.4, .3, pi - .3, pi + .4), reach=.085, thick=.0125)
    b.model.save()


def snowy_owl():
    b = Bird("snowy_owl", height=1.9, tilt=70, length=1.22, girth=.435, head=(1.500, -.170), skull=(.350, .305, .325),
             tail=(.46, .40, 5), wing=(2.15, .92, 6, .74), legs=.13, grip=.05, voxel=.031, triangles=11500)
    white, shade, dusk = "f7f1e6", "dcd8da", "6d6468"
    face = (.135, .0, .178)

    def coat(p, n, own):
        u, a = b.where(p)
        across = atan2(p.x, (p - b.middle).dot(b.back)) / tau
        front = smooth(.42, .56, a)
        c = blend(white, shade, .55 * dabs(across, u + .04, 12, 9, .44, .40))
        # A few thin crescents.
        c = blend(c, dusk, .62 * dabs(across, u, 11, 9, .30, .13) * (1 - .45 * front) * smooth(.34, .22, u))
        h = own.get("head", 0) + .4 * own.get("neck", 0)
        if h > .3:
            d, turn, q = disc(b, p, *face)
            crown = blend(white, dusk, .45 * dabs(q.x * 1.5, q.z * 1.3 + q.y, 6, 6, .13, .20) * smooth(.06, .14, q.y))
            c = blend(c, crown, smooth(.3, .6, h))
            if q.z < -.03:
                c = blend(c, blend(white, shade, .5 + .5 * sin(d * 19)), (1 - smooth(.90, 1.0, d)) * .55)
                c = blend(c, shade, .8 * (1 - smooth(.04, .12, abs(d - 1.02))))
        return c

    b.cover(coat, owl_face(b, *face, .030))

    def wing(t, c):
        col = blend(white, shade, .5 * dabs(c, t, 3.4, 8, .42, .40))
        return blend(col, dusk, .72 * dabs(c, t, 3.4, 9, .30, .15) * smooth(.02, .14, t))
    b.folded(wing)
    b.fan(lambda k, t, u: blend(white, dusk, .55 * smooth(.80, .97, sin(t * 17))))
    b.open(lambda t, c: blend(blend(white, shade, .4 * smooth(.4, .9, c)), dusk, .65 * dabs(t, c, 9, 6, .34, .16)), lambda t, c: blend(white, shade, .6 * smooth(.3, .9, sin(c * 18)) * smooth(.3, .5, c)))
    b.eyes(.44, .004, .066, "f0c544", .50)
    # Lids that give it its sleepy smile.
    for s in (-1, 1):
        at, look = b.model.seat((s * sin(.44), .0, -cos(.44)), b.head + Vector((0, .004, 0)), 0)
        side = Vector((0, 1, 0)).cross(look).normalized() * -s
        b.model.tube("head", [at + side * .068 + Vector((0, .012, 0)), at + side * .030 + Vector((0, .058, 0)) + look * .016, at - side * .030 + Vector((0, .054, 0)) + look * .018, at - side * .066 + Vector((0, .002, 0)) + look * .004],
                     [.006, .017, .017, .006], "e9e2dc", 9)
    b.bill(.040, .044, "4b464e", hook=.062, tip="37323a", y=-.044)
    # Slippers of feathers down to the claws.
    b.feet("efe8dc", toes=(-.4, .3, pi - .3, pi + .4), reach=.17, thick=.036)
    b.model.save()


def prairie_chicken():
    b = Bird("prairie_chicken", height=1.4, tilt=24, length=.80, girth=.285, head=(1.020, -.500), skull=(.088, .086, .112),
             tail=(.30, .34, 9), wing=(1.12, .54, 6, .38), legs=.20, grip=.03, voxel=.0205, triangles=11000, thighs=.38)
    brown, dark, cream, orange = "95714e", "54402f", "ead8b4", "eb9a3c"
    m = b.model
    neck = b.on(.36, .02).lerp(b.head, .42)
    for side, s in SIDES:
        m.joint("sac_" + side, "neck", neck + Vector((s * .075, -.010, -.015)))
        m.joint("plume_" + side, "neck", neck.lerp(b.head, .55) + Vector((s * .062, .010, .018)))

    def coat(p, n, own):
        u, a = b.where(p)
        across = atan2(p.x, (p - b.middle).dot(b.back)) / tau
        front = smooth(.45, .62, a)
        # Barred from the chin to the tail.
        bar = smooth(.0, .6, sin(u * 44 + 1.2 * sin(across * 46)))
        c = blend(blend(brown, "ad8860", .5 * dabs(across, u, 12, 9, .4, .4)), dark, .75 * bar)
        c = blend(c, blend(cream, brown, .95 * bar), front)
        c = blend(c, cream, .7 * (own.get("leg_l", 0) + own.get("leg_r", 0)))
        h = own.get("head", 0) + .5 * own.get("neck", 0)
        if h > .2:
            q = p - b.head
            face = blend(cream, brown, smooth(.024, .040, q.y))
            face = blend(face, dark, .9 * (1 - smooth(.012, .022, abs(q.y - .010 + .10 * q.z))))
            face = blend(face, dark, .8 * (1 - smooth(.008, .016, abs(q.y + .040 + .12 * q.z))) * smooth(.02, .04, abs(q.x)))
            line = blend(blend(brown, cream, .35), dark, .7 * smooth(.1, .8, sin((p.y - .6) * 60)))
            c = blend(c, line, smooth(.2, .5, own.get("neck", 0)) * smooth(-.05, -.09, q.y))
            c = blend(c, face, smooth(.35, .7, own.get("head", 0)))
        return c

    b.cover(coat)

    def wing(t, c):
        wave = t * 38 + .55 * sin(c * 11)
        col = blend(blend(brown, "ad8860", .4), dark, .72 * smooth(.0, .5, sin(wave)))
        return blend(col, cream, .72 * smooth(.45, .85, sin(wave + 2.6)))
    b.folded(wing, .5, 1.05)
    b.fan(lambda k, t, u: blend(blend("4a3a34", "6b5548", .4 * smooth(.3, 1, abs(u))), cream, .8 * smooth(.95, .99, t)))
    b.open(lambda t, c: blend(blend(blend(brown, "ad8860", .4), dark, .75 * dabs(t, c, 10, 7, .42, .28)), cream, .7 * dabs(t, c + .06, 10, 7, .40, .12)),
           lambda t, c: blend("d8cdb8", "8d7a68", .5 * smooth(.3, .6, c)))
    for side, s in SIDES:
        # The bare orange cheeks of the neck, which he blows up to boom.
        at = m.at("sac_" + side)
        m.orb("sac_" + side, at + Vector((s * .030, 0, 0)), (.080, .100, .100), lambda out, s=s: blend(blend(orange, "f6bd62", .6 * smooth(.2, .9, out.x * s)), "b8573a", .75 * smooth(.35, -.10, out.x * s)), n=26)
        root = m.at("plume_" + side)
        for k in range(5):
            a = root + Vector((s * .004 * k, -.004 * k, .010 * k - .015))
            b.plume("plume_" + side, a, a + Vector((s * (.030 + .010 * k), .215 - .022 * k, .030 + .022 * k)), .042, lambda t, u: blend(dark, cream, .75 * (1 - smooth(.10, .28, abs(u))) * smooth(.95, .6, t)), Vector((s, 0, .2)))
        # And a comb of orange skin over the eye.
        comb, _ = m.seat((s * .92, .46, -.50), b.head + Vector((0, .010, -.02)), .002)
        m.tube("head", [comb + Vector((0, -.004, -.034)), comb + Vector((s * .004, .008, 0)), comb + Vector((0, -.002, .034))], [.006, .0135, .005], orange, 9)
    b.eyes(1.05, .010, .021, "4a3024", .72, depth=.62, z=-.018)
    b.bill(.050, .036, "8a7560", hook=.022, tip="5d5048", y=-.008, wide=.8)
    b.feet("c9a865", toes=(-.55, 0, .55, pi), reach=.125, thick=.017)
    m.save()


def red_headed_woodpecker():
    black, white, red = "33303c", "f7efe0", "b83c38"

    def coat(b, p, n, own):
        u, a = b.where(p)
        across = atan2(p.x, (p - b.middle).dot(b.back)) / tau
        c = blend(blend(black, "53566e", .5 * dabs(across, u, 13, 10, .40, .20)), white, smooth(.40, .50, a))
        # A white rump shows in flight.
        c = blend(c, white, smooth(-.20, -.28, u))
        c = blend(c, white, smooth(.15, .45, own.get("leg_l", 0) + own.get("leg_r", 0)))
        q = (p - b.head) / .86
        # The hood is red all over and ends in a clean edge with a thin dark hem.
        hood = own.get("head", 0) + own.get("neck", 0) + smooth(.32, .40, u)
        edge = q.y + .25 * max(0, q.z)
        red_ = blend(red, "d4574a", .5 * dabs(q.x * 6, q.y * 5 + q.z * 2, 5, 5, .2, .35))
        c = blend(c, black, smooth(.2, .5, hood) * smooth(-.150, -.142, edge) * smooth(-.128, -.136, edge))
        return blend(c, red_, smooth(.2, .5, hood) * smooth(-.138, -.130, edge))

    def wing(t, c):
        # The rear half is one broad white patch.
        return blend(blend(black, "53566e", .45 * dabs(c, t, 3.6, 8, .4, .3)), white, smooth(.40, .43, t + .05 * (c - .5)) * smooth(.80, .77, t) * smooth(.12, .18, c))
    woodpecker("red_headed_woodpecker", .86, coat, wing, lambda j, t, u: blend(black, white, .8 * smooth(.95, .99, t) * (j >= 1.5)),
               lambda t, c: blend(black, white, smooth(.34, .38, c) * smooth(.56, .52, t)), lambda t, c: blend(white, black, .85 * smooth(.56, .66, t) * smooth(.3, .4, c)), .098, "5b3a2c", claws="8b8478")


def bobwhite():
    rust, dark, white, gray = "a5603f", "44342f", "f5ecda", "a89a86"

    def coat(q, u, a, across, head):
        back = blend(blend(rust, gray, .45), dark, .75 * dabs(across, u, 12, 9, .34, .30))
        back = blend(back, white, .6 * dabs(across + .04, u, 12, 9, .10, .34))
        belly = blend(white, dark, .75 * smooth(.35, .9, sin(u * 62 + 2.2 * cos(across * 60))) * smooth(-.44, -.3, u))
        c = blend(back, belly, smooth(.54, .70, a))
        # Rust-red flanks with pale streaks.
        flank = smooth(.40, .50, a) * smooth(.74, .64, a)
        c = blend(c, blend(rust, white, .8 * dabs(across, u, 24, 7, .20, .45)), .85 * flank)
        c = blend(c, rust, .8 * smooth(.14, .22, u) * smooth(.44, .36, u))
        # A clean white throat, closed by a black necklace.
        c = blend(c, white, smooth(.44, .52, a) * smooth(.335, .355, u))
        c = blend(c, dark, .95 * smooth(.40, .48, a) * (1 - smooth(.024, .040, abs(u - .325 - .10 * smooth(.62, .46, a)))))
        # He has a white brow and a white throat with black between them.
        h = blend(rust, dark, smooth(.055, .035, q.y) * .5)
        h = blend(h, white, 1 - smooth(.013, .020, abs(q.y - .044 + .16 * max(0, q.z))))
        h = blend(h, dark, (1 - smooth(.017, .024, abs(q.y - .006 + .22 * max(-.02, q.z)))))
        h = blend(h, white, smooth(-.020, -.028, q.y + .22 * max(-.02, q.z)) * smooth(.075, .055, q.z))
        return blend(c, h, head)

    def wing(t, c):
        col = blend(blend(rust, gray, .35), dark, .8 * dabs(c, t, 3.2, 8, .36, .30))
        return blend(col, white, .75 * dabs(c + .16, t, 3.2, 8, .10, .42))
    songbird("bobwhite", 1.30, coat, wing, lambda j, t, u: blend(gray, dark, .5 * smooth(.2, .9, sin(t * 26))), lambda t, c: blend(blend("8a6e56", dark, .8 * dabs(t, c, 10, 7, .36, .30)), white, .6 * dabs(t, c + .05, 10, 7, .34, .09)),
             lambda t, c: blend("cfc4b2", gray, smooth(.3, .7, c)), .026, .038, bill_color="4a4043", girth=.196, head=(.545, -.190), skull=(.104, .104, .112), fan=(.13, .15, 7), legs=.085, hook=.016, tilt=32,
             eye=.026, claws="b89a78", wing_size=(.62, .34, 5, .20))


def meadowlark():
    brown, dark, straw, yellow, white = "9a7b58", "4b3a30", "e6d2a6", "ecc23c", "f3ead6"

    def coat(q, u, a, across, head):
        c = blend(brown, dark, .8 * dabs(across, u, 13, 9, .36, .36))
        c = blend(c, straw, .8 * dabs(across + .04, u, 13, 9, .10, .42))
        side = blend(white, dark, .8 * dabs(across, u, 24, 9, .20, .42))
        belly = blend(yellow, white, smooth(-.24, -.38, u))
        # Yellow from the chin down, streaked white along the sides.
        c = blend(c, side, smooth(.44, .54, a))
        c = blend(c, belly, smooth(.60, .72, a))
        # The black V hangs from both sides of the throat.
        x = abs(across if abs(across) < .25 else .5 - abs(across))
        vee = abs(u - .175 - 1.25 * x)
        c = blend(c, dark, (1 - smooth(.034, .048, vee)) * smooth(.62, .70, a) * smooth(.42, .36, u))
        h = blend(white, brown, .3)
        h = blend(h, dark, .92 * smooth(.050, .058, q.y) * smooth(.012, .018, abs(q.x)))
        h = blend(h, dark, .9 * (1 - smooth(.009, .016, abs(q.y - .010 + .12 * (q.z + .02)))) * smooth(-.04, -.01, q.z))
        h = blend(h, yellow, .95 * (1 - smooth(.012, .020, abs(q.y - .028))) * smooth(-.06, -.085, q.z))
        h = blend(h, yellow, smooth(-.022, -.034, q.y + .10 * q.z) * smooth(.06, .03, q.z))
        return blend(c, h, head)

    def wing(t, c):
        col = blend(brown, dark, .75 * smooth(.1, .8, sin(t * 58 + 2 * c)) * smooth(.12, .3, t))
        return blend(col, straw, .7 * dabs(c, t, 3.4, 9, .14, .36))
    songbird("meadowlark", 1.30, coat, wing, lambda j, t, u: tone(white) if j >= 2 else blend(brown, dark, .7 * smooth(.2, .8, sin(t * 26))), lambda t, c: blend(blend(brown, dark, .75 * dabs(t, c, 12, 8, .36, .28)), straw, .55 * dabs(t, c + .05, 12, 8, .34, .08)),
             lambda t, c: blend(white, brown, .5 * smooth(.4, .7, c)), .100, .0215, bill_color="8d8782", girth=.166, head=(.540, -.190), skull=(.102, .098, .124), fan=(.20, .16, 5), legs=.090, tilt=44, eye=.024, eye_yaw=1.02,
             claws="c09a7a")


# --- Mammals --------------------------------------------------------------------------------------

def groundhog():
    m = Mammal("groundhog", hips=(.40, .34), chest=(.365, -.200), rump=.345, belly=.360, ribs=.290, head=(.540, -.520), skull=(.192, .165, .205),
               muzzle=(.095, .118, .098, .018), legs=(.120, .078, .080), tail=(4, .44, .065, .085, .090, .075, .020, -.20), voxel=.0245, triangles=11000, neck=1.0, waist=.04, cheeks=.105, feet=(1.35, 1.6), stance=.66, brow=.26)
    brown, frost, rust, dark = "866850", "cdb596", "b57b4f", "493a34"

    def coat(p, n, own, t):
        c = blend(brown, "664d3d", .35 * smooth(.3, 1, n.y) + fur(p, .20, .30))
        # Pale tips frost the back, and the belly glows rust.
        c = blend(c, frost, (.18 + .28 * flecks(p, .20)) * smooth(-.2, .5, n.y))
        c = blend(c, rust, .80 * smooth(.45, .75, m.under(p, n, own)) * (1 - m.share(own, "tail_")))
        q = p - m.head
        h = smooth(.35, .75, m.share(own, "head"))
        f = blend(brown, "5b4639", smooth(.02, .09, q.y))
        f = blend(f, frost, .80 * smooth(-.20, -.27, q.z + .4 * abs(q.x)) * smooth(.05, .02, q.y))
        f = blend(f, frost, .55 * smooth(-.03, -.09, q.y))
        c = blend(c, f, h)
        c = blend(c, dark, .75 * m.share(own, "tail_") * smooth(.45, .75, p.z - m.tail_at[0].z + .3))
        return blend(c, dark, max(m.share(own, "foot", "wrist"), .8 * m.share(own, "hock", "elbow") * smooth(.24, .14, p.y)))
    m.cover(coat)
    start = m.tail_at[0].z
    m.model.fuzz(lambda p, n: p.z > start + .10 and m.model.skin(p).get("hips", 0) < .3, .075, .012, lambda p, t: blend("5b463a", "8d705a", t), .030, (0, 0, 1.0))
    m.ears(.146, .112, .050, .052, .058, "6f5543", "b48f76", lean=.65, back=.15)
    m.eyes(.92, .30, .029, "2a1d1b", .94, z=-.045)
    m.nose((.040, .029, .026), "3e3030", .32)
    m.whiskers(.15, "7b685c", spread=.5, thick=.0028)
    # Two front teeth that show a little.
    at = m.tip() + Vector((0, -.042, .030))
    for s in (-1, 1):
        m.model.orb("head", at + Vector((s * .011, 0, 0)), (.0105, .020, .008), "f3ead2", n=10)
    m.claws(("wrist_",), .080, "2f2628", long=.7)
    m.model.save()


def deer_mouse():
    mouse("deer_mouse", "a4785a", "76553f", "bd8c65", "f8f1e6", "8f705c", tail="7d6354", low=.20)


def cottontail():
    hare("cottontail", "a58a70", "5f4c3a", "bb8357", .335, "8d745c", puff=True)


def ground_squirrel():
    m = Mammal("ground_squirrel", hips=(.160, .135), chest=(.148, -.105), rump=.094, belly=.090, ribs=.078, head=(.205, -.215), skull=(.069, .062, .082),
               muzzle=(.044, .039, .033, .010), legs=(.042, .021, .021), tail=(5, .30, .022, .031, .035, .031, .010, -.10), voxel=.0068, triangles=11000, neck=1.0, waist=.012, cheeks=.036, feet=(1.2, 1.9), brow=.24, fine=True)
    buff, dark, cream = "c79c66", "5d4030", "f4e3bf"

    def coat(p, n, own, t):
        line = m.hips.y + (m.chest.y - m.hips.y) * min(1, max(0, t))
        turn = abs(atan2(p.x, p.y - line)) / pi * 180
        # Thirteen stripes: seven dark ones set with pale dots, and six plain pale ones between.
        f = turn / 15.0
        k = round(f)
        # Every stripe tapers to a point at both ends.
        end = min(smooth(-.17, -.09, p.z), smooth(.25, .16, p.z))
        within = smooth(.50 * end, .36 * end - .02, abs(f - k))
        c = tone(buff)
        if k <= 6:
            if k % 2 == 0:
                c = blend(c, dark, .92 * within)
                dot = abs((p.z / .0290 + .5 * (k // 2 % 2)) % 1 - .5)
                c = blend(c, cream, (1 - smooth(.20, .30, sqrt(dot ** 2 + (.62 * (f - k)) ** 2))) * within)
            else:
                c = blend(c, cream, .85 * within)
        c = blend(blend(buff, "a97e50", .3 * smooth(.2, 1, n.y)), c, smooth(-.16, -.10, p.z) * smooth(.245, .20, p.z) * (1 - m.share(own, "tail_", "foot", "wrist", "elbow", "hock")))
        c = blend(c, cream, smooth(.72, .88, m.under(p, n, own)) * (1 - m.share(own, "tail_")))
        tail = m.share(own, "tail_")
        c = blend(c, blend("8a6245", cream, smooth(.012, .032, abs(p.x))), .85 * tail)
        q = p - m.head
        c = blend(c, blend(buff, "9d7048", .8 * smooth(.02, .05, q.y)), m.share(own, "head") * smooth(-.02, .01, q.y))
        c = blend(c, cream, m.share(own, "head") * smooth(-.010, -.026, q.y + .10 * (q.z + .08)))
        ring = sqrt(((q.z + .030) / .031) ** 2 + ((q.y - .014) / .026) ** 2)
        return blend(c, cream, .85 * m.share(own, "head") * (1 - smooth(.85, 1.1, ring)) * smooth(.02, .045, abs(q.x)))
    m.cover(coat)
    start = m.tail_at[0].z
    m.model.fuzz(lambda p, n: p.z > start + .05 and m.model.skin(p).get("hips", 0) < .3, .030, .0044, lambda p, t: blend("8a6245", cream, t), .012, (0, 0, 1.0))
    m.ears(.050, .046, .024, .020, .024, "b28656", "d9a98a", lean=.6, back=.2)
    m.eyes(1.02, .24, .0185, "231819", .95, z=-.018)
    m.nose((.0098, .008, .0075), "6b4a40", .3)
    m.whiskers(.070, "5f4b3e", spread=.45, thick=.0012)
    m.claws(("wrist_",), .021, "4b3a30", long=.8)
    m.model.save()


def eastern_mole():
    digger("eastern_mole", "71605a", "b0a097", "e8ab9c", muzzle=(.135, .060, .031, .004), tail=(2, .060, .017, .010, .30), bare=.170, spade=1.22, eyes=False)


def raccoon():
    m = Mammal("raccoon", hips=(.66, .40), chest=(.56, -.300), rump=.290, belly=.285, ribs=.240, head=(.715, -.640), skull=(.222, .182, .200),
               muzzle=(.140, .084, .070, .040), legs=(.108, .058, .058), arms=(.080, .050, .050), tail=(7, .92, .085, .125, .142, .142, .130, .105, .040, -.40), voxel=.0245, triangles=12000, neck=.86, waist=.05, cheeks=.105, feet=(1.7, 1.9), brow=.26)
    gray, dark, white, black = "9a8f86", "5f5550", "f2eadb", "39323a"

    def coat(p, n, own, t):
        c = blend(gray, dark, .40 * smooth(.3, 1, n.y) + fur(p, .26, .30))
        c = blend(c, "d5c9b8", .08 + .28 * flecks(p, .24))
        c = blend(c, "b8aa9b", .7 * smooth(.60, .85, m.under(p, n, own)) * (1 - m.share(own, "tail_")))
        # Five dark rings and a dark tip.
        along = (p.z - m.tail_at[0].z) / (m.tail_at[-1].z - m.tail_at[0].z)
        ring = smooth(-.10, .25, sin(along * tau * 5.5 - 1.9)) if along < .93 else 1
        c = blend(c, blend("c3b6a6", black, .9 * ring), m.share(own, "tail_") * smooth(.02, .10, along))
        c = blend(c, dark, .6 * m.share(own, "elbow", "hock", "knee") * smooth(.34, .2, p.y))
        c = blend(c, "7a6c64", .7 * m.share(own, "foot", "wrist"))
        q = p - m.head
        h = smooth(.35, .75, m.share(own, "head"))
        f = blend(gray, dark, .5 * dabs(q.x * 3, q.z * 2 - q.y, 6, 6, .16, .5))
        # The mask runs from the bridge of the nose over each eye and down the cheek.
        x = abs(q.x)
        drop = q.y - .022 + .42 * max(0, x - .075)
        brow = q.y - .076 + .34 * max(0, x - .080)
        front = smooth(.05, -.02, q.z)
        f = blend(f, white, front * (1 - smooth(.018, .032, abs(brow))) * smooth(.018, .042, x))
        f = blend(f, black, front * (1 - smooth(.038, .050, abs(drop))) * smooth(.235, .20, x))
        low = q.y + .040 + .42 * max(0, x - .075)
        f = blend(f, white, front * smooth(.012, -.004, low) * smooth(-.16, -.12, q.y) * (1 - .4 * smooth(.16, .22, x)))
        # A dark line down the nose.
        f = blend(f, black, .9 * smooth(.022, .010, x) * smooth(-.10, -.15, q.z) * smooth(-.075, -.05, q.y))
        return blend(c, f, h)
    m.cover(coat)
    start = m.tail_at[0].z
    m.model.fuzz(lambda p, n: p.z > start + .12 and m.model.skin(p).get("hips", 0) < .3, .070, .013, lambda p, t: coat(p, Vector((0, 0, 1)), m.model.skin(p), 0), .036, (0, 0, 1.1))
    # A ruff that makes the face broad.
    m.model.fuzz(lambda p, n: abs(p.x) > .165 and abs(p.z - m.head.z) < .10 and p.y < m.head.y + .05 and m.model.skin(p).get("head", 0) > .5, .060, .012, lambda p, t: coat(p, Vector((0, 0, 1)), m.model.skin(p), 0), .030, (0, -.25, .8), 6)
    m.ears(.142, .132, .050, .078, .135, lambda t: blend(dark, white, smooth(.60, .74, t)), "6b5d58", lean=.45, back=.02, point=.30)
    m.eyes(.66, .15, .034, "211a1e", .94, z=-.055)
    m.nose((.040, .031, .030), "2c252a", .35)
    m.whiskers(.18, "e5dccf", spread=.45, thick=.0030)
    # Five long fingers on each hand.
    for side, s in SIDES:
        at = m.model.at("wrist_" + side)
        for k in range(5):
            u = (k - 2) / 2
            a = Vector((at.x + u * .042, .030, at.z - .070 + .012 * abs(u)))
            m.model.tube("wrist_" + side, [a, a + Vector((u * .012, .008, -.042)), a + Vector((u * .020, -.018, -.080))], [.0165, .0140, .0080], "5f524e", 8)
    m.model.save()


def armadillo():
    m = Mammal("armadillo", hips=(.385, .285), chest=(.345, -.215), rump=.285, belly=.300, ribs=.255, head=(.350, -.540), skull=(.108, .102, .165),
               muzzle=(.215, .056, .048, .055), legs=(.075, .056, .064), tail=(7, .92, .105, .088, .068, .052, .038, .026, .012, -.34), voxel=.0150, triangles=24000, neck=.74, waist=.05, brow=.12, feet=(1.3, 1.5), stance=.58, flare=.70)
    horn, dark, pale, skin = "9c8a76", "66564c", "d6c5a6", "cda48e"
    front, rear = -.150, .270
    count = 9

    def place(p):
        """How far down its side a point of the shell is, from 0 on the back to 1 at the rim."""
        t = (p.z - m.hips.z) / (m.chest.z - m.hips.z)
        line = m.hips.y + (m.chest.y - m.hips.y) * min(1, max(0, t)) + .05 * sin(pi * min(1, max(0, t)))
        rim = line - .135 + .05 * smooth(-.18, -.42, p.z) + .06 * smooth(.42, .58, p.z)
        return line, rim

    def shape(p):
        line, rim = place(p)
        if p.z < -.43 or p.z > .60 or p.y < rim - .05:
            return p
        out = Vector((p.x, p.y - line, 0))
        if out.length < .05:
            return p
        out.normalize()
        cover = smooth(rim - .006, rim + .010, p.y) * smooth(-.425, -.405, p.z) * smooth(.595, .54, p.z)
        lift = .032
        if front < p.z < rear:
            # Each band slides a little over the one behind it.
            f = (p.z - front) / (rear - front) * count
            lift = .028 + .006 * (.5 - .5 * cos(tau * (f % 1)))
        return p + out * (lift * cover)

    def coat(p, n, own, t):
        line, rim = place(p)
        limb = m.share(own, "elbow", "wrist", "knee", "hock", "foot")
        c = blend(skin, dark, .35 * dabs(p.x * 4, p.z * 4 + p.y * 3, 6, 6, .3, .3))
        turn = atan2(p.x, p.y - line + .06)
        if p.z > -.44 and p.z < .61 and p.y > rim - .004 and m.share(own, "head", "tail_") < .5:
            if front < p.z < rear:
                f = (p.z - front) / (rear - front) * count
                shell = blend(blend(horn, pale, .60 * (.5 - .5 * cos(tau * (f % 1)))), dark, .80 * smooth(.20, .46, abs(f % 1 - .5)))
            else:
                # Rosettes, one beside the other.
                row = p.z * 26
                a, b_ = (turn * 7.5 + .5 * (int(row // 1) % 2)) % 1 - .5, row % 1 - .5
                shell = blend(blend(horn, pale, .55 * (1 - smooth(.12, .38, sqrt(a * a + b_ * b_)))), dark, .55 * smooth(.40, .52, sqrt(a * a + b_ * b_)))
            shell = blend(shell, pale, .65 * smooth(rim + .055, rim + .012, p.y))
            c = blend(c, shell, 1 - limb)
        along = (p.z - m.tail_at[0].z) / (m.tail_at[-1].z - m.tail_at[0].z)
        c = blend(c, blend(horn, dark, .75 * smooth(.35, .85, sin(along * 74))), m.share(own, "tail_") * smooth(.0, .08, along))
        c = blend(c, blend(horn, dark, .4 * dabs(p.x * 5, p.y * 5 + p.z * 3, 6, 6, .3, .3)), .85 * limb)
        q = p - m.head
        h = m.share(own, "head")
        if h > .3:
            # A shield of small plates on the brow, and a bare pink snout.
            cap = blend(horn, pale, .5 * dabs(q.x * 6 + .5, q.z * 6, 5, 5, .34, .34))
            c = blend(c, cap, h * smooth(.0, .03, q.y) * smooth(-.24, -.18, q.z))
            c = blend(c, "d9a896", h * smooth(-.24, -.32, q.z))
        return c
    m.cover(coat, shape)
    m.ears(.052, .098, .055, .062, .190, "b08d7b", "dba995", lean=.22, back=.22, point=.18, turn=.35)
    m.eyes(1.10, .20, .0175, "241b1c", .95, z=-.050)
    m.nose((.036, .027, .024), "c98d82", .10)
    m.claws(("wrist_", "foot_"), .064, "d9cbb0", long=1.0, reach=1.6)
    m.model.save()


# --- Bugs -----------------------------------------------------------------------------------------

def convergent_ladybug():
    ladybug("convergent_ladybug", "d8593a", ((.17, .40, .0042), (.32, .66, .0048), (.36, .22, .0045), (.52, .68, .0058), (.57, .28, .0062), (.77, .52, .0060)), W=.086, lines=True)


def differential_grasshopper():
    grasshopper("differential_grasshopper", "a89a48", "dcc878", "8d7642", "4f4234", wing=1.18, chevrons="3a302b", size=1.32, shin="d9b84e")


def dung_beetle():
    L, W, H = .175, .112, .072
    R = .098
    b = Bug("dung_beetle", length=L, width=W, height=H, clear=.022, feet=((.080, -.092), (.094, .000), (.052, .098)), thick=.0056, hips=[-.26, .0, .22])
    black, sheen = "3b363d", "77707c"
    floor = .022 + H * .24
    m = b.model
    m.joint("ball", "body", (0, R, L * .5 + R * .94))

    def case(u, a):
        c = blend(black, sheen, .60 * smooth(.40, .0, abs(a - .36)))
        # Fine grooves run down each wing case.
        return blend(c, "26222a", .55 * smooth(.75, .98, abs(sin(a * 15.7))) * smooth(.05, .15, u))
    for side, s in SIDES:
        b.dome("case_" + side, -L * .12, L * .50, W * .5, floor, .022 + H * .95, case, square=2.4, split=s, rows=38, around=56, peak=.36)
    b.dome("body", -L * .20, L * .485, W * .45, floor, .022 + H * .86, lambda u, a: tone(black), square=2.4, belly=.36)
    b.dome("body", -L * .42, -L * .04, W * .485, floor, .022 + H, lambda u, a: blend(black, sheen, .60 * smooth(.40, .0, abs(a - .32))), square=2.4, peak=.64, rows=36, around=40)
    # A flat head like a shovel, with teeth along its edge.
    b.dome("head", -L * .60, -L * .32, W * .33, floor - .004, .022 + H * .52, lambda u, a: blend(black, sheen, .35 * smooth(.45, .1, a)), square=3.0)
    for k in range(6):
        a = (k - 2.5) * .24
        root = Vector((sin(a) * W * .32, floor + .001, -L * .47 - cos(a) * L * .10))
        m.orb("head", root, (.0052, .0036, .0075), black, n=8)
    b.eye(W * .22, H * .16, .012, (.0052, .0056, .0060), "211d22")
    b.membranes(L * .60, W * .40)
    b.legs(black, thigh=1.5, spines=3)
    b.feelers(((.006, 0, -.010), (.022, .004, -.022), (.030, .006, -.028)), (.0022, .0019, .0019), "6b4a3a", club=.012)
    # The ball, patted round.
    middle = m.at("ball")
    rings = []
    for i in range(29):
        t = pi * i / 28
        ring = []
        for j in range(40):
            a = tau * j / 40
            out = Vector((sin(t) * cos(a), cos(t), sin(t) * sin(a)))
            lump = .035 * sin(out.x * 9 + 2) * sin(out.y * 8) + .025 * sin(out.z * 13 + out.x * 7)
            straw = smooth(.955, .99, abs(sin(out.x * 11 + out.y * 7 + 3 * out.z))) * smooth(.0, .4, sin(out.z * 9 - out.y * 5))
            ring.append((middle + out * (R * (1 + lump)), blend(blend("7a5a3e", "9b7851", .5 + 6 * lump), "d0b27a", .7 * straw)))
        rings.append(ring)
    m.surface(rings, "ball", capped=False)
    m.save()


def rainbow_scarab():
    L, W, H = .205, .132, .088
    b = Bug("rainbow_scarab", length=L, width=W, height=H, clear=.022, feet=((.088, -.102), (.104, .004), (.092, .098)), thick=.0066, hips=[-.26, .0, .20])
    green, blue, copper, gold, black = "4a8a62", "3f7684", "a0523e", "c9975a", "352f35"
    floor = .022 + H * .24
    m = b.model

    def case(u, a):
        c = blend(green, blue, .65 * smooth(.35, .9, a) + .3 * smooth(.5, 1, u))
        c = blend(c, "a7d28c", .25 * smooth(.30, .0, abs(a - .34)))
        return blend(c, "2f5a4a", .65 * smooth(.70, .97, abs(sin(a * 14.0))) * smooth(.04, .12, u))
    for side, s in SIDES:
        b.dome("case_" + side, -L * .12, L * .50, W * .5, floor, .022 + H * .92, case, square=2.7, split=s, rows=40, around=60, peak=.38)
    b.dome("body", -L * .20, L * .485, W * .45, floor, .022 + H * .84, lambda u, a: blend(black, green, .4), square=2.6, belly=.36)

    def shield(u, a):
        # Copper with a green rim, and flat on top.
        c = blend(copper, gold, .75 * smooth(.20, .02, abs(a - .36)) * smooth(.05, .25, u))
        c = blend(c, "7d2f3a", .55 * smooth(.16, .0, a))
        return blend(c, green, .95 * max(smooth(.60, .78, a), smooth(.80, .92, u), smooth(.14, .04, u)))
    b.dome("body", -L * .44, -L * .03, W * .50, floor, .022 + H * 1.04, shield, square=2.8, peak=.68, rows=44, around=56)
    b.dome("head", -L * .62, -L * .34, W * .30, floor - .004, .022 + H * .56, lambda u, a: blend(gold, green, .5 * smooth(.3, .8, a)), square=3.0)
    # His horn sweeps up and back over the shield.
    root = b.brow + Vector((0, H * .16, -L * .040))
    m.tube("head", [root, root + Vector((0, .040, -.016)), root + Vector((0, .082, .006)), root + Vector((0, .104, .044))], [.0105, .0085, .0060, .0012], black, 12)
    b.eye(W * .21, H * .14, .012, (.0062, .0066, .0070), "241f24")
    b.membranes(L * .60, W * .42)
    b.legs(blend(black, green, .35), black, thigh=1.6, spines=3)
    b.feelers(((.010, .002, -.008), (.034, .012, -.016), (.046, .018, -.016)), (.0026, .0022, .0022), "a5673f", club=.016)
    m.save()


def mantis(name, green, pale, brown, dark, mottle=1.0, wing=.150, spot=False):
    """It stands on four legs and folds the front pair under its chin. "wing" is how far back they
    reach, and "spot" is the ring inside each front leg."""
    neck, chin = Vector((0, .098, .010)), Vector((0, .176, -.150))
    joints = {"body": (None, neck), "head": ("body", chin)}
    hips = {0: (.014, .150, -.118), 1: (.013, .088, .006), 2: (.013, .086, .034)}
    knees = {0: (.026, .098, -.128), 1: (.066, .118, -.034), 2: (.070, .126, .076)}
    toes = {0: (.022, .150, -.218), 1: (.082, .030, -.058), 2: (.084, .030, .118)}
    for side, s in SIDES:
        for i in range(3):
            for part, above, spots in (("hip", "body", hips), ("knee", "hip%d_%s" % (i, side), knees), ("toe", "knee%d_%s" % (i, side), toes)):
                x, y, z = spots[i]
                joints["%s%d_%s" % (part, i, side)] = (above, (s * x, y, z))
        joints["feeler_" + side] = ("head", chin + Vector((s * .008, .018, -.012)))
    m = Creature(name, joints)
    # A long chest that rises from the middle, wider where the arms are.
    for i in range(26):
        t = i / 25
        r = .0135 - .0035 * sin(pi * min(1, t * 1.25)) + .0035 * (1 - smooth(0, .12, abs(t - .82)))
        m.ball("body", neck.lerp(chin + Vector((0, -.012, .012)), t), r, (1.06, .9, 1))
    for i in range(28):
        t = i / 27
        r = .017 + .010 * sin(pi * min(1, t * 1.02) ** .8) - .012 * smooth(.75, 1, t)
        m.ball("body", neck.lerp(Vector((0, .074, .205)), t), r, (1.10, .82, 1))
    # The face is a triangle with an eye at each corner.
    for i in range(7):
        t = i / 6
        m.ball("head", chin + Vector((0, .010 - .030 * t, -.004 - .007 * t)), .0150 - .0085 * t, (1.25 - .3 * t, 1, .80))
    for s in (-1, 1):
        m.limb("head", chin + Vector((0, .010, -.003)), chin + Vector((s * .020, .014, -.002)), .0110, .0100, (1, 1, .85), 5)

    def coat(p, n, own):
        c = blend(green, pale, smooth(.1, -.7, n.y))
        c = blend(c, brown, .55 * mottle * dabs(p.x * 9 + .3, p.z * 5, 5, 5, .45, .40))
        if p.z > .03:
            c = blend(c, dark, .40 * smooth(.75, .98, sin(p.z * 210)))
        return blend(c, pale, .5 * smooth(.3, .8, own.get("head", 0)) * smooth(.02, -.02, p.y - chin.y))
    m.flesh(.0034, 7500, coat, grip=170)
    for side, s in SIDES:
        m.orb("head", chin + Vector((s * .0232, .0135, -.0036)), (.0092, .0132, .0102), lambda out: blend(blend(blend(green, "c9d08a", .55), "e2e0a8", .35 * smooth(.1, .8, out.y)), "2b2526", (1 - smooth(.15, .24, sqrt((out.x - s * .42) ** 2 + (out.y - .05) ** 2))) * (out.z < 0)), n=22)
        # Wings like dry leaves, shorter than the body.
        rings = []
        for i in range(24):
            t = i / 23
            z = .008 + wing * t
            y = neck.y + .0165 - .026 * t + .006 * sin(pi * t)
            half = .0225 * sqrt(max(0, 1 - max(0, (t - .55) / .45) ** 2.4)) * smooth(-.10, .22, t) + .0004
            rings.append([(Vector((s * (.0035 + half * (.92 + cos(a))), y - .0105 * ((.92 + cos(a)) / 1.92) ** 2 * 1.5 + .0010 * sin(a), z)), blend(blend(green, brown, (.35 + .3 * sin(t * 13 + 3 * cos(a))) * mottle), pale, .7 * smooth(.88, .99, abs(sin(cos(a) * 5 + t * 1.5))))) for a in (tau * j / 18 for j in range(18))])
        m.surface(rings, "body")
        # Arms: a slim coxa down, a spiny thigh forward and up, and a hook folded back along it.
        hip, knee, toe = (m.at("%s0_%s" % (k, side)) for k in ("hip", "knee", "toe"))
        m.tube("hip0_" + side, [hip, hip.lerp(knee, .5) + Vector((s * .004, 0, .002)), knee], [.0080, .0074, .0060], green, 10)
        m.tube("knee0_" + side, [knee, knee.lerp(toe, .35) + Vector((0, -.004, .003)), knee.lerp(toe, .75), toe], [.0066, .0098, .0072, .0046], lambda t: blend(green, brown, .6 * mottle * smooth(.4, .9, sin(t * 15))), 12, .62)
        back = Vector((s * .0205, .108, -.142))
        m.tube("toe0_" + side, [toe, toe.lerp(back, .5) + Vector((0, -.012, -.004)), back], [.0046, .0040, .0012], lambda t: blend(green, brown, .5 * mottle), 9)
        if spot:
            m.orb("hip0_" + side, hip.lerp(knee, .30) - Vector((s * .0045, 0, 0)), (.0042, .0075, .0062), dark, n=12)
            m.orb("hip0_" + side, hip.lerp(knee, .30) - Vector((s * .0080, 0, 0)), (.0016, .0036, .0030), "f3ead2", n=10)
        for k in range(7):
            a = knee.lerp(toe, .30 + .09 * k) + Vector((-s * .001, -.0055, .0045))
            m.tube("knee0_" + side, [a, a + Vector((0, -.0085, .0040))], [.0013, .0002], dark, 5)
        for i in (1, 2):
            hip, knee, toe = (m.at("%s%d_%s" % (k, i, side)) for k in ("hip", "knee", "toe"))
            end = Vector((toe.x + s * .012, .002, toe.z + (.012 if i == 2 else -.012)))
            band = lambda t: blend(green, brown, .75 * mottle * smooth(.2, .8, sin(t * 17)))
            m.tube("hip%d_%s" % (i, side), [hip, hip.lerp(knee, .5) + Vector((0, .003, 0)), knee], [.0046, .0036, .0032], band, 8)
            m.tube("knee%d_%s" % (i, side), [knee, knee.lerp(toe, .5), toe], [.0032, .0026, .0022], band, 8)
            m.tube("toe%d_%s" % (i, side), [toe, toe.lerp(end, .6), end, end + Vector((s * .010, 0, .004 * (1 if i == 2 else -1)))], [.0022, .0018, .0018, .0008], brown, 6)
        root = m.at("feeler_" + side)
        m.tube("feeler_" + side, [root, root + Vector((s * .012, .038, -.026)), root + Vector((s * .034, .060, -.078))], [.0018, .0014, .0007], brown, 6)
    m.scale(1.25)
    m.save()


def carolina_mantis():
    mantis("carolina_mantis", "8f9d62", "cfd3a0", "9b8460", "5b4c3c")


ALL = [red_tailed_hawk, burrowing_owl, snowy_owl, prairie_chicken, red_headed_woodpecker, bobwhite, meadowlark, groundhog, deer_mouse, cottontail, ground_squirrel, eastern_mole, raccoon, armadillo,
       convergent_ladybug, differential_grasshopper, dung_beetle, rainbow_scarab, carolina_mantis]
