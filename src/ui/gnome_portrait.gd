class_name GnomePortrait
extends TextureRect
## A gnome on its own in good light. Drag to turn it.
##
## It is drawn with as many pixels as it covers on screen. The menu is laid out for
## 1600 by 900 and stretched to the window, which would blur a picture drawn at that size.

## A close view runs past the picture, so it fades out at the edges.
const EDGES := preload("res://shaders/portrait_edges.gdshader")
const DRAG_TURN := 0.012

## What to look at: how high the middle of the picture is, and how wide the view.
enum Part { ALL, HEAD, BODY, LEGS, FACE }
const VIEWS := {Part.ALL: Vector2(0.76, 32.0), Part.HEAD: Vector2(1.03, 25.5), Part.BODY: Vector2(0.74, 27.0), Part.LEGS: Vector2(0.27, 13.5), Part.FACE: Vector2(0.93, 16.5)}
## How wide the picture has to be for its height. A narrower one steps back to show as much.
const SHAPE := 0.64

var model := GnomeModel.new()
var part := Part.ALL
## How far the head tips, for somebody who is talking.
var nod := 0.0
var _camera := Camera3D.new()
var _view := VIEWS[Part.ALL]
var _viewport := SubViewport.new()


func _init() -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	material = ShaderMaterial.new()
	material.shader = EDGES
	var viewport := _viewport
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_4X
	add_child(viewport)
	texture = viewport.get_texture()
	viewport.add_child(_camera)
	_aim()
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
		# The window can change size at any time, and this control with it.
		var viewport := get_viewport()
		var scale_factor := viewport.get_screen_transform().get_scale() if viewport is Window else Vector2.ONE
		var pixels := Vector2i((size * scale_factor).round())
		if pixels.x > 0 and pixels.y > 0 and pixels != _viewport.size:
			_viewport.size = pixels
		model.animate(delta, 0.0, nod)
		if _view != VIEWS[part]:
			var wanted: Vector2 = VIEWS[part]
			_view = wanted if Settings.less_motion or _view.distance_to(wanted) < 0.02 else _view.lerp(wanted, 1.0 - exp(-9.0 * delta))
		_aim()


func _aim() -> void:
	(material as ShaderMaterial).set_shader_parameter("fade", 0.0 if _view == VIEWS[Part.ALL] else 0.09)
	var narrow := maxf(1.0, SHAPE * size.y / maxf(size.x, 1.0)) if part not in [Part.ALL, Part.FACE] else 1.0
	_camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(_view.y) * 0.5) * narrow))
	_camera.position = Vector3(0.0, _view.x + 0.2, -3.1)
	_camera.rotation_degrees = Vector3(-4.0, 180.0, 0.0)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		model.rotation.y += event.relative.x * DRAG_TURN
		accept_event()
