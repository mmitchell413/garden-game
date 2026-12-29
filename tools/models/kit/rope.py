"""Rope, cord and willow weaving."""
from math import cos, pi, sin, sqrt, tau

from .core import X, Y, Z, add, cross, mul, paint, sub, tone, unit
from .marks import plainly
from .palette import ROPE
from .place import turning
from .shapes import hoop, sheet


def rope(m, loop, z, r=.024, color=ROPE):
    """A twisted rope that closes around a bundle. The loop runs in a plane across Z."""
    path = []
    for i in range(len(loop)):
        a, b, c, d = (loop[(i+k) % len(loop)] for k in (-1, 0, 1, 2))
        for k in range(5):
            t = k/5
            path.append(tuple(.5*(2*b[j]+(c[j]-a[j])*t+(2*a[j]-5*b[j]+4*c[j]-d[j])*t*t+(3*b[j]-a[j]-3*c[j]+d[j])*t**3) for j in (0, 1)))
    turns = max(1, round(len(path)*1.1/tau))
    rings = []
    for i, (x, y) in enumerate(path):
        a, b = path[i-1], path[(i+1) % len(path)]
        far = ((b[0]-a[0])**2+(b[1]-a[1])**2)**.5 or 1
        u, v = (b[1]-a[1])/far, (a[0]-b[0])/far
        ring = []
        for j in range(12):
            t = j*tau/12
            strand = cos(2*t-i*turns*tau/len(path))
            k = r*(1+.16*strand)
            ring.append(m.point((x-u*k*cos(t), y-v*k*cos(t), z+k*sin(t)), paint(color, .91+.13*strand)))
        rings.append(ring)
    for i in range(len(rings)):
        m.strip(rings[i-1], rings[i])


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


def twist(m, points, r, color=ROPE, turns=40, n=6):
    """A rope of two strands. "turns" is how many to a unit of length, "points" a line without sharp corners."""
    lengths = [0]
    for a, b in zip(points, points[1:]):
        lengths.append(lengths[-1]+sqrt(sum(k*k for k in sub(b, a))))
    count = max(4, round(lengths[-1]*turns*4))
    dense = []
    j = 0
    for i in range(count+1):
        at = lengths[-1]*i/count
        while j < len(points)-2 and lengths[j+1] < at:
            j += 1
        k = (at-lengths[j])/max(1e-9, lengths[j+1]-lengths[j])
        dense.append(add(mul(points[j], 1-k), mul(points[j+1], k)))
    way = unit(sub(points[-1], points[0]))
    ref = X if abs(way[0]) < .8 else Z
    for strand in (0, pi):
        path = []
        for i, p in enumerate(dense):
            along = unit(sub(dense[min(i+1, count)], dense[max(i-1, 0)]))
            side = unit(cross(along, ref))
            up = cross(side, along)
            a = i*pi/2+strand
            path.append((add(p, mul(side, r*.5*cos(a)), mul(up, r*.5*sin(a))), r*.62, .97+.06*cos(a)))
        m.sweep(path, color, n, ref)


def wound(m, at, axis, r, thick, count, color=ROPE, n=18):
    """Some turns of cord around a rod."""
    axis = unit(axis)
    side = unit(cross(axis, X if abs(axis[0]) < .8 else Y))
    up = cross(side, axis)
    for k in range(count):
        c = add(at, mul(axis, (k-(count-1)/2)*thick*1.8))
        hoop(m, [(add(c, mul(side, r*cos(b)), mul(up, r*sin(b)), mul(axis, .3*thick*sin(b+k))), thick, .92+.1*(k % 2)) for b in (i*tau/n for i in range(n))], color, 6, axis)


def bind(m, at, axis, r, turns=3.5, thick=.004, color=ROPE, tail=True, seed=0.0):
    """Cord wound around something, with a short end that sticks out."""
    first = len(m.points)
    axis = unit(axis)
    count = max(12, round(turns*7))
    path = []
    for i in range(count+1):
        a = i/count*turns*tau+seed
        path.append((add(at, turning(axis, r+thick*.6, a), mul(axis, (i/count-.5)*turns*thick*1.75)), thick*(1+.08*(-1)**i), .96+.09*(i % 2)))
    if tail:
        out = unit(sub(path[-1][0], add(at, mul(axis, .5*turns*thick*1.75))))
        path.append((add(path[-1][0], mul(out, thick*2.6), (0, -thick*2, 0)), thick*.9, 1))
        path.append((add(path[-1][0], mul(out, thick*1.6), (0, -thick*4, 0)), thick*.8, 1.05))
    m.sweep(path, color, 6, axis)
    plainly(m, first)


def cord(m, points, r, color=ROPE, seed=0.0, n=6):
    """A twisted cord."""
    first = len(m.points)
    m.sweep([(p, r*(1+.07*(-1)**i), .95+.1*(i % 2)) for i, p in enumerate(points)], color, n, X if abs(unit(sub(points[-1], points[0]))[0]) < .8 else Z)
    plainly(m, first)


def plait(m, points, r, colors, faces=Z, strands=3, tight=5.5):
    """Three strands braided along a path."""
    dense = []
    for (a, b) in zip(points, points[1:]):
        dense += [add(mul(a, 1-k/8), mul(b, k/8)) for k in range(8)]
    dense.append(points[-1])
    for strand in range(strands):
        path = []
        gone = 0
        for i, p in enumerate(dense):
            along = unit(sub(dense[min(i+1, len(dense)-1)], dense[max(i-1, 0)]))
            if i:
                gone += sqrt(sum(v*v for v in sub(p, dense[i-1])))
            wide = unit(cross(along, faces))
            t = gone/r/tight*tau+strand*tau/strands
            path.append((add(p, mul(wide, r*1.05*sin(t)), mul(faces, r*.5*sin(2*t))), r*.68, .98+.1*sin(2*t)))
        m.sweep(path, colors[strand % len(colors)], 7, faces)


def weaver(m, points, r, color, phase=0, wave=.012, n=7, way=None, closed=False):
    """One willow rod that goes over and under the ribs. "way" is where over is at each point.

    A closed one goes all around, and needs an even number of points."""
    path = []
    count = len(points)
    for i, p in enumerate(points):
        over = way(p) if way else Y
        side = (-1)**(i+phase)
        path.append((add(p, mul(over, wave*side)), r, .99+.07*side))
        if i == count-1 and not closed:
            break
        # Between two ribs the rod passes the middle, on a curve through its neighbors.
        a, b, c = (points[i-1], points[(i+1) % count], points[(i+2) % count]) if closed else (points[max(i-1, 0)], points[i+1], points[min(i+2, count-1)])
        path.append((tuple((9*(u+v)-s-t)/16 for s, u, v, t in zip(a, p, b, c)), r, .96))
    if closed:
        hoop(m, path, color, n)
    else:
        m.sweep(path, color, n, Y if not way else X)
