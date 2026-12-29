extends StaticBody3D
## One enclosed room shared by the garden's players, using ordinary movement and poses.

const WOOD := Color("77503b")
const HONEY := Color("b78253")
const CREAM := Color("ffe1ad")
const TEAL := Color("397974")
const RUST := Color("b94e38")
var accent := TEAL
var trim := RUST
var plaster := Color("f2dfbd")
var _pane: ShaderMaterial
var _ribbons: Dictionary[String, MeshInstance3D] = {}


func _ready() -> void:
	position = MapData.ROOM
	_shell()
	_bed()
	_ribbon_board()
	_ground_furniture()
	if position == MapData.ROOM:
		var fireside := FiresideView.new()
		fireside.spare = _ledge_pots
		add_child(fireside)
	Paint.shelter(self)
	add_to_group(PAPERED)
	Session.garden_replaced.connect(_refresh)
	Session.garden_changed.connect(func(patch: Dictionary) -> void:
		if patch.has("walls") and is_inside_tree():
			for wall: int in patch["walls"]:
				if _curtains.has(wall):
					_curtains[wall].hang(Session.garden.paper_on(wall))
				else:
					_hang(wall, Session.garden.paper_on(wall))
			Sounds.play_at(_sound_of(patch["walls"].keys()[0]), position + Vector3.UP * 2.0, 2.0)
		if patch.has("market"):
			_show_ribbons())
	_refresh()


const SURFACE := preload("res://shaders/cottage_surface.gdshader")
enum Finish { LIMEWASH, TIMBER, WOOL, FLOOR, LAID }
## The room that everybody can paper is in this group.
const PAPERED := &"papered_room"
## How far down a roll hangs while it is only being tried, and the seconds to get there, to go
## all the way and to roll up again.
const TRIED := 0.6
## Most of a new floor is laid out, since it is hidden near the bed when you face the door.
const FLOOR_TRIED := 0.86
const TRY_SECONDS := 0.35
const HANG_SECONDS := 1.1
const UNROLL_SECONDS := 0.3
## The paint and paper of each wall, by the way it faces in quarter turns, and then of the floor.
## Places are numbered as in Wallpaper.
var _walls: Array[ShaderMaterial] = []
var _papers: Array[String] = ["", "", "", "", ""]
var _tried: Array[String] = ["", "", "", "", ""]
var _rolling: Array[Tween] = [null, null, null, null, null]
var _curtains: Dictionary[int, WindowCurtains] = {}
var _finishes: Dictionary[String, ShaderMaterial] = {}
var _sunbeam := SpotLight3D.new()
var _pendants: Array[OmniLight3D] = []
var _last_night := -1.0
## The little pots on the ledge of the round window across from the bed.
var _ledge_pots: Array[Node3D] = []


# Bake soft floor contact from furniture footprints once, including under the rug.
func _ground_furniture() -> void:
	const SCALE := 24
	var marks := Image.create_empty(8 * SCALE, 6 * SCALE, false, Image.FORMAT_R8)
	for node in get_children():
		if not node is CollisionShape3D or not node.shape is BoxShape3D:
			continue
		var size: Vector3 = node.shape.size
		if size.y > 3 or size.x > 5 or node.position.y > 1.5:
			continue
		var center := (Vector2(node.position.x, node.position.z) + Vector2(4, 3)) * SCALE
		var half := Vector2(size.x, size.z) * SCALE * 0.5
		var spread := 9.0
		var extent := half + Vector2.ONE * spread
		for y in range(maxi(0, floori(center.y - extent.y)), mini(marks.get_height(), ceili(center.y + extent.y))):
			for x in range(maxi(0, floori(center.x - extent.x)), mini(marks.get_width(), ceili(center.x + extent.x))):
				var d := (Vector2(x + 0.5, y + 0.5) - center).abs() - half
				var shade := 1.0 - smoothstep(-2.0, spread, d.max(Vector2.ZERO).length())
				marks.set_pixel(x, y, Color(maxf(shade, marks.get_pixel(x, y).r), 0, 0))
	var contacts := ImageTexture.create_from_image(marks)
	for material: ShaderMaterial in _finishes.values():
		material.set_shader_parameter("contacts", contacts)


## Sculpted decorations from tools/models/interiors.py, painted with the shared finishes.
func _art(model: String, finish: GardenKit.Finish, at := Vector3.ZERO, scale_by := 1.0,
		parent: Node3D = self) -> MeshInstance3D:
	return GardenKit.part(parent, load("res://assets/models/interior/%s.glb" % model), finish,
		Color.WHITE, at, Vector3.ZERO, Vector3.ONE * scale_by)


## A potted plant: one of the flower colors, or "taro" for broad leaves. Turned by where it
## stands, so neighbors never match.
func _pot(at: Vector3, radius: float, bloom: String) -> void:
	var turn := at.x * 137.0 + at.z * 71.0
	_art("pot", GardenKit.Finish.CLAY, at, radius).rotation_degrees.y = turn
	var taro := bloom == "taro"
	_art("taro" if taro else "bloom_" + bloom, GardenKit.Finish.BOTANICAL, at,
		radius / 0.29 if taro else radius).rotation_degrees.y = 0.0 if taro else turn


func _finish(part: MeshInstance3D, tint: Color, finish: Finish, size := Vector3.ONE) -> void:
	var key := "%s/%d" % [tint.to_html(), finish]
	if not _finishes.has(key):
		var material := ShaderMaterial.new()
		material.shader = SURFACE
		material.set_shader_parameter("pigment", tint)
		material.set_shader_parameter("night", maxf(0.0, _last_night))
		material.set_shader_parameter("finish", finish)
		if finish == Finish.LIMEWASH:
			material.set_shader_parameter("clapboard", _door_style() == "hut")
			material.set_shader_parameter("alpine", _door_style() == "chalet")
		_finishes[key] = material
	part.material_override = _finishes[key]
	part.set_instance_shader_parameter("room_origin", position)
	part.set_instance_shader_parameter("panel_size", size)
	var axis := Vector3.ZERO
	axis[size.max_axis_index()] = 1.0
	part.set_instance_shader_parameter("grain_axis", axis)


func _board(at: Vector3, size: Vector3, tint: Color, solid := false) -> void:
	var board := Paint.part(self, Paint.rounded(size, 0.12, 12) if not solid else Paint.box(size), tint, at)
	if tint == WOOD or tint == HONEY:
		_finish(board, tint, Finish.TIMBER, size)
	elif solid and tint == plaster:
		_finish(board, tint, Finish.LIMEWASH)
	elif at.y < 0.05:
		_finish(board, tint, Finish.WOOL)
	if solid:
		Props.add_box(self, size, at)


## What comes in at the window, and from under a snowy sky.
const SNOW_LIGHT := Color("c9d8ee")
const SUNLIGHT := Color("ffebbf")
## How dim it gets indoors by day when it rains or snows, as a share of the night.
const GLOOM := {DayWeather.Kind.SNOW: 0.6, DayWeather.Kind.STORM: 0.6, DayWeather.Kind.RAIN: 0.4, DayWeather.Kind.HAIL: 0.4, DayWeather.Kind.FOG: 0.25}


func set_night(night: float) -> void:
	_pane.set_shader_parameter("night", night)
	var outside := night
	night = maxf(night, GLOOM.get(Session.today().kind, 0.0) if Session.is_active() else 0.0)
	# Under a snowy sky it is as dim indoors all day, but the curtains still wait for the evening.
	for curtains: WindowCurtains in _curtains.values():
		curtains.set_night(outside, night)
	if is_equal_approx(_last_night, night):
		return
	_last_night = night
	for material: ShaderMaterial in _finishes.values():
		material.set_shader_parameter("night", night)
	var is_snowy := Session.is_active() and Session.today().kind == DayWeather.Kind.SNOW
	_sunbeam.light_energy = (1.9 if is_snowy else 3.3) * (1.0 - night)
	_sunbeam.light_color = SNOW_LIGHT if is_snowy else SUNLIGHT
	for lamp in _pendants:
		lamp.light_energy = lerpf(0.38, 1.32, night)


## Every wall has paint of its own, so that each can wear another paper.
func _wall(facing: int, at: Vector3, size: Vector3) -> void:
	var board := Paint.part(self, Paint.box(size), plaster, at)
	_finish(board, plaster, Finish.LIMEWASH)
	var paint: ShaderMaterial = _finishes[_finishes.find_key(board.material_override)].duplicate()
	paint.set_shader_parameter("facing", facing)
	_finishes["wall/%d" % facing] = paint
	board.material_override = paint
	_walls.resize(Wallpaper.FLOOR + 1)
	_walls[facing] = paint
	Props.add_box(self, size, at)


## A thin sheet over the boards, which shows only where another floor has been laid.
func _laid_floor() -> void:
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(8.0, 6.0)
	var floor_ := Paint.part(self, sheet, Color.WHITE, Vector3.UP * 0.004)
	_finish(floor_, Color.WHITE, Finish.LAID)
	floor_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_walls[Wallpaper.FLOOR] = floor_.material_override


func _sound_of(place: int) -> String:
	if place != Wallpaper.FLOOR:
		return "wool" if _curtains.has(place) else "page"
	return "step_stone" if Session.garden.paper_on(place) in ["tiles", "flagstones"] else "step_wood"


## A rod over a window, for the curtains that may hang there.
func _curtain_rod(frame: Node3D, wall: int) -> void:
	var is_round := wall != 0
	var curtains := WindowCurtains.new()
	curtains.position = Vector3(0.0, 0.76, 0.27) if is_round else Vector3(0.0, 0.93, 0.31) if _door_style() == "hut" else Vector3(0.0, 0.84, 0.5)
	frame.add_child(curtains)
	if is_round:
		curtains.setup(0.76, 0.5, 1.35)
	elif _door_style() == "hut":
		curtains.setup(0.94, 0.6, 1.58)
	else:
		curtains.setup(0.97, 0.56, 1.39)
	_curtains[Wallpaper.WINDOWS[wall]] = curtains


## Holds a roll up against one wall to see how it looks, and rolls up any other. No paper or
## what already hangs there puts everything back.
func try_paper(wall: int, paper: String) -> void:
	for one: int in _curtains:
		_curtains[one].try_on(paper if one == wall else "")
	for one in Wallpaper.FLOOR + 1:
		var wanted := paper if one == wall and paper != _papers[one] else ""
		if wanted == _tried[one]:
			continue
		_tried[one] = wanted
		if wanted != "":
			_dress(one, "over", wanted)
			_roll(one, 0.0, FLOOR_TRIED if one == Wallpaper.FLOOR else TRIED, TRY_SECONDS)
		else:
			_roll(one, _rolled(one), 0.0, UNROLL_SECONDS)


## Unrolls new paper down a wall for everyone, or rolls up the old one.
func _hang(wall: int, paper: String) -> void:
	var old := _papers[wall]
	if paper == old:
		return
	var from := _rolled(wall) if _tried[wall] == paper else 0.0
	_papers[wall] = paper
	_tried[wall] = ""
	if paper == "":
		_dress(wall, "under", "")
		_dress(wall, "over", old)
		_roll(wall, 1.0, 0.0, HANG_SECONDS * 0.7)
	else:
		_dress(wall, "over", paper)
		_roll(wall, from, 1.0, HANG_SECONDS * (1.0 - from * 0.5))
		_rolling[wall].tween_callback(func() -> void:
			_dress(wall, "under", paper)
			_walls[wall].set_shader_parameter("rolled", 0.0))


func _rolled(wall: int) -> float:
	var share: Variant = _walls[wall].get_shader_parameter("rolled")
	return share if share is float else 0.0


func _roll(wall: int, from: float, to: float, seconds: float) -> void:
	if _rolling[wall]:
		_rolling[wall].kill()
	_walls[wall].set_shader_parameter("rolled", from)
	_rolling[wall] = create_tween()
	_rolling[wall].tween_property(_walls[wall], "shader_parameter/rolled", to, seconds).from(from).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Sets the paper on the wall itself ("under") or on the roll that comes down over it ("over").
func _dress(wall: int, layer: String, paper: String) -> void:
	var look := Wallpaper.find(paper)
	_walls[wall].set_shader_parameter(layer + "_is_paper", look != null)
	if look:
		_walls[wall].set_shader_parameter(layer + "_sheet", look.sheet())
		_walls[wall].set_shader_parameter(layer + "_line", look.line)
		_walls[wall].set_shader_parameter(layer + "_boards", look.boards)


## Shows what hangs in this garden at once.
func _show_papers() -> void:
	for window: int in _curtains:
		_curtains[window].show_now(Session.garden.paper_on(window))
	for wall in Wallpaper.FLOOR + 1:
		if _rolling[wall]:
			_rolling[wall].kill()
		_papers[wall] = Session.garden.paper_on(wall)
		_tried[wall] = ""
		_walls[wall].set_shader_parameter("rolled", 0.0)
		_dress(wall, "under", _papers[wall])


func _shell() -> void:
	_pane = ShaderMaterial.new()
	_pane.shader = preload("res://shaders/cottage_glass.gdshader")
	_pane.set_shader_parameter("lagoon", _door_style() == "hut")
	_pane.set_shader_parameter("alpine", _door_style() == "chalet")
	Props.add_box(self, Vector3(8.4, 0.3, 6.4), Vector3.DOWN * 0.15)
	for i in 16:
		var plank := Paint.part(self, Paint.box(Vector3(0.5, 0.16, 6.3)),
			HONEY.lerp(WOOD, 0.12 * (i * 7 % 5)), Vector3(i * 0.5 - 3.75, -0.08, 0))
		_finish(plank, Color("c19769").lerp(WOOD, 0.065 * (i * 7 % 5)), Finish.FLOOR, Vector3(0.5, 0.16, 6.3))
	_board(Vector3(0, 3.4, 0), Vector3(8.6, 0.3, 6.6), WOOD, true)
	for side: int in [-1, 1]:
		_wall(1 if side < 0 else 3, Vector3(side * 4.1, 1.6, 0), Vector3(0.2, 3.5, 6.6))
		_wall(0 if side < 0 else 2, Vector3(0, 1.6, side * 3.1), Vector3(8.5, 3.5, 0.2))
		for y: float in [0.07, 0.86, 3.08]:
			_board(Vector3(side * 3.97, y, 0), Vector3(0.16, 0.15, 6.1), WOOD)
			_board(Vector3(0, y, side * 2.97), Vector3(8, 0.15, 0.16), WOOD)
		for end: int in [-1, 1]:
			_board(Vector3(side * 3.9, 1.6, end * 2.9), Vector3(0.34, 3.4, 0.34), WOOD)
	_laid_floor()
	for x: float in [-2.7, 0, 2.7]:
		_board(Vector3(x, 3.15, 0), Vector3(0.23, 0.33, 6.1), HONEY)
	for angle: float in [0, 90, -90]:
		var frame := Node3D.new()
		add_child(frame)
		frame.rotation_degrees.y = angle
		frame.position = frame.basis * Vector3(0, 1.83, -2.95 if angle == 0 else -3.95)
		if angle == 0:
			if _door_style() == "hut":
				_coastal_window(frame)
			else:
				GardenKit.part(frame, Home.WINDOW, GardenKit.Finish.JOINERY, Color.WHITE)
				Props.glow(frame, _pane, GardenKit.mesh(Home.PANE), Vector3.ZERO)
		else:
			_art("porthole", GardenKit.Finish.JOINERY, Vector3.ZERO, 1.0, frame)
			Props.glow(frame, _pane, Paint.tube(0.53, 0.53, 0.04, 36), Vector3(0, 0, 0.07), Vector3(90, 0, 0))
		if position == MapData.ROOM:
			_curtain_rod(frame, 0 if angle == 0 else 1 if angle > 0 else 3)
	_joinery()
	_door()
	_rug()
	_lamps()


func _coastal_window(frame: Node3D) -> void:
	Props.glow(frame, _pane, Paint.box(Vector3(1.31, 1.32, 0.06)), Vector3.ZERO)
	_art("shutter_window", GardenKit.Finish.JOINERY, Vector3.ZERO, 1.0, frame)


func _door_style() -> String:
	return Place.here.land.home


func _door() -> void:
	var style := _door_style()
	var turn := Vector3(0, 180, 0)
	# The door stands proud of the wall. Without this the view from behind a gnome would back into it.
	Props.add_box(self, Vector3(1.7, 2.6, 0.44), Vector3(0, 1.3, 2.8))
	if not Home.REGIONAL.has(style):
		var door := Vector3(0, 0, 2.84)
		GardenKit.part(self, Home.DOOR, GardenKit.Finish.JOINERY, Color.WHITE, door, turn)
		Props.glow(self, _pane, GardenKit.mesh(Home.PORTHOLE), door, turn)
		return
	var sill: Vector2 = Home.THRESHOLDS[style]
	var offset := Vector3(0, -sill.y, 3.025 + sill.x)
	GardenKit.part(self, Home.REGIONAL[style].door, GardenKit.Finish.JOINERY, Color.WHITE, offset, turn)
	# The outdoor glass mesh also contains every other window. Only fill this porthole.
	var pane := Vector3(0, 1.52 if style == "stump" else 1.655, 2.68)
	Props.glow(self, _pane, Paint.tube(0.254, 0.254, 0.009, 32), pane, Vector3(90, 0, 0))


func _rug_name() -> String:
	return "home"


func _rug() -> void:
	var rug := _art("rug_" + _rug_name(), GardenKit.Finish.WOOL)
	_finish(rug, Color.WHITE, Finish.WOOL)


func _lamps() -> void:
	# A broad shaft from the left window gives all the small objects one shadow direction.
	add_child(_sunbeam)
	_sunbeam.position = Vector3(-3.69, 2.16, 0.22)
	_sunbeam.basis = Basis.looking_at(Vector3(1.3, 0.1, -1.02) - _sunbeam.position)
	_sunbeam.light_color = SUNLIGHT
	_sunbeam.spot_range = 9.2
	_sunbeam.spot_angle = 52
	_sunbeam.spot_attenuation = 0.64
	_sunbeam.spot_angle_attenuation = 1.55
	_sunbeam.shadow_enabled = true
	_sunbeam.shadow_blur = 0.9
	_sunbeam.shadow_bias = 0.1
	_sunbeam.shadow_normal_bias = 2.0
	# No size, for the same reason as the sun outdoors: it hatches small shadows.
	_sunbeam.light_size = 0.0
	for x: float in [-2, 2]:
		var light := OmniLight3D.new()
		light.position = Vector3(x, 2.36, 0)
		light.light_color = Color("ffdeb0")
		light.omni_range = 6.8
		light.omni_attenuation = 0.78
		add_child(light)
		_pendants.append(light)
		var at := Vector3(x, 0, 0)
		_art("lantern", GardenKit.Finish.JOINERY, at)
		_art("lantern_glass", GardenKit.Finish.JOINERY, at).material_override = Paint.toon(CREAM, CREAM, 1.25)
	set_night(SkyRig.darkness(Session.clock.hour))


func _joinery() -> void:
	var style := _door_style()
	# Braced oak corners and pairs of dowels like the orchard porch.
	for side: int in [-1, 1]:
		for end: int in [-1, 1]:
			var at := Vector3(side * 3.51, 2.72, end * 2.77)
			_house("brace", GardenKit.Finish.JOINERY, at).rotation_degrees = Vector3(0, 90 - 90 * side, 43)
		if style == "chalet":
			_board(Vector3(side * 1.22, 1.58, -2.91), Vector3(0.15, 3.14, 0.14), WOOD)
		# Small pots set on the round window ledges, which the view must not back into.
		Props.add_box(self, Vector3(0.42, 0.62, 1.3), Vector3(side * 3.84, 1.54, 0))
		var before := get_child_count()
		_pot(Vector3(side * 3.82, 1.22, side * 0.38), 0.1, "cream")
		if side > 0:
			_ledge_pots.assign(get_children().slice(before))
	_art("pegs", GardenKit.Finish.JOINERY)
	if style != "chalet":
		_art("garland_window", GardenKit.Finish.BOTANICAL)
	_art("garland_door", GardenKit.Finish.BOTANICAL)
	if style == "chalet":
		var box := Vector3(2.68, 1.88, -2.78)
		_board(box, Vector3(1.71, 0.12, 0.39), WOOD)
		for i in 3:
			_pot(box + Vector3((i - 1) * 0.52, 0.06, 0), 0.167, "red")
	if position == MapData.ROOM and style != "chalet":
		for x: float in [1.82, 3.16]:
			_board(Vector3(x, 1.662, -2.82), Vector3(0.105, 0.25, 0.22), WOOD)
		_board(Vector3(2.49, 1.82, -2.77), Vector3(1.94, 0.12, 0.45), WOOD)
		for i in 3:
			_pot(Vector3(1.88 + i * 0.6, 1.88, -2.72), 0.156 if i != 1 else 0.2, ["lilac", "cream", "orange"][i])


func _bed(at := MapData.BED) -> void:
	Props.add_box(self, Vector3(1.48, 0.55, 2.16), at + Vector3.UP * 0.275)
	_house("bed_frame", GardenKit.Finish.JOINERY, at)
	_house("bed_linen", GardenKit.Finish.WOOL, at)
	_house("bed_quilt_plain", GardenKit.Finish.WOOL, at)
	_house("bed_quilt_accent", GardenKit.Finish.WOOL, at, accent.lightened(0.14))
	_house("bed_quilt_trim", GardenKit.Finish.WOOL, at, trim.lightened(0.14))


## The furnishings from tools/models/house_props.py. White parts take the resident's own color.
func _house(model: String, finish: GardenKit.Finish, at: Vector3, dye := Color.WHITE) -> MeshInstance3D:
	return GardenKit.part(self, load("res://assets/models/house/%s.glb" % model), finish, dye, at)


func _ribbon_board() -> void:
	_board(Vector3(-2.72, 2, -2.93), Vector3(1.94, 1.17, 0.11), WOOD)
	_board(Vector3(-2.72, 2, -2.87), Vector3(1.81, 1.04, 0.055), TEAL)
	for id: String in MarketGreen.ROSETTES:
		var i := _ribbons.size()
		var at := Vector3(-2.72 + (i % 4 - 1.5) * 0.43, 2.25 - floori(i / 4.0) * 0.5, -2.8)
		Paint.part(self, Paint.ball(0.028), HONEY, at + Vector3.UP * 0.12)
		_ribbons[id] = GardenKit.part(self, MarketGreen.ROSETTES[id], GardenKit.Finish.WOOL, Color.WHITE, at)


func _show_ribbons() -> void:
	var won := MarketGreen.RIBBONS.earned(Session.garden.market)
	for id in _ribbons:
		_ribbons[id].visible = id in won


func _refresh() -> void:
	if Session.garden:
		_show_ribbons()
		_show_papers()
