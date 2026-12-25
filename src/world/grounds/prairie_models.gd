extends "res://src/world/find_model.gd"
## What lives in the tallgrass and by the creek of Prairie Rise, and the plants that grow there.

const STRAW := Color("c2a468")
const COPPER := Color("a8653f")
const PEBBLE := Color("a89a86")
const MUD := Color("7d6a50")


## Builds one model, or answers that it knows none by that name.
static func add(id: String, root: Node3D, m: FindMesh) -> bool:
	match id:
		"killdeer_nest":
			_killdeer_nest(m)
		"ground_squirrel":
			_ground_squirrel(m)
		"monarch":
			_monarch(m)
		"blazing_star":
			_blazing_star(m)
		"coneflower_seeds":
			_coneflower_seeds(m)
		"harvest_mouse":
			_harvest_mouse(m)
		"garter_snake":
			_garter_snake(m)
		"leopard_frog":
			_leopard_frog(root, m)
		"painted_turtle":
			_painted_turtle(root, m)
		"crayfish":
			_crayfish(root, m)
		"caddis_case":
			_caddis_case(root, m)
		"river_mussel":
			_river_mussel(root, m)
		"raccoon_tracks":
			_raccoon_tracks(m)
		"meadowlark":
			_meadowlark(m)
		"dung_beetle":
			_dung_beetle(m)
		"snowy_owl":
			_snowy_owl(m)
		"tallgrass_green":
			_tallgrass(m, false)
		"tallgrass_gold":
			_tallgrass(m, true)
		"prairie_spring":
			_spring_flowers(m)
		"prairie_summer":
			_summer_flowers(m)
		"prairie_dry":
			_dry_heads(m)
		"short_grass":
			_short_grass(m)
		"seedlings":
			_seedlings(m)
		"wild_sunflowers":
			_wild_sunflowers(m)
		"tumbleweed":
			_tumbleweed(m)
		"stock_tank":
			_stock_tank(m)
		"beaver_stump":
			_beaver_stump(m)
		_:
			return false
	return true


# --- Shared -----------------------------------------------------------------------------------

## A small bird that looks along +X before "turn". "back" shades its body by the share along it
## from tail to neck and the share around it, and "face" shades its head by direction.
static func _bird(m: FindMesh, at: Vector3, turn: Basis, size: float, back: Callable, face: Callable, wing: Color, wing_tip: Color, bill: Color, bill_length: float, bar := 0.0, detail := Vector2i(16, 36)) -> void:
	var place := func(x: float, y: float, z: float) -> Vector3: return at + turn * Vector3(x, y, z) * size
	m.skin([place.call(-0.36, -0.02, 0), place.call(-0.2, 0.0, 0), place.call(0.0, 0.0, 0), place.call(0.115, 0.055, 0), place.call(0.17, 0.135, 0), place.call(0.195, 0.205, 0)],
		[0.024 * size, 0.055 * size, 0.11 * size, 0.128 * size, 0.125 * size, 0.107 * size, 0.09 * size, 0.074 * size, 0.045 * size], back, 1.0, turn * Vector3.UP, detail.x, detail.y)
	m.orb(place.call(0.203, 0.202, 0), Vector3(0.09, 0.08, 0.077) * size, face, turn, 14)
	m.limb([place.call(0.27, 0.2, 0), place.call(0.3 + bill_length, 0.184, 0)], [0.02 * size, 0.005 * size], bill, bill, 0.8, turn * Vector3.UP, 7)
	for side: float in [-1.0, 1.0]:
		m.lump(place.call(0.24, 0.216, side * 0.063), Vector3.ONE * 0.0155 * size, INK, INK, 0.0, Basis.IDENTITY, 7)
		# A folded wing: a rounded shoulder, and long feathers crossed over the tail.
		m.surface(12, 8, func(along: float, down: float) -> Vector3:
			var x := lerpf(0.115, -0.3, along)
			var high := 0.085 * sqrt(sin(PI * clampf(0.02 + 0.95 * along, 0.0, 1.0)))
			var bulge := 0.126 * sqrt(maxf(0.0, 1.0 - pow(absf(along - 0.34) / 0.8, 2.0)))
			return place.call(x, 0.045 - 0.055 * along + high * (0.5 - down) * 1.7, side * (bulge * (0.72 + 0.3 * sin(PI * clampf(down * 0.9 + 0.1, 0.0, 1.0))))),
			func(along: float, down: float) -> Color: return wing.lerp(wing_tip, smoothstep(0.45, 0.75, along + 0.12 * sin(down * 16.0))).lerp(CREAM, bar * smoothstep(0.075, 0.035, absf(along - 0.42 + 0.12 * (down - 0.5)))), false)


## A shallow edge of the creek: clear water over gravel, with stones and a sedge behind it.
static func _shallows(root: Node3D, m: FindMesh) -> void:
	var first := m.count()
	m.ground(Vector2(0.54, 0.48), func(x: float, z: float) -> float: return 0.045 + 0.02 * smoothstep(0.66, 0.8, Vector2(x / 0.54, z / 0.48).length()),
		func(x: float, z: float) -> Color:
			var off := Vector2(x / 0.5, z / 0.45).length() + 0.05 * sin(x * 13.0 + z * 9.0)
			var water := Color("5f8478").lerp(Color("88a08a"), smoothstep(0.4, 0.66, off)).lightened(0.05 * sin(x * 23.0 + 4.0 * sin(z * 17.0)))
			return water.lerp(MUD, smoothstep(0.68, 0.75, off)), 16, 44, 0.08)
	m.overgrow(first, func(at: Vector3) -> float: return lerpf(FindMesh.BARE, 1.0, smoothstep(0.78, 0.98, Vector2(at.x / 0.54, at.z / 0.48).length())))
	for i in 6:
		var angle: float = [2.55, 3.2, 3.95, 4.7, 5.5, 6.1][i]
		var size: float = [0.17, 0.11, 0.2, 0.13, 0.18, 0.11][i]
		GardenKit.part(root, SHINGLE if i % 2 else BANK, GardenKit.Finish.MASONRY, Color("d6cab6").darkened(0.06 * (i % 3)), Vector3(cos(angle) * 0.5, 0.04, sin(angle) * 0.45), Vector3(0, i * 67, 0), Vector3(1.15, 0.8, 1.0) * size * (3.6 if i % 2 else 1.0))
	for tuft: Vector3 in [Vector3(-0.44, 0.02, -0.26), Vector3(0.4, 0.02, -0.34)]:
		for i in 13:
			m.leaf(tuft + _ring(i, 13, 0.035), i * 2.4, 1.42 - 0.03 * (i % 6), 0.5 - 0.17 * (i % 5), 0.42 + 0.05 * (i * 5 % 4), 0.022, [0.8, 1.0, 0.9, 0.6, 0.08], DARK_LEAF.lerp(LEAF, 0.3 * (i % 3)), {"sway": 0.08})


## Small rounded stones scattered over a patch of ground.
static func _pebbles(m: FindMesh, count: int, radius: float, high: float, keep_clear := 0.0) -> void:
	for i in count:
		var at := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4) * lerpf(keep_clear, radius, sqrt((i + 0.5) / count))
		var size := 0.022 + 0.009 * (i * 7 % 4)
		var tone := [PEBBLE, Color("8f8577"), Color("c2b39a"), Color("a08268")][i % 4] as Color
		m.lump(at + Vector3.UP * high, Vector3(1.25, 0.62, 1.0) * size, tone.darkened(0.12), tone, 0.14, Basis(Vector3.UP, i * 1.7), 6)


# --- The tallgrass ----------------------------------------------------------------------------

static func _killdeer_nest(m: FindMesh) -> void:
	var scrape := Vector3(0.13, 0.0, 0.16)
	m.ground(Vector2(0.56, 0.48), func(x: float, z: float) -> float:
		return 0.045 + 0.008 * sin(x * 15.0) * cos(z * 13.0) - 0.035 * smoothstep(0.2, 0.05, Vector2(x - scrape.x, z - scrape.z).length()),
		func(x: float, z: float) -> Color: return Color("a08864").darkened(0.08 + 0.08 * sin(x * 9.0 + z * 7.0) + 0.14 * smoothstep(0.2, 0.08, Vector2(x - scrape.x, z - scrape.z).length())), 20, 44)
	_pebbles(m, 44, 0.44, 0.045)
	# Four eggs lie with their points together.
	for i in 4:
		var out := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 4.0 + 0.5)
		var turn := _facing((out + Vector3.UP * 0.22).normalized())
		m.surface(18, 20, func(down: float, around: float) -> Vector3:
			var tilt := PI * down
			var wide := sin(tilt) * (0.047 + 0.012 * cos(tilt))
			return scrape + out * 0.062 + Vector3.UP * 0.06 + turn * Vector3(cos(TAU * around) * wide, cos(tilt) * 0.07, sin(TAU * around) * wide),
			func(down: float, around: float) -> Color:
				var spots := sin(around * TAU * 5.0 + 3.0 * sin(down * 17.0 + i)) * sin(down * 31.0 + 2.0 * sin(around * TAU * 3.0))
				return Color("cdbb95").lerp(Color("54443a"), smoothstep(0.42, 0.62, spots)))
	var brown := Color("8d6d4c")
	var white := Color("e6dfd0")
	var turn := Basis(Vector3.UP, 0.3) * Basis(Vector3.BACK, 0.12)
	var at := Vector3(-0.17, 0.325, -0.08)
	_bird(m, at, turn, 0.92, func(along: float, around: float) -> Color:
			var above := smoothstep(-0.05, 0.3, -sin(TAU * around))
			var body := white.lerp(brown, above).lerp(Color("bf7d48"), above * smoothstep(0.25, 0.12, along))
			# Two dark bands cross the white breast.
			var band := maxf(smoothstep(0.038, 0.018, absf(along - 0.56)), smoothstep(0.034, 0.018, absf(along - 0.7)))
			return body.lerp(INK, band * (1.0 - 0.75 * above)),
		func(out: Vector3) -> Color:
			var crown := white.lerp(brown, smoothstep(0.1, 0.25, out.y + 0.3 * maxf(-out.x, 0.0)))
			return crown.lerp(INK, smoothstep(0.13, 0.05, absf(out.y + 0.12 - 0.25 * out.x)) * smoothstep(0.95, 0.75, out.x) * 0.85).lerp(white, smoothstep(0.88, 0.95, out.x) * smoothstep(-0.2, 0.1, out.y)),
		brown, Color("5a4638"), INK, 0.07)
	for side: float in [-1.0, 1.0]:
		var hip := at + turn * Vector3(0.0, -0.08, side * 0.045)
		var knee := hip + turn * Vector3(-0.03, -0.09, 0.0)
		var foot := Vector3(knee.x + 0.035, 0.055, knee.z)
		m.limb([hip, knee, foot], [0.02, 0.011, 0.009], Color("b59a7a"), Color("b59a7a"), 1.0, Vector3.BACK, 6)
		for toe in 3:
			m.limb([foot, foot + Vector3(0.055, -0.006, (toe - 1) * 0.032)], [0.008, 0.004], Color("b59a7a"), Color("a08563"), 1.0, Vector3.UP, 5)


static func _ground_squirrel(m: FindMesh) -> void:
	_burrow(m, Vector3(0.28, 0.0, 0.02))
	var tan := Color("b08a58")
	var dark := Color("6b4c34")
	var pale := Color("dcc79c")
	var turn := Basis(Vector3.UP, 2.25)
	var at := Vector3(-0.12, 0.0, 0.06)
	var place := func(x: float, y: float, z: float) -> Vector3: return at + turn * Vector3(x, y, z)
	var stripes := func(around: float) -> Color:
		# Seven dark bands down the back, with pale lines between them.
		var off := absf(fposmod(around, 1.0) - 0.75) * 2.0
		return dark.lerp(pale, 0.5 + 0.5 * cos(off * TAU * 6.0)).lerp(tan, 0.18).lerp(pale, smoothstep(0.56, 0.72, off))
	# It stands bolt upright on its haunches, and its back curves up into its skull.
	m.skin([place.call(-0.04, 0.03, 0), place.call(-0.055, 0.15, 0), place.call(-0.035, 0.3, 0), place.call(0.005, 0.42, 0), place.call(0.05, 0.51, 0), place.call(0.1, 0.53, 0)], [0.05, 0.112, 0.124, 0.12, 0.108, 0.092, 0.078, 0.07, 0.066, 0.05, 0.02],
		func(along: float, around: float) -> Color:
			var color: Color = stripes.call(around)
			var off := absf(fposmod(around, 1.0) - 0.75) * 2.0
			# Every other dark band is broken by a row of pale dots.
			var dots := smoothstep(0.35, 0.8, sin(along * 74.0)) * smoothstep(0.03, 0.012, minf(absf(off - 0.083), absf(off - 0.25)))
			return color.lerp(pale, dots).lerp(tan, smoothstep(0.74, 0.84, along) * smoothstep(0.66, 0.5, off)), 1.0, turn * Vector3.LEFT, 40, 70)
	m.orb(place.call(0.07, 0.527, 0), Vector3(0.088, 0.068, 0.064), func(out: Vector3) -> Color: return tan.lerp(dark, 0.4 * smoothstep(0.4, 0.9, out.y)).lerp(pale, smoothstep(0.0, -0.5, out.y)), turn, 14)
	m.skin([place.call(0.08, 0.525, 0), place.call(0.14, 0.513, 0), place.call(0.172, 0.507, 0)], [0.058, 0.042, 0.025, 0.012], func(_along: float, around: float) -> Color: return tan.lerp(pale, smoothstep(-0.2, 0.4, sin(TAU * around))), 0.9, Vector3.UP, 12, 12)
	m.lump(place.call(0.176, 0.511, 0), Vector3(0.008, 0.008, 0.01), INK, INK, 0.0, turn, 6)
	for side: float in [-1.0, 1.0]:
		m.lump(place.call(0.1, 0.547, side * 0.052), Vector3.ONE * 0.0155, INK, INK, 0.0, Basis.IDENTITY, 7)
		m.lump(place.call(0.015, 0.578, side * 0.046), Vector3(0.02, 0.024, 0.014), tan, tan.darkened(0.1), 0.0, turn, 7)
		# The haunches swell out of the hips, and end in long, narrow feet.
		m.limb([place.call(-0.055, 0.15, side * 0.05), place.call(0.0, 0.1, side * 0.082), place.call(0.045, 0.05, side * 0.085), place.call(0.0, 0.025, side * 0.085)], [0.055, 0.078, 0.066, 0.03], tan, tan, 1.0, Vector3.UP, 12, 18)
		m.limb([place.call(-0.02, 0.022, side * 0.085), place.call(0.07, 0.024, side * 0.092), place.call(0.12, 0.018, side * 0.096)], [0.016, 0.024, 0.021, 0.012], pale, pale, 0.75, Vector3.UP, 9, 12)
		for toe in 3:
			m.limb([place.call(0.11, 0.018, side * 0.096 + (toe - 1) * 0.011), place.call(0.15, 0.01, side * 0.098 + (toe - 1) * 0.016)], [0.009, 0.004], pale, dark, 1.0, Vector3.UP, 5)
		m.limb([place.call(0.0, 0.42, side * 0.045), place.call(0.05, 0.37, side * 0.078), place.call(0.1, 0.3, side * 0.062), place.call(0.145, 0.335, side * 0.024)], [0.02, 0.032, 0.026, 0.02, 0.01], tan, pale, 1.0, Vector3.UP, 9, 16)
	m.limb([place.call(-0.09, 0.06, 0), place.call(-0.2, 0.05, 0.02), place.call(-0.32, 0.1, 0.05), place.call(-0.41, 0.17, 0.05)], [0.03, 0.038, 0.034, 0.012], tan, dark, 0.7, Vector3.UP, 9, 16)


static func _monarch(m: FindMesh) -> void:
	var green := Color("7a9464")
	var stalk := [Vector3(0, 0, -0.03), Vector3(0.02, 0.45, -0.04), Vector3(-0.01, 0.9, 0.0)]
	m.limb(stalk, [0.026, 0.02, 0.014], green, green, 1.0, Vector3.BACK, 9, 12)
	# Broad leaves stand in pairs, each pair across the one below.
	for i in 5:
		var at := FindMesh._bend(stalk, 0.2 + 0.17 * i)
		for side in 2:
			var heading := 0.35 + PI * side + PI / 2.0 * (i % 2)
			m.leaf(at, heading, 0.62, -0.25, 0.36 - 0.035 * i, 0.15 - 0.012 * i, [0.25, 0.8, 1.0, 0.95, 0.7, 0.12], green.lerp(LEAF, 0.35 * (i % 2)), {"cup": 0.25, "vein": Color("9fb37c"), "sway": 0.02})
	for ball: Array in [[Vector3(-0.01, 0.98, 0.01), 0.1], [Vector3(0.12, 0.83, 0.07), 0.075]]:
		m.limb([FindMesh._bend(stalk, 0.85), ball[0]], [0.011, 0.009], green, green, 1.0, Vector3.BACK, 6)
		m.lump(ball[0], Vector3.ONE * ball[1] * 0.72, Color("a5708a"), Color("b8829a"), 0.08, Basis.IDENTITY, 8)
		for i in 26:
			var tilt := acos(1.0 - 1.65 * (i + 0.5) / 26.0)
			var out := Vector3(sin(tilt) * cos(i * 2.4), cos(tilt), sin(tilt) * sin(i * 2.4))
			_bloom(m, ball[0] + out * ball[1], out, 5, 0.034, Color("c98aa0") if i % 3 else Color("d9a6b4"), Color("e6c6c4"), 0.4, 0.55, 0.32)
	# The caterpillar hangs on to a leaf it has eaten into.
	var hold := [Vector3(0.1, 0.4, 0.13), Vector3(0.18, 0.435, 0.165), Vector3(0.265, 0.435, 0.18), Vector3(0.36, 0.4, 0.165), Vector3(0.42, 0.335, 0.14)]
	m.skin(hold, [0.032, 0.044, 0.047, 0.047, 0.045, 0.032], func(along: float, _around: float) -> Color:
			var ring := fposmod(along * 10.0, 1.0)
			return INK if ring < 0.36 else Color("e6dfc4") if ring < 0.62 else Color("d9b03a"), 1.0, Vector3.UP, 12, 70)
	var head_turn := Basis(Vector3.UP, 0.2) * Basis(Vector3.BACK, -0.75)
	m.orb((hold[4] as Vector3) + Vector3(0.016, -0.022, -0.004), Vector3(0.036, 0.034, 0.034), func(out: Vector3) -> Color: return INK.lerp(Color("d9c04a"), smoothstep(0.45, 0.8, sin(out.z * 9.0 + 1.5)) * smoothstep(-0.2, 0.2, out.x)), head_turn, 12)
	for tip: Array in [[hold[4], Vector3(0.05, 0.08, 0.03)], [hold[0], Vector3(-0.03, 0.06, 0.03)]]:
		for side: float in [-1.0, 1.0]:
			var foot: Vector3 = tip[0] + Vector3(0, 0.025, side * 0.018)
			m.limb([foot, foot + tip[1] * Vector3(0.6, 1.0, side), foot + tip[1] * Vector3(1.4, 1.35, side * 1.6)], [0.007, 0.004], INK, INK, 1.0, Vector3.BACK, 5)
	m.leaf(Vector3(0.0, 0.3, -0.02), 0.44, 0.5, -0.45, 0.46, 0.14, [0.3, 0.85, 1.0, 0.95, 0.6, 0.3], green, {"cup": 0.2, "vein": Color("9fb37c"), "sway": 0.0})


## One stem of blazing star. It opens from the top of the spike down.
static func _spike(m: FindMesh, foot: Vector3, tall: float, share_open: float, seed: int) -> void:
	var top := foot * 1.35 + Vector3.UP * tall
	var stalk := [foot, foot.lerp(top, 0.5) + foot.normalized() * 0.015, top]
	m.limb(stalk, [0.012, 0.01, 0.007], LEAF, LEAF, 1.0, Vector3.BACK, 6, 8)
	for i in 22:
		m.leaf(FindMesh._bend(stalk, 0.05 + 0.02 * i), i * 2.4 + seed, 0.85, -0.1, 0.2 - 0.006 * i, 0.017, [0.7, 1.0, 0.7, 0.1], LEAF.darkened(0.08 * (i % 3)), {"sway": 0.04})
	for i in 34:
		var share := i / 33.0
		var at := FindMesh._bend(stalk, 0.5 + 0.49 * share)
		var out := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var is_open := share > 1.0 - share_open
		var purple := Color("8f5aa6").lerp(Color("b182c2"), 0.5 * (i % 3))
		if not is_open:
			# Closed heads are small, scaly and pressed to the stem.
			m.lump(at + out * 0.009, Vector3(0.011, 0.018, 0.011), Color("71804e"), Color("7c8a58"), 0.0, Basis.IDENTITY, 6)
			for k in 3:
				m.petal(at + out * 0.012 - Vector3.UP * 0.012, (Vector3.UP + out * 0.35 + out.cross(Vector3.UP) * 0.5 * (k - 1)).normalized(), out, 0.032, 0.013, [0.8, 1.0, 0.7, 0.1], Color("7f8f58"), -0.2, {"tip": Color("93709a"), "sway": 0.0, "flop": 0.0})
			continue
		var taper := 1.0 - 0.45 * smoothstep(0.75, 1.0, share)
		# Each head is a tuft of curling threads.
		m.crop_part(PlantMesh.FLORETS, at + out * 0.026 * taper, 0.036 * taper, purple, 0.0, 0.0, 0.0, _facing((out + Vector3.UP * 0.3).normalized()))
		for k in 6:
			var away := (out + Vector3(sin(k * 2.4 + i), 0.4 * cos(k * 1.9), cos(k * 2.4 + i)) * 0.7).normalized()
			m.petal(at + out * 0.03, away, away.cross(Vector3.UP).normalized(), 0.062 * taper, 0.014, [0.7, 1.0, 0.8, 0.3], purple.lightened(0.12), 0.7, {"sway": 0.0, "flop": 0.0})


static func _blazing_star(m: FindMesh) -> void:
	for i in 4:
		_spike(m, _ring(i, 4, 0.09), [0.98, 0.78, 0.88, 0.64][i], [0.75, 0.4, 0.6, 0.25][i], i)
	for i in 18:
		m.leaf(_ring(i, 18, 0.07), i * 2.4, 1.2, 0.15, 0.34, 0.02, [0.7, 1.0, 0.9, 0.5, 0.08], DARK_LEAF.lerp(LEAF, 0.4 * (i % 3)), {"sway": 0.06})


static func _cone(m: FindMesh, at: Vector3, face: Vector3, size: float, color: Color, tip: Color) -> void:
	var turn := _facing(face)
	m.lump(at + face * size * 0.5, Vector3(0.84, 0.92, 0.84) * size, color.darkened(0.2), color.darkened(0.08), 0.05, turn, 8)
	# Short, stout bristles overlap in spirals from the rim to the tip.
	for i in 96:
		var share := (i + 0.5) / 96.0
		var tilt := acos(1.0 - 1.4 * share)
		var out := Vector3(sin(tilt) * cos(i * 2.4), cos(tilt), sin(tilt) * sin(i * 2.4))
		var foot := at + turn * (out * Vector3(0.78, 0.88, 0.78) + Vector3.UP * 0.5) * size
		out = turn * out
		m.petal(foot, (out + face * 0.8).normalized(), out, size * 0.34, size * 0.22, [1.0, 0.75, 0.1], color.lightened(0.05 * (i % 3)), 0.0, {"tip": tip, "sway": 0.0, "flop": 0.0})


static func _coneflower_seeds(m: FindMesh) -> void:
	var stalk_color := Color("8a7250")
	var tops := []
	for i in 5:
		var foot := _ring(i, 5, 0.09)
		var top: Vector3 = foot * 2.3 + Vector3.UP * [0.78, 0.58, 0.86, 0.5, 0.68][i]
		tops.append(top)
		_stem(m, foot, top, stalk_color, 0.012)
		_cone(m, top, _tipped(foot, 0.25), 0.068, Color("74553f"), Color("a07a54"))
		for j in 3:
			m.leaf(foot.lerp(top, 0.15 + 0.16 * j), i * 1.3 + j * 2.4, 0.4, -1.3, 0.16 - 0.02 * j, 0.034, [0.3, 1.0, 0.8, 0.1], Color("93794f").darkened(0.08 * j), {"healthy": 0.0, "ruffle": 0.008})
	# A goldfinch in its winter coat leans down for a seed.
	var olive := Color("a8925a")
	var at: Vector3 = tops[2] + Vector3(-0.055, 0.15, 0.03)
	var turn := Basis(Vector3.UP, -0.35) * Basis(Vector3.BACK, 0.42)
	_bird(m, at, turn, 0.62, func(along: float, around: float) -> Color:
			var above := smoothstep(-0.1, 0.4, -sin(TAU * around))
			return Color("cdb87c").lerp(olive, above).lerp(INK, smoothstep(0.16, 0.07, along) * above),
		func(out: Vector3) -> Color: return olive.lerp(Color("d3b758"), smoothstep(0.25, -0.2, out.y) * smoothstep(-0.4, 0.4, out.x)),
		Color("3f3534"), Color("574945"), Color("b88f62"), 0.03, 1.0)
	for side: float in [-1.0, 1.0]:
		var hip := at + turn * Vector3(0.0, -0.1, side * 0.04) * 0.62
		m.limb([hip, (tops[2] as Vector3) + Vector3(0.01, 0.05, 0.03 * side)], [0.012, 0.008], Color("8f6f58"), Color("8f6f58"), 1.0, Vector3.BACK, 6)


static func _harvest_mouse(m: FindMesh) -> void:
	for i in 30:
		var foot := _ring(i, 30, 0.13 + 0.13 * (i % 3) / 2.0)
		if foot.z > 0.1 and absf(foot.x) < 0.13:
			continue # Nothing grows across the doorway.
		m.leaf(foot, i * 2.4, 1.5 - 0.05 * (i % 4), 0.95 - 0.18 * (i % 5), 0.86 + 0.09 * (i * 5 % 4), 0.024, [0.7, 1.0, 1.0, 0.9, 0.6, 0.08], STRAW.lerp(LEAF, 0.22 * (i % 4)), {"healthy": 0.0, "sway": 0.03})
	var hub := Vector3(0.0, 0.42, 0.03)
	var size := Vector3(0.2, 0.185, 0.19)
	m.lump(hub, size * 0.94, Color("8f7244"), Color("a4844f"), 0.05, Basis.IDENTITY, 14)
	# Blades are wound round the ball every which way.
	for i in 90:
		var tilt := acos(1.0 - 2.0 * (i + 0.5) / 90.0)
		var out := Vector3(sin(tilt) * cos(i * 2.4), cos(tilt), sin(tilt) * sin(i * 2.4))
		if out.z > 0.8:
			continue
		var along := out.cross(Vector3(sin(i * 1.7), 0.6, cos(i * 2.3))).normalized()
		var arc := []
		for k in 5:
			var way := (out + along * (k - 2) * 0.32).normalized()
			arc.append(hub + way * size * (0.98 + 0.05 * sin(PI * k / 4.0)))
		m.limb(arc, [0.006, 0.011, 0.01, 0.004], STRAW.darkened(0.07 * (i % 4)), STRAW.lightened(0.05 * (i % 3)), 0.45, out, 5, 8)
	# A dark doorway, with somebody in it.
	m.turned(hub + Vector3(0.0, 0.0, 0.158), _facing(Vector3.BACK), [Vector2(0.105, 0.0), Vector2(0.1, 0.03), Vector2(0.078, 0.032), Vector2(0.068, 0.0), Vector2(0.0, -0.012)], [STRAW, STRAW, Color("a4844f"), INK, INK], func(_along: float, around: float) -> Vector2: return Vector2(1.0 + 0.05 * sin(TAU * around * 7.0), 0.006 * sin(TAU * around * 5.0)), 30)
	var fur := Color("a0784e")
	var pale := Color("ddc7a4")
	var head := hub + Vector3(0.0, -0.012, 0.2)
	m.orb(head, Vector3(0.052, 0.048, 0.062), func(out: Vector3) -> Color: return pale.lerp(fur, smoothstep(-0.35, 0.05, out.y)), Basis(Vector3.RIGHT, 0.12), 12)
	m.lump(head + Vector3(0, -0.014, 0.062), Vector3(0.009, 0.008, 0.008), Color("b9807a"), Color("b9807a"), 0.0, Basis.IDENTITY, 6)
	for side: float in [-1.0, 1.0]:
		var ear := Basis(Vector3.UP, side * 0.45)
		m.lump(head + Vector3(side * 0.042, 0.05, -0.008), Vector3(0.028, 0.03, 0.009), fur.darkened(0.12), fur, 0.0, ear, 9)
		m.lump(head + Vector3(side * 0.043, 0.049, 0.0), Vector3(0.018, 0.02, 0.006), Color("c9988a"), Color("c9988a"), 0.0, ear, 8)
		m.lump(head + Vector3(side * 0.029, 0.013, 0.044), Vector3.ONE * 0.0125, INK, INK, 0.0, Basis.IDENTITY, 7)
		m.lump(head + Vector3(side * 0.035, -0.05, 0.035), Vector3(0.013, 0.012, 0.022), pale, pale, 0.0, Basis.IDENTITY, 6)
		for k in 2:
			m.limb([head + Vector3(side * 0.014, -0.014, 0.056), head + Vector3(side * 0.06, -0.01 + 0.018 * k, 0.062)], [0.002, 0.001], INK, INK, 1.0, Vector3.UP, 4)


static func _garter_snake(m: FindMesh) -> void:
	for i in 34:
		m.leaf(_ring(i, 34, 0.42 * sqrt(fposmod(i * 0.381, 1.0))) * Vector3(1.1, 1, 0.8), i * 2.4, 1.0, 0.1, 0.15 + 0.03 * (i % 4), 0.02, [0.7, 1.0, 0.8, 0.1], STRAW.lerp(LEAF, 0.3 * (i % 4)).darkened(0.1), {"healthy": 0.0, "sway": 0.05})
	var path := []
	var thick := []
	for i in 21:
		var t := i / 20.0
		path.append(Vector3(lerpf(0.52, -0.4, t), 0.055 + 0.012 * sin(t * 9.0), 0.2 * sin(t * 10.5 + 0.6) * (1.0 - 0.25 * t) + 0.02))
		thick.append(0.046 * smoothstep(0.0, 0.45, t) * (1.0 - 0.2 * smoothstep(0.75, 1.0, t)) + 0.006)
	# The neck lifts for a look round.
	path.append_array([Vector3(-0.44, 0.09, 0.03), Vector3(-0.42, 0.17, 0.1), Vector3(-0.36, 0.215, 0.17), Vector3(-0.325, 0.224, 0.205), Vector3(-0.29, 0.222, 0.24), Vector3(-0.265, 0.216, 0.263)])
	thick.append_array([0.036, 0.031, 0.031, 0.043, 0.035, 0.012])
	var dark := Color("4f4a38")
	var line := Color("d3bb62")
	m.skin(path, thick, func(along: float, around: float) -> Color:
			var off := absf(fposmod(around, 1.0) - 0.75) * 2.0
			var stripe := maxf(smoothstep(0.1, 0.05, off), smoothstep(0.09, 0.05, absf(off - 0.52)))
			var check := smoothstep(0.1, 0.5, sin(along * 210.0) * cos(off * 14.0)) * 0.35
			stripe *= smoothstep(0.93, 0.88, along)
			return dark.lerp(INK, check).lerp(line, stripe).lerp(Color("a9a878"), smoothstep(0.66, 0.78, off)), 0.86, Vector3.UP, 20, 150)
	var head := Vector3(-0.325, 0.224, 0.205)
	var turn := Basis(Vector3.UP, -0.72)
	for side: float in [-1.0, 1.0]:
		var eye := head + turn * Vector3(0.02, 0.012, side * 0.0345)
		m.lump(eye, Vector3(0.0125, 0.0125, 0.0075), Color("c98f4a"), Color("c98f4a"), 0.0, turn, 8)
		m.lump(eye + turn * Vector3(0.001, 0.0, side * 0.003), Vector3(0.0102, 0.0102, 0.0068), INK, INK, 0.0, turn, 8)
		m.limb([head + turn * Vector3(0.07, -0.01, 0.0), head + turn * Vector3(0.1, -0.012, 0.0), head + turn * Vector3(0.125, -0.004, side * 0.014)], [0.004, 0.0025], Color("b04a3e"), Color("b04a3e"), 1.0, Vector3.UP, 5)


# --- By the creek -----------------------------------------------------------------------------

static func _leopard_frog(root: Node3D, m: FindMesh) -> void:
	_shallows(root, m)
	GardenKit.part(root, BANK, GardenKit.Finish.MASONRY, Color("cfc2ac"), Vector3(0.0, 0.035, 0.05), Vector3(0, 40, 0), Vector3(0.42, 0.16, 0.36))
	var green := Color("7f9150")
	var pale := Color("dcd6b2")
	var turn := Basis(Vector3.UP, -0.75)
	var at := Vector3(-0.02, 0.15, 0.03)
	var place := func(x: float, y: float, z: float) -> Vector3: return at + turn * Vector3(x, y, z)
	m.skin([place.call(-0.17, 0.0, 0), place.call(-0.06, 0.055, 0), place.call(0.08, 0.105, 0), place.call(0.2, 0.115, 0)], [0.04, 0.088, 0.1, 0.098, 0.086, 0.066, 0.026],
		func(along: float, around: float) -> Color:
			var off := absf(fposmod(around, 1.0) - 0.75) * 2.0
			# Dark spots with pale edges, between two raised lines.
			var row := floorf(off * 5.0 + 0.5)
			var cell := Vector2(fposmod(along * 6.5 + 0.5 * absf(fmod(row, 2.0)), 1.0) - 0.5, (off * 5.0 - row) * 1.15)
			var spot := cell.length() * (1.0 + 0.12 * sin(row * 5.0 + floorf(along * 6.5) * 3.0))
			var skin := green.lerp(Color("b5b878"), smoothstep(0.44, 0.36, spot)).lerp(Color("4a4a30"), smoothstep(0.33, 0.27, spot))
			skin = skin.lerp(Color("c9b876"), smoothstep(0.045, 0.02, absf(off - 0.3)) * smoothstep(0.85, 0.75, along))
			return skin.lerp(pale, smoothstep(0.6, 0.72, off)), 0.82, turn * Vector3.UP, 56, 80)
	for side: float in [-1.0, 1.0]:
		m.lump(place.call(0.115, 0.168, side * 0.046), Vector3(0.046, 0.036, 0.034), green, green.darkened(0.06), 0.0, turn, 12)
		m.lump(place.call(0.125, 0.174, side * 0.066), Vector3(0.021, 0.021, 0.015), Color("cfa550"), Color("cfa550"), 0.0, turn, 9)
		m.lump(place.call(0.128, 0.175, side * 0.0755), Vector3(0.015, 0.011, 0.007), INK, INK, 0.0, turn, 8)
		# The long hind leg is folded up beside it.
		var bars := func(along: float, around: float) -> Color: return green.lerp(Color("4a4a30"), smoothstep(0.3, 0.6, sin(along * 24.0))).lerp(pale, smoothstep(0.1, 0.6, sin(TAU * around)))
		m.skin([place.call(-0.13, 0.03, side * 0.06), place.call(-0.04, 0.045, side * 0.125), place.call(0.055, 0.03, side * 0.14)], [0.042, 0.05, 0.034], bars, 1.0, Vector3.UP, 12, 20)
		m.skin([place.call(0.055, 0.03, side * 0.14), place.call(-0.05, 0.0, side * 0.155), place.call(-0.13, -0.025, side * 0.14)], [0.032, 0.028, 0.018], bars, 1.0, Vector3.UP, 10, 16)
		m.limb([place.call(0.1, 0.075, side * 0.03), place.call(0.125, 0.045, side * 0.085), place.call(0.12, -0.01, side * 0.105), place.call(0.16, -0.052, side * 0.1)], [0.022, 0.03, 0.022, 0.014], green, pale, 1.0, Vector3.BACK, 9, 14)
		for toe in 4:
			m.limb([place.call(-0.13, -0.03, side * 0.14), place.call(0.0 - 0.02 * toe, -0.042, side * (0.15 + 0.022 * toe))], [0.012, 0.006], green, pale, 0.7, Vector3.UP, 6)
			m.limb([place.call(0.16, -0.052, side * 0.1), place.call(0.215 - 0.012 * absf(toe - 1.5), -0.06, side * (0.07 + 0.024 * toe))], [0.009, 0.005], green, pale, 0.8, Vector3.UP, 5)


static func _painted_turtle(root: Node3D, m: FindMesh) -> void:
	_shallows(root, m)
	m.limb([Vector3(-0.5, 0.08, 0.02), Vector3(-0.1, 0.11, 0.07), Vector3(0.3, 0.09, 0.03), Vector3(0.52, 0.12, -0.04)], [0.06, 0.082, 0.075, 0.05], Color("7d6650"), Color("93795c"), 0.85, Vector3.UP, 12, 26)
	var shell := Color("4c5240")
	var red := Color("b8503c")
	var yellow := Color("d6bb58")
	var turn := Basis(Vector3.UP, -0.55) * Basis(Vector3.BACK, 0.12)
	var at := Vector3(-0.02, 0.2, 0.06)
	var place := func(x: float, y: float, z: float) -> Vector3: return at + turn * Vector3(x, y, z)
	m.surface(26, 72, func(out: float, around: float) -> Vector3:
			var angle := TAU * around
			var reach := sin(minf(out, 0.86) / 0.86 * PI * 0.5) * (1.0 - 0.3 * smoothstep(0.86, 1.0, out))
			var high := cos(minf(out, 0.86) / 0.86 * PI * 0.5) * 0.105 - 0.04 * smoothstep(0.86, 1.0, out)
			return place.call(cos(angle) * 0.205 * reach, high, sin(angle) * 0.155 * reach),
		func(out: float, around: float) -> Color:
			# Olive plates parted by pale seams, and red marks round the rim.
			var seams := maxf(smoothstep(0.05, 0.02, absf(fposmod(around * 8.0 + 0.5, 1.0) - 0.5) * out) * smoothstep(0.36, 0.42, out), smoothstep(0.03, 0.01, absf(out - 0.4)))
			seams = maxf(seams, smoothstep(0.03, 0.01, absf(out - 0.72)))
			var rim := smoothstep(0.76, 0.8, out) * smoothstep(0.1, 0.5, sin(TAU * around * 16.0))
			return shell.lerp(Color("8f8a5a"), seams * 0.7).lerp(red, rim).lerp(yellow, smoothstep(0.93, 0.98, out)))
	var striped := func(_along: float, around: float) -> Color: return Color("474a3a").lerp(yellow, smoothstep(0.5, 0.8, sin(TAU * around * 5.0)))
	m.skin([place.call(0.14, 0.0, 0), place.call(0.22, 0.045, 0), place.call(0.28, 0.095, 0), place.call(0.325, 0.112, 0), place.call(0.375, 0.106, 0)], [0.05, 0.044, 0.038, 0.037, 0.043, 0.043, 0.034, 0.016], striped, 0.95, turn * Vector3.UP, 24, 26)
	for side: float in [-1.0, 1.0]:
		m.lump(place.call(0.342, 0.124, side * 0.035), Vector3.ONE * 0.012, yellow, yellow, 0.0, Basis.IDENTITY, 7)
		m.lump(place.call(0.344, 0.125, side * 0.0415), Vector3.ONE * 0.008, INK, INK, 0.0, Basis.IDENTITY, 6)
		# All four legs are stretched out to the sun.
		var legs := func(_along: float, around: float) -> Color: return Color("474a3a").lerp(red, smoothstep(0.6, 0.85, sin(TAU * around * 3.0)))
		m.skin([place.call(0.11, -0.015, side * 0.1), place.call(0.18, -0.02, side * 0.175), place.call(0.2, -0.045, side * 0.23)], [0.04, 0.034, 0.02], legs, 0.7, Vector3.UP, 14, 12)
		m.skin([place.call(-0.12, -0.015, side * 0.09), place.call(-0.2, -0.01, side * 0.15), place.call(-0.255, 0.0, side * 0.17)], [0.042, 0.036, 0.022], legs, 0.7, Vector3.UP, 14, 12)
	m.limb([place.call(-0.18, -0.02, 0), place.call(-0.25, -0.02, 0.0)], [0.018, 0.004], Color("474a3a"), red, 1.0, Vector3.UP, 7)


static func _crayfish(root: Node3D, m: FindMesh) -> void:
	_shallows(root, m)
	var shell := Color("8f6a48")
	var tip := Color("b8643f")
	var turn := Basis(Vector3.UP, -0.6)
	var at := Vector3(0.03, 0.12, 0.02)
	var place := func(x: float, y: float, z: float) -> Vector3: return at + turn * Vector3(x, y, z)
	# A smooth carapace in front, then a jointed tail.
	m.skin([place.call(0.2, 0.0, 0), place.call(0.08, 0.02, 0), place.call(-0.04, 0.015, 0)], [0.03, 0.06, 0.07, 0.066], func(along: float, around: float) -> Color:
			return shell.lerp(shell.darkened(0.25), smoothstep(0.05, 0.02, absf(along - 0.62))).lightened(0.08 * maxf(-sin(TAU * around), 0.0)), 0.85, Vector3.UP, 16, 22)
	m.limb([place.call(0.17, 0.02, 0), place.call(0.27, 0.035, 0)], [0.024, 0.004], shell, shell, 0.7, Vector3.UP, 7)
	for i in 6:
		var x := -0.055 - 0.04 * i
		var y := 0.018 - 0.0035 * i * i * 0.5
		m.lump(place.call(x, y, 0), Vector3(0.032, 0.054 - 0.004 * i, 0.062 - 0.0055 * i), shell.darkened(0.1), shell.lightened(0.06 * (i % 2)), 0.0, turn, 11)
	for i in 5:
		m.petal(place.call(-0.265, -0.022, 0), turn * Vector3(-1.0, -0.05, (i - 2) * 0.55).normalized(), Vector3.UP, 0.11, 0.055, [0.5, 1.0, 1.0, 0.6], shell.lerp(tip, 0.4), 0.1, {"tip": tip, "sway": 0.0, "flop": 0.0})
	for side: float in [-1.0, 1.0]:
		_stalk_eye(m, place.call(0.175, 0.025, side * 0.026), turn * Vector3(0.6, 1.0, side * 0.6), 0.028, shell)
		for i in 4:
			var hip: Vector3 = place.call(0.08 - 0.035 * i, -0.015, side * 0.055)
			var knee: Vector3 = place.call(0.09 - 0.06 * i, 0.03, side * 0.14)
			m.limb([hip, knee, place.call(0.1 - 0.08 * i, -0.06, side * 0.19)], [0.014, 0.012, 0.005], shell, tip, 1.0, Vector3.UP, 7)
		m.limb([place.call(0.13, 0.0, side * 0.05), place.call(0.2, 0.03, side * 0.125), place.call(0.27, 0.015, side * 0.13)], [0.024, 0.026, 0.028], shell, shell, 1.0, Vector3.UP, 9)
		_claw(m, place.call(0.27, 0.015, side * 0.13), turn * Vector3(1.0, 0.05, -side * 0.28), turn * Vector3(0.0, 0.25, side), 0.105, shell, tip)
		m.limb([place.call(0.21, 0.01, side * 0.018), place.call(0.34, 0.13, side * 0.1), place.call(0.22, 0.24, side * 0.26), place.call(0.02, 0.22, side * 0.34)], [0.008, 0.005, 0.003, 0.0015], shell, tip, 1.0, Vector3.UP, 5, 18)


static func _caddis_case(root: Node3D, m: FindMesh) -> void:
	_shallows(root, m)
	GardenKit.part(root, BANK, GardenKit.Finish.MASONRY, Color("b5ab98"), Vector3(0.0, 0.045, 0.04), Vector3(0, 15, 0), Vector3(0.44, 0.19, 0.3))
	var line := [Vector3(-0.24, 0.17, 0.0), Vector3(-0.08, 0.19, 0.035), Vector3(0.08, 0.185, 0.06), Vector3(0.18, 0.175, 0.075)]
	m.limb(line, [0.05, 0.066, 0.078, 0.078], Color("6f6253"), Color("6f6253"), 1.0, Vector3.UP, 12, 18)
	# Grains and tiny stones, each fitted against the last and glued with silk.
	for ring in 13:
		var share := ring / 12.0
		var at := FindMesh._bend(line, share)
		var along := (FindMesh._bend(line, minf(share + 0.03, 1.0)) - FindMesh._bend(line, maxf(share - 0.03, 0.0))).normalized()
		var side := along.cross(Vector3.UP).normalized()
		var over := side.cross(along)
		for j in 10:
			var angle := TAU * (j + 0.5 * (ring % 2)) / 10.0 + 0.2 * sin(ring * 2.0 + j)
			var out := side * cos(angle) + over * sin(angle)
			var size := lerpf(0.019, 0.028, share) * (0.88 + 0.24 * fposmod(ring * 0.37 + j * 0.61, 1.0))
			var tone := [Color("b09a78"), Color("8f8272"), Color("c9b48c"), Color("9c7a5c"), Color("7d776c")][(ring * 3 + j * 2) % 5] as Color
			m.lump(at + out * lerpf(0.05, 0.078, share), Vector3(1.05, 0.6, 1.0) * size, tone.darkened(0.12), tone, 0.16, Basis(along, out, along.cross(out)), 6)
	# The maker looks out of the front.
	var tan := Color("a5854f")
	m.limb([Vector3(0.16, 0.178, 0.072), Vector3(0.25, 0.18, 0.09), Vector3(0.3, 0.165, 0.1)], [0.05, 0.044, 0.036], Color("9fa06a"), tan, 1.0, Vector3.UP, 11, 12)
	m.lump(Vector3(0.315, 0.162, 0.104), Vector3(0.04, 0.034, 0.036), tan.darkened(0.3), tan.darkened(0.15), 0.0, Basis.IDENTITY, 10)
	for side: float in [-1.0, 1.0]:
		m.lump(Vector3(0.336, 0.172, 0.104 + side * 0.028), Vector3.ONE * 0.0085, INK, INK, 0.0, Basis.IDENTITY, 6)
		for i in 3:
			var hip := Vector3(0.21 + 0.03 * i, 0.165, 0.09 + side * 0.03)
			m.limb([hip, hip + Vector3(0.03, 0.02, side * 0.065), hip + Vector3(0.075, -0.045, side * 0.09)], [0.011, 0.009, 0.003], tan.darkened(0.2), tan.darkened(0.35), 1.0, Vector3.UP, 6)


static func _river_mussel(root: Node3D, m: FindMesh) -> void:
	_shallows(root, m)
	_pebbles(m, 40, 0.3, 0.05)
	var dark := Color("4c443c")
	# They stand half buried in the gravel, just open enough to breathe.
	var hinge := Vector3(-0.03, -0.055, 0.04)
	var stand := Basis(Vector3.UP, -0.45) * Basis(Vector3.BACK, 0.5)
	for mussel: Array in [[hinge, 1.0, stand], [Vector3(0.25, -0.005, 0.15), 0.6, Basis(Vector3.UP, 0.7) * Basis(Vector3.BACK, -0.45)]]:
		var size: float = mussel[1]
		var turn: Basis = mussel[2]
		for side: float in [-1.0, 1.0]:
			# Each half is a deep, long oval, and the two lean apart at the top.
			var open := turn * Basis(Vector3.RIGHT, side * 0.075)
			var shape := func(out: float, around: float, lift: float) -> Vector3:
				var angle := TAU * around
				var egg := 1.0 + 0.14 * cos(angle)
				var bulge := sqrt(maxf(0.0, 1.0 - out * out))
				return mussel[0] + open * (Vector3(cos(angle) * 0.13 * out * egg, 0.17 + sin(angle) * 0.19 * out, side * (0.012 + (0.075 * bulge) * lift)) * size)
			m.surface(16, 34, func(out: float, around: float) -> Vector3: return shape.call(out, around if side > 0.0 else 1.0 - around, 1.0),
				func(out: float, around: float) -> Color:
					# Growth lines spread from the hinge, near one end.
					var from_hinge := Vector2(cos(TAU * around) * out + 0.55, sin(TAU * around) * out + 0.75).length()
					return Color("6f5e48").lerp(dark, smoothstep(0.4, 1.4, from_hinge)).lerp(Color("8a7450"), smoothstep(0.4, 0.9, sin(from_hinge * 19.0)) * 0.5))
			m.surface(10, 34, func(out: float, around: float) -> Vector3: return shape.call(out, 1.0 - around if side > 0.0 else around, 0.55),
				func(out: float, _around: float) -> Color: return Color("e3dcd6").lerp(Color("c4b3c0"), smoothstep(0.3, 0.9, out)).lerp(dark, smoothstep(0.93, 1.0, out)))
		# Its frilled edge shows between the halves.
		for i in 13:
			var angle := lerpf(0.5, 2.7, i / 12.0)
			m.petal(mussel[0] + turn * Vector3(cos(angle) * 0.125, 0.17 + sin(angle) * 0.18, 0.0) * size, turn * Vector3(cos(angle), sin(angle), 0.35 * sin(i * 2.6)).normalized(), turn * Vector3.BACK, 0.035 * size, 0.045 * size, [0.9, 1.0, 0.6], Color("c9a07c").lightened(0.06 * (i % 2)), 0.4, {"sway": 0.0, "flop": 0.0})


static func _raccoon_tracks(m: FindMesh) -> void:
	# Hand-shaped front prints beside long hind ones.
	var pads := []
	for step in 3:
		var side := -1.0 if step % 2 else 1.0
		var z := 0.36 - 0.36 * step
		for foot: Array in [[Vector2(side * 0.13, z), 1.0, 0.075], [Vector2(-side * 0.13, z + 0.04), 1.75, 0.07]]:
			var at: Vector2 = foot[0]
			pads.append([at + Vector2(0, 0.012 * foot[1]), Vector2(0.045, 0.036 * foot[1])])
			for toe in 5:
				var lean := (toe - 2) * 0.42
				var toe_way := Vector2(sin(lean), -cos(lean))
				pads.append([at + toe_way * 0.045, Vector2.ONE * 0.017, at + toe_way * (0.118 if toe == 2 else 0.1)])
	var depth := func(x: float, z: float) -> float:
		var sunk := 0.0
		for pad: Array in pads:
			var nearest: Vector2 = Geometry2D.get_closest_point_to_segment(Vector2(x, z), pad[0], pad[2]) if pad.size() > 2 else pad[0]
			sunk = maxf(sunk, smoothstep(1.35, 0.7, ((Vector2(x, z) - nearest) / pad[1]).length()))
		return sunk
	m.ground(Vector2(0.36, 0.7), func(x: float, z: float) -> float: return 0.05 + 0.006 * sin(x * 13.0) * cos(z * 10.0) - 0.032 * depth.call(x, z),
		func(x: float, z: float) -> Color: return Color("8f795a").darkened(0.05 * sin(x * 9.0 + z * 6.0)).lerp(Color("4f4032"), depth.call(x, z)), 80, 170, 0.12)
	for i in 14:
		m.leaf(Vector3(-0.34 if i % 2 else 0.35, 0, -0.5 + 0.075 * i), i * 2.4, 1.4, 0.4, 0.26 + 0.04 * (i % 3), 0.022, [0.8, 1.0, 0.8, 0.1], DARK_LEAF.lerp(LEAF, 0.3 * (i % 3)), {"sway": 0.06})


# --- Plants of the field ------------------------------------------------------------------------

## One clump of big bluestem, green while it grows and copper after the summer. Many are drawn.
static func _tallgrass(m: FindMesh, is_ripe: bool) -> void:
	var tones := [Color("a96a45"), Color("c08a55"), Color("8e5a44"), Color("b98050")] if is_ripe else [Color("7d9450"), Color("8fa65c"), Color("6b8648"), Color("9aa868")]
	for i in 24:
		var foot := _ring(i, 24, 0.03 + 0.15 * fposmod(i * 0.37, 1.0))
		m.leaf(foot, i * 2.4, 1.52 - 0.16 * fposmod(i * 0.61, 1.0), 1.2 - 1.3 * fposmod(i * 0.29, 1.0), 0.62 + 0.45 * fposmod(i * 0.43, 1.0), 0.03, [0.8, 1.0, 0.8, 0.45, 0.08], tones[i % 4], {"healthy": 0.0, "sway": 0.14})
	# Its seed heads fork in three, like a turkey's foot.
	for i in 4:
		var out := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4 + 0.5)
		var top := out * (0.1 + 0.04 * (i % 2)) + Vector3.UP * (0.88 + 0.08 * (i * 3 % 4))
		var stalk := Color("a8603c") if is_ripe else Color("94795a")
		m.limb([out * 0.03, (out * 0.03).lerp(top, 0.5) + out * 0.012, top], [0.0055, 0.004], stalk, stalk, 1.0, Vector3.BACK, 3, 5)
		for fork in 3:
			var lean := (Vector3.UP + Vector3.RIGHT.rotated(Vector3.UP, TAU * fork / 3.0 + i) * 0.5).normalized()
			m.petal(top - lean * 0.01, lean, lean.cross(Vector3(0.3, 0.2, 0.9)).normalized(), 0.18, 0.015, [0.6, 1.0, 0.9, 0.2], stalk.lerp(Color("cfa678") if is_ripe else Color("a5866c"), 0.6), 0.25, {"sway": 0.0, "flop": 0.0})


static func _short_grass(m: FindMesh) -> void:
	for i in 15:
		m.leaf(_ring(i, 15, 0.12 * sqrt(fposmod(i * 0.381, 1.0))), i * 2.4, 1.25 - 0.12 * (i % 4), 0.5 - 0.2 * (i % 3), 0.11 + 0.03 * (i * 5 % 3), 0.02, [0.9, 1.0, 0.5], [Color("8fa655"), Color("7d9450"), Color("a4a562"), Color("bba868")][i % 4], {"healthy": 0.0, "sway": 0.05})


## A pair of round seed leaves and a first true leaf, a few to a clump.
static func _seedlings(m: FindMesh) -> void:
	for i in 6:
		m.leaf(_ring(i, 6, 0.16 * (0.5 + 0.5 * (i % 2))) + Vector3.UP * (0.055 + 0.015 * (i % 3)), i * 1.9 + 1.4, 1.2, 0.5, 0.07, 0.022, [0.4, 1.0, 0.8, 0.1], LEAF, {"sway": 0.02})
		var foot := _ring(i, 6, 0.16 * (0.5 + 0.5 * (i % 2)))
		var top := foot + Vector3.UP * (0.055 + 0.015 * (i % 3))
		m.limb([foot, top], [0.007, 0.006], Color("a0a868"), LEAF, 1.0, Vector3.BACK, 5, 4)
		for side in 2:
			m.leaf(top, i * 1.9 + PI * side, 0.5, 0.1, 0.06, 0.04, [0.4, 1.0, 0.9, 0.3], LEAF.lightened(0.08), {"sway": 0.02})


static func _spring_flowers(m: FindMesh) -> void:
	# Golden alexanders hold up flat heads of tiny flowers, and prairie phlox grows between them.
	for i in 3:
		var foot := _ring(i, 3, 0.1)
		var top: Vector3 = foot * 1.5 + Vector3.UP * [0.5, 0.4, 0.45][i]
		_stem(m, foot, top, LEAF, 0.011)
		for j in 3:
			m.leaf(foot.lerp(top, 0.2 + 0.2 * j), i * 1.4 + j * 2.4, 0.7, -0.1, 0.16, 0.05, [0.3, 1.0, 0.7, 0.1], DARK_LEAF.lerp(LEAF, 0.5), {"sway": 0.04})
		for j in 9:
			var out := Vector3.RIGHT.rotated(Vector3.UP, j * 2.4) * 0.075 * sqrt((j + 0.3) / 9.0)
			var tuft := top + out + Vector3.UP * (0.04 - out.length() * 0.15)
			m.limb([top, tuft], [0.004, 0.004], LEAF, LEAF, 1.0, Vector3.BACK, 4, 3)
			m.crop_part(PlantMesh.FLORETS, tuft, 0.026, Color("d9b84a") if j % 3 else Color("e4c968"), 0.0, 0.0, 0.0, Basis.from_scale(Vector3(1.0, 0.55, 1.0)))
	for i in 5:
		var foot := _ring(i, 5, 0.19)
		var top := foot * 1.15 + Vector3.UP * (0.24 + 0.05 * (i % 3))
		_stem(m, foot, top, LEAF, 0.008)
		for j in 3:
			_bloom(m, top + _ring(j, 3, 0.026), _tipped(_ring(j, 3, 1.0), 0.5), 5, 0.045, Color("c98ab0") if i % 2 else Color("b88fc0"), Color("8f5c86"), 0.1, 0.6, 0.14)
	_field_leaves(m, LEAF)


static func _summer_flowers(m: FindMesh) -> void:
	# Purple coneflowers, black-eyed Susans and one spike of blazing star.
	for i in 3:
		var foot := _ring(i, 3, 0.11)
		var top: Vector3 = foot * 1.7 + Vector3.UP * [0.72, 0.58, 0.65][i]
		_stem(m, foot, top, LEAF, 0.012)
		var face := _tipped(foot, 0.3)
		_rays(m, top, -face, 13, 0.105, 0.032, Color("b56a94") if i % 2 else Color("c47fa4"))
		_cone(m, top - face * 0.012, face, 0.044, Color("9c5a36"), Color("cf8a4a"))
		for j in 2:
			m.leaf(foot.lerp(top, 0.2 + 0.24 * j), i * 1.4 + j * 2.4, 0.7, -0.4, 0.17, 0.045, [0.3, 1.0, 0.7, 0.1], DARK_LEAF.lerp(LEAF, 0.4), {"sway": 0.04})
	for i in 4:
		var foot := _ring(i, 4, 0.2).rotated(Vector3.UP, 0.6)
		var top := foot * 1.2 + Vector3.UP * (0.36 + 0.055 * (i % 3))
		_stem(m, foot, top, LEAF, 0.009)
		var face := _tipped(foot, 0.45)
		_rays(m, top, face, 11, 0.072, 0.026, Color("dfae42"))
		m.lump(top + face * 0.014, Vector3(0.024, 0.02, 0.024), Color("4a3530"), Color("5f4438"), 0.05, _facing(face), 7)
	_field_leaves(m, LEAF)


static func _dry_heads(m: FindMesh) -> void:
	var stalk := Color("8a7250")
	for i in 5:
		var foot := _ring(i, 5, 0.13)
		var top := foot * 1.5 + Vector3.UP * (0.42 + 0.075 * (i * 2 % 5))
		_stem(m, foot, top, stalk, 0.009)
		if i % 2:
			m.petal(top - Vector3.UP * 0.01, Vector3.UP, Vector3.BACK, 0.06, 0.022, [0.6, 1.0, 0.7, 0.1], Color("cdb994"), 0.2, {"sway": 0.0, "flop": 0.0})
			for j in 7:
				var out := Vector3.RIGHT.rotated(Vector3.UP, j * 2.4)
				m.petal(top - Vector3.UP * 0.02 * j, (out + Vector3.UP * 0.8).normalized(), out, 0.05, 0.02, [0.5, 1.0, 0.7, 0.2], Color("cdb994"), 0.3, {"sway": 0.0, "flop": 0.0})
		else:
			_cone(m, top, _tipped(foot, 0.2), 0.04, Color("74553f"), Color("a07a54"))
	_field_leaves(m, Color("b09560"))


static func _field_leaves(m: FindMesh, color: Color) -> void:
	for i in 14:
		m.leaf(_ring(i, 14, 0.15 * sqrt(fposmod(i * 0.381, 1.0))), i * 2.4, 1.35 - 0.1 * (i % 4), 0.2 - 0.25 * (i % 3), 0.24 + 0.05 * (i * 5 % 3), 0.022, [0.8, 1.0, 0.7, 0.1], color.darkened(0.07 * (i % 3)), {"healthy": 0.0, "sway": 0.1})


# --- The windmill hill --------------------------------------------------------------------------

static func _wild_sunflowers(m: FindMesh) -> void:
	for i in 4:
		var foot := _ring(i, 4, 0.13)
		var top: Vector3 = foot * 1.7 + Vector3.UP * [1.0, 0.74, 0.88, 0.6][i]
		var stalk := [foot, foot.lerp(top, 0.5) + foot * 0.2, top]
		m.limb(stalk, [0.022, 0.016, 0.013], LEAF, LEAF, 1.0, Vector3.BACK, 7, 10)
		for j in 4:
			m.leaf(FindMesh._bend(stalk, 0.22 + 0.18 * j), i * 1.4 + j * 2.4, 0.55, -0.55, 0.24 - 0.025 * j, 0.17 - 0.015 * j, [0.35, 1.0, 0.92, 0.55, 0.08], DARK_LEAF.lerp(LEAF, 0.35 * (j % 3)), {"cup": 0.2, "sway": 0.04})
		var face := (Vector3.BACK + Vector3(foot.x * 1.5, 0.45, 0.0)).normalized()
		_rays(m, top, face, 17, 0.12, 0.034, Color("e0ae45"))
		_rays(m, top + face * 0.006, face, 13, 0.095, 0.03, Color("d99a3a"))
		m.lump(top - face * 0.012, Vector3(0.05, 0.02, 0.05), DARK_LEAF, DARK_LEAF, 0.0, _facing(face), 8)
		m.crop_part(PlantMesh.DISC, top + face * 0.012, 0.056, Color("7a5238"), 0.0, 0.0, 0.0, _facing(face))


## It throws back its head to sing on top of an old fence post.
static func _meadowlark(m: FindMesh) -> void:
	var wood := Color("8f7f6a")
	m.surface(18, 30, func(along: float, around: float) -> Vector3:
			var high := minf(along / 0.86, 1.0) * 0.6
			var reach := 0.078 * (1.0 + 0.05 * sin(TAU * around * 5.0) + 0.03 * sin(TAU * around * 11.0)) * (1.0 - 0.12 * high) * sqrt(maxf(0.0, 1.0 - pow(maxf(along - 0.86, 0.0) / 0.14, 2.0)))
			return Vector3(cos(TAU * around) * reach + 0.03 * high, high + 0.02 * sin(TAU * around * 2.0) * high, sin(TAU * around) * reach),
		func(along: float, around: float) -> Color: return wood.darkened(0.16 * smoothstep(0.2, 0.9, sin(TAU * around * 11.0 + along * 5.0))).lightened(0.12 * smoothstep(0.84, 0.95, along)))
	for i in 16:
		m.leaf(_ring(i, 16, 0.1), i * 2.4, 1.35, 0.2, 0.22 + 0.04 * (i % 4), 0.022, [0.8, 1.0, 0.8, 0.1], STRAW.lerp(LEAF, 0.25 * (i % 4)), {"healthy": 0.0, "sway": 0.06})
	var brown := Color("8a6f50")
	var yellow := Color("cfa94a")
	var at := Vector3(0.0, 0.735, 0.0)
	var turn := Basis(Vector3.UP, -0.55) * Basis(Vector3.BACK, 0.62)
	_bird(m, at, turn, 0.85, func(along: float, around: float) -> Color:
			var above := smoothstep(0.0, 0.3, -sin(TAU * around))
			var streak := smoothstep(0.3, 0.8, sin(around * TAU * 7.0) * sin(along * 70.0))
			var body := yellow.lerp(Color("cdb896"), smoothstep(0.3, 0.18, along)).lerp(brown.darkened(0.3 * streak), above)
			# A black V hangs from its throat.
			var below := absf(fposmod(around, 1.0) - 0.25)
			return body.lerp(INK, smoothstep(0.06, 0.03, absf(along - 0.58 - 0.7 * below)) * smoothstep(0.2, 0.14, below)),
		func(out: Vector3) -> Color:
			var color := yellow.lerp(Color("d8c8a6"), smoothstep(-0.15, 0.1, out.y))
			return color.lerp(Color("5a4838"), maxf(smoothstep(0.62, 0.75, out.y) * smoothstep(0.1, 0.22, absf(out.z)), smoothstep(0.2, 0.08, absf(out.y - 0.12)) * smoothstep(0.55, 0.3, out.x))),
		brown, Color("5f4c3a"), Color("8c8378"), 0.09, 0.0, Vector2i(48, 72))
	# Its bill is open.
	var chin: Vector3 = at + turn * Vector3(0.262, 0.19, 0.0) * 0.85
	m.limb([chin, chin + turn * Vector3(0.1, -0.042, 0.0) * 0.85], [0.016, 0.004], Color("8c8378"), Color("8c8378"), 0.8, Vector3.UP, 7)
	for side: float in [-1.0, 1.0]:
		var hip := at + turn * Vector3(0.0, -0.09, side * 0.045) * 0.85
		var foot := Vector3(0.02 + 0.02 * side, 0.605, 0.035 * side)
		m.limb([hip, hip.lerp(foot, 0.5) + turn * Vector3(-0.03, 0.0, 0.0), foot], [0.017, 0.01, 0.008], Color("c09a78"), Color("c09a78"), 1.0, Vector3.BACK, 7)
		for toe in 3:
			m.limb([foot, foot + turn * Vector3(0.05, -0.03, (toe - 1) * 0.026)], [0.008, 0.004], Color("c09a78"), Color("a57f60"), 1.0, Vector3.UP, 5)


## Head down, it pushes a ball bigger than itself with its hind legs.
static func _dung_beetle(m: FindMesh) -> void:
	_ground(m, Vector2(0.52, 0.34), 0.03, Color("a08a62"))
	var hub := Vector3(0.13, 0.2, 0.0)
	m.lump(hub, Vector3.ONE * 0.175, Color("7a6040"), Color("8f7450"), 0.07, Basis.IDENTITY, 16)
	for i in 70:
		var tilt := acos(1.0 - 2.0 * (i + 0.5) / 70.0)
		var out := Vector3(sin(tilt) * cos(i * 2.4), cos(tilt), sin(tilt) * sin(i * 2.4))
		var way := out.cross(Vector3(sin(i * 1.7), 0.5, cos(i * 2.3))).normalized()
		m.petal(hub + out * 0.17, (way + out * 0.12).normalized(), out, 0.07, 0.012, [0.6, 1.0, 0.8, 0.3], STRAW.darkened(0.12 * (i % 3)), 0.35, {"sway": 0.0, "flop": 0.0})
	var shell := Color("4f5a4c")
	var turn := Basis(Vector3.BACK, 0.62)
	var at := Vector3(-0.17, 0.13, 0.0)
	var place := func(x: float, y: float, z: float) -> Vector3: return at + turn * Vector3(x, y, z)
	# Domed wing cases toward the ball, a broad shield behind the head, and a flat shovel of a brow.
	m.skin([place.call(0.13, 0.0, 0), place.call(0.05, 0.015, 0), place.call(-0.05, 0.01, 0), place.call(-0.075, 0.005, 0)], [0.03, 0.074, 0.09, 0.09, 0.075], func(along: float, around: float) -> Color:
			var off := absf(fposmod(around, 1.0) - 0.75) * 2.0
			var grooves := maxf(smoothstep(0.03, 0.01, off), 0.45 * smoothstep(0.6, 0.95, cos(off * TAU * 5.0)) * smoothstep(0.9, 0.75, along))
			return shell.lightened(0.1).lerp(INK, grooves).lerp(INK, smoothstep(0.62, 0.75, off)), 0.8, turn * Vector3.UP, 40, 24)
	m.orb(place.call(-0.095, 0.005, 0), Vector3(0.05, 0.07, 0.088), func(out: Vector3) -> Color: return shell.lightened(0.14).lerp(INK, smoothstep(0.0, -0.4, out.y)), turn, 14)
	m.orb(place.call(-0.15, -0.012, 0), Vector3(0.045, 0.024, 0.067), func(out: Vector3) -> Color: return shell.lightened(0.05).lerp(INK, smoothstep(0.0, -0.4, out.y)), turn, 12)
	var dark := Color("3f403a")
	for side: float in [-1.0, 1.0]:
		m.limb([place.call(0.05, -0.02, side * 0.05), place.call(0.13, 0.02, side * 0.15), hub + Vector3(-0.09, 0.1, side * 0.115)], [0.018, 0.016, 0.003], dark, dark, 1.0, Vector3.UP, 8, 14)
		m.limb([place.call(0.0, -0.03, side * 0.06), place.call(0.04, 0.0, side * 0.17), Vector3(-0.1, 0.03, side * 0.23)], [0.018, 0.015, 0.003], dark, dark, 1.0, Vector3.UP, 8, 14)
		m.limb([place.call(-0.09, -0.025, side * 0.05), place.call(-0.1, 0.01, side * 0.13), Vector3(-0.32, 0.03, side * 0.15)], [0.02, 0.018, 0.003], dark, dark, 1.0, Vector3.UP, 8, 14)
		for i in 3:
			var shin: Vector3 = (place.call(-0.1, 0.01, side * 0.13) as Vector3).lerp(Vector3(-0.32, 0.03, side * 0.15), 0.3 + 0.24 * i)
			m.limb([shin, shin + Vector3(-0.012, 0.004, side * 0.03)], [0.009, 0.002], dark, dark, 1.0, Vector3.UP, 5)
		m.limb([place.call(-0.17, 0.0, side * 0.035), place.call(-0.2, 0.03, side * 0.07)], [0.005, 0.009], dark, Color("a8683c"), 1.0, Vector3.UP, 6)


static func _snowy_owl(m: FindMesh) -> void:
	m.ground(Vector2(0.44, 0.36), func(x: float, z: float) -> float: return 0.07 + 0.012 * sin(x * 9.0) * cos(z * 8.0), func(x: float, z: float) -> Color: return Color("c3cbd6").darkened(0.05 * sin(x * 7.0 + z * 9.0)), 12, 40)
	var white := Color("e2ddd2")
	var bar := Color("7d7268")
	# Broad and upright, wrapped in its wings.
	m.skin([Vector3(0, 0.03, -0.03), Vector3(0, 0.17, 0.0), Vector3(0, 0.38, 0.0), Vector3(0, 0.55, 0.01), Vector3(0, 0.64, 0.015)], [0.13, 0.185, 0.205, 0.2, 0.185, 0.165, 0.15, 0.11], func(along: float, around: float) -> Color:
			var rows := along * 13.0
			var stagger := 0.5 * absf(fmod(floorf(rows), 2.0))
			var tick := smoothstep(0.2, 0.05, absf(fposmod(rows, 1.0) - 0.5 + 0.2 * cos((around * 22.0 + stagger) * TAU))) * smoothstep(-0.1, 0.6, cos((around * 22.0 + stagger) * TAU))
			var front := smoothstep(0.35, 0.8, cos(TAU * (around - 0.75)))
			return white.lerp(bar, tick * lerpf(0.85, 0.22, front) * smoothstep(0.97, 0.85, along)), 0.9, Vector3.BACK, 72, 90)
	m.orb(Vector3(0, 0.65, 0.02), Vector3(0.135, 0.12, 0.125), func(out: Vector3) -> Color: return white.lightened(0.15).lerp(bar, 0.6 * smoothstep(0.55, 0.9, sin(out.x * 30.0) * sin(out.y * 34.0)) * smoothstep(0.35, 0.7, out.y)), Basis.IDENTITY, 22)
	m.skin([Vector3(0, 0.2, -0.13), Vector3(0, 0.1, -0.2), Vector3(0, 0.075, -0.27)], [0.06, 0.07, 0.065, 0.02], func(along: float, _around: float) -> Color: return white.lerp(bar, 0.6 * smoothstep(0.6, 0.9, sin(along * 22.0))), 0.4, Vector3(0, 0.8, -0.5), 16, 20)
	for side: float in [-1.0, 1.0]:
		# The folded wings close over its sides.
		m.skin([Vector3(side * 0.09, 0.56, 0.0), Vector3(side * 0.145, 0.42, -0.01), Vector3(side * 0.15, 0.26, -0.04), Vector3(side * 0.075, 0.06, -0.12)], [0.03, 0.09, 0.125, 0.135, 0.125, 0.1, 0.06, 0.012], func(along: float, around: float) -> Color:
				var rows := along * 11.0
				var wave := fposmod(rows, 1.0) - 0.5 + 0.14 * cos(around * TAU * 9.0)
				return white.darkened(0.04).lerp(bar, 0.75 * smoothstep(0.24, 0.08, absf(wave)) * smoothstep(-0.5, 0.4, cos(around * TAU * 9.0 + floorf(rows) * PI)) * smoothstep(0.04, 0.2, along)), 0.42, Vector3(side, 0.0, 0.0), 40, 50)
		var eye := Vector3(side * 0.05, 0.67, 0.125)
		var look := Basis(Vector3.UP, side * 0.36)
		m.orb(eye - Vector3(side * 0.002, 0.004, 0.012), Vector3(0.05, 0.054, 0.02), func(out: Vector3) -> Color: return white.lightened(0.25).lerp(Color("bdb4a6"), smoothstep(0.75, 0.95, Vector2(out.x, out.y).length())), look, 12)
		m.lump(eye + look * Vector3(0, 0, 0.001), Vector3(0.026, 0.023, 0.014), Color("dcae3c"), Color("dcae3c"), 0.0, look, 10)
		m.lump(eye + look * Vector3(0, 0.001, 0.0095), Vector3(0.014, 0.014, 0.0075), INK, INK, 0.0, look, 9)
		m.limb([eye + Vector3(side * -0.032, 0.02, 0.006), eye + Vector3(0.0, 0.03, 0.0), eye + Vector3(side * 0.034, 0.018, -0.014)], [0.006, 0.01, 0.005], white, white, 1.0, Vector3.UP, 7)
		for toe in 3:
			m.limb([Vector3(side * 0.07 + (toe - 1) * 0.02, 0.1, 0.12), Vector3(side * 0.07 + (toe - 1) * 0.034, 0.085, 0.19), Vector3(side * 0.07 + (toe - 1) * 0.038, 0.072, 0.215)], [0.018, 0.016, 0.005], white, white.darkened(0.2), 1.0, Vector3.UP, 8)
	m.limb([Vector3(0, 0.657, 0.138), Vector3(0, 0.64, 0.158), Vector3(0, 0.621, 0.152)], [0.013, 0.012, 0.004], INK, INK, 1.0, Vector3.RIGHT, 8)


## A round, springy tangle of dry branches that all curve up from one broken root.
static func _tumbleweed(m: FindMesh) -> void:
	var hub := Vector3(0.02, 0.09, 0.0)
	var middle := Vector3(0.0, 0.34, 0.0)
	var tones := [Color("a88f60"), Color("8f7650"), Color("bda678"), Color("9c8054")]
	for i in 30:
		var tilt := acos(1.0 - 1.9 * (i + 0.5) / 30.0)
		var out := Vector3(sin(tilt) * cos(i * 2.4), cos(tilt), sin(tilt) * sin(i * 2.4))
		var tip := middle + out * 0.33
		var bow := (hub + tip) / 2.0 + Vector3(out.x, 0.0, out.z) * 0.1 - Vector3.UP * 0.03
		var spray := [hub, bow, tip, middle + (out + Vector3(0, 0.55, 0) + out.cross(Vector3.UP) * 0.4).normalized() * 0.335]
		m.limb(spray, [0.013, 0.009, 0.006, 0.003], tones[i % 4], tones[(i + 2) % 4], 1.0, Vector3(0.1, 1, 0.2).normalized(), 5, 12)
		for j in 5:
			var foot := FindMesh._bend(spray, 0.38 + 0.13 * j)
			var way := (foot - middle).normalized()
			var turn := way.cross(Vector3(sin(j * 2.0 + i), 0.5, cos(j * 2.0 + i))).normalized()
			var end := middle + (way + turn * 0.4).normalized() * 0.34
			m.limb([foot, foot.lerp(end, 0.55) + way * 0.03, end], [0.005, 0.004, 0.002], tones[(i + j) % 4], tones[(i + j + 1) % 4], 1.0, Vector3.UP, 4, 5)
	m.limb([hub, hub + Vector3(-0.05, -0.05, 0.02), hub + Vector3(-0.12, -0.065, 0.05)], [0.022, 0.018, 0.008], Color("7d6444"), Color("a08560"), 1.0, Vector3.UP, 7)


## The round tank under the wind pump, full to the brim, with a pipe that feeds it.
static func _stock_tank(m: FindMesh) -> void:
	var tin := Color("a3aaa8")
	m.turned(Vector3.ZERO, Basis.IDENTITY, [Vector2(0.94, -0.1), Vector2(0.95, 0.03), Vector2(0.92, 0.07), Vector2(0.93, 0.18), Vector2(0.96, 0.2), Vector2(0.93, 0.22), Vector2(0.93, 0.36), Vector2(0.96, 0.38), Vector2(0.93, 0.4), Vector2(0.94, 0.53), Vector2(0.985, 0.555), Vector2(0.985, 0.59), Vector2(0.92, 0.6), Vector2(0.9, 0.53), Vector2(0.88, 0.5), Vector2(0.55, 0.5), Vector2(0.0, 0.5)],
		[tin.darkened(0.3), tin.darkened(0.22), tin.darkened(0.12), tin, tin.lightened(0.1), tin.darkened(0.1), tin, tin.lightened(0.1), tin.darkened(0.1), tin, tin.lightened(0.05), tin.lightened(0.16), tin.lightened(0.1), tin.darkened(0.25), Color("55756e"), Color("6f9490"), Color("7fa39c")], func(_along: float, around: float) -> Vector2: return Vector2(1.0 + 0.008 * sin(TAU * around * 3.0), 0.0), 48)
	m.limb([Vector3(-1.12, 0.0, 0.0), Vector3(-1.13, 0.55, 0.0), Vector3(-1.05, 0.8, 0.0), Vector3(-0.8, 0.82, 0.0), Vector3(-0.72, 0.72, 0.0)], [0.045, 0.045], tin.darkened(0.2), tin.darkened(0.05), 1.0, Vector3.BACK, 10, 24)
	m.limb([Vector3(-0.72, 0.72, 0.0), Vector3(-0.71, 0.5, 0.0)], [0.016, 0.02], Color("8fb0aa"), Color("9dbab3"), 1.0, Vector3.BACK, 8)
	for i in 3:
		m.turned(Vector3(-0.71, 0.504, 0.0), Basis.IDENTITY, [Vector2(0.04 + 0.05 * i, 0.0), Vector2(0.05 + 0.05 * i, 0.005), Vector2(0.06 + 0.05 * i, 0.0)], [Color("7a9f99"), Color("8aaca5"), Color("7a9f99")], Callable(), 20)


## A cottonwood that a beaver has cut, with fresh chips round it.
static func _beaver_stump(m: FindMesh) -> void:
	var bark := Color("8a7a66")
	var wood := Color("cfae7c")
	# The bark ends in a ragged edge, and rows of tooth marks climb the bare wood above it.
	m.surface(46, 64, func(along: float, around: float) -> Vector3:
			var high := lerpf(-0.1, 0.8, along)
			var flare := 0.2 * smoothstep(0.22, -0.1, high) * (1.0 + 0.5 * sin(TAU * around * 5.0))
			var bare := smoothstep(0.36, 0.44, high + 0.025 * sin(TAU * around * 6.0) + 0.02 * sin(TAU * around * 11.0))
			var waist := lerpf(0.27, 0.035, smoothstep(0.38, 0.8, high)) * (1.0 - 0.13 * bare)
			var reach := (waist + flare) * (1.0 + lerpf(0.035 * sin(TAU * around * 15.0) + 0.03 * sin(TAU * around * 4.0), 0.05 * sin(high * 95.0 + 2.0 * sin(TAU * around * 3.0)) * sin(TAU * around * 9.0 + floorf(high * 15.0)), bare))
			return Vector3(cos(TAU * around) * reach + 0.05 * high, high, sin(TAU * around) * reach) if along < 1.0 else Vector3(0.04, 0.81, 0.0),
		func(along: float, around: float) -> Color:
			var high := lerpf(-0.1, 0.8, along)
			var bare := smoothstep(0.36, 0.4, high + 0.025 * sin(TAU * around * 6.0) + 0.02 * sin(TAU * around * 11.0))
			var furrow := 0.12 * smoothstep(0.2, 0.9, sin(TAU * around * 15.0 + 2.0 * sin(high * 9.0)))
			return bark.darkened(furrow).lerp(wood.darkened(0.09 * smoothstep(0.0, 0.8, sin(high * 95.0 + 2.0 * sin(TAU * around * 3.0)))), bare))
	for i in 22:
		var at := _ring(i, 22, 0.56 + 0.18 * fposmod(i * 0.61, 1.0))
		var along := Vector3.RIGHT.rotated(Vector3.UP, i * 1.9) + Vector3.UP * 0.12 * sin(i * 2.0)
		m.petal(at + Vector3.UP * 0.025, along.normalized(), Vector3.UP, 0.1 + 0.02 * (i % 3), 0.055, [0.7, 1.0, 0.85, 0.5], wood.darkened(0.06 * (i % 3)), 0.25, {"sway": 0.0, "flop": 0.0})
