extends SceneTree
## Photographs the materials, the gathering tools and everything that can be crafted.
##
##     godot --path . --script tools/icons/bake_icons.gd [-- NAME ...]
##
## Needs a screen, or Xvfb. Keep reference renders separate from the painted UI icons.

const OUT := "res://.godot/item_renders/"
const SIZE := 192


func _initialize() -> void:
	_bake.call_deferred()


func _bake() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var view := SubViewport.new()
	# Drawn larger and made smaller, for soft edges.
	view.size = Vector2i.ONE * SIZE * 3
	view.transparent_bg = true
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var surroundings := WorldEnvironment.new()
	surroundings.environment = Environment.new()
	surroundings.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	surroundings.environment.ambient_light_color = Color("fff1dc")
	surroundings.environment.ambient_light_energy = 0.75
	view.add_child(surroundings)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 32, 0)
	sun.light_color = Color("fff0d0")
	sun.light_energy = 0.9
	view.add_child(sun)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	view.add_child(camera)
	var wanted := OS.get_cmdline_user_args()
	for id in _items():
		if not wanted.is_empty() and not id in wanted:
			continue
		var model := _make(id)
		view.add_child(model)
		var box := _bounds(model)
		var piece: Object = load("res://src/garden/piece_kind.gd").call("find", id)
		var is_flat: bool = piece != null and piece.paving > 0
		var toward := (Vector3(0.0, 1.05, 1.0) if is_flat else Vector3(0.45, 0.42, 1.0)).normalized()
		camera.look_at_from_position(box.get_center() + toward * 8.0, box.get_center())
		# Fit all eight corners.
		var reach := 0.0
		for i in 8:
			var corner := camera.global_transform.affine_inverse() * box.get_endpoint(i)
			reach = maxf(reach, maxf(absf(corner.x), absf(corner.y)))
		camera.size = reach * 1.9
		for i in 4:
			await process_frame
		var image := view.get_texture().get_image()
		# Wide, flat things can reach the edge.
		var used := image.get_used_rect()
		if used.position.x <= 0 or used.position.y <= 0 or used.end.x >= image.get_width() or used.end.y >= image.get_height():
			camera.size = reach * 2.12
			for i in 4:
				await process_frame
			image = view.get_texture().get_image()
		image.fix_alpha_edges()
		image.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
		image.save_png(OUT + id + ".png")
		model.free()
	quit()


func _items() -> Array[String]:
	var found: Array[String] = ["hatchet", "pick", "bare_wood"]
	for id: String in load("res://data/materials.json").data:
		found.append(id)
	var pieces: Dictionary = load("res://data/pieces.json").data
	for id: String in pieces:
		if pieces[id].has("craft") or ResourceLoader.exists("res://assets/ui/items/%s.png" % id) or id in OS.get_cmdline_user_args():
			found.append(id)
	found.append_array(load("res://data/paints.json").data.keys())
	return found


func _make(id: String) -> Node3D:
	# Loaded late, because these scripts need the autoloads to be ready.
	var kinds: GDScript = load("res://src/garden/piece_kind.gd")
	var models: GDScript = load("res://src/world/piece_model.gd")
	if id in ["hatchet", "pick"]:
		var tool := Node3D.new()
		var held: Node3D = load("res://src/player/tool_model.gd").call("create", 6 if id == "hatchet" else 7)
		# The handle runs along Z, so stand it up at a slant with the head on top.
		held.basis = Basis(Vector3.BACK, -0.7) * Basis(Vector3.UP, PI / 2) * Basis(Vector3.RIGHT, PI / 2)
		tool.add_child(held)
		return tool
	if id == "bare_wood":
		# Pickets without any paint, for the finish that things come with.
		var panel := Node3D.new()
		var pickets := MeshInstance3D.new()
		pickets.mesh = load("res://src/world/garden_kit.gd").call("mesh", load("res://assets/models/structures/picket_half.glb"))
		pickets.material_override = models.painted_finish()
		panel.add_child(pickets)
		return panel
	var kind: Object = kinds.call("find", id)
	if kind and kind.is_paint():
		var pot := Node3D.new()
		var jar := MeshInstance3D.new()
		jar.mesh = load("res://src/world/garden_kit.gd").call("mesh", load("res://assets/models/structures/paint_pot.glb"))
		jar.material_override = models.painted_finish()
		jar.set_instance_shader_parameter("coat", kind.coat)
		pot.add_child(jar)
		return pot
	if kind:
		var model: Node3D = models.call("create", kind, kind.get("size"))
		var painter: GDScript = load("res://src/world/paint.gd")
		var beneath: Dictionary = load("res://tools/gallery/plants_and_places.gd").UNDER_PATHS
		if beneath.has(id):
			# The game paints the ground under these.
			painter.call("part", model, painter.call("box", Vector3(1.56, 0.016, 1.56)), beneath[id])
		elif kind.group == "beds":
			painter.call("part", model, painter.call("box", Vector3(1.42, 0.02, 1.42)), Color("6a4630"), Vector3.UP * (kind.height - 0.03))
		if models.PANES.has(id):
			models.call("add_glass", model, {"kind": id})
		if id in ["bamboo_torch", "candle_stump", "twin_sconce", "candle_wheel"]:
			models.call("add_flames", model, id, load("res://src/world/paint.gd").call("toon", Color("f77f2a"), Color("ff9a2e"), 0.4))
		var moving: GDScript = load("res://src/world/moving_decor.gd")
		if moving.moves(kind):
			var parts: Node3D = moving.call("create", kind)
			model.add_child(parts)
			parts.call("setup", 0, {"kind": id, "stand": Vector3.ZERO, "turn": 0.0})
		return model
	return load("res://src/world/nodes_view.gd").call("make_material", id)


func _bounds(model: Node3D) -> AABB:
	var box := AABB()
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var own: AABB = part.global_transform * part.get_aabb()
		box = own if box.size == Vector3.ZERO else box.merge(own)
	return box
