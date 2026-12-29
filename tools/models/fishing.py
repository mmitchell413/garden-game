"""Carve the pond's bamboo rod and painted cork. The fish come from fauna_fish.py."""
from math import cos, sin, tau
from kit.core import O, X, Z
from kit.files import save
from kit.palette import BRASS, OAK, ROPE, TEAL
from kit.relief import Relief
from kit.shapes import collar


def rod():
    """The palm wraps around the origin. The last brass eye is ToolModel.ROD_TIP."""
    m = Relief()
    def pole(t):
        return (0,-.08*t**3,-1.84*t)
    m.sweep([(pole(i/16),.032-.022*i/16,1) for i in range(17)],'e4a248',12,X)
    m.profile(O,[(-.16,.032,.7),(-.14,.038,1),(.12,.039,1),(.16,.044,.9)],OAK,16,axis=Z)
    for z in [.15,-.11,-.15]:
        collar(m,(0,0,z),.044,.023,BRASS if z==-.11 else TEAL,Z)
    for t in [.16,.43,.72,.99]:
        r = .038-.022*t
        m.cord([pole(t-.012),pole(t+.008)],r,TEAL)
        m.cord([pole(t-.016),pole(t-.012)],r,BRASS)
        _,y,z = pole(t)
        m.cord([(.016*cos(i*tau/12),y-r-.012+.016*sin(i*tau/12),z) for i in range(13)],.005,BRASS,6,Z)
    # A little winding drum and a wooden knob on the outside of the reel.
    collar(m,(0,-.05,-.205),.023,.086,BRASS)
    for x,r,h,c in [(0,.069,.076,ROPE),(.04,.083,.019,TEAL),(-.04,.083,.019,TEAL),
                    (.052,.062,.013,BRASS),(-.052,.055,.013,BRASS),(.064,.024,.02,TEAL)]:
        collar(m,(x,-.105,-.205),r,h,c,X,18)
    m.cord([(.077,-.105,-.205),(.077,-.157,-.181)],.01,BRASS)
    collar(m,(.10,-.157,-.181),.015,.058,OAK,X)
    save(m,'pond_rod')
