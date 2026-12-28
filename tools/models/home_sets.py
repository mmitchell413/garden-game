"""Build the sets for the cottage: the bath nook, baking day, what hangs from the ceiling and Zen's things.

See furniture.py for how to run it. What moves, changes with the season, glows or is wet is a model of its own:
NAME_water, NAME_foam, NAME_pane, NAME_lid, NAME_toy, the bake_ trays that stand on cooling_rack, and paper_bird.
Things that hang have their hook at the origin. hung() makes up for the shade that structures.gdshader
gives to everything near the floor.
"""
import sys
from math import acos, atan2, cos, exp, pi, sin, sqrt, tau
from pathlib import Path

import bpy  # noqa: F401  Has to come before mathutils outside Blender.
from mathutils import noise

sys.path.insert(0, str(Path(__file__).resolve().parent))
from boundaries import flower, sprig  # noqa: E402
from cottage import Relief  # noqa: E402
from decorations import ball, beam, bloom, board, flat, hoop, patch, side_on  # noqa: E402
from decorations_finds import clump, plait  # noqa: E402
from decorations_more import put, rock, spin  # noqa: E402
from furniture import (BRICK, CREAM, DARK, HONEY, LINEN, MUSTARD, OAK, PINE, ROSE, SAGE, SLATE, TEAL, WALNUT,  # noqa: E402
                       bowed, clean, grained, heart_mark, pad, piping, plainly, planks, run, shaped, span, sun_mark, tone, turned, wheat_mark)
from garden_kit import O, X, Y, Z, add, cross, finer, mul, paint, sub, unit  # noqa: E402
from gathering import WILLOW, WILLOW_DARK, log, sawn  # noqa: E402
from outings import bend, blade, sheet  # noqa: E402
from sculpted import GOLDEN, mix, smooth  # noqa: E402
from structures import ROPE, collar, save  # noqa: E402
from wildlife import plume  # noqa: E402

TONES = (HONEY, "c98a50", "d9a062", "c58448")
SOOT, IRON, COPPER = "382b2a", "57525c", "a9654c"
GLAZE, FLOUR = "f3ead6", "fbf3e2"
HERB, STRAW = ("7a9663", "8fa878", "6c8656"), "dcbf7c"
LAVENDER = ("8a78b8", "9d8cc6", "7a68a6")
HAZEL = "8a6243"


# --- Shared parts --------------------------------------------------------------------------

def hung(m, name, base=1.0):
    """The shader darkens what is near the floor, by the height in the model. Undo that for what hangs, or stands at "base"."""
    for i, (p, c) in enumerate(zip(m.points, m.colors)):
        k = (.73+.27*smooth(-.04, .32, p[1]+base))/(.73+.27*smooth(-.04, .32, p[1]))
        m.colors[i] = mul(c[:3], max(1, min(k, 1/max(max(c[:3]), .01))))
    save(m, name)


def soft(m, at, rows, color, n=36, steps=3, axis=Y, **kw):
    """Something thrown on the wheel, with a smooth curve through its rows."""
    m.profile(at, finer(rows, steps), color, n, axis=axis, ref=X if abs(axis[0]) < .8 else Y, **kw)


def lowered(part):
    """Set a part that was turned back on the floor."""
    low = min(p[1] for p in part.points)
    part.points = [(x, y-low, z) for x, y, z in part.points]
    return part


def cloth(m, path, across, half, thick, color, columns=16, place=None):
    """Thick cloth along a path. "color" gets a share along it, one across from -1 to 1, and which side it is."""
    first = len(m.points)
    across = unit(across)
    vs = [-1, -.975, -.93]+[-.86+1.72*k/(columns-1) for k in range(columns)]+[.93, .975, 1]
    rings = []
    for i, p in enumerate(path):
        way = unit(sub(path[min(i+1, len(path)-1)], path[max(i-1, 0)]))
        n = cross(across, way)
        end = .45 if i in (0, len(path)-1) else 1
        ring = []
        for side in (1, -1):
            for v in (vs if side > 0 else vs[-2:0:-1]):
                bulge = sqrt(max(0, 1-max(0, (abs(v)-.86)/.14)**2))
                q = add(p, mul(across, v*half), mul(n, side*thick/2*bulge*end))
                ring.append(m.point(place(q, i/(len(path)-1), v) if place else q, mul(color(i/(len(path)-1), v, side), .9+.12*bulge)))
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        m.strip(a, b)
    m.cap(rings[0][::-1])
    m.cap(rings[-1])
    plainly(m, first)


def banded(color, stripe, spots):
    """Woven stripes at some shares along a cloth, and a faint weave."""
    a, b = paint(color), paint(stripe)

    def shade(u, v, side):
        near = min((abs(u-s)-w for s, w in spots), default=1)
        return mul(mix(a, b, smooth(.006, -.002, near)), .97+.03*sin(34*v)*sin(90*u))
    return shade


def folded(m, at, w, d, h, color, stripe, turn=0.0, seed=0):
    """A towel folded in three, with its round fold to the front."""
    t = h/3
    y0, y1, y2 = t*.5, t*1.5, t*2.5
    zf, zb = d/2-t*.5, -d/2+t*.5
    path = [(0, y0, zb+(zf-zb)*k/9) for k in range(9)]
    path += [(0, (y0+y1)/2-.5*t*cos(a), zf+.5*t*sin(a)) for a in (pi*k/6 for k in range(7))]
    path += [(0, y1, zf-(zf-zb)*k/9) for k in range(1, 9)]
    path += [(0, (y1+y2)/2-.5*t*cos(a), zb-.5*t*sin(a)) for a in (pi*k/6 for k in range(7))]
    path += [(0, y2, zb+(zf-zb)*k/11) for k in range(1, 12)]
    part = Relief()

    def loose(p, u, v):
        return add(p, (.004*sin(9*p[2]/d+seed), .12*t*sin(4*v+seed+3*p[2]/d)*(p[1]/h), .05*t*sin(5*v+2*seed)))
    cloth(part, path, X, w/2, t*.96, banded(color, stripe, ((.93, .012), (.965, .005))), 14, loose)
    put(m, part, at, spin(Y, turn))


def lavender(m, root, tip, spike=.05, seed=0, whorls=5, r=.008):
    """A stem that ends in whorls of small buds."""
    way = unit(sub(tip, root))
    side = unit(cross(way, Z if abs(way[2]) < .8 else X))
    over = cross(side, way)
    m.cord([root, add(mul(root, .5), mul(tip, .5), (.002*sin(seed), 0, .002*cos(seed))), tip], .0022, HERB[seed % 3], 5, side)
    for k in range(whorls):
        t = k/(whorls-1)
        p = add(tip, mul(way, spike*(t-.8)))
        for j in range(5):
            a = j*tau/5+k*.7+seed
            out = add(mul(side, cos(a)), mul(over, sin(a)))
            clump(m, add(p, mul(out, r*.35)), out, unit(add(way, mul(out, .9-.5*t))), r*(1.7-.6*t), r*(.62-.2*t), LAVENDER[(j+k) % 3])


def leaf(m, root, way, size, wide=.32, color=HERB[0], up=Y, **kw):
    blade(m, root, add(root, mul(unit(way), size)), size*wide, color, up, **{"rows": 9, "columns": 6, "veins": 4, **kw})


# --- Bath nook -----------------------------------------------------------------------------

TUB = (.0, .0, -.095)
TUB_FLOOR, TUB_RIM, TUB_WATER = .17, .55, .45


def tub_at(a, y, d=0.0):
    """A place on the outside of the tub, "d" further out. It flares towards its rim."""
    k = .84+.16*smooth(-.25, 1.12, y/TUB_RIM)
    return TUB[0]+(.535*k+d)*sin(a), y, TUB[2]+(.385*k+d)*cos(a)


def barrel_tub():
    m = Relief()
    count = 30
    for i in range(count):
        a = (i+.5)*tau/count
        first = len(m.points)
        ears = abs(sin(a)) > .97
        top = TUB_RIM+(.085 if ears else .004*sin(5*i))
        rows = [(0, -.012), (.012, 0)]+[(.012+(top-.03)*k/8, 0) for k in range(1, 9)]+[(top-.008, -.002), (top, -.01)]
        rings = []
        for k, (y, inset) in enumerate(rows):
            ring = []
            for u, d in ((-1, -.003), (-.75, .004), (0, .007), (.75, .004), (1, -.003), (.96, -.036), (0, -.036), (-.96, -.036)):
                q = d+inset if d > -.01 else d-inset
                lap = 1-.35*smooth(top-.05, top, y)*(abs(u) == 1)*ears
                ring.append(m.point(tub_at(a+u*lap*pi/count*.975, y, q), paint(("b27a48", "a56f42", "bd8550")[(i*2+i//5) % 3], (.94+.1*sin(i*5.3))*(.78+.24*smooth(0, .12, y))*(1 if d > -.01 else .8))))
            rings.append(ring)
        for low, up in zip(rings, rings[1:]):
            m.strip(low, up)
        m.cap(rings[-1])
        m.cap(rings[0][::-1])
        grained(m, first, "upright", (i*.37) % 1)
    # Dark in the joints, and a floor that sits well above the ground.
    first = len(m.points)
    wall = [[m.point(tub_at(i*tau/60, y, -.02), paint("5a3a28", s)) for i in range(60)] for y, s in ((.01, .8), (.2, .9), (.4, .9), (TUB_RIM-.02, .9))]
    for a, b in zip(wall, wall[1:]):
        m.strip(a, b)
        m.strip(b, a)
    m.cap([m.point(tub_at(-i*tau/60, .03, -.02), paint("5a3a28", .7)) for i in range(60)])
    plainly(m, first)
    part = Relief()
    planks(part, TUB_FLOOR, .03, lambda v: .448*sqrt(max(.02, 1-(v/.318)**2)), .305, 5, ("a8744a", "9c6a42", "b07b4e"), .4)
    put(m, part, (TUB[0], 0, TUB[2]))
    # Withies hold the staves: two split rods to a hoop, bound where their ends lap. A dark band sits at the foot.
    first = len(m.points)
    for h, lap in ((.4, -.95), (.16, 2.4)):
        for j, dy in enumerate((-.0135, .0135)):
            hoop(m, [(tub_at(a, h+dy+.003*sin(3*a+j), .014+.003*sin(7*a+2*j)), .0145+.0012*sin(5*a+j), .93+.08*j+.05*sin(11*a)) for a in (i*tau/72 for i in range(72))], (WILLOW_DARK, WILLOW)[j], 9)
        for k in range(7):
            a = lap+.028*k*(1+.05*sin(3*k))
            q = tub_at(a, h, .017)
            out = unit((sin(a), 0, cos(a)*1.3))
            hoop(m, [(add(q, mul(out, .0225*cos(b)), (0, .034*sin(b), 0)), .0062, .95+.1*(k % 2)) for b in (i*tau/14 for i in range(14))], ROPE, 6, cross(Y, out))
    rows = [(-.017, .003, .7), (-.013, .013, .95), (.013, .014, 1.1), (.017, .004, .85)]
    rings = [[m.point(tub_at(i*tau/72, .055+y, d), paint(IRON, s)) for i in range(72)] for y, d, s in rows]
    for a, b in zip(rings, rings[1:]):
        m.strip(a, b)
    for i in range(6):
        a = i*tau/6+.4
        ball(m, tub_at(a, .055, .013), (.009, .009, .009), "8a828c", 8)
    # A rope to carry it by, through each ear.
    for s in (-1, 1):
        path = bend([tub_at(s*pi/2-.13, TUB_RIM+.035, -.05), tub_at(s*pi/2-.13, TUB_RIM+.038, .012), tub_at(s*pi/2-.09, TUB_RIM-.015, .034), tub_at(s*pi/2, TUB_RIM-.045, .041),
                     tub_at(s*pi/2+.09, TUB_RIM-.015, .034), tub_at(s*pi/2+.13, TUB_RIM+.038, .012), tub_at(s*pi/2+.13, TUB_RIM+.035, -.05)], 5)
        m.sweep([(p, .0135, .94+.1*(i % 2)) for i, p in enumerate(path)], ROPE, 9, Y)
        for e in (-.13, .13):
            q = tub_at(s*pi/2+e, TUB_RIM+.036, -.047)
            # An overhand knot: turns that cross, and a short frayed end.
            q = add(q, (-.008*s, 0, 0))
            for t, lean in ((-.006, .5), (.004, -.6), (.012, .2)):
                hoop(m, [(add(q, (-s*t+.012*lean*cos(b), .0145*cos(b), .0145*sin(b))), .0095, .92+.1*(i % 2)) for i, b in enumerate(k*tau/16 for k in range(16))], ROPE, 7, X)
            m.sweep([(q, .011, .9), (add(q, (-.022*s, -.012, 0)), .01, 1), (add(q, (-.032*s, -.034, .002)), .0125, 1.05), (add(q, (-.034*s, -.04, .002)), .006, .9)], ROPE, 9, Z)
    # A cork low at the front lets the water out.
    a = -.75
    out = unit((sin(a), .04, cos(a)*1.3))
    m.profile(tub_at(a, .105, -.004), [(0, .034, .7), (.008, .037, 1), (.016, .031, 1.05), (.018, .024, .8), (.034, .021, 1), (.038, .017, 1.05)], "a56f42", 18, out)
    m.profile(tub_at(a, .105, .012), [(0, .0215, .85), (.02, .02, 1), (.024, .016, 1.05)], "d9b484", 14, out)
    # A towel over the rim.
    a = .62
    inner, outer = [], []
    path = [tub_at(a, y, -.053-.004*sin(9*y)) for y in (.34, .37, .4, .43, .46, .49, .52)]
    path += [add(tub_at(a, TUB_RIM-.008, -.018), mul(unit((sin(a), 0, cos(a)*1.38)), -.036*cos(b)), (0, .037*sin(b)*.62, 0)) for b in (pi*k/8 for k in range(1, 8))]
    path += [tub_at(a, y, .021+.012*smooth(.5, .2, y)) for y in (.52, .49, .46, .43, .4, .37, .34, .31, .28, .25, .22)]
    across = unit(sub(tub_at(a+.05, .5), tub_at(a-.05, .5)))
    radial = cross(across, Y)

    def follow(p, u, v):
        # Keep it on the curve of the tub, and let the free end wave.
        return add(p, mul(radial, (-.018*v*v)*(1 if radial[2] > 0 else -1)+.007*sin(7*v)*smooth(.6, 1, u)), (0, .008*sin(3*v)*smooth(.8, 1, u), 0))
    cloth(m, path, across, .115, .013, banded("8fb0ae", "f3e6cc", ((.93, .012), (.88, .006), (.05, .012))), 18, follow)
    for k in range(17):
        v = -.94+1.88*k/16
        p = follow(add(path[-1], mul(across, v*.115)), 1, v)
        m.sweep([(p, .004, .95), (add(p, (.002*sin(5*k), -.016, .002)), .0042, 1), (add(p, (.003*sin(7*k), -.03, .002)), .002, 1.05)], "e6dcc2", 5, X)
    plainly(m, first)
    # A long brush lies across the corner of the rim, for backs.
    a0, a1 = pi+.95, pi-.12
    p, q = add(tub_at(a0, TUB_RIM+.014, -.018), (-.03, 0, .035)), add(tub_at(a1, TUB_RIM+.014, -.018), (.06, 0, -.012))
    part = Relief()
    long = sqrt(sum(k*k for k in sub(q, p)))
    first = len(part.points)
    flat(part, 0)
    edge = [(-.5*long+t*long, w) for t, w in ((0, .012), (.015, .034), (.07, .046), (.2, .049), (.3, .04), (.37, .024), (.45, .0165), (.7, .0145), (.9, .019), (.97, .021), (1, .012))]
    edge = finer(edge, 2)
    shaped(part, edge+[(x, -w) for x, w in edge[::-1]], 0, .02, PINE, .008, .004)
    grained(part, first, "board", .3)
    part.plane()
    first = len(part.points)
    for i in range(54):
        u, v = -.44+.0315*(i % 9)*.95, -.027+.0108*(i//9)
        x = u*long if u < -.1 else u*long
        z = v*(1 if -.42 < u < -.22 else .75)
        lean = .004*sin(3.1*i)
        part.sweep([((x, .016, z), .0056, .7), ((x+lean, .038, z*1.08), .006, .97), ((x+1.3*lean, .048+.003*sin(i), z*1.12), .0035, 1.1)], ("ecd9ae", "dcc291")[i % 2], 5, X)
    hoop(part, [((.46*long, .012+.02*sin(b), .0+.016*cos(b)), .003, 1) for b in (i*tau/14 for i in range(14))], ROPE, 5, X)
    plainly(part, first)
    way = sub(q, p)
    put(m, part, mul(add(p, q), .5), spin(Y, atan2(-way[2], way[0])))
    # The step in front: a slice of plank on three pegs.
    s = Relief()
    first = len(s.points)
    flat(s, .19)
    shaped(s, [(.165*cos(t)*(1+.03*sin(3*t)), .083*sin(t)*(1+.05*cos(2*t+1))) for t in (i*tau/44 for i in range(44))], -.032, 0, HONEY, .009, .002)
    grained(s, first, "board", .6)
    s.plane()
    for x, z in ((-.105, .045), (.105, .045), (-.105, -.045), (.105, -.045)):
        turned(s, (x*1.16, 0, z*1.12), (x, .165, z), .0175, OAK, seed=.3+x, n=12)
    put(m, s, (-.2, 0, .395), spin(Y, -.12))
    save(m, "barrel_tub")

    # Water, a single surface that ends inside the staves.
    m = Relief()
    rings = [[m.point((TUB[0]+(tub_at(b, TUB_WATER, -.034)[0]-TUB[0])*k, TUB_WATER+.0015*sin(14*k)*(1-k), TUB[2]+(tub_at(b, TUB_WATER, -.034)[2]-TUB[2])*k), paint("9cc8cc")) for b in (i*tau/60 for i in range(60))]
             for k in (.12, .24, .36, .48, .6, .72, .84, .93, 1)]
    for a, b in zip(rings, rings[1:]):
        m.strip(b, a)
    m.cap(rings[0])
    clean(m)
    save(m, "barrel_tub_water")

    m = Relief()
    for k, (x, z, rx, rz, h) in enumerate(((-.2, .12, .2, .14, .055), (.24, -.12, .2, .15, .065), (-.27, -.14, .11, .085, .04), (.3, .12, .085, .07, .032), (.03, .22, .06, .04, .02))):
        foam(m, (x, 0, z), rx, rz, h, k)
    clean(m)
    hung(m, "barrel_tub_foam", TUB_WATER)


def foam(m, at, rx, rz, h, seed):
    """A raft of foam: bubbles of all sizes that crowd each other, with thin edges that lie on the water."""
    small = min(1, sqrt(rx*rz)/.13)
    count = max(8, round(rx*rz*pi/.0019))
    apart = sqrt(rx*rz*pi/count)
    spots = []
    for i in range(count):
        d, a = sqrt((i+.5)/count)*.95, i*GOLDEN+seed
        spots.append((d*cos(a)*rx, d*sin(a)*rz, apart*(.6+.28*((i*.618+seed*.3) % 1))))
    rows, n = round(18+12*small), round(48+44*small)

    def bubble(x, z):
        """How high the highest bubble stands here, and how close to its crown that is."""
        best, crown = 0, 0
        for a, b, r in spots:
            q = ((x-a)**2+(z-b)**2)/(r*r)
            if q < 1:
                up = r*sqrt(1-q)
                if up > best:
                    best, crown = up, sqrt(1-q)
        return best, crown
    grid = []
    for i in range(1, rows+1):
        k = i/rows
        ring = []
        for j in range(n):
            a = j*tau/n
            edge = 1+.09*sin(3*a+seed)+.06*sin(5*a+2*seed)
            x, z = k*cos(a)*rx, k*sin(a)*rz
            up, crown = bubble(x, z)
            y = (h*.55*(1-k*k)+up*.8)*smooth(1.02, .86, k)-.003*(k > .97)
            c = mix(paint("8fa3c4"), paint("dedbdc"), smooth(.05, .7, crown))
            ring.append(m.point(add(at, (x*edge, y, z*edge)), mul(c, .86+.14*crown)))
        grid.append(ring)
    for a, b in zip(grid, grid[1:]):
        m.strip(a, b)
    m.cap(grid[0][::-1])


def crochet(m, at, r, colors, rounds=5):
    """Rounds of long stitches between rings of chain, with shells around the edge."""
    first = len(m.points)
    x, y, z = at
    m.profile(at, [(0, r*.13, .85), (.005, r*.13, 1), (.007, r*.06, .8), (.005, r*.02, .7)], colors[0], 16)
    for k in range(1, rounds+1):
        a0, a1 = r*(.12+.72*(k-1)/rounds), r*(.12+.72*k/rounds)
        n = 12+8*k
        tint = colors[k % len(colors)]
        for i in range(n):
            a = (i+.5*(k % 2))*tau/n
            b = a+.35/n*tau
            m.sweep([((x+q*cos(c), y+h, z+q*sin(c)), s*r*.021, t) for q, c, h, s, t in ((a0, a, .004, .8, .85), ((a0+a1)/2, (a+b)/2, .0065, 1.15, 1), (a1, b, .004, .9, .95))], tint, 5, Y)
        hoop(m, [((x+a1*cos(c), y+.0055+.0015*(-1)**i, z+a1*sin(c)), r*.018, .92+.12*(i % 2)) for i, c in enumerate(j*tau/(2*n) for j in range(2*n))], tint, 6)
    n = 20
    for i in range(n):
        a = i*tau/n
        for j in range(5):
            b = (j-2)*.42
            root = (x+r*.84*cos(a), y+.004, z+r*.84*sin(a))
            m.sweep([(root, r*.012, .85), (add(root, (r*.09*cos(a+b), .002, r*.09*sin(a+b))), r*.02, 1), (add(root, (r*.15*cos(a+b), -.001, r*.15*sin(a+b))), r*.017, 1.05)], colors[-1], 5, Y)
    plainly(m, first)


def jug_basin():
    m = Relief()
    crochet(m, O, .208, ("ecdcb8", "e3cfa6", "d9a79a"))
    y = .009
    wash = paint("6f8ea6")
    first = len(m.points)

    def ruffle(p, a, i, c):
        # The rim was pinched into eight soft waves.
        lip = smooth(.07, .1, p[1]-y)
        k = 1+.022*lip*cos(8*a)
        band = smooth(.0885, .0925, p[1]-y)
        return (p[0]*k, p[1]+.004*lip*cos(8*a), p[2]*k), mul(mix(c, wash, .85*band), 1+.025*sin(5*a+9*p[1]))
    soft(m, (0, y, 0), [(0, .07, .7), (.004, .082, .85), (.014, .085, .95), (.03, .115, .98), (.055, .148, 1), (.08, .17, 1.03), (.095, .183, 1.06), (.099, .186, 1.08), (.097, .178, 1), (.08, .162, .98), (.055, .14, .98), (.034, .112, .99), (.023, .08, 1), (.02, .045, 1), (.0195, .003, 1)],
         GLAZE, 64, 3, deform=ruffle, caps=False)
    m.cap([m.point((.07*cos(-a), y+.001, .07*sin(-a)), paint(GLAZE, .6)) for a in (i*tau/30 for i in range(30))])
    slope = finer([(.08, .162), (.055, .14), (.034, .112), (.023, .08), (.02, .045), (.0195, .003)], 6)
    # A tiny moon with three stars, painted where the water will be.
    def on(x, z):
        d = sqrt(x*x+z*z)
        for (h1, r1), (h0, r0) in zip(slope, slope[1:]):
            if r0 <= d <= r1:
                return x, y+h0+(h1-h0)*(d-r0)/(r1-r0)+.0028, z
        return x, y+.0223, z
    cx, cz = -.028, .112
    outer = [(cos(t), sin(t)) for t in (i*pi*1.3/14-pi*.65 for i in range(15))]
    grid = [[(cx+.034*(u*(1-k)+(-.454+(u+.454)*.52)*k), cz-.034*(v*(1-k)+v*.98*k)) for u, v in outer] for k in (0, .25, .5, .75, 1)]
    rows = [[m.point(add(on(x, z), (0, .0012*(0 < i < 4), 0)), paint("eebf4e", 1.05+.05*(0 < i < 4))) for x, z in row] for i, row in enumerate(grid)]
    for a, b in zip(rows, rows[1:]):
        for i in range(14):
            m.faces += [(a[i], a[i+1], b[i+1]), (a[i], b[i+1], b[i])]
    for x, z, r in ((.035, .098, .012), (.058, .122, .009), (.022, .134, .008)):
        ring = [m.point(on(x+r*k*sin(t), z+r*k*cos(t)), paint("eebf4e", 1.05)) for t, k in ((i*tau/10, 1 if i % 2 == 0 else .45) for i in range(10))]
        tip = m.point(add(on(x, z), (0, .002, 0)), paint("f6d070", 1.1))
        for i in range(10):
            m.faces.append((ring[i-1], ring[i], tip))
    # The pitcher stands at the back of the bowl.
    part = Relief()

    def spout(p, a, i, c):
        h = p[1]
        front = max(0, cos(a-pi/2))
        k = 1+.62*front**7*smooth(.185, .262, h)
        lift = .02*front**5*smooth(.2, .26, h)
        body = smooth(.236, .243, h)
        ring_ = max(smooth(.004, .001, abs(h-.158)), smooth(.004, .001, abs(h-.168)))
        return (p[0]*(1+.25*(k-1)*.2), h+lift, p[2]*k), mul(mix(c, wash, .85*max(body, ring_)), 1+.03*sin(4*a+11*h))
    soft(part, O, [(0, .046, .7), (.006, .055, .9), (.012, .054, .95), (.03, .068, .98), (.07, .083, 1), (.11, .079, 1), (.15, .057, 1), (.18, .045, 1), (.21, .046, 1.03), (.24, .058, 1.06), (.248, .061, 1.1), (.246, .054, .95), (.21, .039, .7), (.17, .037, .5), (.1, .05, .4)],
         GLAZE, 44, 3, deform=spout)
    part.sweep([(p, r, s) for p, r, s in finer_path([((0, .2, -.049), .008, .9), ((0, .226, -.075), .0125, 1), ((0, .205, -.112), .0125, 1.03), ((0, .15, -.118), .0115, 1), ((0, .1, -.098), .0105, 1), ((0, .072, -.078), .0125, .95)])], GLAZE, 12, X)
    # Bluebells down its belly.
    for s in (-1, 0, 1):
        a = pi/2+.42*s
        way = (cos(a), 0, sin(a))
        side = (-sin(a), 0, cos(a))
        r = .083
        part.cord([add(mul(way, q), (0, h, 0), mul(side, .012*sin(9*h))) for q, h in ((.0725, .034), (.081, .055), (.0845, .08), (.083, .103), (.075, .125))], .002, "6f9550", 5, side)
        for k in range(3):
            h = .112-.02*k
            e = (-1)**k
            p = add(mul(way, .0835-.003*(k == 0)), (0, h, 0), mul(side, .012*e))
            part.sweep([(p, .003, .9), (add(p, (0, -.006, 0), mul(way, .002)), .0062, 1), (add(p, (0, -.014, 0), mul(way, .003)), .0056, 1), (add(p, (0, -.018, 0), mul(way, .0035)), .0078, 1.08), (add(p, (0, -.0185, 0), mul(way, .003)), .003, .7)], ("7f8cc4", "919dd0")[k % 2], 8, side)
        plume(part, add(mul(way, .068), (0, .032, 0)), add(mul(way, .084), (0, .078, 0), mul(side, .024*(s or 1))), .006, "7da05c", normal=way, thickness=.4, distant=True)
    clean(part)
    put(m, part, (0, y+.0195, -.052), spin(Y, .5))
    clean(m, first)
    save(m, "jug_basin")


def finer_path(rows, steps=4):
    """A smooth curve through rows of (center, radius, shade)."""
    dense = finer([(*p, r, s) for p, r, s in rows], steps)
    return [((x, y, z), r, s) for x, y, z, r, s in dense]


def towel_stool():
    m = Relief()
    top = .405
    part = Relief()
    first = len(part.points)
    flat(part, top)
    shaped(part, [(.19*cos(t)*(1+.012*sin(3*t+1)), .18*sin(t)*(1+.015*cos(2*t))) for t in (i*tau/52 for i in range(52))], -.044, 0, HONEY, .013, -.004)
    grained(part, first, "board", .37)
    part.plane()
    put(m, part)
    legs = []
    for i in range(3):
        a = i*tau/3+pi/6
        foot, head = (.205*cos(a), 0, .19*sin(a)), (.115*cos(a), top-.035, .105*sin(a))
        turned(m, foot, head, .024, OAK, seed=.2+.27*i)
        legs.append((foot, head))
    # Rails between the legs, at three heights so that the holes do not meet.
    for i in range(3):
        (a, b), (c, d) = legs[i], legs[(i+1) % 3]
        t, u = .33+.07*i, .38+.07*((i+1) % 3)-.04
        p, q = add(mul(a, 1-t), mul(b, t)), add(mul(c, 1-u), mul(d, u))
        first = len(m.points)
        m.sweep([(add(mul(p, 1-k), mul(q, k)), r, s) for k, r, s in ((0, .008, .8), (.12, .0105, .95), (.5, .0145, 1.03), (.88, .0105, .95), (1, .008, .8))], WALNUT, 12, Y)
        grained(m, first, "board", .4+.2*i)
    # The wedged ends of the legs show in the seat.
    first = len(m.points)
    y = top-.003
    for i, (color, stripe) in enumerate((("8fa79a", "5f7d78"), ("ecdcbb", "b9705f"), ("c98f80", "8c4f49"))):
        folded(m, (.006*(-1)**i, y, .004*i), .262-.012*i, .206-.008*i, .056, color, stripe, (.05, -.09, .06)[i], i*2)
        y += .0555
    # Lavender, tied with a scrap of ribbon.
    knot = (.015, y+.012, .012)
    for i in range(9):
        a = -1+.25*i
        k = 1+.12*sin(4*i)
        way = (.95, 0, -.35)
        side = (.35, 0, .95)
        root = add(knot, mul(way, -.065*k), mul(side, -.006*a*2), (0, -.002+.003*(i % 3), 0))
        tip = add(knot, mul(way, .075*k), mul(side, .042*a), (0, .004*(i % 3)+.001, 0))
        lavender(m, root, tip, .05, i, 5, .0062)
    m.sweep([(add(knot, mul(unit((.95, 0, -.35)), t)), r, s) for t, r, s in ((-.009, .006, .8), (-.006, .0105, 1), (.006, .0105, 1.05), (.009, .006, .85))], ROSE, 12, Y)
    for s in (-1, 1):
        q = add(knot, (.004*s, .008, .01))
        m.sweep([(p, .0032, 1) for p in bend([q, add(q, (.018*s, .009, .014)), add(q, (.034*s, .002, .02)), add(q, (.02*s, -.004, .012)), q], 4)], ROSE, 6, Y)
        m.sweep([(q, .003, .95), (add(q, (.014*s, -.007, .022)), .0034, 1), (add(q, (.022*s, -.009, .042)), .0036, 1.05)], ROSE, 6, Y)
    plainly(m, first)
    save(m, "towel_stool")


def bee_mark(m, x, y, z, r, turn=0.0):
    """A bee from above in low relief."""
    def at(u, v):
        return x+u*cos(turn)-v*sin(turn), y+u*sin(turn)+v*cos(turn)
    for s in (-1, 1):
        for a, long, out in ((.5, .62, .62), (-.25, .46, .5)):
            p = at(s*r*out, r*(.12+.35*sin(a)))
            sprig(m, *p, z, turn+(a if s > 0 else pi-a), r*long, r*.29, "fffaf0", r*.14)
    for k, (v, w, tint) in enumerate(((-.62, .22, "7a5236"), (-.42, .33, "e2a740"), (-.2, .39, "7a5236"), (.03, .4, "e2a740"), (.32, .36, "d99c3c"), (.62, .25, "7a5236"))):
        sprig(m, *at(0, r*v), z+r*.05, turn, r*w, r*.17 if v < .2 else r*.22, tint, r*.24)


def soap_dish():
    m = Relief()
    first = len(m.points)
    # A dish pressed over a lime leaf: heart-shaped, with the veins left in the clay.
    def rim(a):
        """How far the leaf reaches at an angle, its tip towards +X."""
        c = cos(a)
        return .1*(1+.3*max(0, c)**5-.2*max(0, -c)**12+.02*abs(sin(9*a)))

    def place(k, a, low=0.0):
        r = rim(a)*k
        bowl = .012+.036*k**2.6+.006*sin(3*a+1)*k**3
        return r*cos(a)*1.12, bowl-low, r*sin(a)*.86

    def glaze(k, a):
        mid = exp(-(sin(a)*k/.035)**2)
        side = max(0, cos(tau*(3.2*(k*cos(a))-3.2*abs(k*sin(a))*.8)))**10*smooth(.05, .15, k*abs(sin(a)))
        return mul(mix(paint("8fa97c"), paint("d9d2a4"), .55*max(mid, side)+.35*smooth(.9, 1, k)), .84+.2*k)
    grid = [[(k, a) for a in (j*tau/80 for j in range(80))] for k in (.06, .16, .28, .4, .52, .64, .76, .86, .94, 1)]
    up = [[m.point(place(k, a), glaze(k, a)) for k, a in row] for row in grid]
    low = [[m.point(place(k, a, .009 if k < 1 else .0035), paint("a86f4e", .75+.2*k)) for k, a in row] for row in grid]
    for a, b in zip(up, up[1:]):
        m.strip(a, b)
    for a, b in zip(low, low[1:]):
        m.strip(b, a)
    m.strip(up[-1], low[-1])
    m.cap(up[0])
    m.cap(low[0][::-1])
    # Its stalk curls up to be a handle, and three clay feet hold it off the table.
    m.sweep(finer_path([((-.085, .028, 0), .008, .95), ((-.115, .042, 0), .0085, 1), ((-.142, .05, .006), .0075, 1.03), ((-.152, .035, .012), .006, 1.03), ((-.14, .024, .014), .0045, 1.05), ((-.13, .03, .014), .003, 1.05)]), "7f9a6c", 10, Z)
    for a in (.4, 2.5, 4.6):
        m.profile((.055*cos(a), 0, .045*sin(a)), [(0, .009, .7), (.004, .012, .95), (.012, .012, 1)], "a86f4e", 12)
    # A bar of soap with a bee pressed in it, and a sprig of rosemary.
    part = Relief()
    pad(part, O, (.052, .0175, .034), "e3c687", r=.0165, puff=.004, n=(16, 7, 12))
    flat(part, .0195)
    piping(part, [part.pos(.037*cos(t), .023*sin(t), 0) for t in (i*tau/36 for i in range(36))], "c9a862", .0018)
    bee_mark(part, 0, 0, .0005, .024, .35)
    part.plane()
    put(m, part, (.026, .037, .01), spin(Z, .03), spin(Y, .35))
    # A real sponge is full of holes.
    n, rows = 40, 26
    pores = [(sqrt(1-y*y)*cos(i*GOLDEN), y, sqrt(1-y*y)*sin(i*GOLDEN), .13+.13*((i*.618) % 1)) for i, y in ((i, 1-2*(i+.5)/34) for i in range(34))]
    last = None
    for i in range(rows+1):
        b = .05+(pi-.1)*i/rows
        ring = []
        for j in range(n):
            a = j*tau/n
            w = (sin(b)*cos(a), cos(b), sin(b)*sin(a))
            k, dark = 1+.16*noise.noise(mul(w, 1.7)), 0
            for x, y, z, r in pores:
                d = sqrt((w[0]-x)**2+(w[1]-y)**2+(w[2]-z)**2)
                k -= .2*smooth(r, r*.35, d)
                dark = max(dark, smooth(r, r*.4, d))
            ring.append(m.point((-.05+.036*w[0]*k, .049+.03*w[1]*k, -.012+.033*w[2]*k), mul(mix(paint("ecc57e"), paint("a87638"), .7*dark), 1.05)))
        if last:
            m.strip(last, ring)
        else:
            m.cap(ring[::-1])
        last = ring
    m.cap(last)
    clean(m, first)
    save(m, "soap_dish")


def slipper(m, color, lining, trim, mark):
    """One felt slipper with its toe turned up, pointing at +Z."""
    toe, bend_at, curl = .215, .07, .1

    def curve(p):
        # The toe rolls up around a line above it.
        x, y, z = p
        if z < bend_at:
            return p
        t = (z-bend_at)/curl
        reach = max(curl-y, .03)
        return x*(1-.05*t), curl-reach*cos(t)+.004*t, bend_at+reach*sin(t)

    def sole(a, k=1.0):
        z = toe*cos(a) if cos(a) > 0 else .135*cos(a)
        w = (.05+.013*smooth(-.1, .05, z))*(1-.6*smooth(.06, toe, z))
        return w*k*sin(a), z*(1+(k-1)*.45)

    def opening(a, k=1.0):
        return .04*k*sin(a), -.056+.058*k*cos(a)

    def high(a):
        return .078+.018*max(0, -cos(a))**2

    def upper(t, a, lift=0.0):
        (x0, z0), (x1, z1) = sole(a, 1.05), opening(a)
        e = t**1.9
        side = unit((x0-x1*.8, .4+t, (z0-z1)*.6))
        return add((x0+(x1-x0)*e, .016+(high(a)-.016)*sin(t*pi/2)**.85, z0+(z1-z0)*e), mul(side, lift))
    def proud(t, a, lift):
        # A place just above the felt.
        p = curve(upper(t, a))
        n = cross(sub(curve(upper(t, a+.02)), p), sub(curve(upper(t+.01, a)), p))
        return add(p, mul(unit(n if n[1] > 0 else mul(n, -1)), lift))
    n = 56
    around = [i*tau/n for i in range(n)]
    felt = lambda a, t: .96+.05*noise.noise((3*cos(a), 3*sin(a), 6*t))
    first = len(m.points)
    rings = [[m.point(curve((*(lambda q: (q[0], y, q[1]))(sole(a, k)),)), paint(trim, s)) for a in around] for y, k, s in ((.0, .25, .7), (.0, .5, .7), (.0, .72, .7), (.0, .9, .7), (.002, .99, .8), (.009, 1.04, .95), (.014, 1.0, .9))]
    m.cap(rings[0][::-1])
    body = [[m.point(curve(upper(t, a)), paint(color, felt(a, t)*(.86+.18*t))) for a in around] for t in (0, .06, .14, .23, .33, .43, .53, .63, .73, .83, .92, 1)]
    inside = [[m.point(curve((opening(a, k)[0], high(a)*(1-d)+.02*d, opening(a, k)[1])), paint(lining, s)) for a in around] for k, d, s in ((.93, .05, .95), (.93, .4, .75), (.95, .75, .62), (.85, 1, .7), (.4, 1.02, .75))]
    rings += body+inside
    for a, b in zip(rings, rings[1:]):
        m.strip(a, b)
    m.cap(rings[-1])
    # A rolled collar of fleece.
    hoop(m, [(curve((opening(a)[0], high(a)+.002, opening(a)[1])), .0098+.0016*sin(9*a)+.0008*sin(17*a), .97+.06*sin(9*a)) for a in (i*tau/84 for i in range(84))], lining, 9)
    # Blanket stitch around the sole.
    for i in range(38):
        a = (i+.5)*tau/38
        p, q = curve(add(upper(0, a, .0015), (0, -.006, 0))), curve(upper(.13, a, .0022))
        m.cord([p, q], .0017, "f3e2bd", 5, Z)
        r = curve(add(upper(0, a+tau/38, .0015), (0, -.006, 0)))
        m.cord([p, r], .0015, "f3e2bd", 5, Y)
    # A leaf of another felt sewn on the front.
    for turn, tint in ((-.55, mark[0]), (.55, mark[1])):
        rows = []
        for k in (.12, .4, .7, 1):
            ring = []
            for b in (i*tau/22 for i in range(22)):
                u, v = .17*k*cos(b)+.19, .085*k*sin(b)*(1-.35*cos(b))
                t, a = .74-u*cos(turn)+v*sin(turn), (u*sin(turn)+v*cos(turn))*2.6
                ring.append(proud(t, a, .005-.004*k**6))
            rows.append(ring)
        patch(m, rows, tint, (1.04, 1.02, 1, .85), (0, 1, .5))
    q = proud(.72, 0, .004)
    for a in (0, 2.1, 4.2):
        m.profile(add(q, (.006*cos(a), -.002, .006*sin(a))), [(0, .0045, .85), (.004, .006, 1), (.007, .004, 1.1), (.0085, .001, 1.1)], "c4483a", 9, unit((0, 1, .5)))
    # Its tip ends in a tuft of loose wool.
    q = curve((0, .008, toe-.004))
    for i in range(16):
        a = i*GOLDEN
        clump(m, add(q, (.004*cos(a), .004*sin(a), 0)), unit((cos(a), .3+sin(a), -.5)), unit((cos(a), .5+sin(a), -.9)), .019, .0055, (lining, "f3e2bd")[i % 2])
    clean(m, first)


def slipper_pair():
    m = Relief()
    a = Relief()
    slipper(a, "7f9a86", "f0dfc0", "b98a5e", ("d9a54e", "cf8a4a"))
    b = Relief()
    slipper(b, "7f9a86", "f0dfc0", "b98a5e", ("d9a54e", "cf8a4a"))
    put(m, lowered(a), (-.105, 0, -.02), spin(Y, .12))
    turned_ = Relief()
    put(turned_, b, O, spin(Z, -1.02), spin(X, .03), spin(Y, -.62))
    lowered(turned_)
    put(m, turned_, (.115, 0, .01))
    save(m, "slipper_pair")


# --- Baking day ----------------------------------------------------------------------------

DECK, HEARTH = .56, .6


def clay_oven():
    m = Relief()
    tones = ("d2bd9a", "c4ab8a", "b8a288", "a99784", "cab99b")
    half, deep, open_ = .49, .42, .275
    first = len(m.points)
    # Mortar behind the stones: two piers, a wall at the back and a floor for the logs.
    for s in (-1, 1):
        m.plane()
        m.block((half+open_)/2*s, .25, half-open_-.02, .5, -deep+.03, deep-.04, "9c8872", .02, closed=True)
    m.block(0, .25, 2*open_+.1, .5, -deep+.03, -deep+.12, "6b5a4e", .02, closed=True)
    m.block(0, .02, 2*open_+.1, .04, -deep+.03, deep-.05, "7d6c5c", .01, closed=True)
    plainly(m, first)
    k = 0

    def lay(x, y, z, w, h, d):
        nonlocal k
        rock(m, (x, y, z), (w, h, d), 40+k, triangles=110, tones=(tones[k % 5], tones[(2*k+1) % 5]), moss=0, square=.5, rough=.05)
        k += 1
    for j in range(4):
        y = .064+.125*j
        for s in (-1, 1):
            cut = .5+.12*(-1)**(j+(s > 0))
            wide = half-open_+.02
            a, b = open_-.01, open_-.01+wide*cut
            lay(s*(a+b)/2, y, deep-.035, (b-a)*.53, .069, .055)
            lay(s*(b+half)/2, y, deep-.035, (half-b)*.55, .069, .055)
            n = 4
            for i in range(n):
                z = -deep+.06+(2*deep-.1)*(i+.5+.22*(-1)**j)/n
                lay(s*(half-.03), y, min(z, deep-.12), .052, .068, .105)
            # The stones that line the opening.
            for z in (-.16, .06, .27):
                lay(s*(open_+.018), y, z+.05*(-1)**j, .034, .067, .115)
        for i in range(6):
            x = -half+.05+(2*half-.1)*(i+.5+.2*(-1)**j)/6
            lay(x, y, -deep+.03, .092, .068, .05)
    # A lintel over the logs, and a deck of thick planks held by pegs.
    m.plane()
    beam(m, (-half+.0, .478, deep-.055), (half-.0, .478, deep-.055), .062, .115, "8d5a34", .4, "board", Z)
    part = Relief()
    planks(part, DECK, .055, lambda v: .515, .45, 4, ("a86f40", "b97f4c", "9f683b"), .2)
    put(m, part)
    first = len(m.points)
    for s in (-1, 1):
        for z in (-.33, -.11, .11, .33):
            m.profile((.455*s, DECK-.004, z), [(0, .014, .8), (.006, .0135, 1), (.008, .009, 1.05)], "d9b07a", 10)
    plainly(m, first)
    # Split and round logs, dry and waiting.
    spots = [(-.2, .088, .06), (-.075, .09, .062), (.058, .086, .058), (.19, .09, .062), (-.14, .19, .057), (-.008, .196, .06), (.128, .192, .058), (-.075, .294, .056), (.062, .298, .055), (.2, .28, .04)]
    for i, (x, y, r) in enumerate(spots):
        log(m, x, y, r, -.28+.02*sin(3*i), .3+.045*sin(5*i), ("7d5236", "94694a", "8a5a3a")[i % 3], i*1.7+.4)
    # The hearth stone.
    rock(m, (0, DECK+.016, .0), (.475, .034, .425), 77, triangles=700, tones=("bba78e", "a99580"), moss=0, square=.62, rough=.025)
    # The dome, smoothed by hand, with its mouth left open.
    first = len(m.points)
    cz, rx, rz, tall = -.045, .425, .365, .43
    mouth_w, mouth_h = .155, .245

    def dome(a, b, out=0.0):
        """"a" goes around from the front and "b" from the foot to the top."""
        c, s = cos(b)**.86 if b < pi/2-1e-6 else 0, sin(b)
        way = (sin(a)*c, s, cos(a)*c)
        bump = .02*noise.noise((way[0]*2.1, way[1]*2.1, way[2]*2.1+4))+.006*noise.noise((way[0]*6, way[1]*9, way[2]*6))
        k = 1+bump*2+out
        return way[0]*rx*k, HEARTH-.012+way[1]*tall*k, cz+way[2]*rz*k
    n, rows = 84, 32
    grid = []
    # Sweeps of the trowel: where each one is, which way it went and how far it reached.
    sweeps = [((i*GOLDEN+.5) % tau, .16+1.0*((i*.618+.1) % 1), .5*sin(2.7*i), .17+.05*sin(4*i)) for i in range(26)]
    for i in range(rows+1):
        b = pi/2*i/rows
        ring = []
        for j in range(n):
            a = j*tau/n
            x, y, z = dome(a, b)
            h = (y-HEARTH)/tall
            c = mix(paint("8f5a3c"), paint("b39470"), smooth(.02, .34, h+.12*noise.noise((x*7, y*7, z*7))))
            # Hand-wide sweeps of limewash, and soot above the mouth.
            c = mul(c, 1+.07*noise.noise((x*5+3*y, y*17, z*5)))
            # Each sweep left its clay a little lighter or redder, and sharp along one side.
            for k_, (a1, b1, tilt, long) in enumerate(sweeps):
                u = ((a-a1+pi) % tau-pi)*.4*cos(b)
                v = (b-b1)*.4
                if abs(u) > .2:
                    continue
                u, v = u*cos(tilt)+v*sin(tilt), v*cos(tilt)-u*sin(tilt)-1.4*u*u
                k = smooth(long*.75, long*.5, abs(u))*smooth(-.042, .03, v)*smooth(.04, .032, v)
                c = mix(c, paint(("cfae84", "8a5f42", "c39d74")[k_ % 3]), .6*k)
            # Smoke has crept out around the flue and down the back.
            d = sqrt(x*x+(z+.05)**2)
            run_ = .07*max(0, noise.noise((atan2(x, z)*2.2, 3.1, 0)))+(.05 if z < -.05 else 0)
            c = mix(c, paint("3a2c29"), .86*smooth(.235+run_, .085, d+.03*noise.noise((x*14, y*14, z*14)))*(y > HEARTH+tall*.5))
            if z > 0:
                c = mix(c, paint("5a463f"), .85*smooth(.2, .0, abs(x))*smooth(HEARTH+.42, HEARTH+.2, y))
            ring.append((m.point((x, y, z), c), (x, y, z)))
        grid.append(ring)
    for low, up in zip(grid, grid[1:]):
        for j in range(n):
            quad = (low[j-1], low[j], up[j], up[j-1])
            x = sum(q[1][0] for q in quad)/4
            y = sum(q[1][1] for q in quad)/4
            z = sum(q[1][2] for q in quad)/4
            if z > 0 and abs(x) < mouth_w and y-HEARTH < mouth_h*sqrt(max(0, 1-(x/mouth_w)**2)):
                continue
            p, q, r, s = (v[0] for v in quad)
            m.faces += [(p, q, r), (r, s, p)]

    def arch(t, grow=0.0):
        """Along the mouth, from its left foot over the top."""
        w, up = mouth_w+grow, .1
        if t < .22:
            return -w, HEARTH-.01+up*t/.22
        if t > .78:
            return w, HEARTH-.01+up*(1-t)/.22
        a = pi*(1-(t-.22)/.56)
        return w*cos(a), HEARTH-.01+up+(mouth_h-up+grow)*sin(a)
    # The burr that the edge of the trowel pushed up beside some sweeps.
    def on_dome(a, b, lift):
        p = dome(a, b)
        n_ = unit(cross(sub(dome(a+.01, b), p), sub(dome(a, b+.01), p)))
        return add(p, mul(n_, lift))
    for k_, (a1, b1, tilt, long) in enumerate(sweeps):
        path = []
        for t in range(9):
            u = long*.6*(t/4-1)
            v = .036+1.4*u*u
            q, w = u*cos(tilt)-v*sin(tilt), v*cos(tilt)+u*sin(tilt)
            b = b1+w/.4
            if not .06 < b < 1.25:
                continue
            path.append((on_dome(a1+q/.4/max(.3, cos(b1)), b, -.0026), .0008+.0052*sin(pi*(.05+.9*t/8)), .98))
        front_ = any(z > .1 and abs(x) < .23 and y < HEARTH+.34 for (x, y, z), _, _ in path)
        if len(path) > 5 and not front_:
            m.sweep(path, ("b99a72", "9c7452")[k_ % 2], 5, Y)
    # Cracks where it dried too fast: one at the back that forks, one that comes over a shoulder.
    for a1, b1, moves in ((pi+.32, .02, ((.02, .1), (-.05, .1), (.04, .09), (.05, .12), (-.03, .1), (.05, .1))), (pi+.36, .33, ((-.1, .07), (-.06, .1), (-.12, .06), (-.05, .08))),
                          (pi-1.05, 1.0, ((-.03, -.1), (.07, -.09), (.0, -.1), (.08, -.08), (.03, -.1)))):
        a, b = a1, b1
        line = [(a, b)]
        for da, db in moves:
            a, b = a+da, b+db
            line.append((a, b))
        width = lambda i: .0042*(1-i/len(line))+.0008
        m.sweep([(on_dome(a, b, -width(i)*.55), width(i), 1) for i, (a, b) in enumerate(line)], "3f2a22", 6, Y)
    # And one that was mended with redder clay, pressed on with a thumb.
    rings = []
    for k, lift in ((.12, .009), (.4, .0085), (.7, .0075), (.9, .005), (1, -.002)):
        rings.append([on_dome(pi-.42+.2*k*cos(q)*(1+.12*sin(3*q)), .42+.15*k*sin(q)*(1+.1*cos(2*q+1)), lift+.0012*sin(5*q)*(k < .9)) for q in (i*tau/30 for i in range(30))])
    patch(m, rings, "9a5b3e", (1, 1.03, 1, 1.04, .8), (0, .3, -1))
    # Inside it is dark, with a bed of embers.
    count = 36
    walls = [[m.point((arch(i/count, g)[0]*k_, HEARTH-.01+(arch(i/count, g)[1]-HEARTH+.01)*k_, z), paint(c)) for i in range(count+1)]
             for z, g, k_, c in ((.335, .012, 1, "7a5a48"), (.27, .01, 1, "54403a"), (.12, .012, 1, "3a2b2a"), (-.08, .0, .95, "2c2122"), (-.2, .0, .8, "261c1e"))]
    for a, b in zip(walls, walls[1:]):
        for i in range(count):
            m.faces += [(a[i], b[i], b[i+1]), (a[i], b[i+1], a[i+1])]
    m.cap(walls[-1][::-1])
    m.cap([m.point(p, paint(c)) for p, c in (((-mouth_w-.01, HEARTH+.001, .33), "8a7260"), ((mouth_w+.01, HEARTH+.001, .33), "8a7260"), ((mouth_w+.01, HEARTH+.001, .1), "4a3a36"), ((-mouth_w-.01, HEARTH+.001, .1), "4a3a36"))])
    m.cap([m.point(p, paint("3a2b2a")) for p in ((-mouth_w-.01, HEARTH+.001, .1), (mouth_w+.01, HEARTH+.001, .1), (mouth_w, HEARTH+.001, -.2), (-mouth_w, HEARTH+.001, -.2))])
    plainly(m, first)
    for i in range(11):
        a = i*GOLDEN
        d = .1*sqrt((i+.5)/11)
        rock(m, (1.15*d*cos(a), HEARTH+.013, .06+d*.8*sin(a)), (.026, .019, .022), 200+i, triangles=40, tones=(("e8772e", "f3a13c") if i % 3 else ("4a3a38", "5a4644")), moss=0, rough=.1)
    for i, turn in enumerate((-.5, .45)):
        part = Relief()
        log(part, 0, 0, .021, -.085, .085, "5a4038", 3+i)
        put(m, part, (.02*(-1)**i, HEARTH+.038+.024*i, .05), spin(Y, pi/2+turn), spin(Z, .06))
    # Bricks around the mouth.
    count = 11
    for i in range(count):
        t = .22+.56*(i+.5)/count
        x, y = arch(t, .034)
        a = pi*(1-(t-.22)/.56)
        key = i == count//2
        rock(m, (x, y, .315), (.045 if not key else .055, .0262, .055), 120+i, spin(Z, atan2(sin(a), cos(a)*.95)), triangles=110, tones=(("b8684a", "c67a56") if i % 2 else ("a85c42", "bb6f50")), moss=0, square=.72, rough=.035)
    for s in (-1, 1):
        for j in range(2):
            rock(m, (s*(mouth_w+.034), HEARTH+.022+.047*j, .315), (.045, .0245, .055), 140+j+4*(s > 0), triangles=110, tones=(("a85c42", "bb6f50") if j else ("b8684a", "c67a56")), moss=0, square=.72, rough=.035)
    # Ears of wheat pressed into the clay on both shoulders, and a sun over the mouth.
    first = len(m.points)
    for s in (-1, 1):
        a, b = .98*s, .58
        p = dome(a, b, .004)
        out = unit(cross(sub(dome(a+.02, b), p), sub(dome(a, b+.02), p)))
        side = unit(cross(Y, out))
        m.plane(p, side, cross(out, side))
        wheat_mark(m, 0, 0, -.004, .092, "d3a064")
    p = dome(0, .92, .004)
    out = unit(cross(sub(dome(.02, .92), p), sub(dome(0, .94), p)))
    m.plane(p, unit(cross(Y, out)), cross(out, unit(cross(Y, out))))
    m.plane()
    # A flue of two clay pipes under a tilted tile.
    at = (0, HEARTH+tall-.055, -.05)
    sway = lambda y: .012*smooth(0, .3, y)
    soft(m, at, [(0, .1, .8), (.03, .088, .95), (.05, .07, 1), (.075, .062, 1), (.16, .058, 1.02), (.175, .06, 1), (.18, .072, .85), (.2, .076, 1.05), (.215, .072, 1.05), (.22, .056, .9)], "c27a58", 30, 3,
         deform=lambda p, a, i, c: (add(p, (sway(p[1]-at[1]), 0, 0)), mul(c, 1+.04*sin(3*a+9*p[1]))))
    soft(m, add(at, (.012, .2, 0)), [(0, .05, .8), (.02, .052, .95), (.1, .049, 1), (.112, .056, 1.05), (.126, .056, 1.06), (.13, .05, 1), (.125, .038, .6), (.06, .036, .35)], "b56c4c", 26, 3)
    for a in (.5, 2.6, 4.7):
        m.profile(add(at, (.012+.043*cos(a), .322, .043*sin(a))), [(0, .008, .8), (.024+.008*cos(a), .008, 1)], "a0583e", 8)
    part = Relief()
    soft(part, O, [(-.002, .02, .6), (0, .07, .75), (.007, .078, 1), (.016, .066, 1.05), (.032, .03, 1.06), (.038, .012, 1), (.048, .013, 1.05), (.054, .003, 1.05)], "c27a58", 28, 2)
    put(m, part, add(at, (.012, .338, 0)), spin(Z, -.1))
    plainly(m, first)
    # The peel leans on the edge of the deck.
    part = Relief()
    first = len(part.points)
    edge = finer([(0, .0125), (.02, .016), (.3, .0135), (.7, .0135), (.8, .017), (.86, .04), (.9, .075), (.95, .09), (1.05, .093), (1.11, .088), (1.125, .07)], 3)
    shaped(part, [(w, y) for y, w in edge]+[(-w, y) for y, w in edge[::-1]], -.009, .009, PINE, .007)
    grained(part, first, "upright", .35)
    lean = atan2(.075, .6)
    put(m, part, (.425, .003, .535), spin(Z, .05), spin(X, -lean))
    save(m, "clay_oven")


def slab_on(m, y0, y1, outline, color, bevel=.004, rise=0.0, shade=None):
    """A flat shape that lies at a height: its outline is x and z."""
    flat(m, 0)
    first = len(m.points)
    shaped(m, [(x, -z) for x, z in outline], y0, y1, color, bevel, rise, shade=shade)
    m.plane()
    return first


def placed(outline, x, z, turn=0.0, size=1.0):
    c, s = cos(turn)*size, sin(turn)*size
    return [(x+c*a-s*b, z+s*a+c*b) for a, b in outline]


def lobed(kind, n=64):
    """The outline of a small leaf, about 1 long, its stalk at -Z."""
    out = []
    for i in range(n):
        t = i/n*2
        side = 1 if t < 1 else -1
        u = t if t < 1 else 2-t
        if kind == "oak":
            w = .3*sin(pi*u**.8)**.7*(1+.34*cos(u*tau*3.1+.4))
        elif kind == "hazel":
            w = .4*sin(pi*u**.62)**.62*(1+.05*cos(u*tau*9))
        else:
            w = .2*sin(pi*u**.75)**.8
        if u > .97 or u < .03:
            w = min(w, .035)
        out.append((side*w, u-.5))
    return out


def star(points=5, inner=.55, n=60):
    out = []
    for i in range(n):
        a = i*tau/n
        k = .5+.5*cos(points*a)
        r = inner+(1-inner)*k**1.5
        out.append((.5*r*sin(a), .5*r*cos(a)))
    return out


def baked(color, edge="a9683a"):
    """Golden, and browner towards the rim."""
    return lambda k, a: mul(mix(paint(color), paint(edge), .75*smooth(.68, 1, k)), 1.06+.04*sin(5*a+9*k))


def cutter(m, outline, x, y, z, turn, size, high=.02):
    """A strip of worn tin bent into a shape, open above and below, with a rolled upper edge."""
    path = placed(outline, x, z, turn, size)
    first = len(m.points)
    cx, cz = x, z
    rings = []
    for h, k, s in ((0, 1, .75), (high, 1, 1.05), (high, .965, 1), (0, .965, .55)):
        rings.append([m.point((cx+(a-cx)*k, y+h, cz+(b-cz)*k), paint("a3a29a", s)) for a, b in path])
    for a, b in zip(rings, rings[1:]):
        m.strip(b, a)
    m.strip(rings[0], rings[-1])
    hoop(m, [((cx+(a-cx)*.985, y+high, cz+(b-cz)*.985), .0021, 1.08) for a, b in path], "b3b1a6", 6)
    clean(m, first)


def rolling_board():
    m = Relief()
    # Three boards with a cleat at each end, on two battens.
    flat(m, 0)
    for i, (z, w) in enumerate(((-.1365, .1385), (0, .1385), (.1365, .1385))):
        board(m, 0, -z, .5, w-.003, .008, .026, ("d3a064", "c58f55", "d9aa70")[i], .2+.33*i, "board", .012)
    for s in (-1, 1):
        board(m, .272*s, 0, .046, .418, .005, .029, "a86f40", .4+.2*s, None, .014)
        grained(m, len(m.points)-1, "lengthwise", .4)
        board(m, .19*s, 0, .05, .36, 0, .01, "8d5a34", .3, None, .01)
    m.plane()
    top = .026
    first = len(m.points)
    # Flour, thrown and swept aside.
    for x, z, rx, rz, seed in ((-.06, -.0, .2, .165, 1), (.185, .1, .07, .06, 2), (.17, -.13, .06, .045, 4)):
        rings = []
        for k in (.15, .4, .65, .85, 1):
            rings.append([(x+rx*k*cos(a)*(1+.16*sin(3*a+seed)*k+.08*sin(8*a+seed)*k), top+.0022*(1-k**3)+.0002, z+rz*k*sin(a)*(1+.12*cos(4*a+seed)*k+.09*sin(7*a)*k)) for a in (i*tau/52 for i in range(52))])
        patch(m, rings, FLOUR, (.98, .97, .96, .93, .88), Y)
    # The dough: thin where the pin has been, still thick behind it.
    pin = (.045, .0)
    turn = .34
    way = (cos(turn), 0, sin(turn))
    over = (-sin(turn), 0, cos(turn))

    def dough(k, a):
        u, v = .165*k*cos(a)*(1+.03*sin(4*a+1)), .15*k*sin(a)*(1+.035*sin(3*a)+.02*sin(7*a))
        high = .0095+.028*smooth(.03, .085, u)*sqrt(max(0, 1-k**4))+.006*exp(-((u+.028)/.012)**2)
        roll = smooth(1, .9, k)
        return add((-.055, top, .0), mul(way, u), mul(over, v), (0, high*roll+.0008*sin(40*u)*roll, 0))
    rings = [[m.point(dough(k, a), mul(mix(paint("f0d9ab"), paint("fbf0d8"), .5+.5*noise.noise((k*cos(a)*4, k*sin(a)*4, 1))), .86+.14*smooth(1.0, .85, k))) for a in (j*tau/72 for j in range(72))]
             for k in (.06, .14, .22, .3, .38, .46, .54, .62, .7, .78, .85, .91, .955, .985, 1)]
    for a, b in zip(rings, rings[1:]):
        m.strip(a, b)
    m.cap(rings[0])
    plainly(m, first)
    # The pin rides on the thin part.
    first = len(m.points)
    r = .024
    c = add((-.055, top+.0095+r, 0), mul(way, .012))
    m.profile(c, [(z, k*r, s) for z, k, s in finer([(-.235, .1, .8), (-.232, .32, .9), (-.215, .46, 1), (-.19, .42, 1), (-.165, .34, .95), (-.156, .36, .85), (-.154, .8, .8), (-.15, .96, .95), (-.1, 1, 1), (.1, 1, 1), (.15, .96, .95), (.154, .8, .8), (.156, .36, .85), (.165, .34, .95), (.19, .42, 1), (.215, .46, 1), (.232, .32, .9), (.235, .1, .8)], 2)],
              "c98a50", 26, over, ref=Y)
    grained(m, first, "lengthwise", .4)
    # Cookies that were cut, the hole that one left, and the cutters.
    first = len(m.points)
    for kind, x, z, t, size in (("oak", .2, .115, .5, .105), ("hazel", .205, -.015, -.7, .088), ("oak", .195, -.135, 2.3, .1)):
        slab_on(m, top+.001, top+.0095, placed(lobed(kind), x, z, t, size), "f3dfb4", .003, .001, lambda k, a: mul(paint("f3dfb4"), .97+.05*k))
        for j in range(5):
            u = -.36+.17*j
            for s in ((-1, 1) if j else (0,)):
                p, q = placed([(0, u), (.13*s, u+.11)] if s else [(0, -.42), (0, .4)], x, z, t, size)
                m.cord([(p[0], top+.0105, p[1]), (q[0], top+.01, q[1])], .0009, "cfae78", 5, Y)
    cutter(m, lobed("hazel"), -.155, top+.0085, .035, 1.9, .085)
    cutter(m, lobed("oak"), -.225, top, -.15, 1.2, .1)
    # A pinch of flour left in a scallop of bark by the corner.
    plainly(m, first)
    save(m, "rolling_board")


RACK, GOODS = .112, .1185


def cooling_rack():
    m = Relief()
    # Peeled willow over two rails, on four turned feet.
    for s in (-1, 1):
        first = len(m.points)
        m.sweep([((x, RACK-.017, .14*s+.003*sin(9*x)), r, k) for x, r, k in ((-.297, .006, .8), (-.29, .0115, 1), (-.1, .0125, .97), (.12, .0118, 1), (.29, .0115, 1.02), (.297, .006, .8))], OAK, 12, Y)
        grained(m, first, "board", .4)
        for x in (-.235, .235):
            turned(m, (x*1.04, 0, .148*s), (x, RACK-.018, .14*s), .0125, WALNUT, n=12, seed=.3+x)
        first = len(m.points)
        m.sweep([((-.24, .042, .144*s), .006, .9), ((0, .044, .143*s), .0072, 1), ((.24, .042, .144*s), .006, .9)], "a87448", 9, Y)
        grained(m, first, "board", .7)
    first = len(m.points)
    n = 17
    for i in range(n):
        x = -.268+.536*i/(n-1)+.0015*sin(5*i)
        e = .002*sin(3*i)
        m.sweep([((x+e, RACK, -.178+.003*sin(7*i)), .0035, .8), ((x+e, RACK, -.174), .0061, .96), ((x-e, RACK+.0005, -.05), .0066, 1), ((x, RACK, .08), .0062, 1.03), ((x+e, RACK, .174), .0061, 1), ((x+e, RACK, .178+.003*sin(4*i)), .0035, .85)],
                ("d9b274", "cda15f", "e0be86")[i % 3], 9, Y)
        # Each is tied down with a turn of string, all from the same length.
        for s in (-1, 1):
            m.sweep([((x-.008, RACK-.012, .14*s-.006), .0021, .85), ((x-.003, RACK+.0065, .14*s-.003), .0022, 1), ((x+.003, RACK+.0065, .14*s+.003), .0022, 1.05), ((x+.008, RACK-.012, .14*s+.006), .0021, .85)], ROPE, 5, Z)
    for s in (-1, 1):
        for z in (-.14, .14):
            hoop(m, [((.255*s, RACK-.017+.0135*sin(b), z+.0135*cos(b)), .0025, 1) for b in (j*tau/12 for j in range(12))], ROPE, 5, X)
    plainly(m, first)
    save(m, "cooling_rack")


def tart_shell(m, at, r, h, flutes=15, color="d9964f"):
    """A crimped shell of short pastry."""
    def crimp(p, a, i, c):
        w = 1+.045*cos(flutes*a)*smooth(0, h*.3, p[1]-at[1])
        return (at[0]+(p[0]-at[0])*w, p[1]+.0015*cos(2*a+at[0]*40), at[2]+(p[2]-at[2])*w), mul(c, 1.04+.06*cos(flutes*a)+.03*sin(3*a))
    m.profile(at, [(0, r*.55, .7), (0, r*.72, .8), (h*.1, r*.78, .9), (h*.5, r*.9, 1), (h*.88, r*1.0, 1.06), (h, r*.98, 1.12), (h*.99, r*.9, 1.08), (h*.72, r*.84, .92)], color, 60, deform=crimp, caps=True)


def violet(m, at, facing, r):
    """A sweet violet: two petals up, two aside, a broad one below with a pale throat."""
    facing = unit(facing)
    across = unit(cross(Y, facing)) if abs(facing[1]) < .95 else X
    m.plane(at, across, cross(facing, across))
    for a, out, long, wide, tone_ in ((1.15, .52, .5, .36, "8b6cbb"), (1.99, .52, .5, .36, "8b6cbb"), (-.1, .5, .5, .34, "7a5cab"), (pi+.1, .5, .5, .34, "7a5cab"), (-pi/2, .52, .54, .46, "8263b3")):
        sprig(m, r*out*cos(a), r*out*sin(a), .001, a, r*long, r*wide, tone_, r*.16)
    sprig(m, 0, -r*.2, r*.1, -pi/2, r*.24, r*.12, "f0e3f2", r*.1)
    sprig(m, 0, 0, r*.14, 0, r*.1, r*.1, "eba83a", r*.12)
    m.plane()


def bake_spring():
    m = Relief()
    # Rhubarb tartlets with violets.
    for i in range(6):
        x, z = (i % 3-1)*.178+.006*sin(5*i), (-.083 if i < 3 else .083)+.005*cos(4*i)
        at = (x, GOODS-.0005, z)
        r, h = .069+.002*sin(3*i), .035
        tart_shell(m, at, r, h)
        m.profile(at, [(h*.7, r*.86, .95), (h*.76, r*.6, 1.04), (h*.78, r*.02, 1.06)], "f0d391", 30, caps=False)
        turn = .5+i*1.1
        c, s = cos(turn), sin(turn)
        for k in range(5):
            v = (k-2)*.0215
            half = sqrt(max(0, (r*.8)**2-v*v))*.97
            y = at[1]+h*.8+.006+.001*sin(3*k+i)
            tilt = .002*sin(5*k+i)
            path = [((x+c*u-s*v, y+tilt*u/half, z+s*u+c*v), q, t) for u, q, t in ((-half, .006, .85), (-half*.93, .0098, 1), (0, .0104, 1), (half*.93, .0098, 1), (half, .006, .85))]
            tints = ("cf5a66", "d8737a", "c44f5e")
            m.sweep(path, tints[(k+i) % 3], 10, Y, deform=lambda p, a, j, col: (p, mul(mix(col, paint("e6c3a0"), .4*max(0, sin(5*a))**4+(.35 if j in (0, 4) else 0)), 1)))
        violet(m, (x+.012*c, at[1]+h*.8+.0185, z+.012*s), (.15*c, 1, .35), .019)
        if i % 2:
            violet(m, (x-.018*c+.012*s, at[1]+h*.8+.0175, z-.018*s-.01*c), (-.25, 1, .3), .015)
        leaf(m, (x-.004, at[1]+h*.8+.0145, z), (-.8*s, .22, .8*c), .03, .4, "6f9345", curl=.1, teeth=.1)
    plainly(m, 0)
    save(m, "bake_spring")


def raspberry(m, at, r, color="b5394a"):
    """Packed drupelets around a small hollow."""
    count = 24
    for i in range(count):
        y = 1-1.75*(i+.5)/count
        a = i*GOLDEN
        s = sqrt(max(0, 1-y*y))
        ball(m, add(at, (r*.72*s*cos(a), r*(.8*y+.72), r*.72*s*sin(a))), (r*.34, r*.34, r*.34), (color, "c44a58", "a83244")[i % 3], 6)


def bake_summer():
    m = Relief()
    at = (-.1, GOODS-.0005, 0)
    r = .148
    # A clay pie dish with a wavy crust, and berries that bubbled up through the lattice.
    soft(m, at, [(0, r*.72, .7), (.003, r*.78, .9), (.02, r*.88, 1), (.036, r*.98, 1.03), (.042, r*1.01, 1.06), (.043, r*.96, 1), (.036, r*.9, .8)], "8fa08a", 60, 2)
    rng = [(i, .93*sqrt((i+.5)/86), i*GOLDEN) for i in range(86)]

    def crown(x, z):
        return .038+.03*sqrt(max(0, 1-(x*x+z*z)/(r*r)))
    m.profile(at, [(.034, r*.93, .7), (.05, r*.7, .8), (.058, r*.35, .85), (.06, .003, .85)], "7a2f48", 40, caps=False)
    for i, d, a in rng:
        x, z = d*r*.92*cos(a), d*r*.92*sin(a)
        q = .0105+.003*((i*.618) % 1)
        ball(m, add(at, (x, crown(x, z)-.0055, z)), (q, q*.85, q), ("8a3350", "5a3a66", "a63a4c", "6b2f52")[i % 4], 8)
    strips = 5
    for axis in (0, 1):
        for j in range(strips):
            off = (j-(strips-1)/2)*r*.36+.002*sin(7*j+axis)
            reach = sqrt(r*r*.93-off*off)
            path = []
            for k in range(19):
                u = -reach+2*reach*k/18
                phase = cos(pi*(u/(r*.36)+(strips-1)/2)+pi*(j+axis))
                x, z = (u, off) if axis else (off, u)
                path.append(add(at, (x, crown(x, z)+.0065+.0032*phase, z)))
            cloth(m, path, Z if axis else X, .0125, .006, lambda u, v, side: mul(mix(paint("dfa05a"), paint("b87038"), .7*abs(v)**4+.15*sin(17*u+j)), 1.05), 6,
                  None)
    # The crimped rim hides the ends.
    hoop(m, [(add(at, (r*.95*cos(a)*(1+.012*cos(26*a)), .046+.0035*cos(26*a), r*.95*sin(a)*(1+.012*cos(26*a)))), .0135+.0025*cos(26*a), 1.05+.08*cos(26*a)) for a in (i*tau/104 for i in range(104))], "d9964f", 8)
    # Pastry leaves, and two raspberries.
    y = GOODS+.083
    for i, (a, size) in enumerate(((.4, .05), (2.2, .046), (4.4, .042))):
        blade(m, (at[0]+.004*cos(a), y-.004, .004*sin(a)), (at[0]+size*cos(a), y-.006, size*sin(a)), size*.34, "e0a35e", curl=.1, veins=4, rows=9, columns=6)
    raspberry(m, (at[0]+.004, y-.004, .002), .0125)
    raspberry(m, (at[0]-.016, y-.007, .014), .0115, "a83244")
    # Hand pies beside it, folded over and pressed with a fork.
    for i, (x, z, t) in enumerate(((.165, -.082, .25), (.175, .075, -.2))):
        part = Relief()
        n = 40
        outline = [(.062*cos(pi*k/n), .066*sin(pi*k/n)-.026) for k in range(n+1)]+[(-.062+.124*k/12, -.026-.006*sin(pi*k/12)) for k in range(1, 12)]
        slab_on(part, 0, .006, outline, "d9964f", .003, .021, lambda k, a: mul(mix(paint("dfa05a"), paint("b0673a"), .6*smooth(.72, 1, k)*smooth(-.6, .2, -sin(a))), 1.05+.03*sin(9*k+3*a)))
        for k in range(17):
            a = .12+(pi-.24)*k/16
            part.cord([(.0605*cos(a), .0068, .0645*sin(a)-.026), (.0515*cos(a), .0105, .0545*sin(a)-.026)], .0014, "9c5a32", 5, Y)
        for k in (-1, 0, 1):
            part.sweep([((.015*k-.004, .0262-.0025*abs(k), -.008), .001, .8), ((.015*k, .0275-.0025*abs(k), .003), .0032, 1), ((.015*k+.004, .0245-.0025*abs(k), .014), .001, .8)], "7a2f48", 6, Y)
        put(m, part, (x, GOODS, z), spin(Y, t))
    raspberry(m, (.108, GOODS-.004, .148), .0125)
    raspberry(m, (.086, GOODS-.004, .158), .0115, "a83244")
    plainly(m, 0)
    save(m, "bake_summer")


def bake_autumn():
    m = Relief()
    # Soft buns that were tied with string before baking, so that they rose into pumpkins.
    for i, (x, z, r) in enumerate(((-.205, -.08, .073), (-.2, .083, .07), (-.045, -.088, .07), (-.04, .078, .074))):
        at = (x, GOODS-.001, z)

        def ribbed(p, a, j, c, at=at, i=i):
            groove = (.5+.5*cos(8*a+i))**4
            y = (p[1]-at[1])/.075
            k = 1-.17*groove*smooth(0, .2, y)
            return (at[0]+(p[0]-at[0])*k, p[1]-.004*groove*(y > .5), at[2]+(p[2]-at[2])*k), mul(mix(c, paint("f3cf92"), .55*groove), 1.05)
        soft(m, at, [(0, r*.6, .75), (.002, r*.82, .85), (.016, r*1.0, .96), (.036, r*1.02, 1), (.055, r*.84, 1.05), (.066, r*.55, 1.06), (.068, r*.3, 1.0), (.062, r*.12, .85), (.06, r*.02, .8)], "dc8f3f", 72, 3, deform=ribbed)
        # A stick of cinnamon for a stalk, and a bay leaf.
        q = add(at, (0, .06, 0))
        for s in (-1, 1):
            m.sweep([(add(q, (.0035*s, -.004, 0)), .0042, .85), (add(q, (.0035*s+.004, .018, .003)), .0043, 1), (add(q, (.0035*s+.007, .031, .004)), .0044, 1.1), (add(q, (.0035*s+.0072, .0315, .004)), .0022, .7)], "8f5836", 9, X)
        leaf(m, add(q, (.002, .004, .004)), (cos(i*1.9+.4), .25, sin(i*1.9+.4)), .038, .24, "7d9a52", curl=.14)
    # A slice of apple pie on a plate turned from pear wood.
    at = (.17, GOODS-.0005, .0)
    first = len(m.points)
    soft(m, at, [(0, .07, .75), (.004, .078, .9), (.011, .105, 1), (.0145, .108, 1.06), (.013, .1, 1), (.0085, .075, .98), (.0075, .003, 1)], "a87448", 48, 3)
    grained(m, first, "board", .3)
    part = Relief()
    turn, half, r = 0, .42, .15
    tip = (0, -.07)
    arc = [(r*sin(a), -.07+r*cos(a)) for a in (-half+2*half*k/14 for k in range(15))]

    def wedge(k):
        """The slice, drawn in or out around its middle."""
        c = (0, .025)
        return [(c[0]+(x-c[0])*k, c[1]+(z-c[1])*k) for x, z in [tip]+arc]
    dense = lambda pts: [add(mul((*p, 0), 1-j/6), mul((*q, 0), j/6))[:2] for p, q in ((pts[-1], pts[0]), (pts[0], pts[1])) for j in range(6)]+pts[1:-1]
    slab_on(part, 0, .007, dense(wedge(1)), "c98544", .002)
    slab_on(part, .006, .044, dense(wedge(.955)), "e6bd6e", .004)
    slab_on(part, .042, .05, dense(wedge(1.0)), "d9964f", .003, .008, baked("e0a35e"))
    # Slices of apple show at both cuts.
    for s in (-1, 1):
        d = (sin(half)*s, cos(half))
        out = (cos(half)*s, 0, -sin(half))
        for row in range(3):
            for k in range(4):
                u = .036+.028*k+.012*(row % 2)
                if u > .137:
                    continue
                p = (d[0]*u*.98-out[0]*.0035, .0135+.0118*row, -.07+d[1]*u*.98-out[2]*.0035+.002)
                w = min(.013, u*.32)
                part.sweep([(add(p, mul((d[0], 0, d[1]), -w), (0, -.0025, 0)), .0016, .9), (p, .0052, 1.02), (add(p, mul((d[0], 0, d[1]), w), (0, -.0025, 0)), .0016, .9)], ("f0d79a", "e8c67e", "f5e2ae")[(row+k) % 3], 8, Y)
                part.cord([add(p, mul((d[0], 0, d[1]), -w*.7), (0, .0042, 0), mul(out, .001)), add(p, (0, .0062, 0), mul(out, .001)), add(p, mul((d[0], 0, d[1]), w*.7), (0, .0042, 0), mul(out, .001))], .0011, "b9503c", 5, out)
    for k in range(9):
        a = -half*.93+2*half*.93*k/8
        ball(part, (r*sin(a)*.985, .049, -.07+r*cos(a)*.985), (.0125, .0115, .0115), "cf8a48", 12)
    for k in (-1, 0, 1):
        part.sweep([((.016*k, .0575, -.0+.012*abs(k)), .001, .9), ((.02*k, .0588, .018+.008*abs(k)), .0034, 1), ((.024*k, .0565, .038+.006*abs(k)), .001, .9)], "8f4a30", 7, Y)
    put(m, part, add(at, (0, .008, .008)), spin(Y, -.55))
    plainly(m, 0)
    save(m, "bake_autumn")


def bake_winter():
    m = Relief()
    # Spiced stars with an almond or a ring of white icing.
    spots = ((-.225, -.115, 0, .2), (-.215, .0, 0, .9), (-.225, .115, 0, .5), (-.105, -.075, 0, .4), (-.1, .06, 0, 1.2), (-.165, -.03, 1, .1), (-.155, .085, 1, .75))
    for i, (x, z, layer, t) in enumerate(spots):
        part = Relief()
        slab_on(part, 0, .0135, [(a*.122, b*.122) for a, b in star(5, .56, 70)], "b87440", .0045, .0025, lambda k, a: mul(mix(paint("bd7a45"), paint("94552f"), .7*smooth(.7, 1, k)), 1.04+.05*sin(7*a+11*k)))
        if i % 2 == 0:
            piping(part, [(.8*a*.122, .0158, .8*b*.122) for a, b in star(5, .56, 60)], "fdf6e8", .0022)
            for k in range(5):
                a = k*tau/5
                part.sweep([((.004*sin(a), .0165, .004*cos(a)), .0018, 1), ((.026*sin(a), .0162, .026*cos(a)), .0012, 1)], "fdf6e8", 6, Y)
        else:
            for k in range(5):
                a = k*tau/5
                part.sweep([((.008*sin(a), .015, .008*cos(a)), .0015, .9), ((.018*sin(a), .0168, .018*cos(a)), .0052, 1.05), ((.03*sin(a), .0155, .03*cos(a)), .001, 1)], "e6c08a", 8, Y)
        put(m, part, (x, GOODS+.0157*layer, z), spin(X, .035*layer), spin(Y, t))
    # A long loaf with seeds in its crust and three slashes that opened in the oven.
    part = Relief()
    n, rows = 56, 34
    last = None
    slashes = (-.075, 0, .075)

    def crust(t, a):
        u = -.15+.3*t
        e = sin(pi*t)**.5
        w, h = .062*e, .078*e
        y = h*max(-.42, sin(a)*(1 if sin(a) > 0 else .6))
        z = w*cos(a)*(1.0 if y > 0 else 1-.25*(y/h/.42)**2 if h else 1)
        gash = 0
        for q in slashes:
            off = abs(u-q-.45*z)
            gash = max(gash, smooth(.014, .003, off)*smooth(.75, .35, abs(cos(a)))*(sin(a) > 0))
        lip = 0
        for q in slashes:
            off = u-q-.45*z
            lip = max(lip, smooth(.02, .014, abs(off))*smooth(.008, .014, abs(off))*smooth(.75, .35, abs(cos(a)))*(sin(a) > 0))
        return (z, y+h*.42-.012*gash+.006*lip, u), gash, lip
    for i in range(rows*2+1):
        t = .004+.992*i/(rows*2)
        ring = []
        for j in range(n):
            p, gash, lip = crust(t, j*tau/n)
            c = mix(mix(paint("bb7238"), paint("d89a58"), .5+.5*noise.noise(mul(p, 21))), paint("f3dba8"), max(gash*.95, 0))
            c = mix(c, paint("96562e"), .5*lip)
            ring.append(part.point(p, mul(c, 1.04)))
        if last:
            part.strip(last, ring)
        else:
            part.cap(ring[::-1])
        last = ring
    part.cap(last)
    for i in range(110):
        t, a = .08+.84*((i*.7549) % 1), .35+2.45*((i*.5698) % 1)
        p, gash, lip = crust(t, a)
        if gash > .1:
            continue
        q = crust(t, a+.05)[0]
        out = unit((p[0], p[1]-.03, 0))
        along = unit(add(mul(unit(sub(q, p)), cos(i*2.1)), (0, 0, sin(i*2.1))))
        part.sweep([(add(p, mul(along, -.0045), mul(out, -.0005)), .0009, .9), (add(p, mul(out, .001)), .0021, 1.05), (add(p, mul(along, .0045), mul(out, -.0005)), .0007, 1)], ("f0dcae", "e4c88c", "6e5744", "f3e3bd")[i % 4], 5, out)
    put(m, part, (.135, GOODS-.001, 0), spin(Y, .14))
    # A bow of string with a sprig of fir, for giving.
    plainly(m, 0)
    save(m, "bake_winter")


def chili(m, at, way, size, color):
    """A pointed pod that bends, under a green cap."""
    way = unit(way)
    side = unit(cross(way, Z if abs(way[2]) < .8 else X))
    path = [(add(at, mul(way, size*t), mul(side, size*.16*t*t)), size*r, s) for t, r, s in ((0, .06, .8), (.06, .11, 1), (.25, .125, 1.04), (.55, .095, 1.03), (.82, .05, 1.05), (1, .008, 1.1))]
    m.sweep(finer_path(path, 2), color, 10, side)
    m.sweep([(add(at, mul(way, -size*.16)), size*.028, .9), (add(at, mul(way, -size*.03)), size*.03, .95), (add(at, mul(way, size*.0)), size*.1, 1), (add(at, mul(way, size*.09)), size*.12, 1.05), (add(at, mul(way, size*.1)), size*.09, .8)], "7a9050", 9, side)


def jar(m, at, r, h, color, fill=None, label=None, mark=None, turn=0.0, stopper="cork", neck=.72):
    """A corked jar. With "fill", what is inside shows through frosted glass up to three quarters."""
    part = Relief()

    def look(p, a, i, c):
        if fill:
            y = p[1]/h
            wave = .62+.03*sin(3*a)
            grit = .07*sin(29*a+3*sin(90*p[1]))*sin(260*p[1])
            c = mix(mul(paint(fill), .92+grit+.1*y), c, smooth(wave-.02, wave+.03, y))
            c = mix(c, paint("eef4ea"), .4*max(0, cos(a-2.1))**14*smooth(.05, .2, y)*smooth(.95, .8, y))
        return p, mul(c, 1+.03*sin(2*a+8*p[1]))
    soft(part, O, [(0, r*.8, .7), (h*.03, r*.95, .88), (h*.1, r, .97), (h*.5, r*1.02, 1), (h*.72, r*.98, 1.02), (h*.82, r*.82, 1), (h*.87, r*neck, .95), (h*.93, r*neck, 1), (h*.96, r*(neck+.1), 1.06), (h, r*(neck+.08), 1.1), (h*.995, r*(neck-.1), .8)], color, 22, 2, deform=look)
    clean(part)
    first = len(part.points)
    if stopper == "cork":
        part.profile((0, h*.97, 0), [(0, r*(neck-.08), .8), (.004, r*(neck-.06), .95), (.018, r*(neck+.01), 1.04), (.021, r*(neck-.06), 1.08), (.0215, r*.02, 1.02)], "cfa36c", 20, deform=lambda p, a, i, c: (p, mul(c, 1+.07*sin(7*a+500*p[1]))))
    elif stopper == "cloth":
        def pleat(p, a, i, c):
            k = 1+(.07*sin(13*a) if i in (0, 1) else 0)
            return (p[0]*k, p[1]+(.0016*sin(13*a) if i == 0 else 0), p[2]*k), mul(c, 1+.12*sin(13*a)*(i < 2))
        part.profile((0, h*.93, 0), [(-.013, r*(neck+.36), .85), (-.004, r*(neck+.2), .95), (.004, r*(neck+.08), .85), (h*.06, r*(neck+.14), 1.05), (h*.085, r*(neck-.05), 1.1), (h*.09, r*.02, 1.08)], "c98f80" if color != "c98f80" else "8fa79a", 52, deform=pleat)
        hoop(part, [(((r*(neck+.13))*cos(a), h*.93+.004, (r*(neck+.13))*sin(a)), .0024, 1) for a in (i*tau/26 for i in range(26))], ROPE, 6)
    else:
        # A wooden lid with a knob.
        part.profile((0, h*.985, 0), [(0, r*(neck+.02), .8), (.002, r*(neck+.18), .9), (.009, r*(neck+.2), 1.03), (.013, r*(neck+.1), 1.05), (.015, r*.22, .95), (.02, r*.2, 1), (.026, r*.32, 1.06), (.032, r*.2, 1.08), (.0335, r*.02, 1.08)], "b07a48", 24)
    if label:
        # Paper pasted around the front, a little crooked.
        wide, tall = label
        lift = r*1.02+.0016
        grid = [[part.point((lift*sin(u), h*.43+v*tall/2+.03*u*r, lift*cos(u)), paint("f3e6c8", .96+.05*v)) for u in (-wide/r/2+wide/r*j/8 for j in range(9))] for v in (-1, -.35, .35, 1)]
        for a, b in zip(grid, grid[1:]):
            for j in range(8):
                part.faces += [(a[j], a[j+1], b[j+1]), (a[j], b[j+1], b[j])]
        if mark:
            part.plane((0, h*.43, lift-.0005), X, Y)
            mark(part, min(wide, tall)*.4)
            part.plane()
    plainly(part, first)
    put(m, part, at, spin(Y, turn))


def spice_shelf():
    m = Relief()
    wall, wide = -.09, .95
    # Two boards between sides that are cut like a wave, with a rail that keeps the jars in.
    for s in (-1, 1):
        side_on(m, .452*s)
        first = len(m.points)
        edge = [(-wall, .0), (-wall-.03, .0), (-wall-.06, .012), (-wall-.085, .05), (-wall-.12, .09), (-wall-.165, .115), (-wall-.176, .15), (-wall-.165, .19), (-wall-.13, .24), (-wall-.125, .29), (-wall-.16, .33),
                (-wall-.168, .36), (-wall-.15, .4), (-wall-.1, .44), (-wall-.07, .49), (-wall-.035, .53), (-wall, .54)]
        outline = [p[:2] for p in finer([(*p, 0) for p in edge], 3)]
        shaped(m, outline, -.012, .012, "b07846", .006)
        grained(m, first, "upright", .3+.2*s)
    m.plane()
    for i in range(6):
        x = (i-2.5)*.148
        board(m, x, .29, .1465, .46, wall, wall+.012, ("c98f55", "b97f48", "d09a60")[i % 3], .15+.29*i, "upright", .008)
    bowed(m, span(-.44, .44, 31), lambda x: .465, lambda x: .5+.045*cos(x*3.4)**2, lambda x: wall+.021, .018, "a86f40", .5)
    for k, y in enumerate((.125, .335)):
        flat(m, y)
        board(m, 0, -(wall+.075), .885, .142, -.018, 0, HONEY, .3+.4*k, "board", .012)
        m.plane()
        first = len(m.points)
        z = wall+.142
        m.sweep([((x, y+.028+.001*sin(9*x), z), .0062, .98+.03*sin(20*x)) for x in span(-.447, .447, 12)], "b98a4e", 9, Y)
        plainly(m, first)
    z = wall+.072
    first = len(m.points)

    def herb(p, r):
        for a in (.6, pi/2, pi-.6):
            sprig(p, r*.5*cos(a), r*(.5*sin(a)-.3), 0, a, r*.5, r*.19, "6d8b50", .0014)

    def dot(color):
        return lambda p, r: [sprig(p, r*.4*cos(a), r*.4*sin(a), 0, a, r*.38, r*.24, color, .0016) for a in (.5, 2.6, 4.7)]
    row = ((-.375, .044, .125, "b5654a", None, "cloth", None, None), (-.272, .036, .108, "cddbd2", "a8452f", "cork", (.036, .034), dot("a8452f")), (-.18, .042, .138, "efe3c8", None, "lid", (.042, .04), herb),
           (-.078, .034, .1, "cddbd2", "d59a35", "cork", (.034, .03), dot("d59a35")), (.018, .046, .118, "7f9a96", None, "cork", None, None), (.122, .035, .128, "cddbd2", "7a8a4c", "cork", (.036, .034), herb),
           (.215, .04, .1, "c98f80", None, "cloth", (.038, .03), dot("8a4f68")),
           (.308, .043, .132, "cddbd2", "8d5a3a", "lid", (.042, .036), herb), (.392, .032, .096, "a87a92", None, "cork", None, None))
    for i, (x, r, h, color, fill, top, label, mark) in enumerate(row):
        jar(m, (x, .3352, z+.004*sin(5*i)), r, h*.98, color, fill, label, mark, .14*sin(3*i), top)
    row = ((-.36, .04, .108, "cddbd2", "6b4a36", "cork", (.036, .034), dot("6b4a36")), (-.255, .047, .14, "8a9f78", None, "lid", None, None), (-.15, .036, .115, "cddbd2", "e0b468", "cork", (.036, .032), dot("d59a35")),
           (-.052, .042, .13, "b5654a", None, "cork", (.044, .038), herb), (.05, .038, .098, "cddbd2", "a9b06c", "cork", (.036, .03), herb))
    for i, (x, r, h, color, fill, top, label, mark) in enumerate(row):
        jar(m, (x, .1252, z+.004*sin(4*i+1)), r, h, color, fill, label, mark, -.12*sin(3*i+1), top)
    # A mortar with its pestle fills the gap.
    at = (.165, .1252, z)
    soft(m, at, [(0, .026, .7), (.004, .032, .9), (.012, .027, .95), (.02, .034, 1), (.045, .046, 1.03), (.056, .05, 1.08), (.058, .046, 1), (.045, .038, .8), (.022, .02, .7), (.02, .002, .7)], "b9b2a4", 30, 2)
    m.sweep([(add(at, p), r, s) for p, r, s in (((-.012, .03, .006), .008, .8), ((-.006, .036, .004), .0115, .95), ((.018, .066, -.006), .0072, 1), ((.04, .095, -.018), .0088, 1.05), ((.045, .101, -.02), .004, 1.05))], "cbb28c", 11, Z)
    # Three nutmegs lie beside it.
    for i, (x, dz) in enumerate(((.24, .02), (.268, -.004), (.245, -.022))):
        m.sweep([((x-.015, .137, z+dz), .003, .85), ((x-.009, .137, z+dz), .0105, .95), ((x, .1375, z+dz), .0125, 1), ((x+.009, .137, z+dz), .0105, 1.03), ((x+.015, .137, z+dz), .003, .95)], ("8d6242", "9c7050", "7f5638")[i], 12, Y, deform=lambda p, a, j, c: (p, mul(c, 1+.12*sin(9*a+3*j))))
    # Chilies on a string from a peg at one side, bay from a peg at the other.
    for x in (-.4, .345):
        m.sweep([((x, .098, wall+.02), .009, .85), ((x, .1, wall+.1), .0075, 1), ((x, .104, wall+.16), .0085, 1.05), ((x, .1045, wall+.166), .004, 1)], "d9b07a", 10, X)
    plainly(m, first)
    first = len(m.points)
    x, zz = -.4, wall+.148
    m.sweep([((x, .118, zz), .0024, .9), ((x+.001, .05, zz), .0026, 1), ((x-.001, -.0, zz), .0026, 1), ((x, -.115, zz), .0024, 1)], ROPE, 6, X)
    hoop(m, [((x, .106+.0125*sin(b), zz+.0125*cos(b)), .0024, 1) for b in (i*tau/14 for i in range(14))], ROPE, 6, X)
    for i in range(17):
        a = i*GOLDEN
        chili(m, (x+.007*cos(a), .062-.0098*i, zz+.007*sin(a)), (.62*cos(a), -.75, .62*sin(a) if sin(a) > -.4 else -.25), .056+.008*sin(5*i), ("c23a2e", "b32f2a", "d14f33", "9f2a2a")[i % 4])
    x = .345
    knot = (x, .052, zz)
    hoop(m, [((x+.0, .08+.028*sin(b), zz+.013*cos(b)), .0024, 1) for b in (i*tau/18 for i in range(18))], ROPE, 6, X)
    for i in range(6):
        a = i*GOLDEN
        tip = add(knot, (.05*cos(a)*(.5+.1*(i % 3)), -.105-.022*(i % 3), .034*sin(a)))
        path = bend([add(knot, (-.008*cos(a), .026, -.008*sin(a))), knot, add(mul(knot, .5), mul(tip, .5), (.006*cos(a), 0, .006*sin(a))), tip], 2)
        m.sweep([(p, .0022, .95) for p in path], "7d6a44", 5, X)
        for k in range(5):
            p = add(mul(knot, .78-.19*k), mul(tip, .22+.19*k))
            b = a+k*2.4
            leaf(m, p, (.75*cos(b), -.85, .75*sin(b) if sin(b) > -.3 else .2), .048, .22, ("73905a", "869f68", "647f4e")[(i+k) % 3], (cos(b), .4, sin(b)), curl=.12, rows=6, columns=4, veins=0)
    for k in range(3):
        hoop(m, [(add(knot, (.0105*cos(b), .0045*(k-1), .0105*sin(b))), .0028, .92+.08*k) for b in (i*tau/14 for i in range(14))], ROPE, 6)
    clean(m, first)
    # The tips of the bay are the lowest, and lie at the origin.
    save(lowered(m), "spice_shelf")


CROCK = .262


def pear_skin(p, h):
    """Olive green that ripens to gold, with a rosy cheek towards the front right."""
    way = unit((p[0], 0, p[2])) if abs(p[0])+abs(p[2]) > 1e-6 else X
    soft_ = noise.noise((way[0]*1.7, h*8, way[2]*1.7))
    c = mix(paint("6f7f35"), paint("ad8b3a"), smooth(-.5, .9, way[0]*.6+way[2]*.5+.5*soft_))
    cheek = 1-sqrt((acos(max(-1, min(1, way[0]*.8+way[2]*.6)))/1.25)**2+((h-.105)/.125)**2)
    return mix(c, paint("a0403c"), max(0, min(1, 1.15*cheek+.1*soft_))**.75)


def freckles(m, at, spots):
    """Russet freckles, each a thin patch that follows the skin. "at" gives a place for an angle, a height and a lift."""
    for i, (a, h, size) in enumerate(spots):
        rings = []
        reach = max(.03, sqrt(sum(k*k for k in (at(a, h, 0)[0], at(a, h, 0)[2]))))
        for k, lift in ((.3, .0011), (.7, .001), (1, .0002)):
            rings.append([at(a+size*k*cos(b)*(1+.2*sin(2*b+i))/reach, h+size*k*sin(b)*(1+.15*cos(3*b+i)), lift) for b in (j*tau/14 for j in range(14))])
        p = at(a, h, 0)
        patch(m, rings, "7a5426", (1, 1, .95), (p[0], .2, p[2]))


def cookie(m, at, r, *turns, seed=0):
    part = Relief()
    soft(part, O, [(0, r*.7, .75), (.002, r*.95, .9), (.007, r*1.0, .98), (.0115, r*.88, 1.04), (.0135, r*.5, 1.06), (.0138, r*.03, 1.05)], "d6a061", 26, 2,
         deform=lambda p, a, i, c: ((p[0]*(1+.03*sin(5*a+seed)), p[1]+.0008*sin(4*a+i), p[2]*(1+.03*cos(4*a+seed))), mul(c, 1.05+.05*sin(9*a+5*i+seed))))
    for k in range(6):
        a, d = k*GOLDEN+seed, r*.75*sqrt((k+.4)/6)
        ball(part, (d*cos(a), .0128, d*sin(a)), (.0052, .0032, .0042), ("6e4a36", "a83244")[k % 3 == 0], 7)
    plainly(part, 0)
    put(m, part, at, *turns)


def cookie_crock():
    m = Relief()
    band = (.214, .247)

    def shape(x, h, z):
        a = atan2(-z, x)
        k = 1+.022*cos(5*a+.4)*smooth(.02, .08, h)*smooth(.3, .12, h)
        return x*k+.006*sin(h*9), h, z*k

    def skin(p, a, i, c):
        h = p[1]
        if i > 48:
            tint = paint("a86f4c")
        elif h > .2565:
            tint = paint("3a2822")
        elif h > band[0] and h < band[1]:
            tint = paint("dcc79c")
        else:
            tint = pear_skin(p, h)
        return shape(*p), mul(tint, sum(c)/3)
    outer = finer([(0, .055, .68), (.003, .07, .8), (.012, .092, .9), (.04, .131, .96), (.085, .156, 1), (.125, .156, 1.02), (.165, .137, 1.03), (.205, .112, 1.03), (.24, .098, 1.03), (.256, .0945, 1.03)], 5)
    outer += [(.2575, .092, .8), (.2612, .089, .8), (.261, .084, .8)]
    rows = outer+finer([(.24, .083, .75), (.2, .096, .6), (.16, .115, .5), (.1, .12, .45), (.05, .08, .45), (.045, .003, .45)], 2)
    m.profile(O, rows, "ffffff", 56, deform=skin)

    def at(a, h, lift):
        """A place on the skin. The angle starts at the front and goes to the right."""
        for (h0, r0, _), (h1, r1, _) in zip(outer, outer[1:]):
            if h0 <= h <= h1:
                break
        k = (h-h0)/max(1e-9, h1-h0)
        out = unit((1, -(r1-r0)/max(1e-9, h1-h0), 0))
        q = r0+(r1-r0)*k+lift*out[0]
        x, y, z = shape(q*sin(a), h, q*cos(a))
        return x, y+lift*out[1], z
    # A raised edge above and below the glazed band, and strokes of the brush in it.
    for h, size in ((band[0], .0042), (band[1], .0036)):
        hoop(m, [(at(a, h, .0008), size*(1+.08*sin(5*a)), .97+.05*sin(3*a)) for a in (i*tau/80 for i in range(80))], "8a5a30", 8)
    for i in range(16):
        a = i*tau/16
        for s_ in (-1, 1):
            m.sweep([(at(a+t*.13, (band[0]+band[1])/2-.0085*s_+.017*s_*t, .0004), w, k) for t, w, k in ((.06, .0008, .95), (.35, .0025, 1), (.7, .0027, 1), (.97, .0007, 1.05))], "7b8a4a" if s_ > 0 else "a8553c", 6, Y)
    # A twig with three leaves in relief on the shoulder.
    twig_ = [(-.62, .197), (-.45, .192), (-.25, .181), (-.05, .166), (.08, .152)]
    m.sweep([(at(a, h, .0015), .0034-.0004*i, .9+.04*i) for i, (a, h) in enumerate(finer([(a, h) for a, h in twig_], 4)[::2])], "6e4a2c", 8, Y)
    for a0, h0, turn, long, wide in ((-.5, .192, -2.25, .078, .021), (-.24, .181, -1.72, .086, .024), (.07, .153, -.95, .074, .0215)):
        base = at(a0, h0, 0)
        reach = sqrt(base[0]**2+base[2]**2)+.02

        def relief(u, v):
            s_ = 2*v-1
            w = wide*sin(pi*(.04+.94*u**.8))**.75*s_
            x, y = long*u*cos(turn)-w*sin(turn), long*u*sin(turn)+w*cos(turn)
            lift = -.0006+.0062*(1-abs(s_)**2.2)*sin(pi*(.06+.9*u))**.6-.0022*max(0, 1-abs(s_)*7)-.0007*max(0, cos(tau*(4.5*(u-.2*abs(s_)))))**4
            return at(a0+x/reach, max(.012, h0+y), lift)

        def green(u, v):
            s_ = abs(2*v-1)
            return mul(paint("4e6b33"), .86+.16*u+.3*max(0, 1-s_*7)+.14*max(0, cos(tau*(4.5*(u-.2*s_))))**6*(s_ > .1)-.12*s_**4)
        sheet(m, 18, 12, lambda u, v: relief(u, 1-v), green, False)
    freckles(m, at, [((i*GOLDEN+1.1) % tau, .045+.145*((i*.7549+.2) % 1), .0034+.0036*((i*.618) % 1)) for i in range(26) if not (-.75 < ((i*GOLDEN+1.1+pi) % tau)-pi < .4 and (i*.7549+.2) % 1 > .25)])
    # Cookies to the brim.
    for i in range(9):
        a = i*GOLDEN
        cookie(m, (.03*cos(a), .18+.0062*i, .03*sin(a)), .042, spin(Z, .3*cos(2.2*i)), spin(X, .3*sin(1.7*i)), seed=i)
    cookie(m, (-.012, .222, .008), .04, spin(X, -1.05), spin(Y, .5), seed=3)
    cookie(m, (.024, .224, -.022), .04, spin(X, -.85), spin(Y, 2.2), seed=5)
    clean(m)
    save(m, "cookie_crock")

    # The lid is the neck of the pear, with its stalk for a grip. Its thick rim stands off the jar by a dark gap.
    m = Relief()

    def bent(x, h, z):
        a = atan2(-z, x)
        k = 1+.018*cos(5*a+.4)
        return x*k+.006*sin((h+CROCK)*9)-.0042+.06*max(0, h-.02)**1.4, h, z*k

    def neck(p, a, i, c):
        h = p[1]
        tint = paint("a86f4c") if i < 3 else paint("3a2822") if h < .0042 else pear_skin(p, h+CROCK)
        return bent(*p), mul(tint, sum(c)/3)
    dome = finer([(.0225, .0935, .82), (.026, .0885, .98), (.045, .0765, 1.02), (.066, .056, 1.04), (.08, .034, 1.05), (.085, .017, 1), (.081, .006, .8)], 4)
    m.profile(O, [(-.014, .003, .7), (-.014, .06, .75), (-.012, .0765, .8), (-.001, .078, .8), (.0035, .0865, .8), (.004, .094, .8), (.0055, .0995, .9), (.009, .1035, .98), (.0145, .104, 1.03), (.0195, .1005, 1.06), (.022, .0965, 1.02)]+dome, "ffffff", 52, deform=neck)

    def above(a, h, lift):
        for (h0, r0, _), (h1, r1, _) in zip(dome, dome[1:]):
            if h0 <= h <= h1:
                break
        k = (h-h0)/max(1e-9, h1-h0)
        out = unit((1, -(r1-r0)/max(1e-9, h1-h0), 0))
        q = r0+(r1-r0)*k+lift*out[0]
        x, y, z = bent(q*sin(a), h, q*cos(a))
        return x, y+lift*out[1], z
    freckles(m, above, [((i*GOLDEN+.4) % tau, .034+.034*((i*.7549) % 1), .003+.0026*((i*.618) % 1)) for i in range(8)])
    top = (.0005, .078, 0)
    m.sweep(finer_path([(top, .0078, .8), (add(top, (.004, .02, .002)), .0072, .95), (add(top, (.014, .045, .003)), .0075, 1), (add(top, (.028, .064, .002)), .0095, 1.05), (add(top, (.033, .068, .001)), .004, 1)]), "80583a", 12, Z)
    blade(m, add(top, (.004, .017, .003)), add(top, (-.085, .03, .045)), .025, "5f7f3a", curl=.2, fold=.3, veins=6, rows=16, columns=10)
    clean(m)
    hung(m, "cookie_crock_lid", CROCK)


# --- Up above ------------------------------------------------------------------------------

def twist(m, points, r, color=ROPE, turns=40, n=6):
    """A rope of two strands. "turns" is how many to a unit of length, "points" a line without sharp corners."""
    lengths = [0]
    for a, b in zip(points, points[1:]):
        lengths.append(lengths[-1]+sqrt(sum(k*k for k in sub(b, a))))
    count = max(4, round(lengths[-1]*turns*4))
    dense = []
    j = 0
    for i in range(count+1):
        at = lengths[-1]*i/count
        while j < len(points)-2 and lengths[j+1] < at:
            j += 1
        k = (at-lengths[j])/max(1e-9, lengths[j+1]-lengths[j])
        dense.append(add(mul(points[j], 1-k), mul(points[j+1], k)))
    way = unit(sub(points[-1], points[0]))
    ref = X if abs(way[0]) < .8 else Z
    for strand in (0, pi):
        path = []
        for i, p in enumerate(dense):
            along = unit(sub(dense[min(i+1, count)], dense[max(i-1, 0)]))
            side = unit(cross(along, ref))
            up = cross(side, along)
            a = i*pi/2+strand
            path.append((add(p, mul(side, r*.5*cos(a)), mul(up, r*.5*sin(a))), r*.62, .97+.06*cos(a)))
        m.sweep(path, color, n, ref)


def wound(m, at, axis, r, thick, count, color=ROPE, n=18):
    """Some turns of cord around a rod."""
    axis = unit(axis)
    side = unit(cross(axis, X if abs(axis[0]) < .8 else Y))
    up = cross(side, axis)
    for k in range(count):
        c = add(at, mul(axis, (k-(count-1)/2)*thick*1.8))
        hoop(m, [(add(c, mul(side, r*cos(b)), mul(up, r*sin(b)), mul(axis, .3*thick*sin(b+k))), thick, .92+.1*(k % 2)) for b in (i*tau/n for i in range(n))], color, 6, axis)


LAMPS = ((pi/2+.35, -.66, .118, "d98f6c"), (pi/2+.35+tau/3, -.735, .11, "e6c890"), (pi/2+.35+2*tau/3, -.845, .122, "b7705f"))
LAMP_HOOP = (-.34, .25)


def lamp_form(t, r):
    """The radius of a shade and how far it is below its top, for a share down its side."""
    return r*(.2+.86*sin(pi*(.04+.6*t))**.8*(1-.12*t)+.1*smooth(.75, 1, t)), 1.62*r*(t+.05*sin(pi*t))


def ceiling_lamp():
    m = Relief()
    y, q = LAMP_HOOP
    # A turned rose on the ceiling and an iron hook.
    m.profile(O, [(-.034, .012, .7), (-.032, .03, .9), (-.024, .046, 1), (-.012, .058, 1), (-.004, .066, 1.03), (0, .064, .9)], OAK, 30)
    grained(m, 0, "board", .3)
    first = len(m.points)
    m.sweep(finer_path([((0, -.03, 0), .0065, .9), ((0, -.052, 0), .0065, 1), ((.014, -.066, 0), .0065, 1), ((.014, -.084, 0), .0065, 1), ((0, -.095, 0), .0065, 1), ((-.014, -.086, 0), .006, 1), ((-.015, -.074, 0), .003, 1)]), IRON, 9, Z)
    # Three rods of willow bent into one hoop, bound in four places.
    for k in range(3):
        hoop(m, [((q+.011*cos(3*a+k*tau/3))*cos(a), y+.011*sin(3*a+k*tau/3)+.004*sin(2*a), (q+.011*cos(3*a+k*tau/3))*sin(a)) and
                 (((q+.011*cos(3*a+k*tau/3))*cos(a), y+.011*sin(3*a+k*tau/3)+.004*sin(2*a), (q+.011*cos(3*a+k*tau/3))*sin(a)), .0105+.001*sin(5*a+k), .95+.05*sin(9*a+k)) for a in (i*tau/84 for i in range(84))],
             (WILLOW, WILLOW_DARK, "a87f45")[k], 8)
    for i in range(3):
        a = LAMPS[i][0]+pi/3
        p = (q*cos(a), y+.004*sin(2*a), q*sin(a))
        twist(m, [(.006*cos(a), -.09, .006*sin(a)), add(p, (0, .018, 0))], .0075)
        wound(m, p, (-sin(a), 0, cos(a)), .0245, .0055, 5)
    # A few leaves of ivy have been wound in.
    for i in range(26):
        a = i*tau/26+.1*sin(5*i)
        if i % 9 in (7, 8):
            continue
        p = (q*cos(a), y+.012, q*sin(a))
        way = (cos(a)*(.7*(-1)**i)-.5*sin(a), .25*sin(3*i)-.1, sin(a)*(.7*(-1)**i)+.5*cos(a))
        blade(m, p, add(p, mul(unit(way), .052+.008*sin(4*i))), .021, ("5f8a4a", "7a9f56", "6c9450")[i % 3], (.2*cos(a), 1, .2*sin(a)), curl=.12, veins=0, rows=7, columns=4, heart=.4, point=1.2)
    hoop(m, [((q+.02*cos(9*a))*cos(a), 0, 0) and (((q+.018*cos(8*a))*cos(a), y+.018*sin(8*a), (q+.018*cos(8*a))*sin(a)), .0032, 1) for a in (i*tau/120 for i in range(120))], "6d7a45", 5)
    for i, (a, low, r, color) in enumerate(LAMPS):
        x, z = q*cos(a), q*sin(a)
        top = low+lamp_form(1, r)[1]+.012
        twist(m, [(x, y+.0, z), (x+.002, (y+top)/2, z), (x, top+.018, z)], .008)
        wound(m, (x, y+.004*sin(2*a), z), (-sin(a), 0, cos(a)), .0245, .0055, 4)
        # A wooden cap like the ring of a poppy pod.
        m.profile((x, top, z), [(-.006, r*.2, .7), (-.004, r*.34, .85), (.004, r*.36, 1), (.012, r*.24, 1.02), (.022, r*.15, 1), (.03, r*.14, 1.05), (.034, r*.05, 1)], "9c6a42", 20)
        # Petals of waxed linen over the upper part of the shade, each sewn to a wire rib.
        for k in range(5):
            mid = k*tau/5+i
            lean = .16*(-1)**k

            def petal(u, v, mid=mid, x=x, z=z, r=r, top=top, k=k):
                s = 2*v-1
                reach = .74-.3*abs(s)**2.6+.03*sin(5*s+k)
                t = .02+reach*u
                rad, down = lamp_form(t, r)
                b = mid+s*.74
                out = rad+.0045+.0035*s+.012*u**4
                return x+out*cos(b), top-down, z+out*sin(b)

            def dyed(u, v, color=color):
                s = abs(2*v-1)
                return mul(mix(paint(color), paint("f4e6c6"), .5*smooth(.55, .0, u)), .9+.12*u+.07*max(0, 1-9*s)-.05*max(0, cos(tau*(4*u+2.5*s)))**6)
            sheet(m, 10, 10, petal, dyed, False, back=.0022)
        for k in range(10):
            b = k*tau/10+i
            m.sweep([((x+(lamp_form(t, r)[0]+.0008)*cos(b), top-lamp_form(t, r)[1], z+(lamp_form(t, r)[0]+.0008)*sin(b)), .0022, 1) for t in (j/12 for j in range(13))], "a9764a", 5, Y)
        rad, down = lamp_form(1, r)
        hoop(m, [((x+rad*cos(b), top-down, z+rad*sin(b)), .0042, 1) for b in (j*tau/40 for j in range(40))], "a9764a", 7)
    clean(m, first)
    hung(m, "ceiling_lamp")

    # What glows: the linen under the petals, and a round bulb in it.
    m = Relief()
    for i, (a, low, r, color) in enumerate(LAMPS):
        x, z = q*cos(a), q*sin(a)
        top = low+lamp_form(1, r)[1]+.012

        def shade(u, v, inside=0.0, x=x, z=z, r=r, top=top):
            rad, down = lamp_form(u, r)
            b = v*tau
            return x+(rad-inside)*cos(b), top-down, z+(rad-inside)*sin(b)
        sheet(m, 16, 40, lambda u, v: shade(1-u, v), lambda u, v: paint("fbe6b4"))
        sheet(m, 16, 40, lambda u, v: shade(u, v, .004), lambda u, v: paint("fbe6b4"))
        soft(m, (x, top-1.15*r, z), [(-.3*r, .003, 1), (-.27*r, .14*r, 1), (0, .3*r, 1), (.26*r, .2*r, 1), (.5*r, .1*r, 1), (.85*r, .09*r, 1)], "fff0c8", 18, 2)
    clean(m)
    save(m, "ceiling_lamp_pane")


DRY_HOOP = (-.27, .385)


def statice(m, root, tip, color, seed):
    """Branched, winged stems with crowded papery cups on one side."""
    way = unit(sub(tip, root))
    side = unit(cross(way, Z if abs(way[2]) < .8 else X))
    over = cross(side, way)
    m.cord([root, tip], .0026, "7f9468", 5, side)
    for k in range(4):
        a = k*GOLDEN+seed
        fork = add(tip, mul(way, -.012-.011*k))
        end = add(fork, mul(way, .034), mul(side, .021*cos(a)), mul(over, .021*sin(a)))
        m.cord([fork, end], .0018, "7f9468", 4, side)
        for j in range(5):
            b = j*GOLDEN+k
            q = add(end, mul(way, .003*(j % 3)), mul(side, .0075*cos(b)), mul(over, .0075*sin(b)))
            out = unit(add(way, mul(side, .8*cos(b)), mul(over, .8*sin(b))))
            clump(m, q, out, out, .0125, .0062, (color, color, "f3ead8")[(j+k) % 3])


def poppy_pod(m, at, way, size):
    """A ribbed pod under its flat crown."""
    way = unit(way)
    m.profile(at, [(-size*1.1, size*.08, .85), (-size*.92, size*.1, .9), (-size*.85, size*.3, .95), (-size*.5, size*.78, 1), (0, size*.92, 1.03), (size*.42, size*.7, 1), (size*.62, size*.42, .9)], "b3a077", 18, way,
              ref=X if abs(way[0]) < .8 else Y, deform=lambda p, a, i, c: (p, mul(c, 1+.09*cos(9*a))))
    m.profile(add(at, mul(way, size*.6)), [(0, size*.4, .8), (size*.08, size*.72, .95), (size*.17, size*.76, 1.06), (size*.2, size*.4, 1.0), (size*.17, size*.03, .9)], "9a855c", 20, way,
              ref=X if abs(way[0]) < .8 else Y, deform=lambda p, a, i, c: (add(p, mul(sub(p, add(at, mul(way, size*.7))), .1*cos(10*a)*(i in (1, 2)))), mul(c, 1+.1*cos(10*a))))


def dried_hoop():
    m = Relief()
    y, q = DRY_HOOP
    for k in range(2):
        hoop(m, [(((q+.009*cos(4*a+k*pi))*cos(a), y+.009*sin(4*a+k*pi), (q+.009*cos(4*a+k*pi))*sin(a)), .0115+.001*sin(7*a), .95+.06*sin(11*a+k)) for a in (i*tau/76 for i in range(76))], (WILLOW, WILLOW_DARK)[k], 7)
    # Cords from one ring in the middle.
    hoop(m, [((.016*cos(b), -.02+.018*sin(b), 0), .0045, 1) for b in (i*tau/18 for i in range(18))], IRON, 7, Z)
    for i in range(3):
        a = i*tau/3+.25
        p = (q*cos(a), y, q*sin(a))
        twist(m, [(.004*cos(a), -.036, .004*sin(a)), add(p, (0, .012, 0))], .007, turns=28)
        wound(m, p, (-sin(a), 0, cos(a)), .0215, .006, 4, n=14)
    wound(m, (0, -.042, 0), Y, .0105, .0045, 3)
    kinds = ("lavender", "straw", "wheat", "statice", "poppy", "lavender", "straw", "statice")
    for i, kind in enumerate(kinds):
        a = i*tau/8+.65
        c, s = cos(a), sin(a)
        ring_ = (q*c, y, q*s)
        knot = (q*c, y-.062, q*s)
        # A loop of string holds each bunch to the hoop.
        hoop(m, [(add(ring_, (.022*cos(b)*c, -.023+.041*sin(b), .022*cos(b)*s)), .0028, 1) for b in (j*tau/20 for j in range(20))], ROPE, 5, (-s, 0, c))
        count = {"lavender": 9, "straw": 6, "wheat": 8, "statice": 8, "poppy": 7}[kind]
        for j in range(count):
            b = j*GOLDEN+i
            d = sqrt((j+.5)/count)
            long = {"lavender": .3, "straw": .27, "wheat": .24, "statice": .3, "poppy": .29}[kind]*(1.05-.2*d+.06*sin(5*j))
            spread = {"lavender": .05, "straw": .068, "wheat": .06, "statice": .062, "poppy": .066}[kind]
            tip = add(knot, (spread*d*cos(b), -long, spread*d*sin(b)))
            head = add(knot, (-.012*d*cos(b), .038+.008*sin(3*j), -.012*d*sin(b)))
            mid = add(knot, (.007*d*cos(b), 0, .007*d*sin(b)))
            way = unit(sub(tip, mid))
            m.cord([head, mid], .0022, HERB[j % 3], 5, X)
            if kind == "lavender":
                lavender(m, mid, tip, .058, j, 4, .009)
                continue
            if kind == "statice":
                statice(m, mid, tip, ("9a7fc0", "c98aa6")[i == 7], j)
                continue
            m.cord([mid, tip], .0025 if kind != "wheat" else .002, {"straw": "93a06c", "wheat": "c9a860", "poppy": "a59b6c"}[kind], 5, X)
            if kind == "straw":
                pair = (("d9743f", "eba052"), ("c4485a", "dd7a7a"), ("e2b04a", "f0cd74"))[(j+i) % 3]
                facing = unit(add(way, (.55*cos(b), 0, .55*sin(b))))
                across = unit(cross(facing, X if abs(facing[0]) < .8 else Z))
                up = cross(facing, across)
                for row, (n, out, rise) in enumerate(((11, 1, .28), (9, .78, .6), (6, .44, .85))):
                    for k in range(n):
                        e = k*tau/n+.3*row
                        w = add(mul(across, cos(e)), mul(up, sin(e)))
                        clump(m, add(tip, mul(w, .005)), facing, unit(add(mul(w, out), mul(facing, rise))), .027-.004*row, .0098, pair[row > 0])
                m.profile(tip, [(-.006, .003, .8), (.0, .0095, .95), (.01, .0085, 1), (.0135, .003, 1.05)], "c98a34", 9, facing)
            elif kind == "wheat":
                side = unit(cross(way, Z))
                over = cross(side, way)
                for k in range(18):
                    e = k*tau/3+(k//3)*.9
                    out = add(mul(side, cos(e)), mul(over, sin(e)))
                    clump(m, add(tip, mul(way, .012*(k//3)), mul(out, .0035)), out, unit(add(way, mul(out, .42))), .021, .0062, ("dcb866", "c99a4a", "e8c67c")[k % 3])
                for k in range(5):
                    e = k*tau/5
                    m.sweep([(add(tip, mul(way, .06)), .0011, .95), (add(tip, mul(way, .122), mul(side, .014*cos(e)), mul(over, .014*sin(e))), .0005, 1.1)], "e8c67c", 3, side)
            else:
                poppy_pod(m, add(tip, mul(way, .014)), way, .0215)
        wound(m, knot, Y, .0135, .0045, 3, ("c98f80", ROPE, "8fa79a")[i % 3], 12)
    plainly(m, 0)
    hung(m, "dried_hoop")


BIRDS = ((.33, -.14, 0), (-.33, -.2, 0), (0, -.17, .33), (0, -.27, -.33), (.15, -.31, 0), (0, -.15, -.14))


def paper_birds():
    m = Relief()
    # Two twigs of hazel, tied across each other.
    for k, (axis, side) in enumerate(((X, Z), (Z, X))):
        y = -.118-.013*k
        path = finer_path([(add(mul(axis, t), (0, y+.006*sin(5*t+k), 0), mul(side, .009*sin(8*t+2*k))), r, s) for t, r, s in ((-.375, .0045, .85), (-.365, .0072, 1), (-.2, .0085, .97), (0, .0095, 1), (.2, .0085, 1.02), (.355, .007, 1), (.375, .0045, 1.05))], 3)
        m.sweep(path, (HAZEL, "7a563b")[k], 10, Y, deform=lambda p, a, i, c: (p, mul(c, 1+.06*sin(3*a+i*1.7))))
        for j, t in enumerate((-.27, -.09, .11, .24)):
            p = add(mul(axis, t), (0, y+.006*sin(5*t+k), 0), mul(side, .009*sin(8*t+2*k)))
            e = (-1)**j
            m.sweep([(p, .006, .9), (add(p, mul(axis, .012), mul(side, .009*e), (0, .008, 0)), .005, 1), (add(p, mul(axis, .021), mul(side, .013*e), (0, .012, 0)), .0015, 1.1)], "a9835a", 7, Y)
        # Fresh cuts at both ends.
        for e in (-1, 1):
            q = add(mul(axis, .3752*e), (0, y+.006*sin(5*.375*e+k), 0), mul(side, .009*sin(8*.375*e+2*k)))
            m.profile(q, [(0, .0046, 1), (.0008, .0036, 1.1)], "e6c796", 9, mul(axis, e), ref=Y)
    for lean in (1, -1):
        way = unit((1, 0, lean))
        for j in range(3):
            c = mul(unit((1, 0, -lean)), .0045*(j-1))
            hoop(m, [(add(c, mul(way, .017*cos(b)), (0, -.1245+.0185*sin(b), 0)), .0024, .95+.05*j) for b in (i*tau/18 for i in range(18))], "f0e2c4", 5, unit((1, 0, -lean)))
    # The thread to the ceiling, and a loop of it wherever a bird hangs.
    m.cord([(0, 0, 0), (.001, -.05, 0), (0, -.108, 0)], .0024, "f0e2c4", 6, X)
    hoop(m, [((.009*cos(b), -.009+.009*sin(b), 0), .0022, 1) for b in (i*tau/14 for i in range(14))], "f0e2c4", 5, Z)
    for x, y, z in BIRDS:
        axis = X if abs(x) > .01 else Z
        k = 0 if axis == X else 1
        t = x if k == 0 else z
        c = add(mul(axis, t), (0, -.118-.013*k+.006*sin(5*t+k), 0), mul(Z if k == 0 else X, .009*sin(8*t+2*k)))
        wound(m, c, axis, .0098, .0019, 3, "f0e2c4", 12)
        m.cord([add(c, (0, -.009, 0)), (x, y-.004, z)], .0016, "f0e2c4", 5, X)
    clean(m)
    hung(m, "paper_birds")


def paper_bird():
    m = Relief()
    top = -.25

    def panel(points, seed, lines=0, ink="6a5a62"):
        """One flat facet of folded paper, with its own corners so that the folds stay crisp."""
        a, b, c = points[:3]
        n = unit(cross(sub(b, a), sub(c, a)))
        for s in (1, -1):
            up = mul(n, .0006*s)
            tint = mul(paint("f2e6cb"), .95+.05*sin(seed*2.3))
            mid = mul(tuple(map(sum, zip(*points))), 1/len(points))
            ring = [m.point(add(p, up), mul(tint, .97)) for p in points]
            tip = m.point(add(mid, up), tint)
            for i in range(len(ring)):
                m.faces.append((ring[i-1], ring[i], tip) if s > 0 else (ring[i], ring[i-1], tip))
            # Rows of an old letter: strokes of faded ink that follow the first edge.
            along = unit(sub(b, a))
            down = cross(n, along)
            for k in range(lines):
                v = .009+.0085*k
                start = add(a, mul(along, .008+.004*sin(3*k+seed)), mul(down, v))
                left = .0
                for w in range(9):
                    long = .006+.006*((w*.618+k*.38+seed*.2) % 1)
                    p, q = add(start, mul(along, left)), add(start, mul(along, left+long))
                    left += long+.0035
                    if not all(within(points, r_, n) for r_ in (add(p, mul(down, .003)), q, add(p, mul(down, -.003)), add(q, mul(down, .003)))):
                        continue
                    lift = mul(n, .0011*s)
                    h = .0009
                    quad = []
                    for j in range(5):
                        r_ = add(p, mul(sub(q, p), j/4), lift, mul(down, .0005*(-1)**j))
                        quad.append((m.point(add(r_, mul(down, -h)), paint(ink)), m.point(add(r_, mul(down, h)), paint(ink))))
                    for (e, f), (g, o) in zip(quad, quad[1:]):
                        m.faces += [(e, g, o), (e, o, f)] if s > 0 else [(e, o, g), (e, f, o)]

    def within(points, p, n):
        signs = [sum(u*v for u, v in zip(cross(sub(b, a), sub(p, a)), n)) for a, b in zip(points[-1:]+points[:-1], points)]
        return all(k > 1e-6 for k in signs) or all(k < -1e-6 for k in signs)
    y = top
    nose, back0, back1 = (0, y-.012, .118), (0, y+.0, .03), (0, y-.006, -.045)
    keel0, keel1 = (0, y-.036, .048), (0, y-.031, -.028)
    for s in (1, -1):
        rf, rb = (.010*s, y-.004, .062), (.010*s, y-.007, -.036)
        mf, mb, tip = (.064*s, y+.017, .058), (.062*s, y+.013, -.016), (.128*s, y+.0, -.062)
        order = (lambda pts: list(pts)) if s > 0 else (lambda pts: [pts[0]]+list(pts[:0:-1]))
        panel(order((rf, mf, mb, rb)), 1+s, 7)
        panel(order((mf, tip, mb)), 2+s, 5)
        panel(order((nose, rf, keel0)), 3+s, 1)
        panel(order((rf, rb, keel1, keel0)), 4+s, 2)
        panel(order((nose, back0, rf)), 5+s)
        panel(order((back0, back1, rb, rf)), 6+s)
        fork, notch = (.044*s, y+.004, -.128), (.002*s, y-.012, -.082)
        panel(order((rb, fork, notch)), 7+s, 2)
        panel(order((rb, notch, keel1)), 8+s)
    # A thread with a knot that sits under a scrap of glued paper.
    m.cord([(0, 0, .02), (.0006, -.12, .02), (0, top+.0, .02)], .0013, "f6ecd6", 5, X)
    m.points = [(x, y_, z-.02) for x, y_, z in m.points]
    clean(m)
    hung(m, "paper_bird")


def pan_rack():
    m = Relief()
    y = -.215
    # A ladder with peeled rails, laid flat.
    for s in (-1, 1):
        first = len(m.points)
        m.sweep(finer_path([((x, y+.004*sin(4*x), .195*s+.005*sin(5*x+s)), r, k) for x, r, k in ((-.55, .012, .8), (-.54, .019, 1), (-.2, .0205, .97), (.2, .0195, 1.02), (.54, .019, 1), (.55, .012, .85))], 3), "b07846", 14, Y)
        grained(m, first, "board", .3+.2*s)
    for i in range(6):
        x = -.44+.176*i
        first = len(m.points)
        m.sweep([((x+.003*s, y+.004*sin(4*x), .223*s), r, k) for s, r, k in ((-1, .008, .85), (-.96, .0105, 1), (0, .0125, 1), (.96, .0105, 1.02), (1, .008, .9))], ("d3a064", "c99558")[i % 2], 11, Y)
        grained(m, first, "lengthwise", .2+.3*i)
    first = len(m.points)
    for s in (-1, 1):
        x = .352*s
        m.profile((x, 0, 0), [(-.012, .012, .8), (-.01, .026, .95), (-.002, .03, 1.03), (0, .028, .9)], IRON, 18)
        m.sweep(finer_path([((x, -.008, 0), .006, 1), ((x, -.03, 0), .006, 1), ((x+.015, -.045, 0), .006, 1), ((x+.014, -.062, 0), .006, 1), ((x, -.071, 0), .006, 1), ((x-.014, -.062, 0), .0055, 1), ((x-.015, -.052, 0), .003, 1)]), IRON, 8, Z)
        for z in (-1, 1):
            p = (x+.088*s*0, y, .195*z)
            twist(m, [(x, -.066, .002*z), add(p, (0, .012, 0))], .009)
            wound(m, add(p, (0, .004*sin(4*x), 0)), X, .0235, .006, 4)
    plainly(m, first)

    def hook(x, z, low):
        """An S-hook over a rail. Its lower bend is at "low"."""
        q = y+.004*sin(4*x)
        zz = .195*z+.005*sin(5*x+z)
        a = [((x, q+.0245*sin(b), zz+.0245*cos(b)*-z), .0048, 1) for b in (k*pi/8-.35 for k in range(9))]
        m.sweep(finer_path(a+[((x, q-.02, zz+.022*z), .0048, 1), ((x, low+.012, zz+.012*z), .0048, 1), ((x, low-.002, zz+.0*z), .0048, 1), ((x, low+.004, zz-.013*z), .0048, 1), ((x, low+.016, zz-.016*z), .003, 1)], 2), IRON, 8, X)
        return x, low, zz

    def flat_handle(part, long, w0, w1, z, thick, color):
        """A handle from its hole at the origin down to a pan."""
        part.plane((0, 0, z), X, Y)
        out = finer([(.022, .006), (.017, w0*.8), (.0, w0), (-.03, w0*.85), (-long*.6, w1*.72), (-long*.9, w1), (-long-.02, w1*1.3)], 3)
        shaped(part, [(w, h) for h, w in out]+[(-w, h) for h, w in out[::-1]], -thick/2, thick/2, color, .0035)
        part.profile((0, .002, z), [(-thick/2-.0012, .0085, .5), (-thick/2-.0012, .001, .5)][::-1], SOOT, 14, Z)
        part.profile((0, .002, z), [(thick/2+.001, .0085, .5), (thick/2+.0012, .001, .5)], SOOT, 14, Z)
        part.plane()

    # A skillet of black iron.
    part = Relief()
    flat_handle(part, .2, .015, .013, .012, .012, "4b444b")
    c = (0, -.325, 0)
    lip = lambda p, a, i, col: ((p[0]*(1+.05*max(0, cos(a-pi/2-1.571))**20), p[1], p[2]), mul(col, 1+.05*noise.noise((p[0]*30, p[1]*30, p[2]*30))))
    soft(part, c, [(-.024, .003, .95), (-.024, .06, .95), (-.024, .108, 1), (-.02, .118, 1.02), (.0, .129, 1.03), (.02, .139, 1.08), (.025, .14, 1.2), (.0255, .134, 1.15), (.004, .121, .9), (-.012, .112, .8), (-.0155, .104, .8), (-.016, .06, .85), (-.016, .003, .85)], "4b444b", 40, 2, axis=Z, deform=lip)
    for x in (-.007, .007):
        ball(part, (x, -.2, .019), (.005, .005, .004), "78717a", 8)
    clean(part)
    put(m, part, hook(-.2, 1, y-.05), spin(Y, .12))
    # A copper saucepan with a tinned inside, and a copper lid colour gone brown with use.
    part = Relief()
    flat_handle(part, .19, .014, .012, .035, .01, IRON)
    c = (0, -.285, -.0)
    hammered = lambda p, a, i, col: (p, mul(col, 1+.05*sin(11*a+3*sin(60*p[2]))*sin(150*p[2])))
    soft(part, c, [(-.055, .003, .95), (-.055, .05, .97), (-.055, .083, 1), (-.05, .092, 1.02), (.0, .096, 1.04), (.048, .099, 1.06), (.054, .104, 1.16), (.056, .101, 1.12), (.05, .094, 1)], COPPER, 40, 2, axis=Z, deform=hammered, caps=False)
    soft(part, c, [(.052, .0955, 1), (.0, .091, .85), (-.042, .087, .75), (-.047, .08, .72), (-.0475, .04, .75), (-.0475, .003, .75)], "b9b3a8", 36, 2, axis=Z, caps=False)
    hoop(part, [((.0985*cos(b), c[1]+.0985*sin(b), .036), .003, 1.1) for b in (i*tau/48 for i in range(48))], "d08560", 6, Z)
    for x in (-.006, .006):
        ball(part, (x, -.196, .043), (.004, .004, .003), "d08560", 8)
    clean(part)
    put(m, part, hook(.06, -1, y-.052), spin(Y, pi+.2))
    # A ladle turned from maple.
    part = Relief()
    part.sweep(finer_path([((0, .02, .004), .006, .9), ((0, .008, .002), .0115, 1), ((0, -.02, .0), .0095, 1), ((0, -.16, -.004), .0085, 1.02), ((0, -.25, -.004), .01, 1), ((0, -.285, .002), .012, .95)], 3), "d3a064", 11, Z)
    way = unit((0, .35, 1))
    soft(part, add((0, -.3, .03), mul(way, -.012)), [(-.036, .003, .85), (-.034, .022, .9), (-.02, .042, .97), (.002, .053, 1.02), (.018, .055, 1.08), (.0185, .05, 1.05), (.002, .046, .85), (-.018, .035, .7), (-.027, .016, .65), (-.028, .002, .65)], "d3a064", 34, 2, axis=way)
    grained(part, 0, "upright", .3)
    hoop(part, [((0, .006+.018*sin(b), .002+.018*cos(b)), .0024, 1) for b in (i*tau/14 for i in range(14))], ROPE, 5, X)
    put(m, part, add(hook(.175, 1, y-.045), (0, -.018, 0)), spin(Y, -.3))
    # A colander of enamel, chipped blue at its rim, its holes in the shape of a flower.
    part = Relief()
    c = (0, -.158, -.03)
    bowl_ = finer([(.075, .003, .98), (.075, .045, .98), (.07, .066, 1), (.045, .1, 1.02), (.01, .124, 1.03), (-.004, .129, 1.04)], 3)
    part.profile(c, bowl_[::-1], "a9bcb4", 48, Z, caps=False)
    inside = [(z-.005, max(.002, r-.005), .8) for z, r, _ in bowl_]
    part.profile(c, inside, "cdd6ca", 48, mul(Z, 1), caps=False)
    n_ = len(part.faces)
    part.faces = part.faces
    hoop(part, [((.1305*cos(b), c[1]+.1305*sin(b), c[2]-.006), .0058, 1) for b in (i*tau/56 for i in range(56))], SLATE, 8, Z)
    for out in (1, -1):
        for count, k in ((1, 0), (8, .024), (16, .049), (24, .078), (32, .107)):
            for i in range(count):
                a = i*tau/count+k*9
                # Where the bowl is at this distance from its middle.
                for (z0, r0, _), (z1, r1, _) in zip(bowl_, bowl_[1:]):
                    if r0 <= max(k, .004) <= r1:
                        z = z0+(z1-z0)*(max(k, .004)-r0)/(r1-r0)
                        lean = unit((-(z1-z0)*cos(a), -(z1-z0)*sin(a), r1-r0))
                        break
                p = (k*cos(a), c[1]+k*sin(a), c[2]+z)
                p = add(p, mul(lean, .0009 if out > 0 else -.0063))
                part.profile(p, [(0, .0042, .9), (.0002, .001, .9)], "4a5355", 7, mul(lean, out), ref=X if abs(lean[0]) < .8 else Y, caps=False)
    for s in (-1, 1):
        part.sweep(finer_path([((-.034, c[1]+.126*s, c[2]-.004), .0055, .95), ((-.028, c[1]+.15*s, c[2]-.006), .006, 1), ((0, c[1]+.16*s, c[2]-.007), .0062, 1.05), ((.028, c[1]+.15*s, c[2]-.006), .006, 1), ((.034, c[1]+.126*s, c[2]-.004), .0055, .95)], 4), SLATE, 8, Z)
    clean(part)
    put(m, part, hook(.385, 1, y-.055), spin(Y, -.18))
    # A braid of garlic at the other end.
    first = len(m.points)
    x, low, z = hook(-.43, -1, y-.045)
    top = (x, low-.012, z)
    hoop(m, [((x, low-.004+.016*sin(b), z+.012*cos(b)), .003, 1) for b in (i*tau/16 for i in range(16))], ROPE, 6, X)
    plait(m, [top, (x+.003, low-.12, z), (x-.002, low-.24, z), (x, low-.36, z)], .0105, ("cdb98a", "bfa976", "d9c79c"), Z)
    for i in range(13):
        a = i*2.25
        q = (x+.026*cos(a), low-.085-.0225*i, z+.026*sin(a))
        out = unit((cos(a), -.55, sin(a)))
        r = .0265+.003*sin(4*i)
        m.profile(q, [(-r*1.15, r*.16, .85), (-r*.8, r*.26, .95), (-r*.4, r*.8, 1), (0, r*1.02, 1.02), (r*.4, r*.86, 1.02), (r*.66, r*.45, .97), (r*.7, r*.1, .85)], "eee1cf", 20, mul(out, 1), ref=X if abs(out[0]) < .8 else Y,
                  deform=lambda p, b, j, c_, q=q, i=i: (add(q, mul(sub(p, q), 1-.09*abs(cos(3*b+i))**6)), mul(mix(c_, paint("b98aa0"), .42*max(0, sin(9*b+i))**3), 1)))
        for k in range(5):
            b = k*GOLDEN
            e = add(q, mul(out, r*.68))
            m.cord([e, add(e, mul(out, .007), (.005*cos(b), 0, .005*sin(b)))], .0009, "c2a878", 4, X)
    plainly(m, first)
    hung(m, "pan_rack")


# --- Zen's things --------------------------------------------------------------------------

def slice_of_trunk(m, rx, rz, height, seed=0.0, at=O):
    """A thick slice with bark around it and a sanded top."""
    n = 60

    def edge(a):
        return 1+.03*sin(3*a+seed)+.02*sin(7*a+2*seed)+.012*sin(13*a)
    first = len(m.points)
    rings = []
    for y, k, s in ((0, .94, .6), (.008, .985, .8), (height*.35, 1.01, .95), (height*.7, 1.0, 1), (height-.012, .985, 1), (height-.006, .965, .85)):
        rings.append([m.point(add(at, (rx*k*edge(a)*(1+.012*sin(21*a+y*60))*cos(a), y, rz*k*edge(a)*(1+.012*sin(21*a+y*60))*sin(a))), tone("7d5538", s*(1+.1*sin(17*a+3*y)))) for a in (-i*tau/n for i in range(n))])
    for a, b in zip(rings, rings[1:]):
        m.strip(a, b)
    m.cap(rings[0][::-1])
    m.mark("log_bark", first)
    first = len(m.points)
    rings = []
    for k, y, s in ((.968, -.007, .8), (.955, 0, 1.05), (.85, .001, 1), (.65, .001, 1), (.45, .001, 1), (.25, .001, 1), (.08, .001, 1)):
        rings.append([m.point(add(at, (rx*k*edge(a)*cos(a), height+y, rz*k*edge(a)*sin(a))), tone("dcae72", s)) for a in (-i*tau/n for i in range(n))])
    for a, b in zip(rings, rings[1:]):
        m.strip(a, b)
    m.cap(rings[-1])
    for i in range(first, len(m.points)):
        x, _, z = sub(m.points[i], at)
        m.regions[i] = (30+x/rx*.95, z/rz*.95)


def felt_mouse(m, at, *turns):
    """A mouse sewn from grey felt, its nose at +Z and its middle at the origin."""
    part = Relief()

    def seam(p, a, i, c):
        return p, mul(c, 1+.05*noise.noise((p[0]*60, p[1]*60, p[2]*60)))
    part.sweep(finer_path([((0, 0, -.06), .003, .85), ((0, .002, -.054), .02, .92), ((0, .005, -.035), .035, .98), ((0, .006, -.008), .038, 1), ((0, .003, .02), .031, 1), ((0, -.002, .042), .019, 1.02), ((0, -.005, .057), .008, 1), ((0, -.005, .061), .002, .95)], 3), "8f96a0", 26, X, deform=seam)
    for s in (-1, 1):
        # Cupped ears, rose inside.
        out = unit((.45*s, .35, .9))
        up = unit((.45*s, 1, -.15))
        side = unit(cross(up, out))
        c = (.017*s, .034, .014)
        for lift, k, color in ((0, 1, "8f96a0"), (.0016, .74, "d99a94")):
            sheet(part, 6, 20, lambda u, v: add(c, mul(side, .0195*k*u*cos(v*tau)), mul(up, .0215*k*u*sin(v*tau)+.012), mul(out, .008*(u*k)**2+lift)), lambda u, v: tone(color, .9+.12*u), back=.0025 if lift == 0 else None)
        for q in ((1, 1), (1, -1)):
            p = (.0135*s, .0095, .038)
            d = mul(unit((.5, .7*q[1], -.35*s)), .0042)
            part.cord([sub(p, d), add(p, mul(unit((s, .5, .6)), .0022)), add(p, d)], .0012, "3a3032", 5, Z)
        for k in (-1, 0, 1):
            part.cord([(.005*s, -.004, .05), (.024*s, -.003+.006*k, .054+.003*k), (.036*s, -.006+.012*k, .05)], .0007, "f0e6d2", 4, Y)
    part.sweep([((0, -.0045, .058), .0028, .9), ((0, -.0045, .0615), .0042, 1), ((0, -.0045, .065), .002, 1.05)], "c9747c", 8, X)
    # A running stitch along the back, and a tail of plaited wool.
    for k in range(9):
        z = -.045+.0095*k
        y = .006+sqrt(max(0, .0385**2-(z+.01)**2*.55))
        part.cord([(0, y+.0005, z), (0, y+.0012, z+.0025), (0, y+.0003, z+.005)], .0011, "f0e6d2", 4, X)
    plait(part, bend([(0, 0, -.056), (.012, -.006, -.085), (-.008, -.002, -.115), (.012, .003, -.142)], 4), .0036, ("c9747c", "d99a94", "b9636c"), Y)
    clean(part)
    put(m, part, at, *turns)


def scratching_log():
    m = Relief()
    base = .062
    slice_of_trunk(m, .298, .27, base, .8)
    tall = 1.145

    def lean(y):
        return .014*sin(2.4*y), y, .01*sin(3*y+1)

    def girth(y, a):
        r = .112+.03*smooth(.22, .0, y-base)+.007*sin(4*y)
        return r*(1+.03*sin(3*a+2*y)+.022*sin(5*a-3*y)+.03*smooth(.22, 0, y-base)*sin(4*a))
    n = 44
    first = len(m.points)
    rings = []
    heights = [base-.004]+[base+.02+(tall-base-.036)*k/22 for k in range(23)]+[tall-.008]
    for k, y in enumerate(heights):
        c = lean(y)
        shade = .72 if k == 0 else .85 if k == len(heights)-1 else 1
        rings.append([m.point((c[0]+girth(y, a)*(.965 if k == len(heights)-1 else 1)*(1+.014*sin(19*a+9*sin(6*y)))*cos(a), y, c[2]+girth(y, a)*(1+.014*sin(19*a+9*sin(6*y)))*sin(a)), tone("80563a", shade*(1+.09*sin(15*a+5*y)))) for a in (-i*tau/n for i in range(n))])
    for a, b in zip(rings, rings[1:]):
        m.strip(a, b)
    m.mark("log_bark", first)
    first = len(m.points)
    c = lean(tall)
    rings = [[m.point((c[0]+girth(tall, a)*k*cos(a), tall+y, c[2]+girth(tall, a)*k*sin(a)), tone("dcae72", s)) for a in (-i*tau/n for i in range(n))] for k, y, s in ((.97, -.01, .8), (.955, -.002, 1.05), (.8, 0, 1), (.55, .0005, 1), (.3, .001, 1), (.1, .001, 1))]
    for a, b in zip(rings, rings[1:]):
        m.strip(a, b)
    m.cap(rings[-1])
    for i in range(first, len(m.points)):
        x, _, z = m.points[i]
        m.regions[i] = (30+(x-c[0])/.112, (z-c[2])/.112)
    # Hemp rope, wound close and worn pale where the claws go.
    first = len(m.points)
    low, high, r = .3, .8, .0118
    turns = 23
    around = 28
    path = []
    for i in range(turns*around+1):
        t = i/(turns*around)
        a = i*tau/around
        y = low+(high-low)*t+.0022*sin(2*a+i*.01)
        c = lean(y)
        q = girth(y, -a)*(1.0)+.0075
        worn = max(0, cos(a-pi/2))**2*smooth(.36, .5, y)*smooth(.8, .7, y)
        path.append(((c[0]+q*cos(a), y, c[2]+q*sin(a)), r*(1+.05*sin(i*2.1)), .93+.1*(i % 2)+.1*worn))
    m.sweep(path, "d3b27c", 8, Y)
    for i in (0, turns*around):
        p = path[i][0]
        a = i*tau/around
        side = (-sin(a), 0, cos(a))
        for k in range(7):
            b = k*GOLDEN
            m.cord([p, add(p, mul(side, (.022 if i else -.022)), (.005*cos(b), -.012+.006*sin(b), .004))], .0022, "e0c491", 4, Y)
    # Fibres pulled loose by claws.
    for i in range(34):
        a = pi/2+.75*sin(i*2.7)
        y = .4+.36*((i*.618) % 1)
        c = lean(y)
        q = girth(y, -a)+.017
        p = (c[0]+q*cos(a), y, c[2]+q*sin(a))
        out = (cos(a), 0, sin(a))
        m.sweep([(p, .002, .95), (add(p, mul(out, .008), (.003*sin(i), .002, 0)), .0016, 1.05), (add(p, mul(out, .013), (.006*sin(i*2), -.01, 0)), .0007, 1.1)], "ecd3a4", 4, Y)
    # Rakes of a paw through the bark: pale wood shows in four furrows at a time.
    for a0, y0, slant, long in ((pi/2+.28, 1.045, -.12, .15), (pi/2-.42, 1.075, .1, .125), (pi/2+.05, .262, .06, .1), (pi+.35, 1.03, .1, .13)):
        for k in range(4):
            path = []
            grow = long*(1-.16*abs(k-1.4))
            for j in range(9):
                t = j/8
                y = y0-.006*abs(k-1.5)-grow*t
                a = a0+(k-1.5)*.145+slant*t
                c = lean(y)
                q = girth(y, a)*(1+.014*sin(19*a+9*sin(6*y)))-.0012
                path.append(((c[0]+q*cos(a), y, c[2]+q*sin(a)), .0009+.0046*sin(pi*(.06+.9*t))**.7, .95+.12*t))
            m.sweep(path, "e3bd86", 7, (cos(a0), 0, sin(a0)))
            # The curl of bark that was pushed down.
            p = path[-1][0]
            out = (cos(a0), 0, sin(a0))
            m.sweep([(p, .003, .85), (add(p, mul(out, .006), (0, -.005, 0)), .0032, 1), (add(p, mul(out, .009), (0, .002, 0)), .0012, 1.1)], "8f6242", 5, Y)
    # A stub of a branch carries the mouse on a string.
    c = lean(.94)
    stub = [add(c, p) for p in ((.09, 0, .02), (.175, .022, .04), (.235, .06, .052))]
    m.sweep([(stub[0], .032, .85), (stub[1], .022, 1), (stub[2], .0185, 1), (add(stub[2], (.003, .004, 0)), .015, .9)], "80563a", 14, Y, deform=lambda p, a, i, col: (p, mul(col, 1+.1*sin(5*a+i))))
    way = unit(sub(stub[2], stub[1]))
    m.profile(add(stub[2], mul(way, .004)), [(0, .0155, 1), (.0015, .012, 1.06), (.0016, .001, 1)], "dcae72", 14, way)
    tie = add(stub[1], (.022, .014, .004))
    wound(m, tie, way, .0215, .0036, 3, "c9584a", 16)
    mouse = add(tie, (.0, -.3, .0))
    m.cord([add(tie, (0, -.02, 0)), add(tie, (.001, -.14, 0)), add(mouse, (0, .02, .003))], .0026, "c9584a", 6, X)
    felt_mouse(m, add(mouse, (0, -.022, .0)), spin(X, .25), spin(Y, .35))
    # Shavings and a second scrap of rope on the slab.
    for i in range(9):
        a = .4+i*.27
        d = .19+.05*sin(5*i)
        p = (d*cos(a), base+.003, d*.92*sin(a))
        b = i*1.7
        m.sweep([(add(p, (.012*cos(b)*t, .007*(1-abs(t))+.001*(-1)**i*t, .012*sin(b)*t)), .0026*(1.1-abs(t)), 1+.1*t) for t in (-1, -.5, 0, .5, 1)], ("e3bd86", "9a6a48")[i % 2], 5, Y)
    plainly(m, first)
    save(m, "scratching_log")


MOTH_TIP = (0, 1.262, .43)


def felt_moth():
    m = Relief()
    rock(m, (0, .062, -.1), (.158, .073, .132), 606, triangles=900, tones=("b3a590", "a2947f", "c4b8a2"), moss=0, square=.25, rough=.05)
    # A hazel rod, set in a hole that was plugged with twine.
    points = [((0, .09, -.112), .0165, .85), ((.004, .25, -.128), .016, .95), ((-.005, .55, -.138), .0145, 1), ((.004, .85, -.105), .0128, 1), ((-.003, 1.1, .0), .0108, 1.02), ((.003, 1.27, .16), .0088, 1.03), ((0, 1.315, .31), .0068, 1.03), ((0, 1.285, .4), .0056, 1.04), (MOTH_TIP, .0046, 1.05)]
    path = finer_path(points, 6)

    def bark(p, a, i, c):
        speck = noise.noise((p[0]*160, p[1]*60, p[2]*160))
        return p, mul(mix(c, paint("d2b48c"), .55*smooth(.3, .5, speck)), 1+.05*sin(2*a+i))
    m.sweep(path, HAZEL, 12, X, deform=bark)
    wound(m, (0, .143, -.119), unit((.02, 1, -.1)), .019, .0052, 6)
    for i, k in enumerate((11, 17, 23, 29, 35)):
        p, r, _ = path[k]
        a = i*GOLDEN
        out = unit((cos(a), .35, sin(a)*.6))
        q = add(p, mul(out, r*.7))
        m.sweep([(q, .006, .85), (add(q, mul(out, .008), (0, .006, 0)), .0062, 1), (add(q, mul(out, .013), (0, .016, 0)), .001, 1.12)], "8d9a56" if i > 2 else "a07a50", 7, Z)
    # It still carries its catkins and two young leaves.
    p = path[30][0]
    for s, long in ((-1, .085), (1, .068)):
        knee = add(p, (.018*s, .004, .008))
        m.cord([p, knee, add(knee, (.004*s, -.012, .002))], .0022, "8d7a4c", 5, Y)
        m.sweep([(add(knee, (.004*s+.003*sin(t*5), -.012-long*t, .002)), .0085*sin(pi*(.12+.8*t))**.5, 1+.1*(j % 2)) for j, t in enumerate(q/12 for q in range(13))], "cdb45c", 9, X, deform=lambda v, a, i, c: (v, mul(c, 1+.14*sin(5*a+2.2*i))))
    for k, way, size in ((24, (.8, .25, -.4), .085), (33, (-.75, .3, .35), .07)):
        p = path[k][0]
        blade(m, p, add(p, mul(unit(way), size)), size*.4, ("7a9f56", "8fae60")[k > 30], curl=.18, veins=6, teeth=.12, rows=16, columns=10, heart=.25)
    # A ring of thread at the tip, for the toy.
    wound(m, add(path[-2][0], (0, 0, 0)), unit(sub(path[-1][0], path[-3][0])), .0062, .0022, 3, "f0e2c4", 12)
    clean(m, 0)
    for i in range(len(m.points)):
        if m.points[i][1] < .135 and m.regions.get(i, (0, 0))[0] == 27:
            m.regions[i] = (0, 0)
    save(m, "felt_moth")

    # An emperor moth in felt, on a string.
    m = Relief()
    m.cord([O, (.001, -.2, 0), (0, -.45, 0)], .0021, "f0e2c4", 6, X)
    hoop(m, [((.007*cos(b), -.002+.007*sin(b), 0), .0017, 1) for b in (i*tau/12 for i in range(12))], "f0e2c4", 5, Z)
    part = Relief()

    def wing(s, root, outline, base, bands, spot, lift, seed):
        """A wing from an outline around its root. Bands are (share, width, color)."""
        edge = [(x, z) for x, z in (q[:2] for q in finer([(*q, 0) for q in outline], 6))]
        rows = (0, .15, .3, .42, .52, .6, .68, .75, .81, .87, .92, .96, 1)

        def at(i, j):
            x, z = edge[j]
            k = rows[i]
            return root[0]*s+s*x*k, root[1]+lift*x*k*8+.004*sin(3.1*k)+.0012*sin(24*x+9*z), root[2]+z*k

        def color(i, j):
            k = rows[i]
            c = paint(base)
            for share, wide, tint in bands:
                wave = share+.014*sin(j*.9+seed)
                c = mix(c, paint(tint), smooth(wide, wide*.55, abs(k-wave)))
            return mul(c, .93+.08*sin(j*1.3)*sin(9*k)+.06*k)
        grid = [[at(i, j) for j in range(len(edge))] for i in range(len(rows))]
        fore = [[part.point(add(p, (0, .0016, 0)), color(i, j)) for j, p in enumerate(row)] for i, row in enumerate(grid)]
        rear = [[part.point(add(p, (0, -.0016, 0)), mul(color(i, j), .85)) for j, p in enumerate(row)] for i, row in enumerate(grid)]
        flip = s > 0
        for rows_, turn in ((fore, flip), (rear, not flip)):
            for a, b in zip(rows_, rows_[1:]):
                for j in range(1, len(a)):
                    tri = [(a[j-1], b[j-1], b[j]), (a[j-1], b[j], a[j])]
                    part.faces += tri if turn else [t[::-1] for t in tri]
        for j in range(1, len(edge)):
            tri = [(fore[-1][j-1], rear[-1][j-1], rear[-1][j]), (fore[-1][j-1], rear[-1][j], fore[-1][j])]
            part.faces += tri if flip else [t[::-1] for t in tri]
        # The eye: discs of felt, one on another.
        x, z, r = spot
        k = sqrt(x*x+z*z)/.12
        c = (root[0]*s+s*x, root[1]+lift*x*8+.0035, root[2]+z)
        for q, (size, tint) in enumerate(((1, "efe0c0"), (.8, "2f2a30"), (.5, "c98a3c"), (.32, "2f2a30"))):
            for up in (1, -1):
                h = add(c, (0, .0011*q if up > 0 else -.007-.0011*q, 0))
                part.profile(h, [(-.0014, r*size, .8), (.0004, r*size, 1), (.0009, r*size*.8, 1.05), (.001, .0003, 1.05)], tint, 18, (0, up, 0), ref=X)
        part.sweep([(add(c, (-r*.42*s, .0046, -r*.2)), .0007, 1.1), (add(c, (-r*.44*s, .0048, r*.05)), .0012, 1.15), (add(c, (-r*.34*s, .0046, r*.3)), .0007, 1.1)], "fff6e2", 5, Y)
    fore_ = [(0, .012), (.035, .036), (.075, .052), (.108, .056), (.122, .046), (.118, .022), (.108, -.004), (.094, -.024), (.06, -.022), (.025, -.014), (0, -.006)]
    hind = [(0, .006), (.035, .01), (.07, .004), (.086, -.016), (.082, -.042), (.06, -.064), (.034, -.068), (.014, -.05), (0, -.014)]
    for s in (-1, 1):
        wing(s, (.008, 0, .008), hind, "d9853c", ((.72, .05, "5a4038"), (.93, .07, "e8c090"), (1.0, .035, "6a4c40"), (.0, .3, "a8603a")), (.05, -.026, .0125), .04, 1+s)
        wing(s, (.008, .006, .024), fore_, "b58258", ((.38, .035, "6a4030"), (.74, .03, "6a4030"), (.84, .05, "e6c795"), (.95, .04, "a8564a"), (1.0, .03, "dcbf90"), (.0, .26, "8a5636")), (.066, .018, .014), .07, 3+s)
        # Combed antennae.
        base = (.005*s, .008, .05)
        tip = (.034*s, .018, .078)
        m_ = add(mul(base, .5), mul(tip, .5), (.004*s, .004, -.002))
        part.cord([base, m_, tip], .0012, "7a5a42", 5, Y)
        for k in range(8):
            t = .15+.8*k/7
            p = add(mul(base, (1-t)**2), mul(m_, 2*t*(1-t)), mul(tip, t*t))
            q = .0105*sin(pi*(.12+.8*t))
            for e in (-1, 1):
                part.cord([p, add(p, (q*e*.75*s, .001, -q*e*.7+.003))], .0007, "9a7552", 4, Y)
    # A plump body of smooth felt, striped behind the wings, with a rolled collar of cream wool.
    trunk = finer([(-.067, .0015), (-.064, .0062), (-.054, .0118), (-.04, .0152), (-.024, .0158), (-.01, .0148), (.004, .0172), (.018, .0185), (.03, .0165), (.038, .0125), (.044, .0115), (.052, .013), (.059, .0105), (.0635, .005), (.065, .001)], 6)

    def striped_(p, a, i, c):
        z = trunk[i][0]
        if z < -.008:
            k = (z+.062)/.0112
            dark = smooth(.06, .16, k % 1)*smooth(.6, .5, k % 1)
            c_ = mix(paint("d08a3a"), paint("5a2f22"), dark)
        elif z < .037:
            c_ = mix(paint("a8582e"), paint("7a3c24"), .7*max(0, cos(5*(a-pi/2)))**4*(sin(a) > -2))
        else:
            c_ = paint("b8703a")
        return (p[0], p[1]*.94+.0006, p[2]), mul(c_, .97+.05*sin(a))
    part.sweep([((0, .006+.004*smooth(-.06, .02, z)-.003*smooth(.03, .06, z), z), q, 1) for z, q in trunk], "ffffff", 24, X, deform=striped_, fixed=Z)
    for z, q, size in ((.0365, .0128, .0052), (.0318, .0152, .0046)):
        hoop(part, [((q*cos(a), .0085+q*.94*sin(a), z+.0012*sin(6*a)), size*(1+.09*sin(9*a+z*900)), .96+.06*sin(9*a+z*900)) for a in (i*tau/54 for i in range(54))], "e3c899", 9, Z)
    for s in (-1, 1):
        ball(part, (.0088*s, .0105, .0555), (.0036, .0036, .0036), "2f2220", 9)
    put(m, part, (0, -.462, -.012), spin(X, .32))
    clean(m)
    hung(m, "felt_moth_toy")


PERCH = (-.145, 1.2, .555)


def sunny_perch():
    m = Relief()
    mid, wide, top = PERCH
    back, front = -.3, .285
    # A seat of three planks on two trestles, with a rail against the wall.
    part = Relief()
    planks(part, top, .036, lambda v: wide/2-.006, .286, 3, (HONEY, "c98a50", "d9a062"), .2, bevel=.011)
    put(m, part, (mid, 0, -.012))
    m.plane()
    bowed(m, span(mid-wide/2+.005, mid+wide/2-.005, 31), lambda x: top-.01, lambda x: top+.085+.055*cos((x-mid)*2.6)**2, lambda x: back+.014, .026, "a86f40", .5)
    for s in (-1, 1):
        x = mid+.47*s
        # Each trestle: a wall post, a front leg with a curve in it, and a bearer that both are let into.
        board(m, x, top/2-.018, .07, top-.036, back+.002, back+.062, "a86f40", .3+.2*s, "upright", .012)
        side_on(m, x)
        first = len(m.points)
        leg = finer([(-.235, 0, .03), (-.232, .03, .031), (-.21, .16, .026), (-.19, .3, .027), (-.205, .42, .034), (-.225, top-.03, .044)], 5)
        shaped(m, [(u-w, v) for u, v, w in leg]+[(u+w, v) for u, v, w in leg[::-1]], -.033, .033, "b07846", .01)
        grained(m, first, "upright", .45+.2*s)
        first = len(m.points)
        arch = finer([(-.225, top-.095, 0), (-.1, top-.1, 0), (.05, top-.115, 0), (.15, top-.16, 0), (.235, top-.27, 0), (.245, top-.29, 0)], 4)
        shaped(m, [(-.25, top-.036), (-.25, top-.085)]+[q[:2] for q in arch]+[(.262, top-.29), (.262, top-.036)], -.022, .022, "9c6238", .008)
        grained(m, first, "lengthwise", .6)
        m.plane()
        first = len(m.points)
        for v in (top-.066,):
            m.profile((x+.033*s, v, .222), [(0, .012, .8), (.006, .012, 1), (.009, .008, 1.05)], "d9b07a", 11, mul(X, s), ref=Y)
        plainly(m, first)
    # The front rail, cut in a long wave, with a paw painted in the middle.
    bowed(m, span(mid-.47, mid+.47, 41), lambda x: top-.1+.022*cos((x-mid)*13), lambda x: top-.034, lambda x: .222, .022, OAK, .35)
    first = len(m.points)
    for k, (dx, r) in enumerate(((0, 1.9), (-.24, 1.15), (.24, 1.15))):
        x, y, z = mid+dx, top-.074-(.004 if k == 0 else 0), .2335
        m.plane()
        sprig(m, x, y-.009*r, z, 0, .0135*r, .0105*r, "f0dfc0", .004)
        for e, (a, b) in enumerate(((-.0165, .003), (-.0062, .0125), (.0062, .0125), (.0165, .003))):
            sprig(m, x+a*r, y+b*r, z, pi/2-a*14, .0062*r, .0046*r, "f0dfc0", .0035)
    plainly(m, first)
    # The cushion: patchwork, tied through at every corner.
    hx, hy, hz = wide/2-.035, .058, .262
    across, along = 8, 4
    colors = ("84302a", "9c815a", "1d5052", "9a6020", "5c2c40", "44592f")

    def cell(q):
        u, v = min(max((q[0]+1)/2*across, 0), across-1e-6), min(max((q[2]+1)/2*along, 0), along-1e-6)
        return int(u), int(v), u-int(u), v-int(v)

    def patchwork(face, q):
        i, j, u, v = cell(q)
        base = paint(colors[(i*2+j*3+(i*j) % 2) % 6])
        if face != 1:
            # The sides are one strip of ticking.
            t = (q[0] if face == 2 else q[2])*(22 if face == 2 else 9)
            return mix(paint("a8906a"), paint("3f5674"), .85*(sin(t*pi) > .35))
        kind = (i+2*j) % 4
        if kind == 1:
            base = mix(base, paint("ab9066"), .42*(sin(u*tau*2.5) > .3))
        elif kind == 2:
            base = mix(base, paint("ab9066"), .34*((sin(u*tau*2) > 0) ^ (sin(v*tau*2) > 0)))
        edge = min(u, 1-u, v, 1-v)
        return mul(base, .74+.28*smooth(0, .13, edge))

    def puffed(p, q):
        i, j, u, v = cell(q)
        up = max(0, q[1])**3
        hollow = 1-(4*u*(1-u)*4*v*(1-v))**.32
        sag = .012*(1-q[0]**2)*(1-q[2]**2)
        edge = smooth(1, .93, max(abs(q[0]), abs(q[2])))
        return p[0], p[1]-up*(.021*hollow*edge+sag*.8), p[2]
    # Set one row of points on every seam.
    pad(m, (mid, top+hy+.002, -.012+.004), (hx, hy, hz), patchwork, r=.045, puff=.016, n=(56, 6, 28), shape=puffed, even=True)
    seat = top+2*hy+.002
    first = len(m.points)
    for i in range(1, across):
        for j in range(1, along):
            p = (mid+hx*(2*i/across-1), seat-.0165-.0096*(1-(2*i/across-1)**2)*(1-(2*j/along-1)**2)+.0*i, -.008+hz*(2*j/along-1))
            for k in range(3):
                b = k*2.1+i+j
                m.sweep([(add(p, (-.009*cos(b), .006, -.009*sin(b))), .0013, 1.05), (p, .0026, .9), (add(p, (.009*cos(b), .006, .009*sin(b))), .0013, 1.05)], "f3e6c8", 5, Y)
    # A knotted fringe along the lower edge, in front and at both ends.
    y = top+.022
    line = [(mid-hx-.004, z) for z in span(-.23, .225, 14)]+[(x, .259) for x in span(mid-hx+.03, mid+hx-.03, 36)]+[(mid+hx+.004, z) for z in span(.225, -.23, 14)]
    m.sweep([((x, y+.006, z), .0062, .95+.1*(i % 2)) for i, (x, z) in enumerate(line)], "cf9a55", 7, Y)
    for i, (x, z) in enumerate(line):
        out = (-1, 0, 0) if i < 14 else (1, 0, 0) if i >= 50 else (0, 0, 1)
        p = (x+.004*out[0], y, z+.004*out[2])
        far = .034 if out[2] else .012
        m.sweep([(p, .0045, .9), (add(p, mul(out, .003), (0, -.007, 0)), .0058, 1.02), (add(p, mul(out, .004), (0, -.0125, 0)), .0036, .88)], "b9853f", 6, X if out[2] else Z)
        for k in range(3):
            b = (k-1)*.0045
            side = (out[2], 0, out[0])
            drop = min(far, .02+.02*(out[2] > 0))
            m.sweep([(add(p, mul(out, .004), (0, -.011, 0)), .0022, .95), (add(p, mul(out, .006 if out[2] else .003), mul(side, b), (0, -.011-drop*.6, 0)), .0027, 1.02), (add(p, mul(out, .006 if out[2] else .003), mul(side, b*1.4+.001*sin(i*3)), (0, -.011-drop, 0)), .0011, 1.08)], "b9853f", 5, X if out[2] else Z)
    plainly(m, first)
    # A crate to climb up by, with a scrap of rug on it.
    cx, ch = .608, .3
    w, d = .27, .36
    for sx in (-1, 1):
        for sz in (-1, 1):
            board(m, cx+sx*(w/2-.026), ch/2-.012, .034, ch-.03, .0+sz*(d/2-.032)-.017, sz*(d/2-.032)+.017, "8d5a34", .2+.2*sx, "upright", .006)
    for k, y in enumerate((.045, .135, .225)):
        for s in (-1, 1):
            m.plane((cx, 0, s*(d/2-.014)), mul(X, s), Y)
            board(m, 0, y, w, .072, -.004, .013, TONES[(k+(s > 0)) % 4], .15+.3*k, "board", .007)
            m.plane((cx+s*(w/2-.012), 0, 0), (0, 0, -s), Y)
            first = len(m.points)
            board(m, 0, y+.004, d-.03, .072, -.004, .012, TONES[(k+1+(s > 0)) % 4], .25+.3*k, None, .007)
            grained(m, first, "lengthwise", .25+.3*k)
    m.plane()
    part = Relief()
    planks(part, ch, .02, lambda v: w/2+.006, d/2+.006, 4, ("d3a064", "c58f55", "d9aa70"), .5, bevel=.006)
    put(m, part, (cx, 0, 0))
    first = len(m.points)
    for s in (-1, 1):
        for y in (.045, .135, .225):
            for x in (-.105, .105):
                ball(m, (cx+x, y, s*(d/2-.001)), (.005, .005, .003), IRON, 7)
    rug = [(cx, ch+.007+.0015*sin(20*z), z) for z in span(-.15, .16, 18)]+[(cx, ch+.004, .181), (cx, ch-.012, .193), (cx, ch-.035, .1965), (cx, ch-.06, .197)]
    cloth(m, rug, X, .098, .011, lambda u, v, side: mul(mix(paint("b9705f"), paint("e8d3a6"), max(smooth(.02, .008, abs(abs(v)-.72)), .9*(abs((u*9) % 1-.5) < .17)*(abs(v) < .6)*(.1 < u < .9))), .95+.06*sin(60*u)*sin(30*v)), 22)
    for k in range(15):
        x = cx-.091+.013*k
        m.sweep([((x, ch-.058, .197), .0028, .9), ((x+.001, ch-.072, .198), .0034, 1), ((x+.002*sin(3*k), ch-.086, .1985), .0014, 1.05)], "e8d3a6", 5, X)
    plainly(m, first)
    save(m, "sunny_perch")


ALL = (barrel_tub, jug_basin, towel_stool, soap_dish, slipper_pair, clay_oven, rolling_board, cooling_rack, bake_spring, bake_summer, bake_autumn, bake_winter,
       spice_shelf, cookie_crock, ceiling_lamp, dried_hoop, paper_birds, paper_bird, pan_rack, scratching_log, felt_moth, sunny_perch)

if __name__ == "__main__":
    run(ALL)
