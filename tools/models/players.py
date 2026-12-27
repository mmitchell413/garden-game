"""The little players and Mouse Lane. Run Blender in background with --python tools/models/players.py.
Optional -- NAME ... selects whole decorations including their moving parts. Then run finish.py.
The front of a piece faces +Z. All pivots are in garden coordinates with Y up.
"""
import sys
from math import cos, pi, sin, sqrt, tau
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from cottage import Relief
from decorations import BRICK, GOLD, ball, beam, bloom, board, hoop
from decorations_more import BARK, put, spin
from garden_kit import O, X, Y, Z, add, mul, paint, unit
from gathering import WILLOW, moss
from market import CREAM, DARK, HONEY, OAK
from pantry import BERRY, INK, LEAF, circle, lash, plank, twig
from play import JADE, LINEN, SKY, pin
from structures import BRASS, ROPE, TEAL, collar, save
from wildlife import plume

ROSE, BELL, NIGHT, MINT = "c76056", "6e608d", "384459", "9cc588"


def rim(m, at, radius, width, tone, n=28):
    hoop(m, [(add(at, (radius*cos(tau*i/n), radius*sin(tau*i/n), 0)), width, 1)
             for i in range(n)], tone, 7, Z)


def apple(m, at, r, tone=BRICK):
    m.profile(at, [(r*h, r*w, k) for h, w, k in
                   [(-.88, .29, .75), (-.6, .74, .92), (.14, 1, 1), (.64, .88, 1.12),
                    (.89, .46, 1.1), (.68, .12, .78)]], tone, 14)
    m.cord([add(at, (0, r*.63, 0)), add(at, (r*.18, r*1.41, 0))], r*.079, OAK, 6)
    plume(m, add(at, (.09*r, r, 0)), add(at, (.98*r, r*1.39, .05*r)), r*.33, JADE, Z, distant=True)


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
    # The scalloped proscenium is an arch of red painted timber.
    board(m, 0, 1.726, 1.89, .166, -.112, .241, BRICK, .42)
    for i in range(9):
        x = (i-4)*.19
        ball(m, (x, 1.699, .245), (.106, .114, .057), ROSE if i%2 else BRICK, 16)
        pin(m, x, 1.64, .295, .015)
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
                    apple(tray, (x, .089, z), .101, (BRICK, "aabe48", ROSE)[(i+j)%3])
                elif kind == "carrots":
                    tray.sweep([((x-.068, .013, .224), .011, .78), ((x-.021, .06, .053), .059, .97),
                                ((x+.02, .093, -.09), .091, 1), ((x+.035, .098, -.145), .057, 1.13)], "de7b35", 12)
                    for s in (-1, 1):
                        tip = (x+.027+.073*s+.019*cos(i*3+s), .243+.049*sin(i*4+s), -.223)
                        plume(tray, (x+.033, .098, -.132), tip, .04, JADE if s==1 else LEAF, Z)
                    break
                else:
                    market_berry(tray, x, z, .114+.008*cos(i*7+j), i+j*.42)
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
    save(pan, "scale_pan")
    weight = Relief()
    apple(weight, O, .056)
    save(weight, "scale_apple")
    for i, desc in enumerate(("pear","squash","melon")):
        fruit = Relief()
        r = .077+i*.016
        fruit.profile((0, .018, 0), [(0,.59*r,.71), (.43*r,r,1), (.92*r,.94*r,1.06),
                                     (1.51*r,(.46 if i==0 else .78)*r,1.04), (1.68*r,.26*r,1)],
                      (LEAF, "dd883c", TEAL)[i], 22,
                      deform=lambda p,a,j,c: (p, mul(c,1+.16*sin(7*a))) if i else (p,c))
        fruit.cord([(0, .015+1.6*r, 0), (.019, .062+1.6*r, 0)], .01, BARK, 7)
        save(fruit, "scale_"+desc)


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
    # A hammered sewing thimble, turned open end up.
    m.profile(O, [(0,.102,.65),(.019,.117,.95),(.08,.13,1),(.217,.153,.96),
                  (.239,.161,1),(.255,.142,.91),(.239,.126,.71)], "7b9593", 36)
    for j in range(4):
        r = .124+.006*j
        for i in range(18):
            a = (i+.5*(j%2))*tau/18
            dimple = Relief()
            ball(dimple, O, (.011,.012,.006), "445f63", 0)
            put(m, dimple, (r*sin(a),.062+.037*j,r*cos(a)), spin(Y,a))
    for y,r in ((.026,.12),(.201,.15),(.245,.157)):
        circle(m,(0,y,0),r,.009,BRASS)
    collar(m, (0,.244,0), .137,.018,DARK,n=22)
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
    # Tiny mended trousers, a tea towel and two socks.
    board(cloth,-.285,-.051,.176,.115,-.017,.014,SKY,0,None,.019)
    for x in (-.334,-.236):
        board(cloth,x,-.152,.081,.143,-.013,.014,SKY,0,None,.014)
        board(cloth,x,-.208,.083,.033,-.014,.016,"556c80",0,None,.01)
    board(cloth,-.332,-.157,.048,.052,.014,.018,LINEN,0,None,.008)
    board(cloth,-.024,-.141,.222,.264,-.012,.012,LINEN,0,None,.019)
    for y in (-.216,-.237):
        board(cloth,-.024,y,.219,.012,.012,.016,TEAL,0,None,.003)
    bloom(cloth,(-.024,-.117,.021),Z,.069,GOLD,True)
    for x in (.18,.316):
        board(cloth,x,-.079,.078,.159,-.017,.017,BRICK,0,None,.018)
        ball(cloth,(x+.027,-.154,0),(.068,.037,.024),BRICK,14)
        for y in (-.05,-.08):
            board(cloth,x,y,.082,.018,.017,.019,LINEN,0,None,.003)
    for x in (-.334,-.236,-.103,.049,.18,.316):
        board(cloth,x,-.008,.024,.074,-.023,.026,HONEY,x,"upright",.009)
        pin(cloth,x,-.008,.025,.006)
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
    plank(cart,(0,.028,0),.421,.249,.033,LINEN,0,None,.014)
    for s in (-1,1):
        z = .118*s
        board(cart,0,.085,.428,.158,z-.014,z+.014,ROSE,0,None,.016)
        board(cart,0,.085,.381,.12,z-.017,z+.017,LINEN,0,None,.009)
        board(cart,s*.2,.085,.023,.151,-.121,.121,ROSE,0,None,.009)
        for y in (.061,.089,.117):
            board(cart,.119*s,y,.097,.008,.134,.14,ROSE,0,None,.002)
    bloom(cart,(0,.086,.142),Z,.063,GOLD,True)
    # An acorn passenger in a blue scarf.
    ball(cart,(0,.17,0),(.084,.097,.074),OAK,16)
    collar(cart,(0,.213,0),.084,.052,SKY)
    ball(cart,(0,.298,0),(.092,.101,.083),HONEY,20)
    ball(cart,(0,.369,0),(.108,.059,.098),BARK,16)
    cart.cord([(0,.407,0),(.032,.462,0)],.016,OAK,7)
    for s in (-1,1):
        ball(cart,(s*.037,.297,.076),(.012,.017,.011),INK,10)
        cart.cord([(.204,.129,s*.081),(.255,.104,s*.054),(.299,.11,0)],.009,ROPE,6,Y)
    ball(cart,(0,.273,.082),(.018,.014,.013),ROSE,10)
    save(cart,"match_cart")
    wheel = Relief()
    collar(wheel,O,.077,.035,TEAL,Z,18)
    rim(wheel,(0,0,.015),.061,.006,MINT,16)
    for s in (-1,1):
        for x in (-1,1):
            ball(wheel,(s*.02,x*.02,.019),(.009,.009,.007),DARK,0)
    save(wheel,"match_wheel")


def mouse_gate():
    m = Relief()
    for s in (-1,1):
        x = .298*s
        twig(m,(x,-.016,0),(x,.377,0),.035)
        collar(m,(x,.355,0),.057,.061,TEAL)
        ball(m,(x,.407,0),(.062,.057,.062),BRICK,14)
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
    # Ribbed walnut half with the wavy seam along the eave.
    def nut(p,a,i,c):
        ridge = .06*cos(12*a+.55*sin(i*1.7))
        k = 1+ridge
        return (p[0]*1.3*k, p[1]+.011*cos(6*a+i*.2), p[2]*k), mul(c,1+ridge*2)
    m.profile((0,.389,0),[(.139,.102,.66),(.071,.219,.64),(.011,.279,.76),
              (0,.305,.87),(.054,.297,.91),(.119,.263,.98),(.183,.195,1),
              (.218,.107,1.04),(.233,.034,1)],"ab693b",60,deform=nut)
    for i in range(12):
        a = i*tau/12
        m.cord([(r*1.38*cos(a),.389+h,r*1.064*sin(a))
                for h,r in ((.007,.307),(.08,.288),(.165,.222),(.214,.135),(.241,.018))],.009,HONEY,6,Y,True)
    hoop(m,[((.4*cos(i*tau/64),.401+.01*cos(6*i*tau/64),.31*sin(i*tau/64)),.019,1)
            for i in range(64)],OAK)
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
        ball(m,(x,.246,0),(.047,)*3,BRASS,14)
        bloom(m,(x,.248,.042),Z,.037,LINEN)
    board(m,0,.176,.633,.064,-.044,-.017,"55616a",0,None,.007)
    save(m,"boot_scraper")
    brush = Relief()
    for j in range(4):
        for i in range(19):
            x, z = (i-9)*.026,(j-1.5)*.059
            beam(brush,(x,0,z),(x*1.04,.079+.01*sin(i*7+j*4),z*1.18),.022,.048,
                 (WILLOW,HONEY,ROPE)[(i+j*2)%3],0,None)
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
    ball(m,(.146,.182,.052),(.129,.104,.122),BELL,18)
    for i in range(6):
        a = .36*i
        hoop(m,[((.146+.13*cos(t*tau/26)*cos(a),.182+.103*sin(t*tau/26),
                  .052+.124*cos(t*tau/26)*sin(a)),.009,1) for t in range(26)],"ab8eb2",6,Z)
    for s in (-1,1):
        p = (.143+s*.091,.439,.089)
        twig(m,(.15,.207,.035),p,.009,HONEY)
        ball(m,p,(.017,)*3,GOLD,10)
    save(m,"bedside_crate")


ALL = (snail_theatre, play_stall, wooden_scales, crown_pegs, thimble_planter, twig_washline,
       matchbox_cart, mouse_gate, walnut_porch, boot_scraper, patchwork_quilt, bedside_crate)

if __name__ == "__main__":
    wanted = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    for build in ALL:
        if not wanted or build.__name__ in wanted:
            build()
