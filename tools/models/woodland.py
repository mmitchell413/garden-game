"""Build the scenery library with python -B tools/models/woodland.py.

Coordinates are Y up. Foliage UV.x is the time of leaf fall and UV.y
controls wind. Keep the same time across each connected patch.
"""
from math import cos, sin, pi, tau, sqrt
from random import Random
from garden_kit import Model, OUT, O, Y, add, mul, unit, cross, paint


def radial(angle, r=1, h=0):
    return (cos(angle)*r, h, sin(angle)*r)


class Canopy(Model):
    def __init__(self):
        super().__init__()
        self.uv = []
        self.facing = {}
        self.blades = []

    def mark(self, fall, sway=1):
        self.uv.extend([(fall,sway)]*(len(self.points)-len(self.uv)))

    def export(self, name):
        self.save("woodland/"+name, uv=self.uv, uv2=self.blades or None,
                  normal_overrides=self.facing)


def crown(name, lobes, sprays, slim=False):
    m = Canopy()
    rng = Random(731)
    cushions = []
    # Recess the dark interior behind the sprays. Scallop the underside so
    # the outer leaves can break up the silhouette against the sky.
    for i in range(lobes+1):
        a = i*2.4
        if i == 0:
            base, r, h = (0,.09,0), .78, .79
        else:
            base = radial(a, .58, rng.uniform(-.27,.33))
            r = rng.uniform(.34,.49)
            h = r*rng.uniform(.86,1.22)

        if not slim and i:
            # Let gaps between the lower boughs reveal a little sky.
            base = radial(a, .65+.05*cos(a*3), base[1]+.09*sin(a*2))
            h *= .91
        cushions.append((base,r,h))

        def fold(p,t,j,c):
            x,y,z = p
            wave = .055*sin(4*t+2*y+i)+.048*cos(3*t+i)
            ripple = .94+wave
            lip = .065*sin(5*t+i)*max(0,1-y*y)
            pos = add(base,(x*r*ripple,h*(.89*y+lip+wave*y),z*r*ripple))
            return pos, mul(c,.84+.08*sin(t*3+i)+wave)

        rows = [(-cos(pi*j/10),sin(pi*j/10),.82-.17*cos(pi*j/10)) for j in range(1,10)]
        m.profile(O,rows,"fffdeb",16 if not i else 12,deform=fold)
        m.mark(.43 if not i else rng.uniform(.46,.72),.78)
    # UV2 is a local colour map. Reserve (0,0) for the interior surface.
    m.blades = [(0,0)]*len(m.points)
    # Small fans of round brush-shaped leaves. Share the crown's normals so
    # leaf shadows break up the silhouette without glittering in motion.
    # Stagger sprays on a spiral, letting some drape down beneath the bough.
    density = 1.35 if name=="shrub" else 2.08 if slim else 1.62
    sprays = int(sprays*density)
    for i in range(sprays):
        y = 1-2*(i+.5)/sprays
        n = radial(i*2.4,sqrt(1-y*y),y)
        across = unit(cross(n,Y))
        up = cross(across,n)
        # Intersect the outward ray with each ellipsoid. Bury the
        # petiole just inside the outermost one, even on the side lobes.
        surface = 0
        for (x,y0,z),r,h in cushions:
            scale = (r/h)**2
            a = 1 + y*y*(scale-1)
            b = x*n[0] + y0*y*scale + z*n[2]
            d = b*b - a*(x*x + y0*y0*scale + z*z - r*r)
            if d > 0:
                surface = max(surface, (b+sqrt(d))/a)
        root = mul(n,surface-rng.uniform(.09,.165))
        tilt = rng.uniform(-pi,pi) if abs(y)>.7 else rng.uniform(-.98,.98)
        if y < -.15 and i%3 != 1:
            tilt += pi * (.88+.12*cos(i))
        fall = rng.uniform(.03,.98)
        # A few pendant shoots carry a second pair beyond the first fan.
        # Keep the whole shoot on one autumn clock.
        trailing = name in ("crown","silver") and -.82 < y < .24 and i%5 == 3
        if trailing:
            tilt = pi+.62*sin(1.73*i)
        axis = add(mul(up,cos(tilt)),mul(across,sin(tilt)))
        for k in ((-1,1,0,-2,2) if trailing else (-1,1,0)):
            outer = abs(k)==2
            t = tilt + k*(.32 if outer else .92+.22*cos(2.3*i))
            tangent = add(mul(up,cos(t)),mul(across,sin(t)))
            side = cross(tangent,n)
            direction = unit(add(tangent,mul(n,.49+.19*sin(i+k))))
            length = rng.uniform(.206,.365) if not slim else rng.uniform(.24,.405)
            length *= 1.32 if k==0 else 1.18
            width = length*(.219 if slim else .347+.047*sin(i*4.6+k))
            if not slim:
                # Longer terminal leaves, narrower lateral pairs.
                length *= 1.13 if k == 0 else .95
                width *= .81+.12*cos(i*3.7+k)
            start = root
            if trailing and (outer or k==0):
                length *= .89 if outer else 1.14
                width *= .78
                if outer:
                    start = add(root,mul(axis,.16),mul(n,.135))
            tint = rng.uniform(.83,1.05)
            # Roll the edges away from the raised midrib. The two sides
            # meet at a rounded tip, with a slight twist along the blade.
            def vertex(f, w, u):
                lift = .23*sin(pi*f) - .058*w*w + .062*w*sin(4*f+i) - .035*f*f
                lift -= (.21 if trailing else .075)*f*f*(.65+.35*sin(3*i+k))
                p = add(start, mul(direction,f*length), mul(side,(w+.16*sin(pi*f)*cos(i))*width), mul(n,lift*length))
                v = m.point(p,paint("fffde5",(.64+.36*f+.072*abs(w))*tint))
                m.facing[v] = unit(add(n,mul(side,w*.34),mul(tangent,(f-.4)*.46)))
                m.blades.append((.12+.86*f,.5+.48*u))
                return v

            middle = vertex(.53,0,0)
            # The shader cuts a continuous soft outline inside this perimeter.
            count = 10 if name=="shrub" or trailing else 8
            for j in range(count):
                angle = tau*j/count
                f = .5-.53*cos(angle)
                u = 1.055*sin(angle)
                w = u*(.84+.26*f+.071*sin(3*angle+i))
                vertex(f,w,u)
            for j in range(count):
                m.faces.append((middle,middle+1+j,middle+1+(j+1)%count))
            m.mark(fall,.95)
    m.export(name)


def spire(name, tiers, width):
    m = Canopy()
    rng = Random(412)
    # Offset each tier, with light rolled tips and deep scallops below.
    for i in range(tiers):
        a = i/tiers
        r = width*(1-.85*a)
        y = .84*a
        top = 1-y if i==tiers-1 else .34
        def scallop(p,t,j,c):
            x,h,z = p
            tip = .5+.5*cos(9*t)
            f = 1-(.21*tip+.1*sin(4*t+i))*(1-j/5)
            return (x*f,h+(.035*tip+.016*sin(5*t+i))*(1-j/5),z*f),mul(c,.99-.15*tip)
        m.profile(O,[(y+top*u,r*s,v) for u,s,v in
                     [(0,.68,.62),(.035,1,.89),(.21,.91,.99),(.53,.62,.94),(1,.08,1)]],
                  "fffde5",18,deform=scallop)
        start = len(m.points)-90
        turn = rng.random()*tau
        for j in range(start,len(m.points)):
            x,h,z = m.points[j]
            m.points[j] = (x*cos(turn)-z*sin(turn),h,z*cos(turn)+x*sin(turn))
        m.mark(.2+a*.6,.26+.55*a)
        # Secondary bough tips overhang the rolled edge of each tier.
        for k in range(9):
            angle = turn + tau*(k+.5)/9
            reach = r*rng.uniform(.84,1.14)
            tip = radial(angle,reach,y+rng.uniform(-.034,.023))
            start = radial(angle,.48*r,y+.43*top)
            m.sweep([(start,.19*r,.78),(radial(angle,.79*reach,y+.06),.20*r,.97),
                     (tip,.064*r,.9)],"efffd7",6,Y,soften=True)
            m.mark(.25+.6*a,.42+.5*a)
    m.export(name)


def cypress():
    m = Canopy()
    rng = Random(84)
    outline = [(-.02,.028),(.04,.079),(.18,.115),(.39,.119),(.58,.092),
               (.77,.064),(.91,.034),(.985,.011),(1,.003)]
    def fluted(p,t,i,c):
        x,y,z = p
        f = 1+.108*sin(6*t+y*8)+.094*sin(3*t-y*12)
        return (x*f+.012*sin(y*7),y,z*f),mul(c,.92+.075*cos(4*t+i))
    m.profile(O,[(y,r,.68+.32*y) for y,r in outline],"f2ffdf",16,deform=fluted)
    m.mark(.5,.31)
    for i in range(65):
        t = i*2.4+rng.uniform(-.37,.37)
        y = .035+i*.013+rng.uniform(-.011,.011)
        a,b = next((a,b) for a,b in zip(outline,outline[1:]) if a[0]<=y<=b[0])
        r = a[1]+(b[1]-a[1])*(y-a[0])/(b[0]-a[0])
        x = .012*sin(y*7)
        lift = rng.uniform(.072,.158)*(1-.41*y)
        twist = rng.uniform(-.26,.26)
        reach = rng.uniform(.84,1.05)
        first = len(m.points)
        m.sweep([(add((x,0,0),radial(t,r*.64,y-.036)),.22*r,.73),
                 (add((x,0,0),radial(t,r*reach,y)),.28*r,.84),
                 (add((x,0,0),radial(t+twist*.46,r*reach,y+lift*.59)),.23*r,.92),
                 (add((x,0,0),radial(t+twist,r*reach*.91,y+lift)),.082*r,.98)],"f1ffdc",7,soften=True)
        # Merge light across the sprays while retaining their curled tips.
        for v in range(first,len(m.points)):
            u,h,w = m.points[v]
            m.facing[v] = unit(((u-x)/r, .16+(h-y)*.34/lift+.22*y,w/r))
        m.mark(.1+.78*y,.35)
    m.export("cypress")


def palm_leaf():
    m = Canopy()
    def at(t):
        return (0,.34*t-.68*t**3,-t*(1-.14*t*t))
    m.sweep([(at(i/14),.016-.015*i/14,1) for i in range(15)],"fffac0",6)
    m.mark(.5,.37)
    for i in range(14):
        t = i/14
        r = .255*sin(pi*(t*.87+.09))
        for s in (-1,1):
            for j in range(8):
                f = j/7
                row = []
                for u in (-1,0,1):
                    p = add(at(t), (s*r*f,-r*f*f*.56-.015*abs(u),-.55*r*f+u*.044*sqrt(1-f*f*.99)))
                    v = m.point(p,paint("fffbd4",.79+.16*f+.05*cos(i)))
                    m.facing[v] = unit((s*f*.7,1,-u*.19))
                    row.append(v)
                if j:
                    for b in (0,1):
                        m.faces.extend([(last[b],last[b+1],row[b]),(row[b],last[b+1],row[b+1])])
                last = row
            m.mark(.15+.7*t,.37+.6*t)
    m.export("frond")


def trunk(name):
    m = Model()
    olive = name=="olive"
    pine = name=="conifer"
    wood = "886043" if not olive else "82634f"
    def grain(p,t,i,c):
        x,y,z = p
        flute = sin(6*t+y*7)+.48*sin(11*t-y*6)
        return (x*(1+.07*flute),y,z*(1+.07*flute)),mul(c,.95+.09*flute)
    def branch(p,t,i,c):
        # Carry the flutes round bends using the sweep's local frame.
        flute = .093*sin(3*t+.47*i)+.046*sin(5*t-.36*i)
        return p,mul(c,1+flute)

    if pine:
        rows = [(-.05,.068,.66),(.04,.044,.9),(.36,.033,.84),(.8,.013,.8)]
    else:
        rows = [(-.06,.12,.6),(.02,.092,.83),(.1,.065,1),(.22,.054,1),(.32,.058,.93),
                (.43,.046,.94),(.58,.032,.79),(.74,.015,.81),(.84,.001,.9)]
    m.profile(O,rows,wood,18,deform=grain)
    if not pine:
        for i,(x,y,z) in enumerate(m.points):
            bend = (.035 if olive else .018)*sin(y*13)
            m.points[i] = (x+bend,y,z+.013*sin(y*16))
        for i in range(6):
            a = i*tau/6+.085*sin(3.5*i)
            m.sweep([(radial(a,.025,.125),.035,.84),(radial(a,.07,.046),.032,.98),
                     (radial(a+.14,.125,.003),.021,.95),(radial(a+.22,.17,-.026),.006,.7)],wood,8,Y)
            start = .298+.041*(i%3)
            fork = radial(a+.17,.156,.49+.033*cos(i*2.1))
            elbow = radial(a+.09,.225,.58+.037*cos(i*1.7))
            m.sweep([((-.018,start,0),.032,.74),(radial(a,.067,start+.076),.024,.91),
                     (fork,.019,.96),(elbow,.011,.9),
                     (radial(a,.25,.67+.05*sin(i)),.002,.83)],wood,9,soften=True,deform=branch)
            for s in (-1,1):
                level = .63+.045*sin(4*a+s)
                angle = a+.16+s*.34
                mid = radial(angle,.238,level)
                m.sweep([(fork,.014,.81),(radial(a+.18+s*.24,.21,.555+.021*s),.009,.98),
                         (mid,.005,.91),(radial(angle+s*.18,.28,level+.085),.001,.92)],
                        wood,7,soften=True,deform=branch)
                m.sweep([(mid,.004,.79),(radial(angle-s*.06,.275,level+.034),.003,.87),
                         (radial(angle-s*.19,.31,level+.049),.0009,.94)],wood,5,soften=True)
        for i in range(4):
            m.sweep([((.015,.555,0),.016,.8),(radial(i*1.57,.078,.695),.011,.92),
                     (radial(i*1.57+.26,.145,.825),.003,.89)],wood,7,soften=True,deform=branch)
    m.save("woodland/"+name)


def palm_trunk():
    m = Model()
    for i in range(14):
        def lean(p,t,j,c):
            x,y,z = p
            return (x+.17*y*y,y,z),mul(c,1+.045*sin(5*t))
        r = .044-.021*i/14
        m.profile(O,[((i+f)/14,r*w,b) for f,w,b in
                     [(-.24,.96,.68),(.38,1,.86),(.86,1.06,1),(1,.89,.92)]],"ac8258",10,deform=lean)
    for i in range(4):
        m.profile(add((.17,.965,0),radial(i*1.57,.034)),[(-.03,.009,.65),(-.01,.022,.85),
                  (.012,.021,1),(.03,.006,.95)],"815335",8)
    m.save("woodland/palm")


if __name__=="__main__":
    (OUT/"woodland").mkdir(exist_ok=True)
    crown("crown",6,108)
    crown("silver",5,100,True)
    crown("shrub",7,157)
    crown("hedge",5,51)
    spire("fir",7,.24)
    spire("pine",5,.28)
    cypress()
    palm_leaf()
    for kind in ("oak","olive","conifer"):
        trunk(kind)
    palm_trunk()
