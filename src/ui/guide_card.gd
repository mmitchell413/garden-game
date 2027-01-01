class_name GuideCard
extends PanelContainer
## The first day, one step at a time. It reads the garden
## itself, so it is right however the steps were done, and by whom.

const LAST_DAY := 3
const NEAR_BED := 4.5
const WIDTH := 400.0
const STEPS: Array[Array] = [
	["Find your garden bed", "Walk with {the_walk} and look around with {the_look}. The bed is through the gate."],
	["Dig three holes", "Look down at the bed and {press_use} with the shovel, wherever you like. The circles show how much room your seeds want, so keep them from crossing."],
	["Plant some seeds", "Look at a hole and take the trowel with {right_tool}, which always finds the right tool. Radishes are quick, and don't mind cold nights."],
	["Water them", "Look at the seeds and take the watering can with {right_tool}. Then give them a drink."],
	["Through the far gate", "Your seeds grow overnight. Follow the market path through the far gate. See two red tops? Press {interact} by the planter to pull the radishes."],
]

## Available after the first few days, including when the corner prompts are off.
const LESSONS := [
	[
		["Your first planting", "Dig a hole in a bed with the shovel. Leave room between the circles. Look at the hole and press {right_tool} for the trowel. Choose seeds with {next_seed}, plant with {use_tool}, then switch to the watering can."],
		["What slows a plant down?", "Look at the plant to see its needs. Each night the lowest of Water, Warmth, Light and Soil food limits growth. Crowding slows it further. Good care over many nights improves the harvest."],
		["Read the soil", "Water dry roots. If the soil is soggy, let it drain. Compost feeds tired soil. Leave more room next time if the roots are crowded. Check Journal → Plants for each crop’s season and spacing."],
		["Before you turn in", "Check Today → Overview for thirsty plants and the forecast. Cover tender crops with frost cloth before a cold night. When a crop is ready, aim at it and press {right_tool} to find the harvest tool."],
		["Sleep at your cottage", "Press {interact} at the cottage door, then stand by the bed and press {interact} to sleep until morning. In co-op everyone needs to be in bed together. One night advances every garden."],
	],
	[
		["Earn your first coins", "Take your harvest through the far gate to the market. Check Today → Overview for neighbors’ requests before selling. Keep what they need and sell the rest."],
		["Open another garden", "Compare gardens in Places → Gardens. Walk to the round door of the Mole Road and press {interact}. Choose Open, check what you’ll have left, then choose Spend. Guests need the host’s permission to trade."],
		["Travel and tend", "At the round door, choose Go beside an open garden. Everyone travels together. Tend your beds before leaving. Ripe crops wait for you, and Today → Overview lists your other gardens."],
		["A cat on the cottage path", "Harvest from a garden bed. The radishes by the gate don’t count. Press {interact} to greet the cat on the cottage path in Cottage Hollow. A dog waits by the gate from day 3. Call them with {wave} or ask them to stay in Journal → Companions."],
		["Wildlife close-ups", "Check Journal → Wildlife for places and times. Press {camera} and center the animal. Move closer until you see Ready for journal, then press {use_tool}. Zoom with {right_tool} to frame the shot. Revisit your pictures in Journal → Photos."],
	],
]


static func fill_book(book: HBoxContainer) -> void:
	MenuParts.clear(book)
	book.add_theme_constant_override("separation", 24)
	for lessons: Array in LESSONS:
		var column := MenuParts.column(book)
		for lesson: Array in lessons:
			MenuParts.line(MenuParts.slip(column), null, lesson[0], Controls.fill(lesson[1]))


var is_done := false

var _step_title := Label.new()
var _hint := CozyTheme.note()
var _shown := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", CozyTheme.slip())
	custom_minimum_size.x = WIDTH
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	add_child(column)
	column.add_child(_step_title)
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
	_step_title.text = "%d / %d   %s" % [step + 1, STEPS.size(), STEPS[step][0]]
	_hint.text = Controls.fill(STEPS[step][1])


func active_step() -> int:
	return _shown if Settings.show_guide and not is_done else -1


## The number of steps behind the player. All of them, once this is no new garden.
static func step_of(garden: Garden, day: int, at: Vector3) -> int:
	if day > LAST_DAY or not garden.market.harvested.is_empty() or Place.here.id != Place.HOME:
		return STEPS.size()
	if not garden.plants.is_empty():
		for id in garden.plants:
			if day > 1 or garden.soil_under(id, "moisture") >= Garden.SEED_DAMP:
				return STEPS.size() if day > 1 or garden.first_days.pulled or not garden.first_days.enabled else 4
		return 3
	if garden.holes.size() >= 3:
		return 2
	for bed in garden.layout.beds():
		var middle := MapData.area_middle(garden.layout.area_of(bed))
		if Vector2(middle.x, middle.z).distance_to(Vector2(at.x, at.z)) < NEAR_BED:
			return 1
	return 0
