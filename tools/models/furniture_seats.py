"""Build the furniture to sit on: chairs, stools, a sofa, a settle and a hammock.

See furniture.py for how to run it. Seats are listed in data/pieces.json, at the height of the cloth.
"""
import sys
from math import atan2, cos, pi, sin, sqrt, tau
from pathlib import Path

import bpy  # noqa: F401  Has to come before mathutils outside Blender.

sys.path.insert(0, str(Path(__file__).resolve().parent))
from boundaries import flower, sprig  # noqa: E402
from cottage import Relief  # noqa: E402
from cozy import shelf_fungus, trunk  # noqa: E402
from decorations import ball, beam, bloom, board, flat, hoop, side_on, weaver  # noqa: E402
from decorations_finds import cane  # noqa: E402
from decorations_more import put, spin  # noqa: E402
from furniture import acorn_mark, berry_mark, clean, rose_mark, sewn  # noqa: E402
from furniture import (BRICK, CREAM, DARK, HONEY, LINEN, MULBERRY, MUSTARD, OAK, PINE, ROSE, SAGE, SLATE, STOUT, TAPER, TEAL, TURNED, WALNUT,  # noqa: E402
                       bowed, cushion, grained, pad, patched, piping, plainly, planks, run, rush, seam_flower, shaped, span, striped, tone,
                       turned, turned_feet, vine, disc)
from garden_kit import O, X, Y, Z, add, cross, mul, paint, sub, unit  # noqa: E402
from gathering import WILLOW, WILLOW_DARK, grass, moss  # noqa: E402
from outings import bend, blade, sheet, turf, wander  # noqa: E402
from sculpted import GOLDEN, mix, smooth  # noqa: E402
from structures import BRASS, ROPE, collar, save  # noqa: E402
from wildlife import plume  # noqa: E402


def leaning(foot, lean):
    """Tilts what stands above "foot" backwards."""
    return lambda p: (p[0], p[1], p[2]-lean*max(0, p[1]-foot))


def ladder_chair():
    m = Relief()
    seat = .44
    for s in (-1, 1):
        turned(m, (.265*s, 0, .235), (.265*s, seat+.05, .235), .036, OAK, TURNED, .3+.2*s)
        ball(m, (.265*s, seat+.062, .235), (.033, .026, .033), HONEY, 16)
        # The back posts are one length of ash from the floor to the acorn on top.
        first = len(m.points)
        rows = [((.228*s, 0, -.2), .022, .7), ((.228*s, .03, -.2), .03, .92), ((.228*s, .2, -.205), .033, 1), ((.228*s, seat, -.215), .034, 1), ((.23*s, .7, -.25), .031, 1.02),
                ((.233*s, .95, -.3), .029, 1.03), ((.235*s, 1.13, -.345), .027, 1.05), ((.236*s, 1.16, -.352), .02, .92)]
        m.sweep(rows, OAK, 14, X, soften=True)
        grained(m, first, "upright", .6+.2*s)
        first = len(m.points)
        m.profile((.236*s, 1.15, -.35), [(0, .02, .7), (.012, .037, .9), (.03, .041, 1), (.036, .034, .8)], "7a4c30", 18)
        m.profile((.236*s, 1.183, -.35), [(0, .031, .85), (.02, .032, 1), (.044, .024, 1.08), (.06, .01, 1.12), (.07, .003, 1.1)], HONEY, 18)
        plainly(m, first)
        for y in (.15, .28):
            turned(m, (.262*s, y, .235), (.23*s, y, -.205), .019, WALNUT, TAPER[1:], .1, way="lengthwise")
    for y in (.13, .3):
        turned(m, (-.265, y, .235), (.265, y, .235), .021, WALNUT, [(0, .6, .9), (.12, .7, 1), (.42, 1, 1), (.5, 1.25, 1.05), (.58, 1, 1), (.88, .7, 1), (1, .6, .9)], .5, way="board")
    turned(m, (-.23, .2, -.205), (.23, .2, -.205), .018, WALNUT, [(0, .7, .9), (.5, 1, 1), (1, .7, .9)], .7, way="board")
    # Three bent slats, each a little taller than the one below.
    lean = lambda p: (p[0], p[1], p[2]-.215-(.12*(p[1]-seat)+.09*(p[1]-seat)**2))
    for k, (y, h, color) in enumerate(((.6, .085, HONEY), (.79, .1, HONEY), (.985, .13, HONEY))):
        bowed(m, span(-.225, .225, 15), lambda x: y+.008*cos(x*9), lambda x: y+h+(.05 if k == 2 else .022)*cos(x*6.4)**2, lambda x: -.045*(1-(x/.235)**2), .024, color, .15+.3*k, place=lean)
    m.plane((0, 0, 0), X, unit((0, 1, -.21)))
    x, y, z = 0, 1.07, -.215-.12*.62-.09*.62**2-.045
    m.plane((0, y, z+.018), X, unit((0, 1, -.24)))
    first = len(m.points)
    berry_mark(m, 0, 0, 0, .046)
    for s in (-1, 1):
        sprig(m, .085*s, .002, .003, .25*s, .038, .016, SAGE, .011)
        sprig(m, .145*s, -.012, .012, -.35*s, .032, .013, "9db285", .01)
    plainly(m, first)
    m.plane()
    rush(m, .57, .47, seat, .015)
    save(m, "ladder_chair")


def petal(x, y, a, long, wide, n=26):
    """The outline of a petal from its root at x, y."""
    out = []
    for i in range(n):
        t = i*tau/n
        u = .5-.5*cos(t)
        v = sin(t)*(.34+.66*u**.8)*(1-.1*u)
        out.append((x+cos(a)*u*long-sin(a)*v*wide, y+sin(a)*u*long+cos(a)*v*wide))
    return out


def daisy_chair():
    m = Relief()
    seat = .42
    for sx in (-1, 1):
        turned(m, (.27*sx, 0, .22), (.2*sx, seat-.03, .16), .038, TEAL, STOUT, .3)
        turned(m, (.25*sx, 0, -.24), (.18*sx, seat-.03, -.16), .038, TEAL, STOUT, .3)
    plainly(m, 0)
    m.regions.clear()
    plainly(m, 0)
    planks(m, seat, .055, disc(.315), .315, 4, (HONEY, PINE, "d9a062", PINE), .2)
    piping(m, [(.316*cos(i*tau/60), seat-.028, .316*sin(i*tau/60)) for i in range(60)], TEAL, .012)
    # Two stems with a leaf each carry the flower.
    for s in (-1, 1):
        stem = bend([(.1*s, seat-.03, -.25), (.125*s, seat+.14, -.27), (.085*s, seat+.3, -.31), (.03*s, seat+.42, -.335)], 5)
        first = len(m.points)
        m.sweep([(p, .024-.004*i/len(stem), .9+.12*i/len(stem)) for i, p in enumerate(stem)], "5f8a4a", 12, X)
        plainly(m, first)
        m.plane((0, 0, -.275), X, unit((0, 1, -.12)))
        shaped(m, petal(.125*s, seat+.11, pi/2-.95*s, .2, .085, 22), -.018, .012, "7a9f56", .01, .012,
               shade=lambda k, a: mul(paint("7a9f56"), .92+.14*k))
        m.cord([m.pos(.125*s, seat+.11, .02), m.pos((.125+.15*sin(.95))*s, seat+.11+.15*cos(.95), .024)], .005, "a9c07a", 6, Z)
    middle = seat+.47
    m.plane((0, middle, -.335), X, unit((0, 1, -.17)))
    first = len(m.points)
    for layer, (count, long, wide, z, color, turn) in enumerate(((9, .315, .098, -.024, "e7d7ae", .35), (9, .3, .1, .004, CREAM, 0))):
        for i in range(count):
            a = i*tau/count+turn+.03*sin(5*i)
            k = 1+.05*sin(3.3*i+layer)
            shaped(m, petal(.05*cos(a), .05*sin(a), a, long*k-.05, wide), z-.014+.002*(i % 2), z+.014+.002*(i % 2), color, .011, .009,
                   shade=lambda q, b: mul(paint(color), .9+.12*q))
            for v in (-.3, .3):
                m.cord([m.pos((.11+t*.1)*cos(a)-v*wide*(.6+.3*t)*sin(a), (.11+t*.1)*sin(a)+v*wide*(.6+.3*t)*cos(a), z+.025-.002*t) for t in (0, .5, 1)], .003, "ddcb9c", 5, Z)
    c = m.pos(0, 0, .02)
    n = m.n
    # A green cup behind, where the stems go in.
    m.profile(m.pos(0, 0, -.018), [(0, .125, .75), (.012, .125, .95), (.03, .1, 1), (.045, .06, 1.03), (.05, .003, 1.03)], "6c9854", 32, mul(n, -1), ref=X)
    m.plane((0, middle, -.335), (-1, 0, 0), unit((0, 1, -.17)))
    for i in range(9):
        a = i*tau/9+.2
        sprig(m, .15*cos(a), .15*sin(a), .034, a, .062, .026, ("7a9f56", "5f8a4a")[i % 2], .014)
    m.plane((0, middle, -.335), X, unit((0, 1, -.17)))
    m.profile(c, [(-.03, .1, .7), (0, .108, .9), (.018, .1, 1), (.034, .076, 1.04), (.044, .04, 1.08), (.047, .003, 1.1)], "e9ae3c", 28, n, ref=X)
    for i in range(46):
        a, q = i*GOLDEN, .1*sqrt((i+.5)/46)
        h = .046*(1-(q/.112)**2.2)
        ball(m, add(c, mul(X, q*cos(a)), mul(m.v, q*sin(a)), mul(n, h)), (.0105, .0105, .0105), ("f0bb48", "d9932f", "f6cd68")[i % 3], 0)
    plainly(m, first)
    m.plane()
    save(m, "daisy_chair")


def heart_leaf(size, n=44, lobes=.0):
    """The outline of a heart-shaped leaf with its tip up, around 0, 0."""
    out = []
    for i in range(n):
        t = -pi/2+i*tau/n
        up = sin(t)
        r = 1+.0*up
        x = cos(t)*(1-.18*up)*(1-.28*smooth(.3, 1, up))
        y = up*1.08+(.16*smooth(.8, 1, up)*4*(up-.8) if up > .8 else 0)+.2*smooth(.75, 1, -up)
        saw = 1+lobes*cos(11*t)
        out.append((x*size*saw, y*size*saw))
    return out


def ribs(m, size, z, color, rise, count=4, tilt=1.0):
    """The midrib and side veins of a leaf on the current plane."""
    first = len(m.points)
    swell = lambda x, y: z+rise*max(0, 1-(x*x+y*y)/(size*size))+.001
    m.sweep([(m.pos(0, size*y, swell(0, size*y)), .013*(1-.35*(y+1)/2), 1) for y in (-.85, -.5, -.2, .1, .4, .7, .92)], color, 8, m.n)
    for i in range(count):
        y = -.62+1.15*i/count
        reach = .66*sqrt(max(.1, 1-y*y))*(1-.3*smooth(-.1, .6, y))
        for s in (-1, 1):
            path = []
            for t in (0, .35, .7, 1):
                px, py = s*size*reach*t, size*(y+.3*t*tilt+.05*t*t)
                path.append((m.pos(px, py, swell(px, py)), .0085*(1-.6*t), 1))
            m.sweep(path, color, 7, m.n)
    plainly(m, first)


def leaf_chair():
    m = Relief()
    seat = .43
    green, pale = "6f9550", "a7bf73"
    # Four twigs that grow up into the seat.
    for i, (sx, sz) in enumerate(((-1, 1), (1, 1), (-1, -1), (1, -1))):
        first = len(m.points)
        foot = (.27*sx, 0, .24*sz)
        path = bend([foot, (.225*sx, .14, .2*sz), (.235*sx, .27, .17*sz), (.13*sx, seat-.05, .1*sz)], 5)
        m.sweep([(p, .034-.006*sin(pi*k/len(path))+(.008 if k < 2 else 0), .86+.2*k/len(path)) for k, p in enumerate(path)], WALNUT, 12, X)
        m.mark("log_bark", first)
        k = path[8]
        first = len(m.points)
        blade(m, k, add(k, (.12*sx, .05, .06*sz)), .036, green if i % 2 else pale, curl=.2)
        plainly(m, first)
    m.cord(bend([(-.235, .2, .185), (0, .245, .03), (.235, .19, -.185)]), .018, "7d5235", 10, Y)
    m.cord(bend([(.235, .2, .185), (0, .225, -.03), (-.235, .19, -.185)]), .018, "7d5235", 10, Y)
    # A broad leaf to sit on, its tip a little lower at the front, and a taller one behind.
    m.plane((0, seat-.028, .0), X, unit((0, -.03, 1)))
    m.plane((0, seat-.03, .01), (-1, 0, 0), unit((0, -.05, 1)))
    seat_leaf = heart_leaf(.32, 44, .012)
    shaped(m, seat_leaf, -.028, .012, green, .014, .016, shade=lambda k, a: mul(paint(green), 1.06-.12*k+.05*cos(7*a)))
    ribs(m, .32, .012, pale, .016)
    m.plane((0, seat+.36, -.27), X, unit((0, 1, -.24)))
    shaped(m, heart_leaf(.38, 48, .012), -.03, .012, green, .015, .02, shade=lambda k, a: mul(paint(green), 1.06-.12*k+.05*cos(7*a)))
    ribs(m, .38, .012, pale, .02, 5)
    m.plane((0, seat+.36, -.27), (-1, 0, 0), unit((0, 1, -.24)))
    ribs(m, .38, .031, "8fae62", .003, 5)
    # Its stalk comes up from below, and there is a ladybug on it.
    m.plane()
    first = len(m.points)
    m.sweep([(p, .031-.00075*i, .9) for i, p in enumerate(bend([(0, seat-.05, -.08), (0, seat-.03, -.2), (0, seat+.05, -.255), (0, seat+.2, -.292), (0, seat+.4, -.34), (0, seat+.62, -.39)], 5))], "5f8145", 12, X)
    at = (.13, seat+.5, -.262)
    ball(m, at, (.027, .024, .018), BRICK, 18)
    ball(m, add(at, (.006, .024, .002)), (.013, .012, .012), "3a2c30", 12)
    m.cord([add(at, (-.006, -.022, .0125)), add(at, (.0, 0, .019)), add(at, (.004, .018, .013))], .0022, "3a2c30", 5, X)
    for x, y in ((-.012, .003), (.012, .008), (-.009, -.012), (.013, -.008)):
        ball(m, add(at, (x, y, .0145)), (.0048, .0048, .003), "3a2c30", 0)
    plainly(m, first)
    clean(m)
    save(m, "leaf_chair")


def sunflower_stool():
    m = Relief()
    for i in range(3):
        a = pi/2+i*tau/3
        turned(m, (.25*cos(a), 0, .25*sin(a)), (.13*cos(a), .33, .13*sin(a)), .038, "5f8a4a", STOUT, .3)
        turned(m, (.19*cos(a), .17, .19*sin(a)), (.19*cos(a+tau/3), .17, .19*sin(a+tau/3)), .016, "7a9f56", [(0, .8, .9), (.5, 1.1, 1), (1, .8, .9)], .3, way="board")
    m.regions.clear()
    plainly(m, 0)
    m.profile(O, [(.3, .12, .7), (.31, .2, .85), (.33, .24, 1), (.36, .245, 1), (.37, .2, .9)], "5f8a4a", 34)
    # Sepals, then two rows of petals that droop over the edge.
    for i in range(13):
        a = i*tau/13+.2
        blade(m, (.2*cos(a), .335, .2*sin(a)), (.33*cos(a), .3, .33*sin(a)), .05, "7a9f56", curl=.05, rows=7, columns=4, veins=3)
    for layer, (count, reach, y, color, turn) in enumerate(((17, .375, .338, "d99a35", .1), (17, .36, .356, "eeb644", .28))):
        for i in range(count):
            a = i*tau/count+turn
            way = (cos(a), 0, sin(a))
            k = reach*(1+.05*sin(4.1*i+layer))
            m.plane(add(mul(way, .18), (0, y, 0)), unit(cross(Y, way)), unit(add(way, (0, -.14-.05*sin(2.3*i), 0))))
            shaped(m, petal(0, 0, pi/2, k-.18, .046, 16), -.009, .009, color, .007, .008, shade=lambda q, b: mul(paint(color), .84+.2*q))
    m.plane()
    # A plump cushion of seeds.
    dome = lambda q: .37+.075*(1-(q/.235)**2.6)
    m.profile(O, [(.36, .225, .7), (.372, .237, .9)]+[(dome(q), q, 1) for q in (.225, .2, .16, .11, .06, .003)], "6b4027", 40)
    for i in range(210):
        q, a = .228*sqrt((i+.5)/210), i*GOLDEN
        color = ("8a5730", "744628", "9a683a")[i % 3] if q > .1 else ("a9773e", "b98a4a", "93612f")[i % 3]
        ball(m, (q*cos(a), dome(q)+.001, q*sin(a)), (.0105, .009, .0105), color, 6)
    plainly(m, 0)
    save(m, "sunflower_stool")


def acorn_stool():
    m = Relief()
    # The nut stands on its point in a ring with three feet, and the cap makes the seat.
    nut = [(.075, .012, .8), (.085, .03, .9), (.12, .085, .97), (.17, .145, 1), (.23, .185, 1.03), (.29, .2, 1.02), (.34, .2, .95)]
    first = len(m.points)
    m.profile(O, nut, "cf9450", 40, deform=lambda p, a, i, c: (p, mul(c, 1+.045*sin(13*a)+.03*sin(29*a+1))), soften=True)
    plainly(m, first)
    ring = .165
    first = len(m.points)
    m.profile((0, .155, 0), [(-.02, ring, .7), (-.022, ring+.02, .85), (0, ring+.032, 1), (.02, ring+.024, 1.08), (.022, ring, .9)], WALNUT, 40, caps=False)
    grained(m, first, "board", .3)
    for i in range(3):
        a = pi/2+i*tau/3
        turned(m, (.27*cos(a), 0, .27*sin(a)), (.175*cos(a), .17, .175*sin(a)), .034, WALNUT, STOUT, .2*i)

    def cap(u, v):
        # From the lip over the crown, in overlapping scales.
        a = v*tau
        h, r = .335+.125*sin(u*pi/2)**.9, .262*cos(u*pi/2)**.62
        rows, count = 8, 22
        j = u*rows
        k = v*count+.5*(int(j) % 2)
        s = abs(k-round(k))*2
        t = j-int(j)
        lift = .015*(1-t)*(1-s**2.2)*(1-.5*u)
        return (r+lift)*cos(a), h+lift*.75, -(r+lift)*sin(a)

    def shade(u, v):
        rows, count = 8, 22
        j = u*rows
        k = v*count+.5*(int(j) % 2)
        s = abs(k-round(k))*2
        t = j-int(j)
        return tone("8d5c38", (.74+.4*(1-t)*(1-.6*s*s))*(.94+.1*sin(5*int(k)+3*int(j))))
    first = len(m.points)
    sheet(m, 56, 132, cap, shade)
    m.profile(O, [(.33, .19, .6), (.32, .235, .72), (.324, .27, .85), (.337, .276, .95), (.352, .266, .9), (.356, .25, .8)], "7a4c30", 60, caps=False)
    plainly(m, first)
    # A cushion of green felt with the stalk for a button.
    pad(m, (0, .462, 0), (.17, .022, .17), "5f7f55", r=.02, puff=.018, n=(20, 4, 20), shape=lambda p, q: _rounded(p, q))
    first = len(m.points)
    m.profile((0, .488, 0), [(-.01, .02, .7), (.006, .021, .95), (.012, .016, 1.05), (.014, .002, 1.1)], "8d5c38", 14)
    plainly(m, first)
    save(m, "acorn_stool")


def _rounded(p, q):
    """Pushes a square pad into a round one."""
    x, z = q[0], q[2]
    k = sqrt(max(0, 1-.5*z*z)), sqrt(max(0, 1-.5*x*x))
    return p[0]*k[0], p[1]-.35*(p[0]**2+p[2]**2), p[2]*k[1]


def tomato_pouf():
    m = Relief()
    lobes = 8

    def skin(u, v):
        a, b = v*tau, u*pi
        groove = abs(sin(lobes*a/2))**.55
        r = .385*sin(b)**.78*(1-.12*(1-groove)*sin(b)**.4)
        y = .225-.215*cos(b)
        # Pulled in on top, where the thread goes through.
        y -= .055*(1-smooth(0, .13, r))*(u > .5)+.016*(1-groove)*(u > .5)*sin(b)
        return r*cos(a), max(y, .003), -r*sin(a)

    def shade(u, v):
        a = v*tau
        groove = abs(sin(lobes*a/2))**.55
        weave = .03*sin(150*u)*sin(170*v*tau/2)
        return mul(mix(paint("9c2f2b"), paint("c93f35"), groove), .84+.24*u+weave)
    sheet(m, 40, 128, skin, shade)
    # Thick thread lies in every groove.
    for i in range(lobes):
        a = i*tau/lobes
        v = i/lobes
        m.sweep([(add(skin(1-k/18, v), mul(unit((cos(a), .4, -sin(a))), .003)), .0075, .95+.08*(k % 2)) for k in range(1, 17)], "7f9a55", 7, Y)
    # A felt calyx, with a stitched button.
    top = skin(.992, 0)[1]-.004
    for i in range(6):
        a = i*tau/6+.26
        k = .27+.03*sin(3*i)
        blade(m, (.012*cos(a), top+.016, .012*sin(a)), (k*cos(a), .425, k*sin(a)), .066, ("6f9350", "7fa35c")[i % 2], curl=.13, fold=.1, veins=3, point=1.4)
    m.profile((0, top, 0), [(0, .05, .7), (.02, .052, .95), (.034, .038, 1.05), (.04, .004, 1.1)], "557a42", 24)
    for i in range(4):
        a = i*tau/4+.4
        m.cord([(.012*cos(a), top+.041, .012*sin(a)), (.04*cos(a), top+.03, .04*sin(a))], .0035, "a9c07a", 5)
    # Somebody left two pins in it, well out of the way.
    for a, y, long, color in ((-.62, .3, .12, "e8c25a"), (-.36, .24, .1, "6f9fb8")):
        way = unit((cos(a), .42, -sin(a)))
        root = mul((cos(a), 0, -sin(a)), .37)
        root = (root[0], y, root[2])
        m.cord([add(root, mul(way, -.03)), add(root, mul(way, long))], .005, "c3c6cc", 8, Y)
        ball(m, add(root, mul(way, long+.012)), (.024, .024, .024), color, 16)
    plainly(m, 0)
    save(m, "tomato_pouf")


def tufts(w, h, columns, rows):
    """Where the buttons of a padded back sit, in staggered rows."""
    out = []
    for j in range(rows):
        n = columns-(j % 2)
        for i in range(n):
            out.append(((i-(n-1)/2)*w/columns, (j-(rows-1)/2)*h/rows))
    return out


def buttoned(spots, spread, deep):
    """How far the cloth is pulled in at a point, by buttons and the folds between them."""
    def pull(x, y):
        near = sorted((x-a)**2+(y-b)**2 for a, b in spots)[:2]
        d = sqrt(near[0])
        crease = smooth(.3, .0, abs(sqrt(near[1])-d)/spread)*.45
        return deep*(2.718**(-(d/(spread*.32))**2)+crease*smooth(0, spread*.5, d)*.5)
    return pull


def wing_chair():
    m = Relief()
    green, dark = "3f7f74", "2f655d"
    seat = .45
    turned_feet(m, .29, .24, .12, .042, DARK)
    # The frame below the cushion.
    pad(m, (0, .215, .0), (.36, .1, .31), green, r=.045, puff=.008)
    piping(m, [(x, .135, z) for x, z in _around(.352, .302, .05)], CREAM, .0095)
    # The back, buttoned, with a rounded top.
    spots = tufts(.52, .62, 3, 4)
    pull = buttoned(spots, .15, .035)

    def back(p, q):
        x, y, z = p
        top = .06*(1-(x/.34)**2)*smooth(-.2, 1, q[1])
        if q[2] > .2:
            z += .012-pull(x, y)
        z += .03*(x/.34)**2*(q[2] > 0)
        return x, y+top, z
    lean = spin(X, -.16)
    at = (0, .74, -.235)
    pad(m, at, (.33, .43, .075), green, lean, r=.06, puff=.02, n=(30, 34, 8), shape=back)
    first = len(m.points)
    for x, y in spots:
        if x < 0 and -.3 < y < 0:
            continue  # Behind the pillow.
        ball(m, add(at, lean((x, y+.05*(1-(x/.34)**2)*smooth(-.2, 1, y/.43), .079+.02))), (.017, .017, .011), CREAM, 14)
    plainly(m, first)
    # Wings, and arms that roll outwards.
    for s in (-1, 1):
        def wing(p, q):
            x, y, z = p
            t = (q[1]+1)/2
            return x, y, z*(.62+.38*(1-t)**.6 if t < .99 else .62)+.05*sin(pi*t)*(q[2] > 0)
        pad(m, (.335*s, .86, -.17), (.05, .29, .16), green, spin(Y, .16*s), lean, r=.045, puff=.012, n=(8, 18, 12), shape=wing)

        def arm(p, q):
            x, y, z = p
            roll = smooth(.2, 1, q[1])
            return x+.03*s*roll*(1+.5*q[2]), y+.012*sin(3*q[2]), z
        pad(m, (.365*s, .43, .04), (.062, .175, .285), green, r=.055, puff=.012, n=(10, 14, 18), shape=arm)
        # The front of each arm is finished with a wooden scroll and an acorn.
        m.plane((.375*s, .5, .322), X, Y)
        shaped(m, [(.052*cos(i*tau/24)*(1+.08*sin(i*tau/24)), .07*sin(i*tau/24)) for i in range(24)], -.012, .014, OAK, .01, .006)
        sewn(m, (.375*s, .5, .345), Z, .036, acorn_mark, "ecc27c")
    pad(m, (0, .375, .035), (.295, .075, .29), "4a8c80", r=.05, puff=.028, n=(18, 8, 18))
    piping(m, [(x, .415, z+.035) for x, z in _around(.29, .285, .06)], CREAM, .0095)
    # One panel of felt covers the back, with a seam around it.
    panel = add(at, lean((0, -.08, -.083)))
    pad(m, panel, (.29, .37, .02), "4a8c80", lean, r=.02, puff=.008, n=(16, 18, 4))
    m.plane(add(panel, lean((0, 0, -.026))), (-1, 0, 0), lean(Y))
    piping(m, [m.pos(x, y, 0) for x, y in ((.275, .355), (-.275, .355), (-.275, -.25), (.275, -.25))], CREAM, .008)
    m.plane()
    # A small cushion with an acorn on it, in one corner.
    cushion(m, (-.12, .565, -.06), (.3, .12, .3), MUSTARD, spin(X, pi/2-.32), spin(Z, .2), spin(Y, .2), seed=2)
    sewn(m, (-.108, .568, .006), unit((.18, .3, 1)), .075, acorn_mark, "b9703a")
    clean(m)
    save(m, "wing_chair")


def _around(w, d, r, n=10):
    """Points around a rectangle with round corners."""
    out = []
    for i, (sx, sz) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))):
        for k in range(n):
            a = (i+k/(n-1))*pi/2
            out.append((sx*(w-r)+r*cos(a), sz*(d-r)+r*sin(a)))
    # Fill the straight sides, so that the cord bends only at the corners.
    full = []
    for a, b in zip(out, out[1:]+out[:1]):
        far = sqrt((a[0]-b[0])**2+(a[1]-b[1])**2)
        steps = max(1, round(far/.05))
        full += [(a[0]+(b[0]-a[0])*k/steps, a[1]+(b[1]-a[1])*k/steps) for k in range(steps)]
    return full


def patchwork_sofa():
    m = Relief()
    wide = .82
    colors = ("3f7f74", "c98a3f", "f0dcb4", "b4553f", "5f7f93", "8aa07c")
    # An oak frame with turned front legs.
    for s in (-1, 1):
        turned(m, (.8*s, 0, .3), (.8*s, .62, .3), .046, OAK, STOUT, .3+.2*s)
        ball(m, (.8*s, .635, .3), (.05, .034, .05), HONEY, 20)
        turned(m, (.8*s, 0, -.26), (.8*s, .66, -.3), .042, OAK, TAPER, .7+.2*s)
        m.plane((.8*s, 0, 0), (0, 0, -s), Y)
        board(m, .02*s, .25, .52, .13, -.022, .022, OAK, .5, "lengthwise")
        for z in (-.13, .0, .13):
            turned(m, (.8*s, .3, z), (.8*s, .59, z), .018, HONEY, [(0, .8, .9), (.3, .7, 1), (.5, 1.25, 1.04), (.7, .7, 1), (1, .8, .9)], .2)
        m.plane()
        # A broad arm rest that curls over at the front.
        first = len(m.points)
        m.sweep([((.8*s, .625, -.31), .04, .85), ((.8*s, .63, -.1), .05, 1), ((.8*s, .635, .16), .056, 1.04), ((.8*s, .632, .3), .058, 1.05), ((.8*s, .615, .355), .044, 1), ((.8*s, .6, .37), .015, .9)], HONEY, 18, X,
                deform=lambda p, a, i, c: ((p[0], .63+(p[1]-.63)*.6, p[2]), c), soften=True)
        grained(m, first, "lengthwise", .4)
    board(m, 0, .235, 1.56, .14, .27, .315, OAK, .2)
    first = len(m.points)
    for i in range(-3, 4):
        if i % 3:
            sprig(m, .17*i, .235, .314, .4*(-1)**i, .05, .018, SAGE, .011)
        else:
            flower(m, .17*i, .235, .314, .045, CREAM)
    plainly(m, first)
    # A carved rail along the top of the back.
    lean = lambda p: (p[0], p[1], p[2]-.3-.16*(p[1]-.45))
    bowed(m, span(-.8, .8, 33), lambda x: .9+.03*cos(x*3.9), lambda x: 1.0+.055*cos(x*1.9)**2+.02*cos(x*7.8), lambda x: -.03, .05, OAK, .6, place=lean)
    for s in (-1, 1):
        beam(m, (.79*s, .3, -.3), (.79*s, .98, -.41), .06, .05, OAK, .3, "upright", Z)
    bowed(m, span(-.78, .78, 9), lambda x: .27, lambda x: .965, lambda x: -.028, .02, WALNUT, .1, place=lean)
    m.plane((0, .985, -.4), X, unit((0, 1, -.16)))
    first = len(m.points)
    flower(m, 0, 0, .0, .06, CREAM)
    for s in (-1, 1):
        for k in range(3):
            sprig(m, s*(.1+.075*k), .012-.012*k, .0, s*(.3-.35*(k % 2)), .042, .017, ("9db285", SAGE)[k % 2], .012)
    plainly(m, first)
    m.plane()
    # Seat and back in patchwork. Two cushions and a bolster end lie on them.
    quilt = patched(colors, 8, 3, 0)
    behind = patched(colors, 8, 3, 2)

    def cloth(face, q):
        u, v = (q[0]+1)/2, (q[2]+1)/2
        if face == 1:
            return quilt(u, v*.999)
        if face == 2:
            return mul(quilt(u, .999 if q[2] > 0 else 0), .5+.5)
        return quilt(.999 if q[0] > 0 else 0, v*.999)

    def back(face, q):
        u, v = (q[0]+1)/2, (q[1]+1)/2
        return behind(min(u, .999), min(v, .999)) if face == 2 else mul(paint(colors[0]), 1)

    def quilted(p, q, across=8, down=3, k=2):
        a, b = abs(sin(pi*across*(q[0]+1)/2)), abs(sin(pi*down*(q[k]+1)/2))
        lift = .013*(min(a, 1)**.4*min(b, 1)**.4-1)
        return (p[0], p[1]+lift*(q[1] > .5), p[2]) if k == 2 else (p[0], p[1], p[2]+lift*(q[2] > .5))
    pad(m, (0, .375, .0), (.735, .085, .3), cloth, r=.06, puff=.02, n=(80, 8, 30), shape=quilted, even=True)
    pad(m, (0, .655, -.262), (.735, .235, .07), back, spin(X, -.16), r=.055, puff=.02, n=(80, 30, 6), shape=lambda p, q: quilted(p, q, k=1), even=True)
    cushion(m, (-.52, .585, -.115), (.34, .14, .34), "3f7f74", spin(X, pi/2-.38), spin(Y, .3), spin(Z, .1), seed=2, button=MUSTARD)
    cushion(m, (.5, .58, -.11), (.33, .14, .33), "c4604a", spin(X, pi/2-.4), spin(Y, -.25), spin(Z, -.16), seed=5)
    seam_flower(m, (.486, .588, -.038), unit((-.22, .36, 1)), .075)
    save(m, "patchwork_sofa")


def high_settle():
    m = Relief()
    half, deep, seat = .66, .27, .42
    # Side boards in one piece from the floor to the hood, cut away above the arms.
    for s in (-1, 1):
        side_on(m, s*half)
        first = len(m.points)
        cut = [(-.27, 0), (-.13, 0), (-.08, .05), (.12, .05), (.17, 0), (.29, 0), (.29, 1.33), (.06, 1.36), (.015, 1.22), (.05, 1.02), (.03, .84), (-.1, .72), (-.24, .67), (-.285, .6), (-.27, .52)]
        # The outline runs in depth from the front at -Z of the plane.
        _notched(m, cut, -.026, .026, OAK)
        grained(m, first, "upright", .4+.2*s)
    m.plane()
    for i in range(7):
        x = -.555+.185*i
        board(m, x, .74, .182, 1.2, -.27, -.235, ("b5764a", "a96d44", "bd8052")[i % 3], .13*i+.05, "upright", .012)
    board(m, 0, .74, 1.27, 1.19, -.26, -.246, DARK, .7, "upright")
    bowed(m, span(-half-.03, half+.03, 25), lambda x: 1.27, lambda x: 1.38+.07*cos(x*2.2)**2, lambda x: -.24, .07, HONEY, .7)
    board(m, 0, 1.22, 1.3, .05, -.24, -.212, DARK, .3)
    # Hearts let into the back boards, and a painted garland under the hood.
    first = len(m.points)
    heart = [(.052*sin(t)**3*1.15, .052*(.82*cos(t)-.3*cos(2*t)-.12*cos(3*t))) for t in (i*tau/30 for i in range(30))]
    for x in (-.37, 0, .37):
        m.slab([(x+a, 1.06+b) for a, b in heart[::-1]], -.24, -.2335, "4a2c26", .002)
        hoop(m, [((x+a*1.08, 1.06+b*1.08, -.233), .0065, 1) for a, b in heart], HONEY, 7, Z)
        m.plane((x, 1.06, -.27), (-1, 0, 0), Y)
        m.slab(heart[::-1], -.004, .0015, "4a2c26", .001)
        hoop(m, [(m.pos(a*1.08, b*1.08, .002), .0065, 1) for a, b in heart], HONEY, 7, Z)
        m.plane()
    vine(m, [(-.5+.0625*i, 1.325+.012*sin(i*1.3)) for i in range(17)], -.203, .03, blooms=((0, 1.33, .05, CREAM), (-.3, 1.322, .036, ROSE), (.3, 1.33, .036, ROSE)))
    plainly(m, first)
    # The seat is the lid of a chest.
    board(m, 0, .215, 1.28, .3, .2, .235, TEAL, 0, None)
    for x in (-.42, 0, .42):
        board(m, x, .215, .36, .2, .23, .246, "4a8a7c", 0, None, .02)
        first = len(m.points)
        flower(m, x, .215, .246, .05, CREAM)
        for s in (-1, 1):
            sprig(m, x+.085*s, .215, .246, .35*s, .04, .016, "a9c090", .01)
        plainly(m, first)
    board(m, 0, .05, 1.28, .06, .19, .245, DARK, .4)
    planks(m, seat-.04, .045, lambda v: half-.012, deep, 3, (HONEY, PINE, "d9a062"), .3)
    linen = striped((LINEN, "c9715a", LINEN, LINEN, "7a9a92", LINEN), 34)
    pad(m, (0, seat, .015), (half-.05, .035, deep-.04), lambda face, q: linen(min(.999, (q[0]+1)/2), 0), r=.033, puff=.022, n=(102, 5, 16), even=True)
    piping(m, [(x, seat, z+.015) for x, z in _around(half-.045, deep-.036, .04)], "7a9a92", .009)
    cushion(m, (-.42, .6, -.13), (.3, .13, .3), "c9715a", spin(X, pi/2-.24), spin(Z, .12), spin(Y, .18), seed=3, button=CREAM)
    cushion(m, (.4, .6, -.135), (.31, .13, .31), patched(("3f7f74", "f0dcb4", "c98a3f"), 3, 3), spin(X, pi/2-.22), spin(Z, -.1), spin(Y, -.15), seed=4)
    save(m, "high_settle")


def _notched(m, outline, back, front, color, bevel=.012):
    """A board with hollows in its outline, which a slab can't close. Blender cuts it into triangles."""
    from mathutils.geometry import tessellate_polygon
    if sum(a[0]*b[1]-b[0]*a[1] for a, b in zip(outline[-1:]+outline[:-1], outline)) < 0:
        outline = outline[::-1]
    fine = []
    n = len(outline)
    for i, p in enumerate(outline):
        a, b = outline[i-1], outline[(i+1) % n]
        la, lb = (sqrt((q[0]-p[0])**2+(q[1]-p[1])**2) for q in (a, b))
        r = min(.03, .4*la, .4*lb)
        for t in (0, .33, .67, 1):
            u, v = r*(1-t)**2/la, r*t*t/lb
            fine.append((p[0]+(a[0]-p[0])*u+(b[0]-p[0])*v, p[1]+(a[1]-p[1])*u+(b[1]-p[1])*v))
    n = len(fine)
    ways = []
    for i in range(n):
        a, b = fine[i-1], fine[(i+1) % n]
        far = sqrt((b[0]-a[0])**2+(b[1]-a[1])**2) or 1
        ways.append(((a[1]-b[1])/far, (b[0]-a[0])/far))
    deep = min(bevel, .4*(front-back))
    rings = []
    for z, inset, s in ((back, bevel, .72), (back+deep, 0, .86), (front-deep, 0, .98), (front-deep*.3, bevel*.35, 1.06), (front, bevel, 1)):
        rings.append([m.point(m.pos(x+w[0]*inset, y+w[1]*inset, z), tone(color, s)) for (x, y), w in zip(fine, ways)])
    for a, b in zip(rings, rings[1:]):
        m.strip(a, b)
    from mathutils import Vector
    for a, b, c in tessellate_polygon([[Vector((x, y, 0)) for x, y in fine]]):
        p, q, r = fine[a], fine[b], fine[c]
        if (q[0]-p[0])*(r[1]-p[1])-(q[1]-p[1])*(r[0]-p[0]) < 0:
            b, c = c, b
        m.faces.append((rings[-1][a], rings[-1][b], rings[-1][c]))
        m.faces.append((rings[0][a], rings[0][c], rings[0][b]))


def trunk_chair():
    m = Relief()

    def high(a):
        # The front, at +Z, is low, and the back ends in splinters.
        back = .5-.5*sin(a)
        return .43+.68*smooth(.36, .9, back)+.035*sin(7*a)*smooth(.5, .8, back)+.03*sin(17*a)*smooth(.6, .9, back)
    trunk(m, high, 5, inner=.33, floor=.36, turns=16, grown=.25)
    m.mark("log_bark", 0)
    m.profile(O, [(.34, .345, .7), (.362, .34, .75), (.363, .003, .8)], "a87a4a", 40)
    # A deep cushion of moss, and more of it over the roots.
    first = len(m.points)

    def lie(u, v):
        a, r = v*tau, .325*(1-u)
        return r*cos(a), .4+.045*(1-(r/.33)**2), -r*sin(a)
    turf(m, lie, 26, 80, True, .035, 90, .3, lambda u, v: min(1, u*7+.05))
    for a, y, r, count in ((.6, .0, .5, 9), (2.7, .0, .5, 9), (4.9, -.01, .47, 7)):
        moss(m, (r*cos(a), y, r*sin(a)), .12, count, .05)
    for a, y, w in ((-.25, .62, .13), (-.4, .52, .1), (-.12, .5, .085), (3.55, .7, .11), (3.7, .6, .085)):
        shelf_fungus(m, a, .44, y, w)
    # Two small toadstools and a fern in the lee of a root.
    for x, z, h, r in ((.43, .27, .15, .062), (.49, .19, .1, .045)):
        m.sweep([((x, -.09, z), r*.4, .75), ((x+.005, h*.6, z), r*.26, .95), ((x, h, z), r*.28, 1)], "ead9b4", 10, X)
        m.profile((x, h*.9, z), [(0, r*.3, .7), (-.002, r*.95, .85), (.01, r, .95), (r*.45, r*.8, 1.02), (r*.7, r*.42, 1.08), (r*.78, r*.03, 1.12)], "c24a38", 20)
        for i in range(6):
            b = i*tau/6
            ball(m, (x+r*.68*cos(b), h*.9+r*.52, z+r*.68*sin(b)), (r*.13, r*.08, r*.13), "f7ead0", 8)
    plainly(m, first)
    grass(m, ((-.46, .3), (-.52, -.1), (.3, .47)), .17)
    save(m, "trunk_chair")


def pumpkin_chair():
    m = Relief()
    lobes = 11

    def limit(a):
        """How far up the shell goes at an angle, as a share from the bottom to the top. 0 is the front."""
        back = .5-.5*cos(a)
        return .47+.3*smooth(.2, .75, back)+.007*cos(9*a)

    def shell(u, v, r=1.0):
        a = v*tau
        b = u*limit(a)*pi
        rib = abs(sin(lobes*a/2))**.6
        k = r*(1-.1*(1-rib)*sin(b)**.5)
        q = .52*sin(b)**.82*k
        return q*sin(a), .47-.47*cos(b)*(k if b > pi/2 else 1), q*cos(a)*.95

    def rind(u, v):
        a = v*tau
        rib = abs(sin(lobes*a/2))**.6
        return mul(mix(paint("b9622a"), paint("de8738"), rib), .78+.3*u+.04*wander(13*a, 9*u, 2))
    sheet(m, 34, 176, shell, rind)

    def inside(u, v):
        # From the rim back down to the seat.
        a = v*tau
        x, y, z = shell(1, v)
        t = u
        low = .4
        k = 1-.13*min(1, t*6)**.7
        drop = max(0, y-low)*max(0, (t-.12)/.88)
        lip = .014*sin(pi*min(1, t*6))
        y2 = max(low-.03, y+lip-drop)
        reach = sqrt(x*x+(z/.95)**2) or 1

        def wall(height):
            return .52*sin(min(pi*.95, max(.3, _polar(height))))**.82/reach
        # It starts exactly on the edge of the shell, grooves and all, and is smooth further down.
        shell_r = wall(y2)*(1+(1/wall(y)-1)*(1-smooth(0, .3, t)))
        return x*k*shell_r, y2, z*k*shell_r

    def flesh(u, v):
        return mul(mix(paint("f3cf7c"), paint("e0a24c"), smooth(.05, .5, u)), (1.06-.2*u)*(1+.05*sin(57*v*tau/3)))
    sheet(m, 16, 176, inside, flesh)
    m.profile(O, [(.36, .452, .7), (.402, .455, .8), (.405, .44, .85), (.409, .003, .85)], "d99a45", 40, deform=lambda p, a, i, c: ((p[0], p[1], p[2]*.94), c))
    pad(m, (0, .418, .0), (.385, .04, .36), "8fa55e", r=.03, puff=.035, n=(24, 5, 24), shape=lambda p, q: (p[0]*sqrt(1-.5*q[2]**2), p[1], p[2]*sqrt(1-.5*q[0]**2)))
    for i in range(6):
        a = i*tau/5+.3
        m.profile((.19*cos(a), .4825, .18*sin(a)) if i < 5 else (0, .491, 0), [(-.006, .012, .7), (0, .025, .9), (.008, .022, 1.05), (.011, .002, 1.05)], MUSTARD, 16)
    # The lid leans on its side, with the stalk and a vine that is still green.
    first = len(m.points)
    part = Relief()

    def lid_top(u, v):
        a = v*tau
        rib = abs(sin(lobes*a/2))**.6
        r = .235*(1-u)*(1-.07*(1-rib)*(1-u))
        return r*sin(a), .02+.085*(1-(1-u)**2.2)-.03*smooth(.7, 1, u), r*cos(a)
    sheet(part, 14, 110, lid_top, lambda u, v: mul(mix(paint("b9622a"), paint("de8738"), abs(sin(lobes*v*tau/2))**.6), .9+.12*u))
    part.profile(O, [(-.012, .003, .9), (-.014, .15, .95), (0, .215, 1.02), (.021, .233, 1.05)], "f3cf7c", 60, caps=False)
    part.sweep([((0, .06, 0), .06, .8), ((.005, .1, 0), .036, .95), ((.02, .16, .005), .029, 1), ((.055, .205, .01), .031, 1.05), ((.07, .215, .012), .02, 1.1)], "7d8a4a", 12, X,
               deform=lambda p, a, i, c: ((p[0]*(1+.1*cos(5*a)*(i < 2)), p[1], p[2]*(1+.1*cos(5*a)*(i < 2))), mul(c, 1+.08*cos(5*a))))
    put(m, part, (.5, .2, .37), spin(X, 1.17), spin(Y, .7))
    path = bend([(-.2, .12, -.2), (-.3, .05, -.36), (-.42, .03, -.36), (-.52, .03, -.2), (-.55, .035, .1), (-.44, .03, .4), (-.24, .03, .53)], 6)
    m.sweep([(p, .017-.00025*i, .95) for i, p in enumerate(path)], "6f8a45", 9, Y)
    for k, (i, out) in enumerate(((14, -.13), (20, -.14), (27, -.12), (33, -.1))):
        p = path[i]
        blade(m, p, add(p, (out*(1 if k < 3 else .3), .1, .05+(.08 if k == 3 else 0))), .085, ("6f9345", "7da04a")[k % 2], curl=.24, fold=.25, heart=.25, veins=4)
    m.sweep([(add(path[-1], (.02+.028*cos(t*.9)*(1-t/20), .02+.006*t, .028*sin(t*.9)*(1-t/20))), .0055, 1) for t in range(16)], "8fae50", 6, Y)
    plainly(m, 0)
    save(m, "pumpkin_chair")


def _polar(y):
    """The polar angle of the pumpkin's shell at a height."""
    from math import acos
    return acos(max(-1, min(1, (.47-y)/.47)))


def deck_chair():
    m = Relief()
    # Two frames that cross. The back one leans, with three notches to choose from.
    for s in (-1, 1):
        beam(m, (.31*s, 0, .43), (.31*s, 1.13, -.44), .05, .036, PINE, .3+.2*s, "upright", X)
        beam(m, (.262*s, 0, -.42), (.262*s, .43, .4), .05, .036, HONEY, .6+.2*s, "lengthwise", X)
        beam(m, (.355*s, .7, -.13), (.355*s, .03, -.36), .034, .028, OAK, .2, "upright", X)
        for p, w in (((.335*s, .225, .257), .02), ((.38*s, .7, -.13), .017)):
            collar(m, add(p, (0, 0, 0)), w, .022, BRASS, mul(X, s), 14)
    turned(m, (-.33, 1.1, -.418), (.33, 1.1, -.418), .025, HONEY, [(0, .9, .9), (.5, 1.05, 1), (1, .9, .9)], .3, way="board")
    turned(m, (-.29, .42, .385), (.29, .42, .385), .025, HONEY, [(0, .9, .9), (.5, 1.05, 1), (1, .9, .9)], .5, way="board")
    turned(m, (-.33, .055, .388), (.33, .055, .388), .02, OAK, TAPER, .1, way="board")
    turned(m, (-.28, .05, -.325), (.28, .05, -.325), .02, OAK, TAPER, .8, way="board")
    # The sling is one length of canvas, in stripes, with a hem.
    line = bend([(0, 1.125, -.42), (0, 1.0, -.38), (0, .78, -.265), (0, .54, -.155), (0, .345, -.03), (0, .27, .09), (0, .3, .21), (0, .375, .32), (0, .442, .392)], 6)
    colors = ("f3e4c3", "4c8a80", "f3e4c3", "4c8a80", "f3e4c3", "dfa544", "f3e4c3", "4c8a80", "f3e4c3", "4c8a80", "f3e4c3")

    def sling(u, v):
        i = min(int(u*(len(line)-1)), len(line)-2)
        t = u*(len(line)-1)-i
        p = add(mul(line[i], 1-t), mul(line[i+1], t))
        x = .232*(2*v-1)
        sag = -.018*(1-(2*v-1)**2)*sin(pi*u)
        return x, p[1]+sag, p[2]+sag*.5+.002*sin(23*u+5*v)

    def canvas(u, v):
        edge = min(v, 1-v)
        weave = .03*(sin(u*260)*sin(v*190))
        return mul(paint(colors[min(int(v*len(colors)), len(colors)-1)]), .95+weave+.05*sin(7*u)-.12*smooth(.03, .0, edge))
    first = len(m.points)
    sheet(m, 60, 77, sling, canvas, False, back=.011)
    for s in (0, 1):
        piping(m, [add(sling(i/50, s), (0, -.004, 0)) for i in range(51)], "f3e4c3", .0085, False)
    # The canvas goes around both bars.
    for (y, z), way in (((1.1, -.418), 1), ((.42, .385), 1)):
        for k, color in enumerate(colors):
            x = .232*(2*(k+.5)/len(colors)-1)
            m.profile((x-.0211, y, z), [(0, .031, .95), (.0422, .031, 1)], color, 20, X, caps=False, ref=Y)
    plainly(m, first)
    # A roll of linen for the head.
    first = len(m.points)
    m.profile((0, .99, -.285), [(-.2, .012, .7), (-.196, .04, .85), (-.17, .056, 1), (0, .062, 1.03), (.17, .056, 1), (.196, .04, .85), (.2, .012, .7)], "dfa544", 24, X, ref=Y,
              deform=lambda p, a, i, c: (p, mul(c, 1+.05*sin(6*a))))
    for s in (-1, 1):
        m.profile((.172*s, .99, -.285), [(-.008, .055, .9), (0, .062, 1.05), (.008, .055, .9)], CREAM, 24, X, ref=Y, caps=False)
        m.cord([(.12*s, 1.04, -.31), (.12*s, 1.11, -.38), (.12*s, 1.13, -.42)], .006, CREAM, 7, X)
    plainly(m, first)
    save(m, "deck_chair")


def bamboo_chair():
    m = Relief()
    seat = .4
    pale, deep = "d9b56a", "c39a50"
    first = len(m.points)
    for s in (-1, 1):
        cane(m, (.33*s, 0, .29), (.33*s, .66, .27), .034, pale, 1+s)
        cane(m, (.31*s, 0, -.27), (.33*s, 1.02, -.42), .034, pale, 4+s, cut=(True, True))
        cane(m, (.33*s, .64, .33), (.325*s, .67, -.39), .03, deep, 7+s)
        cane(m, (.33*s, .33, .3), (.315*s, .33, -.31), .025, deep, 9+s)
        cane(m, (.33*s, .13, .29), (.31*s, .13, -.285), .019, deep, 2+s)
        # A fan of thin canes under each arm.
        for k in (-1, 0, 1):
            cane(m, (.327*s, .34, .05*k-.02), (.33*s, .65, .15*k-.03), .013, pale, k, .2, 9, (False, False))
    for y, z, r in ((.33, .29, .027), (.13, .29, .019), (.33, -.3, .025), (.13, -.285, .019)):
        cane(m, (-.36, y, z), (.36, y, z), r, deep, y*9)
    for y in (.52, .97):
        cane(m, (-.36, y, -.345-.147*(y-.5)*1.0), (.36, y, -.345-.147*(y-.5)), .026, deep, y*7)
    for i in range(9):
        x = -.26+.065*i
        cane(m, (x, .5, -.342), (x, .99, -.415), .017, pale if i % 2 else "cfa85c", i, .25, 10)
    # Slats to carry the cushion.
    for i in range(7):
        cane(m, (-.32, .35, -.24+.08*i), (.32, .35, -.24+.08*i), .015, pale, i*3, .3, 9, (False, False))
    plainly(m, first)
    # Joints tied with rush.
    first = len(m.points)
    for s in (-1, 1):
        for y, z in ((.33, .283), (.33, -.318), (.645, .275)):
            for k in (-1, 0, 1):
                m.profile((.33*s, y+.02*k, z), [(-.011, .037, .75), (0, .0425, 1), (.011, .037, .8)] if z > 0 else [(-.012, .041, .75), (0, .046, 1), (.012, .041, .8)], "8a6a38", 16, unit((.25*k*s, 1, .3*k)) if z > 0 else unit((.12*k*s, 1, -.147)), caps=False)
        for y in (.52, .97):
            for k in (-1, 1):
                m.profile((.325*s, y, -.35-.147*(y-.5)), [(-.012, .04, .75), (0, .045, 1), (.012, .04, .8)], "8a6a38", 16, unit((.7*k, 1, 0)), caps=False)
    plainly(m, first)
    leaf = lambda face, q: paint("f0dfb8")
    pad(m, (0, seat-.005, .0), (.29, .045, .275), leaf, r=.04, puff=.025, n=(18, 6, 18))
    piping(m, [(x, seat-.005, z) for x, z in _around(.287, .272, .05)], "4c8a80", .0095)
    pad(m, (0, .72, -.318), (.26, .2, .04), leaf, spin(X, -.147), r=.038, puff=.022, n=(18, 14, 5))
    # Big painted leaves on the cloth.
    first = len(m.points)
    m.plane((0, seat+.062, 0), X, (0, 0, -1))
    for x, y, a, size in ((-.12, -.08, .9, .12), (.1, .07, 3.6, .13), (.13, -.13, 2.2, .1), (-.13, .12, -.5, .1)):
        _printed(m, x, y, a, size)
    m.plane((0, .72, -.254), X, unit((0, 1, -.147)))
    for x, y, a, size in ((-.12, -.02, 1.2, .13), (.08, .03, 2.3, .12), (.13, -.1, .8, .1), (-.03, -.12, 2.7, .09)):
        _printed(m, x, y, a, size)
    plainly(m, first)
    m.plane()
    save(m, "bamboo_chair")


def _printed(m, x, y, a, size):
    """A banana leaf in flat relief on the current plane."""
    sprig(m, x, y, -.004, a, size, size*.34, "5f9a74", .012)
    m.cord([m.pos(x+cos(a)*size*t, y+sin(a)*size*t, .0085-.007*t*t) for t in (-.9, -.45, 0, .45, .85)], .0035, "a9cfa0", 5, m.n)


def hammock():
    m = Relief()
    # A stand bent from one long ash pole on each side, with feet across it.
    ends = 1.18
    pole = bend([(-ends-.02, .98, 0), (-ends+.06, .62, 0), (-.72, .19, 0), (0, .1, 0), (.72, .19, 0), (ends-.06, .62, 0), (ends+.02, .98, 0)], 7)
    first = len(m.points)
    m.sweep([(p, .046-.012*abs(2*i/(len(pole)-1)-1)**3, .92+.1*(i % 2)*.5) for i, p in enumerate(pole)], OAK, 16, Z)
    grained(m, first, "board", .3)
    for s in (-1, 1):
        beam(m, (.62*s, .05, -.42), (.62*s, .05, .42), .1, .085, WALNUT, .3+.2*s, "lengthwise", Y)
        for z in (-.37, .37):
            ball(m, (.62*s, .035, z), (.06, .035, .045), "6b4430", 16)
        ball(m, (s*(ends+.02), .99, 0), (.05, .05, .05), HONEY, 18)
        for k in range(4):
            m.profile((s*(ends+.005), .885+.022*k, 0), [(-.012, .038, .75), (0, .046, 1), (.012, .038, .8)], ROPE, 18, unit((.12*(-1)**k, 1, .1)), caps=False)
    # The cloth hangs from a spreader at each end.
    reach = .82
    colors = ("e9d6ab", "c4604a", "e9d6ab", "3f7f74", "e9d6ab", "dfa544", "e9d6ab", "3f7f74", "e9d6ab", "c4604a", "e9d6ab")

    def cloth(u, v):
        t = 2*u-1
        w = .3+.03*(1-t*t)
        s = 2*v-1
        y = .39+.3*t*t+(.075+.02*t*t)*s*s*(1-.55*t*t)
        return reach*t, y+.004*sin(19*u+3*v), -w*s

    def weave(u, v):
        thread = .035*sin(u*330)*sin(v*210)
        edge = min(u, 1-u)
        band = .1*(sin(u*tau*9) > .93)
        return mul(paint(colors[min(int(v*len(colors)), len(colors)-1)]), .95+thread-band-.12*smooth(.02, 0, edge))
    first = len(m.points)
    sheet(m, 80, 77, cloth, weave, False, back=.012)
    for v in (0, 1):
        piping(m, [cloth(i/60, v) for i in range(61)], "f3e4c3", .011, False)
        # A fringe along both edges.
        for i in range(2, 59):
            p = cloth(i/60, v)
            out = -1 if v else 1
            m.sweep([(p, .006, .9), (add(p, (.004*sin(i), -.035, .014*out)), .0055, 1), (add(p, (.008*sin(2.3*i), -.08, .012*out)), .0065, 1.05), (add(p, (.009*sin(2.3*i), -.09, .012*out)), .002, .9)], "f3e4c3", 5, X)
    plainly(m, first)
    for s in (-1, 1):
        y = cloth(0, .5)[1]
        turned(m, (s*(reach+.02), y+.025, -.35), (s*(reach+.02), y+.025, .35), .022, HONEY, [(0, .7, .85), (.04, 1.1, 1), (.5, 1, 1), (.96, 1.1, 1), (1, .7, .85)], .4, way="lengthwise")
        first = len(m.points)
        for i in range(7):
            z = -.3+.1*i
            m.cord(bend([(s*(reach+.02), y+.03, z), (s*(reach+.13), y+.07+.02, z*.55), (s*(ends-.03), .92, z*.04)], 3), .007, ROPE, 6, Y)
        plainly(m, first)
    cushion(m, (-.56, .625, 0), (.3, .13, .38), "3f7f74", spin(Z, -.62), seed=2, button=MUSTARD)
    save(m, "hammock")


def teacup_chair():
    m = Relief()
    high = .82

    def rim(a):
        """The front of the cup is broken out. 0 is the front."""
        away = abs((a+pi) % tau-pi)
        step = smooth(.52, .78, away)
        return .46+(high-.46)*step+.02*sin(11*a)*(1-step)*smooth(.0, .3, away)

    def side(y):
        t = max(0, min(1, (y-.09)/(high-.09)))
        return .235+.245*t**.55+.03*smooth(.85, 1, t)

    def cup_out(u, v):
        a = v*tau
        y = .075+(rim(a)-.075)*u
        r = side(y)*(.72+.28*smooth(0, .12, u))
        return r*sin(a), y, r*cos(a)

    glaze = paint("f3ead6")

    def outer(u, v):
        a = v*tau
        y = .075+(rim(a)-.075)*u
        # Two painted bands, and a gold one where the lip begins.
        c = glaze
        for low, wide, color in ((.135, .014, "5f7f93"), (high-.05, .016, "5f7f93")):
            c = mix(c, paint(color), smooth(wide+.006, wide, abs(y-low)))
        return mul(c, .86+.18*u+.02*sin(9*a+5*u))
    sheet(m, 62, 120, cup_out, outer)

    def cup_in(u, v):
        a = v*tau
        x, y, z = cup_out(1, v)
        k = min(1, u*8)
        y2 = y+.012*sin(pi*k)-(y-.33)*max(0, (u-.125)/.875)
        r = (side(y2)-.034*k)
        return r*sin(a), y2, r*cos(a)
    sheet(m, 34, 120, cup_in, lambda u, v: mul(glaze, 1.03-.24*u))
    # The broken edge was mended with gold.
    edge = []
    for i in range(44):
        a = -.86+1.72*i/43
        y = rim(a)
        edge.append(((side(y)-.016)*sin(a), y+.008, (side(y)-.016)*cos(a)))
    m.sweep([(p, .0125, 1+.06*sin(4*i)) for i, p in enumerate(edge)], "e0b04a", 9, Y)
    for start, path in ((.84, ((0, .78), (.05, .7), (.02, .63), (.05, .59))),):
        crack = bend([((side(y)+.002)*sin(start+d), y, (side(y)+.002)*cos(start+d)) for d, y in path], 4)
        m.sweep([(p, .006*(1-.6*i/len(crack)), 1) for i, p in enumerate(crack)], "e0b04a", 7, Y)
    # Foot, saucer and handle.
    m.profile(O, [(.03, .19, .75), (.045, .2, .95), (.07, .175, .9), (.09, .172, .95), (.12, .15, .9)], "f3ead6", 48, caps=False)
    plate = [(0, .24, .66), (.004, .27, .8), (.02, .3, .95), (.045, .46, 1), (.055, .51, 1.03), (.057, .517, 1.03), (.0625, .54, 1.04), (.0645, .547, 1.05), (.07, .565, 1.08), (.072, .55, 1.08), (.056, .47, 1.0), (.036, .33, .96), (.034, .003, .9)]
    m.profile(O, plate, "f3ead6", 72, deform=lambda p, a, i, c: (p, mix(c, paint("5f7f93"), .85 if i in (7, 8) else 0)))
    handle = bend([(.44, .7, -.1), (.6, .74, -.14), (.7, .62, -.165), (.66, .45, -.155), (.52, .35, -.125), (.4, .325, -.1), (.32, .33, -.08)], 6)
    m.sweep([(p, .036+.012*(abs(i/(len(handle)-1)-.5)*2)**2, .92+.1*sin(pi*i/len(handle))) for i, p in enumerate(handle)], "f3ead6", 16, Z)
    # Roses painted around the bowl.
    for i in range(8):
        a = 1.05+i*(tau-2.1)/7
        y = .5+.025*(-1)**i
        r = side(y)
        m.plane((r*sin(a), y, r*cos(a)), (cos(a), 0, -sin(a)), unit((.28*sin(a), 1, .28*cos(a))))
        for k in range(3):
            b = .6+k*2.2+i
            sprig(m, .06*cos(b), .06*sin(b), -.003, b, .04, .018, ("7d9a5a", "93ad68", "6d8b50")[k], .01)
        c = ("cf6f66", "dd9a80")[i % 2]
        for ring, (q, count, size) in enumerate(((.03, 6, .027), (.014, 4, .02))):
            for k in range(count):
                b = k*tau/count+ring*.5+i
                sprig(m, q*cos(b), q*sin(b), .004+.006*ring, b+pi/2, size, size*.7, c, .012)
        sprig(m, 0, 0, .02, 0, .012, .012, "b9504a", .008)
    m.plane()
    plainly(m, 0)
    # Something soft to sit on.
    m.profile(O, [(.32, .3, .6), (.34, .335, .7), (.345, .003, .7)], "d9c9a4", 40)
    plainly(m, 0)
    pad(m, (0, .4, .0), (.335, .04, .335), "c9715a", r=.035, puff=.04, n=(24, 5, 24), shape=lambda p, q: (p[0]*sqrt(1-.5*q[2]**2), p[1], p[2]*sqrt(1-.5*q[0]**2)))
    piping(m, [(.337*cos(i*tau/70), .4, .337*sin(i*tau/70)) for i in range(70)], CREAM, .01)
    cushion(m, (0, .6, -.265), (.36, .13, .3), "5f7f93", spin(X, pi/2-.24), seed=3)
    sewn(m, (0, .612, -.19), unit((0, .24, 1)), .06, rose_mark)
    clean(m)
    save(m, "teacup_chair")


ALL = (ladder_chair, daisy_chair, leaf_chair, sunflower_stool, acorn_stool, tomato_pouf, wing_chair, patchwork_sofa, high_settle, trunk_chair, pumpkin_chair,
       deck_chair, bamboo_chair, hammock, teacup_chair)

if __name__ == "__main__":
    run(ALL)
