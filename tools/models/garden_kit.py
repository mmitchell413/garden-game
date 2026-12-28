"""Regenerate the garden kit with Python 3.10+, no packages required.

All coordinates use Godot's Y-up frame. One mesh per file, with painted
vertex colours so the game can share toon materials and batch the parts.
"""
import json
import struct
from math import cos, sin, pi, tau, sqrt
from pathlib import Path

OUT = Path(__file__).resolve().parents[2] / "assets/models"
X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)
O = (0, 0, 0)


def add(*vs):
    return tuple(map(sum, zip(*vs)))


def mul(v, a):
    return tuple(x * a for x in v)


def sub(a, b):
    return add(a, mul(b, -1))


def cross(a, b):
    x, y, z = a
    u, v, w = b
    return y*w-z*v, z*u-x*w, x*v-y*u


def unit(v):
    return mul(v, 1 / sqrt(sum(x*x for x in v)))


def paint(hex_code, shade=1):
    return tuple(min(1, c / 255 * shade) for c in bytes.fromhex(hex_code))


# UV.x selectors used by markings.gdshaderinc, structures and organic_roof.
MARKINGS = {
    "frog_face": 1, "frog_leg": 3, "dwarf_face": 6, "clover_head": 13, "bunny": 16, "sun": 17, "pumpkin": 18,
    "snowman": 19, "mushroom": 20, "perch_bars": 21,
    "lengthwise": 2, "board": 22, "upright": 23, "stipe": 24, "log_bark": 25, "shingle": 26,
    "plumage": 27, "fuzz": 28, "bare_skin": 29,
    # Grass that stays out of the cottage, and places that snow never reaches.
    "tuft": -1, "sheltered": -2,
}


def finer(rows, steps=3):
    """A turned outline with a smooth curve through all of its rows of numbers."""
    out = []
    for i in range(len(rows)-1):
        a, b, c, d = (rows[min(len(rows)-1, max(0, i+k))] for k in (-1, 0, 1, 2))
        for k in range(steps):
            t = k/steps
            out.append(tuple(.5*(2*q+(r-p)*t+(2*p-5*q+4*r-s)*t*t+(3*q-p-3*r+s)*t**3) for p, q, r, s in zip(a, b, c, d)))
    return out+[tuple(rows[-1])]


class Model:
    def __init__(self):
        self.points, self.colors, self.faces = [], [], []
        self.regions = {}

    def mark(self, region, first=0, scale=1):
        """Tag a complete surface for the markings shader. Never split a triangle."""
        for i in range(first, len(self.points)):
            self.regions[i] = (MARKINGS[region], scale)

    def point(self, p, color):
        self.points.append(p)
        self.colors.append(color)
        return len(self.points) - 1

    def strip(self, a, b):
        for i in range(len(a)):
            self.faces.extend([(a[i-1], a[i], b[i]), (b[i], b[i-1], a[i-1])])

    def cap(self, ring):
        for i in range(2, len(ring)):
            self.faces.append((ring[0], ring[i-1], ring[i]))

    def sweep(self, path, color, n=10, ref=X, deform=None, caps=True, fixed=None, soften=False):
        """Rows are (centre, radius, shade). Carry the frame along a curved path."""
        # Nothing that a gnome can walk up to shows its corners.
        widest = max(row[1] for row in path)
        n = max(n, 22 if widest > .08 else 16 if widest > .04 else 10 if widest > .017 else 0)
        rings = []
        for i, (p, r, shade) in enumerate(path):
            axis = fixed or unit(sub(path[min(i+1, len(path)-1)][0], path[max(i-1, 0)][0]))
            side = unit(cross(axis, ref))
            ref = cross(side, axis)
            ring = []
            for j in range(n):
                t = j * tau / n
                pos = add(p, mul(ref, r*cos(t)), mul(side, r*sin(t)))
                tint = paint(color, shade)
                if deform:
                    pos, tint = deform(pos, t, i, tint)
                ring.append(pos + tint)
            rings.append(ring)
        if soften:
            # One pass of corner cutting along the silhouette, preserving
            # the first and last rings so attachments stay at their anchors.
            rounded = [rings[0]]
            for i in range(1, len(rings)-1):
                for neighbor in (rings[i-1], rings[i+1]):
                    rounded.append([add(mul(p, .76), mul(q, .24))
                                    for p, q in zip(rings[i], neighbor)])
            rings = rounded + [rings[-1]]
        for i, row in enumerate(rings):
            ring = [self.point(v[:3], v[3:]) for v in row]
            if i:
                self.strip(last, ring)
            elif caps:
                self.cap(ring[::-1])
            last = ring
        if caps:
            self.cap(last)

    def profile(self, p, rows, color, n=16, axis=Y, **kw):
        self.sweep([(add(p, mul(axis, h)), r, s) for h, r, s in rows], color, n, fixed=axis, **kw)

    def cord(self, points, radius, color, n=8, ref=X, soften=False):
        self.sweep([(p, radius, 1) for p in points], color, n, ref, soften=soften)

    def save(self, name, *, uv=None, uv2=None, normal_overrides=None):
        if self.regions:
            assert uv is None
            uv = [self.regions.get(i, (0, 0)) for i in range(len(self.points))]
        normals = [O] * len(self.points)
        kept = []
        for face in self.faces:
            a, b, c = (self.points[i] for i in face)
            way = cross(sub(b, a), sub(c, a))
            # Where a surface closes to a point, some of its faces fold to nothing.
            if sum(k*k for k in way) < 1e-18:
                continue
            kept.append(face)
            for i in face:
                normals[i] = add(normals[i], unit(way))
        self.faces = kept
        normals = [n if sum(k*k for k in n) > 1e-12 else Y for n in normals]
        if normal_overrides:
            for index, normal in normal_overrides.items():
                normals[index] = normal
        data, views, accessors = bytearray(), [], []

        def channel(values, size, index=False):
            while len(data) % 4:
                data.append(0)
            start = len(data)
            # Dense horizon meshes can span more than one 16-bit index range.
            fmt, component = ("f", 5126)
            if index:
                fmt, component = ("I", 5125) if len(self.points) > 65535 else ("H", 5123)
            pack = struct.Struct("<" + fmt * size).pack
            for value in values:
                data.extend(pack(*value))
            views.append(dict(buffer=0, byteOffset=start, byteLength=len(data)-start))
            accessors.append(dict(bufferView=len(views)-1, componentType=component,
                                  count=len(values), type="SCALAR" if index else f"VEC{size}"))
            return len(views)-1

        attrs = dict(POSITION=channel(self.points, 3),
                     NORMAL=channel(list(map(unit, normals)), 3),
                     COLOR_0=channel(self.colors, 3))
        if uv is not None:
            assert len(uv) == len(self.points)
            attrs["TEXCOORD_0"] = channel(uv, 2)
        if uv2 is not None:
            assert len(uv2) == len(self.points)
            attrs["TEXCOORD_1"] = channel(uv2, 2)
        accessors[0].update(min=list(map(min, zip(*self.points))), max=list(map(max, zip(*self.points))))
        primitive = dict(attributes=attrs, indices=channel([(v,) for f in self.faces for v in f], 1, True))
        scene = dict(asset=dict(version="2.0"), scene=0, scenes=[dict(nodes=[0])],
                     nodes=[dict(mesh=0, name=name)], meshes=[dict(primitives=[primitive])],
                     buffers=[dict(byteLength=len(data))], bufferViews=views, accessors=accessors)

        def chunk(kind, raw, pad):
            raw += pad * (-len(raw) % 4)
            return struct.pack("<I4s", len(raw), kind) + raw

        chunks = chunk(b"JSON", json.dumps(scene).encode(), b" ") + chunk(b"BIN\0", data, b"\0")
        (OUT / (name + ".glb")).write_bytes(struct.pack("<4sII", b"glTF", 2, 12+len(chunks)) + chunks)
        print(name, len(self.faces), "triangles")


def watering_can():
    m = Model()
    tin, seam, brass = "828c91", "626870", "b18450"
    body = (0, 0, -.065)

    def hammer(p, t, i, color):
        x, y, z = p
        dent = max(0, 1-((t-3.37)/.55)**2-((y+.20)/.105)**2)
        return (x+.012*dent, y, z), mul(color, 1+.069*sin(5*t+.6*y)+.025*cos(t*13)-.16*dent)

    # Continuous rolled lip, dark recessed interior and folded foot.
    m.profile(body, [(-.326,.14,.63),(-.323,.155,.82),(-.31,.157,1.1),(-.303,.15,.86),
                     (-.285,.15,.96),(-.21,.146,1),(-.16,.143,1.04),(-.115,.14,1.09),
                     (-.108,.147,1.22),(-.096,.144,1.26),(-.096,.132,.86),
                     (-.117,.13,.55),(-.256,.13,.36)], tin, 42, deform=hammer)
    for y, r in [(-.285,.152),(-.147,.145)]:
        m.profile(body, [(y-.005,r-.003,.76),(y,r,1.23),(y+.006,r-.003,.93)], tin, 26, caps=False)
    m.profile(body, [(-.205,.125,.65),(-.201,.126,1)], "51727a", 20)
    # Carrying arch centred on the grip, with a turned wooden sleeve.
    m.cord([(0,-.117,.071),(0,-.053,.072),(0,-.015,.056),(0,0,.032),
            (0,0,-.052),(0,-.01,-.12),(0,-.043,-.18),(0,-.109,-.198)], .014, seam, 10, soften=True)
    m.profile(O, [(-.066,.018,.73),(-.06,.022,1),(-.048,.021,.92),
                  (.039,.021,1.1),(.046,.022,.91),(.05,.017,.75)], "a76038", 12, Z)
    m.cord([(0,-.134,.068),(0,-.119,.112),(0,-.117,.145),(0,-.124,.175),
            (0,-.14,.198),(0,-.167,.212),(0,-.196,.217),(0,-.225,.21),
            (0,-.247,.194),(0,-.267,.17),(0,-.28,.136),(0,-.283,.069)], .014, tin, 10, soften=True)
    # Flared socket, tapered spout and perforated rose.
    start = (0,-.251,-.17)
    axis = unit((0,.213,-.315))
    m.profile(start, [(0,.062,.68),(.061,.061,.93),(.067,.057,1.2),(.081,.042,.94),
                      (.31,.021,1),(.33,.024,1.16)], tin, 14, axis)
    m.profile(start, [(.321,.024,.64),(.335,.032,.91),(.374,.067,1),(.385,.073,1.15),
                      (.39,.073,1.24),(.393,.069,1.12),(.394,.061,.85)], brass, 32, axis)
    for count, radius in [(1,0),(7,.022),(14,.046)]:
        for i in range(count):
            t = tau*i/count
            at = add(start, mul(X, radius*cos(t)), mul(cross(axis,X), radius*sin(t)))
            m.profile(at, [(.393,.005,1),(.395,.005,1)], "473c36", 5, axis)
    for side in [-1, 1]:
        for height in [-.13,-.263]:
            m.profile((0,height,-.065), [(.135,.012,.6),(.148,.012,1),(.153,.007,1.2)],
                      brass, 8, mul(X,side), ref=Y)
    m.save("watering_can")

def hands():
    m = Model()
    # Pale ribs pick up the player's coat tint in the shader.
    def knit(p, t, i, color):
        rib = cos(20*t + .25*i) if i < 6 else sin(6*t+i*.6)
        return add(p, (.002*rib*cos(t),.002*rib*sin(t),.004*sin(t*3+.7*i) if i>=6 else 0)), mul(color, .915+.085*rib)

    m.profile(O, [(0,.041,.72),(.005,.052,1),(.011,.055,1.12),(.041,.052,1.05),
                  (.046,.055,1.12),(.052,.05,.75),(.056,.047,.74),(.067,.06,.94),
                  (.091,.064,1.04),(.1,.062,.95),(.105,.056,.77),(.123,.065,.94),
                  (.162,.074,.98),(.21,.078,.99),(.255,.079,1),(.283,.077,1),
                  (.309,.069,.98),(.331,.052,.95),(.347,.028,.94),(.352,.006,.92)],
              "ededde", 48, Z, deform=knit, soften=True)
    # Ease shoulder normals toward the coat at the join. Retain the
    # direction of the sleeve axis when the character reaches forward.
    shoulder = {}
    for index,(x,y,z) in enumerate(m.points):
        if z > .205:
            blend = min(1,(z-.205)/.065)
            shoulder[index] = (x,y*(1-.2*blend),(z-.248)*.86*blend-.009*(1-blend))
    m.save("sleeve", normal_overrides=shoulder)
    leather, thread = "b77e49", "f2cf8b"
    # One continuous curled glove. A closed section turns around the handle
    # axis, from the bore over the knuckles and back around the little finger.
    m = Model()
    section = [(-.055,.035),(-.053,.043),(-.049,.048)]
    section += [(i*.003,.054-.005*(i/15)**2) for i in range(-15,16)]
    section += [(.049,.047),(.054,.041),(.056,.033),(.054,.028),
                (.049,.024),(.041,.022),(0,.021),(-.041,.022),(-.05,.025),(-.054,.029)]
    rings = []
    for j,(z,r) in enumerate(section):
        ring = []
        for i in range(48):
            a = tau*i/48
            x,y = cos(a),sin(a)
            back = max(0,x)**2
            fingers = ((1-x)*.5)**1.4
            shell = min(1,max(0,(r-.028)/.018))
            groove = (.5+.5*cos(tau*(z/.027+.07*y)))**3 * fingers * shell
            # Sweep the thumb pad diagonally over the curled fingers.
            pad = max(0,-.89*x-.45*y)**5
            thumb = pad * max(0,1-((z-.034+.022*y)/.029)**2)**2 * shell
            radius = r + shell*(.006*back+.003*y) - .005*groove + .019*thumb
            pos = (radius*x, radius*y-.005*back*shell, z+.009*thumb)
            shade = .69+.31*shell+.065*y-.18*groove+.095*thumb
            ring.append(m.point(pos,paint(leather,shade)))
        rings.append(ring)
    for j,ring in enumerate(rings):
        m.strip(rings[j-1],ring)
    # The heel fills the transition from curled fingers to the knitted cuff.
    m.sweep([((.016,-.011,0),.038,.91),((.035,-.025,-.012),.047,1),
             ((.049,-.035,-.023),.044,.91),((.058,-.041,-.029),.038,.74)],
            leather,24,Z,soften=True)
    # Oppose the fingers with a distinct padded thumb across the index finger.
    # Three raised seams run over the back of the knuckles, as on any good work glove.
    for z in (-.027, 0, .027):
        seam = []
        for i in range(9):
            a = -.75+1.5*i/8
            r = .054-.005*(z/.045)**2+.006*max(0, cos(a))**2+.003*sin(a)+.0022
            seam.append((r*cos(a), r*sin(a), z+.001*sin(9*a)))
        m.cord(seam, .0019, "d9a266", 6, Z, soften=True)
    m.sweep([((.031,-.028,.001),.024,.84),((.014,-.047,.023),.027,.98),
             ((-.014,-.053,.038),.023,1.05),((-.041,-.042,.042),.021,1.08),
             ((-.057,-.019,.032),.019,1),((-.059,-.006,.025),.014,.96),
             ((-.0585,-.0005,.022),.0105,.92),((-.058,.004,.0205),.004,.86)],leather,24,Z,soften=True)
    m.save("grip")

    # Relaxed hand. The fingertips curl inward, with a single continuous
    # palm and a thumb ridge that runs diagonally across the inside.
    m = Model()
    def relaxed(p,t,i,color):
        x,y,z = p
        curl = max(0,-y/.068)
        fingers = min(1,curl*1.8)
        # Keep the back of the glove broad and roll the fingertips under it.
        fold = (.5+.5*cos(tau*(z/.027+.09*sin(t)+.085*curl)))**4
        groove = fold*fingers*(.35+.65*min(1,curl*1.65))
        thumb = max(0,-cos(t+.84))**6 * max(0,1-((y+.003+z*.32)/.048)**2)**2
        x = x*(.77-.115*groove)+.015-.035*curl*curl-.027*thumb
        return (x,y+.008*groove+.011*fingers*(z/.055)**2,z-.013*thumb),mul(color,1-.215*groove+.08*thumb)
    m.profile(O,[(-.068,.009,.8),(-.064,.031,.9),(-.055,.046,1),
                 (-.037,.054,.99),(-.014,.057,1.02),(.009,.055,1),
                 (.029,.049,.96),(.046,.042,.86),(.059,.036,.78)],
              leather,64,deform=relaxed,soften=True)
    m.save("gnome_hand")

    # Open palm for the first-person wave.
    m = Model()
    def palm(p, t, i, color):
        x, y, z = p
        return (x,y,z*.55), color

    m.profile(O, [(-.052,.023,.74),(-.038,.045,.9),(-.012,.055,1),
                  (.023,.056,1.02),(.042,.047,1.08),(.048,.03,.94)], leather, 40, deform=palm, soften=True)
    for i, length in enumerate([.078,.088,.082,.065]):
        z = (i-1.5)*.027
        # Padded between the joints, with a soft fold at each and a round tip.
        tip = .037+length
        path = []
        for k, (t, r, shade) in enumerate(((0,1.15,.95),(.18,1.1,1),(.36,1.06,1),(.42,.98,.86),(.48,1.05,1),(.62,1.03,1.04),
                                           (.69,.96,.88),(.75,1.01,1.03),(.86,.95,1.06),(.93,.79,1.08),(.98,.48,1.1),(1,.14,1.1))):
            path.append(((z*(1+.29*t), .025+(tip-.025)*t, .009*t*t), .0148*r, shade))
        m.sweep(path, leather, 20, Z, soften=True)
    thumb = [((-.026,-.022,0),.021,.93),((-.044,-.011,.002),.0205,.98),((-.058,.002,.004),.019,1),((-.066,.012,.0055),.0168,.88),
             ((-.071,.02,.007),.0178,1.02),((-.078,.033,.009),.0165,1.06),((-.081,.041,.01),.0125,1.08),((-.0825,.046,.0105),.006,1.1)]
    m.sweep(thumb, leather, 20, Z, soften=True)
    # The palm is a second piece of paler leather, sewn on.
    m.sweep([((.004,-.026,.024),.006,.95),((.004,-.018,.0275),.024,1),((.004,.004,.0292),.034,1.03),((.004,.022,.0285),.03,1.03),((.004,.034,.026),.008,1)],
            "cf9763", 26, X, deform=lambda p, a, i, c: ((p[0], p[1], .0245+(p[2]-.0275)*.16+.0035*sin(pi*i/4)), c), soften=True)
    for i in range(20):
        t = i*pi/10
        def stitch(a):
            return (.049*cos(a),-.026,.027*sin(a))
        m.cord([stitch(t),stitch(t+.16)],.0017,thread,5,Y)
    m.save("wave")


def crops():
    m = Model()
    def shoulder(p, t, i, color):
        x,y,z = p
        return (x+.09*y*y,y,z*(.96+.025*cos(t*3))), mul(color,1+.045*sin(t*5))
    m.profile(O, [(-1.6,.025,1),(-1.18,.13,.94),(-.89,.44,.85),(-.63,.77,.8),
                  (-.31,.956,.9),(.08,1,.99),(.41,.925,1),(.71,.749,1.04),
                  (.873,.44,1.09),(.906,.25,1.02),(.858,.13,.82),(.89,.08,.72)],
              "ffffff", 28, soften=True, deform=shoulder)
    m.save("radish")
    m = Model()
    def lobes(p, t, i, color):
        x,y,z = p
        groove = (.5+.5*cos(6*t+.13*i))**3
        pinch = 1-groove*(.014+.064*y*y)
        return (x*pinch,y*(1-.05*groove),z*pinch), mul(color,1-.041*groove)
    m.profile(O, [(-.86,.12,.67),(-.895,.32,.8),(-.83,.52,.85),(-.66,.79,.91),
                  (-.34,.979,.95),(.05,1.04,1),(.41,.983,1.03),(.71,.79,1.04),
                  (.86,.54,1.06),(.91,.35,1),(.84,.2,.84),(.76,.09,.65)],
              "ffffff", 32, soften=True, deform=lobes)
    m.save("tomato")
    m = Model()
    for i in range(5):
        t = i*tau/5
        out = (cos(t),0,sin(t))
        side = cross(Y,out)
        for j,(r,h,w) in enumerate([(.02,.83,.085),(.24,1.055,.212),(.44,1.112,.174),
                                    (.64,1.052,.138),(.78,.93,.107),
                                    (.88,.78+.11*sin(i*2),.065),(.97,.59+.19*sin(i*2),.009)]):
            # Thin diamond cross section with a raised central vein.
            p = add(mul(out,r),mul(Y,h))
            ring = [m.point(add(p,mul(side,a*w),mul(Y,b*w)),paint("69803a",s))
                    for a,b,s in [(1,0,1),(0,.47,1.31),(-1,0,1),(0,-.18,.78)]]
            if j:
                m.strip(last,ring)
            else:
                m.cap(ring[::-1])
            last = ring
        m.cap(last)
    m.profile(O, [(.75,.116,.8),(.94,.105,1),(1.05,.08,1.14)], "69853e", 8)
    m.save("calyx")

def beds():
    # Normalized length and height. Keep the rail thickness fixed in game.
    for post in [False, True]:
        m = Model()
        rows = [(-.5,.9),(-.46,1),(.38,1),(.46,.97),(.5,.76)] if post else [
            (-.5,.9),(-.49,1),(-.34,.99),(-.23,.974),(-.11,.976),(.04,1),(.21,.99),(.34,.97),(.49,1),(.5,.92)]
        for j,(u,scale) in enumerate(rows):
            ring = []
            corners = [(.5,.36,.98),(.38,.5,1.09),(.25,.5,1.05),(-.24,.5,1),(-.36,.5,1),(-.5,.38,.85),
                              (-.5,-.38,.78),(-.36,-.5,.94),(-.23,-.5,.99),(.23,-.5,1.04),(.38,-.5,1.06),(.5,-.36,1)]
            ring_points = []
            for start,end in zip(corners,corners[1:]+corners[:1]):
                for t in (.18,.82):
                    ring_points.append(tuple(x*(1-t)+y*t for x,y in zip(start,end)))
            for a,b,shade in ring_points:
                a,b = a*scale,b*scale
                if post:
                    p = (a+.025*u,u+.026*a,-b+.04*u)
                else:
                    p = (u,a+.03*sin(6*u+.4)+.011*sin(14*u)+.02*b,b+.084*cos(4.7*u))
                ring.append(m.point(p, paint("ece0c9",shade*(.94+.034*cos(7*u)+.19*(u if post else a)))))
            if j:
                m.strip(last,ring)
            else:
                m.cap(ring[::-1])
            last = ring
        m.cap(last)
        if post:
            for y in [-.21,.17]:
                for axis in [X,Z]:
                    m.profile((0,y,0),[(.42,.108,.48),(.506,.105,.55),(.512,.087,.76),(.54,.084,1.19),(.55,.067,.99)],
                              "95603c", 12, axis, ref=Y)
        m.save("oak_post" if post else "oak_board")


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True, parents=True)
    watering_can()
    hands()
    crops()
    beds()
