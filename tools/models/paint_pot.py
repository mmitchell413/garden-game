"""Build the pot of paint with a brush, for the pictures of the paints and the paint group. Run it like decorations.py:
    blender --background --python tools/models/paint_pot.py
Then finish.py and paint_marks.py with "paint_pot". What is left white here takes the color of the paint.
"""
import sys
from math import cos, pi, sin
from pathlib import Path

import bpy  # noqa: F401  Has to come before mathutils outside Blender.

sys.path.insert(0, str(Path(__file__).resolve().parent))
from kit.core import O, add, mul, sub, unit  # noqa: E402
from kit.files import save  # noqa: E402
from kit.palette import BRASS, CLAY, HONEY, ROPE  # noqa: E402
from kit.relief import Relief  # noqa: E402
from kit.shapes import ball, collar  # noqa: E402

PAINT = "f6f4ee"


def paint_pot():
    m = Relief()
    m.profile(O, [(0, .125, .7), (.012, .138, .9), (.08, .155, .98), (.17, .17, 1), (.205, .174, 1), (.21, .19, .86), (.222, .197, 1.05),
                  (.258, .199, 1.08), (.272, .19, 1.12), (.27, .172, .9), (.235, .165, .6)], CLAY, 40, caps=False)
    m.profile(O, [(-.001, .12, .6), (0, .125, .7)], CLAY, 40)
    collar(m, (0, .1, 0), .157, .014, ROPE, n=32)

    # Paint up to the rim, with a soft swirl.
    def swirl(p, a, row, tint):
        return add(p, (0, .004*sin(2*a+row*1.3), 0)), tint
    m.profile(O, [(.246, .178, .92), (.25, .15, 1), (.247, .1, .95), (.252, .055, 1.02), (.25, .002, 1)], PAINT, 36, deform=swirl)
    # Runs over the lip and down the side.
    for a, length, r in ((.42*pi, .13, .03), (.3*pi, .075, .023), (.55*pi, .06, .022), (.12*pi, .1, .026), (.72*pi, .1, .026), (-.4*pi, .1, .026), (1.1*pi, .09, .026)):
        out = (cos(a), 0, sin(a))
        path = [(.168, .252, .8), (.186, .277, .95), (.203, .268, 1.1), (.204, .24, 1.05), (.19, .213, .9)]
        path += [(.183-.03*t, .205-length*t, .85+.25*t) for t in (.2, .5, .8)]
        m.sweep([(add(mul(out, x), (0, y, 0)), r*k, 1) for x, y, k in path], PAINT, 12)
        ball(m, add(mul(out, .183-.03*.9), (0, .205-length*.9, 0)), (r*1.12, r*1.35, r*1.12), PAINT, 14)

    # The brush leans in the paint against the lip.
    foot, top = (-.03, .25, .02), (.21, .66, -.09)
    way = unit(sub(top, foot))
    m.sweep([(add(foot, mul(way, d)), r, 1) for d, r in ((-.03, .03), (.02, .045), (.07, .05), (.115, .043))], PAINT, 16)
    collar(m, add(foot, mul(way, .135)), .04, .05, BRASS, way, 20)
    m.profile(add(foot, mul(way, .15)), [(0, .034, .8), (.04, .038, 1), (.1, .025, 1), (.19, .021, 1.02), (.27, .029, 1.05), (.315, .026, 1.05), (.335, .012, 1.05), (.338, .001, 1)],
              HONEY, 18, axis=way, ref=(0, 0, 1))
    save(m, "paint_pot")


if __name__ == "__main__":
    paint_pot()
