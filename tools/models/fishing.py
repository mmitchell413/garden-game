"""Carve the pond's bamboo rod, painted cork and six little fish."""
from math import cos, sin, tau
from cottage import Relief
from garden_kit import paint
from structures import save, collar, oval, O, Z, X, Y, OAK, CREAM, BRASS, TEAL, ROPE
from boundaries import flower

m = Relief()
m.profile(O,[(-.24,.135,.7),(.13,.14,.9),(.64,.11,1),(.75,.143,1.1)],OAK,10)
for y,r,h,c in [(.15,.152,.11,TEAL),(.59,.13,.054,ROPE),(.65,.135,.04,ROPE),(.74,.16,.08,TEAL)]:
    collar(m,(0,y,0),r,h,c)
for x in [-.115,.115]:
    oval(m,(x,.81,0),(.053,.132,.068),BRASS)
flower(m,0,.387,.126,.084,CREAM)
def pole(t):
    return (0,.865+.75*t-.24*t*t,2.48*t)
m.sweep([(pole(i/10),.045-.026*i/10,1) for i in range(-2,11)],'e4a248',10,X)
for i in [-.2,-.05,.08,.4,.72,.99]:
    m.cord([pole(i),pole(i+.018)],.055-.025*i,TEAL)
m.cord([pole(-.22),pole(-.065)],.064,OAK)
for x,r,h,c in [(0,.131,.095,TEAL),(.058,.104,.025,BRASS),(-.058,.104,.025,BRASS),(.095,.031,.081,OAK)]:
    collar(m,(x,.63,-.316),r,h,c,X,16)
save(m,'pond_rod')
m = Relief()
m.profile(O,[(-.15,.018,.65),(-.05,.107,.8),(.062,.114,1),(.12,.08,1)],CREAM,14)
m.profile(O,[(.05,.115,.85),(.115,.101,1),(.17,.041,1.08),(.28,.023,1)],'ec5336',14)
collar(m,(0,.048,0),.118,.033,TEAL)
oval(m,(0,.28,0),(.034,.039,.034),BRASS)
save(m,'pond_cork')

def fish(name,body,fin,mark,h,pattern):
    m = Relief()
    # Taper to a narrow wrist before the forked tail.
    def scales(p,a,i,tint):
        x,y,z=p
        if y < -.055:
            tint = paint("ffedbd", .95)
        elif name == "minnow" and abs(y) < .036:
            tint = paint("bcffd3", 1.1)
        return (x,y*h,z*.74),tint
    m.profile(O,[(-.39,.04,.86),(-.33,.128,1),(-.21,.189,1),(-.035,.214,1),
                 (.15,.161,.97),(.31,.055,.83),(.36,.037,1)],body,20,axis=X,ref=Y,deform=scales,soften=True)
    def blade(at,tip,width,color):
        mid=tuple((a+b)*.5 for a,b in zip(at,tip))
        def thin(p,a,i,tint):
            return (p[0],p[1],mid[2]+(p[2]-mid[2])*.31),tint
        m.sweep([(at,.025,.7),(mid,width,1),(tip,.013,1.1)],color,10,Z,deform=thin,soften=True)
    for s in [-1,1]:
        blade((.285,0,0),(.524,s*.155,0),.095,fin)
        for z,r,c in [(.113,.054,CREAM),(.133,.04,'302638'),(.161,.013,'ffffff')]:
            oval(m,(-.252 if r>.02 else -.267,.04 if r>.02 else .053,s*z),(r,r,r*.61),c)
        for i in range(3):
            x=-.078+i*.091
            y=(.07 if i%2 else .026)*h
            if pattern==1:
                oval(m,(x,.072*h,s*(.129-.009*i)),(.032,.079*h,.022),mark)
            else:
                oval(m,(x,y,s*(.141-.008*i)),(.022,.022,.014),mark,8)
        blade((-.125,-.044,s*.128),(.054,-.115*h,s*.21),.069,fin)
    blade((-.129,.131*h,0),(.112,.283*h,0),.105,fin)
    oval(m,(-.385,-.018,0),(.026,.024,.045),fin)
    save(m,'fish_'+name)

fish('minnow','7ac3bb','378786','ffed98',.68,0)
fish('perch','b5c754','f79446','446c42',1,1)
fish('petal','f59a99','bd4860','fff6c9',1.06,0)
fish('sun','ffc53a','e5622c','fff3ab',1.13,1)
fish('maple','d26237','91423d','ffce65',.88,0)
fish('frost','94cbe6','5364ae','f0ffff',.86,1)
