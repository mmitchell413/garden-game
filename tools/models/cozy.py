"""The companions' own places: Zen's basket, Junior's cushion, Clover's rail, Pebble's flowerpot and
their portraits.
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
from decorations_more import BARK, put, spin, tuft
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


ALL = (willow_basket, dog_cushion, landing_rail, zen_portrait, junior_portrait, clover_portrait, flowerpot_hide, pebble_portrait)

if __name__ == "__main__":
    wanted = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    for build in ALL:
        if not wanted or build.__name__ in wanted:
            build()
