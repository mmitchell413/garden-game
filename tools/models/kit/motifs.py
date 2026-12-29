"""Motifs in low relief on the current plane, as carved or painted on furniture.

Each is about as big as a flower of radius "r". sewn() in cloth.py puts one on a cushion.
Use sides=24 for one that is wider than about .08, or its leaves show their corners."""
from math import atan2, cos, pi, sin, tau

from .core import X
from .marks import plainly
from .palette import SAGE
from .plants import flower, sprig
from .shapes import ball, shaped


def acorn_mark(m, x, y, z, r, color="d9a04e", sides=12):
    """An acorn with two leaves."""
    for s in (-1, 1):
        sprig(m, x+r*.75*s, y+r*.5, z, pi/2-.95*s, r*.62, r*.26, (SAGE, "93ad68")[s > 0], r*.2, sides=sides)
    sprig(m, x, y-r*.22, z+r*.05, -pi/2, r*.74, r*.46, color, r*.32, sides=sides)
    sprig(m, x, y+r*.28, z+r*.12, 0, r*.58, r*.27, "8d5c38", r*.34, sides=sides)
    m.cord([m.pos(x, y+r*.45, z+r*.2), m.pos(x+r*.1, y+r*.85, z+r*.2)], r*.09, "8d5c38", 6, X)


def apple_mark(m, x, y, z, r, color="c4483a", sides=12):
    """An apple with a leaf."""
    ball(m, m.pos(x, y-r*.1, z), (r*.72, r*.68, r*.34), color, 18)
    m.cord([m.pos(x, y+r*.4, z+r*.2), m.pos(x+r*.1, y+r*.85, z+r*.2)], r*.09, "7a4c30", 6, X)
    sprig(m, x+r*.42, y+r*.68, z+r*.12, .35, r*.42, r*.2, "6d8b50", r*.14, sides=sides)


def berry_mark(m, x, y, z, r, color="b9503c", sides=12):
    """Three berries with two leaves."""
    for s in (-1, 1):
        sprig(m, x+r*.7*s, y+r*.45, z, pi/2-1.1*s, r*.6, r*.25, (SAGE, "93ad68")[s > 0], r*.18, sides=sides)
    for a in (.52, 2.62, 4.71):
        ball(m, m.pos(x+r*.36*cos(a), y-r*.05+r*.36*sin(a), z+r*.08), (r*.35, r*.35, r*.28), color, 14)


def heart_mark(m, x, y, z, r, color="c4604a"):
    """A softly raised heart."""
    shaped(m, [(x+r*.95*sin(t)**3, y+r*(.82*cos(t)-.3*cos(2*t)-.12*cos(3*t))) for t in (i*tau/30 for i in range(30))], z-.004, z+r*.12, color, r*.12, r*.12, both=False)


def sun_mark(m, x, y, z, r, color="eeb644", sides=12):
    """A sun with twelve rays."""
    for i in range(12):
        a = i*tau/12
        long = r*(.3 if i % 2 else .22)
        sprig(m, x+(r*.95-long)*cos(a), y+(r*.95-long)*sin(a), z, a, long, r*.11, color, r*.12, sides=sides)
    ball(m, m.pos(x, y, z), (r*.46, r*.46, r*.2), "f2c45a", 22)


def wheat_mark(m, x, y, z, r, color="e0b04e", sides=12):
    """Three ears of wheat."""
    for turn in (-.5, 0, .5):
        way = (sin(turn), cos(turn))
        foot = (x, y-r)
        m.cord([m.pos(foot[0], foot[1], z+.002), m.pos(foot[0]+way[0]*r*1.2, foot[1]+way[1]*r*1.2, z+.002)], r*.05, "c49c58", 5, X)
        for k in range(4):
            q = r*(1.05+.24*k)
            for s in (-1, 1):
                sprig(m, foot[0]+way[0]*q+s*way[1]*r*.12, foot[1]+way[1]*q-s*way[0]*r*.12, z, pi/2-turn-.45*s, r*.19, r*.085, color, r*.09, sides=sides)


def fern_mark(m, x, y, z, long, side=1, sides=12):
    """A frond that runs to one side."""
    m.cord([m.pos(x, y, z+.002), m.pos(x+side*long*.5, y+long*.07, z+.002), m.pos(x+side*long, y, z+.002)], .003, "6d8b50", 5, X)
    for k in range(8):
        t = .1+.11*k
        q = long*.2*(1-t*.8)
        for s in (-1, 1):
            sprig(m, x+side*(long*t+q*.4), y+long*.28*t*(1-t)+s*q*.8, z, (.95*s if side > 0 else pi-.95*s), q, q*.36, ("a9c090", SAGE)[k % 2], .007, sides=sides)


def rose_mark(m, x, y, z, r, color="cf6f66", sides=12):
    """A full rose with three leaves."""
    for k in range(3):
        b = .6+k*2.2
        sprig(m, x+r*.95*cos(b), y+r*.95*sin(b), z-.003, b, r*.6, r*.27, ("7d9a5a", "93ad68", "6d8b50")[k], r*.14, sides=sides)
    for ring, (q, count, size) in enumerate(((.5, 6, .45), (.24, 4, .33))):
        for k in range(count):
            b = k*tau/count+ring*.5
            sprig(m, x+r*q*cos(b), y+r*q*sin(b), z+r*.1*(ring+.6), b+pi/2, r*size, r*size*.7, color, r*.2, sides=sides)
    sprig(m, x, y, z+r*.34, 0, r*.2, r*.2, "b9504a", r*.13, sides=sides)


def vine(m, points, z_out, leaf=.03, colors=("7d9a5a", "93ad68", "6d8b50"), blooms=(), sides=12):
    """A painted vine in low relief on the current plane, with leaves by turns and flowers at some points."""
    first = len(m.points)
    m.cord([m.pos(x, y, z_out+.002) for x, y in points], .0045, colors[2], 6, m.n)
    for i in range(1, len(points)-1):
        (x0, y0), (x1, y1) = points[i-1], points[i+1]
        a = atan2(y1-y0, x1-x0)
        s = (-1)**i
        x, y = points[i]
        b = a+s*.9
        sprig(m, x+leaf*.8*cos(b), y+leaf*.8*sin(b), z_out, b, leaf, leaf*.42, colors[i % 2], .009, sides=sides)
    for x, y, r, c in blooms:
        if callable(c):
            c(m, x, y, z_out+.002, r)
        else:
            flower(m, x, y, z_out+.004, r, c, sides=sides)
    plainly(m, first)
