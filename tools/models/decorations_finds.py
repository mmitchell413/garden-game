"""Build the crafted decorations of the third batch, and the ingredients that belong to one garden
each: straw, moss, shells, wool and bamboo, with the beeswax that comes with honey.

Shares its parts with decorations.py, and is run the same way:
    blender --background --python tools/models/decorations_finds.py
Add -- NAME [NAME ...] to build only some. Run finish.py with the same names afterwards.

Everything faces +Z. Parts that move or glow are models of their own.
"""
import random
import sys
from math import atan2, cos, pi, sin, sqrt, tau
from pathlib import Path

import bpy  # noqa: F401  Has to come before mathutils outside Blender.
from mathutils import noise

sys.path.insert(0, str(Path(__file__).resolve().parent))
from cottage import Relief  # noqa: E402
from decorations import CLAY, LEAF, SAGE, WATER, ball, beam, bloom, hoop  # noqa: E402
from decorations_more import CONE, bark_round, put, ring, rock, spin, tuft  # noqa: E402
from garden_kit import O, X, Y, Z, add, cross, mul, paint, sub, unit  # noqa: E402
from gathering import MOSS, WILLOW, WILLOW_DARK, grass, log, moss, sawn, stone  # noqa: E402
from market import CREAM, DARK, HONEY, OAK  # noqa: E402
from sculpted import GOLDEN, mix, smooth  # noqa: E402
from structures import BRASS, ROPE, TEAL, collar, rope, save  # noqa: E402
from wildlife import plume  # noqa: E402

STRAW = ("dcb25c", "e8c678", "c9994a", "d4a650")
FLEECE = ("f3e8d0", "e9dabd", "f8f0de")
BROWN_WOOL, GRAY_WOOL = "8a6248", "b9a58c"
WAX, WAX_DARK = "e8b04a", "c98a32"
BAMBOO, BAMBOO_GREEN = "d2b566", "9fae5c"
BLADES = ("6f9345", "8aa650", "7a9c4b")
SHELLS = (("f0d2b8", "d99a7c"), ("f3e6cf", "d8b48c"), ("e6b49c", "bf7a62"), ("e9dcc8", "a98f80"))


# --- Shared parts --------------------------------------------------------------------------

def sheet(m, grid, out, thickness, front, back=None):
    """A thin solid from rows of points. "front" and "back" give the color at (row, column)."""
    back = back or front
    push = mul(unit(out), -thickness)
    fore = [[m.point(p, front(i, j)) for j, p in enumerate(row)] for i, row in enumerate(grid)]
    rear = [[m.point(add(p, push), back(i, j)) for j, p in enumerate(row)] for i, row in enumerate(grid)]
    rows, columns = len(grid), len(grid[0])
    a, b, c = grid[rows//2][columns//2], grid[rows//2][columns//2-1], grid[rows//2-1][columns//2]
    is_out = sum(u*v for u, v in zip(cross(sub(b, a), sub(c, a)), out)) > 0

    def quad(p, q, r, s, flip):
        faces = [(p, q, r), (r, s, p)]
        m.faces.extend(faces if flip else [face[::-1] for face in faces])
    for i in range(1, rows):
        for j in range(1, columns):
            quad(fore[i][j], fore[i][j-1], fore[i-1][j-1], fore[i-1][j], is_out)
            quad(rear[i][j], rear[i][j-1], rear[i-1][j-1], rear[i-1][j], not is_out)
    for i in range(1, rows):
        quad(fore[i][0], rear[i][0], rear[i-1][0], fore[i-1][0], is_out)
        quad(fore[i][-1], rear[i][-1], rear[i-1][-1], fore[i-1][-1], not is_out)
    for j in range(1, columns):
        quad(fore[0][j], fore[0][j-1], rear[0][j-1], rear[0][j], is_out)
        quad(fore[-1][j], fore[-1][j-1], rear[-1][j-1], rear[-1][j], not is_out)


def scallop(m, at, out, up, r, colors, chip=0.0, ribs=9, fine=8, spread=1.12):
    """A fan shell. "at" is its hinge, "out" the way it bulges and "chip" where a bit is missing."""
    out, up = unit(out), unit(up)
    side = cross(up, out)
    pale, band = paint(colors[0]), paint(colors[1])
    rows, columns = 11, ribs*fine+1
    grid = []
    for i in range(rows):
        k = .05+.95*i/(rows-1)
        row = []
        for j in range(columns):
            t = (j/(columns-1)*2-1)*spread
            rib = 2*abs(sin(ribs*pi*j/(columns-1)))**.7-1
            reach = r*k*(1+.028*rib*k*k)*(1-.1*abs(t)**2)
            if chip and k > .6:
                reach *= 1-.09*smooth(.12, .05, abs(t-chip))*smooth(.75, 1, k)
            dome = r*(.3*sin(min(k*1.12, 1)*pi*.86)*cos(t*.95)+.022*rib*k)
            row.append(add(at, mul(up, reach*cos(t)), mul(side, reach*sin(t)*1.04), mul(out, dome)))
        grid.append(row)

    def tint(i, j):
        k = i/(rows-1)
        rib = 2*abs(sin(ribs*pi*j/(columns-1)))**.7-1
        return mul(mix(pale, band, .75*max(0, sin(k*15))**2*smooth(.1, .5, k)+.25*(1-k)), .92+.09*rib+.08*k)
    sheet(m, grid, out, r*.05, tint, lambda i, j: mul(paint("fbeedd"), .84+.12*i/(rows-1)))
    # The two little ears at the hinge.
    for s in (-1, 1):
        m.sweep([(add(at, mul(side, .02*r*s), mul(out, .03*r)), .05*r, .85), (add(at, mul(side, .2*r*s), mul(up, .04*r), mul(out, .02*r)), .045*r, 1), (add(at, mul(side, .27*r*s), mul(up, .06*r)), .015*r, 1)], colors[0], 7, out)


def whelk(m, at, axis, r, colors, turns=3.2):
    """A turreted shell. "at" is the middle of its mouth end and its tip points along the axis."""
    axis = unit(axis)
    side = unit(cross(axis, X if abs(axis[0]) < .8 else Y))
    over = cross(side, axis)
    path = []
    count = round(turns*11)
    for i in range(count+1):
        t = i/count
        s = 1-t*.93
        a = t*turns*tau
        path.append((add(at, mul(axis, r*2.1*(1-s**1.15)), mul(side, r*.52*s*cos(a)), mul(over, r*.52*s*sin(a))), r*.52*s, .92+.13*sin(5*a)*.5+.1*t))
    m.sweep(path, colors[0], 11, axis, deform=lambda p, a, i, tint: (p, mix(tint, paint(colors[1]), .6*max(0, cos(a+.6))**3)))


def coat(m, first, count, length, width, colors, seed=1, droop=.25, keep=None):
    """Covers every face since "first" with soft little tufts, spread evenly over the surface."""
    rng = random.Random(seed)
    faces = m.faces[first:]
    areas = []
    for a, b, c in faces:
        n = cross(sub(m.points[b], m.points[a]), sub(m.points[c], m.points[a]))
        areas.append(sqrt(sum(v*v for v in n)))
    whole, reached, spread = sum(areas), 0, []
    for face, area in zip(faces, areas):
        reached += area/whole*count
        spread += [face]*(int(reached)-len(spread))
    for i, (a, b, c) in enumerate(spread):
        u, v = rng.random(), rng.random()
        if u+v > 1:
            u, v = 1-u, 1-v
        p = add(m.points[a], mul(sub(m.points[b], m.points[a]), u), mul(sub(m.points[c], m.points[a]), v))
        n = unit(cross(sub(m.points[b], m.points[a]), sub(m.points[c], m.points[a])))
        if keep and not keep(p, n):
            continue
        k = rng.uniform(.75, 1.25)
        lean = add(n, (rng.uniform(-.4, .4), rng.uniform(-.4, .4)-droop, rng.uniform(-.4, .4)))
        clump(m, p, n, unit(lean), length*k, width*k, colors[i % len(colors)])


def clump(m, p, normal, way, length, width, color):
    side = unit(cross(normal, X if abs(normal[0]) < .8 else Y))
    over = cross(normal, side)
    rings = []
    for along, wide, shade in ((-.3, .8, .8), (.45, 1, .98)):
        middle = add(p, mul(normal, along*length*.6), mul(way, along*length*.4))
        rings.append([m.point(add(middle, mul(side, width*wide*cos(j*tau/4)), mul(over, width*wide*sin(j*tau/4))), paint(color, shade)) for j in range(4)])
    tip = m.point(add(p, mul(way, length)), paint(color, 1.1))
    # Which way around the rings go does not depend on the direction, because side and over follow it.
    for j in range(4):
        a, b = rings[0][j-1], rings[0][j]
        c, d = rings[1][j], rings[1][j-1]
        m.faces.extend([(a, b, c), (c, d, a), (rings[1][j-1], rings[1][j], tip)])


def puff(m, at, radii, seed, color=FLEECE[0], n=26, curl=1.0, whorl=None):
    """A lump of wool, with soft waves all over. "whorl" is the way that a rolled lock faces."""
    if whorl:
        across = unit(cross(whorl, X if abs(whorl[0]) < .8 else Y))
        over = cross(whorl, across)
    rows = round(n*.6)
    last = None
    for i in range(rows+1):
        b = .06+(pi-.12)*i/rows
        row = []
        for j in range(n):
            a = j*tau/n
            way = (sin(b)*cos(a), cos(b), sin(b)*sin(a))
            q = add(mul(way, 2.7), (seed*3.1, seed*1.7, 0))
            lumps = abs(noise.noise(q))
            fine = abs(noise.noise(mul(q, 2.3)))
            k = 1+curl*(.24*lumps+.07*fine-.07)
            groove = 0
            if whorl:
                # The lock winds inwards, as a snail shell does.
                u, v = (sum(p*q for p, q in zip(way, side)) for side in (across, over))
                groove = max(0, cos(atan2(v, u)-9.5*sqrt(u*u+v*v)+seed))**3*smooth(-.35, .1, sum(p*q for p, q in zip(way, whorl)))
                k -= .17*groove
            row.append(m.point(add(at, tuple(r*w*k for r, w in zip(radii, way))), paint(color, .92+.2*lumps+.1*fine+.05*way[1]-.34*groove)))
        if last:
            m.strip(last, row)
        else:
            m.cap(row[::-1])
        last = row
    m.cap(last)


def fleece(m, at, radii, seed, tone=0, curls=24, n=16):
    """A lock of raw wool: small puffs packed together, as on the footstool."""
    puff(m, at, mul(radii, .8), seed, FLEECE[tone], n+4, .5)
    size = 1.95/sqrt(curls)
    for i in range(curls):
        y = 1-2*(i+.5)/curls
        a = i*GOLDEN+seed
        s = sqrt(1-y*y)
        way = (s*cos(a), y, s*sin(a))
        r = size*(1+.2*sin(5*i+seed))
        puff(m, add(at, tuple(u*v*.74 for u, v in zip(radii, way))), tuple(u*r for u in radii), i+seed*5, FLEECE[(tone+(i % 4 == 0)) % 3], n+2, .75, unit(way))


def wisp(m, points, r, seed):
    """Loose wool that trails off in ever smaller puffs."""
    for i, p in enumerate(points):
        k = r*(1-.72*i/(len(points)-1))
        puff(m, p, (k*1.25, k*.85, k), seed+i, FLEECE[(seed+i) % 3], 12, .75)


def cane(m, a, b, r, color=BAMBOO, seed=0, step=.23, n=12, cut=(True, True)):
    """A length of bamboo, with its joints, and hollow where it is cut."""
    along = sub(b, a)
    long = sqrt(sum(v*v for v in along))
    way = unit(along)
    ref = X if abs(way[0]) < .8 else Y
    rows = [(0, 1, .84)]
    at = step*(.35+.5*((seed*.618) % 1))
    while at < long-.04:
        rows += [(at-step*.4, .975, 1), (at-.016, .97, .97), (at-.006, 1.09, 1.08), (at+.002, 1.1, 1.1), (at+.008, .97, .72), (at+.022, .96, .95)]
        at += step*(.94+.12*sin(3*at+seed))
    rows = sorted(row for row in rows if 0 <= row[0] < long)+[(long, 1, .98)]
    tint = lambda p, t, i, c: (p, mul(c, 1+.05*sin(t*2+seed)))
    m.sweep([(add(a, mul(way, t)), r*k, s) for t, k, s in rows], color, n, ref, fixed=way, deform=tint)
    for end, point, out in ((0, a, mul(way, -1)), (1, b, way)):
        if cut[end]:
            m.profile(point, [(0, r*.98, 1.05), (.003, r*.9, 1.22), (.003, r*.62, 1.18), (.0032, r*.6, .5), (.0034, r*.02, .32)], color, n, out, ref=ref, caps=False)


def spray(m, root, way, size, count=5, colors=BLADES, seed=0):
    """A spray of bamboo leaves."""
    way = unit(way)
    for i in range(count):
        a = seed+i*GOLDEN
        tip = add(root, mul(way, size*(.7+.3*sin(i*2+seed))), (size*.55*cos(a), size*(.12-.4*((i*.38) % 1)), size*.55*sin(a)))
        plume(m, root, tip, size*.11, colors[i % 3], normal=unit((.2*cos(a), 1, .2*sin(a))), distant=True)


def stalk(m, a, b, color, r=.0075):
    """One straw, a little bent."""
    middle = add(mul(add(a, b), .5), (0, .006, 0))
    m.sweep([(a, r*.9, .8), (middle, r, 1), (b, r*.85, 1.12)], color, 5, Y if abs(unit(sub(b, a))[1]) < .8 else X)


def ear(m, at, way, size, color=STRAW[1], pairs=6):
    """An ear of grain with short whiskers."""
    way = unit(way)
    side = unit(cross(way, Z if abs(way[2]) < .8 else X))
    over = cross(side, way)
    for i in range(pairs):
        for s in range(3):
            a = s*tau/3+i*.9
            out = add(mul(side, cos(a)), mul(over, sin(a)))
            root = add(at, mul(way, size*i/pairs*.8))
            plume(m, root, add(root, mul(way, size*.26), mul(out, size*.1)), size*.075, (color, STRAW[0], STRAW[3])[(i+s) % 3], normal=out, thickness=.7, distant=True)
    for s in range(3):
        a = s*tau/3
        root = add(at, mul(way, size*.8))
        m.sweep([(root, size*.018, .9), (add(root, mul(way, size*.42), mul(side, size*.13*cos(a)), mul(over, size*.13*sin(a))), size*.004, 1.1)], STRAW[1], 4, out)


def plait(m, points, r, colors, faces=Z, strands=3, tight=5.5):
    """Three strands braided along a path."""
    dense = []
    for (a, b) in zip(points, points[1:]):
        dense += [add(mul(a, 1-k/8), mul(b, k/8)) for k in range(8)]
    dense.append(points[-1])
    for strand in range(strands):
        path = []
        gone = 0
        for i, p in enumerate(dense):
            along = unit(sub(dense[min(i+1, len(dense)-1)], dense[max(i-1, 0)]))
            if i:
                gone += sqrt(sum(v*v for v in sub(p, dense[i-1])))
            wide = unit(cross(along, faces))
            t = gone/r/tight*tau+strand*tau/strands
            path.append((add(p, mul(wide, r*1.05*sin(t)), mul(faces, r*.5*sin(2*t))), r*.68, .98+.1*sin(2*t)))
        m.sweep(path, colors[strand % len(colors)], 7, faces)


def sagging(a, b, drop, count):
    return [add(mul(a, 1-i/(count-1)), mul(b, i/(count-1)), (0, -drop*4*(i/(count-1))*(1-i/(count-1)), 0)) for i in range(count)]


# --- Where the ingredients are found -------------------------------------------------------

def node_straw():
    m = Relief()
    # Last year's prairie grass, dry and golden, in one thick tussock.
    rng = random.Random(4)
    for i in range(74):
        a = i*GOLDEN
        k = ((i+.5)/74)**.5
        root = (.2*k*cos(a), -.03, .2*k*sin(a))
        high = 1.12-.35*k+rng.uniform(-.1, .1)
        lean = .12+.42*k
        path = [(add(root, (lean*t*t*cos(a+.2*sin(i)), high*t*(1-.13*t*k), lean*t*t*sin(a+.2*sin(i)))), .0125*(1-.55*t), .7+.45*t) for t in (0, .25, .5, .75, 1)]
        m.sweep(path, STRAW[i % 4], 5, X)
        if i % 3 == 0:
            ear(m, path[-1][0], sub(path[-1][0], path[-2][0]), .17, pairs=4)
    for i in range(34):
        a = i*GOLDEN+1
        root = (.2*cos(a), 0, .2*sin(a))
        plume(m, root, add(root, (.36*cos(a), .16+.16*((i*.38) % 1), .36*sin(a))), .02, (STRAW[2], "b9934c", "a3a055")[i % 3], normal=unit((cos(a), .5, sin(a))), distant=True)
    grass(m, ((-.36, .1), (.24, .32), (.1, -.36)), .2)
    save(m, "node_straw")


def moss_pad(m, center, radii, count, seed, length=.034, width=.0145):
    """A deep cushion of moss."""
    first = len(m.faces)

    def lumps(p, a, row, tint):
        k = 1+.09*sin(3*a+seed)+.05*sin(5*a+2*seed)
        return (center[0]+(p[0]-center[0])*k, p[1], center[2]+(p[2]-center[2])*k*radii[2]/radii[0]), tint
    m.profile(center, [(-.02, radii[0]*.96, .6), (radii[1]*.3, radii[0], .8), (radii[1]*.65, radii[0]*.83, .95), (radii[1]*.9, radii[0]*.5, 1), (radii[1], radii[0]*.04, 1.05)], MOSS[0], 22, deform=lumps, caps=False)
    coat(m, first, count, length, width, MOSS, seed)


def node_moss():
    m = Relief()
    log(m, 0, .21, .22, -.7, .66, "7a5136", 2.3)
    log(m, -.36, .1, .11, -.2, .5, "8a5c3c", 4.4)
    for i, (x, y, z, r) in enumerate(((.0, .37, .22, .23), (-.03, .38, -.24, .25), (.16, .3, .5, .13), (-.17, .29, -.52, .15), (-.36, .17, .2, .14))):
        moss_pad(m, (x, y, z), (r, .13, r*1.1), 480 if r > .2 else 240, i+1)
    # Spore stalks catch the light above it.
    for i in range(22):
        a = i*GOLDEN
        x, z = .15*cos(a)*(.4+.6*((i*.618) % 1)), .15*sin(a)+(-.24 if i % 2 else .22)
        m.sweep([((x, .47, z), .0045, .8), ((x+.012, .6, z), .004, 1), ((x+.02, .625, z), .0095, 1.05), ((x+.024, .645, z), .003, 1)], "b8743c", 5, X)
    tuft(m, (.27, .02, -.2), .3, .3, 9, .028, ("5f8a4a", "76a052", "6b9850"))
    grass(m, ((-.3, -.45), (.3, .55), (-.52, .4)))
    save(m, "node_moss")


def node_shells():
    m = Relief()
    # A tide line of chipped shells on a low hump of sand.

    def dunes(p, a, row, tint):
        k = 1+.08*sin(2*a+.5)+.04*sin(5*a)
        return (p[0]*k, p[1]+.01*sin(38*p[0]+9*p[2]), p[2]*k*.8), mul(tint, 1+.07*sin(38*p[0]+9*p[2]))
    m.profile(O, [(-.04, .72, .8), (.02, .66, .95), (.06, .5, 1.02), (.095, .32, 1.04), (.11, .14, 1.05), (.115, .01, 1.06)], "e2c593", 40, deform=dunes, caps=False)
    for i, (x, z, r, turn, lean) in enumerate(((-.2, .16, .24, .4, .75), (.2, .12, .22, -.5, .65), (.02, -.17, .25, 2.4, .7), (-.42, -.05, .16, 1.2, .8), (.44, -.08, .17, -1.7, .85), (.06, .36, .15, -.2, .8))):
        up = unit((sin(turn), .35, cos(turn)))
        out = unit((sin(turn)*-.35, 1, cos(turn)*-.35))
        scallop(m, (x-.5*r*up[0], .1-.12*max(abs(x), abs(z)), z-.5*r*up[2]), out, up, r, SHELLS[i % 4], (.45, -.5, 0, .3, -.3, .6)[i])
    whelk(m, (.0, .16, .1), (.6, .25, .5), .085, SHELLS[1])
    whelk(m, (-.36, .08, .3), (-.8, .15, .3), .06, SHELLS[2])
    whelk(m, (.4, .08, .28), (.4, .2, -.8), .055, SHELLS[3])
    # Pebbles and beach grass break up the edge of the sand.
    for i in range(15):
        a = i*tau/15+.3*sin(5*i)
        s = .03+.018*sin(7*i)
        rock(m, (.63*cos(a)*(1+.08*sin(2*a+.5)), .012, .5*sin(a)*(1+.08*sin(2*a+.5))), (s*1.25, s*.75, s), 870+i, triangles=60, moss=0)
    grass(m, ((-.6, -.2), (.55, -.3), (.62, .2), (-.45, .42), (.1, -.52)), .19)
    # A twist of dry weed.
    for i in range(9):
        a = 2.6+.11*i
        plume(m, (.5*cos(a), .05, .45*sin(a)), (.62*cos(a+.3), .07+.03*sin(4*i), .55*sin(a+.3)), .02, ("6d7448", "8a7a45")[i % 2], distant=True)
    save(m, "node_shells")


def node_wool():
    m = Relief()
    # A wind-bent thorn bush where goats have rubbed past.
    rng = random.Random(9)
    tips = []
    for i in range(9):
        a = i*tau/9+.3*sin(5*i)
        lean = .34+.16*((i*.618) % 1)
        high = .72+.2*sin(2*i)
        path = []
        for k in range(6):
            t = k/5
            path.append(((.05*cos(a)+lean*t**1.3*cos(a)+.14*t*t, -.04+high*t**.9, .05*sin(a)+lean*t**1.3*sin(a)+.02*sin(6*t+i)), .03*(1-.72*t), .75+.35*t))
        m.sweep(path, ("7a5a44", "8a6a50")[i % 2], 8, X)
        tips.append(path[-1][0])
        for k in (2, 3, 4):
            p = path[k][0]
            b = a+(1 if k % 2 else -1)*1.0
            tip = add(p, (.2*cos(b), .12, .2*sin(b)))
            m.sweep([(p, .013, .8), (add(mul(add(p, tip), .5), (0, .02, 0)), .01, .95), (tip, .004, 1.1)], "8a6a50", 6, X)
            tips.append(tip)
    for i, p in enumerate(tips):
        if i % 4 == 1:
            s = .75+.5*((i*.618) % 1)
            fleece(m, add(p, (0, -.03, 0)), (.12*s, .09*s, .115*s), i, i % 3, 8, 16)
            wisp(m, [add(p, (.09*s+.045*k, -.07*s-.022*k+.006*k*k, .02*k)) for k in range(4)], .042*s, i)
        else:
            for k in range(4):
                a = k*GOLDEN+i
                plume(m, p, add(p, (.06*cos(a), .035+.02*sin(3*k), .06*sin(a))), .017, ("7f9166", "93a578", "6d8058")[k % 3], distant=True)
    fleece(m, (.09, .3, .1), (.16, .125, .15), 41, 1, 10, 18)
    fleece(m, (-.1, .42, -.05), (.13, .1, .12), 42, 2, 9, 18)
    for i in range(5):
        a = i*tau/5+.5
        stone(m, (.34*cos(a), .03, .32*sin(a)), (.12+.03*sin(3*i), .075, .1), 910+i, 90, moss=.2)
    grass(m, ((-.38, .2), (.26, -.32), (.4, .18)), .16)
    save(m, "node_wool")


def node_bamboo():
    m = Relief()
    for i, (x, z, high, lean, r) in enumerate(((0, .02, 1.75, .02, .045), (-.17, .06, 1.5, -.12, .038), (.16, -.04, 1.6, .13, .04), (.05, -.19, 1.36, .04, .034),
                                               (-.1, -.15, 1.65, -.07, .038), (.11, .17, 1.15, .1, .032), (-.24, -.1, .98, -.16, .028), (.26, .1, 1.0, .2, .028))):
        top = (x+lean, high, z+.08*sin(3*i))
        cane(m, (x, -.05, z), top, r, (BAMBOO_GREEN, "b3b55f", "8fa556")[i % 3], i, .24, 11)
        for k in range(4):
            t = .5+.15*k
            p = add(mul((x, -.05, z), 1-t), mul(top, t))
            a = i*1.3+k*2.4
            spray(m, p, (cos(a), .35, sin(a)), .27, 5, seed=i+k)
        # The thin tip arches over.
        b = i*2.1
        tip = [(add(top, (.3*t*t*cos(b), .34*t*(1-.35*t), .3*t*t*sin(b))), r*(1-.9*t)*.8, 1+.08*t) for t in (0, .3, .6, .85, 1)]
        m.sweep(tip, (BAMBOO_GREEN, "b3b55f", "8fa556")[i % 3], 7, X, soften=True)
        for k in (1, 2, 3, 4):
            spray(m, tip[k][0], sub(tip[k][0], tip[k-1][0]), .17, 3, seed=i+k)
    m.profile(O, [(-.04, .5, .7), (.015, .44, .9), (.045, .3, 1), (.06, .12, 1.05), (.062, .01, 1.05)], "7a5a3c", 30,
              deform=lambda p, a, row, c: ((p[0]*(1+.09*sin(3*a)+.04*sin(7*a)), p[1]+.007*sin(5*a+2*row), p[2]*(1+.09*sin(3*a)+.04*sin(7*a))), mul(c, 1+.09*sin(9*a+2*row))), caps=False)
    # New shoots push up beside the cut stumps.
    for x, z, h in ((.3, .28, .2), (-.3, .24, .15)):
        m.sweep([((x, -.02, z), .04, .7), ((x, h*.5, z), .036, .95), ((x, h, z), .003, 1.1)], "a98a52", 10, X)
        for k in range(5):
            a = k*GOLDEN
            plume(m, (x+.03*cos(a), h*.14*k, z+.03*sin(a)), (x+.02*cos(a), h*.14*k+.09, z+.02*sin(a)), .024, ("8a6a42", "a5b063")[k % 2], normal=(cos(a), 0, sin(a)), distant=True)
    cane(m, (.02, -.03, .33), (.02, .09, .33), .04, BAMBOO_GREEN, 3, .3)
    for i in range(18):
        a = i*GOLDEN
        r = .42*((i+.5)/18)**.5
        plume(m, (r*cos(a), .01, r*sin(a)), (r*cos(a)+.13*cos(3*i), .025, r*sin(a)+.13*sin(3*i)), .015, ("c9ab62", "a89a50")[i % 2], distant=True)
    save(m, "node_bamboo")


# --- The ingredients, for the inventory ----------------------------------------------------

def material_straw():
    """A sheaf lying down, so that it isn't taken for the standing bundle of willow."""
    m = Relief()
    along = unit((1, .34, 0))
    up = unit(cross(Z, along))
    at = lambda x, y, z: add((0, .2, 0), mul(along, x), mul(up, y), (0, 0, z))
    for i in range(58):
        a = i*GOLDEN
        k = ((i+.4)/58)**.5
        y, z = .13*k*cos(a), .13*k*sin(a)
        end = .3+.05*sin(i*2.7)
        m.sweep([(at(-end-.02, y*1.75, z*1.75), .0145, 1.06), (at(0, y, z), .0135, 1.08), (at(end, y*1.9, z*1.9), .012, 1.12)], STRAW[i % 4], 5, up)
        if i % 2 == 0:
            tip = at(end-.01, y*1.9, z*1.9)
            ear(m, tip, add(along, mul(up, y*2.4), (0, 0, z*2.4)), .25, pairs=5)
    for x in (-.035, 0, .035):
        ring = [at(x, .152*cos(j*tau/20), .152*sin(j*tau/20)) for j in range(21)]
        m.sweep([(p, .018, 1) for p in ring], ROPE, 7, along)
    save(m, "material_straw")


def material_moss():
    m = Relief()
    stone(m, (0, .06, 0), (.33, .09, .27), 921, 200, ("6b4b34", "7a5639", "5d412e"), 0)
    moss_pad(m, (0, .1, 0), (.3, .22, .26), 1100, 3, .036, .0145)
    for i in range(12):
        a = i*GOLDEN
        r = .2*((i+.5)/12)**.5
        x, z = r*cos(a), r*sin(a)
        m.sweep([((x, .24, z), .005, .8), ((x+.015, .4, z), .0045, 1), ((x+.02, .43, z), .012, 1.05), ((x+.024, .455, z), .003, 1)], "b8743c", 6, X)
    save(m, "material_moss")


def material_shells():
    m = Relief()
    scallop(m, (-.14, .0, .02), (-.1, .25, 1), (-.25, 1, 0), .4, SHELLS[0])
    scallop(m, (.17, .0, -.05), (.15, .25, 1), (.35, 1, -.1), .34, SHELLS[1])
    whelk(m, (.02, .1, .24), (.9, .25, .1), .1, SHELLS[2])
    save(m, "material_shells")


def material_wool():
    m = Relief()
    fleece(m, (-.13, .18, 0), (.24, .19, .21), 1, 0, 15, 30)
    fleece(m, (.17, .15, .04), (.2, .16, .18), 2, 2, 13, 28)
    fleece(m, (.01, .35, -.03), (.19, .15, .17), 3, 0, 12, 28)
    wisp(m, ((.3, .08, .12), (.37, .055, .15), (.43, .045, .14), (.47, .04, .11), (.5, .035, .08)), .07, 4)
    save(m, "material_wool")


def material_bamboo():
    m = Relief()
    for i, (x, y) in enumerate(((-.15, .08), (0, .08), (.15, .08), (-.075, .21), (.075, .21), (0, .34))):
        cane(m, (x, y, -.5+.04*sin(3*i)), (x, y, .5+.05*sin(5*i)), .072, (BAMBOO, "c3b562", BAMBOO_GREEN)[i % 3], i, .34, 16)
    for z in (-.24, .24):
        rope(m, [(-.2, -.005), (-.243, .08), (-.2, .2), (-.1, .36), (0, .43), (.1, .36), (.2, .2), (.243, .08), (.2, -.005), (0, -.012)], z, .019)
    m.plain()
    save(m, "material_bamboo")


def material_beeswax():
    m = Relief()
    # A cake of wax pressed from a comb, with its cells still showing.
    def round_off(p, a, row, tint):
        k = (abs(cos(a))**5+abs(sin(a))**5)**(-1/5)
        return (p[0]*k, p[1], p[2]*k*.74), tint
    m.profile(O, [(0, .25, .72), (.02, .275, .9), (.1, .285, 1), (.15, .278, 1.05), (.17, .255, 1.1), (.172, .12, 1.06), (.172, .005, 1.06)], WAX, 48, deform=round_off, caps=False)
    for row in range(-2, 3):
        for k in range(-3, 4):
            x, z = .078*k+.039*(row % 2), .067*row
            if abs(x) < .23 and abs(z) < .16:
                m.profile((x, .166, z), [(0, .04, .9), (.012, .036, 1.12), (.012, .027, 1.02), (.002, .02, .7), (.001, .001, .68)], WAX, 6, caps=False)
    # Two small poured cakes, each stamped with a flower.
    for x, y, z, r, tone in ((.29, .0, .2, .092, WAX_DARK), (-.27, .0, .235, .074, WAX)):
        m.profile((x, y, z), [(0, r*.86, .7), (r*.12, r, .9), (r*.55, r, 1), (r*.72, r*.93, 1.12), (r*.78, r*.8, 1.14), (r*.7, r*.72, .8), (r*.68, r*.1, .98)], tone, 30)
        for k in range(6):
            a = k*tau/6
            m.sweep([((x+r*q*cos(a), y+r*.7, z+r*q*sin(a)), r*w, shade) for q, w, shade in ((.12, .05, .9), (.36, .13, 1.1), (.58, .05, 1.16))], tone, 8, Y)
        m.profile((x, y+r*.68, z), [(0, r*.13, .9), (r*.12, r*.1, 1.14)], tone, 10)
    save(m, "material_beeswax")


# --- Seats ---------------------------------------------------------------------------------

def straw_bale():
    m = Relief()
    half = (.45, .21, .27)
    rows, n = 19, 56
    last = None
    for i in range(rows):
        t = i/(rows-1)*2-1
        k = (1-abs(t)**9)**.16 if abs(t) < 1 else 0
        k = max(k, .02)
        tie = .035*sum(smooth(.075, 0, abs(t*half[0]-s*.2)) for s in (-1, 1))
        row = []
        for j in range(n):
            a = j*tau/n
            q = (abs(cos(a))**6+abs(sin(a))**6)**(-1/6)
            rough = 1+.018*sin(7*a+5*t)+.012*sin(17*a-9*t)-tie
            shade = .7+.08*sin(23*a+3*sin(4*t))
            row.append(m.point((half[0]*t*(1+.012*sin(5*a)), half[1]+half[1]*k*q*sin(a)*rough, half[2]*k*q*cos(a)*rough), paint(STRAW[3], shade)))
        if last:
            m.strip(row, last)
        last = row
    rng = random.Random(11)

    def around(a, out=0.0):
        """A point on the skin of the bale, seen from its end."""
        q = (abs(cos(a))**6+abs(sin(a))**6)**(-1/6)
        return half[1]+(half[1]+out)*q*sin(a), (half[2]+out)*q*cos(a)
    # Straws lie along the bale on every side but the bottom, right out to its ends.
    for i in range(980):
        a = rng.uniform(-.7, pi+.7)
        long = rng.uniform(.15, .3)
        x = rng.uniform(-.49, .49-long)
        lift = rng.uniform(-.004, .005)
        y, z = around(a, lift)
        far_y, far_z = around(a+rng.uniform(-.13, .13), lift+rng.uniform(-.002, .009))
        stalk(m, (x, max(y, .012), z), (x+long, max(far_y, .012), far_z), STRAW[i % 4], rng.uniform(.006, .0088))
    # Cut ends, over the whole of both faces.
    for i in range(860):
        s = 1 if i % 2 else -1
        a, k = i*GOLDEN, sqrt((i+.5)/860)
        y, z = around(a, -.012)
        y, z = max(half[1]+(y-half[1])*k+rng.uniform(-.008, .008), .014), z*k+rng.uniform(-.008, .008)
        stalk(m, (.41*s, y, z), ((.466+rng.uniform(0, .032))*s, y+rng.uniform(-.014, .014), z+rng.uniform(-.014, .014)), STRAW[i % 4], .0088)
    for s in (-1, 1):
        for strand in range(2):
            path = []
            for j in range(56):
                a = j*tau/56
                y, z = around(a, .011)
                path.append(((.2*s+.011*(-1)**strand*cos(5*a), y, z), .0125, 1.04+.06*(j % 2)))
            hoop(m, path, (ROPE, "c9a368")[strand], 7, X)
        ball(m, (.2*s, .438, .1), (.03, .02, .026), ROPE, 14)
        for k in (-1, 1):
            m.cord([(.2*s, .443, .1), (.2*s+.045*k, .462, .115), (.2*s+.075*k, .445, .14), (.2*s+.085*k, .432, .165)], .0105, ROPE, 7, Y, True)
    save(m, "straw_bale")


def moss_cushion():
    m = Relief()
    first = len(m.faces)

    def plump(p, a, row, tint):
        k = 1+.025*sin(6*a+.4)+.014*sin(11*a)
        dent = .055*smooth(.17, 0, sqrt(p[0]**2+p[2]**2))*(p[1] > .12)
        return (p[0]*k, p[1]-dent, p[2]*k), tint
    m.profile(O, [(-.02, .27, .6), (.02, .31, .75), (.07, .335, .9), (.13, .325, .95), (.18, .27, 1), (.205, .19, 1), (.212, .1, 1), (.21, .01, 1)], MOSS[0], 40, deform=plump, caps=False)
    coat(m, first, 2600, .027, .0115, MOSS+("8aa24c",), 5, .15)
    # Two willow rods twisted around its foot keep it in shape.
    for strand in range(2):
        hoop(m, [((.352*cos(i*tau/60), .06+.018*cos(i*tau/5+strand*pi), .352*sin(i*tau/60)), .0195, .95+.08*(i % 2)) for i in range(60)], (WILLOW, WILLOW_DARK)[strand], 7)
    for i, (x, z, r) in enumerate(((.2, .16, .044), (.265, .08, .034), (.13, .235, .032), (-.24, -.12, .038), (-.2, -.19, .03), (-.17, .21, .03))):
        bloom(m, (x, .222-.24*(sqrt(x*x+z*z)-.24), z), (x, 1, z), r, (CREAM, "eec0b4")[i % 2])
    save(m, "moss_cushion")


def woolly_footstool():
    m = Relief()
    for i in range(4):
        a = pi/4+i*tau/4
        x, z = cos(a), sin(a)
        first = len(m.points)
        m.sweep([((.255*x, -.02, .2*z), .02, .7), ((.25*x, .02, .195*z), .026, .95), ((.235*x, .1, .185*z), .021, 1), ((.225*x, .15, .178*z), .03, 1.04), ((.22*x, .19, .175*z), .024, 1), ((.21*x, .27, .17*z), .028, .9)], OAK, 12, X)
        m.mark("upright", first, .2*i)
    for s in (-1, 1):
        m.cord([(-.17, .1, .13*s), (.17, .1, .13*s)], .013, DARK, 9, Y)
        m.cord([(.165*s, .1, -.13), (.165*s, .1, .13)], .013, DARK, 9, Y)
    first = len(m.points)

    def oval_(p, a, row, tint):
        return (p[0]*1.18, p[1], p[2]*.92), tint
    m.profile(O, [(.225, .22, .7), (.232, .245, .95), (.262, .25, 1), (.27, .235, 1)], HONEY, 40, deform=oval_)
    m.mark("board", first, .4)
    for i in range(18):
        a = i*tau/18
        ball(m, (.294*cos(a), .247, .229*sin(a)), (.008, .008, .008), BRASS, 0)
    # The fleece hangs a little over the edge.
    puff(m, (0, .295, 0), (.225, .055, .175), 7, FLEECE[1], 40, .5)
    for i in range(34):
        a = i*GOLDEN
        k = ((i+.6)/34)**.5
        x, z = .25*k*cos(a), .195*k*sin(a)
        r = .062+.01*sin(5*i)
        puff(m, (x, .272+.05*sqrt(max(0, 1-k*k*.98)), z), (r, r*.78, r), i, FLEECE[(i*2) % 3], 22, .75, unit((.4*k*cos(a), 1, .4*k*sin(a))))
    save(m, "woolly_footstool")


# --- Lights --------------------------------------------------------------------------------

CANDLE = ("f2c874", "f4cd7e", "efc16c")
CANDLES = ((-.055, .215, -.03, .05), (.07, .15, -.035, .045), (.005, .1, .075, .045))


def candle_cluster():
    m = Relief()
    m.profile(O, [(0, .13, .65), (.01, .15, .85), (.02, .185, .98), (.04, .205, 1.06), (.046, .2, 1.1), (.04, .185, .9), (.022, .16, .78), (.018, .004, .8)], CLAY, 44, caps=False)
    collar(m, (0, .034, 0), .203, .012, "e9c48a", n=44)
    # A loop to carry it by.
    m.sweep([((.19+.05*sin(k*pi/8), .036+.03*sin(k*pi/4)*.4, .045*cos(k*pi/8)), .012, 1) for k in range(9)], CLAY, 9, Y, soften=True)
    for i, (x, h, z, r) in enumerate(CANDLES):
        y = .018
        # Rolled from a sheet of wax, so that the edge shows as a step.
        def roll(p, a, row, tint):
            k = 1+.1*((a/tau+.1*i) % 1)-.03
            cells = .5+.5*cos(9*a+pi*(row % 2))
            return (x+(p[0]-x)*k, p[1]-(.012*sin(a+i) if row > 8 else 0), z+(p[2]-z)*k), mul(tint, .93+.12*cells)
        rows = [(0, r*.98, 1.04)]+[(h*(.06+.11*k), r, 1.12+.01*k) for k in range(9)]+[(h, r*.96, 1.2), (h-.004, r*.75, 1.2), (h-.012, r*.3, 1.12), (h-.013, r*.02, 1.08)]
        m.profile((x, y, z), rows, CANDLE[i], 30, deform=roll, caps=False)
        for k in range(3):
            a = 1.1+k*2.1+i
            long = h*(.25+.18*k)
            over = lambda k, down: (x+r*k*cos(a), y+h-down, z+r*k*sin(a))
            m.sweep([(over(.72, .007), .012, 1.2), (over(.95, .003), .0135, 1.2), (over(1.03, .016), .012, 1.18), (over(1.03, long*.6), .009, 1.15), (over(1.03, long), .0125, 1.15), (over(1.02, long+.013), .003, 1.1)], CANDLE[i], 9, X, soften=True)
        m.sweep([((x, y+h-.016, z), .0045, 1), ((x+.002, y+h+.012, z), .004, .8), ((x+.006, y+h+.024, z), .003, .6)], "4a3a34", 6, X)
    for k in range(5):
        a = 2.5+.35*k
        plume(m, (.12*cos(a), .035, .12*sin(a)), (.19*cos(a), .06, .19*sin(a)), .02, LEAF[k % 3], distant=True)
    for k in range(3):
        ball(m, (.15*cos(2.7+.3*k), .055, .15*sin(2.7+.3*k)), (.014, .014, .014), "c24a38", 0)
    save(m, "candle_cluster")


LINE = 1.6
POLE = 1.52
GLOBES = (.2, .5, .8)


def line_path(high, drop, count=33):
    return sagging((-LINE/2, high, .0), (LINE/2, high, .0), drop, count)


def lantern_line():
    glow = Relief()
    m = Relief()
    for s in (-1, 1):
        x = s*LINE/2
        first = len(m.points)
        m.sweep([((x, -.06, 0), .036, .65), ((x, .05, 0), .038, .92), ((x, .8, 0), .033, 1), ((x, POLE-.03, 0), .03, 1.02), ((x, POLE, 0), .02, 1.05)], OAK, 12, X)
        m.mark("upright", first, .5+.2*s)
        ball(m, (x, POLE+.03, 0), (.045, .042, .045), TEAL, 18)
        for k in range(3):
            collar(m, (x, POLE-.09+.02*k, 0), .044, .02, ROPE, n=12)
    path = line_path(POLE-.07, .17)
    m.cord(path, .0095, ROPE, 6, Y)
    for i, t in enumerate(GLOBES):
        x, y, _ = path[round(t*(len(path)-1))]
        # A round lantern of waxed linen on willow hoops, below a wooden cap.
        r = .105 if i == 1 else .092
        top = y-.05
        middle = (x, top-.02-r*.92, 0)
        m.cord([(x, y+.006, 0), (x, top, 0)], .006, DARK, 6, X)
        collar(m, (x, top-.012, 0), .045, .03, DARK, n=18)
        collar(m, (x, middle[1]-r*.9, 0), .04, .022, DARK, n=18)
        ball(m, (x, middle[1]-r*.9-.018, 0), (.012, .016, .012), BRASS, 10)
        for k in range(1, 6):
            b = pi*k/6
            hoop(m, [(add(middle, (r*sin(b)*1.012*cos(j*tau/28), r*.94*cos(b), r*sin(b)*1.012*sin(j*tau/28))), .0045, 1) for j in range(28)], WILLOW_DARK, 5)
        ball(glow, middle, (r, r*.94, r), "ffd288", 28)
    grass(m, ((-.76, .08), (.75, -.07)), .17)
    save(m, "lantern_line_0")
    save(glow, "lantern_line_pane")


PUMPKIN = (.245, .18)


def pumpkin_skin(a, b, scale=1.0):
    """A point on the pumpkin, from a turn around it and a height angle."""
    wide, high = PUMPKIN
    groove = abs(sin(5*a+pi/2))
    k = (.88+.12*groove**.5)
    return wide*scale*k*sin(b)**.8*cos(a), high*(1+cos(b)*scale*(.98-.1*(1-groove)*sin(b))), wide*scale*k*sin(b)**.8*sin(a)


def carved(x, y):
    """How deep the face is cut here, from 0 to 1."""
    eyes = max(smooth(1.02, .8, sqrt(((x-s*.08)/.036)**2+((y-.232)/.044)**2)+.9*max(0, .2-(y-.232)/.044-.25*abs(x-s*.08)/.036)) for s in (-1, 1))
    nose = smooth(1.05, .6, abs(x)/.018+abs(y-.18)/.02)
    curve = y-.112-3.0*x*x
    thick = .025*max(0, 1-(x/.142)**4)
    mouth = smooth(thick+.003, thick-.005, abs(curve))*(thick > .004)
    teeth = max(smooth(.02, .015, abs(x-.04))*smooth(-.002, .004, curve), smooth(.02, .015, abs(x+.045))*smooth(.002, -.004, curve))
    return max(eyes, nose, mouth*(1-teeth))


def carved_pumpkin():
    m = Relief()
    rows, n = 136, 272
    last = None
    first = len(m.points)
    for i in range(rows+1):
        b = .02+(pi-.04)*i/rows
        row = []
        for j in range(n):
            # Most of the points go to the front, where the face is cut.
            u = j*tau/n-pi
            a = pi/2+u-.6*sin(u)
            p = pumpkin_skin(a, b)
            groove = abs(sin(5*a+pi/2))
            tint = paint("f07c28", .8+.4*groove**.55+.04*sin(3*a+4*b))
            if p[2] > .05:
                hole = carved(p[0], p[1])
                if hole > 0:
                    p = add(p, mul(unit((p[0]*.3, (p[1]-.18)*.3, 1)), -.072*hole))
                    tint = mix(tint, paint("f4b45c", 1.08), smooth(.04, .16, hole))
            # The lid was cut with a zigzag.
            cut = smooth(.055, .035, abs(sin(b)-(.5+.05*(2*abs((7*a/tau) % 1-.5)-.5)))*2.2)*(b < pi/2)
            tint = mul(tint, 1-.42*cut)
            row.append(m.point(p, tint))
        if last:
            m.strip(last, row)
        last = row
    for i in range(first, len(m.points)):
        if m.points[i][2] > .05 and carved(m.points[i][0], m.points[i][1]) > .3:
            m.regions[i] = (-2, 1)
    m.sweep([((0, .325, 0), .042, .72), ((.004, .35, 0), .03, .9), ((.014, .39, .0), .024, 1), ((.036, .425, .004), .024, 1.05), ((.05, .437, .005), .02, 1.12)], "7a8a48", 12, X, deform=lambda p, a, i, c: (p, mul(c, 1+.12*sin(5*a))))
    for k, a in enumerate((2.4, 3.6)):
        root = (.03*cos(a), .345, .03*sin(a))
        plume(m, root, (.17*cos(a), .355, .17*sin(a)), .06, LEAF[k], distant=False)
    m.sweep([((-.03+.012*cos(.9*k)-.014*k, .35+.012*sin(.9*k)+.003*k, .02+.012*k), .0045, 1) for k in range(16)], "6f8a45", 6, Y)
    save(m, "carved_pumpkin")
    # The candlelight inside, seen through the cuts.
    m = Relief()
    last = None
    for i in range(23):
        b = .7+1.75*i/22
        row = []
        for j in range(41):
            a = pi/2-1.05+2.1*j/40
            row.append(m.point(add(pumpkin_skin(a, b), (0, 0, -.034)), paint("ffd288")))
        if last:
            for j in range(1, 41):
                m.faces += [(row[j-1], last[j-1], last[j]), (last[j], row[j], row[j-1])]
        last = row
    save(m, "carved_pumpkin_pane")


def shell_lamp():
    m = Relief()
    m.profile(O, [(0, .1, .65), (.012, .125, .9), (.03, .125, 1.02), (.045, .1, 1), (.06, .05, .9), (.1, .034, 1), (.13, .04, 1.02), (.15, .07, 1.06), (.16, .075, 1), (.158, .05, .7), (.158, .004, .7)], CLAY, 36, caps=False)
    collar(m, (0, .037, 0), .124, .012, "e9c48a", n=36)
    # Four shells stand around the light like the petals of a tulip.
    for i in range(4):
        a = i*tau/4+pi/4
        out = (cos(a), -.12, sin(a))
        k = i % 2
        scallop(m, ((.03+.022*k)*cos(a), .145-.004*k, (.03+.022*k)*sin(a)), out, ((.2+.2*k)*cos(a), 1, (.2+.2*k)*sin(a)), .222-.012*k, SHELLS[(0, 1, 2, 1)[i]], spread=.86)
    for i in range(8):
        a = i*tau/8
        ball(m, (.112*cos(a), .05, .112*sin(a)), (.011, .009, .011), ("f3e6cf", "e6b49c")[i % 2], 0)
    save(m, "shell_lamp")
    m = Relief()
    ball(m, (0, .278, 0), (.066, .07, .066), "ffd288", 28)
    save(m, "shell_lamp_pane")


def bamboo_torch():
    m = Relief()
    cane(m, (0, -.06, 0), (0, 1.12, 0), .045, BAMBOO, 2, .25, 14, (False, False))
    for i, a in enumerate((.6, 2.7, 4.6)):
        cane(m, (.2*cos(a), -.05, .2*sin(a)), (.035*cos(a), .42, .035*sin(a)), .022, (BAMBOO_GREEN, "c3b562", BAMBOO)[i], i+4, .2, 10, (False, True))
    for y in (.33, .355, .38):
        collar(m, (0, y, 0), .078, .024, ROPE, n=16)
    # The end is split and spread, and holds a bowl of wax.
    count = 11
    for i in range(count):
        a = i*tau/count
        way = (cos(a), 0, sin(a))
        path = [(add(mul(way, r), (0, y, 0)), w, s) for r, y, w, s in ((.034, 1.08, .011, .85), (.045, 1.15, .0125, .95), (.09, 1.25, .014, 1), (.128, 1.34, .014, 1.06), (.137, 1.4, .012, 1.12))]
        m.sweep(path, (BAMBOO, "c3b562")[i % 2], 7, X)
    for y, r in ((1.17, .058), (1.24, .088), (1.31, .12)):
        for strand in range(2):
            hoop(m, [((r*(1+.05*cos(j*pi+strand*pi))*cos(j*tau/22), y+.008*(-1)**(j+strand), r*(1+.05*cos(j*pi+strand*pi))*sin(j*tau/22)), .0075, 1) for j in range(22)], (WILLOW, WILLOW_DARK)[strand], 6)
    m.profile(O, [(1.2, .04, .7), (1.24, .075, .9), (1.32, .112, 1), (1.345, .115, 1.1), (1.34, .1, .85), (1.325, .09, .8)], CLAY, 30, caps=False)
    m.profile(O, [(1.322, .1, .9), (1.33, .06, 1.05), (1.332, .004, 1.1)], WAX, 26, caps=False)
    m.sweep([((0, 1.32, 0), .011, 1), ((.002, 1.36, 0), .009, .7)], "4a3a34", 7, X)
    spray(m, (.03, .39, .05), (.6, .5, .8), .2, 5, seed=1)
    spray(m, (-.04, .37, .04), (-.8, .4, .5), .17, 4, seed=3)
    grass(m, ((-.14, .13), (.17, .05), (0, -.17)), .17)
    save(m, "bamboo_torch")


# --- Edges and screens ---------------------------------------------------------------------

def shell_edging():
    for part in range(2):
        m = Relief()
        for i, x in enumerate((-.1, .1)):
            k = i+2*part
            r = .245+.014*sin(4*k+1)
            scallop(m, (x, -.05, .012*(-1)**k), (.12*sin(5*k), .16, 1), (.09*sin(3*k+1), 1, -.1), r, SHELLS[k], (0, 0, .37, 0)[k])
        for i in range(5):
            x = -.17+.085*i
            s = .024+.008*sin(5*i+part)
            rock(m, (x, .008, .085+.012*sin(4*i)), (s*1.2, s*.8, s), 930+i+7*part, triangles=60, moss=0)
            if i % 2:
                rock(m, (x, .008, -.07), (s, s*.8, s), 950+i+7*part, triangles=60, moss=0)
        grass(m, ((.03+.1*part, -.07),), .12)
        save(m, "shell_edging_%d" % part)


def bamboo_screen():
    for part in range(2):
        m = Relief()
        for i in range(9):
            x = -.4+.8*(i+.5)/9
            k = i+9*part
            high = 1.22+.045*sin(2.3*k)
            cane(m, (x, -.05, .006*sin(5*k)), (x+.004*sin(3*k), high, .006*sin(5*k+1)), .039+.003*sin(7*k), (BAMBOO, "c8ae5c", "c3b562", "dcc27a", BAMBOO_GREEN)[(k*3+k//4) % 5], k, .27, 12, (False, True))
        for y in (.26, .98):
            for z in (-.062, .062):
                cane(m, (-.4, y, z), (.4, y, z), .024, WILLOW_DARK if z < 0 else "b99a50", 3*part, .4, 10, (False, False))
            for i in range(0, 9, 2):
                x = -.4+.8*(i+.5)/9
                for lean in (-1, 1):
                    m.cord([(x-.032*lean, y-.036, .074), (x, y, .092), (x+.032*lean, y+.036, .074)], .008, ROPE, 6, Z)
                    m.cord([(x-.032*lean, y-.036, -.074), (x, y, -.092), (x+.032*lean, y+.036, -.074)], .008, ROPE, 6, Z)
        first = len(m.points)
        for i in range(3):
            spray(m, (-.28+.27*i+.05*part, .02, .07 if i % 2 else -.07), (.3*sin(4*i), 1, .6 if i % 2 else -.6), .21, 5, seed=i+3*part)
        m.mark("tuft", first)
        save(m, "bamboo_screen_%d" % part)


BUNTING = 1.34


def wool_bunting():
    tones = ("fbf3e2", "c4694a", "8b9a5a", "e9c78e")
    m = Relief()
    for s in (-1, 1):
        x = s*LINE/2
        m.sweep([((x, -.06, 0), .026, .65), ((x, .05, 0), .027, .92), ((x+.008*s, .7, 0), .023, 1), ((x, BUNTING+.06, 0), .019, 1)], WILLOW, 10, X)
        sawn(m, (x, BUNTING+.058, 0), .0195, s, Y)
        for k in range(3):
            collar(m, (x, BUNTING-.02+.017*k, 0), .031, .017, ROPE, n=12)
        puff(m, (x, BUNTING-.09, .02), (.036, .034, .036), 5*s, FLEECE[2], 14)
    path = line_path(BUNTING, .16, 49)
    m.cord(path, .008, FLEECE[1], 6, Y)
    count = 6
    for i in range(count):
        t = (i+.5)/count
        wide = .112
        k = i
        base = [path[0][0]+LINE*(t+(wide/LINE)*u) for u in (-1, 1)]

        def hang(x):
            u = (x+LINE/2)/LINE
            return BUNTING-.16*4*u*(1-u)
        grid = []
        for r in range(8):
            v = r/7
            row = []
            for c in range(9):
                u = c/8*2-1
                x = (base[0]+base[1])/2+u*wide*(1-v*.94)
                y = hang((base[0]+base[1])/2+u*wide)*(1-v)+(hang((base[0]+base[1])/2)-.3)*v
                row.append((x, y+.004, .012*sin(3.2*u+k)*v+.02*v*sin(2*k)+.004))
            grid.append(row)
        tone = tones[k % 4]
        trim = FLEECE[2] if k % 4 in (1, 2) else "b4583c"
        sheet(m, grid, Z, .017, lambda r, c: paint(tone, .9+.12*noise.noise((r*1.3, c*1.3, k))+.03*r/7))
        # Blanket stitches around the edge, and a felt dot.
        for side in (-1, 1):
            for r in range(1, 7):
                p = grid[r][0 if side < 0 else 8]
                q = grid[r][2 if side < 0 else 6]
                m.sweep([(add(p, (0, 0, .0035)), .004, 1), (add(mul(add(p, p, q), 1/3), (0, 0, .005)), .004, 1)], trim, 5, Y)
        middle = grid[2][4]
        for at, way in ((add(middle, (0, 0, -.001)), Z), (add(middle, (0, 0, -.016)), mul(Z, -1))):
            m.profile(at, [(0, .032, .8), (.006, .032, 1), (.009, .024, 1.05), (.009, .002, 1.05)], trim, 16, way)
    grass(m, ((-.77, .07), (.76, -.06)), .15)
    save(m, "wool_bunting_0")


# --- Pots, water and yard art --------------------------------------------------------------

def frond(m, root, way, size, colors, pairs=11):
    """A fern frond that arches over, with leaflets on both sides."""
    way = unit((way[0], 0, way[2]))
    side = cross(way, Y)
    path = []
    for i in range(pairs+1):
        t = i/pairs
        path.append(add(root, mul(way, size*(t*.95)), (0, size*(1.05*t-1.12*t*t), 0)))
    m.sweep([(p, .007*(1-.8*i/pairs), .85+.2*i/pairs) for i, p in enumerate(path)], "7d8a48", 5, side)
    for i in range(1, pairs+1):
        t = i/pairs
        long = size*.27*sin(pi*min(t*.86+.12, 1))**.8
        along = unit(sub(path[i], path[i-1]))
        for s in (-1, 1):
            tip = add(path[i], mul(side, long*s), mul(along, long*.45), (0, -.12*long, 0))
            plume(m, path[i], tip, long*.2+.004, colors[i % 3], normal=cross(side, along), distant=True)


def moss_ball():
    m = Relief()
    for strand in range(3):
        hoop(m, [((.115*(1+.09*cos(i*tau/6+strand*tau/3))*cos(i*tau/54), .03+.014*sin(i*tau/6+strand*tau/3), .115*(1+.09*cos(i*tau/6+strand*tau/3))*sin(i*tau/54)), .0135, .95+.08*(i % 2)) for i in range(54)],
             (WILLOW, WILLOW_DARK, "c49c58")[strand], 7)
    first = len(m.faces)

    def lumpy(p, a, row, tint):
        k = 1+.03*sin(3*a+row*.7)+.02*sin(7*a)
        return (p[0]*k, p[1], p[2]*k), tint
    r = .155
    m.profile((0, .185, 0), [(-r*cos(pi*k/12), max(r*sin(pi*k/12), .003), .75+.25*k/12) for k in range(13)], MOSS[0], 28, deform=lumpy, caps=False)
    coat(m, first, 1500, .024, .0105, MOSS+("6b8a3c",), 8, .15)
    # Wound with thread, as these are made.
    for k in range(4):
        way = spin((cos(k*.8), .3*sin(k*2), sin(k*.8)), pi/2)
        points = [add((0, .185, 0), way(p)) for p in ring(O, Y, r*1.09, 34)]
        rings = []
        for p in points:
            out = unit(sub(p, (0, .185, 0)))
            side = unit(way(Y))
            rings.append([m.point(add(p, mul(out, .0035*cos(j*tau/5)), mul(side, .0035*sin(j*tau/5))), paint(ROPE, 1)) for j in range(5)])
        for i in range(34):
            m.strip(rings[i], rings[i-1])
    greens = ("5f8a4a", "76a052", "86ad5c")
    for i in range(11):
        a = i*GOLDEN
        frond(m, (.02*cos(a), .325, .02*sin(a)), (cos(a), 0, sin(a)), .27+.07*((i*.618) % 1), greens)
    for i in range(3):
        a = i*2.2+.5
        # Young fronds are still curled up.
        m.sweep([((.02*cos(a), .32, .02*sin(a)), .007, .8), ((.03*cos(a), .43+.02*i, .03*sin(a)), .006, 1)]+[(((.03+.022*(1-cos(k*.9)))*cos(a), .43+.02*i+.02*sin(k*.9)*(1-.09*k), (.03+.022*(1-cos(k*.9)))*sin(a)), .0055, 1.05) for k in range(1, 7)], "93b060", 6, X)
    save(m, "moss_ball")


TIP = (-.02, .4, 0)


def bamboo_tipper():
    m = Relief()
    # Two posts and an axle, a spout that feeds it, and a bowl of stones that catches the water.
    for z in (-1, 1):
        cane(m, (TIP[0], -.05, .105*z), (TIP[0], .52, .105*z), .034, BAMBOO_GREEN if z > 0 else "b3b55f", z+3, .26, 13, (False, True))
    cane(m, (TIP[0], TIP[1], -.17), (TIP[0], TIP[1], .17), .014, WILLOW_DARK, 1, .5, 9)
    cane(m, (-.46, -.05, -.02), (-.46, .93, -.02), .042, BAMBOO, 7, .26, 14, (False, True))
    cane(m, (-.6, .845, -.02), (.13, .75, 0), .03, "c3b562", 5, .24, 13)
    for k in range(3):
        collar(m, (-.46, .805+.022*k, -.02), .052, .021, ROPE, n=14)
    # The bowl.
    m.profile((.24, 0, 0), [(-.03, .26, .6), (.05, .27, .8), (.09, .24, .85), (.085, .2, .6), (.05, .15, .5), (.05, .004, .5)], "8f8577", 30, caps=False)
    for i in range(12):
        a = i*tau/12
        s = .068+.012*sin(5*i)
        rock(m, (.24+.255*cos(a), .06, .255*sin(a)), (s*.95, s*.95, s*.85), 960+i, spin(Y, -a), triangles=110, moss=.35 if i % 3 else .1)
    # A flat stone for the heel to knock on.
    rock(m, (-.29, .075, 0), (.13, .115, .12), 975, triangles=170, moss=.3, square=.5)
    for i, (x, z) in enumerate(((-.62, .1), (-.5, -.16), (.0, .3), (.05, -.3), (-.2, .22))):
        s = .045+.012*sin(3*i)
        rock(m, (x, .012, z), (s*1.2, s*.8, s), 980+i, triangles=80, moss=.3)
    spray(m, (-.46, .5, .02), (-.5, .5, .8), .24, 5, seed=2)
    spray(m, (-.46, .72, -.05), (-.7, .3, -.6), .2, 4, seed=5)
    moss(m, (-.42, .02, .12), .13, 10, .036)
    moss(m, (-.12, .02, -.2), .12, 9, .036)
    tuft(m, (-.58, 0, -.12), .26, .24, 9, .024, ("5f8a4a", "76a052", "6b9850"))
    grass(m, ((-.66, .02), (.5, .2), (.46, -.24)), .18)
    save(m, "bamboo_tipper")
    # The arm turns on the axle at the origin. Its open end is on +X, cut on a slant.
    m = Relief()
    cane(m, (-.31, 0, 0), (.2, 0, 0), .05, BAMBOO, 2, .26, 18, (True, False))
    rows = []
    for k in range(7):
        t = k/6
        row = []
        for j in range(17):
            a = pi+pi*j/16
            wide = 1-.25*t*t
            row.append((.195+.13*t, .05*sin(a)*wide+.012*t, .05*cos(a)*wide))
        rows.append(row)
    sheet(m, rows, (0, -1, 0), .008, lambda i, j: paint(BAMBOO, 1.02), lambda i, j: paint("e8d59a", .9))
    m.profile((.199, 0, 0), [(0, .046, .55), (.001, .002, .4)], "7a6238", 18, X, ref=Y)
    collar(m, (0, 0, 0), .058, .05, WILLOW_DARK, X, 18)
    save(m, "bamboo_tipper_arm")
    m = Relief()
    m.profile((.24, .075, 0), [(0, .215, .92), (.004, .14, 1), (.005, .0003, 1.04)], WATER, 34, caps=False)
    save(m, "bamboo_tipper_pool")
    # A thin jet that falls from the origin, one unit long, to be stretched to where it lands.
    m = Relief()
    m.sweep([((-.03, .008, 0), .008, .95), ((.012, .002, 0), .0125, 1.05), ((.03, -.05, 0), .012, 1.1), ((.036, -.3, 0), .0105, 1.1), ((.038, -.7, 0), .0095, 1.08), ((.038, -1, 0), .0125, 1.15)], "c5e3e6", 9, Z, soften=True)
    save(m, "bamboo_tipper_jet")


def corn_dolly():
    m = Relief()
    # Hangs on a wall: two plaits bent into a heart, bound in the middle, with the ears below.
    for s in (-1, 1):
        heart = [(0, .27, .035), (.075*s, .315, .036), (.135*s, .385, .036), (.15*s, .45, .036), (.12*s, .505, .036), (.068*s, .518, .036), (.02*s, .485, .036), (0, .43, .036)]
        smooth_ = []
        for i in range(len(heart)-1):
            p0, p1, p2, p3 = heart[max(i-1, 0)], heart[i], heart[i+1], heart[min(i+2, len(heart)-1)]
            for k in range(4):
                t = k/4
                smooth_.append(tuple(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3) for a, b, c, d in zip(p0, p1, p2, p3)))
        smooth_.append(heart[-1])
        plait(m, smooth_, .021, STRAW, Z)
    # The loop that it hangs from.
    m.sweep([((.022*sin(k*tau/12), .53-.026*cos(k*tau/12)+.02, .03), .0055, 1) for k in range(13)], STRAW[2], 6, Z)
    rng = random.Random(3)
    for i in range(24):
        spread = (i/23*2-1)
        z = .035+.016*(1 if i % 2 else -1)
        end = (.15*spread, .115+.05*spread**2+rng.uniform(-.012, .012), z+.012*cos(2*i))
        stalk(m, (.03*spread, .285, z), end, STRAW[i % 4], .0062)
        if i % 2 == 0:
            ear(m, end, (spread*.7, -1, .1), .105, pairs=5)
    for k in range(3):
        collar(m, (0, .262+.016*k, .035), .038, .017, "b9695a", n=18)
    # A small bow and a dried daisy.
    for s in (-1, 1):
        m.sweep([((0, .275, .07), .006, .9), ((.035*s, .3, .078), .0125, 1), ((.07*s, .296, .074), .013, 1.05), ((.06*s, .268, .072), .011, .95), ((0, .272, .074), .006, .9)], "b9695a", 8, Z, soften=True)
        m.sweep([((0, .272, .07), .007, .9), ((.03*s, .23, .076), .0105, 1), ((.045*s, .185, .072), .012, 1.05)], "b9695a", 7, Z)
    bloom(m, (0, .278, .084), (0, 0, 1), .034, CREAM)
    save(m, "corn_dolly")


def straw_skep():
    m = Relief()
    # A round of wood on willow feet, and the coils above it.
    for i in range(3):
        a = i*tau/3+pi/6
        m.sweep([((.27*cos(a), -.03, .27*sin(a)), .025, .7), ((.22*cos(a), .1, .22*sin(a)), .024, 1), ((.19*cos(a), .19, .19*sin(a)), .024, .95)], WILLOW_DARK, 10, X)
    hoop(m, [((.222*cos(j*tau/48), .1, .222*sin(j*tau/48)), .0155, 1) for j in range(48)], WILLOW, 9)
    first = len(m.points)
    m.profile(O, [(.18, .27, .7), (.186, .295, .95), (.21, .3, 1), (.216, .29, 1.05), (.216, .004, 1)], HONEY, 40)
    m.mark("board", first, .3)
    base, high, wide = .216, .47, .25
    coils = 17
    outline = [(wide*(1-(i/400)**2.6)**.5, base+high*i/400*(1-.06*i/400)) for i in range(401)]
    gone = [0]
    for a, b in zip(outline, outline[1:]):
        gone.append(gone[-1]+sqrt((a[0]-b[0])**2+(a[1]-b[1])**2))
    for k in range(coils):
        r, y = next(p for p, g in zip(outline, gone) if g >= gone[-1]*(k+.4)/(coils+.6))
        path = []
        n = 72
        for j in range(n):
            a = pi/2+j*tau/n
            # The lowest coils stop on both sides of the way in.
            if k < 3 and abs(sin((a-pi/2)/2)) < (.12, .115, .1)[k]:
                continue
            path.append(((r*cos(a), y, r*sin(a)), .0235, .93+.1*sin(j*tau/4)))
        if k < 3:
            m.sweep(path, STRAW[k % 2*3], 8, Y)
        else:
            hoop(m, path, STRAW[(k*3) % 4], 8)
        # Willow stitches hold each coil to the one below.
        if r > .06:
            for j in range(max(round(r*110), 8)):
                a = pi/2+(j+.5*(k % 2))*tau/max(round(r*110), 8)
                if k < 4 and abs(sin((a-pi/2)/2)) < .17:
                    continue
                way = (cos(a), 0, sin(a))
                m.sweep([(add(mul(way, r+.021), (0, y+.017, 0)), .0045, 1), (add(mul(way, r+.026), (0, y, 0)), .005, 1.05), (add(mul(way, r+.024), (0, y-.017, 0)), .0045, 1)], WILLOW_DARK, 5, way)
    # Dark inside, and closed on top with a twist and a loop.
    m.profile(O, [(base, wide*.93, .8)]+[(base+high*t*(1-.06*t), wide*.94*(1-t**2.6)**.5, .8) for t in (.2, .4, .6, .75, .87, .95)]+[(base+high*.93, .01, .8)], "4a3426", 30, caps=False)
    ball(m, (0, base+high*.945, 0), (.05, .03, .05), STRAW[0], 18)
    # A rounded way in, with a rim of its own.
    m.sweep([((.068*cos(pi*k/10), base+.012+.082*sin(pi*k/10)**.8, wide+.012-.03*sin(pi*k/10)), .0165, .98+.08*(k % 2)) for k in range(11)], STRAW[1], 8, Z)
    m.sweep([((.035*cos(pi*k/8), base+high*.95+.052*sin(pi*k/8), 0), .0115, 1) for k in range(9)], STRAW[1], 8, Z)
    m.profile((0, .217, .26), [(0, .062, .9), (.006, .06, 1.05), (.007, .004, 1.05)], WILLOW, 18)
    # Two bees made of cones and straw rest on it.
    for i, (a, t, turn) in enumerate(((1.1, .42, .6), (2.35, .66, -.8))):
        r = wide*(1-t**2.6)**.5+.034
        at = (r*cos(a), base+high*t, r*sin(a))
        out = unit((cos(a), .45*t, sin(a)))
        along = unit(cross(out, (sin(turn), cos(turn), 0)))
        side = cross(along, out)
        for k in range(5):
            p = add(at, mul(along, -.032+.016*k))
            m.profile(add(p, mul(along, -.008)), [(0, .013+.005*sin(pi*k/4), .9), (.008, .016+.005*sin(pi*k/4), 1.05), (.016, .013+.005*sin(pi*k/4), .9)], (WAX, "5a3d2c")[k % 2], 12, along, ref=out)
        ball(m, add(at, mul(along, .05)), (.014, .014, .014), "5a3d2c", 12)
        for s in (-1, 1):
            plume(m, add(at, mul(out, .014)), add(at, mul(out, .03), mul(side, .052*s), mul(along, -.022)), .016, FLEECE[2], normal=out, distant=True)
    grass(m, ((-.27, .14), (.28, .1), (.02, -.28)), .18)
    save(m, "straw_skep")


def moss_hare():
    m = Relief()
    first = len(m.faces)
    # Sits up and looks ahead. One long sweep from the tail over the back to the nose.
    tone = MOSS[0]
    m.sweep([((0, .1, -.235), .02, .7), ((0, .13, -.21), .1, .85), ((0, .17, -.14), .155, .95), ((0, .21, -.05), .165, 1), ((0, .29, .03), .145, 1), ((0, .38, .075), .115, 1), ((0, .45, .1), .095, 1), ((0, .5, .115), .092, 1)], tone, 22, X, soften=True)
    m.sweep([((0, .5, .02), .03, .9), ((0, .52, .045), .08, 1), ((0, .53, .1), .102, 1), ((0, .52, .165), .087, 1), ((0, .5, .215), .058, 1), ((0, .49, .24), .02, 1)], tone, 20, X, soften=True)
    for s in (-1, 1):
        # Haunch, hind foot, front leg and ear.
        m.sweep([((.1*s, .06, -.2), .02, .8), ((.115*s, .1, -.16), .085, .95), ((.125*s, .13, -.09), .105, 1), ((.12*s, .1, -.01), .075, 1), ((.115*s, .07, .03), .02, 1)], tone, 16, X, soften=True)
        m.sweep([((.12*s, .03, -.08), .03, .8), ((.125*s, .032, .0), .038, .95), ((.125*s, .032, .08), .036, 1), ((.125*s, .03, .115), .012, 1)], tone, 12, X, soften=True)
        m.sweep([((.065*s, .3, .1), .05, 1), ((.062*s, .18, .135), .036, .98), ((.06*s, .06, .145), .03, .92), ((.06*s, .03, .16), .034, .9), ((.06*s, .025, .195), .014, .9)], tone, 12, X, soften=True)
        m.sweep([((.036*s, .6, .06), .025, 1), ((.055*s, .69, .03), .037, 1), ((.075*s, .79, .0), .039, 1), ((.09*s, .87, -.025), .026, 1.02), ((.097*s, .91, -.035), .005, 1.05)], tone, 12, X, soften=True)
    fleece(m, (0, .15, -.275), (.088, .084, .08), 5, 2, 18, 12)
    keep = lambda p, n: p[0]**2+(p[1]-.15)**2+(p[2]+.275)**2 > .0112 and p[0]**2+(p[1]-.505)**2+(p[2]-.247)**2 > .0005 and (abs(p[0])-.083)**2+(p[1]-.548)**2+(p[2]-.17)**2 > .0009
    body = lambda p, n: keep(p, n) and p[2] < .185
    # Shorter and closer over the nose.
    face = lambda p, n: keep(p, n) and p[2] >= .17 and p[1] > .4
    last = len(m.faces)
    coat(m, first, 4600, .023, .0105, MOSS+("6b8a3c", "8aa24c"), 12, .3, body)
    skin = m.faces[last:]
    del m.faces[last:]
    coat(m, first, 11000, .011, .008, MOSS+("8aa24c",), 13, .2, face)
    m.faces += skin
    for s in (-1, 1):
        # A paler hollow in the front of each ear.
        m.sweep([((.043*s, .64, .078), .009, .9), ((.057*s, .7, .055), .022, 1), ((.076*s, .79, .026), .021, 1), ((.089*s, .855, -.004), .006, 1)], "d9c79a", 11, X, soften=True)
        way = unit((.8*s, .12, .62))
        at = (.08*s, .548, .172)
        ball(m, at, (.026, .029, .026), "3a2a26", 18)
        ball(m, add(at, mul(way, .021), (0, .01, 0)), (.0075, .0075, .0075), "fffaf0", 8)
        for k in range(3):
            m.sweep([((.02*s, .495, .235), .0025, 1), ((.075*s, .5+.018*(k-1), .25), .002, 1), ((.12*s, .495+.035*(k-1), .24), .001, 1)], STRAW[1], 4, Y)
    ball(m, (0, .505, .247), (.017, .013, .012), "9a5b4a", 14)
    # The willow frame shows at the neck, with a daisy tucked in.
    for strand in range(2):
        hoop(m, [((.112*cos(j*tau/36), .4+.012*cos(j*tau/6+strand*pi)-.035*sin(j*tau/36), .08+.118*sin(j*tau/36)), .0095, 1) for j in range(36)], (WILLOW, WILLOW_DARK)[strand], 7)
    bloom(m, (.05, .385, .192), (.35, .25, 1), .034, CREAM)
    bloom(m, (.012, .372, .206), (0, .2, 1), .026, "eec0b4")
    grass(m, ((-.24, .06), (.23, -.12), (.17, .22)), .15)
    save(m, "moss_hare")


CHIME = (.27, 1.2)


def shell_chime():
    m = Relief()
    # A bent willow rod with a hook, held by stones.
    path = [((-.18, -.06, 0), .03, .65), ((-.18, .06, 0), .031, .92), ((-.185, .55, 0), .027, 1), ((-.17, 1.0, 0), .024, 1), ((-.11, 1.27, 0), .021, 1), ((.02, 1.4, 0), .019, 1), ((.17, 1.4, 0), .017, 1.02), ((.26, 1.32, 0), .015, 1.03), ((.275, 1.24, 0), .013, 1.05)]
    m.sweep(path, WILLOW, 11, Z, soften=True)
    for k in range(4):
        collar(m, (-.183, .3+.018*k, 0), .036, .018, ROPE, n=12)
    for i in range(7):
        a = i*tau/7
        rock(m, (-.18+.1*cos(a), .018, .1*sin(a)), (.052, .042, .046), 990+i, triangles=90, moss=.3)
    for i in range(6):
        y = .4+.13*i
        s = (-1)**i
        plume(m, (-.183, y, .0), (-.183+.085*s, y+.05, .04), .021, LEAF[i % 3], distant=True)
    grass(m, ((-.3, .06), (-.08, .12), (-.15, -.14)), .16)
    save(m, "shell_chime")
    # What hangs from the hook, at the origin: a hoop, and five strings with shells.
    m = Relief()
    drop = -.15
    for strand in range(2):
        hoop(m, [((.125*cos(j*tau/40), drop+.007*cos(j*tau/5+strand*pi), .125*sin(j*tau/40)), .0095, 1) for j in range(40)], (WILLOW, WILLOW_DARK)[strand], 7)
    for i in range(3):
        a = i*tau/3+.4
        m.cord([(0, .015, 0), (.125*cos(a), drop, .125*sin(a))], .0045, ROPE, 5, X)
    m.sweep([((0, .03, 0), .006, 1), ((0, -.01, 0), .012, 1), ((0, -.02, 0), .004, 1)], ROPE, 7, X)
    for i in range(5):
        a = i*tau/5+pi/2 if i < 5 else 0
        r = .118
        x, z = r*cos(a), r*sin(a)
        long = .3+.09*((i*2) % 5)/4*2
        m.cord([(x, drop, z), (x, drop-long, z)], .0035, ROPE, 5, X)
        out = (cos(a), 0, sin(a))
        for k in range(2):
            y = drop-long*(.38+.56*k)
            size = .084+.014*k
            if (i+k) % 3 == 2:
                whelk(m, (x, y, z), (0, -1, .1), .045, SHELLS[(i+k) % 4])
            else:
                scallop(m, (x, y+.012, z), out, (0, -1, 0), size, SHELLS[(i+k) % 4], ribs=7, fine=4)
            ball(m, (x, y+.03, z), (.0085, .0085, .0085), (BRASS, TEAL)[k % 2], 0)
    save(m, "shell_chime_strings")


def wool_rug():
    m = Relief()
    # Thick cords of undyed wool, coiled and sewn flat.
    tones = [FLEECE[0]]*3+[BROWN_WOOL]*2+[FLEECE[1]]*2+[GRAY_WOOL]+[FLEECE[0]]*2+[BROWN_WOOL]+[FLEECE[2]]*2+[BROWN_WOOL]*2
    wide = .75/len(tones)
    m.profile(O, [(0, .74, .7), (.012, .74, .75), (.014, .004, .75)], GRAY_WOOL, 60, caps=False)
    ball(m, (0, .02, 0), (wide*.62, .022, wide*.62), FLEECE[0], 14)
    for k, tone in enumerate(tones):
        r = wide*(k+.95)
        n = max(round(r*150), 14)//2*2
        # Each cord is two strands twisted together.
        for strand in range(2):
            path = []
            for j in range(n):
                a = j*tau/n
                t = j*tau/n*max(round(r*42), 3)+strand*pi
                path.append((((r+wide*.21*cos(t))*cos(a), .024+.0095*sin(t), (r+wide*.21*cos(t))*sin(a)), wide*.35, .95+.09*sin(t)+.05*noise.noise((3*r, 5*a, strand))))
            hoop(m, path, tone, 7)
    # Soft locks all around the edge.
    count = 84
    for i in range(count):
        a = i*tau/count
        r = .755
        for s in (-1, 1):
            p = (r*cos(a), .022, r*sin(a))
            tip = ((r+.07+.012*sin(5*i))*cos(a+.018*s), .008, (r+.07+.012*sin(5*i))*sin(a+.018*s))
            m.sweep([(p, .013, .92), (add(mul(add(p, tip), .5), (0, .008, 0)), .0135, 1), (tip, .004, 1.05)], FLEECE[i % 3], 6, Y)
    save(m, "wool_rug")


ALL = (node_straw, node_moss, node_shells, node_wool, node_bamboo,
       material_straw, material_moss, material_shells, material_wool, material_bamboo, material_beeswax,
       straw_bale, moss_cushion, woolly_footstool, candle_cluster, lantern_line, carved_pumpkin, shell_lamp, bamboo_torch,
       shell_edging, bamboo_screen, wool_bunting, moss_ball, bamboo_tipper, corn_dolly, straw_skep, moss_hare, shell_chime, wool_rug)

if __name__ == "__main__":
    wanted = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    for build in ALL:
        if not wanted or build.__name__ in wanted:
            build()
