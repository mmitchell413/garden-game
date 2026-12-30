"""Flowers, leaves, grass, moss, fruit, cones and fungi."""
import random
from math import cos, exp, pi, sin, sqrt, tau

from .core import GOLDEN, X, Y, Z, add, cross, finer, mix, mul, paint, smooth, sub, tone, unit
from .marks import clean, plainly
from .palette import BLADES, BRICK, JADE, LAWN, LEAF, MINT, MOSS, OAK, STRAW
from .place import aim, around, bend, turning_in, wander
from .shapes import ball, rod, sheet, skin


def sprig(m, x, y, z, angle, length, width, color, height=.028, sides=12):
    """One petal, leaf or stud in low relief on the current plane. Most motifs are made of these.

    Twelve sides show their corners up close. Use 24 for a flower or leaf wider than about .08."""
    u, v = cos(angle), sin(angle)
    # Taper botanical reliefs towards their stems. Leave studs and centres round.
    petal = length > 1.17*width and height > .013
    ring = []
    for j in range(sides):
        a = tau*j/sides
        along, across = length*cos(a), width*sin(a)
        if petal:
            across *= 1+.21*cos(a)
            across += width*.14*sin(a)**2*sin(3*angle)
        ring.append((x+u*along-v*across,y+v*along+u*across))
    shift = -.17*length if petal else 0
    m.mound(ring, z, (x+u*shift, y+v*shift), z+height, color, .84 if petal else .78)
    # Give projecting petals a shaded underside when seen through the gate.
    if height > .02:
        m.cap(list(range(len(m.points)-1,len(m.points)-1-sides,-1)))


def flower(m, x, y, z, r, color, sunflower=False, sides=12):
    """An open flower with six petals, or ten for a sunflower, on the current plane. "sides" as for sprig()."""
    n = 10 if sunflower else 6
    for i in range(n):
        phase = 3.1*x+7*y+i*2.4
        a = tau*i/n+.065*sin(phase)
        sprig(m, x+.54*r*cos(a), y+.54*r*sin(a), z, a, r*(.52+.04*cos(phase)),
              r*1.68/n, color, r*(.31+.04*sin(phase)), sides)
    sprig(m, x, y, z+r*.17, 0, r*.4, r*.4, "924c27" if sunflower else "ffcd46", r*.34, sides)


def plume(m, start, end, width, color, normal=Y, thickness=.21, distant=False):
    """Arched stroke, with a blunt root and a tapered tip."""
    rows = []
    for i, scale in enumerate((.18, .82, 1, .86, .54, .13)):
        t = i / 5
        p = add(mul(start, 1-t), mul(end, t), mul(normal, sin(t*3.14)*width*.27))
        rows.append((p, scale*width, .73+.36*t))

    def fold(p, a, i, tint):
        center = rows[i][0]
        h = sum((v-c)*n for v, c, n in zip(p, center, normal))
        return add(p, mul(normal, h*(thickness-1))), mul(tint, 1+.09*cos(a))

    m.sweep(rows, color, 5 if distant else 10, ref=normal, deform=fold, soften=not distant)


def blossom(m,center,radius,tint,count):
    """Individual spoon-shaped petals overlap a shallow pollen disc."""
    for j in range(count):
        a = j*tau/count
        direction = (cos(a),0,sin(a))
        rows = []
        for t,w,shade in [(.12,.08,.56),(.44,.26,.79),(.75,.345,1),(.92,.282,1.08),(1,.083,1.06)]:
            lift = .3*t*t+.14*t*sin(j*4.6)+t*(.33*cos(a+center[1]*28)+.09*sin(3*a))
            p = add(center,mul(direction,t*radius),mul(Y,radius*lift))
            rows.append((p,w*radius,shade))
        def cup(p,angle,i,c):
            x,y,z = p
            v = y-rows[i][0][1]
            return (x,y-.83*v+.135*radius*sin(angle)**2*rows[i][1]/(.36*radius),z),mul(c,.91+.085*sin(angle)**2)
        m.sweep(rows,tint,8,Y,deform=cup)
    m.profile(center,[(h*radius,r*radius,k) for h,r,k in [
        (-.04,.22,.69),(.06,.31,.91),(.145,.25,1.04),(.183,.12,1.08)]],"f3b42f",10)


def bloom(m, at, facing, r, color, sunflower=False, sides=12):
    """flower() anywhere, turned to face a way. Puts the plane back to the front afterwards."""
    facing = unit(facing)
    across = unit(cross(Y, facing)) if abs(facing[1]) < .95 else X
    m.plane(at, across, cross(facing, across))
    flower(m, 0, 0, 0, r, color, sunflower, sides)
    m.plane()


def marigold(m, at, facing, r, color):
    """A full, ruffled head: rings of petals that stand up more towards the middle."""
    facing = unit(facing)
    across = unit(cross(Y, facing)) if abs(facing[1]) < .95 else X
    up = cross(facing, across)
    for row, (count, out, rise, size) in enumerate(((8, 1, .12, .46), (6, .72, .38, .46), (4, .34, .6, .42))):
        for i in range(count):
            a = i*tau/count+row*.5
            way = add(mul(across, cos(a)), mul(up, sin(a)))
            tip = add(at, mul(way, r*out*(1+.06*sin(5*i+row))), mul(facing, r*rise))
            root = add(at, mul(way, r*out*.25), mul(facing, r*rise*.55))
            plume(m, root, tip, r*size, color[row % 2], normal=facing, thickness=.35, distant=True)


def pansy(m, at, facing, r, color, eye="4a3050", sides=12):
    """Two petals behind, two at the sides and a broad one in front, around a dark eye."""
    facing = unit(facing)
    across = unit(cross(Y, facing)) if abs(facing[1]) < .95 else X
    m.plane(at, across, cross(facing, across))
    pale = "f3e3b6"
    for a, out, long, wide, tone, z in ((1.05, .5, .52, .5, color, 0), (2.09, .5, .52, .5, color, 0), (-.2, .5, .5, .44, pale, .006), (pi+.2, .5, .5, .44, pale, .006),
                                        (-pi/2, .5, .56, .62, pale, .011)):
        sprig(m, r*out*cos(a), r*out*sin(a), z, a, r*long, r*wide, tone, r*.16, sides)
    m.cap([m.point(m.pos(r*.55*cos(-i*tau/12), r*.6*sin(-i*tau/12), -.003), paint(color if sin(-i*tau/12) > -.2 else pale, 1)) for i in range(12)])
    sprig(m, 0, -r*.12, .018, -pi/2, r*.3, r*.3, eye, r*.12, sides)
    sprig(m, 0, 0, .025, 0, r*.12, r*.12, "ffcd46", r*.1, sides)
    m.plane()


def tuft(m, root, reach, height, count, width=.02, colors=LEAF, start=0):
    """Leaves that arch out from one point."""
    for i in range(count):
        a = start+i*GOLDEN
        k = .45+.55*((i*.618) % 1)
        plume(m, root, add(root, (reach*k*cos(a), height*(1.15-.6*k), reach*k*sin(a))), width, colors[i % len(colors)],
              normal=unit((cos(a), .6, sin(a))), distant=True)


def petals(m, at, facing, r, count, color, eye=None, wide=.62, cup=.25, start=0.0, notch=.0, rows=4, columns=3, eye_r=.2, deep=None, outward=False):
    """An open flower with separate, overlapping petals around its eye. "outward" shows the pale side of the petals
    to whoever looks at the flower, which older models do not have. For one that is seen close, use rows=10, columns=8."""
    first = len(m.points)
    facing = unit(facing)
    side, over = aim(facing)
    base, throat = tone(color), tone(deep or color, .8 if not deep else 1)
    for k in range(count):
        a = start+k*tau/count
        out, along = add(mul(side, cos(a)), mul(over, sin(a))), add(mul(side, -sin(a)), mul(over, cos(a)))
        lean = 1+.12*sin(5*k+start)

        def place(u, v):
            s = 2*v-1
            reach = r*lean*(.08+.92*u)*(1-.13*s*s*u-notch*(1-abs(s))*u*u)
            w = r*wide*sin(pi*min(1, .13+.72*u))**.8*s
            return add(at, mul(out, reach), mul(along, w), mul(facing, r*(cup*u*u+.09*u*s*s+.05*s)))
        sheet(m, rows, columns, (lambda u, v: place(u, 1-v)) if outward else place, lambda u, v: mul(mix(throat, base, smooth(.1, .5, u)), .88+.18*u-.07*(1-abs(2*v-1))), False, back=r*.035)
    if eye:
        m.profile(at, [(r*.01, r*eye_r, .8), (r*.12, r*eye_r*.75, 1.05), (r*.16, r*.01, 1.05)], eye, 7, facing, ref=side, caps=False)
    plainly(m, first)


def grassy(m, root, tip, width, color, lift=.3, foot=.66):
    """One blade of grass, bent and folded, in as few points as it takes."""
    way = sub(tip, root)
    across = unit(cross(way, Y) if abs(way[0])+abs(way[2]) > 1e-5 else X)
    out = unit(cross(across, way))
    if out[1] < 0:
        out = mul(out, -1)
    base = tone(color)
    first = len(m.points)
    rings = []
    for t, w, s in ((0, .7, foot), (.35, 1, max(.9, foot)), (.7, .74, 1.06)):
        c = add(root, mul(way, t), (0, lift*sin(pi*t)*way[1]*.5, 0))
        rings.append([m.point(add(c, mul(across, -width*w)), mul(base, s)), m.point(add(c, mul(out, -width*w*.35)), mul(base, s*.84)), m.point(add(c, mul(across, width*w)), mul(base, s*1.05)),
                      m.point(add(c, mul(out, width*w*.12)), mul(base, s*.93))])
    end = m.point(tip, mul(base, 1.2))
    faces = []
    for a, b in zip(rings, rings[1:]):
        for i in range(4):
            faces += [(a[i-1], b[i], a[i]), (b[i], a[i-1], b[i-1])]
    faces += [(rings[-1][i-1], end, rings[-1][i]) for i in range(4)]
    p, q, r = (m.points[k] for k in faces[0])
    heart = mul(add(*(m.points[k] for k in rings[0]+rings[1])), 1/8)
    if sum(u*v for u, v in zip(cross(sub(q, p), sub(r, p)), sub(mul(add(p, q, r), 1/3), heart))) < 0:
        faces = [f[::-1] for f in faces]
    m.faces.extend(faces)
    plainly(m, first)


def grass_tuft(m, x, y, z, count, high, rng, colors=LAWN, spread=.6, width=.006, foot=.66):
    """Blades that come up together and lean apart."""
    turn = rng.uniform(0, tau)
    for i in range(count):
        a = turn+i*tau/count+rng.uniform(-.35, .35)
        h = high*rng.uniform(.72, 1)
        lean = h*spread*rng.uniform(.55, 1.15)
        grassy(m, (x+.006*cos(a), y-.008, z+.006*sin(a)), (x+lean*cos(a), y+h, z+lean*sin(a)), width*rng.uniform(.85, 1.2), colors[(i+int(turn*3)) % len(colors)], .45, foot)


def cushion_moss(m, at, size, seed=0, count=70, length=.02, width=.01, colors=("425c26", "88993f")):
    """A deep cushion of moss: soft domes that have grown together, and a few shoots. "count" is its detail."""
    first = len(m.points)
    lumps = max(5, min(26, count//4))
    spots = [(sqrt((i+.4)/lumps), i*GOLDEN+seed, .8+.5*((i*.389+seed*.3) % 1)) for i in range(lumps)]
    rows, columns = (5, 16) if count < 45 else (8, 25)

    def swell(k, a):
        x, z = k*cos(a), k*sin(a)
        near = min(((x-q*cos(b))**2+(z-q*sin(b))**2)/w for q, b, w in spots)
        return sqrt(max(0, 1-near*lumps*.62))

    def place(u, v):
        a = tau*v
        k = u*(1+.1*sin(3*a+seed)+.06*sin(5*a+2*seed))
        h = (1-u**2.6)*(.66+.34*swell(k, a))-.3*(u > .99)
        return at[0]+size[0]*k*cos(a), at[1]+size[1]*h, at[2]+size[2]*k*sin(a)

    def shade(u, v):
        a = tau*v
        return mul(mix(tone(colors[0]), tone(colors[1]), .1+.75*swell(u, a)+.15*(1-u)), 1+.09*wander(9*u*cos(a)+seed, 2*seed, 9*u*sin(a)))
    skin(m, rows, columns, place, shade, Y)
    for i in range(count//6 if colors[0] == "425c26" else 0):
        q, a = .85*sqrt((i+.5)/(count//6)), i*GOLDEN+seed*2
        p = place(q, (a/tau) % 1)
        t = size[1]*.32+.003
        grassy(m, add(p, (0, -.002, 0)), add(p, (.4*t*cos(a), t, .4*t*sin(a))), t*.17, ("a5b659", "8fa348")[i % 2])
    clean(m, first)


def leaf_litter(m, at, turn, size, color, seed=0.0, teeth=.0, curl=.12):
    """A dry leaf that lies on the ground."""
    first = len(m.points)
    way = (cos(turn), .05*sin(seed*3), sin(turn))
    blade(m, add(at, mul(way, -size*.5)), add(at, mul(way, size*.5)), size*.27, color, curl=curl, teeth=teeth, rows=9, columns=6, veins=5)
    tail = add(at, mul(way, -size*.5))
    m.sweep([(add(tail, mul(way, size*.03)), size*.022, .9), (add(tail, mul(way, -size*.14), (0, size*.02, 0)), size*.016, .85), (add(tail, mul(way, -size*.24), (0, size*.05, 0)), size*.02, .8)], color, 5, Y)
    plainly(m, first)


def acorn_cap(m, at, axis, r, color="8b5f3c", stalk=True, seed=0.0, inside=True, fine=True):
    """The scaly cup of an acorn, turned over. "at" is the middle of its rim, and the axis points at its stalk."""
    first = len(m.points)
    axis = unit(axis)
    side, over = aim(axis, Z)

    def place(u, v):
        a, b = tau*v, u*pi/2
        rows = 6
        k = (u*rows) % 1
        turn = floor_half(u*rows)
        scale = max(0, cos(9*(a+turn)))
        q = r*cos(b)**.75*(1+.075*(1-k)*(.4+scale))
        return add(at, mul(side, q*cos(a)), mul(over, q*sin(a)), mul(axis, r*.68*sin(b)))

    def floor_half(x):
        return (int(x+1e-6) % 2)*pi/9

    def shade(u, v):
        k = (u*6) % 1
        return tone(color, .74+.42*(1-k)*(.5+.5*cos(9*(tau*v+floor_half(u*6))))+.1*u)
    skin(m, 18 if fine else 12, 54 if r > .02 and fine else 36, place, shade, axis)
    if inside:
        skin(m, 6 if fine else 4, 24 if fine else 16, lambda u, v: add(at, turning_in(side, over, r*.9*cos(u*pi/2)**.8, tau*v), mul(axis, r*.48*sin(u*pi/2))), lambda u, v: tone("c39a6a", .95-.4*u), mul(axis, -1))
        skin(m, 1, 36 if fine else 20, lambda u, v: add(at, turning_in(side, over, r*(1.03-.13*u), tau*v)), lambda u, v: tone("a87d52"), mul(axis, -1))
    if stalk:
        top = add(at, mul(axis, r*.66))
        m.sweep([(top, r*.13, .85), (add(top, mul(axis, r*.2), mul(side, r*.04)), r*.1, 1), (add(top, mul(axis, r*.42), mul(side, r*.14)), r*.12, 1.08)], "6f4a30", 8, over)
    plainly(m, first)


def moss(m, center, reach, count, size=.05):
    """A loose star of moss shoots, for a small accent at a foot or a joint. Wider than about .2 it looks like a succulent."""
    for i in range(count):
        a = i*2.4
        k = .45+.55*((i*.618) % 1)
        plume(m, center, add(center, (reach*k*cos(a), .045+.02*sin(3*a), reach*k*sin(a))), size, MOSS[i % 3], distant=True)


def grass(m, spots, height=.2):
    """Tufts of grass at some (x, z) on the ground. They stay away in the cottage."""
    first = len(m.points)
    for i, (x, z) in enumerate(spots):
        for j in range(5):
            a = i*1.9+j*tau/5
            plume(m, (x, -.02, z), (x+.09*cos(a), height*(.7+.3*sin(3*a+i)), z+.09*sin(a)), .017,
                  ("6f9345", "8fae50", "7da04a")[j % 3], normal=(cos(a), .2, sin(a)), distant=True)
    m.mark("tuft", first)


def cone_scale(m, root, tip, width, color, up):
    """One cone scale: narrow at its root, broad and thick at its lip, with a pale beak in the middle."""
    along = sub(tip, root)
    side = unit((up[1]*along[2]-up[2]*along[1], up[2]*along[0]-up[0]*along[2], up[0]*along[1]-up[1]*along[0]))
    rings = []
    for t, wide, thick, k in ((0, .45, .1, .5), (.5, .86, .14, .72), (.82, 1, .24, 1), (.95, .84, .24, 1.22), (1, .5, .12, 1.36)):
        center = add(root, mul(along, t), mul(up, width*.18*t*t))
        rings.append([m.point(add(center, mul(side, width*wide*cos(b)), mul(up, width*thick*sin(b)*(1+.5*max(0, sin(b))**3))),
                              paint(color, k*(1 if sin(b) > -.2 else .7))) for b in (j*tau/7 for j in range(7))])
    for low, high in zip(rings, rings[1:]):
        m.strip(low, high)
    m.cap(rings[-1])
    beak = add(tip, mul(up, width*.2))
    m.profile(add(beak, (0, -width*.16, 0)), [(0, width*.2, .8), (width*.2, width*.17, 1), (width*.34, width*.03, 1.1)], "d9b184", 5, caps=False)


def pinecone(m, center, size, lean, turn, scales=52, plump=1, pointed=False):
    """Scales overlap in a spiral around a tapering heart. Axis leans away from upright.

    "pointed" closes the last scales over the tip, for cones that are seen from above."""
    axis = unit((sin(lean)*cos(turn), cos(lean), sin(lean)*sin(turn)))
    side = unit((axis[1], -axis[0], 0) if abs(axis[2]) < .9 else (0, axis[2], -axis[1]))
    over = (axis[1]*side[2]-axis[2]*side[1], axis[2]*side[0]-axis[0]*side[2], axis[0]*side[1]-axis[1]*side[0])
    m.sweep([(add(center, mul(axis, size*h)), size*r*plump, .62) for h, r in ((-1, .16), (-.7, .47), (0, .5), (.6, .31), (1, .06))],
            "7a4a2c", 14, side)
    for i in range(scales):
        t = (i+.5)/scales
        a = i*GOLDEN
        h = -.9+1.75*t
        r = .56*plump*(1-abs(2*t-.72)**2*.42)
        out = add(mul(side, cos(a)), mul(over, sin(a)))
        root = add(center, mul(axis, size*h), mul(out, size*.2))
        tip = add(center, mul(axis, size*(h+.2)), mul(out, size*r))
        cone_scale(m, root, tip, size*.25*plump*(40/scales)**.5*(1-.25*t), ("9b6238", "ab6e42", "8d5833")[i % 3], axis)
    if pointed:
        for i in range(8):
            a = i*GOLDEN+1
            out = add(mul(side, cos(a)), mul(over, sin(a)))
            root = add(center, mul(axis, size*.7), mul(out, size*.2))
            tip = add(center, mul(axis, size*(.98+.03*i)), mul(out, size*(.2-.022*i)))
            plume(m, root, tip, size*.15*plump, ("9b6238", "b5774a", "86522f")[i % 3], normal=out, thickness=.4, distant=True)


def blade(m, root, tip, width, color, up=Y, curl=.12, fold=.25, veins=5, teeth=0.0, point=1.0, rows=12, columns=8, heart=.0):
    """A leaf or petal with a pale midrib, side veins and a cupped face. "point" sharpens its tip."""
    along = sub(tip, root)
    length = sqrt(sum(k*k for k in along))
    along = unit(along)
    across = unit(cross(along, up))
    out = cross(across, along)
    base = tone(color)

    def wide(t):
        body = sin(pi*min(1, t**(.62+.1*point)*(.97)+.03))**(.62+.28*point)
        return width*(body+heart*max(0, 1-t*5))

    def place(t, v):
        s = 2*v-1
        saw = 1+teeth*(abs(((t*veins*2.2) % 1)-.5)*2-.5) if teeth and abs(s) > .9 else 1
        w = wide(t)*s*saw
        rise = curl*length*(sin(pi*t*.9)-.55*t*t)+fold*abs(w)+.018*length*sin(7*t+3*s)*abs(s)
        return add(root, mul(along, length*t), mul(across, w), mul(out, rise))

    def shade(t, v):
        s = abs(2*v-1)
        rib = max(0, 1-s*6)
        vein = max(0, cos(tau*(veins*(t-.24*s)))) ** 7*(1-s*.6) if veins else 0
        return mul(base, .86+.13*t+.2*rib+.13*vein*(s > .1)-.1*s*s+.05*wander(root[0]*9, t*2, s))
    sheet(m, rows, columns, place, shade, False, back=.0035)


def turf(m, point, rows, columns, wraps=False, high=.05, clumps=60, seed=0.0, edge=None, fleck=.13):
    """A cushion of moss over a surface: many small domes that have grown together.

    "edge" says how close a place is to the rim, from 0 at the rim to 1 well inside.
    "fleck" is a fine speckle. It shows as stripes on a small piece, so set it to 0 there.
    """
    spots = [((i*.7549+seed) % 1, (i*.5698+seed*.7) % 1, .75+.5*((i*.389) % 1)) for i in range(clumps)]
    e = .01

    def swell(u, v):
        best = 9
        for a, b, k in spots:
            dv = abs(v-b)
            if wraps:
                dv = min(dv, 1-dv)
            best = min(best, ((u-a)**2+dv*dv)/k)
        return sqrt(max(0, 1-best*clumps*.85))

    def place(u, v):
        p = point(u, v)
        n = cross(sub(point(u, min(1, v+e)), point(u, max(0, v-e))), sub(point(min(1, u+e), v), point(max(0, u-e), v)))
        rim = edge(u, v) if edge else 1
        size = sum(k*k for k in n)
        n = mul(n, 1/sqrt(size)) if size > 1e-14 else Y
        return add(p, mul(n, high*(.25+.75*swell(u, v))*min(1, max(-.2, rim))))

    def shade(u, v):
        h = swell(u, v)
        speck = wander(83*u, 71*v, 5)
        return mul(mix(tone("56702f"), tone("9db257"), .2+.6*h+.2*wander(9*u, 7*v, seed)), .94+fleck*speck)
    sheet(m, rows, columns, place, shade, wraps)


def coat(m, first, count, length, width, colors, seed=1, droop=.25, keep=None):
    """Covers every face since "first" with soft little tufts, spread evenly over the surface."""
    rng = random.Random(seed)
    faces = m.faces[first:]
    areas = []
    for a, b, c in faces:
        n = cross(sub(m.points[b], m.points[a]), sub(m.points[c], m.points[a]))
        areas.append(sqrt(sum(v*v for v in n)))
    whole, reached, spread = sum(areas), 0, []
    for face, area in zip(faces, areas):
        reached += area/whole*count
        spread += [face]*(int(reached)-len(spread))
    for i, (a, b, c) in enumerate(spread):
        u, v = rng.random(), rng.random()
        if u+v > 1:
            u, v = 1-u, 1-v
        p = add(m.points[a], mul(sub(m.points[b], m.points[a]), u), mul(sub(m.points[c], m.points[a]), v))
        n = unit(cross(sub(m.points[b], m.points[a]), sub(m.points[c], m.points[a])))
        if keep and not keep(p, n):
            continue
        k = rng.uniform(.75, 1.25)
        lean = add(n, (rng.uniform(-.4, .4), rng.uniform(-.4, .4)-droop, rng.uniform(-.4, .4)))
        clump(m, p, n, unit(lean), length*k, width*k, colors[i % len(colors)])


def clump(m, p, normal, way, length, width, color):
    """One soft tuft with four sides, for coat()."""
    side = unit(cross(normal, X if abs(normal[0]) < .8 else Y))
    over = cross(normal, side)
    rings = []
    for along, wide, shade in ((-.3, .8, .8), (.45, 1, .98)):
        middle = add(p, mul(normal, along*length*.6), mul(way, along*length*.4))
        rings.append([m.point(add(middle, mul(side, width*wide*cos(j*tau/4)), mul(over, width*wide*sin(j*tau/4))), paint(color, shade)) for j in range(4)])
    tip = m.point(add(p, mul(way, length)), paint(color, 1.1))
    # Which way around the rings go does not depend on the direction, because side and over follow it.
    for j in range(4):
        a, b = rings[0][j-1], rings[0][j]
        c, d = rings[1][j], rings[1][j-1]
        m.faces.extend([(a, b, c), (c, d, a), (rings[1][j-1], rings[1][j], tip)])


def moss_pad(m, center, radii, count, seed, length=.034, width=.0145):
    """A deep cushion of moss."""
    first = len(m.faces)

    def lumps(p, a, row, tint):
        k = 1+.09*sin(3*a+seed)+.05*sin(5*a+2*seed)
        return (center[0]+(p[0]-center[0])*k, p[1], center[2]+(p[2]-center[2])*k*radii[2]/radii[0]), tint
    m.profile(center, [(-.02, radii[0]*.96, .6), (radii[1]*.3, radii[0], .8), (radii[1]*.65, radii[0]*.83, .95), (radii[1]*.9, radii[0]*.5, 1), (radii[1], radii[0]*.04, 1.05)], MOSS[0], 22, deform=lumps, caps=False)
    coat(m, first, count, length, width, MOSS, seed)


def spray(m, root, way, size, count=5, colors=BLADES, seed=0):
    """A spray of bamboo leaves."""
    way = unit(way)
    for i in range(count):
        a = seed+i*GOLDEN
        tip = add(root, mul(way, size*(.7+.3*sin(i*2+seed))), (size*.55*cos(a), size*(.12-.4*((i*.38) % 1)), size*.55*sin(a)))
        plume(m, root, tip, size*.11, colors[i % 3], normal=unit((.2*cos(a), 1, .2*sin(a))), distant=True)


def stalk(m, a, b, color, r=.0075):
    """One straw, a little bent."""
    middle = add(mul(add(a, b), .5), (0, .006, 0))
    m.sweep([(a, r*.9, .8), (middle, r, 1), (b, r*.85, 1.12)], color, 5, Y if abs(unit(sub(b, a))[1]) < .8 else X)


def leaf(m, root, out, long, color, lean=0.0):
    """A pointed leaf folded along its middle, in few points."""
    out = unit(out)
    side = unit(cross(out, Y if abs(out[1]) < .9 else X))
    up = unit(cross(side, out))
    side, up = add(mul(side, cos(lean)), mul(up, sin(lean))), add(mul(up, cos(lean)), mul(side, -sin(lean)))
    dark, light = tone(color, .72), tone(color, 1.12)
    for way in (1, -1):
        lift = .002*way
        rib = [m.point(add(root, mul(out, long*t), mul(up, lift-.1*long*t*t)), c) for t, c in ((0, dark), (.45, tone(color)), (1, light))]
        for s in (-1, 1):
            rim = [m.point(add(root, mul(out, long*t), mul(side, s*long*w), mul(up, lift+long*h)), c) for t, w, h, c in ((.2, .24, .07, tone(color, .9)), (.55, .3, .05, light))]
            for f in ((rib[0], rib[1], rim[0]), (rim[0], rib[1], rim[1]), (rib[1], rib[2], rim[1])):
                m.faces.append(f if s*way < 0 else f[::-1])


def leafy(m, p, out, long, count, colors, start=0):
    """A few leaves around one point of a stem that lean "out". Cheap enough to cover a pergola with."""
    side, over = aim(unit(out))
    for i in range(count):
        a = start+i*2.4
        way = add(mul(unit(out), .55), mul(side, cos(a)), mul(over, sin(a)))
        leaf(m, p, way, long*(.75+.35*((i*.618+start*.3) % 1)), colors[(i+int(start)) % len(colors)], .5*sin(a*3))


def trailing(m, path, count, long=.075, seed=0, colors=LEAF):
    """A stem that hangs over the rim, with leaves along it."""
    line = bend(path, 5)
    rod(m, line, .006, "6b8745", 5, curve=False)
    for i in range(count):
        t = (i+.6)/count*(len(line)-1)
        k = int(t)
        j = min(k+1, len(line)-1)
        p = add(mul(line[k], 1-t+k), mul(line[j], t-k))
        a = i*2.4+seed
        leafy(m, p, (cos(a), .2, sin(a)), long*(1.1-.4*i/count), 2, colors, i+seed)


def ear(m, at, way, size, color=STRAW[1], pairs=6):
    """An ear of grain with short whiskers."""
    way = unit(way)
    side = unit(cross(way, Z if abs(way[2]) < .8 else X))
    over = cross(side, way)
    for i in range(pairs):
        for s in range(3):
            a = s*tau/3+i*.9
            out = add(mul(side, cos(a)), mul(over, sin(a)))
            root = add(at, mul(way, size*i/pairs*.8))
            plume(m, root, add(root, mul(way, size*.26), mul(out, size*.1)), size*.075, (color, STRAW[0], STRAW[3])[(i+s) % 3], normal=out, thickness=.7, distant=True)
    for s in range(3):
        a = s*tau/3
        root = add(at, mul(way, size*.8))
        m.sweep([(root, size*.018, .9), (add(root, mul(way, size*.42), mul(side, size*.13*cos(a)), mul(over, size*.13*sin(a))), size*.004, 1.1)], STRAW[1], 4, out)


def acorn(m,at,r,color):
    """A turned finial: a scaly cup below and a smooth nut above, worn pale along its shoulder."""
    x,y,z = at
    def scales(p,a,i,tint):
        k = 1+.05*abs(sin(5*a+(i%2)*pi/2))
        return (x+(p[0]-x)*k,p[1],z+(p[2]-z)*k),mul(tint,.82+.3*abs(sin(5*a+(i%2)*pi/2)))
    m.profile(at,[(0,r*.6,.75),(r*.12,r*.95,.9),(r*.3,r*1.08,1),(r*.48,r*1.08,1.05),(r*.56,r*.98,1.1),(r*.56,r*.82,.7)],"8a5a38",30,deform=scales)
    m.profile(at,[(r*.5,r*.86,.75),(r*.8,r*.9,1),(r*1.15,r*.76,1.08),(r*1.42,r*.46,1.14),(r*1.55,r*.16,1.2),(r*1.72,r*.07,1.05),(r*1.78,r*.02,1)],color,24)


def apple(m, at, r, tone=BRICK, leaf=1):
    """Five soft shoulders around a dimple, streaked from the stalk and blushed on its sunny side."""
    x, y, z = at
    blush = paint("f6c36a")

    def skin(p, a, i, tint):
        high = (p[1]-y)/r
        lobe = 1+.035*cos(5*a)*(.5+abs(high))
        streak = max(0, sin(13*a+3*sin(3*a)))**3*max(0, high+.2)
        pale = min(.6, .3*streak+.45*max(0, cos(a-1.1))**4*max(0, 1-abs(high-.1)))
        tone_ = add(mul(tint, 1-pale), mul(blush, pale))
        return (x+(p[0]-x)*lobe, p[1], z+(p[2]-z)*lobe), tone_
    m.profile(at, [(r*h, r*w, k) for h, w, k in finer(
                   [(-.8, .1, .6), (-.88, .24, .72), (-.9, .4, .78), (-.78, .66, .86), (-.5, .87, .93), (-.15, .98, .98), (.2, 1, 1.02),
                    (.52, .92, 1.08), (.76, .73, 1.12), (.87, .5, 1.1), (.86, .33, 1), (.76, .16, .8), (.64, .05, .62)], 2)], tone, 36, deform=skin)
    m.sweep([(add(at, (0, r*.6, 0)), r*.05, .8), (add(at, (r*.03, r*.95, 0)), r*.05, .95), (add(at, (r*.12, r*1.22, 0)), r*.06, 1.05), (add(at, (r*.17, r*1.38, 0)), r*.085, 1.2)], OAK, 9)
    plume(m, add(at, (.05*r, r*.98, 0)), add(at, (.98*r*leaf, r*1.36, .05*r)), r*.33*leaf, MINT if leaf > 1 else JADE, Z)


def strawberry(m, at, size, facing=Z, fine=False):
    """A ripe strawberry that hangs from "at". Use "fine" for all new ones: a plump, smooth body with its seeds set in."""
    if fine:
        return ripe_strawberry(m, at, size)
    m.profile(add(at, (0, -size*1.25, 0)), [(0, size*.05, .85), (size*.12, size*.3, .92), (size*.5, size*.68, 1), (size*.95, size*.82, 1.03), (size*1.2, size*.6, 1), (size*1.27, size*.1, .95)], "cf3f38", 14)
    for i in range(5):
        a = i*tau/5
        plume(m, at, add(at, (size*.75*cos(a), -size*.12, size*.75*sin(a))), size*.22, LEAF[2], normal=Y, distant=True)
    for i in range(12):
        a = i*GOLDEN
        h = .25+.75*((i+.5)/12)
        r = size*(.78 if h > .55 else .42+.6*h)
        ball(m, add(at, (r*cos(a), size*(-1.25+1.0*h), r*sin(a))), (size*.055, size*.08, size*.055), "f3d27a", 0)


def ripe_strawberry(m, at, size):
    """strawberry() with "fine". Small ones take fewer triangles."""
    first, near = len(m.points), size > .06
    rows = finer([(0, .03, .82), (.05, .19, .88), (.18, .38, .93), (.46, .62, .98), (.8, .77, 1.02), (1.08, .76, 1.04), (1.28, .6, 1.04), (1.39, .34, .98), (1.37, .04, .85)], 3 if near else 1)
    foot = add(at, (0, -size*1.36, 0))
    m.profile(foot, [(size*h, size*r, k) for h, r, k in rows], "cf3f38", 26 if near else 16)
    count = 24 if near else 13
    for i in range(count):
        a, h = i*GOLDEN, .16+1.0*(i+.5)/count
        # The seed sits on the outline itself, a little sunk.
        r = next(p[1]+(q[1]-p[1])*(h-p[0])/(q[0]-p[0]) for p, q in zip(rows, rows[1:]) if p[0] <= h <= q[0])
        ball(m, add(foot, (size*(r-.012)*cos(a), size*h, size*(r-.012)*sin(a))), (size*.034, size*.055, size*.034), "f3d27a", 0)
    for i in range(6):
        a = i*tau/6+.2*sin(3*i)
        k = 1+.1*sin(2.3*i)
        plume(m, add(at, (0, size*.03, 0)), add(at, (size*.68*k*cos(a), -size*.07, size*.68*k*sin(a))), size*.2, LEAF[i % 3], normal=Y, distant=not near)
    m.sweep([(at, size*.05, .85), (add(at, (size*.02, size*.16, 0)), size*.045, 1), (add(at, (size*.08, size*.3, 0)), size*.06, 1.1)], LEAF[0], 7, X)
    plainly(m, first)


def ivy_leaf(m, root, out, size, seed=0, colors=("4b7548", "5e8450", "6d935a")):
    """One ivy leaf that hangs from "root" and faces "out": five lobes, with pale veins that meet at its stem."""
    first = len(m.points)
    out = unit(out)
    down = unit(add((0, -1, 0), mul(out, .35), (.4*sin(seed*2.4), 0, .4*cos(seed*1.7))))
    side = unit(cross(down, out))
    face = cross(side, down)
    # Around the leaf, as (down, sideways). Every other point is the end of a lobe, and has a vein.
    turns = [(-.12, 0), (-.27, .4), (.03, .52), (.26, .86), (.5, .5), (1.15, 0), (.5, -.5), (.26, -.86), (.03, -.52), (-.27, -.4)]
    fine, n = 6 if size > .06 else 2, len(turns)
    edge = []
    for i in range(n):
        a, b, c, d = (turns[(i+k) % n] for k in (-1, 0, 1, 2))
        for k in range(fine):
            t = k/fine
            edge.append(tuple(.5*(2*q+(r-p)*t+(2*p-5*q+4*r-s)*t*t+(3*q-p-3*r+s)*t**3) for p, q, r, s in zip(a, b, c, d)))
    m.cord([root, add(root, mul(out, size*.4))], size*.045, "7d6a48", 6, X if abs(out[0]) < .8 else Y)
    at = add(root, mul(out, size*.42))
    base, vein = tone(colors[seed % len(colors)]), tone("b5c48a")
    for back in (False, True):
        def spot(x, y, k, pale):
            rise = .16*k*(1-k)-.17*abs(y)-.1*max(0, x)**2-(.02 if back else 0)
            color = mul(base, .72) if back else mul(mix(base, vein, pale), .9+.14*k*(1-pale))
            return m.point(add(at, mul(down, size*x), mul(side, size*y), mul(face, size*rise)), color)
        rings = []
        for k in ((.12, .35, .6, .82, 1) if size > .06 else (.45, 1)):
            rings.append([spot(x*k, y*k, k, .75*(1-.75*k) if j % fine == 0 and (j//fine) % 2 else 0) for j, (x, y) in enumerate(edge)])
        middle = spot(0, 0, 0, .6)
        faces = [(middle, rings[0][j-1], rings[0][j]) for j in range(len(edge))]
        for low, high in zip(rings, rings[1:]):
            for j in range(len(edge)):
                faces += [(low[j-1], high[j-1], high[j]), (high[j], low[j], low[j-1])]
        m.faces.extend([f[::-1] for f in faces] if back else faces)
    plainly(m, first)


def ivy(m, root, out, size, seed):
    """An older ivy leaf, flat and with its dark side out. Kept for the pieces that have it. Use ivy_leaf()."""
    out = unit(out)
    down = unit(add((0, -1, 0), mul(out, .35), (.4*sin(seed*2.4), 0, .4*cos(seed*1.7))))
    side = unit(cross(down, out))
    face = cross(side, down)
    shape = [(-.12, 0), (-.3, .42), (.02, .62), (.2, .95), (.45, .5), (.72, .44), (1.15, 0), (.72, -.44), (.45, -.5), (.2, -.95), (.02, -.62), (-.3, -.42)]
    color = ("4f7446", "5e8450", "6d935a")[seed % 3]
    first = len(m.points)
    m.cord([root, add(root, mul(out, size*.4))], size*.05, "7d6a48", 5, X if abs(out[0]) < .8 else Y)
    at = add(root, mul(out, size*.42))
    for flip in (False, True):
        mid = m.point(add(at, mul(down, size*.3), mul(face, size*(.1 if not flip else .09))), paint(color, 1.12 if not flip else .7))
        ids = [m.point(add(at, mul(down, size*x), mul(side, size*y), mul(face, -size*.18*abs(y)-(size*.01 if flip else 0))), paint(color, .92 if not flip else .7)) for x, y in shape]
        for i in range(len(ids)):
            m.faces.append((ids[i-1], ids[i], mid) if flip else (ids[i], ids[i-1], mid))
    plainly(m, first)


def shelf_fungus(m, a, r, y, w):
    """A bracket of turkey tail, in bands."""
    way = (cos(a), 0, sin(a))
    side = (-sin(a), 0, cos(a))
    last = None
    for k, tone in ((.05, "7a5a44"), (.35, "a9764a"), (.55, "6d5145"), (.78, "c79a5e"), (1, "f1dfb5"), (.97, "e8d3a6"), (.2, "cbb48a")):
        under = k in (.97, .2)
        ring = []
        for i in range(15):
            t = pi*i/14
            q = w*k*(1+.05*sin(5*t))
            ring.append(m.point(add(mul(way, r-.012+q*.8*sin(t)), mul(side, q*cos(t)), (0, y+.012*(1-k)-(.012 if under else 0)+.010*sin(t)*k, 0)), paint(tone)))
        if last:
            for i in range(14):
                m.faces.extend([(last[i], ring[i], ring[i+1]), (last[i], ring[i+1], last[i+1])])
        last = ring


def petal(m, at, a, low, high, length, width, color, tip, cup=.35, rows=10, columns=6, point=.8, thick=.004, veins=.1, base=None, warm=.35):
    """One petal that leaves "at" at the slope "low" and ends at the slope "high", both in radians."""
    out = around(a)
    side = cross(out, Y)
    line, r, h = [], 0, 0
    for i in range(rows*2+1):
        e = low+(high-low)*i/(rows*2)
        line.append((r, h, e))
        r += length/(rows*2)*cos(e)
        h += length/(rows*2)*sin(e)

    def place(t, v):
        k = min(rows*2-1e-6, t*rows*2)
        i = int(k)
        (r0, h0, e), (r1, h1, _) = line[i], line[i+1]
        r_, h_ = r0+(r1-r0)*(k-i), h0+(h1-h0)*(k-i)
        s = 2*v-1
        w = width*sin(pi*(.05+.945*t**.8))**point
        up = add(mul(out, -sin(e)), mul(Y, cos(e)))
        return add(at, mul(out, r_), (0, h_, 0), mul(side, w*s), mul(up, w*cup*s*s))

    def shade(t, v):
        s = abs(2*v-1)
        q = mix(tone(base or color), tone(color), smooth(0, warm, t))
        q = mix(q, tone(tip), smooth(.45, 1, t)*.85)
        return mul(q, .95+.1*t+veins*max(0, cos(9*pi*s*(1-.3*t)))**3*(1-t)-.05*(s < .1))
    sheet(m, rows, columns, place, shade, False)
    # The outside is nearly as bright, for light falls through it.
    under = lambda t, v: add(place(t, v), mul(add(mul(out, sin(line[round(t*rows*2)][2])), mul(Y, -cos(line[round(t*rows*2)][2]))), thick*sin(pi*min(1, .1+.85*t))))
    sheet(m, rows, columns, lambda t, v: under(t, 1-v), lambda t, v: mul(shade(t, 1-v), 1.02), False)


def lily_pad(m, at, r, turn, seed=0.0, notch=.2):
    """A round leaf with its slit, and a rim that turns up a little."""
    first = len(m.points)

    def place(u, v, shift=0.0):
        a = turn+notch+(tau-2*notch)*v
        lip = smooth(.8, 1, u)
        q = r*u*(1+.025*sin(5*a+seed)+.015*sin(9*a))*(1-.05*smooth(.06, 0, min(v, 1-v))*u)
        rib = max(0, cos(7*(a-turn)))**12*u*(1-u*.6)
        return add(at, around(a, q, .009*sin(2*a+seed)*u*u+.016*lip-.006*(1-u)-shift-.0035*rib))

    def green(u, v):
        a = turn+notch+(tau-2*notch)*v
        rib = max(0, cos(7*(a-turn)))**10*(1-u*.55)
        q = mix(tone("5f8a4a"), tone("7fa656"), .5+.5*wander(4*u*cos(a)+seed, 1, 4*u*sin(a)))
        q = mix(q, tone("a8c274"), .55*rib+.45*exp(-u*9))
        return mul(mix(q, tone("a8604a"), .7*smooth(.9, 1, u)), 1.02)
    skin(m, 9, 44, place, green, Y, False)
    skin(m, 5, 44, lambda u, v: place(u, v, .009*(1-.4*u)), lambda u, v: tone("a0665a", .82), (0, -1, 0), False)
    skin(m, 1, 44, lambda u, v: place(1, v, .0054*u), lambda u, v: tone("a8604a", .95), ("heart", at), False)
    for v in (0, 1):
        skin(m, 9, 1, lambda u, w: place(u, v, .009*(1-.4*u)*w), lambda u, w: tone("8a7a4a", .9), around(turn), False)
    clean(m, first)
