"""What a winter evening in the cottage needs: a kettle on a crane that swings over the stone hearth,
a mug, and the pots on the sunny windowsill at every stage of growing.
Run with Blender --background --python tools/models/winter.py, or plain python with bpy installed.
Follow with finish.py -- fire_kettle tea_mug sill_ hearth_flame.
"""
import math
import random
import sys
from pathlib import Path

import bpy  # noqa: F401, before mathutils

sys.path.insert(0, str(Path(__file__).resolve().parent))
from kit.core import X, Z, paint
from kit.files import save
from kit.palette import BRASS, DARK, HONEY, OAK
from kit.pottery import pot
from kit.relief import Relief
from kit.shapes import ball, hoop

IRON = "4b4a52"
SOIL = "5b4030"


def sheet(m, rows):
    """A thin leaf or petal with both sides painted. Rows are lists of (place, color, shade)."""
    for back in (False, True):
        lines = [[m.point(p, paint(color, shade*(.88 if back else 1))) for p, color, shade in row] for row in rows]
        for a, b in zip(lines, lines[1:]):
            for j in range(len(a)-1):
                quad = (a[j], a[j+1], b[j+1], b[j])
                quad = quad[::-1] if back else quad
                m.faces.extend([(quad[0], quad[1], quad[2]), (quad[0], quad[2], quad[3])])


def blend(a, b, t):
    """A color between two, as the hex text that everything here takes."""
    t = min(1, max(0, t))
    return "".join("%02x" % round(int(a[i:i+2], 16)*(1-t)+int(b[i:i+2], 16)*t) for i in (0, 2, 4))


def ring(center, r, thick, n=24, tilt=0):
    """A flat circle for hoop()."""
    x, y, z = center
    return [((x+r*math.cos(i*math.tau/n), y+tilt*math.cos(i*math.tau/n), z+r*math.sin(i*math.tau/n)), thick, 1) for i in range(n)]


def fire_kettle():
    """An iron crane at the left of the arch of stone_hearth, with a round copper kettle on its hook.
    It stands in the place of the hearth itself, which faces +Z. The spout is at (.2, .4, .36)."""
    m = Relief()
    copper, light = "8a4a2a", "a8623a"
    # The crane: an upright in two eyes, an arm, and a curled brace under it.
    post = (-.43, .33)
    m.cord([(post[0], .17, post[1]), (post[0], .66, post[1])], .016, IRON, 10)
    for y in (.2, .62):
        hoop(m, [((post[0]+.024*math.cos(a), y, post[1]+.024*math.sin(a)), .009, .9) for a in (i*math.tau/12 for i in range(12))], IRON, 6)
        m.cord([(post[0], y, post[1]-.02), (post[0], y, .24)], .011, IRON, 7)
    ball(m, (post[0], .675, post[1]), (.024, .024, .024), IRON, 14)
    m.cord([(post[0], .625, post[1]), (-.2, .635, .345), (.02, .63, .36), (.07, .625, .362), (.1, .645, .363), (.095, .67, .363), (.07, .672, .363)], .012, IRON, 9)
    m.cord([(post[0], .42, post[1]), (-.36, .52, .335), (-.26, .59, .34), (-.17, .622, .345)], .009, IRON, 8)
    # Two links and a hook down to the handle.
    x, z = .02, .36
    for k, y in enumerate((.602, .567)):
        hoop(m, [((x+(.012*math.cos(a) if k else 0), y+.022*math.sin(a), z+(0 if k else .012*math.cos(a))), .0045, 1) for a in (i*math.tau/12 for i in range(12))], IRON, 6, (1, 0, 0) if not k else Z)
    # The kettle, wide and low, with a rolled seam and a lid.
    base = .27
    m.profile((x, base, z), [(0, .05, .62), (.004, .1, .68), (.02, .128, .78), (.05, .145, .92), (.085, .141, 1), (.118, .118, 1.06), (.138, .088, 1.1), (.146, .074, 1.05), (.152, .074, .9), (.158, .07, 1.08), (.172, .046, 1.14), (.18, .012, 1.16)], copper, 36)
    hoop(m, ring((x, base+.058, z), .1455, .0055, 36), light, 6)
    ball(m, (x, base+.194, z), (.017, .016, .017), DARK, 14)
    # The spout, and a handle wound with cord.
    m.sweep([((x+.12, base+.055, z), .034, .85), ((x+.165, base+.085, z), .026, .97), ((x+.19, base+.125, z), .019, 1.05), ((x+.215, base+.142, z), .017, 1.1)], copper, 14)
    hoop(m, [((x+.217, base+.143+.016*math.cos(a), z+.016*math.sin(a)), .005, 1.1) for a in (i*math.tau/12 for i in range(12))], light, 6, (1, 0, 0))
    arch = [(x+.105*math.cos(a), base+.125+.15*math.sin(a), z) for a in (math.pi*i/10 for i in range(11))]
    m.cord(arch, .0075, IRON, 8)
    m.cord(arch[3:8], .0125, "8c6a45", 10)
    for s in (-1, 1):
        ball(m, (x+s*.105, base+.123, z), (.014, .014, .014), BRASS, 12)
    save(m, "fire_kettle")


def tea_mug():
    """A fat stoneware mug of tea, .1 tall, with its handle at +X and a painted sprig in front."""
    m = Relief()
    body = "e6d5b8"
    m.profile((0, 0, 0), [(0, .03, .72), (.003, .04, .82), (.018, .0465, .93), (.05, .0495, 1), (.084, .0455, 1.02), (.094, .046, 1.07), (.098, .0425, 1.1), (.095, .0385, .95), (.08, .037, .8)], body, 32)
    # A glazed band that lies flush in the clay.
    m.profile((0, 0, 0), [(.0085, .0432, .9), (.012, .0452, 1), (.02, .0476, 1.04), (.0235, .0474, .95)], "4f8f86", 32, caps=False)
    m.profile((0, .079, 0), [(0, .0378, .8), (.001, .03, .95), (.0016, .016, 1.12), (.002, .002, 1.18)], "8a4a22", 28)
    ear = [(.043+.036*math.sin(a)**.8, .05+.029*math.cos(a), 0) for a in (math.pi*(.02+.96*i/14) for i in range(15))]
    m.sweep([(p, .0105-.0035*math.sin(math.pi*i/14), .92+.12*math.sin(math.pi*i/14)) for i, p in enumerate(ear)], body, 14, Z)
    # The sprig: a stem with pairs of leaves, brushed on.
    round_at = lambda x, y, up=.0005: (x, y, math.sqrt(max(0, (.0494-.00008*abs(y-.05)*1000+up)**2-x*x)))
    m.cord([round_at(-.012+.024*i/6, .037+.03*i/6) for i in range(7)], .0011, "5f7f48", 6)
    for i, (x, y) in enumerate(((-.008, .042), (-.002, .0495), (.004, .057), (.0115, .0665))):
        for side in (-1, 1) if i < 3 else (0,):
            turn = .9+side*.95
            rows = []
            for t in (0, .3, .65, 1):
                wide = .0034*math.sin(math.pi*min(1, .1+.85*t))
                u, v = x+.0125*t*math.cos(turn), y+.0125*t*math.sin(turn)
                rows.append([(round_at(u-k*wide*math.sin(turn), v+k*wide*math.cos(turn), .0012), "6f8f52", 1.02+.1*k) for k in (1, 0, -1)])
            sheet(m, rows)
    save(m, "tea_mug")


def hearth_flame():
    """One wide fire for the stone hearth, .4 tall, with every lick rising from the same bed of embers.
    It has a finish of its own that glows in the colors it is painted in."""
    m = Relief()
    rng = random.Random(2)
    for i in range(17):
        a, r = i*2.4, .2*math.sqrt((i+.5)/17)
        ball(m, (r*1.25*math.cos(a), .012+.012*rng.random(), .6*r*math.sin(a)), (rng.uniform(.028, .042), rng.uniform(.018, .026), rng.uniform(.026, .036)), ("e8662a", "c9441f", "f08a2c")[i % 3], 12)
    # Where each lick stands, its height, its girth, how it bows and which way its tip curls.
    for k, (x, z, h, r, bow) in enumerate(((.0, -.03, .38, .095, .05), (-.115, -.015, .28, .082, -.055), (.125, -.01, .32, .082, .05), (-.215, .01, .17, .064, -.04), (.225, .005, .19, .064, .045), (-.05, .045, .2, .068, .04), (.075, .05, .155, .06, -.035))):
        path = []
        for i in range(11):
            t = i/10
            girth = r*(.62+1.5*t-2.1*t*t)/.89 if t < .36 else r*(1-(t-.36)/.64)**1.15
            # Out, back in, and a hook at the very tip.
            way = bow*math.sin(t*math.pi*1.45)-.75*bow*max(0, t-.72)**1.3*4
            path.append(((x*(1-.42*t)+way, .01+h*t, z), max(girth, .0012), 1))

        def flatten(p, a, row, tint, z=z, h=h, k=k):
            high = min(1, max(0, p[1]/.34+.05*math.sin(3*a+k)))
            low = p[1]/max(h, .01)
            tone = blend("ffcf63", "f08a2c", high/.4) if high < .4 else blend("f08a2c", "d9481f", (high-.4)/.45)
            tone = blend(tone, "d9481f", max(0, low-.5)*1.5)
            return (p[0], p[1], z+(p[2]-z)*.5), paint(tone, 1)
        m.sweep(path, "ffffff", 18, X, soften=True, deform=flatten)
    save(m, "hearth_flame")


def _clay(m, r=.075, h=.11):
    pot(m, (0, 0, 0), (0, 1, 0), r, h, "c66b42")
    # A saucer keeps the sill dry.
    m.profile((0, -.001, 0), [(0, r*.9, .75), (.004, r*1.12, .85), (.014, r*1.2, .98), (.019, r*1.2, 1.05), (.016, r*1.1, .95), (.008, r*.9, .85)], "b65f3a", 26)


def blade(m, root, way, long, wide, color, droop=.3, curl=.18, shades=(.78, 1.08), tip=.1):
    """A soft blade from a root, both sides painted. "way" is the turn around Y."""
    c, s = math.cos(way), math.sin(way)
    rows = []
    n = 7
    for i in range(n+1):
        t = i/n
        out = long*(.35*t+droop*t*t)
        up = long*(1.0*t-droop*.75*t*t)
        half = wide*math.sin(math.pi*min(1, .12+.86*t))**.8*(1 if t < 1 else tip)
        shade = shades[0]+(shades[1]-shades[0])*t
        row = []
        for side in (-1, -.45, 0, .45, 1):
            lift = curl*half*abs(side)
            frill = .1*half*math.sin(i*2.4+side*4)*abs(side)
            x = out-lift*.8
            z = side*half
            row.append(((root[0]+x*c-z*s, root[1]+up+lift+frill, root[2]+x*s+z*c), shade*(1.07 if side == 0 else 1)))
        rows.append(row)
    sheet(m, [[(p, color, k) for p, k in row] for row in rows])


def ruffle(m, at, way, size, tones, lean, lobes=0, n=36, waves=6, frill=.13):
    """A round leaf with a wavy rim, cupped upwards and leaning out by "lean". "tones" are its heart and
    its rim. With "lobes" it is cut into fingers, like parsley."""
    c, s = math.cos(way), math.sin(way)
    for back in (False, True):
        rings = []
        for r in (.02, .45, .8, 1):
            row = []
            for i in range(n):
                b = i*math.tau/n
                reach = r
                if lobes:
                    # The first finger points ahead, and there is none at the stalk.
                    cut = abs(math.cos(lobes*b/2))**.6
                    reach *= 1-r*(.5*(1-cut)+.1*(i % 2))
                u, v = reach*math.cos(b), reach*math.sin(b)
                wave = max(0, (r-.6)/.4)**1.3
                lift = .42*r*r+frill*wave*math.sin(b*waves+.6*math.sin(b*2))
                x = u*math.sin(lean)*1.05-lift*math.cos(lean)*.4+u*.25
                y = u*math.cos(lean)+lift*math.sin(lean)
                p = (at[0]+size*(x*c-v*s), at[1]+size*y, at[2]+size*(x*s+v*c))
                shade = .86+.2*r+.1*wave*math.sin(b*waves)
                row.append(m.point(p, paint(blend(tones[0], tones[1], r*r), shade*(.86 if back else 1))))
            rings.append(row)
        for a, b in zip(rings, rings[1:]):
            m.strip(*((b, a) if back else (a, b)))


def sill_greens():
    """A shallow wooden tray of cut-and-come lettuce: just sown, sprouting and ready to snip."""
    for stage in range(3):
        m = Relief()
        rng = random.Random(4)
        for z in (-.07, .07):
            m.block(0, .035, .272, .066, z-.008, z+.008, OAK, .008, closed=True)
        for x in (-.125, .125):
            m.block(x*1.03, .037, .02, .074, -.083, .083, HONEY, .006, closed=True)
        m.block(0, .03, .236, .044, -.062, .062, SOIL, closed=True)
        for i in range(26):
            ball(m, (rng.uniform(-.105, .105), .053, rng.uniform(-.052, .052)), (.009, .005, .009), ("6b4b37", "4c3528")[i % 2], 8)
        if stage == 0:
            for i in range(11):
                ball(m, (-.1+.02*i, .0575, rng.uniform(-.04, .04)), (.0045, .0035, .0045), "e6d6b0", 8)
        elif stage == 1:
            for i in range(20):
                x, z = -.1+.05*(i % 5)+rng.uniform(-.01, .01), -.045+.03*(i//5)+rng.uniform(-.006, .006)
                h = rng.uniform(.03, .045)
                m.cord([(x, .05, z), (x+.003, .05+h, z)], .0026, "c7dc8c", 6)
                turn = rng.uniform(0, 6)
                for s in (0, math.pi):
                    blade(m, (x+.002, .049+h, z), turn+s, .017, .008, "93c255", .8)
        else:
            for k, (x, z) in enumerate(((-.082, -.028), (-.028, .026), (.03, -.026), (.084, .026), (-.084, .034), (.086, -.03))):
                red = k == 3
                # Loose rosettes: broad outer leaves that lean, and a pale curled heart.
                ball(m, (x, .058, z), (.022, .02, .022), "a9cf6a", 12)
                for i in range(9):
                    a, inner = i*2.4+k, i > 5
                    size = .0235 if inner else .034
                    out, up = (.01, .028) if inner else (.027, .013)
                    c, s = math.cos(a), math.sin(a)
                    tones = (("c9d67e", "a4604f") if inner else ("8fae58", "8a3f4a")) if red else (("d5e08c", "a9cf6a") if inner else ("a9cf6a", "7fb04e"))
                    ruffle(m, (x+out*c, .05+up, z+out*s), a, size, tones, .35 if inner else .9, n=24 if inner else 36)
        save(m, "sill_greens_%d" % stage)


def sill_chives():
    """A clay pot of chives. The full pot has two buds."""
    for stage in range(3):
        m = Relief()
        _clay(m)
        rng = random.Random(8)
        for i in range((5, 16, 38)[stage]):
            a, r = rng.uniform(0, math.tau), .045*math.sqrt(rng.random())
            h = (.035, .09, .17)[stage]*rng.uniform(.75, 1.1)
            lean = (.1+r*7)*h
            x, z = r*math.cos(a), r*math.sin(a)
            tip = (x+lean*math.cos(a), .1+h, z+lean*math.sin(a))
            m.sweep([((x, .1, z), .004, .7), ((x+.3*lean*math.cos(a), .1+.55*h, z+.3*lean*math.sin(a)), .0038, .95), (tip, .0012, 1.12)], ("6f9f52", "5f9150", "85b060")[i % 3], 6)
        if stage == 2:
            for x, z, h in ((.02, .012, .19), (-.028, -.01, .175)):
                m.cord([(x*.5, .1, z*.5), (x, .1+h, z)], .0032, "7fa35c", 6)
                ball(m, (x, .108+h, z), (.013, .017, .013), "b98ac9", 12)
        save(m, "sill_chives_%d" % stage)


def sill_parsley():
    """A clay pot of curly parsley."""
    for stage in range(3):
        m = Relief()
        _clay(m)
        rng = random.Random(5)
        count = (4, 9, 24)[stage]
        for i in range(count):
            a = i*2.4
            # The oldest stalks stand outside and hang over the rim.
            t = i/count
            r = .008+.034*t
            h = (.03, .065, .115)[stage]*(1.1-.8*t*t)*rng.uniform(.9, 1.1)
            lean = .25*h+r*(.6, 1.0, 1.55)[stage]
            c, s = math.cos(a), math.sin(a)
            tip = ((r+lean)*c, .1+h, (r+lean)*s)
            m.sweep([((r*c, .1, r*s), .0024, .85), (((r+.3*lean)*c, .1+h*.62, (r+.3*lean)*s), .002, 1), (tip, .0014, 1.05)], "7fa65a", 7)
            size = (.013, .019, .0265)[stage]
            old = ("3f7a3a", "5c9a48", "86b85c")
            for k, side in enumerate((0, -1.25, 1.25)):
                b = a+side
                back = 0 if k == 0 else size*.35
                at = (tip[0]-back*c+.3*size*math.cos(b), tip[1]-back*.5, tip[2]-back*s+.3*size*math.sin(b))
                ruffle(m, at, b, size*(1 if k == 0 else .82), (old[(i+k) % 2], old[1+(i+k) % 2]), .5+.55*t+.25*math.sin(i*2), 3, 26, 7, .2)
        save(m, "sill_parsley_%d" % stage)


GLASS = ((0, .035, .8), (.004, .046, .9), (.03, .056, .98), (.06, .052, 1.02), (.09, .034, 1.06), (.1, .03, 1.1), (.112, .036, 1.1), (.13, .048, 1.08), (.137, .049, 1.14), (.137, .044, 1.0), (.12, .036, .85))


def _glass(m, stage):
    """A pinched glass of water with a bulb in its cup, and the roots that show through."""
    m.profile((0, 0, 0), GLASS, "9cc9d3", 36)

    def wide(y):
        for (a, r, _), (b, q, _) in zip(GLASS, GLASS[1:]):
            if a <= y <= b:
                return r+(q-r)*(y-a)/(b-a)
    rng = random.Random(3)
    count = (6, 12, 17, 17)[stage]
    for i in range(count):
        a = i*math.tau/count+rng.uniform(-.12, .12)
        low = (.072, .044, .016, .016)[stage]*rng.uniform(.9, 1.7)
        path = []
        for k in range(9):
            t = k/8
            y = .093+(low-.093)*t
            b = a+.13*math.sin(t*5+i)*t
            # Half of it lies in the glass, so that only a soft line shows.
            r = wide(y)-.0006
            path.append(((r*math.cos(b), y, r*math.sin(b)), .0023*(1-.68*t), 1-.06*t))
        m.sweep(path, "efeada", 6)
    skin, flake = "8a5068", "b98a78"
    outline = ((0, .024, .8), (.012, .038, .92), (.03, .0425, 1), (.05, .035, 1.04), (.066, .019, 1.08), (.076, .009, 1.1))
    m.profile((0, .108, 0), outline, skin, 28)
    # Papery skins that come away at the top.
    for i in range(7):
        a = i*math.tau/7+.3
        rows = []
        for h, r, w in ((.03, .0426, .0007), (.04, .0412, .0032), (.052, .0345, .0034), (.064, .0233, .002), (.071, .016, .0004)):
            rows.append([(((r+.0007)*math.cos(a-k*w/r), .108+h, (r+.0007)*math.sin(a-k*w/r)), blend(skin, flake, .2+.3*(i % 3)/2), .95+3*h) for k in (-1, 0, 1)])
        sheet(m, rows)


def floret(m, at, way, tip, size, tone, deep, open_by=1.0):
    """One star of a hyacinth: a short tube, six petals that curl back and a dark throat. It looks out along
    "way", raised by "tip"."""
    c, s = math.cos(way), math.sin(way)
    ahead = (math.cos(tip)*c, math.sin(tip), math.cos(tip)*s)
    side = (-s, 0, c)
    up = (-math.sin(tip)*c, math.cos(tip), -math.sin(tip)*s)

    def place(out, around, reach):
        u, v = reach*math.cos(around), reach*math.sin(around)
        return tuple(at[i]+ahead[i]*out+side[i]*u+up[i]*v for i in range(3))
    m.sweep([(place(-size*1.3, 0, 0), size*.2, .8), (place(-size*.5, 0, 0), size*.33, .95), (place(-size*.05, 0, 0), size*.27, .9)], deep, 9)
    for k in range(6):
        b = k*math.tau/6+.26
        rows = []
        for t in (0, .34, .7, 1):
            reach = size*(.12+(.98 if k % 2 else .88)*t*open_by)
            out = size*(.62*t-.95*t*t*open_by+.05*(k % 2))
            half = .4*math.sin(math.pi*(.16+.74*t))
            rows.append([(place(out+size*.1*abs(j)*(1-t), b+j*half*size*.62/max(reach, size*.24), reach), blend(deep, tone, .15+1.7*t), .92+.16*t+(.07 if j == 0 else 0)) for j in (-1, 0, 1)])
        sheet(m, rows)
    ball(m, place(size*.08, 0, 0), (size*.13,)*3, blend(deep, "2f2a4a", .3), 8)


def sill_hyacinth():
    """A hyacinth bulb forced in water: roots, a shoot, a bud, and then in flower in three colors."""
    leaf = "5f9a4c"
    for stage in range(3):
        m = Relief()
        _glass(m, stage)
        if stage == 0:
            m.profile((0, .176, 0), [(0, .0085, .85), (.008, .0088, .95), (.017, .0055, 1.05), (.022, .0008, 1.12)], "b9d08a", 14)
        elif stage == 1:
            for i in range(5):
                blade(m, (.004*math.cos(i*1.257), .174, .004*math.sin(i*1.257)), i*1.257, .07, .0125, "6fa653", .02, .7)
        else:
            for i in range(5):
                blade(m, (.005*math.cos(i*1.257), .172, .005*math.sin(i*1.257)), i*1.257, .135, .0185, leaf, .16, .6)
            m.cord([(0, .172, 0), (0, .21, 0)], .0085, "8fb574", 10)
            for w in range(9):
                t = w/8
                count = (5, 7, 8, 8, 7, 6, 5, 3, 1)[w]
                r = .0225*math.sin(math.pi*(.22+.74*t))**.8*(1 if w < 8 else 0)
                for i in range(count):
                    a = (i+.5*(w % 2))*math.tau/count
                    ball(m, (r*math.cos(a), .208+.086*t, r*math.sin(a)), (.0088-.002*t, .0125-.003*t, .0088-.002*t), blend("8a8fd0", "93b46e", .35+.65*t), 10)
        save(m, "sill_hyacinth_%d" % stage)
    for name, tone, deep in (("blue", "8f95dc", "5b62b5"), ("pink", "f2a9bd", "d8708f"), ("white", "fdf6e6", "dfd2a6")):
        m = Relief()
        _glass(m, 3)
        for i in range(5):
            a = i*1.257+.3
            blade(m, (.007*math.cos(a), .172, .007*math.sin(a)), a, .165, .0225, leaf, .24, .55)
        m.cord([(0, .172, 0), (.002, .37, 0)], .0085, "7fa765", 12)
        # Staggered rows, plump at a third of the way up and closed over at the top.
        for w, (count, y, r, size) in enumerate(((5, .226, .03, .0215), (7, .246, .0375, .0235), (7, .268, .0385, .0235), (7, .29, .035, .0225), (6, .311, .029, .0205), (5, .33, .022, .018))):
            for i in range(count):
                a = (i+.5*(w % 2)+.12*math.sin(i*5+w))*math.tau/count
                floret(m, (r*math.cos(a), y+.003*math.sin(i*3+w), r*math.sin(a)), a, -.28+.19*w, size, tone, deep, 1 if w < 5 else .8)
        for i, (r, y) in enumerate(((.011, .346), (.011, .347), (.011, .345), (.011, .348), (0, .36))):
            a = i*math.tau/4
            ball(m, (r*math.cos(a), y, r*math.sin(a)), (.0085, .0125, .0085), blend(tone, "a9c98a", .35+.09*i), 12)
        save(m, "sill_hyacinth_%s" % name)


if __name__ == "__main__":
    parts = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else ["fire_kettle", "tea_mug", "hearth_flame", "sill_greens", "sill_chives", "sill_parsley", "sill_hyacinth"]
    for part in parts:
        globals()[part]()
