"""Build the tables, the writing desk and what is laid out on them.

See furniture.py for how to run it. "top" in data/pieces.json says where small things can stand.
"""
import sys
from math import atan2, cos, pi, sin, sqrt, tau
from pathlib import Path

import bpy  # noqa: F401  Has to come before mathutils outside Blender.

sys.path.insert(0, str(Path(__file__).resolve().parent))
from boundaries import flower, sprig  # noqa: E402
from cottage import Relief  # noqa: E402
from decorations import ball, beam, bloom, board, flat, hoop, side_on  # noqa: E402
from decorations_finds import cane  # noqa: E402
from decorations_more import put, spin  # noqa: E402
from furniture import apple_mark, clean, fern_mark, wheat_mark  # noqa: E402
from furniture import (BRICK, CREAM, DARK, HONEY, LINEN, MUSTARD, OAK, PINE, ROSE, SAGE, SLATE, STOUT, TAPER, TEAL, TURNED, WALNUT,  # noqa: E402
                       apron, bowed, disc, drawer, daisy_knob, grained, knob, pad, piping, plainly, planks, run, seam_flower, shaped, span, tone,
                       turned, turned_feet, vine)
from garden_kit import O, X, Y, Z, add, cross, mul, paint, sub, unit  # noqa: E402
from gathering import WILLOW, WILLOW_DARK, grass, moss, sawn  # noqa: E402
from outings import bend, blade, sheet, wander  # noqa: E402
from sculpted import GOLDEN, mix, smooth  # noqa: E402
from structures import BRASS, IRON, ROPE, collar, save  # noqa: E402

TONES = (HONEY, "c98a50", "d9a062", "c58448")
# For broad tops, which the sun would bleach.
TOPS = ("b98048", "ad7440", "bd8850", "a96f3a")


def round_table():
    m = Relief()
    r = .56
    planks(m, .72, .055, disc(r), r, 6, TOPS, .1)
    first = len(m.points)
    hoop(m, [(((r+.002)*cos(i*tau/72), .69, (r+.002)*sin(i*tau/72)), .02, 1+.05*(i % 2)) for i in range(72)], OAK, 9)
    plainly(m, first)
    # A wreath of leaves and daisies let into the top.
    first = len(m.points)
    flat(m, .7215)
    for i in range(28):
        a = i*tau/28
        if i % 7 == 0:
            flower(m, .4*cos(a), .4*sin(a), 0, .05, CREAM)
        elif i % 7 not in (1, 6):
            q = .4+.016*(-1)**i
            sprig(m, q*cos(a), q*sin(a), -.002, a+pi/2+.5*(-1)**i, .036, .014, (SAGE, "9db285", "7a9663")[i % 3], .007)
    hoop(m, [((.4*cos(i*tau/80), .7215, .4*sin(i*tau/80)), .003, 1) for i in range(80)], "7a9663", 6)
    plainly(m, first)
    m.plane()
    # One stout stem that spreads into roots, as a tree does.
    first = len(m.points)

    def grow(p, a, i, c):
        k = 1+(.17*max(0, cos(4*a+.4)) if i < 5 else .05*sin(5*a))
        return (p[0]*k, p[1], p[2]*k), mul(c, 1+.06*sin(4*a+i))
    m.profile(O, [(.1, .13, .8), (.15, .11, .9), (.24, .085, 1), (.36, .075, 1), (.46, .08, 1.02), (.55, .11, 1), (.61, .18, .95), (.655, .3, .85), (.665, .32, .7)], OAK, 32, deform=grow, caps=False, soften=True)
    grained(m, first, "upright", .3)
    for i in range(4):
        a = i*tau/4+pi/4-.1
        first = len(m.points)
        way = lambda q, y, w=0: (q*cos(a)-w*sin(a), y, q*sin(a)+w*cos(a))
        m.sweep([(way(-.02, .34), .05, .9), (way(.06, .29), .066, .96), (way(.15, .225), .072, 1.02), (way(.23, .13), .05, 1), (way(.31, .062), .038, .97), (way(.39, .037), .041, 1), (way(.455, .034), .05, 1.04), (way(.5, .03), .036, 1), (way(.515, .026), .01, .9)],
                OAK, 18, Y, deform=lambda p, b, k, c: ((p[0], max(.004, p[1]), p[2]), mul(c, 1+.1*sin(3*b)*(1 < k < 7))), soften=True)
        grained(m, first, "lengthwise" if abs(sin(a)) > .7 else "board", .2*i)
    first = len(m.points)
    m.profile(O, [(.385, .08, .75), (.39, .094, 1), (.42, .096, 1.05), (.426, .08, .8)], TEAL, 28, caps=False)
    m.plane((0, .405, .094), X, Y)
    flower(m, 0, 0, 0, .034, CREAM)
    plainly(m, first)
    m.plane()
    save(m, "round_table")


def farm_table():
    m = Relief()
    planks(m, .74, .06, lambda v: 1.0+.006*sin(9*v), .36, 4, TONES, .15)
    flat(m, .74)
    # Boards across both ends keep the planks level.
    for s in (-1, 1):
        board(m, .955*s, 0, .085, .735, -.062, .006, OAK, .3+.2*s, "lengthwise")
        for z in (-.27, -.09, .09, .27):
            collar(m, (.955*s, .747, z), .0125, .01, WALNUT, Y, 10)
    m.plane()
    apron(m, .62, 1.72, .56, .13, OAK, .032)
    for sx in (-1, 1):
        for sz in (-1, 1):
            turned(m, (.82*sx, 0, .24*sz), (.82*sx, .56, .24*sz), .062, WALNUT, TURNED, .2+.2*sx+.1*sz, 20)
            board(m, .82*sx, .62, .115, .13, .24*sz-.057, .24*sz+.057, WALNUT, .3, "upright")
    beam(m, (-.8, .13, 0), (.8, .13, 0), .07, .05, WALNUT, .5, "board", Y)
    for s in (-1, 1):
        beam(m, (.82*s, .13, -.22), (.82*s, .13, .22), .06, .05, WALNUT, .7, "lengthwise", Y)
    # A vine with sheaves of wheat along the front.
    for s in (1, -1):
        m.plane((0, .62, .282*s), (s, 0, 0), Y)
        vine(m, [(-.62+.062*i, .012*sin(i*1.25)) for i in range(21)], -.001, .034, blooms=((0, -.004, .055, wheat_mark), (-.37, .0, .04, wheat_mark), (.37, .0, .04, wheat_mark)))
    m.plane()
    # A linen runner with a stitched edge hangs over both ends.
    first = len(m.points)
    line = [(-1.045, .5), (-1.04, .62), (-1.03, .72), (-1.0, .753), (-.9, .7565)]+[(-.9+.1*i, .7565) for i in range(1, 18)]+[(.9, .7565), (1.0, .753), (1.03, .72), (1.04, .62), (1.045, .5)]
    count = len(line)-1

    def lie(u, v):
        i = min(int(u*count), count-1)
        t = u*count-i
        x, y = (a*(1-t)+b*t for a, b in zip(line[i], line[i+1]))
        hang = max(0, .74-y)
        return x+.012*sin(9*v+(x > 0)*2)*hang*5, y+.0015*sin(31*x+9*v), -.13*(2*v-1)*(1+.1*hang)

    def linen(u, v):
        s = abs(2*v-1)
        c = paint(LINEN)
        if .74 < s < .84:
            c = paint(TEAL)
        end = min(u, 1-u)*2.55
        if .075 < end < .1 or .12 < end < .13:
            c = paint(BRICK)
        return mul(c, .96+.03*sin(u*700)*sin(v*90))
    sheet(m, 130, 38, lie, linen, False, back=.006)
    for s in (0, 1):
        for i in range(14):
            p = lie(s, (i+.5)/14)
            m.sweep([(p, .006, .95), (add(p, (0, -.03, .002*sin(i*3))), .007, 1), (add(p, (0, -.05, .004*sin(i*3))), .003, 1)], LINEN, 6, X)
    plainly(m, first)
    save(m, "farm_table")


def clover_table():
    m = Relief()
    green, pale = "6f9550", "d3e6a8"
    # Four hearts around one middle make a lucky leaf.
    reach = .235
    for i in range(4):
        a = i*tau/4+pi/4
        way, side = (cos(a), 0, -sin(a)), (sin(a), 0, cos(a))
        m.plane(add(mul(way, .285), (0, .62, 0)), side, way)
        outline = []
        for k in range(40):
            t = k*tau/40
            x = sin(t)**3*1.12
            y = .82*cos(t)-.32*cos(2*t)-.12*cos(3*t)-.05*cos(4*t)
            outline.append((x*reach*1.02, y*reach*1.18+.01))
        first = len(m.points)
        color = (green, "78a058")[i % 2]
        shaped(m, outline, -.045, .003, color, .013, .0, shade=lambda k, b: mul(mix(paint(color), paint(pale), .85*(.6 < k < .7)), 1.04-.08*k))
        for s in (-1, 1):
            for t in (.0, .33, .66):
                m.sweep([(m.pos(s*reach*q*(.35+.5*t), reach*(-.9+q*(.75+.75*t)+.5*t), .0065), .0055*(1-.5*q), 1) for q in (0, .35, .7, 1)], "a9c67c", 6, m.n)
        m.sweep([(m.pos(0, y, .0065), .0065, 1) for y in (-.27, -.1, .05, .13)], "b9d28c", 6, m.n)
        plainly(m, first)
    m.plane()
    first = len(m.points)
    m.profile(O, [(.565, .12, .7), (.575, .15, .85), (.6, .15, .9), (.626, .062, 1), (.63, .045, 1.05), (.631, .002, 1.08)], "8db066", 28)
    # Three stems wind around each other on their way up.
    for i in range(3):
        a0 = i*tau/3
        path = []
        for k in range(26):
            t = k/25
            r = .25*(1-t)**2.4+.035+.06*smooth(.8, 1, t)
            a = a0+2.6*t
            path.append(((r*cos(a), .012+.57*t**.9, r*sin(a)), .034-.008*sin(pi*t), .85+.2*t))
        m.sweep(path, ("5f8a4a", "6c9854", "567f45")[i], 14, X)
        ball(m, (path[0][0][0], .018, path[0][0][2]), (.046, .022, .046), "567f45", 16)
        for t, color in ((.32, green), (.55, "8db066")):
            k = int(t*25)
            p = path[k][0]
            out = unit((p[0], 0, p[2]))
            for turn in (-.75, 0, .75):
                way = spin(Y, turn)(out)
                blade(m, p, add(p, mul(way, .095), (0, .05, 0)), .034, color, curl=.12, heart=.1, veins=2, rows=8, columns=5)
    # A snail that has nowhere to be.
    at = (.2, .628, .2)
    m.sweep([(add(at, (-.055, .008, 0)), .006, .9), (add(at, (-.03, .012, 0)), .015, 1), (add(at, (.02, .014, 0)), .018, 1), (add(at, (.05, .03, 0)), .017, 1.05), (add(at, (.062, .048, 0)), .013, 1.08), (add(at, (.066, .056, 0)), .004, 1.08)], "e3c390", 12, Z, soften=True)
    for z in (-.008, .008):
        m.cord([add(at, (.06, .05, z)), add(at, (.075, .08, z*2))], .003, "e3c390", 6, Z)
        ball(m, add(at, (.076, .083, z*2.1)), (.006, .006, .006), "3a2c30", 8)
    turns = 40
    m.sweep([(add(at, ((.036-.034*i/turns)*cos(i*.36)-.005, .05+(.036-.034*i/turns)*sin(i*.36), 0)), .019-.012*i/turns, .85+.3*i/turns) for i in range(turns)], "b56a4a", 12, Z)
    plainly(m, first)
    save(m, "clover_table")


def toadstool_table():
    m = Relief()
    first = len(m.points)

    def foot(p, a, row, tint):
        k = 1+(.09*sin(3*a+1)+.05*sin(5*a))*(row < 4)
        return (p[0]*k, p[1], p[2]*k), mul(tint, 1+.05*sin(11*a+row))
    m.profile(O, [(-.02, .2, .62), (.04, .2, .85), (.12, .155, .96), (.26, .115, 1), (.42, .105, 1), (.52, .13, .94), (.585, .18, .8)], "ead9b4", 32, deform=foot, soften=True)
    wavy = lambda a: 1+.02*sin(3*a+.6)+.012*sin(7*a)
    m.profile(O, [(.57, .15, .7), (.572, .28, .82), (.575, .42, .9), (.582, .5, .94)], "e2cfa8", 96, caps=False,
              deform=lambda p, a, i, c: ((p[0]*wavy(a), p[1], p[2]*wavy(a)), mul(c, 1+.11*sin(48*a))))
    # Broad and flat on top, with a rim that keeps a teacup from walking off.
    top = [(.582, .5, .72), (.592, .525, .85), (.612, .545, .94), (.64, .55, 1), (.665, .54, 1.04), (.681, .515, 1.05), (.688, .48, 1.03), (.69, .4, 1), (.692, .25, 1.02), (.693, .1, 1.03), (.693, .003, 1.04)]
    m.profile(O, top, "bf4636", 72, caps=False, deform=lambda p, a, i, c: ((p[0]*wavy(a), p[1], p[2]*wavy(a)), mul(c, 1+.03*sin(5*a+i))))
    spots = [(0, 0, .085)]+[(i*tau/5+.4, .25+.03*(-1)**i, .058+.014*sin(4*i)) for i in range(5)]+[(i*tau/9+.1, .41+.02*sin(5*i), .042+.012*sin(3*i)) for i in range(9)]
    for k, (a, q, size) in enumerate(spots):
        flat(m, .69)
        shaped(m, [(q*cos(a)+size*(1+.09*sin(2*b+k)+.05*sin(3*b))*cos(b), q*sin(a)+size*(1+.09*sin(2*b+k)+.05*sin(3*b))*sin(b)) for b in (i*tau/26 for i in range(26))],
               -.003, .0055, "f7ead0", .006, .001, both=False)
    # More spots around the edge, seen from the side.
    for i in range(13):
        a = i*tau/13+.25
        size = .028+.008*sin(5*i)
        way = (cos(a), 0, sin(a))
        m.plane(add(mul(way, .5495*wavy(-a)), (0, .642, 0)), (sin(a), 0, -cos(a)), Y)
        shaped(m, [(size*1.35*cos(b), size*.8*sin(b)) for b in (j*tau/20 for j in range(20))], -.012, .0045, "f7ead0", .005, .002, both=False)
    m.plane()

    def frill(p, a, row, tint):
        k = 1+(.05*sin(9*a) if row in (1, 2, 3) else 0)
        return (p[0]*k, p[1]-(.008*sin(9*a+1) if row in (1, 2, 3) else 0), p[2]*k), tint
    m.profile(O, [(.47, .108, .9), (.44, .16, .96), (.412, .195, 1.08), (.405, .188, .8), (.43, .15, .7), (.445, .11, .6)], "f0e3c2", 54, deform=frill, caps=False)
    # Three small ones beside the stem.
    for x, z, h, r in ((.22, .13, .19, .09), (.29, -.02, .12, .065), (-.24, .06, .14, .07)):
        m.sweep([((x*.94, -.02, z), r*.42, .75), ((x, h*.5, z), r*.27, .95), ((x, h*.9, z), r*.3, .9)], "ead9b4", 12, X)
        m.profile((x, h*.8, z), [(0, r*.4, .7), (0, r*.97, .82), (.012, r, .95), (r*.45, r*.82, 1.02), (r*.72, r*.45, 1.08), (r*.8, r*.03, 1.12)], "c96a44", 22)
    plainly(m, first)
    moss(m, (-.1, .01, .17), .15, 10, .05)
    grass(m, ((-.26, -.12), (.12, .29), (.1, -.27)), .16)
    save(m, "toadstool_table")


def barrel_table():
    m = Relief()
    high = .66
    count = 20
    belly = lambda y: .285+.07*(1-((y-high/2)/(high/2))**2)
    for i in range(count):
        a = i*tau/count
        first = len(m.points)
        shade = .93+.12*(.5+.5*sin(i*5.3))
        half = pi/count*.95
        rings = []
        for k in range(10):
            y = high*k/9
            r = belly(y)
            ring = []
            for u, d in ((-1, 0), (-.8, .01), (0, .015), (.8, .01), (1, 0), (.9, -.04), (-.9, -.04)):
                b = a+u*half
                ring.append(m.point(((r+d)*sin(b), y, (r+d)*cos(b)), paint(("a8744a", "b07b4e", "9c6a42")[i % 3], shade*(.8 if k == 0 else 1)*(1 if d >= 0 else .62))))
            rings.append(ring)
        for low, up in zip(rings, rings[1:]):
            m.strip(low, up)
        m.cap(rings[-1])
        grained(m, first, "upright", (i*.37) % 1)
    first = len(m.points)
    # Dark between the staves.
    m.profile(O, [(.02, belly(0)-.012, .5), (high*.25, belly(high*.25)-.012, .5), (high*.5, belly(high*.5)-.012, .5), (high*.75, belly(high*.75)-.012, .5), (high, belly(high)-.012, .5)], "4a2f22", 40)
    for y in (.06, .2, high-.2, high-.06):
        r = belly(y)
        lean = (belly(y+.02)-belly(y-.02))/2
        m.profile((0, y, 0), [(-.02, r-lean+.012, .6), (-.016, r-lean+.022, .95), (.016, r+lean+.022, 1.12), (.02, r+lean+.012, .85)], "5a5560", 60, caps=False)
        for i in range(5):
            a = i*tau/5+.5+y*3
            ball(m, ((r+.024)*sin(a), y, (r+.024)*cos(a)), (.01, .01, .01), "8a828c", 8)
    plainly(m, first)
    # A round lid, bigger than the barrel, with a rope around its edge.
    planks(m, high+.055, .052, disc(.43), .43, 5, TONES, .3)
    first = len(m.points)
    for strand in range(2):
        hoop(m, [(((.436+.007*cos(i*pi/2+strand*pi))*cos(i*tau/96), high+.028+.007*sin(i*pi/2+strand*pi), (.436+.007*cos(i*pi/2+strand*pi))*sin(i*tau/96)), .0115, .95+.1*(i % 2)) for i in range(96)], ROPE, 7)
    # A brass tap, a cork and an apple painted on the front.
    m.profile((0, .17, belly(.17)+.01), [(0, .034, .7), (.008, .038, 1), (.02, .03, 1.05), (.024, .017, .9), (.09, .017, 1), (.094, .024, 1.05), (.115, .024, 1), (.12, .015, .9)], BRASS, 20, Z, ref=Y)
    m.sweep([((0, .17, belly(.17)+.105), .015, .9), ((0, .15, belly(.17)+.115), .016, 1), ((0, .115, belly(.17)+.116), .0165, 1.05), ((0, .108, belly(.17)+.116), .012, .8)], BRASS, 14, X)
    m.cord([(0, .185, belly(.17)+.105), (0, .22, belly(.17)+.105)], .008, BRASS, 8, X)
    m.cord([(-.032, .222, belly(.17)+.105), (.032, .222, belly(.17)+.105)], .0095, BRASS, 8, Y)
    m.plane((0, .39, belly(.39)+.013), X, Y)
    shaped(m, [(.075*cos(t)*(1+.1*sin(t))-.0, .07*sin(t)-(.012 if abs(t-pi/2) < .2 else 0)) for t in (i*tau/30 for i in range(30))], -.02, .008, BRICK, .008, .012, both=False,
           shade=lambda k, a: mul(paint(BRICK), 1.12-.2*k+.1*max(0, cos(a-2.2))))
    m.cord([m.pos(0, .058, .016), m.pos(.008, .095, .018)], .006, "7a4c30", 7, Z)
    sprig(m, .045, .09, .008, .35, .04, .018, "7d9a5a", .014)
    for s in (-1, 1):
        sprig(m, .125*s, -.02, .0, 1.2 if s > 0 else 1.9, .042, .016, SAGE, .012)
        sprig(m, .11*s, .05, .0, .5 if s > 0 else 2.6, .036, .014, "9db285", .012)
    plainly(m, first)
    m.plane()
    save(m, "barrel_table")


def reel_table():
    m = Relief()
    r, high = .36, .52
    for y0, y1 in ((0, .065), (high-.065, high)):
        first = len(m.points)
        m.profile(O, [(y0, r-.012, .75), (y0+.012, r, .92), (y1-.012, r, 1.02), (y1-.003, r-.006, 1.08), (y1, r-.016, 1.05), (y1, .003, 1)], "c4965a", 64)
        grained(m, first, "board", .3+y0)
    m.profile(O, [(.06, .2, .7), (.075, .17, .9), (.09, .16, 1), (high-.09, .16, 1), (high-.075, .17, .9), (high-.06, .2, .7)], HONEY, 32, caps=False)
    first = len(m.points)
    # Thread wound in layers that cross a little.
    rows = 19
    for i in range(rows):
        y = .082+(high-.164)*i/(rows-1)
        q = .248+.012*sin(pi*i/(rows-1))+.004*sin(3*i)
        tilt = .02*(-1)**i
        hoop(m, [((q*cos(k*tau/54), y+tilt*q*sin(k*tau/54+i), q*sin(k*tau/54)), .0125, 1.0+.05*(k % 2)+.06*sin(i*2.1)) for k in range(54)], ("cf4630", "d9533a", "c03d2a")[i % 3], 8)
    m.profile(O, [(.075, .24, .6), (high-.075, .24, .6)], "8f3d30", 40, caps=False)
    # The loose end is caught in a notch and tied to a button on the floor.
    path = bend([(.2, high-.12, .175), (.27, high-.11, .2), (.325, high-.05, .18), (.352, high-.02, .16), (.375, .36, .17), (.4, .14, .2), (.42, .03, .25), (.4, .018, .36), (.28, .016, .44), (.16, .018, .42)], 6)
    m.sweep([(p, .0105, 1.0+.1*(i % 2)) for i, p in enumerate(path)], "d9533a", 8, Y)
    part = Relief()
    part.profile(O, [(0, .055, .7), (.004, .068, .9), (.015, .074, 1), (.02, .069, 1.08), (.0165, .05, .96), (.0155, .003, 1)], "4c8a80", 32)
    for a in range(4):
        b = a*tau/4+pi/4
        part.profile((.02*cos(b), .0145, .02*sin(b)), [(0, .009, .5), (.0022, .009, .5), (.0024, .001, .5)], "28433f", 10)
    put(m, part, (.12, .022, .4), spin(X, .16))
    # A paper label glued to the top, as every reel has.
    flat(m, high)
    m.profile((0, high-.001, 0), [(0, .17, .95), (.0035, .17, 1), (.0036, .003, 1)], CREAM, 48)
    hoop(m, [((.152*cos(i*tau/60), high+.0035, .152*sin(i*tau/60)), .0035, 1) for i in range(60)], BRICK, 6)
    m.profile((0, high+.002, 0), [(0, .03, .4), (.0022, .03, .42), (.0024, .001, .4)], "5a3a28", 24)
    for i in range(10):
        a = i*tau/10
        if i % 5 == 0:
            flower(m, .092*cos(a), .092*sin(a), .003, .032, "e6b0a0")
        else:
            sprig(m, .092*cos(a), .092*sin(a), .002, a+pi/2+.4*(-1)**i, .024, .01, SAGE, .005)
    plainly(m, first)
    m.plane()
    save(m, "reel_table")


def split_log_table():
    m = Relief()
    long, deep = .72, .27
    top, thick = .42, .13

    def edge(x, side):
        """How far the slab reaches at one end of a slice, with the wander of a real trunk."""
        return deep*(1-.12*smooth(.45, .75, abs(x)))+.028*sin(5*x+side)+.016*sin(13*x+2*side)
    xs = span(-long, long, 41)
    # The bark below, in one half round.
    first = len(m.points)
    rows = []
    for x in xs:
        row = []
        for k in range(17):
            a = pi*k/16
            w = edge(x, 1) if cos(a) > 0 else edge(x, 4)
            rough = 1+.05*sin(9*a+3*x)+.035*sin(17*a+11*x)
            row.append(m.point((x, top-.022-thick*sin(a)**.8*rough, cos(a)*w*(1+.02*rough)), paint("7d5338", .8+.25*abs(cos(a))+.12*sin(13*a+9*x))))
        rows.append(row)
    for a, b in zip(rows, rows[1:]):
        for k in range(16):
            m.faces += [(a[k], b[k+1], b[k]), (a[k], a[k+1], b[k+1])]
    m.mark("log_bark", first)
    # The sawn face on top, pale at the rim where the sapwood is.
    first = len(m.points)
    rows = []
    for i, x in enumerate(xs):
        row = []
        for k in range(17):
            t = -1+2*k/16
            w = edge(x, 1) if t > 0 else edge(x, 4)
            rim = smooth(.72, .95, abs(t))
            row.append(m.point((x, top-.022*(abs(t) > .99)-.004*rim, t*w), mix(paint("b47c42"), paint("d6b072"), rim)))
        rows.append(row)
    for a, b in zip(rows, rows[1:]):
        for k in range(16):
            m.faces += [(a[k], a[k+1], b[k+1]), (a[k], b[k+1], b[k])]
    grained(m, first, "board", .4)
    # Both ends show their rings.
    for s in (-1, 1):
        x = xs[0] if s < 0 else xs[-1]
        ring = [(x, top-.022, -edge(x, 4)), (x, top-.004, -edge(x, 4)*.97)]+[(x, top, edge(x, 1)*t) for t in (-.8, -.4, 0, .4, .8)]+[(x, top-.004, edge(x, 1)*.97), (x, top-.022, edge(x, 1))]
        ring += [(x, top-.022-thick*sin(a)**.8*1.02, cos(a)*(edge(x, 1) if cos(a) > 0 else edge(x, 4))) for a in (pi*k/14 for k in range(1, 14))]
        first = len(m.points)
        middle = m.point((x+.006*s, top-.03, 0), paint("e0b276"))
        ids = [m.point(p, paint("dba96a", .92)) for p in ring]
        for i in range(len(ids)):
            m.faces.append((middle, ids[i], ids[i-1]) if s < 0 else (middle, ids[i-1], ids[i]))
        for k in range(first, len(m.points)):
            _, y, z = m.points[k]
            m.regions[k] = (30+z/deep, (y-top)/deep)
    # A butterfly key keeps a crack from running on.
    first = len(m.points)
    flat(m, top)
    crack = [(.72, .03), (.6, .045), (.46, .025), (.33, .05), (.22, .035)]
    m.sweep([((x, top-.001, -y), .009*(1-.8*i/4), .6) for i, (x, y) in enumerate(crack)], "6b4027", 7, Y)
    for s in (-1, 1):
        m.slab([(.42, .02), (.42+.055*s, -.018), (.42+.055*s, .092), (.42, .052)][::s], -.01, .004, WALNUT, .003)
    plainly(m, first)
    m.plane()
    # Legs of peeled branch, with the stubs left on.
    for sx in (-1, 1):
        for sz in (-1, 1):
            first = len(m.points)
            path = [((.53*sx, 0, .22*sz), .036, .75), ((.51*sx, .06, .2*sz), .04, .95), ((.485*sx, .17, .175*sz), .035, 1), ((.45*sx, .28, .14*sz), .042, 1), ((.43*sx, .36, .11*sz), .05, .9)]
            m.sweep(path, "b98358", 14, X, soften=True)
            m.sweep([((.485*sx, .17, .175*sz), .018, .9), ((.53*sx, .205, .19*sz), .014, 1), ((.545*sx, .213, .195*sz), .003, 1.1)], "b98358", 9, Y)
            grained(m, first, "upright", .3*sx+.5)
    m.sweep([((-.48, .15, 0), .018, .8), ((-.2, .162, .012), .022, 1), ((.2, .15, -.008), .021, 1), ((.48, .16, 0), .018, .8)], "a9754c", 12, Y, soften=True)
    for s in (-1, 1):
        m.sweep([((.49*s, .155, -.18), .017, .8), ((.49*s, .152, 0), .022, 1), ((.49*s, .155, .18), .017, .8)], "a9754c", 12, Y, soften=True)
    first = len(m.points)
    from cozy import shelf_fungus
    part = Relief()
    shelf_fungus(part, pi/2, .0, 0, .075)
    shelf_fungus(part, pi/2+.3, .0, .06, .05)
    put(m, part, (-.3, top-.085, .19))
    plainly(m, first)
    moss(m, (-.42, top-.06, .2), .07, 7, .035)
    save(m, "split_log_table")


def hall_table():
    m = Relief()
    # Narrow, with a curved front, to stand against a wall.
    front = lambda x: .13+.07*cos(x*2.7)**2
    outline = [(x, -front(x)-.02) for x in span(-.52, .52, 17)]+[(.52, .185), (-.52, .185)]
    flat(m, .8)
    first = len(m.points)
    m.slab(outline, -.045, 0, HONEY, .013, closed=True)
    grained(m, first, "board", .3)
    m.plane()
    bowed(m, span(-.47, .47, 17), lambda x: .62-.035*cos(x*3.3)**2+.035*cos(x*13)*.5, lambda x: .757, lambda x: front(x)-.018, .03, OAK, .6)
    board(m, 0, .68, .95, .15, -.175, -.15, OAK, .2)
    for s in (-1, 1):
        side_on(m, .465*s)
        board(m, .03, .685, .27, .14, -.015, .015, OAK, .4, "lengthwise")
    m.plane()
    # Legs that curve out and in again, and end in a small paw of leaves.
    for sx in (-1, 1):
        for z, out in ((.115, 1), (-.15, .25)):
            path = [((.46*sx, .76, z), .038, .95), ((.475*sx, .66, z+.014*out), .043, 1), ((.47*sx, .5, z+.012*out), .032, 1), ((.45*sx, .3, z-.006*out), .023, 1), ((.445*sx, .13, z), .02, .98),
                    ((.46*sx, .05, z+.02*out), .026, .95), ((.465*sx, .012, z+.03*out), .03, .8)]
            first = len(m.points)
            m.sweep(path, OAK, 14, X, soften=True)
            grained(m, first, "upright", .3+.2*sx+z)
    # A low shelf of willow rods.
    for i in range(9):
        z = -.13+.03*i
        m.cord([(-.45, .2, z), (0, .194, z), (.45, .2, z)], .0125, (WILLOW, "c49c58")[i % 2], 9, Y)
    for x in (-.3, 0, .3):
        m.cord([(x, .183, -.15), (x, .183, .13)], .011, WILLOW_DARK, 8, X)
    first = len(m.points)
    z = front(0)
    m.plane((0, .68, z-.004), X, Y)
    shaped(m, [(.15*cos(t), .05*sin(t)) for t in (i*tau/30 for i in range(30))], -.01, .008, TEAL, .006, .002, both=False)
    for s in (-1, 1):
        fern_mark(m, .008*s, -.004, .009, .12, s)
    ball(m, m.pos(0, 0, .01), (.014, .014, .009), "e9ae3c", 14)
    plainly(m, first)
    # A bowl for the keys, and two letters for the post.
    m.plane()
    first = len(m.points)
    m.profile((-.32, .8, .0), [(0, .045, .7), (.006, .055, .9), (.03, .085, 1), (.05, .1, 1.08), (.053, .096, 1.1), (.032, .075, .85), (.014, .045, .75), (.012, .002, .75)], "5f7f93", 32)
    for turn, x, z, y, color in ((.3, -.16, .05, .8, "e2b8a0"), (-.2, -.14, .03, .807, "f3e4c3")):
        m.plane((x, y, z), (cos(turn), 0, -sin(turn)), (-sin(turn), 0, -cos(turn)))
        m.slab([(-.06, -.04), (.06, -.04), (.06, .04), (-.06, .04)], 0, .006, color, .002, closed=True)
        m.cord([m.pos(-.058, .038, .0065), m.pos(0, -.004, .007), m.pos(.058, .038, .0065)], .002, "c9a87c", 5, Y)
        ball(m, m.pos(0, -.004, .007), (.011, .004, .011), BRICK, 12)
    m.plane()
    for i in range(3):
        a = .6+i*1.9
        p = (-.32+.03*cos(a), .826+.006*i, .03*sin(a))
        hoop(m, [(add(p, (.016*cos(t), 0, .016*sin(t))), .0045, 1) for t in (k*tau/14 for k in range(14))], BRASS, 6)
        q = add(p, (.07*cos(a+.5), .024, .07*sin(a+.5)))
        m.cord([add(p, (.015*cos(a+.5), .004, .015*sin(a+.5))), q], .0048, BRASS, 7)
        ball(m, q, (.009, .006, .009), BRASS, 8)
    plainly(m, first)
    save(m, "hall_table")


def parasol_table():
    m = Relief()
    # The table is a round of slats on three legs, and the parasol is one big hollyhock turned over.
    planks(m, .72, .045, disc(.52), .52, 7, ("e9dcc0", "dfd0b0"), .1, gap=.009)
    m.regions.clear()
    plainly(m, 0)
    first = len(m.points)
    m.profile(O, [(.655, .5, .7), (.66, .515, .9), (.678, .515, .95), (.682, .5, .8)], TEAL, 60)
    hoop(m, [((.524*cos(i*tau/72), .7, .524*sin(i*tau/72)), .016, 1) for i in range(72)], TEAL, 9)
    plainly(m, first)
    for i in range(3):
        a = i*tau/3+pi/2
        path = bend([(.44*cos(a), 0, .44*sin(a)), (.34*cos(a), .16, .34*sin(a)), (.2*cos(a), .36, .2*sin(a)), (.26*cos(a), .56, .26*sin(a)), (.36*cos(a), .67, .36*sin(a))], 5)
        first = len(m.points)
        m.sweep([(p, .027+.006*(k in (0, 1)), .85+.18*k/len(path)) for k, p in enumerate(path)], TEAL, 12, Y)
        ball(m, (.445*cos(a), .018, .445*sin(a)), (.045, .02, .045), "2f655d", 16)
        curl = [(.228*cos(a)+.05*(1-t/22)*cos(a)*cos(t*.45), .2+.05*(1-t/22)*sin(t*.45), .228*sin(a)+.05*(1-t/22)*sin(a)*cos(t*.45)) for t in range(18)]
        m.sweep([(p, .0095, 1) for p in curl], TEAL, 8, Y)
        plainly(m, first)
    first = len(m.points)
    m.profile(O, [(.31, .05, .7), (.32, .075, .95), (.38, .078, 1), (.39, .05, .8)], "2f655d", 26)
    m.profile(O, [(.02, .035, .7), (.32, .03, 1), (1.98, .026, 1.02), (2.02, .02, 1)], "cfa066", 18)
    m.profile(O, [(.715, .05, .8), (.722, .056, 1), (.735, .054, 1.1), (.738, .03, .9)], BRASS, 24)
    plainly(m, first)

    # Eight gores of canvas with a scalloped edge.
    gores = 8

    def canvas(u, v, low=0.0):
        a = v*tau
        k = abs(sin(gores*a/2))
        r = .98*u*(1-.055*k*u)
        y = 2.0-.36*u**1.7-.035*k*u*u
        return r*cos(a), y-low, -r*sin(a)

    def cloth(u, v):
        g = v*gores
        c = paint((CREAM, "c9604c")[int(g) % 2])
        k = min(g-int(g), 1-(g-int(g)))
        edge = .13*smooth(.05, 0, k)
        return mul(c, .97+.05*u-edge+.02*sin(190*u)*sin(300*v))
    first = len(m.points)
    sheet(m, 22, 128, lambda u, v: canvas(.02+.98*u, v), cloth, back=.014)

    def valance(u, v):
        x, y, z = canvas(1, v)
        g = (v*gores*3) % 1
        drop = .055+.045*sin(pi*g)**.6
        k = 1+.012*u
        return x*k, y+.014-(drop+.014)*u, z*k
    sheet(m, 5, 288, valance, lambda u, v: mul(paint((CREAM, "c9604c")[int(v*gores) % 2]), .92+.1*u), back=.01)
    m.sweep([(add(valance(1, i/288), (0, .0, 0)), .0085, 1) for i in range(289)], TEAL, 7, Y)
    for i in range(gores):
        a = i*tau/gores
        path = [add(canvas(u, i/gores), (0, -.024, 0)) for u in (.06, .3, .6, .97)]
        m.sweep([(p, .0095, .9) for p in path], "cfa066", 7, Y)
        m.sweep([((.03*cos(a), 1.6, -.03*sin(a)), .008, .9), (add(canvas(.52, i/gores), (0, -.03, 0)), .008, 1)], "cfa066", 7, Y)
        p = canvas(1, i/gores)
        ball(m, add(p, (0, -.004, 0)), (.019, .019, .019), BRASS, 12)
    m.profile((0, 1.6, 0), [(-.03, .032, .7), (-.02, .046, .95), (.02, .046, 1), (.03, .032, .8)], "a9754c", 20)
    # A carved bud on top.
    m.profile((0, 1.99, 0), [(0, .05, .8), (.012, .055, 1), (.02, .03, .9), (.03, .036, 1), (.055, .046, 1.03), (.085, .034, 1.08), (.11, .012, 1.12), (.12, .002, 1.1)], MUSTARD, 22,
              deform=lambda p, a, i, c: (p, mul(c, .92+.14*abs(sin(2.5*a)))))
    for i in range(5):
        a = i*tau/5
        blade(m, (.02*cos(a), 2.015, .02*sin(a)), (.085*cos(a), 2.03, .085*sin(a)), .024, SAGE, curl=.2, rows=7, columns=4, veins=2)
    plainly(m, first)
    save(m, "parasol_table")


def writing_desk():
    m = Relief()
    # A table with two drawers and a low gallery of pigeonholes at the back.
    planks(m, .7, .045, lambda v: .62, .31, 3, TONES, .25)
    apron(m, .59, 1.16, .54, .16, OAK, .03)
    for sx in (-1, 1):
        for sz in (-1, 1):
            turned(m, (.545*sx, 0, .235*sz), (.545*sx, .655, .235*sz), .042, OAK, TURNED, .3+.2*sx+.1*sz)
    for x in (-.255, .255):
        drawer(m, x, .592, .44, .115, .27, TEAL, .2, lambda m, at: knob(m, at, .024))
    m.cord([(-.54, .12, -.23), (.54, .12, -.23)], .018, WALNUT, 10, Y)
    for s in (-1, 1):
        m.cord([(.545*s, .12, -.23), (.545*s, .12, .23)], .018, WALNUT, 10, X)
    # The gallery.
    back, y0, y1 = -.3, .7, .98
    board(m, 0, .84, 1.16, .28, back, back+.02, "a9643f", .4)
    for i, x in enumerate((-.57, -.3, -.03, .24, .57)):
        first = len(m.points)
        side_on(m, x)
        m.slab([(.3, y0+.002), (.3, y1), (.17, y1), (.13, y1-.06), (.12, y0+.07), (.1, y0+.002)][::-1], -.011, .011, OAK, .005, closed=True)
        grained(m, first, "upright", .2*i)
        m.plane()
    board(m, 0, .845, .56, .018, back+.02, -.14, HONEY, .2)
    flat(m, y1+.012)
    first = len(m.points)
    m.slab([(-.6, .13), (.6, .13), (.6, .32), (-.6, .32)], -.018, .008, HONEY, .008, closed=True)
    grained(m, first, "board", .7)
    m.plane()
    drawer(m, .405, .765, .3, .1, -.135, "b9503c", .1, lambda m, at: knob(m, at, .016))
    first = len(m.points)
    # Letters, rolled plans and seed packets in the pigeonholes.
    for k, (x, y, w, h, color, lean) in enumerate(((-.5, .86, .1, .085, "f3e4c3", .1), (-.41, .86, .09, .075, "e2b8a0", -.14), (-.19, .86, .12, .08, "f3e4c3", .06), (-.44, .705, .13, .1, "c9d3b0", .05), (-.2, .705, .1, .11, "f0dfb8", -.08))):
        m.plane((x, y, -.2+.012*k % .03), (cos(lean), sin(lean), 0), (-sin(lean), cos(lean), 0))
        m.slab([(-w/2, 0), (w/2, 0), (w/2, h), (-w/2, h)], -.004, .004, color, .002, closed=True)
        if k in (0, 2):
            m.cord([m.pos(-w/2, h, .005), m.pos(0, h*.45, .006), m.pos(w/2, h, .005)], .0022, "c9b48c", 5, Z)
            ball(m, m.pos(0, h*.45, .006), (.01, .01, .004), BRICK, 10)
        if k in (3, 4):
            flower(m, 0, h*.55, .005, .024, ("d98a7c", MUSTARD)[k-3])
    m.plane()
    for i, (x, y) in enumerate(((.02, .735), (.09, .735), (.055, .79), (.16, .74), (.13, .8))):
        color = ("f3e4c3", "ead5a8", "f0dfb8")[i % 3]
        m.profile((x, y, -.285), [(0, .027, .8), (.15, .027, 1), (.1505, .02, 1.05), (.145, .017, .6), (.1445, .001, .5)], color, 18, Z, ref=Y)
        m.profile((x, y, -.2), [(-.008, .0275, .9), (0, .031, 1), (.008, .0275, .9)], BRICK, 18, Z, ref=Y, caps=False)
    # Ink, a quill, an open notebook and a candle stub.
    at = (.33, .7, .02)
    m.profile(at, [(0, .04, .7), (.006, .048, .95), (.04, .05, 1), (.055, .034, 1.02), (.062, .024, 1), (.078, .024, 1.05), (.082, .028, 1.1), (.086, .026, 1.1), (.084, .018, .6), (.07, .016, .3)], "3f5f78", 26, caps=False)
    m.profile(at, [(.068, .018, .3), (.0685, .001, .3)], "26303c", 14)
    root, tip = add(at, (0, .05, 0)), add(at, (.12, .33, -.07))
    m.sweep([(root, .004, .9), (add(mul(root, .5), mul(tip, .5), (.012, 0, 0)), .0045, 1), (tip, .002, 1)], "f0e6cc", 7, Z)
    for s, wide in ((-1, .04), (1, .028)):
        def vane(t, v):
            u = .28+.72*t
            p = add(mul(root, 1-u), mul(tip, u), (.012*4*u*(1-u), 0, 0))
            w = wide*sin(pi*min(1, .08+.92*t**.8))**.7*(1-.35*max(0, 1-abs(t-.45)*22)*v)
            return add(p, mul(unit((-.85, .36, 0)), -s*w*v), (0, .02*v*(1-t), .006*v*s))
        sheet(m, 40, 5, vane if s < 0 else lambda t, v: vane(t, 1-v), lambda t, v: mul(paint("f7f0df" if s < 0 else "e6dcc4"), .9+.1*sin(t*120+v*9)), False, back=.002)
    turn = .12
    u, w = (cos(turn), 0, -sin(turn)), (sin(turn), 0, cos(turn))
    for s in (-1, 1):
        def page(a, b, lift=0):
            x = s*.145*a
            y = .7115+.017*sin(pi*min(1, a*1.05))**.8*(1-.25*a)
            return add((-.08, y, .07), mul(u, x), mul(w, .2*(b-.5)))
        ink = lambda a, b: mul(paint("7a6a68" if .16 < a < .86 and .12 < b < .86 and (b*11) % 1 < .3 and sin(a*37+int(b*11)*5) > -.55 and not (s > 0 and b < .5) else "f6ebd2"), 1-.12*(1-smooth(0, .12, a)))
        sheet(m, 40, 44, page if s > 0 else page, ink, False, back=.012) if s < 0 else sheet(m, 40, 44, lambda a, b: page(1-a, b), lambda a, b: ink(1-a, b), False, back=.012)
        m.plane(add((-.08, .702, .07), mul(u, s*.076)), u, mul(w, -1))
        m.slab([(-.08, -.108), (.08, -.108), (.08, .108), (-.08, .108)], -.004, .006, "8a4f3a", .003, closed=True)
    # A sketch of a sprout on the other page.
    m.plane(add((-.08, .7335, .07), mul(u, .072)), u, mul(w, -1))
    m.cord([m.pos(0, .01, 0), m.pos(.004, .04, 0), m.pos(0, .065, -.0)], .0025, "6d8b50", 5, Y)
    sprig(m, .02, .066, -.001, .5, .022, .01, "7d9a5a", .004)
    sprig(m, -.02, .062, -.001, pi-.5, .022, .01, "93ad68", .004)
    m.plane()
    at = (.5, .7, .08)
    m.profile(at, [(0, .05, .7), (.005, .062, .95), (.012, .066, 1.05), (.014, .058, .95), (.009, .035, .9)], BRASS, 26)
    m.profile(at, [(.008, .028, .8), (.075, .027, 1), (.085, .024, 1.08), (.083, .015, .95), (.081, .002, .9)], "f4d79a", 20, deform=lambda p, a, i, c: ((p[0], p[1]+(.006*sin(2*a) if i == 2 else 0), p[2]), c))
    m.cord([add(at, (0, .08, 0)), add(at, (.002, .1, 0))], .003, "3a2c30", 6)
    m.sweep([(add(at, (.026, .08, .005)), .006, 1), (add(at, (.029, .05, .006)), .0065, 1), (add(at, (.029, .035, .006)), .008, 1.05), (add(at, (.028, .028, .006)), .002, 1)], "f4d79a", 7, X)
    plainly(m, first)
    save(m, "writing_desk")


def bamboo_table():
    m = Relief()
    pale, deep = "d9b56a", "c39a50"
    half, deepness, high = .48, .33, .5
    first = len(m.points)
    for sx in (-1, 1):
        for sz in (-1, 1):
            cane(m, (.41*sx, 0, .26*sz), (.41*sx, high, .26*sz), .036, pale, 2+sx+3*sz)
            # A thin cane runs up to the top on the slant.
            cane(m, (.41*sx, .24, .26*sz), (.2*sx, high-.03, .27*sz), .014, deep, sx, .2, 9, (False, False))
            cane(m, (.41*sx, .24, .26*sz), (.41*sx, high-.03, .08*sz), .014, deep, sz, .2, 9, (False, False))
    for s in (-1, 1):
        cane(m, (-half-.02, high-.01, .27*s), (half+.02, high-.01, .27*s), .027, deep, 5+s)
        cane(m, (.41*s, high-.05, -deepness), (.41*s, high-.05, deepness), .025, deep, 8+s)
        cane(m, (-.45, .14, .26*s), (.45, .14, .26*s), .019, deep, 3+s)
        cane(m, (.41*s, .18, -.3), (.41*s, .18, .3), .019, deep, 6+s)
    # The top: split canes laid close, their round side up.
    count = 13
    for i in range(count):
        z = -deepness+2*deepness*(i+.5)/count
        r = deepness/count*1.02
        part = Relief()
        cane(part, (-half-.03+.012*sin(5*i), 0, 0), (half+.03+.012*sin(7*i), 0, 0), r, (pale, "cfa85c", "e0c07c")[i % 3], i*3, .26, 12)
        part.points = [(x, y*.62, zz) for x, y, zz in part.points]
        put(m, part, (0, high+.012, z))
    # Woven shelf below.
    for i in range(10):
        z = -.225+.05*i
        m.sweep([((-.4+.05*k, .165+.006*(-1)**(k+i), z), .021, .92+.1*((k+i) % 2)) for k in range(17)], ("cda766", "c49c58")[i % 2], 7, Y, deform=lambda p, a, row, c: ((p[0], .165+(p[1]-.165)*.6, p[2]), c))
    for i in range(16):
        x = -.375+.05*i
        m.sweep([((x, .165+.006*(-1)**(k+i+1), -.25+.05*k), .02, .92+.1*((k+i) % 2)) for k in range(11)], ("b98f4c", "d6b571")[i % 2], 7, Y, deform=lambda p, a, row, c: ((p[0], .165+(p[1]-.165)*.6, p[2]), c))
    for sx in (-1, 1):
        for sz in (-1, 1):
            for y in (high-.05, .15):
                for k in (-1, 0, 1):
                    m.profile((.41*sx, y+.018*k, .26*sz), [(-.01, .038, .75), (0, .0445, 1), (.01, .038, .8)], "8a6a38", 16, unit((.3*k*sx, 1, .3*sz*k)), caps=False)
    # A shell on the shelf.
    from decorations_finds import whelk
    whelk(m, (.18, .21, .1), unit((.8, .25, .5)), .05, ("f3dfc2", "dba58a", "c98a6c"))
    plainly(m, first)
    # And half a coconut somebody drank from.
    first = len(m.points)
    at = (-.14, .182, .1)
    m.profile(at, [(0, .03, .7), (.01, .05, .85), (.035, .068, .97), (.062, .07, 1), (.07, .066, 1.05)], "7a5236", 28, caps=False, deform=lambda p, a, i, c: (p, mul(c, 1+.12*sin(21*a+2*i))))
    m.profile(at, [(.07, .067, 1.02), (.0705, .054, 1.05), (.05, .05, .95), (.0485, .002, .95)], "f7ecd2", 28, caps=False)
    m.cord([add(at, (.01, .05, 0)), add(at, (.05, .15, .01))], .0065, "c4604a", 8, Z)
    plainly(m, first)
    save(m, "bamboo_table")


ALL = (round_table, farm_table, clover_table, toadstool_table, barrel_table, reel_table, split_log_table, hall_table, parasol_table, writing_desk, bamboo_table)

if __name__ == "__main__":
    run(ALL)
