"""Paint and carve the market ribbon rack and eight pleated rosettes."""
from math import cos, sin, tau
from kit.core import Z
from kit.palette import BRASS, CREAM, DARK, HONEY, OAK
from kit.plants import flower, sprig
from kit.relief import Relief
from kit.shapes import collar
from market import save

TEAL = '376859'
m = Relief()
for s in [-1,1]:
    x = .749*s
    m.block(x,.695,.14,2.10,-.157,.008,OAK,closed=True)
    collar(m,(x,.28,-.071),.116,.088,HONEY,n=8)
    collar(m,(x,1.79,-.071),.123,.095,TEAL,n=8)
    m.profile((x,0,-.071),[(1.82,.118,.75),(1.88,.11,1),(1.99,.022,1.2)],BRASS,8)
m.block(0,1.053,1.91,1.214,-.085,.051,DARK,closed=True)
for i,c in enumerate(['bf804a','cd9256','bd7b47','c88a52']):
    m.block(0,.588+.292*i,1.896,.292,.03,.083,c,.016,closed=True)
for y in [.463,1.64]:
    m.block(0,y,2.012,.083,-.075,.134,TEAL,.024,closed=True)
for x in [-.93,.93]:
    m.block(x,1.05,.093,1.143,-.055,.122,HONEY,.018,closed=True)
    for y in [.572,1.534]:
        collar(m,(x,y,.124),.021,.017,BRASS,Z,8)
m.block(0,1.788,1.372,.266,-.065,.117,TEAL,.045,closed=True)
for s in [-1,1]:
    flower(m,s*.551,1.79,.125,.078,CREAM)
    sprig(m,s*.462,1.751,.128,s*.48,.051,.022,'91aa51')
for i in range(8):
    x,y = (i%4-1.5)*.433, 1.403-(i//4)*.536
    # An unpainted outline remains where a prize has yet to hang.
    ring = []
    for j in range(49):
        a = tau*j/48
        r = .128+.009*cos(a*12)
        ring.append((x+r*cos(a),y+r*sin(a),.086))
    m.cord(ring,.006,'e3ad71',5,Z)
    collar(m,(x,y,.091),.039,.014,OAK,Z,10)
    collar(m,(x,y,.116),.025,.052,DARK,Z,10)
    collar(m,(x,y,.144),.039,.023,BRASS,Z,10)
save(m,'ribbon_rack')

def ribbon(name,color,fold,center,petals):
    m = Relief()
    for s in [-1,1]:
        pts=[(s*x,y) for x,y in [(.008,-.063),(.031,-.295),(.082,-.239),(.142,-.274),(.093,-.057)]]
        m.slab(pts[::s],-.019,.008,color,.006,closed=True)
        m.cord([(s*.094,-.105,.012),(s*.104,-.182,.012),(s*.118,-.242,.012)],.004,BRASS,6,Z)
    collar(m,(0,0,.012),.141,.047,fold,Z,16)
    for i in range(16):
        a = tau*i/16
        sprig(m,.117*cos(a),.117*sin(a),.032,a+.15,.057,.031,color if i%2 else fold,.031)
    collar(m,(0,0,.056),.104,.036,BRASS,Z,16)
    collar(m,(0,0,.073),.087,.021,CREAM,Z,16)
    for i in range(petals):
        a = tau*i/petals+.34
        sprig(m,.044*cos(a),.044*sin(a),.085,a,.033,.014 if petals>6 else .021,center,.014)
    collar(m,(0,0,.098),.026,.019,'f5ab34',Z,10)
    save(m,'ribbon_'+name)

ribbon('first','cd463b','e76a39','be373a',5)
ribbon('friend','488bbc','63b9cd','378596',4)
ribbon('grower','658739','9eb947','547e38',8)
ribbon('neighbor','c77196','e499a8','b74a75',6)
ribbon('wild','247c6c','46a596','327869',4)
ribbon('picnic','d88924','fcc042','ce5428',9)
ribbon('seasons','85649d','b193c5','81518e',5)
ribbon('road','485e95','6b92bf','435989',7)
