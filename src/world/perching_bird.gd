extends Node3D
## The robin and the birds that visit at dawn and dusk. Each is a FaunaModel, posed here from how
## far through a flight it is. The parent owns the route and stays at the bird's feet, even while
## this model banks. The models come from tools/models/fauna_songbirds.py.

const GESTURE := preload("res://src/world/songbird.gd")
## What it does between flights, one after another, and for how many seconds each.
const PASTIMES: Array[StringName] = [&"look", &"look", &"sing", &"look", &"preen"]
const PASTIME_SECONDS := 5.3
## A flight is short, so its poses follow at once.
const QUICK := 26.0
const KIND := {"group": Fauna.BIRD, "tall": 0.62, "beat": 6.4, "sweep": 46.0, "stride": 0.2, "heave": 0.5, "reaches": 118.0}
## Their long bills would go through a wing.
const LONG_BILLS: Array[String] = ["eurasian_hoopoe", "european_bee_eater"]

var animal := FaunaModel.new()
var _pace := 1.0


func build(id: String, phase: float) -> void:
	_pace = 1.0 + 0.11 * sin(phase * 3.7)
	animal.id = id
	animal.kind = KIND
	animal.mood = phase
	animal.time = phase
	animal.ease = QUICK
	add_child(animal)


## From its toes to the top of its head, as it sits.
func tall() -> float:
	return animal.head_height()


## Flight fraction runs from push-off to touchdown. Negative values let
## clock-driven visitors brace just before leaving the branch.
func pose(delta: float, flight := 1.0, bank := 0.0) -> void:
	var motion := 0.0 if Settings.less_motion else 1.0
	animal.time += delta * _pace * motion
	var open: float = GESTURE.gesture(flight, 0.0, 0.10, 0.76, 0.13)
	var coast: float = GESTURE.gesture(flight, 0.27, 0.11, 0.19, 0.12)
	var pastime := animal.time / PASTIME_SECONDS + animal.mood
	animal.act = PASTIMES[posmod(floori(pastime), PASTIMES.size())] if motion > 0.0 and open == 0.0 else FaunaModel.STILL
	if animal.act == &"preen" and LONG_BILLS.has(animal.id):
		animal.act = &"look"
	animal.since = fposmod(pastime, 1.0) * PASTIME_SECONDS
	animal.flying = open
	animal.beating = (1.0 - coast) * motion
	# Up from the perch, and down with the body raised to land.
	animal.pitch = lerpf(0.42, -0.16, smoothstep(0.05, 0.6, flight)) * open + 0.5 * GESTURE.gesture(flight, 0.74, 0.12, 0.06, 0.08)
	rotation.z = bank * open * motion
	animal.animate(delta)
