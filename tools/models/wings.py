"""Butterfly wings as thin sheets with sharp marks. fauna_insects.py and the bugs use it.

A wing is a fan of rays from its root to its outline, so what runs along its edge stays even. Its
paint gets a Place on it.
"""
from critter import Vector, blend, cos, pi, sin, sqrt, tau
from kit.core import smooth, tone

INK, CREAM = "35303a", "f3ead6"

# Outlines from the front of the root round to the back of it, as [out, back].
FORE = ((.004, -.012), (.060, -.052), (.118, -.090), (.160, -.114), (.182, -.112), (.184, -.090), (.172, -.050), (.162, -.012), (.150, .018), (.100, .020), (.050, .014), (.004, .008))
HIND = ((.004, -.004), (.060, -.014), (.110, -.004), (.140, .026), (.146, .062), (.130, .096), (.098, .118), (.062, .120), (.036, .100), (.018, .060), (.004, .014))
FORE_MOTH = ((.004, -.012), (.060, -.046), (.120, -.078), (.168, -.098), (.186, -.090), (.180, -.062), (.166, -.022), (.150, .020), (.128, .040), (.080, .034), (.036, .020), (.004, .010))
HIND_MOTH = ((.004, .000), (.050, -.004), (.096, .008), (.128, .036), (.134, .066), (.118, .094), (.086, .110), (.054, .106), (.030, .082), (.014, .048), (.004, .016))


def through(points, count):
    """A smooth line through the points, in even steps."""
    fine = []
    for i in range(len(points) - 1):
        a, b, c, d = (points[min(len(points) - 1, max(0, i + k))] for k in (-1, 0, 1, 2))
        for k in range(16):
            t = k / 16
            fine.append(tuple(.5 * (2 * q + (r - p) * t + (2 * p - 5 * q + 4 * r - s) * t * t + (3 * q - p - 3 * r + s) * t ** 3) for p, q, r, s in zip(a, b, c, d)))
    fine.append(points[-1])
    far = [0.0]
    for a, b in zip(fine, fine[1:]):
        far.append(far[-1] + sqrt(sum((u - v) ** 2 for u, v in zip(a, b))))
    out, k = [], 0
    for i in range(count):
        want = far[-1] * i / (count - 1)
        while k < len(far) - 2 and far[k + 1] < want:
            k += 1
        t = (want - far[k]) / max(1e-9, far[k + 1] - far[k])
        out.append(tuple(u + (v - u) * t for u, v in zip(fine[k], fine[k + 1])))
    return out


class Place:
    """"x" out and "z" back in the size of a common wing, "s" from 0 at the front of the root round
    the edge to 1 at the back of it, "f" from the root to the edge, and "d" how far from the edge."""
    def __init__(self, x, z, s, f, d):
        self.x, self.z, self.s, self.f, self.d = x, z, s, f, d


# --- Marks on a wing ------------------------------------------------------------------------------

def disc(q, x, z, r, tall=None, turn=0.0, soft=.14):
    dx, dz = q.x - x, q.z - z
    if turn:
        dx, dz = dx * cos(turn) + dz * sin(turn), dz * cos(turn) - dx * sin(turn)
    return 1 - smooth(1 - soft, 1 + soft, sqrt((dx / r) ** 2 + (dz / (tall or r)) ** 2))


def rings(c, q, x, z, r, colors):
    """An eyespot, from its outer ring inward."""
    for share, color in colors:
        c = blend(c, color, disc(q, x, z, r * share, soft=.10))
    return c


def rim(q, wide, first=.0, last=1.0, ease=.03, wavy=0.0, count=9):
    """A border along the part of the edge between "first" and "last"."""
    w = wide * (1 + wavy * sin(q.s * tau * count))
    return smooth(w * 1.12, w * .88, q.d) * smooth(first - ease, first + ease, q.s) * smooth(last + ease, last - ease, q.s)


def veins(c, q, color, much=.5, count=11, wide=.030):
    """Fine lines that spread from the root."""
    k = abs(((q.s * count) % 1) - .5)
    return blend(c, color, much * smooth(.5 - wide * 2 / max(.25, q.f), .5 - wide * .4 / max(.25, q.f), k) * smooth(.10, .3, q.f) * smooth(.001, .004, q.d))


def row(q, depth, r, first, last, count, tall=1.0):
    """Round spots in a row along the edge."""
    k = (q.s - first) / (last - first) * count
    if not 0 <= k < count:
        return 0
    along = (k % 1 - .5) * (last - first) / count * .46
    return 1 - smooth(.85, 1.15, sqrt((along / r) ** 2 + ((q.d - depth) / (r * tall)) ** 2))


def sheet(m, bone, k, outline, top, under, *, at=(0, 0, 0), s=1, order=0, bow=.016, across=54, along=20):
    """Adds one wing with its root near "at". "top" and "under" paint it from above and below, "s" is
    -1 for the left side, and "order" puts it under the wings with a smaller one."""
    edge = through(outline, across)
    root = Vector((edge[0][0] + edge[-1][0], 0, edge[0][1] + edge[-1][1])) / 2
    reach = [Vector((x, 0, z)) - root for x, z in edge]
    for face, coat in ((1, top), (-1, under)):
        def paint(p, n, own, coat=coat):
            long = (Vector((p.x / k, 0, p.z / k)) - root).length
            f = min(1, own["f"])
            return coat(Place(p.x / k, p.z / k, own["s"], f, long * (1 - f) / max(f, .02) * .92))
        points, bound, faces = [], [], []
        for i in range(along + 1):
            f = max(.02, (i / along) ** .85)
            for j in range(across):
                p = root + reach[j] * f
                # The hind wing lies clear of the fore wing where they overlap.
                lift = bow * sin(pi * .62 * f) - .0034 * order + face * .0011 * (1 - f) + (0 if face > 0 else -.0002)
                points.append(Vector((p.x, lift, p.z)) * k)
                bound.append({"core": 1, "s": j / (across - 1), "f": f})
                if i and j:
                    a, b, c, d = (i - 1) * across + j - 1, (i - 1) * across + j, i * across + j - 1, i * across + j
                    faces += [(a, b, c), (b, d, c)] if face < 0 else [(a, c, b), (b, c, d)]
        ways = [Vector() for _ in points]
        for a, b, c in faces:
            n = (points[b] - points[a]).cross(points[c] - points[a])
            for v in (a, b, c):
                ways[v] += n
        if sum(n.y for n in ways) * face < 0:
            faces, ways = [(a, c, b) for a, b, c in faces], [-n for n in ways]
        ways = [n.normalized() for n in ways]
        paints = [tone(paint(p, n, own)) for p, n, own in zip(points, ways, bound)]
        light = [1.0] * len(points)
        for _ in range(2):
            faces = m._refine(points, ways, bound, light, paints, faces, paint, .11)
        base = len(m.rows["POSITION"])
        for p, n, c in zip(points, ways, paints):
            # Light shines through from above, so the underside is never quite in shade.
            n = n if face > 0 else (n * .6 + Vector((.8, 0, 0))).normalized()
            m.point(Vector(at) + Vector((p.x * s, p.y, p.z)), tone(c, 1.0 if face > 0 else 1.10), {bone: 1}, Vector((n.x * s, n.y, n.z)))
        m.faces += [tuple(v + base for v in (f if s > 0 else f[::-1])) for f in faces]
