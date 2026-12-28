"""The little patches that garden visitors forage in, and brush strokes that other models share.
Run with Python 3. The visitors themselves come from fauna.py."""
from math import cos, sin, tau
from garden_kit import Model, paint, OUT, X, Y, Z, O, add, mul, unit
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
    border()
    woodland()
