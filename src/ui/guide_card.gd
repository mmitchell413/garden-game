class_name GuideCard
extends PanelContainer
## The first day, one step at a time, with a tick for each that is done. It reads the garden
## itself, so it is right however the steps were done, and by whom.

const LAST_DAY := 3
const NEAR_BED := 4.5
const WIDTH := 400.0
const STEPS: Array[Array] = [
	["Find your garden bed", "Walk with {the_walk} and look around with {the_look}. The bed is through the gate."],
	["Dig the soil", "Look down at the bed and {press_use} with the shovel."],
	["Rake it smooth", "Take the hoe with {right_tool}, which always finds the right tool. Then rake what you dug."],
	["Plant some seeds", "{right_tool} again for the trowel. Radishes are quick, and don't mind cold nights."],
	["Water them", "Look at the seeds and take the watering can with {right_tool}. Then give them a drink."],
	["Sleep until morning", "Plants grow overnight. Go to the round cottage door and press {interact}."],
]

var is_done := false

var _rows: Array[Label] = []
var _hint := CozyTheme.note()
var _shown := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", CozyTheme.slip())
	custom_minimum_size.x = WIDTH
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	add_child(column)
	column.add_child(CozyTheme.heading("Your first day", 22))
	for step in STEPS.size():
		var row := Label.new()
		column.add_child(row)
		_rows.append(row)
	_hint.add_theme_font_size_override("font_size", 18)
	column.add_child(_hint)
	Controls.changed.connect(func() -> void: _shown = -1)


## For another garden, or another try at this one.
func start_over() -> void:
	_shown = -1
	is_done = false


## Moves on to the first step that is not done yet.
func follow(garden: Garden, day: int, at: Vector3) -> void:
	var step := step_of(garden, day, at)
	# Walking away from the bed does not undo having found it.
	if step == 0 and _shown > 0:
		return
	is_done = step >= STEPS.size()
	if step == _shown or is_done:
		return
	if _shown >= 0 and step > _shown:
		Sounds.play("tap")
	_shown = step
	for i in _rows.size():
		_rows[i].text = "%s  %s" % ["✓" if i < step else "•", STEPS[i][0]]
		_rows[i].add_theme_color_override("font_color", CozyTheme.INK if i == step else CozyTheme.FADED_INK)
	_hint.text = Controls.fill(STEPS[step][1])
	# To the end first, so the row keeps its place while this one moves.
	_hint.get_parent().move_child(_hint, -1)
	_hint.get_parent().move_child(_hint, _rows[step].get_index() + 1)


## The number of steps behind the player. All of them, once this is no new garden.
static func step_of(garden: Garden, day: int, at: Vector3) -> int:
	if day > LAST_DAY or not garden.market.harvested.is_empty() or Place.here.id != Place.HOME:
		return STEPS.size()
	if not garden.plants.is_empty():
		for id in garden.plants:
			if day > 1 or garden.soil_under(id, "moisture") >= Garden.SEED_DAMP:
				return STEPS.size() if day > 1 else 5
		return 4
	var grounds := garden.soil.values().map(func(square: Dictionary) -> int: return square["ground"])
	if grounds.has(Garden.Ground.TILLED):
		return 3
	if grounds.has(Garden.Ground.DUG):
		return 2
	for bed in garden.layout.beds():
		var middle := MapData.area_middle(garden.layout.area_of(bed))
		if Vector2(middle.x, middle.z).distance_to(Vector2(at.x, at.z)) < NEAR_BED:
			return 1
	return 0
