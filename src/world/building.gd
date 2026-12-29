class_name Building
extends Node3D
## A garden building: a roof that melts away while it is between the camera and the gnome below it,
## the glass of a greenhouse, roses that follow the seasons, and what is solid about it all.
##
## The model with a building's own name is what always shows. Its roof is NAME_roof.glb. Everybody
## sees the roof come and go for themselves.

const MODEL := "res://assets/models/structures/%s.glb"
const GONE_IN := 0.22
## Once a roof is away it stays so a little longer, or it would flicker at the edge.
const HOLD := 0.3
const AIM_REACH := 7.0
## Panes of the greenhouse: half its width and depth, the sill, the eaves and the ridge.
const PANES := {"half": Vector2(2.1, 1.3), "sill": 0.57, "eave": 1.72, "ridge": 2.55, "door": 0.5}
## The roof of each: from its eaves up to its ridge.
const ROOFS: Dictionary[String, AABB] = {
	"potting_shed": AABB(Vector3(-1.6, 1.66, -1.45), Vector3(3.2, 1.15, 2.9)),
	"covered_bench": AABB(Vector3(-1.5, 1.68, -0.8), Vector3(3.0, 0.75, 1.52)),
	"pergola": AABB(Vector3(-2.4, 1.95, -1.6), Vector3(4.8, 0.55, 3.2)),
	"gazebo": AABB(Vector3(-2.3, 1.95, -2.3), Vector3(4.6, 1.15, 4.6)),
	"greenhouse": AABB(Vector3(-2.15, 1.7, -1.4), Vector3(4.3, 1.0, 2.8)),
	"beach_hut": AABB(Vector3(-1.4, 1.95, -1.45), Vector3(2.8, 1.0, 2.4)),
	"tea_house": AABB(Vector3(-2.1, 2.05, -2.1), Vector3(4.2, 1.1, 4.2)),
	"mountain_shelter": AABB(Vector3(-2.3, 1.62, -1.6), Vector3(4.6, 1.05, 3.2)),
}
## What gnomes bump into, and what a look can land on. Each has its middle and its size, and some of
## them how far they are turned.
const SOLIDS: Dictionary[String, Array] = {
	"potting_shed": [
		[Vector3(0, 0.9, -1.2), Vector3(2.8, 1.8, 0.12)], [Vector3(-1.35, 0.9, 0), Vector3(0.12, 1.8, 2.5)], [Vector3(1.35, 0.9, 0), Vector3(0.12, 1.8, 2.5)],
		[Vector3(-1.08, 0.9, 1.2), Vector3(0.62, 1.8, 0.14)], [Vector3(1.08, 0.9, 1.2), Vector3(0.62, 1.8, 0.14)],
		[Vector3(0, 0.37, -0.87), Vector3(2.5, 0.74, 0.56)]],
	"covered_bench": [
		[Vector3(0, 0.24, 0.05), Vector3(2.5, 0.48, 0.6)], [Vector3(0, 0.86, -0.5), Vector3(2.6, 1.72, 0.14)],
		[Vector3(-1.25, 0.86, 0.42), Vector3(0.14, 1.72, 0.14)], [Vector3(1.25, 0.86, 0.42), Vector3(0.14, 1.72, 0.14)],
		[Vector3(-1.25, 0.6, 0), Vector3(0.1, 0.5, 0.9)], [Vector3(1.25, 0.6, 0), Vector3(0.1, 0.5, 0.9)]],
	"pergola": [
		[Vector3(-2.05, 0.95, -1.25), Vector3(0.22, 1.9, 0.22)], [Vector3(0, 0.95, -1.25), Vector3(0.22, 1.9, 0.22)], [Vector3(2.05, 0.95, -1.25), Vector3(0.22, 1.9, 0.22)],
		[Vector3(-2.05, 0.95, 1.25), Vector3(0.22, 1.9, 0.22)], [Vector3(0, 0.95, 1.25), Vector3(0.22, 1.9, 0.22)], [Vector3(2.05, 0.95, 1.25), Vector3(0.22, 1.9, 0.22)],
		[Vector3(-2.05, 0.48, 0), Vector3(0.1, 0.96, 2.4)], [Vector3(2.05, 0.48, 0), Vector3(0.1, 0.96, 2.4)]],
	"greenhouse": [
		[Vector3(0, 0.87, -1.3), Vector3(4.36, 1.74, 0.2)], [Vector3(-2.1, 0.87, 0), Vector3(0.2, 1.74, 2.7)], [Vector3(2.1, 0.87, 0), Vector3(0.2, 1.74, 2.7)],
		[Vector3(-1.34, 0.87, 1.33), Vector3(1.64, 1.74, 0.24)], [Vector3(1.34, 0.87, 1.3), Vector3(1.64, 1.74, 0.2)],
		[Vector3(0, 0.37, -0.93), Vector3(3.96, 0.74, 0.54)], [Vector3(1.68, 0.6, 0.55), Vector3(0.44, 1.2, 0.44)]],
	"beach_hut": [
		[Vector3(0, 1.0, -1.2), Vector3(2.4, 2.0, 0.1)], [Vector3(-1.15, 1.0, -0.25), Vector3(0.1, 2.0, 1.9)], [Vector3(1.15, 1.0, -0.25), Vector3(0.1, 2.0, 1.9)],
		[Vector3(-0.96, 1.0, 0.72), Vector3(0.52, 2.0, 0.18)], [Vector3(0.96, 1.0, 0.72), Vector3(0.52, 2.0, 0.18)]],
	"tea_house": [
		[Vector3(0, 1.15, -1.59), Vector3(3.3, 1.75, 0.1)], [Vector3(-1.59, 1.15, -0.8), Vector3(0.1, 1.75, 1.6)], [Vector3(1.59, 1.15, -0.8), Vector3(0.1, 1.75, 1.6)],
		[Vector3(-1.59, 1.15, 1.59), Vector3(0.16, 1.75, 0.16)], [Vector3(1.59, 1.15, 1.59), Vector3(0.16, 1.75, 0.16)], [Vector3(0, 0.45, 0), Vector3(0.84, 0.36, 0.6)]],
	"mountain_shelter": [
		[Vector3(0, 0.83, -1.25), Vector3(4.4, 1.66, 0.34)], [Vector3(-2.05, 0.83, 0.08), Vector3(0.34, 1.66, 2.6)], [Vector3(2.05, 0.83, 0.08), Vector3(0.34, 1.66, 2.6)],
		[Vector3(-1.69, 0.83, 1.23), Vector3(0.2, 1.66, 0.2)], [Vector3(1.69, 0.83, 1.23), Vector3(0.2, 1.66, 0.2)],
		[Vector3(-1.37, 0.6, -0.85), Vector3(1.16, 1.2, 0.56)], [Vector3(0.85, 0.25, -0.81), Vector3(1.7, 0.5, 0.46)], [Vector3(1.63, 0.3, 0.33), Vector3(0.44, 0.6, 0.8)]],
}
## Floors, by the points around them, X and Z. How high each lies is "floor" in data/pieces.json.
const FLOORS: Dictionary[String, PackedVector2Array] = {
	"potting_shed": [Vector2(-1.35, -1.2), Vector2(1.35, -1.2), Vector2(1.35, 1.24), Vector2(-1.35, 1.24)],
	"greenhouse": [Vector2(-2.05, -1.25), Vector2(2.05, -1.25), Vector2(2.05, 1.36), Vector2(-2.05, 1.36)],
	"beach_hut": [Vector2(-1.2, -1.26), Vector2(1.2, -1.26), Vector2(1.2, 0.96), Vector2(-1.2, 0.96)],
	"tea_house": [Vector2(-1.75, -1.75), Vector2(1.75, -1.75), Vector2(1.75, 1.75), Vector2(-1.75, 1.75)],
	"mountain_shelter": [Vector2(-1.95, -1.15), Vector2(1.95, -1.15), Vector2(1.95, 1.25), Vector2(-1.95, 1.25)],
}
## The way up onto a floor: half its width, where it leaves the floor and where it meets the ground.
const RAMPS: Dictionary[String, Vector3] = {
	"potting_shed": Vector3(0.74, 1.24, 1.44), "greenhouse": Vector3(0.48, 1.36, 1.56), "mountain_shelter": Vector3(1.6, 1.25, 1.45),
	"gazebo": Vector3(0.66, 1.97, 2.42), "beach_hut": Vector3(0.74, 0.95, 1.55), "tea_house": Vector3(0.7, 1.74, 2.36),
}
## Ramps go on below the ground by this much, for lawns that fall away in front of the door.
const RAMP_DEPTH := 0.24
## Those with a solid wall behind the seats, where the view stays inside.
const WALLED: Array[String] = ["mountain_shelter", "tea_house"]
## Buildings that let the rain through.
const LEAKY: Array[String] = ["pergola"]
const GAZEBO_RADIUS := 2.0
const GAZEBO_FLOOR := 2.14
## The sides of the gazebo that have a bench, counted from the right. Side 1 is the way in.
const GAZEBO_BENCHES: Array[int] = [2, 4, 5, 7]
const AUTUMN_LEAVES := Vector3(1.55, 0.92, 0.42)

var kind_id := ""
## Whether the roof makes way. Pictures and previews show it all the time.
var is_watching := false
var _melting: Array[MeshInstance3D] = []
var _glass: ShaderMaterial
var _glass_alpha := 0.0
var _gone := 0.0
var _hold := 0.0
var _leaves_of := -1
var _roses: Array[MeshInstance3D] = []

static var _tinted: ShaderMaterial


static func is_one(kind: PieceKind) -> bool:
	return ROOFS.has(kind.base)


static func create(kind: PieceKind) -> Building:
	var building := Building.new()
	building.kind_id = kind.base
	building.name = "Building"
	building._raise()
	return building


## Whether the roof is out of the way right now.
func is_open() -> bool:
	return _gone > 0.5


func _raise() -> void:
	var roof := _add(kind_id + "_roof")
	_melting.append(roof)
	roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Its shade stays on the floor, also while the roof itself is away.
	_add(kind_id + "_roof").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	if kind_id == "greenhouse":
		_glaze()
	elif kind_id == "pergola":
		_add("pergola_stems")
		for part: String in ["pergola_leaves", "pergola_roses"]:
			_roses.append(_add(part))
		_dress_roses(GardenCalendar.Season.SUMMER)


func _add(model: String) -> MeshInstance3D:
	var part := Paint.part(self, GardenKit.mesh(load(MODEL % model)), Color.WHITE)
	part.material_override = PieceModel.painted_finish()
	part.set_instance_shader_parameter("thins_out", 1.0)
	return part


func _process(delta: float) -> void:
	if not is_watching:
		return
	if not _roses.is_empty():
		_dress_roses(GardenCalendar.season_of(Session.clock.day))
	if _is_in_the_way():
		_hold = HOLD
	else:
		_hold = maxf(_hold - delta, 0.0)
	var goal := 1.0 if _hold > 0.0 else 0.0
	if _gone != goal:
		_melt(move_toward(_gone, goal, delta / GONE_IN))


func _melt(gone: float) -> void:
	_gone = gone
	for part in _melting:
		part.visible = gone < 1.0
		part.set_instance_shader_parameter("melted", gone)
	if _glass:
		_glass.set_shader_parameter("color", Color(PieceModel.CLOTHS["glasshouse"], _glass_alpha * (1.0 - gone)))


## Whether the roof hides the gnome, or the spot that is looked at while building.
func _is_in_the_way() -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null or global_position.distance_squared_to(camera.global_position) > 400.0:
		return false
	var space := global_transform.affine_inverse()
	var eye := space * camera.global_position
	var roof := ROOFS[kind_id]
	if _hold > 0.0:
		roof = roof.grow(0.12)
	for gnome: Gnome in get_tree().get_nodes_in_group(&"gnomes"):
		if not gnome.is_own:
			continue
		var head := space * (gnome.global_position + Vector3.UP * Gnome.EYE_HEIGHT)
		if head.distance_to(eye) < 6.0 and roof.intersects_segment(eye, head):
			return true
		if gnome.belt and gnome.belt.is_building:
			var way := space.basis * -camera.global_basis.z
			var floor_height := PieceKind.find(kind_id).floor_height
			if way.y > -0.05:
				return roof.has_point(eye)
			var at := eye + way * minf((floor_height - eye.y) / way.y, AIM_REACH)
			if roof.has_point(eye) or roof.intersects_segment(eye, at) and _covers(at):
				return true
	return false


func _covers(at: Vector3) -> bool:
	var roof := ROOFS[kind_id]
	return at.x > roof.position.x and at.x < roof.end.x and at.z > roof.position.z and at.z < roof.end.z


## Roses flower in spring and summer, turn gold in autumn and stand bare in winter.
func _dress_roses(season: int) -> void:
	if season == _leaves_of:
		return
	_leaves_of = season
	_roses[0].visible = season != GardenCalendar.Season.WINTER
	_roses[1].visible = season in [GardenCalendar.Season.SPRING, GardenCalendar.Season.SUMMER]
	if season == GardenCalendar.Season.AUTUMN and not _tinted:
		_tinted = PieceModel.painted_finish().duplicate()
		_tinted.set_shader_parameter("tint", AUTUMN_LEAVES)
	_roses[0].material_override = _tinted if season == GardenCalendar.Season.AUTUMN else PieceModel.painted_finish()


func _glaze() -> void:
	var half: Vector2 = PANES["half"]
	var sill: float = PANES["sill"]
	var eave: float = PANES["eave"]
	var ridge: float = PANES["ridge"]
	var door: float = PANES["door"]
	var walls: Array[PackedVector3Array] = []
	for span: Array in [[-half.x, half.x, -half.y], [-half.x, -door, half.y], [door, half.x, half.y]]:
		walls.append([Vector3(span[0], sill, span[2]), Vector3(span[1], sill, span[2]), Vector3(span[1], eave, span[2]), Vector3(span[0], eave, span[2])])
	var slopes: Array[PackedVector3Array] = []
	for side: float in [-1.0, 1.0]:
		var x := half.x * side
		var z := half.y * side
		walls.append([Vector3(x, sill, -half.y), Vector3(x, sill, half.y), Vector3(x, eave, half.y), Vector3(x, eave, -half.y)])
		slopes.append([Vector3(-half.x, eave, z), Vector3(half.x, eave, z), Vector3(half.x, ridge, 0.0), Vector3(-half.x, ridge, 0.0)])
		slopes.append([Vector3(x, eave, -half.y), Vector3(x, eave, half.y), Vector3(x, ridge, 0.0)])
	_glass_alpha = PieceModel.CLOTHS["glasshouse"].a
	add_child(PieceModel.panes(walls, eave))
	var roof := PieceModel.panes(slopes, eave)
	_glass = roof.material_override
	add_child(roof)
	_melting.append(roof)


## Everything solid about a building, with floors and steps in a body of their own that a look
## while building can land on.
static func make_solid(node: Node3D, body: StaticBody3D, kind: PieceKind) -> void:
	for box in boxes(kind.base):
		Props.add_box(body, box[1], box[0], Basis(Vector3.UP, box[2] if box.size() > 2 else 0.0))
	var ground := StaticBody3D.new()
	ground.set_meta(&"floor", true)
	node.add_child(ground)
	var around := floor_of(kind.base)
	if not around.is_empty():
		var points := PackedVector3Array()
		for point in around:
			points.append_array([Vector3(point.x, -0.25, point.y), Vector3(point.x, kind.floor_height, point.y)])
		_add_hull(ground, points)
	if RAMPS.has(kind.base):
		var ramp := RAMPS[kind.base]
		var points := PackedVector3Array()
		var end := ramp.z + (ramp.z - ramp.y) * RAMP_DEPTH / kind.floor_height
		for x: float in [-ramp.x, ramp.x]:
			points.append_array([Vector3(x, -RAMP_DEPTH - 0.05, ramp.y - 0.1), Vector3(x, kind.floor_height, ramp.y - 0.1), Vector3(x, kind.floor_height, ramp.y), Vector3(x, -RAMP_DEPTH, end), Vector3(x, -RAMP_DEPTH - 0.05, end)])
		_add_hull(ground, points)


## Where it stays dry: half the width and the depth, the middle in Z and the height of the eaves.
static func dry_part(id: String) -> Vector4:
	var roof := ROOFS[id]
	return Vector4(roof.size.x / 2.0, roof.size.z / 2.0, roof.get_center().z, roof.position.y)


## Keeps snow off what stands below a roof. "dry" is as in dry_part, in the space of the node.
static func keep_dry(node: Node3D, dry: Vector4) -> void:
	for part in node.get_children():
		if part is MeshInstance3D:
			part.set_instance_shader_parameter("roofed", dry)


## Whether a point on the lawn, in the space of the building, is on its floor.
static func is_on_floor(kind: PieceKind, at: Vector2) -> bool:
	var around := floor_of(kind.base)
	return Geometry2D.is_point_in_polygon(at, around) if not around.is_empty() else kind.open.has_point(at)


## Whether a wall stands between a gnome and a seat. Both are in the space of the building.
static func is_walled_off(id: String, eye: Vector3, seat: Vector3) -> bool:
	var there: Variant = met_by(id, eye, eye.direction_to(seat), true)
	return there != null and eye.distance_to(there) < eye.distance_to(seat) - 0.45


static func _add_hull(body: StaticBody3D, points: PackedVector3Array) -> void:
	var hull := ConvexPolygonShape3D.new()
	hull.points = points
	var shape := CollisionShape3D.new()
	shape.shape = hull
	body.add_child(shape)


static func floor_of(id: String) -> PackedVector2Array:
	if id != "gazebo":
		return FLOORS.get(id, PackedVector2Array())
	var around := PackedVector2Array()
	for i in 8:
		around.append(Vector2.from_angle(PI / 8.0 + i * PI / 4.0) * GAZEBO_FLOOR)
	return around


static func boxes(id: String) -> Array:
	if id != "gazebo":
		return SOLIDS[id]
	var found: Array = []
	var reach := GAZEBO_RADIUS * cos(PI / 8.0)
	for i in 8:
		var post := Vector2.from_angle(PI / 8.0 + i * PI / 4.0) * GAZEBO_RADIUS
		found.append([Vector3(post.x, 1.07, post.y), Vector3(0.18, 1.82, 0.18)])
		if i == 1:
			continue
		var turn := PI / 4.0 + i * PI / 4.0
		var out := Vector2.from_angle(turn)
		found.append([Vector3(out.x * reach, 0.5, out.y * reach), Vector3(1.5, 0.7, 0.1), PI / 2.0 - turn])
		if i in GAZEBO_BENCHES:
			found.append([Vector3(out.x * (reach - 0.27), 0.38, out.y * (reach - 0.27)), Vector3(1.1, 0.5, 0.4), PI / 2.0 - turn])
	return found


## Where a look meets the building, in its own space, or null. People look in through the door and
## between the posts.
static func met_by(id: String, from: Vector3, way: Vector3, is_roofless: bool) -> Variant:
	var nearest: Variant = null
	for box in boxes(id):
		var turned := Transform3D(Basis(Vector3.UP, box[2] if box.size() > 2 else 0.0), box[0]).affine_inverse()
		var there: Variant = AABB(-box[1] / 2.0, box[1]).intersects_ray(turned * from, turned.basis * way)
		if there != null:
			there = turned.affine_inverse() * (there as Vector3)
			if nearest == null or from.distance_to(there) < from.distance_to(nearest):
				nearest = there
	if not is_roofless:
		var there: Variant = ROOFS[id].intersects_ray(from, way)
		if there != null and not ROOFS[id].has_point(from) and (nearest == null or from.distance_to(there) < from.distance_to(nearest)):
			nearest = there
	return nearest
