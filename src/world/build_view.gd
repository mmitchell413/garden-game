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
	_match_garden(false)


func _process(delta: float) -> void:
	_planning = lerpf(_planning, 1.0 if _grid.visible else 0.0, 1.0 - exp(-FADE_EASE * delta))
	RenderingServer.global_shader_parameter_set("planning", _planning)
	var is_morning := Session.is_active() and Session.clock.hour < SPRINKLING_ENDS and not Session.today().is_wet()
	for id in _sprays:
		_showing_off[id] = maxf(_showing_off[id] - delta, 0.0)
		_sprays[id].emitting = id in _running and (is_morning or _showing_off[id] > 0.0)


func show_grid(is_shown: bool) -> void:
	_grid.visible = is_shown
	if not is_shown:
		hide_ghost()


## Previews a piece where it would go.
func show_ghost(kind: PieceKind, area: Rect2i, does_fit: bool) -> void:
	var middle := MapData.area_middle(area)
	var bed := Session.garden.layout.bed_at(area.position)
	var height := Session.garden.layout.kind_of(bed).height if bed else 0.0
	_place_marker(_outline, area, maxf(height + 0.14, 0.24), FITS if does_fit else BLOCKED)
	_reach.visible = kind.waters > 0 and does_fit
	if _reach.visible:
		_place_marker(_reach, area.grow(kind.waters).intersection(Layout.LAWN), 0.62, Palette.WASHED_BLUE)
	var look := "%s %s %s" % [kind.id, area.size, does_fit]
	if look != _ghost_look:
		_drop_ghost()
		_ghost_look = look
		if does_fit and not kind.paving and kind.placing != PieceKind.Placing.LINE:
			_ghost = _make_ghost(kind, area)
			add_child(_ghost)
	if _ghost:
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
	# Covers rise when something tall is planted under them.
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
		var look := "%s %s %s %.1f %s %s" % [kind.id, area, joins, top, height, bed]
		if _looks.get(id, "") != look:
			var is_new := not _shown.has(id)
			_clear(id)
			_looks[id] = look
			_show(id, kind, area, top, joins, height)
			if is_change and is_new:
				_settle(_shown[id])
		if is_change and id in _running and not id in were_running:
			_showing_off[id] = FIRST_SPRAY_SECONDS
	_built_texture.update(_built)


func _show(id: int, kind: PieceKind, area: Rect2i, top: float, joins: Array[Vector2i], height: float) -> void:
	var node := PieceModel.create(kind, area.size, top, joins, area.position)
	node.position = MapData.area_middle(area) + Vector3.UP * height
	add_child(node)
	_shown[id] = node
	if kind.waters:
		_sprays[id] = _make_spray()
		_showing_off[id] = 0.0
		node.add_child(_sprays[id])


func _clear(id: int) -> void:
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


## The sides on which a hose, tap or sprinkler meets another hose.
func _joins_of(id: int) -> Array[Vector2i]:
	var layout := Session.garden.layout
	var joins: Array[Vector2i] = []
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
	for slot in Layout.squares_in(Garden.slots_of(area)):
		var plant := garden.plant_at(slot)
		if plant:
			top = maxf(top, PlantShapes.full_size(garden.plants[plant]["species"]).x + 1.2)
		var support := garden.layout.piece_at(PieceKind.Layer.SUPPORT, Garden.square_of(slot))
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
