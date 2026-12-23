"""Build the crop library with python -B tools/models/crops.py.

Leaves grow along +X. The game bends them along the live stalk. Produce
fits a unit radius around Y, so ripening can change girth and length apart.
"""
import json
from math import cos, sin, pi, sqrt
from garden_kit import Model, OUT, X, Y, O, paint, mul

# Half widths from petiole to tip. Fine leaves use fewer sections as there
# can be hundreds in a single fennel or asparagus plant.
BLADES = {
    "oval": [.12,.56,.83,.96,1,.91,.72,.42,.035],
    "lance": [.16,.71,1,.81,.47,.035],
    "strap": [.68,.88,1,.99,.9,.74,.48,.05],
    "round": [.21,.69,.88,.98,1,.93,.75,.49,.09],
    "heart": [.37,.94,1,.96,.78,.61,.44,.25,.025],
    "toothed": [.12,.55,.46,.87,.74,1,.83,.96,.68,.72,.38,.42,.025],
    "lobed": [.09,.51,.31,.77,.4,.99,.6,.86,.68,.1],
    "spoon": [.14,.18,.26,.53,.82,.98,1,.74,.19],
    "needle": [.23,.94,.76,.03],
    "fan": [.05,.45,.74,.96,1,.98],
    "frill": [.1,.31,.52,.43,.72,.68,.88,.77,.99,.9,1,.95,.78,.6,.23],
}
SPECIAL = {
    "lettuce":"frill", "pea":"round", "marigold":"lance", "lotus":"fan",
    "dill":"needle","asparagus":"needle","fennel":"needle","cosmos":"needle",
    "strawberry":"toothed","grape":"toothed","hollyhock":"round",
    "cucumber":"heart","zucchini":"lobed","pumpkin":"round","okra":"lobed","passionfruit":"lobed","fig":"lobed","papaya":"lance",
    "chard":"frill","kale":"frill","parsley":"lobed","cilantro":"frill",
    "spinach":"spoon","basil":"oval","venus_flytrap":"spoon",
}


def lettuce_blade():
    """Spread the grid out from a short stalk to a continuous scalloped rim."""
    m, veins = Model(), []
    columns, rows = 109, 9
    for j in range(rows):
        t = 1-(1-j/(rows-1))**1.32
        for col in range(columns):
            v = 2*col/(columns-1)-1
            a = 2.22*v
            # Each ray terminates on the same ellipse. The edge continues
            # over both shoulders without the sharp corners of a rectangular grid.
            # Broad folds run up from the stalk. Smaller scallops bunch up
            # along the free margin, with the valleys curling back down.
            wave = 11*v+.72*sin(7*v+1.3)+.41*t
            frill = 39*v+1.14*sin(11*v+.4)+.31*cos(21*v)+.4*sin(wave)
            # Bunch the little ruffles more densely on the crest of each fold.
            frill += .28*sin(frill+.8)
            fold = .042*sin(wave) + .021*cos(9*v+1.2)
            r = .46 + fold*t*t + (.032*sin(frill)+.005*cos(2*frill))*t**4
            # Uneven broad lobes carry a finer curled fringe.
            r += .037*cos(6*v+.4)*t*t - .021*abs(v)*t
            x = t*(.54+r*cos(a))
            side = .052*v*(1-t) + t*(r+.045)*sin(a)
            lip = .024*cos(frill+.25)+.012*sin(27*v)
            lift = .78*side*side + .034*(1-abs(v))*t
            lift += .052*side*sin(6*t) + .041*cos(wave+.55*t)*t**2.5
            # Curl the free edge back across the folds. Taper ridges at the root.
            lift += .009*sin(frill+.9)*t**3 + (lip-.053)*t**6
            lift += .043*cos(8*v+.7)*sin(t*pi*.85)*t
            x -= .026*t**7*(.5+.5*cos(frill-.6))
            shade = .59+.19*x+.147*t**3+.056*cos(wave)*t
            m.point((x,lift,side),paint("fffabb" if v==0 else "f1ffef",shade))
            # The second UV band identifies the fan projection to the shader.
            veins.append((2+t,.5+.5*v))
            if j and col:
                i = len(m.points)-1
                m.faces.extend([(i-columns-1,i-columns,i-1),(i-1,i-columns,i)])
    m.save("crops/lettuce_leaf",uv=veins)


def leaf(name, spec):
    if name == "lettuce":
        return lettuce_blade()
    m = Model()
    veins = []
    form = spec.get("form", "oval")
    if form == "feather":
        form = spec.get("leaflet", "oval")
    form = SPECIAL.get(name, form)
    if form == "tube":
        m.profile(O, [(0,.39,.58),(.22,.5,.73),(.64,.44,.82),(.9,.27,.94),(1,.04,1)],
                  "f4ffce", 7, X, ref=Y)
    else:
        widths = BLADES[form]
        fine = form == "needle" or spec.get("slim",1) < .35 or name in ("marigold","thyme","rosemary")
        edges = [-1,0,1] if fine else [-1,-.53,-.08,0,.08,.53,1]
        phase = sum(map(ord,name)) * .37
        ruffle = spec.get("ruffle",.012) * 1.53
        cup = spec.get("cup",.19)
        # Round each lobe without erasing the teeth. Keep needle sprays cheap.
        samples = list(enumerate(widths))
        if not fine:
            # Sample a smooth curve through the original lobes. Preserve the
            # narrow notches of a toothed leaf and round off broad tips.
            samples = []
            last = len(widths)-1
            for j in range(2*last):
                t = j/(2*last-1)
                blunt = form in ("oval","spoon","round","heart","frill")
                if blunt:
                    t = sin(t*pi*.5)
                k = min(int(t*last),last-1)
                f = t*last-k
                a,b,c,d = widths[max(0,k-1)],widths[k],widths[k+1],widths[min(k+2,last)]
                w = b+.5*f*((c-a)+f*((2*a-5*b+4*c-d)+f*(3*(b-c)+d-a)))
                if blunt and t > .78:
                    fade = (t-.78)/.22
                    w = w**(1-.42*fade)
                samples.append((t*last,w))
        for i,w in samples:
            t = i/(len(widths)-1)
            row = []
            for u in edges:
                side = u*w*.5
                wave = ruffle*sin(i*1.82+phase+u*2)*(.22+.78*t)
                ridge = .032*(1-t) if not u else 0
                lift = w*(ridge + .5*u*u*cup + u*u*wave + .062*u*sin(t*5+phase))
                if not fine:
                    lift += w*(.071*u*u*sin(pi*t) - .078*u**4*t + .034*u*sin(8*t+phase))
                    lift -= .071*t**5*(1-.38*u*u)
                    veins.append((t, u*.5+.5))
                # A broken gold-green rim, a shaded throat and a raised midrib.
                light = .58 + .32*t + .047*sin(phase+i*1.4+u)
                if abs(u)==1:
                    light += .09
                if not u:
                    light = .9 if not fine else .82
                z = side*(1+.075*sin(i*1.7+phase+u)) + .035*sin(pi*t)*cos(phase)
                x = t - (.12 if form=="heart" else .024)*u*u*w*(1-t*t)
                row.append(m.point((x,lift,z),paint("fffabb" if not u and not fine else "f1ffef",light)))
            if i:
                for j in range(1,len(row)):
                    a,b,c,d = last[j-1],last[j],row[j-1],row[j]
                    m.faces.extend([(a,b,c),(c,b,d)])
            last = row
    m.save("crops/"+name+"_leaf",uv=veins or None)


# Profiles are pairs of height and radius. A little relief under the stem
# catches the light on a pepper's shoulders and a pumpkin's lobes.
ROUND = [(-1,.09),(-.87,.51),(-.56,.84),(-.18,.99),(.22,.98),(.59,.82),(.87,.49),(.99,.1)]
PEAR = [(-1,.11),(-.88,.62),(-.58,.97),(-.27,1),(.15,.78),(.5,.58),(.8,.44),(1,.12)]
POD = [(-1,.04),(-.87,.57),(-.61,.89),(-.25,1),(.15,.99),(.64,.87),(.87,.61),(1,.28)]
BULB = [(-1,.08),(-.71,.38),(-.47,.83),(-.13,1),(.31,.95),(.66,.71),(.85,.4),(1,.22)]
PROFILES = {
    "turnip":BULB, "beet":BULB, "garlic":BULB, "onion":BULB,
    "carrot":[(-2,.07),(-1,.4),(-.1,.76),(.48,1),(.74,.92),(.94,.57),(.9,.24)],
    "parsnip":[(-2,.04),(-.55,.39),(.22,.91),(.58,1),(.9,.65),(.96,.21)],
    "fennel":[(-1,.21),(-.54,.85),(0,1),(.51,.73),(.86,.51),(1,.28)],
    "wasabi":POD, "zucchini":POD, "vanilla":POD, "cucumber":POD, "cacao":POD,
    "strawberry":[(-1,.09),(-.86,.37),(-.45,.67),(.12,.94),(.5,1),(.76,.84),(.9,.51),(.83,.1)],
    "eggplant":PEAR, "fig":PEAR, "butternut":PEAR, "papaya":PEAR,
    "bell_pepper":[(-.76,.12),(-.99,.48),(-.93,.69),(-.66,.79),(-.20,.83),(.35,1),(.69,.98),(.95,.78),(1,.53),(.75,.16)],
    "hot_chili":[(-1,.05),(-.64,.33),(-.16,.58),(.25,.84),(.61,1),(.87,.81),(1,.32)],
    "okra":[(-1,.62),(-.82,1),(-.23,.84),(.56,.48),(1,.04)],
    "pumpkin":[(-.84,.12),(-.98,.5),(-.84,.79),(-.49,.97),(0,1),(.53,.94),(.86,.76),(.96,.46),(.72,.13)],
    "meyer_lemon":[(-1,.07),(-.87,.23),(-.68,.66),(-.34,.91),(0,1),(.44,.85),(.78,.54),(1,.12)],
}
RIBS = {"bell_pepper":4,"pumpkin":10,"cantaloupe":9,"garlic":8,"onion":10,"beet":6,
        "fennel":5,"cacao":10,"watermelon":9,"okra":5,"cucumber":6,"zucchini":8,
        "butternut":7,"fig":8,"cabbage":5,"corn":10,"pineapple":9}
BEND = {"hot_chili":1.46,"eggplant":.31,"cucumber":.43,"vanilla":2.1,
        "bush_bean":1.3,"pole_bean":1.9,"pea":.85,"zucchini":.6,"butternut":.23}


def bead(m, pos, r, h, shade=1, sides=6):
    m.profile(pos, [(-h*.94,r*.34,.64),(-h*.28,r,.82),(h*.51,r*.9,.96),(h,r*.32,1)],
              "ffffff", sides, deform=lambda p,t,i,c: (p,mul(c,shade)))


def flowers():
    # Closed petals spiral to a pinched point. The same ridges read under a
    # marigold after the petals have unfurled.
    m = Model()
    def pleat(p,t,i,c):
        x,y,z = p
        fold = .5+.5*cos(6*t+y)
        return (x*(1-.12*fold),y,z*(1-.12*fold)),mul(c,1-.19*fold)
    m.profile(O,[(-.95,.18,.62),(-.45,.8,.72),(.12,1,.91),(.57,.74,1),
                 (.84,.44,1),(1,.11,1)],"ffffff",24,deform=pleat)
    m.save("crops/bud")

    m = Model()
    m.profile(O,[(-.36,.5,.51),(0,.99,.68),(.25,.91,.79),(.42,.58,.88),
                 (.5,.1,.91)],"ffffff",16)
    for i in range(38):
        r = sqrt((i+.5)/38)*.92
        bead(m,(r*cos(i*2.4),.5-.33*r*r,r*sin(i*2.4)),.118,.12,.74+.26*r,4)
    m.save("crops/disc")


def produce(name):
    m = Model()
    ribs = RIBS.get(name,0)
    bend = BEND.get(name,0)
    profile = PROFILES.get(name, ROUND)
    pod = name in ("pea","pole_bean","bush_bean")
    if pod:
        # A continuous hull over the seeds, narrowing into the beak and stalk.
        seeds = 5 if name == "pea" else 6
        profile = [(-1,.055),(-.92,.32)]
        for j in range(4*seeds+1):
            y = .84*(j/(2*seeds)-1)
            profile.append((y,(.916-.069*cos(j*pi/2))*(1-.52*y**4)))
        profile.extend([(.94,.34),(1,.18)])
    if name in ("corn","pineapple"):
        profile = [(i/8, (.88-.3*(i/8)**4)) for i in range(-8,9)]
    if name in ("blueberry","olive","coffee","grape","brussels"):
        profile = ROUND[::2]+[ROUND[-1]]

    def sculpt(p,t,i,c):
        x,y,z = p
        groove = (.5+.5*cos(t*ribs + .25*y))**2 if ribs else 0
        depth = .17 if name in ("bell_pepper","pumpkin","garlic") else .066
        if name in ("corn","pineapple"):
            groove = (.5+.5*cos(t*ribs + pi*(i%2)))**2
            depth = .15
        f = 1-depth*groove+.018*sin(3*t+2*y)
        gloss = (.67+.29*(y+1)*.5+.055*sin(t*3+y))*(1-.22*groove)
        if name=="watermelon":
            gloss *= 1-.48*groove
        if name=="wasabi":
            f += .08*cos(y*10)
        if name=="bell_pepper":
            y += .12*groove*(1-y)*.5+.052*sin(3*t+.2)*abs(y)
            f += .046*sin(t*2+.7*y)
        if pod:
            seam = abs(cos(t))**12
            z *= .76 if name == "pea" else .64
            gloss *= .96+.19*seam
            x *= 1+.065*seam
        if name=="cabbage":
            gloss += .07*cos(t*7+y*5)
        point = (x*f+bend*(1-y)**2*.25,y,z*f)
        return point, mul(c,gloss)

    if name in ("raspberry","cauliflower","broccoli"):
        berry = name=="raspberry"
        count = 32 if berry else 45
        for i in range(count):
            y = (i+.5)/count
            radius = sqrt(1-(2*y-1)**2)*(.51+.34*y) if berry else sqrt(1-y*y)*.79
            t = i*2.4
            bead(m,(radius*cos(t),1.58*y-.8 if berry else y*.65,radius*sin(t)),
                 .32 if berry else .25,.3,.83+.16*y)
    elif name=="banana":
        m.sweep([((x,y,0),r,light) for x,y,r,light in
                 [(0,0,.041,.5),(.23,-.065,.095,.8),(.55,0,.13,.92),
                  (.83,.21,.12,.99),(1,.56,.065,1),(1.04,.64,.04,.4)]],"ffffff",11,ref=(0,0,1),soften=True)
    else:
        n = max(12,ribs*4) if len(profile)>5 else 8
        # Smooth the shoulder on large individual fruit. Retain the sharp
        # kernels, tiny berries and the attachment points of strawberry seeds.
        rounded = name in ("hot_chili","carrot","parsnip","turnip","beet","bell_pepper","eggplant","pumpkin","butternut","watermelon",
                           "cabbage","cantaloupe","fig","meyer_lemon","papaya","pear")
        m.profile(O,[(y,r,1) for y,r in profile],"ffffff",max(n,24) if rounded else n,
                  deform=sculpt,soften=rounded)
    if name=="strawberry":
        for i in range(27):
            y = -.74+i*.054
            a,b = next((a,b) for a,b in zip(profile,profile[1:]) if a[0]<=y<=b[0])
            r = a[1]+(b[1]-a[1])*(y-a[0])/(b[0]-a[0])
            bead(m,(r*cos(i*2.4),y,-r*sin(i*2.4)),.047,.068,1,4)
    m.save("crops/"+name)


if __name__ == "__main__":
    (OUT/"crops").mkdir(exist_ok=True)
    flowers()
    plants = json.loads((OUT.parents[1]/"data/plant_looks.json").read_text(encoding="utf8"))
    plants.update(lettuce={},pea={"fruit":{}},marigold={})
    for name, data in plants.items():
        if name != "dragon_fruit":  # triangular succulent stems instead of leaves
            leaf(name,data.get("leaf",{}))
        if any(key in data for key in ("fruit","heart","root","sprouts")):
            produce(name)

