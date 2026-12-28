extends "res://src/world/find_model.gd"
## What lives on the reef, among the mangroves and in the vanilla grove of Lagoon Isle, and the
## corals, seedlings and vines that are tended there.

const MOSSY := preload("res://src/world/grounds/mossy_models.gd")
const ALPINE := preload("res://src/world/grounds/alpine_models.gd")
const REEF_STONE := Color("b3a08c")
const PINK_CRUST := Color("b57f86")
const PALE_SAND := Color("d9c8a4")
const MUD := Color("7a6a50")
const ROOT := Color("8d7462")
const BAMBOO := Color("b9a062")
const STAGHORN := Color("b98a4c")
const ELKHORN := Color("a9764a")
const CORAL_TIP := Color("ead9b4")
const POST_WOOD := Color("7a5238")
const POD := Color("8aa352")
const RIPE_POD := Color("b99a45")


## Builds one model, or answers that it knows none by that name.
static func add(id: String, root: Node3D, m: FindMesh) -> bool:
	match id:
		"sea_sparkle":
			_sea_sparkle(root, m)
		"coral_frame_empty":
			_coral_frame(m, 0.0)
		"coral_frame_young":
			_coral_frame(m, 0.5)
		"coral_frame_ripe":
			_coral_frame(m, 1.0)
		"coral_bare":
			_coral_seat(m)
		"coral_young":
			_coral_seat(m)
			_staghorn(m, Vector3(0.0, 0.09, 0.0), 0.19, 5, 1, 3)
		"staghorn_coral":
			_coral_seat(m)
			_staghorn(m, Vector3(0.0, 0.08, 0.0), 0.33, 7, 2, 5)
		"elkhorn_coral":
			_coral_seat(m)
			_elkhorn(m)
		"brain_coral":
			_brain_coral(m)
		"sea_fan":
			_sea_fan(m)
		"tube_sponge":
			_tube_sponge(m)
		"drift_line":
			_drift_line(m)
		"mangrove_seedling":
			_seedling(m)
		"mangrove_sapling":
			_young_mangrove(m, 0.62, 3)
		"mangrove_young":
			_young_mangrove(m, 1.3, 6)
		"mangrove_trunk":
			_mangrove_trunk(m)
		"reef_fish":
			_reef_fish(m)
		"vanilla_leaves":
			_vanilla(m, "")
		"vanilla_in_flower":
			_vanilla(m, "flower")
		"vanilla_green":
			_vanilla(m, "green")
		"vanilla_ripe":
			_vanilla(m, "ripe")
		_:
			return false
	return true


# --- Shared ---------------------------------------------------------------------------------------

## A thin sheet with two sides and a closed edge. "at" takes a share along and a share across.
static func _plate(m: FindMesh, rows: int, columns: int, at: Callable, thick: float, shade: Callable) -> void:
	var across := func(around: float) -> float: return 0.5 - 0.5 * cos(TAU * around)
	m.surface(rows, columns, func(along: float, around: float) -> Vector3:
			var v: float = across.call(around)
			var spot: Vector3 = at.call(along, v)
			var ahead: Vector3 = at.call(minf(along + 0.02, 1.0), v) - at.call(maxf(along - 0.02, 0.0), v)
			var side: Vector3 = at.call(along, minf(v + 0.03, 1.0)) - at.call(along, maxf(v - 0.03, 0.0))
			var out := side.cross(ahead)
			return spot + (out.normalized() if out.length() > 0.000001 else Vector3.UP) * sin(TAU * around) * thick,
		func(along: float, around: float) -> Color: return shade.call(along, across.call(around), around < 0.5))


static func _sand(m: FindMesh, size: Vector2) -> void:
	m.ground(size, func(x: float, z: float) -> float: return 0.035 + 0.009 * sin(x * 13.0 + 1.5 * sin(z * 5.0)),
		func(x: float, z: float) -> Color: return PALE_SAND.darkened(0.09 * smoothstep(-0.2, 0.9, sin(x * 13.0 + 1.5 * sin(z * 5.0) + 1.6)) + 0.03 * sin(x * 37.0) * sin(z * 41.0)), 16, 44)


## A worn piece of old reef, with crusts of pink on its shoulders.
static func _reef_rock(m: FindMesh, at: Vector3, size: Vector3, crust := 0.7, color := REEF_STONE) -> void:
	var seeded := at.x * 19.0 + at.z * 27.0 + size.x * 13.0
	var way := func(down: float, around: float) -> Vector3: return Vector3(sin(PI * down) * cos(TAU * around), cos(PI * down), sin(PI * down) * sin(TAU * around))
	m.surface(28, 40, func(down: float, around: float) -> Vector3:
			var out: Vector3 = way.call(down, around)
			var blocky := pow(pow(absf(out.x), 2.8) + pow(absf(out.y), 2.8) + pow(absf(out.z), 2.8), -1.0 / 2.8)
			var pits := 0.05 * smoothstep(0.35, 0.9, sin(out.x * 9.0 + seeded) * sin(out.z * 10.0 - seeded))
			return at + out * lerpf(1.0, blocky, 0.5) * size * (1.0 + 0.15 * FindMesh._wander(out * 1.4, seeded) - pits),
		func(down: float, around: float) -> Color:
			var out: Vector3 = way.call(down, around)
			var spots := sin(out.x * 5.0 + seeded) * sin(out.z * 6.0 + out.y * 4.0 - seeded)
			return color.darkened(0.18 * smoothstep(0.2, -0.8, out.y) + 0.12 * smoothstep(0.35, 0.9, sin(out.x * 9.0 + seeded) * sin(out.z * 10.0 - seeded))).lerp(PINK_CRUST, crust * smoothstep(0.25, 0.6, spots) * smoothstep(-0.4, 0.2, out.y)))


## One arched root from "from" down to "to".
static func _prop_root(m: FindMesh, from: Vector3, to: Vector3, thick: float) -> void:
	var out := Vector3(to.x - from.x, 0.0, to.z - from.z)
	m.skin([from, from + out * 0.45 + Vector3.UP * (from.y - to.y) * 0.02, from + out * 0.85 - Vector3.UP * (from.y - to.y) * 0.4, to], [thick, thick * 0.92, thick * 0.85, thick * 0.8], func(along: float, around: float) -> Color:
			return ROOT.darkened(0.1 * sin(along * 47.0 + 2.0 * sin(around * TAU * 2.0))).lerp(Color("5e6b4c"), 0.55 * smoothstep(0.62, 0.8, along)), 1.0, Vector3.UP, 12, 26)


## A root that has let itself down from a branch and come up again: both ends stand in the mud.
static func _arch(m: FindMesh, from: Vector3, to: Vector3, high: float, thick: float) -> void:
	var line := _arch_line(from, to, high)
	m.skin(line, [thick * 1.2, thick * 1.02, thick * 0.9, thick * 0.78, thick * 0.7, thick * 0.66], func(along: float, around: float) -> Color:
			return ROOT.darkened(0.1 * sin(along * 47.0 + 2.0 * sin(around * TAU * 2.0))).lerp(Color("5e6b4c"), 0.55 * smoothstep(0.24, 0.12, minf(along, 1.0 - along))), 1.0, (to - from).cross(Vector3.UP).normalized(), 14, 46)
	# A side root parts from it on the way down.
	var fork := FindMesh._bend(line, 0.6)
	var aside := (to - from).cross(Vector3.UP).normalized() * (0.1 if sin(from.x * 41.0) > 0.0 else -0.1)
	var foot := Vector3(lerpf(fork.x, to.x, 0.5), to.y, lerpf(fork.z, to.z, 0.5)) + aside
	m.skin([fork, fork.lerp(foot, 0.4) + aside * 0.45 + Vector3.UP * high * 0.12, foot], [thick * 0.6, thick * 0.5, thick * 0.4], func(along: float, _around: float) -> Color:
			return ROOT.darkened(0.1 * sin(along * 31.0)).lerp(Color("5e6b4c"), 0.55 * smoothstep(0.7, 0.85, along)), 1.0, Vector3.BACK, 10, 20)


## The way such a root takes. It climbs steeply, sinks slowly, and is never quite even.
static func _arch_line(from: Vector3, to: Vector3, high: float) -> Array:
	var aside := (to - from).cross(Vector3.UP).normalized()
	var line := []
	for i in 9:
		var share := i / 8.0
		var bump := sin(PI * share)
		line.append(from.lerp(to, share * share * 0.4 + share * 0.6) + Vector3.UP * high * (pow(sin(PI * pow(share, 0.86)), 0.7) + 0.045 * bump * sin(share * 15.0 + from.x * 9.0)) + aside * high * 0.07 * bump * sin(share * 8.0 + from.z * 30.0))
	return line


# --- The reef -------------------------------------------------------------------------------------

## One of the small blue fish that hang about a grown coral. It looks along its own X.
static func _reef_fish(m: FindMesh) -> void:
	var blue := Color("4a78b0")
	m.skin([Vector3(-0.085, 0, 0), Vector3(-0.03, 0.002, 0), Vector3(0.035, 0.002, 0), Vector3(0.085, -0.002, 0)], [0.006, 0.012, 0.0175, 0.0205, 0.0205, 0.0165, 0.0105, 0.0035], func(along: float, around: float) -> Color: return blue.lerp(Color("8fa9b5"), 0.6 * smoothstep(0.0, 0.8, sin(TAU * around))).darkened(0.25 * smoothstep(0.3, 0.8, -sin(TAU * around)) + 0.1 * smoothstep(0.3, 0.9, sin(along * 62.0 + 3.0 * absf(cos(TAU * around * 5.0)))) * smoothstep(0.75, 0.68, along) + 0.28 * smoothstep(0.018, 0.0, absf(along - 0.76 + 0.05 * sin(TAU * around) * sin(TAU * around)))), 2.0, Vector3.UP, 20, 26)
	# A thin forked tail.
	_plate(m, 12, 20, func(along: float, across: float) -> Vector3:
			var v := across * 2.0 - 1.0
			return Vector3(-0.075 - (0.022 + 0.045 * pow(absf(v), 1.5)) * along, v * lerpf(0.009, 0.046, along), 0.0), 0.0022,
		func(along: float, across: float, _top: bool) -> Color: return blue.darkened(0.12 * along + 0.13 * smoothstep(0.2, 0.9, sin(across * 44.0))))
	# One long low fin along the back, and a shorter one below.
	for edge: Array in [[0.045, -0.062, 1.0, 0.021], [-0.005, -0.062, -1.0, 0.017]]:
		_plate(m, 14, 10, func(along: float, across: float) -> Vector3:
				var x := lerpf(edge[0], edge[1], along)
				var foot := 0.038 * sqrt(maxf(1.0 - pow(absf(x - 0.012) / 0.095, 2.0), 0.0))
				return Vector3(x - 0.012 * across, edge[2] * (foot - 0.007 + (float(edge[3]) * (0.55 + 0.45 * along) * smoothstep(0.0, 0.12, along) + 0.004) * across), 0.0), 0.0022,
			func(along: float, across: float, _top: bool) -> Color: return blue.darkened(0.2 - 0.1 * across + 0.13 * smoothstep(0.2, 0.9, sin(along * 48.0 - across * 2.0))))
	for side: float in [-1.0, 1.0]:
		m.lump(Vector3(0.06, 0.008, side * 0.0128), Vector3(0.0075, 0.0075, 0.0036), Color("d9c98a"), Color("d9c98a"), 0.0, Basis.IDENTITY, 12)
		m.lump(Vector3(0.0604, 0.008, side * 0.0142), Vector3(0.0052, 0.0052, 0.0034), INK, INK, 0.0, Basis.IDENTITY, 12)
		m.lump(Vector3(0.0622, 0.0103, side * 0.0169), Vector3(0.0014, 0.0014, 0.0009), Color.WHITE, Color.WHITE, 0.0, Basis.IDENTITY, 6)
		# A small fin on its side.
		_plate(m, 8, 8, func(along: float, across: float) -> Vector3:
				return Vector3(0.034 - 0.03 * along, -0.004 + 0.018 * (across - 0.5) * (0.4 + along), side * (0.0195 + 0.009 * along)), 0.0016,
			func(_along: float, across: float, _top: bool) -> Color: return blue.lightened(0.12 + 0.1 * sin(across * 26.0)))


# --- Corals ---------------------------------------------------------------------------------------

## The flat stone that a coral is set on.
static func _coral_seat(m: FindMesh) -> void:
	_sand(m, Vector2(0.42, 0.36))
	_reef_rock(m, Vector3(0.0, 0.035, 0.0), Vector3(0.29, 0.07, 0.23), 0.0, Color("a2917e"))
	_reef_rock(m, Vector3(-0.27, 0.03, 0.12), Vector3(0.08, 0.045, 0.07), 0.3)


## Branches that fork and fork again, each with a pale growing tip.
static func _staghorn(m: FindMesh, at: Vector3, size: float, count: int, forks: int, seeded: int) -> void:
	for i in count:
		var angle := i * 2.4 + seeded
		var lean := 0.15 + 1.05 * sqrt((i + 0.5) / count)
		var way := Vector3(cos(angle) * lean, 1.0, sin(angle) * lean).normalized()
		_fork(m, at + Vector3(cos(angle), 0.0, sin(angle)) * size * 0.22 * lean, way, size * (0.85 + 0.2 * sin(i * 3.1)), size * 0.082, forks, i + seeded)


static func _fork(m: FindMesh, foot: Vector3, way: Vector3, long: float, thick: float, forks: int, seeded: int) -> void:
	var side := way.cross(Vector3(sin(seeded * 2.1), 0.2, cos(seeded * 2.1))).normalized()
	var bend := foot + way * long * 0.5 + side * long * 0.06
	var tip := foot + (way + Vector3.UP * 0.22).normalized() * long
	var line := [foot - way * thick, bend, tip]
	m.skin(line, [thick, thick * 0.88, thick * 0.7, thick * 0.32], func(along: float, around: float) -> Color:
			var cups := smoothstep(0.35, 0.9, sin(along * long * 330.0 + PI * floorf(around * 8.0)) * cos(around * TAU * 4.0))
			return STAGHORN.darkened(0.12 * cups).lerp(CORAL_TIP, smoothstep(0.86, 0.98, along)), 1.0, Vector3.UP, 12, 26)
	if forks > 0:
		for i in 2 + seeded % 2:
			var out := side.rotated(way, TAU * i / 2.6 + seeded)
			_fork(m, FindMesh._bend(line, 0.36 + 0.15 * i), (way * 0.75 + out * 0.8 + Vector3.UP * 0.2).normalized(), long * 0.6, thick * 0.84, forks - 1, seeded * 3 + i)


## Broad blades like the antlers of an elk, that lie almost level under the surface.
static func _elkhorn(m: FindMesh) -> void:
	var cups := func(along: float, around: float) -> float: return 0.12 * smoothstep(0.4, 0.9, sin(along * 40.0) * sin(around * TAU * 7.0))
	m.limb([Vector3(0.0, 0.03, 0.0), Vector3(0.0, 0.11, 0.0), Vector3(0.01, 0.17, 0.0)], [0.1, 0.066, 0.06], ELKHORN, ELKHORN.lightened(0.05), 1.0, Vector3.BACK, 18, 16)
	for i in 6:
		var angle := TAU * i / 6.0 + 0.25 * sin(i * 2.0)
		var out := Vector3(cos(angle), 0.0, sin(angle))
		var high := 0.05 * (i % 2)
		var foot := Vector3(0.0, 0.12 + high, 0.0)
		var palm := foot + out * 0.19 + Vector3.UP * (0.085 + high * 0.6)
		m.skin([foot, foot + out * 0.09 + Vector3.UP * 0.055, palm, palm + out * 0.03 + Vector3.UP * 0.006], [0.036, 0.042, 0.056, 0.07, 0.05], func(along: float, around: float) -> Color: return ELKHORN.lightened(0.04).darkened(cups.call(along, around)), 0.42, Vector3.UP, 22, 24)
		# The palm parts into blunt lobes, each with a pale growing edge.
		for j in 3:
			var way := out.rotated(Vector3.UP, (j - 1) * 0.68 + 0.1 * sin(i * 3.0 + j))
			var long := 0.15 + 0.025 * sin(i * 2.7 + j * 1.9)
			var start := palm - out * 0.025
			m.skin([start, start + way * long * 0.55 + Vector3.UP * 0.02, start + way * long + Vector3.UP * (0.045 + 0.01 * j)], [0.036, 0.042, 0.053, 0.054, 0.034, 0.012], func(along: float, around: float) -> Color:
					return ELKHORN.lightened(0.04).darkened(cups.call(along, around)).lerp(CORAL_TIP, 0.9 * smoothstep(0.84, 0.97, along)), 0.3, Vector3.UP, 24, 28)


static func _brain_coral(m: FindMesh) -> void:
	_sand(m, Vector2(0.58, 0.46))
	var ridge := Color("b3a06a")
	var groove := Color("8a7a50")
	for dome: Array in [[Vector3(-0.03, 0.05, 0.0), Vector3(0.29, 0.21, 0.26), 0.0], [Vector3(0.24, 0.03, 0.17), Vector3(0.12, 0.1, 0.11), 2.0]]:
		var way := func(down: float, around: float) -> Vector3: return Vector3(sin(PI * down) * cos(TAU * around), cos(PI * down), sin(PI * down) * sin(TAU * around))
		# Winding ridges, from the crossing of a few slow waves.
		var maze := func(out: Vector3) -> float:
			var p: Vector3 = out * (19.0 if dome[2] == 0.0 else 9.0) + Vector3.ONE * float(dome[2])
			return sin(p.x * 1.5 + 2.4 * sin(p.z * 0.55 + p.y * 0.3) + 1.8 * sin(p.y * 0.6 - p.x * 0.35) + 0.9 * cos(p.z * 0.8))
		m.surface(80, 140, func(down: float, around: float) -> Vector3:
				var out: Vector3 = way.call(down, around)
				return dome[0] + out * dome[1] * (1.0 + 0.026 * smoothstep(-0.6, 0.4, maze.call(out)) + 0.04 * FindMesh._wander(out, 3.0)),
			func(down: float, around: float) -> Color:
				var out: Vector3 = way.call(down, around)
				return groove.lerp(ridge, smoothstep(-0.45, 0.35, maze.call(out))).darkened(0.12 * smoothstep(0.35, 0.0, out.y)))


## A flat fan of fine branches that stands across the current.
static func _sea_fan(m: FindMesh) -> void:
	_sand(m, Vector2(0.34, 0.26))
	_reef_rock(m, Vector3(0.0, 0.03, 0.0), Vector3(0.16, 0.07, 0.12))
	var hue := Color("8f6389")
	var foot := Vector3(0.0, 0.14, 0.0)
	m.limb([Vector3(0.0, 0.06, 0.0), foot, foot + Vector3.UP * 0.05], [0.026, 0.017, 0.012], hue.darkened(0.15), hue, 0.8, Vector3.BACK, 10, 12)
	# Ribs run from the stalk to a round rim, and a net of twigs joins each to the next.
	var ribs: Array = []
	var count := 21
	for i in count:
		var angle := lerpf(-1.5, 1.5, i / (count - 1.0))
		var long := 0.21 * cos(angle) + sqrt(0.0484 - 0.0441 * pow(sin(angle), 2.0)) + 0.012 * sin(i * 2.7)
		var way := Vector3(sin(angle), cos(angle), 0.0)
		var side := Vector3(way.y, -way.x, 0.0)
		var line := []
		for k in 6:
			line.append(foot + way * long * k / 5.0 + side * 0.007 * sin(k * 2.1 + i) * minf(k, 1) + Vector3.BACK * 0.016 * sin(k * 0.8 + i * 0.35))
		m.limb(line, [0.0115 if i % 4 == 2 else 0.0055, 0.0065, 0.0058, 0.0046, 0.0032], hue.darkened(0.12), hue.lightened(0.12), 0.75, Vector3.BACK, 7, 18)
		ribs.append(line)
	for i in count - 1:
		for k in 10:
			var share := 0.24 + 0.077 * k + 0.015 * sin(i * 3.1 + k)
			var up := 0.05 if (i + k) % 2 else -0.03
			var from := FindMesh._bend(ribs[i], share)
			var to := FindMesh._bend(ribs[i + 1], minf(share + up, 0.99))
			m.limb([from, from.lerp(to, 0.5) + (from - foot).normalized() * 0.007, to], [0.0038, 0.0034], hue, hue.lightened(0.12), 0.75, Vector3.BACK, 5, 5)


static func _tube_sponge(m: FindMesh) -> void:
	_sand(m, Vector2(0.36, 0.32))
	var hue := Color("c4a34c")
	# All tubes grow out of one lumpy foot.
	m.lump(Vector3(0.0, 0.035, 0.03), Vector3(0.17, 0.065, 0.135), hue.darkened(0.16), hue.darkened(0.06), 0.16, Basis.IDENTITY, 26)
	for i in 6:
		var tall: float = [0.46, 0.33, 0.39, 0.2, 0.27, 0.15][i]
		var at: Vector3 = [Vector3(0, 0.03, -0.02), Vector3(-0.085, 0.03, 0.01), Vector3(0.085, 0.03, 0.0), Vector3(-0.045, 0.03, 0.095), Vector3(0.06, 0.03, 0.09), Vector3(-0.125, 0.02, 0.07)][i]
		var lean := _facing((Vector3.UP + Vector3(at.x, 0, at.z) * 2.4).normalized())
		var wide := 0.036 + 0.005 * (i % 3)
		var profile := []
		var colors := []
		for k in 13:
			var share := k / 12.0
			profile.append(Vector2(wide * (1.25 - 0.3 * smoothstep(0.0, 0.3, share) + 0.22 * smoothstep(0.45, 0.95, share) + 0.05 * sin(share * 9.0 + i * 2.0)), tall * share))
			colors.append(hue.darkened(0.14 * (1.0 - share)).lightened(0.08 * share))
		# A thick soft lip that rolls inward.
		for k in 4:
			var turn := PI * (k + 1) / 5.0
			profile.append(Vector2(wide * (0.96 + 0.21 * cos(turn)), tall + wide * 0.2 * sin(turn)))
			colors.append(hue.lightened(0.18 - 0.04 * k))
		profile.append_array([Vector2(wide * 0.72, tall * 0.96), Vector2(wide * 0.66, tall * 0.8), Vector2(0.002, tall * 0.6)])
		colors.append_array([hue.darkened(0.2), Color("7a5f38"), Color("5d4830")])
		m.turned(at, lean, profile, colors, func(along: float, around: float) -> Vector2: return Vector2(1.0 + 0.045 * sin(TAU * around * 3.0 + along * 7.0 + i), 0.006 * sin(TAU * around * 2.0 + i)), 30)


## Two bamboo trestles with a pole across them. "grown" is 0 for an empty frame.
static func _coral_frame(m: FindMesh, grown: float) -> void:
	_sand(m, Vector2(0.62, 0.34))
	var pole := func(from: Vector3, to: Vector3, thick: float) -> void:
		m.skin([from, from.lerp(to, 0.5), to], [thick, thick * 0.97, thick * 0.93], func(along: float, _around: float) -> Color:
				var joint := absf(fposmod(along * 4.0 + 0.2, 1.0) - 0.5)
				return BAMBOO.darkened(0.3 * smoothstep(0.05, 0.02, joint)).lightened(0.08 * smoothstep(0.05, 0.1, joint) * smoothstep(0.16, 0.1, joint)), 1.0, Vector3.BACK, 14, 40)
	for side: float in [-1.0, 1.0]:
		for lean: float in [-1.0, 1.0]:
			pole.call(Vector3(side * 0.42, -0.02, lean * 0.16), Vector3(side * 0.4, 0.38, -lean * 0.03), 0.02)
		m.limb([Vector3(side * 0.41, 0.3, -0.03), Vector3(side * 0.435, 0.335, 0.0), Vector3(side * 0.41, 0.365, 0.03), Vector3(side * 0.38, 0.335, 0.0), Vector3(side * 0.41, 0.3, -0.03)], [0.009, 0.009], Color("c9b48a"), Color("c9b48a"), 1.0, Vector3.UP, 7, 26)
	pole.call(Vector3(-0.5, 0.335, 0.0), Vector3(0.5, 0.34, 0.0), 0.021)
	for i in 4:
		var x := -0.27 + 0.18 * i
		var low := (0.27 if grown <= 0.7 else 0.235) - 0.012 * (i % 2)
		m.limb([Vector3(x, 0.362, 0.0), Vector3(x + 0.004, 0.31, 0.022), Vector3(x, low, 0.004)], [0.004, 0.004], Color("c9b48a"), Color("c9b48a"), 1.0, Vector3.BACK, 6, 10)
		if grown <= 0.0:
			m.limb([Vector3(x, low + 0.004, 0.004), Vector3(x + 0.016, low - 0.014, 0.008), Vector3(x, low - 0.03, 0.004), Vector3(x - 0.016, low - 0.014, 0.0), Vector3(x, low + 0.004, 0.004)], [0.0038, 0.0038], Color("c9b48a"), Color("c9b48a"), 1.0, Vector3.BACK, 6, 18)
			continue
		# Each piece hangs by its middle and grows both ways.
		var size := 0.105 if grown <= 0.7 else 0.1
		for way: Vector3 in ([Vector3(0.35, 0.55, 0.2), Vector3(-0.5, 0.2, -0.25), Vector3(0.15, -0.7, 0.35)] if grown <= 0.7 else [Vector3(0.5, -0.12, 0.3), Vector3(-0.5, -0.35, -0.3), Vector3(0.1, -0.9, 0.25)]):
			_fork(m, Vector3(x, low - 0.02, 0.004), way.rotated(Vector3.UP, i * 1.3).normalized(), size, 0.0165 - 0.004 * grown, 1 if grown > 0.7 else 0, i * 2 + 1)


## What the waves leave on the sand cay.
static func _drift_line(m: FindMesh) -> void:
	_sand(m, Vector2(0.56, 0.42))
	var wood := Color("a3907a")
	var grain := func(along: float, around: float) -> Color:
		var crack := smoothstep(0.9, 0.99, sin(around * TAU * 3.0 + 1.5 * sin(along * 9.0))) * smoothstep(0.1, 0.25, along) * smoothstep(0.9, 0.7, along)
		return wood.darkened(0.16 * smoothstep(0.2, 0.9, sin(around * TAU * 6.0 + along * 7.0)) + 0.35 * crack)
	# A bent bough with a knot, broken off at one end and worn thin at the other.
	m.skin([Vector3(-0.34, 0.075, 0.02), Vector3(-0.2, 0.085, -0.02), Vector3(-0.05, 0.1, -0.075), Vector3(0.08, 0.085, -0.05), Vector3(0.2, 0.08, -0.09), Vector3(0.34, 0.06, -0.17)], [0.026, 0.05, 0.046, 0.054, 0.043, 0.047, 0.036, 0.026, 0.014], grain, 0.9, Vector3.UP, 26, 60)
	m.lump(Vector3(-0.045, 0.135, -0.055), Vector3(0.033, 0.022, 0.03), wood.darkened(0.14), wood.darkened(0.3), 0.1, Basis.IDENTITY, 14)
	# It broke off at a slant, and a few wide splinters stand out.
	for splinter: Array in [[0.03, -0.012, 0.075], [0.012, 0.022, 0.05], [-0.014, -0.02, 0.035], [-0.018, 0.016, 0.022]]:
		var root := Vector3(-0.31, 0.077 + splinter[0], 0.014 + splinter[1])
		m.limb([root, root + Vector3(-0.5 * splinter[2] - 0.012, 0.003, 0.004), root + Vector3(-splinter[2] - 0.02, 0.002, 0.012)], [0.02, 0.0165, 0.005], wood, wood.lightened(0.1), 0.55, Vector3.UP, 10, 12)
	m.limb([Vector3(0.06, 0.09, -0.05), Vector3(0.12, 0.16, -0.02), Vector3(0.13, 0.21, 0.02), Vector3(0.17, 0.245, 0.02)], [0.027, 0.021, 0.018, 0.012], wood, wood.lightened(0.1), 1.0, Vector3.BACK, 12, 18)
	# Sea glass, dull as sugar.
	for i in 7:
		var at := Vector3(-0.24 + 0.078 * i, 0.045, 0.16 + 0.045 * sin(i * 2.3))
		var hue: Color = [Color("93b09c"), Color("a0b5b4"), Color("b39d74")][i % 3]
		m.lump(at, Vector3(0.033, 0.0105, 0.025), hue, hue.lightened(0.1), 0.2, Basis(Vector3.UP, i * 1.1), 14)
	for i in 4:
		_strap(m, Vector3(-0.27 + 0.14 * i, 0.03, -0.2 + 0.02 * (i % 2)), Vector3(-0.19 + 0.14 * i, 0.05, -0.12 + 0.03 * (i % 2)), 0.03)


# --- Among the mangroves --------------------------------------------------------------------------

## A dark patch of water in which somebody has just drawn a line.
static func _sea_sparkle(root: Node3D, m: FindMesh) -> void:
	m.ground(Vector2(0.62, 0.54), func(_x: float, _z: float) -> float: return 0.04,
		func(x: float, z: float) -> Color: return Color("2f4a5c").lerp(Color("4d6f7c"), smoothstep(0.38, 0.62, Vector2(x, z * 1.15).length())).lightened(0.03 * sin(x * 19.0 + 3.0 * sin(z * 13.0))), 16, 44)
	# One root is low and wide, another tall and narrow, and a young one springs from the first.
	_arch(m, Vector3(-0.36, -0.02, -0.14), Vector3(0.3, -0.02, -0.29), 0.25, 0.036)
	_arch(m, Vector3(-0.2, -0.02, -0.33), Vector3(-0.02, -0.02, -0.1), 0.43, 0.029)
	_arch(m, Vector3(0.1, 0.17, -0.25), Vector3(0.36, -0.02, -0.1), 0.1, 0.021)
	var glow := FindMesh.new()
	add_swirl(glow, 0.046)
	var view := MeshInstance3D.new()
	view.mesh = glow.finish(PlantShapes.material())
	view.material_override = glow_material()
	root.add_child(view)


## Light in the water, in curls and sparks. Lies level around its own origin.
static func add_swirl(m: FindMesh, high: float) -> void:
	# Broken ripples round the place where a hand went in.
	for i in 9:
		var ring := 0.075 + 0.036 * i
		var begin := i * 2.2
		var line := []
		for j in 8:
			var angle := begin + (1.5 - 0.09 * i) * j / 7.0
			line.append(Vector3(cos(angle), 0.0, sin(angle) * 0.85) * ring * (1.0 + 0.06 * sin(j * 1.7 + i)) + Vector3.UP * high)
		m.limb(line, [0.003, 0.011 - 0.0006 * i, 0.009 - 0.0006 * i, 0.003], Color.WHITE, Color.WHITE, 0.25, Vector3.UP, 8, 30)
	for i in 80:
		var angle := i * 2.4
		var far := 0.4 * pow((i + 0.5) / 80.0, 0.7)
		var size := 0.0035 + 0.0045 * fposmod(i * 0.618, 1.0)
		m.lump(Vector3(cos(angle) * far, high + 0.003, sin(angle) * far * 0.85), Vector3(size, size * 0.5, size), Color.WHITE, Color.WHITE, 0.0, Basis.IDENTITY, 6)


static func glow_material() -> Material:
	return Paint.toon(Color("58b9c6"), Color("4fb4cf"), 0.75)


## A seed that sprouted on the tree and stands in the mud.
static func _seedling(m: FindMesh) -> void:
	var top := Vector3(0.035, 0.44, 0.0)
	# Widest in its lower third, and the shoot goes on where the seed ends.
	m.limb([Vector3(-0.012, -0.06, 0.0), Vector3(0.016, 0.1, 0.0), Vector3(0.012, 0.28, 0.0), top, top + Vector3(0.008, 0.07, 0.0), top + Vector3(0.01, 0.13, 0.0)], [0.006, 0.0165, 0.0195, 0.0185, 0.016, 0.0135, 0.0115, 0.0095, 0.0085, 0.0075, 0.003], Color("7d6a44").lerp(POD, 0.35), POD.lightened(0.05), 1.0, Vector3.BACK, 16, 40)
	for j in 4:
		m.leaf(top + Vector3(0.006, 0.055 + 0.05 * (j / 2), 0.0), 0.35 + PI * (j % 2) + 1.35 * (j / 2), 0.75, -0.1, 0.19 - 0.04 * (j / 2), 0.1, [0.2, 0.75, 1.0, 0.95, 0.62, 0.12], DARK_LEAF.lerp(LEAF, 0.5 * (j % 2) + 0.3), {"cup": 0.35, "sway": 0.02, "healthy": 0.0})


## A mangrove that already stands on roots of its own.
static func _young_mangrove(m: FindMesh, tall: float, props: int) -> void:
	var knee := tall * 0.34
	m.skin([Vector3(0.0, knee * 0.5, 0.0), Vector3(0.012 * tall, knee, 0.0), Vector3(0.03 * tall, tall * 0.65, 0.0), Vector3(-0.01 * tall, tall, 0.0)], [0.009 * tall, 0.024 * tall, 0.03 * tall, 0.027 * tall, 0.02 * tall, 0.011 * tall], func(along: float, _around: float) -> Color: return ROOT.lerp(POD, 0.6 * along).darkened(0.08 * sin(along * 50.0)), 1.0, Vector3.BACK, 14, 30)
	for i in props:
		var angle := TAU * i / props + 0.4 * sin(i * 2.0)
		_prop_root(m, Vector3(0.0, knee * (0.85 + 0.14 * (i % 3)), 0.0), Vector3(cos(angle), 0.0, sin(angle)) * tall * (0.2 + 0.05 * (i % 2)) + Vector3.DOWN * 0.08, 0.017 * tall)
	var size := pow(tall, 0.55)
	_rosette(m, Vector3(-0.01 * tall, tall, 0.0), size, 0.0)
	var boughs := 3 + props / 2
	for i in boughs:
		var angle := i * 2.4 + 0.5
		var from := Vector3(0.02 * tall, tall * (0.52 + 0.36 * i / boughs), 0.0)
		var tip := from + Vector3(cos(angle), 0.6, sin(angle)).normalized() * tall * (0.34 - 0.025 * i)
		m.limb([from, from.lerp(tip, 0.5) + Vector3.DOWN * 0.012 * tall, tip], [0.015 * tall, 0.012 * tall, 0.007 * tall], ROOT, POD, 1.0, Vector3.BACK, 9, 14)
		_rosette(m, tip, size, i * 1.3)
		# A side twig with leaves of its own.
		var part := from.lerp(tip, 0.5) + Vector3.DOWN * 0.008 * tall
		var end := part + Vector3(cos(angle + 1.0), 0.5, sin(angle + 1.0)).normalized() * tall * 0.15
		m.limb([part, end], [0.009 * tall, 0.0055 * tall], ROOT, POD, 1.0, Vector3.BACK, 8, 8)
		_rosette(m, end, size * 0.85, i * 1.7 + 0.8)


## Thick oval leaves close together at the end of a twig, with a pointed bud in the middle.
static func _rosette(m: FindMesh, at: Vector3, size: float, start: float) -> void:
	for j in 7:
		var inner := j > 4
		m.leaf(at + Vector3.DOWN * 0.012 * (0.0 if inner else 1.0) * size, start + (TAU * j / 5.0 if not inner else 0.6 + PI * (j - 5)), (0.95 if inner else 0.38) + 0.08 * sin(j * 2.3 + start), -0.12, (0.12 if inner else 0.17) * size, (0.062 if inner else 0.085) * size, [0.2, 0.75, 1.0, 0.98, 0.7, 0.14], DARK_LEAF.lerp(LEAF, fposmod(start * 0.37 + j * 0.21, 1.0)), {"cup": 0.3, "sway": 0.02, "healthy": 0.0})
	m.spine(at, Vector3.UP, 0.008 * size, 0.06 * size, POD)


## The wood of a full-grown mangrove, one unit tall with its crown.
static func _mangrove_trunk(m: FindMesh) -> void:
	var bark := func(along: float, around: float) -> Color: return ROOT.darkened(0.12 * smoothstep(0.1, 0.9, sin(around * TAU * 5.0 + 2.0 * sin(along * 12.0)))).lightened(0.05 * sin(along * 30.0))
	m.skin([Vector3(0.0, 0.17, 0.0), Vector3(0.012, 0.34, 0.006), Vector3(-0.01, 0.55, 0.0), Vector3(0.006, 0.78, 0.01)], [0.024, 0.03, 0.026, 0.021, 0.012], bark, 1.0, Vector3.BACK, 18, 30)
	for i in 5:
		var angle := i * 2.4
		var out := Vector3(cos(angle), 0.0, sin(angle))
		var from := Vector3(0.0, 0.42 + 0.055 * i, 0.0)
		m.skin([from, from + out * 0.09 + Vector3.UP * 0.05, from + out * 0.2 + Vector3.UP * (0.19 - 0.02 * i)], [0.016, 0.012, 0.007], bark, 1.0, Vector3.BACK, 10, 16)
	for i in 11:
		var angle := TAU * i / 11.0 + 0.3 * sin(i * 2.0)
		var far := 0.13 + 0.05 * fposmod(i * 0.618, 1.0)
		var high := 0.19 + 0.12 * fposmod(i * 0.41, 1.0)
		var out := Vector3(cos(angle), 0.0, sin(angle))
		_prop_root(m, Vector3.UP * high, out * far + Vector3.DOWN * 0.07, 0.0105)
		# Some of them part before they reach the mud.
		if i % 3 == 0:
			var side := out.rotated(Vector3.UP, 0.6)
			_prop_root(m, out * far * 0.6 + Vector3.UP * high * 0.76, side * far * 1.25 + Vector3.DOWN * 0.07, 0.0075)


# --- The vanilla grove ----------------------------------------------------------------------------

## A vine on a post, with nothing, a flower, green pods or ripe pods.
static func _vanilla(m: FindMesh, look: String) -> void:
	m.ground(Vector2(0.36, 0.32), func(x: float, z: float) -> float: return 0.05 + 0.03 * smoothstep(0.3, 0.0, Vector2(x, z).length()) + 0.012 * sin(x * 13.0) * cos(z * 11.0),
		func(x: float, z: float) -> Color: return Color("7a5f45").lerp(Color("9a7a50"), smoothstep(0.2, 0.8, sin(x * 17.0 + z * 9.0) * sin(z * 19.0))), 14, 40)
	m.skin([Vector3(0, -0.03, -0.02), Vector3(0.012, 0.5, -0.03), Vector3(-0.012, 0.96, -0.02), Vector3(0.0, 1.12, -0.02)], [0.07, 0.062, 0.06, 0.055, 0.05], func(along: float, around: float) -> Color: return POST_WOOD.darkened(0.16 * smoothstep(0.1, 0.9, sin(around * TAU * 7.0 + 2.0 * sin(along * 11.0)))).lerp(Color("a3805c"), smoothstep(0.975, 0.99, along)), 1.0, Vector3.BACK, 26, 40)
	# A side arm on which the vine turns back down.
	m.limb([Vector3(0.0, 0.93, -0.02), Vector3(0.12, 0.99, 0.02), Vector3(0.27, 1.03, 0.05)], [0.038, 0.032, 0.022], POST_WOOD, POST_WOOD.lightened(0.08), 1.0, Vector3.UP, 12, 14)
	var vine := []
	for i in 17:
		var turn := i * 0.58 + 0.4
		vine.append(Vector3(0.086 * sin(turn), 0.05 + 0.057 * i, 0.086 * cos(turn) - 0.02))
	vine.append_array([Vector3(0.12, 1.03, 0.05), Vector3(0.23, 1.03, 0.085), Vector3(0.29, 0.92, 0.1), Vector3(0.28, 0.8, 0.11), Vector3(0.3, 0.71, 0.125)])
	m.limb(vine, [0.02, 0.02, 0.02, 0.019, 0.019, 0.018, 0.018, 0.016, 0.011, 0.0025], LEAF, Color("86a05e"), 1.0, Vector3.UP, 9, 110)
	var shape: Array[float] = [0.3, 0.8, 1.0, 0.92, 0.6, 0.06]
	for i in 12:
		var share := 0.05 + 0.92 * i / 11.0
		var at := FindMesh._bend(vine, share)
		var out := Vector3(at.x, 0.0, at.z + 0.02).normalized()
		# A leaf at every joint, first to one side and then to the other.
		var way := (out + out.cross(Vector3.UP) * (0.9 if i % 2 else -0.9) + Vector3.UP * (0.45 if i < 9 else -0.1)).normalized()
		m.petal(at, way, (Vector3.UP + out * 0.6).normalized(), 0.21 - 0.004 * i, 0.088, shape, DARK_LEAF.lerp(LEAF, fposmod(i * 0.41, 1.0)), 0.7, {"cup": 0.3, "healthy": 0.0, "sway": 0.0, "flop": 0.0})
	for start: Vector3 in [Vector3(0.027, 0.665, 0.062), Vector3(0.291, 0.89, 0.103)]:
		var hub := start + Vector3(0.004, 0.0, 0.055)
		if look == "flower":
			_flowers(m, hub)
		elif look != "":
			_pods(m, start, hub, look == "ripe")


static func _flowers(m: FindMesh, hub: Vector3) -> void:
	_stem(m, hub - Vector3(0, 0.03, 0.06), hub + Vector3(0, 0.02, 0.01), LEAF, 0.013)
	var petal := Color("d3daa0")
	var face := Vector3(0.12, 0.2, 1.0).normalized()
	var at := hub + Vector3(0.0, 0.03, 0.05)
	m.limb([hub, hub + Vector3(0.0, 0.03, 0.025), at], [0.012, 0.011, 0.012], POD, petal, 1.0, Vector3.UP, 8, 10)
	_bloom(m, at, face, 5, 0.13, petal, petal, 0.66, 0.2, 0.0)
	# The lip is rolled into a tube, and opens toward the ground.
	m.turned(at + Vector3.DOWN * 0.006, _facing((face + Vector3.DOWN * 0.62).normalized()), [Vector2(0.014, 0.0), Vector2(0.02, 0.034), Vector2(0.028, 0.066), Vector2(0.044, 0.094), Vector2(0.038, 0.092), Vector2(0.024, 0.066), Vector2(0.013, 0.034), Vector2(0.0, 0.02)],
		[Color("dcd690"), Color("e4d880"), Color("e6c862"), Color("e4e0ae"), Color("d9d28c"), Color("c9b04e"), Color("b5ad5a"), Color("9c9a48")], func(along: float, around: float) -> Vector2:
			var rim := smoothstep(0.2, 0.43, along) * smoothstep(0.75, 0.5, along)
			return Vector2(1.0 + 0.12 * rim * sin(TAU * around * 7.0), 0.007 * rim * cos(TAU * around * 7.0)), 42)
	# Buds for the coming mornings.
	for i in 4:
		var way := Vector3(-0.8 + 0.55 * i, 0.5 - 0.35 * absf(i - 1.5), 0.55).normalized()
		m.limb([hub, hub + way * 0.035, hub + way * (0.08 + 0.008 * i)], [0.008, 0.0125, 0.013, 0.004], POD, POD.lerp(petal, 0.35), 1.0, Vector3.UP, 9, 14)


static func _pods(m: FindMesh, start: Vector3, hub: Vector3, is_ripe: bool) -> void:
	m.limb([start, start.lerp(hub, 0.6) + Vector3.UP * 0.012, hub, hub + Vector3(0, -0.03, 0.012)], [0.01, 0.012, 0.016, 0.011], LEAF, POD, 1.0, Vector3.UP, 9, 10)
	for i in 7:
		var out := Vector3(-0.06 + 0.02 * i, 0.0, 0.026 * cos((i - 3) * 0.8) - 0.01 * (i % 2))
		var long := 0.3 + 0.03 * sin(i * 2.4)
		m.skin([hub + Vector3(0, -0.02, 0.008), hub + out * 0.75 + Vector3(0, -0.085, 0.018), hub + out + Vector3(0, -0.2, 0.012), hub + out * 1.15 + Vector3(0.008 * sin(i * 1.7), -long, 0.02)], [0.0055, 0.0085, 0.0098, 0.0098, 0.0088, 0.004], func(along: float, _around: float) -> Color:
				# They turn yellow from the tip, and brown at the very end.
				return POD.darkened(0.07 * (i % 2)).lerp(RIPE_POD, 0.85 * smoothstep(0.35, 0.75, along) if is_ripe else 0.0).lerp(Color("6b4630"), smoothstep(0.7, 0.9, along) if is_ripe else 0.0), 1.0, Vector3.BACK, 10, 26)


