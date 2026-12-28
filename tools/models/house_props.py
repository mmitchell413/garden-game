"""Build the furnishings that belong to a home rather than to a player: the bed, the braces, the name
board over a door, the jar under a beehive's tap and a few fittings.

    blender --background --python tools/models/house_props.py
Add -- NAME [NAME ...] to build only some. Run finish.py -- house/ afterwards.

Parts that take a resident's color are left white, and are dyed in the game.
"""
import sys
from math import cos, pi, sin, tau
from pathlib import Path

import bpy  # noqa: F401  Has to come before mathutils outside Blender.

sys.path.insert(0, str(Path(__file__).resolve().parent))
from boundaries import flower, sprig  # noqa: E402
from cottage import Relief  # noqa: E402
from decorations import beam, board  # noqa: E402
from garden_kit import O, X, Y, Z, add, mul, paint  # noqa: E402
from market import CREAM, oval  # noqa: E402
from outings import sheet, tone, wander  # noqa: E402
from sculpted import GOLDEN, smooth  # noqa: E402

WOOD, HONEY, LINEN = "85593f", "b98352", "f8e6c4"


def save(m, name):
    m.save("house/"+name, normal_overrides=m.normals)


# --- The bed. Its origin is on the floor, and its head is at -Z ---------------------------------

def bed_frame():
    m = Relief()
    for side in (-1, 1):
        m.plane((side*.7, 0, 0), (0, 0, -side), Y)
        # A rail with a gently worn top edge.
        m.slab([(-1.0, .17), (1.0, .17), (1.0, .41), (.5, .425), (0, .418), (-.5, .427), (-1.0, .41)], -.035, .035, WOOD, .018, closed=True)
        m.plane()
        for end in (-1, 1):
            tall = 1.22 if end < 0 else .55
            x, z = side*.694, end*1.025
            rows = [(0, .058, .7), (.03, .074, .9), (.08, .078, 1), (.12, .066, 1), (.15, .07, 1), (tall-.1, .066, 1), (tall-.06, .078, 1.06),
                    (tall-.025, .08, 1.08), (tall, .062, .9)]
            m.profile((x, 0, z), rows, WOOD, 26)
            # A turned acorn on top.
            m.profile((x, tall, z), [(0, .045, .7), (.014, .078, .85), (.035, .085, 1), (.052, .08, 1.05), (.056, .064, .75)], "6f4632", 28,
                      deform=lambda p, a, i, c: (p, mul(c, .9+.16*abs(sin(6*a+(i % 2)*pi/2)))))
            m.profile((x, tall+.05, z), [(0, .062, .8), (.03, .066, 1), (.066, .054, 1.08), (.095, .03, 1.12), (.108, .012, 1.1), (.12, .005, 1)], HONEY, 24)
    # Head: five upright boards under a curved top rail with a carved daisy. Foot: a lower one to match.
    for end, low, high, rise in ((-1, .3, 1.06, .1), (1, .2, .42, .05)):
        z = end*1.025
        for i in range(5):
            x = (i-2)*.252
            top = high+rise*(1-(x/.68)**2)
            m.slab([(x-.121, low), (x+.121, low), (x+.121, top), (x-.121, top)], z-.028, z+.028, (HONEY, "c48e5c", "ad7848")[(i*2+end) % 3], .014, closed=True)
        curve = [(-.66+1.32*k/14, high+rise*(1-((-.66+1.32*k/14)/.68)**2)) for k in range(15)]
        m.slab([(x, y-.03) for x, y in curve]+[(x, y+.06) for x, y in curve[::-1]], z-.052, z+.052, WOOD, .02, closed=True)
        for face in (1, -1):
            m.plane((0, 0, z), (face, 0, 0), Y)
            flower(m, 0, high+rise+.012, .052, .046, CREAM)
            for s in (-1, 1):
                sprig(m, s*.09, high+rise+.008, .051, .25*s, .045, .017, "8fa05c", .01)
                sprig(m, s*.17, high+rise-.002, .05, -.3*s, .036, .014, "a5b36a", .01)
            m.plane()
    save(m, "bed_frame")


PATCHES, LONG = 7, 5


def cover(u, v):
    """The quilt: from hem to hem over the mattress, and from the cuff to the foot."""
    wide = 1.99*(u-.5)
    flat, far = .62, abs(wide)
    bend = .1
    if far < flat:
        x, y = far, .672-.03*(far/flat)**2
    else:
        # Over the edge of the mattress and down, a little away from the rail.
        t = min(1, (far-flat)/(bend*pi/2))
        x = flat+bend*sin(t*pi/2)
        y = .642-bend*(1-cos(t*pi/2))-max(0, far-flat-bend*pi/2)
        x += .035*smooth(.1, .3, far-flat)*(1+.5*sin(v*19+(3 if wide > 0 else 0)))
    z = -.29+1.24*v
    y -= .03*smooth(.93, 1, v)
    return (x if wide > 0 else -x, y, z), (far-flat > .06)


def quilt(name, which, hue):
    m = Relief()
    for i in range(PATCHES):
        for j in range(LONG):
            if (i+j*3) % 5 not in which:
                continue
            kind = (i+j*3) % 5

            def point(v, u):
                a, b = (i+.005+.99*u)/PATCHES, (j+.005+.99*v)/LONG
                p, hangs = cover(a, b)
                # Wadding swells each patch between its seams.
                swell = (1-abs(2*u-1)**3.2)*(1-abs(2*v-1)**3.2)
                puff = .03*swell**.75+.004*wander(9*a, 7*b)-.004
                return add(p, (puff if p[0] > 0 else -puff, 0, 0) if hangs else (0, puff, 0))

            def color(v, u):
                edge = min(u, 1-u, v, 1-v)
                pucker = .05*smooth(.2, .02, edge)*sin(38*(u if min(v, 1-v) < min(u, 1-u) else v)*1.0)
                shade = .72+.3*smooth(0, .16, edge)+pucker+.05*sin(3*u+2*v)
                pattern = 0
                if kind == 1:  # Sprigged cloth.
                    d = min(((u-a)**2+(v-b)**2)**.5 for a in (.2, .5, .8) for b in (.2, .5, .8) if (round(a*10)+round(b*10)) % 2 == 0)
                    pattern = .28*smooth(.07, .035, d)
                elif kind == 3:  # Stripes.
                    pattern = .2*smooth(.1, .35, sin(u*tau*4))
                elif kind == 0:  # Checks.
                    pattern = .13*(sin(u*tau*3) > 0)+.13*(sin(v*tau*3) > 0)
                c = mul(paint(hue[kind]), shade)
                return add(mul(c, 1-pattern), mul(paint("ffffff"), pattern))
            sheet(m, 18, 18, lambda v, u: point(1-v, u), lambda v, u: color(1-v, u), wraps=False)
            # Running stitches just inside each seam.
            for k in range(7):
                for along in (0, 1):
                    t = .12+.76*k/6
                    p, q = ((point(t, .075), point(t+.055, .075)) if along else (point(.075, t), point(.075, t+.055)))
                    m.cord([add(p, (0, .001, 0)), add(q, (0, .001, 0))], .0024, "fff1d4", 5, Y)
    if 2 in which:
        # A stuffed cuff turned down at the top, piped along both edges.
        def roll(v, u):
            p, hangs = cover(.1+.8*u, 0)
            a = tau*v
            fat = 1+.05*sin(u*41)+.05*wander(7*u, 2)
            lift = (.052*sin(a)*fat, 0) if not hangs else (0, .052*sin(a)*fat)
            sign = 1 if p[0] > 0 else -1
            return (p[0]+sign*lift[1], p[1]+.012+lift[0], p[2]-.03-.105*cos(a)*(1-.1*sin(a)))
        sheet(m, 20, 60, lambda v, u: roll(1-v, u), lambda v, u: tone(LINEN, .93-.08*sin(tau*v)+.05*sin(u*41)), wraps=False)
        for s in (-1, 1):
            m.cord([add(roll(.25, .02+.96*k/40), (0, .001, .06*s)) for k in range(41)], .005, "d9a066", 7, Z)
    save(m, name)


def bed_quilts():
    plain = {2: "fbeaca", 4: "d9a566"}
    quilt("bed_quilt_accent", (1, 3), {1: "bfbfbf", 3: "bfbfbf"})
    quilt("bed_quilt_trim", (0,), {0: "bfbfbf"})
    quilt("bed_quilt_plain", (2, 4), plain)


def bed_linen():
    m = Relief()
    # The mattress, with a rolled edge and buttons.
    m.plane(O, X, (0, 0, -1))
    m.slab([(-.63, -.99), (.63, -.99), (.66, -.96), (.66, .96), (.63, .99), (-.63, .99), (-.66, .96), (-.66, -.96)], .39, .565, LINEN, .045, closed=True)
    m.plane()
    for y in (.425, .53):
        m.cord([(-.66, y, .97), (-.66, y, -.97)], .009, "dcb98a", 8, Y)
        m.cord([(.66, y, .97), (.66, y, -.97)], .009, "dcb98a", 8, Y)

    # A pillow that a head has pressed, with piping and a frill.
    def pillow(v, u):
        a, b = tau*u, pi*(v-.5)
        k = (abs(cos(a))**3.4+abs(sin(a))**3.4)**(-1/3.4)
        r = cos(b)**.55
        x, z = .575*k*r*cos(a), .27*k*r*sin(a)
        dent = .055*smooth(.3, 0, ((x+.05)**2+(z*1.5)**2)**.5)*(1 if b > 0 else 0)
        fat = .115*(1-.35*(abs(x)/.6)**3)
        y = fat*sin(b)-dent+.006*wander(8*x, 9*z)*cos(b)
        tilt = .27
        return (x, .69+y*cos(tilt)-z*sin(tilt), -.7+z*cos(tilt)+y*sin(tilt))

    def linen(v, u):
        pleat = sin(26*tau*u)*smooth(.28, .1, abs(v-.5))
        return tone(LINEN, .97+.05*pleat+.05*(v-.5))
    sheet(m, 26, 72, lambda v, u: pillow(1-v, u), lambda v, u: linen(1-v, u))
    m.cord([pillow(.5, k/72) for k in range(73)], .0085, "d9a066", 8, Y)
    save(m, "bed_linen")


# --- Other fittings --------------------------------------------------------------------------

def brace():
    """A curved knee brace. It leans like a post on its own, and the room tilts it."""
    m = Relief()
    m.slab([(-.075, -.615), (.075, -.615), (.082, -.42), (.052, -.2), (.043, 0), (.052, .2), (.082, .42), (.075, .615), (-.075, .615), (-.1, .38), (-.112, 0), (-.1, -.38)],
           -.082, .082, WOOD, .02, closed=True)
    for y in (-.46, .46):
        for z in (-1, 1):
            m.profile((0, y, z*.076), [(0, .026, .8), (.012, .024, 1), (.018, .012, 1.15)], HONEY, 12, axis=(0, 0, z))
    save(m, "brace")


def name_board():
    """The board over a neighbor's door, dyed in the color of their hat. The words go on in the game."""
    m = Relief()
    half, high = .69, .165
    shape = []
    for i in range(48):
        a = tau*i/48
        c, s = cos(a), sin(a)
        k = (abs(c)**6+abs(s)**6)**(-1/6)
        shape.append((half*k*c, high*k*s*(1+.1*cos(a*2)**2*(abs(c) < .8))))
    m.slab(shape, -.05, .03, "c9c2bb", .014, closed=True)
    m.slab([(x*.955, y*.83) for x, y in shape], .02, .042, "ffffff", .012, closed=True)
    for i in range(0, 48):
        x, y = shape[i]
        oval(m, (x*.93, y*.76, .044), (.0075, .0075, .005), "fff0cf", 8)
    for s in (-1, 1):
        m.profile((s*.6, 0, .038), [(0, .03, .7), (.008, .034, .9), (.018, .028, 1), (.024, .012, 1.05)], "fff3dc", 18, axis=Z)
        for t in (-1, 1):
            sprig(m, s*.54, t*.045, .04, s*t*-.6, .034, .013, "fff3dc", .008)
    save(m, "name_board")


def mole_earth():
    """Packed earth behind the stones of the mole road, with roots and pebbles in its face."""
    m = Relief()

    def wall(v, u):
        a = tau*u
        r = 1.42*(1-v**1.0)*(1+.012*sin(9*a))+.001
        return (r*cos(a), 1.05+r*sin(a), 1.4-.05*(v*3 % 1)*.3+.025*wander(5*r*cos(a), 6*r*sin(a)))
    sheet(m, 18, 60, wall, lambda v, u: tone("6b4c37", .85+.16*wander(14*v, 22*sin(tau*u))+.1*sin(26*v)))
    m.profile((0, 1.05, 0), [(.9, 1.4, .7), (1.36, 1.42, .85), (1.4, 1.41, .95)], "6b4c37", 60, axis=Z, caps=False)
    for i in range(26):
        a = i*GOLDEN
        r = 1.36-.3*((i*.618) % 1)
        s = .025+.03*((i*.37) % 1)
        oval(m, (r*cos(a), 1.05+r*sin(a), 1.41), (s*1.2, s*.8, s*.6), ("a08c76", "8c7a6b", "b39e84")[i % 3], 12)
    for i in range(9):
        a = i*tau/9+.3
        path = [((1.41-.09*k)*cos(a+.05*sin(k*1.9+i)), 1.05+(1.41-.09*k)*sin(a+.05*sin(k*1.9+i)), 1.425) for k in range(5)]
        m.sweep([(p, .017*(1-.18*k), .8+.06*k) for k, p in enumerate(path)], "a67d55", 8, Z)
    save(m, "mole_earth")


def hat_band():
    """A folded linen band around the brim of the pointed hat, tied at one side."""
    m = Relief()

    def cloth(v, u):
        a = tau*u
        t = -.026+.052*v
        r = .2335-.3*t+.0085*(1-(2*v-1)**4)+.0022*sin(tau*2.5*v+2*sin(a*2))+.0015*sin(7*a)
        return (r*cos(a), t+.003*sin(3*a), -r*sin(a))
    sheet(m, 14, 72, cloth, lambda v, u: tone("ffffff", .86+.12*(.5+.5*sin(tau*2.5*v+2*sin(tau*u*2)))+.03*sin(40*tau*u)), back=.012)
    at = cloth(.5, .06)
    out = (cos(tau*.06), 0, -sin(tau*.06))
    for s in (-1, 1):
        m.sweep([(add(at, mul(out, .006)), .008, .8), (add(at, mul(out, .016), (0, .018*s, 0)), .015, 1), (add(at, mul(out, .012), (0, .036*s, .012*s)), .013, 1.02),
                 (add(at, mul(out, .006), (0, .043*s, .02*s)), .004, .95)], "ffffff", 12, Z)
    oval(m, add(at, mul(out, .013)), (.013, .014, .013), "f3ece0", 14)
    save(m, "hat_band")


def lighthouse_glass():
    m = Relief()

    def lens(p, a, i, c):
        k = 1+.03*cos(8*a)
        return (p[0]*k, p[1], p[2]*k), mul(c, 1+.1*cos(8*a))
    rows = []
    for k in range(17):
        t = k/16
        rows.append((-1.2+2.4*t, 1.27+.05*sin(pi*t)+.035*abs(sin(t*pi*4)), .84+.2*sin(pi*t)))
    m.profile(O, rows, "ffe39a", 48, deform=lens)
    for i in range(8):
        a = (i+.5)*tau/8
        m.cord([(1.33*cos(a), -1.2, 1.33*sin(a)), (1.36*cos(a), 0, 1.36*sin(a)), (1.33*cos(a), 1.2, 1.33*sin(a))], .05, "8a6a4a", 8, X)
    save(m, "lighthouse_glass")


def lamp_hook():
    """The wrought rod that a stall's lantern hangs from."""
    m = Relief()
    m.sweep([((.0095*.35*cos(k*1.1), -.085+.17*k/22, .0095*.35*sin(k*1.1)), .0105*(1+.12*(k % 2)), .9+.14*(k % 2)) for k in range(23)], "5a4a48", 12, X)
    for y in (-.092, .092):
        m.cord([(.02*cos(a), y+.02*sin(a), 0) for a in (tau*k/16 for k in range(17))], .006, "6d5b56", 9, Z)
    for y in (-.066, .066):
        m.profile((0, y, 0), [(-.007, .012, .8), (-.004, .017, 1), (.004, .017, 1.1), (.007, .012, .9)], "b98a4e", 14)
    save(m, "lamp_hook")


def jar_open():
    """The parts of an open jar that are not clear: a thick foot, a rolled lip and glints down the side."""
    m = Relief()
    m.profile(O, [(0, .09, .75), (.006, .108, .9), (.016, .114, 1), (.02, .108, 1.05), (.014, .06, .95), (.012, .004, .9)], "dfe9dc", 40)
    m.profile((0, .222, 0), [(-.012, .108, .85), (-.006, .117, 1), (.004, .119, 1.06), (.011, .113, 1.1), (.011, .105, 1.05), (.002, .1, .9), (-.01, .102, .8)], "eef2de", 40, caps=False)
    m.profile((0, .2, 0), [(-.004, .1135, .9), (0, .117, 1.08), (.004, .1135, .95)], "e4ecdc", 40, caps=False)
    for a, r in ((.9, .0042), (1.12, .0026), (3.9, .003)):
        m.sweep([((.1165*cos(a), y, .1165*sin(a)), r*k, 1.05) for y, k in ((.04, .2), (.06, .9), (.11, 1), (.16, .9), (.18, .2))], "fbfff2", 8, X)
    save(m, "jar_open")


def jar_honey():
    """The honey in an open jar, one unit tall, with a soft swirl where it lands."""
    m = Relief()

    def fold(p, a, i, c):
        r = (p[0]**2+p[2]**2)**.5
        swirl = max(0, cos(a*2-r*90))*smooth(.1, .02, r) if i > 4 else 0
        light = max(0, cos(a-1))**4*.25
        return p, add(mul(c, 1-light+.12*swirl), mul(paint("ffe08a"), light))
    m.profile(O, [(0, .1, .62), (.04, .108, .72), (.3, .11, .86), (.7, .11, .98), (.96, .109, 1.04), (1, .104, 1.12), (1.005, .08, 1.05), (1.01, .05, 1.08), (1.03, .026, 1.14), (1.06, .008, 1.18)],
              "f5a623", 48, deform=fold)
    save(m, "jar_honey")


def honey_stream():
    """A ribbon of honey that twists as it falls from the tap."""
    m = Relief()
    rows = []
    for k in range(20):
        t = k/19
        rows.append(((.0025*sin(t*11), .153-.306*t, .0025*cos(t*11)), .021-.009*t+.0015*sin(t*23), 1.1-.16*t))
    m.sweep(rows, "ffc04a", 16, X, deform=lambda p, a, i, c: (p, add(mul(c, 1-.5*max(0, cos(a-1))**5), mul(paint("fff0b8"), .5*max(0, cos(a-1))**5))))
    save(m, "honey_stream")


def flower_pot():
    """A thrown clay pot, one unit in radius, with a rolled rim and a brushed band."""
    m = Relief()

    def thrown(p, a, i, c):
        r = (p[0]**2+p[2]**2)**.5 or 1
        k = 1+.008*sin(p[1]*34+a)+.01*sin(3*a+1)
        lime = .3*max(0, wander(3*cos(a)+4*p[1], 3*sin(a), 2))
        band = i in (7, 8)
        c = paint("ecc48e", 1+.08*sin(13*a)) if band else c
        return (p[0]*k, p[1], p[2]*k), add(mul(c, 1-lime), mul(paint("e3b690"), lime))
    m.profile(O, [(0, .6, .6), (0, .68, .7), (.05, .74, .84), (.2, .765, .92), (.4, .8, .97), (.56, .828, 1), (.6, .834, .9), (.62, .85, 1), (.74, .87, 1), (.76, .858, .9), (.95, .9, 1.02), (1.12, .925, .9),
                  (1.15, 1.0, .82), (1.19, 1.05, 1.02), (1.3, 1.065, 1.08), (1.38, 1.05, 1.13), (1.42, 1.0, 1.15), (1.42, .93, 1.08), (1.37, .885, .85), (1.2, .87, .6)], "c06a45", 56, deform=thrown, caps=False)
    save(m, "flower_pot")


if __name__ == "__main__":
    wanted = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    for build in (bed_frame, bed_quilts, bed_linen, brace, name_board, mole_earth, hat_band, lighthouse_glass, lamp_hook, jar_open, jar_honey, honey_stream, flower_pot):
        if not wanted or build.__name__ in wanted:
            build()
