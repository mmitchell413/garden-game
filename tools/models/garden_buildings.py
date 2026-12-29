"""Build the small garden buildings: potting shed, covered bench, pergola, gazebo, greenhouse, beach hut,
tea house and mountain shelter.

    python tools/models/garden_buildings.py [-- NAME ...]

then finish.py with the same names, and paint_marks.py for those that take paint. See docs/modeling.md.

What is over your head is a model of its own, NAME_roof, because it fades while you stand below it.
Buildings face +Z. Their floors, posts and open sides are listed again in src/world/building.gd.
"""
import sys
from math import atan2, cos, hypot, pi, sin, tau
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from kit.core import MARKINGS, O, X, Y, Z, add, cross, mul, sub, tone, unit  # noqa: E402
from kit.files import run, save  # noqa: E402
from kit.marks import plainly  # noqa: E402
from kit.palette import BRASS, BRICK, CLAY, CREAM, DARK, EARTH, HONEY, IRON, OAK, PALE_WOOD, PINE, ROPE, SAGE, TEAL, WALNUT, WILLOW  # noqa: E402
from kit.place import bend, put, spin  # noqa: E402
from kit.plants import bloom, cushion_moss, grass, leafy, tuft  # noqa: E402
from kit.cloth import cushion  # noqa: E402
from kit.palette import BAMBOO, BAMBOO_GREEN, CREAMY, LINEN, MUSTARD, ROSE, SHELLS  # noqa: E402
from kit.pottery import cup, pot  # noqa: E402
from kit.shells import scallop  # noqa: E402
from kit.relief import Relief  # noqa: E402
from kit.rope import wound  # noqa: E402
from kit.shapes import ball, collar, rod  # noqa: E402
from kit.stone import stone  # noqa: E402
from kit.wood import STOUT, beam, board, cane, planks, turned  # noqa: E402

BACK = (0, 0, -1)
LEFT = (-1, 0, 0)
BOARDS = ("c98a50", "bf8049", "d0935a", "c48650", "b97a45")
FLOOR = ("b98455", "a87548", "c08d5e", "ad7b4e", "b58051")
SHINGLES = ("7b6a58", "6b5d50", "877460", "73665a", "7f7560")
TEAL_SHINGLES = ("4f8078", "46746d", "5b8d83", "437068", "558478")
ROSY_SHINGLES = ("a9614c", "9a5544", "b66d55", "915040", "a25a48")
BLUES = ("8fb3bd", "86aab6", "98bbc4")


# --- Shared parts --------------------------------------------------------------------------

def post(m, x, z, low, high, wide, color, seed=.2):
    """A square post with a stout foot and a small cap."""
    beam(m, (x, low, z), (x, high, z), wide, wide, color, seed)
    beam(m, (x, low, z), (x, low+.16, z), wide*1.35, wide*1.35, color, seed+.3)


def brace(m, a, b, wide, color, face=Z):
    """A strut between a post and what it carries."""
    beam(m, a, b, wide, wide, color, .3, face=face)


def wall(m, origin, u, wide, low, high, count, colors=BOARDS, holes=(), thick=.045, seed=0):
    """Upright boards side by side, centered on "origin". "high" is a number or a function of the place
    along the wall. Holes are (x0, x1, y0, y1)."""
    top = high if callable(high) else lambda x: high
    m.plane(origin, u, Y)
    step = wide/count
    for i in range(count):
        a, b = -wide/2+step*i, -wide/2+step*(i+1)
        x = (a+b)/2
        spans = [(low, None)]
        for x0, x1, y0, y1 in holes:
            if x0 < x < x1:
                spans = [(low, y0), (y1, None)]
        for y0, y1 in spans:
            if y1 is not None and y1-y0 < .03:
                continue
            g = .0035
            sway = .004*sin(i*2.7+seed)
            left, right = (top(a+g), top(b-g)) if y1 is None else (y1, y1)
            first = len(m.points)
            m.slab([(a+g, y0), (b-g, y0), (b-g, (y0+right)/2), (b-g, right), (x, max(top(x) if y1 is None else y1, (left+right)/2)), (a+g, left), (a+g, (y0+left)/2)],
                   -thick/2+sway, thick/2+sway, colors[(i*3+seed) % len(colors)], .009, closed=True)
            m.mark("upright", first, (.23*i+.31*seed+y0) % 1)
            if i:
                # A strip behind the joint, or daylight would show through it.
                first = len(m.points)
                head = (top(a) if y1 is None else y1)-.012
                m.slab([(a-.014, y0+.004), (a+.014, y0+.004), (a+.014, (y0+head)/2), (a+.014, head), (a-.014, head), (a-.014, (y0+head)/2)], -.006, .006, "563c2c", .002, closed=True)
                m.mark("upright", first, .4)
    m.plane()


def frame(m, origin, u, x, y, w, h, color, across=1, down=1, thick=.05, deep=.1, sill=True):
    """A window without glass: a frame, its bars and a sill."""
    m.plane(origin, u, Y)
    for s in (-1, 1):
        board(m, x+s*w/2, y, thick, h+thick, -deep/2, deep/2, color, .2+.1*s, "upright", .012)
        board(m, x, y+s*h/2, w+thick, thick, -deep/2-.004, deep/2+.004, color, .5+.1*s, "board", .012)
    for i in range(1, across+1):
        board(m, x-w/2+w*i/(across+1), y, .026, h, -.016, .016, color, .3, "upright", .008)
    for i in range(1, down+1):
        board(m, x, y-h/2+h*i/(down+1), w, .026, -.014, .018, color, .7, "board", .008)
    if sill:
        board(m, x, y-h/2-.035, w+.16, .035, -deep/2, deep/2+.06, color, .9, "board", .01)
    m.plane()


def gable_roof(m, half, long, eave, ridge, colors, rows, count, z=0, under=PINE, thick=.03, edge=None):
    """Two slopes whose ridge runs along Z. "half" is how far the eaves reach to the sides."""
    a, b = z-long/2, z+long/2
    for s in (-1, 1):
        low = [(s*half, eave, b), (s*half, eave, a)] if s > 0 else [(s*half, eave, a), (s*half, eave, b)]
        high = [(0, ridge, b), (0, ridge, a)] if s > 0 else [(0, ridge, a), (0, ridge, b)]
        m.tiles(low, high, rows, count, colors, .02)
        under_boards(m, low, high, 6, under, thick)
        # The edge boards that the shingles end on.
        for end, out in ((a, -1), (b, 1)):
            beam(m, (s*(half+.02), eave-.055, end), (0, ridge-.045, end), .11, .045, edge or under, .4, "board")
    # What the caps lie on. Without it the sky shows between them.
    beam(m, (0, ridge+.012, a-.01), (0, ridge+.012, b+.01), .15, .075, colors[1], .3, "lengthwise")
    for i in range(round(long/.24)):
        # Caps along the ridge.
        n = round(long/.24)
        at = a+long*(i+.5)/n
        for s in (-1, 1):
            m.tile((s*.004, ridge+.03, at), unit((s*half, eave-ridge, 0)), unit((s*(ridge-eave), half, 0)), long/n/2*1.04, .15, _tint(colors, i), .02)


def _tint(colors, i):
    from kit.core import paint
    return mul(paint(colors[i % len(colors)]), .97+.1*sin(i*2.3))


def mossy_roof(m, half, eave, ridge, spots):
    """Moss that has crept over the shingles. Spots are (side, z, size, share of the way up)."""
    lean = atan2(ridge-eave, half)
    for s, z, r, t in spots:
        part = Relief()
        for k in range(3):
            a = k*2.4+z
            off = r*.6*(k > 0)
            cushion_moss(part, (off*cos(a), -.012, off*1.5*sin(a)), (r*(.75-.12*k), .06, r*(1.0-.2*k)), s*3+z+k, 70)
        put(m, part, (s*half*(1-t), eave+(ridge-eave)*t+.035, z), spin(Z, -s*lean))


def under_boards(m, low, high, count, color, thick):
    """The boards that carry the shingles, seen from below."""
    slope = unit(cross(sub(low[1], low[0]), sub(high[0], low[0])))
    for i in range(count):
        t0, t1 = i/count, (i+1)/count
        t = (t0+t1)/2
        p, q = (add(mul(low[k], 1-t), mul(high[k], t), mul(slope, -thick*.9)) for k in (0, 1))
        wide = hypot(*sub(high[0], low[0]))/count-.006
        beam(m, p, q, wide, thick, (color, "bf8049", "d0935a")[i % 3], .17*i, "lengthwise", face=slope)


def floor(m, wide, deep, y=.06, count=9, z=0, colors=FLOOR):
    """Boards to stand on, over a dark edge that goes into the ground on uneven lawns."""
    planks(m, y, .05, lambda v: wide/2, deep/2, count, colors)
    if z:
        raise ValueError("move the finished floor instead")
    m.block(0, y-.18, wide-.06, .28, -deep/2+.03, deep/2-.03, "5b4131", .02, closed=True)


def tray_of_seedlings(m, at, count, seed=0):
    x, y, z = at
    board(m, x, y+.03, .3, .06, z-.09, z+.09, OAK, .3+seed)
    first = len(m.points)
    m.block(x, y+.058, .27, .012, z-.075, z+.075, EARTH, .005, closed=True)
    plainly(m, first)
    for i in range(count):
        tuft(m, (x-.11+.22*i/(count-1), y+.06, z+.02*sin(i*3)), .035, .07, 5, .014, start=i)


# --- Potting shed --------------------------------------------------------------------------

def potting_shed():
    m = Relief()
    w, d, high, ridge = 2.7, 2.4, 1.72, 2.62
    front, rear = d/2, -d/2
    floor(m, w, d)
    slope = lambda x: high+(ridge-high)*(1-abs(x)/(w/2))-.06
    for x in (-w/2, w/2):
        for z in (rear, front):
            post(m, x, z, -.12, high, .12, OAK, x+z)
    for z in (rear, front):
        beam(m, (-w/2-.1, high-.02, z), (w/2+.1, high-.02, z), .1, .1, OAK, .3, "board")
    for x in (-w/2, w/2):
        beam(m, (x, high-.02, rear-.1), (x, high-.02, front+.1), .1, .1, OAK, .6, "lengthwise")
    # The back has a window over the counter.
    wall(m, (0, 0, rear), LEFT, w-.1, .04, high-.04, 13, holes=((-.63, .63, .98, 1.56),))
    frame(m, (0, 0, rear), LEFT, 0, 1.27, 1.24, .56, SAGE, 3, 1)
    wall(m, (w/2, 0, 0), BACK, d-.1, .04, high-.05, 11, seed=1)
    wall(m, (-w/2, 0, 0), Z, d-.1, .04, high-.05, 11, seed=2, holes=((-.4, .4, .92, 1.4),))
    frame(m, (-w/2, 0, 0), Z, 0, 1.16, .84, .5, SAGE, 1, 1)
    # The front is open in the middle, below a gable with a round window.
    for s in (-1, 1):
        wall(m, (s*(w/2-.3), 0, front), X, .5, .04, high-.04, 3, seed=3+s)
    beam(m, (-.8, .02, front), (-.8, high, front), .1, .12, OAK, .1)
    beam(m, (.8, .02, front), (.8, high, front), .1, .12, OAK, .7)
    for s in (-1, 1):
        brace(m, (s*.8, high-.36, front), (s*.46, high-.05, front), .07, OAK)
    # A counter with a shelf below it.
    top = .74
    k = len(m.points)
    planks(m, top, .05, lambda v: w/2-.09, .28, 3, (HONEY, "c98a50", "d6985a"))
    for i in range(k, len(m.points)):
        m.points[i] = add(m.points[i], (0, 0, rear+.33))
    for x in (-w/2+.16, 0, w/2-.16):
        beam(m, (x, .06, rear+.55), (x, top-.05, rear+.55), .07, .07, OAK, x)
    beam(m, (-w/2+.1, top-.09, rear+.56), (w/2-.1, top-.09, rear+.56), .08, .035, OAK, .5, "board")
    board(m, 0, .3, w-.2, .035, rear+.08, rear+.52, FLOOR[0], .4)
    # What a gardener keeps down there.
    for i, (x, r) in enumerate(((-.98, .11), (-.72, .09), (-.5, .1))):
        pot(m, (x, .32, rear+.3+.02*i), Y, r, r*1.9, (CLAY, "d08a62", "b96c48")[i], earth=False)
    for j in range(3):
        pot(m, (.95, .32+.055*j, rear+.3), Y, .1, .17, ("d08a62", CLAY, "c98360")[j], earth=False)
    first = len(m.points)
    m.profile((.45, .32, rear+.3), [(0, .13, .7), (.05, .17, .95), (.16, .155, 1), (.24, .09, 1), (.27, .05, .95), (.31, .075, 1.1), (.315, .03, .8)], "d9c39a", 18)
    plainly(m, first)
    wound(m, (.45, .59, rear+.3), Y, .052, .009, 3)
    # Tools on the wall to the right, facing in.
    x = w/2-.045
    board_at = lambda y, z0, z1: beam(m, (x-.02, y, z0), (x-.02, y, z1), .07, .03, OAK, .2, "lengthwise", face=X)
    board_at(1.42, -.55, .95)
    for i, z in enumerate((-.4, -.02, .36, .74)):
        rod(m, [(x-.03, 1.42, z), (x-.1, 1.4, z), (x-.11, 1.44, z)], .01, IRON)
        if i == 0:
            beam(m, (x-.08, .62, z), (x-.08, 1.43, z), .035, .035, PALE_WOOD, .3)
            m.plane((x-.08, .62, z), BACK, Y)
            m.slab([(-.1, .02), (-.095, -.17), (0, -.28), (.095, -.17), (.1, .02), (.03, .05), (-.03, .05)], -.012, .012, "8d9290", .008, closed=True)
            m.plane()
        elif i == 1:
            beam(m, (x-.08, .5, z), (x-.08, 1.43, z), .032, .032, PALE_WOOD, .6)
            beam(m, (x-.08, .5, z-.15), (x-.08, .5, z+.15), .035, .03, "8d9290", .6, None)
            for k in range(6):
                beam(m, (x-.08, .5, z-.14+.056*k), (x-.1, .41, z-.14+.056*k), .013, .013, "7d8280", .1, None)
        elif i == 2:
            # A coil of twine.
            for k in range(3):
                m.sweep([((x-.07-.02*k, 1.29+.12*cos(a*tau/20), z+(.1+.006*k)*sin(a*tau/20)), .014, 1) for a in range(21)], ROPE, 7, X, caps=False)
        else:
            first = len(m.points)
            m.profile((x-.09, 1.18, z), [(0, .19, .8), (.03, .185, 1), (.035, .1, .95), (.12, .085, 1.05), (.13, .02, 1)], "e0bd7a", 20, axis=(-1, .0, 0), ref=Y)
            plainly(m, first)
            collar(m, (x-.14, 1.18, z), .1, .03, BRICK, X, 20)
    # Outside: moss at the feet, a trough of herbs below the side window, a lantern hook.
    m.plane((-w/2, 0, 0), Z, Y)
    board(m, 0, .8, .9, .15, .04, .22, SAGE, .3)
    m.plane()
    for i in range(7):
        tuft(m, (-w/2-.13, .86, -.38+.125*i), .09, .15+.03*sin(i*2), 7, .025, start=i)
    for i in range(5):
        bloom(m, (-w/2-.19-.02*(i % 2), .98+.03*sin(i*2), -.32+.16*i), (-1, .5, 0), .045, (CREAM, "e59a8b", "f0c25a")[i % 3])
    for x, z, r in ((-w/2-.08, front+.1, .1), (w/2+.1, front+.06, .08), (w/2+.1, rear-.1, .11)):
        stone(m, (x, .03, z), (r, r*.6, r*.8), x*9, 240, moss=.5)
    grass(m, ((-w/2-.12, .5), (w/2+.1, .3), (w/2+.12, -.5), (-.5, rear-.1), (.7, rear-.12), (-1.0, front+.12), (1.02, front+.1)), .2)
    save(m, "potting_shed")

    m = Relief()
    gable_roof(m, w/2+.26, d+.44, high-.1, ridge+.08, SHINGLES, 8, 11, edge=SAGE)
    wall(m, (0, 0, front), X, w-.1, high+.02, slope, 13, seed=2)
    wall(m, (0, 0, rear), LEFT, w-.1, high+.02, slope, 13, seed=1)
    ring = [(.2*cos(a*tau/20), high+.4+.2*sin(a*tau/20), front+.035) for a in range(21)]
    first = len(m.points)
    m.profile((0, high+.4, front+.02), [(0, .19, .9), (.012, .185, 1.1)], "8fa3a6", 20, axis=Z, ref=Y)
    plainly(m, first)
    m.sweep([(p, .026, 1) for p in ring], SAGE, 8, Z, caps=False)
    beam(m, (-.19, high+.4, front+.04), (.19, high+.4, front+.04), .024, .024, SAGE, .1, "board")
    beam(m, (0, high+.21, front+.04), (0, high+.59, front+.04), .024, .024, SAGE, .1)
    beam(m, (0, ridge-.03, rear-.1), (0, ridge-.03, front+.1), .1, .07, OAK, .2, "lengthwise")
    for z in (-.4, .4):
        beam(m, (-w/2, high, z), (w/2, high, z), .08, .08, OAK, .4+z, "board")
        for s in (-1, 1):
            beam(m, (s*(w/2+.06), high-.06, z), (0, ridge-.06, z), .07, .07, OAK, .6, "board")
    # Bunches of herbs dry over the counter, where they hide neither the door nor who stands inside.
    beam(m, (-w/2, high-.02, rear+.27), (w/2, high-.02, rear+.27), .04, .04, OAK, .3, "board")
    for i, x in enumerate((-1.0, -.76, .78, 1.02)):
        rod(m, [(x, high-.03, rear+.27), (x, high-.12, rear+.27)], .006, ROPE)
        for k in range(7):
            a = k*tau/7
            rod(m, [(x, high-.12, rear+.27), (x+.03*cos(a), high-.24, rear+.27+.03*sin(a)), (x+.06*cos(a), high-.34, rear+.27+.06*sin(a))], .007, "8a9a5b")
            ball(m, (x+.062*cos(a), high-.35, rear+.27+.062*sin(a)), (.022, .035, .022), ("b19ac9", "e0b95a", "d99a9a", "b19ac9")[i], 8)
    mossy_roof(m, w/2+.26, high-.1, ridge+.08, ((-1, .45, .22, .1), (1, -.55, .3, .12), (-1, -.8, .17, .55), (1, .8, .15, .5), (1, -.25, .16, .3)))
    save(m, "potting_shed_roof")


# --- Covered bench -------------------------------------------------------------------------

def covered_bench():
    m = Relief()
    w, front, rear, high = 2.5, .42, -.5, 1.72
    for x in (-w/2, w/2):
        for z in (rear, front):
            post(m, x, z, -.12, high, .1, CREAMY[0], x+z)
        beam(m, (x, .4, rear), (x, .4, front), .09, .06, CREAMY[1], .4, "lengthwise")
        beam(m, (x, .78, rear), (x, .78, front+.06), .06, .11, CREAMY[2], .5, "lengthwise", face=Y)
        brace(m, (x, high-.36, front), (x-.3*(1 if x > 0 else -1), high-.03, front), .06, CREAMY[1])
        beam(m, (x, high, rear-.12), (x, high, front+.12), .1, .09, CREAMY[1], .2, "lengthwise")
    for z in (rear, front):
        beam(m, (-w/2-.12, high+.02, z), (w/2+.12, high+.02, z), .1, .09, CREAMY[1], .8, "board")
    # The seat, and a back of crossed laths.
    k = len(m.points)
    planks(m, .47, .04, lambda v: w/2+.02, .29, 4, (HONEY, "c98a50", "d6985a", "cd9150"))
    for i in range(k, len(m.points)):
        m.points[i] = add(m.points[i], (0, 0, .05))
    for x in (-.8, 0, .8):
        beam(m, (x, -.05, .24), (x, .43, .24), .1, .1, CREAMY[1], x)
        beam(m, (x, -.08, .24), (x, .08, .24), .14, .14, CREAMY[1], x+.3)
    beam(m, (-w/2, .38, .28), (w/2, .38, .28), .09, .035, CREAMY[2], .3, "board")
    for y in (.56, 1.12, high-.08):
        beam(m, (-w/2, y, rear), (w/2, y, rear), .06, .05, CREAMY[1], y, "board")
    low, top = .57, high-.1
    for s in (-1, 1):
        n = 13
        for i in range(-3, n):
            # Laths at a slant, cut off at both ends of the frame.
            x0 = -w/2+w*i/n*1.0
            pts = []
            run = .72
            a, b = (x0, low), (x0+run, top)
            t0 = max(0, (-w/2+.04-a[0])/run)
            t1 = min(1, (w/2-.04-a[0])/run)
            if t1-t0 < .08:
                continue
            lo, hi = ((s*(a[0]+run*t), low+(top-low)*t, rear+.012*s) for t in (t0, t1))
            beam(m, lo, hi, .035, .014, CREAMY[(i+s) % 4], .1*i, "upright")
    # Two cushions, and a climbing plant on one post.
    for x, c, tilt in ((-.72, ROSE, .1), (.78, SAGE, -.14)):
        cushion(m, (x, .64, rear+.17), (.4, .13, .36), c, spin(X, 1.25), spin(Y, tilt), seed=3, button=CREAM)
    climber(m, [(w/2+.06, 0, front+.03), (w/2+.09, .5, front-.02), (w/2+.02, 1.0, front+.07), (w/2+.08, 1.5, front), (w/2-.1, 1.78, front+.08), (w/2-.6, 1.8, front+.07)],
            40, (CREAM, "f0c9c4"), .055)
    for x, z in ((-w/2-.1, rear), (w/2+.12, rear-.05)):
        stone(m, (x, .02, z), (.1, .055, .08), x*7, 220, moss=.5)
    grass(m, ((-w/2-.1, .5), (-.4, rear-.05), (.6, rear-.05), (w/2+.14, .2), (-w/2+.1, front+.1)), .18)
    save(m, "covered_bench")

    m = Relief()
    lift = lambda t: .0
    # A roof with its ridge along the bench.
    half, long = (front-rear)/2+.3, w+.5
    turned_roof(m, half, long, high+.02, high+.55, TEAL_SHINGLES, 5, 14, (front+rear)/2, edge=CREAMY[0], under=CREAMY[1])
    for s in (-1, 1):
        # The gable ends, with a cut-out heart.
        part = Relief()
        part.slab([(-.46, .02), (.46, .02), (0, .46)], -.02, .02, CREAMY[2], .012, closed=True)
        heart(part, (0, .19, .021), .075, "6d5a45")
        heart(part, (0, .19, -.021), .075, "6d5a45", -1)
        put(m, part, (s*w/2, high+.02, (front+rear)/2), spin(Y, s*pi/2))
    save(m, "covered_bench_roof")


def turned_roof(m, half, long, eave, ridge, colors, rows, count, z, **more):
    """gable_roof with its ridge along X."""
    part = Relief()
    gable_roof(part, half, long, eave, ridge, colors, rows, count, **more)
    quarter(part)
    put(m, part, (0, 0, z), spin(Y, pi/2))


def quarter(m):
    """Turns the grain along with a part that will be turned by a quarter."""
    ways = {MARKINGS["board"]: MARKINGS["lengthwise"], MARKINGS["lengthwise"]: MARKINGS["board"]}
    for i, (kind, seed) in m.regions.items():
        m.regions[i] = (ways.get(kind, kind), seed)


def heart(m, at, r, color, way=1):
    first = len(m.points)
    x, y, z = at
    m.plane((x, y, z), mul(X, way), Y)
    pts = []
    for i in range(20):
        t = tau*i/20
        pts.append((r*sin(t)**3, r*(.81*cos(t)-.31*cos(2*t)-.12*cos(3*t)-.06*cos(4*t))))
    m.slab(pts[::-1], -.002, .006, color, .004)
    plainly(m, first)
    m.plane()


def climber(m, path, leaves, colors, size, seed=0, blooms=True):
    """A stem that winds along a path, with leaves and flowers in turn."""
    line = bend(path, 6)
    rod(m, line, .014, "7a6a42", 7, curve=False)
    for i in range(leaves):
        t = (i+.5)/leaves*(len(line)-1)
        k = int(t)
        p = add(mul(line[k], 1-t+k), mul(line[min(k+1, len(line)-1)], t-k))
        a = i*2.4+seed
        out = unit((cos(a), .35+.3*sin(i*1.7), sin(a)))
        leafy(m, p, out, .13, 4, ("6f9345", "7f9f4e", "5f8540", "86a856"), i)
        if blooms and i % 3 == 1:
            bloom(m, add(p, mul(out, .07)), out, size*(1+.2*sin(i*3)), colors[i//3 % len(colors)])


# --- Pergola -------------------------------------------------------------------------------

def pergola():
    m = Relief()
    w, d, high = 4.1, 2.5, 1.95
    for x in (-w/2, 0, w/2):
        for z in (-d/2, d/2):
            stone(m, (x, .02, z), (.17, .09, .17), 7*x+z, 300, ("b5aea3", "c6bda9", "9d9a96"), moss=.4, square=.8, rough=.04)
            beam(m, (x, .05, z), (x, high, z), .12, .12, CREAMY[int(x+z) % 4], x+z)
            beam(m, (x, .08, z), (x, .24, z), .16, .16, CREAMY[1], x)
            for s in (-1, 1):
                if abs(x+s*.4) < w/2:
                    brace(m, (x, high-.38, z), (x+s*.36, high-.02, z), .06, CREAMY[2])
    # Crossed laths fill the lower part of the two short sides.
    for s in (-1, 1):
        x = s*w/2
        for y in (.3, .95):
            beam(m, (x, y, -d/2), (x, y, d/2), .06, .05, CREAMY[1], y, "lengthwise")
        for way in (-1, 1):
            for i in range(-1, 9):
                z0 = -d/2+.06+(d-.12)*i/9
                a, b = (z0, .32), (z0+.62, .93)
                t0, t1 = max(0, (-d/2+.05-a[0])/.62), min(1, (d/2-.05-a[0])/.62)
                if t1-t0 < .1:
                    continue
                lo, hi = ((x+.012*way, .32+.61*t, way*(a[0]+.62*t)) for t in (t0, t1))
                beam(m, lo, hi, .032, .014, CREAMY[(i+way) % 4], .1*i, "upright", face=X)
    for x, z in ((-w/2-.12, d/2), (w/2+.14, -d/2+.1), (.1, d/2+.12)):
        grass(m, ((x, z),), .2)
    save(m, "pergola")

    m = Relief()
    for z in (-d/2, d/2):
        for s in (-1, 1):
            beam(m, (-w/2-.34, high+.03, z+s*.075), (w/2+.34, high+.03, z+s*.075), .15, .045, CREAMY[(1+s) % 4], .3+s, "board")
    for i in range(9):
        x = -w/2-.08+(w+.16)*i/8
        m.plane((x, high+.16, 0), LEFT if False else (0, 0, -1), Y)
        r = d/2+.36
        # Each rafter ends in a curl.
        ends = [(-r, .05), (-r+.05, -.005), (-r+.16, -.05), (r-.16, -.05), (r-.05, -.005), (r, .05), (r-.02, .075), (0, .08), (-r+.02, .075)]
        first = len(m.points)
        m.slab(ends, -.024, .024, CREAMY[i % 4], .008, closed=True)
        m.mark("lengthwise", first, .13*i)
        m.plane()
    for i in range(5):
        z = -d/2+.15+(d-.3)*i/4
        beam(m, (-w/2-.2, high+.255, z), (w/2+.2, high+.255, z), .03, .05, CREAMY[(i+2) % 4], .2*i, "board")
    save(m, "pergola_roof")

    # Two roses climb it. One model is in leaf, the other in bloom, and in winter only the stems are left.
    paths = []
    for sx, sz in ((-1, 1), (1, -1)):
        x, z = sx*w/2, sz*d/2
        paths.append([(x+.1*sx, 0, z+.1*sz), (x+.09*sx, .5, z-.02), (x-.02, 1.0, z+.1*sz), (x+.09*sx, 1.5, z), (x, 2.0, z+.1*sz), (x-.4*sx, 2.25, z-.1*sz),
                      (x-1.1*sx, 2.27, z-.35*sz), (x-1.8*sx, 2.25, z-.2*sz), (x-2.6*sx, 2.26, z-.5*sz)])
        paths.append([(x+.05*sx, 1.4, z+.05*sz), (x+.05*sx, 1.95, z-.3*sz), (x-.1*sx, 2.24, z-.8*sz), (x-.35*sx, 2.27, z-1.5*sz), (x-.8*sx, 2.25, z-2.0*sz)])
    for name in ("stems", "leaves", "roses"):
        m = Relief()
        for k, path in enumerate(paths):
            line = bend(path, 6)
            if name == "stems":
                rod(m, line, .026, "7d6446", 8, end=.005, curve=False)
                # Twigs, which show in winter.
                for i in range(3, len(line)-1, 2):
                    a = i*2.4+k
                    out = unit((cos(a), .25+.35*sin(i*1.7), sin(a)))
                    long = .2+.12*sin(i*2.1)
                    fork = add(line[i], mul(out, long*.5), (0, .02, 0))
                    rod(m, [line[i], fork, add(line[i], mul(out, long), (.03*sin(i), .05, .03*cos(i)))], .011, "86694a", 5, end=.003)
                    rod(m, [fork, add(fork, mul(unit((cos(a+.9), .5, sin(a+.9))), long*.4))], .007, "8d7050", 5, end=.002)
                continue
            count = 58 if k % 2 == 0 else 40
            for i in range(count):
                t = (.06+.94*(i+.5)/count)*(len(line)-1)
                j = int(t)
                p = add(mul(line[j], 1-t+j), mul(line[min(j+1, len(line)-1)], t-j))
                a = i*2.4+k
                out = unit((cos(a), .2+.5*(p[1] > 2)+.3*sin(i*1.7), sin(a)))
                root = add(p, mul(out, .05+.03*sin(i*5)))
                if name == "leaves":
                    leafy(m, root, out, .19, 9, ("5f8540", "6f9345", "7f9f4e", "557a3a"), i)
                elif i % 2:
                    rose(m, add(root, mul(out, .06)), out, .062+.014*sin(i*3), ("d9646a", "e58a86", "c94f5c", "f0aaa0")[i//2 % 4])
        save(m, "pergola_"+name)


def rose(m, at, facing, r, color):
    """A full rose in few points: three rings of petals around a bud."""
    from kit.plants import petals
    petals(m, at, facing, r, 6, color, wide=.75, cup=.2, rows=3, columns=3)
    petals(m, add(at, mul(facing, r*.16)), facing, r*.74, 5, color, wide=.8, cup=.55, start=.4, rows=3, columns=3)
    ball(m, add(at, mul(facing, r*.3)), (r*.34, r*.34, r*.34), color, 8)


# --- Gazebo --------------------------------------------------------------------------------

def gazebo():
    m = Relief()
    r, high, y = 2.0, 1.98, .16
    corner = lambda i, k=r: (k*cos(pi/8+i*pi/4), k*sin(pi/8+i*pi/4))
    # An eight-sided floor on a stone foot, with one wide step.
    edge = [(x, -z) for x, z in (corner(i, r+.14) for i in range(8))]
    reach = lambda v: min(r+.14, (r+.14)*cos(pi/8)) if abs(v) <= (r+.14)*sin(pi/8) else (r+.14)*(cos(pi/8)-(abs(v)-(r+.14)*sin(pi/8))/(r+.14))
    planks(m, y, .05, lambda v: max(.3, reach(v)), (r+.14)*cos(pi/8), 15, FLOOR)
    for i in range(8):
        a, b = corner(i, r+.06), corner(i+1, r+.06)
        for j in range(4):
            t = (j+.5)/4
            x, z = a[0]*(1-t)+b[0]*t, a[1]*(1-t)+b[1]*t
            part = Relief()
            stone(part, O, (.2, .12, .11), i*4+j, 170, ("b5aea3", "c6bda9", "a59f98", "cfc4ae"), moss=.3, square=.8, rough=.05)
            put(m, part, (x, .0, z), spin(Y, atan2(-(b[1]-a[1]), b[0]-a[0])))
    k = len(m.points)
    planks(m, .09, .05, lambda v: .62, .19, 2, FLOOR)
    for i in range(k, len(m.points)):
        m.points[i] = add(m.points[i], (0, 0, (r+.14)*cos(pi/8)+.17))
    m.block(0, -.02, 1.16, .12, (r+.14)*cos(pi/8)+.02, (r+.14)*cos(pi/8)+.32, "5b4131", .02, closed=True)
    for i in range(8):
        x, z = corner(i)
        turned(m, (x, y, z), (x, high, z), .085, CREAMY[i % 4], [(0, 1.1, .7), (.03, 1.15, .95), (.09, 1.1, 1), (.11, .7, .94), (.15, .8, 1), (.4, .74, 1), (.46, .9, 1.04), (.49, .62, .95),
                (.52, .76, 1), (.88, .7, 1), (.91, .92, 1.05), (.94, .66, .95), (.97, 1.05, 1.04), (1, 1.1, 1)], .1*i, 14)
        x2, z2 = corner(i+1)
        beam(m, (x, high, z), (x2, high, z2), .13, .1, CREAMY[(i+1) % 4], .2*i, "board", face=(cos(pi/4+i*pi/4), 0, sin(pi/4+i*pi/4)))
        out = (cos(pi/4+i*pi/4), 0, sin(pi/4+i*pi/4))
        for s, (p, q) in ((1, ((x, z), (x2, z2))), (-1, ((x2, z2), (x, z)))):
            # Fretwork under the eaves: a strut and a ball.
            t = .2
            brace(m, (p[0], high-.36, p[1]), (p[0]*(1-t)+q[0]*t, high-.05, p[1]*(1-t)+q[1]*t), .055, CREAMY[2], face=out)
        if i == 1:
            continue  # The way in.
        for h, t in ((y+.66, .07), (y+.12, .05)):
            beam(m, (x, h, z), (x2, h, z2), t, .06, CREAMY[(i+2) % 4], .3*i, "board", face=out)
        for j in range(1, 8):
            t = j/8
            px, pz = x*(1-t)+x2*t, z*(1-t)+z2*t
            turned(m, (px, y+.12, pz), (px, y+.65, pz), .022, CREAMY[(i+j) % 4], [(0, .8, .8), (.2, .6, 1), (.5, 1.2, 1.05), (.8, .6, 1), (1, .8, .95)], .1, 8)
    # Benches along four of the sides.
    for i in (2, 4, 5, 7):
        a = pi/4+i*pi/4
        part = Relief()
        planks(part, .47, .045, lambda v: .56-.2*(v+.0), .19, 3, (HONEY, "c98a50", "d6985a"))
        for x in (-.4, .4):
            beam(part, (x, .02, 0), (x, .43, 0), .06, .24, CREAMY[1], x)
        cushion(part, (0, .5, 0), (.5, .075, .34), (ROSE, SAGE, MUSTARD, "8fb3bd")[(2, 4, 5, 7).index(i)], seed=i, button=CREAM)
        put(m, part, ((r*cos(pi/8)-.27)*cos(a), y-.02, (r*cos(pi/8)-.27)*sin(a)), spin(Y, -a+pi/2))
    for i in (0, 3, 5, 6):
        x, z = corner(i, r+.32)
        grass(m, ((x, z),), .2)
    save(m, "gazebo")

    m = Relief()
    over = r+.34
    top, neck = high+1.05, .16
    for i in range(8):
        a, b = corner(i, over), corner(i+1, over)
        c, d = corner(i, neck), corner(i+1, neck)
        eave = [(b[0], high+.02, b[1]), (a[0], high+.02, a[1])]
        head = [(d[0], top, d[1]), (c[0], top, c[1])]
        m.tiles(eave, head, 9, 6, TEAL_SHINGLES, .018)
        hip_boards(m, eave, head, 7, CREAMY)
        # A cap over each hip, and a trim along the eaves.
        p, q = (a[0], high+.05, a[1]), (c[0], top+.03, c[1])
        beam(m, p, q, .07, .045, "5b8d83", .2*i, "board", face=unit((a[0], over*.9, a[1])))
        beam(m, eave[0], eave[1], .08, .035, CREAMY[i % 4], .1*i, "board", face=(cos(pi/4+i*pi/4), 0, sin(pi/4+i*pi/4)))
    first = len(m.points)
    m.profile((0, top-.02, 0), [(0, .24, .8), (.03, .25, 1), (.07, .16, .95), (.12, .1, 1), (.17, .13, 1.05), (.25, .15, 1.08), (.33, .11, 1), (.4, .045, 1), (.5, .02, 1.05), (.56, .004, 1.1)], BRASS, 22)
    plainly(m, first)
    save(m, "gazebo_roof")


def hip_boards(m, eave, head, count, colors, thick=.028):
    """Boards below one side of a hipped roof, narrower towards the top."""
    slope = unit(cross(sub(eave[1], eave[0]), sub(head[0], eave[0])))
    if slope[1] < 0:
        slope = mul(slope, -1)
    wide = hypot(*sub(mul(add(*head), .5), mul(add(*eave), .5)))/count-.006
    for i in range(count):
        t = (i+.5)/count
        p, q = (add(mul(eave[k], 1-t), mul(head[k], t), mul(slope, -thick)) for k in (0, 1))
        beam(m, p, q, wide, thick, colors[i % len(colors)], .17*i, "board", face=slope)


# --- Greenhouse ----------------------------------------------------------------------------

def greenhouse():
    m = Relief()
    w, d, sill, high, ridge = 4.2, 2.6, .52, 1.72, 2.55
    # A brick-high wall of dressed stone, open where the door is.
    def low_wall(a, b, seed):
        long = hypot(b[0]-a[0], b[1]-a[1])
        way = atan2(-(b[1]-a[1]), b[0]-a[0])
        for row in range(3):
            n = max(1, round(long/.38))
            for i in range(n):
                t = (i+.5+(.25 if row % 2 else -.0))/n
                if t > 1:
                    continue
                part = Relief()
                stone(part, O, (long/n/2+.012, .098, .1), seed*31+row*9+i, 130, ("b5aea3", "c6bda9", "a59f98", "cfc4ae", "ada593"), moss=.22, square=.86, rough=.04)
                put(m, part, (a[0]*(1-t)+b[0]*t, .07+.17*row, a[1]*(1-t)+b[1]*t), spin(Y, way))
    x0, z0 = w/2, d/2
    for i, (a, b) in enumerate((((-x0, -z0), (x0, -z0)), ((-x0, z0), (-.52, z0)), ((.52, z0), (x0, z0)), ((-x0, -z0+.1), (-x0, z0-.1)), ((x0, -z0+.1), (x0, z0-.1)))):
        low_wall(a, b, i+1)
        long = hypot(b[0]-a[0], b[1]-a[1])
        face = Y
        beam(m, (a[0], sill+.035, a[1]), (b[0], sill+.035, b[1]), .2, .05, CREAMY[1], .2*i, "board" if a[1] == b[1] else "lengthwise", face=(0, 0, 1) if False else X if a[1] != b[1] else (0, 1e-4, 1))
    bars(m, w, d, sill, high)
    # A gravelly floor of clay tiles.
    first = len(m.points)
    m.block(0, -.03, w-.1, .16, -d/2+.05, d/2-.05, "8b5a42", .02, closed=True)
    for i in range(11):
        for j in range(7):
            x, z = -w/2+.2+(w-.4)*(i+.5)/11, -d/2+.14+(d-.28)*(j+.5)/7
            m.plane((x, .045, z), X, BACK)
            m.slab([(-.165, -.16), (.165, -.16), (.165, .16), (-.165, .16)], 0, .022, ("c98d6c", "bd8060", "d69c78", "c48565", "b57a5c")[(i*7+j*3) % 5], .012)
    m.plane()
    plainly(m, first)
    # A long shelf along the back and a lower one at the side.
    k = len(m.points)
    planks(m, .74, .045, lambda v: w/2-.12, .26, 4, (HONEY, "c98a50", "d6985a", "cd9150"))
    for i in range(k, len(m.points)):
        m.points[i] = add(m.points[i], (0, 0, -d/2+.38))
    for x in (-w/2+.25, -.65, .65, w/2-.25):
        for z in (.2, .58):
            beam(m, (x, .06, -d/2+z), (x, .7, -d/2+z), .055, .055, OAK, x)
        beam(m, (x, .3, -d/2+.2), (x, .3, -d/2+.58), .05, .04, OAK, .4, "lengthwise")
    board(m, 0, .33, w-.4, .03, -d/2+.18, -d/2+.58, FLOOR[1], .4)
    for i, x in enumerate((-1.6, -1.25, -.9, 1.1, 1.5)):
        r = .1+.02*(i % 2)
        pot(m, (x, .345, -d/2+.36), Y, r, r*1.8, (CLAY, "d08a62", "b96c48")[i % 3], earth=i % 2 == 0)
        if i % 2 == 0:
            tuft(m, (x, .345+r*1.5, -d/2+.36), .12, .16, 8, .03, start=i)
    tray_of_seedlings(m, (-.2, .345, -d/2+.36), 4)
    tray_of_seedlings(m, (.3, .345, -d/2+.36), 4, 2)
    # A citrus tree in a tub and a watering can by the door.
    tub(m, (w/2-.42, .05, .55), .2, .3)
    rod(m, [(w/2-.42, .3, .55), (w/2-.4, .7, .56), (w/2-.43, 1.0, .54)], .022, "8a6a48", 8)
    for i in range(34):
        a, b = i*2.4, 1-2*(i+.5)/34
        q = (w/2-.42+.27*cos(a)*sqrt1(b), 1.18+.26*b, .55+.27*sin(a)*sqrt1(b))
        leafy(m, q, (cos(a)*sqrt1(b), b+.3, sin(a)*sqrt1(b)), .13, 6, ("4f7a3c", "5f8a45", "6f9a50"), i)
        if i % 6 == 2:
            ball(m, add(q, (.03*cos(a), -.03, .03*sin(a))), (.045, .05, .045), "f2b53c", 12)
    for x, z in ((-w/2-.18, .6), (-w/2-.18, -.4), (w/2+.18, 0), (.9, d/2+.17), (-1.2, d/2+.18), (.4, -d/2-.18)):
        grass(m, ((x, z),), .19)
    save(m, "greenhouse")

    m = Relief()
    for s in (-1, 1):
        for i in range(7):
            x = -w/2+w*i/6
            beam(m, (x, high, s*(d/2+.02)), (x, ridge, 0), .05, .05, CREAMY[i % 4], .1*i, None, face=X)
        t = .5
        beam(m, (-w/2, high+(ridge-high)*t+.012, s*d/2*(1-t)), (w/2, high+(ridge-high)*t+.012, s*d/2*(1-t)), .035, .03, CREAMY[2], .3, "board")
        beam(m, (-w/2-.05, high-.01, s*(d/2+.05)), (w/2+.05, high-.01, s*(d/2+.05)), .09, .05, CREAMY[1], .6, "board")
    beam(m, (-w/2-.06, ridge+.03, 0), (w/2+.06, ridge+.03, 0), .09, .1, CREAMY[0], .4, "board")
    for i in range(9):
        # Iron cresting along the ridge.
        x = -w/2+.1+(w-.2)*i/8
        ball(m, (x, ridge+.15, 0), (.016, .05, .016), SAGE, 8)
        if i < 8:
            rod(m, [(x, ridge+.09, 0), (x+(w-.2)/16, ridge+.17, 0), (x+(w-.2)/8, ridge+.09, 0)], .009, SAGE)
    for s in (-1, 1):
        # Uprights in the gable ends.
        for t in (-.5, 0, .5):
            beam(m, (s*w/2, high, t*d/2), (s*w/2, high+(ridge-high)*(1-abs(t)), t*d/2), .04, .04, CREAMY[1], t, face=X)
        ball(m, (s*(w/2+.02), ridge+.08, 0), (.05, .03, .05), BRASS, 14)
        ball(m, (s*(w/2+.02), ridge+.15, 0), (.038, .065, .038), BRASS, 14)
    save(m, "greenhouse_roof")


def clean_all(m):
    from kit.marks import clean
    clean(m)


def sqrt1(b):
    return max(0, 1-b*b)**.5


def bars(m, w, d, sill, high):
    """The upright bars of the greenhouse, its corner posts and the top rail."""
    for x in (-w/2, w/2):
        for z in (-d/2, d/2):
            beam(m, (x, sill, z), (x, high+.02, z), .09, .09, CREAMY[0], x+z)
        for j in range(1, 5):
            z = -d/2+d*j/5
            beam(m, (x, sill, z), (x, high, z), .04, .045, CREAMY[j % 4], .1*j, face=X)
        beam(m, (x, high, -d/2), (x, high, d/2), .07, .07, CREAMY[1], .3, "lengthwise")
        beam(m, (x, 1.18, -d/2), (x, 1.18, d/2), .03, .035, CREAMY[2], .5, "lengthwise")
    for z in (-d/2, d/2):
        for i in range(1, 8):
            x = -w/2+w*i/8
            if z > 0 and abs(x) < .5:
                continue
            beam(m, (x, sill, z), (x, high, z), .04, .045, CREAMY[i % 4], .1*i)
        beam(m, (-w/2, high, z), (w/2, high, z), .07, .07, CREAMY[1], .7, "board")
        for a, b in ((-w/2, w/2),) if z < 0 else ((-w/2, -.52), (.52, w/2)):
            beam(m, (a, 1.18, z), (b, 1.18, z), .03, .035, CREAMY[2], .5, "board")
    for s in (-1, 1):
        beam(m, (s*.52, 0, d/2), (s*.52, high, d/2), .08, .09, CREAMY[0], s)
    # The door stands open against the wall outside.
    m.plane((-.56, 0, d/2+.1), (-1, 0, .0), Y)
    m.plane((-1.02, 0, d/2+.13), X, Y)
    for x in (-.4, .4):
        board(m, x, .86, .08, 1.6, -.02, .02, SAGE, .2+x, "upright", .01)
    for y, h in ((.12, .12), (.62, .1), (1.14, .04), (1.62, .1)):
        board(m, 0, y, .84, h, -.018, .022, SAGE, y, "board", .01)
    board(m, 0, .36, .74, .42, -.012, .012, SAGE, .6, "upright", .01)
    ball(m, (-.65, .86, d/2+.17), (.025, .025, .025), BRASS, 10)
    m.plane()


def tub(m, at, r, h):
    """A round wooden tub with two hoops."""
    first = len(m.points)
    n = 14
    for i in range(n):
        a, b = tau*i/n, tau*(i+1)/n-.02
        x, y, z = at
        outer = lambda t, k: (x+r*k*cos(t), z+r*k*sin(t))
        lo = [m.point((outer(t, .9)[0], y, outer(t, .9)[1]), _tint(BOARDS, i)) for t in (a, (a+b)/2, b)]
        hi = [m.point((outer(t, 1.05)[0], y+h, outer(t, 1.05)[1]), _tint(BOARDS, i)) for t in (a, (a+b)/2, b)]
        inn = [m.point((outer(t, .95)[0], y+h, outer(t, .95)[1]), _tint(BOARDS, i)) for t in (a, (a+b)/2, b)]
        for p, q in ((lo, hi), (hi, inn)):
            for k in range(2):
                m.faces += [(p[k+1], p[k], q[k]), (p[k+1], q[k], q[k+1])]
    for y in (.18, .75):
        collar(m, (at[0], at[1]+h*y, at[2]), r*(.9+.15*y)+.008, .03, IRON, Y, 28)
    m.profile((at[0], at[1]+h*.86, at[2]), [(0, r*1.0, .8), (.015, r*.5, 1), (.02, .005, 1)], EARTH, 20)
    plainly(m, first)


# --- Beach hut -----------------------------------------------------------------------------

def beach_hut():
    m = Relief()
    w, d, y, high, ridge = 2.3, 1.9, .3, 2.0, 2.85
    zc = -.25
    front, rear = zc+d/2, zc-d/2
    for x in (-w/2+.1, w/2-.1):
        for z in (rear+.1, zc, front-.1):
            turned(m, (x, -.15, z), (x, y-.03, z), .075, "8d7a64", STOUT, x+z, 12)
    k = len(m.points)
    planks(m, y, .05, lambda v: w/2+.06, d/2+.16, 10, ("cbb893", "bda983", "d6c5a0", "c4b08a"))
    for i in range(k, len(m.points)):
        m.points[i] = add(m.points[i], (0, 0, zc+.1))
    stripes = (CREAMY[0], "8fb3bd", CREAMY[2], "86aab6")
    wall(m, (0, 0, rear), LEFT, w, y-.04, high, 12, stripes, thick=.04)
    for s, u in ((1, BACK), (-1, Z)):
        wall(m, (s*w/2, 0, zc), u, d, y-.04, high, 10, stripes, holes=((-.3, .3, 1.15, 1.6),), thick=.04, seed=s+1)
        frame(m, (s*w/2, 0, zc), u, 0, 1.375, .64, .47, CREAMY[0], 1, 1)
    for x in (-w/2, w/2):
        for z in (rear, front):
            beam(m, (x, y-.04, z), (x, high, z), .1, .1, CREAMY[0], x+z)
    for s in (-1, 1):
        wall(m, (s*(w/2-.22), 0, front), X, .42, y-.04, high, 2, stripes, thick=.04, seed=1+s)
        beam(m, (s*.7, y, front), (s*.7, high, front), .08, .1, CREAMY[0], s)
        # Doors that stand open against the front.
        part = Relief()
        for i in range(4):
            board(part, -.225+.15*i, .84, .145, 1.58, -.02, .02, ("8fb3bd", "86aab6")[i % 2], .2*i, "upright", .008)
        for yy in (.3, 1.35):
            board(part, 0, yy, .6, .1, .02, .042, CREAMY[1], yy, "board", .008)
        beam(part, (-.26*s, .37, .032), (.26*s, 1.28, .032), .08, .02, CREAMY[1], .5, "board")
        for yy in (.3, 1.35):
            # Iron straps on the side of the opening.
            board(part, -s*.2, yy, .26, .036, .042, .054, IRON, .2, "board", .004)
            rod(part, [(-s*.325, yy-.045, .035), (-s*.325, yy+.045, .035)], .018, IRON, 8)
        put(m, part, (s*1.02, y+.02, front+.09), spin(Y, -s*.22))
    beam(m, (-w/2, high, front), (w/2, high, front), .1, .1, CREAMY[0], .3, "board")
    beam(m, (-w/2, high, rear), (w/2, high, rear), .1, .1, CREAMY[0], .6, "board")
    # Two steps down, wide enough to sit on.
    for i, (yy, z, dd) in enumerate(((.16, front+.42, .17),)):
        k = len(m.points)
        planks(m, yy, .05, lambda v: .75, dd, 2, ("cbb893", "bda983"))
        for j in range(k, len(m.points)):
            m.points[j] = add(m.points[j], (0, 0, z))
        for x in (-.6, .6):
            beam(m, (x, -.1, z), (x, yy-.05, z), .1, .22, "8d7a64", x)
    # Inside: a shelf with a towel, a bucket, a net and a paddle.
    board(m, 0, 1.05, w-.3, .035, rear+.03, rear+.3, "cbb893", .4)
    for x in (-.8, .8):
        beam(m, (x, .8, rear+.04), (x, 1.02, rear+.26), .045, .045, CREAMY[1], .2, face=X)
    first = len(m.points)
    for i, c in enumerate(("e58a78", CREAM, "8fb3bd")):
        m.block(-.62, 1.105+.075*i, .34, .07, rear+.06, rear+.27, c, .03, closed=True)
    m.profile((.35, 1.07, rear+.17), [(0, .07, .7), (.02, .075, 1), (.15, .095, 1), (.16, .1, 1.1), (.155, .085, .7), (.03, .06, .5)], "e2574c", 20, caps=False)
    plainly(m, first)
    scallop(m, (.72, 1.12, rear+.17), (0, .5, 1), Y, .07, SHELLS[1])
    beam(m, (.95, y, rear+.14), (.9, 1.55, rear+.08), .035, .035, PALE_WOOD, .2)
    m.plane((.9, 1.5, rear+.09), X, Y)
    m.slab([(-.07, 0), (.07, 0), (.085, .2), (.05, .36), (-.05, .36), (-.085, .2)], -.012, .012, "e58a78", .008, closed=True)
    m.plane()
    # A life ring by the door and shells along the edge.
    first = len(m.points)
    for i in range(24):
        a, b = tau*i/24, tau*(i+1)/24
        at = lambda t: (.0+.19*cos(t), 0, 0)
    ring = [(add((-w/2-.05, 1.78, front-.35), (0, .15*sin(tau*i/24), .15*cos(tau*i/24))), .045, 1) for i in range(25)]
    m.sweep(ring, CREAM, 10, X, caps=False)
    for i in range(4):
        a = tau*i/4+.4
        part = [(add((-w/2-.05, 1.78, front-.35), (0, .15*sin(a+t), .15*cos(a+t))), .049, 1) for t in (-.22, -.1, 0, .1, .22)]
        m.sweep(part, "e2574c", 10, X)
    plainly(m, first)
    for i, x in enumerate((-1.0, -.86, .9, 1.02)):
        scallop(m, (x, y+.05, front+.18), (0, .8, 1), Y, .06, SHELLS[i % 4])
    grass(m, ((-w/2-.1, .2), (w/2+.12, -.5), (.3, rear-.1), (-.7, rear-.12), (.95, front+.5)), .22)
    save(m, "beach_hut")

    m = Relief()
    part = Relief()
    gable_roof(part, w/2+.24, d+.5, high-.04, ridge, ("b9a587", "a89478", "c5b294", "9f8c72"), 7, 9, under=CREAMY[1], edge=CREAMY[0])
    put(m, part, (0, 0, zc))
    slope = lambda x: high+(ridge-high)*(1-abs(x)/(w/2+.12))-.05
    wall(m, (0, 0, front), X, w, high+.03, slope, 12, stripes, thick=.04, seed=1)
    wall(m, (0, 0, rear), LEFT, w, high+.03, slope, 12, stripes, thick=.04)
    scallop(m, (0, high+.36, front+.04), (0, .02, 1), Y, .2, SHELLS[0])
    for s in (-1, 1):
        for i in range(5):
            t = (i+.5)/5
            scallop(m, (s*(w/2+.2)*(1-t), high-.1+(ridge-high)*t+.02, front+.3), (0, 0, 1), Y, .052, SHELLS[(i+s) % 4])
    save(m, "beach_hut_roof")


# --- Tea house -----------------------------------------------------------------------------

def tea_house():
    m = Relief()
    w, y, high = 3.5, .28, 2.02
    straw = ("d3c48c", "c9b87f", "dccf9c")
    for x in (-w/2+.12, 0, w/2-.12):
        for z in (-w/2+.12, 0, w/2-.12):
            stone(m, (x, .02, z), (.17, .13, .17), x*5+z, 220, ("9d9a96", "b5aea3", "8b8a86"), moss=.4, rough=.05)
    # A veranda of dark boards around woven mats.
    k = len(m.points)
    planks(m, y-.02, .06, lambda v: w/2, w/2, 13, ("8a5d3e", "7d5236", "966845", "855839"))
    first = len(m.points)
    size = (w-1.0)/2
    for i, (x, z, a, b) in enumerate(((-size/2, -size/2, size, size), (size/2, -size/2, size, size), (-size/2, size/2, size, size), (size/2, size/2, size, size))):
        z -= .1
        m.plane((x, y-.02, z), X, BACK)
        m.slab([(-a/2+.01, -b/2+.01), (a/2-.01, -b/2+.01), (a/2-.01, b/2-.01), (-a/2+.01, b/2-.01)], 0, .035, "4f6b4c", .008)
        for j in range(26):
            v = -b/2+.05+(b-.1)*(j+.5)/26
            half = a/2-.045
            q = [(-half, v-.0195), (half, v-.0195), (half, v+.0195), (-half, v+.0195)]
            if i in (1, 2):
                q = [(-p[1], p[0]) for p in q]
            m.slab(q, .03, .042, straw[(j+i) % 3], .006)
    m.plane()
    plainly(m, first)
    # Bamboo posts, and rails between them.
    r = w/2-.16
    for x in (-r, r):
        for z in (-r, r):
            cane(m, (x, y-.05, z), (x, high+.02, z), .07, BAMBOO, x+z, .34, 14)
            wound(m, (x, high-.12, z), Y, .072, .011, 4, "5a4032")
    cane(m, (-r-.3, high, -r), (r+.3, high, -r), .055, "c4a558", -r, .36, 12)
    for x in (-r, r):
        cane(m, (x, high+.09, -r-.3), (x, high+.09, r+.3), .055, BAMBOO, x, .36, 12)
    # Paper screens close the back, and half of each side. The paper glows from dusk on, so it is a model of its own.
    paper = Relief()
    def screen(origin, u, x, wide):
        m.plane(origin, u, Y)
        paper.plane(origin, u, Y)
        paper.slab([(x-wide/2, y+.05), (x+wide/2, y+.05), (x+wide/2, high-.1), (x-wide/2, high-.1)], -.006, .006, "f7ecd2", .004, closed=True)
        for xx in (x-wide/2, x+wide/2):
            board(m, xx, (y+high)/2, .05, high-y-.06, -.028, .028, DARK, .3, "upright", .008)
        for yy in (y+.05, high-.09):
            board(m, x, yy, wide, .05, -.026, .026, DARK, .5, "board", .008)
        board(m, x, y+.24, wide-.05, .34, -.016, .016, "7d5236", .2, "board", .008)
        for i in range(1, 4):
            board(m, x-wide/2+wide*i/4, (y+high)/2+.17, .016, high-y-.5, -.016, .016, DARK, .3, "upright", .004)
        for i in range(1, 5):
            board(m, x, y+.42+(high-y-.55)*i/5, wide, .016, -.015, .015, DARK, .3, "board", .004)
        m.plane()
    wide = (2*r-.14)/4
    for i in range(4):
        screen((0, 0, -r), LEFT, -r+.07+wide*(i+.5), wide-.01)
    for s, u in ((1, BACK), (-1, Z)):
        for i in range(2):
            x = (-1 if u == Z else 1)*(r-.07-wide*(i+.5))
            screen((s*r, 0, 0), u, x, wide-.01)
    # A low table for tea and four cushions.
    planks(m, y+.32, .045, lambda v: .42, .3, 3, (WALNUT, "7d4c32", "935c3c"))
    for x in (-.34, .34):
        for z in (-.22, .22):
            beam(m, (x, y, z), (x, y+.28, z), .055, .055, WALNUT, x)
    first = len(m.points)
    m.profile((0, y+.32, 0), [(0, .05, .7), (.02, .085, .95), (.07, .1, 1), (.11, .08, 1.05), (.125, .04, 1), (.135, .012, 1), (.15, .018, 1.1), (.16, .004, 1.1)], "5f7f76", 22)
    rod(m, [(-.09, y+.38, 0), (-.13, y+.41, 0), (-.155, y+.45, 0)], .014, "5f7f76")
    rod(m, [(-.05, y+.44, 0), (-.03, y+.53, 0), (.03, y+.53, 0), (.05, y+.44, 0)], .008, BAMBOO)
    plainly(m, first)
    for i, (x, z, c) in enumerate(((0, .66, "a9474a"), (0, -.66, "55708a"), (-.74, 0, "6f8a5c"), (.74, 0, "c7923f"))):
        cushion(m, (x, y+.055, z), (.46, .09, .46), c, seed=i, button=CREAM)
        cup(m, (x*.36, y+.32, z*.3), .03, ("e9dcc2", "9fb5a2")[i % 2])
    # A step stone, a lantern of paper and some bamboo beside it.
    stone(m, (0, .03, w/2+.22), (.5, .11, .2), 71, 380, ("9d9a96", "b5aea3", "8b8a86"), moss=.4, square=.5, rough=.05)
    for i in range(6):
        x, z = -w/2-.12+.05*sin(i*3), -.9+.13*i
        cane(m, (x, -.03, z), (x-.06*cos(i), 1.2+.3*sin(i*2), z+.05*sin(i)), .02, BAMBOO_GREEN, i, .24, 8)
        for j in range(3):
            tuft(m, (x-.03*cos(i), .6+.28*j, z), .16, .07, 4, .03, ("8aa650", "7a9c4b", "9cb55c"), start=i+j)
    grass(m, ((w/2+.1, .4), (w/2+.1, -.8), (.8, w/2+.1), (-1, w/2+.1), (.4, -w/2-.1)), .19)
    paper.plane()
    # Paper lanterns at the two front corners.
    for s in (-1, 1):
        x, z = s*(w/2-.1), w/2-.1
        rod(m, [(x, high+.12, z), (x, high-.16, z)], .006, "5a4032")
        first = len(m.points)
        paper.profile((x, high-.44, z), [(0, .05, .8), (.02, .09, .95), (.07, .125, 1), (.14, .135, 1.05), (.21, .125, 1), (.26, .09, .95), (.28, .05, .8)], "f3dfae", 18)
        for h in (0, .27):
            collar(m, (x, high-.44+h, z), .055, .02, DARK, Y, 14)
        plainly(m, first)
    save(m, "tea_house")
    clean_all(paper)
    save(paper, "tea_house_pane")

    m = Relief()
    # The front rail goes with the roof, or it would cross the view of who stands behind it.
    cane(m, (-r-.3, high, r), (r+.3, high, r), .055, "c4a558", r, .36, 12)
    # A hipped roof whose eaves turn up at the corners.
    over, top = w/2+.36, high+1.02
    rows = 11
    tone_of = tone
    shingle = ("6f6a58", "615c4c", "7c7663", "58543f")
    def at(side, u, v):
        # Steeper towards the top. u runs from -1 to 1 along the eave.
        k = (1-v)*over+v*.12
        yy = high+.1+(top-high-.1)*(v**1.35)+.17*(1-v)**3*abs(u)**4
        p = (u*k, yy, k)
        a = side*pi/2
        return p[0]*cos(a)+p[2]*sin(a), p[1], -p[0]*sin(a)+p[2]*cos(a)
    for side in range(4):
        for j in range(rows):
            v0, v1 = j/rows, (j+1.45)/rows
            n = max(2, round(15*(1-v0)+1))
            for i in range(n):
                u = -1+2*(i+.5)/n
                low, high_ = at(side, u, v0), at(side, u, min(1, v1))
                left, right = at(side, u-1/n, v0), at(side, u+1/n, v0)
                slope = unit(sub(low, high_))
                up = unit(cross(slope, sub(left, right)))
                if up[1] < 0:
                    up = mul(up, -1)
                m.tile(low, slope, up, hypot(*sub(left, right))/2*1.03, hypot(*sub(low, high_)), _tint(shingle, i*3+j), .017)
        # A closed ceiling, with battens below it.
        first = len(m.points)
        rings = [[m.point(add(at(side, -1+2*i/12, j/10), (0, -.035, 0)), tone_of("6b4630", .8+.12*(i % 2)+.08*sin(j*2))) for i in range(13)] for j in range(11)]
        for low, up in zip(rings, rings[1:]):
            for i in range(12):
                m.faces += [(low[i], up[i], up[i+1]), (low[i], up[i+1], low[i+1])]
        plainly(m, first)
        for j in range(8):
            v = (j+.5)/8
            a, b = at(side, -1, v), at(side, 1, v)
            pts = [add(at(side, -1+2*t/6, v), (0, -.055, 0)) for t in range(7)]
            for p, q in zip(pts, pts[1:]):
                beam(m, p, q, .145*(1 if j < 7 else .8), .02, ("8a5d3e", "7d5236", "966845")[j % 3], .2*j, None, face=(0, 1, .001))
        # Bamboo over the hips and along the eaves.
        hip = [add(at(side, 1, v/8), (0, .045, 0)) for v in range(9)]
        rod(m, hip, .045, "c4a558", 10, end=.035)
        edge = [add(at(side, -1+2*t/10, 0), (0, -.03, 0)) for t in range(11)]
        rod(m, edge, .032, BAMBOO, 9)
    ball(m, (0, top+.05, 0), (.17, .1, .17), "58543f", 20)
    ball(m, (0, top+.17, 0), (.07, .1, .07), BRASS, 16)
    save(m, "tea_house_roof")


# --- Mountain shelter ----------------------------------------------------------------------

def mountain_shelter():
    m = Relief()
    w, d, high, ridge = 4.1, 2.5, 1.66, 2.5
    tones = ("9d9a96", "b5aea3", "8f8c88", "a8a196", "c0b7a6")
    front, rear = d/2, -d/2
    def rubble(a, b, seed, top):
        long = hypot(b[0]-a[0], b[1]-a[1])
        way = atan2(-(b[1]-a[1]), b[0]-a[0])
        y = 0
        row = 0
        while y < top-.06:
            h = .125+.02*sin(row*2+seed)
            n = max(1, round(long/.52))
            shift = .5*(row % 2)
            edges = [0]+[(i+shift+.12*sin(i*3.1+row*2+seed))/n for i in range(0 if row % 2 else 1, n+1)]+[1]
            edges = sorted({min(1, max(0, e)) for e in edges})
            # The ends are full, squared stones.
            edges = [0]+[e for e in edges if .24 < e*long < long-.24]+[1]
            for i, (p, q) in enumerate(zip(edges, edges[1:])):
                if (q-p)*long < .1:
                    continue
                t = (p+q)/2
                part = Relief()
                is_end = p == 0 or q == 1
                stone(part, O, ((q-p)*long/2+.018, h+.014, .175 if is_end else .16), seed*37+row*11+i, 220 if is_end else 130, tones, moss=.25, square=.92 if is_end else .7, rough=.025 if is_end else .06)
                put(m, part, (a[0]*(1-t)+b[0]*t, y+h, a[1]*(1-t)+b[1]*t), spin(Y, way))
            y += 2*h
            row += 1
        # Fills the gaps between the stones.
        part = Relief()
        part.block(0, top/2-.02, long-.34, top-.1, -.1, .1, "7f7a72", .02, closed=True)
        plainly(part, 0)
        put(m, part, ((a[0]+b[0])/2, 0, (a[1]+b[1])/2), spin(Y, way))
    rubble((-w/2, rear), (w/2, rear), 1, high)
    rubble((-w/2, rear+.06), (-w/2, front), 2, high)
    rubble((w/2, rear+.06), (w/2, front), 3, high)
    # Flat stones for a floor.
    first = len(m.points)
    m.block(0, -.05, w-.2, .14, -d/2+.1, d/2-.14, "6f685c", .02, closed=True)
    plainly(m, first)
    for i in range(7):
        for j in range(4):
            x, z = -w/2+.42+(w-.8)*(i+.5*(j % 2)*.6)/6.3, rear+.42+.55*j
            if abs(x) > w/2-.3:
                continue
            m.plane((x, .03, z), X, BACK)
            k = len(m.points)
            big = 1+.14*sin(i*2.3+j*1.7)
            m.slab([(.31*big*cos(a*tau/9+i)*(1+.13*sin(a*3+i+j)), .29*big*sin(a*tau/9+i)*(1+.13*cos(a*2+j*2))) for a in range(9)], 0, .026+.007*sin(i*3+j), tones[(i*3+j) % 5], .02)
            plainly(m, k)
    m.plane()
    # A row of worn stones along the way in.
    x = -w/2+.2
    i = 0
    while x < w/2-.25:
        wide = min(.24+.07*sin(i*2.6), (w/2-.16-x)/2)
        stone(m, (x+wide, -.03+.008*sin(i*4), front-.1+.03*sin(i*1.9)), (wide+.012, .095, .16+.02*sin(i*3)), i+300, 200, tones, moss=.3, square=.75, rough=.04)
        x += 2*wide
        i += 1
    beam(m, (-w/2-.1, high+.02, rear), (w/2+.1, high+.02, rear), .12, .16, WALNUT, .6, "board")
    for s in (-1, 1):
        beam(m, (s*(w/2-.36), 0, front-.02), (s*(w/2-.36), high, front-.02), .17, .17, OAK, s)
        brace(m, (s*(w/2-.36), high-.5, front-.02), (s*(w/2-.85), high-.04, front-.02), .1, OAK)
    # A hearth in the corner, with a chimney breast and logs.
    hx, hz = -w/2+.68, rear+.4
    for i in range(3):
        for s in (-1, 1):
            stone(m, (hx+s*.4, .12+.2*i, hz-.02), (.13, .11, .22), i*5+s, 150, tones, square=.8, rough=.05)
    stone(m, (hx, .7, hz), (.58, .09, .29), 91, 300, tones, moss=0, square=.85, rough=.04)
    for i in range(4):
        for j in range(2):
            stone(m, (hx+(j-.5)*(.44-.05*i), .87+.19*i, hz-.12), (.24-.02*i, .105, .17), i*7+j+40, 140, tones, moss=0, square=.8, rough=.05)
    first = len(m.points)
    m.block(hx, .32, .56, .6, hz-.2, hz-.15, "3a312c", .02)
    m.block(hx, .05, .62, .04, hz-.2, hz+.3, "57504a", .02)
    plainly(m, first)
    for i, (x, y, r) in enumerate(((-.1, .12, .055), (.1, .12, .05), (0, .2, .05))):
        rod(m, [(hx+x-.03, y, hz-.12), (hx+x+.02, y, hz+.16)], r, "6d4c36", 10, curve=False)
        ball(m, (hx+x+.02, y, hz+.165), (r*.86, r*.86, .012), PALE_WOOD, 12)
    # A bench with a fleece and a folded blanket.
    k = len(m.points)
    planks(m, .47, .06, lambda v: .85, .22, 3, (OAK, "9c5f3a", "b5744a"))
    for i in range(k, len(m.points)):
        m.points[i] = add(m.points[i], (.85, 0, rear+.44))
    for x in (.18, 1.52):
        beam(m, (x, 0, rear+.44), (x, .42, rear+.44), .1, .34, OAK, x)
    from kit.cloth import cloth, pad
    pad(m, (.52, .5, rear+.44), (.3, .035, .23), "f3e8d0", r=.03, puff=.02, seed=2)
    pad(m, (1.18, .5, rear+.44), (.3, .035, .23), "b9503c", r=.03, puff=.02, seed=5)
    # Pegs with snowshoes and a lantern, split wood by the door.
    for i in range(3):
        for j in range(4-i):
            x, y = w/2-.42, .12+.17*i
            z = front-1.25+.19*j+.095*i
            rod(m, [(x-.2, y, z), (x+.2, y, z)], .088, ("7a5640", "8a6248", "966d50")[(i+j) % 3], 10, curve=False, ref=Y)
            ball(m, (x-.205, y, z), (.012, .076, .076), PALE_WOOD, 12)
    for x, z in ((-w/2-.25, .6), (w/2+.25, -.2), (w/2+.2, front+.1), (.4, rear-.24), (-1.2, rear-.22)):
        grass(m, ((x, z),), .2)
    save(m, "mountain_shelter")

    m = Relief()
    # A heavy lintel lies on the trunks. It goes with the roof, or it would cross the view.
    beam(m, (-w/2-.18, high+.04, front), (w/2+.18, high+.04, front), .2, .2, WALNUT, .3, "board")
    # Turf over boards, with stones along the eaves.
    half, long = d/2+.34, w+.5
    part = Relief()
    for s in (-1, 1):
        low = [(s*half, high+.02, long/2), (s*half, high+.02, -long/2)][::s]
        head = [(0, ridge, long/2), (0, ridge, -long/2)][::s]
        under_boards(part, low, head, 6, OAK, .05)
        for end in (-long/2, long/2):
            beam(part, (s*(half+.02), high+.03, end), (0, ridge+.03, end), .17, .06, WALNUT, .4, "board")
        beam(part, (s*(half-.0), high+.05, -long/2), (s*half, high+.05, long/2), .12, .06, WALNUT, .7, "lengthwise")
    quarter(part)
    put(m, part, O, spin(Y, pi/2))
    from kit.plants import plume, turf
    for s in (-1, 1):
        def lie(u, v, s=s):
            t = v*1.0
            return (-s*(u-.5)*(long-.1), high+.07+(ridge-high)*t+.05*sin(pi*min(1, t*1.02))**.5+(.03*sin(19*u+4*v+s)+.025*sin(31*u-7*v))*min(1, 6*v), s*(half-.03)*(1-t))
        turf(m, lie, 30, 76, high=.13, clumps=64, seed=1.3+s, fleck=.05)
        greens = ("8fb04c", "9fc056", "7a9c4b")
        for i in range(15):
            # Clusters of grass, some with flowers.
            u, v = (i*.618+.1*s) % 1, .12+.72*((i*.37+.2) % 1)
            for j in range(4 if i % 3 else 6):
                p = lie(min(.98, max(.02, u+.022*cos(j*2.4)*(j > 0))), min(.95, max(.05, v+.07*sin(j*2.4)*(j > 0))))
                p = add(p, (0, .05, 0))
                tuft(m, p, .08, .17+.06*sin(i+j), 6, .017, greens, start=i+j)
                if j % 2 and i % 2 == 0:
                    bloom(m, add(p, (.02, .15, 0)), unit((0, 1, .5*s)), .05, (CREAM, "f0c25a", "b19ac9")[i//2 % 3])
        for i in range(34):
            # Blades that hang over the eaves.
            x = (long-.2)*((i+.5)/34-.5)+.03*sin(i*5)
            root = (x, high+.17, s*(half-.01))
            for j in range(4):
                blade = .15+.06*sin(i*2.3+j)
                plume(m, root, add(root, (.05*sin(i+j*2.1), -blade*(.55+.2*(j % 2)), s*(.07+.03*j))), .016, greens[(i+j) % 3], normal=unit((0, .7, s)), distant=True)
        x, i = -long/2+.22, 0
        while x < long/2-.2:
            big = .12+.05*sin(i*2.7+s)
            stone(m, (x, high+.23, s*(half-.13-.05*(i % 2))), (big, .055+.25*(big-.1), .085+.02*sin(i)), i*3+s, 150, tones, moss=.4, square=.3, rough=.06)
            x += big*2+(.05 if i % 3 else .42)
            i += 1
    for s in (-1, 1):
        # Stone gables would be too heavy: boards close the ends.
        slope = lambda x: high+(ridge-high)*(1-abs(x)/half)-.05
        wall(m, (s*w/2, 0, 0), mul(BACK, s), d-.02, high-.04, slope, 11, ("9c6a48", "8d5e40", "a87450"), seed=s+1)
    # The chimney.
    for i in range(5):
        for j in range(2):
            stone(m, (-w/2+.68+(j-.5)*.2, 1.62+.2*i, -d/2+.3), (.13, .105, .15), 60+i*3+j, 130, tones, moss=.2, square=.8, rough=.05)
    stone(m, (-w/2+.68, 2.555, -d/2+.3), (.29, .055, .22), 88, 220, tones, moss=.2, square=.8, rough=.04)
    save(m, "mountain_shelter_roof")


if __name__ == "__main__":
    run((potting_shed, covered_bench, pergola, gazebo, greenhouse, beach_hut, tea_house, mountain_shelter))
