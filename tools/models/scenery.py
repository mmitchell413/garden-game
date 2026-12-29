"""Generate the garden scenery. Run python tools/models/scenery.py."""
from math import cos, sin, pi, tau, copysign
from random import Random

from kit.core import O, OUT, X, Y, Z, add, mul, paint, unit
from kit.palette import BRASS, CREAM, DARK, HONEY, OAK
from kit.plants import flower, sprig
from kit.relief import Relief
from kit.shapes import small_oval as oval
from steps import steps

IRON = "525363"
SAGE = "65964e"


def save(name, model, uv=None):
    model.save("scenery/"+name, uv=uv, normal_overrides=model.normals)


def leaf(m, base, end, width, color, ref=Z, n=7):
    """A curved tapered leaf or petal with a raised centre."""
    path = []
    for i,r in enumerate((.13,.51,.86,1,.89,.58,.04)):
        t = i/6
        curl = sin(t*pi)
        p = add(mul(base,1-t),mul(end,t),mul(Y,width*curl*(.33+.18*cos(t*pi))),
                mul(ref,width*.12*curl*sin(5*t+end[0]*12)))
        path.append((p,r*width,.68+.45*t))

    def flatten(p, a, i, tint):
        center = path[i][0]
        delta = sum((v-c)*w for v,c,w in zip(p,center,ref))
        cup = .18*delta*delta/width
        return add(mul(p,.19),mul(center,.81),mul(ref,delta*.81),mul(Y,cup)),mul(tint,.95+.12*abs(delta)/width)

    m.sweep(path,color,n,ref=ref,deform=flatten)


def wheelbarrow():
    m = Relief()
    wheel = (0,.29,-.74)
    # A dark tyre around a spoke wheel, with a brass pin on either side.
    m.profile(wheel,[(-.064,.208,.65),(-.075,.249,.87),(-.056,.283,1),
                     (0,.296,1.09),(.056,.283,1),(.075,.249,.87),(.064,.208,.65),
                     (-.064,.208,.72)],"504145",32,axis=X,ref=Y,caps=False)
    m.profile(wheel,[(-.069,.194,.81),(-.07,.226,1.11),(.07,.226,1.11),
                     (.069,.194,.81),(-.069,.194,.75)],HONEY,28,axis=X,ref=Y,caps=False)
    for i in range(8):
        d = (0,cos(i*pi/4),sin(i*pi/4))
        m.profile(wheel,[(.04,.032,.67),(.117,.021,1),(.205,.025,.82)],OAK,7,axis=d,ref=X)
    m.profile(wheel,[(-.26,.035,.8),(-.236,.055,1),(.236,.055,1),(.26,.035,.8)],IRON,12,axis=X,ref=Y)
    for s in (-1,1):
        m.profile(wheel,[(.054,.094,.71),(.092,.091,1),(.115,.064,1.06)],"bd653a",14,axis=mul(X,s),ref=Y)
        oval(m,(.26*s,.29,-.74),(.019,.038,.038),BRASS,9)
        m.cord([(.195*s,.284,-.8),(.23*s,.338,-.41),(.333*s,.51,.64),
                (.39*s,.674,1.28)],.055,HONEY,9,X,True)
        m.cord([(.365*s,.612,1.03),(.39*s,.674,1.28),(.395*s,.675,1.326)],.067,"784333",10,X,True)
        m.cord([(.31*s,.456,.3),(.359*s,.027,.49),(.36*s,.027,.552),
                (.337*s,.517,.679)],.039,IRON,8,X,True)
        m.cord([(.358*s,.04,.47),(.358*s,.04,.568)],.051,DARK,9,X)
        for z in (.35,.607):
            oval(m,(.37*s,.452+(z-.35)*.19,z),(.02,.022,.022),BRASS,7)
    m.cord([(-.34,.433,.21),(.34,.433,.21)],.054,OAK,8,Y)

    # Enamel pan. A rounded rectangular section flares into a rolled lip.
    def pan(p,a,i,tint):
        x,y,z = p
        return (copysign(abs(cos(a))**.54,x)*radii[i],
                y+.059*z, .016+copysign(abs(sin(a))**.54,z)*radii[i]*1.29),tint

    rows = [(.397,.324,.54),(.427,.367,.8),(.507,.403,.88),(.842,.544,1),
            (.869,.565,1.14),(.899,.562,1.21),(.915,.537,1.19),(.877,.512,.8),(.52,.36,.55)]
    radii = [r for _,r,_ in rows]
    m.profile(O,rows,"509993",36,deform=pan)
    for s in (-1,1):
        m.plane((.49*s,.709,.02),mul(Z,-s),unit((.417*s,1,0)))
        flower(m,0,0,.007,.12,CREAM)
        for dx in (-.285,.285):
            sprig(m,dx,0,.004,0,.024,.024,BRASS,.016)
    save("wheelbarrow",m)

    dirt = Relief()
    rng = Random(41)
    oval(dirt,(0,.81,0),(.5,.268,.646),"825034",22)
    for i in range(30):
        a = i*2.4
        t = rng.uniform(.16,.92)
        p = (.428*cos(a)*t,1.08-.163*t*t,.556*sin(a)*t)
        r = rng.uniform(.035,.115)
        oval(dirt,p,(r,r*.72,r*.9),rng.choice(["72442e","8b5331","a26036","905133"]),7)
    dirt.cord([(0,1.04,0),(.02,1.164,.014),(.014,1.232,.05)],.016,"699241",6)
    for s in (-1,1):
        leaf(dirt,(.02,1.16,0),(.188*s,1.276+.046*s,.088*s),.081,"97b93f" if s>0 else SAGE)
    save("soil",dirt)


def barrel():
    m = Relief()
    # Coopered oak. Each stave bows at the belly and rolls over the open rim.
    for i in range(16):
        h = 1.192+.009*sin(3*i)
        color = (HONEY,"b06838","cb8348","bc743e","c68149")[i%5]
        rows = [(-.052,.492,.47),(.045,.52,.66),(.302,.589,.91),(.61,.617,1),
                (.899,.587,.97),(h-.019,.521,1),(h,.51,1.18),(h+.003,.457,1.16),
                (h-.018,.445,.76),(.945,.464,.5)]
        for j,(y,r,shade) in enumerate(rows):
            row = []
            for t,d,k in ((-.5,-.009,.66),(-.437,0,.99),(0,.004,1),(.437,0,.98),(.5,-.009,.66)):
                a = (i+t)*tau/16
                row.append(m.point(((r+d)*cos(a),y,-(r+d)*sin(a)),paint(color,shade*k)))
            if j:
                for n in range(1,len(row)):
                    m.faces.extend([(last[n-1],last[n],row[n]),(row[n],row[n-1],last[n-1])])
            last = row
    for y,r,slope in ((.102,.56,.24),(.319,.612,.11),(.89,.61,-.11),(1.111,.56,-.24)):
        m.profile(O,[(y+t,r+k+slope*t,c) for t,k,c in
                     [(-.043,-.024,.47),(-.034,0,.78),(.022,0,1.04),(.036,-.006,1.28),(.044,-.028,.64)]],
                  IRON,40,caps=False)
        for j in range(10):
            a = j*tau/10
            oval(m,(cos(a)*r,y,sin(a)*r),(.018,.018,.018),"d09a58",6)
    # Brass tap and butterfly handle.
    m.profile((0,.555,.594),[(0,.118,.59),(.041,.108,1),(.06,.068,.77),(.185,.05,1)],"c38b49",16,axis=Z)
    m.cord([(0,.555,.736),(0,.555,.842),(0,.51,.876),(0,.457,.876)],.047,"daa558",12,X,True)
    m.profile((0,.451,.876),[(0,.058,.73),(.012,.062,1.15),(.039,.052,.87)],BRASS,13)
    m.cord([(0,.57,.752),(0,.691,.752)],.026,IRON,9)
    m.cord([(-.106,.685,.752),(.106,.685,.752)],.025,"b8422f",10,Y)
    for s in (-1,1):
        oval(m,(s*.092,.686,.752),(.047,.035,.045),"d45938")
    oval(m,(0,.715,.752),(.02,.021,.019),BRASS,8)
    save("barrel",m)

    water = Relief()
    water.profile(O,[(1.026,.482,.52),(1.069,.47,.73),(1.074,.399,.91),
                     (1.071,.332,.97),(1.073,.216,1.06),(1.072,.035,1.03)],"539caa",36)
    for a,r in ((0,.355),(1.3,.294),(3.1,.375),(4.4,.24)):
        water.cord([(r*cos(a+j*.055),1.076,r*sin(a+j*.055)) for j in range(10)],.005,"a0d9ce",5,Y)
    leaf(water,(.021,1.081,.024),(.203,1.088,.167),.068,"b3bc4d")
    save("rainwater",water)


def mole_hill():
    """An unbroken turf bank with a clear apron in front of the stone arch."""
    m = Relief()
    rng = Random(732)
    def surface(a,t):
        x,z = cos(a),-sin(a)
        front = max(0,z)**5
        wave = .061*sin(a*4+3*t)+.037*cos(7*a-4*t)+.018*sin(13*a+t)
        r = cos(t)*(1+wave*cos(t)*(1-front))
        y = -.3+2.57*sin(t)+.16*sin(3*a+2*t)*cos(t)**2
        return (3.14*r*x-.26*sin(t)**3,y,2.68*r*z-1)

    for j in range(25):
        t = -.08+1.646*j/24
        row = []
        for i in range(80):
            a = tau*i/80
            shade = .76+.29*sin(t)+.076*sin(5*a-4*t)*cos(t)
            row.append(m.point(surface(a,t),paint("98ac51",shade)))
        if j:
            m.strip(last,row)
        last = row
    m.cap(last)
    # A neck of turf runs out from the dome to the back of the arch stones, so the
    # door is set into the hill. Each section is (depth, half width, height of the crown),
    # from the arch back into the dome.
    hood = [(1.16,1.6,2.66),(1.08,1.73,2.79),(.7,1.93,2.88),(.1,2.12,2.82),
            (-.6,2.2,2.6),(-1.3,1.9,2.05)]
    def neck(a,half,crown,z):
        # A rounded arch that stays just outside the door ring and meets the ground.
        x = copysign(abs(cos(a))**.75,cos(a))*half
        y = -.3+(crown+.3)*max(0,sin(a))**.75
        ripple = 1+(.035*sin(9*a+4*z)+.018*sin(17*a-3*z) if z<1 else 0)
        return (x*ripple,y*ripple,z)
    for j,(z,half,crown) in enumerate(hood):
        row = []
        for i in range(41):
            a = pi*i/40
            shade = .78+.25*sin(a)+.06*sin(5*a+3*z)
            row.append(m.point(neck(a,half,crown,z),paint("98ac51",shade)))
        if j:
            for n in range(1,41):
                m.faces.extend([(last[n-1],row[n-1],row[n]),(row[n],last[n],last[n-1])])
        last = row
    turf = len(m.points)
    # Uneven fans of bent blades catch the skyline and spill down the flanks.
    for i in range(410):
        a,t = rng.random()*tau,rng.uniform(.16,1.49)
        x,y,z = surface(a,t)
        if z>.42 and abs(x)<1.76:
            continue
        root = (x*.991,y-.032,z-.015*sin(-a))
        for j in (-1,0,1):
            b = a+j*.91
            length = rng.uniform(.096,.225)
            side = (.028*sin(b),0,.028*cos(b))
            mid = add(root,mul((cos(b),1,-sin(b)),length*.51))
            tip = add(root,mul((cos(b),.83+.24*cos(i),-sin(b)),length))
            color = rng.choice(("adc34f","809733","c5c960","91b34d"))
            k = len(m.points)
            for p,s in [(root,.52),(add(mid,side),.88),(tip,1.17),(add(mid,mul(side,-1)),.91)]:
                m.point(p,paint(color,s))
            m.faces.extend([(k,k+1,k+2),(k,k+2,k+3)])
    for i in range(150):
        a,z = rng.uniform(.12,pi-.12),rng.uniform(-.9,1.04)
        half,crown = (1.98,2.84) if z>0 else (2.14,2.66)
        x,y,_ = neck(a,half,crown,z)
        out = unit((cos(a),sin(a),0))
        for j in (-1,0,1):
            length = rng.uniform(.096,.2)
            side = (-.028*out[1],.028*out[0],0)
            root = (x*.985,y*.985-.02,z+j*.04)
            mid = add(root,mul(add(out,(0,0,j*.6)),length*.51))
            tip = add(root,mul(add(out,(0,.2,j*.8)),length))
            color = rng.choice(("adc34f","809733","c5c960","91b34d"))
            k = len(m.points)
            for p,s in [(root,.52),(add(mid,side),.88),(tip,1.17),(add(mid,mul(side,-1)),.91)]:
                m.point(p,paint(color,s))
            m.faces.extend([(k,k+1,k+2),(k,k+2,k+3)])
    save("mole_hill",m,[(0,0)]*turf+[(1,0)]*(len(m.points)-turf))


def mole_arch():
    """Hand-cut voussoirs over a recessed mortar bed and a worn doorstep."""
    m = Relief()
    def stone(a,r):
        return (r*cos(a),1.05+r*sin(a))
    step = (pi+1.28)/17
    for i in range(17):
        a = -.64+(i+.5)*step
        w = step*.497
        r = 1.67+.036*sin(1.7*i)+(.108 if i==8 else 0)
        depth = 1.574+.022*cos(2.8*i)
        points = [stone(a+u*w,v) for u,v in [
            (-1,1.25),(-.83,1.19),(.83,1.19),(1,1.25),(1,r-.061),(.81,r),
            (.03,r+.014),(-.77,r-.013),(-1,r-.082)]]
        m.slab(points[::-1],.83,depth,("c9ad8a","c19876","dfc19e","d6b693","bda385")[i%5],
               .027,closed=True,tilt=.036*sin(i))
    m.plane(O,X,mul(Z,-1))
    m.slab([(-1.28,-2.04),(-1.16,-2.29),(-.25,-2.34),(.94,-2.31),(1.21,-2.18),
            (1.25,-1.52),(.99,-1.34),(-1.08,-1.35),(-1.26,-1.56)],-.14,.109,"d6b899",.045,closed=True)
    save("mole_arch",m)


def mushrooms():
    stem = Relief()
    stem.sweep([((x,y,0),r,s) for x,y,r,s in [(0,-.12,.165,.53),(0,.095,.206,.82),
                (.014,.199,.193,.92),(.032,.357,.137,1),(.008,.527,.106,.64)]], "f7ddac",16,soften=True)
    stem.mark("stipe")
    stem.profile(O,[(.356,.109,.64),(.326,.179,.85),(.37,.163,1),(.431,.111,.86)],"ffe6bd",16)
    stem.profile(O,[(.446,.109,.48),(.467,.287,.78),(.526,.442,1.04),(.573,.432,.96)],"ffd8ab",28)
    for i in range(24):
        a = tau*i/24
        stem.cord([(r*cos(a),y,r*sin(a)) for r,y in ((.12,.439),(.279,.464),(.417,.523))],.011,"ecc090",5,Y)
    save("stem",stem)
    for name,color in (("cap","e7492a"),("apricot","df8e46"),("chestnut","ad694b")):
        mushroom_cap(name,color)


def mushroom_cap(name,color):
    cap = Relief()
    def dome(p,a,i,tint):
        x,y,z = p
        wave = .024*cos(3*a+.9)+.013*sin(5*a+.44*i)
        lean = max(0,y-.53)
        return (x*(1+wave)+.14*lean,y+wave*(x*x+z*z)*2,z*(1+wave)),mul(tint,1+.045*sin(4*a)*cos(i*.2))
    cap.profile(O,[(.509,.411,.56),(.524,.45,.81),(.553,.466,.96),(.619,.453,.97),
                   (.704,.404,1),(.799,.332,1.04),(.889,.234,1.07),(.943,.139,1.1),
                   (.967,.054,1.12),(.97,.01,1.12)],color,40,deform=dome)
    cap.mark("mushroom")
    save(name,cap)


def pond():
    lily = Relief()
    for layer in range(3):
        for i in range(9):
            a = i*tau/9+.34*layer
            r = (.369,.276,.151)[layer]
            leaf(lily,(0,.023,0),(r*cos(a),(.132,.226,.272)[layer]+.03*sin(4*a),r*sin(a)),
                 .093-.016*layer,("f4a3a2","ffd1c3","fff1cc","fff3dd")[layer+i%2],(-sin(a),0,cos(a)),9)
    oval(lily,(0,.14,0),(.096,.073,.096),"ffc63e")
    for i in range(9):
        a = tau*i/9
        oval(lily,(.066*cos(a),.187,.066*sin(a)),(.017,.033,.017),"ffdc56",6)
    save("lily",lily)
    reed = Relief()
    reed.profile(O,[(-.5,.027,.43),(.14,.018,.89),(.5,.013,1.11)],"94a646",6)
    for i in range(4):
        a = i*2.4
        leaf(reed,(0,-.491,0),(.183*cos(a),.071+.19*sin(i*4),.183*sin(a)),
             .053,("628747","a2ac45")[i%2],(-sin(a),0,cos(a)),5)
    save("reed",reed)
    head = Relief()
    head.profile(O,[(-.172,.021,.64),(-.15,.061,.88),(-.111,.071,1),
                    (.098,.068,1),(.145,.054,1.05),(.166,.019,1.13)],"7d5334",10)
    head.cord([(0,.16,0),(0,.232,0)],.012,"d6ac62",6)
    save("cattail",head)


def clipping():
    m = Relief()
    leaf(m,(-.9,-.32,0),(.95,.32,0),.51,"a4c757",unit((-.21,.64,.74)),10)
    m.cord([(-1,-.36,0),(-.23,.105,0),(.77,.35,0)],.032,"d9dd78",5,Z)
    save("clipping",m)


def meadow():
    # Six intervals allow the short blades to roll over at their tips.
    # UV2 identifies each ribbon even when the GLB importer reorders vertices.
    m,uv,ribbons = Relief(),[],[]
    for i in range(4):
        a = i*tau/4+.32*sin(4*i)
        out,side = (cos(a),0,sin(a)),(-sin(a),0,cos(a))
        h = (1,.71,.91,.61)[i]
        reach = (.104,.184,.144,.154)[i]
        curl = (.3,.76,.52,.82)[i]
        for j in range(7):
            t = j/6
            arc = t + curl*t*(1-t)
            mid = add(mul(out,.018+(reach-.018)*t**1.85),
                      mul(side,.052*sin(4*i)*t*t),mul(Y,h*arc))
            turn = (.28+.36*sin(i*4.1))*t
            axis = add(mul(side,cos(turn)),mul(out,sin(turn)))
            row = []
            for sign in (-1,1):
                width = (.032+.006*sin(i*4))*sign
                row.append(m.point(add(mid,mul(axis,width)),paint("ffffff")))
                uv.append(((1+sign)/2,t))
                ribbons.append((i/3,t))
            if j:
                m.faces.extend([(last[0],last[1],row[1]),(row[1],row[0],last[0])])
            last = row
    m.save("scenery/tuft",uv=uv,uv2=ribbons)
    daisy()
    clover()


def clover():
    # UV.x in [2,3] reserves a round, notched silhouette in the grass shader.
    m,uv = Relief(),[]
    for i in range(3):
        a = i*tau/3
        out,side = (cos(a),0,sin(a)),(-sin(a),0,cos(a))
        for j,t in enumerate((0,.25,.38,.52,.67,.81,.93,1)):
            mid = add(mul(out,.128*max(0,(t-.25)/.75)),mul(Y,(.51+.055*i)*min(1,t*4)+.19*sin(4.2*max(0,t-.25))))
            row = []
            for side_sign in (-1,1):
                row.append(m.point(add(mid,mul(side,.066*side_sign),mul(Y,.047*t*side_sign*sin(3*t+i))),paint("ffffff")))
                uv.append((2+(1+side_sign)/2,t))
            if j:
                m.faces.extend([(last[0],last[1],row[1]),(row[1],row[0],last[0])])
            last = row
    save("clover",m,uv)


def daisy():
    m = Relief()
    m.sweep([((0,-.035,0),.009,.55),((.018,.245,.008),.008,.9),
             ((0,.478,0),.007,.96),((0,.494,0),.028,.83),((0,.505,0),.033,1)],SAGE,6)
    uv = [(0,0)]*len(m.points)

    # Ribbon surfaces have spare width for the hand-painted outline. Each
    # petal curls away from the centre with a slightly different pitch.
    def ribbon(origin, angle, length, width, lift, curl, band, color):
        axis = (cos(angle),0,sin(angle))
        side = (-sin(angle),0,cos(angle))
        for j,t in enumerate((0,.25,.52,.78,1)):
            p = add(origin,mul(axis,length*t),mul(Y,lift*t+curl*sin(pi*t)),
                    mul(side,width*.23*sin(pi*t)*sin(angle*5)))
            row = []
            for s in (-1,0,1):
                fold = (.49 if band == 3 else .38)*s*s*sin(pi*t)
                pos = add(p,mul(side,s*width),mul(Y,width*(fold+s*.21*sin(angle*4+t*2))))
                row.append(m.point(pos,paint(color,.76+.24*t)))
                uv.append((band+(1+s)/2,t))
            if j:
                for k in range(2):
                    m.faces.extend([(last[k],last[k+1],row[k+1]),(row[k+1],row[k],last[k])])
            last = row

    for i,a in enumerate((.33,3.52,1.76)):
        y = .132+.066*i
        stem = (y+.035)/.28 if y < .245 else (.478-y)/.233
        ribbon((.018*stem,y,.008*stem),a,.158,.045,.093,.042,3,"689547")
    for i in range(11):
        a = i*tau/11+.047*sin(7*i)
        ribbon((0,.503,0),a,.132+.009*sin(4*i),.034+.003*cos(5*i),
               .032+.019*cos(3*i),-.009+.009*sin(5*i),1,"ffffff")
    # A shallow dome for the pollen, with radial coordinates for the rim.
    for j,(r,h,c) in enumerate(((.022,.494,"a35229"),(.041,.51,"db7824"),
                                 (.034,.526,"ef9827"),(.016,.535,"ffc74b"))):
        row = []
        for i in range(18):
            a = i*tau/18
            x,z = r*cos(a),-r*sin(a)
            row.append(m.point((x,h,z),paint(c)))
            uv.append((5.5+x/.084,.5+z/.084))
        if j:
            m.strip(last,row)
        else:
            m.cap(row[::-1])
        last = row
    m.cap(last)
    save("daisy",m,uv)


if __name__ == "__main__":
    (OUT/"scenery").mkdir(exist_ok=True,parents=True)
    wheelbarrow()
    barrel()
    mole_hill()
    mole_arch()
    mushrooms()
    pond()
    steps()
    meadow()
    clipping()
