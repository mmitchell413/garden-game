"""Tell the shader what a part is made of.

Brown, long parts get wood grain by themselves when they are saved. These say otherwise. All of them take
"first", the count of points before the part was made: first = len(m.points)."""
from .core import MARKINGS


def plainly(m, first):
    """Everything since "first" is cloth, clay or paint, and gets no wood grain."""
    for i in range(first, len(m.points)):
        m.regions.setdefault(i, (0, 0))


def clean(m, first=0):
    """Smooth things such as glass, china and close felt, without the brush strokes that other plain parts get."""
    for i in range(first, len(m.points)):
        if m.regions.get(i, (0, 0))[0] == 0:
            m.regions[i] = (27, 0)


def grained(m, first, way, seed):
    """Everything since "first" is one piece of wood, with its grain along "way": board, upright or lengthwise."""
    for i in range(first, len(m.points)):
        m.regions[i] = (MARKINGS[way], seed % 1)
