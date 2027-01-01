class_name FestivalView
extends Node3D
## What stands on the market green or floats on the pond during a festival evening. See FestivalEvening.

const TABLE := preload("res://assets/models/structures/festival_table.glb")
const LANTERN := preload("res://assets/models/structures/paper_lantern.glb")
const HUNG_LANTERN := preload("res://assets/models/structures/paper_lantern_hung.glb")
const PAPER := preload("res://assets/models/structures/paper_lantern_pane.glb")
const TREE := preload("res://assets/models/structures/wassail_tree.glb")
const ROSETTES: Array[PackedScene] = [preload("res://assets/models/market/ribbon_first.glb"), preload("res://assets/models/market/ribbon_grower.glb"),
	preload("res://assets/models/market/ribbon_friend.glb"), preload("res://assets/models/market/ribbon_wild.glb")]
const SUPPER := {
	"soup": [preload("res://assets/models/market/picnic_soup.glb"), Vector2(0.05, -0.05), 1.15],
	"bread": [preload("res://assets/models/market/tea_bread.glb"), Vector2(-0.5, 0.12), 1.0],
	"salad": [preload("res://assets/models/market/picnic_salad.glb"), Vector2(0.5, 0.22), 1.0],
	"jam": [preload("res://assets/models/market/picnic_jam.glb"), Vector2(-0.12, 0.5), 1.0],
	"posy": [preload("res://assets/models/market/picnic_posy.glb"), Vector2(0.1, -0.5), 1.1],
}
const CUPS: Array[PackedScene] = [preload("res://assets/models/market/tea_cup_blue.glb"), preload("res://assets/models/market/tea_cup_cream.glb")]
## Tablecloths by season. The winter tree needs none.
const CLOTHS := {"spring": Color("ffe9e2"), "autumn": Color("ffd9a0")}
const TABLE_TOP := 0.665
const STUMP_TOP := 0.44
## Where lanterns hang in the tree: the angle, the height and how far out. tools/models/village.py has the same list.
const BOUGHS: Array[Vector3] = [Vector3(0, 1.02, 0.78), Vector3(0.75, 1.3, 0.86), Vector3(1.5, 1.08, 0.74), Vector3(2.35, 1.42, 0.8),
	Vector3(3.05, 1.0, 0.82), Vector3(3.8, 1.34, 0.76), Vector3(4.6, 1.12, 0.84), Vector3(5.45, 1.46, 0.72)]
## The colors of the bulbs overhead.
const BULBS: Array[Color] = [Color("ffd27a"), Color("ff9d7a"), Color("b9e08f"), Color("8fd0e0")]
const PAPER_GLOW := Color("ffb45e")
const TREE_GLOW := Color("ffcf8a")
const LAMP_COLOR := Color("ffc98a")
## Two from each neighbor.
const NEIGHBORS_LIGHTS := 8
## Seconds until a lantern on the pond has drifted to its place.
const DRIFT := 45.0
## A tune for the bells, as steps above the first note.
const TUNE: Array[int] = [0, 4, 7, 9, 7, 4, 5, 2, 0]
const BEAT := 0.42

var _map: MapData
var _shown := ""
var _glows: Array[ShaderMaterial] = []
var _lamps: Array[OmniLight3D] = []
var _floats: Array[Dictionary] = []
var _brought: Node3D
var _solid: StaticBody3D
var _time := 0.0
var _note := -1
var _next_note := 0.0


func build(map: MapData) -> void:
	_map = map
	Session.garden_changed.connect(func(patch: Dictionary) -> void:
		if patch.has("folk"):
			refresh()
		if patch.has("evening") or (patch.has("brought") and patch.brought.what in ["tree", "bees", "away", "spring"]):
			_note = 0
			_next_note = 0.6)
	Session.garden_replaced.connect(refresh)
	refresh()


static func is_on() -> bool:
	return Session.is_active() and FestivalEvening.is_on(Session.garden.market.folk, Place.here, Session.clock.day)


func refresh() -> void:
	var evening := Session.garden.market.folk.evening
	var now := "%d %s" % [evening.day, evening.place] if is_on() else ""
	if now != _shown:
		_shown = now
		_clear()
		if now != "":
			_set_out(GardenCalendar.season_name(evening.day))
	if now != "":
		_show_brought(GardenCalendar.season_name(evening.day), evening.entries)


func _clear() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_glows.clear()
	_lamps.clear()
	_floats.clear()
	_brought = null
	_solid = null


func _set_out(season: String) -> void:
	_brought = Node3D.new()
	add_child(_brought)
	_hang_strings()
	if season == "summer":
		for i in NEIGHBORS_LIGHTS:
			_launch(i, -1)
		return
	var middle := Node3D.new()
	middle.position = _map.on_ground(_map.market + Vector2(0.4, 0.0))
	add_child(middle)
	_brought.reparent(middle, false)
	if season == "winter":
		GardenKit.part(middle, TREE, GardenKit.Finish.JOINERY, Color.WHITE, Vector3.UP * STUMP_TOP)
		for i in 4:
			_hang(i * 2 + 1, middle)
		_light(middle, Vector3(0, 2.45, 0), 5.0, 1.6)
		return
	GardenKit.part(middle, TABLE, GardenKit.Finish.WOOL, CLOTHS[season])
	_solid = StaticBody3D.new()
	middle.add_child(_solid)
	var shape := CollisionShape3D.new()
	var round_shape := CylinderShape3D.new()
	round_shape.radius = 1.08
	round_shape.height = 1.3
	shape.shape = round_shape
	_solid.add_child(shape)
	_light(middle, Vector3(0, 2.1, 0), 5.0, 1.3)
	if season == "spring":
		for dish: String in SUPPER:
			var on: Array = SUPPER[dish]
			GardenKit.part(middle, on[0], GardenKit.Finish.JOINERY, Color.WHITE, Vector3(on[1].x, TABLE_TOP, on[1].y), Vector3.ZERO, Vector3.ONE * on[2])
		for i in 8:
			var a := (i + 0.5) * TAU / 8.0
			GardenKit.part(middle, CUPS[i % 2], GardenKit.Finish.JOINERY, Color.WHITE, Vector3(cos(a) * 0.86, TABLE_TOP, sin(a) * 0.86), Vector3(0, i * 50, 0))
	else:
		# The neighbors have entered something already.
		var i := 0
		for species: String in ["pumpkin", "beet", "carrot", "apple"]:
			if Species.find(species):
				_show_crop(middle, species, i, i)
			i += 1


## Bulbs on a cord from awning to awning, all round the green.
func _hang_strings() -> void:
	var ids: Array = _map.stalls.keys()
	ids.sort_custom(func(a: String, b: String) -> bool:
		var from := (_map.stalls[a] - _map.market).rotated(-(_map.paths[2][-2] - _map.market).angle())
		var to := (_map.stalls[b] - _map.market).rotated(-(_map.paths[2][-2] - _map.market).angle())
		return fposmod(from.angle(), TAU) < fposmod(to.angle(), TAU))
	var glows: Array[ShaderMaterial] = []
	for color in BULBS:
		var glass: ShaderMaterial = Paint.toon(color).duplicate()
		glass.set_shader_parameter("glow", color)
		glows.append(glass)
		_glows.append(glass)
	for i in ids.size() - 1:
		var from := _post(ids[i])
		var to := _post(ids[i + 1])
		var count := 9
		var before := from
		for step in range(1, count + 1):
			var share := float(step) / count
			var at := from.lerp(to, share) + Vector3.DOWN * 0.42 * 4.0 * share * (1.0 - share)
			var cord := Paint.part(self, Paint.tube(0.012, 0.012, before.distance_to(at), 6), Color("6b5137"), (before + at) / 2.0)
			cord.quaternion = Quaternion(Vector3.UP, before.direction_to(at))
			before = at
			if step < count:
				Paint.part(self, Paint.tube(0.022, 0.03, 0.05, 10), Color("4d4238"), at + Vector3.DOWN * 0.02)
				Paint.part(self, Paint.ball(0.058), Color.WHITE, at + Vector3.DOWN * 0.085, Vector3.ZERO, Vector3(1, 1.18, 1)).material_override = glows[(step + i) % glows.size()]
		_light(self, (from + to) / 2.0 + Vector3.DOWN * 0.7, 4.0, 0.7)


func _post(id: String) -> Vector3:
	var out := (_map.stalls[id] - _map.market).normalized()
	return _map.on_ground(_map.stalls[id] + out * 0.5) + Vector3.UP * 2.3


func _light(parent: Node3D, at: Vector3, far: float, bright: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = LAMP_COLOR
	lamp.omni_range = far
	lamp.omni_attenuation = 1.3
	lamp.set_meta("bright", bright)
	parent.add_child(lamp)
	_lamps.append(lamp)


func _show_brought(season: String, entries: Array) -> void:
	if season == "summer":
		while _floats.size() < entries.size() + NEIGHBORS_LIGHTS:
			_launch(_floats.size(), _floats.size() - NEIGHBORS_LIGHTS)
		return
	for i in range(_brought.get_child_count(), entries.size()):
		var spot := Node3D.new()
		_brought.add_child(spot)
		if season == "winter":
			_hang((i * 2) % 8, spot)
		elif season == "autumn":
			_show_crop(spot, entries[i].what, i + 4, entries[i].get("prize", i))
		elif entries[i].what != FestivalEvening.NOBODY:
			_show_crop(spot, entries[i].what, i + 4, -1)


## A crop on the table, on the inner ring for the neighbors' own and the outer ring for the players', with a rosette in front.
func _show_crop(parent: Node3D, species: String, number: int, prize: int) -> void:
	var is_guest := number >= 4
	var a := (number - 4) * TAU / 12.0 + 0.26 if is_guest else (number + 0.5) * TAU / 4.0
	var ring := 0.78 if is_guest else 0.36
	var at := Vector3(cos(a) * ring, TABLE_TOP, sin(a) * ring)
	var mesh := picked(Species.find(species))
	var box := mesh.get_aabb()
	var size := (0.3 if is_guest else 0.36) / maxf(box.size[box.size.max_axis_index()], 0.01)
	var model := MeshInstance3D.new()
	model.mesh = mesh
	model.scale = Vector3.ONE * size
	model.position = at - Vector3(box.get_center().x, box.position.y, box.get_center().z).rotated(Vector3.UP, -a) * size
	model.rotation.y = -a
	parent.add_child(model)
	if prize >= 0 and is_guest:
		var out := Vector3(cos(a), 0, sin(a))
		var rosette := GardenKit.part(parent, ROSETTES[prize % ROSETTES.size()], GardenKit.Finish.WOOL, Color.WHITE, at + out * 0.2 + Vector3.UP * 0.075, Vector3.ZERO, Vector3.ONE * 0.5)
		rosette.rotation = Vector3(-0.5, atan2(out.x, out.z), 0)


## A crop as it lies in a basket: a bunch of flowers, a sprig, one fruit or root, or a whole head.
static func picked(species: Species) -> ArrayMesh:
	if species.id in ["marigold", "pea", "tomato"]:
		return PlantShapes.cutting(species)
	if species.picture == "flower":
		return PlantShapes.posy(species)
	var look := PlantForms.look_for(species.id) if species.id not in ["radish", "lettuce"] else {}
	if look.has("fruit") or look.has("root"):
		return PlantShapes.sample(species)
	# Of leaves, stems and heads there is only the whole plant.
	return PlantShapes.mesh_for(species, {"size": 1.0, "fruit": -1.0, "bare": false}, 0)


func _lantern(parent: Node3D, at: Vector3, size: float, tint := PAPER_GLOW, frame := LANTERN) -> Node3D:
	var lantern := Node3D.new()
	parent.add_child(lantern)
	lantern.position = at
	lantern.scale = Vector3.ONE * size
	GardenKit.part(lantern, frame, GardenKit.Finish.JOINERY, Color.WHITE)
	var glass: ShaderMaterial = Paint.toon(tint).duplicate()
	glass.set_shader_parameter("glow", tint.darkened(0.12))
	# The paper is painted from bright by the candle to amber at the rim, and glows that way.
	glass.set_shader_parameter("painted_glow", true)
	glass.set_meta("glow", 0.15)
	_glows.append(glass)
	Paint.part(lantern, GardenKit.mesh(PAPER), Color.WHITE).material_override = glass
	return lantern


func _hang(bough: int, parent: Node3D) -> void:
	var on := BOUGHS[bough % BOUGHS.size()]
	var at := Vector3(cos(on.x) * on.z, on.y + 0.16 + STUMP_TOP, sin(on.x) * on.z)
	var lantern := _lantern(parent, at + Vector3.DOWN * 0.34, 0.62, TREE_GLOW.lerp(BULBS[bough % 2], 0.25), HUNG_LANTERN)
	lantern.rotation.y = -on.x


## Lets a lantern go from the bank. "by" is the number of the entry, or -1 for a neighbor's.
func _launch(number: int, by: int) -> void:
	var lantern := _lantern(self, Vector3.ZERO, 1.35, BULBS[number % 4].lerp(PAPER_GLOW, 0.75))
	var way := _map.fishing_bank.direction_to(_map.pond)
	var side := way.orthogonal()
	var fan := (number % 5 - 2) * 0.55 + sin(number * 2.4) * 0.3
	var goal := _map.pond + side * fan * _map.pond_radius * 0.34 - way * _map.pond_radius * (0.3 - 0.13 * (number % 4))
	_floats.append({"node": lantern, "from": _map.fishing_bank + way * 1.5 + side * (fan * 0.5 if by < 0 else 0.0), "to": goal, "age": 0.0, "turn": number * 1.3})
	if number % 3 == 0:
		_light(lantern, Vector3.UP * 0.5, 4.0, 1.2)


func light_up(night: float, delta: float) -> void:
	if _shown == "":
		return
	_time += delta
	for i in _glows.size():
		var flicker := 1.0 if Settings.less_motion else 0.93 + 0.07 * sin(_time * (5.0 + i % 3) + i * 1.7)
		_glows[i].set_shader_parameter("glow_strength", (_glows[i].get_meta("glow", 0.6) + night * 0.75) * flicker)
	for lamp in _lamps:
		lamp.light_energy = night * float(lamp.get_meta("bright"))
		lamp.visible = night > 0.01
	for one in _floats:
		one.age += delta
		var share := 1.0 - exp(-3.0 * one.age / DRIFT)
		var at: Vector2 = (one.from as Vector2).lerp(one.to, share)
		var bob := 0.0 if Settings.less_motion else sin(_time * 1.1 + one.turn)
		at += Vector2(cos(_time * 0.11 + one.turn), sin(_time * 0.09 + one.turn)) * 0.35 * share
		one.node.position = Vector3(at.x, MapData.WATER_LEVEL + 0.03 + 0.012 * bob, at.y)
		one.node.rotation = Vector3(0.03 * bob, one.turn + _time * 0.03, 0.03 * sin(_time * 0.9 + one.turn))
	if _note >= 0:
		_next_note -= delta
		if _next_note <= 0.0:
			_next_note = BEAT * (2.0 if _note % 4 == 3 else 1.0)
			var middle := _map.on_ground(FestivalEvening.middle(_map, Session.clock.day)) + Vector3.UP * 1.5
			Sounds.play_at("cue_discover", middle, -9.0, "Effects", 0.75 * pow(2.0, TUNE[_note] / 12.0))
			_note = _note + 1 if _note < TUNE.size() - 1 else -1
