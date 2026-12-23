"""Hand-painted prizes for the four seasonal garden walks."""
from math import sin, cos, pi
from garden_kit import O, Y, Z
from cottage import Relief
from market import oval, OAK, HONEY, DARK, CREAM
from boundaries import flower, sprig
from structures import save, collar, BRASS, ROPE

TEAL, RED, GOLD = '316e67', 'c04432', 'f5b531'


def prize(trim):
    m = Relief()
    m.profile(O,[(-.03,.292,.69),(.02,.33,.82),(.09,.32,1),(.118,.257,1.12),
                 (.225,.23,.93),(.263,.31,1),(.31,.307,1.06),(.329,.28,1.18)],HONEY,12)
    collar(m,(0,.171,0),.264,.102,trim,n=12)
    for i in range(8):
        a = i*pi/4
        oval(m,(.257*sin(a),.17,.257*cos(a)),(.023,.024,.023),BRASS,6)
    return m


def face(m,y,z,w):
    for s in [-1,1]:
        oval(m,(s*w,y,z),(.022,.033,.019),DARK,8)
        oval(m,(s*w-.004,y+.012,z+.016),(.008,.009,.006),CREAM,6)
    m.cord([(-.042,y-.044,z),(-.02,y-.06,z+.004),(.012,y-.061,z+.004),(.044,y-.042,z)],.008,DARK,6,Z)


m = prize('9878a7')
oval(m,(0,.523,0),(.215,.247,.173),CREAM)
for s in (-1,1):
    oval(m,(s*.105,1.005,0),(.086,.23,.067),'e7bc85')
    oval(m,(s*.106,1.015,.047),(.048,.164,.027),'e49b86')
    oval(m,(s*.147,.374,.104),(.104,.07,.119),'e7bc85')
oval(m,(0,.777,.025),(.245,.212,.196),CREAM)
oval(m,(0,.47,-.168),(.113,.116,.103),CREAM)
face(m,.797,.212,.085)
oval(m,(0,.78,.226),(.032,.02,.021),'ae5c4b')
flower(m,.145,.93,.138,.085,'ef847e')
flower(m,-.032,.515,.171,.114,GOLD)
for s in (-1,1):
    oval(m,(s*.16,.532,.155),(.065,.096,.06),'e7bc85')
save(m,'bloom_bunny')

m = prize(TEAL)
collar(m,(0,.452,0),.078,.3,OAK)
for i in range(12):
    a = i*pi/6
    def ray(r,d):
        return (r*cos(a+d),.798+r*sin(a+d))
    m.slab([ray(.233,-.23),ray(.419 if i%2 else .47,.04),ray(.233,.23)],
           -.055,.051,'f4a82c' if i%2 else 'ec7527',.014,closed=True)
oval(m,(0,.798,0),(.313,.314,.143),GOLD)
face(m,.819,.141,.092)
for s in [-1,1]:
    oval(m,(s*.162,.759,.122),(.049,.024,.017),'ec7939')
save(m,'sun_wheel')

m = prize('8c4931')
for i in range(9):
    a = i*2*pi/9
    oval(m,(.235*sin(a),.573,.235*cos(a)),(.176,.258,.165),'ef842e' if i%2 else 'd66627')
m.cord([(0,.721,0),(0,.889,0),(.09,.985,-.017)],.068,'687436',8,Z,True)
sprig(m,-.047,.865,.083,-1.37,.149,.076,'7d993e')
flower(m,.176,.858,.198,.102,CREAM)
face(m,.591,.394,.068)
save(m,'pie_pumpkin')

m = prize('638fa3')
snow = 'fff6dc'
oval(m,(0,.562,0),(.301,.28,.27),snow)
oval(m,(0,.926,0),(.23,.211,.213),snow)
face(m,.944,.205,.077)
m.profile((0,.921,.205),[(0,.046,.83),(.096,.031,1),(.163,.008,1.1)],'ef862e',8,axis=Z,ref=Y)
collar(m,(0,.771,0),.241,.107,RED)
m.block(.126,.65,.101,.284,.22,.279,RED,.016,closed=True)
for x in [.096,.127,.158]:
    oval(m,(x,.503,.253),(.014,.043,.019),GOLD,6)
for y in [.49,.61]:
    oval(m,(0,y,.271),(.032,.033,.023),DARK)
collar(m,(0,1.083,0),.23,.092,TEAL)
m.profile(O,[(1.1,.206,.85),(1.223,.162,1),(1.275,.087,1.1)],'56958b',10)
oval(m,(0,1.305,0),(.083,.088,.08),RED)
save(m,'snow_friend')

# The trail has a double-tailed pennant that stays behind at each stop.
m = Relief()
m.profile(O,[(-.07,.046,.67),(1.68,.037,1)],OAK,8)
oval(m,(0,1.708,0),(.076,.087,.077),BRASS)
for y in [1.288,1.59]:
    collar(m,(0,y,0),.062,.049,ROPE, n=8)
m.slab([(.024,1.297),(.418,1.276),(.542,1.321),(.402,1.445),(.568,1.608),(.277,1.575),(.024,1.604)],-.023,.024,RED,.01,closed=True)
flower(m,.196,1.451,.024,.098,CREAM)
save(m,'festival_flag')
