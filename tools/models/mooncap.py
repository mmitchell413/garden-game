"""Carve the mooncap trail and its matching garden lantern."""
from math import sin, cos, tau, pi
from cottage import Relief
from structures import save, collar, O, Z, BRASS, OAK, CREAM, TEAL, oval, flower

def cap(m, x, y, z, r):
    # Bake the cream markings into the curved cap for both lamp and trail materials.
    def enamel(p,t,i,c):
        h = (p[1]-y)/r
        dist = ((.18*sin(4.5*t))**2 + (h-.34-.025*cos(3*t))**2)**.5
        amount = max(0,min(1,(.102-dist)*23))
        return p, tuple(a+(b-a)*amount for a,b in zip(c,(1,.86,.59)))
    m.profile((x,y,z), [(h*r,w*r,v) for h,w,v in [
        (-.12,.27,.72),(-.04,.86,.85),(0,1,.98),(.1,.99,1),
        (.23,.92,1),(.29,.88,1),(.35,.83,1),(.41,.77,1.03),(.47,.7,1.05),
        (.59,.52,1.09),(.69,.22,1.15),(.7,.01,1.18)]], '369e99', 72,deform=enamel)
    collar(m,(x,y,z),r*1.01,r*.093,'f0ca77',n=20)

m = Relief()
for x,y,z,r in [(-.09,.65,-.09,.355),(.328,.425,.107,.242),(-.38,.26,.215,.181)]:
    m.profile((x,0,z),[(-.14,r*.48,.65),(.073,r*.55,.88),(y*.57,r*.29,1),
                       (y*.84,r*.36,1),(y,r*.74,.86)],'ffe5ad',12)
    cap(m,x,y,z,r)
    for i in range(5):
        a = tau*i/5
        oval(m,(x+r*.53*cos(a),.04,z+r*.53*sin(a)),(.076,.11,.076),'83ad46',7)
save(m,'mooncap')

m = Relief()
# The glowing abdomen is a separate sphere in Scenery.
oval(m,(0,.022,-.084),(.052,.046,.052),'472944',9)
for side in [-1,1]:
    oval(m,(side*.073,.059,-.015),(.062,.022,.081),'fff3ce',8)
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
