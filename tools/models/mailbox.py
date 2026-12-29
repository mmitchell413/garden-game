"""Cottage post, with a moving pennant and a wax-sealed letter."""
from math import sin

from kit.core import O, X, Y, Z
from kit.files import save
from kit.palette import BRASS, CREAM, DARK, HONEY, OAK, ROPE
from kit.plants import flower
from kit.relief import Relief
from kit.shapes import collar, small_oval as oval

RED, SAGE, TEAL = 'c74732','75946a','35675f'
m = Relief()
m.block(0,.298,.166,.83,-.09,.095,OAK,closed=True)
for y in (.13,.57,.606):
    collar(m,(0,y,0),.127,.036,ROPE,n=9)
m.block(0,.68,.618,.092,-.265,.284,HONEY,closed=True)
# A box of painted planks: three to a side, and a gable end front and back.
m.slab([(-.25,.71),(.25,.71),(.25,1.07),(.0,1.225),(-.25,1.07)],-.2,.2,'2b524b',.02,closed=True)
for s in (-1,1):
    m.plane(O,(0,0,-s),Y)
    for i in range(3):
        m.block(0,.775+.118*i,.452,.116,.236,.266,(TEAL,'417a70','2f5f57')[i],.012,closed=True)
    m.plane(O,(s,0,0),Y)
    for i in range(3):
        m.block(0,.775+.118*i,.53,.116,.196,.228,('417a70',TEAL,'396e64')[i],.012,closed=True)
    m.slab([(-.265,1.072),(.265,1.072),(.012,1.232),(-.012,1.232)],.196,.228,TEAL,.012,closed=True)
    flower(m,0,1.125,.226,.045,'ffc75a')
    for x in (-.245,.245):
        for y in (.775,.893,1.011):
            oval(m,(m.pos(x*.93,y,.23)),(.009,.009,.009),BRASS,8)
m.plane()
m.block(0,.899,.44,.29,.217,.248,SAGE,.026,closed=True)
m.block(0,.982,.405,.082,.25,.266,DARK,.013,closed=True)
m.block(0,.935,.454,.032,.251,.312,HONEY,.009,closed=True)
flower(m,0,.827,.258,.069,CREAM)
for s in (-1,1):
    for y in (.783,1.025):
        collar(m,(s*.196,y,.25),.013,.013,BRASS,Z,8)
    # Shingles over a thin deck of boards.
    m.slab([(s*x,y) for x,y in ((0,1.225),(.345,1.013),(.345,1.043),(0,1.262))][::s],-.31,.31,'7c3324',.01,closed=True)
    low, high = [(s*.36,1.04,z) for z in (-.32,.32)], [(0,1.266,z) for z in (-.32,.32)]
    first = len(m.points)
    m.tiles(low[::-s],high[::-s],4,5,('b8432f','c9553a','a83a2b','d1674a'),.01)
    m.mark("shingle",first)
m.sweep([((0,1.27,z),r,k) for z,r,k in ((-.35,.03,.7),(-.34,.043,.95),(-.1,.041,1),(.12,.042,1),(.34,.043,1.05),(.35,.03,1.1))],'d98a4a',14,X)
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
# A paper envelope, soft at its folds, with a round seal that the ring has pressed.
m.slab([(-.158,-.092),(.158,-.092),(.158,.092),(-.158,.092)],-.012,.012,'ffefc9',.008,closed=True)
m.slab([(-.15,.087),(-.012,-.018),(.012,-.018),(.15,.087)],.008,.021,'f6d49c',.006,closed=True)
for s in (-1,1):
    m.cord([(s*.15,-.084,.013),(s*.04,-.004,.014)],.0022,'d9b27c',6,Z)
    m.plane(O,(-1,0,0),Y)
    m.cord([(s*.09,.012,-.0125),(-s*.03,.014,-.0125)] if s>0 else [(-.08,-.018,-.0125),(.02,-.016,-.0125)],.0028,'8c6a55',6,Z)
m.plane()
m.block(.112,.054,.05,.052,-.018,-.01,'e08a6a',.004,closed=True)
m.profile((0,-.018,.02),[(0,.036,.7),(.006,.041,.95),(.013,.038,1.12),(.015,.029,1.02),(.011,.026,.8),(.012,.002,.95)],RED,26,axis=Z,
          deform=lambda p,a,i,c: (((p[0])*(1+.05*sin(3*a+1)),-.018+(p[1]+.018)*(1+.05*sin(5*a)),p[2]),c))
flower(m,0,-.018,.031,.019,'e0664a')
m.plain()
save(m,'mail_letter')
