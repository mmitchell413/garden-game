class_name Skittles
extends RefCounted
## One lane. Index each of the six pins by its bit. Five grooves lead to the pins.
## Everyone animates the same roll locally. Only the host can start the next one.

const ROWS := [0, 1, 1, 2, 2, 2]
const GROOVES := [0, -1, 1, -2, 0, 2]
const ALL := 63
const RESET := -3
const NONE := 3
const STEP := 0.196
const CENTER := -0.05
const OUT := 1.1
const RETURN := 2.55
const START := 1.32
const END := -1.39

var before := ALL
var pins := ALL
var aim := NONE
var started := 0


static func pin_at(i: int) -> Vector3:
	return Vector3(CENTER + STEP * GROOVES[i], 0.22, -0.41 - ROWS[i] * 0.34)


## In lane coordinates. The red handle is on the left, close to the player.
static func target(at: Vector3, forward: Vector3) -> int:
	if not in_reach(at) or forward.z >= -0.01:
		return NONE
	var slope := forward.x / -forward.z
	var handle := at.x + (at.z - START) * slope
	var across := at.x + (at.z + 0.75) * slope - CENTER
	# From the left corner the handle can line up with a pin. Look down to
	# reach for the handle, or out along the board to aim past it.
	var height := at.y + Gnome.EYE_HEIGHT + (at.z - START) * forward.y / -forward.z
	if absf(handle + 0.686) < 0.17 and (absf(across) > 0.76 or height < 0.69):
		return RESET
	if absf(across) > 0.76:
		return NONE
	return clampi(roundi(across / STEP), -2, 2)


static func in_reach(at: Vector3, allowance := 0.0) -> bool:
	return absf(at.x) < 1.28 + allowance and absf(at.y) < 0.94 + allowance and at.z > 1.46 - allowance and at.z < 3.24 + allowance


func begin(standing: int, groove: int, elapsed := 0.0) -> void:
	before = standing
	aim = groove
	started = Time.get_ticks_msec() - roundi(elapsed * 1000)
	pins = ALL if aim == RESET else before
	for i in GROOVES.size():
		if GROOVES[i] == aim:
			pins &= ~(1 << i)


func seconds() -> float:
	return (Time.get_ticks_msec() - started) * 0.001


func busy() -> bool:
	return aim != NONE and seconds() < (0.48 if aim == RESET else RETURN)


func can_play(groove: int) -> bool:
	if groove == RESET:
		return aim != RESET or not busy()
	return pins != 0 and not busy()


## Pins tilt as the ball reaches their row. The lever stands all six up together.
func fall(i: int, t: float) -> float:
	if before & (1 << i) == 0:
		return 1.0 - smoothstep(0.06, 0.42, t) if aim == RESET else 1.0
	if pins & (1 << i):
		return 0.0
	var hit := OUT * (START - pin_at(i).z - 0.13) / (START - END)
	return smoothstep(hit, hit + 0.21, t)


static func ball_at(groove: int, t: float) -> Vector3:
	var x := CENTER + STEP * groove
	if t < OUT:
		return Vector3(x, 0.333, lerpf(START, END, t / OUT))
	if t < 1.48:
		return Vector3(lerpf(x, 0.75, smoothstep(OUT, 1.48, t)), 0.333, END)
	if t < 2.24:
		return Vector3(0.75, 0.333, lerpf(END, START, (t - 1.48) / 0.76))
	return Vector3(lerpf(0.75, CENTER, smoothstep(2.24, RETURN, t)), 0.333, START)
