extends Node3D
## Rebuild only when a project changes or night falls. Finished pieces stay
## in the landscape even while another neighbor has a request.
const WOOD := Color("945035")
const GOLD := Color("ffbf46")
const LEAF := Color("489447")
const BLUE := Color("66ccff")
const RED := Color("ef5741")
var _shown := {}
var _night := false
var _day := 0
var _kites: Array[Node3D] = []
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
	for child in get_children():
		child.hide()
		child.queue_free()
	for key in book.completed:
		var p: Dictionary = book.PROJECTS[key]
		_build(_site(map, p.end), p, book.completed[key], true)
	if book.current != "":
		var p: Dictionary = book.PROJECTS[book.current]
		if not book.found:
			_find(_site(map, p.start), p.kind)
		elif book.decided and _day > book.decided:
			_build(_site(map, p.end), p, book.choice, false)
	Paint.shelter(self)


func _site(map: MapData, point: Vector2) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.position = map.on_ground(point)
	return root


func _find(root: Node3D, kind: String) -> void:
	var color: Color = {"flowers": GOLD, "kite": RED, "light": BLUE, "chime": Color("a2dda4"), "house": WOOD}[kind]
	for i in 5:
		var angle := i * TAU / 5
		Paint.part(root, Paint.ball(0.19), LEAF, Vector3(cos(angle), 0.6, sin(angle)) * 0.22, Vector3(0, -rad_to_deg(angle), 0), Vector3(1, 0.45, 0.6))
	var at := Vector3.UP * 0.38
	if kind == "flowers":
		Paint.part(root, Paint.ball(0.23), color, at)
		for i in 9:
			Paint.part(root, Paint.ball(0.046), WOOD, at + Vector3(cos(i * 2.4), 0.4, sin(i * 2.4)).normalized() * 0.21)
	else:
		Paint.part(root, Paint.tube(0.16, 0.13, 0.48), color, at)
		for side in [-1, 1]:
			Paint.part(root, Paint.tube(0.19, 0.19, 0.05), GOLD if kind != "kite" else WOOD, at + Vector3.UP * side * 0.22)
	for i in 3:
		var glint := Paint.part(root, Paint.box(Vector3(0.07, 0.07, 0.07)), GOLD, Vector3((i - 1) * 0.23, 0.83 + (i % 2) * 0.19, 0), Vector3(45, 0, 45))
		glint.material_override = Paint.toon(GOLD, GOLD, 1.6)


func _build(root: Node3D, p: Dictionary, choice: int, finished: bool) -> void:
	match p.kind:
		"flowers":
			var color := [GOLD, Color("b987ff")][choice] as Color
			var tall: bool = p.from == 36
			if tall:
				color = RED if choice else Color("ffec55")
			Paint.part(root, Paint.tube(0.52, 0.55, 0.14), WOOD, Vector3.UP * 0.09)
			for i in (5 if finished else 1):
				var offset := Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * sqrt(i) * 0.22
				var h := (1.65 if tall else 0.93) - 0.11 * i if finished else 0.36
				Paint.part(root, Paint.tube(0.032, 0.02, h), LEAF, offset + Vector3.UP * h / 2)
				var head := offset + Vector3.UP * h
				for j in (5 if choice and not tall else 9):
					var angle := j * TAU / (5 if choice and not tall else 9)
					var petal := Vector3(cos(angle), sin(angle) * 0.8, sin(angle) * 0.6)
					Paint.part(root, Paint.ball(0.09), color, head + petal * 0.14, Vector3.ZERO, Vector3.ONE * (1.23 if tall else 1.0))
				Paint.part(root, Paint.ball(0.11), WOOD if tall else GOLD, head)
		"house":
			Paint.part(root, Paint.tube(0.065, 0.05, 1.2), WOOD, Vector3.UP * 0.6)
			Paint.part(root, Paint.rounded(Vector3(0.56, 0.55, 0.54)), GOLD, Vector3.UP * 1.25)
			Paint.part(root, Paint.tube(0.51, 0.04, 0.37, 6), Color("c36337") if choice else LEAF, Vector3.UP * 1.69)
			Paint.part(root, Paint.ball(0.123), Color("432b28"), Vector3(0, 1.26, 0.23))
			if finished:
				var at := Vector3(0, 1.25, 0.36)
				Paint.part(root, Paint.ball(0.135), Color("465997"), at)
				for side in [-1, 1]:
					Paint.part(root, Paint.ball(0.023), Color.BLACK, at + Vector3(side * 0.064, 0.029, 0.115))
				Paint.part(root, Paint.tube(0.05, 0, 0.12), GOLD, at + Vector3(0, -0.01, 0.17), Vector3(90, 0, 0))
		"kite":
			var string := Node3D.new()
			root.add_child(string)
			var h := 3.4 if finished else 0.87
			if finished:
				_kites.append(string)
			Paint.part(string, Paint.tube(0.012, 0.012, h), WOOD, Vector3.UP * h / 2)
			var at := Vector3.UP * h
			if choice:
				Paint.part(string, Paint.box(Vector3(0.68, 0.68, 0.06)), BLUE, at, Vector3(0, 0, 45))
				Paint.part(string, Paint.box(Vector3(0.88, 0.035, 0.08)), GOLD, at)
			else:
				Paint.part(string, Paint.ball(0.33), RED, at, Vector3.ZERO, Vector3(1.36, 0.85, 0.36))
				Paint.part(string, Paint.tube(0.29, 0, 0.35, 4), GOLD, at - Vector3.RIGHT * 0.49, Vector3(0, 0, -90))
				Paint.part(string, Paint.ball(0.05), Color.BLACK, at + Vector3(0.23, 0.06, 0.09))
			for i in 3:
				Paint.part(string, Paint.box(Vector3(0.18, 0.08, 0.06)), RED if choice else GOLD, at - Vector3.UP * (0.5 + i * 0.15), Vector3(0, 0, i * 22 - 22))
		"light":
			var color := BLUE if choice else GOLD
			for i in 3:
				var foot := Vector3((i - 1) * 0.63, 0, 0)
				var h := 0.92 + (i % 2) * 0.4
				Paint.part(root, Paint.tube(0.045, 0.034, h), WOOD, foot + Vector3.UP * h / 2)
				var bulb := Paint.part(root, Paint.ball(0.22), color, foot + Vector3.UP * h)
				if choice:
					for j in 5:
						Paint.part(bulb, Paint.tube(0.14, 0, 0.22), color, Vector3.UP.rotated(Vector3.BACK, j * TAU / 5) * 0.22, Vector3(0, 0, j * 72))
				if finished and _night:
					bulb.material_override = Paint.toon(color, color, 2.0)
			if finished and _night:
				var light := OmniLight3D.new()
				root.add_child(light)
				light.position.y = 1.24
				light.omni_range = 5.5
				light.light_color = color
				light.light_energy = 2.8
		"chime":
			Paint.part(root, Paint.tube(0.046, 0.046, 1.6), WOOD, Vector3(-0.48, 0.8, 0))
			Paint.part(root, Paint.box(Vector3(1.18, 0.08, 0.09)), WOOD, Vector3.UP * 1.6)
			for i in (2 if choice else 3):
				var h := (0.9 if choice else 0.54) + 0.11 * i
				Paint.part(root, Paint.tube(0.069, 0.05, h), GOLD if finished else BLUE, Vector3(-0.23 + i * 0.29, 1.6 - h / 2, 0))


func _process(delta: float) -> void:
	if not is_visible_in_tree() or not Session.is_active():
		return
	if _night != (Session.clock.hour >= Market.FIREFLY_HOUR):
		refresh(Place.here.map())
	if Settings.less_motion:
		return
	_time += delta
	for kite in _kites:
		kite.rotation.z = sin(_time * 1.3) * 0.14
		kite.rotation.y = 0.38 * sin(_time * 0.7)
