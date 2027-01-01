extends "res://src/ui/paper_dialog.gd"
## Keep the notices readable offline and use the licenses of the running engine.

const FONTS := ["Fredoka", "Courgette"]
const PAGES := ["The game", "Fredoka", "Courgette", "Godot Engine", "Godot contributors and libraries"]

var _pages := OptionButton.new()
var _paper := ScrollContainer.new()
var _text := CozyTheme.note()


static func build_label() -> String:
	return "Playtest  ·  v%s" % ProjectSettings.get_setting("application/config/version")


func _ready() -> void:
	super()
	_pages.accessibility_name = "Credits and licenses"
	for page in PAGES:
		_pages.add_item(page)
	_pages.item_selected.connect(_select)
	body.add_child(_pages)
	_paper.custom_minimum_size = Vector2(688, 330)
	_paper.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text.add_theme_color_override("font_color", CozyTheme.INK)
	_paper.add_child(_text)
	body.add_child(_paper)
	actions.add_child(CozyTheme.button("Back", dismiss))
	canceled.connect(dismiss)


func open(page: Control) -> void:
	_pages.select(0)
	_select(0)
	present(page, "Gnomegrown   ·   Credits", _pages)


func _select(index: int) -> void:
	_paper.scroll_vertical = 0
	match index:
		0:
			_text.text = "A game by Structurally Optimistic Studios\n%s\n\n" % build_label()
			_text.text += "Made with Godot Engine %s\n" % Engine.get_version_info().string
			_text.text += "Music and sound effects created with ElevenLabs\nIllustrations and icons created with OpenAI image generation\n\n"
			_text.text += "Set in Fredoka and Courgette under the SIL Open Font License. Choose a name above to read the notices.\n\nThank you for tending the garden."
		1, 2:
			_text.text = FileAccess.get_file_as_string("res://assets/fonts/%s-OFL.txt" % FONTS[index - 1])
		3:
			_text.text = Engine.get_license_text()
		4:
			var parts := PackedStringArray()
			for entry in Engine.get_copyright_info():
				parts.append(entry.name)
				for part in entry.parts:
					parts.append("\n".join(part.copyright))
					parts.append(part.license + "\n")
			var licenses := Engine.get_license_info()
			for id in licenses:
				parts.append(id + "\n" + licenses[id] + "\n")
			_text.text = "\n".join(parts)


func _process(delta: float) -> void:
	if visible and not _pages.get_popup().visible:
		var direction := Input.get_axis("look_up", "look_down")
		if absf(direction) > 0.2:
			_paper.scroll_vertical += roundi(direction * delta * 540.0)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed:
		if event.keycode in [KEY_PAGEUP, KEY_PAGEDOWN]:
			_paper.scroll_vertical += 280 if event.keycode == KEY_PAGEDOWN else -280
	super(event)
