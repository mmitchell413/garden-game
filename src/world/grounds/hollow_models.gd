extends "res://src/world/find_model.gd"
## What lives in the old orchard, the hazel wood and the water meadow of Cottage Hollow, and the
## trees, tools and grasses that belong to them. Fruit trees, hazel and willows are built one
## unit tall, and grow to size where they stand. Their leaves come from foliage.gd.

const PRAIRIE := preload("res://src/world/grounds/prairie_models.gd")
const MOSSY := preload("res://src/world/grounds/mossy_models.gd")
const ALPINE := preload("res://src/world/grounds/alpine_models.gd")
const FRUIT_BARK := Color("8a7564")
const LICHEN := Color("a3a582")
const HAZEL_BARK := Color("96785a")
const CUT_WOOD := Color("d3b184")
const WILLOW_ROD := Color("b98445")
const TIMBER := Color("9a7a58")
const HAY_GREEN := Color("8b9a58")
const HAY_GOLD := Color("c4ad6b")
const STILL := {"sway": 0.0, "flop": 0.0, "healthy": 0.0}


## Builds one model, or answers that it knows none by that name.
static func add(id: String, root: Node3D, m: FindMesh) -> bool:
	match id:
		"mistletoe":
			_mistletoe(m)
		"bluebells":
			_bluebells(m)
		"primroses":
			_primroses(m)
		"hazel_catkins":
			_hazel_catkins(m)
		"snakes_head":
			_snakes_head(m)
		"marsh_marigold":
			_marsh_marigold(root, m)
		"fruit_trunk":
			_fruit_trunk(m)
		"water_shoots":
			_water_shoots(m)
		"apple_fruit":
			_fruit(m, "apple")
		"pear_fruit":
			_fruit(m, "pear")
		"plum_fruit":
			_fruit(m, "plum")
		"cherry_fruit":
			_fruit(m, "cherry")
		"fruit_ladder":
			_fruit_ladder(m)
		"windfall_heap":
			_windfall_heap(m)
		"twig_heap":
			_twig_heap(m)
		"bee_skeps":
			_bee_skeps(m)
		"hazel_stump":
			_hazel_stump(m)
		"hazel_rods":
			_hazel_rods(m)
		"hazel_tassels":
			_hazel_tassels(m)
		"hazel_nuts":
			_hazel_nuts(m)
		"rod_stack":
			_rod_stack(m)
		"hurdle":
			_hurdle(m)
		"stick_heap":
			_stick_heap(m)
		"meadow_young":
			_meadow_grass(m, "young")
		"meadow_flowers":
			_meadow_grass(m, "flowers")
		"meadow_ripe":
			_meadow_grass(m, "ripe")
		"swathe_green":
			_swathe(m, HAY_GREEN)
		"swathe_dry":
			_swathe(m, HAY_GOLD)
		"haycock":
			_haycock(m)
		"sluice_shut":
			_sluice(m, false)
		"sluice_open":
			_sluice(m, true)
		"willow_trunk":
			_willow_trunk(m)
		"willow_rods":
			_willow_rods(m)
		"clay_bank":
			_clay_bank(m)
		_:
			return false
	return true


# --- Shared -----------------------------------------------------------------------------------

static func _grass_floor(m: FindMesh, size: Vector2) -> void:
	ALPINE._turf(m, size, 0.95)


## Blades that stand round a model and leave its front free.
static func _tufts(m: FindMesh, count: int, radius: float, tall: float, front := 0.12) -> void:
	for i in count:
		var foot := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4) * radius * (0.72 + 0.28 * sin(i * 1.7))
		if foot.z > front:
			continue
		m.leaf(foot + Vector3.UP * 0.02, i * 1.9, 1.4 - 0.06 * (i % 4), 0.7 - 0.2 * (i % 3), tall * (0.75 + 0.1 * (i * 3 % 5)), 0.02, [0.8, 1.0, 0.9, 0.6, 0.08], LEAF.lerp(DARK_LEAF, 0.3 * (i % 3)), {"sway": 0.05, "healthy": 0.0})


## One apple, pear, plum or cherry that hangs from "at".
static func _one_fruit(m: FindMesh, kind: String, at: Vector3, size: float, i: int, detail := 10, tumbled := 0.16) -> void:
	var lean := Vector3(tumbled * sin(i * 2.1), -1.0, tumbled * cos(i * 1.7)).normalized()
	var turn := _facing(-lean)
	var skin: Color = {"apple": Color("bf4a38"), "pear": Color("b9a850"), "plum": Color("6d4a72"), "cherry": Color("a8323a")}[kind]
	var pale: Color = {"apple": Color("cdb75a"), "pear": Color("a9764a"), "plum": Color("96809c"), "cherry": Color("c4504a")}[kind]
	var stalk: float = {"apple": 0.7, "pear": 0.8, "plum": 0.6, "cherry": 3.2}[kind]
	var middle := at + lean * size * (stalk + 0.9)
	m.limb([at, at + lean * size * stalk * 0.5 + Vector3(0.05, 0.0, 0.03) * size, at + lean * size * (stalk + 0.25)], [size * 0.09, size * 0.07], Color("7a5c3e"), LEAF.darkened(0.1), 1.0, Vector3.BACK, 4, 4)
	m.surface(detail, detail + 4, func(down: float, around: float) -> Vector3:
			var out := sin(PI * down)
			var y := cos(PI * down)
			match kind:
				"apple":
					# A dimple at both ends, and wider shoulders than hips.
					out *= 1.04 + 0.1 * y
					y = y * 0.88 - 0.26 * smoothstep(0.3, 0.0, sin(PI * down)) * signf(y)
				"pear":
					out *= 0.98 - 0.4 * smoothstep(-0.1, 0.9, y)
					y = y * 1.0 + 0.42 * smoothstep(-0.2, 1.0, y)
				"plum":
					out *= 0.86 * (1.0 - 0.07 * smoothstep(0.9, 1.0, cos(TAU * around)))
					y *= 1.08
			return middle + turn * Vector3(out * cos(TAU * around), y, out * sin(TAU * around)) * size,
		func(down: float, around: float) -> Color:
			var sun := smoothstep(-0.7, 0.7, sin(TAU * around + i) + 0.6 * cos(PI * down))
			match kind:
				"plum":
					return skin.lerp(pale, 0.5 * sun)
				"cherry":
					return skin.lerp(pale, 0.35 * sun)
				"pear":
					return skin.lerp(pale, 0.5 * sun * smoothstep(0.2, 0.7, down))
			return pale.lerp(skin, 0.25 + 0.75 * sun).darkened(0.3 * smoothstep(0.1, 0.02, down)))


# --- The old orchard --------------------------------------------------------------------------

## A bough of an old tree that reaches in from the side, with a green ball on it.
static func _mistletoe(m: FindMesh) -> void:
	_grass_floor(m, Vector2(0.5, 0.38))
	_tufts(m, 14, 0.3, 0.2)
	var bough := [Vector3(-0.33, 0.0, -0.06), Vector3(-0.32, 0.22, -0.07), Vector3(-0.22, 0.42, -0.06), Vector3(0.0, 0.52, -0.04), Vector3(0.26, 0.58, -0.05), Vector3(0.42, 0.68, -0.08)]
	m.skin(bough, [0.085, 0.07, 0.056, 0.047, 0.036, 0.018], func(along: float, around: float) -> Color:
		return FRUIT_BARK.darkened(0.16 * smoothstep(0.2, 0.9, sin(around * TAU * 6.0 + 3.0 * sin(along * 17.0)))).lerp(LICHEN, 0.7 * smoothstep(0.35, 0.8, sin(along * 31.0 + 4.0 * sin(around * TAU)) * cos(TAU * (around - 0.75)))), 1.0, Vector3.BACK, 26, 60)
	for twig: Array in [[Vector3(-0.23, 0.42, -0.06), Vector3(-0.3, 0.56, 0.02), Vector3(-0.27, 0.7, 0.05)], [Vector3(0.2, 0.565, -0.05), Vector3(0.24, 0.7, 0.0), Vector3(0.21, 0.8, 0.04)], [Vector3(0.3, 0.6, -0.055), Vector3(0.4, 0.58, 0.05), Vector3(0.47, 0.63, 0.1)]]:
		m.limb(twig, [0.02, 0.013, 0.005], FRUIT_BARK, FRUIT_BARK.lightened(0.1), 1.0, Vector3.BACK, 9, 14)
	# It forks in two again and again, always with a pair of leaves at the end.
	var heart := Vector3(0.0, 0.43, 0.035)
	var green := Color("8f9c50")
	m.lump(Vector3(0.0, 0.485, 0.0), Vector3(0.05, 0.04, 0.045), FRUIT_BARK, green.darkened(0.2), 0.1, Basis.IDENTITY, 14)
	for i in 44:
		var tilt := acos(1.0 - 2.0 * (i + 0.5) / 44.0)
		var out := Vector3(sin(tilt) * cos(i * 2.4), cos(tilt), sin(tilt) * sin(i * 2.4))
		if out.z < -0.45:
			continue
		var knee := heart + out * 0.105
		m.limb([heart, knee], [0.0085, 0.0065], green.darkened(0.2), green, 1.0, Vector3.BACK, 6, 4)
		var apart := out.cross(Vector3(sin(i * 1.9), 0.7, cos(i * 1.3))).normalized()
		for hand: float in [-1.0, 1.0]:
			var way := (out + apart * hand * 0.55).normalized()
			var tip := knee + way * 0.085
			m.limb([knee, tip], [0.0065, 0.005], green, green, 1.0, Vector3.BACK, 5, 4)
			var over := way.cross(apart).normalized()
			for side: float in [-1.0, 1.0]:
				var leaf := (way + over * side * 0.75).normalized()
				m.petal(tip, leaf, (way - leaf * way.dot(leaf)).normalized(), 0.082, 0.029, [0.35, 0.75, 1.0, 1.0, 0.85, 0.35], green.lightened(0.07 * ((i + int(side)) % 3)), 0.3, {"sway": 0.0, "flop": 0.0, "healthy": 0.0, "tip": Color("b2b866")})
			if (i + int(hand)) % 3 == 0:
				for k in 3:
					m.lump(tip + way * 0.012 + Vector3(cos(k * 2.1 + i), 0.3, sin(k * 2.1 + i)) * 0.014, Vector3.ONE * 0.0125, Color("e6e4d0"), Color("f0eee0"), 0.0, Basis.IDENTITY, 8)


# --- The hazel wood ---------------------------------------------------------------------------

## A nodding bell with six tips that curl back. "way" is where its mouth points.
static func _bluebell(m: FindMesh, at: Vector3, way: Vector3, size: float, color: Color) -> void:
	var turn := _facing(way)
	m.surface(16, 24, func(along: float, around: float) -> Vector3:
			var angle := TAU * around
			var lobe := absf(cos(angle * 3.0))
			var out := 0.2 + 0.2 * smoothstep(0.0, 0.22, along) + 0.02 * along + 0.3 * smoothstep(0.76, 1.0, along) * lobe
			var high := along * (0.86 + 0.14 * lobe) - 0.2 * smoothstep(0.9, 1.0, along) * lobe
			return at + turn * Vector3(cos(angle) * out, high, sin(angle) * out) * size,
		func(along: float, around: float) -> Color: return color.darkened(0.14 * (1.0 - along) + 0.1 * smoothstep(0.7, 1.0, absf(sin(TAU * around * 3.0)))).lightened(0.12 * smoothstep(0.75, 1.0, along)))
	m.lump(at + way * size * 0.5, Vector3(0.17, 0.42, 0.17) * size, Color("d9d3b8"), Color("8a86b0"), 0.0, turn, 8)


static func _bluebells(m: FindMesh) -> void:
	MOSSY._forest_floor(m, Vector2(0.46, 0.36), 0.7)
	MOSSY._fallen_leaves(m, 8, 0.36, 0.055)
	var blue := Color("6c70b4")
	for i in 7:
		var foot := _ring(i, 7, 0.21 * sqrt((i + 0.4) / 7.0)).rotated(Vector3.UP, i * 1.1) + Vector3.UP * 0.03
		for k in 5:
			m.leaf(foot, i * 1.7 + k * 1.26, 1.15 - 0.08 * (k % 3), -0.25 + 0.1 * (k % 2), 0.36 + 0.04 * (k * 2 % 3), 0.03, [0.8, 1.0, 1.0, 0.9, 0.7, 0.15], DARK_LEAF.lerp(LEAF, 0.35 * (k % 3)), {"cup": 0.5, "sway": 0.03, "healthy": 0.0})
		# Every stem bows, and all of its bells hang from one side.
		var tall := 0.52 + 0.05 * (i * 3 % 4)
		var over := Vector3.RIGHT.rotated(Vector3.UP, -0.4 + 0.75 * sin(i * 2.3))
		var stalk := [foot, foot + Vector3.UP * tall * 0.6 + over * 0.015, foot + Vector3.UP * tall * 0.95 + over * 0.075, foot + Vector3.UP * tall * 0.93 + over * 0.19]
		m.limb(stalk, [0.0115, 0.01, 0.007, 0.004], LEAF.darkened(0.1), Color("7a7596"), 1.0, Vector3.BACK, 8, 24)
		for k in 7:
			var share := 0.56 + 0.44 * k / 6.0
			var hold := FindMesh._bend(stalk, share)
			var out := (over + Vector3(0, 0, 0.6 * (-1.0 if k % 2 else 1.0))).normalized()
			var hang := hold + out * 0.026 + Vector3.DOWN * 0.012
			m.limb([hold, hold + out * 0.02 + Vector3.UP * 0.004, hang], [0.0045, 0.004], Color("7a7596"), Color("7a7596"), 1.0, Vector3.BACK, 5, 6)
			_bluebell(m, hang, (Vector3.DOWN + out * (0.35 - 0.2 * share)).normalized(), 0.078 - 0.032 * smoothstep(0.7, 1.0, share), blue.lerp(Color("8480c0"), 0.35 * (k % 3) / 2.0))


static func _primroses(m: FindMesh) -> void:
	MOSSY._forest_floor(m, Vector2(0.42, 0.34), 0.9)
	MOSSY._fallen_leaves(m, 5, 0.36, 0.055)
	var cream := Color("e6d98c")
	for clump: Array in [[Vector3(-0.1, 0.045, -0.04), 1.0, 13], [Vector3(0.2, 0.04, 0.07), 0.72, 9]]:
		var at: Vector3 = clump[0]
		var size: float = clump[1]
		for i in int(clump[2]):
			# Crinkled leaves, widest near the tip, in a flat rosette.
			m.leaf(at, i * 2.4, 0.5 - 0.022 * i, -0.3, (0.27 - 0.005 * i) * size, 0.088 * size, [0.2, 0.28, 0.42, 0.6, 0.78, 0.92, 1.0, 1.0, 0.88, 0.6, 0.2], LEAF.lerp(DARK_LEAF, 0.18 * (i % 3)), {"cup": 0.05, "ruffle": 0.0, "vein": Color("a6b36c"), "sway": 0.0, "healthy": 0.0})
		for i in roundi(8 * size):
			var out := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4 + 0.5)
			var far := 0.13 * sqrt((i + 0.3) / 8.0)
			var top := at + (out * far + Vector3.UP * (0.23 - 0.35 * far + 0.02 * (i % 3))) * size
			m.limb([at + out * 0.02, at.lerp(top, 0.6) + Vector3.UP * 0.02, top], [0.007, 0.006, 0.006], Color("a9a870"), Color("b3a97c"), 1.0, Vector3.BACK, 7, 12)
			var face := (Vector3.UP * 0.75 + out * 0.55 + Vector3.BACK * 0.5).normalized()
			m.limb([top - face * 0.028, top], [0.011, 0.0125], LEAF, LEAF.lightened(0.1), 1.0, Vector3.RIGHT, 8, 5)
			_primrose(m, top, face, 0.068 * (1.0 - 0.06 * (i % 3)), cream.lightened(0.05 * (i % 2)))


## Five petals with a notch in each, that meet in one flat face with a yolk-yellow eye.
static func _primrose(m: FindMesh, at: Vector3, face: Vector3, size: float, color: Color) -> void:
	var turn := _facing(face)
	m.surface(14, 80, func(along: float, around: float) -> Vector3:
			var angle := fposmod(around * 5.0, 1.0) - 0.5
			var lobe := 0.52 + 0.48 * pow(cos(angle * PI), 0.45) - 0.12 * smoothstep(0.13, 0.0, absf(angle))
			var layer := along * 2.0
			var reach := (layer if layer < 1.0 else 2.0 - layer) * lerpf(1.0, lobe, 1.0 - absf(1.0 - along * 2.0) * 0.4)
			var high := (0.004 if along < 0.5 else -0.004) + size * (0.1 * reach * reach - 0.08 * smoothstep(0.45, 0.0, absf(angle) * -1.0 + 0.5) * reach)
			return at + turn * Vector3(cos(TAU * around) * reach * size, high, -sin(TAU * around) * reach * size),
		func(along: float, around: float) -> Color:
			var reach := along * 2.0 if along < 0.5 else 2.0 - along * 2.0
			var ray := cos((fposmod(around * 5.0, 1.0) - 0.5) * TAU)
			return color.lerp(Color("d8a736"), smoothstep(0.38 + 0.12 * ray, 0.2 + 0.1 * ray, reach)))
	m.lump(at + face * 0.004, Vector3(0.12, 0.09, 0.12) * size, Color("a9ae52"), Color("b9b95e"), 0.0, turn, 8)


## A drooping catkin with scales in spirals.
static func _catkin(m: FindMesh, at: Vector3, long: float, sway: Vector3, thick := 0.016) -> void:
	m.skin([at, at + Vector3.DOWN * long * 0.5 + sway * 0.4, at + Vector3.DOWN * long + sway], [thick * 0.6, thick, thick * 1.05, thick, thick * 0.5], func(along: float, around: float) -> Color:
		var row := along * long * 90.0
		var cell := Vector2(fposmod(row, 1.0) - 0.4, fposmod(around * 5.0 + 0.5 * fposmod(floorf(row), 2.0), 1.0) - 0.5)
		return Color("a78a3e").lerp(Color("dcc168"), smoothstep(0.55, 0.2, cell.length())), 1.0, Vector3.BACK, 14, 36)


static func _hazel_catkins(m: FindMesh) -> void:
	MOSSY._forest_floor(m, Vector2(0.44, 0.34), 0.5)
	MOSSY._fallen_leaves(m, 14, 0.36, 0.055)
	var twigs := [
		[Vector3(-0.14, 0.02, -0.06), Vector3(-0.16, 0.36, -0.03), Vector3(-0.27, 0.66, 0.0), Vector3(-0.42, 0.8, 0.02)],
		[Vector3(-0.06, 0.02, -0.08), Vector3(0.0, 0.42, -0.06), Vector3(0.05, 0.78, -0.02), Vector3(0.16, 0.95, 0.02)],
		[Vector3(-0.02, 0.02, -0.04), Vector3(0.1, 0.3, 0.0), Vector3(0.26, 0.52, 0.05), Vector3(0.43, 0.6, 0.06)]]
	for t in twigs.size():
		var twig: Array = twigs[t]
		m.limb(twig, [0.024, 0.018, 0.012, 0.005], HAZEL_BARK, HAZEL_BARK.lightened(0.12), 1.0, Vector3.BACK, 11, 40)
		for k in 8:
			var share := 0.4 + 0.075 * k
			var at := FindMesh._bend(twig, share)
			var hand := -1.0 if k % 2 else 1.0
			var out := Vector3(0.6 * hand, 0.5, 0.75).normalized()
			if k % 2 == 0:
				# Catkins hang in twos and threes from a short spur.
				var spur := at + out * 0.035
				m.limb([at, spur], [0.007, 0.006], HAZEL_BARK, HAZEL_BARK, 1.0, Vector3.BACK, 6, 4)
				for n in 2 + (k + t) % 2:
					_catkin(m, spur + Vector3((n - 0.8) * 0.02, 0.0, 0.007 * n), 0.19 + 0.035 * ((n + k) % 3), Vector3((n - 1) * 0.035 + 0.015 * sin(k + t), 0, 0.02))
			else:
				var tip := at + out * 0.042
				m.limb([at, at + out * 0.02, tip], [0.008, 0.014, 0.006], Color("8b7a4c"), LEAF.lerp(HAZEL_BARK, 0.35), 1.0, Vector3.BACK, 8, 8)
				if k % 4 == 1:
					# The tiny red tuft that becomes a nut.
					for n in 7:
						var way := (out + Vector3(cos(n * 0.9), 0.4, sin(n * 0.9)) * 0.65).normalized()
						m.limb([tip - out * 0.006, tip + way * 0.02, tip + way * 0.031 + Vector3.DOWN * 0.004], [0.0032, 0.003, 0.0018], Color("b03b50"), Color("c4485c"), 1.0, Vector3.BACK, 5, 5)


# --- The water meadow -------------------------------------------------------------------------

## A hanging, checkered bell. "way" is where its mouth points.
static func _checkered(m: FindMesh, at: Vector3, way: Vector3, size: float, dark: Color, pale: Color) -> void:
	var turn := _facing(way)
	m.surface(34, 72, func(along: float, around: float) -> Vector3:
			var angle := TAU * around
			var lobe := absf(cos(angle * 3.0))
			# Square shoulders, then almost straight down to six blunt tips.
			var out := 0.44 * pow(smoothstep(0.0, 0.34, along), 0.6) * (1.0 - 0.2 * smoothstep(0.62, 1.0, along)) * (1.0 + 0.06 * lobe)
			return at + turn * Vector3(cos(angle) * out, along * (0.93 + 0.13 * lobe * smoothstep(0.6, 1.0, along)), sin(angle) * out) * size,
		func(along: float, around: float) -> Color:
			var column := floorf(around * 30.0)
			var row := floorf(along * 11.0 + 0.5 * sin(around * TAU * 6.0) * 0.3)
			var check := fposmod(column + row, 2.0)
			var edge := smoothstep(0.93, 0.99, absf(sin(TAU * around * 3.0)))
			return dark.lerp(pale, check * smoothstep(0.03, 0.14, along)).darkened(0.14 * edge))
	m.surface(16, 24, func(along: float, around: float) -> Vector3:
			var out := 0.36 * pow(smoothstep(0.0, 0.4, 1.0 - along), 0.6) + 0.0
			return at + turn * Vector3(cos(TAU * around) * out, 0.9 - 0.8 * along, sin(TAU * around) * out) * size,
		func(_along: float, _around: float) -> Color: return dark.darkened(0.25))
	for i in 3:
		var out := turn * Vector3.RIGHT.rotated(Vector3.UP, i * 2.1)
		m.limb([at + way * size * 0.3, at + way * size * 0.8 + out * size * 0.12], [0.05 * size, 0.06 * size], Color("c9b766"), Color("d8c268"), 1.0, Vector3.BACK, 6, 6)


static func _snakes_head(m: FindMesh) -> void:
	_grass_floor(m, Vector2(0.44, 0.36))
	_tufts(m, 34, 0.3, 0.24, 0.2)
	var dark := Color("7b4460")
	var pale := Color("c295a8")
	for i in 5:
		var foot: Vector3 = [Vector3(-0.2, 0.03, -0.02), Vector3(0.0, 0.03, 0.05), Vector3(0.21, 0.03, 0.0), Vector3(-0.07, 0.03, -0.14), Vector3(0.12, 0.03, -0.13)][i]
		var tall: float = [0.55, 0.47, 0.6, 0.72, 0.66][i]
		var over := Vector3.RIGHT.rotated(Vector3.UP, -0.5 + 1.0 * sin(i * 2.6))
		var stalk := [foot, foot + Vector3.UP * tall * 0.55 + over * 0.01, foot + Vector3.UP * tall + over * 0.03, foot + Vector3.UP * (tall - 0.005) + over * 0.085]
		m.limb(stalk, [0.0105, 0.009, 0.0075, 0.006], Color("75895f"), Color("7d6664"), 1.0, Vector3.BACK, 8, 28)
		for k in 5:
			m.leaf(FindMesh._bend(stalk, 0.16 + 0.12 * k), i + k * 2.4, 0.95, 0.35, 0.2 - 0.012 * k, 0.017, [0.7, 1.0, 1.0, 0.85, 0.5, 0.06], Color("7d9068"), {"cup": 0.5, "sway": 0.02, "healthy": 0.0})
		var is_white := i == 2
		_checkered(m, stalk[3], (Vector3.DOWN + over * 0.18).normalized(), 0.17 - 0.012 * (i % 3), Color("cfcdb0") if is_white else dark.lightened(0.05 * (i % 2)), Color("ebe7d6") if is_white else pale)


static func _marsh_marigold(root: Node3D, m: FindMesh) -> void:
	PRAIRIE._shallows(root, m)
	var gold := Color("dfae32")
	var at := Vector3(-0.02, 0.05, -0.03)
	for i in 15:
		# Kidney-shaped leaves with a deep notch where the stalk comes in.
		var out := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var top := at + out * (0.12 + 0.19 * sqrt((i + 0.5) / 15.0)) + Vector3.UP * (0.24 - 0.012 * i)
		m.limb([at + out * 0.03, at.lerp(top, 0.6) + Vector3.UP * 0.05, top], [0.0125, 0.01, 0.0085], Color("8a8f56"), LEAF, 1.0, Vector3.BACK, 7, 12)
		_kidney(m, top, (Vector3.UP + out * 0.45 + Vector3.BACK * 0.15).normalized(), out, 0.105 - 0.002 * i, LEAF.lerp(DARK_LEAF, 0.35 * (i % 3)))
	for i in 7:
		var out := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4 + 0.9)
		var top := at + out * 0.17 * sqrt((i + 0.4) / 7.0) + Vector3(0, 0.36 - 0.02 * (i % 3), 0.03)
		m.limb([at + out * 0.02, at.lerp(top, 0.55) + out * 0.02, top], [0.0125, 0.01, 0.008], Color("8a8f56"), LEAF, 1.0, Vector3.BACK, 7, 14)
		var face := (Vector3.UP * 0.8 + out * 0.35 + Vector3.BACK * 0.45).normalized()
		var size := 0.092 * (0.75 if i == 6 else 1.0)
		var turn := _facing(face)
		for k in 5:
			var ray := turn * Vector3.RIGHT.rotated(Vector3.UP, TAU * k / 5.0 + i)
			m.petal(top + ray * size * 0.05 - face * 0.004 * (k % 2), (ray * 0.8 + face * 0.6).normalized(), (face * 0.8 - ray * 0.6).normalized(), size, size * 0.96, [0.35, 0.68, 0.88, 0.98, 1.0, 0.94, 0.78, 0.45], gold.lightened(0.05 * (k % 2)), 0.55, {"cup": 0.4, "tip": Color("ecc552"), "sway": 0.0, "flop": 0.0, "healthy": 0.0})
		# A brush of stamens round a few green pods.
		for k in 26:
			var tip := turn * Vector3.RIGHT.rotated(Vector3.UP, k * 2.4) * size * (0.12 + 0.2 * sqrt(k / 26.0))
			m.limb([top + tip * 0.5, top + tip + face * size * 0.26], [0.0024, 0.0042], Color("d6a638"), Color("f0d060"), 1.0, Vector3.BACK, 5, 4)
		m.lump(top + face * size * 0.12, Vector3(0.13, 0.15, 0.13) * size, Color("9ba348"), Color("aab055"), 0.1, turn, 9)


## A round leaf with a notch, a little cupped, that lies across "up" and points along "ahead".
static func _kidney(m: FindMesh, at: Vector3, up: Vector3, ahead: Vector3, size: float, color: Color) -> void:
	var front := (ahead - up * ahead.dot(up)).normalized()
	var side := front.cross(up).normalized()
	m.surface(12, 48, func(along: float, around: float) -> Vector3:
			var angle := TAU * around
			var reach := (along * 2.0 if along < 0.5 else 2.0 - along * 2.0)
			var edge := (1.0 - 0.72 * pow(maxf(-cos(angle), 0.0), 9.0)) * (1.0 + 0.025 * sin(angle * 17.0))
			var spot := (front * cos(angle) + side * sin(angle)) * reach * edge * size
			return at + spot + up * ((0.0025 if along < 0.5 else -0.0025) + size * (0.2 * reach * reach + 0.05 * sin(angle * 4.0) * reach)),
		func(along: float, around: float) -> Color:
			var reach := (along * 2.0 if along < 0.5 else 2.0 - along * 2.0)
			return color.lightened(0.13 * smoothstep(0.9, 0.99, cos(TAU * around * 9.0)) * smoothstep(0.95, 0.3, reach)).darkened(0.08 * (1.0 - reach)))


# --- Fruit trees --------------------------------------------------------------------------------

## The main limbs of an old fruit tree, open in the middle like a goblet, in a tree one unit tall.
static func fruit_limbs() -> Array:
	var limbs := []
	for i in 5:
		var out := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 5.0 + 0.3 * sin(i * 2.3))
		var aside := out.cross(Vector3.UP) * 0.05 * sin(i * 3.1)
		var tall := 0.62 + 0.06 * sin(i * 1.9)
		limbs.append([Vector3(0.0, 0.2, 0.0) + out * 0.02, Vector3(0.0, 0.31, 0.0) + out * 0.1 + aside, Vector3(0.0, 0.42, 0.0) + out * 0.215 + aside * 2.0, Vector3(0.0, 0.55, 0.0) + out * 0.275 - aside, Vector3(0.0, tall, 0.0) + out * 0.325])
	return limbs


## Side branches of those limbs, as [from, bend, tip].
static func fruit_branches() -> Array:
	var branches := []
	var limbs := fruit_limbs()
	for i in limbs.size():
		var out := Vector3(limbs[i][4].x, 0.0, limbs[i][4].z).normalized()
		for k in 4:
			var from := FindMesh._bend(limbs[i], 0.4 + 0.17 * k)
			var way := (out.rotated(Vector3.UP, [1.15, -1.05, 0.7, -0.75][k]) + Vector3.UP * (0.28 + 0.14 * k)).normalized()
			var long := 0.19 - 0.025 * k
			branches.append([from, from + way * long * 0.55 + Vector3.UP * 0.012, from + way * long + Vector3.DOWN * 0.012 * (2 - k)])
	return branches


## Where the leaves of the tree are, as [middle, radius].
static func fruit_crowns() -> Array:
	var crowns := []
	for limb: Array in fruit_limbs():
		var out := Vector3(limb[4].x, 0.0, limb[4].z).normalized()
		crowns.append([limb[4] + Vector3.UP * 0.02 - out * 0.02, 0.155])
		crowns.append([limb[2] + out.rotated(Vector3.UP, 0.62) * 0.17 + Vector3.UP * 0.04, 0.125])
	crowns.append([Vector3(0.0, 0.7, 0.0), 0.2])
	crowns.append([Vector3(0.05, 0.56, -0.04), 0.19])
	return crowns


static func _fruit_trunk(m: FindMesh) -> void:
	var shade := func(along: float, around: float) -> Color:
		var furrow := sin(around * TAU * 7.0 + 3.0 * sin(along * 11.0)) + 0.5 * sin(around * TAU * 13.0 + along * 31.0)
		return FRUIT_BARK.darkened(0.22 * smoothstep(0.1, -1.0, furrow)).lerp(LICHEN, 0.65 * smoothstep(0.45, 0.95, sin(along * 23.0 + 3.0 * sin(around * TAU + 1.0)) * sin(around * TAU + 2.0 * along)))
	# A short, leaning trunk, wide at the foot.
	m.surface(44, 48, func(along: float, around: float) -> Vector3:
			var turn := TAU * around
			var reach := 0.046 * (1.0 + 0.9 * pow(1.0 - along, 5.0) * (0.75 + 0.35 * sin(turn * 5.0)) + 0.35 * smoothstep(0.7, 1.0, along)) * (1.0 + 0.06 * sin(turn * 7.0 + 3.0 * sin(along * 6.0)) + 0.07 * sin(turn * 2.0 + along * 7.0))
			return Vector3(0.018 * sin(along * 3.0) + cos(turn) * reach, along * 0.235 - 0.012, sin(turn) * reach),
		shade)
	m.lump(Vector3(0.002, 0.22, 0.0), Vector3(0.062, 0.04, 0.062), FRUIT_BARK.darkened(0.1), FRUIT_BARK, 0.12, Basis.IDENTITY, 18)
	for limb: Array in fruit_limbs():
		m.skin(limb, [0.036, 0.03, 0.025, 0.02, 0.015, 0.008], shade, 1.0, Vector3.BACK, 16, 34)
	var number := 0
	for branch: Array in fruit_branches():
		number += 1
		m.limb(branch, [0.0135, 0.009, 0.0045], FRUIT_BARK, FRUIT_BARK.lightened(0.06), 1.0, Vector3.BACK, 9, 14)
		# Short, knobbly spurs, where the blossom comes.
		for k in 6:
			var at := FindMesh._bend(branch, 0.25 + 0.14 * k)
			var way := Vector3(cos(number + k * 2.4), 0.55 + 0.4 * sin(k * 1.7), sin(number + k * 2.4)).normalized()
			m.limb([at, at + way * 0.02 + Vector3.UP * 0.005, at + way * (0.036 + 0.02 * (k % 2)) + Vector3.UP * 0.014], [0.0042, 0.0034, 0.0021], FRUIT_BARK, FRUIT_BARK.lightened(0.12), 1.0, Vector3.BACK, 5, 6)


## Straight young shoots that crowd the crown until somebody prunes them.
static func _water_shoots(m: FindMesh) -> void:
	var number := 0
	for limb: Array in fruit_limbs() + fruit_branches():
		for k in (8 if limb.size() > 3 else 3):
			number += 1
			var at := FindMesh._bend(limb, (0.35 + 0.085 * k) if limb.size() > 3 else (0.4 + 0.22 * k))
			var lean := Vector3(cos(number * 2.4), 0.0, sin(number * 2.4)) * 0.03
			var tall := 0.15 + 0.06 * sin(number * 1.9)
			m.limb([at, at + Vector3.UP * tall * 0.5 + lean * 0.7, at + Vector3.UP * tall + lean], [0.0046, 0.0036, 0.0014], Color("9a6f5a"), Color("ad7d62"), 1.0, Vector3.BACK, 5, 9)


## Ripe fruit all over the lower side of the crown, for a tree one unit tall.
static func _fruit(m: FindMesh, kind: String) -> void:
	var size: float = {"apple": 0.0195, "pear": 0.0185, "plum": 0.0145, "cherry": 0.0105}[kind]
	var number := 0
	for crown: Array in fruit_crowns():
		for k in 7:
			number += 1
			var angle := number * 2.4
			var tilt := 1.35 + 0.75 * fposmod(number * 0.618, 1.0)
			var out := Vector3(sin(tilt) * cos(angle), cos(tilt), sin(tilt) * sin(angle))
			var at: Vector3 = crown[0] + out * crown[1] * 0.97
			if Vector2(at.x, at.z).length() < 0.16:
				continue
			if kind == "cherry":
				for n in 3:
					_one_fruit(m, kind, at + Vector3(cos(n * 2.1), 0, sin(n * 2.1)) * size * 0.75, size, number + n, 6)
			elif kind == "plum" and k % 2:
				for n in 2:
					_one_fruit(m, kind, at + Vector3(n - 0.5, 0.2 * n, 0.3) * size * 1.7, size, number + n, 8)
			else:
				_one_fruit(m, kind, at, size, number, 9)


## A three-legged ladder, and a basket on its hook.
static func _fruit_ladder(m: FindMesh) -> void:
	var foot := [Vector3(-0.38, 0.0, 0.3), Vector3(0.38, 0.0, 0.3)]
	var top := [Vector3(-0.1, 2.3, -0.32), Vector3(0.1, 2.3, -0.32)]
	for side in 2:
		m.limb([foot[side], (foot[side] as Vector3).lerp(top[side], 0.5) + Vector3(0.012, 0, 0.01), top[side]], [0.045, 0.04, 0.035], TIMBER, TIMBER.lightened(0.08), 1.0, Vector3.BACK, 11, 20)
	for i in 7:
		var share := 0.12 + 0.13 * i
		var from: Vector3 = (foot[0] as Vector3).lerp(top[0], share)
		var to: Vector3 = (foot[1] as Vector3).lerp(top[1], share)
		m.limb([from - (to - from).normalized() * 0.055, from.lerp(to, 0.5) + Vector3.DOWN * 0.012, to + (to - from).normalized() * 0.055], [0.03, 0.033, 0.03], CUT_WOOD.darkened(0.08 * (i % 3)), CUT_WOOD.darkened(0.12), 0.8, Vector3.UP, 10, 12)
	m.limb([Vector3(0.0, 2.24, -0.34), Vector3(0.02, 1.1, -0.72), Vector3(0.0, 0.0, -1.05)], [0.038, 0.036, 0.042], TIMBER.darkened(0.08), TIMBER, 1.0, Vector3.RIGHT, 11, 20)
	m.limb([Vector3(-0.19, 2.25, -0.32), Vector3(0.0, 2.26, -0.315), Vector3(0.19, 2.25, -0.32)], [0.05, 0.052, 0.05], TIMBER, TIMBER, 0.8, Vector3.UP, 12, 12)
	_basket(m, Vector3(0.62, 0.0, 0.32), 0.27)


## A round willow basket. Its weavers go in front of one stake and behind the next.
static func _basket(m: FindMesh, at: Vector3, size: float) -> void:
	m.surface(44, 80, func(along: float, around: float) -> Vector3:
			var angle := TAU * around
			var inside := along > 0.6
			var high := clampf(along / 0.52, 0.0, 1.0) if not inside else clampf(1.0 - (along - 0.6) / 0.3, 0.12, 1.0)
			var row := floorf(high * 11.0)
			var weave := 0.035 * sin(angle * 10.0 + PI * row) + 0.03 * sin(high * 11.0 * TAU)
			var reach := size * (0.78 + 0.27 * sin(high * PI * 0.5) + (weave if along < 0.52 else 0.0)) * (0.9 if inside else 1.0) * (1.0 - smoothstep(0.9, 1.0, along))
			return at + Vector3(cos(angle) * reach, high * size * 0.92 + 0.02, sin(angle) * reach),
		func(along: float, around: float) -> Color:
			var high := clampf(along / 0.52, 0.0, 1.0)
			var row := floorf(high * 11.0)
			return Color("8f6d45").darkened(0.1 * smoothstep(0.3, 0.9, sin(along * 95.0))) if along > 0.56 else Color("b18a58").darkened(0.16 * smoothstep(0.2, -0.8, sin(TAU * around * 10.0 + PI * row)) + 0.07 * fposmod(row, 3.0)))
	var rim := []
	for k in 25:
		rim.append(at + Vector3(cos(TAU * k / 24.0) * size * 1.02, size * 0.94 + 0.008 * sin(k * 2.0), sin(TAU * k / 24.0) * size * 1.02))
	m.limb(rim, [0.027, 0.027], Color("a07a4c"), Color("a07a4c"), 1.0, Vector3.UP, 9, 72)
	var hoop := []
	for k in 13:
		var angle := PI * k / 12.0
		hoop.append(at + Vector3(cos(angle) * size * 0.98, size * (0.9 + 0.95 * sin(angle)), 0.0))
	m.limb(hoop, [0.022, 0.026, 0.022], Color("a07a4c"), Color("b18a58"), 1.0, Vector3.BACK, 10, 48)


static func _windfall_heap(m: FindMesh) -> void:
	_grass_floor(m, Vector2(0.52, 0.42))
	MOSSY._fallen_leaves(m, 14, 0.44, 0.05)
	for i in 13:
		var out := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4) * 0.3 * sqrt((i + 0.4) / 13.0)
		var size := 0.074 + 0.008 * (i % 3)
		var kind: String = "pear" if i % 5 == 3 else "apple"
		var high := 0.06 + (0.095 if i < 3 else 0.0)
		_one_fruit(m, kind, Vector3(out.x, high + size * (2.35 if kind == "apple" else 2.6), out.z), size, i, 14, 0.75)
	# A wooden rake leans over them.
	m.limb([Vector3(-0.42, 0.07, 0.24), Vector3(0.05, 0.27, -0.1), Vector3(0.46, 0.4, -0.38)], [0.02, 0.021, 0.019], TIMBER, TIMBER.lightened(0.1), 1.0, Vector3.UP, 10, 18)
	var ahead := (Vector3(-0.42, 0.07, 0.24) - Vector3(0.05, 0.27, -0.1)).normalized()
	var side := ahead.cross(Vector3.UP).normalized()
	m.limb([Vector3(-0.42, 0.075, 0.24) - side * 0.17, Vector3(-0.42, 0.075, 0.24) + side * 0.17], [0.025, 0.025], TIMBER.darkened(0.08), TIMBER.darkened(0.08), 0.8, Vector3.UP, 10, 8)
	for k in 7:
		var from := Vector3(-0.42, 0.07, 0.24) + side * (k - 3) * 0.05
		m.limb([from, from + Vector3.DOWN * 0.05 + ahead * 0.012], [0.0105, 0.006], CUT_WOOD, CUT_WOOD.darkened(0.1), 1.0, Vector3.RIGHT, 7, 5)


static func _twig_heap(m: FindMesh) -> void:
	_grass_floor(m, Vector2(0.52, 0.4))
	for i in 13:
		var angle := 0.35 * sin(i * 2.3)
		var along := Vector3(cos(angle), 0.0, sin(angle))
		var middle := Vector3(0.03 * sin(i * 1.7), 0.065 + 0.024 * (i / 3), 0.12 * sin(i * 2.9) * (1.0 - i / 18.0))
		var long := 0.36 + 0.07 * sin(i * 1.3)
		var bend := along.cross(Vector3.UP) * 0.04 * sin(i * 3.7)
		var twig := [middle - along * long, middle + bend, middle + along * long]
		m.skin(twig, [0.019, 0.017, 0.009], func(share: float, around: float) -> Color: return FRUIT_BARK.darkened(0.08 * (i % 3)).lerp(LICHEN, 0.75 * smoothstep(0.3, 0.8, sin(share * 27.0 + i) * sin(TAU * around + i))), 1.0, Vector3.UP, 9, 18)
		for k in 2:
			var at := FindMesh._bend(twig, 0.55 + 0.25 * k)
			var way := (along + along.cross(Vector3.UP) * (0.8 if k else -0.8) + Vector3.UP * 0.2).normalized()
			m.limb([at, at + way * 0.07, at + way * 0.13 + Vector3.UP * 0.012], [0.01, 0.007, 0.003], FRUIT_BARK, FRUIT_BARK.lightened(0.1), 1.0, Vector3.UP, 6, 8)


## Two straw skeps on a bench, for the bees that look after the blossom.
static func _bee_skeps(m: FindMesh) -> void:
	for z: float in [-0.17, 0.0, 0.17]:
		m.limb([Vector3(-0.98, 0.5, z), Vector3(0.0, 0.49, z), Vector3(0.98, 0.5, z)], [0.085, 0.086, 0.085], TIMBER.darkened(0.05 * absf(z) * 10.0), TIMBER, 0.42, Vector3.UP, 14, 14)
	for x: float in [-0.76, 0.76]:
		for z: float in [-0.17, 0.17]:
			m.limb([Vector3(x, 0.48, z), Vector3(x * 1.06, 0.0, z * 1.35)], [0.05, 0.043], TIMBER.darkened(0.14), TIMBER.darkened(0.08), 1.0, Vector3.RIGHT, 11, 8)
		m.limb([Vector3(x, 0.44, -0.25), Vector3(x, 0.44, 0.25)], [0.045, 0.045], TIMBER.darkened(0.1), TIMBER.darkened(0.1), 1.0, Vector3.UP, 10, 6)
	for skep: Array in [[Vector3(-0.44, 0.53, 0.0), 1.0], [Vector3(0.46, 0.53, 0.0), 0.88]]:
		var at: Vector3 = skep[0]
		var size: float = skep[1]
		var coils := 12.0
		m.surface(108, 56, func(along: float, around: float) -> Vector3:
				# One rope of straw, wound from the rim up to the crown.
				var high := along * coils
				var ring := fposmod(high + around, 1.0) - 0.5
				var tilt := clampf((along * coils + around - 0.5) / coils, 0.0, 1.0) * PI * 0.5
				var reach := 0.335 * pow(cos(tilt), 0.62) + 0.024 * sqrt(maxf(1.0 - 4.0 * ring * ring, 0.0)) * smoothstep(1.0, 0.94, along)
				return at + Vector3(cos(TAU * around) * reach, 0.56 * sin(tilt) + 0.01, sin(TAU * around) * reach) * size,
			func(along: float, around: float) -> Color:
				var ring := absf(fposmod(along * coils + around, 1.0) - 0.5)
				var ties := smoothstep(0.75, 0.95, sin(around * TAU * 22.0 + 1.1 * floorf(along * coils + around)))
				var angle := absf(angle_difference(TAU * around, PI * 0.5))
				var door := smoothstep(0.24, 0.17, angle) * smoothstep(0.17, 0.13, along)
				return Color("c9a55e").darkened(0.32 * smoothstep(0.3, 0.5, ring) + 0.16 * ties).lerp(Color("4a3428"), door))
		m.limb([at + Vector3(0, 0.55, 0) * size, at + Vector3(0.0, 0.64, 0) * size], [0.05 * size, 0.03 * size], Color("c9a55e"), Color("b18c4a"), 1.0, Vector3.RIGHT, 12, 8)
		# A small landing board under each door.
		m.limb([at + Vector3(-0.11, -0.005, 0.36) * size, at + Vector3(0.11, -0.005, 0.36) * size], [0.055, 0.055], TIMBER.lightened(0.05), TIMBER, 0.3, Vector3.UP, 12, 8)
	for i in 5:
		var at := Vector3(-0.42 + 0.24 * i, 0.72 + 0.12 * sin(i * 2.3), 0.5 + 0.07 * sin(i * 1.7))
		m.skin([at + Vector3(-0.022, -0.004, 0), at + Vector3(0.022, 0.004, 0)], [0.008, 0.014, 0.012], func(along: float, _around: float) -> Color: return Color("4a3a30").lerp(Color("cf9a40"), smoothstep(0.0, 0.5, sin(along * 22.0))), 1.0, Vector3.UP, 9, 12)
		for side: float in [-1.0, 1.0]:
			m.limb([at + Vector3(0.004, 0.012, 0), at + Vector3(-0.012, 0.028, side * 0.03)], [0.004, 0.011], Color("d5ccb8"), Color("e2dacb"), 0.2, Vector3.UP, 7, 6)


# --- Hazel --------------------------------------------------------------------------------------

## The rods of a grown stool, one unit tall, as lines of points.
static func hazel_lines() -> Array:
	var lines := []
	for i in 19:
		var out := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var far := sqrt((i + 0.5) / 19.0)
		var foot := out * 0.075 * far
		var tall := 1.0 - 0.13 * far + 0.07 * sin(i * 2.9)
		var lean := out * (0.06 + 0.3 * far)
		lines.append([foot, foot + lean * 0.16 + Vector3.UP * tall * 0.33, foot + lean * 0.48 + Vector3.UP * tall * 0.68, foot + lean + Vector3.UP * tall * 0.97])
	return lines


## Where the leaves of a stool are, as [middle, radius].
static func hazel_crowns() -> Array:
	var crowns := []
	var lines := hazel_lines()
	for i in 26:
		var share := 0.4 + 0.57 * fposmod(i * 0.7549, 1.0)
		var line: Array = lines[(i * 7 + 2) % lines.size()]
		crowns.append([FindMesh._bend(line, share) + Vector3(cos(i * 2.4), 0.2, sin(i * 2.4)) * 0.03, 0.078 + 0.06 * sin(PI * share) + 0.012 * sin(i * 1.9)])
	return crowns


## The old stump. Many heads of pale, slanted cuts on one mossy foot, with fresh shoots.
static func _hazel_stump(m: FindMesh) -> void:
	m.surface(26, 56, func(along: float, around: float) -> Vector3:
			var turn := TAU * around
			var out := cos(along * PI * 0.5)
			var reach := 0.62 * (1.0 + 0.11 * sin(turn * 3.0 + 0.5) + 0.06 * sin(turn * 7.0)) * out
			return Vector3(cos(turn) * reach, 0.3 * sin(along * PI * 0.5) * (1.0 + 0.16 * sin(turn * 4.0 + out * 5.0) * out) - 0.03, sin(turn) * reach),
		func(along: float, around: float) -> Color:
			var turn := TAU * around
			return Color("7b6550").darkened(0.16 * smoothstep(0.2, 0.9, sin(turn * 15.0 + 3.0 * sin(along * 9.0)))).lerp(MOSSY.MOSS, 0.9 * smoothstep(0.1, 0.6, sin(turn * 4.0 + 2.0) + 0.5 * sin(along * 15.0) - 0.15)))
	for i in 24:
		var out := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var far := 0.52 * sqrt((i + 0.4) / 24.0)
		var foot := out * far + Vector3.UP * (0.28 * sqrt(maxf(1.0 - far * far / 0.38, 0.0)) - 0.05)
		var thick := 0.052 + 0.014 * sin(i * 1.7)
		var way := (Vector3.UP + out * far * 0.7).normalized()
		var tall := 0.17 + 0.05 * sin(i * 2.9)
		m.surface(18, 20, func(along: float, around: float) -> Vector3:
				var turn := _facing(way)
				var share := minf(along / 0.8, 1.0)
				var reach := thick * (1.0 + 0.2 * (1.0 - share)) * (1.0 - smoothstep(0.8, 1.0, along))
				var spot := Vector3(cos(TAU * around) * reach, share * tall, sin(TAU * around) * reach)
				# Every cut slopes, so that the rain runs off.
				spot.y += share * (spot.x * out.x + spot.z * out.z) * -0.75
				return foot + turn * spot,
			func(along: float, around: float) -> Color:
				if along > 0.8:
					return CUT_WOOD.lightened(0.06).darkened(0.12 * smoothstep(0.2, 0.9, sin((along - 0.8) * 90.0)))
				return HAZEL_BARK.darkened(0.12 * smoothstep(0.3, 0.9, sin(around * TAU * 4.0 + i))))


static func _hazel_rods(m: FindMesh) -> void:
	var lines := hazel_lines()
	m.surface(16, 40, func(along: float, around: float) -> Vector3:
			var turn := TAU * around
			var out := cos(along * PI * 0.5)
			return Vector3(cos(turn), 0.0, sin(turn)) * 0.12 * (1.0 + 0.11 * sin(turn * 3.0 + 0.5)) * out + Vector3.UP * (0.055 * sin(along * PI * 0.5) - 0.006),
		func(along: float, around: float) -> Color: return Color("7b6550").lerp(MOSSY.MOSS, 0.85 * smoothstep(0.0, 0.6, sin(TAU * around * 4.0 + 2.0) + 0.5 * sin(along * 15.0))))
	for i in lines.size():
		m.skin(lines[i], [0.0125, 0.011, 0.009, 0.0068, 0.0035].map(func(t: float) -> float: return t * (1.0 + 0.14 * sin(i * 2.1))), func(along: float, around: float) -> Color:
			var lines_across := smoothstep(0.86, 0.98, sin(along * 74.0 + i + 0.8 * sin(TAU * around)))
			return HAZEL_BARK.darkened(0.06 * (i % 3)).lightened(0.14 * lines_across).lerp(MOSSY.MOSS, 0.55 * smoothstep(0.16, 0.02, along)), 1.0, Vector3.BACK, 9, 24)
		for k in 5:
			var at := FindMesh._bend(lines[i], 0.5 + 0.1 * k)
			var way := Vector3(cos(i + k * 2.4), 0.75, sin(i + k * 2.4)).normalized()
			m.limb([at, at + way * 0.045, at + way * (0.085 + 0.02 * (k % 2)) + Vector3.UP * 0.012], [0.0036, 0.0026, 0.0012], HAZEL_BARK, HAZEL_BARK.lightened(0.12), 1.0, Vector3.BACK, 5, 7)


static func _hazel_tassels(m: FindMesh) -> void:
	var lines := hazel_lines()
	for i in range(2, lines.size()):
		for k in 5:
			var at := FindMesh._bend(lines[i], 0.5 + 0.1 * k) + Vector3(cos(i + k * 2.4), 0.75, sin(i + k * 2.4)).normalized() * 0.055
			for n in 2:
				m.limb([at + Vector3(0.006 * n, 0, 0), at + Vector3(0.006 * n + 0.002, -0.02, 0.002), at + Vector3(0.012 * n - 0.002, -0.042 - 0.006 * n, 0.003)], [0.0028, 0.0038, 0.0025], Color("b89a4a"), Color("d8bd66"), 1.0, Vector3.BACK, 6, 8)


## Clusters of nuts in ragged green ruffs.
static func _hazel_nuts(m: FindMesh) -> void:
	var number := 0
	for crown: Array in hazel_crowns():
		for k in 4:
			number += 1
			var angle := number * 2.4
			var out := Vector3(cos(angle), -0.35 - 0.3 * (k % 2), sin(angle)).normalized()
			var at: Vector3 = crown[0] + out * crown[1] * 0.93
			if Vector2(at.x, at.z).length() < 0.12:
				continue
			for n in 3:
				var way := (Vector3.DOWN + Vector3(cos(n * 2.1), 0.0, sin(n * 2.1)) * 0.75).normalized()
				var middle := at + way * 0.016
				m.orb(middle, Vector3(0.0125, 0.0155, 0.0125), func(ray: Vector3) -> Color: return Color("8f5c33").lerp(Color("c29a68"), smoothstep(0.2, 0.7, ray.y)), _facing(-way), 6)
				for p in 5:
					var ray := _facing(way) * Vector3.RIGHT.rotated(Vector3.UP, p * TAU / 5.0)
					m.petal(at, (way + ray * 0.75).normalized(), ray, 0.021, 0.0145, [0.7, 1.0, 0.85, 0.35], Color("a9b665").darkened(0.06 * (p % 2)), -0.35, STILL)


static func _rod_stack(m: FindMesh) -> void:
	for x: float in [-0.7, 0.7]:
		for z: float in [-0.3, 0.3]:
			m.limb([Vector3(x, 0.0, z), Vector3(x + 0.02, 0.66, z * 1.05)], [0.036, 0.03], HAZEL_BARK.darkened(0.12), HAZEL_BARK, 1.0, Vector3.RIGHT, 10, 8)
	for i in 23:
		var row := 0
		var rest := i
		while rest >= 6 - (row % 2):
			rest -= 6 - (row % 2)
			row += 1
		var z := (rest - (5 - row % 2) / 2.0) * 0.098
		var y := 0.055 + row * 0.084
		var from := Vector3(-1.2 + 0.09 * sin(i * 2.1), y, z)
		var to := Vector3(1.2 + 0.1 * sin(i * 3.3), y, z + 0.012 * sin(i * 1.3))
		m.skin([from, from.lerp(to, 0.5) + Vector3(0, 0.008 * sin(i), 0.006), to], [0.048, 0.044, 0.036], func(along: float, around: float) -> Color:
			if along < 0.045 or along > 0.96:
				return CUT_WOOD
			return HAZEL_BARK.darkened(0.07 * (i % 3)).lightened(0.12 * smoothstep(0.86, 0.98, sin(along * 60.0 + i + 0.8 * sin(TAU * around)))), 1.0, Vector3.UP, 12, 26)


## A panel of split hazel, woven round upright rods.
static func _hurdle(m: FindMesh) -> void:
	var posts := 7
	for i in posts:
		var x := -1.2 + 0.4 * i
		m.limb([Vector3(x, -0.32, 0.0), Vector3(x + 0.01 * sin(i), 0.6, 0.0), Vector3(x, 1.24 + 0.05 * sin(i * 2.3), 0.0)], [0.036, 0.034, 0.028], HAZEL_BARK, HAZEL_BARK.lightened(0.05), 1.0, Vector3.BACK, 10, 14)
	for row in 20:
		var y := 0.09 + 0.053 * row
		var line := []
		for i in posts * 2 + 1:
			var x := -1.29 + 2.58 * i / (posts * 2.0)
			line.append(Vector3(x, y + 0.008 * sin(i * 1.7 + row), 0.047 * sin((x + 1.2) / 0.4 * PI + PI * 0.5 + PI * (row % 2))))
		m.skin(line, [0.031, 0.034, 0.03], func(along: float, around: float) -> Color:
			var is_split := smoothstep(0.1, 0.35, sin(TAU * around + (0.0 if row % 3 else PI)))
			return HAZEL_BARK.darkened(0.08 * (row % 3)).lerp(CUT_WOOD.darkened(0.1 + 0.06 * sin(along * 40.0)), 0.8 * is_split), 0.85, Vector3.UP, 9, 84)


static func _stick_heap(m: FindMesh) -> void:
	MOSSY._forest_floor(m, Vector2(0.56, 0.4), 0.5)
	MOSSY._fallen_leaves(m, 10, 0.46, 0.055)
	for i in 11:
		var row := 0 if i < 5 else 1 if i < 9 else 2
		var place := i if i < 5 else i - 5 if i < 9 else i - 9
		var z: float = (place - [2.0, 1.5, 0.5][row]) * 0.09
		var y := 0.095 + 0.076 * row
		var from := Vector3(-0.44 + 0.05 * sin(i * 2.3), y, z + 0.018 * sin(i * 1.9))
		var to := Vector3(0.44 + 0.06 * sin(i * 3.1), y + 0.01, z - 0.018 * sin(i * 1.9))
		m.skin([from, from.lerp(to, 0.5) + Vector3(0, 0.012 * sin(i * 1.3), 0.012 * cos(i)), to], [0.044, 0.041, 0.034], func(along: float, around: float) -> Color:
			if along < 0.05 or along > 0.955:
				return CUT_WOOD.darkened(0.12)
			var furrow := sin(around * TAU * 5.0 + 2.0 * sin(along * 13.0 + i))
			return HAZEL_BARK.lerp(Color("7b6755"), 0.5 * (i % 2)).darkened(0.16 * smoothstep(0.2, 0.9, furrow)).lerp(MOSSY.MOSS, 0.7 * smoothstep(0.4, 0.9, -sin(TAU * around) * sin(along * 9.0 + i))), 1.0, Vector3.UP, 13, 24)
	# Tied round with a twisted withy.
	for x: float in [-0.2, 0.21]:
		var ring := []
		for hold: Vector2 in [Vector2(0.0, 0.045), Vector2(0.19, 0.055), Vector2(0.235, 0.1), Vector2(0.195, 0.175), Vector2(0.1, 0.29), Vector2(0.0, 0.312), Vector2(-0.1, 0.29), Vector2(-0.195, 0.175), Vector2(-0.235, 0.1), Vector2(-0.19, 0.055), Vector2(0.0, 0.045)]:
			ring.append(Vector3(x + 0.012 * sin(hold.x * 9.0), hold.y, hold.x))
		m.lump(Vector3(x + 0.01, 0.245, 0.155), Vector3(0.026, 0.024, 0.022), WILLOW_ROD.darkened(0.1), WILLOW_ROD, 0.15, Basis.IDENTITY, 9)
		for way: float in [-1.0, 1.0]:
			m.limb([Vector3(x + 0.01, 0.245, 0.16), Vector3(x + 0.05 * way, 0.225, 0.2), Vector3(x + 0.08 * way, 0.18, 0.225)], [0.011, 0.009, 0.004], WILLOW_ROD, WILLOW_ROD, 1.0, Vector3.UP, 7, 10)
		m.limb(ring, [0.0135, 0.0135], WILLOW_ROD, WILLOW_ROD, 1.0, Vector3.RIGHT, 7, 60)


# --- Hay and water ------------------------------------------------------------------------------

## One clump of the hay meadow, to be drawn many times over.
static func _meadow_grass(m: FindMesh, look: String) -> void:
	var is_ripe := look == "ripe"
	var green := Color("8c9a55") if look == "flowers" else Color("a89a5e") if is_ripe else Color("86a052")
	var tall := 0.3 if look == "young" else 0.5
	for i in 20:
		var foot := _ring(i, 20, 0.2 * sqrt(fposmod(i * 0.381, 1.0))).rotated(Vector3.UP, i * 0.7)
		m.leaf(foot, i * 2.4, 1.42 - 0.07 * (i % 4), 0.6 - 0.2 * (i % 4), tall * (0.75 + 0.1 * (i * 3 % 5)), 0.021, [0.8, 1.0, 0.95, 0.7, 0.08], green.lerp(Color("a3ad5e") if not is_ripe else Color("c0ab6c"), 0.22 * (i % 4)), {"healthy": 0.0, "sway": 0.07})
	if look == "young":
		return
	for i in 5:
		# Seed heads of the taller grasses.
		var foot := _ring(i, 5, 0.12)
		var top := foot * 1.5 + Vector3.UP * (0.62 + 0.05 * (i % 3))
		var straw := Color("b5a063") if is_ripe else Color("a3a068")
		m.limb([foot, foot.lerp(top, 0.6) + foot * 0.1, top], [0.0055, 0.0045, 0.003], green, straw, 1.0, Vector3.BACK, 4, 4)
		for k in 6:
			var at := foot.lerp(top, 0.8 + 0.034 * k)
			var way := (Vector3(cos(k * 2.4), 1.15, sin(k * 2.4))).normalized()
			m.limb([at, at + way * (0.052 - 0.004 * k)], [0.004, 0.009, 0.002], straw, straw.lightened(0.08), 1.0, Vector3.BACK, 4, 3)
	if is_ripe:
		for i in 2:
			var foot := _ring(i, 2, 0.15).rotated(Vector3.UP, 0.8)
			var top := foot * 1.2 + Vector3.UP * (0.46 + 0.04 * i)
			_stem(m, foot, top, Color("97804e"), 0.008)
			m.limb([top - Vector3.UP * 0.012, top + Vector3.UP * 0.008, top + Vector3.UP * 0.034], [0.008, 0.019, 0.014, 0.022], Color("7a5b3e"), Color("b3956a"), 1.0, Vector3.BACK, 7, 6)
		return
	for i in 7:
		var foot := _ring(i, 7, 0.2).rotated(Vector3.UP, 0.4)
		var top: Vector3 = foot * 1.12 + Vector3.UP * [0.5, 0.42, 0.56, 0.38, 0.46, 0.52, 0.4][i]
		_stem(m, foot, top, LEAF, 0.008)
		var face := _tipped(foot, 0.4)
		match i % 4:
			0:
				# Oxeye daisy.
				_rays(m, top, face, 13, 0.062, 0.019, Color("e6dfcd"))
				m.lump(top + face * 0.007, Vector3(0.023, 0.013, 0.023), Color("d0a03c"), Color("deb552"), 0.04, _facing(face), 6)
			1:
				# Meadow buttercup.
				_bloom(m, top, face, 5, 0.043, Color("dcb63c"), Color("b9a23a"), 0.5, 0.8, 0.2)
			2:
				# Common knapweed, a thistly knob with a purple brush.
				m.lump(top, Vector3(0.022, 0.025, 0.022), Color("5f5138"), Color("7a6a48"), 0.06, _facing(face), 7)
				var turn := _facing(face)
				for k in 16:
					var ray := turn * Vector3.RIGHT.rotated(Vector3.UP, k * 2.4)
					var open := sqrt((k + 0.5) / 16.0)
					m.limb([top + face * 0.016, top + face * (0.052 - 0.02 * open) + ray * 0.044 * open], [0.004, 0.005, 0.002], Color("965c8e"), Color("b57aa8"), 1.0, Vector3.BACK, 4, 3)
			3:
				# Ragged robin, whose petals are cut into ribbons.
				var turn := _facing(face)
				for k in 5:
					for n in 3:
						var ray := turn * Vector3.RIGHT.rotated(Vector3.UP, k * TAU / 5.0 + (n - 1) * 0.3)
						m.limb([top, top + ray * 0.028 + face * 0.007, top + ray * (0.05 + 0.008 * (n % 2)) + face * 0.002], [0.0036, 0.0052, 0.0016], Color("c9809c"), Color("d99bb2"), 0.5, face, 4, 4)


## Cut grass in a loose row, as the scythe leaves it.
static func _swathe(m: FindMesh, color: Color) -> void:
	m.surface(28, 30, func(along: float, around: float) -> Vector3:
			var x := lerpf(-0.72, 0.72, along)
			var fat := sqrt(maxf(1.0 - pow(absf(x) / 0.72, 4.0), 0.0))
			var ripple := 0.9 + 0.16 * sin(along * 17.0 + around * 9.0) + 0.11 * sin(along * 41.0 - around * 20.0)
			return Vector3(x, maxf(sin(TAU * around) * 0.12, -0.03) * fat * ripple + 0.01, cos(TAU * around) * 0.27 * fat * ripple + 0.04 * sin(x * 4.0)),
		func(along: float, around: float) -> Color: return color.darkened(0.1 + 0.1 * smoothstep(-0.4, 0.8, sin(along * 90.0 + 3.0 * sin(around * TAU * 6.0)))))
	for i in 270:
		var x := lerpf(-0.7, 0.7, fposmod(i * 0.7549, 1.0))
		var z := 0.25 * (2.0 * fposmod(i * 0.5698, 1.0) - 1.0)
		var high := 0.125 * sqrt(maxf(1.0 - z * z / 0.085, 0.0)) * sqrt(maxf(1.0 - pow(absf(x) / 0.74, 4.0), 0.05))
		var angle := 1.2 + 0.7 * sin(i * 1.9)
		var way := Vector3(cos(angle), 0.0, sin(angle))
		var at := Vector3(x, high + 0.045, z + 0.04 * sin(x * 4.0))
		m.petal(at - way * 0.13 + Vector3.DOWN * 0.02, (way + Vector3.UP * 0.22).normalized(), (Vector3.UP - way * 0.22).normalized(), 0.3, 0.021, [0.5, 1.0, 1.0, 0.8, 0.2], color.lightened(0.06 * (i % 4)).darkened(0.05 * (i % 3)), 0.6, {"sway": 0.0, "flop": 0.0, "healthy": 0.0})


## A little stack, combed so that the rain runs down it.
static func _haycock(m: FindMesh) -> void:
	m.surface(44, 60, func(along: float, around: float) -> Vector3:
			var turn := TAU * around
			var high := pow(along, 0.85)
			var reach := 0.62 * pow(maxf(1.0 - pow(high, 2.1), 0.0), 0.62) * (1.0 + 0.035 * sin(turn * 3.0 + 1.0) + 0.012 * sin(turn * 13.0 + 3.0 * sin(along * 5.0))) * (1.0 - 0.13 * smoothstep(0.12, 0.0, along))
			return Vector3(cos(turn) * reach + 0.16 * high * high, high * 1.06, sin(turn) * reach + 0.05 * high * high),
		func(along: float, around: float) -> Color:
			var strands := sin(around * TAU * 33.0 + 5.0 * sin(along * 6.0)) + 0.6 * sin(around * TAU * 71.0 - 4.0 * along)
			return HAY_GOLD.darkened(0.12 + 0.14 * smoothstep(0.0, 1.2, -strands)))
	for i in 560:
		var high := 0.05 + 0.9 * fposmod(i * 0.7549, 1.0)
		var out := Vector3.RIGHT.rotated(Vector3.UP, i * 3.58)
		var reach := 0.62 * pow(maxf(1.0 - pow(high, 2.1), 0.0), 0.62)
		var lift := Vector3(0.16 * high * high, high * 1.06, 0.05 * high * high)
		var at := out * reach * (1.0 + 0.02 * (i % 3)) + lift
		# Each wisp lies down the slope.
		var below := maxf(high - 0.06, 0.0)
		var foot := out * 0.62 * pow(maxf(1.0 - pow(below, 2.1), 0.0), 0.62) + Vector3(0.16 * below * below, below * 1.06, 0.05 * below * below)
		var down := (foot - out * reach - lift).normalized()
		var way := (down + out * 0.16 + Vector3.UP * 0.05 + out.cross(Vector3.UP) * 0.3 * sin(i * 1.7)).normalized()
		m.petal(at, way, (out + Vector3.UP * (0.35 + high)).normalized(), 0.27, 0.021, [0.6, 1.0, 1.0, 0.7, 0.2], HAY_GOLD.lightened(0.05 * (i % 4)).darkened(0.05 * (i % 3)), 0.15, {"sway": 0.0, "flop": 0.0, "healthy": 0.0})


## A board between two grooved posts, with a crossbeam to lift it by. It stands along X.
static func _sluice(m: FindMesh, is_open: bool) -> void:
	for side: float in [-1.0, 1.0]:
		m.skin([Vector3(side * 0.86, -0.7, 0.0), Vector3(side * 0.86, 0.6, 0.0), Vector3(side * 0.86, 1.66, 0.0)], [0.135, 0.13, 0.12], func(along: float, around: float) -> Color: return TIMBER.darkened(0.16 * smoothstep(0.3, 0.95, sin(around * TAU * 9.0 + 2.0 * sin(along * 9.0)))).lerp(MOSSY.MOSS.darkened(0.15), 0.75 * smoothstep(0.42, 0.2, along + 0.04 * sin(around * TAU * 3.0))), 1.0, Vector3.BACK, 24, 40)
		m.limb([Vector3(side * 0.86, 1.02, 0.03), Vector3(side * 0.88, 0.4, 0.42), Vector3(side * 0.9, -0.22, 0.75)], [0.06, 0.06, 0.06], TIMBER.darkened(0.12), TIMBER.darkened(0.05), 1.0, Vector3.RIGHT, 12, 14)
		m.surface(20, 28, func(along: float, around: float) -> Vector3:
				var share := along
				return Vector3(side * 0.86, 0, 0) + Vector3(cos(TAU * around) * 0.15 * (1.0 - smoothstep(0.72, 1.0, share)), 1.6 + 0.1 * smoothstep(0.0, 1.0, share), sin(TAU * around) * 0.15 * (1.0 - smoothstep(0.72, 1.0, share))),
			func(_along: float, _around: float) -> Color: return TIMBER.lightened(0.05))
	for z: float in [-0.085, 0.085]:
		m.limb([Vector3(-1.12, 1.4, z), Vector3(0.0, 1.39, z), Vector3(1.12, 1.4, z)], [0.07, 0.072, 0.07], TIMBER, TIMBER.lightened(0.06), 0.9, Vector3.UP, 13, 16)
	# Planks on either side keep the water from slipping round it.
	for side: float in [-1.0, 1.0]:
		for k in 3:
			m.limb([Vector3(side * 0.94, -0.3 + 0.2 * k, -0.02), Vector3(side * 1.4, -0.3 + 0.2 * k, -0.03), Vector3(side * (1.95 + 0.05 * k), -0.3 + 0.2 * k, -0.02)], [0.098, 0.1, 0.098], TIMBER.darkened(0.16 - 0.05 * k), TIMBER.darkened(0.2 - 0.05 * k), 0.42, Vector3.BACK, 14, 14)
		m.limb([Vector3(side * 1.55, -0.6, 0.07), Vector3(side * 1.56, 0.34, 0.065)], [0.055, 0.048], TIMBER.darkened(0.12), TIMBER, 1.0, Vector3.BACK, 12, 10)
	# The board slides up and down between the posts.
	var lift := 0.52 if is_open else 0.0
	for k in 3:
		var y := -0.3 + 0.215 * k + lift
		m.surface(18, 28, func(along: float, around: float) -> Vector3:
				var angle := TAU * around
				var corner := pow(absf(cos(angle)), 0.35) * signf(cos(angle))
				var edge := pow(absf(sin(angle)), 0.35) * signf(sin(angle))
				return Vector3(lerpf(-0.76, 0.76, along), y + corner * 0.104, edge * 0.042),
			func(along: float, around: float) -> Color: return TIMBER.darkened(0.06 * k + 0.13 * smoothstep(0.4, 0.95, sin(cos(TAU * around) * 11.0 + 1.5 * sin(along * 9.0 + k)))).lerp(MOSSY.MOSS.darkened(0.2), 0.6 * smoothstep(1.0, -0.5, k + cos(TAU * around)) * 0.8))
	var top := 0.235 + lift
	for x: float in [-0.3, 0.3]:
		m.limb([Vector3(x, top - 0.32, 0.055), Vector3(x, top + 0.2, 0.055), Vector3(x, top + 0.62, 0.0)], [0.043, 0.04, 0.036], TIMBER.darkened(0.1), TIMBER, 0.8, Vector3.BACK, 11, 14)
		for y: float in [top - 0.27, top - 0.07]:
			m.lump(Vector3(x, y, 0.093), Vector3(0.017, 0.017, 0.012), Color("5f5652"), Color("77706a"), 0.0, Basis.IDENTITY, 9)
	m.limb([Vector3(-0.44, top + 0.6, 0.0), Vector3(0.0, top + 0.61, 0.0), Vector3(0.44, top + 0.6, 0.0)], [0.036, 0.04, 0.036], CUT_WOOD.darkened(0.1), CUT_WOOD, 1.0, Vector3.UP, 12, 14)


## Where the rods of a pollard sprout, in a tree one unit tall, as [foot, way].
static func willow_heads() -> Array:
	var heads := []
	for i in 46:
		var tilt := acos(1.0 - 1.12 * (i + 0.5) / 46.0)
		var out := Vector3(sin(tilt) * cos(i * 2.4), cos(tilt), sin(tilt) * sin(i * 2.4))
		heads.append([Vector3(0.012, 0.435, 0.0) + out * Vector3(0.095, 0.062, 0.095), out])
	return heads


## An old willow, cut at the same height for so long that it has grown a knobbly head.
static func _willow_trunk(m: FindMesh) -> void:
	var bark := Color("94836d")
	m.surface(70, 56, func(along: float, around: float) -> Vector3:
			var turn := TAU * around
			var share := clampf(along / 0.7, 0.0, 1.0)
			var over := smoothstep(0.7, 1.0, along)
			var reach := 0.056 * (1.0 + 0.75 * pow(1.0 - share, 5.0) * (0.8 + 0.35 * sin(turn * 5.0))) * (1.0 + 0.07 * sin(turn * 6.0 + 2.5 * sin(share * 5.0)) + 0.05 * sin(turn * 2.0 + share * 6.0))
			reach = lerpf(reach, 0.1 * (1.0 + 0.13 * sin(turn * 5.0 + 1.0) + 0.09 * sin(turn * 9.0)), smoothstep(0.36, 0.82, along)) * cos(over * PI * 0.5)
			return Vector3(0.012 * share + cos(turn) * reach, share * 0.42 - 0.012 + 0.07 * sin(over * PI * 0.5) * (1.0 + 0.15 * sin(turn * 4.0) * (1.0 - over)), sin(turn) * reach),
		func(along: float, around: float) -> Color:
			var furrow := sin(around * TAU * 11.0 + 3.0 * sin(along * 13.0)) + 0.5 * sin(around * TAU * 19.0 - along * 27.0)
			return bark.darkened(0.28 * smoothstep(0.1, -1.0, furrow)).lerp(MOSSY.MOSS, 0.6 * smoothstep(0.5, 0.95, sin(around * TAU + 2.2) * sin(along * 5.0))))
	for i in 22:
		var head: Array = willow_heads()[i * 2 + 1]
		if i % 2 == 0:
			m.lump(head[0] - head[1] * 0.021, Vector3(0.034, 0.02, 0.034) * (1.0 + 0.2 * sin(i * 2.1)), bark.darkened(0.2), bark.darkened(0.04), 0.3, _facing(head[1]), 14)
		m.limb([head[0] - head[1] * 0.012, head[0] + head[1] * (0.012 + 0.005 * (i % 3))], [0.0066, 0.0056], WILLOW_ROD.darkened(0.25), CUT_WOOD.darkened(0.08), 1.0, Vector3.BACK, 8, 5)


static func _willow_rods(m: FindMesh) -> void:
	var heads := willow_heads()
	for i in heads.size():
		var foot: Vector3 = heads[i][0]
		var out: Vector3 = heads[i][1]
		var tall := 0.47 + 0.07 * sin(i * 1.9)
		var way := Vector3(out.x, 0.0, out.z)
		m.limb([foot - out * 0.012, foot + way * 0.07 + Vector3.UP * tall * 0.3, foot + way * 0.15 + Vector3.UP * tall * 0.7, foot + way * 0.2 + Vector3.UP * tall], [0.0056, 0.0048, 0.0034, 0.0012], WILLOW_ROD.darkened(0.08 * (i % 3)), WILLOW_ROD.lightened(0.12), 1.0, Vector3.BACK, 6, 13)


## Smooth, wet clay where the bank has slipped, and a little of it dug out.
static func _clay_bank(m: FindMesh) -> void:
	var first := m.count()
	m.surface(44, 72, func(along: float, around: float) -> Vector3:
			var turn := TAU * around
			var out := cos(along * PI * 0.5)
			# A flat top level with the turf, a steep face in front and a long slope behind.
			var spot := Vector3(cos(turn) * 0.78 * (1.0 + 0.08 * sin(turn * 3.0)) * out, 0.3 * smoothstep(1.0, 0.76 if sin(turn) > 0.0 else 0.2, out) * (1.0 + 0.05 * sin(turn * 2.0 + 1.0)) - 0.03, sin(turn) * (0.27 if sin(turn) > 0.0 else 0.34) * out)
			# Three scoops of a spade.
			for k in 3:
				var off := Vector2((spot.x - 0.2 * (k - 1)) / 0.11, (spot.y - 0.12) / 0.15).length()
				if spot.z > 0.0:
					spot.z -= 0.09 * smoothstep(1.1, 0.45, off)
			return spot,
		func(along: float, around: float) -> Color:
			var turn := TAU * around
			var bands := smoothstep(0.55, 0.95, sin(cos(along * PI * 0.5) * 45.0 + 0.8 * sin(turn * 3.0)))
			return Color("b8977a").darkened(0.13 * bands))
	# The turf lies over it all but the face, with a ragged lip.
	m.overgrow(first, func(at: Vector3) -> float:
			var face := smoothstep(0.02, 0.05, at.z + 0.02 * sin(at.x * 23.0) + 0.015 * sin(at.x * 41.0)) * smoothstep(0.66, 0.46, absf(at.x)) * smoothstep(-0.02, 0.03, at.y)
			return lerpf(1.0, FindMesh.BARE, face))
	for i in 34:
		var foot := Vector3(-0.56 + 1.12 * fposmod(i * 0.618, 1.0), 0.24, 0.03 - 0.16 * fposmod(i * 0.7549, 1.0))
		m.leaf(foot, 0.6 + i * 2.4, 1.35 - 0.08 * (i % 4), 0.3 - 0.25 * (i % 4), 0.16 + 0.025 * (i % 4), 0.018, [0.8, 1.0, 0.9, 0.6, 0.08], LEAF.lerp(DARK_LEAF, 0.3 * (i % 3)), {"sway": 0.05})
	for i in 5:
		m.lump(Vector3([-0.3, -0.14, 0.12, 0.31, 0.42][i], 0.03, [0.27, 0.32, 0.3, 0.28, 0.2][i]), Vector3(0.07, 0.05, 0.06) * (1.0 + 0.2 * sin(i * 2.0)), Color("977459"), Color("b08a6c"), 0.12, Basis(Vector3.UP, i * 1.1), 13)
