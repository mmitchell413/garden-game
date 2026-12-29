"""Hand-painted prizes for the four seasonal garden walks."""
from math import sin, cos, pi
from kit.core import O, Y, Z
from kit.files import save
from kit.palette import BRASS, CREAM, DARK, HONEY, OAK, ROPE
from kit.plants import flower, sprig
from kit.relief import Relief
from kit.shapes import collar, oval

TEAL, RED, GOLD = '316e67', 'c04432', 'f5b531'


def prize(trim):
    m = Relief()
    m.profile(O,[(-.03,.292,.69),(.02,.33,.82),(.09,.32,1),(.118,.257,1.12),
                 (.225,.23,.93),(.263,.31,1),(.31,.307,1.06),(.329,.28,1.18)],HONEY,24,soften=True)
    collar(m,(0,.254,0),.296,.024,BRASS,n=24)
    collar(m,(0,.171,0),.264,.102,trim,n=24)
    return m


m = prize('9878a7')
oval(m,(0,.523,0),(.215,.247,.173),CREAM,18)
for s in (-1,1):
    # Tilt each ear from the root and curl its tip forward.
    def ear(p,t,i,c):
        x,y,z = p
        u = (y-.8)/.44
        return (x+s*(.09+.038*u+.09*u*u*(1 if s<0 else .34)),
                y-.038*u*(1-s),z*.74+.081*u**4), c
    for z,scale,color in [(0,1,'e7bc85'),(.058,.67,'e49b86')]:
        m.profile((0,1.019,z),[(h*.226*scale,r*.083*scale,shade)
                  for h,r,shade in [(-1,.24,.74),(-.52,.9,.89),(.16,1.04,1),
                                     (.71,.76,1.08),(.95,.4,1.1),(1,.09,1)]],
                  color,14,deform=ear,soften=True)
    oval(m,(s*.147,.374,.104),(.104,.07,.119),'e7bc85')
start = len(m.points)
oval(m,(0,.777,.025),(.245,.212,.196),CREAM,22)
m.mark("bunny",start)
oval(m,(0,.47,-.168),(.113,.116,.103),CREAM)
flower(m,.145,.93,.138,.085,'ef847e')
flower(m,-.032,.515,.171,.114,GOLD)
for s in (-1,1):
    oval(m,(s*.16,.532,.155),(.065,.096,.06),'e7bc85')
save(m,'bloom_bunny')

m = prize(TEAL)
collar(m,(0,.452,0),.078,.3,OAK)
for i in range(12):
    a = i*pi/6
    reach = .411 if i%2 else .478
    m.sweep([((r*cos(a+d),.798+r*sin(a+d),0),w,light)
             for r,d,w,light in [(.246,0,.042,.66),(.31,.008,.074,.87),
                                 (reach-.054,.081,.046,1.04),(reach-.013,.109,.022,1.13),
                                 (reach,.114,.006,1.12)]],
            'f4a82c' if i%2 else 'ec7527',10,ref=Z,soften=True)
start = len(m.points)
oval(m,(0,.798,0),(.313,.314,.143),GOLD,26)
m.mark("sun",start)
save(m,'sun_wheel')

m = prize('8c4931')
def lobes(p,t,i,c):
    x,y,z = p
    groove = (.5+.5*cos(8*t+pi+.42*(y-.57)+.27*sin(3*t)))**2
    radius = 1-.113*groove+.018*sin(3*t)
    return (x*radius,y,z*radius),tuple(v*(1-.24*groove) for v in c)


start = len(m.points)
m.profile(O,[(.36,.06,.62),(.302,.194,.75),(.365,.337,.86),(.507,.417,.96),
             (.649,.408,1),(.792,.324,1.09),(.854,.178,1.11),(.769,.045,.79)],
          'ed792a',64,deform=lobes,soften=True)
m.mark("pumpkin",start)
m.sweep([((0,.743,0),.098,.53),((0,.872,0),.059,.92),((.04,.947,0),.044,1),
         ((.122,.962,-.017),.049,1.2)],'687436',10,Z,soften=True)
m.cord([(.04,.89,.04),(-.16,.916,.061),(-.24,.99,.07),(-.22,1.048,.068),
        (-.143,1.041,.064),(-.144,.985,.068),(-.18,.99,.064)],.012,'76933b',6,Z,True)
sprig(m,-.047,.865,.083,-1.37,.149,.076,'7d993e')
flower(m,.176,.858,.198,.102,CREAM)
save(m,'pie_pumpkin')

m = prize('638fa3')
snow = 'fff6dc'
oval(m,(0,.562,0),(.301,.28,.27),snow,22)
start = len(m.points)
oval(m,(0,.926,0),(.23,.211,.213),snow,22)
m.mark("snowman",start)
m.profile((0,.921,.205),[(0,.046,.83),(.096,.031,1),(.163,.008,1.1)],'ef862e',8,axis=Z,ref=Y)
def wrap(p,t,i,c):
    x,y,z = p
    return (x,y+.021*sin(t+.43)+.007*sin(3*t),z),c


m.profile(O,[(.699,.187,.64),(.732,.258,.94),(.768,.239,.84),
             (.794,.255,1.1),(.838,.185,1)],RED,24,deform=wrap,soften=True)
for x,h in [(.188,.575),(.108,.464)]:
    def knit(p,t,i,c):
        u = (p[1]-h)/(.787-h)
        return (p[0]+.024*sin(u*4),p[1],.267-.056*u*u+.44*p[2]),c
    m.profile((x,h,0),[(u*(.787-h),r,light) for u,r,light in
              [(0,.049,.8),(.08,.059,1),(.16,.059,1),(.47,.058,.94),(.85,.053,.82),(1,.045,.74)]],
              RED,12,deform=knit)
    oval(m,(x+.012,h+.031,.266),(.058,.011,.028),GOLD)
    for dx in [-.036,0,.036]:
        oval(m,(x+dx,h-.014,.268),(.013,.033,.014),GOLD,6)
oval(m,(.13,.775,.212),(.08,.066,.059),RED,14)
for y in [.49,.61]:
    oval(m,(0,y,.271),(.032,.033,.023),DARK)
collar(m,(0,1.083,0),.23,.092,TEAL,n=24)
m.profile(O,[(1.1,.206,.85),(1.223,.162,1),(1.275,.087,1.1)],'56958b',20,soften=True)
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
