"""Bake the garden crossing, undershot wheel and regional joinery."""
from math import cos, sin, tau, pi
from kit.core import OUT, X, Y, Z, sub
from kit.relief import Relief

OAK, ASH, DARK, IRON = "ae6941", "da995b", "704129", "405457"


# UV.x selects the surface in painted.gdshader. UV.y varies boards within
# a single mesh. UV2 holds distances across and along the actual cut.
WOOD, STONE, TILE, METAL, ROPE, WATER = range(52, 58)


class Joinery(Relief):
    def __init__(self):
        super().__init__()
        self.grain = []

    def tag(self, first, surface, origin, across, along):
        assert len(self.grain) == first
        seed = (first * .61803399) % 1
        for i in range(first, len(self.points)):
            offset = sub(self.points[i], origin)
            self.regions[i] = (surface, seed)
            self.grain.append(tuple(sum(v*d for v,d in zip(offset, axis)) for axis in (across, along)))

    def block(self, x, y, w, h, back, front, color, *args, surface=WOOD, **kw):
        first = len(self.points)
        super().block(x, y, w, h, back, front, color, *args, **kw)
        # Project around narrow edges too, without seams or crushed end grain.
        dims = [w, h, front-back]
        axis = dims.index(max(dims)) if surface == WOOD else 1
        axes = [self.u, self.v, self.n]
        along = axes.pop(axis)
        across = tuple(a + .83*b for a,b in zip(*axes))
        self.tag(first, surface, self.pos(x,y,(front+back)*.5), across, along)

    def sweep(self, path, color, *args, **kw):
        first = len(self.points)
        super().sweep(path, color, *args, **kw)
        axis = max(range(3), key=lambda j: abs(path[-1][0][j] - path[0][0][j]))
        surface = {IRON: METAL, "edbf78": ROPE, "e6ac62": ROPE, "305556": WATER}.get(color, WOOD)
        self.tag(first, surface, path[0][0], (X,Y,Z)[(axis+1)%3], (X,Y,Z)[axis])


def save(m, name):
    assert len(m.grain) == len(m.points)
    m.save("scenery/" + name, normal_overrides=m.normals, uv2=m.grain)


def board(m, x, y, w, h, back, front, color):
    m.block(x, y, w, h, back, front, color, min(.029, w*.22, h*.22), closed=True, surface=METAL if color == IRON else WOOD)


def crossing():
    m = Joinery()
    # Shallow camber. The two ends sink into the gravel on either bank.
    for i in range(-6, 7):
        x = i*.32
        board(m, x, -.005-.014*x*x, .315, .147, -1+.026*sin(i), 1+.016*cos(i),
              ("bd7647", "c48150", "b57142", "d3955d")[i % 4])
        for side in (-1, 1):
            m.profile((x,.068-.014*x*x,side*.81), [(0,.022,.76),(.007,.019,1.1)], IRON, 7)
    for side in (-1, 1):
        z = side*.935
        board(m, 0, -.146, 4.12, .18, z-.11, z+.11, DARK)
        for j in (-1, 0, 1):
            x = j*1.88
            m.profile((x,0,z), [(-.91,.125,.54),(.46,.114,.94),(.57,.132,1),
                                 (.604,.136,1.13),(.649,.128,1.04),(.684,.096,1.19)], OAK, 9)
            m.profile((x,0,z), [(.081,.126,.63),(.10,.13,.96),(.154,.13,1),(.161,.125,1.2)], IRON, 12)
            m.profile((x,0,z), [(.682,.047,.76),(.691,.044,1.17)], DARK, 9)
            for k in range(3):
                y = .42+k*.036
                m.profile((x,y,z), [(0,.123,.81),(.02,.126,1.08),(.035,.12,.9)], "edbf78", 10)
        for j in (-1, 1):
            # Three strands helix around a shallow catenary.
            for strand in range(3):
                points = []
                for k in range(55):
                    t = k/54
                    a = tau*(strand/3 + t*7)
                    points.append((j*1.88*t, .512-.181*sin(pi*t)+.016*cos(a), z+.016*sin(a)))
                m.cord(points,.017,"e6ac62" if strand else "edbf78",5,Z)
    save(m,"rope_bridge")


def wheel():
    m = Joinery()
    # Axle along X. Stagger the light and dark faces of the felloe.
    for s in (-1, 1):
        for i in range(24):
            a = tau*i/24
            m.plane((s*.429,0,0), (0,cos(a),sin(a)), (0,-sin(a),cos(a)))
            board(m,1.29,0,.178,.346,-.067,.067,ASH if i%3 else OAK)
            if i%3 == 0:
                board(m,.69,0,1.27,.135,-.058,.058,DARK)
                m.profile((s*.51,1.275*cos(a),1.275*sin(a)),[(-.04,.045,.75),(.02,.036,1)],IRON,8,axis=X,ref=Y)
            if s == 1:
                board(m,1.38,0,.315,.074,-.85,0,OAK if i%2 else "965335")
    m.profile((0,0,0),[(-1.38,.136,.55),(-.62,.14,.7),(-.58,.28,.9),(.58,.28,1),(.64,.15,1),(1.38,.14,.85)], DARK,12,axis=X,ref=Y)
    for s in (-1,1):
        for radius in (.265, .174):
            x = s*(.578 if radius > .2 else .708)
            m.profile((x,0,0),[(-.044,radius,.7),(-.034,radius+.023,1),(.034,radius+.023,1.1),(.044,radius,.84)],IRON,16,X,ref=Y)
        for i in range(8):
            a = i*tau/8
            m.profile((s*.626,.215*cos(a),.215*sin(a)),[(-.024,.035,.86),(.024,.032,1.12)],ASH,7,X,ref=Y)
    save(m,"mill_wheel")

    # The bearings stand still while the wheel turns between them.
    m = Joinery()
    for s in (-1,1):
        x = s*1.08
        board(m,x,-.79,.32,1.94,-.21,.21,OAK)
        for y in (-1.27,-.25,.116):
            board(m,x,y,.37,.114,-.236,.236,IRON)
        for side in (-1,1):
            m.cord([(x,-1.63,side*.64),(x,-.49,side*.15)],.106,DARK,8,X)
        m.profile((x,0,0),[(-.203,.212,.74),(-.18,.239,1),(.18,.239,1),(.203,.212,1.12)],IRON,14,X,ref=Y)
        m.profile((s*1.38,0,0),[(-.012,.091,.83),(.012,.091,1.1)],ASH,8,X,ref=Y)
    save(m,"mill_bearings")


def well():
    m = Joinery()
    for row in range(4):
        for j in range(14):
            a = tau*(j+.5*(row%2))/14
            m.plane((.91*sin(a),row*.218,.91*cos(a)),(cos(a),0,-sin(a)),Y)
            wide = row == 3
            m.block(0,.08,.46 if wide else .421,.222,-.165,.18 if wide else .107,
                    ("c1ae8e","948776","ded0ad","ae9e88")[(j+row*3)%4],.048,closed=True,surface=STONE)
    m.plane()
    m.profile((0,0,0),[(0,.81,.6),(.36,.81,.86)],"305556",28)
    for s in (-1,1):
        board(m,s*.89,1.4,.16,1.42,-.105,.105,OAK)
        for i in range(6):
            for j in range(6):
                m.plane((0,2.62,0),(0,0,s), (s*.8,-.6,0))
                m.block((j-2.5)*.364,i*.26+.012*sin(j*7+i),.365,.338,-.074,.073-.014*i,
                        ("a54832","d57141","bc5634")[(j+i)%3],.065,closed=True,surface=TILE)
        m.plane()
        m.cord([(0,2.53,s*.88),(-1.14,1.695,s*.88)],.087,ASH,7,Z)
        m.cord([(0,2.53,s*.88),(1.14,1.695,s*.88)],.087,ASH,7,Z)
    m.cord([(-1.24,1.45,0),(1.12,1.45,0)],.085,DARK,10,Y)
    for i in range(-5,6):
        m.profile((i*.046,1.45,0),[(-.024,.1,.7),(0,.119,1.04),(.024,.098,.82)], "edbf78",12,X,ref=Y)
    m.cord([(0,1.45,.098),(0,1.02,.098)],.025,"e6ac62")
    m.cord([(-1.18,1.45,0),(-1.18,1.18,.12)],.045,IRON,8,X)
    m.cord([(-1.18,1.18,.12),(-1.43,1.18,.12)],.052,ASH,10,Y)
    m.cord([(0,2.67,-1.16),(0,2.67,1.16)],.083,"b65c36",10,X)
    # Tapered pail under the wound drum, with a forged bail and two hoops.
    m.profile((0,.53,.098),[(0,.168,.65),(.29,.223,1),(.32,.224,1.16),(.32,.19,.72),(.246,.183,.42)],OAK,14)
    for y,r in ((.59,.186),(.79,.222)):
        m.profile((0,y,.098),[(0,r,.72),(.034,r+.005,1.08)],IRON,14)
    m.cord([(.218*cos(i*pi/12),.822+.224*sin(i*pi/12),.098) for i in range(13)],.015,IRON,7,Z)
    save(m,"orchard_well")


def balcony():
    m = Joinery()
    board(m,0,2.64,6.54,.21,2.5,3.94,DARK)
    for i in range(-4,5):
        x = i*.75
        board(m,x,2.48,.154,.19,2.52,3.99,ASH)
        if abs(i) in (2,4):
            m.cord([(x,1.98,2.61),(x,2.48,3.65)],.098,OAK,7)
        for j in (-1,0,1):
            u = x+j*.236
            board(m,u,3.07,.125,.68,3.68,3.78,OAK if j else ASH)
            for y in (2.81,3.31):
                board(m,u,y,.181,.112,3.66,3.81,ASH if j else OAK)
            if not j:
                m.profile((u,3.075,3.78),[(0,.056,.82),(.026,.041,1.16)],DARK,4,Z)
    board(m,0,3.44,6.72,.136,3.59,3.88,ASH)
    for s in (-1,1):
        board(m,s*3.2,3.43,.14,.14,2.5,3.81,ASH)
        board(m,s*2.12,3.22,1.92,.32,3.77,4.12,DARK)
        board(m,s*2.12,3.37,2,.073,3.75,4.15,OAK)
        for dx in (-.77,.77):
            board(m,s*2.12+dx,3.19,.072,.32,4.106,4.14,IRON)
    save(m,"flower_balcony")


def veranda():
    m = Joinery()
    # The inside edge is scribed to the front landing. Pair the nail
    # heads with actual stringers underneath each run of planks.
    for i in range(17):
        t = i/16
        x = -3.28-.53*sin(pi*t)
        a = .246*cos(pi*t)
        z = 3.91-i*.386
        m.plane((x,0,z),(cos(a),0,-sin(a)),Y)
        board(m,0,.017,2.73,.127,-.214,.214,("bd8555","d09b65","ce945f","c98b56")[i%4])
        for dx in (-1.09,1.09):
            m.profile(m.pos(dx,.081,0),[(0,.023,.82),(.006,.02,1.17)],IRON,7)
        if i%4 == 0:
            post = m.pos(-1.27,0,0)
            m.profile(post,[(-1.4,.131,.43),(-.07,.146,.68),(.11,.139,.92),(.51,.128,1),
                            (.574,.135,1.11),(.61,.115,1.19)],OAK,12)
            for j in range(4):
                m.profile(m.pos(-1.27,.36+j*.039,0),[(0,.137,.76),(.02,.149,1.1),(.04,.139,.93)],"edbf78",12)
        if i%4 == 2:
            for dx in (-1.09,1.09):
                board(m,dx,-.128,.171,.194,-.91,.91,DARK)
    m.plane()
    # A cut-back corner follows the first bend of the outer walkway.
    for i in range(5):
        z = 2.22+i*.393
        left = -2.62+i*.16
        right = 1.96
        board(m,(left+right)/2,.015,right-left,.121,z-.194,z+.194,ASH if i%2 else "c38c5b")
        for x in (-1.66,1.72):
            m.profile((x,.076,z),[(0,.022,.78),(.006,.019,1.18)],IRON,7)
    for x in (-1.66,1.72):
        board(m,x,-.13,.18,.19,2.1,3.98,DARK)
    save(m,"hut_walk")


def sluice():
    m = Joinery()
    # Local +Z follows the falling sheet from its lip to the bridge.
    board(m,0,.64,1.18,.13,-.56,.56,DARK)
    for s in (-1,1):
        x = s*.53
        board(m,x,.78,.12,.22,-.58,.58,OAK)
        board(m,x,.26,.154,1.42,.28,.44,ASH)
        board(m,x,.89,.18,.089,.26,.46,IRON)
        for i in range(5):
            z = -.58 + 1.785*i
            board(m,s*.89,.03,.235,.78,z-.12,z+.12,OAK)
            board(m,s*.89,.31,.251,.078,z-.13,z+.13,IRON)
            if i < 4:
                for row in range(2):
                    board(m,s*.89,row*.214-.115,.16,.212,z,z+1.786,ASH if row else DARK)
            for y in (-.1,.12):
                m.profile((s*.89,y,z),[(-.142,.028,.89),(.142,.028,1.1)],IRON,8,X,ref=Y)
    save(m,"sluice")


if __name__ == "__main__":
    (OUT/"scenery").mkdir(exist_ok=True)
    crossing()
    wheel()
    well()
    balcony()
    sluice()
    veranda()
