"""Rebuild the little woodland visitors and their homes with python tools/models/woodlife.py."""
from math import sin, cos, floor, pi, tau
from kit.core import O, Y, Z, Model, add, mul, paint
from kit.files import save as structure
from kit.palette import CREAM, DARK, HONEY, OAK, ROPE
from kit.plants import flower, plume
from kit.relief import Relief
from kit.rope import rope
from kit.shapes import collar, oval
from wildlife import INK, save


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

        def bark(p,a,row,tint):
            # Long plates with dark furrows between them, which wander as they run.
            p, tint = contour(p,a,row,tint)
            wander = a*9+1.1*sin(row*1.3+i)+.8*sin(3*a+row*.7)
            ridge = abs(sin(wander))**.55
            gap = .5+.5*sin(row*2.1+floor(wander/pi)*2.4)
            k = .93+.075*ridge-.02*gap**6
            return (x+(p[0]-x)*k,y+(p[1]-y)*k,p[2]), mul(tint,.58+.5*ridge-.12*gap**6)
        first = len(m.points)
        rows = [(-.38,r*.92,.7),(-.35,r,1)]+[(-.35+(z+.33)*k/9,r*(1+.02*sin(k*1.7+i)),1) for k in range(1,9)]+[(z-.012,r,1),(z,r*.95,1.05)]
        m.profile((x,y,0),rows,('6f4a36','9a6340','845032')[i%3],72,axis=Z,deform=bark)
        m.mark("log_bark",first)
        # A flush cut with a thin bevel. Rotate each end independently.
        cut = len(m.points)
        m.profile((x,y,z),[(0,.878*r,.73),(.008,.835*r,1)],"e7b675",22,axis=Z,deform=contour)
        m.profile((x,y,-.38),[(0,.86*r,.73),(.008,.82*r,1)],"e7b675",22,axis=(0,0,-1),deform=contour)
        for k in range(cut,len(m.points)):
            u,v,_ = m.points[k]
            u,v = (u-x)/r-.097,(v-y)/r+.043
            a = i*2.4+.63
            m.regions[k] = (30+u*cos(a)-v*sin(a),u*sin(a)+v*cos(a))
    # One rope goes right around the pile and is knotted at the front.
    loop = [(-.5,.03),(-.545,.17),(-.47,.33),(-.352,.52),(-.27,.605),(-.13,.63),(.03,.655),(.17,.672),(.29,.63),(.37,.5),
            (.46,.31),(.522,.16),(.49,.03),(.35,-.022),(.01,-.03),(-.35,-.036)]
    for z in (.03,.082):
        rope(m,loop,z)
    oval(m,(-.03,.668,.056),(.052,.036,.052),ROPE,14)
    for s in (-1,1):
        m.cord([(-.03,.68,.056),(-.03+.07*s,.728,.08),(-.03+.125*s,.7,.1),(-.03+.09*s,.672,.09),(-.03,.67,.06)],.015,ROPE,10,Z,True)
        m.cord([(-.03,.67,.07),(-.03+.05*s,.655,.15),(-.03+.075*s,.6,.21+.03*s)],.014,ROPE,10,Z,True)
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


if __name__ == '__main__':
    birdhouse()
    logs()
    frog()
