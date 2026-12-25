extends Camera3D
## The gallery's camera. It circles a point: right-drag turns, the wheel moves closer, W A S D,
## R and F (or middle-drag) move the point. Runs on real time, so it still moves while things are paused.

const NEAREST := 0.08
const FARTHEST := 160.0
const GLIDE := 9.0

var focus := Vector3(8.0, 0.6, 3.0)
var distance := 9.0
var turn := 0.0
var tilt := 0.42
var _now_focus := focus
var _now_distance := distance
var _last := Time.get_ticks_usec()


func _ready() -> void:
	fov = 45.0
	near = 0.02
	far = 700.0


func look_at_thing(at: Vector3, size: float) -> void:
	focus = at
	distance = clampf(size * 2.3 + 0.25, 0.3, 60.0)


func snap() -> void:
	_now_focus = focus
	_now_distance = distance


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var seconds := minf((now - _last) / 1000000.0, 0.1)
	_last = now
	if current and not get_viewport().gui_get_focus_owner() is LineEdit and Controls.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		_walk(seconds)
	var share := 1.0 - exp(-GLIDE * seconds)
	_now_focus = _now_focus.lerp(focus, share)
	_now_distance = lerpf(_now_distance, distance, share)
	var away := Basis.from_euler(Vector3(-tilt, turn, 0.0)) * Vector3.BACK
	position = _now_focus + away * _now_distance
	rotation = Vector3(-tilt, turn, 0.0)


func _walk(seconds: float) -> void:
	if Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_META):
		return
	var step := Vector3(_key(KEY_D) - _key(KEY_A), _key(KEY_R) - _key(KEY_F), _key(KEY_S) - _key(KEY_W))
	var speed := clampf(distance * 0.9, 0.7, 30.0) * (3.0 if Input.is_key_pressed(KEY_SHIFT) else 1.0)
	focus += Basis(Vector3.UP, turn) * step * speed * seconds


static func _key(which: Key) -> float:
	return float(Input.is_physical_key_pressed(which))


## True when the event was a camera movement.
func handle(event: InputEvent) -> bool:
	if event is InputEventMouseMotion:
		var by := (event as InputEventMouseMotion).relative
		if event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			turn -= by.x * 0.006
			tilt = clampf(tilt + by.y * 0.006, -1.3, 1.55)
			return true
		if event.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
			var size := distance * 0.0012
			focus += basis * Vector3(-by.x, by.y, 0.0) * size
			return true
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance = maxf(distance * 0.88, NEAREST)
			return true
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = minf(distance / 0.88, FARTHEST)
			return true
	return false
