"""Build the painted beehive, honeycomb frames and seasonal preserve jars."""
from math import cos, sin, tau
from kit.core import O, X, Y, Z, add, mul, paint, unit
from kit.files import save
from kit.palette import BRASS, CREAM, DARK, HONEY, OAK, ROPE, TEAL
from kit.plants import flower, sprig
from kit.pottery import cloth_lid
from kit.relief import Relief
from kit.shapes import collar, small_oval as oval

m = Relief()
for x in [-.36,.36]:
    for z in [-.28,.28]:
        m.block(x,.145,.135,.41,z-.069,z+.069,OAK,closed=True)
        collar(m,(x,.083,z),.105,.079,TEAL,n=8)
for y,w,h,d,c in [(.316,1.09,.115,.47,TEAL),(.405,.90,.09,.38,DARK),
                   (.587,.96,.293,.405,'dc9237'),(.758,.99,.058,.425,OAK),
                   (.948,.96,.328,.405,'f6be56'),(1.122,1.04,.075,.45,CREAM)]:
    slat = len(m.points)
    m.block(0,y,w,h,-d,d,c,.023,closed=True)
    m.mark("board",slat,y*.77)
for x in [-.42,.42]:
    for y in [.49,.68,.84,1.05]:
        oval(m,(x,y,.409),(.019,.019,.012),BRASS,8)
for x in [-.28,.28]:
    m.block(x,.425,.31,.037,.37,.542,HONEY,closed=True)
    m.block(x,.461,.194,.05,.398,.413,'4b2a2a',.012,closed=True)
    flower(m,x,.934,.408,.116,CREAM)
    sprig(m,x+.068,.821,.408,.62,.066,.032,'56824b')
    sprig(m,x-.065,.82,.408,-.62,.056,.032,'68994d')
# A brass tap and a landing board for the jar.
m.block(0,.398,.371,.073,.41,.723,OAK,.021,closed=True)
collar(m,(0,.864,.427),.119,.072,TEAL,Z,12)
collar(m,(0,.864,.475),.086,.079,BRASS,Z,12)
m.cord([(0,.864,.48),(0,.864,.581),(0,.816,.624),(0,.765,.624)],.042,BRASS,10,X)
collar(m,(0,.775,.624),.054,.046,HONEY)
collar(m,(0,.933,.538),.025,.12,OAK)
collar(m,(0,.998,.538),.033,.185,TEAL,X)
# Overlapping courses of scalloped roof boards.
shingles = len(m.points)
low, top, w, d, u, v = 1.17, 1.5, .61, .55, .15, .13
corners = lambda y, a, b: [(-a, y, b), (a, y, b), (a, y, -b), (-a, y, -b)]
rows = [[m.point(p, paint('2e615a', k)) for p in corners(y, a, b)] for y, a, b, k in
        ((low-.035, w-.06, d-.06, .6), (low-.035, w-.012, d-.012, .7), (low, w-.012, d-.012, .8), (top, u-.012, v-.012, .9))]
for a, b in zip(rows, rows[1:]):
    m.strip(a, b)
m.cap(rows[0][::-1])
m.cap(rows[-1])
eaves, heads = corners(low+.004, w, d), corners(top+.004, u, v)
for i in range(4):
    k = (i+1) % 4
    m.tiles((eaves[i], eaves[k]), (heads[i], heads[k]), 5, 7, ('468775', '37766b', '4f937f', '40816e'), .012)
    # A rolled cap runs down each hip.
    m.cord([add(eaves[i], (0, .012, 0)), add(heads[i], (0, .016, 0))], .024, '5b9d87', 9)
m.mark("shingle",shingles)
m.block(0,1.5,.35,.05,-.15,.15,TEAL,.02,closed=True)
collar(m,(0,1.536,0),.113,.092,BRASS)
m.profile((0,1.58,0),[(0,.064,.7),(.049,.094,.9),(.093,.076,1.1),(.152,.018,1.12)],HONEY,12)
# A carved bee sits on the front slope.
m.plane((0,1.315,.402),X,unit((0,top-low,v-d)))
for s in [-1,1]:
    sprig(m,s*.09,.036,.016,.48*s,.083,.044,CREAM,.023)
    sprig(m,s*.077,-.021,.016,-.42*s,.05,.031,'ffcf91',.021)
    m.cord([m.pos(x,y,z) for x,y,z in ((0,.063,.036),(s*.02,.094,.041),(s*.046,.103,.036))],.006,DARK,5,Z)
for y,w,c in [(1.155,.032,HONEY),(1.182,.052,DARK),(1.209,.059,'ffbd29'),(1.236,.056,DARK),(1.263,.041,'ffbd29')]:
    sprig(m,0,y-1.21,.026,0,w,.021,c,.022)
m.plane()
save(m,'beehive')

m=Relief()
for s in [-1,1]:
    for x,y in [(.218,.599),(.295,.641),(.295,.557),(.372,.599)]:
        # Six-sided cells of wax, each with a drop of honey that bulges a little.
        cell = lambda r: [(s*x+r*cos(tau*(k+.5)/6),y+r*sin(tau*(k+.5)/6)) for k in range(6)]
        m.slab(cell(.0515),.402,.424,'f6d877',.006,closed=True)
        m.slab(cell(.04),.42,.4275,'c9801c',.003)
        m.slab(cell(.035),.424,.433,'f0a52c',.007)
        oval(m,(s*x-.011,y+.012,.4325),(.008,.006,.002),'ffe6a0',10)
save(m,'comb')
# Muted woven cloths, and honeys from pale gold to dark amber.
for name,color,deep,cloth,check in [('clover','f6bd45','c9761c','7f9a68','a9bd8c'),('sunflower','fbab2e','cf6a15','c9694a','e6a07c'),
                                    ('heather','cf7434','8c3a1c','8d6a86','b797ab'),('spice','b2572e','6d2716','6c8794','9db4b8')]:
    m=Relief()
    # Light gathers low in the honey. Above it stands the pale glass, thick at its foot and its lip.
    light, dark, glass = paint(color), paint(deep), paint('e6ecdc')
    rows = [(0,.09,0),(.006,.104,0),(.018,.115,.12),(.04,.121,.35),(.075,.123,.7),(.115,.122,1),(.15,.12,.8),(.163,.119,.62),
            (.167,.119,2),(.182,.116,2),(.198,.108,2),(.212,.096,2),(.222,.092,2),(.226,.097,2.4),(.236,.097,2.4),(.24,.09,2.2)]
    def honey(p,a,i,tint):
        k = rows[i][2]
        if k >= 2:
            return p, mul(glass,.86+.3*(k-2)+.1*max(0,cos(a-2.2))**6)
        tone = add(mul(dark,1-k),mul(light,k))
        # A tall highlight runs down the glass, and bubbles of light sit in the honey.
        shine = max(0,cos(a-2.2))**40*(1 if .03 < rows[i][0] < .155 else .2)
        return p, add(mul(tone,1-.6*shine),mul(paint('fff0c0'),.6*shine))
    m.profile(O,[(h,r,1) for h,r,_ in rows],color,48,deform=honey)
    for x,y in ((-.05,.05),(.062,.142),(-.066,.128),(.03,.036)):
        z = .117*(1-(x/.122)**2)**.5
        for f in (1,-1):
            oval(m,(x*f,y,z*f),(.0055,.0055,.004),'ffdf8a',8)
    cloth_lid(m,.24,.1,cloth,ROPE,check=check)
    for face in [1,-1]:
        # A paper label with a stitched rim.
        m.profile((0,.098,.114*face),[(0,.05,.7),(.008,.054,.95),(.012,.052,1.05),(.0125,.002,1.02)],CREAM,30,axis=(0,0,face))
        for k in range(12):
            a = k*tau/12
            oval(m,(.0455*cos(a),.098+.0455*sin(a),.1265*face),(.004,.0025,.0018),cloth,6)
        flower(m,0,.098,.124,.034,cloth)
        m.plane(O,(-1,0,0),Y)
    m.plain()
    save(m,'honey_'+name)
