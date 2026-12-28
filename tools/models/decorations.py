"""Build the crafted decorations of the first batch: seats, stonework, pots, yard art and comforts.

The stones are sculpted, so this needs Blender's Python like gathering.py does:
    blender --background --python tools/models/decorations.py
Add -- NAME [NAME ...] to build only some. Run finish.py with the same names afterwards.

Everything faces +Z. Parts that move are models of their own, see src/world/moving_decor.gd.
"""
import sys
from math import atan2, cos, pi, sin, sqrt, tau
from pathlib import Path

import bpy  # noqa: F401  Has to come before mathutils outside Blender.
from mathutils import noise
from mathutils.bvhtree import BVHTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
from boundaries import flower, sprig  # noqa: E402
from cottage import Relief  # noqa: E402
from garden_kit import O, X, Y, Z, add, cross, mul, paint, sub, unit  # noqa: E402
from gathering import CLAY, CLAY_DARK, MOSS, WILLOW, WILLOW_DARK, grass, moss, pinecone, sawn, stone  # noqa: E402
from market import CREAM, DARK, HONEY, OAK  # noqa: E402
from sculpted import GOLDEN, mix, smooth  # noqa: E402
from structures import BRASS, ROPE, TEAL, collar, save  # noqa: E402
from wildlife import oval, plume  # noqa: E402

SAGE, GOLD, BRICK, LEAF = "7d9472", "e3aa4c", "b9503c", ("6f9345", "8fae50", "7da04a")
EARTH = "5d4538"
DOWN = mul(Z, -1)
WATER = "86b0b4"


# --- Shared parts --------------------------------------------------------------------------

def ball(m, at, radii, color, n=20):
    """0 is for berries, too small to need more sides."""
    oval(m, at, radii, color, n or 8)


def flat(m, height=0):
    """Work on a level surface, seen from above. Up on the plane is away from the viewer."""
    m.plane((0, height, 0), X, DOWN)


def side_on(m, x):
    """Work on an upright plane that faces +X. Across the plane is towards -Z."""
    m.plane((x, 0, 0), DOWN, Y)


def board(m, x, y, w, h, back, front, color, seed, grain="board", r=.03):
    first = len(m.points)
    m.block(x, y, w, h, back, front, color, r, closed=True)
    if grain:
        m.mark(grain, first, seed % 1)


def beam(m, a, b, width, depth, color, seed, grain="upright", face=Z):
    """A squared timber between two points, with worn edges."""
    along = unit(sub(b, a))
    across = unit(cross(along, face))
    out = cross(across, along)
    first = len(m.points)
    rings = []
    for t, k, shade in ((0, .84, .66), (.03, 1, .94), (.35, .985, 1), (.68, 1.01, .97), (.97, 1, 1.04), (1, .86, .9)):
        p = add(mul(a, 1-t), mul(b, t))
        ring = []
        for u, v in ((-1, -.7), (-.7, -1), (.7, -1), (1, -.7), (1, .7), (.7, 1), (-.7, 1), (-1, .7)):
            q = add(p, mul(across, u*width*.5*k), mul(out, v*depth*.5*k))
            ring.append(m.point(q, paint(color, shade*(1+.05*v))))
        rings.append(ring)
    for low, high in zip(rings, rings[1:]):
        m.strip(low, high)
    m.cap(rings[0][::-1])
    m.cap(rings[-1])
    if grain:
        m.mark(grain, first, seed % 1)


def hoop(m, path, color, n=7, ref=Y):
    """A rope or rod that closes on itself without a seam. Rows are (centre, radius, shade).
    "ref" is roughly the axis it goes around."""
    rings = []
    for i, (p, r, shade) in enumerate(path):
        along = unit(sub(path[(i+1) % len(path)][0], path[i-1][0]))
        side = unit(cross(along, ref))
        up = cross(side, along)
        rings.append([m.point(add(p, mul(up, r*cos(k*tau/n)), mul(side, r*sin(k*tau/n))), paint(color, shade)) for k in range(n)])
    for i in range(len(rings)):
        m.strip(rings[i-1], rings[i])


def weaver(m, points, r, color, phase=0, wave=.012, n=7, way=None, closed=False):
    """One willow rod that goes over and under the ribs. "way" is where over is at each point.

    A closed one goes all around, and needs an even number of points."""
    path = []
    count = len(points)
    for i, p in enumerate(points):
        over = way(p) if way else Y
        side = (-1)**(i+phase)
        path.append((add(p, mul(over, wave*side)), r, .99+.07*side))
        if i == count-1 and not closed:
            break
        # Between two ribs the rod passes the middle, on a curve through its neighbors.
        a, b, c = (points[i-1], points[(i+1) % count], points[(i+2) % count]) if closed else (points[max(i-1, 0)], points[i+1], points[min(i+2, count-1)])
        path.append((tuple((9*(u+v)-s-t)/16 for s, u, v, t in zip(a, p, b, c)), r, .96))
    if closed:
        hoop(m, path, color, n)
    else:
        m.sweep(path, color, n, Y if not way else X)


def patch(m, rings, color, shades, out):
    """A round patch from its middle outwards. "out" is roughly the way it faces."""
    rows = [[m.point(p, paint(color, shade)) for p in ring] for ring, shade in zip(rings, shades)]
    faces = []
    for low, high in zip(rows, rows[1:]):
        for i in range(len(low)):
            faces += [(low[i-1], low[i], high[i]), (high[i], high[i-1], low[i-1])]
    faces += [(rows[0][0], rows[0][i], rows[0][i-1]) for i in range(2, len(rows[0]))]
    q = rings[-1][0]
    is_out = sum(u*v for u, v in zip(cross(sub(rings[-2][0], rings[-2][-1]), sub(q, rings[-2][-1])), out)) > 0
    m.faces.extend(faces if is_out else [face[::-1] for face in faces])


def bloom(m, at, facing, r, color, sunflower=False):
    facing = unit(facing)
    across = unit(cross(Y, facing)) if abs(facing[1]) < .95 else X
    m.plane(at, across, cross(facing, across))
    flower(m, 0, 0, 0, r, color, sunflower)
    m.plane()


def marigold(m, at, facing, r, color):
    """A full, ruffled head: rings of petals that stand up more towards the middle."""
    facing = unit(facing)
    across = unit(cross(Y, facing)) if abs(facing[1]) < .95 else X
    up = cross(facing, across)
    for row, (count, out, rise, size) in enumerate(((8, 1, .12, .46), (6, .72, .38, .46), (4, .34, .6, .42))):
        for i in range(count):
            a = i*tau/count+row*.5
            way = add(mul(across, cos(a)), mul(up, sin(a)))
            tip = add(at, mul(way, r*out*(1+.06*sin(5*i+row))), mul(facing, r*rise))
            root = add(at, mul(way, r*out*.25), mul(facing, r*rise*.55))
            plume(m, root, tip, r*size, color[row % 2], normal=facing, thickness=.35, distant=True)


def pot(m, at, axis, r, height, color=CLAY, trim=None, earth=True):
    """A turned pot with a thick lip. "at" is the middle of its foot."""
    axis = unit(axis)
    ref = X if abs(axis[0]) < .8 else Y
    m.profile(at, [(0, r*.55, .6), (.012, r*.62, .85), (height*.3, r*.75, .95), (height*.72, r*.9, 1), (height*.75, r*1.02, .84),
                   (height*.79, r*1.08, 1.05), (height*.95, r*1.1, 1.1), (height, r*1.04, 1.14), (height*.985, r*.92, .86), (height*.8, r*.86, .5)],
              color, 26, axis=axis, ref=ref, caps=False)
    # Closed below, with a hole for the water.
    m.profile(at, [(.0005, r*.56, .7), (.003, r*.5, .7)], color, 26, axis=axis, ref=ref)
    m.profile(at, [(-.001, r*.13, .35), (.002, r*.13, .35)], EARTH, 12, axis=axis, ref=ref)
    m.profile(at, [(height*.8, r*.87, .8), (height*.84, r*.5, 1), (height*.85, r*.02, 1.05)] if earth else [(.02, r*.6, .5), (.022, r*.02, .5)],
              EARTH, 18, axis=axis, ref=ref)
    if trim:
        collar(m, add(at, mul(axis, height*.52)), r*.845, height*.06, trim, axis, 26)


# --- Seats ---------------------------------------------------------------------------------

def toadstool_seat():
    m = Relief()

    def foot(p, a, row, tint):
        k = 1+.05*sin(3*a+1)+.03*sin(5*a)
        return (p[0]*k, p[1], p[2]*k), mul(tint, 1+.05*sin(9*a+row))
    m.profile(O, [(-.03, .2, .62), (.03, .195, .85), (.1, .15, .96), (.2, .125, 1), (.3, .13, .92), (.37, .16, .74)], "ead9b4", 28, deform=foot)

    def wavy(p, a, row=0, tint=None):
        k = 1+.022*sin(3*a+.6)+.012*sin(7*a)
        return (p[0]*k, p[1], p[2]*k), tint

    def gills(p, a, row, tint):
        return wavy(p, a, row, mul(tint, 1+.11*sin(34*a)))
    under = [(.335, .13, .72), (.33, .2, .84), (.318, .28, .9), (.305, .34, .95), (.298, .368, .9)]
    m.profile(O, under, "e2cfa8", 68, deform=gills, caps=False)

    def skin(t):
        """Height and radius from the rim at 0 to the crown at 1, flattened where a gnome sits."""
        return .318+.202*sin(t*pi/2)**.86, .392*max(0, cos(t*pi/2))**.8
    dome = [(.298, .368, .72), (.303, .383, .84), (.318, .392, .94)]
    dome += [(*skin(i/28), .95+.13*sin(i/28*pi/2)) for i in range(1, 28)]+[(.5201, .003, 1.08)]
    m.profile(O, dome, "c24a38", 72, deform=wavy, caps=False)
    # Raised spots, each a patch of its own that follows the cap.
    spots = [(0, .0, .2)]+[(i*tau/6+.3, .6+.07*(-1)**i, .16+.03*sin(4*i)) for i in range(6)]+[(i*tau/9, 1.06+.03*sin(3*i), .1+.022*sin(5*i)) for i in range(9)]
    for k, (b, away, size) in enumerate(spots):
        rings = []
        for q in (.05, .4, .75, .93, 1.02):
            ring = []
            for i in range(24):
                c = i*tau/24
                reach = q*size*(1+.07*sin(2*c+k)+.04*sin(3*c+2*k))
                u, v = away*cos(b)+reach*cos(c), away*sin(b)+reach*sin(c)
                h, r = skin(1-min(sqrt(u*u+v*v)/1.27, .985))
                a = atan2(v, u)
                lift = .0075*(1-q**5)-.0012
                p = wavy((r*cos(a), h, -r*sin(a)), a)[0]
                ring.append(add(p, mul(unit((p[0], .28, p[2])), lift)))
            rings.append(ring)
        patch(m, rings, "f7ead0", (1.06, 1.05, 1.02, .97, .86), (cos(b)*away, .4, -sin(b)*away))
    # A soft skirt below the cap, and two small ones at its side.
    def frill(p, a, row, tint):
        k = 1+(.05*sin(9*a) if row in (1, 2, 3) else 0)
        return (p[0]*k, p[1]-(.006*sin(9*a+1) if row in (1, 2, 3) else 0), p[2]*k), tint
    m.profile(O, [(.292, .12, .9), (.268, .165, .96), (.246, .188, 1.08), (.24, .182, .8), (.262, .15, .7), (.27, .12, .6)], "f0e3c2", 54, deform=frill, caps=False)
    for x, z, h, r in ((.27, .17, .15, .08), (.33, .04, .1, .058)):
        m.sweep([((x*.96, -.02, z), r*.4, .75), ((x, h*.5, z), r*.27, .95), ((x, h*.85, z), r*.3, .9)], "ead9b4", 10, X)
        m.profile((x, h*.72, z), [(0, r*.4, .7), (.0, r*.97, .82), (.012, r, .95), (r*.45, r*.82, 1.02), (r*.72, r*.45, 1.08), (r*.8, r*.03, 1.12)],
                  "c96a44", 18)
    moss(m, (-.14, .02, .12), .14, 9, .05)
    grass(m, ((-.24, .08), (.18, .24), (.02, -.24)), .16)
    save(m, "toadstool_seat")


def willow_chair():
    m = Relief()

    def rim(a):
        """How high the side is, all around. 0 is the front, where the seat is open."""
        back = .5-.5*cos(a)
        return .42+.47*smooth(.16, .98, back)**1.25+.17*smooth(.1, .32, back)

    def around(a, y):
        flare = 1+.16*max(0, y-.4)
        return .375*sin(a)*flare, y, (.345*cos(a))*flare-.1*max(0, y-.42)

    def outward(p):
        return unit((p[0], .0001, p[2]))
    for sx in (-1, 1):
        for sz in (-1, 1):
            x, z = sx*.26, sz*.22
            first = len(m.points)
            m.profile((x, 0, z), [(-.03, .042, .6), (.02, .048, .9), (.13, .046, 1), (.2, .044, .9)], OAK, 10)
            m.mark("upright", first, .3+.2*sx*sz)
    # A drum below the seat.
    for row in range(9):
        y = .1+row*.037
        k = .93+.07*row/8
        weaver(m, [(p[0]*k, y, p[2]*k) for p in (around(i*tau/30, .2) for i in range(30))], .021,
               WILLOW_DARK if row in (0, 4) else (WILLOW if row % 2 else "c49c58"), row, .011, way=outward, closed=True)
    # The seat itself, woven round and round.
    m.profile(O, [(.385, .33, .5), (.39, .32, .5)], WILLOW_DARK, 24)
    for ring in range(8):
        k = 1-ring*.125
        weaver(m, [(p[0]*k, .412-.01*(1-k), p[2]*k) for p in (around(i*tau/24, .4) for i in range(24))], .026,
               ("c49c58", WILLOW)[ring % 2] if ring != 3 else WILLOW_DARK, ring, .007, closed=True)
    # The sides and back, row upon row, each as long as the rim allows.
    ribs = 26
    for i in range(1, ribs):
        a = i*tau/ribs
        top = rim(a)
        if top > .47:
            m.cord([around(a, .38), around(a, (.38+top)/2), around(a, top)], .011, WILLOW_DARK, 5, X)
    row = 0
    y = .435
    while y < 1.04:
        low = next(a for a in (i*.02 for i in range(158)) if rim(a) >= y)
        span = tau-2*low
        count = max(6, round(span*5))
        weaver(m, [around(low+span*i/count, y) for i in range(count+1)], .0205, WILLOW_DARK if row in (5, 11) else (WILLOW if row % 2 else "c49c58"),
               row, .01, way=outward)
        y += .037
        row += 1
    # A thick plait finishes the edge.
    for strand in range(2):
        m.sweep([(add(around(a, rim(a)+.013*cos(i*pi/2+strand*pi)), mul(outward(around(a, .5)), .013*sin(i*pi/2+strand*pi))), .023, .95+.1*(i % 2))
                 for i, a in ((i, .42+(tau-.84)*i/46) for i in range(47))], "c49c58" if strand else WILLOW, 6, Y, soften=True)
    for s in (-1, 1):
        for k in range(4):
            a = pi-s*(pi-.5-.05*k)
            collar(m, around(a, rim(a)), .037, .02, ROPE, unit(sub(around(a+.05, rim(a+.05)), around(a, rim(a)))), 9)
    save(m, "willow_chair")


def picnic_table():
    m = Relief()
    tones = (HONEY, "c98a50", "d9a062", "c58448")
    flat(m, .7)
    for i in range(4):
        z = (i-1.5)*.157
        board(m, .008*sin(i*3), -z, 1.62+.02*cos(i*2), .15, -.055, 0, tones[i], .13+.23*i)
    for s in (-1, 1):
        flat(m, .4)
        for i in range(2):
            board(m, .01*s, -s*(.576+.138*i), 1.6-.03*i, .13, -.052, 0, tones[(i*2+(s > 0)) % 4], .31+.17*i+.3*s)
    for sx in (-1, 1):
        x = .56*sx
        # Crossed legs, and the bearer that carries both benches.
        beam(m, (x-.03, -.08, .551), (x-.03, .645, -.2), .1, .06, OAK, 0, None, X)
        beam(m, (x+.03, -.08, -.551), (x+.03, .645, .2), .1, .06, "a5673f", 0, None, X)
        beam(m, (x+.085*sx, .31, -.75), (x+.085*sx, .31, .75), .1, .055, OAK, .4, None, X)
        beam(m, (x, .625, -.29), (x, .625, .29), .06, .1, DARK, .4, None, X)
        # Pegs hold the bearer to the legs.
        for z in (-.215, .215):
            for u in (-.016, .016):
                collar(m, (x+.116*sx, .31+u, z+u*(1 if z > 0 else -1)), .014, .016, HONEY, mul(X, sx), 9)
        for z in (-.62, .62):
            collar(m, (x+.118*sx, .31, z), .017, .014, BRASS, mul(X, sx), 8)
        m.plane((x+.12*sx, 0, 0), (0, 0, -sx), Y)
        flower(m, 0, .31, 0, .058, CREAM)
        flat(m, .7)
        for z in (-.235, -.08, .08, .235):
            collar(m, (x, .701, z), .012, .01, "764534", Y, 7)
    beam(m, (-.52, .31, 0), (.52, .31, 0), .08, .06, DARK, .6, "board")
    m.plane()
    grass(m, ((-.58, .47), (.57, -.48)), .13)
    save(m, "picnic_table")


# --- Stonework -----------------------------------------------------------------------------

def stone_lantern():
    m = Relief()
    stone(m, (0, .06, 0), (.33, .11, .32), 61, 320, moss=.35, square=.3, rough=.05)
    stone(m, (.01, .25, 0), (.165, .15, .16), 62, 260, moss=.1, square=.45, rough=.05)
    stone(m, (0, .43, 0), (.27, .065, .26), 63, 320, moss=.2, square=.55, rough=.05)
    for i in range(4):
        x, z = (-.15, .15)[i % 2], (-.15, .15)[i//2]
        stone(m, (x, .63, z), (.062, .165, .06), 70+i, 150, moss=0, square=.6, rough=.05)
    stone(m, (0, .85, 0), (.35, .085, .34), 64, 420, moss=.75, square=.35, rough=.05)
    stone(m, (.01, .945, 0), (.21, .08, .2), 65, 300, moss=.85, square=.2, rough=.05)
    # Four thin bars in front of the light.
    for i in range(4):
        a = i*pi/2
        m.cord([(.142*cos(a), .47, .142*sin(a)), (.142*cos(a), .79, .142*sin(a))], .012, "6b4a38", 8)
    pinecone(m, (.01, 1.085, 0), .115, .08, 1, 36, 1.25, True)
    moss(m, (-.12, .93, .13), .13, 14, .03)
    moss(m, (.22, .14, .2), .1, 12, .03)
    grass(m, ((-.3, .14), (.24, -.24), (.3, .12)), .16)
    save(m, "stone_lantern")
    # The light inside, in the glowing finish of the other lanterns.
    m = Relief()
    m.profile(O, [(.49, .105, .8), (.51, .12, .95), (.63, .128, 1.1), (.75, .12, .95), (.775, .1, .8)], "fff0cf", 24)
    save(m, "stone_lantern_pane")


def cone_edging():
    for part in range(2):
        m = Relief()
        # Trodden earth keeps the cones upright.
        # The ends match, so that any two pieces meet.
        def bank(i, j):
            x, v = -.2+.4*i/28, 2*j/20-1
            loose = sin(pi*i/28)**.6
            z = v*(.118+.012*loose*sin(9*x+(3 if v > 0 else 0)+part))
            clod = noise.noise((x*26+7*part, v*2.6, 3))+.5*noise.noise((x*60, v*6, part+5))
            y = -.05+.092*(1-abs(v)**2.6)**.7+.016*loose*clod
            return (x, y, z), .95+.3*clod*loose+.1*(1-v*v)-.12*abs(v)
        grid = [[m.point(p, paint("7a5840", s)) for p, s in (bank(i, j) for j in range(21))] for i in range(29)]
        for a, b in zip(grid, grid[1:]):
            for i in range(20):
                m.faces.extend([(a[i], a[i+1], b[i+1]), (b[i+1], b[i], a[i])])
        # Closed at both ends, for where the edging stops.
        for i, is_end in ((0, False), (28, True)):
            ring = [m.point(p, paint("7a5840", s*.85)) for p, s in (bank(i, j) for j in range(21))]
            m.cap(ring if is_end else ring[::-1])
        for i in range(2):
            k = part*2+i
            pinecone(m, (-.1+.2*i, .115+.008*sin(5*k), .012*(-1)**k), .118+.008*cos(3*k), .1+.05*sin(4*k), 1.3*k, 36, 1.4, True)
        for i in range(12):
            x = -.18+.033*i
            z = .085*(-1)**(i//3+part)
            plume(m, (x, 0, z*.8), (x+.035*sin(7*i+part), .05+.03*sin(3*i)**2, z*1.2), .013, LEAF[(i+part) % 3], distant=True)
        save(m, "cone_edging_%d" % part)


def stone_wall():
    courses = [
        [[(-.2, .1, .21, .105), (.205, .095, .2, .1)], [(-.29, .27, .12, .085), (-.01, .27, .165, .08), (.28, .275, .125, .085)],
         [(-.2, .42, .205, .065), (.2, .42, .2, .068)], [(-.265, .515, .14, .045), (.005, .518, .135, .042), (.27, .515, .135, .045)]],
        [[(-.265, .1, .14, .105), (.135, .1, .265, .1)], [(-.2, .27, .205, .082), (.11, .275, .11, .085), (.31, .27, .095, .08)],
         [(-.27, .42, .135, .066), (.02, .42, .16, .066), (.29, .42, .115, .066)], [(-.2, .516, .205, .044), (.205, .516, .2, .044)]],
    ]
    for part in range(2):
        m = Relief()
        # Rubble in the heart of the wall, dark behind the joints.
        m.block(.0, .24, .66, .44, -.06, .06, "8a827c", .02, closed=True)
        for i in range(7):
            x, y = -.36+.12*i, (.18, .35, .19, .34, .36, .185, .35)[i]
            stone(m, (x, y, 0), (.078, .06, .112), 200+part*10+i, 90, moss=0, square=.5, rough=.06)
        for i in range(6):
            # The gaps at the ends show when a wall stops there.
            stone(m, (.345*(-1)**i, (.18, .345, .47)[i//2], 0), (.05, .06, .125), 230+part*10+i, 90, moss=0, square=.5, rough=.06)
        for level, course in enumerate(courses[part]):
            for i, (x, y, w, h) in enumerate(course):
                seed = 80+part*20+level*4+i
                # Every other course sits a little to the side, so that no joint runs through.
                x += .07*(level % 2)
                stone(m, (x, y, .012*sin(seed*2.3)), (w*1.07, h*1.16, .165-.012*level+.008*sin(seed)), seed, 150, moss=.45 if level == 3 else .06, square=.78, rough=.06)
        grass(m, ((-.27+.1*part, .17), (.2, -.17), (.31-.3*part, .175)), .13)
        if part:
            # A stonecrop has settled in one of the joints.
            for i in range(9):
                a = i*GOLDEN
                plume(m, (.07, .345, .13), (.07+.055*cos(a), .345+.045*sin(a), .185+.008*sin(3*i)), .022, ("9fb377", "b7c48a")[i % 2], normal=Z, distant=True)
            bloom(m, (.05, .38, .185), Z, .024, "f2cf7a")
            bloom(m, (.1, .365, .185), Z, .02, "f2cf7a")
        save(m, "stone_wall_%d" % part)


def sun_way(hour):
    """Where the shadow falls at an hour, as in SkyRig.sun_direction and MovingDecor.shadow_angle."""
    a = (hour-5.5)/15*pi
    return unit((-cos(a), 0, -sin(a)*sin(.71)))


def sundial():
    m = Relief()
    stone(m, (0, .05, 0), (.34, .1, .33), 111, 320, moss=.4, square=.35, rough=.05)
    stone(m, (0, .24, 0), (.19, .15, .185), 112, 260, moss=.1, square=.4, rough=.05)
    stone(m, (.01, .47, 0), (.155, .16, .15), 113, 260, moss=0, square=.4, rough=.05)
    stone(m, (0, .672, 0), (.285, .07, .28), 114, 420, moss=0, square=.4, rough=.05)
    moss(m, (.18, .12, .18), .13, 14, .032)
    grass(m, ((-.3, .16), (.3, -.16), (-.05, -.33)), .19)
    for s, h, c in ((-1, .3, "d98d86"), (1, .24, CREAM)):
        x = -.24+.05*s
        m.cord([(x, -.02, .31), (x-.01, h*.6, .335), (x+.01, h, .345)], .008, LEAF[0], 5)
        for k in (-1, 1):
            plume(m, (x, .02, .31), (x+.07*k, h*.5, .34), .022, LEAF[1], distant=True)
        bloom(m, (x+.01, h, .35), (0, .8, .7), .05, c)
    save(m, "sundial")
    m = Relief()

    def lines(p, a, row, tint):
        return p, mul(tint, 1+.03*sin(5*a+row))
    m.profile(O, [(-.03, .22, .66), (-.012, .247, .92), (.0, .25, 1.05), (.008, .24, 1.1), (.006, .225, .86), (.006, .1, 1), (.006, .003, 1.02)],
              "d99a72", 44, deform=lines)
    for hour in range(7, 20):
        way = sun_way(hour)
        is_main = hour in (9, 12, 15, 18)
        start, end = (.168 if is_main else .188), .216
        side = cross(Y, way)
        w = .0075 if is_main else .0045
        ring = [m.point(add(mul(way, r), mul(side, w*s), (0, .0085, 0)), paint("6a4334")) for r, s in ((start, -1), (end, -1), (end, 1), (start, 1))]
        m.cap(ring)
    flat(m, .007)
    flower(m, 0, -.13, 0, .042, CREAM)
    # The pointer leans towards the north, as it should.
    side_on(m, 0)
    m.slab([(-.075, .004), (.012, .004), (.048, .19), (.032, .196)], -.007, .007, BRASS, .004, closed=True)
    m.plane()
    save(m, "sundial_plate")
    m = Relief()
    ring = [m.point(p, (1, 1, 1)) for p in ((0, 0, .009), (.25, 0, .005), (.262, 0, 0), (.25, 0, -.005), (0, 0, -.009))]
    m.cap(ring)
    save(m, "sundial_shadow")


def worn(p):
    """The top of the bubbling stone is a worn dish around the hole."""
    return p[0], min(p[1], .632+.05*smooth(.1, .2, sqrt(p[0]**2+p[2]**2))), p[2]


def bubble_stone():
    m = Relief()
    # A clay basin let into the ground, and pebbles all around it.
    m.profile(O, [(-.04, .46, .6), (.05, .485, .88), (.11, .49, 1), (.13, .478, 1.1), (.128, .45, .95), (.06, .42, .62), (.055, .2, .55)], CLAY, 40, caps=False)
    first = len(m.points)
    stone(m, (0, .33, 0), (.29, .335, .28), 121, 900, moss=.12, square=.3)
    for i in range(first, len(m.points)):
        x, y, z = m.points[i]
        m.points[i] = worn((x, y, z))
        wet = smooth(.35, .65, y)*(.5+.5*noise.noise((x*7, 3, z*7)))
        m.colors[i] = mix(m.colors[i], mul(m.colors[i], .72), wet)
    for i in range(17):
        a = i*tau/17
        s = .058+.024*sin(5*i)
        r = .525+.025*sin(7*i)
        stone(m, (r*cos(a+.05*sin(4*i)), .028, r*sin(a+.05*sin(4*i))), (s*1.15, s*.85, s), 130+i, 90, moss=.12)
    for i in range(3):
        a = i*2.1+.4
        s = .06+.01*i
        stone(m, (.35*cos(a), .1, .35*sin(a)), (s, s*.7, s), 150+i, 90, moss=0)
    # Ferns and forget-me-nots in the damp corner.
    for i in range(9):
        a = 2.2+(i-4)*.33
        root = (-.4, .05, .3)
        plume(m, root, (root[0]+.17*cos(a), .22+.06*sin(3*i), root[2]+.17*sin(a)), .03, LEAF[i % 3], distant=True)
    for i in range(5):
        a = i*GOLDEN
        bloom(m, (-.41+.09*cos(a), .24+.02*sin(3*i), .31+.09*sin(a)), (.3*cos(a), 1, .5), .034, "8fb0d8")
    save(m, "bubble_stone")

    m = Relief()
    # Water in the dish, over the edge and in the basin.
    m.profile(O, [(.625, .108, .9), (.65, .104, 1.02), (.664, .075, 1.1), (.682, .035, 1.22), (.686, .003, 1.26)], WATER, 26, caps=False)
    m.profile(O, [(.098, .455, .95), (.1, .3, 1.02), (.1, .1, 1)], WATER, 34, caps=False)
    source = Relief()
    stone(source, (0, .33, 0), (.29, .335, .28), 121, 900, moss=0, square=.3)
    skin = BVHTree.FromPolygons([worn(p) for p in source.points], source.faces)
    heart = (0, .42, 0)
    for i in range(6):
        # A thin film from the dish over the shoulder and down, a little outside of the stone.
        a = i*tau/6+.3+.3*sin(4*i)
        path = []
        last = 17
        for step in range(last+1):
            t = step/last
            rise = 1.12-2.02*t
            b = a+.12*sin(step*.45+2*i)
            # Wide enough at the top to run together.
            half = .085-.06*smooth(.02, .42, t)+(.024*smooth(.75, 1, t)+.008*smooth(.2, .5, t)*sin(3*i))
            row = []
            for k, lift, shade in ((-1, -.003, .86), (-.55, .004, .98), (0, .0075, 1.1), (.55, .004, .98), (1, -.003, .86)):
                turn = b+k*half/(.12+.16*smooth(1.1, .6, rise))
                way = (cos(rise)*cos(turn), sin(rise), cos(rise)*sin(turn))
                at, normal, _, _ = skin.ray_cast(heart, way)
                row.append((add(tuple(at), mul(way, lift+.002)), mix(paint("93b5b7", shade), paint("d4eaea"), smooth(.85, 1, t)*.7)))
            path.append(row)
        # Water rounds the corners of the stone.
        for _ in range(2):
            path = [path[0]]+[[(add(mul(p, .5), mul(add(a, b), .25)), tint) for (a, _), (p, tint), (b, _) in zip(*path[n-1:n+2])]
                              for n in range(1, last)]+[path[-1]]
        rows = [[m.point((p[0], max(p[1], .096), p[2]), tint) for p, tint in row] for row in path]
        for low, high in zip(rows, rows[1:]):
            for k in range(4):
                m.faces.extend([(low[k], low[k+1], high[k+1]), (high[k+1], high[k], low[k])])
    save(m, "bubble_water")
    m = Relief()
    m.profile(O, [(.0, .078, .98), (.007, .085, 1.14), (.008, .091, 1.2), (.0, .1, 1.02)], "c3e2e4", 28, caps=False)
    save(m, "bubble_ripple")


# --- Fences --------------------------------------------------------------------------------

def garden_gate():
    m = Relief()
    for s in (-1, 1):
        x = .71*s
        stone(m, (x, .05, 0), (.15, .11, .14), 160+s, 200, moss=.4, square=.3)
        first = len(m.points)
        m.block(x, .5, .15, 1.02, -.075, .075, OAK, closed=True)
        m.mark("upright", first, .45+.2*s)
        collar(m, (x, .93, 0), .112, .06, HONEY, n=12)
        m.profile((x, 0, 0), [(1.0, .1, .72), (1.02, .112, 1), (1.05, .1, 1.1), (1.075, .05, .84), (1.1, .062, .95), (1.14, .078, 1.05),
                              (1.18, .066, 1.1), (1.21, .035, 1.14), (1.222, .004, 1.16)], TEAL, 18)
        for y in (.2, .22, .24):
            collar(m, (x, y, 0), .11, .018, ROPE, n=12)
        bloom(m, (x, .62, .078), Z, .055, CREAM)
    for y in (.27, .57):
        m.cord([(-.625, y, 0), (-.6, y, 0)], .02, "6b6a6e", 8, Y)
    grass(m, ((-.78, .1), (.77, .12), (.62, -.1), (-.64, -.1)), .17)
    save(m, "garden_gate")

    # The leaf hangs from its left edge.
    m = Relief()
    wide = 1.23
    for y in (.27, .57):
        board(m, wide/2, y, wide-.04, .095, -.045, 0, OAK, .3+y)
    beam(m, (.09, .27, -.022), (1.13, .56, -.022), .08, .04, "9a5f3a", .4, "board")
    count = 7
    for i in range(count):
        x = .09+i*(wide-.18)/(count-1)
        u = 2*i/(count-1)-1
        h = .64+.2*u*u
        first = len(m.points)
        m.slab([(x-.066, .11), (x+.066, .11), (x+.067, h-.075), (x+.03, h-.012), (x, h), (x-.03, h-.012), (x-.067, h-.075)],
               0, .042, ("d39a62", "cf8e54", "dca468")[i % 3], .01, closed=True)
        m.mark("upright", first, (.17*i+.1) % 1)
        for y in (.27, .57):
            collar(m, (x, y, .044), .011, .01, "764534", Z, 7)
    # Long hinges, a willow handle and a wreath.
    for y in (.27, .57):
        m.slab([(-.01, y-.017), (.26, y-.01), (.3, y-.022), (.33, y), (.3, y+.022), (.26, y+.01), (-.01, y+.017)], .04, .053, "55555c", .004, closed=True)
        collar(m, (0, y, .03), .024, .07, "55555c", Y, 10)
    m.cord([(1.15, .44, .045), (1.15, .45, .085), (1.15, .52, .09), (1.15, .53, .045)], .017, WILLOW_DARK, 8, X, True)
    c = (wide/2, .43)
    for k in range(2):
        m.sweep([((c[0]+(.115+.008*cos(i*pi/2+k*pi))*cos(i*tau/24), c[1]+(.115+.008*cos(i*pi/2+k*pi))*sin(i*tau/24), .062+.008*sin(i*pi/2+k*pi)), .012, 1)
                 for i in range(25)], WILLOW if k else WILLOW_DARK, 6, Z, caps=False)
    for i in range(15):
        a = i*tau/15
        plume(m, (c[0]+.115*cos(a), c[1]+.115*sin(a), .07), (c[0]+(.115+.045*(-1)**i)*cos(a+.35), c[1]+(.115+.045*(-1)**i)*sin(a+.35), .083), .02,
              LEAF[i % 3], normal=Z, distant=True)
    for a, r, color in ((3.9, .05, CREAM), (4.6, .04, "e6a08c"), (5.2, .036, GOLD)):
        bloom(m, (c[0]+.115*cos(a), c[1]+.115*sin(a), .088), Z, r, color)
    save(m, "garden_gate_leaf")


# --- Pots ----------------------------------------------------------------------------------

def tumbled_pots():
    m = Relief()
    pots = [((-.24, .19, -.33), (-.3, -.12, 1), .185, .36, CLAY, "e9c48a"), ((.27, .15, -.2), (.42, -.1, 1), .145, .29, "b96f4e", None),
            ((.02, .1, .02), (-.05, -.09, 1), .098, .2, "cf8a62", CREAM)]
    colors = (("d98d86", "f0b9a4"), (GOLD, "f3d58c"), ("8f9fcf", "b7bfe2"))
    for k, (at, axis, r, height, color, trim) in enumerate(pots):
        pot(m, at, axis, r, height, color, trim)
        way = unit((axis[0], 0, axis[2]))
        side = (way[2], 0, -way[0])
        mouth = add(at, mul(unit(axis), height*.95))
        # A tongue of earth, then leaves and flowers that fan out from the mouth.
        reach = r*2.1
        rows = []
        for i in range(6):
            t = i/5
            p = add(mouth, mul(way, reach*t-r*.25))
            half = r*(.75+.55*t)*sqrt(max(.02, 1-t**4))
            high = (mouth[1]-r*.1)*(1-t)**1.5
            rows.append([m.point(add((p[0], 0, p[2]), mul(side, half*u), (0, max(-.02, high*(1-u*u)+.02*(1-abs(u))-.03*t), 0)), paint(EARTH, .8+.2*(1-u*u)))
                         for u in (1, .7, .3, -.3, -.7, -1)])
        for a, b in zip(rows, rows[1:]):
            for i in range(5):
                m.faces.extend([(a[i], a[i+1], b[i+1]), (b[i+1], b[i], a[i])])
        count = (24, 17, 12)[k]
        for i in range(count):
            t = (i*.7549) % 1
            u = ((i*.5698) % 1)*2-1
            p = add(mouth, mul(way, reach*(.02+.92*t)), mul(side, r*(.7+.6*t)*u))
            ground = max(0, (mouth[1]+r*.3)*(1-t)**1.6*(1-.6*u*u))
            root = (p[0], ground, p[2])
            fan = unit(add(mul(way, .5+t), mul(side, u*1.2)))
            plume(m, root, add(root, mul(fan, .1), (0, .055+.02*sin(3*i), 0)), .037, LEAF[i % 3], distant=True)
            if i % 2 == 0:
                head = add(root, mul(fan, .03), (0, .1+.035*sin(5*i), 0))
                m.cord([root, head], .007, LEAF[0], 5)
                bloom(m, head, add(Y, mul(fan, .75)), (.062, .053, .043)[k]*(1+.1*sin(7*i)), colors[k][(i//2) % 2])
    grass(m, ((-.5, -.1), (.42, -.36), (.06, -.4)), .15)
    m.plane()
    save(m, "tumbled_pots")


def barrow_planter():
    m = Relief()
    # Two long shafts: handles at the back, the wheel between them at the front.
    for s in (-1, 1):
        first = len(m.points)
        m.sweep([((s*.36, .44, -.77), .026, .8), ((s*.355, .435, -.74), .033, 1), ((s*.345, .4, -.58), .028, .98), ((s*.32, .325, -.3), .034, 1),
                 ((s*.24, .26, .2), .036, .96), ((s*.1, .2, .6), .034, .95), ((s*.09, .195, .66), .028, .8)], OAK, 10, X)
        m.mark("log_bark", first)
        for k in range(5):
            collar(m, (s*(.35-.002*k), .418-.011*k, -.68+.024*k), .036, .022, ROPE, unit((-.1*s, -.2, 1)), 10)
        beam(m, (s*.3, .33, -.3), (s*.33, -.03, -.36), .075, .06, OAK, 0, None)
    # The wheel is a slice of log with a stone hub.
    wheel = (0, .195, .58)

    def tread(p, a, row, tint):
        k = 1+.02*sin(5*a+1)
        return (p[0], wheel[1]+(p[1]-wheel[1])*k, wheel[2]+(p[2]-wheel[2])*k), mul(tint, 1+.07*sin(11*a))
    m.profile(wheel, [(-.062, .185, .7), (-.052, .2, .95), (0, .204, 1), (.052, .2, .95), (.062, .185, .75)], "85563a", 28, X, ref=Y, deform=tread)
    for s in (-1, 1):
        sawn(m, add(wheel, (s*.06, 0, 0)), .19, .8+s, mul(X, s), "d5a468")
        collar(m, add(wheel, (s*.075, 0, 0)), .04, .03, "9d97a0", mul(X, s), 14)
    # A planked tub that widens to the top.
    low, high = .3, .6

    def corner(sx, sz, t):
        return sx*(.24+.1*t), low+(high-low)*t, (.4+.08*t if sz > 0 else -.36-.05*t)
    for row in range(3):
        a, b = row/3+.012, (row+1)/3-.012
        for wall, (p, q) in enumerate((((-1, 1), (1, 1)), ((1, 1), (1, -1)), ((1, -1), (-1, -1)), ((-1, -1), (-1, 1)))):
            quad = [corner(*p, a), corner(*q, a), corner(*q, b), corner(*p, b)]
            u = unit(sub(quad[1], quad[0]))
            n = unit(cross(u, sub(quad[3], quad[0])))
            v = cross(n, u)
            m.plane(quad[0], u, v)
            wide = sqrt(sum(c*c for c in sub(quad[1], quad[0])))
            tall = sqrt(sum(c*c for c in sub(quad[3], quad[0])))
            first = len(m.points)
            # Enough sections for the shade at the posts to stay there.
            rows = []
            for share in (0, .1, .22, .5, .78, .9, 1):
                rows.append([m.point(m.pos(wide*share, v, w), paint((SAGE, "8aa07c", "758b6a")[(row+wall) % 3], s))
                             for v, w, s in ((0, -.035, .7), (0, .001, .78), (.009, .008, .96), (tall-.009, .008, 1.05), (tall, .001, 1), (tall, -.035, .8))])
            for p, q in zip(rows, rows[1:]):
                m.strip(p[::-1], q[::-1])
            # The grain only runs straight on boards that lie across.
            if wall % 2 == 0:
                m.mark("board", first, (.2+.3*row+.1*wall) % 1)
    m.plane()
    for sx in (-1, 1):
        for sz in (-1, 1):
            a, b = corner(sx, sz, -.05), corner(sx, sz, 1.03)
            beam(m, add(a, (sx*.02, 0, sz*.02)), add(b, (sx*.02, 0, sz*.02)), .07, .07, "c08a55", 0, None)
    for z in (.426, -.381):
        s = 1 if z > 0 else -1
        for x in (-.14, 0, .14):
            bloom(m, (x, .44, z+.022*s), (0, 0, s), .05 if x else .066, CREAM if x else GOLD)
    # Earth, then a crowd of marigolds.
    rows = []
    for i in range(7):
        z = -.4+.86*i/6
        rows.append([m.point((x, .555+.055*(1-(x/.33)**2)*(1-((z-.03)/.45)**2)+.008*sin(20*x+9*z), z), paint(EARTH, .85+.12*sin(13*x+8*z)))
                     for x in (-.32, -.2, -.07, .07, .2, .32)])
    for a, b in zip(rows, rows[1:]):
        for i in range(5):
            m.faces.extend([(a[i], b[i], b[i+1]), (b[i+1], a[i+1], a[i])])
    spots = []
    for i in range(16):
        t = ((i+.5)/16)**.55
        a = i*GOLDEN
        spots.append((.31*t*cos(a), .03+.41*t*sin(a), t))
    for i, (x, z, t) in enumerate(spots):
        h = .79-.1*t*t+.028*sin(5*i)
        out = (x*1.1, .75, (z-.03)*.9)
        head = (x*1.08, h, z*1.05)
        m.cord([(x*.8, .58, z*.85), (x, (h+.58)/2, z), head], .009, "6b8a3e", 5)
        for k in range(5):
            b = i*1.3+k*tau/5
            root = (x*.92, .6+.025*k, z*.95)
            plume(m, root, add(root, (.105*cos(b), .035+.03*(k % 2), .105*sin(b))), .033, LEAF[(i+k) % 3], distant=True)
        marigold(m, head, out, .074+.008*sin(3*i), (("e58a2c", "f0a53c"), ("eeb040", "f5c65c"), ("cf6a2c", "e58a3a"))[i % 3])
    grass(m, ((-.13, .52), (.15, .66), (.34, -.38), (-.36, -.34)), .15)
    save(m, "barrow_planter")


# --- Yard art ------------------------------------------------------------------------------

def cone_hedgehog():
    m = Relief()
    skin = "cfa077"
    # One clay body from nose to rump.
    rows = [(-.215, .02, .8), (-.2, .07, .85), (-.15, .115, .9), (-.06, .14, .95), (.04, .135, 1), (.11, .108, 1.03), (.16, .078, 1.05),
            (.2, .055, 1.06), (.235, .037, 1.05), (.258, .022, 1), (.264, .004, .95)]

    def low(p, a, row, tint):
        x, y, z = p
        drop = .135+.012*sin(3*z)-.09*smooth(.08, .26, z)
        return (x*1.05, max(.012, drop+y*.98), z), tint
    m.profile(O, rows, skin, 26, Z, deform=low, soften=True)
    def skin_at(z, a, lift=0):
        """A place on the body, a being the angle above its side."""
        r = next(q[1]+(p[1]-q[1])*(q[0]-z)/(q[0]-p[0]) for p, q in zip(rows, rows[1:]) if q[0] >= z)
        return (r+lift)*cos(a)*1.05, .135+.012*sin(3*z)-.09*smooth(.08, .26, z)+(r+lift)*sin(a), z
    ball(m, (0, .05, .264), (.022, .02, .02), "4a332c", 16)
    for s in (-1, 1):
        x, y, z = skin_at(.185, .62)
        ball(m, (x*s, y, z), (.014, .016, .014), "33262b", 14)
        ball(m, (x*s*1.12, y+.008, z+.01), (.004, .004, .004), CREAM, 14)
        x, y, z = skin_at(.115, .85, .01)
        # Cupped ears that grow out of the brow.
        ear = Relief()
        ear.profile(O, [(-.03, .016, .82), (-.012, .027, .95), (.006, .034, 1.04), (.011, .031, 1.08), (.006, .026, .95), (-.006, .012, .78), (-.008, .001, .74)],
                    "c9976f", 18, axis=unit((.55*s, .35, .8)), ref=Y)
        ear.points = [add((x*s*.96, y+.004, z+.008), p) for p in ear.points]
        shift = len(m.points)
        for p, tint in zip(ear.points, ear.colors):
            m.point(p, tint)
        m.faces.extend(tuple(shift+k for k in face) for face in ear.faces)
        for z in (.09, -.1):
            m.sweep([((.062*s, .085, z), .03, .85), ((.063*s, .045, z), .026, .9), ((.063*s, .02, z+.004), .024, .95)], "b98a62", 12, X)
            ball(m, (.063*s, .018, z+.018), (.027, .021, .038), "b98a62", 14)
        m.cord([(.012*s, .045, .252), (.028*s, .043, .235)], .003, "7a5240", 5)
    # Scales of a pinecone, laid like spines from the brow to the tail.
    for ring in range(12):
        z = .095-.032*ring if ring < 7 else -.097-.021*(ring-6)
        r = skin_at(z, 0)[0]/1.05
        count = max(7, round(17*r/.14))
        wrap = .28+.09*max(0, min(ring, 9)-4)
        long = .055+.004*max(0, ring-6)
        for i in range(count):
            a = -wrap+(pi+2*wrap)*(i+.5*(ring % 2))/(count-.5)
            out = unit((cos(a)*1.05, sin(a), -.25-.12*ring))
            tip = add(skin_at(z, a), mul(out, long), (0, 0, -.045))
            plume(m, skin_at(z, a, -.03 if ring < 9 else -.015), tip, .028, ("9b6238", "b5774a", "86522f")[(i+ring) % 3], normal=unit((cos(a), sin(a), .5)), thickness=.4, distant=True)
    # The last ones close over the rump.
    for i in range(13):
        a = i*GOLDEN
        r = .012+.004*i
        root = (r*cos(a), .137+r*sin(a), -.19)
        out = (cos(a), sin(a), 0)
        plume(m, root, add(root, mul(out, .012+.003*i), (0, .004, -.078+.0018*i)), .027, ("9b6238", "b5774a", "86522f")[i % 3], normal=out, thickness=.4, distant=True)
    # A leaf and a daisy caught in its spines.
    plume(m, (.03, .29, -.02), (.1, .315, -.07), .034, LEAF[1], distant=True)
    bloom(m, (.035, .305, .0), (.2, 1, .4), .034, CREAM)
    save(m, "cone_hedgehog")


def whirligig():
    m = Relief()
    m.profile(O, [(-.03, .17, .6), (.02, .185, .88), (.06, .18, 1), (.12, .13, 1.04), (.15, .1, 1.1), (.155, .07, .7)], CLAY, 28)
    collar(m, (0, .075, 0), .182, .02, "e9c48a", n=28)
    first = len(m.points)
    m.profile(O, [(.1, .045, .7), (.3, .042, .95), (.8, .036, 1), (1.17, .033, 1)], OAK, 12)
    m.mark("upright", first, .4)
    for y in (.5, .53, .56):
        collar(m, (0, y, 0), .049, .026, ROPE, n=12)
    for s in (-1, 1):
        plume(m, (0, .56, .03), (.13*s, .64, .06), .038, LEAF[1], normal=(0, .5, .8))
    bloom(m, (0, .57, .05), (0, .2, 1), .06, CREAM)
    # A bird rides on top, its tail in the wind and the blades at its breast.
    body = "5f8f92"
    y = 1.25
    m.sweep([((0, y+.03, -.17), .02, .85), ((0, y+.02, -.13), .046, .9), ((0, y, -.06), .072, .95), ((0, y-.005, .01), .078, 1), ((0, y+.01, .055), .06, 1.04),
             ((0, y, .085), .03, .95), ((0, y, .11), .018, .8)], body, 20, X, soften=True)
    m.sweep([((0, y+.01, -.02), .06, .98), ((0, y+.05, .005), .054, 1), ((0, y+.09, .018), .052, 1.02)], body, 20, X, soften=True)
    ball(m, (0, y+.1, .022), (.055, .053, .058), body, 20)
    m.sweep([((0, y+.09, .066), .017, .95), ((0, y+.084, .105), .003, 1.05)], GOLD, 8, X)
    for s in (-1, 1):
        ball(m, (.034*s, y+.108, .057), (.009, .01, .009), "33262b", 14)
        for k in range(4):
            plume(m, (.066*s, y+.025-.012*k, .015), (.08*s, y+.02-.024*k, -.13+.02*k), .032, ("4f7c80", "77a5a5", "d9c79c", "4f7c80")[k], normal=(s, .25, 0))
    for k in range(3):
        plume(m, (0, y+.03, -.14), (.045*(k-1), y+.075-.01*abs(k-1), -.3), .032, ("4f7c80", "77a5a5", "4f7c80")[k])
    save(m, "whirligig")

    m = Relief()
    for i in range(6):
        a = i*tau/6
        way, side = (cos(a), sin(a), 0), (-sin(a), cos(a), 0)
        # Turned out of the plane, so the wind has something to push.
        tilt = add(mul(side, cos(.5)), mul(Z, sin(.5)))
        m.plane(O, way, tilt)
        m.slab([(.016, -.011), (.08, -.026), (.145, -.042), (.18, -.041), (.203, -.027), (.212, -.004), (.204, .019), (.182, .033), (.145, .036), (.08, .022), (.016, .011)],
               -.007, .007, (BRICK, "f0dfb6", GOLD)[i % 3], .006, closed=True)
    m.plane()
    m.profile(O, [(-.02, .03, .7), (.0, .034, .95), (.02, .03, 1.05), (.034, .014, 1.12), (.036, .002, 1.14)], BRASS, 18, Z)
    save(m, "whirligig_blades")


def little_human():
    m = Relief()
    # A mown lawn on a slab of stone.
    stone(m, (0, .012, 0), (.215, .05, .345), 171, 320, moss=0, square=.6, rough=.04)
    def lawn(a, k):
        """Rounded corners, inside the edge of the stone."""
        c, s = cos(a), sin(a)
        r = k*(abs(c/.185)**3.2+abs(s/.31)**3.2)**(-1/3.2)
        return r*c, .072-.035*k**7, r*s
    # Mown stripes, each of its own rows of points so that the edge between them stays sharp.
    columns = []
    for stripe in range(5):
        for edge in (-1, 0, 1):
            u = -1+(stripe+.5+edge*.499)*.4
            half = .31*(1-min(.999, abs(u))**3.2)**(1/3.2)
            tint = ("8fae50", "7c9d47")[stripe % 2]
            columns.append([m.point((.185*u, .072-.035*max(abs(u), abs(j/7-1))**7, half*(j/7-1)), paint(tint, .97+.04*sin(5*j+stripe))) for j in range(15)])
    for a, b in zip(columns, columns[1:]):
        for j in range(14):
            m.faces.extend([(a[j], a[j+1], b[j+1]), (b[j+1], b[j], a[j])])
    for i in range(16):
        a = i*tau/16
        x, _, z = lawn(a, .97)
        if z < .22:
            plume(m, (x, .035, z), (x*1.1, .085+.012*sin(5*i), z*1.05), .012, LEAF[i % 3], normal=(cos(a), .2, sin(a)), distant=True)
    skin, shirt, shorts = "e2a988", "6f94a8", "c9ad7c"
    z0 = -.14
    for s in (-1, 1):
        # Sandals, socks and knees, one foot ahead of the other.
        step = .05*s
        x = .045*s
        ball(m, (x*1.1, .08, z0+step+.025), (.03, .017, .055), "7a4d33", 16)
        ball(m, (x*1.1, .092, z0+step+.022), (.025, .017, .045), CREAM, 16)
        m.cord([(x*1.1-.026, .087, z0+step+.045), (x*1.1, .111, z0+step+.045), (x*1.1+.026, .087, z0+step+.045)], .007, "7a4d33", 6, Z)
        m.sweep([((x*1.1, .09, z0+step), .021, .9), ((x*1.1, .15, z0+step*.9), .024, 1), ((x*1.1, .158, z0+step*.9), .025, 1.05)], CREAM, 14, X)
        m.sweep([((x*1.1, .15, z0+step*.9), .021, .9), ((x*1.08, .195, z0+step*.7), .024, 1), ((x, .24, z0+step*.4), .027, 1)], skin, 14, X)
        m.sweep([((x*1.05, .205, z0+step*.6), .039, .8), ((x*1.02, .215, z0+step*.55), .043, .95), ((x*.95, .25, z0+step*.3), .044, 1), ((x*.85, .27, z0+step*.1), .036, 1)], shorts, 16, X)

    def belly(p, a, row, tint):
        x, y, z = p
        front = max(0, sin(a))
        return (x, y, z0+(z-z0)*.82+.026*front*smooth(.28, .34, y)*smooth(.45, .37, y)), tint
    m.profile((0, 0, z0), [(.275, .07, .8), (.285, .079, .95), (.33, .087, 1), (.38, .083, 1.02), (.42, .073, 1.02), (.45, .055, 1), (.465, .032, .95)],
              shirt, 26, deform=belly, soften=True)
    m.profile((0, 0, z0), [(.222, .03, .75), (.23, .062, .85), (.25, .078, .97), (.282, .081, 1)], shorts, 26, deform=belly, caps=False)
    m.profile((0, 0, z0), [(.279, .079, .7), (.287, .083, 1), (.297, .083, .9)], "6b4630", 24, deform=belly, caps=False)
    collar(m, (0, .467, z0), .04, .018, CREAM, n=16)
    for k in range(3):
        ball(m, (0, .435-.028*k, z0+.064+.012*k), (.005, .005, .004), CREAM, 14)
    # Head, a big moustache and a sun hat of the wrong shape.
    head = (0, .535, z0+.012)
    ball(m, head, (.062, .068, .062), skin, 24)
    ball(m, add(head, (0, -.008, .064)), (.016, .015, .017), "dc9478", 16)
    for s in (-1, 1):
        ball(m, add(head, (.062*s, -.004, 0)), (.012, .017, .012), "d99c7c", 14)
        ball(m, add(head, (.023*s, .004, .058)), (.0065, .008, .006), "33262b", 14)
        plume(m, add(head, (.002*s, -.022, .066)), add(head, (.043*s, -.036, .05)), .014, "8a5a38", normal=(0, .3, 1), thickness=.6)
        m.sweep([(add(head, (.013*s, .021, .0585)), .003, .95), (add(head, (.024*s, .025, .056)), .005, 1), (add(head, (.036*s, .02, .05)), .003, .95)], "8a5a38", 7, Y)
        for k in range(4):
            plume(m, add(head, (.055*s, .02, -.012*k)), add(head, (.06*s, -.03, -.008-.014*k)), .014, "8a5a38", normal=(s, 0, -.3), distant=True)
    # Hair around the back, down to the nape.
    ball(m, add(head, (0, .002, -.012)), (.0645, .062, .0585), "8a5a38", 22)
    m.profile((0, head[1]+.012, head[2]-.004), [(.018, .06, .7), (.022, .066, .78), (.03, .07, .95), (.055, .067, 1), (.078, .05, 1.06), (.09, .025, 1.1), (.093, .002, 1.12)], BRICK, 24)
    brim = []
    for i in range(9):
        a = pi*(.14+.72*i/8)
        brim.append((.069*cos(a), head[1]+.041, head[2]+.056*sin(a)))
    outer = [(p[0]*1.02, p[1]-.007-.004*sin(pi*i/8), p[2]+.05*sin(pi*i/8)) for i, p in enumerate(brim)]
    rows = []
    for near, far in zip(brim, outer):
        rows.append([m.point(add(p, (0, lift, 0)), paint(BRICK, shade)) for p, lift, shade in
                     ((near, .004, .95), (add(mul(near, .2), mul(far, .8)), .0045, 1.03), (far, .001, 1.08), (far, -.003, .85), (add(mul(near, .2), mul(far, .8)), -.004, .72), (near, -.004, .66))])
    for a, b in zip(rows, rows[1:]):
        m.strip(a, b)
    # The mower, and both hands on its bar.
    grip_y, grip_z = .33, z0+.15
    for s in (-1, 1):
        m.sweep([((.043*s, .438, z0), .03, .95), ((.066*s, .43, z0+.006), .033, .98), ((.082*s, .4, z0+.03), .034, 1), ((.085*s, .375, z0+.055), .034, .9)], shirt, 14, X)
        m.sweep([((.085*s, .385, z0+.045), .021, .85), ((.08*s, .345, z0+.09), .02, 1), ((.062*s, grip_y+.004, grip_z-.012), .018, 1)], skin, 12, X)
        ball(m, (.058*s, grip_y, grip_z), (.022, .021, .023), skin, 16)
        m.cord([(.04*s, .12, .13), (.058*s, .22, .06), (.06*s, grip_y, grip_z)], .0065, "6b6a6e", 7, X)
    m.cord([(-.085, grip_y, grip_z), (.085, grip_y, grip_z)], .01, "4c4a50", 9, Y)
    m.plane((0, 0, .165), X, DOWN)
    m.block(0, 0, .15, .17, .085, .135, BRICK, .05, closed=True)
    m.plane()
    m.profile((0, .13, .165), [(0, .048, .75), (.02, .046, 1), (.034, .037, 1.08), (.038, .02, 1.12)], "4c4a50", 18)
    collar(m, (0, .174, .165), .018, .014, BRASS, n=12)
    for sx in (-1, 1):
        for z in (.1, .235):
            collar(m, (.083*sx, .09, z), .031, .022, "4c4a50", mul(X, sx), 16)
            collar(m, (.094*sx, .09, z), .015, .012, CREAM, mul(X, sx), 12)
    save(m, "little_human")


# --- Comforts ------------------------------------------------------------------------------

def flat_coil(m, r, y, color, phase, width=.03, count=None):
    """One round of a flat weave, that dips under every other spoke."""
    spokes = count or max(6, 2*round(r*30))
    count = max(28, spokes*4)
    rings = []
    for i in range(count):
        a = i*tau/count
        over = cos(pi*i*spokes/count+pi*phase)
        rings.append([m.point(((r+width*u)*cos(a), max(.001, y+.006*over+v), (r+width*u)*sin(a)), paint(color, (.72 if v < .001 else 1.02)+.09*over))
                      for u, v in ((-1, 0), (-.55, .013), (.1, .017), (.65, .012), (1, 0))])
    for i in range(count):
        a, b = rings[i-1], rings[i]
        for k in range(4):
            m.faces.extend([(a[k], b[k+1], a[k+1]), (b[k+1], a[k], b[k])])


def willow_mat():
    m = Relief()
    m.profile(O, [(-.01, .77, .5), (.004, .765, .55), (.0045, .02, .55)], WILLOW_DARK, 48)
    count = 15
    for i in range(count):
        r = .028+i*.0505
        color = WILLOW_DARK if i in (4, 11) else (SAGE if i in (12, 5) else (WILLOW, "c49c58", "cda766")[i % 3])
        flat_coil(m, r, .009, color, i)
    for strand in range(2):
        hoop(m, [(((.772+.012*cos(i*pi/2+strand*pi))*cos(i*tau/96), .016+.008*sin(i*pi/2+strand*pi), (.772+.012*cos(i*pi/2+strand*pi))*sin(i*tau/96)), .016, .95+.1*(i % 2))
                 for i in range(96)], "c49c58" if strand else WILLOW)
    save(m, "willow_mat")


def bookcase():
    m = Relief()
    wide, deep = 1.1, .4
    for s in (-1, 1):
        side_on(m, s*(wide/2-.03))
        first = len(m.points)
        m.slab([(-deep/2, .0), (-deep/2+.07, .0), (-deep/2+.1, .05), (deep/2-.1, .05), (deep/2-.07, 0), (deep/2, 0), (deep/2, 1.37), (-deep/2, 1.37)],
               -.028, .028, OAK, .008, closed=True)
        m.mark("upright", first, .4+.2*s)
    m.plane()
    for i in range(6):
        board(m, -.42+.168*i, .71, .172, 1.28, -.2, -.175, ("b5764a", "a96d44")[i % 2], .15*i+.05, "upright", .01)
    levels = (.1, .5, .91)
    for y in levels:
        board(m, 0, y, wide-.09, .045, -.175, .185, HONEY, .3+y)
    board(m, 0, 1.385, wide+.06, .06, -.215, .22, HONEY, .6)
    board(m, 0, 1.33, wide-.09, .05, .15, .178, DARK, .2)
    # A row of leaves and daisies carved under the top.
    m.plane()
    for i in range(-5, 6):
        if i % 5:
            sprig(m, i*.09, 1.33, .178, .5*(-1)**i, .035, .014, "8aa07c", .01)
        else:
            flower(m, i*.09, 1.33, .178, .034, CREAM)
    covers = ("a4533f", "5c7f7c", "c99a4a", "7a6488", "7d9472", "b97a58", "4f6a86", "d6c08c", "8c4a4a")

    def book(x, y, w, h, d, color, k, lean=0):
        front = .12+.012*sin(5*k)
        m.plane((x, y, 0), (cos(lean), sin(lean), 0), (-sin(lean), cos(lean), 0))
        first = len(m.points)
        # A rounded spine, with bands and a title on it.
        rows = []
        for u, z in ((0, front-d), (0, front-.012), (w*.2, front), (w*.5, front+.005), (w*.8, front), (w, front-.012), (w, front-d)):
            rows.append([m.point(m.pos(u, v, z), paint(color, s)) for v, s in ((0, .72), (.01, .96), (h*.5, 1), (h-.01, 1.05), (h, .92))])
        for a, b in zip(rows, rows[1:]):
            for i in range(4):
                m.faces.extend([(a[i], b[i], b[i+1]), (b[i+1], a[i+1], a[i])])
        page = [m.point(m.pos(u, h-.004, z), paint("f1e3c4", .97)) for u, z in ((.004, front-.008), (w-.004, front-.008), (w-.004, front-d), (.004, front-d))]
        m.cap(page)
        for v in (.16, .84):
            band = [[m.point(m.pos(u, h*v+edge, z+.003), paint(GOLD, shade)) for edge, shade in ((-.007, .85), (.007, 1.05))]
                    for u, z in ((-.001, front-.02), (-.001, front-.012), (w*.2, front), (w*.5, front+.005), (w*.8, front), (w+.001, front-.012), (w+.001, front-.02))]
            for a, b in zip(band, band[1:]):
                m.faces.extend([(a[0], b[0], b[1]), (b[1], a[1], a[0])])
        if k % 3 == 0:
            flower(m, w*.5, h*.6, front+.005, min(.02, w*.42), CREAM)
        m.plane()
        return first
    k = 0
    for shelf, (y, start, end) in enumerate(((.122, -.475, .15), (.522, -.475, .475), (.932, -.2, .475))):
        x = start
        while x < end:
            w = .05+.018*sin(3.7*k+shelf)
            h = .25+.045*sin(2.3*k+1)
            # The gap for one more.
            if shelf == 1 and .02 < x < .12:
                x = .19
                book(x-.075, y+.004, .052, .25, .22, covers[k % 9], k, .24)
                k += 1
                continue
            if x+w > end+.01:
                break
            book(x, y, w, h, .23, covers[(k*4) % 9], k)
            x += w+.004
            k += 1
    # Three lying flat, with a sleeping snail shell, and a jar of seeds.
    for i in range(3):
        flat(m, .122+.05*i)
        turn = .1*(-1)**i
        w, d = .125-.008*i, .095-.004*i
        shape = [(.32+x*cos(turn)-z*sin(turn), -.02+x*sin(turn)+z*cos(turn)) for x, z in ((-w, -d), (w, -d), (w, d), (-w, d))]
        m.slab(shape, 0, .009, covers[i*2+1], .003, closed=True)
        m.slab([(.32+(x-.32)*.96, -.02+(z+.02)*.95) for x, z in shape], .009, .038, "f1e3c4", .002, closed=True)
        m.slab(shape, .038, .047, covers[i*2+1], .003, closed=True)
    m.plane()
    for i in range(3):
        m.profile((.32, .27+.028*i, .03), [(0, .052-.014*i, .75), (.014, .056-.015*i, 1), (.03, .044-.013*i, 1.08), (.034, .01, 1)], "c99a6a" if i % 2 else "b98456", 18)
    jar = (-.35, .932, .03)
    m.profile(jar, [(0, .07, .75), (.012, .08, .95), (.09, .084, 1), (.13, .076, 1.02), (.15, .056, .95), (.17, .056, 1.05), (.175, .05, 1)], "9fbfb2", 24)
    m.profile(jar, [(.165, .062, .75), (.172, .066, 1), (.2, .064, 1.05), (.206, .05, 1.1), (.207, .003, 1.1)], "b98456", 20)
    m.plane(add(jar, (0, .075, .083)), X, Y)
    m.slab([(-.04, -.028), (.04, -.028), (.04, .028), (-.04, .028)], -.02, .004, CREAM, .002, closed=True)
    sprig(m, 0, 0, .004, .6, .022, .009, "7d9472", .006)
    m.plane()
    save(m, "bookcase")


def rocking_chair():
    m = Relief()

    def rocker(z):
        return 1.1-sqrt(1.21-z*z)
    for s in (-1, 1):
        x = .27*s
        # Each rocker is part of one circle, see MovingDecor.ROCKER.
        rows = []
        for i in range(17):
            z = -.52+1.02*i/16
            h = .058*(1-.4*abs(z/.52)**4)
            y = rocker(z)
            rows.append([m.point((x+u*.027, y+v*h, z), paint(OAK, shade*(.93+.05*sin(9*z)))) for u, v, shade in
                         ((-1, .1, .8), (-.7, 0, .7), (.7, 0, .7), (1, .1, .8), (1, .85, 1), (.7, 1, 1.1), (-.7, 1, 1.1), (-1, .85, 1))])
        for a, b in zip(rows, rows[1:]):
            m.strip(a[::-1], b[::-1])
        m.cap(rows[0])
        m.cap(rows[-1][::-1])
        # Turned legs, the back ones going on up into the back.
        first = len(m.points)
        m.sweep([((x, .05, .25), .025, .8), ((x, .12, .247), .032, 1), ((x, .2, .245), .024, .95), ((x, .3, .24), .034, 1), ((x, .41, .235), .028, 1),
                 ((x, .5, .235), .032, 1.02), ((x, .62, .235), .025, 1.04)], OAK, 12, X, soften=True)
        m.mark("upright", first, .35+.2*s)
        first = len(m.points)
        m.sweep([((x, .05, -.23), .026, .8), ((x, .2, -.225), .032, 1), ((x, .41, -.235), .031, 1), ((x*1.0, .7, -.29), .027, 1), ((x*.98, .98, -.365), .026, 1.02),
                 ((x*.98, 1.04, -.38), .02, 1.05)], OAK, 12, X, soften=True)
        m.mark("upright", first, .6+.2*s)
        ball(m, (x*.98, 1.065, -.386), (.035, .035, .035), HONEY, 16)
        for y in (.17, .27):
            m.cord([(x, y, -.225), (x, y, .245)], .015, DARK, 8, X)
        # A broad arm with a rolled end.
        m.sweep([((x*1.02, .63, -.27), .03, .85), ((x*1.05, .637, -.1), .035, 1), ((x*1.08, .64, .14), .042, 1.04), ((x*1.08, .635, .27), .045, 1.05), ((x*1.08, .622, .312), .038, 1), ((x*1.08, .614, .332), .022, .95), ((x*1.08, .61, .338), .006, .9)],
                HONEY, 14, X, deform=lambda p, a, i, tint: ((p[0], .635+(p[1]-.635)*.75, p[2]), tint), soften=True)
    for z, y in ((.245, .17), (-.225, .17), (.24, .27)):
        m.cord([(-.27, y, z), (.27, y, z)], .016, DARK, 8, Y)
    # A seat of woven willow on a frame.
    for z in (.245, -.235):
        first = len(m.points)
        m.profile((0, .4, z), [(-.29, .026, .8), (-.27, .031, 1), (.27, .031, 1), (.29, .026, .8)], OAK, 10, X, ref=Y)
        m.mark("board", first, .5)
    for s in (-1, 1):
        m.cord([(.27*s, .4, -.24), (.27*s, .4, .25)], .027, OAK, 10, X)
    for i in range(13):
        z = -.215+.0365*i
        points = [(-.27+.045*j, .436-.018*sin(pi*j/12)**.6, z) for j in range(13)]
        # Around the rails at both ends.
        points = [(-.292, .39, z), (-.298, .417, z)]+points+[(.298, .417, z), (.292, .39, z)]
        weaver(m, points, .021, ("c49c58", WILLOW, "cda766")[i % 3], i, .006)
    # Spindles between a low rail and a carved crest.
    m.cord([(-.27, .5, -.25), (.27, .5, -.25)], .018, DARK, 8, Y)
    for i in range(5):
        x = (i-2)*.095
        first = len(m.points)
        m.sweep([((x, .5, -.25), .013, .85), ((x, .62, -.272), .02, 1), ((x, .72, -.294), .013, .96), ((x*1.04, .91, -.357), .014, 1)], ("d39a62", "cf8e54")[i % 2], 9, X, soften=True)
    m.plane((0, .5, -.25), X, unit((0, 1, -.27)))
    first = len(m.points)
    m.slab([(-.285, .4), (-.16, .385), (0, .38), (.16, .385), (.285, .4), (.285, .5), (.17, .54), (.06, .575), (0, .582), (-.06, .575), (-.17, .54), (-.285, .5)],
           -.024, .024, HONEY, .01, closed=True)
    m.mark("board", first, .2)
    flower(m, 0, .475, .024, .055, CREAM)
    for s in (-1, 1):
        sprig(m, .1*s, .46, .024, .3*s, .045, .018, "8aa07c", .012)
        sprig(m, .18*s, .462, .024, -.35*s, .04, .016, "a3b88a", .012)
    m.plane()
    save(m, "rocking_chair")


def flower_vase():
    m = Relief()

    def painted(p, a, row, tint):
        x, y, z = p
        # A pale glaze that ran down over the shoulder.
        edge = .185+.012*sin(5*a)+.008*sin(11*a+1)
        return p, mix(tint, mul(paint("efe0c2"), tint[0]/paint(CLAY)[0]), smooth(edge-.006, edge+.006, y))
    rows = [(0, .062, .65), (.008, .074, .9), (.03, .086, .96), (.06, .098, 1), (.09, .105, 1), (.12, .105, 1.01)]
    rows += [(.12+.01*i, .105-.0004*i*i-.001*i, 1.02) for i in range(1, 11)]
    rows += [(.24, .046, .97), (.262, .041, .95), (.285, .045, 1), (.305, .06, 1.08), (.312, .063, 1.1), (.312, .056, .9), (.29, .037, .6), (.26, .034, .45)]
    m.profile(O, rows, CLAY, 40, deform=painted, caps=False)
    m.profile(O, [(-.001, .06, .6), (0, .062, .65)], CLAY, 40)
    m.profile(O, [(.262, .035, .5), (.263, .002, .5)], EARTH, 16)
    collar(m, (0, .262, 0), .046, .012, ROPE, n=20)
    # Little leaves painted around the belly.
    for i in range(9):
        a = i*tau/9
        m.plane(mul((cos(a), 0, sin(a)), .1035), (sin(a), 0, -cos(a)), Y)
        sprig(m, 0, .09, 0, pi/2+.5*(-1)**i, .028, .011, "7d9472", .006)
    m.plane()
    save(m, "flower_vase")


def cone_garland():
    m = Relief()

    def swag(t):
        """Along the garland, from -1 to 1."""
        return .52*t, .19+.21*t*t, .0
    for strand in range(3):
        m.sweep([(add(swag(-1+i/24), (0, .014*cos(i*.9+strand*tau/3), .014*sin(i*.9+strand*tau/3))), .013, .9+.1*(i % 2)) for i in range(49)],
                (WILLOW, WILLOW_DARK, "c49c58")[strand], 6, Z)
    greens = ("55764a", "6b8a55", "7f9c62")
    for i in range(64):
        t = -1+(i+.5)/32
        p = swag(t)
        a = i*GOLDEN
        out = (.35*sin(3*i), cos(a), max(-.15, sin(a)*.8+.25))
        plume(m, p, add(p, mul(unit(out), .085+.02*sin(5*i))), .017, greens[i % 3], normal=unit((.3, .2, 1)), distant=True)
    for i in range(7):
        t = -.84+.28*i
        p = swag(t)
        size = .068+.012*(i % 2 == 0)
        pinecone(m, add(p, (0, -.03-size*.7, .045)), size, pi-.12*sin(4*i), .4*i, 40, 1, True)
        # A cap of willow leaves where it hangs.
        top = add(p, (0, -.03+size*.12, .045))
        for k in range(5):
            a = k*tau/5+i
            plume(m, top, add(top, (.045*cos(a), -.022, .045*sin(a))), .018, greens[k % 3], normal=unit((cos(a), 1.2, sin(a))), distant=True)
        for k in range(3):
            a = 2.1*k+i
            ball(m, add(p, (.05+.017*cos(a), .012+.017*sin(a), .045+.004*k)), (.0125, .0125, .0125), BRICK, 0)
    # A loop and a linen bow at either end.
    for s in (-1, 1):
        x, y = .52*s, .4
        for k in (-1, 1):
            m.sweep([((x, y, .03), .012, .8), ((x+.05*k, y+.032, .042), .024, 1), ((x+.09*k, y+.03, .038), .022, 1.06), ((x+.085*k, y-.004, .035), .018, .95), ((x, y, .034), .01, .85)],
                    "e8d5ac", 9, Z, soften=True)
            m.sweep([((x, y, .03), .01, .85), ((x+.025*k, y-.06, .034), .017, 1), ((x+.045*k, y-.125, .03), .02, 1.05), ((x+.048*k, y-.132, .03), .006, .9)],
                    "e8d5ac", 8, Z)
        ball(m, (x, y, .042), (.02, .02, .017), "dcc697", 14)
        m.cord([(x, y+.01, .01), (x, y+.06, -.03)], .008, ROPE, 6)
        collar(m, (x, y+.065, -.03), .015, .05, BRASS, Z, 10)
    save(m, "cone_garland")


ALL = (toadstool_seat, willow_chair, picnic_table, stone_lantern, cone_edging, stone_wall, garden_gate, tumbled_pots, barrow_planter, sundial,
       bubble_stone, cone_hedgehog, whirligig, little_human, willow_mat, bookcase, rocking_chair, flower_vase, cone_garland)

if __name__ == "__main__":
    wanted = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    for build in ALL:
        if not wanted or build.__name__ in wanted:
            build()
