"""Cottage post, with a moving pennant and a wax-sealed letter."""
from garden_kit import O, Y, Z, X
from cottage import Relief
from market import oval, OAK, DARK, HONEY, CREAM
from structures import save, collar, ROPE, BRASS
from boundaries import flower

RED, SAGE, TEAL = 'c74732','75946a','35675f'
m = Relief()
m.block(0,.298,.166,.83,-.09,.095,OAK,closed=True)
for y in (.13,.57,.606):
    collar(m,(0,y,0),.127,.036,ROPE,n=9)
m.block(0,.68,.618,.092,-.265,.284,HONEY,closed=True)
m.slab([(-.264,.71),(.264,.71),(.264,1.081),(.018,1.245),(-.264,1.075)],-.225,.225,TEAL,.024,closed=True)
m.block(0,.899,.484,.313,.217,.253,SAGE,.026,closed=True)
m.block(0,.982,.405,.082,.25,.266,DARK,.013,closed=True)
m.block(0,.935,.454,.032,.251,.312,HONEY,.009,closed=True)
flower(m,0,.827,.258,.069,CREAM)
for s in (-1,1):
    for y in (.783,1.025):
        collar(m,(s*.213,y,.255),.013,.013,BRASS,Z,8)
    for i,c in enumerate(('a34230','c25936','d16b42')):
        pts=[(s*x,y) for x,y in [(-.009,1.188),(.36,1.004),(.369,1.074),(.008,1.29)]]
        m.slab(pts[::s],-.318+i*.207,-.101+i*.207,c,.014,closed=True)
collar(m,(0,1.263,0),.061,.688,'e68b47',Z,10)
for x,y,z,r in [(.048,1.258,-.201,.08),(.119,1.218,-.229,.068),(.158,1.19,-.164,.04)]:
    oval(m,(x,y,z),(r,r*.61,r*1.19),'89973f',8)
collar(m,(.282,.879,0),.061,.066,BRASS,X,10)
save(m,'mailbox')
m = Relief()
m.block(0,.184,.042,.409,-.021,.021,HONEY,.009,closed=True)
m.slab([(-.03,.283),(.173,.276),(.132,.344),(.188,.413),(-.028,.431)],-.028,.028,RED,.009,closed=True)
oval(m,(0,.434,0),(.039,.039,.039),BRASS)
collar(m,(0,0,0),.042,.049,RED,X,10)
save(m,'mail_flag')
m = Relief()
m.block(0,0,.315,.184,-.019,.013,'ffebbb',.009,closed=True)
m.slab([(-.149,.088),(0,-.022),(.149,.088)],.012,.025,'edbd76',.004,closed=True)
collar(m,(0,-.013,.03),.036,.018,RED,Z,10)
save(m,'mail_letter')
