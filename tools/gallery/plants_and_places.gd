extends RefCounted
## Everything that grows or is built: plants, pieces for the lawn, homes, stalls and trees.

const Exhibit := preload("res://tools/gallery/exhibit.gd")
const GROW_SECONDS := 6.0
const MARKS := {"Droop": "droop", "Lean": "lean", "Yellowing": "yellowing", "Frost damage": "frosted", "Hail damage": "bruised"}
## Under loose stones and chips the game paints the ground itself. These stand in for that paint.
const UNDER_PATHS := {"gravel": Color("8f8a83"), "brick": Color("8b5140"), "bark": Color("5f4533"),
	"flagstones": Color("8a7d5e"), "clay_tiles": Color("8b5a42"), "boardwalk": Color("6f6350"), "shell_path": Color("a58c70"), "mossy_stones": Color("5d7034"), "cobbles": Color("6d6459")}
## Beds borrow their soil from the first bed of the gallery's own garden. See sandbox.gd.
const SOIL_AREA := Rect2i(0, 1, 3, 2)

static var _glass: ShaderMaterial
static var _flame: ShaderMaterial


static func plants() -> Array[Exhibit]:
	var all: Array[Exhibit] = []
	for tier in Species.TIERS:
		for species in Species.all():
			if species.tier == tier:
				all.append(_plant("%s plants" % tier.capitalize(), species.label(), species, {}))
	for variety in Variety.all():
		all.append(_plant("Varieties", variety.title, variety.species, {"variety": variety.id}))
	for kind: String in OwnBloom.SHAPES:
		for shape: String in OwnBloom.SHAPES[kind]:
			var hidden: Array = OwnBloom.HIDDEN[kind]
			var turn: int = OwnBloom.SHAPES[kind].keys().find(shape)
			var bred := OwnBloom.write(kind, Color(hidden[turn * 2]), Color(hidden[turn * 2 + 1]), shape)
			all.append(_plant("Bred by players", "%s, %s" % [Species.find(kind).label(), shape], Species.find(kind), {"variety": bred}))
	for id: String in ["tomato", "pea", "marigold"]:
		all.append(Exhibit.of("Journal cuttings", Species.find(id).label(), "PlantShapes.cutting(%s)" % id, func() -> Node3D:
			return _leafy(PlantShapes.cutting(Species.find(id)))))
	for id: String in ["radish", "tomato", "sunflower", "blueberry"]:
		var species := Species.find(id)
		for stage: Array in [["just up", 0.0, -1.0], ["young", 0.35, -1.0], ["full size", 1.0, -1.0], ["in bud", 1.0, 0.0], ["unripe", 1.0, 0.5], ["ripe", 1.0, 1.0]]:
			all.append(_plant("From sprout to harvest", "%s, %s" % [species.label(), stage[0]], species, {"size": stage[1], "fruit": stage[2]}))
	for name: String in MARKS:
		all.append(_plant("Trouble", name, Species.find("tomato"), {MARKS[name]: 1.0}))
	all.append(_plant("Trouble", "Bare in winter", Species.find("blueberry"), {"bare": true}))
	for species in Species.all():
		all.append(_seed_label(species))
	return all


static func _plant(group: String, title: String, species: Species, start: Dictionary) -> Exhibit:
	var look := {"variety": "", "size": 1.0, "fruit": 1.0 if species.has_flowers else -1.0, "bare": false}
	look.merge({"droop": 0.0, "lean": 0.0, "yellowing": 0.0, "frosted": 0.0, "bruised": 0.0, "variant": 0, "grows": -1.0})
	look.merge(start, true)
	var show := func(body: MeshInstance3D) -> void:
		body.mesh = PlantShapes.mesh_for(species, look, look.variant)
		for mark: String in MARKS.values():
			body.set_instance_shader_parameter(mark, look[mark])
	var made := Exhibit.of(group, title, "%s  ·  %s  ·  %s, %s apart" % [species.id, species.tier, species.sun + " sun" if species.sun != "shade" else "shade", species.spacing_text()],
		func() -> Node3D:
			var body := _leafy(null)
			show.call(body)
			return body)
	made.can("Grow", func(_body: MeshInstance3D) -> void: look.grows = 0.0)
	made.slide("Size", 0.0, 1.0, look.size, func(body: MeshInstance3D, value: float) -> void:
		look.size = value
		show.call(body))
	if species.has_flowers:
		made.slide("Flower to fruit", -0.2, 1.0, look.fruit, func(body: MeshInstance3D, value: float) -> void:
			look.fruit = value if value >= 0.0 else -1.0
			show.call(body))
	for name: String in MARKS:
		made.slide(name, 0.0, 1.0, look[MARKS[name]], func(body: MeshInstance3D, value: float) -> void:
			look[MARKS[name]] = value
			show.call(body))
	made.pick("Shape", ["First", "Second", "Third"], 0, func(body: MeshInstance3D, index: int) -> void:
		look.variant = index
		show.call(body))
	if species.is_woody:
		made.pick("Leaves", ["In leaf", "Bare"], int(look.bare), func(body: MeshInstance3D, index: int) -> void:
			look.bare = index == 1
			show.call(body))
	var varieties := Variety.of(species)
	if not varieties.is_empty():
		var ids := [""] + varieties.map(func(variety: Variety) -> String: return variety.id)
		made.pick("Kind", ["Usual"] + varieties.map(func(variety: Variety) -> String: return variety.title), ids.find(look.variety), func(body: MeshInstance3D, index: int) -> void:
			look.variety = ids[index]
			show.call(body))
	return made.moves(func(body: MeshInstance3D, delta: float) -> void:
		if look.grows < 0.0:
			return
		look.grows += delta / GROW_SECONDS
		var share := minf(look.grows, 1.0)
		look.size = minf(share / 0.6, 1.0)
		if species.has_flowers:
			look.fruit = inverse_lerp(0.6, 1.0, share) if share > 0.6 else -1.0
		if share >= 1.0:
			look.grows = -1.0
		show.call(body))


static func _leafy(mesh: Mesh) -> MeshInstance3D:
	var body := MeshInstance3D.new()
	body.mesh = mesh
	# Room for the shader to lean it over.
	body.extra_cull_margin = 2.0
	return body


static func _seed_label(species: Species) -> Exhibit:
	return Exhibit.of("Seed labels", species.label(), "GardenView: seed_label.glb with the packet picture", func() -> Node3D:
		var root := Node3D.new()
		var view := GardenView.new()
		view._add_seed_mound(root, species)
		view.free()
		return root)


static func pieces() -> Array[Exhibit]:
	var all: Array[Exhibit] = []
	for group in PieceKind.GROUPS:
		for kind in PieceKind.in_group(group):
			all.append(_piece(kind))
	var joins: Array = [["Straight", [Vector2i.LEFT, Vector2i.RIGHT]], ["Corner", [Vector2i.RIGHT, Vector2i.DOWN]],
		["Three ways", [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]], ["Four ways", Array(Layout.SIDES)], ["End", [Vector2i.RIGHT]]]
	for id: String in ["hose", "picket_fence"]:
		for join: Array in joins:
			all.append(Exhibit.of("Joined pieces", "%s: %s" % [PieceKind.find(id).label(), join[0].to_lower()], "PieceModel joins", func() -> Node3D:
				var sides: Array[Vector2i] = []
				sides.assign(join[1])
				return PieceModel.create(PieceKind.find(id), Vector2i.ONE, PieceModel.LOWEST_COVER, sides)))
	return all


static func _piece(kind: PieceKind) -> Exhibit:
	var note := "%s  ·  %s\n%s" % [kind.id, kind.cost_text(), kind.note]
	var made := Exhibit.of(kind.group.capitalize(), kind.label(), note, func() -> Node3D: return _build(kind, PieceModel.LOWEST_COVER))
	if kind.layer == PieceKind.Layer.COVER:
		made.slide("Height", PieceModel.LOWEST_COVER, 9.0, PieceModel.LOWEST_COVER, func(root: Node3D, value: float) -> void:
			root.get_child(0).free()
			root.add_child(_build(kind, snappedf(value, 0.2)).get_child(0).duplicate()))
	made.can("Put it down", func(root: Node3D) -> void:
		var view := BuildView.new()
		view._settle(root.get_child(0))
		view.free()
		Sounds.play("knock"))
	if PieceModel.PANES.has(kind.id) or PieceModel.FIRES.has(kind.id):
		made.moves(func(root: Node3D, _delta: float) -> void: _light(root, PieceModel.FIRES.has(kind.id)))
	if kind.waters:
		made.pick("Water", ["Off", "On"], 0, func(root: Node3D, index: int) -> void:
			(root.get_child(1) as CPUParticles3D).emitting = index == 1)
	return made


static func _build(kind: PieceKind, top: float) -> Node3D:
	var root := Node3D.new()
	var size := kind.size
	if kind.placing in [PieceKind.Placing.AREA, PieceKind.Placing.BED]:
		size = SOIL_AREA.size
	if kind.is_bed():
		var plot := PlotView.new()
		plot.build(kind, SOIL_AREA)
		plot.position = Vector3.ZERO
		root.add_child(plot)
		return root
	if kind.paving:
		# Enough of a path to see how the squares meet.
		var path := Node3D.new()
		root.add_child(path)
		for square in Layout.squares_in(SOIL_AREA):
			var one := PieceModel.create(kind, Vector2i.ONE, top, [], square)
			one.position = Vector3(square.x - 1.0, 0.0, square.y - 0.5) * MapData.SQUARE
			path.add_child(one)
			if UNDER_PATHS.has(kind.id):
				Paint.part(path, Paint.box(Vector3(MapData.SQUARE, 0.01, MapData.SQUARE)), UNDER_PATHS[kind.id], one.position)
		return root
	root.add_child(PieceModel.create(kind, size, top))
	if kind.id in ["peapod_seesaw", "pinecone_skittles", "twig_washline", "boot_scraper", "tall_clock", "shepherd_lantern"] or kind.id in Minigame.KINDS or kind.base in SetDecor.KINDS:
		var still := MovingDecor.create(kind)
		root.get_child(0).add_child(still)
		still.setup(0, {"kind": kind.id})
	if kind.waters:
		var view := BuildView.new()
		root.add_child(view._make_spray())
		view.free()
	elif PieceModel.PANES.has(kind.id):
		PieceModel.add_glass(root, {"kind": kind.id})
		_add_light(root, BuildView.LIGHT_HEIGHTS.get(kind.id, BuildView.POST_LIGHT))
	elif PieceModel.FIRES.has(kind.id):
		PieceModel.add_flames(root, kind.id, _fire())
		_add_light(root, BuildView.LIGHT_HEIGHTS[kind.id])
	elif kind.id == "beehive":
		var hive: Node3D = preload("res://src/world/hive_view.gd").new()
		root.add_child(hive)
		hive.dress(0, {"honey": "clover"})
	return root


static func _add_light(root: Node3D, height: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.light_color = Palette.BUTTER
	lamp.omni_range = 4.8
	lamp.omni_attenuation = 1.3
	lamp.position.y = height
	root.add_child(lamp)


## Lamps and fires follow the clock, as BuildView does it. A fire here never quite goes out.
static func _light(root: Node3D, is_fire: bool) -> void:
	var night := SkyRig.darkness(Session.clock.hour)
	lamp_glass().set_shader_parameter("glow_strength", night * 1.65)
	PieceModel.light_glass(night)
	_fire().set_shader_parameter("glow_strength", 0.35 + night * 0.4)
	(root.get_child(2) as OmniLight3D).light_energy = night * 1.65
	if is_fire:
		PieceModel.flicker(root.get_child(1), Time.get_ticks_msec() / 1000.0)


static func lamp_glass() -> ShaderMaterial:
	if not _glass:
		_glass = Paint.toon(Color("ffd288"), Palette.BUTTER).duplicate()
	return _glass


static func _fire() -> ShaderMaterial:
	if not _flame:
		_flame = PieceModel.fire_finish()
	return _flame


static func places() -> Array[Exhibit]:
	var all: Array[Exhibit] = []
	for style: String in ["stone"] + Home.REGIONAL.keys():
		all.append(Exhibit.of("Homes", "%s home" % style.capitalize(), "Home.build(\"%s\")" % style, func() -> Node3D:
			var home := Home.new()
			home.build(style, lamp_glass())
			return home).moves(_glow, 0.0))
	for id: String in MarketGreen.STALLS:
		all.append(_stall(Neighbor.find(id)))
	for style: String in BoundaryKit.REGIONS:
		var kit: Dictionary = BoundaryKit.REGIONS[style]
		all.append(Exhibit.of("Gates and fences", "%s gate" % style.capitalize(), "BoundaryKit.REGIONS[\"%s\"]" % style, func() -> Node3D:
			var root := Node3D.new()
			Paint.part(root, GardenKit.mesh(kit.gate), Color.WHITE).material_override = PieceModel.painted_finish()
			return root))
		all.append(Exhibit.of("Gates and fences", "%s lantern" % style.capitalize(), kit.lantern.resource_path, func() -> Node3D:
			var root := Node3D.new()
			BoundaryKit.lantern(root, kit, lamp_glass(), Vector3.ZERO)
			return root).moves(_glow))
	for kind: Array in [["Oak", 6.0], ["Tree in blossom", 6.0], ["Fir", 8.0], ["Pine", 8.0], ["Olive", 4.5], ["Cypress", 6.0], ["Palm", 6.0], ["Mangrove", 6.0]]:
		all.append(_tree(kind[0], kind[1]))
	return all


static func _glow(_node: Node3D, _delta: float) -> void:
	lamp_glass().set_shader_parameter("glow_strength", SkyRig.darkness(Session.clock.hour) * 1.65)


static func _stall(neighbor: Neighbor) -> Exhibit:
	return Exhibit.of("Market stalls", "%s’s stall" % neighbor.title, "MarketGreen.STALLS[\"%s\"]" % neighbor.id, func() -> Node3D:
		var root := Node3D.new()
		var parts: Dictionary = MarketGreen.STALLS[neighbor.id]
		var front := Vector3(0.0, 180.0, 0.0)
		GardenKit.part(root, parts.stand, GardenKit.Finish.JOINERY, Color.WHITE, Vector3.ZERO, front)
		var canvas := GardenKit.part(root, parts.canvas, GardenKit.Finish.WOOL, Color.WHITE, Vector3.ZERO, front)
		var cloth := ShaderMaterial.new()
		cloth.shader = MarketGreen.CANVAS
		canvas.material_override = cloth
		# The counter faces the visitor, with its owner behind it.
		root.rotation.y = PI
		var owner := GnomeModel.new()
		owner.dress(neighbor.look)
		owner.position.z = 0.55
		root.add_child(owner)
		var hall := Node3D.new()
		hall.add_child(root)
		return hall)


static func _tree(kind: String, height: float) -> Exhibit:
	var now := {"seed": 23}
	return Exhibit.of("Trees", kind, "src/world/foliage.gd", func() -> Node3D:
		var root := Node3D.new()
		root.add_child(_grow_tree(kind, height, now.seed))
		return root
	).can("Another one", func(root: Node3D) -> void:
		now.seed += 1
		root.get_child(0).free()
		root.add_child(_grow_tree(kind, height, now.seed)))


static func _grow_tree(kind: String, height: float, seeded: int) -> Foliage:
	var foliage := Foliage.new()
	foliage._rng.seed = seeded
	var at := Vector3.ZERO
	match kind:
		"Oak", "Tree in blossom":
			foliage._add_tree(at, height, kind != "Oak")
		"Fir", "Pine":
			foliage._add_conifer(at, height, kind == "Pine")
		"Olive":
			foliage._add_olive(at, height)
		"Cypress":
			# Its place decides its shape, so each one stands a hair to the side.
			foliage._add_cypress(Vector3.RIGHT * (seeded - 23) * 0.004, height)
		"Palm":
			foliage._add_palm(at, height)
		"Mangrove":
			foliage._add_mangrove(at, height)
	for scene in foliage._groups:
		foliage._draw(foliage._groups[scene], GardenKit.mesh(scene), Foliage.leaves_for(scene))
	return foliage
