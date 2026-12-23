"""Garden visitors and the little patches they forage in. Run with Python 3."""
from math import cos, sin, tau
from garden_kit import Model, OUT, X, Y, Z, O, add, mul
from market import oval

INK = "392733"
CREAM = "fff0c8"


def save(mesh, name):
    mesh.save("wildlife/" + name)


def plume(m, start, end, width, color, normal=Y, thickness=.21):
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

    m.sweep(rows, color, 10, ref=normal, deform=fold, soften=True)


def robin():
    m = Model()
    # A continuous bib blends out to a cream belly and olive mantle.
    def bib(p, a, i, tint):
        x, y, z = p
        z += (.285-y)*.47
        front = max(0, min(1, (.072-z-abs(x)*.32)*15))
        warmth = max(0, min(1, (y-.178+.009*sin(x*142))*12))
        chest = add(mul((1, .88, .68), 1-warmth), mul((1, .46, .16), warmth))
        return (x, y, z), add(mul(tint, 1-front), mul(chest, front*(.81+.19*sin(i*.24))))
    m.profile((0, .28, 0), [(.198*sin(t), .176*cos(t), .89+.13*sin(t))
              for t in ((i/18-.5)*3.07 for i in range(19))], "896348", 36, deform=bib)
    for j in range(-2, 3):
        plume(m, (0, .236, .115), (j*.039, .33-.007*abs(j), .469-.021*abs(j)), .038, "69463b")
    for side in (-1, 1):
        x = side*.067
        m.cord([(x,.149,.03), (x,.075,.048), (x,.017,-.004)], .009, "654336")
        for dx, z in ((-.031,-.067), (.031,-.067), (0,.047)):
            m.cord([(x,.017,-.004), (x+dx,.009,z)], .007, "734c3b", ref=Y)
        for j in range(4):
            plume(m, (x*.82,.336,-.158), (x*(1+j*.19),.294-j*.012,-.177+j*.008),
                  .013, "ec8a41", Z)
    save(m, "robin")
    m = Model()
    oval(m, O, (.141,.137,.142), "976e49", 28)
    oval(m, (0,-.025,-.045), (.136,.119,.128), "eb742d", 26)
    m.profile((0,.002,-.144), [(0,.034,.86), (.034,.026,1.1), (.093,.002,.78)], INK, 12, axis=(0,0,-1))
    for side in (-1, 1):
        for i, (r, color) in enumerate(((.032,"ffb955"), (.026,INK))):
            oval(m, ((.095+i*.009)*side,.036,-.113-i*.009), (r,r,r), color, 16)
        oval(m, (.116*side,.046,-.144), (.007,.007,.006), "fff9df")
        plume(m, (.062*side,.07,-.113), (.13*side,.051,-.045), .012, "dda362", Y)
    save(m, "robin_head")
    m = Model()
    for i in range(6):
        plume(m, (0,0,-.068), (.014,-.143+i*.028,.143+i*.024), .039,
              ("68403b","855345","9b6949")[i%3], X, .39)
    oval(m, (.009,-.015,.006), (.042,.091,.12), "936341", 16)
    for i in range(5):
        plume(m, (.042,.021,-.056+i*.028), (.049,-.059+i*.009,.011+i*.028),
              .019, "c4935b", X, .45)
    save(m, "robin_wing")


def visitors():
    for bee in (True, False):
        m = Model()
        if bee:
            m.profile(O, [(-.057,.023,.54),(-.036,.048,1),(-.009,.051,1.05),
                          (.023,.048,1),(.063,.032,.88),(.084,.006,.6)], "ffc042", 18, axis=Z)
            for z, r in ((-.004,.052),(.043,.043)):
                m.profile((0,0,z), [(-.011,r+.003,.88),(.012,r-.002,1)], "573336", 18, axis=Z)
        else:
            oval(m, O, (.018,.019,.091), "684036")
        r = .036 if bee else .024
        oval(m, (0,0,-.063), (r,r,r), "603638")
        for s in (-1,1):
            oval(m, (s*r*.65,.006,-.063-r*.61), (r*.42,)*3, INK)
            oval(m, (s*r*.77,.011,-.063-r*.93), (.0035,)*3, CREAM)
            m.cord([(s*.01,.013,-.061), (s*.024,.046,-.086), (s*.047,.063,-.095)], .003, INK, 5)
            oval(m, (s*.047,.063,-.095), (.005,)*3, "9d5228")
            for i in range(3):
                m.cord([(0,0,-.043+i*.026),(s*r,-r,-.04+i*.032),(s*r*1.43,-r*1.64,-.025+i*.032)], .003, INK, 5)
        save(m, "bee" if bee else "butterfly")
        m = Model()
        if bee:
            for z in (.039,.091):
                plume(m, O, (.113,0,z), .036, "cae2de", Y, .11)
                plume(m, O, (.098,.005,z*.92), .005, CREAM)
        else:
            for x,z,r in ((.103,.059,.071),(.137,-.082,.089)):
                # Closed upper and lower surfaces share a dark scalloped edge.
                def wing(p, angle, i, tint):
                    u, h, v = p
                    bright = max(0, min(1, (abs(cos(angle))-.42)*4)) if i<5 else 0
                    amber = (1,.48+.24*abs(cos(angle)),.15)
                    return (u,h*.087+u*.145,v), add(mul(tint,1-bright),mul(amber,bright))
                rows = [((x*i/6,0,z*i/6),r*f,1)
                        for i,f in enumerate((.07,.36,.63,.81,.85,.7,.13))]
                m.sweep(rows,"643539",20,ref=Y,deform=wing)
                for j in range(-1,2):
                    u, v = x*.84+j*z*.29, z*.84-j*x*.29
                    oval(m, (u,.145*u+.004,v), (.007,.003,.007), CREAM, 8)
        save(m, "bee_wing" if bee else "butterfly_wing")
    m = Model()
    oval(m, (0,.024,0), (.063,.038,.165), "949253")
    oval(m, (0,.065,-.13), (.049,.056,.052), "a4ae64")
    oval(m, (0,.103,.023), (.094,.116,.112), "b76939", 18)
    for s in (-1,1):
        m.cord([(s*.021,.089,-.14),(s*.032,.149,-.169)],.006,"aabd70")
        oval(m,(s*.032,.149,-.169),(.011,)*3,INK)
        spiral = []
        for i in range(40):
            a = i*.27
            r = .006+i*.00237
            spiral.append((s*.094*(1-(r/.116)**2)**.5,.103+r*sin(a),.023+r*cos(a)))
        m.cord(spiral,.008,"f2bf69",6)
    save(m, "snail")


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
        for j in range(5):
            a = j*tau/5
            oval(m, (x+.052*cos(a),h,z+.052*sin(a)),(.039,.026,.041),"fff2d7",7)
        oval(m,(x,h+.014,z),(.043,.033,.043),"efb733",8)
    save(m, "wood_sorrel")


if __name__ == "__main__":
    (OUT / "wildlife").mkdir(exist_ok=True)
    robin()
    visitors()
    woodland()
