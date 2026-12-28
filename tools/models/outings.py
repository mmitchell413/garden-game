"""Build the small story props of Cottage Hollow: season projects, outings, the first days and the weekend.

Run it like the other decorations, which it shares its parts with:
    blender --background --python tools/models/outings.py
Add -- NAME [NAME ...] to build only some. Run finish.py -- outings/ afterwards.

project_view.gd, first_days_view.gd, discovery_view.gd and weekend.gd put them in the garden. Each
stands at its own origin and faces +Z.
"""
import sys
from math import atan2, cos, pi, sin, sqrt, tau
from pathlib import Path

import bpy  # noqa: F401  Has to come before mathutils outside Blender.

sys.path.insert(0, str(Path(__file__).resolve().parent))
from cottage import Relief  # noqa: E402
from decorations import CLAY, EARTH, LEAF, SAGE, ball, beam, board, hoop, pot  # noqa: E402
from decorations_more import bark_round, put, rock, spin  # noqa: E402
from garden_kit import O, X, Y, Z, add, cross, mul, paint, sub, unit  # noqa: E402
from gathering import WILLOW, grass, moss, sawn  # noqa: E402
from market import CREAM, DARK, HONEY, OAK  # noqa: E402
from sculpted import GOLDEN, mix, smooth  # noqa: E402
from structures import BRASS, IRON, ROPE, TEAL, collar  # noqa: E402

RED, RUST = "c4483a", "b5623a"
SKY, SKY_DARK = "7fb2cc", "4f86a8"
VIOLET = "8d78b8"
STEM = "6f9345"


def save(m, name):
    m.save("outings/"+name, normal_overrides=m.normals)


# --- Shared parts --------------------------------------------------------------------------

def tone(color, shade=1):
    return mul(paint(color) if isinstance(color, str) else color, shade)


def wander(*p):
    """A slow, smooth wobble from -1 to 1, for edges and colors that no hand would keep even."""
    a = sum(q*k for q, k in zip(p, (3.1, 4.7, 2.3)))
    return .5*sin(a)+.3*sin(2.3*a+1.7)+.2*sin(4.1*a+.6)


def sheet(m, rows, columns, point, color, wraps=True, back=None):
    """A surface from a function of two shares. "back" adds an underside this far below, darker."""
    def lay(shift, shade, flipped):
        grid = []
        for i in range(rows+1):
            row = []
            for j in range(columns if wraps else columns+1):
                u, v = i/rows, j/columns
                p = point(u, v)
                if shift:
                    e = .004
                    across = sub(point(u, v+e if v < .5 else v), point(u, v if v < .5 else v-e))
                    ahead = sub(point(u+e if u < .5 else u, v), point(u if u < .5 else u-e, v))
                    n = cross(across, ahead)
                    if sum(k*k for k in n) > 1e-18:
                        p = add(p, mul(unit(n), -shift))
                row.append(m.point(p, tone(color(u, v), shade)))
            grid.append(row)
        for low, high in zip(grid, grid[1:]):
            for j in range(columns):
                a, b, c, d = low[j], low[(j+1) % len(low)], high[(j+1) % len(high)], high[j]
                m.faces += [(a, c, b), (a, d, c)] if flipped else [(a, b, c), (a, c, d)]
        return grid
    front = lay(0, 1, False)
    if back is not None:
        lay(back, .78, True)
    return front


def blade(m, root, tip, width, color, up=Y, curl=.12, fold=.25, veins=5, teeth=0.0, point=1.0, rows=12, columns=8, heart=.0):
    """A leaf or petal with a pale midrib, side veins and a cupped face. "point" sharpens its tip."""
    along = sub(tip, root)
    length = sqrt(sum(k*k for k in along))
    along = unit(along)
    across = unit(cross(along, up))
    out = cross(across, along)
    base = tone(color)

    def wide(t):
        body = sin(pi*min(1, t**(.62+.1*point)*(.97)+.03))**(.62+.28*point)
        return width*(body+heart*max(0, 1-t*5))

    def place(t, v):
        s = 2*v-1
        saw = 1+teeth*(abs(((t*veins*2.2) % 1)-.5)*2-.5) if teeth and abs(s) > .9 else 1
        w = wide(t)*s*saw
        rise = curl*length*(sin(pi*t*.9)-.55*t*t)+fold*abs(w)+.018*length*sin(7*t+3*s)*abs(s)
        return add(root, mul(along, length*t), mul(across, w), mul(out, rise))

    def shade(t, v):
        s = abs(2*v-1)
        rib = max(0, 1-s*6)
        vein = max(0, cos(tau*(veins*(t-.24*s)))) ** 7*(1-s*.6) if veins else 0
        return mul(base, .86+.13*t+.2*rib+.13*vein*(s > .1)-.1*s*s+.05*wander(root[0]*9, t*2, s))
    sheet(m, rows, columns, place, shade, False, back=.0035)


def bend(points, steps=4):
    """A curve through all the points, so that a cord never has a corner."""
    out = []
    for i in range(len(points)-1):
        a, b, c, d = (points[max(0, min(len(points)-1, i+k))] for k in (-1, 0, 1, 2))
        for k in range(steps):
            t = k/steps
            out.append(tuple(.5*(2*q+(r-p)*t+(2*p-5*q+4*r-s)*t*t+(3*q-p-3*r+s)*t**3) for p, q, r, s in zip(a, b, c, d)))
    return out+[points[-1]]


def turf(m, point, rows, columns, wraps=False, high=.05, clumps=60, seed=0.0, edge=None):
    """A cushion of moss over a surface: many small domes that have grown together.

    "edge" says how close a place is to the rim, from 0 at the rim to 1 well inside.
    """
    spots = [((i*.7549+seed) % 1, (i*.5698+seed*.7) % 1, .75+.5*((i*.389) % 1)) for i in range(clumps)]
    e = .01

    def swell(u, v):
        best = 9
        for a, b, k in spots:
            dv = abs(v-b)
            if wraps:
                dv = min(dv, 1-dv)
            best = min(best, ((u-a)**2+dv*dv)/k)
        return sqrt(max(0, 1-best*clumps*.85))

    def place(u, v):
        p = point(u, v)
        n = cross(sub(point(u, min(1, v+e)), point(u, max(0, v-e))), sub(point(min(1, u+e), v), point(max(0, u-e), v)))
        rim = edge(u, v) if edge else 1
        size = sum(k*k for k in n)
        n = mul(n, 1/sqrt(size)) if size > 1e-14 else Y
        return add(p, mul(n, high*(.25+.75*swell(u, v))*min(1, max(-.2, rim))))

    def shade(u, v):
        h = swell(u, v)
        fleck = wander(83*u, 71*v, 5)
        return mul(mix(tone("56702f"), tone("9db257"), .2+.6*h+.2*wander(9*u, 7*v, seed)), .94+.13*fleck)
    sheet(m, rows, columns, place, shade, wraps)


def tube(m, points, radius, color, n=9, tip=None, ref=X, mark=None, seed=.4):
    """A stem or rod that is a little uneven. "tip" is its radius at the far end."""
    if 2 < len(points) < 12:
        points = bend(points)
    first = len(m.points)
    last = len(points)-1
    end = radius if tip is None else tip
    m.sweep([(p, radius+(end-radius)*i/last, .92+.08*(i % 2)+.06*i/last) for i, p in enumerate(points)], color, n, ref, soften=len(points) > 2)
    if mark:
        m.mark(mark, first, seed)


def earth(m, at, r, height=.035):
    """Crumbly soil that rounds up in a pot or tub."""
    def lie(t, v):
        a = v*tau
        k = r*t
        return at[0]+k*cos(a), at[1]+height*(1-t*t)+.011*wander(9*k*cos(a), 9*k*sin(a), 5*t)*(t < .97), at[2]+k*sin(a)

    def shade(t, v):
        a = v*tau
        return tone(EARTH, .92+.2*wander(15*t*cos(a), 15*t*sin(a), 3))
    sheet(m, 9, 34, lie, shade)
    for i in range(int(16*r/.3)):
        a = i*GOLDEN
        k = r*sqrt((i+.5)/17*.3/r)*.92
        ball(m, (at[0]+k*cos(a), at[1]+height*(1-(k/r)**2)+.004, at[2]+k*sin(a)), (.014+.008*(i % 3), .011+.004*(i % 2), .016), ("6e4a37", "4c342a", "805a42")[i % 3], 7)


def barrel_tub(m, r=.5, height=.24):
    """Half an old barrel: staves of their own colors, two iron hoops and soil."""
    count = 18
    for i in range(count):
        a = i*tau/count
        first = len(m.points)
        k = .93+.12*(.5+.5*sin(i*5.3))
        half = pi/count*.93
        rings = []
        for y, out, shade in ((-.03, .93, .55), (0, .945, .75), (height*.45, 1.0, 1), (height-.018, 1.03, 1.03), (height+.004*sin(3*i), 1.025, 1.12)):
            ring = []
            for u, d in ((-1, 0), (-.8, .012), (0, .02), (.8, .012), (1, 0), (.9, -.05), (-.9, -.05)):
                b = a+u*half
                q = r*out+d
                ring.append(m.point((q*sin(b), y, q*cos(b)), paint("a8744a", k*shade*(1 if d >= 0 else .62))))
            rings.append(ring)
        for low, high in zip(rings, rings[1:]):
            m.strip(low, high)
        m.cap(rings[-1])
        m.mark("upright", first, (i*.37) % 1)
    for y, out in ((.045, .965), (height*.74, 1.022)):
        m.profile((0, y, 0), [(-.017, r*out+.016, .6), (-.013, r*out+.025, .95), (.013, r*out+.027, 1.12), (.017, r*out+.018, .85)], "5a5560", 54, caps=False)
        for i in range(4):
            a = i*pi/2+.4
            ball(m, ((r*out+.027)*sin(a), y, (r*out+.027)*cos(a)), (.01, .01, .01), "8a828c", 8)
    earth(m, (0, height-.055, 0), r*.98, .05)


def out_from(p, other, far):
    """A point pushed away from the one across the middle."""
    return add(p, mul(unit(sub(p, other)), far))


def lash(m, around, r, color=ROPE, n=30):
    """One turn of rope around anything. "around" gives the points of the loop for a share of it."""
    path = [around(i/n) for i in range(n)]
    middle = tuple(sum(p[k] for p in path)/n for k in range(3))
    side = unit(cross(sub(path[0], middle), sub(path[n//4], middle)))

    def twist(t, v):
        i = round(t*n) % n
        out, a = unit(sub(path[i], middle)), -tau*v
        k = r*(1+.12*cos(2*a-i*1.3))
        return add(path[i], mul(out, k*cos(a)), mul(side, k*sin(a)))
    sheet(m, n, 10, twist, lambda t, v: tone(color, .92+.14*cos(2*tau*v-round(t*n)*1.3)))


def nest(m, count=9, reach=.37):
    """Broad leaves that a find lies among, over a few dry ones."""
    for i in range(6):
        a = i*tau/6+.4
        blade(m, (.05*cos(a), .012, .05*sin(a)), (.33*cos(a), .02, .33*sin(a)), .085, ("a9743c", "8d5c34")[i % 2], curl=.08, teeth=.12, rows=9, columns=6)
    for i in range(count):
        a = i*tau/count
        k = reach*(.86+.17*sin(i*2.7))
        blade(m, (.05*cos(a), .03, .05*sin(a)), (k*cos(a), .1+.07*(i % 2), k*sin(a)), .105+.012*sin(i*1.9), LEAF[i % len(LEAF)], curl=.26, fold=.32, veins=6, point=.8, heart=.1)
    moss(m, (.02, .02, .03), .16, 10, .045)


def lid(m, center, r, color, deep="2b1d1c", facing=Z):
    """A dark round hole with a turned rim."""
    m.profile(center, [(-.012, r*.98, .7), (.014, r*1.02, .9), (.026, r*1.12, 1.08), (.02, r*1.27, 1), (-.012, r*1.3, .75)], color, 30, axis=facing, ref=Y, caps=False)
    m.profile(center, [(.001, r*1.0, .8), (.002, r*.5, .6), (.0025, .002, .5)], deep, 30, axis=facing, ref=Y, caps=False)


def feather(m, color, dark, tip, length=.62, width=.075):
    """One feather with a bent shaft, combed barbs, two splits and down at its foot."""
    def spine(t):
        return .05*sin(pi*t*.9)-.012, (t-.5)*length, .02*sin(pi*t)
    tube(m, [spine(t/8) for t in range(-1, 9)], .0085, "f0dfbb", 8, .0022, Z)

    def half(side):
        def place(t, v):
            u = .17+.83*t
            w = width*sin(pi*min(1, .1+.9*t**.82))**.7*(1 if side > 0 else .72)
            # Barbs lean towards the tip, and part where the wind has been at them.
            for at, deep in ((.36, .5), (.63, .72)) if side > 0 else ((.5, .6),):
                w *= 1-deep*max(0, 1-abs(t-at)*26)*v
            x, y, z = spine(min(1, u+.13*v*(1-t)))
            return x+side*w*v, y, z+.012*sin(pi*v)-.018*v*v

        def shade(t, v):
            barb = .5+.5*sin(t*150+v*16)
            base = mix(tone(color), tone(tip), smooth(.62, .95, t+.1*v))
            base = mix(base, tone(dark), .75*max(0, cos(tau*(t*3.2-.35*v)))**6*(t < .8)+.3*smooth(.7, 1, v))
            return mul(base, .84+.2*barb+.08*(1-v))
        sheet(m, 90, 6, place if side > 0 else lambda t, v: place(t, 1-v), shade if side > 0 else lambda t, v: shade(t, 1-v), False, back=.003)
    half(1)
    half(-1)
    for i in range(12):
        y = -.5*length+.045+i*.0085
        a = i*2.1
        blade(m, (spine(.07+.012*i)[0], y, 0), (.032*cos(a)*(1+.4*(i % 2))-.01, y+.03, .024*sin(a)), .007, "f3ead6", up=Z, veins=0, rows=5, columns=2)


# --- What a project starts with ------------------------------------------------------------

def find_meadow():
    m = Relief()
    nest(m)
    # A plump pod that has split along one side.
    turn = spin(Z, -.5)

    def place(t, v):
        a = tau*v
        gape = max(0, cos(a-1.2))**8*sin(pi*t)
        r = .155*sin(pi*(.03+.94*t))**.62*(1+.05*cos(7*a)-.3*gape)
        return add((0, .3, .02), turn((r*cos(a), (t-.5)*.5, r*sin(a))))

    def shade(t, v):
        a = tau*v
        speck = max(0, wander(31*t, 9*cos(a), 9*sin(a)))**1.5+(.9 if wander(47*t+3, 13*cos(a), 17*sin(a)) > .62 else 0)
        gape = max(0, cos(a-1.2))**8*sin(pi*t)
        return mix(mul(tone("d9b25c"), .88+.12*cos(7*a)+.1*t), tone("7a4a2e"), min(1, .8*speck*.8+.85*gape))
    sheet(m, 40, 56, lambda t, v: place(t, 1-v), lambda t, v: shade(t, 1-v))
    for i in range(6):
        t = .2+.12*i
        p = add((0, .3, .02), turn((.135*cos(1.2)*sin(pi*t)**.6, (t-.5)*.5, .135*sin(1.2)*sin(pi*t)**.6)))
        ball(m, p, (.026, .03, .026), ("5f3d2b", "81563a")[i % 2], 12)
    tube(m, [add((0, .3, .02), turn(p)) for p in ((0, .235, 0), (.02, .3, 0), (.06, .34, .02))], .016, "8b6a3b", 9, .011)
    save(m, "find_meadow")


def find_breeze():
    m = Relief()
    nest(m)
    for y, k in ((.13, 1), (.54, .96)):
        m.profile((0, y, 0), [(-.03, .13, .6), (-.024, .185*k, .86), (.018, .19*k, 1.04), (.03, .175*k, 1.14), (.032, .06, .95), (.031, .004, .5)], HONEY, 34)
        sawn(m, (0, y+.0325, 0), .165*k, 1.3, Y, "dcaa6c")
    # Thread in ridges, wound over itself at a slant.
    def wound(t, v):
        a = tau*v
        turnings = abs(sin(pi*(t*13+v+.06*sin(3*a))))
        r = .098+.043*sin(pi*(.12+.76*t))+.011*turnings
        return r*cos(a), .16+.35*t, -r*sin(a)
    sheet(m, 78, 34, wound, lambda t, v: tone(RED, .72+.36*abs(sin(pi*(t*13+v+.06*sin(3*tau*v))))+.05*wander(9*t, 4*v)))
    for k in range(3):
        path = [((.15+.05*sin(i*1.3+k))*cos(i*.62+k*2.1), .47-.036*i+.03*sin(i*1.7+k), (.15+.05*sin(i*1.1+k))*sin(i*.62+k*2.1)) for i in range(13)]
        path += [(path[-1][0]*1.35, .1, path[-1][2]*1.35), (path[-1][0]*1.8, .085, path[-1][2]*1.7+.05)]
        tube(m, path, .008, RED if k != 1 else "db6a52", 6)
    save(m, "find_breeze")


def _hollow(m, at, length, r, color, turn, hole=.09, seed=0):
    """A piece of round wood with a hole in its side and a sawn end at both sides."""
    part = Relief()

    def place(t, v):
        a = tau*v
        k = r*(1+.05*sin(3*a+seed)+.035*sin(8*a+2*seed+5*t)+.06*(abs(t-.5) > .44))
        return k*cos(a), (t-.5)*length, -k*sin(a)
    first = len(part.points)
    sheet(part, 18, 42, place, lambda t, v: tone(color, .84+.2*sin(11*tau*v+3*sin(5*t))**2+.1*wander(5*t, 6*v)))
    part.mark("log_bark", first)
    for s in (-1, 1):
        sawn(part, (0, s*(length*.5-.002), 0), r*1.03, seed, mul(Y, s), "dcaa6c")
    if hole:
        lid(part, (0, .02, r*1.05), hole, "c68a55")
    put(m, part, at, turn)


def find_nest():
    m = Relief()
    nest(m)
    _hollow(m, (0, .33, 0), .5, .135, "8d5f42", spin(Z, -.32), .066, .8)
    tube(m, [(.12, .42, .02), (.22, .5, .03), (.25, .6, .02)], .032, "8d5f42", 10, .024)
    ball(m, (.25, .605, .02), (.024, .01, .024), "e0b478", 12)
    blade(m, (.2, .5, .04), (.36, .6, .1), .05, LEAF[0], curl=.15)
    blade(m, (.21, .52, .02), (.14, .68, .1), .042, LEAF[1], curl=.15)
    moss(m, (-.09, .47, .06), .08, 8, .03)
    save(m, "find_nest")


def _jar(m, y, r, h, color, light):
    """Blown glass, painted: a deep foot, a bright shoulder and two reflections down the side."""
    def place(t, v):
        a = tau*v
        body = (r*.93*smooth(-.02, .05, t))*(1-.36*smooth(.72, .86, t))+r*.05*max(0, 1-abs(t-.93)*16)
        k = body*(1+.012*cos(9*a)*smooth(.1, .3, t)*(1-smooth(.6, .8, t)))
        return k*cos(a), y+h*t, -k*sin(a)

    def shade(t, v):
        a = tau*v
        streak = max(0, 1-abs(((a-4.3+pi) % tau)-pi)*4.5)*smooth(.12, .2, t)*(1-smooth(.6, .72, t))
        streak += .6*max(0, 1-abs(((a-5.0+pi) % tau)-pi)*9)*smooth(.3, .36, t)*(1-smooth(.5, .6, t))
        return mix(mul(tone(color), .72+.34*t+.1*cos(9*a)), tone(light), min(1, .8*streak+.4*smooth(.76, .9, t)))
    sheet(m, 40, 54, place, shade)


def find_lights():
    m = Relief()
    nest(m)
    _jar(m, .08, .19, .5, "7fb3b0", "eaf6ea")
    # A cork with a loop of twine, and a sleepy glow left at the bottom.
    m.profile((0, .55, 0), [(0, .115, .7), (.03, .127, .95), (.075, .133, 1.05), (.085, .12, 1.12), (.087, .003, 1.05)], "c79a66", 24)
    for i in range(12):
        a = i*GOLDEN
        k = .11*sqrt(i/12)
        ball(m, (k*cos(a), .637, k*sin(a)), (.009, .003, .007), "8a5f3d", 7)
    for y in (.492, .507, .522):
        hoop(m, [((.134*cos(i*tau/26)), y+.004*sin(3*i), -.134*sin(i*tau/26), ) for i in range(0)] or [((.134*cos(i*tau/26), y+.003*sin(3*i), -.134*sin(i*tau/26)), .0085, .9+.1*(i % 2)) for i in range(26)], ROPE)
    tube(m, [(.04, .5, .135), (.08, .43, .19), (.06, .36, .2)], .007, ROPE, 6)
    tube(m, [(-.02, .5, .137), (-.05, .44, .19), (-.09, .4, .19)], .007, ROPE, 6)
    for x, y, s in ((-.04, .2, 1), (.06, .27, .8), (.0, .34, .65)):
        ball(m, (x, y, .177), (.022*s, .022*s, .01), "ffe49a", 12)
    save(m, "find_lights")


def seeds(m, at, facing, r, count, colors, size=1.0, rise=.2):
    """Seeds in the double spiral of a sunflower, over a domed heart."""
    facing = unit(facing)
    across = unit(cross(Y, facing)) if abs(facing[1]) < .95 else X
    up = cross(facing, across)
    m.profile(at, [(-r*.18, r*.5, .6), (-r*.02, r*1.02, .8), (r*rise*.55, r*.75, .9), (r*rise*.9, r*.35, .95), (r*rise, r*.02, 1)], colors[-1], 26, axis=facing, ref=across)
    for i in range(count):
        a = i*GOLDEN
        k = sqrt((i+.5)/count)
        p = add(at, mul(across, r*k*cos(a)), mul(up, r*k*sin(a)), mul(facing, r*rise*(1-k**2.4)*.95+.003))
        s = r*.098*size*(.7+.5*k)*sqrt(70/count)
        ball(m, p, (s, s, s), colors[i % (len(colors)-1)] if k > .35 else colors[0], 7)


def ray(m, at, facing, r, inner, color, count, wide, lift=.2, phase=0.0, dark=None, point=1.2, rows=8):
    """A ring of petals around a heart."""
    facing = unit(facing)
    across = unit(cross(Y, facing)) if abs(facing[1]) < .95 else X
    up = cross(facing, across)
    for i in range(count):
        a = phase+i*tau/count+.05*sin(i*3.7)
        way = add(mul(across, cos(a)), mul(up, sin(a)))
        k = r*(1+.07*sin(i*2.3+phase))
        root = add(at, mul(way, inner))
        tip = add(at, mul(way, k), mul(facing, r*lift*(1+.3*sin(i*1.9))))
        c = color if not dark or i % 3 else dark
        blade(m, root, tip, wide*(1+.08*sin(i*4.1)), c, up=facing, curl=.09, fold=.22, veins=0, point=point, rows=rows, columns=4)


def find_sun():
    m = Relief()
    nest(m)
    at, way = (0, .34, .05), unit((0, .8, .62))
    ray(m, at, way, .31, .17, "d9a13f", 19, .034, -.12, dark="b27a35")
    seeds(m, at, way, .2, 110, ("4b3a37", "6a5650", "5a4540", "433330", "5b4030"), 1.05)
    tube(m, [(0, .3, 0), (-.03, .18, -.1), (-.02, .07, -.2)], .036, "8d9a4d", 10, .03)
    save(m, "find_sun")


def cane(m, x, z, low, high, r, color, n=16, lean=0.0):
    """A length of reed or bamboo with a ridge at each joint."""
    first = len(m.points)
    rows = [((x, low, z), r*.93, .7)]
    h = high-low
    knots = max(2, round(h/.17))
    for k in range(knots):
        y = low+h*(k+.62)/knots
        for d, q, shade in ((-.03, .97, 1.02), (-.012, 1.0, .95), (-.004, 1.12, .8), (.004, 1.13, 1.12), (.012, 1.0, .9), (.035, .97, 1.0)):
            rows.append(((x+lean*(y+d-low), y+d, z), r*q, shade))
    rows.append(((x+lean*h, high, z), r*.97, 1.1))
    m.sweep(rows, color, n, X, caps=True)
    m.profile((x+lean*h, high, z), [(.0005, r*.72, .5), (.001, r*.02, .4)], "4a3428", n, caps=False)
    return first


def find_song():
    m = Relief()
    nest(m)
    for i, h in enumerate((.6, .54, .47, .4)):
        cane(m, (i-1.5)*.082, .02+.006*(i % 2), .1, .1+h, .039, ("cbb063", "bfa557")[i % 2])
        for k in range(2 if i < 2 else 1):
            ball(m, ((i-1.5)*.082, .22+.09*k+.02*i, .058), (.013, .017, .005), "4a3428", 10)
    for y in (.25, .27, .41, .43):
        for z in (.06, -.03):
            tube(m, [(-.17+.034*k, y+.005*sin(2*k), z+.008*cos(pi*k/5*2.4)) for k in range(11)], .0085, RED if y > .3 else ROPE, 6, ref=Y)
        for s in (-1, 1):
            tube(m, [(s*.17, y, .06), (s*.178, y, .015), (s*.17, y, -.03)], .0085, RED if y > .3 else ROPE, 6, ref=Y)
    save(m, "find_song")


def find_sail():
    m = Relief()
    nest(m)
    # Three folds of heavy cloth, one over the other, with a corner that hangs open.
    for k in range(3):
        y = .15+.075*k

        def fold(t, v, y=y, k=k):
            a = tau*v
            x = (.25-.012*k)*(abs(cos(a))**.45)*(1 if cos(a) > 0 else -1)
            z = (.18-.008*k)*(abs(sin(a))**.45)*(1 if sin(a) > 0 else -1)
            e = sin(pi*t)**.35
            return x*(.9+.1*e)+.012*sin(5*z+k*20), y+.072*(t-.5)*1.05+.012*sin(9*x+k*2)+.01*cos(11*z), -z*(.9+.1*e)

        def weave(t, v, k=k):
            stripe = SKY if (k != 1) else "e8dcc0"
            return tone(stripe, .84+.16*sin(pi*t)+.05*sin(t*60)+.05*wander(6*v, 5*t, k))
        sheet(m, 12, 60, fold, weave)

        def top(t, v, k=k):
            p = fold(1, v)
            return p[0]*(1-t), p[1]+.006*sin(pi*t)+.008*sin(6*p[0]*(1-t)+k), p[2]*(1-t)
        sheet(m, 6, 60, top, lambda t, v, k=k: tone(SKY if k != 1 else "e8dcc0", 1+.05*wander(9*t*cos(tau*v), 9*t*sin(tau*v), k)))
    for x, z in ((-.16, .1), (.16, -.1), (.16, .1), (-.16, -.1)):
        m.profile((x, .338, z), [(0, .026, .7), (.007, .024, 1.1), (.007, .013, .9), (.001, .012, .4)], BRASS, 16)
    # Tied like a parcel, with a bow on top.
    tube(m, [(-.232, .1, 0), (-.262, .19, 0), (-.258, .3, 0), (-.2, .355, 0), (0, .362, 0), (.2, .355, 0), (.258, .3, 0), (.262, .19, 0), (.232, .1, 0)], .013, ROPE, 9, ref=Z)
    tube(m, [(0, .1, -.17), (0, .19, -.192), (0, .3, -.188), (0, .352, -.14), (0, .362, 0), (0, .352, .14), (0, .3, .188), (0, .19, .192), (0, .1, .17)], .013, ROPE, 9)
    tie = Relief()
    bow(tie, O, .12, ROPE, ROPE)
    for s in (-1, 1):
        tube(tie, [(.01*s, 0, 0), (.05*s, -.06, .01), (.075*s, -.13, .0)], .011, ROPE, 8, ref=Z)
    put(m, tie, (0, .39, .0), spin(X, -1.35))
    save(m, "find_sail")


def find_harvest():
    m = Relief()
    nest(m)

    def place(t, v):
        a = tau*v
        r = .2*sin(pi*min(1, .02+.72*t))**.72 if t < .62 else .2*(.105+.75*((1-t)/.38)**2.1)
        r = .2*(sin(pi*(.02+.96*min(1, t/.66)))**.6*(t < .66))
        # A round belly, a waist and a small head.
        belly = .205*sqrt(max(0, 1-((t-.33)/.34)**2)) if t < .67 else 0
        head = .115*sqrt(max(0, 1-((t-.78)/.22)**2)) if t > .56 else 0
        r = (belly**4+head**4+.045**4*(0 < t < .98))**.25
        r *= 1+.028*cos(10*a)
        return r*cos(a)+.05*max(0, t-.6), .08+.6*t, -r*sin(a)

    def shade(t, v):
        a = tau*v
        stripe = .5+.5*cos(10*a+.8*sin(6*t))
        return mix(mul(tone("dba444"), .84+.22*t), tone("6f8a45"), smooth(.55, .9, stripe+.25*wander(9*t, 15*v))*.8)
    sheet(m, 46, 60, place, shade)
    lid(m, (0, .265, .212), .066, "c98f3c")
    tube(m, [(.018, .67, 0), (.03, .73, .01), (.075, .77, .02)], .022, "7d8a4c", 9, .013)
    save(m, "find_harvest")


def find_acorn():
    m = Relief()
    nest(m)

    def nut(t, v):
        a = tau*v
        r = .195*sin(pi*(.012+.6*t))**.6
        return r*cos(a), .075+.38*t, -r*sin(a)
    sheet(m, 26, 46, nut, lambda t, v: tone("b37a42", .74+.36*t+.07*sin(13*tau*v)+.05*wander(4*t, 9*v)))
    ball(m, (0, .078, 0), (.02, .02, .02), "6d4527", 10)
    # Scales in rings around the cup.
    for row in range(6):
        k = row/6
        y, r = .42+.145*sin(k*pi/2), .225*cos(k*pi/2*.94)
        count = max(7, round(24*r/.225))
        for i in range(count):
            a = (i+.5*(row % 2))*tau/count
            p = (r*cos(a), y, r*sin(a))
            out = unit((cos(a), .25+1.5*k, sin(a)))
            blade(m, add(p, mul(Y, .035), mul(out, -.03)), add(p, mul(out, .013), (0, -.022, 0)), .034, ("8a6038", "9d7043", "7a5231")[(i+row) % 3], up=out, veins=0, fold=-.2, rows=5, columns=4, point=.6)
    m.profile((0, .40, 0), [(0, .2, .6), (.02, .222, .8), (.1, .18, .9), (.155, .06, 1), (.165, .01, 1)], "7a5231", 30)
    tube(m, [(0, .55, 0), (.005, .62, 0), (.04, .68, .01)], .02, "7a5231", 9, .026)
    lid(m, (0, .28, .178), .064, "d3a468")
    save(m, "find_acorn")


def find_ice():
    m = Relief()
    nest(m)
    for i, (x, z, h, r, lean) in enumerate(((0, 0, .6, .068, .05), (.1, .05, .4, .05, .25), (-.1, .04, .45, .052, -.2), (.03, -.1, .33, .045, .1), (-.05, .12, .26, .036, -.15))):
        def place(t, v, x=x, z=z, h=h, r=r, lean=lean, i=i):
            a = tau*v
            k = r*(1-t)**.72*(1+.12*sin(t*19+i))*(1+.08*cos(5*a+i))
            return x+lean*h*t*.6+k*cos(a), .07+h*t, z-k*sin(a)

        def shade(t, v):
            a = tau*v
            return mix(tone("8fbdd2", .8+.3*t), tone("f2fafa"), .75*max(0, cos(5*a))**3+.3*smooth(.7, 1, t))
        sheet(m, 26, 26, place, shade)
    for i in range(14):
        a = i*GOLDEN
        k = .2*sqrt((i+1)/14)
        ball(m, (k*cos(a), .075, k*sin(a)), (.05-.012*(i % 3), .028, .046), ("eef4f4", "dbe7ee")[i % 2], 12)
    save(m, "find_ice")


def find_shelter():
    m = Relief()
    nest(m)
    part = Relief()
    for i in range(3):
        board(part, 0, -.1+.115*i, .46-.05*i, .1, -.07, .07+.01*i, ("b0683f", "bf7a4a", "a65f39")[i], .2+.3*i)
    for s in (-1, 1):
        for i in range(3):
            first = len(part.points)
            sawn(part, (s*(.231-.025*i), -.1+.115*i, 0), .047, i, mul(X, s), "dba06a")
            assert first < len(part.points)
    for x in (-.115, -.093, .1, .122):
        tube(part, [(x, -.17, .06), (x, -.15, .083), (x, -.05, .09), (x, .05, .1), (x, .15, .107), (x, .19, .092), (x, .196, .01), (x, .19, -.06), (x, .15, -.08), (x, .0, -.082), (x, -.15, -.082), (x, -.17, -.06)], .0095, ROPE, 9)
    put(m, part, (0, .3, 0), spin(Y, .35))
    save(m, "find_shelter")


def glint():
    """A small four-pointed spark."""
    m = Relief()
    for turned in (0, pi/2):
        ring = []
        for i in range(16):
            a = i*tau/16+1e-9
            r = .085/(abs(cos(a))**.62+abs(sin(a))**.62)**1.7
            ring.append((r*cos(a), r*sin(a)*1.25))
        turn = spin(Y, turned)
        for s in (-1, 1):
            tip = m.point(turn((0, 0, .013*s)), (1, 1, 1))
            edge = [m.point(turn((x, y, 0)), (.9, .9, .9)) for x, y in ring]
            for i in range(16):
                m.faces.append((edge[i-1], edge[i], tip) if s > 0 else (edge[i], edge[i-1], tip))
    save(m, "glint")


# --- Season projects -----------------------------------------------------------------------

SPOTS = [(sqrt(i)*.2*cos(i*2.4), sqrt(i)*.2*sin(i*2.4)) for i in range(5)]


def plant(m, i, height, leaf, wide, teeth=0.0, pairs=4):
    """A stem with leaves, for one of the five places in the tub. Answers where the flower sits."""
    x, z = SPOTS[i]
    lean = (.09*x/.2+.04*sin(i*3), .09*z/.2+.03*cos(i*2))
    top = (x+lean[0], .2+height, z+lean[1])
    path = [(x+lean[0]*t*t, .19+(height+.01)*t, z+lean[1]*t*t+.012*sin(6*t+i)) for t in (0, .2, .4, .6, .8, 1)]
    tube(m, path, .021, STEM, 10, .014)
    for k in range(pairs):
        t = .1+.62*k/max(1, pairs-1)
        root = (x+lean[0]*t*t, .19+height*t, z+lean[1]*t*t)
        size = leaf*(1-.45*t)
        for s in (0, 1):
            a = k*2.0+s*pi+i
            blade(m, root, add(root, (size*cos(a), size*(.32-.35*t+.1*s), size*sin(a))), wide*(1-.35*t), LEAF[(k+s+i) % len(LEAF)], curl=.2, teeth=teeth, veins=5)
    return top


def facing(i):
    x, z = SPOTS[i]
    return unit((1.6*x+.08, .55, .75+1.1*z))


def flowers_golden():
    m = Relief()
    barrel_tub(m)
    for i in range(5):
        top = plant(m, i, .68-.07*i, .22, .042, .3)
        way = facing(i)
        r = .165-.008*i
        ray(m, top, way, r, .045, "e5ae3a", 15, .031, .16, i*.4, "eebd55", 1.0)
        ray(m, add(top, mul(way, .008)), way, r*.8, .035, "f0c14e", 11, .03, .3, i*.9)
        seeds(m, add(top, mul(way, .014)), way, .056, 38, ("d98b2b", "b96a26", "c67a2a", "8d4e25"), 1.1, .45)
    save(m, "flowers_golden")


def flowers_violet():
    m = Relief()
    barrel_tub(m)
    for i in range(5):
        top = plant(m, i, .66-.07*i, .2, .07, .12)
        way = facing(i)
        for k, (dx, dy, dz, r) in enumerate(((0, 0, 0, .15), (.13, -.12, .03, .105), (-.12, -.16, .02, .095))):
            if k and i in (3, 4)[:k]:
                continue
            at = add(top, (dx, dy, dz))
            if k:
                tube(m, [add(top, (0, -.27, 0)), add(top, (dx*.6, dy-.07, dz*.6)), at], .011, STEM, 8, .008)
            ray(m, at, way, r, .012, VIOLET, 5, r*.43, .1, .3*i+k+pi/2, None, 1.7, 11)
            ray(m, add(at, mul(way, -.006)), way, r*.78, .012, STEM, 5, r*.13, -.05, .3*i+k+pi/2+.63, None, 1.4, 6)
            ray(m, add(at, mul(way, .012)), way, r*.4, .006, "e6dcf0", 5, r*.1, .3, .3*i+k+pi/2, None, 1.4, 6)
            seeds(m, add(at, mul(way, .012)), way, r*.17, 12, ("ecc04e", "d99a35", "e8b545", "c98a33"), 1.2, .8)
    save(m, "flowers_violet")


def sunflowers(name, double):
    m = Relief()
    barrel_tub(m)
    for i in range(5):
        top = plant(m, i, 1.38-.12*i, .32, .12, .12, 5)
        way = facing(i)
        r = .225-.01*i
        ray(m, add(top, mul(way, -.02)), way, r*.75, .07, LEAF[1], 12, .036, -.12, .2)
        if double:
            for row, (k, lift, c) in enumerate(((1, .05, "b8432f"), (.86, .2, "c95a34"), (.7, .36, "d97a3a"), (.52, .55, "e39a48"), (.34, .75, "e8b35a"))):
                ray(m, add(top, mul(way, .008*row)), way, r*k, .03, c, 17-2*row, .036-.003*row, lift, row*.37, None, 1.1)
            seeds(m, add(top, mul(way, .05)), way, .04, 20, ("7d4427", "5c3324", "8f5230", "5c3324"), 1.1, .5)
        else:
            ray(m, top, way, r, .085, "ecc948", 19, .036, .06, i*.3, "f2d869", 1.4)
            ray(m, add(top, mul(way, .01)), way, r*.86, .08, "e4b63c", 16, .034, .18, i*.7, None, 1.4)
            seeds(m, add(top, mul(way, .012)), way, .108, 90, ("5b3b2c", "6d4833", "8a5a38", "4b3228"), 1.15, .3)
        ball(m, add(top, mul(way, -.03)), (.034, .034, .034), STEM, 14)
    save(m, name)


def flowers_lemon():
    sunflowers("flowers_lemon", False)


def flowers_sunset():
    sunflowers("flowers_sunset", True)


def flowers_sprout():
    m = Relief()
    barrel_tub(m)
    for i in range(5):
        x, z = SPOTS[i]
        h = .17-.018*i
        tube(m, [(x, .19, z), (x+.008, .2+h*.6, z), (x, .2+h, z)], .014, STEM, 9, .01)
        for s in (0, 1, 2, 3):
            a = i+s*pi/2
            k = .11 if s % 2 else .085
            blade(m, (x, .2+h*(1 if s % 2 else .8), z), (x+k*cos(a), .22+h, z+k*sin(a)), .036, LEAF[(s+i) % 3], curl=.2, veins=4, rows=8, columns=6)
    # The seed packet marks the row, on a split stick.
    tube(m, [(.24, .15, .3), (.25, .52, .33)], .013, HONEY, 8)
    m.plane((.25, .5, .345), X, Y)
    m.block(0, 0, .15, .19, -.006, .008, CREAM, .012, closed=True)
    ray(m, (.25, .505, .354), Z, .05, .008, "e5ae3a", 7, .015, .1, .2, None, 1, 5)
    ball(m, (.25, .505, .36), (.013, .013, .008), "8d4e25", 10)
    save(m, "flowers_sprout")


def _nest_house(roof):
    m = Relief()
    # An oak post with a brace on each side.
    beam(m, (0, -.06, 0), (0, 1.0, 0), .115, .115, OAK, .37)
    for s in (-1, 1):
        beam(m, (s*.03, .78, 0), (s*.2, .97, 0), .055, .06, DARK, 0, None)
    grass(m, ((-.1, .08), (.09, -.07), (.05, .11)), .15)
    rock(m, (.12, .03, .05), (.09, .06, .08), 5)
    rock(m, (-.11, .02, -.04), (.08, .05, .07), 9)
    board(m, 0, .985, .7, .05, -.31, .33, OAK, .6)
    # Upright boards on the four sides, each with its own bit of weathered yellow.
    tones = ("d9a94e", "cf9a45", "e0b55e", "c99445", "d6a650")
    for side in range(4):
        a = side*pi/2
        m.plane((.25*sin(a), 0, .25*cos(a)), (cos(a), 0, -sin(a)))
        for i in range(5):
            x = (i-2)*.106
            top = 1.5+(.0 if side % 2 else .19-abs(x)*.72)
            first = len(m.points)
            m.block(x, (1.0+top)/2, .102, top-1.0, -.012, .018+.004*(i % 2), tones[(i+side) % 5], .012, closed=True)
            m.mark("upright", first, (.17+.29*i+.13*side) % 1)
        m.block(0, 1.03, .53, .04, .018, .038, OAK, .01)
    m.plane()
    lid(m, (0, 1.29, .275), .128, HONEY)
    first = len(m.points)
    m.profile((0, 1.105, .27), [(0, .017, .8), (.11, .015, 1), (.125, .019, 1.1), (.135, .012, 1)], HONEY, 10, Z, ref=Y)
    m.mark("lengthwise", first, .2)
    # Two pitched sides with their courses of roofing.
    for s in (-1, 1):
        slope = unit((s, -.72, 0))
        up = unit((s*.72, 1, 0))
        ridge = (0, 1.735, 0)
        beam(m, add(ridge, mul(slope, .245), (0, 0, -.37)), add(ridge, mul(slope, .245), (0, 0, .37)), .5, .028, DARK, 0, None, up)
        for row in range(5):
            down = .5-.1*row
            count = 7
            for i in range(count):
                z = (i-(count-1)/2)*.108+(.027 if row % 2 else -.027)
                p = add(ridge, mul(slope, down), mul(up, .03+.006*(i % 2)), (0, 0, z))
                if roof == "copper":
                    k = wander(z*7, row*1.7, s)
                    tint = mix(tone("b96a43", 1+.14*sin(i*2.7+row)), tone("7aa594"), smooth(.12, .7, k)*.85)
                    m.tile(p, slope, up, .062, .155, tint)
                else:
                    m.tile(p, slope, up, .062, .155, tone(("7a5a40", "8c6a4b", "6d4f3a")[(i+row) % 3]))
        if roof == "moss":
            def lie(u, v, slope=slope, up=up, s=s):
                v = v if s < 0 else 1-v
                return add(ridge, mul(slope, .005+(.43+.07*wander(3, v*9, s))*u), mul(up, .028), (0, 0, (v-.5)*(.76+.03*wander(u*9, 2, s))))
            turf(m, lie, 26, 40, high=.05, clumps=64, seed=.3+.2*s, edge=lambda u, v: min(1.0, min(1-u, v, 1-v)*9-.15))
            for i in range(9):
                p = add(ridge, mul(slope, .08+.045*i), mul(up, .07), (0, 0, .3*sin(i*2.2)))
                blade(m, p, add(p, mul(up, .06), (.02*sin(i), 0, .03*cos(i))), .009, LEAF[i % 3], veins=0, rows=5, columns=2)
    if roof == "copper":
        first = len(m.points)
        m.profile((0, 1.765, 0), [(-.385, .03, .7), (-.37, .042, 1), (.37, .042, 1.05), (.385, .03, .8)], "b96a43", 14, Z, ref=Y)
        for z in (-.38, .38):
            ball(m, (0, 1.79, z), (.036, .046, .036), "cf8a58", 14)
        assert first < len(m.points)
    else:
        m.profile((0, 1.752, 0), [(-.36, .02, .8), (-.34, .045, .95)]+[(-.3+.05*k, .05+.008*sin(k*2.1), .95+.1*(k % 2)) for k in range(13)]+[(.34, .045, 1), (.36, .02, 1)], "819848", 12, Z, ref=Y)
        for i, (x, z) in enumerate(((-.2, .2), (.17, -.12), (.24, .24))):
            y = 1.735-.72*abs(x)+.09
            ray(m, (x, y, z), (x, 1, .4), .036, .006, "f3ead6", 6, .012, .2, i, None, .8, 5)
            ball(m, (x, y+.006, z), (.01, .01, .01), "e5b545", 8)
    save(m, "nest_house_"+roof)


def nest_house_moss():
    _nest_house("moss")


def nest_house_copper():
    _nest_house("copper")


def bow(m, at, r, color, knot, turn=0.0):
    """Two loops of ribbon and a knot, flat to the viewer."""
    c, s = cos(turn), sin(turn)

    def way(x, y, z):
        return add(at, (x*c-y*s, x*s+y*c, z))
    for side in (-1, 1):
        def loop(t, v, side=side):
            # Out along the front, round the end and back behind.
            a = pi*(2*t-1)
            x = r*(.5+.5*cos(a))
            w = r*(.13+.42*(x/r)**.8)
            return way(side*x, (v-.5)*2*w+.12*x, .3*r*sin(a)*(x/r)**.5)
        sheet(m, 22, 8, loop if side > 0 else lambda t, v: loop(t, 1-v), lambda t, v: tone(color, (.62 if t < .5 else .96)+.16*sin(pi*v)-.12*(abs(v-.5) > .4)), False, back=.004)
    ball(m, at, (r*.16, r*.2, r*.17), knot, 14)


def kite_fish():
    m = Relief()

    def body(u, v):
        a = tau*v
        x = .46-.86*u
        high = .29*sin(pi*(.045+.88*u))**.7
        return x, high*sin(a), -.105*cos(a)*sin(pi*(.04+.93*u))**.6

    def scales(u, v):
        a = tau*v
        y = .5+.5*sin(a)
        rows, across = u*15, y*8
        row = int(rows)
        k = (across+.5*(row % 2)) % 1-.5
        edge = rows-row-1.6*k*k
        base = mix(tone("d6584a"), tone("f0c9a0"), smooth(.35, .02, y))
        if u < .27:
            gill = max(0, 1-abs(u-.255-.05*(1-(2*y-1)**2))*38)
            return mix(mul(base, 1.02), tone("9c3b34"), .7*gill)
        return mul(base, .9+.22*smooth(.0, .5, edge)-.22*max(0, 1-abs(edge)*7))
    sheet(m, 90, 72, lambda u, v: body(u, 1-v), lambda u, v: scales(u, 1-v))
    for s in (-1, 1):
        # A stitched button eye on both sides.
        way = mul(Z, s)
        m.profile((.3, .06, s*.066), [(0, .07, .8), (.01, .068, 1), (.018, .055, 1.05), (.02, .003, 1.05)], "f7ead0", 26, axis=way, ref=Y)
        m.profile((.305, .06, s*.066), [(.016, .037, .9), (.026, .032, 1), (.03, .003, 1.1)], "3a2c33", 20, axis=way, ref=Y)
        ball(m, (.317, .074, s*.094), (.009, .009, .004), "fff8e6", 8)
        blade(m, (.05, -.06, s*.1), (-.16, -.19, s*.17), .08, "e39a48", up=way, curl=.1, veins=5, point=.5)
    # Ribbed silk fins and a wide tail.
    for a, k, w in ((2.55, .4, .12), (3.73, .4, .12), (3.14, .3, .1)):
        blade(m, (-.32, 0, 0), (-.32+k*cos(a), k*sin(a), .02*sin(a*3)), w, "e8a94f" if a != 3.14 else "d6584a", up=Z, curl=.03, fold=0, veins=7, point=.5, rows=16, columns=10)
    for x, h, t in ((.12, .2, .25), (.0, .22, .14), (-.12, .17, .02)):
        blade(m, (x, .2, 0), (x-.13, .2+h, 0), .085, "e8a94f", up=Z, curl=.02, fold=0, veins=5, point=.6)
    blade(m, (.02, -.24, 0), (-.13, -.4, 0), .08, "e8a94f", up=Z, curl=.02, fold=0, veins=5, point=.6)
    tube(m, [(.44, .0, 0), (.475, .0, 0)], .042, "f0c9a0", 14, .034, Y)
    # The seam where the two halves are sewn, and the bridle.
    for s in (-1, 1):
        tube(m, [body(u/14, .25 if s > 0 else .75) for u in range(1, 14)], .008, "f7ead0", 6, ref=Z)
    tube(m, [(.2, -.22, 0), (.03, -.36, 0), (0, -.42, 0), (-.03, -.36, 0), (-.2, -.2, 0)], .005, ROPE, 6, ref=Z)
    _kite_tail(m, ("e8a94f", "f0dcb4", "d6584a"), (0, -.42, 0))
    save(m, "kite_fish")


def _kite_tail(m, colors, top):
    path = [(top[0]+.035*sin(i*.9), top[1]-.065*i, .02*sin(i*.6)) for i in range(10)]
    tube(m, path, .006, ROPE, 6, ref=Z)
    for i, at in enumerate((path[2], path[5], path[8])):
        bow(m, at, .1, colors[i], colors[(i+1) % 3], .35*(-1)**i)


def kite_diamond():
    m = Relief()
    top, bottom, side = .5, -.62, .42

    def quarter(sx, sy, color):
        def place(t, v):
            # Silk between two spars, which billows away from them.
            y = (top if sy > 0 else -bottom)*t*(1-v)*sy
            x = side*t*v*sx
            belly = .075*t*t*sin(pi*v)
            return x, y, belly-.12*(x/side)**2+.012

        def shade(t, v):
            seam = max(0, 1-abs(t-.93)*50)*(sin(v*70) > -.2)
            band = .1*smooth(.72, .74, t)
            return mix(mul(tone(color), .92+.12*sin(pi*v)*t+.04*sin(90*(t*(1-v)))+band), tone("f7ead0"), .8*seam)
        flip = sx*sy < 0
        sheet(m, 40, 16, (lambda t, v: place(t, 1-v)) if flip else place, (lambda t, v: shade(t, 1-v)) if flip else shade, False, back=.006)
    quarter(1, 1, SKY)
    quarter(-1, 1, "e8dcc0")
    quarter(1, -1, "e8dcc0")
    quarter(-1, -1, SKY)
    tube(m, [(0, top+.03, .0), (0, 0, -.01), (0, bottom-.03, .0)], .013, HONEY, 9, ref=Z)
    tube(m, [(side*k/5, 0, -.12*(k/5)**2-.012) for k in range(-5, 6)], .013, HONEY, 9, ref=Y)
    edge = [(0, top, .012), (side, 0, -.108), (0, bottom, .012), (-side, 0, -.108)]
    for a, b in zip(edge, edge[1:]+edge[:1]):
        tube(m, [add(mul(a, 1-t/4), mul(b, t/4)) for t in range(5)], .008, "d6a046", 6, ref=Z)
    for k in range(5):
        a = k*tau/5
        tube(m, [(.035*cos(a), .035*sin(a), .0), (-.035*cos(a), -.035*sin(a), .02)], .006, ROPE, 5, ref=Y)
    # A gold sun, sewn on where the spars cross.
    ray(m, (0, .0, .03), Z, .15, .06, "e5ae3a", 10, .03, .05, 0, None, 1.4, 6)
    m.profile((0, 0, .028), [(0, .07, .8), (.012, .066, 1), (.017, .04, 1.06), (.018, .003, 1.06)], "e5ae3a", 26, axis=Z, ref=Y)
    _kite_tail(m, ("d6584a", "e8a94f", "7fb2cc"), (0, bottom-.02, 0))
    save(m, "kite_diamond")


def kite_line():
    """Twine, one metre of it, to be stretched as high as the kite flies."""
    m = Relief()
    m.sweep([((.004*cos(i*2.1), i/24, .004*sin(i*2.1)), .0075, .9+.12*(i % 2)) for i in range(25)], ROPE, 6, X)
    save(m, "kite_line")


def kite_peg():
    m = Relief()
    first = len(m.points)
    m.profile(O, [(-.1, .02, .5), (.0, .042, .8), (.2, .046, 1), (.23, .056, 1.05), (.26, .05, 1.1), (.268, .003, 1.05)], OAK, 14)
    m.mark("upright", first, .3)
    m.profile((0, .13, 0), [(-.055, .07, .7), (-.045, .085, 1), (-.035, .06, .8)], HONEY, 24)
    m.profile((0, .13, 0), [(.035, .06, .8), (.045, .085, 1), (.055, .07, 1.1)], HONEY, 24)
    sheet(m, 20, 22, lambda t, v: ((.064+.006*abs(sin(t*28)))*cos(tau*v), .092+.076*t, -(.064+.006*abs(sin(t*28)))*sin(tau*v)), lambda t, v: tone(ROPE, .74+.3*abs(sin(t*28))))
    tube(m, [(.066, .14, 0), (.05, .22, .02), (.012, .27, .012), (0, .29, 0)], .0075, ROPE, 6)
    rock(m, (.11, .02, .04), (.08, .05, .07), 3)
    grass(m, ((-.08, .05), (.05, -.08), (.1, .1)), .13)
    save(m, "kite_peg")


LAMPS = ((-.63, .92), (0, 1.32), (.63, .92))


def lamp_posts():
    m = Relief()
    for i, (x, h) in enumerate(LAMPS):
        first = len(m.points)
        m.sweep([((x, -.08, 0), .062, .6), ((x+.006, .06, 0), .056, .9), ((x-.008, h*.45, 0), .047, 1), ((x+.006, h*.8, 0), .043, 1.03), ((x, h-.19, 0), .044, .95)], OAK, 14, X)
        m.mark("upright", first, .2+.3*i)
        # A turned cup of brass holds the glass.
        m.profile((x, h-.2, 0), [(-.035, .05, .7), (-.02, .064, 1), (.0, .055, .85), (.02, .062, 1), (.045, .1, 1.1), (.05, .092, .8), (.02, .05, .5)], BRASS, 24)
        for k in range(3):
            collar(m, (x, h*.5+.022*k, 0), .056, .02, ROPE, n=12)
        rock(m, (x+.075, .02, .035), (.075, .05, .065), 11+i)
        rock(m, (x-.07, .02, -.02), (.065, .045, .06), 17+i)
        grass(m, ((x-.06, .07), (x+.03, -.08)), .16)
        # Ivy climbs the lower half.
        for k in range(7):
            a = k*1.25+i
            y = .08+.055*k
            p = (x+.05*cos(a), y, .05*sin(a))
            blade(m, p, add(p, (.075*cos(a), .03, .075*sin(a))), .034, LEAF[k % 3], curl=.12, veins=4, point=.9, rows=8, columns=6, heart=.3)
        tube(m, [(x+.05*cos(k*.62+i), .02+.03*k, .05*sin(k*.62+i)) for k in range(15)], .007, "5d7a3a", 6)
    # Bunting twine sags from one to the next.
    for (x, h), (u, k) in zip(LAMPS, LAMPS[1:]):
        path = [(x+(u-x)*t/8, h-.24+(k-h)*t/8-.13*sin(pi*t/8), .0) for t in range(9)]
        tube(m, path, .008, ROPE, 6, ref=Z)
        for t, c in ((2, "d6584a"), (4, "e8a94f"), (6, "7fb2cc")):
            p = path[t]
            m.plane((p[0], p[1], .004), X, Y)
            m.slab([(-.045, -.004), (0, -.1), (.045, -.004)], -.008, .004, c, .006, closed=True)
    m.plane()
    save(m, "lamp_posts")


def lamp_globes():
    m = Relief()
    for i, (x, h) in enumerate(LAMPS):
        r = .175+.02*(i == 1)

        def place(t, v, x=x, h=h, r=r):
            a = tau*v
            k = r*sin(pi*(.09+.89*t))**.8*(1+.045*abs(cos(6*a)))
            return x+k*cos(a), h-.17+2.05*r*t, -k*sin(a)

        def shade(t, v):
            a = tau*v
            rib = abs(cos(6*a))
            shine = max(0, 1-abs(((a-4.2+pi) % tau)-pi)*3.6)*max(0, 1-abs(t-.62)*4.5)
            return mix(mix(tone("c98031"), tone("f2bd55"), min(1, .25+.75*t)*(.72+.28*rib)), tone("fff0c4"), .85*shine)
        sheet(m, 30, 72, place, shade)
        top = h-.17+2.05*r
        m.profile((x, top-.012, 0), [(0, .05, .8), (.014, .048, 1.05), (.03, .02, 1), (.05, .023, 1.1), (.062, .003, 1.15)], "b9853f", 18)
    save(m, "lamp_globes")


def lamp_stars():
    m = Relief()
    for i, (x, h) in enumerate(LAMPS):
        r = .27+.025*(i == 1)
        for s in (-1, 1):
            tip = m.point((x, h+.045, .1*s), paint("eef8f6"))
            rim = []
            for k in range(10):
                a = pi/2+k*tau/10
                q = r*(1 if k % 2 == 0 else .47)
                rim.append(m.point((x+q*cos(a), h+.045+q*sin(a), 0), paint("86bcd6" if k % 2 == 0 else "b7dbe6")))
            for k in range(10):
                m.faces.append((rim[k-1], rim[k], tip) if s > 0 else (rim[k], rim[k-1], tip))
        # Leaded edges and a small ring where the panes meet.
        for k in range(10):
            a, b = pi/2+k*tau/10, pi/2+(k+1)*tau/10
            q, w = (r, r*.47) if k % 2 == 0 else (r*.47, r)
            tube(m, [(x+q*cos(a), h+.045+q*sin(a), 0), (x+w*cos(b), h+.045+w*sin(b), 0)], .011, "3f5d74", 7, ref=Z)
            for s in (-1, 1):
                tube(m, [(x+q*cos(a), h+.045+q*sin(a), 0), (x, h+.045, .1*s)], .007, "3f5d74", 6, ref=Y)
        for s in (-1, 1):
            m.profile((x, h+.045, .098*s), [(0, .032, .8), (.012, .028, 1.1), (.015, .003, 1.2)], "eef8f4", 14, axis=mul(Z, s), ref=Y)
    save(m, "lamp_stars")


def chime_frame():
    m = Relief()
    first = len(m.points)
    m.sweep([((-.48, -.08, 0), .08, .55), ((-.475, .06, 0), .068, .85), ((-.49, .5, 0), .056, 1), ((-.475, 1.1, 0), .053, 1.02), ((-.48, 1.66, 0), .05, 1), ((-.48, 1.69, 0), .036, 1.12)], OAK, 16, X)
    m.mark("upright", first, .62)
    first = len(m.points)
    m.sweep([((-.66, 1.585, 0), .034, .75), ((-.63, 1.59, 0), .046, 1), ((-.1, 1.61, 0), .046, 1.02), ((.4, 1.6, 0), .042, 1), ((.6, 1.63, 0), .036, 1), ((.625, 1.637, 0), .022, 1.1)], HONEY, 14, Y)
    m.mark("board", first, .4)
    tube(m, [(-.47, 1.18, 0), (-.36, 1.36, .004), (-.19, 1.59, 0)], .032, DARK, 10, .028, Z)
    for k in range(5):
        collar(m, (-.48, 1.55+.022*k, 0), .063, .021, ROPE, unit((.12*(-1)**k, 1, 0)), 12)
    rock(m, (-.38, .03, .05), (.1, .065, .085), 21)
    rock(m, (-.57, .02, .03), (.085, .055, .08), 22)
    rock(m, (-.48, .02, -.09), (.09, .05, .07), 23)
    grass(m, ((-.6, .1), (-.4, .14), (-.36, -.08)), .19)
    # Bindweed goes up the post and out along the beam.
    path = [(-.48+.062*cos(k*.75), .1+.07*k, .062*sin(k*.75)) for k in range(21)]
    path += [(-.38+.1*k, 1.655+.012*sin(k*2), .03*cos(k)) for k in range(8)]
    tube(m, path, .008, "5d7a3a", 7)
    for i in range(3, len(path), 2):
        p = path[i]
        a = i*2.1
        blade(m, p, add(p, (.09*cos(a), .035, .09*abs(sin(a))+.01)), .038, LEAF[i % 3], curl=.15, veins=4, rows=9, columns=6, heart=.4)
    for i, c in ((8, "e8d6ea"), (15, "f3ead6"), (24, "e8d6ea")):
        p = add(path[i], (0, .02, .05))
        way = unit((.2, .3, 1))
        m.profile(p, [(-.05, .008, .8), (-.02, .016, .95), (.0, .034, 1), (.014, .06, 1.05), (.012, .056, .9), (-.015, .012, .7)], c, 20, axis=way, ref=X, caps=False)
    save(m, "chime_frame")


def _pipes(name, count, glass):
    """Pipes of bamboo or of blown glass, on twine from the beam."""
    m = Relief()
    for i in range(count):
        h = (.9 if count == 2 else .54)+.11*i
        x = -.17+.27*i+(.06 if count == 2 else 0)
        r = .058 if count == 3 else .072
        top = 1.46
        for s in (-1, 1):
            tube(m, [(x+.01*s, 1.6, .045*s), (x+.02*s, 1.53, .035*s), (x+.7*r*s, top-.05, 0)], .007, ROPE, 6, ref=Y)
        hoop(m, [((x, 1.605+.052*cos(a*tau/14), .052*sin(a*tau/14)), .008, .95) for a in range(14)], ROPE, ref=X)
        if glass:
            def place(t, v, x=x, h=h, r=r):
                a = tau*v
                k = r*(smooth(-.03, .04, t) if t < .04 else (1-t**2.2)**.8*(1+.09*sin(t*23+x*9)))*(1+.09*cos(5*a+x*9))*(t > 0)
                return x+k*cos(a), top-h*t, k*sin(a)

            def shade(t, v, x=x):
                rib = max(0, cos(5*tau*v+x*9))**3
                return mix(tone("9cc7d9", .86+.2*t), tone("f6fcfc"), min(1, .7*rib+.35*smooth(.12, 0, t)))
            sheet(m, 44, 40, place, shade)
        else:
            cane(m, x, 0, top-h, top, r, ("d2b263", "c6a455", "dbbd70")[i], 20)
            m.profile((x, top-h, 0), [(-.001, r*.7, .4), (-.0005, r*.02, .4)], "3f2c24", 18, axis=mul(Y, 1), caps=False)
            # A slanted mouth cut near the foot, and a red binding.
            for k in range(3):
                collar(m, (x, top-.09-.018*k, 0), r*1.08, .017, RED, n=18)
            ball(m, (x, top-h+.13, r*.93), (.018, .03, .008), "3f2c24", 12)
    # The clapper and its sail.
    x = .1 if count == 3 else .025
    z = .13
    low = 1.46-(.42 if count == 3 else .62)
    tube(m, [(x, 1.6, .05), (x, 1.5, z), (x, low, z), (x, low-.25, z)], .006, ROPE, 6)
    m.profile((x, low, z), [(-.022, .05, .7), (-.014, .062, .95), (.014, .062, 1.05), (.022, .05, 1.1), (.023, .003, 1)], HONEY, 24)
    blade(m, (x, low-.24, z), (x+.01, low-.44, z), .06, TEAL if not glass else SKY, up=Z, curl=.05, veins=5, heart=.2)
    save(m, name)


def chime_high():
    _pipes("chime_high", 3, False)


def chime_low():
    _pipes("chime_low", 2, False)


def chime_high_ice():
    _pipes("chime_high_ice", 3, True)


def chime_low_ice():
    _pipes("chime_low_ice", 2, True)


# --- The first days ------------------------------------------------------------------------

def day_pot():
    m = Relief()

    def thrown(t, v):
        a = tau*v
        rows = ((0, .2), (.02, .235), (.3, .285), (.62, .335), (.74, .352), (.755, .375), (.79, .392), (.93, .398), (.98, .388), (1, .36), (.975, .335), (.9, .328))
        k = t*(len(rows)-1)
        i = min(int(k), len(rows)-2)
        f = k-i
        y, r = (p+(q-p)*f for p, q in zip(rows[i], rows[i+1]))
        r *= 1+.006*sin(3*a+1)+.0035*sin(y*90)
        return r*cos(a), y*.52, -r*sin(a)

    def fired(t, v):
        a = tau*v
        y = thrown(t, v)[1]/.52
        inside = t > .84
        base = tone("c76b48", (.66+.4*smooth(0, .5, y)) if not inside else .62)
        base = mul(base, 1+.05*sin(y*90)+.07*wander(3*cos(a), y*5, 3*sin(a)))
        lime = smooth(.25, .75, wander(4*cos(a)+2, y*3, 4*sin(a)))*smooth(.55, .1, y)
        base = mix(base, tone("e3c6a6"), .45*lime)
        # Two bands of pale slip with a row of thumb marks between them.
        if not inside:
            x, h = ((v*18) % 1-.5)*tau*.31/18, (y-.52)*.52
            if x*x*1.4+h*h < .00068 or abs(abs(y-.52)-.1) < .014:
                base = tone("f0ddb8", .94+.08*wander(20*v, 9*y))
        return base
    sheet(m, 100, 180, thrown, fired)
    m.profile(O, [(.002, .2, .5), (.003, .003, .5)], CLAY, 24, caps=False)
    earth(m, (0, .475, 0), .335, .04)
    save(m, "day_pot")


def day_shoots():
    """Cress-like seedlings, thickest in the middle. Stands on the soil of the pot."""
    m = Relief()
    for i in range(21):
        a = i*GOLDEN
        k = .26*sqrt((i+.3)/21)
        x, z = k*cos(a), k*sin(a)
        h = .23+.035*(i % 4)
        lean = (.25*x, .25*z)
        top = (x+lean[0], h, z+lean[1])
        tube(m, [(x, -.02, z), (x+lean[0]*.3, h*.5, z+lean[1]*.3), top], .0105, "a3bd6b", 8, .009)
        for s in (0, 1):
            b = a+s*pi+.3
            blade(m, top, add(top, (.105*cos(b), .035, .105*sin(b))), .042, ("86ab4a", "9abb59", "78a044")[(i+s) % 3], curl=.2, fold=.3, veins=3, point=.45, rows=8, columns=6)
        if i % 3 == 0:
            for s in (0, 1):
                b = a+s*pi+pi/2
                blade(m, top, add(top, (.05*cos(b), .065, .05*sin(b))), .022, "b3cc72", curl=.2, veins=0, rows=6, columns=4)
    save(m, "day_shoots")


def day_awning():
    m = Relief()
    for i, (x, z, h) in enumerate(((-.47, -.36, 1.3), (.47, -.36, 1.3), (-.47, .36, 1.1), (.47, .36, 1.1))):
        first = len(m.points)
        m.sweep([((x, -.08, z), .032, .6), ((x+.006, .1, z), .029, .9), ((x-.005, h*.55, z), .026, 1), ((x, h, z), .024, 1.02), ((x, h+.05, z), .03, 1.05), ((x, h+.07, z), .012, 1.1)], OAK, 11, X)
        m.mark("upright", first, .15+.22*i)
        for k in range(3):
            collar(m, (x, h-.05+.017*k, z), .035, .017, ROPE, n=10)
    for z, y in ((-.36, 1.28), (.36, 1.08)):
        first = len(m.points)
        m.cord([(-.52, y, z), (0, y-.01, z), (.52, y, z)], .02, HONEY, 9, Y)
        m.mark("board", first, .4)
    stripes = 7

    def cloth(t, v):
        # Over the back rail, down the slope, and a scalloped edge that hangs in front.
        x = (v-.5)*1.1
        k = (v*stripes) % 1
        scallop = .055*sin(pi*k)**.6
        if t < .1:
            f = t/.1
            return x, 1.3-(1-f)*(.05+scallop), -.392-.004*sin(9*x)
        if t > .86:
            f = (t-.86)/.14
            return x, 1.102-f*(.06+scallop), .394+.02*f+.006*sin(11*x)*f
        f = (t-.1)/.76
        return x, 1.302-.2*f-.05*sin(pi*f)*(.75+.25*cos(2*pi*(v*2-1)))+.006*sin(14*x)*sin(pi*f), -.39+.784*f

    def dyed(t, v):
        i = int(min(v*stripes, stripes-.001))
        k = (v*stripes) % 1
        base = tone("f0ddb8" if i % 2 else "5a9187")
        thread = .035*sin(t*230)+.03*sin(v*260)
        seam = .12*max(0, 1-min(k, 1-k)*16)
        return mul(base, 1+thread-seam+.06*sin(3*t+5*v))
    sheet(m, 60, 112, lambda t, v: cloth(1-t, v), lambda t, v: dyed(1-t, v), False, back=.007)
    save(m, "day_awning")


def oak_leaf(m, root, tip, width, color, up=Y, curl=.15):
    """A dry leaf with rounded lobes."""
    along = sub(tip, root)
    length = sqrt(sum(k*k for k in along))
    along = unit(along)
    across = unit(cross(along, up))
    out = cross(across, along)

    def place(t, v):
        s = 2*v-1
        lobes = .8+.2*cos(tau*(t*3.6-.1))
        w = width*sin(pi*min(1, .06+.92*t**.85))**.6*lobes*s
        return add(root, mul(along, length*t), mul(across, w), mul(out, curl*length*sin(pi*t)+.3*abs(w)+.1*w*sin(9*t)))

    def shade(t, v):
        s = abs(2*v-1)
        vein = max(0, cos(tau*(t*3.6-.1-.3*s)))**9
        return mix(mul(tone(color), .84+.2*wander(5*t, 3*s, root[0]*8)+.16*(1-s)), tone("f0cd8c"), .5*max(0, 1-s*8)+.28*vein*(1-s))
    sheet(m, 26, 10, place, shade, False, back=.004)
    tube(m, [add(root, mul(along, -.05)), root], .006, "8a5a34", 6)


def day_leaves():
    """A drift of leaves with an old seed packet and a blue feather in it."""
    m = Relief()
    colors = ("c98a3c", "b3642f", "d9a653", "8f9a4a", "a9532f", "c27a36")
    for i in range(22):
        a = i*GOLDEN
        k = .4*sqrt((i+.6)/22)
        y = .035+.13*(1-(k/.42)**2)+.012*(i % 3)
        b = a*1.7+i
        l = .15+.03*(i % 3)
        c = (k*cos(a), y, k*sin(a))
        oak_leaf(m, add(c, (-l*cos(b), -.03+.02*sin(i), -l*sin(b))), add(c, (l*cos(b), .02*cos(i*2), l*sin(b))), .1, colors[i % 6], unit((.35*sin(i*2), 1, .35*cos(i*3))), .12*(-1)**(i % 4 == 0))
    part = Relief()

    def paper(t, v):
        x, y = (v-.5)*.38, (t-.5)*.5
        crimp = .005*sin(x*150)*(t > .9)
        return x*(1-.02*sin(pi*t)), y, .026*sin(pi*v)**.6*sin(pi*min(1, t*1.08))**.5+crimp
    border = lambda t, v: t > .9 or t < .035 or abs(v-.5) > .47
    sheet(part, 60, 40, paper, lambda t, v: mul(tone("cfa464" if t > .9 else ("7f9c62" if border(t, v) else "f3e5c4")), .97+.05*wander(7*v, 6*t)), False)

    def paper_back(t, v):
        # A glued seam down the middle, a crimped top and a few lines of planting advice.
        c = tone("cfa464" if t > .9 else "e2cfa6", .95+.06*wander(6*v, 7*t))
        c = mul(c, 1-.2*smooth(.012, .0, abs(abs(v-.5)-.04)))
        rows = (t*17) % 1
        ink = .2 < t < .78 and .3 < rows < .55 and .1 < abs(v-.5) < .38+.05*sin(int(t*17)*2.7)
        return mul(c, .72) if ink else c
    sheet(part, 70, 60, lambda t, v: ((.5-v)*.38, (t-.5)*.5, -.022*sin(pi*v)**.6*sin(pi*t)**.5-.006*smooth(.0, .02, .04-abs(v-.5))-.005*(t > .9)*sin((.5-v)*57)), paper_back, False)
    tube(part, [(.0, -.15, .03), (.01, -.07, .034), (0, .02, .036)], .006, STEM, 7, ref=Z)
    for s in (-1, 1):
        blade(part, (.004, -.12, .032), (.09*s, -.07, .036), .022, LEAF[0], up=Z, curl=.05, veins=3, rows=7, columns=5)
    ray(part, (0, .05, .033), Z, .105, .015, VIOLET, 5, .05, .06, pi/2, None, 1.0, 8)
    ball(part, (0, .05, .042), (.02, .02, .012), "ecc04e", 12)
    put(m, part, (0, .33, .02), spin(Z, .13), spin(X, -.32), spin(Y, 1.0))
    plume_part = Relief()
    feather(plume_part, SKY, "3f6f92", "dcebf0", .56, .066)
    put(m, plume_part, (.21, .42, -.03), spin(Z, -.4), spin(Y, .3))
    save(m, "day_leaves")


# --- Outings -------------------------------------------------------------------------------

def feather_0():
    m = Relief()
    feather(m, SKY, "3f6f92", "dcebf0")
    save(m, "feather_0")


def feather_1():
    m = Relief()
    feather(m, "c4763f", "7a4128", "eec48f")
    save(m, "feather_1")


def feather_2():
    m = Relief()
    feather(m, "efe2bf", "b89a6c", "fff8e8")
    save(m, "feather_2")


def ribbon_bow():
    m = Relief()
    bow(m, O, .34, RED, "d9a046")
    for s in (-1, 1):
        def tail(t, v, s=s):
            w = .055+.02*t
            notch = .07*(1-abs(2*v-1))*t**6
            return s*(.02+.16*t)+(v-.5)*2*w, -.05-.33*t+notch, .02*sin(7*t+s)+.01
        sheet(m, 20, 8, lambda t, v: tail(1-t, v), lambda t, v: tone(RED, .9+.1*sin(9*(1-t))-.14*(abs(v-.5) > .4)), False, back=.005)
    save(m, "ribbon_bow")


def ribbon_scrap():
    m = Relief()

    def torn(t, v):
        x = (t-.5)*.42
        return x+.012*sin(v*21)*(abs(t-.5) > .44), .05+.045*sin(t*9)+.02*v, (v-.5)*.13+.03*sin(t*6)
    sheet(m, 34, 8, lambda t, v: torn(t, 1-v), lambda t, v: tone(RED, .92+.14*cos(t*9)-.16*(abs(v-.5) > .4)), False, back=.004)
    for k, z in enumerate((-.05, .0, .045)):
        root = torn(.985, .5+z/.13)
        tube(m, [root, add(root, (.022, -.004+.005*k, z*.15)), add(root, (.045, -.018+.004*k, z*.5))], .0019, "db6a52", 6, .0008, ref=Y)
    save(m, "ribbon_scrap")


def ribbon_stake():
    m = Relief()
    first = len(m.points)
    m.sweep([((0, -.08, 0), .03, .55), ((.006, .1, 0), .032, .9), ((-.006, .45, 0), .029, 1), ((0, .84, 0), .027, 1), ((.002, .86, 0), .016, 1.12)], OAK, 11, X)
    m.mark("upright", first, .7)
    bow(m, (0, .74, .045), .25, RED, "db6a52")
    for s in (-1, 1):
        def tail(t, v, s=s):
            return s*(.02+.17*t+.03*sin(5*t))+(v-.5)*.13, .7-.46*t+.05*(1-abs(2*v-1))*t**6, .05+.035*sin(6*t+s)
        sheet(m, 24, 8, lambda t, v: tail(1-t, v), lambda t, v: tone(RED, .9+.12*sin(7*(1-t))-.14*(abs(v-.5) > .4)), False, back=.005)
    grass(m, ((-.05, .04), (.05, -.03)), .14)
    save(m, "ribbon_stake")


def bath_stone():
    m = Relief()
    stone = ("b9a58c", "cbb89c", "a3937f")

    def carve(rows, color, crumble=.01):
        def place(t, v):
            a = tau*v
            k = t*(len(rows)-1)
            i = min(int(k), len(rows)-2)
            f = k-i
            y, r = (p+(q-p)*f for p, q in zip(rows[i], rows[i+1]))
            r *= 1+crumble*wander(4*cos(a), y*6, 4*sin(a))
            return r*cos(a), y, -r*sin(a)

        def shade(t, v):
            a = tau*v
            x, y, z = place(t, v)
            grain = wander(9*x, 11*y, 9*z)*.09+.05*wander(31*x, 27*y, 29*z)
            base = tone(color, .86+.16*smooth(0, .9, y)+grain)
            damp = smooth(.1, .75, wander(5*x+3, 4*y, 5*z))
            return mix(base, tone("8c9a58"), .6*damp*(smooth(.3, 0, y)+.5*(y > .8)))
        sheet(m, len(rows)*7, 60, place, shade)
    carve(((-.05, .33), (0, .335), (.05, .33), (.075, .29), (.09, .24), (.12, .21), (.16, .19)), stone[0], .02)
    carve(((.12, .2), (.2, .155), (.4, .13), (.6, .135), (.68, .165), (.72, .2), (.75, .21)), stone[1])
    # A shell-shaped dish with scalloped edge.
    def dish(t, v):
        a = tau*v
        rows = ((.72, .17), (.76, .32), (.82, .47), (.875, .555), (.905, .585), (.925, .57), (.92, .53), (.875, .47), (.84, .3), (.83, .0))
        k = t*(len(rows)-1)
        i = min(int(k), len(rows)-2)
        f = k-i
        y, r = (p+(q-p)*f for p, q in zip(rows[i], rows[i+1]))
        flute = abs(cos(7*a))
        return r*(1+.028*flute*(r > .25))*cos(a), y+.008*flute*(r > .5), -r*(1+.028*flute*(r > .25))*sin(a)

    def hue(t, v):
        x, y, z = dish(t, v)
        flute = abs(cos(7*tau*v))
        base = tone(stone[1], .84+.2*flute*(t < .6)+.1*wander(9*x, 7*y, 9*z)+.05*wander(29*x, 3, 31*z))
        inside = smooth(.62, .8, t)
        base = mix(base, tone("8b8d7e"), .5*inside)
        return mix(base, tone("8c9a58"), .6*smooth(.2, .8, wander(4*x+1, 2, 5*z))*(1-inside))
    sheet(m, 80, 140, dish, hue)
    moss(m, (.25, .03, .2), .13, 9, .04)
    moss(m, (-.44, .9, .33), .07, 6, .026)
    grass(m, ((-.3, .2), (.33, -.1), (.05, .36)), .17)
    save(m, "bath_stone")


def bath_water():
    """The filled dish: rings on the water, and a petal that floats."""
    m = Relief()

    def lie(t, v):
        a = tau*v
        r = .5*t
        x, z = r*cos(a), r*sin(a)
        d = sqrt((x-.12)**2+(z-.1)**2)
        return x, .885+.004*sin(d*70)*max(0, 1-d*2.6), z

    def shade(t, v):
        x, y, z = lie(t, v)
        d = sqrt((x-.12)**2+(z-.1)**2)
        ring_light = max(0, sin(d*70))**4*max(0, 1-d*2.6)
        streak = smooth(.35, .8, wander(5*x+3*z, 2, 9*z))
        return mix(mix(tone("6fa3ad"), tone("a9d3e0"), .3+.4*streak), tone("eef8f4"), min(1, .7*ring_light+.35*smooth(.93, 1, t)))
    sheet(m, 40, 60, lie, shade)
    for x, z, a, c in ((-.2, .16, .6, "eeb8c2"), (.24, -.2, 2.3, "f3ead6"), (-.1, -.28, 4, "eeb8c2")):
        blade(m, (x, .891, z), (x+.09*cos(a), .894, z+.09*sin(a)), .032, c, curl=.2, veins=0, point=.5, rows=7, columns=5)
    save(m, "bath_water")


def bath_dry():
    """The empty dish: dust, two dry leaves and a twig."""
    m = Relief()
    m.profile((0, .848, 0), [(0, .37, .9), (.004, .2, 1), (.005, .003, 1.05)], "9c8668", 40, caps=False)
    oak_leaf(m, (-.24, .87, .05), (.03, .87, .16), .07, "b3642f")
    oak_leaf(m, (.1, .87, -.2), (.28, .88, .02), .065, "c98a3c")
    tube(m, [(-.2, .866, -.15), (0, .875, -.1), (.16, .866, -.17)], .009, "85563a", 7, .005, Y)
    save(m, "bath_dry")


def _bells(index, color, pale):
    """Tall bellflowers that nod: two stems, each with a big open bell and buds above it."""
    m = Relief()
    for s in (-1, 1):
        h = 1.05+.085*s
        x = .14*s
        path = [(x*.4, -.02, 0), (x*.6, h*.35, .01*s), (x*.9, h*.75, 0), (x*1.05, h*.98, .02), (x*1.5, h*1.06, .06), (x*1.85, h*1.01, .09)]
        tube(m, path, .02, STEM, 10, .009)
        for k in range(5):
            a = k*2.3+s
            y = .04+.13*k
            size = .23*(1-.13*k)
            root = (x*(.42+.3*y), y, 0)
            blade(m, root, add(root, (size*cos(a), size*.45, size*sin(a))), .045, LEAF[k % 3], curl=.22, veins=5, teeth=.1)
        for at, r, swing in (((x*1.85, h*1.0, .09), .13, .32*s), ((x*.45, h*.86, .1), .085, -.35*s), ((x*1.7, h*.74, .06), .07, .4*s)):
            axis = unit((swing, -1, .3))
            if r < .12:
                tube(m, [(x*.95, at[1]+.02, .01), add(at, mul(axis, -.03)), at], .009, STEM, 7, .007)

            def bell(t, v, at=at, r=r, axis=axis):
                a = tau*v
                side = unit(cross(axis, X))
                other = cross(axis, side)
                q = r*(.3+.55*smooth(0, .35, t)+.05*sin(5*t)+.32*smooth(.72, 1, t))*(1+.05*cos(5*a)*t)
                flare = r*(.0-.22*max(0, cos(5*a))*smooth(.75, 1, t))
                return add(at, mul(axis, r*1.6*t-flare*-1), mul(side, q*cos(a)), mul(other, q*sin(a)))

            def dye(t, v):
                a = tau*v
                return mul(mix(tone(color), tone(pale), .75*smooth(.45, 1, t)), .9+.13*cos(5*a)+.06*(abs(cos(2.5*a)) > .985)*-3)
            sheet(m, 20, 40, bell, dye, back=.004)
            sheet(m, 20, 40, lambda t, v: bell(t, 1-v), lambda t, v: mul(dye(t, 1-v), .74))
            for k in range(5):
                a = k*tau/5+.3
                side = unit(cross(axis, X))
                other = cross(axis, side)
                out = add(mul(side, cos(a)), mul(other, sin(a)))
                blade(m, add(at, mul(axis, -.006)), add(at, mul(axis, r*.55), mul(out, r*.95)), r*.16, LEAF[1], up=out, curl=.12, veins=0, rows=6, columns=4)
            tube(m, [add(at, mul(axis, r*.3)), add(at, mul(axis, r*1.62))], r*.05, "e8cf7a", 7)
            ball(m, add(at, mul(axis, r*1.66)), (r*.13, r*.13, r*.13), "ecc04e", 10)
    save(m, "bells_%d" % index)


def bells_0():
    _bells(0, "d98bad", "f3cfdc")


def bells_1():
    _bells(1, VIOLET, "cfc3e6")


def bells_2():
    _bells(2, "e6cf8a", "fbf2d2")


MOTH_STEMS = [(.37*cos(i*2.4), .82+.19*sin(i*2.4), .37*sin(i*2.4)) for i in range(5)]


def moth_stems():
    """Leaves and stems for the five pale blooms that discovery_view.gd sets on top."""
    m = Relief()
    for i, (x, h, z) in enumerate(MOTH_STEMS):
        path = [(x*.25, -.02, z*.25), (x*.55, h*.3, z*.5), (x*.85, h*.65, z*.9), (x, h, z)]
        tube(m, path, .018, STEM, 10, .011)
        for k in range(4):
            t = .12+.2*k
            root = (x*(.35+.65*t), h*t, z*(.35+.65*t))
            for s in (0, 1):
                a = i*1.3+k*1.7+s*pi
                size = .2*(1-.17*k)
                blade(m, root, add(root, (size*cos(a), size*.3, size*sin(a))), .05*(1-.12*k), LEAF[(i+k+s) % 3], curl=.2, veins=5)
        for k in range(5):
            a = k*tau/5
            blade(m, (x, h-.02, z), (x+.06*cos(a), h+.012, z+.06*sin(a)), .014, LEAF[1], veins=0, rows=5, columns=3)
    save(m, "moth_stems")


def scene_frame():
    """A little stage in the grass: a carved frame around a shelf."""
    m = Relief()
    for s in (-1, 1):
        beam(m, (.62*s, -.08, 0), (.62*s, 1.52, 0), .1, .1, OAK, .3+.2*s)
        for y in (.08, .75, 1.36):
            m.profile((.62*s, y, 0), [(-.022, .066, .75), (-.014, .078, 1), (.014, .078, 1.08), (.022, .066, 1)], DARK, 20)
        # Carved brackets under both rails.
        beam(m, (.6*s, 1.26, 0), (.42*s, 1.45, 0), .05, .06, DARK, 0, None)
        beam(m, (.6*s, .42, 0), (.44*s, .58, 0), .05, .06, DARK, 0, None)
        grass(m, ((.62*s+.07, .06), (.62*s-.05, -.07)), .16)
        rock(m, (.62*s+.08, .02, .03), (.075, .05, .07), 31+s)
    board(m, 0, 1.48, 1.44, .115, -.075, .075, HONEY, .45)
    m.block(0, 1.555, 1.52, .04, -.1, .1, OAK, .012, closed=True)
    board(m, 0, .62, 1.38, .085, -.2, .2, HONEY, .7)
    # A scalloped valance of cloth below the top rail.
    def drape(t, v):
        k = (v*6) % 1
        return (v-.5)*1.12, 1.425-t*(.07+.06*sin(pi*k)**.7), .05+.012*sin(v*38)*t
    sheet(m, 10, 90, lambda t, v: drape(1-t, v), lambda t, v: mul(tone(RED if int(min(v*6, 5.99)) % 2 else "f0ddb8"), .95+.08*sin(v*38)-.1*(t < .15)), False, back=.006)
    m.plane((0, 1.48, .076))
    from boundaries import flower
    flower(m, 0, 0, 0, .062, CREAM)
    for s in (-1, 1):
        for k in (.17, .31):
            flower(m, s*k, 0, 0, .036, "e8a94f" if k < .2 else "8fae98")
    m.plane()
    save(m, "scene_frame")


def scene_knob():
    """A round glass that caps a post and glows after dark."""
    m = Relief()

    def place(t, v):
        a = tau*v
        k = .092*sin(pi*(.12+.87*t))**.85*(1+.04*abs(cos(5*a)))
        return k*cos(a), -.05+.19*t, -k*sin(a)
    sheet(m, 20, 40, place, lambda t, v: mix(tone("d59a45", .8+.3*t), tone("fff0c4"), .7*max(0, cos(tau*v-4.4))**7*max(0, 1-abs(t-.6)*4)))
    m.profile(O, [(-.07, .06, .7), (-.055, .07, 1), (-.035, .062, 1.1)], "9a6a35", 20)
    save(m, "scene_knob")


def scene_moss():
    m = Relief()

    def lie(t, v):
        a = tau*v
        r = .475*t*(1+.03*sin(5*a))
        return r*cos(a), .004-.03*t**9, r*sin(a)
    # Level in the middle, where the inn stands, and thick at the rim.
    turf(m, lie, 26, 84, True, .062, 80, .2, lambda t, v: .3+.7*smooth(.35, .7, t))
    m.profile(O, [(-.05, .4, .6), (-.03, .45, .8), (.0, .466, .95)], "7a5a40", 44)
    for i in range(12):
        a = i*tau/12+.2
        p = (.42*cos(a), .03, .42*sin(a))
        blade(m, p, add(p, (.03*cos(a), .08+.02*(i % 3), .03*sin(a))), .008, LEAF[i % 3], veins=0, rows=5, columns=2)
    for x, z in ((.34, .2), (-.02, .38), (-.36, -.16)):
        ray(m, (x, .07, z), Y, .032, .006, "f3ead6", 6, .011, .2, x, None, .8, 5)
        ball(m, (x, .074, z), (.009, .007, .009), "e5b545", 8)
    save(m, "scene_moss")


def scene_inn():
    """A mushroom with a door, two windows and a bench, at the size of a snail. Faces -Z."""
    m = Relief()

    def stem(t, v):
        a = tau*v
        r = .13-.045*t+.02*(1-t)**4+.004*sin(9*a)
        return r*cos(a), .36*t, -r*sin(a)
    sheet(m, 16, 40, stem, lambda t, v: tone("efe0bf", .82+.2*t+.05*sin(18*tau*v)))
    m.profile((0, .33, 0), [(-.02, .1, .7), (-.005, .22, .85), (.0, .262, .8)], "e2cfa8", 50, caps=False)

    def cap(t, v):
        a = tau*v
        r = .268*cos(t*pi/2)**.72*(1+.02*sin(3*a+.5))
        return r*cos(a), .325+.2*sin(t*pi/2)**.9, -r*sin(a)

    def skin(t, v):
        a = tau*v
        x, y, z = cap(t, v)
        spots = [(i*tau/5+.3, .3) for i in range(5)]+[(i*tau/4, .68) for i in range(4)]+[(0, 1)]
        near = min(sqrt(sum((p-q)**2 for p, q in zip((x, y, z), cap(u, b/tau)))) for b, u in spots)
        return mix(mul(tone(RED), .82+.3*t+.05*wander(9*x, 3, 9*z)), tone("f7ead0"), smooth(.046, .038, near))
    sheet(m, 60, 130, cap, skin)
    # The round-topped door, two lit windows and a chimney.
    m.plane((0, 0, -.137), mul(X, -1), unit((0, 1, .16)))
    m.slab([(-.056, .0), (.056, .0), (.056, .12)]+[(.056*cos(k*pi/8), .12+.056*sin(k*pi/8)) for k in range(1, 8)]+[(-.056, .12)], -.02, .014, HONEY, .008)
    m.slab([(-.043, .0), (.043, .0), (.043, .118)]+[(.043*cos(k*pi/8), .118+.043*sin(k*pi/8)) for k in range(1, 8)]+[(-.043, .118)], .0, .021, "5f8a7a", .006)
    for k in (-.015, .015):
        m.block(k, .07, .004, .13, .0, .0225, "456a5e", .001)
    m.plane()
    ball(m, (.026, .075, -.15), (.008, .008, .008), BRASS, 10)
    for s in (-1, 1):
        way = unit((s, 0, -.85))
        m.profile(add((0, .215, 0), mul(way, .106)), [(-.02, .036, .8), (.012, .034, 1.05), (.012, .024, .9)], HONEY, 18, axis=way, ref=Y, caps=False)
        m.profile(add((0, .215, 0), mul(way, .112)), [(.001, .026, 1), (.002, .003, 1.05)], "ffdf8a", 18, axis=way, ref=Y, caps=False)
    m.profile((.12, .43, .04), [(0, .03, .7), (.07, .028, 1), (.075, .037, 1.05), (.09, .036, 1.1), (.09, .022, .6)], "a7745a", 14)
    rock(m, (0, .0, -.18), (.075, .018, .045), 41)
    save(m, "scene_inn")


# --- The weekend ---------------------------------------------------------------------------

def kit_bundle():
    m = Relief()
    tones = ("c98a50", "b87a45", "d9a062", "c0824a", "d09457", "b5743f")
    for row in range(3):
        for k in range(2):
            part = Relief()
            board(part, 0, 0, .9-.04*((row+k) % 2), .185, -.06, .055, tones[row*2+k], .11+.17*(row*2+k), r=.02)
            for s in (-1, 1):
                sawn(part, (s*(.45-.02*((row+k) % 2)+.001), 0, 0), .05, row+k, mul(X, s), "e3b27c")
            put(m, part, (.015*(-1)**row, .065+.12*row, -.1+.2*k), spin(X, -pi/2), spin(Y, .03*(row-1)))
    for s in (-1, 1):
        # Webbing with a brass buckle.
        x = .28*s
        path = [(x, .0, .215), (x, .2, .222), (x, .36, .21), (x, .375, .16), (x, .378, 0), (x, .375, -.16), (x, .36, -.21), (x, .2, -.222), (x, .0, -.215)]
        first = []
        for i, p in enumerate(path):
            out = unit((0, p[1]-.19 if abs(p[2]) < .2 else 0, p[2] if abs(p[2]) > .15 else 0) if i not in (4,) else Y)
            first.append([m.point(add(p, (d, 0, 0), mul(out, h)), paint(SKY_DARK, q)) for d, h, q in ((-.042, 0, .7), (-.04, .012, .95), (-.02, .014, 1.08), (.02, .014, 1.08), (.04, .012, .95), (.042, 0, .7))])
        for low, high in zip(first, first[1:]):
            for j in range(5):
                m.faces += [(low[j], low[j+1], high[j+1]), (low[j], high[j+1], high[j])]
        m.plane((x, .2, .232))
        for dx, dy, w, h in ((-.045, 0, .014, .1), (.045, 0, .014, .1), (0, .045, .1, .014), (0, -.045, .1, .014), (0, 0, .014, .1)):
            m.block(dx, dy, w, h, 0, .014, BRASS, .004)
        m.plane()
    first = len(m.points)
    m.sweep([((0, .3, 0), .032, .8), ((.004, .6, 0), .03, 1), ((-.004, 1.04, 0), .028, 1.02), ((0, 1.06, 0), .016, 1.1)], OAK, 11, X)
    m.mark("upright", first, .5)
    part = Relief()

    def paper(t, v):
        x, y = (v-.5)*.58, (t-.5)*.42
        curl = .05*max(0, abs(v-.5)*2-.55)**2+.05*max(0, .25-t)*max(0, v-.6)*8
        return x, y+.006*sin(v*11), curl*3+.004*sin(t*9)
    ink = [(.22, .15, .72), (.36, .15, .86), (.5, .15, .8)]

    def written(t, v):
        for y, a, b in ink:
            if abs(t-y-.012*sin(v*60)) < .016 and a < v < b and sin(v*34) > -.86:
                return tone("6b4a3e")
        edge = min(t, 1-t, v, 1-v)
        return tone("f3e5c4", .9+.12*smooth(0, .1, edge)+.03*wander(8*v, 7*t))
    sheet(part, 70, 90, paper, written, False, back=.006)
    m2 = add((0, 0, 0), (0, .135, .012))
    ray(part, m2, Z, .05, .008, RED, 6, .018, .1, 0, None, .8, 5)
    ball(part, add(m2, (0, 0, .01)), (.013, .013, .009), "ecc04e", 10)
    put(m, part, (0, .83, .05), spin(Z, .1), spin(X, .1), spin(Y, -.4))
    save(m, "kit_bundle")


def perch_stake():
    m = Relief()
    first = len(m.points)

    def turned(p, a, i, tint):
        return p, mul(tint, 1+.05*sin(5*a+i))
    m.profile(O, [(-.08, .07, .55), (.0, .082, .8), (.12, .08, .92), (.3, .072, 1), (.6, .067, 1.02), (.78, .066, 1)], OAK, 18, deform=turned)
    m.mark("upright", first, .55)
    # A painted sleeve, chipped at both ends, between turned rings.
    def coat(t, v):
        a = tau*v
        r = .0765-.006*t+.0015*wander(5*v*6, 3*t)
        return r*cos(a), .3+.34*t, -r*sin(a)
    sheet(m, 34, 48, coat, lambda t, v: tone(SKY_DARK, .92+.1*wander(20*v, 3*t)) if min(t, 1-t) > .05+.045*wander(27*v, 1+int(t > .5)) else tone("b98552"))
    for y, r in ((.28, .088), (.66, .083), (.8, .082)):
        m.profile((0, y, 0), [(-.02, r*.9, .7), (-.012, r*1.05, 1), (.012, r*1.05, 1.1), (.02, r*.9, .95)], HONEY, 22)
    m.profile((0, .82, 0), [(0, .05, .8), (.02, .072, 1), (.05, .076, 1.08), (.08, .058, 1.12), (.095, .02, 1.15), (.098, .003, 1.15)], HONEY, 22)
    rock(m, (.1, .02, .05), (.085, .055, .075), 51)
    rock(m, (-.09, .02, .03), (.075, .05, .07), 52)
    grass(m, ((-.08, -.08), (.12, -.05), (.0, .13)), .18)
    save(m, "perch_stake")


def perch_rail():
    """A perch for a bird to call from, on two braces."""
    m = Relief()

    def limb(t, v):
        a = tau*v
        r = .062*(1+.12*sin(8*t+1)+.07*sin(3*a+5*t))*(1-.3*abs(2*t-1)**6)
        return (t-.5)*1.12, 1.05+.02*sin(5*t)+r*sin(a), -r*cos(a)
    first = len(m.points)
    sheet(m, 34, 28, limb, lambda t, v: tone("9a6b47", .86+.16*sin(9*tau*v+5*t)**2+.08*wander(8*t, 7*v)))
    m.mark("log_bark", first)
    for s in (-1, 1):
        # Cut ends, dished a little, with rings that follow the bark.
        def cut(t, v, s=s):
            rim, over = limb(.5+.5*s, v*s), limb(.5+.5*s, v*s+.5)
            return add(mul(rim, .5+.5*t), mul(over, .5-.5*t), (s*.006*(1-t*t), 0, 0))
        sheet(m, 16, 28, lambda t, v: cut(1-t, v), lambda t, v: tone("9a6b47" if t < .1 else "e3b27c", .97+.09*sin(26*t+.6*sin(tau*v))))
        beam(m, (.05*s, .72, 0), (.31*s, 1.02, 0), .05, .055, HONEY, 0, None)
        for k in range(4):
            lash(m, lambda v, k=k: out_from(limb(.5+(.268+.017*k)*s, v), limb(.5+(.268+.017*k)*s, v+.5), .007), .0105)
    tube(m, [(.3, 1.09, .01), (.38, 1.2, .02), (.4, 1.3, .0)], .02, "9a6b47", 9, .009)
    for p, a in (((.39, 1.26, .01), .4), ((.38, 1.2, .02), 2.8), ((.4, 1.3, 0), 1.6)):
        blade(m, p, add(p, (.11*cos(a), .05, .11*sin(a))), .036, LEAF[int(a) % 3], curl=.15, veins=4, rows=9, columns=6)
    moss(m, (-.2, 1.1, .0), .09, 8, .026)
    save(m, "perch_rail")


def lantern_light():
    """The lit panes of the tea lantern."""
    m = Relief()
    m.profile(O, [(-.15, .1, .85), (-.08, .108, 1), (.08, .108, 1.05), (.15, .1, .9)], "ffd98a", 8)
    save(m, "lantern_light")


if __name__ == "__main__":
    wanted = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    everything = [value for name, value in list(globals().items()) if callable(value) and getattr(value, "__module__", "") == "__main__"
                  and value.__code__.co_argcount == 0]
    for build in everything:
        if not wanted or build.__name__ in wanted:
            build()
