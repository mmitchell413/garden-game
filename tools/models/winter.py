"""What a winter evening in the cottage needs: a kettle on a crane that swings over the stone hearth,
a mug, and the pots on the sunny windowsill at every stage of growing.
Run with Blender --background --python tools/models/winter.py, or plain python with bpy installed.
Follow with finish.py -- fire_kettle tea_mug sill_.
"""
import math
import random
import sys
from pathlib import Path

import bpy  # noqa: F401, before mathutils

sys.path.insert(0, str(Path(__file__).resolve().parent))
from cottage import Relief
from decorations import ball, beam, hoop, pot
from garden_kit import Z, paint
from market import CREAM, DARK, HONEY, OAK
from structures import BRASS, TEAL, save

IRON = "4b4a52"
SOIL = "5b4030"


def petal(m, at, r, color):
    """A bead with six sides, for petals too small to need more."""
    x, y, z = at
    ends = [m.point((x, y+r, z), paint(color, 1.08)), m.point((x, y-r, z), paint(color, .84))]
    band = [m.point((x+r*math.cos(i*math.tau/6), y, z-r*math.sin(i*math.tau/6)), paint(color)) for i in range(6)]
    for i in range(6):
        m.faces.extend([(band[i], band[(i+1) % 6], ends[0]), (band[(i+1) % 6], band[i], ends[1])])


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
    """A fat stoneware mug of tea, .1 tall, with its handle at +X and a painted leaf in front."""
    m = Relief()
    m.profile((0, 0, 0), [(0, .03, .75), (.003, .04, .85), (.018, .046, .95), (.05, .049, 1), (.084, .045, 1.02), (.094, .0455, 1.08), (.098, .042, 1.1), (.095, .038, .95), (.08, .037, .8)], CREAM, 28)
    hoop(m, ring((0, .017, 0), .0465, .0045, 28), TEAL, 6)
    m.profile((0, .078, 0), [(0, .0375, .9), (.0015, .02, 1.02), (.002, .002, 1.05)], "a8622c", 24)
    m.cord([(.044, .074, 0), (.07, .078, 0), (.083, .055, 0), (.072, .032, 0), (.044, .026, 0)], .008, CREAM, 9)
    for s in (-1, 1):
        ball(m, (s*.011, .052+.003*s, .0475), (.012, .0065, .004), "7d9a5a", 10)
    save(m, "tea_mug")


def _clay(m, r=.075, h=.11):
    pot(m, (0, 0, 0), (0, 1, 0), r, h, "c66b42")
    # A saucer keeps the sill dry.
    m.profile((0, -.001, 0), [(0, r*.9, .75), (.004, r*1.12, .85), (.014, r*1.2, .98), (.019, r*1.2, 1.05), (.016, r*1.1, .95), (.008, r*.9, .85)], "b65f3a", 26)


def _leaf(m, root, way, long, wide, color, droop=.3, curl=.18, shades=(.78, 1.08)):
    """A soft blade from a root, both sides painted. "way" is the turn around Y."""
    c, s = math.cos(way), math.sin(way)
    rows = []
    n = 7
    for i in range(n+1):
        t = i/n
        out = long*(.35*t+droop*t*t)
        up = long*(1.0*t-droop*.75*t*t)
        half = wide*math.sin(math.pi*min(1, .12+.86*t))**.8*(1 if t < 1 else .1)
        shade = shades[0]+(shades[1]-shades[0])*t
        row = []
        for side in (-1, -.45, 0, .45, 1):
            lift = curl*half*abs(side)
            frill = .1*half*math.sin(i*2.4+side*4)*abs(side)
            x = out-lift*.8
            z = side*half
            row.append(((root[0]+x*c-z*s, root[1]+up+lift+frill, root[2]+x*s+z*c), shade*(1.07 if side == 0 else 1)))
        rows.append(row)
    for back in (False, True):
        lines = [[m.point(p, paint(color, k*(.86 if back else 1))) for p, k in row] for row in rows]
        for a, b in zip(lines, lines[1:]):
            for j in range(4):
                quad = (a[j], a[j+1], b[j+1], b[j])
                quad = quad[::-1] if back else quad
                m.faces.extend([(quad[0], quad[1], quad[2]), (quad[0], quad[2], quad[3])])


def ruffle(m, at, way, size, color, lean):
    """A round lettuce leaf with a wavy rim, cupped upwards and leaning out by "lean"."""
    c, s = math.cos(way), math.sin(way)
    n = 18
    for back in (False, True):
        rings = []
        for r in (0, .5, .85, 1):
            row = []
            for i in range(n):
                b = i*math.tau/n
                u, v = r*math.cos(b), r*math.sin(b)
                lift = .42*r*r+(.13*math.sin(b*6) if r > .8 else 0)
                x = u*math.sin(lean)*1.05-lift*math.cos(lean)*.4+u*.25
                y = u*math.cos(lean)+lift*math.sin(lean)
                p = (at[0]+size*(x*c-v*s), at[1]+size*y, at[2]+size*(x*s+v*c))
                row.append(m.point(p, paint(color, (.84+.28*r)*(.88 if back else 1))))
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
                    _leaf(m, (x+.002, .049+h, z), turn+s, .017, .008, "93c255", .8)
        else:
            for k, (x, z) in enumerate(((-.082, -.028), (-.028, .026), (.03, -.026), (.084, .026), (-.084, .034), (.086, -.03))):
                red = k in (1, 3)
                # Loose rosettes: broad outer leaves that lean, and a pale curled heart.
                for i in range(8):
                    a, inner = i*2.4+k, i > 4
                    size = .021 if inner else .029
                    out, up = (.011, .042) if inner else (.028, .027)
                    c, s = math.cos(a), math.sin(a)
                    tone = ("a4604f" if not inner else "b98a5a") if red else ("bcd873" if inner else "82b650")
                    m.cord([(x, .05, z), (x+out*.7*c, .05+up*.8, z+out*.7*s)], .005, "cfe09a", 6)
                    ruffle(m, (x+out*c, .05+up, z+out*s), a, size, tone, .35 if inner else .85)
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
        for i in range((4, 9, 19)[stage]):
            a = i*2.4
            r = .008+.032*(i/19)
            h = (.03, .065, .115)[stage]*(1.12-.5*i/19)*rng.uniform(.9, 1.1)
            lean = .3*h+r*(.6, 1.0, 1.5)[stage]
            x, z = r*math.cos(a), r*math.sin(a)
            tip = (x+lean*math.cos(a), .1+h, z+lean*math.sin(a))
            m.cord([(x, .1, z), ((x+tip[0])/2-.1*lean*math.cos(a), .1+h*.6, (z+tip[2])/2-.1*lean*math.sin(a)), tip], .0032, "94b865", 6)
            size = (.011, .017, .023)[stage]
            for k in range(5):
                b = a+k*math.tau/5
                off = size*.85 if k else 0
                ball(m, (tip[0]+off*math.cos(b), tip[1]+(.4*size if not k else 0)+rng.uniform(-.003, .003), tip[2]+off*math.sin(b)), (size*.62, size*.46, size*.62), ("4f8f3f", "62a34c", "447f3a")[(i+k) % 3], 10)
        save(m, "sill_parsley_%d" % stage)


def _glass(m, stage):
    """A pinched glass of water with a bulb in its cup, and the roots that show through."""
    m.profile((0, 0, 0), [(0, .035, .8), (.004, .046, .9), (.03, .056, .98), (.06, .052, 1.02), (.09, .034, 1.06), (.1, .03, 1.1), (.112, .036, 1.1), (.13, .048, 1.08), (.137, .049, 1.14), (.137, .044, 1.0), (.12, .036, .85)], "9cc9d3", 34)
    hoop(m, ring((0, .099, 0), .0315, .004, 24), HONEY, 6)
    # A streak of light down one side.
    m.cord([(.034, .024, .043), (.036, .045, .0415), (.031, .068, .038)], .0035, "eaf6f5", 7)
    rng = random.Random(3)
    for i in range((5, 11, 15, 15)[stage]):
        a = i*2.4
        low = (.075, .045, .024, .024)[stage]*rng.uniform(.9, 1.3)
        path = []
        for k in range(5):
            y = .092+(low-.092)*k/4
            r = (.033 if y > .08 else .0525 if y < .066 else .046)+.0008
            b = a+.16*math.sin(k*1.7+i)
            path.append((r*math.cos(b), y, r*math.sin(b)))
        m.cord(path, .0021, "f3efdc", 5)
    m.profile((0, .108, 0), [(0, .024, .8), (.012, .038, .95), (.03, .042, 1), (.05, .034, 1.05), (.066, .018, 1.1), (.074, .008, 1.1)], "a5587a", 26)
    for i in range(9):
        a = i*math.tau/9
        m.cord([(.0395*math.cos(a), .122, .0395*math.sin(a)), (.0425*math.cos(a+.06), .138, .0425*math.sin(a+.06)), (.03*math.cos(a), .162, .03*math.sin(a))], .0016, "7d3e58", 5)


def sill_hyacinth():
    """A hyacinth bulb forced in water: roots, a shoot, a bud, and then in flower in three colors."""
    for stage in range(3):
        m = Relief()
        _glass(m, stage)
        if stage == 0:
            ball(m, (0, .184, 0), (.007, .013, .007), "b9d08a", 10)
        elif stage == 1:
            for i in range(5):
                _leaf(m, (0, .168, 0), i*1.257, .07, .013, "6fa653", .04, .7)
        else:
            for i in range(6):
                _leaf(m, (0, .166, 0), i*1.047, .13, .016, "5f9a4c", .2, .6)
            for i in range(26):
                t = i/26
                a = i*2.4
                r = .021*math.sin(math.pi*(.25+.7*t))
                ball(m, (r*math.cos(a), .2+.085*t, r*math.sin(a)), (.009, .012, .009), "8fae76" if i % 3 else "9a9fc4", 10)
        save(m, "sill_hyacinth_%d" % stage)
    for name, tone, deep in (("blue", "7d86d6", "5b62b5"), ("pink", "ef9fb6", "d8708f"), ("white", "fbf3e2", "e3d3ae")):
        m = Relief()
        _glass(m, 3)
        for i in range(6):
            _leaf(m, (0, .166, 0), i*1.047+.3, .17, .018, "5f9a4c", .42, .55)
        m.cord([(0, .17, 0), (.002, .36, 0)], .0085, "7fa765", 10)
        # Whorls of little stars that lean out, smaller towards the tip.
        for w in range(9):
            t = w/8
            y = .222+.142*t
            count = 7 if w < 7 else 4
            for i in range(count):
                a = (i+.5*(w % 2))*math.tau/count
                size = .0185*(1-.42*t*t)
                reach = .036*(1-.55*t*t)
                c, s = math.cos(a), math.sin(a)
                at = (reach*c, y, reach*s)
                m.cord([(.006*c, y-.004, .006*s), at], .0055, deep, 7)
                for k in range(6):
                    b = k*math.tau/6
                    side, up = math.cos(b)*size*.72, math.sin(b)*size*.72
                    petal(m, (at[0]+.35*size*c-side*s, at[1]+up, at[2]+.35*size*s+side*c), size*.46, deep if w < 2 and k % 2 == 0 else tone)
                petal(m, (at[0]+.62*size*c, at[1], at[2]+.62*size*s), size*.26, deep)
        save(m, "sill_hyacinth_%s" % name)


if __name__ == "__main__":
    parts = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else ["fire_kettle", "tea_mug", "sill_greens", "sill_chives", "sill_parsley", "sill_hyacinth"]
    for part in parts:
        globals()[part]()
