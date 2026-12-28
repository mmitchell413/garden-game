"""The honesty box the neighbors leave on their counters while they are away, and the message flag that
Wren's pupils fly beside the wind wheels, with its suns and moons.
Run with Blender --background --python tools/models/village.py, or plain python with bpy installed.
Follow with finish.py -- honesty_box signal_flag signal_sun signal_moon.
"""
import math
import sys
from pathlib import Path

import bpy  # noqa: F401, before mathutils

sys.path.insert(0, str(Path(__file__).resolve().parent))
from cottage import Relief
from decorations import beam, board, flat, hoop
from furniture import heart_mark, knob
from garden_kit import Z, paint
from market import CREAM, DARK, HONEY, OAK
from structures import BRASS, TEAL, collar, save

SLATE = "4a5560"


def honesty_box():
    """A coin box with a heart on it, and a little slate standing behind for a note. Faces +Z."""
    m = Relief()
    # The box: four planed sides with corner posts, on small feet.
    board(m, 0, .105, .36, .15, .105, .135, OAK, .2, r=.012)
    board(m, 0, .105, .36, .15, -.135, -.105, OAK, .5, r=.012)
    for s in (-1, 1):
        m.block(s*.165, .105, .03, .15, -.11, .11, HONEY, closed=True)
        for z in (-.12, .12):
            m.block(s*.17, .098, .042, .196, z-.021, z+.021, DARK, closed=True)
            collar(m, (s*.17, .17, z), .026, .016, BRASS, n=10)
    # A lid that overhangs, in three boards, with a brass plate round the slot.
    flat(m)
    board(m, 0, -.15, .4, .3, .186, .218, HONEY, .37, r=.03)
    m.plane()
    m.block(0, .222, .16, .012, -.032, .032, BRASS, closed=True)
    m.block(0, .2245, .115, .012, -.0085, .0085, "241b18", closed=True)
    for s in (-1, 1):
        m.block(s*.11, .2, .034, .046, -.158, -.144, BRASS, closed=True)
    heart_mark(m, 0, .098, .137, .04)
    knob(m, (0, .185, .158), .016)
    # The slate leans in a frame behind the box.
    base = .02
    for s in (-1, 1):
        beam(m, (s*.235, base, -.19), (s*.235, base+.5, -.246), .034, .026, DARK, .3+s*.1)
    beam(m, (-.262, base+.2, -.209), (.262, base+.2, -.209), .03, .026, OAK, .4, grain="board")
    beam(m, (-.262, base+.485, -.243), (.262, base+.485, -.243), .034, .028, OAK, .7, grain="board")
    first = len(m.points)
    m.block(0, base+.343, .45, .27, -.234, -.22, SLATE, closed=True)
    for i in range(first, len(m.points)):
        x, y, z = m.points[i]
        m.points[i] = (x, y, z-.11*(y-base-.343))
    for s in (-1, 1):
        beam(m, (s*.2, base, -.36), (s*.2, base+.42, -.25), .022, .02, DARK, .6)
    # A chalk stub on the ledge, and a blue ribbon tied to one corner.
    m.cord([(.1, base+.224, -.196), (.155, base+.224, -.194)], .008, CREAM, 8)
    hoop(m, [((-.235+.03*c, base+.485+.022*s, -.218), .008, 1) for c, s in ((1, 0), (.7, .8), (0, .5), (-.7, .8), (-1, 0), (-.7, -.8), (0, -.4), (.7, -.8))], TEAL, 6, Z)
    save(m, "honesty_box")


def signal_flag():
    """A long swallow-tailed pennant on a peg-legged pole, with a cream band for each of three marks.
    It hangs from a crossbar and faces +Z. The marks go at y 1.42, 1.13 and .84."""
    m = Relief()
    beam(m, (0, 0, 0), (0, 1.86, 0), .046, .046, OAK, .3, grain="board")
    knob(m, (0, 1.885, 0), .042)
    beam(m, (-.23, 1.66, .035), (.23, 1.66, .035), .026, .026, HONEY, .6, grain="board")
    for s in (-1, 1):
        knob(m, (s*.24, 1.66, .035), .02)
        m.cord([(s*.17, 1.675, .035), (s*.09, 1.75, .02), (0, 1.8, 0)], .006, CREAM, 8)
        beam(m, (s*.13, 0, .06*s), (0, .22, 0), .026, .024, DARK, .5+s*.2)
    # The cloth: stripes of blue and cream that belly out a little, thicker at the hem.
    rows, cols = 22, 6
    top, low = 1.65, .62

    def at(u, v, back):
        x = (u-.5)*(.4-.03*v)
        y = top+(low-top)*v
        if v == 1:
            y += .13*(1-abs(u-.5)*2)
        z = .05+.022*math.sin(v*5.2+u*1.6)+.012*math.sin(u*math.pi)-(.012 if back else 0)
        return (x, y, z)
    for r in range(rows):
        v0, v1 = r/rows, (r+1)/rows
        y = top+(low-top)*(v0+v1)/2
        band = any(abs(y-c) < .118 for c in (1.42, 1.13, .84))
        for c in range(cols):
            u0, u1 = c/cols, (c+1)/cols
            edge = c in (0, cols-1)
            tone = TEAL if edge or not band else CREAM
            for back, shade in ((0, tone), (1, TEAL)):
                a, b, d, e = (m.point(at(u, v, back), paint(shade, .97+.05*math.sin(v*9)))
                              for u, v in ((u0, v0), (u0, v1), (u1, v1), (u1, v0)))
                m.faces.extend([(a, e, b), (e, d, b)] if back else [(a, b, d), (a, d, e)])
    save(m, "signal_flag")


def signal_sun():
    """A felt sun with ten blunt rays, about .2 across, facing +Z."""
    m = Relief()
    for i in range(10):
        a = i*math.tau/10
        m.plane((0, 0, 0), (math.cos(a), math.sin(a), 0), (-math.sin(a), math.cos(a), 0))
        m.slab([(.05, -.019), (.1, -.01), (.1, .01), (.05, .019)], 0, .012, HONEY, .004, closed=True)
    m.plane()
    m.profile((0, 0, 0), [(0, .058, .8), (.01, .061, .95), (.018, .052, 1), (.024, .03, 1.04), (.0255, .006, 1.06)], "e2a33d", 24, axis=Z)
    save(m, "signal_sun")


def signal_moon():
    """A felt crescent, about .2 tall, facing +Z."""
    m = Relief()
    n = 26
    rings = []
    for i in range(n+1):
        a = math.radians(52+256*i/n)
        b = math.radians(74+212*i/n)
        ox, oy = .098*math.cos(a)+.012, .098*math.sin(a)
        ix, iy = .079*math.cos(b)+.05, .079*math.sin(b)
        rows = [(0, 0, .75), (0, .009, .9), (.25, .019, 1), (.5, .023, 1.05), (.75, .019, 1), (1, .009, .9), (1, 0, .75)]
        rings.append([m.point((ox+(ix-ox)*t, oy+(iy-oy)*t, z), paint("7f8fc0", shade)) for t, z, shade in rows])
    for a, b in zip(rings, rings[1:]):
        for k in range(1, len(a)):
            m.faces.extend([(a[k-1], b[k-1], b[k]), (a[k-1], b[k], a[k])])
    save(m, "signal_moon")


if __name__ == "__main__":
    honesty_box()
    signal_flag()
    signal_sun()
    signal_moon()
