"""Build the hats in data/clothes.json, except the first four, which gnome.py makes.
Run with Python 3.10+, then finish.py with -- clothes.

A hat is modeled in the frame of the head. Its band sits at about y .17 with a radius of .25,
higher over the brow, and has to cover the top of the hair. What takes the dye is painted white.
A hat that leaves the crown of the head open needs "open" in its entry, which adds hair there.
"""
from math import cos, exp, pi, sin, sqrt, tau

from clothing import WHITE, Garment
from kit.core import GOLDEN, O, X, Y, Z, Model, add, finer, mix, mul, paint, smooth, sub, unit
from kit.palette import CREAM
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
