class_name FiresideView
extends Node3D
## What WinterEvening has going on in the cottage: the kettle over the fire, the mugs on the hearth and the
## pots on the windowsill. Its origin is the middle of the room.

const MODELS := "res://assets/models/structures/%s.glb"
## Mugs stand on the slabs in front of the fire, yours first and the guest's last.
const MUGS: Array[Vector3] = [Vector3(0.5, 0.1, 0.4), Vector3(0.62, 0.1, 0.33), Vector3(-0.62, 0.1, 0.36), Vector3(-0.52, 0.1, 0.43)]
const GUEST_MUG := Vector3(0.4, 0.1, 0.44)
const SPOUT := Vector3(0.24, 0.42, 0.36)
const COLD := 2.5
const SOUND_WINDOW := 0.25

var _hearth := Node3D.new()
var _kettle: MeshInstance3D
var _mugs: Array[MeshInstance3D] = []
var _steam: CPUParticles3D
var _sill := Node3D.new()
var _shown: Array[String] = ["", "", ""]
var _pots: Array[MeshInstance3D] = [null, null, null]
var _has_whistled := true
## The pot that stands on the ledge the rest of the year.
var spare: Array[Node3D] = []


func _ready() -> void:
	add_child(_hearth)
	add_child(_sill)
	_kettle = _part("fire_kettle", _hearth, Vector3.ZERO)
	for i in MUGS.size() + 1:
		var mug := _part("tea_mug", _hearth, GUEST_MUG if i == MUGS.size() else MUGS[i])
		mug.rotation.y = i * 2.1 + 0.4
		_mugs.append(mug)
	_steam = _make_steam()
	_hearth.add_child(_steam)
	Session.garden_replaced.connect(refresh)
	Session.garden_changed.connect(func(patch: Dictionary) -> void:
		if patch.has("folk") or patch.has("layout"):
			refresh()
		if patch.has("fireside"):
			_sound_fire(patch.fireside)
		if patch.has("sill"):
			_sound_sill(patch))
	refresh()


func _part(model: String, parent: Node3D, at: Vector3) -> MeshInstance3D:
	var part := Paint.part(parent, GardenKit.mesh(load(MODELS % model)), Color.WHITE, at)
	part.material_override = PieceModel.painted_finish()
	return part


func _make_steam() -> CPUParticles3D:
	var steam := CPUParticles3D.new()
	steam.position = SPOUT
	steam.amount = 12
	steam.lifetime = 1.8
	steam.direction = Vector3(0.35, 1.0, 0.1)
	steam.spread = 12.0
	steam.initial_velocity_min = 0.14
	steam.initial_velocity_max = 0.24
	steam.gravity = Vector3(0, 0.05, 0)
	steam.scale_amount_min = 0.5
	steam.scale_amount_max = 1.0
	var growth := Curve.new()
	growth.add_point(Vector2(0, 0.35))
	growth.add_point(Vector2(1, 1.0))
	steam.scale_amount_curve = growth
	var puff := SphereMesh.new()
	puff.radius = 0.045
	puff.height = 0.09
	puff.radial_segments = 10
	puff.rings = 5
	steam.mesh = puff
	var cloud := StandardMaterial3D.new()
	cloud.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cloud.vertex_color_use_as_albedo = true
	cloud.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	steam.material_override = cloud
	steam.color_ramp = Gradient.new()
	steam.color_ramp.set_color(0, Color(1.0, 0.97, 0.9, 0.34))
	steam.color_ramp.set_color(1, Color(1.0, 0.97, 0.9, 0.0))
	steam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	steam.emitting = false
	return steam


func _process(_delta: float) -> void:
	if not Session.garden or not _hearth.visible:
		return
	var fire := Session.garden.market.folk.fire
	var hung := Session.clock.hour - float(fire["kettle"])
	var is_hot := hung >= WinterEvening.BOILS and hung < COLD
	# The first wisps come before the whistle.
	_steam.emitting = hung > WinterEvening.BOILS * 0.45 and hung < COLD and not Settings.less_motion
	_steam.speed_scale = 1.0 if is_hot else 0.6
	_mugs[-1].visible = not fire["cups"].is_empty() and WinterEvening.guest(Session.garden.market.folk, Place.here.id, Session.clock.day, Session.clock.hour) != ""
	if not _has_whistled and is_hot:
		_has_whistled = true
		if hung < WinterEvening.BOILS + SOUND_WINDOW:
			Sounds.play_at("kettle", _hearth.global_transform * SPOUT)


func refresh() -> void:
	if not Session.garden or not is_inside_tree():
		return
	var garden := Session.garden
	var folk := garden.market.folk
	var day := Session.clock.day
	_hearth.visible = WinterEvening.is_lit(folk, Place.here.id, day) and folk.fire["kettle"] >= 0.0 and garden.layout.pieces.has(folk.fire["id"])
	if _hearth.visible:
		_hearth.global_transform = BuildView.pose_of(garden.layout.pieces[folk.fire["id"]])
		for i in MUGS.size():
			_mugs[i].visible = i < folk.fire["cups"].size()
		if Session.clock.hour < folk.fire["kettle"] + WinterEvening.BOILS:
			_has_whistled = false
	var is_out := WinterEvening.sill_is_out(folk, day)
	for one in spare:
		one.visible = not is_out
	for i in _pots.size():
		var model := WinterEvening.model_of(folk.sill[i]) if not folk.sill[i].is_empty() else ""
		if model == _shown[i]:
			continue
		_shown[i] = model
		if _pots[i]:
			_pots[i].queue_free()
			_pots[i] = null
		if model != "":
			_pots[i] = _part(model, _sill, WinterEvening.SILL + Vector3(0, 0, WinterEvening.POTS[i]))
			_pots[i].rotation.y = -PI / 2.0
			_pots[i].scale = Vector3.ONE * 1.15


func _sound_fire(what: String) -> void:
	var at := _hearth.global_position + Vector3.UP * 0.4 if _hearth.visible else MapData.ROOM + Vector3.UP
	match what:
		"light": Sounds.play_at("crack", at)
		"kettle": Sounds.play_at("clink", at)
		"pour": Sounds.play_at("water", at, -3.0, "Effects", 1.3)


func _sound_sill(patch: Dictionary) -> void:
	var at := global_position + WinterEvening.SILL + Vector3(0, 0, WinterEvening.POTS[patch.pot])
	Sounds.play_at({"sow": "plant", "water": "water", "pick": "snip", "clear": "compost"}[patch.sill], at)
	var pot := _pots[patch.pot]
	if pot and patch.sill in ["sow", "water"] and not Settings.less_motion:
		var full := pot.scale
		var bounce := create_tween()
		bounce.tween_property(pot, "scale", full * Vector3(1.08, 0.9, 1.08), 0.09)
		bounce.tween_property(pot, "scale", full, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
