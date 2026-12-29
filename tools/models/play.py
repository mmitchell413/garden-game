"""Cottage, picnic and play pieces. Run with Blender --background --python tools/models/play.py.
Optional -- NAME ... selects pieces (moving parts are built with their parent).
Follow with finish.py including the separate pea, plank, ball, handle and pin.
"""
import sys
from math import copysign, cos, pi, sin, sqrt, tau
from pathlib import Path

import bpy
from mathutils import Vector, geometry, noise

sys.path.insert(0, str(Path(__file__).resolve().parent))
from kit.core import O, X, Y, Z, add, mul, paint, unit
from kit.files import save
from kit.palette import BARK, BRASS, BRICK, CREAM, DARK, GOLD, HONEY, JADE, OAK, ROPE, TEAL, WILLOW, WILLOW_DARK
from kit.place import flat, put, spin
from kit.plants import bloom, moss, pinecone, plume
from kit.pottery import cup
from kit.relief import Relief
from kit.rope import weaver
from kit.shapes import ball, collar, hoop
from kit.wood import bark_round, beam_inside_out as beam, board, log

LINEN, RUSSET, SKY = "f6e5c5", "a54f37", "7099a4"
HATS = ("b94c37", "dca445", "567b99", "905477")


def pin(m, x, y, z, r=.018):
    collar(m, (x, y, z), r, .015, BRASS, Z, 12)


def boot_print(m, x, y, z, turn, tone, tread, size=1):
    """A sole and a heel pressed flat, toe towards -Z before turning."""
    part = Relief()
    flat(part)
    sole = [(.054*cos(i*tau/20)*(1+.08*sin(i*tau/20)), .035+.07*sin(i*tau/20)) for i in range(20)]
    heel = [(.042*cos(i*tau/16), -.075+.034*sin(i*tau/16)) for i in range(16)]
    for outline in (sole, heel):
        part.slab(outline, 0, .007, tone, .003, closed=True)
    part.plane()
    for v, half in ((.072, .03), (.042, .043), (.012, .042), (-.075, .03)):
        part.cord([(-half, .008, -v+.008), (0, .008, -v-.008), (half, .008, -v+.008)], .005, tread, 5, Y)
    put(m, part, (x, y, z), spin(Y, turn), size=size)


def hopping_round():
    m = Relief()
    bark_round(m, .385, .28, seed=2)
    for i, angle in enumerate((.6, 2.9, 4.2)):
        p = (.452*cos(angle), .04, .452*sin(angle))
        moss(m, p, .076, 7, .043)
        if i == 0:
            bloom(m, add(p, (.01, .052, .01)), (.7, 1, .6), .05, CREAM)
    # A child's carved footprint: hop here.
    boot_print(m, 0, .277, 0, .25, "9a5a34", "e2ac70", 1.35)
    save(m, "hopping_round")


def balance_branch():
    m = Relief()
    for x in (-.87, .87):
        foot = Relief()
        bark_round(foot, .23, .19, seed=x)
        put(m, foot, (x, 0, 0))
        moss(m, (x, .04, .22), .065, 6, .045)
    wood = Relief()
    log(wood, 0, .21, .236, -1.19, 1.19, BARK, 3)
    # Plane the top of a fallen limb flat, leaving its bark on both sides.
    wood.points = [(x, min(y, .325), z) for x, y, z in wood.points]
    put(m, wood, O, spin(Y, pi/2))
    flat(m)
    board(m, 0, 0, 2.39, .41, .31, .36, "d99e61", .36, r=.055)
    m.plane()
    for x in (-.89, .89):
        for k in (-1, 0, 1):
            hoop(m, [((x+.032*k, .183+.18*sin(i*tau/24), .248*cos(i*tau/24)), .016, 1) for i in range(24)], ROPE, ref=X)
    save(m, "balance_branch")


def cutout(m, outline, back, front, color):
    """Blender tessellation keeps the two deep, open notches clear on both faces."""
    pts = [Vector((x, y, 0)) for x, y in outline]
    faces = geometry.tessellate_polygon([pts])
    # Some Blender versions return vertex indices, others the original vectors.
    faces = [tuple(k if isinstance(k, int) else pts.index(k) for k in tri) for tri in faces]
    rows = []
    for z, shade in ((back, .82), (front, 1)):
        rows.append([m.point((x, y, z), paint(color, shade+.055*sin(8*x+5*y))) for x, y in outline])
    for z, shade, row, way in ((back, .82, rows[0], -1), (front, 1, rows[1], 1)):
        middles = {}
        def middle(a, b):
            if (a, b) not in middles:
                p = mul(add(m.points[a], m.points[b]), .5)
                middles[a, b] = middles[b, a] = m.point(p, paint(color, shade+.055*sin(8*p[0]+5*p[1])))
            return middles[a, b]
        def split(a, b, c, depth):
            if not depth:
                m.faces.append((a, b, c)[::way])
                return
            d, e, f = middle(a, b), middle(b, c), middle(c, a)
            for tri in ((a, d, f), (d, b, e), (f, e, c), (d, e, f)):
                split(*tri, depth-1)
        for tri in faces:
            split(*(row[i] for i in tri), 3)
    # The sides get their own corners, so the faces stay flat and bright.
    m.strip(*([m.point(m.points[i], m.colors[i]) for i in row] for row in rows))
    hoop(m, [((x, y, front), .014, 1.04) for x, y in outline], color, 7, Z)


def photo_board():
    m = Relief()
    for i, x in enumerate((-.98, 0, .98)):
        beam(m, (x, -.03, -.095), (x+.012*sin(i), 1.14, -.095), .11, .11, OAK, .23*i)
        board(m, x, .047, .146, .12, -.34, .34, BARK, .42)
    board(m, 0, .35, 2.16, .19, -.055, .01, "ad7a50", .65)
    # Open from above, with room for the tallest hat.
    notch = [(.31*cos(pi+j*pi/18), 1.02+.32*sin(pi+j*pi/18)) for j in range(19)]
    carrot = [(-.44, 1.16), (-.475, 1.04), (-.44, .86), (-.35, .66), (-.25, .47), (-.15, .29),
              (-.05, .14), (.04, .04), (.11, .02), (.12, .08), (.19, .25), (.29, .46), (.38, .68),
              (.455, .9), (.475, 1.05), (.44, 1.16)]
    radish = [(-.42, 1.16), (-.485, 1.0), (-.49, .8), (-.445, .6), (-.33, .43), (-.18, .33),
              (-.07, .28), (-.025, .19), (.03, .09), (.14, .035), (.15, .07), (.075, .13),
              (.05, .21), (.075, .28), (.19, .33), (.34, .43), (.45, .6), (.49, .8), (.485, 1.0), (.42, 1.16)]
    for i, x in enumerate((-.51, .51)):
        outline = [(x+u, y) for u, y in (radish if i else carrot)+[(.32, 1.15)]+notch[::-1]+[(-.32, 1.15)]]
        cutout(m, outline, .01, .095, "e0446a" if i else "ff9a30")
        if i:
            # The white tip of a breakfast radish.
            tip = [(-.3, .415), (-.18, .33), (-.07, .28), (-.025, .19), (.03, .09), (.14, .035),
                   (.15, .07), (.075, .13), (.05, .21), (.075, .28), (.19, .33), (.3, .41),
                   (.15, .47), (0, .445), (-.15, .475)]
            cutout(m, [(x+u, y) for u, y in tip], .09, .104, "fff4e4")
        else:
            for j, (u, y, w) in enumerate(((-.3, .7, .17), (.17, .56, .2), (-.12, .4, .15),
                                           (.03, .25, .11), (.29, .82, .14))):
                m.cord([(x+u-w*.5, y+.012, .097), (x+u, y-.012, .103), (x+u+w*.5, y+.016, .097)],
                       .011, "c4621f", 7, Z, True)
        for s in (-1, 1):
            root = (x+s*.39, 1.11, .045)
            if i:
                # Two broad radish leaves to each shoulder, with pale ribs.
                for k, (du, dy) in enumerate(((s*.17, .27), (-s*.01, .4))):
                    end = add(root, (du, dy, .01*k))
                    plume(m, root, end, .165, ("5b8a3a", "79a646")[k], normal=Z, thickness=.08)
                    m.cord([add(root, (0, 0, .032)), add(root, (du*.6, dy*.6, .05))], .007, "c3d88a", 6, Z)
            else:
                # Feathery carrot fronds.
                for k, (du, dy) in enumerate(((s*.2, .24), (s*.08, .46), (-s*.05, .36))):
                    end = add(root, (du, dy, -.01))
                    tone = ("5f8f3c", "86b04c", "6f9e43")[k]
                    m.cord([root, add(root, (du*.55, dy*.55, .006)), end], .011, tone, 6, Z, True)
                    for t in (.38, .58, .78):
                        at = add(root, (du*t, dy*t, .006))
                        for side in (-1, 1):
                            way = (du*.2-side*dy*.22, dy*.2+side*du*.22, 0)
                            plume(m, at, add(at, way), .032, tone, normal=Z, thickness=.3, distant=True)
            bloom(m, (x+s*.39, 1.09, .116), Z, .055, LINEN)
    for x in (-.985, 0, .985):
        pin(m, x, .36, .014)
    save(m, "photo_board")


def peapod_seesaw():
    # Everything on the pivot is in the axle's coordinate system.
    base = Relief()
    for side in (-1, 1):
        z = side*.31
        board(base, 0, .06, .8, .135, z-.081, z+.081, OAK, .51)
        for s in (-1, 1):
            beam(base, (.27*s, .07, z), (0, .42, z), .145, .115, HONEY, .3*s)
        collar(base, (0, .42, z), .105, .185, TEAL, Z, 22)
        collar(base, (0, .42, z+.095*side), .055, .03, BRASS, Z, 14)
    collar(base, (0, .42, 0), .07, .71, DARK, Z)
    save(base, "peapod_seesaw")
    m = Relief()
    # Half an open pod: rounded underneath, with curled tips and a rolled lip.
    hull = [(-1.47, .25, .012), (-1.38, .15, .075), (-1.22, .065, .15), (-.95, .04, .205),
            (-.5, .03, .232), (0, .025, .24), (.5, .03, .232), (.95, .04, .205),
            (1.22, .065, .15), (1.38, .15, .075), (1.47, .25, .012)]
    def scoop(p, a, i, tint):
        x, y, r = hull[i]
        below = min(0, p[1]-y)
        inside = p[1] > y
        return (p[0], y+below*.72, p[2]), mul(tint, .74 if inside else 1+.05*sin(a*3))
    m.sweep([((x, y, 0), r, 1) for x, y, r in hull], "93bd45", 22, Z, scoop)
    for side in (-1, 1):
        m.cord([(x, y+.008, side*r) for x, y, r in hull], .022, "b4d65e", 8, Z, True)
    m.cord([(x, y-.72*r, 0) for x, y, r in hull[1:-1]], .014, "6f9638", 7, Z, True)
    # Calyx and a curled stalk at one end.
    for k in range(5):
        a = k*tau/5
        plume(m, (-1.45, .235, 0), (-1.27, .15+.075*cos(a), .11*sin(a)), .045, "5d8332", normal=Y)
    m.cord([(-1.46-.006*i*.55-.04*sin(i*.42)*(i/16), .25+.012*i-.00045*i*i+.045*(1-cos(i*.42))*(i/16), 0)
            for i in range(17)], .015, "5d8332", 8, Z, True)
    # Peas still in their places.
    for x in (-.5, -.31, .31, .5):
        ball(m, (x, .045, 0), (.098, .082, .125), "c3de68", 18)
    for s in (-1, 1):
        board(m, s*.985, .092, .49, .09, -.255, .255, HONEY, .43*s, r=.044)
        for z in (-.15, .15):
            beam(m, (s*.68, .052, z), (s*.71, .41, z), .06, .065, OAK, .4)
        collar(m, (s*.71, .4, 0), .043, .48, "e6bc72", Z, 16)
        for z in (-.234, .234):
            collar(m, (s*.71, .4, z), .049, .05, RUSSET, Z, 14)
    save(m, "seesaw_plank")
    pea = Relief()
    ball(pea, O, (.164, .16, .16), "c3de68", 24)
    for x in (-.052, .052):
        ball(pea, (x, .02, .149), (.012, .018, .009), DARK, 12)
    pea.cord([(-.032, -.036, .155), (0, -.052, .154), (.032, -.036, .155)], .007, DARK, 6, Z, True)
    for x in (-.092, .092):
        ball(pea, (x, -.028, .132), (.022, .013, .008), "e89a7c", 10)
    save(pea, "seesaw_pea")


def fabric(m, width, depth, cols, rows, shades, trim, fold=None):
    """Gingham or rushes, with continuous ripples across the changes in thread color.
    "fold" turns back the corner where column plus row is greater than it."""
    def hem(u, v):
        lift = 0
        if fold and u+v > fold:
            lift = .016+.012*min(1, (u+v-fold))
            u, v = fold-v, fold-u
        x, z = (u/cols-.5)*width, (v/rows-.5)*depth
        p = noise.noise(Vector((x*3, .23, z*3)))
        return x+.009*sin(z*8), .021+.009*p+lift, z+.01*sin(x*5)
    for i in range(cols):
        for j in range(rows):
            tone = shades[i % 2+j % 2]
            halves = [((0, 0), (0, 1), (1, 0)), ((0, 1), (1, 1), (1, 0))]
            for half in halves:
                over = fold and sum(i+a+j+b for a, b in half)/3 > fold
                corners = [hem(i+a, j+b) for a, b in half]
                ring = [m.point(p, paint(tone, (1.12 if over else .97)+.04*sin(i*3+j*7))) for p in corners]
                m.cap(ring[::-1] if over else ring)
    edge = ([hem(i, 0) for i in range(cols)] + [hem(cols, i) for i in range(rows)]
            + [hem(cols-i, rows) for i in range(cols)] + [hem(0, rows-i) for i in range(rows)])
    hoop(m, [(p, .016, .97+.08*sin(k)) for k, p in enumerate(edge)], trim)
    for k in range(len(edge)):
        a, b = edge[k-1], edge[k]
        for t in (.23, .72):
            p = add(mul(a, t), mul(b, 1-t), (0, .015, 0))
            m.cord([p, add(p, mul(a, .19), mul(b, -.19))], .004, CREAM, 5, Y)


def checked_blanket():
    m = Relief()
    fabric(m, 2.45, 1.95, 15, 12, (LINEN, "d9695c", "a8322c"), RUSSET, fold=22)
    for s in (-1, 1):
        for j in range(29):
            z = (j-14)*.066
            if s > 0 and z > .15:
                continue
            m.cord([(s*1.22, .02, z), (s*1.255, .022, z-.004), (s*(1.293+.012*sin(j)), .006, z+.01*sin(j))],
                   .011, (LINEN, "d89678")[j % 2], 6, Y)
    save(m, "checked_blanket")


def lidded_hamper():
    m = Relief()
    def rim(y, k=1):
        def curve(x):
            return copysign(abs(x)**.5, x)
        return [(.41*k*curve(cos(i*tau/32)), y, .265*k*curve(sin(i*tau/32))) for i in range(32)]
    low, high = rim(.02, .86), rim(.435)
    for a, b in zip(low, high):
        m.cord([a, b], .016, WILLOW_DARK, 6)
    for i in range(10):
        weaver(m, rim(.04+.041*i, .86+i*.016), .023, (WILLOW, "bc844e", "d29e65")[i % 3], i, .018,
               way=lambda p: unit((p[0], 0, p[2])), closed=True)
    flat(m)
    board(m, 0, 0, .697, .436, .008, .043, OAK, .13, r=.09)
    board(m, 0, 0, .84, .537, .413, .483, "dca663", .37, r=.095)
    m.plane()
    for y, k in ((.03, .87), (.413, 1.03), (.471, 1.02)):
        hoop(m, [(p, .028, .94+.08*sin(i*2)) for i, p in enumerate(rim(y, k))], WILLOW_DARK)
    for i in range(12):
        x = (i-5.5)*.061
        m.cord([(x, .482, -.24), (x+.008, .485, .24)], .006, WILLOW, 6, Y)
    for s in (-1, 1):
        z = s*.067
        m.cord([(.32*cos(j*pi/18), .475+.245*sin(j*pi/18), z) for j in range(19)], .022, WILLOW_DARK, 8, Z, True)
        board(m, 0, .409, .09, .19, .258*s-.022, .258*s+.022, RUSSET, 0, None)
    pin(m, 0, .37, .288, .028)
    bloom(m, (-.225, .406, .28), Z, .075, CREAM)
    save(m, "lidded_hamper")


def mug_tray():
    m = Relief()
    flat(m)
    board(m, 0, 0, .55, .375, .003, .04, HONEY, .6, r=.055)
    m.plane()
    for s in (-1, 1):
        board(m, 0, .041, .529, .042, s*.18-.012, s*.18+.012, OAK, .48)
        m.cord([(s*(.26+.045*sin(j*pi/8)), .043+.043*sin(j*pi/8), .08*cos(j*pi/8)) for j in range(9)], .013, OAK)
    for i, color in enumerate(HATS):
        s = (-1)**i
        p = (s*(.111+.007*i), .04, -.087 if i < 2 else .084)
        r = .072-.003*(i % 3)
        cup(m, p, r, color, handle=(pi if s < 0 else 0)+.18*sin(i*5))
        hoop(m, [(add(p, (r*.943*cos(a*pi/12), r*1.38, r*.943*sin(a*pi/12))), .005, 1) for a in range(24)], LINEN)
        bloom(m, add(p, (0, .046, r*.97)), Z, .021, CREAM)
    save(m, "mug_tray")


def pinecone_skittles():
    # The track runs from +Z to -Z, with a return on the right. Deck height .22.
    m = Relief()
    for s in (-1, 1):
        board(m, 0, .067, 1.68, .16, s*1.23-.08, s*1.23+.08, OAK, .63)
    flat(m)
    for i in range(7):
        board(m, -.59+.185*i, 0, .184, 3.26, .134, .22, ("e2ac70", "da9f62", "e4b27a")[i % 3], .36*i, "lengthwise", .016)
    for i, x in enumerate((-.684, .586, .914)):
        board(m, x, 0, .092, 3.35 if i != 1 else 2.32, .11, .326, OAK, .24*i, "lengthwise")
    board(m, .75, 0, .255, 3.26, .136, .22, "987048", .41, "lengthwise")
    m.plane()
    for i, z in enumerate((-1.62, 1.62)):
        board(m, .115, .23, 1.67, .22, z-.049, z+.049, TEAL, .11*i)
        for x in (-.62, .85):
            pin(m, x, .243, z+.05)
    # Inlaid aiming diamonds and the lever's bracket.
    for j in range(5):
        x = (j-2)*.196-.05
        size = .07 if j == 2 else .046
        for depth, scale, color in ((.222, size, "503329"), (.224, size*.69, TEAL if j == 2 else LINEN)):
            m.cap([m.point((x+scale*cos(i*pi/2), depth, .42-1.63*scale*sin(i*pi/2)), paint(color)) for i in range(4)])
        if j == 2:
            collar(m, (x, .225, .42), .021, .005, LINEN)
    collar(m, (-.686, .35, 1.32), .082, .132, BRASS, X)
    save(m, "pinecone_skittles")
    handle = Relief()
    collar(handle, (0, .133, 0), .027, .28, DARK)
    ball(handle, (0, .285, 0), (.079, .073, .079), BRICK)
    bloom(handle, (0, .3, .075), Z, .033, CREAM)
    save(handle, "skittles_handle")
    pin_model = Relief()
    collar(pin_model, (0, .025, 0), .075, .05, TEAL, n=16)
    collar(pin_model, (0, .047, 0), .074, .016, GOLD, n=16)
    pinecone(pin_model, (0, .178, 0), .163, 0, 0, 34, .91, True)
    save(pin_model, "skittles_pin")
    orb = Relief()
    ball(orb, O, (.113,)*3, "ca6944", 22)
    for y in (-.036, .036):
        hoop(orb, [((.106*cos(i*tau/28), y, .106*sin(i*tau/28)), .005, 1) for i in range(28)], GOLD)
    bloom(orb, (0, 0, .112), Z, .039, CREAM)
    save(orb, "skittles_ball")


def boot_bench():
    m = Relief()
    for i in range(5):
        x = (i-2)*.408
        board(m, x, .208, .062, .43, -.24, .24, OAK, .17*i, "upright")
        pin(m, x, .39, .243, .013)
    board(m, 0, .073, 1.69, .061, -.245, .244, "99613c", .26)
    board(m, 0, .442, 1.83, .105, -.28, .2, HONEY, .7, r=.05)
    board(m, 0, .252, 1.66, .32, -.257, -.221, DARK, .42)
    for i in range(4):
        for s in (-1, 1):
            boot = Relief()
            color = HATS[i]
            # Toe, welt, turned leather cuff and a dark opening.
            ball(boot, (0, .023, .018), (.077, .022, .135), DARK, 14)
            ball(boot, (0, .066, .045), (.074, .059, .119), color, 14)
            boot.profile((0, 0, -.037), [(.023, .066, .69), (.095, .069, .89), (.174, .066, 1),
                                        (.197, .074, 1.06), (.212, .08, .87), (.214, .061, .68), (.18, .056, .3)], color, 14)
            collar(boot, (0, .185, -.037), .074, .019, "dcaf75", n=16)
            slump = (spin(Z, .42),) if i == 2 and s > 0 else ()
            put(m, boot, ((i-1.5)*.408+s*.087, .103+(.018 if slump else 0), .128), *slump,
                spin(Y, .12*s+.057*i), size=.88+.035*i)
    # A tenant on the toe of the smallest boot.
    m.cord([(-.775, .178, .262), (-.69, .18, .27), (-.625, .19, .272), (-.602, .236, .272)],
           .025, "a8c46a", 10, Z, True)
    ball(m, (-.7, .238, .266), (.064, .06, .046), "e89a44", 20)
    m.cord([(-.7+.0028*i*cos(i*.42), .238+.0028*i*sin(i*.42), .266+.047*sqrt(max(0, 1-(.0028*i/.062)**2)))
            for i in range(20)], .0075, "8a4a24", 6, Z, True)
    for s in (-1, 1):
        eye = (-.598+s*.024, .29, .276)
        m.cord([(-.604, .236, .274), eye], .007, "a8c46a", 6, Z)
        ball(m, eye, (.013,)*3, "302a34", 10)
    save(m, "boot_bench")


def hat_pegs():
    m = Relief()
    board(m, 0, .214, 1.48, .206, -.154, -.052, HONEY, .133, r=.08)
    ends = []
    for i, (reach, rise) in enumerate(((.15, .13), (.19, .1), (.14, .15), (.18, .12))):
        x, y = (i-1.5)*.333, .17+.031*sin(i*4)
        lean = .03*cos(i*5)
        end = (x+lean, y+rise, reach-.05)
        m.sweep([((x, y, -.07), .045, .8), ((x+lean*.2, y+.01, .02), .032, .95),
                 ((x+lean*.6, y+rise*.45, reach-.08), .028, 1), (end, .042, 1.08),
                 (add(end, (lean*.12, .03, .004)), .03, 1.1), (add(end, (lean*.2, .048, .006)), .006, 1.1)],
                OAK, 14, X, soften=True)
        collar(m, (x, y, -.048), .058, .016, HATS[i], Z, 18)
        ends.append(end)
    # Somebody's straw sun hat, hung up by its brim.
    hat = Relief()
    def wave(p, a, i, tint):
        return (p[0], p[1], p[2]+(.012*sin(3*a) if i in (1, 2) else 0)), mul(tint, 1+.05*sin(22*a))
    hat.profile(O, [(-.008, .05, .8), (-.006, .15, .9), (.012, .147, 1.1), (.018, .07, .95)],
                "e8c06a", 40, Z, deform=wave)
    hat.profile(O, [(.01, .079, .85), (.045, .076, 1), (.075, .06, 1.08), (.09, .033, 1.12), (.094, .003, 1.1)],
                "e8c06a", 28, Z)
    for r, z in ((.128, .016), (.103, .019)):
        hoop(hat, [((r*cos(i*tau/40), r*sin(i*tau/40), z), .0045, 1) for i in range(40)], "c8964a", 6, Z)
    hoop(hat, [((.078*cos(i*tau/30), .078*sin(i*tau/30), .032), .014, 1) for i in range(30)], HATS[0], 8, Z)
    for du in (-.022, .024):
        plume(hat, (.052, -.058, .045), (.075+du, -.165, .035), .022, HATS[0], normal=Z)
    bloom(hat, (.052, -.058, .062), Z, .036, LINEN)
    x, y, z = ends[2]
    put(m, hat, (x, y-.11, z+.022), spin(Z, -.14), spin(X, .1))
    for s in (-1, 1):
        pin(m, s*.65, .216, -.046)
    save(m, "hat_pegs")


def footprint_mat():
    m = Relief()
    fabric(m, 1.71, .93, 21, 14, ("c8945a", "d0a366", "d8b37b"), TEAL)
    # Left, right, left: someone walked straight in with muddy boots.
    for i in range(5):
        boot_print(m, (i-2)*.245, .029, .105*(-1)**i, -pi/2+.14*(-1)**i, "6e4026", "b98a5c", 1.15)
    for i in (-1, 1):
        bloom(m, (i*.715, .036, i*.315), Y, .078, CREAM)
    save(m, "footprint_mat")


def pressed_bloom():
    m = Relief()
    board(m, 0, .405, .674, .796, -.069, .012, OAK, .73)
    board(m, 0, .405, .606, .738, .011, .023, LINEN, 0, None)
    sheet = [[m.point((-.29+.58*i/8, .045+.72*j/10, .026), paint("fff1d4", .99+.015*sin(i*2+j*3)))
              for i in range(9)] for j in range(11)]
    for low, high in zip(sheet, sheet[1:]):
        for i in range(8):
            m.faces.extend([(low[i], low[i+1], high[i+1]), (low[i], high[i+1], high[i])])
    for i in (-1, 1):
        board(m, .313*i, .405, .061, .796, -.016, .071, HONEY, .31*i, "upright", .018)
        board(m, 0, .405+i*.37, .588, .065, .014, .072, OAK, .44*i, r=.016)
        for y in (.049, .766):
            pin(m, .313*i, y, .074, .012)
    # The actual blossom comes from PlantShapes. Press it against these dried leaves.
    m.cord([(-.051, .114, .034), (.014, .318, .034), (0, .508, .033)], .008, "879354", 7, Z)
    for i in (-1, 1):
        plume(m, (0, .216+.05*i, .037), (.156*i, .335+.04*i, .037), .049, "95a05c", normal=Z, thickness=.13)
    board(m, -.031, .159, .107, .032, .043, .048, "d7b781", 0, None, .004)
    save(m, "pressed_bloom")


ALL = (hopping_round, balance_branch, photo_board, peapod_seesaw, checked_blanket, lidded_hamper,
       mug_tray, pinecone_skittles, boot_bench, hat_pegs, footprint_mat, pressed_bloom)

if __name__ == "__main__":
    wanted = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    for build in ALL:
        if not wanted or build.__name__ in wanted:
            build()
