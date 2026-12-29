"""Carve the mooncap trail and its matching garden lantern."""
from math import sin, cos, tau, pi
from kit.core import O, Z, mul, paint, smooth
from kit.files import save
from kit.palette import BRASS, CREAM, OAK, TEAL
from kit.plants import blade, flower, moss
from kit.relief import Relief
from kit.shapes import collar, sheet, small_oval as oval

def cap(m, x, y, z, r):
    # Bake the cream markings into the curved cap for both lamp and trail materials.
    def enamel(p,t,i,c):
        h = (p[1]-y)/r
        dist = ((.18*sin(4.5*t))**2 + (h-.34-.025*cos(3*t))**2)**.5
        amount = max(0,min(1,(.105-dist)*70))
        return p, tuple(a+(b-a)*amount for a,b in zip(c,(1,.86,.59)))
    outline = [
        (-.12,.27,.72),(-.04,.86,.85),(0,1,.98),(.1,.99,1),
        (.23,.92,1),(.29,.88,1),(.35,.83,1),(.41,.77,1.03),(.47,.7,1.05),
        (.59,.52,1.09),(.69,.22,1.15),(.7,.01,1.18)]
    # More rows, so that the edges of the spots stay crisp.
    fine = [tuple(a+(b-a)*k/4 for a,b in zip(low,high)) for low,high in zip(outline,outline[1:]) for k in range(4)]+[outline[-1]]
    m.profile((x,y,z), [(h*r,w*r,v) for h,w,v in fine], '369e99', 110,deform=enamel)
    collar(m,(x,y,z),r*1.01,r*.093,'f0ca77',n=20)

m = Relief()
for x,y,z,r in [(-.09,.65,-.09,.355),(.328,.425,.107,.242),(-.38,.26,.215,.181)]:
    m.profile((x,0,z),[(-.14,r*.48,.65),(.073,r*.55,.88),(y*.57,r*.29,1),
                       (y*.84,r*.36,1),(y,r*.74,.86)],'ffe5ad',12)
    cap(m,x,y,z,r)
    # Moss and young leaves around each foot.
    for i in range(9):
        a = tau*i/9+r
        far = r*(.95+.25*sin(i*2.6))
        blade(m,(x+r*.36*cos(a),-.02,z+r*.36*sin(a)),(x+far*cos(a),.05+.09*(i%3)*r/.3,z+far*sin(a)),.05+.05*r,('83ad46','6f9a3e','9cbf58')[i%3],curl=.3,fold=.3,veins=4,rows=9,columns=6)
    moss(m,(x,-.01,z),r*.62,12,.034)
save(m,'mooncap')

m = Relief()
# A firefly. Its glowing tail is a separate sphere in Scenery, behind the ringed body.
oval(m,(0,.02,-.075),(.05,.044,.05),'5a3148',22)
oval(m,(0,.026,-.128),(.036,.034,.032),'7a3f3a',20)
for side in [-1,1]:
    oval(m,(side*.021,.036,-.149),(.012,.013,.011),'1d1420',14)
    oval(m,(side*.024,.041,-.158),(.004,.004,.003),'fffaf0',8)
    m.cord([(side*(.012+.03*t),.052+.05*t-.03*t*t,-.142-.055*t) for t in [i/8 for i in range(9)]],.0036,'4a2838',7,Z)
    oval(m,(side*.043,.073,-.199),(.007,.007,.007),'f0b64a',10)
    # A cream wing with amber veins, broad at the tip, and a dark wing case raised in front of it.
    def wing(u,v,side=side):
        w = .046*sin(pi*min(1,.06+.94*u**.8))**.6*(2*v-1)
        return (side*(.018+.135*u-.02*u*u),.052+.045*u+.01*sin(pi*v)*u,-.045+.06*u+w)
    def veined(u,v):
        across = abs(2*v-1)
        vein = max(smooth(.16,.03,abs(across-k)) for k in (0,.45*u+.1,.95))
        return mul(paint('fff0c4'),1-.0*u) if vein < .01 else tuple(p+(q-p)*.55*vein for p,q in zip(paint('fff0c4'),paint('c98d3f')))
    sheet(m,18,18,(wing if side < 0 else lambda u,v: wing(u,1-v)),veined,wraps=False,back=.004)
    def case(u,v,side=side):
        w = .03*sin(pi*min(1,.05+.95*u))**.7*(2*v-1)
        return (side*(.014+.078*u),.057+.062*u+.012*sin(pi*v),-.083-.012*u+w)
    def lined(u,v):
        return tuple(p+(q-p)*smooth(.6,.95,abs(2*v-1)) for p,q in zip(paint('6b3a4c'),paint('e0a24a')))
    sheet(m,16,14,(case if side < 0 else lambda u,v: case(u,1-v)),lined,wraps=False,back=.006)
m.plain()
save(m,'glowbug')

# The same pane as the oak lamp sits in an open brass basket.
m = Relief()
m.profile(O,[(-.09,.24,.62),(.11,.25,.88),(.36,.147,1),(.87,.102,.95),
             (1.02,.182,1.09),(1.11,.234,.87)],OAK,12)
m.mark("upright",scale=.41)
for y,r,h,c in [(.12,.267,.105,TEAL),(.19,.235,.031,BRASS),(.91,.149,.072,TEAL),
                (1.074,.27,.106,TEAL),(1.134,.245,.044,BRASS),(1.51,.255,.074,BRASS)]:
    collar(m,(0,y,0),r,h,c,n=12)
for i in range(6):
    a = tau*i/6
    m.cord([(cos(a)*r,y,sin(a)*r) for r,y in [(.21,1.12),(.24,1.28),(.227,1.51)]],.023,'75442e',7,Z)
cap(m,0,1.54,0,.387)
m.cord([(.112*cos(i*pi/12),1.8+.128*sin(i*pi/12),0) for i in range(13)],.023,BRASS,8,Z)
for side in [-1,1]:
    flower(m,0,.593,.119,.095,CREAM)
    m.plane(O,(-1,0,0),(0,1,0))
save(m,'moon_lamp')
