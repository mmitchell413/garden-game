"""Statues and signs: a gnome, a cat, a crane and a goat in stone, a carved bear, a driftwood whale, and five signs.

/tmp/bv/bin/python tools/models/statues.py -- NAME, then finish.py -- structures/NAME, paint_marks.py for the signs and
the Godot import. src/world/sign_decor.gd hangs words and pictures on the signs, and has to agree with the places here."""
import sys
from math import cos, pi, sin, sqrt, tau
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import bpy  # noqa: E402, F401  Before anything of mathutils.
import numpy as np  # noqa: E402
from mathutils import noise  # noqa: E402

from kit.core import GOLDEN, O, X, Y, Z, add, cross, mix, mul, paint, smooth, sub, tone, unit  # noqa: E402
from kit.files import hung, run, save  # noqa: E402
from kit.marks import clean, plainly  # noqa: E402
from kit.palette import BAMBOO, BRASS, CREAMY, HAT_RED, HONEY, IRON, LEAF, OAK, PALE_WOOD, PAPER, PINE, RIVER, ROPE, TWIG_BARK, WALNUT  # noqa: E402
from kit.place import around, bend, put, spin  # noqa: E402
from kit.plants import bloom, grass, leaf, moss  # noqa: E402
from kit.relief import Relief  # noqa: E402
from kit.rope import twist, wound  # noqa: E402
from kit.shapes import ball, rod, shaped, soft, thin_solid  # noqa: E402
from kit.stone import creases, fuse, stone  # noqa: E402
from kit.wood import beam, lathe, turned, twig  # noqa: E402

GREY = ("b3aba0", "cfc5b4", "8f8a90")
WARM = ("bfae96", "d8c9ae", "9a8c86")
COOL = ("b9bdbb", "d6d8d0", "959aa3")


# --- Sculpting -----------------------------------------------------------------------------

def chain(points, radii, steps=5, stretch=(1, 1, 1)):
    """Balls in a row, for a limb, a neck or a tail."""
    path = bend([(*p, r) for p, r in zip(points, radii)], steps)
    return [(q[:3], q[3], stretch) for q in path]


def both(balls):
    """The same on the other side."""
    return balls+[((-p[0], p[1], p[2]), r, s) for p, r, s in balls]


def arc(at, wide, high, n=9):
    """A closed, smiling eye: a bow that hangs or stands, in front of "at"."""
    return [(at[0]+wide*(2*i/(n-1)-1), at[1]+high*(1-(2*i/(n-1)-1)**2), at[2]) for i in range(n)]


def thinned(points, faces, triangles):
    """The same skin in fewer triangles, which stay small where it is carved."""
    mesh = bpy.data.meshes.new("thin")
    mesh.from_pydata([tuple(p) for p in points], [], [tuple(f) for f in faces])
    shape = bpy.data.objects.new("thin", mesh)
    scene = bpy.data.scenes.new("thin")
    scene.collection.objects.link(shape)
    thin = shape.modifiers.new("thin", "DECIMATE")
    thin.ratio = min(1, triangles/max(len(faces), 1))
    scene.view_layers[0].update()
    graph = scene.view_layers[0].depsgraph
    graph.update()
    final = bpy.data.meshes.new_from_object(shape.evaluated_get(graph), depsgraph=graph)
    final.calc_loop_triangles()
    out = [v.co.copy() for v in final.vertices], [tuple(t.vertices) for t in final.loop_triangles], [v.normal.copy() for v in final.vertices]
    bpy.data.scenes.remove(scene)
    bpy.data.objects.remove(shape)
    for old in (mesh, final):
        bpy.data.meshes.remove(old)
    return out


def carved(points, cuts):
    """How far each point goes in, and how dark it is down there."""
    p = np.array(points)
    lift, dark = np.zeros(len(p)), np.ones(len(p))
    for line, width, depth in cuts:
        line = np.array(bend(line, 3) if len(line) > 2 else line, float)
        near = np.full(len(p), 9.0)
        for a, b in zip(line, line[1:]):
            along = b-a
            t = np.clip(((p-a) @ along)/max(along @ along, 1e-9), 0, 1)
            near = np.minimum(near, np.linalg.norm(p-(a+t[:, None]*along), axis=1))
        k = np.clip(1-(near/width)**2, 0, 1)
        lift = np.where(k > 0, np.maximum(lift-depth*k, -abs(depth)*1.15) if depth > 0 else lift-depth*k, lift)
        dark *= 1-(min(.72, 50*depth) if depth > 0 else -.12)*k**1.3
    return lift, np.maximum(dark, .3)


def face_lines(points, cuts):
    """Lines given as (x, y) alone are drawn onto the front of the figure, and the others onto the skin nearest to them."""
    p, out = np.array(points), []
    for line, width, depth in cuts:
        if len(line[0]) == 2:
            fine = [q[:2] for q in bend([(x, y, 0) for x, y in line], 3)] if len(line) > 2 else line
            line = []
            for q in fine:
                near = np.linalg.norm(p[:, :2]-np.array(q), axis=1)
                near = near < max(near.min()*1.5, .006)
                line.append((q[0], q[1], p[near][:, 2].max()))
        else:
            line = [tuple(p[np.argmin(np.linalg.norm(p-np.array(q), axis=1))]) for q in (bend(line, 3) if len(line) > 2 else line)]
        out.append((line, width, depth))
    return out


def front(m, x, y):
    """How far the skin comes forward there."""
    near = [p for p in m.points if abs(p[0]-x) < .016 and abs(p[1]-y) < .016]
    return max(p[2] for p in near)


def coat(points, ways, n, long, width, depth, where, seed):
    """Strokes of a chisel that run down over the skin like hair, evenly spread."""
    p, w, out, taken = np.array(points), np.array(ways), [], []
    order = np.random.default_rng(seed).permutation(len(p))
    for i in order:
        if len(out) >= n:
            break
        if not where(p[i], w[i]) or (taken and np.min(np.linalg.norm((np.array(taken)-p[i])*(1, .55, 1), axis=1)) < width*2.3):
            continue
        taken.append(p[i])
        line, at, way = [p[i]], p[i], w[i]
        for _ in range(3):
            down = np.array((.25*sin(at[1]*30+seed), -1, -.25))
            down = down-way*(down @ way)
            size = np.linalg.norm(down)
            if size < .25:
                break
            k = np.argmin(np.linalg.norm(p-(at+down/size*long/3), axis=1))
            at, way = p[k], w[k]
            line.append(at)
        if len(line) > 2:
            out.append(([tuple(q) for q in line], width, depth))
    return out


def sculpt(m, balls, voxel, triangles, seed, tones=GREY, cuts=(), green=.5, rough=.004, shade=None, wood=False, hair=None):
    """One figure out of overlapping balls. "cuts" are lines on its skin as (points, width, depth), and a depth below
    zero raises the line. "shade" gets (point, way) and returns how bright it is there, or a color."""
    points, faces, ways = fuse(balls, voxel*.62, 10**7, rough, seed, 6.0)
    cuts = face_lines(points, cuts)
    if hair:
        cuts += coat(points, ways, *hair, seed)
    lift, _ = carved(points, cuts)
    points, faces, ways = thinned(np.array(points)+np.array(ways)*lift[:, None], faces, triangles)
    p = np.array(points)
    _, dark = carved(p, [(line, width*1.25, depth) for line, width, depth in cuts])
    opened = creases(points, faces, ways, .3)
    high = p[:, 1].max()
    first = len(m.points)
    a, b, c = (paint(t) for t in tones)
    for i, q in enumerate(points):
        broad = .5+.5*noise.noise((q.x*3.1+seed, q.y*2.6, q.z*3.1))
        color = mix(a, b, smooth(.2, .8, broad))
        color = mix(color, c, .5*smooth(.62, .85, noise.noise((q.x*7+seed*2, q.y*5, q.z*7))*.5+.5))
        if not wood:
            # Lichen in pale rings, streaks where rain ran down, and moss on whatever looks up.
            spot = noise.noise((q.x*13, q.y*13+seed, q.z*13))
            color = mix(color, paint("e0d9c2"), .5*smooth(.38, .5, spot))
            color = mul(color, 1-.12*smooth(.1, .5, noise.noise((q.x*16, q.y*1.8+seed, q.z*16))))
            up = ways[i].y*.75+.45*noise.noise((q.x*5, q.y*5+seed, q.z*5))
            color = mix(color, mix(paint("7f9a45"), paint("a9b95a"), broad), green*smooth(.62, .82, up)*(1-.4*smooth(0, high, q.y)))
        k = (.42+.62*opened[i])*dark[i]
        if shade:
            s = shade(q, ways[i])
            if isinstance(s, tuple):
                color = s
            else:
                k *= s
        m.point(tuple(q), mul(color, k*(1.05 if wood else .94)))
    m.faces.extend(tuple(first+k for k in f) for f in faces)
    if wood:
        m.mark("upright", first, seed*.13 % 1)
    else:
        clean(m, first)


def dressed(m, at, half, seed, moss_=.35, triangles=900):
    """A block of cut stone with worn edges."""
    stone(m, at, half, seed, triangles, tones=GREY, moss=moss_, square=.92, rough=.03)


# --- Stone and wooden figures --------------------------------------------------------------

def gnome_statue():
    m = Relief()
    dressed(m, (0, .05, 0), (.36, .075, .34), 11)
    dressed(m, (0, .19, 0), (.29, .1, .27), 12)
    dressed(m, (0, .3, 0), (.33, .045, .31), 13, .5)
    b = .33
    body = [((0, b+.2, 0), .185, (1.08, 1, 1)), ((0, b+.3, .012), .19, (1.05, 1, .98)), ((0, b+.4, 0), .165, (1.05, 1, .95)), ((0, b+.12, .0), .19, (1.1, .75, 1.02))]
    body += both([((.095, b+.045, .075), .078, (.95, .75, 1.3)), ((.095, b+.04, .15), .066, (1, .8, 1))])
    # Arms: one hand on the spade, the other on his belly.
    body += chain([(.17, b+.43, 0), (.265, b+.34, .03), (.27, b+.3, .15)], (.07, .062, .05))
    body += [((.268, b+.3, .185), .052, (1, 1.05, 1))]
    body += chain([(-.17, b+.43, 0), (-.27, b+.31, .04), (-.13, b+.245, .185)], (.07, .062, .046))
    body += [((-.1, b+.24, .197), .05, (1.2, .85, .8))]
    head = (0, b+.6, .02)
    body += [(head, .135, (1.02, .95, .98)), ((0, b+.6, .16), .043, (1.05, .95, 1))]
    body += both([((.062, b+.568, .118), .04, (1, .85, .8)), ((.138, b+.6, .02), .032, (.6, 1.1, .9))])
    # Whiskers and a beard down to the belt.
    body += both(chain([(.02, b+.548, .15), (.075, b+.53, .145), (.12, b+.548, .11)], (.03, .028, .012), 3))
    body += [((0, b+.5, .085), .1, (1.08, .9, .8)), ((0, b+.42, .125), .09, (.98, 1, .65)), ((0, b+.33, .16), .066, (.9, 1.1, .6)), ((.01, b+.26, .178), .037, (.8, 1.3, .6))]
    # The hat, bent at its tip.
    body += [(around(i*tau/22, .145, b+.69+.006*sin(i)), .034, (1, .9, 1)) for i in range(22)]
    body += chain([(0, b+.695, .01), (0, b+.785, 0), (.012, b+.89, -.015), (.05, b+.99, -.035), (.105, b+1.04, -.05), (.14, b+1.025, -.055)], (.145, .118, .083, .052, .034, .022), 6)
    cuts = [([(s*.062-.027, b+.614), (s*.062-.015, b+.63), (s*.062, b+.636), (s*.062+.015, b+.63), (s*.062+.027, b+.614)], .01, .015) for s in (-1, 1)]
    # Curling locks in the beard, and hairs in the whiskers.
    cuts += [([(s*(.012+.021*k), b+.515-.012*k), (s*(.02+.021*k), b+.44), (s*(.008+.017*k), b+.37), (s*(.012+.008*k), b+.27+.022*k)], .0085, .012) for s in (-1, 1) for k in range(4)]
    cuts += [([(s*.022, b+.553-.012*k), (s*.07, b+.538-.011*k), (s*.115, b+.55-.006*k)], .0055, .007) for s in (-1, 1) for k in range(2)]
    cuts += [([around(a, .24, b+.215) for a in (i*tau/24 for i in range(25))], .05, .02), ([around(a, .205, b+.2) for a in (i*tau/24 for i in range(25))], .03, -.008)]
    cuts += [([around(a, .16, b+.735) for a in (i*tau/24 for i in range(25))], .012, .008)]
    cuts += [([(s*.095+dx, b+.065, .225), (s*.095+dx, b+.095, .13)], .007, .006) for s in (-1, 1) for dx in (-.02, .02)]
    cuts += [([around(a, .25, b+.135) for a in (i*tau/24 for i in range(25))], .017, -.011)]
    sculpt(m, body, .0125, 24000, 3, GREY, cuts, .75)
    # A buckle on his belt, and two buttons below it.
    first = len(m.points)
    y = b+.213
    z = front(m, .035, y)-.004
    ring = [(.035+.034*sx, y+.028*sy, z) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1), (-1, -1))]
    for p, q in zip(ring, ring[1:]):
        reach = mul(unit(sub(q, p)), .007)
        m.sweep([(sub(p, reach), .0085, 1), (add(q, reach), .0085, 1)], "c9c6b8", 8, Z)
    m.sweep([((.035, y, z+.002), .006, 1), ((.069, y, z+.002), .006, 1)], "c9c6b8", 7, Z)
    for by in (b+.165, b+.115):
        ball(m, (.03, by, front(m, .03, by)), (.0145, .0145, .008), "c9c6b8", 14)
    clean(m, first)
    # His spade is stone too.
    k = Relief()
    s = [((.275, b+.03+.5*i/40, .215), .017, (1, 1.2, 1)) for i in range(4, 41)]
    s += [((.22+.11*i/8, b+.545, .215), .019, (1.2, 1, 1)) for i in range(9)]
    s += [((.275+.045*x, b+.0+.03*y, .215), .036, (1, 1, .38)) for x in (-1, 0, 1) for y in (0, 1, 2, 3) if not (y == 0 and x)]
    sculpt(k, s, .008, 1500, 5, GREY, (), .2)
    m.merge(k) if hasattr(m, "merge") else put(m, k, O)
    # A real flower grew in a crack.
    for i in range(5):
        leaf(m, (-.2, .345, .19), unit((cos(1.3*i), .7, sin(1.3*i))), .07, LEAF[i % 3], .2)
    rod(m, [(-.2, .34, .19), (-.215, .42, .2), (-.21, .47, .215)], .005, "7da04a", 6)
    bloom(m, (-.21, .475, .22), (-.1, .6, .8), .034, "f6efdf", sides=20)
    grass(m, ((-.33, .3), (.36, .2), (.3, -.3), (-.36, -.18)), .15)
    save(m, "gnome_statue")


def stone_cat():
    m = Relief()
    body = both([((.062, .085, -.03), .078, (.85, 1.05, 1.2)), ((.05, .022, .085), .03, (.95, .75, 1.35))])
    body += chain([(0, .1, -.045), (0, .17, -.02), (0, .245, .025), (0, .3, .045)], (.098, .092, .074, .06), 5)
    body += both(chain([(.036, .2, .06), (.038, .12, .085), (.036, .035, .09)], (.036, .029, .025), 5))
    body += [((0, .365, .062), .078, (1.12, .92, .95))]+both([((.019, .345, .12), .03, (1, .8, .9)), ((.045, .35, .09), .04, (1, .9, .9))])
    body += [((0, .36, .146), .0105, (1.3, .8, .8))]
    body += both([((.048+.012*i/5, .405+.058*i/5, .055), .029-.0215*i/5, (1, 1.1, .6)) for i in range(6)])
    body += chain([(.05, .035, -.13), (.13, .03, -.08), (.155, .03, .01), (.12, .03, .095), (.05, .03, .14), (-.02, .032, .145)], (.034, .034, .032, .03, .028, .019), 6)
    cuts = [([(s*.038-.02, .37), (s*.038-.011, .382), (s*.038, .3865), (s*.038+.011, .382), (s*.038+.02, .37)], .0062, .009) for s in (-1, 1)]
    cuts += [([(0, .35), (0, .337)], .0048, .006)]+[([(0, .337), (s*.013, .329), (s*.028, .337)], .0048, .007) for s in (-1, 1)]
    cuts += [([(s*.05, .35-.009*k), (s*.08, .354-.015*k)], .0032, .004) for s in (-1, 1) for k in range(3)]
    cuts += [([(-.026+.026*k, .432), (-.02+.02*k, .407)], .0052, .005) for k in range(3)]
    cuts += [([(s*.056, .452), (s*.053, .432)], .009, .007) for s in (-1, 1)]
    cuts += [([(s*.09, .2-.045*k, -.07), (s*.05, .225-.045*k, -.12+.005*k), (0, .215-.045*k, -.15)], .008, .006) for s in (-1, 1) for k in range(3)]
    cuts += [([(s*(.045+.011*j), .035, .125), (s*(.045+.011*j), .015, .13)], .0035, .005) for s in (-1, 1) for j in (-1, 1)]
    cuts += [([(s*.1, .16, .02), (s*.112, .09, .035), (s*.075, .045, .055)], .007, .006) for s in (-1, 1)]
    sculpt(m, body, .0062, 15000, 8, WARM, cuts, .55, .0022)
    save(m, "stone_cat")


def carved_bear():
    m = Relief()
    # He sits on the stump that he was cut from.
    lathe(m, O, [(-.02, .36, .7), (.0, .375, .85), (.08, .35, .95), (.17, .345, 1), (.18, .335, 1.05), (.181, .002, 1)], TWIG_BARK, 40)
    b = .175
    body = [((0, b+.2, -.03), .235, (1.05, .95, .98)), ((0, b+.33, -.02), .205, (1.02, 1, .95)), ((0, b+.45, -.01), .16, (1.08, .9, .95)), ((0, b+.2, .055), .19, (1, 1, .9))]
    body += both(chain([(.12, b+.1, .05), (.19, b+.085, .17), (.2, b+.09, .27)], (.105, .088, .075), 4))+both([((.2, b+.105, .315), .082, (1, 1.1, .55))])
    body += both(chain([(.17, b+.45, .0), (.245, b+.35, .06), (.2, b+.27, .18), (.115, b+.27, .225)], (.082, .075, .064, .058), 5))
    head = (0, b+.66, .03)
    body += [(head, .165, (1.08, .95, .95)), ((0, b+.615, .16), .078, (1.1, .85, 1)), ((0, b+.65, .232), .028, (1.25, .85, .7))]
    body += both([((.125, b+.79, .0), .056, (1, 1, .6)), ((.1, b+.6, .1), .07, (.9, .8, .9))])
    cuts = [([(0, b+.63, .25), (0, b+.59, .245)], .007, .009)]
    cuts += [([(0, b+.59, .245), (s*.03, b+.572, .236), (s*.055, b+.583, .215)], .007, .009) for s in (-1, 1)]
    cuts += [([(s*.125, b+.785, .06), (s*.125, b+.8, .05)], .028, .014) for s in (-1, 1)]
    # The strokes of the chisel, all over his coat and never on his face, belly or paws.
    fur = (230, .055, .0085, .0045, lambda q, w: b+.03 < q[1] < b+.78 and not (q[1] > b+.5 and w[2] > .1) and not (abs(q[0]) < .12 and w[2] > .3) and q[2] < .3)
    for s in (-1, 1):
        for k in range(3):
            cuts.append(([(s*.2+.028*(k-1), b+.16, .352), (s*.2+.028*(k-1), b+.14, .36)], .012, .008))
        cuts.append(([(s*.2, b+.085, .365), (s*.2+.001, b+.09, .365)], .035, .009))

    def shade(q, way):
        # A paler face, belly and soles, where the bark side was cut away deepest.
        if (q.y > b+.5 and q.z > .15 and abs(q.x) < .1 and q.y < b+.665) or (q.z > .335 and q.y < b+.2):
            nose = q.z > .222 and q.y > b+.63 and abs(q.x) < .036
            return tone("5a3d30") if nose else tone("e6bf86", 1)
        return 1.0
    sculpt(m, body, .0135, 24000, 6, ("bf7f48", "d59a5c", "9c6238"), cuts, 0, .003, shade, True, fur)
    first = len(m.points)
    for s in (-1, 1):
        ball(m, (s*.066, b+.692, .176), (.0165, .019, .012), "3a2a25", 16)
        ball(m, (s*.066+.005, b+.699, .1865), (.005, .005, .003), "fff4e0", 8)
    clean(m, first)
    # A pot of honey in his arms, with its dipper.
    at = (0, b+.205, .27)
    first = len(m.points)
    soft(m, at, [(0, .055, .75), (.012, .07, .9), (.06, .092, 1), (.12, .088, 1), (.15, .066, 1.03), (.165, .072, 1.08), (.178, .07, 1.1), (.176, .058, .9), (.16, .05, .8)], "8fb0bd", 32, caps=False)
    m.profile(add(at, (0, .165, 0)), [(0, .056, .95), (.004, .03, 1.05), (.005, .001, 1.1)], "f0a93a", 24)
    for i, (a, long) in enumerate(((.3, .06), (-.5, .085), (1.1, .04))):
        rod(m, [add(at, around(a, .066, .17)), add(at, around(a, .083, .15)), add(at, around(a, .096, .15-long))], .0095, "f0a93a", 8, end=.011)
    clean(m, first)
    turned(m, add(at, (.02, .15, -.01)), add(at, (.075, .27, .02)), .008, PINE, [(0, 1, 1), (.7, .9, 1), (.75, 1.7, 1), (.8, 1.1, .8), (.85, 1.8, 1), (.9, 1.1, .8), (.95, 1.6, 1.05), (1, .5, 1.05)], .3, 12)
    for a in (.7, 2.4, 4.4):
        moss(m, around(a, .33, .1), .06, 6, .022)
    grass(m, ((-.36, .2), (.37, .12), (.1, -.38), (-.2, -.34)), .15)
    save(m, "carved_bear")


def stone_crane():
    m = Relief()
    stone(m, (0, .06, 0), (.3, .11, .24), 31, 1000, tones=COOL, moss=.7, square=.3)
    stone(m, (-.2, .03, .15), (.12, .07, .1), 33, 400, tones=COOL, moss=.6)
    b = .74
    # Legs of bamboo, with their knots where the knees are.
    for s, z in ((-1, .02), (1, -.03)):
        path = [(s*.045, .12, z+.01), (s*.05, .4, z), (s*.045, b-.05, z-.02)]
        for lo, hi in zip(path, path[1:]):
            rod(m, [lo, hi], .0155, BAMBOO, 12, curve=False)
        for y in (.24, .4, .56):
            m.profile((s*.049, y, z+.002), [(-.012, .0155, .9), (-.004, .0195, 1.05), (.004, .0195, 1.05), (.012, .0155, .85)], "c4a556", 14)
        for a in (-.6, 0, .6, pi):
            rod(m, [(s*.045, .165, z+.01), add((s*.045, .162, z+.01), around(a, .04)), add((s*.045, .15, z+.01), around(a, .085 if a < 3 else .055))], .0105, "c9ad5c", 7, end=.005)
    body = [((0, b, -.02), .13, (.92, .92, 1.25)), ((0, b+.035, .09), .112, (.92, .95, 1.1)), ((0, b-.015, -.16), .092, (.95, .8, 1.3))]
    body += both([((.07, b+.02, -.05+.0), .1, (.55, .85, 1.45)), ((.062, b-.01, -.2), .066, (.6, .75, 1.6))])
    body += [((.029*x, b-.045-.02*k-.01*abs(x), -.25-.05*k), .046-.0055*k, (.95, .62, 1.6)) for x in (-1.5, -.5, .5, 1.5) for k in range(5)]
    body += chain([(0, b+.06, .15), (0, b+.17, .225), (0, b+.3, .225), (0, b+.42, .17), (0, b+.52, .165), (0, b+.585, .2)], (.088, .058, .043, .036, .034, .038), 7)
    body += [((0, b+.6, .215), .05, (.88, .9, 1.15))]
    body += chain([(0, b+.595, .26), (0, b+.578, .33), (0, b+.556, .42)], (.024, .0165, .007), 6)
    body += both([((.036, b+.607, .236), .0105, (.8, 1, 1))])
    cuts = [([(s*.0445, b+.607, .234), (s*.0445, b+.607, .238)], .006, .005) for s in (-1, 1)]
    cuts += [([(s*.022, b+.592, .265), (s*.014, b+.577, .33), (s*.006, b+.557, .4)], .0045, .004) for s in (-1, 1)]
    for s in (-1, 1):
        # Three rows of feathers on each wing.
        cuts += [([(s*.115, b+.085-.05*r, .06-.01*r), (s*.13, b+.05-.055*r, -.08), (s*.105, b+.02-.045*r, -.24)], .009, .009) for r in range(3)]
        cuts += [([(s*.128, b+.07-.052*r-.012*k % .03, .03-.062*k), (s*.13, b+.03-.052*r, .005-.062*k)], .0065, .006) for r in range(3) for k in range(5)]
    cuts += [([(.035*x, b-.02, -.2), (.035*x, b-.07, -.32), (.035*x, b-.12, -.44)], .008, .007) for x in (-1, 0, 1)]

    def shade(q, way):
        # The red cap that cranes wear, worn thin by the rain.
        if q.y > b+.617 and .15 < q.z < .262:
            return mix(paint("b9493d"), paint("b3aba0"), .25+.3*noise.noise((q.x*40, q.y*40, q.z*40)))
        if .1 < q.y-b < .5 and q.z > .1:
            return .86
        return 1.0
    sculpt(m, body, .0095, 20000, 14, COOL, cuts, .5, .003, shade)
    first = len(m.points)
    for s in (-1, 1):
        ball(m, (s*.0425, b+.606, .238), (.006, .0095, .0095), "33302f", 12)
    clean(m, first)
    moss(m, (-.12, .15, -.08), .09, 9, .028)
    grass(m, ((-.32, .1), (.31, .08), (.05, -.27), (.12, .26)), .22)
    save(m, "stone_crane")


def mountain_goat():
    m = Relief()
    stone(m, (.02, .1, -.06), (.36, .17, .4), 41, 1300, tones=GREY, moss=.6, square=.25)
    stone(m, (-.06, .19, .22), (.2, .13, .19), 42, 700, tones=GREY, moss=.55, square=.3)
    stone(m, (.27, .06, .22), (.15, .1, .13), 43, 400, tones=GREY, moss=.6)
    b = .74
    body = chain([(0, b, -.3), (0, b+.03, -.12), (0, b+.05, .06), (0, b+.06, .17)], (.165, .185, .185, .165), 6, (.92, 1, 1))
    body += [((0, b+.14, .04), .13, (.8, .9, 1.3))]
    legs = {(.085, .17): .3, (-.085, .2): .32, (.09, -.27): .24, (-.09, -.33): .22}
    for (x, z), y in legs.items():
        body += chain([(x*.95, b-.05, z*.92), (x*1.05, b-.2, z+.005), (x*1.05, y+.12, z-.01*(z < 0)), (x*1.05, y+.03, z+.01)], (.1, .066, .043, .046), 6)
        body += [((x*1.05, y+.008, z+.018), .05, (.95, .75, 1.12))]
    # Shaggy skirts below its belly and around its thighs.
    for i in range(16):
        a = i*tau/16
        body += chain([(.13*sin(a), b-.1, .05+.27*cos(a)-.1), (.14*sin(a), b-.2-.025*(i % 2), .05+.28*cos(a)-.1)], (.06, .018), 4)
    body += chain([(0, b+.12, .18), (0, b+.25, .27), (0, b+.34, .32)], (.14, .108, .09), 5)
    body += [((0, b+.375, .35), .088, (.92, 1, 1))]+chain([(0, b+.36, .38), (0, b+.32, .45), (0, b+.295, .49)], (.078, .06, .049), 5)
    body += chain([(0, b+.27, .45), (0, b+.2, .455), (0, b+.12, .45)], (.038, .03, .01), 5)
    body += both(chain([(.075, b+.395, .32), (.13, b+.385, .3), (.17, b+.36, .29)], (.026, .025, .01), 4, (1, .7, 1)))
    body += both(chain([(.036, b+.44, .345), (.045, b+.54, .335), (.056, b+.63, .275), (.068, b+.665, .185), (.078, b+.63, .1)], (.036, .034, .029, .022, .01), 7))
    body += chain([(0, b+.08, -.44), (0, b+.13, -.49), (0, b+.15, -.52)], (.05, .036, .014), 4)
    body += both([((.064, b+.392, .408), .0175, (.8, 1, 1.1))])
    cuts = [([(s*.08, b+.392, .398), (s*.078, b+.392, .418)], .0125, .012) for s in (-1, 1)]
    cuts += [([(s*.06, b+.418, .43), (s*.082, b+.416, .408), (s*.082, b+.405, .385)], .0085, .009) for s in (-1, 1)]
    cuts += [([(s*.018, b+.315, .53), (s*.02, b+.305, .53)], .009, .008) for s in (-1, 1)]+[([(0, b+.29, .538), (s*.03, b+.272, .51)], .0065, .007) for s in (-1, 1)]
    for s in (-1, 1):
        # Rings around the horns.
        horn = bend([(s*.036, b+.45, .345), (s*.045, b+.54, .335), (s*.056, b+.63, .275), (s*.068, b+.665, .185)], 5)
        cuts += [([add(q, (.04*cos(a), .028*sin(a), .028*sin(a))) for a in (j*tau/8 for j in range(9))], .0075, .006) for q in horn[1::2]]
    fur = (260, .085, .0098, .0075, lambda q, w: q[1] > b-.24 and q[1] < b+.24 and q[2] < .33 and w[1] > -.5)
    for (x, z), y in legs.items():
        cuts.append(([(x*1.05, y+.02, z+.075), (x*1.05, y-.02, z+.075)], .008, .009))

    def shade(q, way):
        if q.y > b+.46 and abs(q.x) > .012:
            return .82
        return .84 if q.y < .4 and any(abs(q.x-x*1.05) < .06 and abs(q.z-z) < .08 and q.y < y+.035 for (x, z), y in legs.items()) else 1.08
    sculpt(m, body, .0125, 28000, 17, WARM, cuts, .5, .003, shade, hair=fur)
    first = len(m.points)
    for s in (-1, 1):
        ball(m, (s*.0745, b+.393, .409), (.0095, .0135, .0155), "3a2f2c", 14)
        ball(m, (s*.082, b+.399, .4145), (.003, .0042, .0042), "fff4e0", 8)
    clean(m, first)
    # Somebody was afraid it would be cold up there.
    first = len(m.points)
    n = 60
    for k in range(3):
        ring = [(.135*cos(a), b+.2+.03*(k-1)-.055*sin(a)+.004*sin(9*a+k), .245+.012*k+.13*sin(a)) for a in (i*tau/n for i in range(n+1))]
        twist(m, ring, .023, ("c8473a", "f2e2c0", "c8473a")[k], 9, 9)
    for s, long in ((-1, .25), (1, .19)):
        path = [(-.05+.028*s, b+.13, .375), (-.055+.035*s, b+.04, .395), (-.06+.04*s, b+.13-long, .385)]
        for k in (-1, 0, 1):
            twist(m, [add(p, (.021*k, 0, -.004*abs(k))) for p in bend(path, 6)], .0145, ("c8473a", "f2e2c0", "c8473a")[k+1], 12, 7)
        for k in range(6):
            q = add(path[-1], (.013*(k-2.5), .0, 0))
            rod(m, [q, add(q, (.004*sin(k), -.045, .004))], .0055, HAT_RED, 5, end=.004)
    ball(m, (-.05, b+.14, .385), (.036, .034, .03), HAT_RED, 14)
    plainly(m, first)
    grass(m, ((-.36, .12), (.38, -.05), (.1, -.46), (-.25, .36), (.4, .3)), .18)
    save(m, "mountain_goat")


def driftwood_whale():
    """It swims towards +X, a little off the ground, over whatever is planted below."""
    from kit.shells import scallop
    from outdoor_sets import drift
    m = Relief()
    y = .6
    for s, x in ((-1, .24), (1, -.2)):
        drift(m, [(x, -.06, .0), (x+.01, .25, .012*s), (x-.005, y-.08, 0)], (.036, .031, .027), s+2, 1, n=14)
    b = Relief()
    # A blunt log for the body, that thins out and lifts towards the tail.
    drift(b, [(.6, y+.02, 0), (.56, y+.03, 0), (.4, y+.045, 0), (.1, y+.035, 0), (-.2, y+.01, 0), (-.45, y+.04, 0), (-.64, y+.14, 0), (-.74, y+.24, 0)], (.09, .15, .2, .205, .155, .092, .054, .04), .7, 0, n=34, twist=.5, way="board")
    for s in (-1, 1):
        # Weathered splints follow its sides from head to tail.
        for i, (y0, r, x0, x1) in enumerate(((.165, .034, .5, -.42), (.095, .04, .58, -.52), (.02, .042, .6, -.56), (-.055, .038, .57, -.44), (-.12, .03, .48, -.3))):
            wide = sqrt(max(.01, .205**2-(y0-.04)**2))
            mid = (x0+x1)/2
            drift(b, [(x0, y+y0*.75+.015, wide*.72*s), (x0-.13, y+y0+.01, wide*1.0*s), (mid+.1, y+y0*1.05+.0, wide*1.04*s), (mid-.2, y+y0*.8, wide*.8*s), (x1, y+y0*.35+.06, .05*s)],
                  (r*.5, r*.95, r, r*.85, r*.25), i*1.7+s, i, .55, (0, .3*(y0 > 0), s), 12, twist=.5, way="board")
        # Fins, worn flat by the sea.
        drift(b, [(.26, y-.08, .17*s), (.17, y-.16, .27*s), (.04, y-.22, .37*s), (-.05, y-.235, .42*s)], (.03, .062, .055, .014), s+4, 1, .3, (0, 1, .25*s), 14, twist=.3)
        # Each half of the tail is one curved piece.
        drift(b, [(-.7, y+.22, .0), (-.77, y+.29, .1*s), (-.87, y+.33, .21*s), (-.97, y+.31, .3*s)], (.04, .072, .06, .012), s+6, 0, .3, (.4, 1, 0), 14, twist=.3)
        # A shell and a dark pebble for an eye.
        q = len(b.points)
        at = (.43, y+.055, .22*s)
        scallop(b, add(at, (0, -.036, -.008*s)), (0, 0, s), (0, 1, 0), .072, ("f3e6cf", "d8b48c"))
        ball(b, add(at, (.0, .0, .014*s)), (.021, .021, .012), "2c2629", 16)
        ball(b, add(at, (.007, .007, .0245*s)), (.0055, .0055, .003), "fff4e0", 8)
        plainly(b, q)
    # One smile goes around its nose, laid on the wood.
    skin = np.array(b.points)
    smile = []
    for x, dy, z in bend([(.4, .0, -.3), (.47, -.045, -.27), (.58, -.06, -.2), (.68, -.05, -.09), (.72, -.045, 0), (.68, -.05, .09), (.58, -.06, .2), (.47, -.045, .27), (.4, .0, .3)], 5):
        out = np.array((x-.38, 0, z))
        out /= np.linalg.norm(out)
        # The farthest wood that way, at this height.
        off = skin-np.array((.38, y+dy, 0))
        along = off @ out
        side = np.linalg.norm(off-along[:, None]*out, axis=1)
        at = along[(side < .03) & (along > 0)].max()
        smile.append((.38+out[0]*at, y+dy, out[2]*at))
    for _ in range(2):
        smile = smile[:1]+[tuple((np.array(a)+2*np.array(c)+np.array(e))/4) for a, c, e in zip(smile, smile[1:], smile[2:])]+smile[-1:]
    q = len(b.points)
    rod(b, smile, .0115, "5b4a44", 8, end=.005, curve=False)
    plainly(b, q)
    # Cord holds the tail on.
    wound(b, (-.625, y+.13, 0), (-1, .9, 0), .058, .009, 5)
    # The spout, of thin willow that curls over, with drops of sea glass.
    top = (.2, y+.24, 0)
    lathe(b, (.2, y+.225, 0), [(0, .035, .7), (.02, .04, 1), (.028, .032, 1.05), (.022, .018, .6)], WALNUT, 18, caps=False)
    for i in range(7):
        a = i*tau/7+.2
        far = .13+.03*(i % 2)
        path = bend([top, add(top, around(a, .02, .13)), add(top, around(a, far*.55, .235+.02*(i % 3))), add(top, around(a, far, .19)), add(top, around(a, far*1.1, .12))], 5)
        rod(b, path, .0075, ("b98f4c", "a5803f")[i % 2], 7, end=.004, curve=False)
        q = len(b.points)
        end = path[-1]
        b.profile(add(end, (0, -.04, 0)), [(0, .001, .9), (.006, .011, .95), (.018, .0135, 1.05), (.032, .006, 1.1), (.042, .001, 1.1)], ("9fd0cf", "bfe0d2", "8fbfd0")[i % 3], 12)
        clean(b, q)
    put(m, b, O)
    grass(m, ((.28, .06), (-.24, -.07), (.2, -.08), (-.17, .09)), .2)
    save(m, "driftwood_whale")


# --- Signs ---------------------------------------------------------------------------------

MARKER = (0, .43, .018)


def plant_marker():
    """A stake with a small framed board. The game puts the picture of a plant on it."""
    m = Relief()
    turned(m, (0, -.1, -.012), (0, .5, -.012), .019, OAK, [(0, .4, .7), (.15, 1, .85), (.9, 1, 1), (1, .9, 1.05)], .3, 12)
    x, y, z = MARKER
    first = len(m.points)
    outline = [(.15*(abs(cos(a))**.55)*(1 if cos(a) > 0 else -1), y+.15*(abs(sin(a))**.55)*(1 if sin(a) > 0 else -1)) for a in (i*tau/48 for i in range(48))]
    shaped(m, outline, -.004, .014, "f3e3bd", .006)
    m.mark("board", first, .35)
    # A bent willow rim, tied at the foot.
    ring = [(1.03*px, y+1.03*(py-y), .008) for px, py in outline]
    for k in range(2):
        rod(m, [add(p, (0, 0, .011*k-.004)) for p in ring+ring[:1]], .0105, ("b98f4c", "8a6a38")[k], 8)
    wound(m, (0, y-.155, .003), Y, .021, .006, 4)
    leaf(m, (.012, y-.15, .02), (.8, .5, .4), .06, LEAF[0], .2)
    leaf(m, (-.012, y-.15, .02), (-.8, .4, .4), .052, LEAF[1], .2)
    grass(m, ((.05, .03), (-.06, -.02)), .11)
    save(m, "plant_marker")
    # What is painted on it while nothing grows nearby.
    m = Relief()
    for s, k, size in ((-1, 0, .075), (1, 1, .085)):
        shaped(m, [(s*(.012+size*t), .012+size*(.55*t+w*sin(pi*t)**.8)) for w, ts in ((.33, range(13)), (-.22, range(11, 0, -1))) for t in (q/12 for q in ts)], 0, .004, LEAF[k], .0015)
    m.sweep([((.004*sin(q), -.075+.017*q, .002), .0055, 1) for q in range(6)], LEAF[1], 7, Z)
    clean(m)
    hung(m, "plant_marker_sprout", .6)


def fingerpost():
    m = Relief()
    turned(m, (0, -.1, 0), (0, 1.94, 0), .05, OAK, [(0, 1.05, .7), (.08, 1.15, .85), (.2, 1.02, .95), (.6, .95, 1), (.93, .95, 1.03), (.95, 1.35, 1.06), (.97, 1.3, 1.05), (.98, .8, 1), (1, .6, 1)], .3, 20)
    # A gnome's hat keeps the rain out of the end grain.
    first = len(m.points)
    m.sweep([((0, 1.915, 0), .1, .8), ((0, 1.925, 0), .104, .95), ((0, 1.95, 0), .086, 1), ((.004, 2.03, 0), .06, 1.03), ((.02, 2.1, 0), .034, 1.05), ((.05, 2.145, 0), .018, 1.06), ((.078, 2.14, 0), .006, 1.05)], HAT_RED, 26, Z, soften=True)
    plainly(m, first)
    for i in range(6):
        a = i*tau/6+.3
        stone(m, around(a, .13, .02), (.085+.02*(i % 2), .06, .07), 60+i, 200, moss=.6)
    grass(m, ((.2, .1), (-.18, .13), (.03, -.21)), .2)
    save(m, "fingerpost")
    # One arm, that starts at the post and points along +X. The words go on both sides.
    for k, color in enumerate(("e9d3a2", "dfe3c4", "f0cfae")):
        m = Relief()
        first = len(m.points)
        outline = [(-.07, -.066), (.2, -.07), (.47, -.064), (.485, -.09), (.6, .0), (.485, .09), (.47, .064), (.2, .068), (-.07, .07), (-.085, .0)]
        fine = []
        for (ax, ay), (bx, by) in zip(outline, outline[1:]+outline[:1]):
            fine += [(ax+(bx-ax)*t/4, ay+(by-ay)*t/4) for t in range(4)]
        shaped(m, fine, .043, .067, color, .007)
        m.mark("board", first, .2+.3*k)
        first = len(m.points)
        for x, y in ((-.0, .035), (-.0, -.035)):
            ball(m, (x, y, .068), (.011, .011, .006), IRON, 10)
        clean(m, first)
        beam(m, (-.0, -.055, .03), (-.0, .055, .03), .05, .035, WALNUT, k)
        hung(m, "fingerpost_arm_%d" % k, 1.4)


SLATE_TILT = .2


def chalkboard():
    """An easel with a slate that leans back. What is chalked on it lies on the plane of the slate."""
    m = Relief()
    front = Relief()
    # The frame, with its foot at the origin, before it is leaned back.
    for s in (-1, 1):
        beam(front, (s*.27, -.02, 0), (s*.27, 1.07, 0), .055, .034, CREAMY[1], s+.2)
    for y, h in ((1.03, .07), (.27, .06)):
        beam(front, (-.3, y, .003), (.3, y, .003), h, .036, CREAMY[2], y, "board")
    beam(front, (-.25, .225, .035), (.25, .225, .035), .02, .05, HONEY, .4, "board")
    first = len(front.points)
    skin_ = [[(-.25+.5*c/14, .29+.72*r/18, .004) for c in range(15)] for r in range(19)]
    thin_solid(front, skin_, Z, .012, lambda r, c: mul(tone("46574f"), .95+.1*noise.noise((r*.35, c*.4, 2))+.14*smooth(.1, .5, noise.noise((r*.16, c*.2, 5)))))
    clean(front, first)
    first = len(front.points)
    for x, c in ((-.12, "fbf3e2"), (-.03, "f1a9a0"), (.05, "f3d679")):
        front.profile((x, .247, .043), [(0, .001, .9), (.0, .0085, .95), (.05, .0085, 1), (.052, .006, 1.05), (.052, .001, 1.05)], c, 10, X, ref=Y)
    shaped(front, [(.13, .237), (.2, .237), (.2, .262), (.13, .262)], .028, .058, "d8b48c", .004)
    clean(front, first)
    put(m, front, (0, 0, .16), spin(X, -SLATE_TILT))
    back = Relief()
    for s in (-1, 1):
        beam(back, (s*.24, -.02, 0), (s*.24, 1.02, 0), .045, .03, OAK, s+.7)
    beam(back, (-.26, .3, 0), (.26, .3, 0), .05, .026, OAK, .3, "board")
    put(m, back, (0, 0, -.235), spin(X, .185))
    for s in (-1, 1):
        ball(m, (s*.255, 1.02, -.05), (.018, .018, .018), BRASS, 12)
        twist(m, bend([(s*.255, .34, .085), (s*.25, .3, -.03), (s*.245, .33, -.165)], 5), .0065, ROPE, 26)
    grass(m, ((-.33, .17), (.32, .12)), .13)
    save(m, "chalkboard")
    chalk_drawings()


def ring_(x, y, r, a0=0, a1=tau, n=26, wide=1.0):
    n = max(n, int((22 if r < .02 else 42)*abs(a1-a0)/tau)+1)
    return [(x+r*wide*cos(a0+(a1-a0)*i/n), y+r*sin(a0+(a1-a0)*i/n)) for i in range(n+1)]


def chalk_drawings():
    """Ten kinds of weather, in the order of DayWeather.Kind, then six other drawings. Lines of chalk around the origin."""
    W, G, P, B, L = "fbf6e6", "ffdf7a", "ffb0a2", "a5d8ee", "bfe39a"
    cloud = lambda x=0, y=.03, k=1.0: [(x+k*px, y+k*py) for px, py in ring_(-.075, 0, .05, pi*.5, pi*1.5, 12)+[(0, -.05)]+ring_(.085, -.005, .045, -pi*.5, pi*.4, 12)+ring_(.03, .045, .052, -.1, pi*.75, 14)+ring_(-.04, .04, .043, pi*.35, pi*1.05, 12)]
    sun = lambda x, y, r: [(G, ring_(x, y, r))]+[(G, [(x+r*1.35*cos(a), y+r*1.35*sin(a)), (x+r*1.85*cos(a), y+r*1.85*sin(a))]) for a in (i*tau/10 for i in range(10))]
    drops = lambda n, long, color=B, y=-.055: [(color, [(-.09+.18*i/(n-1), y-.02*(i % 2)), (-.1+.18*i/(n-1), y-.02*(i % 2)-long)]) for i in range(n)]
    flake = lambda x, y, r: [(W, [(x-r*cos(a), y-r*sin(a)), (x+r*cos(a), y+r*sin(a))]) for a in (0, pi/3, 2*pi/3)]
    smile = lambda x, y, r: [(P, ring_(x, y, r, -pi*.85, -pi*.15, 10)), (W, ring_(x-r*.6, y+r*.4, r*.12)), (W, ring_(x+r*.6, y+r*.4, r*.12))]
    wavy = lambda y, x0, x1, h=.012, c=W: (c, [(x0+(x1-x0)*i/24, y+h*sin(i*.8)) for i in range(25)])
    pictures = [
        sun(0, .01, .06)+smile(0, .005, .03),
        [(W, cloud()), (W, cloud(.035, -.095, .5))],
        [(W, cloud(0, .06, .8))]+[wavy(-.02-.03*i, -.12+.02*(i % 2), .1+.02*(i % 2)) for i in range(4)],
        [(W, cloud())]+drops(4, .022),
        [(W, cloud())]+drops(6, .055),
        [(W, cloud()), (G, [(.018, -.03), (-.03, -.082), (.02, -.08), (-.018, -.14)])]+drops(2, .05),
        [(W, [(-.13, .035), (.05, .035)]+ring_(.05, .07, .035, -pi/2, pi*.9, 16)), (W, [(-.1, 0), (.1, 0)]+ring_(.1, -.03, .03, pi/2, -pi*.9, 16)), (W, [(-.13, -.035), (.02, -.035)]+ring_(.02, -.06, .025, pi/2, -pi*.9, 14)), (L, [(-.09, .085), (-.06, .1), (-.03, .085), (-.06, .07), (-.09, .085)])],
        [(W, cloud())]+[(B, ring_(-.08+.05*i, -.07-.03*(i % 2), .012, n=12)) for i in range(4)],
        [(W, cloud(0, .06, .8))]+flake(-.07, -.04, .026)+flake(.01, -.075, .03)+flake(.085, -.035, .024),
        sun(0, .03, .05)+[wavy(-.075-.028*i, -.1, .1, .01, P) for i in range(2)],
        # A gnome who says hello, a fish, a pot of tea, a sleeping cat, a bee and a heart.
        [(P, [(-.075, .022), (-.05, .06), (-.02, .11), (.02, .145), (.055, .135), (.03, .1), (.05, .06), (.075, .022)]), (P, [(-.085, .018)]+[(-.085+.17*i/12, .012-.012*sin(pi*i/12)) for i in range(13)]), (W, [(-.062, .0), (-.072, -.03), (-.06, -.068), (-.03, -.1), (.0, -.122), (.03, -.1), (.06, -.068), (.072, -.03), (.062, .0)]), (P, ring_(0, -.018, .016)), (W, ring_(-.03, -.012, .004, n=8)), (W, ring_(.03, -.012, .004, n=8)), (W, ring_(0, -.044, .024, -pi*.9, -pi*.1, 10)), (W, [(-.03, -.066), (-.02, -.09)]), (W, [(.03, -.066), (.02, -.09)])],
        [(B, ring_(-.01, 0, .05, .35, tau-.35, 30, 1.7)), (B, [(.07, .017), (.13, .05), (.115, 0), (.13, -.05), (.07, -.017)]), (W, ring_(-.055, .012, .007, n=10)), (B, ring_(-.03, 0, .035, -.9, .9, 8)), (W, ring_(-.115, .05, .008, n=10)), (W, ring_(-.13, .08, .011, n=12))],
        [(W, ring_(0, -.02, .062, pi*.62, pi*2.38, 30, 1.15)), (W, [(-.045, .036), (.045, .036)]), (W, ring_(0, .049, .01, n=12)), (W, [(.066, -.045), (.092, -.02), (.106, .02), (.122, .036)]), (W, [(.071, -.008), (.085, .012), (.094, .034), (.122, .036)]), (W, ring_(-.07, -.018, .036, pi*.36, pi*1.64, 14)), (P, ring_(0, -.02, .02, n=14)), (W, [(.03+.0, .075), (.022, .095), (.036, .11), (.028, .13)])],
        [(W, ring_(.01, -.03, .055, -.1, pi*.74, 24, 1.6)), (W, [(-.05, -.06), (.02, -.062), (.085, -.06), (.097, -.036)]), (W, [(.097, -.036), (.128, -.03), (.132, .0), (.112, .012)]), (W, ring_(-.075, -.025, .036, n=22)), (W, [(-.105, .0), (-.108, .035), (-.086, .01)]), (W, [(-.064, .01), (-.045, .036), (-.045, .0)]), (P, ring_(-.09, -.02, .008, -pi, 0, 6)), (P, ring_(-.062, -.02, .008, -pi, 0, 6)), (B, [(-.02, .06), (.01, .06), (-.02, .035), (.01, .035)]), (B, [(.035, .105), (.075, .105), (.035, .07), (.075, .07)])],
        [(G, ring_(0, -.01, .042, n=26, wide=1.45)), (W, [(-.02, .03), (-.02, -.05)]), (W, [(.012, .032), (.012, -.052)]), (W, ring_(-.015, .062, .028, -.6, pi+.4, 14)), (W, ring_(.03, .056, .024, -.9, pi, 14)), (W, [(-.05, .02), (-.062, .044), (-.082, .05)]), (W, [(-.034, .028), (-.04, .058), (-.056, .072)]), (W, ring_(-.042, .0, .004, n=8))]+[(P, [(.07+.07*sin(q), -.055-.05*(1-cos(q))*.9+.02*q) for q in (.55*i, .55*i+.17, .55*i+.33)]) for i in range(5)],
        [(P, [(.0, -.09)]+[(.1*(sin(q)**3), .085*(.8125*cos(q)-.3125*cos(2*q)-.125*cos(3*q)-.0625*cos(4*q))+.01) for q in (pi+.25+(tau-.5)*i/36 for i in range(37))]+[(.0, -.09)]), (W, ring_(-.035, .035, .02, pi*.5, pi, 8))],
    ]
    for i, lines in enumerate(pictures):
        m = Relief()
        for k, (color, line) in enumerate(lines):
            path = [(1.62*x, 1.62*y, .0) for j, (x, y) in enumerate(line) if not j or abs(x-line[j-1][0])+abs(y-line[j-1][1]) > 1e-5]
            # A new stroke begins at every sharp corner, or the line would pinch there.
            strokes = [path[:1]]
            for j in range(1, len(path)):
                strokes[-1].append(path[j])
                if j+1 < len(path):
                    a, b = unit(sub(path[j], path[j-1])), unit(sub(path[j+1], path[j]))
                    if sum(p*q for p, q in zip(a, b)) < .7:
                        strokes.append(path[j:j+1])
            for stroke in strokes:
                a, b = unit(sub(stroke[1], stroke[0])), unit(sub(stroke[-1], stroke[-2]))
                stroke = [sub(stroke[0], mul(a, .003))]+stroke+[add(stroke[-1], mul(b, .003))]
                m.sweep([(p, .0074*(.55 if j in (0, len(stroke)-1) else 1+.13*sin(1.3*j+k)), .95+.07*sin(2.1*j)) for j, p in enumerate(stroke)], color, 6, Z)
        m.points = [(p[0], p[1], .16*p[2]) for p in m.points]
        clean(m)
        hung(m, "chalk_%d" % i, 1)


HOOK = (.2, 1.42, 0)


def hanging_sign():
    m = Relief()
    x = -.36
    turned(m, (x, -.1, 0), (x, 1.66, 0), .042, CREAMY[1], [(0, 1.05, .7), (.08, 1.3, .85), (.16, 1.3, .95), (.19, 1, 1), (.9, .95, 1), (.93, 1.3, 1.04), (.96, 1.1, 1), (.975, .8, .95), (1, .6, 1)], .3, 18)
    ball(m, (x, 1.7, 0), (.05, .05, .05), CREAMY[2], 20)
    beam(m, (x-.05, 1.47, 0), (.47, 1.47, 0), .05, .045, CREAMY[2], .4, "board")
    # A brace that grew in a curl.
    twig(m, [(x+.03, 1.14, 0), (x+.09, 1.27, 0), (x+.2, 1.37, 0), (x+.34, 1.45, 0)], .021, .014, "b98f4c", 2, n=10)
    twig(m, [(x+.09, 1.27, 0), (x+.17, 1.25, .0), (x+.2, 1.31, 0), (x+.16, 1.335, 0)], .012, .006, "b98f4c", 4, n=8)
    wound(m, (x, 1.47, 0), Y, .044, .009, 3)
    for i in range(5):
        stone(m, add((x, 0, 0), around(i*tau/5+.4, .12, .02)), (.08, .055, .065), 80+i, 200, moss=.6)
    grass(m, ((x+.17, .1), (x-.15, .12), (x, -.19)), .18)
    save(m, "hanging_sign")
    # The board, hung from its loops at the origin.
    m = Relief()
    first = len(m.points)
    outline = []
    for i in range(56):
        a = i*tau/56
        k = (abs(cos(a))**3.2+abs(sin(a))**3.2)**(-1/3.2)
        outline.append((.235*k*cos(a), -.31+.2*k*sin(a)+.018*cos(4*a)))
    shaped(m, outline, -.016, .016, CREAMY[0], .008)
    m.mark("board", first, .4)
    first = len(m.points)
    for z in (-.018, .018):
        rod(m, [(px*.9, -.31+(py+.31)*.9, z) for px, py in outline+outline[:1]], .0065, HONEY, 6)
    plainly(m, first)
    for s in (-1, 1):
        for q in range(2):
            twist(m, bend([(s*.15, -.165, .021*(1-2*q)), (s*.15, -.11, .027*(1-2*q)), (s*.15, -.05, .034*(1-2*q)), (s*.15, .02, .034*(1-2*q)), (s*.15, .075, 0)], 4), .0065, "b98f4c", 24)
    first = len(m.points)
    for s in (-1, 1):
        for z in (-1, 1):
            ball(m, (s*.15, -.165, .021*z), (.0135, .0135, .009), BRASS, 12)
    clean(m, first)
    hung(m, "hanging_sign_board", 1.42)
    sign_pictures()


def sign_pictures():
    """Eight carved and painted pictures, seen from the front. The game turns a second one to the back."""
    def round_(x, y, rx, ry, n=30):
        return [(x+rx*cos(i*tau/n), y+ry*sin(i*tau/n)) for i in range(n)]

    def strawberry_(m):
        shaped(m, [(.085*sin(a)*(1+.12*cos(a)), -.012+.1*cos(a)-(.012 if cos(a) > .9 else 0)) for a in (i*tau/34 for i in range(34))], 0, .02, HAT_RED, .008, .008)
        for r in range(4):
            for i in range(4-r % 2):
                x, y = (.036*(i-1.5+.5*(r % 2)))*(1-.16*r), .04-.036*r
                ball(m, (x, y, .027), (.0045, .0065, .003), "f8dc8a", 7)
        for i in range(5):
            leaf(m, (0, .078, .02), (sin(-1.3+.65*i), .35+.2*cos(1.3-.65*i)-.35, .22), .075, LEAF[i % 3], .2)
        rod(m, [(0, .08, .02), (.012, .12, .024)], .007, "7da04a", 7)

    def teapot_(m):
        blue = "6f9fb8"
        m.sweep([((-.06, .045, .012), .011, .95), ((-.115, .04, .012), .011, 1), ((-.12, -.03, .012), .011, 1), ((-.065, -.045, .012), .011, .95)], blue, 9, Z, soften=True)
        m.sweep([((.06, -.02, .012), .024, .9), ((.1, .01, .012), .016, 1), ((.125, .06, .012), .013, 1.05)], blue, 10, Z, soften=True)
        shaped(m, round_(0, -.012, .085, .073), 0, .022, blue, .008, .01)
        shaped(m, round_(0, .062, .045, .014), 0, .024, "87b3c9", .005)
        ball(m, (0, .085, .014), (.013, .013, .012), "f4e3bd", 12)
        bloom(m, (0, -.012, .033), Z, .034, "fbf1d8", sides=20)

    def bee_(m):
        for s in (-1, 1):
            shaped(m, [(s*.02+.034*cos(a)*1.0+s*.022, .058+.05*sin(a)+.012*s*cos(a)) for a in (i*tau/24 for i in range(24))], 0, .01, "dcebf0", .004)
        shaped(m, round_(0, -.012, .092, .056), 0, .022, "f0b63c", .008, .012)
        for x, h in ((-.03, .05), (.01, .054), (.05, .046)):
            m.sweep([((x+.006*(1-(t/4-1)**2), -.012+h*(t/4-1), .022+.013*(1-(t/4-1)**2)), .009, 1) for t in range(9)], "57413a", 7, Z)
        ball(m, (-.066, 0, .03), (.007, .008, .005), "3a2c2a", 10)
        for s in (0, 1):
            tip = (-.135+.055*s, .062+.03*s, .018)
            rod(m, bend([(-.07+.012*s, .024+.008*s, .015), (-.092+.018*s, .05+.012*s, .018), tip], 4), .0042, "57413a", 6)
            ball(m, tip, (.0075, .0075, .006), "57413a", 8)

    def moon_(m):
        # A crescent does not reach around its middle, so it is made of short lengths.
        m.sweep([((.078*cos(a)-.012, .078*sin(a), .014), .004+.026*sin(q)**.8, 1) for q, a in ((pi*i/28, pi*.3+(tau-pi*.6)*i/28) for i in range(29))], "f3cf6a", 14, Z, soften=True)
        for x, y, r in ((.045, .03, .024), (.075, -.045, .016), (.02, -.02, .013)):
            shaped(m, [((r if q % 2 == 0 else .44*r)*sin(q*pi/5)+x, (r if q % 2 == 0 else .44*r)*cos(q*pi/5)+y) for q in range(10)], 0, .014, "fbf1d8", .003)

    def fish_(m):
        shaped(m, [(.052, .0), (.085, .04), (.118, .055), (.106, .0), (.118, -.055), (.085, -.04)], 0, .014, "d9803c", .005)
        shaped(m, round_(-.018, 0, .088, .052), 0, .022, "e8964a", .008, .01)
        shaped(m, [(-.03, .042), (.03, .042), (.012, .078), (-.02, .07)], 0, .014, "d9803c", .005)
        for c in range(3):
            m.sweep([((-.01+.026*c+.012*cos(a), .03*sin(a)*(1-.15*c), .031-.002*c), .0035, 1) for a in (-1.2+2.4*i/10 for i in range(11))], "fbe6bd", 6, Z)
        ball(m, (-.07, .012, .026), (.009, .009, .005), "fbf6e6", 12)
        ball(m, (-.071, .012, .03), (.005, .005, .004), "2c2629", 9)

    def tulip_(m):
        rod(m, bend([(0, .01, .01), (.004, -.05, .012), (0, -.12, .01)], 4), .007, "7da04a", 8)
        for s in (-1, 1):
            leaf(m, (0, -.11, .012), (.55*s, .8, .12), .12, LEAF[s > 0], .2)
        for s in (-1, 1):
            shaped(m, [(s*.03+.032*cos(a)+s*.012*sin(a), .04+.058*sin(a)) for a in (i*tau/22 for i in range(22))], 0, .017, "e58a93", .006, .006)
        shaped(m, [(.034*cos(a), .036+.062*sin(a)) for a in (i*tau/22 for i in range(22))], .003, .025, "f0a3a8", .007, .008)

    def toadstool_(m):
        shaped(m, [(-.03, .01), (-.026, -.06), (-.045, -.105), (.045, -.105), (.026, -.06), (.03, .01)], 0, .018, "f6ead0", .006)
        shaped(m, [(.1*cos(a), .005+.095*sin(a)) for a in (pi*i/20 for i in range(21))]+[(-.06, -.012), (0, -.018), (.06, -.012)], 0, .026, HAT_RED, .009, .01)
        for x, y, r in ((-.05, .04, .014), (.0, .062, .016), (.05, .035, .013), (.012, .018, .011), (-.022, .012, .008)):
            ball(m, (x, y, .032), (r, r, .006), "fbf3e2", 14)

    def boot_(m):
        shaped(m, [(-.055, .1), (.02, .1), (.022, .02), (.03, -.02), (.075, -.035), (.1, -.06), (.1, -.088), (-.055, -.088), (-.058, .0)], 0, .024, "7c9a5a", .008, .006)
        shaped(m, [(-.062, -.082), (.106, -.082), (.106, -.103), (.0, -.103), (-.01, -.096), (-.02, -.107), (-.062, -.107)], 0, .028, "5a4a40", .004)
        shaped(m, [(-.063, .112), (.03, .112), (.03, .088), (-.063, .088)], 0, .03, "fbe6bd", .005)
        rod(m, [(-.03, .11, .012), (-.035, .15, .014)], .005, "7da04a", 6)
        bloom(m, (-.036, .158, .018), Z, .026, "f6cf5c", sides=16)
        bloom(m, (.0, .14, .018), Z, .021, "f0a3a8", sides=16)
        rod(m, [(-.002, .11, .012), (.0, .135, .014)], .0045, "7da04a", 6)
        m.points = [(.84*p[0]-.012, .84*p[1]-.018, p[2]) for p in m.points]

    for i, draw in enumerate((strawberry_, teapot_, bee_, moon_, fish_, tulip_, toadstool_, boot_)):
        m = Relief()
        draw(m)
        clean(m)
        m.points = [(1.12*p[0], 1.12*p[1], p[2]) for p in m.points]
        hung(m, "hanging_sign_picture_%d" % i, 1.1)


if __name__ == "__main__":
    run((gnome_statue, stone_cat, carved_bear, driftwood_whale, stone_crane, mountain_goat, plant_marker, fingerpost, chalkboard, hanging_sign))
