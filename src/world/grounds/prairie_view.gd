extends "res://src/world/grounds_view.gd"
## The tallgrass field, the creek bottom and the windmill hill of Prairie Rise. Each patch of the
## field looks as old as it is, and whoever is at home stands at its near side.

const RADIUS := 4.4
const SPACING := 0.66
const VISITOR_SIZE := 1.9
## How far the opening for a visitor lies from the middle of its patch.
const OPENING := 2.9
const FAR := 75.0
## Which plants fill a patch, and how large and how close they stand.
const LOOKS := {
	"green": [["tallgrass_green", 1.75, 1.0]],
	"gold": [["tallgrass_gold", 1.75, 1.0]],
	"spring": [["prairie_spring", 1.35, 0.55], ["short_grass", 1.9, 0.6]],
	"summer": [["prairie_summer", 1.45, 0.62], ["short_grass", 1.9, 0.5]],
	"dry": [["prairie_dry", 1.45, 0.62], ["short_grass", 1.9, 0.5]],
	"short": [["short_grass", 1.35, 1.0]],
	"sown": [["short_grass", 1.35, 0.75], ["seedlings", 1.5, 0.5]],
}

var _patches: Array[Node3D] = []
var _visitors: Dictionary[String, Node3D] = {}
var _sunflowers: Node3D
var _tumbleweed: Node3D
var _meshes: Dictionary[String, Mesh] = {}


func _furnish() -> void:
	for what: String in _work.SPOTS:
		if what == "windmill":
			continue
		var visitor := Node3D.new()
		var at := _mark_at(what)
		visitor.position = _map.on_ground(at)
		visitor.rotation.y = _toward(_spot(what), Vector2.ZERO) if what.begins_with("patch/") else _toward(at, _nearest_walk(at))
		add_child(visitor)
		_visitors[what] = visitor
	for i in _work.PATCHES:
		var patch := Node3D.new()
		add_child(patch)
		_patches.append(patch)
	_add_crossing()
	_add_hill()


## Visitors to a patch stand at the side people come from.
func _mark_at(what: String) -> Vector2:
	return _spot(what).move_toward(Vector2.ZERO, OPENING) if what.begins_with("patch/") else _spot(what)


func _nearest_walk(at: Vector2) -> Vector2:
	var best := Vector2.ZERO
	for walk: Array in [_map.land["grounds"]["creek"]["walk"], _map.land["grounds"]["windmill"]["walk"]]:
		for i in walk.size() - 1:
			var closest := Geometry2D.get_closest_point_to_segment(at, MapData.point_of(walk[i]), MapData.point_of(walk[i + 1]))
			if best == Vector2.ZERO or at.distance_to(closest) < at.distance_to(best):
				best = closest
	return best


## Flat stones where the path fords the creek, and the stump a beaver left beside it.
func _add_crossing() -> void:
	var creek: MapData.Stream = _map.streams[0]
	var from := Vector2(-39.1, 41.8)
	var to := Vector2(-43.3, 45.7)
	for i in 6:
		var at := from.lerp(to, (i + 0.5) / 6.0) + (to - from).normalized().orthogonal() * 0.13 * sin(i * 2.6)
		if creek.distance(at) > 0.9:
			continue
		var stone := StaticBody3D.new()
		stone.position = Vector3(at.x, creek.level, at.y)
		stone.rotation.y = i * 1.3
		add_child(stone)
		GardenKit.part(stone, MODELS.BANK, GardenKit.Finish.MASONRY, Color("cfc4b2").darkened(0.05 * (i % 3)), Vector3(0, -0.12, 0), Vector3.ZERO, Vector3(0.78, 0.5, 0.66))
	var stump := StaticBody3D.new()
	stump.position = _map.on_ground(Vector2(-47.2, 42.6))
	add_child(stump)
	var model := MODELS.build("beaver_stump")
	model.scale = Vector3.ONE * 1.5
	stump.add_child(model)
	Props.add_box(stump, Vector3(0.9, 1.2, 0.9), Vector3.UP * 0.6)


func _add_hill() -> void:
	var top := MapData.point_of(_map.land["grounds"]["windmill"]["top"])
	_backdrop.add_wind_pump(top)
	var tank := StaticBody3D.new()
	tank.position = _map.on_ground(top + Vector2(3.2, 1.0))
	add_child(tank)
	tank.add_child(MODELS.build("stock_tank"))
	Props.add_box(tank, Vector3(1.7, 1.2, 1.7), Vector3.UP * 0.1)
	_sunflowers = Node3D.new()
	add_child(_sunflowers)
	for i in 9:
		var at := _spot("windmill") + Vector2.from_angle(-PI * 0.5 + (i - 4) * 0.42) * (1.5 + 0.35 * (i % 3))
		var clump := MODELS.build("wild_sunflowers")
		clump.position = _map.on_ground(at)
		clump.rotation.y = 0.25 * sin(i * 2.0)
		clump.scale = Vector3.ONE * (1.55 + 0.15 * (i % 3))
		_sunflowers.add_child(clump)
	_tumbleweed = MODELS.build("tumbleweed")
	_tumbleweed.position = _map.on_ground(_spot("windmill") + Vector2(0.0, -0.7))
	_tumbleweed.scale = Vector3.ONE * 1.8
	add_child(_tumbleweed)
	Paint.shelter(_tumbleweed)


# --- What changes ---------------------------------------------------------------------------------

func _show(day: int, hour: float, market: Market) -> void:
	for i in _patches.size():
		_plant(i, _look(i, day, market))
	for what in _visitors:
		var number := int(what.get_slice("/", 1))
		_welcome(_visitors[what], _work.on_hill(day, market) if what == "hill" else _work.by_water(number, day, market) if what.begins_with("creek/") else _work.visitor(number, day, market))
	_sunflowers.visible = _work.has_sunflowers(day)
	_tumbleweed.visible = not _sunflowers.visible and not _work.is_done("windmill", day, hour, market)


func _look(patch: int, day: int, market: Market) -> String:
	var season := GardenCalendar.season_of(day)
	match _work.stage(patch, day, market):
		_work.Stage.TALL:
			return "green" if season < GardenCalendar.Season.AUTUMN else "gold"
		_work.Stage.FLOWERS:
			return ["spring", "summer", "dry", "dry"][season]
	return "sown" if _work.is_sown(patch, market) else "short"


func _plant(patch: int, look: String) -> void:
	var bed := _patches[patch]
	if bed.get_meta("look", "") == look:
		return
	bed.set_meta("look", look)
	for old in bed.get_children():
		old.queue_free()
	var middle := _spot("patch/%d" % patch)
	var clear := _mark_at("patch/%d" % patch)
	var rng := RandomNumberGenerator.new()
	rng.seed = patch + 5
	for plant: Array in LOOKS[look]:
		var poses: Array[Transform3D] = []
		var tints: Array[Color] = []
		var steps := ceili(RADIUS / SPACING)
		for x in range(-steps, steps + 1):
			for z in range(-steps, steps + 1):
				var at := middle + (Vector2(x, z) + Vector2(rng.randf_range(-0.42, 0.42), rng.randf_range(-0.42, 0.42))) * SPACING
				var roll := rng.randf()
				var turn := rng.randf() * TAU
				var size: float = plant[1] * rng.randf_range(0.82, 1.14)
				# A ragged edge, and a way in to the visitor.
				var reach := RADIUS * (1.0 + 0.09 * sin((at - middle).angle() * 5.0 + patch))
				var from_middle := at.distance_to(middle)
				if roll > plant[2] or from_middle > reach or at.distance_to(clear) < 1.35 or Geometry2D.get_closest_point_to_segment(at, clear, clear.move_toward(Vector2.ZERO, 3.0)).distance_to(at) < 1.0:
					continue
				size *= lerpf(1.0, 0.72, smoothstep(0.75, 1.0, from_middle / reach))
				poses.append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), _map.on_ground(at)))
				tints.append(Color.WHITE.darkened(rng.randf() * 0.14))
		if not _meshes.has(plant[0]):
			_meshes[plant[0]] = _mesh_of(plant[0])
		var group := _draw_plants(_meshes[plant[0]], poses, tints)
		group.reparent(bed, false)
		group.visibility_range_end = FAR
		group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _welcome(home: Node3D, id: String) -> void:
	if home.get_meta("life", "") == id:
		return
	home.set_meta("life", id)
	for old in home.get_children():
		old.queue_free()
	if id == "":
		return
	var model := MODELS.build(id)
	model.scale = Vector3.ONE * VISITOR_SIZE
	home.add_child(model)
	Paint.shelter(model)
