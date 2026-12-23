"""Build Cottage Hollow from the garden kit. Run python tools/models/cottage.py."""
from math import cos, exp, hypot, log, sin, pi, tau
from random import Random

from garden_kit import Model, OUT, X, Y, Z, O, add, mul, cross, unit, paint

rng = Random(31)
rand = rng.uniform
stone = ("c9a780", "d5bc98", "bd9978", "b69a84", "d2b489", "bfa88d")
oak = "925334"
sage = "81906b"


class Relief(Model):
    """Work in a wall or roof plane. Depth runs towards the viewer."""
    def __init__(self):
        super().__init__()
        self.normals = {}
        self.plane()

    def plane(self, origin=O, u=X, v=Y):
        self.origin, self.u, self.v, self.n = origin, u, v, cross(u, v)

    def pos(self, x, y, z):
        return add(self.origin, mul(self.u, x), mul(self.v, y), mul(self.n, z))

    def slab(self, outline, back, front, color, bevel=.02, closed=False, tilt=0, exposed=None):
        # A shaded skirt and softly rolled rim around the painted face.
        count = len(outline)
        cx, cy = (sum(c)/count for c in zip(*outline))
        rear, face = [], []
        for x, y in outline:
            dx, dy = x-cx, y-cy
            rear.append(self.point(self.pos(x, y, back), paint(color, .63)))
            edge = add(mul(self.u, dx), mul(self.v, dy))
            length = (dx*dx+dy*dy)**.5
            p = self.pos(x, y, front-tilt*dy)
            i = self.point(add(p, mul(edge, -bevel/length)), paint(color, 1+.11*dy/length))
            self.normals[i] = add(self.n, mul(edge, .44/length))
            face.append(i)
        if exposed is None:
            self.strip(rear, face)
        else:
            for i in exposed:
                self.faces.extend([(rear[i-1],rear[i],face[i]),(face[i],face[i-1],rear[i-1])])
            # Discarded sides do not contribute a normal.
            for i in rear:
                self.normals[i] = mul(self.n,-1)
        if closed:
            self.cap(rear[::-1])
        self.cap(face)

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
                m.mound([(c+i+rand(-.021,.021),b+k+rand(-.02,.02)) for i,k in shape],
                       -.002,(c,b),rand(.047,.079),rng.choice(stone),.92)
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
    step = .196
    columns, bottom, top = 22, -25, 1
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
                m.slab([(x+i,y+j) for i,j in tile],.006,.119+.009*sin(x*8+row),color,.03,
                       tilt=.185,closed=border,exposed=None if border else (0,1,2,3,4))
                # Moss grows in connected islands and spills past the lower lip.
                if sin(x*2.1+row*.55)+cos(row*1.32-x*.6)+rand(-.6,.6) > .37 or (row == 0 and sin(2*x) > -.42):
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
        m.slab(shape,.202,.239,rng.choice((sage,"738464","909875")),.006)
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
    for j in range(count):
        x = width*((j+.5)/count-.5)
        h = y+rand(-.04,.047)
        for s in (-1,1):
            reach = .142+.03*sin(j*4+s)
            outline = [(x,h-.158),(x+s*.109,h-.098),(x+s*reach,h+.048*cos(3*j+s)),
                       (x+s*.045,h-.015),(x,h-.084)]
            if s < 0:
                outline.reverse()
            m.mound(outline,z+.027,(x+s*.056,h-.065),z+.136,rng.choice(("779944","93ae46","598248")))
        color = rng.choice(("ef8582","fff3ca","f5ad36","e37a94"))
        # Five scallops around a raised pollen centre.
        petals = []
        for i in range(15):
            a = tau*i/15 + j*2.4
            r = (.065 if i%3 == 0 else .094) * (1+.084*sin(a*2+j))
            petals.append((x+r*cos(a),h+r*sin(a)))
        m.mound(petals,z+.145,(x,h),z+.167,color,.94)
        m.mound([(x+.036*cos(i*tau/5),h+.036*sin(i*tau/5)) for i in range(5)],
                z+.166,(x,h),z+.185,"ffbb2b")


def window():
    m = Relief()
    surround(m,.443,-.555,.15)
    m.block(0,.014,.061,1.18,.196,.254,oak,.012)
    m.block(0,.11,.91,.066,.195,.253,oak,.012)
    for s in (-1,1):
        for j in range(3):
            m.block(s*(.61+j*.128),-.018,.125,1.15-j*.055,.162,.254,
                    rng.choice((sage,"687e5e","879777")),.017,closed=True)
        for y in (-.365,.31):
            m.block(s*.74,y,.395,.088,.251,.293,"54654d",.016)
    m.block(0,-.567,1.47,.138,.064,.39,"e4c099",.042,closed=True)
    m.block(0,-.708,1.17,.256,.182,.555,oak,.049,closed=True)
    m.block(0,-.61,1.236,.091,.167,.585,"bf7744",.019,closed=True)
    flowers(m,-.443,.401,1.14,7)
    m.finish("window")
    glass = Relief()
    arch(glass,.445,-.532,.15,.212,"ffffff")
    glass.finish("pane")
    pot = Relief()
    pot.profile(O,[(0,.215,.66),(.374,.296,1),(.402,.327,.83),(.49,.328,1.12),
                   (.505,.264,.86),(.463,.25,.44)],"c7633f",12)
    # Five slightly tilted blooms, each on its own pair of folded leaves.
    # Vary their heights around the rim to leave room between heads.
    for j in range(5):
        a = j*tau/5
        tilt = .57+.24*cos(j*2.4)
        h = .606+.054*sin(j*2.4)
        pot.plane((.149*sin(a),h,.149*cos(a)),(cos(a),0,-sin(a)),
                  (-sin(tilt)*sin(a),cos(tilt),-sin(tilt)*cos(a)))
        for s in (-1,1):
            reach = .174+.039*sin(4*j+s)
            blade = [(0,-.184),(.13,-.117),(reach,-.01),(.087,-.022),(.022,-.091)]
            pot.mound([(s*x,y) for x,y in blade[::s]],-.042,(s*.076,-.088),.028,
                      "8ea841" if s==1 else "638641")
        pot.sweep([((.065*sin(a),.45,.065*cos(a)),.016,.72),
                   (pot.pos(0,0,.016),.01,1)],"74913c",3,caps=False)
        radius = .109+.012*cos(j*4)
        rim = []
        for i in range(30):
            t = tau*i/30+j*2.4
            r = radius*(.49,.91,1,.91,.49)[i%5]*(1+.067*sin(3*t+j))
            rim.append((r*cos(t),r*sin(t)))
        pot.mound(rim,.026,(0,0),.012,"ffedc7" if j%2==0 else "f6917b",.99)
        pot.mound([(.032*cos(i*tau/8),.032*sin(i*tau/8)) for i in range(8)],
                  .018,(0,0),.044,"ffb728")
    pot.finish("pot")


if __name__ == "__main__":
    (OUT/"cottage").mkdir(exist_ok=True)
    masonry()
    roof()
    door()
    window()
