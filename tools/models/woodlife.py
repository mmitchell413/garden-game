"""Rebuild the little woodland visitors and their homes with python tools/models/woodlife.py."""
from math import sin, cos, tau
from garden_kit import Model, O, X, Y, Z, add, mul, paint
from market import HONEY, OAK, DARK, CREAM
from cottage import Relief
from wildlife import save, plume, INK, oval
from structures import save as structure, collar, ROPE
from boundaries import flower


def birdhouse():
    m = Relief()
    m.profile(O,[(-.06,.14,.7),(.14,.158,.93),(.58,.123,.8),(.86,.155,1)],OAK,10)
    m.mark("upright",scale=.71)
    for y in (.58,.621,.662):
        collar(m,(0,y,0),.158,.044,ROPE)
    collar(m,O,.201,.14,DARK)
    for y,r,h,c in [(.76,.25,.12,DARK),(.847,.51,.107,HONEY),(.91,.43,.08,'46766b')]:
        collar(m,(0,y,0),r,h,c,n=20)
    wall = len(m.points)
    m.profile(O,[(.93,.395,.75),(1.08,.427,1),(1.47,.405,1.06),(1.6,.37,.8)],'6a9e89',20)
    m.mark("upright",wall,.27)
    # Little turned oak surround, perch, and copper pin.
    for z,r,c in [(.401,.189,DARK),(.426,.176,HONEY),(.448,.14,'582f2d'),(.456,.118,'3e2730')]:
        collar(m,(0,1.286,z),r,.04,c,Z,20)
    collar(m,(0,1.021,.521),.05,.29,OAK,Z)
    oval(m,(0,1.028,.638),(.183,.052,.139),HONEY,16)
    for s in [-1,1]:
        flower(m,s*.255,1.077,.353,.068,CREAM)
    for s in (-1,1):
        m.cord([(s*.148,1.025,.401),(s*.194,1.091,.377),(s*.25,1.113,.344),
                (s*.319,1.22,.275)],.009,'d5db7b',6,Z,True)
        plume(m,(s*.284,1.138,.326),(s*.38,1.215,.229),.042,'a7c35c',Z)
    shingles = len(m.points)
    # Overlapping acorn scales, deliberately staggered.
    m.profile(O,[(1.503,.42,.55),(1.55,.56,.78),(1.62,.55,1),(1.8,.38,1),(1.88,.18,.93)],'90422d',24)
    for j,(r,y,n) in enumerate([(.47,1.598,13),(.367,1.725,11),(.24,1.813,8)]):
        for i in range(n):
            a = tau*(i+j*.5)/n
            # Turn the scales down over the eaves and stagger their lower edges.
            start = ((r-.093)*cos(a),y+.09,(r-.093)*sin(a))
            end = ((r+.136)*cos(a),y-.049+.013*sin(5*a),(r+.136)*sin(a))
            plume(m,start,end,.148,('ab573d','b86b47','9c5039')[(i+j)%3],Y,.32)
    m.mark("shingle",shingles)
    collar(m,(0,1.874,0),.217,.086,'925033',n=16)
    m.cord([(0,1.87,0),(-.04,2.02,0),(-.117,2.085,0)],.054,DARK,9,Z)
    plume(m,(-.03,2,0),(.245,2.12,.099),.107,'94ad55')
    structure(m,'birdhouse')


def logs():
    m = Relief()
    # Split rounds with a bark lip, pale heartwood and dark growth rings.
    for i,(x,y,r) in enumerate([(-.347,.158,.185),(.009,.174,.19),(.35,.147,.16),
                               (-.189,.45,.164),(.161,.462,.197)]):
        z = .37+.065*sin(5*i)
        def contour(p,a,row,tint):
            k = 1+.042*sin(3*a+i)+.028*cos(5*a-i)
            return (x+(p[0]-x)*k,y+(p[1]-y)*k,p[2]), mul(tint,1+.067*sin(a*4+i))
        bark = len(m.points)
        m.profile((x,y,0),[(-.38,r*.92,.7),(-.34,r,1),(.13,r*.98,.86),(z-.017,r,.84),(z,r*.94,1)],
                  (DARK,OAK,'845032')[i%3],16,axis=Z,deform=contour)
        m.mark("log_bark",bark)
        # A flush cut with a thin bevel. Rotate each end independently.
        cut = len(m.points)
        m.profile((x,y,z),[(0,.878*r,.73),(.008,.835*r,1)],"e7b675",22,axis=Z,deform=contour)
        for k in range(cut,len(m.points)):
            u,v,_ = m.points[k]
            u,v = (u-x)/r-.097,(v-y)/r+.043
            a = i*2.4+.63
            m.regions[k] = (30+u*cos(a)-v*sin(a),u*sin(a)+v*cos(a))
    for z in (-.19,-.145):
        m.cord([(-.5,.05,z),(-.52,.21,z),(-.322,.573,z),(-.22,.627,z),(.17,.665,z),
                (.31,.602,z),(.504,.22,z),(.492,.05,z)],.024,ROPE,9,Z,True)
    for i in range(11):
        a = i*2.4
        plume(m,(-.19,.594,.18),(-.19+.155*cos(a),.648+.025*sin(3*a),.18+.181*sin(a)),
              .048,('779643','9dad56','aec063')[i%3],distant=True)
    for x,y,z in [(-.451,.298,.2),(-.424,.33,.135),(-.389,.365,.24)]:
        collar(m,(x,y,z),.021,.108,CREAM)
        oval(m,(x,y+.063,z),(.062,.045,.062),'df8751',9)
    structure(m,'ladybug_logs')


def frog():
    m = Model()
    green, lime = '618745','88a957'
    # Carry the cream bib around the chest on the same skin as the back.
    def chest(p,a,i,tint):
        x,y,z = p
        bib = max(0,min(1,(z-.066-.38*abs(x))*22))
        return (x,y,z*1.235-.03),add(mul(tint,1-bib),mul(paint('edda8d',.88+.12*sin(a+3.14)),bib))
    m.profile((0,.16,0),[(.16*sin(a),.218*cos(a),.91+.12*sin(a))
              for a in ((i/19-.5)*3.07 for i in range(20))],green,36,deform=chest)
    # Trace a single closed skin over the lips, cheeks and brows. A smooth
    # union removes the creases where the brow previously crossed the eye.
    face_start = len(m.points)
    def field(x,y,z):
        face = ((x/.234)**2+((y-.29)/.139)**2+((z-.099)/.211)**2-1)*.083
        brow = (((abs(x)-.116)/.104)**2+((y-.39)/.102)**2+((z-.165)/.111)**2-1)*.052
        return min(face,brow)-max(0,.069-abs(face-brow))**2/(4*.069)

    def muzzle(p,a,i,tint):
        lo,hi = 0,.32
        for _ in range(18):
            radius = (lo+hi)*.5
            x,y,z = add((0,.328,.14),mul(p,radius))
            if field(x,y,z)<0:
                lo = radius
            else:
                hi = radius
        lip = max(0,min(1,(.34-y-.12*abs(x))*20))*max(0,min(1,(z-.12)*12))
        top = max(0,min(1,(y-.329)*6))
        tint = add(mul(tint,1-top),mul(paint('709749'),top))
        return (x,y,z),add(mul(tint,1-lip),mul(paint('a8bd6c'),lip))
    m.profile(O,[(sin(a),cos(a),.96+.1*sin(a))
              for a in ((i/38-.5)*3.1 for i in range(39))],lime,72,deform=muzzle)
    m.mark("frog_face", face_start)
    for s in (-1,1):
        start = len(m.points)
        # Fold the haunch back into a flattened ankle on the ground.
        rows = [(.14,.128,.037,.042,.83),(.214,.127,-.018,.093,1),
                (.212,.131,-.105,.105,1.09),(.209,.117,-.182,.082,1),
                (.211,.081,-.221,.052,.82),(.211,.045,-.188,.036,.74),
                (.213,.038,-.101,.035,.78),(.211,.036,.019,.037,.84),
                (.213,.026,.115,.024,.94),(.215,.021,.166,.008,.94)]
        def ankle(p,a,j,c):
            x,y,z = p
            spread = (1,1,1,1,1,1.55,2.27,2.46,2.1,1)[j]
            return (s*rows[j][0]+(x-s*rows[j][0])*spread,y,z),c
        m.sweep([((s*x,y,z),r,k) for x,y,z,r,k in rows],lime,20,deform=ankle,soften=True)
        m.mark("frog_leg",start)
        # Narrow at the wrist, then flare smoothly over the roots of the toes.
        def palm(p,a,j,c):
            x,y,z = p
            flat = max(0,min(1,(z-.142)*17))
            return (x+(x-s*.115)*.38*flat,y+(.026-y)*.49*flat,z),c
        m.sweep([((s*x,y,z),r,k) for x,y,z,r,k in [
            (.129,.214,.067,.038,.76),(.163,.166,.086,.047,.93),
            (.174,.118,.113,.046,1),(.152,.074,.143,.038,.94),
            (.119,.038,.177,.029,.9),(.115,.031,.199,.035,1.12),
            (.116,.025,.221,.014,1.19)]],green,16,deform=palm,soften=True)
        for i in range(-1,2):
            toe = (s*(.122+i*.045),.021,.283-.026*abs(i))
            # Flatten and flare each toe into its pad without a separate ball.
            root = (s*.115,.033,.19)
            def toe_pad(p,a,j,c):
                return (p[0],.018+(p[1]-.018)*.72,p[2]),c
            m.sweep([(add(mul(root,1-t),mul(toe,t)),r,v) for t,r,v in
                     [(0,.014,.79),(.56,.011,.95),(.81,.018,1),(.99,.019,1.09),
                      (1.14,.014,1.12),(1.2,.004,1.09)]], 'a4c354',10,Y,deform=toe_pad)
    save(m,'frog')


def ladybug():
    m = Model()
    oval(m,(0,.061,0),(.112,.047,.137),INK)
    # Curved lacquer highlight on each wing case.
    start = len(m.points)
    def shell(p,a,i,tint):
        x,y,z = p
        glint = max(0,1-((abs(x)-.061)/.025)**2-((z-.006)/.05)**2)**2 if y>.115 else 0
        return (x,y,-.02+(z+.02)*1.1),add(tint,mul((.16,.21,.13),glint))
    m.profile((0,.083,-.02),[(.093*sin(t),.119*cos(t),.9+.17*sin(t))
              for t in ((j/18-.5)*3.06 for j in range(19))],'c94331',32,deform=shell)
    m.mark("ladybug_shell",start)
    start = len(m.points)
    oval(m,(0,.08,.102),(.09,.064,.074),INK,24)
    m.mark("ladybug_head",start)
    for s in (-1,1):
        m.cord([(s*.028,.123,.144),(s*.056,.172,.187)],.005,INK,6,Y)
        oval(m,(s*.056,.172,.187),(.009,)*3,INK,7)
        for j in range(-1,2):
            m.cord([(s*.075,.058,j*.067),(s*.124,.032,j*.094),(s*.132,.011,j*.105)],.009,INK,7,Y)
    save(m,'ladybug')


if __name__ == '__main__':
    birdhouse()
    logs()
    frog()
    ladybug()
