"""Painted wing pairs, a willow net, path flowers and a tiny butterfly refuge."""
from math import sin, cos, tau, pi, sqrt
from garden_kit import Model, add, mul
from cottage import Relief
from structures import save, collar, oval, O, X, Y, Z, TEAL, OAK, BRASS, ROPE, CREAM, flower
from wildlife import save as wild, plume, blossom, butterfly_wing

for pattern,(name,base,accent,length) in enumerate([
    ('blue','59abde','b9edfa',1), ('lemon','f4cd42','fffab1',.91),
    ('rose','ec7b90','ffdda7',1.12), ('peacock','269d91','e6d657',1.18),
    ('copper','ec7133','f8ba40',.98), ('snow','c9dffc','7876cb',1.05)], 1):
    m = Model()
    butterfly_wing(m,base,accent,length,pattern)
    wild(m,'wing_'+name)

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
# Build each wall panel once. The chamfer and dark recessed slots
# on either face sit clear of the paint instead of overlapping boards.
for j in range(5):
    x=(j-2)*.147
    panel = len(m.points)
    m.block(x,1.303,.146,.632,-.312,.312,'d28b4d' if j%2 else 'e6a661',.018,closed=True)
    m.mark("upright",panel,.13+.167*j)
for x in [-.37,.37]:
    m.block(x,1.3,.073,.69,-.349,.354,TEAL,closed=True)
for s in [-1,1]:
    for x in [-.147,0,.147]:
        for w,h,z,c in [(.041,.201,.321,'a46135'),(.029,.18,.327,'4d3031')]:
            m.slab([(x+w*cos(a*tau/16),1.33+h*sin(a*tau/16)) for a in range(16)],
                   .309,z,c,.003)
    for x in [-.33,0,.33]:
        flower(m,x,1.02,.385,.1,CREAM if x else 'f58873')
    m.plane(O,(-1,0,0),Y)
m.plane()
roof = len(m.points)
m.profile(O,[(1.586,.504,.7),(1.63,.654,.9),(1.718,.619,1),(1.91,.253,1.1),(2.03,.083,1.1)],TEAL,12)
m.mark("shingle",roof)
collar(m,(0,1.646,0),.664,.038,BRASS, n=12)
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
