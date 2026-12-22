"""Rebuild the path surfaces and little ground clusters with python tools/models/landscape.py."""
from math import cos, sin, tau, pi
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


if __name__ == "__main__":
    (OUT/"landscape").mkdir(exist_ok=True,parents=True)
    brickwork()
    gravel()
    mulch()
    save_contacts()
    drift()

