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


def leaf(name, spec):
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
            samples = [(i+f,w*(1-f)+widths[i+1]*f) for i,w in enumerate(widths[:-1])
                       for f in (.18,.82)]
            samples = [(0,widths[0])] + samples[1:-1] + [(len(widths)-1,widths[-1])]
        for i,w in samples:
            t = i/(len(widths)-1)
            row = []
            for u in edges:
                side = u*w*.5
                wave = ruffle*sin(i*1.82+phase+u*2)*(.22+.78*t)
                ridge = .032*(1-t) if not u else 0
                lift = w*(ridge + .5*u*u*cup + u*u*wave + .062*u*sin(t*5+phase))
                if not fine:
                    lift += w*(.055*u*u*sin(pi*t) - .059*u**4*t + .018*u*sin(8*t+phase))
                    veins.append((t, u*.5+.5))
                # A broken gold-green rim, a shaded throat and a raised midrib.
                light = .58 + .32*t + .047*sin(phase+i*1.4+u)
                if abs(u)==1:
                    light += .09
                if not u:
                    light = .9 if not fine else .82
                z = side*(1+.075*sin(i*1.7+phase+u)) + .035*sin(pi*t)*cos(phase)
                x = t - (.12*u*u*w if form=="heart" else .028*u*u*w)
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
    "bell_pepper":[(-.9,.14),(-1,.58),(-.83,.79),(-.48,.84),(.38,1),(.75,.96),(.97,.64),(.8,.19)],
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
    if name in ("pea","pole_bean","bush_bean"):
        profile = [(-1,.06)]+[(i/8,.97 if i%3==0 else .74) for i in range(-7,8)]+[(1,.18)]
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
                  (.83,.21,.12,.99),(1,.56,.065,1),(1.04,.64,.04,.4)]],"ffffff",7,ref=(0,0,1))
    else:
        n = max(12,ribs*4) if len(profile)>5 else 8
        m.profile(O,[(y,r,1) for y,r in profile],"ffffff",n,deform=sculpt)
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
    plants.update(lettuce={"leaf":{"ruffle":.035,"cup":.32}},pea={"fruit":{}},marigold={})
    for name, data in plants.items():
        if name != "dragon_fruit":  # triangular succulent stems instead of leaves
            leaf(name,data.get("leaf",{}))
        if any(key in data for key in ("fruit","heart","root","sprouts")):
            produce(name)

