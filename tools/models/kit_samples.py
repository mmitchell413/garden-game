"""Draw one example of every helper in the kit, with its name, for docs/modeling. Needs Blender or the bpy package:
    python3 tools/models/kit_samples.py
Add -- NAME [NAME ...] for only some modules of the kit, such as wood or cloth.

A helper without an example is an error, so add one here with each new helper. The game's shader adds wood
grain, growth rings and brush strokes that these pictures don't have. As in the game, faces are only drawn
from their front, so a part that is inside out has holes here too.
"""
import inspect
import random
import sys
from math import cos, pi, sin, tau
from pathlib import Path

import bpy

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(Path(__file__).resolve().parent))
from kit import cloth, motifs, plants, pottery, rope, shapes, shells, stone, wood  # noqa: E402
from kit.core import O, X, Y, Z, add, mix, paint, tone  # noqa: E402
from kit.palette import (BRASS, BRICK, CLAY_DARK, CREAM, HONEY, LAVENDER, LEAF, LINEN, MOSS, MUSTARD, OAK, ROPE, ROSE, SAGE, SHELLS, SLATE, STRAW,  # noqa: E402
                         TEAL, WILLOW, WILLOW_DARK)
from kit.place import bend, circle, disc, put, span, spin  # noqa: E402
from kit.relief import Relief  # noqa: E402

PAGES = {"shapes": shapes, "wood": wood, "plants": plants, "motifs": motifs, "rope": rope, "cloth": cloth, "pottery": pottery, "stone": stone, "shells": shells}
# Steps of other helpers, or kept only for older models.
NOT_SHOWN = {"beam_inside_out", "cone_scale", "clump", "small_oval", "fuse", "creases", "ripe_strawberry", "ivy"}
WAVY = ((-.4, 0, 0), (-.15, .16, 0), (.12, -.05, .1), (.4, .12, 0))


def post(m, r=.05, high=.4):
    m.profile(O, [(-high/2, r*.9, .8), (-high/2+.02, r, 1), (high/2-.02, r, 1), (high/2, r*.9, 1.1)], OAK, 20)


def mound(m):
    """A smooth hump for things that cover a surface."""
    first = len(m.faces)
    m.profile(O, [(0, .2, .8), (.06, .19, .9), (.12, .14, 1), (.15, .07, 1), (.16, .004, 1)], MOSS[0], 24)
    return first


def tipped(m, angle, draw):
    """Lean a part that lies flat towards the camera."""
    part = Relief()
    draw(part)
    put(m, part, O, spin(X, angle))


def trunk(m):
    standing = Relief()
    wood.log(standing, 0, 0, .12, -.2, .2, "85563a", 1)
    put(m, standing, O, spin(X, -pi/2))
    for y, wide in ((-.11, .1), (.0, .08), (.09, .06)):
        plants.shelf_fungus(m, pi/2, .12, y, wide)


def mossy_log(m):
    wood.log(m, 0, 0, .15, -.3, .3, "85563a", 1)
    plants.turf(m, lambda u, v: (-.16*cos(.3+2.5*u), .16*sin(.3+2.5*u), .44*v-.22), 44, 50, high=.035, clumps=34, fleck=0,
                edge=lambda u, v: min(u, 1-u, v, 1-v)*9)


def around_post(t):
    return .058*cos(tau*t), 0, .058*sin(tau*t)


def star(points=5):
    return [((.2 if i % 2 == 0 else .1)*sin(i*pi/points), (.2 if i % 2 == 0 else .1)*cos(i*pi/points)) for i in range(points*2)]


def table(m):
    wood.planks(m, .3, .03, disc(.4), .4, 5, (HONEY, "c98a50", "d9a062"))


def basket(m):
    ribs = [(.2*cos(i*tau/18), 0, .2*sin(i*tau/18)) for i in range(18)]
    for p in ribs:
        m.cord([p, add(p, (0, .17, 0))], .008, WILLOW_DARK, 6, X)
    for row in range(6):
        rope.weaver(m, [add(p, (0, .02+.026*row, 0)) for p in ribs], .014, (WILLOW, WILLOW_DARK)[row == 3], row, way=lambda p: (p[0]*5, 0, p[2]*5), closed=True)


def rag(m):
    path = [(.06*sin(9*t), .2-.4*t, .05*cos(7*t)) for t in (i/16 for i in range(17))]
    cloth.cloth(m, path, X, .16, .014, lambda t, v, side: paint(ROSE if int(t*8) % 2 else LINEN))


SAMPLES = {
    # shapes
    "oval": lambda m: shapes.oval(m, O, (.12, .16, .1), ROSE, 24),
    "ball": lambda m: shapes.ball(m, O, (.14, .14, .14), MUSTARD, 28),
    "hoop": lambda m: shapes.hoop(m, [(p, .02, 1) for p in circle(O, Z, .15, 40)], BRASS, 10, Z),
    "patch": lambda m: shapes.patch(m, [[(p[0], p[1], .05*(1-k*k)) for p in circle(O, Z, .17*k, 28)] for k in (.05, .4, .75, 1)], CREAM, (1.05, 1, .95, .8), Z),
    "collar": lambda m: (post(m, .05), shapes.collar(m, O, .066, .07, BRASS, n=24)),
    "shaped": lambda m: shapes.shaped(m, star(), 0, .05, MUSTARD, .012, .02),
    "sheet": lambda m: shapes.sheet(m, 14, 20, lambda u, v: (.4*v-.2, .3*u-.15, .03*sin(9*v)*u), lambda u, v: mix(paint(SLATE), paint(CREAM), .5*u), False, back=.006),
    "skin": lambda m: shapes.skin(m, 14, 30, lambda u, v: ((.05+.13*u*u)*cos(tau*v), .3*u, (.05+.13*u*u)*sin(tau*v)), lambda u, v: tone(TEAL, .8+.3*u), ("heart", (0, .15, 0)), back=.006),
    "thin_solid": lambda m: shapes.thin_solid(m, [[(.36*j/12-.18, .3*i/8-.15, .06*sin(pi*j/12)) for j in range(13)] for i in range(9)], Z, .02, lambda i, j: paint(BRICK, .9+.02*i)),
    "soft": lambda m: shapes.soft(m, O, [(0, .06, .8), (.03, .1, .95), (.14, .13, 1), (.24, .06, 1), (.3, .08, 1.1)], TEAL),
    "rod": lambda m: shapes.rod(m, bend(WAVY, 8), .02, WILLOW, 10, end=.008, curve=False),
    # wood
    "board": lambda m: wood.board(m, 0, 0, .5, .14, 0, .04, HONEY, .3),
    "beam": lambda m: wood.beam(m, (-.22, -.1, 0), (.22, .12, 0), .08, .08, OAK, .2),
    "lathe": lambda m: wood.lathe(m, O, [(0, .1, .8), (.03, .11, 1), (.06, .04, .9), (.2, .05, 1), (.26, .12, 1), (.32, .14, 1.1), (.33, .02, 1)], HONEY, 32, wood="upright"),
    "turned": lambda m: [wood.turned(m, (x, 0, 0), (x, .5, 0), .04, OAK, rows) for x, rows in ((-.14, wood.TURNED), (0, wood.STOUT), (.14, wood.TAPER))],
    "bowed": lambda m: wood.bowed(m, span(-.25, .25), lambda x: 0, lambda x: .12+.05*cos(6*x), lambda x: -.9*x*x, .03, HONEY),
    "planks": table,
    "knob": lambda m: wood.knob(m, O, .05),
    "daisy_knob": lambda m: wood.daisy_knob(m, O, .06, sides=24),
    "drawer": lambda m: wood.drawer(m, 0, 0, .44, .2, 0, HONEY, .3, wood.knob),
    "turned_feet": lambda m: wood.turned_feet(m, .16, .1, .12, .05),
    "apron": lambda m: wood.apron(m, .3, .5, .34, .1, OAK),
    "sawn": lambda m: wood.sawn(m, O, .15, .4),
    "log": lambda m: wood.log(m, 0, 0, .1, -.25, .25, "85563a", 1),
    "bark_round": lambda m: wood.bark_round(m, .18, .22),
    "twig": lambda m: wood.twig(m, WAVY, .022, .012, steps=12),
    "cut_end": lambda m: wood.cut_end(m, O, Z, .1),
    "cane": lambda m: [wood.cane(m, (x, -.22, 0), (x, .22+.04*i, 0), .032, seed=i) for i, x in enumerate((-.08, 0, .08))],
    "hood_tiles": lambda m: wood.hood_tiles(m, [(0, .22), (.07, .18), (.14, .12), (.2, .05), (.24, .01)], SLATE, 18, .009),
    # plants
    "sprig": lambda m: plants.sprig(m, 0, 0, 0, .6, .16, .06, LEAF[0], sides=24),
    "flower": lambda m: plants.flower(m, 0, 0, 0, .14, CREAM, sides=24),
    "plume": lambda m: plants.plume(m, (-.15, -.08, 0), (.16, .1, 0), .05, LEAF[1], Z),
    "blossom": lambda m: tipped(m, .75, lambda p: plants.blossom(p, O, .15, ROSE, 8)),
    "bloom": lambda m: plants.bloom(m, O, (.2, .5, 1), .14, "f2a65a", True, sides=24),
    "marigold": lambda m: plants.marigold(m, O, (0, .5, 1), .14, ("e8792c", "f0a53c")),
    "pansy": lambda m: plants.pansy(m, O, (0, .2, 1), .14, LAVENDER, sides=24),
    "tuft": lambda m: plants.tuft(m, O, .18, .24, 14),
    "petal": lambda m: tipped(m, .6, lambda p: [plants.petal(p, O, i*tau/8, .3, 1.0, .2, .045, "eebcbd", "dd8c97") for i in range(8)]),
    "lily_pad": lambda m: tipped(m, .8, lambda p: plants.lily_pad(p, O, .19, .4)),
    "petals": lambda m: plants.petals(m, O, (0, .5, 1), .15, 5, "9fb8e0", "f2c45a", rows=10, columns=8),
    "grassy": lambda m: plants.grassy(m, (-.05, 0, 0), (.08, .3, 0), .018, LEAF[1]),
    "grass_tuft": lambda m: plants.grass_tuft(m, 0, 0, 0, 12, .26, random.Random(2), width=.01),
    "cushion_moss": lambda m: plants.cushion_moss(m, O, (.2, .1, .18), 1),
    "leaf_litter": lambda m: tipped(m, .8, lambda p: plants.leaf_litter(p, O, .5, .26, "b5763f", teeth=.2)),
    "acorn_cap": lambda m: plants.acorn_cap(m, O, (0, 1, .2), .12),
    "moss": lambda m: plants.moss(m, O, .16, 16),
    "grass": lambda m: plants.grass(m, ((-.1, 0), (.1, .04), (0, -.1)), .24),
    "pinecone": lambda m: plants.pinecone(m, O, .16, .2, 0),
    "blade": lambda m: plants.blade(m, (-.18, -.06, 0), (.18, .08, 0), .08, LEAF[0], Z, teeth=.2),
    "turf": lambda m: mossy_log(m),
    "coat": lambda m: plants.coat(m, mound(m), 420, .035, .014, MOSS),
    "moss_pad": lambda m: plants.moss_pad(m, O, (.2, .1, .17), 400, 2),
    "spray": lambda m: plants.spray(m, (0, -.1, 0), (0, 1, .1), .24, 7),
    "stalk": lambda m: [plants.stalk(m, (x, 0, 0), (x*2.4, .32, 0), STRAW[i], .009) for i, x in enumerate((-.05, 0, .05))],
    "ear": lambda m: plants.ear(m, (0, -.12, 0), (.2, 1, 0), .26),
    "acorn": lambda m: plants.acorn(m, O, .1, HONEY),
    "apple": lambda m: plants.apple(m, O, .14),
    "strawberry": lambda m: plants.strawberry(m, O, .13, fine=True),
    "leaf": lambda m: [plants.leaf(m, (x, -.12, 0), (x*.6, 1, .5), .26, c) for x, c in ((-.14, "6f9345"), (0, "7f9f4e"), (.14, "5f8540"))],
    "leafy": lambda m: plants.leafy(m, (0, 0, 0), (0, .5, 1), .2, 7, ("6f9345", "7f9f4e", "5f8540")),
    "trailing": lambda m: plants.trailing(m, [(-.2, .16, 0), (-.05, .19, .05), (.05, .05, .08), (.03, -.2, .06)], 10),
    "ivy_leaf": lambda m: [plants.ivy_leaf(m, (x, y, 0), Z, .13, i) for i, (x, y) in enumerate(((-.13, .06), (.02, .14), (.13, 0)))],
    "shelf_fungus": lambda m: tipped(m, .3, trunk),
    # motifs
    "fern_mark": lambda m: motifs.fern_mark(m, -.15, 0, 0, .3),
    "vine": lambda m: motifs.vine(m, [(x/10, .05*sin(x*1.4)) for x in range(-3, 4)], 0, .035, blooms=((-.2, .05*sin(-2.8), .03, ROSE), (.1, .05*sin(1.4), .03, CREAM)), sides=24),
    # rope
    "rope": lambda m: rope.rope(m, [(.15*cos(i*tau/12), .15*sin(i*tau/12)) for i in range(12)], 0, .022),
    "lash": lambda m: (post(m), rope.lash(m, around_post, .012)),
    "twist": lambda m: rope.twist(m, bend(WAVY, 8), .025, turns=16),
    "wound": lambda m: (post(m), rope.wound(m, O, Y, .058, .011, 6)),
    "bind": lambda m: (post(m), rope.bind(m, O, Y, .05, 4, .01)),
    "cord": lambda m: rope.cord(m, bend(WAVY, 6), .013),
    "plait": lambda m: rope.plait(m, bend(WAVY, 4), .025, STRAW),
    "weaver": basket,
    # cloth
    "cushion": lambda m: cloth.cushion(m, O, (.4, .16, .4), ROSE, spin(X, pi/2-.2), button=BRASS),
    "pad": lambda m: cloth.pad(m, O, (.22, .06, .18), SAGE),
    "piping": lambda m: cloth.piping(m, circle(O, Y, .15, 40), CREAM, .014),
    "rush": lambda m: cloth.rush(m, .42, .38, 0),
    "seam_flower": lambda m: cloth.seam_flower(m, O, Z, .12, sides=24),
    "sewn": lambda m: (cloth.pad(m, (0, 0, -.05), (.18, .18, .05), LINEN), cloth.sewn(m, (0, 0, .012), Z, .11, motifs.heart_mark)),
    "cloth": rag,
    "puff": lambda m: cloth.puff(m, O, (.17, .13, .14), 3),
    "fleece": lambda m: cloth.fleece(m, O, (.17, .13, .14), 3),
    "wisp": lambda m: cloth.wisp(m, bend(WAVY, 14), .07, 2),
    # pottery
    "cloth_lid": lambda m: pottery.cloth_lid(m, 0, .14, BRICK, ROPE, check=CREAM),
    "pot": lambda m: pottery.pot(m, O, Y, .16, .3, trim=CLAY_DARK),
    "cup": lambda m: pottery.cup(m, O, .12, TEAL),
    "soil": lambda m: pottery.soil(m, O, .18, .05, clods=24),
    # stone
    "stone": lambda m: stone.stone(m, O, (.2, .13, .17), 3, 900),
    "lump": lambda m: stone.lump(m, O, (.16, .12, .15), 2),
    "rock": lambda m: stone.rock(m, O, (.18, .1, .14), 5, spin(Z, .3), triangles=300, square=.5),
    "pebble": lambda m: [stone.pebble(m, (x, 0, 0), (.08, .05, .07), c, i+.3, moss=.5*i) for i, (x, c) in enumerate(((-.09, "c9bda9"), (.09, "a9a49e")))],
    "hollow_trunk": lambda m: stone.hollow_trunk(m, lambda a: .8+.12*sin(3*a), 2, .3),
    # shells
    "scallop": lambda m: shells.scallop(m, (0, -.12, 0), Z, Y, .26, SHELLS[1]),
    "whelk": lambda m: shells.whelk(m, (0, -.15, 0), (.2, 1, 0), .16, SHELLS[0]),
}
for mark in ("acorn", "apple", "berry", "heart", "sun", "wheat", "rose"):
    SAMPLES[mark+"_mark"] = lambda m, draw=getattr(motifs, mark+"_mark"): draw(m, 0, 0, 0, .14, **({} if draw is motifs.heart_mark else {"sides": 24}))
# Ways to color a cushion or a pad.
PATTERNS = {"patched": cloth.patched((ROSE, SAGE, MUSTARD, SLATE), 4, 4), "striped": cloth.striped((ROSE, LINEN), 8)}
for name, pattern in PATTERNS.items():
    SAMPLES[name] = lambda m, color=pattern: cloth.cushion(m, O, (.4, .16, .4), color, spin(X, pi/2-.2))


def helpers(module):
    """The public helpers that a module defines, in their order."""
    own = [(f.__code__.co_firstlineno, n) for n, f in inspect.getmembers(module, inspect.isfunction) if f.__module__ == module.__name__]
    return [n for _, n in sorted(own) if not n.startswith("_") and n not in NOT_SHOWN]


def material(name, vertex):
    out = bpy.data.materials.new(name)
    out.use_nodes = True
    nodes = out.node_tree.nodes
    shader = nodes["Principled BSDF"]
    shader.inputs["Roughness"].default_value = .9
    if vertex:
        color = nodes.new("ShaderNodeVertexColor")
        color.layer_name = "paint"
        out.node_tree.links.new(color.outputs["Color"], shader.inputs["Base Color"])
        # The game leaves out faces that are seen from behind.
        links, output = out.node_tree.links, nodes["Material Output"]
        behind, gone, choose = nodes.new("ShaderNodeNewGeometry"), nodes.new("ShaderNodeBsdfTransparent"), nodes.new("ShaderNodeMixShader")
        links.new(behind.outputs["Backfacing"], choose.inputs[0])
        links.new(shader.outputs[0], choose.inputs[1])
        links.new(gone.outputs[0], choose.inputs[2])
        links.new(choose.outputs[0], output.inputs["Surface"])
    else:
        shader.inputs["Base Color"].default_value = (.06, .035, .025, 1)
    return out


def linear(c):
    return c/12.92 if c <= .04045 else ((c+.055)/1.055)**2.4


def page(name, module):
    names = helpers(module)
    missing = [n for n in names if n not in SAMPLES]
    if missing:
        raise SystemExit("No example in kit_samples.py for: "+", ".join(missing))
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    painted, ink = material("painted", True), material("ink", False)
    font = bpy.data.fonts.load(str(ROOT/"assets/fonts/Fredoka.ttf"))
    columns = min(6, len(names))
    rows = -(-len(names)//columns)
    turn, tip = spin(Y, -.5), spin(X, .42)
    for i, helper in enumerate(names):
        m = Relief()
        SAMPLES[helper](m)
        points = [tip(turn(p)) for p in m.points]
        low, high = ([f(p[k] for p in points) for k in range(3)] for f in (min, max))
        size = .76/max(high[0]-low[0], (high[1]-low[1])*1.1)
        x, y = i % columns, -(i//columns)*1.2
        points = [((p[0]-(low[0]+high[0])/2)*size+x, (p[1]-(low[1]+high[1])/2)*size+y, (p[2]-low[2])*size) for p in points]
        mesh = bpy.data.meshes.new(helper)
        mesh.from_pydata(points, [], m.faces)
        layer = mesh.color_attributes.new("paint", "FLOAT_COLOR", "POINT")
        layer.data.foreach_set("color", [v for c in m.colors for v in (*map(linear, c[:3]), 1)])
        mesh.shade_smooth()
        mesh.materials.append(painted)
        scene.collection.objects.link(bpy.data.objects.new(helper, mesh))
        across = max(max(p[k] for p in m.points)-min(p[k] for p in m.points) for k in range(3))
        for text, high, drop in ((helper, .115, .54), (f"{across:.2f}", .075, .635)):
            words = bpy.data.curves.new(helper, "FONT")
            words.body, words.size, words.align_x, words.font = text, high, "CENTER", font
            words.materials.append(ink)
            label = bpy.data.objects.new("label", words)
            label.location = (x, y-drop, .02)
            scene.collection.objects.link(label)
    wide, tall = columns, rows*1.2
    camera = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    camera.data.type, camera.data.ortho_scale = "ORTHO", max(wide, tall)
    camera.location = ((columns-1)/2, -(rows-1)*.6-.1, 10)
    scene.collection.objects.link(camera)
    scene.camera = camera
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy, sun.data.angle, sun.rotation_euler = 2.6, .2, (-.6, -.55, 0)
    scene.collection.objects.link(sun)
    scene.world = bpy.data.worlds.new("world")
    scene.world.use_nodes = True
    scene.world.node_tree.nodes["Background"].inputs[0].default_value = (.95, .88, .76, 1)
    scene.world.node_tree.nodes["Background"].inputs[1].default_value = .75
    scene.view_settings.view_transform = "Standard"
    scene.render.engine = "CYCLES"
    scene.cycles.device, scene.cycles.samples, scene.cycles.use_denoising = "CPU", 24, False
    scene.render.resolution_x, scene.render.resolution_y = round(wide*210), round(tall*210)
    scene.render.image_settings.file_format, scene.render.image_settings.quality = "JPEG", 85
    scene.render.filepath = str(ROOT/"docs/modeling"/(name+".jpg"))
    bpy.ops.render.render(write_still=True)
    print("drew", name, len(names), "helpers", flush=True)


if __name__ == "__main__":
    wanted = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    for title, kit_module in PAGES.items():
        if not wanted or title in wanted:
            page(title, kit_module)
