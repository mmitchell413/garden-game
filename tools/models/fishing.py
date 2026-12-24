"""Carve the pond's bamboo rod, painted cork and little fish."""
from math import cos, sin, tau
from cottage import Relief
from garden_kit import paint
from structures import save, collar, oval, O, Z, X, Y, OAK, CREAM, BRASS, TEAL, ROPE
from boundaries import flower

if __name__ == '__main__':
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

def fish(name,body,fin,h,pattern,form=0):
    m = Relief()
    # Taper to a narrow wrist before the forked tail.
    def scales(p,a,i,tint):
        x,y,z=p
        if y < -.055:
            tint = paint("ffedbd", .95)
        elif y > .09:
            tint = paint(body,.76)
        if pattern in ("char","pumpkin","gill") and y<-.044:
            tint = paint("f19345" if pattern!="gill" else fin)
        if pattern=="gold":
            tint = paint(body,.86+y*.8)
        return (x,y*h,z*.74),tint

    profile = [(-.39,.04,.86),(-.33,.128,1),(-.21,.189,1),(-.035,.214,1),
               (.15,.161,.97),(.31,.055,.83),(.36,.037,1)]
    m.profile(O,profile,body,24,axis=X,ref=Y,deform=scales,soften=True)
    # Keep these selectors in step with the fish branch in markings.gdshaderinc.
    patterns = ["bars","tiger","stripe","red","rainbow","chain","spot","twin","pumpkin",
                "gill","trout","char","pale","mottled","scales","gold","silver","olive","lemon"]
    m.mark("fish_spots",scale=4*patterns.index(pattern)+h)
    def blade(at,tip,width,color):
        mid=tuple((a+b)*.5 for a,b in zip(at,tip))
        def thin(p,a,i,tint):
            return (p[0],p[1],mid[2]+(p[2]-mid[2])*.31),tint
        m.sweep([(at,.025,.7),(mid,width,1),(tip,.013,1.1)],color,10,Z,deform=thin,soften=True)
    for s in [-1,1]:
        if name in ("sun","pumpkin","mango","olive","cider","acorn","dusk","cress","iris"):
            blade((.285,0,0),(.51,s*.067,0),.108,fin)
        else:
            blade((.285,0,0),(.524+.022*form,s*(.155+.018*(form%3)),0),.095-.009*(form%3),fin)
        blade((-.125,-.044,s*.128),(.054,-.115*h,s*.21),.069,fin)
    blade((-.129,.131*h,0),(.112+.042*form,(.283+.026*(form%3))*h,0),.105,fin)
    if pattern in ("bars","gill","pumpkin","stripe") and h>.9:
        blade((.10,.104*h,0),(.244,.198*h,0),.072,fin)
    if pattern in ("rainbow","trout","char","pale"):
        blade((.19,.087*h,0),(.257,.14*h,0),.034,fin)
    if name=="iris":
        for side in (-1,1):
            m.cord([(-.09,-.13,side*.08),(.04,-.237,side*.10),(.24,-.255,side*.10)],.006,fin)
    oval(m,(-.385,-.018,0),(.026,.024,.045),fin)
    if form in (1,3):
        blade((.04,-.12*h,0),(.23,-.21*h,0),.048,fin)
    if form >= 3:
        for side in (-1,1):
            m.cord([(-.36,-.015,.025*side),(-.395,-.079,.093*side),(-.35,-.129,.134*side)],.008,fin)
    save(m,'fish_'+name)

if __name__ == '__main__':
    from field_species import FISH, rows
    for key,_,_,body,fin,h,form,_,_,pattern in rows(FISH):
        fish(key,body,fin,float(h),pattern,int(form))
