"""Rebuild the little woodland visitors and their homes with python tools/models/woodlife.py."""
from math import sin, cos, tau
from garden_kit import Model, O, X, Y, Z
from market import oval, HONEY, OAK, DARK, CREAM
from cottage import Relief
from wildlife import save, plume, INK
from structures import save as structure, collar, ROPE
from boundaries import flower


def birdhouse():
    m = Relief()
    m.profile(O,[(-.06,.14,.7),(.14,.158,.93),(.58,.123,.8),(.86,.155,1)],OAK,10)
    for y in (.58,.621,.662):
        collar(m,(0,y,0),.158,.044,ROPE)
    collar(m,O,.201,.14,DARK)
    for y,r,h,c in [(.76,.25,.12,DARK),(.847,.51,.107,HONEY),(.91,.43,.08,'46766b')]:
        collar(m,(0,y,0),r,h,c,n=20)
    m.profile(O,[(.93,.395,.75),(1.08,.427,1),(1.47,.405,1.06),(1.6,.37,.8)],'6a9e89',20)
    # Little turned oak surround, perch, and copper pin.
    for z,r,c in [(.401,.189,DARK),(.426,.176,HONEY),(.448,.14,'582f2d'),(.456,.118,'3e2730')]:
        collar(m,(0,1.286,z),r,.04,c,Z,20)
    collar(m,(0,1.021,.521),.05,.29,OAK,Z)
    oval(m,(0,1.028,.638),(.183,.052,.139),HONEY,16)
    for s in [-1,1]:
        flower(m,s*.255,1.077,.353,.068,CREAM)
    # Overlapping acorn scales, deliberately staggered.
    m.profile(O,[(1.503,.42,.55),(1.55,.56,.78),(1.62,.55,1),(1.8,.38,1),(1.88,.18,.93)],'90422d',24)
    for j,(r,y,n) in enumerate([(.47,1.598,13),(.367,1.725,11),(.24,1.813,8)]):
        for i in range(n):
            a = tau*(i+j*.5)/n
            oval(m,(r*cos(a),y+.014*sin(5*a),r*sin(a)),(.139,.083,.139),
                 ('b95636','c36640','a64e31')[(i+j)%3],10)
    collar(m,(0,1.874,0),.217,.086,'925033',n=16)
    m.cord([(0,1.87,0),(-.04,2.02,0),(-.117,2.085,0)],.054,DARK,9,Z)
    plume(m,(-.03,2,0),(.232,2.07,.084),.103,'94ad55')
    structure(m,'birdhouse')


def logs():
    m = Relief()
    # Split rounds with a bark lip, pale heartwood and dark growth rings.
    for i,(x,y,r) in enumerate([(-.347,.158,.185),(.009,.174,.19),(.35,.147,.16),
                               (-.189,.45,.164),(.161,.462,.197)]):
        z = .37+.065*sin(5*i)
        m.profile((x,y,0),[(-.38,r*.92,.7),(-.34,r,1),(.13,r*.98,.86),(z,r,1)],
                  (DARK,OAK,'845032')[i%3],11,axis=Z)
        for j,(scale,c) in enumerate([(.83,'e3a568'),(.61,'b06d40'),(.53,'de9959'),(.22,OAK)]):
            collar(m,(x+.007*j,y,z+.006*j),scale*r,.012,c,Z,11)
    for z in (-.19,-.145):
        m.cord([(-.5,.05,z),(-.52,.21,z),(-.322,.573,z),(-.22,.627,z),(.17,.665,z),
                (.31,.602,z),(.504,.22,z),(.492,.05,z)],.024,ROPE,9,Z,True)
    for i in range(6):
        oval(m,(-.18+.09*cos(i),.59+.023*sin(i),.18+.107*sin(i)),(.091,.059,.096),
             ('879c49','9dad56')[i%2],9)
    for x,y,z in [(-.451,.298,.2),(-.424,.33,.135),(-.389,.365,.24)]:
        collar(m,(x,y,z),.021,.108,CREAM)
        oval(m,(x,y+.063,z),(.062,.045,.062),'df8751',9)
    structure(m,'ladybug_logs')


def frog():
    m = Model()
    green, lime = '639346','8eb64e'
    oval(m,(0,.153,-.044),(.216,.165,.248),green,18)
    oval(m,(0,.162,.09),(.171,.14,.149),'edda8d',16)
    oval(m,(0,.29,.099),(.234,.139,.196),lime,20)
    oval(m,(0,.268,.156),(.207,.093,.152),'b8c85b',18)
    m.cord([(x,.257+.017*(x/.146)**2,.307-.046*(x/.146)**2) for x in
            (-.146,-.107,-.073,0,.073,.107,.146)],.0055,'805036',7,Y)
    for s in (-1,1):
        x = s*.126
        oval(m,(x,.386,.151),(.095,.103,.102),green,16)
        oval(m,(x,.401,.207),(.078,.077,.067),'ebc968',16)
        oval(m,(x,.407,.24),(.065,.062,.044),INK,16)
        oval(m,(x-.019,.435,.278),(.016,.016,.011),CREAM)
        oval(m,(x*1.32,.289,.24),(.034,.018,.016),'dd995a')
        oval(m,(s*.052,.321,.279),(.009,.007,.008),'557032')
        oval(m,(s*.207,.113,-.087),(.113,.113,.182),lime,15)
        oval(m,(s*.214,.037,.017),(.103,.041,.176),green)
        m.cord([(s*.138,.212,.072),(s*.174,.115,.11),(s*.115,.032,.19)],.041,green,10,Z,True)
        for i in range(-1,2):
            toe = (s*(.122+i*.045),.021,.283-.026*abs(i))
            m.cord([(s*.115,.033,.19),toe],.013,lime,7,Y)
            oval(m,toe,(.021,.012,.022),'aec653',8)
            oval(m,(s*(.216+.026*i),.218,-.08+.051*i),(.018,.011,.02),green,8)
    save(m,'frog')


def ladybug():
    m = Model()
    oval(m,(0,.061,0),(.112,.047,.137),INK)
    oval(m,(0,.083,-.02),(.119,.093,.131),'bb4031',20)
    oval(m,(0,.08,.102),(.09,.064,.074),INK,14)
    m.cord([(0,.084+.093*cos(a),-.02+.13*sin(a)) for a in [-1.5,-1.2,-.9,-.6,-.3,0,.3,.6,.9]],
           .005,'652532',7,X)
    for s in (-1,1):
        oval(m,(s*.057,.119,.141),(.024,.018,.019),CREAM)
        oval(m,(s*.057,.123,.153),(.016,.015,.014),INK)
        oval(m,(s*.057-.004,.13,.164),(.0045,)*3,CREAM,8)
        m.cord([(s*.035,.096,.155),(s*.065,.143,.202)],.005,INK,6,Y)
        oval(m,(s*.065,.143,.202),(.009,)*3,INK,7)
        for j in range(-1,2):
            m.cord([(s*.075,.058,j*.067),(s*.124,.032,j*.094),(s*.132,.011,j*.105)],.009,INK,7,Y)
        for x,z in [(.054,-.101),(.086,-.025),(.044,.044)]:
            y = .083+.093*(1-(x/.119)**2-((z+.02)/.131)**2)**.5
            oval(m,(s*x,y-.007,z),(.024,.015,.024),INK,10)
    save(m,'ladybug')


if __name__ == '__main__':
    birdhouse()
    logs()
    frog()
    ladybug()
