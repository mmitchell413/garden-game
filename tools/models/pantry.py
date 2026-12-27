"""The next dozen. Run Blender --background --python tools/models/pantry.py and then finish.py.

Optional -- NAME ... limits the build. Coordinates are the same as play.py. +Z faces the
gardener and Y is up. Small moving pieces are exported alongside the board that holds them.
"""
import sys
from math import cos, pi, sin, sqrt, tau
from pathlib import Path

from mathutils import Vector, geometry, noise

sys.path.insert(0, str(Path(__file__).resolve().parent))
from cottage import Relief
from decorations import BRICK, GOLD, ball, beam, bloom, board, flat, hoop
from decorations_more import BARK, bark_round, put, spin, strawberry
from garden_kit import O, X, Y, Z, add, mul, paint, unit
from gathering import WILLOW, WILLOW_DARK, moss
from market import CREAM, DARK, HONEY, OAK
from play import LINEN, JADE, SKY, boot_print, pin
from structures import BRASS, ROPE, TEAL, cloth_lid, collar, save
from wildlife import plume

LEAF, CRUST, INK, BERRY = "87a744", "cb7537", "503529", "9c3741"


def circle(m, at, radius, wire, tone, n=32):
    hoop(m, [(add(at, (radius*cos(tau*i/n), 0, radius*sin(tau*i/n))), wire, 1) for i in range(n)], tone)


def plank(m, at, w, d, thick, tone, seed, grain="board", r=.032):
    x, y, z = at
    flat(m)
    board(m, x, -z, w, d, y-thick, y, tone, seed, grain, r)
    m.plane()


def twig(m, start, end, width, tone=BARK):
    mid = add(mul(start, .5), mul(end, .5), (.018, .006, .01))
    m.sweep([(start, width, .78), (mid, width*.94, 1), (end, width*.85, .94)], tone, 10, Z)


def lash(m, x, y, z, r):
    for i in range(3):
        circle(m, (x, y+i*.024, z), r, .015, ROPE, 14)


def bark_slide():
    m = Relief()
    # A split branch. Dark bark underneath rolls back over the edges of the pale inner wood.
    sections = [(-.34, 1.2), (-.15, 1.2), (.09, 1.08), (.55, .75), (1.03, .419),
                (1.39, .22), (1.66, .145), (1.81, .145)]
    profile = [(-.55, .12), (-.51, .184), (-.445, .162), (-.407, .083), (-.32, .018),
               (0, 0), (.32, .018), (.407, .083), (.445, .162), (.51, .184), (.55, .12),
               (.53, 0), (.39, -.09), (.12, -.138), (-.12, -.138), (-.39, -.09), (-.53, 0)]
    rows = []
    for j, (z, y) in enumerate(sections):
        row = []
        for i, (x, h) in enumerate(profile):
            grain = noise.noise(Vector((x*11, z, 5)))
            tint = ("e8b673" if 3 <= i <= 7 else "ab703e" if i in (1, 2, 8, 9) else BARK)
            p = (x*(1+.025*sin(6*z)), y+h+.01*grain, z)
            idx = m.point(p, paint(tint, .96+.11*grain+.03*sin(j*5)))
            m.regions[idx] = (2, .37)
            row.append(idx)
        rows.append(row)
    for a, b in zip(rows, rows[1:]):
        m.strip(b, a)
    # Both end-grain cuts are concave. A triangle fan would bridge the hollow.
    for row, outward in ((rows[0], -1), (rows[-1], 1)):
        points = [Vector((*m.points[i][:2], 0)) for i in row]
        for face in geometry.tessellate_polygon([points]):
            a, b, c = [i if isinstance(i, int) else points.index(i) for i in face]
            if (points[b]-points[a]).cross(points[c]-points[a]).z*outward < 0:
                b, c = c, b
            m.faces.append((row[a], row[b], row[c]))
    # Broad steps and paired handrails up the back.
    for i in range(3):
        z, h = -1.53+.55*i, .40*(i+1)
        front = -.34 if i == 2 else z+.285
        depth = front-z+.285
        plank(m, (0, h, front-depth/2), 1.02, depth, .115, HONEY, .22*i, r=.06)
        for s in (-1, 1):
            x = s*.46
            twig(m, (x, -.035, z), (x, h+.42, z), .065)
            lash(m, x, h+.31, z, .06)
            pin(m, x, h-.055, front+.002)
    for s in (-1, 1):
        x = s*.46
        m.cord([(x, .765, -1.61), (x, 1.19, -.99), (x, 1.6, -.44), (x, 1.55, -.31), (x, 1.31, -.2)],
               .047, WILLOW, 10, X, True)
        bloom(m, (x, 1.56, -.272), Z, .082, LINEN)
        twig(m, (x*.8, -.04, .6), (x*.8, .71, .6), .061)
        moss(m, (x*.78, .025, .64), .114, 7, .044)
    save(m, "bark_slide")


def willow_lookout():
    m = Relief()
    # Landing rounds on the left. Leave the gap in the rail facing them.
    for i, (x, z, h) in enumerate(((-.92, .71, .395), (-.92, -.08, .795))):
        step = Relief()
        bark_round(step, .35, h, seed=i+.3, foot=1.07)
        put(m, step, (x, 0, z))
        moss(m, (x-.184, .05, z+.303), .11, 6)
    for i in range(5):
        plank(m, (.32, 1.19, -.815+i*.317), 1.65, .315, .107, (HONEY, "c78d56")[i%2], i*.173)
    posts = [(-.42, -.86), (1.04, -.86), (1.04, .5), (-.42, .5)]
    for i, (x, z) in enumerate(posts):
        top = 2.65 if i == 1 else 1.84
        twig(m, (x, -.04, z), (x, top, z), .092)
        for y in (1.03, 1.65):
            lash(m, x, y, z, .084)
        ball(m, (x, top, z), (.088, .071, .088), TEAL, 14)
        if i < 3:
            a, b = posts[i+1]
            for h in (1.41, 1.72):
                m.cord([(x, h, z), ((x+a)/2, h-.056, (z+b)/2), (a, h, b)], .044, WILLOW, 10, Y)
            for j in range(1, 6):
                u = j/6
                p = (x*(1-u)+a*u, 1.19, z*(1-u)+b*u)
                twig(m, p, add(p, (.012*sin(j), .49, .01)), .022, WILLOW_DARK)
    beam(m, (-.38, .09, .5), (1.04, 1.095, .5), .092, .085, OAK, .27)
    # A mended cloth pennant and a brass spyglass at the front rail.
    m.slab([(1.06, 2.23), (1.59, 2.45), (1.32, 2.46), (1.05, 2.56)], -.89, -.82, BRICK, .01, closed=True)
    bloom(m, (1.204, 2.408, -.807), Z, .075, LINEN)
    at = (.632, 1.795, .52)
    axis = unit((1, .22, .48))
    collar(m, at, .087, .52, TEAL, axis, 22)
    for off, r in ((-.247, .099), (-.05, .092), (.18, .111), (.261, .132)):
        collar(m, add(at, mul(axis, off)), r, .049, BRASS, axis, 22)
    collar(m, add(at, mul(axis, .291)), .108, .014, "354650", axis, 24)
    ball(m, add(at, mul(axis, .302), (-.032, .039, 0)), (.019, .02, .018), SKY, 10)
    save(m, "willow_lookout")


def ring_toss():
    m = Relief()
    plank(m, (0, .12, 0), 1.91, .8, .135, HONEY, .52, r=.18)
    for i, tone in enumerate((TEAL, BRICK, "635084")):
        x = (i-1)*.584
        h = .85 if i == 1 else .645
        collar(m, (x, .155, 0), .111, .073, OAK, n=22)
        collar(m, (x, .125+h*.5, 0), .051, h, WILLOW, n=16)
        collar(m, (x, h+.057, 0), .056, .035, tone, n=16)
        ball(m, (x, h+.123, 0), (.086, .096, .086), tone, 18)
        bloom(m, (x, h+.123, .082), Z, .045, CREAM)
    # The throwing mark and a carved arrow both face the player.
    plank(m, (0, .041, 1.57), 1.14, .206, .059, TEAL, .29, r=.068)
    for x in (-.37, .37):
        bloom(m, (x, .043, 1.57), Y, .066, CREAM)
    for side in (-1, 1):
        boot_print(m, side*.11, .041, 1.57, -.12*side, GOLD, "9a5a34", .72)
    m.points = [add(p, (0, 0, -.64)) for p in m.points]
    save(m, "ring_toss")
    ring = Relief()
    for side in (-1, 1):
        path = []
        for i in range(80):
            t = i*tau/80
            r = .193+side*.011*cos(t*10)
            path.append(((r*cos(t), side*.011*sin(10*t), r*sin(t)), .017, 1))
        hoop(ring, path, WILLOW if side == 1 else "c37e3d", 7)
    for j in range(4):
        collar(ring, ((j-1.5)*.018, 0, .192), .031, .019, BRICK, X)
    save(ring, "toss_ring")


def inset(m, w, d):
    plank(m, (0, .055, 0), w, d, .052, OAK, .22, r=.051)
    plank(m, (0, .06, 0), w-.039, d-.041, .008, "85553c", .51, r=.021)
    for s in (-1, 1):
        plank(m, (0, .078, s*(d*.5-.018)), w-.032, .033, .027, HONEY, .38, r=.008)
        plank(m, (s*(w*.5-.018), .077, 0), .033, d-.055, .026, HONEY, .18, "lengthwise", .007)


def seed_pairs():
    m = Relief()
    inset(m, 1.035, .581)
    save(m, "seed_pairs")
    for shape in ("radish", "carrot", "peas", "daisy"):
        tile = Relief()
        plank(tile, (0, .014, 0), .218, .229, .028, TEAL, 0, None, .024)
        # Rotate the token around X to see the picture side. Same leaf on every back.
        plume(tile, (-.041, .018, .042), (.04, .018, -.046), .036, "daec9a", normal=Y)
        tile.cord([(-.057, .023, .06), (.017, .024, -.019)], .004, CREAM, 5)
        front = Relief()
        plank(front, (0, .015, 0), .201, .211, .01, LINEN, 0, None, .024)
        if shape in ("radish", "carrot"):
            for i in range(3):
                plume(front, (0, .02, -.026), ((i-1)*.05, .023, -.093+.015*abs(i-1)), .017, JADE, normal=Y)
            if shape == "radish":
                ball(front, (0, .022, .022), (.055, .012, .047), "cb3755", 16)
                front.cord([(0, .022, .052), (.006, .023, .084), (.019, .023, .093)], .005, BERRY)
            else:
                front.sweep([((0, .021, z), r, k) for z, r, k in ((-.039, .03, 1), (-.023, .042, 1.06),
                             (.039, .023, .94), (.095, .002, .8))], "e9872d", 14,
                             deform=lambda p, a, j, c: ((p[0], .022+(p[1]-.022)*.28, p[2]), c))
        elif shape == "peas":
            plume(front, (-.077, .017, .072), (.077, .018, -.072), .055, JADE, normal=Y, thickness=.08)
            for i in (-1, 0, 1):
                ball(front, (i*.038, .036-.003*abs(i), -i*.036), (.023, .012, .023), "c7dc5c", 16)
        else:
            ball(front, (0, .017, 0), (.092, .006, .092), "a9c47a", 24)
            for i in range(11):
                a = i*tau/11
                plume(front, (.012*cos(a), .027, .012*sin(a)), (.084*cos(a), .027, .084*sin(a)), .019,
                      "ffffff", normal=Y, thickness=.2)
            ball(front, (0, .03, 0), (.027, .012, .027), "f6c334", 16)
        put(tile, front, O, spin(X, pi))
        save(tile, "seed_"+shape)


def bee_and_snail():
    m = Relief()
    inset(m, .66, .608)
    for s in (-1, 1):
        plank(m, (s*.094, .065, 0), .012, .528, .006, LINEN, 0, None, .004)
        plank(m, (0, .065, s*.088), .565, .012, .006, LINEN, 0, None, .004)
    save(m, "bee_and_snail")
    bee = Relief()
    ball(bee, (0, .039, 0), (.04, .037, .065), GOLD, 16)
    for z in (-.028, .005):
        ball(bee, (0, .039, z), (.041, .04, .013), INK, 12)
    for s in (-1, 1):
        ball(bee, (s*.047, .059, -.01), (.03, .014, .033), LINEN, 12)
    ball(bee, (0, .047, .044), (.034, .03, .028), INK, 12)
    for s in (-1, 1):
        ball(bee, (s*.015, .063, .062), (.006,)*3, CREAM, 0)
    save(bee, "counter_bee")
    snail = Relief()
    ball(snail, (0, .02, 0), (.042, .022, .078), LEAF, 16)
    ball(snail, (0, .043, -.016), (.055, .045, .049), SKY, 16)
    snail.cord([(.002*i*cos(.52*i), .089-i*.00078, -.014+.002*i*sin(.52*i)) for i in range(21)], .0048, TEAL, 6, Y)
    for s in (-1, 1):
        p = (s*.024, .066, .062)
        snail.cord([(0, .024, .041), p], .006, JADE, 6)
        ball(snail, p, (.011,)*3, INK, 0)
    save(snail, "counter_snail")


def pie(m, at, r, fruit=BERRY):
    # Woven strips follow the curve of the filling. A thumb-pinched edge hides their ends.
    m.profile(at, [(0, r*.78, .62), (.042, r*.93, .9), (.064, r, 1.12), (.072, r*.98, .9)], TEAL, 32)
    ball(m, add(at, (0, .066, 0)), (r*.965, .055, r*.965), fruit, 30)
    for axis in (0, 1):
        for j in range(-2, 3):
            off = r*.325*j
            path = []
            for k in range(15):
                x = (k-7)/7*sqrt(r*r*.91-off*off)
                y = .067+.055*sqrt(max(0, 1-(x*x+off*off)/(r*r*.935)))
                p = (x, y, off) if axis else (off, y, x)
                path.append(add(at, p, (0, .004*sin(5*k+j+pi*axis), 0)))
            m.cord(path, .013, "e6a559", 7, Y)
    hoop(m, [(add(at, (r*.94*cos(i*tau/56), .078+.005*sin(i*pi/2), r*.94*sin(i*tau/56))),
              .019+.003*cos(i*pi), 1) for i in range(56)], "d28944")


def pie_stand():
    m = Relief()
    m.profile(O, [(0, .135, .74), (.022, .149, .99), (.04, .11, 1.05), (.073, .053, .86),
                  (.137, .047, 1), (.176, .109, .8), (.204, .236, .94), (.217, .255, 1),
                  (.231, .245, 1.1), (.213, .22, .9), (.213, .03, 1)], LINEN, 32)
    circle(m, (0, .218, 0), .252, .007, TEAL)
    circle(m, (0, .06, 0), .07, .009, SKY)
    pie(m, (0, .215, 0), .217)
    for x, z in ((.018, .023), (-.022, .008)):
        strawberry(m, (x, .393, z), .032)
    save(m, "pie_stand")


def pie_safe():
    m = Relief()
    for x in (-.52, .52):
        for z in (-.216, .216):
            beam(m, (x*1.03, 0, z), (x, 1.14, z), .101, .103, OAK, .53+x)
    for h in (.174, .574, .984):
        plank(m, (0, h, 0), 1.14, .515, .055, HONEY, h)
    for i in range(6):
        board(m, (i-2.5)*.184, .628, .188, .96, -.25, -.206, "895138", .21*i, "upright")
    for side in (-1, 1):
        x = side*.27
        board(m, side*.519, .601, .052, .891, -.188, .226, WILLOW_DARK, .13*side, "upright")
        pie(m, (x, .178, .016), .193)
        pie(m, (x, .58, .016), .19, "a85134")
        # A pierced panel on each door. Staggered diamond gaps look into the shelves.
        for end in (-1, 1):
            board(m, x+.223*end, .588, .066, .839, .223, .292, TEAL, .21, "upright", .013)
        for y in (.192, .561, .982):
            board(m, x, y, .505, .065, .228, .297, TEAL, 0, "board", .017)
        for row in range(2):
            y = .382+.384*row
            for sign in (-1, 1):
                for k in range(-2, 3):
                    # Clip both diagonals to the frame.
                    offset = k*.137
                    u, v = max(-.207, -.17-offset), min(.207, .17-offset)
                    beam(m, (x+u, y+sign*(u+offset), .249+.008*sign),
                         (x+v, y+sign*(v+offset), .249+.008*sign), .026, .017, "bf8252", .14*k, None)
        ball(m, (side*.068, .562, .323), (.041, .042, .047), BRASS, 16)
        for y in (.273, .905):
            board(m, side*.494, y, .152, .062, .288, .312, INK, 0, None, .018)
            pin(m, side*.458, y, .318, .013)
    board(m, 0, 1.071, 1.152, .13, -.25, .295, OAK, .73)
    for i in range(3):
        bloom(m, ((i-1)*.164, 1.069, .3), Z, .055 if i == 1 else .038, LINEN)
    plank(m, (0, 1.157, 0), 1.246, .647, .063, HONEY, .34)
    save(m, "pie_safe")


def jam_crocks():
    m = Relief()
    for i, (tone, cap) in enumerate(((BERRY, LINEN), ("705079", SKY), ("d38a3b", "f7d396"))):
        jar = Relief()
        jar.profile(O, [(0, .078, .7), (.02, .099, .96), (.15, .094, 1), (.18, .077, .91), (.206, .078, .82)], tone, 20)
        cloth_lid(jar, .194, .082, cap, TEAL, n=32)
        ball(jar, (0, .096, .092), (.057, .042, .011), LINEN, 14)
        if i == 0:
            strawberry(jar, (0, .114, .108), .029)
        else:
            for k in range(i%2+1):
                ball(jar, (k*.031-.014*(i%2), .093, .1), (.024, .02, .011), tone, 12)
            plume(jar, (0, .107, .109), (.033, .129, .114), .013, JADE, normal=Z)
        put(m, jar, ((i-1)*.232, 0, -.083 if i == 1 else .031), spin(Y, .16*(i-1)), size=(.96, 1.14, .9)[i])
    save(m, "jam_crocks")


def bread_board():
    m = Relief()
    plank(m, (-.05, .044, 0), .55, .355, .044, OAK, .67, r=.036)
    plank(m, (.254, .04, 0), .193, .124, .032, OAK, .71)
    collar(m, (.308, .041, 0), .018, .005, DARK)
    loaf = Relief()
    shape = [(0, .087), (.014, .114), (.075, .118), (.116, .098), (.16, .058), (.17, .022)]
    end = .085
    loaf.profile(O, [(h, r, k) for (h, r), k in zip(shape, (.61, .86, 1, 1.13, 1.03, .87))], "c8823e", 28,
                 deform=lambda p, a, j, c: ((min(p[0]*1.56, end), p[1], p[2]), mul(c, 1+.047*sin(a*9+j))))
    # The crumb shows where it has been cut.
    half = [(h, sqrt(max(0, r*r-(end/1.56)**2))) for h, r in shape]
    face = [(w, h) for h, w in half if w] + [(0, .171)]
    face = face + [(-w, h) for w, h in face[-2::-1]]
    def crumb(part, scale, back, front, tone):
        part.slab([(w*scale, .08+(h-.08)*scale) for w, h in face], back, front, tone, .004, closed=True)
    loaf.plane((end, 0, 0), (0, 0, -1), Y)
    crumb(loaf, 1, -.004, .004, "c8823e")
    crumb(loaf, .86, .004, .008, "fbe6b4")
    for w, h in ((-.04, .05), (.035, .09), (-.01, .12), (.05, .045)):
        ball(loaf, (w, h, .009), (.008, .006, .002), "e6c184", 8)
    loaf.plane()
    # Three floury cuts, pressed into the crust.
    for k in range(3):
        score = []
        for j in range(-5, 6):
            t = j/5
            x, z = -.115+k*.07+.022*t, .08*t
            r = sqrt((x/1.56)**2 + z*z)
            y = min(.166, .172-.28*(r-.022), .159-1.1*(r-.058), .115-2.05*(r-.098))
            score.append(((x, y, z), .012-.01*t*t, 1))
        loaf.sweep(score, "f9d391", 10)
    put(m, loaf, (-.13, .044, -.018), spin(Y, -.48))
    piece = Relief()
    piece.plane((0, 0, 0), (0, 0, -1), (-1, 0, 0))
    crumb(piece, 1, 0, .024, "c8823e")
    crumb(piece, .85, .024, .03, "fbe6b4")
    for w, h in ((-.035, .06), (.04, .08), (0, .12)):
        ball(piece, (w, h, .031), (.008, .006, .002), "e6c184", 8)
    piece.plane()
    put(m, piece, (.175, .046, .012), spin(Y, .2))
    for i in range(7):
        ball(m, (.02+.05*cos(i*4), .049, .1+.04*sin(i*2)), (.01, .007, .009), CRUST, 0)
    save(m, "bread_board")


def copper_pans():
    m = Relief()
    board(m, 0, .797, 1.41, .11, -.121, -.04, HONEY, .59)
    for i, radius in enumerate((.172, .236, .15)):
        x = (i-1)*.457
        y = (.345, .275, .375)[i]
        deep = i == 2
        front = .115 if deep else .06
        pan = (x, y, 0)
        flare = .97 if deep else .84
        m.profile(pan, [(-.075, radius*1.02, 1), (-.052, radius*.98, .92),
                        (front-.028, radius*flare, 1.04), (front-.006, radius*flare*.93, 1.12),
                        (front, .02, .96)], "b9502f", 32, Z)
        # Rolled lip, bright edge and a gleam.
        for z, r, tone, wire in ((-.07, radius*1.05, "f0a878", .013), (front-.012, radius*flare*.95, "e0875a", .007)):
            hoop(m, [((x+r*cos(j*tau/36), y+r*sin(j*tau/36), z), wire, 1) for j in range(36)], tone, 8, Z)
        m.cord([(x+radius*flare*.66*cos(a), y+radius*flare*.66*sin(a), front+.001)
                for a in (1.9+.14*j for j in range(9))], .009, "ffc9a0", 7, Z, True)
        top = y+radius*.93
        beam(m, (x, top, -.028), (x, .748, -.022), .052, .026, "b9502f", i*.21)
        hoop(m, [((x+.03*cos(j*tau/20), .774+.034*sin(j*tau/20), -.018), .012, 1) for j in range(20)],
             "d9744a", 8, Z)
        for dy in (-.004, .045):
            pin(m, x, top+dy, -.008, .011)
        pin(m, x, .8, -.014, .022)
        if i == 1:
            bloom(m, add(pan, (0, 0, front+.008)), Z, .066, "f4bd8c")
    save(m, "copper_pans")


def dough_trough():
    m = Relief()
    for s in (-1, 1):
        for z in (-.196, .196):
            beam(m, (s*.357, 0, z), (s*.31, .503, z), .077, .086, OAK, .41*s)
        board(m, 0, .315, .716, .075, s*.19-.028, s*.19+.028, OAK, .64)
    m.profile((0, .373, 0), [(0, .196, .63), (.037, .22, .91), (.181, .282, 1.03), (.207, .292, .97),
                           (.218, .272, 1.12), (.195, .249, .93), (.056, .196, .76)], HONEY, 32,
              deform=lambda p, a, j, c: ((p[0]*1.79, p[1], p[2]), mul(c, .96+.09*sin(a*7))))
    ball(m, (-.041, .51, 0), (.35, .132, .207), "f7deb0", 24)
    for x in (-.115, -.06, .02):
        ball(m, (x, .624, .072*cos(x*36)), (.049, .021, .036), "f9dfb4", 10)
    # Linen drawn half over it, hanging off the front.
    def cloth_at(u, v):
        x, z = -.37+.33*u, -.19+.52*v
        d = 1-((x+.041)/.35)**2-(z/.207)**2
        y = max(.596, .51+.132*sqrt(max(0, d))+.012)+.006*sin(u*9+v*4)
        if z > .265:
            y -= (z-.265)*2.6
            z = .3+(z-.265)*.25
        return x+.008*sin(v*11), y, z
    across, along = 12, 20
    for side, lift in ((1, .012), (-1, 0)):
        rows = []
        for j in range(along+1):
            tone = "5f9a92" if j in (3, 16) else "f4e7cd"
            rows.append([m.point(add(cloth_at(i/across, j/along), (0, lift, 0)),
                                 paint(tone, .97+.04*sin(i+j*.7))) for i in range(across+1)])
        for low, high in zip(rows, rows[1:]):
            for i in range(across):
                for tri in ((low[i], high[i+1], low[i+1]), (low[i], high[i], high[i+1])):
                    m.faces.append(tri[::side])
    # A beech rolling pin resting across the rim.
    axis = unit((.29, .01, 1))
    collar(m, (.302, .646, 0), .032, .825, OAK, axis, 14)
    collar(m, (.302, .646, 0), .068, .551, "dba468", axis, 18)
    for s in (-1, 1):
        collar(m, add((.302, .646, 0), mul(axis, s*.369)), .041, .116, TEAL, axis, 16)
    save(m, "dough_trough")


def umbrella_crock():
    m = Relief()
    m.profile(O, [(0, .162, .64), (.034, .19, .9), (.184, .211, 1), (.421, .189, 1.04),
                  (.485, .206, .9), (.51, .198, .98), (.515, .171, .91), (.485, .167, .81), (.18, .153, .41)],
              "ba6946", 27)
    for height in (.116, .379):
        circle(m, (0, height, 0), .199, .009, LINEN)
    for i in range(8):
        a = i*tau/8
        bloom(m, (.207*cos(a), .237, .207*sin(a)), (cos(a), .04, sin(a)), .061, CREAM if i%2 else GOLD)
    for i, tone in enumerate((TEAL, BRICK)):
        parasol = Relief()
        h = 1.119 if i == 0 else .963
        parasol.cord([(0, .241, 0), (0, h-.015, 0)]+[(.061-.061*cos(j*pi/10), h+.064*sin(j*pi/10), 0)
                                                       for j in range(11)]+[(.122, h-.041, 0)], .021, HONEY, 10, Z, True)
        def pleat(p, a, j, tint):
            fold = sin(a*8)
            k = 1+.123*fold
            return (p[0]*k, p[1]+(.014*fold if j == 3 else 0), p[2]*k), mul(tint, .96+.11*fold)
        parasol.profile(O, [(.303, .021, .7), (.603, .063, .91), (.723, .077, 1), (h-.093, .12, .95),
                            (h-.11, .038, .53)], tone, 32, deform=pleat)
        collar(parasol, (0, .731, 0), .09, .049, "f9ce86", n=18)
        put(m, parasol, ((i-.5)*.021, 0, .034*(-1)**i), spin(Z, .193*(-1)**i))
    save(m, "umbrella_crock")


ALL = (bark_slide, willow_lookout, ring_toss, seed_pairs, bee_and_snail, pie_safe, jam_crocks, bread_board,
       copper_pans, dough_trough, pie_stand, umbrella_crock)

if __name__ == "__main__":
    wanted = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    for build in ALL:
        if not wanted or build.__name__ in wanted:
            build()
