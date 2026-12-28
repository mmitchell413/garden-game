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
		"trillium":
			_trillium(m)
		"fiddleheads":
			_fiddleheads(m)
		"maidenhair":
			_maidenhair(m)
		"hair_ice":
			_hair_ice(m)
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


## A leg with a bent heel, and four toes that grip.
static func _bird_leg(m: FindMesh, hip: Vector3, foot: Vector3, turn: Basis, color: Color, thick: float) -> void:
	m.limb([hip, hip.lerp(foot, 0.45) - turn.x * thick * 2.2, foot], [thick * 1.7, thick, thick * 0.8], color, color, 1.0, Vector3.BACK, 8, 12)
	var ahead := Vector3(turn.x.x, 0.0, turn.x.z).normalized()
	for toe in 4:
		var way := ahead.rotated(Vector3.UP, [0.55, 0.0, -0.55, PI][toe])
		m.limb([foot, foot + way * thick * 3.0 - Vector3.UP * thick * 0.2, foot + way * thick * 5.0 - Vector3.UP * thick * 1.0], [thick * 0.75, thick * 0.6, thick * 0.3], color, color.darkened(0.25), 1.0, Vector3.UP, 6, 8)


## A ribbed fin that is thickest at its root.
static func _fin(m: FindMesh, at: Vector3, out: Vector3, face: Vector3, long: float, wide: float, color: Color) -> void:
	var side := out.cross(face).normalized()
	m.surface(12, 22, func(along: float, around: float) -> Vector3:
			var angle := TAU * around
			var half := wide * 0.5 * lerpf(0.75, 1.0, along) * sqrt(maxf(0.0, 1.0 - pow(maxf(along - 0.72, 0.0) / 0.28, 2.0)))
			return at + out * long * (along - 0.12) + side * cos(angle) * half + face * sin(angle) * lerpf(0.011, 0.0035, along),
		func(along: float, around: float) -> Color: return color.lightened(0.1 * along).darkened(0.16 * smoothstep(0.2, 0.9, sin(cos(TAU * around) * 17.0))))


static func _stone(m: FindMesh, at: Vector3, size: Vector3, color: Color) -> void:
	m.lump(at, size, color.darkened(0.2), color.lerp(MOSS, 0.18), 0.16, Basis(Vector3.UP, at.x * 9.0), 18)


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
	m.ground(Vector2(0.5, 0.42), func(x: float, z: float) -> float: return 0.05 + 0.24 * smoothstep(1.0, 0.0, Vector2(x / 0.5, z / 0.42).length()), func(x: float, z: float) -> Color: return Color("6e4a32").darkened(0.1 * sin(x * 25.0 + z * 19.0)), 14, 40)
	for i in 210:
		var share := sqrt((i + 0.5) / 210.0) * 1.14
		var at := Vector3(cos(i * 2.4) * 0.5, 0, sin(i * 2.4) * 0.42) * share * 0.85
		at.y = 0.055 + 0.24 * smoothstep(1.0, 0.0, share * 0.85)
		var tone := [Color("a8703f"), Color("bb8a4a"), Color("8f5b3a"), Color("c7a052"), Color("a9552f")][i % 5] as Color
		var out := Vector3(0.5 * cos(i * 2.4), 1.0, 0.5 * sin(i * 2.4)).normalized()
		var way := Vector3.RIGHT.rotated(Vector3.UP, i * 1.7)
		m.petal(at, (way - out * way.dot(out)).normalized(), (out + Vector3(0.3 * sin(i * 3.0), 0.5, 0.3 * cos(i * 5.0))).normalized(), 0.16 + 0.02 * (i % 3), 0.105, [0.1, 0.6, 1.0, 0.86, 0.5, 0.04], tone, 0.4 * sin(i * 2.0), {"cup": 0.3, "tip": tone.lightened(0.14), "sway": 0.02, "flop": 0.0, "healthy": 0.0})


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
	m.surface(40, 112, func(along: float, around: float) -> Vector3:
			var turn := TAU * around
			var z := along - 0.5
			var wide := 0.92 + 0.03 * sin(along * 17.0)
			var up := sin(turn)
			return Vector3(cos(turn) * wide * (1.0 + 0.02 * sin(along * 31.0 + turn * 3.0)), (-0.02 + 0.007 * sin(cos(turn) * 27.0) if up > 0.0 else 0.62 * up) + 0.004 * sin(along * TAU * 3.0), z),
		func(along: float, around: float) -> Color:
			var turn := TAU * around
			if sin(turn) > 0.0:
				var across := cos(turn)
				return WOOD.darkened(0.16 + 0.09 * sin(across * 24.0 + 1.5 * sin(along * 9.0)) + 0.06 * sin(across * 53.0)).lerp(MOSS, 0.8 * smoothstep(0.72, 0.92, absf(across) + 0.1 * sin(along * 29.0)))
			return BARK.darkened(0.22 * (0.5 + 0.5 * sin(turn * 17.0 + 1.4 * sin(along * TAU * 2.0))) + 0.08 * sin(along * 40.0 + turn * 9.0)).lerp(MOSS, 0.6 * smoothstep(0.4, 0.9, sin(along * 21.0 + turn * 4.0))))
	# Both cut ends show the rings of the trunk.
	for end: float in [-1.0, 1.0]:
		m.surface(14, 48, func(out: float, around: float) -> Vector3:
				var turn := PI + PI * (around if end > 0.0 else 1.0 - around)
				return Vector3(cos(turn) * 0.93 * out, 0.62 * sin(turn) * out - 0.012, end * (0.5 + 0.012 * (1.0 - out))),
			func(out: float, around: float) -> Color:
				var ring := 0.5 + 0.5 * sin(out * 40.0 + 1.2 * sin(around * 7.0))
				return Color("c99d6b").darkened(0.05 + 0.16 * ring * ring).lerp(BARK, smoothstep(0.9, 0.97, out)), false)
