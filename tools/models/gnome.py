"""Build the modular gnome meshes alongside the garden kit. Run with Python 3.10+."""
from math import cos, sin, pi, exp, sqrt
from garden_kit import Model, X, Y, Z, O, add, mul, paint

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


def lock(m, path, color=WHITE, ref=Z, n=12):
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
        socket = exp(-((abs(x)-.077)/.045)**2-((y-.103)/.033)**2) if z < 0 else 0
        return (x,y,z*.948-.017*blush+.008*socket), (tint[0],tint[1]*(1-.33*blush),tint[2]*(1-.29*blush))
    m.profile(O,[(-.113,.054,.74),(-.088,.131,.87),(-.042,.178,.91),(.002,.205,.98),
                 (.037,.217,1),(.066,.219,1),(.093,.214,1),(.129,.206,.96),
                 (.165,.198,.85),(.209,.164,.73),(.255,.08,.74)],"f3b485",64,deform=cheeks,soften=True)
    # Knit the bridge and rounded tip into the same surface as the cheeks.
    # Column 16 faces forward. Rows 6..12 span the mouth to the eye line.
    def index(k,row):
        return row*64+16+k
    rim = ([index(k,6) for k in range(-3,3)] +
           [index(3,i) for i in range(6,12)] +
           [index(k,12) for k in range(3,-3,-1)] +
           [index(-3,i) for i in range(12,6,-1)])
    hole = {index(k,i) for k in range(-3,4) for i in range(6,13)}
    m.faces = [f for f in m.faces if not hole.issuperset(f)]
    for depth,width,height,y,tone in [
            (.204,.050,.041,.057,"f1a879"),(.219,.049,.040,.055,"efa172"),
            (.235,.054,.042,.051,"ee976d"),(.252,.052,.039,.049,"ea9065"),
            (.266,.042,.032,.049,"ef9467"),(.275,.027,.021,.049,"f1986a"),
            (.279,.012,.009,.049,"f29a6d")]:
        ring = []
        for j in range(24):
            a = -(j+3)*pi/12
            u,v = cos(a),sin(a)
            h = max(0,v) * max(0,(.24-depth)/.036)
            pos = (width*u*(1-.14*v-.19*h),y+height*v,-depth+.009*h*h)
            ring.append(m.point(pos,paint(tone,.97+.05*v)))
        m.strip(rim,ring)
        rim = ring
    m.cap(rim)
    compact_surface(m)
    m.mark("dwarf_face")
    for side in [-1,1]:
        # One folded ear surface, from the back through the outer roll and
        # into a recessed concha. The lobule narrows into the cheek.
        def ear(p,t,i,c):
            x,y,z = p
            u = side*x
            sweep = .42*y+.006*(y/.07)**2
            width = .72+.11*sin(21*y)
            return (side*(.214+sweep+u*width),.062+y,z-.20*u),c
        m.profile(O,[(h,r,k) for h,r,k in [
            (-.039,.013,.73),(-.028,.049,.89),(-.007,.068,.96),
            (.013,.073,1.04),(.026,.066,1.08),(.033,.055,1.02),
            (.026,.044,.88),(.012,.036,.72),(.007,.022,.77),
            (.012,.006,.91)]],"efa579",32,axis=(0,0,-1),deform=ear,soften=True)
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
        for j in (-1,0,1):
            lock(m,[(s*.203,-.309,-.203,.016,.81),
                    (s*(.203+j*.013),-.349,-.208,.018,.96),
                    (s*(.203+j*.019),-.367,-.196,.014,1),
                    (s*(.198+j*.022),-.393+.011*abs(j),-.18,.002,.93)])
    m.save("gnome_braids")


def accessories():
    m = Model()
    # Wrap the hair around the tie, curling in towards the centre at the back.
    def twist(p,a,i,c):
        x,y,z = p
        phase = a*8+z*34
        r = 1+.069*cos(phase)
        return (x*r,.054+y*r*.86,z),mul(c,.91+.087*cos(phase))
    m.profile(O,[(.148,.046,.65),(.197,.089,.86),(.236,.113,1),(.27,.11,1),
                 (.302,.093,1.07),(.325,.064,1),(.32,.037,.92),(.299,.012,.67)],
              WHITE,48,axis=Z,deform=twist,soften=True)
    m.save("gnome_bun")
    m = Model()
    for s in (-1,1):
        m.profile((s*.203,-.32,-.203),[(-.016,.029,.77),(-.011,.036,1),
                  (0,.034,.88),(.008,.036,1.07),(.016,.03,.97)],WHITE,14)
        for j in (-1,1):
            m.sweep([((s*(.203+j*x),y,z),r,k) for x,y,z,r,k in [
                (.002,-.319,-.234,.008,.91),(.023,-.323,-.242,.012,1.08),
                (.038,-.343,-.24,.011,.96),(.043,-.356,-.231,.004,.86)]],WHITE,8,Z)
    m.save("gnome_ribbons")
    m = Model()
    def yarn(p,a,i,c):
        x,y,z = p
        r = 1+.085*cos(9*a+y*25)
        return (.36+x*r,y+.004*sin(5*a),.038+z*r),c
    m.profile(O,[(.084,.029,.75),(.09,.046,.91),(.105,.044,1),(.14,.029,1),
                 (.154,.024,.77),(.16,.033,.95),(.173,.034,1.07),(.185,.024,.95)],
              WHITE,36,deform=yarn)
    m.save("gnome_tassel")


def beard():
    m = Model()
    # Curved bib follows the jaw, then lifts forward over the tunic.
    rows = [(-.223,.033,-.245,.029,.77),(-.181,.102,-.232,.056,.88),
            (-.12,.153,-.195,.094,.96),(-.051,.189,-.138,.107,.89),
            (.009,.195,-.102,.095,.8),(.048,.166,-.07,.074,.76)]
    def bib(p,t,i,tint):
        _,r,z,d,_ = rows[i]
        return (p[0],p[1],p[2]*d/r+z),tint
    m.profile(O,[(y,r,b) for y,r,_,_,b in rows],WHITE,28,deform=bib,soften=True)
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
    # Round the lower locks into a short, full beard under the moustache.
    for index, (x,y,z) in enumerate(m.points):
        chin = min(1, max(0, (-y-.035)/.18))
        m.points[index] = (x*(1+.11*chin), y+chin*chin*.043, z+.021*chin)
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
            lean = (.145 if kind == 0 else .038)*h*h
            fold = sin(3*t+18*y)*.012 + sin(5*t-9*y)*.004
            y += (roll+fold*h*3+.032*max(0,sin(t))**2)*(1-h)
            if i in (9,13) and kind == 0:
                x *= 1+.092*cos(2*t+.35)
                z *= .96+.054*sin(2*t+.35)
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


def knit_sleeves(m):
    """Open two armholes in the 60-column coat and knit out to the cuffs.
    UV.x selects the side, UV.y is the fraction of the arm rotation.
    """
    weights = [(0,0)] * len(m.points)
    for side,center in ((-1,30),(1,0)):
        def index(k,row):
            return 60*row+(center+k)%60

        # Use the very same vertices on the coat and sleeves, including normals.
        hole = {index(k,h) for k in range(-4,5) for h in range(15,24)}
        m.faces = [face for face in m.faces if not hole.issuperset(face)]
        last = ([index(k,15) for k in range(-4,4)] +
                [index(4,h) for h in range(15,23)] +
                [index(k,23) for k in range(4,-4,-1)] +
                [index(-4,h) for h in range(23,15,-1)])
        for j,k in enumerate(last):
            a = (j-12)*pi/16
            x,y,z = m.points[k]
            m.points[k] = (x,.46*y+.54*(.637+.092*sin(a)),.45*z-.055*side*cos(a))
        # Ease in and out of the elbow fold, ending in a rolled knit cuff.
        for d,r,w,light in [(.074,.099,.16,1),(.1,.102,.41,1),(.124,.099,.73,.99),
                            (.148,.091,.92,.95),(.161,.088,1,.94),(.17,.083,1,.87),
                            (.18,.085,1,.96),(.196,.081,1,1),(.209,.078,1,.98),
                            (.216,.073,1,.84),(.22,.065,1,.76),(.224,.068,1,.99),
                            (.23,.069,1,1.06),(.259,.065,1,1),(.267,.069,1,1.04),
                            (.272,.065,1,.88),(.273,.049,1,.69)]:
            ring = []
            for j in range(32):
                a = (j-12)*pi/16
                fold = sin(5*a+d*21)*.002 if d<.22 else .0017*cos(16*a)
                bend = sin(pi*(d-.074)/.199)
                radius = r+fold
                x = .213+d+.006*sin(2*a+.8)*bend
                y = .65+radius*sin(a)
                z = -side*radius*cos(a)+.019*bend
                ring.append(m.point((side*x,y,z),mul((.98,.98,.93),light+fold*26)))
                weights.append((int(side>0),w))
            m.strip(last,ring)
            last = ring
        m.cap(last)
    used = compact_surface(m)
    return [weights[k] for k in used]


def compact_surface(m):
    # Drop the interior of the cut-outs before the normal pass.
    used = sorted({k for f in m.faces for k in f})
    ids = {k:i for i,k in enumerate(used)}
    m.points = [m.points[k] for k in used]
    m.colors = [m.colors[k] for k in used]
    m.faces = [tuple(ids[k] for k in face) for face in m.faces]
    # A missed stitch or reversed face leaves an unmatched directed edge.
    edges = {(a,b) for face in m.faces for a,b in zip(face, (*face[1:],face[0]))}
    assert len(edges) == 3*len(m.faces) and all((b,a) in edges for a,b in edges)
    return used


def clothes():
    m = Model()
    def wool(p,t,i,tint):
        x,y,z = p
        front = max(0,sin(t))
        fold = .019*cos(6*t+.7+4*y)+.014*sin(9*t-6*y)
        weight = max(0,(.422-y)/.163)
        # Short diagonal pleats accumulate just above the cinched belt.
        gather = exp(-((y-.494)/.051)**2)
        pleat = sin(12*t+19*y+.71*sin(4*t))
        r = 1+fold*(.35+weight)+.022*gather*pleat
        split = front**110
        return (x*r,y+.061*weight**3*split+.012*sin(t*2)*weight,z*r*.91),mul(tint,1-.26*split+fold*1.65+gather*(.045*pleat-.055))
    m.profile(O,[(.255,.259,.68),(.258,.293,.83),(.271,.299,1),(.319,.291,.98),
                 (.408,.262,.8),(.456,.265,.86),(.478,.276,.97),(.51,.28,1),(.553,.274,1),
                 (.608,.258,1),(.654,.246,1),(.697,.222,.99),(.736,.176,.94),(.764,.125,.85)],
              WHITE,60,deform=wool,soften=True)
    m.profile(O,[(.694,.169,.72),(.719,.192,.93),(.75,.186,1),(.787,.156,.95),
                 (.79,.138,.7)],WHITE,22)
    # Linen mending stitches across the right shoulder blade.
    for i in range(5):
        x = .035+i*.022
        y = .546+.021*i
        z = sqrt((.268-.38*(y-.546))**2-x*x)*.91
        m.cord([(x-.006,y+.005,z+.004),(x+.006,y-.005,z+.002)],.0035,"fffde1",5,Z)
    m.save("gnome_coat",uv=knit_sleeves(m))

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
              "945335",24,soften=True)
    def foot(p,t,i,tint):
        x,y,z = p
        toe = max(0,-z/.108)
        # Broad instep tapering into a slightly upturned toe.
        return (x*(1+.16*toe),y+.012*toe**3,z*(1.62 if z<0 else 1.04)-.011),tint
    m.profile(O,[(-.30,.091,.58),(-.296,.101,.69),(-.289,.105,.81),(-.275,.107,.9),(-.27,.108,.92),(-.265,.102,.66),
                 (-.25,.103,1),(-.212,.097,1.08),(-.19,.074,1),(-.18,.047,.83)],
              "684534",28,deform=foot,soften=True)
    m.profile(O,[(-.247,.088,.84),(-.199,.084,.94),(-.184,.078,.86),(-.176,.086,.99),(-.158,.082,1),
                 (-.154,.093,.8),(-.123,.096,1.04),(-.118,.079,.86)],"64402b",24,soften=True)
    m.save("gnome_leg")


if __name__ == "__main__":
    face()
    accessories()
    beard()
    hats()
    clothes()

