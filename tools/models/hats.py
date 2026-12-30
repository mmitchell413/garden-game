"""Build the hats in data/clothes.json, except the first four, which gnome.py makes.
Run with Python 3.10+, then finish.py with -- clothes.

A hat is modeled in the frame of the head. Its band sits at about y .17 with a radius of .25,
higher over the brow, and has to cover the top of the hair. What takes the dye is painted white.
A hat that leaves the crown of the head open needs "open" in its entry, which adds hair there.
"""
from math import atan2, cos, exp, pi, sin, sqrt, tau

from clothing import WHITE, Garment
from kit.core import GOLDEN, O, X, Y, Z, Model, add, cross, finer, mix, mul, paint, smooth, sub, unit
from kit.palette import CREAM
from kit.place import bend
from kit.plants import blade, petals
from kit.shapes import ball, hoop, sheet

N = 96
STRAWS = ("e2bd72", "d3a758", "edcf8d")


def tilt(t, z):
    """How much higher the band sits here: over the brow it leaves the eyes free."""
    return .032*max(0, sin(t))**2-.035*z


def turned(m, rows, form=None, trim=None, n=N, sit=True, steps=0):
    """A hat on the lathe. Rows are (height, radius, shade). form(t, row, y, r) gives
    (share more radius, more height, share more light). trim(t, row, y) marks the trim."""
    if steps:
        rows = finer(rows, steps)
    top = max(y for y, _, _ in rows)
    rings = []
    for i, (y, r, shade) in enumerate(rows):
        spots, marks = [], []
        for j in range(n):
            t = tau*j/n
            wide, high, light = form(t, i, y, r) if form else (0, 0, 0)
            q = r*(1+wide)
            x, z = q*cos(t), -q*sin(t)
            settle = max(0, 1-max(0, y-.2)/max(.01, top-.2)) if sit else 0
            spots.append(((x, y+high+tilt(t, z)*settle, z), paint(WHITE, max(.2, min(1.12, shade+light)))))
            marks.append(trim(t, i, y) if trim else 0)
        rings.append(m.ring(spots, lambda j: marks[j]))
    m.loft(rings)
    return rings


def lean(m, x=0.0, z=0.0, start=.2, power=2):
    """Lets the top of the hat slump to a side."""
    top = max(p[1] for p in m.points)
    for k, (a, y, b) in enumerate(m.points):
        h = max(0, (y-start)/(top-start))**power
        m.points[k] = (a+x*h, y, b+z*h)


def recolor(m, first, color):
    for k in range(first, len(m.points)):
        m.colors[k] = tuple(min(1, a*b) for a, b in zip(m.colors[k], paint(color)))


def straw_hat():
    # Braid laid round and round, from the edge of the brim to the crown.
    m = Garment()
    brim = [(.198, .205, .6), (.192, .25, .72), (.183, .31, .8), (.174, .37, .84), (.170, .405, .86), (.172, .418, .95), (.180, .420, 1.04),
            (.187, .412, 1.05)]
    lanes = 9
    for k in range(lanes*4):
        u = (k+1)/(lanes*4)
        ridge = sin(pi*((k+1) % 4)/4)
        brim.append((.187+.020*u+.0055*ridge, .412-.166*u, .84+.2*ridge))
    crown = [(.215, .240), (.235, .238), (.27, .233), (.31, .224), (.35, .208), (.382, .183), (.402, .145), (.412, .10), (.416, .05), (.417, .006)]
    wall = []
    for a, b in zip(crown, crown[1:]):
        for k in range(4):
            t = k/4
            ridge = sin(pi*k/4)
            wall.append((a[0]+(b[0]-a[0])*t+.004*ridge*(a[0]-.2)/.2, a[1]+(b[1]-a[1])*t+.0045*ridge, .84+.2*ridge))
    rows = brim+wall+[(crown[-1][0], crown[-1][1], 1)]

    def woven(t, i, y, r):
        # The brim dips and rises a little, more at the edge.
        edge = max(0, (r-.25)/.17)
        # Plaits lean one way in one lane and the other way in the next.
        lane = i//4
        plait = sin(int(r*170)*t+(.9 if lane % 2 else -.9)*i) if r > .02 else 0
        return .002*plait, edge*(.020*sin(2*t+.7)+.010*sin(3*t-1)-.012), .05*plait*min(1, r/.1)
    # A whole number of plaits in each row keeps the seam closed.
    turned(m, rows, woven)
    for k in range(len(m.points)):
        x, y, z = m.points[k]
        warm = .5+.5*sin(13*x+9*z+31*y)
        c = mix(paint(STRAWS[0]), paint(STRAWS[1 if warm > .5 else 2]), abs(warm-.5)*1.2)
        m.colors[k] = tuple(min(1, a*b*1.02) for a, b in zip(m.colors[k], c))
    m.save("clothes/hat_straw")

    m = Garment()

    def pleat(t, i, y, r):
        fold = sin(4*t+60*y)+.6*sin(7*t-90*y)
        return .007*fold, .003*sin(3*t), .035*fold
    turned(m, [(.222, .232, .5), (.219, .243, .72), (.221, .2475, .92), (.232, .2485, 1), (.246, .2475, .95), (.258, .2465, 1.02), (.27, .243, 1),
               (.274, .238, .8), (.271, .228, .5)], pleat)
    # A bow over the left brow, with two tails on the brim.
    knot = (-.150, .270, -.202)
    out = unit((-.60, .1, -.80))
    along = unit((.80, 0, -.60))
    first = len(m.points)
    for s in (-1, 1):
        def loop(u, v, s=s):
            a = tau*v
            fat = sin(pi*min(1, u*.93+.05))**.7
            return add(knot, mul(along, s*(.006+.098*u)), mul(Y, .028*sin(a)*(.35+.9*fat*u**.4)+.022*u*u), mul(out, .016+.017*cos(a)*fat+.012*u))
        outward(m, first_faces(m, lambda: sheet(m, 12, 22, loop, lambda u, v: paint(WHITE, .74+.3*u**.5+.06*cos(3*tau*v)))))
        tail = [(add(knot, mul(along, s*(.012+.05*t)), mul(Y, -.012-.052*t+.004*sin(5*t+s)), mul(out, .014+.052*t)), .021*(.55+.6*t), .8+.26*t) for t in (0, .2, .45, .7, .92, 1)]
        m.sweep(tail, WHITE, 14, Y, deform=lambda p, a, i, c, tail=tail: (add(tail[i][0], squash(sub(p, tail[i][0]), unit(add(out, mul(Y, .8))), .22)), c))
    ball(m, add(knot, mul(out, .02)), (.019, .021, .019), WHITE, 16)
    m.save("clothes/hat_straw_ribbon")

    m = Model()
    petals(m, add(knot, mul(out, .036)), out, .036, 9, CREAM, "eeb13c", wide=.42, cup=.12, rows=8, columns=6, eye_r=.34, outward=True)
    m.regions = {}
    m.save("clothes/hat_straw_daisy")


def squash(v, way, share):
    """Flattens a point towards the plane square to "way"."""
    d = sum(a*b for a, b in zip(v, way))
    return add(v, mul(way, d*(share-1)))


def first_faces(m, build):
    first = len(m.faces)
    build()
    return first


def outward(m, first):
    """Turns the faces since "first" to the outside of the shape they enclose."""
    ids = {k for f in m.faces[first:] for k in f}
    heart = mul(add(*(m.points[k] for k in ids)), 1/len(ids))
    total = 0
    for f in m.faces[first:]:
        a, b, c = (m.points[k] for k in f)
        u, v = sub(b, a), sub(c, a)
        n = (u[1]*v[2]-u[2]*v[1], u[2]*v[0]-u[0]*v[2], u[0]*v[1]-u[1]*v[0])
        total += sum(p*q for p, q in zip(n, sub(mul(add(a, b, c), 1/3), heart)))
    if total < 0:
        m.faces[first:] = [f[::-1] for f in m.faces[first:]]


def flat_cap():
    """Eight panels of tweed that slump over a short peak."""
    m = Garment()

    def cloth(t, i, y, r):
        # Seams between the panels, and more cloth in front and at the sides.
        seam = exp(-((((t/tau*8+.5) % 1)-.5)/.07)**2)
        body = smooth(.2, .235, y)
        front = max(0, sin(t))
        check = (.5+.5*sin(24*t))*(.5+.5*sin(y*260)) if y < .33 else .5+.5*sin(24*t)*min(1, r/.12)
        return (.075*front*body-.018*seam*body+.012*sin(5*t+1)*body, -.045*front*body*smooth(.05, .24, r)-.006*seam*body, -.13*seam*body-.19*check*body)

    def lines(t, i, y):
        # One pale thread down the middle of every panel.
        near = abs(((t/tau*8+1) % 1)-.5)
        return max(0, .9-near*17)*smooth(.222, .262, y)
    turned(m, [(.168, .212, .5), (.165, .236, .7), (.170, .247, .9), (.188, .2495, 1), (.206, .249, .95), (.213, .246, .74), (.216, .252, .82), (.226, .272, .98), (.246, .292, 1.02),
               (.268, .294, 1.03), (.288, .280, 1.03), (.303, .250, 1.04), (.314, .205, 1.05), (.321, .15, 1.05), (.325, .09, 1.05), (.327, .035, 1.04), (.327, .006, 1)], cloth, lines)
    lean(m, .012, -.02, .21, 1)
    ball(m, (.012, .331, -.02), (.021, .012, .021), WHITE, 18)
    # The peak: a stiff crescent below the front of the cloth.
    first = len(m.faces)

    def peak(u, v):
        a = pi*(.5+(u-.5)*.86)
        edge = sin(pi*min(1, max(0, u)))**.62
        b = tau*v
        reach = .150*edge+.001
        s = .5+.5*cos(b)
        r = .236+reach*s
        return (r*cos(a), .207-.046*s*edge-.018*(1-edge)+.0105*sin(b)*min(1, edge*2)*(1-.3*s), -r*sin(a)*1.02-.004)
    sheet(m, 40, 20, peak, lambda u, v: paint(WHITE, .80+.18*sin(tau*v)+(.05 if abs(cos(tau*v)-.55) < .2 else 0)))
    outward(m, first)
    m.save_trimmed("hat_flat")


def bobble_hat():
    m = Garment()
    ribs = 36

    def knit(t, i, y, r):
        rib = cos(ribs*t)
        if y < .249:
            return .020*rib, 0, .10*rib
        soft = min(1, r/.12)
        # Rows of stitches show as little steps.
        stitch = cos(2*ribs*t)*soft*.5+sin(y*330)*.5
        return .006*stitch+.008*sin(4*t+20*y)*smooth(.3, .4, y)*soft, 0, .055*stitch

    def pattern(t, i, y):
        if y < .249:
            return 1.0
        # A zigzag between two bands.
        wave = abs(((t/tau*12) % 1)-.5)*2
        if .283 < y < .345:
            return .5+1.3*(.30-abs((y-.314)/.026-(wave*2-1)*.8))
        return .5+70*(.0052-min(abs(y-.274), abs(y-.354)))
    rows = [(.155, .205, .5), (.150, .232, .72), (.153, .25, .92), (.168, .258, 1), (.20, .2595, 1), (.232, .257, 1.02), (.246, .250, .96), (.250, .238, .66), (.256, .237, .82)]
    height = .26
    while height < .372:
        rows.append((height, .239-.36*max(0, height-.27)**1.35, 1))
        height += .0052
    rows += [(.385, .206, 1), (.41, .186, 1), (.432, .160, 1), (.452, .128, .98), (.466, .092, .94), (.474, .055, .84), (.476, .012, .7)]
    turned(m, rows, knit, pattern, n=144)
    m.save_trimmed("hat_bobble")

    m = Garment()
    # A pompom of many short ends of yarn.
    heart = (0, .515, 0)
    n = 420
    first = len(m.points)
    ball(m, heart, (.062, .058, .062), WHITE, 20)
    for k in range(len(m.points)):
        m.colors[k] = paint(WHITE, .66)
    for i in range(n):
        h = 1-2*(i+.5)/n
        a = i*GOLDEN
        way = (sqrt(1-h*h)*cos(a), h*.96, sqrt(1-h*h)*sin(a))
        long = .080+.010*sin(i*7.3)
        root = add(heart, mul(way, .05))
        tip = add(heart, mul(way, long), mul((cos(i*3.1), sin(i*1.7), cos(i*2.3)), .006))
        m.sweep([(root, .0085, .62), (mix(root, tip, .55), .0085, .88), (tip, .0030, 1.06+.05*sin(i))], WHITE, 5, X if abs(way[0]) < .8 else Y)
    m.trim = {k: 1.0 for k in range(first, len(m.points))}
    m.save("clothes/hat_bobble_tuft", uv=[(0, 0)]*len(m.points), uv2=[(1, 0)]*len(m.points))


def beret():
    m = Garment()

    def wool(t, i, y, r):
        body = smooth(.195, .23, y)
        side = max(0, cos(t-.45))
        ripple = .012*sin(6*t+1.3)*smooth(.33, .24, y)+.008*sin(9*t-.7)*smooth(.3, .22, y)
        return (.13*side+ripple)*body, (-.055*side+.030*max(0, -cos(t-.45)))*body*smooth(.02, .22, r), ripple*3*body
    turned(m, [(.166, .212, .5), (.163, .236, .7), (.167, .2455, .92), (.180, .2475, 1.02), (.194, .246, .9), (.199, .243, .7), (.203, .250, .78), (.213, .286, .90), (.231, .315, .98), (.252, .323, 1.02),
               (.274, .312, 1.04), (.294, .283, 1.05), (.309, .240, 1.05), (.319, .185, 1.05), (.325, .125, 1.05), (.328, .065, 1.04), (.329, .02, 1.02), (.329, .006, 1)], wool)
    # The little stalk on top.
    m.sweep([((0, .322, 0), .014, .82), ((.001, .336, 0), .0105, .95), ((.005, .352, .001), .0095, 1.02), ((.012, .366, .002), .010, 1.06), ((.017, .373, .002), .006, 1.06)], WHITE, 14, Z)
    m.save("clothes/hat_beret")


def acorn_cap():
    m = Garment()
    rows = [(.150, .215, .42), (.140, .238, .55), (.141, .262, .74), (.152, .278, .92), (.168, .282, 1)]
    scales, turns = 6, 13
    # Rows of scales that overlap like tiles, each lifted at its lower tip.
    steps = 14
    for k in range(scales*steps):
        u = (k+1)/(scales*steps)
        a = u*pi/2*.985
        rows.append((.168+.225*sin(a), .282*cos(a)**.82, 1))

    def scaled(t, i, y, r):
        k = i-5
        if k < 0:
            return .01*cos(turns*t)*(i/5), 0, .05*cos(turns*t)
        row, share = k//steps, (k % steps)/steps
        a = (t*turns/tau+.5*(row % 2)) % 1-.5
        # The lower edge is rounded: near its corners the scale below shows.
        tip = share-.62*(1-sqrt(max(0, 1-(2*a)**2)))
        up = max(0, tip)
        size = min(1, r/.12)
        ridge = exp(-(a/.09)**2)
        high = (.072*(1-up)**1.5+.012*ridge if tip > 0 else -.006)*size
        return high, 0, (.10*(1-up)-.02 if tip > 0 else -.30)*size-.13*up*size
    turned(m, rows, scaled, n=208)
    # The stalk, thick at its foot and cut off at a slant.
    m.sweep([((0, .372, 0), .052, .7), ((0, .395, 0), .036, .84), ((.002, .420, .002), .027, .95), ((.010, .452, .006), .0235, 1), ((.026, .484, .012), .0235, 1.03),
             ((.046, .510, .018), .026, 1.06), ((.053, .517, .020), .021, 1.1)], WHITE, 18, Z,
            deform=lambda p, a, i, c: (p, mul(c, 1+.07*cos(6*a+i*.4))), soften=True)
    m.save("clothes/hat_acorn")


def settled(p, at, out, round_=.40):
    """Bends the rim of a flat wart down onto the curve of the cap."""
    v = sub(p, at)
    up = sum(a*b for a, b in zip(v, out))
    flat = sum(a*a for a in v)-up*up
    return sub(p, mul(out, flat/(2*round_)))


def mushroom_cap():
    m = Garment()

    def cap(t, i, y, r):
        edge = smooth(.24, .37, r)
        return .014*sin(5*t+.8)*edge+.008*sin(8*t)*edge, .010*sin(4*t+2)*edge, 0
    outline = [(.156, .345, .55), (.140, .362, .72), (.136, .378, .88), (.145, .389, .97), (.166, .392, 1), (.20, .384, 1.02), (.245, .362, 1.03), (.292, .325, 1.04), (.335, .273, 1.05),
               (.367, .211, 1.05), (.388, .143, 1.05), (.399, .073, 1.05), (.401, .006, 1.05)]
    turned(m, outline, cap, steps=2)
    m.save("clothes/hat_mushroom")

    m = Garment()
    # Gills under the cap, and the soft ring that holds it on.
    gills = 60

    def fold(t, i, y, r):
        k = cos(gills*t)
        return 0, .007*k*smooth(.24, .27, r)*smooth(.372, .35, r), .11*k*smooth(.24, .27, r)
    turned(m, [(.218, .205, .5), (.166, .206, .62), (.158, .222, .84), (.158, .240, .98), (.170, .250, 1), (.190, .252, .9), (.200, .258, .68), (.193, .285, .74), (.180, .32, .82), (.163, .352, .9),
               (.158, .362, .95), (.17, .366, .8), (.21, .30, .5)], fold, n=180)
    recolor(m, 0, "f4e3c1")
    # Soft warts, fewer and larger towards the top.
    for k, (a, h, size) in enumerate([(1.35, .30, .046), (2.25, .20, .034), (.55, .205, .036), (3.05, .29, .043), (-.15, .30, .040), (4.0, .21, .036), (5.0, .30, .048), (5.75, .20, .033),
                                      (1.75, .375, .040), (3.75, .372, .038), (5.6, .378, .036), (1.45, .212, .029), (2.72, .214, .026), (.08, .212, .027), (4.55, .212, .030), (.75, .362, .030)]):
        i = next(j for j in range(5, len(outline)) if outline[j][0] >= h)
        (y0, r0, _), (y1, r1, _) = outline[i-1:i+1]
        s = (h-y0)/(y1-y0)
        r = r0+(r1-r0)*s
        edge = smooth(.24, .37, r)
        r *= 1+.014*sin(5*a+.8)*edge+.008*sin(8*a)*edge
        out = unit((cos(a)*(y1-y0), r0-r1, -sin(a)*(y1-y0)))
        settle = tilt(a, -r*sin(a))*max(0, 1-(h-.2)/.201)
        at = add((r*cos(a), h+settle+.010*sin(4*a+2)*smooth(.24, .37, r), -r*sin(a)), mul(out, -.004))
        first = len(m.points)
        m.profile(at, [(0, size*1.02, .82), (size*.13, size, .95), (size*.24, size*.88, 1.03), (size*.33, size*.64, 1.06), (size*.375, size*.4, 1.07), (size*.40, size*.18, 1.07), (size*.405, size*.05, 1.07)], WHITE, 26, out,
                  ref=X if abs(out[0]) < .8 else Z, caps=True,
                  deform=lambda p, b, j, c, at=at, k=k, out=out: (settled(add(at, mul(sub(p, at), 1+.05*sin(2*b+k)+.035*sin(3*b+2*k))), at, out), c))
        recolor(m, first, "f7ead0")
    m.save("clothes/hat_mushroom_spots")


def flower_wreath():
    """A garland on open hair: a ring of willow and leaves, and the flowers, which take the dye."""
    def spot(a, lift=0.0, out=0.0):
        r = .222+out
        z = -r*sin(a)
        return (r*cos(a), .222+tilt(a, z)+lift, z)
    m = Model()
    for strand in range(3):
        path = []
        for i in range(96):
            a = tau*i/96
            b = 11*a+strand*tau/3
            path.append((spot(a, .011*sin(b), .011*cos(b)), .0085, .88+.16*cos(b)))
        hoop(m, path, ("8a6a42", "77905a", "9a7a4c")[strand], 7)
    flowers = []
    # The largest over the left brow, smaller ones away from it.
    for k in range(17):
        a = 1.95+tau*k/17
        away = min(k, 17-k)/8.5
        size = (.060, .048, .040, .050, .036, .044)[k % 6]*(1.12-.22*away)
        flowers.append((a, size, k))
    for k in range(46):
        a = tau*k/46+.03*sin(k*5)
        up = (-1)**k
        root = spot(a, .006*up, .008)
        way = 1 if k % 4 < 2 else -1
        out = (cos(a), 0, -sin(a))
        run = (-sin(a)*way, 0, -cos(a)*way)
        tip = add(root, mul(run, .046), mul(out, .022), mul(Y, .030*up))
        if any(sum((p-q)**2 for p, q in zip(tip, spot(b, .006, .025))) < (.85*size)**2 for b, size, _ in flowers):
            # It would grow through the flower.
            continue
        blade(m, root, tip, .017, ("6f8f4e", "86a45c", "5c7f4a")[k % 3], up=unit(add(out, mul(Y, .5*up))), curl=.1, fold=.2, veins=3, rows=5, columns=4)
    m.regions = {}
    for a, size, k in flowers:
        if k % 3 == 1:
            # Little daisies that stay cream between the dyed ones.
            at = spot(a, .006, .020)
            petals(m, at, unit((cos(a), .35, -sin(a))), size*.82, 9, CREAM, "eeb13c", wide=.42, cup=.12, start=k, rows=5, columns=4, eye_r=.34, outward=True)
        else:
            facing = unit((cos(a), .4, -sin(a)))
            at = add(spot(a, .006, .020), mul(facing, size*.17))
            for j in range(9):
                r = .018*sqrt(j/9)*size/.05
                b = j*GOLDEN
                side = unit((sin(a), 0, cos(a)))
                over = unit((-cos(a)*.4, 1, sin(a)*.4))
                ball(m, add(at, mul(side, r*cos(b)), mul(over, r*sin(b))), (.0052*size/.05,)*3, ("eeb13c", "f3c659")[j % 2], 0)
    # Buds and berries between them.
    for k in range(17):
        a = 1.95+tau*(k+.5)/17
        ball(m, spot(a, .020*(-1)**k, .022), (.0095,)*3, ("d9a04a", "f0dfb8")[k % 2], 10)
    m.regions = {}
    m.save("clothes/hat_wreath")

    m = Model()
    for a, size, k in flowers:
        if k % 3 == 1:
            continue
        at, facing = spot(a, .006, .020), unit((cos(a), .4, -sin(a)))
        petals(m, at, facing, size, 6, paint(WHITE, 1), None, wide=.62, cup=.24, start=k*.7, notch=.12, rows=7, columns=5, deep=paint(WHITE, .9), outward=True)
        petals(m, add(at, mul(facing, size*.10)), facing, size*.62, 5, paint(WHITE, 1), None, wide=.62, cup=.5, start=k*.7+.5, notch=.1, rows=5, columns=5, deep=paint(WHITE, .88), outward=True)
    m.regions = {}
    m.save("clothes/hat_wreath_petals")


def bucket_hat():
    m = Garment()

    def canvas(t, i, y, r):
        brim = smooth(.25, .36, r)
        # Rows of stitching run around the brim.
        sewn = max(0, sin(r*330))**3*smooth(.262, .275, r)
        seam = exp(-((((t/tau*4+.125) % 1)-.5)/.012)**2)*smooth(.24, .26, y)
        return .010*sin(3*t+1)*brim, .018*sin(2*t+.4)*brim+.008*sin(5*t)*brim, -.12*sewn-.16*seam
    rows = [(.206, .206, .5), (.200, .232, .62), (.182, .268, .74), (.158, .304, .8), (.136, .334, .84), (.130, .344, .95), (.133, .350, 1.04), (.141, .350, 1.06)]
    for k in range(20):
        u = (k+1)/20
        rows.append((.141+.074*u, .350-.103*u, 1.02))
    rows += [(.219, .2445, .8), (.226, .2435, .92), (.231, .2455, 1), (.262, .2415, 1), (.266, .2385, .84), (.272, .2375, .96), (.30, .2305, 1), (.33, .222, 1), (.352, .2145, 1.02), (.362, .208, 1.06), (.367, .196, 1.05), (.366, .186, .84), (.369, .172, .98), (.374, .12, 1.03), (.377, .06, 1.04), (.378, .006, 1.04)]
    turned(m, rows, canvas, lambda t, i, y: .5+90*(.0165-abs(y-.2465)) if i >= 28 else 0.0, n=120)
    # Two brass-rimmed air holes on each side.
    m.save_trimmed("hat_bucket")
    m = Model()
    for s in (-1, 1):
        for k in (-.13, .13):
            out = unit((s*cos(k), .24, sin(k)))
            at = (s*.2245*cos(k), .318, .2245*sin(k))
            m.profile(at, [(-.004, .012, .8), (.004, .0125, 1), (.006, .0095, 1.12), (.004, .0068, .8), (.001, .0055, .3), (.0005, .001, .25)], "c99a52", 18, out, ref=Y)
    m.save("clothes/hat_bucket_eyelets")


def crown(low=.155):
    """The lower edge of a close cap, turned in below the hair."""
    return [(low, .205, .5), (low-.005, .232, .72), (low-.002, .25, .92), (low+.013, .258, 1), (low+.045, .2595, 1)]


def star_at(u, v, size, turn=0.0):
    """Above a half inside a five-pointed star around (0, 0)."""
    a = (5*(atan2(u, v)+turn)/tau) % 1
    edge = size*(1-1.05*min(a, 1-a))
    return .5+(edge-sqrt(u*u+v*v))/size*1.6


def strawberry_hat():
    """A ripe strawberry with its leaves on."""
    m = Garment()
    rows = crown()+[(.24, .274, 1), (.285, .281, 1), (.33, .272, 1.02), (.37, .246, 1.03), (.402, .204, 1.04), (.424, .150, 1.04), (.436, .090, 1), (.438, .040, .96), (.437, .006, .95)]
    seeds = []
    for i in range(74):
        h = .205+.215*((i+.5)/74)**.85
        a = i*GOLDEN
        k = next(j for j in range(1, len(rows)) if rows[j][0] >= h)
        (y0, r0, _), (y1, r1, _) = rows[k-1:k+1]
        seeds.append((a, h, r0+(r1-r0)*(h-y0)/max(1e-6, y1-y0), unit((cos(a)*(y1-y0), r0-r1, -sin(a)*(y1-y0)))))

    def dimpled(t, i, y, r):
        # The flesh swells between the seeds.
        near = min((((t-a+pi) % tau-pi)*max(.05, r))**2+(y-h)**2 for a, h, _, _ in seeds)
        return -.030*exp(-near/.00016)*(y > .19), 0, -.17*exp(-near/.00022)*(y > .19)
    turned(m, rows, dimpled, n=150, steps=3)
    m.save("clothes/hat_strawberry")

    m = Model()
    for a, h, r, out in seeds:
        settle = tilt(a, -r*sin(a))*max(0, 1-max(0, h-.2)/.238)
        at = add((r*cos(a), h+settle, -r*sin(a)), mul(out, -.0045))
        along = unit(sub(Y, mul(out, out[1])))
        m.sweep([(add(at, mul(along, -.010)), .0015, .9), (add(at, mul(along, -.003)), .0062, 1), (add(at, mul(along, .005)), .0045, 1), (add(at, mul(along, .011)), .0010, 1)], "f0cf83", 8, X if abs(out[0]) < .8 else Z)
    # A ruff of leaves that arch out and droop over the top.
    for k in range(9):
        a = tau*k/9+.15*sin(3*k)
        long = .205+.022*sin(5*k)
        out = (cos(a), 0, -sin(a))
        root = add((0, .436, 0), mul(out, .012))
        tip = add((0, .372, 0), mul(out, long))
        blade(m, root, tip, .062, ("6f9450", "7fa35a", "628646")[k % 3], up=unit(add(Y, mul(out, .35))), curl=.30, fold=.2, veins=5, rows=10, columns=6)
    m.sweep([((0, .430, 0), .026, .8), ((0, .448, 0), .0165, .92), ((.003, .475, .001), .0135, 1), ((.012, .503, .004), .0135, 1.03), ((.026, .526, .006), .0165, 1.05), ((.029, .530, .006), .012, 1.05)], "7d9a55", 16, Z, soften=True)
    m.regions = {}
    m.save("clothes/hat_strawberry_leaves")


def bellflower_hat():
    """A bluebell worn upside down."""
    m = Garment()
    rows = [(.196, .205, .5), (.186, .236, .62), (.178, .270, .72), (.176, .305, .80), (.182, .338, .86), (.192, .360, .92), (.203, .371, 1.02), (.210, .366, 1.06), (.206, .345, 1.04), (.202, .310, 1.02), (.206, .278, 1), (.222, .258, 1), (.25, .251, 1),
            (.29, .243, 1), (.33, .230, 1.01), (.37, .209, 1.02), (.405, .180, 1.02), (.435, .143, 1.01), (.458, .102, 1), (.472, .058, .97), (.476, .006, .95)]

    def petal_(t, i, y, r):
        # Six petals grown together, whose tips curl up around the brim.
        k = cos(6*(t-pi/2))
        edge = smooth(.27, .37, r)
        rib = exp(-((((6*(t-pi/2)/tau+.5) % 1)-.5)/.05)**2)
        seam = exp(-((((6*(t-pi/2)/tau) % 1)-.5)/.06)**2)
        body = min(1, r/.12)
        return (.105*k*edge+(.012*rib-.030*seam)*body, (.040*(.5+.5*k)**1.5-.012)*edge, (.05*rib-.13*seam)*body)
    turned(m, rows, petal_, n=144, steps=2)
    m.save("clothes/hat_bellflower")
    m = Model()
    for k in range(6):
        a = tau*(k+.5)/6
        out = (cos(a), 0, -sin(a))
        blade(m, add((0, .478, 0), mul(out, .01)), add((0, .400, 0), mul(out, .197)), .030, ("7b9a55", "6d8d4b")[k % 2], up=unit(add(Y, mul(out, .9))), curl=.14, fold=.2, veins=3, rows=10, columns=5)
    m.sweep([((0, .470, 0), .040, .8), ((0, .490, 0), .023, .92), ((.004, .520, .002), .0155, 1), ((.022, .556, .006), .014, 1.02), ((.056, .580, .012), .014, 1.04), ((.090, .578, .016), .0155, 1.05), ((.098, .574, .016), .011, 1.05)], "7b9a55", 16, Z, soften=True)
    m.regions = {}
    m.save("clothes/hat_bellflower_stalk")


def pumpkin_hat():
    m = Garment()

    def ribbed(t, i, y, r):
        k = abs(cos(5*t+.3))
        soft = min(1, r/.14)*smooth(.158, .21, y)
        return (.085*k**.7-.045)*soft, 0, (.13*k**.6-.11)*min(1, r/.10)*smooth(.15, .20, y)+.02*sin(23*t+40*y)*soft
    turned(m, crown()+[(.235, .284, 1), (.275, .302, 1), (.315, .300, 1.01), (.350, .278, 1.03), (.377, .238, 1.04), (.394, .186, 1.02), (.398, .130, .97), (.390, .080, .88), (.380, .040, .78), (.376, .006, .7)], ribbed, n=160, steps=2)
    m.save("clothes/hat_pumpkin")
    m = Model()
    # A ridged stalk, a leaf and a tendril.
    m.sweep([((0, .372, 0), .066, .72), ((0, .392, 0), .043, .86), ((.002, .418, .001), .030, .96), ((.010, .450, .004), .0255, 1), ((.028, .482, .008), .026, 1.03), ((.050, .505, .010), .030, 1.06), ((.056, .510, .010), .024, 1.10)], "8a9356", 30, Z, soften=True,
            deform=lambda p, a, i, c: (p, mul(c, 1+.16*cos(6*a+i*.25))))
    blade(m, (-.02, .392, -.030), (-.175, .392, -.165), .058, "76964f", up=unit((-.3, 1, -.3)), curl=.18, fold=.18, veins=5, teeth=.18, rows=14, columns=8)
    curl = []
    for k in range(44):
        t = k/43
        a = 5.2*pi*t
        r = .030*(1-.45*t)
        curl.append(((.030+.115*t+r*cos(a)*.35, .400-.015*t+r*sin(a), -.030-.110*t+r*cos(a)*.8), .0050-.0026*t, .95))
    m.sweep(curl, "8aa65c", 8, Y)
    m.regions = {}
    m.save("clothes/hat_pumpkin_leaf")


def kerchief():
    """A dotted cloth over the hair, knotted at the back."""
    m = Garment()
    rows = [(.160, .222, .5), (.152, .240, .7), (.152, .252, .92), (.162, .2575, 1.04), (.172, .2565, .90), (.18, .2575, 1), (.21, .256, 1), (.24, .247, 1), (.268, .228, 1.01), (.292, .197, 1.02), (.310, .155, 1.03), (.321, .108, 1.03), (.327, .058, 1.02), (.328, .006, 1.02)]

    def cloth(t, i, y, r):
        back = max(0, -sin(t))
        low = max(0, 1-(y-.15)/.15)
        # Folds run towards the knot.
        pull = sin(9*t)*exp(-((t-1.5*pi)/.7)**2)*smooth(.33, .2, y)
        return .012*pull+.030*back**2*low+.006*sin(5*t+30*y)*min(1, r/.1), -.085*back**2.5*low, .05*pull

    # How far each height is from the brim, along the cloth, so that the dots stay round on top.
    way = [(rows[4][0], 0.0, rows[4][1])]
    for y, r, _ in finer(rows[4:], 6)[1:]:
        way.append((y, way[-1][1]+sqrt((y-way[-1][0])**2+(r-way[-1][2])**2), r))

    def dots(t, i, y):
        if y < .176:
            return 0
        far = next((b[1]+(a[1]-b[1])*(y-b[0])/(a[0]-b[0]) for b, a in zip(way, way[1:]) if a[0] >= y), way[-1][1])
        best = 9
        for row in range(7):
            middle = .030+.047*row
            if middle > way[-1][1]:
                break
            r = next(w[2] for w in way if w[1] >= middle)
            count = max(1, round(tau*r/.076))
            u = ((t/tau*count+.5*(row % 2)+.5) % 1-.5)*tau*r/count
            best = min(best, sqrt(u*u+(far-middle)**2))
        return .5+60*(.0135-best)
    turned(m, finer(rows[:5], 1)+finer(rows[4:], 6)[1:], cloth, dots, n=200)
    # The knot, with two short ends.
    first = len(m.points)
    knot = (0, .086, .268)
    for s in (-1, 1):
        tail = [(add(knot, (s*(.004+.078*t), -.004-.100*t-.02*t*t, .010+.030*t)), .031*(.45+.75*t), .80+.24*t) for t in (0, .2, .45, .7, .92, 1)]
        m.sweep(tail, WHITE, 16, X, deform=lambda p, a, i, c, tail=tail: (add(tail[i][0], squash(sub(p, tail[i][0]), unit((s*.2, .25, 1)), .24)), c))
    ball(m, add(knot, (0, .002, .012)), (.031, .025, .021), WHITE, 18)
    m.save_trimmed("hat_kerchief")


def top_hat():
    m = Garment()

    def felt(t, i, y, r):
        brim = smooth(.27, .36, r)*(1 if y < .26 else 0)
        return .004*sin(5*t+20*y), .030*abs(cos(t))**2.2*brim-.004*brim, .02*sin(7*t+30*y)
    turned(m, [(.200, .205, .5), (.194, .236, .66), (.188, .275, .78), (.186, .320, .85), (.190, .350, .90), (.198, .362, .98), (.207, .362, 1.06), (.210, .352, 1.05), (.204, .320, 1.01), (.203, .284, .98), (.209, .258, .90), (.222, .2475, .92),
               (.26, .241, 1), (.32, .2365, 1), (.38, .238, 1), (.44, .246, 1.02), (.480, .255, 1.04), (.492, .256, 1.07), (.499, .249, 1.08), (.501, .232, 1.04), (.496, .20, 1), (.494, .12, 1), (.495, .006, 1)], felt, n=112, steps=2)
    lean(m, .018, 0, .21, 1)
    m.save("clothes/hat_top")
    m = Garment()

    def silk(t, i, y, r):
        return .003*sin(4*t+50*y), 0, .05*sin(6*t+60*y)
    turned(m, [(.216, .238, .5), (.215, .2510, .78), (.219, .2555, .95), (.240, .2520, 1.03), (.262, .2490, 1), (.272, .2470, .95), (.275, .240, .7), (.272, .230, .5)], silk)
    m.save("clothes/hat_top_band")
    m = Model()
    # A feather and three small flowers tucked into the band.
    root = (.160, .235, -.205)
    out = unit((.62, 0, -.78))
    quill = [root, add(root, (.030, .075, .004)), add(root, (.070, .150, .012)), add(root, (.112, .215, .026)), add(root, (.158, .262, .050))]
    spine = bend(quill, 5)
    m.sweep([(p, .0052-.0036*k/(len(spine)-1), .9) for k, p in enumerate(spine)], "efe3c8", 8, X)
    for k in range(3, len(spine)):
        t = k/(len(spine)-1)
        run = unit(sub(spine[k], spine[k-1]))
        wide = .046*sin(pi*min(1, t*.90+.10))**.7
        side = unit(cross(run, out))
        for s in (-1, 1):
            tip = add(spine[k], mul(side, s*wide), mul(run, .042), mul(out, -.004))
            blade(m, spine[k], tip, .021, ("d8894a", "e9b061", "f0dcb4")[(k//2) % 3], up=out, curl=.05, fold=.1, veins=2, rows=5, columns=3)
    for k, (a, h, size) in enumerate(((.90, .243, .034), (.70, .232, .027), (1.09, .228, .026))):
        p = (.262*cos(a), h, -.262*sin(a))
        petals(m, p, unit((cos(a), .15, -sin(a))), size, 6, ("f3e4c6", "d9705a", "eab14c")[k], ("eeb13c", "eeb13c", "a8622f")[k], wide=.55, cup=.2, start=k, rows=5, columns=4, eye_r=.32, outward=True)
    m.regions = {}
    m.save("clothes/hat_top_feather")


def frog_hat():
    """A soft cap with a frog's face."""
    m = Garment()

    def cloth(t, i, y, r):
        ribbed = cos(40*t)*(1 if y < .205 else 0)
        return .010*ribbed+.006*sin(4*t+18*y)*smooth(.2, .3, y), 0, .06*ribbed
    turned(m, crown()+[(.206, .2570, .82), (.212, .2620, .95), (.25, .2660, 1), (.29, .2580, 1), (.33, .236, 1.02), (.362, .200, 1.03), (.385, .152, 1.04), (.398, .098, 1.04), (.404, .045, 1.03), (.405, .006, 1.03)], cloth, n=120, steps=2)
    for s in (-1, 1):
        # Bulging eyes sit on top, in lids of the same cloth.
        c = (s*.125, .372, -.095)
        ball(m, c, (.070, .072, .066), WHITE, 28)
    m.save("clothes/hat_frog")
    m = Model()
    for s in (-1, 1):
        c = (s*.125, .376, -.095)
        look = unit((s*.10, .10, -1))
        m.profile(add(c, mul(look, .040)), [(-.004, .050, .8), (.010, .0485, .95), (.020, .041, 1.02), (.0265, .029, 1.04), (.0300, .015, 1.05), (.0308, .001, 1.05)], "f7efdc", 28, look)
        m.profile(add(c, mul(look, .0635)), [(-.004, .025, 1), (.0045, .0235, 1), (.0085, .016, 1), (.0102, .001, 1)], "3b3130", 22, look)
        ball(m, add(c, mul(look, .0725), (-.008, .010, 0)), (.0062, .0062, .003), "fffaf0", 10)
        # Rosy cheeks.
        a = pi/2-s*.62
        p = (.262*cos(a), .262, -.262*sin(a))
        m.profile(p, [(-.003, .024, .95), (.003, .022, 1), (.005, .012, 1.02), (.0055, .001, 1.02)], "e59a86", 20, unit((cos(a), .05, -sin(a))))
    # A wide smile, stitched on.
    smile = []
    for k in range(25):
        u = k/12-1
        a = pi/2-u*.40
        y = .262-.028*(1-u*u)
        smile.append(((.2685*cos(a), y+.030, -.2685*sin(a)), .0046, 1))
    m.sweep(smile, "4b5a3a", 10, Y)
    m.regions = {}
    m.save("clothes/hat_frog_face")


def star_hat():
    """A stargazer's hat with a bent tip."""
    m = Garment()
    brim = [(.204, .205, .5), (.198, .238, .64), (.190, .285, .76), (.184, .335, .82), (.184, .375, .88), (.190, .392, .98), (.199, .394, 1.06), (.204, .382, 1.05), (.202, .345, 1.02), (.206, .300, 1), (.216, .264, .92), (.230, .250, .9)]
    cone = [(.230, .250, .9), (.28, .236, 1), (.34, .210, 1), (.40, .178, 1), (.46, .144, 1.01), (.52, .110, 1.01), (.58, .076, 1.02), (.63, .046, 1.03), (.665, .026, 1.04), (.685, .012, 1.05), (.690, .004, 1.05)]
    fine = finer(cone, 5)
    stars = [(1.35, .335, .036), (2.35, .300, .028), (.45, .310, .030), (3.30, .345, .034), (4.25, .300, .030), (5.20, .340, .036), (5.95, .400, .026), (1.95, .425, .030), (4.05, .425, .028), (.75, .455, .025), (2.95, .480, .022), (5.05, .480, .024), (1.35, .530, .020), (3.9, .555, .016)]

    def cloth(t, i, y, r):
        wide = smooth(.27, .39, r)*(1 if y < .23 else 0)
        crease = sin(26*y+2*sin(t))*smooth(.24, .34, y)*min(1, r/.05)
        return .022*crease+.006*sin(5*t)*min(1, r/.1), wide*(.024*sin(2*t+.9)+.012*sin(3*t)), .07*crease

    def sky(t, i, y):
        if i < len(brim):
            return .5+60*(.010-abs(i-6)*.0085) if 4 <= i <= 8 else 0
        r = fine[min(len(fine)-1, i-len(brim)+1)][1]
        best = 0
        for k, (a, h, size) in enumerate(stars):
            u = ((t-a+pi) % tau-pi)*r
            if abs(u) < .05 and abs(y-h) < .05:
                best = max(best, star_at(u, (y-h)*1.06, size, .4*sin(5*k)))
        return min(1, best)
    turned(m, brim+fine[1:], cloth, sky, n=220)
    # The tip leans back and curls over.
    for k, (x, y, z) in enumerate(m.points):
        h = max(0, (y-.36)/.33)
        m.points[k] = (x+.155*h**2, y-.070*h**3, z+.075*h**2)
    m.save_trimmed("hat_star")
    m = Garment()
    turned(m, [(.224, .238, .5), (.223, .2535, .78), (.227, .258, .95), (.243, .2525, 1.03), (.256, .2480, .96), (.260, .240, .7), (.257, .230, .5)], lambda t, i, y, r: (.004*sin(5*t+40*y), 0, .04*sin(7*t)))
    m.save("clothes/hat_star_band")
    m = Model()
    # A moon for a buckle.
    a = 1.95
    out = unit((cos(a), .22, -sin(a)))
    at = (.262*cos(a), .247, -.262*sin(a))
    side, over = unit((sin(a), 0, cos(a))), Y
    path = []
    for k in range(21):
        b = pi*.32+(tau-pi*.64)*k/20
        path.append((add(at, mul(side, .027*cos(b)), mul(over, .027*sin(b))), .0015+.0105*sin(pi*k/20)**.8, 1))
    m.sweep(path, "e0b04f", 12, Z)
    m.save("clothes/hat_star_moon")


def autumn_wreath():
    """Leaves, acorns and berries on open hair. The leaves take the dye."""
    def spot(a, lift=0.0, out=0.0):
        r = .222+out
        z = -r*sin(a)
        return (r*cos(a), .222+tilt(a, z)+lift, z)
    m = Model()
    for strand in range(3):
        path = []
        for i in range(96):
            a = tau*i/96
            b = 11*a+strand*tau/3
            path.append((spot(a, .010*sin(b), .010*cos(b)), .008, .88+.16*cos(b)))
        hoop(m, path, ("8a6a42", "a07a4a", "745536")[strand], 7)
    for k in range(13):
        a = 1.7+tau*k/13
        if k % 3 == 0:
            out = unit((cos(a), -.2, -sin(a)))
            at = spot(a, .002, .024)
            m.profile(at, [(-.012, .012, .8), (-.004, .0175, .92), (.010, .0180, 1), (.022, .0135, 1.04), (.030, .006, 1.05), (.034, .001, 1.05)], "c08a4c", 20, out, soften=True)
            m.profile(at, [(-.020, .003, .8), (-.018, .014, .85), (-.008, .0215, .95), (.001, .0215, 1), (.003, .018, .8)], "7d5a3a", 20, out, deform=lambda p, b, i, c: (p, mul(c, .9+.14*cos(9*b+i*2.6))))
        else:
            for j in range(3):
                b = j*GOLDEN
                ball(m, add(spot(a, .010*sin(b), .026), mul((sin(a), 0, cos(a)), .013*cos(b))), (.0115,)*3, ("b8432f", "c9553a", "d98a3c")[(j+k) % 3], 12)
    m.regions = {}
    m.save("clothes/hat_autumn")
    m = Model()
    for ring, (count, up, reach, wide) in enumerate(((21, .055, .098, .030), (21, -.040, .090, .028))):
        for k in range(count):
            a = tau*(k+.5*ring)/count+.08*sin(4*k)
            root = spot(a, .006*(1 if up > 0 else -1), .004)
            out = (cos(a), 0, -sin(a))
            run = (-sin(a), 0, -cos(a))
            turn = .66 if ring else -.66
            tip = add(root, mul(run, reach*turn), mul(out, .034), mul(Y, up+.010*sin(3*k)))
            tip = add(root, mul(unit(sub(tip, root)), reach))
            blade(m, root, tip, wide, (WHITE, "ffe6a6", "e8b8a4")[(k+ring) % 3], up=unit(add(out, mul(Y, .6 if up > 0 else .1))), curl=.05, fold=.08, veins=5, teeth=.12, rows=12, columns=6)
    m.regions = {}
    m.save("clothes/hat_autumn_leaves")


def more_hats():
    strawberry_hat()
    bellflower_hat()
    pumpkin_hat()
    kerchief()
    top_hat()
    frog_hat()
    star_hat()
    autumn_wreath()


def hair_top():
    """The hair over the crown of the head, for hats that leave it open."""
    m = Model()

    def combed(p, t, i, tint):
        x, y, z = p
        # Strokes fall from the crown, bunched into locks that end at different heights.
        a = t+.05*sin(2*t)
        ridge = abs(cos(8*a+.9*sin(16*y)))**.6
        front = max(0, sin(t))
        low = max(0, 1-i/5)
        return ((x*(.945+.06*ridge), y+(.050*front**1.2-.012*ridge+.006*sin(5*t))*low, z*(.945+.06*ridge)), mul(tint, .76+.25*ridge))
    m.profile(O, [(.140, .190, .6), (.128, .205, .76), (.134, .216, .9), (.156, .2205, .97), (.184, .219, 1), (.212, .209, 1.02), (.240, .188, 1.03), (.264, .153, 1.03), (.281, .107, 1.02), (.290, .055, .98), (.291, .006, .9)],
              WHITE, 96, deform=combed, soften=True)
    # A fringe swept to both sides of a parting on the left.
    for x0, x1, y1, w in ((-.05, -.095, .180, .026), (-.055, -.140, .160, .030), (-.04, .000, .184, .026), (-.035, .050, .180, .029), (-.03, .100, .172, .031), (-.02, .148, .158, .030)):
        z0 = lambda x, r=.221: -sqrt(max(.01, r*r-x*x))*.965
        a, b = x0+(x1-x0)*.45, x0+(x1-x0)*.8
        end = .016 if x1 > x0 else -.016
        m.sweep([((x0, .283, -.060), w*.5, .84), ((a, .262, -.140), w*.95, .97), ((b, .226, z0(b)*.95), w*1.05, 1.02), ((x1, y1+.014, z0(x1)), w*.78, 1), ((x1+end, y1-.006, z0(x1+end)*.98), w*.12, .9)],
                WHITE, 14, X, soften=True, deform=lambda p, a, i, c: (p, mul(c, .90+.10*abs(cos(a)))))
    m.save("clothes/hair_top")


if __name__ == "__main__":
    straw_hat()
    flat_cap()
    bobble_hat()
    beret()
    acorn_cap()
    mushroom_cap()
    flower_wreath()
    bucket_hat()
    hair_top()
    more_hats()
