extends RefCounted
## Splashes, dust, glows and rings. Weather is on the right-hand panel, since it fills the hall.

const Exhibit := preload("res://tools/gallery/exhibit.gd")
const Places := preload("res://tools/gallery/plants_and_places.gd")
const LAGOON := preload("res://src/world/grounds/lagoon_models.gd")
const HIVE := preload("res://src/world/hive_view.gd")
const ROD := preload("res://src/world/fishing_rod.gd")
const MOONCAP := preload("res://assets/models/structures/mooncap.glb")
const GLOWBUG := preload("res://assets/models/structures/glowbug.glb")
## One-shot effects repeat after this many seconds.
const AGAIN := 1.6


static func all() -> Array[Exhibit]:
	var made: Array[Exhibit] = []
	var soil := Palette.WET_SOIL.lightened(0.08)
	# Smoke drifts far, so it comes first, behind everything else.
	made.append(Exhibit.of("Air and light", "Chimney smoke", "Home._add_smoke", func() -> Node3D:
		var home := Home.new()
		home._add_smoke(Vector3.ZERO)
		return home).moves(_still, 1.6))
	made.append(_drifters("Fireflies", 70, 0.035, Color("f6f29a"), 7.0, 2.5))
	made.append(_drifters("Pollen", 60, 0.018, Palette.CREAM, 9.0, 0.0))
	made.append(_mooncap())
	made.append(_repeating("Bursts", "Digging", "GardenView.burst", _burst.bind(GardenView.CRUMB, soil, 16, 0.052, 2.16)))
	made.append(_repeating("Bursts", "Trowel", "GardenView.burst", _burst.bind(GardenView.CRUMB, soil, 16, 0.028, 2.16)))
	made.append(_repeating("Bursts", "Clippings", "GardenView.burst", _burst.bind(GardenView.CLIPPING, Color.WHITE, 9, 0.079, 1.48)))
	made.append(_repeating("Bursts", "Brushed flowers", "src/world/pollen.gd", func(node: Node3D) -> void: GardenView.POLLEN.puff(node, Vector3.UP * 0.3)))
	for material in RawMaterial.all():
		if material.is_from_hive:
			continue
		made.append(_repeating("Bursts", "Gathering %s" % material.title, "NodesView.CHIPS", _burst.bind(GardenView.CRUMB, NodesView.CHIPS[material.id], 11, 0.045, 2.0)))
	made.append(_watering())
	made.append(_sprinkler())
	made.append(_rod())
	made.append(_repeating("Water", "Glowing lagoon steps", "lagoon_view.gd: the night glow", _swirl, 1.2))
	made.append(_repeating("Water", "Ring from a skipped stone", "alpine_view.gd: _spread", _ring, 1.2))
	made.append(_hive("Beehive with its bees", "The bees fly from 7 AM to 6 PM in fair weather, near the camera.", {"honey": "clover"}))
	for id: String in Market.HONEY:
		made.append(_hive("Pouring %s" % Market.HONEY[id].name.to_lower(), "HiveView.pour", {"honey": id}, true))
	for ring in GardenView.Ring.size():
		made.append(_soil_ring(ring))
	return made


static func _still(_node: Node3D, _delta: float) -> void:
	pass


static func _repeating(group: String, title: String, note: String, play: Callable, room := 0.6) -> Exhibit:
	var now := {"left": 0.2, "again": AGAIN}
	return Exhibit.of(group, title, note, func() -> Node3D: return Node3D.new()
	).can("Play", play
	).slide("Seconds between", 0.6, 6.0, AGAIN, func(_node: Node3D, value: float) -> void: now.again = value
	).moves(func(node: Node3D, delta: float) -> void:
		now.left -= delta
		if now.left <= 0.0 and node.is_inside_tree():
			now.left = now.again
			play.call(node), room)


static func _burst(node: Node3D, scene: PackedScene, color: Color, amount: int, size: float, upward: float) -> void:
	GardenView.burst(node, Vector3.UP * 0.08, scene, color, amount, size, upward)


static func _watering() -> Exhibit:
	return _repeating("Water", "Watering can", "src/world/watering.gd", func(node: Node3D) -> void:
		if node.get_child_count() == 0:
			var gnome := GnomeModel.new()
			gnome.dress({"hat": 2, "hair": "bun", "beard": false})
			gnome.hold_tool(Garden.Tool.CAN)
			gnome.rotation.y = PI / 2.0
			node.add_child(gnome)
		var holder: GnomeModel = node.get_child(0)
		holder.swing_tool()
		holder.add_child(GardenView.SHOWER.new(holder.watering_can(), Vector3(0.0, 0.0, -1.1))), 1.3)


static func _sprinkler() -> Exhibit:
	return Exhibit.of("Water", "Sprinkler", "BuildView._make_spray", func() -> Node3D:
		var root := Places._build(PieceKind.find("sprinkler"), PieceModel.LOWEST_COVER)
		root.ready.connect(func() -> void: (root.get_child(1) as CPUParticles3D).emitting = true)
		return root
	).pick("Water", ["Off", "On"], 1, func(root: Node3D, index: int) -> void:
		(root.get_child(1) as CPUParticles3D).emitting = index == 1
	).moves(_still, 1.8)


## The rod by the pond, with every state of the float and a fish that leaps when asked.
static func _rod() -> Exhibit:
	var now := {"fish": 0}
	return Exhibit.of("Water", "Fishing rod", "src/world/fishing_rod.gd", func() -> Node3D:
		var root := Node3D.new()
		var rod := ROD.new()
		root.add_child(rod)
		var pole := ToolModel.create(Garden.Tool.ROD)
		root.add_child(pole)
		pole.position = Vector3(-1.75, 1.0, 0)
		pole.rotation = Vector3(0.35, -PI / 2.0, 0)
		root.ready.connect(func() -> void:
			rod.build(Place.find(Place.HOME).map(), func() -> ToolModel: return pole)
			rod.position = Vector3(1.55, 0.0, 0.0)
			rod.rotation.y = PI / 2.0)
		return root
	).pick("Float", ["Bubbles", "Waiting", "A bite"], 0, func(_root: Node3D, index: int) -> void:
		Session.cork = [Session.FloatState.IDLE, Session.FloatState.WAITING, Session.FloatState.BITE][index]
	).pick("Fish", Market.FISH.NAMES, 0, func(_root: Node3D, index: int) -> void: now.fish = index
	).can("Leap", func(root: Node3D) -> void: root.get_child(0)._on_catch({"fish": {"index": now.fish}})
	).moves(_still, 3.8)


static func _swirl(node: Node3D) -> void:
	var glow := Node3D.new()
	var swirl := FindMesh.new()
	LAGOON.add_swirl(swirl, 0.0)
	swirl.show_in(glow)
	var view: MeshInstance3D = glow.get_child(0)
	view.material_override = LAGOON.glow_material()
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow.position.y = 0.05
	glow.scale = Vector3(0.5, 1.0, 0.5)
	node.add_child(glow)
	var spread := glow.create_tween().set_parallel()
	spread.tween_property(glow, "scale", Vector3(1.9, 1.0, 1.9), 2.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	spread.tween_property(view, "transparency", 1.0, 2.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	spread.chain().tween_callback(glow.queue_free)


static func _ring(node: Node3D) -> void:
	var ring := Node3D.new()
	var line := FindMesh.new()
	line.surface(4, 40, func(across: float, around: float) -> Vector3:
			return Vector3(cos(TAU * around) * (1.0 + 0.09 * (across - 0.5)), 0.02 * sin(PI * across), sin(TAU * around) * (1.0 + 0.09 * (across - 0.5))),
		func(_across: float, _around: float) -> Color: return Color("b9cbd0"))
	line.show_in(ring)
	ring.position.y = 0.03
	ring.scale = Vector3(0.08, 1.0, 0.08)
	node.add_child(ring)
	var spread := ring.create_tween()
	spread.tween_property(ring, "scale", Vector3(1.0, 0.2, 1.0), 1.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	spread.tween_callback(ring.queue_free)


static func _drifters(title: String, amount: int, size: float, color: Color, lifetime: float, glow: float) -> Exhibit:
	return Exhibit.of("Air and light", title, "Scenery._make_drifters, gathered into a smaller space", func() -> Node3D:
		var root := Node3D.new()
		var scenery := Scenery.new()
		var motes := scenery._make_drifters(amount, size, color, lifetime, glow)
		scenery.remove_child(motes)
		scenery.free()
		motes.emission_box_extents = Vector3(1.6, 0.8, 1.2)
		motes.position.y = 1.0
		root.add_child(motes)
		return root).moves(_still, 1.8)


static func _mooncap() -> Exhibit:
	return Exhibit.of("Air and light", "Mooncaps", "Scenery._add_mooncaps: they glow after dark, and glowbugs dance from 8 PM", func() -> Node3D:
		var root := Node3D.new()
		var caps := Paint.part(root, GardenKit.mesh(MOONCAP), Color.WHITE)
		caps.material_override = Paint.toon(Color.WHITE, Color("45edce")).duplicate()
		var lamp := OmniLight3D.new()
		lamp.position.y = 0.94
		lamp.light_color = Color("caefd7")
		lamp.omni_range = 3.4
		root.add_child(lamp)
		for i in 3:
			var bug := Paint.part(root, GardenKit.mesh(GLOWBUG), Color.WHITE)
			var tail := Paint.part(bug, Paint.ball(0.064), Color.WHITE)
			tail.scale.z = 1.4
			tail.material_override = Paint.toon(Color("ffe368"), Color("ffbf31")).duplicate()
		return root
	).moves(func(root: Node3D, _delta: float) -> void:
		var night := SkyRig.darkness(Session.clock.hour)
		var time := Time.get_ticks_msec() / 1000.0
		((root.get_child(0) as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("glow_strength", night * 0.29)
		(root.get_child(1) as OmniLight3D).light_energy = night * 1.1
		for i in 3:
			var bug: Node3D = root.get_child(2 + i)
			var angle := time * 0.77 + i * TAU / 3.0
			bug.visible = Session.clock.hour >= Market.FIREFLY_HOUR
			bug.position = Vector3(0.59 * cos(angle), 1.24 + 0.21 * sin(angle * 3.0 + i), 0.47 * sin(angle))
			bug.rotation.y = PI - angle
			((bug.get_child(0) as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("glow_strength", 1.55 + 0.65 * sin(time * 2.8 + i * 2)), 0.9)


static func _hive(title: String, note: String, look: Dictionary, pours := false) -> Exhibit:
	var now := {"full": 0.0}
	var made := Exhibit.of("Honey", title, note, func() -> Node3D:
		var root := Node3D.new()
		root.add_child(PieceModel.create(PieceKind.find("beehive"), PieceKind.find("beehive").size))
		var hive := HIVE.new()
		root.add_child(hive)
		hive.dress(1, look)
		return root)
	if not pours:
		return made
	return made.moves(func(root: Node3D, delta: float) -> void:
		now.full = fposmod(now.full + delta * 0.35, 1.3)
		root.get_child(1).pour(1, minf(now.full, 1.0)))


static func _soil_ring(ring: int) -> Exhibit:
	var name: String = ["Where the tool works", "Room to spare", "Too close", "Room a neighbor likes"][ring]
	return Exhibit.of("Rings on the soil", name, "GardenView.Ring.%s" % GardenView.Ring.keys()[ring], func() -> Node3D:
		var root := Node3D.new()
		var tile := PlaneMesh.new()
		tile.size = Vector2.ONE * 1.5
		var view := MeshInstance3D.new()
		view.mesh = tile
		var chalk := ShaderMaterial.new()
		chalk.shader = GardenView.RING_SHADER
		view.material_override = chalk
		view.position.y = 0.05
		view.set_instance_shader_parameter("radius", 0.6)
		view.set_instance_shader_parameter("side", 1.5)
		view.set_instance_shader_parameter("tint", GardenView.RING_TINTS[ring])
		view.set_instance_shader_parameter("dashed", 1.0 if ring in [GardenView.Ring.ROOM, GardenView.Ring.NEIGHBOR] else 0.0)
		root.add_child(view)
		return root)
