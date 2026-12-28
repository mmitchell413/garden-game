"""The companions' own places: Zen's basket, Junior's cushion, Clover's rail, Pebble's flowerpot,
Hazel's hollow stump and the old one where she is met, Puddle's reed nest, and their portraits.
Run with Blender --background --python tools/models/cozy.py, or plain python with bpy installed.
Optional -- NAME ... selects pieces. Follow with finish.py.
"""
import sys
from math import asin, copysign, cos, pi, sin, sqrt, tau
from pathlib import Path

import bpy  # noqa: F401, before mathutils
from mathutils import Vector, noise

sys.path.insert(0, str(Path(__file__).resolve().parent))
from cottage import Relief
from decorations import BRICK, GOLD, LEAF, SAGE, ball, beam, bloom, board, flat, hoop, weaver
from decorations_more import BARK, pinecone, put, spin, tuft
from decorations_finds import FLEECE, moss_pad, smooth
from garden_kit import O, X, Y, Z, add, mul, paint, sub, unit
from gathering import WILLOW, WILLOW_DARK, stone
from market import CREAM, DARK, HONEY, OAK
from play import LINEN, RUSSET, SKY, pin
from structures import BRASS, ROPE, TEAL, collar, save
from wildlife import plume

CANE = "c49c58"


def willow_basket():
    """Low and wide, with a dip at the front to step in over. The cushion lies at 0.1."""
    m = Relief()
    n = 48
    wide, deep = .8, .74

    def height(a):
        # The front is towards +Z.
        return .29-.15*smooth(.35, .95, sin(a))

    def edge(a, k, grow=0):
        r = .87+.13*sin(k*pi/2)+grow
        return (wide*r*cos(a), .025+(height(a)-.025)*k, deep*r*sin(a))
    rows = 7
    for row in range(rows):
        k = (row+.3)/rows
        weaver(m, [edge(i*tau/n, k) for i in range(n)], .023, (WILLOW, CANE, WILLOW_DARK)[row % 3], row, .011, n=6,
               way=lambda p: unit((p[0], .0001, p[2])), closed=True)
    for i in range(n//2):
        a = 2*i*tau/n
        m.sweep([(edge(a, 0), .015, .8), (edge(a, .5, .008), .015, .95), (edge(a, 1, .006), .014, 1)], WILLOW_DARK, 6, X)
    # A dark lining keeps the light out of the gaps.
    lining = []
    for k in (0, .5, .96):
        lining.append([m.point(edge(i*tau/n, k, -.028), paint(WILLOW_DARK, .55)) for i in range(n)])
    for low, high in zip(lining, lining[1:]):
        m.strip(low, high)
        m.strip(high[::-1], low[::-1])
    # Three rods plaited along the rim.
    count = 90
    for strand in range(3):
        path = []
        for i in range(count):
            a, t = i*tau/count, i*tau*15/count+strand*tau/3
            p = edge(a, 1, .012+.024*cos(t))
            path.append((add(p, (0, .012+.02*sin(t), 0)), .021, .95+.1*sin(t)))
        hoop(m, path, (WILLOW, CANE, WILLOW)[strand], 7)

    # A plump cushion with a hollow in the middle, where somebody always lies.
    def plump(p, a, row, tint):
        q = sqrt(p[0]**2+p[2]**2)/.68
        fold = noise.noise(Vector((p[0]*3.1, 1.7, p[2]*3.1)))
        k = 1+.012*sin(9*a+.5)
        return (p[0]*k, p[1]+.016*fold*(p[1] > .06)-.03*smooth(.62, .1, q)*(p[1] > .06), p[2]*k*deep/wide), mul(tint, 1+.1*fold)
    m.profile(O, [(.02, .6, .6), (.05, .67, .8), (.09, .68, .94), (.125, .65, 1), (.146, .57, 1.03), (.15, .46, 1.02), (.15, .34, 1),
                  (.15, .22, .98), (.15, .11, .97), (.15, .01, .96)], RUSSET, 48, deform=plump, caps=False)
    hoop(m, [((.685*cos(i*tau/90), .088, .685*deep/wide*sin(i*tau/90)), .013, .95+.08*(i % 2)) for i in range(90)], LINEN, 7)
    # A crocheted mat, a little askew, with a scalloped edge.
    middle = (.03, .128, -.02)
    for ring in range(9):
        r = .035+.056*ring
        n = max(12, 2*round(r*54))
        tone = SAGE if ring == 6 else FLEECE[ring % 3]
        for strand in range(2):
            path = []
            for i in range(n):
                a, t = i*tau/n, i*tau/n*max(round(r*40), 3)+strand*pi
                q = r+.012*cos(t)
                path.append((add(middle, (q*cos(a)*1.04, .011*sin(t)+.014*(r/.48)**2, q*sin(a)*.95)), .0205, .95+.09*sin(t)))
            hoop(m, path, tone, 7)
    for i in range(28):
        a = i*tau/28
        at = lambda b, q: add(middle, (q*cos(b)*1.04, .012, q*sin(b)*.95))
        m.sweep([(at(a-.1, .5), .013, .9), (at(a-.06, .535), .015, 1), (at(a, .55), .0155, 1.04), (at(a+.06, .535), .015, 1), (at(a+.1, .5), .013, .9)],
                FLEECE[0], 6, Y)
    # A felt fish on a string hangs from the rim.
    a = .12
    top = edge(a, 1, .05)
    out = unit((top[0], 0, top[2]))
    knot = add(top, (0, .02, 0))
    low = add(mul(out, .055), (top[0], top[1]-.04, top[2]))
    m.cord([knot, add(knot, mul(out, .035)), low], .006, ROPE, 6, X, True)
    fish = Relief()
    ball(fish, (0, -.055, 0), (.034, .062, .018), SKY, 18)
    for s in (-1, 1):
        plume(fish, (0, -.105, 0), (.036*s, -.155, 0), .03, TEAL, normal=Z)
        fish.cord([(.012*s-.012, -.028, .0185*s), (.012*s+.012, -.052, .0185*s)], .003, LINEN, 5, Z)
        ball(fish, (.0, -.024, .0165*s), (.006, .006, .004), "302a34", 8)
    put(m, fish, low, spin(Y, pi/2-a), spin(Z, .12), size=1.3)
    save(m, "willow_basket")


def dog_cushion():
    """A mattress stitched from three cloths, with a rolled edge. He lies on it at 0.15."""
    m = Relief()
    half, long, corner = .72, 1.03, .3
    n = 96

    def outline(i, grow=0):
        # A rounded rectangle, walked at an even pace.
        a = i*tau/n
        c, s = cos(a), sin(a)
        p = 4.6
        r = (abs(c)**p+abs(s)**p)**(-1/p)
        return ((half+grow)*r*c, (long+grow)*r*s)

    def top(x, z):
        u, v = min(1, abs(x)/half), min(1, abs(z)/long)
        dome = sqrt(max(0, 1-(u**4.6+v**4.6)**1.2))
        h = .075+.1*dome
        # Buttons pull the cloth in, and he has worn a hollow.
        for bx, bz in BUTTONS:
            h -= .056*smooth(.2, 0, sqrt((x-bx)**2+(z-bz)**2))
        h -= .016*smooth(.6, .1, sqrt(x*x+(z*.6)**2))
        return h+.006*noise.noise(Vector((x*4, 2.2, z*4)))
    # Rings from the middle out to the rim follow the shape, so the cloth has no jagged edge.
    # Its three bands of cloth run across, each in its own strip of points.
    bands = ((-1, -.36, RUSSET), (-.36, .36, "dcb878"), (.36, 1, RUSSET))
    for low, high, tone in bands:
        rows, cols = 16, 26
        grid = []
        for j in range(rows+1):
            # Closer rows where the outline turns in at both ends.
            t = j/rows
            v = low+(high-low)*(t if low*high < 0 else sin(t*pi/2) if low > 0 else 1-cos(t*pi/2))
            v = max(-.9985, min(.9985, v))
            z = v*long
            p = 4.6
            reach = half*(max(0, 1-abs(v)**p))**(1/p)
            line = []
            for i in range(cols+1):
                u = -1+2*i/cols
                x = reach*sin(u*pi/2)
                line.append(m.point((x, top(x, z), z), paint(tone, .97+.07*noise.noise(Vector((x*3, 5, z*3)))+.05*sin(z*9))))
            grid.append(line)
        for a, b in zip(grid, grid[1:]):
            for i in range(cols):
                m.faces.extend([(a[i], b[i], b[i+1]), (a[i], b[i+1], a[i+1])])
    side = []
    for grow, y, shade in ((-.05, .066, .8), (0, .078, .95), (.05, .058, .9), (.052, .034, .74), (.018, .012, .6), (-.02, .001, .5)):
        side.append([m.point((outline(i, grow)[0], y, outline(i, grow)[1]), paint(TEAL if grow > -.03 else RUSSET, shade)) for i in range(n)])
    for a, b in zip(side, side[1:]):
        m.strip(a, b)
    for y, r in ((.08, .021), (.012, .016)):
        hoop(m, [((outline(i, .008)[0], y, outline(i, .008)[1]), r, .97+.06*(i % 2)) for i in range(n)], LINEN, 8)
    # Big stitches hold the three cloths together.
    for z in (-.36*long, .36*long):
        for i in range(17):
            x = (i-8)*.082
            m.cord([(x-.012, top(x-.012, z-.03)+.004, z-.03), (x, top(x, z)+.011, z), (x+.012, top(x+.012, z+.03)+.004, z+.03)], .0065, LINEN, 6, Y)
    for x, z in BUTTONS:
        y = top(x, z)
        collar(m, (x, y+.008, z), .036, .016, HONEY, Y, 18)
        for s in (-1, 1):
            ball(m, (x+.011*s, y+.017, z), (.0055, .003, .0055), DARK, 8)
    # A felt paw print, a patch and a chewed corner, darned with thick thread.
    def pad(x, z, rx, rz, tone, y=.006):
        flat_ = [(x+rx*cos(i*tau/18), z+rz*sin(i*tau/18)) for i in range(18)]
        ring = [m.point((a, top(a, b)+y, b), paint(tone, 1)) for a, b in flat_]
        mid = m.point((x, top(x, z)+y+.012, z), paint(tone, 1.08))
        for i in range(18):
            m.faces.append((ring[i], ring[i-1], mid))
    pad(0, -.005, .125, .105, TEAL)
    for x, z in ((-.142, -.115), (-.052, -.178), (.052, -.178), (.142, -.115)):
        pad(x, z, .045, .058, TEAL)
    for i in range(4):
        x, z = .5+.035*i, .86-.035*i
        m.cord([(x-.03, top(x-.03, z-.03)+.008, z-.03), (x+.03, top(x+.03, z+.03)+.008, z+.03)], .008, GOLD, 6, Y)
    save(m, "dog_cushion")


BUTTONS = ((-.38, -.62), (.38, -.62), (-.4, 0), (.4, 0), (-.38, .62), (.38, .62))


def landing_rail():
    """A smooth branch between two forked posts. Clover's feet are at 0.96."""
    m = Relief()
    for s in (-1, 1):
        x = .42*s
        first = len(m.points)
        m.sweep([((x+.03*s, -.05, 0), .062, .7), ((x+.022*s, .06, 0), .056, .85), ((x-.012*s, .45, .012), .046, 1), ((x, .8, 0), .045, 1), ((x, .87, 0), .04, .95), ((x, .895, 0), .015, .8)], BARK, 14, X, soften=True)
        m.mark("log_bark", first)
        for t in (-1, 1):
            m.sweep([((x, .77, .006*t), .036, .95), ((x+.002*s, .85, .03*t), .035, 1), ((x+.004*s, .92, .062*t), .028, 1), ((x+.012*s, 1.0+.03*(s*t), .083*t), .021, 1), ((x+.014*s, 1.012+.03*(s*t), .087*t), .004, 1.15)], BARK, 10, X, soften=True)
        # Lashed with rope, over the branch and around the fork in a cross.
        for t in (-1, 1):
            for i in range(3):
                d = .014*(i-1)
                loop = []
                for k in range(28):
                    a = k*tau/28
                    up, out = sin(a), cos(a)
                    loop.append(((x+d+.05*t*up, .885+.078*up, .062*out), .0095, .95+.1*(k % 2)))
                hoop(m, loop, ROPE, 7, X)
        for i in range(2):
            hoop(m, [((x+.05*cos(k*tau/20), .79-.02*i, .054*sin(k*tau/20)), .0105, .95+.1*(k % 2)) for k in range(20)], ROPE, 7)
        for i in range(7):
            a = i*tau/7+.3*s
            ball(m, (x+.09*cos(a)+.03*s, .012, .085*sin(a)), (.047+.012*sin(3*i+s), .032+.009*sin(5*i+2*s), .043+.008*cos(4*i-s)), ("b9ad97", "a3988a", "c8bda6")[i % 3], 14)
    m.sweep([((-.6, .925, .012), .02, .9), ((-.585, .925, .012), .029, 1.02), ((-.42, .918, 0), .033, 1), ((-.2, .934, -.006), .03, 1.03),
             ((0, .93, .004), .03, 1.05), ((.22, .926, .008), .031, 1.02), ((.42, .918, 0), .034, 1), ((.6, .934, -.01), .027, 1.02), ((.615, .934, -.01), .018, 1.1)],
            HONEY, 14, Y, soften=True)
    # A sprig that is still growing, and a saucer of seeds on a bracket.
    m.sweep([((.5, .94, 0), .013, .9), ((.56, 1.0, .02), .01, 1), ((.61, 1.075, .03), .005, 1.1)], BARK, 8, X)
    for i, (at, to) in enumerate((((.55, .99, .018), (.66, 1.0, .075)), ((.58, 1.03, .025), (.51, 1.1, .06)), ((.605, 1.07, .03), (.665, 1.15, .035)))):
        plume(m, at, to, .036, LEAF[i], normal=unit((0, .5, 1)))
    beam(m, (-.42, .5, .02), (-.42, .5, .2), .038, .03, OAK, .3, face=Y)
    collar(m, (-.42, .528, .2), .09, .02, "b8623f", Y, 28)
    m.profile((-.42, .53, .2), [(0, .085, .8), (.018, .122, .95), (.042, .142, 1.08), (.05, .14, 1.15), (.044, .127, 1), (.026, .1, .8), (.024, .003, .75)], "c8714a", 30, caps=False)
    for i in range(40):
        a, r = i*2.39996, .108*sqrt((i+.5)/40)
        seed = Relief()
        ball(seed, O, (.0085, .0065, .015), ("3f3630", "e8d3a0", "c98f4e")[i % 3], 7)
        put(m, seed, (-.42+r*cos(a), .563+.006*sin(5*i), .2+r*sin(a)), spin(Y, 2.3*i))
    # Her blue feather, tied on with thread.
    plume(m, (.42, .775, .055), (.475, .6, .09), .036, "5b93b5", normal=Z)
    m.cord([(.42, .79, .05), (.45, .69, .079), (.473, .61, .09)], .004, CREAM, 6, Z)
    save(m, "landing_rail")


def flowerpot_hide():
    """An old pot on its side, sunk into the ground, with a bed of moss. Pebble lies on it at 0.05 and looks
    out towards +Z. The roof inside is above 0.85."""
    m = Relief()
    n = 72
    clay = "c96f4a"
    low = .38

    def ring(z, r, shade, wobble=1):
        """One turn of the pot, cut off where it goes into the ground."""
        row = []
        foot = asin(min(1, (low+.02)/r)) if r > low+.02 else pi/2-.001
        for i in range(n+1):
            a = -foot+(pi+2*foot)*i/n
            k = r*(1+.010*wobble*sin(3*a+4*z))
            # Rain has bleached the top, and moss creeps up from the ground.
            y = low+k*sin(a)
            grain = noise.noise(Vector((cos(a)*2.2, sin(a)*2.2, z*4)))
            tone = paint(clay, shade*(1+.10*grain+.05*sin(z*60)))
            pale = .42*smooth(.55, 1, sin(a))*smooth(-.2, .5, grain)
            tone = tuple(c*(1-pale)+d*pale for c, d in zip(tone, paint("e6b694", shade)))
            damp = smooth(.24, .02, y+.10*grain)
            tone = tuple(c*(1-.62*damp)+d*.62*damp for c, d in zip(tone, paint("7d8b4a", shade)))
            row.append(m.point((k*cos(a), y, z), tone))
        return row
    outer = [ring(*r) for r in ((-.47, .02, .7), (-.47, .36, .8), (-.455, .395, .95), (-.30, .425, 1), (0, .475, 1), (.20, .505, .98), (.215, .52, .78),
                                (.235, .555, 1), (.28, .567, 1.06), (.39, .575, 1.08), (.425, .568, 1.12), (.44, .545, 1.1), (.435, .525, .95),
                                (.36, .508, .72), (.15, .470, .55), (-.15, .418, .42), (-.40, .368, .32), (-.42, .02, .3))]
    for a, b in zip(outer, outer[1:]):
        for i in range(n):
            m.faces.extend([(b[i], a[i], a[i+1]), (b[i], a[i+1], b[i+1])])
    # The sun on the lip is the star of her shell, painted by somebody with a fat brush.
    for k in range(9):
        a = k*tau/9+.2
        c, s_ = cos(a), sin(a)

        def on_pot(u, v):
            r = .475+.050*v/.30 if v < 0 else .475+.030*v/.20
            ang = pi/2-u/.5
            r = r*(1+.010*sin(3*ang+4*v))-.004
            return (r*cos(ang), low+r*sin(ang), v)
        path = [on_pot(q*c, -.06+q*s_) for q in (.065, .095, .125, .15)]
        m.sweep([(p, w, 1) for p, w in zip(path, (.009, .012, .012, .006))], GOLD, 6, X)
    ball(m, (0, low+.459, -.06), (.043, .011, .043), GOLD, 18)
    # The hole at the bottom is stopped with earth.
    ball(m, (0, low, -.446), (.05, .05, .012), "4a3428", 14)
    # Moss to lie on, spilling out over the doorstep.
    moss_pad(m, (0, -.035, -.02), (.44, .085, .40), 240, 5)
    moss_pad(m, (0, -.035, .24), (.43, .080, .20), 200, 7)
    moss_pad(m, (.03, -.040, .46), (.42, .075, .22), 190, 9)
    # A few pebbles by the door, a fern behind and thyme on the roof.
    for i, (x, z, r) in enumerate(((-.50, .53, .075), (-.38, .63, .052), (.52, .50, .066), (.60, .40, .046), (-.61, .42, .050))):
        stone(m, (x, r*.42, z), (r, r*.72, r*.86), 70+i, 120, moss=.15, rough=.05)
    tuft(m, (-.66, .0, -.22), .17, .42, 13, .036, start=.6)
    tuft(m, (.63, .0, -.14), .12, .27, 9, .030, start=2.1)
    for x, z, r, tone in ((.50, .14, .042, "e9c6cf"), (.60, -.02, .036, "f1e4c4"), (.46, -.30, .040, "e9c6cf")):
        top = (x+.03, .20+r, z)
        m.cord([(x, 0, z), (x+.02, .12, z), top], .007, LEAF[0] if isinstance(LEAF, (tuple, list)) else LEAF, 6, X)
        bloom(m, top, (.35, .8, .5), r, tone)
    save(m, "flowerpot_hide")


def frame(name, wood, trim, charm, metal=BRASS, flowers=None):
    """An oval mount in a carved frame. The picture goes at 0.018, 0.4 wide and 0.46 high."""
    m = Relief()
    y = .4
    board(m, 0, y, .56, .68, -.069, .004, DARK, .2)
    n = 72

    def oval_(k, w, h):
        a = k*tau/n
        return (w*cos(a), y+h*sin(a))
    # The mount: from the edge of the frame in to an oval opening.
    outer = []
    for k in range(n):
        c, s = cos(k*tau/n), sin(k*tau/n)
        r = min(.27/max(abs(c), .001), .33/max(abs(s), .001))
        outer.append((r*c, y+r*s))
    ring_a = [m.point((px, py, .018), paint(LINEN, .95)) for px, py in outer]
    ring_b = [m.point((*oval_(k, .213, .25), .024), paint(LINEN, 1.03)) for k in range(n)]
    ring_c = [m.point((*oval_(k, .2, .236), .008), paint(LINEN, .74)) for k in range(n)]
    m.strip(ring_a, ring_b)
    m.strip(ring_b, ring_c)
    hoop(m, [((*oval_(k, .219, .257), .026), .0075, 1+.06*(k % 2)) for k in range(n)], trim, 6, Z)
    for s in (-1, 1):
        board(m, .3*s, y, .078, .8, -.02, .06, wood, .3+.2*s, "upright", .022)
        board(m, 0, y+.365*s, .56, .078, -.018, .066, wood, .4+.3*s, r=.022)
        for t in (-1, 1):
            bloom(m, (.3*s, y+.365*t, .07), Z, .036, flowers or trim)
    charm(m, (0, y+.365, .072), metal)
    save(m, name)


def paw(m, at, tone):
    x, y, z = at
    ball(m, (x, y-.008, z), (.021, .017, .009), tone, 16)
    for dx, dy in ((-.024, .012), (-.009, .023), (.009, .023), (.024, .012)):
        ball(m, (x+dx, y+dy, z), (.0075, .0095, .006), tone, 12)


def feather(m, at, tone):
    x, y, z = at
    plume(m, (x-.045, y-.012, z), (x+.05, y+.012, z+.004), .028, tone, normal=Z)


def zen_portrait():
    frame("zen_portrait", "6b4a3a", "7fa35c", paw, flowers="e9c6cf")


def junior_portrait():
    frame("junior_portrait", HONEY, BRICK, paw, DARK)


def shell_star(m, at, tone):
    """A plate of Pebble's shell."""
    x, y, z = at
    ball(m, (x, y, z), (.034, .030, .010), "4a2f20", 18)
    for i in range(7):
        a = i*tau/7+.3
        m.sweep([((x+q*cos(a), y+q*sin(a)*.9, z+.0095), w, 1) for q, w in ((.004, .003), (.017, .0036), (.028, .002))], tone, 5, Z)


def pebble_portrait():
    frame("pebble_portrait", "8a5f3c", "a9b665", shell_star, GOLD, flowers="f2c45a")


def clover_portrait():
    frame("clover_portrait", "d9c7a2", SKY, feather)


def trunk(m, high, seed, inner=None, floor=0, turns=12, roots=7, grown=.5):
    """What is left of a fir: bark that flares into roots, with moss on it. "high" gives the height of the
    broken edge at an angle, +Z being pi/2. With "inner" it is a hollow of that radius down to "floor"."""
    n = 132

    def bark(a, k):
        # Deep furrows that run up the trunk and wander a little.
        b = a+.10*sin(k*4+seed)
        return .5-1.6*abs(noise.noise(Vector((cos(b)*6, sin(b)*6, seed+k*.8))))+.35*noise.noise(Vector((cos(b)*15, sin(b)*15, seed+k*3)))

    def row(k, r, shade, inside=False):
        out = []
        for i in range(n):
            a = i*tau/n
            top = high(a)
            y = (floor+(top-floor)*k) if inside else -.06+(top+.06)*k
            q = r
            if not inside:
                low = max(0, 1-y/.24)
                q *= 1+.24*low*low*(.5+.5*cos(roots*a+seed))**2+.09*low+.055*bark(a, k)
            else:
                q *= 1+.05*noise.noise(Vector((cos(a)*3, sin(a)*3, y*5+seed)))
            tone = paint("6b4b38", shade*(1+.42*bark(a, k)))
            if inside:
                tone = paint("b58350", shade*(1+.35*noise.noise(Vector((cos(a)*9, sin(a)*9, y*2)))))
            green = 0 if inside else smooth(.05, .5, noise.noise(Vector((cos(a)*1.8+seed, sin(a)*1.8, y*3)))+grown*.7)*smooth(.02, .16, y)
            tone = tuple(c*(1-.7*green)+d*.7*green for c, d in zip(tone, paint("6f8a3c", shade)))
            out.append(m.point((q*cos(a), y, q*sin(a)), tone))
        return out
    rows = [row(k/turns, .47-.05*k/turns, .6+.45*smooth(0, .5, k/turns)) for k in range(turns)]+[row(1, .41, 1.12)]
    if inner:
        rows += [row(1, inner+.03, 1.15, True), row(.9, inner, .98, True), row(.5, inner-.005, .72, True), row(0, inner-.02, .5, True)]
    for a, b in zip(rows, rows[1:]):
        m.strip(b, a)
    return rows[-1]


def shelf_fungus(m, a, r, y, w):
    """A bracket of turkey tail, in bands."""
    way = (cos(a), 0, sin(a))
    side = (-sin(a), 0, cos(a))
    last = None
    for k, tone in ((.05, "7a5a44"), (.35, "a9764a"), (.55, "6d5145"), (.78, "c79a5e"), (1, "f1dfb5"), (.97, "e8d3a6"), (.2, "cbb48a")):
        under = k in (.97, .2)
        ring = []
        for i in range(15):
            t = pi*i/14
            q = w*k*(1+.05*sin(5*t))
            ring.append(m.point(add(mul(way, r-.012+q*.8*sin(t)), mul(side, q*cos(t)), (0, y+.012*(1-k)-(.012 if under else 0)+.010*sin(t)*k, 0)), paint(tone)))
        if last:
            for i in range(14):
                m.faces.extend([(last[i], ring[i], ring[i+1]), (last[i], ring[i+1], last[i+1])])
        last = ring


def old_stump():
    """Cut long ago, low enough to hop onto. The top is at 0.3 and has rings and a rim of moss."""
    m = Relief()
    rim = [m.points[k] for k in trunk(m, lambda a: .30, 3, turns=5)]
    n = len(rim)
    last = None
    for j in range(15):
        k = 1-j/15
        ring = []
        for i in range(n):
            a = i*tau/n
            q = k*sqrt(rim[i][0]**2+rim[i][2]**2)
            line = .5+.5*sin(k*58+.5*sin(3*a))
            tone = paint("d9a968", .80+.24*line-.16*smooth(.8, 1, k))
            crack = smooth(.10, .02, abs(sin((a-.6)*1.5)))*smooth(.15, .6, k)
            grey = .35*smooth(-.1, .5, noise.noise(Vector((q*cos(a)*4, q*sin(a)*4, 2))))
            tone = tuple((c*(1-grey)+d*grey)*(1-.4*crack) for c, d in zip(tone, paint("a99b84")))
            ring.append(m.point((q*cos(a), .301+.004*line*k-.006*crack, q*sin(a)), tone))
        if last:
            m.strip(ring, last)
        last = ring
    m.faces.extend((last[0], last[i+1], last[i]) for i in range(1, n-1))
    moss_pad(m, (-.27, .285, -.20), (.17, .035, .15), 110, 5)
    moss_pad(m, (-.36, .10, .16), (.13, .10, .13), 90, 8)
    moss_pad(m, (.38, .04, -.22), (.15, .07, .13), 90, 9)
    for a, y, w in ((.55, .15, .085), (.82, .19, .06), (.40, .21, .05), (2.75, .13, .07)):
        shelf_fungus(m, a, .43, y, w)
    tuft(m, (-.50, 0, -.30), .20, .34, 13, .034, start=.4)
    tuft(m, (.52, 0, .12), .13, .22, 9, .028, start=1.6)
    for x, z, h in ((-.52, .26, .10), (-.58, .19, .07), (-.46, .33, .06)):
        m.sweep([((x, -.01, z), .012, .8), ((x+.004, h, z), .009, 1)], "f0e2c4", 10, X)
        ball(m, (x+.004, h+.004, z), (.030, .020, .030), "c98a4a", 18)
    save(m, "old_stump")


def stump_cones():
    """What Hazel is offered: three pinecones, at the height of the stump."""
    m = Relief()
    for i, (x, z, a) in enumerate(((.24, .12, .4), (.12, .27, 2.0), (.28, -.07, 3.6))):
        pinecone(m, (x, .335, z), .085, pi/2, a, 40, 1.1)
    save(m, "stump_cones")


def stash_heap():
    """What Hazel leaves where she has buried a seed: two pinecones, one stood on end, and some of their scales."""
    m = Relief()
    pinecone(m, (.03, .055, .05), .085, pi/2, .5, 40, 1.1)
    pinecone(m, (-.055, .050, -.045), .080, 1.15, 2.6, 40, 1.1)
    for i in range(14):
        a, r = i*2.4+1, .11+.12*((i*.618) % 1)
        root = (r*cos(a), .035, r*sin(a))
        plume(m, root, add(root, (.042*cos(a*1.7), .012, .042*sin(a*1.7))), .019, ("c98a4e", "dba866", "b5763f")[i % 3], normal=Y, thickness=.2)
    save(m, "stash_heap")


def hollow_stump():
    """A hollow stump with a high back and a low doorstep towards +Z. Hazel lies on the moss at 0.16."""
    m = Relief()

    def high(a):
        s = sin(a)
        jag = .035*sin(5*a+1)+.022*sin(11*a)
        return .23+.42*smooth(.55, -.75, s)+jag*smooth(.8, -.2, s)
    trunk(m, high, 6, inner=.365, floor=.10, grown=.35)
    moss_pad(m, (0, .055, 0), (.36, .10, .36), 330, 5)
    # Dry leaves she has carried in.
    for i in range(22):
        a, turn = i*2.4+.9*sin(i*5.1), i*3.7
        r = .06+.26*((i*.618) % 1)
        root = (r*cos(a), .150+.010*(i % 3), r*sin(a))
        plume(m, root, add(root, (.085*cos(turn), .006*(i % 4), .085*sin(turn))), .026+.010*(i % 3), ("c98a3e", "b5643a", "d9ab56", "8f5a35")[i % 4], normal=Y, thickness=.10)
    moss_pad(m, (-.335, .505, -.225), (.105, .075, .100), 90, 4)
    moss_pad(m, (.40, .05, .14), (.13, .08, .13), 90, 8)
    for a, y, w in ((3.35, .28, .095), (3.6, .37, .07), (3.15, .20, .06), (-.35, .34, .08), (-.15, .26, .06)):
        shelf_fungus(m, a, .43, y, w)
    # The winter store by the door.
    for i, (x, y, z, a) in enumerate(((.40, .05, .40, .5), (.52, .05, .30, 2.4), (.47, .13, .36, 1.4), (-.42, .05, .42, 4.0))):
        pinecone(m, (x, y, z), .080, pi/2, a, 36, 1.1)
    for x, z in ((-.52, .32), (-.33, .52), (.33, .54)):
        ball(m, (x, .028, z), (.028, .034, .028), "b9793e", 16)
        ball(m, (x, .054, z), (.031, .016, .031), "7a5638", 16)
    tuft(m, (-.52, 0, -.20), .17, .36, 12, .032, start=.7)
    save(m, "hollow_stump")


def acorn(m, at, tone):
    x, y, z = at
    ball(m, (x, y-.010, z), (.021, .027, .012), tone, 20)
    ball(m, (x, y+.012, z+.001), (.026, .014, .014), "6b4a32", 20)
    m.sweep([((x, y+.022, z), .004, 1), ((x+.006, y+.038, z), .003, 1)], "6b4a32", 6, Z)


def hazel_portrait():
    frame("hazel_portrait", "7d4a2e", "7fa35c", acorn, "d49a4e", flowers="d9793f")


def reed_nest():
    """A bowl of woven reeds, low towards +Z, with cattails leaning over it. Puddle lies on her down at 0.085."""
    m = Relief()

    def low(a):
        return 1-.52*smooth(.35, .95, sin(a))
    tones = ("c9a55c", "b48c48", "d9ba74", "a99350", "93884a")
    # The weave: strands that dive under and over their neighbours, all the way round.
    for row in range(10):
        k = row/9
        for strand in range(2):
            n = 54
            line = []
            for i in range(n):
                a = i*tau/n
                over = sin(a*9+pi*(row+strand)+.5*sin(a*3+row))
                r = .47+.105*sin(pi*(.18+.72*k))+.026*over
                y = (.022+.225*k)*low(a)+.010*sin(a*5+row*2)+.012*strand
                line.append(((r*cos(a), y, r*sin(a)), .0165+.005*sin(a*7+row*1.7), .86+.16*over+.10*k))
            hoop(m, line, tones[(row*2+strand) % 5], 5, Y)
    # Ends that stick out.
    for i in range(70):
        a = i*2.399
        k = (i*.618) % 1
        r = .50+.07*sin(pi*k)
        y = (.03+.20*k)*low(a)
        turn = a+(1.15 if i % 2 else -1.15)+.3*sin(i*3.1)
        long = .16+.10*((i*.37) % 1)
        root = (r*cos(a), y, r*sin(a))
        end = add(root, (long*cos(turn), .03+.05*sin(i*1.7), long*sin(turn)))
        end = (end[0], max(end[1], .012), end[2])
        m.sweep([(root, .010, .9), (mul(add(root, end), .5), .009, 1), (end, .003, 1.1)], tones[i % 5], 5, Y)
    # Her own down, thick at the rim and hollow where she lies.
    last = None
    for j in range(17):
        k = max(j/16, .001)
        ring = []
        for i in range(72):
            a = i*tau/72
            x, z = .535*k*cos(a), .535*k*sin(a)
            clump = 1-abs(noise.noise(Vector((x*15, z*15, 3))))*2
            wisp = noise.noise(Vector((x*42, z*42, 8)))
            high = .078+(.120*k**3)*low(a)+(.012+.030*k)*clump+.007*wisp
            ring.append(m.point((x, high, z), paint("ecdcc0", .70+.30*clump+.10*wisp+.06*k)))
        if last:
            m.strip(last, ring)
        last = ring
    # Some feathers of her own breast caught in it, most of them at the rim.
    for i in range(46):
        a = i*2.399+.35*sin(i*.9)
        r = .485*((i+.5)/46)**.28
        turn = a+pi/2*(1 if i % 2 else -1)+.9*sin(i*2.3)
        root = (r*cos(a), .112+.120*(r/.535)**3*low(a)+.022*(r/.5), r*sin(a))
        long = .125+.030*sin(i*1.3)
        end = add(root, (long*cos(turn), .020+.018*sin(i*1.9), long*sin(turn)))
        plume(m, root, end, .016+.003*(i % 3), ("b98a58", "d2ab78", "a87848", "e2c79c")[i % 4], normal=Y, thickness=.08)
    # Tall reeds behind her, bent over by the wind.
    for i in range(15):
        u = (i-7)/7
        a = -pi/2+u*1.02
        root = (.545*cos(a), .01, .545*sin(a))
        tall = .80+.20*sin(i*2.7)-.18*abs(u)
        lean = (-.17*cos(a)+.06*sin(i*1.9), 0, .30+.05*sin(i*2.2))
        green = ("7f9a45", "93a850", "6d8a42", "a8ad5a")[i % 4]
        points = [(add(root, (lean[0]*t*t, tall*(t-.10*t**3), lean[2]*t**2.2)), t) for t in (0, .2, .4, .6, .8, 1)]
        if i % 3 == 1:
            m.sweep([(p, .012-.005*t, .8+.3*t) for p, t in points], green, 7, X)
            head, tip = points[4][0], points[5][0]
            way = tuple(b-c for b, c in zip(tip, head))
            spots = [add(head, mul(way, t)) for t in (0, .05, .2, .5, .8, .95, 1)]
            m.sweep([(p, r, c) for p, r, c in zip(spots, (.010, .025, .031, .033, .031, .024, .008), (.8, .9, 1, 1.08, 1.02, .95, .9))], "7a4a2b", 12, X)
            m.sweep([(tip, .006, 1), (add(tip, mul(way, .30)), .002, 1.1)], "c9a55c", 6, X)
        else:
            m.sweep([(p, .021*(1-t**2.4)+.002, .78+.34*t) for p, t in points], green, 5, X)
    tuft(m, (-.50, 0, .30), .13, .26, 10, .028, start=.7)
    # She is a small duck.
    m.points[:] = [mul(p, .84) for p in m.points]
    save(m, "reed_nest")


def ripple_ring(m, at, tone):
    """Two rings on the water, for the frame of her portrait."""
    x, y, z = at
    for w in (.040, .022):
        hoop(m, [((x+w*cos(k*tau/24), y+w*.52*sin(k*tau/24), z), .0045, 1) for k in range(24)], tone, 6, Z)


def puddle_portrait():
    frame("puddle_portrait", "8c6a45", "4f7f8c", ripple_ring, "9cc7c4", flowers="f0c25a")


ALL = (willow_basket, dog_cushion, landing_rail, zen_portrait, junior_portrait, clover_portrait, flowerpot_hide, pebble_portrait,
       old_stump, stump_cones, stash_heap, hollow_stump, hazel_portrait, reed_nest, puddle_portrait)

if __name__ == "__main__":
    wanted = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    for build in ALL:
        if not wanted or build.__name__ in wanted:
            build()
