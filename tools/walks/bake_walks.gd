extends Node
## Finds the way each neighbor walks between home, stall and garden gate, in every garden, and
## writes it to data/walks.json. Run it again after moving a house, a stall, a path or anything solid:
##
##   godot --headless --path . res://tools/walks/bake_walks.tscn

const FILE := "res://data/walks.json"
const CELL := 0.5
const HALF := 76
## Off the path every step counts as this many, so they keep to the paths.
const ROUGH := 4.0
const ROOM := 0.42


func _ready() -> void:
	var walks := {}
	for place in Place.all():
		Session.start_solo(GnomeProfile.sanitize({}))
		Session._stand_in(place, Garden.new(), Weather.new(1, place.climate))
		var world := World.new()
		add_child(world)
		world._match_place()
		await get_tree().physics_frame
		await get_tree().physics_frame
		walks[place.id] = _walks_of(place.map(), world)
		world.free()
		Session.leave(false)
	var file := FileAccess.open(FILE, FileAccess.WRITE)
	file.store_string(JSON.stringify(walks, "\t", false).replace("\n\t\t\t\t", " ").replace("\n\t\t\t]", " ]") + "\n")
	print("walks written")
	get_tree().quit()


func _walks_of(map: MapData, world: World) -> Dictionary:
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(-HALF, -HALF, HALF * 2 + 1, HALF * 2 + 1)
	grid.cell_size = Vector2.ONE * CELL
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var query := PhysicsShapeQueryParameters3D.new()
	var body := CylinderShape3D.new()
	body.radius = ROOM
	body.height = 0.9
	query.shape = body
	query.collision_mask = Gnome.WORLD_LAYER
	var space := world.get_world_3d().direct_space_state
	for x in range(-HALF, HALF + 1):
		for y in range(-HALF, HALF + 1):
			var cell := Vector2i(x, y)
			var at := Vector2(cell) * CELL
			var ground := map.on_ground(at)
			var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(ground + Vector3.UP * 1.6, ground + Vector3.DOWN, Gnome.WORLD_LAYER))
			var foot: Vector3 = down.position if down else ground
			var on_deck := foot.y > ground.y + 0.1
			query.transform.origin = foot + Vector3.UP * 0.95
			var is_wet := not on_deck and (map.stream_distance(at) < 0.4 or map.pond_distance(at) < 0.6)
			# The lawn belongs to the players, who build there.
			var is_lawn := MapData.garden_distance(at) < 0.9
			grid.set_point_solid(cell, is_wet or is_lawn or foot.y - ground.y > 0.7 or not space.intersect_shape(query, 1).is_empty())
			grid.set_point_weight_scale(cell, lerpf(1.0, ROUGH, smoothstep(0.4, 1.6, map.path_distance(at))))
	var ways := {}
	for id in map.stalls:
		var out := (map.stalls[id] - map.market).normalized()
		var aside := out.orthogonal() * 2.05
		var best := {}
		# Round whichever end of the counter is nearer.
		for side: float in [-1.0, 1.0]:
			var behind := map.stalls[id] + out * MapData.TO_NEIGHBOR
			var corner := map.stalls[id] + out * 1.9 + aside * side
			var home := _way(grid, corner, map.porch(id) - map.home_facing(id) * 0.4)
			var gate := _way(grid, corner, Vector2(0, signf(map.paths[2][0].y) * (MapData.GARDEN_HALF.y + 1.2)))
			if home.is_empty() or gate.is_empty():
				continue
			home.insert(0, behind)
			gate.insert(0, behind)
			gate.append(Vector2(0, signf(gate[-1].y) * (MapData.GARDEN_HALF.y - 1.4)))
			var long := _length(home)
			if best.is_empty() or long < best.long:
				best = {"long": long, "home": home, "gate": gate}
		if best.is_empty():
			push_error("No way for %s in %s" % [id, map.land["home"]])
			continue
		print(map.land["home"], " ", id, " home ", snappedf(best.long, 0.1), " gate ", snappedf(_length(best.gate), 0.1), " points ", best.home.size())
		ways[id] = {"home": _flat(best.home), "gate": _flat(best.gate)}
		# On a festival evening they stand round the middle of the green, or along the bank of the pond.
		var porch := map.porch(id) - map.home_facing(id) * 0.4
		var middle := map.market + Vector2(0.4, 0.0)
		ways[id]["green"] = _flat(_way(grid, middle + middle.direction_to(map.stalls[id]) * 1.75, porch))
		var bank := map.pond.direction_to(map.fishing_bank)
		var turn: float = {"bramble": -0.27, "pip": 0.27, "burdock": -0.5, "wren": 0.5}[id]
		var shore := map.pond
		while map.pond_distance(shore) < 1.0 and shore.distance_to(map.pond) < 14.0:
			shore += bank.rotated(turn) * 0.1
		ways[id]["pond"] = _flat(_way(grid, shore, porch))
	return ways


func _way(grid: AStarGrid2D, from: Vector2, to: Vector2) -> PackedVector2Array:
	var line := grid.get_point_path(_open_cell(grid, from), _open_cell(grid, to))
	if line.is_empty():
		return line
	# Straighten the steps of the grid as long as the line stays open.
	var way := PackedVector2Array([line[0]])
	var i := 0
	while i < line.size() - 1:
		var next := mini(i + 10, line.size() - 1)
		while next > i + 1 and not _is_open(grid, line[i], line[next]):
			next -= 1
		way.append(line[next])
		i = next
	way[-1] = to
	return way


func _open_cell(grid: AStarGrid2D, at: Vector2) -> Vector2i:
	var near := Vector2i((at / CELL).round())
	var best := near
	var gap := INF
	for x in range(-4, 5):
		for y in range(-4, 5):
			var cell := near + Vector2i(x, y)
			if not grid.is_point_solid(cell) and at.distance_to(Vector2(cell) * CELL) < gap:
				gap = at.distance_to(Vector2(cell) * CELL)
				best = cell
	return best


func _is_open(grid: AStarGrid2D, from: Vector2, to: Vector2) -> bool:
	var steps := ceili(from.distance_to(to) / 0.2)
	var weight := maxf(grid.get_point_weight_scale(Vector2i((from / CELL).round())), grid.get_point_weight_scale(Vector2i((to / CELL).round())))
	for i in steps + 1:
		var cell := Vector2i((from.lerp(to, float(i) / steps) / CELL).round())
		if grid.is_point_solid(cell) or grid.get_point_weight_scale(cell) > weight + 0.8:
			return false
	return true


func _length(way: PackedVector2Array) -> float:
	var sum := 0.0
	for i in way.size() - 1:
		sum += way[i].distance_to(way[i + 1])
	return sum


func _flat(way: PackedVector2Array) -> Array:
	var numbers := []
	for point in way:
		numbers.append_array([snappedf(point.x, 0.01), snappedf(point.y, 0.01)])
	return numbers
