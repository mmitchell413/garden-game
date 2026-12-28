"""Generate the regional garden landmarks and small working props."""
from math import sin, cos, tau, pi, sqrt, copysign
from random import Random

from cottage import Relief
from garden_kit import X, Y, Z, O, OUT, add, mul, paint
from boundaries import sprig
from market import oval
from wildlife import plume

OAK, BARK, BRASS, TEAL = "b87a45", "754635", "eeb553", "428379"


def save(m, name):
    m.save("landmarks/" + name, normal_overrides=m.normals)


def pumpkin():
    m = Relief()
    # Draw deep cool seams between the ten broad lobes. The grooves twist
    # as they converge on the two sunken ends of the fruit.
    def lobes(p, t, i, tint):
        x, y, z = p
        seam = (.5 + .5*cos(t*10 + .6*y))**3
        r = 1-.112*seam+.028*sin(3*t+.7*y)+.016*sin(5*t)
        return (x*r, y+.034*cos(t*5), z*r), mul(tint,1-.32*seam+.04*sin(3*t))
    m.profile(O, [(-.07,.53,.43),(.01,1.23,.54),(.21,1.59,.77),(.62,1.82,.92),
                  (1.18,1.89,1),(1.75,1.78,1.07),(2.17,1.47,1.11),(2.39,.99,1.13),
                  (2.42,.66,1.08),(2.29,.34,.8),(2.18,.13,.55)],"e47b2e",120,deform=lobes,soften=True)
    m.sweep([((x,y,.03),r,h) for x,y,r,h in [(0,2.16,.37,.56),(.01,2.37,.23,.85),
             (-.07,2.65,.14,1),(-.24,2.79,.128,.91),(-.26,2.86,.155,1.19)]],
            "839049",12,soften=True)
    m.cord([(.13+.31*cos(t),2.43+.16*sin(t),.07+t*.077)
            for t in (j*.24 for j in range(37))],.024,"91a242",7)
    for a in (.59,2.23,3.74,4.15,5.44):
        base = (1.39*cos(a),.08,1.39*sin(a))
        for k in range(-2,3):
            d = a+.32*k
            tip = add(base,mul((cos(d),.093,sin(d)),1.04-.16*abs(k)))
            plume(m,base,tip,.24,"789542",Y,.14)
            m.cord([base,add(mul(add(base,tip),.5),(0,.092,0)),tip],.013,"b7b554",6,Y)
    # Pleated fair ribbon and a small stamped sunflower.
    for s in (-1,1):
        m.slab([(s*.22-.092,.87),(s*.22,.95),(s*.22+.092,.87),
                (s*.1+.084,1.43),(s*.1-.084,1.43)],1.89,1.94,"b93933",.014,True)
    for i in range(16):
        a = tau*i/16
        oval(m,(.258*cos(a),1.5+.258*sin(a),1.928),(.088,.083,.068),"d94537",10)
    for r,z,c in ((.267,1.983,"a32e35"),(.23,2.018,"ffbc51"),(.176,2.035,"e88c38")):
        oval(m,(0,1.5,z),(r,r,.041),c,24)
    for i in range(7):
        a = i*tau/7
        oval(m,(.105*cos(a),1.5+.105*sin(a),2.069),(.042,.042,.022),"ffdd83")
    oval(m,(0,1.5,2.073),(.062,.062,.028),BARK)
    for s in (-.31,.31):
        # Clear of the lobes beside the seam it leans on, which swell to about 1.91.
        m.cord([(2.52,-.068,s),(2.05,1.27,s),(1.66,2.43,s)],.061,OAK,10,Z)
    for i in range(6):
        h = .28+i*.38
        x = 2.5-h*.351
        m.cord([(x,h,-.426),(x,h,.426)],.047,"cb8c55",10)
        for s in (-.31,.31):
            for j in (-1,1):
                m.cord([(x+.075*cos(a),h+j*.045,s+.085*sin(a)) for a in
                        (k*tau/12 for k in range(13))],.02,"ead29a",6,Y)
    save(m,"pumpkin")


def hollow():
    m = Relief()
    # Roll the bark over each broken rim, exposing bands of heartwood.
    rings = []
    profile = [(1.24,-2.73,"684334"),(1.24,2.73,"744534"),(1.26,2.86,"bc8251"),
               (1.31,2.91,"e4ac6c"),(1.36,2.92,"c08852"),(1.39,2.92,"e4ad6c"),
               (1.49,2.91,"cd9053"),(1.57,2.88,"744431"),(1.62,2.78,"8e5736"),
               (1.64,1.9,"865233"),(1.61,.2,"986443"),(1.62,-1.65,"815038"),
               (1.63,-2.76,"885031"),(1.53,-2.88,"75432e"),(1.45,-2.91,"da9957"),
               (1.31,-2.91,"edb66d"),(1.25,-2.85,"a96d40")]
    for i,(radius,z,c) in enumerate(profile):
        ring = []
        for j in range(112):
            a = -j*tau/112
            furrow = (.5+.5*cos(14*a+.31*z))**4 if radius>1.55 else 0
            r = radius+.038*sin(a*5+z*.36)-.078*furrow
            along = z+.105*sin(a*7+z*.35)+.066*cos(a*13)
            color = "85a34f" if 8<=i<=12 and sin(a)>.69+.11*sin(a*9+z*4) else c
            ring.append(m.point((r*cos(a),1.1+r*sin(a),along),paint(color,1-.31*furrow+.09*sin(5*a))))
        rings.append(ring)
    for i,ring in enumerate(rings):
        m.strip(rings[i-1],ring)
    rng = Random(55)
    for i in range(44):
        a = rng.uniform(.83,2.34)
        oval(m,(1.6*cos(a),1.1+1.6*sin(a),rng.uniform(-2.6,2.6)),
             (.284,.14,.37),rng.choice(("809841","98aa53","687e3a")),10)
    for x,y,z in ((1.75,.5,1.6),(1.9,.35,1),(-1.85,.45,-1.4)):
        m.cord([(x,0,z),(x+.056,y,z)],.055,"ffe1aa")
        m.profile((x+.056,y,z), [(-.06,.17,.64),(-.03,.26,.89),(.011,.257,1),
                  (.116,.165,1.1),(.134,.058,1.2)],"d88943",16)
    save(m,"log")


def bench():
    m = Relief()
    for side in (-1,1):
        for z,h in ((-.3,.56),(.41,1.31)):
            m.block(side, h/2, .156, h+.05,z-.08,z+.08,BARK,.034,closed=True)
    m.block(0,.398,2.22,.136,-.39,-.29,"915836",.022,closed=True)
    for i in range(2):
        y = .84+.29*i
        m.slab([(-1.195,y-.088),(-1.15,y-.127),(.09,y-.117),(1.16,y-.129),
                (1.202,y-.073),(1.195,y+.079),(1.139,y+.122),(-.31,y+.13),
                (-1.154,y+.112),(-1.205,y+.063)],.332,.467,("b97c49","cf935a")[i],.031,closed=True)
        for x in (-1,1):
            oval(m,(x,.84+.29*i,.328),(.031,.032,.015),BRASS)
    m.plane(O,X,(0,0,-1))
    for i in range(3):
        m.block(0,.285-i*.273,2.43-i*.02,.263,.46,.593,("ce9056",OAK,"cd8d51")[i],.036,closed=True)
        for x in (-1,1):
            oval(m,(x,.591,i*.273-.285),(.026,.01,.026),BARK)
    save(m,"bench")
    m = Relief()
    m.profile(O,[(0,.28,.63),(.1,.309,.85),(.58,.52,1),(.93,.56,1.04),
                 (1.14,.49,1),(1.37,.271,.89),(1.46,.288,1.06),(1.48,.36,1),
                 (1.572,.362,1.11),(1.59,.273,.77),(1.46,.23,.4)],"d07c56",32,soften=True)
    for y,r,c in ((.67,.547,"ffdb98"),(.77,.554,TEAL),(.88,.563,"f4cb84"),(1.49,.363,TEAL)):
        m.profile((0,y,0),[(-.021,r,.94),(0,r+.008,1),(.021,r,1.06)],c,32,caps=False)
    for s in (-1,1):
        m.cord([(s*x,y,0) for x,y in ((.255,1.36),(.49,1.4),(.626,1.27),(.59,1.14),(.466,1.07))],
               .052,"b86343",10,Z,True)
    rng = Random(37)
    for i in range(23):
        a = i*2.4
        x,z = cos(a),sin(a)
        h = rng.uniform(1.72,2.17)
        radius = rng.uniform(.095,.41)
        radius *= 1.37
        m.cord([(x*.094,1.42,z*.094),(x*radius*.54,1.52+(h-1.52)*.47,z*radius*.54),
                (x*radius,h,z*radius)],.01,"618062",6)
        reach = .43+.16*cos(3*a)
        plume(m,(x*.12,1.51,z*.12),(x*reach,1.67+.13*sin(4*a),z*reach),.069,"829961")
        # Carry a twisted flower spike up from the stalk. Alternating
        # calyx ridges and lighter tips all share one continuous skin.
        rows = []
        for j in range(5):
            for step,w,k in [(-.46,.031,.75),(.08,.051,1),(.47,.044,1.11)]:
                t = j+step
                r = radius+.029*t
                rows.append(((r*x,h+.051*t,r*z),w*(1-.092*t),k*(.81+.082*j)))
        rows.append(((x*(radius+.14),h+.257,z*(radius+.14)),.006,1.23))
        def bud(p,angle,index,c):
            center = rows[index][0]
            lobe = cos(3*angle+index*1.17+i)
            shape = 1+.159*lobe
            u,y,v = p
            return (center[0]+(u-center[0])*shape,y+.006*lobe,
                    center[2]+(v-center[2])*shape),mul(c,.95+.085*lobe)
        m.sweep(rows,"9b75b9",9,deform=bud)
    save(m,"lavender")
    m = Relief()
    # Turned oak legs with brass feet, and a brass glass in three draws with a stitched leather grip.
    for i in range(3):
        a = tau*i/3
        foot, top = (.46*cos(a),-.02,.46*sin(a)), (.05*cos(a),1.27,.05*sin(a))
        def on(t):
            return add(mul(foot,1-t),mul(top,t))
        leg = len(m.points)
        m.sweep([(on(t),r,k) for t,r,k in ((.05,.034,.8),(.12,.046,.95),(.3,.053,1),(.5,.05,1),(.56,.056,1.05),(.58,.066,1.1),(.6,.056,.9),(.62,.05,1),(.85,.047,1),(1,.04,.9))],"a5683c",16)
        m.mark("upright",leg,.3*i)
        m.sweep([(on(t),r,k) for t,r,k in ((0,.03,.7),(.01,.044,.95),(.05,.05,1.05),(.085,.048,1.1),(.09,.04,.9))],BRASS,18)
        m.sweep([(on(t),r,k) for t,r,k in ((.63,.055,.8),(.635,.062,1.05),(.665,.062,1.1),(.67,.055,.9))],BRASS,18)
        m.cord([on(.45),(0,.6,0)],.014,BRASS,9)
    oval(m,(0,.6,0),(.045,.03,.045),BRASS)
    m.profile((0,1.22,0),[(0,.07,.7),(.02,.112,.9),(.06,.12,1),(.1,.1,1.05),(.13,.06,.9),(.16,.055,1),(.2,.075,1.08),(.22,.05,1)],BRASS,26)
    axis = (0,.177,.984)
    def tube(rows, tint, n=32, **kw):
        m.profile((0,1.51,0),rows,tint,n,axis=axis,**kw)
    tube([(-.62,.05,.7),(-.6,.066,1),(-.57,.07,1.1),(-.54,.06,.9),(-.36,.062,1),(-.355,.075,.8),(-.345,.082,1.1),(-.31,.08,1.05),(-.3,.07,.9)],BRASS)
    tube([(-.31,.082,.8),(-.12,.088,1),(-.1,.09,1),(-.095,.11,.8),(-.085,.118,1.12),(-.05,.118,1.05),(-.04,.105,.9)],"dda45c")
    def hide(p,a,i,tint):
        return p, mul(tint,1+.06*sin(a*7+i*1.7)*sin(i*2.1)-(.22 if abs(cos(a/2-pi/4)) < .03 else 0))
    tube([(-.05,.112,.75),(-.03,.124,.95),(.08,.128,1),(.2,.134,1),(.32,.14,1.02),(.42,.146,1),(.44,.138,.8)],"8a4f35",40,deform=hide)
    tube([(.42,.15,.8),(.43,.16,1.1),(.46,.16,1.05),(.47,.15,.85),(.58,.158,1),(.59,.17,.8),(.6,.182,1.12),(.66,.182,1.06),(.675,.168,1.1),(.67,.15,.6),(.62,.145,.5)],BRASS)
    tube([(.628,.143,.9),(.634,.1,1.05),(.638,.05,1.2),(.64,.004,1.3)],"5f97aa",30,caps=False)
    # Pale stitches along the seam of the grip, and a glint on the lens.
    for k in range(12):
        h = -.01+k*.038
        r = .126+.02*(h/.44)
        at = add((0,1.51,0),mul(axis,h),(r+.001,0,0))
        oval(m,at,(.004,.005,.012),"f2d9a6",8)
    oval(m,add((0,1.51,0),mul(axis,.64),(-.05,.05,0)),(.034,.022,.012),"d9efe8",14)
    save(m,"spyglass")


def boat():
    m = Relief()
    # Continuous clinker strakes narrow towards both ends of the canoe.
    for side in (-1,1):
        for i,color in enumerate((BARK,"9f5035","c67b3d",TEAL,"e3a352")):
            for j in range(33):
                t = j/16-1
                width = .595*(1-.96*t*t)
                y = .134*i+.33*t*t
                ring = []
                for dx,dy,shade in ((0,0,.59),(.075,.023,.8),(.096,.129,1),(.082,.15,1.19),(0,.14,.91)):
                    x = side*(width*(.81+i*.06)+dx)
                    ring.append(m.point((x,y+dy,t*2.35),paint(color,shade)))
                if side<0:
                    ring.reverse()
                if j:
                    m.strip(last,ring)
                else:
                    m.cap(ring[::-1])
                last=ring
            m.cap(last)
        for j in range(-6,7):
            t = j/7
            oval(m,(side*(.595*(1-.96*t*t)*.99+.091),.49+.33*t*t,t*2.35),
                 (.016,.022,.022),BRASS,8)
    m.plane(O,X,(0,0,-1))
    outline = [(s*.546*(1-.955*(i/12)**2),s*i*.167) for s in (1,-1) for i in range(-12,13)]
    m.slab(outline,.016,.144,BARK,.021,True)
    for side in (-1,1):
        m.block(0,.9*side,1.12,.323,.463,.55,OAK,.041,closed=True)
        m.cord([(0,.18,1.92*side),(0,.43,2.25*side),(0,1.065,2.35*side)],.086,BARK,10)
    m.cord([(-.22,.59,-1.43),(.21,.707,1.55)],.037,"e5af68",12)
    plume(m,(.068,.669,.58),(.241,.724,1.72),.178,"d19246")
    oval(m,(-.22,.59,-1.43),(.105,.051,.054),BRASS)
    save(m,"canoe")

    m = Relief()
    m.plane(O,X,(0,0,-1))
    m.block(0,0,2.2,.397,-.062,.06,"ce985f",.045,closed=True)
    for s in (-1,1):
        for z in (-.091,.091):
            oval(m,(s*.934,.057,z),(.031,.014,.03),BARK,8)
    save(m,"deck")
    m = Relief()
    m.profile(O,[(-1.6,.119,.54),(1.19,.143,.89),(1.56,.133,1),(1.6,.108,1.25)],"926040",13)
    for j in range(4):
        m.profile((0,1.37+j*.04,0),[(-.026,.136,.86),(0,.157,1.11),(.023,.138,.85)],"e3be83",14,caps=False)
    save(m,"pile")


def seed_packet():
    """A paper packet, plump with seed and crimped at its top, with a painted poppy on both faces."""
    m = Relief()
    rows, cols = 16, 14
    rim = None
    for face in (1,-1):
        sheet = []
        for j in range(rows+1):
            t = j/rows
            row = []
            for k in range(cols+1):
                u = 2*k/cols-1
                full = max(0,1-u**4)**.6*max(0,1-(2*t-.86)**4 if t < .86 else 0)**.5
                crimp = .0022*sin(k*2.9) if t > .86 else 0
                x = .12*u*(1-.02*full)*face
                y = -.17+.34*t+(.006*(k % 2) if j == rows else 0)
                z = .004+.026*full+crimp
                tone = "fbeecb" if t < .84 else "f0cf96"
                if t < .16: tone = "5d9a86"
                if .16 <= t < .2 or .8 < t < .84: tone = "e9b56a"
                row.append(m.point((x,y,z*face),paint(tone,.86+.12*full+.05*sin(j*1.3+k)*sin(k*.9))))
            sheet.append(row)
        for low,high in zip(sheet,sheet[1:]):
            for k in range(cols):
                m.faces.extend([(low[k],low[k+1],high[k+1]),(high[k+1],high[k],low[k])])
        edge = [r[0] for r in sheet]+sheet[-1][1:]+[r[-1] for r in sheet[-2::-1]]+sheet[0][-2:0:-1]
        if rim:
            # The back's outline runs the other way round, so match points by place.
            near = {i: min(rim,key=lambda q: sum((a-b)**2 for a,b in zip(m.points[i][:2],m.points[q][:2]))) for i in edge}
            for i in range(len(edge)):
                a, c = edge[i-1], edge[i]
                m.faces.extend([(a,c,near[c]),(near[c],near[a],a)])
        rim = edge
        m.plane((0,0,0),(face,0,0),Y)
        for i in range(5):
            a = i*tau/5+.3
            sprig(m,.034*cos(a),.02+.034*sin(a),.029,a,.034,.028,("dd6547","e8795a")[i%2],.007)
        oval(m,m.pos(0,.02,.037),(.013,.013,.007),"4a3b3f",14)
        for i in range(8):
            a = i*tau/8
            oval(m,m.pos(.019*cos(a),.02+.019*sin(a),.037),(.0035,.0035,.003),"ffd873",8)
        m.cord([m.pos(*p) for p in ((.0,-.015,.0305),(.006,-.05,.032),(.0,-.088,.029))],.0035,"6f9a4e",8,Z)
        for s in (-1,1):
            sprig(m,s*.024,-.058,.029,.7 if s > 0 else 2.4,.024,.009,"83ab57",.005)
    m.plane()
    m.plain()
    save(m,"packet")


if __name__ == "__main__":
    (OUT/"landmarks").mkdir(exist_ok=True)
    pumpkin()
    hollow()
    bench()
    boat()
    seed_packet()
