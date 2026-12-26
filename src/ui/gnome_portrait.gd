class_name GnomePortrait
extends SubViewportContainer
## A gnome on its own in good light. Drag to turn it.

const DRAG_TURN := 0.012

var model := GnomeModel.new()


func _init() -> void:
	stretch = true
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_4X
	add_child(viewport)
	var camera := Camera3D.new()
	camera.fov = 32.0
	camera.position = Vector3(0.0, 0.95, -3.1)
	camera.rotation_degrees = Vector3(-4.0, 180.0, 0.0)
	viewport.add_child(camera)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-35.0, 150.0, 0.0)
	light.light_color = Color("fff0d8")
	viewport.add_child(light)
	var surroundings := WorldEnvironment.new()
	surroundings.environment = Environment.new()
	surroundings.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	surroundings.environment.ambient_light_color = Color("a798b9")
	surroundings.environment.ambient_light_energy = 0.8
	viewport.add_child(surroundings)
	model.rotation.y = 0.4
	viewport.add_child(model)


func _process(delta: float) -> void:
	if is_visible_in_tree():
		model.animate(delta, 0.0, 0.0)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		model.rotation.y += event.relative.x * DRAG_TURN
		accept_event()
