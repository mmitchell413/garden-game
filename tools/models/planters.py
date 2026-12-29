"""Build the planters that hold any flower: log trough, hanging flower basket, pedestal urn, square tub,
rowboat planter, three-step pot stand, stone sink and flower box.

    python tools/models/planters.py [-- NAME ...]

then finish.py with the same names, and paint_marks.py for those that take paint. See docs/modeling.md.

The flowers are not in the models. PLANTED in src/world/piece_model.gd says where they stand, just above
the soil, and the greenery here leaves room for them.
"""
import sys
from math import cos, pi, sin, tau
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from garden_buildings import CREAMY, FLOOR, beam, clean_all, spray, stone  # noqa: E402
from kit.core import O, X, Y, Z, add, mul, unit  # noqa: E402
from kit.files import run, save  # noqa: E402
from kit.marks import plainly  # noqa: E402
from kit.palette import BAMBOO, BARK, CLAY, CREAM, DARK, EARTH, HONEY, IRON, OAK, PALE_WOOD, ROPE, SAGE, WALNUT, WILLOW  # noqa: E402
from kit.place import put, spin  # noqa: E402
from kit.plants import grass, moss_pad  # noqa: E402
from kit.pottery import pot, soil  # noqa: E402
from kit.relief import Relief  # noqa: E402
from kit.rope import weaver, wound  # noqa: E402
from kit.shapes import ball, collar, hoop, rod, skin, soft  # noqa: E402
from kit.wood import board, cane, cut_end, sawn, turned  # noqa: E402
from kit.core import tone  # noqa: E402

GREEN = ("6f9345", "7f9f4e", "5f8540", "86a856")


def chance(a, b):
    """The same number from 0 to 1 for the same spot, for crumbs."""
    return (sin(a*127.1+b*311.7)*43758.5453) % 1


def earth(m, w, d, y, x=0, z=0):
    """Crumbly earth in a rectangular planter."""
    first = len(m.points)

    def point(u, v):
        s, t = 2*u-1, 2*v-1
        return x+s*w/2, y+.016*(1-s**4)*(1-t**4)+.016*(chance(s*w, t*d)-.5), z+t*d/2
    skin(m, max(8, round(w/.028)), max(6, round(d/.028)), point,
         lambda u, v: tone(EARTH, .78+.4*chance(u*w+3, v*d)), Y, wraps=False)
    plainly(m, first)


def fringe(m, spots, long=.13, seed=0, count=5):
    """Leaves around the foot of the flowers. Spots are (x, y, z, outward angle or None)."""
    for i, (x, y, z, a) in enumerate(spots):
        out = (.8*cos(a), .55, .8*sin(a)) if a is not None else (0, 1, 0)
        spray(m, (x, y, z), out, long*(.85+.3*((i*.618+seed*.3) % 1)), count, GREEN, i+seed)


def trailing(m, path, count, long=.075, seed=0):
    """A stem that hangs over the rim, with leaves along it."""
    from kit.place import bend
    line = bend(path, 5)
    rod(m, line, .006, "6b8745", 5, curve=False)
    for i in range(count):
        t = (i+.6)/count*(len(line)-1)
        k = int(t)
        j = min(k+1, len(line)-1)
        p = add(mul(line[k], 1-t+k), mul(line[j], t-k))
        a = i*2.4+seed
        spray(m, p, (cos(a), .2, sin(a)), long*(1.1-.4*i/count), 2, GREEN, i+seed)


def log_trough():
    """Half a log, hollowed out, on two short bolsters."""
    m = Relief()
    r, half, y = .23, .66, .29
    part = Relief()
    bark = len(part.points)

    def wobble(a, z):
        return 1+.04*sin(3*a+1.3)+.025*cos(5*a-1)+.015*sin(6*z+2*a)

    def around(a, k, z):
        return (k*wobble(a, z)*cos(a), y+k*wobble(a, z)*sin(a), z)
    top, low = .32, -pi-.32
    skin(part, 14, 26, lambda u, v: around(top+(low-top)*v, r*(1+.02*sin(5*u)), half*(2*u-1)),
         lambda u, v: tone(BARK, .85+.14*sin(v*40+u*3)*.6+.1*sin(u*9)), ("heart", (0, y+.05, 0)), wraps=False)
    part.mark("log_bark", bark)
    first = len(part.points)
    # The hollow, and the pale rim where it was cut open.
    skin(part, 10, 14, lambda u, v: around(top+.1-(pi+.84)*v, r*.8, (half-.05)*(2*u-1)),
         lambda u, v: tone("c98f58", .55+.35*abs(2*v-1)), ("heart", (0, y-9, 0)), wraps=False)
    part.faces[:] = part.faces
    for s in (0, 1):
        a, b = (top, top+.1) if s == 0 else (low, low-.1+.36)
        a, b = (top, top+.1) if s == 0 else (pi-top, pi-top-.1)
        skin(part, 16, 3, lambda u, v, a=a, b=b: add(around(a+(b-a)*v, r*(1.01-.21*v), half*(2*u-1)), (0, .012*sin(pi*v), 0)),
             lambda u, v: tone("dba468", .9+.12*sin(u*30+v*5)), Y, wraps=False)
    plainly(part, first)
    for s in (-1, 1):
        sawn(part, (0, y, s*half), r*.99, 1.3+s, (0, 0, s), wobble=lambda a: wobble(a, s*half))
        sawn(part, (0, y, s*(half-.055)), r*.95, .4+s, (0, 0, -s), wobble=lambda a: wobble(a, s*half))
        # The end is as thick as a thumb, so close its edge.
        k = len(part.points)
        skin(part, 2, 26, lambda u, v: around(tau*v, r*(.99-.03*u), s*(half-.055*u)), lambda u, v: tone("8b6545", .9), ("heart", (0, y, 0)))
        plainly(part, k)
    for s in (-1, 1):
        beam(part, (-.2, .05, s*.42), (.2, .05, s*.42), .1, .13, WALNUT, .3+s, "board")
    earth(part, .34, 1.18, y+.045)
    put(m, part, O, spin(Y, pi/2))
    fringe(m, [(x, y+.06, z, a) for x, z, a in ((-.52, .1, 2.2), (-.3, .12, 1.6), (-.05, .13, 1.4), (.2, .12, 1.7), (.45, .12, 1), (-.4, -.12, -1.5), (0, -.13, -1.4), (.36, -.12, -1.7), (-.57, 0, pi), (.57, 0, 0))], .14)
    moss_pad(m, (.3, y+.03, r*.93), (.16, .09, .035), 240, 4, .022, .012)
    moss_pad(m, (-.42, y-.1, r*.86), (.1, .07, .035), 140, 7, .022, .012)
    trailing(m, [(-.12, y+.07, .15), (-.14, y+.1, .24), (-.16, y-.02, .29), (-.13, y-.17, .27)], 8)
    trailing(m, [(.5, y+.07, .14), (.53, y+.09, .23), (.54, y-.04, .28)], 6, seed=2)
    grass(m, ((-.5, .24), (.52, -.22), (.12, .26)), .14)
    save(m, "log_trough")


def flower_basket():
    """A round basket on three ropes, below the arm of a tall post."""
    m = Relief()
    px, hx, high = -.36, .1, 1.78
    turned(m, (px, -.08, 0), (px, high, 0), .055, OAK, [(0, 1.15, .8), (.1, 1.1, 1), (.3, 1, 1), (.7, .92, 1), (.96, .95, 1.02), (.985, 1.15, 1.05), (1, .7, 1.1)], .2, 14)
    ball(m, (px, high+.05, 0), (.06, .065, .06), HONEY, 16)
    rod(m, [(px, high-.2, 0), (px+.22, high-.09, 0), (hx+.02, high-.1, 0), (hx+.12, high-.16, 0)], .03, OAK, 12, end=.02)
    rod(m, [(px+.02, high-.52, 0), (px+.13, high-.34, 0), (px+.3, high-.13, 0)], .022, OAK, 10)
    wound(m, (px, high-.2, 0), Y, .055, .011, 4)
    wound(m, (hx, high-.105, 0), X, .032, .009, 3)
    for i in range(4):
        a = tau*i/4+.4
        beam(m, (px, .12, 0), (px+.19*cos(a), -.02, .19*sin(a)), .05, .045, WALNUT, i, face=(-sin(a), .01, cos(a)))
    top, r, deep = .98, .27, .24

    def rim(a, k):
        q = r*(.42+.58*sin(k*pi/2)**.8)
        return hx+q*cos(a), top-deep*(1-k), q*sin(a)
    n = 34
    for row in range(9):
        k = (row+.4)/9
        weaver(m, [rim(i*tau/n, k) for i in range(n)], .017, (WILLOW, "c79a62", "a87846")[row % 3], row, .008, n=6,
               way=lambda p: unit((p[0]-hx, .0001, p[2])), closed=True)
    lining = [[m.point(add(rim(i*tau/n, k), (0, 0, 0)), tone("6e4d31", .7)) for i in range(n)] for k in (.02, .5, .97)]
    for low, up in zip(lining, lining[1:]):
        m.strip(low, up)
        m.strip(up[::-1], low[::-1])
    m.cap(lining[0][::-1])
    m.cap(lining[0])
    for strand in range(2):
        hoop(m, [(add(rim(i*tau/80, 1), (0, .012*sin(i*tau*14/80+strand*pi), 0)), .017, .95+.1*sin(i*tau*14/80+strand*pi)) for i in range(80)], (WILLOW, "c79a62")[strand], 7)
    soil(m, (hx, top-.045, 0), r*.93, .06)
    for i in range(3):
        a = tau*i/3+.5
        rod(m, [add(rim(a, 1), (0, -.01, 0)), (hx+.012*cos(a), high-.2, .012*sin(a))], .008, ROPE, 6, curve=False)
    ball(m, (hx, high-.17, 0), (.022, .03, .022), ROPE, 10)
    fringe(m, [(hx+.2*cos(i*tau/9), top+.0, .2*sin(i*tau/9), i*tau/9) for i in range(9)], .15)
    for i, a in enumerate((.3, 1.3, 2.2, 3.4, 4.4, 5.5)):
        q = lambda k, dy: (hx+r*k*cos(a), top+dy, r*k*sin(a))
        trailing(m, [q(.75, 0), q(1.08, .03), q(1.2, -.1), q(1.13+.06*(i % 2), -.25-.09*(i % 3))], 8+2*(i % 3), .08, i)
    grass(m, ((px-.12, .1), (px+.1, -.14)), .15)
    save(m, "flower_basket")


STONE_GREY = "c2b9a8"


def pedestal_urn():
    """A wide stone urn on a turned foot, with a garland in relief."""
    m = Relief()
    first = len(m.points)
    m.block(0, .04, .5, .16, -.25, .25, STONE_GREY, .03, closed=True)
    m.block(0, .15, .4, .07, -.2, .2, "cfc6b4", .02, closed=True)
    soft(m, (0, .18, 0), [(0, .17, .8), (.03, .18, 1), (.06, .155, .86), (.09, .1, .9), (.2, .075, 1), (.27, .085, .95), (.29, .12, 1.04), (.32, .12, .9), (.34, .09, .85)],
         STONE_GREY, 32, caps=False)

    def fluted(p, a, row, tint):
        k = 1-.05*max(0, cos(14*a))*(1 if 1 < row < 14 else 0)
        return (p[0]*k, p[1], p[2]*k), mul(tint, 1-.16*max(0, cos(14*a))*(1 if 1 < row < 14 else 0)+.03*sin(5*a+row))
    soft(m, (0, .5, 0), [(0, .08, .75), (.03, .15, .85), (.09, .22, .95), (.16, .255, 1), (.19, .25, .9), (.22, .235, .85), (.27, .235, 1), (.31, .28, 1.02), (.335, .325, 1.05),
                         (.36, .33, 1.1), (.372, .305, 1.05), (.35, .27, .75), (.3, .245, .55)], STONE_GREY, 84, deform=fluted, caps=False)
    for i in range(6):
        # Swags of cut-stone leaves between six buttons.
        a0 = tau*i/6
        ball(m, (.262*cos(a0), .745, .262*sin(a0)), (.03, .03, .03), "d8cfbd", 12)
        for j in range(1, 8):
            t = j/8
            a = a0+tau/6*t
            y = .74-.055*sin(pi*t)
            q = .247+.012*sin(pi*t)
            ball(m, (q*cos(a), y, q*sin(a)), (.022, .017, .022), "d3cab8", 8)
    plainly(m, first)
    soil(m, (0, .815, 0), .27, .05)
    fringe(m, [(.2*cos(i*tau/9), .84, .2*sin(i*tau/9), i*tau/9) for i in range(9)], .15)
    for i, a in enumerate((.5, 2.0, 3.7, 5.2)):
        trailing(m, [(.24*cos(a), .85, .24*sin(a)), (.34*cos(a), .885, .34*sin(a)), (.38*cos(a), .8, .38*sin(a)), (.35*cos(a), .66-.05*(i % 2), .35*sin(a))], 8, .075, i)
    moss_pad(m, (.17, .19, .17), (.08, .02, .06), 130, 3, .02, .011)
    grass(m, ((-.28, .18), (.3, -.1), (.1, .3)), .13)
    save(m, "pedestal_urn")


def square_tub():
    """A painted box between four posts, for a doorstep."""
    m = Relief()
    half, high = .27, .52
    for s in range(4):
        part = Relief()
        for i in range(4):
            # Many points, or the shade below the rail would spread over the whole board.
            x, k = -.195+.13*i, len(part.points)
            skin(part, 12, 6, lambda u, v: (x+.063*(2*v-1), .1+.4*u, half-.012*(2*v-1)**6), lambda u, v: tone(CREAMY[(i+s) % 4], 1-.25*(2*v-1)**6), Z, wraps=False)
            part.mark("upright", k, .2*i+s)
        for y in (.11, .49):
            k = len(part.points)
            skin(part, 7, 12, lambda u, v: (.5*(v-.5), y+.036*sin(pi*(u-.5)), half-.012+.03*cos(pi*(u-.5))**.5 if 0 < u < 1 else half-.012), lambda u, v: tone(CREAMY[(s+1) % 4], 1.02), Z, wraps=False)
            part.mark("board", k, y+s)
        # A diamond in the middle of each side.
        part.plane((0, .3, 0), unit((1, 1, 0)), unit((-1, 1, 0)))
        part.block(0, 0, .13, .13, half-.005, half+.014, CREAMY[2], .008)
        part.plane()
        put(m, part, O, spin(Y, s*pi/2))
    for x in (-1, 1):
        for z in (-1, 1):
            beam(m, (x*half, -.03, z*half), (x*half, high+.05, z*half), .08, .08, CREAMY[(x+z) % 4], x+2*z)
            ball(m, (x*half, high+.1, z*half), (.045, .05, .045), CREAMY[0], 18)
            collar(m, (x*half, high+.055, z*half), .036, .02, CREAMY[2], Y, 18)
    earth(m, .5, .5, high-.05)
    fringe(m, [(x, high-.02, z, a) for x, z, a in ((-.17, .18, 2.2), (0, .2, 1.57), (.17, .18, .8), (.2, 0, 0), (.17, -.18, -.8), (0, -.2, -1.57), (-.17, -.18, -2.2), (-.2, 0, pi))], .15)
    trailing(m, [(.1, high-.01, .2), (.12, high+.05, .29), (.12, high-.08, .335), (.09, high-.22, .32)], 8)
    trailing(m, [(-.15, high-.01, .2), (-.16, high+.04, .29), (-.17, high-.1, .33)], 6, seed=3)
    grass(m, ((-.33, .3), (.34, -.2)), .13)
    save(m, "square_tub")


def rowboat_planter():
    """A little rowing boat that has come ashore for good, with an oar against its side."""
    m = Relief()
    part = Relief()
    long, wide, deep = .98, .36, .36

    def hull(u, v, grow=0.0):
        """u from stern to bow, v from the keel up to the gunwale."""
        t = 2*u-1
        beamy = wide*(1-max(0, t)**2.4)*(1-.32*max(0, -t)**2)+grow
        rise = .16*max(0, t)**2+.05*max(0, -t)**2
        x = beamy*sin(v*pi/2)**.75
        return x, .05+rise*(1-.2*v)+(deep-.02)*(1-cos(v*pi/2))**.9+.0, t*long*(1-.06*(1-v)*max(0, t))
    colors = ("8fb3bd", "86aab6", CREAM, "8fb3bd")
    for s in (-1, 1):
        for k in range(4):
            # Each strake laps over the one below it.
            first = len(part.points)
            v0, v1 = k/4, (k+1.12)/4

            def out(u, v, s=s, v0=v0, v1=v1):
                x, y, z = hull(u, min(1, v0+(v1-v0)*v), .018*(1-v))
                return s*x, y, z
            skin(part, 26, 4, out, lambda u, v, k=k: tone(colors[k], .82+.24*v+.03*sin(u*40+k)), (s, -.3, 0), wraps=False)
            plainly(part, first)
        first = len(part.points)
        skin(part, 26, 8, lambda u, v: (s*max(0, hull(u, v)[0]-.03), hull(u, v)[1]+.012, hull(u, v)[2]), lambda u, v: tone("b98a5c", .55+.4*v), (-s, .3, 0), wraps=False)
        plainly(part, first)
        rail = [hull(i/20, 1, .004) for i in range(21)]
        rod(part, [(s*x, y+.008, z) for x, y, z in rail], .023, "b9804c", 10, curve=False)
    rod(part, [(0, hull(1, 1)[1]+.05, hull(1, 1)[2]-.005), (0, .16, long*.965), (0, .06, long*.7), (0, .03, 0), (0, .06, -long*.8)], .025, WALNUT, 10)
    ball(part, (0, hull(1, 1)[1]+.055, long-.005), (.032, .032, .032), PALE_WOOD, 14)
    # The stern, and a seat at each end.
    first = len(part.points)
    ring = [hull(0, i/10) for i in range(11)]
    part.plane((0, 0, -long), (-1, 0, 0), Y)
    part.slab([(x, y) for x, y, z in ring]+[(-x, y) for x, y, z in ring[::-1]][:-1], -.02, .02, CREAM, .008, closed=True)
    part.plane()
    plainly(part, first)
    beam(part, (-.3, .37, .5), (.3, .37, .5), .035, .15, HONEY, .3, "board")
    beam(part, (-.29, .38, -.72), (.29, .38, -.72), .035, .2, HONEY, .6, "board")
    first = len(part.points)

    def bed(u, v):
        t = -.62+1.02*u
        x = hull((t/long+1)/2, .8)[0]-.03
        return (2*v-1)*x, .325+.018*sin(pi*v)*sin(pi*u)+.016*(chance(u, v)-.5), t
    skin(part, 38, 18, bed, lambda u, v: tone(EARTH, .78+.4*chance(u+3, v)), Y, wraps=False)
    plainly(part, first)
    put(m, part, O, spin(Y, pi/2), spin(X, .0))
    fringe(m, [(x, .34, z, a) for x, z, a in ((-.5, .2, 1.6), (-.25, .24, 1.6), (0, .25, 1.6), (.25, .22, 1.4), (-.5, -.2, -1.6), (-.2, -.24, -1.6), (.1, -.24, -1.6), (.32, -.18, -1.3), (-.57, 0, pi), (.38, 0, 0))], .15)
    trailing(m, [(-.1, .35, .24), (-.1, .45, .37), (-.12, .34, .42), (-.1, .18, .36)], 8)
    trailing(m, [(.2, .35, .2), (.23, .45, .34), (.25, .33, .38)], 6, seed=2)
    # An oar leans on the side, a coil of rope and shells lie by the bow.
    rod(m, [(-.62, .02, .52), (.42, .43, .37)], .017, PALE_WOOD, 8, curve=False)
    first = len(m.points)
    m.plane((-.72, -.02, .533), unit((1.04, .41, -.15)), Y)
    m.slab([(-.13, -.045), (.05, -.05), (.12, -.015), (.12, .015), (.05, .05), (-.13, .045)], -.01, .01, "e58a78", .008, closed=True)
    m.plane()
    plainly(m, first)
    for i in range(3):
        hoop(m, [((.75+(.1-.018*i)*cos(j*tau/26), .016+.024*i, .3+(.1-.018*i)*sin(j*tau/26)), .015, .95+.08*(j % 2)) for j in range(26)], ROPE, 7)
    for s in (-1, 1):
        beam(m, (-.5, .035, s*.13), (-.42, .035, s*.13), .08, .16, WALNUT, s, "board")
        beam(m, (.36, .035, s*.12), (.44, .035, s*.12), .08, .16, WALNUT, s, "board")
    from kit.palette import SHELLS
    from kit.shells import scallop
    scallop(m, (.55, .03, .42), (.2, .9, .4), Y if False else Z, .05, SHELLS[0])
    scallop(m, (-.9, .02, .3), (-.2, .9, .3), X, .045, SHELLS[2])
    grass(m, ((-.75, -.28), (.6, -.33), (.95, .12), (-.3, .46)), .17)
    save(m, "rowboat_planter")


def pot_stand():
    """Bamboo steps with a pot on each."""
    m = Relief()
    w = .52
    steps = ((.24, .22), (.5, -.02), (.76, -.26))
    for s in (-1, 1):
        x = s*w/2
        for i, (y, z) in enumerate(steps):
            cane(m, (x, -.04, z-.1), (x, y+.02, z-.1), .02, BAMBOO, i+s, .17, 10)
            cane(m, (x, y-.02, z+.13), (x, y-.02, z-.14), .017, "c4a558", i, .2, 10)
            wound(m, (x, y-.02, z-.1), Y, .022, .006, 3, "6a4a34")
        cane(m, (x, -.04, .33), (x, .26, .33), .02, BAMBOO, s, .17, 10)
        cane(m, (x*1.0, .02, .37), (x, .8, -.38), .016, BAMBOO, s*2, .2, 10)
    for i, (y, z) in enumerate(steps):
        for k in range(6):
            q = z-.105+.043*k
            cane(m, (-w/2-.05, y+.012, q), (w/2+.05, y+.012, q), .02, (BAMBOO, "d9bd74", "c4a558")[(k+i) % 3], k*.7+i, .21, 9)
    for i, ((y, z), x, r, c, trim) in enumerate(zip(steps, (.12, -.1, .07), (.105, .115, .105), (CLAY, "d08a62", "b96c48"), (CREAM, None, SAGE))):
        first = len(m.points)
        pot(m, (x, y+.03, z), Y, r, r*1.75, c, trim)
        m.profile((x, y+.028, z), [(0, r*.85, .8), (.018, r*.98, 1), (.02, r*.8, .8)], c, 24)
        plainly(m, first)
        fringe(m, [(x+r*.55*cos(j*tau/5+i), y+.03+r*1.45, z+r*.55*sin(j*tau/5+i), j*tau/5+i) for j in range(5)], .1, i, 4)
    trailing(m, [(-.12, .5+.03+.17, .06), (-.13, .5+.25, .13), (-.13, .62, .16), (-.12, .5, .15)], 7, .06)
    grass(m, ((-.34, .3), (.33, .1), (-.3, -.34)), .13)
    save(m, "pot_stand")


def stone_sink():
    """An old kitchen sink, hewn from one stone, on two short pillars."""
    m = Relief()
    w, d, low, top = .98, .54, .3, .56
    tones = ("b5aea3", "beb6a8", "aaa399")
    for x in (-.3, .3):
        for i in range(2):
            stone(m, (x, .06+.145*i, 0), (.15-.01*i, .085, .2), x*9+i, 260, ("9d9a96", "a8a196", "b5aea3"), moss=.4, square=.85, rough=.05)
    first = len(m.points)

    def rounded(u, grow, y):
        """A rectangle with soft corners."""
        r, a, b = .07+grow, w/2-.07, d/2-.07
        bend = r*pi/2
        at = (u % 1)*(4*a+4*b+4*bend)
        for cx, cz, turn, run in ((a, b, 0, 2*a), (-a, b, pi/2, 2*b), (-a, -b, pi, 2*a), (a, -b, 3*pi/2, 2*b)):
            if at < bend:
                return cx+r*cos(turn+at/r), y, cz+r*sin(turn+at/r)
            at -= bend
            if at < run:
                return cx+r*cos(turn+pi/2)-at*sin(turn+pi/2), y, cz+r*sin(turn+pi/2)+at*cos(turn+pi/2)
            at -= run
        return a+r, y, b
    rows = [(-.03, low, .7), (0, low+.02, .85), (.008, low+.08, .97), (.0, low+.16, .93), (.012, top-.04, 1), (.01, top-.012, 1.06), (-.012, top, 1.12), (-.055, top, 1.1), (-.078, top-.015, .9), (-.085, top-.07, .6)]

    def side(u, v):
        t = u*(len(rows)-1)
        k = min(int(t), len(rows)-2)
        a, b = rows[k], rows[k+1]
        f = t-k
        g, y = a[0]*(1-f)+b[0]*f, a[1]*(1-f)+b[1]*f
        chip = .006*sin(9*v*tau+3*u)*sin(14*v*tau+4*u)+.003*sin(23*v*tau+9*u)
        return rounded(v, g+chip, y+chip*.6)

    def shade(u, v):
        t = u*(len(rows)-1)
        k = min(int(t), len(rows)-2)
        return tone(tones[0], (rows[k][2]*(1-t+k)+rows[k+1][2]*(t-k))*(1+.05*sin(7*v*tau+9*u)+.03*sin(17*v*tau-13*u)))
    skin(m, 27, 132, side, shade, ("heart", (0, .4, 0)))
    m.block(0, low+.01, w-.04, .03, -d/2+.02, d/2-.02, "8f897f", .02)
    # A spout at the front, stopped with a tuft of wool.
    stone(m, (.24, low+.06, d/2+.03), (.055, .035, .05), 5, 160, tones, moss=0, square=.6, rough=.04)
    ball(m, (.24, low+.065, d/2+.085), (.03, .024, .025), "f3e8d0", 12)
    plainly(m, first)
    earth(m, w-.17, d-.17, top-.055)
    fringe(m, [(x, top-.03, z, a) for x, z, a in ((-.36, .13, 2), (-.15, .15, 1.6), (.08, .15, 1.5), (.3, .14, 1.2), (.38, 0, 0), (.3, -.14, -1.2), (.02, -.15, -1.5), (-.26, -.15, -1.8), (-.39, 0, pi))], .14)
    moss_pad(m, (-.34, top-.02, .27), (.14, .05, .045), 220, 2, .022, .012)
    moss_pad(m, (.47, low+.09, .12), (.035, .08, .12), 170, 6, .022, .012)
    trailing(m, [(-.05, top-.02, .16), (-.05, top+.05, .27), (-.06, top-.06, .32), (-.04, top-.22, .3)], 8)
    trailing(m, [(.4, top-.02, .1), (.5, top+.045, .1), (.55, top-.08, .1), (.53, top-.2, .09)], 7, seed=4)
    grass(m, ((-.48, .22), (.44, .24), (0, -.3), (.1, .27)), .14)
    save(m, "stone_sink")


def flower_box():
    """Small enough for a table, a windowsill or the top of a wall."""
    m = Relief()
    w, d, h = .56, .2, .17
    for s in (-1, 1):
        for i in range(2):
            board(m, 0, .055+.08*i, w, .077, s*d/2-.011, s*d/2+.011, CREAMY[(i+s) % 4], .3*i+s, "board", .008)
        beam(m, (s*(w/2-.02), .015, -d/2), (s*(w/2-.02), .015, d/2), .03, .05, CREAMY[1], s, "lengthwise")
        part = Relief()
        for i in range(2):
            board(part, 0, .055+.08*i, d, .077, -.011, .011, CREAMY[(i+2) % 4], .4*i, "board", .008)
        put(m, part, (s*(w/2-.012), 0, 0), spin(Y, pi/2))
    # A scalloped board along the front, with a cut-out heart.
    k = len(m.points)
    n = 8
    r = (w+.03)/n/2
    for i in range(n):
        x = -w/2-.015+r*(2*i+1)
        m.slab([(x-r, h-.028)]+[(x+r*cos(pi+pi*j/8), h-.03+r*.9*sin(pi+pi*j/8)) for j in range(1, 8)]+[(x+r, h-.028)], d/2+.01, d/2+.021, CREAMY[i % 2], .003, closed=True)
    m.block(0, h-.012, w+.035, .036, d/2+.01, d/2+.027, CREAMY[0], .008)
    from garden_buildings import heart
    heart(m, (0, .07, d/2+.013), .026, "8a6a4c")
    plainly(m, k)
    earth(m, w-.05, d-.03, h-.03)
    fringe(m, [(x, h-.01, z, a) for x, z, a in ((-.2, .05, 1.8), (-.07, .06, 1.6), (.07, .06, 1.5), (.2, .05, 1.2), (-.13, -.03, None), (.02, -.03, None), (.16, -.03, None), (-.2, 0, None), (.2, 0, None))], .09, 0, 4)
    trailing(m, [(-.12, h, .06), (-.13, h+.03, .125), (-.14, h-.05, .15), (-.13, h-.12, .14)], 6, .055)
    trailing(m, [(.17, h, .06), (.18, h+.03, .125), (.19, h-.06, .15)], 5, .055, 2)
    save(m, "flower_box")


if __name__ == "__main__":
    run((log_trough, flower_basket, pedestal_urn, square_tub, rowboat_planter, pot_stand, stone_sink, flower_box))
