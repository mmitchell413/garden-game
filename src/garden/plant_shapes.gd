class_name PlantShapes
extends RefCounted
## Grows the look of each plant from code: real leaf shapes and branching, simply drawn.
## One unit is about 19 cm, so a radish reaches a gnome's chest and a tomato is a small tree.

const SHADER := preload("res://shaders/plant.gdshader")
const SIZE_STEPS := 14
const FRUIT_STEPS := 5
const VARIANTS := 3
## How much bigger or smaller fruit looks, by its CropSize.Tier.
const FRUIT_GIRTH: Array[float] = [0.88, 1.0, 1.16, 1.36]
## The same for roots and heads, where the whole plant grows with what is picked.
const BODY_GIRTH: Array[float] = [0.92, 1.0, 1.1, 1.22]
## Full-grown height and how far leaves reach from the stem, in units, for the plants drawn
## here. The rest are drawn by PlantForms.
const FULL_SIZE: Dictionary[String, Vector2] = {
	"radish": Vector2(0.85, 0.5), "lettuce": Vector2(0.9, 0.55), "pea": Vector2(4.0, 0.45),
	"tomato": Vector2(7.6, 1.5), "marigold": Vector2(1.3, 0.5),
}

const RADISH_LEAF := Color("76994f")
const LETTUCE_LEAF := Color("89a141")
const PEA_LEAF := Color("669a52")
const TOMATO_LEAF := Color("617e3e")
const MARIGOLD_LEAF := Color("4f7f40")
const GREEN_FRUIT := Color("a3bb62")
## Fruit stays green to pale orange until it can be picked.
const UNRIPE_LIMIT := 0.62

# Shared profiles follow the crop into the journal and through each growth stage.
const SKINS := ["", "tomato", "radish", "lettuce", "cabbage", "carrot", "strawberry", "pumpkin", "pea"]
static var _materials: Dictionary[int, ShaderMaterial] = {}
static var _cache: Dictionary[String, ArrayMesh] = {}

## Whether to draw the variety of one of the first five plants.
var _variety := false
var _girth := 1.0
var _mesh := PlantMesh.new()
var _rng := RandomNumberGenerator.new()


## How a plant looks today: "size" from sprout to full, and "fruit" from bud (0) to ripe (1),
## or -1 before it flowers. "bare" plants have lost their leaves for the winter.
static func look_of(garden: Garden, id: int) -> Dictionary:
	var plant := garden.plants[id]
	var species := garden.species_of(id)
	var growth: float = plant["growth"]
	var share := clampf(inverse_lerp(species.sprout_days, species.days, growth), 0.0, 1.0)
	var has_been_picked: bool = plant["picked"] > 0
	var regrown := 1.0
	if has_been_picked:
		regrown = clampf(1.0 - (species.days - growth) / species.regrow_days, 0.0, 1.0)
	var look := {"variety": plant["variety"], "size": share, "fruit": -1.0, "bare": false}
	var bloom_from := species.days - species.bloom_days()
	var is_cut_leaf := not species.has_flowers and species.harvest_tool == Garden.Tool.SHEARS and species.regrow_days > 0.0
	if plant["cropped"] > 0 and not species.is_bulb():
		look["size"] = 1.0
	if species.has_size() and _shows_fruit(species):
		look["tier"] = garden.size_tier(id)
	if garden.stage_of(id) == Garden.Stage.SPENT:
		look["size"] = 0.3 if is_cut_leaf else 1.0
	elif plant["asleep"] and species.is_evergreen:
		pass
	elif plant["asleep"]:
		# Woody plants stand bare, and the rest die back to a tuft.
		look["bare"] = species.is_woody
		look["size"] = look["size"] if species.is_woody else minf(share, 0.12)
	elif is_cut_leaf:
		# Cut leaves grow back from the heart.
		look["size"] = lerpf(0.35, 1.0, regrown) if has_been_picked else look["size"]
	elif has_been_picked:
		look["size"] = 1.0
		look["fruit"] = regrown if species.has_flowers else -1.0
	elif species.has_flowers and growth > bloom_from:
		look["fruit"] = inverse_lerp(bloom_from, species.days, growth)
	if garden.has_bolted(id):
		look["bolted"] = true
	return look


## Whether what is picked hangs on the plant, instead of being the plant itself.
static func _shows_fruit(species: Species) -> bool:
	return species.id in ["pea", "tomato"] or (not FULL_SIZE.has(species.id) and PlantForms.look_for(species.id).has("fruit"))


## How much bigger the whole plant is for a big root or head. It comes with age.
static func girth_of(garden: Garden, id: int) -> float:
	var species := garden.species_of(id)
	if not species.has_size() or _shows_fruit(species) or garden.stage_of(id) == Garden.Stage.SPENT:
		return 1.0
	var age := clampf(inverse_lerp(species.sprout_days, species.days, garden.plants[id]["growth"]), 0.0, 1.0)
	return lerpf(1.0, BODY_GIRTH[garden.size_tier(id)], age)


static func full_size(species_id: String) -> Vector2:
	return FULL_SIZE[species_id] if FULL_SIZE.has(species_id) else PlantForms.full_size(species_id)


static func height_of(species: Species, look: Dictionary) -> float:
	var bolt: float = PlantForms.look_for(species.id)["bolt"]["high"] if look.get("bolted", false) else 0.0
	return bolt + maxf(full_size(species.id).y * 0.3, full_size(species.id).x * _reach(look["size"]))


static func radius_of(species: Species, look: Dictionary) -> float:
	return maxf(0.2, full_size(species.id).y * _reach(look["size"]))


static func mesh_for(species: Species, look: Dictionary, variant: int) -> ArrayMesh:
	var size := roundi(look["size"] * SIZE_STEPS)
	var fruit := roundi(look["fruit"] * FRUIT_STEPS)
	var key := "%s/%d/%d/%s/%d" % [species.id, size, fruit, look["bare"], variant % VARIANTS]
	var variety: String = look.get("variety", "")
	if variety != "":
		key += "/" + variety
	var is_bolted: bool = look.get("bolted", false)
	if is_bolted:
		key += "/bolted"
	# Buds and bare stems look the same whatever comes of them.
	var tier: int = look.get("tier", CropSize.Tier.BRONZE) if look["fruit"] >= 0.0 else CropSize.Tier.BRONZE
	if tier != CropSize.Tier.BRONZE:
		key += "/tier%d" % tier
	if not _cache.has(key):
		var shapes := PlantShapes.new()
		shapes._variety = variety != ""
		shapes._girth = FRUIT_GIRTH[tier]
		shapes._rng.seed = hash("%s/%d" % [species.id, variant % VARIANTS])
		_cache[key] = shapes._build(species, float(size) / SIZE_STEPS, float(fruit) / FRUIT_STEPS, look["bare"], variety, is_bolted)
	return _cache[key]


## A ripe cutting in the book keeps small fruit visible on tall vines.
static func cutting(species: Species) -> ArrayMesh:
	var key := "cutting/" + species.id
	if not _cache.has(key):
		var shapes := PlantShapes.new()
		shapes._variety = true
		shapes._rng.seed = 19
		_cache[key] = shapes._cutting(species.id)
	return _cache[key]


## A single bloom pressed flat against the paper, with the same petals as the crop.
static func pressed(id: String) -> ArrayMesh:
	var key := "pressed/" + id
	if not _cache.has(key):
		var shapes := PlantShapes.new()
		shapes._rng.seed = 7
		if id == "marigold":
			shapes._marigold_bloom(Vector3.ZERO, 0.12, 1.0)
		else:
			var forms := PlantForms.new()
			forms.hold(shapes._mesh, shapes._rng, id, "")
			forms.add_cut_bloom(Vector3.ZERO, Vector3.BACK)
		var still := material(id).duplicate() as ShaderMaterial
		still.set_shader_parameter("sway", 0.0)
		_cache[key] = shapes._mesh.finish(still)
	return _cache[key]


## Three cut stems for a vase, scaled so that any flower fits. Its neck is at the origin.
static func posy(species: Species, variety := "") -> ArrayMesh:
	var key := "posy/%s/%s" % [species.id, variety]
	if not _cache.has(key):
		var shapes := PlantShapes.new()
		shapes._rng.seed = 7
		_cache[key] = shapes._posy(species.id, variety)
	return _cache[key]


## One ripe fruit or root on its own, with its middle about a hand above the origin.
static func sample(species: Species, variety := "") -> ArrayMesh:
	var key := "sample/%s/%s" % [species.id, variety]
	if not _cache.has(key):
		var shapes := PlantShapes.new()
		shapes._rng.seed = 7
		var forms := PlantForms.new()
		forms.hold(shapes._mesh, shapes._rng, species.id, variety)
		forms.add_sample()
		_cache[key] = shapes._mesh.finish(material(species.id))
	return _cache[key]


func _posy(id: String, variety := "") -> ArrayMesh:
	const STEMS: Array[Vector3] = [Vector3(0.02, 0.4, 0.03), Vector3(-0.13, 0.31, -0.02), Vector3(0.13, 0.28, 0.06)]
	var forms := PlantForms.new()
	var green := forms.hold(_mesh, _rng, id, variety) if id != "marigold" else MARIGOLD_LEAF
	_mesh.foliage(id if id == "marigold" else "pea", 1.0)
	for i in STEMS.size():
		var top := STEMS[i]
		var out := Vector3(top.x, 0.34, top.z).normalized()
		_mesh.stem([Vector3(-top.x * 0.2, -0.2, -top.z * 0.2), Vector3(top.x * 0.3, top.y * 0.45, top.z * 0.3), top], 0.011, 0.008, green)
		_mesh.leaf(Vector3(top.x * 0.25, 0.04, top.z * 0.25), i * 2.1 + 0.5, 0.9, -0.2, 0.2, 0.07, PlantForms._outline("lance"), green)
		if id == "marigold":
			_marigold_bloom(top, 0.12, 1.0)
		else:
			forms.add_cut_bloom(top, out)
	return _mesh.finish(material(id))


## Herbs tied together and hung upside down from the origin.
static func bunch(species: Species) -> ArrayMesh:
	var key := "bunch/" + species.id
	if not _cache.has(key):
		var shapes := PlantShapes.new()
		shapes._rng.seed = 11
		_cache[key] = shapes._bunch(species.id)
	return _cache[key]


func _bunch(id: String) -> ArrayMesh:
	const STEMS := 8
	const LONG := 0.33
	var forms := PlantForms.new()
	var green := forms.hold(_mesh, _rng, id)
	_mesh.foliage("pea", 1.0)
	for i in STEMS:
		var way := i * 2.4
		var out := 0.03 + 0.07 * fmod(i * 0.618, 1.0)
		var tip := Vector3(cos(way) * out, -LONG * (0.85 + 0.15 * fmod(i * 0.38, 1.0)), sin(way) * out)
		var tie := Vector3(cos(way) * 0.012, -0.05, sin(way) * 0.012)
		_mesh.stem([Vector3(-tie.x * 1.6, 0.045, -tie.z * 1.6), tie, tip], 0.006, 0.004, green, 0.0, 0.02)
		forms.add_hung_leaves(tie, tip, way)
	const TWINE := Color("d8b98a")
	for y: float in [-0.056, -0.047, -0.038]:
		_mesh.stem([Vector3(0.0, y - 0.005, 0.0), Vector3(0.0, y + 0.005, 0.0)], 0.023, 0.023, TWINE, 0.0, 0.0, 0.0)
	_mesh.stem([Vector3(0.0, -0.05, 0.016), Vector3(0.0, 0.0, 0.026), Vector3(0.0, 0.024, 0.0), Vector3(0.0, 0.0, -0.026), Vector3(0.0, -0.05, -0.016)], 0.005, 0.005, TWINE, 0.0, 0.0, 0.0)
	return _mesh.finish(material(id))


func _cutting(id: String) -> ArrayMesh:
	if id == "tomato":
		var stem := Vector3(-0.29, 0.83, 0)
		_tomato_truss(stem, 0.25, 1.0)
		_tomato_leaf(stem, 2.95, 0.64)
		_mesh.stem([stem, stem + Vector3(-0.04, 0.18, 0)], 0.036, 0.03, TOMATO_LEAF)
	elif id == "marigold":
		_mesh.foliage("marigold", 1.0)
		var stem := Vector3(0, 0.35, 0)
		_mesh.stem([Vector3.ZERO, stem], 0.026, 0.018, MARIGOLD_LEAF)
		_marigold_leaf(stem * 0.42, 0.3, 0.38)
		_marigold_leaf(stem * 0.62, 3.4, 0.36)
		_marigold_bloom(stem, 0.34, 1.0)
	else:
		_mesh.foliage("pea", 1.0)
		var stem := Vector3(0, 0.58, 0)
		_mesh.stem([stem, stem + Vector3(0, 0.28, 0)], 0.019, 0.015, PEA_LEAF)
		_pea_node(stem, -2.2, 0.88, 1.0, 5, 10)
		_pea_node(stem + Vector3.UP * 0.14, 0.74, 0.85, 1.0, 7, 10)
	return _mesh.finish(material(id))


static func material(id := "") -> ShaderMaterial:
	var profile := maxi(0, SKINS.find(id))
	if not _materials.has(profile):
		var surface := ShaderMaterial.new()
		surface.shader = SHADER
		surface.set_shader_parameter("crop", profile)
		_materials[profile] = surface
	return _materials[profile]


## Young plants gain height slowly at first, then quickly.
static func _reach(size: float) -> float:
	return lerpf(0.13, 1.0, size * size * (1.8 - 0.8 * size))


func _build(species: Species, size: float, fruit: float, is_bare: bool, variety := "", is_bolted := false) -> ArrayMesh:
	var reach := _reach(size)
	if species.id in ["lettuce", "pea", "marigold"]:
		_mesh.foliage(species.id, size)
	match species.id:
		"radish":
			_radish(size, reach)
		"lettuce":
			_lettuce(size, reach)
		"pea":
			_pea(size, reach, fruit)
		"tomato":
			_tomato(size, reach, fruit)
		"marigold":
			_marigold(size, reach, fruit)
		_:
			PlantForms.new().draw(_mesh, _rng, species.id, size, reach, fruit, is_bare, _girth, variety, is_bolted)
	return _mesh.finish(material(species.id))


## The first pair of leaves, which most seedlings share.
func _seed_leaves(at: Vector3, length: float, width: float, color: Color) -> void:
	var turn := _rng.randf() * TAU
	for i in 2:
		_mesh.leaf(at, turn + PI * i, 0.6, -0.1, length, width, [0.15, 0.6, 1.0, 1.0, 0.5, 0.0], color, {"cup": 0.2})


func _radish(size: float, reach: float) -> void:
	var root := 0.204 * smoothstep(0.25, 1.0, size)
	var crown := Vector3(0.0, root * 0.91, 0.0)
	if root > 0.02:
		# The shoulder of the root pushes up out of the soil as it fattens.
		if _variety:
			_mesh.crop_part(GardenKit.RADISH, Vector3.UP * root * 0.06, root, Color("9f4884"),
				0.0, 0.0, PlantMesh.RIGID, Basis.from_scale(Vector3(1.17, 1, 1.17)), Color("fbe1c6"))
		else:
			_mesh.crop_part(GardenKit.RADISH, Vector3.UP * root * 0.06, root, Color("cb323e"))
	if size < 0.2:
		_mesh.stem([Vector3.ZERO, Vector3(0.0, 0.1, 0.0)], 0.014, 0.012, Color("cf8d86"))
		_seed_leaves(Vector3(0.0, 0.1, 0.0), 0.13, 0.11, RADISH_LEAF)
	var count := 2 + roundi(size * 5.0)
	var start := _rng.randf() * TAU
	for i in count:
		# The outside pair spreads under a narrower, more upright central fan.
		var age := float(i) / (count - 1)
		var heading := start + i * 2.4 + 0.18 * sin(start + i * 1.7)
		var length := FULL_SIZE["radish"].x * reach * _rng.randf_range(0.83, 1.13)
		length *= 1.0 + 0.095 * sin(start) - 0.17 * age * age
		var rise := lerpf(0.9, 1.52, age) + _rng.randf_range(-0.095, 0.095)
		var tilt := Vector3(cos(heading) * cos(rise), sin(rise), sin(heading) * cos(rise))
		var stalk := length * (0.34 + 0.062 * sin(heading) + 0.051 * age)
		# Petioles rise together before splaying towards their own blades.
		var neck := crown + (Vector3.UP * 0.28 + tilt * 0.21) * stalk
		var fall := rise - 1.22 + 0.53 * age + 0.28 * sin(heading)
		var blade := length - stalk
		var line := PackedVector3Array([crown, neck, crown + tilt * stalk])
		# Run the stalk on under the blade as a rib that thins to nothing.
		for i_rib in 2:
			var bend := lerpf(rise, fall, 0.05 + 0.1 * i_rib)
			line.append(line[-1] + (Vector3(cos(heading), 0, sin(heading)) * cos(bend) + Vector3.UP * sin(bend)) * blade * 0.13)
		_mesh.stem(line, 0.021 * reach + 0.005, 0.002,
			Color("bd647b") if _variety else Color("a9bf68"), stalk * 0.25, 0.12, PlantMesh.LEAFY, 9)
		_mesh.leaf(crown + tilt * stalk * 0.94, heading, rise, fall, blade, length * (0.6 - 0.1 * age + 0.043 * cos(heading)),
			[0.05, 0.08, 0.15, 0.27, 0.42, 0.58, 0.73, 0.85, 0.94, 0.99, 1.0, 0.97, 0.9, 0.77, 0.55, 0.09], RADISH_LEAF.lightened(_rng.randf() * 0.08),
			{"round_tip": true, "cup": 0.17 + 0.19 * age, "ruffle": 0.024 * reach, "flop": stalk * 0.25})


func _lettuce(size: float, reach: float) -> void:
	if size < 0.12:
		_seed_leaves(Vector3(0.0, 0.03, 0.0), 0.12, 0.08, LETTUCE_LEAF)
	var count := 4 + roundi(size * 14.0)
	var turn := _rng.randf() * TAU
	for i in count:
		# Outer leaves lie wide, and the heart stands up.
		var inner := float(i) / count
		var heading := turn + i * 2.4 + _rng.randf() * 0.32
		var length := FULL_SIZE["lettuce"].x * reach * (0.61 + 0.167 * sin(inner * PI) - 0.067 * inner) * _rng.randf_range(0.87, 1.12)
		var rise := lerpf(0.88, 1.5, inner) + 0.14 * cos(heading * 2.0)
		var base := Vector3(cos(heading), 0.0, sin(heading)) * 0.05 * reach + Vector3(0.0, 0.02 + inner * 0.05 * reach, 0.0)
		var color := LETTUCE_LEAF.darkened(0.17 * (1.0 - inner)).lerp(Color("c4d34d"), 0.61 * inner)
		if _variety:
			color = Color("8b3648").lerp(Color("86bb67"), smoothstep(0.56, 0.67, inner))
			length *= 1.05
			rise += 0.12 * sin(heading * 3.0)
		_mesh.blade(base, heading, rise, lerpf(-0.46, 2.41, inner) + 0.22 * sin(heading), length, length * (0.91 + 0.10 * sin(heading * 3.0)),
			color, 0.0, color.lightened(0.13), 0.15)


func _pea(size: float, reach: float, fruit: float) -> void:
	var height := FULL_SIZE["pea"].x * reach
	var nodes := 2 + roundi(size * 11.0)
	for vine in 2:
		var points := PackedVector3Array()
		var start := _rng.randf() * TAU
		for i in nodes + 1:
			var along := float(i) / nodes
			var turn := start + along * height * 1.5
			var spread := lerpf(0.2, 0.08, along * height / 4.0)
			points.append(Vector3(cos(turn) * spread, along * height, sin(turn) * spread))
		_mesh.stem(points, 0.028, 0.016, PEA_LEAF.lightened(0.1), 0.25, 0.25)
		for i in range(1, nodes + 1):
			_pea_node(points[i], start + i * 2.6, smoothstep(0.0, 0.25, size) * (1.0 - 0.45 * i / nodes), fruit, i, nodes)


func _pea_node(at: Vector3, heading: float, scale: float, fruit: float, index: int, nodes: int) -> void:
	var length := lerpf(0.12, 0.3, scale)
	# Two clasping stipules, then a stalk with paired leaflets and a tendril.
	var stalk_out := Vector3(cos(heading), 0.35, sin(heading)).normalized()
	var reach := length * 1.3
	_mesh.stem([at, at + stalk_out * reach], 0.012, 0.008, PEA_LEAF, reach * 0.6, 0.3)
	for pair in 2:
		var spot := at + stalk_out * reach * (0.35 + 0.5 * pair)
		for side: float in [-1.0, 1.0]:
			_mesh.blade(spot, heading + side * 1.1, 0.35, -0.3, length, length * 0.72,
				PEA_LEAF.lightened(_rng.randf() * 0.08), reach * 0.5)
	# Each tendril starts at the end of the petiole, then winds into
	# a tightening helix. The tip keeps advancing through the last turn.
	var curl := PackedVector3Array()
	var across := Vector3(-sin(heading), 0, cos(heading))
	var up := across.cross(stalk_out)
	var phase := heading + 0.57 * index
	for i in 17:
		var t := i / 16.0
		var turn := phase + t * TAU * 1.57
		var forward := stalk_out * (reach + length * t * (1.17 - 0.49 * t))
		var radius := length * 0.17 * smoothstep(0.0, 0.27, t) * (1.0 - 0.54 * t)
		curl.append(at + forward + (up * sin(turn) + across * cos(turn)) * radius)
	_mesh.stem(curl, 0.008, 0.003, PEA_LEAF.lightened(0.15), reach * 0.84, 0.37, PlantMesh.LEAFY, 5, Vector2(reach * 0.6, 0.3))
	if fruit < 0.0 or index < nodes / 3 or index % 2 == 0:
		return
	var hang := at + Vector3(cos(heading + 2.2), 0.1, sin(heading + 2.2)) * 0.16
	_mesh.stem([at, hang], 0.009, 0.008, PEA_LEAF, 0.1, 0.2)
	if fruit < 0.45:
		for side: float in [-0.6, 0.6]:
			_mesh.leaf(hang, heading + 2.2 + side, 1.0, 0.4, 0.13, 0.13, [0.3, 0.9, 1.0, 0.5], Palette.CREAM, {"healthy": 0.0, "vein": Palette.CREAM})
		_mesh.ball(hang + Vector3(0.0, 0.03, 0.0), 0.035, Palette.CREAM.darkened(0.06))
		return
	var ripe := inverse_lerp(0.45, 1.0, fruit)
	var pod := lerpf(0.14, 0.46 if _variety else 0.4, ripe) * _girth
	var radius := pod * (0.13 + ripe * 0.06)
	_mesh.crop_part(PlantMesh.crop_scene("pea"), hang - Vector3.UP * pod * 0.5, radius,
		Color("714278") if _variety else Color("99bf51"), 0.1, 0.2, PlantMesh.RIGID, Basis(Vector3.UP, heading) * Basis.from_scale(Vector3(1, pod * 0.5 / radius, 0.74)))


func _tomato(size: float, reach: float, fruit: float) -> void:
	var height := FULL_SIZE["tomato"].x * reach
	var woody := smoothstep(0.05, 0.6, size)
	if size < 0.1:
		_seed_leaves(Vector3(0.0, 0.16, 0.0), 0.2, 0.07, TOMATO_LEAF)
	var nodes := 3 + roundi(size * 17.0)
	var turn := _rng.randf() * TAU
	var lean := Vector3(cos(turn), 0, sin(turn))
	var points := PackedVector3Array()
	for i in nodes + 1:
		var along := float(i) / nodes
		var sway := lean * (0.10 * sin(7.4 * along) + 0.14 * along * along)
		var elbow := Vector3(sin(i * 2.1), 0, cos(i * 1.7)) * 0.045
		points.append(Vector3.UP * height * along + (sway + elbow) * woody)
	_mesh.stem(points, lerpf(0.02, 0.091, woody), lerpf(0.014, 0.039, woody), TOMATO_LEAF.lightened(0.16), 0.0, 0.12, PlantMesh.LEAFY, 8)
	for i in range(2 if size > 0.3 else 1, nodes + 1):
		var from_top := 1.0 - float(i) / nodes
		var length := lerpf(0.32, 1.65, woody) * (0.5 + 0.5 * smoothstep(0.0, 0.35, from_top)) * _rng.randf_range(0.88, 1.1)
		var heading := i * 2.4 + _rng.randf() * 0.4
		_tomato_leaf(points[i], heading, length)
		# Short axillary shoots fill the gap above older branches. Leave
		# the neighbouring truss exposed and the new growth much smaller.
		if i % 6 == 2 and i < nodes - 2 and size > 0.4:
			var arm := Vector3(cos(heading), 0.0, sin(heading))
			var fork := points[i] + (arm * 0.27 + Vector3.UP * 0.18) * length
			var tip := fork + (arm * 0.13 + Vector3.UP * 0.23) * length
			_mesh.stem([points[i], fork, tip], 0.03 * woody, 0.012, TOMATO_LEAF, 0.0, 0.12, PlantMesh.LEAFY, 6)
			_tomato_leaf(fork, heading + 1.14, length * 0.53)
			_tomato_leaf(tip, heading - 0.89, length * 0.37)
	if fruit < 0.0:
		return
	# A truss every third leaf. The lowest ripen first, within a gnome's reach.
	var trusses := 0
	for i in range(3, nodes - 1, 3):
		var ripe := clampf(fruit * 1.35 - trusses * 0.12, 0.0, UNRIPE_LIMIT)
		if fruit >= 1.0:
			ripe = clampf(1.24 - trusses * 0.12, 0.0, 1.0)
		_tomato_truss(points[i].lerp(points[i + 1], 0.5), i * 2.4 + 1.3, ripe)
		trusses += 1


## A compound leaf: toothed leaflets in pairs along an arching stalk, one more at the tip,
## and tiny ones in between.
func _tomato_leaf(base: Vector3, heading: float, length: float) -> void:
	const TOOTHED: Array[float] = [0.08, 0.34, 0.72, 0.74, 0.39, 0.83, 1.0, 0.85, 0.44, 0.75, 0.71, 0.35, 0.47, 0.41, 0.24, 0.025]
	var out := Vector3(cos(heading), 0.0, sin(heading))
	var points := PackedVector3Array([base])
	const STEPS := 6
	for i in range(1, STEPS + 1):
		var angle := lerpf(0.74, -0.52, float(i) / STEPS) + 0.17 * sin(heading * 2.1)
		points.append(points[i - 1] + (out * cos(angle) + Vector3.UP * sin(angle)) * length / STEPS)
	_mesh.stem(points, 0.012 + length * 0.014, 0.01, TOMATO_LEAF.lightened(0.12), length * 0.8, 0.4, PlantMesh.LEAFY, 5)
	var color := TOMATO_LEAF.lightened(_rng.randf() * 0.09)
	for i: int in [2, 3, 4, 5]:
		var flop := length * 0.8 * i / STEPS
		var big := i % 2 == 0 or i == 5
		var size := length * (0.445 if big else 0.19)
		for side: float in [-1.0, 1.0]:
			# Alternate the attachment points and fold the last pair toward the tip.
			var stagger := 0.22 + 0.19 * side * cos(heading + i)
			var joint := points[i].lerp(points[i - 1], stagger)
			var spread := 1.42 - 0.14 * i + 0.14 * sin(heading + i + side)
			var blade := size * (0.97 + 0.14 * side * sin(heading * 1.7 + i))
			var rise := 0.21 + 0.29 * side * cos(heading + i)
			var drop := -1.18 + 0.31 * sin(i + heading + side)
			_mesh.leaf(joint, heading + side * spread, rise, drop, blade, blade * 0.74, TOOTHED, color,
				{"flop": flop - length * 0.8 * stagger / STEPS, "cup": 0.24, "ruffle": 0.039 * blade})
	_mesh.leaf(points[STEPS], heading, -0.3, -0.9, length * 0.5, length * 0.31, TOOTHED, color, {"flop": length * 0.8, "cup": 0.18})


func _tomato_truss(base: Vector3, heading: float, ripe: float) -> void:
	var out := Vector3(cos(heading), 0.0, sin(heading))
	var line := PackedVector3Array([base, base + out * 0.3 + Vector3(0.0, 0.06, 0.0), base + out * 0.52 - Vector3(0.0, 0.1, 0.0),
		base + out * 0.6 - Vector3(0.0, 0.42, 0.0)])
	_mesh.stem(line, 0.026, 0.016, TOMATO_LEAF.lightened(0.2), 0.12, 0.2, PlantMesh.LEAFY, 5)
	for i in 4:
		var segment := 1 if i < 2 else 2
		var joint := line[segment].lerp(line[segment + 1], [0.0, 0.62, 0.25, 1.0][i])
		var side := Vector3(-out.z, 0.0, out.x) * (0.25 if i % 2 == 0 else -0.25)
		side += out * (0.066 * sin(heading + i * 1.7))
		var at := joint + side - Vector3.UP * (0.083 + 0.09 * (i % 2) + 0.042 * cos(heading + i))
		_mesh.stem([joint, joint + side * 0.57 + Vector3.UP * 0.026, joint + side * 0.92, at], 0.019, 0.014, TOMATO_LEAF, 0.12, 0.25, PlantMesh.LEAFY, 5)
		if ripe < 0.25:
			for petal in 5:
				_mesh.leaf(at, TAU * petal / 5.0, 0.3, -0.6, 0.1, 0.05, [0.7, 1.0, 0.0], Palette.BUTTER, {"healthy": 0.0, "vein": Palette.BUTTER})
			continue
		# Fruit nearest the stem colors first.
		var own := clampf(ripe * 1.25 - i * 0.09, 0.0, 1.0)
		var radius := lerpf(0.07, 0.196, smoothstep(0.2, 0.75, own)) * (1.0 + 0.081 * sin(heading - i * 1.7)) * _girth
		var color := GREEN_FRUIT.lerp(Color("e8a03c"), smoothstep(0.7, 0.86, own))
		color = color.lerp(Color("d03325"), smoothstep(0.84, 1.0, own))
		var shape := Basis.IDENTITY
		if _variety:
			color = GREEN_FRUIT.lerp(Color("ffc442"), smoothstep(0.7, 0.96, own))
			shape = Basis.from_scale(Vector3(0.86, 1.24, 0.86))
		var center := at - Vector3.UP * radius * shape.y.y
		_mesh.crop_part(GardenKit.TOMATO, center, radius, color, 0.12, 0.25, PlantMesh.RIGID, shape)
		_mesh.crop_part(GardenKit.CALYX, center, radius, Color.WHITE, 0.12, 0.25, PlantMesh.LEAFY, shape)


func _marigold(size: float, reach: float, fruit: float) -> void:
	var height := FULL_SIZE["marigold"].x * reach
	if size < 0.12:
		_seed_leaves(Vector3(0.0, 0.1, 0.0), 0.14, 0.05, MARIGOLD_LEAF)
	var branches := 1 + roundi(size * 5.0)
	for branch in branches:
		var heading := branch * 2.4
		var lean := 0.0 if branch == 0 else 0.3
		var top := Vector3(cos(heading) * lean * reach, height * (0.94 if branch == 0 else _rng.randf_range(0.68, 0.88)), sin(heading) * lean * reach)
		var knee := Vector3(top.x * 0.75, top.y * 0.45, top.z * 0.75)
		var points := PackedVector3Array([Vector3.ZERO, knee, top])
		_mesh.stem(points, 0.03 * reach + 0.008, 0.018 * reach + 0.006, MARIGOLD_LEAF.lightened(0.12), 0.1, 0.2)
		var pairs := 1 + roundi(size * 3.0)
		for i in pairs:
			var along := (i + 0.7) / (pairs + 0.4)
			var spot := points[0].lerp(points[1], along * 2.0) if along < 0.5 else points[1].lerp(points[2], along * 2.0 - 1.0)
			for side in 2:
				_marigold_leaf(spot, heading + i * 1.6 + PI * side, lerpf(0.14, 0.4, reach))
		if fruit >= 0.0:
			_marigold_bloom(top, 0.21, fruit)


## Finely divided: narrow leaflets in pairs, like a feather.
func _marigold_leaf(base: Vector3, heading: float, length: float) -> void:
	var direction := Vector3(cos(heading), 0.35, sin(heading)).normalized()
	_mesh.stem([base, base + direction * length], 0.01, 0.006, MARIGOLD_LEAF, length * 0.6, 0.3, PlantMesh.LEAFY, 4)
	for i in 4:
		for side: float in [-1.0, 1.0]:
			_mesh.blade(base + direction * length * (0.25 + i * 0.22), heading + side * 0.95, 0.3, -0.3,
				length * 0.42, length * 0.16, MARIGOLD_LEAF, length * 0.5)


func _marigold_bloom(at: Vector3, radius: float, ripe: float) -> void:
	var share := minf(radius / 0.34, 1.0)
	_mesh.crop_part(PlantMesh.BUD, at + Vector3.UP * 0.035 * share, 0.056 * share, MARIGOLD_LEAF.lightened(0.12),
		0.1, 0.25, PlantMesh.PETAL, Basis.from_scale(Vector3(1, 1.4, 1)))
	if ripe < 0.3:
		return
	var open := lerpf(0.27, 1.0, smoothstep(0.3, 1.0, ripe))
	var gold := Color("ffeaa6") if _variety else Color("f6b52e")
	var skirt := Color("f7b548") if _variety else Color("e58a22")
	# A narrow tuft at first, spreading into a full, frilled dome.
	var shape := Basis.from_scale(Vector3(open, lerpf(0.62, 0.9, open), open))
	_mesh.crop_part(PlantMesh.POMPOM, at + Vector3.UP * (0.085 * share + radius * 0.27 * open), radius * 0.95, gold,
		0.1, 0.25, PlantMesh.PETAL, shape, skirt)
