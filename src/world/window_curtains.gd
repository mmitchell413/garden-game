class_name WindowCurtains
extends Node3D
## The curtains of one window of the cottage: a rod with two halves and a ruffle. They are drawn as
## it gets dark and open again in the morning. The cloth hangs in folds in shaders/curtain.gdshader.

const CLOTH := preload("res://shaders/curtain.gdshader")
const ROD := Color("7a4f36")
const KNOB := Color("b78253")
const RUFFLE := 0.2
const FOLDS := 72
const ROWS := 14
## How dark it is when they begin to close, and when they are shut.
const DUSK := 0.35
const DARK := 0.8
## How far down new curtains come while they are only being tried.
const TRIED := 0.66
const TRY_SECONDS := 0.35
const HANG_SECONDS := 0.9

## What hangs here, and what is only held up to see.
var hung := ""
var tried := ""
var _halves := ShaderMaterial.new()
var _ruffle := ShaderMaterial.new()
var _moving: Tween
var _shown := ""

static var _sheet: ArrayMesh


## "half" is from the middle to the end of the rod, "inner" from the middle to an open curtain.
func setup(half: float, inner: float, drop: float) -> void:
	var rod := Paint.part(self, Paint.tube(0.02, 0.02, half * 2.0 + 0.1, 12), ROD, Vector3.ZERO, Vector3(0, 0, 90))
	rod.name = "Rod"
	for side: int in [-1, 1]:
		Paint.part(self, Paint.ball(0.042), KNOB, Vector3(side * (half + 0.075), 0, 0))
		Paint.part(self, Paint.tube(0.026, 0.026, 0.03, 12), KNOB, Vector3(side * (half + 0.03), 0, 0), Vector3(0, 0, 90))
		# Holds the rod to the wall.
		Paint.part(self, Paint.box(Vector3(0.035, 0.05, position.z)), ROD, Vector3(side * (half - 0.03), 0.0, -position.z / 2.0))
	for paint: ShaderMaterial in [_halves, _ruffle]:
		paint.shader = CLOTH
		paint.set_shader_parameter("half_wide", half)
		paint.set_shader_parameter("inner", inner)
		paint.set_shader_parameter("wall_gap", position.z * 0.6)
	_halves.set_shader_parameter("drop", drop)
	_ruffle.set_shader_parameter("drop", RUFFLE)
	_ruffle.set_shader_parameter("ruffle", true)
	for side: int in [-1, 1]:
		_add(_halves, side)
	_add(_ruffle, 1).position.y = 0.035
	visible = false


func _add(paint: ShaderMaterial, side: int) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = _cloth()
	part.material_override = paint
	part.set_instance_shader_parameter("side", float(side))
	# The shader puts the cloth in place, so the mesh alone does not say how large it is.
	part.custom_aabb = AABB(Vector3(-1.2, -1.8, -0.5), Vector3(2.4, 2.0, 0.8))
	add_child(part)
	return part


static func _cloth() -> ArrayMesh:
	if _sheet:
		return _sheet
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in ROWS + 1:
		for x in FOLDS + 1:
			tool.set_uv(Vector2(float(x) / FOLDS, float(y) / ROWS))
			tool.set_normal(Vector3.BACK)
			tool.add_vertex(Vector3(float(x) / FOLDS, -float(y) / ROWS, 0.0))
	for y in ROWS:
		for x in FOLDS:
			var at := y * (FOLDS + 1) + x
			for corner: int in [at, at + 1, at + FOLDS + 1, at + 1, at + FOLDS + 2, at + FOLDS + 1]:
				tool.add_index(corner)
	_sheet = tool.commit()
	return _sheet


## Closed for the night, as a share of how dark it is outside.
func set_night(night: float, gloom: float) -> void:
	_halves.set_shader_parameter("closed", smoothstep(DUSK, DARK, night))
	for paint: ShaderMaterial in [_halves, _ruffle]:
		paint.set_shader_parameter("night", gloom)


## Shows at once what belongs here.
func show_now(cloth: String) -> void:
	hung = cloth
	tried = ""
	_stop()
	_wear(cloth)
	_let_down(1.0)


## Holds other curtains up to this window, or takes them away again with "".
func try_on(cloth: String) -> void:
	var wanted := cloth if cloth != hung else ""
	if wanted == tried:
		return
	tried = wanted
	if wanted == "":
		show_now(hung)
		return
	_stop()
	_wear(wanted)
	_fall(0.12, TRIED, TRY_SECONDS)


## Hangs new curtains for everyone, or takes the old ones down.
func hang(cloth: String) -> void:
	if cloth == hung:
		return
	var from := TRIED if tried == cloth and cloth != "" else 0.12
	hung = cloth
	tried = ""
	_stop()
	if cloth == "":
		_fall(1.0, 0.12, HANG_SECONDS * 0.5)
		_moving.tween_callback(show_now.bind(""))
		return
	_wear(cloth)
	_fall(from, 1.0, HANG_SECONDS)
	_moving.parallel().tween_property(_halves, "shader_parameter/flutter", 0.0, HANG_SECONDS * 2.0).from(1.0)


func _stop() -> void:
	if _moving:
		_moving.kill()
	_halves.set_shader_parameter("flutter", 0.0)


func _wear(cloth: String) -> void:
	visible = cloth != ""
	if cloth == "" or cloth == _shown:
		return
	_shown = cloth
	for paint: ShaderMaterial in [_halves, _ruffle]:
		paint.set_shader_parameter("cloth", Wallpaper.find(cloth).sheet())


func _let_down(share: float) -> void:
	_halves.set_shader_parameter("let_down", share)


func _fall(from: float, to: float, seconds: float) -> void:
	_moving = create_tween()
	_moving.tween_method(_let_down, from, to, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
