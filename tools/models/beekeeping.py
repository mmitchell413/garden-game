"""Build the painted beehive, honeycomb frames and seasonal preserve jars."""
from math import cos, sin, tau
from cottage import Relief
from structures import save, oval, O, X, Y, Z, TEAL, OAK, BRASS, CREAM, ROPE, collar
from boundaries import flower, sprig
from market import DARK, HONEY

m = Relief()
for x in [-.36,.36]:
    for z in [-.28,.28]:
        m.block(x,.145,.135,.41,z-.069,z+.069,OAK,closed=True)
        collar(m,(x,.083,z),.105,.079,TEAL,n=8)
for y,w,h,d,c in [(.316,1.09,.115,.47,TEAL),(.405,.90,.09,.38,DARK),
                   (.587,.96,.293,.405,'dc9237'),(.758,.99,.058,.425,OAK),
                   (.948,.96,.328,.405,'f6be56'),(1.122,1.04,.075,.45,CREAM)]:
    m.block(0,y,w,h,-d,d,c,.023,closed=True)
for x in [-.42,.42]:
    for y in [.49,.68,.84,1.05]:
        oval(m,(x,y,.409),(.019,.019,.012),BRASS,8)
for x in [-.28,.28]:
    m.block(x,.425,.31,.037,.37,.542,HONEY,closed=True)
    m.block(x,.461,.194,.05,.398,.413,'4b2a2a',.012,closed=True)
    flower(m,x,.934,.408,.116,CREAM)
    sprig(m,x+.068,.821,.408,.62,.066,.032,'56824b')
    sprig(m,x-.065,.82,.408,-.62,.056,.032,'68994d')
# A brass tap and a landing board for the jar.
m.block(0,.398,.371,.073,.41,.723,OAK,.021,closed=True)
collar(m,(0,.864,.427),.119,.072,TEAL,Z,12)
collar(m,(0,.864,.475),.086,.079,BRASS,Z,12)
m.cord([(0,.864,.48),(0,.864,.581),(0,.816,.624),(0,.765,.624)],.042,BRASS,10,X)
collar(m,(0,.775,.624),.054,.046,HONEY)
collar(m,(0,.933,.538),.025,.12,OAK)
collar(m,(0,.998,.538),.033,.185,TEAL,X)
# Overlapping courses of scalloped roof boards.
for i in range(4):
    w = 1.18-.247*i
    z = .525-.093*i
    y = 1.195+i*.084
    m.plane(O,X,(0,0,-1))
    m.block(0,0,w,z*2,y-.056,y+.055,('2e615a','418678')[i%2],.11,closed=True)
    m.plane()
    n = 8-2*i
    for j in range(n):
        x = (j-(n-1)/2)*(w-.15)/n
        # Broad scallops tuck under the course above with a worn lower lip.
        half = (w-.15)/n*.51
        drop = .069+.009*cos(j*3+i)
        m.slab([(x-half,y-.025),(x-.78*half,y-.056),(x-.32*half,y-drop),
                (x+.45*half,y-drop+.003),(x+.86*half,y-.049),(x+half,y-.018),
                (x+.91*half,y+.051),(x-.89*half,y+.051)],
               z-.054,z+.025,('468775','37766b','40816e')[(i+j)%3],.009,closed=True,tilt=.27)
collar(m,(0,1.536,0),.113,.092,BRASS)
oval(m,(0,1.633,0),(.083,.092,.083),HONEY)
# Carved bee on the lid
for s in [-1,1]:
    oval(m,(s*.084,1.25,.536),(.071,.047,.019),CREAM)
oval(m,(0,1.205,.543),(.065,.087,.038),'fdb32d')
for y in [1.182,1.23]:
    oval(m,(0,y,.577),(.057,.013,.009),DARK)
save(m,'beehive')

m=Relief()
for s in [-1,1]:
    for x,y in [(.218,.599),(.295,.641),(.295,.557),(.372,.599)]:
        collar(m,(s*x,y,.415),.049,.019,'fff2a4',Z,6)
        collar(m,(s*x,y,.426),.036,.016,'ec9e24',Z,6)
save(m,'comb')
for name,color,cloth in [('clover','f1ad25','61964e'),('sunflower','ff9b15','e1663e'),
                        ('heather','c75d2e','9b6298'),('spice','a54225','608db1')]:
    m=Relief()
    m.profile(O,[(0,.098,.64),(.025,.119,.87),(.175,.119,1),(.22,.09,1.12),(.248,.086,.97)],color,16)
    collar(m,(0,.018,0),.116,.016,'f7ce7b',n=16)
    m.profile(O,[(.201,.132,.75),(.235,.109,1),(.265,.11,1.14),(.277,.086,1.12)],cloth,14)
    collar(m,(0,.24,0),.115,.014,ROPE,n=16)
    for face in [1,-1]:
        collar(m,(0,.114,.117),.073,.014,CREAM,Z,12)
        flower(m,0,.114,.127,.055,cloth)
        m.plane(O,(-1,0,0),Y)
    save(m,'honey_'+name)
