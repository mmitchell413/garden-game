"""Where things go: planes to work on, turns, circles and curves through points."""
from math import cos, sin, sqrt, tau

from .core import DOWN, O, X, Y, Z, add, cross, finer, mul, unit


def flat(m, height=0):
    """Work on a level surface, seen from above. Up on the plane is away from the viewer."""
    m.plane((0, height, 0), X, DOWN)


def side_on(m, x):
    """Work on an upright plane that faces +X. Across the plane is towards -Z."""
    m.plane((x, 0, 0), DOWN, Y)


def spin(axis, angle):
    """A turn about an axis, as a function on points."""
    k = unit(axis)
    c, s = cos(angle), sin(angle)

    def turn(p):
        along = sum(a*b for a, b in zip(k, p))
        return add(mul(p, c), mul(cross(k, p), s), mul(k, along*(1-c)))
    return turn


def put(m, part, at=O, *turns, size=1):
    """Set a finished part into a larger model. Turns go in the order they are given."""
    first = len(m.points)

    def move(p):
        for turn in turns:
            p = turn(p)
        return p
    for i, (p, color) in enumerate(zip(part.points, part.colors)):
        m.point(add(at, move(mul(p, size))), color)
        if i in part.regions:
            m.regions[first+i] = part.regions[i]
        if i in part.normals:
            m.normals[first+i] = move(part.normals[i])
    m.faces.extend(tuple(first+k for k in face) for face in part.faces)


def circle(center, axis, r, count, start=0):
    """Points on a circle around an axis."""
    axis = unit(axis)
    side = unit(cross(axis, X if abs(axis[0]) < .8 else Y))
    up = cross(side, axis)
    return [add(center, mul(side, r*cos(start+i*tau/count)), mul(up, r*sin(start+i*tau/count))) for i in range(count)]


def aim(axis, near=Y):
    """Two directions across an axis, so that side x over runs along it."""
    axis = unit(axis)
    side = unit(cross(near, axis)) if abs(sum(a*b for a, b in zip(axis, near))) < .97 else unit(cross(Z if abs(axis[2]) < .9 else X, axis))
    return side, cross(axis, side)


def turning(axis, r, a, near=Y):
    """The way from an axis to a point at "r" from it, at angle a."""
    side, over = aim(axis, near)
    return add(mul(side, r*cos(a)), mul(over, r*sin(a)))


def turning_in(side, over, r, a):
    """Like turning(), for the two directions that aim() gave."""
    return add(mul(side, r*cos(a)), mul(over, r*sin(a)))


def bend(points, steps=4):
    """A curve through all the points, so that a cord never has a corner."""
    out = []
    for i in range(len(points)-1):
        a, b, c, d = (points[max(0, min(len(points)-1, i+k))] for k in (-1, 0, 1, 2))
        for k in range(steps):
            t = k/steps
            out.append(tuple(.5*(2*q+(r-p)*t+(2*p-5*q+4*r-s)*t*t+(3*q-p-3*r+s)*t**3) for p, q, r, s in zip(a, b, c, d)))
    return out+[points[-1]]


def wander(*p):
    """A slow, smooth wobble from -1 to 1, for edges and colors that no hand would keep even."""
    a = sum(q*k for q, k in zip(p, (3.1, 4.7, 2.3)))
    return .5*sin(a)+.3*sin(2.3*a+1.7)+.2*sin(4.1*a+.6)


def finer_path(rows, steps=4):
    """A smooth curve through rows of (center, radius, shade)."""
    dense = finer([(*p, r, s) for p, r, s in rows], steps)
    return [((x, y, z), r, s) for x, y, z, r, s in dense]


def span(a, b, n=14):
    """n numbers from a to b, evenly spaced."""
    return [a+(b-a)*i/(n-1) for i in range(n)]


def disc(r):
    """The reach of a round table top at a depth, for planks()."""
    return lambda v: sqrt(max(r*r-v*v, 1e-5))


def sagging(a, b, drop, count):
    """Points of a line that hangs from a to b, "drop" low in its middle."""
    return [add(mul(a, 1-i/(count-1)), mul(b, i/(count-1)), (0, -drop*4*(i/(count-1))*(1-i/(count-1)), 0)) for i in range(count)]


def around(a, r=1.0, y=0.0):
    """A place on a circle. Angle 0 is in front, and it runs to the right."""
    return r*sin(a), y, r*cos(a)
