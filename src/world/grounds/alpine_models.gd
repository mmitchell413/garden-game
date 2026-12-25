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
		"ermine":
			_ermine(m)
		"mountain_hare":
			_mountain_hare(m)
		"ptarmigan_bird":
			_ptarmigan_bird(m)
		"ermine_tracks":
			_ermine_tracks(m)
		"ptarmigan_tracks":
			_ptarmigan_tracks(m)
		"pika":
			_pika_at_home(m)
		"marmot":
			_marmot(m)
		"alpine_salamander":
			_alpine_salamander(m)
		"wallcreeper":
			_wallcreeper(m)
		"houseleek":
			_houseleek(m)
		"purple_saxifrage":
			_purple_saxifrage(m)
		"alpine_toadflax":
			_alpine_toadflax(m)
		"arctic_char":
			_arctic_char(root, m)
		"alpine_newt":
			_alpine_newt(root, m)
		"cotton_grass":
			_cotton_grass(m)
		"mountain_emerald":
			_mountain_emerald(m)
		"grey_wagtail":
			_grey_wagtail(root, m)
		"ice_bubbles":
			_ice_bubbles(m)
		"frost_flowers":
			_frost_flowers(m)
		"alpine_chough":
			_alpine_chough(m)
		"apollo":
			_apollo(m)
		"nutcracker":
			_nutcracker(m)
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


## A perching bird that looks along its own X. "shade" colors the body and "crown" the head by
## the direction out from its middle, and "feather" the folded wing from shoulder to tip.
static func _perched(m: FindMesh, at: Vector3, turn: Basis, size: float, shade: Callable, crown: Callable, feather: Callable, tail: Color, tail_long: float, bill: Color, bill_long: float, bill_drop: float, plump := 1.0, is_folded := true) -> Callable:
	var place := func(x: float, y: float, z: float) -> Vector3: return at + turn * Vector3(x, y, z) * size
	var thick := [0.045, 0.085, 0.118, 0.13, 0.128, 0.118, 0.105, 0.093, 0.074].map(func(t: float) -> float: return t * size * plump)
	m.skin([place.call(-0.24, 0.0, 0), place.call(-0.13, -0.005, 0), place.call(0.02, 0.0, 0), place.call(0.115, 0.065, 0), place.call(0.165, 0.14, 0), place.call(0.19, 0.19, 0)], thick, shade, 1.0, turn * Vector3.UP, 40, 64)
	m.orb(place.call(0.198, 0.198, 0), Vector3(0.096, 0.087, 0.083) * size, crown, turn, 22)
	m.limb([place.call(0.27, 0.198, 0), place.call(0.27 + bill_long * 0.55, 0.2 - bill_drop * 0.3, 0), place.call(0.27 + bill_long, 0.2 - bill_drop, 0)], [0.02 * size, 0.0135 * size, 0.004 * size], bill, bill.darkened(0.15), 0.85, turn * Vector3.UP, 10, 14)
	for i in 5:
		var fan := (i - 2) * 0.016
		m.skin([place.call(-0.19, 0.012, fan * 0.6), place.call(-0.24 - tail_long * 0.5, 0.0, fan * 1.6), place.call(-0.24 - tail_long + 0.012 * absf(i - 2), -0.012, fan * 2.6)], [0.026 * size, 0.03 * size, 0.024 * size], func(along: float, _around: float) -> Color: return tail.darkened(0.1 * along + 0.05 * (i % 2)), 0.3, turn * Vector3.UP, 10, 16)
	for side: float in [-1.0, 1.0]:
		m.lump(place.call(0.234, 0.215, side * 0.0675), Vector3.ONE * 0.0155 * size, INK, INK, 0.0, Basis.IDENTITY, 9)
		if not is_folded:
			continue
		m.skin([place.call(0.105, 0.045, side * 0.07 * plump), place.call(-0.02, 0.022, side * 0.122 * plump), place.call(-0.17, 0.018, side * 0.088 * plump), place.call(-0.29, 0.012, side * 0.035)], [0.012 * size, 0.06 * size, 0.075 * size, 0.058 * size, 0.03 * size, 0.008 * size], feather, 0.36, turn * Vector3(0, 0.12, side), 24, 48)
	return place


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


static func _ermine(m: FindMesh) -> void:
	_snowy_ground(m, Vector2(0.5, 0.36))
	_stone(m, Vector3(0.24, 0.1, -0.12), Vector3(0.22, 0.13, 0.15), SLATE)
	var coat := Color("ddd8cc")
	var shade := Color("b3b3b8")
	var turn := Basis(Vector3.UP, -0.55)
	var at := Vector3(-0.06, 0.09, 0.06)
	var place := func(x: float, y: float, z: float) -> Vector3: return at + turn * Vector3(x, y, z)
	# It sits up tall on its haunches to look round. Neck and skull are nearly as thick as the body.
	m.skin([place.call(-0.1, 0.055, 0), place.call(-0.065, 0.13, 0), place.call(-0.01, 0.24, 0), place.call(0.012, 0.35, 0), place.call(0.03, 0.44, 0), place.call(0.075, 0.5, 0)], [0.05, 0.094, 0.09, 0.076, 0.068, 0.063, 0.06, 0.058, 0.05],
		func(along: float, around: float) -> Color: return coat.lerp(shade, 0.45 * smoothstep(0.3, 1.0, cos(TAU * (around - 0.75))) + 0.06 * sin(along * 70.0 + around * 30.0)), 1.0, turn * Vector3.LEFT, 34, 70)
	m.orb(place.call(0.078, 0.505, 0), Vector3(0.082, 0.062, 0.064), func(out: Vector3) -> Color: return coat.lerp(shade, 0.3 * smoothstep(0.3, 1.0, out.y)), turn, 22)
	m.skin([place.call(0.1, 0.5, 0), place.call(0.15, 0.488, 0), place.call(0.178, 0.482, 0)], [0.05, 0.036, 0.021], func(_along: float, _around: float) -> Color: return coat, 0.85, Vector3.UP, 16, 14)
	m.lump(place.call(0.187, 0.489, 0), Vector3(0.011, 0.01, 0.013), INK, INK, 0.0, turn, 8)
	for side: float in [-1.0, 1.0]:
		m.lump(place.call(0.13, 0.522, side * 0.043), Vector3(0.0125, 0.0125, 0.007), INK, INK, 0.0, turn, 9)
		m.skin([place.call(0.055, 0.54, side * 0.042), place.call(0.05, 0.575, side * 0.056), place.call(0.052, 0.59, side * 0.058)], [0.024, 0.027, 0.012], func(_along: float, around: float) -> Color: return coat.lerp(Color("c9a498"), 0.8 * smoothstep(0.3, 0.8, sin(TAU * around))), 0.4, turn * Vector3.LEFT, 14, 12)
		m.limb([place.call(0.02, 0.33, side * 0.045), place.call(0.065, 0.27, side * 0.058), place.call(0.1, 0.215, side * 0.035)], [0.026, 0.022, 0.014], coat, coat, 1.0, Vector3.UP, 12, 16)
		m.limb([place.call(-0.07, 0.11, side * 0.05), place.call(0.0, 0.08, side * 0.078), place.call(0.035, 0.035, side * 0.075)], [0.05, 0.05, 0.028], coat.darkened(0.03), coat, 1.0, Vector3.UP, 14, 16)
		m.limb([place.call(-0.02, 0.018, side * 0.075), place.call(0.05, 0.02, side * 0.08), place.call(0.095, 0.014, side * 0.083)], [0.02, 0.022, 0.012], coat, coat, 0.75, Vector3.UP, 10, 12)
	# Only the tip of its tail stays black.
	m.skin([place.call(-0.12, 0.05, 0), place.call(-0.23, 0.035, -0.03), place.call(-0.33, 0.06, -0.02), place.call(-0.42, 0.12, 0.02)], [0.024, 0.027, 0.03, 0.036, 0.034, 0.012], func(along: float, _around: float) -> Color: return coat.lerp(Color("3f3638"), smoothstep(0.6, 0.68, along)), 1.0, Vector3.UP, 16, 36)


static func _mountain_hare(m: FindMesh) -> void:
	_snowy_ground(m, Vector2(0.5, 0.42))
	_stone(m, Vector3(0.36, 0.09, -0.2), Vector3(0.15, 0.11, 0.12), SLATE)
	var coat := Color("d9d5cc")
	var shade := Color("aab0bb")
	var turn := Basis(Vector3.UP, -0.5)
	var at := Vector3(0.0, 0.06, 0.02)
	var place := func(x: float, y: float, z: float) -> Vector3: return at + turn * Vector3(x, y, z)
	m.skin([place.call(-0.22, 0.1, 0), place.call(-0.17, 0.17, 0), place.call(-0.05, 0.2, 0), place.call(0.07, 0.2, 0), place.call(0.14, 0.26, 0), place.call(0.18, 0.33, 0)], [0.07, 0.15, 0.17, 0.165, 0.145, 0.12, 0.098, 0.082, 0.06],
		func(along: float, around: float) -> Color: return coat.lerp(shade, 0.35 * smoothstep(0.2, 1.0, cos(TAU * (around - 0.75))) + 0.07 * sin(along * 60.0 + around * 40.0)), 1.0, turn * Vector3.UP, 40, 70)
	m.orb(place.call(0.2, 0.35, 0), Vector3(0.112, 0.092, 0.084), func(out: Vector3) -> Color: return coat.lerp(shade, 0.25 * smoothstep(0.2, 1.0, out.y)), turn, 24)
	m.skin([place.call(0.23, 0.342, 0), place.call(0.295, 0.322, 0), place.call(0.325, 0.314, 0)], [0.07, 0.054, 0.034], func(_along: float, _around: float) -> Color: return coat.darkened(0.02), 0.95, Vector3.UP, 18, 14)
	m.lump(place.call(0.338, 0.328, 0), Vector3(0.012, 0.009, 0.015), Color("8d6864"), Color("8d6864"), 0.0, turn, 8)
	for side: float in [-1.0, 1.0]:
		m.lump(place.call(0.245, 0.372, side * 0.068), Vector3(0.021, 0.022, 0.015), INK, INK, 0.0, turn, 11)
		# Short ears with black tips.
		m.skin([place.call(0.155, 0.405, side * 0.038), place.call(0.11, 0.51, side * 0.058), place.call(0.075, 0.6, side * 0.066)], [0.026, 0.043, 0.046, 0.034, 0.01], func(along: float, around: float) -> Color: return coat.lerp(Color("cfaea2"), 0.55 * smoothstep(0.3, 0.8, sin(TAU * around)) * smoothstep(0.95, 0.6, along)).lerp(Color("4a4144"), smoothstep(0.8, 0.88, along)), 0.36, turn * Vector3(-0.8, 0.1, -side * 0.6), 18, 28)
		m.limb([place.call(-0.13, 0.17, side * 0.08), place.call(-0.08, 0.13, side * 0.135), place.call(-0.02, 0.07, side * 0.13)], [0.09, 0.105, 0.055], coat.darkened(0.04), coat, 1.0, Vector3.UP, 16, 18)
		# Wide hind feet, furred like snowshoes.
		m.limb([place.call(-0.12, 0.028, side * 0.13), place.call(0.0, 0.032, side * 0.142), place.call(0.1, 0.024, side * 0.145)], [0.036, 0.044, 0.036], coat, coat, 0.7, Vector3.UP, 13, 14)
		m.limb([place.call(0.1, 0.19, side * 0.06), place.call(0.135, 0.1, side * 0.062), place.call(0.17, 0.022, side * 0.06)], [0.046, 0.032, 0.027], coat, coat, 1.0, Vector3.BACK, 13, 16)
	m.lump(place.call(-0.275, 0.13, 0), Vector3(0.055, 0.06, 0.055), coat, coat.lightened(0.08), 0.1, turn, 14)


static func _ptarmigan_bird(m: FindMesh) -> void:
	_snowy_ground(m, Vector2(0.48, 0.38))
	_stone(m, Vector3(0.32, 0.1, -0.16), Vector3(0.17, 0.12, 0.13), SLATE)
	var coat := Color("ddd9d0")
	var turn := Basis(Vector3.UP, -0.62)
	var white := func(along: float, around: float) -> Color: return coat.darkened(_rows(along, around, 0.07)).lerp(Color("b2b7c0"), 0.3 * smoothstep(0.3, 1.0, sin(TAU * around)))
	var place := _perched(m, Vector3(-0.03, 0.245, 0.02), turn, 1.05, white,
		func(out: Vector3) -> Color:
			# The cock has a dark line from bill to eye.
			return coat.lerp(INK, smoothstep(0.17, 0.1, absf(out.y - 0.1)) * smoothstep(0.25, 0.5, out.x) * smoothstep(0.1, 0.3, absf(out.z))),
		func(along: float, around: float) -> Color: return coat.darkened(_vanes(along, around, 0.12)), Color("4a4448"), 0.1, INK, 0.055, 0.022, 1.22)
	for side: float in [-1.0, 1.0]:
		# A small red comb rests on each eye.
		m.lump(place.call(0.229, 0.237, side * 0.067), Vector3(0.021, 0.0075, 0.009), Color("b54a40"), Color("b54a40"), 0.0, turn, 10)
		# Feathers cover its feet to the claws.
		m.limb([place.call(0.0, -0.09, side * 0.055), place.call(0.01, -0.15, side * 0.06), place.call(0.03, -0.185, side * 0.06)], [0.05, 0.036, 0.034], coat, coat, 1.0, Vector3.BACK, 14, 14)
		for toe in 3:
			m.limb([place.call(0.02, -0.185, side * 0.06), place.call(0.1 - 0.01 * absf(toe - 1), -0.195, side * 0.06 + (toe - 1) * 0.045)], [0.028, 0.02], coat, coat.darkened(0.05), 0.8, Vector3.UP, 10, 8)


# --- The scree slope --------------------------------------------------------------------------

static func _pika_at_home(m: FindMesh) -> void:
	_turf(m, Vector2(0.52, 0.4), 0.2)
	_stone(m, Vector3(0.02, 0.13, -0.02), Vector3(0.4, 0.17, 0.27), PALE_STONE, 0.6)
	_stone(m, Vector3(-0.34, 0.09, 0.18), Vector3(0.17, 0.12, 0.14), SLATE)
	_stone(m, Vector3(0.37, 0.07, 0.2), Vector3(0.13, 0.09, 0.11))
	var fur := Color("a08560")
	var pale := Color("c9b594")
	var turn := Basis(Vector3.UP, -0.62)
	var at := Vector3(0.0, 0.265, 0.02)
	var place := func(x: float, y: float, z: float) -> Vector3: return at + turn * Vector3(x, y, z)
	# Round as an egg. The back runs up into the head without a neck.
	m.skin([place.call(-0.17, 0.09, 0), place.call(-0.1, 0.13, 0), place.call(0.01, 0.145, 0), place.call(0.1, 0.19, 0), place.call(0.15, 0.225, 0)], [0.065, 0.125, 0.142, 0.138, 0.12, 0.105, 0.08],
		func(along: float, around: float) -> Color: return fur.darkened(0.012 * sin(along * 55.0 + around * 34.0) + 0.08 * smoothstep(0.4, 1.0, cos(TAU * (around - 0.75)))).lerp(pale, smoothstep(0.1, 0.8, sin(TAU * around))), 1.0, turn * Vector3.UP, 36, 56)
	m.orb(place.call(0.16, 0.232, 0), Vector3(0.115, 0.098, 0.1), func(out: Vector3) -> Color: return fur.lerp(pale, smoothstep(0.0, -0.5, out.y - 0.3 * out.x)), turn, 24)
	m.skin([place.call(0.21, 0.222, 0), place.call(0.262, 0.208, 0), place.call(0.285, 0.203, 0)], [0.066, 0.048, 0.03], func(_along: float, _around: float) -> Color: return pale, 0.85, Vector3.UP, 16, 12)
	m.lump(place.call(0.298, 0.216, 0), Vector3(0.012, 0.01, 0.015), INK, INK, 0.0, turn, 8)
	for side: float in [-1.0, 1.0]:
		m.lump(place.call(0.218, 0.257, side * 0.073), Vector3.ONE * 0.0175, INK, INK, 0.0, Basis.IDENTITY, 10)
		# Round ears with a pale rim.
		m.skin([place.call(0.12, 0.29, side * 0.07), place.call(0.105, 0.335, side * 0.098), place.call(0.1, 0.37, side * 0.112)], [0.036, 0.058, 0.055, 0.02], func(along: float, around: float) -> Color: return fur.darkened(0.1).lerp(Color("c49a86"), 0.8 * smoothstep(0.35, 0.8, sin(TAU * around))).lerp(pale, smoothstep(0.82, 0.95, along)), 0.36, turn * Vector3(-0.85, 0.0, -side * 0.4), 18, 18)
		m.limb([place.call(0.12, 0.1, side * 0.06), place.call(0.155, 0.045, side * 0.066), place.call(0.19, 0.03, side * 0.068)], [0.036, 0.026, 0.016], fur, pale, 1.0, Vector3.UP, 12, 14)
		m.limb([place.call(-0.09, 0.075, side * 0.085), place.call(-0.02, 0.05, side * 0.11), place.call(0.05, 0.03, side * 0.11)], [0.065, 0.055, 0.02], fur, pale, 0.85, Vector3.UP, 13, 14)
	# A mouthful of flowers on the way to its haystack.
	var mouth: Vector3 = place.call(0.29, 0.188, 0)
	for i in 7:
		var way := turn * Vector3(0.25 + 0.1 * (i % 2), 0.16 - 0.07 * (i % 4), 1.0 if i % 2 else -1.0).normalized()
		var long := 0.13 + 0.012 * i
		m.limb([mouth - way * 0.03, mouth + way * long * 0.5 - Vector3.UP * 0.006, mouth + way * long - Vector3.UP * 0.022], [0.0045, 0.004, 0.003], LEAF.darkened(0.05 * i), LEAF, 1.0, Vector3.UP, 5, 8)
		if i < 4:
			_bloom(m, mouth + way * long - Vector3.UP * 0.022, (way + Vector3(0, 0.5, 0.7)).normalized(), 7, 0.036, [Color("d7b04e"), Color("b9759f")][i % 2], Color("b98238"), 0.2, 0.44, 0.26)


static func _marmot(m: FindMesh) -> void:
	_turf(m, Vector2(0.52, 0.42))
	_stone(m, Vector3(0.32, 0.12, -0.18), Vector3(0.24, 0.16, 0.17), PALE_STONE, 0.6)
	_stone(m, Vector3(0.36, 0.05, 0.16), Vector3(0.1, 0.07, 0.09), SLATE)
	var fur := Color("96764f")
	var grey := Color("7b6d62")
	var pale := Color("c0a47c")
	var turn := Basis(Vector3.UP, -0.68)
	var at := Vector3(-0.06, 0.045, 0.05)
	var place := func(x: float, y: float, z: float) -> Vector3: return at + turn * Vector3(x, y, z)
	var limb_fur := func(along: float, around: float) -> Color: return pale.lerp(fur, 0.6 + 0.3 * along).darkened(0.07 * sin(along * 26.0 + 3.0 * sin(around * 40.0)))
	# A heavy sentry upright on its haunches.
	m.skin([place.call(-0.075, 0.05, 0), place.call(-0.08, 0.17, 0), place.call(-0.045, 0.32, 0), place.call(0.0, 0.45, 0), place.call(0.04, 0.545, 0), place.call(0.09, 0.585, 0)], [0.1, 0.178, 0.186, 0.172, 0.15, 0.128, 0.112, 0.1, 0.065],
		func(along: float, around: float) -> Color:
			var back := smoothstep(-0.1, 0.9, cos(TAU * (around - 0.75)))
			var strands := 0.07 * sin(along * 80.0 + 3.0 * sin(around * 40.0))
			return pale.lerp(fur, 0.35 + 0.65 * back).lerp(grey, smoothstep(0.72, 0.9, along) * back).darkened(strands), 1.0, turn * Vector3.LEFT, 44, 80)
	m.orb(place.call(0.092, 0.598, 0), Vector3(0.125, 0.092, 0.098), func(out: Vector3) -> Color: return grey.darkened(0.12).lerp(pale, smoothstep(0.15, -0.35, out.y - 0.1 * out.x)), turn, 24)
	m.skin([place.call(0.14, 0.59, 0), place.call(0.205, 0.575, 0), place.call(0.238, 0.568, 0)], [0.076, 0.062, 0.04], func(along: float, around: float) -> Color: return grey.lerp(pale.lightened(0.1), smoothstep(-0.5, 0.2, sin(TAU * around)) + 0.6 * smoothstep(0.4, 0.8, along)), 0.86, Vector3.UP, 20, 14)
	m.lump(place.call(0.256, 0.588, 0), Vector3(0.017, 0.014, 0.022), INK, INK, 0.0, turn, 9)
	# Two long front teeth below its nose.
	for side: float in [-1.0, 1.0]:
		m.lump(place.call(0.247, 0.552, side * 0.0065), Vector3(0.005, 0.011, 0.006), CREAM, CREAM, 0.0, turn, 7)
	for side: float in [-1.0, 1.0]:
		m.lump(place.call(0.15, 0.63, side * 0.075), Vector3(0.0175, 0.0175, 0.01), INK, INK, 0.0, turn, 10)
		m.skin([place.call(0.045, 0.655, side * 0.07), place.call(0.03, 0.682, side * 0.088)], [0.028, 0.032, 0.015], func(_along: float, _around: float) -> Color: return grey, 0.5, turn * Vector3.LEFT, 12, 12)
		m.skin([place.call(-0.01, 0.43, side * 0.07), place.call(0.07, 0.34, side * 0.118), place.call(0.14, 0.285, side * 0.075)], [0.03, 0.054, 0.048, 0.04, 0.025], limb_fur, 1.0, Vector3.UP, 18, 30)
		for claw in 4:
			m.limb([place.call(0.14, 0.285, side * (0.055 + 0.013 * claw)), place.call(0.165, 0.258, side * (0.05 + 0.014 * claw))], [0.01, 0.005], grey, INK, 1.0, Vector3.UP, 6)
		m.skin([place.call(-0.06, 0.17, side * 0.07), place.call(0.02, 0.125, side * 0.135), place.call(0.07, 0.05, side * 0.13)], [0.07, 0.11, 0.105, 0.05], limb_fur, 1.0, Vector3.UP, 22, 30)
		m.limb([place.call(0.0, 0.025, side * 0.135), place.call(0.09, 0.03, side * 0.145), place.call(0.155, 0.02, side * 0.15)], [0.032, 0.036, 0.02], grey, grey, 0.75, Vector3.UP, 12, 12)
	m.skin([place.call(-0.16, 0.06, 0), place.call(-0.28, 0.045, 0.02), place.call(-0.38, 0.07, 0.05)], [0.05, 0.055, 0.05, 0.02], func(along: float, _around: float) -> Color: return fur.lerp(INK, 0.75 * smoothstep(0.5, 0.95, along)), 0.75, Vector3.UP, 16, 20)


static func _alpine_salamander(m: FindMesh) -> void:
	_turf(m, Vector2(0.52, 0.36), 0.5)
	_stone(m, Vector3(-0.12, 0.09, -0.2), Vector3(0.34, 0.13, 0.15), SLATE)
	var black := Color("453f4a")
	var glossy := Color("6d6877")
	var y := 0.115
	m.skin([Vector3(-0.44, y - 0.025, 0.02), Vector3(-0.33, y - 0.005, 0.13), Vector3(-0.17, y, 0.13), Vector3(0.0, y + 0.012, 0.05), Vector3(0.16, y + 0.012, 0.06), Vector3(0.27, y + 0.02, 0.13), Vector3(0.34, y + 0.026, 0.18)],
		[0.007, 0.021, 0.031, 0.037, 0.04, 0.05, 0.059, 0.06, 0.058, 0.052, 0.05, 0.056, 0.05, 0.022], func(along: float, around: float) -> Color:
			# Shiny ribs down its sides, and two rows of glands along the back.
			var ribs := 0.5 + 0.5 * sin(along * 118.0)
			var off := absf(fposmod(around, 1.0) - 0.75) * 2.0
			var glands := smoothstep(0.35, 0.8, sin(along * 118.0)) * smoothstep(0.09, 0.03, absf(off - 0.16)) * smoothstep(0.05, 0.12, along)
			return black.lerp(glossy, 0.35 * ribs * smoothstep(0.3, 0.42, along) * smoothstep(0.85, 0.78, along) + 0.75 * glands + 0.28 * smoothstep(0.24, 0.02, off)), 0.9, Vector3.UP, 44, 120)
	for side: float in [-1.0, 1.0]:
		var ahead := Vector3(0.8, 0.0, 0.6)
		var beside := Vector3(-0.6, 0.0, 0.8) * side
		var eye := Vector3(0.312, y + 0.043, 0.16) + beside * 0.036
		m.lump(eye, Vector3.ONE * 0.0155, INK, INK, 0.0, Basis.IDENTITY, 10)
		# Swollen glands behind the eyes.
		m.lump(Vector3(0.268, y + 0.045, 0.127) + beside * 0.036, Vector3(0.032, 0.014, 0.017), black, glossy, 0.0, Basis(Vector3.UP, -0.64), 11)
		for leg: Array in [[Vector3(0.21, y - 0.004, 0.09), 1.0], [Vector3(-0.09, y - 0.004, 0.09), -1.0]]:
			var hip: Vector3 = leg[0] + beside * 0.022
			var knee := hip + ahead * 0.035 * float(leg[1]) + beside * 0.075 + Vector3.UP * 0.01
			var foot := knee + ahead * 0.035 * float(leg[1]) + beside * 0.035 - Vector3.UP * 0.055
			m.limb([hip, knee, foot], [0.025, 0.021, 0.014], black, black, 1.0, Vector3.UP, 11, 16)
			for toe in 4:
				m.limb([foot, foot + (ahead * (toe - 1.2) * 0.019 + beside * 0.034)], [0.0095, 0.0045], black, glossy, 1.0, Vector3.UP, 6)


static func _wallcreeper(m: FindMesh) -> void:
	_turf(m, Vector2(0.48, 0.34), 0.3)
	# It clings to an upright rock, with one crimson wing half open.
	_stone(m, Vector3(0.0, 0.29, -0.1), Vector3(0.33, 0.34, 0.17), PALE_STONE, 0.45)
	_stone(m, Vector3(-0.32, 0.08, 0.06), Vector3(0.15, 0.11, 0.12), SLATE)
	var ash := Color("8f8f98")
	var crimson := Color("a93a4c")
	# X of the bird runs up the rock, and its back looks at us.
	var turn := Basis(Vector3(0.28, 0.93, -0.3).normalized(), Vector3(-0.05, 0.3, 0.95).normalized(), Vector3(0.93, -0.28, 0.03).normalized()).orthonormalized()
	var at := Vector3(0.0, 0.36, 0.135)
	var size := 0.82
	var place := _perched(m, at, turn, size, func(along: float, around: float) -> Color: return ash.darkened(_rows(along, around)),
		func(out: Vector3) -> Color: return ash.lerp(Color("5d5a64"), smoothstep(0.1, -0.5, out.y)),
		func(along: float, around: float) -> Color: return crimson.lerp(Color("4d454e"), smoothstep(0.42, 0.56, along)).darkened(_vanes(along, around)), Color("4d454e"), 0.07, INK, 0.16, 0.075, 0.88, false)
	for side: float in [-1.0, 1.0]:
		# Broad butterfly wings, crimson at the shoulder, with white spots on the long feathers.
		for i in 7:
			var share := i / 6.0
			var way := Vector3(lerpf(0.62, -0.75, share), 0.05, side * lerpf(1.0, 0.75, share)).normalized()
			var root_at: Vector3 = place.call(0.075 - 0.028 * i, 0.075, side * 0.075)
			var long := size * lerpf(0.33, 0.21, share)
			m.skin([root_at, root_at + turn * way * long * 0.5 + turn.y * 0.012, root_at + turn * way * long], [0.03 * size, 0.043 * size, 0.045 * size, 0.034 * size, 0.012 * size], func(along: float, _around: float) -> Color:
					var dark := smoothstep(0.42, 0.52, along)
					var spot := smoothstep(0.075, 0.04, absf(along - 0.74)) * (1.0 if i < 4 else 0.0)
					return crimson.lerp(Color("4d454e"), dark).lerp(CREAM, spot), 0.16, turn * Vector3(0, 1, 0), 14, 24)
		var foot: Vector3 = place.call(0.04, -0.1, side * 0.15)
		m.limb([place.call(-0.03, -0.06, side * 0.05), place.call(-0.03, -0.075, side * 0.12), foot], [0.016, 0.012, 0.01], INK, INK, 1.0, Vector3.UP, 8, 10)
		for toe in 3:
			m.limb([foot, foot + turn * Vector3(0.055, -0.012, (toe - 1) * 0.026)], [0.009, 0.004], INK, INK, 1.0, Vector3.UP, 6)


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

static func _shore(root: Node3D, m: FindMesh) -> void:
	PRAIRIE._shallows(root, m)


static func _arctic_char(root: Node3D, m: FindMesh) -> void:
	_shore(root, m)
	var back := Color("5d6b62")
	var belly := Color("c0603f")
	var turn := Basis(Vector3.UP, 0.35) * Basis(Vector3.BACK, 0.12)
	var at := Vector3(0.03, 0.068, 0.035)
	var place := func(x: float, y: float, z: float) -> Vector3: return at + turn * Vector3(x, y, z)
	m.skin([place.call(-0.38, 0.01, -0.05), place.call(-0.26, 0.02, -0.01), place.call(-0.08, 0.04, 0.02), place.call(0.1, 0.045, 0.0), place.call(0.25, 0.03, -0.01), place.call(0.36, 0.02, 0.01)], [0.024, 0.031, 0.052, 0.076, 0.092, 0.096, 0.091, 0.08, 0.063, 0.038, 0.014],
		func(along: float, around: float) -> Color:
			var under := smoothstep(-0.05, 0.6, sin(TAU * around))
			# Pale spots on dark sides, never dark on pale.
			var spots := smoothstep(0.72, 0.9, sin(along * 72.0 + 2.0 * sin(around * 37.0)) * cos(around * TAU * 9.0 + along * 11.0)) * (1.0 - under) * smoothstep(0.82, 0.76, along)
			return back.lerp(belly, under).lerp(Color("d8b69a"), 0.85 * spots).darkened(0.1 * smoothstep(0.5, 1.0, -sin(TAU * around))), 1.1, turn * Vector3.UP, 48, 96)
	for side: float in [-1.0, 1.0]:
		m.lump(place.call(0.305, 0.046, side * 0.04), Vector3(0.017, 0.017, 0.01), Color("d3b45e"), Color("d3b45e"), 0.0, turn, 9)
		m.lump(place.call(0.307, 0.046, side * 0.047), Vector3(0.01, 0.01, 0.006), INK, INK, 0.0, turn, 8)
		m.limb([place.call(0.215, 0.085, side * 0.045), place.call(0.198, 0.03, side * 0.07), place.call(0.22, -0.02, side * 0.058)], [0.0035, 0.0055, 0.0035], back.darkened(0.2), belly.darkened(0.2), 1.0, Vector3.BACK, 6, 12)
		# Red fins with a clean white front edge.
		for fin: Array in [[0.17, 0.13], [-0.1, 0.1]]:
			var foot: Vector3 = place.call(fin[0], -0.012, side * 0.062)
			var way := turn * Vector3(-0.72, -0.1, side * 0.68).normalized()
			MOSSY._fin(m, foot, way, turn * Vector3(0.1, 1.0, side * 0.2).normalized(), fin[1], fin[1] * 0.48, belly)
			m.limb([foot + turn * Vector3(0.022, 0, 0), foot + way * fin[1] * 0.88 + turn * Vector3(0.02, 0, 0)], [0.006, 0.007, 0.003], CREAM, CREAM, 1.0, Vector3.UP, 7, 8)
	MOSSY._fin(m, place.call(0.0, 0.13, 0.01), turn * Vector3(-0.5, 0.86, 0).normalized(), turn * Vector3.BACK, 0.1, 0.11, back.darkened(0.1))
	MOSSY._fin(m, place.call(-0.22, 0.065, 0), turn * Vector3(-0.8, 0.6, 0).normalized(), turn * Vector3.BACK, 0.05, 0.03, back)
	for up: float in [-1.0, 1.0]:
		MOSSY._fin(m, place.call(-0.36, 0.012, -0.045), turn * Vector3(-0.68, 0.72 * up + 0.12, -0.2).normalized(), turn * Vector3.BACK, 0.17, 0.062, back.lerp(belly, 0.3))
	for i in 2:
		var ring := 0.14 + 0.06 * i
		m.surface(2, 40, func(across: float, around: float) -> Vector3: return at + turn * Vector3(cos(TAU * around) * (ring * 1.7 + 0.018 * (across - 0.5)), 0, sin(TAU * around) * (ring * 0.8 + 0.018 * (across - 0.5))) * Vector3(1, 0, 1) + Vector3.DOWN * (0.0135 - 0.004 * sin(PI * across)),
			func(_across: float, _around: float) -> Color: return Color("94ada0"))


static func _alpine_newt(root: Node3D, m: FindMesh) -> void:
	_shore(root, m)
	_stone(m, Vector3(-0.03, 0.055, 0.03), Vector3(0.37, 0.085, 0.24), SLATE.lightened(0.05), 0.2)
	var blue := Color("5a6f92")
	var orange := Color("d17a3c")
	var y := 0.187
	m.skin([Vector3(-0.38, y - 0.03, -0.02), Vector3(-0.28, y - 0.012, 0.08), Vector3(-0.13, y, 0.1), Vector3(0.0, y + 0.012, 0.04), Vector3(0.13, y + 0.018, 0.03), Vector3(0.23, y + 0.045, 0.08), Vector3(0.3, y + 0.062, 0.12)],
		[0.006, 0.024, 0.036, 0.04, 0.041, 0.05, 0.058, 0.06, 0.057, 0.05, 0.048, 0.053, 0.047, 0.02], func(along: float, around: float) -> Color:
			var off := absf(fposmod(around, 1.0) - 0.75) * 2.0
			# Black dots on a pale band divide the blue back from the plain orange belly.
			var band := smoothstep(0.44, 0.5, off) * smoothstep(0.66, 0.6, off)
			var dots := smoothstep(0.35, 0.75, sin(along * 160.0) * cos((off - 0.55) * 40.0)) * band
			var marbled := 0.14 * sin(along * 40.0 + 3.0 * sin(off * 11.0)) * smoothstep(0.5, 0.35, off)
			return blue.darkened(marbled).lerp(Color("c3c9c4"), band).lerp(INK, dots).lerp(orange, smoothstep(0.62, 0.69, off)), 0.92, Vector3.UP, 52, 130)
	for side: float in [-1.0, 1.0]:
		var ahead := Vector3(0.85, 0.0, 0.52)
		var beside := Vector3(-0.52, 0.0, 0.85) * side
		m.lump(Vector3(0.27, y + 0.079, 0.102) + beside * 0.038, Vector3(0.0135, 0.013, 0.0105), Color("c9a04c"), Color("c9a04c"), 0.0, Basis.IDENTITY, 10)
		m.lump(Vector3(0.273, y + 0.08, 0.104) + beside * 0.0445, Vector3(0.0088, 0.0088, 0.0068), INK, INK, 0.0, Basis.IDENTITY, 8)
		for leg: Array in [[Vector3(0.12, y - 0.008, 0.045), 1.0], [Vector3(-0.07, y - 0.004, 0.07), -1.0]]:
			var hip: Vector3 = leg[0] + beside * 0.02
			var knee := hip + ahead * 0.035 * float(leg[1]) + beside * 0.07 + Vector3.UP * 0.01
			var foot := knee + ahead * 0.03 * float(leg[1]) + beside * 0.03 - Vector3.UP * 0.055
			m.limb([hip, knee, foot], [0.024, 0.019, 0.012], blue, blue, 1.0, Vector3.UP, 10, 16)
			for toe in 4:
				m.limb([foot, foot + (ahead * (toe - 1.2) * 0.02 + beside * 0.033)], [0.0085, 0.004], blue, orange, 1.0, Vector3.UP, 6)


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


static func _mountain_emerald(m: FindMesh) -> void:
	_turf(m, Vector2(0.42, 0.34), 0.9)
	for i in 22:
		m.leaf(_ring(i, 22, 0.12 + 0.07 * (i % 3)) + Vector3.UP * 0.04, i * 2.4, 1.42, 0.85, 0.3 + 0.06 * (i % 4), 0.017, [0.9, 1.0, 0.9, 0.65, 0.1], LEAF.lerp(DARK_LEAF, 0.4 * (i % 3) / 2.0), {"sway": 0.03, "healthy": 0.0})
	# It rests on a bent rush with its wings held out flat.
	var perch := [Vector3(-0.1, 0.04, 0.02), Vector3(-0.05, 0.3, 0.05), Vector3(0.04, 0.47, 0.08), Vector3(0.16, 0.54, 0.1)]
	m.limb(perch, [0.013, 0.011, 0.009, 0.005], DARK_LEAF, LEAF, 1.0, Vector3.BACK, 9, 24)
	var green := Color("41614f")
	var gold := Color("7f8a4a")
	var ahead := Vector3(0.6, 0.76, 0.24).normalized()
	var side := ahead.cross(Vector3(-0.15, 0.3, 0.94)).normalized()
	var over := side.cross(ahead).normalized()
	var at := Vector3(0.05, 0.53, 0.13)
	var turn := Basis(ahead, over, ahead.cross(over))
	m.orb(at, Vector3(0.062, 0.05, 0.045), func(out: Vector3) -> Color: return green.lerp(gold, 0.55 * smoothstep(0.2, 0.75, sin(out.x * 9.0 + 2.0 * out.y))), turn, 20)
	# A slim waist, and a tail that widens like a club.
	m.skin([at - ahead * 0.035, at - ahead * 0.1 - over * 0.008, at - ahead * 0.21 - over * 0.022, at - ahead * 0.33 - over * 0.028], [0.032, 0.019, 0.015, 0.02, 0.027, 0.028, 0.022, 0.012], func(along: float, _around: float) -> Color: return green.lerp(Color("2f4140"), 0.6 * smoothstep(0.55, 0.9, sin(along * 64.0))).lerp(CREAM, smoothstep(0.02, 0.008, absf(along - 0.16))), 0.8, over, 18, 60)
	m.lump(at + ahead * 0.087 - over * 0.012, Vector3(0.017, 0.02, 0.022), gold, green, 0.0, turn, 10)
	for hand: float in [-1.0, 1.0]:
		# Bright green eyes that meet on top of its head.
		m.orb(at + ahead * 0.072 + turn.z * hand * 0.017 + over * 0.004, Vector3(0.026, 0.031, 0.027), func(out: Vector3) -> Color: return Color("5f9e58").lerp(Color("9ac07a"), smoothstep(0.3, 0.8, out.y)), turn, 14)
		for pair in 2:
			var foot := at + over * 0.03 - ahead * (0.045 * pair - 0.012)
			var way := (turn.z * hand - ahead * (0.02 + 0.3 * pair) + over * 0.1).normalized()
			var chord := way.cross(over).normalized() * hand
			var long := 0.32 - 0.02 * pair
			m.surface(26, 24, func(along: float, around: float) -> Vector3:
					var wide := 0.044 * pow(maxf(sin(PI * clampf(0.06 + 0.93 * along, 0.0, 1.0)), 0.0), 0.42) * (1.0 + 0.25 * pair * (1.0 - along))
					return foot + way * long * along + chord * cos(TAU * around) * wide + over * (sin(TAU * around) * 0.0028 + 0.006 * sin(along * 9.0)),
				func(along: float, around: float) -> Color:
					var across := cos(TAU * around)
					var veins := smoothstep(0.75, 0.98, absf(sin(across * 8.0 + along * 2.0))) + smoothstep(0.9, 0.99, absf(sin(along * 34.0 + across * 3.0)))
					var mark := smoothstep(0.03, 0.02, absf(along - 0.85)) * smoothstep(0.3, 0.6, across * (1.0 if hand * 1.0 > 0.0 else 1.0))
					return Color("bccac4").lerp(Color("7d8c88"), 0.4 * minf(veins, 1.0)).lerp(INK, mark))
		for leg in 3:
			m.limb([at + ahead * (0.03 - 0.02 * leg) - over * 0.035 + turn.z * hand * 0.012, at + ahead * (0.05 - 0.035 * leg) - over * 0.05 + turn.z * hand * 0.04, at + ahead * (0.045 - 0.035 * leg) - over * 0.085 + turn.z * hand * 0.008], [0.005, 0.0045, 0.003], INK, INK, 1.0, Vector3.UP, 6, 10)


static func _grey_wagtail(root: Node3D, m: FindMesh) -> void:
	_shore(root, m)
	_stone(m, Vector3(-0.01, 0.08, 0.04), Vector3(0.24, 0.14, 0.18), PALE_STONE, 0.3)
	var slate := Color("7f8590")
	var yellow := Color("d6b84a")
	var turn := Basis(Vector3.UP, -0.62) * Basis(Vector3.BACK, 0.12)
	var size := 0.78
	var place := _perched(m, Vector3(-0.02, 0.37, 0.05), turn, size, func(along: float, around: float) -> Color:
			var under := smoothstep(-0.15, 0.35, sin(TAU * around))
			return slate.lerp(yellow, under).darkened(_rows(along, around, 0.06)),
		func(out: Vector3) -> Color:
			var brow := smoothstep(0.14, 0.06, absf(out.y - 0.42 - 0.1 * out.x)) * smoothstep(0.3, 0.5, absf(out.z))
			var throat := smoothstep(-0.12, -0.3, out.y) * smoothstep(-0.3, 0.2, out.x)
			return slate.lerp(CREAM, brow).lerp(Color("4a4448"), throat),
		func(along: float, around: float) -> Color: return Color("5a5558").darkened(_vanes(along, around)).lerp(CREAM, 0.6 * smoothstep(0.8, 0.95, sin(around * TAU * 6.0 + along * 5.0)) * smoothstep(0.35, 0.5, along)), Color("4a464a"), 0.32, INK, 0.095, 0.012, 0.86)
	for side: float in [-1.0, 1.0]:
		MOSSY._bird_leg(m, place.call(0.02, -0.08, side * 0.045), Vector3(0.0, 0.205, 0.07) + Vector3(-0.58, 0.0, 0.81) * side * 0.04, turn, Color("a08a7c"), 0.0095)
		m.limb([place.call(-0.2, -0.004, side * 0.03), place.call(-0.52, -0.012, side * 0.044)], [0.011, 0.013, 0.006], CREAM, CREAM, 0.4, turn * Vector3.UP, 8, 10)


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

static func _alpine_chough(m: FindMesh) -> void:
	_turf(m, Vector2(0.44, 0.34), 0.6)
	_stone(m, Vector3(0.0, 0.13, 0.0), Vector3(0.32, 0.18, 0.22), PALE_STONE, 0.6)
	var black := Color("454049")
	var turn := Basis(Vector3.UP, -0.6) * Basis(Vector3.BACK, 0.22)
	var gloss := func(along: float, around: float) -> Color: return black.lightened(0.1 * smoothstep(0.2, 0.9, cos(TAU * (around - 0.72)))).darkened(_rows(along, around, 0.16))
	var place := _perched(m, Vector3(-0.02, 0.475, 0.03), turn, 0.98, gloss,
		func(out: Vector3) -> Color: return black.lightened(0.07 * smoothstep(0.0, 0.9, out.y)),
		func(along: float, around: float) -> Color: return black.lightened(0.08).darkened(_vanes(along, around, 0.3)), black, 0.15, Color("d9b545"), 0.088, 0.02)
	for side: float in [-1.0, 1.0]:
		m.lump(place.call(0.2375, 0.2185, side * 0.073), Vector3.ONE * 0.005, CREAM, CREAM, 0.0, Basis.IDENTITY, 6)
		MOSSY._bird_leg(m, place.call(0.01, -0.09, side * 0.05), Vector3(0.02, 0.322, 0.06) + Vector3(-0.56, 0.0, 0.83) * side * 0.055, turn, Color("b9543e"), 0.0135)


static func _apollo(m: FindMesh) -> void:
	_turf(m, Vector2(0.42, 0.34), 0.6)
	_stone(m, Vector3(-0.24, 0.07, -0.12), Vector3(0.16, 0.1, 0.13), PALE_STONE, 0.5)
	# A thistle head to drink from.
	var top := Vector3(0.0, 0.36, 0.0)
	m.limb([Vector3(0.05, 0.03, -0.02), Vector3(0.03, 0.2, 0.0), top], [0.018, 0.015, 0.014], LEAF.darkened(0.1), LEAF, 1.0, Vector3.BACK, 9, 14)
	for i in 6:
		m.leaf(Vector3(0.045 - 0.004 * i, 0.05 + 0.04 * i, -0.015), i * 2.4, 0.85, -0.4, 0.18 - 0.012 * i, 0.05, [0.3, 0.8, 0.55, 1.0, 0.5, 0.75, 0.3, 0.05], DARK_LEAF.lerp(LEAF, 0.3), {"sway": 0.0, "healthy": 0.0, "ruffle": 0.02})
	m.lump(top + Vector3.UP * 0.02, Vector3(0.055, 0.055, 0.055), DARK_LEAF, Color("7b7a5c"), 0.06, Basis.IDENTITY, 14)
	for i in 60:
		var ray := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var open := sqrt((i + 0.5) / 60.0)
		m.limb([top + Vector3.UP * 0.05 + ray * 0.02 * open, top + Vector3.UP * (0.125 - 0.035 * open) + ray * 0.085 * open], [0.005, 0.0045, 0.002], Color("955c94"), Color("b583ae"), 1.0, Vector3.BACK, 5)
	# White wings like old paper, with black patches and red eye spots ringed in black.
	var at := top + Vector3(0.0, 0.135, 0.03)
	var ahead := Vector3(-0.25, 0.5, -0.83).normalized()
	var side := Vector3(1.0, 0.05, -0.27).normalized()
	side = (side - ahead * side.dot(ahead)).normalized()
	var over := side.cross(ahead).normalized()
	var paper := Color("e2ddcf")
	for hand: float in [-1.0, 1.0]:
		for pair in 2:
			var fore := pair == 0
			var way := (side * hand + ahead * (0.42 if fore else -0.62) + over * 0.26).normalized()
			var chord := (over.cross(way)).normalized() * hand
			var long := 0.29 if fore else 0.235
			var spots := [[0.33, 0.42, 0.075, INK], [0.55, 0.45, 0.075, INK], [0.75, 0.5, 0.05, INK]] if fore else [[0.5, 0.45, 0.115, Color("b8463c")], [0.72, -0.35, 0.1, Color("b8463c")]]
			m.surface(76, 110, func(along: float, around: float) -> Vector3:
					var wide := (0.1 if fore else 0.115) * pow(maxf(sin(PI * clampf(0.05 + 0.9 * pow(along, 0.8), 0.0, 1.0)), 0.0), 0.62)
					return at + ahead * (0.03 if fore else -0.02) + way * long * along + chord * cos(TAU * around) * wide + over * (sin(TAU * around) * 0.0035 * (1.2 - along) + 0.018 * sin(PI * along)),
				func(along: float, around: float) -> Color:
					var across := cos(TAU * around)
					var color := paper.darkened(0.12 * smoothstep(0.86, 0.99, absf(sin(across * 6.0 + along * 1.5))))
					for spot: Array in spots:
						var off := Vector2(along - spot[0], (across - spot[1]) * 0.33).length()
						if spot[3] == INK:
							color = color.lerp(Color("4a4448"), smoothstep(spot[2], spot[2] * 0.7, off))
						else:
							color = color.lerp(Color("4a4448"), smoothstep(spot[2], spot[2] * 0.86, off)).lerp(spot[3], smoothstep(spot[2] * 0.76, spot[2] * 0.62, off)).lerp(CREAM, smoothstep(spot[2] * 0.3, spot[2] * 0.18, off))
					return color.lerp(Color("9a978f"), 0.75 * smoothstep(0.87, 0.95, along)))
	# A furry body.
	m.skin([at + ahead * 0.085, at + ahead * 0.02, at - ahead * 0.08, at - ahead * 0.14], [0.018, 0.027, 0.026, 0.022, 0.018, 0.009], func(along: float, around: float) -> Color: return Color("5b5352").lerp(Color("a59a86"), 0.6 * smoothstep(0.2, 0.8, sin(along * 34.0 + around * 40.0))), 1.0, over, 16, 34)
	for hand: float in [-1.0, 1.0]:
		m.lump(at + ahead * 0.092 + side * hand * 0.014, Vector3.ONE * 0.0095, INK, INK, 0.0, Basis.IDENTITY, 8)
		m.limb([at + ahead * 0.095 + side * hand * 0.006, at + ahead * 0.16 + side * hand * 0.045 + over * 0.03, at + ahead * 0.19 + side * hand * 0.06 + over * 0.035], [0.0032, 0.0028, 0.0085], CREAM.darkened(0.15), INK, 1.0, Vector3.UP, 6, 12)
		for leg in 2:
			m.limb([at + ahead * (0.03 - 0.03 * leg) - over * 0.015, at + ahead * (0.03 - 0.04 * leg) + side * hand * 0.035 - over * 0.035, at + side * hand * 0.03 - over * 0.075], [0.004, 0.0035, 0.0025], INK, INK, 1.0, Vector3.UP, 6, 8)


static func _nutcracker(m: FindMesh) -> void:
	_turf(m, Vector2(0.42, 0.34), 0.6)
	MOSSY._billet(m, Vector3(0.0, 0.0, 0.0), Vector3(-0.02, 0.34, 0.0), 0.15, 0.25, Color("7d6555"), 0.14)
	var brown := Color("6e5344")
	var turn := Basis(Vector3.UP, -0.6) * Basis(Vector3.BACK, 0.16)
	var speckled := func(along: float, around: float) -> Color:
		# White drops all over, but none on its cap.
		var row := along * 17.0
		var shift := 0.5 * fposmod(floorf(row), 2.0)
		var cell := Vector2(fposmod(row, 1.0) - 0.5, fposmod(around * 12.0 + shift, 1.0) - 0.5)
		return brown.lerp(CREAM, smoothstep(0.34, 0.2, cell.length()) * smoothstep(0.06, 0.16, along))
	var place := _perched(m, Vector3(-0.02, 0.51, 0.02), turn, 0.98, speckled,
		func(out: Vector3) -> Color: return brown.lerp(Color("4d3a34"), smoothstep(0.25, 0.5, out.y)).lerp(CREAM, 0.75 * smoothstep(0.35, 0.75, sin(out.x * 17.0) * sin(out.z * 15.0 + out.y * 8.0)) * smoothstep(0.3, 0.1, out.y)),
		func(along: float, around: float) -> Color: return Color("453b40").darkened(_vanes(along, around)), Color("453b40"), 0.12, INK, 0.13, 0.012, 1.02)
	m.limb([place.call(-0.355, -0.013, -0.04), place.call(-0.355, -0.013, 0.04)], [0.013, 0.015, 0.013], CREAM, CREAM, 0.5, turn * Vector3.UP, 8, 8)
	for side: float in [-1.0, 1.0]:
		MOSSY._bird_leg(m, place.call(0.01, -0.09, side * 0.05), Vector3(0.0, 0.345, 0.05) + Vector3(-0.56, 0.0, 0.83) * side * 0.05, turn, Color("4d4345"), 0.013)
	# The nut that it has just picked out.
	m.lump(place.call(0.405, 0.19, 0), Vector3(0.026, 0.019, 0.018), Color("8a5a38"), Color("a8744a"), 0.0, turn, 11)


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
