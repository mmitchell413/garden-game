"""Run with python -B tools/models/field_guide.py. Order is part of the save format."""
import json
from math import sin, cos
from garden_kit import paint, Model, OUT, O, Y, Z
from wildlife import robin, plume, oval, butterfly_wing, save, CREAM, INK
from fishing import fish

from field_species import BIRDS, BUTTERFLIES, BUGS, FISH, rows


def moth(wing, i, base, accent):
    pattern = [4,7,7,7,7,8,7,7,4,8][i]
    butterfly_wing(wing,base,accent,[1.06,.85,.95,.86,1,.94,1.19,.89,1.12,1.15][i],pattern)
    for k,(x,y,z) in enumerate(wing.points):
        u,v = wing.regions[k]
        fore = v>0
        t = (u-10)/.8+.5
        s = abs(v)-4*(pattern+1)
        color = base
        if i==0 and fore and s<-.72:
            color="884451"
        if i==1 and .24<t<.76:
            color=accent
        if i==2 and fore and s>-.73 and not (t>.73 and abs(s)<.42):
            color=accent
        if i in (3,7) and (round(t*11)+round(s*7))%5==0:
            color="42333a"
        if i==4:
            if fore:
                color=CREAM if abs(s+.38*sin(t*15))<.24 or .42<t<.5 else accent
            elif abs(sin(s*6)*sin(t*8))>.54:
                color=INK
        if i==6 and fore and abs(s+t-.58)>.24 and s>-.68:
            color=accent
        if i==7 and .42<t<.5:
            color=accent
        if i==9 and .49<t<.74:
            color=accent
        wing.colors[k]=paint(color,(.88 if not fore else .98)+.07*t)
        wing.points[k]=(x,y,z*.90 if fore else z*1.09)
    if i==0:
        plume(wing,(.083,.012,.112),(.121,.021,.245),.017,base,Y,.16)


# Five pigment bands from collar to tail. A single colour gives a solid abdomen.
def bee_body(body,i,base):
    black, ivory, rust = "302931","fff3dd","de5523"
    bands = [
        [base,black,base,black,base,black,base,black],
        [base], [black,black,black,black,rust], [base], ["bd5221","bd5221","e68740"],
        ["b27638",black,base,black,base,black,base,black,base],
        [base,black,base,base,black,ivory], [base],
        [base,base,black,black,ivory], [base,black,base,black,rust,rust]
    ][i-10]
    radius = .055 if i in (12,16,17,18,19) else .045
    def band(p,a,j,tint):
        index = min(len(bands)-1,int(j*len(bands)/32))
        return p,paint(bands[index],.92+.12*cos(a))
    body.profile(O,[(-.061+.149*j/32,radius*(1-((j-14)/19)**2)**.6,1)
                 for j in range(33)],base,22,axis=Z,deform=band)


def insect(i, base, accent):
    name = "bug_" + str(i)
    wing = Model()
    if i < 10:
        moth(wing,i,base,accent)
        save(wing,name+"_wing")
        return "butterfly"
    bee = i < 20
    body = Model()
    if bee:
        bee_body(body,i,base)
        body.mark("fuzz")
    else:
        oval(body,O,(.033,.033,.063),"75513b" if i in (21,28,29) else base,18)
        for k in range(7):
            r = (.024 if i in (21,27) else .015)-.0009*k
            color = "519dd1" if i==22 else base
            if i==26:
                color=INK
            oval(body,(0,.004*k,.05+k*.028),(r,r,.019),color)
            oval(body,(0,.004*k,.052+k*.028),(r+.001,r+.001,.004),base if i==26 else "584039")
            if i==21:
                for side in (-1,1):
                    oval(body,(side*r,.004*k,.05+k*.028),(.004,.006,.008),"ffce58")
    first = len(body.points)
    oval(body,(0,0,-.063),(.035,)*3,INK,20)
    body.mark("insect_head",first,.035)
    for side in (-1,1):
        body.cord([(side*.012,.02,-.071),(side*.032,.051,-.085)],.003,INK,6)
        for j in range(3):
            z = -.04+.027*j
            body.cord([(0,0,z),(side*.045,-.045,z),(side*.058,-.068,z+.012)],.003,INK,6)
        if bee:
            oval(body,(side*.046,-.046,.018),(.012,.017,.013), "ffbc41")
    for z in ((.025,.09) if bee else (-.042,.085)):
        reach = (.114 if bee else .182)+.006*(i%4)
        start = len(wing.points)
        plume(wing,O,(reach,0,z),.036 if bee else .028,accent,Y,.11)
        for k in range(start,len(wing.points)):
            t = wing.points[k][0]/reach
            if (i==28 and t<.51) or (i==29 and (t<.23 or .42<t<.65 or t>.87)) or (i==21 and t<.28):
                wing.colors[k] = paint("534048")
        plume(wing,O,(reach*.94,.005,z*.94),.005,CREAM)
        if i not in (28,29):
            plume(wing,(reach*.69,.007,z*.69),(reach*.91,.007,z*.91),.009,base)
    save(body,name)
    save(wing,name+"_wing")
    return name


def models(names, folder="wildlife"):
    lines = [f'\tpreload("res://assets/models/{folder}/{n}.glb"),' for n in names]
    return "[\n"+"\n".join(lines)+"\n]"


def generate():
    birds, bugs, pond = map(rows,(BIRDS,BUGS,FISH))
    for i,row in enumerate(birds):
        robin(f"bird_{i}",*row[2:])
    bodies = [insect(i,*row[2:]) for i,row in enumerate(bugs)]
    ids = [row[0] for row in pond]
    assert len(set(ids)) == len(ids)
    for key,_,_,body,fin,h,form,_,_,pattern in pond:
        fish(key,body,fin,float(h),pattern,int(form))
    butterflies = rows(BUTTERFLIES)
    for pattern,(_,_,base,accent,name) in enumerate(butterflies,1):
        wing = Model()
        butterfly_wing(wing,base,accent,[1,.94,1.02,1.13,.91,1.05][pattern-1],pattern)
        save(wing,"wing_"+name)
    out = ["extends RefCounted", "## Generated by tools/models/field_guide.py. Append entries to preserve saved discoveries."]
    for group,items in (("BIRD",birds),("BUG",butterflies+bugs),("FISH",[row[1:] for row in pond])):
        for j,field in enumerate(("NAMES","SCIENTIFIC","COLORS")):
            out.append(f"const {group}_{field} := "+json.dumps([r[j] for r in items]))
    for kind,suffix in (("BODIES",""),("HEADS","_head"),("WINGS","_wing")):
        out.append(f"const BIRD_{kind} := "+models([f"bird_{i}{suffix}" for i in range(len(birds))]))
    out.append("const BUG_BODIES := "+models(bodies))
    out.append("const BUG_WINGS := "+models([f"bug_{i}_wing" for i in range(len(bugs))]))
    out.append("const BUG_IDS := "+json.dumps([f"bug_{i}" for i in range(len(bugs))]))
    out.append("const FISH_IDS := "+json.dumps(ids))
    out.append("const MIN_CM := "+json.dumps([int(r[7]) for r in pond]))
    out.append("const MAX_CM := "+json.dumps([int(r[8]) for r in pond]))
    out.append("const FISH_MODELS := "+models(["fish_"+n for n in ids],"structures"))
    (OUT.parents[1]/"src/garden/field_guide.gd").write_text("\n".join(out)+"\n",newline="\n")


if __name__ == "__main__":
    generate()
