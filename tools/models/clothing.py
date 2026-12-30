"""Build the clothes in data/clothes.json and the bare arms and legs under them.
Run with Python 3.10+, then finish.py with -- clothes.

Tops wrap the torso and carry their sleeves, which bend with the arms. The first UV channel
holds the side and the bend, as on the coat. The second marks what takes the trim color: above
a half is trim, and the shader keeps the edge crisp. Everything worn on an arm or a leg is
modeled for the right side, from the shoulder or hip down, and mirrored for the left.
Cloth is painted white here, so any dye can color it.
"""
from math import cos, sin, pi, tau, exp, sqrt
from gnome import compact_surface
from kit.core import O, Y, Z, Model, add, cross, mul, paint, sub, unit

WHITE = "ffffff"
SKIN = "f3b485"
COLUMNS = 80
# Half the armhole, in columns, and the heights it spans.
HOLE = 5
ARMPIT, SHOULDER = .548, .728


def blend(points, x):
    """A smooth curve through (x, a, b, ...) points, which never overshoots them."""
    for low, high in zip(points, points[1:]):
        if x <= high[0]:
            t = max(0, (x - low[0]) / (high[0] - low[0]))
            t = t * t * (3 - 2 * t)
            return [a + (b - a) * t for a, b in zip(low[1:], high[1:])]
    return list(points[-1][1:])


class Garment(Model):
    """A model that also knows where the trim goes."""

    def __init__(self):
        super().__init__()
        self.trim = {}

    def ring(self, spots, trim=0.0):
        made = [self.point(p, c) for p, c in spots]
        for i, k in enumerate(made):
            self.trim[k] = trim(i) if callable(trim) else trim
        return made

    def loft(self, rings, caps=True):
        for a, b in zip(rings, rings[1:]):
            self.strip(a, b)
        if caps:
            self.cap(rings[0][::-1])
            self.cap(rings[-1])

    def save_worn(self, name, weights=None):
        used = compact_surface(self)
        uv = [weights.get(k, (0, 0)) for k in used] if weights else None
        self.save("clothes/" + name, uv=uv or [(0, 0)] * len(used), uv2=[(self.trim.get(k, 0), 0) for k in used])

    def save_trimmed(self, name):
        """For what is made of several parts, or open, and only needs its trim."""
        self.save("clothes/" + name, uv=[(0, 0)] * len(self.points), uv2=[(self.trim.get(k, 0), 0) for k in range(len(self.points))])


def top(name, edge, body, collar, sleeve, fold, trim, sleeve_trim, extra=None,
        shade=None, sleeve_shade=None):
    """edge: the turned-in hem, (y, radius, shade) from the inside out. body: a curve of
    (y, radius, shade) up to the neck. collar: rows that finish the neck. sleeve: (distance
    from the shoulder, radius, how far it follows the arm, shade). "shade" and "sleeve_shade" paint
    a pattern: they take (column, height) and (column, distance) and give light to add."""
    m = Garment()
    # Even rows between the hem and the neck, with a row on each side of the armhole.
    step = (SHOULDER - ARMPIT) / 14
    start, end = body[0][0], body[-1][0]
    below = max(1, round((ARMPIT - start) / step))
    above = max(1, round((end - SHOULDER) / step))
    heights = ([start + (ARMPIT - start) * i / below for i in range(below)] +
               [ARMPIT + step * i for i in range(15)] +
               [SHOULDER + (end - SHOULDER) * (i + 1) / above for i in range(above)])
    rows = list(edge) + [(y, *blend(body, y)) for y in heights] + list(collar)
    first = len(edge) + below
    rings = []
    for y, r, light in rows:
        spots = []
        outside = len(edge) <= len(rings) < len(rows) - len(collar)
        for i in range(COLUMNS):
            t = tau * i / COLUMNS
            swell, lift = fold(t, y)
            q = r * (1 + swell)
            spots.append(((q * cos(t), y + lift, -q * sin(t) * .91), paint(WHITE, min(1.12, light + swell * 1.7 + (shade(i, y) if shade and outside else 0)))))
        rings.append(m.ring(spots, lambda i: trim(i, y)))
    m.loft(rings)

    weights = {}
    for side, center in ((-1, COLUMNS // 2), (1, 0)):
        def index(k, row):
            return rings[first + row][(center + k) % COLUMNS]

        hole = {index(k, h) for k in range(-HOLE, HOLE + 1) for h in range(15)}
        m.faces = [face for face in m.faces if not hole.issuperset(face)]
        last = ([index(k, 0) for k in range(-HOLE, HOLE)] + [index(HOLE, h) for h in range(14)] +
                [index(k, 14) for k in range(HOLE, -HOLE, -1)] + [index(-HOLE, h) for h in range(14, 0, -1)])
        turns = ([-.75 + .5 * j / (2 * HOLE) for j in range(2 * HOLE)] + [-.25 + .5 * j / 14 for j in range(14)] +
                 [.25 + .5 * j / (2 * HOLE) for j in range(2 * HOLE)] + [.75 + .5 * j / 14 for j in range(14)])
        turns = [a * pi for a in turns]
        for a, k in zip(turns, last):
            x, y, z = m.points[k]
            m.points[k] = (x, .4 * y + .6 * (.638 + .096 * sin(a)), .4 * z - .06 * side * cos(a))
        for d, r, w, light in sleeve:
            spots = []
            for j, a in enumerate(turns):
                rib = sleeve_fold(name, a, d)
                q = r * (1 + rib)
                bend = max(0, sin(pi * min(1, (d - .074) / .2)))
                spots.append(((side * (.213 + d), .65 + q * sin(a), -side * q * cos(a) + .012 * bend),
                              paint(WHITE, min(1.12, light + rib * 1.7 + (sleeve_shade(j, d) if sleeve_shade else 0)))))
            ring = m.ring(spots, sleeve_trim(d))
            weights.update({k: (int(side > 0), w) for k in ring})
            m.strip(last, ring)
            last = ring
        m.cap(last)
    if extra:
        extra(m)
    m.save_worn(name, weights)


def sleeve_fold(name, a, d):
    if name in ("t_shirt", "checked_shirt", "apron_shirt", "sundress", "flower_blouse"):
        return .022 * sin(3 * a + d * 30) * min(1, max(0, (.158 - d) / .05))
    if name in ("sweater", "knit_vest", "striped_jersey") and d > .2:
        return (.03 if name == "sweater" else .015) * cos(20 * a)
    return .02 * sin(5 * a + d * 21) + .012 * cos(9 * a - d * 60)


def patch(m, center, wide, tall, surface, thick=.0065):
    """A pocket that follows the cloth, with trim along its top. surface(x, y) gives the depth there."""
    outline = []
    for i in range(48):
        a = tau * i / 48
        # A rounded square, with a softer foot.
        c, s = cos(a), sin(a)
        k = (abs(c) ** 5 + abs(s) ** (5 if s > 0 else 2.6)) ** (-1 / 5)
        outline.append((c * k, s * k))
    rings = []
    for grow, lift in [(1.03, -.006), (1.03, thick * .55), (.985, thick), (.90, thick * 1.02), (.86, thick * .72),
                       (.80, thick), (.4, thick * 1.06), (.02, thick * 1.06)]:
        spots = []
        for u, v in outline:
            x, y = center[0] + wide * u * grow, center[1] + tall * v * grow
            tone = .80 if abs(grow - .86) < .01 else (.9 if grow > 1 else 1)
            spots.append(((x, y, surface(x, y) - lift), paint(WHITE, tone)))
        rings.append(m.ring(spots, lambda i: max(0, min(1, .5 + 3 * (outline[i][1] * grow - .62)))))
    m.loft([ring[::-1] for ring in rings])


def t_shirt():
    def fold(t, y):
        low = max(0, min(1, (.52 - y) / .16))
        drape = .022 * sin(5 * t + .8 + 5 * y) + .013 * sin(8 * t - 9 * y)
        # Two soft pulls run from the armpits.
        pull = .012 * sin(22 * y + 3.2 * cos(t) ** 2) * exp(-((y - .5) / .06) ** 2) * (.25 + .75 * abs(cos(t)))
        return drape * (.45 + low) + pull, .007 * sin(2 * t + .6) * low

    body = [(.352, .286, .98), (.375, .287, 1), (.44, .279, .99), (.52, .268, 1), (.60, .256, 1),
            (.655, .245, 1), (.70, .219, .99), (.735, .176, .92)]

    def surface(x, y):
        r = blend(body, y)[0]
        return -sqrt(max(0, r * r - x * x)) * .91 - .001

    top("t_shirt",
        [(.372, .225, .45), (.358, .268, .55), (.346, .279, .74), (.343, .285, .95)], body,
        [(.738, .180, 1), (.755, .172, 1.02), (.764, .167, 1.06), (.771, .160, 1), (.773, .150, .86), (.766, .142, .6), (.752, .134, .5)],
        [(.074, .099, .16, .98), (.092, .102, .34, 1), (.110, .105, .6, 1), (.126, .107, .8, 1), (.140, .108, .94, 1),
         (.144, .1075, .96, .84), (.147, .110, 1, 1.02), (.156, .111, 1, 1.05), (.166, .111, 1, 1), (.170, .107, 1, .9),
         (.167, .099, 1, .62), (.150, .092, 1, .5), (.135, .088, 1, .45)],
        fold, lambda i, y: float(y > .736), lambda d: float(d > .1455),
        lambda m: patch(m, (-.102, .553), .047, .049, surface))


def sweater():
    def fold(t, y):
        if y < .374:
            # Ribbing pulls the hem in.
            return .021 * cos(40 * t), 0
        if y > .708:
            return .024 * cos(40 * t) if y > .72 else 0, 0
        slouch = max(0, min(1, (.56 - y) / .16))
        return .014 * sin(4 * t + .9 + 6 * y) * slouch + .009 * sin(7 * t - 11 * y), .012 * sin(2 * t + .4) * slouch

    # A row of diamonds between two bands.
    def trim(i, y):
        wave = abs((i % 4) - 2) / 2
        if .433 < y < .437 or .533 < y < .538:
            return 1.0
        if .437 <= y <= .533:
            return .5 + 1.2 * (abs(y - .4851) / .042 + .95 * wave - .80)
        return 0.0

    top("sweater",
        [(.342, .20, .45), (.326, .252, .55), (.318, .270, .72), (.317, .279, .92), (.323, .283, 1.02), (.34, .283, 1), (.358, .282, .97)],
        [(.372, .281, .84), (.386, .297, .97), (.41, .303, 1), (.45, .297, 1), (.52, .281, 1), (.60, .264, 1),
         (.655, .25, 1), (.697, .224, .98), (.720, .196, .86)],
        [(.726, .192, .74), (.736, .200, .96), (.753, .206, 1.04), (.772, .204, 1.05), (.789, .194, 1.02), (.796, .180, .95),
         (.792, .166, .75), (.775, .158, .55)],
        [(.074, .102, .16, 1), (.088, .106, .28, 1), (.102, .108, .41, 1), (.118, .108, .64, 1), (.134, .106, .82, .99),
         (.15, .102, .93, .98), (.166, .099, 1, .97), (.182, .097, 1, 1), (.196, .094, 1, .98), (.206, .086, 1, .9),
         (.212, .073, 1, .74), (.216, .071, 1, .9), (.222, .075, 1, 1.03), (.236, .076, 1, 1.04), (.25, .075, 1, 1.04),
         (.264, .074, 1, 1.04), (.271, .070, 1, .95), (.273, .060, 1, .7), (.268, .05, 1, .55)],
        fold, trim, lambda d: 0.0)


def hips():
    """What every pair of trousers and shorts shares, below the hem of a short top."""
    m = Garment()
    rings = []
    for y, r, deep, shade in [(.47, .10, .86, .6), (.462, .225, .86, .8), (.45, .24, .87, 1), (.415, .246, .86, 1), (.38, .243, .70, 1), (.345, .234, .48, 1),
                              (.312, .218, .42, .98), (.287, .190, .40, .92), (.266, .145, .38, .8), (.256, .08, .5, .7)]:
        spots = []
        for i in range(48):
            t = tau * i / 48
            x, z = r * cos(t), -r * sin(t) * deep
            # A seam down the middle, front and back.
            seam = exp(-(x / .012) ** 2) * (1 if y < .44 else 0)
            crease = .008 * sin(6 * t + 40 * y) * (1 if y < .36 else 0)
            spots.append(((x, y, z * (1 - .02 * seam) * (1 + crease)), paint(WHITE, shade - .13 * seam + crease * 2)))
        rings.append(m.ring(spots))
    m.loft(rings[::-1])
    m.save_worn("hips")


def leg_tube(name, rows, n=40, folds=.0):
    m = Garment()
    rings = []
    for y, r, shade in rows:
        spots = []
        for i in range(n):
            t = tau * i / n
            swell = folds * sin(4 * t + 34 * y + .6)
            seam = exp(-((cos(t) - 1) / .012) ** 2)
            q = r * (1 + swell)
            spots.append(((q * cos(t), y, -q * sin(t)), paint(WHITE, shade + swell * 1.8 - .12 * seam)))
        rings.append(m.ring(spots))
    m.loft(rings)
    return m


def bottoms():
    hips()
    leg_tube("trousers", [(-.150, .062, .45), (-.171, .068, .56), (-.176, .0735, .84), (-.171, .0765, .97), (-.15, .077, .92), (-.127, .081, .88), (-.109, .092, .96), (-.088, .101, .99),
                          (-.069, .104, 1), (-.043, .101, .9), (.0, .108, .97), (.03, .109, 1), (.066, .089, .8)],
             folds=.016).save_worn("trousers_leg")
    # Turned up once at the hem.
    leg_tube("shorts", [(-.090, .080, .42), (-.118, .092, .5), (-.134, .0985, .7), (-.138, .102, .92), (-.134, .1065, 1.04), (-.12, .1075, 1.05),
                        (-.106, .1065, 1.02), (-.1015, .103, .8), (-.097, .1005, .74), (-.088, .101, .93), (-.055, .102, 1),
                        (-.015, .104, 1), (.03, .106, 1), (.07, .088, .85)], folds=.012).save_worn("shorts_leg")


# --- Bare arms and legs ----------------------------------------------------------------------

def arm():
    m = Model()
    def form(p, t, i, tint):
        x, y, z = p
        # A round forearm that narrows to the wrist, with a crease at the elbow.
        return (x, y, z), mul(tint, .97 + .03 * cos(t))
    m.profile(O, [(-.292, .040, .86), (-.27, .046, .94), (-.245, .050, .98), (-.215, .056, 1), (-.185, .060, 1), (-.16, .0595, .97),
                  (-.148, .058, .94), (-.135, .058, .96), (-.122, .050, .9)], SKIN, 32, deform=form, soften=True)
    m.mark("bare_skin")
    m.save("clothes/arm")

    m = Model()
    # The gathered cuff of a work glove.
    def gather(p, t, i, tint):
        x, y, z = p
        ruffle = 1 + (.022 * cos(11 * t + .4) if i in (4, 5, 6) else .012 * cos(11 * t))
        return (x * ruffle, y, z * ruffle), mul(tint, .96 + .05 * cos(11 * t))
    m.profile(O, [(-.282, .044, .7), (-.268, .056, .92), (-.257, .058, .95), (-.249, .0535, .72), (-.241, .058, .98), (-.226, .066, 1.06),
                  (-.214, .0705, 1.1), (-.210, .068, 1), (-.213, .060, .6), (-.23, .054, .45)], "b77e49", 44, deform=gather, soften=True)
    m.save("clothes/glove_cuff")

    # The same forearm for first person, where the arm runs back from the wrist along Z.
    m = Model()
    m.profile(O, [(-.004, .036, .84), (.012, .044, .95), (.05, .047, .98), (.10, .052, 1), (.17, .061, 1), (.24, .067, .99), (.31, .065, .97), (.352, .03, .9)],
              SKIN, 36, Z, soften=True)
    m.mark("bare_skin")
    m.save("clothes/forearm")
    m = Model()
    m.profile(O, [(-.034, .040, .7), (-.022, .048, .86), (-.008, .052, .94), (.004, .053, .94), (.012, .055, .98), (.017, .051, .74), (.022, .055, 1), (.032, .062, 1.07),
                  (.040, .066, 1.1), (.043, .063, 1), (.041, .056, .6), (.032, .05, .45)], "b77e49", 44, Z,
              deform=lambda p, t, i, c: ((p[0] * (1 + .018 * cos(11 * t)), p[1] * (1 + .018 * cos(11 * t)), p[2]), mul(c, .96 + .05 * cos(11 * t))), soften=True)
    m.save("clothes/forearm_cuff")


def leg():
    m = Model()
    def form(p, t, i, tint):
        x, y, z = p
        # The knee sits forward and the calf fills out behind.
        knee = exp(-((y + .118) / .026) ** 2) * max(0, sin(t)) ** 3
        calf = exp(-((y + .172) / .034) ** 2) * max(0, -sin(t))
        flush = (tint[0], tint[1] * (1 - .13 * knee), tint[2] * (1 - .12 * knee))
        return (x, y, z - .008 * knee + .010 * calf), flush
    m.profile(O, [(-.272, .042, .84), (-.25, .051, .93), (-.228, .054, .97), (-.2, .0585, .99), (-.172, .063, 1), (-.146, .063, .98),
                  (-.12, .066, 1), (-.09, .07, 1), (-.04, .073, .96), (.0, .06, .9)], SKIN, 36, deform=form, soften=True)
    m.mark("bare_skin")
    m.save("clothes/leg")

    # The right foot: big toe on the inner side, which is -X here.
    m = Model()
    def sole(p, t, i, tint):
        x, y, z = p
        ahead = max(0, -z / .075)
        x *= 1 + .20 * min(1.2, ahead)
        # Lower toward the toes, and hollow on the inside of the arch.
        high = max(0, min(1, (y + .284) / .085))
        # Long at the ground and as round as the leg at the ankle.
        long = max(0, min(1, (-.19 - y) / .055))
        return (x - .004 * ahead, y - .042 * high * min(1, ahead) ** 1.4, z * (1 + .62 * long if z < 0 else 1)), tint
    m.profile(O, [(-.285, .058, .8), (-.281, .068, .9), (-.27, .0745, .97), (-.255, .075, 1), (-.238, .069, 1), (-.22, .060, 1),
                  (-.205, .054, 1), (-.19, .052, .99), (-.176, .048, .99)], SKIN, 40, deform=sole, soften=True)
    for i, (x, z, r, long) in enumerate([(-.045, -.109, .0215, 1.75), (-.013, -.117, .0175, 2.0), (.0165, -.115, .0165, 2.0),
                                         (.042, -.106, .0155, 1.9), (.062, -.092, .0143, 1.8)]):
        rows = []
        for j in range(9):
            a = (j / 8 - .5) * 3.0
            rows.append((sin(a) * r, cos(a) * r, .94 + .06 * sin(a)))
        def toe(p, t, j, tint):
            px, py, pz = p
            nail = max(0, 1 - ((px - x) / (.62 * r)) ** 2 - ((pz - z + .62 * r * long) / (.55 * r)) ** 2) if py > -.2745 + .35 * r else 0
            return (px, py, z + (pz - z) * long), (tint[0], tint[1] * (.94 + .06 * nail), tint[2] * (.93 + .1 * nail))
        m.profile((x, -.284 + r * .98, z), rows, SKIN, 16, deform=toe, soften=True)
    m.mark("bare_skin")
    m.save("clothes/foot")


# --- Shoes -----------------------------------------------------------------------------------

def boots():
    m = Model()
    # The boot from the first gnome: broad instep, slightly upturned toe.
    def foot(p, t, i, tint):
        x, y, z = p
        toe = max(0, -z / .108)
        return (x * (1 + .16 * toe), y + .012 * toe ** 3, z * (1.62 if z < 0 else 1.04) - .011), tint
    m.profile(O, [(-.30, .091, .58), (-.296, .101, .69), (-.289, .105, .81), (-.275, .107, .9), (-.27, .108, .92), (-.265, .102, .66),
                  (-.25, .103, 1), (-.212, .097, 1.08), (-.19, .074, 1), (-.18, .047, .83)], WHITE, 28, deform=foot, soften=True)
    m.profile(O, [(-.247, .088, .84), (-.199, .084, .94), (-.184, .078, .86), (-.176, .086, .99), (-.158, .082, 1),
                  (-.154, .093, .8), (-.123, .096, 1.04), (-.118, .079, .86)], "f6eff3", 24, soften=True)
    m.save("clothes/boot")


def strap(m, path, along, wide, thick, color):
    """A flat band through (point, outward) pairs. along is the way its width runs."""
    rings = []
    for k, (p, out) in enumerate(path):
        way = along if not callable(along) else along(k)
        ring = []
        for j in range(12):
            a = tau * j / 12
            c, s = cos(a), sin(a)
            u = wide * (abs(c) ** .55) * (1 if c > 0 else -1)
            v = thick * (abs(s) ** .8) * (1 if s > 0 else -1)
            ring.append(m.point(add(p, mul(way, u), mul(out, v)), paint(color, (.80 + .2 * max(0, s)) * (1 - .10 * abs(c) ** 6))))
        rings.append(ring)
    a, b = path[0][0], path[1][0]
    flip = sum(x * y for x, y in zip(cross(along if not callable(along) else along(0), path[0][1]), sub(b, a))) < 0
    if flip:
        rings = [ring[::-1] for ring in rings]
    for one, two in zip(rings, rings[1:]):
        m.strip(one, two)
    m.cap(rings[0][::-1])
    m.cap(rings[-1])


def over(z0, high, half, lean, count=17):
    """An arch over the foot, from the footbed on one side to the other."""
    path = []
    for i in range(count):
        a = pi * i / (count - 1)
        out = unit((cos(a) / half, sin(a) / (high + .283), -.1 * sin(a)))
        path.append(((half * cos(a) * (1 + .05 * sin(a)), -.285 + (high + .285) * sin(a) ** .8, z0 + lean * cos(a)), out))
    return path


STRAPS = [(over(-.080, -.2275, .0735, .008), (0, -.12, -1), .021), (over(-.028, -.196, .078, -.004), (0, -.75, -1), .0145)]


def sandals():
    m = Model()
    # Cork footbed on a darker sole, following the outline of the foot.
    def outline(p, t, i, tint):
        x, y, z = p
        ahead = max(0, -z / .085)
        lip = .004 * max(0, ahead - .5)
        return (x * (1 + .14 * min(1.2, ahead)) + .002, y + lip, z * (1.92 if z < 0 else 1.08) - .004), tint
    m.profile(O, [(-.300, .077, .5), (-.2985, .083, .62), (-.2925, .0855, .74), (-.289, .084, .55), (-.2875, .0835, .95), (-.282, .0845, 1.08),
                  (-.2785, .083, 1.12), (-.277, .078, 1.02), (-.2775, .06, .9)], WHITE, 44, deform=outline, soften=True)

    for path, along, wide in STRAPS:
        strap(m, path, unit(along), wide, .0053, WHITE)
    # Around the back of the ankle, meeting the strap over the instep.
    ankle = []
    for i in range(25):
        a = -.12 * pi + 1.24 * pi * i / 24
        out = unit((cos(a), .12, sin(a)))
        ankle.append(((.0615 * cos(a), -.226 + .008 * sin(a), .066 * sin(a) - .002), out))
    strap(m, ankle, Y, .0115, .0048, WHITE)
    m.save("clothes/sandal")

    m = Model()
    # A brass buckle on the outer side of each strap, lying on the leather.
    for path, along, wide in STRAPS:
        spot = path[4][0]
        up = unit(sub(path[5][0], path[3][0]))
        way = unit(along)
        out = unit(cross(up, way))
        if out[0] * spot[0] < 0:
            out = mul(out, -1)
        way = unit(cross(up, out))
        tall = wide * .75

        def at(u, v):
            return add(spot, mul(out, .0048), mul(up, u), mul(way, v))
        corners = [at(.0095, -tall), at(.0095, tall), at(-.0095, tall), at(-.0095, -tall)]
        for a, b in zip(corners, corners[1:] + corners[:1]):
            m.cord([a, b], .0027, "d9a552", 8, out)
        m.cord([at(-.0095, 0), at(.0095, 0)], .002, "c48f42", 6, out)
    m.save("clothes/sandal_buckle")


def lashes():
    m = Model()
    for side in (-1, 1):
        for x, y, dx, dy, r in [(.0905, .1115, .0125, .0065, .0024), (.0875, .1185, .0105, .0105, .0024), (.082, .1232, .0065, .0125, .0022)]:
            def deep(px, py):
                # Just proud of the cheek at eye level.
                return -(sqrt(max(0, .2135 ** 2 - px * px)) * .945) - .0005
            path = []
            for t, w in [(-.15, .8), (.35, 1), (.75, .75), (1, .2)]:
                px, py = x + dx * t, y + dy * t + .0025 * t * t
                path.append(((side * px, py, deep(px, py) - .003 * t), r * w, 1))
            m.sweep(path, "3d1e25", 8, Z)
    m.save("clothes/lashes")


if __name__ == "__main__":
    t_shirt()
    sweater()
    bottoms()
    arm()
    leg()
    boots()
    sandals()
    lashes()
