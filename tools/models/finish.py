"""Give every solid model its painted finish in Blender. Run it after any other script here:
    blender --background --python tools/models/finish.py
Plain, low-sided models are rounded off first. Then soft shade is painted into the creases and
where parts meet, with a little light along worn edges, as in the key art.

Finished files carry a note in their asset block and are skipped, so a second run is harmless.
Add -- NAME [NAME ...] to limit a run to paths that contain one of the names.
"""
import json
import struct
import sys
from math import cos, radians, sin, sqrt
from pathlib import Path

import bpy  # Before bmesh, for the version from pip.
import bmesh
from mathutils import Vector
from mathutils.bvhtree import BVHTree

OUT = Path(__file__).resolve().parents[2] / "assets/models"
GOLDEN = 2.39996
RAYS = [(1 - .93 * (i + .5) / 20, i * GOLDEN) for i in range(20)]
NOTE = "painted finish"

# Vegetation, glass and hills use their colours as data or are lit by their own shaders. The
# models from sculpted.py come with their creases already painted.
SKIP_FOLDERS = ("backdrop", "landscape", "soil")
SKIP = {"glass", "pane", "moss", "vines", "clover", "tuft", "reed", "rainwater", "daisy", "lily", "clipping",
        "bank", "boulder", "pad", "limestone", "granite", "pompom", "rosette", "florets", "posy",
        "stone_lantern_pane", "lily_tub_open", "lily_tub_shut", "bubble_water", "bubble_ripple", "frog_spout_water", "frog_spout_jet",
        "lantern_line_pane", "bluebell_lamp_pane", "carved_pumpkin_pane", "shell_lamp_pane", "bamboo_tipper_pool", "bamboo_tipper_jet", "sundial_shadow",
        "glow_pane", "paper_lantern_pane", "hearth_flame", "crown", "silver", "shrub", "hedge", "frond", "fir_full", "fir_slim",
        "fir_old", "fir_far", "fir_far_slim", "pine_full", "pine_wide", "pine_old", "pine_far",
        "pine_far_wide", "cypress_slim", "cypress_full", "cypress_far",
        "mail_letter", "roll", "comb"}
# Too few sides for how close the player gets.
ROUND = {
    "crops": {"blueberry", "olive", "coffee", "grape", "brussels", "okra", "fennel", "dragon_fruit", "vanilla",
              "wasabi", "zucchini", "cucumber", "banana", "bud"},
    "boundaries": {"lantern"},
    "scenery": {"cap", "chestnut", "stem", "cattail", "mole_arch"},
    "structures": {"joint", "hose", "socket", "steel_corner"},
    "market": {"story_cup", "story_bell", "story_staff"},
}


def smooth(a, b, x):
    t = min(1, max(0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def read(path):
    raw = path.read_bytes()
    size = struct.unpack_from("<I", raw, 12)[0]
    head = json.loads(raw[20:20 + size])
    return head, raw[28 + size:]


def channel(head, data, index):
    spec = head["accessors"][index]
    view = head["bufferViews"][spec["bufferView"]]
    size = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[spec["type"]]
    code = {5126: "f", 5123: "H", 5125: "I"}[spec["componentType"]]
    start = view.get("byteOffset", 0) + spec.get("byteOffset", 0)
    flat = struct.unpack_from("<%d%s" % (spec["count"] * size, code), data, start)
    return [flat[i:i + size] for i in range(0, len(flat), size)]


def write(path, head, parts, faces):
    """Parts are attribute rows by name. Everything but the mesh data is kept."""
    data, views, accessors = bytearray(), [], []

    def add(values, code, size, component):
        data.extend(b"\0" * (-len(data) % 4))
        start = len(data)
        pack = struct.Struct("<" + code * size).pack
        for value in values:
            data.extend(pack(*value))
        views.append({"buffer": 0, "byteOffset": start, "byteLength": len(data) - start})
        accessors.append({"bufferView": len(views) - 1, "componentType": component, "count": len(values),
                          "type": "SCALAR" if size == 1 else "VEC%d" % size})
        return len(views) - 1

    primitive = head["meshes"][0]["primitives"][0]
    primitive["attributes"] = {name: add(rows, "f", len(rows[0]), 5126) for name, rows in parts.items()}
    at = accessors[primitive["attributes"]["POSITION"]]
    at["min"], at["max"] = [list(map(f, zip(*parts["POSITION"]))) for f in (min, max)]
    wide = len(parts["POSITION"]) > 65535
    primitive["indices"] = add([(i,) for f in faces for i in f], "I" if wide else "H", 1, 5125 if wide else 5123)
    head.update(accessors=accessors, bufferViews=views, buffers=[{"byteLength": len(data)}])
    head["asset"]["extras"] = {"finish": NOTE}

    def chunk(kind, raw, pad):
        raw = bytes(raw) + pad * (-len(raw) % 4)
        return struct.pack("<I4s", len(raw), kind) + raw

    body = chunk(b"JSON", json.dumps(head).encode(), b" ") + chunk(b"BIN\0", data, b"\0")
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 12 + len(body)) + body)


def rounded(parts, faces):
    """One level of subdivision, keeping corners, the painted colours and the overall size."""
    spots, weld = {}, []
    for p in parts["POSITION"]:
        weld.append(spots.setdefault(tuple(round(c, 5) for c in p), len(spots)))
    kept = [f for f in faces if len({weld[i] for i in f}) == 3]
    bm = bmesh.new()
    verts = [bm.verts.new(p) for p in spots]
    layers = {name: bm.loops.layers.float_vector.new(name) for name in parts if name not in ("POSITION", "NORMAL")}
    for f in kept:
        try:
            face = bm.faces.new([verts[weld[i]] for i in f])
        except ValueError:
            continue  # The same triangle twice.
        face.smooth = True
        for loop, i in zip(face.loops, f):
            for name, layer in layers.items():
                loop[layer] = (tuple(parts[name][i]) + (0, 0, 0))[:3]
    crease = bm.edges.layers.float.new("crease_edge")
    for edge in bm.edges:
        if len(edge.link_faces) != 2 or edge.calc_face_angle(0) > radians(62):
            edge[crease] = 1
            edge.smooth = False
    mesh = bpy.data.meshes.new("round")
    bm.to_mesh(mesh)
    bm.free()
    thing = bpy.data.objects.new("round", mesh)
    bpy.context.scene.collection.objects.link(thing)
    skin = thing.modifiers.new("skin", "SUBSURF")
    skin.subdivision_type = "CATMULL_CLARK"
    skin.levels = 1
    # Flat stretches need fewer triangles than the curves do.
    thin = thing.modifiers.new("thin", "DECIMATE")
    thin.ratio = .45
    graph = bpy.context.evaluated_depsgraph_get()
    final = bpy.data.meshes.new_from_object(thing.evaluated_get(graph), depsgraph=graph)
    final.calc_loop_triangles()
    size = [[f(v.co[k] for v in m.vertices) for f in (min, max)] for m in (mesh, final) for k in range(3)]
    rows, index, new_faces = {name: [] for name in parts}, {}, []
    for tri in final.loop_triangles:
        corners = []
        for loop in tri.loops:
            v = final.vertices[final.loops[loop].vertex_index].co
            p = []
            for k in range(3):
                (a, b), (c, d) = size[k], size[k + 3]
                p.append(a + (v[k] - c) * (b - a) / (d - c) if d - c > 1e-6 else v[k])
            row = {"POSITION": tuple(p), "NORMAL": tuple(final.corner_normals[loop].vector)}
            for name in layers:
                row[name] = tuple(final.attributes[name].data[loop].vector)[:len(parts[name][0])]
            key = tuple(round(c, 4) for value in row.values() for c in value)
            if key not in index:
                index[key] = len(index)
                for name, value in row.items():
                    rows[name].append(value)
            corners.append(index[key])
        new_faces.append(tuple(corners))
    bpy.data.objects.remove(thing)
    bpy.data.meshes.remove(mesh)
    bpy.data.meshes.remove(final)
    return rows, new_faces


def shade(parts, faces):
    points = [Vector(p) for p in parts["POSITION"]]
    ways = [Vector(n).normalized() for n in parts["NORMAL"]]
    tree = BVHTree.FromPolygons(points, faces)
    low = [min(p[k] for p in points) for k in range(3)]
    span = Vector([max(p[k] for p in points) - low[k] for k in range(3)]).length
    reach, lift = min(.24 * span, .7), .0025 * span
    ring = [[] for _ in points]
    for a, b, c in faces:
        for i, j, k in ((a, b, c), (b, c, a), (c, a, b)):
            ring[i] += (j, k)
    done, colors = {}, []
    for i, (p, n) in enumerate(zip(points, ways)):
        key = tuple(round(c, 5) for c in (*p, *n))
        if key not in done:
            side = n.orthogonal().normalized()
            over = n.cross(side)
            hidden = 0
            for up, turn in RAYS:
                flat = sqrt(1 - up * up)
                ray = n * up + side * (flat * cos(turn)) + over * (flat * sin(turn))
                distance = tree.ray_cast(p + n * lift, ray, reach)[3]
                if distance is not None:
                    hidden += 1 - .6 * distance / reach
            # How far the surface falls away around this point: worn edges catch the light.
            bend = 0
            for j in ring[i]:
                away = points[j] - p
                if away.length > 1e-6:
                    bend -= away.normalized().dot(n)
            bend /= max(1, len(ring[i]))
            dark = smooth(.12, .95, hidden / len(RAYS))
            done[key] = (1 - .4 * dark) * (1 + .1 * smooth(.12, .5, bend) * (1 - dark))
        k = done[key]
        r, g, b = parts["COLOR_0"][i][:3]
        # Shade warms slightly instead of greying.
        colors.append((min(1, r * k), min(1, g * k * (.985 + .015 * min(1, k))), min(1, b * k)) + tuple(parts["COLOR_0"][i][3:]))
    parts["COLOR_0"] = colors


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    share, shares = 0, 1
    if args and "/" in args[0] and args[0].replace("/", "").isdigit():
        share, shares = map(int, args.pop(0).split("/"))
    files = sorted(OUT.rglob("*.glb"), key=lambda f: (f.stat().st_size, str(f)))
    for path in files[share::shares]:
        name, place = path.stem, path.relative_to(OUT)
        folder = place.parts[0] if len(place.parts) > 1 else ""
        if folder in SKIP_FOLDERS or name in SKIP or (folder == "crops" and name.endswith("_leaf")) or name.endswith(("wing", "_pane", "_water", "_glass")):
            continue
        if args and not any(a in place.as_posix() for a in args):
            continue
        head, data = read(path)
        if head["asset"].get("extras", {}).get("finish") == NOTE:
            continue
        primitive = head["meshes"][0]["primitives"][0]
        if head["accessors"][primitive["attributes"]["COLOR_0"]]["componentType"] == 5121:
            continue  # critter.py shades its animals itself.
        parts = {key: channel(head, data, i) for key, i in primitive["attributes"].items()}
        flat = [i for i, in channel(head, data, primitive["indices"])]
        faces = [tuple(flat[i:i + 3]) for i in range(0, len(flat), 3)]
        before = len(faces)
        if name in ROUND.get(folder, ()):
            parts, faces = rounded(parts, faces)
        shade(parts, faces)
        write(path, head, parts, faces)
        print("finished", place.as_posix(), before, "->", len(faces), "triangles", flush=True)


main()
