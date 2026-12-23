"""Clover, a bluebird in a red neckerchief. Local forward is +Z."""
from math import sin, cos
from garden_kit import O, X, Y, Z, add, mul
from cottage import Relief as Model
from wildlife import save, plume, oval, INK, CREAM

BLUE, SKY, NAVY = '4384aa','67b6cb','334e78'
RED, GOLD = 'be4234','ffac32'
m = Model()
for i in range(-2,3):
    plume(m,(0,.178,-.075),(.067*i,.295-.013*abs(i),-.426+.038*abs(i)),.058,
          [NAVY,BLUE,SKY][abs(i)],Y,.43)
def blend(a,b,t):
    t = min(1,max(0,t))
    return add(mul(a,1-t),mul(b,t))


def chest(p,a,i,tint):
    x,y,z = p
    bib = blend((1,.91,.72),(.96,.607,.26),(y-.116)*22)
    return (x,y,z*1.18),blend(tint,bib,(z-.038-.28*abs(x))*23)


angles = [(i/24-.5)*3.10 for i in range(25)]
m.profile((0,.21,0),[(.186*sin(t),.196*cos(t),.95+.12*sin(t)) for t in angles],
          BLUE,40,deform=chest)
for s in (-1,1):
    for i in range(-1,2):
        oval(m,(s*.082+i*.029,.023,.04-.012*abs(i)),(.022,.023,.071), 'c37330',8)
    oval(m,(s*.083,.052,0),(.026,.051,.026), 'c37330',8)
m.profile((0,0,.034),[(.275,.173,.75),(.298,.198,.97),(.328,.186,1.1),(.34,.162,1)],RED,16)
plume(m,(.11,.306,.178),(.174,.17,.183),.038,RED,Z,.62)
oval(m,(.111,.292,.178),(.042,.042,.037),RED)
save(m,'clover')
m = Model()
def cheeks(p,a,i,tint):
    x,y,z = p
    edge = .013 + .16*abs(x) - .48*max(0,.119-z)
    return (x,y,z*.958),blend(tint,(1,.93,.77),(edge-y)*33)


m.profile(O,[(.186*sin(t),.196*cos(t),1+.13*sin(t)) for t in angles],BLUE,44,deform=cheeks)
for s in (-1,1):
    oval(m,(s*.109,-.001,.135),(.057,.066,.044),CREAM,14)
    oval(m,(s*.097,.012,.164),(.035,.042,.028),INK,14)
    oval(m,(s*.091,.026,.188),(.011,.012,.009),'fffde5',8)
    oval(m,(s*.143,-.045,.131),(.033,.014,.014),'ea9268',8)
m.profile((0,-.024,.17),[(0,.045,.74),(.03,.046,1.1),(.103,.006,.88)],GOLD,10,axis=Z)
for i in range(3):
    plume(m,(.015,.14,-.025),(.092-i*.066,.236-.018*i,-.115-.012*i),.046,BLUE if i==1 else SKY,Y,.56)
# Angle the daisy along the crown so the outer petals clear the plumage.
for i in range(6):
    a = i*1.0472
    oval(m,(-.132+.028*cos(a),.122+.028*sin(a),.103+.018*cos(a)-.017*sin(a)),
         (.019,.019,.018),CREAM,8)
oval(m,(-.146,.135,.114),(.021,.021,.021),GOLD,10)
save(m,'clover_head')
m = Model()
for i in range(6):
    plume(m,(0,0,.067-i*.025),(.029,-.176+i*.012,-.07-i*.042),.045,
          [NAVY,BLUE][i%2],X,.51)
oval(m,(.019,-.049,-.022),(.057,.094,.136),BLUE,14)
for i in range(4):
    plume(m,(.061,-.006,.06-i*.039),(.074,-.09,-.015-i*.04),.026,SKY,X,.49)
save(m,'clover_wing')
