extends RefCounted
## Builds the models for local_finds.gd, both for the garden and for the journal. Each stands on
## the ground at its own origin, is no more than a gnome's height and shows its best side to +Z.

const BANK := preload("res://assets/models/scenery/bank.glb")
const BOULDER := preload("res://assets/models/scenery/boulder.glb")
const GRANITE := preload("res://assets/models/landmarks/granite.glb")
const LOG := preload("res://assets/models/landmarks/log.glb")
const SHINGLE := preload("res://assets/models/landscape/shingle.glb")
const LITTER := preload("res://assets/models/landscape/litter.glb")
const CAP_STEM := preload("res://assets/models/scenery/stem.glb")
const CAP := preload("res://assets/models/scenery/cap.glb")
## The models for the grounds beyond the old edge of each garden, which extend this script.
const MORE: Array[String] = ["res://src/world/grounds/prairie_models.gd", "res://src/world/grounds/mossy_models.gd",
	"res://src/world/grounds/alpine_models.gd", "res://src/world/grounds/lagoon_models.gd", "res://src/world/grounds/hollow_models.gd"]
const LEAF := Color("6f8f4a")
const DARK_LEAF := Color("4b7548")
const GOLD := Color("e0ae45")
const CREAM := Color("ede6d6")
const WATER := Color("5f9a9c")
const WEED := Color("6f7a3a")
const SAND := Color("d8c096")
const SAND_SHADE := Color("a98f68")
const OAK := Color("8a5a38")
const BONE := Color("b8ad95")
const INK := Color("3a2a30")
const GRANITE_TINT := Color("8a98c8")


static func build(id: String) -> Node3D:
	var root := Node3D.new()
	var m := FindMesh.new()
	match id:
		"thrift":
			_thrift(m)
		"anemone":
			_anemone(root, m)
		"hermit_crab":
			_hermit_crab(root, m)
		"starfish":
			_starfish(root, m)
		"limpet":
			_limpet(root, m)
		"mermaids_purse":
			_mermaids_purse(root, m)
		"pasqueflower":
			_pasqueflower(m)
		"compass_plant":
			_compass_plant(m)
		"bee_nest":
			_bee_nest(root, m)
		"goldenrod_gall":
			_goldenrod_gall(m)
		"bluestem":
			_bluestem(m)
		"vole_run":
			_vole_run(root, m)
		"wood_anemone":
			_wood_anemone(m)
		"elf_cup":
			_elf_cup(root, m)
		"chanterelle":
			_chanterelle(m)
		"fly_agaric":
			_fly_agaric(root, m)
		"turkey_tail":
			_turkey_tail(root, m)
		"red_eft":
			_red_eft(m)
		"owl_pellet":
			_owl_pellet(root, m)
		"gentian":
			_gentian(m)
		"edelweiss":
			_edelweiss(root, m)
		"moss_campion":
			_moss_campion(m)
		"haypile":
			_haypile(root, m)
		"ptarmigan":
			_ptarmigan(root, m)
		"flicker_feather":
			_flicker_feather(root, m)
		"sea_lily":
			_sea_lily(root, m)
		"antler":
			_antler(m)
		"yellow_brain":
			_yellow_brain(root, m)
		"crystal":
			_crystal(root, m)
		"ammonite":
			_ammonite(root, m)
		"hare_tracks":
			_hare_tracks(m)
		"map_lichen":
			_map_lichen(root, m)
		"pink_snow":
			_pink_snow(root, m)
		"vanilla_flower":
			_vanilla_flower(m)
		"coconut":
			_coconut(m)
		"mangrove":
			_mangrove(m)
		"fiddler_crab":
			_fiddler_crab(m)
		"turtle_trail":
			_turtle_trail(m)
		"heliconia":
			_heliconia(m)
		"jellyfish":
			_jellyfish(root, m)
		"shore_crab":
			_shore_crab(root, m)
		"blenny":
			_blenny(root, m)
		"prawn":
			_prawn(root, m)
		"urchin":
			_urchin(root, m)
		"brittle_star":
			_brittle_star(root, m)
		"sea_slug":
			_sea_slug(root, m)
		"cushion_star":
			_cushion_star(root, m)
		"chiton":
			_chiton(root, m)
		"snakelocks":
			_snakelocks(root, m)
		"dog_whelk":
			_dog_whelk(root, m)
		"driftwood":
			_driftwood(m)
		"lavender_bush":
			_lavender(m, false)
		"lavender_flowers":
			_lavender(m, true)
		_:
			for path in MORE:
				if load(path).add(id, root, m):
					break
	if not m.is_empty():
		m.show_in(root)
	return root


# --- Seaside Terrace -----------------------------------------------------------------------

static func _thrift(m: FindMesh) -> void:
	m.lump(Vector3(0, -0.03, 0), Vector3(0.3, 0.13, 0.28), DARK_LEAF.darkened(0.15), DARK_LEAF, 0.08)
	for k in 340:
		var tilt := 1.5 * sqrt(k / 340.0)
		var out := Vector3(sin(tilt) * cos(k * 2.4), cos(tilt), sin(tilt) * sin(k * 2.4))
		m.petal(out * Vector3(0.29, 0.12, 0.27) - Vector3.UP * 0.03, (out * 0.5 + out.cross(Vector3(sin(k * 1.7), 0.3, cos(k * 1.7))).normalized()).normalized(), out, 0.1, 0.016, [0.8, 1.0, 0.8, 0.1], DARK_LEAF.lerp(LEAF, 0.3 * (k % 3)), 0.3, {"healthy": 1.0})
	for i in 11:
		var foot := _ring(i, 11, 0.26 * (0.45 + 0.55 * (i % 2)))
		var top := foot * 1.3 + Vector3.UP * (0.29 + 0.035 * (i * 7 % 4))
		_stem(m, foot, top, LEAF, 0.012)
		m.lump(top, Vector3(0.034, 0.022, 0.034), Color("9a6b50"), Color("9a6b50"), 0.0, Basis.IDENTITY, 5)
		m.crop_part(PlantMesh.FLORETS, top + Vector3.UP * 0.045, 0.082, Color("d98aa8") if i % 3 else Color("e8b0c2"),
			0.0, 0.0, 0.0, Basis.from_scale(Vector3(1.0, 0.78, 1.0)))


static func _anemone(root: Node3D, m: FindMesh) -> void:
	_pool(root, m)
	for spot: Vector3 in [Vector3(-0.1, 0.05, 0.08), Vector3(0.2, 0.05, -0.17)]:
		var size := 1.0 if spot.x < 0.0 else 0.72
		m.lump(spot + Vector3.UP * 0.05 * size, Vector3(0.12, 0.1, 0.12) * size, Color("8f2f33"), Color("a83a3a"), 0.04)
		for ring in 3:
			var count := 14 - ring * 3
			for i in count:
				var out := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / count + ring * 0.4)
				var foot := spot + Vector3.UP * (0.11 + 0.012 * ring) * size + out * (0.095 - 0.03 * ring) * size
				var reach := (0.14 - 0.035 * ring) * size
				var curl := out.rotated(Vector3.UP, 0.5 * sin(i * 2.3))
				m.limb([foot, foot + out * reach * 0.6 + Vector3.UP * (0.06 + 0.03 * ring) * size, foot + out * reach * 0.7 + curl * reach * 0.6 + Vector3.UP * (0.05 + 0.06 * ring) * size],
					[0.02 * size, 0.017 * size, 0.007 * size], Color("a83a3a"), Color("d9807a"), 1.0, Vector3.UP, 6, 7)
	# One is folded up, as they are out of the water.
	m.lump(Vector3(0.3, 0.08, 0.16), Vector3(0.075, 0.07, 0.075), Color("8f2f33"), Color("a83a3a"), 0.04)


static func _hermit_crab(root: Node3D, m: FindMesh) -> void:
	_pool(root, m)
	var home := Vector3(0.05, 0.235, -0.06)
	var coil := []
	var thick := []
	for i in 27:
		var t := i / 26.0
		var turn := -t * TAU * 3.4
		var out := 0.105 * pow(1.0 - t, 1.1)
		coil.append(home + Basis(Vector3.BACK, -1.05) * Vector3(cos(turn) * out, 0.4 * t, sin(turn) * out))
		thick.append(0.098 * pow(1.0 - t, 1.05) + 0.006)
	m.limb(coil, thick, Color("d9b48a"), Color("a8714e"), 1.0, Vector3.UP, 14, 84)
	var mouth: Vector3 = coil[0] + Vector3(0, 0, 0.03)
	m.lump(mouth + Vector3(0.0, 0.0, -0.03), Vector3(0.08, 0.08, 0.02), INK, INK, 0.0)
	m.lump(mouth + Vector3(0.0, -0.02, 0.06), Vector3(0.05, 0.045, 0.065), Color("c86a44"), Color("d9835a"), 0.05)
	for side: float in [-1.0, 1.0]:
		for i in 2:
			var hip := mouth + Vector3(side * 0.035, -0.03, 0.07)
			var knee := hip + Vector3(side * (0.11 + 0.02 * i), 0.035, 0.05 - 0.07 * i)
			m.limb([hip, knee, knee + Vector3(side * 0.05, -0.12, 0.03 - 0.03 * i)], [0.02, 0.018, 0.006], Color("c86a44"), Color("e2a37c"), 1.0, Vector3.UP, 7)
		_stalk_eye(m, mouth + Vector3(side * 0.03, 0.02, 0.115), Vector3(side * 0.35, 1.0, 0.5), 0.075, Color("d9835a"))
		var size := 0.085 if side > 0.0 else 0.055
		m.limb([mouth + Vector3(side * 0.04, -0.03, 0.09), mouth + Vector3(side * 0.09, -0.015, 0.13)], [0.022, 0.024], Color("c86a44"), Color("c86a44"), 1.0, Vector3.UP, 7)
		_claw(m, mouth + Vector3(side * 0.1, -0.02, 0.15), Vector3(-side * 0.45, -0.1, 1.0), Vector3.UP, size, Color("c86a44"), Color("eebf9c"))


static func _starfish(root: Node3D, m: FindMesh) -> void:
	_pool(root, m)
	var hub := Vector3(-0.02, 0.075, 0.03)
	var orange := Color("cf7c42")
	m.lump(hub, Vector3(0.1, 0.045, 0.1), orange, Color("d98d52"), 0.0)
	for i in 5:
		var out := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 5.0 + 0.3)
		var bend := out.rotated(Vector3.UP, 0.32 * sin(i * 2.1 + 0.6))
		var tip := hub + out * 0.17 + bend * 0.17 + Vector3.DOWN * 0.012
		m.limb([hub, hub + out * 0.17, tip], [0.088, 0.072, 0.045, 0.022], orange, Color("dd9a63"), 0.55, Vector3.UP, 11, 14)
		for j in 3:
			var at := hub + out * (0.08 + 0.055 * j) + Vector3.UP * (0.045 - 0.006 * j) + out.cross(Vector3.UP) * 0.014 * (1 if j % 2 else -1)
			m.lump(at, Vector3(0.012, 0.006, 0.012), CREAM, CREAM, 0.0, Basis.IDENTITY, 4)


static func _limpet(root: Node3D, m: FindMesh) -> void:
	var rock := _boulder(root, 0.44)
	var ribs := func(_along: float, around: float) -> Vector2:
		return Vector2(1.0 + 0.035 * cos(TAU * 13.0 * around), 0.0)
	for limpet: Array in [[Vector3(0.05, 0.75, 0.75), 0.15], [Vector3(-0.5, 0.45, 0.85), 0.1], [Vector3(0.62, 0.5, 0.66), 0.085], [Vector3(-0.35, 1.0, 0.1), 0.075]]:
		var seat := _on(rock, limpet[0])
		var size: float = limpet[1]
		m.turned(seat[0] - seat[1] * 0.03, _facing(seat[1]), [Vector2(size * 1.02, 0.0), Vector2(size, 0.02), Vector2(size * 0.72, size * 0.42), Vector2(size * 0.4, size * 0.74), Vector2(size * 0.12, size * 0.92), Vector2(0.0, size * 0.95)],
			[Color("5f5a56"), Color("7d7872"), Color("a39d94"), Color("bdb6aa"), Color("8f8a82"), Color("c9c2b4")], ribs, 52)
	_strap(m, Vector3(-0.42, 0.0, 0.3), Vector3(-0.3, 0.0, 0.52), 0.07)
	_strap(m, Vector3(0.42, 0.0, 0.26), Vector3(0.5, 0.0, 0.48), 0.08)


static func _mermaids_purse(root: Node3D, m: FindMesh) -> void:
	_shingle(root, 4, 0.42)
	var skin := Color("4a3a34")
	var turn := Basis(Vector3.UP, 0.42) * Basis(Vector3.RIGHT, 0.34)
	var at := Vector3(0.0, 0.075, 0.03)
	m.surface(12, 24, func(down: float, around: float) -> Vector3:
		var out := Vector3(sin(PI * down) * cos(TAU * around), cos(PI * down), sin(PI * down) * sin(TAU * around))
		var square := Vector3(signf(out.x) * pow(absf(out.x), 0.55), out.y, signf(out.z) * pow(absf(out.z), 0.6))
		return at + turn * (square * Vector3(0.19, 0.045, 0.115)),
		func(down: float, around: float) -> Color:
			return skin.lightened(0.05 * smoothstep(0.55, 0.0, down)))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			m.limb([at + turn * Vector3(x * 0.13, 0.0, z * 0.08), at + turn * Vector3(x * 0.22, 0.004, z * 0.115), at + turn * Vector3(x * 0.3, 0.02, z * 0.1), at + turn * Vector3(x * 0.355, 0.05, z * 0.05)],
				[0.036, 0.027, 0.017, 0.006], skin, Color("6b564a"), 0.75, turn.y, 8)
	for i in 4:
		_strap(m, Vector3(-0.42 + 0.27 * i, 0.03, -0.24 - 0.06 * (i % 2)), Vector3(-0.3 + 0.22 * i, 0.03, -0.44), 0.1)
	_strap(m, Vector3(-0.4, 0.03, 0.2), Vector3(-0.2, 0.03, 0.36), 0.06)


# --- Goldfinch Prairie ---------------------------------------------------------------------

static func _pasqueflower(m: FindMesh) -> void:
	for i in 26:
		m.leaf(_ring(i, 26, 0.05), i * 2.4, 0.9, 0.1, 0.2 + 0.05 * (i % 3), 0.02, [0.5, 1.0, 0.8, 0.1], Color("8a9c6e").lightened(0.05 * (i % 3)))
	for i in 4:
		var foot := _ring(i, 4, 0.08)
		var top := foot * 2.3 + Vector3.UP * (0.34 + 0.1 * (i % 2))
		_stem(m, foot, top, Color("93a07c"), 0.02)
		# A feathery ruff sits under each flower.
		for j in 12:
			var out := Vector3.RIGHT.rotated(Vector3.UP, TAU * j / 12.0)
			m.petal(top - Vector3.UP * 0.07 + out * 0.01, (out + Vector3.UP * 0.9).normalized(), (Vector3.UP - out).normalized(), 0.1, 0.012, [0.7, 1.0, 0.7, 0.1], Color("a9ab90"), -0.4)
		_bloom(m, top, _tipped(foot, 0.45), 6, 0.17, Color("7e68a8"), GOLD, 0.85, 0.6, 0.2)


static func _compass_plant(m: FindMesh) -> void:
	var stalk := [Vector3.ZERO, Vector3(0.0, 0.5, 0.055), Vector3(0.03, 0.98, 0.0)]
	m.limb(stalk, [0.022, 0.014], LEAF, LEAF, 1.0, Vector3.BACK, 8)
	# The deeply cut leaves all stand edge on, in one line.
	var line := Vector3.RIGHT.rotated(Vector3.UP, 0.7)
	var face := line.cross(Vector3.UP).normalized()
	for i in 5:
		var side := -1.0 if i % 2 else 1.0
		var foot := line * side * 0.03
		var tip := line * side * (0.2 + 0.055 * i) + Vector3.UP * (0.68 - 0.06 * i)
		var spine := [foot, foot.lerp(tip, 0.5) + line * side * 0.06 - Vector3.UP * 0.02, tip]
		m.limb(spine, [0.014, 0.01, 0.004], Color("86a05e"), Color("86a05e"), 1.0, Vector3.UP, 6, 9)
		for j in 7:
			var share := 0.28 + 0.1 * j
			var at := FindMesh._bend(spine, share)
			var along := (FindMesh._bend(spine, share + 0.02) - at).normalized()
			for wing: float in [-1.0, 1.0]:
				var out := (along.cross(face) * wing + along * 0.75).normalized()
				m.petal(at, out, face, 0.17 * sin(PI * clampf(share * 0.85 + 0.12, 0.0, 1.0)) + 0.03, 0.042, [0.8, 1.0, 0.7, 0.1], LEAF.darkened(0.06 * (j % 2)), 0.1)
	for i in 4:
		var at := FindMesh._bend(stalk, (0.56 + 0.14 * i) / 0.98)
		var top := at + Vector3((0.13 if i % 2 else -0.13) * (1.0 - 0.28 * i / 3.0), 0.09, 0.05) if i < 3 else Vector3(0.03, 1.0, 0.03)
		if i < 3:
			_stem(m, at, top, LEAF, 0.013)
		m.lump(top - Vector3(0, 0.0, 0.012), Vector3(0.036, 0.036, 0.03), DARK_LEAF, DARK_LEAF, 0.0, Basis.IDENTITY, 6)
		var look := Vector3(top.x * 1.6, 0.45, 1.0).normalized()
		_rays(m, top, look, 15, 0.125, 0.03, Color("e0ae45"))
		m.crop_part(PlantMesh.DISC, top + look * 0.01, 0.045, Color("b98238"), 0.0, 0.0, 0.0, _facing(look))


static func _bee_nest(root: Node3D, m: FindMesh) -> void:
	var hole := func(x: float, z: float) -> float: return Vector2(x / 0.12, (z - 0.24) / 0.1).length()
	m.ground(Vector2(0.5, 0.46), func(x: float, z: float) -> float:
		var far: float = hole.call(x, z)
		return 0.26 * smoothstep(0.5, 0.0, Vector2(x, z * 1.1).length()) + 0.03 + 0.012 * sin(x * 17.0) * cos(z * 15.0) + 0.03 * smoothstep(0.7, 0.0, absf(far - 1.25)) - 0.13 * smoothstep(1.1, 0.6, far),
		func(x: float, z: float) -> Color: return Color("8d6a45").lerp(Color("6f7f42"), smoothstep(0.1, 0.5, sin(x * 11.0) * cos(z * 9.0 + 1.0) - 0.2)).lerp(INK, smoothstep(1.05, 0.75, hole.call(x, z))), 40, 72)
	for i in 13:
		for k in 6:
			m.leaf(_ring(i, 14, 0.47).rotated(Vector3.UP, -1.6) + Vector3(0.015 * k, 0, 0.0), i * 1.3 + k * 1.05, 1.35 - 0.12 * (k % 3), 0.5 - 0.4 * (k % 2), 0.26 * (0.8 + 0.1 * (k * 3 % 5)), 0.024, [0.7, 1.0, 0.9, 0.6, 0.08], LEAF.darkened(0.07 * (k % 3)), {"healthy": 1.0, "sway": 0.1})
	for spot: Vector3 in [Vector3(0.3, 0.42, 0.2), Vector3(-0.24, 0.5, 0.34)]:
		var bee := preload("res://src/world/visitors.gd").flier(root, true)
		bee.position = spot
		bee.rotation.y = 0.9 + spot.x * 4.0
		bee.scale = Vector3.ONE * 1.25


static func _goldenrod_gall(m: FindMesh) -> void:
	for i in 5:
		var foot := _ring(i, 5, 0.07)
		var top := foot * 2.6 + Vector3.UP * (0.78 + 0.07 * (i % 3))
		var middle := foot.lerp(top, 0.5) + foot.normalized() * 0.02
		var wood := Color("a08a58")
		if i in [0, 3]:
			# The gall is a swelling of the stem itself, so the stem runs into it.
			var swell := []
			for k in 41:
				swell.append(0.0125 - 0.004 * k / 40.0 + 0.05 * exp(-pow((k / 40.0 - 0.36 - 0.03 * i) / 0.052, 2.0)))
			m.limb([foot, middle, top], swell, Color("a9764c"), wood, 1.0, Vector3.UP, 12, 42)
		else:
			m.limb([foot, middle, top], [0.014, 0.012, 0.008], wood, wood, 1.0, Vector3.UP, 6, 8)
		for j in 7:
			var out := Vector3.RIGHT.rotated(Vector3.UP, j * 2.4 + i)
			var at := top - Vector3.UP * (0.03 * j)
			var reach := 0.05 + 0.022 * j
			var spray := [at, at + out * reach * 0.6 + Vector3.UP * 0.04, at + out * reach + Vector3.UP * 0.02]
			var straw := Color("c9a15a").lerp(Color("d9c08a"), 0.5 + 0.5 * sin(i * 3.0 + j))
			m.limb(spray, [0.005, 0.005], wood, wood, 1.0, Vector3.UP, 4, 5)
			for k in 7:
				var tuft := FindMesh._bend(spray, 0.25 + 0.12 * k)
				m.petal(tuft, (out * 0.6 + Vector3.UP + Vector3(sin(k * 3.0), 0, cos(k * 3.0)) * 0.7).normalized(), out, 0.04, 0.024, [0.4, 1.0, 0.8, 0.2], straw, 0.2)
		for j in 5:
			m.leaf(foot.lerp(top, 0.14 + 0.13 * j), i * 1.3 + j * 2.4, 0.5, -1.0, 0.13, 0.026, [0.5, 1.0, 0.8, 0.1], Color("9c8a56").darkened(0.08 * (j % 3)), {"healthy": 0.0})


static func _bluestem(m: FindMesh) -> void:
	var tones := [Color("b5673f"), Color("c98a56"), Color("8e5a44"), Color("b5673f"), Color("bf7a4c")]
	for i in 58:
		var foot := _ring(i, 58, 0.02 + 0.1 * fposmod(i * 0.37, 1.0))
		var tall := 0.42 + 0.5 * fposmod(i * 0.43, 1.0)
		m.leaf(foot, i * 2.4, 1.46 - 0.3 * fposmod(i * 0.61, 1.0), 0.95 - 1.5 * fposmod(i * 0.29, 1.0), tall, 0.022, [0.7, 1.0, 1.0, 0.9, 0.7, 0.4, 0.08], tones[i % 5], {"healthy": 0.0, "sway": 0.1})
	for i in 11:
		var out := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var top := out * (0.1 + 0.035 * (i % 3)) + Vector3.UP * (0.8 + 0.055 * (i * 5 % 4))
		_stem(m, out * 0.03, top, Color("a8603c"), 0.008)
		for j in 9:
			var at := top - Vector3.UP * 0.032 * j - out * 0.004 * j
			var away := Vector3.RIGHT.rotated(Vector3.UP, j * 2.4 + i)
			m.petal(at, (away * 0.8 + Vector3.UP).normalized(), away, 0.042, 0.016, [0.4, 1.0, 0.8, 0.2], Color("e8dcc0"), 0.3)


static func _vole_run(root: Node3D, m: FindMesh) -> void:
	_ground(m, Vector2(0.21, 0.62), 0.012, Color("a78a5c"))
	for i in 16:
		var side := -1.0 if i % 2 else 1.0
		var z := (i / 2 - 4.2) * 0.17
		if i == 14:
			continue # Leave a view in at the end of the tunnel.
		for k in 6:
			m.leaf(Vector3(side * (0.27 + 0.012 * k), 0, z + 0.02 * (k - 2.5)), i * 1.3 + k * 1.05, 1.35 - 0.12 * (k % 3), 0.5 - 0.4 * (k % 2), 0.44 * (0.8 + 0.1 * (k * 3 % 5)), 0.024, [0.7, 1.0, 0.9, 0.6, 0.08], Color("a8935a").darkened(0.08 * (k % 3)), {"healthy": 0.0, "sway": 0.1})
	_vole(m, Vector3(0.0, 0.1, 0.3))


static func _flicker_feather(root: Node3D, m: FindMesh) -> void:
	_litter(root, 3, 0.3)
	var gold := Color("e0ae45")
	_feather(m, Vector3(-0.32, 0.05, 0.24), Vector3(0.62, 0.4, -0.42), Vector3(-0.1, 0.72, 0.68), 0.86, gold, func(along: float, across: float) -> Color:
		# Pale bars notch the dark vane from each edge.
		var bar := smoothstep(0.35, 0.6, sin(along * 34.0)) * smoothstep(0.35, 0.6, absf(across)) * smoothstep(0.92, 0.8, along)
		return Color("5b4a44").lerp(Color("d9c9a6"), bar))
	# A second one lies underside up, and is yellow all over.
	_feather(m, Vector3(0.1, 0.04, 0.4), Vector3(0.8, 0.14, 0.1), Vector3(-0.1, 1.0, 0.3), 0.42, gold.darkened(0.08), func(along: float, _across: float) -> Color:
		return Color("e6c266").lerp(Color("6a564a"), smoothstep(0.72, 0.95, along)))


static func _sea_lily(root: Node3D, m: FindMesh) -> void:
	var rock := _boulder(root, 0.36, Color("e6dcc4"))
	# Two stems lie half sunk in the face of the stone.
	for stem: Array in [[Vector3(-0.42, 0.42, 0.8), Vector3(0.55, 0.62, 0.72), 13, 0.05], [Vector3(-0.35, 0.95, 0.35), Vector3(0.5, 0.95, 0.25), 9, 0.036]]:
		var count: int = stem[2]
		for i in count:
			var share := i / float(count - 1)
			var seat := _on(rock, stem[0].lerp(stem[1], share) + Vector3.UP * 0.12 * sin(PI * share))
			var next := _on(rock, stem[0].lerp(stem[1], share + 0.04) + Vector3.UP * 0.12 * sin(PI * (share + 0.04)))
			_bead(m, seat[0] - seat[1] * stem[3] * 0.25, (next[0] - seat[0]).normalized(), stem[3] * (1.0 - 0.18 * share), 0.036, i)
	for loose: Array in [[Vector3(0.42, 0.03, 0.3), 0.075], [Vector3(-0.38, 0.03, 0.36), 0.065], [Vector3(0.24, 0.025, 0.47), 0.05]]:
		_bead(m, loose[0] - Vector3.UP * 0.012, Vector3(0.12, 1.0, 0.25).normalized(), loose[1] * 0.8, 0.028, 0)


# --- Mossy Hollow --------------------------------------------------------------------------

static func _wood_anemone(m: FindMesh) -> void:
	_cushion(m, DARK_LEAF, 0.36, 26, 0.14, 0.05)
	for i in 8:
		var foot := _ring(i, 8, 0.28 * (0.4 + 0.6 * (i % 2)))
		var tall := 0.3 + 0.05 * (i % 3)
		var top := foot * 1.2 + Vector3.UP * tall
		_stem(m, foot, top, Color("8a7a58"), 0.011)
		# Three cut leaves ring the stem partway up.
		var collar := foot * 1.12 + Vector3.UP * tall * 0.6
		for j in 3:
			for k in 3:
				m.leaf(collar, TAU * j / 3.0 + i + (k - 1) * 0.42, 0.45, -0.35, 0.13 - 0.025 * absf(k - 1), 0.044, [0.25, 0.8, 1.0, 0.6, 0.05], LEAF, {"cup": 0.2})
		if i in [2, 5]:
			var side := foot.normalized()
			m.limb([top, top + side * 0.02 + Vector3.UP * 0.02, top + side * 0.05], [0.009, 0.007], Color("8a7a58"), Color("8a7a58"), 1.0, Vector3.UP, 5)
			m.lump(top + side * 0.055 - Vector3.UP * 0.035, Vector3(0.03, 0.045, 0.03), Color("d9b3bd"), CREAM, 0.04, Basis.IDENTITY, 7)
		else:
			_bloom(m, top, _tipped(foot, 0.35), 6 + i % 2, 0.125, CREAM, Color("d9b84f"), 0.2, 0.48, 0.2)


static func _elf_cup(root: Node3D, m: FindMesh) -> void:
	var branch := _branch(root, m)
	for cup: Array in [[-0.4, 0.3, 0.085], [-0.29, 0.5, 0.11], [-0.2, 0.15, 0.07], [0.02, 0.55, 0.1], [0.19, 0.25, 0.075], [0.33, 0.45, 0.085]]:
		var seat := _on_branch(branch, cup[0], cup[1])
		var size: float = cup[2] * 0.86
		var wave := func(along: float, around: float) -> Vector2:
			var rim := smoothstep(0.25, 0.5, along) * smoothstep(1.0, 0.6, along)
			return Vector2(1.0 + 0.03 * rim * sin(TAU * around * 2.0 + size * 90.0), 0.004 * rim * sin(TAU * around * 3.0))
		m.turned(seat, _facing(Vector3(cup[0] * 0.5, 1.0, 0.55).normalized()), [Vector2(0.0, -0.02), Vector2(size * 0.22, 0.0), Vector2(size * 0.62, size * 0.32), Vector2(size * 0.94, size * 0.72), Vector2(size, size * 0.98), Vector2(size * 0.9, size * 0.95), Vector2(size * 0.72, size * 0.55), Vector2(size * 0.4, size * 0.3), Vector2(0.0, size * 0.24)],
			[Color("d9a48e"), Color("d9a48e"), Color("dba994"), Color("e0b39f"), Color("e6bfae"), Color("c8473a"), Color("b8402f"), Color("a83629"), Color("9c3226")], wave)


static func _chanterelle(m: FindMesh) -> void:
	_moss(m, 0.4)
	for i in 4:
		var foot := _ring(i, 4, 0.22) + Vector3.UP * 0.05
		var size := 0.165 - 0.026 * (i % 3)
		var turn := _facing(Vector3(0.2 * cos(i * 2.0), 1.0, -0.22 + 0.1 * sin(i * 2.0)).normalized())
		var wave := func(along: float, around: float) -> Vector2:
			var rim := smoothstep(0.35, 0.72, along)
			return Vector2(1.0 + rim * (0.09 * sin(TAU * around * 3.0 + i) + 0.05 * sin(TAU * around * 5.0 + i * 2.0)), size * 0.16 * rim * smoothstep(1.0, 0.75, along) * sin(TAU * around * 4.0 + i))
		var profile := []
		for spot: Vector2 in [Vector2(0.0, 0.0), Vector2(0.2, 0.02), Vector2(0.22, 0.5), Vector2(0.36, 0.95), Vector2(0.7, 1.35), Vector2(1.02, 1.56), Vector2(1.0, 1.64), Vector2(0.7, 1.52), Vector2(0.35, 1.3), Vector2(0.0, 1.18)]:
			profile.append(spot * size)
		m.turned(foot, turn, profile, [Color("e8cf94"), Color("e4bd6a"), Color("ddaa4c"), Color("d9a03c"), Color("d39836"), Color("dda03c"), Color("e4ab48"), Color("dda03c"), Color("cf9234"), Color("c4852e")], wave, 34)
		# The ridges run down the stem and fork towards the rim.
		for j in 16:
			var out := Vector3.RIGHT.rotated(Vector3.UP, TAU * j / 16.0)
			var side := out.cross(Vector3.UP) * 0.05 * (1 if j % 2 else -1)
			m.limb([foot + turn * ((out * 0.23 + Vector3.UP * 0.55) * size), foot + turn * ((out * 0.4 + Vector3.UP * 0.94) * size), foot + turn * ((out * 0.93 + side + Vector3.UP * 1.45) * size)],
				[size * 0.016, size * 0.034, size * 0.022], Color("c98c34"), Color("c98c34"), 1.0, Vector3.UP, 5, 6)


static func _fly_agaric(root: Node3D, m: FindMesh) -> void:
	_moss(m, 0.24, Vector3(-0.02, 0.0, 0.08))
	for mushroom: Array in [[Vector3(-0.1, 0, 0), 0.72, 5.0], [Vector3(0.31, 0, 0.12), 0.42, -9.0]]:
		var size: float = mushroom[1]
		var turn := Vector3(0, 40.0 * size, mushroom[2])
		GardenKit.part(root, CAP_STEM, GardenKit.Finish.BOTANICAL, Color.WHITE, mushroom[0], turn, Vector3.ONE * size)
		var cap := GardenKit.part(root, CAP, GardenKit.Finish.BOTANICAL, Color("b06a62"), mushroom[0], turn, Vector3.ONE * size)
		var ring := 0
		for tilt: float in [0.16, 0.62, 1.05, 1.4]:
			var count: int = [1, 5, 9, 11][ring]
			for i in count:
				var wide := TAU * i / count + tilt * 5.0 + 0.2 * sin(i * 2.7)
				var seat := _on(cap, Vector3(sin(tilt) * cos(wide), cos(tilt), sin(tilt) * sin(wide)))
				var wart := size * (0.045 - 0.007 * ring + 0.009 * sin(i * 3.1))
				m.lump(seat[0], Vector3(wart, wart * 0.42, wart * 0.8), CREAM, CREAM, 0.2, _facing(seat[1]) * Basis(Vector3.UP, i * 1.7), 6)
			ring += 1


static func _turkey_tail(root: Node3D, m: FindMesh) -> void:
	var trunk := GardenKit.part(root, LOG, GardenKit.Finish.BARK, Color.WHITE, Vector3.ZERO, Vector3(0, 90, 0), Vector3(0.21, 0.21, 0.23))
	var box := trunk.mesh.get_aabb()
	trunk.position.y = -box.position.y * 0.21 - 0.085
	var bands := [Color("6b4a38"), Color("6b4a38"), Color("a9764c"), Color("a9764c"), Color("7d8585"), Color("6f7678"), Color("8a5f45"), Color("b98a60"), Color("a88a68"), Color("c4b496")]
	for fan: Array in [[-0.42, 0.62, 0.17], [-0.24, 0.72, 0.23], [-0.33, 0.36, 0.22], [-0.1, 0.44, 0.17], [0.14, 0.3, 0.14], [0.27, 0.66, 0.25], [0.44, 0.42, 0.19], [0.46, 0.76, 0.13]]:
		var size: float = fan[2]
		var tall := box.size.y * 0.21
		var seat := _ray(trunk, Vector3(fan[0], tall * fan[1], 1.0), Vector3(0, 0, -1))
		var tilt := 0.3 + 0.08 * sin(fan[0] * 30.0)
		m.surface(9, 22, func(out: float, around: float) -> Vector3:
			var angle := PI * (0.02 + 0.96 * around)
			var reach := size * out * (1.0 + 0.07 * sin(angle * 5.0 + fan[0] * 40.0) * out)
			var lift := 0.013 * out * out * sin(angle * 6.0 + fan[0] * 25.0) + 0.02 * out
			return seat + Vector3(cos(angle) * reach, lift - sin(angle) * reach * tilt + 0.02, sin(angle) * reach * 0.92 - 0.02),
			func(out: float, _around: float) -> Color: return bands[roundi(out * 9.0)], false)


static func _red_eft(m: FindMesh) -> void:
	_moss(m, 0.38)
	var high := 0.118
	var orange := Color("d06a38")
	m.limb([Vector3(-0.36, high + 0.015, 0.11), Vector3(-0.27, high + 0.022, 0.09), Vector3(-0.18, high + 0.01, 0.06), Vector3(-0.02, high, 0.09), Vector3(0.12, high - 0.005, 0.05), Vector3(0.24, high - 0.02, -0.05), Vector3(0.33, high - 0.03, -0.17), Vector3(0.3, high - 0.03, -0.27)],
		[0.026, 0.05, 0.052, 0.038, 0.05, 0.054, 0.052, 0.04, 0.032, 0.025, 0.018, 0.012, 0.005], orange, Color("c85f33"), 0.82, Vector3.UP, 12, 40)
	for side: float in [-1.0, 1.0]:
		m.lump(Vector3(-0.315, high + 0.05, 0.1 + side * 0.036), Vector3.ONE * 0.013, INK, INK, 0.0, Basis.IDENTITY, 6)
		for leg: Array in [[Vector3(-0.15, high - 0.005, 0.065), -0.06], [Vector3(0.1, high - 0.01, 0.055), 0.05]]:
			var hip: Vector3 = leg[0] + Vector3(0, 0, side * 0.03)
			var knee := hip + Vector3(leg[1] * -0.4, 0.01, side * 0.075)
			var foot := knee + Vector3(leg[1], -0.05, side * 0.03)
			m.limb([hip, knee, foot], [0.02, 0.016, 0.011], orange, orange, 1.0, Vector3.UP, 7)
			for toe in 3:
				m.limb([foot, foot + Vector3(leg[1] * 0.3 + (toe - 1) * 0.02, -0.004, side * 0.028)], [0.007, 0.004], orange, orange, 1.0, Vector3.UP, 5)
		for j in 4:
			var x := -0.16 + 0.085 * j
			var at := Vector3(x, high + 0.036, 0.075 + 0.012 * sin(j * 2.0) + side * 0.022)
			m.lump(at, Vector3(0.015, 0.0025, 0.015), Color("7d3428"), Color("7d3428"), 0.0, Basis(Vector3.RIGHT, side * 0.5), 6)
			m.lump(at + Vector3(0, 0.003, side * 0.001), Vector3(0.009, 0.0025, 0.009), Color("c8473a"), Color("c8473a"), 0.0, Basis(Vector3.RIGHT, side * 0.5), 6)


static func _owl_pellet(root: Node3D, m: FindMesh) -> void:
	_litter(root, 5, 0.36)
	var turn := Basis(Vector3.UP, 0.3)
	var at := Vector3(0.0, 0.115, 0.0)
	var felt := Color("7a6c5c")
	m.lump(at, Vector3(0.25, 0.115, 0.13), felt.darkened(0.08), felt.lightened(0.1), 0.16, turn, 14)
	# Tufts of fur break up the outline.
	for i in 110:
		var tilt := 0.05 + 1.5 * fposmod(i * 0.37, 1.0)
		var out := Vector3(sin(tilt) * cos(i * 2.4), cos(tilt), sin(tilt) * sin(i * 2.4))
		if out.z > 0.45 and out.y < 0.75:
			continue
		m.petal(at + turn * (out * Vector3(0.25, 0.116, 0.132)), turn * (out * 0.35 + Vector3(0.9, 0.0, 0.3)).normalized(), turn * out, 0.05, 0.03, [0.6, 1.0, 0.8, 0.3], felt.lightened(0.1 * (i % 3) - 0.06), -0.3)
	# One side has come open: a hollow with a little skull in it, seen from the side.
	m.lump(at + turn * Vector3(0.01, 0.02, 0.085), Vector3(0.16, 0.075, 0.05), Color("4c443f"), Color("4c443f"), 0.12, turn)
	var skull := at + turn * Vector3(0.1, 0.03, 0.125)
	m.limb([skull + turn * Vector3(0.05, 0.01, 0), skull, skull + turn * Vector3(-0.055, -0.012, 0.004), skull + turn * Vector3(-0.1, -0.026, 0.006)], [0.025, 0.046, 0.046, 0.034, 0.022, 0.015], BONE, BONE, 0.9, Vector3.UP, 11, 18)
	m.lump(skull + turn * Vector3(-0.025, 0.006, 0.037), Vector3(0.011, 0.009, 0.006), Color("6a5a50"), INK, 0.0, turn, 7)
	m.lump(skull + turn * Vector3(-0.108, -0.024, 0.014), Vector3(0.006, 0.006, 0.006), INK, INK, 0.0, turn, 5)
	m.limb([skull + turn * Vector3(-0.1, -0.035, 0.01), skull + turn * Vector3(-0.108, -0.055, 0.01), skull + turn * Vector3(-0.095, -0.066, 0.01)], [0.007, 0.003], Color("d9a45a"), Color("e8c890"), 1.0, Vector3.UP, 5)
	m.limb([at + turn * Vector3(0.16, -0.03, 0.12), at + turn * Vector3(0.1, -0.055, 0.145), at + turn * Vector3(0.02, -0.06, 0.15), at + turn * Vector3(-0.01, -0.05, 0.15)], [0.02, 0.012, 0.009, 0.006], BONE, BONE, 0.7, Vector3.UP, 7)
	for bone: Array in [[Vector3(-0.03, 0.07, 0.115), Vector3(-0.09, 0.075, 0.13), Vector3(-0.16, 0.04, 0.12)], [Vector3(-0.03, 0.025, 0.14), Vector3(-0.09, 0.02, 0.15), Vector3(-0.17, -0.02, 0.13)], [Vector3(0.24, -0.09, 0.2), Vector3(0.16, -0.1, 0.25), Vector3(0.07, -0.095, 0.24)]]:
		m.limb([at + turn * bone[0], at + turn * bone[1], at + turn * bone[2]], [0.014, 0.007, 0.007, 0.007, 0.013], BONE, BONE, 1.0, Vector3.UP, 7, 14)


static func _antler(m: FindMesh) -> void:
	_moss(m, 0.26, Vector3(-0.1, 0.0, -0.26))
	var horn := Color("8f6a48")
	var point := Color("e4d3b0")
	# It rests on its brow point, its middle and one of its top points.
	var beam := [Vector3(-0.56, 0.07, 0.16), Vector3(-0.36, 0.13, 0.05), Vector3(-0.08, 0.14, -0.02), Vector3(0.2, 0.2, -0.02), Vector3(0.42, 0.34, 0.06), Vector3(0.5, 0.52, 0.16)]
	m.limb(beam, [0.05, 0.055, 0.05, 0.045, 0.04, 0.032, 0.022, 0.006], horn, point, 1.0, Vector3.UP, 11, 30)
	m.limb([beam[0] + Vector3(-0.012, 0.0, 0.004), beam[0] + Vector3(0.022, 0.006, -0.01)], [0.072, 0.076, 0.068], horn.darkened(0.15), horn, 1.0, Vector3.UP, 13)
	for i in 9:
		var out := Vector3(0.1, cos(TAU * i / 9.0), sin(TAU * i / 9.0))
		m.lump(beam[0] + out * 0.068, Vector3.ONE * 0.018, horn.lightened(0.08), horn, 0.1, Basis.IDENTITY, 5)
	for tine: Array in [[0.1, Vector3(0.05, 0.05, 0.19), Vector3(-0.06, 0.27, 0.34), 0.036], [0.27, Vector3(0.05, 0.13, 0.14), Vector3(-0.06, 0.36, 0.2), 0.03], [0.53, Vector3(0.05, 0.2, 0.1), Vector3(-0.09, 0.47, 0.1), 0.035], [0.79, Vector3(0.0, 0.16, -0.1), Vector3(-0.12, 0.35, -0.08), 0.03]]:
		var foot := FindMesh._bend(beam, tine[0])
		m.limb([foot, foot + tine[1], foot + tine[2]], [tine[3], tine[3] * 0.85, tine[3] * 0.6, 0.005], horn.lightened(0.06), point, 1.0, Vector3.UP, 9, 14)


static func _yellow_brain(root: Node3D, m: FindMesh) -> void:
	var branch := _branch(root, m)
	var hub := _on_branch(branch, 0.02, 0.6) + Vector3(0, 0.0, 0.02)
	var crease := func(out: Vector3) -> float:
		var wave := sin(out.x * 7.0 + 2.2 * sin(out.z * 5.0 + 1.0) + 1.6 * sin(out.y * 6.0 + out.x * 3.0))
		return sqrt(absf(wave))
	var way := func(down: float, around: float) -> Vector3: return Vector3(sin(PI * down) * cos(TAU * around), cos(PI * down), sin(PI * down) * sin(TAU * around))
	m.surface(44, 72, func(down: float, around: float) -> Vector3:
		var out: Vector3 = way.call(down, around)
		return hub + out * Vector3(0.175, 0.12, 0.13) * (0.7 + 0.34 * crease.call(out) + 0.12 * sin(out.x * 5.0 + out.z * 4.0)),
		func(down: float, around: float) -> Color: return Color("9c6a26").lerp(Color("d9a23c"), smoothstep(0.15, 0.7, crease.call(way.call(down, around)))))


# --- Alpine Meadow -------------------------------------------------------------------------

static func _gentian(m: FindMesh) -> void:
	_cushion(m, DARK_LEAF, 0.26, 40, 0.11, 0.036)
	for i in 6:
		var foot := _ring(i, 6, 0.15 * (0.55 + 0.45 * (i % 2)))
		var top := foot * 1.25 + Vector3.UP * (0.2 + 0.035 * (i % 3))
		var face := _tipped(foot, 0.4)
		m.limb([foot, top - face * 0.1, top], [0.018, 0.022, 0.026, 0.03], Color("5a7550"), Color("3d5596"), 1.0, Vector3.UP, 9, 9)
		_bloom(m, top, face, 5, 0.13, Color("2f4fa8"), Color("e6e8ee"), 0.08, 0.56, 0.13)


static func _edelweiss(root: Node3D, m: FindMesh) -> void:
	_granite(root, 0.23, Vector3(-0.24, 0, -0.2))
	var wool := Color("9aa58c")
	for i in 22:
		m.leaf(_ring(i, 22, 0.08 * (i % 3) / 2.0), i * 2.4, 0.8, 0.0, 0.17, 0.026, [0.5, 1.0, 0.8, 0.1], wool.darkened(0.06 * (i % 3)))
	for i in 4:
		var foot := _ring(i, 4, 0.11)
		var top := foot * 1.5 + Vector3.UP * (0.31 + 0.07 * (i % 2))
		_stem(m, foot, top, wool, 0.015)
		for j in 4:
			m.leaf(foot.lerp(top, 0.3 + 0.15 * j), j * 2.4 + i, 0.8, 0.3, 0.08, 0.02, [0.6, 1.0, 0.7, 0.1], wool)
		var face := _tipped(foot, 0.5)
		var turn := _facing(face)
		for j in 9:
			var ray := turn * Vector3.RIGHT.rotated(Vector3.UP, TAU * j / 9.0 + 0.12 * sin(j * 2.3))
			var cup := 0.12 + 0.1 * sin(j * 1.7)
			m.petal(top + ray * 0.012, (ray * cos(cup) + face * sin(cup)).normalized(), (face * cos(cup) - ray * sin(cup)).normalized(), 0.15 - 0.045 * (j % 2) + 0.015 * sin(j * 4.1), 0.046, [0.55, 0.95, 1.0, 0.66, 0.08], Color("e4e2d2"), 0.25, {"cup": 0.3, "tip": Color("f0eee2")})
		for j in 6:
			var out := Vector3.ZERO if j == 0 else turn * _ring(j, 5, 0.033)
			m.lump(top + face * 0.014 + out, Vector3(0.018, 0.014, 0.018), Color("c9b765"), Color("dccb84"), 0.1, turn, 6)


static func _moss_campion(m: FindMesh) -> void:
	m.lump(Vector3(0, -0.02, 0), Vector3(0.45, 0.27, 0.4), DARK_LEAF.darkened(0.12), DARK_LEAF, 0.06, Basis.IDENTITY, 14)
	for i in 420:
		var tilt := 0.05 + 1.5 * sqrt(i / 420.0)
		var out := Vector3(sin(tilt) * cos(i * 2.4), cos(tilt), sin(tilt) * sin(i * 2.4))
		m.petal(out * Vector3(0.455, 0.275, 0.405) - Vector3.UP * 0.02, (out * 0.35 + out.cross(Vector3(sin(i * 1.7), 0.3, cos(i * 1.7))).normalized()).normalized(), out, 0.06, 0.022, [0.7, 1.0, 0.7, 0.1], DARK_LEAF.lerp(LEAF, 0.35 * (i % 3)), 0.2, {"healthy": 1.0})
	for i in 60:
		var tilt := 0.12 + 1.2 * sqrt(i / 60.0)
		var out := Vector3(sin(tilt) * cos(i * 2.4), cos(tilt), sin(tilt) * sin(i * 2.4))
		_bloom(m, out * Vector3(0.485, 0.305, 0.435), (out + Vector3.UP * 0.4).normalized(), 5, 0.052, Color("d9749e") if i % 3 else Color("e8a0be"), CREAM, 0.1, 0.62, 0.17)


static func _haypile(root: Node3D, m: FindMesh) -> void:
	_granite(root, 0.34, Vector3(-0.33, 0, -0.24))
	_granite(root, 0.26, Vector3(0.36, 0, -0.22))
	m.lump(Vector3(0.0, 0.04, -0.02), Vector3(0.28, 0.17, 0.24), Color("a88c4c"), Color("b99c58"), 0.03)
	var dried := [Color("cdb268"), Color("a3a45c"), Color("bd9850"), Color("8f9a58")]
	for i in 220:
		var tilt := 1.6 * sqrt(fposmod(i * 0.381, 1.0))
		var out := Vector3(sin(tilt) * cos(i * 2.4), cos(tilt), sin(tilt) * sin(i * 2.4))
		var across := out.cross(Vector3(sin(i * 1.9), 0.25, cos(i * 1.9))).normalized()
		var at := out * Vector3(0.31, 0.2, 0.27) + Vector3(0, 0.04, -0.02)
		m.petal(at - across * 0.12, (across + out * 0.24).normalized(), out, 0.24, 0.016, [0.5, 1.0, 1.0, 0.8, 0.2], dried[i % 4], 0.55 + 0.25 * sin(i * 1.1))
	for i in 5:
		var at := _ring(i, 5, 0.13) + Vector3(0, 0.23, 0.0)
		_bloom(m, at, _tipped(_ring(i, 5, 1.0), 0.6), 6, 0.055, [Color("c98aa6"), Color("8f7cb0"), Color("d9b04e")][i % 3], GOLD, 0.35, 0.46, 0.2)
	_pika(m, Vector3(0.05, 0.0, 0.33))


static func _ptarmigan(root: Node3D, m: FindMesh) -> void:
	_shingle(root, 3, 0.4, Color("f0f2ff"))
	var white := func(along: float, _across: float) -> Color:
		return Color("a8a59c").lerp(Color("c4c0b5"), smoothstep(0.1, 0.5, along))
	_feather(m, Vector3(-0.3, 0.06, 0.2), Vector3(0.62, 0.36, -0.36), Vector3(-0.1, 0.76, 0.64), 0.82, Color("cfc4ae"), white)
	_feather(m, Vector3(0.02, 0.05, 0.4), Vector3(0.8, 0.12, 0.06), Vector3(0.0, 1.0, 0.35), 0.34, Color("cfc4ae"), white)


static func _crystal(root: Node3D, m: FindMesh) -> void:
	var rock := _granite(root, 0.24)
	for spike: Array in [[Vector3(0.0, 1.0, 0.0), 0.6, 0.078, 0.05], [Vector3(-0.6, 0.8, 0.25), 0.4, 0.06, 0.4], [Vector3(0.6, 0.8, 0.2), 0.46, 0.066, 0.42], [Vector3(0.1, 0.7, 0.75), 0.27, 0.05, 0.6],
			[Vector3(-0.35, 0.8, 0.62), 0.17, 0.032, 0.6], [Vector3(0.46, 0.6, 0.6), 0.15, 0.03, 0.7], [Vector3(-0.8, 0.45, 0.45), 0.13, 0.028, 0.8], [Vector3(0.24, 0.95, -0.3), 0.3, 0.045, 0.4]]:
		var seat := _on(rock, spike[0])
		var up: Vector3 = Vector3.UP.slerp(spike[0].normalized(), spike[3])
		_quartz(m, seat[0] - up * 0.04, up, spike[1], spike[2])


static func _ammonite(root: Node3D, m: FindMesh) -> void:
	var rock := _granite(root, 0.42)
	var seat := _ray(rock, Vector3(0.04, 0.33, 2.0), Vector3(0, 0, -1))
	var face := Vector3(0.0, 0.42, 1.0).normalized()
	var turn := _facing(face)
	# The stone has split to show the shell, which lies half sunk in it.
	m.lump(seat - face * 0.05, Vector3(0.235, 0.06, 0.235), Color("5f6474"), Color("6a7082"), 0.1, turn, 12)
	var coil := []
	var thick := []
	for i in 97:
		var t := i / 96.0
		var angle := t * TAU * 3.1
		var out := 0.015 + 0.165 * pow(t, 1.35)
		coil.append(seat + turn * Vector3(cos(angle) * out, 0.03 + 0.012 * (1.0 - t), sin(angle) * out))
		var rib := 0.5 + 0.5 * sin(angle * 11.0) if t > 0.3 else 0.5
		thick.append((0.009 + 0.046 * pow(t, 1.25)) * (0.74 + 0.34 * rib))
	m.limb(coil, thick, Color("a8835e"), Color("8e6b4c"), 0.85, face, 10, 288)


static func _hare_tracks(m: FindMesh) -> void:
	# Big hind feet land ahead of the small front ones, a leap apart.
	var prints := []
	for leap in 2:
		var z := 0.48 - leap * 0.74
		prints.append_array([[Vector2(-0.13, z - 0.2), Vector2(0.062, 0.135)], [Vector2(0.14, z - 0.24), Vector2(0.062, 0.135)], [Vector2(-0.02, z + 0.03), Vector2(0.045, 0.06)], [Vector2(0.05, z + 0.19), Vector2(0.045, 0.06)]])
	var depth := func(x: float, z: float) -> float:
		var sunk := 0.0
		for print: Array in prints:
			var off: Vector2 = (Vector2(x, z) - print[0]) / print[1]
			sunk = maxf(sunk, smoothstep(1.25, 0.6, off.length()))
		return sunk
	m.ground(Vector2(0.5, 1.06), func(x: float, z: float) -> float:
		return 0.05 + 0.012 * sin(x * 7.0 + z * 4.0) - 0.034 * depth.call(x, z),
		func(x: float, z: float) -> Color: return Color("c8bfc8").lerp(Color("8a8aa8"), 0.85 * depth.call(x, z)), 44, 88, 0.16)


static func _map_lichen(root: Node3D, m: FindMesh) -> void:
	var rock := _granite(root, 0.44)
	for i in 11:
		var spot: Vector3 = [Vector3(-0.1, 0.62, 0.8), Vector3(0.28, 0.72, 0.62), Vector3(0.16, 0.34, 0.95), Vector3(-0.42, 0.42, 0.8), Vector3(-0.38, 0.85, 0.42), Vector3(0.52, 0.36, 0.75),
			Vector3(0.05, 0.98, 0.35), Vector3(0.58, 0.72, 0.3), Vector3(-0.2, 0.18, 0.96), Vector3(-0.7, 0.55, 0.42), Vector3(0.36, 0.1, 0.92)][i]
		var size := 0.33 - 0.014 * i
		var across := spot.cross(Vector3.UP).normalized()
		var over := across.cross(spot.normalized())
		var tone := Color("8a9040") if i % 2 else Color("98984e")
		m.surface(6, 26, func(out: float, around: float) -> Vector3:
			var angle := TAU * around
			var reach := size * out * (1.0 + 0.16 * sin(angle * 3.0 + i) + 0.1 * sin(angle * 5.0 + i * 2.0))
			var seat := _on(rock, spot.normalized() + (across * cos(angle) + over * sin(angle)) * reach)
			return seat[0] + seat[1] * (0.007 - 0.012 * smoothstep(0.84, 1.0, out) + 0.0015 * (i % 4)),
			func(out: float, _around: float) -> Color: return Color("3e3230") if out > 0.8 else tone)
		for j in 14:
			var angle := j * 2.4 + i
			var seat := _on(rock, spot.normalized() + (across * cos(angle) + over * sin(angle)) * size * 0.7 * sqrt(j / 14.0))
			m.lump(seat[0] + seat[1] * 0.006, Vector3(0.006 + 0.002 * (j % 3), 0.003, 0.006), Color("3e3230"), Color("3e3230"), 0.1, _facing(seat[1]), 5)


static func _pink_snow(root: Node3D, m: FindMesh) -> void:
	m.ground(Vector2(0.62, 0.46), func(x: float, z: float) -> float:
		return 0.075 + 0.022 * sin(x * 8.0 + 0.6) * cos(z * 7.0) - 0.05 * (x * x + z * z),
		func(x: float, z: float) -> Color:
			var wander := 0.09 * sin(x * 13.0 + z * 5.0) + 0.06 * sin(z * 17.0 - x * 6.0)
			var blush := smoothstep(0.42, 0.1, Vector2((x + 0.04) * 0.85, z * 1.25 - 0.03).length() + wander)
			return Color("b7c1cd").lerp(Color("c98088"), blush), 24, 64, 0.17)
	_granite(root, 0.2, Vector3(0.5, 0, 0.2))
	_granite(root, 0.12, Vector3(-0.52, 0, -0.18))


# --- Tropical Garden -----------------------------------------------------------------------

static func _vanilla_flower(m: FindMesh) -> void:
	m.limb([Vector3(0, -0.02, -0.02), Vector3(0.015, 0.5, -0.03), Vector3(-0.01, 1.0, -0.02)], [0.062, 0.056, 0.058, 0.05], Color("7a5238"), Color("96694a"), 1.0, Vector3.BACK, 12, 14)
	var vine := []
	for i in 13:
		var turn := i * 0.62 + 0.5
		vine.append(Vector3(0.078 * sin(turn), 0.03 + 0.077 * i, 0.078 * cos(turn) - 0.02))
	m.limb(vine, [0.017, 0.017, 0.015, 0.009], LEAF, Color("86a05e"), 1.0, Vector3.UP, 7, 44)
	var leaf_shape: Array[float] = [0.3, 0.8, 1.0, 0.92, 0.6, 0.06]
	for i in 7:
		var at: Vector3 = vine[1 + i * 11 / 7]
		var side := -1.0 if i % 2 else 1.0
		m.petal(at, Vector3(side, 0.45 + 0.2 * sin(i * 2.0), 0.25).normalized(), Vector3(0.0, 0.5, 1.0).normalized(), 0.25, 0.1, leaf_shape, DARK_LEAF if i % 3 else LEAF, 0.7, {"cup": 0.3, "healthy": 1.0, "sway": 0.02, "flop": 0.0})
	var hub := Vector3(0.03, 0.62, 0.15)
	_stem(m, Vector3(0.02, 0.55, 0.05), hub - Vector3(0, 0, 0.03), LEAF, 0.014)
	var face := Vector3(0.0, 0.15, 1.0).normalized()
	_bloom(m, hub, face, 5, 0.19, Color("dde0a8"), Color("dde0a8"), 0.35, 0.27, 0.0)
	# The lip is a ruffled trumpet.
	m.turned(hub, _facing(face), [Vector2(0.02, 0.0), Vector2(0.03, 0.05), Vector2(0.042, 0.1), Vector2(0.066, 0.14), Vector2(0.058, 0.138), Vector2(0.036, 0.1), Vector2(0.02, 0.05), Vector2(0.0, 0.03)],
		[Color("dcd690"), Color("e4d880"), Color("ecd978"), Color("e4e0ae"), Color("d9d28c"), Color("c9c070"), Color("b5ad5a"), Color("9c9a48")], func(along: float, around: float) -> Vector2:
			var rim := smoothstep(0.2, 0.43, along) * smoothstep(0.75, 0.5, along)
			return Vector2(1.0 + 0.12 * rim * sin(TAU * around * 7.0), 0.01 * rim * cos(TAU * around * 7.0)), 42)
	# Long green pods hang from a flower that has finished.
	var spent := Vector3(-0.07, 0.42, 0.06)
	m.lump(spent, Vector3(0.024, 0.02, 0.024), LEAF, LEAF, 0.1, Basis.IDENTITY, 6)
	for i in 3:
		m.limb([spent, spent + Vector3(-0.04 + 0.035 * i, -0.07, 0.05), spent + Vector3(-0.05 + 0.045 * i, -0.24 - 0.02 * i, 0.055)], [0.007, 0.013, 0.014, 0.006], Color("86a05e"), Color("6f8f4a"), 1.0, Vector3.BACK, 7)


static func _coconut(m: FindMesh) -> void:
	var husk := Color("8a6545")
	var turn := Basis(Vector3.BACK, 1.2) * Basis(Vector3.UP, 0.4)
	m.surface(16, 30, func(down: float, around: float) -> Vector3:
		var out := Vector3(sin(PI * down) * cos(TAU * around), cos(PI * down), sin(PI * down) * sin(TAU * around))
		var corner := 1.0 + 0.09 * cos(TAU * 3.0 * around)
		return Vector3(0, 0.17, 0) + turn * (out * Vector3(0.215 * corner, 0.255 - 0.03 * signf(out.y), 0.215 * corner)),
		func(down: float, around: float) -> Color:
			return husk.lerp(Color("b08a5c"), 0.35 + 0.35 * sin(TAU * around * 15.0 + 2.0 * sin(down * 9.0))).darkened(0.18 * smoothstep(0.25, 0.0, down)))
	# One shoot, with its leaves still folded together at the foot.
	var bud := Vector3(-0.2, 0.25, 0.02)
	m.limb([bud, bud + Vector3(-0.03, 0.1, 0.0), bud + Vector3(-0.02, 0.24, 0.0)], [0.036, 0.03, 0.022], Color("b9b478"), LEAF, 1.0, Vector3.BACK, 9)
	for blade: Array in [[0.15, 1.35, -0.15, 0.62], [2.6, 1.3, 0.1, 0.52], [1.35, 1.1, -0.35, 0.44]]:
		m.leaf(bud + Vector3(-0.02, 0.14, 0.0), blade[0], blade[1], blade[2], blade[3], 0.15, [0.16, 0.5, 0.86, 1.0, 0.9, 0.6, 0.1], DARK_LEAF.lerp(LEAF, 0.4), {"cup": 0.4, "vein": LEAF, "sway": 0.02})
	for i in 6:
		m.limb([Vector3(-0.2, 0.14, 0.02), Vector3(-0.26, 0.06, 0.02 + 0.03 * (i - 2.5)), Vector3(-0.32 - 0.02 * (i % 2), -0.01, 0.05 * (i - 2.5))], [0.01, 0.005], Color("c9b088"), Color("a88a60"), 1.0, Vector3.BACK, 5)
	for i in 14:
		m.leaf(_ring(i, 14, 0.27), i * 2.4, 1.1, 0.3, 0.11, 0.014, [0.7, 1.0, 0.6, 0.1], LEAF.darkened(0.05 * (i % 3)))


static func _mangrove(m: FindMesh) -> void:
	m.ground(Vector2(0.46, 0.4), func(x: float, z: float) -> float: return 0.03 + 0.012 * sin(x * 11.0) * cos(z * 9.0),
		func(x: float, z: float) -> Color: return Color("7a6a50").lerp(Color("8f9a90"), smoothstep(0.55, 0.9, sin(x * 9.0 + 1.0) * cos(z * 8.0) + 0.35)), 12, 40, 0.16)
	for i in 3:
		var size: float = [1.0, 0.82, 0.66][i]
		var foot: Vector3 = [Vector3(-0.13, 0.02, 0.0), Vector3(0.19, 0.02, -0.08), Vector3(0.08, 0.02, 0.19)][i]
		var top := foot + Vector3(0.05 * (1 - i), 0.56, 0.02 * i) * size
		# The seedling is a long pointed pod that has speared the mud.
		m.limb([foot, foot.lerp(top, 0.5) + Vector3(0.018, 0, 0), top], [0.012 * size, 0.032 * size, 0.042 * size, 0.034 * size, 0.022 * size], Color("7d6a44"), Color("7f9450"), 1.0, Vector3.BACK, 10, 14)
		m.limb([top, top + Vector3(0.0, 0.1, 0.0) * size], [0.018 * size, 0.011 * size], Color("8f7a50"), LEAF, 1.0, Vector3.BACK, 7)
		for j in 4:
			var high := 0.05 + 0.05 * (j / 2)
			m.leaf(top + Vector3.UP * high * size, 0.35 + PI * (j % 2) + 1.35 * (j / 2) + i * 0.7, 0.75, -0.1, (0.24 - 0.04 * (j / 2)) * size, 0.12 * size, [0.25, 0.75, 1.0, 0.95, 0.62, 0.12], Color("55804a") if j % 2 else Color("6a9450"), {"cup": 0.35, "vein": Color("6a9450"), "sway": 0.02})
		m.limb([top + Vector3.UP * 0.1 * size, top + Vector3.UP * 0.19 * size], [0.01 * size, 0.004], Color("86a05e"), Color("a3b46a"), 1.0, Vector3.BACK, 6)


static func _fiddler_crab(m: FindMesh) -> void:
	_burrow(m, Vector3(0.33, 0.0, -0.2))
	var shell := Color("5f7c9c")
	var leg := Color("c98350")
	var at := Vector3(-0.04, 0.155, 0.0)
	m.surface(12, 26, func(down: float, around: float) -> Vector3:
		var out := Vector3(sin(PI * down) * cos(TAU * around), cos(PI * down), sin(PI * down) * sin(TAU * around))
		var square := Vector3(signf(out.x) * pow(absf(out.x), 0.62), signf(out.y) * pow(absf(out.y), 0.8), signf(out.z) * pow(absf(out.z), 0.7))
		# The shell is widest across its front corners.
		return at + square * Vector3(0.17 * (1.0 + 0.22 * out.z), 0.075, 0.105),
		func(down: float, _around: float) -> Color: return shell.lightened(0.14 * smoothstep(0.5, 0.0, down)).lerp(Color("d8c8a8"), smoothstep(0.6, 0.8, down)))
	for side: float in [-1.0, 1.0]:
		for i in 4:
			var hip := at + Vector3(side * 0.13, -0.02, 0.05 - 0.045 * i)
			var knee := hip + Vector3(side * 0.12, 0.075, 0.05 - 0.05 * i)
			m.limb([hip, knee, knee + Vector3(side * 0.05, -0.08, 0.012 - 0.015 * i), Vector3(knee.x + side * 0.07, 0.005, knee.z + 0.03 - 0.03 * i)], [0.022, 0.02, 0.014, 0.005], leg, Color("8f5f44"), 1.0, Vector3.BACK, 7, 13)
		_stalk_eye(m, at + Vector3(side * 0.035, 0.05, 0.095), Vector3(side * 0.12, 1.0, 0.12), 0.12, Color("d8c8a8"))
	# The great claw is held across the front like a fiddle, and the other hand is tiny.
	var elbow := at + Vector3(0.21, -0.03, 0.14)
	m.limb([at + Vector3(0.12, -0.03, 0.08), elbow, at + Vector3(0.19, 0.03, 0.2)], [0.03, 0.036, 0.034], leg, Color("d98a45"), 1.0, Vector3.UP, 9)
	_claw(m, at + Vector3(0.15, 0.035, 0.205), Vector3(-1.0, 0.16, 0.08), Vector3.UP, 0.2, Color("d98a45"), CREAM)
	m.limb([at + Vector3(-0.1, -0.03, 0.09), at + Vector3(-0.15, -0.045, 0.15)], [0.014, 0.013], leg, leg, 1.0, Vector3.UP, 7)
	_claw(m, at + Vector3(-0.15, -0.045, 0.16), Vector3(0.5, -0.1, 0.8), Vector3.UP, 0.045, leg, CREAM)


static func _turtle_trail(m: FindMesh) -> void:
	var dents := func(x: float, z: float) -> float:
		# Where the shell dragged, and a scoop from each flipper, one side after the other.
		var sunk := 0.45 * smoothstep(0.13, 0.05, absf(x))
		for side: float in [-1.0, 1.0]:
			var step := fposmod(z + 0.11 * side, 0.3) - 0.15
			var bend := step + (absf(x) - 0.27) * 0.55
			var off := Vector2((x * side - 0.27) / 0.125, bend / 0.062)
			sunk = maxf(sunk, smoothstep(1.2, 0.35, off.length()))
		return sunk * smoothstep(-0.62, -0.42, z)
	m.ground(Vector2(0.5, 0.98), func(x: float, z: float) -> float:
		var mound := 0.13 * smoothstep(0.36, 0.0, Vector2(x * 0.85, z + 0.7).length())
		return 0.055 + mound + 0.006 * sin(x * 19.0 + z * 11.0) - 0.045 * dents.call(x, z),
		func(x: float, z: float) -> Color: return Color("b9a27c").lerp(Color("7d6648"), dents.call(x, z)), 70, 168, 0.12)


static func _heliconia(m: FindMesh) -> void:
	for leaf: Array in [[-2.5, 1.35, 0.35, 0.95], [-0.75, 1.3, 0.2, 0.86], [-1.6, 1.4, 0.75, 1.0]]:
		var out := Vector3(cos(leaf[0]), 0, sin(leaf[0]))
		var hold := out * 0.1 + Vector3.UP * 0.3
		m.limb([out * 0.02, out * 0.05 + Vector3.UP * 0.16, hold], [0.028, 0.02, 0.016], LEAF, LEAF, 1.0, Vector3.BACK, 8)
		m.leaf(hold, leaf[0], leaf[1], leaf[2], leaf[3] * 0.68, 0.27, [0.12, 0.62, 0.95, 1.0, 0.97, 0.84, 0.52, 0.06], Color("4b7548") if leaf[0] < -2.0 else Color("5f8a4c"), {"cup": 0.28, "vein": Color("9db868"), "ruffle": 0.008, "sway": 0.02})
	var red := Color("c8473a")
	var zigzag := [Vector3(0, 0, 0.04), Vector3(0.01, 0.38, 0.09)]
	for i in 6:
		zigzag.append(Vector3(0.022 * (1 if i % 2 else -1), 0.46 + 0.078 * i, 0.105 + 0.006 * i))
	m.limb(zigzag, [0.024, 0.02, 0.018, 0.017, 0.014, 0.01], LEAF, red, 1.0, Vector3.BACK, 8, 34)
	for i in 6:
		var side := -1.0 if i % 2 else 1.0
		_bract(m, zigzag[2 + i] - Vector3(0, 0.02, 0), Vector3(side, 0.5 + 0.1 * i, 0.16).normalized(), 0.27 - 0.026 * i, red)


static func _jellyfish(root: Node3D, m: FindMesh) -> void:
	_pool(root, m)
	for jelly: Array in [[Vector3(-0.1, 0.06, 0.07), 1.0], [Vector3(0.22, 0.055, -0.16), 0.62]]:
		var hub: Vector3 = jelly[0]
		var size: float = jelly[1]
		# It lies on its back, a shallow dish with its arms spread to the sun.
		m.turned(hub, Basis.IDENTITY, [Vector2(0.0, 0.004), Vector2(0.1, 0.0), Vector2(0.18, 0.008), Vector2(0.215, 0.03), Vector2(0.2, 0.034), Vector2(0.12, 0.026), Vector2(0.0, 0.03)].map(func(spot: Vector2) -> Vector2: return spot * size),
			[Color("b79b7a"), Color("b79b7a"), Color("c4aa88"), Color("e4d9c0"), Color("d3bf9f"), Color("b79b7a"), Color("a88b6b")], func(along: float, around: float) -> Vector2:
				return Vector2(1.0 + 0.03 * smoothstep(0.2, 0.5, along) * cos(TAU * 16.0 * around), 0.0), 128)
		for i in 8:
			var out := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 8.0 + 0.2)
			var side := out.cross(Vector3.UP)
			var arm := [hub + Vector3.UP * 0.03 * size + out * 0.02 * size, hub + (out * 0.09 + Vector3.UP * 0.07) * size, hub + (out * 0.17 + side * 0.03 * sin(i * 2.0) + Vector3.UP * 0.055) * size]
			m.limb(arm, [0.018 * size, 0.014 * size, 0.008 * size], Color("8c7a50"), Color("8c7a50"), 1.0, Vector3.UP, 6)
			for j in 14:
				var share := 0.12 + 0.88 * j / 13.0
				var at := FindMesh._bend(arm, share)
				var away := (side * (1.0 if j % 2 else -1.0) + Vector3.UP * (0.5 + 0.5 * sin(j * 1.9)) + out * 0.4).normalized()
				m.petal(at, away, Vector3.UP.lerp(out, 0.3).normalized(), 0.046 * size, 0.032 * size, [0.4, 1.0, 0.9, 0.35], Color("8c8a52") if j % 3 else Color("a39a62"), -0.5, {"tip": Color("c4b68a"), "sway": 0.0})


# --- The rock pools of the Seaside Terrace ----------------------------------------------------

static func _shore_crab(root: Node3D, m: FindMesh) -> void:
	_pool(root, m)
	var green := Color("5f7550")
	var pale := Color("a9a06a")
	var at := Vector3(0.0, 0.14, 0.02)
	# Wider at the front, with a scalloped edge.
	m.surface(12, 30, func(down: float, around: float) -> Vector3:
		var out := Vector3(sin(PI * down) * cos(TAU * around), cos(PI * down), sin(PI * down) * sin(TAU * around))
		var wide := 0.2 * (1.0 + 0.24 * out.z) * (1.0 + 0.035 * sin(TAU * around * 11.0) * smoothstep(0.0, 0.4, out.z))
		return at + Vector3(out.x * wide, out.y * 0.07, out.z * 0.145),
		func(down: float, around: float) -> Color:
			return green.lerp(Color("8a9560"), 0.5 + 0.5 * sin(TAU * around * 5.0) * sin(down * 9.0)).lerp(pale, smoothstep(0.55, 0.75, down)))
	for side: float in [-1.0, 1.0]:
		for i in 4:
			var back := 0.07 - 0.06 * i
			var hip := at + Vector3(side * 0.14, -0.02, back)
			var knee := hip + Vector3(side * (0.14 - 0.012 * absf(i - 1.5)), 0.075, back * 0.9)
			m.limb([hip, knee, knee + Vector3(side * 0.09, -0.14, back * 0.7)], [0.026, 0.024, 0.006], green, pale, 1.0, Vector3.BACK, 7)
		_stalk_eye(m, at + Vector3(side * 0.055, 0.035, 0.135), Vector3(side * 0.2, 1.0, 0.5), 0.045, green)
		m.limb([at + Vector3(side * 0.15, -0.01, 0.1), at + Vector3(side * 0.25, 0.01, 0.16)], [0.034, 0.036], green, green, 1.0, Vector3.UP, 8)
		_claw(m, at + Vector3(side * 0.25, 0.0, 0.17), Vector3(-side * 0.55, 0.1, 1.0), Vector3.UP, 0.105 if side > 0.0 else 0.09, green, Color("c98f5c"))


static func _blenny(root: Node3D, m: FindMesh) -> void:
	_pool(root, m)
	m.lump(Vector3(0.0, 0.05, -0.03), Vector3(0.34, 0.06, 0.16), Color("8d8478"), Color("a89f90"), 0.14)
	var brown := Color("7a6142")
	var spine := [Vector3(0.21, 0.165, 0.05), Vector3(0.1, 0.155, 0.06), Vector3(-0.04, 0.135, 0.0), Vector3(-0.17, 0.125, -0.05), Vector3(-0.29, 0.13, 0.01)]
	m.surface(34, 14, func(along: float, around: float) -> Vector3:
		var here := FindMesh._bend(spine, along)
		var ahead := FindMesh._bend(spine, maxf(along - 0.02, 0.0)) - FindMesh._bend(spine, minf(along + 0.02, 1.0))
		var side := ahead.cross(Vector3.UP).normalized()
		var thick := 0.072 * pow(sin(PI * minf(along + 0.035, 1.0)), 0.5) * (1.0 - 0.62 * along) * smoothstep(0.0, 0.05, along + 0.004)
		return here + side * cos(TAU * around) * thick * 0.8 + Vector3.UP * sin(TAU * around) * thick,
		func(along: float, around: float) -> Color:
			var belly := smoothstep(-0.2, -0.8, sin(TAU * around))
			var bands := smoothstep(0.1, 0.6, sin(along * 34.0))
			return brown.lerp(Color("4f3f30"), 0.7 * bands).lerp(Color("cdbb92"), belly))
	# One long fin down the back, and a tail.
	m.surface(20, 3, func(along: float, up: float) -> Vector3:
		var share := 0.2 + 0.72 * along
		return FindMesh._bend(spine, share) + Vector3.UP * (0.05 * (1.0 - 0.6 * share) + up * 0.05 * sin(PI * clampf(along, 0.03, 0.97)) * (0.85 + 0.15 * sin(along * 60.0))),
		func(along: float, up: float) -> Color: return Color("96794f").lerp(Color("c9a56a"), up).darkened(0.12 * float(int(along * 20.0) % 2)), false)
	for i in 5:
		var fan := (i - 2) * 0.24
		m.petal(Vector3(-0.27, 0.13, 0.005), Vector3(-1.0, fan, 0.25).normalized(), Vector3.BACK, 0.085, 0.03, [0.5, 0.9, 1.0, 0.6], Color("a58656"), 0.0, {"sway": 0.0, "flop": 0.0})
	for side: float in [-1.0, 1.0]:
		var out := Vector3(-0.1, 0.0, 1.0) * side
		for i in 4:
			m.petal(Vector3(0.12, 0.13, 0.055) + out * 0.045, (out + Vector3(-0.6 + 0.35 * i, -0.35, 0.0)).normalized(), Vector3.UP, 0.09, 0.03, [0.5, 1.0, 0.9, 0.4], Color("b08d58"), 0.1, {"sway": 0.0, "flop": 0.0})
		var eye := Vector3(0.185, 0.215, 0.05) + out * 0.033
		m.lump(eye, Vector3(0.024, 0.024, 0.022), Color("d9b45a"), Color("d9b45a"), 0.0, Basis.IDENTITY, 8)
		m.lump(eye + out * 0.012 + Vector3(0.007, 0.003, 0.0), Vector3(0.014, 0.016, 0.013), INK, INK, 0.0, Basis.IDENTITY, 7)
	m.limb([Vector3(0.262, 0.15, 0.09), Vector3(0.276, 0.146, 0.05), Vector3(0.262, 0.15, 0.01)], [0.006, 0.008, 0.006], Color("5a3c30"), Color("5a3c30"), 1.0, Vector3.UP, 5)


static func _prawn(root: Node3D, m: FindMesh) -> void:
	_pool(root, m)
	var glass := Color("c9cfb4")
	var line := Color("9a6a4a")
	var spine := [Vector3(0.18, 0.15, 0.06), Vector3(0.07, 0.17, 0.05), Vector3(-0.06, 0.18, 0.03), Vector3(-0.17, 0.14, 0.02), Vector3(-0.23, 0.08, 0.04)]
	m.surface(42, 12, func(along: float, around: float) -> Vector3:
		var here := FindMesh._bend(spine, along)
		var ahead := FindMesh._bend(spine, maxf(along - 0.02, 0.0)) - FindMesh._bend(spine, minf(along + 0.02, 1.0))
		var side := ahead.normalized().cross(Vector3.BACK).normalized()
		var thick := 0.056 * pow(sin(PI * clampf(along * 0.9 + 0.05, 0.0, 1.0)), 0.45) * (1.0 - 0.5 * along) * (1.0 + 0.07 * sin(along * 48.0) * smoothstep(0.35, 0.45, along))
		thick *= smoothstep(0.0, 0.04, along) * smoothstep(1.0, 0.97, along)
		return here + side * cos(TAU * around) * thick + Vector3.BACK * sin(TAU * around) * thick * 0.75,
		func(along: float, _around: float) -> Color: return glass.lerp(line, 0.75 * smoothstep(0.72, 0.95, sin(along * 44.0))))
	# A saw-edged beak between the eyes.
	m.limb([Vector3(0.16, 0.185, 0.06), Vector3(0.24, 0.195, 0.065), Vector3(0.31, 0.225, 0.07)], [0.016, 0.012, 0.003], glass, line, 0.5, Vector3.BACK, 6)
	for side: float in [-1.0, 1.0]:
		m.lump(Vector3(0.205, 0.18, 0.06 + side * 0.036), Vector3(0.017, 0.017, 0.017), INK, INK, 0.0, Basis.IDENTITY, 7)
		m.limb([Vector3(0.2, 0.15, 0.06 + side * 0.02), Vector3(0.32, 0.27, 0.08 + side * 0.09), Vector3(0.2, 0.4, 0.06 + side * 0.17), Vector3(-0.06, 0.42, 0.04 + side * 0.22)], [0.008, 0.005, 0.004, 0.002], line, Color("c98a62"), 1.0, Vector3.UP, 5, 18)
		for i in 5:
			var hip := FindMesh._bend(spine, 0.1 + 0.075 * i) + Vector3(0, -0.035, side * 0.02)
			var knee := hip + Vector3(0.035, -0.045, side * 0.045)
			m.limb([hip, knee, knee + Vector3(-0.015, -0.055, side * 0.01)], [0.009, 0.007, 0.004], glass, line, 1.0, Vector3.BACK, 5)
	for i in 5:
		m.petal(FindMesh._bend(spine, 0.97), Vector3(-1.0, -0.15, (i - 2) * 0.42).normalized(), Vector3(-0.2, 1.0, 0.0).normalized(), 0.1, 0.042, [0.5, 1.0, 1.0, 0.5], glass, 0.2, {"tip": line, "sway": 0.0, "flop": 0.0})


static func _urchin(root: Node3D, m: FindMesh) -> void:
	_pool(root, m)
	for urchin: Array in [[Vector3(-0.05, 0.13, 0.05), 0.12], [Vector3(0.25, 0.1, -0.14), 0.08]]:
		var at: Vector3 = urchin[0]
		var size: float = urchin[1]
		m.lump(at, Vector3(size, size * 0.72, size), Color("4a3052"), Color("5c3d63"), 0.02)
		for i in 210:
			var tall := 1.0 - 1.45 * (i + 0.5) / 210.0
			var wide := sqrt(maxf(0.0, 1.0 - tall * tall))
			var out := Vector3(cos(i * 2.39996) * wide, tall, sin(i * 2.39996) * wide)
			var foot := at + out * Vector3(size, size * 0.72, size) * 0.94
			var long := size * (0.62 + 0.16 * sin(i * 1.7))
			if foot.y + out.y * long < 0.045:
				continue
			m.spine(foot, out, size * 0.036, long, Color("6d4577").lerp(Color("8a5a90"), 0.5 + 0.5 * sin(i * 2.9)))
	# A shell and a scrap of weed, worn as a sunshade.
	m.turned(Vector3(-0.06, 0.255, 0.09), _facing(Vector3(0.1, 0.9, 0.45).normalized()), [Vector2(0.06, 0.0), Vector2(0.05, 0.025), Vector2(0.028, 0.042), Vector2(0.0, 0.05)], [Color("e6d3b4"), Color("c99e7a"), Color("ead9bd"), Color("d9b896")], func(_along: float, around: float) -> Vector2: return Vector2(1.0 + 0.05 * cos(TAU * 11.0 * around), 0.0), 44)


static func _brittle_star(root: Node3D, m: FindMesh) -> void:
	_pool(root, m)
	var hub := Vector3(0.0, 0.085, 0.04)
	var red := Color("a8553f")
	var band := Color("e6c49a")
	m.lump(hub, Vector3(0.068, 0.034, 0.068), red, Color("c77a52"), 0.03)
	for i in 5:
		m.lump(hub + _ring(i, 5, 0.036) + Vector3.UP * 0.026, Vector3(0.017, 0.008, 0.017), band, band, 0.0, Basis.IDENTITY, 5)
		var out := _ring(i, 5, 1.0)
		var side := out.cross(Vector3.UP)
		var points := [hub + out * 0.04]
		for j in range(1, 7):
			var bend := 0.05 * sin(j * 1.35 + i * 1.9) * minf(j / 2.0, 1.0)
			points.append(hub + out * (0.04 + 0.052 * j) + side * bend + Vector3.DOWN * 0.02 * minf(j, 2.0) / 2.0)
		var place := func(along: float) -> Vector3: return FindMesh._bend(points, along)
		m.surface(46, 8, func(along: float, around: float) -> Vector3:
			var ahead: Vector3 = (place.call(minf(along + 0.02, 1.0)) - place.call(maxf(along - 0.02, 0.0))).normalized()
			var across := ahead.cross(Vector3.UP).normalized()
			var thick := (0.024 - 0.018 * along) * (1.0 + 0.13 * sin(along * 95.0)) * smoothstep(1.0, 0.98, along)
			return place.call(along) + across * cos(TAU * around) * thick + Vector3.UP * sin(TAU * around) * thick * 0.75,
			func(along: float, _around: float) -> Color: return red.lerp(band, smoothstep(0.2, 0.5, sin(along * 30.0))))
		for j in 15:
			var along := 0.12 + 0.055 * j
			var spot: Vector3 = place.call(along)
			for turn: float in [-1.0, 1.0]:
				m.spine(spot, (side * turn + out * 0.35 + Vector3.UP * 0.1).normalized(), 0.0045, 0.05 * (1.0 - 0.6 * along), Color("d99a70"))


static func _sea_slug(root: Node3D, m: FindMesh) -> void:
	_pool(root, m)
	var body := Color("e6dcd0")
	var spine := [Vector3(0.24, 0.1, 0.1), Vector3(0.12, 0.12, 0.09), Vector3(-0.03, 0.12, 0.02), Vector3(-0.17, 0.095, 0.0), Vector3(-0.29, 0.065, 0.06)]
	m.limb(spine, [0.05, 0.062, 0.058, 0.036, 0.008], body, Color("f0e8dc"), 0.7, Vector3.UP, 14, 30)
	# Rows of frills down both sides, with orange tips.
	for i in 84:
		var along := 0.17 + 0.66 * (i % 14) / 13.0
		var side := -1.0 if i % 2 else 1.0
		var row := (i / 14) / 5.0
		var ahead := (FindMesh._bend(spine, along - 0.03) - FindMesh._bend(spine, along + 0.03)).normalized()
		var across := ahead.cross(Vector3.UP).normalized() * side
		var foot := FindMesh._bend(spine, along) + across * (0.018 + 0.03 * row) + Vector3.UP * (0.036 - 0.02 * row)
		var way := (across * (0.35 + 0.75 * row) + Vector3.UP * (0.9 - 0.45 * row) - ahead * 0.5).normalized()
		var long := 0.092 * (1.0 - 0.45 * absf(along - 0.42) * 2.0)
		m.limb([foot, foot + way * long * 0.55, foot + way * long + Vector3.UP * long * 0.15], [0.011, 0.013, 0.004], Color("7d4a7c"), Color("f0a45a"), 1.0, ahead, 6, 6)
	for side: float in [-1.0, 1.0]:
		m.limb([Vector3(0.2, 0.135, 0.095 + side * 0.022), Vector3(0.215, 0.19, 0.1 + side * 0.035), Vector3(0.2, 0.235, 0.1 + side * 0.045)], [0.012, 0.013, 0.005], Color("e9b48a"), Color("f0a45a"), 1.0, Vector3.BACK, 7)
		m.limb([Vector3(0.265, 0.1, 0.105 + side * 0.03), Vector3(0.33, 0.11, 0.12 + side * 0.07), Vector3(0.365, 0.14, 0.13 + side * 0.09)], [0.013, 0.01, 0.004], body, Color("f0a45a"), 1.0, Vector3.UP, 6)


static func _cushion_star(root: Node3D, m: FindMesh) -> void:
	_pool(root, m)
	m.lump(Vector3(0.0, 0.05, 0.0), Vector3(0.36, 0.07, 0.3), Color("8d8478"), Color("a89f90"), 0.1)
	for star: Array in [[Vector3(-0.04, 0.115, 0.07), 0.19, Color("a6a45c"), 0.2], [Vector3(0.24, 0.1, -0.1), 0.11, Color("cf8f52"), 0.9]]:
		var at: Vector3 = star[0]
		var size: float = star[1]
		var tint: Color = star[2]
		var rim := func(around: float) -> float: return size * (0.8 + 0.2 * pow(absf(cos(PI * 5.0 * around + star[3])), 1.6))
		m.surface(9, 50, func(out: float, around: float) -> Vector3:
			var reach: float = rim.call(around) * minf(out * 1.13, 1.0)
			var high := size * 0.36 * (1.0 - pow(minf(out * 1.13, 1.0), 2.2)) if out < 0.95 else -0.02
			return at + Vector3(cos(TAU * around) * reach, high, sin(TAU * around) * reach),
			func(out: float, around: float) -> Color:
				return tint.lerp(Color("d9c98a"), 0.55 * smoothstep(0.6, 1.0, out)).darkened(0.12 * smoothstep(0.75, 1.0, absf(sin(PI * 5.0 * around + star[3])))))
		for i in 60:
			var share := sqrt((i + 0.5) / 60.0) * 0.86
			var around := fposmod(i * 0.381966, 1.0)
			var reach: float = rim.call(around) * share
			m.lump(at + Vector3(cos(TAU * around) * reach, size * 0.36 * (1.0 - pow(share, 2.2)), sin(TAU * around) * reach), Vector3(0.05, 0.036, 0.05) * size, Color("e6b877"), Color("e6b877"), 0.0, Basis.IDENTITY, 4)


static func _chiton(root: Node3D, m: FindMesh) -> void:
	var rock := _boulder(root, 0.46)
	var plate := Color("7d7a5c")
	for chiton: Array in [[Vector3(0.05, 0.8, 0.8), 0.26, 0.5], [Vector3(-0.62, 0.55, 0.7), 0.16, -0.7]]:
		var seat := _on(rock, chiton[0])
		var turn := _facing(seat[1]) * Basis(Vector3.UP, chiton[2])
		var size: float = chiton[1]
		# A leathery belt all the way round.
		m.surface(8, 40, func(out: float, around: float) -> Vector3:
			var reach := size * (0.35 + 0.65 * out)
			return seat[0] + turn * Vector3(cos(TAU * around) * reach, size * 0.17 * sin(PI * minf(out * 0.95 + 0.05, 1.0)) - size * 0.1 * out, sin(TAU * around) * reach * 0.62),
			func(out: float, around: float) -> Color: return Color("6b5a48").lerp(Color("b39a70"), 0.6 * float(int(around * 40.0) % 4 == 0) * smoothstep(0.4, 0.8, out)))
		# Eight plates, each lapping over the next.
		for i in 8:
			var x := lerpf(0.66, -0.66, i / 7.0)
			var wide := size * 0.43 * sqrt(maxf(0.12, 1.0 - x * x * 1.35))
			m.surface(5, 12, func(along: float, across: float) -> Vector3:
				var side := across * 2.0 - 1.0
				var lift := size * (0.33 + 0.06 * along) * (1.0 - 0.62 * side * side)
				return seat[0] + turn * Vector3(size * (x + 0.12 - 0.25 * along), lift - size * 0.02, side * wide),
				func(along: float, across: float) -> Color:
					return plate.lerp(Color("4f8a80"), 0.55 * smoothstep(0.55, 0.9, sin(across * 21.0 + i))).lightened(0.16 * smoothstep(0.7, 1.0, along)), false)
	_strap(m, Vector3(-0.42, 0.0, 0.3), Vector3(-0.3, 0.0, 0.54), 0.07)
	_strap(m, Vector3(0.44, 0.0, 0.24), Vector3(0.5, 0.0, 0.5), 0.08)


static func _snakelocks(root: Node3D, m: FindMesh) -> void:
	_pool(root, m)
	for spot: Array in [[Vector3(-0.07, 0.05, 0.06), 1.0], [Vector3(0.25, 0.05, -0.13), 0.66]]:
		var at: Vector3 = spot[0]
		var size: float = spot[1]
		m.lump(at + Vector3.UP * 0.045 * size, Vector3(0.1, 0.075, 0.1) * size, Color("8a7a5a"), Color("9a9468"), 0.05)
		for i in 58:
			var share := (i + 0.5) / 58.0
			var out := Vector3.RIGHT.rotated(Vector3.UP, i * 2.39996)
			var foot := at + (out * 0.085 * sqrt(share) + Vector3.UP * 0.105) * size
			var reach := (0.1 + 0.16 * share) * size
			var side := out.cross(Vector3.UP) * sin(i * 1.9) * 0.065 * size
			var high := (0.2 - 0.14 * share) * size
			m.limb([foot, foot + out * reach * 0.45 + Vector3.UP * high * 0.7 + side, foot + out * reach * 0.8 + Vector3.UP * high - side * 0.6, foot + out * reach * 1.1 + Vector3.UP * high * 0.7 + side * 0.4],
				[0.015 * size, 0.013 * size, 0.011 * size, 0.008 * size], Color("7fae5a"), Color("7fae5a").lerp(Color("8fc06a"), share), 1.0, Vector3.UP, 5, 9)
			m.lump(foot + out * reach * 1.1 + Vector3.UP * high * 0.7 + side * 0.4, Vector3(0.013, 0.013, 0.013) * size, Color("a55aa8"), Color("b872b8"), 0.0, Basis.IDENTITY, 4)


static func _dog_whelk(root: Node3D, m: FindMesh) -> void:
	var rock := _boulder(root, 0.46)
	for i in 26:
		var seat := _on(rock, Vector3(sin(i * 2.4) * 0.8, 0.35 + 0.5 * fposmod(i * 0.37, 1.0), 0.75 + 0.3 * cos(i * 1.7)))
		var size := 0.026 + 0.01 * (i % 3)
		m.turned(seat[0], _facing(seat[1]), [Vector2(size, 0.0), Vector2(size * 0.62, size * 0.9), Vector2(size * 0.4, size), Vector2(size * 0.3, size * 0.55), Vector2(0.0, size * 0.5)],
			[Color("a9a498"), Color("d6d0c2"), Color("e3ddd0"), Color("5a5048"), INK], func(_along: float, around: float) -> Vector2: return Vector2(1.0 + 0.1 * cos(TAU * 6.0 * around), 0.0), 18)
	for whelk: Array in [[Vector3(-0.1, 0.95, 0.75), 0.13, Color("e3d6bd"), 0.5], [Vector3(0.6, 0.75, 0.55), 0.095, Color("b98f5e"), 2.4]]:
		var seat := _on(rock, whelk[0])
		var size: float = whelk[1]
		var turn := _facing(seat[1]) * Basis(Vector3.UP, whelk[3])
		var coil := []
		var thick := []
		for i in 25:
			var t := i / 24.0
			var angle := t * TAU * 2.6
			var out := size * 0.62 * pow(1.0 - t, 1.15)
			coil.append(seat[0] + turn * Vector3(-size * 0.55 + size * 2.0 * t, size * 0.62 + cos(angle) * out * 0.8, sin(angle) * out))
			thick.append(size * 0.66 * pow(1.0 - t, 1.0) + 0.004)
		m.limb(coil, thick, whelk[2], (whelk[2] as Color).darkened(0.18), 1.0, Vector3.UP, 13, 66)
		m.lump(seat[0] + turn * Vector3(-size * 0.75, size * 0.18, size * 0.1), Vector3(size * 0.7, size * 0.17, size * 0.45), Color("efe6d2"), Color("efe6d2"), 0.05, turn)
	_strap(m, Vector3(-0.42, 0.0, 0.3), Vector3(-0.3, 0.0, 0.54), 0.07)


# --- Parts of the bigger Seaside Terrace ------------------------------------------------------

static func _driftwood(m: FindMesh) -> void:
	var pale := Color("8f8272")
	var worn := Color("aa9d8b")
	m.limb([Vector3(-0.74, 0.07, 0.06), Vector3(-0.35, 0.12, -0.02), Vector3(0.1, 0.11, 0.05), Vector3(0.46, 0.16, -0.02), Vector3(0.72, 0.3, -0.1)], [0.07, 0.115, 0.1, 0.075, 0.025], pale, worn, 0.85, Vector3.UP, 11, 26)
	m.limb([Vector3(0.05, 0.13, 0.02), Vector3(0.12, 0.27, -0.1), Vector3(0.06, 0.42, -0.2)], [0.06, 0.042, 0.014], pale, worn, 1.0, Vector3.BACK, 8, 12)
	m.limb([Vector3(-0.32, 0.12, 0.0), Vector3(-0.45, 0.2, 0.15), Vector3(-0.48, 0.24, 0.3)], [0.05, 0.034, 0.012], pale, worn, 1.0, Vector3.UP, 8, 12)
	m.limb([Vector3(-0.52, 0.045, 0.34), Vector3(-0.1, 0.06, 0.28), Vector3(0.4, 0.05, 0.36)], [0.03, 0.05, 0.02], worn, pale, 0.8, Vector3.UP, 9, 16)
	for i in 4:
		m.limb([Vector3(-0.5 + 0.2 * i, 0.215 - 0.01 * i, 0.03), Vector3(-0.4 + 0.2 * i, 0.223 - 0.012 * i, 0.02)], [0.006, 0.005], Color("6f6254"), Color("6f6254"), 1.0, Vector3.UP, 5)


## A round, clipped lavender bush, with or without its flowers.
static func _lavender(m: FindMesh, in_flower: bool) -> void:
	var silver := Color("8fa083")
	m.lump(Vector3(0, 0.08, 0), Vector3(0.23, 0.16, 0.23), silver.darkened(0.35), silver.darkened(0.2), 0.05, Basis.IDENTITY, 6)
	for i in 64:
		var share := (i + 0.5) / 64.0
		var tilt := 1.45 * sqrt(share)
		var out := Vector3(sin(tilt) * cos(i * 2.39996), cos(tilt), sin(tilt) * sin(i * 2.39996))
		m.petal(out * Vector3(0.19, 0.14, 0.19) + Vector3.UP * 0.06, (out + 0.3 * Vector3(sin(i * 1.3), 0.4, cos(i * 1.9))).normalized(), (Vector3.UP - out * out.y + Vector3.BACK * 0.05).normalized(), 0.2, 0.030, [0.7, 1.0, 0.8, 0.2], silver.lerp(Color("a9b89c"), 0.33 * (i % 4)), 0.15, {"sway": 0.02})
	if not in_flower:
		return
	for i in 30:
		var share := (i + 0.5) / 30.0
		var tilt := 0.95 * sqrt(share)
		var out := Vector3(sin(tilt) * cos(i * 2.39996 + 0.5), cos(tilt), sin(tilt) * sin(i * 2.39996 + 0.5))
		var foot := out * 0.26
		var top := foot + out * (0.24 + 0.05 * sin(i * 2.1)) + Vector3.UP * 0.05
		m.limb([foot, top], [0.006, 0.005], Color("93a07c"), Color("93a07c"), 1.0, Vector3.BACK, 4, 3)
		m.limb([top, top + out * 0.075, top + out * 0.15], [0.026, 0.032, 0.009], Color("6f5aa0"), Color("9a83c9"), 1.0, Vector3.BACK, 5, 5)


# --- Shared parts --------------------------------------------------------------------------

static func _ring(i: int, count: int, radius: float) -> Vector3:
	return Vector3.RIGHT.rotated(Vector3.UP, TAU * i / count + 0.35) * radius


## Turns something that stands upright so that it points along "face" instead.
static func _facing(face: Vector3) -> Basis:
	return Basis(Quaternion(Vector3.UP, face)) if face.dot(Vector3.UP) > -0.999 else Basis(Vector3.RIGHT, PI)


## Upright, but leaning away from the middle of the clump.
static func _tipped(out: Vector3, lean: float) -> Vector3:
	return (Vector3.UP + Vector3(out.x, 0.0, out.z).normalized() * lean + Vector3.BACK * 0.25).normalized()


## A slim stem with a slight curve.
static func _stem(m: FindMesh, from: Vector3, to: Vector3, color: Color, thick := 0.015) -> void:
	var sag := from.direction_to(to).cross(Vector3(0.93, 0.1, 0.31)).normalized() * from.distance_to(to) * 0.06
	m.limb([from, (from + to) / 2.0 + sag, to], [thick, thick * 0.62], color, color, 1.0, Vector3.BACK, 6, 8)


## An open flower that looks along "face". "cup" folds its petals up towards that side.
static func _bloom(m: FindMesh, at: Vector3, face: Vector3, petals: int, size: float, color: Color, heart: Color, cup: float, width := 0.44, middle := 0.22) -> void:
	var turn := _facing(face)
	for i in petals:
		var ray := turn * Vector3.RIGHT.rotated(Vector3.UP, TAU * i / petals + 0.1 * sin(i * 2.3))
		m.petal(at + ray * size * 0.04, (ray * cos(cup) + face * sin(cup)).normalized(), (face * cos(cup) - ray * sin(cup)).normalized(), size * (1.0 + 0.05 * sin(i * 3.7)), size * width,
			[0.3, 0.8, 1.0, 0.86, 0.3], color, 0.25, {"cup": 0.3, "tip": color.lightened(0.14), "sway": 0.0, "flop": 0.0})
	if middle > 0.0:
		m.lump(at + face * size * (0.07 + 0.32 * cup * cup), Vector3(1.0, 0.7, 1.0) * size * middle, heart, heart, 0.05, turn, 7)


## A daisy's narrow rays, without its middle.
static func _rays(m: FindMesh, at: Vector3, face: Vector3, count: int, size: float, width: float, color: Color) -> void:
	var turn := _facing(face)
	for i in count:
		var ray := turn * Vector3.RIGHT.rotated(Vector3.UP, TAU * i / count + 0.07 * sin(i * 2.3))
		m.petal(at + ray * 0.02, ray, face, size * (1.0 + 0.08 * sin(i * 3.7)), width, [0.6, 1.0, 1.0, 0.8, 0.2], color, 0.2 + 0.12 * sin(i * 1.9), {"tip": color.lightened(0.1), "sway": 0.0, "flop": 0.0})


## A low mound of small leaves.
static func _cushion(m: FindMesh, color: Color, radius: float, count := 40, length := 0.13, width := 0.03) -> void:
	for i in count:
		var share := fposmod(i * 0.381, 1.0)
		var at := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4) * radius * 0.75 * sqrt(share)
		m.leaf(at, i * 2.4 + 0.4 * sin(i * 1.7), 1.25 - 0.7 * share, 0.35 - 0.4 * share, length * (0.85 + 0.3 * fposmod(i * 0.61, 1.0)), width,
			[0.3, 0.75, 1.0, 0.8, 0.1], color.lightened(0.06 * (i % 3)), {"cup": 0.25, "sway": 0.02})


## A low, soft mound of moss.
static func _moss(m: FindMesh, radius: float, at := Vector3.ZERO) -> void:
	m.lump(at, Vector3(1.0, 0.24, 0.92) * radius, Color("6d7c36"), Color("7f8f40"), 0.1, Basis.IDENTITY, 10)
	for i in 30:
		var share := sqrt((i + 0.5) / 30.0)
		var out := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4) * share
		var size := radius * (0.21 + 0.06 * sin(i * 2.7))
		m.lump(at + out * Vector3(0.94, 0, 0.88) * radius + Vector3.UP * radius * 0.23 * sqrt(1.0 - share * share * 0.96), Vector3(1.0, 0.34, 1.0) * size,
			Color("7a8a3d"), [Color("7f8f40"), Color("8f9d4b"), Color("879645")][i % 3], 0.2, Basis.IDENTITY, 6)


static func _ground(m: FindMesh, size: Vector2, high: float, color: Color) -> void:
	m.ground(size, func(x: float, z: float) -> float: return high + 0.006 * sin(x * 13.0) * cos(z * 11.0),
		func(x: float, z: float) -> Color: return color.darkened(0.06 + 0.06 * sin(x * 9.0 + z * 7.0)))


static func _boulder(root: Node3D, radius: float, tint := Color("f2f0ec"), at := Vector3.ZERO) -> MeshInstance3D:
	return GardenKit.part(root, BOULDER, GardenKit.Finish.MASONRY, tint, at + Vector3.UP * radius * 0.3, Vector3(0, at.x * 130.0 + 20.0, 0), Vector3(1.05, 0.84, 0.95) * radius)


static func _granite(root: Node3D, radius: float, at := Vector3.ZERO) -> MeshInstance3D:
	return GardenKit.part(root, GRANITE, GardenKit.Finish.MASONRY, GRANITE_TINT, at + Vector3.UP * radius * 0.3, Vector3(0, at.x * 130.0 + 20.0, 0), Vector3(2.0, 1.55, 1.9) * radius)


## Where a line from outside first meets a part, in the model's own space.
static func _ray(part: MeshInstance3D, from: Vector3, toward: Vector3) -> Vector3:
	var hit := _strike(part, from, toward)
	return hit[0] if not hit.is_empty() else from + toward * from.length()


## The place and the slope of a stone's face, looking out from its middle.
static func _on(part: MeshInstance3D, out: Vector3) -> Array:
	var way := out.normalized()
	var middle := part.transform * part.mesh.get_aabb().get_center()
	var hit := _strike(part, middle + way * 3.0, -way)
	return hit if not hit.is_empty() else [middle, way]


static func _strike(part: MeshInstance3D, from: Vector3, toward: Vector3) -> Array:
	var into := part.transform.affine_inverse()
	if not _solids.has(part.mesh):
		_solids[part.mesh] = part.mesh.generate_triangle_mesh()
	var hit := _solids[part.mesh].intersect_ray(into * from, (into.basis * toward).normalized())
	if hit.is_empty():
		return []
	var slope: Vector3 = (part.transform.basis.inverse().transposed() * hit.normal).normalized()
	return [part.transform * hit.position, slope if slope.dot(toward) < 0.0 else -slope]


static var _solids: Dictionary[Mesh, TriangleMesh] = {}


## Loose beach stones.
static func _shingle(root: Node3D, count: int, radius: float, tint := Color.WHITE) -> void:
	for i in count:
		GardenKit.part(root, SHINGLE, GardenKit.Finish.MASONRY, tint, _ring(i, count, radius * 0.62), Vector3(0, i * 97, 0), Vector3.ONE * (1.05 + 0.2 * (i % 2)))


static func _litter(root: Node3D, count: int, radius: float) -> void:
	for i in count:
		GardenKit.part(root, LITTER, GardenKit.Finish.BOTANICAL, Color("d8c4a4"), _ring(i, count, radius * 0.75), Vector3(0, i * 111, 0), Vector3.ONE * (0.85 + 0.15 * (i % 2)))


## Clear water in a ring of stones, open towards the viewer.
static func _pool(root: Node3D, m: FindMesh) -> void:
	m.ground(Vector2(0.52, 0.47), func(_x: float, _z: float) -> float: return 0.045,
		func(x: float, z: float) -> Color:
			var off := Vector2(x / 0.5, z / 0.45).length()
			return WATER.lerp(Color("9cc0b4"), smoothstep(0.5, 0.68, off)).lerp(SAND_SHADE, smoothstep(0.68, 0.74, off)).lightened(0.05 * sin(x * 23.0 + 4.0 * sin(z * 17.0))), 16, 44, 0.06)
	for i in 9:
		var size := 0.24 + 0.045 * (i * 5 % 3)
		var angle := PI * 0.5 + 0.62 + (TAU - 1.24) * i / 8.0
		GardenKit.part(root, BANK, GardenKit.Finish.MASONRY, Color("f2f0ec").darkened(0.05 * (i % 3)), Vector3(cos(angle) * 0.52, 0.05, sin(angle) * 0.47), Vector3(0, i * 67, 0), Vector3(1.1, 0.85, 1.0) * size)
	for i in 4:
		var angle: float = [2.5, 3.9, 5.2, 0.5][i]
		var out := Vector3(cos(angle), 0, sin(angle))
		_strap(m, out * 0.45 + Vector3.UP * 0.12, out * 0.27 + Vector3.UP * 0.05, 0.05)


## A flat strap of seaweed, draped from one place to another.
static func _strap(m: FindMesh, from: Vector3, to: Vector3, rise: float) -> void:
	for i in 3:
		var side := from.direction_to(to).cross(Vector3.UP) * 0.05 * (i - 1)
		m.limb([from + side * 0.4, from.lerp(to, 0.45) + side + Vector3.UP * rise * 0.4 * (0.8 + 0.2 * i), to + side * 1.9 + Vector3.UP * 0.012],
			[0.012, 0.022, 0.024, 0.008], WEED.darkened(0.12 * (i % 2)), WEED.lightened(0.1), 0.25, Vector3.UP, 7, 11)


## A fallen branch that lies across the find.
static func _branch(root: Node3D, m: FindMesh) -> MeshInstance3D:
	var wood := FindMesh.new()
	wood.limb([Vector3(-0.62, 0.05, 0.05), Vector3(-0.2, 0.075, -0.01), Vector3(0.2, 0.08, 0.02), Vector3(0.62, 0.075, -0.04)], [0.035, 0.06, 0.068, 0.075], Color("6b4f3a"), Color("7d5f45"), 1.0, Vector3.UP, 12, 24)
	wood.limb([Vector3(-0.12, 0.09, -0.02), Vector3(-0.24, 0.17, -0.1), Vector3(-0.3, 0.27, -0.13)], [0.035, 0.026, 0.018], Color("6b4f3a"), Color("7d5f45"), 1.0, Vector3.BACK, 9)
	var branch := MeshInstance3D.new()
	branch.mesh = wood.finish(PlantShapes.material())
	root.add_child(branch)
	_moss(m, 0.17, Vector3(-0.34, 0.0, 0.17))
	return branch


## The top of the branch, "along" from its middle and a share of the way round to the front.
static func _on_branch(branch: MeshInstance3D, along: float, front: float) -> Vector3:
	var best := Vector3(along, 0.1, 0.0)
	for i in 17:
		var z := 0.2 - 0.025 * i
		var hit := _strike(branch, Vector3(along, 1.0, z), Vector3.DOWN)
		if not hit.is_empty() and hit[0].y > best.y:
			best = hit[0]
	return best + Vector3(0, -0.012, 0.03 * front)


## One vane on a shaft. "shade" gives its color along its length and across its width.
static func _feather(m: FindMesh, at: Vector3, along: Vector3, face: Vector3, length: float, shaft: Color, shade: Callable) -> void:
	along = along.normalized()
	var side := along.cross(face).normalized()
	face = side.cross(along)
	var spine := func(share: float) -> Vector3:
		return at + along * length * share + face * length * (0.09 * sin(PI * share) - 0.05 * share) + side * length * 0.05 * share * share
	m.surface(44, 10, func(share: float, around: float) -> Vector3:
		var edge := around * 2.0 - 1.0
		var tall := 0.14 + 0.86 * share
		var wide := length * 0.135 * smoothstep(0.0, 0.1, share) * sqrt(maxf(0.0, 1.0 - pow(share, 5.0))) * (0.82 if edge < 0.0 else 1.12)
		# The vane has split in a few places.
		var gap := maxf(smoothstep(0.03, 0.0, absf(share - 0.38)) * float(edge > 0.0), smoothstep(0.03, 0.0, absf(share - 0.64)) * float(edge < 0.0))
		wide *= 1.0 - 0.32 * gap
		return spine.call(tall) + side * wide * edge + along * length * 0.07 * absf(edge) - face * length * 0.035 * edge * edge,
		func(share: float, around: float) -> Color: return shade.call(share, around * 2.0 - 1.0), false)
	var rod := []
	for i in 9:
		rod.append(spine.call(i / 8.4) + face * length * 0.004)
	m.limb(rod, [length * 0.015, length * 0.014, length * 0.009, length * 0.003], shaft, shaft, 1.0, face, 6, 18)
	# Loose down at the foot of the vane.
	for i in 10:
		var out := side * (1.0 if i % 2 else -1.0)
		m.petal(spine.call(0.13 + 0.012 * i), (out + along * 0.5 + face * 0.3 * sin(i * 2.0)).normalized(), face, length * 0.09, length * 0.02, [0.4, 1.0, 0.7, 0.1], shade.call(0.0, 0.0).lightened(0.25), 0.5)


## A pincer: a palm, and two fingers that curve until their tips meet.
static func _claw(m: FindMesh, at: Vector3, toward: Vector3, up: Vector3, size: float, color: Color, tip: Color) -> void:
	toward = toward.normalized()
	var side := toward.cross(up).normalized()
	up = side.cross(toward)
	var turn := Basis(toward, up, side)
	m.lump(at + toward * size * 0.42, Vector3(0.56, 0.36, 0.2) * size, color, color.lightened(0.1), 0.03, turn, 11)
	m.limb([at + turn * Vector3(0.68, 0.17, 0) * size, at + turn * Vector3(1.05, 0.33, 0) * size, at + turn * Vector3(1.4, 0.24, 0) * size, at + turn * Vector3(1.62, 0.02, 0) * size], [size * 0.13, size * 0.12, size * 0.085, size * 0.025], color, tip, 1.0, side, 8)
	m.limb([at + turn * Vector3(0.62, -0.17, 0) * size, at + turn * Vector3(1.02, -0.21, 0) * size, at + turn * Vector3(1.38, -0.15, 0) * size, at + turn * Vector3(1.6, 0.0, 0) * size], [size * 0.15, size * 0.11, size * 0.08, size * 0.025], color, tip, 1.0, side, 8)


static func _stalk_eye(m: FindMesh, at: Vector3, up: Vector3, tall: float, color: Color) -> void:
	var top := at + up.normalized() * tall
	m.limb([at, top], [0.01, 0.009], color, color, 1.0, Vector3.BACK, 6)
	m.lump(top, Vector3(0.018, 0.024, 0.018), INK, INK, 0.0, Basis.IDENTITY, 7)


## A slice of a sea lily's stem: a ring with a hole through it.
static func _bead(m: FindMesh, at: Vector3, along: Vector3, radius: float, thick: float, i: int) -> void:
	var tone := Color("8f7b62").lightened(0.14 * (i % 2))
	radius *= 1.0 - 0.1 * (i % 2)
	m.turned(at, _facing(along), [Vector2(0.0, -thick * 0.3), Vector2(radius * 0.26, -thick * 0.3), Vector2(radius * 0.32, -thick * 0.5), Vector2(radius * 0.88, -thick * 0.5), Vector2(radius, 0.0), Vector2(radius * 0.88, thick * 0.5), Vector2(radius * 0.32, thick * 0.5), Vector2(radius * 0.26, thick * 0.3), Vector2(0.0, thick * 0.3)],
		[INK, INK, tone, tone, tone.lightened(0.08), tone, tone, INK, INK], Callable(), 18)


## A six-sided quartz point with flat faces.
static func _quartz(m: FindMesh, at: Vector3, up: Vector3, tall: float, thick: float) -> void:
	var turn := _facing(up.normalized())
	var foot := Color("a9bcc6")
	var body := Color("c9dce2")
	var tip := Color("e6f0f2")
	for i in 6:
		var a := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 6.0)
		var b := Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 1) / 6.0)
		var tone := 0.08 * (i % 3)
		m.surface(1, 1, func(along: float, around: float) -> Vector3:
			return at + turn * (a.lerp(b, around) * thick * (1.0 - 0.1 * along) + Vector3.UP * tall * (0.78 + 0.02 * sin(i * 2.0)) * along),
			func(along: float, _around: float) -> Color: return foot.lerp(body, along).darkened(tone), false)
		m.surface(1, 1, func(along: float, around: float) -> Vector3:
			return at + turn * ((a.lerp(b, around) * thick * 0.9 * (1.0 - along) + Vector3(thick * 0.18, 0, 0) * along) + Vector3.UP * tall * lerpf(0.78 + 0.02 * sin(i * 2.0), 1.0, along)),
			func(along: float, _around: float) -> Color: return body.lerp(tip, 0.5 + 0.5 * along).darkened(tone * 0.7), false)


## A mud chimney round a crab's hole.
static func _burrow(m: FindMesh, at: Vector3) -> void:
	m.turned(at, Basis.IDENTITY, [Vector2(0.21, -0.03), Vector2(0.17, 0.02), Vector2(0.125, 0.06), Vector2(0.095, 0.068), Vector2(0.075, 0.045), Vector2(0.06, 0.02), Vector2(0.0, 0.018)],
		[SAND_SHADE, SAND, SAND, SAND, SAND_SHADE, INK, INK], func(_along: float, around: float) -> Vector2: return Vector2(1.0 + 0.08 * sin(TAU * around * 5.0), 0.008 * sin(TAU * around * 4.0)), 30)
	for i in 8:
		m.lump(at + _ring(i, 8, 0.24 + 0.05 * sin(i * 3.0)) + Vector3.UP * 0.012, Vector3.ONE * (0.022 + 0.006 * (i % 3)), SAND_SHADE, SAND, 0.15, Basis.IDENTITY, 6)


## A boat-shaped bract that points out from the stem, with a pale green edge.
static func _bract(m: FindMesh, at: Vector3, along: Vector3, length: float, color: Color) -> void:
	var side := along.cross(Vector3.UP).normalized()
	var over := side.cross(along)
	m.surface(14, 12, func(share: float, around: float) -> Vector3:
		var edge := around * 2.0 - 1.0
		var girth := length * 0.3 * pow(sin(PI * clampf(share * 0.86 + 0.13, 0.0, 1.0)), 0.8)
		var angle := edge * 1.25
		return at + along * length * share + side * sin(angle) * girth * 0.5 - over * cos(angle) * girth + over * length * 0.16 * share * share,
		func(share: float, around: float) -> Color:
			return color.lerp(Color("b9b65c"), smoothstep(0.72, 0.95, absf(around * 2.0 - 1.0))).lerp(Color("9fae58"), smoothstep(0.82, 1.0, share) * 0.7), false)
	m.lump(at + along * length * 0.42 - over * length * 0.05, Vector3(0.014, 0.024, 0.014), GOLD, Color("e8c46a"), 0.05, Basis.IDENTITY, 6)


static func _vole(m: FindMesh, at: Vector3) -> void:
	var fur := Color("8a6644")
	var pale := Color("b59a78")
	m.limb([at + Vector3(0, -0.02, -0.2), at + Vector3(0, 0.005, -0.08), at + Vector3(0, 0.01, 0.06), at + Vector3(0, -0.005, 0.17)], [0.05, 0.1, 0.108, 0.1, 0.088, 0.078, 0.045], fur, fur.lightened(0.06), 0.92, Vector3.UP, 14, 24)
	m.lump(at + Vector3(0, -0.022, 0.165), Vector3(0.042, 0.032, 0.034), pale, fur.lightened(0.08), 0.0)
	m.lump(at + Vector3(0, -0.012, 0.2), Vector3(0.012, 0.009, 0.008), Color("b9807a"), Color("b9807a"), 0.0, Basis.IDENTITY, 6)
	m.limb([at + Vector3(0, -0.05, -0.2), at + Vector3(0.05, -0.08, -0.28), at + Vector3(0.09, -0.085, -0.33)], [0.012, 0.004], fur, fur, 1.0, Vector3.UP, 6)
	for side: float in [-1.0, 1.0]:
		m.lump(at + Vector3(side * 0.062, 0.068, 0.07), Vector3(0.028, 0.026, 0.012), fur.darkened(0.12), fur.darkened(0.05), 0.0, Basis(Vector3.UP, side * 0.5), 8)
		m.lump(at + Vector3(side * 0.05, 0.022, 0.148), Vector3.ONE * 0.013, INK, INK, 0.0, Basis.IDENTITY, 7)
		m.lump(at + Vector3(side * 0.05, -0.085, 0.12), Vector3(0.02, 0.014, 0.034), pale, pale, 0.0, Basis.IDENTITY, 6)


static func _pika(m: FindMesh, at: Vector3) -> void:
	var fur := Color("a08560")
	var pale := Color("c4ad8a")
	# Low and egg-shaped, with its wide ears at the sides of its head.
	m.lump(at + Vector3(0, 0.1, -0.02), Vector3(0.125, 0.112, 0.165), pale, fur, 0.05)
	m.lump(at + Vector3(0, 0.155, 0.12), Vector3(0.09, 0.078, 0.092), pale, fur.lightened(0.05), 0.03)
	m.lump(at + Vector3(0, 0.14, 0.2), Vector3(0.036, 0.028, 0.026), pale, pale, 0.0, Basis.IDENTITY, 8)
	m.lump(at + Vector3(0, 0.155, 0.224), Vector3(0.012, 0.009, 0.007), INK, INK, 0.0, Basis.IDENTITY, 6)
	for side: float in [-1.0, 1.0]:
		var lay := Basis(Vector3.BACK, -side * 0.75)
		m.lump(at + Vector3(side * 0.082, 0.215, 0.085), Vector3(0.048, 0.044, 0.014), fur.darkened(0.14), fur.darkened(0.06), 0.0, lay, 9)
		m.lump(at + Vector3(side * 0.083, 0.214, 0.095), Vector3(0.032, 0.029, 0.009), Color("d3aa92"), Color("d3aa92"), 0.0, lay, 8)
		m.lump(at + Vector3(side * 0.052, 0.178, 0.186), Vector3.ONE * 0.0145, INK, INK, 0.0, Basis.IDENTITY, 7)
		m.lump(at + Vector3(side * 0.055, 0.025, 0.12), Vector3(0.026, 0.02, 0.045), pale, fur, 0.0, Basis.IDENTITY, 7)
	for i in 4:
		m.limb([at + Vector3(-0.13 - 0.01 * i, 0.12 - 0.012 * i, 0.2), at + Vector3(0.0, 0.128 - 0.004 * i, 0.226), at + Vector3(0.12 + 0.012 * i, 0.135 - 0.018 * i, 0.19)], [0.005, 0.006, 0.003], LEAF.lightened(0.08 * (i % 2)), Color("a3a45c"), 1.0, Vector3.UP, 5, 8)
	_bloom(m, at + Vector3(0.14, 0.145, 0.195), Vector3(0.8, 0.4, 0.5).normalized(), 6, 0.045, Color("d9b04e"), Color("b98238"), 0.25, 0.46, 0.24)
