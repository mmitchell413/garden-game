"""Build Cottage Hollow from the garden kit. Run python tools/models/cottage.py."""
from math import cos, exp, hypot, log, sin, pi, tau
from random import Random

from garden_kit import MARKINGS, Model, OUT, X, Y, Z, O, add, mul, sub, cross, unit, paint

rng = Random(31)
rand = rng.uniform
stone = ("d8c3a0", "e2d0b0", "cbb291", "c3ae92", "dcc7a0", "cfbd9c")
oak = "925334"
sage = "81906b"


class Relief(Model):
    """Work in a wall or roof plane. Depth runs towards the viewer."""
    def __init__(self):
        super().__init__()
        self.normals = {}
        # Where each slab begins, and how thick it is.
        self.boards = []
        self.plane()

    def plane(self, origin=O, u=X, v=Y):
        self.origin, self.u, self.v, self.n = origin, u, v, cross(u, v)

    def pos(self, x, y, z):
        return add(self.origin, mul(self.u, x), mul(self.v, y), mul(self.n, z))

    def surface_uv(self, first, region, x, y, width, height):
        """Map a whole part in its own plane, including the rounded edges."""
        for i in range(first,len(self.points)):
            p = add(self.points[i],mul(self.origin,-1))
            u = sum(a*b for a,b in zip(p,self.u))
            v = sum(a*b for a,b in zip(p,self.v))
            # Store a stable per-board offset in the vertical coordinate.
            # The shader unpacks it before mapping knots onto each plank.
            seed = round((x+1.3)*17) if region in (32,36) else 0
            self.regions[i] = (region+(u-x)/width,(v-y)/height+4*seed)

    def slab(self, outline, back, front, color, bevel=.02, closed=False, tilt=0, exposed=None):
        """A board with a painted face, softly rolled at its rim and, when closed, at its back."""
        count = len(outline)
        cx, cy = (sum(c)/count for c in zip(*outline))
        if exposed is None:
            outline = self.softened(outline, bevel)
        deep = min(bevel, .42*(front-back))
        # Depth, how far inside the outline, and its shade.
        rows = [(back, 0, .63), (front, bevel, 1)] if exposed is not None else [
            (back, bevel*.8 if closed else 0, .7), (back+deep*.7, 0, .8), (front-deep, 0, .93),
            (front-deep*.3, bevel*.32, 1.04), (front, bevel, 1)]
        self.boards.append((len(self.points), front-back))
        rings = []
        for depth, inset, shade in rows:
            ring = []
            for x, y in outline:
                dx, dy = x-cx, y-cy
                edge = add(mul(self.u, dx), mul(self.v, dy))
                length = max((dx*dx+dy*dy)**.5, 1e-6)
                p = self.pos(x, y, depth-(tilt*dy if depth > front-deep*.5 else 0))
                i = self.point(add(p, mul(edge, -min(inset, .45*length)/length)), paint(color, shade+(.11*dy/length if shade >= 1 else 0)))
                if depth == front:
                    self.normals[i] = add(self.n, mul(edge, .44/length))
                ring.append(i)
            rings.append(ring)
        if exposed is None:
            for low, high in zip(rings, rings[1:]):
                self.strip(low, high)
        else:
            rear, face = rings
            for i in exposed:
                self.faces.extend([(rear[i-1],rear[i],face[i]),(face[i],face[i-1],rear[i-1])])
            # Discarded sides do not contribute a normal.
            for i in rear:
                self.normals[i] = mul(self.n,-1)
        if closed:
            self.cap(rings[0][::-1])
        self.cap(rings[-1])

    @staticmethod
    def softened(outline, bevel):
        """Round off each sharp corner. Outlines with many points are curves already."""
        if len(outline) > 11:
            return outline
        out = []
        for i, p in enumerate(outline):
            a, b = outline[i-1], outline[(i+1) % len(outline)]
            la, lb = hypot(a[0]-p[0], a[1]-p[1]), hypot(b[0]-p[0], b[1]-p[1])
            if min(la, lb) < 1e-6:
                out.append(p)
                continue
            u, v = ((a[0]-p[0])/la, (a[1]-p[1])/la), ((b[0]-p[0])/lb, (b[1]-p[1])/lb)
            if u[0]*v[0]+u[1]*v[1] < -.85:
                out.append(p)
                continue
            r = min(1.3*bevel, .33*la, .33*lb)
            for k in (0, .5, 1):
                f, g = r*(1-k)**2, r*k*k
                out.append((p[0]+u[0]*f+v[0]*g, p[1]+u[1]*f+v[1]*g))
        return out

    def tile(self, p, slope, up, half, length, tint, thick=.012):
        """One shingle with a rounded foot at p. It lies up the slope from there."""
        across = unit(cross(slope, up))
        outline = [(-half*.94, -length), (half*.94, -length), (half*.96, -length*.2), (half*.72, -length*.04), (0, .004),
                   (-half*.72, -length*.04), (-half*.96, -length*.2)]
        low, high = [], []
        for x, y in outline:
            q = add(p, mul(across, x), mul(slope, y))
            lift = thick*(1+y/length)
            low.append(self.point(add(q, mul(up, lift-thick)), mul(tint, .55)))
            high.append(self.point(add(q, mul(up, lift+thick), mul(slope, -.003)), mul(tint, .86+.24*(1+y/length))))
        self.strip(low, high)
        self.cap(high)

    def tiles(self, eave, head, rows, count, colors, thick=.011):
        """Shingles over one side of a roof, from its eave to its head. Both are pairs of corners,
        left to right as seen from outside, and a hip narrows them towards the head."""
        def at(u, v):
            low = add(mul(eave[0], 1-u), mul(eave[1], u))
            return add(mul(low, 1-v), mul(add(mul(head[0], 1-u), mul(head[1], u)), v))
        slope = unit(sub(at(.5, 0), at(.5, 1)))
        up = unit(cross(sub(eave[1], eave[0]), mul(slope, -1)))
        tall = hypot(*sub(at(.5, 0), at(.5, 1)))
        wide = hypot(*sub(eave[1], eave[0]))
        for j in range(rows):
            v = j/rows
            here = hypot(*sub(at(1, v), at(0, v)))
            n = max(1, round(count*here/wide))
            edges = [0]+[(i+(.5 if j % 2 else 0)+.12*sin(i*5.1+j*2.3))/n for i in range(0 if j % 2 else 1, n)]+[1]
            for i, (a, b) in enumerate(zip(edges, edges[1:])):
                k = i*4.1+j*2.7+rows
                tint = mul(paint(colors[(i*2+j) % len(colors)]), .94+.12*sin(k*2.3))
                self.tile(add(at((a+b)/2, v), mul(slope, .014+.006*sin(k))), slope, up, here*(b-a)/2*1.01,
                          tall/rows*1.42, tint, thick)

    def plain(self):
        """Nothing so far is wood, whatever its color says."""
        for i in range(len(self.points)):
            self.regions.setdefault(i, (0, 0))

    def grain(self):
        """Mark every wooden part that has no mark yet with the way its grain should run: along it."""
        parent = list(range(len(self.points)))

        def find(i):
            while parent[i] != i:
                parent[i] = parent[parent[i]]
                i = parent[i]
            return i
        for a, b, c in self.faces:
            parent[find(a)] = find(b)
            parent[find(b)] = find(c)
        parts = {}
        for i in range(len(self.points)):
            if i not in self.regions:
                parts.setdefault(find(i), []).append(i)
        thick = dict(self.boards)
        for part in parts.values():
            if len(part) < 8:
                continue
            size = [max(self.points[i][k] for i in part)-min(self.points[i][k] for i in part) for k in range(3)]
            order = sorted(size)
            r, g, b = (sum(self.colors[i][k] for i in part)/len(part) for k in range(3))
            brown = r > g > b and .1 < (g-b)/max(r-b, .001) < .74 and .28 < (r-b)/r < .88 and r < .9
            board = thick.get(part[0], 0) > .02
            if order[2] < .11 or order[2] < 1.45*order[1] or order[1] < .03 or not (brown or board):
                continue
            middle = [sum(self.points[i][k] for i in part)/len(part) for k in range(3)]
            seed = (middle[0]*1.7+middle[1]*2.3+middle[2]*3.1) % 1
            for i in part:
                self.regions[i] = (MARKINGS[("board", "upright", "lengthwise")[size.index(order[2])]], seed)

    def block(self, x, y, w, h, back, front, color, r=.035, **kw):
        a, b = w/2, h/2
        if min(w,h) < .135:
            self.slab([(x-a,y-b),(x+a,y-b),(x+a,y+b),(x-a,y+b)],back,front,color,r*.36,**kw)
            return
        r = min(r, a*.8, b*.8)
        shape = [(-a+r,-b),(a-r,-b),(a,-b+r),(a,b-r),
                 (a-r,b),(-a+r,b),(-a,b-r),(-a,-b+r)]
        self.slab([(x+i,y+j) for i,j in shape], back, front, color, r*.48, **kw)

    def mound(self, outline, rim, center, peak, color, shade=.78):
        # Bias normals towards the crown to soften the silhouette in sunlight.
        x, y = center
        tip = self.point(self.pos(x,y,peak), paint(color,1.07))
        self.normals[tip] = self.n
        ring = []
        for a,b in outline:
            i = self.point(self.pos(a,b,rim), paint(color,shade+.09*(b-y)))
            self.normals[i] = add(self.n,mul(unit(add(mul(self.u,a-x),mul(self.v,b-y))),.68))
            ring.append(i)
        for i in range(len(ring)):
            self.faces.append((ring[i-1],ring[i],tip))

    def finish(self, name):
        self.save("cottage/"+name, normal_overrides=self.normals)


def masonry():
    m = Relief()
    m.plane((-3.6,0,0), (0,0,-1), Y)
    m.slab([(-2.5,-.45),(2.5,-.45),(2.5,3.14),(0,5.42),(-2.5,3.14)],
           0, 7.2, "dfc7a6", 0, closed=True)
    for side in range(4):
        a = side*pi/2
        end = side % 2
        width, depth = (2.5,3.6) if end else (3.6,2.5)
        m.plane((sin(a)*depth,0,cos(a)*depth), (cos(a),0,-sin(a)))
        for row in range(13 if end else 7):
            y = .12+row*.42
            reach = min(width+.055, (5.38-y)/.92)
            count = max(1, round(reach*2/rand(.56,.82)))
            x = -reach
            for j in range(count):
                right = reach if j == count-1 else -reach+2*reach*(j+1)/count+rand(-.115,.115)
                w, h = (right-x)*.477, rand(.18,.204)
                c, b = (x+right)/2, y+rand(-.021,.021)
                # Unequal corners and a narrow band of lime mortar between stones.
                r = min(w*.54,.092+.034*sin(13*c+row))
                shape = [(-w+r,-h),(w-r,-h),(w,-h+.09),(w,h-.085),
                         (w-r,h),(-w+r,h),(-w,h-.09),(-w,-h+.08)]
                start = len(m.points)
                m.mound([(c+i+rand(-.021,.021),b+k+rand(-.02,.02)) for i,k in shape],
                       -.002,(c,b),rand(.047,.079),rng.choice(stone),.92)
                m.surface_uv(start,48,c,b,2*w,2*h)
                x = right

    # Chimney courses, projecting cap, hollow clay flues and doorstep.
    m.plane((-2.1,0,-.7), X, (0,0,-1))
    for i in range(7):
        m.block(rand(-.023,.023),0,.98,.96,4.2+.31*i,4.535+.31*i,rng.choice(stone),.105,closed=True)
    m.block(0,0,1.2,1.18,6.34,6.6,"b28769",.1,closed=True)
    for x in (-2.3,-1.9):
        m.profile((x,6.58,-.7), [(0,.16,.65),(.29,.133,1),(.31,.174,.9),(.405,.176,1.1),
                                (.42,.119,1),(.33,.11,.25)], "bb6442", 12)
    m.plane((0,0,3.03), X, (0,0,-1))
    m.block(0,0,1.79,.99,-.1,.16,"dfbc96",.16)
    m.finish("fieldstone")


def moss_carpet(m, uv, patches):
    """Sample all tufts on one surface so overlaps share colour, height and normals."""
    samples = {}
    # Cover the ridge, gables and eaves with one extra row around the fringe.
    step = .2156
    columns, bottom, top = 20, -23, 1
    for i in range(-columns, columns+1):
        for j in range(bottom, top+1):
            x, y = i*step, j*step
            total, tint = 0, O
            for cx, cy, width, length, skew, color in patches:
                v = (y-cy)/length
                u = (x-cx-skew*v)/width
                # Log-sum-exp rounds the valleys between neighbouring domes.
                weight = exp(7*(.80-hypot(u, v)))
                total += weight
                tint = add(tint, mul(color, weight))
            inside = log(total)/7
            rise = min(1, max(0, inside+.12))
            height = .136 + .143*(1-(1-rise)**2) + .012*sin(7*x+3*y)*cos(11*y)
            samples[i,j] = (inside, height, mul(tint, (.77+.26*rise)/total))

    vertices = {}

    def vertex(key):
        if key not in vertices:
            i, j = key
            inside, height, tint = samples[key]
            vertices[key] = m.point(m.pos(i*step, j*step, height), tint)
            uv.append((min(1, max(0, .5+.55*inside)), (j-bottom)/(top-bottom)))
        return vertices[key]

    for i in range(-columns, columns):
        for j in range(bottom, top):
            a, b, c, d = (i,j), (i+1,j), (i+1,j+1), (i,j+1)
            for triangle in ((a,b,c), (a,c,d)):
                # Retain a margin for the shader's irregular outer fringe.
                if max(samples[k][0] for k in triangle) > -.2:
                    m.faces.append(tuple(vertex(k) for k in triangle))


def shingle(width, height, phase):
    # A broad, uneven lower lip. Keep the overlap at the head of the tile.
    kick = .026*sin(phase*4.9)
    wear = .067*cos(phase*8.3)
    return [(0,.119+kick),((.19+wear)*width,.013+kick),((.76+wear)*width,-.011-kick),
            (width,.103-kick),(width,height),(0,height)]


def roof():
    m = Relief()
    moss, uv = Relief(), []
    slope = unit((0,2.97,3.24))
    for side in (-1,1):
        m.plane((0,5.46,0), (side,0,0), (0,slope[1],-side*slope[2]))
        moss.plane(m.origin, m.u, m.v)
        patches = []
        m.block(0,-2.16,8.12,4.44,-.15,.015,"69402e",.07,closed=True)
        m.block(0,-4.32,8.2,.2,-.23,.05,oak,.055,closed=True)
        for x in (-3.99,3.99):
            m.block(x,-2.18,.22,4.55,-.25,.06,oak,.06,closed=True)
        for row in range(9):
            x = -4.19
            while x < 4.18:
                w = rand(.75,.99) if x > -4 else (.51 if row%2 else .78)
                if x+w > 3.76:
                    w = 4.19-x
                y = -4.37+row*.49+rand(-.038,.038)
                tile = shingle(w,.69,x+row*1.37)
                color = rng.choice(("68646a","73685f","625d61","827671","756e6b","766961"))
                border = row == 0 or x == -4.19 or x+w >= 4.18
                start = len(m.points)
                m.slab([(x+i,y+j) for i,j in tile],.006,.119+.009*sin(x*8+row),color,.03,
                       tilt=.185,closed=border,exposed=None if border else (0,1,2,3,4))
                m.surface_uv(start,44,x+w/2,y+.345,w,.69)
                # Moss grows in connected islands and spills past the lower lip.
                if sin(x*2.1+row*.55)+cos(row*1.32-x*.6)+rand(-.6,.6) > -.02 or (row == 0 and sin(2*x) > -.42):
                    for k in range(rng.choice((1,1,2))):
                        size = rand(.26,.44)
                        cx, cy = x+rand(.175,w-.175), y+rand(.1,.39)
                        color = rng.choice(("82903c","a3a343","748337","96953e"))
                        limit = 4.16 - size*1.98
                        cx = min(limit, max(-limit, cx))
                        cy = min(cy, -.84*size)
                        phase = cx*13 + cy*9
                        patches.append((cx, cy, size*(1.66+.21*cos(phase)),
                                        size*(1.36+.22*cos(phase)), size*.34*sin(phase), paint(color)))
                x += w
        moss_carpet(moss, uv, patches)
    for i in range(13):
        m.profile((-4.26+i*.65,5.52,0),[(0,.21,.77),(.055,.25,1),(.7,.21,.95)],
                  "77646a",7,axis=X,ref=Y)
    m.finish("slate")
    moss.save("cottage/moss", uv=uv)


def arch(m, r, base, spring, depth, color):
    shape = [(-r,base),(r,base)]
    for i in range(17):
        a = i*pi/16
        shape.append((r*cos(a),spring+r*sin(a)))
    if color == "ffffff":
        m.cap([m.point(m.pos(x,y,depth),paint(color)) for x,y in shape])
    else:
        m.slab(shape, .048, depth, color, .008)


def surround(m, r, base, spring):
    arch(m,r+.12,base,spring,.156,"67402d")
    arch(m,r+.059,base,spring,.195,"b06c3c")
    for i in range(11):
        a,b = i*pi/11+.009,(i+1)*pi/11-.009
        outer = r+(.32 if i==5 else rand(.245,.276))
        m.slab([(d*cos(t),spring+d*sin(t)) for t,d in
                ((a,r+.102),(a,outer),(b,outer),(b,r+.102))],
               .064,.225,rng.choice(stone),.018)
    for side in (-1,1):
        height = (spring-base)/4
        for i in range(4):
            x,y = side*(r+.187),base+(i+.5)*height
            h = height*.47
            m.slab([(x-.086,y-h),(x+.086,y-h),(x+.086,y+h),(x-.086,y+h)],
                   .065,.21,rng.choice(stone),.012)


def door():
    m = Relief()
    surround(m,.666,.11,1.57)
    arch(m,.666,.12,1.57,.207,"334b3e")
    for j in range(7):
        x = (j-3)*.188
        shape = [(x-.09,.15),(x+.09,.15)]
        for dx in (.09,0,-.09):
            shape.append((x+dx,1.57+(.66**2-(x+dx)**2)**.5))
        start = len(m.points)
        m.slab(shape,.202,.239,rng.choice((sage,"738464","909875")),.006)
        m.surface_uv(start,32,x,.15,.18,1)
    for y in (.46,1.21):
        m.slab([(-.68,y-.064),(-.35,y-.029),(-.284,y),(-.35,y+.029),(-.68,y+.064)],
               .236,.27,"493a37",.006)
        for x in (-.61,-.385):
            m.profile((x,y,.268),[(0,.024,.75),(.015,.019,1.1)],"e7ac4e",8,axis=Z)
    m.profile((.45,.93,.23),[(0,.132,.66),(.05,.116,1),(.06,.055,.58),(.113,.084,.95),
                             (.158,.082,1.12),(.191,.045,1.17)],"da903b",12,axis=Z)
    m.profile((0,1.675,.232),[(0,.306,.64),(.041,.302,.95),(.066,.275,1.14),(.068,.231,.89)],
              "c28748",24,axis=Z)
    m.block(0,1.675,.046,.473,.299,.333,oak,.009)
    m.block(0,1.675,.473,.046,.3,.334,oak,.009)
    m.finish("door")
    glass = Relief()
    glass.profile((0,1.675,.295),[(0,.229,1),(.012,.229,1)],"ffffff",24,axis=Z)
    glass.finish("porthole")


def flowers(m, y, z, width, count):
    # Five cupped flowers fit the same budget as seven flat heads.
    # Keep the colour stream stable for all the following house parts.
    palette = []
    for j in range(count):
        palette.append((rand(-.04,.047),rng.choice(("779944","93ae46","598248")),
                        rng.choice(("779944","93ae46","598248")),
                        rng.choice(("ef8582","fff3ca","f5ad36","e37a94"))))
    for j in range(5):
        lift,left,right,color = palette[j]
        x = width*((j+.5)/5-.5)
        h = y+lift+.034*sin(j*2.2)
        for s in (-1,1):
            reach = .17+.028*sin(j*4+s)
            outline = [(x,h-.18),(x+s*.12,h-.104),(x+s*reach,h+.048*cos(3*j+s)),
                       (x+s*.045,h-.015),(x,h-.084)]
            m.mound(outline[::s],z+.027,(x+s*.064,h-.065),z+.136,left if s<0 else right)
        petals = []
        for i in range(25):
            a = tau*i/25 + j*2.4
            r = (.056,.104,.113,.103,.055)[i%5]*(1+.076*sin(a*2+j))
            petals.append((x+r*cos(a),h+r*sin(a)))
        m.mound(petals,z+.156,(x,h),z+.134,color,1)
        m.mound([(x+.034*cos(i*tau/7),h+.034*sin(i*tau/7)) for i in range(7)],
                z+.15,(x,h),z+.177,"ffbb2b")


def window():
    m = Relief()
    surround(m,.443,-.555,.15)
    m.block(0,.014,.061,1.18,.196,.254,oak,.012)
    m.block(0,.11,.91,.066,.195,.253,oak,.012)
    for s in (-1,1):
        for j in range(3):
            start = len(m.points)
            m.block(s*(.61+j*.128),-.018,.125,1.15-j*.055,.162,.254,
                    rng.choice((sage,"687e5e","879777")),.017,closed=True)
            m.surface_uv(start,36,s*(.61+j*.128),-.018,.125,1)
        for y in (-.365,.31):
            start = len(m.points)
            m.block(s*.74,y,.395,.088,.251,.293,"54654d",.016)
            m.surface_uv(start,40,s*.74,y,.395,.088)
    m.block(0,-.567,1.47,.138,.064,.39,"e4c099",.042,closed=True)
    start = len(m.points)
    m.block(0,-.708,1.17,.256,.182,.555,oak,.049,closed=True)
    m.mark("board",start,.58)
    m.block(0,-.61,1.236,.091,.167,.585,"bf7744",.019,closed=True)
    flowers(m,-.443,.401,1.14,7)
    m.finish("window")
    glass = Relief()
    arch(glass,.445,-.532,.15,.212,"ffffff")
    glass.finish("pane")
    flowerpot()


def flowerpot():
    pot = Relief()
    # The foot rests on the ground. Spend the bottom cap on the turned lip.
    pot.profile(O,[(0,.211,.72),(.371,.291,.92),(.391,.322,.78),(.484,.327,1.06),
                   (.502,.298,1.12),(.452,.261,.59)],"c87852",12,caps=False)
    pot.cap(list(range(len(pot.points)-12,len(pot.points))))
    for index,(x,y,z) in enumerate(pot.points):
        pot.regions[index] = (52, y)
        if y < .38:
            pot.normals[index] = unit((x,-.047,z))
        elif y > .49:
            pot.normals[index] = Y
        elif y > .46:
            pot.normals[index] = unit((x,.12,z))
    # Each bloom has its own plane and a cupped ring of seven spoon petals.
    for j in range(5):
        a = j*tau/5+.13*sin(j*3.7)
        tilt = .95+.21*cos(j*2.4)
        h = .684+.069*sin(j*2.4)
        reach = .15+.047*cos(j*3.7)
        pot.plane((reach*sin(a),h,reach*cos(a)),(cos(a),0,-sin(a)),
                  (-sin(tilt)*sin(a),cos(tilt),-sin(tilt)*cos(a)))
        pot.sweep([((.062*sin(a),.436,.062*cos(a)),.009,.69),
                   (pot.pos(0,0,.016),.005,1)],"789340",3,caps=False)
        # Root both blades below the soil, arching over the rim. Keep their
        # frames independent of the flower tilt so no leaf hangs in the air.
        for s in (-1,1):
            angle = a + .35*s
            radial = (sin(angle),0,cos(angle))
            across = (cos(angle),0,-sin(angle))
            spread = .264+.059*sin(4*j+s)
            height = .195+.052*cos(3*j+s)
            green = "9daf4c" if s==1 else "77953e"
            def blade(f,w):
                y = .424+height*(2.07*f-1.27*f*f)+.029*w*w
                p = add(mul(radial,.045+spread*f),mul(across,w*.098+.037*s*f*f),mul(Y,y))
                v = pot.point(p,paint(green,.55+.39*f+.12*abs(w)))
                pot.regions[v] = (54+f,w)
                pot.normals[v] = unit(add(Y,mul(radial,1.89*f-1.12),mul(across,-w*.72)))
                return v
            mid = blade(.55,0)
            edge = [blade(f,w) for f,w in [(0,0),(.38,-1.04),(.79,-1.08),
                                            (1,0),(.81,1.04),(.39,1.08)]]
            for i in range(len(edge)):
                pot.faces.append((edge[i-1],edge[i],mid))
        radius = .096+.013*cos(j*4)
        center = pot.point(pot.pos(0,0,.013),paint("f6bc4b"))
        pot.normals[center] = pot.n
        pot.regions[center] = (57,0)
        rim = []
        for i in range(35):
            petal = i//5
            t = tau*i/35+j*2.4
            r = radius*(.27,.95,1.12,1.1,.96)[i%5]*(1+.092*sin(4*petal+j))
            tip = .013+r*(.27+.19*cos(petal*4+j))-.008*(i%5==2)
            tint = "ffeeda" if j!=4 else "ff9d83"
            v = pot.point(pot.pos(r*cos(t),r*sin(t),tip),paint(tint,(.67,.91,1.06,1,.87)[i%5]))
            # Map each tip to the same curved outline, retaining its own length.
            theta = tau*(i-2.5)/35
            scale = (.27,.95,1.12,1.1,.96)[i%5]
            pot.regions[v] = (57+scale*cos(theta),scale*sin(theta))
            side = mul(pot.u,-sin(t))
            pot.normals[v] = unit(add(pot.n,mul(side,(0,.54,.09,-.18,-.59)[i%5])))
            rim.append(v)
        for i in range(len(rim)):
            pot.faces.append((rim[i-1],rim[i],center))
        pot.mound([(.024*cos(i*tau/7),.024*sin(i*tau/7)) for i in range(7)],
                  .022,(0,0),.039,"ffb728")
    pot.finish("pot")


if __name__ == "__main__":
    (OUT/"cottage").mkdir(exist_ok=True)
    masonry()
    roof()
    door()
    window()
