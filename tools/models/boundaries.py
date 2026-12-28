"""Generate garden boundaries and suspended lights. Run python tools/models/boundaries.py."""
from math import cos, sin, pi, tau
from random import Random

from cottage import Relief
from garden_kit import OUT, O, X, Y, Z, add, cross, mul, paint, sub, unit

# Board, shadow wood, trim, flower, lantern hood
PALETTES = {
    "stone": ("b88c64", "80583e", "598374", "ff9292", "58637b"),
    "farmhouse": ("fff0cb", "af7147", "b74938", "ffbf36", "ba4737"),
    "stump": ("996043", "694131", "83993d", "ffca78", "d3492b"),
    "villa": ("7fbbd0", "427392", "fff1cf", "fa5886", "42888c"),
    "chalet": ("b56840", "783d2b", "ad3a34", "fff5cf", "44556a"),
    "hut": ("e6b765", "ae6b37", "339e8a", "ff6951", "dd9338"),
}
BRASS, IRON = "e1ad62", "634938"


def sprig(m, x, y, z, angle, length, width, color, height=.028):
    u, v = cos(angle), sin(angle)
    # Taper botanical reliefs towards their stems. Leave studs and centres round.
    petal = length > 1.17*width and height > .013
    ring = []
    for j in range(12):
        a = tau*j/12
        along, across = length*cos(a), width*sin(a)
        if petal:
            across *= 1+.21*cos(a)
            across += width*.14*sin(a)**2*sin(3*angle)
        ring.append((x+u*along-v*across,y+v*along+u*across))
    shift = -.17*length if petal else 0
    m.mound(ring, z, (x+u*shift, y+v*shift), z+height, color, .84 if petal else .78)
    # Give projecting petals a shaded underside when seen through the gate.
    if height > .02:
        m.cap(list(range(len(m.points)-1,len(m.points)-13,-1)))


def flower(m, x, y, z, r, color, sunflower=False):
    n = 10 if sunflower else 6
    for i in range(n):
        phase = 3.1*x+7*y+i*2.4
        a = tau*i/n+.065*sin(phase)
        sprig(m, x+.54*r*cos(a), y+.54*r*sin(a), z, a, r*(.52+.04*cos(phase)),
              r*1.68/n, color, r*(.31+.04*sin(phase)))
    sprig(m, x, y, z+r*.17, 0, r*.4, r*.4, "924c27" if sunflower else "ffcd46", r*.34)


def ring(m, x, y, r, h, color, n=10):
    m.profile((x, y, 0), [(-h/2,r*.91,.62),(-h*.24,r,1),(h*.31,r,1.12),(h/2,r*.9,.96)], color, n)


def wrap(m, x, y, z, r, turns=3, thick=.024):
    """Cord wound around a post, each turn at a slant of its own."""
    for k in range(turns):
        lean = .07*(-1)**k
        m.profile((x, y+thick*(k-(turns-1)/2), z), [(-.5*thick,r*.96,.64),(-.2*thick,r*1.03,.95),(.2*thick,r*1.04,1.08),(.5*thick,r*.97,.85)],
                  "ddbb86", 22, axis=unit((lean,1,lean*.6)))


def courses(m, ridge, eave, back, front, color, rows, columns, seed=0):
    """Shingles in rows up one side of a roof, from a point on the eave to one on the ridge."""
    slope = unit(sub(eave, ridge))
    up = cross(slope, Z) if cross(slope, Z)[1] > 0 else cross(Z, slope)
    span = sum(k*k for k in sub(eave, ridge))**.5
    step = span/rows
    wide = (front-back)/columns
    for row in range(rows):
        for i in range(columns+row % 2):
            k = i*5.3+row*3.7+seed
            z = back+wide*(i+.5-.5*(row % 2))
            half = wide*(.5 if 0 < i < columns-1+row % 2 or not row % 2 else .34)
            z += 0 if half > wide*.4 else wide*(.16 if i == 0 else -.16)
            p = add(ridge, mul(slope, span-step*row+.012*sin(k)), (0, 0, z), mul(up, .008*sin(2.3*k)))
            tint = mul(paint(color), .84+.24*(.5+.5*sin(k*1.9)))
            m.tile(p, slope, up, half*.97, step*1.55, tint, .016)


def hood_tiles(m, rows, color, count, thick=.007):
    """Shingles around a round hood. Rows are (height, radius) of each course, from the eave up."""
    for j in range(len(rows)-1):
        (y, r), (h, q) = rows[j], rows[j+1]
        n = max(7, round(count*r/rows[0][1]))
        for i in range(n):
            a = tau*(i+.5*(j % 2))/n
            out = (cos(a), 0, sin(a))
            foot, head = add(mul(out, r), (0, y, 0)), add(mul(out, q), (0, h, 0))
            slope = unit(sub(foot, head))
            up = unit(add(mul(out, -slope[1]), mul(Y, slope[0]*cos(a)+slope[2]*sin(a))))
            length = sum(k*k for k in sub(foot, head))**.5
            k = i*4.1+j*2.7
            m.tile(add(foot, mul(slope, .012+.004*sin(k))), slope, up, pi*r/n*1.02, length*1.35,
                   mul(paint(color), .84+.26*(.5+.5*sin(k*2.3))), thick)


def picket(style, board, dark, trim):
    m = Relief()
    # Broad painted faces, rounded arrises and shaded feet on both sides.
    if style in ("hut", "stump"):
        m.sweep([((x,y,0),r,s) for x,y,r,s in [
            (0,-.58,.128,.49), (0,.04,.114,.94), (.028 if style=="stump" else 0,.46,.12,1),
            (.012,.517,.112,1.12), (.012,.53,.085,1.22)]], board, 9)
        if style == "hut":
            for y in (-.07,.3):
                ring(m,0,y,.131,.053,dark,8)
        else:
            m.cord([(.054,.2,0),(.151,.3,0),(.173,.375,0)],.05,dark,7,Z)
    else:
        tips = {
            "stone": [(.421,.136),(.485,.134),(.523,.122),(.54,.088)],
            "farmhouse": [(.37,.134),(.406,.124),(.518,.044),(.533,.022)],
            "villa": [(.32,.109),(.4,.137),(.495,.105),(.55,.041)],
            "chalet": [(.32,.145),(.36,.1),(.422,.14),(.55,.03)],
        }
        for i,(y,w) in enumerate([(-.6,.142),(.14,.13)]+tips[style]):
            d = .065 if y < .49 else .05
            row = []
            for a,b in [(1,0),(.88,.84),(.65,1),(-.7,1),(-.92,.78),(-1,0),(-.86,-.9),(-.62,-1),(.69,-1),(.94,-.8)]:
                shade = (.55 if i==0 else 1+y*.19) * (1 if abs(b)==1 else .85)
                # A slightly sloped, worn end keeps the nail and rail seats flat.
                tip = max(0,(y-.32)/.22)
                bow = .008*sin(y*5.7)*max(0,1-abs(y-.04)*4)
                point = (a*w+.016*tip+bow, y+(.018*a+.006*b-.009*a*a)*tip, -b*d+.008*tip*tip)
                row.append(m.point(point,paint(board,shade*(1+.06*a+.065*tip))))
            if i:
                m.strip(last,row)
            else:
                m.cap(row[::-1])
            last = row
        m.cap(last)
        for side in (-1,1):
            m.plane(O,mul(X,side),Y)
            sprig(m,0,.278,.064,0,.028,.026,dark,.004)
            sprig(m,0,.278,.067,0,.019,.018,IRON,.009)
            if style in ("villa","chalet"):
                sprig(m,0,.425,.065,pi/2,.048,.034,trim,.012)
    return m


def rail(color):
    m = Relief()
    # A gently bowed rail with broad faces and rounded corners.
    def timber(p,a,i,tint):
        x,y,z = p
        return (x, y*(1.16+.24*abs(sin(a)))+.011*sin(9*x), z*(.91+.24*abs(cos(a)))),tint
    m.profile(O,[(-.5,.071,.78),(-.27,.069,1),(.16,.073,.86),(.5,.068,.96)],
              color,12,axis=X,ref=Y,deform=timber)
    m.mark("board")
    return m


class Garlands(Relief):
    """Curved leaves, petals and pollen domes for the two faces of an arch."""
    def __init__(self):
        super().__init__()
        self.uv = []

    def stroke(self, kind, x, y, z, angle, length, width, height, color, tilt=0):
        # Each UV island spans a padded unit disk. The shader trims the rim
        # inside the outer ring, so the silhouette is independent of its sides.
        u, v = cos(angle), sin(angle)

        def vertex(a, b, rise):
            dx, dy = length*a, width*b
            p = self.pos(x+dx*u-dy*v, y+dx*v+dy*u, z+height*rise+tilt*a)
            index = self.point(p, paint(color, .86+.14*rise+.065*a))
            self.uv.append((kind*2+.5+a*.5, .5+b*.5))
            self.normals[index] = add(self.n, mul(self.u, .52*a*u-.75*b*v),
                                      mul(self.v, .52*a*v+.75*b*u))
            return index

        tip = vertex(0, 0, 1)
        for radius, rise in [(.52,.79), (1,0)]:
            row = [vertex(radius*cos(i*tau/10),radius*sin(i*tau/10),rise) for i in range(10)]
            if rise:
                for i in range(10):
                    self.faces.append((row[i-1],row[i],tip))
            else:
                self.strip(row,last)
            last = row

    def blossom(self, x, y, z, r, color, sunflower, rng):
        n = 10 if sunflower else 6
        turn = rng.uniform(-.42,.42)
        for i in range(n):
            a = turn+tau*i/n+rng.uniform(-.053,.053)
            self.stroke(1, x+.59*r*cos(a), y+.59*r*sin(a), z, a,
                        r*rng.uniform(.6,.69), r*2.39/n, r*.21, color, r*rng.uniform(.06,.17))
        self.stroke(2,x,y,z+r*.12,0,r*.45,r*.45,r*.265,"8c4826" if sunflower else "ffb930")


def grow_vine(m, plants, style, side, bloom, rng):
    # Follow the post downwards and, on rounded gates, follow the curved beam too.
    count = {"hut":7,"chalet":6,"farmhouse":8,"stone":19,"villa":16,"stump":21}[style]
    runs = [(False, (count+1)//2 if count>10 else count)]
    if count>10:
        runs.append((True, count//2))
    for arching, size in runs:
        path = []
        for i in range(size+(1 if side<0 else 0)):
            t = i/(size-1+(1 if side<0 else 0))
            x = side*1.64
            if arching:
                x *= cos(t*1.32)
                y = 2.5+.91*sin(t*1.32)
            else:
                y = 2.57-i*(.144 if count>10 else .091)
            x += .041*sin(i*1.67+side)
            y += rng.uniform(-.022,.022)
            path.append(m.pos(x,y,.195))
            for j in (-1,1):
                angle = j*rng.uniform(.46,1.32) + (pi if j<0 else 0)
                if arching:
                    angle = side*pi/2 + angle
                length = rng.uniform(.147,.212)
                plants.stroke(0,x+.58*length*cos(angle),y+.58*length*sin(angle),
                              .195+rng.uniform(-.019,.012),angle,length,rng.uniform(.105,.138),
                              .057,rng.choice(["628c43","98ad4b","428362","83a343"]),rng.uniform(-.031,.021))
            if i%4 == (2 if arching else 1):
                plants.blossom(x+rng.uniform(-.05,.05),y,.265,rng.uniform(.106,.137),
                               bloom,style=="farmhouse",rng)
        m.cord(path,.022,"607933",6,Z,True)


def arch(style, board, dark, trim, bloom):
    m = Relief()
    plants = Garlands()
    rng = Random(70)
    rustic = style in ("hut","stump")
    for side in (-1,1):
        x = side*1.64
        if rustic:
            m.sweep([((x+side*dx,y,0),r,s) for dx,y,r,s in [
                (.04,-.16,.2,.52),(0,.32,.15,.8),(.069 if style=="stump" else 0,1.54,.137,1),
                (0,2.49,.15,.89),(0,2.69,.135,1.12)]],board,12)
        else:
            def hewn(p,a,i,tint):
                k = (abs(cos(a))**5+abs(sin(a))**5)**-.2*(1+.02*sin(3*a+i))
                return (x+(p[0]-x)*k+.012*sin(2.6*p[1]+side),p[1],p[2]*k),mul(tint,1+.05*sin(4*a+i))
            m.profile((x,0,0),[(-.12,.15,.55),(.2,.14,.85),(.8,.13,1),(1.5,.126,.98),(2.2,.13,1.02),(2.5,.135,.92)],
                      trim if style=="villa" else board,30,deform=hewn)
        for y,r,h,c in [(.19,.22,.39,dark),(.4,.215,.09,trim),(2.35,.216,.12,dark),
                        (2.44,.245,.09,trim),(2.59,.215,.22,board)]:
            if y > 2.5 and style in ("chalet","farmhouse"):
                continue  # The roof rests here.
            ring(m,x,y,r,h,c)
        for y in (.65,1.05,2.2):
            wrap(m,x,y,0,.17 if rustic else .184,3,.03)
        if style=="stump":
            m.profile((x,2.66,0),[(0,.19,.58),(.035,.303,.81),(.12,.28,1),(.235,.156,1.1),(.265,.041,1.2)],"d95530",16)
        # Braced wings rest along the fence line, leaving the entire path clear.
        for z in (-.105,.105):
            for y in (.25,.84):
                m.cord([(side*1.699,y,z),(side*3.04,y,z)],.066,dark,8,Z)
            m.cord([(side*1.696,.25,z),(side*2.98,.84,z)],.06,trim,8,Z)
        m.cord([(side*3,-.11,0),(side*3,1.085,0)],.115,board,10)
        ring(m,side*3,1.07,.138,.088,trim)
    if style in ("chalet","farmhouse"):
        peak = 3.52 if style=="chalet" else 3.17
        m.block(0,2.53,3.44,.16,-.14,.14,dark,.035,closed=True)
        for side in (-1,1):
            m.cord([(side*1.65,1.89,0),(side*.98,2.54,0)],.085,board,8,Z)
            for z in (-.115,0,.115):
                m.cord([(side*2.0,2.45,z*1.5),(0,peak-.04,z*1.5)],.06,dark,9,Z)
            for z in (-.27,.27):
                m.cord([(side*2.08,2.41,z),(0,peak-.03,z)],.05,board,8,Z)
            courses(m,(0,peak+.075,0),(side*2.17,2.45,0),-.36,.36,"a04a3c" if style=="chalet" else "b4523d",9,5,side)
        m.sweep([((0,peak+.095,z),q,k) for z,q,k in ((-.4,.04,.7),(-.37,.065,1),(-.1,.06,.95),(.12,.066,1),(.37,.063,1.05),(.4,.04,.9))],dark,16,Y)
        m.cord([(0,2.5,0),(0,peak,0)],.08,dark,8,Z)
        if style=="chalet":
            for i in range(-5,6):
                m.cord([(i*.23,2.54,0),(i*.23,peak-.5*abs(i*.23),0)],.071,board,8,Z)
    elif style=="hut":
        m.cord([(-2.05,2.48,0),(2.05,2.48,0)],.125,dark,10,Z)
        m.cord([(x,2.6+.37*cos(x*.8),0) for x in (-2,-1,0,1,2)],.124,dark,10,Z)
        for layer,(reach,lift) in enumerate(((.42,-.03),(.31,.03),(.2,.085))):
            for i in range(-34,35):
                x = i*.061+.03*(layer%2)
                y = 2.63+.37*cos(x*.8)+lift
                for side in (-1,1):
                    drop = rng.uniform(.8,1.12)
                    m.sweep([((x,y+.1,-.01*side),.03,1.1),((x+.01,y+.05,side*reach*.45),.041,1),
                             ((x+rng.uniform(-.035,.035),y-.2*drop*reach/.42-.03,side*reach*drop),.017,.74)],
                            rng.choice(["c9953f","dcb05c","cf9f50","b98840"]),7,Z)
        m.sweep([((x,2.795+.37*cos(x*.8),0),.055,.9+.1*sin(9*x)) for x in (i*.2-2.05 for i in range(21))],"a9783a",12,Z)
        for i in range(-6,7):
            x = i*.32
            y = 2.79+.37*cos(x*.8)
            m.cord([(x-.05,y-.05,.11),(x,y+.06,.0),(x+.05,y-.05,-.11)],.018,dark,8,X)
    else:
        arc = [(1.64*cos(i*pi/32),2.45+.91*sin(i*pi/32),0) for i in range(33)]
        m.cord(arc,.146,trim if style=="villa" else board,12,Z)
        m.cord([(x,y+.106,z) for x,y,z in arc],.076,dark,9,Z)
        if style=="villa":
            for i in range(1,16):
                x,y,_ = arc[i*2]
                m.sweep([((x*(1-.08*t),y-.17*t*sin(i*pi/16),0),q,k) for t,q,k in ((-1,.09,.8),(-.8,.15,1.04),(0,.165,1),(.8,.15,.92),(1,.09,.7))],("ecd0a4","f2dab2","e3c596")[i%3],18,Z)
    for face in (-1,1):
        m.plane(O,mul(X,face),Y)
        plants.plane(O,mul(X,face),Y)
        for side in (-1,1):
            x = side*1.64
            for y in (.65,1.05,2.2):
                sprig(m,x,y,.209,0,.037,.037,BRASS)
            if style=="stump":
                for dx,dy in [(-.135,.08),(.064,.1),(-.048,.19)]:
                    sprig(m,x+dx,2.66+dy,.23 if dy<.15 else .175,0,.036,.031,"ffedbc",.055)
            grow_vine(m,plants,style,side,bloom,rng)
        y = {"farmhouse":2.79,"chalet":2.89,"hut":2.67}.get(style,3.32)
        if style=="hut":
            m.plane((0,0,face*.25),mul(X,face),Y)
        # A softly turned wooden backing for the large central flower.
        m.profile(m.pos(0,y,0),[(-.16 if style=="hut" else .06,.2,.6),(.07,.23,.68),(.154,.312,.9),(.203,.292,1)],dark,32,axis=m.n)
        m.profile(m.pos(0,y,0),[(.192,.264,.77),(.245,.267,.96),(.29,.195,1)],trim,32,axis=m.n)
        for i in range(18):
            a = tau*i/18
            sprig(m,.288*cos(a),y+.288*sin(a),.19,a,.026,.022,"e8cf9a",.022)
        plants.plane(m.origin,m.u,m.v)
        plants.blossom(0,y,.294,.21,bloom,style=="farmhouse",rng)
    return m,plants


def support(style, board, dark, trim, bloom):
    m = Relief()
    m.sweep([((x,y,0),r,s) for x,y,r,s in [
        (0,-.13,.109,.49),(0,.4,.084,.8),(-.043 if style=="stump" else 0,1.23,.073,1),
        (0,1.745,.079,.86),(0,1.84,.065,1.12)]],board,10)
    for y,r,h,c in [(.128,.14,.31,dark),(.288,.131,.064,trim),(.36,.092,.03,BRASS),
                    (1.795,.109,.08,trim),(1.863,.079,.062,BRASS)]:
        ring(m,0,y,r,h,c)
    wrap(m,-.02 if style=="stump" else 0,1.41,0,.08,4,.022)
    m.cord([(-.134,1.736,0),(.205,1.753,0),(.49,1.726,0)],.054,dark,9,Z)
    m.cord([(0,1.41,0),(.122,1.649,0),(.284,1.738,0)],.036,trim,8,Z,True)
    m.cord([(.38,1.637,0),(.38,1.752,0)],.023,IRON,8)
    for face in (-1,1):
        m.plane(O,mul(X,face),Y)
        for i in range(7):
            sprig(m,.069*(-1)**i,.29+.053*i,.062,(-1)**i*.79,.094,.044,
                  ("75933a","94ae47","477f47")[i%3],.031)
        flower(m,-.016,.487,.1,.082,bloom,style=="farmhouse")
        sprig(m,0,1.737,.073,0,.028,.028,BRASS,.016)
    return m


def lamp(style, hood, trim):
    m, glass = Relief(), Relief()
    n = {"stone":8,"villa":12,"hut":10,"farmhouse":6,"chalet":6,"stump":12}[style]
    belly = .152 if style in ("villa","stump","hut") else .13
    glass.profile(O,[(-.13,.099,.78),(-.11,.121,1),(.01,belly,1),(.134,.128,1)],"ffffff",n)
    # A turned foot, the bars, and a hood in the manner of the region's roofs.
    m.profile(O,[(-.236,.004,.6),(-.226,.03,.75),(-.2,.06,1),(-.18,.066,.75),(-.165,.14,.67),
                 (-.15,.168,.95),(-.13,.171,1.08),(-.118,.15,1.1),(-.112,.11,.9)],hood,36)
    for y,r in [(-.112,.146),(.128,.152)]:
        ring(m,0,y,r,.02,BRASS,36)
    bars = 6
    for i in range(bars):
        a = tau*(i+.5)/bars
        m.sweep([((r*cos(a),y,r*sin(a)),q,k) for r,y,q,k in [(.13,-.12,.017,.8),(belly+.008,-.05,.012,1),(belly+.012,.01,.0125,1.05),(belly+.004,.08,.012,1),(.136,.135,.016,.85)]],
                IRON,10,X if abs(cos(a))<.5 else Z)
    if style in ("chalet","farmhouse","stone"):
        m.profile(O,[(.122,.15,.55),(.128,.2,.6),(.15,.19,.7),(.2,.115,.7),(.27,.05,.7)],hood,30)
        hood_tiles(m,[(.118,.222),(.152,.176),(.188,.131),(.224,.093),(.262,.06)],hood,15)
        m.profile(O,[(.25,.062,.7),(.262,.069,1),(.274,.058,1.1),(.292,.034,.95),(.31,.036,1.1),(.324,.02,1.15),(.327,.003,1.15)],BRASS,22)
    elif style=="hut":
        m.profile(O,[(.122,.15,.55),(.13,.2,.6),(.2,.13,.7),(.28,.05,.7)],hood,30)
        for layer,(low,out,high,near) in enumerate(((.1,.245,.2,.13),(.15,.205,.245,.085),(.2,.15,.29,.04))):
            for i in range(38-7*layer):
                a = tau*i/(38-7*layer)+.3*layer
                k = 1+.05*sin(i*5.1+layer)
                m.sweep([((near*cos(a),high,near*sin(a)),.011,1.08),((.5*(near+out)*cos(a),.5*(low+high)+.012,.5*(near+out)*sin(a)),.0155,1),
                         ((out*k*cos(a+.03*sin(i)),low-.012*k,out*k*sin(a+.03*sin(i))),.006,.72)],
                        ("c9953f","dcb05c","b98840","d3a452")[(i*3+layer)%4],7,Y)
        for y,r in ((.262,.072),(.276,.066)):
            ring(m,0,y,r,.016,"8a5a34",20)
        m.profile(O,[(.27,.055,.8),(.3,.045,1),(.318,.02,1.1),(.321,.003,1.1)],"c9953f",20)
    elif style=="stump":
        spots = [(tau*i/7+.2,.172) for i in range(7)]+[(tau*i/5+.6,.246) for i in range(5)]
        crown = [(.108,.12,.5),(.112,.2,.62),(.124,.228,.82),(.15,.236,.98),(.185,.222,1),(.22,.194,1.03),(.25,.158,1.06),(.274,.112,1.1),(.288,.062,1.12),(.293,.004,1.14)]
        fine = []
        for (y0,r0,k0),(y1,r1,k1) in zip(crown,crown[1:]):
            fine += [(y0+(y1-y0)*t/5,r0+(r1-r0)*t/5,k0+(k1-k0)*t/5) for t in range(5)]
        def flecked(p,a,i,tint):
            size = 9
            for b,h in spots:
                w = next((r1 for y1,r1,_ in fine if y1>=h and r1>.05),.1)
                size = min(size,((p[0]-w*cos(b))**2+(p[1]-h)**2*1.3+(p[2]-w*sin(b))**2)**.5/(.03+.008*sin(5*b)))
            k = max(0,min(1,(1.08-size)*7))
            return p,add(mul(mul(tint,1+.06*sin(7*a+3*p[1]*40)),1-k),mul(paint("f7ead0"),k))
        m.profile(O,fine+[crown[-1]],"c2452f",110,deform=flecked)
    else:
        # Pleated, with a scalloped hem.
        def pleat(p,a,i,tint):
            f = abs(cos(6*a))
            low = max(0,1-i/3)
            return (p[0]*(1+.06*f*low),p[1]-.018*f*low,p[2]*(1+.06*f*low)),mul(tint,.78+.3*f)
        m.profile(O,[(.116,.205,.85),(.13,.216,1),(.165,.2,1),(.2,.168,1.02),(.232,.126,1.05),(.262,.076,1.08)],hood,96,deform=pleat)
        m.profile(O,[(.114,.13,.5),(.118,.2,.6)],hood,40,caps=False)
        m.profile(O,[(.25,.08,.7),(.262,.088,1),(.274,.07,1.1),(.292,.034,.95),(.31,.036,1.1),(.327,.003,1.15)],"f0dfb6",22)
    if style=="hut":
        ring(m,0,.01,belly+.016,.02,trim,30)
    m.cord([(.048*cos(i*pi/10),.305+.066*sin(i*pi/10),0) for i in range(11)],.011,IRON,10,Z)
    return m,glass


def save(model, name):
    if isinstance(model, Relief) and not isinstance(model, Garlands) and not name.endswith("glass"):
        model.grain()
    model.save("boundaries/"+name, normal_overrides=model.normals)


if __name__ == "__main__":
    for style,(board,dark,trim,bloom,hood) in PALETTES.items():
        (OUT/"boundaries"/style).mkdir(exist_ok=True,parents=True)
        save(picket(style,board,dark,trim),style+"/picket")
        save(rail(dark),style+"/rail")
        gate,plants = arch(style,board,dark,trim,bloom)
        save(gate,style+"/gate")
        plants.save("boundaries/"+style+"/vines",uv=plants.uv,normal_overrides=plants.normals)
        save(support(style,board,dark,trim,bloom),style+"/support")
        frame,glass = lamp(style,hood,trim)
        save(frame,style+"/lantern")
        save(glass,style+"/glass")
    save(picket("farmhouse","ac825c","875639","855837"),"field_post")
    save(rail("bf9063"),"field_rail")
