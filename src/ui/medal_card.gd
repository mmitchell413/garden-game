class_name MedalCard
extends PanelContainer
## Congratulates whoever picked a bronze, silver or gold fruit or vegetable for the first time.
## It needs no click: it stays for a while and never takes the mouse or the keys.

const SECONDS := 7.0
## Less than this is not long enough to read it.
const GLANCE_SECONDS := 3.0
const WORDS_WIDTH := 290.0

var _medal := TextureRect.new()
var _crop := TextureRect.new()
var _title := CozyTheme.heading("", 32)
var _words := Label.new()
var _where := CozyTheme.note()
var _tween: Tween
var _shown_for := 0.0

## What it shows, as Market.measure() describes it.
var record := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", CozyTheme.painted(CozyTheme.Art.PAPER_SLIP, 18))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	add_child(row)
	for picture: TextureRect in [_medal, _crop]:
		picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_medal)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 3)
	row.add_child(column)
	column.add_child(_title)
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.custom_minimum_size.x = WORDS_WIDTH
	column.add_child(_words)
	_where.autowrap_mode = TextServer.AUTOWRAP_OFF
	_where.add_theme_font_size_override("font_size", 18)
	column.add_child(_where)
	row.add_child(_crop)
	visible = false


func _process(delta: float) -> void:
	_shown_for += delta


func celebrate(new_record: Dictionary, gnome_name: String) -> void:
	record = new_record
	_shown_for = 0.0
	var species := Species.find(record["species"])
	var tier: CropSize.Tier = record["tier"]
	_medal.texture = ToolIcons.medal(tier, 84)
	_crop.texture = ToolIcons.plant(species, 72)
	_title.text = "%s %s!" % [CropSize.TIER_NAMES[tier], species.title]
	_words.text = "Congratulations, %s! Your %s %s %s, the biggest from our gardens so far." % [
		gnome_name, species.size_of, "weighs" if species.size_unit == "lb" else "measures", CropSize.text(species, record["size"])]
	_where.text = Controls.fill("{journal}   Journal   ·   Records")
	visible = true
	reset_size()
	if _tween:
		_tween.kill()
	_tween = create_tween()
	modulate.a = 1.0
	if not Settings.less_motion:
		modulate.a = 0.0
		_tween.tween_property(self, "modulate:a", 1.0, 0.3)
	_tween.tween_interval(SECONDS)
	_tween.tween_property(self, "modulate:a", 0.0, 0.8)
	_tween.tween_callback(hide)
	# The words only know how many lines they need after a frame.
	await get_tree().process_frame
	reset_size()


## Whether it was put away too soon to be read.
func was_brief() -> bool:
	return _shown_for < GLANCE_SECONDS


func put_away() -> void:
	if _tween:
		_tween.kill()
	hide()
