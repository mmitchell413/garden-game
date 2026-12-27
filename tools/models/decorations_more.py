"""Build the crafted decorations of the second batch: swings, stoves, willow work, stonework and pots.

Shares its parts with decorations.py, and is run the same way:
    blender --background --python tools/models/decorations_more.py
Add -- NAME [NAME ...] to build only some. Run finish.py with the same names afterwards.

Everything faces +Z. Parts that move are models of their own, see src/world/moving_decor.gd.
"""
import sys
from math import atan2, cos, pi, sin, sqrt, tau
from pathlib import Path

import bpy  # noqa: F401  Has to come before mathutils outside Blender.

sys.path.insert(0, str(Path(__file__).resolve().parent))
from boundaries import flower, sprig  # noqa: E402
from cottage import Relief  # noqa: E402
from decorations import (BRICK, CLAY, EARTH, GOLD, LEAF, SAGE, WATER, ball, beam, bloom, board, flat, hoop, marigold,  # noqa: E402
                         patch, weaver)
from garden_kit import O, X, Y, Z, add, cross, mul, paint, sub, unit  # noqa: E402
from gathering import CLAY_DARK, WILLOW, WILLOW_DARK, grass, moss, pinecone, sawn, stone  # noqa: E402
from market import CREAM, DARK, HONEY, OAK  # noqa: E402
from sculpted import GOLDEN, mix, smooth  # noqa: E402
from structures import BRASS, ROPE, TEAL, collar, save  # noqa: E402
from wildlife import plume  # noqa: E402

BARK = "85563a"
SOOT = "3d2f2e"
GLAZE = "efe0c2"
CONE = ("9b6238", "b5774a", "86522f")


# --- Shared parts --------------------------------------------------------------------------

def spin(axis, angle):
    """A turn about an axis, as a function on points."""
    k = unit(axis)
    c, s = cos(angle), sin(angle)

    def turn(p):
        along = sum(a*b for a, b in zip(k, p))
        return add(mul(p, c), mul(cross(k, p), s), mul(k, along*(1-c)))
    return turn


def put(m, part, at=O, *turns, size=1):
    """Set a finished part into a larger model. Turns go in the order they are given."""
    first = len(m.points)

    def move(p):
        for turn in turns:
            p = turn(p)
        return p
    for i, (p, color) in enumerate(zip(part.points, part.colors)):
        m.point(add(at, move(mul(p, size))), color)
        if i in part.regions:
            m.regions[first+i] = part.regions[i]
        if i in part.normals:
            m.normals[first+i] = move(part.normals[i])
    m.faces.extend(tuple(first+k for k in face) for face in part.faces)


def rock(m, at, size, seed, *turns, triangles=150, **kw):
    """A stone that is turned before it is laid."""
    part = Relief()
    if "tones" in kw:
        kw["tones"] = (*kw["tones"], kw["tones"][0])
    stone(part, O, size, seed, triangles, **kw)
    put(m, part, at, *turns)


def ring(center, axis, r, count, start=0):
    """Points on a circle around an axis."""
    axis = unit(axis)
    side = unit(cross(axis, X if abs(axis[0]) < .8 else Y))
    up = cross(side, axis)
    return [add(center, mul(side, r*cos(start+i*tau/count)), mul(up, r*sin(start+i*tau/count))) for i in range(count)]


def soil(m, center, r, height=.03, color=EARTH):
    """A domed, crumbly fill for a pot."""
    x, y, z = center

    def crumbs(p, a, row, tint):
        k = 1+.03*sin(5*a+row)
        return (x+(p[0]-x)*k, p[1]+.006*sin(7*a+3*row), z+(p[2]-z)*k), mul(tint, 1+.09*sin(9*a+2*row))
    m.profile(center, [(-.01, r, .7), (height*.5, r*.72, .9), (height*.9, r*.36, 1), (height, r*.03, 1.05)], color, 18, deform=crumbs, caps=False)


def tuft(m, root, reach, height, count, width=.02, colors=LEAF, start=0):
    """Leaves that arch out from one point."""
    for i in range(count):
        a = start+i*GOLDEN
        k = .45+.55*((i*.618) % 1)
        plume(m, root, add(root, (reach*k*cos(a), height*(1.15-.6*k), reach*k*sin(a))), width, colors[i % len(colors)],
              normal=unit((cos(a), .6, sin(a))), distant=True)


def pansy(m, at, facing, r, color, eye="4a3050"):
    """Two petals behind, two at the sides and a broad one in front, around a dark eye."""
    facing = unit(facing)
    across = unit(cross(Y, facing)) if abs(facing[1]) < .95 else X
    m.plane(at, across, cross(facing, across))
    pale = "f3e3b6"
    for a, out, long, wide, tone, z in ((1.05, .5, .52, .5, color, 0), (2.09, .5, .52, .5, color, 0), (-.2, .5, .5, .44, pale, .006), (pi+.2, .5, .5, .44, pale, .006),
                                        (-pi/2, .5, .56, .62, pale, .011)):
        sprig(m, r*out*cos(a), r*out*sin(a), z, a, r*long, r*wide, tone, r*.16)
    m.cap([m.point(m.pos(r*.55*cos(-i*tau/12), r*.6*sin(-i*tau/12), -.003), paint(color if sin(-i*tau/12) > -.2 else pale, 1)) for i in range(12)])
    sprig(m, 0, -r*.12, .018, -pi/2, r*.3, r*.3, eye, r*.12)
    sprig(m, 0, 0, .025, 0, r*.12, r*.12, "ffcd46", r*.1)
    m.plane()


def bark_round(m, r, height, color=BARK, foot=1.18, seed=0, n=28, y=-.03):
    """A length of trunk that stands on its end, with a sawn top."""
    def ridges(p, a, row, tint):
        k = 1+.035*sin(3*a+seed)+.025*sin(7*a+2*seed)+(.05*max(0, sin(5*a+seed)) if row < 3 else 0)
        return (p[0]*k, p[1], p[2]*k), mul(tint, 1+.08*sin(11*a+row))
    first = len(m.points)
    m.profile(O, [(y, r*foot*1.04, .62), (.03, r*foot, .85), (height*.25, r*1.06, .94), (height*.6, r*.99, 1), (height-.035, r*1.01, .98), (height-.006, r*.97, .85)],
              color, n, deform=ridges, caps=False)
    m.mark("log_bark", first)
    m.profile(O, [(height-.03, r*1.02, .6), (height-.0125, r*1.0, .8), (height-.0125, .003, .9)], "b98a56", n, deform=ridges, caps=False)
    sawn(m, (0, height-.012, 0), r*1.04, seed, Y, "dcaa6c")


def mul_hex(color, shade):
    return "".join("%02x" % round(255*c) for c in paint(color, shade))


def cup(m, at, r, color, tea=True, handle=0.0):
    x, y, z = at
    m.profile(at, [(0, r*.55, .7), (r*.12, r*.66, .9), (r*.6, r*.95, 1), (r*1.35, r, 1.06), (r*1.42, r*.95, 1.12), (r*1.36, r*.86, .85), (r*1.1, r*.84, .66)],
              color, 18, caps=False)
    m.profile(at, [(r*1.15, r*.87, .9), (r*1.17, r*.45, 1), (r*1.175, r*.02, 1)],
              "8a4f2c" if tea else mul_hex(color, .62), 18, caps=False)
    out = (cos(handle), 0, sin(handle))
    m.sweep([(add(at, mul(out, r*(.9+.62*sin(k*pi/6))), (0, r*(1.12-.14*k), 0)), r*.13, 1) for k in range(7)], color, 7, cross(Y, out), soften=True)


# --- Seats and tables ----------------------------------------------------------------------

def tea_table():
    m = Relief()
    bark_round(m, .36, .43, seed=.7, n=34)
    # A round linen cloth with a scalloped hem, a pot and two cups that wait for company.
    def hem(p, a, row, tint):
        k = 1+(.035*abs(sin(7*a)) if row < 3 else 0)
        return (p[0]*k, p[1], p[2]*k), tint
    m.profile((0, .43, 0), [(-.004, .222, .85), (.007, .226, .95), (.0105, .216, 1.04), (.0115, .16, 1), (.012, .08, 1.02), (.0125, .003, 1.03)], "f1e6cd", 56, deform=hem, caps=False)
    m.profile((0, .43, 0), [(.008, .204, .9), (.0135, .2, 1), (.0135, .186, 1), (.008, .182, .9)], "8fae98", 56, caps=False)
    y = .441
    at = (-.03, y, -.07)
    m.profile(at, [(0, .05, .7), (.012, .064, .9), (.05, .088, 1), (.09, .083, 1.04), (.118, .056, 1), (.124, .05, .8)], TEAL, 26)
    m.profile(at, [(.12, .054, .8), (.128, .056, 1), (.145, .036, 1.06), (.15, .011, .9), (.16, .014, 1.05), (.17, .002, 1.1)], TEAL, 20)
    m.sweep([(add(at, (.07, .05, .02)), .022, .9), (add(at, (.115, .075, .03)), .015, 1), (add(at, (.142, .122, .037)), .011, 1.08), (add(at, (.156, .128, .04)), .011, .8)], TEAL, 11, Z, soften=True)
    m.sweep([(add(at, (-.07-.055*sin(k*pi/6), .1-.012*k, -.018)), .0085, 1) for k in range(7)], WILLOW_DARK, 7, Z, soften=True)
    bloom(m, add(at, (.016, .062, .087)), (.15, .1, 1), .028, CREAM)
    cup(m, (.17, y, .1), .042, "e2b7a0", handle=.4)
    cup(m, (-.16, y, .13), .042, "a9bfa0", handle=2.6)
    # Two shortbreads on a leaf.
    plume(m, (-.02, y+.004, .16), (.12, y+.006, .21), .05, LEAF[1], normal=Y, thickness=.15)
    for x, z in ((.02, .172), (.066, .19)):
        m.profile((x, y+.014, z), [(0, .021, .8), (.004, .024, 1), (.012, .023, 1.08), (.014, .018, 1.1)], "e2ab62", 12)
    # A mushroom and moss at the foot.
    moss(m, (-.32, .03, .17), .13, 11, .038)
    moss(m, (.3, .02, -.2), .13, 10, .038)
    for x, z, s in ((.37, .16, 1), (.42, .09, .7)):
        m.sweep([((x, -.02, z), .02*s, .75), ((x, .05*s, z), .015*s, .95), ((x, .08*s, z), .015*s, .9)], "ead9b4", 9, X)
        m.profile((x, .075*s, z), [(0, .018*s, .7), (.001, .047*s, .82), (.01*s, .048*s, 1), (.03*s, .034*s, 1.06), (.04*s, .002, 1.1)], "c96a44", 16)
    grass(m, ((-.4, .1), (.2, .38), (.05, -.42)), .15)
    save(m, "tea_table")


def slab_bench():
    m = Relief()
    for s in (-1, 1):
        stone(m, (.43*s, .15, -.01), (.15, .2, .2), 303+s, 300, moss=.3, square=.62, rough=.05)
        stone(m, (.43*s, .355, 0), (.17, .05, .215), 307+s, 240, moss=.05, square=.6, rough=.05)
    stone(m, (0, .435, 0), (.68, .062, .27), 311, 900, moss=.1, square=.72, rough=.04)
    # Thyme has settled in the cracks and hangs over the front.
    thyme = ("6f9345", "8aa35c", "7f9c62")
    for k, (x, y, z, r) in enumerate(((-.36, .37, .2, .12), (.5, .37, .17, .1), (-.08, .487, -.16, .12), (.3, .487, .16, .09))):
        for i in range(16):
            a = i*GOLDEN+k
            out = r*(.35+.65*((i*.618) % 1))
            drop = -.05*(y < .4)*((i*.38) % 1)
            tip = (x+out*cos(a), y+.032+.018*sin(3*i)+drop, z+out*.7*sin(a)+.05*(y < .4))
            plume(m, (x+.35*out*cos(a), y-.005, z+.25*out*sin(a)), tip, .013, thyme[i % 3], distant=True)
            if i % 2:
                ball(m, add(tip, (0, .008, 0)), (.0115, .0115, .0115), ("c79ad0", "e0b9dd")[i//2 % 2], 0)
    moss(m, (.58, .03, .16), .1, 9, .034)
    grass(m, ((-.62, .14), (.24, -.24), (-.22, .22), (.63, -.1)), .19)
    save(m, "slab_bench")


SWING_TOP = 1.5


def swing_seat():
    m = Relief()
    for s in (-1, 1):
        x = .8*s
        # Two peeled poles lean together at each end, with a brace low down.
        for z in (-1, 1):
            first = len(m.points)
            m.sweep([((x+.03*s, -.05, .46*z), .04, .65), ((x+.02*s, .1, .42*z), .043, .92), ((x, .75, .22*z), .038, 1), ((x-.01*s, 1.42, .035*z), .036, 1.02), ((x-.012*s, 1.63, -.03*z), .032, .95)],
                    OAK, 12, X)
            m.mark("upright", first, .3+.2*s+.1*z)
        m.cord([(x+.014*s, .34, -.36), (x+.014*s, .34, .36)], .026, DARK, 10, X)
        for k in range(4):
            collar(m, (x-.006*s, 1.43+.022*k, 0), .075-.004*k, .022, ROPE, unit((0, 1, .12*(-1)**k)), 12)
        moss(m, (x+.02*s, .02, .44*(1 if s > 0 else -1)), .1, 8, .03)
    first = len(m.points)
    m.profile((0, SWING_TOP+.045, 0), [(-.97, .03, .7), (-.95, .044, 1), (-.4, .047, .97), (.35, .045, 1), (.95, .044, 1.02), (.97, .03, .75)], HONEY, 14, X, ref=Y)
    m.mark("board", first, .4)
    # Leaves and dog roses have climbed along the beam.
    for i in range(38):
        x = -.86+i*.0465
        a = i*GOLDEN
        root = (x, SWING_TOP+.05+.045*sin(a), .045*cos(a))
        plume(m, root, add(root, (.05*sin(3*i), .05*sin(a)-.018, .075*cos(a))), .027, LEAF[i % 3], normal=unit((.2, .6, cos(a))), distant=True)
    for i, x in enumerate((-.78, -.63, -.3, .06, .44, .7)):
        bloom(m, (x, SWING_TOP+.06+.015*sin(5*i), .075), (.2*sin(4*i), .35, 1), .05-.006*(i % 3), ("eec0b4", CREAM, "e6a08c")[i % 3])
    grass(m, ((-.86, .42), (.86, -.42), (.82, .47), (-.8, -.45)), .19)
    save(m, "swing_seat")

    # The seat hangs from the origin, so that it can swing.
    m = Relief()
    y0 = -SWING_TOP
    for s in (-1, 1):
        x = .57*s
        for z in (-.2, .2):
            for strand in range(2):
                m.sweep([(add((x, y0+.47+i*(1.05/16), z*(1-i/17)), (.008*cos(i*pi/2+strand*pi), 0, .008*sin(i*pi/2+strand*pi))), .011, .95+.1*(i % 2)) for i in range(17)],
                        ROPE, 6, X)
        for k in range(3):
            collar(m, (x, .045, .018*(k-1)), .058, .017, ROPE, X, 14)
    # Frame, woven seat and a low back.
    for z in (-.22, .22):
        first = len(m.points)
        m.profile((0, y0+.44, z), [(-.63, .022, .75), (-.61, .03, 1), (.61, .03, 1), (.63, .022, .75)], OAK, 10, X, ref=Y)
        m.mark("board", first, .5+z)
    for s in (-1, 1):
        m.cord([(.57*s, y0+.44, -.23), (.57*s, y0+.44, .23)], .024, OAK, 10, X)
        m.sweep([((.55*s, y0+.44, -.22), .023, .9), ((.55*s, y0+.65, -.255), .021, 1), ((.545*s, y0+.8, -.285), .023, 1.05)], OAK, 10, X)
        ball(m, (.545*s, y0+.82, -.29), (.032, .032, .032), HONEY, 16)
    for i in range(12):
        z = -.185+.0335*i
        weaver(m, [(-.56+.08*j, y0+.462-.012*sin(pi*j/14), z) for j in range(15)], .019, ("c49c58", WILLOW, "cda766")[i % 3], i, .0065, n=6)
    for i in range(6):
        v = .53+.038*i
        weaver(m, [(-.55+.11*j, y0+v, -.237-.085*(v-.5)/.3) for j in range(11)], .018, (WILLOW, "c49c58")[i % 2] if i != 4 else SAGE, i, .012, n=6, way=lambda p: Z)
    for j in range(10):
        x = -.495+.11*j
        m.cord([(x, y0+.45, -.225), (x, y0+.77, -.278)], .0095, WILLOW_DARK, 6, X)
    m.sweep([((-.55, y0+.765, -.276), .022, .9), ((0, y0+.79, -.283), .024, 1.04), ((.55, y0+.765, -.276), .022, .9)], HONEY, 11, Y)
    # A cushion in one corner.
    def plump(p, a, row, tint):
        k = 1+.12*abs(sin(2*a))
        return (p[0]*k, p[1]*k, p[2]), mix(tint, paint(CREAM), smooth(.72, .8, sin(4*a+.8)) if row in (2, 3, 4) else 0)
    part = Relief()
    part.profile(O, [(-.055, .02, .8), (-.045, .08, .92), (-.02, .125, 1), (0, .135, .9), (.02, .125, 1.03), (.045, .08, 1.06), (.055, .015, 1)], "b9695a", 28, Z, deform=plump, soften=True)
    put(m, part, (-.36, y0+.615, -.155), spin(X, -.32), spin(Y, .25))
    save(m, "swing_seat_bench")


# --- Lights and fire -----------------------------------------------------------------------

def cone_torch():
    m = Relief()
    first = len(m.points)
    m.profile(O, [(-.05, .055, .62), (.03, .06, .9), (.3, .05, .97), (.8, .043, 1), (1.12, .045, 1)], OAK, 12)
    m.mark("upright", first, .3)
    for k in range(3):
        a = k*tau/3+.4
        m.sweep([((.19*cos(a), -.03, .19*sin(a)), .03, .7), ((.15*cos(a), .08, .15*sin(a)), .03, .95), ((.045*cos(a), .3, .045*sin(a)), .023, 1)], DARK, 9, X)
    for y in (.27, .295, .32):
        collar(m, (0, y, 0), .07, .024, ROPE, n=14)
    # A clay dish with a rolled lip holds the cones.
    def lip(p, a, row, tint):
        return p, mul(tint, 1+.04*sin(7*a+row))
    m.profile(O, [(1.06, .05, .7), (1.075, .075, .9), (1.1, .13, .96), (1.145, .175, 1), (1.165, .185, 1.1), (1.175, .177, 1.12), (1.165, .16, .8), (1.13, .1, .55), (1.13, .005, .5)], CLAY, 32, deform=lip, caps=False)
    m.profile(O, [(1.08, .08, .7), (1.092, .113, 1), (1.1, .125, .9)], "e9c48a", 32, caps=False)
    for i in range(7):
        a = i*tau/7+.2
        pinecone(m, (.105*cos(a), 1.195+.012*sin(3*i), .105*sin(a)), .07, 1.05, a, 24, 1.15)
    for i in range(3):
        a = i*tau/3+.5
        pinecone(m, (.045*cos(a), 1.255, .045*sin(a)), .07, .55, a, 24, 1.15, True)
    plume(m, (0, .31, .07), (-.1, .4, .1), .034, LEAF[1], normal=(0, .3, 1))
    plume(m, (0, .31, .07), (.1, .38, .1), .034, LEAF[0], normal=(0, .3, 1))
    pinecone(m, (0, .27, .1), .055, pi, 0, 24)
    grass(m, ((-.16, .13), (.18, .03), (-.02, -.18)), .17)
    save(m, "cone_torch")


def clay_stove():
    m = Relief()
    for k in range(3):
        a = k*tau/3+pi/2
        stone(m, (.2*cos(a), .05, .2*sin(a)), (.1, .1, .09), 331+k, 140, moss=.15, square=.4)
    # One round belly with a neck, and a mouth that goes into it.
    mouth, deep = (.36, .148), .2

    def belly(p, a, row, tint):
        x, y, z = p
        k = 1+.012*sin(3*a+1)+.006*sin(8*a)
        x, z = x*k, z*k
        if z > 0:
            away = sqrt((x/1.12)**2+(y-mouth[0])**2)
            hole = smooth(mouth[1]-.002, mouth[1]-.026, away)
            z -= deep*hole
            tint = mix(tint, mul(paint(SOOT), .8+.4*away/mouth[1]), hole)
        # The fire has blackened the clay above the mouth and at the top.
        smoke = .28*smooth(.17, .0, abs(x))*smooth(.49, .52, y)*smooth(.68, .54, y)*(z > 0)+.45*smooth(1.0, 1.12, y)
        return (x, y, z), mix(tint, paint(SOOT), smoke)
    rows = [(.075, .1, .6), (.085, .19, .75)]
    rows += [(.1+.021*i, .335*sin(.62+.112*i)**.8, .95+.004*i) for i in range(19)]
    rows += [(.5, .148, 1), (.54, .124, .98), (.62, .108, 1), (.72, .1, 1), (.84, .094, 1), (.98, .09, 1), (1.07, .095, .98), (1.1, .118, 1.04), (1.125, .125, 1.1), (1.14, .118, 1.1), (1.135, .095, .7), (1.05, .075, .4), (1.05, .005, .4)]
    first = len(m.points)
    m.profile(O, rows, CLAY, 84, deform=belly, caps=False)
    for i in range(first, len(m.points)):
        x, y, z = m.points[i]
        if z > 0 and (x/1.12)**2+(y-mouth[0])**2 < (mouth[1]-.01)**2:
            m.regions[i] = (-2, 1)
    # Rolled lip around the mouth, set on the curve of the belly.
    lip = []
    for i in range(36):
        a = i*tau/36
        x, y = mouth[1]*1.14*cos(a), mouth[0]+mouth[1]*1.03*sin(a)
        r = .335*sin(min(pi/2, .62+.112*(y-.1)/.021) if y < .28 else .62+.112*(y-.1)/.021)**.8
        lip.append(((x, y, sqrt(max(.01, r*r-x*x))+.0), .027, 1+.12*sin(a)))
    hoop(m, lip, CLAY, 9)
    for y, r in ((.565, .122), (.95, .099)):
        collar(m, (0, y, 0), r, .022, "e9c48a", n=26)
    # Leaves of pale slip around the shoulder.
    for i in range(9):
        a = i*tau/9+pi/18
        if sin(a) > .5:
            continue
        g = 2.12
        r, y = .335*sin(g)**.8, .1+.021*(g-.62)/.112
        way = unit((cos(a), .62, sin(a)))
        side = (sin(a), 0, -cos(a))
        m.plane((r*cos(a), y, r*sin(a)), side, cross(way, side))
        sprig(m, 0, 0, -.006, pi/2, .052, .021, "e9c48a", .02)
    m.plane()
    # Pinecones laid ready inside, and more beside it.
    for i, (x, z, lean) in enumerate(((-.05, .11, 1.3), (.055, .115, 1.4), (0, .085, .4))):
        pinecone(m, (x, .262+.05*(i == 2), z), .055, lean, 1.2+2*i, 24, 1.1)
    pinecone(m, (.34, .055, .2), .075, 1.2, .5, 30, 1.2)
    pinecone(m, (.29, .05, .31), .062, 1.35, 2.4, 30, 1.2)
    grass(m, ((-.3, .16), (.3, -.2), (-.15, -.31)), .17)
    save(m, "clay_stove")


# --- Willow and stone ----------------------------------------------------------------------

def willow_hurdle():
    high = 1.2
    for part in range(2):
        m = Relief()
        for i in range(5):
            x = -.32+.16*i
            top = high+.07+.03*sin(5*i+3*part)
            first = len(m.points)
            m.sweep([((x, -.06, 0), .02, .65), ((x, .1, 0), .021, .9), ((x+.004*sin(i), .7, 0), .019, 1), ((x, top, 0), .017, 1)], WILLOW_DARK, 8, X, caps=False)
            sawn(m, (x, top-.004, 0), .0185, i, Y)
        rows = 27
        for row in range(rows):
            y = .06+row*(high-.1)/(rows-1)
            tone = "7d8f63" if row in (6, 7, 19, 20) else (WILLOW, "c49c58", "b98a4a", "cda766")[(row*7+row//3) % 4]
            path = []
            for j in range(21):
                x = -.4+.04*j
                over = sin(pi*(x+.4)/.16)*(-1)**(row+part)
                dip = .005*sin(7.85*(x+.8*part)+row)
                path.append(((x, y+dip, .027*over), .0215, .97+.07*over))
            m.sweep(path, tone, 6, Y, caps=True)
        # The last rods are twisted around each other.
        for strand in range(2):
            m.sweep([((-.4+.04*j, high-.005+.016*cos(j*pi/2+strand*pi), .024*sin(j*pi/2+strand*pi)), .018, .95+.08*(j % 2)) for j in range(21)],
                    "c49c58" if strand else WILLOW, 6, Y, caps=True)
        if part:
            # Ivy finds its way up.
            m.sweep([((-.1+.07*sin(i*.35), .0235*i-.02, .043), .008*(1-i/50), 1) for i in range(36)], "6d5a3a", 6, X)
            for i in range(17):
                y = .02+.047*i
                x = -.1+.07*sin(i*.7)
                s = (-1)**i
                root = (x, y, .045)
                plume(m, root, (x+.07*s, y+.036, .078), .033, ("55764a", "6b8a55", "7f9c62")[i % 3], normal=Z, distant=True)
        grass(m, ((-.3+.1*part, .06), (.17, -.06), (.33-.1*part, .07)), .17)
        save(m, "willow_hurdle_%d" % part)


TUNNEL = (.72, 2.02, 1.6)


def tunnel_point(u, z, out=0):
    """On the arch of the willow tunnel, from one foot at 0 to the other at 1."""
    wide, high, _ = TUNNEL
    a = pi*u
    return -(wide+out)*cos(a)*(1+.06*sin(a)), (high+out)*max(0, sin(a))**.72, z


def tunnel_rods():
    """The living rods lean both ways and cross, as (points, radius)."""
    _, _, long = TUNNEL
    rods = []
    for way in (-1, 1):
        for i in range(-3, 9):
            points = []
            for k in range(25):
                u = k/24
                z = -long/2+long*(i/5.5)+way*long*.5*(u-.5)*1.3
                if abs(z) <= long/2+.001:
                    points.append(tunnel_point(u, z, .012*way))
            if len(points) > 4:
                rods.append(points)
    return rods


def willow_tunnel():
    m = Relief()
    long = TUNNEL[2]
    for points in tunnel_rods():
        n = len(points)
        m.sweep([(p, .019-.006*sin(pi*i/(n-1)), .9+.1*sin(i)) for i, p in enumerate(points)], ("8a6a42", "7d7048")[n % 2], 7, Z)
    # Bundles of rods make the two openings, tied with willow.
    for z in (-long/2, 0, long/2):
        for strand in range(3 if z else 2):
            m.sweep([(add(tunnel_point(k/36, z), (0, .02*cos(k*.8+strand*2.1), .024*sin(k*.8+strand*2.1))), .024, .92+.1*sin(k+strand)) for k in range(37)],
                    ("8a6a42", "9c7a4c", "7d7048")[strand], 7, Z)
        for u in (.12, .3, .5, .7, .88):
            p, q = tunnel_point(u-.01, z), tunnel_point(u+.01, z)
            for k in (-1, 0, 1):
                collar(m, add(tunnel_point(u, z), mul(unit(sub(q, p)), .022*k)), .054, .021, ROPE, unit(sub(q, p)), 10)
    for s in (-1, 1):
        for z in (-.45, .05, .5):
            stone(m, (s*.76, .01, z), (.09, .06, .11), 350+int(10*z)+s, 90, moss=.4)
        grass(m, ((s*.7, -.66), (s*.82, -.2), (s*.72, .28), (s*.8, .72)), .2)
    save(m, "willow_tunnel")
    looks = {"spring": (("b3c86a", "c6d67e", "a4bd62"), .085, 2), "summer": (("6f9345", "8aa94c", "5f8646"), .15, 1),
             "autumn": (("d9a63e", "c98a35", "b7a24a"), .13, 2)}
    for season, (tones, reach, thin) in looks.items():
        m = Relief()
        count = 0
        for r, points in enumerate(tunnel_rods()):
            for i in range(1, len(points)-1):
                if points[i][1] < .22:
                    continue
                along = unit(sub(points[i+1], points[i-1]))
                out = unit((points[i][0], max(.1, points[i][1]-.9), 0))
                for k in range(4):
                    count += 1
                    if count % 6 < thin-1:
                        continue
                    side = unit(add(mul(cross(along, out), (-1)**(i+k)), mul(out, .5+.5*sin(3*count)), mul(along, .7)))
                    root = add(points[i], mul(along, .025*k))
                    tip = add(root, mul(side, reach*(.8+.3*sin(5*count))), (0, -.025, 0))
                    plume(m, root, tip, .036 if season != "spring" else .02, tones[count % 3], normal=out, distant=True)
                    if season == "spring" and count % 5 == 0:
                        # Catkins come before most of the leaves.
                        ball(m, add(root, mul(out, .024)), (.013, .02, .013), "efe9cf", 0)
        save(m, "willow_tunnel_"+season)


def moon_gate():
    m = Relief()
    middle, inner = 1.0, .9
    # The ring: wedge stones set on edge, then a second row that breaks the joints.
    for row, (r, deep, count, thick) in enumerate(((inner+.105, .118, 23, .2), (inner+.3, .1, 27, .17))):
        for i in range(count):
            a = i*tau/count+.07*row+pi/2
            y = middle+r*sin(a)
            if row and y < .06:
                continue
            half = pi*r/count
            rock(m, (r*cos(a), y, .008*sin(3*i)), (deep, half*1.06, thick*(1+.05*sin(7*i))), 360+40*row+i, spin(Z, a), triangles=130,
                 moss=.65*smooth(.5, .95, sin(a))*row, square=.72, rough=.055)
    # Shoulders on both sides carry the ring.
    for s in (-1, 1):
        for level, (y, h, x0, x1) in enumerate(((.13, .15, .72, 1.36), (.39, .13, 1.0, 1.35), (.62, .11, 1.12, 1.32))):
            count = 2 if level == 0 else 1
            for i in range(count):
                w = (x1-x0)/count/2
                stone(m, (s*(x0+w*(2*i+1)), y, .01*(-1)**level), (w*1.06, h*1.1, .215-.012*level), 440+level*5+i+30*(s > 0), 170, moss=.5 if level == 2 else .1, square=.75, rough=.055)
    # The keystone is clay, with a sleeping moon on it.
    for side in (1, -1):
        u = (side, 0, 0)
        m.plane((0, middle+inner+.12, .205*side), u, Y)
        outline = [(.135*cos(i*tau/24), .135*sin(i*tau/24)) for i in range(24)]
        m.slab(outline, -.05, .03, CLAY, .014, closed=True)
        crescent = [(.098*cos(a), .098*sin(a)) for a in (pi/2+.35+i*(pi*1.0)/11 for i in range(12))]
        crescent += [(.028+.078*cos(a), .012+.078*sin(a)) for a in (pi*1.5+.2-i*(pi*.86)/9 for i in range(10))]
        first = [m.point(m.pos(x, y, .037), paint("f3d99a", 1.05)) for x, y in crescent]
        edge = [m.point(m.pos(x*1.06, y*1.06, .028), paint("f3d99a", .7)) for x, y in crescent]
        m.strip(edge, first)
        # Fan the crescent between its two edges.
        for i in range(11):
            j = 21-round(i*9/11)
            j2 = 21-round((i+1)*9/11)
            m.faces.append((first[i], first[i+1], first[j]))
            if j2 != j:
                m.faces.append((first[i+1], first[j2], first[j]))
        for x, y, r in ((.055, .05, .022), (.075, -.03, .014)):
            flower(m, x, y, .03, r, "f3d99a")
    m.plane()
    # Creepers on one shoulder, with small white stars.
    for i in range(64):
        t = i/63
        a = pi*(.99-.62*t)
        r = inner+.42+.02*sin(5*i)
        root = (r*cos(a)*.98, middle+r*sin(a)-.02, .13*sin(2.3*i))
        plume(m, root, add(root, (.085*cos(a+.9*sin(i)), .085*sin(a+.9*sin(i))-.02, .06*sin(4*i))), .034, ("55764a", "6b8a55", "7da04a")[i % 3], normal=unit((cos(a), sin(a), .5*sin(i))), distant=True)
        if i % 7 == 3:
            bloom(m, add(root, (.05*cos(a), .05*sin(a), .07)), (cos(a), sin(a), 1), .04, CREAM)
    for x, z, h in ((1.38, .17, .2), (-1.32, .2, .22), (.95, -.24, .17), (-.98, -.23, .2), (1.1, .25, .15), (-1.05, .26, .16)):
        grass(m, ((x, z),), h)
    save(m, "moon_gate")


# --- Pots and planters ---------------------------------------------------------------------

def clay_boot():
    m = Relief()
    leather, dark = "a9643f", "7c4630"

    def worn(p, a, row, tint):
        return p, mul(tint, 1+.045*sin(4*a+row)+.03*sin(9*a-2*row))
    # Foot and shaft are one tube that bends at the heel.
    path = [((0, .13, .352), .004, .9), ((0, .13, .35), .045, .92), ((0, .138, .33), .09, 1), ((0, .15, .27), .128, 1.04), ((0, .16, .18), .142, 1.02), ((0, .175, .08), .14, 1),
            ((0, .215, -.02), .15, .97), ((0, .3, -.08), .148, .95), ((0, .4, -.1), .14, .98), ((0, .5, -.105), .15, 1), ((0, .585, -.105), .166, 1.04)]

    def boot(p, a, row, tint):
        x, y, z = p
        # Flat below, for the sole.
        y = max(y, .05)
        if row > 6:
            z += .012*sin(6*a)
        return worn((x*(1.0 if row < 6 else .96), y, z), a, row, tint)
    m.sweep(path, leather, 30, X, deform=boot, soften=True, caps=False)
    # Rolled cuff, and the dark inside of it.
    m.profile((0, 0, -.105), [(.56, .165, .8), (.572, .185, 1), (.6, .19, 1.1), (.618, .178, 1.12), (.612, .155, .85), (.56, .145, .5)], "bb7650", 32, deform=worn, caps=False)
    # Sole and heel.
    flat(m, 0)
    outline = []
    for i in range(30):
        a = i*tau/30
        long = .235 if sin(a) > 0 else .225
        wide = .128*(1-.16*smooth(.2, .9, -sin(a))-.12*smooth(.35, .0, abs(sin(a)+.25)))
        outline.append((wide*cos(a), -(.1+long*sin(a))))
    m.slab(outline[::-1], .015, .062, dark, .01, closed=True)
    m.plane()
    m.profile((0, 0, -.075), [(-.03, .1, .65), (.0, .108, .9), (.045, .108, 1), (.05, .1, .8)], dark, 22)
    # A tongue, laces and brass eyelets down the front.
    m.sweep([((0, .335, .062), .03, .9), ((0, .45, .036), .046, 1), ((0, .56, .05), .05, 1.06), ((0, .64, .088), .04, 1.1), ((0, .655, .1), .012, 1)], "bf7f58", 12, X,
            deform=lambda p, a, i, tint: ((p[0], p[1], p[2]+(-.6*(p[2]-(.062, .036, .05, .088, .1)[min(i, 4)]))), tint))
    lace, front = "e8d5ac", (.052, .037, .034, .045)
    for k in range(4):
        y, z = .345+.062*k, front[k]
        for s in (-1, 1):
            collar(m, (.06*s, y, z-.006), .012, .012, BRASS, (.4*s, .1, 1), 9)
            if k < 3:
                m.cord([(.06*s, y, z+.004), (0, y+.031, .068), (-.06*s, y+.062, front[k+1]+.004)], .0065, lace, 6, Z)
    for s in (-1, 1):
        m.sweep([((0, .54, .074), .007, 1), ((.05*s, .575, .078), .0075, 1), ((.09*s, .555, .066), .0075, 1.04), ((.07*s, .52, .06), .0075, 1), ((.012*s, .535, .076), .007, .95)], lace, 6, Z, soften=True)
        m.cord([(0, .535, .075), (.035*s, .49, .068), (.045*s, .43, .056)], .0065, lace, 6, Z)
    soil(m, (0, .585, -.105), .16, .04)
    colors = ("8a64ad", "e7b03f", "a94b56", "6f7fc0", "8a64ad", "e7b03f", "c9729c")
    for i, color in enumerate(colors):
        a = i*GOLDEN+.6
        r = .15*sqrt((i+.4)/7)
        head = (r*1.35*cos(a), .75-.06*(r/.15)**2+.02*sin(3*i), -.105+r*1.35*sin(a)+.03)
        m.cord([(r*.6*cos(a), .6, -.105+r*.6*sin(a)), head], .0065, LEAF[0], 5)
        pansy(m, head, (.9*cos(a)*r/.15, .5, .7+.8*sin(a)*r/.15), .068, color)
    tuft(m, (0, .6, -.105), .23, .08, 22, .032)
    grass(m, ((-.2, .1), (.19, -.14), (.16, .3)), .15)
    save(m, "clay_boot")


BASKET_HOOK = (.33, 1.42)


def hanging_basket():
    m = Relief()
    first = len(m.points)
    m.profile((-.12, 0, 0), [(-.05, .05, .62), (.04, .055, .9), (.4, .046, .97), (1.0, .042, 1), (1.5, .04, 1), (1.53, .03, .9)], OAK, 12)
    m.mark("upright", first, .45)
    for k, (a, r, y) in enumerate(((.5, .1, .03), (2.3, .11, .02), (4.2, .1, .03), (5.4, .09, .02))):
        stone(m, (-.12+r*cos(a), y, r*sin(a)), (.075, .055, .07), 490+k, 90, moss=.35)
    # A bent willow arm with a curl at its end.
    for strand in range(2):
        path = []
        for i in range(27):
            t = i/26
            if t < .72:
                a = pi*(1-t/.72*.86)
                p = (-.12+.235+.235*cos(a), 1.3+.31*sin(a), 0)
            else:
                b = (t-.72)/.28*4.4
                a = pi*.14
                p = (-.12+.235+.235*cos(a)-.0+.052*sin(b)*.5, 1.3+.31*sin(a)-.075*sin(b*.5), 0)
            path.append((add(p, (0, .011*cos(i*1.3+strand*pi), .011*sin(i*1.3+strand*pi))), .0135, .95+.1*(i % 2)))
        m.sweep(path[:19], (WILLOW, WILLOW_DARK)[strand], 7, Z)
    m.sweep([((.312, 1.45, 0), .0105, .9), ((BASKET_HOOK[0]+.004, BASKET_HOOK[1]+.018, 0), .0105, 1), ((BASKET_HOOK[0]+.03, BASKET_HOOK[1]-.012, 0), .01, 1), ((BASKET_HOOK[0]+.052, BASKET_HOOK[1]+.015, 0), .009, 1.05)], "55555c", 8, Z, soften=True)
    for y in (1.27, 1.295, 1.32):
        collar(m, (-.12, y, 0), .062, .024, ROPE, n=14)
    ball(m, (-.12, 1.545, 0), (.05, .045, .05), TEAL, 18)
    # A little sign of a snail's pace: a clay tag on the post.
    bloom(m, (-.12, .78, .047), Z, .045, CREAM)
    grass(m, ((-.26, .08), (.02, .1), (-.1, -.16)), .17)
    save(m, "hanging_basket")

    # The basket swings from the origin.
    m = Relief()
    y0 = -.44
    for k in range(3):
        a = k*tau/3+pi/6
        for strand in range(2):
            m.sweep([(add((.155*cos(a)*(1-i/12), y0+.02+(.42-.02)*i/12, .155*sin(a)*(1-i/12)), (.004*cos(i*pi/2+strand*pi), 0, .004*sin(i*pi/2+strand*pi))), .0055, 1) for i in range(13)], ROPE, 5, X)
    collar(m, (0, -.012, 0), .018, .012, BRASS, Z, 12)
    for row in range(9):
        t = row/8
        r = .165*sin(.28+t*1.29)
        y = y0-.165+.165*t**1.15
        weaver(m, [(r*cos(i*tau/22), y, r*sin(i*tau/22)) for i in range(22)], .0125, WILLOW_DARK if row in (3,) else (WILLOW, "c49c58")[row % 2], row, .006, n=6,
               way=lambda p: unit((p[0], .0001, p[2])), closed=True)
    m.profile((0, y0, 0), [(-.172, .02, .5), (-.165, .06, .6), (-.12, .12, .6), (-.03, .155, .7)], WILLOW_DARK, 22)
    for strand in range(2):
        hoop(m, [(((.166+.01*cos(i*pi/2+strand*pi))*cos(i*tau/40), y0+.008+.01*sin(i*pi/2+strand*pi), (.166+.01*cos(i*pi/2+strand*pi))*sin(i*tau/40)), .0115, .95+.1*(i % 2)) for i in range(40)],
             "c49c58" if strand else WILLOW, 6)
    soil(m, (0, y0+.0, 0), .155, .04)
    # Nasturtiums: round leaves on long stalks, some of them trailing.
    for i in range(30):
        a = i*GOLDEN
        trail = i % 3 == 0
        r = .13+.08*((i*.618) % 1)+.03*trail
        y = y0+(.075-.05*((i*.37) % 1) if not trail else -.05-.17*((i*.27) % 1))
        at = (r*cos(a), y, r*sin(a))
        m.sweep([((.07*cos(a), y0+.03, .07*sin(a)), .004, .8), ((.17*cos(a), y0+.045, .17*sin(a)), .004, 1), (at, .0035, 1)], LEAF[0], 5, Y)
        face = unit((cos(a), .9 if not trail else .35, sin(a)))
        across = unit(cross(Y, face))
        m.plane(at, across, cross(face, across))
        lobes = [(.038*(1+.05*cos(5*b))*cos(b), .038*(1+.05*cos(5*b))*sin(b)) for b in (j*tau/14 for j in range(14))]
        m.mound(lobes, .0, (0, 0), .006, LEAF[i % 3], .86)
        m.cap(list(range(len(m.points)-1, len(m.points)-15, -1)))
    m.plane()
    for i in range(11):
        a = i*GOLDEN+1
        trail = i % 3 == 2
        r = .1+.1*((i*.618) % 1)+.04*trail
        at = (r*cos(a), y0+(.1-.03*(i % 2) if not trail else -.09), r*sin(a))
        m.cord([(.06*cos(a), y0+.03, .06*sin(a)), at], .0045, LEAF[0], 5)
        bloom(m, at, (cos(a), .7, sin(a)), .043, ("e8792c", "f0a53c", "d9542f")[i % 3])
    save(m, "hanging_basket_pot")


def strawberry(m, at, size, facing=Z):
    m.profile(add(at, (0, -size*1.25, 0)), [(0, size*.05, .85), (size*.12, size*.3, .92), (size*.5, size*.68, 1), (size*.95, size*.82, 1.03), (size*1.2, size*.6, 1), (size*1.27, size*.1, .95)], "cf3f38", 14)
    for i in range(5):
        a = i*tau/5
        plume(m, at, add(at, (size*.75*cos(a), -size*.12, size*.75*sin(a))), size*.22, LEAF[2], normal=Y, distant=True)
    for i in range(12):
        a = i*GOLDEN
        h = .25+.75*((i+.5)/12)
        r = size*(.78 if h > .55 else .42+.6*h)
        ball(m, add(at, (r*cos(a), size*(-1.25+1.0*h), r*sin(a))), (size*.055, size*.08, size*.055), "f3d27a", 0)


def trefoil(m, root, tip, size, color):
    """The three-part leaf of a strawberry."""
    m.cord([root, tip], .0045, "8aa35c", 5)
    way = unit(sub(tip, root))
    level = unit((way[0], .02, way[2]))
    for turn in (-1.0, 0, 1.0):
        out = spin(Y, turn)(level)
        plume(m, tip, add(tip, mul(out, size), (0, -size*.12, 0)), size*.42, color, normal=unit(add(Y, mul(level, .25))), thickness=.28, distant=True)


def strawberry_pot():
    m = Relief()

    def thrown(p, a, row, tint):
        return p, mul(tint, 1+.035*sin(3*a+1.3*row))
    rows = [(-.01, .13, .6), (.0, .15, .8), (.03, .158, .95), (.09, .2, .97), (.17, .238, 1), (.27, .252, 1), (.37, .235, 1.02), (.46, .2, 1.02), (.53, .172, 1), (.565, .172, .9), (.58, .195, 1.06), (.612, .202, 1.12), (.625, .19, 1.14), (.612, .17, .8), (.56, .155, .55)]
    m.profile(O, rows, CLAY, 40, deform=thrown, caps=False)
    m.profile(O, [(-.01, .13, .6), (-.009, .01, .6)], CLAY, 24)
    collar(m, (0, .085, 0), .2, .018, "e9c48a", n=36)
    soil(m, (0, .58, 0), .17, .04)

    def radius(y):
        return next(q[1]+(p[1]-q[1])*(q[0]-y)/(q[0]-p[0]) for p, q in zip(rows, rows[1:]) if q[0] >= y)
    # Pockets pushed out of the wall, each with a plant in it.
    for k in range(7):
        level = k % 2
        a = k*tau/7+.35
        y = (.23, .39)[level]
        r = radius(y)
        way = (cos(a), 0, sin(a))
        side = (-sin(a), 0, cos(a))
        mouth = add(mul(way, r+.028), (0, y+.02, 0))
        rings = []
        for q, (down, out, wide, shade) in enumerate(((-.085, -.03, .02, .8), (-.05, -.004, .055, .95), (-.012, .024, .074, 1.05), (.004, .032, .078, 1.12), (.002, .024, .066, .85), (-.025, .005, .045, .5))):
            row = []
            for i in range(13):
                b = -pi/2+pi*i/12
                p = add(mul(way, r-.03+(.03+out+.045*(q > 0))*cos(b)), mul(side, wide*sin(b)), (0, y+down+.012*sin(b)**2, 0))
                row.append(m.point(p, paint(CLAY, shade)))
            rings.append(row)
        for low, high in zip(rings, rings[1:]):
            for i in range(12):
                m.faces.extend([(low[i], high[i], high[i+1]), (high[i+1], low[i+1], low[i])])
        ball(m, add(mul(way, r+.008), (0, y-.012, 0)), (.05, .016, .05), EARTH, 0)
        root = add(mul(way, r+.012), (0, y, 0))
        for i in range(4):
            b = a+(i-1.5)*.62
            trefoil(m, root, add(root, (.105*cos(b), .055+.03*(i % 2), .105*sin(b))), .062, LEAF[(i+k) % 3])
        if k % 3 != 1:
            hang = add(root, mul(way, .085), mul(side, .03*(-1)**k), (0, -.035, 0))
            m.sweep([(root, .004, .9), (add(root, mul(way, .055), (0, .035, 0)), .004, 1), (hang, .0035, 1)], "8aa35c", 5, side)
            strawberry(m, hang, .032)
        else:
            bloom(m, add(mouth, mul(way, .06), (0, .065, 0)), add(way, (0, .5, 0)), .036, "fbf3e2")
    for i in range(11):
        a = i*GOLDEN
        r = .1+.14*((i*.618) % 1)
        trefoil(m, (.05*cos(a), .6, .05*sin(a)), (r*cos(a), .74-.35*r+.02*sin(3*i), r*sin(a)), .078, LEAF[i % 3])
    for i in range(4):
        a = i*tau/4+.3
        m.cord([(.05*cos(a), .6, .05*sin(a)), (.1*cos(a), .765, .1*sin(a))], .0045, "8aa35c", 5)
        bloom(m, (.1*cos(a), .77, .1*sin(a)), (.4*cos(a), 1, .4*sin(a)+.3), .038, "fbf3e2")
    for i in range(3):
        a = i*tau/3+1.1
        hang = (.25*cos(a), .63, .25*sin(a))
        m.sweep([((.06*cos(a), .61, .06*sin(a)), .0045, .9), ((.18*cos(a), .69, .18*sin(a)), .0045, 1), (hang, .004, 1)], "8aa35c", 5, Y)
        strawberry(m, hang, .036)
    grass(m, ((-.2, .15), (.2, .12)), .12)
    save(m, "strawberry_pot")


def herb_spiral():
    m = Relief()

    def spiral(t):
        """The wall from the foot at 0 to the top at 1: angle, distance out and height."""
        return .5+t*tau*1.55, .64-.5*t, .1+.36*t**.9
    count = 31
    for i in range(count):
        t = 1-(1-(i+.5)/count)**.72
        a, r, h = spiral(t)
        size = .078*(1+.18*sin(5*i))
        levels = max(1, round(h/.12))
        for level in range(levels):
            y = h*(level+.5)/levels
            rock(m, (r*cos(a), y-.01, r*sin(a)), (.062+.008*sin(3*i+level), h/levels*.64, size*1.12), 520+i*4+level, spin(Y, -a+.08*sin(4*i)), triangles=80,
                 moss=.3 if level == levels-1 else .05, square=.55, rough=.08)
    # The earth winds up between the walls.
    rows = []
    for i in range(41):
        t = .97*i/40
        a, r, h = spiral(max(0, min(1, t)))
        inside = max(0, r-.36*smooth(-.06, .1, t))
        rows.append([m.point(((r+(inside-r)*k-.02)*cos(a), max(.01, h-.035+.02*sin(pi*k)+.006*sin(9*i+5*k)), (r+(inside-r)*k-.02)*sin(a)), paint(EARTH, .85+.16*sin(3*i+7*k)**2)) for k in (0, .25, .5, .75, 1)])
    for a, b in zip(rows, rows[1:]):
        for k in range(4):
            m.faces.extend([(a[k], a[k+1], b[k+1]), (b[k+1], b[k], a[k])])
    # Dry-loving thyme on top, chives in the middle and parsley at the damp foot.
    for j, (x, z) in enumerate(((0, 0), (.09, .05), (-.06, .09), (-.07, -.07), (.05, -.09))):
        for i in range(13):
            a = i*GOLDEN+j
            r = .09*(.35+.65*((i*.618) % 1))
            tip = (x+r*cos(a), .505-.03*(j > 0)+.02*sin(3*i), z+r*sin(a))
            plume(m, (x+.3*r*cos(a), .43, z+.3*r*sin(a)), tip, .0125, ("6f8a55", "8aa35c", "7f9c62")[i % 3], distant=True)
            if i % 2:
                ball(m, add(tip, (0, .008, 0)), (.0125, .0125, .0125), ("c79ad0", "dcb2dc")[i//2 % 2], 0)
    for j in range(4):
        t = .47+.1*j
        a, r, h = spiral(t)
        r -= .15
        for i in range(9):
            b = i*GOLDEN+j
            root = (r*cos(a)+.02*cos(b), h-.03, r*sin(a)+.02*sin(b))
            tip = add(root, (.055*cos(b), .19+.03*sin(5*i), .055*sin(b)))
            m.sweep([(root, .0065, .75), (add(mul(root, .5), mul(tip, .5), (0, .015, 0)), .006, .95), (tip, .0028, 1.08)], ("6f9345", "7da04a")[i % 2], 5, X)
            if i % 4 == 1:
                ball(m, tip, (.024, .022, .024), "a77fc0", 0)
                for q in range(9):
                    c = q*GOLDEN
                    way = (cos(c)*.9, .9-.16*q, sin(c)*.9)
                    plume(m, tip, add(tip, mul(unit(way), .036)), .008, ("b990cf", "cda9dc")[q % 2], distant=True)
    for j in range(5):
        t = .03+.085*j
        a, r, h = spiral(t)
        r -= .16
        for i in range(8):
            b = i*GOLDEN+j
            root = (r*cos(a), h-.035, r*sin(a))
            stem = add(root, (.075*cos(b), .085+.025*sin(3*i), .075*sin(b)))
            m.cord([root, stem], .0045, "7da04a", 5)
            for q in range(3):
                c = b+(q-1)*1.0
                plume(m, stem, add(stem, (.036*cos(c), .012, .036*sin(c))), .021, ("4f8a3c", "639a45", "78ab50")[(i+q) % 3], distant=True)
    rock(m, (.02, .2, -.0), (.12, .24, .12), 699, triangles=120, moss=.2)
    grass(m, ((-.55, .33), (.4, -.42), (-.33, -.5)), .15)
    save(m, "herb_spiral")


# --- Stone and water -----------------------------------------------------------------------

def stacked_stones():
    m = Relief()
    y = -.03
    tones = (("a9a093", "b3aa9c"), ("cdb99b", "d8c6a9"), ("9c9a98", "a8a6a2"), ("c9a88a", "d3b497"), ("dcd2be", "e6dcc9"))
    for i, (r, h, x, z) in enumerate(((.24, .1, 0, 0), (.185, .085, .02, -.01), (.15, .075, -.022, .012), (.105, .06, .012, .004), (.065, .058, -.004, 0))):
        rock(m, (x, y+h*.95, z), (r, h, r*.86), 600+i, spin(Y, i*1.3), spin(Z, .05*(-1)**i), triangles=420, tones=tones[i], moss=.25 if i == 0 else 0, rough=.035)
        y += h*1.86
    # A white vein around the second and fourth stones.
    leaf = (.02, y+.004, 0)
    plume(m, (-.05, y-.002, .015), add(leaf, (.055, .012, .02)), .024, "d98a3c", normal=Y)
    for i in range(6):
        a = i*tau/6+.5
        rock(m, (.27*cos(a), .012, .27*sin(a)), (.04+.01*sin(3*i), .028, .035), 610+i, spin(Y, a), triangles=70, moss=.1)
    moss(m, (-.2, .02, .17), .1, 9, .034)
    grass(m, ((.24, .15), (-.26, -.1)), .15)
    save(m, "stacked_stones")


def pebble_mosaic():
    m = Relief()
    # Pebbles pressed into a round bed of clay, so that they make a daisy.
    def edge(p, a, row, tint):
        k = 1+.012*sin(5*a)+.008*sin(11*a)
        return (p[0]*k, p[1], p[2]*k), mul(tint, 1+.05*sin(7*a+2*row))
    m.profile(O, [(-.05, .6, .7), (.004, .605, .9), (.018, .59, 1), (.022, .45, .96), (.022, .25, .95), (.022, .003, .95)], "c4a07c", 48, deform=edge, caps=False)

    def pebble(r, a, long, wide, tones, seed, along=True):
        rock(m, (r*cos(a), .024, r*sin(a)), (long, .02, wide), seed, spin(Y, -a if along else -a+pi/2), triangles=54, tones=(tones, tones), moss=0, rough=.03)
    seed = 620
    dark, pale, warm, blue = "7d7f86", "efe6d3", "cf8e62", "8fa3ab"
    for i in range(9):
        a = i*GOLDEN
        r = .021*sqrt(i)*1.55
        pebble(r, a, .033, .03, "e0a546", seed+i)
    for k in range(8):
        a = k*tau/8
        # Each petal: a dark outline round pale pebbles.
        for j, (r, w) in enumerate(((.15, .026), (.215, .038), (.29, .045), (.36, .036))):
            for s in ((-1, 1) if j else (0,)):
                pebble(r, a+s*w*.62/r, .036, w*.68 if j else .03, pale, seed+20+k*9+j*2+(s > 0))
        for s in (-1, 1):
            for r, off in ((.17, .055), (.245, .088), (.325, .092), (.4, .06)):
                pebble(r, a+s*off/r, .036, .016, warm, seed+100+k*8+int(r*50)+s)
        pebble(.43, a, .017, .033, warm, seed+190+k)
        pebble(.36, a+pi/8, .044, .03, blue, seed+210+k)
        pebble(.265, a+pi/8, .022, .014, blue, seed+220+k)
    for i in range(38):
        pebble(.5, i*tau/38, .021, .036, dark, seed+230+i, True)
    for i in range(30):
        pebble(.553, (i+.5)*tau/30, .026, .05, pale if i % 3 else "d8c6a9", seed+270+i)
    save(m, "pebble_mosaic")


SPOUT = (0, .5, .1)


def frog_spout():
    m = Relief()
    # A glazed bowl on the ground, a stone behind it, and a frog on the stone.
    m.profile((0, 0, .17), [(-.04, .25, .6), (.0, .28, .85), (.07, .345, .97), (.13, .385, 1), (.155, .39, 1.1), (.163, .375, 1.12), (.15, .35, .9), (.08, .29, .62), (.05, .2, .55), (.05, .004, .55)], CLAY, 44, caps=False)
    collar(m, (0, .1, .17), .372, .016, "e9c48a", n=44)
    stone(m, (0, .14, -.21), (.22, .19, .17), 640, 420, moss=.45, square=.35)
    for i in range(9):
        a = i*tau/9+.3
        s = .05+.016*sin(4*i)
        x, z = .43*cos(a), .17+.43*sin(a)
        if z > -.12:
            rock(m, (x, .02, z), (s*1.2, s*.75, s), 650+i, spin(Y, a), triangles=80, moss=.2)
    skin, belly = "7f9f5a", "e6dca8"
    y, z = .31, -.17
    # One body with the head in it, so that nothing looks stuck on.
    def form(p, a, row, tint):
        front = smooth(.02, .1, p[2]-(-.17))*smooth(.5, .36, p[1])
        return (p[0]*1.06, p[1], p[2]), mix(tint, paint(belly), .85*front)
    m.sweep([((0, y-.0, z-.09), .01, .7), ((0, y+.02, z-.08), .07, .85), ((0, y+.06, z-.045), .115, .95), ((0, y+.12, z+.0), .122, 1), ((0, y+.165, z+.05), .115, 1.03), ((0, y+.185, z+.11), .1, 1.05), ((0, y+.188, z+.16), .07, 1.05), ((0, y+.187, z+.185), .035, 1), ((0, y+.186, z+.192), .004, 1)],
            skin, 30, X, deform=form, soften=True)
    for s in (-1, 1):
        ball(m, (.066*s, y+.272, z+.075), (.042, .044, .04), skin, 20)
        ball(m, (.07*s, y+.278, z+.095), (.03, .031, .026), "f4e9b8", 18)
        ball(m, (.073*s, y+.279, z+.113), (.0165, .02, .011), "3a2c2a", 14)
        ball(m, (.067*s, y+.289, z+.122), (.0055, .006, .004), "fffaf0", 8)
        # Folded hind leg, and an arm that leans on the stone.
        m.sweep([((.075*s, y+.07, z-.05), .045, .9), ((.155*s, y+.085, z+.0), .05, 1), ((.17*s, y+.04, z+.045), .036, 1), ((.135*s, y+.012, z-.02), .026, .95)], skin, 14, Y, soften=True)
        ball(m, (.155*s, y+.002, z+.03), (.04, .014, .055), "8fae66", 16)
        m.sweep([((.085*s, y+.11, z+.075), .032, .95), ((.105*s, y+.06, z+.12), .025, 1), ((.09*s, y+.01, z+.13), .02, 1)], skin, 12, X, soften=True)
        for k in (-1, 0, 1):
            m.sweep([((.09*s, y+.008, z+.125), .012, 1), ((.09*s+.022*k, y+.0, z+.16), .0105, 1), ((.09*s+.03*k, y-.004, z+.178), .013, 1.05)], "8fae66", 8, Y, soften=True)
        ball(m, (.052*s, y+.19, z+.165), (.02, .012, .01), "dba07c", 12)
    # Pursed lips.
    collar(m, (0, y+.187, z+.188), .029, .014, "93ad66", Z, 18)
    m.profile((0, y+.187, z+.1925), [(0, .016, .7), (.001, .002, .7)], "4c3a30", 12, Z)
    for i in range(9):
        a = i*GOLDEN
        root = (-.33, .02, -.12)
        plume(m, root, add(root, (.13*cos(a), .2+.06*sin(3*i), .11*sin(a))), .026, LEAF[i % 3], distant=True)
    for i in range(8):
        a = i*GOLDEN
        root = (.29, .02, -.17)
        plume(m, root, add(root, (.1*cos(a), .25+.05*sin(3*i), .09*sin(a))), .017, LEAF[(i+1) % 3], distant=True)
    for i in range(3):
        bloom(m, (.27+.06*i, .27-.03*i, -.13+.03*(i % 2)), (.3, .8, 1), .036, "e3b34b")
    grass(m, ((-.42, .3), (.43, .25)), .14)
    save(m, "frog_spout")

    # Still water in the bowl, with a ring where the jet comes down.
    m = Relief()
    m.profile((0, .12, .17), [(-.01, .336, .9), (.0, .338, 1.12), (.002, .325, 1.06), (.002, .25, 1), (.003, .13, .97), (.002, .003, 1)], WATER, 44, caps=False)
    m.mark("sheltered")
    save(m, "frog_spout_water")
    # The jet leaves the mouth at the origin.
    m = Relief()
    path = []
    for i in range(15):
        t = i/14
        path.append(((0, .085*t*2.2-.545*t*t*1.02, .2*t), .0125*(1-.25*t)+.004*sin(6*t), 1.0+.12*sin(9*t)))
    m.sweep(path, "d3ebee", 10, X)
    save(m, "frog_spout_jet")


def wishing_well():
    m = Relief()
    r = .5
    for row in range(4):
        count = 13
        y = .075+.135*row
        for i in range(count):
            a = (i+.5*(row % 2))*tau/count
            rock(m, (r*cos(a), y, r*sin(a)), (.095, .078, .124*(1+.06*sin(5*i+row))), 700+row*20+i, spin(Y, -a), triangles=110, moss=.45*(row == 0)+.12, square=.7, rough=.06)
    for i in range(11):
        a = i*tau/11+.1
        rock(m, (r*cos(a), .61, r*sin(a)), (.135, .042, .15), 790+i, spin(Y, -a), triangles=130, moss=.2*(i % 3 == 0), square=.75, rough=.045, tones=("d8c3a0", "e2d0b0"))
    # It is dark down there, with a glint of water.
    m.profile(O, [(.58, .425, .9), (.4, .425, .75), (.2, .425, .55)], "6b625e", 32, caps=False)
    m.profile(O, [(.2, .44, .6), (.201, .3, .75), (.201, .12, .9), (.201, .003, 1)], "4a7d86", 32, caps=False)
    # Posts, windlass and roof.
    for s in (-1, 1):
        board(m, .5*s, 1.19, .1, 1.14, -.05, .05, OAK, .3+.3*s, "upright")
        beam(m, (.5*s, 1.2, 0), (.5*s, 1.555, .27), .06, .05, DARK, 0, None, X)
        beam(m, (.5*s, 1.2, 0), (.5*s, 1.555, -.27), .06, .05, DARK, 0, None, X)
    first = len(m.points)
    m.profile((0, 1.08, 0), [(-.5, .05, .8), (-.44, .06, 1), (.44, .06, 1), (.5, .05, .8)], HONEY, 16, X, ref=Y)
    m.mark("board", first, .5)
    m.cord([(.5, 1.08, 0), (.6, 1.08, 0)], .02, "55555c", 9, Y)
    m.sweep([((.6, 1.08, 0), .017, 1), ((.61, 1.0, .06), .017, 1), ((.62, .97, .085), .017, 1), ((.7, .97, .085), .021, 1.1), ((.72, .97, .085), .018, 1)], "55555c", 9, Z, soften=True)
    for k in range(9):
        collar(m, (-.075+.019*k, 1.08, 0), .073, .019, ROPE, X, 14)
    # The bucket has just come up.
    m.sweep([((.02, 1.03, .068), .011, .9), ((.02, .92, .07), .011, 1), ((.02, .86, .07), .011, 1)], ROPE, 7, X)
    at = (.02, .6, .07)
    m.profile(at, [(0, .075, .65), (.01, .085, .85), (.07, .097, .97), (.15, .112, 1), (.158, .108, 1.08), (.152, .097, .75), (.11, .09, .6), (.108, .004, .8)], OAK, 24, caps=False)
    for y, q in ((.035, .094), (.12, .11)):
        collar(m, add(at, (0, y, 0)), q, .018, "6b6a6e", n=24)
    m.sweep([(add(at, (.105*cos(pi*k/10), .15+.12*sin(pi*k/10), 0)), .0085, 1) for k in range(11)], "55555c", 7, Z)
    for side in (-1, 1):
        # Clay tiles in overlapping rows.
        slope = unit((0, -.62, .78*side))
        for row in range(4):
            for i in range(8):
                x = -.63+.18*i+.09*(row % 2)-(.045 if row % 2 else 0)
                top = add((x, 1.79, 0), mul(slope, .14*row+.0))
                up = unit((0, .78, .62*side))
                part = Relief()
                w = .1
                shape = [(-w, .02), (w, .02), (w, -.13), (w*.72, -.168), (w*.3, -.187), (-w*.3, -.187), (-w*.72, -.168), (-w, -.13)]
                part.slab(shape[::-1], -.012, .014, (CLAY, "d1805a", "b8623f", CLAY)[(i*5+row*3) % 4], .006, closed=True)
                across = (side, 0, 0)
                base = add(top, mul(up, .012+.011*row))
                tilt = unit(add(mul(slope, -1), mul(up, -.07)))
                put(m, part, base, lambda p, across=across, tilt=tilt: add(mul(across, p[0]), mul(tilt, p[1]), mul(cross(across, tilt), p[2])))
        for x in (-.62, .62):
            beam(m, (x, 1.8, 0), add((x, 1.8, 0), mul(slope, .66)), .05, .035, DARK, 0, None, unit((0, .78, .62*side)))
    m.sweep([((-.73, 1.825, 0), .03, .8), ((-.72, 1.825, 0), .046, 1), ((.72, 1.825, 0), .046, 1), ((.73, 1.825, 0), .03, .8)], "b8623f", 12, Y)
    ball(m, (0, 1.89, 0), (.045, .05, .045), TEAL, 18)
    # Three coins somebody left on the rim, and flowers at the foot.
    for k, (x, z) in enumerate(((.3, .39), (.35, .37), (.32, .42))):
        m.profile((x, .652+.006*k, z), [(0, .024, .8), (.003, .027, 1), (.007, .027, 1.08), (.009, .022, 1.12), (.009, .002, 1.1)], GOLD, 14)
    for i in range(16):
        a = 2.1+.07*i
        root = (.57*cos(a), .02+.034*i, .57*sin(a))
        plume(m, root, add(root, (.08*cos(a+(-1)**i), .05, .08*sin(a+(-1)**i))), .034, ("55764a", "6b8a55", "7f9c62")[i % 3], normal=(cos(a), .3, sin(a)), distant=True)
    for i, (x, z) in enumerate(((.5, .47), (.58, .38), (.43, .55), (-.42, .56))):
        m.cord([(x, -.02, z), (x+.01, .17+.03*(i % 2), z)], .006, LEAF[0], 5)
        bloom(m, (x+.01, .18+.03*(i % 2), z), (.2, .7, 1), .046, ("eec0b4", CREAM)[i % 2])
        tuft(m, (x, 0, z), .09, .09, 6, .022, start=i)
    grass(m, ((-.6, .25), (.62, -.2), (-.45, -.5), (.2, .66)), .19)
    save(m, "wishing_well")


# --- Yard art ------------------------------------------------------------------------------

def mouse_door():
    m = Relief()
    r, mid = .17, .2
    # Field stones around a round door.
    for i in range(13):
        a = i*tau/13+pi/2
        y = mid+(r+.045)*sin(a)
        if y > .005:
            rock(m, ((r+.045)*cos(a), y, -.02), (.044, .053, .07), 820+i, spin(Z, a), triangles=100, moss=.35*(sin(a) > .4), square=.6, rough=.06)
    circle = [(r*1.03*cos(i*tau/36), mid+r*1.03*sin(i*tau/36)) for i in range(36)]
    m.slab(circle, -.08, -.02, DARK, .006, closed=True)
    for i in range(-2, 3):
        x = .068*i
        tall = sqrt((r*.98)**2-(abs(x)+.03)**2)
        m.block(x, mid, .063, 2*tall, -.092, -.07, ("7a4a33", "6b3f2c")[i % 2], .006, closed=True)
    # Five boards, cut to a circle.
    tones = (TEAL, "3b7f78", TEAL, "448a80", "35766f")
    for i in range(5):
        x0, x1 = -r+.004+i*r*.4, -r+(i+1)*r*.4-.004
        x0, x1 = max(x0, -r*.985), min(x1, r*.985)
        top = [(x0+(x1-x0)*k/5, sqrt(max(.0001, r*r*.99-(x0+(x1-x0)*k/5)**2))) for k in range(6)]
        outline = [(x, mid-y) for x, y in top]+[(x, mid+y) for x, y in top[::-1]]
        m.slab(outline, -.03, .012, tones[i], .005, closed=True)
    for y in (mid-.1, mid+.1):
        m.block(-.035, y, .165, .026, .008, .022, BRASS, .008, closed=True)
        ball(m, (-.12, y, .022), (.013, .013, .008), BRASS, 12)
        ball(m, (.032, y, .024), (.007, .007, .005), DARK, 10)
    ball(m, (.095, mid-.005, .035), (.017, .017, .017), BRASS, 16)
    m.cord([(.095, mid-.005, .008), (.095, mid-.005, .03)], .007, BRASS, 8)
    # A window no bigger than a pea, a mat and a scrap of a letter box.
    m.profile((0, mid+.015, .012), [(0, .035, .8), (.012, .037, 1), (.014, .026, 1.05), (.006, .024, .7)], HONEY, 20, Z, caps=False)
    m.profile((0, mid+.015, .017), [(0, .025, 1.1), (.002, .002, 1.2)], "f2c568", 18, Z)
    m.cord([(-.024, mid+.015, .024), (.024, mid+.015, .024)], .0035, HONEY, 6, Y)
    m.cord([(0, mid-.009, .024), (0, mid+.039, .024)], .0035, HONEY, 6, X)
    stone(m, (0, .008, .11), (.13, .02, .06), 850, 200, square=.5, rough=.05)
    flat(m, .03)
    m.block(0, -.105, .13, .06, 0, .009, "b9695a", .008, closed=True)
    m.block(0, -.105, .11, .008, .008, .012, CREAM, .002)
    m.plane()
    # A lamp made of a seed head, mushrooms and a doorstep daisy.
    m.sweep([((.2, .33, .02), .007, .9), ((.22, .36, .05), .007, 1), ((.225, .35, .085), .006, 1)], "55555c", 7, X, soften=True)
    ball(m, (.225, .322, .087), (.02, .025, .02), "f2c568", 14)
    ball(m, (.225, .345, .087), (.016, .009, .016), DARK, 12)
    for x, z, s in ((-.22, .07, 1), (-.265, .04, .7)):
        m.sweep([((x, -.02, z), .016*s, .75), ((x, .05*s, z), .012*s, .95), ((x, .07*s, z), .012*s, .9)], "ead9b4", 9, X)
        m.profile((x, .064*s, z), [(0, .014*s, .7), (.001, .04*s, .82), (.009*s, .041*s, 1), (.026*s, .028*s, 1.06), (.034*s, .002, 1.1)], BRICK, 16)
    m.cord([(.23, -.01, .09), (.235, .09, .1)], .0045, LEAF[0], 5)
    bloom(m, (.235, .095, .105), (0, .7, 1), .034, CREAM)
    moss(m, (0, mid+.225, -.02), .1, 10, .032)
    grass(m, ((-.2, .02), (.28, .03), (.17, .14)), .11)
    save(m, "mouse_door")


def clay_snail():
    m = Relief()
    body = "d9a06f"
    stone(m, (0, .0, 0), (.26, .05, .16), 860, 300, moss=.3, square=.4)
    # The body faces +Z, the shell sits on its back.
    path = [((0, .055, -.21), .008, .85), ((0, .06, -.17), .03, .95), ((0, .068, -.08), .055, 1), ((0, .07, .03), .062, 1), ((0, .085, .12), .058, 1.03), ((0, .135, .175), .05, 1.05), ((0, .2, .19), .05, 1.07), ((0, .235, .2), .045, 1.08), ((0, .262, .205), .024, 1.05), ((0, .27, .206), .003, 1)]
    m.sweep(path, body, 22, X, soften=True)
    for s in (-1, 1):
        m.sweep([((.02*s, .25, .2), .012, .95), ((.034*s, .3, .215), .009, 1), ((.042*s, .335, .222), .0085, 1)], body, 9, X, soften=True)
        ball(m, (.043*s, .345, .224), (.017, .018, .017), "f6efdd", 14)
        ball(m, (.045*s, .347, .237), (.009, .01, .006), "3a2c2a", 10)
        ball(m, (.03*s, .195, .234), (.011, .008, .006), "dd8a68", 10)
    m.sweep([((.024*k/5, .1775+.0095*(k/5)**2, .241-.004*(k/5)**2), .0032, 1) for k in range(-5, 6)], "7c4630", 6, Z)
    # The shell is one tube that winds in from both sides, glazed and painted with a cream line.
    def tube(side):
        rows = []
        for i in range(61):
            t = i/60
            a = -.9-t*tau*2.15
            out = .125*(1-t)**.85+.004
            tube_r = .07*(1-t)**.75+.01
            rows.append(((side*(.012+.055*t), .2+out*sin(a), -.055+out*cos(a)), tube_r, .94+.12*t))
        return rows
    for side in (-1, 1):
        rows = tube(side)
        def glaze(p, a, row, tint):
            stripe = .5+.5*sin(row*1.15)
            return p, mix(tint, paint("efe0c2"), .85*smooth(.62, .8, stripe)*(row > 2))
        m.sweep(rows, TEAL, 16, X, deform=glaze)
        bead = [(add(c, (side*(r+.001), 0, 0)), .007*(1-.5*i/60)+.001, 1) for i, (c, r, _) in enumerate(rows[4:])]
        m.sweep(bead, GOLD, 6, X)
        ball(m, add(rows[-1][0], (side*.008, 0, 0)), (.014, .016, .016), GOLD, 12)
    moss(m, (-.18, .03, -.08), .08, 8, .03)
    grass(m, ((.24, -.09), (-.22, .1)), .13)
    save(m, "clay_snail")


BELL_BAR = 1.23
BELLS = ((-.24, .0, .105, .095), (-.075, .0, .2, .075), (.09, .0, .13, .085), (.24, .0, .235, .062))


def wind_bells():
    m = Relief()
    first = len(m.points)
    m.sweep([((-.42, -.05, 0), .045, .62), ((-.42, .04, 0), .047, .9), ((-.41, .6, 0), .04, 1), ((-.395, 1.15, 0), .034, 1.02), ((-.39, 1.4, 0), .03, 1)], OAK, 12, X)
    m.mark("upright", first, .2)
    # A branch that still has a little life in it.
    m.sweep([((-.43, BELL_BAR+.02, 0), .02, .8), ((-.38, BELL_BAR+.02, 0), .028, 1), ((-.1, BELL_BAR+.028, .01), .024, 1), ((.16, BELL_BAR+.02, -.008), .02, .98), ((.35, BELL_BAR+.045, 0), .015, 1), ((.42, BELL_BAR+.075, 0), .008, 1)], BARK, 11, Y)
    m.sweep([((.2, BELL_BAR+.02, -.005), .011, .9), ((.27, BELL_BAR+.09, .02), .008, 1), ((.3, BELL_BAR+.15, .025), .005, 1)], BARK, 7, X)
    for k in range(4):
        collar(m, (-.395, BELL_BAR-.03+.024*k, 0), .05, .023, ROPE, unit((.1*(-1)**k, 1, 0)), 12)
    for x, y, dx in ((.3, .15, .06), (.3, .13, -.05), (.41, .075, .07), (.36, .05, .02), (.28, .095, .06)):
        root = (x, BELL_BAR+y, .015)
        plume(m, root, add(root, (dx, .055, .03)), .023, LEAF[1 if dx > 0 else 2], normal=Z)
    for x, _, _, _ in BELLS:
        for k in (-1, 0, 1):
            collar(m, (x, BELL_BAR+.022, .008*k), .031, .008, WILLOW, unit((1, 0, .1*k)), 10)
    # A wren in clay keeps watch on the post.
    ball(m, (-.39, 1.45, 0), (.042, .043, .058), "b9695a", 18)
    ball(m, (-.39, 1.492, .036), (.031, .03, .031), "b9695a", 16)
    m.sweep([((-.39, 1.46, -.04), .016, 1), ((-.39, 1.5, -.075), .015, 1), ((-.39, 1.535, -.088), .009, 1)], "a45847", 8, X, soften=True)
    m.sweep([((-.39, 1.489, .062), .009, 1), ((-.39, 1.487, .086), .002, 1)], GOLD, 8, X)
    for s in (-1, 1):
        ball(m, (-.39+.0255*s, 1.498, .052), (.0055, .006, .005), "2f2527", 8)
    for a in range(4):
        rock(m, (-.42+.09*cos(a*1.6+.4), .01, .09*sin(a*1.6+.4)), (.06, .045, .055), 870+a, spin(Y, a), triangles=80, moss=.3)
    grass(m, ((-.52, .08), (-.33, .1), (-.43, -.13)), .17)
    save(m, "wind_bells")
    colors = (("cf7a50", "e9c48a"), ("2f706b", "e9c48a"), ("e0a546", "8a5a3a"), ("8fa3ab", "f1e6cd"))
    for k, (_, _, drop, r) in enumerate(BELLS):
        # Each bell hangs from the origin on its own cord.
        m = Relief()
        color, band = colors[k]
        m.sweep([((0, .01, 0), .005, .9), ((0, -drop, 0), .005, 1)], ROPE, 6, X)
        ball(m, (0, -drop+.008, 0), (.012, .012, .012), band, 12)
        m.profile((0, -drop, 0), [(0, .003, 1.08), (-.004, r*.22, 1.08), (-.02, r*.42, 1.05), (-.05, r*.6, 1), (-.09, r*.72, .98), (-.105, r*.755, .98), (-.112, r*.77, 1.02), (-.13, r*.81, 1.02), (-.136, r*.83, .97), (-.155, r*.95, .98), (-.166, r, 1.05), (-.168, r*.95, .8), (-.15, r*.8, .5), (-.06, r*.4, .35)][::-1], color, 26, deform=lambda p, a, row, tint, band=band: (p, mix(tint, paint(band), .85 if row in (6, 7) else 0)), caps=False)
        m.cord([(0, -drop-.05, 0), (0, -drop-.17, 0)], .004, ROPE, 5, X)
        ball(m, (0, -drop-.178, 0), (.017, .018, .017), "8a5a3a", 14)
        m.cord([(0, -drop-.19, 0), (0, -drop-.24, 0)], .003, ROPE, 5, X)
        plume(m, (0, -drop-.235, 0), (.006, -drop-.325, 0), .017, (LEAF[1], "d98a3c", LEAF[2], "c6794a")[k], normal=Z)
        save(m, "wind_bell_%d" % k)


def cone_owl():
    m = Relief()
    first = len(m.points)
    m.profile(O, [(-.05, .065, .62), (.03, .07, .9), (.35, .058, .97), (.66, .056, 1)], BARK, 14, caps=False)
    m.mark("log_bark", first)
    sawn(m, (0, .658, 0), .058, 3, Y)
    # The cone sits in a nest of moss, not on its tip.
    moss(m, (0, .665, 0), .075, 16, .03)
    # A big cone for the body, a round one for the head, two for wings and two for the tail.
    pinecone(m, (0, .825, -.005), .175, 0, 0, 58, 1.35)
    pinecone(m, (0, 1.075, .012), .108, 0, 0, 46, 1.75, True)
    for s in (-1, 1):
        pinecone(m, (.125*s, .845, .0), .12, .22, 0 if s < 0 else pi, 34, .85)
        pinecone(m, (.04*s, .735, -.12), .095, 2.5, pi*1.5, 26, .7)
        # Acorn cups for eyes, with a dark acorn bead in each.
        at, way = (.054*s, 1.098, .112), unit((.22*s, .05, 1))
        m.profile(at, [(-.02, .02, .7), (.0, .044, .9), (.014, .049, 1), (.02, .045, 1.08), (.016, .037, .9), (.006, .03, .7), (.004, .003, .75)], "c08d52", 24, way, caps=False)
        for k in range(14):
            a = k*tau/14
            u = unit(cross(Y, way))
            v = cross(way, u)
            ball(m, add(at, mul(way, .004), mul(u, .047*cos(a)), mul(v, .047*sin(a))), (.0095, .0095, .0095), "a8743f", 0)
        m.profile(add(at, mul(way, .006)), [(0, .033, .95), (.004, .03, 1.05), (.005, .003, 1.1)], "f3d99a", 20, way)
        ball(m, add(at, mul(way, .012)), (.02, .021, .013), "2f2527", 16)
        ball(m, add(at, mul(way, .024), (-.006, .008, 0)), (.0055, .006, .004), "fffaf0", 8)
        # Ear tufts of dry grass, and toes on the post.
        for k in range(4):
            root = (.055*s, 1.15, .02)
            plume(m, root, add(root, ((.045+.012*k)*s, .075-.014*k, .012*k)), .0115, ("c9974f", "8a5a3a")[k % 2], normal=Z, thickness=.3)
        for k in (-1, 0, 1):
            m.sweep([((.036*s+.014*k, .672, .04), .0095, .95), ((.036*s+.018*k, .668, .068), .009, 1), ((.036*s+.018*k, .65, .078), .004, .9)], "d99a45", 8, X, soften=True)
    m.sweep([((0, 1.078, .112), .017, 1), ((0, 1.063, .137), .013, 1.05), ((0, 1.04, .142), .002, 1)], "e0a546", 10, X, soften=True)
    # Lighter breast: a fan of small scales.
    for row in range(4):
        for k in range(-2+(row > 1), 3-(row > 1)):
            x = .036*k+.018*(row % 2)
            y = .93-.045*row
            z = .078+.012*sin(pi*(row+.5)/4)*3-.9*x*x*3
            plume(m, (x, y+.03, z-.012), (x, y-.018, z+.016), .02, ("e4bd84", "d9ab6d")[(row+k) % 2], normal=Z, thickness=.35, distant=True)
    for i in range(7):
        a = 2.4+.35*i
        root = (.06*cos(a), .06+.075*i, .06*sin(a))
        plume(m, root, add(root, (.06*cos(a+.6), .045, .06*sin(a+.6))), .024, ("55764a", "6b8a55")[i % 2], normal=(cos(a), .2, sin(a)), distant=True)
    grass(m, ((-.1, .09), (.12, .03), (0, -.13)), .16)
    save(m, "cone_owl")


# --- Home comforts -------------------------------------------------------------------------

DRY_RAILS = ((.93, .0), (.6, .17))


def drying_rack():
    m = Relief()
    for s in (-1, 1):
        x = .5*s
        for z in (-1, 1):
            beam(m, (x, -.02, .27*z), (x, 1.04, -.035*z), .05, .035, OAK, .2+.2*z, "upright" if z > 0 else None, X)
        m.cord([(x+.03*s, .3, -.2), (x+.03*s, .3, .2)], .016, DARK, 9, X)
        for k in (-1, 0, 1):
            collar(m, (x, .955+.0, .0), .052+.003*k, .016, ROPE, unit((.3*k, 1, .25*k)), 14)
        ball(m, (x+.02*s, 1.065, 0), (.03, .03, .03), HONEY, 14)
    # The top rail, and lower rails on both sides.
    for y, z in ((1.0, 0), (.62, .135), (.62, -.135)):
        first = len(m.points)
        m.profile((0, y, z), [(-.58, .014, .8), (-.57, .019, 1), (.57, .019, 1), (.58, .014, .8)], HONEY, 10, X, ref=Y)
        m.mark("board", first, y)
    # A shallow willow tray at the bottom catches what falls.
    for row in range(3):
        n = 44
        weaver(m, [((.36+.012*row)*cos(i*tau/n), .235+.024*row, (.15+.01*row)*sin(i*tau/n)) for i in range(n)], .014, (WILLOW, "c49c58", WILLOW_DARK)[row], row, .005, n=6,
               way=lambda p: unit((p[0], .0001, p[2]*2)), closed=True)
    def oval_dish(p, a, row, tint):
        return (p[0], p[1], p[2]*.42), tint
    m.profile(O, [(.215, .3, .7), (.22, .35, .85), (.232, .352, .95), (.232, .003, 1)], "c49c58", 36, deform=oval_dish, caps=False)
    for s in (-1, 1):
        m.cord([(.52*s, .25, -.05), (.34*s, .245, -.05)], .012, WILLOW_DARK, 7, Y)
        m.cord([(.52*s, .25, .05), (.34*s, .245, .05)], .012, WILLOW_DARK, 7, Y)
    for i in range(14):
        a = i*GOLDEN
        q = .28*sqrt((i+.5)/14)
        plume(m, (q*cos(a), .238, q*.4*sin(a)), (q*cos(a)+.04*cos(3*i), .243, q*.4*sin(a)+.03*sin(3*i)), .013, ("8aa35c", "a9a35f", "6f8a55")[i % 3], normal=Y, distant=True)
    save(m, "drying_rack")


def log_basket():
    m = Relief()
    wide, deep = .3, .22

    def edge(i, n, grow, y):
        a = i*tau/n
        return ((wide+grow)*cos(a), y, (deep+grow)*sin(a))
    n = 30
    for row in range(9):
        weaver(m, [edge(i, n, -.045+.006*row, .035+.032*row) for i in range(n)], .021, SAGE if row == 6 else (WILLOW, "c49c58", WILLOW_DARK)[row % 3], row, .008, n=6,
               way=lambda p: unit((p[0], .0001, p[2]*1.4)), closed=True)
    for i in range(n//2):
        p, q = edge(2*i, n, -.045, .02), edge(2*i, n, .008, .33)
        m.cord([p, q], .011, WILLOW_DARK, 6, X)
    for strand in range(2):
        hoop(m, [(add(edge(i, 60, .012+.011*cos(i*pi/3+strand*pi), .335), (0, .012*sin(i*pi/3+strand*pi), 0)), .016, .95+.1*(i % 2)) for i in range(60)], WILLOW if strand else "c49c58", 7)
    def squash(p, a, row, tint):
        return (p[0], p[1], p[2]*deep/wide), tint
    m.profile(O, [(.015, .25, .5), (.02, .262, .6), (.15, .275, .5), (.26, .285, .45), (.262, .003, .4)], WILLOW_DARK, 32, deform=squash, caps=False)
    # A big bent handle.
    for strand in range(3):
        m.sweep([(add((.3*cos(pi*k/24), .32+.36*sin(pi*k/24), 0), (.011*cos(k*.9+strand*2.1)*cos(pi*k/24), .011*cos(k*.9+strand*2.1)*sin(pi*k/24), .011*sin(k*.9+strand*2.1))), .012, .95+.08*(k % 2)) for k in range(25)],
                (WILLOW, WILLOW_DARK, "c49c58")[strand], 6, Z)
    # Split logs stacked across it.
    logs = ((-.13, .415, .062, .1), (.02, .42, .07, -.06), (.155, .415, .058, .05), (-.06, .52, .06, -.09), (.085, .525, .064, .08))
    for i, (x, y, r, turn) in enumerate(logs):
        part = Relief()
        bark = len(part.points)
        half = .27+.02*sin(3*i)
        part.profile(O, [(-half, r*.985, .72), (-half+.02, r, .95), (0, r*1.03, .9), (half-.02, r, .95), (half, r*.985, 1)], (BARK, "9a6a45")[i % 2], 16, Z, caps=False,
                     deform=lambda p, a, row, tint, i=i: ((p[0]*(1+.05*sin(3*a+i)*(row in (1, 2, 3))), p[1]*(1+.05*sin(3*a+i)*(row in (1, 2, 3))), p[2]), mul(tint, 1+.07*sin(5*a+row))))
        part.mark("log_bark", bark)
        sawn(part, (0, 0, half), r*.98, i, Z, "e0b174")
        sawn(part, (0, 0, -half), r*.98, i+2, mul(Z, -1), "e0b174")
        put(m, part, (x, y, 0), spin(Y, turn))
    pinecone(m, (.22, .43, .13), .055, 1.1, .8, 28, 1.2)
    pinecone(m, (-.2, .42, .135), .05, .9, 2.4, 28, 1.2)
    save(m, "log_basket")


def tea_dresser():
    m = Relief()
    half, deep = .56, .21
    # Cupboard below, open shelves above.
    for s in (-1, 1):
        board(m, half*s, .37, .06, .74, -deep, deep, OAK, .3+.3*s, "upright")
        board(m, half*s, 1.17, .055, .86, -deep, .03, OAK, .7+.2*s, "upright")
    for i in range(6):
        board(m, -.45+.18*i, .82, .186, 1.52, -deep+.0, -deep+.025, ("a9643f", "b36c45")[i % 2], .13*i, "upright")
    board(m, 0, .06, 1.1, .09, -deep, deep-.02, DARK, .5)
    board(m, 0, .755, 1.24, .05, -deep-.01, deep+.035, HONEY, .2)
    for i, x in enumerate((-.27, .27)):
        board(m, x, .36, .5, .5, .17, .2, "4a8a80", .4+i, "upright")
        board(m, x, .36, .36, .36, .19, .212, "5a9a8e", .8+i, "upright")
        board(m, x, .68, .5, .1, .17, .205, HONEY, .1+i)
        ball(m, (x, .68, .218), (.02, .02, .018), BRASS, 14)
        ball(m, (x+(.2 if i == 0 else -.2), .4, .213), (.018, .018, .018), BRASS, 14)
        flat_y = .36
        for a in range(5):
            b = a*tau/5+pi/2
            m.plane()
            sprig(m, x+.06*cos(b), flat_y+.06*sin(b), .21, b, .055, .038, CREAM, .02)
        ball(m, (x, flat_y, .222), (.024, .024, .014), GOLD, 14)
    for y in (1.06, 1.35):
        board(m, 0, y, 1.08, .035, -deep, .03, HONEY, y)
        m.cord([(-.53, y+.055, .02), (.53, y+.055, .02)], .009, DARK, 7, Y)
    board(m, 0, 1.6, 1.26, .055, -deep-.01, .06, HONEY, .9)
    # A carved crest.
    crest = [(-.5, 1.625), (.5, 1.625), (.44, 1.68), (.27, 1.69), (.13, 1.755), (0, 1.775), (-.13, 1.755), (-.27, 1.69), (-.44, 1.68)]
    m.slab(crest, -.1, -.06, OAK, .008, closed=True)
    bloom(m, (0, 1.7, -.058), Z, .045, CREAM)

    def plate(x, y, r, color, rim):
        part = Relief()
        part.profile(O, [(0, r*.6, .7), (.004, r*.7, .9), (.012, r*.97, 1), (.016, r, 1.08), (.018, r*.95, 1.1), (.013, r*.72, .95), (.01, r*.62, 1), (.01, .002, 1.04)], color, 30, Z, caps=False,
                     deform=lambda p, a, row, tint: (p, mix(tint, paint(rim), .9 if row in (3, 4) else 0)))
        put(m, part, (x, y+r*.98, -deep+.055), spin(X, -.17))
    for i, x in enumerate((-.4, -.13, .14, .41)):
        plate(x, 1.075, .107, ("f1e6cd", "a9bfa0", "f1e6cd", "e2b7a0")[i], (TEAL, "f1e6cd", BRICK, "f1e6cd")[i])
    for i, x in enumerate((-.42, .43)):
        plate(x, 1.367, .092, ("e2b7a0", "a9bfa0")[i], "f1e6cd")
    # Cups on the shelves, and hanging under them.
    for i, x in enumerate((-.24, -.11, .2, .31)):
        cup(m, (x, 1.368, -.05), .044, ("e2b7a0", CREAM, "a9bfa0", "e9c48a")[i], False, .5)
    for shelf, y in enumerate((1.04, 1.33)):
        for i, x in enumerate((-.36, -.12, .12, .36)):
            part = Relief()
            cup(part, O, .038, ("8fb0c4", "f1e6cd", "e2b7a0", "a9bfa0")[(i+shelf) % 4], False, 0)
            m.cord([(x, y, -.03), (x, y-.022, -.03)], .005, BRASS, 6, X)
            put(m, part, (x-.0, y-.07, -.03), lambda p: (-(p[1]-.03), p[0]-.0, p[2]))
    # Teapot, honey and a vase of leaves on the counter.
    at = (-.3, .78, .04)
    m.profile(at, [(0, .05, .7), (.012, .066, .9), (.055, .092, 1), (.095, .086, 1.04), (.125, .058, 1), (.135, .058, 1), (.152, .036, 1.06), (.158, .011, .9), (.17, .015, 1.05), (.18, .002, 1.1)], "e9c48a", 26)
    m.sweep([(add(at, (.075, .055, 0)), .022, .9), (add(at, (.12, .08, 0)), .015, 1), (add(at, (.147, .128, 0)), .011, 1.08), (add(at, (.16, .134, 0)), .011, .8)], "e9c48a", 11, Z, soften=True)
    m.sweep([(add(at, (-.072-.06*sin(k*pi/6), .108-.013*k, 0)), .009, 1) for k in range(7)], WILLOW_DARK, 7, Z, soften=True)
    bloom(m, add(at, (0, .068, .09)), (0, .1, 1), .03, BRICK)
    at = (.33, .78, .02)
    m.profile(at, [(0, .045, .7), (.01, .055, .92), (.06, .062, 1), (.1, .05, 1.02), (.125, .034, 1), (.15, .04, 1.08), (.152, .034, .7)], TEAL, 22)
    for i in range(9):
        a = i*GOLDEN
        tip = add(at, (.1*cos(a), .3-.02*(i % 4), .07*sin(a)))
        m.cord([add(at, (0, .14, 0)), tip], .004, LEAF[0], 5)
        for q in (.55, .8, 1):
            p = add(at, (.1*q*cos(a), .14+(.16-.02*(i % 4))*q, .07*q*sin(a)))
            plume(m, p, add(p, (.045*cos(a+q*5), .025, .045*sin(a+q*5))), .017, LEAF[(i+int(q*9)) % 3], distant=True)
    m.profile((.08, .78, .07), [(0, .04, .75), (.008, .045, .95), (.075, .045, 1), (.085, .035, 1)], "d9922f", 18)
    m.profile((.08, .86, .07), [(0, .041, .8), (.004, .045, 1), (.025, .043, 1.05), (.03, .003, 1.05)], CREAM, 18)
    save(m, "tea_dresser")


def flower_screen():
    m = Relief()
    wide, high = .43, 1.25
    colors = ("8a64ad", "e7b03f", "a94b56", "6f7fc0", "c9729c")
    for k in range(3):
        part = Relief()
        for s in (-1, 1):
            board(part, (wide/2-.025)*s, high/2+.02, .05, high+.04, -.02, .02, OAK, .2+.3*k+.2*s, "upright")
            part.profile(((wide/2-.025)*s, 0, 0), [(high+.03, .024, .8), (high+.045, .032, 1), (high+.07, .03, 1.06), (high+.087, .004, 1.1)], HONEY, 14)
        for y, h in ((.1, .07), (.42, .045), (high-.03, .07)):
            board(part, 0, y, wide-.08, h, -.018, .018, HONEY, y+k)
        # Arched head board.
        arch = [(-.165, high), (.165, high)]+[(.165*cos(i*pi/10), high+.075*sin(i*pi/10)) for i in range(1, 10)]
        part.slab(arch, -.014, .014, OAK, .006, closed=True)
        # Woven willow below, and paper with pressed pansies between panes above.
        for row in range(9):
            weaver(part, [(-.175+.0438*j, .152+.028*row, 0) for j in range(9)], .015, (WILLOW, "c49c58", "cda766")[row % 3], row, .008, n=6)
        for j in range(4):
            x = -.131+.0876*j
            part.cord([(x, .12, 0), (x, .41, 0)], .008, WILLOW_DARK, 6, X)
        rows, cols = 9, 5
        for side in (1, -1):
            sheet = [[part.point(((-.175+.35*c/cols)*side, .435+(high-.5)*q/rows, .006*side), mul(paint("f3e4c0"), .97+.05*sin(3*c+2*q))) for c in range(cols+1)] for q in range(rows+1)]
            for low, up in zip(sheet, sheet[1:]):
                for c in range(cols):
                    part.faces.extend([(low[c], low[c+1], up[c+1]), (up[c+1], up[c], low[c])])
        for side in (1, -1):
            turn = Relief()
            for q in range(5):
                x = (-.075, .07, -.03, .09, -.08)[(q+k*2) % 5]
                y = .53+.145*q
                size = .056-.004*((q+k) % 3)
                # Stem and leaves pressed flat.
                turn.sweep([((x*.4, y-.1, .008), .0028, .9), ((x*.9, y-.05, .008), .003, 1), ((x, y, .008), .003, 1)], "7f9c62", 5, Z)
                for s in (-1, 1):
                    turn.plane((x*.6, y-.075, .008))
                    a = pi/2+s*.95
                    sprig(turn, .032*cos(a), .032*sin(a), 0, a, .03, .012, ("8aa35c", "6f8a55")[s > 0], .006)
                turn.plane()
                pansy(turn, (x, y, .009), Z, size, colors[(q*2+k) % 5])
            put(part, turn, O, spin(Y, 0 if side == 1 else pi))
        part.cord([(0, .44, .014), (0, high-.06, .014)], .006, HONEY, 6, X)
        part.cord([(0, .44, -.014), (0, high-.06, -.014)], .006, HONEY, 6, X)
        for s in (-1, 1):
            part.cord([(-.178, .82, .014*s), (.178, .82, .014*s)], .006, HONEY, 6, Y)
        # The leaves stand in a zigzag.
        fold = .42*(-1)**k
        x = (k-1)*wide*cos(.42)
        put(m, part, (x, 0, 0), spin(Y, fold))
    for s in (-1, 1):
        for y in (.3, 1.05):
            m.cord([(s*wide*cos(.42)/2, y-.03, .085*s), (s*wide*cos(.42)/2, y+.03, .085*s)], .011, BRASS, 8, X)
    save(m, "flower_screen")


def cone_tree():
    m = Relief()
    first = len(m.points)
    m.profile(O, [(0, .115, .7), (.008, .125, .92), (.045, .123, 1), (.052, .118, .95)], BARK, 22, caps=False)
    m.mark("log_bark", first)
    sawn(m, (0, .05, 0), .12, 5, Y)
    m.cord([(0, .04, 0), (0, .6, 0)], .017, DARK, 8, X)
    # Four cones, three and one, with their tips turned out and down like branches.
    for count, y, r, size, start, lean in ((4, .165, .105, .108, .4, 1.25), (3, .33, .072, .09, 0, 1.0), (1, .515, 0, .088, 0, 0)):
        for i in range(count):
            a = start+i*tau/count
            pinecone(m, (r*cos(a), y, r*sin(a)), size, lean, a, 34, 1.15, True)
            # Beads sit on the tips and shoulders of the cones.
            for j, along in enumerate((.95, .2)):
                b = a+(-1)**(i+j)*.62*(j == 1)
                out = r+size*(along*sin(lean)+.3*(j == 1)) if count > 1 else size*.42
                high = y+size*(along*cos(lean)+.32*(j == 1)*(count > 1))
                ball(m, (out*cos(b), high, out*sin(b)), (.017, .017, .017), (BRICK, GOLD, CREAM)[(i+j+count) % 3], 12)
    # Sprigs of fir between the cones.
    for i in range(44):
        a = i*GOLDEN+.3
        t = i/44
        root = (.05*cos(a), .1+.38*t, .05*sin(a))
        plume(m, root, add(root, ((.17-.1*t)*cos(a), .01, (.17-.1*t)*sin(a))), .018, ("4f7a4a", "5f8a55", "6f9a5c")[i % 3], normal=Y, distant=True)
    # A star cut from a chip of wood.
    y = .632
    star = [((.062 if i % 2 == 0 else .028)*cos(pi/2+i*pi/5), y+(.062 if i % 2 == 0 else .028)*sin(pi/2+i*pi/5)) for i in range(10)]
    for side in (1, -1):
        m.plane((0, 0, 0), (side, 0, 0), Y)
        tip = m.point((0, y, .022*side), paint(GOLD, 1.12))
        ring_ = [m.point((x*side, yy, .004*side), paint(GOLD, .95 if i % 2 == 0 else 1.05)) for i, (x, yy) in enumerate(star)]
        for i in range(10):
            m.faces.append((tip, ring_[i], ring_[(i+1) % 10]))
    m.plane()
    m.slab(star, -.0045, .0045, "d99a35", 0, closed=True)
    save(m, "cone_tree")


ALL = (tea_table, slab_bench, swing_seat, cone_torch, clay_stove, willow_hurdle, willow_tunnel, moon_gate, clay_boot, hanging_basket, strawberry_pot, herb_spiral,
       stacked_stones, pebble_mosaic, frog_spout, wishing_well, mouse_door, clay_snail, wind_bells, cone_owl, drying_rack, log_basket, tea_dresser, flower_screen, cone_tree)

if __name__ == "__main__":
    wanted = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    for build in ALL:
        if not wanted or build.__name__ in wanted:
            build()
