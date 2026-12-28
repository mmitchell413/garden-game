class_name WindSignal
extends RefCounted
## Wren's youngest pupil turned the two wind wheels by the bell into an alphabet. Three turns, on the
## sun wheel or the moon wheel, make a message for the flag. See docs/neighbor-dialogue.md.

const SUN := "S"
const MOON := "M"
const TURNS := 3
const REACH := 2.3
## Where the wheels stand from the bell, along its front.
const WHEELS := {SUN: Vector3(-1.25, 0.0, -0.36), MOON: Vector3(1.25, 0.0, -0.36)}
const FLAG := Vector3(1.86, 0.0, 0.42)

## Each message, and what Wren says the next time you meet.
const MESSAGES := {
	"SSS": ["Bring a hat", "She wore three. One for each sun. She had to be led home by the brims."],
	"SSM": ["Bring biscuits", "She came with a tin under each arm. She'd like it known that the crumbs are the wind's fault."],
	"SMS": ["Time for a nap", "The whole class lay down in the grass to check. I'd call it the best lesson I've ever given."],
	"SMM": ["Sweet dreams", "She drew one moon tucked up in bed. The other one's reading to it."],
	"MSS": ["Good morning", "She waved twice. Once for herself and once for her dad, who slept through the first sun."],
	"MSM": ["Fireflies tonight", "She stayed up to count them and got to eleven. Then she counted them again in her sleep, she says."],
	"MMS": ["One more story", "So I told one more. Then she pointed at the flag again. I've been outwitted by bunting."],
	"MMM": ["Five more minutes", "She held it up at bedtime as proof. Her dad has asked me to have a word with you."],
}
const INVITE := "My youngest pupil waves at our pinwheels every morning. Today she asked why they never wave back."
const PLAN := "She drew a sun on one wheel and a moon on the other. Three turns make a message, and the flag says it. What shall we send?"
const CLUES := {
	"MSS": "One moon, then two suns. The second sun is for sleepyheads. The wheels are by the garden bell.",
	"SMM": "One sun, then two moons. She insists the owls deserve one of their own. The wheels are by the garden bell.",
}
const LOOSE := "Turn the wheels by the bell, three times in all. Any three! She's got a meaning for every one."
const ASKED := "asked"
const TOLD := "told"


static func front(map: MapData) -> Basis:
	var toward := (map.paths[2][1].lerp(map.paths[2][2], 0.55) - map.botanical).normalized()
	return Basis(Vector3.UP, atan2(toward.x, toward.y))


static func wheel_at(map: MapData, mark: String) -> Vector2:
	var offset := front(map) * (WHEELS[mark] as Vector3)
	return map.botanical + Vector2(offset.x, offset.z)


static func title(pattern: String) -> String:
	return MESSAGES[pattern][0]


## "Sun, moon, moon", for reading aloud.
static func spell(pattern: String) -> String:
	var words := PackedStringArray()
	for mark in pattern:
		words.append("sun" if mark == SUN else "moon")
	return ", ".join(words).capitalize() if words.size() == 1 else ", ".join(words).left(1).to_upper() + ", ".join(words).substr(1)


## Keeps an invitation, a new flag, or that Wren has passed on the answer. Empty if it does not fit.
static func act(market: Market, what: String, feet: Vector2, map: MapData) -> Dictionary:
	var folk := market.folk
	if market.stories.get("wren", 0) != Market.STORIES.RESTORED:
		return {}
	match what:
		ASKED:
			if folk.signal_asked:
				return {}
			folk.signal_asked = true
		TOLD:
			if folk.flag == folk.flag_told:
				return {}
			folk.flag_told = folk.flag
		_:
			if not folk.signal_asked or not MESSAGES.has(what) or what == folk.flag or feet.distance_to(map.botanical) > REACH + 2.0:
				return {}
			folk.flag = what
			if folk.first_flag == "":
				folk.first_flag = what
			return {"folk": folk.to_dictionary(), "flag": what}
	return {"folk": folk.to_dictionary()}
