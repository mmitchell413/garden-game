"""Seashells."""
from math import cos, pi, sin, tau

from .core import X, Y, add, cross, mix, mul, paint, smooth, unit
from .shapes import thin_solid


def scallop(m, at, out, up, r, colors, chip=0.0, ribs=9, fine=8, spread=1.12):
    """A fan shell. "at" is its hinge, "out" the way it bulges and "chip" where a bit is missing."""
    out, up = unit(out), unit(up)
    side = cross(up, out)
    pale, band = paint(colors[0]), paint(colors[1])
    rows, columns = 11, ribs*fine+1
    grid = []
    for i in range(rows):
        k = .05+.95*i/(rows-1)
        row = []
        for j in range(columns):
            t = (j/(columns-1)*2-1)*spread
            rib = 2*abs(sin(ribs*pi*j/(columns-1)))**.7-1
            reach = r*k*(1+.028*rib*k*k)*(1-.1*abs(t)**2)
            if chip and k > .6:
                reach *= 1-.09*smooth(.12, .05, abs(t-chip))*smooth(.75, 1, k)
            dome = r*(.3*sin(min(k*1.12, 1)*pi*.86)*cos(t*.95)+.022*rib*k)
            row.append(add(at, mul(up, reach*cos(t)), mul(side, reach*sin(t)*1.04), mul(out, dome)))
        grid.append(row)

    def tint(i, j):
        k = i/(rows-1)
        rib = 2*abs(sin(ribs*pi*j/(columns-1)))**.7-1
        return mul(mix(pale, band, .75*max(0, sin(k*15))**2*smooth(.1, .5, k)+.25*(1-k)), .92+.09*rib+.08*k)
    thin_solid(m, grid, out, r*.05, tint, lambda i, j: mul(paint("fbeedd"), .84+.12*i/(rows-1)))
    # The two little ears at the hinge.
    for s in (-1, 1):
        m.sweep([(add(at, mul(side, .02*r*s), mul(out, .03*r)), .05*r, .85), (add(at, mul(side, .2*r*s), mul(up, .04*r), mul(out, .02*r)), .045*r, 1), (add(at, mul(side, .27*r*s), mul(up, .06*r)), .015*r, 1)], colors[0], 7, out)


def whelk(m, at, axis, r, colors, turns=3.2):
    """A turreted shell. "at" is the middle of its mouth end and its tip points along the axis."""
    axis = unit(axis)
    side = unit(cross(axis, X if abs(axis[0]) < .8 else Y))
    over = cross(side, axis)
    path = []
    count = round(turns*11)
    for i in range(count+1):
        t = i/count
        s = 1-t*.93
        a = t*turns*tau
        path.append((add(at, mul(axis, r*2.1*(1-s**1.15)), mul(side, r*.52*s*cos(a)), mul(over, r*.52*s*sin(a))), r*.52*s, .92+.13*sin(5*a)*.5+.1*t))
    m.sweep(path, colors[0], 11, axis, deform=lambda p, a, i, tint: (p, mix(tint, paint(colors[1]), .6*max(0, cos(a+.6))**3)))
