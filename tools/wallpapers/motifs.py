"""The plants, animals and shells on the wallpapers, as SVG with y pointing down.

Each function returns the markup of one motif around (0, 0). 1,000 units are one unit of the
game. Shapes get a darker side and a few crisp marks here; finish() in make_wallpapers.py adds
the edge light, the shadow and the paper.
"""
import itertools
import math
import random

PLUM = "#5b4a68"
_ids = itertools.count()


def rgb(color):
    return [int(color[i:i + 2], 16) for i in (1, 3, 5)]


def mix(a, b, share):
    return "#" + "".join("%02x" % round(x + (y - x) * share) for x, y in zip(rgb(a), rgb(b)))


def dark(color, share=0.24):
    return mix(color, PLUM, share)


def light(color, share=0.3):
    return mix(color, "#fff1cf", share)


def path(d, fill="none", stroke=None, width=0.0, extra=""):
    line = f' stroke="{stroke}" stroke-width="{width:.1f}" stroke-linecap="round" stroke-linejoin="round"' if stroke else ""
    return f'<path d="{d}" fill="{fill}"{line} {extra}/>'


def oval(x, y, rx, ry, fill, turn=0.0, extra=""):
    return f'<ellipse cx="{x:.1f}" cy="{y:.1f}" rx="{rx:.1f}" ry="{ry:.1f}" fill="{fill}" transform="rotate({turn:.1f} {x:.1f} {y:.1f})" {extra}/>'


def put(what, x=0.0, y=0.0, turn=0.0, size=1.0, flip=False):
    return f'<g transform="translate({x:.1f} {y:.1f}) rotate({turn:.1f}) scale({-size if flip else size:.3f} {size:.3f})">{what}</g>'


def within(d, inner):
    """Keeps "inner" inside the outline d."""
    name = f"c{next(_ids)}"
    return f'<clipPath id="{name}"><path d="{d}"/></clipPath><g clip-path="url(#{name})">{inner}</g>'


def smooth(points, closed=True):
    """A soft outline through these points."""
    n = len(points)
    at = (lambda i: points[i % n]) if closed else (lambda i: points[max(0, min(n - 1, i))])
    d = f"M{points[0][0]:.1f} {points[0][1]:.1f}"
    for i in range(n if closed else n - 1):
        a, b, c, e = at(i - 1), at(i), at(i + 1), at(i + 2)
        d += " C" + " ".join(f"{v:.1f}" for v in (
            b[0] + (c[0] - a[0]) / 6, b[1] + (c[1] - a[1]) / 6,
            c[0] - (e[0] - b[0]) / 6, c[1] - (e[1] - b[1]) / 6, c[0], c[1]))
    return d + ("Z" if closed else "")


def polar(angle, reach):
    a = math.radians(angle)
    return math.cos(a) * reach, math.sin(a) * reach


# --- Leaves -------------------------------------------------------------------

def leaf(long, wide, color, veins=4, teeth=0, bend=0.0):
    """A leaf from its stalk at (0, 0) to its tip at (long, 0)."""
    def side(sign):
        out = []
        steps = max(10, teeth * 2)
        for i in range(steps + 1):
            t = i / steps
            w = wide / 2 * math.sin(math.pi * t ** 0.78) ** 0.85
            if teeth and 0 < i < steps:
                w *= 1.1 if i % 2 else 0.9
            out.append((long * t, sign * w + bend * math.sin(math.pi * t)))
        return out
    top, low = side(-1), side(1)
    outline = smooth(top + low[-2:0:-1])
    mid = smooth([(long * t, bend * math.sin(math.pi * t)) for t in (0, .25, .5, .75, .97)], False)
    shade = smooth([(long * t, bend * math.sin(math.pi * t)) for t in (0, .25, .5, .75, 1)] + [(long * 1.05, wide), (0, wide)])
    marks = path(shade, dark(color, .2))
    for i in range(veins):
        t = 0.17 + 0.62 * i / max(1, veins - 1)
        y = bend * math.sin(math.pi * t)
        reach = wide * .43 * math.sin(math.pi * min(1, t + .1) ** 0.78)
        for sign in (-1, 1):
            marks += path(f"M{long * t:.1f} {y:.1f} q{long * .07:.1f} {sign * reach * .35:.1f} {long * .15:.1f} {sign * reach:.1f}",
                          stroke=light(color, .3 if sign < 0 else .16), width=max(1.6, wide * .024))
    return path(outline, color) + within(outline, marks) + path(mid, stroke=light(color, .46), width=max(2.2, wide * .045))


def sprig(rng, long, color, pairs=4, size=60, stem=None, bend=30, teeth=0):
    """A stem with leaves in pairs, from (0, 0) along x."""
    at = lambda t: (long * t, bend * math.sin(math.pi * t))
    out = path(smooth([at(t / 4) for t in range(5)], False), stroke=stem or dark(color, .3), width=size * .1)
    for i in range(pairs):
        t = .15 + .75 * i / pairs
        for sign in (-1, 1):
            x, y = at(t + (.04 if sign > 0 else 0))
            s = size * (1 - .35 * t) * rng.uniform(.9, 1.1)
            out += put(leaf(s, s * .5, mix(color, light(color), rng.uniform(0, .4)), 3, teeth), x, y, sign * rng.uniform(42, 58))
    x, y = at(1)
    return out + put(leaf(size * .8, size * .4, light(color, .2), 3, teeth), x, y, -math.degrees(math.atan2(bend * math.pi, long)))


def fern(long, color, pairs=17, curl=0.0, wide=.36):
    """A frond along x. Each leaflet is a small toothed blade, and they shrink to a fine point."""
    out, points = "", []
    x = y = 0.0
    way = 0.0
    step = long / 40
    for i in range(41):
        points.append((x, y, way))
        x += math.cos(math.radians(way)) * step
        y += math.sin(math.radians(way)) * step
        way += curl / 40
    for i in range(pairs):
        t = .09 + .89 * i / pairs
        px, py, turn = points[round(t * 40)]
        share = .62 + .38 * math.sin(math.pi / 2 * t / .32) if t < .32 else (1 - (t - .32) / .7) ** .92
        s = long * wide * share
        for sign in (-1, 1):
            tint = color if sign < 0 else dark(color, .13)
            out += put(leaf(s, min(long / pairs * 1.14, s * .42), tint, 0, 5), px, py, turn + sign * (68 - 26 * t))
    spine = smooth([(p[0], p[1]) for p in points[::5]], False)
    return path(spine, stroke=dark(color, .3), width=long * .015) + out + path(spine, stroke=light(color, .35), width=long * .008)


def fiddlehead(tall, color):
    """A young fern, still rolled up. The stem runs straight on into the coil."""
    turn = lambda k, r: (math.cos(math.pi + k * .5) * r, -tall * .78 + math.sin(math.pi + k * .5) * r)
    coil = [turn(k, tall * (.21 - .0128 * k)) for k in range(15)]
    d = smooth([(tall * .05, 0), (-tall * .02, -tall * .25), (-tall * .14, -tall * .5)] + coil, False)
    out = path(d, stroke=dark(color, .3), width=tall * .092) + path(d, stroke=color, width=tall * .07)
    for k in range(11):
        x, y = turn(k, tall * (.243 - .0128 * k))
        out += oval(x, y, tall * .03, tall * .019, light(color, .25), math.degrees(k * .5) + 90)
    return out + path(d, stroke=light(color, .42), width=tall * .015)


def wrack(tall, color):
    """Brown seaweed: flat ribbons that fork, with round tips and a pale midrib."""
    ribbons = []

    def grow(x, y, way, long, wide, depth):
        x2, y2 = x + math.cos(math.radians(way)) * long, y + math.sin(math.radians(way)) * long
        ribbons.append((x, y, x2, y2, way, wide))
        if depth:
            for sign in (-1, 1):
                grow(x2, y2, way + sign * (27 - 3 * depth), long * .8, wide * .86, depth - 1)

    grow(0, 0, -90, tall * .3, tall * .085, 3)
    line = lambda b, w, c, dx=0: path(f"M{b[0] + dx:.1f} {b[1]:.1f} L{b[2] + dx:.1f} {b[3]:.1f}", stroke=c, width=w)
    out = "".join(line(b, b[5] * 1.12, dark(color, .3), tall * .006) for b in ribbons) + "".join(line(b, b[5], color) for b in ribbons)
    out += "".join(line(b, b[5] * .16, light(color, .34)) for b in ribbons)
    for x, y, x2, y2, way, wide in ribbons[1:]:
        for sign in (-1, 1):
            a, b = polar(way + 90 * sign, wide * .3)
            out += oval((x + x2) / 2 + a, (y + y2) / 2 + b, wide * .17, wide * .15, light(color, .3))
    return out


def trefoil(rng, size, color):
    """A clover leaf with its pale chevrons."""
    out = path(f"M0 0 q{size * .2:.1f} {size * .7:.1f} {size * .05:.1f} {size * 1.5:.1f}", stroke=dark(color, .25), width=size * .09)
    heart = smooth([(0, 0), (size * .4, -size * .43), (size * .84, -size * .39), (size * .97, -size * .15), (size * .84, 0),
                    (size * .97, size * .15), (size * .84, size * .39), (size * .4, size * .43)])
    for turn in (-90, 30, 150):
        marks = path(f"M0 0 L{size} 0 L{size} {size} L0 {size}Z", dark(color, .16))
        marks += path(f"M{size * .34:.1f} {-size * .5:.1f} Q{size * .82:.1f} 0 {size * .34:.1f} {size * .5:.1f}", stroke=light(color, .52), width=size * .1)
        marks += path(f"M0 0 H{size * .84:.1f}", stroke=light(color, .4), width=size * .035)
        out += put(path(heart, color) + within(heart, marks), 0, 0, turn + rng.uniform(-6, 6))
    return out


def oak_leaf(long, color):
    top = [(0, 0), (.1, -.05), (.2, -.15), (.29, -.1), (.36, -.2), (.47, -.26), (.53, -.15), (.62, -.24), (.74, -.23), (.77, -.12), (.88, -.14), (.99, -.04)]
    outline = smooth([(x * long, y * long) for x, y in top] + [(x * long, -y * long) for x, y in top[:0:-1]])
    marks = path(f"M0 0 H{long * 1.1:.1f} V{long * .4:.1f} H0Z", dark(color, .2))
    for x, r in ((.2, .11), (.4, .2), (.62, .19), (.8, .1)):
        for sign in (-1, 1):
            marks += path(f"M{(x - .1) * long:.1f} 0 L{x * long + long * .05:.1f} {sign * r * long:.1f}", stroke=light(color, .34 if sign < 0 else .2), width=long * .013)
    return path(outline, color) + within(outline, marks) + path(f"M{-long * .13:.1f} 0 H{long * .93:.1f}", stroke=light(color, .46), width=long * .026)


# --- Flowers ------------------------------------------------------------------

def petals(rng, count, long, wide, color, inner=None, notch=0.0, turn=0.0):
    out = ""
    for i in range(count):
        s = rng.uniform(.93, 1.06)
        L, W = long * s, wide * s
        tip = [(L * .93, -W * .2), (L * (1 - notch), 0), (L * .93, W * .2)]
        d = smooth([(0, 0), (L * .3, -W * .3), (L * .66, -W * .5), tip[0], tip[1], tip[2], (L * .66, W * .5), (L * .3, W * .3)])
        marks = path(f"M0 0 L{L} {W * .1:.1f} L{L} {W} L0 {W}Z", dark(color, .13))
        if inner:
            marks += oval(L * .16, 0, L * .34, W * .33, inner)
        for v in (-.17, .02, .2):
            marks += path(f"M{L * .28:.1f} {W * v * .5:.1f} L{L * .7:.1f} {W * v:.1f}", stroke=dark(color, .24), width=W * .03)
        out += put(path(d, color) + within(d, marks), 0, 0, turn + 360 * i / count + rng.uniform(-4, 4))
    return out


def daisy(rng, size, color="#fbf3e2", heart="#e5ac45"):
    out = petals(rng, 13, size, size * .36, dark(color, .13), turn=14) + petals(rng, 12, size * .92, size * .34, color)
    out += oval(0, 0, size * .29, size * .27, dark(heart, .3)) + oval(-size * .02, -size * .03, size * .26, size * .235, heart)
    for i in range(17):
        x, y = polar(i * 137.5, size * .052 * math.sqrt(i))
        out += oval(x - size * .02, y - size * .03, size * .022, size * .02, light(heart, .5) if i % 2 else dark(heart, .22))
    return out


def blossom(rng, size, color="#f8dedb", heart="#c9667a"):
    out = petals(rng, 5, size, size * .92, color, mix(color, heart, .42), .1)
    for i in range(9):
        x, y = polar(40 * i + rng.uniform(-8, 8), size * rng.uniform(.3, .43))
        out += path(f"M0 0 L{x:.1f} {y:.1f}", stroke=heart, width=size * .03) + oval(x, y, size * .05, size * .05, "#f0c866")
    return out + oval(0, 0, size * .1, size * .1, "#a9b665")


def rose(rng, size, color):
    """An open garden rose: scalloped outer petals around a whorl."""
    out = ""
    for ring, (reach, count) in enumerate(((1.0, 6), (.78, 5))):
        tint = mix(color, light(color), .12 + .16 * ring)
        for i in range(count):
            turn = 360 * i / count + ring * 34 + rng.uniform(-6, 6)
            r = size * reach
            d = smooth([(0, -r * .2), (r * .5, -r * .56), (r * .93, -r * .42), (r * 1.0, -r * .1), (r * .96, r * .2), (r * .87, r * .49), (r * .42, r * .55), (0, r * .2)])
            marks = path(smooth([(0, -r * .3), (r * .6, -r * .5), (r * .77, 0), (r * .6, r * .5), (0, r * .3)]), dark(tint, .2))
            marks += path(f"M{r * .87:.1f} {-r * .4:.1f} Q{r * 1.0:.1f} {-r * .02:.1f} {r * .86:.1f} {r * .37:.1f}", stroke=light(tint, .5), width=r * .055)
            out += put(path(d, tint) + within(d, marks), 0, 0, turn)
    core = size * .5
    out += oval(0, 0, core, core * .96, dark(color, .3))
    whorl = [(1.0, 0, 200), (.82, 95, 190), (.68, 205, 190), (.52, 310, 190), (.36, 60, 200)]
    for k, (reach, start, sweep) in enumerate(whorl):
        r = core * reach
        outer = [polar(start + sweep * j / 6, r) for j in range(7)]
        inner = [polar(start + sweep * j / 6, r * (.6 + .32 * abs(j / 3 - 1))) for j in range(6, -1, -1)]
        tint = mix(color, light(color), .22 + .1 * k)
        out += path(smooth(outer + inner), tint) + path(smooth(outer, False), stroke=light(tint, .34), width=size * .026)
    return out + oval(0, 0, core * .17, core * .15, dark(color, .42))


def rosebud(rng, size, color):
    """Half open on its stalk, with two toothed leaves."""
    s = size
    out = path(f"M0 {s * .3:.1f} Q{s * .1:.1f} {s * .9:.1f} {-s * .05:.1f} {s * 1.6:.1f}", stroke="#7a8f58", width=s * .13)
    for turn, y in ((28, .85), (152, 1.05)):
        out += put(leaf(s * .95, s * .5, "#86a067", 4, 7), 0, s * y, turn - 50 if turn < 90 else turn + 50)
    d = smooth([(0, -s * .85), (s * .34, -s * .6), (s * .46, -s * .1), (s * .28, s * .34), (0, s * .45), (-s * .28, s * .34), (-s * .46, -s * .1), (-s * .34, -s * .6)])
    marks = path(smooth([(s * .05, -s * .95), (s * .3, -s * .3), (-s * .3, s * .5), (s * .7, s * .6), (s * .7, -s * .9)]), dark(color, .2))
    marks += path(f"M{s * .06:.1f} {-s * .8:.1f} Q{s * .34:.1f} {-s * .3:.1f} {-s * .24:.1f} {s * .4:.1f}", stroke=light(color, .4), width=s * .07)
    marks += path(f"M{-s * .3:.1f} {-s * .5:.1f} Q{-s * .1:.1f} {-s * .25:.1f} {s * .16:.1f} {-s * .4:.1f}", stroke=light(color, .3), width=s * .06)
    out += path(d, color) + within(d, marks)
    for turn in (-140, -90, -40):
        out += put(leaf(s * .55, s * .2, "#7f9a5e", 0), 0, s * .42, turn)
    return out


def clover_bloom(size, color="#f0dfe2"):
    """A round head of short florets that all reach up and out."""
    s = size
    out = oval(0, 0, s * .52, s * .5, "#c58fa3")
    for row, (y, wide, count) in enumerate(((-.34, .3, 5), (-.2, .44, 7), (-.03, .5, 8), (.14, .47, 7), (.29, .34, 5))):
        for i in range(count):
            x = wide * (i / (count - 1) * 2 - 1)
            tint = mix(color, "#c98a9d", .08 + .13 * row + .1 * (i % 2))
            out += put(oval(0, 0, s * .062, s * .15, dark(tint, .2)) + oval(-s * .008, -s * .012, s * .046, s * .128, tint), s * x, s * (y + .25 * x * x), x * 88)
    return out


def moonflower(rng, size):
    """A round white trumpet with its five-pointed star."""
    white = "#e9e6ea"
    rim = [polar(12 * i, size * (1 + .045 * math.cos(math.radians(60 * i)) + rng.uniform(-.012, .012))) for i in range(30)]
    out = path(smooth(rim), white)
    marks = ""
    for i in range(5):
        turn = 72 * i - 90
        marks += put(path(smooth([(0, -size * .2), (size * .5, -size * .11), (size * 1.02, 0), (size * .5, size * .11), (0, size * .2)]), "#fbf6e2"), 0, 0, turn)
        marks += put(path(f"M{size * .2:.1f} 0 H{size * .9:.1f}", stroke="#c9c9b0", width=size * .022), 0, 0, turn)
        marks += put(path(f"M{size * .5:.1f} 0 Q{size * .8:.1f} {-size * .1:.1f} {size * .97:.1f} 0", stroke="#c3bccd", width=size * .02), 0, 0, turn + 36)
    out += within(smooth(rim), marks)
    out += oval(0, 0, size * .25, size * .24, "#c6cba0") + oval(size * .01, size * .02, size * .15, size * .14, "#8a9474")
    return out + oval(-size * .03, -size * .02, size * .05, size * .05, "#f0dc9a")


def heart_leaf(size, color):
    d = smooth([(0, 0), (-size * .12, -size * .3), (size * .1, -size * .5), (size * .45, -size * .42), (size * .8, -size * .17), (size * 1.03, 0),
                (size * .8, size * .17), (size * .45, size * .42), (size * .1, size * .5), (-size * .12, size * .3)])
    marks = path(f"M{-size} 0 H{size * 1.2} V{size} H{-size}Z", dark(color, .22))
    for t in (.08, .3, .52):
        for sign in (-1, 1):
            marks += path(f"M{size * t:.1f} 0 Q{size * (t + .1):.1f} {sign * size * .18:.1f} {size * (t + .26):.1f} {sign * size * (.36 - t * .3):.1f}", stroke=light(color, .24), width=size * .022)
    return path(d, color) + within(d, marks) + path(f"M{-size * .12:.1f} 0 H{size * .92:.1f}", stroke=light(color, .38), width=size * .035)


def poppy(rng, size, color="#c65a45"):
    """Wide open: four broad crumpled petals that overlap into a bowl, with a dark blotch each."""
    s = size
    out = ""
    for turn, tint, k in ((-90, dark(color, .15), .95), (90, dark(color, .06), .88), (180, color, 1.0), (0, light(color, .07), 1.0)):
        rim = [polar(a, s * k * (.93 + .035 * math.sin(a * .19 + turn) + rng.uniform(-.012, .012))) for a in range(-56, 57, 14)]
        d = smooth([(0, 0), polar(-62, s * .55)] + rim + [polar(62, s * .55)])
        marks = oval(s * .2, 0, s * .17, s * .2, "#523a42")
        for a in range(-48, 49, 12):
            x, y = polar(a, s * .44)
            x2, y2 = polar(a, s * k * rng.uniform(.74, .84))
            marks += path(f"M{x:.1f} {y:.1f} L{x2:.1f} {y2:.1f}", stroke=dark(tint, .2), width=s * .02)
        marks += path(smooth([polar(a, s * k * .87) for a in range(-44, 30, 12)], False), stroke=light(tint, .34), width=s * .035)
        out += put(path(d, tint) + within(d, marks), 0, 0, turn + rng.uniform(-6, 6))
    for i in range(18):
        x, y = polar(20 * i, s * rng.uniform(.2, .27))
        out += path(f"M0 0 L{x:.1f} {y:.1f}", stroke="#4a363c", width=s * .016) + oval(x, y, s * .025, s * .025, "#4a363c")
    out += oval(0, 0, s * .12, s * .11, "#93a566") + "".join(path(f"M0 0 L{polar(45 * i, s * .09)[0]:.1f} {polar(45 * i, s * .09)[1]:.1f}", stroke="#5f6f45", width=s * .018) for i in range(8))
    return f'<g transform="scale(1 .88)">{out}</g>'


def bellflower(rng, tall, color="#8290b5"):
    """Nodding bells on short stalks, smaller toward the buds at the tip."""
    w = tall * .013
    out = path(f"M{-w:.1f} 0 Q{tall * .035 - w:.1f} {-tall * .5:.1f} {-w * .2:.1f} {-tall:.1f} L{w * .2:.1f} {-tall:.1f} Q{tall * .035 + w:.1f} {-tall * .5:.1f} {w:.1f} 0Z", "#6f8a58")
    s = tall * .125
    d = smooth([(0, 0), (s * .25, s * .1), (s * .34, s * .4), (s * .37, s * .74), (s * .45, s * .96), (s * .33, s * 1.03), (s * .2, s * .93), (s * .1, s * 1.06),
                (-s * .1, s * 1.06), (-s * .2, s * .93), (-s * .33, s * 1.03), (-s * .45, s * .96), (-s * .37, s * .74), (-s * .34, s * .4), (-s * .25, s * .1)])
    bud = smooth([(0, 0), (s * .16, s * .15), (s * .13, s * .42), (0, s * .58), (-s * .13, s * .42), (-s * .16, s * .15)])
    for i in range(9):
        t = .38 + .072 * i
        side = 1 if i % 2 else -1
        k = 1.12 - .7 * (i / 8)
        shape = bud if i > 6 else d
        x, y = side * s * .52 * k, -tall * t - s * .12 * k
        stem_x = tall * .035 * 2 * t * (1 - t)
        out += path(f"M{stem_x:.1f} {-tall * t + s * .1:.1f} Q{stem_x + side * s * .2 * k:.1f} {y - s * .24 * k:.1f} {x:.1f} {y:.1f}", stroke="#7c9760", width=s * .09 * k)
        bell = path(shape, color) + within(shape, path(f"M{s * .08:.1f} {-s} H{s} V{s * 2} H{s * .08:.1f}Z", dark(color, .22)) + path(f"M{-s * .17:.1f} {s * .22:.1f} V{s * .78:.1f}", stroke=light(color, .4), width=s * .07))
        for turn in (30, 90, 150):
            bell += put(leaf(s * .3, s * .15, "#7c9760", 0), 0, -s * .03, turn)
        out += put(bell, x, y, -side * 16, k)
    out += put(path(bud, color) + put(leaf(s * .3, s * .16, "#7c9760", 0), 0, 0, 50) + put(leaf(s * .3, s * .16, "#7c9760", 0), 0, 0, 130), 0, -tall, 180, .5)
    for i in range(3):
        side = 1 if i % 2 else -1
        out += put(leaf(tall * .24, tall * .07, "#76925c", 3), tall * .01, -tall * (.06 + .1 * i), -90 + side * 48)
    return out


def umbel(rng, tall, color="#f4ecd9"):
    """Cow parsley: a flat plate of tiny flowers on spokes."""
    out = path(f"M0 0 Q{-tall * .03:.1f} {-tall * .5:.1f} 0 {-tall * .8:.1f}", stroke="#7d9462", width=tall * .017)
    tops = [(x, -tall * (.985 - .5 * x * x)) for x in (-.23, -.16, -.08, 0, .08, .16, .23)]
    for x, y in tops:
        out += path(f"M0 {-tall * .8:.1f} Q{tall * x * .8:.1f} {-tall * .87:.1f} {tall * x:.1f} {y:.1f}", stroke="#8aa06c", width=tall * .008)
    for x, y in tops:
        for i in range(13):
            a, b = polar(i * 137.5, tall * .0125 * math.sqrt(i))
            tint = mix(color, "#cdd0a8", rng.uniform(0, .6))
            out += oval(tall * x + a * 1.25, y + b * .7, tall * .0125, tall * .0105, dark(tint, .1) if i > 8 else tint)
    for side in (-1, 1):
        out += put(fern(tall * .3, "#82995f", 7, side * 16, .4), 0, -tall * (.3 + .06 * side), -90 + side * 50)
    return out


def grass_blade(tall, lean, color):
    w = tall * .022 + 5
    return path(f"M{-w:.1f} 0 Q{-w * .6 + lean * .2:.1f} {-tall * .55:.1f} {lean:.1f} {-tall:.1f} Q{w + lean * .25:.1f} {-tall * .5:.1f} {w:.1f} 0Z", color) + path(f"M0 0 Q{lean * .22:.1f} {-tall * .52:.1f} {lean * .9:.1f} {-tall * .92:.1f}", stroke=light(color, .3), width=max(2, w * .24))


def butterfly(size, color="#d58f57"):
    s = size
    fore = smooth([(0, -s * .06), (s * .25, -s * .42), (s * .6, -s * .52), (s * .68, -s * .32), (s * .45, -s * .02), (0, s * .03)])
    hind = smooth([(0, 0), (s * .42, s * .02), (s * .54, s * .22), (s * .36, s * .44), (s * .16, s * .34)])
    half = ""
    for d, tint in ((hind, light(color, .18)), (fore, color)):
        marks = "".join(path(f"M0 0 L{x * s:.1f} {y * s:.1f}", stroke=dark(tint, .32), width=s * .014) for x, y in ((.5, -.5), (.62, -.33), (.52, -.13), (.5, .15), (.36, .4), (.2, .36)))
        half += path(d, dark(tint, .5)) + put(path(d, tint) + within(d, marks), s * .012, -s * .008, 0, .87)
    for x, y in ((.55, -.42), (.58, -.3), (.42, .24)):
        half += oval(s * x, s * y, s * .024, s * .024, "#f5ead2")
    feeler = path(f"M0 {-s * .16:.1f} q{s * .03:.1f} {-s * .16:.1f} {s * .14:.1f} {-s * .22:.1f}", stroke="#5a4544", width=s * .016) + oval(s * .14, -s * .38, s * .02, s * .02, "#5a4544")
    return half + put(half, flip=True) + feeler + put(feeler, flip=True) + oval(0, 0, s * .045, s * .19, "#5a4544")


# --- Mushrooms, fruit and roots -------------------------------------------------

def toadstool(rng, size, cap="#bf5548", lean=0.0, spots=True):
    s = size
    stem = smooth([(-s * .15, -s * .62), (-s * .12, -s * .3), (-s * .2, -s * .03), (-s * .05, s * .035), (s * .1, s * .03), (s * .22, -s * .03), (s * .13, -s * .3), (s * .15, -s * .62)])
    cream = "#f0e2c6"
    marks = path(f"M{s * .03:.1f} {-s * .7:.1f} Q{s * .02:.1f} {-s * .3:.1f} {s * .06:.1f} {s * .1:.1f} H{s} V{-s}Z", dark(cream, .24))
    for x in (-.08, .0, .09):
        marks += path(f"M{s * x:.1f} {-s * .24:.1f} q{s * .012:.1f} {s * .1:.1f} {-s * .01:.1f} {s * .2:.1f}", stroke=dark(cream, .3), width=s * .012)
    out = path(stem, cream) + within(stem, marks)
    skirt = smooth([(-s * .15, -s * .5), (-s * .25, -s * .37), (-s * .14, -s * .385), (-s * .05, -s * .345), (s * .05, -s * .375), (s * .15, -s * .345), (s * .25, -s * .38), (s * .15, -s * .5)])
    out += path(skirt, light(cream, .4)) + path(f"M{-s * .2:.1f} {-s * .4:.1f} Q0 {-s * .33:.1f} {s * .2:.1f} {-s * .4:.1f}", stroke=dark(cream, .26), width=s * .015)
    under = smooth([(-s * .5, -s * .62), (-s * .28, -s * .54), (0, -s * .515), (s * .28, -s * .54), (s * .5, -s * .62), (0, -s * .72)])
    out += path(under, dark(cream, .3))
    for i in range(-6, 7):
        out += path(f"M{s * i * .022:.1f} {-s * .64:.1f} L{s * i * .066:.1f} {-s * (.527 + .0018 * i * i):.1f}", stroke=light(cream, .1), width=s * .012)
    dome = smooth([(-s * .56, -s * .6), (-s * .53, -s * .76), (-s * .38, -s * .99), (-s * .1, -s * 1.13), (s * .18, -s * 1.1), (s * .43, -s * .93), (s * .56, -s * .7), (s * .55, -s * .59),
                   (s * .3, -s * .635), (0, -s * .66), (-s * .3, -s * .64)])
    marks = path(smooth([(s * .1, -s * 1.2), (s * .3, -s * .9), (s * .22, -s * .72), (-s * .2, -s * .68), (-s * .6, -s * .68), (-s * .5, -s * .5), (s * .7, -s * .5), (s * .7, -s * 1.1)]), dark(cap, .28))
    marks += path(f"M{-s * .43:.1f} {-s * .82:.1f} Q{-s * .3:.1f} {-s * 1.03:.1f} {-s * .07:.1f} {-s * 1.07:.1f}", stroke=light(cap, .34), width=s * .042)
    if spots:
        for x, y, r in ((-.27, -.86, .085), (.02, -.95, .1), (.3, -.86, .075), (-.44, -.7, .05), (-.09, -.75, .065), (.17, -.73, .055), (.43, -.7, .05), (-.12, -1.07, .045), (.2, -1.03, .042)):
            r *= rng.uniform(.88, 1.12)
            marks += oval(s * x + s * .008, s * y + s * .012, s * r * 1.05, s * r * .8, dark(cap, .5), x * 60) + oval(s * x, s * y, s * r, s * r * .74, "#f4e8d0", x * 60)
    return put(out + path(dome, cap) + within(dome, marks), 0, 0, lean)


def moss(rng, wide, color="#8a9a57"):
    out = ""
    for k in range(3):
        tint = mix(dark(color, .25), light(color, .15), k / 2)
        for i in range(9):
            t = i / 8 - .5
            x = wide * t * (1 - .12 * k)
            h = wide * (.13 - .035 * k) * (1 - 2.6 * t * t) * rng.uniform(.75, 1.2)
            out += oval(x, wide * .022 * k, wide * .075, max(4, h), tint, t * 40)
    for i in range(7):
        x = wide * rng.uniform(-.4, .4)
        out += path(f"M{x:.1f} 0 q{rng.uniform(-6, 6):.1f} {-wide * .11:.1f} {rng.uniform(-14, 14):.1f} {-wide * rng.uniform(.17, .25):.1f}", stroke=light(color, .1), width=wide * .013)
    return out


def strawberry(rng, size, color="#c8493d"):
    s = size
    d = smooth([(0, 0), (s * .3, -s * .02), (s * .47, s * .2), (s * .39, s * .55), (s * .15, s * .9), (0, s * .98), (-s * .17, s * .88), (-s * .4, s * .54), (-s * .46, s * .2), (-s * .3, -s * .02)])
    marks = path(smooth([(s * .16, -s * .1), (s * .24, s * .4), (0, s * 1.02), (s * .6, s), (s * .7, 0)]), dark(color, .26))
    marks += path(f"M{-s * .36:.1f} {s * .2:.1f} Q{-s * .35:.1f} {s * .45:.1f} {-s * .2:.1f} {s * .68:.1f}", stroke=light(color, .3), width=s * .06)
    for row in range(5):
        for i in range(-3, 4):
            x, y = s * (i * .155 + (row % 2) * .078), s * (.18 + .155 * row)
            marks += oval(x + s * .006, y + s * .012, s * .023, s * .034, dark(color, .5)) + oval(x, y, s * .018, s * .029, "#f2ca72")
    out = path(d, color) + within(d, marks)
    for turn in (18, 55, 90, 125, 162):
        out += put(leaf(s * .33, s * .15, "#7c9850", 0), 0, -s * .02, turn + rng.uniform(-6, 6))
    return out + path(f"M0 0 q{s * .03:.1f} {-s * .12:.1f} {-s * .02:.1f} {-s * .26:.1f}", stroke="#6b8547", width=s * .055)


def strawberry_leaf(rng, size, color="#6f8e4c"):
    out = path(f"M0 0 L{-size * .14:.1f} {size * .02:.1f}", stroke=dark(color, .2), width=size * .05)
    for turn, s in ((-66, .86), (66, .86), (0, 1.0)):
        out += put(leaf(size * s, size * .68 * s, mix(color, light(color), rng.uniform(0, .22)), 4, 8), 0, 0, turn)
    return out


def acorn(size, nut="#b98750", cup="#7d5b41"):
    s = size
    d = smooth([(-s * .3, 0), (-s * .33, s * .3), (-s * .2, s * .66), (0, s * .84), (s * .2, s * .66), (s * .33, s * .3), (s * .3, 0)])
    marks = path(smooth([(s * .1, -s * .1), (s * .16, s * .35), (0, s * .9), (s * .5, s * .9), (s * .5, -s * .1)]), dark(nut, .24))
    marks += path(f"M{-s * .2:.1f} {s * .15:.1f} Q{-s * .23:.1f} {s * .38:.1f} {-s * .12:.1f} {s * .58:.1f}", stroke=light(nut, .5), width=s * .06)
    top = smooth([(-s * .4, s * .06), (-s * .38, -s * .17), (-s * .16, -s * .33), (s * .16, -s * .33), (s * .38, -s * .17), (s * .4, s * .06), (0, s * .12)])
    scales = path(f"M{s * .06:.1f} {-s} H{s} V{s} H{s * .12:.1f}Z", dark(cup, .25))
    for row in range(4):
        for i in range(-3, 4):
            x, y = s * (.13 * i + .065 * (row % 2)), s * (-.24 + .1 * row)
            scales += path(f"M{x - s * .06:.1f} {y:.1f} q{s * .06:.1f} {s * .08:.1f} {s * .12:.1f} 0", stroke=light(cup, .26), width=s * .022)
    return (path(f"M0 {-s * .3:.1f} q{s * .02:.1f} {-s * .1:.1f} {s * .08:.1f} {-s * .2:.1f}", stroke=dark(cup, .1), width=s * .075)
            + path(d, nut) + path(f"M0 {s * .8:.1f} v{s * .09:.1f}", stroke=dark(nut, .3), width=s * .05) + within(d, marks) + path(top, cup) + within(top, scales))


def root_leaves(rng, size, color, count=5, wide=.3, spread=30):
    out = ""
    for i in range(count):
        t = i / (count - 1) * 2 - 1
        order = -90 + t * spread
        long = size * (1 - .22 * abs(t)) * rng.uniform(.95, 1.05)
        out += put(path(f"M0 0 H{long * .4:.1f}", stroke=light(color, .3), width=size * .042) + put(leaf(long * .75, long * wide, mix(color, light(color), rng.uniform(0, .25)), 4, 0, t * size * .05), long * .27), 0, 0, order)
    return out


def radish_leaf(long, color):
    """Broad and round at the tip, wavy, and down to a bare stalk with a small lobe or two."""
    half = [(.2, .015), (.3, .02), (.36, .085), (.42, .045), (.5, .15), (.6, .2), (.68, .19), (.78, .235), (.88, .21), (.96, .13), (1.0, 0)]
    d = smooth([(x * long, -y * long) for x, y in half] + [(x * long, y * long * .96) for x, y in half[-2::-1]])
    marks = path(f"M0 0 H{long * 1.1:.1f} V{long} H0Z", dark(color, .2))
    for x, r in ((.44, .1), (.56, .16), (.68, .18), (.8, .16)):
        for sign in (-1, 1):
            marks += path(f"M{x * long:.1f} 0 Q{(x + .05) * long:.1f} {sign * r * long * .4:.1f} {(x + .13) * long:.1f} {sign * r * long:.1f}", stroke=light(color, .32 if sign < 0 else .18), width=long * .013)
    return path(d, color) + within(d, marks) + path(f"M0 0 H{long * .93:.1f}", stroke="#c9ce9c", width=long * .034)


def radish(rng, size, color="#b94a5c"):
    s = size
    d = smooth([(0, -s * .32), (s * .26, -s * .26), (s * .36, 0), (s * .24, s * .27), (s * .05, s * .43), (-s * .05, s * .43), (-s * .24, s * .27), (-s * .36, 0), (-s * .26, -s * .26)])
    marks = path(smooth([(s * .1, -s * .4), (s * .17, 0), (-s * .02, s * .4), (s * .5, s * .5), (s * .5, -s * .4)]), dark(color, .26))
    marks += oval(0, s * .46, s * .16, s * .15, "#f2e2d3")
    marks += path(f"M{-s * .25:.1f} {-s * .1:.1f} Q{-s * .24:.1f} {s * .08:.1f} {-s * .15:.1f} {s * .2:.1f}", stroke=light(color, .48), width=s * .05)
    tail = path(f"M0 {s * .38:.1f} q{s * .03:.1f} {s * .15:.1f} {-s * .05:.1f} {s * .33:.1f}", stroke="#e6cfc0", width=s * .032)
    tops = "".join(put(radish_leaf(s * k * rng.uniform(.96, 1.04), mix("#76964f", "#94ad63", c)), 0, 0, -90 + t) for t, k, c in ((-31, .92, .1), (30, .95, .35), (-2, 1.08, .6)))
    return put(tops, 0, -s * .27) + tail + path(d, color) + within(d, marks)


def carrot(rng, size, color="#cf7f43"):
    s = size
    d = smooth([(0, -s * .4), (s * .19, -s * .36), (s * .21, -s * .15), (s * .13, s * .25), (s * .02, s * .66), (-s * .03, s * .66), (-s * .14, s * .25), (-s * .21, -s * .15), (-s * .19, -s * .36)])
    marks = path(smooth([(s * .05, -s * .5), (s * .08, 0), (0, s * .7), (s * .4, s * .6), (s * .4, -s * .5)]), dark(color, .22))
    for y, x in ((-.2, -1), (-.06, 1), (.08, -1), (.22, 1), (.35, -1)):
        marks += path(f"M{x * s * .21:.1f} {y * s:.1f} q{-x * s * .07:.1f} {s * .025:.1f} {-x * s * .13:.1f} 0", stroke=dark(color, .36), width=s * .018)
    marks += path(f"M{-s * .13:.1f} {-s * .24:.1f} Q{-s * .13:.1f} 0 {-s * .07:.1f} {s * .28:.1f}", stroke=light(color, .4), width=s * .035)
    tops = "".join(put(fern(s * rng.uniform(.68, .8), mix("#6f924f", "#93ad62", rng.random()), 8, rng.uniform(-14, 14), .27), 0, 0, -90 + t) for t in (-27, 24, -3))
    return put(tops, 0, -s * .36) + path(d, color) + within(d, marks)


def beet(rng, size, color="#8c4a6b"):
    s = size
    d = smooth([(0, -s * .3), (s * .27, -s * .27), (s * .4, 0), (s * .28, s * .24), (s * .05, s * .4), (-s * .05, s * .4), (-s * .28, s * .24), (-s * .4, 0), (-s * .27, -s * .27)])
    marks = path(smooth([(s * .12, -s * .4), (s * .18, 0), (0, s * .4), (s * .5, s * .5), (s * .5, -s * .4)]), dark(color, .3))
    for y in (-.19, -.12):
        marks += path(f"M{-s * .25:.1f} {s * y:.1f} Q0 {s * (y + .07):.1f} {s * .27:.1f} {s * y:.1f}", stroke=light(color, .22), width=s * .02)
    marks += path(f"M{-s * .28:.1f} {-s * .05:.1f} Q{-s * .26:.1f} {s * .1:.1f} {-s * .16:.1f} {s * .19:.1f}", stroke=light(color, .36), width=s * .045)
    out = ""
    for t in (-30, 27, -13, 11):
        long = s * rng.uniform(.85, 1.0)
        out += put(put(leaf(long * .75, long * .34, "#6d8a50", 4, 0), long * .25) + path(f"M0 0 H{long * .85:.1f}", stroke="#b0587a", width=s * .036), 0, -s * .26, t - 90)
    return out + path(f"M0 {s * .36:.1f} q{-s * .03:.1f} {s * .14:.1f} {s * .05:.1f} {s * .32:.1f}", stroke=dark(color, .1), width=s * .035) + path(d, color) + within(d, marks)


def pea_pod(size, color="#83a052"):
    s = size
    d = smooth([(-s * .62, -s * .05), (-s * .4, -s * .15), (0, -s * .19), (s * .4, -s * .14), (s * .64, -s * .02), (s * .4, s * .13), (0, s * .19), (-s * .4, s * .12)])
    slit = smooth([(-s * .47, -s * .03), (0, -s * .115), (s * .49, -s * .02), (0, s * .115)])
    peas = path(slit, dark(color, .42))
    for i in range(5):
        x = s * .175 * (i - 2)
        r = s * (.092 - .009 * abs(i - 2))
        peas += oval(x, s * .003, r, r, dark("#a9bf66", .22)) + oval(x - s * .01, -s * .01, r * .84, r * .82, "#a9bf66") + oval(x - r * .35, -r * .4, r * .25, r * .2, "#d9e0a4")
    stalk = f"M{-s * .6:.1f} {-s * .05:.1f} Q{-s * .72:.1f} {-s * .08:.1f} {-s * .8:.1f} {-s * .2:.1f}"
    return (path(stalk, stroke=dark(color, .1), width=s * .04) + path(d, color) + within(d, path(f"M{-s} {s * .03:.1f} H{s} V{s} H{-s}Z", dark(color, .2)))
            + within(slit, peas) + put(leaf(s * .2, s * .09, dark(color, .1), 0), -s * .62, -s * .05, -20) + put(leaf(s * .2, s * .09, color, 0), -s * .62, -s * .05, 30))


# --- Animals --------------------------------------------------------------------

def bee(size):
    s = size
    # A garden bumblebee: round and dark, two gold bands and a pale tail.
    body = smooth([(-s * .5, 0), (-s * .4, -s * .27), (-s * .06, -s * .39), (s * .29, -s * .29), (s * .43, 0), (s * .29, s * .28), (-s * .06, s * .37), (-s * .4, s * .26)])
    gold, ink = "#dfa948", "#5a4544"
    band = lambda x, w, tint: path(f"M{s * x:.1f} {-s * .45:.1f} q{s * .1:.1f} {s * .45:.1f} 0 {s * .9:.1f}", stroke=tint, width=s * w)
    marks = band(.27, .2, gold) + band(-.13, .15, gold) + band(-.47, .2, "#f3e8d2")
    for x, tint in ((.2, gold), (.36, gold), (-.05, gold), (-.21, gold), (-.36, "#f3e8d2")):
        # Fur softens the edge of each band.
        for k in range(-5, 6):
            y = k * .066
            marks += oval(s * (x + .05 * (1 - (y / .4) ** 2)), s * y, s * .034, s * .02, tint if k % 2 else light(tint, .25), 90 * y)
    marks += path(f"M{-s} {s * .09:.1f} Q0 {s * .16:.1f} {s} {s * .05:.1f} V{s} H{-s}Z", PLUM, extra='opacity=".25"')
    marks += path(f"M{-s * .3:.1f} {-s * .17:.1f} Q{-s * .05:.1f} {-s * .28:.1f} {s * .2:.1f} {-s * .19:.1f}", stroke="#fbe9b8", width=s * .035, extra='opacity=".7"')
    wing = lambda long, turn: put(path(smooth([(0, 0), (long * .4, -long * .27), (long * .9, -long * .24), (long, 0), (long * .7, long * .17), (long * .3, long * .1)]), "#e8eae2", "#a7b0b0", s * .015)
                                  + path(f"M{long * .1:.1f} 0 Q{long * .5:.1f} {-long * .08:.1f} {long * .85:.1f} {-long * .07:.1f}", stroke="#a7b0b0", width=s * .014), s * .03, -s * .24, turn)
    out = wing(s * .5, -142) + path(body, ink) + within(body, marks)
    out += oval(s * .5, s * .02, s * .17, s * .165, ink) + oval(s * .56, -s * .01, s * .045, s * .055, "#2e2526") + oval(s * .575, -s * .03, s * .016, s * .018, "#fff8e6")
    out += oval(s * .5, s * .08, s * .05, s * .03, "#c98274")
    for turn in (-62, -32):
        x, y = polar(turn, s * .3)
        out += path(f"M{s * .54:.1f} {-s * .11:.1f} q{x * .2:.1f} {y * .7:.1f} {x:.1f} {y:.1f}", stroke=ink, width=s * .022) + oval(s * .54 + x, -s * .11 + y, s * .03, s * .03, ink)
    return out + wing(s * .6, -112)


def robin(size):
    s = size
    coat, breast, belly = "#8b7360", "#ca6a41", "#f0e4cf"
    tail = path(smooth([(-s * .33, -s * .02), (-s * .85, s * .15), (-s * .91, s * .24), (-s * .8, s * .27), (-s * .28, s * .17)]), dark(coat, .22))
    tail += path(f"M{-s * .36:.1f} {s * .08:.1f} L{-s * .82:.1f} {s * .22:.1f}", stroke=light(coat, .2), width=s * .02)
    legs = "".join(path(f"M{s * x:.1f} {s * .36:.1f} l{s * .02:.1f} {s * .22:.1f} m0 0 l{s * .09:.1f} {s * .02:.1f} m{-s * .09:.1f} {-s * .02:.1f} l{-s * .06:.1f} {s * .03:.1f}", stroke="#6b4a3c", width=s * .028) for x in (-.02, .13))
    body = smooth([(-s * .4, s * .02), (-s * .2, -s * .19), (-s * .02, -s * .43), (s * .18, -s * .56), (s * .4, -s * .49), (s * .5, -s * .3), (s * .47, -s * .04), (s * .36, s * .23), (s * .1, s * .41), (-s * .17, s * .35), (-s * .36, s * .19)])
    marks = path(smooth([(-s * .3, s * .18), (0, s * .08), (s * .3, s * .1), (s * .6, s * .05), (s * .5, s * .5), (-s * .3, s * .5)]), belly)
    marks += path(smooth([(s * .14, -s * .42), (s * .34, -s * .56), (s * .7, -s * .5), (s * .7, s * .05), (s * .35, s * .25), (s * .06, s * .2), (-s * .05, -s * .05), (s * .05, -s * .26)]), "#a3adae")
    marks += path(smooth([(s * .22, -s * .4), (s * .36, -s * .49), (s * .6, -s * .4), (s * .6, s * .02), (s * .33, s * .2), (s * .1, s * .15), (s * .02, -s * .06), (s * .12, -s * .24)]), breast)
    for x, y in ((.12, .1), (.2, .16), (.3, .14), (.38, .06), (.24, .06), (.33, -.02), (.16, -.02)):
        marks += path(f"M{s * x:.1f} {s * y:.1f} q{s * .025:.1f} {s * .045:.1f} {s * .06:.1f} {s * .01:.1f}", stroke=light(breast, .32), width=s * .018)
    marks += path(smooth([(-s * .4, s * .3), (0, s * .3), (s * .36, s * .16), (s * .5, s * .5), (-s * .3, s * .6)]), PLUM, extra='opacity=".18"')
    beak = path(f"M{s * .47:.1f} {-s * .37:.1f} L{s * .65:.1f} {-s * .31:.1f} L{s * .475:.1f} {-s * .275:.1f}Z", "#5a4640")
    wing_d = smooth([(-s * .02, -s * .17), (s * .1, -s * .02), (s * .04, s * .14), (-s * .2, s * .2), (-s * .56, s * .19), (-s * .36, s * .02), (-s * .2, -s * .12)])
    feathers = ""
    for i in range(4):
        feathers += path(f"M{s * (.05 - .06 * i):.1f} {s * (.1 - .055 * i):.1f} Q{-s * .2:.1f} {s * (.165 - .06 * i):.1f} {-s * (.5 - .05 * i):.1f} {s * (.175 - .05 * i):.1f}", stroke=light(coat, .3), width=s * .018)
    wing = path(wing_d, dark(coat, .16)) + within(wing_d, feathers)
    eye = oval(s * .335, -s * .37, s * .05, s * .053, "#2e2526") + oval(s * .35, -s * .39, s * .016, s * .017, "#fff8e6")
    return tail + legs + beak + path(body, coat) + within(body, marks) + wing + eye


def moth(size, color="#b9c29a"):
    """A luna moth, wings open."""
    s = size
    half = ""
    fore = smooth([(0, -s * .12), (s * .3, -s * .42), (s * .8, -s * .5), (s * .9, -s * .43), (s * .68, -s * .12), (s * .3, s * .07), (0, s * .04)])
    hind = smooth([(0, 0), (s * .3, -s * .02), (s * .6, s * .06), (s * .53, s * .3), (s * .36, s * .52), (s * .43, s * .86), (s * .32, s * .96), (s * .22, s * .62), (s * .08, s * .34)])
    for d, tint, spot in ((hind, dark(color, .1), (.36, .2)), (fore, color, (.47, -.24))):
        marks = "".join(path(f"M{s * .05:.1f} {-s * .02:.1f} Q{s * .3:.1f} {y * .3 * s:.1f} {x * s:.1f} {y * s:.1f}", stroke=light(tint, .4), width=s * .014) for x, y in ((.8, -.42), (.75, -.25), (.55, -.05), (.5, .25), (.33, .5), (.3, .8)))
        x, y = spot
        marks += oval(x * s, y * s, s * .072, s * .06, "#7d5a6e") + oval(x * s, y * s, s * .047, s * .038, "#eed79b") + oval(x * s, y * s, s * .02, s * .018, "#5a4660")
        half += path(d, tint) + within(d, marks)
    half += path(f"M0 {-s * .13:.1f} Q{s * .3:.1f} {-s * .45:.1f} {s * .84:.1f} {-s * .5:.1f}", stroke="#93607a", width=s * .032)
    feeler = path(f"M{s * .02:.1f} {-s * .2:.1f} q{s * .05:.1f} {-s * .16:.1f} {s * .2:.1f} {-s * .2:.1f}", stroke="#d9c08a", width=s * .026)
    for i in range(5):
        t = .25 + .17 * i
        feeler += path(f"M{s * (.02 + .2 * t * t + .05 * t):.1f} {-s * (.2 + .24 * t - .04 * t * t):.1f} l{s * .045:.1f} {s * .035:.1f} m{-s * .045:.1f} {-s * .035:.1f} l{-s * .015:.1f} {-s * .055:.1f}", stroke="#d9c08a", width=s * .014)
    out = half + put(half, flip=True) + feeler + put(feeler, flip=True)
    body = smooth([(0, -s * .24), (s * .075, -s * .14), (s * .07, s * .06), (0, s * .3), (-s * .07, s * .06), (-s * .075, -s * .14)])
    fluff = "".join(path(f"M{-s * .06:.1f} {s * y:.1f} q{s * .06:.1f} {s * .035:.1f} {s * .12:.1f} 0", stroke="#cfc4b0", width=s * .017) for y in (-.12, -.05, .02, .09))
    return out + path(body, "#efe5d0") + within(body, fluff + path(f"M{s * .015:.1f} {-s} H{s} V{s} H{s * .015:.1f}Z", PLUM, extra='opacity=".2"'))


def snail(size, shell="#b98a62"):
    s = size
    skin = "#cdb795"
    foot = smooth([(-s * .55, s * .3), (-s * .3, s * .15), (s * .2, s * .15), (s * .38, -s * .06), (s * .5, -s * .2), (s * .66, -s * .14), (s * .63, s * .06), (s * .45, s * .28), (s * .1, s * .34)])
    out = "".join(path(f"M{s * .56:.1f} {-s * .16:.1f} q{s * x * .4:.1f} {-s * .1:.1f} {s * x:.1f} {-s * .24:.1f}", stroke=skin, width=s * .035) + oval(s * (.56 + x), -s * .41, s * .033, s * .033, "#4a3b3c") for x in (-.03, .12))
    out += path(foot, skin) + within(foot, path(f"M{-s} {s * .24:.1f} H{s} V{s} H{-s}Z", dark(skin, .25)))
    out += oval(s * .57, -s * .07, s * .02, s * .02, "#4a3b3c") + path(f"M{s * .57:.1f} {s * .02:.1f} q{s * .03:.1f} {s * .02:.1f} {s * .06:.1f} {-s * .01:.1f}", stroke="#7b5b50", width=s * .015)
    house = smooth([polar(30 * i, s * .37 * (1 + .05 * math.sin(math.radians(30 * i)))) for i in range(12)])
    marks = path(smooth([(s * .1, -s * .5), (s * .22, 0), (-s * .1, s * .28), (-s * .5, s * .2), (0, s * .6), (s * .6, 0)]), dark(shell, .26))
    coil = smooth([polar(150 + 40 * k, s * (.35 - .0165 * k)) for k in range(20)], False)
    for k in range(13):
        a = 150 + 34 * k
        x, y = polar(a, s * (.34 - .0155 * k))
        x2, y2 = polar(a + 9, s * max(.03, .24 - .0155 * k))
        marks += path(f"M{x:.1f} {y:.1f} L{x2:.1f} {y2:.1f}", stroke=light(shell, .24), width=s * .018)
    marks += path(coil, stroke=dark(shell, .45), width=s * .032)
    return out + put(path(house, shell) + within(house, marks), -s * .08, -s * .08)


def ladybug(size):
    s = size
    d = smooth([(-s * .42, s * .05), (-s * .33, -s * .23), (0, -s * .37), (s * .33, -s * .23), (s * .42, s * .05), (s * .28, s * .3), (0, s * .39), (-s * .28, s * .3)])
    marks = path(f"M0 {-s} V{s}", stroke="#4a3436", width=s * .04)
    for x, y in ((.17, -.13), (.24, .1), (.1, .22)):
        marks += oval(s * x, s * y, s * .062, s * .062, "#4a3436") + oval(-s * x, s * y, s * .062, s * .062, "#4a3436")
    marks += oval(0, -s * .22, s * .07, s * .06, "#4a3436")
    head = oval(0, -s * .34, s * .17, s * .13, "#4a3436") + "".join(path(f"M{x * s * .07:.1f} {-s * .43:.1f} q{x * s * .03:.1f} {-s * .1:.1f} {x * s * .12:.1f} {-s * .13:.1f}", stroke="#4a3436", width=s * .025) for x in (-1, 1))
    return head + path(d, "#b8463c") + within(d, marks + path(f"M{s * .05:.1f} {-s} H{s} V{s} H{s * .05:.1f}Z", PLUM, extra='opacity=".2"')) + path(f"M{-s * .29:.1f} {-s * .08:.1f} q{s * .04:.1f} {-s * .12:.1f} {s * .15:.1f} {-s * .16:.1f}", stroke="#eaa294", width=s * .04)


# --- The shore --------------------------------------------------------------------

def scallop(size, color):
    s = size
    rim = [(-s * .1, s * .4), (-s * .33, s * .2)]
    for i in range(9):
        a = 197 + 18.2 * i
        rim += [polar(a - 4.6, s * .53), polar(a + 4.6, s * .56)]
    rim += [(s * .33, s * .2), (s * .1, s * .4)]
    d = smooth(rim)
    marks = ""
    for i in range(8):
        x, y = polar(206 + 18.2 * i, s * .56)
        marks += path(f"M{x * .05:.1f} {s * .4:.1f} Q{x * .72:.1f} {s * .1 + y * .3:.1f} {x:.1f} {y:.1f}", stroke=dark(color, .34), width=s * .022)
    for r, k in ((.37, .3), (.23, .4)):
        marks += path(f"M{-s * r * 1.2:.1f} {s * .06:.1f} Q0 {-s * r * 2.1:.1f} {s * r * 1.2:.1f} {s * .06:.1f}", stroke=light(color, k), width=s * .045, extra='opacity=".6"')
    marks += path(f"M{s * .1:.1f} {s * .4:.1f} L{s * .5:.1f} {-s * .5:.1f} L{s} {s}Z", PLUM, extra='opacity=".16"')
    ears = smooth([(-s * .2, s * .32), (-s * .17, s * .43), (0, s * .47), (s * .17, s * .43), (s * .2, s * .32), (0, s * .35)])
    return path(d, color) + within(d, marks) + path(ears, dark(color, .15)) + path(f"M{-s * .12:.1f} {s * .39:.1f} H{s * .12:.1f}", stroke=light(color, .3), width=s * .02)


def starfish(rng, size, color):
    s = size
    points = []
    for i in range(5):
        a = 72 * i - 90 + rng.uniform(-6, 6)
        points += [polar(a - 36, s * .22), polar(a - 13, s * .39), polar(a, s * rng.uniform(.54, .6)), polar(a + 13, s * .39)]
    d = smooth(points)
    marks = oval(s * .16, s * .2, s * .5, s * .36, dark(color, .15), 40)
    for i in range(5):
        a = 72 * i - 90
        for k in range(6):
            x, y = polar(a, s * (.06 + .085 * k))
            marks += oval(x, y, s * .021, s * .021, light(color, .55))
        for sign in (-1, 1):
            for k in range(3):
                x, y = polar(a + sign * (20 - 4 * k), s * (.17 + .095 * k))
                marks += oval(x, y, s * .014, s * .014, light(color, .35))
    return path(d, color) + within(d, marks)


def whelk(size, color):
    """A pointed spiral shell, tip up."""
    s = size
    out = ""
    y, wide = s * .16, s * .3
    lip = smooth([(-s * .28, s * .02), (-s * .3, s * .25), (-s * .1, s * .56), (s * .05, s * .62), (s * .2, s * .4), (s * .31, s * .1), (s * .2, -s * .06), (-s * .1, -s * .1)])
    mouth = smooth([(-s * .02, s * .1), (-s * .12, s * .3), (-s * .02, s * .53), (s * .13, s * .35), (s * .17, s * .12)])
    whorls = ""
    for k in range(5):
        top = y - wide * .72
        d = smooth([(-wide, y - wide * .1), (-wide * .82, top), (0, top - wide * .16), (wide * .8, top + wide * .06), (wide, y), (0, y + wide * .22)])
        tint = mix(color, light(color), .1 * k)
        marks = "".join(path(f"M{wide * x:.1f} {top - wide * .2:.1f} q{wide * .12:.1f} {wide * .5:.1f} 0 {wide * 1.1:.1f}", stroke=dark(tint, .24), width=s * .016) for x in (-.65, -.3, .05, .4, .72))
        marks += path(f"M{wide * .3:.1f} {-s * 2} H{s} V{s} H{wide * .35:.1f}Z", PLUM, extra='opacity=".18"')
        whorls = path(d, tint) + within(d, marks) + path(f"M{-wide * .93:.1f} {y - wide * .06:.1f} Q0 {y + wide * .24:.1f} {wide * .96:.1f} {y:.1f}", stroke=dark(tint, .4), width=s * .02) + whorls
        y, wide = top + wide * .06, wide * .7
    return path(lip, color) + within(lip, path(f"M{s * .12:.1f} {-s} H{s} V{s} H{0}Z", PLUM, extra='opacity=".2"')) + path(mouth, "#e9c3b1") + path(smooth([(s * .03, s * .14), (-s * .05, s * .32), (s * .02, s * .47), (s * .1, s * .3)]), "#b98377") + whorls
