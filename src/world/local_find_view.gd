extends Node3D
## Shows today's find in the gardens beyond Cottage Hollow. Nothing here is saved: what stands
## where follows from the night count. See local_finds.gd.

const MODELS := preload("res://src/world/find_model.gd")
const FINDS := Market.LOCAL
const MOTE := Color("fff2b8")
## Within this many steps the motes show, so that a find is not hard to spot.
const NOTICE := 16.0

var _shown := ""
var _motes: Array[MeshInstance3D] = []
var _time := 0.0


func _ready() -> void:
	Session.garden_replaced.connect(refresh)
	Session.garden_changed.connect(func(patch: Dictionary) -> void:
		if patch.has("local_find"):
			refresh())
	refresh()


func refresh() -> void:
	var place := Place.here
	var market := Session.garden.market
	var id := FINDS.on(place.id, Session.clock.day, market.nights) if Session.is_active() else ""
	var done := FINDS.is_found(market, place.id)
	var key := "%s %s %d %s" % [place.id, id, market.nights, done]
	if key == _shown:
		return
	_shown = key
	_motes.clear()
	for old in get_children():
		old.queue_free()
	if id == "":
		return
	var at := FINDS.spot(place, id, market.nights)
	position = place.map().on_ground(at)
	var model := MODELS.build(id)
	add_child(model)
	# Its best side faces the garden, where everyone comes from.
	model.rotation.y = atan2(-at.x, -at.y)
	model.scale = Vector3.ONE * 1.6
	if not done:
		for i in 5:
			var mote := Paint.part(self, Paint.ball(0.035), MOTE)
			mote.material_override = Paint.toon(MOTE, MOTE, 0.9)
			_motes.append(mote)
	elif not Settings.less_motion:
		model.create_tween().tween_property(model, "scale", model.scale, 0.5).from(model.scale * 1.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Paint.shelter(self)


func _process(delta: float) -> void:
	if _motes.is_empty():
		return
	var eye := get_viewport().get_camera_3d()
	var is_near := eye != null and eye.global_position.distance_to(global_position) < NOTICE
	if not Settings.less_motion:
		_time += delta
	for i in _motes.size():
		var angle := _time * 0.7 + TAU * i / _motes.size()
		_motes[i].visible = is_near
		_motes[i].position = Vector3(cos(angle) * 0.75, 1.0 + 0.28 * sin(angle * 2.0 + i), sin(angle) * 0.75)
