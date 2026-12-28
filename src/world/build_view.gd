class_name BuildView
extends Node3D
## Shows everything built on the lawn apart from the beds: paths, hoses, sprinklers, supports
## and covers. Decorations are here too, wherever they stand, and those in the cottage. While you
## build, it also shows the grid and a preview of the next piece.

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
## Pixels to a unit in the picture of where decorations keep the grass down.
const STOOD_DETAIL := 4
## Outlines float above the grass, or just above the floor.
const OVER_GRASS := 0.26
const OVER_FLOOR := 0.04
## Beds are drawn by GardenView, so in the grass and ground they only need to be "something".
const BED_VALUE := 9.0

## Every pane glows. Only the four nearest posts need real lights.
const MAX_LIGHTS := 4
## So many of those can be on strings of lanterns, this far apart, while other lamps are waiting.
const STRUNG_LIGHTS := 2
const STRUNG_APART := 3.0
const POST_LIGHT := 1.32
const FIRE_LIGHT := 0.62
## Half the size of the cottage's own rug, and how thick it is. Another one lies on top.
const ROOM_RUG := Vector2(1.87, 1.4)
const OVER_ROOM_RUG := 0.034
## How high up the light of each kind shines, where it is not on a post.
const LIGHT_HEIGHTS: Dictionary[String, float] = {"fire_ring": FIRE_LIGHT, "stone_lantern": 0.66, "cone_torch": 1.6, "clay_stove": 0.5,
	"bamboo_torch": 1.9, "candle_cluster": 0.75, "carved_pumpkin": 0.65, "shell_lamp": 0.75, "lantern_line": 1.15,
	"bluebell_lamp": 0.8, "stone_hearth": 0.35, "snowdrop_lamps": 0.62, "foxfire_log": 0.55, "seed_lights": 0.12, "ceiling_lamp": -1.2,
	"camp_kettle": 0.32, "clay_oven": 0.74, "snow_lantern": 0.4, "firefly_jar": 0.4, "jar_garden": 0.4, "fairy_dollhouse": 0.6,
	"toadstool_house": 0.5, "acorn_house": 0.6, "teapot_house": 0.4, "birch_tower": 0.8, "root_door": 0.5, "stump_stair": 0.3,
	"skirting_door": 0.2, "book_stairs": 0.36}
## Where it shines from when that is not above the middle, in the space of the piece.
const LIGHT_ASIDE: Dictionary[String, Vector3] = {"bluebell_lamp": Vector3(0.345, 0.0, 0.0), "stone_hearth": Vector3(0.0, 0.0, 0.5), "seed_lights": Vector3(0.0, 0.0, 0.3),
	"clay_oven": Vector3(0.0, 0.0, 0.55), "toadstool_house": Vector3(0.0, 0.0, 0.6), "acorn_house": Vector3(0.0, 0.0, 0.55), "teapot_house": Vector3(0.0, 0.0, 0.6),
	"birch_tower": Vector3(0.0, 0.0, 0.55), "root_door": Vector3(0.0, 0.0, 0.45), "stump_stair": Vector3(0.0, 0.0, 0.5), "skirting_door": Vector3(0.0, 0.0, 0.25),
	"book_stairs": Vector3(0.18, 0.0, 0.25), "fairy_dollhouse": Vector3(0.0, 0.0, 0.4), "snowdrop_lamps": Vector3(0.04, 0.0, 0.1), "foxfire_log": Vector3(0.0, 0.0, 0.15)}
## Those that do not shine like a candle.
const LIGHT_TINTS: Dictionary[String, Color] = {"foxfire_log": Color("9fe0a8"), "firefly_jar": Color("e6ef8e"), "jar_garden": Color("e6ef8e")}
## Tall poles with something hung between them.
const STRUNG: Array[String] = ["lantern_line", "wool_bunting", "bunting"]
## Lights with something right beside them. They fade slowly from a gentle start, because one that
## fades as fast as a lamp post's is far too bright up close.
const SMALL_LIGHTS: Array[String] = ["candle_cluster", "carved_pumpkin", "shell_lamp", "lantern_line", "bamboo_torch", "bluebell_lamp",
	"snowdrop_lamps", "foxfire_log", "seed_lights", "camp_kettle", "clay_oven", "snow_lantern", "firefly_jar", "jar_garden", "fairy_dollhouse",
	"toadstool_house", "acorn_house", "teapot_house", "birch_tower", "root_door", "stump_stair", "skirting_door", "book_stairs"]
## A fire in the wall lights the floor and the faces before it, not the stones around it.
const HEARTH_LIGHT := Color("ffa65c")
## Fires are lit once it is this dark, from 0 to 1.
const FIRE_LIT := 0.2
## Piece id -> how it stood when the grass was last kept down.
var _stood: Dictionary = {}
var _lanterns: Dictionary[int, Node3D] = {}
var _lights: Array[OmniLight3D] = []
## The flames of fire rings, torches, candles and stoves, which are out by day.
var _fires: Dictionary[int, Node3D] = {}
var _flame: ShaderMaterial
## The wide fire of a hearth is close to the eye, and glows less.
var _hearth_flame: ShaderMaterial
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
var _meadow_map: MapData
var _tracks: MultiMeshInstance3D
var _has_washing := false
var _show_tracks := false
var _fairy_tracks: MultiMeshInstance3D
var _grid := MeshInstance3D.new()
var _outline := MeshInstance3D.new()
var _reach := MeshInstance3D.new()
var _chosen := MeshInstance3D.new()
var _planning := 0.0
var _ghost: Node3D
var _ghost_look := ""


func build() -> void:
	_flame = PieceModel.fire_finish()
	_hearth_flame = PieceModel.fire_finish()
	_hearth_flame.set_shader_parameter("glow_strength", 0.3)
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
	_meadow = meadow
	_meadow_map = Place.here.map()
	_match_garden(false)
	_keep_grass_down()


func refresh() -> void:
	_ghost_look = ""
	_match_garden(false)
	_keep_grass_down()


func _process(delta: float) -> void:
	if _has_washing and Session.is_active() and _show_tracks != after_rain(Session.today(), Session.clock.hour):
		_keep_grass_down()
	_planning = lerpf(_planning, 1.0 if _grid.visible else 0.0, 1.0 - exp(-FADE_EASE * delta))
	RenderingServer.global_shader_parameter_set("planning", _planning)
	if not _lanterns.is_empty() or not _lights.is_empty():
		_light_posts()
	var is_morning := Session.is_active() and Session.clock.hour < SPRINKLING_ENDS and not Session.today().is_wet()
	for id in _sprays:
		_showing_off[id] = maxf(_showing_off[id] - delta, 0.0)
		_sprays[id].emitting = id in _running and (is_morning or _showing_off[id] > 0.0)


func _add_glass(node: Node3D, piece: Dictionary) -> void:
	PieceModel.add_glass(node, piece).set_instance_shader_parameter("thins_out", 1.0)


func _light_posts() -> void:
	var night := SkyRig.darkness(Session.clock.hour)
	var lit := _lit_hearth()
	PieceModel.light_glass(night)
	_flame.set_shader_parameter("glow_strength", 0.35 + night * 0.4)
	var time := Time.get_ticks_msec() / 1000.0
	for id in _fires:
		_fires[id].visible = night > FIRE_LIT or id == lit
		if not Settings.less_motion:
			PieceModel.flicker(_fires[id], time + id * 0.37)
	var camera := get_viewport().get_camera_3d()
	var active := mini(MAX_LIGHTS, _lanterns.size()) if (night > 0.0 or lit) and camera else 0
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
	var closest: Array = _lanterns.values().filter(func(node: Node3D) -> bool: return not node.get_meta(&"unlit", false))
	active = mini(active, closest.size())
	if closest.size() > active:
		var eye := camera.global_position
		closest.sort_custom(func(a: Node3D, b: Node3D) -> bool:
			return eye.distance_squared_to(a.global_position) < eye.distance_squared_to(b.global_position))
		_spare_lights(closest, active)
	for i in _lights.size():
		_lights[i].visible = i < active
		if i < active:
			var aside: Vector3 = closest[i].get_meta(&"light_aside", Vector3.ZERO)
			_lights[i].position = closest[i].position + closest[i].basis * aside + Vector3.UP * float(closest[i].get_meta(&"light", POST_LIGHT))
			var is_small: bool = closest[i].get_meta(&"small_light", false)
			_lights[i].omni_attenuation = 0.4 if is_small else 1.3
			var is_tiny: bool = closest[i].get_meta(&"tiny_light", false)
			_lights[i].omni_range = 2.8 if is_tiny else 3.4 if is_small else 4.8
			_lights[i].light_energy = (1.0 if closest[i].get_meta(&"piece", 0) == lit and lit else night) * (0.34 if is_tiny else 1.9 if is_small else 1.65)
			_lights[i].light_color = closest[i].get_meta(&"light_color", Palette.BUTTER)
			if closest[i].get_meta(&"is_hearth", false):
				_lights[i].light_color = HEARTH_LIGHT
				_lights[i].omni_attenuation = 1.0
				_lights[i].omni_range = 3.2
				_lights[i].light_energy *= 0.5
			_lights[i].visible = _lights[i].light_energy > 0.0


## The hearth that somebody lit before dusk today, or 0.
func _lit_hearth() -> int:
	var folk := Session.garden.market.folk if Session.garden else null
	return folk.fire["id"] if folk and WinterEvening.is_lit(folk, Place.here.id, Session.clock.day) else 0


## Panels of one string of lanterns stand so close that every other one is enough. The rest go to
## the back, so that they don't put out the lamps beside them.
static func _spare_lights(closest: Array[Node3D], active: int) -> void:
	var strung := PackedVector3Array()
	var i := 0
	for turn in closest.size():
		if i >= active:
			return
		var lamp := closest[i]
		if lamp.has_meta(&"strung"):
			var is_near := strung.size() >= STRUNG_LIGHTS
			for other in strung:
				is_near = is_near or other.distance_to(lamp.position) < STRUNG_APART
			if is_near:
				closest.append(closest.pop_at(i))
				continue
			strung.append(lamp.position)
		i += 1


func show_grid(is_shown: bool) -> void:
	_grid.visible = is_shown
	if not is_shown:
		hide_ghost()


## Previews a piece where it would go.
func show_ghost(kind: PieceKind, area: Rect2i, does_fit: bool) -> void:
	var middle := MapData.spot_position(Session.garden.propped_spot(area, kind))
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
	if layout.kind_of(piece).is_free():
		_place_free_marker(_chosen, layout.pieces[piece], DecorSpots.foot_of(layout.pieces[piece]).half * 2.0, CHOSEN)
		return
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
	if patch.has("bottled"):
		var id: int = patch.pieces.keys()[0]
		var pose := pose_of(Session.garden.layout.pieces[id])
		var at := pose * Vector3(0, 0.437, 0.608)
		var jar := Paint.part(self, GardenKit.mesh(preload("res://src/world/hive_view.gd").JARS[patch.bottled]), Color.WHITE, at)
		var reveal := jar.create_tween()
		if not Settings.less_motion:
			reveal.tween_property(jar, "position", pose * Vector3(0, 0.617, 0.768), 0.35).set_trans(Tween.TRANS_SINE)
		reveal.tween_interval(0.65)
		reveal.tween_callback(jar.queue_free)
	# Covers rise when something tall is planted under them.
	if patch.has("pieces"):
		_ghost_look = ""
	if patch.has("pieces") or patch.has("plants"):
		_match_garden(true)
	if patch.has("pieces") and _stands_elsewhere(patch["pieces"]):
		_keep_grass_down()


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
		if kind.is_free():
			_match_free(id, kind, is_change)
			continue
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
	node.position = MapData.spot_position(Session.garden.propped_spot(area, kind), height)
	add_child(node)
	_shown[id] = node
	if kind.waters:
		_sprays[id] = _make_spray()
		_showing_off[id] = 0.0
		node.add_child(_sprays[id])


## Draws a decoration or a wildlife home where it stands.
func _match_free(id: int, kind: PieceKind, is_change: bool) -> void:
	var piece := Session.garden.layout.pieces[id]
	# A slope is only known once the land is there.
	var drawn := piece.duplicate()
	for key in SetToys.VOLATILE:
		drawn.erase(key)
	var look := str([drawn, piece["inside"] or _meadow_map == Place.here.map()])
	if _looks.get(id, "") == look:
		return
	var is_new := not _shown.has(id)
	_clear(id)
	_looks[id] = look
	var node := PieceModel.create_free(piece)
	node.transform = pose_of(piece)
	add_child(node)
	_shown[id] = node
	_solid_parts(node, piece)
	node.set_meta(&"piece", id)
	if not kind.seats.is_empty():
		node.add_to_group(&"seats")
	if kind.id == "beehive":
		var hive := preload("res://src/world/hive_view.gd").new()
		node.add_child(hive)
		hive.dress(id, piece)
	elif kind.id == "sanctuary":
		node.add_child(preload("res://src/world/butterfly_flight.gd").new())
	elif PieceModel.PANES.has(kind.id):
		_add_glass(node, piece)
		_lanterns[id] = node
	elif PieceModel.FIRES.has(kind.id):
		_lanterns[id] = node
		_fires[id] = PieceModel.add_flames(node, kind.id, _hearth_flame if kind.id == WinterEvening.HEARTH else _flame)
		_fires[id].visible = SkyRig.darkness(Session.clock.hour) > FIRE_LIT or id == _lit_hearth()
	elif LIGHT_HEIGHTS.has(kind.base):
		# These say for themselves when they are lit.
		_lanterns[id] = node
		node.set_meta(&"unlit", true)
	if LIGHT_HEIGHTS.has(kind.id):
		node.set_meta(&"light", LIGHT_HEIGHTS[kind.id])
		node.set_meta(&"light_aside", LIGHT_ASIDE.get(kind.id, Vector3.ZERO))
		node.set_meta(&"is_hearth", kind.id == WinterEvening.HEARTH)
		node.set_meta(&"small_light", kind.id in SMALL_LIGHTS)
		# A window the size of a hand lights its own doorstep and no more.
		node.set_meta(&"tiny_light", kind.is_fairy or kind.id == "snow_lantern")
		node.set_meta(&"light_color", LIGHT_TINTS.get(kind.id, Palette.BUTTER))
	if kind.id == "lantern_line":
		node.set_meta(&"strung", true)
	if MovingDecor.moves(kind):
		var motion := MovingDecor.create(kind)
		node.add_child(motion)
		motion.setup(id, piece)
	if piece["inside"]:
		Paint.shelter(node)
	if is_change and is_new:
		# Keep the collider still while the painted part settles.
		for part in node.get_children():
			if part is MeshInstance3D or part is MovingDecor:
				_settle(part)


## Where a free piece stands in the world. Low and wide ones lean with a slope, a fence climbs
## it, and tall ones stay upright.
static func pose_of(piece: Dictionary) -> Transform3D:
	var kind := PieceKind.find(piece["kind"])
	var stand: Vector3 = piece["stand"]
	var turned := Basis(Vector3.UP, piece["turn"])
	if piece["inside"] or not (kind.leans or piece.has("length")):
		var place := DecorSpots.place_of(piece)
		if kind.is_rug and piece["inside"] and (DecorSpots.flat(stand) / (ROOM_RUG + kind.foot / 2.0)).length() < 1.0:
			place.y += OVER_ROOM_RUG
		return Transform3D(turned, place)
	var map := Place.here.map()
	if absf(stand.y - map.height_at(stand.x, stand.z)) > DecorSpots.RAISED:
		return Transform3D(turned, stand)
	var foot := DecorSpots.foot_of(piece)
	var across := _rise(map, foot.middle, foot.right() * foot.half.x)
	if piece.has("length"):
		# Poles stay upright and only what is strung between them follows the slope.
		return Transform3D(turned * (Basis(Vector3(1.0, across, 0.0), Vector3.UP, Vector3.BACK) if kind.id in STRUNG else Basis(Vector3.BACK, atan(across))), stand)
	var along := _rise(map, foot.middle, foot.back() * foot.half.y)
	var normal := (turned * Vector3(-across, 1.0, -along)).normalized()
	return Transform3D(Basis(Quaternion(Vector3.UP, normal)) * turned, stand)


## How steeply the ground climbs in this direction.
static func _rise(map: MapData, middle: Vector2, reach: Vector2) -> float:
	var there := middle + reach
	var back := middle - reach
	return (map.height_at(there.x, there.y) - map.height_at(back.x, back.y)) / (2.0 * reach.length())


## Previews decorations. "planned" is all that a press would put down, and "fitting" what of it
## has room.
func show_free_ghost(planned: Array[Dictionary], fitting: Array[Dictionary]) -> void:
	_reach.visible = false
	var first := planned[0]
	var line := first.duplicate()
	var size := DecorSpots.foot_of(first).half * 2.0
	if planned.size() > 1:
		line["stand"] = (first["stand"] + planned[-1]["stand"]) / 2.0
		size.x *= planned.size()
	_place_free_marker(_outline, line, size, BLOCKED if fitting.is_empty() else FITS)
	var look := str(fitting.map(func(piece: Dictionary) -> Array: return [piece["kind"], piece.get("length"), piece.get("sides")]))
	if look != _ghost_look:
		_drop_ghost()
		_ghost_look = look
		_ghost = Node3D.new()
		for piece in fitting:
			var part := PieceModel.create_free(piece)
			if PieceModel.PANES.has(piece["kind"]):
				_add_glass(part, piece)
			if MovingDecor.moves(PieceKind.find(piece["kind"])):
				var still := MovingDecor.create(PieceKind.find(piece["kind"]))
				part.add_child(still)
				still.setup(0, piece)
			_ghost.add_child(part)
		add_child(_ghost)
	for i in fitting.size():
		(_ghost.get_child(i) as Node3D).transform = pose_of(fitting[i])


func _place_free_marker(marker: MeshInstance3D, piece: Dictionary, size: Vector2, color: Color) -> void:
	size += Vector2.ONE * 0.14
	_dress_marker(marker, size, color)
	var kind := PieceKind.find(piece["kind"])
	var stand: Vector3 = piece["stand"]
	var is_up: bool = not piece["inside"] and absf(stand.y - Place.here.map().height_at(stand.x, stand.z)) > DecorSpots.RAISED
	marker.transform = pose_of(piece).translated_local(Vector3.UP * (OVER_FLOOR if piece["inside"] or is_up else OVER_GRASS)).scaled_local(Vector3(size.x, 1.0, size.y))
	if kind.is_ceiling:
		# Below what hangs there, where it can be seen from the floor.
		marker.transform = pose_of(piece).translated_local(Vector3.DOWN * kind.tall).scaled_local(Vector3(size.x, 1.0, size.y))
	if kind.hangs:
		# Upright, around what hangs on the wall.
		size = Vector2(kind.foot.x, kind.tall) + Vector2.ONE * 0.14
		_dress_marker(marker, size, color)
		marker.transform = pose_of(piece) * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.0, kind.tall / 2.0, 0.02)).scaled_local(Vector3(size.x, 1.0, size.y))


## The free piece that a look along this line meets first, or 0.
func looked_at(from: Vector3, direction: Vector3, reach: float) -> int:
	var found := 0
	var nearest := reach
	var layout := Session.garden.layout
	for id in _shown:
		if not layout.pieces.has(id) or not layout.kind_of(id).is_free():
			continue
		var pose := _shown[id].transform.affine_inverse()
		var bounds := (_shown[id].get_child(0) as MeshInstance3D).get_aabb()
		# The moving parts of play equipment reach beyond the fixed base.
		if layout.kind_of(id).id in ["peapod_seesaw", "pinecone_skittles"] or (layout.kind_of(id).id in Minigame.KINDS and layout.kind_of(id).id not in SetToys.KINDS):
			for child in _shown[id].get_children():
				if child is MovingDecor:
					for part in child.get_children():
						if part is MeshInstance3D and part.visible:
							bounds = bounds.merge(part.transform * part.get_aabb())
		var hit: Variant = bounds.intersects_ray(pose * from, pose.basis * direction)
		if hit == null:
			continue
		var distance := (_shown[id].transform * (hit as Vector3)).distance_to(from)
		if distance >= reach:
			continue
		# A canopy can enclose an item on the counter. Let the item win in either draw order.
		if found and DecorSpots.is_on(layout.pieces[found], layout.pieces[id]):
			continue
		if distance < nearest or (found and DecorSpots.is_on(layout.pieces[id], layout.pieces[found])):
			nearest = distance
			found = id
	return found


## The colliders of everything that stands free, for looking past it. Those with a top to put
## things on can be left out.
func free_bodies(but_tables := false) -> Array[RID]:
	var found: Array[RID] = []
	for id in _shown:
		if Session.garden.layout.pieces.has(id) and Session.garden.layout.kind_of(id).is_free() and not (but_tables and Session.garden.layout.kind_of(id).top != Vector3.ZERO):
			for part in _shown[id].get_children():
				if part is StaticBody3D:
					found.append((part as StaticBody3D).get_rid())
	return found


## Whether any of these has come, gone or moved. A lit oven or a played drum has not.
func _stands_elsewhere(changed: Dictionary) -> bool:
	return changed.keys().any(func(id: int) -> bool: return _stood.get(id) != _place_of(id))


static func _place_of(id: int) -> Variant:
	var piece: Dictionary = Session.garden.layout.pieces.get(id, {})
	return [piece["kind"], piece["stand"], piece["turn"], piece.get("length")] if DecorSpots.is_free(piece) else null


## Grass and flowers would grow through anything low, so they stay down where it stands.
func _keep_grass_down() -> void:
	if not is_instance_valid(_meadow) or _meadow_map != Place.here.map():
		return
	var width := _meadow_map.size * STOOD_DETAIL
	var stood := Image.create_empty(width, width, false, Image.FORMAT_R8)
	var lines := PackedVector3Array()
	var doors := PackedVector3Array()
	_stood.clear()
	for id in Session.garden.layout.pieces:
		_stood[id] = _place_of(id)
	for piece: Dictionary in Session.garden.layout.pieces.values():
		if not DecorSpots.is_free(piece) or piece["inside"]:
			continue
		if piece.kind == "twig_washline":
			lines.append(piece.stand)
		elif piece.kind == "mouse_door" and absf(piece.stand.y - _meadow_map.height_at(piece.stand.x, piece.stand.z)) < 0.12:
			doors.append(pose_of(piece) * Vector3(0, 0, 0.24))
		var foot := DecorSpots.foot_of(piece).grown(0.1)
		var middle := (foot.middle + Vector2.ONE * _meadow_map.half) * STOOD_DETAIL
		var reach := ceili((foot.half.length() + 0.3) * STOOD_DETAIL)
		for y in range(maxi(int(middle.y) - reach, 0), mini(int(middle.y) + reach + 1, width)):
			for x in range(maxi(int(middle.x) - reach, 0), mini(int(middle.x) + reach + 1, width)):
				var gap := foot.distance_to((Vector2(x, y) + Vector2.ONE * 0.5) / STOOD_DETAIL - Vector2.ONE * _meadow_map.half)
				var down := 1.0 - smoothstep(0.0, 0.3, gap)
				if down > stood.get_pixel(x, y).r:
					stood.set_pixel(x, y, Color(down, 0.0, 0.0))
	var small := FairyCorner.trails(Session.garden.layout.pieces, _meadow_map)
	_has_washing = not lines.is_empty() and not doors.is_empty() or not small.is_empty()
	_show_tracks = _has_washing and after_rain(Session.today(), Session.clock.hour)
	var trail: Array[Transform3D] = []
	if _show_tracks:
		trail = mouse_path(lines, doors, _meadow_map)
	_draw_tracks(trail, stood)
	if not _show_tracks:
		small.clear()
	_draw_fairy_tracks(small, stood)
	_meadow.set_stood(ImageTexture.create_from_image(stood))


static func after_rain(today: DayWeather, hour: float) -> bool:
	return today.kind in [DayWeather.Kind.RAIN, DayWeather.Kind.DRIZZLE, DayWeather.Kind.STORM] and hour >= today.ends


## A mouse goes home to the closest doorstep. Small paired prints follow the terrain.
static func mouse_path(lines: PackedVector3Array, doors: PackedVector3Array, map: MapData) -> Array[Transform3D]:
	var prints: Array[Transform3D] = []
	for start in lines:
		var end := Vector3.INF
		var nearest := 5.0
		for door in doors:
			var distance := start.distance_to(door)
			if distance < nearest:
				end = door
				nearest = distance
		if end == Vector3.INF:
			continue
		var way := DecorSpots.flat(start).direction_to(DecorSpots.flat(end))
		var count := ceili(nearest / 0.21)
		for i in range(1, count + 1):
			var t := float(i) / count
			var spot := DecorSpots.flat(start.lerp(end, t)) + way.orthogonal() * 0.067 * sin(TAU * t)
			var foot := map.on_ground(spot)
			var up := (map.on_ground(spot + Vector2.DOWN * 0.04) - foot).cross(map.on_ground(spot + Vector2.RIGHT * 0.04) - foot).normalized()
			var forward := map.on_ground(spot + way * 0.05) - foot
			prints.append(Transform3D(Basis.looking_at(forward, up), foot + up * 0.008))
	return prints


func _draw_tracks(prints: Array[Transform3D], stood: Image) -> void:
	if prints.is_empty():
		if _tracks:
			_tracks.hide()
		return
	if not _tracks:
		_tracks = MultiMeshInstance3D.new()
		_tracks.multimesh = MultiMesh.new()
		_tracks.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		_tracks.multimesh.mesh = GardenKit.mesh(load(MovingDecor.PART % "mouse_tracks"))
		_tracks.material_override = PieceModel.painted_finish()
		_tracks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_tracks)
	_tracks.show()
	_tracks.multimesh.instance_count = prints.size()
	for i in prints.size():
		_tracks.multimesh.set_instance_transform(i, prints[i])
		var at := (DecorSpots.flat(prints[i].origin) + Vector2.ONE * _meadow_map.half) * STOOD_DETAIL
		stood.fill_rect(Rect2i(Vector2i(at.round()) - Vector2i.ONE, Vector2i(2, 2)), Color.WHITE)


func _draw_fairy_tracks(prints: Array[Transform3D], stood: Image) -> void:
	if prints.is_empty():
		if _fairy_tracks:
			_fairy_tracks.hide()
		return
	if not _fairy_tracks:
		_fairy_tracks = MultiMeshInstance3D.new()
		_fairy_tracks.multimesh = MultiMesh.new()
		_fairy_tracks.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		_fairy_tracks.multimesh.mesh = GardenKit.mesh(load(MovingDecor.PART % "fairy_tracks"))
		_fairy_tracks.material_override = PieceModel.painted_finish()
		_fairy_tracks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_fairy_tracks)
	_fairy_tracks.show()
	_fairy_tracks.multimesh.instance_count = prints.size()
	for i in prints.size():
		_fairy_tracks.multimesh.set_instance_transform(i, prints[i])
		var at := (DecorSpots.flat(prints[i].origin) + Vector2.ONE * _meadow_map.half) * STOOD_DETAIL
		stood.fill_rect(Rect2i(Vector2i(at.round()) - Vector2i.ONE, Vector2i(2, 2)), Color.WHITE)


## Leave the archway clear and the seat low enough to hop onto.
func _solid_parts(node: Node3D, piece: Dictionary) -> void:
	var body := StaticBody3D.new()
	node.add_child(body)
	var kind := PieceKind.find(piece["kind"])
	if kind.id in STRUNG:
		# Colliders can't be slanted.
		body.basis = node.basis.inverse() * Basis(Vector3.UP, piece["turn"])
	for box: AABB in FurnitureSolids.BOXES.get(kind.base, SetSolids.BOXES.get(kind.base, [])):
		Props.add_box(body, box.size, box.get_center())
	match kind.base:
		"hopping_round":
			var round_top := CylinderShape3D.new()
			round_top.radius = 0.38
			round_top.height = 0.28
			var shape := CollisionShape3D.new()
			shape.shape = round_top
			shape.position.y = 0.14
			body.add_child(shape)
		"balance_branch":
			Props.add_box(body, Vector3(2.39, 0.36, 0.42), Vector3.UP * 0.18)
		"photo_board":
			Props.add_box(body, Vector3(2.08, 0.71, 0.13), Vector3.UP * 0.355)
			for x in [-0.91, 0.0, 0.91]:
				Props.add_box(body, Vector3(0.2, 0.52, 0.15), Vector3(x, 0.96, 0))
		"peapod_seesaw":
			Props.add_box(body, Vector3(2.63, 0.5, 0.43), Vector3.UP * 0.25)
		"pinecone_skittles":
			Props.add_box(body, Vector3(1.69, 0.33, 3.34), Vector3(0.115, 0.165, 0))
		"bark_slide":
			body.add_to_group(Gnome.SLIDES)
			for i in 3:
				var height := (i + 1) * 0.4
				var z := -1.53 + 0.55 * i
				Props.add_box(body, Vector3(1.02, height, 0.55), Vector3(0, height * 0.5, z))
				for x in [-0.46, 0.46]:
					Props.add_box(body, Vector3(0.09, 0.4, 0.55), Vector3(x, height + 0.2, z))
			# Follow the curve of the split branch all the way out to its flat lip.
			var previous := Vector3(0, 1.2, -0.155)
			for point: Vector3 in [Vector3(0, 1.08, 0.09), Vector3(0, 0.75, 0.55), Vector3(0, 0.419, 1.03),
					Vector3(0, 0.22, 1.39), Vector3(0, 0.145, 1.66), Vector3(0, 0.145, 1.81)]:
				var turn := Basis(Vector3.RIGHT, atan2(previous.y - point.y, point.z - previous.z))
				var size := Vector3(1.02, 0.12, point.distance_to(previous) + 0.008)
				Props.add_box(body, size, (point + previous) * 0.5 - turn.y * 0.06, turn)
				previous = point
		"willow_lookout":
			Props.add_box(body, Vector3(1.65, 1.19, 1.58), Vector3(0.32, 0.595, -0.18))
			for z in [-0.86, 0.5]:
				Props.add_box(body, Vector3(1.56, 0.58, 0.12), Vector3(0.31, 1.48, z))
			Props.add_box(body, Vector3(0.12, 0.58, 1.45), Vector3(1.04, 1.48, -0.18))
			for i in 2:
				var step_height := 0.395 + 0.4 * i
				Props.add_box(body, Vector3(0.62, step_height, 0.62), Vector3(-0.92, step_height / 2.0, 0.71 - i * 0.79))
		"ring_toss":
			Props.add_box(body, Vector3(1.91, 0.12, 0.8), Vector3(0, 0.06, Minigame.PEG_Z))
			for i in 3:
				var h := 1.06 if i == 1 else 0.85
				Props.add_box(body, Vector3(0.13, h, 0.13), Vector3((i - 1) * Minigame.PEG_GAP, h * 0.5, Minigame.PEG_Z))
		"umbrella_crock":
			Props.add_box(body, Vector3(0.4, 0.97, 0.4), Vector3.UP * 0.485)
		"dough_trough":
			Props.add_box(body, Vector3(0.97, 0.62, 0.56), Vector3.UP * 0.31)
		"snail_theatre":
			Props.add_box(body, Vector3(2.05, 0.81, 0.44), Vector3(0, 0.405, 0.09))
			for x in [-0.94, 0.94]:
				Props.add_box(body, Vector3(0.16, 1.74, 0.28), Vector3(x, 0.87, 0))
			Props.add_box(body, Vector3(2.05, 0.28, 0.27), Vector3(0, 1.73, 0))
		"play_stall":
			Props.add_box(body, Vector3(2.46, 0.75, 0.87), Vector3.UP * 0.375)
			for x in [-1.12, 1.12]:
				Props.add_box(body, Vector3(0.12, 1.82, 0.73), Vector3(x, 0.91, 0))
			Props.add_box(body, Vector3(2.57, 0.19, 1.12), Vector3(0, 1.86, 0))
		"crown_pegs":
			Props.add_box(body, Vector3(0.17, 1.52, 0.17), Vector3.UP * 0.76)
			Props.add_box(body, Vector3(1.06, 0.52, 0.24), Vector3(0, 1.06, 0.08))
		"walnut_porch":
			Props.add_box(body, Vector3(0.68, 0.51, 0.46), Vector3.UP * 0.255)
		"wooden_scales", "thimble_planter":
			Props.add_box(body, Vector3(kind.foot.x * 0.72, kind.tall * 0.65, kind.foot.y * 0.74), Vector3.UP * kind.tall * 0.325)
		"boot_bench", "pie_safe", "bedside_crate":
			Props.add_box(body, Vector3(kind.top.x, kind.top.y, kind.top.z), Vector3.UP * kind.top.y / 2.0)
		"mug_tray", "lidded_hamper", "jam_crocks", "bread_board", "pie_stand", "seed_pairs", "bee_and_snail":
			Props.add_box(body, Vector3(kind.foot.x, kind.tall * 0.7, kind.foot.y), Vector3.UP * kind.tall * 0.35)
		"matchbox_cart", "twig_washline", "mouse_gate", "boot_scraper", "patchwork_quilt":
			# Walk over a toy village without catching a boot on a tiny post.
			pass
		"checked_blanket", "footprint_mat", "hat_pegs", "pressed_bloom", "copper_pans":
			pass
		"zen_portrait", "junior_portrait", "clover_portrait", "pebble_portrait", "hazel_portrait", "puddle_portrait":
			pass
		"willow_basket":
			# As high as the cushion inside, for Zen's feet.
			_add_mound(body, Vector2(1.76, 1.64), 0.12)
		"dog_cushion":
			_add_mound(body, Vector2(1.6, 2.2), 0.13)
		"flowerpot_hide":
			# Open at the front, with room for Pebble to walk in.
			for side in [-1, 1]:
				Props.add_box(body, Vector3(0.09, 0.8, 0.88), Vector3(0.52 * side, 0.4, -0.02))
			Props.add_box(body, Vector3(1.0, 0.8, 0.08), Vector3(0, 0.4, -0.44))
			Props.add_box(body, Vector3(1.0, 0.09, 0.9), Vector3(0, 0.905, -0.02))
		"hollow_stump":
			# As high as the moss inside, with the high wall behind it.
			_add_mound(body, Vector2(0.96, 0.96), 0.17)
			Props.add_box(body, Vector3(0.8, 0.6, 0.12), Vector3(0, 0.3, -0.42))
		"reed_nest":
			# As high as the down inside, with the tall reeds behind it.
			_add_mound(body, Vector2(0.9, 0.9), 0.095)
			Props.add_box(body, Vector3(0.7, 0.7, 0.12), Vector3(0, 0.35, -0.41))
		"landing_rail":
			Props.add_box(body, Vector3(1.0, 0.96, 0.14), Vector3.UP * 0.48)
		"toadstool_seat":
			Props.add_box(body, Vector3(0.24, 0.3, 0.24), Vector3.UP * 0.15)
			Props.add_box(body, Vector3(0.62, 0.24, 0.62), Vector3.UP * 0.38)
			body.add_to_group(Gnome.BOUNCY)
		"willow_chair":
			Props.add_box(body, Vector3(0.74, 0.42, 0.62), Vector3(0, 0.21, 0.05))
			Props.add_box(body, Vector3(0.8, 0.62, 0.16), Vector3(0, 0.68, -0.3))
			for side in [-1, 1]:
				Props.add_box(body, Vector3(0.13, 0.26, 0.5), Vector3(0.38 * side, 0.5, 0.02))
		"picnic_table":
			Props.add_box(body, Vector3(kind.top.x, 0.1, kind.top.z), Vector3.UP * (kind.top.y - 0.05))
			Props.add_box(body, Vector3(1.2, 0.6, 0.2), Vector3.UP * 0.3)
			for side in [-1, 1]:
				Props.add_box(body, Vector3(1.62, 0.4, 0.28), Vector3(0, 0.2, 0.65 * side))
		"stone_lantern":
			Props.add_box(body, Vector3(0.5, 1.14, 0.5), Vector3.UP * 0.57)
		"cone_edging", "shell_edging":
			# Low enough to walk over.
			pass
		"reed_screen":
			Props.add_box(body, Vector3(piece["length"], 1.2, 0.14), Vector3.UP * 0.6)
		"rain_gutter":
			Props.add_box(body, Vector3(piece["length"], 0.7, 0.2), Vector3.UP * 0.35)
		"twig_fence", "pebble_path":
			# Nothing to trip over.
			pass
		"acorn_xylophone":
			# Its sides slope, so that anybody can walk onto the bars.
			var shape := CollisionShape3D.new()
			var hull := ConvexPolygonShape3D.new()
			for side_x: float in [-1.0, 1.0]:
				for side_z: float in [-1.0, 1.0]:
					hull.points += PackedVector3Array([Vector3(1.32 * side_x, 0.0, 0.52 * side_z), Vector3(1.05 * side_x, 0.1, 0.29 * side_z)])
			shape.shape = hull
			body.add_child(shape)
		"leaf_tent":
			for side in [-1, 1]:
				Props.add_box(body, Vector3(0.1, 1.86, 2.0), Vector3(-0.47 * side, 0.83, 0), Basis(Vector3.BACK, -0.47 * side))
		"stone_wall":
			Props.add_box(body, Vector3(piece["length"], kind.top.y, 0.3), Vector3.UP * kind.top.y / 2.0)
		"garden_gate":
			# Only the posts, because the gate opens for everybody.
			for side in [-1, 1]:
				Props.add_box(body, Vector3(0.18, 1.1, 0.18), Vector3(0.71 * side, 0.55, 0))
		"tumbled_pots":
			Props.add_box(body, Vector3(0.95, 0.42, 0.5), Vector3(0, 0.21, -0.1))
		"barrow_planter":
			Props.add_box(body, Vector3(0.7, 0.6, 0.95), Vector3(0, 0.3, 0.05))
		"sundial":
			Props.add_box(body, Vector3(0.5, 0.74, 0.5), Vector3.UP * 0.37)
		"bubble_stone":
			Props.add_box(body, Vector3(0.6, 0.66, 0.6), Vector3.UP * 0.33)
			Props.add_box(body, Vector3(0.96, 0.14, 0.96), Vector3.UP * 0.07)
		"cone_hedgehog":
			Props.add_box(body, Vector3(0.34, 0.3, 0.44), Vector3.UP * 0.15)
		"whirligig":
			Props.add_box(body, Vector3(0.14, 1.2, 0.14), Vector3.UP * 0.6)
		"little_human":
			Props.add_box(body, Vector3(0.28, 0.6, 0.5), Vector3.UP * 0.3)
		"willow_mat", "cone_garland", "pebble_mosaic", "wool_rug", "corn_dolly":
			pass
		"tea_table":
			Props.add_box(body, Vector3(0.7, 0.44, 0.7), Vector3.UP * 0.22)
			Props.add_box(body, Vector3(0.4, 0.16, 0.36), Vector3.UP * 0.52)
		"slab_bench":
			Props.add_box(body, Vector3(1.32, 0.49, 0.5), Vector3.UP * 0.245)
		"swing_seat":
			# Room to walk up from the front. The seat is only solid where it hangs at rest.
			Props.add_box(body, Vector3(1.2, 0.47, 0.46), Vector3(0, 0.235, 0))
			Props.add_box(body, Vector3(1.2, 0.4, 0.12), Vector3(0, 0.66, -0.25))
			for side in [-1, 1]:
				Props.add_box(body, Vector3(0.12, 1.4, 0.8), Vector3(0.81 * side, 0.7, 0))
			Props.add_box(body, Vector3(1.9, 0.1, 0.1), Vector3.UP * 1.54)
		"cone_torch":
			Props.add_box(body, Vector3(0.16, 1.2, 0.16), Vector3.UP * 0.6)
		"clay_stove":
			Props.add_box(body, Vector3(0.6, 0.56, 0.6), Vector3.UP * 0.28)
			Props.add_box(body, Vector3(0.24, 0.6, 0.24), Vector3.UP * 0.84)
		"willow_hurdle":
			Props.add_box(body, Vector3(piece["length"], 1.2, 0.14), Vector3.UP * 0.6)
		"willow_tunnel":
			for side in [-1, 1]:
				Props.add_box(body, Vector3(0.14, 1.5, 1.66), Vector3(0.74 * side, 0.75, 0))
			Props.add_box(body, Vector3(1.0, 0.14, 1.66), Vector3.UP * 2.06)
		"moon_gate":
			for side in [-1, 1]:
				Props.add_box(body, Vector3(0.5, 0.5, 0.42), Vector3(1.1 * side, 0.25, 0))
				Props.add_box(body, Vector3(0.36, 1.2, 0.4), Vector3(1.14 * side, 1.1, 0))
				Props.add_box(body, Vector3(0.5, 0.4, 0.38), Vector3(0.82 * side, 1.86, 0))
			Props.add_box(body, Vector3(1.3, 0.4, 0.38), Vector3.UP * 2.12)
			_add_sill(body)
		"clay_boot":
			Props.add_box(body, Vector3(0.3, 0.6, 0.34), Vector3(0, 0.3, -0.09))
			Props.add_box(body, Vector3(0.26, 0.28, 0.26), Vector3(0, 0.14, 0.2))
		"hanging_basket":
			Props.add_box(body, Vector3(0.14, 1.5, 0.14), Vector3(-0.12, 0.75, 0))
		"strawberry_pot":
			Props.add_box(body, Vector3(0.5, 0.62, 0.5), Vector3.UP * 0.31)
		"herb_spiral":
			Props.add_box(body, Vector3(1.1, 0.24, 1.1), Vector3.UP * 0.12)
			Props.add_box(body, Vector3(0.6, 0.44, 0.6), Vector3.UP * 0.22)
		"stacked_stones":
			Props.add_box(body, Vector3(0.38, 0.66, 0.34), Vector3.UP * 0.33)
		"frog_spout":
			Props.add_box(body, Vector3(0.72, 0.16, 0.72), Vector3(0, 0.08, 0.17))
			Props.add_box(body, Vector3(0.36, 0.6, 0.32), Vector3(0, 0.3, -0.2))
		"wishing_well":
			Props.add_box(body, Vector3(1.1, 0.64, 1.1), Vector3.UP * 0.32)
			for side in [-1, 1]:
				Props.add_box(body, Vector3(0.12, 0.9, 0.12), Vector3(0.5 * side, 1.05, 0))
			Props.add_box(body, Vector3(1.4, 0.36, 1.0), Vector3.UP * 1.64)
		"mouse_door":
			Props.add_box(body, Vector3(0.46, 0.42, 0.14), Vector3(0, 0.21, -0.02))
		"clay_snail":
			Props.add_box(body, Vector3(0.26, 0.34, 0.44), Vector3.UP * 0.17)
		"wind_bells":
			Props.add_box(body, Vector3(0.12, 1.4, 0.12), Vector3(-0.41, 0.7, 0))
		"cone_owl":
			Props.add_box(body, Vector3(0.16, 0.66, 0.16), Vector3.UP * 0.33)
			Props.add_box(body, Vector3(0.34, 0.52, 0.3), Vector3.UP * 0.92)
		"drying_rack":
			Props.add_box(body, Vector3(1.1, 1.02, 0.36), Vector3.UP * 0.51)
		"log_basket":
			Props.add_box(body, Vector3(0.62, 0.46, 0.5), Vector3.UP * 0.23)
		"tea_dresser":
			Props.add_box(body, Vector3(1.2, 0.78, 0.44), Vector3.UP * 0.39)
			Props.add_box(body, Vector3(1.2, 0.86, 0.26), Vector3(0, 1.2, -0.09))
		"flower_screen":
			Props.add_box(body, Vector3(1.24, 1.32, 0.2), Vector3.UP * 0.66)
		"straw_bale":
			Props.add_box(body, Vector3(0.9, 0.42, 0.54), Vector3.UP * 0.21)
		"moss_cushion":
			Props.add_box(body, Vector3(0.56, 0.19, 0.56), Vector3.UP * 0.095)
		"woolly_footstool":
			Props.add_box(body, Vector3(0.5, 0.36, 0.4), Vector3.UP * 0.18)
		"candle_cluster":
			Props.add_box(body, Vector3(0.3, 0.2, 0.3), Vector3.UP * 0.1)
		"carved_pumpkin":
			Props.add_box(body, Vector3(0.42, 0.36, 0.42), Vector3.UP * 0.18)
		"shell_lamp":
			Props.add_box(body, Vector3(0.3, 0.36, 0.3), Vector3.UP * 0.18)
		"lantern_line", "wool_bunting":
			# Only the poles, so that everybody can walk below.
			for side in [-1, 1]:
				Props.add_box(body, Vector3(0.09, 1.4, 0.09), Vector3(piece["length"] / 2.0 * side, 0.7, 0))
		"bamboo_torch":
			Props.add_box(body, Vector3(0.14, 1.36, 0.14), Vector3.UP * 0.68)
		"bamboo_screen":
			Props.add_box(body, Vector3(piece["length"], 1.22, 0.14), Vector3.UP * 0.61)
		"moss_ball":
			Props.add_box(body, Vector3(0.28, 0.32, 0.28), Vector3.UP * 0.16)
		"bamboo_tipper":
			Props.add_box(body, Vector3(0.62, 0.14, 0.62), Vector3(0.24, 0.07, 0))
			Props.add_box(body, Vector3(0.56, 0.62, 0.3), Vector3(-0.26, 0.31, 0))
		"straw_skep":
			Props.add_box(body, Vector3(0.52, 0.66, 0.52), Vector3.UP * 0.33)
		"moss_hare":
			Props.add_box(body, Vector3(0.36, 0.6, 0.5), Vector3.UP * 0.3)
		"shell_chime":
			Props.add_box(body, Vector3(0.12, 1.2, 0.12), Vector3(-0.18, 0.6, 0))
		"cone_tree":
			Props.add_box(body, Vector3(0.32, 0.62, 0.32), Vector3.UP * 0.31)
		"bookcase":
			Props.add_box(body, Vector3(1.08, kind.top.y, 0.38), Vector3.UP * kind.top.y / 2.0)
		"rocking_chair":
			Props.add_box(body, Vector3(0.6, 0.43, 0.56), Vector3(0, 0.215, 0.05))
			Props.add_box(body, Vector3(0.6, 0.66, 0.14), Vector3(0, 0.74, -0.28))
		"flower_vase":
			Props.add_box(body, Vector3(0.18, 0.34, 0.18), Vector3.UP * 0.17)
		"beehive":
			Props.add_box(body, Vector3(0.94, 1.41, 0.8), Vector3.UP * 0.705)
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
			if piece.has("length"):
				Props.add_box(body, Vector3(piece["length"], 0.68, 0.18), Vector3.UP * 0.34)
			for side in DecorSpots.sides_of(piece):
				var size := Vector3(0.8, 0.68, 0.18) if side.x else Vector3(0.18, 0.68, 0.8)
				Props.add_box(body, size, Vector3(side.x * 0.4, 0.34, side.y * 0.4))
		"glow_post", "moon_lamp":
			Props.add_box(body, Vector3(0.34, 1.78, 0.34), Vector3(0, 0.89, 0))
		"flower_sign":
			Props.add_box(body, Vector3(0.21, 1.32, 0.21), Vector3(0, 0.66, 0))
			Props.add_box(body, Vector3(1.24, 0.44, 0.25), Vector3(0, 1, 0))


## Something low and soft, with sloping sides to walk up.
func _add_mound(body: StaticBody3D, size: Vector2, height: float) -> void:
	var mound := ConvexPolygonShape3D.new()
	var points := PackedVector3Array()
	for corner: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
		var foot := corner * size
		var top := foot - corner.sign() * height * 1.6
		points.append_array([Vector3(foot.x, -0.02, foot.y), Vector3(top.x, height, top.y)])
	mound.points = points
	var shape := CollisionShape3D.new()
	shape.shape = mound
	body.add_child(shape)


## The stones at the foot of a round gate, with a gentle slope up on both sides.
func _add_sill(body: StaticBody3D) -> void:
	var slope := ConvexPolygonShape3D.new()
	var points := PackedVector3Array()
	for side: float in [-1.0, 1.0]:
		for end: float in [-0.8, 0.8]:
			points.append_array([Vector3(end, 0.0, side * 0.6), Vector3(end, 0.12, side * 0.17), Vector3(end, -0.1, side * 0.6)])
	slope.points = points
	var shape := CollisionShape3D.new()
	shape.shape = slope
	body.add_child(shape)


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
	for plant in garden.plants_in(garden.layout.bed_at(area.position)):
		var look := {"size": 1.0, "bolted": garden.has_bolted(plant)}
		top = maxf(top, PlantShapes.height_of(garden.species_of(plant), look) + 1.2)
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
	_dress_marker(marker, size, color)
	marker.transform = Transform3D(Basis.from_scale(Vector3(size.x, 1.0, size.y)), MapData.area_middle(area) + Vector3.UP * height)


func _dress_marker(marker: MeshInstance3D, size: Vector2, color: Color) -> void:
	marker.visible = true
	var material := marker.material_override as ShaderMaterial
	material.set_shader_parameter("size", size)
	material.set_shader_parameter("color", color)
	material.set_shader_parameter("line", 0.09)
