"""Build the firs, pines and cypresses with python -B tools/models/conifers.py.

Needles grow as soft sprays on real boughs: flat cards that foliage.gdshader cuts to a feathered
outline. UV2 runs along (x) and across (y) each card, and is (0, 0) on solid wood. Every tree is
1 high. Several shapes of each keep neighbors from looking alike, and the "far" ones are light
enough to fill the woods around a garden. Then run finish.py for the trunks.

Keep generate_lods off in their .import files: Godot's own simplifying drops the small sprays near
the top first and leaves a bare pole.
"""
from math import cos, pi, sin, sqrt, tan, tau, radians
from random import Random
from garden_kit import OUT, O, Y, Model, add, cross, mul, paint, sub, unit
from woodland import Canopy, radial

NEEDLES = (.93, 1, .9)
# New growth at the tips leans toward moss.
FRESH = (1, 1, .74)
# Multiplied by the tree's green this comes out as dark bark.
WOOD = (1, .6, .66)


def mix(a, b, f):
    return tuple(x+(y-x)*f for x, y in zip(a, b))


def smooth(a, b, x):
    t = min(1, max(0, (x-a)/(b-a)))
    return t*t*(3-2*t)


class Needles(Canopy):
    def __init__(self, seed, far=False):
        super().__init__()
        self.rng = Random(seed)
        # Straight cards do for trees that are only seen from far away.
        self.is_far = far

    def spray(self, root, along, up, length, width, facing, shade=(.7, 1), fall=.5, sway=.5,
              droop=.12, fold=.14, fresh=.4, rows=3):
        """One card from "root". It droops along its length and folds down from its midrib."""
        rows = 2 if self.is_far else rows
        along = unit(along)
        side = unit(cross(along, up))
        up = cross(side, along)
        tint = self.rng.uniform(.93, 1.05)
        first = len(self.points)
        for i in range(rows):
            f = i/(rows-1)
            middle = add(root, mul(along, f*length), mul(up, -droop*length*f*f))
            color = mul(mix(NEEDLES, FRESH, fresh*smooth(.55, 1, f)), (shade[0]+(shade[1]-shade[0])*f)*tint)
            for u in (-1, 0, 1):
                v = self.point(add(middle, mul(side, u*width), mul(up, -abs(u)*fold*width*2)),
                               tuple(min(1, c) for c in color))
                self.facing[v] = unit(add(facing, mul(side, u*.22), mul(along, (f-.4)*.3)))
                self.blades.append((.12+.86*f, .5+.48*u))
        for i in range(rows-1):
            for j in (0, 1):
                a = first+i*3+j
                self.faces.extend([(a, a+1, a+3), (a+3, a+1, a+4)])
        self.mark(fall, sway)

    def wood(self, path, shade, sides=5, fall=.5, sway=.3):
        """Path rows are (point, radius)."""
        self.sweep([(p, r, 1) for p, r in path], "ffffff", sides,
                   (1, 0, 0) if abs(unit(sub(path[1][0], path[0][0]))[1]) > .9 else Y)
        for i in range(len(self.blades), len(self.points)):
            self.colors[i] = mul(WOOD, shade)
            self.blades.append((0, 0))
        self.mark(fall, sway)


def spire(name, seed, whorls, boughs, width, droop=22, ragged=.1, far=False, bushy=False):
    """Whorls of boughs that sweep down and lift at the tips, closing to a slender leader.

    A bushy one is a pine: fewer and wider tiers, and boughs that end in upturned brushes."""
    m = Needles(seed, far)
    rng = m.rng
    big = 1.55 if far else 1
    for i in range(whorls):
        t = i/(whorls-1)
        y = .035+.87*(1-(1-t)**1.32)
        # The lowest boughs are shaded out and a little shorter.
        reach = width*(1-y)**.97*(.9+.1*smooth(0, .12, t))+.008
        count = max(4, round(boughs*(1-.38*t)))
        turn = i*2.4+rng.uniform(-.2, .2)
        rise = -droop+(droop+34)*smooth(.45, 1, t)
        least = .034 if far else .032-.018*smooth(.65, 1, t)
        short = 1 if far else 1-.6*smooth(.7, 1, t)
        # Small boughs high up need no bend in each spray.
        rows = 3 if t < .4 and not bushy else 2
        gap = 1.2/whorls*(1-.55*t)
        for k in range(count):
            a = turn+tau*(k+rng.uniform(-.17, .17))/count
            r = reach*rng.uniform(1-ragged*1.5, 1+ragged)
            level = y+rng.uniform(-.013, .013)
            slope = tan(radians(rise+rng.uniform(-5, 5)))
            lift = (.38 if bushy else .30)*(1-t)

            def at(s):
                return radial(a, r*s, level+slope*r*s+lift*r*s**3)

            out, across = radial(a), radial(a+pi/2)
            fall = rng.uniform(.1, .9)
            # Light gathers on the outer half of a bough. Its underside stays cool, never black.
            sky = unit(add(mul(out, .62), mul(Y, .62)))
            under = unit(add(mul(out, .8), mul(Y, -.34)))
            if not far or i < 3:
                m.wood([(at(0), .0095*(1-.6*t)), (at(.45), .006*(1-.6*t)), (at(.92), .0012)], .8, 4 if far else 5 if t < .3 else 3, fall)
            stations = [.42, .8] if far else ([.3, .52, .73, .92] if r > .09 else [.34, .6, .86])
            for j, s in enumerate(stations):
                axis = unit(sub(at(s+.05), at(s-.05)))
                size = max(least, (min(r, .22) if bushy else r)*(.66-.26*s))*big
                shade = (.60+.22*s, .80+.2*s)
                for side in (-1, 1):
                    spread = rng.uniform(.75, 1.02)*(1.1-.35*s)
                    along = add(mul(axis, cos(spread)), mul(across, side*sin(spread)), mul(Y, -.1))
                    m.spray(at(s), along, Y, size*rng.uniform(.88, 1.12), size*.27,
                            unit(add(sky, mul(across, side*.3))), shade, fall, .3+.5*s, rng.uniform(.1, .24), rows=rows)
                # Short shoots cover the wood from above, and longer ones hang like a fringe below.
                if j % 2 == 0:
                    m.spray(at(s-.12), add(axis, mul(Y, .3)), Y, size*1.05, size*.29, sky, shade, fall, .3+.5*s, .2, rows=rows)
                m.spray(at(s), add(mul(axis, .62), mul(Y, -.8), mul(across, rng.uniform(-.5, .5))), out,
                        max(gap*1.15, size*.62)*short*(1.2 if far else 1), max(gap*.36, size*.2)*short, under, (.58+.1*s, .74+.16*s),
                        fall, .3+.5*s, -.1, fresh=.1, rows=2)
            if t > .3 and not far:
                # Inner shoots close the gaps in front of the trunk.
                m.spray(at(.05), add(out, mul(Y, -.35), mul(across, rng.uniform(-.5, .5))), Y, max(gap, r*.62),
                        max(gap, r*.62)*.3, unit(add(out, mul(Y, .1))), (.48, .7), fall, .3, .3, fresh=0, rows=2)
            if bushy:
                # Brushes of long needles, on the end of the bough and on its shoulders.
                for s, side in ((.96, 0),) if far else ((.97, 0), (.7, -1), (.7, 1)):
                    root = add(at(s), mul(across, side*r*.26))
                    axis = add(unit(sub(at(1), at(.85))), mul(across, side*.5), mul(Y, .2))
                    size = max(least*1.3, min(r, .19)*(.40 if side else .46))*(1.25 if far else 1)
                    for n in range(3 if far else 5):
                        b = n*tau/(3 if far else 5)+a
                        swing = add(mul(across, cos(b)), mul(Y, sin(b)))
                        m.spray(root, add(unit(axis), mul(swing, .62)), out, size*rng.uniform(.88, 1.1), size*(.24 if far else .19),
                                unit(add(sky, mul(swing, .75))), (.74+.1*sin(b), .92+.08*sin(b)), fall, .85, .04, fresh=.55, rows=2)
            tip = max(least, r*.44)*(1.2 if far else 1)
            m.spray(at(.78), sub(at(1), at(.8)), Y, tip, tip*.26, sky, (.84, 1), fall, .85, -.05, fresh=.7)
    # A dark, ragged heart behind the boughs. It starts above the lowest ones, which stay open from below.
    first = len(m.points)
    m.profile(O, [(y, width*(1-y)*r, 1) for y, r in ((.2, .06), (.21, .13), (.4, .15), (.6, .16), (.8, .14), (.9, .05))],
              "ffffff", 7 if far else 11, deform=lambda p, t, i, c: ((p[0]*(1+.18*sin(3*t+i*2)), p[1]+.02*sin(5*t+i), p[2]*(1+.18*sin(3*t+i*2))), c))
    for v in range(first, len(m.points)):
        x, y, z = m.points[v]
        m.colors[v] = mul(WOOD, .5)
        m.facing[v] = unit(add(unit((x, 0, z)), (0, -.12, 0)))
        m.blades.append((0, 0))
    m.mark(.5, .25)
    for k in range(3):
        m.spray((0, .87, 0), add(Y, radial(k*tau/3, .05)), radial(k*tau/3), .14, .013, unit(add(radial(k*tau/3), mul(Y, .5))),
                (.8, 1), .5, .9, .03, fresh=.6)
    if far:
        m.wood([((0, .0, 0), .021), ((0, .5, 0), .013), ((0, .95, 0), .003)], .5, 6)
    m.export(name)


def cypress(name, seed, radius, plumes, cards, far=False):
    """Plumes of upright sprays round a dark heart, closing to one soft point."""
    m = Needles(seed, far)
    rng = m.rng
    outline = [(.03, .50), (.07, .74), (.15, .95), (.30, 1), (.46, .97), (.60, .84), (.74, .64),
               (.86, .40), (.94, .2), (1, .05)]

    def girth(y):
        y = min(1, max(.03, y))
        (a, r), (b, s) = next((p, q) for p, q in zip(outline, outline[1:]) if p[0] <= y <= q[0])
        return radius*(r+(s-r)*smooth(a, b, y))

    def ridge(t, y):
        # Each plume winds up a little and swells at its own height.
        return cos(plumes*t+3.1*y+seed)*.6+.4*cos(3*t-y*9+seed)

    def middle(y):
        return .012*sin(y*5+seed)

    def flute(p, t, i, c):
        x, y, z = p
        # The sweep winds the other way round from radial().
        f = 1+.2*ridge(-t, y)
        return (x*f+middle(y), y, z*f), c

    first = len(m.points)
    m.profile(O, [(y, girth(y)*.78, 1) for y in (.03+.91*i/(9 if far else 20) for i in range(10 if far else 21))], "ffffff", 12 if far else 28, deform=flute)
    for v in range(first, len(m.points)):
        m.colors[v] = mul(NEEDLES, .58)
        m.blades.append((0, 0))
    m.mark(.5, .3)
    m.wood([((0, -.03, 0), .026), ((0, .015, 0), .017), ((middle(.1), .1, 0), .015)], .6, 7, sway=0)
    for i in range(cards):
        f = (i+.5)/cards
        # Even cover needs more of them where the tree is widest.
        y = .035+.86*(f**1.12)
        t = i*2.39996+rng.uniform(-.2, .2)
        crest = ridge(t, y)
        r = girth(y)*(1+.2*crest)
        length = rng.uniform(.046, .074)*(1-.25*y)*(2.3 if far else 1)
        lean = radians(rng.uniform(2, 8)-9*smooth(.5, .95, y))
        out, across = radial(t), radial(t+pi/2)
        # The lowest sprays spill over the foot.
        spill = 1-smooth(.03, .10, y)
        along = add(mul(Y, cos(lean)-.15*spill), mul(out, sin(lean)+.15*spill), mul(across, rng.uniform(-.2, .2)))
        root = add((middle(y), y-length*.36, 0), mul(out, r*.80))
        steep = (girth(y-.05)-girth(y+.05))/.1
        facing = unit(add(out, mul(across, .5*sin(plumes*t+3.1*y+seed)), (0, .12+steep*1.4, 0)))
        shade = .80+.17*crest+.06*y
        m.spray(root, along, out, length, length*(.30 if far else .27), facing, (shade*.76, min(1, shade*1.1)),
                .1+.8*rng.random(), .15+.5*y, .1, fresh=.3, rows=2)
    for k in range(6):
        out = radial(k*tau/6+.3)
        m.spray(add((middle(.9), .875+.012*(k % 3), 0), mul(out, .006)), add(Y, mul(out, .055)), out, .105, .02,
                unit(add(out, mul(Y, .4))), (.8, 1), .5, .7, .08, fresh=.4)
    m.export(name)


def trunk(name, color, girth):
    m = Model()

    def bark(p, t, i, c):
        x, y, z = p
        root = max(0, 1-y/.075)**1.6
        f = 1+.05*sin(9*t+y*31)+.035*sin(5*t-y*17)+root*(.32+.42*cos(5*t+.6))
        return (x*f*girth, y, z*f*girth), mul(c, 1+.07*sin(9*t+y*31)-.12*root*max(0, -cos(5*t+.6)))

    m.profile(O, [(-.05, .046, .62), (0, .040, .72), (.022, .034, .84), (.055, .0295, .92), (.12, .027, .97), (.3, .0225, 1),
                  (.55, .015, .95), (.8, .0075, .9), (.95, .002, .85)], color, 20, deform=bark)
    # What is left of boughs that the shade took.
    for i in range(6):
        a, y = i*2.4+.5, .085+.021*i
        m.sweep([(radial(a, .014*girth, y-.004), .0058, .8), (radial(a, .034, y+.001), .0036, .95), (radial(a+.06, .052+.007*(i % 3), y-.006), .0016, 1.05)],
                color, 6, Y)
    m.save("woodland/"+name)


if __name__ == "__main__":
    spire("fir_full", 3, 15, 8, .235)
    spire("fir_slim", 11, 16, 7, .19, droop=30)
    spire("fir_old", 29, 13, 7, .235, droop=27, ragged=.22)
    spire("fir_far", 3, 10, 6, .225, ragged=.14, far=True)
    spire("fir_far_slim", 17, 11, 6, .185, droop=27, ragged=.2, far=True)
    trunk("fir_trunk", "7b6655", 1)
    spire("pine_full", 7, 13, 9, .295, droop=19, ragged=.12, bushy=True)
    spire("pine_wide", 19, 12, 10, .33, droop=20, ragged=.15, bushy=True)
    spire("pine_old", 37, 12, 9, .30, droop=23, ragged=.18, bushy=True)
    spire("pine_far", 7, 9, 7, .295, droop=19, ragged=.14, far=True, bushy=True)
    spire("pine_far_wide", 19, 8, 8, .325, droop=20, ragged=.18, far=True, bushy=True)
    trunk("pine_trunk", "8a6048", 1.2)
    cypress("cypress_slim", 2, .078, 7, 880)
    cypress("cypress_full", 9, .093, 8, 940)
    cypress("cypress_far", 5, .084, 7, 120, far=True)
