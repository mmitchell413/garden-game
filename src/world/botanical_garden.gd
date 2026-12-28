extends Node3D
## A shared corner of the market path, mirrored with each garden.
const STORIES := preload("res://src/garden/neighbor_stories.gd")
const CUP := preload("res://assets/models/market/story_cup.glb")
const SPOOL := preload("res://assets/models/market/story_spool.glb")
const THIMBLE := preload("res://assets/models/market/story_thimble.glb")
const STAFF := preload("res://assets/models/market/story_staff.glb")
const SAILS := preload("res://assets/models/market/story_sails.glb")
const BORDER := preload("res://assets/models/market/story_border.glb")
const KEEPSAKES := {"bramble": CUP, "pip": THIMBLE, "burdock": SPOOL, "wren": STAFF}
var _keepsakes: Dictionary[String, Node3D] = {}
var _gifts: Dictionary[String, Node3D] = {}
const SIGNAL_FLAG := preload("res://assets/models/structures/signal_flag.glb")
const MARKS := {WindSignal.SUN: preload("res://assets/models/structures/signal_sun.glb"), WindSignal.MOON: preload("res://assets/models/structures/signal_moon.glb")}
## The middles of the three bands on the flag.
const BANDS: Array[Vector3] = [Vector3(0, 1.42, 0.075), Vector3(0, 1.13, 0.07), Vector3(0, 0.84, 0.05)]
var _wheels: Array[MeshInstance3D] = []
## The wheel of each mark, and how fast it still spins from the last turn.
var _signal_wheels: Dictionary[String, MeshInstance3D] = {}
var _spin: Dictionary[String, float] = {}
var _signs: Array[Node3D] = []
var _flag: Node3D
var _bell: MeshInstance3D
var _swing := 0.0
var _map: MapData
var _front: Basis
var _crown := Node3D.new()


func build(map: MapData) -> void:
	_map = map
	_front = WindSignal.front(map)
	add_to_group("wind_wheels")
	var post := StaticBody3D.new()
	add_child(post)
	post.position = map.on_ground(map.botanical)
	post.basis = _front
	Props.add_box(post, Vector3(1.74, 1.72, 0.25), Vector3.UP * 0.86)
	_part(post, preload("res://assets/models/market/story_frame.glb"))
	_bell = _part(post, preload("res://assets/models/market/story_bell.glb"))
	_bell.position.y = 1.567
	var words := Label3D.new()
	words.text = "Grand Botanical Garden"
	words.font = CozyTheme.SCRIPT
	words.font_size = 64
	words.pixel_size = 0.00215
	words.modulate = Palette.CREAM
	words.outline_size = 2
	words.outline_modulate = Palette.CREAM
	words.position = Vector3(0, 0.536, 0.133)
	post.add_child(words)
	post.add_child(_crown)
	for side in [-1, 1]:
		var garland := _part(_crown, preload("res://assets/models/structures/nectar.glb"))
		garland.position = Vector3(0.65 * side, 1.67, 0)
		garland.scale = Vector3.ONE * 0.6

	for who: String in KEEPSAKES:
		var item := _part(self, KEEPSAKES[who])
		item.position = map.on_ground(map.keepsakes[who])
		var face := -map.keepsakes[who]
		item.rotation.y = atan2(face.x, face.y)
		if who == "wren":
			_wheel(item)
		_keepsakes[who] = item
		var gift := Node3D.new()
		add_child(gift)
		_gifts[who] = gift

	var seat := _place("bramble", preload("res://assets/models/structures/bench.glb"), -2.06, 0.0, 0.42)
	_solid(seat, Vector3(1.4, 0.48, 0.57))
	var cup := _part(seat, CUP)
	cup.position = Vector3(-0.4, 0.39, 0.05)
	cup.scale = Vector3.ONE * 0.38
	var gate := _place("burdock", preload("res://assets/models/structures/rose_arch.glb"), 2.45, 1.95, -0.55)
	for side in [-1, 1]:
		_solid(gate, Vector3(0.19, 1.95, 0.45), 0.644 * side)
		var bed := _place("pip", BORDER, -3.46 if side < 0 else 2.48,
			1.2 if side < 0 else -0.67, 1.18 if side < 0 else -0.52)
		_solid(bed, Vector3(1.64, 0.39, 0.6))
		var mark := WindSignal.SUN if side < 0 else WindSignal.MOON
		var spot: Vector3 = WindSignal.WHEELS[mark]
		var staff := _place("wren", STAFF, spot.x, spot.z, -0.17 * side)
		_wheel(staff)
		staff.scale = Vector3.ONE * 1.12
		_wheels.back().rotation.z = side * 0.27
		_signal_wheels[mark] = _wheels.back()
		var sign := _part(staff, MARKS[mark])
		sign.position = Vector3(0, 0.5, 0.045)
		sign.scale = Vector3.ONE * 1.35
		_signs.append(sign)
	_flag = Node3D.new()
	add_child(_flag)
	var offset := _front * WindSignal.FLAG
	_flag.position = map.on_ground(map.botanical + Vector2(offset.x, offset.z))
	_flag.basis = _front
	hoist(_flag)
	Session.garden_changed.connect(_change)
	Session.garden_replaced.connect(refresh)
	refresh()


func _part(parent: Node3D, scene: PackedScene) -> MeshInstance3D:
	return Paint.part(parent, GardenKit.mesh(scene), Color.WHITE)


func _place(who: String, scene: PackedScene, x: float, z: float, yaw: float) -> MeshInstance3D:
	var offset := _front * Vector3(x, 0, z)
	var mesh := _part(_gifts[who], scene)
	mesh.position = _map.on_ground(_map.botanical + Vector2(offset.x, offset.z))
	mesh.basis = _front.rotated(Vector3.UP, yaw)
	return mesh


func _solid(parent: Node3D, size: Vector3, x := 0.0) -> void:
	var body := StaticBody3D.new()
	parent.add_child(body)
	Props.add_box(body, size, Vector3(x, size.y * 0.5, 0))


func _wheel(staff: Node3D) -> void:
	var blades := _part(staff, SAILS)
	blades.position = Vector3(0, 0.96, 0.09)
	_wheels.append(blades)


## Puts up the flag of the garden, or takes it down when there is none.
static func hoist(pole: Node3D) -> void:
	for old in pole.get_children():
		old.free()
	var pattern: String = Session.garden.market.folk.flag
	if pattern == "":
		return
	Paint.part(pole, GardenKit.mesh(SIGNAL_FLAG), Color.WHITE)
	for i in pattern.length():
		Paint.part(pole, GardenKit.mesh(MARKS[pattern[i]]), Color.WHITE).position = BANDS[i]


## Somebody here gave a wheel a turn.
func turn(mark: String) -> void:
	_spin[mark] = 1.0
	Sounds.play_at("cue_discover", _signal_wheels[mark].global_position, -9.0, "Effects", 1.5 if mark == WindSignal.SUN else 1.12)


func refresh() -> void:
	hoist(_flag)
	for sign in _signs:
		sign.visible = Session.garden.market.folk.signal_asked
	var chapters := Session.garden.market.stories
	for who in _gifts:
		var stage: int = chapters.get(who, STORIES.INTRO)
		_keepsakes[who].visible = stage == STORIES.SEARCH
		var gift := _gifts[who]
		gift.visible = stage == STORIES.RESTORED
		for body: StaticBody3D in gift.find_children("*", "StaticBody3D", true, false):
			body.collision_layer = 1 if gift.visible else 0
	_crown.visible = STORIES.restored(chapters) == STORIES.TALES.size()


func _change(patch: Dictionary) -> void:
	if patch.has("story") or patch.has("folk"):
		refresh()
	if patch.has("chime"):
		_swing = 1.0
		Sounds.play_at("cue_discover", _bell.global_position, -4, "Effects", 1.32 if patch.duet else 0.88)


func _process(delta: float) -> void:
	_swing = maxf(0, _swing - delta)
	_bell.rotation.z = 0.0 if Settings.less_motion else 0.52 * _swing * sin((1.0 - _swing) * 12.0)
	for mark: String in _spin:
		_spin[mark] = maxf(0.0, _spin[mark] - delta * 0.6)
		if Settings.less_motion:
			_signal_wheels[mark].scale = Vector3.ONE * (1.0 + 0.12 * _spin[mark])
		else:
			_signal_wheels[mark].rotate_z(delta * 14.0 * _spin[mark])
	if not Settings.less_motion:
		for wheel in _wheels:
			if wheel.is_visible_in_tree():
				wheel.rotate_z(delta * 1.65)
