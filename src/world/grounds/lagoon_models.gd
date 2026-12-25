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
		"queen_parrotfish":
			_queen_parrotfish(m)
		"queen_conch":
			_queen_conch(m)
		"reef_squid":
			_reef_squid(m)
		"christmas_tree_worm":
			_christmas_tree_worm(m)
		"spiny_lobster":
			_spiny_lobster(m)
		"diadema":
			_diadema(m)
		"mangrove_crab":
			_mangrove_crab(m)
		"spoonbill":
			_spoonbill(m)
		"brown_pelican":
			_brown_pelican(m)
		"lined_seahorse":
			_lined_seahorse(m)
		"manatee":
			_manatee(m)
		"sea_sparkle":
			_sea_sparkle(root, m)
		"melipona":
			_melipona(m)
		"sloth":
			_sloth(m)
		"red_eyed_frog":
			_red_eyed_frog(m)
		"keel_toucan":
			_keel_toucan(m)
		"blue_morpho":
			_blue_morpho(m)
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


static func _mud(m: FindMesh, size: Vector2) -> void:
	m.ground(size, func(x: float, z: float) -> float: return 0.035 + 0.012 * sin(x * 11.0) * cos(z * 9.0),
		func(x: float, z: float) -> Color: return MUD.lerp(Color("8f9a90"), 0.7 * smoothstep(0.55, 0.9, sin(x * 9.0 + 1.0) * cos(z * 8.0) + 0.35)), 14, 44, 0.16)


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


static func _eye(m: FindMesh, at: Vector3, size: float, ring: Color, turn := Basis.IDENTITY, side := 1.0) -> void:
	m.lump(at, Vector3(size, size, size * 0.62), ring, ring, 0.0, turn, 10)
	m.lump(at + turn.z * side * size * 0.32, Vector3(size * 0.6, size * 0.6, size * 0.42), INK, INK, 0.0, turn, 9)


# --- The reef -------------------------------------------------------------------------------------

static func _queen_parrotfish(m: FindMesh) -> void:
	_sand(m, Vector2(0.5, 0.36))
	_reef_rock(m, Vector3(0.36, 0.06, -0.06), Vector3(0.15, 0.1, 0.13))
	_reef_rock(m, Vector3(-0.24, 0.035, -0.22), Vector3(0.12, 0.05, 0.08), 0.3)
	var teal := Color("4f9a94")
	var turn := Basis(Vector3.UP, -0.28) * Basis(Vector3.BACK, -0.1)
	var at := Vector3(-0.06, 0.2, 0.07)
	var place := func(x: float, y: float, z: float) -> Vector3: return at + turn * Vector3(x, y, z)
	m.skin([place.call(-0.31, 0.0, 0), place.call(-0.2, 0.0, 0), place.call(-0.05, 0.004, 0), place.call(0.1, 0.0, 0), place.call(0.22, -0.012, 0), place.call(0.27, -0.018, 0)], [0.022, 0.027, 0.036, 0.05, 0.06, 0.064, 0.062, 0.055, 0.046, 0.036, 0.021],
		func(along: float, around: float) -> Color:
			# Big scales with rosy edges, in rows that lie over one another.
			var row := along * 21.0
			var cell := Vector2(fposmod(row, 1.0) - 0.75, fposmod(around * 14.0 + 0.5 * fposmod(floorf(row), 2.0), 1.0) - 0.5)
			var edge := smoothstep(0.42, 0.62, cell.length()) * smoothstep(0.8, 0.74, along) * smoothstep(0.03, 0.1, along)
			var under := smoothstep(0.2, 0.95, sin(TAU * around))
			var color := teal.lerp(Color("c08a78"), 0.62 * edge).lerp(Color("86b7a2"), 0.6 * under)
			# Blue and orange bands round the mouth.
			var face := smoothstep(0.83, 0.86, along)
			var bands := smoothstep(0.1, 0.55, sin(along * 74.0 + 1.2 * sin(TAU * around)))
			return color.lerp(Color("cf9560").lerp(Color("3f7fa3"), bands), face * 0.9), 1.7, turn * Vector3.UP, 56, 100)
	# Its teeth are fused into a beak, with a seam where the two halves meet.
	m.skin([place.call(0.25, -0.016, 0), place.call(0.277, -0.02, 0), place.call(0.294, -0.0245, 0)], [0.0265, 0.0265, 0.0225, 0.0135], func(_along: float, around: float) -> Color: return Color("d8cba2").darkened(0.5 * smoothstep(0.2, 0.08, absf(sin(TAU * around) + 0.05))), 0.95, turn * Vector3.UP, 40, 20)
	var fin := Color("cf9560")
	# One long fin along the back and one below.
	for edge: Array in [[0.12, -0.2, 0.098, 0.058, 0.05, 1.0], [0.0, -0.2, -0.1, -0.058, 0.04, -1.0]]:
		_plate(m, 30, 16, func(along: float, across: float) -> Vector3:
				var x := lerpf(edge[0], edge[1], along)
				var foot := lerpf(edge[2], edge[3], pow(along, 1.4))
				var tall: float = edge[4] * pow(maxf(sin(PI * clampf(along * 0.9 + 0.07, 0.0, 1.0)), 0.0), 0.5)
				return place.call(x - 0.025 * across, foot - edge[5] * 0.012 + edge[5] * (tall + 0.012) * across, 0.0), 0.0045,
			func(along: float, across: float, _top: bool) -> Color: return Color("3f7fa3").lerp(fin, smoothstep(0.75, 0.6, across)).darkened(0.12 * smoothstep(0.3, 0.9, sin(along * 90.0))))
	# The tail is a crescent.
	_plate(m, 22, 24, func(along: float, across: float) -> Vector3:
			var up := across * 2.0 - 1.0
			var long := 0.075 + 0.075 * pow(absf(up), 2.2)
			return place.call(-0.29 - long * along, up * lerpf(0.026, 0.1, pow(along, 0.8)), 0.0), 0.006,
		func(along: float, across: float, _top: bool) -> Color: return teal.lerp(Color("d6b25e"), smoothstep(0.55, 0.4, absf(across - 0.5) * 2.0)).lerp(Color("3f7fa3"), smoothstep(0.86, 0.93, along)).darkened(0.1 * sin(across * 60.0)))
	for side: float in [-1.0, 1.0]:
		# A thin fan, narrow where it leaves the body.
		var root: Vector3 = place.call(0.125, -0.012, side * 0.049)
		var out := turn * Vector3(-0.8, -0.2, side * 0.5).normalized()
		var over := turn * Vector3(0.2, -1.0, side * 0.1).normalized()
		_plate(m, 24, 24, func(along: float, across: float) -> Vector3:
				var v := across * 2.0 - 1.0
				return root + out * 0.135 * along * (1.0 - 0.22 * v * v + 0.12 * v) + over * v * lerpf(0.01, 0.05, pow(along, 0.8)) + turn * Vector3(0, 0, side) * 0.012 * sin(PI * along), 0.0032,
			func(along: float, across: float, _top: bool) -> Color: return Color("d6b25e").lightened(0.1 * along).darkened(0.14 * smoothstep(0.2, 0.9, sin(across * 42.0)) * smoothstep(0.15, 0.4, along)))
		MOSSY._fin(m, place.call(0.08, -0.092, side * 0.022), turn * Vector3(-0.7, -0.62, side * 0.3).normalized(), turn * Vector3(0.0, 0.3, side).normalized(), 0.075, 0.035, fin)
		_eye(m, place.call(0.2, 0.03, side * 0.0415), 0.0165, Color("d6b25e"), turn, side)


## One of the small blue fish that hang about a grown coral. It looks along its own X.
static func _reef_fish(m: FindMesh) -> void:
	var blue := Color("4a78b0")
	m.skin([Vector3(-0.085, 0, 0), Vector3(-0.03, 0.002, 0), Vector3(0.035, 0.002, 0), Vector3(0.085, -0.002, 0)], [0.006, 0.012, 0.0175, 0.0205, 0.0205, 0.0165, 0.0105, 0.0035], func(along: float, around: float) -> Color: return blue.lerp(Color("8fa9b5"), 0.6 * smoothstep(0.0, 0.8, sin(TAU * around))).darkened(0.25 * smoothstep(0.3, 0.8, -sin(TAU * around))), 2.0, Vector3.UP, 20, 26)
	# A thin forked tail.
	_plate(m, 12, 20, func(along: float, across: float) -> Vector3:
			var v := across * 2.0 - 1.0
			return Vector3(-0.075 - (0.022 + 0.045 * pow(absf(v), 1.5)) * along, v * lerpf(0.009, 0.046, along), 0.0), 0.0022,
		func(along: float, _across: float, _top: bool) -> Color: return blue.darkened(0.12 * along))
	# One long low fin along the back, and a shorter one below.
	for edge: Array in [[0.045, -0.062, 1.0, 0.021], [-0.005, -0.062, -1.0, 0.017]]:
		_plate(m, 14, 10, func(along: float, across: float) -> Vector3:
				var x := lerpf(edge[0], edge[1], along)
				var foot := 0.038 * sqrt(maxf(1.0 - pow(absf(x - 0.012) / 0.095, 2.0), 0.0))
				return Vector3(x - 0.012 * across, edge[2] * (foot - 0.007 + (float(edge[3]) * (0.55 + 0.45 * along) * smoothstep(0.0, 0.12, along) + 0.004) * across), 0.0), 0.0022,
			func(_along: float, across: float, _top: bool) -> Color: return blue.darkened(0.2 - 0.1 * across))
	for side: float in [-1.0, 1.0]:
		m.lump(Vector3(0.06, 0.008, side * 0.0135), Vector3(0.0065, 0.0065, 0.004), INK, INK, 0.0, Basis.IDENTITY, 8)


static func _queen_conch(m: FindMesh) -> void:
	_sand(m, Vector2(0.46, 0.4))
	var turn := Basis(Vector3.UP, 0.3)
	var at := Vector3(0.0, 0.165, -0.03)
	var axis := turn * Basis(Vector3.BACK, PI / 2.0 + 0.12)
	var tan_shell := Color("c79f72")
	# Spun round its long axis. The knobs sit on the shoulder of each turn.
	var profile := [Vector2(0.004, 0.33), Vector2(0.03, 0.3), Vector2(0.055, 0.24), Vector2(0.09, 0.16), Vector2(0.125, 0.07), Vector2(0.15, 0.0), Vector2(0.165, -0.04), Vector2(0.15, -0.07), Vector2(0.118, -0.095), Vector2(0.108, -0.115), Vector2(0.1, -0.13), Vector2(0.075, -0.15), Vector2(0.068, -0.17), Vector2(0.058, -0.182), Vector2(0.042, -0.2), Vector2(0.036, -0.215), Vector2(0.018, -0.235), Vector2(0.002, -0.255)]
	profile.reverse()
	m.surface(68, 72, func(along: float, around: float) -> Vector3:
			var at_row := along * (profile.size() - 1)
			var k := mini(int(at_row), profile.size() - 2)
			var spot: Vector2 = (profile[k] as Vector2).lerp(profile[k + 1], at_row - k)
			var shoulder := smoothstep(0.03, 0.0, absf(spot.y + 0.042)) + 0.75 * smoothstep(0.016, 0.0, absf(spot.y + 0.132)) + 0.6 * smoothstep(0.012, 0.0, absf(spot.y + 0.184))
			var knob := pow(maxf(cos(TAU * around * 4.5), 0.0), 3.0)
			var wide := spot.x * (1.0 + 0.24 * shoulder * knob)
			return at + axis * Vector3(cos(TAU * around) * wide, -spot.y, sin(TAU * around) * wide),
		func(along: float, around: float) -> Color:
			return tan_shell.lerp(CREAM, 0.5 * smoothstep(0.1, 0.8, sin(along * 60.0)) + 0.25 * smoothstep(0.3, 0.9, sin(TAU * around * 3.0 + along * 9.0))).darkened(0.1 * smoothstep(0.4, 0.9, sin(TAU * around * 5.0 - along * 13.0))))
	# The lip opens wide toward the front, rosy inside.
	var lip := func(along: float, across: float) -> Vector3:
		var x := lerpf(-0.13, 0.3, along)
		var wide := 0.2 * pow(maxf(sin(PI * clampf(0.12 + 0.84 * along, 0.0, 1.0)), 0.0), 0.7) * (1.0 + 0.05 * sin(along * 22.0))
		var body := 0.125 * smoothstep(1.1, 0.25, along)
		return at + turn * Vector3(x, -0.07 - 0.03 * across + 0.075 * across * across, body * 0.62 + (wide + 0.03) * across + 0.03)
	_plate(m, 40, 30, lip, 0.011, func(along: float, across: float, top: bool) -> Color:
			var rosy := Color("d58f86").lerp(Color("e6bd9c"), smoothstep(0.45, 1.0, across))
			return rosy if top else tan_shell.lerp(CREAM, 0.45 * smoothstep(0.1, 0.8, sin(across * 24.0 + along * 4.0))))
	# Two eyes on stalks look out in front, beside the long snout.
	var skin := Color("a69a74")
	var place := func(x: float, y: float, z: float) -> Vector3: return at + turn * Vector3(x, y, z)
	m.skin([place.call(0.2, -0.1, 0.06), place.call(0.3, -0.085, 0.075), place.call(0.36, -0.105, 0.085)], [0.032, 0.03, 0.024, 0.015], func(along: float, _around: float) -> Color: return skin.darkened(0.1 * sin(along * 40.0)), 1.0, Vector3.UP, 14, 20)
	for side: float in [-1.0, 1.0]:
		m.limb([place.call(0.25, -0.085, 0.07 + side * 0.012), place.call(0.31, -0.03, 0.075 + side * 0.045), place.call(0.355, 0.01, 0.08 + side * 0.055)], [0.013, 0.011, 0.013], skin, skin.lightened(0.1), 1.0, Vector3.BACK, 9, 16)
		_eye(m, place.call(0.36, 0.016, 0.08 + side * 0.056), 0.0165, Color("d6b25e"), turn * Basis(Vector3.UP, PI / 2.0), 1.0)


static func _reef_squid(m: FindMesh) -> void:
	_sand(m, Vector2(0.48, 0.34))
	_reef_rock(m, Vector3(-0.3, 0.05, -0.16), Vector3(0.12, 0.08, 0.1))
	_reef_rock(m, Vector3(0.3, 0.035, -0.2), Vector3(0.08, 0.05, 0.07), 0.3)
	for squid: Array in [[Vector3(-0.02, 0.21, 0.05), -0.3, 1.0, Color("b07f6a")], [Vector3(0.02, 0.11, 0.21), -0.12, 0.55, Color("8f8f6a")]]:
		var turn := Basis(Vector3.UP, squid[1]) * Basis(Vector3.BACK, 0.1)
		var size: float = squid[2]
		var hue: Color = squid[3]
		var place := func(x: float, y: float, z: float) -> Vector3: return squid[0] + turn * Vector3(x, y, z) * size
		var freckles := func(along: float, around: float) -> Color:
			var under := smoothstep(0.0, 0.8, sin(TAU * around))
			var dots := smoothstep(0.55, 0.85, sin(along * 71.0 + 3.0 * sin(around * 31.0)) * sin(around * TAU * 9.0 + along * 17.0))
			var bars := smoothstep(0.2, 0.8, sin(along * 25.0))
			return hue.lerp(CREAM, 0.75 * under + 0.22 * bars * (1.0 - under)).darkened(0.3 * dots * (1.0 - under))
		# Mantle, neck and head are one form.
		m.skin([place.call(-0.34, 0.0, 0), place.call(-0.22, 0.004, 0), place.call(-0.04, 0.004, 0), place.call(0.08, 0.0, 0), place.call(0.17, 0.0, 0), place.call(0.215, -0.006, 0)], [0.007 * size, 0.036 * size, 0.058 * size, 0.067 * size, 0.07 * size, 0.066 * size, 0.05 * size, 0.054 * size, 0.034 * size], freckles, 0.86, turn * Vector3.UP, 44, 90)
		# A fin runs down each side, and ripples.
		for side: float in [-1.0, 1.0]:
			_plate(m, 48, 14, func(along: float, across: float) -> Vector3:
					var x := lerpf(0.05, -0.335, along)
					var body := 0.066 * sqrt(maxf(1.0 - pow(along, 2.6), 0.0))
					var wide := 0.06 * pow(maxf(sin(PI * clampf(along * 0.86 + 0.1, 0.0, 1.0)), 0.0), 0.6)
					return place.call(x, 0.002 + 0.02 * across * sin(along * 19.0 + side), side * (body * 0.86 + wide * across)), 0.0045 * size,
				func(along: float, across: float, _top: bool) -> Color: return hue.lerp(CREAM, 0.35 + 0.4 * across).darkened(0.07 * sin(along * 60.0)))
			_eye(m, place.call(0.15, 0.008, side * 0.043), 0.024 * size, Color("7fa08c"), turn, side)
		# Eight arms held together, and drooping at the tips.
		for i in 8:
			var ring := Vector2.from_angle(TAU * (i + 0.5) / 8.0)
			var long := 0.15 + 0.02 * (i % 3)
			m.limb([place.call(0.195, ring.y * 0.018 - 0.004, ring.x * 0.02), place.call(0.2 + long * 0.55, ring.y * 0.024 - 0.012, ring.x * 0.032), place.call(0.2 + long, ring.y * 0.02 - 0.045, ring.x * 0.04)], [0.0165 * size, 0.0125 * size, 0.004 * size], hue, hue.lerp(CREAM, 0.4), 1.0, turn * Vector3.UP, 9, 16)


static func _christmas_tree_worm(m: FindMesh) -> void:
	_sand(m, Vector2(0.52, 0.45))
	# A round coral, covered in tiny cups.
	var at := Vector3(0.0, 0.05, 0.0)
	var size := Vector3(0.33, 0.2, 0.27)
	var gold := Color("a89a55")
	var way := func(down: float, around: float) -> Vector3: return Vector3(sin(PI * down) * cos(TAU * around), cos(PI * down), sin(PI * down) * sin(TAU * around))
	var cups := func(out: Vector3) -> float: return smoothstep(0.15, 0.75, sin(out.x * 30.0 + 2.0 * sin(out.y * 9.0)) * sin(out.z * 30.0 + out.y * 11.0 + 2.0 * sin(out.x * 7.0)))
	m.surface(84, 130, func(down: float, around: float) -> Vector3:
			var out: Vector3 = way.call(down, around)
			return at + out * size * (1.0 + 0.09 * FindMesh._wander(out * 1.9, 4.0) - 0.022 * cups.call(out)),
		func(down: float, around: float) -> Color:
			var out: Vector3 = way.call(down, around)
			return gold.darkened(0.2 * cups.call(out) + 0.16 * smoothstep(0.35, 0.0, out.y)))
	for worm: Array in [[Vector3(-0.14, 0.86, 0.3), 1.0, Color("4d7fae")], [Vector3(0.38, 0.75, 0.42), 0.84, Color("c8673f")], [Vector3(0.12, 0.62, 0.74), 0.7, Color("dcb552")], [Vector3(-0.62, 0.55, 0.45), 0.64, Color("a95f77")], [Vector3(0.3, 0.9, -0.3), 0.7, Color("e4ded0")]]:
		var out: Vector3 = (worm[0] as Vector3).normalized()
		var foot := at + out * size
		var up := (out + Vector3.UP * 0.9).normalized()
		var tall: float = worm[1]
		var color: Color = worm[2]
		m.lump(foot, Vector3(0.022, 0.016, 0.022) * tall, CREAM.darkened(0.12), CREAM.darkened(0.05), 0.04, _facing(out), 12)
		for hand: float in [-1.0, 1.0]:
			var across := (up.cross(Vector3.BACK)).normalized()
			var lean := (up + across * hand * 0.42).normalized()
			var turn := _facing(lean)
			var stem := foot + across * hand * 0.012 * tall
			m.limb([foot, stem + lean * 0.05 * tall, stem + lean * 0.155 * tall], [0.009 * tall, 0.0075 * tall, 0.004 * tall], CREAM.lerp(color, 0.5), color.lightened(0.2), 1.0, Vector3.BACK, 8, 12)
			# A feathery ramp winds up it, wide at the foot and narrow at the top.
			_plate(m, 96, 12, func(along: float, v: float) -> Vector3:
					var angle := hand * along * TAU * 4.6
					var reach := lerpf(0.062, 0.012, pow(along, 0.85)) * tall
					var far := lerpf(0.003, reach * (1.0 + 0.1 * sin(along * 260.0)), v)
					return stem + lean * (0.045 + 0.105 * along + 0.012 * v) * tall + turn * Vector3(cos(angle), 0.0, sin(angle)) * far, 0.0028 * tall,
				func(along: float, v: float, _top: bool) -> Color: return color.darkened(0.15 * (1.0 - v)).lerp(CREAM, 0.55 * smoothstep(0.72, 0.95, v) + 0.12 * smoothstep(0.2, 0.9, sin(along * 260.0))))


static func _spiny_lobster(m: FindMesh) -> void:
	_sand(m, Vector2(0.52, 0.4))
	_reef_rock(m, Vector3(-0.2, 0.1, -0.2), Vector3(0.28, 0.17, 0.13))
	_reef_rock(m, Vector3(0.22, 0.05, -0.22), Vector3(0.13, 0.08, 0.1), 0.4)
	var shell := Color("9a6048")
	var stripe := Color("d6bd8c")
	var turn := Basis(Vector3.UP, -0.42)
	var at := Vector3(0.05, 0.12, 0.07)
	var place := func(x: float, y: float, z: float) -> Vector3: return at + turn * Vector3(x, y, z)
	m.skin([place.call(0.17, 0.018, 0), place.call(0.07, 0.03, 0), place.call(-0.06, 0.016, 0)], [0.036, 0.066, 0.079, 0.078, 0.066], func(along: float, around: float) -> Color:
			var pale := smoothstep(0.6, 0.9, sin(along * 21.0 + 1.5 * sin(around * TAU * 3.0)))
			return shell.darkened(0.22 * smoothstep(0.03, 0.012, absf(along - 0.55))).lerp(stripe, 0.32 * pale + 0.5 * smoothstep(0.3, 0.9, sin(TAU * around))), 0.9, Vector3.UP, 40, 48)
	# Rows of forward spines, and two horns over the eyes.
	for i in 14:
		var side := -1.0 if i % 2 else 1.0
		var x := 0.14 - 0.024 * (i / 2)
		m.spine(place.call(x, 0.083 - 0.001 * (i / 2), side * (0.018 + 0.012 * ((i / 2) % 2))), turn * Vector3(0.85, 0.55, side * 0.15).normalized(), 0.007, 0.036, stripe.darkened(0.1))
	# Five jointed plates, each with a pale spot at the side, and a tail fan.
	m.skin([place.call(-0.05, 0.014, 0), place.call(-0.14, 0.018, 0), place.call(-0.23, -0.012, 0), place.call(-0.285, -0.045, 0)], [0.052, 0.053, 0.047, 0.04, 0.03], func(along: float, around: float) -> Color:
			var ring := fposmod(along * 5.5, 1.0)
			var spot := Vector2((ring - 0.5) * 0.9, (absf(fposmod(around + 0.25, 1.0) - 0.5) - 0.235) * 7.0).length()
			return shell.lightened(0.05).darkened(0.32 * smoothstep(0.16, 0.0, ring)).lerp(stripe, 0.9 * smoothstep(0.24, 0.16, spot)), 0.9, Vector3.UP, 44, 80)
	for i in 5:
		var way := turn * Vector3(-1.0, -0.12, (i - 2) * 0.52).normalized()
		MOSSY._fin(m, place.call(-0.275, -0.052, (i - 2) * 0.012), way, Vector3.UP, 0.125 - 0.008 * absf(i - 2), 0.062, shell.lerp(stripe, 0.22 if i % 2 else 0.05))
	for side: float in [-1.0, 1.0]:
		m.limb([place.call(0.155, 0.045, side * 0.02), place.call(0.19, 0.072, side * 0.034), place.call(0.225, 0.082, side * 0.036)], [0.013, 0.01, 0.002], stripe, shell, 1.0, Vector3.UP, 8, 12)
		m.limb([place.call(0.155, 0.034, side * 0.03), place.call(0.176, 0.054, side * 0.052)], [0.012, 0.0095], shell, shell, 1.0, Vector3.UP, 8, 8)
		m.lump(place.call(0.178, 0.057, side * 0.055), Vector3(0.0125, 0.0145, 0.0125), INK, INK, 0.0, turn, 10)
		# The feelers are thicker than its legs at the root, and longer than its body.
		m.skin([place.call(0.165, 0.012, side * 0.026), place.call(0.235, 0.035, side * 0.052), place.call(0.27, 0.12, side * 0.09), place.call(0.19, 0.27, side * 0.15), place.call(0.02, 0.37, side * 0.2)], [0.021, 0.0185, 0.0125, 0.0075, 0.0025], func(along: float, _around: float) -> Color: return shell.lerp(stripe, 0.45 * smoothstep(0.2, 0.8, sin(along * 66.0)) * smoothstep(0.2, 0.3, along)), 1.0, Vector3.UP, 10, 52)
		m.limb([place.call(0.17, 0.0, side * 0.012), place.call(0.26, 0.04, side * 0.022), place.call(0.32, 0.1, side * 0.04)], [0.006, 0.0045, 0.002], stripe, stripe, 1.0, Vector3.UP, 6, 12)
		for i in 5:
			var hip: Vector3 = place.call(0.125 - 0.037 * i, -0.012, side * 0.042)
			var reach := 0.05 - 0.04 * i
			m.skin([hip, place.call(0.125 - 0.037 * i + reach * 0.55, 0.045, side * (0.125 + 0.008 * (i % 2))), place.call(0.125 - 0.037 * i + reach, -0.085, side * (0.19 + 0.01 * (i % 2)))], [0.014, 0.0125, 0.01, 0.004], func(along: float, _around: float) -> Color: return shell.lerp(stripe, 0.7 * smoothstep(0.2, 0.7, sin(along * 14.0))), 1.0, Vector3.UP, 9, 20)


static func _diadema(m: FindMesh) -> void:
	_sand(m, Vector2(0.44, 0.36))
	_reef_rock(m, Vector3(0.0, 0.05, -0.04), Vector3(0.33, 0.1, 0.24))
	_staghorn(m, Vector3(-0.27, 0.06, 0.15), 0.075, 4, 1, 8)
	for urchin: Array in [[Vector3(-0.04, 0.19, 0.0), 0.075, 1.0], [Vector3(0.24, 0.14, 0.09), 0.05, 0.75]]:
		var at: Vector3 = urchin[0]
		var size: float = urchin[1]
		m.lump(at, Vector3(size, size * 0.75, size), Color("3d333e"), Color("51424f"), 0.02, Basis.IDENTITY, 16)
		for i in 190:
			var tall := 1.0 - 1.5 * (i + 0.5) / 190.0
			var wide := sqrt(maxf(0.0, 1.0 - tall * tall))
			var out := Vector3(cos(i * 2.39996) * wide, tall, sin(i * 2.39996) * wide)
			var foot := at + out * Vector3(size, size * 0.75, size) * 0.94
			var long: float = (0.13 + 0.05 * sin(i * 1.7) + 0.05 * maxf(tall, 0.0)) * float(urchin[2])
			if foot.y + out.y * long < 0.1:
				continue
			# A few of the needles are banded pale.
			m.spine(foot, out, size * 0.036, long, Color("4a3c4a") if i % 9 else Color("a7988e"))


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

static func _mangrove_crab(m: FindMesh) -> void:
	_mud(m, Vector2(0.44, 0.36))
	_arch(m, Vector3(0.03, -0.02, 0.05), Vector3(-0.1, -0.02, -0.3), 0.74, 0.08)
	_arch(m, Vector3(-0.31, -0.02, 0.05), Vector3(0.12, -0.02, -0.22), 0.42, 0.042)
	_arch(m, Vector3(0.33, -0.02, 0.0), Vector3(-0.2, -0.02, -0.2), 0.36, 0.036)
	# Flat against the root, head up.
	var shell := Color("7b6b4a")
	var up := Vector3(0.0, 1.0, -0.06).normalized()
	var out := Vector3(0.0, 0.06, 1.0)
	out = (out - up * out.dot(up)).normalized()
	var turn := Basis(up.cross(out), up, out)
	var at := Vector3(0.03, 0.4, 0.115)
	var place := func(x: float, y: float, z: float) -> Vector3: return at + turn * Vector3(x, y, z)
	m.surface(34, 48, func(down: float, around: float) -> Vector3:
			var way := Vector3(sin(PI * down) * cos(TAU * around), sin(PI * down) * sin(TAU * around), cos(PI * down))
			var square := Vector3(signf(way.x) * pow(absf(way.x), 0.7), signf(way.y) * pow(absf(way.y), 0.75), way.z)
			return place.call(square.x * 0.105 * (1.0 + 0.16 * way.y), square.y * 0.092, square.z * 0.048),
		func(down: float, around: float) -> Color:
			var way := Vector3(sin(PI * down) * cos(TAU * around), sin(PI * down) * sin(TAU * around), cos(PI * down))
			var spots := smoothstep(0.25, 0.7, sin(way.x * 11.0 + 2.0 * sin(way.y * 5.0)) * sin(way.y * 9.0 + way.x * 3.0))
			return shell.lerp(Color("c2a868"), 0.55 * spots).darkened(0.2 * smoothstep(0.0, -0.6, way.z)))
	for side: float in [-1.0, 1.0]:
		m.limb([place.call(side * 0.07, 0.072, 0.015), place.call(side * 0.078, 0.098, 0.034)], [0.0125, 0.011], shell, shell, 1.0, Vector3.UP, 8, 8)
		m.lump(place.call(side * 0.079, 0.102, 0.037), Vector3(0.0145, 0.0145, 0.0145), INK, INK, 0.0, turn, 10)
		m.limb([place.call(side * 0.055, 0.075, 0.0), place.call(side * 0.1, 0.125, 0.012), place.call(side * 0.075, 0.165, 0.02)], [0.02, 0.023, 0.02], shell, Color("b0613c"), 1.0, turn.z, 10, 14)
		_claw(m, place.call(side * 0.075, 0.16, 0.02), turn * Vector3(-side * 0.35, 1.0, 0.0), turn * Vector3(side, 0.2, 0.3), 0.062, Color("b0613c"), Color("d9b98a"))
		for i in 4:
			var y := 0.04 - 0.032 * i
			var reach := 0.055 - 0.052 * i
			m.skin([place.call(side * 0.08, y, 0.0), place.call(side * 0.165, y + reach * 0.7, 0.032), place.call(side * (0.158 - 0.008 * i), y + reach * 1.2 - 0.01, -0.03), place.call(side * 0.074, y + reach * 1.4 - 0.015, -0.075)], [0.018, 0.0175, 0.0125, 0.005], func(along: float, _around: float) -> Color: return shell.lerp(Color("c2a868"), 0.55 * smoothstep(0.2, 0.8, sin(along * 19.0))).lerp(INK, 0.6 * smoothstep(0.9, 1.0, along)), 1.0, turn.z, 10, 24)


static func _spoonbill(m: FindMesh) -> void:
	_mud(m, Vector2(0.46, 0.36))
	for i in 3:
		var angle := 2.2 + 1.5 * i
		m.limb([Vector3(cos(angle) * 0.33, 0.0, sin(angle) * 0.24), Vector3(cos(angle) * 0.33, 0.09 + 0.03 * i, sin(angle) * 0.24), Vector3(cos(angle) * 0.325, 0.15 + 0.04 * i, sin(angle) * 0.24)], [0.013, 0.011, 0.005], ROOT, ROOT.lightened(0.1), 1.0, Vector3.BACK, 8, 10)
	var pink := Color("d9949a")
	var deep := Color("bb5468")
	var white := Color("e6dcd6")
	var turn := Basis(Vector3.UP, -0.5)
	var at := Vector3(-0.09, 0.56, 0.0)
	var place := func(x: float, y: float, z: float) -> Vector3: return at + turn * Vector3(x, y, z)
	# Body and long neck in one line, bent down toward the water.
	m.skin([place.call(-0.23, -0.02, 0), place.call(-0.1, 0.03, 0), place.call(0.04, 0.05, 0), place.call(0.14, 0.12, 0), place.call(0.2, 0.235, 0), place.call(0.265, 0.29, 0), place.call(0.33, 0.265, 0)],
		[0.03, 0.085, 0.118, 0.124, 0.105, 0.068, 0.043, 0.035, 0.034, 0.036, 0.04, 0.036], func(along: float, around: float) -> Color:
			return pink.lerp(white, smoothstep(0.42, 0.6, along)).darkened(ALPINE._rows(along, around, 0.07) * smoothstep(0.6, 0.45, along)), 1.0, turn * Vector3.UP, 40, 90)
	# The bare skull is long, and runs on into the bill.
	m.skin([place.call(0.27, 0.288, 0), place.call(0.325, 0.278, 0), place.call(0.37, 0.235, 0), place.call(0.405, 0.17, 0)], [0.03, 0.04, 0.046, 0.044, 0.035, 0.026, 0.018], func(along: float, around: float) -> Color:
			var nape := smoothstep(0.34, 0.26, along) * smoothstep(0.16, 0.24, along)
			return white.lerp(Color("a9b08c"), smoothstep(0.08, 0.26, along)).lerp(Color("5c5a4c"), 0.8 * nape * smoothstep(0.5, -0.1, sin(TAU * around))).lerp(Color("a9a592"), smoothstep(0.62, 0.85, along)), 0.92, turn * Vector3.UP, 26, 34)
	# A flat bill that ends in a spoon.
	_plate(m, 44, 24, func(along: float, across: float) -> Vector3:
			var v := across * 2.0 - 1.0
			var wide := lerpf(0.032, 0.0175, smoothstep(0.0, 0.4, along)) + 0.036 * smoothstep(0.62, 0.86, along)
			wide *= sqrt(maxf(1.0 - pow(maxf(along - 0.84, 0.0) / 0.16, 2.0), 0.0))
			return place.call(0.372 + 0.125 * along, 0.225 - 0.25 * along, v * wide), 0.0095, func(along: float, across: float, _top: bool) -> Color:
			return Color("a9a592").darkened(0.18 * smoothstep(0.3, 0.9, sin(along * 40.0 + 2.0 * cos(across * 7.0))) + 0.12 * smoothstep(0.5, 0.0, along)))
	for side: float in [-1.0, 1.0]:
		_eye(m, place.call(0.344, 0.268, side * 0.036), 0.0125, deep, turn, side)
		# The folded wing, with a red band along the shoulder.
		m.skin([place.call(0.12, 0.072, side * 0.066), place.call(0.03, 0.055, side * 0.113), place.call(-0.12, 0.015, side * 0.101), place.call(-0.29, -0.045, side * 0.036)], [0.012, 0.042, 0.066, 0.079, 0.082, 0.078, 0.066, 0.045, 0.012], func(along: float, around: float) -> Color:
				var rim := smoothstep(0.1, 0.65, -sin(TAU * around)) * smoothstep(0.75, 0.3, along)
				return pink.lightened(0.05).lerp(deep, 0.85 * rim).darkened(ALPINE._vanes(along, around, 0.13)), 0.36, turn * Vector3(0, 0.35, side), 30, 46)
		MOSSY._bird_leg(m, place.call(-0.01 + 0.03 * side, -0.07, side * 0.045), at + turn * Vector3(0.02 + 0.05 * side, 0, side * 0.055) + Vector3.UP * (0.045 - at.y), turn, Color("a5606a"), 0.0135)
	for i in 5:
		m.skin([place.call(-0.2, 0.0, (i - 2) * 0.012), place.call(-0.33 + 0.01 * absf(i - 2), -0.035, (i - 2) * 0.034)], [0.026, 0.03, 0.02], func(along: float, _around: float) -> Color: return Color("cc8f5a").darkened(0.1 * along), 0.3, turn * Vector3.UP, 10, 14)


static func _brown_pelican(m: FindMesh) -> void:
	_mud(m, Vector2(0.4, 0.34))
	MOSSY._billet(m, Vector3(0.0, -0.02, 0.0), Vector3(0.01, 0.42, 0.0), 0.115, 0.0, Color("8f8070"), 0.08)
	var grey := Color("7d736c")
	var white := Color("e6dcc4")
	var turn := Basis(Vector3.UP, -0.55)
	var at := Vector3(-0.03, 0.62, 0.0)
	var place := func(x: float, y: float, z: float) -> Vector3: return at + turn * Vector3(x, y, z)
	# The neck rests in a deep S, folded back on the shoulders.
	m.skin([place.call(-0.24, -0.06, 0), place.call(-0.12, 0.0, 0), place.call(0.03, 0.02, 0), place.call(0.135, 0.07, 0), place.call(0.14, 0.18, 0), place.call(0.07, 0.26, 0), place.call(0.085, 0.35, 0), place.call(0.15, 0.385, 0)],
		[0.035, 0.1, 0.142, 0.145, 0.13, 0.095, 0.066, 0.052, 0.047, 0.046, 0.048, 0.054, 0.048], func(along: float, around: float) -> Color:
			var body := grey.lerp(Color("5a4d48"), 0.7 * smoothstep(-0.2, 0.7, cos(TAU * around))).darkened(ALPINE._rows(along, around, 0.1))
			# Chestnut behind, white in front, and a straw-colored crown.
			var nape := Color("7d4a35").lerp(white, smoothstep(0.1, 0.5, cos(TAU * around)))
			return body.lerp(nape, smoothstep(0.43, 0.53, along)).lerp(Color("dcc07a"), smoothstep(0.88, 0.94, along)), 1.0, turn * Vector3.BACK, 44, 100)
	m.orb(place.call(0.168, 0.382, 0), Vector3(0.082, 0.05, 0.05), func(out: Vector3) -> Color: return Color("dcc07a").lerp(white, smoothstep(0.1, -0.4, out.y)), turn * Basis(Vector3.BACK, -0.5), 24)
	# The long bill lies on the breast, with the pouch folded below it.
	m.skin([place.call(0.19, 0.39, 0), place.call(0.29, 0.3, 0), place.call(0.385, 0.165, 0), place.call(0.408, 0.115, 0)], [0.036, 0.024, 0.019, 0.017, 0.009], func(along: float, _around: float) -> Color: return Color("b3a184").lerp(Color("a8653f"), smoothstep(0.35, 0.95, along)), 0.7, turn * Vector3(0.7, 0.7, 0), 18, 36)
	_plate(m, 36, 18, func(along: float, across: float) -> Vector3:
			var top := FindMesh._bend([place.call(0.185, 0.372, 0), place.call(0.28, 0.285, 0), place.call(0.385, 0.15, 0)], along)
			var deep := 0.07 * pow(maxf(sin(PI * pow(clampf(along, 0.0, 1.0), 0.8)), 0.0), 0.8)
			return top + turn * Vector3(-0.75, -0.66, 0) * deep * across, 0.0175, func(along: float, across: float, _top: bool) -> Color: return Color("6f5f50").lightened(0.1 * smoothstep(0.3, 0.9, sin(across * 22.0 + along * 5.0))))
	for side: float in [-1.0, 1.0]:
		_eye(m, place.call(0.185, 0.408, side * 0.044), 0.0135, Color("e0d2a8"), turn, side)
		m.skin([place.call(0.12, 0.05, side * 0.085), place.call(0.03, 0.035, side * 0.128), place.call(-0.13, -0.015, side * 0.112), place.call(-0.33, -0.095, side * 0.042)], [0.014, 0.05, 0.078, 0.094, 0.098, 0.092, 0.076, 0.05, 0.014], func(along: float, around: float) -> Color: return grey.lightened(0.09).lerp(Color("55494a"), smoothstep(0.62, 0.8, along)).darkened(ALPINE._vanes(along, around, 0.2) + ALPINE._rows(along, around, 0.08)), 0.36, turn * Vector3(0, 0.35, side), 30, 48)
		# Broad webbed feet on the post.
		m.limb([place.call(0.02, -0.1, side * 0.05), place.call(0.025, -0.19, side * 0.052)], [0.024, 0.018], Color("5f5a55"), Color("5f5a55"), 1.0, Vector3.BACK, 10, 8)
		_plate(m, 14, 20, func(along: float, across: float) -> Vector3:
				var v := across * 2.0 - 1.0
				return place.call(0.005 + 0.1 * along * (1.0 - 0.18 * absf(sin(v * PI))), -0.185 - 0.012 * along, side * 0.052 + v * lerpf(0.012, 0.048, along)), 0.007, func(_along: float, across: float, _top: bool) -> Color: return Color("5f5a55").darkened(0.14 * smoothstep(0.3, 0.9, sin(across * 20.0))))


static func _lined_seahorse(m: FindMesh) -> void:
	_mud(m, Vector2(0.42, 0.34))
	var root_line := _arch_line(Vector3(0.1, -0.02, 0.05), Vector3(-0.3, -0.02, -0.12), 0.66)
	_arch(m, Vector3(0.1, -0.02, 0.05), Vector3(-0.3, -0.02, -0.12), 0.66, 0.042)
	_arch(m, Vector3(-0.2, -0.02, 0.1), Vector3(0.24, -0.02, -0.2), 0.36, 0.032)
	for i in 6:
		_strap(m, Vector3(-0.3 + 0.12 * i, 0.02, -0.18 + 0.03 * (i % 3)), Vector3(-0.26 + 0.12 * i, 0.12 + 0.03 * (i % 2), -0.12), 0.05)
	var hue := Color("c3924e")
	var at := Vector3(0.16, 0.36, 0.13)
	var turn := Basis(Vector3.UP, -0.25)
	var place := func(x: float, y: float, z: float) -> Vector3: return at + turn * Vector3(x, y, z)
	# Rings of bone from the neck down to the tip of the tail, which is wound round the root.
	var line := [place.call(0.055, 0.2, 0), place.call(0.015, 0.165, 0), place.call(0.0, 0.1, 0), place.call(0.03, 0.02, 0), place.call(0.03, -0.06, 0)]
	for i in 8:
		var angle := 1.1 + 1.12 * i
		var high := 0.235 - 0.0165 * i
		var held := root_line[0] as Vector3
		for k in 60:
			var spot := FindMesh._bend(root_line, k / 200.0)
			if absf(spot.y - high) < absf(held.y - high):
				held = spot
		line.append(held + Vector3(cos(angle), 0.0, sin(angle)) * (0.066 - 0.0022 * i) + Vector3.UP * (high - held.y))
	m.skin(line, [0.034, 0.036, 0.05, 0.068, 0.058, 0.037, 0.028, 0.024, 0.021, 0.018, 0.0145, 0.011, 0.005], func(along: float, around: float) -> Color:
			var ring := smoothstep(0.15, 0.9, sin(along * 150.0))
			var lines := smoothstep(0.5, 0.9, sin(around * TAU * 5.0 + 3.0 * sin(along * 9.0)))
			return hue.lerp(CREAM, 0.4 * ring).darkened(0.24 * lines * smoothstep(0.55, 0.35, along)), 1.0, turn * Vector3.RIGHT, 24, 200)
	m.orb(place.call(0.075, 0.205, 0), Vector3(0.05, 0.042, 0.036), func(out: Vector3) -> Color: return hue.lerp(CREAM, 0.35 * smoothstep(0.3, 0.8, sin(out.x * 12.0 + out.y * 9.0))), turn, 20)
	m.limb([place.call(0.07, 0.204, 0), place.call(0.12, 0.192, 0), place.call(0.155, 0.18, 0), place.call(0.195, 0.17, 0)], [0.036, 0.025, 0.0145, 0.0115, 0.012, 0.0165], hue.lerp(CREAM, 0.15), hue.darkened(0.12), 1.0, Vector3.UP, 16, 24)
	# A small crown.
	for i in 5:
		var angle := TAU * i / 5.0
		m.spine(place.call(0.055 + 0.012 * cos(angle), 0.237, 0.012 * sin(angle)), turn * Vector3(0.4 * cos(angle) - 0.2, 1.0, 0.4 * sin(angle)).normalized(), 0.009, 0.036, hue.lightened(0.1))
	for side: float in [-1.0, 1.0]:
		_eye(m, place.call(0.092, 0.213, side * 0.028), 0.013, Color("e0d2a8"), turn, side)
	# The fin on its back, which drives it along.
	_plate(m, 18, 18, func(along: float, across: float) -> Vector3:
			var v := across * 2.0 - 1.0
			return place.call(-0.03 - 0.075 * along * sqrt(maxf(1.0 - 0.8 * v * v, 0.0)), 0.025 + v * lerpf(0.032, 0.046, along) + 0.004 * along * sin(v * 14.0), 0.0), 0.004, func(along: float, across: float, _top: bool) -> Color: return Color("c9a162").darkened(0.16 * smoothstep(0.2, 0.9, sin(across * 44.0)) + 0.1 * (1.0 - along)))


static func _manatee(m: FindMesh) -> void:
	m.ground(Vector2(0.64, 0.44), func(x: float, z: float) -> float: return 0.03 + 0.01 * sin(x * 9.0) * cos(z * 7.0),
		func(x: float, z: float) -> Color: return Color("a9996f").darkened(0.08 * sin(x * 17.0 + z * 13.0)), 14, 44)
	for i in 70:
		var angle := i * 2.4
		var far := sqrt((i + 0.5) / 70.0)
		var foot := Vector3(cos(angle) * 0.56 * far, 0.02, sin(angle) * 0.37 * far)
		var tall := 0.1 + 0.05 * sin(i * 1.9)
		m.limb([foot, foot + Vector3(0.01, tall * 0.6, 0.01), foot + Vector3(0.05, tall, 0.012 * sin(i))], [0.009, 0.009, 0.003], Color("55713f"), Color("7f9450"), 0.35, Vector3.BACK, 6, 9)
	var hide := Color("877f7c")
	var turn := Basis(Vector3.UP, -0.42) * Basis(Vector3.BACK, 0.1)
	var at := Vector3(-0.03, 0.37, 0.0)
	var place := func(x: float, y: float, z: float) -> Vector3: return at + turn * Vector3(x, y, z)
	var skin := func(along: float, around: float) -> Color:
		var folds := smoothstep(0.75, 0.95, sin(along * 95.0 + 1.5 * sin(around * 13.0)))
		var algae := smoothstep(0.35, 0.8, sin(along * 13.0 + 2.0 * sin(around * 9.0)) * cos(TAU * (around - 0.75)))
		return hide.darkened(0.1 * folds).lerp(Color("7c8460"), 0.42 * algae).lightened(0.09 * smoothstep(0.2, 0.9, sin(TAU * around)))
	# One great barrel from the tail to the drooping lip.
	m.skin([place.call(-0.33, -0.028, 0), place.call(-0.27, -0.016, 0), place.call(-0.2, 0.0, 0), place.call(0.0, 0.02, 0), place.call(0.18, 0.012, 0), place.call(0.3, -0.005, 0), place.call(0.39, -0.03, 0), place.call(0.435, -0.07, 0)],
		[0.05, 0.088, 0.116, 0.145, 0.168, 0.17, 0.156, 0.13, 0.108, 0.094, 0.082, 0.062], skin, 0.9, turn * Vector3.UP, 48, 100)
	# The soft, bristly muzzle.
	for side: float in [-1.0, 1.0]:
		m.lump(place.call(0.43, -0.062, side * 0.03), Vector3(0.048, 0.044, 0.042), hide.lightened(0.05), hide.lightened(0.1), 0.02, turn, 18)
		m.lump(place.call(0.452, -0.028, side * 0.02), Vector3(0.011, 0.007, 0.0075), Color("4d4648"), Color("4d4648"), 0.0, turn, 8)
		for i in 7:
			m.spine(place.call(0.46 - 0.004 * i, -0.055 - 0.008 * (i % 3), side * (0.02 + 0.006 * i)), turn * Vector3(1.0, -0.3 + 0.1 * (i % 3), side * (0.3 + 0.1 * i)).normalized(), 0.0018, 0.022, BONE)
		m.lump(place.call(0.352, 0.02, side * 0.087), Vector3(0.0165, 0.0165, 0.01), INK, INK, 0.0, turn, 10)
		# Flippers with three nails, from a thick shoulder behind the head.
		m.skin([place.call(0.245, -0.02, side * 0.06), place.call(0.225, -0.115, side * 0.115), place.call(0.18, -0.2, side * 0.15), place.call(0.135, -0.265, side * 0.17)], [0.05, 0.053, 0.05, 0.053, 0.058, 0.055, 0.036], func(along: float, around: float) -> Color: return hide.darkened(0.04 + 0.05 * sin(along * 26.0 + sin(around * TAU))), 0.42, turn * Vector3(0.1, 0.45, side).normalized(), 22, 36)
		for i in 3:
			m.lump(place.call(0.106 + 0.026 * i, -0.268 - 0.006 * i, side * (0.172 + 0.002 * i)), Vector3(0.0085, 0.0125, 0.0075), BONE.lerp(hide, 0.35), BONE.lerp(hide, 0.35), 0.0, turn, 8)
	# The body flattens slowly into a round paddle.
	m.surface(46, 48, func(along: float, around: float) -> Vector3:
			var x := lerpf(-0.2, -0.66, along)
			var wide := lerpf(0.136, 0.07, smoothstep(0.0, 0.42, along)) + 0.092 * smoothstep(0.36, 0.72, along)
			wide *= sqrt(maxf(1.0 - pow(maxf(along - 0.7, 0.0) / 0.3, 2.0), 0.0))
			var thick := lerpf(0.121, 0.02, smoothstep(0.0, 0.62, along)) * sqrt(maxf(1.0 - pow(maxf(along - 0.85, 0.0) / 0.15, 2.0), 0.0))
			var middle := lerpf(0.0, -0.06, smoothstep(0.0, 0.5, along)) - 0.03 * along * along
			return place.call(x, middle - sin(TAU * around) * thick, cos(TAU * around) * wide),
		func(along: float, around: float) -> Color: return (skin.call((lerpf(-0.2, -0.66, along) + 0.33) / 0.455, around) as Color).darkened(0.07 * smoothstep(0.3, 0.9, sin(cos(TAU * around) * 15.0)) * smoothstep(0.45, 0.7, along)))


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


## Stingless bees at the wax door of their log.
static func _melipona(m: FindMesh) -> void:
	MOSSY._forest_floor(m, Vector2(0.5, 0.34), 0.5)
	for side: float in [-1.0, 1.0]:
		for lean: float in [-1.0, 1.0]:
			m.limb([Vector3(side * 0.28, -0.02, lean * 0.15), Vector3(side * 0.28, 0.24, -lean * 0.06)], [0.026, 0.022], POST_WOOD, POST_WOOD.lightened(0.05), 1.0, Vector3.BACK, 10, 10)
	MOSSY._billet(m, Vector3(-0.42, 0.33, 0.0), Vector3(0.42, 0.34, 0.0), 0.155, 0.2, Color("8a6a4c"), 0.05)
	var door := Vector3(0.02, 0.34, 0.15)
	var wax := Color("c69a55")
	# A trumpet of wax and resin.
	m.turned(door, _facing(Vector3(0.0, 0.12, 1.0).normalized()), [Vector2(0.075, -0.02), Vector2(0.055, 0.008), Vector2(0.036, 0.03), Vector2(0.034, 0.06), Vector2(0.05, 0.086), Vector2(0.046, 0.09), Vector2(0.026, 0.062), Vector2(0.022, 0.03), Vector2(0.0, 0.01)],
		[wax.darkened(0.2), wax.darkened(0.08), wax, wax.lightened(0.05), wax.lightened(0.16), wax.lightened(0.1), Color("6b4a30"), Color("4f3527"), Color("453025")], func(along: float, around: float) -> Vector2: return Vector2(1.0 + 0.07 * sin(TAU * around * 5.0 + along * 6.0), 0.0), 36)
	for bee: Array in [[Vector3(-0.17, 0.45, 0.158), 0.4, 0.55, false], [Vector3(0.175, 0.385, 0.158), 2.5, 0.2, false], [Vector3(-0.1, 0.24, 0.24), -0.4, 0.0, true], [Vector3(0.24, 0.56, 0.12), 3.6, 0.0, true]]:
		_small_bee(m, bee[0], Basis(Vector3.RIGHT, bee[2] + (0.5 if not bee[3] else 0.0)) * Basis(Vector3.UP, bee[1]), 1.25, bee[3])


static func _small_bee(m: FindMesh, at: Vector3, turn: Basis, size: float, flies: bool) -> void:
	var place := func(x: float, y: float, z: float) -> Vector3: return at + turn * Vector3(x, y, z) * size
	var amber := Color("c8954a")
	var dark := Color("4d3d38")
	m.skin([place.call(-0.075, -0.012, 0), place.call(-0.045, 0.0, 0), place.call(-0.012, 0.004, 0)], [0.006 * size, 0.023 * size, 0.027 * size, 0.017 * size], func(along: float, _around: float) -> Color: return amber.lerp(dark, smoothstep(0.1, 0.6, sin(along * 24.0 + 0.6))), 0.9, turn * Vector3.UP, 20, 40)
	m.lump(place.call(0.008, 0.006, 0), Vector3(0.026, 0.024, 0.025) * size, dark, Color("a07a4a"), 0.03, turn, 16)
	m.lump(place.call(0.04, 0.0, 0), Vector3(0.016, 0.02, 0.022) * size, dark, dark.lightened(0.06), 0.0, turn, 14)
	m.lump(place.call(0.0515, -0.005, 0), Vector3(0.0065, 0.0105, 0.0085) * size, Color("cbb27c"), Color("cbb27c"), 0.0, turn, 12)
	for side: float in [-1.0, 1.0]:
		m.lump(place.call(0.044, 0.003, side * 0.0165), Vector3(0.0105, 0.0155, 0.0075) * size, Color("6e4a3c"), Color("8a6350"), 0.0, turn, 12)
		m.limb([place.call(0.05, 0.01, side * 0.007), place.call(0.066, 0.018, side * 0.014), place.call(0.078, 0.006, side * 0.018)], [0.0028 * size, 0.0024 * size, 0.0024 * size], dark, dark, 1.0, turn * Vector3.UP, 6, 10)
		var wing: Array = [place.call(0.008, 0.024, side * 0.012), place.call(-0.02, 0.05, side * 0.045), place.call(-0.045, 0.066, side * 0.085)] if flies else [place.call(0.008, 0.026, side * 0.008), place.call(-0.035, 0.034, side * 0.018), place.call(-0.085, 0.026, side * 0.024)]
		m.skin(wing, [0.006 * size, 0.017 * size, 0.018 * size, 0.008 * size], func(along: float, around: float) -> Color: return Color("c9bda6").darkened(0.14 * smoothstep(0.7, 0.95, sin(around * TAU * 4.0 + along * 4.0))), 0.12, turn * Vector3.UP, 14, 16)
		for i in 3:
			m.limb([place.call(0.018 - 0.014 * i, -0.012, side * 0.014), place.call(0.022 - 0.02 * i, -0.012, side * 0.035), place.call(0.022 - 0.024 * i, -0.03, side * 0.038)], [0.004 * size, 0.0035 * size, 0.0024 * size], dark, dark, 1.0, turn * Vector3.UP, 6, 10)


## Holds on to its tree with both arms, and looks round.
static func _sloth(m: FindMesh) -> void:
	MOSSY._forest_floor(m, Vector2(0.42, 0.36), 0.5)
	m.skin([Vector3(-0.04, -0.02, -0.1), Vector3(-0.02, 0.4, -0.12), Vector3(0.0, 0.8, -0.1), Vector3(0.02, 1.24, -0.1)], [0.155, 0.12, 0.11, 0.105, 0.09], func(along: float, around: float) -> Color: return Color("8a6548").darkened(0.12 * smoothstep(0.1, 0.9, sin(around * TAU * 6.0 + 2.0 * sin(along * 12.0)))).lerp(MOSSY.MOSS, 0.5 * smoothstep(0.2, 0.7, sin(along * 9.0 + 2.0 * cos(around * TAU)))), 1.0, Vector3.BACK, 30, 40)
	m.limb([Vector3(0.0, 1.06, -0.12), Vector3(0.14, 1.14, -0.16), Vector3(0.29, 1.19, -0.22)], [0.05, 0.036, 0.018], Color("8a6548"), Color("967256"), 1.0, Vector3.UP, 14, 16)
	for i in 5:
		m.leaf(Vector3(0.1 + 0.045 * i, 1.12 + 0.017 * i, -0.15 - 0.018 * i), 0.4 + 1.9 * i, 0.4, -0.2, 0.23, 0.12, [0.3, 0.85, 1.0, 0.8, 0.45, 0.05], LEAF.darkened(0.04 * (i % 3)), {"cup": 0.2, "sway": 0.0, "healthy": 0.0})
	var fur := Color("8f7050")
	var pale := Color("cdb48c")
	var strands := func(along: float, around: float) -> Color:
		var hair := 0.13 * smoothstep(-0.2, 0.9, sin(around * TAU * 11.0 + 2.5 * sin(along * 15.0)))
		var algae := smoothstep(0.2, 0.75, sin(along * 11.0 + 1.0) * cos(around * TAU * 2.0 + 0.6))
		return fur.darkened(hair).lerp(Color("85905c"), 0.45 * algae)
	# A long soft body against the trunk, with the head turned to look out.
	m.skin([Vector3(0.0, 0.2, 0.05), Vector3(0.0, 0.3, 0.075), Vector3(0.0, 0.46, 0.085), Vector3(0.005, 0.62, 0.075), Vector3(0.02, 0.72, 0.08), Vector3(0.03, 0.79, 0.095)], [0.06, 0.13, 0.152, 0.148, 0.136, 0.124, 0.11, 0.1], strands, 0.92, Vector3.BACK, 48, 70)
	var turn := Basis(Vector3.UP, 0.32) * Basis(Vector3.BACK, 0.16)
	var at := Vector3(0.035, 0.81, 0.115)
	var place := func(x: float, y: float, z: float) -> Vector3: return at + turn * Vector3(x, y, z)
	var way := func(down: float, around: float) -> Vector3: return Vector3(sin(PI * down) * cos(TAU * around), cos(PI * down), sin(PI * down) * sin(TAU * around))
	# A flat face with full cheeks, and fur that runs on into the shoulders.
	m.surface(44, 60, func(down: float, around: float) -> Vector3:
			var out: Vector3 = way.call(down, around)
			var deep := out.z if out.z < 0.45 else 0.45 + (out.z - 0.45) * 0.66
			var cheeks := 1.0 + 0.16 * smoothstep(0.3, -0.45, out.y) * smoothstep(0.8, 0.2, out.z)
			return place.call(out.x * 0.106 * cheeks, out.y * 0.1, deep * 0.098),
		func(down: float, around: float) -> Color:
			var out: Vector3 = way.call(down, around)
			# A pale face with a dark stripe through each eye.
			var face := smoothstep(0.22, 0.42, out.z + 0.12 * sin(out.x * 3.0) * out.y)
			var stripe := smoothstep(0.17, 0.1, absf(out.y - 0.08 + 0.42 * (absf(out.x) - 0.34))) * smoothstep(0.17, 0.26, absf(out.x)) * smoothstep(0.93, 0.8, absf(out.x))
			var hair := 0.1 * smoothstep(0.0, 0.9, sin(atan2(out.y, out.x) * 17.0)) * (1.0 - face)
			return fur.darkened(hair).lerp(pale, face).lerp(Color("5d4b40"), 0.9 * stripe * face))
	m.lump(place.call(0.0, -0.026, 0.066), Vector3(0.05, 0.038, 0.037), pale, pale, 0.0, turn, 18)
	m.lump(place.call(0.0, -0.012, 0.0995), Vector3(0.0165, 0.0115, 0.008), INK, INK, 0.0, turn, 10)
	# The mouth lies on the muzzle.
	var smile := []
	for i in 5:
		var x := (i - 2) * 0.0165
		var y := -0.045 + 0.0085 * pow((i - 2) / 2.0, 2.0)
		smile.append(place.call(x, y, 0.0658 + 0.037 * sqrt(maxf(1.0 - pow(x / 0.05, 2.0) - pow((y + 0.026) / 0.038, 2.0), 0.0))))
	m.limb(smile, [0.0022, 0.003, 0.0022], Color("5d4b40"), Color("5d4b40"), 1.0, Vector3.UP, 6, 24)
	for side: float in [-1.0, 1.0]:
		m.lump(place.call(side * 0.04, 0.012, 0.0765), Vector3(0.0125, 0.0125, 0.008), INK, INK, 0.0, turn, 10)
		# Long arms reach round the trunk, and end in three claws.
		m.skin([Vector3(side * 0.075, 0.64, 0.07), Vector3(side * 0.18, 0.7, 0.055), Vector3(side * 0.205, 0.85, -0.03), Vector3(side * 0.17, 0.98, -0.07), Vector3(side * 0.112, 1.05, -0.04)], [0.06, 0.06, 0.052, 0.044, 0.038, 0.033, 0.029], strands, 1.0, Vector3.UP, 26, 40)
		m.skin([Vector3(side * 0.07, 0.3, 0.09), Vector3(side * 0.195, 0.34, 0.075), Vector3(side * 0.205, 0.25, -0.005), Vector3(side * 0.135, 0.18, 0.015)], [0.062, 0.063, 0.05, 0.038, 0.03], strands, 1.0, Vector3.UP, 26, 40)
		# The claws are long hooks that lie on the bark.
		for i in 3:
			for paw: Array in [[1.05, 0.094, -0.1, -0.04, 0.106], [0.178, 0.146, -0.105, 0.012, 0.128]]:
				var claw := [Vector3(side * paw[4], paw[0] + (i - 1) * 0.019, paw[3])]
				for k in 4:
					var around := 0.72 - 0.21 * k
					claw.append(Vector3(side * sin(around) * (paw[1] + 0.007), paw[0] + (i - 1) * 0.021 - 0.004 * k * k, paw[2] + cos(around) * (paw[1] + 0.007 + (0.006 if k == 1 else 0.0))))
				m.limb(claw, [0.0125, 0.0115, 0.0095, 0.0065, 0.002], BONE, BONE.darkened(0.12), 1.0, Vector3.UP, 9, 24)


static func _red_eyed_frog(m: FindMesh) -> void:
	MOSSY._forest_floor(m, Vector2(0.36, 0.3), 0.5)
	# Broad leaves of a heliconia hold it up.
	for leaf: Array in [[0.4, 0.66, 0.66], [2.2, 0.78, 0.7], [4.1, 0.74, 0.76], [5.4, 0.52, 0.6]]:
		m.leaf(Vector3(0, 0.03, -0.04), leaf[0], 1.25, 0.02, leaf[1], 0.24, [0.16, 0.5, 0.95, 1.0, 0.85, 0.5, 0.05], LEAF.darkened(0.08), {"sway": 0.0, "healthy": 0.0, "cup": 0.2})
	var green := Color("7fa84a")
	var pale := Color("e2d9b8")
	var blue := Color("4f74a0")
	var orange := Color("d58343")
	var turn := Basis(Vector3.UP, -0.66) * Basis(Vector3.BACK, 0.03)
	var at := Vector3(0.18, 0.482, 0.148)
	var place := func(x: float, y: float, z: float) -> Vector3: return at + turn * Vector3(x, y, z)
	m.limb([Vector3(0.02, 0.03, 0.0), Vector3(0.09, 0.26, 0.06), Vector3(0.18, 0.43, 0.13)], [0.024, 0.02, 0.014], LEAF.lightened(0.12), LEAF.lightened(0.08), 1.0, Vector3.BACK, 9, 14)
	m.leaf(Vector3(0.04, 0.395, 0.06), 0.62, 0.3, -0.4, 0.6, 0.44, [0.62, 0.95, 1.0, 0.98, 0.72, 0.06], LEAF, {"sway": 0.0, "healthy": 0.0, "cup": 0.12})
	m.skin([place.call(-0.135, 0.0, 0), place.call(-0.04, 0.035, 0), place.call(0.07, 0.065, 0), place.call(0.16, 0.07, 0)], [0.028, 0.06, 0.07, 0.07, 0.066, 0.058, 0.026],
		func(along: float, around: float) -> Color:
			var off := absf(fposmod(around, 1.0) - 0.75) * 2.0
			# Blue flanks with cream bars.
			var flank := smoothstep(0.4, 0.46, off) * smoothstep(0.66, 0.6, off) * smoothstep(0.12, 0.2, along) * smoothstep(0.68, 0.6, along)
			var bars := smoothstep(0.35, 0.75, sin(along * 48.0))
			return green.lerp(pale, smoothstep(0.58, 0.66, off)).lerp(blue.lerp(pale, bars), flank), 0.86, turn * Vector3.UP, 48, 72)
	for side: float in [-1.0, 1.0]:
		m.lump(place.call(0.108, 0.105, side * 0.044), Vector3(0.037, 0.034, 0.029), green, green.lightened(0.04), 0.0, turn, 14)
		m.lump(place.call(0.117, 0.111, side * 0.06), Vector3(0.0255, 0.0255, 0.018), Color("b8392e"), Color("c04234"), 0.0, turn, 12)
		m.lump(place.call(0.12, 0.111, side * 0.0725), Vector3(0.0055, 0.0185, 0.0065), INK, INK, 0.0, turn, 9)
		m.skin([place.call(-0.1, 0.01, side * 0.04), place.call(-0.02, 0.032, side * 0.095), place.call(0.05, 0.005, side * 0.112)], [0.028, 0.033, 0.022], func(_along: float, around: float) -> Color: return green.lerp(blue, smoothstep(0.1, 0.6, sin(TAU * around))), 1.0, Vector3.UP, 14, 18)
		m.limb([place.call(0.05, 0.005, side * 0.112), place.call(-0.045, -0.018, side * 0.126), place.call(-0.075, -0.036, side * 0.1)], [0.02, 0.0165, 0.011], green, orange, 1.0, Vector3.UP, 11, 16)
		m.limb([place.call(0.08, 0.035, side * 0.035), place.call(0.105, 0.012, side * 0.078), place.call(0.135, -0.038, side * 0.082)], [0.017, 0.0185, 0.011], green, orange, 1.0, Vector3.BACK, 11, 14)
		for toe in 4:
			for foot: Array in [[place.call(-0.075, -0.038, side * 0.1), place.call(0.0 - 0.021 * toe, -0.043, side * (0.126 + 0.009 * toe))], [place.call(0.135, -0.04, side * 0.082), place.call(0.187 - 0.014 * absf(toe - 1.5), -0.048, side * (0.042 + 0.025 * toe))]]:
				m.limb([foot[0], foot[1]], [0.0085, 0.0058], orange, orange, 1.0, Vector3.UP, 7)
				m.lump(foot[1], Vector3(0.0125, 0.007, 0.0125), orange.lightened(0.08), orange.lightened(0.12), 0.0, Basis.IDENTITY, 8)


static func _keel_toucan(m: FindMesh) -> void:
	MOSSY._forest_floor(m, Vector2(0.44, 0.36), 0.6)
	MOSSY._billet(m, Vector3(-0.02, -0.02, -0.02), Vector3(0.0, 0.36, 0.0), 0.15, 0.4, Color("8a6f56"), 0.12)
	var black := Color("443a42")
	var yellow := Color("dfc452")
	var turn := Basis(Vector3.UP, -0.5) * Basis(Vector3.BACK, 0.18)
	var size := 1.12
	var place := ALPINE._perched(m, Vector3(-0.05, 0.545, 0.0), turn, size, func(along: float, around: float) -> Color:
			var front := smoothstep(0.05, 0.45, sin(TAU * around)) * smoothstep(0.6, 0.68, along)
			var vent := smoothstep(0.2, 0.6, sin(TAU * around)) * smoothstep(0.19, 0.13, along)
			var band := smoothstep(0.05, 0.45, sin(TAU * around)) * smoothstep(0.57, 0.6, along) * smoothstep(0.67, 0.64, along)
			return black.lerp(yellow, front).lerp(Color("b8443a"), maxf(vent, band)).darkened(ALPINE._rows(along, around, 0.07) * (1.0 - front)),
		func(out: Vector3) -> Color:
			var cheek := smoothstep(0.35, 0.12, out.y) * smoothstep(-0.55, -0.2, out.x)
			var bare := smoothstep(0.4, 0.3, Vector2(out.x - 0.42, (out.y - 0.22) * 1.1).length()) * smoothstep(0.45, 0.6, absf(out.z))
			return black.lerp(yellow, cheek).lerp(Color("93ab62"), bare),
		func(along: float, around: float) -> Color: return black.lightened(0.05).darkened(ALPINE._vanes(along, around)), black, 0.17, INK, 0.05, 0.0, 0.98)
	# The bill is as long as its body, but light: green, with a red tip and an orange side.
	var spine := [place.call(0.24, 0.202, 0), place.call(0.36, 0.232, 0), place.call(0.48, 0.21, 0), place.call(0.575, 0.135, 0)]
	m.skin(spine, [0.066 * size, 0.07 * size, 0.066 * size, 0.052 * size, 0.016 * size], func(along: float, around: float) -> Color:
			var up := -cos(TAU * around)
			var color := Color("84a052").lerp(Color("d98a3f"), smoothstep(0.38, 0.22, absf(up - 0.18)) * smoothstep(0.62, 0.45, along))
			color = color.lerp(Color("7fa9ae"), smoothstep(-0.32, -0.42, up) * smoothstep(0.8, 0.65, along))
			color = color.lerp(Color("b8443a"), smoothstep(0.76, 0.86, along)).lerp(black, smoothstep(0.045, 0.03, along))
			# The line where the two halves meet.
			return color.darkened(0.45 * smoothstep(0.07, 0.03, absf(up + 0.35))), 0.56, turn * Vector3.BACK, 40, 60)
	for side: float in [-1.0, 1.0]:
		m.lump(place.call(0.238, 0.216, side * 0.07), Vector3.ONE * 0.0165 * size, INK, INK, 0.0, Basis.IDENTITY, 10)
		MOSSY._bird_leg(m, place.call(0.02, -0.095, side * 0.05), Vector3(0.0, 0.355, 0.03) + Vector3(-0.48, 0.0, 0.88) * side * 0.055, turn, Color("6f8a93"), 0.0145)


static func _blue_morpho(m: FindMesh) -> void:
	MOSSY._forest_floor(m, Vector2(0.44, 0.36), 0.5)
	# A fallen mango, split and sweet.
	m.orb(Vector3(0.04, 0.12, 0.0), Vector3(0.2, 0.125, 0.14), func(out: Vector3) -> Color:
			return Color("cf8a3f").lerp(Color("b5533c"), smoothstep(-0.2, 0.6, out.x * -0.7 + out.y * 0.5)).lerp(Color("8f9a4c"), smoothstep(0.5, 0.9, -out.x)).lightened(0.05 * sin(out.x * 5.0 + out.z * 7.0)), Basis(Vector3.BACK, 0.1), 32)
	m.limb([Vector3(-0.15, 0.13, 0.0), Vector3(-0.17, 0.138, 0.002), Vector3(-0.185, 0.15, 0.005)], [0.016, 0.0125, 0.0115], OAK, OAK, 1.0, Vector3.BACK, 8, 10)
	for i in 2:
		m.leaf(Vector3(-0.27 + 0.3 * i, 0.062, 0.02 + 0.2 * i), [1.25, 0.12][i], 0.05, -0.1, 0.24, 0.11, [0.14, 0.42, 0.66, 0.84, 0.95, 1.0, 0.97, 0.88, 0.74, 0.56, 0.34, 0.04], [Color("8a6a40"), LEAF][i], {"cup": 0.2, "sway": 0.0, "healthy": 0.0})
	var at := Vector3(0.04, 0.29, 0.01)
	var ahead := Vector3(-0.2, 0.46, -0.86).normalized()
	var side := Vector3(1.0, 0.04, -0.2).normalized()
	side = (side - ahead * side.dot(ahead)).normalized()
	var over := side.cross(ahead).normalized()
	var blue := Color("4a7fc0")
	var dark := Color("40363c")
	for hand: float in [-1.0, 1.0]:
		for pair in 2:
			var fore := pair == 0
			var way := (side * hand + ahead * (0.5 if fore else -0.55) + over * 0.3).normalized()
			var chord := (over.cross(way)).normalized() * hand
			var long := 0.36 if fore else 0.28
			m.surface(76, 100, func(along: float, around: float) -> Vector3:
					var wide := (0.125 if fore else 0.14) * pow(maxf(sin(PI * clampf(0.05 + 0.9 * pow(along, 0.8), 0.0, 1.0)), 0.0), 0.62) * sqrt(1.0 - 0.98 * pow(maxf(along - 0.86, 0.0) / 0.14, 2.0))
					return at + ahead * (0.03 if fore else -0.02) + way * long * along + chord * cos(TAU * around) * wide + over * (sin(TAU * around) * 0.0038 * (1.2 - along) + 0.02 * sin(PI * along)),
				func(along: float, around: float) -> Color:
					var across := cos(TAU * around)
					var rim := maxf(smoothstep(0.78, 0.86, along + 0.05 * absf(across)), smoothstep(0.84, 0.93, absf(across)) * smoothstep(0.25, 0.4, along))
					var veins := smoothstep(0.88, 0.99, absf(sin(across * 6.0 + along * 1.5)))
					var sheen := smoothstep(-0.3, 0.9, sin(along * 5.0 + across * 1.6))
					var dots := smoothstep(0.75, 0.95, sin(across * 11.0 + 0.5)) * smoothstep(0.035, 0.018, absf(along - 0.91))
					return blue.lightened(0.14 * sheen).darkened(0.12 * veins + 0.25 * smoothstep(0.2, 0.0, along)).lerp(dark, rim).lerp(CREAM, 0.8 * dots))
	m.skin([at + ahead * 0.09, at + ahead * 0.02, at - ahead * 0.08, at - ahead * 0.135], [0.016, 0.025, 0.022, 0.018, 0.015, 0.008], func(along: float, _around: float) -> Color: return Color("5b4d4a").darkened(0.1 * sin(along * 40.0)), 1.0, over, 16, 34)
	for hand: float in [-1.0, 1.0]:
		m.lump(at + ahead * 0.095 + side * hand * 0.013, Vector3.ONE * 0.0095, INK, INK, 0.0, Basis.IDENTITY, 8)
		m.limb([at + ahead * 0.098 + side * hand * 0.006, at + ahead * 0.17 + side * hand * 0.05 + over * 0.03, at + ahead * 0.21 + side * hand * 0.07 + over * 0.035], [0.003, 0.0026, 0.0065], INK, INK, 1.0, Vector3.UP, 6, 12)
		for leg in 2:
			m.limb([at + ahead * (0.03 - 0.03 * leg) - over * 0.013, at + ahead * (0.03 - 0.04 * leg) + side * hand * 0.035 - over * 0.03, at + side * hand * 0.03 - over * 0.06], [0.004, 0.0035, 0.0025], INK, INK, 1.0, Vector3.UP, 6, 8)
