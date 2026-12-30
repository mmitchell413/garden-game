"""Mark the parts of a model that take paint, for the six colors players can brew. Run it last,
after finish.py, on every model named in MARKS:
    python tools/models/paint_marks.py [NAME ...]          (needs numpy)
    blender --background --python tools/models/paint_marks.py [-- NAME ...]

The mark is the alpha of the vertex color, which nothing else uses. 1 is bare. Anything below
BARE takes paint, and says how light or dark that spot is: its own shade, times SCALE. The
structures shader turns that back into shade on the chosen color, so painted wood keeps its
creases, worn edges and grain. A second run is harmless.
"""
import colorsys
import json
import struct
import sys
from pathlib import Path

import numpy as np

OUT = Path(__file__).resolve().parents[2] / "assets/models/structures"
SCALE = .6
MOST = 1.4
TYPES = {5126: "<f4", 5123: "<u2", 5125: "<u4", 5121: "u1"}
WIDE = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def read(path):
    raw = path.read_bytes()
    size = struct.unpack_from("<I", raw, 12)[0]
    head, data = json.loads(raw[20:20 + size]), raw[28 + size:]

    def channel(index):
        spec = head["accessors"][index]
        view = head["bufferViews"][spec["bufferView"]]
        wide = WIDE[spec["type"]]
        start = view.get("byteOffset", 0) + spec.get("byteOffset", 0)
        return np.frombuffer(data, TYPES[spec["componentType"]], spec["count"] * wide, start).reshape(-1, wide)

    part = head["meshes"][0]["primitives"][0]
    return head, {name: channel(i) for name, i in part["attributes"].items()}, channel(part["indices"])


def write(path, head, rows, index):
    data, views, specs = bytearray(), [], []

    def add(values):
        data.extend(b"\0" * (-len(data) % 4))
        views.append({"buffer": 0, "byteOffset": len(data), "byteLength": values.nbytes})
        data.extend(values.tobytes())
        code = next(code for code, kind in TYPES.items() if np.dtype(kind) == values.dtype)
        name = next(name for name, wide in WIDE.items() if wide == values.shape[1])
        specs.append({"bufferView": len(views) - 1, "componentType": code, "count": len(values), "type": name})
        return len(specs) - 1

    part = head["meshes"][0]["primitives"][0]
    part["attributes"] = {name: add(values) for name, values in rows.items()}
    at = specs[part["attributes"]["POSITION"]]
    at["min"], at["max"] = [[float(v) for v in f(rows["POSITION"], 0)] for f in (np.min, np.max)]
    part["indices"] = add(index)
    head.update(accessors=specs, bufferViews=views, buffers=[{"byteLength": len(data)}])

    def chunk(kind, raw, pad):
        raw = bytes(raw) + pad * (-len(raw) % 4)
        return struct.pack("<I4s", len(raw), kind) + raw

    body = chunk(b"JSON", json.dumps(head).encode(), b" ") + chunk(b"BIN\0", data, b"\0")
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 12 + len(body)) + body)


def pieces(points, faces):
    """A number for each vertex: which loose part of the model it belongs to."""
    weld = np.unique(np.round(points, 4), axis=0, return_inverse=True)[1].ravel()
    top = np.arange(weld.max() + 1)

    def find(x):
        while top[x] != x:
            top[x] = top[top[x]]
            x = top[x]
        return x

    for a, b, c in weld[faces]:
        a = find(a)
        top[find(b)] = a
        top[find(c)] = a
    return np.array([find(x) for x in range(len(top))])[weld]


class Part:
    """One loose part: its color, its texture mark (2, 22 and 23 are planks) and its box."""

    def __init__(self, rows, mine):
        self.color = np.clip(np.percentile(rows["COLOR_0"][mine, :3], 80, axis=0), 0, 1)
        self.hue, self.rich, self.bright = colorsys.rgb_to_hsv(*self.color)
        self.hue *= 360
        self.mark = round(float(np.median(rows["TEXCOORD_0"][mine, 0]))) if "TEXCOORD_0" in rows else 0
        self.low, self.high = rows["POSITION"][mine].min(0), rows["POSITION"][mine].max(0)
        self.size = self.high - self.low
        self.long = float(self.size.max())
        self.colors = rows["COLOR_0"][mine, :3]

    def is_plank(self):
        return self.mark in (2, 22, 23) and self.long > .17

    def is_teal(self):
        return 140 <= self.hue <= 200 and self.rich > .3

    def is_brown(self):
        return 10 <= self.hue <= 44 and self.rich > .33


# What takes paint: the body of each piece. A rule looks at one loose part and says yes, no, or
# which of its points. Flowers, cloth, rope, iron and woven seats keep their own colors.

def planks(part):
    return part.is_plank() and part.is_brown()


def wood(part):
    """Turned and carved wood too. Rushes and rope are paler and yellower than any of it."""
    return planks(part) or (part.is_brown() and part.long > .24 and part.hue < 33)


def any_planks(part):
    """Boards that come in another color already as well."""
    return part.is_plank()


def boards(part):
    """Longer ones only, not the petals that are cut from the same wood."""
    return part.is_plank() and part.is_brown() and part.long > .5


def tray(part):
    """The sage sides of the barrow, some of which carry no grain."""
    return part.is_plank() or (60 < part.hue < 125 and part.rich < .35 and part.long > .3)


def blocks(part):
    """The short squared tops of the legs as well."""
    return part.mark in (2, 22, 23) and part.is_brown()


def dresser(part):
    return planks(part) or (part.is_brown() and part.long > .7)


def ladder(part):
    """With the tops of the front legs, beside the rushes."""
    return wood(part) or (part.is_brown() and part.low[1] > .47 and part.high[1] < .54)


def urn(part):
    return part.hue < 30 and part.rich > .3 and part.long > .2 and len(part.colors) > 70


def sails(part):
    """Two pairs of blades. The golden pair and the hub stay."""
    return part.hue < 20 or part.rich < .4


def white(part):
    return part.rich < .12 and part.bright > .6


def clay(part):
    return 8 <= part.hue <= 30 and part.rich > .3 and part.long > .2 and len(part.colors) > 90


def canopy(part):
    """The brown stripes of the parasol, which share their cloth with the cream ones."""
    if part.is_teal():
        return True
    if part.long < 1.5:
        return False
    spread = part.colors.max(1) - part.colors.min(1)
    return spread / np.maximum(part.colors.max(1), .01) > .5


def cream(part):
    """Cream boards, posts and turned knobs, but no cushions, blossoms or rope."""
    pale = part.rich < .4 and part.bright > .45 and 15 <= part.hue <= 65
    return pale and (part.mark in (2, 22, 23) or (part.mark == 0 and part.long > .3))


def cream_timber(part):
    """The same, for buildings on pale stones."""
    return cream(part) and (part.mark != 0 or part.high[1] > .62)


def cream_box(part):
    """The knobs and small trims of a planter as well."""
    return part.rich < .4 and part.bright > .4 and 15 <= part.hue <= 65


def upright_boards(part):
    """The walls of the shed. Its floor, counter and tools stay brown."""
    is_board = part.size[1] > .25 and part.size[1] > part.size[0]
    # Short ones above and below the windows and in the gable, but nothing that lies along the wall.
    is_short = part.mark == 23 and part.size[1] > .05 and min(part.size[0], part.size[2]) < .08 and max(part.size[0], part.size[2]) < .24
    return part.is_plank() and part.is_brown() and (is_board or is_short) and part.high[1] > .9


def blue_boards(part):
    """Every other board of the beach hut, and its doors."""
    return part.is_plank() and 165 <= part.hue <= 230 and part.long > .3


def iron(part):
    """Forged bars. The brass and the flower stay."""
    return part.bright < .62 and part.rich < .4


def rails(part):
    """The posts, rails and beams of the bridge, and the knobs on them. Its boards stay bare."""
    return part.is_brown() and part.size[0] < .3 and (part.is_plank() or (part.mark in (2, 22, 23) and part.high[1] > .5))


def painted_front(part):
    """Cream boards, but not the straw, the awning or the lemons."""
    return part.is_plank() and part.rich < .4 and part.bright > .45 and part.long > .25


MARKS = {
    "picket_post": wood, "picket_half": wood, "garden_gate": wood, "garden_gate_leaf": wood,
    "bench": any_planks, "picnic_table": wood, "swing_seat": wood, "swing_seat_bench": wood,
    "deck_chair": planks, "rocking_chair": wood, "parasol_table": canopy, "barrow_planter": tray,
    "clay_urn": urn, "tumbled_pots": clay, "glow_post": wood, "flower_sign": boards, "whirligig": wood, "whirligig_blades": sails,
    "birdhouse": wood, "beehive": planks, "ladder_chair": ladder, "high_settle": planks, "farm_table": blocks,
    "hall_table": wood, "writing_desk": planks, "bookcase": planks, "tea_dresser": dresser, "wardrobe": planks,
    "blanket_chest": planks, "paint_pot": white,
    "iron_railings_0": iron, "iron_railings_1": iron, "iron_gate": iron, "iron_gate_leaf": iron,
    "potting_shed": upright_boards, "potting_shed_roof": upright_boards, "covered_bench": cream_timber, "covered_bench_roof": cream_timber,
    "pergola": cream_timber, "pergola_roof": cream_timber, "gazebo": cream_timber, "gazebo_roof": cream_timber, "greenhouse": cream_timber, "greenhouse_roof": cream_timber,
    "beach_hut": blue_boards, "beach_hut_roof": blue_boards, "square_tub": cream_box, "flower_box": cream_box,
    "hand_pump": cream_timber, "arched_bridge": rails, "chalkboard": painted_front, "hanging_sign": cream, "lemonade_stand": painted_front, "harvest_cart": painted_front,
}


def mark(name):
    path = OUT / (name + ".glb")
    head, rows, index = read(path)
    rows = {key: value.astype("<f4") for key, value in rows.items()}
    whose = pieces(rows["POSITION"], index.reshape(-1, 3))
    light = rows["COLOR_0"][:, :3] @ np.array([.3, .59, .11], "<f4")
    alpha = np.ones(len(light), "<f4")
    taken = []
    for one in np.unique(whose):
        mine = whose == one
        answer = MARKS[name](Part(rows, mine))
        if np.any(answer):
            mine[mine] = answer
            taken.append(mine)
    if not taken:
        raise SystemExit("nothing takes paint on " + name)
    whole = np.percentile(light[np.any(taken, 0)], 86)
    for mine in taken:
        # Dark wood is hardly any darker than pale wood under the same paint.
        base = np.percentile(light[mine], 86) ** .92 * whole ** .08
        alpha[mine] = np.clip(light[mine] / base, .12, MOST) * SCALE
    rows["COLOR_0"] = np.column_stack([rows["COLOR_0"][:, :3], alpha]).astype("<f4")
    write(path, head, rows, index)
    print("marked", name, len(taken), "parts,", round(100 * float(np.any(taken, 0).mean())), "% of its points")


if __name__ == "__main__":
    wanted = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [a for a in sys.argv[1:] if a in MARKS]
    for one in wanted or MARKS:
        mark(one)
