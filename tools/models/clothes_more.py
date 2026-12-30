"""Build the later clothes in data/clothes.json: tops, pants, shoes and sunglasses.
Run with Python 3.10+, then finish.py with -- clothes. The first pieces, and the tools that all of
them share, are in clothing.py. Hats are in hats.py.
"""
from math import cos, exp, pi, sin, sqrt, tau

from clothing import ARMPIT, WHITE, Garment, blend, strap, top
from hats import outward, squash
from kit.core import DOWN, O, X, Y, Z, Model, add, cross, mix, mul, paint, smooth, sub, unit
from kit.palette import CREAM
from kit.place import bend
from kit.shapes import ball, hoop, sheet

BRASS = "d9a552"
# From one row of a top to the next, so that stripes fall on whole rows.
ROW = (.728-.548)/14


def rows_below(count):
    """The height of a hem this many rows below the armpit."""
    return ARMPIT-ROW*count


def drape(t, y, low=.52, deep=.16, size=1.0):
    fall = max(0, min(1, (low-y)/deep))
    pull = .012*sin(22*y+3.2*cos(t)**2)*exp(-((y-.5)/.06)**2)*(.25+.75*abs(cos(t)))
    return (.022*sin(5*t+.8+5*y)+.013*sin(8*t-9*y))*(.45+fall)*size+pull, .007*sin(2*t+.6)*fall


def front_of(body, lift=0.0):
    """How deep the front of a top is at x and y."""
    def at(x, y):
        r = blend(body, y)[0]+lift
        return -sqrt(max(0, r*r-x*x))*.91
    return at


def button(m, at, out, r=.0125, color=CREAM):
    m.profile(at, [(-.003, r*.9, .75), (.002, r, .95), (.0055, r*.9, 1.06), (.0062, r*.62, .98), (.0045, r*.45, .84), (.0045, r*.05, .84)], color, 18, unit(out), ref=Y)
    for s in (-1, 1):
        ball(m, add(at, mul(unit(out), .005), (s*r*.24, 0, 0)), (r*.13, r*.13, r*.08), "7d5a45", 0)


# --- Tops ------------------------------------------------------------------------------------

def checked_shirt():
    """Flannel with a soft check, an open placket and rolled sleeves."""
    body = [(rows_below(16), .285, .98), (.375, .286, 1), (.44, .279, .99), (.52, .268, 1), (.60, .256, 1), (.655, .245, 1), (.70, .219, .99), (.735, .180, .92)]

    def shade(i, y):
        # Broad bands up and down and across. They are darkest where they cross.
        k = ((y-ARMPIT)/ROW) % 8
        across = 1 if k < 3.5 else 0
        return -.20*across-.20*(1 if i % 8 < 4 else 0)

    def trim(i, y):
        k = round((y-ARMPIT)/ROW) % 8
        return .62 if k == 5 or i % 8 == 6 else 0.0

    def sleeve_shade(j, d):
        return -.20*(1 if j % 8 < 4 else 0)-.20*(1 if (d/.0125) % 8 < 3.5 else 0)
    sleeve = [(.074+.0125*k, .100+.006*min(1, k/3), min(1, .16+.13*k), 1) for k in range(8)]
    sleeve += [(.172, .104, 1, .8), (.170, .113, 1, .95), (.176, .118, 1, 1.04), (.19, .118, 1, 1.03), (.206, .1165, 1, 1.02), (.213, .113, 1, .92), (.209, .102, 1, .62), (.19, .094, 1, .5), (.17, .088, 1, .45)]
    top("checked_shirt",
        [(.366, .225, .45), (.352, .268, .55), (.340, .279, .74), (.337, .284, .95)], body,
        [(.742, .176, .8), (.746, .168, .7)],
        sleeve, lambda t, y: drape(t, y), trim, lambda d: (lambda j: .62 if j % 8 == 6 and d < .165 else 0.0),
        untangle, shade=shade, sleeve_shade=sleeve_shade)

    m = Garment()
    at = front_of(body, .004)
    # A double strip of cloth down the front carries the buttons.
    first = len(m.faces)

    def placket(u, v):
        a = tau*v
        c, s = cos(a), sin(a)
        x = .024*abs(c)**.4*(1 if c > 0 else -1)
        y = .345+.385*u
        return (x, y, at(x, y)-.004-.006*s)
    sheet(m, 34, 20, placket, lambda u, v: paint(WHITE, .82+.2*max(0, sin(tau*v))-(.16 if .7 < abs(cos(tau*v)) < .9 else 0)))
    outward(m, first)
    # A soft collar that folds open.
    for s in (-1, 1):
        first = len(m.faces)

        def wing(u, v, s=s):
            # From the back of the neck to a point beside the placket.
            a = pi*(1.5-u*.94)
            b = tau*v
            wide = .5+.5*cos(b)
            point = smooth(.68, 1, u)
            drop = wide*(.052+.030*point)
            r = .172+wide*(.040+.016*point)
            return (s*-r*cos(a)*(1-.10*point), .768-drop-.018*u*u+.0055*sin(b), -r*sin(a)*.93-.020*point*wide-.012*point)
        sheet(m, 26, 18, wing, lambda u, v: paint(WHITE, .86+.16*sin(tau*v)-(.14 if .86 < (.5+.5*cos(tau*v)) < .97 else 0)))
        outward(m, first)
    # A pocket with a flap.
    for y, tall, wide, lift in ((.548, .040, .043, .004), (.585, .014, .046, .010)):
        first = len(m.faces)

        def pocket(u, v, y0=y, tall=tall, wide=wide, lift=lift):
            a, r = tau*v, sin(pi*u/2)
            c, s = cos(a), sin(a)
            k = (abs(c)**6+abs(s)**6)**(-1/6)
            x, y = -.108+wide*c*k*r, y0+tall*s*k*r
            return (x, y, at(x, y)-.001-lift*(1-r**10))
        sheet(m, 10, 40, pocket, lambda u, v: paint(WHITE, 1-(.17 if .80 < sin(pi*u/2) < .92 else 0)-.12*u**14))
        outward_front(m, first)
    m.save_trimmed("checked_shirt_collar")

    m = Model()
    for y in (.40, .475, .55, .625):
        button(m, (0, y, at(0, y)-.010), DOWN)
    button(m, (-.108, .580, at(-.108, .580)-.012), (-.4, 0, -1), .009)
    m.save("clothes/checked_shirt_buttons")


def untangle(m):
    """Turns the diagonals of squares where two lines of trim cross, which would fill in the corners."""
    def high(k):
        return m.trim.get(k, 0) > .5

    def long(a, b):
        return sum((p-q)**2 for p, q in zip(m.points[a], m.points[b]))
    edges = {}
    for n, f in enumerate(m.faces):
        for i in range(3):
            edges[f[i], f[(i+1) % 3]] = n, f[(i+2) % 3]
    turned = set()
    for (p, q), (n, r) in edges.items():
        if (q, p) not in edges or not (high(p) and high(q)):
            continue
        o, s = edges[q, p]
        if n in turned or o in turned or high(r) == high(s) or long(p, q) < max(long(p, r), long(q, r), long(p, s), long(q, s)):
            continue
        m.faces[n], m.faces[o] = (r, p, s), (r, s, q)
        turned |= {n, o}


def outward_front(m, first):
    """Turns the faces since "first" towards the front."""
    total = 0
    for f in m.faces[first:]:
        a, b, c = (m.points[k] for k in f)
        total += cross(sub(b, a), sub(c, a))[2]
    if total > 0:
        m.faces[first:] = [f[::-1] for f in m.faces[first:]]


def striped_jersey():
    """A sailor's jersey with a wide neck."""
    def stripe(y):
        # Two rows of ground and one of stripe out of every four, below the shoulders.
        k = round((y-ARMPIT)/ROW) % 4
        return 1.0 if k == 0 and y < .70 else .12

    def at_arm(i, y):
        """The stripes stop just before the seam of the sleeve."""
        return min(abs(i-40), i, 80-i) <= 5 and ARMPIT-.002 < y < .73

    def fold(t, y):
        if y < .372:
            return .010*cos(40*t), 0
        return drape(t, y, size=.8)
    body = [(rows_below(15), .280, 1), (.38, .284, 1), (.44, .280, 1), (.52, .268, 1), (.60, .256, 1), (.655, .245, 1), (.70, .220, .99), (.735, .182, .94)]
    sleeve = [(.074, .100, .16, 1)]
    for k in range(1, 15):
        d = .074+.0125*k
        sleeve.append((d, .106-.032*smooth(.12, .245, d), min(1, .16+.15*k), 1))
    sleeve += [(.255, .071, 1, .84), (.258, .076, 1, 1), (.268, .0765, 1, 1.03), (.277, .073, 1, .95), (.276, .06, 1, .68), (.268, .05, 1, .55)]

    def bands(d):
        k = round((d-.074)/.0125) % 4
        return 1.0 if k == 2 and d < .245 else .12
    top("striped_jersey",
        [(.374, .21, .45), (.360, .262, .55), (.350, .272, .74), (.347, .279, .95)], body,
        [(.739, .186, 1), (.750, .188, 1.04), (.759, .182, 1.05), (.763, .172, .98), (.760, .162, .76), (.748, .154, .5)],
        sleeve, fold, lambda i, y: 0.0 if y > .736 else .12 if at_arm(i, y) or y < .366 else stripe(y), bands)


def knit_vest():
    """A cabled vest over a linen shirt, whose sleeves and collar take the trim color."""
    def fold(t, y):
        if y < .378:
            return .022*cos(40*t), 0
        if y > .70:
            return 0, 0
        d = 0
        return .005*cos(40*t), 0
    body = [(rows_below(15), .281, .97), (.372, .283, .9), (.386, .292, .98), (.42, .290, 1), (.46, .285, 1), (.52, .276, 1), (.60, .262, 1), (.655, .248, 1), (.70, .221, .98), (.735, .180, .92)]

    def neck(t, y):
        """Below zero inside the opening, and how far from its edge otherwise."""
        x = blend(body, y)[0]*cos(t)
        if sin(t) < 0:
            return y*-1+.722
        return .606+.98*abs(x)-y if abs(x) < .16 else .722-y

    def trim(i, y):
        t = tau*i/80
        return max(0, min(1, .5-9*neck(t, y)))

    def shade(i, y):
        d = neck(tau*i/80, y)
        return -.18 if 0 < d < .007 else .07 if d < .03 and d > 0 else -.03 if d <= 0 else 0
    sleeve = [(.074, .104, .16, 1), (.083, .111, .2, 1.05), (.094, .110, .26, 1.02), (.099, .1015, .3, .74), (.105, .099, .38, .92)]
    for k in range(1, 10):
        d = .105+.0125*k
        sleeve.append((d, .100+.004*sin(pi*k/9)-.018*smooth(.17, .22, d), min(1, .38+.12*k), 1))
    sleeve += [(.222, .075, 1, .82), (.226, .080, 1, .98), (.240, .082, 1, 1.02), (.262, .081, 1, 1.03), (.271, .077, 1, .95), (.270, .063, 1, .68), (.262, .052, 1, .55)]
    top("knit_vest",
        [(.372, .20, .45), (.356, .258, .55), (.347, .268, .72), (.346, .277, .92)], body,
        [(.739, .170, .84), (.745, .160, .7)],
        sleeve, fold, trim, lambda d: 0.0 if d < .097 else 1.0, shade=shade)

    # Plaits that stand on the knitting, in front and behind.
    m = Model()
    for way in (1, -1):
        for x in (-.155, -.075, .075, .155) if way > 0 else (-.15, -.05, .05, .15):
            high = (.590+.98*abs(x) if way > 0 else .70)-.012
            high = min(high, .685-.25*abs(x))
            for strand in (0, 1):
                path = []
                count = 44
                for k in range(count+1):
                    y = .384+(high-.384)*k/count
                    turn = (y-.384)/.030*pi+strand*pi
                    u = x*(1-.35*smooth(.56, .70, y))+.0135*sin(turn)
                    r = blend(body, y)[0]
                    z = -sqrt(max(.001, r*r-u*u))*.91+.0025-.0055*cos(turn)
                    ends = min(1, 4*min(k, count-k)/count+.35)
                    path.append(((u, y, z*way), .0118*ends, .90+.14*cos(turn)))
                m.sweep(path, WHITE, 10, X)
    m.save("clothes/knit_vest_plaits")

    # The collar of the shirt, in its own color.
    m = Garment()
    for s in (-1, 1):
        first = len(m.faces)

        def wing(u, v, s=s):
            a = pi*(1.5-u*.93)
            b = tau*v
            wide = .5+.5*cos(b)
            point = smooth(.7, 1, u)
            r = .173+wide*(.034+.012*point)
            return (s*-r*cos(a)*(1-.08*point), .774-wide*(.046+.034*point)-.020*u*u+.0055*sin(b), -r*sin(a)*.93-.018*point*wide-.010*point)
        sheet(m, 26, 18, wing, lambda u, v: paint(WHITE, .88+.14*sin(tau*v)-(.12 if .86 < (.5+.5*cos(tau*v)) < .97 else 0)))
        outward(m, first)
    m.save("clothes/knit_vest_collar")


def hood_roll(m, soft=False):
    """A hood, folded down: a full roll of cloth that sags behind the neck. The ends of a soft one
    narrow and slip below the collar."""
    first = len(m.faces)

    def hood(u, v):
        a = -pi*(.5+1.26*(u-.5))
        b = tau*v
        back = max(0, cos(pi*(u-.5)*1.05))
        full = .30+.70*back**1.3
        c, q = cos(b), sin(b)
        # A rolled rim above, and below it the bag of the hood, which hangs to a blunt point.
        bag = max(0, -q)**1.2
        # Both ends run out below the collar.
        ends = min(1, (1-abs(2*u-1))/.20)**.6
        if soft:
            ends = smooth(0, .62, 1-abs(2*u-1))
        thick = (.018+.034*full)*((.10+.90*ends) if soft else (.35+.65*ends))
        r = .172+.012*ends+.028*full+thick*c*(1-.25*bag)+.012*full*(1-abs(c))*(1 if q > 0 else 0)
        hang = .024+.022*full+.118*back**4*bag
        if soft:
            r -= .016*(1-ends)
            hang -= .018*back**4*bag
        y = .764-(.016*(1-ends) if soft else 0)-.012*back-.030*back**2*max(0, c)+(.022+.020*full if q > 0 else hang)*q
        # The fold between them.
        nip = exp(-((b-.12*pi+(tau if b > pi*1.5 else 0)*-1)/.24)**2)
        r -= .016*full*nip
        return (r*cos(a), y, -r*sin(a)*.98)
    ends = sheet(m, 44, 30, hood, lambda u, v: paint(WHITE, 1.0+.04*sin(tau*v)-.26*exp(-((((v+.5) % 1)-.56)/.035)**2)*max(0, cos(pi*(u-.5)))**.5), True)
    m.cap(ends[0][::-1])
    m.cap(ends[-1])
    outward(m, first)


RAIN = [(rows_below(19), .306, .98), (.325, .303, 1), (.36, .297, 1), (.44, .286, 1), (.52, .275, 1), (.60, .262, 1), (.655, .249, 1), (.70, .222, .99), (.735, .184, .92)]


def raincoat():
    """Oilcloth to the knees, with a hood down the back and wooden toggles."""
    def fold(t, y):
        fall = max(0, min(1, (.50-y)/.2))
        return (.017*sin(4*t+.5)+.010*sin(7*t-1.2))*fall+.010*sin(20*y+3*cos(t)**2)*exp(-((y-.5)/.07)**2)*abs(cos(t)), .006*sin(2*t)*fall
    sleeve = [(.074, .103, .16, 1), (.092, .106, .30, 1), (.110, .108, .48, 1), (.128, .107, .68, 1), (.146, .103, .86, .97), (.158, .099, .96, .92), (.17, .099, 1, 1), (.19, .097, 1, 1), (.21, .094, 1, 1),
              (.222, .093, 1, .84), (.225, .099, 1, 1), (.24, .101, 1, 1.03), (.262, .100, 1, 1.04), (.270, .097, 1, .96), (.267, .082, 1, .6), (.25, .07, 1, .45)]
    top("raincoat",
        [(.326, .24, .42), (.310, .284, .52), (.299, .297, .72), (.297, .304, .95)], RAIN,
        [(.742, .178, .84), (.752, .180, 1), (.772, .178, 1.03), (.784, .170, 1.02), (.785, .158, .8), (.77, .15, .5)],
        sleeve, fold, lambda i, y: 0.0, lambda d: 0.0)

    m = Garment()
    at = front_of(RAIN, .003)
    first = len(m.faces)

    def flap(u, v):
        # Overlaps to the left, and hangs a little free at the hem.
        a = tau*v
        c, s = cos(a), sin(a)
        x = .004+.046*abs(c)**.35*(1 if c > 0 else -1)
        y = .298+.442*u
        return (x, y+.006*(1-u)*c, at(x, y)-.006-.007*s-.006*(1-u)**3)
    sheet(m, 40, 22, flap, lambda u, v: paint(WHITE, .80+.22*max(0, sin(tau*v))-(.18 if .74 < abs(cos(tau*v))**.35 < .86 else 0)))
    outward(m, first)
    for s in (-1, 1):
        # Pockets under a slanted flap.
        first = len(m.faces)

        def pocket(u, v, s=s):
            a, r = tau*v, sin(pi*u/2)
            c, q = cos(a), sin(a)
            k = (abs(c)**6+abs(q)**6)**(-1/6)
            x, y = .058*c*k*r, .020*q*k*r
            b = pi/2-s*.62-x/.30
            y0 = .415+y-.10*x*s
            rr = blend(RAIN, y0)[0]+.003+.014*(1-r**8)
            return (rr*cos(b), y0, -rr*sin(b)*.91)
        sheet(m, 10, 44, pocket, lambda u, v: paint(WHITE, 1.03-(.2 if .82 < sin(pi*u/2) < .93 else 0)-.12*u**14))
        outward_front(m, first)
    hood_roll(m)
    m.save_trimmed("raincoat_flap")

    m = Model()
    for y in (.395, .490, .585):
        z = at(0, y)-.016
        # A loop of cord on each side, and the toggle across them.
        for s in (-1, 1):
            m.sweep([((s*.052, y, z+.004), .0045, .8), ((s*.030, y+.008, z-.003), .0045, .95), ((s*.006, y+.004, z-.008), .0045, 1)], "e9d8b0", 10, Y)
            m.sweep([((s*.052, y, z+.004), .0045, .8), ((s*.030, y-.008, z-.003), .0045, .95), ((s*.006, y-.004, z-.008), .0045, 1)], "e9d8b0", 10, Y)
            m.profile((s*.054, y, z+.003), [(-.004, .012, .8), (.003, .0125, 1), (.005, .009, 1.05), (.0052, .001, 1)], "8d5c3a", 16, DOWN, ref=Y)
        m.sweep([((-.024, y, z-.012), .004, .75), ((-.021, y, z-.013), .0085, .92), ((-.008, y, z-.014), .0105, 1.02), ((.008, y, z-.014), .0105, 1.02), ((.021, y, z-.013), .0085, .92), ((.024, y, z-.012), .004, .75)], "b98048", 14, Y)
    m.save("clothes/raincoat_toggles")


APRON = [(.352, .286, 1), (.375, .287, 1), (.44, .279, 1), (.52, .268, 1), (.60, .256, 1), (.655, .245, 1), (.70, .219, 1), (.735, .176, 1)]


def apron():
    """A linen shirt with short sleeves under a gardener's apron. The apron takes the dye."""
    def fold(t, y):
        return drape(t, y, size=.6)
    top("apron_shirt",
        [(.372, .225, .45), (.358, .268, .55), (.346, .279, .74), (.343, .285, .95)], APRON,
        [(.738, .180, 1), (.755, .178, 1.02), (.770, .172, 1.04), (.777, .162, 1), (.774, .150, .8), (.76, .142, .55)],
        [(.074, .099, .16, .98), (.092, .104, .34, 1), (.110, .108, .6, 1), (.126, .110, .8, 1), (.146, .108, .94, .98), (.156, .102, 1, .84), (.160, .106, 1, 1), (.170, .108, 1, 1.04), (.182, .107, 1, 1),
         (.186, .102, 1, .88), (.182, .094, 1, .6), (.165, .088, 1, .5), (.15, .084, 1, .45)],
        fold, lambda i, y: 0.0, lambda d: 0.0)

    m = Garment()

    def half(y):
        """How far around the apron reaches at a height, as an angle."""
        return .56+1.22*smooth(.545, .450, y)-.10*smooth(.40, .30, y)

    def surface(a, y, lift):
        t = pi/2-a
        r = blend(APRON, y)[0]*(1+fold(t, y)[0])+lift
        # The skirt stands off in front, and its edges lie on the shirt behind.
        near = max(0, 1-(abs(a)/half(y))**5) if y < .47 else 1
        r += (.030*smooth(.44, .30, y)+.010*sin(7*a+1)*smooth(.42, .31, y))*near
        return (r*cos(t), y, -r*sin(t)*.91)

    def cloth(u, v):
        # Around the edge of a flat tube of cloth: v from 0 to 1 goes across the front and back again.
        y = .285+.375*u
        w = 1-abs(2*v-1)*2
        out = v < .5
        a = half(y)*max(-1, min(1, w*1.0))
        return surface(a, y, .005+.009*(1-abs(w)**6) if out else .001)

    def tint(u, v):
        w = abs(1-abs(2*v-1)*2)
        y = .285+.375*u
        hem = .13 if .90 < w < .95 or .028 < u < .052 or .955 < u < .975 else 0
        waist = .10*exp(-((y-.478)/.008)**2)
        return paint(WHITE, .99-hem-waist+.02*sin(5*w+20*u))
    first = len(m.faces)
    rings = sheet(m, 40, 96, cloth, tint)
    m.cap(rings[0][::-1])
    m.cap(rings[-1])
    outward(m, first)
    # One wide pocket over the lap, divided by a seam. Its rim takes the trim.
    first, start = len(m.faces), len(m.points)

    def pocket(u, v):
        b, r = tau*v, sin(pi*u/2)
        c, s = cos(b), sin(b)
        k = (abs(c)**7+abs(s)**7)**(-1/7)
        a, y = .46*c*k*r, .405+.047*s*k*r
        return surface(a, y, .013+.012*(1-r**12)*(1-.55*exp(-(a/.03)**2)))
    grid = sheet(m, 14, 60, pocket, lambda u, v: paint(WHITE, 1.02-(.15 if .86 < sin(pi*u/2) < .94 else 0)-.14*u**16-.20*exp(-(pocket(u, v)[0]/.006)**2)))
    outward_front(m, first)
    for k in range(start, len(m.points)):
        m.trim[k] = max(0, min(1, .5+60*(m.points[k][1]-.4405)))
    def behind(x, y, lift=.009):
        r = blend(APRON, y)[0]*(1+fold(-pi/2, y)[0])+lift
        return (x, y, sqrt(max(.01, r*r-x*x))*.91)
    # Straps over the shoulders, and a sash tied behind.
    for s in (-1, 1):
        path = bend([surface(s*.50, .640, .014), surface(s*.56, .685, .012), (s*.158, .728, -.118), (s*.192, .749, -.040), (s*.192, .750, .040), behind(s*.150, .722), behind(s*.095, .675), behind(s*.035, .61), behind(-s*.035, .545), behind(-s*.10, .478)], 4)
        band(m, path, (0, .40, .02), .019, .0055)
    sash = [surface(pi*(2*k/60-1), .474, .009+.009*smooth(1.8, 1.5, abs(pi*(2*k/60-1)))) for k in range(61)]
    band(m, sash, None, .016, .0055, True)
    knot = (0, .474, .258)
    for s in (-1, 1):
        first = len(m.faces)

        def bow(u, v, s=s):
            b = tau*v
            fat = sin(pi*min(1, u*.93+.05))**.7
            return add(knot, (s*(.004+.082*u), .026*sin(b)*(.35+.9*fat*u**.4)-.020*u*u, .008+.013*cos(b)*fat))
        sheet(m, 12, 20, bow, lambda u, v: paint(WHITE, .76+.28*u**.5+.05*cos(3*tau*v)))
        outward(m, first)
        tail = [(add(knot, (s*(.008+.040*t), -.012-.115*t, .006+.022*t)), .019*(.6+.5*t), .82+.22*t) for t in (0, .2, .45, .7, .92, 1)]
        m.sweep(tail, WHITE, 14, X, deform=lambda p, a, i, c, tail=tail: (add(tail[i][0], squash(sub(p, tail[i][0]), Z, .25)), c))
    ball(m, add(knot, (0, 0, .010)), (.017, .019, .014), WHITE, 16)
    m.save_trimmed("apron")

    m = Model()
    # A trowel and a packet of seeds stick out of the pocket.
    p = surface(-.24, .45, .018)
    q = add(p, (-.012, .072, -.004))
    m.sweep([(add(p, (.004, -.02, 0)), .0085, .8), (p, .009, .9), (mix(p, q, .45), .0115, 1), (mix(p, q, .8), .0125, 1.04), (q, .0095, 1.05), (add(q, (-.001, .004, 0)), .003, 1.05)], "b5743f", 14, X)
    m.sweep([(p, .0102, .9), (add(p, (-.0012, .007, 0)), .0102, 1.05)], BRASS, 14, X)
    c = surface(.22, .452, .020)
    first = len(m.faces)

    def packet(u, v):
        b, r = tau*v, sin(pi*u/2)
        x, y = cos(b), sin(b)
        k = (abs(x)**8+abs(y)**8)**(-1/8)
        x, y = .025*x*k*r, .034*y*k*r
        return add(c, (x+.12*y, y, -.004*(1-r**10)+.22*x))
    sheet(m, 10, 40, packet, lambda u, v: paint("f1e2bd" if packet(u, v)[1]-c[1] < .017 else "7d9a5a", 1-.12*u**12))
    outward_front(m, first)
    for j in range(5):
        a = tau*j/5+.3
        ball(m, add(c, (.009*cos(a)+.001, .003+.009*sin(a), -.005)), (.0068, .0068, .002), "d9705a", 10)
    ball(m, add(c, (.001, .003, -.006)), (.005, .005, .003), "eeb13c", 10)
    m.save("clothes/apron_pocket")


def band(m, path, heart, wide, thick, closed=False):
    """A flat ribbon that lies on the body around "heart", or around the waist without one."""
    rings = []
    n = len(path)
    for k, p in enumerate(path):
        if closed:
            before, after = path[k-1 if k else n-2], path[(k+1) % n if k < n-1 else 1]
        else:
            before, after = path[max(0, k-1)], path[min(n-1, k+1)]
        run = unit(sub(after, before))
        out = unit(sub(p, heart)) if heart else unit((p[0], 0, p[2]))
        side = unit(cross(run, out))
        out = unit(cross(side, run))
        ring = []
        for j in range(12):
            a = tau*j/12
            c, s = cos(a), sin(a)
            u = wide*abs(c)**.5*(1 if c > 0 else -1)
            v = thick*abs(s)**.8*(1 if s > 0 else -1)
            ring.append(m.point(add(p, mul(side, u), mul(out, v)), paint(WHITE, (.84+.18*max(0, s))*(1-.13*(.55 < abs(c) < .9)))))
        rings.append(ring)
    first = len(m.faces)
    for a, b in zip(rings, rings[1:]):
        m.strip(a, b)
    m.cap(rings[0][::-1])
    m.cap(rings[-1])
    # Compare with the outside at one spot, because a loop has no heart of its own.
    f = m.faces[first+len(rings)//2*24+6]
    a, b, c = (m.points[i] for i in f)
    middle = mul(add(a, b, c), 1/3)
    near = min(path, key=lambda p: sum((x-y)**2 for x, y in zip(p, middle)))
    if sum(x*y for x, y in zip(cross(sub(b, a), sub(c, a)), sub(middle, near))) < 0:
        m.faces[first:] = [f[::-1] for f in m.faces[first:]]


# --- Pants -----------------------------------------------------------------------------------

def rows_through(points, step=.0065):
    """Even rows through (y, radius, shade)."""
    out = []
    for a, b in zip(points, points[1:]):
        count = max(1, round(abs(b[0]-a[0])/step))
        out += [mix(a, b, k/count) for k in range(count)]
    return out+[points[-1]]


def leg(name, hem, rows, form=None, trim=None, n=72, folds=.012, save=True, step=.0065):
    """A trouser leg from the hem up. form(t, y) gives (share more radius, light), and t = pi/2 is the front."""
    m = Garment()
    rings = []
    for k, (y, r, shade) in enumerate(list(hem)+rows_through(rows, step)):
        spots, marks = [], []
        for i in range(n):
            t = tau*i/n
            inside = k < len(hem)
            wide, light = form(t, y) if form and not inside else (0, 0)
            swell = wide+(folds*sin(4*t+34*y+.6) if not inside else 0)
            q = r*(1+swell)
            spots.append(((q*cos(t), y, -q*sin(t)), paint(WHITE, max(.2, min(1.12, shade+light+swell*1.2)))))
            marks.append(trim(t, y, inside) if trim else 0.0)
        rings.append(m.ring(spots, lambda i: marks[i]))
    m.loft(rings)
    if save:
        m.save_worn(name)
    return m


def hips(name, shade, trim):
    """The hips again, for cloth with a pattern."""
    m = Garment()
    rings = []
    rows = [(.47, .10, .86, .6), (.462, .225, .86, .8), (.45, .24, .87, 1), (.415, .246, .86, 1), (.38, .243, .70, 1), (.345, .234, .48, 1),
            (.312, .218, .42, .98), (.287, .190, .40, .92), (.266, .145, .38, .8), (.256, .08, .5, .7)]
    even = []
    for a, b in zip(rows, rows[1:]):
        count = max(1, round((a[0]-b[0])/.0045))
        even += [mix(a, b, k/count) for k in range(count)]
    for y, r, deep, light in even+[rows[-1]]:
        spots, marks = [], []
        for i in range(96):
            t = tau*i/96
            x = r*cos(t)
            spots.append(((x, y, -r*sin(t)*deep), paint(WHITE, light+shade(t, y-.3))))
            marks.append(trim(t, y-.3))
        rings.append(m.ring(spots, lambda i: marks[i]))
    m.loft(rings[::-1])
    m.save_worn(name)


def patched_pants():
    """Work pants with a patch on each knee, sewn on with big stitches."""
    def patch(t, y):
        """Above zero on the patch."""
        x = ((t-pi/2+pi) % tau-pi)*.09
        return .038-(abs(x-.002)**4+abs((y+.060)*.98+.10*x)**4)**.25

    def form(t, y):
        d = patch(t, y)
        seam = exp(-((cos(t)-1)/.010)**2)
        return .045*smooth(-.003, .004, d), -.13*seam-(.20 if -.007 < d < 0 else 0)
    hem = [(-.150, .064, .45), (-.171, .070, .56), (-.177, .0755, .8)]
    m = leg("patched_leg", hem, [(-.175, .080, .98), (-.158, .0805, 1), (-.152, .079, .85), (-.146, .0805, .98), (-.11, .090, 1), (-.07, .098, 1), (-.03, .102, .98), (.03, .108, 1), (.066, .089, .8)],
            form, lambda t, y, inside: 0 if inside else max(0, min(1, .5+70*patch(t, y))), save=False)
    m.save_trimmed("patched_leg")
    m = Garment()
    # Stitches that cross the edge of the patch.
    for k in range(18):
        a = tau*(k+.5)/18
        c, s = cos(a), sin(a)
        q = (abs(c)**4+abs(s)**4)**(-.25)
        ends = []
        for reach in (.029, .044):
            x, y = reach*c*q+.002, (reach*s*q-.10*(reach*c*q+.002))/.98-.060
            t = pi/2+x/.09
            r = blend([(-.175, .080), (-.146, .0805), (-.11, .090), (-.07, .098), (-.03, .102), (.03, .108)], y)[0]
            r *= 1+.045*smooth(-.003, .004, patch(t, y))+.012*sin(4*t+34*y+.6)
            ends.append((r*cos(t), y, -r*sin(t)))
        out = unit((ends[0][0], 0, ends[0][2]))
        m.sweep([(add(ends[0], mul(out, -.001)), .0022, .9), (add(mix(*ends, .5), mul(out, .004)), .0034, 1.05), (add(ends[1], mul(out, -.001)), .0022, .9)], CREAM, 8, X)
    m.save("clothes/patched_stitches")


def rolled_jeans():
    """Denim, turned up wide to show its pale side."""
    def form(t, y):
        # Double stitching down the outer seam, and faded thighs.
        out = ((t+pi) % tau-pi)*.09
        sewn = -.15*exp(-(out/.0028)**2)
        fade = .10*exp(-((t-pi/2)/.7)**2)*smooth(-.10, .0, y)
        return 0, sewn+fade-(.12 if -.1135 < y < -.108 else 0)
    hem = [(-.100, .078, .42), (-.128, .088, .5), (-.150, .093, .68), (-.1545, .0965, .9)]
    leg("jeans_leg", hem, [(-.1545, .0965, .9), (-.152, .1005, 1.02), (-.145, .1015, 1.04), (-.120, .1015, 1.04), (-.113, .1005, 1.02), (-.1095, .097, .72), (-.103, .096, .84), (-.09, .0985, .98), (-.05, .102, 1), (0, .105, 1), (.03, .107, 1), (.068, .088, .8)],
        form, lambda t, y, inside: 1.0 if inside or y < -.109 else 0.0, folds=.008)


def knickerbockers():
    """Full at the knee and gathered into a band, over ribbed stockings."""
    def form(t, y):
        gather = cos(14*t+2*sin(3*t))
        near = exp(-((y+.104)/.022)**2)+.35*exp(-((y-.02)/.04)**2)
        if y < -.122:
            return .022*cos(20*t), .06*cos(20*t)
        return .030*gather*near if y > -.107 else 0, .11*gather*near if y > -.107 else 0
    hem = [(-.185, .053, .45), (-.206, .057, .6), (-.212, .0600, .85)]
    leg("knickers_leg", hem, [(-.210, .0625, 1), (-.198, .0635, 1.02), (-.192, .0632, .88), (-.17, .0675, 1), (-.14, .070, 1), (-.127, .070, .74), (-.1255, .079, .8), (-.122, .0835, 1), (-.112, .0835, 1.02), (-.1075, .080, .7), (-.102, .088, .86),
                              (-.092, .104, .98), (-.075, .116, 1.02), (-.05, .121, 1.02), (-.02, .119, 1), (.01, .114, 1), (.04, .104, .96), (.068, .085, .8)],
        form, lambda t, y, inside: 1.0 if inside or y < -.1262 else 0.0, n=80, folds=.004)
    m = Model()
    # One brass button on the outer side of the band.
    out = unit((.93, 0, -.36))
    m.profile(mul(out, .083), [(-.003, .008, .8), (.003, .0088, 1), (.006, .0072, 1.1), (.0072, .003, 1.12), (.0073, .0005, 1.12)], BRASS, 16, out, ref=Y)
    m.points = [(x, y-.117, z) for x, y, z in m.points]
    m.save("clothes/knickers_button")


def checked_pants():
    step = tau/10

    def shade(t, y):
        across = .5+.5*sin(tau*y/.052)
        around = .5+.5*sin(10*t+.4)
        return -.20*smooth(.35, .65, across)-.20*smooth(.35, .65, around)

    def trim(t, y, inside=False):
        a = abs((t+.4/10-step*.75+step/2) % step-step/2)*.095
        b = abs((y-.039+.026) % .052-.026)
        return 0 if inside else .5+60*(.0034-min(a, b))
    leg("checked_leg", [(-.150, .062, .45), (-.171, .068, .56), (-.177, .0735, .84)],
        [(-.175, .078, .97), (-.163, .0785, 1), (-.13, .082, 1), (-.10, .092, 1), (-.07, .100, 1), (-.03, .103, 1), (0, .107, 1), (.03, .109, 1), (.066, .089, .8)],
        lambda t, y: (0, shade(t, y)), trim, n=100, folds=.012, step=.0045)
    hips("checked_hips", lambda t, y: shade(2*t, y), lambda t, y: trim(2*t, y))


def striped_leggings():
    def trim(t, y, inside=False):
        return 0 if inside else .5+60*(.0085-abs(y % .034-.017))
    leg("leggings_leg", [(-.19, .052, .45), (-.206, .057, .6), (-.212, .0595, .85)],
        [(-.210, .0625, 1), (-.198, .0635, 1), (-.16, .0695, 1), (-.13, .0735, 1), (-.10, .081, 1), (-.06, .088, 1), (0, .096, 1), (.03, .099, 1), (.066, .084, .8)],
        lambda t, y: (.007*cos(18*t), .035*cos(18*t)), trim, n=72, folds=.006, step=.0045)
    hips("leggings_hips", lambda t, y: 0, trim)


# --- Shoes -----------------------------------------------------------------------------------

def last(p, long=.62, slope=.040, wide=.18, toe=0.0, top_at=-.205, tall=False):
    """The shape of a foot: round at the ankle, long at the ground and lower towards the toes."""
    x, y, z = p
    ahead = max(0, -z/.085)
    high = max(0, min(1, (y+.285)/(top_at+.285)))
    if tall:
        # The shaft of a boot stands level again.
        high *= smooth(-.165, -.215, y)
    stretch = max(0, min(1, (-.195-y)/.05))
    return (x*(1+wide*min(1.2, ahead)*stretch), y-slope*high*min(1, ahead)**1.4+toe*max(0, ahead-.62)**2, z*(1+long*stretch if z < 0 else 1.05)-.006*stretch)


def shoe(m, rows, form=None, trim=None, n=56, **shape):
    rings = []
    for i, (y, r, shade) in enumerate(rows):
        spots, marks = [], []
        for j in range(n):
            t = tau*j/n
            wide, light = form(t, i, y) if form else (0, 0)
            q = r*(1+wide)
            p = last((q*cos(t), y, -q*sin(t)), **shape)
            spots.append((p, paint(WHITE, max(.2, min(1.12, shade+light)))))
            marks.append(trim(t, i, y) if trim else 0.0)
        rings.append(m.ring(spots, lambda j: marks[j]))
    m.loft(rings)


def sock(m, bottom=-.255, high=-.135, r=.070, cuff=.02, color=None):
    """A ribbed sock from inside the shoe up to where trousers or a bare shin begin."""
    rows = [(bottom, .054, .6), (-.222, .060, .74), (-.205, .0645, .9), (-.185, r-.002, .98), (high-cuff-.004, r, .98), (high-cuff-.001, r-.001, .74), (high-cuff+.002, r+.0015, .92), (high-.006, r+.002, 1.03), (high-.001, r+.001, 1.05),
            (high, r-.002, .9), (high-.008, r-.007, .6)]
    first = len(m.points)

    def rib(p, t, i, c):
        k = cos(22*t)*(1 if i < 9 else .3)
        return (p[0]*(1+.016*k), p[1], p[2]*(1+.016*k)+(.0045 if i < 5 else .0015)), mul(c, 1+.06*k)
    m.profile(O, rows, color or WHITE, 66, deform=rib)
    for k in range(first, len(m.points)):
        if hasattr(m, "trim"):
            m.trim[k] = 1.0


def clogs():
    """Carved and painted wood, with a pair of thick socks."""
    m = Garment()

    def carved(t, i, y):
        # Broad cuts of the knife.
        return .008*sin(9*t+3*i) if 3 < i < 10 else 0, .035*sin(9*t+3*i)
    rows = [(-.300, .064, .55), (-.297, .078, .68), (-.288, .085, .82), (-.272, .0905, .95), (-.255, .0925, 1), (-.238, .0905, 1.03), (-.222, .084, 1.05), (-.210, .0765, 1.07), (-.204, .072, 1.1), (-.203, .067, 1.02),
             (-.208, .063, .7), (-.222, .060, .5), (-.235, .05, .42)]
    form = {"slope": .030, "long": .80, "toe": .058, "wide": .14}
    shoe(m, rows, carved, **form)
    m.save("clothes/clog")
    m = Model()
    sock(m, color="f0e2c4")
    m.save("clothes/clog_sock")
    m = Model()
    # A painted tulip across the toe.
    def at(u, v):
        # On the outside of the shoe, up from low on the toe.
        y = -.247+v
        t = pi/2-u/.088
        r = blend(rows[2:9], min(y, -.2045))[0]-.0015
        return last((r*cos(t), y, -r*sin(t)), **form)
    out = unit((0, .45, -.9))
    for u, tip, lean_ in ((0, .040, 0), (-.012, .034, -.012), (.012, .034, .012)):
        petal_ = [(at(u*.4, .012), .003, .88), (at(u+.2*lean_, .020), .0105, .98), (at(u+.5*lean_, .030), .0085, 1.04), (at(u+.8*lean_, tip), .0015, 1.08)]
        m.sweep(petal_, "f3e4c6", 12, X, deform=lambda p, a, i, c, q=petal_: (add(q[i][0], squash(sub(p, q[i][0]), out, .35)), c))
    m.sweep([(at(0, .012), .0026, .9), (at(.001, .002), .0026, .95), (at(0, -.010), .0022, .9)], "f3e4c6", 8, X)
    for s in (-1, 1):
        leaf_ = [(at(0, -.008), .002, .88), (at(s*.012, -.001), .0055, 1), (at(s*.022, .010), .001, 1.05)]
        m.sweep(leaf_, "f3e4c6", 10, Y, deform=lambda p, a, i, c, q=leaf_: (add(q[i][0], squash(sub(p, q[i][0]), out, .35)), c))
    m.save("clothes/clog_tulip")


def sneakers():
    """Canvas with a rubber toe, laces and short socks."""
    m = Garment()

    def seams(t, i, y):
        # The heel strip and the seam beside the laces.
        heel = exp(-((t-1.5*pi)/.16)**2) if i > 4 else 0
        return .014*heel, .06*heel-(.15 if i > 4 and abs(abs(t-1.5*pi)-.30) < .06 else 0)
    shoe(m, [(-.282, .080, .7), (-.272, .0835, .92), (-.260, .084, 1), (-.246, .0805, 1), (-.232, .0745, 1), (-.218, .0705, 1), (-.204, .0695, 1), (-.190, .0705, 1.02), (-.180, .0725, 1.05), (-.175, .0725, 1.05), (-.174, .068, .85), (-.18, .064, .55), (-.20, .06, .42)],
         seams, slope=.044, long=.70, top_at=-.18)
    m.save("clothes/sneaker")

    m = Model()
    def sole(p, t, i, c):
        # A thin stripe runs around the rubber.
        return last(p, .70, 0, .18), c
    m.profile(O, [(-.300, .078, .6), (-.297, .0855, .78), (-.288, .088, .95), (-.2795, .0885, 1), (-.2715, .088, 1.03), (-.268, .085, .98), (-.27, .078, .8)], "f3ead6", 60, deform=sole)
    # The cap over the toes.
    first = len(m.faces)

    def cap(u, v):
        a = pi*(.5+(v-.5)*1.02)
        y = -.277+.043*u*min(1, 4*min(v, 1-v))**.6
        # The edge turns in over the canvas.
        r = .0885-.0095*u-.008*u**12
        p = last((r*cos(a), y, -r*sin(a)), .70, .044, .18, 0, -.18)
        return p[0], p[1], p[2]-.001
    sheet(m, 12, 30, cap, lambda u, v: paint("f3ead6", .92+.12*u), False)
    outward(m, first)
    # The tongue, which stands up behind the laces.
    lies = unit((0, .55, -.84))
    tongue = [((0, -.240, -.104), .012, .8), ((0, -.232, -.102), .021, .9), ((0, -.205, -.084), .024, .98), ((0, -.180, -.069), .025, 1.02), ((0, -.164, -.064), .022, 1.05), ((0, -.158, -.063), .010, 1.05)]
    m.sweep(tongue, "f3ead6", 18, X, deform=lambda p, a, i, c: (add(tongue[i][0], squash(sub(p, tongue[i][0]), lies, .3)), c))
    # Laces cross over the tongue, with a bow at the top.
    rungs = []
    for k in range(4):
        u = k/3
        rungs.append(((0, -.232+.050*u, -.114+.046*u), .026-.002*k))
    for k, (c, w) in enumerate(rungs):
        for s in (-1, 1):
            a = add(c, (-s*w, -.007, .008))
            b = add(c, (s*w, .007, .008))
            m.sweep([(a, .0042, .85), (add(mix(a, b, .5), (0, .004, -.0095-.002*s)), .0046, 1.03), (b, .0042, .85)], "fbf4e4", 8, Y)
    head = add(rungs[-1][0], (0, .012, -.010))
    for s in (-1, 1):
        loop = [add(head, (s*(.004+.024*sin(pi*t)*(1 if t < .5 else 1)), -.004-.022*t if t < .5 else -.026+.022*t, -.006-.010*sin(pi*t))) for t in (0, .2, .4, .6, .8, 1)]
        loop = [head, add(head, (s*.016, .008, -.006)), add(head, (s*.030, .002, -.008)), add(head, (s*.031, -.010, -.010)), add(head, (s*.016, -.008, -.010)), add(head, (0, -.001, -.006))]
        m.sweep([(p, .0040, .92+.02*i) for i, p in enumerate(bend(loop, 3))], "fbf4e4", 8, Z)
        m.sweep([(head, .0036, .95), (add(head, (s*.010, -.016, -.010)), .0036, 1), (add(head, (s*.018, -.034, -.016)), .0036, 1)], "fbf4e4", 8, Z)
    ball(m, add(head, (0, 0, -.006)), (.007, .006, .005), "fbf4e4", 10)
    m.save("clothes/sneaker_sole")
    m = Model()
    sock(m, color="f0e6d2", high=-.140)
    m.save("clothes/sneaker_sock")


def rain_boots():
    m = Garment()

    def rubber(t, i, y):
        return .010*sin(3*t+i)*(1 if 7 < i < 12 else 0), 0

    def boot(p, t, i, c):
        return p, c
    rows = [(-.300, .080, .5), (-.297, .089, .64), (-.288, .092, .8), (-.278, .093, .86), (-.274, .090, .66), (-.268, .0885, .9), (-.255, .0885, 1), (-.238, .085, 1.02), (-.220, .080, 1.02), (-.202, .0775, .98), (-.185, .081, 1),
            (-.170, .086, 1), (-.158, .0885, 1), (-.1495, .090, 1), (-.147, .0925, .9), (-.144, .094, 1.03), (-.131, .0953, 1.05), (-.125, .0945, 1.03), (-.1235, .090, .8), (-.131, .0855, .5), (-.150, .080, .4)]
    shoe(m, rows, rubber, lambda t, i, y: 1.0 if i in (0, 1, 2, 3) or i >= 14 else 0.0, slope=.040, long=.74, wide=.20, top_at=-.20, tall=True, n=60)
    m.save_worn("rain_boot")


def curly_shoes():
    """Felt with a curled toe, a jagged collar and a bell."""
    m = Garment()
    shoe(m, [(-.300, .072, .55), (-.297, .080, .68), (-.288, .0845, .82), (-.274, .087, .96), (-.258, .0855, 1), (-.240, .080, 1.02), (-.222, .0735, 1.02), (-.206, .070, 1), (-.192, .0685, .95), (-.18, .0685, .8), (-.178, .062, .5)],
         lambda t, i, y: (.006*sin(5*t+i), .02*sin(5*t+i)), slope=.036, long=.74, toe=.030, top_at=-.18)
    # The toe runs out into a curl.
    curl = [((0, -.262, -.082), .050, .97), ((0, -.262, -.108), .042, .98), ((0, -.260, -.132), .032, 1), ((0, -.252, -.155), .0235, 1.01), ((0, -.234, -.171), .0175, 1.02), ((0, -.213, -.171), .0140, 1.03), ((0, -.199, -.158), .0115, 1.04), ((0, -.197, -.145), .008, 1.05)]
    m.sweep(curl, WHITE, 26, X, soften=True)
    m.save("clothes/curly_shoe")
    m = Garment()
    # The collar turns down in points.
    n, points_ = 112, 7
    rings = []
    for i, (u, r, shade) in enumerate([(0, .060, .5), (0, .066, .8), (.0, .0725, 1), (.12, .0765, 1.03), (.35, .0805, 1.02), (.6, .0835, 1), (.8, .0855, 1), (.95, .0865, 1), (1, .0850, .85), (.97, .082, .6), (.6, .0785, .5), (.2, .072, .45)]):
        spots = []
        for j in range(n):
            t = tau*j/n
            wave = abs(((t/tau*points_) % 1)-.5)*2
            drop = u*(.022+.034*wave)
            spots.append(((r*cos(t), -.150-drop, -r*sin(t)-.001), paint(WHITE, shade)))
        rings.append(m.ring(spots, 1.0))
    m.loft(rings)
    outward(m, 0)
    m.save_trimmed("curly_shoe_collar")
    m = Model()
    at = (0, -.190, -.146)
    m.profile(at, [(-.0165, .002, .6), (-.0155, .007, .72), (-.010, .0135, .88), (-.002, .0165, 1), (.0, .0178, .8), (.002, .0165, 1.02), (.010, .0125, 1.08), (.0155, .0055, 1.1), (.0165, .001, 1.1)], BRASS, 24)
    m.sweep([(add(at, (-.009, -.008, -.0125)), .0022, .3), (add(at, (0, -.0095, -.0150)), .0026, .28), (add(at, (.009, -.008, -.0125)), .0022, .3)], "6b4530", 8, Y)
    m.save("clothes/curly_shoe_bell")
    m = Model()
    sock(m, color="f0e2c4", bottom=-.20, high=-.123, r=.0698, cuff=.012)
    m.save("clothes/curly_shoe_sock")


# --- Sunglasses ------------------------------------------------------------------------------

EYE = (.079, .101, -.2235)
TURN = .20


def on_face(u, v, lift=0.0, side=1):
    """A spot on the glasses, from the middle of one lens. They wrap a little around the face."""
    x = u*cos(TURN)-lift*sin(TURN)*-1
    z = u*sin(TURN)-lift*cos(TURN)
    return (side*(EYE[0]+x), EYE[1]+v, EYE[2]+z)


def frames(name, outline, bar=.0078, plate=None, inner=None, bridge_y=.012, hinge=.055):
    """outline(a) gives one lens as (u, v), with u away from the nose. With "inner" the frame is a flat
    plate from "outline" down to it."""
    n = 72
    m, glass = Garment(), Model()
    hole = inner or outline
    for s in (-1, 1):
        if inner:
            first = len(m.faces)

            def flat(u, v, s=s):
                a, b = tau*u, tau*v
                p, q = outline(a), inner(a)
                w = .5+.5*cos(b)
                c = mix(q, p, w)
                return on_face(c[0], c[1], .0075*sin(b)+.002, s)
            grid = sheet(m, n, 14, flat, lambda u, v: paint(WHITE, .88+.16*max(0, sin(tau*v))))
            outward_ring(m, first, s)
        else:
            path = [(on_face(*outline(tau*k/n), .002, s), bar, 1) for k in range(n)]
            first = len(m.faces)
            hoop(m, path, WHITE, 14, Z)
            outward_ring(m, first, s)
        # The temple goes back over the ear and into the hair.
        start = on_face(hinge, .020, .001, s)
        m.sweep([(start, .0082, 1), (add(start, (s*.010, .001, .012)), .0085, 1), ((s*.170, .118, -.150), .0075, 1), ((s*.206, .116, -.105), .0072, .98), ((s*.226, .112, -.055), .0068, .95), ((s*.226, .100, -.01), .0055, .9)],
                WHITE, 12, Y, soften=True)
        # A gently domed lens, darker at the top.
        first = len(glass.faces)

        def lens(u, v, s=s):
            p = hole(tau*v)
            return on_face(p[0]*u, p[1]*u, .0015+.006*(1-u*u), s)

        def dusk(u, v):
            y = hole(tau*v)[1]*u
            c = mix(paint("5a3a4e"), paint("33222f"), smooth(-.045, .04, y))
            # Two slanted streaks of light.
            d = hole(tau*v)[0]*u*s*.55+y
            return mix(c, paint("b793a6"), .55*exp(-((d-.018)/.0055)**2)+.30*exp(-((d-.004)/.003)**2))
        sheet(glass, 16, 64, lens, dusk)
        outward_front(glass, first)
    a, b = on_face(-.036, bridge_y, .001, -1), on_face(-.036, bridge_y, .001, 1)
    m.sweep([(a, .0075, .95), (add(mix(a, b, .28), (0, .007, -.008)), .0072, 1.02), (add(mix(a, b, .5), (0, .010, -.011)), .0072, 1.04), (add(mix(a, b, .72), (0, .007, -.008)), .0072, 1.02), (b, .0075, .95)], WHITE, 14, Y, soften=True)
    m.save("clothes/"+name)
    glass.save("clothes/"+name+"_lens")


def outward_ring(m, first, side):
    """Turns a ring around one lens to its outside, judged at its front."""
    total = 0
    for f in m.faces[first:]:
        a, b, c = (m.points[k] for k in f)
        n = cross(sub(b, a), sub(c, a))
        middle = mul(add(a, b, c), 1/3)
        # The front half of the ring has to face the front.
        rise = EYE[2]+(abs(middle[0])-EYE[0])*sin(TURN)/cos(TURN)-.002-middle[2]
        total += -n[2]*rise
    if total < 0:
        m.faces[first:] = [f[::-1] for f in m.faces[first:]]


def more_sunglasses():
    def star(a):
        # Five soft points, one of them up.
        r = .064-.030*abs(((5*(a-pi/2)/tau+.5) % 1)-.5)**.8*1.74
        return r*cos(a), r*sin(a)-.002
    frames("glasses_star", star, bar=.0085, bridge_y=.012, hinge=.052)

    def cat_eye(a):
        c, s = cos(a), sin(a)
        k = (abs(c)**2.6+abs(s)**2.6)**(-1/2.6)
        u, v = .049*c*k, .033*s*k
        up = max(0, u/.049)**2.4*max(0, .25+s)
        return u*(1+.50*up)+.001, v+.042*up
    frames("glasses_cat", cat_eye, bar=.0095, bridge_y=.012, hinge=.054)

    def leaf(a):
        # A beech leaf that points outward and up.
        u, v = .064*cos(a), .042*sin(a)*(1-.80*abs(cos(a))**2.6)
        return u*.93-v*.36, v*.93+u*.36
    frames("glasses_leaf", leaf, bar=.0082, bridge_y=.0, hinge=.050)

    def wing(a):
        # The upper wing is the larger one.
        r = .036+.034*max(0, cos(a-.80))**2.2+.020*max(0, cos(a+1.05))**5+.010*max(0, cos(a-pi))**2
        return r*cos(a), r*sin(a)-.002
    frames("glasses_butterfly", wing, bar=.0085, bridge_y=.006, hinge=.052)


def sunglasses():
    frames("glasses_round", lambda a: (.047*cos(a), .047*sin(a)))

    def square(a):
        c, s = cos(a), sin(a)
        k = (abs(c)**4.5+abs(s)**4.5)**(-1/4.5)
        u, v = .050*c*k, .038*s*k
        # Wider at the brow, and swept up at the outer corner.
        return u*(1+2.4*v)+.002, v+.10*max(0, u)*(1 if v > 0 else .3)
    frames("glasses_square", square, bar=.0092, bridge_y=.016, hinge=.054)

    def flower(a):
        r = .050+.019*abs(cos(3*a+pi/2))**.75
        return r*cos(a), r*sin(a)
    frames("glasses_flower", flower, inner=lambda a: (.037*cos(a), .037*sin(a)), bridge_y=.004, hinge=.056)

    def heart(a):
        # The classic curve, a little wider than tall.
        t = pi/2-a
        x, y = 16*sin(t)**3, 13*cos(t)-5*cos(2*t)-2*cos(3*t)-cos(4*t)
        return .0033*x, .0033*(y+2.6)
    frames("glasses_heart", heart, bar=.0085, bridge_y=.018, hinge=.052)


if __name__ == "__main__":
    checked_shirt()
    striped_jersey()
    knit_vest()
    raincoat()
    apron()
    patched_pants()
    rolled_jeans()
    knickerbockers()
    checked_pants()
    striped_leggings()
    clogs()
    sneakers()
    rain_boots()
    curly_shoes()
    sunglasses()
    more_sunglasses()
