"""What the neighbors leave behind while they are away: the honesty box for a market counter.
Run with Blender --background --python tools/models/village.py, or plain python with bpy installed.
Follow with finish.py -- honesty_box.
"""
import sys
from pathlib import Path

import bpy  # noqa: F401, before mathutils

sys.path.insert(0, str(Path(__file__).resolve().parent))
from cottage import Relief
from decorations import beam, board, flat, hoop
from furniture import heart_mark, knob
from garden_kit import Z
from market import CREAM, DARK, HONEY, OAK
from structures import BRASS, TEAL, collar, save

SLATE = "4a5560"


def honesty_box():
    """A coin box with a heart on it, and a little slate standing behind for a note. Faces +Z."""
    m = Relief()
    # The box: four planed sides with corner posts, on small feet.
    board(m, 0, .105, .36, .15, .105, .135, OAK, .2, r=.012)
    board(m, 0, .105, .36, .15, -.135, -.105, OAK, .5, r=.012)
    for s in (-1, 1):
        m.block(s*.165, .105, .03, .15, -.11, .11, HONEY, closed=True)
        for z in (-.12, .12):
            m.block(s*.17, .098, .042, .196, z-.021, z+.021, DARK, closed=True)
            collar(m, (s*.17, .17, z), .026, .016, BRASS, n=10)
    # A lid that overhangs, in three boards, with a brass plate round the slot.
    flat(m)
    board(m, 0, -.15, .4, .3, .186, .218, HONEY, .37, r=.03)
    m.plane()
    m.block(0, .222, .16, .012, -.032, .032, BRASS, closed=True)
    m.block(0, .2245, .115, .012, -.0085, .0085, "241b18", closed=True)
    for s in (-1, 1):
        m.block(s*.11, .2, .034, .046, -.158, -.144, BRASS, closed=True)
    heart_mark(m, 0, .098, .137, .04)
    knob(m, (0, .185, .158), .016)
    # The slate leans in a frame behind the box.
    base = .02
    for s in (-1, 1):
        beam(m, (s*.235, base, -.19), (s*.235, base+.5, -.246), .034, .026, DARK, .3+s*.1)
    beam(m, (-.262, base+.2, -.209), (.262, base+.2, -.209), .03, .026, OAK, .4, grain="board")
    beam(m, (-.262, base+.485, -.243), (.262, base+.485, -.243), .034, .028, OAK, .7, grain="board")
    first = len(m.points)
    m.block(0, base+.343, .45, .27, -.234, -.22, SLATE, closed=True)
    for i in range(first, len(m.points)):
        x, y, z = m.points[i]
        m.points[i] = (x, y, z-.11*(y-base-.343))
    for s in (-1, 1):
        beam(m, (s*.2, base, -.36), (s*.2, base+.42, -.25), .022, .02, DARK, .6)
    # A chalk stub on the ledge, and a blue ribbon tied to one corner.
    m.cord([(.1, base+.224, -.196), (.155, base+.224, -.194)], .008, CREAM, 8)
    hoop(m, [((-.235+.03*c, base+.485+.022*s, -.218), .008, 1) for c, s in ((1, 0), (.7, .8), (0, .5), (-.7, .8), (-1, 0), (-.7, -.8), (0, -.4), (.7, -.8))], TEAL, 6, Z)
    save(m, "honesty_box")


if __name__ == "__main__":
    honesty_box()
