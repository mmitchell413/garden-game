"""A pegged oak field easel with a 3:2 opening and painted daisies."""
from kit.core import Z
from kit.files import save
from kit.palette import BRASS, CREAM, DARK, HONEY, OAK
from kit.plants import flower, sprig
from kit.relief import Relief
from kit.shapes import collar

m = Relief()
TEAL = '397168'
for s in [-1,1]:
    pts = [(s*x,y) for x,y in [(.395,-.061),(.508,-.061),(.181,1.444),(.062,1.444)]]
    m.slab(pts[::s],-.12,-.024,OAK,.014,closed=True)
m.cord([(0,-.053,-.51),(0,1.24,-.075)],.067,DARK,8,Z,True)
m.block(0,.927,1.228,.891,-.054,.042,DARK,.023,closed=True)
m.block(0,.927,1.195,.862,.036,.067,CREAM,.018,closed=True)
for s in [-1,1]:
    m.block(s*.572,.927,.088,.862,.062,.13,HONEY,.014,closed=True)
    m.block(0,.927+s*.405,1.27,.102,.064,.138,TEAL,.015,closed=True)
    for y in [.522,1.332]:
        collar(m,(s*.572,y,.139),.021,.016,BRASS,Z,8)
m.block(0,.442,1.375,.086,-.105,.188,OAK,.014,closed=True)
m.block(0,1.395,.292,.109,-.121,.139,HONEY,.016,closed=True)
collar(m,(0,1.403,.138),.039,.042,BRASS,Z)
for x,y,s in [(-.506,1.344,1),(.494,.522,-1)]:
    for i in [-1,1]:
        sprig(m,x+s*.109,y+.021*i,.149,i*.46,.074,.027,'92ad51')
    flower(m,x,y,.163,.085,CREAM)
save(m,'photo_easel')
