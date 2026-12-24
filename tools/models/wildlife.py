"""Garden visitors and the little patches they forage in. Run with Python 3."""
from math import cos, sin, tau
from garden_kit import Model, MARKINGS, paint, OUT, X, Y, Z, O, add, mul, unit
from market import oval as small_oval

INK = "392733"
CREAM = "fff0c8"


def oval(m, at, radii, color, n=12):
    # More latitude rings on cheeks, eyes and shells. Tiny toes stay inexpensive.
    if n < 14:
        return small_oval(m, at, radii, color, n)
    x,y,z = at
    a,b,c = radii
    def round_profile(p, angle, i, tint):
        return (p[0],p[1],z+(p[2]-z)*c/a),tint
    m.profile(at,[(b*sin(t),a*cos(t),.96+.12*sin(t))
                  for t in ((j/12-.5)*3.06 for j in range(13))],color,n,deform=round_profile)


def save(mesh, name):
    mesh.save("wildlife/" + name)


def plume(m, start, end, width, color, normal=Y, thickness=.21, distant=False):
    """Arched stroke, with a blunt root and a tapered tip."""
    rows = []
    for i, scale in enumerate((.18, .82, 1, .86, .54, .13)):
        t = i / 5
        p = add(mul(start, 1-t), mul(end, t), mul(normal, sin(t*3.14)*width*.27))
        rows.append((p, scale*width, .73+.36*t))

    def fold(p, a, i, tint):
        center = rows[i][0]
        h = sum((v-c)*n for v, c, n in zip(p, center, normal))
        return add(p, mul(normal, h*(thickness-1))), mul(tint, 1+.09*cos(a))

    m.sweep(rows, color, 5 if distant else 10, ref=normal, deform=fold, soften=not distant)


def robin(name="robin", back="896348", throat=None, tips="69463b", bill_color="59352b", face="", form=""):
    bib_color = paint(throat) if throat else (.86,.48,.23)
    cheek_color = paint(throat,1.13) if throat else (1,.57,.24)
    dark = "302a34"
    def head_color(y,z):
        if face == "mask" and z < -.065 and -.09 < y < .066:
            return dark
        if face in ("stripe","wax","eater","jay") and abs(y-.032+.07*z)<.027:
            return dark
        if face=="stripe":
            if .047<y<.086:
                return "fffbea"
            if y>.016:
                return dark
            return CREAM if y>-.048 else throat
        if face in ("tit","jay"):
            if face == "jay" and y>.05:
                return back
            return dark if y>.02 or (y<-.04 and z<-.07) else "fff6de"
        if face in ("hood","star"):
            return dark if face=="hood" else "463852"
        if face == "snow":
            return "fffdf1"
        if face == "dip":
            return "594039" if y>-.048 else CREAM
        if face == "brow" and abs(y-.064+.1*z)<.018:
            return CREAM
        if face == "king":
            return back if y>.031 else (CREAM if z>0 or y<-.06 else throat)
        if face == "eater":
            return "f8cd34" if y<0 else back
        if face == "redstart":
            return dark if y<.05 else (CREAM if z<-.058 else back)
        if face == "budgie":
            return "495285" if -.062<y<-.022 and z<-.05 else "ffdf47"
        if face == "lark":
            return dark if abs(y-.025)<.018 or y<-.08 else throat
        if face == "moustache" and z<-.09 and y<0:
            return dark
        if face == "red" and (y>.06 or z<-.07):
            return throat
        if face == "cap" and y>.045 and z<.02:
            return dark
        if face == "wax":
            return back
        return None

    m = Model()
    # A continuous bib blends out to a cream belly and olive mantle.
    def bib(p, a, i, tint):
        x, y, z = p
        z += (.285-y)*.38
        front = max(0, min(1, (.076-z-abs(x)*.42+.007*cos(a*9+y*19))*10))
        warmth = max(0, min(1, (y-.178+.009*sin(x*142))*12))
        chest = add(mul((1, .88, .68), 1-warmth), mul(bib_color, warmth))
        if face=="stripe":
            chest = bib_color
            front = min(1,front*1.65)
        if face=="tit" and abs(x)<.031 and back=="838a42":
            chest = paint(dark)
        if face=="hood" and y>.326:
            chest = paint(dark)
        if face=="jay" and .315<y<.357:
            chest = paint(dark)
        if face=="star" and (i+round(a*6))%5==0:
            tint = chest = paint(CREAM)
        if form and throat in ("ed4539","f84a32","4c93df","356bc3","ff9426","84c74e","436963"):
            chest = bib_color
        return (x, y, z), add(mul(tint, 1-front), mul(chest, front*(.81+.19*sin(i*.24))))
    m.profile((0, .28, 0), [(.198*sin(t), .176*cos(t), .89+.13*sin(t))
              for t in ((i/18-.5)*3.07 for i in range(19))], back, 36, deform=bib)
    m.mark("plumage")
    for j in range(-2, 3):
        length = {"wren":.355,"short":.29,"spear":.31,"long":.666,"hook":.59,"crest":.535}.get(form,.469)
        end = (j*.039,.33+.146*(form=="wren")-.007*abs(j),length-.021*abs(j))
        plume(m,(0,.236,.115),end,.038,tips)
        if face == "wax":
            plume(m,add(end,(0,.008,-.063)),add(end,(0,.005,.014)),.022,"ffdb39")
    for side in (-1, 1):
        x = side*.067
        m.cord([(x,.149,.03), (x,.075,.048), (x,.017,-.004)], .009, "654336")
        for dx, z in ((-.031,-.067), (.031,-.067), (0,.047)):
            m.cord([(x,.017,-.004), (x+dx,.009,z)], .007, "734c3b", ref=Y)
    save(m, name)
    m = Model()
    # A single continuous crown and cheek, with the bib fading into the mantle.
    def cheek(p,a,i,tint):
        x,y,z = p
        blush = max(0,min(1,(-z*.79-y*.82+.014)*9))
        pigment = head_color(y,z)
        if pigment:
            tint, blush = paint(pigment,.93+.07*cos(a)), 0
        shade = .88+.12*cos(a)
        ruff = max(0,-y/.139)**2
        return (x*(1+.23*ruff),y-.018*ruff,z*1.06-.009+.057*ruff),add(mul(tint,1-blush),mul(cheek_color,shade*blush))
    m.profile(O,[(.139*sin(t),.146*cos(t),.91+.15*sin(t))
                 for t in ((j/16-.5)*3.08 for j in range(17))],back if form else "896442",40,deform=cheek)
    m.mark("robin_head")
    if form == "crest":
        for j in (-1,0,1):
            plume(m,(j*.024,.105,0),(j*.053,.22-.037*abs(j),.114),.033,
                  dark if face=="hood" else back, Z, .52)
    if form=="horns":
        for sign in (-1,1):
            plume(m,(sign*.076,.082,0),(sign*.131,.155,.02),.019,dark,Z,.4)
    if form=="fan":
        for j in range(6):
            tip = (0,.234-.022*j,.028+.035*j)
            plume(m,(0,.09,0),tip,.024,back,X,.5)
            plume(m,tip,add(tip,(0,.022,.02)),.018,dark,X,.5)
    def bill(p,a,i,tint):
        x,y,z = p
        thick = 1.34 if form in ("finch","hook") or face=="mask" else 1
        bend = .046 if form=="hook" else (.028 if form=="fan" else .008)
        length = 1.9 if form in ("spear","fan") else (.85 if form=="finch" else 1)
        return (x*thick,y*.69*thick-bend*((z+.144)/.093)**2,(z+.144)*length-.144),mul(tint,1.18 if y>.003 else .81)
    m.profile((0,.002,-.144), [(0,.038,.86),(.032,.031,1.1),(.079,.01,.91),(.093,.003,.78)],
              bill_color,16,axis=(0,0,-1),deform=bill,soften=True)
    save(m, name+"_head")
    m = Model()
    for i in range(6):
        plume(m, (0,0,-.068), (.014,-.143+i*.028,.143+i*.024), .039,
              (tips,back,tips)[i%3] if form else ("68403b","855345","9b6949")[i%3], X, .39)
    # A single tapered mantle, with scalloped coverts painted across the fold.
    def mantle(p,a,i,tint):
        x,y,z = p
        taper = 1-.27*z/.17
        row = y-.31*z+.009*cos(119*z+4*y)
        light = max(0,1-abs(row+.037)/.029)
        bar = .5+.5*cos(130*row+.7*sin(117*z))
        if face in ("jay","moustache","budgie") and z>.02:
            tint = paint(dark if i%2 else ("679fdc" if face!="budgie" else "dfe853"))
        if form=="fan" or face=="snow":
            tint = paint(dark if i%2 else CREAM)
        if face in ("cap","hood","jay","tit") and abs(row+.024)<.015:
            tint = paint(CREAM)
        if face=="wax" and z>.112 and y<0:
            tint = paint("de352b")
        bevel = bar*max(0,1-abs(row+.024)/.069)
        return (x*(.42+.042*bevel)+.009,y*taper-.01+.21*z,z),mul(tint,.89+.23*light+.11*bevel+.09*cos(a))
    m.profile(O,[(-.119,.007,.87),(-.093,.056,.95),(-.043,.086,1),(-.009,.091,1),(.024,.091,1.04),(.055,.087,1.03),
                 (.086,.077,1),(.132,.056,.98),(.182,.024,.93),(.21,.005,.9)],
              (tips if face=="cap" or throat=="f84a32" else back) if form else "8b6143",28,axis=Z,deform=mantle,soften=True)
    save(m, name+"_wing")


def butterfly_wing(m, base, accent, span, pattern):
    """One hinged pair. The forewing rides just above the rounder hindwing."""
    for fore in (False, True):
        # Width and sweep are independent so the leading edge can point forward.
        widths = (.08,.31,.56,.78,.94,1,.97,.86,.66,.42,.19,.045) if fore else (
                  .09,.33,.59,.81,.95,1,.98,.89,.74,.55,.31,.06)
        for i,width in enumerate(widths):
            t = (0,.1,.21,.33,.46,.58,.69,.79,.88,.95,.987,1)[i]
            row = []
            reach = .184*span if fore else .139
            center = -.017-.108*t**1.32 if fore else .012+.088*t-.022*t*t
            for j in range(20):
                angle = tau*j/20
                s = sin(angle)
                # Keep the terminal ring planar and the hinge inside the thorax.
                scallop = (.002 if fore else .004)*cos(10*s*width+pattern)*t**3*width
                x = .007+reach*t+(scallop if i<len(widths)-1 else 0)
                z = center+width*s*(.085 if fore else .072)
                y = (.012*min(1,t*4) if fore else 0)+.019*t+.009*sin(t*3.14)*(1-s*s)
                y += (.0029 if fore else .0024)*cos(angle)*width**.5
                blush = (1-t)**2 if pattern != 3 else 1-t
                color = add(mul(paint(accent),blush),mul(paint(base),1-blush))
                if pattern==3:
                    color = paint(base if fore and t>.55 else accent)
                if pattern==5 and not fore and t<.72:
                    color = paint("664339")
                if pattern==6 and fore and t>.85:
                    color = paint("514c4c")
                idx = m.point((x,y,z),mul(color,1 if fore else .91))
                # Pack span inside region 10. Sign distinguishes the two lobes.
                m.regions[idx] = (MARKINGS["wing_dots"]+.8*(t-.5),
                                  (1 if fore else -1)*(4*(pattern+1)+s))
                row.append(idx)
            if i:
                m.strip(last,row)
            else:
                m.cap(row[::-1])
            last = row
        m.cap(last)


def visitors():
    for bee in (True, False):
        m = Model()
        if bee:
            m.profile(O, [(-.057,.023,.54),(-.036,.048,1),(-.009,.051,1.05),
                          (.023,.048,1),(.063,.032,.88),(.084,.006,.6)], "efb64e", 22, axis=Z, soften=True)
            m.mark("bee_stripes")
        else:
            oval(m, O, (.018,.019,.091), "684036")
            m.mark("fuzz")
        r = .036 if bee else .024
        start = len(m.points)
        oval(m, (0,0,-.063), (r,r,r), "603638",20)
        m.mark("insect_head",start,r)
        for s in (-1,1):
            m.sweep([((s*x,y,z),width,k) for x,y,z,width,k in [
                (.01,.013,-.061,.0034,.8),(.019,.04,-.079,.0026,.89),
                (.032,.056,-.09,.0023,1),(.044,.062,-.094,.0046,1.4),
                (.051,.063,-.096,.0017,1.6)]], INK, 7, soften=True)
            for i in range(3):
                m.cord([(0,0,-.043+i*.026),(s*r,-r,-.04+i*.032),(s*r*1.43,-r*1.64,-.025+i*.032)], .003, INK, 5)
        save(m, "bee" if bee else "butterfly")
        m = Model()
        if bee:
            for z in (.039,.091):
                plume(m, O, (.113,0,z), .036, "cae2de", Y, .11)
                plume(m, O, (.098,.005,z*.92), .005, CREAM)
        else:
            butterfly_wing(m, "f29239", "ffdc72", 1, 0)
        save(m, "bee_wing" if bee else "butterfly_wing")
    m = Model()
    # A raised neck flowing into a broad foot and pointed tail.
    def foot(p,a,i,tint):
        x,y,z = p
        neck = min(1,max(0,(-z-.051)/.077))
        return (x,.035+.026*neck+(y-.035)*(.53+.58*neck),z),mul(tint,.89+.16*sin(a)+.1*neck)
    m.profile((0,.035,0),[(-.188,.005,1),(-.175,.032,1),(-.144,.05,1),
              (-.11,.049,1),(-.066,.058,.95),(.03,.067,.9),(.103,.051,.94),
              (.158,.026,.94),(.189,.004,1)],"a1ab5e",24,axis=Z,deform=foot,soften=True)
    start = len(m.points)
    oval(m, (0,.103,.023), (.094,.116,.112), "b76939", 32)
    m.mark("whorl",start)
    for s in (-1,1):
        start = len(m.points)
        m.sweep([((s*x,y,z),r,1) for x,y,z,r in [
            (.021,.089,-.14,.009),(.029,.135,-.162,.005),(.032,.146,-.168,.014),
            (.033,.156,-.173,.012),(.034,.163,-.176,.003)]],"aabd70",12,soften=True)
        m.mark("eye_stalk",start)
    save(m, "snail")


def blossom(m,center,radius,tint,count):
    """Individual spoon-shaped petals overlap a shallow pollen disc."""
    for j in range(count):
        a = j*tau/count
        direction = (cos(a),0,sin(a))
        rows = []
        for t,w,shade in [(.12,.08,.56),(.44,.26,.79),(.75,.345,1),(.92,.282,1.08),(1,.083,1.06)]:
            lift = .3*t*t+.14*t*sin(j*4.6)+t*(.33*cos(a+center[1]*28)+.09*sin(3*a))
            p = add(center,mul(direction,t*radius),mul(Y,radius*lift))
            rows.append((p,w*radius,shade))
        def cup(p,angle,i,c):
            x,y,z = p
            v = y-rows[i][0][1]
            return (x,y-.83*v+.135*radius*sin(angle)**2*rows[i][1]/(.36*radius),z),mul(c,.91+.085*sin(angle)**2)
        m.sweep(rows,tint,8,Y,deform=cup)
    m.profile(center,[(h*radius,r*radius,k) for h,r,k in [
        (-.04,.22,.69),(.06,.31,.91),(.145,.25,1.04),(.183,.12,1.08)]],"f3b42f",10)


def border():
    """Slender flower spikes with folded lips and pointed lower leaves."""
    m = Model()
    for j,(x,z,height) in enumerate(((0,0,1.34),(-.19,.13,.94),(.17,-.11,1.09))):
        def stem(t):
            return (x*t+.052*sin(4*t+j)*t,height*t,z*t+.058*sin(j+5*t)*t)
        m.sweep([(stem(i/6),.019-.012*i/6,.72+.053*i) for i in range(7)],"60762f",6)
        for i in range(7):
            a = 2.4*i+j
            p = stem(.06+i*.052)
            reach = .27-.023*i
            plume(m,p,add(p,(cos(a)*reach,.13+.018*i,sin(a)*reach)),
                  .063-.004*i,"829a43" if i%2 else "637f37",thickness=.15,distant=True)
        for i in range(15):
            t = i/14
            a = 2.4*i+j
            root = stem(.48+.52*t)
            size = .084*(1-.59*t*t)
            # Each corolla flares, then folds back around a shaded throat.
            rows = []
            for d,r,k in [(0,.19,.54),(.5,.42,.83),(.81,.46,1),(1.04,.61,1.26),(1.05,.48,1.09),(.64,.26,.35)]:
                rows.append((add(root,mul((cos(a),.41+.83*t,sin(a)),d*size)),size*r,k))
            def bell(p,angle,k,c):
                lip = size*(.093*cos(3*angle)-.17*cos(angle)) if k in (3,4) else 0
                return add(p,mul((cos(a),.3,sin(a)),lip)),mul(c,1+.092*cos(3*angle))
            # The tube doubles back inside the flower. Keep its frame facing
            # outward through the turn, so the lip rolls over without twisting.
            axis = unit((cos(a),.41+.83*t,sin(a)))
            m.sweep(rows,("925595","b37fbb","795791")[j],12,Y,deform=bell,fixed=axis)
    save(m,"border_spikes")
    m = Model()
    blossom(m,O,1,"ffffff",6)
    save(m,"blossom")


def woodland():
    # Cluster the detail to leave clean stretches between roots.
    m = Model()
    for x, z, r in ((0,0,.34),(.19,.14,.22),(-.22,-.04,.18),(-.13,.2,.14)):
        oval(m,(x,.012,z),(r,.096,r*.83),"697c37",11)
        for i in range(5):
            a = i*tau/5 + x*12
            oval(m,(x+.59*r*cos(a),.08,z+.49*r*sin(a)),(.067,.043,.06),"8b9a43",7)
    for x,z,h in ((-.076,.12,.31),(.047,.075,.24),(.15,.16,.185)):
        m.cord([(x,.056,z),(x+.013,h,z)],.023,"f8dea8",7)
        m.profile((x+.013,h,z), [(-.021,.047,.71),(-.01,.086,.87),(.007,.083,1),
                  (.049,.058,1.08),(.062,.017,1.2)],"c17739",14)
    save(m, "moss")
    m = Model()
    m.sweep([((-.38,.038,.06),.013,.85), ((-.2,.046,.08),.028,1.0),
             ((.02,.043,-.02),.033,.92), ((.31,.045,.013),.041,.83)], "865035", 9, ref=Y)
    m.cord([(-.08,.05,.025),(-.18,.068,-.06),(-.235,.12,-.136)],.018,"794a30",7,Y)
    for j, tint in enumerate(("b45e2e","d8993b","a89c43")):
        a = j*2.32
        start = (.06*j,.071,.04)
        end = add(start, (.22*cos(a),.05,.22*sin(a)))
        plume(m,start,end,.076,tint)
        m.cord([start,add(mul(start,.5),mul(end,.5),(0,.038,0)),end],.004,"e9b95c",5,Y)
    save(m, "twig")
    m = Model()
    for i in range(3):
        x, z = .1*cos(i*2.1), .1*sin(i*2.1)
        h = .26 + i*.054
        m.cord([(0,0,0),(x*.7,h*.5,z*.72),(x,h,z)],.009,"638538",6)
        plume(m, (x*.5,h*.37,z*.5), (x*2,h*.62,z*2),.042,"86a23e")
        blossom(m,(x,h,z),.094,"fff2d7",7)
    save(m, "wood_sorrel")


if __name__ == "__main__":
    (OUT / "wildlife").mkdir(exist_ok=True)
    robin()
    visitors()
    border()
    woodland()
