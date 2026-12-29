"""Rebuild the path surfaces and little ground clusters with python tools/models/landscape.py."""
from math import atan2, cos, sin, tau, pi
from random import Random
import struct
import zlib

from garden_kit import Model, OUT, paint, Z

rng = Random(123)
rand = rng.uniform


def save(m, name):
    m.save("landscape/" + name)


# A shared two-channel contact mask for the ground beneath each rotated tile.
RES = 384
shade = bytearray(RES * RES * 3)


def footprint(channel, x, z, a, b, angle):
    scale = RES / 1.6
    cx, cz = RES/2+x*scale, RES/2+z*scale
    reach = int(max(a,b)*scale*1.55)+1
    c, s = cos(angle)/scale, sin(angle)/scale
    for j in range(max(0,int(cz)-reach),min(RES,int(cz)+reach+1)):
        for i in range(max(0,int(cx)-reach),min(RES,int(cx)+reach+1)):
            dx,dz = i+.5-cx,j+.5-cz
            u,v = (dx*c-dz*s)/a, (dx*s+dz*c)/b
            d = u*u+v*v if channel==0 else (u**4+v**4)**.5
            if d < 2.25:
                k = (j*RES+i)*3+channel
                shade[k] = max(shade[k], min(255,round(255*((2.25-d)/1.72)**2)))


def save_contacts():
    def chunk(kind,data):
        return struct.pack(">I",len(data))+kind+data+struct.pack(">I",zlib.crc32(kind+data))
    header = struct.pack(">IIBBBBB",RES,RES,8,2,0,0,0)
    rows = b"".join(b"\0"+shade[i:i+RES*3] for i in range(0,len(shade),RES*3))
    (OUT/"landscape"/"contacts.png").write_bytes(
        b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",header)+chunk(b"IDAT",zlib.compress(rows))+chunk(b"IEND",b""))


def rounded(row):
    # Corner cutting in position and pigment together, including the seam.
    return [tuple(.73*x+.27*y for x,y in zip(p,q))
            for i,p in enumerate(row) for q in (row[i-1],row[(i+1)%len(row)])]


def worn(m, x, z, a, b, h, color, angle, brick=False, pebble=False):
    # The foot disappears into the terrain, with a dark contact line and a
    # warm rolled lip. Each corner keeps its own wear through all the rings.
    outline = []
    if brick:
        for i, (sx, sz) in enumerate(((1,1),(-1,1),(-1,-1),(1,-1))):
            r = rand(.019,.042)
            for j in range(4):
                t = (i+j/3)*pi/2
                outline.append((sx*(a-r)+r*cos(t), sz*(b-r)+r*sin(t)))
    else:
        for i in range(7):
            t = (i+rand(-.14,.14))*tau/7
            outline.append((a*cos(t)*rand(.81,1.17), b*sin(t)*rand(.84,1.17)))
    rows = [(-.018,0,.45),(.008,0,.69),(h-.009,.004,.99),(h,.016,1.07)] if brick else [
        (-.014,b*.28,.48),(.004,0,.72),(h*.84,b*.17,1),(h,b*.53,1.09)]
    cage = []
    for y,inset,light in rows:
        ring = []
        for u,v in outline:
            dx,dz = u*(1-inset/a), v*(1-inset/b)
            p = (x+dx*cos(angle)-dz*sin(angle), y+rand(-.003,.003), z-dx*sin(angle)-dz*cos(angle))
            ring.append(p + paint(color,light*rand(.93,1.04)))
        cage.append(ring)
    if pebble:
        footprint(0,x,z,a,b,angle)
        # Keep buried feet but roll the shoulder into a shallow dome.
        cage = [rounded(row) for row in cage]
        lower,upper = cage[1:3]
        blend = []
        for low,high in zip(lower,upper):
            px,py,pz,r,g,blue = ((l+u)*.5 for l,u in zip(low,high))
            blend.append((x+(px-x)*1.065,py,z+(pz-z)*1.065,r,g,blue))
        cage.insert(2,blend)
        # Average neighbouring arcs to ease unevenly spaced rim vertices.
        for j,row in enumerate(cage):
            cage[j] = [tuple(.52*c+.24*(l+r) for l,c,r in zip(row[i-1],p,row[(i+1)%len(row)]))
                       for i,p in enumerate(row)]
    for level,row in enumerate(cage):
        ring = [m.point(p[:3],p[3:]) for p in row]
        if level:
            m.strip(last,ring)
        last = ring
    if pebble:
        crown = m.point((x,h*1.09,z),paint(color,1.08))
        for i in range(len(last)):
            m.faces.append((last[i-1],last[i],crown))
    else:
        m.cap(last)


def brickwork():
    m = Model()
    for row in range(8):
        widths = [2,2,2,2] if row%2==0 else [1,2,2,2,1]
        left = -.8
        for width in widths:
            x = left+width*.1
            color = rng.choice(("ab6045","b97252","a76249","b8674e","9b5846","c47e58"))
            worn(m,x,row*.2-.7,width*.1-.006,.094,rand(.032,.047),color,rand(-.014,.014),True)
            left += .2*width
    save(m,"brick")


def settle(placed, x, z, a, b, angle):
    # Sample along each chip's spine. Keep the original position whenever
    # possible, and try nearby gaps before letting two pieces intersect.
    ux, uz = (a-b)*cos(angle), -(a-b)*sin(angle)
    best = -1
    for i in range(24):
        reach = .029*i**.5
        px = min(.79-a, max(a-.79, x+reach*cos(i*2.4)))
        pz = min(.79-a, max(a-.79, z+reach*sin(i*2.4)))
        spine = [(px+t*ux,pz+t*uz) for t in (-1,0,1)]
        room = 1
        for ox,oz,length,radius,other in placed:
            if abs(ox-px) > a+length or abs(oz-pz) > a+length:
                continue
            limit = (radius+b)**2
            for dx,dz in spine:
                for cx,cz in other:
                    room = min(room, ((cx-dx)**2+(cz-dz)**2)/limit)
            if room <= best:
                break
        if room > best:
            best,choice = room,(px,pz,a,b,spine)
        if room >= .93:
            break
    placed.append(choice)
    return choice[:2]


def gravel():
    m = Model()
    placed = []
    for i in range(263):
        size = rand(.018,.063)
        x,z,b,h = rand(-.751,.751),rand(-.751,.751),size*rand(.57,1),size*rand(.41,.76)
        color = rng.choice(("c3ac90","b89a82","ac9c8d","d4c1a6","9c8a7d","b9a796"))
        angle = rand(0,tau)
        x,z = settle(placed,x,z,size,b,angle)
        worn(m,x,z,size,b,h,color,angle,pebble=True)
    save(m,"gravel")


def mulch():
    m = Model()
    uv = []
    placed = []
    for i in range(167):
        x,z = rand(-.734,.734),rand(-.734,.734)
        length,width = rand(.038,.123),rand(.016,.052)
        angle = rand(0,tau)
        color = rng.choice(("865338","75462e","996447","684536","925937","704730"))
        h = rand(.009,.028)
        curl = rand(.002,.017)
        width = min(width,length)
        widths = [width*rand(.4,.85) if j in (0,4) else width*rand(.81,1.13) for j in range(5)]
        x,z = settle(placed,x,z,length,width,-angle)
        footprint(1,x,z,length,width,-angle)
        # Ease the broken ends in both width and height, retaining the curl.
        for j,t in enumerate((-1,-.973,-.9,-.75,-.46,0,.46,.75,.9,.973,1)):
            pos = (t+1)*2
            k = min(3,int(pos))
            w = widths[k]+(widths[k+1]-widths[k])*(pos-k)
            tip = 1-(1-abs(t)**5)**.5
            ring = []
            for side,level,light in ((-1,-1,.55),(-1,.3,.74),(-.92,.73,.89),(-.64,.94,1.07),
                                      (-.16,1.05,1.12),(.62,.92,1),(.92,.71,.9),(1,.31,.74),(1,-1,.53)):
                u = t*length + side*width*.21
                v = side*w*(1-.72*tip) + t*t*.32*width
                y = -.016 if level < 0 else h*level*(1-.86*tip)+curl*t*t*.62
                p = (x+u*cos(angle)-v*sin(angle),y,z+u*sin(angle)+v*cos(angle))
                ring.append(m.point(p,paint(color,light*(1-.17*tip))))
                uv.append((t*.5+.5,side*.5+.5))
            if j:
                m.strip(last,ring)
            else:
                m.cap(ring[::-1])
            last = ring
        m.cap(last)
    m.save("landscape/bark",uv=uv)


def drift():
    m = Model()
    for i in range(10):
        r = rand(.017,.062)
        worn(m,rand(-.21,.21),rand(-.14,.14),r,r*.72,r*.73,
             rng.choice(("af957b","b6a595","9b8367","b49a80")),rand(0,tau))
    save(m,"shingle")
    m = Model()
    m.cord([(-.22,.012,-.035),(-.07,.024,.013),(.06,.017,.008),(.19,.011,.058)],.012,"835339",6,Z,True)
    m.cord([(.035,.017,.008),(.085,.015,-.067)],.007,"9c6942",5,Z)
    for i in range(5):
        x,z = rand(-.22,.22),rand(-.18,.18)
        angle = rand(0,tau)
        color = rng.choice(("bc8341","b99442","ae6040","96813a","bfa959"))
        for j,t in enumerate((-1,-.6,-.15,.62,1)):
            row = []
            for side in (-1,0,1):
                u,v = .114*t,.053*side*(1-.98*t*t)
                y = .013+.026*t*t+.016*abs(side)*(1-t*t)
                row.append(m.point((x+u*cos(angle)-v*sin(angle),y,z+u*sin(angle)+v*cos(angle)),
                                   paint(color,1.16 if not side else .87)))
            if j:
                for k in (0,1):
                    m.faces.extend([(last[k],last[k+1],row[k]),(row[k],last[k+1],row[k+1])])
            last = row
    save(m,"litter")
    m = Model()
    for i in range(23):
        angle = rand(0,tau)
        reach,h = rand(.06,.27),rand(.15,.43)
        ox,oz = rand(-.08,.08),rand(-.08,.08)
        color = rng.choice(("819446","859e52","9fa744","617e44"))
        for j in range(6):
            t = j/5
            width = .023*(1-.98*t**3)
            row = []
            for side in (-1,1):
                x,z = t*t*reach,width*side
                p = (ox+x*cos(angle)-z*sin(angle),t*(h+.11)-.11,oz+x*sin(angle)+z*cos(angle))
                row.append(m.point(p,paint(color,.48+.71*t)))
            if j:
                m.faces.extend([(last[0],last[1],row[0]),(row[0],last[1],row[1])])
            last = row
    save(m,"sedge")


# --- Laid paths ----------------------------------------------------------------------------
# Each keeps its own dice, so that the older surfaces above stay as they were. UV.x is how near a
# point is to the rim of its stone, and UV.y tells the stones apart. Boards keep their grain there.

def inset(outline, far):
    """A convex outline, drawn in by "far" on every side."""
    out = outline
    count = len(outline)
    area = sum(outline[i-1][0]*outline[i][1]-outline[i][0]*outline[i-1][1] for i in range(count))
    for i in range(count):
        (ax, az), (bx, bz) = outline[i-1], outline[i]
        long = ((bx-ax)**2+(bz-az)**2)**.5
        if long < 1e-6:
            continue
        nx, nz = (az-bz)/long, (bx-ax)/long
        if area < 0:
            nx, nz = -nx, -nz
        deep = lambda p: (p[0]-ax)*nx+(p[1]-az)*nz-far
        kept = []
        for j in range(len(out)):
            a, b = out[j-1], out[j]
            da, db = deep(a), deep(b)
            if (da < 0) != (db < 0):
                t = da/(da-db)
                kept.append((a[0]+t*(b[0]-a[0]), a[1]+t*(b[1]-a[1])))
            if db >= 0:
                kept.append(b)
        out = kept
    return out


def laid(m, uv, outline, gap, soft, rows, color, dice, bump=0.0, seed=0.0, arc=4):
    """One stone or tile with rounded corners. Rows are (height, how far in from the rim, shade)."""
    core = inset(outline, gap+soft)
    clean = [p for i, p in enumerate(core) if abs(p[0]-core[i-1][0])+abs(p[1]-core[i-1][1]) > .004]
    if len(clean) < 3:
        return
    if sum(clean[i-1][0]*clean[i][1]-clean[i][0]*clean[i-1][1] for i in range(len(clean))) < 0:
        clean.reverse()
    cx, cz = sum(p[0] for p in clean)/len(clean), sum(p[1] for p in clean)/len(clean)
    spots = []
    for i, (x, z) in enumerate(clean):
        (ax, az), (bx, bz) = clean[i-1], clean[(i+1) % len(clean)]
        first = atan2(-(x-ax), z-az)
        last = atan2(-(bx-x), bz-z)
        while last < first-1e-6:
            last += tau
        wear = dice.uniform(-.25, .25)
        for j in range(arc):
            t = first+(last-first)*j/(arc-1)
            spots.append((x, z, cos(t), sin(t), 1+wear*sin(pi*j/(arc-1)), dice.uniform(-1, 1)))
    before = None
    for y, deep, shade in rows:
        ring = []
        for x, z, dx, dz, wear, lift in spots:
            k = soft*wear-deep
            px, pz = (x+dx*k, z+dz*k)
            if deep > soft:
                # Past the corners, draw in towards the middle.
                t = min(.96, (deep-soft)/max(.02, ((x-cx)**2+(z-cz)**2)**.5))
                px, pz = x+(cx-x)*t, z+(cz-z)*t
            # Only the rim is uneven. The face stays smooth, or it would show rays from its middle.
            rough = lift*max(0, 1-deep/soft)
            ring.append(m.point((px, y+bump*rough*(y > .012), pz), paint(color, shade*(1+.05*rough))))
            uv.append((max(0., 1-deep/.09), seed))
        if before:
            m.strip(ring, before)
        before = ring
    top = m.point((cx, rows[-1][0]*1.01, cz), paint(color, rows[-1][2]*1.02))
    uv.append((0., seed))
    for i in range(len(before)):
        m.faces.append((before[i], before[i-1], top))


def box(x, z, w, d):
    return [(x, z), (x+w, z), (x+w, z+d), (x, z+d)]


def flagstones():
    """Dressed slabs of different sizes that share their straight joints."""
    dice = Random(41)
    sizes = [(3, 3), (3, 2), (2, 3), (2, 2), (4, 2), (2, 4), (3, 4), (4, 3)]

    def fill(taken, found):
        free = next(((i, j) for j in range(8) for i in range(8) if (i, j) not in taken), None)
        if free is None:
            return found
        for w, d in dice.sample(sizes, len(sizes)):
            cells = {(free[0]+i, free[1]+j) for i in range(w) for j in range(d)}
            if free[0]+w > 8 or free[1]+d > 8 or cells & taken or sum(f[2:] == (w, d) for f in found) > 2:
                continue
            done = fill(taken | cells, found+[(*free, w, d)])
            if done:
                return done
        return None

    m, uv = Model(), []
    for i, (x, z, w, d) in enumerate(fill(set(), [])):
        h = dice.uniform(.034, .046)
        color = ("c8b999", "b5a78f", "d2c3a6", "aea393", "c2ae8b", "bbb09d")[(i*5+w) % 6]
        laid(m, uv, box(-.8+.2*x, -.8+.2*z, .2*w, .2*d), .0095, .024,
             [(-.02, 0, .5), (.008, 0, .68), (h-.012, .001, .92), (h-.003, .006, 1.06), (h, .016, 1.1), (h+.001, .05, 1.0), (h+.002, .12, .97)],
             color, dice, .0012, i*.37)
    m.save("landscape/flagstones", uv=uv)


def clay_tiles():
    """Eight-sided tiles of fired clay, with small glazed ones where four of them meet."""
    dice = Random(42)
    m, uv = Model(), []
    cut, side = .092, .4
    for i in range(4):
        for j in range(4):
            x, z = -.8+side*i, -.8+side*j
            h = dice.uniform(.03, .036)
            color = ("c98d6c", "bd8060", "d69c78", "c48565", "cf9572", "b57a5c")[(i*7+j*3+i*j) % 6]
            eight = [(x+cut, z), (x+side-cut, z), (x+side, z+cut), (x+side, z+side-cut), (x+side-cut, z+side), (x+cut, z+side), (x, z+side-cut), (x, z+cut)]
            laid(m, uv, eight, .0075, .012, [(-.02, 0, .5), (.006, 0, .7), (h-.009, .0005, .92), (h-.002, .004, 1.08), (h, .011, 1.12), (h-.001, .034, 1.0), (h-.002, .09, .96)],
                 color, dice, .0007, i*.31+j*.57, 3)
    for i in range(5):
        for j in range(5):
            x, z = -.8+side*i, -.8+side*j
            # Half of each belongs to the next square.
            small = [p for p in ((x, z-cut), (x+cut, z), (x, z+cut), (x-cut, z))]
            # Cut a hair past the edge, so that the two halves close up into one tile.
            small = [(min(.813, max(-.813, px)), min(.813, max(-.813, pz))) for px, pz in small]
            if (i in (0, 4)) + (j in (0, 4)) == 2:
                small = [(x, z)]+[p for p in small if p != (x, z)]
            small = [p for k, p in enumerate(small) if p not in small[:k]]
            h = .033
            laid(m, uv, small, .0065, .008, [(-.02, 0, .5), (.006, 0, .7), (h-.007, .0005, .95), (h-.001, .003, 1.12), (h, .0075, 1.08)],
                 ("4f8f8a", "efe2c6")[(i+j) % 2], dice, .0004, 9+i % 4*.31+j % 4*.57, 3)
    m.save("landscape/clay_tiles", uv=uv)


def boardwalk():
    """Weathered planks across the way, silvered by salt, each held by two pairs of nails."""
    dice = Random(43)
    m, uv = Model(), []
    count = 7
    wide = 1.6/count
    for i in range(count):
        z = -.8+wide*(i+.5)
        h = dice.uniform(.05, .062)
        color = ("b3a48e", "a08f79", "beb09a", "93846f", "ab9a80", "c4b59d", "9b8d7a")[i*3 % 7]
        half = wide/2-dice.uniform(.006, .011)
        lean, turn = dice.uniform(-.004, .004), dice.uniform(-.004, .004)
        ends = [-.8+dice.uniform(.001, .007), .8-dice.uniform(.001, .007)]
        last = None
        spots = [0, .006, .02, .12, .26, .4, .5, .6, .74, .88, .98, .994, 1]
        for t in spots:
            tip = min(t, 1-t)
            k = .78 if tip == 0 else .92 if tip < .01 else 1
            x = ends[0]+(ends[1]-ends[0])*t
            sway = .003*sin(7*t+i*2)
            ring = []
            for v, y, shade in ((-1, -.02, .4), (-1, .55, .7), (-.96, .86, .95), (-.86, 1, 1.12), (-.4, .985, 1.0), (.1, .98, .97), (.5, .985, 1.0), (.87, 1, 1.1), (.96, .86, .92), (1, .55, .66), (1, -.02, .4)):
                high = h*y*(1 if y < .5 else (.9+.1*k))+(lean*v if y > .5 else 0)
                ring.append(m.point((x, high, z+turn*(t-.5)+sway+v*half*(.985 if tip == 0 else 1)),
                                    paint(color, shade*k*(1+.05*sin(5*t+3*i)+.03*sin(17*t+i)))))
                uv.append((t*2.6+i*1.7, v*.5+.5+i*2))
            if last:
                m.strip(ring, last)
            else:
                m.cap(ring)
            last = ring
        m.cap(last[::-1])
        for x in (-.62, .62):
            for s in (-1, 1):
                at = (x+.012*sin(i*3+s), h*.985+lean*s*.45, z+s*half*.48+turn*(x/1.6))
                first = len(m.points)
                m.profile(at, [(-.004, .012, .5), (.0015, .0125, .9), (.0035, .009, 1.15), (.004, .002, 1.2)], "6f625a", 8)
                uv += [(i*1.7, i*2+.5)]*(len(m.points)-first)
    m.save("landscape/boardwalk", uv=uv)


def crushed_shell():
    """Broken shell, pale and flat, with a few that are still whole."""
    dice = Random(44)
    m, uv = Model(), []
    placed = []
    colors = ("f3e8d8", "e9d8c6", "f8f1e6", "e6c8b6", "dccdbd", "f0dcc8", "d9b8a8", "cfd2cd")
    for i in range(20):
        # Small scallops and cockles, hollow side down.
        r = dice.uniform(.04, .062)
        angle = dice.uniform(0, tau)
        x, z = settle(placed, dice.uniform(-.7, .7), dice.uniform(-.7, .7), r, r*.92, angle)
        footprint(2, x, z, r, r*.95, angle)
        color = ("efc9b4", "f6e6d2", "e5b7a2", "f3d9c6", "d9c7d0")[i % 5]
        ribs, last = 9, None
        for level in range(6):
            t = (level+.15)/5.15
            row = []
            for k in range(2*ribs+1):
                a = (k/(2*ribs)-.5)*2.5
                rib = 1 if k % 2 == 0 else 0
                far = r*(2*t-.02)*(1+.05*rib*t)
                u, v = far*cos(a)-r, far*sin(a)*1.02
                y = .004+r*.62*sin(pi*min(1, .2+.8*t))*(1-.42*abs(a)/1.25)+.005*rib*t
                shade = (.82+.22*rib+.12*sin(9*t))*(1 if t < .9 else 1.1)
                row.append(m.point((x+u*cos(angle)+v*sin(angle), max(-.008, y if level < 5 else y*.4-.006), z-u*sin(angle)+v*cos(angle)), paint(color, shade)))
                uv.append((t, i*.4))
            if last:
                for k in range(2*ribs):
                    m.faces += [(last[k], last[k+1], row[k]), (row[k], last[k+1], row[k+1])]
            last = row
    for i in range(330):
        a = dice.uniform(.013, .041)
        b = a*dice.uniform(.5, .95)
        angle = dice.uniform(0, tau)
        x, z = settle(placed, dice.uniform(-.76, .76), dice.uniform(-.76, .76), a, b, angle)
        footprint(2, x, z, a, b, angle)
        sides = dice.choice((4, 5, 5, 6))
        turn = dice.uniform(0, tau)
        shard = []
        for k in range(sides):
            t = turn+tau*(k+dice.uniform(-.2, .2))/sides
            u, v = a*cos(t), b*sin(t)
            shard.append((x+u*cos(angle)+v*sin(angle), z-u*sin(angle)+v*cos(angle)))
        h = dice.uniform(.008, .021)
        laid(m, uv, shard, 0, a*.16, [(-.012, 0, .55), (h*.55, 0, .82), (h, a*.09, 1.08), (h*1.05, a*.3, 1.02)], colors[(i*5) % 8], dice, h*.16, i*.21, 2)
    m.save("landscape/shell_path", uv=uv)


def cells(dice, across, wild):
    """Cells that fit together from square to square: what leaves at one edge comes in at the other."""
    step = 1.6/across
    points = []
    for i in range(across):
        for j in range(across):
            points.append((-.8+step*(i+.5+wild*dice.uniform(-1, 1)+(.2 if j % 2 else -.2)), -.8+step*(j+.5+wild*dice.uniform(-1, 1))))
    around = [(x+1.6*i, z+1.6*j) for x, z in points for i in (-1, 0, 1) for j in (-1, 0, 1)]
    found = []
    for p in points:
        shape = box(p[0]-.8, p[1]-.8, 1.6, 1.6)
        for q in around:
            if q == p:
                continue
            mx, mz, nx, nz = (p[0]+q[0])/2, (p[1]+q[1])/2, p[0]-q[0], p[1]-q[1]
            kept = []
            for j in range(len(shape)):
                a, b = shape[j-1], shape[j]
                da, db = ((v[0]-mx)*nx+(v[1]-mz)*nz for v in (a, b))
                if (da < 0) != (db < 0):
                    t = da/(da-db)
                    kept.append((a[0]+t*(b[0]-a[0]), a[1]+t*(b[1]-a[1])))
                if db >= 0:
                    kept.append(b)
            shape = kept
        found.append(shape)
    return found


def mossy_stones():
    """Old woodland stones, sunk in and grown together with moss."""
    dice = Random(47)
    m, uv = Model(), []
    joints = []
    for i, shape in enumerate(cells(dice, 4, .24)):
        h = dice.uniform(.034, .052)
        color = ("8d8f83", "a09b8b", "7f8579", "979486", "aaa593", "868a86")[(i*5) % 6]
        laid(m, uv, shape, .019, .05, [(-.02, 0, .45), (.01, 0, .62), (h*.7, .004, .86), (h*.92, .016, 1.02), (h, .036, 1.07), (h*1.04, .08, 1.0), (h*1.02, .13, .98)],
             color, dice, .0026, i*.43)
        for j in range(len(shape)):
            a, b = shape[j-1], shape[j]
            long = ((a[0]-b[0])**2+(a[1]-b[1])**2)**.5
            for k in range(round(long/.085)):
                t = (k+dice.random())/max(1, round(long/.085))
                joints.append((a[0]+t*(b[0]-a[0]), a[1]+t*(b[1]-a[1]), atan2(a[1]-b[1], b[0]-a[0])))
    for i, (x, z, way) in enumerate(joints):
        # Low pads of moss, longer than wide, that run into each other along the joints.
        r = dice.uniform(.03, .048)
        x, z = x+dice.uniform(-.01, .01), z+dice.uniform(-.01, .01)
        h = dice.uniform(.015, .03)
        color = ("748840", "7b8f43", "6d813c", "80944a")[i*3 % 4]
        turn = dice.uniform(0, tau)
        last = None
        for y, k, shade in ((-.004, 1, .7), (h*.55, .86, .86), (h*.9, .56, .98), (h, .22, 1.04)):
            ring = []
            for j in range(11):
                a = j*tau/11+turn
                w = r*k*(1+.12*sin(2*a+i)+.07*sin(5*a+i))
                u, v = 1.75*w*cos(a), .8*w*sin(a)
                ring.append(m.point((x+u*cos(way)-v*sin(way), y, z-u*sin(way)-v*cos(way)), paint(color, shade*(1+.06*sin(3*a+i)))))
                uv.append((-1., i*.3))
            if last:
                m.strip(last, ring)
            last = ring
        m.cap(last)
    m.save("landscape/mossy_stones", uv=uv)


def cobbles():
    """Rounded setts in staggered rows, polished by many feet."""
    dice = Random(46)
    m, uv = Model(), []
    rows = 8
    deep = 1.6/rows
    for j in range(rows):
        # Every other row reaches half a stone into the next square, where the row begins as much later.
        edges = [-.8+.1*(j % 2)+.2*i for i in range(9)]
        edges = [e if i in (0, 8) else e+dice.uniform(-.018, .018) for i, e in enumerate(edges)]
        for i, (a, b) in enumerate(zip(edges, edges[1:])):
            h = dice.uniform(.042, .056)
            color = ("9a9690", "85868a", "aba298", "8e8a88", "b3a896", "7d8086", "a08f83")[(i*5+j*3) % 7]
            laid(m, uv, box(a, -.8+deep*j, b-a, deep), .008, .05,
                 [(-.02, 0, .42), (.006, 0, .6), (h*.6, .003, .84), (h*.84, .014, 1.0), (h*.96, .03, 1.09), (h, .052, 1.06), (h*1.02, .075, 1.0)], color, dice, .0016, i*.29+j*.71)
    m.save("landscape/cobbles", uv=uv)


if __name__ == "__main__":
    (OUT/"landscape").mkdir(exist_ok=True,parents=True)
    brickwork()
    gravel()
    mulch()
    drift()
    flagstones()
    clay_tiles()
    boardwalk()
    crushed_shell()
    mossy_stones()
    cobbles()
    save_contacts()

