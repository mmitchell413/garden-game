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
		"fieldfare":
			_fieldfare(m)
		"hedgehog":
			_hedgehog(m)
		"red_admiral":
			_red_admiral(m)
		"bullfinch":
			_bullfinch(m)
		"mason_bee":
			_mason_bee(m)
		"little_owl":
			_little_owl(m)
		"bluebells":
			_bluebells(m)
		"primroses":
			_primroses(m)
		"hazel_catkins":
			_hazel_catkins(m)
		"dormouse":
			_dormouse(m)
		"nightingale":
			_nightingale(m)
		"stag_beetle":
			_stag_beetle(m)
		"badger":
			_badger(m)
		"treecreeper":
			_treecreeper(m)
		"otter":
			_otter(root, m)
		"water_vole":
			_water_vole(root, m)
		"snakes_head":
			_snakes_head(m)
		"marsh_marigold":
			_marsh_marigold(root, m)
		"demoiselle":
			_demoiselle(root, m)
		"snipe":
			_snipe(m)
		"barn_owl":
			_barn_owl(m)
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


## Broad insect wing from "at" along "way", with "chord" pointing to its front edge. "shape"
## takes the share along and the side and gives a half width.
static func _wing(m: FindMesh, at: Vector3, way: Vector3, chord: Vector3, long: float, shape: Callable, shade: Callable, detail := Vector2i(50, 80)) -> void:
	var over := way.cross(chord).normalized()
	if over.y < 0.0:
		over = -over
	m.surface(detail.x, detail.y, func(along: float, around: float) -> Vector3:
			var across := cos(TAU * around)
			return at + way * long * along + chord * across * shape.call(along, signf(across)) + over * (sin(TAU * around) * 0.003 * (1.2 - along) + 0.012 * sin(PI * along)),
		func(along: float, around: float) -> Color: return shade.call(along, cos(TAU * around)))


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


static func _fieldfare(m: FindMesh) -> void:
	_grass_floor(m, Vector2(0.48, 0.4))
	_tufts(m, 16, 0.34, 0.17, 0.0)
	MOSSY._fallen_leaves(m, 7, 0.36, 0.05)
	_one_fruit(m, "apple", Vector3(0.3, 0.27, 0.13), 0.1, 3, 18)
	_one_fruit(m, "apple", Vector3(-0.29, 0.22, -0.14), 0.085, 1, 16)
	# The bite that it is guarding.
	m.lump(Vector3(0.255, 0.115, 0.215), Vector3(0.045, 0.042, 0.022), Color("e5d6ab"), Color("d9bd84"), 0.12, Basis(Vector3.UP, -0.5), 14)
	var gray := Color("848c98")
	var chest := Color("c39a5c")
	var turn := Basis(Vector3.UP, -0.42) * Basis(Vector3.BACK, 0.2)
	var place := ALPINE._perched(m, Vector3(-0.05, 0.31, 0.02), turn, 1.0, func(along: float, around: float) -> Color:
			var under := smoothstep(-0.05, 0.4, sin(TAU * around))
			var top := gray.lerp(Color("7c5240"), smoothstep(0.32, 0.4, along) * smoothstep(0.8, 0.74, along))
			var front := CREAM.lerp(chest, smoothstep(0.42, 0.62, along))
			# Dark arrowheads in rows down its sides.
			var row := along * 15.0
			var cell := Vector2(fposmod(row, 1.0) - 0.5, fposmod(around * 13.0 + 0.5 * fposmod(floorf(row), 2.0), 1.0) - 0.5)
			var spots := smoothstep(0.34, 0.22, absf(cell.x) + absf(cell.y) * 0.9) * smoothstep(0.22, 0.34, along) * smoothstep(0.86, 0.76, along)
			return top.darkened(ALPINE._rows(along, around, 0.06)).lerp(front.lerp(Color("4d3f3c"), 0.85 * spots), under),
		func(out: Vector3) -> Color:
			var mask := smoothstep(0.24, 0.1, absf(out.y - 0.12)) * smoothstep(0.35, 0.6, out.x)
			return gray.lerp(CREAM, smoothstep(-0.25, -0.5, out.y)).lerp(INK, 0.75 * mask),
		func(along: float, around: float) -> Color: return Color("7c5240").lerp(Color("55474a"), smoothstep(0.35, 0.6, along)).darkened(ALPINE._vanes(along, around)), Color("433b42"), 0.17, Color("d3a03c"), 0.075, 0.012, 1.05)
	for side: float in [-1.0, 1.0]:
		MOSSY._bird_leg(m, place.call(0.01, -0.1, side * 0.05), Vector3(-0.02, 0.055, 0.06) + turn.z * side * 0.055, turn, Color("5a4540"), 0.013)


static func _hedgehog(m: FindMesh) -> void:
	_grass_floor(m, Vector2(0.5, 0.42))
	MOSSY._fallen_leaves(m, 16, 0.42, 0.05)
	var fur := Color("a88a68")
	var quill := Color("6b5647")
	var turn := Basis(Vector3.UP, -0.55)
	var at := Vector3(-0.05, 0.05, 0.0)
	var place := func(x: float, y: float, z: float) -> Vector3: return at + turn * Vector3(x, y, z)
	var spine := [Vector3(-0.27, 0.09, 0), Vector3(-0.2, 0.15, 0), Vector3(-0.05, 0.19, 0), Vector3(0.1, 0.17, 0), Vector3(0.2, 0.13, 0), Vector3(0.29, 0.095, 0), Vector3(0.36, 0.085, 0)]
	var thick := [0.04, 0.125, 0.17, 0.185, 0.182, 0.165, 0.135, 0.1, 0.066, 0.04, 0.024]
	m.skin(spine.map(func(p: Vector3) -> Vector3: return place.call(p.x, p.y, p.z)), thick, func(along: float, around: float) -> Color:
		var back := smoothstep(-0.45, -0.1, cos(TAU * (around - 0.75)))
		return fur.lerp(quill, back * smoothstep(0.72, 0.62, along)).lerp(Color("5d4a40"), 0.5 * smoothstep(0.8, 0.93, along)).darkened(0.06 * sin(along * 90.0 + 8.0 * sin(around * 40.0))), 0.95, turn * Vector3.UP, 40, 70)
	# Banded quills, all leaning back, with a fringe over its brow.
	for i in 760:
		var share := 0.03 + 0.64 * fposmod(i * 0.7549, 1.0)
		var angle := lerpf(-1.75, 1.75, fposmod(i * 0.5698, 1.0))
		var middle: Vector3 = FindMesh._bend(spine, share)
		var k := share * (thick.size() - 1)
		var girth: float = lerpf(thick[int(k)], thick[int(k) + 1], k - int(k))
		var out := Vector3(0.0, cos(angle), sin(angle))
		var foot := middle + out * girth * 0.96
		var way := (turn * (out * 1.0 + Vector3(-0.75 + 0.5 * smoothstep(0.5, 0.68, share), 0.12 * sin(i * 3.0), 0.12 * cos(i * 5.0)))).normalized()
		var from: Vector3 = place.call(foot.x, foot.y, foot.z)
		m.spine(from, way, 0.0052, 0.045, quill)
		m.spine(from + way * 0.038, way, 0.0037, 0.022, Color("d2bd97"))
	m.lump(place.call(0.385, 0.086, 0), Vector3(0.02, 0.018, 0.021), INK, INK, 0.0, turn, 12)
	for side: float in [-1.0, 1.0]:
		m.lump(place.call(0.268, 0.137, side * 0.054), Vector3(0.0165, 0.0165, 0.011), INK, INK, 0.0, turn, 11)
		m.skin([place.call(0.185, 0.2, side * 0.085), place.call(0.18, 0.232, side * 0.108), place.call(0.183, 0.248, side * 0.112)], [0.026, 0.032, 0.015], func(_along: float, around: float) -> Color: return Color("7d6251").lerp(Color("b58d7c"), 0.6 * smoothstep(0.2, 0.8, sin(TAU * around))), 0.45, turn * Vector3(-1, 0, 0), 14, 14)
		for pair in 2:
			var x := 0.16 - 0.29 * pair
			m.limb([place.call(x, 0.09, side * 0.1), place.call(x + 0.015, 0.04, side * 0.13), place.call(x + 0.06, 0.012, side * 0.135)], [0.045, 0.033, 0.024], fur.darkened(0.15), Color("7d6251"), 0.9, Vector3.UP, 13, 16)
			for claw in 4:
				m.limb([place.call(x + 0.065, 0.014, side * (0.118 + 0.011 * claw)), place.call(x + 0.09, 0.006, side * (0.115 + 0.013 * claw))], [0.0065, 0.003], Color("7d6251"), INK, 1.0, Vector3.UP, 6)


static func _red_admiral(m: FindMesh) -> void:
	_grass_floor(m, Vector2(0.42, 0.34))
	_tufts(m, 16, 0.32, 0.18, -0.02)
	MOSSY._fallen_leaves(m, 6, 0.34, 0.05)
	# A pear on its side, soft and brown where it fell.
	var pear := [Vector3(-0.22, 0.15, 0.03), Vector3(-0.11, 0.155, 0.03), Vector3(0.01, 0.16, 0.02), Vector3(0.12, 0.185, 0.0), Vector3(0.19, 0.205, -0.01)]
	m.skin(pear, [0.05, 0.12, 0.147, 0.152, 0.14, 0.108, 0.077, 0.058, 0.034], func(along: float, around: float) -> Color:
		var soft := smoothstep(0.42, 0.24, Vector2((along - 0.42) * 1.6, sin(TAU * (around - 0.62)) * 0.4).length() + 0.04 * sin(around * 30.0 + along * 20.0)) * smoothstep(0.3, 0.8, -sin(TAU * around))
		return Color("b8a552").lerp(Color("c4884a"), 0.35 * smoothstep(-0.2, 0.8, cos(TAU * around))).lerp(Color("8a6240"), 0.9 * soft), 1.0, Vector3.UP, 44, 60)
	m.limb([Vector3(0.19, 0.205, -0.01), Vector3(0.26, 0.24, -0.02), Vector3(0.3, 0.255, -0.045)], [0.013, 0.01, 0.012], Color("7a5c3e"), Color("6a4c34"), 1.0, Vector3.BACK, 8, 10)
	var at := Vector3(-0.05, 0.341, 0.035)
	var ahead := Vector3(-0.2, 0.42, -0.88).normalized()
	var side := Vector3(1.0, 0.04, -0.21).normalized()
	side = (side - ahead * side.dot(ahead)).normalized()
	var over := side.cross(ahead).normalized()
	var dark := Color("4a3c3e")
	var red := Color("c4492f")
	var white := Color("ece4d4")
	for hand: float in [-1.0, 1.0]:
		var fore := (side * hand + ahead * 0.52 + over * 0.2).normalized()
		_wing(m, at + ahead * 0.03, fore, (over.cross(fore)).normalized() * hand, 0.27, func(along: float, front: float) -> float:
				return (0.074 if front > 0.0 else 0.09) * pow(sin(PI * clampf(0.05 + 0.88 * pow(along, 0.85), 0.0, 1.0)), 0.6) * (1.0 + 0.04 * sin(along * 40.0) * smoothstep(0.7, 0.9, along)),
			func(along: float, across: float) -> Color:
				# A red band slants across it, with white patches toward the tip.
				var band := smoothstep(0.095, 0.075, absf(along - 0.5 + 0.13 * across))
				var color := dark.lerp(Color("6e5648"), 0.5 * smoothstep(0.35, 0.0, along)).lerp(red, band)
				for spot: Array in [[0.7, 0.55, 0.06], [0.81, 0.05, 0.032], [0.84, 0.32, 0.028], [0.87, -0.2, 0.026]]:
					color = color.lerp(white, smoothstep(spot[2], spot[2] * 0.7, Vector2(along - spot[0], (across - spot[1]) * 0.2).length()))
				return color, Vector2i(64, 90))
		var hind := (side * hand - ahead * 0.62 + over * 0.2).normalized()
		_wing(m, at - ahead * 0.015, hind, (over.cross(hind)).normalized() * hand, 0.205, func(along: float, _front: float) -> float:
				return 0.098 * pow(sin(PI * clampf(0.06 + 0.86 * pow(along, 0.75), 0.0, 1.0)), 0.6) * (1.0 + 0.05 * sin(along * 52.0) * smoothstep(0.7, 0.9, along)),
			func(along: float, across: float) -> Color:
				# The band goes on along the edge, with a row of dark dots in it.
				var edge := smoothstep(0.76, 0.8, along + 0.1 * across * across) * smoothstep(0.985, 0.95, along + 0.1 * across * across)
				var dots := smoothstep(0.55, 0.8, cos(across * 11.0)) * smoothstep(0.06, 0.03, absf(along + 0.1 * across * across - 0.87))
				return dark.lerp(Color("705a4b"), 0.55 * smoothstep(0.6, 0.0, along)).lerp(red.lerp(dark, dots), edge), Vector2i(56, 90))
		m.lump(at + ahead * 0.082 + side * hand * 0.0145, Vector3.ONE * 0.0095, INK, INK, 0.0, Basis.IDENTITY, 8)
		m.skin([at + ahead * 0.085 + side * hand * 0.006, at + ahead * 0.15 + side * hand * 0.045 + over * 0.03, at + ahead * 0.185 + side * hand * 0.06 + over * 0.035], [0.0032, 0.0028, 0.0085], func(along: float, _around: float) -> Color: return dark.lerp(white, smoothstep(0.88, 0.95, along)), 1.0, Vector3.UP, 6, 18)
		for leg in 2:
			m.limb([at + ahead * (0.03 - 0.03 * leg) - over * 0.012, at + ahead * (0.03 - 0.04 * leg) + side * hand * 0.03 - over * 0.022, at + side * hand * 0.03 + ahead * (0.02 - 0.05 * leg) - over * 0.055], [0.0042, 0.0036, 0.0026], dark, dark, 1.0, Vector3.UP, 6, 8)
	m.skin([at + ahead * 0.085, at + ahead * 0.02, at - ahead * 0.06, at - ahead * 0.11], [0.017, 0.025, 0.024, 0.021, 0.017, 0.008], func(along: float, around: float) -> Color: return dark.lerp(Color("8d7259"), 0.5 * smoothstep(0.2, 0.8, sin(along * 34.0 + around * 40.0))), 1.0, over, 16, 34)
	m.limb([at + ahead * 0.09 - over * 0.008, at + ahead * 0.11 - over * 0.03, at + ahead * 0.095 - over * 0.062], [0.0035, 0.003, 0.0022], dark, dark, 1.0, Vector3.UP, 6, 12)


## A flowering twig that a small bird can hold.
static func _budded_twig(m: FindMesh, points: Array, color: Color, buds: Color, count: int, thick := 0.02) -> void:
	m.limb(points, [thick, thick * 0.8, thick * 0.35], color, color.lightened(0.08), 1.0, Vector3.BACK, 10, 34)
	for i in count:
		var share := 0.2 + 0.78 * i / (count - 1.0)
		var at := FindMesh._bend(points, share)
		var ahead := (FindMesh._bend(points, minf(share + 0.03, 1.0)) - FindMesh._bend(points, share - 0.03)).normalized()
		var out := ahead.cross(Vector3.BACK).normalized().rotated(ahead, i * 2.4)
		var way := (out + ahead * 0.8).normalized()
		m.limb([at, at + way * 0.02], [thick * 0.42, thick * 0.4], color, color, 1.0, Vector3.BACK, 7, 4)
		m.limb([at + way * 0.016, at + way * 0.034, at + way * 0.056], [0.009, 0.0135, 0.004], buds.darkened(0.25), buds, 1.0, Vector3.BACK, 9, 10)


static func _bullfinch(m: FindMesh) -> void:
	_grass_floor(m, Vector2(0.48, 0.38))
	_tufts(m, 14, 0.32, 0.17)
	var twig := [Vector3(-0.31, 0.0, -0.05), Vector3(-0.32, 0.16, -0.03), Vector3(-0.2, 0.3, 0.0), Vector3(0.02, 0.35, 0.0), Vector3(0.24, 0.41, -0.01), Vector3(0.38, 0.55, -0.02)]
	_budded_twig(m, twig, FRUIT_BARK, Color("c98a92"), 11, 0.027)
	_budded_twig(m, [Vector3(0.14, 0.38, 0.0), Vector3(0.24, 0.52, 0.05), Vector3(0.22, 0.68, 0.07)], FRUIT_BARK, Color("c98a92"), 7, 0.014)
	var rose := Color("c4685a")
	var slate := Color("858b97")
	var black := Color("403a44")
	var turn := Basis(Vector3.UP, -0.5) * Basis(Vector3.BACK, 0.42)
	var place := ALPINE._perched(m, Vector3(-0.08, 0.53, 0.03), turn, 1.0, func(along: float, around: float) -> Color:
			var under := smoothstep(-0.35, 0.05, sin(TAU * around))
			var rump := smoothstep(0.3, 0.22, along)
			return slate.lerp(CREAM, rump).lerp(rose.lerp(CREAM, smoothstep(0.32, 0.2, along)), under).darkened(ALPINE._rows(along, around, 0.05)),
		func(out: Vector3) -> Color:
			var cap := smoothstep(0.16, 0.28, out.y + 0.42 * maxf(out.x, 0.0) - 0.05)
			return rose.lerp(black, maxf(cap, smoothstep(0.72, 0.84, out.x))),
		func(along: float, around: float) -> Color:
			var bar := smoothstep(0.4, 0.43, along) * smoothstep(0.55, 0.52, along)
			return slate.lerp(black, smoothstep(0.32, 0.4, along)).lerp(CREAM, bar).darkened(ALPINE._vanes(along, around) * (1.0 - bar)), black, 0.09, black, 0.0, 0.0, 1.22)
	# A short, swollen bill.
	m.skin([place.call(0.262, 0.2, 0), place.call(0.304, 0.194, 0), place.call(0.342, 0.172, 0)], [0.04, 0.037, 0.026, 0.006], func(along: float, around: float) -> Color: return Color("6b6468").lerp(Color("8a8180"), smoothstep(0.2, -0.8, sin(TAU * around))).darkened(0.55 * smoothstep(0.1, 0.03, absf(sin(TAU * around) - 0.25))), 0.95, turn * Vector3.UP, 18, 16)
	for side: float in [-1.0, 1.0]:
		var hold := FindMesh._bend(twig, 0.545 + 0.035 * side) + Vector3(0, 0.024, 0.0)
		m.limb([place.call(0.02, -0.12, side * 0.045), hold + Vector3(0, 0.022, 0.01), hold], [0.02, 0.011, 0.01], Color("6a4c46"), Color("5a4340"), 1.0, Vector3.BACK, 9, 10)
		for toe in 3:
			m.limb([hold, hold + Vector3(0.014 * (toe - 1), 0.0, 0.027), hold + Vector3(0.018 * (toe - 1), -0.027, 0.028)], [0.0095, 0.0085, 0.004], Color("5a4340"), INK, 1.0, Vector3.RIGHT, 7, 8)


## Hollow reeds tied in a bundle, some of them walled up already.
static func _mason_bee(m: FindMesh) -> void:
	_grass_floor(m, Vector2(0.44, 0.34))
	_tufts(m, 14, 0.33, 0.2, 0.0)
	var reed := Color("c2a26a")
	var at := Vector3(-0.03, 0.05, -0.02)
	var tube := 0.052
	for row in 4:
		var count: int = [5, 6, 5, 4][row]
		for k in count:
			var i := row * 6 + k
			var foot := at + Vector3((k - (count - 1) / 2.0) * tube * 2.02, tube + row * tube * 1.74, 0.0)
			var front := 0.17 + 0.022 * sin(i * 2.7)
			var hue := reed.darkened(0.09 * (i % 3)).lerp(Color("a3a066"), 0.25 * float(i % 4 == 1))
			var is_shut := i in [2, 7, 9, 14, 19]
			m.turned(foot + Vector3(0, 0, -0.17), _facing(Vector3.BACK), [Vector2(0.0, 0.0), Vector2(tube * 0.97, 0.0), Vector2(tube, 0.05), Vector2(tube * 0.97, 0.17 + front - 0.01), Vector2(tube * 0.92, 0.17 + front), Vector2(tube * 0.7, 0.17 + front - 0.002), Vector2(tube * 0.66, 0.17 + front - 0.012), Vector2(tube * 0.62, 0.17 + front - (0.016 if is_shut else 0.1)), Vector2(0.0, 0.17 + front - (0.006 if is_shut else 0.1))],
				[hue, hue, hue, hue, hue.lightened(0.15), hue.lightened(0.18), Color("8b6f52") if is_shut else Color("6d5134"), Color("8b6f52") if is_shut else Color("4a3428"), Color("9a7d5e") if is_shut else Color("3f2d26")], func(_along: float, around: float) -> Vector2: return Vector2(1.0 + 0.025 * sin(TAU * around * 3.0 + i), 0.0), 22)
	# Two turns of cord.
	for z: float in [-0.06, 0.08]:
		var ring := []
		for k in 25:
			var way := Vector2.from_angle(TAU * k / 24.0)
			var reach := INF
			for q in 48:
				var out := Vector2.from_angle(TAU * q / 48.0)
				if out.dot(way) > 0.2:
					var side := -INF
					for row in 4:
						for end: float in [-1.0, 1.0]:
							side = maxf(side, out.dot(Vector2(end * ([5, 6, 5, 4][row] - 1) * tube * 1.01, tube * (1.0 + 1.74 * row) - 0.19)) + tube)
					reach = minf(reach, side / out.dot(way))
			ring.append(at + Vector3(way.x * (reach + 0.006), 0.19 + way.y * (reach + 0.006), z + 0.004 * sin(k * 2.0)))
		m.limb(ring, [0.012, 0.012], Color("a98a62"), Color("b99a70"), 1.0, Vector3.BACK, 8, 96)
	# She has just landed, with a ball of mud in her jaws.
	var ginger := Color("bf7436")
	var dark := Color("453a3a")
	var bee := at + Vector3(0.075, 0.33, 0.235)
	var turn := Basis(Vector3.UP, 0.45) * Basis(Vector3.BACK, 0.3)
	var place := func(x: float, y: float, z: float) -> Vector3: return bee + turn * Vector3(x, y, z)
	m.skin([place.call(-0.125, -0.022, 0), place.call(-0.075, 0.0, 0), place.call(-0.015, 0.008, 0)], [0.012, 0.038, 0.05, 0.052, 0.046, 0.032], func(along: float, around: float) -> Color: return dark.lerp(ginger, 0.35 + 0.6 * smoothstep(0.1, 0.7, sin(along * 34.0 + 0.4 * sin(around * 50.0)))), 0.92, turn * Vector3.UP, 30, 50)
	m.orb(place.call(0.03, 0.012, 0), Vector3(0.048, 0.047, 0.047), func(out: Vector3) -> Color: return ginger.darkened(0.12).lerp(ginger.lightened(0.1), smoothstep(-0.2, 0.8, out.y)), turn, 20)
	m.orb(place.call(0.083, -0.004, 0), Vector3(0.03, 0.038, 0.041), func(out: Vector3) -> Color: return dark.lerp(ginger, smoothstep(0.35, 0.7, out.y)), turn, 16)
	for i in 230:
		var share := fposmod(i * 0.7549, 1.0)
		var ring := Vector3(0, sin(i * 3.58), cos(i * 3.58))
		var x := lerpf(-0.11, 0.065, share)
		var girth := 0.05 * sqrt(maxf(1.0 - pow(absf(x + 0.055) / 0.075, 3.0), 0.05)) if x < -0.005 else 0.046 * sqrt(maxf(1.0 - pow((x - 0.03) / 0.05, 2.0), 0.05))
		m.spine(place.call(x, 0.004 + ring.y * girth * 0.95, ring.z * girth * 0.95), (turn * (ring + Vector3(-0.9, 0, 0))).normalized(), 0.0028, 0.0165, ginger.lightened(0.12 * (i % 3)) if ring.y > -0.3 else Color("d08d44"))
	m.lump(place.call(0.122, -0.026, 0.0), Vector3(0.019, 0.017, 0.018), Color("7a5f45"), Color("8f7355"), 0.12, turn, 12)
	for side: float in [-1.0, 1.0]:
		m.lump(place.call(0.088, 0.004, side * 0.034), Vector3(0.0135, 0.021, 0.0105), INK, INK, 0.0, turn, 9)
		m.limb([place.call(0.106, 0.018, side * 0.013), place.call(0.132, 0.03, side * 0.03), place.call(0.152, 0.004, side * 0.042)], [0.005, 0.0042, 0.0042], dark, dark, 1.0, Vector3.BACK, 6, 12)
		for leg in 3:
			m.limb([place.call(0.045 - 0.03 * leg, -0.026, side * 0.03), place.call(0.055 - 0.045 * leg, -0.035, side * 0.075), place.call(0.05 - 0.055 * leg, -0.078, side * 0.08)], [0.0075, 0.006, 0.003], dark, dark, 1.0, Vector3.UP, 7, 12)
		m.skin([place.call(0.03, 0.05, side * 0.022), place.call(-0.045, 0.068, side * 0.048), place.call(-0.14, 0.05, side * 0.056)], [0.008, 0.024, 0.029, 0.027, 0.012], func(along: float, around: float) -> Color: return Color("c3b8a4").darkened(0.25 * smoothstep(0.75, 0.97, sin(around * TAU * 5.0 + along * 5.0))), 0.1, turn * Vector3(0, 0.9, side * 0.35), 18, 22)


## The front of an owl on its perch. "look" colors a direction of the head, and "chest" a share
## up its front and across it.
static func _owl_body(m: FindMesh, floor: Vector3, size: float, tall: float, coat: Callable, head: Callable, head_size: Vector3) -> void:
	m.skin([floor + Vector3(0, 0.09, -0.03) * size, floor + Vector3(0, 0.18 * tall, -0.005) * size, floor + Vector3(0, 0.32 * tall, 0.0) * size, floor + Vector3(0, 0.44 * tall, 0.0) * size], [0.06, 0.11, 0.142, 0.156, 0.158, 0.15, 0.132].map(func(t: float) -> float: return t * size), coat, 0.92, Vector3.BACK, 72, 56)
	m.orb(floor + Vector3(0, 0.47 * tall, 0.01) * size, head_size * size, head, Basis.IDENTITY, 32)


static func _little_owl(m: FindMesh) -> void:
	_grass_floor(m, Vector2(0.48, 0.38))
	_tufts(m, 14, 0.29, 0.16)
	var perch := [Vector3(-0.28, 0.0, -0.05), Vector3(-0.26, 0.14, -0.04), Vector3(-0.08, 0.215, 0.0), Vector3(0.14, 0.23, 0.01), Vector3(0.36, 0.32, -0.02)]
	m.skin(perch, [0.1, 0.085, 0.072, 0.066, 0.056, 0.04], func(along: float, around: float) -> Color: return FRUIT_BARK.darkened(0.18 * smoothstep(0.2, 0.9, sin(around * TAU * 6.0 + 3.0 * sin(along * 17.0)))).lerp(LICHEN, 0.7 * smoothstep(0.35, 0.8, sin(along * 31.0 + 4.0 * sin(around * TAU)) * cos(TAU * (around - 0.75)))), 1.0, Vector3.BACK, 28, 50)
	var brown := Color("7d614c")
	var white := Color("e6dcc8")
	var floor := Vector3(0.02, 0.27, 0.0)
	_owl_body(m, floor, 1.0, 0.86, func(along: float, around: float) -> Color:
			var front := cos(TAU * (around - 0.75))
			var streaks := smoothstep(0.1, 0.5, cos(around * TAU * 12.0) + 0.35 * sin(along * 27.0 + 5.0 * floorf(around * 12.0)) - 0.05)
			# A plain pale bib under a brown collar.
			var bib := smoothstep(0.84, 0.88, along)
			return white.lerp(brown, maxf(streaks * 0.85 * (1.0 - bib) * smoothstep(0.12, 0.25, along), smoothstep(0.35, 0.0, front))),
		func(out: Vector3) -> Color:
			var flecks := smoothstep(0.35, 0.75, sin(atan2(out.x, out.z) * 15.0) * sin(out.y * 22.0 + 1.0)) * smoothstep(0.25, 0.4, out.y)
			return brown.lerp(white, 0.85 * flecks), Vector3(0.172, 0.112, 0.14))
	var middle := floor + Vector3(0, 0.404, 0.0)
	for side: float in [-1.0, 1.0]:
		var look := Basis(Vector3.UP, side * 0.27)
		var eye := middle + Vector3(side * 0.061, 0.003, 0.127)
		# White brows that slant down to the bill give it a stern look.
		m.orb(eye - look.z * 0.017, Vector3(0.068, 0.066, 0.026), func(out: Vector3) -> Color:
				var brow := smoothstep(0.12, 0.42, out.y - 0.32 * out.x * side)
				var inner := smoothstep(-0.35, -0.75, out.x * side)
				return Color("b79d80").lerp(white, maxf(brow, inner)).lerp(brown, 0.45 * smoothstep(0.2, 0.9, sin(atan2(out.y, out.x) * 14.0)) * (1.0 - brow) * smoothstep(0.4, 0.8, Vector2(out.x, out.y).length())), look, 24)
		m.lump(eye + look.z * 0.006, Vector3(0.036, 0.035, 0.017), Color("dfb53a"), Color("dfb53a"), 0.0, look, 14)
		m.lump(eye + look * Vector3(0, -0.001, 0.017), Vector3(0.0195, 0.0195, 0.009), INK, INK, 0.0, look, 12)
		m.lump(eye + look * Vector3(-0.008, 0.01, 0.024), Vector3.ONE * 0.0042, CREAM, CREAM, 0.0, Basis.IDENTITY, 6)
		m.skin([floor + Vector3(side * 0.125, 0.33, -0.01), floor + Vector3(side * 0.155, 0.22, -0.03), floor + Vector3(side * 0.1, 0.06, -0.1)], [0.04, 0.08, 0.082, 0.052, 0.012], func(along: float, around: float) -> Color: return brown.darkened(0.08).lerp(white, 0.85 * smoothstep(0.35, 0.75, sin(along * 30.0) * sin(around * TAU * 5.0 + 1.5 * floorf(along * 4.8)))), 0.42, Vector3(side, 0, 0), 30, 44)
		# Long, feathered legs.
		m.limb([floor + Vector3(side * 0.05, 0.12, 0.03), floor + Vector3(side * 0.056, 0.05, 0.045), floor + Vector3(side * 0.056, 0.012, 0.05)], [0.05, 0.031, 0.026], white, white.darkened(0.08), 1.0, Vector3.BACK, 14, 14)
		for toe in 3:
			var from := floor + Vector3(side * 0.056 + (toe - 1) * 0.012, 0.01, 0.055)
			m.limb([from, from + Vector3((toe - 1) * 0.015, -0.002, 0.032), from + Vector3((toe - 1) * 0.017, -0.034, 0.038)], [0.017, 0.014, 0.004], white.darkened(0.12), Color("4f4238"), 1.0, Vector3.RIGHT, 9, 12)
	m.limb([middle + Vector3(0, -0.005, 0.134), middle + Vector3(0, -0.02, 0.158), middle + Vector3(0, -0.047, 0.15)], [0.0155, 0.0145, 0.004], Color("b9a65c"), Color("9c8a4a"), 1.0, Vector3.RIGHT, 10, 12)
	m.skin([floor + Vector3(0, 0.11, -0.1), floor + Vector3(0, 0.0, -0.14), floor + Vector3(0, -0.06, -0.15)], [0.05, 0.055, 0.045], func(along: float, _around: float) -> Color: return brown.lerp(white, 0.7 * smoothstep(0.75, 0.95, sin(along * 20.0))), 0.35, Vector3.BACK, 16, 20)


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


## Asleep in a nest of honeysuckle bark, with its tail over its nose.
static func _dormouse(m: FindMesh) -> void:
	MOSSY._forest_floor(m, Vector2(0.44, 0.36), 0.7)
	for rod: Array in [[Vector3(-0.3, 0.0, -0.1), Vector3(-0.28, 0.3, -0.12), Vector3(-0.34, 0.66, -0.1)], [Vector3(0.28, 0.0, -0.12), Vector3(0.27, 0.32, -0.13), Vector3(0.34, 0.7, -0.14)], [Vector3(0.02, 0.0, -0.24), Vector3(0.0, 0.35, -0.23), Vector3(0.03, 0.74, -0.2)]]:
		m.limb(rod, [0.027, 0.021, 0.007], HAZEL_BARK, HAZEL_BARK.lightened(0.1), 1.0, Vector3.BACK, 11, 24)
		m.lump(rod[2], Vector3(0.012, 0.02, 0.012), Color("8f9a55"), Color("a9ad66"), 0.0, Basis.IDENTITY, 8)
		for k in 3:
			var at := FindMesh._bend(rod, 0.62 + 0.18 * k)
			_hazel_leaf(m, at, Vector3(sin(k * 2.4 + rod[0].x * 9.0), 0.15, 0.6 + cos(k * 2.4) * 0.3).normalized(), 0.15)
	var hub := Vector3(0.0, 0.24, 0.0)
	var size := Vector3(0.275, 0.2, 0.225)
	# A deep cup.
	m.surface(30, 48, func(along: float, around: float) -> Vector3:
			var turn := TAU * around
			var inside := along > 0.55
			var tilt := (along / 0.55 if not inside else 1.0 - (along - 0.55) / 0.45) * 1.72
			var reach := (1.0 if not inside else 0.78) + 0.03 * sin(turn * 5.0 + tilt * 4.0)
			return hub + Vector3(sin(tilt) * cos(turn) * size.x, -cos(tilt) * size.y + (0.02 * sin(turn * 3.0) if tilt > 1.4 else 0.0), sin(tilt) * sin(turn) * size.z) * reach,
		func(along: float, _around: float) -> Color: return Color("8f7450") if along < 0.55 else Color("7d6343"))
	for i in 110:
		var tilt := 0.35 + 1.4 * sqrt(fposmod(i * 0.618, 1.0))
		var out := Vector3(sin(tilt) * cos(i * 2.4), -cos(tilt), sin(tilt) * sin(i * 2.4))
		var along := out.cross(Vector3(0.25 * sin(i * 1.7), 1.0, 0.25 * cos(i * 2.3))).normalized()
		var arc := []
		for k in 5:
			arc.append(hub + (out + along * (k - 2) * 0.24).normalized() * size * (1.0 + 0.045 * sin(PI * k / 4.0)))
		m.limb(arc, [0.006, 0.0125, 0.0115, 0.004], Color("a98a5e").darkened(0.08 * (i % 4)), Color("c2a274").lightened(0.04 * (i % 3)), 0.4, out, 6, 10)
	var gold := Color("c98f48")
	var pale := Color("e6cf9f")
	var at := Vector3(0.0, 0.27, 0.0)
	var fur := func(along: float, around: float) -> Color: return gold.darkened(0.08 * smoothstep(0.0, 0.9, sin(along * 58.0 + 5.0 * sin(around * 24.0))))
	# It lies on its side with its back to the rim, and its chin on its feet.
	m.orb(at + Vector3(0.045, 0.03, -0.04), Vector3(0.185, 0.135, 0.135), func(out: Vector3) -> Color: return fur.call(out.x * 0.5 + 0.5, out.y * 0.5) as Color, Basis(Vector3.BACK, -0.12), 34)
	m.skin([at + Vector3(0.17, 0.0, -0.02), at + Vector3(0.18, -0.005, 0.06), at + Vector3(0.1, -0.01, 0.12)], [0.09, 0.098, 0.082, 0.045], fur, 1.0, Vector3.UP, 26, 30)
	var turn := Basis(Vector3.UP, -PI / 2.0 + 0.55) * Basis(Vector3.BACK, -0.28)
	var head := at + Vector3(-0.115, 0.06, 0.06)
	var place := func(x: float, y: float, z: float) -> Vector3: return head + turn * Vector3(x, y, z)
	m.orb(head, Vector3(0.115, 0.1, 0.104), func(out: Vector3) -> Color: return gold.lightened(0.05).lerp(pale, smoothstep(0.02, -0.35, out.y)), turn, 28)
	m.skin([place.call(0.05, -0.02, 0), place.call(0.11, -0.036, 0), place.call(0.139, -0.043, 0)], [0.076, 0.052, 0.026], func(_along: float, around: float) -> Color: return gold.lightened(0.05).lerp(pale, smoothstep(-0.35, 0.2, sin(TAU * around))), 0.92, turn * Vector3.UP, 20, 16)
	m.lump(place.call(0.158, -0.038, 0), Vector3(0.011, 0.0095, 0.012), Color("b5756c"), Color("b5756c"), 0.0, turn, 9)
	for side: float in [-1.0, 1.0]:
		# Closed eyes are two soft dark lines.
		m.limb([place.call(0.052, 0.022, side * 0.0905), place.call(0.06, 0.0135, side * 0.0875), place.call(0.072, 0.01, side * 0.083), place.call(0.084, 0.012, side * 0.0775), place.call(0.093, 0.019, side * 0.072)], [0.0025, 0.0048, 0.0025], Color("4a3428"), Color("4a3428"), 1.0, turn * Vector3.UP, 9, 14)
		m.skin([place.call(-0.02, 0.075, side * 0.07), place.call(-0.032, 0.112, side * 0.096), place.call(-0.032, 0.133, side * 0.104)], [0.03, 0.042, 0.018], func(_along: float, around: float) -> Color: return gold.lerp(Color("cf9a86"), 0.7 * smoothstep(0.2, 0.7, sin(TAU * around))), 0.4, turn * Vector3.LEFT, 16, 16)
		for k in 4:
			m.limb([place.call(0.125, -0.04, side * 0.026), place.call(0.12, -0.034 + 0.013 * k, side * 0.075), place.call(0.105, -0.045 + 0.022 * k, side * 0.125)], [0.0022, 0.0018, 0.0009], INK, INK, 1.0, Vector3.UP, 4, 8)
	# A thick, furry tail comes round in front, up to its chin.
	m.skin([at + Vector3(0.21, 0.02, -0.03), at + Vector3(0.235, 0.0, 0.07), at + Vector3(0.165, -0.015, 0.155), at + Vector3(0.05, -0.025, 0.18), at + Vector3(-0.045, -0.02, 0.17)], [0.034, 0.04, 0.044, 0.047, 0.041, 0.016], func(along: float, around: float) -> Color: return gold.lightened(0.09).darkened(0.16 * smoothstep(0.2, 0.9, sin(along * 60.0 + 4.0 * sin(around * 25.0)))), 1.0, Vector3.UP, 22, 54)


## A round, toothed leaf with a sudden point. "way" is where it points.
static func _hazel_leaf(m: FindMesh, at: Vector3, way: Vector3, size: float, color := LEAF) -> void:
	var side := way.cross(Vector3.UP).normalized()
	var face := side.cross(way).normalized()
	m.limb([at, at + way * size * 0.2], [size * 0.025, size * 0.02], color.darkened(0.2), color, 1.0, Vector3.BACK, 5, 4)
	m.petal(at + way * size * 0.18, way, face, size, size * 0.86, [0.35, 0.72, 0.93, 0.92, 1.0, 0.95, 0.99, 0.86, 0.84, 0.6, 0.3, 0.06], color, 0.45, {"cup": 0.16, "vein": color.lightened(0.14), "sway": 0.03, "flop": 0.0, "healthy": 0.0})


static func _nightingale(m: FindMesh) -> void:
	MOSSY._forest_floor(m, Vector2(0.48, 0.38), 0.7)
	var twig := [Vector3(-0.3, 0.0, -0.04), Vector3(-0.3, 0.18, -0.03), Vector3(-0.16, 0.31, 0.0), Vector3(0.05, 0.35, 0.0), Vector3(0.28, 0.43, -0.01), Vector3(0.4, 0.58, -0.02)]
	m.limb(twig, [0.033, 0.03, 0.026, 0.021, 0.009], HAZEL_BARK, HAZEL_BARK.lightened(0.1), 1.0, Vector3.BACK, 14, 44)
	for i in 6:
		var share: float = [0.25, 0.36, 0.72, 0.82, 0.93, 1.0][i]
		_hazel_leaf(m, FindMesh._bend(twig, share), [Vector3(-0.7, 0.3, 0.5), Vector3(-0.35, 0.8, -0.2), Vector3(0.45, -0.25, 0.7), Vector3(-0.15, 0.85, 0.25), Vector3(0.8, 0.0, 0.45), Vector3(0.45, 0.75, 0.1)][i].normalized(), 0.16 - 0.012 * (i % 3), LEAF.lerp(DARK_LEAF, 0.3 * (i % 3)))
	var brown := Color("946a48")
	var rust := Color("a5633a")
	var turn := Basis(Vector3.UP, -0.5) * Basis(Vector3.BACK, 0.5)
	var place := ALPINE._perched(m, Vector3(-0.06, 0.52, 0.03), turn, 0.92, func(along: float, around: float) -> Color:
			return rust.lerp(brown, smoothstep(0.1, 0.4, along)).lerp(Color("cdb999"), smoothstep(-0.05, 0.4, sin(TAU * around))).darkened(ALPINE._rows(along, around, 0.06)),
		func(out: Vector3) -> Color:
			var throat := smoothstep(-0.1, -0.35, out.y)
			var ring := smoothstep(0.36, 0.27, Vector2(out.x - 0.36, out.y - 0.2).length()) * smoothstep(0.5, 0.7, absf(out.z))
			return brown.lerp(Color("ddceb0"), maxf(throat, 0.7 * ring)),
		func(along: float, around: float) -> Color: return brown.darkened(0.06 + ALPINE._vanes(along, around)), rust, 0.2, Color("7a6250"), 0.0, 0.0, 0.94)
	# Its bill is wide open in the middle of a phrase.
	m.lump(place.call(0.282, 0.2, 0), Vector3(0.02, 0.018, 0.017), Color("c9785a"), Color("c9785a"), 0.0, turn, 10)
	m.limb([place.call(0.262, 0.21, 0), place.call(0.31, 0.218, 0), place.call(0.355, 0.216, 0)], [0.022, 0.014, 0.004], Color("6d5647"), Color("5a4538"), 0.8, turn * Vector3.UP, 10, 12)
	m.limb([place.call(0.262, 0.184, 0), place.call(0.305, 0.17, 0), place.call(0.335, 0.162, 0)], [0.018, 0.012, 0.004], Color("a48468"), Color("7a6250"), 0.8, turn * Vector3.UP, 10, 12)
	for side: float in [-1.0, 1.0]:
		var hold := FindMesh._bend(twig, 0.545 + 0.035 * side) + Vector3(0, 0.024, 0.0)
		m.limb([place.call(0.02, -0.12, side * 0.045), hold + Vector3(-0.01, 0.045, 0.012), hold], [0.02, 0.01, 0.0095], Color("a48468"), Color("9a7a60"), 1.0, Vector3.BACK, 9, 12)
		for toe in 3:
			m.limb([hold, hold + Vector3(0.014 * (toe - 1), 0.0, 0.026), hold + Vector3(0.018 * (toe - 1), -0.026, 0.027)], [0.009, 0.008, 0.004], Color("9a7a60"), Color("7a6250"), 1.0, Vector3.RIGHT, 7, 8)


static func _stag_beetle(m: FindMesh) -> void:
	MOSSY._forest_floor(m, Vector2(0.48, 0.38), 0.7)
	MOSSY._billet(m, Vector3(-0.42, 0.1, -0.03), Vector3(0.42, 0.13, -0.05), 0.15, 0.45, Color("80695a"), 0.08)
	var shell := Color("5a3530")
	var black := Color("41363a")
	var turn := Basis(Vector3.UP, -0.62) * Basis(Vector3.BACK, 0.16)
	var at := Vector3(-0.05, 0.3, -0.02)
	var place := func(x: float, y: float, z: float) -> Vector3: return at + turn * Vector3(x, y, z)
	# Two smooth wing cases that meet in one seam.
	m.surface(40, 56, func(along: float, around: float) -> Vector3:
			var x := lerpf(0.035, -0.225, along)
			var wide := 0.098 * pow(maxf(1.0 - pow(maxf(along - 0.35, 0.0) / 0.65, 2.4), 0.0), 0.5) * lerpf(0.86, 1.0, smoothstep(0.0, 0.3, along)) * smoothstep(-0.02, 0.03, along)
			var y := sin(TAU * around)
			var seam := 0.007 * smoothstep(0.14, 0.02, absf(cos(TAU * around))) * (1.0 if y > 0.0 else 0.0)
			return place.call(x, y * wide * (0.62 if y > 0.0 else 0.4) - seam, -cos(TAU * around) * wide),
		func(_along: float, around: float) -> Color:
			var y := sin(TAU * around)
			return black.lerp(shell.lightened(0.06 * smoothstep(0.4, 0.95, y)), smoothstep(-0.1, 0.15, y)).darkened(0.4 * smoothstep(0.07, 0.025, absf(cos(TAU * around))) * smoothstep(0.0, 0.3, y)))
	m.orb(place.call(0.068, 0.0, 0), Vector3(0.05, 0.052, 0.1), func(out: Vector3) -> Color: return black.lightened(0.1 * smoothstep(0.4, 0.9, out.y)), turn, 22)
	m.orb(place.call(0.128, 0.0, 0), Vector3(0.05, 0.043, 0.088), func(out: Vector3) -> Color: return black.lightened(0.1 * smoothstep(0.4, 0.9, out.y)), turn, 22)
	for side: float in [-1.0, 1.0]:
		m.lump(place.call(0.137, 0.006, side * 0.077), Vector3(0.014, 0.013, 0.014), INK, INK, 0.0, turn, 9)
		# Antlers with a prong in the middle and a fork at the tip.
		var horn := [place.call(0.155, 0.0, side * 0.045), place.call(0.215, 0.02, side * 0.095), place.call(0.29, 0.035, side * 0.1), place.call(0.35, 0.042, side * 0.055)]
		m.limb(horn, [0.026, 0.021, 0.019, 0.016, 0.006], Color("6d3a32"), Color("7f4437"), 0.75, turn * Vector3.UP, 14, 34)
		m.limb([horn[2], place.call(0.3, 0.038, side * 0.062), place.call(0.304, 0.038, side * 0.042)], [0.016, 0.011, 0.004], Color("6d3a32"), Color("7f4437"), 0.8, turn * Vector3.UP, 10, 12)
		m.limb([place.call(0.325, 0.04, side * 0.083), place.call(0.355, 0.043, side * 0.098), place.call(0.374, 0.044, side * 0.095)], [0.013, 0.01, 0.004], Color("6d3a32"), Color("7f4437"), 0.8, turn * Vector3.UP, 10, 12)
		# Elbowed feelers with a small comb.
		m.limb([place.call(0.15, 0.008, side * 0.07), place.call(0.165, 0.02, side * 0.13), place.call(0.205, 0.015, side * 0.155)], [0.006, 0.005, 0.0045], black, black, 1.0, Vector3.UP, 7, 14)
		for k in 3:
			m.limb([place.call(0.185 + 0.01 * k, 0.016, side * (0.146 + 0.004 * k)), place.call(0.195 + 0.012 * k, 0.012, side * (0.17 + 0.002 * k))], [0.004, 0.005], black, shell, 1.0, Vector3.UP, 6, 6)
		for leg in 3:
			var hip: Vector3 = place.call(0.07 - 0.065 * leg, -0.024, side * 0.07)
			var knee: Vector3 = place.call(0.115 - 0.1 * leg, 0.006, side * 0.128)
			# The feet stand on the curve of the log.
			var foot := Vector3(knee.x + (0.04 - 0.045 * leg) * turn.x.x, 0.0, knee.z + side * 0.028 * turn.z.z + (0.04 - 0.045 * leg) * turn.x.z)
			foot.z = lerpf(foot.z, -0.04, 0.12)
			foot.z = clampf(foot.z, -0.15, 0.07)
			var off := (foot.z + 0.04) / 0.152
			foot.y = 0.118 + 0.152 * sqrt(maxf(1.0 - off * off, 0.05))
			m.limb([hip, knee, foot], [0.015, 0.0125, 0.0075], black, shell, 1.0, Vector3.UP, 10, 18)
			m.limb([foot, foot + (turn * Vector3(0.022 - 0.022 * leg, -0.002, side * 0.022))], [0.006, 0.003], black, black, 1.0, Vector3.UP, 6, 6)


static func _badger(m: FindMesh) -> void:
	# A mound of dug earth, with a wide, low doorway.
	var hollow := Vector2(0.03, 0.17)
	m.surface(50, 84, func(along: float, around: float) -> Vector3:
			var turn := TAU * around
			var out := cos(along * PI * 0.5)
			var spot := Vector3(cos(turn) * 0.56 * (1.0 + 0.06 * sin(turn * 3.0)) * out, 0.47 * sin(along * PI * 0.5) * (1.0 + 0.06 * sin(turn * 3.0 + 1.0) * out), sin(turn) * 0.36 * out - 0.08)
			var off := Vector2((spot.x - hollow.x) / 0.25, (spot.y - hollow.y) / (0.18 if spot.y > hollow.y else 0.3)).length()
			if spot.z > -0.05:
				spot.z -= 0.3 * sqrt(smoothstep(1.04, 0.62, off))
			return spot,
		func(along: float, around: float) -> Color:
			var turn := TAU * around
			var out := cos(along * PI * 0.5)
			var off := Vector2((cos(turn) * 0.56 * out - hollow.x) / 0.25, (0.47 * sin(along * PI * 0.5) - hollow.y) / (0.18 if 0.47 * sin(along * PI * 0.5) > hollow.y else 0.3)).length()
			var color := Color("8f6f4e").darkened(0.1 * sin(turn * 17.0 + 3.0 * sin(along * 13.0)) * sin(along * 31.0)).lerp(MOSSY.MOSS, 0.9 * smoothstep(0.42, 0.62, along + 0.07 * sin(turn * 5.0)))
			return color.lerp(Color("4a382f"), 0.95 * smoothstep(1.02, 0.78, off) * smoothstep(0.0, 0.25, sin(turn))))
	m.ground(Vector2(0.42, 0.24), func(x: float, z: float) -> float: return 0.045 + 0.012 * sin(x * 15.0) * cos(z * 13.0), func(x: float, z: float) -> Color: return Color("97775a").darkened(0.08 * sin(x * 33.0 + z * 21.0)), 12, 36)
	for i in 9:
		m.lump(Vector3(-0.32 + 0.085 * i, 0.05, 0.22 + 0.035 * sin(i * 2.7)) if absf(-0.32 + 0.085 * i - 0.05) > 0.1 else Vector3(0.4, 0.04, 0.1 + 0.02 * i), Vector3(0.036, 0.026, 0.032) * (1.0 + 0.3 * sin(i * 1.9)), Color("7f6146"), Color("9a7a58"), 0.2, Basis.IDENTITY, 9)
	for root: Array in [[Vector3(-0.31, 0.31, 0.05), Vector3(-0.17, 0.41, 0.07), Vector3(0.02, 0.425, 0.04)], [Vector3(0.3, 0.3, 0.08), Vector3(0.24, 0.2, 0.16), Vector3(0.28, 0.09, 0.17)]]:
		m.limb(root, [0.026, 0.02, 0.008], Color("7a5f48"), Color("8d7058"), 1.0, Vector3.BACK, 11, 20)
	var gray := Color("8d8784")
	var white := Color("e6dfd0")
	var black := Color("453d3e")
	var turn := Basis(Vector3.UP, -PI / 2.0 + 0.3)
	var at := Vector3(0.03, 0.05, 0.04)
	var place := func(x: float, y: float, z: float) -> Vector3: return at + turn * Vector3(x, y, z)
	# A broad gray body comes out of the dark, and narrows into a long striped face.
	m.skin([place.call(-0.24, 0.12, 0), place.call(-0.1, 0.145, 0), place.call(0.02, 0.15, 0), place.call(0.11, 0.155, 0), place.call(0.19, 0.145, 0), place.call(0.27, 0.115, 0), place.call(0.315, 0.1, 0)], [0.1, 0.135, 0.142, 0.137, 0.122, 0.108, 0.098, 0.08, 0.057, 0.044, 0.03], func(along: float, around: float) -> Color:
			var up := -sin(TAU * around)
			var across := absf(cos(TAU * around))
			var body := gray.darkened(0.12 * sin(along * 80.0 + 5.0 * sin(around * 40.0))).lerp(black, smoothstep(0.1, -0.35, up))
			# White, with a black stripe over each eye that runs back past the ear.
			var stripe := smoothstep(0.27, 0.34, across - 0.06 * smoothstep(0.7, 0.95, along)) * smoothstep(0.83, 0.72, across) * smoothstep(-0.25, -0.05, up) * smoothstep(0.975, 0.93, along)
			var face := white.lerp(black, maxf(stripe, smoothstep(-0.5, -0.75, up) * smoothstep(0.7, 0.55, along)))
			return body.lerp(face, smoothstep(0.52, 0.58, along + 0.05 * across)), 0.94, turn * Vector3.UP, 60, 110)
	m.lump(place.call(0.332, 0.103, 0), Vector3(0.022, 0.021, 0.028), INK, INK, 0.0, turn, 12)
	for side: float in [-1.0, 1.0]:
		m.lump(place.call(0.22, 0.178, side * 0.0495), Vector3(0.0195, 0.0185, 0.0165), Color("7d716c"), Color("8d817a"), 0.0, turn, 12)
		m.lump(place.call(0.2245, 0.182, side * 0.054), Vector3(0.0155, 0.0145, 0.0145), INK, INK, 0.0, turn, 12)
		m.lump(place.call(0.2325, 0.1905, side * 0.0605), Vector3.ONE * 0.0055, CREAM, CREAM, 0.0, Basis.IDENTITY, 6)
		m.skin([place.call(0.105, 0.225, side * 0.088), place.call(0.1, 0.258, side * 0.107), place.call(0.103, 0.275, side * 0.111)], [0.028, 0.031, 0.013], func(along: float, _around: float) -> Color: return black.lerp(white, smoothstep(0.6, 0.72, along)), 0.45, turn * Vector3.RIGHT, 14, 18)
		# Strong black arms with long claws for digging.
		m.limb([place.call(0.02, 0.1, side * 0.1), place.call(0.1, 0.05, side * 0.13), place.call(0.17, 0.022, side * 0.115)], [0.06, 0.05, 0.036], black, black, 0.95, Vector3.UP, 16, 20)
		for claw in 5:
			m.limb([place.call(0.18, 0.026, side * (0.09 + 0.0125 * claw)), place.call(0.212, 0.022, side * (0.088 + 0.0135 * claw)), place.call(0.232, 0.004, side * (0.088 + 0.014 * claw))], [0.0095, 0.0075, 0.0025], Color("6e6158"), Color("bda98c"), 1.0, Vector3.UP, 7, 10)


static func _treecreeper(m: FindMesh) -> void:
	MOSSY._forest_floor(m, Vector2(0.36, 0.3), 0.7)
	var bark := Color("85705d")
	var girth := func(high: float, turn: float) -> float: return 0.2 * (1.0 + 0.5 * pow(1.0 - high, 6.0) * (0.8 + 0.3 * sin(turn * 4.0))) * (1.0 + 0.035 * absf(sin(turn * 7.0 + 1.6 * sin(high * 9.0))))
	m.surface(60, 72, func(along: float, around: float) -> Vector3:
			var turn := TAU * around
			var share := minf(along / 0.96, 1.0)
			var reach: float = girth.call(share, turn) * (1.0 - smoothstep(0.96, 1.0, along))
			return Vector3(cos(turn) * reach, share * 0.86 + 0.05 * sin(turn * 2.0) * share, sin(turn) * reach - 0.06),
		func(along: float, around: float) -> Color:
			if along > 0.965:
				return CUT_WOOD.darkened(0.12)
			var turn := TAU * around
			var ridge := absf(sin(turn * 7.0 + 1.6 * sin(along * 9.0)))
			var fine := smoothstep(0.35, 0.9, sin(turn * 23.0 + 3.0 * sin(along * 11.0 + turn)) * sin(along * 17.0 + 2.0 * sin(turn * 5.0)))
			return bark.darkened(0.3 * smoothstep(0.3, 0.05, ridge) + 0.14 * fine).lerp(MOSSY.MOSS, 0.85 * smoothstep(0.3, 0.02, along + 0.07 * sin(turn * 3.0))))
	var brown := Color("80644c")
	var white := Color("e9e2d2")
	# It climbs flat against the bark, propped on its stiff tail.
	var up := Vector3(0.26, 0.96, -0.02).normalized()
	var back := (Vector3(0.0, 0.0, 1.0) - up * Vector3(0.0, 0.0, 1.0).dot(up)).normalized()
	var turn := Basis(up, back, up.cross(back))
	var size := 0.85
	var at := Vector3(-0.03, 0.45, 0.225)
	var place := func(x: float, y: float, z: float) -> Vector3: return at + turn * Vector3(x, y, z) * size
	m.skin([place.call(-0.25, -0.005, 0), place.call(-0.14, 0.012, 0), place.call(0.0, 0.02, 0), place.call(0.12, 0.028, 0), place.call(0.19, 0.036, 0), place.call(0.235, 0.034, 0)], [0.03, 0.065, 0.09, 0.103, 0.105, 0.1, 0.092, 0.084, 0.066].map(func(t: float) -> float: return t * size), func(along: float, around: float) -> Color:
		# Buff streaks of uneven length run along the back.
		var lane := floorf(around * 13.0)
		var streak := smoothstep(0.32, 0.14, absf(fposmod(around * 13.0, 1.0) - 0.5 + 0.12 * sin(along * 23.0 + lane * 1.9))) * smoothstep(-0.35, 0.25, sin(along * 27.0 + lane * 2.4) + 0.4 * sin(along * 61.0 + lane * 4.1))
		return brown.darkened(0.08).lerp(Color("d9c3a0"), 0.8 * streak).lerp(white, smoothstep(0.05, 0.4, sin(TAU * around))), 1.0, back, 40, 64)
	m.orb(place.call(0.242, 0.036, 0), Vector3(0.088, 0.077, 0.077) * size, func(out: Vector3) -> Color:
		var brow := smoothstep(0.2, 0.08, absf(out.y - 0.3 + 0.12 * out.x)) * smoothstep(0.3, 0.5, absf(out.z))
		return brown.lerp(white, 0.35 * smoothstep(0.4, 0.8, sin(out.x * 14.0) * sin(out.z * 16.0))).lerp(white, maxf(brow, smoothstep(-0.1, -0.3, out.y))), turn, 24)
	for side: float in [-1.0, 1.0]:
		m.lump(place.call(0.272, 0.036, side * 0.0665), Vector3.ONE * 0.0125, INK, INK, 0.0, Basis.IDENTITY, 9)
		m.skin([place.call(0.14, 0.055, side * 0.055), place.call(0.02, 0.05, side * 0.092), place.call(-0.13, 0.045, side * 0.062), place.call(-0.25, 0.026, side * 0.018)], [0.012, 0.05, 0.062, 0.05, 0.028, 0.008].map(func(t: float) -> float: return t * size), func(along: float, around: float) -> Color:
			var bar := smoothstep(0.07, 0.03, absf(along - 0.52 - 0.1 * sin(TAU * around)))
			return brown.darkened(0.1 + ALPINE._vanes(along, around)).lerp(Color("d0ab72"), bar), 0.36, turn * Vector3(0, 0.75, side), 24, 48)
	# Two long, pointed tail feathers press on the trunk.
	for i in 6:
		var fan := (i - 2.5) * 0.014
		m.limb([place.call(-0.2, 0.0, fan * 0.6), place.call(-0.35, -0.035, fan * 1.5), place.call(-0.47 + 0.02 * absf(i - 2.5), -0.082, fan * 2.0)], [0.022, 0.02, 0.005], Color("8c6a4a"), Color("a07a52"), 0.35, turn * Vector3.UP, 9, 16)
	# A thin, curved bill for the cracks.
	m.limb([place.call(0.31, 0.034, 0), place.call(0.375, 0.018, 0), place.call(0.42, -0.022, 0)], [0.0145, 0.0095, 0.003], Color("5a4a44"), Color("4a3c38"), 0.85, turn * Vector3.UP, 10, 18)
	for side: float in [-1.0, 1.0]:
		var hold: Vector3 = place.call(0.06, 0.0, side * 0.1)
		var angle := atan2(hold.z + 0.06, hold.x)
		hold.y += 0.005
		var reach: float = girth.call(hold.y / 0.86, angle) + 0.004
		hold = Vector3(cos(angle) * reach, hold.y, sin(angle) * reach - 0.06)
		m.limb([place.call(0.0, -0.05, side * 0.05), hold], [0.014, 0.0085], Color("a08a7a"), Color("a08a7a"), 1.0, Vector3.BACK, 8, 8)
		for toe in 3:
			var way := (up + turn.z * (toe - 1) * 0.55).normalized()
			m.limb([hold, hold + way * 0.028 + back * 0.004, hold + way * 0.045 - back * 0.006], [0.0075, 0.006, 0.0026], Color("a08a7a"), INK, 1.0, back, 7, 8)


# --- The water meadow -------------------------------------------------------------------------

static func _otter(root: Node3D, m: FindMesh) -> void:
	PRAIRIE._shallows(root, m)
	MOSSY._stone(m, Vector3(-0.05, 0.065, -0.02), Vector3(0.36, 0.13, 0.23), Color("a59a8c"))
	var coat := Color("7d5f4a")
	var pale := Color("cdb596")
	var turn := Basis(Vector3.UP, -0.45)
	var at := Vector3(-0.07, 0.165, 0.0)
	var place := func(x: float, y: float, z: float) -> Vector3: return at + turn * Vector3(x, y, z)
	var fur := func(along: float, around: float) -> Color:
		var under := smoothstep(0.1, 0.65, sin(TAU * around)) * smoothstep(0.35, 0.62, along)
		return coat.darkened(0.1 * smoothstep(0.1, 0.9, sin(along * 46.0 + 5.0 * sin(around * 22.0)))).lerp(pale, under)
	# One long, low line from the thick tail up to a flat, broad head.
	m.skin([place.call(-0.23, 0.05, 0), place.call(-0.15, 0.1, 0), place.call(-0.02, 0.105, 0), place.call(0.1, 0.125, 0), place.call(0.17, 0.205, 0), place.call(0.215, 0.29, 0), place.call(0.26, 0.335, 0)], [0.075, 0.108, 0.118, 0.115, 0.108, 0.096, 0.086, 0.081, 0.078, 0.07], fur, 1.0, turn * Vector3.UP, 44, 80)
	m.orb(place.call(0.262, 0.342, 0), Vector3(0.1, 0.068, 0.084), func(out: Vector3) -> Color: return coat.lerp(pale, smoothstep(0.02, -0.3, out.y)), turn, 26)
	m.skin([place.call(0.3, 0.335, 0), place.call(0.352, 0.327, 0), place.call(0.375, 0.325, 0)], [0.064, 0.058, 0.036], func(_along: float, around: float) -> Color: return coat.lerp(pale, smoothstep(-0.35, 0.15, sin(TAU * around))), 0.72, Vector3.UP, 24, 14)
	m.lump(place.call(0.392, 0.342, 0), Vector3(0.016, 0.0145, 0.022), INK, INK, 0.0, turn, 12)
	for side: float in [-1.0, 1.0]:
		m.lump(place.call(0.322, 0.373, side * 0.049), Vector3(0.0145, 0.0145, 0.0095), INK, INK, 0.0, turn, 10)
		m.skin([place.call(0.205, 0.378, side * 0.065), place.call(0.195, 0.398, side * 0.08)], [0.02, 0.022, 0.01], func(_along: float, _around: float) -> Color: return coat.darkened(0.12), 0.55, turn * Vector3.RIGHT, 12, 12)
		for k in 5:
			var from: Vector3 = place.call(0.366 - 0.006 * k, 0.318 + 0.004 * (k % 3), side * (0.028 + 0.004 * k))
			m.limb([from, from + turn * Vector3(0.02, -0.01 + 0.006 * k, side * 0.05), from + turn * Vector3(0.012, -0.034 + 0.014 * k, side * 0.09)], [0.0017, 0.0015, 0.0008], CREAM, CREAM, 1.0, Vector3.UP, 4, 8)
		m.limb([place.call(0.11, 0.12, side * 0.065), place.call(0.14, 0.045, side * 0.088), place.call(0.165, 0.006, side * 0.085)], [0.054, 0.04, 0.029], coat, coat.darkened(0.08), 1.0, Vector3.BACK, 16, 20)
		m.limb([place.call(-0.14, 0.085, side * 0.06), place.call(-0.09, 0.055, side * 0.12), place.call(-0.05, 0.004, side * 0.118)], [0.072, 0.062, 0.032], coat, coat.darkened(0.08), 1.0, Vector3.BACK, 18, 20)
		# Webbed toes spread over the stone.
		for foot: Array in [[0.17, 0.085], [-0.045, 0.118]]:
			m.skin([place.call(foot[0], 0.002, side * foot[1]), place.call(foot[0] + 0.04, -0.002, side * (foot[1] + 0.004)), place.call(foot[0] + 0.062, -0.006, side * (foot[1] + 0.006))], [0.024, 0.032, 0.03, 0.02], func(_along: float, _around: float) -> Color: return coat.darkened(0.16), 0.4, turn * Vector3.UP, 14, 14)
			for toe in 5:
				m.limb([place.call(foot[0] + 0.02, 0.004, side * (foot[1] + (toe - 2) * 0.006)), place.call(foot[0] + 0.055, 0.004, side * (foot[1] + 0.005 + (toe - 2) * 0.012)), place.call(foot[0] + 0.077 - 0.004 * absf(toe - 2), -0.008, side * (foot[1] + 0.006 + (toe - 2) * 0.0145))], [0.009, 0.009, 0.0045], coat.darkened(0.12), coat.darkened(0.2), 1.0, Vector3.UP, 7, 10)
	m.skin([place.call(-0.19, 0.055, 0), place.call(-0.3, 0.01, 0.02), place.call(-0.4, -0.055, 0.07), place.call(-0.47, -0.085, 0.15)], [0.075, 0.062, 0.046, 0.031, 0.011], func(along: float, around: float) -> Color: return coat.darkened(0.1 * smoothstep(0.1, 0.9, sin(along * 40.0 + 5.0 * sin(around * 22.0)))), 0.8, Vector3.UP, 26, 44)


static func _water_vole(root: Node3D, m: FindMesh) -> void:
	PRAIRIE._shallows(root, m)
	m.lump(Vector3(-0.08, 0.05, -0.04), Vector3(0.33, 0.12, 0.25), Color("83684d"), Color("7f8f4e"), 0.1, Basis.IDENTITY, 26)
	for i in 15:
		var foot := Vector3(-0.2 - 0.13 * absf(sin(i * 1.7)), 0.12, -0.15 + 0.08 * sin(i * 2.9))
		m.leaf(foot, i * 2.4, 1.42 - 0.05 * (i % 3), 0.55 - 0.15 * (i % 4), 0.34 + 0.05 * (i % 4), 0.02, [0.8, 1.0, 0.9, 0.6, 0.08], LEAF.lerp(DARK_LEAF, 0.3 * (i % 3)), {"sway": 0.04, "healthy": 0.0})
	var fur := Color("7f5d42")
	var turn := Basis(Vector3.UP, -0.62)
	var at := Vector3(-0.04, 0.15, 0.03)
	var place := func(x: float, y: float, z: float) -> Vector3: return at + turn * Vector3(x, y, z)
	var coat := func(along: float, around: float) -> Color:
		return fur.darkened(0.11 * smoothstep(0.0, 0.9, sin(along * 50.0 + 6.0 * sin(around * 26.0)))).lerp(Color("a98a68"), 0.7 * smoothstep(0.35, 0.9, sin(TAU * around)))
	# As round as a loaf, with hardly any neck.
	m.skin([place.call(-0.13, 0.05, 0), place.call(-0.1, 0.11, 0), place.call(0.0, 0.155, 0), place.call(0.085, 0.215, 0), place.call(0.145, 0.235, 0)], [0.08, 0.138, 0.155, 0.153, 0.138, 0.12, 0.104, 0.08], coat, 1.0, turn * Vector3.UP, 44, 70)
	m.orb(place.call(0.135, 0.236, 0), Vector3(0.112, 0.095, 0.098), func(out: Vector3) -> Color: return fur.lightened(0.03).lerp(Color("a98a68"), 0.7 * smoothstep(0.0, -0.5, out.y)), turn, 26)
	m.skin([place.call(0.19, 0.222, 0), place.call(0.24, 0.21, 0), place.call(0.258, 0.207, 0)], [0.073, 0.058, 0.034], func(_along: float, around: float) -> Color: return fur.lightened(0.05).lerp(Color("b99a78"), smoothstep(-0.2, 0.5, sin(TAU * around))), 0.92, Vector3.UP, 20, 14)
	m.lump(place.call(0.274, 0.225, 0), Vector3(0.0115, 0.01, 0.0145), Color("8d5f58"), Color("8d5f58"), 0.0, turn, 9)
	var stem := [place.call(0.33, 0.06, -0.085), place.call(0.28, 0.15, 0.0), place.call(0.255, 0.225, 0.11), place.call(0.27, 0.3, 0.23)]
	m.limb(stem, [0.0085, 0.008, 0.005], LEAF, Color("a4b066"), 1.0, Vector3.UP, 8, 24)
	for side: float in [-1.0, 1.0]:
		m.lump(place.call(0.208, 0.266, side * 0.069), Vector3(0.0165, 0.0165, 0.011), INK, INK, 0.0, turn, 11)
		# Ears that hardly show above the fur.
		m.skin([place.call(0.075, 0.305, side * 0.072), place.call(0.068, 0.328, side * 0.087)], [0.026, 0.029, 0.013], func(_along: float, around: float) -> Color: return fur.lerp(Color("a87c6a"), 0.6 * smoothstep(0.2, 0.8, sin(TAU * around))), 0.45, turn * Vector3.LEFT, 13, 12)
		# Both hands hold the stem that it is eating.
		var paw: Vector3 = FindMesh._bend(stem, 0.42 + 0.16 * side)
		m.skin([place.call(0.07, 0.15, side * 0.09), place.call(0.17, 0.1, side * 0.095), paw + turn * Vector3(-0.012, -0.004, 0.0)], [0.056, 0.042, 0.021], func(along: float, _around: float) -> Color: return fur.lerp(Color("a87c6a"), smoothstep(0.84, 0.95, along)), 1.0, Vector3.UP, 16, 22)
		for k in 3:
			var from: Vector3 = paw + Vector3(0, 0.0, 0.0) + stem[1].direction_to(stem[2]) * (k - 1) * 0.011
			m.limb([from + turn * Vector3(-0.012, -0.004, 0), from + turn * Vector3(0.006, -0.011, 0), from + turn * Vector3(0.012, 0.004, 0)], [0.007, 0.0065, 0.004], Color("a87c6a"), Color("b98d7a"), 1.0, Vector3.BACK, 6, 10)
		m.skin([place.call(-0.05, 0.03, side * 0.085), place.call(0.03, 0.005, side * 0.12), place.call(0.095, -0.008, side * 0.115)], [0.066, 0.045, 0.022], func(along: float, _around: float) -> Color: return fur.lerp(Color("a87c6a"), smoothstep(0.84, 0.95, along)), 0.8, Vector3.UP, 16, 22)
		for k in 3:
			m.limb([place.call(0.252, 0.212, side * 0.022), place.call(0.262, 0.21 + 0.012 * (k - 1), side * 0.09)], [0.0018, 0.0009], CREAM, CREAM, 1.0, Vector3.UP, 4, 5)
	m.skin([place.call(-0.2, 0.03, 0), place.call(-0.28, -0.005, 0.03), place.call(-0.31, -0.04, 0.1)], [0.026, 0.02, 0.008], coat, 1.0, Vector3.UP, 13, 20)
	# A neat pile of cut stems, which is how you know it lives here.
	for i in 9:
		var from := Vector3(0.23 + 0.012 * (i % 3), 0.055 + 0.011 * (i / 3), 0.17 + 0.018 * (i % 3))
		m.limb([from + Vector3(-0.065, 0, 0.018 * sin(i * 2.0)), from + Vector3(0.065, 0.003, -0.018 * sin(i * 2.0))], [0.0075, 0.0065], LEAF, Color("a4b066"), 1.0, Vector3.UP, 7, 6)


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


static func _demoiselle(root: Node3D, m: FindMesh) -> void:
	PRAIRIE._shallows(root, m)
	for i in 12:
		m.leaf(Vector3(-0.17 + 0.03 * (i % 4), 0.04, -0.1 + 0.03 * (i / 4)), i * 2.4, 1.44 - 0.03 * (i % 3), 0.5 - 0.12 * (i % 4), 0.5 + 0.05 * (i % 4), 0.022, [0.8, 1.0, 0.95, 0.7, 0.08], LEAF.lerp(DARK_LEAF, 0.35 * (i % 3)), {"sway": 0.02, "healthy": 0.0})
	var reed := [Vector3(-0.12, 0.04, 0.03), Vector3(-0.1, 0.34, 0.05), Vector3(0.0, 0.52, 0.07), Vector3(0.17, 0.57, 0.08), Vector3(0.36, 0.5, 0.07)]
	m.skin(reed, [0.013, 0.014, 0.015, 0.012, 0.004], func(along: float, _around: float) -> Color: return DARK_LEAF.lerp(LEAF, along), 0.5, Vector3.BACK, 10, 40)
	var blue := Color("3f6f9a")
	var green := Color("4c8a80")
	var ahead := Vector3(0.9, 0.38, 0.12).normalized()
	var side := ahead.cross(Vector3.UP).normalized()
	var over := side.cross(ahead).normalized()
	var turn := Basis(ahead, over, ahead.cross(over))
	var at := Vector3(0.06, 0.635, 0.08)
	var shine := func(along: float, around: float) -> Color: return blue.lerp(green, 0.6 * smoothstep(0.1, 0.8, sin(TAU * around + 0.6))).darkened(0.32 * smoothstep(0.88, 0.99, sin(along * 60.0)))
	m.orb(at, Vector3(0.05, 0.036, 0.03), func(out: Vector3) -> Color: return blue.lerp(green, 0.7 * smoothstep(0.1, 0.7, sin(out.x * 11.0 + 3.0 * out.y))), turn, 20)
	m.skin([at - ahead * 0.03, at - ahead * 0.14 + over * 0.012, at - ahead * 0.28 + over * 0.004, at - ahead * 0.4 - over * 0.018], [0.018, 0.0115, 0.0105, 0.0105, 0.012, 0.0135, 0.008], shine, 1.0, over, 14, 64)
	# A wide head with an eye at either end.
	m.orb(at + ahead * 0.062 + over * 0.002, Vector3(0.019, 0.022, 0.036), func(_out: Vector3) -> Color: return blue.darkened(0.1), turn, 14)
	for hand: float in [-1.0, 1.0]:
		m.lump(at + ahead * 0.064 + over * 0.004 + turn.z * hand * 0.034, Vector3(0.0165, 0.0185, 0.0155), Color("4a3b3c"), Color("5d4a48"), 0.0, turn, 11)
		# Four wings, half raised, each with a wide ink-blue band.
		for pair in 2:
			var way := (-ahead * (0.42 + 0.2 * pair) + over * (0.72 - 0.16 * pair) + turn.z * hand * (0.42 + 0.22 * pair)).normalized()
			var chord := (ahead + over * 0.55)
			chord = (chord - way * chord.dot(way)).normalized()
			_wing(m, at + over * 0.026 - ahead * (0.002 + 0.03 * pair), way, chord, 0.34 - 0.015 * pair, func(along: float, _front: float) -> float: return 0.052 * pow(sin(PI * clampf(0.02 + 0.95 * pow(along, 1.25), 0.0, 1.0)), 0.7) + 0.004 * (1.0 - along),
				func(along: float, across: float) -> Color:
					var veins := smoothstep(0.8, 0.98, absf(sin(across * 9.0 + along * 3.0))) + 0.6 * smoothstep(0.88, 0.99, absf(sin(along * 46.0 + across * 2.0)))
					var band := smoothstep(0.37, 0.43, along + 0.05 * across) * smoothstep(0.86, 0.8, along - 0.03 * across)
					return Color("bcd0bf").lerp(Color("86a08f"), 0.45 * minf(veins, 1.0)).lerp(Color("35507c").lerp(Color("4a6a94"), 0.5 * minf(veins, 1.0)), band), Vector2i(60, 48))
		for leg in 3:
			var hip := at + ahead * (0.035 - 0.022 * leg) - over * 0.028 + turn.z * hand * 0.012
			var hold: Vector3 = FindMesh._bend(reed, 0.66 - 0.045 * leg) + Vector3(0, 0.008, 0.008 * hand)
			m.limb([hip, hip.lerp(hold, 0.5) + turn.z * hand * 0.03, hold], [0.0048, 0.004, 0.0028], INK, INK, 1.0, Vector3.UP, 6, 12)


static func _snipe(m: FindMesh) -> void:
	m.ground(Vector2(0.52, 0.4), func(x: float, z: float) -> float: return 0.045 + 0.012 * sin(x * 12.0) * cos(z * 10.0),
		func(x: float, z: float) -> Color: return Color("7a6349").lerp(Color("8a8a55"), 0.7 * smoothstep(-0.2, 0.6, sin(x * 8.0 + 2.0 * sin(z * 6.0)))).darkened(0.06 * sin(x * 27.0 + z * 31.0)), 16, 44, 0.13, true)
	for i in 38:
		var foot := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4) * (0.27 + 0.1 * sin(i * 1.3))
		if foot.z > 0.02 and foot.x > -0.25:
			continue
		m.leaf(foot, i * 1.9, 1.4 - 0.05 * (i % 4), 0.7 - 0.2 * (i % 3), 0.36 + 0.05 * (i * 3 % 5), 0.02, [0.8, 1.0, 0.9, 0.6, 0.08], Color("a08f58").lerp(LEAF, 0.35 * (i % 3)), {"sway": 0.04, "healthy": 0.0})
	var brown := Color("7a5a42")
	var straw := Color("d6b87c")
	var turn := Basis(Vector3.UP, -0.42) * Basis(Vector3.BACK, 0.04)
	var place := ALPINE._perched(m, Vector3(-0.08, 0.255, 0.05), turn, 1.0, func(along: float, around: float) -> Color:
			var up := -sin(TAU * around)
			# Straw stripes run down its back, and its belly is white between dark bars.
			var stripes := smoothstep(0.55, 0.85, cos(around * TAU * 8.0)) * smoothstep(0.0, 0.3, up)
			var bars := smoothstep(0.1, 0.6, sin(along * 48.0 + 2.0 * cos(TAU * around)))
			var chest := straw.darkened(0.12).lerp(brown, 0.75 * smoothstep(0.2, 0.7, sin(along * 60.0) * sin(around * TAU * 11.0)))
			var under := CREAM.lerp(brown, 0.6 * bars * smoothstep(0.75, 0.3, -up)).lerp(chest, smoothstep(0.42, 0.55, along))
			return brown.darkened(0.12 * bars).lerp(straw, stripes).lerp(under, smoothstep(0.15, -0.15, up)),
		func(out: Vector3) -> Color:
			# Dark and pale lines from the bill to the nape.
			var line := smoothstep(0.1, 0.5, sin(asin(clampf(out.y, -1.0, 1.0)) * 9.0 + 0.3 + 0.4 * out.x))
			var crown := smoothstep(0.17, 0.1, absf(out.z)) * smoothstep(0.4, 0.6, out.y)
			return straw.lightened(0.08).lerp(Color("5a4238"), line).lerp(straw, crown),
		func(along: float, around: float) -> Color:
			var rows := smoothstep(0.35, 0.75, sin(along * 40.0)) * smoothstep(0.2, 0.6, sin(around * TAU * 6.0))
			return brown.darkened(0.1).lerp(straw, 0.85 * rows).darkened(0.6 * ALPINE._vanes(along, around)), Color("9c6440"), 0.09, brown, 0.0, 0.0, 1.08)
	# A bill as long as the rest of its front.
	m.limb([place.call(0.265, 0.196, 0), place.call(0.4, 0.165, 0), place.call(0.52, 0.125, 0), place.call(0.6, 0.095, 0)], [0.021, 0.014, 0.0115, 0.0115, 0.007], Color("a48a62"), Color("5a4640"), 0.85, turn * Vector3.UP, 12, 34)
	for side: float in [-1.0, 1.0]:
		MOSSY._bird_leg(m, place.call(0.01, -0.105, side * 0.05), Vector3(-0.05, 0.057, 0.06) + turn.z * side * 0.055, turn, Color("8f9468"), 0.0125)


static func _barn_owl(m: FindMesh) -> void:
	_grass_floor(m, Vector2(0.38, 0.32))
	_tufts(m, 20, 0.26, 0.24, 0.1)
	# An old fence post, silvered by the weather.
	m.surface(34, 48, func(along: float, around: float) -> Vector3:
			var turn := TAU * around
			var share := minf(along / 0.9, 1.0)
			var reach := 0.115 * (1.0 + 0.06 * cos(turn * 4.0) + 0.02 * sin(turn * 11.0 + share * 9.0)) * (1.0 - smoothstep(0.9, 1.0, along))
			return Vector3(cos(turn) * reach, share * 0.36 + 0.012 * sin(turn * 2.0) * share, sin(turn) * reach - 0.01),
		func(along: float, around: float) -> Color:
			var grain := smoothstep(0.3, 0.95, sin(around * TAU * 13.0 + 2.0 * sin(along * 7.0)))
			return Color("a1917f").darkened(0.2 * grain).lerp(LICHEN, 0.6 * smoothstep(0.82, 0.95, along + 0.05 * sin(around * TAU * 3.0))))
	var gold := Color("c2955a")
	var gray := Color("a39a96")
	var white := Color("ebe3d3")
	var floor := Vector3(0.0, 0.355, 0.0)
	_owl_body(m, floor, 0.96, 1.0, func(along: float, around: float) -> Color:
			var front := cos(TAU * (around - 0.75))
			var cell := Vector2(fposmod(along * 13.0, 1.0) - 0.5, fposmod(around * 22.0 + 0.5 * fposmod(floorf(along * 13.0), 2.0), 1.0) - 0.5)
			var flecks := smoothstep(0.17, 0.1, cell.length()) * smoothstep(0.1, 0.5, along)
			return white.lerp(gold.darkened(0.25), 0.55 * flecks).lerp(gold.lerp(gray, 0.35 + 0.3 * sin(along * 21.0 + around * 40.0)), smoothstep(0.3, 0.02, front)),
		func(out: Vector3) -> Color: return gold.lerp(gray, 0.45 * smoothstep(0.1, 0.8, sin(out.x * 15.0) * sin(out.y * 13.0 + out.z * 9.0)) + 0.1), Vector3(0.152, 0.136, 0.135))
	# A heart-shaped dish, a little hollow on either side of a narrow ridge.
	var middle := floor + Vector3(0, 0.448, 0.088)
	m.surface(24, 72, func(along: float, around: float) -> Vector3:
			var angle := TAU * around
			var heart := 0.127 * (1.0 - 0.34 * pow(maxf(sin(angle), 0.0), 9.0)) * (1.0 - 0.13 * pow(maxf(cos(angle * 1.0) * cos(angle), 0.0), 2.0) * smoothstep(0.1, -0.5, sin(angle))) * (1.0 - 0.17 * pow(maxf(sin(-angle) * absf(cos(angle)) * 2.0, 0.0), 2.0) + 0.05 * pow(maxf(-sin(angle), 0.0), 12.0))
			var flat := Vector2(cos(angle) * heart * 1.03, sin(angle) * heart) * along
			var pit := -0.028 * exp(-pow((absf(flat.x) - 0.052) / 0.034, 2.0) - pow((flat.y - 0.012) / 0.05, 2.0))
			var ridge := 0.022 * exp(-pow(flat.x / 0.017, 2.0)) * smoothstep(-0.12, 0.0, flat.y) * smoothstep(0.1, 0.03, flat.y)
			var brow := 0.13 * sqrt(maxf(1.0 - pow(flat.x / 0.146, 2.0) - pow((flat.y - 0.003) / 0.131, 2.0), 0.0)) - 0.074
			return middle + Vector3(flat.x, flat.y, lerpf(0.053 + pit + ridge, brow, smoothstep(0.62, 1.0, along))),
		func(along: float, around: float) -> Color:
			var angle := TAU * around
			var fine := 0.05 * smoothstep(0.3, 0.9, sin(angle * 42.0)) * along
			var spot := Vector2(cos(angle), sin(angle)) * along
			var tear := smoothstep(0.3, 0.1, Vector2((absf(spot.x) - 0.3) * 2.6 + spot.y * 0.8, spot.y * 1.3 + 0.02).length())
			return white.darkened(fine).lerp(Color("c79a70"), 0.5 * tear).lerp(gold.darkened(0.2), smoothstep(0.945, 0.985, along)))
	for side: float in [-1.0, 1.0]:
		m.lump(middle + Vector3(side * 0.05, 0.011, 0.031), Vector3(0.0225, 0.025, 0.0145), INK, INK, 0.0, Basis(Vector3.UP, side * 0.25), 14)
		m.lump(middle + Vector3(side * 0.05 - 0.007, 0.021, 0.0445), Vector3.ONE * 0.0042, CREAM, CREAM, 0.0, Basis.IDENTITY, 6)
		m.skin([floor + Vector3(side * 0.115, 0.37, -0.01), floor + Vector3(side * 0.15, 0.24, -0.03), floor + Vector3(side * 0.085, 0.0, -0.1)], [0.04, 0.076, 0.082, 0.056, 0.012], func(along: float, around: float) -> Color:
				var bars := smoothstep(0.8, 0.97, sin(along * 28.0))
				var dots := smoothstep(0.55, 0.9, sin(along * 37.0 + 2.0 * floorf(around * 9.0)) * sin(around * TAU * 9.0))
				return gold.lerp(gray, 0.35 + 0.35 * sin(along * 15.0 + around * 30.0)).darkened(0.2 * bars).lerp(white, 0.7 * dots), 0.42, Vector3(side, 0, 0), 30, 48)
		m.limb([floor + Vector3(side * 0.045, 0.13, 0.025), floor + Vector3(side * 0.05, 0.06, 0.04), floor + Vector3(side * 0.05, 0.015, 0.045)], [0.05, 0.03, 0.022], white, white.darkened(0.08), 1.0, Vector3.BACK, 14, 14)
		for toe in 3:
			var from := floor + Vector3(side * 0.05 + (toe - 1) * 0.011, 0.012, 0.05)
			m.limb([from, from + Vector3((toe - 1) * 0.014, 0.0, 0.034), from + Vector3((toe - 1) * 0.016, -0.026, 0.053)], [0.015, 0.0125, 0.004], Color("c3a88c"), INK, 1.0, Vector3.RIGHT, 9, 12)
	m.limb([middle + Vector3(0, -0.012, 0.066), middle + Vector3(0, -0.034, 0.074), middle + Vector3(0, -0.056, 0.06)], [0.012, 0.0115, 0.004], Color("dcbfa4"), Color("c9a88c"), 1.0, Vector3.RIGHT, 10, 12)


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
