class_name BuildView
extends Node3D
## Shows everything built on the lawn apart from the beds: paths, hoses, sprinklers, supports
## and covers. While you build, it also shows the grid and a preview of the next piece.

const GRID_SHADER := preload("res://shaders/build_grid.gdshader")
const MARKER_SHADER := preload("res://shaders/marker.gdshader")
const FITS := Color("f7ebd3")
const BLOCKED := Color("d9694a")
const CHOSEN := Palette.MUSTARD
## Seconds for tall plants and covers to thin out while building.
const FADE_EASE := 5.0
## Morning sprinklers run until this hour, and new ones for a moment to show they work.
const SPRINKLING_ENDS := 8.0
const FIRST_SPRAY_SECONDS := 7.0
## Beds are drawn by GardenView, so in the grass and ground they only need to be "something".
const BED_VALUE := 9.0

## Every pane glows. Only the four nearest posts need real lights.
const MAX_LIGHTS := 4
const POST_LIGHT := 1.32
const FIRE_LIGHT := 0.62
## Fires are lit once it is this dark, from 0 to 1.
const FIRE_LIT := 0.2
var _lanterns: Dictionary[int, Node3D] = {}
var _lights: Array[OmniLight3D] = []
var _glass: ShaderMaterial
## The flames of the fire rings, which are out by day.
var _fires: Dictionary[int, Node3D] = {}
var _flame: ShaderMaterial
var _ground: Ground
var _meadow: Meadow
## Piece id -> its node, and a note of how it was drawn, to spot what needs drawing again.
var _shown: Dictionary[int, Node3D] = {}
var _looks: Dictionary[int, String] = {}
## Sprinkler id -> its spray, and seconds left to show it off.
var _sprays: Dictionary[int, CPUParticles3D] = {}
var _showing_off: Dictionary[int, float] = {}
var _running: Array[int] = []
# R is the surface id. G turns the painted contact mask with its mesh.
var _built := Image.create_empty(Layout.SQUARES.x, Layout.SQUARES.y, false, Image.FORMAT_RGF)
var _built_texture: ImageTexture
var _grid := MeshInstance3D.new()
var _outline := MeshInstance3D.new()
var _reach := MeshInstance3D.new()
var _chosen := MeshInstance3D.new()
var _planning := 0.0
var _ghost: Node3D
var _ghost_look := ""


func build() -> void:
	_glass = Paint.toon(Color("ffd288"), Palette.BUTTER).duplicate()
	_flame = Paint.toon(Color("f77f2a"), Color("ff9a2e")).duplicate()
	_built_texture = ImageTexture.create_from_image(_built)
	_add_flat(_grid, GRID_SHADER)
	_grid.position.y = 0.2
	_grid.scale = Vector3(MapData.GRID_HALF.x * 2.0, 1.0, MapData.GRID_HALF.y * 2.0)
	(_grid.material_override as ShaderMaterial).set_shader_parameter("squares", Vector2(Layout.SQUARES))
	_add_flat(_outline, MARKER_SHADER)
	_add_flat(_reach, MARKER_SHADER)
	_add_flat(_chosen, MARKER_SHADER)
	Session.garden_replaced.connect(refresh)
	Session.garden_changed.connect(_on_garden_changed)
	refresh()


## Hands the picture of the paths to the ground and grass of the garden everyone is in.
func lay_on(ground: Ground, meadow: Meadow) -> void:
	ground.set_built(_built_texture)
	meadow.set_built(_built_texture)


func refresh() -> void:
	_ghost_look = ""
	_match_garden(false)


func _process(delta: float) -> void:
	_planning = lerpf(_planning, 1.0 if _grid.visible else 0.0, 1.0 - exp(-FADE_EASE * delta))
	RenderingServer.global_shader_parameter_set("planning", _planning)
	if not _lanterns.is_empty() or not _lights.is_empty():
		_light_posts()
	var is_morning := Session.is_active() and Session.clock.hour < SPRINKLING_ENDS and not Session.today().is_wet()
	for id in _sprays:
		_showing_off[id] = maxf(_showing_off[id] - delta, 0.0)
		_sprays[id].emitting = id in _running and (is_morning or _showing_off[id] > 0.0)


func _add_glass(node: Node3D) -> void:
	var pane := Paint.part(node, GardenKit.mesh(PieceModel.PANE), Color.WHITE)
	pane.material_override = _glass
	pane.set_instance_shader_parameter("thins_out", 1.0)


func _light_posts() -> void:
	var night := SkyRig.darkness(Session.clock.hour)
	_glass.set_shader_parameter("glow_strength", night * 1.65)
	_flame.set_shader_parameter("glow_strength", 0.35 + night * 0.4)
	var time := Time.get_ticks_msec() / 1000.0
	for id in _fires:
		_fires[id].visible = night > FIRE_LIT
		if not Settings.less_motion:
			_fires[id].scale = Vector3(1.0, 1.0 + 0.1 * sin(time * 7.0 + id) + 0.06 * sin(time * 12.3), 1.0)
			_fires[id].rotation.y = 0.25 * sin(time * 1.7 + id)
	var camera := get_viewport().get_camera_3d()
	var active := mini(MAX_LIGHTS, _lanterns.size()) if night > 0.0 and camera else 0
	while _lights.size() < active:
		var lamp := OmniLight3D.new()
		lamp.light_color = Palette.BUTTER
		lamp.omni_range = 4.8
		lamp.omni_attenuation = 1.3
		add_child(lamp)
		_lights.append(lamp)
	if not active:
		for lamp in _lights:
			lamp.hide()
		return
	var closest := _lanterns.values()
	var fire_rings := _fires.keys().map(func(id: int) -> Node3D: return _lanterns[id])
	if closest.size() > active:
		var eye := camera.global_position
		closest.sort_custom(func(a: Node3D, b: Node3D) -> bool:
			return eye.distance_squared_to(a.global_position) < eye.distance_squared_to(b.global_position))
	for i in _lights.size():
		_lights[i].visible = i < active
		if i < active:
			_lights[i].position = closest[i].position + Vector3.UP * (FIRE_LIGHT if closest[i] in fire_rings else POST_LIGHT)
			_lights[i].light_energy = night * 1.65


func show_grid(is_shown: bool) -> void:
	_grid.visible = is_shown
	if not is_shown:
		hide_ghost()


## Previews a piece where it would go.
func show_ghost(kind: PieceKind, area: Rect2i, does_fit: bool, facing := 0, moving := 0) -> void:
	var middle := MapData.spot_position(Session.garden.propped_spot(area, kind))
	var bed := Session.garden.layout.bed_at(area.position)
	var height := Session.garden.layout.kind_of(bed).height if bed else 0.0
	_place_marker(_outline, area, maxf(height + 0.14, 0.24), FITS if does_fit else BLOCKED)
	_reach.visible = kind.waters > 0 and does_fit
	if _reach.visible:
		_place_marker(_reach, area.grow(kind.waters).intersection(Layout.LAWN), 0.62, Palette.WASHED_BLUE)
	var look := "%s %s %s" % [kind.id, area.size, does_fit]
	if kind.id == "picket_fence":
		look += str([area.position, moving, facing])
	if look != _ghost_look:
		_drop_ghost()
		_ghost_look = look
		if does_fit and kind.id == "picket_fence":
			_ghost = _fence_ghost(kind, area, facing, moving)
			add_child(_ghost)
		elif does_fit and not kind.paving and kind.placing != PieceKind.Placing.LINE:
			_ghost = _make_ghost(kind, area)
			if kind.id in ["glow_post", "moon_lamp"]:
				_add_glass(_ghost)
			add_child(_ghost)
	if _ghost:
		if kind.group == "decor" and kind.id != "picket_fence":
			_ghost.rotation.y = -facing * PI / 2.0
		_ghost.position = middle + Vector3.UP * (height if kind.layer == PieceKind.Layer.SUPPORT else 0.0)


## Outlines the piece that would be moved or taken back, or nothing for 0.
func show_chosen(piece: int) -> void:
	_chosen.visible = piece != 0
	if not piece:
		return
	var layout := Session.garden.layout
	var area := layout.area_of(piece)
	var bed := layout.bed_at(area.position)
	_place_marker(_chosen, area, maxf(layout.kind_of(bed).rim + 0.06 if bed else 0.0, 0.26), CHOSEN)


func hide_ghost() -> void:
	_chosen.visible = false
	_outline.visible = false
	_reach.visible = false
	_drop_ghost()


func _fence_ghost(kind: PieceKind, area: Rect2i, facing: int, moving: int) -> Node3D:
	var ghost := Node3D.new()
	var squares := Session.garden.layout.free_squares(kind, area)
	if moving:
		squares.assign([area.position])
	for square in squares:
		var joins := _fence_joins(square, squares, moving)
		var part := PieceModel.create(kind, Vector2i.ONE, 0.0, joins)
		part.position = MapData.area_middle(Rect2i(square, Vector2i.ONE)) - MapData.area_middle(area)
		if joins.is_empty():
			part.rotation.y = -facing * PI / 2.0
		ghost.add_child(part)
	return ghost


func _make_ghost(kind: PieceKind, area: Rect2i) -> Node3D:
	if kind.placing != PieceKind.Placing.EACH:
		return PieceModel.create(kind, area.size)
	var ghost := Node3D.new()
	for square in Layout.squares_in(Rect2i(Vector2i.ZERO, area.size)):
		var one := PieceModel.create(kind, Vector2i.ONE)
		var offset := (Vector2(square) + Vector2.ONE * 0.5 - Vector2(area.size) / 2.0) * MapData.SQUARE
		one.position = Vector3(offset.x, 0.0, offset.y)
		ghost.add_child(one)
	return ghost


func _drop_ghost() -> void:
	_ghost_look = ""
	if _ghost:
		_ghost.queue_free()
		_ghost = null


func _on_garden_changed(patch: Dictionary) -> void:
	if patch.has("bottled"):
		var id: int = patch.pieces.keys()[0]
		var at := MapData.area_middle(Session.garden.layout.area_of(id)) + Vector3(0, 0.437, 0.608)
		var jar := Paint.part(self, GardenKit.mesh(preload("res://src/world/hive_view.gd").JARS[patch.bottled]), Color.WHITE, at)
		var reveal := jar.create_tween()
		if not Settings.less_motion:
			reveal.tween_property(jar, "position", at + Vector3(0, 0.18, 0.16), 0.35).set_trans(Tween.TRANS_SINE)
		reveal.tween_interval(0.65)
		reveal.tween_callback(jar.queue_free)
	# Covers rise when something tall is planted under them.
	if patch.has("pieces"):
		_ghost_look = ""
	if patch.has("pieces") or patch.has("plants"):
		_match_garden(true)


## Draws whatever is new or different, and clears what has gone.
func _match_garden(is_change: bool) -> void:
	var layout := Session.garden.layout
	var were_running := _running
	_running = layout.running_sprinklers()
	for id: int in _shown.keys():
		if not layout.pieces.has(id):
			_clear(id)
	_built.fill(Color.BLACK)
	for id in layout.pieces:
		var kind := layout.kind_of(id)
		var area := layout.area_of(id)
		if kind.paving or kind.is_bed():
			for square in Layout.squares_in(area):
				var turn := PieceModel.loose_turn(square) if kind.paving in [2, 4] else 0.0
				_built.set_pixelv(square, Color(kind.paving if kind.paving else BED_VALUE, turn, 0.0))
		if kind.is_bed():
			continue
		var top := _cover_height(area) if kind.layer == PieceKind.Layer.COVER else 0.0
		var joins := _joins_of(id)
		var bed := layout.bed_at(area.position)
		var height := layout.kind_of(bed).height if bed and kind.layer == PieceKind.Layer.SUPPORT else 0.0
		var look := "%s %s %s %.1f %s %s %s" % [kind.id, area, joins, top, height, bed, Session.garden.propped_spot(area, kind)]
		if kind.group == "decor":
			look += str(layout.pieces[id].get("facing", 0))
		if kind.id == "beehive":
			look += layout.pieces[id].get("honey", "")
		if _looks.get(id, "") != look:
			var is_new := not _shown.has(id)
			_clear(id)
			_looks[id] = look
			_show(id, kind, area, top, joins, height)
			if is_change and is_new:
				# Keep the collider still while the painted part settles.
				if kind.group == "decor":
					for part in _shown[id].get_children():
						if part is MeshInstance3D:
							_settle(part)
				else:
					_settle(_shown[id])
		if is_change and id in _running and not id in were_running:
			_showing_off[id] = FIRST_SPRAY_SECONDS
	_built_texture.update(_built)


func _show(id: int, kind: PieceKind, area: Rect2i, top: float, joins: Array[Vector2i], height: float) -> void:
	var node := PieceModel.create(kind, area.size, top, joins, area.position)
	node.position = MapData.spot_position(Session.garden.propped_spot(area, kind), height)
	add_child(node)
	_shown[id] = node
	if kind.id == "beehive":
		var hive := preload("res://src/world/hive_view.gd").new()
		node.add_child(hive)
		hive.dress(id, Session.garden.layout.pieces[id])
		var body := StaticBody3D.new()
		node.add_child(body)
		Props.add_box(body, Vector3(0.94, 1.41, 0.8), Vector3.UP * 0.705)
	if kind.id == "sanctuary":
		node.add_child(preload("res://src/world/butterfly_flight.gd").new())
	if kind.group == "decor":
		if joins.is_empty():
			node.rotation.y = -float(Session.garden.layout.pieces[id].get("facing", 0)) * PI / 2.0
		_solid_parts(node, kind.id, joins)
		if kind.id in ["glow_post", "moon_lamp"]:
			_add_glass(node)
			_lanterns[id] = node
		elif kind.id == "fire_ring":
			_lanterns[id] = node
			_fires[id] = Paint.part(node, GardenKit.mesh(PieceModel.FLAME), Color.WHITE)
			(_fires[id] as MeshInstance3D).material_override = _flame
			_fires[id].visible = SkyRig.darkness(Session.clock.hour) > FIRE_LIT
	if kind.waters:
		_sprays[id] = _make_spray()
		_showing_off[id] = 0.0
		node.add_child(_sprays[id])


## Leave the archway clear and the seat low enough to hop onto.
func _solid_parts(node: Node3D, kind: String, joins: Array[Vector2i]) -> void:
	var body := StaticBody3D.new()
	node.add_child(body)
	match kind:
		"bloom_bunny", "sun_wheel", "pie_pumpkin", "snow_friend":
			Props.add_box(body, Vector3(0.55, 0.8, 0.55), Vector3.UP * 0.4)
		"bench":
			Props.add_box(body, Vector3(1.36, 0.49, 0.57), Vector3(0, 0.245, 0))
			Props.add_box(body, Vector3(1.3, 0.56, 0.13), Vector3(0, 0.74, -0.28))
		"log_stool":
			Props.add_box(body, Vector3(0.52, 0.48, 0.52), Vector3.UP * 0.24)
		"fire_ring":
			Props.add_box(body, Vector3(0.86, 0.2, 0.86), Vector3.UP * 0.1)
		"stone_bath":
			Props.add_box(body, Vector3(0.62, 0.72, 0.62), Vector3.UP * 0.36)
		"clay_urn":
			Props.add_box(body, Vector3(0.6, 0.66, 0.6), Vector3.UP * 0.33)
		"scarecrow":
			Props.add_box(body, Vector3(0.5, 1.3, 0.5), Vector3.UP * 0.65)
		"cone_chime":
			Props.add_box(body, Vector3(0.14, 1.2, 0.14), Vector3.UP * 0.6)
		"rose_arch":
			for side in [-1, 1]:
				Props.add_box(body, Vector3(0.2, 1.8, 0.54), Vector3(0.644 * side, 0.9, 0))
			Props.add_box(body, Vector3(1.4, 0.31, 0.5), Vector3(0, 2.14, 0))
		"picket_fence":
			for side: Vector2i in (joins if not joins.is_empty() else [Vector2i.LEFT, Vector2i.RIGHT]):
				var size := Vector3(0.8, 0.68, 0.18) if side.x else Vector3(0.18, 0.68, 0.8)
				Props.add_box(body, size, Vector3(side.x * 0.4, 0.34, side.y * 0.4))
		"glow_post", "moon_lamp":
			Props.add_box(body, Vector3(0.34, 1.78, 0.34), Vector3(0, 0.89, 0))
		"flower_sign":
			Props.add_box(body, Vector3(0.21, 1.32, 0.21), Vector3(0, 0.66, 0))
			Props.add_box(body, Vector3(1.24, 0.44, 0.25), Vector3(0, 1, 0))


func _clear(id: int) -> void:
	_lanterns.erase(id)
	_fires.erase(id)
	if _shown.has(id):
		_shown[id].queue_free()
	for notes: Dictionary in [_shown, _looks, _sprays, _showing_off]:
		notes.erase(id)


## A new piece drops into place with a small bounce.
func _settle(node: Node3D) -> void:
	var rest := node.position.y
	node.position.y = rest + 0.35
	var tween := node.create_tween()
	tween.tween_property(node, "position:y", rest, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _fence_joins(square: Vector2i, preview: Array[Vector2i] = [], moving := 0) -> Array[Vector2i]:
	var joins: Array[Vector2i] = []
	var layout := Session.garden.layout
	for side in Layout.SIDES:
		var neighbor := layout.piece_at(PieceKind.Layer.DECOR, square + side)
		if square + side in preview or (neighbor and neighbor != moving and layout.kind_of(neighbor).id == "picket_fence"):
			joins.append(side)
	return joins


## The sides on which a hose, tap or sprinkler meets another hose.
func _joins_of(id: int) -> Array[Vector2i]:
	var layout := Session.garden.layout
	var joins: Array[Vector2i] = []
	if layout.kind_of(id).id == "picket_fence":
		return _fence_joins(layout.area_of(id).position)
	if layout.kind_of(id).group != "water":
		return joins
	var is_hose := layout.kind_of(id).layer == PieceKind.Layer.HOSE
	var at: Vector2i = layout.pieces[id]["at"]
	for side in Layout.SIDES:
		var fixture := layout.piece_at(PieceKind.Layer.GROUND, at + side)
		var meets_fixture := is_hose and fixture and layout.kind_of(fixture).group == "water"
		if layout.piece_at(PieceKind.Layer.HOSE, at + side) or meets_fixture:
			joins.append(side)
	return joins


## High enough for whatever is planted below to reach its full size.
func _cover_height(area: Rect2i) -> float:
	var garden := Session.garden
	var top := PieceModel.LOWEST_COVER
	for plant in garden.plants_in(garden.layout.bed_at(area.position)):
		top = maxf(top, PlantShapes.full_size(garden.plants[plant]["species"]).x + 1.2)
	for square in Layout.squares_in(area):
		var support := garden.layout.piece_at(PieceKind.Layer.SUPPORT, square)
		if support:
			top = maxf(top, PieceModel.SUPPORT_HEIGHTS[garden.layout.pieces[support]["kind"]] + 1.2)
	return top


func _make_spray() -> CPUParticles3D:
	var spray := CPUParticles3D.new()
	var drop := Paint.ball(0.045)
	drop.radial_segments = 6
	drop.rings = 3
	drop.material = Paint.toon(Color("d9edf2"))
	spray.mesh = drop
	spray.amount = 160
	spray.lifetime = 1.0
	spray.position.y = 0.65
	spray.direction = Vector3.UP
	spray.spread = 62.0
	spray.initial_velocity_min = 3.6
	spray.initial_velocity_max = 5.6
	spray.gravity = Vector3(0.0, -9.0, 0.0)
	spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spray.emitting = false
	return spray


func _add_flat(flat: MeshInstance3D, shader: Shader) -> void:
	var tile := PlaneMesh.new()
	tile.size = Vector2.ONE
	var material := ShaderMaterial.new()
	material.shader = shader
	flat.mesh = tile
	flat.material_override = material
	flat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flat.visible = false
	add_child(flat)


func _place_marker(marker: MeshInstance3D, area: Rect2i, height: float, color: Color) -> void:
	var size := Vector2(area.size) * MapData.SQUARE
	marker.visible = true
	marker.position = MapData.area_middle(area) + Vector3.UP * height
	marker.scale = Vector3(size.x, 1.0, size.y)
	var material := marker.material_override as ShaderMaterial
	material.set_shader_parameter("size", size)
	material.set_shader_parameter("color", color)
	material.set_shader_parameter("line", 0.09)
