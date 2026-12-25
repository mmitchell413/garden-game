extends Node3D
## The gallery hall: the game's own sky, sun and weather over a plain floor, with the exhibits
## set out in rows. Builds a few each frame, so even the longest section opens at once.

const Exhibit := preload("res://tools/gallery/exhibit.gd")
const FLOOR := preload("res://tools/gallery/floor.gdshader")
const ROW := 26.0
const GAP := 0.7
## Height of the letters that name a group.
const HEADING := 0.55
## How far names lean back, so they read well from the usual height.
const LEAN := -42.0
## Milliseconds of building in one frame.
const BUDGET := 14
const FLOOR_SIZE := 900.0
## Anything up to this height hides nothing worth seeing.
const SHORT := 1.2
const TURN_SPEED := 0.7

signal placed(exhibit: Exhibit)

var sky := SkyRig.new()
var weather := WeatherView.new()
## Everything in this section, built or still to come.
var exhibits: Array[Exhibit] = []
var next := 0
var real_size := false
## The one being looked at. Whatever stands between it and the camera steps aside.
var watched: Exhibit
## Everything turns slowly in place, and stands straight again when this ends.
var turns := false:
	set(value):
		turns = value
		for exhibit in exhibits:
			if exhibit.holder and not value:
				exhibit.holder.rotation.y = 0.0
## Search results stand together, each with the name of its group instead of a heading.
var is_mixed := false
var show_names := true:
	set(value):
		show_names = value
		if is_inside_tree():
			get_tree().call_group("gallery_names", "set_visible", value)

var _things := Node3D.new()
var _floor := MeshInstance3D.new()
var _paint := ShaderMaterial.new()
var _at := Vector2.ZERO
var _row_depth := 0.0
var _group := ""


## A live garden leaves its tree shadows and its snow line behind, so both start clean each time.
func _enter_tree() -> void:
	if is_node_ready() and not Settings.changed.is_connected(sky._match_detail):
		Settings.changed.connect(sky._match_detail)
		sky._match_detail.call_deferred()
	RenderingServer.global_shader_parameter_set("crown_map",
		ImageTexture.create_from_image(Image.create_empty(4, 4, false, Image.FORMAT_RGBA8)))
	RenderingServer.global_shader_parameter_set("snowfield", Vector4(1.0, 0.0, 2.0, 0.0))


## Out of sight there is no picture to change when the settings do.
func _exit_tree() -> void:
	if Settings.changed.is_connected(sky._match_detail):
		Settings.changed.disconnect(sky._match_detail)


func _ready() -> void:
	add_child(sky)
	add_child(weather)
	add_child(_things)
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * FLOOR_SIZE
	_floor.mesh = plane
	_paint.shader = FLOOR
	_floor.material_override = _paint
	_floor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_floor)


func set_floor(look: int) -> void:
	_paint.set_shader_parameter("lines", 0.0 if look == 1 else 1.0)
	_paint.set_shader_parameter("plain", look == 2)
	_floor.visible = look < 3


func show_section(new_exhibits: Array[Exhibit]) -> void:
	clear()
	exhibits = new_exhibits


func clear() -> void:
	for exhibit in exhibits:
		exhibit.holder = null
		exhibit.node = null
	for old in _things.get_children():
		_things.remove_child(old)
		old.queue_free()
	exhibits = []
	watched = null
	next = 0
	_at = Vector2.ZERO
	_row_depth = 0.0
	_group = ""


func is_done() -> bool:
	return next >= exhibits.size()


func _process(delta: float) -> void:
	var hour := Session.clock.hour
	weather.show_weather(Session.weather, Session.clock.day, hour, delta)
	sky.show_sky(hour, weather)
	var eye := get_viewport().get_camera_3d()
	if eye:
		# The floor has no edge.
		_floor.position = (eye.global_position * Vector3(1, 0, 1)).snappedf(10.0)
		_clear_the_view(eye.global_position)
	var began := Time.get_ticks_msec()
	while not is_done() and Time.get_ticks_msec() - began < BUDGET:
		_place(exhibits[next])
		next += 1
	for exhibit in exhibits:
		if not exhibit.node:
			continue
		if exhibit.tick.is_valid():
			exhibit.tick.call(exhibit.node, delta)
		if turns:
			exhibit.holder.rotation.y += delta * TURN_SPEED


func _clear_the_view(eye: Vector3) -> void:
	var ends: Array[Vector3] = []
	if watched and watched.holder:
		var its := outline(watched)
		var side := (its.get_center() - eye).cross(Vector3.UP).normalized() * its.size.x * 0.3
		ends = [its.get_center(), its.get_center() + side, its.get_center() - side, its.get_center() + Vector3.UP * its.size.y * 0.3]
	for exhibit in exhibits:
		if exhibit.holder:
			var its := outline(exhibit)
			exhibit.holder.visible = exhibit == watched or not ends.any(func(end: Vector3) -> bool: return its.intersects_segment(eye, end) != null)


## Builds everything that is left at once.
func finish() -> void:
	while not is_done():
		_place(exhibits[next])
		next += 1


func _place(exhibit: Exhibit) -> void:
	var is_first := exhibit.group != _group and not is_mixed
	if is_first:
		_start_group(exhibit.group)
	var node: Node3D = exhibit.make.call()
	var holder := Node3D.new()
	holder.add_child(node)
	_things.add_child(holder)
	if exhibit.tick.is_valid():
		exhibit.tick.call(node, 0.0)
	var box := bounds(node)
	var size := maxf(box.size[box.size.max_axis_index()], 0.001)
	var growth := 1.0
	if not real_size and box.size != Vector3.ZERO and size < exhibit.least:
		growth = exhibit.least / size
	holder.scale = Vector3.ONE * growth
	var half := maxf(maxf(absf(box.position.x), absf(box.end.x)) * growth, exhibit.reach)
	var front := maxf(box.end.z * growth, exhibit.reach)
	var back := maxf(-box.position.z * growth, exhibit.reach)
	var name_size := clampf(size * growth * 0.12, 0.1, 0.34)
	var width := maxf(half * 2.0, minf((maxi(exhibit.title.length(), exhibit.group.length() + 2) if is_mixed else exhibit.title.length()) * name_size * 0.62, 5.0))
	if _at.x > 0.0 and _at.x + width > ROW:
		_end_row()
	# Rows grow away from the visitor, so the back of one never covers the front of the next.
	# Tall things stand further forward for the same reason.
	back += maxf(0.0, box.size.y * growth - SHORT) * 0.35
	var place := Vector3(_at.x + width / 2.0, 0.0, _at.y + back)
	# What hangs below its origin, such as a tool, is lifted onto the floor.
	holder.position = place + Vector3.UP * maxf(0.0, -box.position.y * growth - 0.12)
	_at.x += width + GAP + width * 0.12
	_row_depth = maxf(_row_depth, back + front + name_size * 2.6)
	exhibit.holder = holder
	exhibit.node = node
	exhibit.box = AABB(box.position * growth, box.size * growth)
	if box.size == Vector3.ZERO:
		# Sprays and glows have no body, so their room to move stands in for it.
		exhibit.box = AABB(Vector3(-0.5, 0.0, -0.5) * exhibit.reach, Vector3.ONE * exhibit.reach)
	var words := exhibit.title
	if is_mixed:
		words += "\n(%s)" % exhibit.group
	if growth > 1.05:
		words += "\n%s× real size" % String.num(growth, 1)
	var lines := words.count("\n") + 1
	_write(words, Vector3(place.x, 0.03, place.z + front + name_size * (lines + 0.4)), name_size, 26.0)
	if is_first:
		_write(exhibit.group, Vector3(-0.8, 0.03, place.z + front), HEADING, 0.0).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	placed.emit(exhibit)


func _start_group(title: String) -> void:
	_end_row()
	if _group != "":
		_at.y += 1.2
	_group = title


func _end_row() -> void:
	if _row_depth > 0.0:
		_at.y += _row_depth + GAP
	_at.x = 0.0
	_row_depth = 0.0


## A name at the feet of something, leaning back a little.
func _write(text: String, at: Vector3, height: float, seen_from: float) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = CozyTheme.strong_font()
	label.font_size = 64
	label.pixel_size = height / 64.0
	label.modulate = Color.WHITE
	label.outline_modulate = Color(CozyTheme.INK, 0.9)
	label.outline_size = 14
	label.line_spacing = -6.0
	label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	label.rotation_degrees.x = LEAN
	label.position = at
	label.visible = show_names
	label.visibility_range_end = seen_from * clampf(height / 0.12, 1.0, 3.0)
	label.add_to_group("gallery_names")
	_things.add_child(label)
	return label


## Around everything solid, in the space the node stands in. Particles do not count.
static func bounds(node: Node3D) -> AABB:
	var all := AABB()
	var is_first := true
	for part: Node in [node] + node.find_children("*", "VisualInstance3D", true, false):
		if not (part is MeshInstance3D or part is MultiMeshInstance3D or part is Sprite3D):
			continue
		var box: AABB = (part as VisualInstance3D).get_aabb()
		if box.size == Vector3.ZERO:
			continue
		var pose := Transform3D.IDENTITY
		var up: Node = part
		var is_shown := true
		while up is Node3D:
			is_shown = is_shown and up.visible
			pose = up.transform * pose
			if up == node:
				break
			up = up.get_parent()
		if not is_shown:
			continue
		box = pose * box
		all = box if is_first else all.merge(box)
		is_first = false
	return all


## The exhibit that a line of sight meets first, or null.
func pick(from: Vector3, toward: Vector3) -> Exhibit:
	var best: Exhibit = null
	var nearest := INF
	for exhibit in exhibits:
		if not exhibit.holder:
			continue
		var hit: Variant = outline(exhibit).intersects_ray(from, toward)
		if hit != null and from.distance_to(hit) < nearest:
			nearest = from.distance_to(hit)
			best = exhibit
	return best


## Where an exhibit stands in the hall, with a little to spare so thin things can be clicked.
static func outline(exhibit: Exhibit) -> AABB:
	return AABB(exhibit.box.position + exhibit.holder.position, exhibit.box.size).grow(0.05)
