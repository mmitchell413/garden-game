"""Build gnome-sized lawn decorations with python tools/models/decor.py."""
from math import sin, cos, pi
from garden_kit import O, Y, Z
from cottage import Relief
from market import oval, OAK, DARK, HONEY, CREAM
from structures import save, collar, ROPE, BRASS
from boundaries import sprig, flower
from wildlife import plume

SAGE, TEAL, GOLD = '648a6a', '386c62', 'e8ae48'


def fence():
    m = Relief()
    m.block(0,.317,.195,.764,-.104,.102,OAK,closed=True)
    collar(m,(0,.683,0),.144,.085,HONEY,n=8)
    m.profile(O,[(.71,.136,.72),(.77,.132,1),(.848,.057,1.1),(.856,.032,1.15)],TEAL,8)
    flower(m,0,.464,.108,.063,CREAM)
    save(m,'picket_post')
    m = Relief()
    for y in (.193,.49):
        m.block(0,y,.746,.103,-.062,.043,DARK,.021,closed=True)
    for x,h,c in [(-.226,.603,'d39a62'),(0,.638,'cf8e54'),(.226,.696,'e1aa70')]:
        m.slab([(x-.089,.037),(x+.089,.037),(x+.09,h-.096),(x+.029,h),
                (x-.021,h+.013),(x-.094,h-.071)],.031,.112,c,.013,closed=True)
        for y in (.19,.487):
            collar(m,(x,y,.115),.017,.012,'764534',Z,7)
    save(m,'picket_half')


def bench():
    m = Relief()
    for s in (-1,1):
        for z in (-.253,.221):
            x = s*.558
            leg = len(m.points)
            m.block(x,.205,.144,.52,z-.076,z+.076,OAK,closed=True)
            m.mark("upright",leg,.48+.21*s)
            collar(m,(x,.105,z),.109,.064,TEAL,n=8)
        m.block(s*.556,.473,.13,.408,-.303,-.195,DARK,closed=True)
        m.block(s*.56,.503,.102,.333,.127,.231,SAGE,closed=True)
        m.block(s*.56,.662,.16,.099,-.325,.308,HONEY,closed=True)
        oval(m,(s*.56,.66,.3),(.078,.05,.066),HONEY)
        for y in (.323,.357):
            collar(m,(s*.558,y,.221),.107,.036,ROPE,n=8)
    for i,c in enumerate((HONEY,'d38e4b','e0aa6a')):
        slat = len(m.points)
        m.block(0,.431+.007*i,1.39,.103,-.291+i*.198,-.103+i*.198,c,closed=True)
        m.mark("board",slat,.17+.31*i)
    for i in range(-3,4):
        h = .91+.17*cos(i*.49)+.012*sin(i*4)
        x = i*.189
        slat = len(m.points)
        m.slab([(x-.092,.45),(x+.092,.45),(x+.091,h-.057),(x+.067,h-.017),(x+.028,h),(x-.037,h+.003),(x-.07,h-.013),
                (x-.092,h-.04)],-.349,-.241,SAGE if i%2 else '759975',.016,closed=True)
        m.mark("upright",slat,.46+.122*i)
        collar(m,(x,.573,-.235),.018,.018,BRASS,Z,8)
    m.block(0,.6,1.29,.118,-.401,-.34,OAK,closed=True)
    for s in (-1,1):
        m.cord([(0,.74,-.224),(s*.134,.733,-.222),(s*.26,.764,-.224),
                (s*.397,.773,-.221)],.011,'d5d883',6,Z,True)
    flower(m,0,.845,-.237,.127,CREAM)
    for s in (-1,1):
        sprig(m,.215*s,.811,-.232,s*.55,.096,.039,'b7c96b')
        flower(m,.397*s,.773,-.231,.071,GOLD)
    save(m,'bench')


def sign():
    m = Relief()
    m.profile(O,[(-.06,.102,.56),(.33,.103,1),(.756,.08,.9),(1.29,.102,.91),(1.335,.077,1.14)],OAK,9)
    m.mark("upright",scale=.45)
    for y in (.621,.655,.689):
        collar(m,(0,y,0),.106,.036,ROPE)
    outline = [(-.618,.751),(.333,.78),(.347,.705),(.704,.995),(.35,1.297),
               (.339,1.212),(-.598,1.229),(-.65,1.17),(-.628,1.035),(-.575,1.018),(-.632,.972)]
    board = len(m.points)
    m.slab(outline,-.115,.137,HONEY,.026,closed=True)
    m.slab([(x*.92,.992+(y-.992)*.79) for x,y in outline],.127,.153,TEAL,.017,closed=True)
    m.mark("board",board,.74)
    flower(m,-.297,1.004,.161,.155,GOLD,True)
    sprig(m,-.117,.942,.154,.7,.069,.03,'91b356')
    m.cord([(.016,.989,.174),(.165,.998,.174),(.371,1.003,.174)],.029,CREAM,8,Y)
    m.cord([(.281,1.091,.174),(.394,1.002,.174),(.28,.898,.174)],.029,CREAM,8,Z)
    for x in (-.523,.501):
        collar(m,(x,1.002,.162),.022,.022,BRASS,Z,8)
    # The back has its own carved flower.
    m.plane(O,(-1,0,0),Y)
    flower(m,.286,.996,.122,.147,CREAM)
    save(m,'flower_sign')


def rose(m,x,y,z,r,angle):
    # Rounded, overlapping outer petals around a tightly furled center.
    for n,spread,length,width,depth,c in [(5,.57,.56,.45,0,'d45a5c'),
                                         (4,.36,.46,.37,.29,'f58a7b'),
                                         (3,.21,.33,.24,.53,'ffb292')]:
        for i in range(n):
            a = angle+2*pi*i/n
            # Roll the rim around the heart instead of stacking flat discs.
            rim = []
            for j in range(16):
                t = pi*j/8
                u = spread+width*sin(t)*(.88+.12*cos(t))
                v = length*cos(t)
                rim.append((x+r*(u*cos(a)-v*sin(a)),y+r*(u*sin(a)+v*cos(a))))
            cx,cy = x+r*(spread-.09)*cos(a),y+r*(spread-.09)*sin(a)
            m.mound(rim[::-1],z+depth*r,(cx,cy),z+(depth+.4+.075*cos(3*a))*r,c,.76)
            m.cap(list(range(len(m.points)-1,len(m.points)-17,-1)))
    sprig(m,x,y,z+.81*r,angle,.205*r,.17*r,'ad4146',.16*r)


def arch():
    m = Relief()
    for s in (-1,1):
        x = .644*s
        for z in (-.184,.184):
            post = len(m.points)
            m.profile((x,0,z),[(-.06,.092,.71),(.16,.095,.91),(.32,.078,1),(.997,.069,.97),
                              (1.62,.081,1),(1.709,.071,.94)],OAK,9)
            m.mark("upright",post,.43+.29*s)
            for y in (.177,1.593,1.644):
                collar(m,(x,y,z),.100 if y>1 else .114,.052,ROPE if y>1 else TEAL)
        for i in range(5):
            y = .286+i*.301
            m.cord([(x,y,-.185),(x,y,.185)],.033,HONEY,7)
            if i<4:
                m.cord([(x,y,.179*(-1)**i),(x,y+.301,-.179*(-1)**i)],.021,DARK,7)
        vine = [(x+.085*sin(i*.78),.07+i*.079,.209+.068*cos(i*.78)) for i in range(21)]
        m.cord(vine,.025,'537037',7,Z,True)
        for i in range(2,21,2):
            u,v,w = vine[i]
            sprig(m,u+.06*(-1)**(i//2),v,w+.033,(-1)**(i//2)*.72,.129,.057,'759848')
            if i in (6,14,20):
                flower(m,u,v+.032,.29,.089,'f9ceae' if i==6 else 'dd716c')
    for s in (-1,1):
        arc = [(.644*cos(i*pi/24),1.65+.59*sin(i*pi/24),.184*s) for i in range(25)]
        m.cord(arc,.079,HONEY,10,Z,True)
    for i in range(1,12,2):
        a = pi*i/12
        collar(m,(.644*cos(a),1.65+.59*sin(a),0),.044,.42,OAK,Z)
    for i in range(22):
        a = pi*i/21
        x,y = .687*cos(a),1.66+.642*sin(a)
        oval(m,(x,y,.063*sin(i)),(.135,.112+.018*cos(3*i),.228),('56783d','648b46','789944')[i%3],9)
        sprig(m,x,y,.223,a+.52,.127,.071,'8ea951',.048)
        sprig(m,x+.098*cos(a),y+.098*sin(a),.154,a-.61,.121,.052,'75984b',.036)
        if i in (1,5,8,11,15,19):
            rose(m,x,y+.029*sin(i),.259,.124+.026*cos(i*3),a+.4*i)
        elif i in (2,6,12,16,20):
            flower(m,x,y+.017*sin(i),.267,.078,'ffe1b8')
        if i%4==2:
            m.plane(O,(-1,0,0),Y)
            flower(m,-x,y,.237,.111,'f49788')
            m.plane()
    save(m,'rose_arch')


def lamp():
    m = Relief()
    m.profile(O,[(-.07,.166,.67),(.092,.173,.92),(.246,.145,1),(.441,.12,.82),
                 (.902,.112,1),(1.063,.138,.98)],OAK,10)
    m.mark("upright",scale=.62)
    for y,r,h,c in [(.127,.194,.094,TEAL),(.202,.172,.04,BRASS),(.86,.127,.052,ROPE),
                    (.91,.131,.046,ROPE),(.997,.169,.115,TEAL),(1.057,.271,.089,DARK),
                    (1.12,.239,.053,BRASS),(1.53,.26,.072,TEAL)]:
        collar(m,(0,y,0),r,h,c,n=12)
    flower(m,0,.605,.123,.095,CREAM)
    for i in range(6):
        a = i*pi/3
        x,z = cos(a),sin(a)
        m.cord([(.19*x,1.114,.19*z),(.228*x,1.275,.228*z),(.226*x,1.53,.226*z)],.021,'794635',7,Z)
    m.profile(O,[(1.52,.241,.6),(1.551,.327,.89),(1.593,.328,1),(1.66,.218,1.05),
                 (1.781,.109,1.11),(1.83,.083,.96)],'40786b',12)
    collar(m,(0,1.581,0),.335,.032,BRASS,n=12)
    m.profile(O,[(1.812,.074,.76),(1.843,.081,1),(1.899,.043,1.12),(1.92,.016,1)],GOLD,12)
    plume(m,(0,1.855,0),(-.183,1.933,.032),.078,'8ea755')
    save(m,'glow_post')
    m = Relief()
    m.profile(O,[(1.105,.165,.75),(1.258,.213,1),(1.448,.21,1.04),(1.542,.192,.83)],'ffffff',12)
    save(m,'glow_pane')


if __name__ == '__main__':
    fence()
    bench()
    sign()
    arch()
    lamp()
