"""Build the beds, fences, gates and edgings that give a garden its style: rustic, formal, seaside,
bamboo and alpine. The paths that go with them are in landscape.py.

Shares its parts with decorations.py, and is run the same way:
    blender --background --python tools/models/garden_styles.py
Add -- NAME [NAME ...] to build only some. Run finish.py with the same names afterwards, and
paint_marks.py for the iron ones.

Sides of beds are one square long and face +Z, and PieceModel sets them around the soil. Fences run
along X. The leaf of each gate hangs from its left edge, see GATES in src/world/moving_decor.gd.
"""
import sys
from math import cos, pi, sin, sqrt, tau
from pathlib import Path

import bpy  # noqa: F401  Has to come before mathutils outside Blender.

sys.path.insert(0, str(Path(__file__).resolve().parent))
from cottage import Relief  # noqa: E402
from decorations import ball, beam, bloom, board  # noqa: E402
from decorations_finds import BAMBOO, BAMBOO_GREEN, SHELLS, cane, moss_pad, scallop, spray  # noqa: E402
from decorations_more import rock  # noqa: E402
from furniture import clean, plainly, run  # noqa: E402
from garden_kit import X, Y, Z, add, cross, mul, paint, sub, unit  # noqa: E402
from gathering import WILLOW, WILLOW_DARK, grass, sawn, stone  # noqa: E402
from market import CREAM, OAK  # noqa: E402
from structures import BRASS, ROPE, collar, save  # noqa: E402
from weather_garden import Body, foliage, seedling, wave  # noqa: E402
from wildlife import plume  # noqa: E402

BARK = ("8a6248", "7a5640", "966d50", "80604a")
DRIFT = ("b8aa94", "a89a86", "c6b9a2", "9c8f7c")
IRON, IRON_LIGHT = "4a5654", "5d6b67"
SLATE = ("a9a294", "bdb5a4", "857f7a")
ALPINE = ("9d9a96", "b5aea3", "7d7b7c")
PANEL, SQUARE = 1.6, 1.6
LEAF_WIDE = 1.2


# --- Shared parts --------------------------------------------------------------------------

def pole(m, a, b, r, color, seed=0.0, ends=(True, True), bark=True, bend=.012, taper=.94, rows=7):
    """A round pole with its bark on, a little bent, and pale where it was sawn."""
    along = sub(b, a)
    way = unit(along)
    ref = X if abs(way[0]) < .8 else Y
    side = unit(cross(way, ref))
    over = cross(side, way)

    def knobbly(p, t, i, tint):
        k = 1+.045*sin(3*t+seed)+.03*cos(5*t-seed+.6*i)
        c = add(mul(a, 1-spots[i][0]), mul(b, spots[i][0]), spots[i][1])
        return add(c, mul(sub(p, c), k)), mul(tint, 1+.08*sin(4*t+seed+i))
    spots = []
    for i in range(rows):
        t = i/(rows-1)
        off = add(mul(side, bend*sin(pi*t)*sin(seed*2.1)), mul(over, bend*sin(pi*t)*cos(seed*1.7)+.3*bend*sin(tau*t+seed)))
        spots.append((t, off))
    first = len(m.points)
    m.sweep([(add(mul(a, 1-t), mul(b, t), off), r*(1+(taper-1)*t)*(1+.035*sin(2.3*i+seed)), .84+.12*(i % 2)+.05*sin(i+seed)) for i, (t, off) in enumerate(spots)],
            color, 12, ref, fixed=way, deform=knobbly)
    if bark:
        m.mark("log_bark", first)
    for at, way_out, on, k in ((a, mul(way, -1), ends[0], 1), (b, way, ends[1], taper)):
        if on:
            sawn_across(m, at, r*k, seed*2.4, way_out, side, over)


def sawn_across(m, at, r, turn, axis, side, over):
    """Like sawn, at any angle."""
    first = len(m.points)
    m.profile(at, [(0, .95*r, .73), (.008, .88*r, 1)], "e2b07a", 16, axis=axis, ref=over)
    for k in range(first, len(m.points)):
        off = sub(m.points[k], at)
        u = sum(p*q for p, q in zip(off, side))/r-.09
        v = sum(p*q for p, q in zip(off, over))/r+.04
        m.regions[k] = (30+u*cos(turn)-v*sin(turn), u*sin(turn)+v*cos(turn))


def lashing(m, at, r, way=Y, turns=4, thick=.011, color=ROPE):
    """Rope wound around something, turn beside turn."""
    for i in range(turns):
        collar(m, add(at, mul(way, (i-(turns-1)/2)*thick*1.75)), r+thick*.75, thick*1.7, color, way, 14)


def cross_tie(m, at, reach, out=Z, r=.0085, color=ROPE):
    """The front of a rope tie where two sticks cross."""
    u, v = (X, Y) if abs(out[2]) > .5 else (Z, Y)
    for s in (-1, 1):
        for k in (-1, 1):
            shift = mul(u, .5*k*r*2.2)
            m.cord([add(at, mul(u, -reach*s), mul(v, -reach), shift, mul(out, -reach*.75)), add(at, mul(u, -reach*.55*s), mul(v, -reach*.55), shift, mul(out, -.1*reach)),
                    add(at, shift), add(at, mul(u, reach*.55*s), mul(v, reach*.55), shift, mul(out, -.1*reach)), add(at, mul(u, reach*s), mul(v, reach), shift, mul(out, -reach*.75))], r, color, 7, out)


def cushion(m, at, r):
    """A soft pad of moss, wider than it is high."""
    moss_pad(m, add(at, (0, -.012, 0)), (r*1.15, r*.5, r*.9), round(r*2600), at[0]*7+at[1]*5, .013, .0085)


def twisted(m, path, r, color=ROPE, lay=.085):
    """A thick rope of three strands along a path."""
    long = [0]
    for a, b in zip(path, path[1:]):
        long.append(long[-1]+sqrt(sum(v*v for v in sub(b, a))))
    for strand in range(3):
        rows = []
        for i, p in enumerate(path):
            along = unit(sub(path[min(i+1, len(path)-1)], path[max(i-1, 0)]))
            side = unit(cross(along, Z))
            a = long[i]/lay*tau/1+strand*tau/3
            rows.append((add(p, mul(side, r*.52*cos(a)), mul(Z, r*.52*sin(a))), r*.56, .93+.07*sin(a+1)))
        first = len(m.points)
        m.sweep(rows, color, 7, Z)
        plainly(m, first)


def iron(m, first):
    """No wood grain and no brush strokes on what was forged."""
    clean(m, first)


def bar(m, a, b, r, color=IRON, n=10):
    first = len(m.points)
    way = unit(sub(b, a))
    m.sweep([(a, r, .8), (mix3(a, b, .5), r, 1), (b, r, 1.04)], color, n, X if abs(way[0]) < .8 else Y, fixed=way)
    iron(m, first)


def timber(m, a, b, *rest):
    """A beam with its faces the right way out. The older pieces are lit for the other way."""
    first = len(m.faces)
    beam(m, a, b, *rest)
    m.faces[first:] = [f[::-1] for f in m.faces[first:]]


def flat_bar(m, a, b, tall, deep, color=IRON):
    first = len(m.points)
    timber(m, a, b, tall, deep, color, 0, None)
    iron(m, first)


def mix3(a, b, t):
    return add(mul(a, 1-t), mul(b, t))


def spear(m, at, size=1.0, color=IRON_LIGHT):
    """A leaf-shaped point with a little collar under it."""
    first = len(m.points)

    def flatten(p, t, i, tint):
        return (p[0], p[1], at[2]+(p[2]-at[2])*.5), tint
    m.profile(at, [(-.006*size, .011*size, .8), (0, .018*size, 1), (.01*size, .018*size, 1.1), (.016*size, .01*size, .85)], color, 10)
    m.profile(at, [(.014*size, .008*size, .85), (.03*size, .021*size, .95), (.045*size, .025*size, 1.05), (.07*size, .015*size, 1.12), (.1*size, .002*size, 1.2)], color, 10, deform=flatten)
    iron(m, first)


def scroll(m, at, r, turn=0.0, way=1, color=IRON, thick=.0085, turns=1.35):
    """A flat curl of iron that opens at its end."""
    first = len(m.points)
    path = []
    for i in range(27):
        t = i/26
        a = turn+way*tau*turns*t
        k = r*(.2+.8*t**1.15)
        path.append((add(at, (k*cos(a), k*sin(a), 0)), thick*(.8+.35*t), .92+.14*t))
    m.sweep(path, color, 7, Z)
    ball(m, path[0][0], (thick*1.8,)*3, IRON_LIGHT, 8)
    iron(m, first)


def finial(m, at, r, color=BRASS):
    first = len(m.points)
    m.profile(at, [(0, r*1.05, .8), (.012, r*1.5, 1), (.024, r*1.5, 1.08), (.032, r*.8, .8), (.044, r*.75, .85)], IRON_LIGHT, 14)
    m.profile(at, [(.04, r*.6, .7), (.05, r*1.15, .88), (.066, r*1.5, 1), (.084, r*1.42, 1.1), (.1, r*.85, 1.16), (.112, r*.3, 1.18), (.12, r*.05, 1.2)], color, 14)
    iron(m, first)


# --- Beds ----------------------------------------------------------------------------------

def log_bed():
    for part in range(2):
        m = Relief()
        half = SQUARE/2
        # Two logs on each other. The joints of the lower and the upper one do not meet.
        cut = .22 if part else -.3
        pole(m, (-half, .095, 0), (half, .095, 0), .104, BARK[part], 1.3+part*2, rows=8, bend=.004, taper=1, ends=(False, False))
        for a, b, k in ((-half, cut-.004, 0), (cut+.004, half, 1)):
            pole(m, (a, .272, .002), (b, .272, .002), .094+.004*k, BARK[(2+k+part) % 4], 3.1+k*1.7+part, rows=6, bend=.004, taper=1, ends=(k == 1, k == 0))
        # Stakes hold them in place.
        for i, x in enumerate((cut-.12, cut+.2) if part else (cut+.14, cut+.86)):
            pole(m, (x, -.05, .118), (x+.012*(-1)**i, .4+.02*i, .112), .033, "a67c58", 5+i+part, bark=False, rows=5, ends=(False, True), bend=.003)
            first = len(m.points)
            lashing(m, (x+.004, .27, .114), .034, Y, 3, .009)
            plainly(m, first)
        cushion(m, (.5-.9*part, .19, .085), 0.062)
        cushion(m, (-.55+.95*part, .362, .03), 0.069)
        grass(m, ((-.6+.2*part, .13), (.05, .14), (.66-.15*part, .13)), .16)
        save(m, "log_bed_%d" % part)
    m = Relief()
    pole(m, (0, -.05, 0), (0, .47, 0), .135, BARK[0], 2.2, rows=6, bend=0, ends=(False, True), taper=.96)
    cushion(m, (.03, .465, .07), 0.062)
    grass(m, ((.13, .08), (-.06, .15)), .16)
    save(m, "log_bed_corner")


def woven_bed():
    high, half = .37, SQUARE/2
    for part in range(2):
        m = Relief()
        # Sacking keeps the soil in.
        first = len(m.points)
        m.block(0, high/2-.02, SQUARE, high-.02, -.06, -.035, "6d5642", .004, closed=True)
        plainly(m, first)
        for i in range(10):
            x = -half+.08+.16*i
            top = high+.045+.022*sin(5*i+3*part)
            m.sweep([((x, -.06, 0), .021, .62), ((x, .1, 0), .021, .9), ((x+.004*sin(i), .26, 0), .02, 1), ((x, top, 0), .018, 1)], WILLOW_DARK, 8, X, caps=False)
            sawn(m, (x, top-.004, 0), .0192, i, Y)
        rows = 10
        for row in range(rows):
            y = .03+row*(high-.065)/(rows-1)
            tone = "7d8f63" if row in (4,) else (WILLOW, "c49c58", "b98a4a", "cda766")[(row*7+row//3+part) % 4]
            path = []
            for j in range(41):
                x = -half+.04*j
                over = cos(pi*(x+half)/.16+pi/2)*(-1)**row
                path.append(((x, y+.004*sin(7.85*x+row), .027*over), .0169, .97+.08*over))
            m.sweep(path, tone, 6, Y, caps=True)
        for strand in range(2):
            m.sweep([((-half+.04*j, high-.008+.017*cos(j*pi/2+strand*pi), .027*sin(j*pi/2+strand*pi)), .02, .95+.09*(j % 2)) for j in range(41)],
                    "c49c58" if strand else WILLOW, 6, Y, caps=True)
        grass(m, ((-.62+.2*part, .06), (.1, .07), (.6-.2*part, .06)), .16)
        if part:
            # One of the stakes has taken root.
            for i in range(5):
                a = i*2.4
                m.cord([(.24, high+.03, 0), (.24+.03*cos(a), high+.09, .03*sin(a)), (.24+.07*cos(a), high+.13+.02*sin(i), .07*sin(a))], .0045, "8d8a4a", 5, X)
                for t in (.5, .8, 1.05):
                    root = (.24+.07*t*cos(a), high+.03+.11*t, .07*t*sin(a))
                    plume(m, root, add(root, (.045*cos(a+t*3), .03, .045*sin(a+t*3))), .011, ("8fae50", "7da04a", "a3bb62")[i % 3], normal=Y, distant=True)
        save(m, "woven_bed_%d" % part)
    m = Relief()
    pole(m, (0, -.05, 0), (0, high+.1, 0), .062, "9a7049", 1.4, rows=6, bend=0, ends=(False, True))
    for y in (.09, high-.04):
        first = len(m.points)
        lashing(m, (0, y, 0), .062, Y, 4, .011)
        plainly(m, first)
    save(m, "woven_bed_corner")


def stone_bed():
    courses = [
        [[(-.55, .11, .255, .125), (-.06, .105, .235, .12), (.43, .11, .25, .125)], [(-.63, .3, .175, .085), (-.24, .305, .21, .09), (.2, .3, .225, .085), (.6, .305, .19, .09)],
         [(-.52, .455, .285, .07), (.0, .455, .23, .07), (.5, .455, .27, .07)]],
        [[(-.61, .105, .195, .12), (-.17, .11, .245, .125), (.27, .105, .195, .12), (.63, .11, .175, .125)], [(-.5, .3, .305, .085), (.02, .305, .215, .09), (.51, .3, .275, .085)],
         [(-.62, .455, .185, .07), (-.2, .455, .235, .07), (.25, .455, .215, .07), (.63, .455, .17, .07)]],
    ]
    caps = [[(-.53, .265), (.02, .285), (.55, .245)], [(-.6, .2), (-.12, .28), (.45, .29), (.77, .03)]]
    for part in range(2):
        m = Relief()
        first = len(m.points)
        m.block(0, .27, SQUARE, .54, -.055, .05, "6f6963", .004, closed=True)
        plainly(m, first)
        for level, course in enumerate(courses[part]):
            for i, (x, y, w, h) in enumerate(course):
                seed = 310+part*20+level*5+i
                stone(m, (x, y, .004*sin(seed*2.3)), (w*1.03, h*1.1, .118-.006*level), seed, 130, SLATE, moss=.1, square=.8, rough=.05)
        for i, (x, w) in enumerate(caps[part]):
            if w > .1:
                stone(m, (x, .565, .004*sin(i*3)), (w*1.02, .055, .15), 360+part*7+i, 150, ("b9b2a3", "c9c0ae", "918a83"), moss=.35, square=.85, rough=.035)
        # Stonecrop and thyme settle in the joints.
        for k, (x, y) in enumerate(((.28, .39), (-.42, .2)) if part else ((-.3, .385), (.2, .2))):
            for i in range(8):
                a = i*2.4
                plume(m, (x, y, .1), (x+.05*cos(a), y+.035*sin(a)-.01, .15+.012*sin(3*i)), .019, ("9fb377", "b7c48a", "88a060")[i % 3], normal=Z, distant=True)
            bloom(m, (x-.015, y+.02, .152), Z, .021, ("f2cf7a", "e3b3bd")[k])
        grass(m, ((-.6+.3*part, .14), (.12, .15), (.62-.2*part, .14)), .15)
        save(m, "stone_bed_%d" % part)
    m = Relief()
    first = len(m.points)
    m.block(0, .3, .2, .58, -.1, .1, "6f6963", .004, closed=True)
    plainly(m, first)
    for i, (y, h, w) in enumerate(((.11, .13, .18), (.31, .1, .172), (.48, .09, .166))):
        stone(m, (.006*sin(3*i), y, .006*cos(2*i)), (w, h, w*.98), 390+i, 200, SLATE, moss=.1, square=.8, rough=.05)
    stone(m, (0, .605, 0), (.2, .062, .2), 397, 260, ("b9b2a3", "c9c0ae", "918a83"), moss=.45, square=.8, rough=.03)
    grass(m, ((.17, .12), (-.1, .19)), .15)
    save(m, "stone_bed_corner")


# --- Fences --------------------------------------------------------------------------------

def log_rails():
    for part in range(2):
        m = Relief()
        half = PANEL/2
        for s in (-1, 1):
            pole(m, (s*half, -.08, 0), (s*half, .74, 0), .068, BARK[0], 1.7, rows=6, ends=(False, True), bend=0)
        for k, y in enumerate((.25, .53)):
            seed = 4.1+k*2.3+part
            # The rails lie in front of one post and behind the other, as they came from the wood.
            pole(m, (-half-.07, y+.018*(-1)**k, .062), (half+.07, y-.018*(-1)**k, .062), .043+.004*k, ("a57d5b", "96704f")[k], seed, rows=9, bend=.022, taper=.86)
            for s in (-1, 1):
                first = len(m.points)
                cross_tie(m, (s*half, y-.018*s*(-1)**k, .112), .06)
                plainly(m, first)
        # The stub of a branch, with moss on the weather side.
        pole(m, (.27-.5*part, .545, .08), (.33-.5*part, .61, .13), .017, "96704f", 2, rows=3, bend=0)
        cushion(m, (-.3+.55*part, .562, .06), 0.062)
        for s in (-1, 1):
            cushion(m, (s*half, .738, .02), 0.044)
        grass(m, ((-.74, .09), (.75, .08), (.1, -.05)), .19)
        save(m, "log_rails_%d" % part)


def iron_railings():
    for part in range(2):
        m = Relief()
        half = PANEL/2
        for s in (-1, 1):
            first = len(m.points)
            m.profile((s*half, 0, 0), [(-.05, .03, .6), (0, .046, .8), (.03, .046, 1), (.045, .034, 1.05), (.06, .026, .9), (.4, .025, 1), (.8, .025, 1.03), (.82, .032, 1.1), (.835, .032, 1), (.85, .024, .9)], IRON, 14)
            iron(m, first)
            finial(m, (s*half, .845, 0), .024)
        for y in (.11, .55, .7):
            flat_bar(m, (-half+.015, y, 0), (half-.015, y, 0), .024, .02)
        count = 9
        gap = PANEL/count
        for i in range(count):
            x = -half+gap*(i+.5)
            tall = i % 2 == 0
            bar(m, (x, .06, 0), (x, .765 if tall else .7, 0), .0105)
            if tall:
                spear(m, (x, .762, 0), 1.05)
        for i in range(count-1):
            # Rings between the two upper rails.
            x = -half+gap*(i+1)
            first = len(m.points)
            m.sweep([((x+.05*cos(a*tau/20), .625+.05*sin(a*tau/20), 0), .0085, 1+.1*sin(a*tau/20)) for a in range(21)], IRON_LIGHT, 7, Z, caps=False)
            iron(m, first)
        grass(m, ((-.75, .06), (.74, .07), (.2, -.05)), .14)
        save(m, "iron_railings_%d" % part)


def rope_posts():
    for part in range(2):
        m = Relief()
        half = PANEL/2
        for i, x in enumerate((-half, 0, half)):
            seed = (2.6, 4.4+part, 2.6)[i]
            high = .66-.03*(i == 1)
            pole(m, (x, -.08, 0), (x, high, 0), .062, DRIFT[(i % 2)*2], seed, bark=False, rows=7, ends=(False, True), bend=.0, taper=.9)
            first = len(m.points)
            lashing(m, (x, .5, 0), .058, Y, 4, .015, "ead9b4")
            # Tar keeps the wet out at the foot.
            collar(m, (x, .045, 0), .069, .11, "6b6259", Y, 16)
            plainly(m, first)
        for a, b in ((-half, 0), (0, half)):
            path = []
            for i in range(37):
                t = i/36
                path.append((a+(b-a)*t, .5-.62*t*(1-t), .064*sin(pi*min(1, max(0, t)))**.3))
            twisted(m, path, .023, "e4cfa4")
        if part == 0:
            scallop(m, (.004, .44, .068), (0, .1, 1), (.15, -1, 0), .062, SHELLS[0])
        for i, x in enumerate((-.71, .1, .7)):
            for k in range(3):
                rock(m, (x+.055*k-.05, .006, .085+.02*sin(5*k+i)), (.02+.006*(k % 2), .013, .018), 940+i*4+k, triangles=50, moss=0)
        # Marram grass.
        grass(m, ((-.68, -.09), (.12, -.08), (.69, -.09)), .27)
        save(m, "rope_posts_%d" % part)


# --- Gates ---------------------------------------------------------------------------------

def hinge_pins(m, ys, r=.018, x=-.645):
    first = len(m.points)
    for y in ys:
        m.cord([(x, y, 0), (-.6, y, 0)], r, "6b6a6e", 8, Y)
    iron(m, first)


def log_gate():
    m = Relief()
    for s in (-1, 1):
        x = .71*s
        pole(m, (x, -.08, 0), (x, 1.02, 0), .085, BARK[0], 1.2+s, rows=8, ends=(False, True), bend=0)
        first = len(m.points)
        lashing(m, (x, .84, 0), .085, Y, 5, .014)
        plainly(m, first)
        cushion(m, (x, 1.02, .02), 0.062)
    hinge_pins(m, (.25, .62), .02)
    grass(m, ((-.77, .12), (.78, .11), (.62, -.11)), .2)
    save(m, "log_gate")

    m = Relief()
    wide = LEAF_WIDE
    for i, x in enumerate((.055, wide-.055)):
        pole(m, (x, .12, 0), (x, .77+.02*i, 0), .04, "a57d5b", 2.2+i*2, rows=6, bend=.006)
    for k, y in enumerate((.22, .44, .66)):
        pole(m, (-.0, y, .055), (wide+.02, y+.01*(-1)**k, .055), .033, ("96704f", "b08661", "a57d5b")[k], 3+k*1.9, rows=8, bend=.012, taper=.9)
        for x in (.055, wide-.055):
            first = len(m.points)
            cross_tie(m, (x, y, .094), .045, r=.0075)
            plainly(m, first)
    pole(m, (.08, .2, -.045), (wide-.08, .68, -.045), .028, "8a6248", 6.3, rows=7, bend=.01)
    # A slice of the same log, with a heart cut in it.
    first = len(m.points)
    m.profile((wide/2, .44, 0), [(.075, .12, .7), (.08, .126, .9), (.1, .126, .95), (.106, .12, 1)], "8a6248", 26, axis=Z, ref=Y)
    m.mark("log_bark", first)
    sawn(m, (wide/2, .44, .104), .125, .6, Z)
    first = len(m.points)
    heart = []
    for i in range(28):
        a = i*tau/28
        heart.append((wide/2+.0038*16*sin(a)**3, .445+.0038*(13*cos(a)-5*cos(2*a)-2*cos(3*a)-cos(4*a))))
    m.slab(heart[::-1], .108, .124, "c9583f", .004, closed=True)
    plainly(m, first)
    save(m, "log_gate_leaf")


def iron_gate():
    m = Relief()
    for s in (-1, 1):
        x = .71*s
        first = len(m.points)
        m.profile((x, 0, 0), [(-.05, .05, .6), (0, .075, .8), (.05, .075, 1), (.07, .06, 1.08), (.085, .045, .9), (.12, .037, .95), (.5, .036, 1), (.96, .036, 1.03), (.98, .05, 1.1), (1.0, .052, 1.05), (1.02, .036, .9)], IRON, 18)
        iron(m, first)
        finial(m, (x, 1.015, 0), .038)
        for y in (.2, .84):
            first = len(m.points)
            collar(m, (x, y, 0), .046, .03, IRON_LIGHT, Y, 16)
            iron(m, first)
    hinge_pins(m, (.2, .72), .014, -.68)
    grass(m, ((-.78, .09), (.78, .09)), .15)
    save(m, "iron_gate")

    m = Relief()
    wide = LEAF_WIDE
    arch = lambda x: .74+.23*sin(pi*x/wide)**1.2
    flat_bar(m, (.015, .1, 0), (.015, .77, 0), .03, .024)
    flat_bar(m, (wide-.015, .1, 0), (wide-.015, .77, 0), .03, .024)
    for y in (.12, .47):
        flat_bar(m, (.02, y, 0), (wide-.02, y, 0), .026, .022)
    first = len(m.points)
    m.sweep([((x, arch(x), 0), .0135, .95+.1*sin(pi*x/wide)) for x in (wide*i/30 for i in range(31))], IRON_LIGHT, 9, Z)
    iron(m, first)
    count = 7
    for i in range(1, count+1):
        x = wide*i/(count+1)
        bar(m, (x, .1, 0), (x, arch(x)+.012, 0), .0105)
        spear(m, (x, arch(x)+.01, 0), 1.1)
    for i in range(count+1):
        # Short bars keep rabbits out below.
        x = wide*(i+.5)/(count+1)
        bar(m, (x, .1, 0), (x, .4, 0), .008)
        first = len(m.points)
        ball(m, (x, .405, 0), (.014, .014, .014), IRON_LIGHT, 8)
        iron(m, first)
    for s in (-1, 1):
        c = wide/2
        scroll(m, (c+.092*s, .61, .018), .082, pi/2-s*pi/2+.5*s, s)
        scroll(m, (c+.225*s, .565, .018), .066, pi/2+s*pi/2, -s)
    first = len(m.points)
    bloom(m, (wide/2, .5, .035), Z, .05, "d9b45e")
    iron(m, first)
    first = len(m.points)
    m.cord([(wide-.03, .49, .012), (wide-.03, .49, .05), (wide-.1, .485, .056), (wide-.13, .475, .05)], .0105, BRASS, 8, Y, True)
    iron(m, first)
    save(m, "iron_gate_leaf")


def driftwood_gate():
    m = Relief()
    for s in (-1, 1):
        x = .71*s
        pole(m, (x, -.08, 0), (x+.012*s, 1.0+.05*s, 0), .078, DRIFT[1-s], 3.3+s, bark=False, rows=9, ends=(False, True), bend=.0, taper=.82)
        pole(m, (x+.02*s, .78, .02), (x+.12*s, .97, .06), .026, DRIFT[1], 2+s, bark=False, rows=4, bend=.01, taper=.7)
        first = len(m.points)
        lashing(m, (x+.006*s, .6, 0), .073, Y, 5, .014, "ead9b4")
        plainly(m, first)
        for i in range(4):
            rock(m, (x-.06+.045*i, .006, .1+.02*sin(5*i)), (.024, .016, .02), 970+i+4*s, triangles=50, moss=0)
    scallop(m, (.716, .74, .082), (.1, .12, 1), (.1, 1, 0), .07, SHELLS[2])
    hinge_pins(m, (.25, .58), .016)
    grass(m, ((-.78, -.1), (.79, -.1)), .28)
    save(m, "driftwood_gate")

    m = Relief()
    wide = LEAF_WIDE
    for k, y in enumerate((.25, .58)):
        pole(m, (.0, y-.012, -.03), (wide, y+.014, -.03), .029, DRIFT[2-k], 5+k*2, bark=False, rows=8, bend=.018, taper=.8)
    count = 9
    for i in range(count):
        x = .06+(wide-.12)*i/(count-1)
        high = .71+.1*sin(2.9*i+.8)+.04*sin(7*i)
        lean = .022*sin(4.3*i)
        r = .031+.008*sin(5*i+1)
        pole(m, (x-lean, .09+.02*sin(3*i), .018), (x+lean, high, .02), r, DRIFT[(i*3) % 4], 1.9*i+.7, bark=False, rows=7, bend=.016, taper=.72)
        for y in (.25, .58):
            first = len(m.points)
            m.cord([(x-r*1.2, y-.02, .0), (x-r*.6, y-.008, .02+r), (x+r*.6, y+.008, .02+r), (x+r*1.2, y+.02, .0)], .008, "ead9b4", 6, Z)
            m.cord([(x-r*1.2, y+.0, .0), (x-r*.6, y+.012, .02+r), (x+r*.6, y+.026, .02+r), (x+r*1.2, y+.038, .0)], .008, "ead9b4", 6, Z)
            plainly(m, first)
    # A starfish that dried on the way home, and the finest scallop of the summer.
    first = len(m.points)
    c = (.44, .43, .062)
    for i in range(5):
        a = pi/2+i*tau/5+.2
        m.sweep([(add(c, (.088*t*cos(a+.12*t), .088*t*sin(a+.12*t), .008*(1-t))), .022*(1-.8*t)+.002, .95+.18*t) for t in (0, .25, .5, .75, 1)], "d98a5e", 9, Z)
        for t in (.3, .55, .8):
            ball(m, add(c, (.088*t*cos(a+.12*t), .088*t*sin(a+.12*t), .02*(1-.8*t)+.008*(1-t)+.001)), (.0045, .0045, .004), "f3d3ad", 6)
    plainly(m, first)
    scallop(m, (.79, .46, .06), (0, .1, 1), (-.1, 1, 0), .078, SHELLS[0])
    save(m, "driftwood_gate_leaf")


def bamboo_gate():
    m = Relief()
    for s in (-1, 1):
        x = .71*s
        cane(m, (x, -.06, 0), (x, 1.14+.03*s, 0), .056, BAMBOO, 2+s, .27, 18, (False, True))
        cane(m, (x+.085*s, -.06, -.03), (x+.085*s, .8+.03*s, -.03), .032, BAMBOO_GREEN, 4+s, .22, 14, (False, True))
        first = len(m.points)
        for y in (.3, .7):
            lashing(m, (x, y, 0), .058, Y, 5, .012, "5f4a3a")
        plainly(m, first)
        first = len(m.points)
        for i in range(2):
            spray(m, (x+.09*s, .02, .05-.1*i), (.5*s, 1, .4-.8*i), .26, 5, seed=i+3*s)
        m.mark("tuft", first)
    hinge_pins(m, (.24, .7), .016)
    save(m, "bamboo_gate")

    m = Relief()
    wide = LEAF_WIDE
    for i, x in enumerate((.04, wide-.04)):
        cane(m, (x, .09, 0), (x, .93, 0), .033, "cbb05c", 1+i*3, .24, 14)
    for k, y in enumerate((.17, .53, .86)):
        cane(m, (-.0, y, .0), (wide, y, .0), .027, (BAMBOO, "cbb05c", "dcc27a")[k], 5+k*2, .29, 13)
    # Split canes, crossed in the upper half and side by side in the lower.
    first = len(m.points)
    for i in range(13):
        x = .1+(wide-.2)*i/12
        cane(m, (x, .12, -.018*(-1)**i), (x, .53, -.018*(-1)**i), .0195, ("c8ae5c", BAMBOO_GREEN, "dcc27a", BAMBOO, "b9b464")[(i*3) % 5], i, .2, 10)
    for s in (-1, 1):
        for i in range(6):
            a = .08+(wide-.4)*i/5
            lo, hi = (a, .53), (a+.24, .86)
            if s < 0:
                lo, hi = (a+.24, .53), (a, .86)
            cane(m, (lo[0], lo[1], .02*s), (hi[0], hi[1], .02*s), .0115, "b99a50" if s > 0 else "c8ae5c", i+7*s, .17, 9, (False, False))
    for x in (.04, wide-.04):
        for y in (.17, .53, .86):
            first = len(m.points)
            cross_tie(m, (x, y, .042), .042, r=.0075, color="5f4a3a")
            plainly(m, first)
    for i in range(6):
        x = .2+(wide-.4)*i/5
        first = len(m.points)
        cross_tie(m, (x, .695, .034), .017, r=.0045, color="5f4a3a")
        plainly(m, first)
    save(m, "bamboo_gate_leaf")


def stone_gate():
    m = Relief()
    for s in (-1, 1):
        x = .72*s
        first = len(m.points)
        m.block(x, .42, .176, .84, -.088, .088, "8a847b", .03, closed=True)
        plainly(m, first)
        for i, (y, h, w) in enumerate(((.1, .125, .155), (.29, .098, .146), (.455, .09, .143), (.61, .088, .138), (.76, .082, .134))):
            seed = 420+i+9*(s > 0)
            stone(m, (x+.008*sin(seed*1.7), y, .006*cos(seed)), (w, h, w*.96), seed, 210, ALPINE, moss=.08, square=.72, rough=.055)
        stone(m, (x, .885, 0), (.178, .055, .175), 440+s, 260, ("b5b0a8", "c6bfb2", "8d8a89"), moss=.3, square=.7, rough=.035)
        stone(m, (x+.01, .965, .005), (.085, .06, .082), 444+s, 160, ALPINE, moss=.5, rough=.04)
        # Houseleeks between the stones.
        for i in range(9):
            a = i*2.4
            k = .02+.004*i
            plume(m, (x+.07*s, .372, .12), (x+.07*s+k*cos(a), .372+k*sin(a), .165-.002*i), .016, ("93a878", "a9bb88", "b0808a")[i % 3], normal=Z, distant=True)
    hinge_pins(m, (.24, .6), .018, -.62)
    grass(m, ((-.86, .15), (.85, .14), (.6, .17)), .17)
    save(m, "stone_gate")

    m = Relief()
    wide = LEAF_WIDE
    count = 6
    for i in range(count):
        w = (wide-.06)/count
        x = .03+w*(i+.5)
        top = lambda q: .7+.09*sin(pi*q/wide)
        first = len(m.points)
        h = w/2-.006
        m.slab([(x-h, .1), (x+h, .1), (x+h, top(x+h)-.012), (x+h*.6, top(x+h*.6)), (x-h*.6, top(x-h*.6)), (x-h, top(x-h)-.012)], 0, .04,
               ("b07a4e", "a06c43", "bd875a", "a87248", "b58053", "9c683f")[i], .009, closed=True)
        m.mark("upright", first, (.21*i+.07) % 1)
    for y in (.24, .6):
        board(m, wide/2, y, wide-.04, .088, -.042, -.002, OAK, .3+y)
    timber(m, (.12, .27, -.022), (wide-.12, .57, -.022), .08, .036, "8a5735", .4, "board")
    first = len(m.points)
    for y in (.24, .6):
        # Forged hinges that end in a curl.
        m.slab([(-.01, y-.019), (.34, y-.011), (.42, y-.024), (.47, y), (.42, y+.024), (.34, y+.011), (-.01, y+.019)], .04, .052, "55555c", .004, closed=True)
        collar(m, (0, y, .03), .025, .075, "55555c", Y, 10)
        for x in (.07, .2, .33):
            ball(m, (x, y, .053), (.011, .011, .006), "77767c", 8)
    m.profile((wide-.1, .45, .04), [(0, .03, .8), (.006, .032, 1), (.012, .024, 1.1)], "55555c", 14, axis=Z, ref=Y)
    m.sweep([((wide-.1+.034*cos(a*tau/18), .418+.034*sin(a*tau/18), .06), .0065, 1) for a in range(19)], "77767c", 7, Z, caps=False)
    iron(m, first)
    # Edelweiss, carved and painted.
    bloom(m, (wide/2, .43, .048), Z, .062, CREAM)
    save(m, "stone_gate_leaf")


# --- Edgings -------------------------------------------------------------------------------

def hedge_body(high, wide, triangles, low=0.0):
    """A clipped, softly rounded row, flat where the next one joins on."""
    part = Relief()
    count, rows = 26, 25
    last = None
    for i in range(rows):
        x = -PANEL/2+PANEL*i/(rows-1)
        ring = []
        for j in range(count):
            a = j*tau/count
            c, s = cos(a), sin(a)
            k = (abs(c)**4+abs(s)**4)**-.25
            rough = 1+.035*wave(3.1*x+4, 2*c, 2*s)*sin(pi*i/(rows-1))
            y = low+(high-low)/2*(1+s*k)*rough
            ring.append(part.point((x, max(.0, y), wide/2*c*k*rough*(.93+.07*min(1, y/high*1.4))), (1, 1, 1)))
        if last:
            part.strip(last, ring)
        else:
            part.cap(ring[::-1])
        last = ring
    part.cap(last)
    return Body(part, .021, triangles, ease=5)


def box_hedge():
    half = PANEL/2
    for part in range(2):
        m = Relief()
        # Young plants in a row, behind a low rail of bent willow.
        first = len(m.points)
        rows = []
        for i in range(45):
            x = -half+PANEL*i/44
            ring = []
            # The heaped soil slopes down at both ends, and crumbles unevenly along the sides.
            end = min(1, .35+.65*min(i, 44-i)/3)
            for j in range(11):
                u = j/10*2-1
                bump = .013*wave(9*x, 7*u, part)+.009*wave(23*x, 15*u, part)
                rim = 1+.13*wave(7*x, (u > 0)*3, 3)+.1*wave(27*x, (u > 0)*5, 1)
                ring.append(m.point((x, max(-.03, (.045*(1-u**4)+bump*(1-u*u))*end-.02*(abs(u) > .99)), .125*u*rim*(.8+.2*end)), paint("5d4838", .82+.34*(1-u*u)*.5+.25*wave(11*x, 9*u))))
            rows.append(ring)
        for a, b in zip(rows, rows[1:]):
            for j in range(10):
                m.faces += [(a[j], a[j+1], b[j]), (b[j], a[j+1], b[j+1])]
        for i in range(26):
            # Clods that rolled off the heap.
            s = 1 if i % 2 else -1
            r = .009+.009*abs(sin(3.7*i+part))
            ball(m, (-half+PANEL*(i+.5)/26, r*.3, s*(.122+.022*sin(5.3*i+2*part))), (r*1.25, r*.8, r), ("5d4838", "6b5341", "513e30")[i % 3], 7)
        plainly(m, first)
        grass(m, ((-.5+.2*part, .15), (.36, -.15), (.1-.3*part, .16)), .1)
        for i in range(7):
            x = -half+PANEL*(i+.5)/7
            seedling(m, (x+.02*sin(5*i), .025, .02*cos(3*i)), .17+.03*sin(4*i+part), i+3+11*part, .042)
        for s in (-1, 1):
            for i in range(5):
                x = -half+.02+(PANEL-.04-.39)*i/4
                first = len(m.points)
                m.sweep([((x+.39*(1-cos(pi*t))/2, -.03+.17*sin(pi*t)**.8, (.135+.012*(i % 2))*s), .0082, .85+.15*sin(pi*t)) for t in (j/18 for j in range(19))], (WILLOW, "c49c58")[i % 2], 7, Z)
                plainly(m, first)
        save(m, "box_hedge_%d" % part)
    m = Relief()
    foliage(m, hedge_body(.23, .22, 900), .047, .052, 5, .1)
    save(m, "box_hedge_half")
    m = Relief()
    foliage(m, hedge_body(.4, .3, 1300), .047, .054, 9, .035, pale=lambda p: .1*(p[1] > .37))
    save(m, "box_hedge_full")


def bamboo_hoops():
    for part in range(2):
        m = Relief()
        for i in range(4):
            x = -.4+.2*i
            k = i+4*part
            z = .016*(-1)**i
            high = .3+.012*sin(3*k)
            path = []
            for j in range(15):
                t = j/14
                a = pi*t
                path.append(((x-.05+.3*(1-cos(a))/2, -.05+(high+.05)*sin(a)**.62, z*(1-.4*sin(a))), .0125*(1+(.12 if j in (3, 6, 9, 12) else 0)), .84+.2*sin(a)-.16*(j in (4, 10))))
            first = len(m.points)
            m.sweep(path, (BAMBOO, "c8ae5c", BAMBOO_GREEN, "dcc27a")[(k*3) % 4], 9, Z)
            clean(m, first)
            first = len(m.points)
            # Tied where it passes its neighbor.
            collar(m, (x+.2, .243, 0), .029, .02, "5f4a3a", Y, 12)
            plainly(m, first)
        grass(m, ((-.3+.12*part, .03), (.15, -.04)), .11)
        save(m, "bamboo_hoops_%d" % part)


def river_stones():
    tones = (("a7a6a2", "c0bbb1", "84858a"), ("b7a894", "cdbfa8", "95877a"), ("8c939a", "a7acae", "6f757d"), ("c9c0b2", "ddd4c4", "a59c91"))
    for part in range(2):
        m = Relief()
        wides = ((.108, .085, .115, .09), (.09, .118, .082, .11))[part]
        x = -.4
        for i, w in enumerate(wides):
            k = i+4*part
            x += w
            high = .085+.022*sin(3.7*k+.5)
            first = len(m.points)
            stone(m, (x, high*.45, .012*sin(5*k)), (w*1.03, high, .092+.012*sin(2*k)), 520+k, 190, tones[(k*3) % 4], moss=.0, rough=.02)
            x += w
        for i in range(7):
            u = -.36+.12*i
            rock(m, (u, .006, .1+.018*sin(4*i+part)), (.026+.007*sin(3*i), .018, .024), 560+i+8*part, triangles=60, moss=0)
            if i % 2:
                rock(m, (u, .006, -.095), (.024, .016, .022), 580+i+8*part, triangles=60, moss=0)
        grass(m, ((-.16+.3*part, -.1), (.3-.5*part, .09)), .13)
        save(m, "river_stones_%d" % part)


if __name__ == "__main__":
    run([log_bed, woven_bed, stone_bed, log_rails, iron_railings, rope_posts, log_gate, iron_gate, driftwood_gate, bamboo_gate,
         stone_gate, box_hedge, bamboo_hoops, river_stones])
