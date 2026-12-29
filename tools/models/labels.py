"""Whittled seed labels. Run python tools/models/labels.py."""
from math import cos, sin, tau
from kit.core import O, X, Y, mul
from kit.relief import Relief
from kit.shapes import small_oval as oval


def label():
    m = Relief()
    m.slab([(-.004,-.143),(.021,-.052),(.023,.265),(-.022,.27),(-.019,-.057)],
           -.017,.017,"b57139",.004,closed=True)
    for side in (-1, 1):
        m.plane(O, mul(X,side), Y)
        for j in (-1, 1):
            m.cord([(.01*j,.02,.017*side),(.013*j,.125,.017*side),
                    (.009*j,.209,.018*side)],.0013,"e3a255",5)
        # Both read upright. The darker inner band casts a painted shadow.
        for w,h,back,z,color in ((.275,.238,0,.023,"925435"),(.269,.231,.022,.029,"dc9c55"),
                                  (.243,.211,.028,.031,"875238"),(.232,.202,.030,.034,"ffedbf")):
            rim = []
            for j, (sx, sy) in enumerate(((1,1),(-1,1),(-1,-1),(1,-1))):
                for i in range(5):
                    a = (j + i/4)*tau/4
                    rim.append((sx*(w/2-.029)+.029*cos(a),
                                .325+sy*(h/2-.029)+.029*sin(a)+.002*sx))
            m.slab(rim,back,z,color,.006)
        for x in (-.12,.12):
            oval(m,(x,.325,.029*side),(.008,.008,.005),"875128",8)
            oval(m,(x,.327,.032*side),(.006,.006,.004),"eeb654",8)
    for i in range(8):
        a = i*tau/8
        r = .031+.012*sin(i*5)**2
        oval(m,(r*cos(a),.006,r*sin(a)),(.021,.018+.012*cos(i)**2,.024),
             ("8d563b","754331","a26c45")[i%3],7)
    m.save("scenery/seed_label",normal_overrides=m.normals)


if __name__ == "__main__":
    label()
