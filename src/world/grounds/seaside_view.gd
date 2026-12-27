extends "res://src/world/grounds_view.gd"
## The beach, rock pools, olive terraces and lavender hill of the Seaside Terrace, and the sea
## that rises and falls.

const TIDES := GROUNDS.SEASIDE
const SHAPE := MapData.SHAPE
const WICKER := preload("res://assets/models/basket.glb")
const BASKET_SIZE := 1.9
## Light catches the edge of the water, and the middle is clear.
const POOL_WATER := Color(0.48, 0.77, 0.78, 0.30)

## The hour can jump by a whole night, and the sea should not leap along with it.
const TIDE_SPEED := 1.5

var _bushes: Array[MultiMeshInstance3D] = []
var _fruit: Node3D
var _prunings: Node3D
var _rise := INF


func _furnish() -> void:
	_add_terraces()
	_add_shelf()
	_add_lavender()
	for i in TIDES.POOLS:
		var at := _spot("pool/%d" % i)
		var pool := Node3D.new()
		pool.position = _map.on_ground(at)
		pool.rotation.y = _toward(at, Vector2.ZERO)
		add_child(pool)
		pool.add_child(MODELS.rock_pool(Roamer.POOL, i))
		var surface := Paint.part(pool, Paint.tube(1.06, 1.06, 0.004, 40), Color.WHITE, Vector3.UP * float(Roamer.POOL.water))
		surface.scale.z = 0.92
		surface.material_override = _pool_water()
		surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var basket := GardenKit.part(self, WICKER, GardenKit.Finish.WICKER, Color.WHITE, _map.on_ground(_spot("olives")) + Vector3.UP * 0.32 * BASKET_SIZE)
	basket.scale = Vector3.ONE * BASKET_SIZE
	_fruit = Node3D.new()
	basket.add_child(_fruit)
	for i in 22:
		var at := Vector2.from_angle(i * 2.4) * 0.13 * sqrt(i / 22.0)
		Paint.part(_fruit, Paint.ball(0.038), Color("5b4a63") if i % 3 else Color("8a9a4c"), Vector3(at.x, -0.07 + 0.015 * (i % 3), at.y))
	_prunings = NodesView.make_material("wood")
	_prunings.position = _map.on_ground(_spot("olives") + Vector2(0.9, 0.3))
	_prunings.scale = Vector3.ONE * 1.6
	add_child(_prunings)


static func _pool_water() -> StandardMaterial3D:
	var clear := StandardMaterial3D.new()
	clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	clear.albedo_color = POOL_WATER
	clear.roughness = 0.08
	clear.metallic_specular = 0.6
	return clear


func _mark_width(what: String) -> float:
	return 1.7 if what.begins_with("pool/") else 0.9


## Dry-stone risers hold up each step, with a gap where the path climbs.
func _add_terraces() -> void:
	var olives: Dictionary = _map.land["grounds"]["olives"]
	for away: float in SHAPE.TERRACES:
		var from := deg_to_rad(olives["from"] + 9.0)
		var to := deg_to_rad(olives["to"] - 9.0)
		var count := roundi((to - from) * away / 1.3)
		for i in count:
			var angle := lerpf(from, to, (i + 0.5) / count)
			if absf(angle_difference(angle, deg_to_rad(olives["gate"]))) * away < 5.2:
				continue
			var out := Vector2.from_angle(angle)
			var low := _map.height_at(out.x * (away - 0.3), out.y * (away - 0.3))
			var high := _map.height_at(out.x * (away + 1.6), out.y * (away + 1.6))
			if high - low < 0.5:
				continue
			for row in 3:
				var at := out * (away + 0.35 + row * 0.1) + out.orthogonal() * (row % 2 - 0.5) * 0.5
				var turn := Basis(Vector3.UP, -angle + _rng.randf_range(-0.08, 0.08))
				_stones.append(Transform3D(turn.scaled_local(Vector3(0.62, 0.47, _rng.randf_range(1.3, 1.55))), Vector3(at.x, lerpf(low + 0.14, high - 0.2, row / 2.0), at.y)))
				_tints.append(STONE.lerp(OLD_STONE, _rng.randf()).darkened(0.08))
			var middle := out * (away + 0.75)
			Props.add_box(_walls, Vector3(1.2, high - low, 1.4), Vector3(middle.x, (low + high) / 2.0, middle.y), Basis(Vector3.UP, -angle))


## Rocks and weed on the shelf, and a line of weed along the beach where the last tide turned.
func _add_shelf() -> void:
	var weed: Array[Transform3D] = []
	var greens: Array[Color] = []
	var pools: Dictionary = _map.land["grounds"]["pools"]
	var is_clear := func(at: Vector2, gap: float) -> bool:
		return _map.path_distance(at) > gap and range(TIDES.POOLS).all(func(pool: int) -> bool: return _spot("pool/%d" % pool).distance_to(at) > gap + 1.0)
	for i in 34:
		var angle := deg_to_rad(_rng.randf_range(pools["from"] + 3.0, pools["to"] - 3.0))
		var at := Vector2.from_angle(angle) * _rng.randf_range(51.0, 71.0)
		var size := _rng.randf_range(0.35, 1.05)
		if not is_clear.call(at, 1.0 + size):
			continue
		var body := StaticBody3D.new()
		body.position = _map.on_ground(at)
		body.rotation.y = _rng.randf() * TAU
		add_child(body)
		GardenKit.part(body, MODELS.BANK, GardenKit.Finish.MASONRY, Color("d9cbb4").darkened(_rng.randf() * 0.14), Vector3.UP * size * 0.12, Vector3.ZERO, Vector3(1.4, 0.95, 1.1) * size)
		if size > 0.5:
			Props.add_box(body, Vector3(1.9, 0.9, 1.5) * size, Vector3.UP * size * 0.3)
	for i in 230:
		var on_shelf := i % 2 == 0
		var angle := deg_to_rad(_rng.randf_range(pools["from"] + 3.0, pools["to"] - 3.0) if on_shelf else _rng.randf_range(-55.0, 25.0))
		var at := Vector2.from_angle(angle) * (_rng.randf_range(51.0, 68.0) if on_shelf else 55.0 + 0.8 * sin(angle * 23.0) + _rng.randf_range(-0.4, 0.4))
		if not is_clear.call(at, 0.9):
			continue
		weed.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(1.1, 2.0)), _map.on_ground(at)))
		greens.append(Color.WHITE.darkened(_rng.randf() * 0.25))
	var strand := FindMesh.new()
	for i in 3:
		MODELS._strap(strand, Vector3(-0.2 + 0.12 * i, 0.02, -0.18), Vector3(-0.12 + 0.2 * i, 0.02, 0.2), 0.05)
	_draw_plants(strand.finish(PlantShapes.material()), weed, greens)


## Clipped rows round the hill. They flower in summer, and are silver-green for the rest of the year.
func _add_lavender() -> void:
	var top := MapData.point_of(_map.land["grounds"]["lavender"]["top"])
	var poses: Array[Transform3D] = []
	for ring in 5:
		var away := 4.2 + 1.75 * ring
		var count := roundi(TAU * away / 0.78)
		for i in count:
			var at := top + Vector2.from_angle(TAU * i / count) * away
			if _map.path_distance(at) < 1.25 or at.length() < MapData.EDGE_RADIUS + 1.4 or at.length() > _map.edge - 1.8 or _map.ground_at(at) != "lavender":
				continue
			if _map.land["trees"].any(func(tree: Array) -> bool: return MapData.point_of(tree).distance_to(at) < 1.4):
				continue
			poses.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(1.15, 1.5)), _map.on_ground(at)))
	for id: String in ["lavender_bush", "lavender_flowers"]:
		var model: Node3D = MODELS.build(id)
		_bushes.append(_draw_plants((model.get_child(0) as MeshInstance3D).mesh, poses))
		model.free()
	# A seat at the top, turned to the sea.
	var seat := StaticBody3D.new()
	seat.position = _map.on_ground(top + Vector2(-1.4, -0.6))
	seat.rotation.y = -PI / 2.0
	add_child(seat)
	GardenKit.part(seat, Landmark.BENCH, GardenKit.Finish.JOINERY, Color.WHITE)
	Props.add_box(seat, Vector3(2.4, 0.6, 0.9), Vector3(0.0, 0.3, 0.05))
	Props.add_box(seat, Vector3(2.4, 1.3, 0.15), Vector3(0.0, 0.65, 0.48))


# --- What changes ---------------------------------------------------------------------------------

func _show(day: int, hour: float, market: Market) -> void:
	var in_flower: bool = TIDES.in_flower(day)
	_bushes[0].visible = not in_flower
	_bushes[1].visible = in_flower
	_fruit.visible = TIDES.in_fruit(day) and TIDES.is_done("olives", day, hour, market)
	_prunings.visible = not TIDES.in_fruit(day) and not TIDES.is_done("olives", day, hour, market)


func _state() -> String:
	var nights := Session.garden.market.nights
	var hour := Session.clock.hour
	return "%s %d %s" % [super(), TIDES.low_water(nights, hour), TIDES.pools_open(nights, hour)]


func _animate(delta: float) -> void:
	var rise := TIDES.rise(Session.garden.market.nights, Session.clock.hour)
	_rise = rise if _rise == INF else lerpf(_rise, rise, 1.0 - exp(-TIDE_SPEED * delta))
	_backdrop.sea_view.position.y = _map.sea + _rise
	_ground.set_shader_parameter("sea_level", _map.sea + _rise)
