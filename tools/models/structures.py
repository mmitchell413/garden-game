"""Rebuild player construction modules with python tools/models/structures.py.

Coordinates are in garden metres. Long rails are unit spans along X and are
fitted to the player's grid in PieceModel. Hose halves run toward +Z.
"""
from math import floor, pi, tau, cos, sin
from garden_kit import OUT, O, X, Y, Z, mul, paint, unit
from cottage import Relief
from market import HONEY, OAK, CREAM, BRASS, oval
from boundaries import flower

TEAL, IRON = "39796e", "464553"
GOLD, ROPE, INK = "be7840", "f2d397", "332c38"


def save(m, name):
    if isinstance(m, Relief):
        m.grain()
    m.save("structures/"+name,normal_overrides=m.normals)


def cloth_lid(m, height, radius, color, band, n=60, check=None):
    """A square of cloth gathered over a jar, with pleats that open towards its hem."""
    def gather(p, a, i, tint):
        x, y, z = p
        loose = (1, .62, .2, .1, .04, 0)[i]
        fold = sin(15*a+.8*sin(3*a))
        k = 1+.075*loose*fold+.03*loose*sin(4*a+.5)
        if check and (floor(a*10/tau*2)+(i > 2)+(i > 3)) % 2:
            tint = mul(paint(check), sum(tint)/max(sum(paint(color)), 1e-6))
        return (x*k, y-.016*loose*cos(4*a), z*k), mul(tint, 1+.16*loose*fold)
    m.profile((0, height, 0), [(-.047, radius*1.29, .84), (-.022, radius*1.16, .95), (0, radius*.97, .8),
                               (.018, radius*1.02, 1.05), (.036, radius*.9, 1.14), (.041, radius*.45, 1.1)],
              color, n, deform=gather)
    collar(m, (0, height, 0), radius*1.05, .013, band, n=32)
    for s in (-1, 1):
        m.cord([(0, height, radius*1.04), (s*.03, height+.017, radius*1.13), (s*.05, height, radius*1.12),
                (s*.026, height-.012, radius*1.1), (0, height, radius*1.06)], .0055, band, 6, Z, True)
        m.cord([(0, height, radius*1.08), (s*.017, height-.026, radius*1.2), (s*.026, height-.055, radius*1.24)],
               .005, band, 6, Z, True)


def collar(m, center, r, h, color, axis=Y, n=10):
    m.profile(center,[(-.5*h,r*.87,.64),(-.32*h,r,1),(.3*h,r,1.12),(.5*h,r*.91,.91)],
              color,n,axis=axis,ref=Y if abs(axis[0])>.9 else X)


def rope(m, loop, z, r=.024, color=ROPE):
    """A twisted rope that closes around a bundle. The loop runs in a plane across Z."""
    path = []
    for i in range(len(loop)):
        a, b, c, d = (loop[(i+k) % len(loop)] for k in (-1, 0, 1, 2))
        for k in range(5):
            t = k/5
            path.append(tuple(.5*(2*b[j]+(c[j]-a[j])*t+(2*a[j]-5*b[j]+4*c[j]-d[j])*t*t+(3*b[j]-a[j]-3*c[j]+d[j])*t**3) for j in (0, 1)))
    turns = max(1, round(len(path)*1.1/tau))
    rings = []
    for i, (x, y) in enumerate(path):
        a, b = path[i-1], path[(i+1) % len(path)]
        far = ((b[0]-a[0])**2+(b[1]-a[1])**2)**.5 or 1
        u, v = (b[1]-a[1])/far, (a[0]-b[0])/far
        ring = []
        for j in range(12):
            t = j*tau/12
            strand = cos(2*t-i*turns*tau/len(path))
            k = r*(1+.16*strand)
            ring.append(m.point((x-u*k*cos(t), y-v*k*cos(t), z+k*sin(t)), paint(color, .91+.13*strand)))
        rings.append(ring)
    for i in range(len(rings)):
        m.strip(rings[i-1], rings[i])


def plumbing():
    m = Relief()
    m.profile(O,[(-.08,.192,.56),(.14,.194,.77),(.24,.164,.95),(.55,.15,1),(.99,.148,1),
                 (1.12,.155,.93),(1.18,.123,1.16)],OAK,24,deform=lambda p, a, i, c: (
                     (p[0]*(1+.03*sin(3*a+i))+.012*sin(4*p[1]), p[1], p[2]*(1+.03*sin(3*a+i))), mul(c, 1+.06*sin(5*a+i))))
    m.mark("upright",0,.56)
    for y,r,h,c in ((.12,.211,.17,IRON),(.242,.189,.058,BRASS),(.71,.176,.062,TEAL),
                    (1.112,.198,.084,TEAL),(1.18,.176,.064,HONEY)):
        collar(m,(0,y,0),r,h,c)
    flower(m,0,.472,.157,.105,CREAM)
    collar(m,(0,.866,.159),.136,.072,GOLD,Z,18)
    collar(m,(0,.866,.204),.092,.044,BRASS,Z,12)
    m.cord([(0,.866,.204),(0,.866,.35),(0,.798,.394),(0,.73,.394)],.057,"dda451",12,X,True)
    m.cord([(0,.882,.276),(0,1.024,.276)],.032,IRON,9)
    for s in (-1,1):
        # A whittled cross handle, thicker at its ends.
        m.sweep([((0,1.028,.276),.024,.8),((.05*s,1.03,.276),.023,.95),((.1*s,1.032,.276),.036,1),
                 ((.145*s,1.033,.276),.039,1.06),((.162*s,1.033,.276),.022,1.12)],"b9543c",14,Z)
    collar(m,(0,1.055,.276),.037,.035,BRASS)
    m.cord([(0,.78,.394),(0,.665,.394),(-.169,.485,.414),(-.254,.233,.337),
            (-.18,.081,.202),(0,.057,.073),(0,.057,0)],.051,TEAL,10,X,True)
    for y,r,c in ((.712,.065,IRON),(.75,.073,BRASS),(.79,.068,GOLD)):
        collar(m,(0,y,.394),r,.042,c)
    save(m,"tap")

    m = Relief()
    bend = lambda t: (.085*sin(pi*min(1,t/.68))**2,.061,t)
    m.cord([bend(.8*i/40) for i in range(41)],.053,TEAL,20,X)
    for i in range(23):
        # Every band sits square to the hose where it bends.
        t = .06+.65*i/22
        along = unit(tuple(b-a for a,b in zip(bend(t-.005),bend(t+.005))))
        m.profile(bend(t),[(-.009,.052,.8),(-.006,.0575,.95),(0,.0595,1.05),(.006,.0575,1),(.009,.052,.85)],"5d9a8c" if i % 3 else ROPE,22,axis=along,ref=Y,caps=False)
    collar(m,(0,.061,.754),.071,.091,GOLD,Z)
    collar(m,(0,.061,.722),.073,.024,BRASS,Z)
    save(m,"hose")
    m = Relief()
    collar(m,(0,.065,0),.092,.107,TEAL, Y,14)
    collar(m,(0,.124,0),.057,.027,BRASS)
    save(m,"joint")

    m = Relief()
    m.profile(O,[(.015,.261,.68),(.053,.292,.96),(.101,.274,1.05),
                 (.132,.198,.85),(.162,.104,1.08)],"5b8496",40,deform=lambda p, a, i, c: ((p[0], p[1]+.004*sin(3*a), p[2]), mul(c, 1+.07*sin(6*a+2*i))))
    collar(m,(0,.10,0),.281,.032,"e8b457",Y,24)
    for i in range(6):
        a = i*pi/3
        m.profile((.206*cos(a),.128,.206*sin(a)),[(0,.026,.7),(.01,.024,1),(.017,.012,1.15),(.019,.002,1.2)],BRASS,14)
    m.profile(O,[(.134,.082,.82),(.212,.084,.95),(.244,.054,1),(.501,.046,.93),
                 (.54,.09,1),(.615,.077,1.16)],HONEY,24)
    m.mark("upright",len(m.points)-6*24-2,.6)
    for y,r in ((.206,.089),(.468,.064),(.541,.095)):
        collar(m,(0,y,0),r,.036,TEAL)
    for s in (-1,1):
        m.sweep([((0,.584,0),.045,.8),((.1*s,.586,0),.036,1),((.2*s,.59,0),.031,1),((.26*s,.608,0),.03,1.02),
                 ((.284*s,.64,0),.031,1),((.286*s,.693,0),.034,.95)],BRASS,16,Z,soften=True)
        for k in range(4):
            collar(m,((.085+.017*k)*s,.586,0),.043,.017,ROPE,X,16)
        collar(m,(.286*s,.677,0),.055,.06,GOLD)
        collar(m,(.286*s,.708,0),.034,.012,INK)
    oval(m,(0,.619,0),(.086,.066,.086),"b9543c",20)
    collar(m,(0,.682,0),.033,.024,BRASS)
    save(m,"sprinkler")


def cane(m,x,z,h,r):
    # Long pale facets running up the split cane, with a knuckle below the tip.
    def grain(p,t,i,color):
        strength = .99+.108*cos(4*t+.13*i)+.065*sin(7*t-.19*i)
        return p, mul(color,strength)

    m.profile((x,0,z),[(-.026,r,.55),(.19,r*1.1,.81),(.38*h,.98*r,1),
                        (.67*h,r,.96),(.68*h,r*1.08,.83),(.69*h,r,.99),
                        (.98*h,.94*r,.89),(h,.72*r,1.27)],"bb8956",12,deform=grain)
    for y in (.21,h-.131):
        collar(m,(x,y,z),r*1.26,.074,TEAL)
        collar(m,(x,y+.044,z),r*1.15,.024,BRASS)


def binding(m,x,y,z,r):
    for j in (-1,0,1):
        collar(m,(x,y+j*.034,z),r*(1.06 if j==0 else 1),.039,ROPE,Y,8)
    m.cord([(x-r*.66,y+.026,z+r*.73),(x+r*.41,y-.016,z+r*1.31),
            (x+r*.89,y-.114,z+r)],.017,"c99156",6,Y)


def supports():
    m = Relief()
    cane(m,.24,.1,8,.091)
    for y in (.68,1.53,3.12,4.8,6.5):
        binding(m,.24,y,.1,.116)
        # A diagonal turn catches the three wraps beneath the bow.
        m.cord([(.154,y-.05,.177),(.189,y,.218),(.21,y+.054,.204)],.019,ROPE,6,Z)
        m.cord([(.24,y,.218),(.36,y+.095,.237),(.431,y+.062,.253),
                (.39,y-.012,.249),(.24,y,.218)],.021,ROPE,7,Z,True)
        # A diagonal turn catches the three wraps beneath the bow.
        m.cord([(.154,y-.05,.177),(.189,y,.218),(.21,y+.054,.204)],.019,ROPE,6,Z)
        m.cord([(.24,y,.218),(.14,y-.147,.237),(.162,y-.242,.244)],.02,ROPE,6,Z,True)
    save(m,"stake")
    m = Relief()
    for z in (-.4,.4):
        for x in (-.74,.74):
            cane(m,x,z,4.1,.064)
            for y in (.5,1.4,2.3,3.2):
                binding(m,x,y,z,.072)
        for y in (.5,1.4,2.3,3.2):
            m.cord([(-.74,y,z),(0,y-.035,z),(.74,y,z)],.019,ROPE,6,Z,True)
        m.cord([(-.825,4.026,z),(.825,4.026,z)],.064,OAK,9,Y)
        for x in (-.4,0,.4):
            m.cord([(x,.486,z),(x,4.026,z)],.018,"dbb776",6)
            collar(m,(x,4.026,z),.077,.073,ROPE,X)
    save(m,"trellis")
    m = Relief()
    for x in (-.75,.75):
        for z in (-.75,.75):
            cane(m,x,z,2.2,.047)
            for y in (1.1,1.95):
                binding(m,x,y,z,.056)
    for y in (1.1,1.95):
        for i in range(-2,3):
            a = i*.375
            m.cord([(-.75,y,a),(.75,y,a)],.016,ROPE,6,Y)
            m.cord([(a,y+.009,-.75),(a,y+.009,.75)],.016,"e1b874",6,Y)
    save(m,"flower_net")

    m = Relief()
    for i in range(6):
        a = i*tau/6
        def at(h):
            r = .95+.03*h
            return (r*cos(a),h,r*sin(a))
        m.cord([at(0),at(6.56)],.034,"548078",8)
        for y in (.9,2.3,3.7,5.1,6.5):
            collar(m,at(y),.059,.112,GOLD,Y,8)
        oval(m,at(6.574),(.059,.058,.059),BRASS,7)
    for y in (.9,2.3,3.7,5.1,6.5):
        r = .95+.03*y
        m.cord([(r*cos(tau*i/36),y,r*sin(tau*i/36)) for i in range(37)],.029,"88a594",7,Y)
    save(m,"cage")


def beds():
    # One corrugation of a tin wall, soft as a pleat, with rolled edges above and below.
    m = Relief()
    rows, columns = 14, 20
    for face in (1, -1):
        last = None
        for i in range(rows+1):
            v = i/rows
            row = []
            for j in range(columns+1):
                u = j/columns
                wave = (.5-.5*cos(tau*u))**.8
                flat = min(1, 7*v, 7*(1-v))
                dent = .008*sin(9*v+2)*sin(5*v)*wave
                z = -.026+(.088*wave-dent)*flat+.02
                x = u-.5
                shade = .68+.36*wave+.1*v+.07*sin(23*v)*(1-wave)-.1*(v < .08)
                row.append(m.point((x, v, z if face > 0 else z-.05), paint("8fabae" if face > 0 else "7f989c", shade)))
            if last:
                for j in range(columns):
                    a, b, c, d = last[j], last[j+1], row[j+1], row[j]
                    m.faces += [(a, b, c), (a, c, d)] if face > 0 else [(a, c, b), (a, d, c)]
            last = row
    save(m,"rib")
    m = Relief()
    def dented(p, a, i, tint):
        k = 1+.02*sin(3*a+i)
        return (p[0]*k, p[1], p[2]*k), mul(tint, 1+.09*sin(2*a+i*1.7))
    m.profile(O,[(0,.156,.6),(.03,.162,.8),(.06,.15,.74),(.12,.138,.95),(.45,.136,1),(.86,.139,1.02),(.95,.152,.86),
                 (1.0,.17,.95),(1.05,.171,1.08),(1.1,.15,1.14),(1.13,.11,1.08),(1.15,.05,1.12),(1.153,.004,1.12)],TEAL,30,deform=dented)
    for y in (.17,.88):
        collar(m,(0,y,0),.15,.06,BRASS,Y,30)
        for i in range(8):
            a = pi*(i+.5)/4
            oval(m,(.149*cos(a),y,.149*sin(a)),(.013,.013,.013),"8a6a45",8)
    save(m,"steel_corner")
    m = Relief()
    m.profile(O,[(-.5,.065,.88),(-.469,.067,1),(-.2,.064,.95),(.1,.068,1.03),(.3,.065,.97),(.476,.067,1),(.5,.065,.85)],
              "b3c6bd",20,axis=X,ref=Y,deform=lambda p, a, i, c: (p, mul(c, 1+.1*sin(2*a+i*2.1))))
    save(m,"roll")

    # The cap of a corner post: a pillowed square of oak with its growth rings, and a round peg.
    m = Relief()
    def pillow(p, a, i, tint):
        square = (abs(cos(a))**6+abs(sin(a))**6)**(-1/6)
        k = square*(1+.012*sin(3*a+1))
        return (p[0]*k, p[1]+.005*sin(2*a), p[2]*k), mul(tint, 1+.06*sin(2*a+.6))
    m.profile(O,[(-.034,.146,.6),(-.026,.164,.8),(.006,.17,1),(.024,.163,1.1),(.03,.15,.86)],"985532",40,deform=pillow)
    top = len(m.points)
    m.profile(O,[(.026,.15,.8),(.044,.156,1),(.062,.142,1.12),(.071,.1,1.08),(.074,.004,1.05)],"d79854",40,deform=pillow)
    for i in range(top, len(m.points)):
        x, _, z = m.points[i]
        m.regions[i] = (30+(x+.02)/.17, (z-.015)/.17)
    m.profile((.004,.07,-.003),[(0,.036,.7),(.014,.037,1),(.024,.028,1.12),(.028,.004,1.15)],"8a5434",18)
    save(m,"post_cap")


def casting(m, y, w, h, back, front, color, radius, bevel):
    """Rounded stove casting with a rolled edge on both faces."""
    last = None
    for depth, inset, tint in [(back,bevel,.75),(back+.3*bevel,.3*bevel,.85),
                               (back+bevel,0,.91),(front-bevel,0,1),
                               (front-.3*bevel,.3*bevel,1.1),(front,bevel,1)]:
        ring = []
        for i,(sx,sy) in enumerate(((1,1),(-1,1),(-1,-1),(1,-1))):
            for j in range(7):
                angle = (i+j/6)*pi/2
                x = sx*(w/2-radius)+(radius-inset)*cos(angle)
                dy = sy*(h/2-radius)+(radius-inset)*sin(angle)
                ring.append(m.point((x,y+dy,depth),paint(color,tint+.23*dy/h)))
        if last:
            m.strip(last,ring)
        else:
            m.cap(ring[::-1])
        last = ring
    m.cap(last)


def frames():
    for name,r,color in (("rail",.056,"f3dfb4"),("trim",.058,TEAL)):
        m = Relief()
        def whittled(p, a, i, tint):
            x, y, z = p
            k = (abs(cos(a))**3+abs(sin(a))**3)**(-1/3)*(1+.03*sin(3*a+7*x)+.03*sin(11*x))
            worn = .1*(abs(x) > .46)
            return (x, y*k, z*k), mul(tint, 1+.05*sin(2*a+9*x)-worn)
        first = len(m.points)
        m.profile(O,[(-.5,r*.8,.75),(-.497,r*.96,.9),(-.47,r,1),(-.25,r*.97,.98),(0,r*1.02,1.03),(.25,r*.97,.98),
                     (.47,r,1),(.497,r*.96,.9),(.5,r*.8,.75)],color,20,axis=X,ref=Y,deform=whittled)
        m.mark("board",first,.24)
        save(m,name)
    m = Relief()
    m.profile(O,[(0,.107,.57),(.043,.109,.84),(.063,.074,1),(.89,.067,.97),
                 (.94,.093,.84),(.982,.099,1.1),(1,.084,1.05),
                 (1.008,.048,1.1),(1.011,.012,1.04)],"f0d9ab",20,soften=True)
    m.mark("upright",scale=.22)
    collar(m,(0,.085,0),.093,.037,TEAL,n=20)
    collar(m,(0,.915,0),.091,.029,GOLD,n=20)
    oval(m,(0,1,0),(.094,.049,.094),TEAL,20)
    save(m,"upright")
    m = Relief()
    m.profile(O,[(0,.083,.64),(.062,.106,.87),(.116,.069,1.1),(.19,.043,.87)],TEAL,24,soften=True)
    collar(m,(0,.134,0),.075,.032,GOLD,n=20)
    m.profile((0,.211,0),[(.099*sin(i*.15),.081*cos(i*.15),1+.13*sin(i*.15))
                          for i in range(-10,11)],BRASS,24)
    save(m,"finial")
    m = Relief()
    for s in (-1,1):
        m.cord([(0,0,0),(.127*s,-.142,0),(.25*s,-.208,0),(.32*s,-.201,0),
                (.375*s,-.154,0),(.37*s,-.103,0),(.336*s,-.075,0),
                (.295*s,-.087,0)],.026,TEAL,12,Z,True)
        oval(m,(.295*s,-.087,0),(.031,.031,.031),BRASS,16)
    m.profile(O,[(-.053,.139,.85),(-.049,.154,1),(-.037,.165,1.07),
                 (.037,.165,1.07),(.049,.154,1),(.053,.139,.85)],TEAL,40,axis=Z)
    for s in (-1,1):
        for i in range(7):
            a = tau*i/7
            def petal(p, angle, row, tint):
                x,y,z = p
                return (x*cos(a)-y*sin(a),x*sin(a)+y*cos(a),z),tint
            m.profile((0,.082,.055*s),[(.058*sin(t),.029*cos(t),1+.13*sin(t))
                      for t in (-1.5,-1.16,-.8,-.45,0,.45,.8,1.16,1.5)],
                      "ffdb77",14,deform=petal)
        oval(m,(0,0,.072*s),(.049,.049,.039),"e9983b",20)
    save(m,"crest")
    m = Relief()
    m.profile(O,[(0,.085,.71),(.072,.092,.87),(.253,.081,1),(.308,.067,.95),
                 (.32,.045,.8)],TEAL,20,soften=True)
    for y in (.095,.222):
        collar(m,(0,y,0),.101,.049,ROPE,n=20)
    save(m,"socket")
    m = Relief()
    casting(m,.338,.538,.535,-.243,.243,IRON,.098,.052)
    casting(m,.591,.582,.077,-.264,.264,"675362",.036,.029)
    casting(m,.348,.362,.333,.222,.266,GOLD,.082,.017)
    casting(m,.347,.297,.269,.258,.28,INK,.059,.009)
    casting(m,.345,.245,.213,.276,.289,"ed7832",.053,.006)
    for x in (-.071,0,.071):
        m.cord([(x,.231,.29),(x,.454,.29)],.012,IRON,12,Z)
    oval(m,(.183,.346,.274),(.029,.029,.031),BRASS,16)
    for x in (-.207,.207):
        for z in (-.183,.183):
            oval(m,(x,.06,z),(.066,.071,.066),IRON,16)
    m.profile(O,[(.605,.139,.67),(.703,.137,.95),(.789,.089,.87),(.85,.088,.93),
                 (2.25,.088,1),(2.324,.119,.94),(2.374,.119,1.12)],IRON,24,soften=True)
    for y in (.741,1.71,2.296):
        collar(m,(0,y,0),.112,.049,GOLD,n=24)
    m.profile(O,[(2.37,.078,.76),(2.441,.185,.77),(2.467,.186,1),
                 (2.54,.076,1.13),(2.553,.026,1.04)],TEAL,28,soften=True)
    save(m,"stove")


if __name__ == "__main__":
    (OUT/"structures").mkdir(exist_ok=True,parents=True)
    plumbing()
    supports()
    beds()
    frames()
