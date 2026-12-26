"""Cottage, picnic and play pieces. Run with Blender --background --python tools/models/play.py.
Optional -- NAME ... selects pieces (moving parts are built with their parent).
Follow with finish.py including the separate pea, plank, ball, handle and pin.
"""
import sys
from math import copysign, cos, pi, sin, tau
from pathlib import Path

import bpy
from mathutils import Vector, geometry, noise

sys.path.insert(0, str(Path(__file__).resolve().parent))
from cottage import Relief
from decorations import BRICK, GOLD, SAGE, ball, beam, bloom, board, flat, hoop, weaver
from decorations_more import BARK, bark_round, cup, put, spin
from garden_kit import O, X, Y, Z, add, mul, paint, unit
from gathering import WILLOW, WILLOW_DARK, log, moss, pinecone
from market import CREAM, DARK, HONEY, OAK
from structures import BRASS, ROPE, TEAL, collar, save
from wildlife import plume

LINEN, RUSSET, JADE, SKY = "f6e5c5", "a54f37", "689453", "7099a4"
HATS = ("b94c37", "dca445", "567b99", "905477")


def pin(m, x, y, z, r=.018):
    collar(m, (x, y, z), r, .015, BRASS, Z, 12)


def hopping_round():
    m = Relief()
    bark_round(m, .385, .28, seed=2)
    for i, angle in enumerate((.6, 2.9, 4.2)):
        p = (.452*cos(angle), .04, .452*sin(angle))
        moss(m, p, .076, 7, .043)
        if i == 0:
            bloom(m, add(p, (.01, .052, .01)), (.7, 1, .6), .05, CREAM)
    # A child's carved trail mark beside the growth rings.
    for sign in (-1, 1):
        m.cord([(sign*.09, .28, .09), (0, .28, -.04)], .011, RUSSET, 7, Y)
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
    for tri in faces:
        m.faces.append(tuple(rows[1][i] for i in tri))
        m.faces.append(tuple(rows[0][i] for i in tri[::-1]))
    m.strip(*rows)
    hoop(m, [((x, y, front), .014, 1.04) for x, y in outline], color, 7, Z)


def photo_board():
    m = Relief()
    for i, x in enumerate((-.98, 0, .98)):
        beam(m, (x, -.03, -.095), (x+.012*sin(i), 1.14, -.095), .11, .11, OAK, .23*i)
        board(m, x, .047, .146, .12, -.34, .34, BARK, .42)
    board(m, 0, .35, 2.16, .19, -.055, .01, "ad7a50", .65)
    for i, x in enumerate((-.51, .51)):
        # Open from above, with room for the tallest hat.
        rim = [(.31*cos(pi+j*pi/18), 1.02+.32*sin(pi+j*pi/18)) for j in range(19)]
        if i:
            outside = [(-.46, 1.17), (-.49, .91), (-.47, .63), (-.4, .46), (-.25, .32), (-.09, .26),
                       (.0, .13), (.1, .065), (.07, .22), (.28, .34), (.42, .48), (.49, .72), (.48, 1.08), (.44, 1.17)]
        else:
            outside = [(-.43, 1.17), (-.49, 1.03), (-.46, .83), (-.33, .53), (-.08, .13), (.02, .06),
                       (.19, .29), (.37, .62), (.49, .98), (.46, 1.15)]
        outline = [(x+u, y) for u, y in outside+[(.32, 1.15)]+rim[::-1]+[(-.32, 1.15)]]
        cutout(m, outline, .01, .095, "bf4f55" if i else "dc853b")
        for s in (-1, 1):
            for k in range(3):
                root = (x+s*.39, 1.1, .056)
                plume(m, root, add(root, (s*(k-1)*.1, .22+.1*(k == 1), .02*k)), .072,
                      ("658941", "87a951", "5b803d")[k], normal=Z, thickness=.34)
            bloom(m, (x+s*.39, 1.11, .116), Z, .063, LINEN)
        if not i:
            for j in range(4):
                a = .075*(-1)**j
                m.cord([(x+a-.078, .295+j*.095, .095), (x+a+.044, .305+j*.095, .097)], .011, RUSSET, 7, Z)
        else:
            for j in range(3):
                ball(m, (x-.22+j*.066, .49-.028*j, .095), (.023, .023, .01), "f6b397", 10)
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
    board(m, 0, 0, 2.57, .15, -.195, .195, "7e9b46", .63, r=.07)
    for s in (-1, 1):
        for z in (-.2, .2):
            m.sweep([((s*x, y, z*f), r, k) for x, y, r, k, f in
                     ((0, -.04, .049, .8, 1), (.52, -.028, .066, .9, 1), (1.14, .008, .065, 1, 1),
                      (1.3, .09, .068, 1.05, .76), (1.4, .2, .045, 1, .36), (1.445, .27, .009, .95, .02))],
                    "618442", 12, Z, soften=True)
        board(m, s*.985, .092, .49, .09, -.255, .255, HONEY, .43*s, r=.044)
        for z in (-.15, .15):
            beam(m, (s*.68, .052, z), (s*.71, .41, z), .06, .065, OAK, .4)
        collar(m, (s*.71, .4, 0), .043, .48, "e6bc72", Z, 16)
        for z in (-.234, .234):
            collar(m, (s*.71, .4, z), .049, .05, RUSSET, Z, 14)
    save(m, "seesaw_plank")
    pea = Relief()
    ball(pea, O, (.164, .16, .16), "a7bb58", 24)
    for x in (-.052, .052):
        ball(pea, (x, .02, .149), (.012, .018, .009), DARK, 12)
    plume(pea, (0, .136, 0), (.145, .212, -.01), .06, JADE, normal=Z)
    save(pea, "seesaw_pea")


def fabric(m, width, depth, cols, rows, shades, trim):
    """Gingham or rushes, with continuous ripples across the changes in thread color."""
    def hem(u, v):
        x, z = (u/cols-.5)*width, (v/rows-.5)*depth
        p = noise.noise(Vector((x*3, .23, z*3)))
        return x+.009*sin(z*8), .021+.009*p, z+.01*sin(x*5)
    for i in range(cols):
        for j in range(rows):
            tone = shades[i % 2+j % 2]
            corners = [hem(i+a, j+b) for a, b in ((0, 0), (0, 1), (1, 1), (1, 0))]
            m.cap([m.point(p, paint(tone, .97+.04*sin(i*3+j*7)+2*(p[1]-.02))) for p in corners])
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
    fabric(m, 2.45, 1.95, 15, 12, (LINEN, "dc9882", "b65744"), RUSSET)
    for s in (-1, 1):
        for j in range(29):
            z = (j-14)*.066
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
    board(m, 0, .442, 1.83, .105, -.28, .28, HONEY, .7, r=.05)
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
            put(m, boot, ((i-1.5)*.408+s*.087, .103, .046), spin(Y, .12*s+.057*i), size=.88+.035*i)
    # A tenant on the toe of the smallest boot.
    m.cord([(-.74, .212, .159), (-.665, .213, .168), (-.646, .238, .165)], .014, SAGE, 7, Z)
    ball(m, (-.697, .24, .164), (.032, .029, .022), "ce8844", 12)
    for s in (-1, 1):
        m.cord([(-.646, .235, .165), (-.637+s*.012, .267, .172)], .004, SAGE, 5, Z)
    save(m, "boot_bench")


def hat_pegs():
    m = Relief()
    board(m, 0, .214, 1.48, .206, -.154, -.052, HONEY, .133, r=.08)
    for i, color in enumerate(HATS):
        x, y = (i-1.5)*.333, .2+.031*sin(i*4)
        end = (x+.043*cos(i*5), y+.076, .105)
        m.cord([(x, y, -.07), (x, y+.023, .044), end], .037, OAK, 10, X, True)
        ball(m, end, (.061, .068, .054), color, 16)
        bloom(m, add(end, (0, .006, .053)), Z, .032, CREAM)
    for s in (-1, 1):
        pin(m, s*.65, .216, -.046)
    save(m, "hat_pegs")


def footprint_mat():
    m = Relief()
    fabric(m, 1.71, .93, 21, 14, ("c8945a", "d0a366", "d8b37b"), TEAL)
    for i in range(5):
        foot = Relief()
        ball(foot, (0, 0, -.042), (.069, .009, .081), "855838", 14)
        ball(foot, (0, 0, .064), (.053, .009, .038), "986540", 12)
        for k in range(4):
            ball(foot, (.087*sin(k*2), 0, .115+.033*cos(k)), (.012, .006, .012), BARK, 0)
        put(m, foot, ((i-2)*.243, .029, .11*(-1)**i), spin(Y, .22*sin(i)-1.28))
    for i in (-1, 1):
        bloom(m, (i*.715, .036, i*.315), Y, .078, CREAM)
    save(m, "footprint_mat")


def pressed_bloom():
    m = Relief()
    board(m, 0, .405, .674, .796, -.069, .012, OAK, .73)
    board(m, 0, .405, .606, .738, .011, .023, LINEN, 0, None)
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
