"""Forms that belong to no one material."""
from math import atan2, cos, sin, sqrt, tau

from .core import O, X, Y, add, cross, finer, mul, paint, sub, tone, unit
from .marks import plainly
from .place import bend


def small_oval(m, at, radii, color, n=12):
    """An egg shape in few points, for beads and berries."""
    x,y,z = at
    a,b,c = radii
    def shape(p, angle, i, tint):
        return (p[0], p[1], z+(p[2]-z)*c/a), tint
    # Large ones get more sides, so that none shows its corners.
    big = max(radii) > .035
    m.profile((x,y,z),[(b*sin(t),a*cos(t),1+.14*sin(t))
                        for t in ((-1.52,-1.2,-.9,-.6,-.3,0,.3,.6,.9,1.2,1.52) if big else (-1.48,-.91,-.46,0,.46,.91,1.48))],
              color,max(n,20) if big else n,deform=shape)


def oval(m, at, radii, color, n=12):
    """An egg shape. "radii" are its half-widths along x, y and z."""
    # More latitude rings on cheeks, eyes and shells. Tiny toes stay inexpensive.
    if n < 14:
        return small_oval(m, at, radii, color, n)
    x,y,z = at
    a,b,c = radii
    def round_profile(p, angle, i, tint):
        return (p[0],p[1],z+(p[2]-z)*c/a),tint
    m.profile(at,[(b*sin(t),a*cos(t),.96+.12*sin(t))
                  for t in ((j/12-.5)*3.06 for j in range(13))],color,n,deform=round_profile)


def ball(m, at, radii, color, n=20):
    """0 is for berries, too small to need more sides."""
    oval(m, at, radii, color, n or 8)


def hoop(m, path, color, n=7, ref=Y):
    """A rope or rod that closes on itself without a seam. Rows are (centre, radius, shade).
    "ref" is roughly the axis it goes around."""
    rings = []
    for i, (p, r, shade) in enumerate(path):
        along = unit(sub(path[(i+1) % len(path)][0], path[i-1][0]))
        side = unit(cross(along, ref))
        up = cross(side, along)
        rings.append([m.point(add(p, mul(up, r*cos(k*tau/n)), mul(side, r*sin(k*tau/n))), paint(color, shade)) for k in range(n)])
    for i in range(len(rings)):
        m.strip(rings[i-1], rings[i])


def patch(m, rings, color, shades, out):
    """A round patch from its middle outwards. "out" is roughly the way it faces."""
    rows = [[m.point(p, paint(color, shade)) for p in ring] for ring, shade in zip(rings, shades)]
    faces = []
    for low, high in zip(rows, rows[1:]):
        for i in range(len(low)):
            faces += [(low[i-1], low[i], high[i]), (high[i], high[i-1], low[i-1])]
    faces += [(rows[0][0], rows[0][i], rows[0][i-1]) for i in range(2, len(rows[0]))]
    q = rings[-1][0]
    is_out = sum(u*v for u, v in zip(cross(sub(rings[-2][0], rings[-2][-1]), sub(q, rings[-2][-1])), out)) > 0
    m.faces.extend(faces if is_out else [face[::-1] for face in faces])


def collar(m, center, r, h, color, axis=Y, n=10):
    """A short band around a post or pipe, h long along its axis."""
    m.profile(center,[(-.5*h,r*.87,.64),(-.32*h,r,1),(.3*h,r,1.12),(.5*h,r*.91,.91)],
              color,n,axis=axis,ref=Y if abs(axis[0])>.9 else X)


def shaped(m, outline, back, front, color, bevel=.012, rise=0.0, both=True, shade=None):
    """A thick shape cut from a board, for outlines that reach around their middle such as a clover,
    a leaf or a heart. Its face can swell by "rise". "shade" gives a tint for a share from the middle to the rim
    and an angle. Works on the current plane."""
    if sum(a[0]*b[1]-b[0]*a[1] for a, b in zip(outline[-1:]+outline[:-1], outline)) < 0:
        outline = outline[::-1]
    n = len(outline)
    cx, cy = (sum(c)/n for c in zip(*outline))
    reach = sum(sqrt((x-cx)**2+(y-cy)**2) for x, y in outline)/n
    lip = bevel/reach
    deep = min(bevel, .45*(front-back))
    rows = [(back+rise*.0, .5, .74), (back, 1-lip, .74), (back+deep, 1, .84), (front-deep, 1, .97), (front-deep*.3, 1-lip*.35, 1.07), (front, 1-lip, 1.03)]
    rows += [(front+rise*(1-k**2.4), k*(1-lip), 1.0) for k in ((.94, .86, .76, .66, .55, .44, .33, .22, .11) if rise > .012 else (.86, .66, .44, .22))]
    if not both:
        rows = rows[1:]
    rings = []
    for z, k, s in rows:
        ring = []
        for x, y in outline:
            q = add(tone(color), O)
            if shade and z >= front-deep*.5:
                q = shade(k, atan2(y-cy, x-cx))
            ring.append(m.point(m.pos(cx+(x-cx)*k, cy+(y-cy)*k, z), mul(q, s)))
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        m.strip(a, b)
    q = shade(0, 0) if shade else tone(color)
    tip = m.point(m.pos(cx, cy, front+rise), q)
    for i in range(n):
        m.faces.append((rings[-1][i-1], rings[-1][i], tip))
    if both:
        base = m.point(m.pos(cx, cy, back), tone(color, .74))
        for i in range(n):
            m.faces.append((rings[0][i], rings[0][i-1], base))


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


def skin(m, rows, columns, point, color, out, wraps=True, back=None):
    """A sheet that surely faces the right way. "out" is a direction, or the middle of what it encloses as ("heart", point).
    "back" adds the other side this far behind, as for sheet(). Anything open, such as a vase, needs it."""
    first, start = len(m.faces), len(m.points)
    sheet(m, rows, columns, point, color, wraps)
    total = 0
    for f in m.faces[first:]:
        a, b, c = (m.points[k] for k in f)
        way = sub(mul(add(a, b, c), 1/3), out[1]) if out[0] == "heart" else out
        total += sum(u*v for u, v in zip(cross(sub(b, a), sub(c, a)), way))
    if back is not None:
        del m.faces[first:], m.points[start:], m.colors[start:]
        sheet(m, rows, columns, point, color, wraps, back if total >= 0 else -back)
    if total < 0:
        m.faces[first:] = [f[::-1] for f in m.faces[first:]]


def thin_solid(m, grid, out, thickness, front, back=None):
    """A thin solid from rows of points. "front" and "back" give the color at (row, column)."""
    back = back or front
    push = mul(unit(out), -thickness)
    fore = [[m.point(p, front(i, j)) for j, p in enumerate(row)] for i, row in enumerate(grid)]
    rear = [[m.point(add(p, push), back(i, j)) for j, p in enumerate(row)] for i, row in enumerate(grid)]
    rows, columns = len(grid), len(grid[0])
    a, b, c = grid[rows//2][columns//2], grid[rows//2][columns//2-1], grid[rows//2-1][columns//2]
    is_out = sum(u*v for u, v in zip(cross(sub(b, a), sub(c, a)), out)) > 0

    def quad(p, q, r, s, flip):
        faces = [(p, q, r), (r, s, p)]
        m.faces.extend(faces if flip else [face[::-1] for face in faces])
    for i in range(1, rows):
        for j in range(1, columns):
            quad(fore[i][j], fore[i][j-1], fore[i-1][j-1], fore[i-1][j], is_out)
            quad(rear[i][j], rear[i][j-1], rear[i-1][j-1], rear[i-1][j], not is_out)
    for i in range(1, rows):
        quad(fore[i][0], rear[i][0], rear[i-1][0], fore[i-1][0], is_out)
        quad(fore[i][-1], rear[i][-1], rear[i-1][-1], fore[i-1][-1], not is_out)
    for j in range(1, columns):
        quad(fore[0][j], fore[0][j-1], rear[0][j-1], rear[0][j], is_out)
        quad(fore[-1][j], fore[-1][j-1], rear[-1][j-1], rear[-1][j], not is_out)


def soft(m, at, rows, color, n=36, steps=3, axis=Y, **kw):
    """Something thrown on the wheel, with a smooth curve through its rows."""
    m.profile(at, finer(rows, steps), color, n, axis=axis, ref=X if abs(axis[0]) < .8 else Y, **kw)


def rod(m, points, r, color, n=8, ref=X, end=None, curve=True, shade=1.0):
    """A cord, wire or stem through some points. "end" is its radius at the far end."""
    first = len(m.points)
    path = bend(points) if curve and len(points) > 2 else points
    last = max(1, len(path)-1)
    e = r if end is None else end
    m.sweep([(p, r+(e-r)*i/last, shade*(.95+.05*(i % 2))) for i, p in enumerate(path)], color, n, ref)
    plainly(m, first)
