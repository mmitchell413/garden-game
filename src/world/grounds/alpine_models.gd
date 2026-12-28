extends "res://src/world/find_model.gd"
## What lives in the high meadow, on the scree slope and by the mountain lake of Alpine Ledge,
## and the cairn and the cleft that belong to them.

const PRAIRIE := preload("res://src/world/grounds/prairie_models.gd")
const MOSSY := preload("res://src/world/grounds/mossy_models.gd")
const SNOW := Color("c8bfc8")
const SNOW_SHADE := Color("8a8aa8")
const TURF := Color("7d8a52")
const EARTH := Color("7a6650")
const SLATE := Color("7a7277")
const PALE_STONE := Color("9a8f90")
const RUST := Color("a9714a")


## Builds one model, or answers that it knows none by that name.
static func add(id: String, root: Node3D, m: FindMesh) -> bool:
	match id:
		"soldanella":
			_soldanella(m)
		"snow_crocus":
			_snow_crocus(m)
		"mountain_avens":
			_mountain_avens(m, false)
		"avens_seed":
			_mountain_avens(m, true)
		"ermine_tracks":
			_ermine_tracks(m)
		"ptarmigan_tracks":
			_ptarmigan_tracks(m)
		"houseleek":
			_houseleek(m)
		"purple_saxifrage":
			_purple_saxifrage(m)
		"alpine_toadflax":
			_alpine_toadflax(m)
		"cotton_grass":
			_cotton_grass(m)
		"ice_bubbles":
			_ice_bubbles(m)
		"frost_flowers":
			_frost_flowers(m)
		"stone_heap":
			_stone_heap(m)
		"cone_heap":
			_cone_heap(m)
		"crystal_cleft":
			_crystal_cleft(m, true)
		"empty_cleft":
			_crystal_cleft(m, false)
		"skipping_stones":
			_skipping_stones(m)
		_:
			return false
	return true


# --- Shared -----------------------------------------------------------------------------------

static func _turf(m: FindMesh, size: Vector2, green := 0.75) -> void:
	m.ground(size, func(x: float, z: float) -> float: return 0.05 + 0.013 * sin(x * 10.0) * cos(z * 9.0),
		func(x: float, z: float) -> Color: return EARTH.lerp(TURF, green * smoothstep(-0.5, 0.4, sin(x * 8.0 + 2.0 * sin(z * 7.0)) + 0.4 * sin(z * 16.0))).darkened(0.05 * sin(x * 29.0 + z * 25.0)), 16, 44, 0.13, true)


## Snow that lies over the turf, and is gone where "bare" answers 1.
static func _snowy_ground(m: FindMesh, size: Vector2, bare := Callable(), thick := 0.05) -> void:
	var open := func(x: float, z: float) -> float: return bare.call(x, z) if bare.is_valid() else 0.0
	m.ground(size, func(x: float, z: float) -> float: return 0.05 + thick * (1.0 - smoothstep(0.15, 0.6, open.call(x, z))) + 0.012 * sin(x * 7.0 + z * 4.0),
		func(x: float, z: float) -> Color:
			var bald: float = smoothstep(0.3, 0.65, open.call(x, z))
			var snow := SNOW.lerp(SNOW_SHADE, 0.35 * smoothstep(0.02, 0.3, open.call(x, z)) + 0.05 * sin(x * 19.0 + z * 13.0))
			return snow.lerp(EARTH.lerp(TURF, 0.5 + 0.4 * sin(x * 21.0 + z * 17.0)), bald), 30, 60)


## A rounded stone with a soft grain, and lichen on its upper side.
static func _stone(m: FindMesh, at: Vector3, size: Vector3, color := PALE_STONE, lichen := 0.5, turn := Basis.IDENTITY) -> void:
	var seeded := at.x * 23.0 + at.z * 31.0 + at.y * 11.0
	var way := func(down: float, around: float) -> Vector3: return Vector3(sin(PI * down) * cos(TAU * around), cos(PI * down), sin(PI * down) * sin(TAU * around))
	m.surface(24, 34, func(down: float, around: float) -> Vector3:
			var out: Vector3 = way.call(down, around)
			# Flattened faces with worn edges.
			var blocky := pow(pow(absf(out.x), 3.2) + pow(absf(out.y), 3.2) + pow(absf(out.z), 3.2), -1.0 / 3.2)
			return at + turn * (out * lerpf(1.0, blocky, 0.62) * size * (1.0 + 0.11 * FindMesh._wander(out * 1.3, seeded))),
		func(down: float, around: float) -> Color:
			var out: Vector3 = way.call(down, around)
			var grain := 0.05 * sin(out.y * 17.0 + 2.0 * sin(out.x * 5.0 + seeded))
			var spots := sin(out.x * 9.0 + seeded) * sin(out.z * 8.0 - seeded) + 0.35 * sin(out.x * 23.0 + out.z * 19.0)
			return color.darkened(0.16 * smoothstep(0.2, -0.8, out.y) + grain).lerp(Color("a7a45a") if fposmod(seeded, 2.0) > 1.0 else Color("c08a4a"), lichen * smoothstep(0.45, 0.85, spots) * smoothstep(-0.1, 0.5, out.y)))


## A heap of loose stones round the foot of something.
static func _rubble(m: FindMesh, count: int, radius: Vector2, size: float, clear := 0.0) -> void:
	for i in count:
		var angle := i * 2.4
		var far := lerpf(clear, 1.0, sqrt((i + 0.7) / count))
		var girth := size * (0.65 + 0.5 * fposmod(i * 0.618, 1.0))
		_stone(m, Vector3(cos(angle) * radius.x * far, girth * 0.34, sin(angle) * radius.y * far), Vector3(1.15, 0.62, 0.9) * girth, PALE_STONE.lerp(SLATE, fposmod(i * 0.41, 1.0)), 0.3, Basis(Vector3.UP, i * 1.3) * Basis(Vector3.BACK, 0.25 * sin(i * 2.0)))


## The soft rows of a bird's body feathers, as a small darkening.
static func _rows(along: float, around: float, strength := 0.08) -> float:
	return strength * smoothstep(0.25, 0.9, sin(along * 62.0 + PI * floorf(around * 12.0)) * cos(around * TAU * 6.0))


## Long flight feathers that lie over one another along a folded wing.
static func _vanes(along: float, around: float, strength := 0.16) -> float:
	return strength * smoothstep(0.35, 0.9, sin(around * TAU * 6.0 + along * 5.0)) * smoothstep(0.28, 0.6, along)


# --- The high meadow --------------------------------------------------------------------------

## Snowbells come up through the last of the snow, each in a hole that it has melted.
static func _soldanella(m: FindMesh) -> void:
	var feet: Array[Vector2] = [Vector2(-0.17, 0.05), Vector2(0.05, 0.13), Vector2(0.2, -0.04), Vector2(-0.02, -0.12)]
	_snowy_ground(m, Vector2(0.46, 0.38), func(x: float, z: float) -> float:
		var near := 0.0
		for foot in feet:
			near = maxf(near, 1.0 - smoothstep(0.045, 0.15, Vector2(x, z).distance_to(foot)))
		return near, 0.065)
	for i in feet.size():
		var foot := Vector3(feet[i].x, 0.045, feet[i].y)
		for k in 3:
			# Round leathery leaves lie flat in the hole.
			m.leaf(foot, k * 2.1 + i, 0.55, -0.3, 0.09, 0.08, [0.2, 0.75, 1.0, 0.95, 0.4], DARK_LEAF, {"sway": 0.0, "healthy": 0.0})
		for k in 2 if i < 3 else 1:
			var out := Vector3(cos(i * 1.9 + k * 2.6), 0, sin(i * 1.9 + k * 2.6))
			var top := foot + out * (0.05 + 0.03 * k) + Vector3.UP * (0.36 - 0.055 * i - 0.09 * k)
			m.limb([foot, foot.lerp(top, 0.6) + out * 0.01, top, top + out * 0.045 - Vector3.UP * 0.012], [0.011, 0.009, 0.008, 0.007], Color("8c5a50"), Color("7f6a55"), 1.0, Vector3.BACK, 8, 16)
			_snowbell(m, top + out * 0.045 - Vector3.UP * 0.01, (out * 0.55 - Vector3.UP).normalized(), 0.115 - 0.01 * i, i * 1.3 + k)


## A nodding bell with a deeply fringed rim. "face" is where it opens.
static func _snowbell(m: FindMesh, at: Vector3, face: Vector3, size: float, seeded: float) -> void:
	var turn := _facing(face)
	var violet := Color("8f7bb5")
	m.lump(at, Vector3(0.155, 0.14, 0.155) * size, Color("6f5a48"), Color("6f5a48"), 0.0, turn, 9)
	for layer in 2:
		m.surface(18, 90, func(along: float, around: float) -> Vector3:
				var angle := TAU * around + seeded
				# Fifteen or so thin tongues end each bell.
				var tongue := 0.5 + 0.5 * sin(angle * 15.0)
				var reach := along * lerpf(1.0, lerpf(0.7, 1.06, smoothstep(0.25, 0.6, tongue)), smoothstep(0.55, 0.9, along))
				var wide := (0.14 + 0.38 * sin(minf(reach * 1.5, 1.45)) + 0.2 * smoothstep(0.65, 1.05, reach)) * size - layer * 0.02 * size
				return at + turn * Vector3(cos(angle) * wide, reach * size, sin(angle) * wide),
			func(along: float, around: float) -> Color: return violet.lerp(Color("c5b6d8"), smoothstep(0.55, 1.0, along)).darkened(0.12 * smoothstep(0.6, 1.0, sin((TAU * around + seeded) * 5.0)) * (1.0 - along) + 0.22 * layer))
	m.limb([at + face * size * 0.1, at + face * size * 1.12], [0.03 * size, 0.022 * size, 0.034 * size], Color("cdbf8a"), Color("cdbf8a"), 1.0, Vector3.RIGHT, 7, 8)


static func _snow_crocus(m: FindMesh) -> void:
	_snowy_ground(m, Vector2(0.52, 0.42), func(x: float, z: float) -> float: return 1.0 - smoothstep(0.62, 0.85, Vector2(x / 0.46, z / 0.37).length() + 0.07 * sin(x * 15.0 + z * 9.0)), 0.05)
	for i in 9:
		var ring := 0.0 if i == 0 else 0.13 if i < 4 else 0.25
		var foot := Vector3(cos(i * 2.2), 0.0, sin(i * 2.2) * 0.8) * ring + Vector3.UP * 0.045
		var size := 0.155 - 0.006 * (i % 4)
		var up := (Vector3.UP + Vector3(foot.x, 0, foot.z) * 0.7 + Vector3(0.03 * sin(i * 5.0), 0, 0.05)).normalized()
		var top := foot + up * (0.11 + 0.02 * (i % 3))
		var white := i % 3 != 1
		var color := Color("e6e2dc") if white else Color("a58cc4")
		m.limb([foot, top], [0.014, 0.017], Color("cfc8c4"), color.darkened(0.06), 1.0, Vector3.BACK, 9, 8)
		for k in 5:
			m.leaf(foot, k * 1.3 + i, 1.35, 0.55, 0.17, 0.014, [0.8, 1.0, 1.0, 0.8, 0.2], DARK_LEAF.lerp(LEAF, 0.3), {"sway": 0.0, "healthy": 0.0, "vein": Color("d2dcc0")})
		var turn := _facing(up)
		for k in 6:
			# Two whorls of three, cupped like a goblet.
			var ray := turn * Vector3.RIGHT.rotated(Vector3.UP, TAU * k / 6.0 + i)
			var inner := 0.0 if k % 2 else 0.05
			m.petal(top + ray * 0.008, (up + ray * (0.42 - inner)).normalized(), (up * (0.42 - inner) - ray).normalized(), size, size * 0.5, [0.35, 0.72, 0.98, 1.0, 0.75, 0.22], color.darkened(0.04 * (k % 2)), -0.3, {"cup": 0.3, "sway": 0.0, "flop": 0.0, "healthy": 0.0, "vein": Color("b9a6cc") if white else Color("7d62a4"), "tip": color.lightened(0.06)})
		m.limb([top, top + up * size * 0.62], [0.008, 0.009, 0.013], GOLD, Color("cf7f35"), 1.0, Vector3.BACK, 7, 8)
		for k in 3:
			var ray := turn * Vector3.RIGHT.rotated(Vector3.UP, TAU * k / 3.0)
			m.limb([top + up * size * 0.2, top + up * size * 0.52 + ray * 0.014], [0.004, 0.008, 0.005], GOLD, GOLD, 1.0, Vector3.BACK, 6)


static func _mountain_avens(m: FindMesh, in_seed: bool) -> void:
	_turf(m, Vector2(0.46, 0.38), 0.45)
	_stone(m, Vector3(0.36, 0.07, -0.2), Vector3(0.15, 0.1, 0.12))
	# A low mat of little scalloped leaves, dark above and felted white below.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 130:
		var at := Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU) * 0.34 * sqrt(rng.randf()) * Vector3(1.1, 1, 0.9)
		m.leaf(at + Vector3.UP * (0.05 + 0.03 * rng.randf()), rng.randf() * TAU, rng.randf_range(0.25, 0.8), -0.3, rng.randf_range(0.075, 0.1), 0.036, [0.35, 0.9, 0.78, 1.0, 0.76, 0.6, 0.15], DARK_LEAF.darkened(0.06 * (i % 3)).lerp(LEAF, 0.1 * (i % 4)), {"sway": 0.0, "healthy": 0.0, "ruffle": 0.006, "vein": DARK_LEAF.darkened(0.25)})
	for i in 6:
		var foot := _ring(i, 6, 0.1 + 0.11 * (i % 2)) + Vector3.UP * 0.05
		var top := foot * Vector3(1.2, 1, 1.2) + Vector3.UP * (0.2 + 0.035 * (i % 3) + (0.05 if in_seed else 0.0))
		m.limb([foot, foot.lerp(top, 0.5) + Vector3(0.012, 0, 0), top], [0.0085, 0.0075, 0.008], Color("8a5a4a"), Color("7d7a4e"), 1.0, Vector3.BACK, 7, 12)
		if in_seed:
			_plume(m, top, i)
			continue
		# Eight cream petals turn toward the sun like a dish.
		var face := (Vector3(0.18, 0.8, 0.55) + foot * 0.4).normalized()
		_bloom(m, top, face, 8, 0.108, Color("eae4d2"), GOLD, 0.3, 0.62, 0.0)
		var turn := _facing(face)
		m.lump(top + face * 0.012, Vector3(0.022, 0.014, 0.022), Color("a9a350"), Color("b9b05c"), 0.05, turn, 9)
		for k in 34:
			var ray := turn * Vector3.RIGHT.rotated(Vector3.UP, k * 2.4)
			var far := 0.004 + 0.028 * fposmod(k * 0.618, 1.0)
			m.limb([top + face * 0.008 + ray * 0.01, top + face * 0.03 + ray * far], [0.0022, 0.0028], GOLD, GOLD, 1.0, Vector3.BACK, 4)
			m.lump(top + face * 0.031 + ray * far, Vector3.ONE * 0.0055, GOLD, Color("d99a3e"), 0.0, Basis.IDENTITY, 5)


## A head of silky plumes, one for each seed, which curl round one another.
static func _plume(m: FindMesh, at: Vector3, seeded: int) -> void:
	var lean := Vector3(0.25 * sin(seeded * 2.0), 1.0, 0.15).normalized()
	var turn := _facing(lean)
	m.lump(at, Vector3(0.02, 0.018, 0.02), Color("8a6a4e"), Color("8a6a4e"), 0.0, turn, 8)
	for i in 34:
		var ray := turn * Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var side := turn * Vector3.RIGHT.rotated(Vector3.UP, i * 2.4 + 1.3)
		var open := 0.25 + 0.95 * fposmod(i * 0.618, 1.0)
		var long := 0.125 + 0.03 * fposmod(i * 0.37, 1.0)
		var tip := at + (lean + ray * open).normalized() * long + side * 0.035
		m.limb([at + ray * 0.008, at + (lean + ray * open * 1.1).normalized() * long * 0.55, tip], [0.0035, 0.007, 0.0055, 0.0015], Color("b89a7c"), Color("ddd3bd"), 1.0, Vector3.BACK, 5, 10)


## Tracks pressed into fresh snow. Each print is [middle, size, its turn].
static func _printed_snow(m: FindMesh, size: Vector2, prints: Array, inside: Callable, grain := Vector2i(54, 110)) -> void:
	var depth := func(x: float, z: float) -> float:
		var sunk := 0.0
		for print: Array in prints:
			var off: Vector2 = (Vector2(x, z) - print[0]).rotated(-print[2]) / print[1]
			if off.length_squared() < 4.0:
				sunk = maxf(sunk, inside.call(off))
		return sunk
	m.ground(size, func(x: float, z: float) -> float: return 0.06 + 0.012 * sin(x * 7.0 + z * 4.0) - 0.04 * depth.call(x, z),
		func(x: float, z: float) -> Color: return SNOW.lerp(SNOW_SHADE.darkened(0.12), 0.9 * depth.call(x, z)), grain.x, grain.y, 0.14)


static func _ermine_tracks(m: FindMesh) -> void:
	# Small paws in pairs, a long leap apart, since the hind feet land where the front feet were.
	var prints := []
	for leap in 3:
		var z := 0.62 - leap * 0.56
		var x := 0.05 * sin(leap * 2.0)
		prints.append_array([[Vector2(x - 0.065, z), Vector2(0.05, 0.065), 0.1], [Vector2(x + 0.065, z - 0.075), Vector2(0.05, 0.065), -0.05]])
	_printed_snow(m, Vector2(0.36, 0.95), prints, func(off: Vector2) -> float:
		var pad := smoothstep(0.72, 0.36, Vector2(off.x, (off.y - 0.3) * 1.25).length())
		for toe in 5:
			var way := lerpf(-1.05, 1.05, toe / 4.0)
			pad = maxf(pad, smoothstep(0.32, 0.16, off.distance_to(Vector2(sin(way) * 0.78, 0.1 - cos(way) * 0.82))))
		return pad, Vector2i(110, 120))


static func _ptarmigan_tracks(m: FindMesh) -> void:
	# Broad three-toed feet, blurred by their feathers, one close in front of the other.
	var prints := []
	for step in 6:
		prints.append([Vector2(0.07 * (1.0 if step % 2 else -1.0), 0.56 - step * 0.24), Vector2(0.1, 0.12), 0.12 * (-1.0 if step % 2 else 1.0)])
	_printed_snow(m, Vector2(0.36, 0.95), prints, func(off: Vector2) -> float:
		var toes := 0.0
		for way: float in [-0.72, 0.0, 0.72, PI]:
			var along := Vector2(sin(way), -cos(way))
			var far := clampf(off.dot(along), 0.0, 0.42 if way > 3.0 else 0.95)
			toes = maxf(toes, smoothstep(0.3, 0.14, off.distance_to(along * far)))
		return toes, Vector2i(100, 110))


# --- The scree slope --------------------------------------------------------------------------

static func _houseleek(m: FindMesh) -> void:
	_turf(m, Vector2(0.46, 0.38), 0.25)
	_rubble(m, 9, Vector2(0.42, 0.33), 0.1, 0.72)
	var green := Color("7f9660")
	var plum := Color("8f4f55")
	for i in 7:
		var foot := Vector3.ZERO if i == 0 else Vector3(cos(i * 1.05), 0, sin(i * 1.05) * 0.82) * (0.215 + 0.015 * (i % 2))
		var size := 0.17 if i == 0 else 0.115 - 0.01 * (i % 3)
		var lean := (Vector3.UP + foot * 1.1 + Vector3(0, 0, 0.12)).normalized()
		var turn := _facing(lean)
		var at := foot + Vector3.UP * (0.055 + size * 0.12)
		# Fat pointed leaves in a tight spiral, outer ones flat and inner ones upright.
		for k in 34:
			var share := k / 33.0
			var ray := turn * Vector3.RIGHT.rotated(Vector3.UP, k * 2.39996)
			var rise := lerpf(1.35, 0.18, share)
			var way := (ray * cos(rise) + lean * sin(rise)).normalized()
			var long := size * lerpf(0.42, 1.0, share)
			var root := at + ray * size * 0.1 * share
			m.skin([root, root + way * long * 0.55, root + way * long + lean * size * 0.06], [size * 0.1, size * 0.175, size * 0.19, size * 0.13, size * 0.015], func(along: float, _around: float) -> Color: return green.lerp(plum, smoothstep(0.62, 0.95, along)).darkened(0.12 * (1.0 - along) + 0.05 * (k % 2)), 0.42, (lean * cos(rise) - ray * sin(rise)), 10, 14)
	# One rosette sends up its only flowers.
	var stalk := Vector3(0.03, 0.09, -0.02)
	var top := Vector3(0.06, 0.4, 0.0)
	m.limb([stalk, stalk.lerp(top, 0.5) + Vector3(-0.012, 0, 0), top], [0.017, 0.014, 0.011], plum.lerp(green, 0.5), plum, 1.0, Vector3.BACK, 10, 16)
	for k in 12:
		var ray := Vector3.RIGHT.rotated(Vector3.UP, k * 2.4)
		var at := stalk.lerp(top, 0.2 + 0.055 * k)
		m.skin([at, at + (ray * 0.7 + Vector3.UP).normalized() * 0.055], [0.013, 0.015, 0.003], func(along: float, _around: float) -> Color: return green.lerp(plum, along), 0.5, ray, 8, 8)
	for k in 5:
		var ray := Vector3.RIGHT.rotated(Vector3.UP, k * 1.257 + 0.4)
		var head := top + ray * (0.065 if k else 0.0) + Vector3.UP * (0.035 if k else 0.06)
		m.limb([top - Vector3.UP * 0.02, head], [0.01, 0.008], plum, plum, 1.0, Vector3.BACK, 7)
		_rays(m, head, (ray * 0.5 + Vector3.UP + Vector3(0, 0, 0.45)).normalized(), 13, 0.062, 0.015, Color("bd6f8a"))
		m.lump(head + Vector3(0, 0.006, 0.003), Vector3(0.017, 0.013, 0.017), Color("9a5a5e"), Color("cbb06a"), 0.1, Basis.IDENTITY, 8)


static func _purple_saxifrage(m: FindMesh) -> void:
	_turf(m, Vector2(0.46, 0.36), 0.15)
	_stone(m, Vector3(-0.03, 0.1, 0.0), Vector3(0.37, 0.19, 0.29), PALE_STONE, 0.4)
	_stone(m, Vector3(0.37, 0.07, 0.12), Vector3(0.14, 0.1, 0.12), SLATE)
	# A tight cushion spills over the stone, more flower than leaf.
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var dome := func(x: float, z: float) -> float: return 0.05 + 0.27 * sqrt(maxf(0.0, 1.0 - pow((x + 0.02) / 0.37, 2.0) - pow(z / 0.28, 2.0)))
	m.surface(20, 40, func(down: float, around: float) -> Vector3:
			var out := down * (1.0 + 0.06 * sin(TAU * around * 5.0 + 1.0))
			var x := -0.02 + 0.28 * out * cos(TAU * around)
			var z := 0.2 * out * sin(TAU * around)
			return Vector3(x, dome.call(x, z) - 0.012 - 0.09 * smoothstep(0.85, 1.0, down), z),
		func(down: float, around: float) -> Color: return DARK_LEAF.darkened(0.12 + 0.1 * sin(down * 40.0 + around * 50.0)))
	for i in 150:
		var angle := rng.randf() * TAU
		var far := sqrt(rng.randf()) * 0.97
		var x := -0.02 + 0.28 * far * cos(angle)
		var z := 0.2 * far * sin(angle)
		var at := Vector3(x, dome.call(x, z), z)
		var face := Vector3((x + 0.02) * 2.4, 0.8, z * 3.2 + 0.15).normalized()
		if i < 34 or (far < 0.5 and i % 3 == 0):
			_bloom(m, at + face * 0.014, face, 5, 0.05, Color("a65b9d").lerp(Color("8d4c93"), rng.randf()), Color("d59a55"), 0.42, 0.62, 0.17)
		else:
			var turn := _facing(face)
			for k in 4:
				m.petal(at - face * 0.006, (turn * Vector3.RIGHT.rotated(Vector3.UP, k * PI / 2.0 + i) + face * 0.9).normalized(), face, 0.026, 0.017, [0.8, 1.0, 0.9, 0.35], DARK_LEAF.lerp(LEAF, 0.5 * rng.randf()), 0.2, {"sway": 0.0, "flop": 0.0, "healthy": 0.0})


static func _alpine_toadflax(m: FindMesh) -> void:
	_turf(m, Vector2(0.48, 0.38), 0.1)
	_rubble(m, 26, Vector2(0.44, 0.35), 0.075, 0.16)
	var violet := Color("7d6bb8")
	for i in 7:
		var out := Vector3.RIGHT.rotated(Vector3.UP, i * 0.9 + 0.3) * Vector3(1.0, 1.0, 0.85)
		var foot := out * 0.03 + Vector3.UP * 0.04
		var top := out * (0.27 + 0.02 * (i % 2)) + Vector3.UP * (0.2 + 0.05 * (i % 3))
		var path := [foot, foot.lerp(top, 0.55) - Vector3.UP * 0.035, top]
		m.limb(path, [0.009, 0.0085, 0.006], Color("8d9a86"), Color("8d9a86"), 1.0, Vector3.BACK, 7, 14)
		for k in 6:
			var at := FindMesh._bend(path, 0.16 + 0.11 * k)
			for leaf in 4:
				# Narrow blue-green leaves in whorls of four.
				m.leaf(at, leaf * PI / 2.0 + k * 0.6 + i, 0.75, 0.2, 0.062, 0.015, [0.5, 1.0, 0.9, 0.55, 0.1], Color("7f988c"), {"sway": 0.0, "healthy": 0.0})
		for k in 5:
			var way := (Vector3(out.x, 0, out.z).rotated(Vector3.UP, (k - 2) * 1.1) + Vector3.UP * (0.35 + 0.1 * (k % 2)) + Vector3(0, 0, 0.4)).normalized()
			_snapdragon(m, top + Vector3.UP * (0.028 * k - 0.05) + way * 0.018, way, 0.062, violet)


## Two lips with an orange cushion between them, and a spur behind.
static func _snapdragon(m: FindMesh, at: Vector3, face: Vector3, size: float, color: Color) -> void:
	var side := face.cross(Vector3.UP).normalized()
	var up := side.cross(face).normalized()
	m.limb([at + face * size * 0.35, at, at - face * size * 0.25 - up * size * 0.5, at - face * size * 0.2 - up * size * 1.05], [size * 0.3, size * 0.26, size * 0.12, size * 0.03], color, color.darkened(0.12), 1.0, side, 9, 14)
	for hand: float in [-1.0, 1.0]:
		m.petal(at + face * size * 0.32, (up + side * hand * 0.42 + face * 0.15).normalized(), (face - up * 0.2).normalized(), size * 0.75, size * 0.42, [0.5, 0.9, 1.0, 0.7, 0.2], color, -0.2, {"sway": 0.0, "flop": 0.0, "healthy": 0.0})
	for lobe: float in [-1.0, 0.0, 1.0]:
		m.petal(at + face * size * 0.4 - up * size * 0.1, (-up * 0.8 + side * lobe * 0.75 + face * 0.55).normalized(), (face + up * 0.4).normalized(), size * 0.5, size * 0.36, [0.6, 1.0, 1.0, 0.8, 0.25], color.lightened(0.04), 0.35, {"sway": 0.0, "flop": 0.0, "healthy": 0.0})
	m.lump(at + face * size * 0.44 - up * size * 0.05, Vector3(0.24, 0.1, 0.12) * size, Color("d9853a"), Color("dd9a48"), 0.0, Basis(side, up, side.cross(up)), 9)


# --- The mountain lake --------------------------------------------------------------------------

static func _cotton_grass(m: FindMesh) -> void:
	_turf(m, Vector2(0.44, 0.36), 0.9)
	m.ground(Vector2(0.24, 0.13), func(_x: float, _z: float) -> float: return 0.066, func(x: float, z: float) -> Color: return Color("5f8478").lightened(0.08 * sin(x * 25.0 + 3.0 * sin(z * 19.0))), 8, 30)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 46:
		var at := _ring(i, 46, 0.12 + 0.2 * rng.randf()) + Vector3.UP * 0.04
		m.leaf(at, rng.randf() * TAU, 1.4, 0.7, rng.randf_range(0.2, 0.36), 0.013, [0.9, 1.0, 0.9, 0.6, 0.1], LEAF.lerp(RUST, 0.45 * rng.randf()), {"sway": 0.04, "healthy": 0.0})
	for i in 8:
		var foot := _ring(i, 8, 0.1 + 0.15 * fposmod(i * 0.618, 1.0)) + Vector3.UP * 0.04
		var top := foot * Vector3(1.25, 1.0, 1.25) + Vector3.UP * (0.42 + 0.06 * (i % 3))
		m.limb([foot, foot.lerp(top, 0.6) + Vector3(0.012, 0, 0), top], [0.008, 0.0065, 0.005], LEAF.darkened(0.1), Color("8a7a4e"), 1.0, Vector3.BACK, 6, 12)
		# A tousled tuft of fine white hairs, all blown one way.
		var breeze := Vector3(0.7, 0.35, 0.2).normalized()
		m.lump(top + breeze * 0.022, Vector3(0.058, 0.05, 0.05), Color("d6d0c2"), Color("e2ded3"), 0.2, Basis.IDENTITY, 12)
		for k in 90:
			var out := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
			var way := (out + breeze * 1.0).normalized()
			var long := rng.randf_range(0.035, 0.058)
			m.limb([top + breeze * 0.02 + out * 0.03, top + breeze * 0.02 + out * 0.044 + way * long * 0.45, top + breeze * 0.02 + out * 0.04 + way * long - Vector3.UP * 0.022], [0.011, 0.009, 0.003], Color("d9d3c5"), Color("ebe7dc"), 1.0, Vector3.BACK, 5, 7)


static func _ice_bubbles(m: FindMesh) -> void:
	# A slab of clear black ice with white bubbles frozen in stacks.
	var bubbles := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 14
	for i in 60:
		if bubbles.size() == 17:
			break
		var at := Vector2(rng.randf_range(-0.36, 0.36), rng.randf_range(-0.27, 0.27))
		var girth := rng.randf_range(0.03, 0.085)
		if Vector2(at.x / 0.42, at.y / 0.33).length() < 0.85 and bubbles.all(func(other: Vector3) -> bool: return at.distance_to(Vector2(other.x, other.y)) > girth + other.z + 0.012):
			bubbles.append(Vector3(at.x, at.y, girth))
	m.ground(Vector2(0.52, 0.42), func(_x: float, _z: float) -> float: return 0.07,
		func(x: float, z: float) -> Color:
			var ice := Color("587890").lerp(Color("40586f"), 0.5 + 0.5 * sin(x * 5.0 + 2.0 * sin(z * 4.0)))
			return ice.lerp(SNOW, smoothstep(0.7, 0.8, Vector2(x / 0.52, z / 0.42).length() + 0.04 * sin(x * 19.0 + z * 23.0))), 18, 60, 0.1)
	for bubble: Vector3 in bubbles:
		m.surface(9, 36, func(out: float, around: float) -> Vector3: return Vector3(bubble.x + cos(TAU * around) * out * bubble.z, 0.0745 - 0.003 * pow(out, 6.0), bubble.y + sin(TAU * around) * out * bubble.z),
			func(out: float, _around: float) -> Color: return Color("6d8ba0").lerp(Color("cdd8dd"), smoothstep(0.45, 0.9, out)).lerp(Color("cdd8dd"), 0.7 * smoothstep(0.45, 0.1, out)))
	for i in 5:
		var angle := 3.5 + i * 0.55
		m.lump(Vector3(cos(angle) * 0.46, 0.06, sin(angle) * 0.37), Vector3(0.12, 0.06, 0.08), SNOW_SHADE.lightened(0.2), SNOW, 0.15, Basis(Vector3.UP, i), 14)


static func _frost_flowers(m: FindMesh) -> void:
	m.ground(Vector2(0.5, 0.4), func(_x: float, _z: float) -> float: return 0.055, func(x: float, z: float) -> Color: return Color("587890").lerp(Color("47627a"), 0.5 + 0.5 * sin(x * 6.0 + 2.0 * sin(z * 5.0))).lerp(SNOW, smoothstep(0.66, 0.8, Vector2(x / 0.5, z / 0.4).length())), 18, 48, 0.1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	for i in 9:
		var at := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4 + 0.5) * (0.06 + 0.29 * sqrt(i / 9.0)) * Vector3(1.1, 1, 0.85) + Vector3.UP * 0.055
		var size := 0.17 if i == 1 else rng.randf_range(0.06, 0.135)
		# Feathery blades of ice grow out from one point.
		for k in 15:
			var share := k / 14.0
			var way := Vector3.RIGHT.rotated(Vector3.UP, k * 2.4 + i) * cos(lerpf(1.25, 0.25, share)) + Vector3.UP * sin(lerpf(1.25, 0.25, share))
			var side := way.cross(Vector3.UP).normalized()
			var face := side.cross(way).normalized()
			var long := size * lerpf(0.75, 1.05, share)
			m.limb([at, at + way * long], [0.006, 0.0045, 0.0015], Color("a9bccd"), Color("dfe6ea"), 1.0, Vector3.BACK, 5, 6)
			for barb in 6:
				var root := at + way * long * (0.28 + 0.12 * barb)
				for hand: float in [-1.0, 1.0]:
					m.petal(root, (way * 0.8 + side * hand).normalized(), face, long * 0.3 * (1.0 - 0.12 * barb), 0.014, [0.7, 1.0, 0.7, 0.08], Color("bccad6").lerp(Color("e4eaec"), 0.16 * barb), 0.1, {"sway": 0.0, "flop": 0.0, "healthy": 0.0})


# --- The lookout ----------------------------------------------------------------------------------

# --- Things to do -----------------------------------------------------------------------------------

## The stones of one cairn, from the bottom up, as [place, size, turn].
static func cairn_stones() -> Array:
	var stones := []
	var high := 0.0
	for layer: Array in [[4, 0.36, 0.33], [3, 0.25, 0.29], [2, 0.14, 0.25], [1, 0.0, 0.25], [1, 0.0, 0.2], [1, 0.0, 0.14]]:
		var count: int = layer[0]
		var thick: float = 0.12 - 0.006 * stones.size()
		var offset := stones.size() * 0.7
		for i in count:
			var angle := TAU * i / count + offset
			stones.append([Vector3(cos(angle) * layer[1], high + thick, sin(angle) * layer[1]), Vector3(layer[2], thick, layer[2] * 0.86), Basis(Vector3.UP, stones.size() * 1.9)])
		high += thick * 1.72
	return stones


## A cairn with this many of its stones in place.
static func cairn(count: int) -> Node3D:
	var root := Node3D.new()
	var m := FindMesh.new()
	var stones := cairn_stones()
	for i in mini(count, stones.size()):
		_stone(m, stones[i][0], stones[i][1], PALE_STONE.lerp(SLATE, fposmod(i * 0.618, 1.0)), 0.5, stones[i][2])
	if not m.is_empty():
		m.show_in(root)
	return root


static func _stone_heap(m: FindMesh) -> void:
	_rubble(m, 13, Vector2(0.4, 0.3), 0.15)
	for i in 5:
		_stone(m, Vector3(0.12 * cos(i * 1.3), 0.15 + 0.03 * i, 0.09 * sin(i * 1.3)), Vector3(0.16, 0.1, 0.13), PALE_STONE.lerp(SLATE, 0.2 * i), 0.3, Basis(Vector3.UP, i * 1.7) * Basis(Vector3.BACK, 0.2))


static func _cone_heap(m: FindMesh) -> void:
	# Short plum-colored cones of the stone pine, and a sprig of long needles in fives.
	for i in 6:
		var at := Vector3(0.16 * cos(i * 1.1), 0.075, 0.13 * sin(i * 1.1)) if i < 5 else Vector3(0.01, 0.17, 0.0)
		var up := Vector3(cos(i * 2.1) * 0.7, 0.45, sin(i * 2.1) * 0.7).normalized()
		var turn := _facing(up)
		m.lump(at + up * 0.008, Vector3(0.05, 0.07, 0.05), Color("5f4548"), Color("6b4e4c"), 0.0, turn, 12)
		for k in 46:
			var share := (k + 0.5) / 46.0
			var ray := turn * Vector3.RIGHT.rotated(Vector3.UP, k * 2.4)
			var girth := sin(PI * lerpf(0.07, 0.93, share)) * 0.062
			var foot := at + up * lerpf(-0.085, 0.08, share) + ray * girth * 0.86
			m.petal(foot, (ray + up * 0.75).normalized(), (up - ray * 0.4).normalized(), 0.042, 0.042, [0.8, 1.0, 0.95, 0.4], Color("7a5a58"), -0.45, {"sway": 0.0, "flop": 0.0, "healthy": 0.0, "tip": Color("a98a72")})
	m.limb([Vector3(-0.3, 0.05, 0.12), Vector3(-0.12, 0.08, 0.2), Vector3(0.12, 0.09, 0.24)], [0.018, 0.015, 0.01], Color("7d6555"), Color("8a7050"), 1.0, Vector3.UP, 9, 14)
	for i in 110:
		var share := floorf(i / 5.0) / 21.0
		var at := FindMesh._bend([Vector3(-0.3, 0.05, 0.12), Vector3(-0.12, 0.08, 0.2), Vector3(0.12, 0.09, 0.24)], 0.25 + 0.75 * share)
		var way := (Vector3(0.95, 0.12, 0.2) + Vector3(0, cos(floorf(i / 5.0) * 2.4), sin(floorf(i / 5.0) * 2.4)) * 0.75 + Vector3(0, cos(i * TAU / 5.0), sin(i * TAU / 5.0)) * 0.2).normalized()
		m.limb([at, at + way * 0.09, at + way * 0.17 - Vector3.UP * 0.012], [0.005, 0.0045, 0.0015], DARK_LEAF.lerp(Color("5d7f72"), 0.5 * (i % 2)), LEAF, 1.0, Vector3.BACK, 4)


static func _crystal_cleft(m: FindMesh, has_crystals: bool) -> void:
	_rubble(m, 12, Vector2(0.62, 0.42), 0.12, 0.7)
	# Two halves of a split boulder with a dark gap between them.
	for side: float in [-1.0, 1.0]:
		_stone(m, Vector3(side * 0.42, 0.25, -0.05), Vector3(0.25, 0.36, 0.32), PALE_STONE.darkened(0.05), 0.55, Basis(Vector3.BACK, side * -0.14))
	_stone(m, Vector3(0.0, 0.1, -0.12), Vector3(0.32, 0.2, 0.2), SLATE.darkened(0.25), 0.0)
	for i in 4:
		_stone(m, Vector3(-0.15 + 0.1 * i, 0.05, 0.13 - 0.03 * (i % 2)), Vector3(0.075, 0.055, 0.065), SLATE.darkened(0.12), 0.0, Basis(Vector3.UP, i * 1.4))
	if not has_crystals:
		return
	for i in 9:
		var lean := Vector3(0.55 * sin(i * 2.1), 1.0, 0.45 + 0.35 * cos(i * 1.7)).normalized()
		_quartz(m, Vector3(-0.15 + 0.037 * i, 0.075 + 0.04 * (i % 3), -0.07 + 0.05 * (i % 2)), lean, 0.2 + 0.05 * ((i * 5) % 4), 0.036 - 0.002 * (i % 4))


static func _skipping_stones(m: FindMesh) -> void:
	_stone(m, Vector3(0.02, 0.022, 0.0), Vector3(0.1, 0.027, 0.085), SLATE, 0.0)
	for i in 8:
		var angle := i * 2.4
		var far := 0.17 + 0.036 * i if i else 0.03
		_stone(m, Vector3(cos(angle) * far, 0.025 + (0.045 if i == 0 else 0.0), sin(angle) * far * 0.75), Vector3(0.095, 0.026, 0.078) * (1.0 + 0.2 * sin(i * 3.0)), SLATE.lerp(PALE_STONE, 0.14 * i).darkened(0.08), 0.0, Basis(Vector3.UP, i * 1.2))
