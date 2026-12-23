"""Generate distant terrain and landmarks with Python 3.10+, no dependencies."""
from math import sin, cos, pi, tau
from random import Random

from cottage import Relief
from garden_kit import OUT, X, Y, Z, O, add, mul, paint
from market import oval

CREAM, ROOF, DARK = "ffe4b4", "b55237", "483234"
TIN, COPPER = "58717a", "ce8845"


def save(m, name, uv=None):
    m.save("backdrop/"+name, normal_overrides=m.normals, uv=uv)


def thicket(m, foot, size, tint, clustered=False):
    # Keep the silhouette irregular even when a crown is only a few pixels tall.
    seed = foot[0]*1.47+foot[2]*.53
    height = size*(.97+.31*sin(seed))
    tree = clustered and cos(seed*2.71) > .51
    if tree:
        trunk = height*(.96+.24*cos(seed))
        top = add(foot,(.14*size*sin(seed),trunk,0))
        m.cord([add(foot,(0,-size*.52,0)),top],size*.104,"614832",5,Z)
        foot = top
        height *= .79
    def crown(center, r, h, sides):
        def scallop(p,a,i,color):
            x,y,z = (v-c for v,c in zip(p,center))
            phase = seed+3*a+.37*i
            swell = 1+.134*sin(phase)+.084*cos(5*a-seed)
            lean = .16*y*sin(seed*3)
            return add(center,(x*swell+lean,y+h*(.135*cos(phase)+.071*sin(a*5-seed)),z*swell)),mul(color,.93+.09*sin(phase))
        m.profile(center,[(-h*(.44 if tree else 1),r*.48,.46),(.24*h,r,.72),(.71*h,r*.81,.97),
                          (h,r*(.29+.092*sin(seed)),1.14)],tint,sides,deform=scallop)
    crown(foot,size,height,8)
    if clustered:
        # Place smaller lobes across the hill rather than behind the main crown.
        angle = .46*sin(seed)
        x,z = -foot[2],foot[0]
        norm = (x*x+z*z)**.5
        for sign in (-1,1):
            spread = sign*size*(.67+.18*cos(seed+sign))
            center = add(foot,(spread*(x-angle*z)/norm,.06*height,spread*(z+angle*x)/norm))
            crown(center,size*(.51+.11*sign),height*(.72+.21*sin(seed+sign)),5)


def spire(m, foot, h, tint):
    def lean(p,a,i,color):
        t = (p[1]-foot[1])/h
        phase = foot[0]+foot[2]*.78
        bend = h*(.072*t*t*sin(phase)+.012*sin(7*t+phase))
        ripple = 1+.15*cos(3*a+i+phase)
        x,y,z = (v-c for v,c in zip(p,foot))
        return add(foot,(x*ripple+bend,y,z*ripple+.43*bend)),mul(color,.94+.092*cos(a*3+i))
    m.profile(foot, [(h*y,h*r,s) for y,r,s in [
        (-.2,.064,.55),(.16,.127,.78),(.39,.101,.84),(.46,.113,.91),
        (.63,.076,.89),(.69,.082,.97),(.88,.038,1),(.986,.008,1.12)]],
        tint,7,deform=lean)


def hills(prairie):
    m = Relief()
    rng = Random(564)
    uv = []
    # Two overlapping belts of rolling land outside the playable square.
    for layer in range(2):
        radius = (118,207)[layer]
        def crest(a):
            wave = .155*sin(a*5+layer*3)+.088*cos(9*a+layer)+.052*sin(17*a+layer)+.017*cos(31*a)
            return ((8,16)[layer] if prairie else (21.5,43)[layer])*(1+wave)

        for row,(distance,rise,shade) in enumerate(((1.33,-.15,.6),(1.07,.92,.87),
                (1,1,1.08),(.955,.97,1),(.88,.76,.88),(.8,.32,.75),(.775,-.48,.62))):
            ring = []
            for i in range(256):
                a = i*tau/256
                r = radius*distance
                y = rise*crest(a)-1.5
                tint = "7087a7" if layer else "b8af60" if prairie else "91944d"
                stroke = .056*sin(23*a+row*.4)+.035*cos(37*a+row*.9)
                uv.append((1,layer))
                ring.append(m.point((r*sin(a),y,-r*cos(a)),paint(tint,shade+stroke)))
            if row:
                m.strip(ring,last)
            last = ring
        if layer:
            # Sparse copses on the far watershed. Use an independent stream
            # so they never move the orchards or the village below.
            ridge = Random(422)
            for i in range(39):
                center = (i+ridge.random())*tau/39
                for j in range(-2,3):
                    a = center+j*.015+ridge.uniform(-.004,.004)
                    d = ridge.uniform(.936,.988)
                    slope = .97+(d-.955)*(2.8 if d < .955 else 2/3)
                    foot = (radius*d*sin(a),crest(a)*slope-1.88,-radius*d*cos(a))
                    size = ridge.uniform(2.1,4.2)*(1-.16*abs(j))
                    if j == 0 and i%3 == 0:
                        spire(m,foot,size*2.3,"526580")
                    else:
                        thicket(m,foot,size,"617592")
            uv.extend([(.25,1)]*(len(m.points)-len(uv)))
            continue
        for i in range(38):
            angle = rng.uniform(0,tau)
            for j in range(rng.randint(3,7)):
                a = angle + rng.uniform(-.084,.084)
                d = rng.uniform(.927,.981)
                r = radius*d
                slope = .97 + (d-.955)*(2.8 if d < .955 else 2/3)
                foot = (sin(a)*r,crest(a)*slope-1.65,-cos(a)*r)
                if j==0 or j==1 and not prairie:
                    spire(m,foot,rng.uniform(4,9.1),"385848")
                else:
                    size = rng.uniform(1.25,2.85)
                    thicket(m,foot,size,"586f40" if j%2 else "748348", clustered=True)
        if not prairie:
            # Clumps follow the descending field boundaries, breaking up the skyline.
            for i in range(61):
                angle = rng.uniform(0,tau)
                for j in range(8):
                    a = angle + j*.009 + rng.uniform(-.018,.018)
                    d = rng.uniform(.895,.93) + j*.007
                    r = radius*d
                    slope = .97 + (d-.955)*(2.8 if d < .955 else 2/3)
                    y = crest(a)*slope-1.99
                    foot = (r*sin(a),y,-r*cos(a))
                    if j==1 and i%3==0:
                        spire(m,foot,rng.uniform(4,7),"455637")
                    else:
                        thicket(m,foot,rng.uniform(.86,2.24),rng.choice(("627136","87923e","7d822d")), clustered=j%2==0)
        # Broken hedges wind down the nearer slope. Keep the hamlet and
        # skyline clear by anchoring each group between the lower two rings.
        grove = Random(137)
        for i in range(33 if prairie else 55):
            angle = (i+grove.uniform(-.35,.35))*tau/(33 if prairie else 55)
            depth = grove.uniform(.832,.885)
            tilt = grove.uniform(-.025,.025)
            for j in range(-2,3):
                a = angle + j*.018 + grove.uniform(-.006,.006)
                d = depth + tilt*j*.5 + grove.uniform(-.006,.006)
                slope = .76 + (d-.88)*(5.5 if d < .88 else 2.8)
                foot = (radius*d*sin(a),crest(a)*slope-2.08,-radius*d*cos(a))
                if j == 1 and i%4 == 0:
                    spire(m,foot,grove.uniform(4.5,7.6),"344f38")
                else:
                    size = grove.uniform(1.19,2.04)*(1.29-.18*abs(j))
                    thicket(m,foot,size,grove.choice(("445f37","677f38","848739")),clustered=j==0)
        uv.extend([(.25,0)]*(len(m.points)-len(uv)))
        if not prairie:
            # Sunlit hill hamlet, with a belfry rising out of the tiled roofs.
            for i,(a,w,h) in enumerate(((.335,4.4,3),(.371,5,4),(.412,3.2,9),(.446,4.4,4),(.48,4,3))):
                x,z = sin(a)*radius,-cos(a)*radius
                base = crest(a)-2.25
                m.plane((x,base,z))
                m.block(0,h/2-1,w,h+2,-2.2,2.2,"e4b477",.12,closed=True)
                if i==2:
                    m.block(0,h-5.4,.64,1.23,2.19,2.3,DARK)
                    m.block(0,h-3.25,3.65,.36,-2.45,2.45,"a46745",closed=True)
                    for u in (-.61,.61):
                        m.block(u,h-1.65,.72,1.68,2.18,2.31,DARK,.28)
                    m.profile((x,base+h,z),[(0,3.19,.75),(.26,2.98,1),(5.6,.14,1.2)],ROOF,4,
                              ref=(.707,0,.707))
                else:
                    m.slab([(-w*.6,h-.2),(0,h+1.67),(w*.6,h-.2)][::-1],-2.7,2.7,ROOF,closed=True)
                    m.block(0,h-1.7,.96,1.36,2.2,2.3,DARK)
            # A smaller group on a terrace below the eastern skyline.
            for a,w,h in [(1.452,3.7,2.6),(1.482,3.2,3.2),(1.503,2.26,6.2),(1.535,4.1,2.85)]:
                r = radius*(.877 if h>3 else .862)
                base = crest(a)*(.76+5.5*(r/radius-.88))-2.46
                x,z = sin(a)*r,-cos(a)*r
                m.plane((x,base,z),(cos(a),0,sin(a)),Y)
                m.block(0,h/2-2.5,w,h+5,-1.8,1.8,"bf9c79",.1,closed=True)
                m.block(0,h-.17,w+.18,.21,-1.94,1.94,"985239",closed=True)
                if h>6:
                    m.block(0,h-1.42,.58,1.16,1.79,1.92,DARK,.18)
                    m.block(0,h-2.51,w+.18,.24,-1.92,1.92,"ad714f",closed=True)
                    m.profile((x,base+h,z),[(0,2.6,.73),(.24,2.18,1),(2.84,.09,1.14)],"9d5947",4,
                              ref=(cos(a+.785),0,sin(a+.785)))
                else:
                    m.slab([(w*.6,h-.1),(0,h+1.61),(-w*.6,h-.1)],-2,2,"a66149",closed=True)
                    for u in (-.86,.86):
                        m.block(u,h-1.26,.52,.79,1.78,1.9,"725146")
            uv.extend([(0,0)]*(len(m.points)-len(uv)))
            for i in range(14):
                a = 1.431+.009*i
                r = radius*.839
                foot = (sin(a)*r,crest(a)*.535-1.87,-cos(a)*r)
                thicket(m,foot,1.67+.56*sin(i*2.13),"64703a",clustered=i%4==0)
            uv.extend([(.25,0)]*(len(m.points)-len(uv)))
    save(m,"prairie" if prairie else "hollow",uv)


def island():
    m = Relief()
    rng = Random(288)
    uv = []
    # Several overlapping, offset ridges fall towards a pale strand.
    slopes = []
    for i,(x,z,r,h) in enumerate(((0,4,65,2),(-32,1,35,18),(34,-3,39,15),(0,0,46,34))):
        def ridge(p,t,j,tint):
            u,y,v = p
            w = 1+.113*sin(5*t+i)+.078*cos(8*t+1.5*y/h)
            return (x+(u-x)*w+.32*y,y*(1+.09*sin(3*t)*sin(y*pi/h)),z+(v-z)*w*.8),mul(tint,.88+.089*cos(6*t+i)+.043*sin(13*t+y*.2))
        rows = [(-3,r,.55),(0,r*.97,.89),(.16*h,.91*r,1),(.36*h,.71*r,.83),
                (.63*h,.53*r,.94),(.82*h,.39*r,.85),(.96*h,.21*r,1),(h,.065*r,1.08)]
        m.profile((x,0,z),rows,("f8d698","416859","548b58","427354")[i],52,deform=ridge,soften=True)
        if i:
            slopes.extend(p for p in m.points[len(uv):] if p[1]>2)
        uv.extend([((0 if i==0 else 1),.5)]*(len(m.points)-len(uv)))
    # Plant directly into the deformed slopes, including the side ridges.
    for x,y,z in rng.sample(slopes,345):
        size = rng.uniform(1.3,3.6)
        thicket(m,(x,y-.31*size,z),size,rng.choice(("2e6043","526c37","407547")))
    for i in range(66):
        a = tau*i/66
        r = rng.uniform(33,46)
        x,z = r*cos(a),r*sin(a)*.68
        size = rng.uniform(2,5)
        oval(m,(x,size*.57,z),(size*1.23,size,size),rng.choice(("527441","74924b","43684c")),8)
        if i%5==1:
            palm(m,(x,1,z),rng.uniform(6,10))
    uv.extend([(.25,0)]*(len(m.points)-len(uv)))
    save(m,"island",uv)


def palm(m,foot,h):
    crown = add(foot,(h*.17,h,0))
    m.cord([foot,add(foot,(0,h*.4,0)),crown],h*.033,"65442b",6,Z)
    for j in range(8):
        def tip(t):
            return add(crown,(cos(j*2.4)*h*t,h*(.18*sin(7*t)-t*.25),sin(j*2.4)*h*t))
        m.sweep([(tip(0),.27,.63),(tip(.22),h*.079,1),(tip(.45),.06,.8)],"558541",5,Y)


def lighthouse():
    m = Relief()
    rng = Random(77)
    for i in range(13):
        a = i*2.4
        r = 5 if i<7 else 8.5
        def stone(p,t,j,tint):
            return add(p,(.68*sin(3*t+i),.61*cos(2*t+i),.62*sin(4*t))),tint
        s = rng.uniform(3.6,5) if i<7 else rng.uniform(1.6,2.85)
        m.profile((r*cos(a),-.53,r*sin(a)),[(-3,s,.58),(.6,s,.78),(s*.8,s*.8,1),(s,.37*s,1.12)],
                  rng.choice(("554539","897365","695954")),10,deform=stone,soften=True)
    m.profile(O,[(0,4.1,.66),(3.7,3.8,.84),(4.1,3.4,1.05),(4.25,3,.89)],"6e6661",32)
    for i in range(5):
        lo = 3-i*.28
        m.profile((0,4+i*4,0),[(0,lo,.92),(3.4,lo-.234,1),(4,lo-.28,.97)],
                  CREAM if i%2==0 else "c34730",32)
        for j in range(4):
            a = j*pi/2
            m.plane((0,5.9+i*4,0),(cos(a),0,-sin(a)),Y)
            m.block(0,0,.71,1.58,lo-.36,lo-.08,DARK,.22)
            m.block(0,-.77,.95,.14,lo-.24,lo+.05,CREAM)
    m.profile(O,[(23.6,1.54,.62),(24.2,2.6,.92),(24.45,2.64,1.16),(24.6,2.45,1)],TIN,32)
    for i in range(12):
        a = tau*i/12
        for r,h in ((2.39,1.22),(1.38,2.55)):
            m.profile((r*cos(a),24.48,r*sin(a)),[(0,.07,.8),(h,.07,1)],DARK,6)
    for h in (25,25.65):
        m.cord([(2.4*cos(i*tau/24),h,2.4*sin(i*tau/24)) for i in range(25)],.064,TIN,6,Y)
    m.profile(O,[(26.91,1.57,.59),(27.1,1.96,.92),(27.25,1.89,1.12),
                 (27.65,1.25,.93),(28.5,.32,1),(29,.09,.87)],ROOF,24)
    oval(m,(0,29.05,0),(.22,.25,.22),COPPER)
    save(m,"lighthouse")


def hay():
    m = Relief()
    def straw(p,t,i,tint):
        x,y,z = p
        return (x,y+.024*sin(t*7),z+.019*cos(t*5)),mul(tint,.94+.072*cos(21*t)+.036*sin(9*t+i))
    m.profile(O,[(-.77,.81,.86),(-.69,.93,1),(-.4,.96,.99),(.39,.955,1),(.7,.93,1),(.77,.81,.86)],
              "d6993c",56,X,ref=Y,deform=straw)
    for sign in (-1,1):
        spiral = []
        for i in range(194):
            t = i*.256
            r = .028+.0154*t
            spiral.append((sign*.773,r*cos(t),r*sin(t)))
        m.cord(spiral,.022,"9b6127",5,X)
        for i in range(18):
            t = i*tau/18
            m.cord([(.7*sign,.91*cos(t),.91*sin(t)),(.82*sign,.83*cos(t+.06),.83*sin(t+.06))],
                   .016,"f4c866",5,X)
    for x in (-.41,.41):
        m.profile(O,[(x-.025,.951,.69),(x-.015,.976,1),(x+.015,.975,1.12),(x+.025,.951,.72)],
                  "85592d",36,X,ref=Y,caps=False)
    save(m,"hay")


def wind_pump():
    m = Relief()
    def corner(i,y):
        a = pi*(.25+i/2)
        w = 1.4142*(1.3-1.05*y/9.5)
        return (w*cos(a),y,w*sin(a))
    for i in range(4):
        m.cord([corner(i,0),corner(i,9.7)],.091,TIN,8,Y)
        for j in range(5):
            y = .42+j*1.78
            m.cord([corner(i,y),corner(i+1,y)],.054,TIN,6,Y)
            m.cord([corner(i,y),corner(i+1,y+1.78)],.035,"846a49",6,Y)
            m.cord([corner(i+1,y),corner(i,y+1.78)],.035,TIN,6,Y)
            oval(m,corner(i,y),(.122,.122,.122),COPPER,6)
    m.block(0,9.43,.9,.44,-.46,.51,TIN,closed=True)
    m.cord([(0,9.7,.6),(0,9.7,-2.6)],.09,TIN)
    m.plane(O,Z,Y)
    m.slab([(-2.8,8.99),(-1.6,9.48),(-1.6,9.93),(-2.8,10.42)],-.055,.055,ROOF,closed=True)
    save(m,"pump")
    m = Relief()
    for i in range(12):
        a = tau*i/12
        m.plane(O,(cos(a)*.95,sin(a)*.95,.312),(-sin(a),cos(a),0))
        m.slab([(-.085,.45),(.09,.45),(.36,1.89),(.29,2.02),(-.3,2.02),(-.37,1.9)],
               -.037,.037,CREAM if i%2 else "cb4932",.02,closed=True)
        m.cord([O,m.pos(0,1.7,.06)],.033,TIN,6,Z)
    m.profile(O,[(-.19,.26,.61),(.07,.34,.94),(.17,.32,1.12),(.26,.135,1)],ROOF,18,Z)
    oval(m,(0,0,.24),(.14,.14,.085),COPPER)
    save(m,"rotor")


if __name__=="__main__":
    (OUT/"backdrop").mkdir(exist_ok=True)
    hills(False)
    hills(True)
    island()
    lighthouse()
    hay()
    wind_pump()
