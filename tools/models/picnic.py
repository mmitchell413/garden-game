"""Bramble's picnic, built to fit the stump table on the market green."""
from math import cos, sin, tau
from cottage import Relief
from market import save, oval, CREAM, HONEY, RED, SAGE
from boundaries import flower
from garden_kit import O, Y, Z
from structures import collar
from wildlife import plume

TEAL, GOLD = '397b75', 'f4b137'


def bowl(color):
    m = Relief()
    m.profile(O,[(0,.102,.64),(.022,.115,.77),(.074,.168,.9),(.139,.194,1),
                 (.161,.193,1.06),(.164,.17,.89),(.123,.158,.74)],color,20)
    m.profile(O,[(.134,.194,.91),(.139,.198,1),(.151,.198,1),(.155,.194,.98)],CREAM,20,caps=False)
    for i in range(14):
        a = tau*i/14
        oval(m,(.174*sin(a),.095,.174*cos(a)),(.011,.011,.011),CREAM,6)
    return m


m = bowl(TEAL)
for i in range(12):
    a = tau*i/12
    plume(m,(0,.106,0),(.184*sin(a),.225+.038*cos(a*5),.184*cos(a)),.074,
          ['77a441','b3c655','639953'][i%3],Y,.41)
for x,z,tilt in [(-.083,.043,.36),(.062,.094,.76),(.063,-.068,-.16),(-.04,-.06,.65)]:
    axis = (0,cos(tilt),sin(tilt))
    p = (x,.224,z)
    m.profile(p,[(-.035,.057,.81),(-.01,.079,.94),(.018,.078,1.1)],'d63749',14,axis=axis)
    m.profile(p,[(.018,.071,.94),(.021,.067,1)],'fff1cb',14,axis=axis)
save(m,'picnic_salad')

m = bowl('b44631')
collar(m,(0,.143,0),.171,.017,'ec8727',n=20)
for i in range(16):
    a = i*.55
    r = .01+.008*i
    oval(m,(r*sin(a),.153,r*cos(a)),(.026,.004,.022),'ffcc70',8)
for x,z in [(-.097,.035),(.087,.046),(.023,-.077)]:
    oval(m,(x,.153,z),(.031,.013,.015),SAGE,8)
m.cord([(.05,.142,0),(.187,.24,-.072),(.285,.315,-.123)],.017,HONEY,8,Y,True)
oval(m,(.281,.313,-.12),(.031,.027,.024),HONEY)
save(m,'picnic_soup')

m = Relief()
m.profile(O,[(0,.089,.66),(.018,.123,.89),(.18,.124,1),(.206,.104,.93),(.24,.106,1)],'9d2942',16)
collar(m,(0,.116,0),.126,.092,CREAM,n=16)
for s in [-1,1]:
    oval(m,(0,.111,.126*s),(.031,.035,.009),RED)
    oval(m,(0,.143,.126*s),(.023,.009,.01),SAGE)
m.profile(O,[(.193,.152,.81),(.247,.126,1),(.274,.122,1.13)],TEAL,16)
collar(m,(0,.226,0),.143,.014,GOLD,n=16)
for i in range(8):
    a = tau*i/8
    oval(m,(.071*sin(a),.274,.071*cos(a)),(.015,.004,.015),CREAM,6)
save(m,'picnic_jam')

m = Relief()
m.profile(O,[(0,.082,.72),(.058,.116,.92),(.169,.115,1),(.256,.065,.93),(.29,.081,1.05)],TEAL,14)
collar(m,(0,.279,0),.084,.037,GOLD,n=14)
flower(m,0,.127,.114,.056,CREAM)
for i in range(8):
    a = tau*i/8
    x,z = .145*sin(a), .138*cos(a)
    h = .475+.055*sin(3*a)
    m.cord([(0,.242,0),(x*.32,.362,z*.32),(x,h,z)],.011,SAGE,6,Z,True)
    plume(m,(x*.3,.35,z*.3),(x*1.62,.432,z*1.62),.049,SAGE,Y,.42)
    c = [GOLD,'ed7639',CREAM][i%3]
    oval(m,(x,h,z),(.083,.076,.071),c,10)
    flower(m,x,h,z+.052,.091,c)
flower(m,0,.565,.009,.094,GOLD)
oval(m,(0,.552,-.009),(.084,.08,.068),GOLD)
save(m,'picnic_posy')
