"""Build the handheld tools with Python 3.10+. Run beside garden_kit.py.
The grip is at the origin, blades extend along -Z. Each shear half is
built about its pivot so both blades and finger loops rotate together.
"""
from math import cos, pi, sin, tau
from garden_kit import Model, O, X, Y, Z, add, mul, paint

ASH = "b07843"
OAK = "94512c"
BRASS = "cf9552"
STEEL = "828d98"
IRON = "4e5967"
CORD = "d9b679"


def band(m, z, r, color, width=.014):
    m.profile((0,0,z), [(-width/2,r*.93,.78),(-width*.33,r,1),
                        (width*.33,r,1.1),(width/2,r*.93,.86)], color, 14, Z)


def stud(m, center, r, axis=Y):
    m.profile(center, [(-r*.4,r,.66),(0,r,1),(r*.36,r*.76,1.16),(r*.48,r*.34,1.22)],
              BRASS, 10, axis, ref=Y if axis[2] else Z)


def shaft(m, length, end):
    m.profile(O, [(-length,.028,.77),(-length+.085,.029,.97),(-.35,.024,1.04),
                  (-.15,.026,1),(.05,.027,.93),(end-.025,.032,1.06),
                  (end-.006,.032,1),(end,.024,.86)], ASH, 16, Z)
    # Bound repair at the grip, with overlapping turns of flax.
    for i in range(5):
        band(m, -.113+i*.009, .029, CORD if i%2 else "bb9358", .010)
    band(m, -length+.058, .035, BRASS, .021)
    band(m, -length+.082, .031, OAK, .012)


def plate(m, rows, thickness, center, hoe=False):
    """Cross sections give the cutting edge a bright bevel and a darker back.
    Each row supplies distance, half-width, depth, dish, tint and lateral offset.
    """
    for i,(length,width,depth,cup,shade,offset) in enumerate(rows):
        ring = []
        for face in [1,-1]:
            for u in [-1,-.92,-.67,-.34,0,.34,.67,.92,1]:
                a = abs(u)
                x = offset + face*u*width
                y = depth + cup*u*u + face*thickness*(.32 if a==1 else 1)
                pos = (x,-length,-y) if hoe else (x,y,-length)
                tone = 1.38 if a==1 else .82+.22*a
                if face < 0:
                    tone *= .85
                ring.append(m.point(add(center,pos),paint(STEEL,shade*tone)))
        if i:
            m.strip(last,ring)
        else:
            m.cap(ring[::-1])
        last = ring
    m.cap(last)


def shovel():
    m = Model()
    shaft(m,.596,.152)
    # Split yoke and rounded cross grip.
    for s in [-1,1]:
        m.cord([(0,0,.131),(.007*s,0,.164),(.084*s,0,.228),
                (.096*s,0,.269),(.096*s,0,.301)],.017,IRON,10,Y,True)
        stud(m,(.113*s,0,.294),.011,mul(X,s))
    m.profile((0,0,.294),[(-.103,.02,.68),(-.085,.027,.87),(-.062,.024,1),
                          (0,.023,1.08),(.062,.024,1),(.085,.027,.87),(.103,.02,.68)],
              OAK,14,X,ref=Y)
    band(m,.134,.034,IRON,.05)
    band(m,.107,.033,BRASS)
    plate(m,[(0,.082,0,.023,.86,0),(.013,.118,0,.041,1,0),
             (.039,.129,-.004,.048,1,0),(.143,.126,.009,.043,.97,0),
             (.211,.115,.025,.033,1,0),(.258,.096,.042,.022,1.07,0),
             (.308,.046,.064,.008,1.15,0),(.327,.012,.073,0,1.29,0)],
          .006,(0,-.012,-.633))
    for s in [-1,1]:
        m.cord([(.038*s,.006,-.642),(.082*s,.017,-.643),(.119*s,.032,-.651)],
               .012,IRON,10,Z)
    m.profile(O,[(-.771,.006,.84),(-.683,.022,1),(-.628,.029,.92),
                 (-.568,.033,1),(-.542,.032,.76)],IRON,16,Z)
    for z,y in [(-.575,.033),(-.654,.028)]:
        stud(m,(0,y,z),.011)
    m.save("shovel")


def hoe():
    m = Model()
    shaft(m,.663,.268)
    band(m,.233,.034,OAK,.022)
    m.profile(O,[(-.707,.022,.76),(-.689,.034,1),(-.615,.034,1),(-.609,.03,.8)],IRON,14,Z)
    stud(m,(0,.034,-.654),.011)
    m.cord([(0,0,-.68),(0,.005,-.735),(0,-.017,-.784),
            (0,-.047,-.794),(0,-.089,-.776)],.022,IRON,12,X,True)
    plate(m,[(0,.052,0,.004,.74,0),(.014,.104,-.005,.009,.86,0),
             (.034,.128,-.015,.014,1,0),(.127,.151,-.066,.018,1,0),
             (.146,.151,-.076,.018,1.22,0),(.157,.143,-.081,.017,1.38,0)],
          .007,(0,-.062,-.783),True)
    for s in [-1,1]:
        stud(m,(s*.046,-.091,-.764),.01,Z)
    m.save("hoe")


def trowel():
    m = Model()
    m.profile(O,[(-.121,.025,.71),(-.094,.036,1),(-.073,.038,1.08),
                 (-.054,.032,1),(.029,.028,.98),(.071,.039,1),
                 (.091,.038,.94),(.108,.026,.87),(.115,.012,.75)],OAK,16,Z,soften=True)
    band(m,-.104,.037,BRASS,.032)
    band(m,.068,.039,BRASS,.009)
    stud(m,(0,.035,.086),.009)
    m.cord([(0,0,-.113),(0,0,-.147),(0,-.028,-.186),(0,-.027,-.236)],
           .014,IRON,12,X,True)
    plate(m,[(0,.026,0,.004,.76,0),(.018,.062,-.005,.026,.89,0),
             (.055,.075,-.008,.037,1,0),(.093,.074,-.006,.035,1,0),
             (.162,.055,.014,.022,1.05,0),(.215,.024,.037,.007,1.1,0),
             (.239,.006,.047,0,1.26,0)],.0045,(0,-.034,-.177))
    stud(m,(0,-.014,-.217),.008)
    m.save("trowel")


def soft_brush():
    """A painter's mop: slim handle, brass collar, and a full head with pollen on its tip."""
    m = Model()
    m.profile(O,[(-.128,.017,.8),(-.09,.021,1),(-.03,.024,1.05),(.035,.021,1),
                 (.11,.014,.97),(.168,.012,1.04),(.18,.007,.86)],"be4431",14,Z,soften=True)
    band(m,.13,.016,"f1dfb7",.03)
    m.profile(O,[(-.186,.027,1.1),(-.176,.029,1),(-.134,.022,.92),(-.118,.02,.76)],BRASS,16,Z)
    band(m,-.166,.03,BRASS,.01)
    band(m,-.142,.025,BRASS,.008)

    # The core stands behind a coat of separate locks, which part a little and meet in a pollen-dipped tip.
    m.profile(O,[(-.176,.024,.6),(-.21,.034,.68),(-.25,.037,.72),(-.29,.026,.78),(-.314,.009,.85)],"c79a66",22,Z)
    for ring, count, swell, reach in ((0, 13, 1.0, .322), (1, 9, .7, .33)):
        for i in range(count):
            a = tau*(i+.5*ring)/count
            k = i*2.4+ring
            path = []
            for j in range(9):
                t = j/8
                r = (.0225+.0215*sin(pi*min(1,t*1.12)**.85))*swell*(1-.86*t**5)
                twist = a+.16*sin(k)*t+.1*sin(5*t+k)
                path.append(((r*cos(twist),r*sin(twist),-.176-(reach-.176+.006*sin(k*3))*t),(.0082+.0045*sin(pi*t))*(1-.84*t**4)*swell**.3,.84+.24*t))
            def dipped(p, b, j, tint):
                # Fine hairs run along each lock. The dip has an uneven edge.
                hair = 1+.07*cos(4*b+k)
                end = p[2] < -.288+.007*sin(k*2.3)
                near = p[2] < -.279+.007*sin(k*2.3)
                tone = mul((.95,.68,.2),1.03) if end else mul((.93,.76,.42),1) if near else tint
                return p, mul(tone,hair*(1 if not end else .93+.1*(j-6)/2))
            m.sweep(path,("e3c79c","d6b484","edd6b0")[i%3],10,X,deform=dipped)
    m.save("soft_brush")


def shears():
    for side in [-1,1]:
        m = Model()
        y = .006*side
        # A red oval bow and forged tang per blade. The cutting edges meet
        # along x=0 with the bevels on opposite sides of the pivot.
        m.cord([(0,y,-.016),(0,y,.024),(-side*.031,y,.051),(-side*.047,y,.066)],
               .012,IRON,10,Y,True)
        bow = []
        for i in range(25):
            t = i*tau/24
            bow.append(((-side*(.048+.035*sin(t)),y,.139-.079*cos(t)),.0125,1+.08*cos(2*t)))
        m.sweep(bow,"be4431",10,Y,caps=False)
        plate(m,[(l,w,0,0,shade,side*x) for l,w,x,shade in [
            (-.018,.011,.001,.8),(.002,.021,.002,.86),(.036,.018,.014,.94),
            (.079,.016,.016,1),(.14,.011,.011,1.03),(.187,.005,.005,1.16),
            (.197,.002,.002,1.21)]],.005,(0,y,0))
        if side == 1:
            m.profile(O,[(-.018,.019,.69),(-.012,.022,.98),(.013,.022,1),(.016,.019,1.15)],IRON,14)
            stud(m,(0,.018,0),.014)
            m.cord([(-.007,.024,0),(.007,.024,0)],.0016,"695037",6,Y)
        m.save("shears_"+("upper" if side==1 else "lower"))


def basket():
    m = Model()
    posts = 16
    def pos(t, r, h):
        return (r*cos(t),h,-.066-r*.83*sin(t))
    # Warm, closed floor with a darker interior.
    m.profile((0,0,-.066),[(-.316,.121,.67),(-.309,.137,.9),(-.292,.142,.88),
                           (-.288,.13,.68)],"ab6834",32,
              deform=lambda p,t,i,c: ((p[0],p[1],-.066+(p[2]+.066)*.83),c))
    for j in range(posts):
        t = j*tau/posts
        m.cord([pos(t,.132,-.303),pos(t,.171,-.217),pos(t,.195,-.141)],
               .0095,"92512b",6)
    # Closed wicker ribbons alternately pass inside and outside each stake.
    for row in range(8):
        h = -.293 + row*.020
        for j in range(posts*2):
            t = tau*j/(posts*2)
            weave = cos(t*posts/2 + row*tau/2)
            radius = .143 + .007*row + .009*weave
            ring = []
            for dr,dy,light in [(-.009,-.011,.69),(-.009,.011,.97),(.005,.011,1.09),
                                (.009,.006,1.05),(.009,-.007,.88),(.004,-.011,.65)]:
                tint = paint("b97a41" if row%2 else "ae6936",light+.1*weave)
                ring.append(m.point(pos(t,radius+dr,h+dy+.002*sin(3*t)),tint))
            if j:
                m.strip(last,ring)
            else:
                first = ring
            last = ring
        m.strip(last,first)
    for y,r in [(-.302,.14),(-.145,.196)]:
        m.sweep([(pos(i*tau/40,r,y),.013,1+.06*cos(i*tau/5)) for i in range(41)],
                "965329",8,Y,caps=False)
    for s in [-1,1]:
        m.cord([(0,-.184,-.066+s*.157),(0,-.084,-.066+s*.152),
                (0,-.035,-.066+s*.119),(0,-.004,-.066+s*.07),(0,0,-.066)],
               .014,"9a592c",10,X,True)
        stud(m,(0,-.165,-.066+s*.174),.012,mul(Z,s))
    for j in range(8):
        band(m,-.069+j*.013,.017,"d6a05d" if j%2 else "bf8546",.014)
    m.save("basket")


if __name__ == "__main__":
    shovel()
    hoe()
    trowel()
    soft_brush()
    shears()
    basket()
