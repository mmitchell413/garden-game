"""The honesty box the neighbors leave on their counters while they are away, and the message flag that
Wren's pupils fly beside the wind wheels, with its suns and moons. Then what comes out for the festival
evenings: a round table under a long cloth, a paper lantern that floats, and an apple tree in a tub.
Run with Blender --background --python tools/models/village.py, or plain python with bpy installed.
Follow with finish.py -- honesty_box signal_flag signal_sun signal_moon festival_table paper_lantern wassail_tree.
"""
import math
import sys
from pathlib import Path

import bpy  # noqa: F401, before mathutils

sys.path.insert(0, str(Path(__file__).resolve().parent))
from cottage import Relief
from decorations import ball, beam, board, flat, hoop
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


def festival_table():
    """A round table under a cream cloth that falls in folds nearly to the grass. Goes over the stump
    in the middle of the market green. Its top is at .66."""
    m = Relief()
    n = 96
    rows = []
    # Out across the top, over the edge and down, wider and more wavy towards the hem.
    for r, y, wave, tone in ((.0, .664, 0, "fbf0d8"), (.3, .664, 0, "fbf0d8"), (.62, .663, 0, "fbf0d8"), (.66, .663, 0, "e9c98e"), (.72, .663, 0, "e9c98e"), (.76, .662, 0, "fbf0d8"),
                             (1.0, .66, 0, "fbf0d8"), (1.045, .648, .1, "fbf0d8"), (1.066, .61, .25, "f8ebd0"), (1.085, .52, .5, "f6e8cc"), (1.1, .4, .75, "f4e5c8"),
                             (1.115, .28, .95, "f2e2c4"), (1.12, .255, 1, "e2bd7f"), (1.128, .19, 1.05, "e2bd7f"), (1.13, .165, 1.05, "f4e5c8"), (1.12, .16, 1.05, "cbb791"), (1.09, .19, 1, "b9a47f")):
        ring = []
        for i in range(n):
            a = i*math.tau/n
            fold = math.sin(a*12)+.45*math.sin(a*19+1.3)
            reach = r+wave*.045*fold
            drop = y-(.018*wave*math.sin(a*12+.8) if y < .5 else 0)
            ring.append(m.point((reach*math.cos(a), drop, -reach*math.sin(a)), paint(tone, 1+.09*wave*fold/1.45)))
        rows.append(ring)
    for a, b in zip(rows, rows[1:]):
        m.strip(b, a)
    # Four legs show under the hem.
    for i in range(4):
        a = (i+.5)*math.tau/4
        beam(m, (.8*math.cos(a), 0, .8*math.sin(a)), (.78*math.cos(a), .6, .78*math.sin(a)), .075, .075, DARK, .2*i)
    save(m, "festival_table")


def paper_lantern():
    """A little raft of round logs with a square paper lantern on it. The paper is a part of its own,
    to glow. It floats at y 0."""
    m = Relief()
    for k in range(5):
        x = (k-2)*.078
        half = (.17, .2, .215, .2, .17)[k]
        m.sweep([((x, .018, z), r, s) for z, r, s in ((-half, .03, .7), (-half+.012, .039, .95), (0, .041, 1), (half-.012, .039, .95), (half, .03, .7))], (OAK, HONEY)[k % 2], 12)
    for z in (-.12, .12):
        m.cord([(-.19, .05, z), (-.08, .066, z), (.08, .066, z), (.19, .05, z)], .009, CREAM, 8)
    for sx in (-1, 1):
        for sz in (-1, 1):
            beam(m, (sx*.105, .05, sz*.105), (sx*.115, .37, sz*.115), .017, .017, DARK, .4)
    for y, r in ((.075, .108), (.352, .116)):
        for a, b in (((-r, y, -r), (r, y, -r)), ((r, y, -r), (r, y, r)), ((r, y, r), (-r, y, r)), ((-r, y, r), (-r, y, -r))):
            beam(m, a, b, .015, .015, DARK, .7, face=(0, 1, 0))
    # A handle with a blossom tied to it.
    m.cord([(-.115, .365, 0), (-.08, .44, 0), (0, .47, 0), (.08, .44, 0), (.115, .365, 0)], .007, HONEY, 8)
    for i in range(5):
        a = i*math.tau/5
        ball(m, (.02*math.cos(a), .478, .02*math.sin(a)), (.016, .009, .016), "f0a9a6", 10)
    ball(m, (0, .485, 0), (.01, .009, .01), "f4c95d", 10)
    save(m, "paper_lantern")
    m = Relief()
    rows = []
    for y, r in ((.08, .098), (.12, .106), (.21, .111), (.3, .11), (.345, .106)):
        ring = []
        for i in range(32):
            a = i*math.tau/32
            c, s = math.cos(a), math.sin(a)
            k = r/max(abs(c), abs(s))*(1-.03*math.sin(4*a+math.pi/2))
            ring.append(m.point((k*c, y, -k*s), paint("ffe2a6", .92+.5*(y-.08))))
        rows.append(ring)
    for a, b in zip(rows, rows[1:]):
        m.strip(a, b)
    save(m, "paper_lantern_pane")


# Where lanterns hang in the apple tree, below the ends of its boughs. FestivalView has the same list.
BOUGHS = ((.0, 1.02, .78), (.75, 1.3, .86), (1.5, 1.08, .74), (2.35, 1.42, .8), (3.05, 1.0, .82), (3.8, 1.34, .76), (4.6, 1.12, .84), (5.45, 1.46, .72))


def wassail_tree():
    """An old apple tree in a tub, bare but for its last red apples, for the winter song. The tub is wide
    enough to stand on the stump of the market green."""
    m = Relief()
    n = 14
    for i in range(n):
        a = i*math.tau/n
        c, s = math.cos(a), math.sin(a)
        m.plane((0, 0, 0), (-s, 0, c), (0, 1, 0))
        m.slab([(-.083, 0), (.083, 0), (.096, .4), (-.096, .4)], .335, .385+.006*(i % 2), (OAK, HONEY, "a9743f")[i % 3], .012, closed=True)
    m.plane()
    for y, r in ((.09, .4), (.31, .425)):
        hoop(m, [((r*math.cos(i*math.tau/36), y, r*math.sin(i*math.tau/36)), .014, 1) for i in range(36)], "6b6f73", 7)
    m.profile((0, .33, 0), [(0, .37, .7), (.03, .34, .9), (.055, .2, 1), (.06, .02, 1)], "5a4030", 28)
    bark = "6d5442"
    m.sweep([((0, .36, 0), .1, .8), ((.015, .5, .01), .078, .95), ((-.02, .8, .02), .066, 1), ((.03, 1.1, -.01), .056, 1), ((0, 1.45, .02), .042, 1.02), ((.04, 1.8, 0), .026, 1.05), ((.02, 2.02, .03), .01, 1.08)], bark, 16)
    for k, (a, y, reach) in enumerate(BOUGHS):
        c, s = math.cos(a), math.sin(a)
        start = (0, y-.22, 0)
        way = [(start, .036, .95), ((reach*.35*c, y-.02, reach*.35*s), .029, 1), ((reach*.7*c, y+.13, reach*.7*s), .02, 1.03), ((reach*c, y+.16, reach*s), .012, 1.06), ((reach*1.16*c, y+.24, reach*1.16*s), .005, 1.1)]
        m.sweep(way, bark, 12)
        for j, share in enumerate((.5, .82)):
            t = a+(.75 if (j+k) % 2 else -.75)
            p = (reach*share*c, y+(.06 if j == 0 else .145), reach*share*s)
            q = (p[0]+.24*math.cos(t), p[1]+.2, p[2]+.24*math.sin(t))
            m.sweep([(p, .014, 1), (((p[0]+q[0])/2, (p[1]+q[1])/2+.03, (p[2]+q[2])/2), .01, 1.04), (q, .004, 1.1)], bark, 10)
            # An apple on most twigs, and here and there a leaf that has not let go.
            if (k*2+j) % 5 != 4:
                at = (p[0]+.13*math.cos(t), p[1]+.03, p[2]+.13*math.sin(t))
                m.cord([(at[0], at[1]+.1, at[2]), (at[0], at[1]+.045, at[2])], .004, DARK, 6)
                ball(m, at, (.05, .047, .05), ("c43d2f", "d2573a", "b8322c")[(k+j) % 3], 18)
            else:
                ball(m, (q[0], q[1]-.03, q[2]), (.035, .012, .022), "c08a3e", 12)
    # A red ribbon round the trunk.
    hoop(m, [((.074*math.cos(i*math.tau/20), .7, .02+.074*math.sin(i*math.tau/20)), .014, 1) for i in range(20)], "b8392f", 8)
    for sx in (-1, 1):
        hoop(m, [((sx*(.045+.045*math.cos(t)), .705+.03*math.sin(t), .1), .009, 1) for t in (i*math.tau/12 for i in range(12))], "c9473a", 7, Z)
        m.cord([(0, .7, .1), (sx*.03, .62, .11), (sx*.05, .55, .1)], .009, "b8392f", 7)
    save(m, "wassail_tree")


if __name__ == "__main__":
    parts = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else [
        "honesty_box", "signal_flag", "signal_sun", "signal_moon", "festival_table", "paper_lantern", "wassail_tree"]
    for part in parts:
        globals()[part]()
