extends "res://src/world/find_model.gd"
## What lives in the fern gully, the mushroom glade and the fallen giant of Mossy Wood, and the
## logs, ferns and heaps that belong to them.

const PRAIRIE := preload("res://src/world/grounds/prairie_models.gd")
const MOSS := Color("73864a")
const BARK := Color("7b6755")
const WOOD := Color("c9a57c")
const WAX := Color("e3d3a4")


## Builds one model, or answers that it knows none by that name.
static func add(id: String, root: Node3D, m: FindMesh) -> bool:
	match id:
		"banana_slug":
			_banana_slug(m)
		"tree_frog":
			_tree_frog(m)
		"trillium":
			_trillium(m)
		"fiddleheads":
			_fiddleheads(m)
		"dipper":
			_dipper(root, m)
		"salmon":
			_salmon(root, m)
		"maidenhair":
			_maidenhair(m)
		"hair_ice":
			_hair_ice(m)
		"pacific_wren":
			_pacific_wren(m)
		"morel":
			_morel(m)
		"fairy_ring":
			_fairy_ring(m)
		"amethyst_deceiver":
			_amethyst_deceiver(m)
		"puffball":
			_puffball(m)
		"velvet_shank":
			_velvet_shank(m)
		"jelly_ear":
			_jelly_ear(m)
		"oyster_mushroom":
			_mushroom_log(m, "oyster")
		"shiitake":
			_mushroom_log(m, "shiitake")
		"lions_mane":
			_mushroom_log(m, "mane")
		"sealed_log":
			_mushroom_log(m, "sealed")
		"old_log":
			_mushroom_log(m, "old")
		"log_stand":
			_log_rests(m)
		"woodpecker":
			_woodpecker(m)
		"flying_squirrel":
			_flying_squirrel(m)
		"saw_whet_owl":
			_saw_whet_owl(m)
		"ensatina":
			_ensatina(m)
		"bumble_queen":
			_bumble_queen(m)
		"slime_mold":
			_slime_mold(m)
		"sword_fern":
			_fern(m, Vector3.ZERO, 12, 0.62, LEAF.darkened(0.12))
		"hemlock_seedling":
			_hemlock_seedling(m)
		"leaf_heap":
			_leaf_heap(m)
		"branch_pile":
			_branch_pile(m)
		"hemlock_cones":
			_hemlock_cones(m)
		"log_bridge":
			_log_bridge(m)
		_:
			return false
	return true


# --- Shared -----------------------------------------------------------------------------------

## A length of log with sawn ends and moss on its upper side. "moss" says how much of it.
static func _billet(m: FindMesh, from: Vector3, to: Vector3, girth: float, moss := 0.4, bark := BARK, knots := 0.05) -> void:
	var ahead := (to - from).normalized()
	var side := ahead.cross(Vector3.UP)
	side = side.normalized() if side.length() > 0.05 else Vector3.RIGHT
	var over := ahead.cross(side)
	var long := from.distance_to(to)
	m.surface(46, 44, func(along: float, around: float) -> Vector3:
			var t := clampf((along - 0.14) / 0.72, 0.0, 1.0)
			var rim := minf(along, 1.0 - along) / 0.14
			var turn := TAU * around
			var ripple := 1.0 + knots * (0.5 * sin(turn * 3.0 + t * 7.0) + 0.35 * sin(turn * 8.0 + 2.0 * sin(t * 9.0)) + 0.3 * sin(t * 13.0 + turn))
			var reach := girth * ripple * minf(1.0, rim) * lerpf(1.0, 0.95, smoothstep(0.85, 1.0, rim) * smoothstep(1.3, 1.0, rim))
			return from + ahead * long * t + (side * cos(turn) + over * sin(turn)) * reach,
		func(along: float, around: float) -> Color:
			var rim := minf(along, 1.0 - along) / 0.14
			if rim < 0.9:
				return WOOD.darkened(0.05 + 0.13 * smoothstep(0.2, 0.9, sin(rim * 26.0)) + 0.2 * smoothstep(0.16, 0.0, rim))
			var turn := TAU * around
			var furrow := sin(turn * 8.0 + 2.0 * sin(along * 14.0)) + 0.5 * sin(turn * 15.0 + along * 21.0)
			var color := bark.darkened(0.2 * smoothstep(0.1, -1.0, furrow)).lightened(0.09 * smoothstep(0.4, 1.3, furrow))
			var top := -sin(turn) + 0.28 * sin(along * 19.0 + 2.0 * cos(turn)) + 0.18 * sin(along * 43.0)
			return color.lerp(MOSS.darkened(0.1 * sin(along * 60.0 + turn * 7.0)), 0.95 * smoothstep(1.0 - moss * 1.6, 1.25 - moss * 1.6, top) * smoothstep(0.0, 0.1, moss)))


## A mushroom with a cap on a stalk. "dome" is how high the cap rises and "dip" how far its
## middle sinks, as shares of its radius. "shade" takes the share from the middle to the
## rim and the share around it.
static func _toadstool(m: FindMesh, foot: Vector3, top: Vector3, thick: float, radius: float, dome: float, dip: float, shade: Callable, gills: Color, stalk: Color, stalk_foot: Color) -> void:
	var up := (foot.direction_to(top) + Vector3.UP).normalized()
	m.limb([foot, foot.lerp(top, 0.5) + Vector3(up.z, 0.0, -up.x) * radius * 0.12, top + up * radius * 0.1], [thick * 1.25, thick, thick * 0.9], stalk_foot, stalk, 1.0, Vector3.BACK, 10, 14)
	var turn := _facing(up)
	var seeded := foot.x * 40.0 + foot.z * 23.0
	m.surface(22, 36, func(along: float, around: float) -> Vector3:
			var angle := TAU * around
			var wavy := 1.0 + 0.035 * sin(angle * 3.0 + seeded) + 0.02 * sin(angle * 5.0 - seeded)
			if along < 0.36:
				# The gills, from the stalk out to the rim.
				var t := along / 0.36
				return top + turn * Vector3(cos(angle) * radius * wavy * lerpf(0.05, 0.97, t), radius * (0.13 - 0.16 * t * t), sin(angle) * radius * wavy * lerpf(0.05, 0.97, t))
			var t := (along - 0.36) / 0.64
			var out := cos(t * PI * 0.5) if t > 0.0 else 1.0
			var high := radius * (-0.02 + dome * sin(t * PI * 0.5) - dip * smoothstep(0.5, 0.0, out))
			return top + turn * Vector3(cos(angle) * radius * wavy * out, high, sin(angle) * radius * wavy * out),
		func(along: float, around: float) -> Color:
			if along < 0.36:
				return gills.darkened(0.16 * (0.5 + 0.5 * sin(around * TAU * 18.0)) + 0.12 * (1.0 - along / 0.36))
			return shade.call(cos((along - 0.36) / 0.64 * PI * 0.5), around))


## A mushroom that grows sideways out of wood, like a shelf or an ear. "out" is where it points.
static func _shelf(m: FindMesh, at: Vector3, out: Vector3, size: float, top: Color, rim: Color, gills: Color, droop := 0.12) -> void:
	var side := out.cross(Vector3.UP).normalized()
	var over := side.cross(out).normalized()
	var seeded := at.x * 31.0 + at.y * 57.0
	m.surface(16, 22, func(down: float, around: float) -> Vector3:
			var way := Vector3(sin(PI * down) * cos(TAU * around), cos(PI * down), sin(PI * down) * sin(TAU * around))
			var far := way.x * 0.5 + 0.5
			var wide := 0.6 * lerpf(0.2, 1.0, smoothstep(0.0, 0.62, far)) * (1.0 + 0.07 * sin(way.z * 7.0 + seeded))
			return at + out * size * far + side * way.z * size * wide + over * size * (way.y * lerpf(0.13, 0.09, far) + 0.16 * sin(far * 2.4) - droop * far * far - 0.12 * way.z * way.z),
		func(down: float, around: float) -> Color:
			var way := Vector3(sin(PI * down) * cos(TAU * around), cos(PI * down), sin(PI * down) * sin(TAU * around))
			var far := Vector2(way.x * 0.5 + 0.5, way.z * 0.5).length()
			if way.y < -0.05:
				return gills.darkened(0.14 * (0.5 + 0.5 * sin(atan2(way.z, way.x + 1.05) * 34.0)))
			return top.lerp(rim, smoothstep(0.55, 1.0, far)).darkened(0.06 * sin(way.z * 11.0 + seeded)))


## One fern frond: a midrib with a row of leaflets on either side, shorter toward the tip.
static func _frond(m: FindMesh, spine: Array, wide: float, color: Color, pairs := 17, slim := 0.24) -> void:
	m.limb(spine, [0.011, 0.008, 0.003], color.darkened(0.25), color, 1.0, Vector3.BACK, 5, 12)
	for i in pairs:
		var share := 0.14 + 0.84 * i / (pairs - 1.0)
		var at := FindMesh._bend(spine, share)
		var ahead := (FindMesh._bend(spine, minf(share + 0.03, 1.0)) - FindMesh._bend(spine, share - 0.03)).normalized()
		var side := ahead.cross(Vector3.UP).normalized()
		var face := side.cross(ahead).normalized()
		var long := wide * sin(PI * (0.17 + 0.8 * share)) * lerpf(1.0, 0.78, share)
		for hand: float in [-1.0, 1.0]:
			m.petal(at, (side * hand + ahead * 0.42 + face * 0.08).normalized(), face, long, long * slim + 0.008, [0.75, 1.0, 0.7, 0.12], color.darkened(0.07 * (i % 2)), 0.25, {"sway": 0.05, "flop": 0.0, "healthy": 0.0, "tip": color.lightened(0.08)})


static func _fern(m: FindMesh, at: Vector3, fronds: int, long: float, color: Color) -> void:
	for i in fronds:
		var out := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var high := long * (1.05 - 0.09 * (i % 4))
		_frond(m, [at + out * 0.02, at + out * long * 0.28 + Vector3.UP * high * 0.62, at + out * long * 0.72 + Vector3.UP * high * 0.82, at + out * long * 1.12 + Vector3.UP * high * 0.58], long * 0.21, color.lerp(DARK_LEAF, 0.18 * (i % 3)), 15)


static func _forest_floor(m: FindMesh, size: Vector2, moss := 0.6) -> void:
	m.ground(size, func(x: float, z: float) -> float: return 0.05 + 0.014 * sin(x * 11.0) * cos(z * 9.0),
		func(x: float, z: float) -> Color: return Color("77614a").lerp(MOSS, moss * smoothstep(-0.4, 0.5, sin(x * 9.0 + 2.0 * sin(z * 7.0)) + 0.4 * sin(z * 15.0))).darkened(0.06 * sin(x * 31.0 + z * 27.0)), 16, 44, 0.13, true)


static func _fallen_leaves(m: FindMesh, count: int, radius: float, high: float) -> void:
	for i in count:
		var at := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4) * radius * sqrt((i + 0.6) / count) + Vector3.UP * (high + 0.004 * (i % 3))
		var tone := [Color("a8703f"), Color("bb8a4a"), Color("8a5f3d"), Color("c29a52")][i % 4] as Color
		var way := Vector3.RIGHT.rotated(Vector3.UP, i * 1.7)
		m.petal(at, way, (Vector3.UP + way.cross(Vector3.UP) * 0.3 * sin(i * 3.0)).normalized(), 0.13 + 0.02 * (i % 3), 0.085, [0.1, 0.7, 1.0, 0.75, 0.05], tone, 0.35 * sin(i * 2.0), {"sway": 0.0, "flop": 0.0, "healthy": 0.0})


# --- The fern gully ---------------------------------------------------------------------------

static func _banana_slug(m: FindMesh) -> void:
	_billet(m, Vector3(-0.56, 0.12, -0.02), Vector3(0.56, 0.12, 0.05), 0.15, 0.62)
	var yellow := Color("d0ad4c")
	var y := 0.275
	# It stretches along the log. A mantle lies over its shoulders like a saddle.
	m.skin([Vector3(-0.44, y - 0.02, 0.0), Vector3(-0.24, y + 0.015, 0.03), Vector3(-0.02, y + 0.03, 0.05), Vector3(0.18, y + 0.035, 0.05), Vector3(0.33, y + 0.04, 0.1), Vector3(0.42, y + 0.055, 0.17)], [0.008, 0.035, 0.056, 0.07, 0.077, 0.078, 0.074, 0.064, 0.054, 0.045, 0.028],
		func(along: float, around: float) -> Color:
			var spots := sin(along * 47.0 + 3.0 * sin(around * 13.0)) * sin(around * TAU * 3.0 + along * 19.0) + 0.3 * sin(along * 90.0)
			var color := yellow.lerp(Color("6b5a34"), 0.85 * smoothstep(0.72, 0.9, spots) * smoothstep(0.9, 0.8, along))
			var grooves := 0.1 * smoothstep(0.4, 0.95, sin(around * TAU * 13.0 + 2.0 * sin(along * 40.0))) * smoothstep(0.6, 0.5, along)
			return color.darkened(grooves + 0.14 * smoothstep(0.35, 0.95, sin(TAU * around))), 0.86, Vector3.UP, 40, 80)
	m.orb(Vector3(0.13, y + 0.062, 0.052), Vector3(0.125, 0.052, 0.064), func(out: Vector3) -> Color:
			return yellow.lightened(0.05).lerp(Color("4c402c"), smoothstep(0.24, 0.13, Vector2(out.x - 0.25, out.y - 0.42).length()) * smoothstep(0.0, 0.3, out.z)).darkened(0.05 * sin(out.x * 30.0)), Basis(Vector3.UP, 0.05), 20)
	for side: float in [-1.0, 1.0]:
		var brow := Vector3(0.405, y + 0.085, 0.16) + Vector3(-0.012, 0, 0.018) * side
		var tip := brow + Vector3(0.05 - 0.02 * side, 0.13, 0.03 + 0.04 * side)
		m.limb([brow - Vector3(0.01, 0.02, 0.005), brow.lerp(tip, 0.5) + Vector3(0.006, 0.01, 0), tip], [0.016, 0.011, 0.0085], yellow, yellow.lightened(0.1), 1.0, Vector3.BACK, 8, 12)
		m.lump(tip - (tip - brow).normalized() * 0.003, Vector3.ONE * 0.0098, INK, INK, 0.0, Basis.IDENTITY, 8)
		m.limb([Vector3(0.435, y + 0.035, 0.18 + 0.018 * side), Vector3(0.475, y + 0.005, 0.2 + 0.034 * side)], [0.011, 0.007], yellow, yellow.lightened(0.1), 1.0, Vector3.UP, 7)
	for i in 5:
		_frond(m, [Vector3(-0.42 + 0.02 * i, 0.03, -0.14), Vector3(-0.5 + 0.09 * i, 0.3, -0.24), Vector3(-0.62 + 0.17 * i, 0.44 - 0.03 * (i % 2), -0.3)], 0.09, LEAF, 11)


static func _tree_frog(m: FindMesh) -> void:
	_forest_floor(m, Vector2(0.36, 0.3))
	# A broad leaf of skunk cabbage holds it up.
	for leaf: Array in [[0.35, 0.62, 0.62], [2.3, 0.72, 0.66], [4.2, 0.7, 0.72], [5.35, 0.5, 0.58]]:
		m.leaf(Vector3(0, 0.03, -0.04), leaf[0], 1.28, 0.02, leaf[1], 0.3, [0.16, 0.45, 0.9, 1.0, 0.85, 0.5, 0.05], LEAF.darkened(0.06), {"sway": 0.02, "healthy": 0.0, "cup": 0.2})
	var green := Color("86a24c")
	var pale := Color("dfd8b0")
	var turn := Basis(Vector3.UP, -0.8) * Basis(Vector3.BACK, 0.2)
	var at := Vector3(0.2, 0.47, 0.14)
	var place := func(x: float, y: float, z: float) -> Vector3: return at + turn * Vector3(x, y, z)
	m.limb([Vector3(0.02, 0.03, 0.0), Vector3(0.09, 0.26, 0.06), Vector3(0.2, 0.41, 0.13)], [0.024, 0.02, 0.014], LEAF.lightened(0.15), LEAF.lightened(0.1), 1.0, Vector3.BACK, 9, 14)
	m.leaf(Vector3(0.06, 0.375, 0.06), 0.62, 0.32, -0.45, 0.46, 0.34, [0.3, 0.8, 1.0, 0.92, 0.6, 0.06], LEAF, {"sway": 0.0, "healthy": 0.0, "cup": 0.12})
	m.skin([place.call(-0.13, 0.0, 0), place.call(-0.04, 0.035, 0), place.call(0.07, 0.065, 0), place.call(0.155, 0.075, 0)], [0.03, 0.068, 0.078, 0.078, 0.07, 0.058, 0.024],
		func(along: float, around: float) -> Color:
			var off := absf(fposmod(around, 1.0) - 0.75) * 2.0
			var mask := smoothstep(0.075, 0.04, absf(off - 0.42)) * smoothstep(0.52, 0.62, along)
			return green.lerp(Color("5f7a3c"), 0.6 * smoothstep(0.55, 0.8, sin(along * 21.0) * cos(off * 9.0)) * smoothstep(0.5, 0.35, off)).lerp(pale, smoothstep(0.56, 0.68, off)).lerp(Color("4a3a2c"), mask), 0.84, turn * Vector3.UP, 48, 60)
	# Its throat is blown up like a bubble while it calls.
	m.orb(place.call(0.124, 0.022, 0), Vector3(0.055, 0.05, 0.057), func(out: Vector3) -> Color: return Color("d6cf9a").lerp(green, smoothstep(0.25, 0.75, out.y)), turn, 14)
	for side: float in [-1.0, 1.0]:
		m.lump(place.call(0.1, 0.113, side * 0.04), Vector3(0.033, 0.027, 0.026), green, green.darkened(0.05), 0.0, turn, 12)
		m.lump(place.call(0.108, 0.118, side * 0.055), Vector3(0.018, 0.018, 0.013), Color("c79a55"), Color("c79a55"), 0.0, turn, 9)
		m.lump(place.call(0.111, 0.119, side * 0.0635), Vector3(0.0125, 0.009, 0.006), INK, INK, 0.0, turn, 8)
		m.limb([place.call(-0.1, 0.01, side * 0.045), place.call(-0.02, 0.03, side * 0.1), place.call(0.045, 0.005, side * 0.115)], [0.03, 0.036, 0.024], green, green, 1.0, Vector3.UP, 10, 16)
		m.limb([place.call(0.045, 0.005, side * 0.115), place.call(-0.05, -0.02, side * 0.128), place.call(-0.1, -0.04, side * 0.115)], [0.022, 0.018, 0.012], green, green, 1.0, Vector3.UP, 9, 14)
		m.limb([place.call(0.08, 0.035, side * 0.035), place.call(0.1, 0.01, side * 0.08), place.call(0.13, -0.042, side * 0.085)], [0.018, 0.021, 0.012], green, green, 1.0, Vector3.BACK, 9, 14)
		for toe in 4:
			for foot: Array in [[place.call(-0.1, -0.042, side * 0.115), place.call(-0.02 - 0.025 * toe, -0.05, side * (0.15 + 0.018 * toe))], [place.call(0.13, -0.044, side * 0.085), place.call(0.18 - 0.014 * absf(toe - 1.5), -0.052, side * (0.045 + 0.025 * toe))]]:
				m.limb([foot[0], foot[1]], [0.008, 0.005], green, green, 1.0, Vector3.UP, 5)
				m.lump(foot[1], Vector3(0.011, 0.006, 0.011), green.lightened(0.15), green.lightened(0.2), 0.0, Basis.IDENTITY, 6)


static func _trillium(m: FindMesh) -> void:
	_forest_floor(m, Vector2(0.42, 0.36))
	for plant: Array in [[Vector3(-0.1, 0.03, 0.03), 0.52, 1.0, 0.0], [Vector3(0.24, 0.03, -0.1), 0.4, 0.8, 1.0], [Vector3(0.18, 0.03, 0.22), 0.26, 0.62, 2.0]]:
		var foot: Vector3 = plant[0]
		var size: float = plant[2]
		var top: Vector3 = foot + Vector3(0.02, plant[1], 0.05)
		m.limb([foot, foot.lerp(top, 0.5) + Vector3(-0.015, 0, 0), top], [0.016, 0.013, 0.011], Color("8a7a58"), LEAF, 1.0, Vector3.BACK, 8, 12)
		for i in 3:
			var heading: float = TAU * i / 3.0 + plant[3] + 0.5
			m.leaf(top - Vector3.UP * 0.01, heading, 0.22, -0.4, 0.31 * size, 0.27 * size, [0.12, 0.72, 1.0, 0.86, 0.5, 0.03], DARK_LEAF.lerp(LEAF, 0.45), {"sway": 0.02, "healthy": 0.0, "cup": 0.16})
		var neck: Vector3 = top + Vector3(0.0, 0.1, 0.045) * size
		m.limb([top, neck], [0.009, 0.008], LEAF, LEAF, 1.0, Vector3.BACK, 7)
		var face := Vector3(0.05, 0.72, 0.69).normalized()
		var turn := _facing(face)
		var pink: bool = plant[3] == 1.0
		for i in 3:
			var out := turn * Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 3.0 + 1.55)
			var gap := turn * Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 0.5) / 3.0 + 1.55)
			m.petal(neck, (gap + face * 0.05).normalized(), face, 0.15 * size, 0.05 * size, [0.6, 1.0, 0.8, 0.05], LEAF, 0.1, {"sway": 0.0, "flop": 0.0})
			m.petal(neck + face * 0.004, (out + face * 0.42).normalized(), face, 0.225 * size, 0.165 * size, [0.25, 0.74, 1.0, 0.94, 0.62, 0.06], Color("d8a3b4") if pink else CREAM, 0.62, {"sway": 0.0, "flop": 0.0, "tip": Color("c98aa2") if pink else Color("f5f1e6"), "vein": Color("d9d5c0") if not pink else Color("c98aa2")})
		for i in 6:
			var out := turn * Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 6.0)
			m.limb([neck, neck + (out * 0.028 + face * 0.055) * size], [0.006 * size, 0.008 * size], Color("d9b252"), Color("e0be5c"), 1.0, Vector3.BACK, 6)


static func _fiddleheads(m: FindMesh) -> void:
	_forest_floor(m, Vector2(0.4, 0.34))
	var green := Color("7c9a50")
	for i in 7:
		var out := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var foot := out * (0.05 + 0.012 * i) + Vector3.UP * 0.03
		var tall := 0.62 - 0.065 * i
		var curl := 0.085 + 0.008 * (i % 3)
		var inward := (Vector3(0.1, 0, 0.9) + out * 0.7).normalized()
		var hub := foot + out * 0.1 + Vector3.UP * tall + inward * curl
		var points := [foot, foot + out * 0.045 + Vector3.UP * tall * 0.5, foot + out * 0.1 + Vector3.UP * tall * 0.92]
		# The tip rolls up into a spiral, with the thin end in the middle.
		for k in 22:
			var turn := PI - 0.2 - k * 0.46
			var reach := curl * pow(1.0 - k / 23.0, 0.9)
			points.append(hub + (inward * cos(turn) + Vector3.UP * sin(turn)) * reach)
		var flat := inward.cross(Vector3.UP).normalized()
		m.skin(points, [0.022, 0.022, 0.021, 0.021, 0.02, 0.018, 0.016, 0.014, 0.012, 0.009, 0.005], func(along: float, around: float) -> Color:
				# Papery brown scales cover the stalk and the back of the coil.
				var scales := smoothstep(0.25, 0.85, sin(along * 190.0) * sin(around * TAU * 3.0 + along * 60.0))
				return green.lightened(0.1 * along).lerp(Color("93683f"), scales * lerpf(0.95, 0.5, along)), 1.0, flat, 12, 110)
		for k in 9:
			var share := 0.34 + 0.055 * k
			var at := FindMesh._bend(points, share)
			var from_hub := (at - hub).normalized()
			for hand: float in [-1.0, 1.0]:
				m.petal(at, (flat * hand * 0.8 - from_hub * 0.6).normalized(), flat * hand, 0.05 - 0.003 * k, 0.026, [0.9, 1.0, 0.7, 0.2], green.lightened(0.06), 0.9, {"sway": 0.0, "flop": 0.0})
	# Last year's fronds still lie round it.
	for i in 6:
		var out := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 6.0 + 0.4)
		_frond(m, [out * 0.06 + Vector3.UP * 0.04, out * 0.22 + Vector3.UP * 0.2, out * 0.4 + Vector3.UP * 0.17, out * 0.56 + Vector3.UP * 0.07], 0.115, DARK_LEAF.lerp(LEAF, 0.3), 13)


static func _dipper(root: Node3D, m: FindMesh) -> void:
	PRAIRIE._shallows(root, m)
	_stone(m, Vector3(-0.02, 0.07, 0.04), Vector3(0.25, 0.13, 0.19), Color("8f8b84"))
	var slate := Color("767a80")
	var turn := Basis(Vector3.UP, -0.62) * Basis(Vector3.BACK, 0.32)
	var at := Vector3(-0.02, 0.36, 0.04)
	# Round and stout, with a short cocked tail.
	var size := 0.86
	var place := func(x: float, y: float, z: float) -> Vector3: return at + turn * Vector3(x, y, z) * size
	m.skin([place.call(-0.3, 0.06, 0), place.call(-0.18, 0.02, 0), place.call(0.0, 0.0, 0), place.call(0.115, 0.055, 0), place.call(0.17, 0.12, 0), place.call(0.2, 0.17, 0)],
		[0.02, 0.05, 0.11, 0.135, 0.135, 0.12, 0.105, 0.09, 0.05], func(along: float, around: float) -> Color: return slate.lerp(Color("7f756c"), smoothstep(0.5, 0.9, along)).darkened(0.1 * smoothstep(0.2, 0.9, sin(along * 60.0) * cos(around * TAU * 5.0)) - 0.08 * smoothstep(0.0, 1.0, sin(TAU * around))), 1.0, turn * Vector3.UP, 32, 50)
	m.orb(place.call(0.205, 0.175, 0), Vector3(0.098, 0.088, 0.084) * size, func(_out: Vector3) -> Color: return Color("7f756c"), turn, 16)
	m.limb([place.call(0.28, 0.172, 0), place.call(0.385, 0.158, 0)], [0.018 * size, 0.005 * size], INK, Color("5b5350"), 0.8, turn * Vector3.UP, 8)
	for side: float in [-1.0, 1.0]:
		m.lump(place.call(0.245, 0.193, side * 0.069), Vector3.ONE * 0.0155 * size, INK, INK, 0.0, Basis.IDENTITY, 8)
		m.limb([place.call(0.222, 0.21, side * 0.074), place.call(0.262, 0.212, side * 0.066)], [0.006 * size, 0.005 * size], CREAM, CREAM, 0.6, Vector3.UP, 6)
		m.skin([place.call(0.11, 0.05, side * 0.085), place.call(-0.02, 0.02, side * 0.125), place.call(-0.18, 0.015, side * 0.075)], [0.035 * size, 0.072 * size, 0.07 * size, 0.04 * size, 0.008 * size], func(along: float, around: float) -> Color: return slate.darkened(0.08 + 0.16 * smoothstep(0.4, 0.9, sin(around * TAU * 6.0 + along * 4.0)) * smoothstep(0.3, 0.6, along)), 0.36, turn * Vector3(0, 0.1, side), 20, 24)
		_bird_leg(m, place.call(0.0, -0.09, side * 0.05), Vector3(0.02, 0.185, 0.05) + Vector3(-0.58, 0.0, 0.81) * side * 0.05, turn, Color("cbb0a0"), 0.012)


## A leg with a bent heel, and four toes that grip.
static func _bird_leg(m: FindMesh, hip: Vector3, foot: Vector3, turn: Basis, color: Color, thick: float) -> void:
	m.limb([hip, hip.lerp(foot, 0.45) - turn.x * thick * 2.2, foot], [thick * 1.7, thick, thick * 0.8], color, color, 1.0, Vector3.BACK, 8, 12)
	var ahead := Vector3(turn.x.x, 0.0, turn.x.z).normalized()
	for toe in 4:
		var way := ahead.rotated(Vector3.UP, [0.55, 0.0, -0.55, PI][toe])
		m.limb([foot, foot + way * thick * 3.0 - Vector3.UP * thick * 0.2, foot + way * thick * 5.0 - Vector3.UP * thick * 1.0], [thick * 0.75, thick * 0.6, thick * 0.3], color, color.darkened(0.25), 1.0, Vector3.UP, 6, 8)


static func _stone(m: FindMesh, at: Vector3, size: Vector3, color: Color) -> void:
	m.lump(at, size, color.darkened(0.2), color.lerp(MOSS, 0.18), 0.16, Basis(Vector3.UP, at.x * 9.0), 18)


static func _salmon(root: Node3D, m: FindMesh) -> void:
	PRAIRIE._shallows(root, m)
	var red := Color("b34b3d")
	var green := Color("6f7c52")
	# It humps its back out of the shallows as it swims.
	var turn := Basis(Vector3.UP, 0.32) * Basis(Vector3.BACK, 0.1)
	var at := Vector3(-0.02, 0.1, 0.05)
	var place := func(x: float, y: float, z: float) -> Vector3: return at + turn * Vector3(x, y, z)
	m.skin([place.call(-0.4, 0.0, 0.06), place.call(-0.26, 0.02, 0.03), place.call(-0.08, 0.055, 0), place.call(0.1, 0.05, -0.01), place.call(0.25, 0.02, 0.01), place.call(0.37, 0.0, 0.04)], [0.03, 0.036, 0.06, 0.09, 0.112, 0.118, 0.11, 0.095, 0.072, 0.042, 0.016],
		func(along: float, around: float) -> Color:
			var head := smoothstep(0.7, 0.78, along + 0.02 * sin(TAU * around))
			var under := smoothstep(0.35, 0.9, sin(TAU * around))
			var scales := 0.07 * smoothstep(0.3, 0.9, sin(along * 110.0 + PI * floorf(around * 40.0)) * cos(around * TAU * 20.0))
			var body := red.darkened(scales + 0.12 * smoothstep(0.4, 1.0, -sin(TAU * around))).lerp(Color("c98f72"), under * 0.7)
			return body.lerp(green.lerp(CREAM, under), head), 1.12, turn * Vector3.UP, 44, 90)
	for side: float in [-1.0, 1.0]:
		m.lump(place.call(0.315, 0.035, side * 0.052 + 0.025), Vector3(0.018, 0.018, 0.01), Color("d3b45e"), Color("d3b45e"), 0.0, turn, 9)
		m.lump(place.call(0.317, 0.035, side * 0.0595 + 0.025), Vector3(0.0105, 0.0105, 0.006), INK, INK, 0.0, turn, 8)
		# The edge of the gill cover, and a fin behind it.
		m.limb([place.call(0.21, 0.09, side * 0.055), place.call(0.19, 0.03, side * 0.083), place.call(0.215, -0.03, side * 0.07)], [0.004, 0.006, 0.004], green.darkened(0.25), green.darkened(0.25), 1.0, Vector3.BACK, 6, 12)
		_fin(m, place.call(0.17, -0.015, side * 0.07), turn * Vector3(-0.75, -0.12, side * 0.65).normalized(), turn * Vector3(0.1, 1.0, side * 0.2).normalized(), 0.15, 0.075, green)
	# A hooked jaw.
	m.limb([place.call(0.33, -0.005, 0.035), place.call(0.4, 0.0, 0.05), place.call(0.425, -0.03, 0.058)], [0.026, 0.02, 0.006], green, green.darkened(0.1), 1.0, Vector3.UP, 9, 12)
	m.limb([place.call(0.31, -0.045, 0.03), place.call(0.375, -0.055, 0.045), place.call(0.405, -0.025, 0.053)], [0.022, 0.015, 0.005], CREAM.darkened(0.1), green, 1.0, Vector3.UP, 8, 12)
	_fin(m, place.call(-0.02, 0.165, 0), turn * Vector3(-0.5, 0.86, 0).normalized(), turn * Vector3.BACK, 0.13, 0.15, red.darkened(0.12))
	_fin(m, place.call(-0.25, 0.075, 0.03), turn * Vector3(-0.8, 0.6, 0).normalized(), turn * Vector3.BACK, 0.06, 0.035, red.darkened(0.1))
	for up: float in [-1.0, 1.0]:
		_fin(m, place.call(-0.38, 0.0, 0.055), turn * Vector3(-0.72, 0.62 * up, 0.18).normalized(), turn * Vector3.BACK, 0.2, 0.1, red.darkened(0.18))
	# Rings spread where its back breaks the water.
	for i in 2:
		var ring := 0.2 + 0.07 * i
		m.surface(2, 40, func(across: float, around: float) -> Vector3: return at + turn * Vector3(cos(TAU * around) * (ring * 1.7 + 0.018 * (across - 0.5)), 0, sin(TAU * around) * (ring * 0.8 + 0.018 * (across - 0.5))) * Vector3(1, 0, 1) + Vector3.DOWN * (0.0505 - 0.004 * sin(PI * across)),
			func(_across: float, _around: float) -> Color: return Color("94ada0"))


## A ribbed fin that is thickest at its root.
static func _fin(m: FindMesh, at: Vector3, out: Vector3, face: Vector3, long: float, wide: float, color: Color) -> void:
	var side := out.cross(face).normalized()
	m.surface(12, 22, func(along: float, around: float) -> Vector3:
			var angle := TAU * around
			var half := wide * 0.5 * lerpf(0.75, 1.0, along) * sqrt(maxf(0.0, 1.0 - pow(maxf(along - 0.72, 0.0) / 0.28, 2.0)))
			return at + out * long * (along - 0.12) + side * cos(angle) * half + face * sin(angle) * lerpf(0.011, 0.0035, along),
		func(along: float, around: float) -> Color: return color.lightened(0.1 * along).darkened(0.16 * smoothstep(0.2, 0.9, sin(cos(TAU * around) * 17.0))))


static func _maidenhair(m: FindMesh) -> void:
	_stone(m, Vector3(-0.02, 0.05, -0.08), Vector3(0.34, 0.15, 0.24), Color("858179"))
	_forest_floor(m, Vector2(0.42, 0.34), 0.8)
	m.lump(Vector3(0.0, 0.135, -0.01), Vector3(0.14, 0.05, 0.11), MOSS.darkened(0.2), MOSS, 0.2, Basis.IDENTITY, 14)
	var green := Color("85a45c")
	for i in 6:
		var out := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4 + 0.5)
		var foot := out * 0.05 + Vector3(0, 0.13, 0.0)
		var tall := 0.56 - 0.05 * i
		var top := foot + out * (0.13 + 0.015 * i) + Vector3(0, tall, 0.05)
		m.limb([foot, foot.lerp(top, 0.5) - out * 0.02, top], [0.0075, 0.006, 0.005], INK, INK, 1.0, Vector3.BACK, 7, 14)
		# The stalk forks in two, and each arm carries fingers along its outer side: an open fan.
		for hand: float in [-1.0, 1.0]:
			for k in 5:
				var heading := out.rotated(Vector3.UP, hand * (0.2 + 0.42 * k))
				var start := top + out.rotated(Vector3.UP, hand * (0.75 + 0.3 * k)) * 0.022 * k
				var long := 0.3 - 0.035 * k
				var rib := [start, start + heading * long * 0.5 + Vector3.UP * 0.035, start + heading * long - Vector3.UP * 0.03]
				m.limb(rib, [0.003, 0.0026, 0.0015], INK, INK, 1.0, Vector3.BACK, 5, 8)
				var side := heading.cross(Vector3.UP)
				var count := 9 - k
				for j in count:
					var at := FindMesh._bend(rib, 0.1 + 0.86 * j / (count - 1.0))
					for edge: float in [-1.0, 1.0]:
						m.petal(at, (side * edge + heading * 0.35).normalized(), (Vector3.UP + side * edge * 0.25).normalized(), 0.064 - 0.003 * j, 0.056, [0.3, 0.85, 1.0, 0.86], green.lightened(0.06 * (j % 3)), 0.25, {"sway": 0.05, "flop": 0.0, "healthy": 0.0})


static func _hair_ice(m: FindMesh) -> void:
	_forest_floor(m, Vector2(0.52, 0.32), 0.3)
	_fallen_leaves(m, 14, 0.42, 0.06)
	var from := Vector3(-0.5, 0.13, 0.02)
	var to := Vector3(0.48, 0.2, -0.04)
	_billet(m, from, to, 0.075, 0.0, Color("6f5d50"), 0.12)
	_billet(m, Vector3(0.1, 0.17, 0.0), Vector3(0.3, 0.42, -0.1), 0.034, 0.0, Color("6f5d50"), 0.12)
	var white := Color("dfe5e8")
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 1000:
		var share := 0.1 + 0.68 * rng.randf()
		var turn := lerpf(-0.6, 2.1, rng.randf())
		var out := Vector3(0.0, sin(turn), cos(turn))
		var at := from.lerp(to, share) + out * 0.068
		var long := 0.21 * (0.78 + 0.22 * sin(share * 21.0)) * smoothstep(0.06, 0.24, share) * smoothstep(0.83, 0.66, share)
		# Each strand is as fine as silk. They part here and there, and all curl over the same way.
		var part := sin(share * 27.0)
		var curl := Vector3(0.22 * part, -0.75 * out.y - 0.12, 0.5)
		m.stem(PackedVector3Array([at, at + out * long * 0.4 + curl * long * 0.06, at + out * long * 0.72 + curl * long * 0.27, at + out * long * 0.86 + curl * long * 0.6, at + out * long * 0.8 + curl * long * 0.92]), 0.0045, 0.0014, white.darkened(0.045 * (i % 4)), 0.0, 0.0, 0.0, 3)


static func _pacific_wren(m: FindMesh) -> void:
	_forest_floor(m, Vector2(0.38, 0.32))
	_billet(m, Vector3(0.0, 0.02, 0.0), Vector3(0.03, 0.4, 0.02), 0.17, 0.0, BARK, 0.16)
	m.lump(Vector3(0.03, 0.4, 0.02), Vector3(0.165, 0.045, 0.16), MOSS.darkened(0.2), MOSS, 0.14, Basis.IDENTITY, 18)
	var brown := Color("865f41")
	var size := 0.72
	var turn := Basis(Vector3.UP, -0.7) * Basis(Vector3.BACK, 0.38)
	var at := Vector3(0.02, 0.6, 0.02)
	var place := func(x: float, y: float, z: float) -> Vector3: return at + turn * Vector3(x, y, z) * size
	m.skin([place.call(-0.17, 0.045, 0), place.call(-0.06, 0.0, 0), place.call(0.06, 0.01, 0), place.call(0.15, 0.08, 0), place.call(0.19, 0.14, 0)], [0.05 * size, 0.11 * size, 0.135 * size, 0.135 * size, 0.12 * size, 0.1 * size, 0.06 * size],
		func(along: float, around: float) -> Color:
			var bars := smoothstep(0.3, 0.8, sin(along * 74.0 + 1.6 * sin(around * TAU * 4.0)))
			return brown.lerp(Color("b4895f"), smoothstep(-0.1, 0.9, sin(TAU * around))).darkened(0.24 * bars * smoothstep(0.75, 0.5, along)), 1.0, turn * Vector3.UP, 34, 60)
	m.orb(place.call(0.2, 0.15, 0), Vector3(0.098, 0.088, 0.086) * size, func(out: Vector3) -> Color:
			var brow := smoothstep(0.13, 0.05, absf(out.y - 0.42 - 0.12 * out.x)) * smoothstep(0.35, 0.55, absf(out.z))
			return brown.lerp(Color("b4895f"), smoothstep(0.1, -0.5, out.y)).lerp(Color("d8bd92"), brow), turn, 18)
	# Its tail stands straight up, and its bill is open in song.
	for i in 5:
		var fan := (i - 2) * 0.13
		m.skin([place.call(-0.13, 0.04, 0.012 * (i - 2)), place.call(-0.2, 0.13, 0.03 * (i - 2) + 0.1 * fan), place.call(-0.21, 0.25 - 0.01 * absf(i - 2), 0.05 * (i - 2) + 0.1 * fan)], [0.032 * size, 0.035 * size, 0.029 * size], func(along: float, _around: float) -> Color: return brown.darkened(0.26 * smoothstep(0.1, 0.7, sin(along * 38.0))), 0.3, turn * Vector3.RIGHT, 10, 22)
	for jaw: Array in [[0.02, 0.015], [-0.01, -0.022]]:
		m.limb([place.call(0.272, 0.15 + jaw[0] * 0.3, 0), place.call(0.37, 0.15 + jaw[0] + jaw[1], 0)], [0.014 * size, 0.004 * size], Color("5b4a3e"), Color("7d6a58"), 0.8, turn * Vector3.UP, 8)
	for side: float in [-1.0, 1.0]:
		m.lump(place.call(0.238, 0.166, side * 0.071), Vector3.ONE * 0.0165 * size, INK, INK, 0.0, Basis.IDENTITY, 8)
		m.skin([place.call(0.11, 0.055, side * 0.085), place.call(0.0, 0.015, side * 0.125), place.call(-0.13, 0.03, side * 0.08)], [0.035 * size, 0.07 * size, 0.064 * size, 0.034 * size, 0.008 * size], func(along: float, _around: float) -> Color: return brown.darkened(0.05 + 0.25 * smoothstep(0.2, 0.75, sin(along * 40.0))), 0.36, turn * Vector3(0, 0.1, side), 18, 34)
		_bird_leg(m, place.call(0.02, -0.1, side * 0.05), Vector3(0.03, 0.435, 0.04) + Vector3(-0.64, 0.0, 0.76) * side * 0.045, turn, Color("b08a6c"), 0.0085)


# --- The mushroom glade -------------------------------------------------------------------------

static func _morel(m: FindMesh) -> void:
	_forest_floor(m, Vector2(0.4, 0.34), 0.35)
	_fallen_leaves(m, 16, 0.32, 0.06)
	for one: Array in [[Vector3(-0.08, 0.03, 0.0), 1.0, 0.05], [Vector3(0.2, 0.03, 0.08), 0.68, -0.12], [Vector3(0.05, 0.03, 0.24), 0.44, 0.1]]:
		var foot: Vector3 = one[0]
		var size: float = one[1]
		var lean := Vector3(one[2], 1.0, 0.03).normalized()
		var turn := _facing(lean)
		m.skin([foot, foot + lean * 0.17 * size, foot + lean * 0.33 * size], [0.088 * size, 0.07 * size, 0.066 * size], func(along: float, around: float) -> Color: return Color("ddd0ae").darkened(0.1 * smoothstep(0.2, 0.9, sin(around * TAU * 7.0 + along * 5.0)) + 0.1 * smoothstep(0.25, 0.0, along)), 1.0, Vector3.BACK, 26, 18)
		var hub := foot + lean * 0.46 * size
		# Deep pits lie between pale ridges, in uneven rows.
		var pit := func(down: float, around: float) -> float:
			var rows := down * 7.5 + 0.25 * sin(around * TAU * 3.0)
			var row := floorf(rows)
			var across := around * 9.0 + 0.5 * row + 0.16 * sin(row * 2.7)
			var cell := Vector2(absf(fposmod(across, 1.0) - 0.5), absf(fposmod(rows, 1.0) - 0.5))
			return smoothstep(0.5, 0.26, maxf(cell.x, cell.y)) * smoothstep(0.02, 0.1, down)
		m.surface(84, 108, func(down: float, around: float) -> Vector3:
				var angle := TAU * around
				var girth := 0.155 * pow(sin(PI * clampf(down * 0.9 + 0.02, 0.0, 1.0)), 0.72) * lerpf(0.86, 1.05, down)
				girth *= 1.0 - 0.2 * float(pit.call(down, around))
				return hub + turn * Vector3(cos(angle) * girth, 0.23 * cos(PI * minf(down * 0.96, 1.0)) + 0.02, sin(angle) * girth) * size,
			func(down: float, around: float) -> Color: return Color("c6a874").lerp(Color("6d5138"), float(pit.call(down, around))))


static func _fairy_ring(m: FindMesh) -> void:
	for i in 46:
		var out := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var reach := 0.42 + 0.1 * sin(i * 5.3)
		m.leaf(out * reach, i * 1.9, 1.35, 0.3, 0.15 + 0.03 * (i % 3), 0.016, [0.8, 1.0, 0.8, 0.1], DARK_LEAF.lerp(LEAF, 0.3), {"sway": 0.08, "healthy": 0.0})
	for i in 13:
		var angle := TAU * i / 13.0 + 0.07 * sin(i * 4.1)
		var foot := Vector3(cos(angle), 0.0, sin(angle)) * (0.42 + 0.025 * sin(i * 2.9))
		var size := 0.82 + 0.3 * absf(sin(i * 1.9))
		var top := foot + Vector3(0.02 * sin(i * 3.0), 0.17 * size, 0.02 * cos(i * 2.0))
		_toadstool(m, foot, top, 0.0105, 0.072 * size, 0.42, 0.0, func(out: float, _around: float) -> Color: return Color("a9764a").lerp(Color("d3af7c"), smoothstep(0.3, 0.95, out)), Color("e2d3b0"), Color("d8c39a"), Color("b99a6c"))


static func _amethyst_deceiver(m: FindMesh) -> void:
	_forest_floor(m, Vector2(0.42, 0.36), 0.7)
	_fallen_leaves(m, 18, 0.35, 0.062)
	var purple := Color("7d5b94")
	for one: Array in [[Vector3(-0.08, 0.03, -0.02), 0.5, 0.135, 0.03], [Vector3(0.1, 0.03, 0.04), 0.38, 0.11, 0.06], [Vector3(-0.22, 0.03, 0.1), 0.29, 0.09, -0.05], [Vector3(0.24, 0.03, -0.07), 0.31, 0.085, 0.07], [Vector3(0.02, 0.03, 0.19), 0.2, 0.068, 0.0]]:
		var foot: Vector3 = one[0]
		_toadstool(m, foot, foot + Vector3(one[3], one[1], 0.03), 0.018 + 0.02 * one[2], one[2], 0.56, 0.3, func(out: float, _around: float) -> Color: return purple.lerp(Color("a98bb4"), smoothstep(0.55, 1.0, out)).darkened(0.12 * smoothstep(0.3, 0.0, out)), Color("8c659f"), purple.lightened(0.12), Color("a99ab0"))


static func _puffball(m: FindMesh) -> void:
	_forest_floor(m, Vector2(0.48, 0.32))
	_billet(m, Vector3(-0.5, 0.1, -0.06), Vector3(0.5, 0.12, -0.02), 0.15, 0.55, Color("7a6450"), 0.09)
	for one: Array in [[-0.2, 0.0, 1.0], [-0.02, 0.03, 1.2], [0.17, 0.0, 0.92], [0.08, 0.13, 0.72], [-0.12, 0.14, 0.66], [0.31, 0.05, 0.62], [-0.33, 0.06, 0.6]]:
		var size: float = one[2]
		var foot := Vector3(one[0], 0.115 + sqrt(maxf(0.0, 0.0225 - one[1] * one[1])), one[1] - 0.03)
		var up := Vector3(0.05 * sin(size * 20.0), 1.0, one[1] * 3.2).normalized()
		var turn := _facing(up)
		# A pear on a short foot, dusted with grains, with a small mouth at the top.
		m.surface(48, 34, func(down: float, around: float) -> Vector3:
				var angle := TAU * around
				var girth := 0.094 * pow(sin(PI * clampf(down, 0.0, 1.0)), 0.8) * lerpf(1.1, 0.62, smoothstep(0.4, 0.85, down))
				var high := 0.115 * cos(PI * down) + 0.085 + 0.012 * smoothstep(0.16, 0.07, down) - 0.03 * smoothstep(0.045, 0.0, down)
				return foot + turn * Vector3(cos(angle) * girth, high, sin(angle) * girth) * size,
			func(down: float, around: float) -> Color:
				var grains := smoothstep(0.5, 0.9, sin(around * TAU * 13.0 + 2.0 * sin(down * 20.0)) * sin(down * 58.0))
				return Color("c9ab7c").lerp(Color("e2d2ae"), smoothstep(0.25, 0.8, down)).lerp(Color("a5835a"), 0.55 * grains * smoothstep(0.75, 0.3, down)).lerp(Color("5a4632"), smoothstep(0.05, 0.03, down)))


static func _velvet_shank(m: FindMesh) -> void:
	_forest_floor(m, Vector2(0.46, 0.34), 0.4)
	_billet(m, Vector3(-0.02, 0.0, -0.06), Vector3(0.0, 0.46, -0.1), 0.17, 0.0, Color("75614f"), 0.1)
	m.lump(Vector3(0.0, 0.47, -0.1), Vector3(0.17, 0.055, 0.165), Color("c3cedb"), Color("dfe5eb"), 0.12, Basis.IDENTITY, 18)
	for i in 11:
		var angle := 1.57 + (fposmod(i * 0.618, 1.0) - 0.5) * 2.3
		var out := Vector3(cos(angle), 0.0, sin(angle))
		var foot := Vector3(-0.01, 0.1 + 0.025 * (i * 5 % 11), -0.08) + out * 0.155
		var size := 0.07 + 0.012 * (i * 3 % 4)
		_toadstool(m, foot, foot + out * (0.09 + 0.014 * (i % 3)) + Vector3.UP * (0.085 + 0.01 * (i % 4)), 0.0135, size, 0.38, 0.0, func(share: float, _around: float) -> Color: return Color("b05f2e").lerp(Color("dda654"), smoothstep(0.35, 0.98, share)), Color("ead7a4"), Color("c08a48"), Color("4d382c"))
	for i in 7:
		var at := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4) * (0.17 + 0.016 * i) * Vector3(1.0, 1.0, 0.75)
		m.lump(at + Vector3.UP * 0.038, Vector3(0.075, 0.02, 0.055), Color("c9d3de"), Color("e4e9ee"), 0.15, Basis(Vector3.UP, i), 9)


static func _jelly_ear(m: FindMesh) -> void:
	_forest_floor(m, Vector2(0.4, 0.3))
	var trunk := [Vector3(-0.24, 0.0, -0.06), Vector3(-0.16, 0.34, -0.05), Vector3(0.02, 0.64, -0.03), Vector3(0.24, 0.9, -0.05)]
	m.skin(trunk, [0.105, 0.085, 0.072, 0.056, 0.03], func(along: float, around: float) -> Color:
			var furrow := sin(around * TAU * 7.0 + 3.0 * sin(along * 11.0))
			return Color("9a8a72").darkened(0.2 * smoothstep(0.2, -0.8, furrow)).lerp(MOSS, 0.8 * smoothstep(0.45, 0.8, sin(along * 13.0 + 1.0) - cos(TAU * (around - 0.8)) * 0.5)), 1.0, Vector3.FORWARD, 30, 54)
	for i in 7:
		var share := 0.2 + 0.1 * i
		var angle := 1.5 + (0.6 if i % 2 else -0.6)
		var out := Vector3(cos(angle), -0.08, sin(angle)).normalized()
		var size := 0.17 - 0.007 * i + 0.03 * sin(i * 4.0)
		var at := FindMesh._bend(trunk, share) + out * lerpf(0.095, 0.055, share)
		var side := out.cross(Vector3.UP).normalized()
		var over := side.cross(out)
		# A thin cup with a folded rim, darker and veined inside.
		m.surface(20, 28, func(along: float, around: float) -> Vector3:
				var turn := TAU * around
				var is_back := along < 0.5
				var t := along * 2.0 if is_back else (1.0 - along) * 2.0
				var reach := sin(t * PI * 0.5) * size * (0.58 + 0.07 * sin(turn * 2.0 + i) + 0.05 * sin(turn * 3.0 - i))
				var deep := (1.0 - cos(t * PI * 0.5)) * size * 0.4 + (0.0 if is_back else 0.011 + 0.02 * size * sin(turn * 3.0 + t * 5.0) * t)
				return at + out * deep + (side * cos(turn) + over * sin(turn) * 1.12) * reach,
			func(along: float, around: float) -> Color: return Color("a06b52").lightened(0.1 * sin(PI * along)) if along < 0.5 else Color("7c4a3c").lerp(Color("b57f64"), smoothstep(0.62, 0.5, along)).darkened(0.12 * smoothstep(0.5, 0.95, sin(around * TAU * 5.0 + along * 22.0))))


static func _log_rests(m: FindMesh) -> void:
	_forest_floor(m, Vector2(0.56, 0.26), 0.5)
	for x: float in [-0.33, 0.33]:
		_billet(m, Vector3(x, 0.07, -0.19), Vector3(x + 0.02, 0.07, 0.19), 0.055, 0.3)


## A log on two rests, with rows of wax over the holes where the spawn went in.
static func _mushroom_log(m: FindMesh, look: String) -> void:
	_log_rests(m)
	var girth := 0.135
	var from := Vector3(-0.52, 0.245, 0.0)
	var to := Vector3(0.52, 0.25, 0.01)
	var on := func(share: float, angle: float, out := 0.0) -> Vector3: return from.lerp(to, share) + Vector3(0, sin(angle), cos(angle)) * (girth + out)
	if look == "old":
		# Soft and pale, with chunks gone from it and moss moving in.
		_billet(m, from - Vector3.UP * 0.03, Vector3(0.05, 0.215, 0.0), girth * 0.93, 0.6, Color("a08a6d"), 0.16)
		_billet(m, Vector3(0.12, 0.2, 0.03), to - Vector3(0.05, 0.06, 0.0), girth * 0.86, 0.6, Color("a08a6d"), 0.18)
		for i in 16:
			m.lump(Vector3(-0.42 + 0.056 * i, 0.055, 0.17 + 0.05 * sin(i * 2.6)), Vector3(0.036, 0.018, 0.025) * (0.7 + 0.2 * (i % 3)), Color("a08263"), Color("bfa27c"), 0.2, Basis(Vector3.UP, i * 1.3), 7)
		return
	_billet(m, from, to, girth, 0.12 if look != "sealed" else 0.0, Color("857362"), 0.035)
	for row in 3:
		for i in 6:
			var angle := 0.15 + row * 0.62
			var spot: Vector3 = on.call(0.1 + 0.155 * i + 0.075 * (row % 2), angle, -0.004)
			m.lump(spot, Vector3(0.021, 0.008, 0.021), WAX, WAX.lightened(0.15), 0.1, _facing(Vector3(0, sin(angle), cos(angle))), 8)
	match look:
		"oyster":
			for cluster: Array in [[0.17, 0.5, 1.0], [0.47, 0.35, 1.2], [0.78, 0.6, 0.95]]:
				for i in 8:
					var row := i / 3
					var angle: float = cluster[1] + 0.34 * row - 0.2
					var share: float = cluster[0] + (i % 3 - 1 + 0.5 * (row % 2)) * 0.052
					var out := Vector3((i % 3 - 1) * 0.42, 0.1 + 0.14 * row, 1.0).normalized()
					var size: float = cluster[2] * (0.185 - 0.022 * row + 0.014 * sin(i * 3.0))
					_shelf(m, on.call(share, angle, -0.02), out, size, Color("8a7d72"), Color("b3aaa0"), Color("ece5d4"))
		"shiitake":
			for i in 11:
				var angle: float = [0.5, 0.95, 0.2, 1.35][i % 4]
				var share := 0.08 + 0.083 * i
				var foot: Vector3 = on.call(share, angle, -0.015)
				var out := Vector3(0.12 * sin(i * 2.0), sin(angle) * 0.7 + 0.55, cos(angle)).normalized()
				var size := 0.074 + 0.012 * (i * 3 % 4)
				# Warm brown, with pale flecks toward the rim.
				_toadstool(m, foot, foot + out * (0.085 + 0.012 * (i % 3)), 0.018, size, 0.5, 0.0, func(share_out: float, around: float) -> Color: return Color("6d4a34").lerp(Color("9a7250"), smoothstep(0.45, 1.0, share_out)).lerp(Color("d3bd96"), 0.8 * smoothstep(0.35, 0.8, sin(around * TAU * 11.0 + 3.0 * sin(share_out * 17.0)) * sin(share_out * 29.0 + 2.0 * sin(around * TAU * 5.0))) * smoothstep(0.42, 0.7, share_out)), Color("eadfc6"), Color("dccbaa"), Color("c0a583"))
		"mane":
			for tuft: Array in [[0.24, 0.42, 1.0], [0.62, 0.5, 1.25]]:
				var hub: Vector3 = on.call(tuft[0], tuft[1], 0.05)
				var size: float = tuft[2]
				m.lump(hub, Vector3(0.115, 0.095, 0.095) * size, Color("d8ccb0"), Color("efe8d8"), 0.05, Basis.IDENTITY, 16)
				# Soft spines hang all over it, the longest below.
				for i in 210:
					var tilt := acos(1.0 - 1.86 * (i + 0.5) / 210.0)
					var out := Vector3(sin(tilt) * cos(i * 2.4), cos(tilt), sin(tilt) * sin(i * 2.4))
					if out.z < -0.55:
						continue
					var foot := hub + out * Vector3(0.108, 0.088, 0.09) * size
					var long := lerpf(0.05, 0.115, smoothstep(0.7, -0.6, out.y)) * size
					m.stem(PackedVector3Array([foot, foot + out * long * 0.4 + Vector3.DOWN * long * 0.35, foot + out * long * 0.5 + Vector3.DOWN * long]), 0.0095 * size, 0.0025, Color("efe8d8").darkened(0.05 * (i % 3)), 0.0, 0.0, 0.0, 5)


# --- The fallen giant -----------------------------------------------------------------------------

## A dead stem with a hole that somebody has dug.
static func _snag(m: FindMesh, at: Vector3, tall: float, girth: float, hole: Vector3, size: Vector2) -> void:
	var bark := Color("85705d")
	m.surface(70, 60, func(along: float, around: float) -> Vector3:
			var turn := TAU * around
			var share := minf(along / 0.94, 1.0)
			var lid := smoothstep(0.94, 1.0, along)
			var high := share * tall + 0.07 * tall * sin(turn * 2.0 + 0.6) * share + 0.03 * absf(sin(turn * 6.0)) * smoothstep(0.85, 1.0, share)
			var reach := girth * (1.0 - 0.12 * share + 0.35 * pow(1.0 - share, 5.0) * (0.8 + 0.4 * sin(turn * 4.0))) * (1.0 + 0.03 * sin(turn * 9.0 + 2.0 * sin(share * 8.0))) * (1.0 - lid)
			var spot := Vector3(cos(turn) * reach, high - 0.05 * lid, sin(turn) * reach)
			var off := Vector2((spot.x - hole.x) / size.x, (high - hole.y) / size.y)
			if spot.z > 0.0:
				spot.z -= girth * 0.8 * smoothstep(1.15, 0.8, maxf(absf(off.x), absf(off.y)))
			return at + spot,
		func(along: float, around: float) -> Color:
			var turn := TAU * around
			var share := minf(along / 0.94, 1.0)
			if along > 0.95:
				return WOOD.darkened(0.25)
			var reach := girth * (1.0 - 0.12 * share)
			var off := Vector2((cos(turn) * reach - hole.x) / size.x, (share * tall + 0.07 * tall * sin(turn * 2.0 + 0.6) * share - hole.y) / size.y)
			var inside := smoothstep(1.2, 0.95, maxf(absf(off.x), absf(off.y))) * (1.0 if sin(turn) > 0.0 else 0.0)
			var furrow := sin(turn * 9.0 + 2.0 * sin(share * 8.0)) + 0.4 * sin(turn * 21.0 + share * 30.0)
			var color := bark.darkened(0.2 * smoothstep(0.1, -1.0, furrow)).lerp(MOSS, 0.85 * smoothstep(0.32, 0.05, share + 0.1 * sin(turn * 3.0)))
			var deep := smoothstep(0.95, 0.6, maxf(absf(off.x), absf(off.y)))
			return color.lerp(WOOD.lerp(Color("4a3428"), deep), inside))


static func _woodpecker(m: FindMesh) -> void:
	_forest_floor(m, Vector2(0.36, 0.34))
	_snag(m, Vector3(0.0, 0.0, -0.06), 0.98, 0.15, Vector3(0.075, 0.76, 0.0), Vector2(0.055, 0.075))
	for i in 9:
		m.petal(Vector3.BACK.rotated(Vector3.UP, i * 0.7 - 2.8) * (0.23 + 0.02 * (i % 3)) + Vector3.UP * 0.065, Vector3.RIGHT.rotated(Vector3.UP, i * 1.9), Vector3.UP, 0.07, 0.022, [0.7, 1.0, 0.8, 0.3], WOOD, 0.1, {"sway": 0.0, "flop": 0.0, "healthy": 0.0})
	var black := Color("45414a")
	var red := Color("b8403a")
	# It clings upright to the side of the stem, propped on its stiff tail, and leans back to strike.
	var hub := Vector3(0.17, 0.42, -0.03)
	var place := func(x: float, y: float, z: float) -> Vector3: return hub + Vector3(x, y, z)
	m.skin([place.call(0.02, -0.17, 0.0), place.call(0.05, -0.05, 0.02), place.call(0.065, 0.08, 0.025), place.call(0.08, 0.19, 0.02), place.call(0.09, 0.27, 0.015), place.call(0.075, 0.32, 0.01)], [0.03, 0.068, 0.08, 0.077, 0.063, 0.046, 0.043, 0.05, 0.035],
		func(along: float, around: float) -> Color:
			# A white line runs from its cheek down the side of the neck.
			var side := absf(cos(TAU * around))
			return black.lerp(CREAM, smoothstep(0.62, 0.8, side) * smoothstep(0.6, 0.7, along)), 1.0, Vector3.RIGHT, 40, 60)
	m.orb(place.call(0.07, 0.335, 0.01), Vector3(0.062, 0.05, 0.05), func(out: Vector3) -> Color:
			var mask := smoothstep(0.16, 0.08, absf(out.y - 0.12)) * smoothstep(0.25, 0.4, absf(out.z))
			return CREAM.lerp(red, smoothstep(0.38, 0.5, out.y)).lerp(black, mask).lerp(red, smoothstep(0.1, 0.03, absf(out.y + 0.42)) * smoothstep(0.1, -0.2, out.x) * smoothstep(0.4, 0.6, absf(out.z))), Basis.IDENTITY, 22)
	# The crest sweeps back to a point.
	m.skin([place.call(0.03, 0.36, 0.01), place.call(0.075, 0.388, 0.01), place.call(0.12, 0.4, 0.009), place.call(0.168, 0.398, 0.006)], [0.026, 0.042, 0.036, 0.022, 0.004], func(along: float, around: float) -> Color: return red.darkened(0.16 * smoothstep(0.2, 0.9, sin(sin(TAU * around) * 9.0 + along * 3.0)) * smoothstep(0.1, 0.4, along)), 0.48, Vector3.BACK, 24, 24)
	m.limb([place.call(0.02, 0.33, 0.01), place.call(-0.055, 0.32, 0.005), place.call(-0.1, 0.315, 0.0)], [0.02, 0.013, 0.005], Color("8a8580"), Color("5f5a58"), 0.9, Vector3.UP, 9, 12)
	for side: float in [-1.0, 1.0]:
		m.lump(place.call(0.05, 0.343, 0.01 + side * 0.047), Vector3(0.0125, 0.0125, 0.007), Color("d9bb5e"), Color("d9bb5e"), 0.0, Basis.IDENTITY, 8)
		m.lump(place.call(0.049, 0.343, 0.01 + side * 0.0515), Vector3(0.0075, 0.0075, 0.005), INK, INK, 0.0, Basis.IDENTITY, 7)
		m.skin([place.call(0.09, 0.15, 0.02 + side * 0.05), place.call(0.095, 0.02, 0.02 + side * 0.067), place.call(0.05, -0.19, side * 0.025)], [0.028, 0.055, 0.05, 0.03, 0.008], func(along: float, around: float) -> Color: return black.lightened(0.05 + 0.06 * smoothstep(0.5, 0.9, sin(around * TAU * 6.0)) * along), 0.36, Vector3(0.35, 0, side), 18, 26)
		for toe in 3:
			var grip := place.call(-0.065 if side > 0.0 else -0.035, 0.03 * (toe - 1), 0.03 + side * 0.035 + 0.012 * (toe - 1)) as Vector3
			m.limb([place.call(0.02, -0.02, 0.02 + side * 0.045), grip + Vector3(0.025, 0.0, 0.0), grip], [0.014, 0.009, 0.004], Color("7f7b80"), Color("5a565c"), 1.0, Vector3.UP, 7, 10)
	for i in 5:
		m.limb([place.call(0.02, -0.13, 0.01 * (i - 2)), place.call(0.02, -0.24, 0.022 * (i - 2)), place.call(-0.015, -0.33 + 0.012 * absf(i - 2), 0.025 * (i - 2))], [0.022, 0.02, 0.005], black, black.lightened(0.06), 0.4, Vector3.RIGHT, 8, 12)


static func _flying_squirrel(m: FindMesh) -> void:
	_billet(m, Vector3(-0.56, 0.13, -0.03), Vector3(0.56, 0.16, -0.05), 0.16, 0.6)
	_fern(m, Vector3(-0.42, 0.16, -0.15), 7, 0.36, LEAF)
	var fur := Color("a08872")
	var pale := Color("e3d8c4")
	var turn := Basis(Vector3.UP, -0.62)
	var at := Vector3(0.05, 0.3, -0.01)
	var place := func(x: float, y: float, z: float) -> Vector3: return at + turn * Vector3(x, y, z)
	m.skin([place.call(-0.13, 0.05, 0), place.call(-0.1, 0.11, 0), place.call(-0.03, 0.2, 0), place.call(0.05, 0.29, 0), place.call(0.1, 0.33, 0)], [0.06, 0.11, 0.122, 0.116, 0.1, 0.09, 0.075], func(along: float, around: float) -> Color: return fur.darkened(0.05 * sin(along * 50.0 + around * 9.0)).lerp(pale, smoothstep(0.1, 0.5, sin(TAU * around))), 1.0, turn * Vector3(-0.7, 0.7, 0), 32, 40)
	m.orb(place.call(0.095, 0.345, 0), Vector3(0.105, 0.09, 0.094), func(out: Vector3) -> Color: return fur.lerp(pale, smoothstep(0.0, -0.35, out.y - 0.2 * out.x)), turn, 22)
	m.skin([place.call(0.14, 0.33, 0), place.call(0.19, 0.318, 0), place.call(0.212, 0.314, 0)], [0.06, 0.044, 0.026], func(_along: float, around: float) -> Color: return fur.lightened(0.08).lerp(pale, smoothstep(-0.1, 0.4, sin(TAU * around))), 0.9, Vector3.UP, 14, 12)
	m.lump(place.call(0.222, 0.322, 0), Vector3(0.011, 0.01, 0.014), Color("8a5f5a"), Color("8a5f5a"), 0.0, turn, 8)
	# A soft tail, flat as a feather, lies up its back.
	m.skin([place.call(-0.14, 0.03, 0), place.call(-0.25, 0.06, 0.01), place.call(-0.29, 0.2, 0.02), place.call(-0.25, 0.36, 0.03), place.call(-0.29, 0.46, 0.04)], [0.03, 0.062, 0.085, 0.09, 0.086, 0.075, 0.035], func(along: float, around: float) -> Color: return fur.darkened(0.14 * along + 0.06 * sin(around * TAU * 9.0 + along * 14.0)), 0.4, turn * Vector3.LEFT, 24, 34)
	for side: float in [-1.0, 1.0]:
		# Its eyes are huge, for the dark.
		m.lump(place.call(0.145, 0.362, side * 0.066), Vector3(0.034, 0.036, 0.024), INK, INK, 0.0, turn, 14)
		m.lump(place.call(0.166, 0.378, side * 0.08), Vector3.ONE * 0.007, CREAM, CREAM, 0.0, Basis.IDENTITY, 6)
		m.skin([place.call(0.06, 0.41, side * 0.055), place.call(0.05, 0.45, side * 0.072), place.call(0.05, 0.478, side * 0.08)], [0.026, 0.03, 0.01], func(_along: float, around: float) -> Color: return fur.lerp(Color("c79f8d"), smoothstep(0.2, 0.7, sin(TAU * around))), 0.45, turn * Vector3.LEFT, 12, 12)
		# A fold of loose skin edged with dark fur runs from wrist to ankle.
		m.skin([place.call(0.075, 0.24, side * 0.09), place.call(0.03, 0.14, side * 0.128), place.call(0.0, 0.05, side * 0.125), place.call(0.04, 0.0, side * 0.1)], [0.022, 0.06, 0.064, 0.024], func(_along: float, around: float) -> Color: return fur.darkened(0.1).lerp(Color("7d6857"), smoothstep(0.3, 0.9, cos(TAU * around) * side)), 0.4, turn * Vector3(0.3, 0, side), 14, 22)
		m.limb([place.call(0.06, 0.25, side * 0.065), place.call(0.12, 0.2, side * 0.085), place.call(0.17, 0.215, side * 0.03)], [0.034, 0.028, 0.014], fur, pale, 1.0, Vector3.UP, 11, 16)
		m.limb([place.call(-0.05, 0.04, side * 0.085), place.call(0.06, 0.018, side * 0.1), place.call(0.12, 0.015, side * 0.1)], [0.036, 0.026, 0.012], fur, pale, 0.8, Vector3.UP, 11, 14)
	# It holds a truffle in both paws.
	m.lump(place.call(0.185, 0.215, 0), Vector3(0.036, 0.034, 0.036), Color("5b4638"), Color("7a6350"), 0.12, turn, 12)


static func _saw_whet_owl(m: FindMesh) -> void:
	_forest_floor(m, Vector2(0.3, 0.28))
	_billet(m, Vector3(0.0, 0.0, -0.02), Vector3(0.0, 0.3, 0.0), 0.14, 0.0, BARK, 0.14)
	m.lump(Vector3(0, 0.3, 0.0), Vector3(0.14, 0.04, 0.14), MOSS.darkened(0.2), MOSS, 0.14, Basis.IDENTITY, 18)
	var brown := Color("8d6648")
	var white := Color("e6dcc8")
	var floor := Vector3(0, 0.31, 0.0)
	# Barely longer than its own head, with broad brown streaks on a pale front.
	m.skin([floor + Vector3(0, 0.03, -0.02), floor + Vector3(0, 0.14, 0.0), floor + Vector3(0, 0.29, 0.0), floor + Vector3(0, 0.4, 0.005)], [0.085, 0.135, 0.153, 0.156, 0.154, 0.156, 0.15], func(along: float, around: float) -> Color:
			var front := cos(TAU * (around - 0.75))
			var streaks := smoothstep(0.15, 0.6, cos(around * TAU * 15.0) + 0.3 * sin(along * 23.0 + 5.0 * floorf(around * 15.0)) - 0.1)
			return white.lerp(brown, maxf(streaks * 0.85, smoothstep(0.35, 0.0, front))), 0.92, Vector3.BACK, 72, 50)
	m.orb(floor + Vector3(0, 0.425, 0.01), Vector3(0.172, 0.142, 0.148), func(out: Vector3) -> Color:
			var flecks := smoothstep(0.45, 0.85, sin(atan2(out.x, out.z) * 17.0)) * smoothstep(0.3, 0.6, out.y)
			return brown.darkened(0.06).lerp(white, 0.75 * flecks), Basis.IDENTITY, 30)
	for side: float in [-1.0, 1.0]:
		var look := Basis(Vector3.UP, side * 0.38)
		var eye := floor + Vector3(side * 0.066, 0.43, 0.133)
		# Pale discs with fine rays meet in a white V above the bill.
		m.orb(eye - look.z * 0.012, Vector3(0.083, 0.087, 0.028), func(out: Vector3) -> Color:
				var reach := Vector2(out.x, out.y).length()
				return Color("cdb192").lerp(white, smoothstep(0.35, -0.5, out.x * side - out.y * 0.4)).lerp(brown, 0.4 * smoothstep(0.3, 0.9, sin(atan2(out.y, out.x) * 15.0)) * smoothstep(0.45, 0.8, reach)).lerp(brown.darkened(0.3), smoothstep(0.86, 0.97, reach)), look, 20)
		m.lump(eye + look.z * 0.006, Vector3(0.037, 0.037, 0.019), Color("d8ab3c"), Color("d8ab3c"), 0.0, look, 14)
		m.lump(eye + look * Vector3(0, 0.001, 0.0185), Vector3(0.022, 0.022, 0.0095), INK, INK, 0.0, look, 12)
		m.lump(eye + look * Vector3(-0.009, 0.013, 0.0255), Vector3.ONE * 0.0045, CREAM, CREAM, 0.0, Basis.IDENTITY, 6)
		# Short wings, with a row of white spots.
		m.skin([floor + Vector3(side * 0.12, 0.34, -0.01), floor + Vector3(side * 0.152, 0.21, -0.03), floor + Vector3(side * 0.1, 0.02, -0.1)], [0.04, 0.085, 0.088, 0.055, 0.012], func(along: float, around: float) -> Color:
				return brown.darkened(0.1).lerp(white, 0.85 * smoothstep(0.25, 0.7, sin(along * 34.0)) * smoothstep(0.16, 0.05, absf(fposmod(around - 0.62 if side > 0.0 else around - 0.88, 1.0) - 0.5) - 0.3)), 0.42, Vector3(side, 0, 0), 30, 40)
		for toe in 3:
			m.limb([floor + Vector3(side * 0.05 + (toe - 1) * 0.012, 0.04, 0.09), floor + Vector3(side * 0.05 + (toe - 1) * 0.024, 0.03, 0.14), floor + Vector3(side * 0.05 + (toe - 1) * 0.026, 0.008, 0.155)], [0.016, 0.014, 0.004], white, Color("5a4a3e"), 1.0, Vector3.UP, 8, 10)
	m.limb([floor + Vector3(0, 0.415, 0.145), floor + Vector3(0, 0.4, 0.168), floor + Vector3(0, 0.375, 0.16)], [0.014, 0.013, 0.004], INK, INK, 1.0, Vector3.RIGHT, 9, 12)
	m.skin([floor + Vector3(0, 0.1, -0.11), floor + Vector3(0, 0.0, -0.17), floor + Vector3(0, -0.09, -0.19)], [0.05, 0.055, 0.045], func(along: float, _around: float) -> Color: return brown.darkened(0.12).lerp(white, 0.7 * smoothstep(0.75, 0.95, sin(along * 20.0))), 0.35, Vector3.BACK, 16, 20)


static func _ensatina(m: FindMesh) -> void:
	_forest_floor(m, Vector2(0.52, 0.34), 0.5)
	# The rotten branch that it was hiding under.
	_billet(m, Vector3(-0.46, 0.1, -0.2), Vector3(0.42, 0.12, -0.24), 0.11, 0.45)
	var orange := Color("b5673c")
	var belly := Color("d99a5e")
	var y := 0.115
	m.skin([Vector3(-0.42, y - 0.02, 0.19), Vector3(-0.34, y + 0.005, 0.08), Vector3(-0.2, y, 0.04), Vector3(-0.02, y + 0.01, 0.09), Vector3(0.14, y + 0.01, 0.1), Vector3(0.27, y + 0.02, 0.03), Vector3(0.36, y + 0.028, 0.04)],
		# Its tail is pinched where it meets the body.
		[0.006, 0.02, 0.036, 0.044, 0.042, 0.026, 0.044, 0.054, 0.056, 0.053, 0.046, 0.04, 0.05, 0.046, 0.02], func(along: float, around: float) -> Color:
			var grooves := 0.1 * smoothstep(0.6, 0.98, sin(along * 105.0)) * smoothstep(0.36, 0.42, along) * smoothstep(0.76, 0.7, along)
			var spots := smoothstep(0.7, 0.9, sin(along * 53.0 + 2.0 * sin(around * 14.0)) * cos(around * TAU * 4.0 + along * 21.0))
			return orange.darkened(grooves).lerp(Color("dba864"), 0.8 * spots).lerp(belly, smoothstep(0.1, 0.8, sin(TAU * around))), 0.88, Vector3.UP, 36, 96)
	for side: float in [-1.0, 1.0]:
		var eye := Vector3(0.32, y + 0.05, 0.036 + side * 0.036)
		m.lump(eye, Vector3(0.015, 0.014, 0.012), INK, INK, 0.0, Basis.IDENTITY, 10)
		m.limb([eye + Vector3(-0.012, 0.01, side * 0.003), eye + Vector3(0.003, 0.015, side * 0.003), eye + Vector3(0.015, 0.0075, side * 0.003)], [0.004, 0.006, 0.004], Color("dba864"), Color("dba864"), 1.0, Vector3.UP, 6, 8)
		for leg: Array in [[Vector3(0.21, y - 0.005, 0.055), 0.05], [Vector3(-0.12, y - 0.005, 0.07), -0.05]]:
			var hip: Vector3 = leg[0] + Vector3(0, 0, side * 0.022)
			var knee := hip + Vector3(leg[1] * 0.5, 0.008, side * 0.075)
			var foot := knee + Vector3(leg[1] * 0.7, -0.052, side * 0.035)
			m.limb([hip, knee, foot], [0.023, 0.019, 0.013], orange, belly, 1.0, Vector3.UP, 9, 14)
			for toe in 4:
				m.limb([foot, foot + Vector3(leg[1] * 0.4 + (toe - 1.5) * 0.018, -0.003, side * 0.03)], [0.009, 0.004], belly, belly, 1.0, Vector3.UP, 6)


static func _bumble_queen(m: FindMesh) -> void:
	var soft := Color("9c7450")
	var hollow := Vector3(0.0, 0.17, 0.12)
	# A cut-away of crumbly wood, with a round chamber just her size.
	m.surface(46, 60, func(along: float, around: float) -> Vector3:
			var turn := TAU * around
			var spot := Vector3(cos(turn) * 0.44 * (1.0 + 0.09 * sin(turn * 3.0) + 0.05 * sin(turn * 7.0)), 0.0, sin(turn) * 0.32 * (1.0 + 0.08 * sin(turn * 4.0)))
			var out := cos(along * PI * 0.5)
			var at := Vector3(spot.x * out, 0.36 * sin(along * PI * 0.5) * (1.0 + 0.1 * sin(turn * 3.0 + 1.0) * out), spot.z * out - 0.06)
			var off := Vector2((at.x - hollow.x) / 0.215, (at.y - hollow.y) / 0.14).length()
			if at.z > 0.0:
				at.z -= 0.25 * sqrt(smoothstep(1.06, 0.55, off))
			return at,
		func(along: float, around: float) -> Color:
			var turn := TAU * around
			var out := cos(along * PI * 0.5)
			var off := Vector2((cos(turn) * 0.44 * out - hollow.x) / 0.215, (0.36 * sin(along * PI * 0.5) - hollow.y) / 0.14).length()
			var crumbs := 0.14 * smoothstep(0.1, 0.9, sin(turn * 17.0 + 3.0 * sin(along * 13.0)) * sin(along * 37.0))
			var color := soft.darkened(crumbs).lerp(MOSS, 0.85 * smoothstep(0.62, 0.8, along + 0.08 * sin(turn * 5.0)))
			return color.lerp(Color("62462f"), 0.85 * smoothstep(1.02, 0.75, off) * smoothstep(0.0, 0.25, sin(turn))))
	var gold := Color("d3a83e")
	var black := Color("40373a")
	# Curled on her side, with her legs tucked in.
	var turn := Basis(Vector3.BACK, 0.14) * Basis(Vector3.UP, 0.18)
	var at := Vector3(-0.005, 0.128, 0.125)
	var place := func(x: float, y: float, z: float) -> Vector3: return at + turn * Vector3(x, y, z)
	m.skin([place.call(-0.155, -0.035, 0.012), place.call(-0.1, 0.0, 0), place.call(-0.02, 0.018, 0), place.call(0.04, 0.02, 0)], [0.012, 0.045, 0.07, 0.08, 0.078, 0.06], func(along: float, around: float) -> Color:
			var edge := along + 0.012 * sin(around * TAU * 21.0)
			return black.lerp(gold, smoothstep(0.62, 0.66, edge) * smoothstep(0.86, 0.82, edge)).lerp(Color("e0d6bd"), smoothstep(0.24, 0.19, edge) * smoothstep(0.04, 0.09, edge)), 0.95, turn * Vector3.UP, 44, 60)
	m.orb(place.call(0.075, 0.022, 0), Vector3(0.067, 0.07, 0.07), func(out: Vector3) -> Color: return gold.lerp(black, smoothstep(0.2, 0.1, absf(out.x + 0.1 + 0.05 * sin(out.z * 24.0)))), turn, 24)
	m.orb(place.call(0.145, -0.006, 0.004), Vector3(0.04, 0.05, 0.046), func(out: Vector3) -> Color: return black.lerp(gold, smoothstep(0.55, 0.8, out.y)), turn, 16)
	# Short fur, all lying toward her tail.
	for i in 260:
		var share := fposmod(i * 0.618, 1.0)
		var angle := i * 2.4
		var spine := [Vector3(-0.12, -0.01, 0.0), Vector3(-0.05, 0.012, 0), Vector3(0.02, 0.02, 0), Vector3(0.075, 0.022, 0), Vector3(0.115, 0.012, 0)]
		var girth: float = lerpf([0.056, 0.076, 0.076, 0.068, 0.052][int(share * 4.0)], [0.056, 0.076, 0.076, 0.068, 0.052][int(share * 4.0) + 1], fposmod(share * 4.0, 1.0))
		var ring := Vector3(0, sin(angle), cos(angle))
		if ring.z < -0.4:
			continue
		var x := lerpf(-0.12, 0.115, share)
		var foot: Vector3 = FindMesh._bend(spine, share) + ring * girth * 0.97
		var is_gold := (x > -0.02 and x < 0.02) or x > 0.082 or (x < 0.056 and x > 0.045)
		m.spine(place.call(foot.x, foot.y, foot.z), (turn * (ring + Vector3(-1.1, 0, 0))).normalized(), 0.0035, 0.02, gold if is_gold else black.lightened(0.05))
	for side: float in [-1.0, 1.0]:
		m.lump(place.call(0.152, 0.0, side * 0.038 + 0.004), Vector3(0.015, 0.023, 0.012), INK, INK, 0.0, turn, 9)
		m.limb([place.call(0.17, 0.02, side * 0.016), place.call(0.196, -0.005, side * 0.026), place.call(0.187, -0.045, side * 0.036)], [0.006, 0.005, 0.0045], INK, INK, 1.0, Vector3.BACK, 6, 12)
	for i in 3:
		var hip: Vector3 = place.call(0.085 - 0.04 * i, -0.03, 0.045)
		m.limb([hip, hip + Vector3(0.03 - 0.02 * i, -0.02, 0.04), hip + Vector3(0.045 - 0.035 * i, -0.045, 0.015)], [0.01, 0.007, 0.003], INK, Color("5a4a44"), 1.0, Vector3.BACK, 8, 14)
	# Her wings lie folded along her back.
	m.skin([place.call(0.06, 0.068, 0.04), place.call(-0.02, 0.075, 0.062), place.call(-0.13, 0.035, 0.066)], [0.012, 0.034, 0.038, 0.016], func(along: float, around: float) -> Color: return Color("b8ab98").darkened(0.22 * smoothstep(0.75, 0.97, sin(around * TAU * 5.0 + along * 5.0))), 0.12, turn * Vector3(0, 0.8, 0.7), 20, 20)


static func _slime_mold(m: FindMesh) -> void:
	_forest_floor(m, Vector2(0.5, 0.32))
	var girth := 0.21
	_billet(m, Vector3(-0.52, 0.14, -0.04), Vector3(0.52, 0.16, -0.02), girth, 0.3, Color("7a6450"), 0.05)
	var yellow := Color("d8b544")
	var on := func(x: float, angle: float) -> Vector3: return Vector3(x, 0.15 + 0.02 * x + sin(angle) * girth * 1.0, -0.03 + 0.02 * x + cos(angle) * girth * 1.0)
	# Thick veins fork again and again toward a ruffled front.
	var ends: Array = [[Vector2(-0.4, 0.6), 0.0]]
	for step in 5:
		var next: Array = []
		for k in ends.size():
			var from: Vector2 = ends[k][0]
			for fork: float in [-1.0, 1.0]:
				var heading: float = ends[k][1] * 0.55 + fork * (0.62 - 0.07 * step) + 0.12 * sin(k * 5.0 + step)
				var to := from + Vector2(cos(heading) * 0.125, sin(heading) * 0.52 * (1.0 - 0.1 * step))
				to.y = clampf(to.y, -0.15, 1.75)
				var mid := from.lerp(to, 0.5) + Vector2(0.012 * sin(k * 3.0 + step), 0.05 * fork)
				var thick := 0.017 - 0.0024 * step
				m.limb([on.call(from.x, from.y), on.call(mid.x, mid.y), on.call(to.x, to.y)], [thick, thick * 0.9, thick * 0.8], yellow, yellow.lightened(0.05), 0.75, Vector3.UP, 7, 8)
				next.append([to, heading])
		ends = next
	for k in ends.size():
		var spot: Vector2 = ends[k][0]
		var out := Vector3(0, sin(spot.y), cos(spot.y))
		m.lump(on.call(spot.x + 0.012, spot.y), Vector3(0.046, 0.016, 0.034), yellow.darkened(0.1), Color("e6cb68"), 0.2, _facing(out) * Basis(Vector3.UP, k * 1.7), 9)
	m.lump(on.call(-0.41, 0.6), Vector3(0.05, 0.02, 0.05), yellow.darkened(0.08), yellow, 0.2, _facing(Vector3(0, sin(0.6), cos(0.6))), 10)


# --- Plants and heaps -----------------------------------------------------------------------------

static func _hemlock_seedling(m: FindMesh) -> void:
	var green := Color("62854f")
	# The top of a young hemlock always nods.
	var stem := [Vector3.ZERO, Vector3(0.01, 0.35, 0), Vector3(0.0, 0.68, 0), Vector3(0.07, 0.84, 0.02)]
	m.limb(stem, [0.022, 0.016, 0.01, 0.004], BARK, LEAF, 1.0, Vector3.BACK, 7, 14)
	for i in 34:
		var share := 0.16 + 0.8 * i / 33.0
		var at := FindMesh._bend(stem, share)
		var out := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var long := lerpf(0.36, 0.08, share)
		_frond(m, [at, at + out * long * 0.5 + Vector3.UP * 0.03, at + out * long - Vector3.UP * 0.05], 0.034 + 0.03 * long, green.lerp(Color("8fae62"), 0.6 * share), 16, 0.28)


static func _leaf_heap(m: FindMesh) -> void:
	m.ground(Vector2(0.5, 0.42), func(x: float, z: float) -> float: return 0.05 + 0.24 * smoothstep(1.0, 0.0, Vector2(x / 0.5, z / 0.42).length()), func(x: float, z: float) -> Color: return Color("8a5f3d").darkened(0.1 * sin(x * 25.0 + z * 19.0)), 14, 40)
	for i in 84:
		var share := sqrt((i + 0.5) / 84.0)
		var at := Vector3(cos(i * 2.4) * 0.5, 0, sin(i * 2.4) * 0.42) * share * 0.85
		at.y = 0.055 + 0.24 * smoothstep(1.0, 0.0, share * 0.85)
		var tone := [Color("a8703f"), Color("bb8a4a"), Color("8f5b3a"), Color("c7a052"), Color("a9552f")][i % 5] as Color
		var out := Vector3(0.5 * cos(i * 2.4), 1.0, 0.5 * sin(i * 2.4)).normalized()
		var way := Vector3.RIGHT.rotated(Vector3.UP, i * 1.7)
		m.petal(at, (way - out * way.dot(out)).normalized(), (out + Vector3(0.3 * sin(i * 3.0), 0.5, 0.3 * cos(i * 5.0))).normalized(), 0.16 + 0.02 * (i % 3), 0.105, [0.1, 0.6, 1.0, 0.8, 0.45, 0.04], tone, 0.4 * sin(i * 2.0), {"sway": 0.02, "flop": 0.0, "healthy": 0.0})


static func _branch_pile(m: FindMesh) -> void:
	for branch: Array in [[Vector3(-0.55, 0.06, 0.12), Vector3(0.5, 0.08, 0.16), 0.055], [Vector3(-0.5, 0.06, -0.12), Vector3(0.56, 0.06, -0.1), 0.06], [Vector3(-0.42, 0.14, 0.02), Vector3(0.6, 0.18, 0.0), 0.05], [Vector3(-0.5, 0.22, -0.16), Vector3(0.4, 0.2, 0.18), 0.042], [Vector3(-0.32, 0.25, 0.2), Vector3(0.48, 0.27, -0.16), 0.036]]:
		_billet(m, branch[0], branch[1], branch[2], 0.35, Color("80695a"), 0.1)
		for i in 2:
			var foot: Vector3 = (branch[0] as Vector3).lerp(branch[1], 0.35 + 0.35 * i)
			var way := Vector3(0.6, 0.75, 0.5 if i else -0.6).normalized()
			m.limb([foot, foot + way * 0.12, foot + way * 0.2 + Vector3(0.05, 0.02, 0.0)], [0.02, 0.013, 0.005], Color("80695a"), Color("94806c"), 1.0, Vector3.UP, 7, 10)
	for i in 5:
		_frond(m, [Vector3(0.3 + 0.03 * i, 0.16, 0.02 * i), Vector3(0.42 + 0.03 * i, 0.27, -0.1 + 0.07 * i), Vector3(0.62, 0.22 + 0.02 * i, -0.2 + 0.11 * i)], 0.04, Color("62854f"), 18, 0.28)


static func _hemlock_cones(m: FindMesh) -> void:
	_forest_floor(m, Vector2(0.42, 0.34), 0.75)
	for i in 3:
		_frond(m, [Vector3(-0.34 + 0.1 * i, 0.07, -0.16 + 0.05 * i), Vector3(-0.1 + 0.08 * i, 0.12, -0.14 + 0.09 * i), Vector3(0.16 + 0.09 * i, 0.075, -0.1 + 0.16 * i)], 0.042, Color("62854f"), 26, 0.28)
	for cone: Array in [[Vector3(-0.2, 0.1, 0.11), 0.4], [Vector3(0.0, 0.1, 0.18), 1.9], [Vector3(0.18, 0.105, 0.04), 3.0], [Vector3(-0.05, 0.11, -0.01), 5.0], [Vector3(0.2, 0.095, 0.19), 4.1]]:
		var along := Vector3(cos(cone[1]), 0.16, sin(cone[1])).normalized()
		var turn := _facing(along)
		var at: Vector3 = cone[0]
		m.lump(at, Vector3(0.045, 0.09, 0.045), Color("6f4f38"), Color("7a573c"), 0.0, turn, 10)
		for i in 30:
			var share := i / 29.0
			var out := turn * Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
			var foot := at + along * lerpf(-0.085, 0.075, share) + out * 0.036 * sin(PI * (0.2 + 0.7 * share))
			m.petal(foot, (out + along * 0.75).normalized(), (out - along * 0.4).normalized(), 0.056 * (1.0 - 0.35 * share), 0.05, [0.6, 1.0, 0.9, 0.35], Color("94704c"), -0.35, {"sway": 0.0, "flop": 0.0, "healthy": 0.0, "tip": Color("b08a5e")})


## Half a trunk with its flat side up, one unit long.
static func _log_bridge(m: FindMesh) -> void:
	m.surface(40, 40, func(along: float, around: float) -> Vector3:
			var turn := TAU * around
			var z := along - 0.5
			var wide := 0.92 + 0.03 * sin(along * 17.0)
			var up := sin(turn)
			return Vector3(cos(turn) * wide * (1.0 + 0.02 * sin(along * 31.0 + turn * 3.0)), (-0.02 if up > 0.0 else 0.62 * up) + 0.015 * sin(along * 23.0), z),
		func(along: float, around: float) -> Color:
			var turn := TAU * around
			if sin(turn) > 0.0:
				var across := cos(turn)
				return WOOD.darkened(0.16 + 0.09 * sin(across * 24.0 + 1.5 * sin(along * 9.0)) + 0.06 * sin(across * 53.0)).lerp(MOSS, 0.8 * smoothstep(0.72, 0.92, absf(across) + 0.1 * sin(along * 29.0)))
			return BARK.darkened(0.14 * (0.5 + 0.5 * sin(turn * 17.0 + along * 5.0))).lerp(MOSS, 0.6 * smoothstep(0.4, 0.9, sin(along * 21.0 + turn * 4.0))))
