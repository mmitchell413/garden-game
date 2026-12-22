class_name Robin
extends Node3D
## A robin that keeps gardeners company through the cold months. It hops between perches and
## moves along when someone comes close. Where it sits depends on the date and time, so
## friends see it in the same place.

const FIRST_DAY := 72
const LAST_DAY := 12
const SHY_DISTANCE := 2.6
const FLIGHT_SECONDS := 1.1
const VISITS_PER_HOUR := 1.5
## Tops of the garden bed's corner posts and of a few fence pickets.
const PERCHES: Array[Vector3] = [
	Vector3(-6.5, 1.0, -11.6), Vector3(7.0, 1.0, -11.6), Vector3(15.6, 1.0, -5.0), Vector3(-15.6, 1.0, -4.0),
	Vector3(-4.0, 1.0, -11.6), Vector3(4.6, 1.0, -11.6), Vector3(9.0, 1.0, -11.6), Vector3(-9.0, 1.0, -11.6),
]

var _body := Node3D.new()
var _head := Node3D.new()
var _wings: Array[Node3D] = []
var _perch := -1
var _from := Vector3.ZERO
var _flight := 1.0
var _time := 0.0


func _ready() -> void:
	const BACK := Color("8a6d55")
	const BREAST := Color("cf6a3c")
	add_child(_body)
	Paint.part(_body, Paint.ball(0.2), BACK, Vector3(0.0, 0.27, 0.03), Vector3(-25.0, 0.0, 0.0), Vector3(0.9, 0.9, 1.2))
	Paint.part(_body, Paint.ball(0.165), BREAST, Vector3(0.0, 0.29, -0.075), Vector3.ZERO, Vector3(0.92, 1.05, 0.9))
	Paint.part(_body, Paint.ball(0.12), Palette.CREAM, Vector3(0.0, 0.17, 0.0))
	Paint.part(_body, Paint.rounded(Vector3(0.1, 0.03, 0.26), 0.4), BACK.darkened(0.15), Vector3(0.0, 0.26, 0.32), Vector3(18.0, 0.0, 0.0))
	_head.position = Vector3(0.0, 0.47, -0.08)
	_body.add_child(_head)
	Paint.part(_head, Paint.ball(0.13), BACK)
	Paint.part(_head, Paint.ball(0.108), BREAST, Vector3(0.0, -0.025, -0.04))
	Paint.part(_head, Paint.tube(0.022, 0.002, 0.08, 6), Palette.BARK_INK, Vector3(0.0, 0.0, -0.17), Vector3(-90.0, 0.0, 0.0))
	for side: float in [-1.0, 1.0]:
		Paint.part(_head, Paint.ball(0.02), Palette.BARK_INK, Vector3(0.075 * side, 0.035, -0.105))
		Paint.part(_body, Paint.tube(0.012, 0.012, 0.12, 5), Palette.BARK_INK, Vector3(0.06 * side, 0.05, 0.0))
		var wing := Node3D.new()
		wing.position = Vector3(0.16 * side, 0.33, 0.03)
		_body.add_child(wing)
		Paint.part(wing, Paint.ball(0.13), BACK.darkened(0.12), Vector3(0.02 * side, -0.05, 0.05), Vector3(-20.0, 0.0, 0.0), Vector3(0.35, 0.75, 1.35))
		_wings.append(wing)
	Paint.shelter(self)


static func is_about(day: int, hour: float, today: DayWeather) -> bool:
	var day_of_year := (day - 1) % GardenCalendar.DAYS_PER_YEAR + 1
	var is_cold_season := day_of_year >= FIRST_DAY or day_of_year <= LAST_DAY
	return is_cold_season and today.climate.has_frost() and hour > 6.5 and hour < 19.5 and today.kind != DayWeather.Kind.STORM


func visit(day: int, hour: float, today: DayWeather, gnomes: Array[Vector3], delta: float) -> void:
	visible = is_about(day, hour, today)
	if not visible:
		_perch = -1
		return
	_time += delta
	var wanted := absi(hash(Vector2i(day, floori(hour * VISITS_PER_HOUR)))) % PERCHES.size()
	for i in PERCHES.size():
		if not _is_crowded(PERCHES[wanted], gnomes):
			break
		wanted = (wanted + 1) % PERCHES.size()
	if _perch < 0:
		position = PERCHES[wanted]
		_perch = wanted
		_flight = 1.0
	elif wanted != _perch and _flight >= 1.0:
		_from = position
		_perch = wanted
		_flight = 0.0
	_move(delta)


func _is_crowded(perch: Vector3, gnomes: Array[Vector3]) -> bool:
	return gnomes.any(func(at: Vector3) -> bool: return at.distance_to(perch) < SHY_DISTANCE)


func _move(delta: float) -> void:
	var is_flying := _flight < 1.0
	if is_flying:
		_flight = minf(_flight + delta / FLIGHT_SECONDS, 1.0)
		var share := smoothstep(0.0, 1.0, _flight)
		position = _from.lerp(PERCHES[_perch], share) + Vector3.UP * sin(PI * share) * 1.6
		var toward := PERCHES[_perch] - _from
		rotation.y = atan2(-toward.x, -toward.z)
	for i in _wings.size():
		var side := -1.0 if i == 0 else 1.0
		_wings[i].rotation.z = side * (0.9 + sin(_time * 38.0) * 0.8) if is_flying else 0.0
	# A small hop now and then, and quick looks to each side.
	var beat := fmod(_time, 5.0)
	_body.position.y = absf(sin(beat * TAU * 1.6)) * 0.06 if beat < 0.62 and not is_flying else 0.0
	_head.rotation.y = 0.0 if is_flying else roundf(sin(_time * 0.9) * 1.4) * 0.6
