extends Node3D
## Rebuild only when a project changes or night falls. Finished pieces stay
## in the landscape even while another neighbor has a request.
const PROPS := preload("res://src/world/outing_props.gd")
const AMBER := Color("ffbf46")
const STARLIGHT := Color("66ccff")
var _shown := {}
var _night := false
var _day := 0
var _kites: Array[Node3D] = []
var _lodgers: Array[FaunaModel] = []
var _time := 0.0


func refresh(map: MapData) -> void:
	var book := Session.garden.project
	var night := Session.clock.hour >= Market.FIREFLY_HOUR
	if _shown == book.snapshot() and _day == Session.clock.day and night == _night:
		return
	_day = Session.clock.day
	_night = night
	_shown = book.snapshot()
	_kites.clear()
	_lodgers.clear()
	for child in get_children():
		child.hide()
		child.queue_free()
	for key in book.completed:
		var p: Dictionary = book.PROJECTS[key]
		_build(_site(map, p.end), key, p, book.completed[key], true)
	if book.current != "":
		var p: Dictionary = book.PROJECTS[book.current]
		if not book.found:
			_find(_site(map, p.start), book.current)
		elif book.decided and _day > book.decided:
			_build(_site(map, p.end), book.current, p, book.choice, false)
	Paint.shelter(self)


func _site(map: MapData, point: Vector2) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.position = map.on_ground(point)
	return root


func _find(root: Node3D, key: String) -> void:
	PROPS.put(root, "find_" + key)
	for i in 3:
		PROPS.lit(root, "glint", AMBER, 0.9, Vector3((i - 1) * 0.25, 0.83 + (i % 2) * 0.19, 0.06))


func _build(root: Node3D, key: String, p: Dictionary, choice: int, finished: bool) -> void:
	match p.kind:
		"flowers":
			# The later ones are sunflowers.
			var kinds := ["lemon", "sunset"] if p.from == 36 else ["golden", "violet"]
			PROPS.put(root, "flowers_" + (kinds[choice] if finished else "sprout"))
		"house":
			PROPS.put(root, "nest_house_" + ["moss", "copper"][choice])
			if finished:
				_lodgers.append(PROPS.lodger(root, key))
		"kite":
			PROPS.put(root, "kite_peg")
			var string := Node3D.new()
			root.add_child(string)
			# Unfinished, it still leans on its peg.
			var h := 3.4 if finished else 1.12
			if finished:
				_kites.append(string)
			PROPS.put(string, "kite_line", Vector3.UP * 0.2, Vector3.ZERO, Vector3(1, h - 0.6, 1))
			PROPS.put(string, "kite_diamond" if choice else "kite_fish", Vector3.UP * h)
		"light":
			PROPS.put(root, "lamp_posts")
			var glass := "lamp_stars" if choice else "lamp_globes"
			var glow := STARLIGHT if choice else AMBER
			if not (finished and _night):
				PROPS.put(root, glass)
				return
			PROPS.lit(root, glass, glow, 0.85)
			var light := OmniLight3D.new()
			root.add_child(light)
			light.position.y = 1.24
			light.omni_range = 5.5
			light.light_color = glow
			light.light_energy = 2.8
		"chime":
			PROPS.put(root, "chime_frame")
			if finished:
				PROPS.put(root, "chime_" + ["high", "low"][choice] + ("_ice" if key == "ice" else ""))


func _process(delta: float) -> void:
	if not is_visible_in_tree() or not Session.is_active():
		return
	if _night != (Session.clock.hour >= Market.FIREFLY_HOUR):
		refresh(Place.here.map())
	for lodger in _lodgers:
		_look_out(lodger, delta)
	if Settings.less_motion:
		return
	_time += delta
	for kite in _kites:
		kite.rotation.z = sin(_time * 1.3) * 0.14
		kite.rotation.y = 0.38 * sin(_time * 0.7)


## Now and then the new neighbor draws its head back in.
func _look_out(lodger: FaunaModel, delta: float) -> void:
	var moving := 0.0 if Settings.less_motion else 1.0
	lodger.time += delta * moving
	lodger.act = &"look" if moving > 0.0 else FaunaModel.STILL
	lodger.since = fposmod(lodger.time, 5.3)
	lodger.animate(delta)
