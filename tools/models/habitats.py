"""Rebuild the two wildlife shelters with python tools/models/habitats.py."""
from math import cos, sin, tau
from garden_kit import O, Z
from cottage import Relief
from market import OAK, HONEY, DARK, CREAM, oval
from structures import collar, save, ROPE
from boundaries import flower


def hotel():
    m = Relief()
    m.profile(O, [(-.07,.17,.62),(.12,.18,.9),(.38,.14,1),(.61,.15,.84)], OAK, 9)
    for y in (.33,.366):
        collar(m,(0,y,0),.162,.042,ROPE)
    m.block(0,.8,.84,.61,-.29,.225,DARK,closed=True)
    for sign in (-1,1):
        m.block(sign*.418,.789,.11,.578,-.31,.295,OAK,closed=True)
        collar(m,(sign*.41,.533,.31),.027,.028,DARK,Z,8)
    m.block(0,.515,1.04,.116,-.33,.313,HONEY,closed=True)
    # Hollow reed ends with a little variation in depth.
    for row in range(4):
        for i in range(6-row%2):
            k = i+row*7
            p = ((i-2.5+row%2*.5)*.118,.637+row*.106,.265+.016*sin(k*4))
            r = .055+.005*sin(k*7)
            m.profile(p,[(-.05,r,.64),(.014,r,1),(.021,r*.85,1.15)],
                      (HONEY,'eeb76b','ce8641')[k%3],9,axis=Z)
            collar(m,(p[0],p[1],p[2]+.021),r*(.49+.13*cos(k)),.004,'623527',Z,9)
    m.slab([(-.47,1.016),(.47,1.016),(.04,1.39)],-.31,.29,'57816a',closed=True)
    flower(m,.025,1.15,.298,.102,CREAM)
    for sign in (-1,1):
        for i in range(3):
            x = .04+sign*i*.187
            y = 1.45-i*.118
            x2 = x+sign*(.254+.015*cos(i))
            profile = [(x,y-.109),(x2,y-.269),(x2,y-.157),(x,y)]
            m.slab(profile if sign==1 else profile[::-1],-.38,.395+.012*sin(i),
                   ('769343','668747','567447')[i],.023,closed=True)
    m.cord([(.04,1.415,-.4),(.04,1.435,0),(.04,1.42,.42)],.062,'94a954',10)
    for x,z,r in [(-.068,-.19,.122),(-.15,-.126,.082),(-.065,-.033,.064),(.113,.245,.075)]:
        oval(m,(x,1.453-.58*abs(x-.04),z),(r*.79,r*.6,r),'9bab52',10)
    save(m,'bee_hotel')


def dish():
    m = Relief()
    clay = 'be6040'
    m.profile(O,[(-.03,.325,.63),(.026,.36,.8),(.085,.347,1),(.14,.265,.86),
                 (.201,.233,.76),(.258,.409,.94),(.382,.52,1.06),(.405,.49,1),
                 (.35,.423,.8)],clay,32)
    collar(m,(0,.108,0),.317,.046,'e2985b',n=32)
    collar(m,(0,.322,0),.478,.035,CREAM,n=32)
    m.profile(O,[(.361,.517,.74),(.383,.552,.96),(.426,.551,1.1),
                 (.45,.509,1.15),(.428,.463,.9),(.364,.432,.7)],'d7784c',32)
    collar(m,(0,.382,0),.451,.018,'71b3ac',n=32)
    # Two shallow irregular rings, with darker sand at the waterline.
    for i,(scale,y,c) in enumerate([(1,.394,'996344'),(.87,.401,'c69860')]):
        rim = []
        for j in range(24):
            a = tau*j/24
            r = scale*(1+.095*cos(3*a)+.07*sin(5*a))
            rim.append((-.108+.264*r*cos(a),-.057+.19*r*sin(a)))
        m.plane(O,(1,0,0),(0,0,-1))
        m.slab(rim,.377+i*.016,y,c,.007)
    m.plane()
    for x,z,r in [(-.32,.045,.027),(-.163,.16,.034),(-.114,.128,.018),(-.052,.215,.029)]:
        oval(m,(x,.401,z),(r,.66*r,r*.85),'dab187',8)
    for x,z,r,c in [(-.25,.12,.113,'e7cc9d'),(-.123,.243,.073,'bb9986'),(.24,-.16,.127,'e4d3af')]:
        oval(m,(x,.402,z),(r,.58*r,r*.82),c)
    for i in range(12):
        a = tau*i/12
        oval(m,(.504*cos(a),.445,.504*sin(a)),(.026,.008,.026),CREAM,7)
    save(m,'butterfly_dish')


if __name__ == '__main__':
    hotel()
    dish()
