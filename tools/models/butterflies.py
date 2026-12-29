"""A willow net, path flowers and a tiny butterfly refuge."""
from math import sin, cos, tau, pi, sqrt
from kit.core import O, Y, Z, add, mul
from kit.files import save
from kit.palette import BRASS, CREAM, OAK, ROPE, TEAL
from kit.plants import blossom, flower, plume
from kit.relief import Relief
from kit.shapes import collar, small_oval as oval
from kit.wood import hood_tiles

m=Relief()
for i in range(8):
    a=tau*i/8
    x,z=.36*cos(a),.3*sin(a)
    y=.42+.077*(i%4)
    root = (x*.72,-.065,z*.72)
    bend = (x*.82+.034*sin(3*a),.32,z*.82+.04*cos(2*a))
    tip = (x,y,z)
    m.sweep([(root,.016,.72),(bend,.012,.95),(tip,.008,1)],'739241',8,soften=True)
    for side in (-1,1):
        start = add(mul(root,.47-.13*side),mul(bend,.53+.13*side))
        angle = a+side*.92
        end = add(start,(.195*cos(angle),.125+.04*side,.195*sin(angle)))
        plume(m,start,end,.055,'819f43' if side>0 else '689047',thickness=.115)
    # Tilt the whole flower, including the pollen disc, around its own stem.
    first = len(m.points)
    blossom(m,tip,.122+.018*sin(5*i),[CREAM,'ee8288','ffc445'][i%3],7+i%3)
    tilt = .58+.31*sin(4*i)
    for k in range(first,len(m.points)):
        u,v,w = m.points[k]
        radial = (u-x)*cos(a)+(w-z)*sin(a)
        shift = radial*(cos(tilt)-1)+(v-y)*sin(tilt)
        m.points[k] = (u+shift*cos(a),y+(v-y)*cos(tilt)-radial*sin(tilt),w+shift*sin(a))
save(m,'nectar')

m=Relief()
m.profile(O,[(-.15,.13,.7),(.12,.15,1),(.82,.093,1),(.9,.14,1)],OAK,10)
m.mark("upright",scale=.33)
for y,r,h,c in [(.14,.168,.11,TEAL),(.78,.119,.07,BRASS),(.87,.18,.1,TEAL)]:
    collar(m,(0,y,0),r,h,c)
m.block(0,.939,1.04,.122,-.38,.38,OAK,closed=True)
# A box of painted boards, with long slots on all four sides for wings to slip through.
core = len(m.points)
m.block(0,1.3,.72,.63,-.3,.3,'4d3a34',closed=True)
for turn, wide, deep in ((0,.37,.312),(1,.312,.37),(2,.37,.312),(3,.312,.37)):
    out, across = ((0,0,1),(1,0,0),(0,0,-1),(-1,0,0))[turn], ((1,0,0),(0,0,-1),(-1,0,0),(0,0,1))[turn]
    m.plane(O,across,Y)
    n = 5 if turn % 2 == 0 else 4
    step = 2*(wide-.035)/n
    for j in range(n):
        x = (j-(n-1)/2)*step
        panel = len(m.points)
        m.block(x,1.303,step*.985,.632,deep-.05,deep,('74b3a4','86c2b1','69a797')[(j+turn)%3],.016,closed=True)
        m.mark("upright",panel,.13+.167*j+.3*turn)
    for j in range(n-1):
        x = (j-(n-2)/2)*step
        for w,h,z,c in [(.043,.2,deep+.012,'f1dfb0'),(.029,.182,deep+.017,'3f2c30')]:
            m.slab([(x+w*cos(a*tau/20),1.34+h*sin(a*tau/20)) for a in range(20)],deep-.01,z,c,.004)
    for y,c in ((1.012,CREAM),(1.598,CREAM)):
        m.block(0,y,2*wide+.06,.05,deep-.02,deep+.03,c,.014,closed=True)
    for j in range(3):
        x = (j-1)*wide*.8
        flower(m,x,1.08,deep+.004,.066,'ffc75a' if j==1 else 'f58873')
m.plane()
for x in (-.37,.37):
    for z in (-.312,.312):
        post = len(m.points)
        m.sweep([((x,.99,z),.042,.8),((x,1.02,z),.05,1),((x,1.55,z),.047,1),((x,1.6,z),.052,1.05)],CREAM,12)
        m.mark("upright",post,x+z)
roof = len(m.points)
m.profile(O,[(1.6,.44,.55),(1.612,.62,.7),(1.64,.63,.8),(1.718,.585,.8),(1.91,.24,.9),(2.03,.07,1)],'2e615a',24)
hood_tiles(m,[(1.632,.672),(1.7,.612),(1.765,.51),(1.83,.4),(1.9,.29),(1.965,.18),(2.035,.075)],'57a08f',22,.012)
m.mark("shingle",roof)
oval(m,(0,2.026,0),(.09,.09,.09),BRASS)
# A little gilded butterfly perched on the ridge.
for side in (-1,1):
    oval(m,(side*.092,2.172,0),(.093,.085,.026),'eb963e')
    oval(m,(side*.075,2.076,0),(.061,.061,.023),'ec7b49')
    for face in [-1,1]:
        oval(m,(side*.119,2.196,face*.022),(.029,.029,.011),CREAM)
    m.cord([(0,2.16,0),(side*.018,2.24,0),(side*.048,2.278,0)],.009,OAK,6,Z)
oval(m,(0,2.135,0),(.025,.102,.032),'663f32')
save(m,'sanctuary')

m=Relief()
m.profile(O,[(-.24,.031,.7),(-.18,.029,1),(.36,.017,1),(.39,.016,1)],OAK,10)
for y in [-.17,-.15,.263,.283,.303]:
    collar(m,(0,y,0),.031,.019,TEAL)
for r,c in [(.21,'b77042'),(.196,ROPE)]:
    m.cord([(r*cos(i*tau/48),.556+r*sin(i*tau/48),0) for i in range(49)],.009,c,7,Z)
for i in range(16):
    for s in [-1,1]:
        def knot(j):
            a=tau*(i+s*j*.48)/16
            r=.196*sqrt(1-(j/8)**2)
            return (r*cos(a),.556+r*sin(a)-.16*j/8,.264*j/8)
        m.cord([knot(j) for j in range(9)],.0018,CREAM,4,Z)
flower(m,0,.328,.023,.053,'ffc64b')
save(m,'willow_net')
