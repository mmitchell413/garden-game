"""The fish of the pond, and three with a spine that swim in the gardens. See critter.py for how to run it.

Each is one still shape along X with its head at -X, which "fish_tail" in
shaders/wildlife_motion.gdshaderinc bends: the body behind x -0.14 and the tail behind x 0.28.
A fish is built along -Z like every other animal and turned at the end.

A shape says how high the back, how low the belly and how wide half the body is at the eight
places STATIONS between the nose and the root of the tail. A coat gets a Spot of the skin.
"""
from random import Random

from critter import FAUNA, Creature, Vector, blend, calm, cos, floor, pi, sin, sqrt, tau
from fauna_cold import spine_joints
from kit.core import smooth, tone

FOLDER = FAUNA.parent / "structures"
STATIONS = (0, .04, .12, .25, .42, .60, .80, 1)
NOSE, LONG, MIDDLE = -.41, .69, .03
INK = "35313a"

MINNOW = ((.018, .034, .052, .068, .076, .068, .046, .034), (.016, .030, .050, .070, .078, .066, .040, .030), (.016, .028, .042, .050, .050, .042, .026, .014))
TROUT = ((.020, .040, .062, .084, .092, .078, .050, .038), (.022, .042, .066, .090, .096, .080, .050, .038), (.020, .036, .052, .062, .062, .050, .030, .016))
PERCH = ((.018, .040, .074, .110, .116, .090, .050, .036), (.022, .046, .070, .088, .090, .074, .044, .034), (.020, .038, .056, .066, .064, .050, .028, .015))
DISC = ((.018, .052, .105, .160, .178, .150, .072, .042), (.022, .056, .108, .150, .165, .140, .070, .042), (.018, .038, .056, .068, .066, .050, .026, .014))
CARP = ((.018, .042, .076, .116, .136, .112, .064, .046), (.030, .056, .084, .106, .112, .096, .058, .044), (.026, .046, .068, .084, .082, .064, .036, .018))
LOACH = ((.016, .030, .044, .052, .052, .048, .042, .036), (.018, .032, .042, .048, .050, .046, .038, .032), (.018, .032, .042, .046, .044, .038, .026, .012))
CAT = ((.012, .030, .056, .084, .092, .078, .052, .038), (.020, .036, .054, .082, .092, .078, .046, .036), (.052, .082, .096, .092, .080, .058, .032, .016))
TETRA = ((.016, .042, .078, .112, .124, .098, .050, .034), (.020, .048, .084, .116, .124, .096, .048, .034), (.016, .030, .042, .048, .046, .036, .020, .010))


def curve(values, t):
    """A smooth line through the values at the STATIONS."""
    i = max(k for k in range(7) if t >= STATIONS[k] or k == 0)

    def slope(k):
        a, b = max(0, k - 1), min(7, k + 1)
        return (values[b] - values[a]) / (STATIONS[b] - STATIONS[a])
    wide = STATIONS[i + 1] - STATIONS[i]
    u = min(1, max(0, (t - STATIONS[i]) / wide))
    return ((2 * u ** 3 - 3 * u * u + 1) * values[i] + (u ** 3 - 2 * u * u + u) * wide * slope(i)
            + (3 * u * u - 2 * u ** 3) * values[i + 1] + (u ** 3 - u * u) * wide * slope(i + 1))


class Spot:
    """A place on the skin: "t" along the body, "v" from -1 under the belly to 1 on the back, and
    the same in lengths, "z" and "y"."""
    def __init__(self, t, v, y, z):
        self.t, self.v, self.y, self.z = t, v, y, z


# --- Paint ----------------------------------------------------------------------------------------

def shade(back, side, belly, low=-.45, high=.45):
    """A dark back over a pale belly."""
    return lambda q: blend(blend(side, back, smooth(high - .35, high + .35, q.v)), belly, smooth(low + .25, low - .25, q.v))


def scales(q, size):
    """The rear edge of every scale, from 0 to 1."""
    along = q.z / size
    up = q.y / (size * .92) + .5 * (floor(along) % 2)
    from_middle = up % 1 - .5
    row = (q.z / size + 1.1 * from_middle ** 2) % 1
    return smooth(.62, .92, row) * smooth(.99, .95, row) * smooth(.20, .30, q.t)


def dots(count, size, seed=3, low=-.10, high=.90, first=.30, last=1.0, even=.35):
    """Round spots strewn over the side. They never touch."""
    dice, placed = Random(seed), []
    for _ in range(count * 40):
        t, v, r = dice.uniform(first, last), dice.uniform(low, high), size * dice.uniform(1 - even, 1 + even)
        if all((t - a) ** 2 * .48 + ((v - b) * .11) ** 2 > (1.25 * (r + c)) ** 2 for a, b, c in placed):
            placed.append((t, v, r))
        if len(placed) == count:
            break

    def at(q, grow=1.0):
        return max((1 - smooth(r * grow * .75, r * grow * 1.2, sqrt((q.t - t) ** 2 * .48 + ((q.v - v) * .11) ** 2)) for t, v, r in placed), default=0)
    return at


def mottled(q, size=.05, seed=0.0):
    """Cloudy blotches of uneven size."""
    a, b = q.z / size, q.y / size
    n = sin(a * 1.9 + 1.3 * sin(b * 1.4 + seed)) + sin(b * 2.3 + 1.6 * sin(a * 1.1 + seed * 2)) + .8 * sin(a * 3.7 - b * 2.9 + seed)
    return smooth(.35, .95, n)


def band(d, wide, soft=.35):
    return 1 - smooth(wide * (1 - soft), wide * (1 + soft), abs(d))


# --- Build ----------------------------------------------------------------------------------------

class Fish:
    def __init__(self, name, shape, coat, *, deep=1.0, broad=1.0, belly=1.0, mouth=(.075, -.004, -.10), gill=.235, eye=(.105, .34, .0165), iris="c9a650", pupil=.56, lift=0.0, gill_ink=None):
        """"mouth" is how far back it reaches, how high it starts and its slope. "gill" is where
        the gill cover ends. "eye" is where it sits along and up the head, and its size."""
        self.name, self.coat = "fish_" + name, coat
        self.top = [v * deep for v in shape[0]]
        self.low = [v * deep * belly for v in shape[1]]
        self.wide = [v * broad for v in shape[2]]
        self.lift, self.gill, self.mouth = lift, gill, mouth
        self.model = m = Creature(self.name, {"core": (None, (0, 0, 0))})
        self.gill_ink = gill_ink
        steps, around = 132, 60
        points, ways, paints, faces = [], [], [], []
        for i in range(steps + 1):
            t = .0008 + .9992 * (i / steps) ** 1.22
            for j in range(around):
                a = tau * j / around
                points.append(self.on(t, a)[0])
                paints.append(self.skin(points[-1]))
                if i:
                    here, beside = i * around + j, i * around + (j + 1) % around
                    faces += [(here, here - around, beside), (beside, here - around, beside - around)]
        ways = [Vector() for _ in points]
        for a, b, c in faces:
            n = (points[b] - points[a]).cross(points[c] - points[a])
            for k in (a, b, c):
                ways[k] += n
        if sum(p.x * n.x for p, n in zip(points, ways)) < 0:
            faces, ways = [(a, c, b) for a, b, c in faces], [-n for n in ways]
        ways = [n.normalized() for n in ways]
        bound, light = [{"core": 1.0} for _ in points], [1.0] * len(points)
        for _ in range(2):
            faces = m._refine(points, ways, bound, light, paints, faces, lambda p, n, own: self.skin(p), .12)
        for p, n, c in zip(points, ways, paints):
            m.point(p, c, {"core": 1}, n)
        m.faces += faces
        t, up, r = eye
        for s in (-1, 1):
            place, look = self.side(t, up, s)
            m.eye("core", place - look * r * .42, look + Vector((0, .06, -.10)), r, iris, pupil, rim="3a3036", n=22)

    def skin(self, p):
        """The paint at a place on the skin."""
        t = min(1, max(.0008, (p.z - NOSE) / LONG))
        y = p.y - MIDDLE - self.bend(t)
        q = Spot(t, max(-1, min(1, y / max(.004, curve(self.top if y > 0 else self.low, t)))), y, p.z)
        c = calm(self.coat)(q)
        c = tone(c, 1 - .16 * smooth(-.3, -1, q.v))
        c = blend(c, tone(c, .42), .85 * self._slit(q))
        after = self._gill(q)
        return blend(c, self.gill_ink or tone(c, .62), .42 * smooth(-.004, .004, after) * smooth(.018, .004, after) * smooth(-.92, -.70, q.v) * smooth(.80, .45, q.v))

    def _slit(self, q):
        long, y, slope = self.mouth
        if q.t > long:
            return 0
        return band(q.y - (y + slope * q.t * LONG), .0032 + .002 * (1 - q.t / long), .5) * smooth(long, long * .8, q.t)

    def _gill(self, q):
        return (q.t - self.gill + .050 * (q.v + .12) ** 2) * LONG

    def bend(self, t):
        """Some fish carry the middle of the body higher."""
        return self.lift * sin(pi * min(1, t)) ** 2

    def on(self, t, a, out=0.0):
        """A place on the skin: "a" is 0 on the back and half a turn at the belly."""
        c, s = cos(a), sin(a)
        nose = sqrt(max(0, 1 - (1 - min(1, t / .035)) ** 2))
        top, low, wide = (curve(v, t) * nose for v in (self.top, self.low, self.wide))
        # Flat where the tail grows out of it.
        wide *= 1 - .88 * smooth(.84, 1, t)
        mid = (top - low) * .5 - .04 * (top + low)
        y = mid + (top - mid if c > 0 else mid + low) * c
        q = Spot(t, y / max(.001, top if y > 0 else low), y, NOSE + LONG * t)
        # The gill cover stands off the body behind it, and the mouth is a groove.
        after = self._gill(q)
        lift = .0065 * smooth(-.070, -.006, after) * smooth(.006, -.002, after) * smooth(.1, .5, abs(s)) * smooth(.9, .5, q.v) - .0045 * self._slit(q)
        x = (1 if s > 0 else -1) * abs(s) ** .92 * wide
        spread = 1 + (lift + out) / max(.012, sqrt(x * x + y * y))
        return Vector((x * spread, MIDDLE + self.bend(t) + y * (spread if t > .05 else 1), q.z)), q

    def side(self, t, v, s):
        """A place on one side and the way out from it. "v" goes from the belly at -1 to the back."""
        a = min((abs(self.on(t, k * pi / 90)[1].v - v), k * pi / 90) for k in range(4, 87))[1]
        p = self.on(t, a)[0]
        n = (self.on(t, a + .06)[0] - self.on(t, a - .06)[0]).cross(self.on(min(1, t + .012), a)[0] - self.on(max(.01, t - .012), a)[0]).normalized()
        if n.x < 0:
            n = -n
        return Vector((p.x * s, p.y, p.z)), Vector((n.x * s, n.y, n.z))

    def sheet(self, roots, tips, out, color, *, thick=.0050, bow=0.0, columns=44, rows=11):
        """A thin fin between a line of roots and one of tips. "color" gets how far back and how
        far out a point is."""
        rings = []
        for i in range(columns + 1):
            s = i / columns
            root, tip = roots(s), tips(s)
            side = Vector(out).normalized()
            ring = []
            for j in range(rows * 2):
                u = tau * j / (rows * 2)
                f = .5 - .5 * cos(u)
                ring.append((root.lerp(tip, f) + side * (thick * (1 - .86 * f) * sin(u) * min(1, .25 + 6 * min(s, 1 - s)) + bow * f * f), color(s, f)))
            rings.append(ring)
        self.model.surface(rings, "core")

    def _paint(self, color, ray, count, skin, mark, edge):
        @calm
        def paint(s, f):
            c = blend(color, ray or tone(color, .72), .62 * smooth(.35, .95, abs(sin(pi * s * count))) * smooth(.12, .4, f))
            if mark:
                c = mark(c, s, f)
            if edge:
                c = blend(c, edge, smooth(.80, .92, f))
            return blend(skin(s), c, smooth(.06, .30, f))
        return paint

    def ridge(self, a, b, high, color, *, ray=None, under=False, lean=.55, count=11, mark=None, edge=None, spiny=0.0, sweep=.0, thick=.0052):
        """A fin along the back, or along the belly: from "a" to "b" of the body. "high" is its
        height, or gives it by how far back. "spiny" cuts its edge between the rays that far back."""
        way = -1 if under else 1
        line = self.low if under else self.top
        tall = high if callable(high) else lambda s: high * smooth(-.10, .16, s) * (1 - .48 * smooth(.25, 1, s))

        def root(s):
            t = a + (b - a) * s
            return Vector((0, MIDDLE + self.bend(t) + way * (curve(line, t) - .010), NOSE + LONG * t))

        def tip(s):
            cut = 1 - .24 * (1 - abs(sin(pi * s * count)) ** .6) * smooth(spiny + .03, spiny - .03, s) if spiny else 1 - .03 * (1 - abs(sin(pi * s * count)))
            h = tall(s) * cut + .010
            turn = lean + sweep * s
            return root(s) + Vector((0, way * h * cos(turn), h * sin(turn)))
        skin = lambda s: self.coat(Spot(a + (b - a) * s, way * .98, way * curve(line, a + (b - a) * s), NOSE + LONG * (a + (b - a) * s)))
        self.sheet(root, tip, (1, 0, 0), self._paint(color, ray, count, skin, mark, edge), thick=thick)

    def tail(self, color, *, ray=None, long=.225, spread=.62, fork=.35, round_=0.0, count=13, mark=None, edge=None):
        """The one fan of the tail. "fork" cuts it in the middle and "round_" fills it there."""
        top, low = self.top[7], self.low[7]

        def root(s):
            k = 2 * s - 1
            return Vector((0, MIDDLE + (top if k < 0 else low) * -k * .90, NOSE + LONG * .985))

        def tip(s):
            k = 2 * s - 1
            reach = long * (1 - fork * (1 - abs(k) ** 1.5) + round_ * (1 - k * k)) * (1 - .02 * (1 - abs(sin(pi * s * count))))
            turn = -k * spread
            return root(s) + Vector((0, sin(turn) * reach, cos(turn) * reach))
        skin = lambda s: self.coat(Spot(1, 1 - 2 * s, (1 - 2 * s) * top, NOSE + LONG))
        self.sheet(root, tip, (1, 0, 0), self._paint(color, ray, count, skin, mark, edge), thick=.0085, columns=56, rows=13)

    def pair(self, t, v, long, color, *, wide=.045, down=.55, away=.55, ray=None, count=6, mark=None, edge=None, lead=None):
        """A fin on each side. "down" and "away" say how far it hangs and stands off."""
        for s in (-1, 1):
            base, out = self.side(t, v, s)
            back = Vector((s * away, -down, 1)).normalized()

            def root(k):
                p = self.side(t + .012 * (k - .5), v - k * wide * 7, s)[0]
                return p - out * .006

            def tip(k):
                reach = long * (1 - .42 * k ** 1.6) * smooth(-.25, .10, k)
                turn = (k - .30) * .85
                return root(k) + (back + Vector((0, -turn * .9, -max(0, turn) * .25))) * reach
            skin = lambda k: self.coat(Spot(t, v, v * .1, NOSE + LONG * t))
            flat = back.cross(Vector((0, 1, .35))).normalized()
            paint = self._paint(color, ray, count, skin, mark, edge)
            if lead:
                own = paint
                paint = lambda k, f: blend(own(k, f), lead, smooth(.17, .09, k) * smooth(.12, .3, f))
            self.sheet(root, tip, flat, paint, thick=.0042, columns=26, rows=9)

    def barbel(self, t, v, way, long, thick, color):
        for s in (-1, 1):
            p, out = self.side(t, v, s)
            w = Vector((way[0] * s, way[1], way[2])).normalized()
            self.model.tube("core", [p - out * thick, p + w * long * .45, p + w * long * .85 + Vector((0, -.12 * long, .20 * long)), p + w * long + Vector((0, -.22 * long, .42 * long))],
                            [thick, thick * .8, thick * .5, thick * .15], color, 8)

    def swim(self, name, spine, core, y):
        """Saves it with a spine instead, for a fish that a FaunaModel moves. "spine" and "core" are
        those of Chain in fauna_cold.py, and "y" is where the middle of its body goes."""
        points = [Vector((0, *at)) for at in spine]
        joints, names = spine_joints(points, core)
        size = (points[-1].z - points[0].z) / LONG
        m = Creature(name, joints)
        for key in ("COLOR_0", "NORMAL", "TEXCOORD_0"):
            m.rows[key] = self.model.rows[key]
        m.faces = self.model.faces
        links = [names[i] for i in range(1, len(points) - 1)]
        ends = [points[i].z for i in range(1, len(points) - 1) if i != core]
        for at in self.model.rows["POSITION"]:
            p = Vector((at[0] * size, y + (at[1] - MIDDLE) * size, points[0].z + (at[2] - NOSE) * size))
            own, left = {}, 1.0
            for bone, end in zip(links, ends):
                share = smooth(end - .07 * size, end + .07 * size, p.z)
                own[bone] = left * (1 - share)
                left *= share
            own[links[-1]] = own.get(links[-1], 0) + left
            best = sorted(own.items(), key=lambda pair: -pair[1])[:4]
            whole = sum(w for _, w in best)
            m.rows["POSITION"].append(tuple(p))
            m.rows["JOINTS_0"].append(tuple(m.names.index(b) for b, _ in best))
            m.rows["WEIGHTS_0"].append(m._shares([w / whole for _, w in best]))
        m.save()

    def save(self):
        """Turned so that it swims toward -X."""
        for key in ("POSITION", "NORMAL"):
            self.model.rows[key] = [(z, y, -x) for x, y, z in self.model.rows[key]]
        self.model.save(FOLDER, still=True)


# --- Families -------------------------------------------------------------------------------------

def small(name, coat, fins, *, shape=MINNOW, ray=None, deep=1.0, dorsal=(.44, .58, .085), anal=(.62, .76, .060), fork=.42, tail=None, tail_mark=None, pale=None, long=.185, spread=.60, **also):
    """Minnows, dace, tetras and barbs: one short fin on the back and a forked tail."""
    f = Fish(name, shape, coat, deep=deep, **also)
    f.ridge(*dorsal, fins, ray=ray)
    f.ridge(*anal, fins, ray=ray, under=True)
    f.tail(tail or fins, ray=ray, fork=fork, mark=tail_mark, long=long, spread=spread)
    f.pair(.265, -.30, .085, pale or fins, ray=ray, wide=.030)
    f.pair(.470, -.80, .070, pale or fins, ray=ray, wide=.026, down=.9, away=.35)
    return f


def trout(name, coat, fins, *, ray=None, lower=None, lead=None, mark=None, tail=None, fork=.16, deep=1.0, mouth=(.125, .000, -.16), **also):
    """A soft small fin behind the one on the back marks its family."""
    f = Fish(name, TROUT, coat, deep=deep, mouth=mouth, eye=(.105, .36, .0150), **also)
    low = lower or fins
    f.ridge(.42, .58, .092, fins, ray=ray, mark=mark)
    f.ridge(.80, .85, .036, fins, ray=fins, lean=.95, count=1, thick=.0075)
    f.ridge(.68, .79, .080, low, ray=ray, under=True, mark=lead and (lambda c, s, u: blend(c, lead, smooth(.13, .07, s))))
    f.tail(tail or fins, ray=ray, fork=fork, mark=mark, long=.205, spread=.60)
    f.pair(.255, -.42, .100, low, ray=ray, lead=lead)
    f.pair(.545, -.82, .078, low, ray=ray, lead=lead, down=.9, away=.35, wide=.030)
    return f


def sunfish(name, coat, fins, *, ray=None, deep=1.0, shape=DISC, first=.28, high=.075, mark=None, mouth=(.070, .004, -.30), eye=(.115, .30, .0200), fork=.16, edge=None, pale=None, **also):
    """Tall and flat, with one long fin whose front half is spiny."""
    f = Fish(name, shape, coat, deep=deep, mouth=mouth, eye=eye, **also)
    f.ridge(first, .84, lambda s: high * smooth(-.12, .12, s) * (1 + .55 * smooth(.52, .72, s) - .75 * smooth(.80, 1.0, s)), fins, ray=ray, count=17, spiny=.52, mark=mark, edge=edge, lean=.42, sweep=.35)
    f.ridge(.60, .84, lambda s: high * 1.25 * smooth(-.15, .25, s) * (1 - .6 * smooth(.6, 1, s)), fins, ray=ray, under=True, count=9, mark=mark, edge=edge, lean=.42, sweep=.35)
    f.tail(fins, ray=ray, fork=fork, long=.205, spread=.66, mark=mark, edge=edge)
    f.pair(.275, -.10, .125, pale or fins, ray=ray, wide=.036, down=.30)
    f.pair(.345, -.80, .098, fins, ray=ray, wide=.028, down=.9, away=.30)
    return f


def loach(name, coat, fins, *, ray=None, deep=1.0, barbels=3, dorsal=(.50, .60, .055), fork=.02, mark=None, broad=1.0, long=.028, **also):
    f = Fish(name, LOACH, coat, deep=deep, broad=broad, mouth=(.045, -.014, -.05), gill=.185, eye=(.085, .48, .0105), **also)
    f.ridge(*dorsal, fins, ray=ray, mark=mark, count=6)
    f.ridge(.76, .84, .042, fins, ray=ray, under=True, mark=mark, count=5)
    f.tail(fins, ray=ray, fork=fork, round_=.04, spread=.34, long=.140, mark=mark, count=8)
    f.pair(.215, -.55, .070, fins, ray=ray, wide=.024, down=.5)
    f.pair(.560, -.82, .052, fins, ray=ray, wide=.020, down=.7, away=.4)
    for i in range(barbels):
        f.barbel(.012 + .013 * i, -.25 - .22 * (i % 3), (.55 + .25 * i, -.75, -.40 + .35 * i), long * (1 + .15 * i), .0030, tone(fins, .9))
    return f


def catfish(name, coat, fins, *, ray=None, deep=1.0, fork=.05, anal=(.58, .84, .062), skin="4c4442", **also):
    f = Fish(name, CAT, coat, deep=deep, mouth=(.055, -.002, -.02), gill=.250, eye=(.120, .55, .0105), iris="8b7a55", **also)
    f.ridge(.345, .430, .100, fins, ray=ray, count=5, lean=.40)
    f.ridge(.78, .84, .036, fins, ray=fins, lean=.95, count=1, thick=.0085)
    f.ridge(*anal, fins, ray=ray, under=True, count=14)
    f.tail(fins, ray=ray, fork=fork, spread=.52, long=.215)
    f.pair(.260, -.45, .105, fins, ray=ray, wide=.030, down=.25, away=.8)
    f.pair(.560, -.80, .065, fins, ray=ray, wide=.026, down=.7, away=.4)
    # Eight feelers: two long ones from the corners of its mouth, four on the chin, two by the nose.
    f.barbel(.030, -.05, (1.0, -.25, .15), .150, .0060, skin)
    f.barbel(.020, -.75, (.60, -.85, .10), .070, .0042, tone(skin, 1.15))
    f.barbel(.030, -.98, (.25, -.95, .10), .055, .0038, tone(skin, 1.15))
    f.barbel(.030, .70, (.45, .75, -.35), .050, .0036, skin)
    return f


# --- Minnows and dace -----------------------------------------------------------------------------

def minnow():
    base, blotch = shade("6f7a56", "b0a878", "ece2c8", -.35, .35), dots(15, .017, 5, .00, .30, .26, .98, .15)
    small("minnow", lambda q: blend(blend(base(q), "4f5640", .75 * blotch(q)), "cfae62", .55 * band(q.v - .40, .07) * smooth(.24, .3, q.t)), "a99f74", fork=.34).save()


def petal():
    base = shade("6a7466", "aab3a6", "efe8d8", -.40, .45)

    def coat(q):
        c = blend(base(q), "e0c77c", .75 * band(q.v - .46, .09) * smooth(.22, .30, q.t))
        c = blend(c, "c06358", .85 * band(q.v - .02, .30, .5) * smooth(.24, .30, q.t) * smooth(.66, .48, q.t))
        return blend(c, "55604f", .55 * band(q.v - .12, .12, .6) * smooth(.60, .72, q.t))
    small("petal", coat, "b7b196", mouth=(.10, .006, -.22), dorsal=(.52, .65, .085), anal=(.64, .78, .068)).save()


def blush():
    base = shade("8a86b0", "d79aa8", "f3e3e2", -.40, .50)
    small("blush", lambda q: blend(blend(base(q), "9a5670", .80 * band(q.v - .10, .13) * smooth(.10, .16, q.t)), "a9c4d6", .75 * max(band(q.v - .36, .08), .8 * smooth(.62, .8, q.v) * mottled(q, .022))),
          "c98a92", ray="ad6d7c", tail_mark=lambda c, s, f: blend(c, "e6c3c4", .6 * smooth(.55, .9, f))).save()


def silver():
    base = shade("7b8887", "bcc5c4", "f1ede2", -.35, .50)
    small("silver", lambda q: blend(base(q), "8c9896", .32 * scales(q, .026)), "b7ab8e", dorsal=(.47, .59, .090)).save()


def plum():
    base, fleck = shade("8b7058", "c0a07c", "f0e4d0", -.10, .55), dots(40, .0075, 8, .10, .95, .15, .98)

    def coat(q):
        c = blend(base(q), "6b5444", .75 * fleck(q))
        c = blend(c, "c4835c", .45 * band(q.v + .12, .12, .6) * smooth(.2, .3, q.t))
        return blend(c, "40383a", .92 * band(q.v - .10, .12, .4) * smooth(.0, .02, q.t))
    small("plum", coat, "c09c72", mouth=(.055, -.012, -.05), deep=.94, fork=.30).save()


def pearl():
    base = shade("7d8b86", "c0c7c0", "f2ede0", -.40, .50)
    small("pearl", lambda q: blend(base(q), "8b9893", .36 * scales(q, .032)), "b7745a", ray="975744", shape=CARP, deep=.90, broad=.72, iris="c9684a", dorsal=(.44, .58, .105), anal=(.64, .78, .075), pale="c4866a", eye=(.105, .34, .0170), fork=.40).save()


def russet():
    base = shade("8a7a4a", "cbab6b", "efdfba", -.45, .50)
    f = small("russet", lambda q: blend(base(q), "9a7a44", .42 * scales(q, .036)), "b9543f", ray="93402f", shape=CARP, deep=1.06, broad=.70, iris="cf8f3f", mouth=(.065, .014, .10), dorsal=(.50, .64, .105), anal=(.64, .79, .082), fork=.42, eye=(.105, .34, .0170))
    f.save()


# --- Tetras, barbs and their like -----------------------------------------------------------------

def sprout():
    base = shade("a86a50", "d38d6c", "f0c9a6", -.45, .55)
    small("sprout", lambda q: blend(blend(base(q), "a65c48", .38 * scales(q, .032)), INK, .88 * (1 - smooth(.020, .029, sqrt(((q.t - .80) * LONG) ** 2 + (q.y - .006) ** 2)))), "c06e54", ray="96503e", shape=TETRA, deep=.94, broad=1.15,
          tail_mark=None, dorsal=(.44, .57, .100), anal=(.63, .74, .075)).save()


def lagoon():
    base = shade("7c9590", "b4c6c2", "f0ebdd", -.45, .50)
    small("lagoon", lambda q: blend(blend(base(q), "6f94a2", .55 * band(q.v - .08, .10, .6) * smooth(.3, .5, q.t)), INK, .88 * band(q.v - .02, .30, .5) * smooth(.88, .93, q.t)), "c2664a", ray="9b4c38", shape=TETRA, deep=.90,
          tail_mark=lambda c, s, f: blend(c, INK, .85 * band(s - .5, .09, .5) * smooth(.85, .5, f)), anal=(.58, .80, .066), pale="d08e6c").save()


def daffodil():
    base = shade("b39e52", "dcc878", "f3ecc4", -.45, .60)
    f = small("daffodil", lambda q: blend(base(q), "f3eab8", .75 * band(q.v - .12, .09, .6) * smooth(.25, .35, q.t)), "d8c56e", ray="b19c4c", shape=TETRA, iris="b8473c", dorsal=(.44, .57, .100), anal=(.56, .80, .072), pale="ece3b4")
    f.save()


def melon():
    base = shade("b98a4c", "e0b267", "f3dfae", -.50, .55)

    def coat(q):
        c = blend(base(q), "b8833f", .32 * scales(q, .036))
        bars = max(band(q.t - at - .012 * q.v, w, .22) for at, w in ((.115, .026), (.345, .040), (.660, .036), (.945, .030)))
        return blend(c, INK, .95 * bars)
    f = Fish("melon", TETRA, coat, deep=1.14, broad=1.10, iris="c98f4a", eye=(.115, .30, .0175))
    f.ridge(.42, .60, .105, "c9593a", ray="963f2b", mark=lambda c, s, u: blend(c, INK, smooth(.55, .40, u)))
    f.ridge(.64, .77, .075, "c9593a", ray="963f2b", under=True)
    f.tail("cc6440", ray="963f2b", fork=.40, spread=.62)
    f.pair(.265, -.30, .085, "e2b886", wide=.030)
    f.pair(.455, -.80, .080, "c9593a", ray="963f2b", wide=.028, down=.9, away=.3)
    f.save()


def iris():
    base = shade("6f8aa0", "9bb3c4", "d9e0de", -.55, .50)

    def coat(q):
        c = blend(base(q), "7891a8", .30 * smooth(.2, .8, sin(q.z * 92 + 9 * q.y)) * smooth(.25, .35, q.t))
        for at in (.50, .965):
            c = blend(c, INK, .90 * (1 - smooth(.017, .025, sqrt(((q.t - at) * LONG) ** 2 + (q.y - .008) ** 2))))
        return c
    speck = lambda c, s, u: blend(c, "e3c68c", .8 * smooth(.55, .9, sin(s * 46 + 5 * (floor(u * 6) % 2)) * sin(u * 19)))
    f = Fish("iris", TETRA, coat, deep=1.06, iris="c4694a", eye=(.110, .34, .0180), mouth=(.050, .018, .25))
    f.ridge(.56, .74, .110, "8fa8ba", mark=speck, count=8, sweep=.5)
    f.ridge(.36, .97, lambda s: .040 + .055 * smooth(.2, 1, s) * smooth(1.08, .9, s), "8fa8ba", under=True, mark=speck, count=22, sweep=.3, edge="d5a873")
    f.tail("8fa8ba", fork=.22, mark=speck, spread=.58)
    f.pair(.275, -.10, .110, "c2cfd4", wide=.032, down=.2)
    for s in (-1, 1):
        # Two long feelers, which are its belly fins.
        p = f.side(.33, -.85, s)[0]
        f.model.tube("core", [p, p + Vector((s * .012, -.060, .07)), p + Vector((s * .020, -.090, .20)), p + Vector((s * .024, -.085, .36))], [.0045, .0032, .0024, .0008], "b9c6c8", 8)
    f.save()


# --- Carp, goldfish and tench ---------------------------------------------------------------------

def carp(name, coat, fins, *, ray=None, dorsal=(.36, .78), feelers=2, deep=1.0, high=.095, fork=.36, shape=CARP, tail=None, long=.225, spread=.62, **also):
    f = Fish(name, shape, coat, deep=deep, mouth=(.065, -.020, -.12), eye=(.110, .36, .0140), gill=.250, **also)
    f.ridge(*dorsal, high if dorsal[1] - dorsal[0] < .2 else lambda s: high * smooth(-.10, .10, s) * (1 - .52 * smooth(.10, .40, s)), fins, ray=ray, count=15)
    f.ridge(.76, .86, .078, fins, ray=ray, under=True)
    f.tail(tail or fins, ray=ray, fork=fork, long=long, spread=spread)
    f.pair(.265, -.55, .105, fins, ray=ray, down=.45)
    f.pair(.440, -.88, .090, fins, ray=ray, down=.8, away=.45, wide=.032)
    for i in range(feelers):
        f.barbel(.030 + .016 * i, -.35 - .1 * i, (.55, -.80, .1), .030 + .016 * i, .0040, tone(fins, .85))
    return f


def maple():
    base = shade("7b6238", "b28f55", "e4cf9c", -.55, .50)
    carp("maple", lambda q: blend(base(q), "6f5733", .55 * scales(q, .043)), "94733f", ray="6f5330").save()


def honeydew():
    base = shade("6d7352", "a7a578", "ebe4c8", -.50, .45)
    carp("honeydew", lambda q: blend(base(q), "5f6347", .50 * scales(q, .036)), "85825f", ray="66644a", dorsal=(.44, .56), feelers=0, deep=.80, high=.110, broad=.95).save()


def lotus():
    base = shade("cf7f3c", "e09a50", "f3cf8c", -.55, .55)
    carp("lotus", lambda q: blend(base(q), "c4743a", .38 * scales(q, .042)), "e3a55e", ray="c17c3e", feelers=0, deep=1.12, broad=1.10, high=.120, fork=.42, long=.235, spread=.78).save()


def olive():
    base = shade("5a5a34", "85804a", "b9a866", -.55, .45)
    f = Fish("olive", CARP, lambda q: blend(base(q), "a39a58", .22 * scales(q, .015)), deep=.94, mouth=(.055, -.018, -.10), eye=(.105, .36, .0115), iris="c2683a", gill=.245)
    f.ridge(.44, .58, lambda s: .105 * sin(pi * min(1, .12 + s * .80)) ** .7, "5f5a3a", ray="46432d")
    f.ridge(.70, .80, lambda s: .080 * sin(pi * min(1, .12 + s * .80)) ** .7, "5f5a3a", ray="46432d", under=True)
    f.tail("5f5a3a", ray="46432d", fork=.03, spread=.48, long=.195)
    f.pair(.265, -.50, .105, "5f5a3a", ray="46432d", wide=.052)
    f.pair(.440, -.86, .095, "5f5a3a", ray="46432d", wide=.044, down=.8, away=.45)
    f.barbel(.045, -.30, (.5, -.85, .1), .020, .0032, "6b6340")
    f.save()


# --- Loaches and catfish --------------------------------------------------------------------------

def acorn():
    base = shade("8d7650", "b39a6d", "e8dabb", -.45, .45)
    loach("acorn", lambda q: blend(base(q), "6c573c", .75 * mottled(q, .034) * smooth(-.45, -.10, q.v)), "bfa679", mark=lambda c, s, f: blend(c, "7d6545", .65 * smooth(.2, .8, sin(f * 19)))).save()


def dusk():
    base = shade("7f6848", "ae8d60", "e4cfa4", -.40, .50)

    def coat(q):
        c = blend(base(q), "57452f", .70 * band(q.v - .16, .15, .4) * smooth(.12, .2, q.t))
        return blend(c, "6d563a", .45 * dusk_flecks(q))
    loach("dusk", coat, "a58356", deep=.84, broad=.86, barbels=5, long=.034, dorsal=(.58, .67, .050), mark=lambda c, s, f: blend(c, "6d563a", .5 * smooth(.3, .9, sin(f * 22 + s * 7)))).save()


dusk_flecks = dots(46, .0060, 12, -.35, .95, .10, .99)


def cress():
    base = shade("a3916a", "d0bd92", "efe5cb", -.45, .55)
    fine = dots(34, .0055, 4, .42, .72, .12, .99)

    def coat(q):
        # A row of large dark spots along its side is its mark.
        beat = (q.t * 15) % 1 - .5
        own = 1 - smooth(.72, 1.05, sqrt((beat / .30) ** 2 + ((q.v - .06) / .17) ** 2))
        c = blend(base(q), "66543a", .88 * own * smooth(.16, .20, q.t))
        c = blend(c, "7d6a49", .75 * fine(q))
        return blend(c, "66543a", .65 * smooth(.3, .8, sin(q.t * 90)) * smooth(.80, .90, q.v))
    loach("cress", coat, "c9b68c", deep=.86, broad=.72, barbels=3, long=.018, mark=lambda c, s, f: blend(c, "80694a", .6 * smooth(.3, .8, sin(f * 20)))).save()


def brick():
    base = shade("cf7f42", "dd9550", "f0cf98", -.70, .75)

    def coat(q):
        # Three dark wedges, broad on the back.
        bars = max(band(q.t - at - lean * q.v, w * (.72 + .34 * q.v), .16) for at, w, lean in ((.105, .046, -.010), (.360, .072, .020), (.720, .068, .030)))
        return blend(base(q), INK, .95 * bars)
    shape = ((.014, .036, .068, .106, .120, .100, .058, .040), (.024, .038, .054, .070, .074, .064, .044, .036), (.018, .034, .050, .062, .062, .050, .028, .015))
    f = Fish("brick", shape, coat, mouth=(.045, -.018, -.18), gill=.215, eye=(.110, .40, .0135), iris="c79a5a")
    f.ridge(.46, .60, .080, "9a4d35", ray="6d3529", mark=lambda c, s, u: blend(INK, c, smooth(.3, .6, u)))
    f.ridge(.74, .83, .062, "a65138", ray="6d3529", under=True)
    f.tail("c4623c", ray="963f2b", fork=.42, spread=.56)
    f.pair(.235, -.55, .085, "bd5738", ray="8d3e2c", wide=.028)
    f.pair(.540, -.85, .070, "bd5738", ray="8d3e2c", wide=.026, down=.8, away=.35)
    for i in range(3):
        f.barbel(.012 + .012 * i, -.35 - .2 * i, (.5 + .2 * i, -.85, -.35 + .3 * i), .030, .0032, "d9a368")
    f.save()


def cider():
    base = shade("665038", "8c7150", "e6d6af", -.52, .45)
    catfish("cider", lambda q: blend(base(q), "4f3e2e", .60 * mottled(q, .042, 1.4) * smooth(-.50, -.20, q.v)), "6d553d", ray="4d3c2d").save()


def blue():
    base = shade("5f7a8c", "93a9b3", "ece8dd", -.35, .50)
    catfish("blue", base, "7a8f9b", ray="5b6f7c", fork=.48, anal=(.50, .86, .070), skin="5b6a74", deep=.96).save()


# --- Trout and char -------------------------------------------------------------------------------

def frost():
    base, fleck = shade("6d7f66", "b0b8a6", "f0ead9", -.45, .42), dots(120, .0058, 21, .12, .98, .10, 1.0)

    def coat(q):
        c = blend(base(q), "c8837f", .68 * band(q.v - .02, .26, .8) * smooth(.06, .16, q.t))
        return blend(c, INK, .82 * fleck(q))
    spots = lambda c, s, f: blend(c, INK, .75 * smooth(.62, .85, sin(s * 34 + 1.6 * (floor(f * 6) % 2)) * sin(f * 19)))
    trout("frost", coat, "8a9179", ray="6c745f", mark=spots, lower="c4a28a").save()


def rain():
    base = shade("75603f", "b1955f", "ecd9a6", -.45, .45)
    black, red = dots(46, .0088, 31, .10, .95, .13, .97), dots(15, .0082, 8, -.18, .12, .28, .95, .2)

    def coat(q):
        c = blend(blend(base(q), "dcc794", .75 * max(black(q, 1.75), red(q, 1.75)) * smooth(.95, .6, q.v)), "3f342e", .90 * black(q))
        return blend(c, "b2482f", .92 * red(q))
    trout("rain", coat, "a1814e", ray="7b6140", fork=.06, mark=None, lower="b88d52").save()


def coral():
    base, worm = shade("4f5c42", "76805a", "d98a5c", -.52, .40), dots(38, .0080, 17, -.35, .40, .24, .97)
    red = dots(12, .0062, 5, -.25, .15, .30, .95, .2)

    def coat(q):
        c = blend(base(q), "c9c389", .75 * smooth(.55, .80, sin(q.z * 120 + 2.6 * sin(q.y * 95)) * .5 + .5) * smooth(.42, .60, q.v))
        c = blend(c, "cfc48c", .80 * worm(q))
        return blend(c, "bb4a3a", .85 * red(q))
    wavy = lambda c, s, f: blend(c, "3f4636", .7 * smooth(.2, .7, sin(f * 21 + 2.4 * sin(s * 13))))
    trout("coral", coat, "7d7f58", ray="595c42", lower="c25f42", lead="f6efdf", tail="83784f", mark=wavy, fork=.08).save()


def ice():
    base, pale = shade("5f7672", "93a59a", "e39a6c", -.45, .45), dots(46, .0080, 13, -.25, .60, .24, .97)
    trout("ice", lambda q: blend(base(q), "e6d3b4", .82 * pale(q)), "71827a", ray="56665f", lower="c4603f", lead="f8f2e4", fork=.32).save()


def snow():
    base, pale = shade("5d6f6c", "879590", "e9e4d6", -.50, .50), dots(95, .0078, 19, -.35, .95, .12, 1.0)
    trout("snow", lambda q: blend(base(q), "dcdccb", .80 * pale(q)), "7a8781", ray="5e6b66", lower="a98d74", lead="f3eee0", fork=.46,
          mark=lambda c, s, f: blend(c, "d4d5c6", .7 * smooth(.45, .75, sin(s * 30 + 1.6 * (floor(f * 5) % 2)) * sin(f * 16)))).save()


# --- Perch, sunfish and bass ----------------------------------------------------------------------

def barred(name, back, side, bar, low, high_fin, count, **also):
    base = shade(back, side, "efe6cf", -.45, .55)

    def coat(q):
        beat = (q.t - .27) * count / .72
        own = band((beat % 1) - .5, .24 - .16 * smooth(.2, -.75, q.v), .35) * smooth(.24, .30, q.t) * smooth(1.0, .97, q.t) * smooth(-.70, -.35, q.v)
        return blend(blend(base(q), tone(side, .82), .25 * scales(q, .022)), bar, .82 * own)
    f = Fish(name, PERCH, coat, mouth=(.105, .000, -.20), eye=(.120, .36, .0165), iris="c99a45", **also)
    spot = lambda c, s, u: blend(c, INK, .75 * smooth(.88, .96, s) * smooth(.8, .5, u))
    f.ridge(.28, .57, lambda s: .110 * smooth(-.15, .22, s) * (1 - .80 * smooth(.35, 1, s)), high_fin, ray=tone(high_fin, .7), count=12, spiny=1.1, mark=spot, lean=.35)
    f.ridge(.605, .78, .075, high_fin, ray=tone(high_fin, .7), count=9)
    f.ridge(.68, .80, .070, low, ray=tone(low, .72), under=True, count=7)
    f.tail(low if name == "lime" else high_fin, ray=tone(low, .72), fork=.26, long=.205)
    f.pair(.270, -.22, .095, "d2b887", wide=.034)
    f.pair(.335, -.84, .088, low, ray=tone(low, .72), wide=.030, down=.9, away=.35)
    return f


def perch():
    barred("perch", "7f7a3c", "c9b45c", "5b5a34", "cf8344", "a39a5a", 6.5).save()


def lime():
    barred("lime", "5f6b3e", "9aa05e", "414a33", "bf573a", "83885a", 6, deep=1.10).save()


def midnight():
    base = shade("56643f", "8f9b6b", "f0ead2", -.35, .50)

    def coat(q):
        side = band(q.v - .06 - .10 * sin(q.t * 61) * .5, .17 + .07 * sin(q.t * 43), .35) * smooth(.10, .16, q.t)
        return blend(blend(base(q), "46523a", .55 * mottled(q, .034, 2.0) * smooth(.30, .50, q.v)), "39402f", .85 * side)
    f = Fish("midnight", PERCH, coat, broad=1.18, belly=1.06, mouth=(.165, .004, -.24), eye=(.130, .46, .0155), iris="b88f45", gill=.265)
    fins, ray = "7d8258", "5b6042"
    f.ridge(.32, .55, lambda s: .066 * smooth(-.15, .3, s) * (1 - .70 * smooth(.45, 1, s)), fins, ray=ray, count=9, spiny=1.1, lean=.4)
    f.ridge(.565, .74, lambda s: .092 * sin(pi * min(1, .15 + s * .72)) ** .8, fins, ray=ray, count=9)
    f.ridge(.68, .80, lambda s: .078 * sin(pi * min(1, .15 + s * .72)) ** .8, fins, ray=ray, under=True, count=8)
    f.tail(fins, ray=ray, fork=.16, long=.205)
    f.pair(.295, -.25, .105, "a5a479", ray=ray)
    f.pair(.360, -.86, .085, "a5a479", ray=ray, wide=.030, down=.9, away=.35)
    f.save()


def ear(q, color, rim, high=.024, t=.232, v=.16):
    """The dark flap at the end of the gill cover."""
    d = sqrt(((q.t - t) * LONG / .024) ** 2 + ((q.v - v) * .125 / high) ** 2)
    return (smooth(1.18, .92, d), color) if not rim else (smooth(1.45, 1.20, d) * smooth(.80, 1.0, d) * smooth(t - .01, t + .012, q.t), rim)


def flap(c, q, rim=None, **also):
    if rim:
        k, r = ear(q, None, rim, **also)
        c = blend(c, r, .95 * k)
    k, ink = ear(q, INK, None, **also)
    return blend(c, ink, .95 * k)


def sun():
    base, orange = shade("6e8468", "a3b089", "e0a35c", -.40, .55), dots(80, .0088, 41, -.75, .75, .27, .97)

    def coat(q):
        c = blend(base(q), "cf8a4c", .72 * orange(q))
        # Wavy blue lines over the cheek.
        c = blend(c, "6fa3a8", .80 * smooth(.35, .75, sin(q.y * 150 + 3.2 * sin(q.z * 42))) * smooth(.245, .215, q.t) * smooth(.05, .08, q.t) * smooth(.35, .10, q.v))
        return flap(c, q, "c4503a")
    sunfish("sun", coat, "9a9a64", ray="6f7550", mark=lambda c, s, f: blend(c, "c79a5a", .45 * smooth(.5, .8, sin(f * 16) * sin(s * 40))), pale="cdb98a", iris="b5613c").save()


def mango():
    base = shade("4f6651", "839a7c", "dba058", -.42, .50)

    def coat(q):
        bars = band((q.t * 9.0) % 1 - .5, .20, .5) * smooth(.28, .34, q.t) * smooth(-.45, -.05, q.v)
        c = blend(base(q), "4a5f4c", .55 * bars)
        c = blend(c, "6f93ad", .65 * smooth(.0, -.5, q.v) * smooth(.235, .20, q.t))
        return flap(c, q)
    rear = lambda c, s, f: blend(c, INK, .75 * smooth(.76, .82, s) * smooth(.94, .88, s) * smooth(.65, .35, f))
    f = sunfish("mango", coat, "7f8c67", ray="5c6a51", mark=rear, pale="c8b98c", iris="a8583c", deep=1.02)
    f.save()


def pumpkin():
    base = shade("5c7566", "8aa189", "dd8650", -.18, .55)

    def coat(q):
        c = blend(base(q), "c87a4c", .50 * pumpkin_dots(q))
        c = blend(c, "6fa0a6", .75 * smooth(.45, .8, sin(q.y * 140 + 2 * sin(q.z * 36))) * smooth(.20, .17, q.t) * smooth(.04, .07, q.t) * smooth(.25, .05, q.v))
        # Its flap is the longest of all.
        d = sqrt(((q.v - .17) / .125) ** 2 + ((q.t - .262) / .056) ** 2)
        return blend(c, INK, .95 * smooth(1.15, .92, d))
    sunfish("pumpkin", coat, "c08a56", ray="93643f", deep=.86, pale="d6b482", iris="b5613c").save()


pumpkin_dots = dots(60, .0078, 23, -.30, .60, .30, .97)


def violet():
    base = shade("66786c", "b3bfae", "f0ebdc", -.55, .60)

    def coat(q):
        return blend(blend(base(q), "4b5650", .80 * mottled(q, .024, .7) * smooth(-.75, -.30, q.v) * smooth(.16, .28, q.t)), "4b5650", .5 * smooth(.45, .75, q.v))
    net = lambda c, s, f: blend(c, "dadfce", .62 * smooth(.45, .75, sin(s * 44 + 1.6 * (floor(f * 6) % 2)) * sin(f * 19)))
    shape = ((.016, .036, .078, .138, .172, .150, .074, .040), (.024, .054, .100, .142, .160, .140, .070, .040), DISC[2])
    f = Fish("violet", shape, coat, mouth=(.125, .012, -.42), eye=(.125, .34, .0195), iris="b9a05c")
    for under in (False, True):
        f.ridge(.42 if not under else .50, .85, lambda s: .125 * smooth(-.15, .55, s) * (1 - .55 * smooth(.72, 1, s)), "6d7a6c", ray="4b5650", under=under, count=15, spiny=.38, mark=net, lean=.42, sweep=.35)
    f.tail("6d7a6c", ray="4b5650", fork=.14, mark=net, spread=.64, long=.205)
    f.pair(.285, -.12, .115, "b7bda6", wide=.034, down=.3)
    f.pair(.350, -.82, .095, "83907f", ray="5b675e", wide=.028, down=.9, away=.3)
    f.save()


# --- Fish with a spine, that swim in the gardens ----------------------------------------------------

def _line(y, *zs):
    return [(y, z) for z in zs]


def arctic_char():
    base, pale = shade("5f7672", "93a59a", "d9774a", -.45, .45), dots(46, .0080, 13, -.25, .60, .24, .97)
    trout("arctic_char", lambda q: blend(base(q), "e6d3b4", .82 * pale(q)), "71827a", ray="56665f", lower="c4603f", lead="f8f2e4", fork=.32, deep=.88).swim(
        "arctic_char", _line(.20, -.70, -.56, -.38, -.18, .03, .22, .38, .52, .62), 3, .20)


def salmon():
    """A male on his way to spawn: red, with a green head and hooked jaws."""
    base, head = shade("9a3430", "bd4537", "c9604a", -.55, .55), shade("4f6246", "6b7d58", "cfcaa6", -.35, .45)
    fine = dots(40, .0050, 17, .45, .95, .26, .95)

    def coat(q):
        c = blend(base(q), "6b2a2c", .35 * scales(q, .021) + .6 * fine(q))
        return blend(head(q), c, smooth(.205, .285, q.t + .03 * q.v))
    f = trout("salmon", coat, "9a3a33", ray="6f2a2b", deep=.98, mouth=(.150, -.004, -.10), gill=.215, fork=.12, gill_ink="55603f")
    m, y = f.model, MIDDLE
    m.tube("core", [Vector((0, y + .006, NOSE + .045)), Vector((0, y + .004, NOSE - .010)), Vector((0, y - .006, NOSE - .038)), Vector((0, y - .024, NOSE - .048))], [.026, .019, .011, .003], "6b7d58", 16, .66, side=(1, 0, 0))
    m.tube("core", [Vector((0, y - .022, NOSE + .055)), Vector((0, y - .026, NOSE + .004)), Vector((0, y - .022, NOSE - .020)), Vector((0, y - .010, NOSE - .030))], [.020, .014, .009, .003], "a9ab84", 16, .66, side=(1, 0, 0))
    f.swim("salmon", _line(.30, -1.04, -.82, -.55, -.25, .05, .32, .56, .76, .90), 3, .30)


def queen_parrotfish():
    teal, blue, orange, yellow = "4f9ea3", "5079b5", "d9936f", "dcc56c"
    base = shade("4a8794", teal, "7ab59b", -.60, .60)
    shape = ((.030, .056, .084, .108, .114, .096, .058, .046), (.030, .056, .084, .104, .108, .092, .056, .046), (.026, .042, .056, .064, .062, .050, .030, .017))

    def coat(q):
        # Big scales, each with a rosy edge, and blue and orange lines round its mouth and eye.
        c = blend(base(q), orange, .55 * scales(q, .046) * smooth(-.9, -.5, q.v))
        face = blend(teal, blue, .55)
        for low, lean in ((.010, .10), (-.022, .06)):
            face = blend(face, orange, .85 * band(q.y - low - lean * q.t * LONG, .0052, .4) * smooth(.30, .22, q.t))
        return blend(face, c, smooth(.20, .26, q.t))
    f = Fish("queen_parrotfish", shape, coat, mouth=(.050, -.008, -.10), gill=.235, eye=(.135, .44, .0165), iris="d98f4f")
    f.ridge(.27, .84, lambda s: .058 * smooth(-.12, .10, s) * (1 - .35 * smooth(.75, 1, s)), "c98d6c", ray=blue, count=16, edge=blue, lean=.55)
    f.ridge(.54, .84, lambda s: .056 * smooth(-.15, .14, s) * (1 - .35 * smooth(.75, 1, s)), "c98d6c", ray=blue, under=True, count=10, edge=blue, lean=.55)
    # The tail ends in a point above and one below.
    f.tail(blue, ray="3f6190", fork=.42, spread=.50, long=.235, mark=lambda c, s, u: blend(c, yellow, .75 * smooth(.26, .34, abs(s - .5)) * smooth(.46, .40, abs(s - .5))))
    f.pair(.265, .02, .118, "7ab3b8", ray=blue, wide=.034, down=.12, edge=blue)
    f.pair(.330, -.84, .090, "c98d6c", ray=blue, wide=.026, down=.9, away=.3)
    # A beak of fused teeth.
    m, y = f.model, MIDDLE - .008
    m.tube("core", [Vector((0, y + .008, NOSE + .030)), Vector((0, y + .008, NOSE - .006)), Vector((0, y + .001, NOSE - .020))], [.023, .019, .005], "e6dcc0", 14, .72, side=(1, 0, 0))
    m.tube("core", [Vector((0, y - .012, NOSE + .030)), Vector((0, y - .011, NOSE - .004)), Vector((0, y - .005, NOSE - .015))], [.020, .016, .004], "d3c9ad", 14, .72, side=(1, 0, 0))
    f.swim("queen_parrotfish", _line(.35, -.86, -.68, -.46, -.22, .04, .27, .47, .62, .72), 3, .35)


ALL = [minnow, perch, petal, sun, maple, frost, blush, melon, acorn, ice, iris, mango, cider, pearl, sprout, lagoon, russet, dusk, lotus, lime, pumpkin, silver, cress, coral, plum, midnight, daffodil,
       blue, olive, snow, rain, honeydew, brick, violet, arctic_char, salmon, queen_parrotfish]
