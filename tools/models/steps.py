"""Worn garden flagstones. Regenerate with python tools/models/steps.py."""
from math import cos, sin, tau
from random import Random

from garden_kit import Model, OUT, paint, unit


def slab(index, color, corners, height):
    rng = Random(183 + index)
    rand = rng.uniform
    m = Model()
    uv = []
    normals = {}

    def point(p, tint, wear, tag=0):
        uv.append((wear, tag))
        return m.point(p, tint)

    # Round off a hand-hewn polygon, keeping a few long, nearly straight edges.
    outline = []
    for i in range(corners):
        angle = tau * (i + rand(-.22, .22)) / corners
        radius = rand(.55, .76)
        outline.append((radius*cos(angle), -radius*sin(angle)*rand(.84, 1.0)))
    for cut in (.215, .25, .25):
        outline = [((1-f)*x + f*u, (1-f)*z + f*v)
                   for (x,z),(u,v) in zip(outline,outline[1:]+outline[:1])
                   for f in (cut,1-cut)]
    # A few nicks cross the rim, with a shadow under the raised lip.
    n = len(outline)
    cuts = [rng.randrange(n) for _ in range(4)]
    chips = [max(max(0, 1-min(abs(i-j), n-abs(i-j))/2.4) for j in cuts)
             for i in range(n)]
    tilt = rand(-.025,.025)
    phase = rand(0,tau)
    rim = []
    for i,(x,z) in enumerate(outline):
        a = tau*i/n
        rim.append((.006*sin(4*a+phase) + .003*cos(9*a) + rand(-.002,.002),
                    .98+.037*sin(3*a+phase)+rand(-.025,.025)))
    # The first rings are the dark, uneven earth pressed up around the stone.
    rows = [(1.17,-.047,.85), (1.09,.009,1), (1,.023,.68), (.96,-.12,.52),
            (1,.037,.73), (.994,height-.052,.86), (.972,height-.026,.94),
            (.939,height-.007,1.04), (.899,height,1.065), (.76,height+.004,.99),
            (.47,height+.006,1), (.18,height+.007,1)]
    for row,(scale,h,light) in enumerate(rows):
        ring = []
        for i,(x,z) in enumerate(outline):
            wave,shade = rim[i]
            chip = chips[i]
            soil = row < 3
            bite = chip * (1 if 5 <= row <= 8 else .22 if row == 4 else 0)
            if soil:
                r = scale + rand(-.03,.03)
                y = h + wave
                tint = paint("796246" if row else "978355",light*shade)
            else:
                r = scale - .058*bite
                y = h + x*tilt*scale + wave*scale - .02*bite
                tint = paint(color, light*shade*(1-.19*bite))
            v = point((x*r,y,z*r),tint,(1.0 if row == 0 else .77 if row == 1 else 0) if soil else scale,1 if soil else 0)
            if row >= 9:
                normals[v] = unit((-tilt,1,0))
            ring.append(v)
        if row:
            m.strip(last,ring)
        last = ring
    middle = point((0,height+.008,0),paint(color),0)
    for i in range(n):
        m.faces.append((last[i-1],last[i],middle))

    def pebble(x,z,w,h,base):
        for level,(r,y,shade) in enumerate(((.82,-.029,.56),(1,h*.52,.84),(.68,h,1.06))):
            ring = []
            for i in range(7):
                a = tau*i/7
                size = w*r*rand(.88,1.11)
                ring.append(point((x+size*cos(a),y,z-.79*size*sin(a)),paint(base,shade),0,1))
            if level:
                m.strip(prior,ring)
            prior = ring
        m.cap(prior)

    # Little fans of bent grass interrupt the contact line. Separate blades
    # have a cool foot, a lighter spine and a sunlit tip.
    for j in range(9):
        x,z = outline[int((j+rand(0,.86))*n/9)]
        x,z = x*1.045,z*1.045
        if j%3 == 1:
            for k in range(4):
                pebble(x+rand(-.067,.067),z+rand(-.064,.064),rand(.016,.047),
                       rand(.022,.046),rng.choice(("b69a77","997965","8b825a")))
        else:
            for k in range(rng.randint(5,10)):
                a = rand(0,tau)
                u,v = cos(a),sin(a)
                ox,oz = x+rand(-.052,.052),z+rand(-.052,.052)
                w,h,bend = rand(.009,.021),rand(.075,.174),rand(.035,.118)
                base = rng.choice(("93a84c","a1ad54","7e9847","abb858"))
                for level,(t,width,shade) in enumerate(((0,.56,.42),(.33,1,.75),(.58,.86,.92),(.79,.56,1),(.93,.27,1.08),(1,.04,1.13))):
                    reach = t*t*bend
                    ring = []
                    for side in (-1,1):
                        p = (ox+u*reach-v*w*width*side, t*(h+.025)-.025, oz+v*reach+u*w*width*side)
                        ring.append(point(p,paint(base,shade),t,2))
                    if level:
                        m.faces.extend(((prior[0],prior[1],ring[0]),(ring[0],prior[1],ring[1])))
                    prior = ring
    name = "step" if not index else "step_" + str(index)
    m.save("scenery/"+name,uv=uv,normal_overrides=normals)


def steps():
    for i,spec in enumerate([("baa994",7,.142), ("aea398",6,.127), ("b2a398",8,.151),
                             ("c1ae91",6,.137), ("a7a39f",9,.154), ("bfae98",8,.125),
                             ("b4a692",5,.146), ("bcac99",7,.135)]):
        slab(i,*spec)


if __name__ == "__main__":
    (OUT/"scenery").mkdir(exist_ok=True,parents=True)
    steps()

