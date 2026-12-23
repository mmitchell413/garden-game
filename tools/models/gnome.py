"""Build the modular gnome meshes alongside the garden kit. Run with Python 3.10+."""
from math import cos, sin, pi, exp, sqrt
from garden_kit import Model, X, Y, Z, O, add, mul

WHITE = "ffffff"


def oval(m, center, size, color, n=12, rings=7, tilt=0):
    def shape(p, t, i, tint):
        x,y,z = (a*b for a,b in zip(p,size))
        return add(center, (x*cos(tilt)-y*sin(tilt), x*sin(tilt)+y*cos(tilt), z)), tint

    rows = []
    for i in range(rings+1):
        a = (i/rings-.5)*3.02
        rows.append((sin(a),cos(a),.91+.09*sin(a)))
    m.profile(O, rows, color, n, deform=shape)


def lock(m, path, color=WHITE, ref=Z, n=8):
    """Swept, tapered locks. Flatten the back so adjacent locks nest together."""
    def shape(p, t, i, tint):
        z = path[i][2]
        # Darker roots and sides separate the tufts in diffuse light.
        ridge = abs(cos(t))
        shade = .845 + .155*ridge if ref == Z else .94 + .06*ridge
        if i == 0 and path[i][1] < .03:
            shade *= .88
        return (p[0],p[1],z+.73*(p[2]-z)), mul(tint,shade)
    m.sweep([((x,y,z),r,s) for x,y,z,r,s in path],color,n,ref,deform=shape,soften=True)


def face():
    m = Model()
    # Rising cheekbones, warm flush fading out at the temples, shade below the brim.
    def cheeks(p, t, i, tint):
        x,y,z = p
        blush = exp(-((abs(x)-.133)/.067)**2-((y-.048)/.048)**2) if z < 0 else 0
        return (x,y,z*.948-.013*blush), (tint[0],tint[1]*(1-.33*blush),tint[2]*(1-.29*blush))
    m.profile(O,[(-.113,.054,.74),(-.088,.131,.87),(-.042,.178,.91),(.002,.205,.98),
                 (.037,.217,1),(.066,.219,1),(.093,.214,1),(.129,.206,.96),
                 (.165,.198,.85),(.209,.164,.73),(.255,.08,.74)],"f3b485",32,deform=cheeks)
    for side in [-1,1]:
        oval(m,(side*.215,.063,.002),(.054,.074,.043),"edaa7b",tilt=-side*.49)
        oval(m,(side*.234,.068,-.032),(.028,.042,.013),"cf7756",10,5,-side*.48)
        oval(m,(side*.076,.102,-.193),(.016,.022,.011),"301c1a",12,6)
        oval(m,(side*.076-.003,.113,-.203),(.0045,.005,.0025),"fff8e1",7,4)
        for j in range(3):
            x = [.117,.138,.146][j]
            oval(m,(side*x,[.059,.065,.05][j],[-.187,-.172,-.164][j]),
                 (.004,.0036,.004),"bd6948",6,4)
    oval(m,(0,.059,-.235),(.059,.047,.06),"ed9367",20,9)
    # A shallow smile peeks out from under the moustache.
    m.cord([(-.048,.013,-.191),(-.021,.001,-.204),(0,-.003,-.206),
            (.024,.001,-.204),(.047,.014,-.191)],.006,"864932",7,Y)
    m.save("gnome_face")

    m = Model()
    for s in [-1,1]:
        lock(m,[(s*.034,.146,-.201,.009,.91),(s*.056,.151,-.193,.016,1),
                (s*.09,.15,-.181,.016,1),(s*.116,.14,-.165,.01,.92)])
        # Hair over the ears and around the nape.
        for i in range(3):
            z = -.074 + .064*i
            lock(m,[(s*.176,.187,z,.03,.74),(s*.195,.116,z,.037,.98),
                    (s*.197,.068,z+.008,.031,.95),(s*.193,.018,z+.036,.009,.82)])
    for i in range(9):
        a = (i-4)*.30
        lock(m,[(sin(a)*r,y,cos(a)*r,w,b) for y,r,w,b in [
            (.189,.174,.052,.7),(.077,.187,.057,.95),(.005,.18,.05,.88),
            (-.048+.013*cos(i*3),.157,.01,.78)]],ref=X)
    m.save("gnome_hair")

    m = Model()
    for s in [-1,1]:
        for strand in range(3):
            path = []
            for i in range(16):
                a = i*.91+strand*2*pi/3
                width = .022-.00055*i
                path.append(((s*(.203+cos(a)*width),.04-.024*i,
                              -.092-.0075*i+sin(a)*width),width*1.2,1-.095*cos(a)))
            m.sweep(path,WHITE,6)
        oval(m,(s*.203,-.355,-.198),(.029,.044,.029),WHITE,9,5)
    m.save("gnome_braids")


def beard():
    m = Model()
    # Curved bib follows the jaw, then lifts forward over the tunic.
    rows = [(-.223,.033,-.245,.029,.77),(-.181,.102,-.232,.056,.88),
            (-.12,.153,-.195,.094,.96),(-.051,.189,-.138,.107,.89),
            (.009,.195,-.102,.095,.8),(.048,.166,-.07,.074,.76)]
    def bib(p,t,i,tint):
        _,r,z,d,_ = rows[i]
        return (p[0],p[1],p[2]*d/r+z),tint
    m.profile(O,[(y,r,b) for y,r,_,_,b in rows],WHITE,18,deform=bib)
    for s in [-1,1]:
        lock(m,[(s*.187,.069,-.088,.021,.77),(s*.194,.003,-.099,.035,.97),
                (s*.184,-.049,-.142,.038,.94),(s*.136,-.116,-.19,.008,.8)])
        for i in range(3):
            x = .043+.054*i
            lock(m,[(s*x,.009+.016*i,-.166+.025*i,.024,.8),
                    (s*(x+.013),-.061+.012*i,-.236+.034*i,.055,.98),
                    (s*(x+.010),-.124+.015*i,-.262+.028*i,.055-.004*i,.98),
                    (s*(x-.013),-.194+.021*i+.008*sin(i*5+s),-.28+.023*i,.033,.91),
                    (s*(x-.046),-.234+.03*i+.014*sin(i*5+s),-.27+.017*i,.006,.87)])
    lock(m,[(0,-.022,-.211,.019,.82),(.002,-.096,-.268,.046,1),
            (-.004,-.162,-.292,.05,1),(-.014,-.207,-.296,.033,.98),
            (.007,-.242,-.293,.005,.91)])
    for s in [-1,1]:
        lock(m,[(s*.003,.032,-.228,.011,.93),(s*.036,.023,-.235,.035,1),
                (s*.077,.002,-.245,.033,1),(s*.117,-.008,-.231,.028,.94),
                (s*.155,.007,-.211,.004,.95)],n=11)
        # Short, raised sweeps at the temples and below the moustache.
        for i in range(2):
            x = .069+.05*i
            lock(m,[(s*x,-.022,-.245+.032*i,.009,.74),
                    (s*(x+.018),-.066,-.265+.029*i,.027,.91),
                    (s*(x+.015),-.107,-.29+.034*i,.024,1),
                    (s*(x-.001),-.139,-.302+.034*i,.013,.95),
                    (s*(x-.026),-.15+.016*i,-.298+.034*i,.003,.83)])
    m.save("gnome_beard")

def hats():
    for kind in range(4):
        m = Model()
        rows = [(.155,.202,.64),(.164,.244,.82),(.173,.253,.98),
                (.189,.255,1.06),(.209,.25,1),(.231,.244,1),(.234,.234,.78)]
        if kind == 0:
            rows += [(.25,.233,.95),(.322,.209,.97),(.334,.202,.95),
                     (.365,.195,.95),(.455,.158,1),(.511,.13,.92),
                     (.53,.122,.94),(.558,.114,.96),(.642,.085,1),
                     (.707,.061,.97),(.762,.031,1),(.781,.018,1),(.784,.006,1)]
        elif kind == 1:
            rows += [(.34,.204,.97),(.412,.166,1),(.467,.122,.97),(.49,.074,.85)]
        elif kind == 2:
            rows = [(.18,.19,.7),(.178,.345,.81),(.18,.405,.89),(.202,.414,1),
                    (.193,.38,.98),(.218,.244,.88),(.239,.236,.77),
                    (.29,.225,.97),(.375,.192,1),(.445,.124,.96),(.458,.047,.84)]
        else:
            rows += [(.304,.216,.95),(.435,.16,1),(.53,.117,.97),(.594,.08,.86)]
        def felt(p,t,i,tint):
            x,y,z = p
            h = max(0,(y-.22)/.56)
            roll = .009*sin(t*3+.6)+.014*x-.035*z
            lean = (.18 if kind == 0 else .038)*h*h
            fold = sin(3*t+18*y)*.012 + sin(5*t-9*y)*.004
            y += (roll+fold*h*3+.032*max(0,sin(t))**2)*(1-h)
            if i in (9,13) and kind == 0:
                x *= 1+.067*cos(2*t+.35)
                y += .012*cos(t+.5)
            if kind == 1:
                x += .114*h
            return (x-.086*h**2,y,z+lean),mul(tint,.95+.035*cos(t*4+y*15))
        m.profile(O,rows,"ede1d5",24,deform=felt,soften=True)
        if kind == 1:
            m.sweep([((x,y,.038),r,b) for x,y,r,b in [
                (.06,.37,.143,.84),(.137,.43,.13,1),(.208,.442,.108,1),
                (.281,.395,.086,.93),(.325,.298,.062,.95),(.356,.18,.03,1)]],
                WHITE,14,Z,soften=True)
        if kind == 3:
            m.sweep([((0,y,z),r,b) for y,z,r,b in [
                (.551,.016,.092,.94),(.628,.037,.08,1),(.674,.095,.062,1),
                (.669,.177,.05,.93),(.611,.216,.042,.9),(.558,.189,.032,1),
                (.563,.149,.019,.84)]],WHITE,14,soften=True)
        m.save("gnome_hat_"+str(kind))


def clothes():
    m = Model()
    def wool(p,t,i,tint):
        x,y,z = p
        front = max(0,sin(t))
        fold = .029*cos(6*t+.7+4*y)+.023*sin(9*t-6*y)
        weight = max(0,(.422-y)/.163)
        r = 1+fold*(.35+weight)
        split = front**110
        return (x*r,y+.061*weight**3*split+.012*sin(t*2)*weight,z*r*.91),mul(tint,1-.26*split+fold*1.65)
    m.profile(O,[(.255,.259,.68),(.258,.293,.83),(.271,.299,1),(.319,.291,.98),
                 (.408,.262,.8),(.456,.265,.86),(.478,.279,.97),(.536,.27,1),
                 (.608,.245,.99),(.679,.219,1),(.726,.185,.92),(.764,.125,.85)],
              WHITE,38,deform=wool,soften=True)
    m.profile(O,[(.694,.169,.72),(.719,.192,.93),(.75,.186,1),(.787,.156,.95),
                 (.79,.138,.7)],WHITE,22)
    # Linen mending stitches across the right shoulder blade.
    for i in range(5):
        x = .035+i*.022
        y = .546+.021*i
        z = sqrt((.268-.38*(y-.546))**2-x*x)*.91
        m.cord([(x-.006,y+.005,z+.004),(x+.006,y-.005,z+.002)],.0035,"fffde1",5,Z)
    m.save("gnome_coat")

    m = Model()
    def waist(p,t,i,tint):
        x,y,z = p
        return (x,y-.012*sin(t+1),z*.92),tint
    m.profile(O,[(.383,.275,.67),(.388,.284,.97),(.401,.283,1),(.454,.279,1),
                 (.463,.278,1.1),(.467,.271,.78)],"73442b",28,deform=waist)
    # Buckle and keeper.
    for side in [-1,1]:
        m.cord([(side*.06,.366,-.268),(side*.06,.461,-.268)],.011,"ce924c",8)
        m.cord([(-.061,.414+side*.047,-.268),(.061,.414+side*.047,-.268)],.011,"dfaa58",8,Y)
    m.cord([(-.059,.415,-.27),(.015,.415,-.276)],.006,"d5a051",6,Y)
    m.cord([(-.106,.379,-.248),(-.108,.463,-.244)],.015,"925532",8)
    for i in range(3):
        a = .38+i*.168
        oval(m,(.282*sin(a),.409,-.262*cos(a)),(.007,.007,.006),"492919",6,4)
    for y,z in [(.511,-.25),(.574,-.236),(.319,-.265)]:
        oval(m,(.018,y,z),(.013,.013,.009),"c0854c",8,4)
    m.save("gnome_belt")

    m = Model()
    m.profile(O,[(-.173,.065,.69),(-.127,.077,.86),(-.109,.094,.96),
                 (-.069,.107,1),(-.043,.1,.86),(.018,.113,1),(.066,.089,.78)],
              "945335",14)
    def foot(p,t,i,tint):
        x,y,z = p
        return (x,y,z*(1.53 if z<0 else 1.04)-.011),tint
    m.profile(O,[(-.30,.091,.58),(-.293,.105,.81),(-.27,.108,.92),(-.265,.104,.66),
                 (-.25,.103,1),(-.212,.097,1.08),(-.19,.074,1),(-.18,.047,.83)],
              "684534",18,deform=foot,soften=True)
    m.profile(O,[(-.247,.088,.84),(-.194,.084,.94),(-.158,.082,1),
                 (-.154,.093,.8),(-.123,.096,1.04),(-.118,.079,.86)],"64402b",16)
    m.save("gnome_leg")


if __name__ == "__main__":
    face()
    beard()
    hats()
    clothes()

