"""Generate painted market models with python tools/models/market.py.

The customer faces the +Z side here. MarketGreen turns the models to face -Z.
"""
from math import pi, tau, sin, cos, sqrt
from garden_kit import OUT, X, Y, Z, O, mul, paint
from cottage import Relief
from boundaries import BRASS, IRON, flower, ring, sprig

OAK, DARK, HONEY = "ab673e", "6c3b2b", "d49251"
CREAM, SAGE, RED = "fff0be", "578b59", "cc4835"
# Canvas, enamel, timber
STYLES = {
    "bramble": ("e05c46","99413a","be7241"),
    "pip": ("8fae50","397366","c79053"),
    "burdock": ("e9a43d","465867","985637"),
    "wren": ("729dc6","425884","aa7352"),
}


def save(m, name):
    m.save("market/"+name, normal_overrides=m.normals)


def oval(m, at, radii, color, n=12):
    x,y,z = at
    a,b,c = radii
    def shape(p, angle, i, tint):
        return (p[0], p[1], z+(p[2]-z)*c/a), tint
    m.profile((x,y,z),[(b*sin(t),a*cos(t),1+.14*sin(t))
                        for t in (-1.48,-.91,-.46,0,.46,.91,1.48)],color,n,deform=shape)


def disc(m, x,y,z,r,color):
    m.profile((x,y,z),[(0,r*.9,.62),(.012,r,1),(.025,r*.93,1.08)],color,28,axis=Z)


def stud(m,x,y,z):
    sprig(m,x,y,z,0,.023,.023,BRASS,.014)


def canopy(color):
    m = Relief()
    uv = []
    # Concentrate vertices at the shoulders of each scallop. Both neighbours
    # share the same seam positions, including where the cloth turns down.
    for stripe in range(7):
        cloth = color if stripe%2==0 else "f7e3ba"
        drop = .177+.019*sin(2.3*stripe)
        for i in range(29):
            u = .5-.5*cos(pi*i/28)
            x = (stripe+u-3.5)*.47
            belly = sin(pi*u)**2
            ripple = .018*sin(tau*u+stripe)*belly
            # Slightly inset the ellipse ends to avoid a zero-width notch.
            lip = .041+drop*(sqrt(1-(.97*(2*u-1))**2)-sqrt(1-.97**2))
            line = [(2.59,-1.87,.73),(2.675,-1.87,.91),(2.717,-1.854,1.03),
                    (2.743,-1.821,1.07),(2.744,-1.79,1.05)]
            for j in range(1,7):
                v = j/6
                sag = (.103+.042*belly+ripple)*sin(pi*v)
                line.append((2.744-.421*v-sag, -1.79+2.59*v, .964+.042*belly))
            for j in range(1,7):
                t = j*pi/12
                line.append((2.235+.088*cos(t),.8+.088*sin(t),1+.025*sin(2*t)))
            for v in (.38,.72,1):
                z = .888+(.081*belly+ripple)*sin(1.69*v)+.006*sin(pi*v)
                line.append((2.235-v*(.077+lip),z,.97-.069*v))
            row = []
            for y,z,shade in line:
                row.append(m.point((x,y,z),paint(cloth,shade)))
                # The shader follows the very same ellipse, even on the underside.
                uv.append((u,(2.158-y)/drop))
            if i:
                for j in range(1,len(row)):
                    m.faces.extend(((last[j-1],last[j],row[j]),(row[j],row[j-1],last[j-1])))
            last = row
    return m,uv


def plaque(m, y, width, height, back, depth, color, r):
    outline = []
    for i,(sx,sy) in enumerate(((1,1),(-1,1),(-1,-1),(1,-1))):
        for j in range(5):
            a = (i+j/4)*pi/2
            outline.append((sx*(width/2-r)+r*cos(a), y+sy*(height/2-r)+r*sin(a)))
    m.slab(outline,back,depth,color,.01,closed=True)


def joinery(wood, trim):
    m = Relief()
    m.block(0,.27,2.68,.56,-.38,.36,DARK,.043,closed=True)
    start = len(m.points)
    for i in range(9):
        m.block((i-4)*.301,.286,.3,.56,.352,.426,(wood,HONEY,OAK)[i%3],.024)
    m.mark("upright",start)
    start = len(m.points)
    for y in (.061,.53):
        m.block(0,y,2.85,.095,.412,.469,wood,.024,closed=True)
    m.mark("board",start)
    for side in (-1,1):
        x = side*1.39
        for z,h in ((.42,2.241),(-1.6,2.61)):
            start = len(m.points)
            m.profile((x,0,z),[(-.08,.103,.57),(.18,.1,.83),(.28,.084,1),
                                (h-.36,.069,1),(h-.19,.088,.87),(h,.083,1)],wood,12)
            m.mark("upright",start)
            for y,r,c in ((.12,.12,DARK),(.245,.104,trim),(h-.23,.102,trim),(h-.16,.099,BRASS)):
                m.profile((x,y,z),[(-.041,r*.87,.64),(-.029,r,1),(.028,r,1.1),(.04,r*.86,1)],c,12)
            m.cord([(x,h-.57,z),(x-side*.49,h-.1,z)],.052,OAK,8,Z)
        # A pierced corner bracket above the counter, clear of the nameplate.
        for h,w in ((1.69,.093),(1.735,.102),(1.79,.084)):
            m.profile((x,h,.42),[(-.018,w*.91,.72),(.003,w,1.07),(.018,w*.91,.91)],trim,12)
        m.cord([(x,1.88,.42),(x-side*.16,1.88,.42),(x-side*.23,1.98,.42),
                (x-side*.23,2.15,.42)],.027,HONEY,8,Z,True)
        m.plane()
        sprig(m,x-side*.205,2.037,.46,0,.044,.044,BRASS,.018)
        m.cord([(x,2.208,.81),(x,2.277,-.42),(x,2.599,-1.77)],.051,DARK,10,X)
        m.cord([(x,1.84,.42),(x,2.285,-.38)],.047,OAK,8,X)
    for z,y in ((.755,2.24),(-1.59,2.59)):
        m.cord([(-1.59,y,z),(1.59,y,z)],.063,DARK,10,Y)
    start = len(m.points)
    # Slatted rear and side panels, open above waist height.
    for i in range(4):
        m.block(0,.14+i*.18,2.78,.174,-1.65,-1.56,wood,.022,closed=True)
    m.block(0,.805,2.88,.086,-1.68,-1.53,trim,.025,closed=True)
    for side in (-1,1):
        m.plane((side*1.39,0,0),mul(Z,-side),Y)
        for i in range(3):
            m.block(.59*side,.15+i*.178,2.02,.166,-.045,.045,wood,.019,closed=True)
        m.block(.59*side,.638,2.14,.091,-.07,.07,trim,.02,closed=True)
    m.plane(O,X,mul(Z,-1))
    for i in range(3):
        m.block(0,(i-1)*.329,2.95,.328,.546,.65,(wood,HONEY,wood)[i],.047,closed=True)
    m.plane()
    m.mark("board",start)
    # Raised painted name plaque with an ochre pinstripe.
    for w,h,z,c in ((2.29,.456,.488,DARK),(2.245,.421,.506,BRASS),(2.192,.39,.53,trim)):
        plaque(m,.302,w,h,.419,z,c,.11)
    for side in (-1,1):
        stud(m,1.017*side,.304,.53)
        for y in (.155,.44):
            stud(m,1.256*side,y,.426)
    return m


def box_tray(m,x,front,base,trim):
    start = len(m.points)
    m.block(x,base+.035,.734,.063,front-.59,front,DARK,.02,closed=True)
    for i in range(2):
        m.block(x,base+.052+i*.084,.758,.077,front-.032,front+.018,HONEY,.017,closed=True)
    m.mark("board",start)
    for side in (-1,1):
        a=x+side*.342
        m.block(a,base+.102,.057,.212,front-.59,front+.031,trim,.023,closed=True)
        stud(m,a,base+.119,front+.031)
    m.block(x,base+.097,.734,.195,front-.59,front-.56,OAK,.022,closed=True)


def produce(m):
    for x in (-.91,.91):
        box_tray(m,x,.323,.65,"985238")
    for i in range(3):
        for j in range(4):
            x,y,z = .663+j*.163,.854+.065*i+.024*sin(j*4+i),.2-.155*i
            oval(m,(x,y,z),(.095+.008*sin(j+i),.092+.008*cos(3*j+i),.094),("ce492e","e77b38","bd402b")[(i+j)%3],16)
            m.plane((x,y+.082,z),X,mul(Z,-1))
            for k in range(5):
                a=k*tau/5
                sprig(m,.027*cos(a),.027*sin(a),0,a,.042,.019,SAGE,.017)
            m.plane()
    for i in range(7):
        x,y,z = -.91+.188*(i%3-1),.928+.064*(i//3)+.037*sin(i*7),.2-.134*(i//3)
        m.cord([(x,.74,z),(x,y,z)],.012,SAGE,6)
        for side in (-1,1):
            sprig(m,x+.061*side,y-.038,z+.052,.66*side,.104,.051,SAGE,.031)
        flower(m,x,y,z+.083,.112,("ffad30","ff8037","ffda51")[i%3])


def seeds(m):
    for side in (-1,1):
        box_tray(m,side*.91,.347,.65,SAGE)
        for j in range(2):
            for i in range(2):
                x = side*.91+(i-.5)*.316
                y,z = .916+.158*j,.243-.257*j
                m.plane((x,y,z),X,(0,.969,-.247))
                m.block(0,0,.287,.419,-.036,.021,CREAM,.032,closed=True)
                m.block(0,.149,.29,.083,.021,.029,SAGE,.01)
                for k in range(3):
                    sprig(m,.063*(k-1),.148,.03,1,.024,.012,"fee4a4",.005)
                if (i+j+side)%2:
                    flower(m,0,-.031,.023,.092,"ee8535" if side>0 else "dc6678")
                else:
                    sprig(m,0,-.052,.024,1.43,.074,.068,"d83f33" if side>0 else "ac537d",.021)
                    for k in (-1,1):
                        sprig(m,k*.034,.032,.026,k*.68,.054,.023,SAGE,.019)
                m.plane()


def tools(m):
    for i in range(3):
        m.block(0,.905+.18*i,2.78,.177,-1.65,-1.56,"8a5032",.022,closed=True)
    m.block(0,1.35,2.78,.12,-1.65,-1.52,DARK,.025,closed=True)
    for x in (-.85,0,.85):
        m.block(x,1.35,.135,.164,-1.54,-1.46,IRON,.023,closed=True)
        stud(m,x,1.4,-1.46)
    for x in (-.93,.88):
        m.block(x,.682,.829,.066,-.31,.326,"734331",.025,closed=True)
        m.block(x,.722,.845,.038,-.32,.339,"bc7847",.013,closed=True)
        for side in (-1,1):
            stud(m,x+side*.359,.687,.327)


def weather(m):
    # Brass-rimmed barometer with painted ticks, a pointer and winding crown.
    m.block(.94,.93,.49,.54,-.136,.06,DARK,.071,closed=True)
    m.block(.94,.69,.58,.091,-.17,.119,OAK,.026,closed=True)
    disc(m,.94,1.094,.042,.252,DARK)
    disc(m,.94,1.094,.067,.221,BRASS)
    disc(m,.94,1.094,.092,.191,CREAM)
    for i in range(13):
        t = -.63+i*.365
        sprig(m,.94+.149*cos(t),1.094+.149*sin(t),.118,t,.019,.007,IRON,.005)
    m.cord([(.916,1.048,.132),(1.042,1.203,.132)],.012,RED,7,Z)
    disc(m,.94,1.094,.125,.027,BRASS)
    for i,c in enumerate(("744365","537897","658852")):
        x = -1.034+.027*sin(i*4)
        m.block(x,.69+.085*i,.44,.079,-.16,.207,c,.02,closed=True)
        m.block(x,.69+.085*i,.388,.043,.202,.21,CREAM,.011)
    m.profile((-.651,.65,0),[(0,.127,.64),(.034,.131,1),(.36,.111,1.11),
              (.375,.136,.89),(.405,.137,1.1),(.403,.104,.75),(.32,.084,.6)],"77bbbe",18)
    for i in range(6):
        m.block(-.65,.721+i*.048,.07 if i%2 else .038,.009,.103,.132,CREAM,.005)
    m.cord([(0,2.42,-.56),(0,3.26,-.56)],.028,IRON,9)
    m.cord([(-.51,3.112,-.56),(.51,3.112,-.56)],.022,BRASS,9,Y)
    m.slab([(-.62,3.112),(-.363,2.994),(-.363,3.23)],-.59,-.53,BRASS,.015,closed=True)
    m.slab([(.286,3.112),(.51,2.974),(.51,3.25)],-.59,-.53,"509698",.012,closed=True)
    oval(m,(0,3.27,-.56),(.074,.074,.074),BRASS)


def banner():
    m = Relief()
    m.cord([(0,-.17,0),(0,.71,0)],.023,DARK,9)
    oval(m,(0,.718,0),(.046,.046,.046),BRASS)
    for i in range(9):
        t = i/8
        x,z = .012+.497*t,.043*sin(t*tau)
        row = [m.point((x,.478+.038*sin(5*t)+h*(.16-.143*t),z+d),paint(RED,1+.13*h+.1*sin(t*tau)))
               for h,d in ((-1,.012),(-1,-.012),(1,-.012),(1,.012))]
        if i:
            m.strip(last,row)
        else:
            m.cap(row[::-1])
        last = row
    m.cap(last)
    return m


def sign(arrow):
    m = Relief()
    m.profile(O,[(-.103,.111,.51),(.176,.103,.76),(.235,.084,1),
                 (.751,.078,1),(.91,.092,.83),(1.492,.078,1)],OAK,12)
    for y,r,c in ((.13,.117,DARK),(.23,.102,BRASS),(.763,.102,"427e72"),(1.476,.113,DARK)):
        ring(m,0,y,r,.064,c)
    oval(m,(0,1.53,0),(.095,.092,.095),BRASS)
    for face in (-1,1):
        m.plane(O,mul(X,face),Y)
        if arrow:
            for scale,depth,c in ((1,.111,DARK),(.952,.131,HONEY),(.864,.145,"397269")):
                outline = [(-.675,-.207),(-.643,-.257),(.418,-.257),(.754,-.026),
                           (.761,.017),(.418,.254),(-.64,.254),(-.68,.202)]
                shape = [(face*x*scale,1.2+y*scale) for x,y in outline]
                m.slab(shape[::face],0,depth,c,.011)
            for y in (1.084,1.313):
                stud(m,-.515*face,y,.145)
            for j in (-1,1):
                sprig(m,.458*face,1.2+.048*j,.146,-face*j*.68,.086,.023,BRASS,.01)
        else:
            for w,h,d,c in ((1.66,.595,.107,DARK),(1.612,.542,.122,HONEY),(1.548,.474,.142,"744432")):
                plaque(m,1.1,w,h,0,d,c,.09)
            for side in (-1,1):
                for y in (.954,1.241):
                    stud(m,side*.693,y,.143)
        for i in range(6):
            sprig(m,(-1)**i*.073,.223+.062*i,.078,(-1)**i*.81,.117,.057,
                  ("578c51","92a741","679347")[i%3],.037)
        flower(m,.017,.374,.117,.103,"f89552" if arrow else "ec8280")
    return m


if __name__ == "__main__":
    (OUT/"market").mkdir(exist_ok=True,parents=True)
    for owner,(color,trim,wood) in STYLES.items():
        stall = joinery(wood,trim)
        {"bramble":produce,"pip":seeds,"burdock":tools,"wren":weather}[owner](stall)
        save(stall,owner)
        canvas,uv = canopy(color)
        canvas.save("market/"+owner+"_canvas",uv=uv)
    save(banner(),"pennant")
    save(sign(True),"market_arrow")
    save(sign(False),"garden_sign")
