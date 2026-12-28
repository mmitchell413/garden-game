"""The little players and Mouse Lane. Run Blender in background with --python tools/models/players.py.
Optional -- NAME ... selects whole decorations including their moving parts. Then run finish.py.
The front of a piece faces +Z. All pivots are in garden coordinates with Y up.
"""
import sys
from math import cos, exp, pi, sin, sqrt, tau
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from cottage import Relief
from decorations import BRICK, GOLD, ball, beam, bloom, board, hoop
from decorations_more import BARK, put, spin
from garden_kit import O, X, Y, Z, add, finer, mul, paint, unit
from gathering import WILLOW, moss
from market import CREAM, DARK, HONEY, OAK
from pantry import BERRY, INK, LEAF, circle, lash, plank, twig
from play import JADE, LINEN, SKY, pin
from structures import BRASS, ROPE, TEAL, collar, save
from wildlife import plume

ROSE, BELL, NIGHT, MINT = "c76056", "6e608d", "384459", "9cc588"


def drape(m, left, right, top, bottom, depth, bands, half=.006, columns=28):
    """Hanging cloth. "bands" are (height from 0 at the hem to 1 at the top, colour)."""
    slices = []
    for j in range(columns+1):
        x = left+(right-left)*j/columns
        low, high, shade = bottom(x), top(x), []
        for v, tone in bands:
            z = depth(x, v)
            shade.append((low+(high-low)*v, z, paint(tone, 1+3*(z-depth(x, 1)))))
        row = [m.point((x, shade[0][0], shade[0][1]-half), shade[0][2])]
        row += [m.point((x, y, z+half), tint) for y, z, tint in shade]
        row += [m.point((x, y, z-half), tint) for y, z, tint in shade[:0:-1]]
        if slices:
            m.strip(row, slices[-1])
        slices.append(row)
    # Close each side in rungs. A fan would give flat slivers along the back.
    levels = len(bands)
    for side, ring in ((1, slices[0]), (-1, slices[-1])):
        front = ring[1:levels+1]
        back = [ring[0]]+ring[levels+1:][::-1]
        for i in range(1, levels):
            for face in ((back[i-1], front[i-1], front[i]), (back[i-1], front[i], back[i])):
                m.faces.append(face[::side])


def rim(m, at, radius, width, tone, n=28):
    hoop(m, [(add(at, (radius*cos(tau*i/n), radius*sin(tau*i/n), 0)), width, 1)
             for i in range(n)], tone, 7, Z)


def apple(m, at, r, tone=BRICK, leaf=1):
    """Five soft shoulders around a dimple, streaked from the stalk and blushed on its sunny side."""
    x, y, z = at
    blush = paint("f6c36a")

    def skin(p, a, i, tint):
        high = (p[1]-y)/r
        lobe = 1+.035*cos(5*a)*(.5+abs(high))
        streak = max(0, sin(13*a+3*sin(3*a)))**3*max(0, high+.2)
        pale = min(.6, .3*streak+.45*max(0, cos(a-1.1))**4*max(0, 1-abs(high-.1)))
        tone_ = add(mul(tint, 1-pale), mul(blush, pale))
        return (x+(p[0]-x)*lobe, p[1], z+(p[2]-z)*lobe), tone_
    m.profile(at, [(r*h, r*w, k) for h, w, k in finer(
                   [(-.8, .1, .6), (-.88, .24, .72), (-.9, .4, .78), (-.78, .66, .86), (-.5, .87, .93), (-.15, .98, .98), (.2, 1, 1.02),
                    (.52, .92, 1.08), (.76, .73, 1.12), (.87, .5, 1.1), (.86, .33, 1), (.76, .16, .8), (.64, .05, .62)], 2)], tone, 36, deform=skin)
    m.sweep([(add(at, (0, r*.6, 0)), r*.05, .8), (add(at, (r*.03, r*.95, 0)), r*.05, .95), (add(at, (r*.12, r*1.22, 0)), r*.06, 1.05), (add(at, (r*.17, r*1.38, 0)), r*.085, 1.2)], OAK, 9)
    plume(m, add(at, (.05*r, r*.98, 0)), add(at, (.98*r*leaf, r*1.36, .05*r)), r*.33*leaf, MINT if leaf > 1 else JADE, Z)


def snail_theatre():
    m = Relief()
    # A little travelling stage, with a painted garden on the apron.
    for side in (-1, 1):
        x = side*.935
        plank(m, (x, .104, 0), .269, .816, .115, OAK, .16, r=.057)
        board(m, x, .906, .16, 1.7, -.13, .15, HONEY, side*.21, "upright")
        for y in (.21, .78, 1.61):
            collar(m, (x, y, .01), .142, .096, TEAL, n=12)
        ball(m, (x, 1.81, 0), (.106, .13, .106), GOLD, 14)
        for y in (.96, 1.24, 1.52):
            pin(m, x, y, .152)
    for i in range(7):
        board(m, (i-3)*.244, .428, .246, .629, .072, .151, ("39796e","468678")[i%2], i*.21, "upright")
    for y in (.145, .718):
        board(m, 0, y, 1.84, .079, .142, .196, OAK, y)
    plank(m, (0, .813, .162), 2.14, .35, .071, HONEY, .13)
    # Gold vine with leaves and daisies.
    path = [(i*.04, .431+.081*sin(i*.55), .157) for i in range(-20, 21)]
    m.cord(path, .014, GOLD, 7, Y, True)
    for i in range(-3, 4):
        x = i*.22
        y = .431+.081*sin(i*3.025)
        bloom(m, (x, y, .178), Z, .096 if i%2 else .072, LINEN if i%2 else GOLD)
        s = (-1)**i
        plume(m, (x+.061, y, .162), (x+.167, y+s*.135, .168), .048, MINT, Z)
    # A flat painted valance, scalloped like the market awning.
    board(m, 0, 1.726, 1.89, .166, -.112, .241, BRICK, .42)
    for i in range(9):
        x = (i-4)*.19
        edge = [(x+.095*cos(t*pi/12), 1.705-.075*sin(t*pi/12)) for t in range(12,-1,-1)]
        m.slab(edge+[(x+.095, 1.8), (x-.095, 1.8)], .236, .268, BRICK, .006, closed=True)
    m.cord([(-.85, 1.772, .272), (.85, 1.772, .272)], .012, GOLD, 8, Y)
    outline = [(-.74, 1.765), (.74, 1.765)]+[(.74*cos(i*pi/20), 1.77+.31*sin(i*pi/20)) for i in range(21)]
    m.slab(outline, -.072, .137, TEAL, .028, closed=True)
    m.cord([(x, y, .149) for x, y in outline[2:]], .022, GOLD, 8, Z)
    bloom(m, (0, 1.89, .159), Z, .146, CREAM, True)
    for s in (-1, 1):
        plume(m, (.128*s, 1.86, .168), (.486*s, 1.81, .162), .061, MINT, Z)
    # At the back the puppeteer sees three painted cues.
    board(m, 0, .686, 1.74, .166, -.16, -.085, OAK, .17)
    for i, tone in enumerate((SKY, GOLD, TEAL)):
        ball(m, ((i-1)*.424, .69, -.164), (.074, .074, .043), tone, 14)
    save(m, "snail_theatre")

    curtain = Relief()
    # One cloth panel with a scalloped lower hem, pleats front and back.
    pleats = []
    for j in range(33):
        a = j*tau/8
        x, z = j*.0276, .036*sin(a)
        y = .82+.035*cos(a)
        shade = .94+.14*sin(a)
        row = []
        for h, offset, tone in [(y, -.013, GOLD), (y, .013, GOLD), (y+.04, .014, GOLD),
                                (y+.043, .014, "a1393f"), (1.684, .014, ROSE), (1.684, -.013, ROSE)]:
            row.append(curtain.point((x, h, z+offset), paint(tone, shade)))
        if pleats:
            curtain.strip(row, pleats[-1])
        pleats.append(row)
    curtain.cap(pleats[0])
    curtain.cap(pleats[-1][::-1])
    save(curtain, "stage_curtain")

    snail = Relief()
    collar(snail, (0, -.325, 0), .021, .74, OAK)
    ball(snail, (0, 0, 0), (.278, .074, .087), LEAF, 18)
    ball(snail, (.169, .091, 0), (.104, .146, .094), MINT, 18)
    ball(snail, (-.078, .157, .012), (.179, .18, .099), SKY, 24)
    snail.cord([(-.078+.0032*i*cos(i*.29), .157+.0032*i*sin(i*.29),
                 .014+.102*sqrt(1-(.0032*i/.179)**2)) for i in range(49)], .014, TEAL, 7, Z, True)
    for s in (-1, 1):
        at = (.169+s*.07, .296, .018)
        snail.cord([(.169+s*.036, .18, 0), at], .014, JADE, 8, Z)
        ball(snail, at, (.039,)*3, CREAM, 14)
        ball(snail, add(at, (.006, -.003, .032)), (.019,)*3, INK, 12)
    snail.cord([(.14, .102, .09), (.176, .081, .093), (.207, .108, .09)], .007, INK, 7, Z, True)
    save(snail, "snail_puppet")
    bee = Relief()
    collar(bee, (0, -.419, 0), .016, .84, OAK)
    for s in (-1, 1):
        wing = Relief()
        ball(wing, O, (.086, .148, .039), LINEN, 16)
        put(bee, wing, (.075*s, .137, 0), spin(Z, -.53*s))
    ball(bee, O, (.204, .129, .11), GOLD, 20)
    for x in (-.042, .06):
        ball(bee, (x, 0, 0), (.034, .128, .111), INK, 16)
    ball(bee, (-.146, .017, .025), (.106, .106, .108), INK, 16)
    for s in (-1, 1):
        ball(bee, (-.147+.043*s, .045, .123), (.018, .021, .013), CREAM, 12)
        p = (-.16+s*.08, .192, .076)
        bee.cord([(-.154+.038*s, .1, .06), p], .008, INK, 6)
        ball(bee, p, (.019,)*3, GOLD, 10)
    bee.cord([(-.18, .006, .129), (-.155, -.009, .133), (-.121, .006, .129)], .006, ROSE, 6)
    save(bee, "bee_puppet")


def market_berry(m, x, z, size, offset):
    # The low rows narrow toward the tip. Keep each pip on its own ring of skin.
    rows = [(0, .14, .76), (.21, .4, .9), (.52, .69, 1), (.92, .82, 1.04),
            (1.18, .61, 1), (1.25, .1, .94)]
    m.profile((x, 0, z), [(h*size, r*size, k) for h, r, k in rows], "cf3f38", 16)
    for j in (2, 3):
        h, r, _ = rows[j]
        for k in range(7):
            a = k*tau/7+j*.43+offset
            p = (x+.98*r*size*cos(a), h*size, z+.98*r*size*sin(a))
            ball(m, p, (.005,.009,.005), "f3d27a", 0)
    for i in range(5):
        a = i*tau/5+offset
        plume(m, (x,size*1.25,z), (x+.76*size*cos(a),size*1.09,z+.76*size*sin(a)),
              size*.23, JADE, Y, distant=True)


def play_stall():
    m = Relief()
    # A shop just wide enough for produce on one side and real scales on the other.
    for s in (-1, 1):
        for z in (-.305, .305):
            twig(m, (s*1.119, -.025, z), (s*1.119, 1.947-.36*z, z), .067)
            lash(m, s*1.119, .573, z, .068)
        for y in (.207, .555):
            beam(m, (s*1.12, y, -.356), (s*1.12, y, .356), .08, .08, OAK, y, face=X)
    for i in range(3):
        board(m, 0, .155+.19*i, 2.236, .185, .257, .337, (OAK, HONEY, OAK)[i], .27*i)
    plank(m, (0, .75, 0), 2.499, .901, .109, HONEY, .4, r=.056)
    for i in range(9):
        x = (i-4)*.292
        tone = (TEAL, LINEN)[i%2]
        strip = Relief()
        plank(strip, (0, 0, 0), .296, 1.229, .057, tone, 0, None, .024)
        put(m, strip, (x, 1.968, 0), spin(X, .338))
        edge = [(x+.146*cos(t*pi/12), 1.713-.142*sin(t*pi/12)) for t in range(12,-1,-1)]
        m.slab(edge+[(x+.146, 1.765), (x-.146, 1.765)], .517, .577, tone, .012, closed=True)
    for z in (-.34,.34):
        beam(m, (-1.24, 1.894-z*.35, z), (1.24, 1.894-z*.35, z), .075, .075, OAK, .49)
    # Produce box and a carved sun on the front.
    plank(m, (-.58, .792, 0), .957, .634, .045, OAK, .26)
    for s in (-1, 1):
        board(m, -.58, .826, .956, .117, .297*s-.025, .297*s+.025, TEAL, 0)
        beam(m, (-.58+s*.449, .83, -.309), (-.58+s*.449, .83, .31), .048, .112, OAK, .2, face=X)
    for i in range(-2, 3):
        bloom(m, (i*.389, .354, .356), Z, .152 if i==0 else .069, GOLD if i==0 else CREAM, i==0)
    save(m, "play_stall")
    for kind in ("apples", "carrots", "berries"):
        tray = Relief()
        for i in range(4):
            for j in range(2):
                x, z = (i-1.5)*.203, (j-.5)*.221
                if kind == "apples":
                    apple(tray, (x, .089, z), .101, ("d2503a", "aabe48", ROSE)[(i+j)%3])
                elif kind == "carrots":
                    def rooted(p, a, j, tint, i=i):
                        # Shallow rings run part of the way around, as they do on a real carrot.
                        line = max(0, sin(9*j/2.2+i+.8*sin(a*2+j)))**6
                        return p, mul(tint, 1-.2*line+.05*cos(a*3+i))
                    path = []
                    for j in range(15):
                        t = j/14
                        r = .006+.086*t**.62 if t < .9 else .092-.05*((t-.9)/.1)**2
                        path.append(((x-.068+.1*t, .012+.09*t**.8, .224-.375*t), r*(1+.025*sin(j*2.6+i)), .82+.28*t))
                    tray.sweep(path, "e2803a", 26, deform=rooted)
                    for s in (-1, 1):
                        tip = (x+.027+.073*s+.019*cos(i*3+s), .243+.049*sin(i*4+s), -.223)
                        plume(tray, (x+.033, .098, -.132), tip, .04, JADE if s==1 else LEAF, Z)
                    break
                else:
                    market_berry(tray, x, z, .114+.008*cos(i*7+j), i+j*.42)
        tray.plain()
        save(tray, "stall_"+kind)


def wooden_scales():
    m = Relief()
    plank(m, (0, .075, 0), .77, .351, .078, OAK, .127, r=.069)
    board(m, 0, .337, .108, .54, -.103, -.019, TEAL, .87, "upright")
    for s in (-1,1):
        beam(m, (s*.182, .078, -.065), (0, .317, -.065), .056, .079, HONEY, .36)
    collar(m, (0, .584, .021), .055, .125, BRASS, Z, 16)
    bloom(m, (0, .584, .094), Z, .056, LINEN)
    save(m, "wooden_scales")
    arm = Relief()
    board(arm, 0, 0, .86, .071, -.02, .02, HONEY, .84)
    for s in (-1,1):
        pin(arm, s*.372, 0, .02, .024)
    save(arm, "scale_beam")
    pan = Relief()
    pan.profile(O, [(0,.063,.76), (.036,.161,1), (.066,.173,1.05), (.073,.157,.94), (.019,.077,.83)], BRASS, 24)
    circle(pan, (0,.064,0), .168, .012, GOLD)
    for i in range(3):
        a = i*tau/3+pi/6
        pan.cord([(.161*cos(a),.067,.161*sin(a)), (0,.358,0)], .007, ROPE, 6)
    pan.plain()
    save(pan, "scale_pan")
    weight = Relief()
    apple(weight, O, .071, "e8694a", 1.3)
    weight.plain()
    save(weight, "scale_apple")
    pear = Relief()

    def freckled(p, a, i, tint):
        warm = .45*max(0, cos(a-.8))**3*max(0, 1-i/27)
        return p, mul(add(mul(tint, 1-warm), mul(paint("e79a4e"), warm)), 1+.05*sin(a*9+i*.8)*sin(i*.6+a*4))
    pear.profile((0, .018, 0), finer([(.004, .008, .6), (0, .022, .72), (.004, .04, .82), (.02, .062, .92), (.042, .075, 1), (.064, .076, 1.03), (.086, .066, 1.06),
                                (.106, .05, 1.08), (.124, .039, 1.1), (.14, .034, 1.12), (.152, .025, 1.1), (.156, .012, .9), (.15, .003, .7)]), "b9bf55", 40, deform=freckled)
    pear.sweep([((0, .165, 0), .0055, .8), ((.004, .19, 0), .005, 1), ((.014, .21, 0), .0075, 1.2)], BARK, 9)
    plume(pear, (.002, .178, 0), (.066, .196, .008), .02, JADE, Z)
    pear.plain()
    save(pear, "scale_pear")
    squash = Relief()

    def ribbed(p, a, i, tint):
        rib = abs(cos(4*a))**.6
        k = .84+.18*rib
        stripe = max(0, 1-abs(((a*4/pi) % 1)-.5)*7)
        tone = add(mul(tint, 1-.4*stripe), mul(paint("f6cf86"), .4*stripe))
        return (p[0]*k, p[1], p[2]*k), mul(tone, .76+.28*rib)
    squash.profile((0, .018, 0), finer([(.012, .012, .6), (.002, .04, .72), (.006, .068, .84), (.03, .096, .95), (.06, .106, 1), (.09, .1, 1.05), (.112, .078, 1.1), (.12, .05, 1.08), (.112, .02, .8)]),
                   "d9803a", 64, deform=ribbed)
    squash.sweep([((0, .122, 0), .024, .75), ((.002, .138, 0), .015, .9), ((.01, .162, 0), .012, 1), ((.026, .182, .003), .016, 1.15)], "7d8a4a", 12,
                 deform=lambda p, a, i, c: (p, mul(c, .9+.2*max(0, cos(5*a)))))
    squash.plain()
    save(squash, "scale_squash")
    melon = Relief()

    def striped(p, a, i, tint):
        wave = sin(9*a+.45*sin(i*.9)+.25*sin(i*1.7+a*2))
        band_ = max(0, min(1, wave*2.2+.3))
        return p, mul(add(mul(paint("9cc07a"), 1-band_), mul(tint, band_)), .86+.0093*i)
    melon.profile((0, .018, 0), finer([(.006, .01, .8), (0, .034, .85), (.008, .062, .92), (.03, .09, 1), (.064, .108, 1), (.098, .11, 1.02), (.132, .098, 1.05), (.16, .07, 1.05), (.174, .036, 1), (.172, .008, .9)]),
                  "3f7f58", 72, deform=striped)
    curl = [(.006+.02*(k/16)*cos(k*.9), .188+.03*k/16, .02*(k/16)*sin(k*.9)) for k in range(17)]
    melon.cord(curl, .0045, "8a9a52", 8, X)
    melon.plain()
    save(melon, "scale_melon")


def crown_pegs():
    m = Relief()
    plank(m, (0, .116, 0), .735, .417, .12, OAK, .44, r=.083)
    twig(m, O, (0, 1.562, 0), .071)
    for i, s in enumerate((-1, 1)):
        y = 1.171+i*.21
        twig(m, (0, y-.18, 0), (s*.36, y, 0), .043, HONEY)
        lash(m, 0, y-.172, 0, .073)
        peg = (s*.305, y, .122)
        collar(m, peg, .033, .252, OAK, Z)
        ball(m, add(peg, (0,0,.11)), (.047,)*3, TEAL, 14)
        center = add(peg, (0,-.239,0))
        for k in range(2):
            rim(m, add(center, (0,0,k*.019)), .207+.008*k, .016, (JADE,WILLOW)[k])
        for j in range(13):
            a = tau*j/13
            p = add(center, (.212*cos(a),.212*sin(a), .031))
            plume(m, p, add(p, (.136*cos(a+.91), .136*sin(a+.91), .013)), .043, (JADE, LEAF)[j%2], Z, distant=True)
            if j%3!=0:
                bloom(m, add(p,(0,0,.018)), Z, .076 if j%2 else .064, (ROSE if i else BELL) if j%2 else CREAM)
        for s2 in (-1,1):
            m.cord([add(center, (0,-.21,0)),add(center,(s2*.063,-.358,.021)),add(center,(s2*.039,-.48,.033))],
                   .016, (GOLD, ROSE)[i], 7, Z)
    bloom(m, (0,1.56,.044), Z, .114, GOLD, True)
    save(m, "crown_pegs")


def thimble_planter():
    m = Relief()
    # A hammered sewing thimble, turned open end up: tall, narrow and one rolled rim.
    m.profile(O, [(0,.062,.8),(.012,.091,.92),(.045,.106,1),(.13,.111,1.04),
                  (.3,.123,1.08),(.325,.126,1),(.336,.11,.85),(.3,.104,.62)], "b7c3c6", 36)
    for j in range(5):
        y = .065+.038*j
        r = .1085+.0022*j
        for i in range(18):
            a = (i+.5*(j%2))*tau/18
            dimple = Relief()
            ball(dimple, O, (.01,.011,.005), "86979c", 0)
            put(m, dimple, (r*sin(a),y,r*cos(a)), spin(Y,a))
    circle(m,(0,.326,0),.126,.013,"d5dee0")
    circle(m,(0,.272,0),.121,.004,"86979c")
    collar(m, (0,.308,0), .106,.016,DARK,n=24)
    save(m,"thimble_planter")


def twig_washline():
    m = Relief()
    for s in (-1,1):
        x = s*.452
        twig(m,(x,-.02,0),(x,.537,0),.026)
        twig(m,(x,.393,0),(x+.089*s,.529,0),.016)
        lash(m,x,.408,0,.026)
        moss(m,(x,.009,0),.076,7,.031)
    m.cord([(.445*i/10,.406+.04*(i/10)**2,0) for i in range(-10,11)],.008,ROPE,6,Y)
    save(m,"twig_washline")
    cloth = Relief()
    # Tiny mended trousers, a tea towel and two socks. Each one hangs from the sagging line.
    def line(x):
        return -.008+.04*(x/.445)**2
    # Trousers: one draped piece with a soft notch between the legs.
    def trouser_hem(x):
        u = (x+.287)/.176
        return -.225+.118*exp(-(u/.17)**4)+.006*cos(u*9)
    drape(cloth, -.375, -.199, lambda x: line(x)-.012, trouser_hem,
          lambda x, v: .012*sin((x+.287)*64)*(1-.7*v),
          [(0,"556c80"),(.13,"556c80"),(.15,SKY),(.5,SKY),(.82,SKY),(.88,"556c80"),(1,"556c80")])
    drape(cloth, -.357, -.312, lambda x: -.128, lambda x: -.172+.004*cos(x*150),
          lambda x, v: .012*sin((x+.287)*64)*.6+.009, [(0,LINEN),(1,LINEN)], .004)
    # Tea towel with two stripes and a hem that swings.
    drape(cloth, -.137, .087, lambda x: line(x)-.012, lambda x: -.262-.014*cos((x+.025)*25),
          lambda x, v: .014*sin((x+.025)*48)*(1-.75*v),
          [(0,LINEN),(.09,LINEN),(.11,TEAL),(.17,TEAL),(.19,LINEN),(.23,LINEN),(.25,TEAL),(.31,TEAL),
           (.33,LINEN),(.65,LINEN),(1,LINEN)])
    bloom(cloth,(-.025,-.118,.012),Z,.064,GOLD,True)
    def flatten(p, a, i, tint):
        return (p[0], p[1], p[2]*.45), tint
    for x in (.175,.315):
        y = line(x)-.012
        rows = [((x,y,0),.04,1.05),((x,y-.028,0),.038,1),((x,y-.075,0),.034,.96),((x,y-.12,0),.035,.98),
                ((x+.012,y-.148,0),.038,1),((x+.038,y-.163,0),.038,1.02),((x+.064,y-.165,0),.03,1.04),
                ((x+.077,y-.164,0),.012,1)]
        cloth.sweep(rows, BRICK, 16, Z, flatten)
        for h in (.025,.045):
            cloth.sweep([((x,y-h,0),.041,1),((x,y-h-.009,0),.041,1)], LINEN, 16, Z, flatten, caps=False)
    for x in (-.338,-.236,-.108,.058,.175,.315):
        y = line(x)
        cloth.sweep([((x,y+.033,.016),.005,1),((x,y+.022,.017),.012,1.08),((x,y-.012,.018),.011,1),
                     ((x,y-.035,.017),.009,.9),((x,y-.041,.017),.003,.85)], HONEY, 12, Z)
        pin(cloth,x,y+.002,.03,.006)
    save(cloth,"line_washing")
    tracks = Relief()
    # Two hind pads and a smaller forepaw each, barely above the soil.
    for s in (-1,1):
        z = s*.019
        ball(tracks,(s*.032,0,z),(.016,.003,.029),DARK,12)
        for i in (-1,0,1):
            ball(tracks,(s*.032+i*.012,0,z-.032+.004*abs(i)),(.005,.003,.008),DARK,0)
        ball(tracks,(s*.018,0,z+.055),(.011,.003,.012),BARK,10)
    save(tracks,"mouse_tracks")


def matchbox_cart():
    m = Relief()
    for i in range(7):
        plank(m, ((i-3)*.174,.032,0), .071,.357,.045,OAK,i*.13,r=.012)
    for s in (-1,1):
        plank(m,(0,.063,s*.12),1.216,.046,.036,HONEY,.3,r=.008)
        plank(m,(s*.591,.102,0),.05,.341,.05,TEAL,.5,r=.011)
    save(m,"matchbox_cart")
    cart = Relief()
    # The drawer, pushed out of its sleeve: thin card with a cream inside.
    plank(cart,(.02,.028,0),.41,.236,.022,LINEN,0,None,.006)
    for s in (-1,1):
        board(cart,.02,.077,.41,.122,.111*s-.007,.111*s+.007,LINEN,0,None,.004)
    board(cart,.218,.077,.016,.122,-.118,.118,LINEN,0,None,.004)
    board(cart,.229,.077,.006,.104,-.098,.098,ROSE,0,None,.002)
    # The printed sleeve still covers the back end.
    plank(cart,(-.149,.171,0),.172,.282,.017,NIGHT,0,None,.006)
    plank(cart,(-.149,.022,0),.172,.282,.014,NIGHT,0,None,.004)
    for s in (-1,1):
        board(cart,-.149,.09,.172,.156,.136*s-.005,.136*s+.005,NIGHT,0,None,.004)
    plank(cart,(-.149,.176,0),.128,.21,.005,LINEN,0,None,.004)
    bloom(cart,(-.149,.18,0),Y,.056,GOLD,True)
    # Striker strips, scuffed from use.
    for s in (-1,1):
        board(cart,-.149,.118,.15,.058,.143*s-.003,.143*s+.003,"6b4030",0,None,.002)
        for i in range(22):
            x = -.212+.006*i
            y = .118+.019*sin(i*2.4+s)
            ball(cart,(x,y,.147*s),(.004,.004,.002),("a8775a","3f2620")[i%2],0)
    # Matchsticks for axles, red heads to the front.
    for x in (-.14,.14):
        cart.cord([(x,0,-.176),(x,0,.176)],.012,HONEY,8,Y)
        ball(cart,(x,0,.182),(.018,.018,.022),ROSE,12)
    # An acorn passenger in a blue scarf, riding in the open drawer.
    rider = Relief()
    ball(rider,(0,.17,0),(.084,.097,.074),OAK,16)
    collar(rider,(0,.213,0),.084,.052,SKY)
    ball(rider,(0,.298,0),(.092,.101,.083),HONEY,20)
    ball(rider,(0,.369,0),(.108,.059,.098),BARK,16)
    rider.cord([(0,.407,0),(.032,.462,0)],.016,OAK,7)
    for s in (-1,1):
        ball(rider,(s*.037,.297,.076),(.012,.017,.011),INK,10)
    ball(rider,(0,.273,.082),(.018,.014,.013),ROSE,10)
    put(cart,rider,(.055,-.02,0))
    for s in (-1,1):
        cart.cord([(.226,.11,s*.07),(.262,.094,s*.048),(.298,.105,0)],.009,ROPE,6,Y)
    save(cart,"match_cart")
    wheel = Relief()
    # A coat button: a raised rim, four holes and the thread that holds it.
    wheel.profile(O, [(-.018, .062, .7), (-.014, .073, .85), (-.004, .078, 1), (.008, .078, 1.06), (.017, .073, 1.12), (.019, .066, 1.1), (.014, .058, .95), (.011, .05, .92), (.011, .004, 1)],
                  TEAL, 48, axis=Z, deform=lambda p, a, i, c: (p, mul(c, 1+.05*sin(3*a+i))))
    wheel.profile(O, [(-.018, .062, .8), (-.02, .05, .95), (-.018, .004, .9)][::-1], TEAL, 48, axis=Z)
    rim(wheel, (0,0,.018), .069, .0035, MINT, 40)
    for s in (-1,1):
        for x in (-1,1):
            for face, z in ((1, .0112), (-1, -.0195)):
                ball(wheel, (s*.019,x*.019,z), (.0085,.0085,.002), DARK, 18)
        for z, up in ((.012, .007), (-.02, -.006)):
            for k in (-.0028, .0028):
                wheel.cord([(s*.019+k,-.019,z),(s*.019+k,-.008,z+up),(s*.019+k,.008,z+up),(s*.019+k,.019,z)], .0028, CREAM, 8, X)
    save(wheel,"match_wheel")


def acorn(m,at,r,color):
    """A turned finial: a scaly cup below and a smooth nut above, worn pale along its shoulder."""
    x,y,z = at
    def scales(p,a,i,tint):
        k = 1+.05*abs(sin(5*a+(i%2)*pi/2))
        return (x+(p[0]-x)*k,p[1],z+(p[2]-z)*k),mul(tint,.82+.3*abs(sin(5*a+(i%2)*pi/2)))
    m.profile(at,[(0,r*.6,.75),(r*.12,r*.95,.9),(r*.3,r*1.08,1),(r*.48,r*1.08,1.05),(r*.56,r*.98,1.1),(r*.56,r*.82,.7)],"8a5a38",30,deform=scales)
    m.profile(at,[(r*.5,r*.86,.75),(r*.8,r*.9,1),(r*1.15,r*.76,1.08),(r*1.42,r*.46,1.14),(r*1.55,r*.16,1.2),(r*1.72,r*.07,1.05),(r*1.78,r*.02,1)],color,24)


def mouse_gate():
    m = Relief()
    for s in (-1,1):
        x = .298*s
        twig(m,(x,-.016,0),(x,.377,0),.035)
        collar(m,(x,.355,0),.057,.061,TEAL)
        acorn(m,(x,.383,0),.058,BRICK)
        moss(m,(x,.015,.044),.06,7,.021)
        bloom(m,(x,.419,.055),Z,.033,LINEN)
    for y in (.102,.208):
        collar(m,(-.27,y,-.016),.019,.084,BRASS,X)
        collar(m,(-.24,y,0),.025,.056,BRASS)
    save(m,"mouse_gate")
    gate = Relief()
    for y in (.102,.208):
        board(gate,.24,y,.539,.043,-.05,-.005,OAK,y)
    for i in range(5):
        x = i*.102+.035
        y = .3-.019*(i-2)**2
        board(gate,x,.035+y/2,.095,y,-.01,.027,(TEAL,"508979")[i%2],.2*i,"upright",.014)
        for h in (.103,.209):
            pin(gate,x,h,.031,.008)
    bloom(gate,(.24,.262,.035),Z,.067,CREAM)
    pin(gate,.448,.175,.041,.023)
    save(gate,"mouse_gate_leaf")


def walnut_porch():
    m = Relief()
    for i in range(4):
        plank(m,(0,.071,-.189+.12*i),.693,.12,.067,HONEY,i*.23,r=.018)
    plank(m,(0,.036,.284),.435,.12,.039,OAK,.15,r=.022)
    for s in (-1,1):
        for z in (-.183,.138):
            twig(m,(s*.303,.057,z),(s*.303,.412,z),.023)
        for h in (.146,.223):
            beam(m,(s*.3,h,-.181),(s*.3,h,.14),.023,.026,WILLOW,.29,face=X)
    # A walnut half: crooked furrows, one raised seam and pointed ends.
    def point_out(a):
        return 1+.11*cos(a)**12
    def nut(p,a,i,c):
        wander = .9*sin(i*.83)+.5*sin(i*2.1+3*a)
        deep = (1-abs(sin(4.5*a+wander)))**3
        pit = (1-abs(sin(2.5*a-i*.71+1.3*sin(5*a))))**4
        high = min(1,max(0,(p[1]-.389)/.233))
        k = 1.035-(.085*deep+.05*pit)*(1-.6*high**3)
        return ((p[0]*1.3*k*point_out(a), p[1]+.006*sin(5*a+i*.6), p[2]*k),
                mul(c,1.04-.3*deep-.18*pit))
    shape = [(.139,.102,.62),(.071,.219,.62),(.011,.279,.74),(0,.305,.86),(.054,.297,.92),
             (.119,.263,1),(.183,.195,1.04),(.218,.107,1.07),(.233,.022,1.04)]
    rows = []
    for low,high in zip(shape,shape[1:]):
        for t in (0,1/3,2/3):
            rows.append(tuple(u+(v-u)*t for u,v in zip(low,high)))
    m.profile((0,.389,0),rows+[shape[-1]],"8d5530",96,deform=nut)
    crest = [(r*1.3*1.1,.389+h) for h,r in ((.012,.291),(.055,.298),(.119,.265),(.183,.197),(.22,.11),(.236,.022))]
    seam = [(-x,y,0) for x,y in crest]+[(x,y,0) for x,y in crest[::-1]]
    m.cord(seam,.015,"a8703f",8,Z,True)
    hoop(m,[((.4*cos(i*tau/64)*point_out(i*tau/64),.401+.008*sin(5*i*tau/64),.31*sin(i*tau/64)),
             .017+.003*sin(11*i*tau/64),1) for i in range(64)],"9c6236")
    # An empty cup on the rail, waiting for whoever lives next door.
    m.profile((.295,.224,.064),[(0,.026,.64),(.042,.037,1),(.054,.035,1),(.052,.027,.9),(.015,.022,.6)],TEAL,16)
    rim(m,(.336,.257,.066),.015,.005,TEAL,12)
    for s in (-1,1):
        moss(m,(.303*s,.041,.213),.061,7,.031)
        bloom(m,(s*.29,.081,.224),(0,.5,1),.041,LINEN)
    save(m,"walnut_porch")


def boot_scraper():
    m = Relief()
    plank(m,(0,.071,0),.765,.398,.073,OAK,.73,r=.074)
    for s in (-1,1):
        x = s*.311
        collar(m,(x,.146,0),.039,.212,TEAL)
        acorn(m,(x,.248,0),.047,HONEY)
    crown = [(x*.0311, .181+.02*(1-(x/10)**4)) for x in range(10,-11,-1)]
    m.slab([(-.311,.144),(.311,.144)]+crown,-.038,-.024,"8f989a",.004,closed=True)
    m.cord([(x,y,-.031) for x,y in crown],.009,"c3c9c6",8,Z,True)
    for x,y in ((-.17,.172),(.06,.186),(.2,.166)):
        ball(m,(x,y,-.023),(.018,.007,.002),"9a6a4c",10)
    save(m,"boot_scraper")
    brush = Relief()
    for j in range(3):
        for i in range(10-j%2):
            x = (i-(9-j%2)/2)*.052+.006*sin(i*5.1+j)
            z = (j-1)*.072+.008*cos(i*3.7+j*2)
            tall = .072+.02*sin(i*2.9+j*4.3)
            for k in range(4):
                a = k*tau/4+i+j
                lean = .016+.006*sin(k*2+i)
                top = (x*1.03+lean*cos(a), tall*(1-.1*(k%2)), z*1.1+lean*sin(a))
                mid = (x+.4*lean*cos(a), .55*top[1], z+.4*lean*sin(a))
                brush.sweep([((x+.006*cos(a),0,z+.006*sin(a)),.009,.78),(mid,.0075,.94),(top,.0035,1.14)],
                            (WILLOW,HONEY,ROPE)[(i+j)%3], 6)
    save(brush,"boot_brush")


def patchwork_quilt():
    m = Relief()
    twig(m,(-.877,1.32,0),(.877,1.32,0),.03,HONEY)
    for s in (-1,1):
        ball(m,(s*.891,1.32,0),(.057,)*3,TEAL,14)
    for x in range(-3,4):
        board(m,x*.235,1.267,.075,.178,-.047,.046,LINEN,0,None,.017)
    board(m,0,.621,1.62,1.23,-.032,.032,"803e3d",0,None,.035)
    # Each patch is slightly stuffed. A sawtooth border surrounds a field of stars.
    for j in range(6):
        for i in range(8):
            x, y = (i-3.5)*.197,.621+(j-2.5)*.197
            edge = i in (0,7) or j in (0,5)
            tone = (LINEN, "e6bb79")[(i+j)%2] if edge else (TEAL, "456878", "417277")[(i+2*j)%3]
            board(m,x,y,.196,.196,.024,.062+.003*sin(i+3*j),tone,0,None,.019)
            if edge:
                points = [(-.084,-.082),(.084,-.082),(.084,.082)]
                if (i+j)%2:
                    points = [(b,-a) for a,b in points]
                m.slab([(x+a,y+b) for a,b in points],.06,.074,ROSE if (i+j)%2 else BRICK,.007,closed=True)
            elif i not in (3,4) or j not in (2,3):
                if (i+j)%2:
                    bloom(m,(x,y,.069),Z,.073,LINEN)
                else:
                    m.slab([(x+a,y+b) for a,b in [(0,-.058),(.045,0),(0,.058),(-.045,0)]],.061,.074,GOLD,.007,closed=True)
    bloom(m,(0,.621,.08),Z,.204,GOLD,True)
    for s in (-1,1):
        for i in range(31):
            x = (i-15)*.05
            m.cord([(x-.012,.62+s*.598,.051),(x+.012,.62+s*.598,.051)],.004,ROPE,5,Y)
    m.points = [mul(p,.86) for p in m.points]
    save(m,"patchwork_quilt")


def bedside_crate():
    m = Relief()
    for s in (-1,1):
        plank(m,(0,.322+.247*s,0),.766,.532,.072,HONEY,.54+.18*s,r=.023)
        for i in range(3):
            board(m,s*.344,.286,.07,.441,-.25+i*.167,-.087+i*.167,OAK,i*.21,"upright",.014)
            pin(m,s*.344,.117+.167*i,.252,.012)
    for i in range(4):
        board(m,(i-1.5)*.162,.291,.16,.459,-.216,-.166,"754831",i*.33,"upright")
    for i,tone in enumerate((TEAL,BRICK,SKY)):
        x = -.26+.079*i
        height = .315-.027*i
        board(m,x,.075+height/2,.076,height,-.118,.167,tone,0,None,.024)
        for y in (.14,.314):
            board(m,x,y-.0135*i,.076,.014,.161,.171,GOLD,0,None,.003)
    # All the things a gnome needs on a rainy evening.
    cx, cy, cz = .165, .178, .045
    ball(m,(cx,cy,cz),(.103,.092,.098),BELL,20)
    for i,(tilt,turn) in enumerate(((.5,.2),(-.7,1.1),(1.2,2),(-.2,2.7),(.9,.9),(-1.15,2.3),(.15,1.6))):
        loop = []
        for t in range(30):
            a = t*tau/30
            x, y, z = cos(a), sin(a)*sin(tilt), sin(a)*cos(tilt)
            loop.append(((cx+.107*(x*cos(turn)-z*sin(turn)), cy+.095*y,
                          cz+.102*(x*sin(turn)+z*cos(turn))), .007, 1))
        hoop(m,loop,("ab8eb2","8d7aa6")[i%2],6,unit((sin(tilt)*sin(turn), cos(tilt), -sin(tilt)*cos(turn))))
    # Two long needles run through the ball and cross.
    for start,end in (((.262,.075,.12),(-.012,.375,.19)), ((.05,.095,.12),(.292,.362,.1))):
        m.cord([start,end],.0085,HONEY,8,Z)
        ball(m,end,(.022,)*3,GOLD,12)
    # A few rows of scarf still on the first needle.
    for row in range(6):
        y = .318-.031*row
        for i in range(5):
            x = -.022+.029*i+.004*row
            top = y+.022-.008*i
            for s in (-1,1):
                m.cord([(x+s*.011,top,.212),(x,top-.029,.214)],.0085,("ab8eb2","8d7aa6")[row//2%2],6,Z)
    m.cord([(.09,.13,.2),(.14,.11,.17),(.19,.098,.16),(.15,.082,.24),(.09,.078,.292),
            (.075,.04,.3),(.098,.008,.296)],.0065,"ab8eb2",6,Z,True)
    save(m,"bedside_crate")


ALL = (snail_theatre, play_stall, wooden_scales, crown_pegs, thimble_planter, twig_washline,
       matchbox_cart, mouse_gate, walnut_porch, boot_scraper, patchwork_quilt, bedside_crate)

if __name__ == "__main__":
    wanted = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    for build in ALL:
        if not wanted or build.__name__ in wanted:
            build()
