"""Saving a model, and building only some models of a script."""
import sys

from .core import mul, smooth
from .relief import Relief


def save(m, name):
    """Save a piece of the garden or cottage, with its wood grain, as assets/models/structures/NAME.glb."""
    if isinstance(m, Relief):
        m.grain()
    m.save("structures/"+name,normal_overrides=m.normals)


def hung(m, name, base=1.0):
    """The shader darkens what is near the floor, by the height in the model. Undo that for what hangs, or stands at "base"."""
    for i, (p, c) in enumerate(zip(m.points, m.colors)):
        k = (.73+.27*smooth(-.04, .32, p[1]+base))/(.73+.27*smooth(-.04, .32, p[1]))
        m.colors[i] = mul(c[:3], max(1, min(k, 1/max(max(c[:3]), .01))))
    save(m, name)


def run(builders):
    """Call each builder, or only those named after "--" on the command line."""
    wanted = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    for build in builders:
        if not wanted or build.__name__ in wanted:
            build()
