"""Build the five regional homes with Python 3.10+, using the cottage's painted kit."""
from math import atan2, cos, sin, pi, tau, sqrt, hypot
from random import Random

from cottage import arch, flowers, shingle, surround
from kit.core import O, OUT, X, Y, Z, add, mul, paint, unit
from kit.relief import Relief

rng = Random(73)
rand = rng.uniform
cream, oak, dark, gold = "ffedc8", "ac673d", "623c31", "e5a543"
red, blue, teal = "b34439", "397aad", "328884"
cedar = ("985137", "ac643b", "b47547", "a35736")


class House:
    def __init__(self, style):
        self.style = style
        self.roof_uv = {}
        self.body, self.roof, self.detail, self.door, self.glass = [Relief() for _ in range(5)]

    def save(self):
        folder = OUT/"homes"/self.style
        folder.mkdir(parents=True, exist_ok=True)
        total = 0
        for name in ("body", "roof", "detail", "door", "glass"):
            m = getattr(self, name)
            uv = None
            if m is self.roof and self.roof_uv:
                uv = [self.roof_uv.get(i, (0,0)) for i in range(len(m.points))]
            m.save(f"homes/{self.style}/{name}", uv=uv, normal_overrides=m.normals)
            total += len(m.faces)
        print(self.style, total)
        assert 5000 <= total <= 15000


def plane(m, origin, angle):
    m.plane(origin, (cos(angle),0,-sin(angle)))


def horizontal(m, origin=O):
    m.plane(origin, X, (0,0,-1))


def disk(m, x, y, z, r, n=24):
    m.cap([m.point(m.pos(x+r*cos(j*tau/n), y+r*sin(j*tau/n), z), paint("ffffff"))
           for j in range(n)])


def bullseye(m, glass, x, y, z, r, color):
    m.profile(m.pos(x,y,z), [(-.12,1.23*r,.58),(.045,1.25*r,.92),
              (.084,1.12*r,1.12),(.08,r,.77)], color, 24, axis=m.n, ref=m.u)
    disk(glass,x,y,z+.089,r)
    for w,h in [(r*2,.055),(.055,r*2)]:
        m.block(x,y,w,h,z+.084,z+.132,color,.01)


def round_window(h, origin, angle, radius, trim):
    for m in (h.detail,h.glass):
        plane(m,origin,angle)
    bullseye(h.detail,h.glass,0,0,.127,radius,trim)


def entrance(h, depth, floor, color, trim):
    m, g = h.door, h.glass
    for part in (m,g):
        part.plane((0,floor,depth))
    stump = h.style == "stump"
    if stump:
        m.profile(m.pos(0,1.07,0),[(-.32,1.12,.55),(.14,1.16,.85),(.24,1.09,1.14),
                  (.252,.96,.8),(.197,.925,.52)], trim, 36, axis=Z)
        for j in range(-4,5):
            x = j*.206
            points = []
            for sign in (-1,1):
                for dx in (-.099,0,.099):
                    u = x-sign*dx
                    points.append((u,1.07+sign*sqrt(.928**2-u*u)))
            start = len(m.points)
            m.slab(points,.195,.243,rng.choice(cedar),.004)
            m.surface_uv(start,32,x,.15,.198,1)
    elif h.style == "villa":
        surround(m,.666,.1,1.57)
        arch(m,.666,.12,1.57,.21,dark)
        for j in range(-3,4):
            x = j*.188
            points = [(x-.09,.13),(x+.09,.13)]
            points += [(x+d,1.57+sqrt(.66**2-(x+d)**2)) for d in (.09,0,-.09)]
            start = len(m.points)
            m.slab(points,.207,.243,color,.005)
            m.surface_uv(start,32,x,.13,.18,1)
    else:
        m.block(0,1.14,1.62,2.28,-.09,.194,dark,.05)
        for j in range(-3,4):
            start = len(m.points)
            m.block(j*.188,1.14,.183,2.13,.185,.243,color,.012)
            m.surface_uv(start,32,j*.188,.075,.183,1)
        for s in (-1,1):
            m.block(s*.758,1.12,.172,2.24,.05,.29,trim,.032)
        m.block(0,2.24,1.83,.18,.03,.32,trim,.046,closed=True)
        m.block(0,2.355,1.96,.085,.03,.365,oak,.018,closed=True)
        if h.style == "farmhouse":
            for s in (-1,1):
                m.slab([(s*x,y) for x,y in [(-.61,.26),(-.48,.26),(.61,1.02),(.48,1.02)]][::s],
                       .24,.277,"dac298",.007)
        for y in (.225,1.075):
            m.block(0,y,1.31,.106,.24,.291,trim,.018)
    bullseye(m,g,0,1.52 if stump else 1.655,.26,.258,gold if stump else oak)
    for y in (.53,1.17):
        x = -.765 if stump else -.66
        m.slab([(x,y-.058),(x+.31,y-.03),(x+.4,y),(x+.31,y+.03),(x,y+.058)],
               .239,.311,"493432",.007)
        for dx in (.06,.302):
            m.profile(m.pos(x+dx,y,.31),[(0,.026,.73),(.019,.018,1.16)],gold,7,axis=Z)
    m.profile(m.pos(.56 if stump else .456,.914,.234),[(0,.128,.72),(.068,.11,1.02),
              (.08,.049,.68),(.133,.091,1),(.193,.078,1.15),(.209,.039,1.2)],gold,12,axis=Z)
    horizontal(h.body,(0,0,depth+.47))
    h.body.block(0,0,1.91,1.11,-.12,.17,"d5ae86" if h.style != "hut" else oak,.13)


def window(h, origin, angle, accent, trim):
    m, g = h.detail, h.glass
    for part in (m,g):
        plane(part,origin,angle)
    if h.style == "villa":
        surround(m,.445,-.54,.15)
        arch(g,.446,-.52,.15,.217,"ffffff")
    else:
        m.block(0,0,1.21,1.26,-.08,.183,dark,.046)
        m.block(0,0,1.135,1.2,.15,.214,trim,.036)
        g.block(0,0,.933,1.012,.21,.224,"ffffff",.022)
        m.block(0,.607,1.38,.104,.12,.32,trim,.021,closed=True)
    for w,b in [(.062,1.1),(.96,.064)]:
        m.block(0,.035,w,b,.213,.268,trim,.012)
    for s in (-1,1):
        if h.style == "hut":
            m.cord([m.pos(s*.52,-.1,.25),m.pos(s*.52,.85,.846)],.034,oak,6,ref=m.u)
        else:
            for j in range(3):
                start = len(m.points)
                m.block(s*(.653+.126*j),.012,.12,1.13-j*.04,.125,.26,accent,.016,closed=True)
                m.surface_uv(start,36,s*(.653+.126*j),.012,.12,1)
            for y in (-.35,.34):
                start = len(m.points)
                m.block(s*.78,y,.394,.092,.25,.3,trim if accent == red else oak,.017)
                m.surface_uv(start,40,s*.78,y,.394,.092)
    if h.style == "hut":
        # A hinged awning with a painted leading edge.
        m.plane(m.pos(0,.925,.857),m.u,unit(add(mul(Y,-.435),mul(m.n,-1))))
        for j in range(-3,4):
            m.block(.19*j,.33,.188,.75,-.045,.033,accent,.026,closed=True)
        m.block(0,-.018,1.43,.108,-.078,.061,cream,.017,closed=True)
        plane(m,origin,angle)
    m.block(0,-.566,1.39,.124,.1,.38,trim,.019,closed=True)
    start = len(m.points)
    m.block(0,-.705,1.19,.231,.16,.545,oak,.042,closed=True)
    m.mark("board",start,.58)
    m.block(0,-.615,1.25,.087,.15,.563,trim,.014,closed=True)
    flowers(m,-.457,.396,1.12,7)


def gable(h, ridge, run, span, tiles, fascia):
    m = h.roof
    rise = ridge-2.68
    length = hypot(rise,run)
    rows = round(length/.54)
    for s in (-1,1):
        m.plane((0,ridge,0),(s,0,0),(0,rise/length,-s*run/length))
        m.block(0,-length/2,span*2,length+.06,-.155,.012,dark,.05,closed=True)
        m.block(0,-length+.04,span*2+.04,.19,-.217,.052,fascia,.034,closed=True)
        for end in (-1,1):
            m.block(end*(span-.05),-length/2,.17,length+.11,-.259,.055,fascia,.04,closed=True)
        for row in range(rows):
            count = 13 if h.style == "villa" else 10+row%2
            w = (2*span+.17)/count
            for j in range(count):
                x = -span-.085+j*w
                y = -length+row*length/rows+rand(-.028,.018)
                b = length/rows+.146
                shape = shingle(w,b,x+row*1.37)
                start = len(m.points)
                m.slab([(x+i,y+k) for i,k in shape],.003,.126+.008*sin(x*8+row),rng.choice(tiles),.025,
                       closed=row==0 or j in (0,count-1),tilt=.19)
                m.surface_uv(start,44,x+w/2,y+b/2,w,b)
                if h.style == "villa":
                    m.profile(m.pos(x+.03,y+.025,.149),[(0,.095,1.08),(b-.04,.073,.85)],
                              rng.choice(tiles),5,axis=m.v,ref=m.u)
    for i in range(13):
        w = 2*span/13
        m.profile((-span+i*w-.07,ridge+.064,0),[(0,.207,.72),(.046,.249,1),(w+.066,.202,.89)],
                  tiles[0],8,axis=X,ref=Y)
    # Close the wall under the sloping timbers.
    m = h.body
    m.plane((-3.6,0,0),(0,0,-1))
    eave = ridge-2.5*rise/run
    color = {"farmhouse":"a84136","villa":"ffefda","chalet":"82472e"}[h.style]
    m.slab([(-2.5,-.42),(2.5,-.42),(2.5,eave),(0,ridge),(-2.5,eave)],0,7.2,color,0,closed=True)
    return eave


def chimney(m, x, z, top, width, colors):
    horizontal(m,(x,0,z))
    for i in range(9):
        base = top-2.97+i*.31
        m.block(rand(-.02,.02),0,width,width,base,base+.324,rng.choice(colors),.073,closed=True)
    m.block(0,0,width+.24,width+.24,top-.236,top-.032,colors[0],.068,closed=True)
    m.profile((x,top-.04,z),[(0,.26,.62),(.136,.22,1),(.155,.176,.88),(.105,.154,.32)],dark,14)


def fronts(h, accent, trim):
    for s in (-1,1):
        window(h,(s*2.25,1.48,2.52),0,accent,trim)
        offset = .93 if h.style == "villa" and s<0 else .2
        window(h,(s*3.62,1.48,offset),s*pi/2,accent,trim)


def farmhouse(h):
    boards = ("be503d","b64135","c25643","ad4034")
    eave = gable(h,6,3.15,4.12,("6b707e","717c88","7b8490","626978"),cream)
    m = h.body
    for i in range(4):
        end = i%2
        span,depth = (2.5,3.6) if end else (3.6,2.5)
        a = i*pi/2
        plane(m,(depth*sin(a),0,depth*cos(a)),a)
        for j in range(20 if end else 11):
            y = .13+.30*j
            w = min(span-.047,(5.76-y)*3.15/3.32)
            if w < .08:
                break
            m.block(0,y,2*w,.321,-.025,.068,rng.choice(boards),.024,tilt=.195)
        for s in (-1,1):
            m.block(s*(span-.069),eave/2,.202,eave,-.05,.138,cream,.02,closed=True)
    for s in (-1,1):
        round_window(h,(3.62*s,4.19,0),s*pi/2,.415,cream)
    chimney(m,2.2,-.7,6.84,.81,("a65941","bb694e","944f41"))
    horizontal(m,(0,0,2.96))
    m.block(0,0,2.64,1.04,-.18,.132,oak,.06)
    # Cream porch brackets and a little standing-seam canopy.
    for s in (-1,1):
        x = s*1.067
        m.profile((x,0,3.327),[(.11,.109,.71),(.36,.107,1),(.42,.078,.89),
                  (2.1,.078,1),(2.22,.113,.94),(2.45,.113,.83)],cream,10)
        m.cord([(x,1.89,3.32),(x*.9,2.18,3.32),(x*.56,2.41,3.32)],.065,cream,7,ref=Z)
    m.plane((0,2.48,3.59),X,unit((0,.245,-1)))
    m.block(0,.51,2.71,1.18,-.103,.047,cream,.046,closed=True)
    for i in range(-4,5):
        m.block(i*.301,.51,.299,1.21,.032,.11,"778494",.025,closed=True)
    entrance(h,2.51,0,"f3deb8",cream)
    fronts(h,cream,cream)

def chalet(h):
    eave = gable(h,6.88,3.39,4.47,("704236","895541","915941","744739"),"d6a475")
    m = h.body
    horizontal(m)
    m.block(0,0,7.63,5.45,-.24,.32,"b69378",.145,closed=True)
    for s in (-1,1):
        for i in range(10):
            y = .44+i*.344
            for origin,axis,half in [((0,y,2.433*s),X,3.93),((s*3.53,y-.163,0),Z,2.87)]:
                if origin[1] > eave-.065:
                    continue
                if axis == Z and origin[1] > eave-.67:
                    half = 2.49
                m.profile(origin,[(-half,.164,1.32),(-half+.04,.195,.92),
                          (half-.04,.195,1),(half,.164,1.34)],rng.choice(cedar),9,axis=axis,ref=Y)
        plane(m,(s*3.6,0,0),s*pi/2)
        for j in range(-8,9):
            x = j*.28
            top = 6.57-abs(x)*1.24
            m.block(x,(top+eave)/2,.272,top-eave+.1,-.018,.057,rng.choice(cedar),.027)
        m.block(0,eave,5.14,.165,.04,.21,"e3bb8a",.032,closed=True)
        window(h,(3.63*s,4.55,0),s*pi/2,red,cream)
    chimney(m,-2,-.8,7.96,1.09,("ac8b77","c9ac8e","b89982"))
    for j in range(4):
        for i in range(7-j):
            m.profile((3.68,.17+j*.277,-2.04+i*.319+j*.16),
                      [(0,.16,.72),(.66,.161,.85),(.68,.123,1.55)],
                      rng.choice(cedar),8,axis=X,ref=Y)
    fronts(h,red,cream)
    entrance(h,2.57,0,red,"e8be8b")


def villa(h):
    gable(h,4.37,3.13,4.07,("bf6749","d4794e","ca6743","d68758"),"d3a27a")
    m = h.body
    horizontal(m,(-2.6,0,-1.4))
    m.block(0,0,2.61,2.61,-.33,5.37,"fff4dd",.169,closed=True)
    for y,w,c in [(5.09,2.73,blue),(5.24,2.88,"e7bd87"),(5.36,2.95,cream)]:
        m.block(0,0,w,w,y-.085,y+.084,c,.096,closed=True)
    m.profile((-2.6,5.43,-1.4),[(0,1.31,.69),(.087,1.32,.83),(.14,1.255,.9),
              (.42,1.18,.94),(.72,.974,1.04),(.95,.694,1.14),(1.09,.39,1.22),(1.15,.084,1.29)],
              "327fb5",32)
    m.profile((-2.6,6.53,-1.4),[(0,.166,.7),(.099,.157,.94),(.206,.084,1.12),
              (.275,.118,1.18),(.42,.017,1)],gold,12)
    for angle in (0,-pi/2,pi):
        round_window(h,(-2.6+1.305*sin(angle),4.785,-1.4+1.305*cos(angle)),angle,.246,blue)
    fronts(h,blue,"d69755")
    entrance(h,2.5,0,blue,cream)
    # Bougainvillea clusters follow the branching canes across the lintel.
    m = h.detail
    m.plane()
    for branch in range(3):
        path = []
        for i in range(13):
            t = i/12
            x = 3.39+.066*sin(t*11+branch)-(.09+branch*.719)*t**6
            y = .04+2.54*t
            z = 2.74+.062*cos(t*15+branch)
            path.append((x,y,z))
            if i<2:
                continue
            for j in range(3):
                cx,cy = x+rand(-.165,.165), y+rand(-.117,.117)
                r = rand(.113,.201)
                shape = [(cx+r*cos(a*tau/8),cy+r*sin(a*tau/8)) for a in range(8)]
                m.mound(shape,z,(cx,cy),z+.135,rng.choice(("57844a","87a344")) if j==0
                        else rng.choice(("c83677","dc5282","f58299","b82d67")))
        m.cord(path,.036,oak,6)


def stump(h):
    m = h.body

    def grain(p, a, i, tint):
        x,y,z = p
        ripple = sin(21*a+.62*y+sin(7*a+y))+.41*cos(39*a-y)
        swell = 1+.026*ripple+.024*sin(7*a+y*.44)
        # Flatten the sill at the entrance so the roots cannot cover the door.
        return (x*swell,y,min(2.597,z*swell)), mul(tint,1+.092*ripple)

    m.profile(O,[(-.35,3.51,.47),(.19,3.11,.74),(.56,2.888,.89),(1.09,2.69,1.03),
              (1.84,2.588,1.12),(2.53,2.554,1.08),(3.27,2.61,.9),(3.88,2.91,.57)],
              "9a6141",108,deform=grain)
    for i in range(9):
        a = (i+.5)*tau/9
        if i in (0,8):
            a += .17 if i == 0 else -.17
        out = (sin(a),0,cos(a))
        side = (cos(a),0,-sin(a))
        start = mul(out,2.305)
        path = [(add(start,mul(out,d),mul(side,b),(0,y,0)),r,shade)
                for d,b,y,r,shade in [(0,0,1.78,.23,.88),(.22,0,.88,.378,1.05),
                        (.643,.121,.34,.47,.91),(1.28,.076,.105,.36,.79),(1.96,-.16,-.1,.117,.52)]]
        m.sweep(path,"925537",10,ref=side,soften=True)
        for k in (-1,1):
            at = add(mul(out,3.12),mul(side,.51*k))
            if at[2]>2 and abs(at[0])<1.19:
                continue
            m.profile(at,[(-.12,.42,.54),(.138,.464,.83),(.283,.331,1.05),(.342,.14,1.12)],
                      rng.choice(("819237","9aa445","668048")),9)
    for angle in (.795,-.795,2.2,-2.2):
        round_window(h,(2.715*sin(angle),2.03,2.715*cos(angle)),angle,.447,"d69754")
    entrance(h,2.72,.038,oak,"d88c45")
    m = h.roof

    def wave(p, a, i, tint):
        x,y,z = p
        a = atan2(z,x)
        wobble = .083*sin(4*a)+.053*sin(7*a+.4)
        return (x,y+wobble*hypot(x,z)/4.5,z),mul(tint,1+.033*cos(a*11))

    # Rotate the off-white gills into the rolled edge of a red ellipsoid.
    m.profile(O,[(3.51,2.45,.59),(3.65,3.12,.86),(3.89,4.237,1.03),(4.085,4.413,1)],
              "ffe2ae",64,deform=wave)
    for i in range(42):
        a = tau*i/42
        path = [wave((r*cos(a),y,r*sin(a)),a,0,O)[0] for r,y in
                [(2.53,3.533),(3.16,3.638),(4.201,3.886)]]
        m.cord(path,.066,"f4c997",5,ref=Y)
    rows = [(3.984,4.31,.66),(4.08,4.44,.93),(4.25,4.5,1.09)]
    rows += [(4.25+2.94*sin(t*.13),4.5*cos(t*.13),.924+t*.022) for t in range(1,13)]
    m.profile(O,rows,"c34a37",64,deform=wave)
    for i in range(36):
        a = i*2.39996
        v = .113+1.341*(i/36)
        size = rand(.18,.433)
        # Follow the cap's curvature all the way to the edge. The outer ring
        # extends past the painted spot so the shader can soften its outline.
        center = (cos(v)*cos(a), sin(v), cos(v)*sin(a))
        across = (sin(a),0,-cos(a))
        up = (-sin(v)*cos(a),cos(v),-sin(v)*sin(a))
        for radius, lift, shade in [(0,.052,1.04),(.59,.036,.985),
                                    (.845,.006,.85),(1,-.065,.78)]:
            ring = []
            count = 1 if radius == 0 else 20
            for j in range(count):
                t = j*tau/count
                u, w = radius*cos(t), radius*sin(t)
                tangent = add(mul(across,u), mul(up,w*(.94+.06*sin(i))))
                dx,dy,dz = mul(tangent,1.18*size)
                xx,yy,zz = unit(add(center,(dx/4.5,dy/2.94,dz/4.5)))
                normal = unit((xx/4.5,yy/2.94,zz/4.5))
                surface = wave((4.5*xx,4.25+2.94*yy,4.5*zz),a,0,O)[0]
                k = m.point(add(surface,mul(normal,lift)),paint("ffe6bd",shade))
                m.normals[k] = add(normal,mul(tangent,.45*radius))
                h.roof_uv[k] = (1.5+.5*u,.5+.5*w)
                ring.append(k)
            if radius == 0:
                tip = ring[0]
            elif len(previous) == 1:
                for j in range(count):
                    m.faces.append((ring[j-1],ring[j],tip))
            else:
                m.strip(ring, previous)
            previous = ring
    m.profile((1.8,0,-1.4),[(6.07,.294,.49),(7.44,.238,.9),(7.48,.31,1),
              (7.62,.302,.7),(7.66,.47,.8),(7.97,.107,1.12)],"696373",14)

def hut(h):
    m = h.body
    horizontal(m)
    m.block(0,0,7.42,5.62,.131,.35,"975736",.126,closed=True)
    m.block(0,0,6.19,4.39,.32,3.23,"ac7b42",.1)
    for s in (-1,1):
        for x in (-3.42,0,3.42):
            m.profile((x,0,2.58*s),[(-.42,.177,.6),(.245,.158,1)],dark,8)
    for wall in range(4):
        angle = wall*pi/2
        half,depth = (2.2,3.1) if wall%2 else (3.1,2.2)
        plane(m,(depth*sin(angle),0,depth*cos(angle)),angle)
        for j in range(round(half*10)+1):
            x = j*.2-half
            m.profile(m.pos(x,0,0),[(.31,.11,.64),(1.53,.108,1.07),(3.16,.108,.84)],
                      rng.choice(("e8b862","dfaa57","d9a451","efc47a")),7)
        for y in (.585,2.717):
            m.block(0,y,2*half+.24,.126,.075,.17,"935337",.024,closed=True)
        for s in (-1,1):
            p = m.pos(s*(half-.037),0,.09)
            m.profile(p,[(.32,.128,.71),(3.11,.137,1)],oak,8)
            for y in (.557,2.7):
                m.profile(p,[(y-.093,.141,.73),(y,.16,1.12),(y+.091,.142,.84)],"f1ce8d",8)
        for x in ([0] if wall%2 else [-1.99,1.99]):
            if wall!=2:
                window(h,m.pos(x,1.67,.049),angle,teal,"8b5030")
    entrance(h,2.31,.248,teal,"a45a32")
    m = h.roof
    # Nested hip roofs. Each bundle bends over the lip of the course below it.
    straw = ("c48b42","d5a052","e4b55e","c48e49","d7a454")
    for row in range(6):
        half,depth = 4.25-.524*row,3.31-.53*row
        y = 2.99+.461*row
        horizontal(m)
        m.slab([(-half,-depth),(half,-depth),(half,depth),(-half,depth)],
               y-.11,y+.017,"996435",.02,closed=True)
        for wall in range(4):
            a = wall*pi/2
            w,d = (depth,half) if wall%2 else (half,depth)
            plane(m,(d*sin(a),y,d*cos(a)),a)
            n = round(2*w/.303)
            for j in range(n):
                t = 2*(j+.5)/n-1
                x = t*w
                length = rand(.121,.328)
                width = w/n*1.23
                last = None
                color = rng.choice(straw)
                # Map each bundle from its root to its tip, with extra width
                # and length for the brush-shaped fringe in organic_roof.
                # The upper courses lie along the slope. The eaves curl down.
                drop = length+.098 if row == 0 else .083+.29*length
                reach = .148 if row == 0 else .128+drop
                for dx,b,z,r,shade,v in [(-t*.68,.619,-.71,.83,.56,0),
                                        (-t*.24,.28,-.218,.98,.88,.38),
                                        (0,.01,.066,1,1.08,.67),
                                        (t*reach,-drop,reach,1.02,.93,1)]:
                    line = []
                    for side in (-1,0,1):
                        p = m.pos(x+dx+side*width*r,b,z-abs(side)*.047)
                        index = m.point(p,paint(color,shade*(1-.108*abs(side))))
                        h.roof_uv[index] = (3.5+.5*side,v)
                        line.append(index)
                    if last:
                        for k in (0,1):
                            m.faces.extend([(line[k],line[k+1],last[k+1]),(line[k],last[k+1],last[k])])
                    last = line
    for sx in (-1,1):
        for sz in (-1,1):
            m.cord([(sx*(4.28-.528*i),3.055+.466*i,sz*(3.34-.536*i)) for i in range(7)],
                   .116,"c79247",7,ref=Y)
    m.profile((0,5.787,0),[(-1.42,.14,.74),(-1.32,.228,1),(1.32,.228,1.06),(1.42,.14,.8)],
              "b97e39",12,axis=X,ref=Y)
    for x in (-1.16,-.62,0,.62,1.16):
        m.profile((x,5.787,0),[(-.055,.233,.76),(.055,.233,1)],"865337",12,axis=X,ref=Y)


if __name__ == "__main__":
    for build in (farmhouse, stump, villa, chalet, hut):
        house = House(build.__name__)
        build(house)
        house.save()
