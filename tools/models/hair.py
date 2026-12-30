"""Build the hairstyles in data/looks.json. Run with Python 3.10+, then finish.py with -- hair.

Hair sits in the frame of the head, like a hat: the face looks along -Z, the brim of a hat is near
y .17 and the nape near -.05. A style is what shows below a hat. Its crown, which only shows on a
bare head and in a wreath, is a model of its own, because several styles share one.
The first three styles and the beard are in gnome.py, and their crown is hair_top() in hats.py.
"""
from math import acos, atan2, cos, exp, pi, radians, sin, sqrt, tau

from gnome import WHITE, brows
from kit.core import GOLDEN, O, X, Y, Z, Model, add, cross, mix, mul, paint, smooth, sub, unit
from kit.place import bend
from kit.shapes import ball, hoop, sheet

SKIN = "f3b485"
# The head without hair, as (height, radius). It is a little flatter from front to back.
HEAD = [(-.113, .054), (-.088, .131), (-.042, .178), (.002, .205), (.037, .217), (.066, .219), (.093, .214), (.129, .206), (.165, .203), (.20, .190), (.232, .163), (.258, .120), (.273, .070), (.279, .010)]
FLAT = .955


def head(y):
    if y <= HEAD[0][0]:
        return HEAD[0][1]
    for (a, r), (b, s) in zip(HEAD, HEAD[1:]):
        if y <= b:
            return r+(s-r)*(y-a)/(b-a)
    return HEAD[-1][1]


def at(a, y, lift=0.0):
    """A spot on the head. The angle starts at the back and grows towards the gnome's +X side."""
    r = head(y)+lift
    return (r*sin(a), y, r*cos(a)*FLAT)


def face_out(m, first, heart=(0, .06, 0)):
    """Turn the faces of an open surface away from the middle of the head."""
    total = 0
    for f in m.faces[first:]:
        a, b, c = (m.points[i] for i in f)
        n = cross(sub(b, a), sub(c, a))
        total += sum(p*q for p, q in zip(n, sub(mul(add(a, b, c), 1/3), heart)))
    if total < 0:
        m.faces[first:] = [f[::-1] for f in m.faces[first:]]


def tress(m, spots, flat=.62, strands=2, steps=4, color=WHITE, n=14, seed=0.0):
    """A lock of hair through (spot, radius, shade), pressed flat against the head."""
    path = bend([s[0] for s in spots], steps)
    rows = []
    for k, p in enumerate(path):
        i = min(len(spots)-2, k//steps)
        t = k/steps-i
        t = t*t*(3-2*t)
        a, b = spots[i], spots[i+1]
        rows.append((p, a[1]+(b[1]-a[1])*t, a[2]+(b[2]-a[2])*t))

    def shape(p, a, i, c):
        q = rows[i][0]
        out = unit((q[0], .001, q[2]))
        d = sub(p, q)
        away = sum(x*y for x, y in zip(d, out))
        ridge = abs(cos(strands*(a+.25*sin(i*.35+seed))))**.7
        return add(q, sub(d, mul(out, away*(1-flat))), mul(out, .10*rows[i][1]*(ridge-.6))), mul(c, .80+.22*ridge)
    m.sweep(rows, color, n, X if abs(path[0][0]-path[-1][0]) < .15 else Z, deform=shape)


def under(m, low=-.035, wide=100, lift=.006, shade=.50):
    """A dark layer close to the head, so that no skin shows between the locks."""
    first = len(m.faces)
    w = radians(wide)

    def close(u, v):
        a = (2*v-1)*w
        # Leave the ears and the cheeks free.
        side = abs(sin(a))**6
        return at(a, .188+(low+.105*side-.188)*u, lift)
    sheet(m, 8, 32, close, lambda u, v: paint(WHITE, shade), False)
    face_out(m, first)


def curly(m, base, rows, columns, size, deep, shade=1.0, wraps=True, seed=1):
    """A mass of curls: a surface from base(u, v), which gives a spot and the way out, raised into
    rounded tufts about "size" apart. Returns the rings."""
    grid = [[base(i/rows, j/columns) for j in range(columns if wraps else columns+1)] for i in range(rows+1)]
    flat = [s for row in grid for s in row]
    # Spread the tufts evenly: go through the spots out of order and keep those far from the others.
    order = sorted(range(len(flat)), key=lambda i: (sin(i*12.9898+seed*78.233)*43758.5453) % 1)
    tufts, cells = [], {}

    def cell(p):
        return tuple(int((c+5)//size) for c in p)

    def near(p):
        x, y, z = cell(p)
        return [q for dx in (-1, 0, 1) for dy in (-1, 0, 1) for dz in (-1, 0, 1) for q in cells.get((x+dx, y+dy, z+dz), ())]
    for i in order:
        p = flat[i][0]
        if all(sum((a-b)**2 for a, b in zip(p, q)) > (.80*size)**2 for q in near(p)):
            tufts.append(p)
            cells.setdefault(cell(p), []).append(p)
    made = []
    for row in grid:
        ring = []
        for p, out in row:
            close = sorted((sqrt(sum((a-b)**2 for a, b in zip(p, q))), q) for q in near(p))
            d, q = close[0]
            e = close[1][0] if len(close) > 1 else size*2
            crease = smooth(0, .45*size, e-d)
            high = sqrt(max(0, 1-(d/(.80*size))**2))*(.35+.65*crease)
            # A fine line winds into the middle of each tuft.
            side = unit(cross(out, Y if abs(out[1]) < .9 else X))
            over = cross(side, out)
            away = sub(p, q)
            turn = atan2(sum(a*b for a, b in zip(away, side)), sum(a*b for a, b in zip(away, over))+1e-9)
            coil = cos(turn-tau*1.6*d/size+q[0]*40)
            c = shade*(.66+.33*high+.075*coil*min(1, 3*d/size))
            ring.append(m.point(add(p, mul(out, deep*(high-.35)+.06*deep*coil)), paint(WHITE, max(.2, min(1.1, c)))))
        made.append(ring)
    first = len(m.faces)
    for a, b in zip(made, made[1:]):
        if wraps:
            m.strip(a, b)
        else:
            for j in range(columns):
                m.faces += [(a[j], a[j+1], b[j+1]), (a[j], b[j+1], b[j])]
    return made, first


def arch(m, far, middle, half, size, deep, rows, columns, seed=1, power=5, lean=0.0):
    """Curls from one temple around the back to the other. middle(a) gives the distance from the
    middle of the head and the height, half(a) half the depth and half the height. The top
    leans in by "lean" at the back, under the brim of a hat."""
    w = radians(far)

    def base(u, v):
        s = 2*u-1
        a = s*w
        end = max(.02, 1-abs(s)**power)**.5
        r, y = middle(a)
        hr, hy = half(a)
        b = tau*v
        out = (cos(b)/hr, sin(b)/hy)
        long = sqrt(out[0]**2+out[1]**2)
        x = r+hr*end*cos(b)-lean*max(0, sin(b))**2*max(0, cos(a))
        return (x*sin(a), y+hy*end*sin(b), x*cos(a)*FLAT), unit((out[0]/long*sin(a), out[1]/long, out[0]/long*cos(a)))
    rings, first = curly(m, base, rows, columns, size, deep, seed=seed)
    m.cap(rings[0][::-1])
    m.cap(rings[-1])
    signed(m, first)


def signed(m, first):
    """Turn a closed surface right side out, by its volume."""
    total = 0
    for f in m.faces[first:]:
        a, b, c = (m.points[i] for i in f)
        total += sum(p*q for p, q in zip(a, cross(b, c)))
    if total < 0:
        m.faces[first:] = [f[::-1] for f in m.faces[first:]]


def plait(m, points, wide, turns, steps=5, end=.55, shade=1.0):
    """Three strands woven flat along a path."""
    path = bend(points, steps)
    n = len(path)
    strands = []
    for s in range(3):
        rows = []
        for k in range(n*2-1):
            p = path[k//2] if k % 2 == 0 else mix(path[k//2], path[k//2+1], .5)
            t = k/(2*n-2)
            i = min(n-2, k//2)
            run = unit(sub(path[i+1], path[i]))
            out = unit((p[0], .0, p[2]))
            out = unit(sub(out, mul(run, sum(a*b for a, b in zip(out, run)))))
            side = cross(run, out)
            w = wide*(1-(1-end)*t)*min(1, .55+4*t)
            b = tau*(turns*t+s/3)
            rows.append((add(p, mul(side, .60*w*sin(b)), mul(out, .36*w*sin(2*b))), .56*w, shade*(.90+.14*sin(2*b))))
        strands.append(rows)
    for rows in strands:
        m.sweep(rows, WHITE, 10, X, deform=lambda p, a, i, c: (p, mul(c, .88+.14*abs(cos(1.5*a)))))
    return path[-1]


def tuft(m, end, size, down=(0, -1, 0)):
    """The loose end of a braid."""
    for j in range(5):
        a = tau*j/5
        side = (cos(a)*size*.5, 0, sin(a)*size*.5)
        m.sweep([(end, size*.42, .84), (add(end, mul(down, size*.8), side), size*.44, .97), (add(end, mul(down, size*1.7), mul(side, 1.2)), size*.28, 1), (add(end, mul(down, size*2.5), mul(side, .5)), size*.04, .94)], WHITE, 8, X)


def band_at(m, p, axis, r, thick=.007):
    """A tie around a braid or a ponytail."""
    axis = unit(axis)
    side = unit(cross(axis, Z if abs(axis[2]) < .8 else X))
    over = cross(axis, side)
    for k in (-.8, .8):
        hoop(m, [(add(p, mul(axis, k*thick), mul(side, r*cos(tau*i/20)), mul(over, r*sin(tau*i/20))), thick, .92+.10*(i % 2)) for i in range(20)], WHITE, 8, axis)


def pulled(m, tie, starts, lift=.018, wide=.040):
    """Hair combed over the head towards a tie."""
    for a, y in starts:
        a = radians(a)
        b = atan2(tie[0], tie[2])
        spots = []
        for t, r, s in ((0, .55, .74), (.22, .95, .93), (.5, 1.05, 1), (.8, .85, .98)):
            c = a+(b-a)*t
            h = y+(tie[1]-y)*t**1.3
            spots.append((at(c, h, lift*(.4+.6*min(1, 4*t))), wide*r, s))
        spots.append((tie, wide*.45, .80))
        tress(m, spots, .55, seed=a*3)


def save(m, name):
    m.save("hair/"+name)


# --- What shows below a hat ------------------------------------------------------------------

def bob():
    m = Model()
    brows(m)
    under(m)
    for k in range(19):
        a = radians(-119+238*k/18)
        s = .052*sin(a)**2
        low = -.086+.008*cos(5*k)
        spots = [(.186, .168, .030, .70), (.128, .209+s*.75, .047, .93), (.055, .226+s, .052, 1), (-.015, .226+s, .052, 1), (-.062, .212+s*.8, .040, .96), (low, .183+s*.6, .008, .84)]
        tress(m, [((r*sin(a), y, r*cos(a)*FLAT), w, c) for y, r, w, c in spots], .60, seed=k)
    save(m, "bob")


def long_hair():
    m = Model()
    brows(m)
    under(m)
    # The locks at the back gather between the shoulders.
    for layer, (count, far, low, lift) in enumerate(((9, 100, -.300, .0), (8, 84, -.255, .018))):
        for k in range(count):
            u = 2*k/(count-1)-1
            a = radians(far*u)
            x = .185*u
            out = .050*sin(a)**6
            sway = .012*sin(2.3*k+layer)
            end = low-.022*cos(3*k)+.03*abs(u)
            tress(m, [((.170*sin(a), .188, .170*cos(a)*FLAT), .032, .70), (((.216+out)*sin(a), .118, .212*cos(a)*FLAT), .050, .94), (((.225+lift+out)*sin(a*.96), .020, (.225+lift)*cos(a*.96)), .055, 1),
                      ((x*1.12+sway, -.070, .262+lift-.05*u*u), .056, 1), ((x*1.05-sway, -.170, .285+lift-.05*u*u), .053, .98), ((x+sway, (end-.17)/2-.03, .287+lift-.05*u*u), .042, 1), ((x*.92, end, .272+lift-.05*u*u), .005, .90)], .55, seed=k+layer)
    # Two locks on each side fall over the shoulders in front.
    for s in (-1, 1):
        for k, (dx, dz, low) in enumerate(((.0, .0, -.285), (.030, .062, -.225))):
            tress(m, [((s*.178, .182, -.050+dz), .030, .72), ((s*(.236+dx*.7), .110, -.060+dz), .045, .93), ((s*(.258+dx*.7), .030, -.066+dz), .048, 1), ((s*(.246+dx*.5), -.050, -.108+dz*.6), .043, 1),
                      ((s*(.228+dx*.4), -.120, -.176+dz*.4), .041, .97), ((s*(.222+dx), (low-.12)/2-.02, -.208+dz*.4), .036, 1), ((s*(.200+dx), low, -.214+dz*.4), .005, .9)], .66, seed=k*2+s)
    save(m, "long")


def ponytail():
    m = Model()
    brows(m)
    under(m, wide=96, shade=.62)
    tie = (0, .050, .236)
    pulled(m, tie, [(s*a, y) for s in (-1, 1) for a, y in ((104, .170), (100, .118), (76, .176), (74, .010), (48, .182), (44, -.030), (16, .186), (14, -.048))])
    for j in range(7):
        a = tau*j/7
        x, y = .026*cos(a), .026*sin(a)
        if j == 6:
            x = y = 0
        tress(m, [((x*.5, .050+y*.5, .238), .017, .78), ((x*1.0, .062+y, .278), .030, .94), ((x*1.7, .030+y, .318), .038, 1), ((x*2.1, -.050+y*.8, .334), .042, 1), ((x*2.0, -.140+y*.6, .326), .040, .98), ((x*1.6, -.225+y*.5, .312), .030, 1), ((x*.7, -.295+.015*cos(2*j), .300), .004, .9)], .8, seed=j)
    save(m, "ponytail")
    m = Model()
    band_at(m, (0, .055, .258), (0, .22, 1), .043, .0105)
    save(m, "ponytail_tie")


def side_braid():
    m = Model()
    brows(m)
    under(m, wide=96, shade=.62)
    tie = (.140, -.012, .190)
    pulled(m, tie, [(-104, .160), (-100, .110), (-82, .178), (-78, .020), (-52, .184), (-48, -.020), (-22, .186), (-18, -.045), (6, .186), (14, -.050), (34, .184), (60, .180), (82, .174), (104, .160), (98, .112)], wide=.042)
    end = plait(m, [(.140, -.010, .196), (.205, -.030, .140), (.246, -.044, .050), (.252, -.060, -.050), (.236, -.100, -.150), (.215, -.180, -.214), (.205, -.270, -.236), (.198, -.345, -.236)], .046, 5.5)
    tuft(m, add(end, (0, -.012, 0)), .022)
    save(m, "side_braid")
    m = Model()
    band_at(m, add(end, (0, -.008, 0)), Y, .020, .0065)
    save(m, "side_braid_tie")


def curls():
    """Shoulder-length ringlets."""
    m = Model()
    brows(m)
    under(m)
    k = 0
    for count, far, lift, low, top in ((14, 116, .018, -.105, .176), (11, 98, .046, -.070, .150)):
        for i in range(count):
            u = 2*i/(count-1)-1
            a = radians(far*u)
            side = .030*sin(a)**2
            low_ = low-.018*cos(2.7*i)-.035*max(0, cos(a))
            rows = []
            turns = 4.2
            steps = 40
            for j in range(steps+1):
                t = j/steps
                y = top+(low_-top)*t
                r = head(max(y, .03))+lift+side*min(1, 3*t)+.030*max(0, -y/.1)*max(0, cos(a))
                b = tau*turns*t*(1 if i % 2 else -1)+k
                w = .019*min(1, .3+3*t)*(1-.35*t**4)
                out, over = (sin(a), 0, cos(a)*FLAT), (cos(a), 0, -sin(a))
                p = add((r*sin(a), y, r*cos(a)*FLAT), mul(out, w*cos(b)), mul(over, w*1.15*sin(b)))
                rows.append((p, .0185*min(1, .4+4*t)*(1-.75*t**7), .90+.12*cos(b)))
            m.sweep(rows, WHITE, 10, X, deform=lambda p, a, i, c: (p, mul(c, .90+.12*abs(cos(a)))))
            k += 1
    save(m, "curls")


def coils():
    """Short, tight coils, close to the head."""
    m = Model()
    brows(m)

    def middle(a):
        return .206, .068+.050*sin(a)**4

    def half(a):
        return .034, .118-.052*sin(a)**4
    arch(m, 112, middle, half, .034, .014, 100, 44, seed=3)
    save(m, "coils")


def afro():
    m = Model()
    brows(m)

    def middle(a):
        return .245, .048+.010*sin(a)**2

    def half(a):
        return .098, .124-.012*sin(a)**2
    arch(m, 118, middle, half, .050, .020, 112, 64, seed=5, power=3.4, lean=.045)
    save(m, "afro")


def puffs():
    m = Model()
    brows(m)
    under(m, wide=96, shade=.60)
    for s in (-1, 1):
        # Combed away from the part at the back.
        tie = (s*.190, .058, .120)
        pulled(m, tie, [(s*2, .182), (s*2, .150), (s*2, .116), (s*2, .082), (s*2, .046), (s*3, .010), (s*5, -.026), (s*18, -.052), (s*20, .188), (s*42, .190), (s*62, .186), (s*84, .180), (s*102, .168), (s*104, .130), (s*98, .090), (s*80, .020), (s*52, -.040)], lift=.015, wide=.027)
        heart = (s*.262, .062, .160)

        def ball_of_curls(u, v, heart=heart):
            b = pi*(.02+.96*u)
            out = (sin(b)*cos(tau*v), cos(b), sin(b)*sin(tau*v))
            return add(heart, (.094*out[0], .098*out[1], .094*out[2])), out
        rings, first = curly(m, ball_of_curls, 34, 56, .038, .016, seed=8+s)
        m.cap(rings[0][::-1])
        m.cap(rings[-1])
        total = 0
        for f in m.faces[first:]:
            a, b, c = (sub(m.points[i], heart) for i in f)
            total += sum(p*q for p, q in zip(a, cross(b, c)))
        if total < 0:
            m.faces[first:] = [f[::-1] for f in m.faces[first:]]
    save(m, "puffs")
    m = Model()
    for s in (-1, 1):
        band_at(m, (s*.208, .060, .130), (s*.8, 0, .5), .052, .0115)
    save(m, "puffs_tie")


def falls(count, far, low, front_low, seed=0.0, reach=.0, top=.176):
    """Paths for ropes of hair: down the back, behind the ears, and over the shoulders in front."""
    out = []
    for k in range(count):
        u = 2*k/(count-1)-1
        a = radians(far*u)
        s = 1 if u > 0 else -1
        start = at(a, top, -.010)
        if abs(u) > .74:
            v = (abs(u)-.74)/.26
            x = .262-.050*v+reach
            end = front_low+.04*(1-v)+.014*cos(3*k)
            out.append([start, at(a, .115, .026+reach), (s*(.250-.008*v+reach), .040, .010-.105*v), (s*(.262-.012*v+reach), -.045, -.020-.095*v), (s*(x-.004), -.115, -.080-.095*v), (s*(x-.012), -.115+(end+.115)*.55, -.125-.095*v), (s*(x-.022), end, -.130-.095*v)])
        elif abs(u) > .54:
            # Behind the ear, down onto the shoulder.
            v = (abs(u)-.54)/.20
            end = low+.09+.03*v+.012*cos(2.3*k+seed)
            out.append([start, at(a, .105, .024+reach), at(a, .020, .034+reach), (s*(.212+.034*v), -.065, .200-.105*v+reach), (s*(.206+.044*v), -.115, .226-.112*v+reach), (s*(.200+.046*v), end, .236-.112*v+reach)])
        else:
            x = .30*u
            z = .272+reach-.12*u*u
            end = low+.016*cos(2.3*k+seed)+.05*u*u
            out.append([start, at(a, .105, .024+reach), at(a*.98, .020, .030+reach), (x*1.05, -.070, z), (x*1.02+.006*sin(k), -.150, z+.016), (x, (end-.15)/2-.02, z+.018), (x*.98, end, z+.008)])
    return out


def locs():
    m, beads = Model(), Model()
    brows(m)
    under(m)
    for layer, paths in enumerate((falls(25, 112, -.255, -.215), falls(18, 98, -.200, -.165, 1.0, .026, .160))):
        for k, points in enumerate(paths):
            path = bend(points, 6)
            n = len(path)
            wide = .0165+.0022*sin(k*2.1+layer)
            rows = [(p, wide*(.75+.25*min(1, 5*i/n))*(1+.09*sin(i*1.7+k))*(1 if i < n-2 else (.8 if i == n-2 else .35)), .90+.10*sin(i*1.1+k*2)) for i, p in enumerate(path)]
            # The strands of a loc wind around it.
            m.sweep(rows, WHITE, 10, X, deform=lambda p, a, i, c, k=k: (p, mul(c, .90+.13*cos(2*a+i*.9+k))))
            if (k*5+layer*3) % 7 == 2:
                i = n-7-(k % 3)
                band_at(beads, path[i], sub(path[i+1], path[i-1]), wide*1.10, .0055)
    save(m, "locs")
    save(beads, "locs_beads")


def box_braids():
    m, beads = Model(), Model()
    brows(m)
    under(m)
    for layer, paths in enumerate((falls(29, 112, -.310, -.290), falls(20, 98, -.285, -.255, 1.0, .020, .164))):
        for k, points in enumerate(paths):
            path = bend(points, 8)
            n = len(path)
            wide = .0132
            rows = [(p, wide*(.8+.2*min(1, 5*i/n))*(1+.17*cos(pi*i))*(1 if i < n-1 else .6), 1-.16*(i % 2)) for i, p in enumerate(path)]
            m.sweep(rows, WHITE, 9, X, deform=lambda p, a, i, c: (p, mul(c, .92+.10*cos(3*a+pi*i))))
            end, run = path[-1], unit(sub(path[-1], path[-3]))
            if (k+layer) % 2 == 0:
                for j in range(2 if k % 4 else 3):
                    ball(beads, add(end, mul(run, .004+.019*j)), (.0145, .0105, .0145), WHITE, 12)
            else:
                m.sweep([(end, wide*.8, .9), (add(end, mul(run, .012)), wide*1.05, 1), (add(end, mul(run, .030)), wide*.15, .95)], WHITE, 9, X)
    save(m, "box_braids")
    save(beads, "box_braids_beads")


def buzz():
    """Cut very short, with a clean line around the ears."""
    m = Model()
    brows(m)
    first = len(m.faces)
    w = radians(111)

    def close(u, v):
        a = (2*v-1)*w
        ear = exp(-((abs(a)-radians(86))/radians(17))**2)
        front = smooth(radians(97), w, abs(a))
        low = min(.188, -.030+.150*ear+.27*front)
        y = .190+(low-.190)*u
        lift = .0085*(1-smooth(.80, 1, u)**2)-.002*smooth(.96, 1, u)
        return at(a, y, lift)

    def grain(u, v):
        return paint(WHITE, .84+.12*speckle(u*911+v*3771)-.10*u)
    sheet(m, 32, 170, close, grain, False)
    face_out(m, first)
    save(m, "buzz")


def shaved():
    m = Model()
    brows(m)
    save(m, "brows")


# --- Crowns ----------------------------------------------------------------------------------

def dome(rows, columns, high, wide, low):
    """A crown as base(u, v) for curly(): from the hairline up to the top. low(t) is the height of the
    hairline where t is a quarter turn in front."""
    def base(u, v):
        t = tau*v
        b = u*pi/2
        y0 = low(t)
        r0 = wide(t)
        y = y0+(high-y0)*sin(b)
        r = r0*cos(b)**.82 if u < 1 else .0
        r = max(r, .0015)
        p = (r*cos(t), y, -r*sin(t)*FLAT)
        n = unit((cos(b)*cos(t)/r0, sin(b)/(high-y0), -cos(b)*sin(t)/r0))
        return p, n
    return base


def hairline(front, back, side=-.15, brow=.75):
    """Low at the back and high over the face, between two spots on the way to the front."""
    return lambda t: back+(front-back)*smooth(side, brow, sin(t))


def tuck(m, ring, share=.72):
    """Close the rim of a wide crown inwards, so that nobody looks into it from below."""
    inner = [m.point((x*share, y+.004, z*share), mul(m.colors[i], .55)) for i in ring for x, y, z in (m.points[i],)]
    first = len(m.faces)
    m.strip(inner, ring)
    a, b, c = (m.points[i] for i in m.faces[first])
    if cross(sub(b, a), sub(c, a))[1] > 0:
        m.faces[first:] = [f[::-1] for f in m.faces[first:]]


def crown_coily():
    m = Model()
    rings, first = curly(m, dome(30, 110, .306, lambda t: .222, hairline(.172, .125, .25, .80)), 30, 110, .034, .014, seed=4)
    signed(m, first)
    tuck(m, rings[0], .85)
    save(m, "crown_coily")


def crown_afro():
    m = Model()
    rings, first = curly(m, dome(44, 130, .408, lambda t: .322-.078*smooth(.02, .60, sin(t)), hairline(.176, .108, .30, .80)), 44, 130, .050, .020, seed=6)
    signed(m, first)
    tuck(m, rings[0], .80)
    save(m, "crown_afro")


def bald(rows, columns):
    return dome(rows, columns, .279, lambda t: .2095-.0045*smooth(-.15, .75, sin(t)), hairline(.140, .112))


def combed(name, lines, brow=.50, temple=.30, rows=26, columns=140):
    """A crown that lies on the scalp and thins out to nothing at the hairline. "brow" and "temple" say
    how far up it starts, and lines(p, u, t) gives its thickness and shade."""
    m = Model()
    base = bald(1, 1)
    rings = []
    for i in range(rows+1):
        ring = []
        for j in range(columns):
            t = tau*j/columns
            front = smooth(-.05, .55, sin(t))
            # High over the brow, lower at the temples, and down to the hair at the sides.
            start = front*(temple+(brow-temple)*smooth(.55, .98, sin(t)))
            u = i/rows
            p, out = base(min(1, start+(1-start)*u), j/columns)
            lift, shade = lines(p, u, t)
            edge = 1-front*(1-smooth(-.02, .17, u))
            ring.append(m.point(add(p, mul(out, -.003+(lift+.003)*edge)), paint(WHITE, shade*(.86+.14*edge))))
        rings.append(ring)
    first = len(m.faces)
    for a, b in zip(rings, rings[1:]):
        m.strip(a, b)
    signed(m, first)
    save(m, name)


def crown_slick():
    def lines(p, u, t):
        # Combed straight back from the forehead.
        x = p[0]*(1+.5*max(0, p[2]))
        ridge = abs(cos(48*x+1.2*sin(9*p[2])))**.6
        return .008+.010*ridge, .74+.25*ridge
    combed("crown_slick", lines)


def crown_rows():
    def lines(p, u, t):
        # Eleven braids run from the forehead to the back, with the parting between them.
        k = p[0]/.0385
        off = abs(k-round(k))*2
        round_ = sqrt(max(0, 1-off**2.2))
        weave = cos(p[2]*230+(1 if k > round(k) else -1)*1.3)
        return .003+.0165*round_+.0028*weave*round_, .42+.54*round_**.7+.09*weave*round_
    combed("crown_rows", lines, rows=60, columns=200)


def speckle(k):
    return (sin(k*12.9898+4.1)*43758.5453) % 1


def crown_buzz():
    def lines(p, u, t):
        return .0070, .86+.12*speckle(p[0]*913+p[1]*517+p[2]*271)
    combed("crown_buzz", lines, brow=.46, temple=.26, rows=40, columns=170)


def scalp():
    m = Model()
    base = bald(1, 1)
    rings = [[m.point(add(p, mul(out, .004-.010*(1-smooth(0, .22, i/18)))), paint(SKIN, 1)) for p, out in (base(i/18, j/64) for j in range(64))] for i in range(19)]
    first = len(m.faces)
    for a, b in zip(rings, rings[1:]):
        m.strip(a, b)
    signed(m, first)
    save(m, "scalp")


def styles():
    bob()
    long_hair()
    ponytail()
    side_braid()
    curls()


def coily():
    coils()
    afro()
    puffs()
    buzz()
    shaved()


def ropes():
    locs()
    box_braids()


def crowns():
    crown_coily()
    crown_afro()
    crown_slick()
    crown_rows()
    crown_buzz()
    scalp()


if __name__ == "__main__":
    styles()
    coily()
    ropes()
    crowns()
