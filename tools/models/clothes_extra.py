"""Build the third set of clothes in data/clothes.json: more tops, a dress, skirts, pants, shoes and
what goes around the neck. Run with Python 3.10+, then finish.py with -- clothes.
The tools are in clothing.py and clothes_more.py.
"""
from math import cos, exp, pi, sin, sqrt, tau

from clothes_more import BRASS, band, button, front_of, hood_roll, last, leg, outward_front, rows_below, shoe, sock
from clothing import ARMPIT, WHITE, Garment, blend, top
from hats import outward, squash, star_at
from kit.core import DOWN, GOLDEN, O, X, Y, Z, Model, add, finer, mix, mul, paint, smooth, sub, unit
from kit.palette import CREAM
from kit.place import bend
from kit.plants import blade, petals
from kit.shapes import ball, hoop, sheet

ROSE, GOLD, SKY = "d9786f", "eab14c", "7fa3bd"


def on(body, x, y, lift=0.0, behind=False):
    """A spot on a top."""
    r = blend(body, y)[0]+lift
    return (x, y, sqrt(max(.0004, r*r-x*x))*.91*(1 if behind else -1))


def around(body, a, y, lift=0.0):
    r = blend(body, y)[0]+lift
    return (r*cos(a), y, -r*sin(a)*.91)


def strip_on(m, body, points, wide, thick=.006, lift=.004, steps=4):
    """A flat band of cloth along (x, y) on the front of a top."""
    path = bend([on(body, x, y, lift) for x, y in points], steps)
    band(m, path, (0, .52, .02), wide, thick)


# --- Tops ------------------------------------------------------------------------------------

LONG_SLEEVE = [(.074, .102, .16, 1), (.088, .106, .28, 1), (.102, .107, .41, 1), (.118, .106, .64, 1), (.134, .103, .82, 1), (.15, .099, .93, 1), (.166, .096, 1, 1), (.182, .095, 1, 1), (.196, .093, 1, .98), (.208, .086, 1, .92),
               (.214, .073, 1, .74), (.218, .071, 1, .9), (.224, .075, 1, 1.03), (.238, .076, 1, 1.04), (.252, .075, 1, 1.04), (.264, .074, 1, 1.04), (.271, .070, 1, .95), (.273, .060, 1, .7), (.268, .05, 1, .55)]
RIBBED_HEM = [(.342, .20, .45), (.326, .250, .55), (.318, .267, .72), (.317, .276, .92), (.323, .280, 1.02), (.34, .280, 1), (.358, .279, .97)]


def ribbed(low=.374, more=None):
    def fold(t, y):
        if y < low:
            return .018*cos(40*t), 0
        if y > .73:
            return 0, 0
        slouch = max(0, min(1, (.56-y)/.16))
        return .013*sin(4*t+.9+6*y)*slouch+.009*sin(7*t-11*y), .010*sin(2*t+.4)*slouch
    return fold


def cardigan():
    """An open-necked cardigan over a cream shirt, with a wide band and wooden buttons."""
    body = [(.372, .279, .84), (.386, .292, .97), (.41, .297, 1), (.45, .291, 1), (.52, .277, 1), (.60, .262, 1), (.655, .248, 1), (.70, .222, .98), (.735, .184, .92)]

    def edge(y):
        """How far from the middle the opening reaches."""
        return .118*smooth(.50, .735, y)**.8

    def trim(i, y):
        t = tau*i/80
        if sin(t) < 0:
            return 0.0 if y < .742 else 1.0
        x = blend(body, y)[0]*cos(t)
        return 1.0 if y > .742 else max(0, min(1, .5+9*(edge(y)-.012-abs(x))))
    top("cardigan", RIBBED_HEM, body, [(.742, .178, .9), (.756, .176, 1), (.770, .170, 1.03), (.777, .160, .98), (.772, .149, .75), (.758, .142, .5)], LONG_SLEEVE, ribbed(), trim, lambda d: 0.0)
    m = Garment()
    for s in (-1, 1):
        points = [(s*(edge(y)+.013), y) for y in (.330, .375, .42, .47, .52, .57, .62, .66, .695, .720)]
        path = [on(body, x, y, .008) for x, y in points]
        path[0] = (path[0][0], path[0][1], path[1][2]+.008)
        # Around the back of the neck the two bands meet.
        for a in (.36, .10, -.20, -.50, -.80, -1.2, -1.58):
            path.append((s*.196*cos(a), .752+.010*(a < 0), -.196*sin(a)*.95))
        band(m, bend(path, 3), (0, .52, .02), .019, .0085)
    # Two patch pockets with a ribbed rim.
    at = front_of(body, .004)
    for s in (-1, 1):
        for y, tall, wide, lift in ((.428, .040, .046, .005), (.466, .010, .049, .011)):
            first = len(m.faces)

            def pocket(u, v, y0=y, tall=tall, wide=wide, lift=lift, s=s):
                a, r = tau*v, sin(pi*u/2)
                c, q = cos(a), sin(a)
                k = (abs(c)**6+abs(q)**6)**(-1/6)
                x, y = s*.135+wide*c*k*r, y0+tall*q*k*r
                return (x, y, at(x, y)-.001-lift*(1-r**10))
            sheet(m, 10, 44, pocket, lambda u, v: paint(WHITE, 1-(.15 if .82 < sin(pi*u/2) < .93 else 0)-.12*u**14))
            outward_front(m, first)
    m.save_trimmed("cardigan_band")
    m = Model()
    for y in (.352, .408, .464):
        button(m, add(on(body, .013, y, .018), (0, 0, 0)), DOWN, .0145, "a06a3f")
    # A daisy sewn on one side.
    p = on(body, -.150, .600, .008)
    petals(m, p, unit((-.55, .05, -1)), .034, 9, CREAM, "eeb13c", wide=.42, cup=.08, rows=6, columns=5, eye_r=.34, outward=True)
    m.regions = {}
    m.save("clothes/cardigan_buttons")


HOODY = [(.372, .281, .84), (.386, .299, .97), (.41, .305, 1), (.45, .299, 1), (.52, .282, 1), (.60, .264, 1), (.655, .249, 1), (.70, .222, .98), (.735, .184, .92)]


def hoodie():
    """Thick cotton with a hood, a pocket to warm the hands and a leaf printed on the chest."""
    top("hoodie", RIBBED_HEM, HOODY, [(.742, .178, .84), (.752, .180, 1), (.768, .178, 1.03), (.778, .168, 1), (.776, .156, .8), (.76, .148, .5)], LONG_SLEEVE, ribbed(), lambda i, y: 0.0, lambda d: 0.0)
    m = Garment()
    hood_roll(m, True)
    at = front_of(HOODY, .003)
    first = len(m.faces)

    def pocket(u, v):
        # Wide below, with slanted openings for the hands.
        a, r = tau*v, sin(pi*u/2)
        c, q = cos(a), sin(a)
        k = (abs(c)**7+abs(q)**7)**(-1/7)
        x, y = c*k*r, q*k*r
        x, y = .130*x*(1-.36*smooth(-.2, 1, y)), .438+.052*y
        return (x, y, at(x, y)-.001-.011*(1-r**10))
    sheet(m, 16, 72, pocket, lambda u, v: paint(WHITE, 1.02-(.16 if .87 < sin(pi*u/2) < .95 else 0)-.14*u**14))
    outward_front(m, first)
    m.save_trimmed("hoodie_hood")
    m = Model()
    # Cords with knotted ends.
    for s, long in ((-1, .125), (1, .105)):
        path = [on(HOODY, s*.050, .735, .012), on(HOODY, s*.056, .70, .012), on(HOODY, s*.054, .66, .009), on(HOODY, s*.060, .735-long, .009)]
        m.sweep([(p, .0062, 1) for p in bend(path, 4)], "f0e2c4", 10, X)
        end = path[-1]
        m.sweep([(add(end, (0, .008, 0)), .0075, .9), (end, .0105, 1), (add(end, (0, -.012, 0)), .0095, 1), (add(end, (0, -.024, 0)), .0085, .95), (add(end, (0, -.026, 0)), .003, .9)], "f0e2c4", 12, X)
    # A sprout on the chest.
    c = on(HOODY, 0, .542, .006)
    m.sweep([(add(c, (0, -.040, .002)), .0040, .9), (add(c, (.003, -.010, -.001)), .0045, 1), (add(c, (0, .012, 0)), .0035, 1)], "f0e2c4", 10, X)
    for s in (-1, 1):
        blade(m, add(c, (0, .004, -.001)), add(c, (s*.056, .040, .004)), .021, "5a8544", up=(0, 0, -1), curl=.04, fold=.08, veins=3, rows=12, columns=8)
    m.regions = {}
    m.save("clothes/hoodie_cords")


PUFF = .548-.0129*16


def puffy_jacket():
    """Quilted for the snow, with a zip and a high collar."""
    def puffed(y):
        return abs(sin(pi*(y-PUFF)/.0645))**.6

    def fold(t, y):
        if y < PUFF or y > .728:
            return 0, 0
        k = puffed(y)
        gather = cos(17*t+3*sin(2*t))*(1-k)
        return .062*k-.020+.012*gather, 0
    body = [(PUFF, .285, .92), (.40, .290, .96), (.45, .284, .96), (.52, .272, .96), (.60, .258, .96), (.655, .245, .96), (.70, .219, .95), (.735, .182, .9)]
    sleeve = []
    for k in range(15):
        d = .074+.0125*k
        p = abs(sin(pi*k/5))**.6
        sleeve.append((d, .095+.017*p-.010*smooth(.16, .25, d), min(1, .16+.13*k), .80+.20*p))
    sleeve += [(.252, .072, 1, .8), (.258, .076, 1, 1), (.268, .076, 1, 1.03), (.275, .072, 1, .95), (.274, .06, 1, .68), (.266, .05, 1, .55)]
    top("puffy_jacket", [(.366, .225, .45), (.348, .272, .55), (.336, .282, .74), (.334, .287, .95)], body,
        [(.742, .182, .8), (.750, .196, .95), (.764, .203, 1.02), (.778, .200, 1.03), (.788, .190, 1.02), (.791, .176, .9), (.784, .164, .7), (.768, .156, .5)],
        sleeve, fold, lambda i, y: 0.0, lambda d: 1.0 if d > .25 else 0.0, shade=lambda i, y: -.16*(1-puffed(y)) if PUFF < y < .728 else 0)
    m = Garment()
    # A placket over the zip, and a patch pocket.
    collar = [(.728, .1845), (.742, .184), (.750, .196), (.764, .203), (.778, .200), (.788, .190), (.80, .186)]

    def front(y, lift):
        r = blend(collar, y)[0] if y > .728 else blend(body, y)[0]*(1+.062*puffed(y)-.010)
        return (0, y, -r*.91-lift)
    path = [front(y, .003) for y in [.340+.0075*k for k in range(60)]]
    band(m, path, (0, .52, .2), .017, .006)
    m.save_trimmed("puffy_jacket_zip")
    m = Model()
    for k in range(43):
        y = .345+.0092*k
        ball(m, front(y, .0095), (.0050, .0026, .0028), "d8b36a", 6)
    p = front(.722, .016)
    m.sweep([(p, .006, .9), (add(p, (0, -.012, -.004)), .0085, 1), (add(p, (0, -.034, -.006)), .0075, 1.04), (add(p, (0, -.038, -.006)), .003, 1.04)], BRASS, 12, X,
            deform=lambda q, a, i, c: ((q[0], q[1], p[2]-.004+(q[2]-p[2]+.004)*.5), c))
    m.save("clothes/puffy_jacket_teeth")


def waistcoat():
    """A smart waistcoat over a shirt, with a watch chain. The collar is the one of the knit vest."""
    body = [(rows_below(15), .281, .97), (.372, .283, 1), (.42, .283, 1), (.46, .280, 1), (.52, .271, 1), (.60, .258, 1), (.655, .246, 1), (.70, .220, .98), (.735, .180, .92)]

    def neck(t, y):
        x = blend(body, y)[0]*cos(t)
        if sin(t) < 0:
            return .722-y
        return .575+1.25*abs(x)-y if abs(x) < .14 else .722-y

    def fold(t, y):
        # Two points in front, over the pants.
        front = max(0, sin(t))
        x = cos(t)
        point = exp(-((abs(x)-.24)/.13)**2)*front
        return .010*sin(4*t+1+7*y)*smooth(.56, .40, y), -.026*point*smooth(.42, .34, y)
    sleeve = [(.074, .104, .16, 1), (.083, .109, .2, 1.05), (.092, .108, .26, 1.02), (.097, .1015, .3, .74), (.105, .099, .38, .92)]
    sleeve += [(.105+.0125*k, .100+.005*sin(pi*k/9)-.018*smooth(.17, .22, .105+.0125*k), min(1, .38+.12*k), 1) for k in range(1, 10)]
    sleeve += [(.222, .076, 1, .82), (.226, .081, 1, .98), (.240, .083, 1, 1.02), (.262, .082, 1, 1.03), (.271, .078, 1, .95), (.270, .064, 1, .68), (.262, .053, 1, .55)]
    top("waistcoat", [(.372, .20, .45), (.356, .258, .55), (.347, .268, .72), (.346, .277, .92)], body, [(.739, .170, .84), (.745, .160, .7)], sleeve, fold,
        lambda i, y: max(0, min(1, .5-9*neck(tau*i/80, y))), lambda d: 0.0 if d < .095 else 1.0,
        shade=lambda i, y: (-.16 if 0 < neck(tau*i/80, y) < .008 else 0)-(.09 if i % 4 == 0 and neck(tau*i/80, y) > 0 else 0))
    m = Garment()
    # Lapels that fold back along the opening.
    for s in (-1, 1):
        first = len(m.faces)

        def lapel(u, v, s=s):
            y = .575+.137*u
            inner = (y-.575)/1.25+.004
            wide = .046*sin(pi*min(1, .12+.80*u))**.8+.004
            b = tau*v
            x = inner+wide*(.5+.5*cos(b))-.004
            return add(on(body, s*x, y+.012*(.5+.5*cos(b)), .008), (0, 0, -.0055*sin(b)))
        sheet(m, 20, 18, lapel, lambda u, v: paint(WHITE, .92+.14*sin(tau*v)-(.14 if .84 < (.5+.5*cos(tau*v)) < .95 else 0)))
        outward(m, first)
        # A narrow pocket with a welt.
        strip_on(m, body, [(s*.092, .440), (s*.128, .444), (s*.164, .452)], .0095)
    # The overlap down the front.
    strip_on(m, body, [(.020, y) for y in (.352, .40, .45, .50, .55, .578)], .003, .004, .003)
    m.save_trimmed("waistcoat_lapels")
    m = Model()
    for k in range(4):
        button(m, on(body, 0, .385+.052*k, .006), DOWN, .0125, BRASS)
    # The chain hangs from a button to the pocket.
    a, b = on(body, .004, .489, .014), on(body, .128, .452, .014)
    for k in range(17):
        t = k/16
        x, y = a[0]+(b[0]-a[0])*t, a[1]+(b[1]-a[1])*t-.052*sin(pi*t)
        p = on(body, x, y, .011)
        ball(m, p, (.0055, .0042, .0036) if k % 2 else (.0040, .0042, .0036), "e0b456", 8)
    m.regions = {}
    m.save("clothes/waistcoat_buttons")


BLOUSE = [(.352, .286, .98), (.375, .287, 1), (.44, .280, 1), (.52, .269, 1), (.60, .258, 1), (.655, .248, 1), (.70, .224, .99), (.735, .186, .94)]


def flower_blouse():
    """A loose blouse with full sleeves and flowers sewn around the neck and hem."""
    def fold(t, y):
        near = smooth(.62, .73, y)
        return .020*cos(26*t)*near+.018*sin(6*t+.8+5*y)*smooth(.60, .36, y), .008*sin(3*t+.6)*smooth(.5, .36, y)
    top("flower_blouse", [(.372, .225, .45), (.358, .268, .55), (.346, .280, .74), (.343, .286, .95)], BLOUSE,
        [(.738, .184, .84), (.744, .192, .98), (.752, .196, 1.04), (.757, .188, 1), (.752, .176, .7), (.742, .168, .5)],
        [(.074, .102, .16, .96), (.088, .112, .28, 1), (.104, .121, .45, 1), (.122, .126, .68, 1), (.140, .124, .85, 1), (.156, .114, .95, .96), (.166, .098, 1, .84), (.171, .092, 1, .72), (.175, .094, 1, .95), (.183, .101, 1, 1.03),
         (.190, .104, 1, 1.05), (.189, .095, 1, .7), (.176, .086, 1, .5)],
        fold, lambda i, y: 0.0, lambda d: 0.0)
    m = Model()
    colors = (ROSE, GOLD, SKY, "c78fb0")
    # A garland in front of the neck, and a ring of flowers around the hem.
    spots = [(pi/2+.27*k, .690-.030*exp(-(k/2.2)**2)-(.002 if k % 2 else 0), (.026, .020)[k % 2], k) for k in range(-4, 5)]
    spots += [(tau*k/18+.1, .392+.006*(-1)**k, (.027, .019)[k % 2], k+3) for k in range(18)]
    for a, y, size, k in spots:
        p = around(BLOUSE, a, y, .011+.004*(y < .45))
        facing = unit((cos(a), .1, -sin(a)))
        petals(m, p, facing, size, 6 if k % 2 else 5, colors[k % 4], "f3e4c6" if k % 4 == 1 else "eeb13c", wide=.6, cup=.08, start=k, rows=5, columns=4, eye_r=.30, outward=True)
        for s in (-1, 1):
            q = around(BLOUSE, a+s*.125*(.255/blend(BLOUSE, y)[0]), y-.006, .008+.004*(y < .45))
            blade(m, add(p, mul(sub(q, p), .35)), q, .016, "7c9a58", up=facing, curl=.03, fold=.08, veins=2, rows=6, columns=4)
    m.regions = {}
    m.save("clothes/flower_blouse_flowers")


# --- A dress and skirts ----------------------------------------------------------------------

def skirt(name, rows, form=None, trim=None, n=160, m=None, save=True):
    """A skirt from the hem up, with an inside that shows when its owner sits. form(t, y) gives (share more
    radius, more height, light)."""
    m = m or Garment()
    low = rows[0]
    inside = [(rows[-1][0]-.004, rows[-1][1]-.012, .4), (low[0]+.05, blend([(y, r) for y, r, _ in rows], low[0]+.05)[0]-.012, .42), (low[0]+.006, low[1]-.010, .55)]
    rings = []
    for k, (y, r, shade) in enumerate(inside+finer(rows, 3)):
        spots, marks = [], []
        for i in range(n):
            t = tau*i/n
            wide, high, light = form(t, y) if form else (0, 0, 0)
            q = r*(1+wide)
            spots.append(((q*cos(t), y+high, -q*sin(t)*.92), paint(WHITE, max(.2, min(1.12, shade+(light if k > 2 else 0))))))
            marks.append(trim(t, y) if trim and k > 2 else 0.0)
        rings.append(m.ring(spots, lambda i: marks[i]))
    m.loft(rings, caps=False)
    if save:
        m.save_trimmed(name)
    return m


def full(low, wide, high=.478, waist=.262, hidden=None):
    """The outline of a gathered skirt. Above the hem of a top it stays within "hidden"."""
    out = [(low, wide-.006, .8), (low-.004, wide, .95), (low+.004, wide+.003, 1.04)]
    for k in range(1, 9):
        u = k/9
        r = wide+(waist-wide)*u**1.35+.012*sin(pi*u)
        if hidden:
            y = low+(high-low)*u
            r = hidden+(wide-hidden)*smooth(.322, low, y)**.8 if y < .322 else hidden
        out.append((low+(high-low)*u, r, 1.02-.04*u))
    return out+[(high, waist, .86)]


def sundress():
    """A cotton dress with a sash and a full skirt that has two bands near the hem."""
    body = [(rows_below(9), .262, .95), (.47, .264, 1), (.52, .264, 1), (.60, .254, 1), (.655, .244, 1), (.70, .218, .99), (.735, .176, .92)]
    top("sundress", [(.45, .20, .4), (.436, .235, .5), (.430, .250, .6), (.429, .258, .8)], body,
        [(.738, .182, .98), (.746, .190, 1.04), (.754, .190, 1.05), (.760, .180, 1), (.757, .166, .7), (.744, .158, .5)],
        [(.074, .100, .16, .96), (.088, .109, .3, 1), (.104, .117, .5, 1), (.120, .119, .75, 1), (.134, .112, .9, .94), (.142, .101, .96, .78), (.146, .101, 1, .98), (.154, .104, 1, 1.05), (.162, .102, 1, 1), (.161, .094, 1, .62), (.146, .087, 1, .5)],
        lambda t, y: (.012*sin(16*t)*smooth(.50, .44, y)+.007*sin(5*t+8*y), 0), lambda i, y: 1.0 if y > .737 else 0.0, lambda d: 1.0 if d > .1455 else 0.0)

    def gathered(t, y):
        low = smooth(.478, .24, y)
        k = cos(17*t+1.2*sin(3*t))
        return .034*k*low+.014*cos(34*t)*(1-low), .008*sin(5*t)*low, .075*k*(.35+.65*low)
    m = skirt("sundress_skirt", full(.212, .345), gathered, lambda t, y: .5+90*(max(.0065-abs(y-.236), .0035-abs(y-.256))), save=False)
    m.save_trimmed("sundress_skirt")
    m = Garment()
    hoop_band(m, [around(body, tau*k/60, .468+.002*sin(4*tau*k/60), .010) for k in range(61)], .019)
    bow(m, (.055, .468, -.270), unit((.2, 0, -1)), 1.0)
    m.save_trimmed("sundress_sash")


def hoop_band(m, path, wide, thick=.006):
    band(m, path, None, wide, thick, True)


def bow(m, knot, out, size, tails=True):
    side = unit((-out[2], 0, out[0]))
    for s in (-1, 1):
        first = len(m.faces)

        def loop(u, v, s=s):
            b = tau*v
            fat = sin(pi*min(1, u*.93+.05))**.7
            return add(knot, mul(side, s*size*(.004+.066*u)), mul(Y, size*(.024*sin(b)*(.35+.9*fat*u**.4)-.008*u*u)), mul(out, size*(.006+.012*cos(b)*fat)))
        sheet(m, 12, 20, loop, lambda u, v: paint(WHITE, .76+.28*u**.5+.05*cos(3*tau*v)))
        outward(m, first)
        if tails:
            tail = [(add(knot, mul(side, s*size*(.006+.030*t)), mul(Y, -size*(.010+.095*t)), mul(out, size*(.004+.016*t))), size*.017*(.6+.5*t), .82+.22*t) for t in (0, .2, .45, .7, .92, 1)]
            m.sweep(tail, WHITE, 14, X, deform=lambda p, a, i, c, tail=tail: (add(tail[i][0], squash(sub(p, tail[i][0]), out, .25)), c))
    ball(m, add(knot, mul(out, size*.009)), (size*.0145, size*.0165, size*.0120), WHITE, 16)


def pleated_skirt():
    """Tartan in knife pleats, with a big brass pin."""
    def pleat(t, y):
        # Each pleat rises slowly and folds back at once.
        u = (24*t/tau) % 1
        low = smooth(.315, .25, y)
        saw = u if u < .82 else (1-u)/.18*.82
        return .062*(saw-.4)*low, 0, (.14*(saw-.5))*(.4+.6*low)-(.20 if u > .93 else 0)*low-.17*smooth(.35, .65, .5+.5*sin(tau*y/.074))-.13*(1 if (24*t/tau) % 3 < 1 else 0)

    def lines(t, y):
        u = (24*t/tau) % 3
        return .5+60*(.0034-min(abs((y+.012) % .074-.037), abs(u-1.55)*.075))
    skirt("pleated_skirt", full(.195, .325, waist=.245, hidden=.252), pleat, lines, n=288)
    m = Model()
    a = pi/2-.62
    p, q = (.283*cos(a), .280, -.283*sin(a)*.92), (.324*cos(a), .222, -.324*sin(a)*.92)
    out = unit((cos(a), .1, -sin(a)))
    p, q = add(p, mul(out, .010)), add(q, mul(out, .014))
    m.sweep([(p, .0050, 1), (mix(p, q, .5), .0050, 1), (q, .0050, 1)], BRASS, 10, X)
    side = unit((sin(a), 0, cos(a)))
    m.sweep([(add(p, mul(side, .013)), .0045, .9), (mix(add(p, mul(side, .013)), add(q, mul(side, .013)), .5), .0045, 1), (add(q, mul(side, .013)), .0045, .9)], BRASS, 10, X)
    ball(m, add(p, mul(side, .0065), (0, .006, 0)), (.0135, .0135, .0095), BRASS, 14)
    ball(m, add(q, mul(side, .0065), (0, -.004, 0)), (.0105, .0085, .0065), BRASS, 12)
    m.save("clothes/pleated_skirt_pin")


def petal_skirt():
    """Two rings of flower petals, over a plain short skirt."""
    m = skirt("", full(.240, .275, waist=.235, hidden=.240), None, None, n=72, save=False)
    for ring, (count, low, wide, waist, shade) in enumerate(((9, .182, .328, .240, .80), (9, .212, .332, .250, 1.04))):
        for k in range(count):
            a0 = tau*(k+.5*ring)/count
            first = len(m.faces)

            def petal_(u, v, a0=a0, ring=ring):
                w = 2*v-1
                # Broad and rounded at the hem.
                half = (.40-.03*ring)*(1-.10*u)*sqrt(max(.0004, 1-max(0, (u-.42)/.58)**2.4))
                a = a0+half*w
                y = .476+(low-.476)*u
                r = waist+(wide-waist)*smooth(.25, 1, u)**.8+.020*(1-w*w)*smooth(.3, .6, u)+.020*u**4+.004*(k % 2)
                return (r*cos(a), y, -r*sin(a)*.92)
            sheet(m, 14, 12, petal_, lambda u, v: paint(WHITE, shade*(.62+.50*u-.10*exp(-((v-.5)/.05)**2)+.035*cos(9*pi*(2*v-1))+.10*smooth(.85, 1, abs(2*v-1)))), False, back=.006)
            # The side away from the body has to face out.
            a, b, c = (m.points[i] for i in m.faces[first+14*12])
            u_, v_ = sub(b, a), sub(c, a)
            n = (u_[1]*v_[2]-u_[2]*v_[1], u_[2]*v_[0]-u_[0]*v_[2], u_[0]*v_[1]-u_[1]*v_[0])
            if n[0]*a[0]+n[2]*a[2] > 0:
                m.faces[first:] = [f[::-1] for f in m.faces[first:]]
    m.save_trimmed("petal_skirt")
    m = Model()
    # Green leaves lie over the petals, as under a flower.
    for k in range(9):
        a = tau*(k+.75)/9
        out = (cos(a), 0, -sin(a)*.92)
        blade(m, add(mul(out, .290), (0, .368, 0)), add(mul(out, .340), (0, .268, 0)), .030, ("7b9a55", "86a45c")[k % 2], up=unit(add(out, (0, .45, 0))), curl=.08, fold=.12, veins=3, rows=12, columns=6)
    m.regions = {}
    m.save("clothes/petal_skirt_leaves")


# --- Pants -----------------------------------------------------------------------------------

def pajama_pants():
    """Soft and wide, with stars all over and a turned-up hem."""
    def stars(t, y, inside=False):
        if inside or y < -.142:
            return 1.0 if y < -.142 and not inside else 0
        best = 0
        for row in range(5):
            h = -.118+.043*row
            count = 7
            u = ((t/tau*count+.5*(row % 2)+.5) % 1-.5)*tau*.100/count
            if abs(y-h) < .03:
                best = max(best, star_at(u, y-h, .0165, .5*sin(3*row)))
        return min(1, best)
    leg("pajama_leg", [(-.150, .070, .45), (-.171, .078, .56), (-.178, .0845, .84)],
        [(-.176, .089, 1), (-.166, .0905, 1.04), (-.148, .0905, 1.03), (-.1435, .088, .78), (-.138, .0895, .95), (-.11, .096, 1), (-.07, .103, 1), (-.03, .106, 1), (0, .109, 1), (.03, .110, 1), (.066, .089, .8)],
        lambda t, y: (.016*sin(5*t+28*y), 0), stars, n=150, folds=.010, step=.0036)


def corduroy_pants():
    """Fine ridges from hip to hem, and a leather button at the ankle."""
    def cords(t, y):
        k = cos(44*t)
        return .012*k, .085*k-(.12 if -.1535 < y < -.149 else 0)
    leg("corduroy_leg", [(-.150, .060, .45), (-.171, .068, .56), (-.177, .0745, .84)], [(-.175, .0795, .98), (-.156, .0805, 1), (-.13, .085, 1), (-.10, .094, 1), (-.07, .100, 1), (-.03, .103, 1), (.03, .108, 1), (.066, .088, .8)],
        cords, n=176, folds=.012)


def flared_jeans():
    """Wide at the hem, with flowers climbing up the outer side."""
    def form(t, y):
        out = ((t+pi) % tau-pi)*.09
        return .020*sin(6*t+1)*smooth(-.10, -.22, y), -.15*exp(-(out/.0028)**2)+.10*exp(-((t-pi/2)/.7)**2)*smooth(-.10, .0, y)-(.13 if -.2255 < y < -.221 else 0)
    rows = [(-.236, .121, .95), (-.228, .1215, 1.02), (-.20, .114, 1), (-.17, .107, 1), (-.14, .1015, 1), (-.11, .098, 1), (-.07, .0975, 1), (-.03, .101, 1), (.03, .107, 1), (.066, .088, .8)]
    leg("flared_leg", [(-.18, .098, .4), (-.215, .110, .5), (-.237, .117, .75)], rows, form, None, n=96, folds=.008)
    m = Model()
    for k, (a, y, size, color) in enumerate(((.55, -.190, .026, ROSE), (.95, -.160, .021, CREAM), (.25, -.145, .022, GOLD), (.70, -.118, .018, ROSE), (1.30, -.198, .020, GOLD))):
        r = blend([(y_, r_) for y_, r_, _ in rows], y)[0]+.0045
        p = (r*cos(a), y, -r*sin(a))
        out = unit((cos(a), 0, -sin(a)))
        petals(m, p, out, size, 6, color, "eeb13c" if color != GOLD else "a8622f", wide=.58, cup=.08, start=k, rows=5, columns=4, eye_r=.32, outward=True)
        run = (sin(a), 0, cos(a))
        for s in (-1, 1):
            blade(m, p, add(p, mul(run, s*.030), (0, -.014, 0), mul(out, -.004)), .014, "7c9a58", up=out, curl=.03, fold=.1, veins=2, rows=6, columns=4)
    m.regions = {}
    m.save("clothes/flared_flowers")


# --- Shoes -----------------------------------------------------------------------------------

def bunny_slippers():
    """Fluffy slippers with a face and long ears."""
    m = Garment()

    def fluffy(t, i, y):
        k = sin(13*t+i*2.1)*sin(9*t-i*1.7)
        return .020*k, .05*k
    form = {"slope": .020, "long": .86, "toe": .0, "wide": .24}
    shoe(m, [(-.300, .068, .55), (-.297, .082, .7), (-.286, .0915, .86), (-.268, .0965, .97), (-.248, .0965, 1), (-.230, .0905, 1.02), (-.215, .082, 1.03), (-.205, .0745, 1.03), (-.202, .068, .9), (-.210, .062, .6), (-.23, .055, .45)], fluffy, n=84, **form)
    for s in (-1, 1):
        ear = [((s*.030, -.232, -.110), .012, .85), ((s*.036, -.205, -.104), .0185, .97), ((s*.044, -.172, -.086), .021, 1.02), ((s*.054, -.146, -.060), .0185, 1.04), ((s*.062, -.130, -.040), .010, 1.05), ((s*.064, -.126, -.036), .003, 1.05)]
        out = unit((s*.15, .55, -.8))
        m.sweep(ear, WHITE, 18, X, deform=lambda p, a, i, c, ear=ear, out=out: (add(ear[i][0], squash(sub(p, ear[i][0]), out, .42)), c), soften=False)
    ball(m, (0, -.262, .102), (.024, .023, .021), WHITE, 18)
    m.save("clothes/bunny_slipper")
    m = Model()
    for s in (-1, 1):
        inner = [((s*.036, -.207, -.1125), .007, .92), ((s*.044, -.174, -.0955), .0105, 1), ((s*.053, -.149, -.0705), .0085, 1.02), ((s*.058, -.139, -.058), .002, 1.02)]
        out = unit((s*.15, .55, -.8))
        m.sweep(inner, "e8a69a", 12, X, deform=lambda p, a, i, c, q=inner, out=out: (add(q[i][0], squash(sub(p, q[i][0]), out, .3)), c))
        ball(m, (s*.030, -.240, -.158), (.0075, .0085, .006), "3b3130", 12)
        ball(m, (s*.0275, -.2370, -.1632), (.0022, .0022, .0018), "fffaf0", 6)
        for k in (-1, 0, 1):
            m.sweep([((s*.020, -.262+.002*k, -.174), .0014, 1), ((s*.050, -.260+.009*k, -.168), .0008, 1)], "f7ead0", 5, Y)
    ball(m, (0, -.253, -.176), (.0085, .0065, .0055), "d9786f", 12)
    m.regions = {}
    m.save("clothes/bunny_slipper_face")


def mary_janes():
    """Polished shoes with a strap, and socks with a frill."""
    m = Garment()
    form = {"slope": .046, "long": .72, "toe": .010, "wide": .18}
    rows = [(-.300, .070, .5), (-.297, .0805, .6), (-.287, .083, .72), (-.284, .0805, .62), (-.278, .083, .92), (-.262, .0855, 1), (-.245, .0835, 1.02), (-.230, .078, 1.04), (-.219, .0725, 1.06), (-.214, .069, 1.04), (-.216, .064, .7), (-.232, .058, .45)]
    shoe(m, rows, None, **form)
    path = []
    for k in range(25):
        a = pi*k/24
        x = .0775*cos(a)
        path.append((x, -.232+.034*sin(a)**.9, -.030-.052*sin(a)**.8))
    band(m, path, (0, -.26, .02), .0095, .0045)
    m.save("clothes/mary_jane")
    m = Model()
    button(m, (.066, -.212, -.056), unit((.72, .5, -.45)), .0105, BRASS)
    m.save("clothes/mary_jane_button")
    m = Model()
    sock(m, color="f3e9d6", high=-.138)
    # A frill falls over the cuff.

    def frill(u, v):
        a = tau*v
        k = cos(16*a)
        r = .074+.018*u+.006*k*u
        return (r*cos(a), -.150-.022*u-.003*k*u, -r*sin(a)+.002)
    m.save("clothes/mary_jane_sock")
    m = Model()
    sheet(m, 6, 128, frill, lambda u, v: paint("f7efe0", .88+.14*u+.06*cos(32*pi*v)*u), back=.003)
    m.save("clothes/mary_jane_frill")


def hiking_boots():
    """Sturdy leather with a thick sole, hooks and red laces."""
    m = Garment()

    def seams(t, i, y):
        toe = exp(-((abs((t-pi/2+pi) % tau-pi)-.95)/.06)**2) if 3 < i < 8 else 0
        heel = exp(-((abs((t-1.5*pi+pi) % tau-pi)-.55)/.06)**2) if i > 3 else 0
        return .006*sin(5*t+i), -.17*max(toe, heel)
    shoe(m, [(-.276, .082, .6), (-.268, .0855, .88), (-.256, .0865, 1), (-.242, .084, 1), (-.226, .079, 1), (-.208, .0765, 1), (-.190, .077, 1), (-.172, .0795, 1), (-.158, .082, 1), (-.150, .083, .95), (-.149, .078, .7), (-.16, .072, .5)],
         seams, slope=.040, long=.72, wide=.20, top_at=-.19, tall=True)
    m.save("clothes/hiking_boot")
    m = Model()

    def sole(p, t, i, c):
        # Deep notches run around the edge.
        cut = 1 if (18*t/tau) % 1 < .62 or i > 3 else 0
        x, y, z = last(p, .72, 0, .20)
        return (x*(1-.045*(1-cut)), y, z*(1-.045*(1-cut))), mul(c, 1 if cut else .62)
    m.profile(O, [(-.301, .080, .55), (-.299, .089, .75), (-.290, .0915, .92), (-.281, .0920, 1), (-.279, .0915, .8), (-.272, .0915, 1.02), (-.268, .0885, 1), (-.27, .080, .8)], "5b4438", 108, deform=sole)
    # A padded collar.
    hoop(m, [((.080*cos(tau*k/40), -.150, -.080*sin(tau*k/40)), .0095, .95+.05*cos(5*tau*k/40)) for k in range(40)], "c9a878", 12)
    rungs = [((0, -.236+.022*k, -.120+(.019*k if k < 2 else .012+.0125*k)), .024) for k in range(4)]
    for k, (c, w) in enumerate(rungs):
        for s in (-1, 1):
            a, b = add(c, (-s*w, -.008, .010)), add(c, (s*w, .008, .010))
            m.sweep([(a, .0042, .85), (add(mix(a, b, .5), (0, .003, -.012-.002*s)), .0048, 1.03), (b, .0042, .85)], "c2453a", 8, Y)
            ball(m, add(c, (s*(w+.003), 0, .009)), (.0065, .0065, .0055), BRASS, 10)
    head = add(rungs[-1][0], (0, .014, -.006))
    for s in (-1, 1):
        loop = [head, add(head, (s*.017, .009, -.006)), add(head, (s*.032, .002, -.008)), add(head, (s*.033, -.012, -.010)), add(head, (s*.017, -.009, -.010)), add(head, (0, -.001, -.006))]
        m.sweep([(p, .0042, .92+.02*i) for i, p in enumerate(bend(loop, 3))], "c2453a", 8, Z)
        m.sweep([(head, .0038, .95), (add(head, (s*.011, -.018, -.012)), .0038, 1), (add(head, (s*.020, -.038, -.022)), .0038, 1)], "c2453a", 8, Z)
    m.regions = {}
    m.save("clothes/hiking_boot_sole")


def winter_boots():
    """Felt boots with a thick cuff of fleece."""
    m = Garment()
    shoe(m, [(-.288, .084, .7), (-.278, .0895, .92), (-.264, .0905, 1), (-.246, .0875, 1.02), (-.226, .082, 1.02), (-.206, .0795, 1), (-.186, .081, 1), (-.166, .084, .95), (-.150, .085, .8), (-.148, .076, .5)],
         lambda t, i, y: (.008*sin(5*t+i), .02*sin(5*t+i)-(.16 if abs(abs((t-pi/2+pi) % tau-pi)-.02) < .05 and i > 2 else 0)), slope=.034, long=.72, wide=.22, top_at=-.20, tall=True)
    m.save("clothes/winter_boot")
    m = Model()
    m.profile(O, [(-.301, .080, .6), (-.299, .090, .8), (-.290, .0935, .95), (-.283, .0935, 1.02), (-.279, .089, .98), (-.28, .080, .8)], "8a6a50", 60, deform=lambda p, t, i, c: (last(p, .72, 0, .22), c))
    # The cuff is a ring of curls.
    n = 150
    hoop(m, [((.078*cos(tau*k/48), -.142, -.078*sin(tau*k/48)), .024, .98) for k in range(48)], "f3e7cf", 14)
    for i in range(n):
        a = i*GOLDEN
        b = -1.9+3.8*((i*.7548777) % 1)
        out = (cos(a)*cos(b), sin(b), -sin(a)*cos(b))
        at = add((.078*cos(a), -.142, -.078*sin(a)), mul(out, .015))
        s = .0150+.0012*sin(i*7.1)
        ball(m, at, (s, s, s), mix_hex(i), 7)
    m.regions = {}
    m.save("clothes/winter_boot_fleece")


def mix_hex(i):
    return ("f6ecd8", "f2e6d0", "f8efde")[i % 3]


# --- Around the neck -------------------------------------------------------------------------

# Just outside the collars of all tops.
NECK = [(.44, .300), (.52, .286), (.60, .270), (.655, .257), (.70, .238), (.735, .220), (.77, .205)]


def halves(name, build):
    """Two models: what lies on the chest, and what lies on the nape and stays off under a hood."""
    for back in (False, True):
        m = Garment()
        build(m, back)
        m.save_trimmed(name+("_nape" if back else ""))


# The part in front reaches a little behind the shoulders, where a hood covers its ends.
FRONT = (-.22, pi+.22)
BACK = (pi+.20, tau-.20)


def arc(back, count):
    a, b = BACK if back else FRONT
    return [a+(b-a)*k/count for k in range(count+1)]


def scarf():
    halves("scarf", scarf_half)


def scarf_half(m, back):
    """A long knitted scarf with stripes and a fringe, wound once around."""

    def knit(a, i):
        return .10*cos(9*a)+.03*sin(i*1.9)

    def stripes(i):
        return 1.0 if i % 12 in (0, 1, 2) else 0.0
    rings = []
    n = 28
    for t in arc(back, 36 if back else 60):
        k = round(t/tau*96)
        lift = .010*sin(t)*-1
        c = (.196*cos(t), .762+lift-.012*max(0, sin(t)), -.196*sin(t)*.96)
        out = unit((cos(t), 0, -sin(t)))
        spots = []
        for j in range(n):
            a = tau*j/n
            # Two soft folds of a wide scarf.
            r = .034*(1+.16*cos(2*a+.6)+.05*sin(3*t))
            spots.append((add(c, mul(out, r*cos(a)*1.02), mul(Y, r*sin(a)*1.22)), paint(WHITE, .90+.12*sin(a)+.6*knit(a, k)*.6)))
        rings.append(m.ring(spots, stripes(k)))
    for a, b in zip(rings, rings[1:]):
        m.strip(b, a)
    m.cap(rings[0])
    m.cap(rings[-1][::-1])
    # One end hangs in front and the other behind the shoulder.
    for side, front, long in ((-1, False, .230),) if back else ((1, True, .300),):
        path = []
        steps = 46
        for k in range(steps+1):
            u = k/steps
            y = .760-long*u
            x = side*(.112+.012*sin(3*u))
            r = blend(NECK, max(.44, y))[0]+.020
            z = sqrt(max(.001, r*r-x*x))*.93*(-1 if front else 1)
            path.append((x, y, z))
        first = len(m.faces)
        ring = []
        for k, p in enumerate(path):
            out = unit((p[0], 0, p[2]))
            across = unit((-out[2], 0, out[0]))
            spots = []
            for j in range(n):
                a = tau*j/n
                c, q = cos(a), sin(a)
                w = .046*min(1, .55+k/9)*abs(c)**.6*(1 if c > 0 else -1)
                d = .0125*abs(q)**.8*(1 if q > 0 else -1)*(1+.18*cos(10*w/.046*pi/2))
                spots.append((add(p, mul(across, w), mul(out, d)), paint(WHITE, .88+.14*max(0, q)+.10*cos(7*pi*w/.046)*max(0, q))))
            ring.append(m.ring(spots, 1.0 if 32 <= k <= 35 or 39 <= k <= 42 else 0.0))
        for a, b in zip(ring, ring[1:]):
            m.strip(a, b)
        m.cap(ring[0][::-1])
        m.cap(ring[-1])
        outward(m, first)
        end = path[-1]
        out = unit((end[0], 0, end[2]))
        across = unit((-out[2], 0, out[0]))
        for j in range(8):
            root = add(end, mul(across, -.040+.0115*j))
            before = len(m.points)
            m.sweep([(add(root, (0, .004, 0)), .0058, .85), (add(root, (0, -.018, 0), mul(out, .002)), .0062, 1), (add(root, (0, -.040, 0), mul(across, .003*sin(j*2)), mul(out, .003)), .0045, 1.04)], WHITE, 8, X)
            for i in range(before, len(m.points)):
                m.trim[i] = 1.0


def bow_tie():
    halves("bow_tie", bow_half)


def bow_half(m, back):
    """A large bow tie with dots, on a ribbon."""
    band(m, [(.191*cos(a), .744-.022*max(0, sin(a)), -.191*sin(a)*.98) for a in arc(back, 30)], None, .012, .005)
    if back:
        return
    knot = (0, .714, -.209)
    for s in (-1, 1):
        first, start = len(m.faces), len(m.points)

        def wing(u, v, s=s):
            b = tau*v
            c, q = cos(b), sin(b)
            tall = .016+.044*u**.8
            pinch = .5+.5*cos(5*b)
            return add(knot, (s*(.006+.092*u), tall*abs(q)**.75*(1 if q > 0 else -1), .018*u*u*1.6-.004-(.006+.014*sin(pi*min(1, .15+.8*u)))*c*(1-.12*pinch*(1-u))))
        grid = sheet(m, 30, 64, wing, lambda u, v: paint(WHITE, .72+.32*u**.5-.16*exp(-((u-.95)/.02)**2)+.05*cos(6*tau*v)*(1-u)))
        m.cap(grid[-1])
        outward(m, first)
        for k in range(start, len(m.points)):
            x, y, z = sub(m.points[k], knot)
            u, w = x/.030, y/.026
            row = round(w)
            d = sqrt(((u-.5*(row % 2)-round(u-.5*(row % 2)))*.030)**2+((w-row)*.026)**2)
            m.trim[k] = max(0, min(1, .5+80*(.0072-d)))
    m.sweep([(add(knot, (0, .023, -.004)), .010, .85), (add(knot, (0, .013, -.011)), .0155, .98), (add(knot, (0, 0, -.013)), .0165, 1.03), (add(knot, (0, -.013, -.011)), .0155, .98), (add(knot, (0, -.023, -.004)), .010, .85)], WHITE, 16, X)


def bandana():
    halves("bandana", bandana_half)


def bandana_half(m, back):
    """A dotted neckerchief with its point in front."""
    start, end = BACK if back else FRONT

    def roll(u, v):
        a = start+(end-start)*u
        b = tau*v
        r = .017*(1+.12*sin(5*a+2*b))
        return ((.200+r*cos(b))*cos(a), .752-.012*max(0, sin(a))+r*1.25*sin(b), -(.200+r*cos(b))*sin(a)*.97)
    first = len(m.faces)
    sheet(m, 40 if back else 60, 18, roll, lambda u, v: paint(WHITE, .90+.12*sin(tau*v)+.05*sin(9*tau*u+tau*v)))
    # A closed ring has its outside judged at one spot.
    f = m.faces[first+4]
    a, b, c = (m.points[i] for i in f)
    middle = mul(add(a, b, c), 1/3)
    heart = (.200*cos(start), .752, -.194*sin(start))
    u_, v_ = sub(b, a), sub(c, a)
    n = (u_[1]*v_[2]-u_[2]*v_[1], u_[2]*v_[0]-u_[0]*v_[2], u_[0]*v_[1]-u_[1]*v_[0])
    if sum(p*q for p, q in zip(n, sub(middle, heart))) < 0:
        m.faces[first:] = [f[::-1] for f in m.faces[first:]]
    if back:
        bandana_knot(m)
        return
    first, start = len(m.faces), len(m.points)

    def flap(u, v):
        # From ear to ear at the top, down to a soft point.
        w = 2*v-1
        half = 1.25*(1-u)**.85+.02
        a = pi/2+half*w
        y = .748-.150*u-.012*cos(half*w)
        r = blend(NECK, y)[0]+.010*(1-u)**2+.001+.006*sin(9*w*(1-u*.5)+2*u)*(1-u)*smooth(0, .2, u)
        return (r*cos(a), y, -r*sin(a)*(.915+.03*(1-u)))
    sheet(m, 44, 90, flap, lambda u, v: paint(WHITE, .92+.10*sin(9*(2*v-1)+2*u)*(1-u)-(.14 if 1-abs(2*v-1) < .03 or u > .965 else 0)), False, back=.006)
    for k in range(start, len(m.points)):
        x, y, z = m.points[k]
        a = x/.235
        u, w = a*.235/.040, (y-.70)/.030
        row = round(w)
        d = sqrt(((u-.5*(row % 2)-round(u-.5*(row % 2)))*.040)**2+((w-row)*.030)**2)
        m.trim[k] = max(0, min(1, .5+80*(.0082-d)))
    total = 0
    for f in m.faces[first:first+44*90*2]:
        a, b, c = (m.points[i] for i in f)
        u_, v_ = sub(b, a), sub(c, a)
        total += u_[0]*v_[1]-u_[1]*v_[0]
    if total < 0:
        # The first layer is the one in front, so it has to face there.
        m.faces[first:] = [f[::-1] for f in m.faces[first:]]


def bandana_knot(m):
    """The knot at the back of the neck."""
    knot = (0, .750, .222)
    ball(m, knot, (.026, .022, .018), WHITE, 18)
    for s in (-1, 1):
        tail = [(add(knot, (s*(.006+.058*t), -.006-.062*t, .006+.018*t)), .020*(.5+.7*t), .80+.22*t) for t in (0, .2, .45, .7, .92, 1)]
        m.sweep(tail, WHITE, 14, X, deform=lambda p, a, i, c, tail=tail: (add(tail[i][0], squash(sub(p, tail[i][0]), Z, .25)), c))


def garland_spot(a, drop=.105):
    """A garland lies on the shoulders and hangs lower in front."""
    front = max(0, sin(a))
    y = .752-drop*(.5+.5*sin(a))**2.1-.008*max(0, -sin(a))
    r = blend(NECK, y)[0]+.006
    return (r*cos(a), y, -r*sin(a)*.94), unit((cos(a), .75-.45*front, -sin(a)))


def flower_garland():
    for back in (False, True):
        garland_half(back)


def garland_half(back):
    m, green = Model(), Model()
    count = 26
    for k in range(count):
        a = tau*k/count
        if (sin(a) < -.12) != back:
            continue
        p, out = garland_spot(a)
        size = (.040, .033)[k % 2]
        if k % 4 == 3:
            petals(green, add(p, mul(out, .010)), out, size, 9, CREAM, "eeb13c", wide=.42, cup=.12, start=k, rows=5, columns=4, eye_r=.34, outward=True)
        else:
            petals(m, add(p, mul(out, .008)), out, size, 6, WHITE, None, wide=.62, cup=.24, start=k*.7, notch=.12, rows=6, columns=5, deep=paint(WHITE, .90), outward=True)
            petals(m, add(p, mul(out, .012)), out, size*.6, 5, WHITE, None, wide=.62, cup=.5, start=k*.7+.5, rows=5, columns=4, deep=paint(WHITE, .86), outward=True)
            ball(green, add(p, mul(out, .016)), (size*.18,)*3, "eeb13c", 10)
        run = unit(sub(garland_spot(a+.05)[0], garland_spot(a-.05)[0]))
        for s in (-1, 1):
            side = (Y[0]*s, s, 0)
            blade(green, p, add(p, mul(side, .034), mul(run, .022*s), mul(out, .006)), .022, ("6f8f4e", "86a45c")[k % 2], up=out, curl=.08, fold=.2, veins=3, rows=6, columns=4)
    for g, name in ((m, "garland_petals"), (green, "garland_green")):
        g.regions = {}
        g.save("clothes/"+name+("_nape" if back else ""))


def acorn_necklace():
    for back in (False, True):
        m = Model()
        m.sweep([(add(garland_spot(a, .150)[0], mul(garland_spot(a, .150)[1], .012*(1-max(0, sin(a))**4)+.001)), .0062, .9+.1*(k % 2)) for k, a in enumerate(arc(back, 40 if back else 64))], "7a5238", 8, Y)
        m.save("clothes/necklace_cord"+("_nape" if back else ""))
    m = Model()
    for k, a in enumerate((pi/2, pi/2-.32, pi/2+.32, pi/2-.62, pi/2+.62, pi/2-.92, pi/2+.92)):
        p, out = garland_spot(a, .150)
        p = add(p, mul(out, .010))
        if k in (0, 3, 4):
            size = 1.8 if k == 0 else 1.35
            down = lambda d: add(p, (0, -d*size, 0), mul(out, .004))
            m.sweep([(down(-.004), .0035*size, .8), (down(.006), .0055*size, .85), (down(.008), .017*size, .85), (down(.018), .0205*size, 1), (down(.024), .0195*size, .8)], "7d5a3a", 22, X)
            m.sweep([(down(.022), .0165*size, .8), (down(.032), .0175*size, .98), (down(.045), .0145*size, 1.03), (down(.054), .0075*size, 1.05), (down(.060), .001, 1.05)], "c98f4e", 22, X, soften=True)
        elif k in (1, 2):
            for s in (-1, 1):
                blade(m, p, add(p, (s*.026, -.060, -.006)), .024, ("cf7a3c", "dfa244")[(k+s) % 2], up=out, curl=.08, fold=.2, veins=4, teeth=.2, rows=10, columns=6)
        else:
            ball(m, add(p, (0, -.008, 0)), (.0165,)*3, "b8432f", 16)
    m.regions = {}
    m.save("clothes/necklace_acorns")


def tops():
    cardigan()
    hoodie()
    puffy_jacket()
    waistcoat()
    flower_blouse()
    sundress()


def below():
    pleated_skirt()
    petal_skirt()
    pajama_pants()
    corduroy_pants()
    flared_jeans()


def shoes():
    bunny_slippers()
    mary_janes()
    hiking_boots()
    winter_boots()


def neck():
    scarf()
    bow_tie()
    bandana()
    flower_garland()
    acorn_necklace()


if __name__ == "__main__":
    tops()
    below()
    shoes()
    neck()
