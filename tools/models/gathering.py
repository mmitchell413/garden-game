"""Build the hatchet and pick, the resource nodes, the materials and the crafted decorations.

The stones are sculpted, so this needs Blender's Python like sculpted.py does:
    blender --background --python tools/models/gathering.py
Run finish.py afterwards. Logs lie along Z, because the bark in structures.gdshader does.
"""
import sys
from math import cos, pi, sin, tau
from pathlib import Path

import bpy  # noqa: F401  Has to come before mathutils outside Blender.
from mathutils import noise

sys.path.insert(0, str(Path(__file__).resolve().parent))
import sculpted  # noqa: E402
from boundaries import flower, sprig  # noqa: E402
from cottage import Relief  # noqa: E402
from garden_kit import Model, O, X, Y, Z, add, mul, paint, sub, unit  # noqa: E402
from market import CREAM, DARK, HONEY, OAK, oval  # noqa: E402
from structures import BRASS, ROPE, TEAL, collar, rope, save  # noqa: E402
from tools import IRON, band, plate, shaft, stud  # noqa: E402
from wildlife import plume  # noqa: E402

CLAY, CLAY_DARK = "c67a52", "9c573d"
WILLOW, WILLOW_DARK = "b98f4c", "8a6a38"
MOSS = ("779643", "9dad56", "aec063")
STONES = sculpted.RIVER


# --- Tools ---------------------------------------------------------------------------------

def hatchet():
    m = Model()
    m.profile(O, [(-.44, .027, .8), (-.39, .03, 1), (-.2, .025, 1.03), (0, .027, 1), (.09, .031, 1.05),
                  (.125, .038, .96), (.14, .03, .8)], "b07843", 16, Z, soften=True)
    for i in range(5):
        band(m, -.06+i*.012, .031, "d9b679" if i % 2 else "bb9358", .012)
    # The eye of the head wraps the handle, and the blade widens away from it, downwards.
    for z, r in ((-.405, .047), (-.375, .05), (-.345, .047)):
        band(m, z, r, IRON, .034)
    plate(m, [(0, .034, 0, 0, .8, 0), (.03, .04, 0, 0, .94, 0), (.075, .058, 0, 0, 1, .004),
              (.12, .082, 0, 0, 1.06, .01), (.142, .092, 0, 0, 1.3, .013)], .013, O)
    # plate() builds along -Z in the XZ plane. Turn it so the edge faces down below the handle.
    first = len(m.points)-5*18
    for i in range(first, len(m.points)):
        x, y, z = m.points[i]
        m.points[i] = (y, z-.035, x-.375)
    m.profile((0, .04, -.375), [(-.01, .034, .8), (.022, .034, 1), (.034, .028, 1.1)], IRON, 10, Y)
    m.save("hatchet")


def pick():
    m = Model()
    shaft(m, .7, .268)
    band(m, .233, .034, OAK, .022)
    band(m, -.7, .046, IRON, .075)
    band(m, -.655, .038, BRASS, .014)
    # A gently curved head with one point and one narrow chisel end.
    for side in (-1, 1):
        path = [((0, side*.02, -.7), .034, .92), ((0, side*.1, -.698), .031, 1), ((0, side*.19, -.685), .025, 1.04),
                ((0, side*.262, -.662), .016, 1.1), ((0, side*.312, -.64), .005 if side < 0 else .012, 1.34)]
        m.sweep(path, "717d89", 10, X, soften=True)
    stud(m, (.044, 0, -.7), .012, X)
    stud(m, (-.044, 0, -.7), .012, mul(X, -1))
    m.save("pick")


# --- Shared parts --------------------------------------------------------------------------

def stone(m, at, size, seed, triangles=900, tones=STONES, moss=.5, square=0, rough=.085):
    """One worn stone, "size" being its half-widths, set into a larger model.

    "square" from 0 to 1 is how far it was dressed into a block."""
    balls = [(O, .8, (1, 1, 1))]
    for i in range(5):
        a = i*sculpted.GOLDEN+seed
        balls.append(((.3*cos(a), .2*sin(a*1.7), .3*sin(a)), .58, (1, .95, 1)))
    points, faces, ways = sculpted.fuse(balls, .09, triangles, rough, seed, 1.5)
    if square:
        points = [p*(p.length/max(map(abs, p)))**square for p in points]
    widest = [max(abs(p[k]) for p in points) for k in range(3)]
    opened = sculpted.creases(points, faces, ways, .5)
    first = len(m.points)
    for i, p in enumerate(points):
        q = tuple(p[k]/widest[k] for k in range(3))
        broad = .5+.5*noise.noise((q[0]*1.6+seed, q[1]*1.6, q[2]*1.6))
        tone = sculpted.mix(paint(tones[0]), paint(tones[1]), broad)
        tone = sculpted.mix(tone, paint(tones[2]), .4*sculpted.smooth(.2, -.8, q[1]))
        # Layers of a paler and a rosier stone, and small chips that show fresh rock.
        layer = q[1]*5.2+1.6*noise.noise((q[0]*1.3, seed*2.1, q[2]*1.3))+.8*q[0]
        band = .5+.5*sin(layer*2.2+seed)
        tone = sculpted.mix(tone, sculpted.mix(paint(tones[2]), paint(tones[1]), .3), .42*sculpted.smooth(.62, .9, band))
        tone = mul(tone, 1-.16*sculpted.smooth(.12, 0, abs(band-.5)))
        chip = noise.noise((q[0]*4.1+seed, q[1]*4.1, q[2]*4.1+seed))
        tone = mul(tone, 1+.17*sculpted.smooth(.28, .5, chip)-.13*sculpted.smooth(.3, .52, -chip))
        green = moss*sculpted.smooth(.6, .85, ways[i].y*.7+.4*noise.noise((q[0]*2, seed, q[2]*2)))
        tone = sculpted.mix(tone, paint("8f9a45"), green)
        m.point(add(at, tuple(q[k]*size[k] for k in range(3))), mul(tone, (.68+.32*opened[i])*(.93+.09*q[1])))
    m.faces.extend(tuple(first+k for k in face) for face in faces)


def lump(m, at, size, seed, tones=("c97a56", "d68d64", "8f4730"), dents=7, n=44, square=0):
    """Soft clay that was squeezed in a hand: thumb dents with raised, smoother rims."""
    marks = []
    for i in range(dents):
        y = .92-1.5*(i+.5)/dents
        a = i*sculpted.GOLDEN+seed
        s = (1-y*y)**.5
        marks.append(((s*cos(a), y, s*sin(a)), .4+.12*sin(3*i+seed)))
    rows = round(n*.6)
    last = None
    for i in range(rows+1):
        b = .04+(pi-.08)*i/rows
        ring = []
        for j in range(n):
            a = j*tau/n
            way = (sin(b)*cos(a), cos(b), sin(b)*sin(a))
            k = 1+.09*noise.noise((way[0]*1.3+seed, way[1]*1.3, way[2]*1.3))
            if square:
                k *= sum(abs(v)**6 for v in way)**(-square/6)
            shade = 1.0
            for spot, wide in marks:
                off = (2-2*sum(u*v for u, v in zip(way, spot)))**.5/wide
                k -= .13*sculpted.smooth(1, .15, off)-.035*sculpted.smooth(.35, 0, abs(off-1.08))
                shade += -.24*sculpted.smooth(1, .3, off)+.16*sculpted.smooth(.3, 0, abs(off-1.06))
            # Faint streaks where fingers slid over it.
            streak = sin(17*way[1]+5*noise.noise((way[0]*2, way[1]*2+seed, way[2]*2))+3*way[0])
            tone = sculpted.mix(paint(tones[0]), paint(tones[1]), .3+.3*noise.noise(mul(way, 2.1))+.12*streak)
            tone = sculpted.mix(tone, paint(tones[2]), .5*sculpted.smooth(-.2, -.95, way[1]))
            ring.append(m.point(add(at, tuple(s*w*k for s, w in zip(size, way))), mul(tone, shade)))
        if last:
            m.strip(last, ring)
        else:
            m.cap(ring[::-1])
        last = ring
    m.cap(last)


def sawn(m, center, r, turn, axis=Z, color="e7b675", wobble=lambda a: 1):
    """A pale cut end with growth rings, drawn by the shader."""
    cut = len(m.points)
    flat = [k for k in range(3) if not axis[k]]

    def contour(p, a, row, tint):
        k = wobble(a)
        return tuple(center[i]+(p[i]-center[i])*(k if i in flat else 1) for i in range(3)), tint
    m.profile(center, [(0, .9*r, .73), (.01, .85*r, 1)], color, 22, axis=axis, ref=X if not axis[0] else Y, deform=contour)
    for k in range(cut, len(m.points)):
        u = (m.points[k][flat[0]]-center[flat[0]])/r-.09
        v = (m.points[k][flat[1]]-center[flat[1]])/r+.04
        m.regions[k] = (30+u*cos(turn)-v*sin(turn), u*sin(turn)+v*cos(turn))


def log(m, x, y, r, back, front, color, seed):
    def wobble(a):
        return 1+.045*sin(3*a+seed)+.03*cos(5*a-seed)

    def contour(p, a, row, tint):
        k = wobble(a)*(1+.03*sin(2.1*row+seed))
        return (x+(p[0]-x)*k, y+(p[1]-y)*k, p[2]), mul(tint, 1+.07*sin(a*4+seed))
    bark = len(m.points)
    span = front-back
    m.profile((x, y, 0), [(back, r*.93, .72), (back+.03, r, .95), (back+.33*span, r*1.03, .88), (back+.66*span, r*.97, .94),
                          (front-.03, r, .9), (front, r*.94, 1)], color, 16, axis=Z, deform=contour)
    m.mark("log_bark", bark)
    sawn(m, (x, y, front), r, seed*2.4, Z, wobble=wobble)
    sawn(m, (x, y, back), r, seed*1.7, mul(Z, -1), wobble=wobble)


def moss(m, center, reach, count, size=.05):
    for i in range(count):
        a = i*2.4
        k = .45+.55*((i*.618) % 1)
        plume(m, center, add(center, (reach*k*cos(a), .045+.02*sin(3*a), reach*k*sin(a))), size, MOSS[i % 3], distant=True)


def grass(m, spots, height=.2):
    first = len(m.points)
    for i, (x, z) in enumerate(spots):
        for j in range(5):
            a = i*1.9+j*tau/5
            plume(m, (x, -.02, z), (x+.09*cos(a), height*(.7+.3*sin(3*a+i)), z+.09*sin(a)), .017,
                  ("6f9345", "8fae50", "7da04a")[j % 3], normal=(cos(a), .2, sin(a)), distant=True)
    m.mark("tuft", first)


def scale(m, root, tip, width, color, up):
    """One cone scale: narrow at its root, broad and thick at its lip, with a pale beak in the middle."""
    along = sub(tip, root)
    side = unit((up[1]*along[2]-up[2]*along[1], up[2]*along[0]-up[0]*along[2], up[0]*along[1]-up[1]*along[0]))
    rings = []
    for t, wide, thick, k in ((0, .45, .1, .5), (.5, .86, .14, .72), (.82, 1, .24, 1), (.95, .84, .24, 1.22), (1, .5, .12, 1.36)):
        center = add(root, mul(along, t), mul(up, width*.18*t*t))
        rings.append([m.point(add(center, mul(side, width*wide*cos(b)), mul(up, width*thick*sin(b)*(1+.5*max(0, sin(b))**3))),
                              paint(color, k*(1 if sin(b) > -.2 else .7))) for b in (j*tau/7 for j in range(7))])
    for low, high in zip(rings, rings[1:]):
        m.strip(low, high)
    m.cap(rings[-1])
    beak = add(tip, mul(up, width*.2))
    m.profile(add(beak, (0, -width*.16, 0)), [(0, width*.2, .8), (width*.2, width*.17, 1), (width*.34, width*.03, 1.1)], "d9b184", 5, caps=False)


def pinecone(m, center, size, lean, turn, scales=52, plump=1, pointed=False):
    """Scales overlap in a spiral around a tapering heart. Axis leans away from upright.

    "pointed" closes the last scales over the tip, for cones that are seen from above."""
    axis = unit((sin(lean)*cos(turn), cos(lean), sin(lean)*sin(turn)))
    side = unit((axis[1], -axis[0], 0) if abs(axis[2]) < .9 else (0, axis[2], -axis[1]))
    over = (axis[1]*side[2]-axis[2]*side[1], axis[2]*side[0]-axis[0]*side[2], axis[0]*side[1]-axis[1]*side[0])
    m.sweep([(add(center, mul(axis, size*h)), size*r*plump, .62) for h, r in ((-1, .16), (-.7, .47), (0, .5), (.6, .31), (1, .06))],
            "7a4a2c", 14, side)
    for i in range(scales):
        t = (i+.5)/scales
        a = i*sculpted.GOLDEN
        h = -.9+1.75*t
        r = .56*plump*(1-abs(2*t-.72)**2*.42)
        out = add(mul(side, cos(a)), mul(over, sin(a)))
        root = add(center, mul(axis, size*h), mul(out, size*.2))
        tip = add(center, mul(axis, size*(h+.2)), mul(out, size*r))
        scale(m, root, tip, size*.25*plump*(40/scales)**.5*(1-.25*t), ("9b6238", "ab6e42", "8d5833")[i % 3], axis)
    if pointed:
        for i in range(8):
            a = i*sculpted.GOLDEN+1
            out = add(mul(side, cos(a)), mul(over, sin(a)))
            root = add(center, mul(axis, size*.7), mul(out, size*.2))
            tip = add(center, mul(axis, size*(.98+.03*i)), mul(out, size*(.2-.022*i)))
            plume(m, root, tip, size*.15*plump, ("9b6238", "b5774a", "86522f")[i % 3], normal=out, thickness=.4, distant=True)


# --- Nodes ---------------------------------------------------------------------------------

def fallen_log():
    m = Relief()
    log(m, 0, .235, .245, -.78, .72, "85563a", 1.3)
    log(m, .39, .145, .15, -.36, .55, "96643f", 3.1)
    # A broken side branch, and mushrooms that have moved in.
    m.sweep([((-.12, .35, -.25), .075, .8), ((-.27, .5, -.31), .062, .95), ((-.36, .63, -.33), .055, 1)], "7a4d33", 9, Z)
    sawn(m, (-.36, .632, -.33), .062, .4, Y)
    moss(m, (.02, .465, .2), .26, 13, .062)
    moss(m, (-.03, .47, -.5), .19, 9, .055)
    for x, y, z, s in ((-.215, .3, .35, 1), (-.235, .22, .47, .75), (-.2, .35, .5, .65)):
        collar(m, (x-.03*s, y, z), .02*s, .08*s, CREAM)
        oval(m, (x-.035*s, y+.05*s, z), (.062*s, .036*s, .062*s), "df8751", 10)
    grass(m, ((-.28, .1), (.2, .72), (.52, -.3), (-.2, -.72)))
    save(m, "node_wood")


def stone_pile():
    m = Relief()
    for i, (at, size) in enumerate([((-.18, .23, .02), (.4, .34, .36)), ((.33, .17, .12), (.29, .25, .3)),
                                    ((.1, .13, -.36), (.27, .2, .23)), ((.12, .49, -.04), (.22, .17, .2)),
                                    ((-.36, .08, .4), (.16, .12, .15)), ((.62, .06, -.16), (.13, .1, .12))]):
        stone(m, at, size, i+2, 1100 if i < 3 else 600, moss=.55 if i < 4 else .2)
    grass(m, ((-.6, .1), (.45, .42), (-.2, -.45), (.05, .45)), .17)
    save(m, "node_stone")


def clay_patch():
    m = Relief()
    # A shallow bank of wet earth, with cut steps where a spade has been.
    rows = 8
    last = None
    for i in range(rows):
        t = i/rows
        ring = []
        for j in range(30):
            a = j*tau/30
            edge = 1+.1*sin(3*a+1)+.06*sin(5*a)
            r = .74*(1-t)*edge
            h = .245*sculpted.smooth(0, .75, t)+.028*sin(4*a+9*t)*sin(pi*t)
            notch = sculpted.smooth(.25, .6, cos(a-.9))*sculpted.smooth(.1, .3, t)
            h *= 1-.5*notch
            shade = .78+.3*t+.09*sin(7*t*pi+2*sin(2*a))-.16*notch
            ring.append(m.point((r*cos(a), h-.015, r*sin(a)*.86), paint(CLAY, shade)))
        if last:
            m.strip(ring, last)
        last = ring
    m.cap(last[::-1])
    for i, (x, y, z, s) in enumerate(((.33, .12, .36, .13), (.52, .07, .2, .1), (-.24, .25, .1, .14), (.12, .22, -.2, .11), (-.5, .08, -.28, .09))):
        lump(m, (x, y, z), (s*1.1, s*.75, s), i+20, dents=4, n=26)
    grass(m, ((-.66, .22), (-.3, -.62), (.62, -.3)), .16)
    save(m, "node_clay")


def willow_clump():
    m = Relief()
    m.profile(O, [(-.04, .2, .6), (.1, .19, .86), (.19, .15, 1), (.235, .09, 1.05)], "7a5536", 12)
    m.mark("upright", scale=.4)
    for i in range(17):
        a = i*sculpted.GOLDEN
        lean = .12+.36*((i*.618) % 1)
        height = 1.28-.55*lean+.12*sin(i*3)
        base = (.12*cos(a)*(.4+lean), .13, .12*sin(a)*(.4+lean))
        path = []
        for k in range(6):
            t = k/5
            r = lean*(t**1.7)
            path.append((base[0]+cos(a)*r, base[1]+height*t, base[2]+sin(a)*r))
        m.sweep([(p, .017*(1-.62*k/5), .8+.07*k) for k, p in enumerate(path)], ("a87a3e", "c19548", "93733a")[i % 3], 6, X)
        for k in range(2, 6):
            for s in (-1, 1):
                b = a+s*(1.1+.3*sin(i+k))
                p = path[k]
                plume(m, p, (p[0]+.13*cos(b), p[1]+.075, p[2]+.13*sin(b)), .021,
                      ("8fae50", "a9c066", "779a46")[(i+k) % 3], distant=True)
    grass(m, ((-.24, .12), (.2, .2), (.1, -.26)), .18)
    save(m, "node_willow")


def cone_pile():
    m = Relief()
    # Fallen needles under the cones.
    for i in range(44):
        a = i*sculpted.GOLDEN
        r = .56*((i+.5)/44)**.5
        b = i*1.7
        plume(m, (r*cos(a), .012, r*sin(a)), (r*cos(a)+.17*cos(b), .03, r*sin(a)+.17*sin(b)), .012,
              ("a9743f", "8b5a35", "7d8a48")[i % 3], distant=True)
    for i, (x, y, z, s, lean) in enumerate(((-.17, .12, .06, .17, 1.4), (.17, .12, .1, .18, 1.25), (.02, .12, -.2, .165, 1.5),
                                          (.01, .3, .01, .17, .9), (.4, .09, -.08, .13, 1.5), (-.38, .09, -.16, .13, 1.35),
                                          (-.12, .09, .38, .125, 1.45))):
        pinecone(m, (x, y, z), s, lean, i*2.1, 40)
    save(m, "node_pinecone")


# --- Materials, for the inventory ----------------------------------------------------------

def materials():
    m = Relief()
    for x, y, i in ((-.17, .15, 1), (.17, .15, 2), (0, .42, 3)):
        log(m, x, y, .155, -.42, .42, ("96643f", "85563a", "a26d45")[i-1], i*1.3)
    for z in (-.2, .2):
        rope(m, [(-.3, .02), (-.36, .14), (-.3, .29), (-.16, .5), (0, .605), (.16, .5), (.3, .29), (.36, .14), (.3, .02), (0, -.025)], z, .023)
    save(m, "material_wood")
    m = Relief()
    stone(m, (-.13, .18, 0), (.28, .22, .25), 5, 1200, moss=0)
    stone(m, (.24, .13, .1), (.2, .16, .18), 8, 900, moss=0)
    stone(m, (.1, .1, .3), (.13, .1, .12), 11, 600, moss=0)
    save(m, "material_stone")
    m = Relief()
    # A slumped lump with a piece pulled off it, and a rolled ball beside it.
    lump(m, (-.06, .13, -.02), (.34, .17, .27), 35, dents=5, n=64)
    lump(m, (-.09, .27, -.03), (.21, .13, .18), 38, dents=4, n=52)
    lump(m, (.27, .09, .19), (.13, .105, .125), 33, dents=2, n=44)
    save(m, "material_clay")
    m = Relief()
    for i in range(15):
        a = i*sculpted.GOLDEN
        r = .15*((i+.4)/15)**.5
        x, z = r*cos(a), r*sin(a)
        m.sweep([((x*1.9, 0, z*1.9), .019, .75), ((x*1.25, .2, z*1.25), .02, .9), ((x, .38, z), .019, 1), ((x*1.12, .54, z*1.12), .018, 1),
                 ((x*1.45, .72, z*1.45), .015, 1), ((x*1.95, .87, z*1.95), .012, 1.08), ((x*2.5+.02*sin(i*2), 1.0, z*2.5), .007, 1.15)], ("a87a3e", "c19548", "93733a")[i % 3], 7, X)
    for y in (.35, .385, .42):
        collar(m, (0, y, 0), .172, .034, ROPE, n=18)
    save(m, "material_willow")
    m = Relief()
    pinecone(m, (-.1, .25, 0), .27, .2, 2)
    pinecone(m, (.27, .17, .12), .19, 1.0, .3)
    save(m, "material_pinecone")


# --- Crafted decorations -------------------------------------------------------------------

def log_stool():
    m = Relief()

    def wobble(a):
        return 1+.04*sin(3*a+1)+.025*cos(5*a)

    def contour(p, a, row, tint):
        k = wobble(a)
        return (p[0]*k, p[1], p[2]*k), mul(tint, 1+.08*sin(6*a))

    def ridges(p, a, row, tint):
        # Bark plates with furrows between them, and roots that spread at the foot.
        p, tint = contour(p, a, row, tint)
        wander = 9*a+1.2*sin(row*.9)+.7*sin(3*a+row*.5)
        ridge = abs(sin(wander))**.55
        k = .94+.07*ridge+(.13*max(0, cos(2.5*a+.4))**2 if row < 2 else .05*max(0, cos(2.5*a+.4))**2 if row < 4 else 0)
        return (p[0]*k, p[1], p[2]*k), mul(tint, .62+.46*ridge)
    bark = len(m.points)
    m.profile(O, [(-.04, .36, .75), (.02, .345, .9), (.07, .328, .95), (.13, .315, 1), (.19, .306, 1), (.25, .301, 1), (.31, .302, 1), (.37, .305, 1), (.41, .302, 1.05), (.42, .29, 1.1)], "8b5a3b", 72, deform=ridges)
    m.mark("upright", bark, .3)
    sawn(m, (0, .42, 0), .305, .7, Y, wobble=wobble)
    # A stitched cushion of moss, held by a rope.
    m.profile((0, .42, 0), [(.0, .235, .7), (.03, .262, .9), (.062, .25, 1.02), (.082, .17, 1.1), (.088, .05, 1.12)], "8fa64a", 22)
    for i in range(16):
        a = i*tau/16
        plume(m, (.21*cos(a), .485, .21*sin(a)), (.292*cos(a+.2), .455, .292*sin(a+.2)), .035, MOSS[i % 3], distant=True)
    m.plane(O, X, mul(Z, -1))
    flower(m, .08, .06, .507, .062, CREAM)
    flower(m, -.09, -.04, .507, .047, "f5b8a0")
    m.plane()
    for s in (-1, 1):
        plume(m, (.3*s, .1, .08), (.42*s, .21, .12), .05, "7da04a", distant=True)
    save(m, "log_stool")


def fire_ring():
    m = Relief()
    # Raked earth and embers.
    m.profile(O, [(-.03, .42, .55), (.03, .4, .8), (.045, .2, .6)], "5d4538", 22)
    for i in range(9):
        a = i*tau/9
        s = .135+.017*sin(5*i)
        stone(m, (.44*cos(a), .085, .44*sin(a)), (s*1.02, s*.9, s), i+40, 700, moss=.25)
    for i in range(4):
        a = i*tau/4+.4
        foot, top = (.27*cos(a), .06, .27*sin(a)), (-.045*cos(a), .43+.02*(i % 2), -.045*sin(a))
        start = len(m.points)
        m.sweep([(foot, .052, .8), (mul(add(foot, top), .5), .05, .95), (top, .041, .95)], ("8b5a3b", "714630")[i % 2], 9, X)
        m.mark("upright", start, .4)
        sawn(m, foot, .001, 0, Y)
    save(m, "fire_ring")
    # The flame has a finish of its own that glows at night.
    m = Relief()

    def lick(i):
        # Butter at the heart, orange towards the tip, with a brighter vein up the middle.
        def shape(p, a, row, tint):
            t = min(1, (row+.35*sin(2*a+i))/4)
            hot = paint(("ffe58c", "ffd873", "ffdc7c", "ffe693")[i])
            tone = sculpted.mix(hot, paint("ff9d32"), sculpted.smooth(.1, .62, t))
            return p, sculpted.mix(tone, paint("e8542a"), sculpted.smooth(.62, 1, t))
        return shape
    for i, (x, z, h, r) in enumerate(((0, 0, .54, .125), (.1, .05, .34, .08), (-.09, .06, .38, .085), (.01, -.11, .31, .075))):
        m.sweep([((x, .1, z), r*.45, .7), ((x+.012, .1+h*.2, z), r, .85), ((x-.02, .1+h*.45, z), r*.8, 1),
                 ((x+.022, .1+h*.72, z), r*.4, 1.15), ((x-.01, .1+h, z), r*.03, 1.2)],
                "ffffff", 18, X, soften=True, deform=lick(i))
    save(m, "fire_flame")


def stone_bath():
    m = Relief()
    stone(m, (0, .1, 0), (.31, .15, .29), 51, 1400, moss=.5)
    stone(m, (.03, .31, .01), (.235, .14, .22), 53, 1100, moss=.2)
    stone(m, (-.02, .5, 0), (.18, .125, .18), 55, 900, moss=.1)
    m.profile((0, .57, 0), [(0, .17, .62), (.035, .29, .8), (.09, .42, .95), (.135, .465, 1.05), (.16, .452, 1.15),
                            (.145, .41, .86), (.09, .33, .7), (.075, .2, .66)], CLAY, 30, caps=False)
    m.profile((0, .57, 0), [(.115, .385, 1), (.118, .2, 1.08), (.118, .03, 1.12)], "6fb0bd", 26)
    # A little clay robin on the rim, and a petal adrift.
    oval(m, (.36, .8, .12), (.062, .058, .075), "a4623f", 12)
    oval(m, (.362, .862, .165), (.045, .043, .045), "a4623f", 12)
    oval(m, (.363, .797, .163), (.042, .042, .045), "e08651", 10)
    plume(m, (.36, .81, .07), (.35, .85, -.05), .035, "86503a", distant=True)
    m.cord([(.363, .86, .2), (.364, .856, .232)], .009, "efb04a", 6)
    for s in (-1, 1):
        oval(m, (.362+.026*s, .872, .198), (.007, .008, .006), "33262b", 6)
    m.plane(O, X, mul(Z, -1))
    flower(m, -.13, .1, .692, .06, "f7c3b0")
    save(m, "stone_bath")


def clay_urn():
    m = Relief()
    m.profile(O, [(-.02, .2, .6), (.03, .235, .8), (.07, .2, .72), (.16, .29, .9), (.3, .365, 1), (.42, .345, 1.04),
                  (.53, .25, .94), (.58, .24, .82), (.625, .3, 1.08), (.66, .305, 1.14), (.665, .26, .82), (.6, .23, .5)],
              CLAY, 28)
    for y, r, c in ((.2, .323, "e9c48a"), (.475, .31, "e9c48a")):
        collar(m, (0, y, 0), r+.005, .024, c, n=28)
    # Painted leaves around the belly.
    for i in range(10):
        a = i*tau/10
        out = (cos(a), 0, sin(a))
        m.plane(mul(out, .345), (sin(a), 0, -cos(a)), Y)
        sprig(m, 0, .33, .0, pi/2+(.5 if i % 2 else -.5), .085, .034, "f2d9a4" if i % 2 else "7f9a55", .022)
    m.plane()
    for s in (-1, 1):
        m.cord([(.26*s, .56, 0), (.4*s, .59, 0), (.455*s, .5, 0), (.4*s, .39, 0), (.34*s, .36, 0)], .032, CLAY_DARK, 10, Z, True)
    m.profile((0, .62, 0), [(0, .25, .7), (.03, .2, .9)], "5d4538", 16)
    # Blooms stand up in the middle and trail over the rim.
    for i in range(30):
        a = i*sculpted.GOLDEN
        k = ((i+.5)/30)**.6
        tip = (.4*k*cos(a), .97-.42*k*k+.03*sin(5*i), .4*k*sin(a))
        plume(m, (.13*k*cos(a), .64, .13*k*sin(a)), tip, .062, ("77953e", "8fae50", "9fb958")[i % 3], distant=True)
    for i in range(15):
        a = i*sculpted.GOLDEN+.5
        k = ((i+.3)/15)**.55
        tilt = 1.05*k
        out = (cos(a), 0, sin(a))
        up = unit(add(mul(out, sin(tilt)), mul(Y, cos(tilt))))
        side = (-sin(a), 0, cos(a))
        over = (side[1]*up[2]-side[2]*up[1], side[2]*up[0]-side[0]*up[2], side[0]*up[1]-side[1]*up[0])
        center = add(mul(out, .37*k), (0, 1.0-.36*k*k, 0))
        m.plane(center, over, side)
        if m.n[1] < 0:
            m.plane(center, side, over)
        flower(m, 0, 0, 0, .085, ("f2705c", "ffd26a", "fff0d2")[i % 3])
    m.plane()
    save(m, "clay_urn")


def scarecrow():
    m = Relief()
    start = len(m.points)
    m.profile(O, [(-.06, .05, .6), (.3, .045, .9), (1.0, .04, 1), (1.2, .035, 1)], OAK, 9)
    m.mark("upright", start, .4)
    start = len(m.points)
    m.profile((0, .78, 0), [(-.52, .032, .8), (0, .038, 1), (.52, .032, .9)], OAK, 9, X, ref=Y)
    m.mark("board", start, .4)
    # A woven coat: willow hoops over bent ribs.
    for row in range(15):
        t = row/14
        y = .26+.58*t
        r = .3*(1-t)**.75*.9+.1
        pts = [(1+.03*(-1)**(i+row))for i in range(24)]
        m.sweep([((r*k*cos(i*tau/24), y+.012*sin(i*pi+row*pi), r*k*sin(i*tau/24)), .023, .9+.12*(i % 2))
                 for i, k in enumerate(pts+pts[:1])], WILLOW if row % 3 else WILLOW_DARK, 7, Y, caps=False)
    for s in (-1, 1):
        for i in range(7):
            x = s*(.12+.05*i)
            collar(m, (x, .78, 0), .075-.004*i, .053, WILLOW if i % 2 else "cfa660", X, 12)
        for i in range(9):
            a = i*tau/9
            plume(m, (s*.44, .78, 0), (s*(.6+.02*sin(5*i)), .78+.06*cos(a), .06*sin(a)), .017, "e0c070", normal=Y, distant=True)
    # Neckerchief, head, beard and a tall felt hat.
    m.profile((0, .86, 0), [(-.04, .15, .75), (0, .165, 1), (.035, .12, 1.05)], "cc4835", 18)
    m.profile((0, 1.02, 0), [(-.15, .07, .7), (-.1, .13, .88), (0, .165, 1), (.1, .13, 1.05), (.14, .05, 1)], "e6c98f", 18)
    for i in range(11):
        a = (i-5)*.24
        plume(m, (.13*sin(a), .99, .13*cos(a)), (.17*sin(a), .79+.05*abs(a), .2*cos(a)), .04, ("d8b765", "e9cf86", "c9a452")[i % 3],
              normal=(sin(a), 0, cos(a)), distant=True)
    oval(m, (0, 1.02, .17), (.036, .034, .036), "e08a5c", 10)
    for s in (-1, 1):
        oval(m, (.062*s, 1.065, .143), (.017, .02, .012), "33262b", 9)
    m.sweep([((0, 1.09, 0), .235, .72), ((0, 1.112, 0), .24, .95), ((0, 1.125, 0), .17, 1), ((0, 1.2, -.005), .145, .95),
             ((.02, 1.36, -.02), .1, 1), ((.06, 1.5, -.04), .058, 1.05), ((.13, 1.6, -.05), .02, 1.1)], "4f8a7c", 20, X)
    collar(m, (0, 1.15, 0), .163, .04, "e8ae48", n=20)
    m.plane()
    flower(m, .1, 1.16, .14, .052, CREAM)
    for y in (.5, .62):
        oval(m, (0, y, .245-.16*(y-.5)), (.026, .026, .014), "cc4835", 9)
    save(m, "scarecrow")


def cone_chime():
    m = Relief()
    m.profile(O, [(-.05, .1, .55), (.05, .09, .75), (.09, .06, .9)], "8f8478", 12)
    m.sweep([((0, -.05, 0), .045, .75), ((-.01, .4, 0), .041, .95), ((-.02, .85, 0), .036, 1), ((.0, 1.13, 0), .031, 1),
             ((.09, 1.31, 0), .027, 1), ((.24, 1.36, 0), .023, 1.05), ((.36, 1.29, 0), .02, 1.05), ((.38, 1.2, 0), .017, 1.1),
             ((.33, 1.17, 0), .013, 1.1)], "9d6a3c", 10, Z, soften=True)
    for y in (.8, .835, .87):
        collar(m, (-.018, y, 0), .05, .032, ROPE, n=12)
    # A ring of woven willow carries the strings.
    c = (.25, 1.05, 0)
    for k in range(2):
        m.sweep([((c[0]+.17*cos(i*tau/24), c[1]+.012*cos(i*tau/4+k*pi), .17*sin(i*tau/24)), .015, .9+.15*(i % 2)) for i in range(25)],
                WILLOW if k else WILLOW_DARK, 7, Y, caps=False)
    for i in range(3):
        a = i*tau/3
        m.cord([(c[0]+.165*cos(a), c[1], .165*sin(a)), (.25, 1.345, 0)], .006, ROPE, 5)
    for i, drop in enumerate((.3, .42, .24, .36)):
        a = i*tau/3+.3
        r = .165 if i < 3 else 0
        x, z = c[0]+r*cos(a), r*sin(a)
        top = c[1] if i < 3 else 1.34
        low = c[1]-drop
        m.cord([(x, top, z), (x, low+.07, z)], .006, ROPE, 5)
        oval(m, (x, low+.13, z), (.021, .021, .021), ("cc4835", "e8ae48", "4f8a7c", "f2d9a4")[i], 9)
        pinecone(m, (x, low, z), .085, pi, 0)
    m.plane()
    for i in range(3):
        plume(m, (-.02, .1, .03), (-.02+.16*cos(i*2.1), .22, .03+.16*sin(i*2.1)), .04, MOSS[i], distant=True)
    save(m, "cone_chime")


if __name__ == "__main__":
    for make in (hatchet, pick, fallen_log, stone_pile, clay_patch, willow_clump, cone_pile, materials,
                 log_stool, fire_ring, stone_bath, clay_urn, scarecrow, cone_chime):
        make()
